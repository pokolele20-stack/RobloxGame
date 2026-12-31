"""Видео анимаций зверей без Studio: код игры (src/client/Beast.luau) исполняется здесь же, кадры рисует Chromium.
Запуск: WEB=<папка с node_modules/three> python3 tools/anim/film.py <сцена> id [id ...]   -> out/anim/<id>_<сцена>.mp4 и .jpg (раскадровка)
Сцены: show (покой с жестами, бег, поворот, прыжок, приземление, радость), run (бег крупно), wake (сон, пробуждение, рёв, погоня), idle (12 секунд покоя),
jump (прыжок через глыбу и прыжок с опорой на её верх: все фазы от приседа до посадки, дуга из Leap.luau).
Сцена act: игра телом из Acting.luau, все готовые движения, шаг, разворот, бросок. Сцена plant считает по ней, на сколько процентов роста сдвинулась стоящая лапа.
Сцена hunt: бег хранителей ростом и скоростью как в игре, тело едет по-настоящему; gait по ней считает скольжение лап, глубину, разгиб колена и рывки. OLD=1 прежний бег, SPEED= своя скорость. HUNTER=1 в остальных сценах: зверь на ногах хранителя.
Сцена check ничего не рисует, а считает по сценам show и jump, на сколько процентов роста сетка уходит в землю в каждом состоянии; без id проверяет всех зверей.
Сцена stretch меряет по вершинам сетки, докуда зверь дотягивается вперёд и назад на бегу, в панике и в обоих прыжках и какая полоса ему нужна, чтобы не задевать такого же соседа, и пишет src/client/Stretch.luau: по нему расставляется упряжка. Повторять после правки сеток и движений."""
import sys, json, pathlib, subprocess, os, re
root = pathlib.Path(__file__).resolve().parents[2]; scene, ids = sys.argv[1], sys.argv[2:] or [] if sys.argv[1] in ('hunt', 'gait') else sys.argv[2:] or sorted(f.name.split('.')[0] for f in (root / 'out/models').glob('*.skin.json') if not f.name.startswith('kit_') and '"gait": null' not in (root / f'assets/models/{f.name.split(".")[0]}.json').read_text()); out = root / 'out/anim'; out.mkdir(parents=True, exist_ok=True)
def lua(v): return '{' + ','.join((f'["{k}"]=' + lua(x)) for k, x in v.items()) + '}' if isinstance(v, dict) else '{' + ','.join(map(lua, v)) + '}' if isinstance(v, list) else json.dumps(v)
TIMELINE = {  # настроение, секунд, жест
 'show': [('idle', 2.4, 'roar'), ('run', 3.2, ''), ('air', .7, ''), ('run', 1.0, ''), ('idle', 2.6, 'stretch'), ('joy', 2.0, '')],
 'wake': [('sleep', 1.2, ''), ('sleep', 1.4, 'awake'), ('roar', 5.6, 'slow'), ('grab', 3.6, 'go')], # пробуждение хранителя, рёв на месте, погоня с ударами лапой
 'run': [('idle', .3, ''), ('run', 2.7, '')], 'idle': [('idle', 12, '')],
 'jump': [('idle', .3, ''), ('run', 1.2, ''), ('leap', 1.1, ''), ('run', 1.0, ''), ('leap', 1.1, 'top'), ('run', .8, '')],
 'stretch': [('idle', .3, ''), ('run', 1.6, ''), ('panic', 1.2, ''), ('run', .8, ''), ('leap', 1.1, ''), ('run', 1.0, ''), ('leap', 1.1, 'top'), ('run', 1.0, '')]}
ACT = scene in ('act', 'plant'); GAIT = scene in ('hunt', 'gait'); TIMELINE = [] if ACT or GAIT else TIMELINE['show'] + TIMELINE['jump'] if scene == 'check' else TIMELINE[scene]
# Хранители: скорость, с какой их видят в своём мире, и рост (guardSize в Zones).
GUARDS = {'yeti_king': (75, 30), 'forest_leshy': (95, 30), 'storm_wolf': (95, 26), 'crystal_dimetrodon': (110, 30), 'dune_ammit': (125, 30), 'candy_kraken': (140, 34), 'inferno_dragon': (160, 36), 'toxic_hydra': (180, 34), 'void_tarasque': (200, 36)}
if os.environ.get('SPEED'): GUARDS = {k: (float(os.environ['SPEED']), h) for k, (_, h) in GUARDS.items()}
if GAIT and not sys.argv[2:]: ids = [k for k in GUARDS if k != 'storm_wolf']
def skin(i, order):
    import numpy as np
    g = json.loads((root / f'out/models/{i}.skin.json').read_text()); names = list(g['bones']); at = [order.index(n) for n in names]; P, B, W = [np.concatenate([np.array(m[k]).reshape(-1, c) for m in g['meshes'].values()]) for k, c in (('p', 3), ('b', 4), ('w', 4))]
    return np, names, at, np.array([g['bones'][n] for n in names]), P, B.astype(int), W / W.sum(1, keepdims=True)
def stretch(i, d, order, rows):
    np, names, at, home, P, B, W = skin(i, order); H = (d.get('core') or d['size'])[1]; far = np.zeros(3); run = np.zeros(2); hop = False; past = []
    for mood, _, w, _ in rows[::2]:
        T = np.array([[float(v) for v in b.split(',')] for b in w.split(';')])[at]; R, T = T[:, 3:].reshape(-1, 3, 3), T[:, :3]
        x, y, z = [(((R[B, k] * (P[:, None] - home[B])).sum(-1) + T[B, k]) * W).sum(-1) / H for k in (0, 1, 2)]
        # Соседу в паре нужно место не под весь размах: сравниваются правый край одного и левый край другого на одной высоте и глубине, в тот же миг и со сдвигом по шагу.
        cell = np.clip((y * 20).astype(int), 0, 63) * 128 + np.clip((z * 20 + 64).astype(int), 0, 127); right, left = np.full(8192, -9.), np.full(8192, 9.); np.maximum.at(right, cell, x); np.minimum.at(left, cell, x); past.append((right, left))
        far = np.maximum(far, (-z.min(), z.max(), max(max((right - q[1]).max(), (q[0] - left).max()) for q in past[-1:-12:-3]) / 2))
        hop = hop or mood == 'leap'; run = run if hop else np.maximum(run, (-z.min(), z.max()))
    return '\t%s = { %.2f, %.2f, %.2f, %.2f, %.2f },\n' % (i, *far, *run)
def sink(i, d, order, rows):
    np, names, at, home, P, B, W = skin(i, order); low = {}; keep = P[:, 1] < d['size'][1] * .75; P, B, W = P[keep], B[keep], W[keep]
    for n, (mood, _, w, _) in enumerate(rows):
        if n % 3 or mood == 'air': continue
        T = np.array([[float(v) for v in b.split(',')] for b in w.split(';')])[at]; R, T = T[:, 3:].reshape(-1, 3, 3), T[:, :3]
        y = (((R[B, 1] * (P[:, None] - home[B])).sum(-1) + T[B, 1]) * W).sum(-1); v = y.argmin(); low[mood] = min(low.get(mood, (9, '')), (y[v] / d['size'][1] * 100, names[B[v][W[v].argmax()]]))
    print(f'{i:20}', ' '.join(f'{m} {a:6.1f}% {b:8}' for m, (a, b) in low.items()), flush=True)
beast = (root / 'src/client/Beast.luau').read_text().replace('local Rig = require(script.Parent.Rig)', 'local Rig = { bend = function(node, r) node.rot = CFrame.fromEulerAnglesYXZ(r.X, r.Y, r.Z) end }').replace('--!strict', '')
beast = beast[:beast.rindex('return Beast')]
jump = '' # поза прыжка и поза тяги лежат отдельными файлами
MODS = [m for m in ('Jump', 'Haul', 'Act', 'Acting', 'Hunt', 'Gaze', 'Reach', 'play.Points') if f'require(script.Parent.{m})' in beast]
for path in MODS: name = path.split('.')[-1]; code = (root / f'src/client/{path.replace(chr(46), chr(47))}.luau').read_text().replace('--!strict', ''); jump += 'do\n' + (code[:code.rindex('return ' + name)].replace(f'local {name} = {{}}', name + ' = {}') if 'return ' + name in code else code.replace('\nreturn {', f'\n{name} = {{', 1)) + '\nend\n'
beast = re.sub(r'local (\w+) = require\(script\.Parent\.(?:play\.)?\1\)', '', beast)
leap = (root / 'src/shared/Leap.luau').read_text(); leap = 'local RISE = 0.45\n' + leap[leap.index('local function curve'):leap.index('-- Что на пути')] # дуга прыжка та же, что в игре
procs, table = [], []
for i in ids:
    d = json.loads((root / f'assets/models/{i}.json').read_text()); d['order'] = list(d['nodes'])
    keep = {k: d.get(k) for k in ('id', 'size', 'core', 'gait', 'feet', 'low', 'wing', 'nodes', 'order') if d.get(k)}
    code = (root / 'tools/anim/math.luau').read_text() + 'math.randomseed(7)\nlocal Beast, Jump, Haul, Act, Acting, Hunt, Gaze, Reach, Points\n' + jump + 'do\n' + beast.replace('local Beast = {}', 'Beast = {}') + '\nend\n' + leap + f'local HUNTER, D, LINE = {'true' if os.environ.get('HUNTER') else 'nil'}, {lua(keep)}, {lua([list(x) for x in TIMELINE])}\n' + '''
local rig = makeRig(D, (D.core or D.size)[2])
rig.anim.hunter = HUNTER
rig.full, rig.size = Vector3.new(table.unpack(D.size)), Vector3.new(table.unpack(D.core or D.size))
local x, yaw, y, vy, T, worst = 0, 0, 0, 0, 0, 0
for _, part in LINE do
	local mood, len = part[1], part[2]
	local was = T
	if mood == "air" then vy = 26 end
	while T < was + len do
		local dt = 1 / 60
		local speed = if mood == "run" or mood == "panic" or mood == "air" or mood == "leap" or part[3] == "go" then 60 else 0
		if part[3] == "awake" then rig.anim.awake = math.min(1, (T - was) * 1.5) end
		rig.anim.ease = if part[3] == "slow" and T - was < 1.6 then 2.4 else nil
		-- На беге змейка: две дуги, чтобы видеть работу хвоста и крен.
		local turn = if mood == "run" and len > 2 and T - was > 1 then 1.6 * math.sin((T - was - 1) * 2.6) else 0
		yaw += turn * dt
		if mood == "air" then vy -= 74 * dt y = math.max(0, y + vy * dt) else y = 0 end
		if part[3] ~= "" and mood == "idle" and rig.anim.next and not rig.anim.want and T - was < 0.6 then rig.anim.want, rig.anim.next, rig.anim.dir = part[3], T * 0 + rig.anim.t, 1 end
		local at = CFrame.new(0, y, 0) * CFrame.Angles(0, yaw, 0)
		local wall = ""
		if mood == "leap" then
			-- Присел 0.2 с, летел 0.66, сел 0.24; глыба под серединой полёта.
			local u, top = T - was, if part[3] == "top" then 7.8 else nil
			local tau = if u < 0.2 then u / 0.2 - 1 elseif u < 0.86 then (u - 0.2) / 0.66 else 1 + (u - 0.86) / 0.24
			y = if tau > 0 and tau < 1 then arc({ tall = 9.5, rise = RISE, top = top }, tau) else 0
			rig.anim.tau, rig.anim.up, rig.anim.vault, rig.anim.floor = tau, y, top ~= nil, if top and tau > 0.2 and tau < 0.82 then top else 0
			wall = string.format("%.2f", (u - 0.2 - 0.66 * (if top then 0.47 else RISE)) * speed)
			at = CFrame.new(0, y, 0) * CFrame.Angles(0, yaw, 0)
		else
			rig.anim.tau = nil
		end
		Beast.step(rig, dt, at, if mood == "leap" then "run" else mood, speed)
		T += dt
		if math.floor(T * 30) ~= math.floor((T - dt) * 30) then
			local row = {}
			for _, n in rig.nodes do local w = {} for i = 1, 12 do w[i] = string.format("%.3f", n.world[i]) end table.insert(row, table.concat(w, ",")) end
			print(mood .. "|" .. (if rig.eye.Transparency == 1 then "1" else "0") .. "|" .. table.concat(row, ";") .. "|" .. wall)
		end
	end
end
'''
    if GAIT: code = code[:code.index('local rig = makeRig')] + 'local SCENE, SPEED, SIZE, HUNT = %s, %s, %s, %s\n' % (json.dumps(scene), *GUARDS[i], 'false' if os.environ.get('OLD') else 'true') + (root / 'tools/anim/gait.luau').read_text()
    if ACT: code = code[:code.index('local x, yaw, y, vy')] + (root / 'tools/anim/act.luau').read_text()
    f = out / f'{i}.luau'; f.write_text(code)
    r = subprocess.run([os.path.expanduser('~/lt/luau'), str(f)], capture_output=True, text=True)
    if r.returncode: sys.exit(i + ': ' + (r.stderr or r.stdout)[-600:])
    if scene in ('plant', 'gait'): print(r.stdout.strip().split('\n')[-1], flush=True); continue
    rows = [x.split('|') for x in r.stdout.strip().split('\n')[:-1 if ACT else None]]; bad = sum('nan' in x[2] or 'inf' in x[2] for x in rows)
    if bad: print(i, 'плохих кадров', bad)
    order = []
    def add(n):
        if n in order: return
        p = d['nodes'][n].get('parent'); p and add(p); order.append(n)
    for n in d['order']: add(n)
    if scene == 'check': sink(i, d, order, rows); continue
    if scene == 'stretch': table.append(stretch(i, d, order, rows)); print(table[-1].strip(), flush=True); continue
    (out / f'{i}_{scene}.json').write_text(json.dumps({'id': i, 'k': 1, 'size': d['size'], 'core': d.get('core'), 'names': order, 'colors': d['slots'], 'frames': [[m, int(e), [[float(v) for v in b.split(',')] for b in w.split(';')], float(z) if z else None, *map(float, far)] for m, e, w, z, *far in rows]}))
    procs.append(subprocess.Popen(['node', str(root / 'tools/anim/film.mjs'), i, scene]))
for p in procs: p.wait()
if scene == 'stretch' and not sys.argv[2:]: (root / 'src/client/Stretch.luau').write_text('--!strict\n-- Пишет tools/anim/film.py stretch: на сколько ростов сетка зверя уходит от середины вперёд и назад на бегу и в прыжке, третье число: полоса до соседа в паре, последние два: вперёд и назад только на бегу.\nreturn {\n' + ''.join(table) + '} :: { [string]: { number } }\n')
