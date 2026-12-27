"""Смена мест числами: python3 -I tools/preview/swapnum.py <запись.jsonl>. Запись делает strip.sh сцены swap_*, правила приёмки в docs/swap.md."""
import json, os, pathlib, subprocess, sys
import numpy as np
R = pathlib.Path(__file__).resolve().parents[2]
F = [json.loads(l) for l in open(sys.argv[1])]
LUAU = '/root/lt/luau'
UP = dict(UpperTorso='LowerTorso', Head='UpperTorso')
for s in ('Left', 'Right'):
    UP.update({s+'UpperArm': 'UpperTorso', s+'LowerArm': s+'UpperArm', s+'Hand': s+'LowerArm', s+'UpperLeg': 'LowerTorso', s+'LowerLeg': s+'UpperLeg', s+'Foot': s+'LowerLeg'})

def M(c): return np.array(c[:3], float), np.array(c[3:], float).reshape(3, 3)
def moves():
    """Опоры и отрывы из SwapMoves.luau."""
    src = lambda n: (R/f'src/client/{n}.luau').read_text().replace('--!strict', '')
    lua = '''local V = {}
local function vec(x, y, z) return setmetatable({ X = x or 0, Y = y or 0, Z = z or 0 }, V) end
V.__add = function(a, b) return vec(a.X + b.X, a.Y + b.Y, a.Z + b.Z) end
V.__index = { Lerp = function(a, b, u) return vec(a.X + (b.X - a.X) * u, a.Y + (b.Y - a.Y) * u, a.Z + (b.Z - a.Z) * u) end }
Vector3 = { new = vec }
script = { Parent = {} }
local function sleds()
''' + src('SwapSleds') + '\nend\nlocal function require() return sleds() end\nlocal function get()\n' + src('SwapMoves') + '\nend\nlocal m = get().on("' + sled + '", ' + zone + ''')
local function enc(v)
	if type(v) == "number" then return string.format("%.5g", v) elseif type(v) == "string" then return '"' .. v .. '"' elseif type(v) == "boolean" then return tostring(v)
	elseif v.X then return "[" .. v.X .. "," .. v.Y .. "," .. v.Z .. "]" end
	local o = {}
	if #v > 0 then for i = 1, #v do o[i] = enc(v[i]) end return "[" .. table.concat(o, ",") .. "]" end
	for k, x in v do table.insert(o, '"' .. k .. '":' .. enc(x)) end
	return "{" .. table.concat(o, ",") .. "}"
end
print(enc(m))'''
    p = R/f'out/_moves_{os.getpid()}.luau'; p.write_text(lua)
    out = subprocess.run([LUAU, str(p)], capture_output=True, text=True, check=True).stdout; p.unlink()
    return json.loads(out)
G = [f for f in F if isinstance(f.get('p'), dict)]
# R6: рука и нога цельные.
R6 = {'Torso': 'LowerTorso', 'Left Arm': 'LeftHand', 'Right Arm': 'RightHand', 'Left Leg': 'LeftFoot', 'Right Leg': 'RightFoot'}
for f in G:
    for n, b in enumerate(f['p']['who']):
        if 'Torso' in b: f['p']['who'][n] = {R6.get(k, k): v for k, v in b.items()}
def joints(b): return {k: M(b[UP[k] if UP[k] in b else 'LowerTorso'][0])[1].T@M(b[k][0])[1] for k in UP if k in b}
fps = G[0]['d']
# Сани облаком точек, каждая часть в своих осях: метла, ведро и колокольчик качаются.
kits = json.load(open(R/'out/preview/kits.json'))
rng = np.random.default_rng(1)
info, pos, clouds, sled = {}, {}, {}, next(a[1][2:].split('/')[0] for f in F for a in f.get('ad', []) if a[1].startswith('m:sled_'))
zone = pathlib.Path(sys.argv[1]).stem.split('_')[1]
mv = moves()
def points(i):
    if i not in clouds:
        clouds[i] = None
        kind, size = info[i]
        if kind.startswith('m:sled_'):
            kit, part = kind[2:].split('/')
            mesh = kits.get(kit, {}).get('m', {}).get(part)
            if mesh:
                t = (np.array(mesh['p']).reshape(-1, 3) * np.array(size)).reshape(-1, 3, 3)
                k = np.maximum(1, (np.linalg.norm(np.cross(t[:, 1]-t[:, 0], t[:, 2]-t[:, 0]), axis=1) * 40).astype(int))
                j = np.repeat(np.arange(len(t)), k); u = rng.random((len(j), 2)); w = u.sum(1) > 1; u[w] = 1-u[w]
                clouds[i] = t[j, 0] + u[:, :1]*(t[j, 1]-t[j, 0]) + u[:, 1:]*(t[j, 2]-t[j, 0])
    return clouds[i]
def advance(f):
    for a in f.get('ad', []): info[a[0]], pos[a[0]] = (a[1], a[3]), a[2]; clouds.pop(a[0], None)
    for m in f.get('mv', []): pos[m[0]] = m[1]
    for r in f.get('rm', []): pos.pop(r, None)
def world(near):
    out = []
    for i, c in pos.items():
        if isinstance(c, list) and len(c) == 12 and info[i][0].startswith('m:sled_') and np.linalg.norm(np.array(c[:3])-near) < 14 and points(i) is not None:
            p, r = M(c); out.append(points(i)@r.T+p)
    return np.concatenate(out)
def close(P, b): # точки саней рядом с телом, остальные не считаем
    q = np.array([c[:3] for c, _ in b.values()]); return P[((P > q.min(0)-1.3) & (P < q.max(0)+1.3)).all(1)]
def deep(P, c, z):
    P = P[(np.abs(P-np.array(c[:3])) < 1.3).all(1)]
    if not len(P): return np.zeros(1)
    p, r = M(c); return np.maximum(0, -(np.abs((P-p)@r)-np.array(z)/2).max(1))
g = np.linspace(-.5, .5, 7); SH = np.array([(a, b, c) for a in g for b in g for c in g if max(abs(a), abs(b), abs(c)) > .499])
def mass(b):
    w = sum(np.prod(z) for _, z in b.values()); return sum(np.array(c[:3])*np.prod(z) for c, z in b.values())/w
worst = {}
late = {}
def note(kind, v, t, what):
    if v > worst.get(kind, (-1,))[0]: worst[kind] = (float(v), round(t, 2), what)
turn = lambda a, b: float(np.arccos(np.clip((np.trace(a@b.T)-1)/2, -1, 1)))
still, run = [], {0: 0, 1: 0}
prev = None
def bottom(b, name, z=0.):
    c, s = b[name]; p, r = M(c); return p + r@np.array([0, -s[1]/2, z])
for f in F:
    advance(f)
    if not isinstance(f.get('p'), dict): continue
    P = f['p']; t = P['t']; p, r = M(P['sled']); W = world(p)
    who = P['who']
    for n, b in enumerate(who):
        me = 'ON'[n]; role = mv[('old', 'new')[n]]; near = close(W, b)
        for k, (c, z) in b.items():
            d = deep(near, c, z).max()
            note('в сани' if t > mv['from']+.35 else 'в сани, пока поза обычной езды отпускает', d, t, me+k)
        J = joints(b); R15 = 'UpperTorso' in b; toe = -.42 if R15 else 0
        if prev:
            st = {k: turn(J[k], prev['J'][n][k]) for k in J}
            k = max(st, key=st.get); note('шаг сустава', st[k], t, me+k)
            body = turn(M(b['LowerTorso'][0])[1], M(prev['who'][n]['LowerTorso'][0])[1])
            run[n] = run[n]+1/fps if max(list(st.values())+[body]) < .01 else 0
            note('застыл, с', run[n], t, me)
            for k in J:
                if 'was' in prev and prev['was']: note('рывок сустава', abs(st[k]-prev['was'][n][k]), t, me+k)
            f.setdefault('st', []).append(st)
        for k in J: # локоть и колено гнутся в одну сторону и вокруг одной оси
            if k.endswith(('LowerArm', 'LowerLeg')):
                q = J[k]; x = np.arctan2(q[2, 1], q[1, 1])*(1 if k.endswith('Arm') else -1)
                note('сустав не в ту сторону, рад', max(0, -x, np.arccos(np.clip(q[0, 0], -1, 1))), t, me+k)
        f.setdefault('J', []).append(J)
        for l, foot in (('LF', 'LeftFoot'), ('RF', 'RightFoot')):
            for h in role[l]['hold']:
                if h['a'] <= t <= h['b'] and t > mv['from']+.3:
                    y, q = h.get('yaw', 0), h.get('tip', 0)
                    Ry = np.array([[np.cos(y), 0, np.sin(y)], [0, 1, 0], [-np.sin(y), 0, np.cos(y)]]); Rx = np.array([[1, 0, 0], [0, np.cos(q), -np.sin(q)], [0, np.sin(q), np.cos(q)]])
                    note('стопа', np.linalg.norm(p+r@(np.array(h['at'])+Ry@Rx@np.array([0, 0, -.42]))-bottom(b, foot, toe)), t, me+foot)
        for l, hand in (('LH', 'LeftHand'), ('RH', 'RightHand')):
            for h in role[l]['hold']:
                if h['a'] <= t <= h['b'] and 'at' in h: late.setdefault((me+hand, h['a'], h['b']), []).append((np.linalg.norm(p+r@np.array(h['at'])-bottom(b, hand)), t))
        if n == 1 and mv.get('back') and mv['back'][0] <= t <= mv['back'][1]: # ладони каюра лежат на спине друга
            c, z = b['UpperTorso' if R15 else 'LowerTorso']; p1, r1 = M(c)
            for a in ('LeftHand', 'RightHand'):
                q = (bottom(who[0], a)-p1)@r1; note('ладони', max(abs(q[2]-z[2]/2), abs(q[0])-z[0]/2, abs(q[1])-z[1]/2), t, a)
        if n == 0 and mv.get('palms') and not mv.get('back') and mv['old']['LH']['hold'][0]['a'] <= t <= mv['old']['LH']['hold'][0]['b']:
            for a, z in (('LeftHand', 'RightHand'), ('RightHand', 'LeftHand')): note('ладони', np.linalg.norm(bottom(who[0], a)-bottom(who[1], z)), t, a)
    tips = P.get('tips') or []
    if len(tips) == 2:
        L, Rr = np.array(tips[0]), np.array(tips[1])
        if -.75 < t < mv['let']: note('поводья', max(np.linalg.norm(x-bottom(who[0], 'LeftHand')) for x in (L, Rr)), t, 'O')
        if t > .97: note('поводья', np.linalg.norm(Rr-bottom(who[1], 'RightHand')), t, 'N правая')
        if t > 1.34: note('поводья', np.linalg.norm(L-bottom(who[1], 'LeftHand')), t, 'N левая')
    for k1, (c1, z1) in who[0].items():
        for k2, (c2, z2) in who[1].items():
            if np.linalg.norm(np.array(c1[:3])-c2[:3]) < 1.8:
                p1, r1 = M(c1); p2, r2 = M(c2)
                note('друг в друга', max(deep(SH*np.array(z1)@r1.T+p1, c2, z2).max(), deep(SH*np.array(z2)@r2.T+p2, c1, z1).max()), t, k1+'-'+k2)
    if prev:
        a, b2 = M(P['lens']), prev['lens']
        f['lens'] = a; note('поворот камеры, рад', turn(a[1], b2[1]), t, '')
    prev = dict(who=who, J=f['J'], lens=M(P['lens']), was=f.get('st'))
# Полёт без опоры: ускорение в осях времени сцены.
# Последнюю опору рука может отпустить раньше (Act.fit): отпустила и до конца не вернулась. Срыв посреди опоры виден как есть.
for (who, _, stop), q in late.items():
    if stop >= 9:
        while q and q[-1][0] > .08: q.pop()
        if G[-1]['p']['t']-(q[-1][1] if q else 0) > .1: print('  рука отпустила опору:', who, 'на', round(q[-1][1], 2) if q else 'сразу')
    for v, t in q: note('кисть и сани', v, t, who)
fall = []
for n, role in enumerate(('old', 'new')):
    K = mv[role]['mass']
    for i, k in enumerate(K):
        if len(k) > 2:
            q = [(f['p']['t'], mass(f['p']['who'][n])[1]) for f in G if k[0]+.01 <= f['p']['t'] <= K[i+1][0]-.01]
            if len(q) > 4:
                x, y = np.array(q).T; c = np.polyfit(x, y, 2); fall.append((-2*c[0], float(np.abs(np.polyval(c, x)-y).max()), 'ON'[n], k[0], K[i+1][0]))
# В полёте поза не остаётся прежней (все суставы в пределах 0,12 рад), корпус поворачивается каждый кадр.
for n, role in enumerate(('old', 'new')):
    K = mv[role]['mass']
    for i, k in enumerate(K):
        if len(k) > 2:
            q = [f for f in G if k[0] <= f['p']['t'] <= K[i+1][0]]
            for a, f in enumerate(q):
                b = a
                while b+1 < len(q) and max(turn(q[b+1]['J'][n][x], f['J'][n][x]) for x in f['J'][n]) < .12: b += 1
                note('та же поза в полёте, с', (b-a)/fps, f['p']['t'], 'ON'[n])
            for a, b in zip(q, q[1:]):
                chest = 'UpperTorso' if 'UpperTorso' in a['p']['who'][n] else 'LowerTorso'; v = turn(M(a['p']['who'][n][chest][0])[1], M(b['p']['who'][n][chest][0])[1]); note('корпус стоит в полёте', -v+1, b['p']['t'], 'ON'[n])
if 'корпус стоит в полёте' in worst: v = worst.pop('корпус стоит в полёте'); print('  корпус в полёте, самый малый поворот за кадр, рад:', round(1-v[0], 3), 'на', v[1], v[2])
print(pathlib.Path(sys.argv[1]).stem, 'кадров', len(G), 'по', fps, 'сани', sled)
LIMIT = {'в сани, пока поза обычной езды отпускает': .15, 'сустав не в ту сторону, рад': .02, 'шаг сустава': .35, 'в сани': .15, 'друг в друга': .15, 'стопа': .08, 'кисть и сани': .08, 'ладони': .08, 'поводья': .08, 'застыл, с': .15, 'та же поза в полёте, с': .15}
for k, v in worst.items(): print(f'  {"ПЛОХО" if v[0] > LIMIT.get(k, 9) else "ok":5} {k}: {v[0]:.3f} на {v[1]} {v[2]}')
if fall:
    a = [x[0] for x in fall]; print(f'  {"ПЛОХО" if max(a)/min(a) > 1.1 else "ok":5} падение без опоры: ' + ', '.join(f'{x[2]} {x[3]}..{x[4]}: {x[0]:.1f} (от параболы {x[1]:.3f})' for x in fall))
