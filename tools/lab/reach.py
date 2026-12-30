# Собирает src/shared/Reach.luau из строк "размах|вид|вещь|рост|..." прибора: reach.py файл... Тесный замер (+тесно) главнее, поэтому его файл первым.
# Ломти по 2 stud сводит в прямоугольники: самое большее три на тело и три на всё твёрдое.
import sys, re, collections
W = re.search(r'local SIZE.*?Walk.SIZE', open('src/shared/Walk.luau').read(), re.S)[0]
species = sorted(re.findall(r'^\t(\w+) = ', W, re.M))
items = re.findall(r'^\t(\w+) = \{ n = (\d+)', open('src/shared/Decor.luau').read(), re.M)
order = ['walk', 'stand'] + [i for i, n in sorted(items, key=lambda q: int(q[1]))]
ABC = '0123456789ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz-_'
raw = {}
for f in sys.argv[1:]:
    for l in open(f, errors='replace'):
        q = l.rstrip('\n').split('|')
        if len(q) != 7 or q[0] != 'размах': continue
        parts = []
        for p in q[4:7]:
            d = {}
            for x in p.split(','):
                if x: i, a, b, y = x.split(); d[int(i)] = (float(a), float(b), float(y))
            parts.append(d)
        g = q[3].replace('+тесно', '')
        if g == q[3] and (q[1], q[2], g) in raw: continue
        raw[q[1], q[2], g] = parts
def rects(d, most, dear):
    # d: ломоть -> (лево, право, низ). dear: сколько стоит лишний прямоугольник
    if not d: return []
    a, b = min(d), max(d); n = b - a + 1
    L = [d.get(a + i, (0, 0, 99))[0] for i in range(n)]; R = [d.get(a + i, (0, 0, 99))[1] for i in range(n)]; Y = [min(d.get(a + i, (0, 0, 99))[2], 9) for i in range(n)]
    best = {(0, 0): (0, None)}
    for k in range(1, most + 1):
        for j in range(1, n + 1):
            for i in range(j):
                if (k - 1, i) in best:
                    l, r, y = min(L[i:j]), max(R[i:j]), min(Y[i:j])
                    # под высоким куском может стоять чужая вещь: объём до снега
                    c = best[k - 1, i][0] + (j - i) * (r - l) * (14 - y) / 14 + dear
                    if (k, j) not in best or c < best[k, j][0]: best[k, j] = (c, i)
    k = min((k for k in range(1, most + 1) if (k, n) in best), key=lambda k: best[k, n][0]); out = []; j = n
    while k > 0:
        i = best[k, j][1]; out.append((a + i, a + j, min(L[i:j]), max(R[i:j]), max(0, min(Y[i:j])))); j = i; k -= 1
    return out[::-1]
def pack(p):
    body, wing = p[0], p[1]
    no = (0, 0, 99)
    all_ = {i: (min(body.get(i, no)[0], wing.get(i, no)[0]), max(body.get(i, no)[1], wing.get(i, no)[1]), min(body.get(i, no)[2], wing.get(i, no)[2])) for i in set(body) | set(wing)}
    code = lambda v: ABC[max(0, min(63, int(v)))]
    # начало и конец ломтями, лево и право от -31,5 по 1 наружу, низ по 0,5 вниз
    row = lambda q: ''.join(code(a) + code(b) + code((l + 32) // 1) + code(-(-(r + 32) // 1)) + code(y // 0.5) for a, b, l, r, y in q)
    # для вещей и забора тело подробно, для соседей всё твёрдое грубо
    return row(rects(body, 7, 3)) + '.' + row(rects(all_, 3, 6))
lines, lost = [], collections.Counter()
for g, name in (('мелкий', 'SMALL'), ('вырос', 'GROWN')):
    lines.append('local %s: { [string]: string } = {' % name)
    for s in species:
        if not any((s, o, g) in raw for o in order): continue
        for o in order:
            if (s, o, g) not in raw: lost[s, g] += 1
        lines.append('\t%s = "%s",' % (s, ','.join(pack(raw[s, o, g]) if (s, o, g) in raw else '' for o in order)))
    lines.append('}')
open('src/shared/Reach.luau', 'w').write('''--!strict
--!native
-- Размах зверя: какое место занимает его твёрдое на ходу, стоя и в сцене у каждой вещи. Файл пишет tools/lab/reach.py по замеру tools/lab/main.luau reach.
-- Вещи по номеру через запятую, перед ними ход и стойка. Сперва тело подробно, после точки всё вместе с крыльями и плавниками грубо.
-- Прямоугольник вдоль оси: начало, конец (по 2 stud от -50, вперёд меньше), лево, право (от -32), низ (по 0,5). Нет строки: берётся стойка.
local Decor = require(script.Parent.Decor)
local Reach = {}
export type Rect = { number } -- середина вдоль оси, полдлины, полуширина, низ, середина поперёк
export type Shape = { body: { Rect }, span: { Rect }, R: number }
local BIG = 1.9 -- во столько раз вырос тот, кого меряли в GROWN
''' + '\n'.join(lines) + '''
local ABC = "''' + ABC + '''"
local CODE: { [number]: number } = {}
for i = 1, 64 do
	CODE[string.byte(ABC, i)] = i - 1
end
local INDEX: { [string]: number } = { walk = 1, stand = 2 }
for i, id in Decor.order do
	INDEX[id] = i + 2
end
local split: { [string]: { string } } = {}
local function row(from: { [string]: string }, key: string, s: string, id: string): string?
	local all = split[key .. s]
	if not all then
		all = string.split(from[s] or "", ",")
		split[key .. s] = all
	end
	local text = all[INDEX[id]]
	return if text and text ~= "" then text else nil
end
local made: { [string]: Shape } = {}
-- s: вид, id: вещь, "walk" или "stand", k: во сколько раз больше дворового.
function Reach.of(s: string, id: string, k: number?): Shape
	local size = k or 1
	local key = s .. id .. size
	local old = made[key]
	if old then
		return old
	end
	local grown = if size > 1.3 then row(GROWN, "g", s, id) else nil
	local text = grown or row(SMALL, "s", s, id) or row(SMALL, "s", s, "stand") or ""
	local u = if grown then max_(size / BIG, 0.8) else size
	local shape: Shape = { body = {}, span = {}, R = 0 }
	local parts = string.split(text, ".")
	for i, part in parts do
		for at = 1, #part, 5 do
			local a, b, l, r, y = string.byte(part, at, at + 4)
			local z0, z1 = (CODE[a] * 2 - 50) * u, (CODE[b] * 2 - 50) * u
			local x0, x1 = (CODE[l] - 32) * u, (CODE[r] - 32) * u
			table.insert(if i == 1 then shape.body else shape.span, { (z0 + z1) / 2, (z1 - z0) / 2, (x1 - x0) / 2, CODE[y] * 0.5 * u, (x0 + x1) / 2 })
			shape.R = math.max(shape.R, math.sqrt(math.max(-z0, z1) ^ 2 + math.max(-x0, x1) ^ 2))
		end
	end
	made[key] = shape
	return shape
end

return Reach
'''.replace('max_(', 'math.max('))
print('нет строк:', dict(lost))
