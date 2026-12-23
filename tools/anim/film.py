"""Видео анимаций зверей без Studio: код игры (src/client/Beast.luau) исполняется здесь же, кадры рисует Chromium.
Запуск: WEB=<папка с node_modules/three> python3 tools/anim/film.py <сцена> id [id ...]   -> out/anim/<id>_<сцена>.mp4 и .jpg (раскадровка)
Сцены: show (покой с жестами, бег, поворот, прыжок, приземление, радость), run (бег крупно), wake (сон, пробуждение, рёв, погоня), idle (12 секунд покоя).
Сцена check ничего не рисует, а считает по той же сцене show, на сколько процентов роста сетка уходит в землю в каждом состоянии; без id проверяет всех зверей."""
import sys, json, pathlib, subprocess, os
root = pathlib.Path(__file__).resolve().parents[2]; scene, ids = sys.argv[1], sys.argv[2:] or sorted(f.name.split('.')[0] for f in (root / 'out/models').glob('*.skin.json') if not f.name.startswith('kit_')); out = root / 'out/anim'; out.mkdir(parents=True, exist_ok=True)
def lua(v): return '{' + ','.join((f'["{k}"]=' + lua(x)) for k, x in v.items()) + '}' if isinstance(v, dict) else '{' + ','.join(map(lua, v)) + '}' if isinstance(v, list) else json.dumps(v)
TIMELINE = {  # настроение, секунд, жест
 'show': [('idle', 2.4, 'roar'), ('run', 3.2, ''), ('air', .7, ''), ('run', 1.0, ''), ('idle', 2.6, 'stretch'), ('joy', 2.0, '')],
 'wake': [('sleep', 1.2, ''), ('sleep', 1.4, 'awake'), ('roar', 5.6, 'slow'), ('grab', 3.6, 'go')], # пробуждение хранителя, рёв на месте, погоня с ударами лапой
 'run': [('idle', .3, ''), ('run', 2.7, '')], 'idle': [('idle', 12, '')]}[scene.replace('check', 'show')]
def sink(i, d, order, rows):
    import numpy as np
    g = json.loads((root / f'out/models/{i}.skin.json').read_text()); names = list(g['bones']); at = [order.index(n) for n in names]; P, B, W = [np.concatenate([np.array(m[k]).reshape(-1, c) for m in g['meshes'].values()]) for k, c in (('p', 3), ('b', 4), ('w', 4))]
    home = np.array([g['bones'][n] for n in names]); low = {}; W = W / W.sum(1, keepdims=True); keep = P[:, 1] < d['size'][1] * .75; P, B, W = P[keep], B[keep].astype(int), W[keep]
    for n, (mood, _, w) in enumerate(rows):
        if n % 3 or mood == 'air': continue
        T = np.array([[float(v) for v in b.split(',')] for b in w.split(';')])[at]; R, T = T[:, 3:].reshape(-1, 3, 3), T[:, :3]
        y = (((R[B, 1] * (P[:, None] - home[B])).sum(-1) + T[B, 1]) * W).sum(-1); v = y.argmin(); low[mood] = min(low.get(mood, (9, '')), (y[v] / d['size'][1] * 100, names[B[v][W[v].argmax()]]))
    print(f'{i:20}', ' '.join(f'{m} {a:6.1f}% {b:8}' for m, (a, b) in low.items()), flush=True)
beast = (root / 'src/client/Beast.luau').read_text().replace('local Rig = require(script.Parent.Rig)', 'local Rig = {}').replace('--!strict', '')
beast = beast[:beast.rindex('return Beast')]
jump = (root / 'src/client/Jump.luau').read_text().replace('--!strict', ''); jump = 'do\n' + jump[:jump.rindex('return Jump')].replace('local Jump = {}', 'Jump = {}') + '\nend\n' # поза прыжка отдельным файлом
procs = []
for i in ids:
    d = json.loads((root / f'assets/models/{i}.json').read_text()); d['order'] = list(d['nodes'])
    keep = {k: d.get(k) for k in ('id', 'size', 'core', 'gait', 'feet', 'low', 'nodes', 'order') if d.get(k)}
    code = (root / 'tools/anim/math.luau').read_text() + 'math.randomseed(7)\nlocal Beast, Jump\n' + jump + 'do\n' + beast.replace('local Beast = {}', 'Beast = {}').replace('local Jump = require(script.Parent.Jump)', '') + '\nend\n' + f'local D, LINE = {lua(keep)}, {lua([list(x) for x in TIMELINE])}\n' + '''
local rig = makeRig(D, (D.core or D.size)[2])
local x, yaw, y, vy, T, worst = 0, 0, 0, 0, 0, 0
for _, part in LINE do
	local mood, len = part[1], part[2]
	local was = T
	if mood == "air" then vy = 26 end
	while T < was + len do
		local dt = 1 / 60
		local speed = if mood == "run" or mood == "air" or part[3] == "go" then 60 else 0
		if part[3] == "awake" then rig.anim.awake = math.min(1, (T - was) * 1.5) end
		rig.anim.ease = if part[3] == "slow" and T - was < 1.6 then 2.4 else nil
		-- На беге змейка: две дуги, чтобы видеть работу хвоста и крен.
		local turn = if mood == "run" and len > 2 and T - was > 1 then 1.6 * math.sin((T - was - 1) * 2.6) else 0
		yaw += turn * dt
		if mood == "air" then vy -= 74 * dt y = math.max(0, y + vy * dt) else y = 0 end
		if part[3] ~= "" and mood == "idle" and rig.anim.next and not rig.anim.want and T - was < 0.6 then rig.anim.want, rig.anim.next, rig.anim.dir = part[3], T * 0 + rig.anim.t, 1 end
		local at = CFrame.new(0, y, 0) * CFrame.Angles(0, yaw, 0)
		Beast.step(rig, dt, at, mood, speed)
		T += dt
		if math.floor(T * 30) ~= math.floor((T - dt) * 30) then
			local row = {}
			for _, n in rig.nodes do local w = {} for i = 1, 12 do w[i] = string.format("%.3f", n.world[i]) end table.insert(row, table.concat(w, ",")) end
			print(mood .. "|" .. (if rig.eye.Transparency == 1 then "1" else "0") .. "|" .. table.concat(row, ";"))
		end
	end
end
'''
    f = out / f'{i}.luau'; f.write_text(code)
    r = subprocess.run([os.path.expanduser('~/lt/luau'), str(f)], capture_output=True, text=True)
    if r.returncode: sys.exit(i + ': ' + (r.stderr or r.stdout)[-600:])
    rows = [x.split('|') for x in r.stdout.strip().split('\n')]; bad = sum('nan' in x[2] or 'inf' in x[2] for x in rows)
    if bad: print(i, 'плохих кадров', bad)
    order = []
    def add(n):
        if n in order: return
        p = d['nodes'][n].get('parent'); p and add(p); order.append(n)
    for n in d['order']: add(n)
    if scene == 'check': sink(i, d, order, rows); continue
    (out / f'{i}_{scene}.json').write_text(json.dumps({'id': i, 'k': 1, 'size': d['size'], 'core': d.get('core'), 'names': order, 'colors': d['slots'], 'frames': [[m, int(e), [[float(v) for v in b.split(',')] for b in w.split(';')]] for m, e, w in rows]}))
    procs.append(subprocess.Popen(['node', str(root / 'tools/anim/film.mjs'), i, scene]))
for p in procs: p.wait()
