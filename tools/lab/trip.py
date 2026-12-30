# Собирает src/server/Game/Trips.luau из строк "ход|вид|вещь|сторона:поза;поза|..." прибора (tools/lab/main.luau trip): trip.py файл...
import sys, math
ABC = '0123456789ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz-_'
import re
items = re.findall(r'^\t(\w+) = \{ n = (\d+)', open('src/shared/Decor.luau').read(), re.M)
order = [i for i, n in sorted(items, key=lambda q: int(q[1]))]
raw = {}
for f in sys.argv[1:]:
    for l in open(f, errors='replace'):
        q = l.rstrip('\n').split('|')
        if q[0] in ('ход', 'ход-') and len(q) > 3: raw[q[0] == 'ход-', q[1], q[2]] = q[3:]
c = lambda v, off, step: ABC[max(0, min(63, round(v / step + off)))]
lines = []
def side(one):
    way, _, rest = one.partition(':')
    text = '0' if 'нет' in rest else '' # 0: сцены с этой стороны нет вовсе
    for p in rest.replace('нет', '').split(';'):
        if p:
            x, z, w, y = map(float, p.split())
            text += c(x, 32, 0.75) + c(z, 46, 0.75) + c((w / (2 * math.pi)) % 1 * 64 % 64, 0, 1) + c(y, 0, 0.5)
    return way, text
for s in sorted({k[1] for k in raw}):
    cells = []
    for id in order:
        full, tight = (dict(map(side, raw.get((t, s, id), []))) for t in (False, True))
        by = {}
        for way in sorted(set(full) | set(tight)):
            a, b = full.get(way, ''), tight.get(way, '')
            by.setdefault(a if a == b else a + '=' + b, []).append(way)
        cells.append('.'.join(''.join(w) + ':' + t for t, w in by.items()) if any(by) else '')
    lines.append('\t%s = "%s",' % (s, ','.join(cells)))
open('src/server/Game/Trips.luau', 'w').write('''--!strict
-- Куда зверь уходит от своего места за сцену у каждой вещи: по этим позам план двора (Walk.trip) смотрит, влезет ли она. Файл пишет tools/lab/trip.py по замеру tools/lab/main.luau trip.
-- Вещи по номеру через запятую, у вещи стороны через точку: номера сторон (по 45 градусов в осях вещи), двоеточие, позы полной сцены, после = позы тесной, если она другая, 0: такой сцены нет. Поза по 4 знака: по 0,75: вбок от -24, назад от -34,5, поворот из 64, вверх по 0,5.
local Decor = require(game:GetService("ReplicatedStorage"):WaitForChild("Shared").Decor)
local TRIPS: { [string]: string } = {
''' + '\n'.join(lines) + '''
}
local ABC = "''' + ABC + '''"
local CODE: { [number]: number } = {}
for i = 1, 64 do
	CODE[string.byte(ABC, i)] = i - 1
end
local INDEX: { [string]: number } = {}
for i, id in Decor.order do
	INDEX[id] = i
end
local split: { [string]: { string } } = {}
type Way = { { number } }
local made: { [string]: { full: Way?, tight: Way? } } = {}
local function open(text: string, k: number): Way?
	if text == "0" then
		return nil
	end
	local out: Way = {}
	local was = { 0, 0, 0, 0 }
	for i = 1, #text, 4 do
		local a, b, c, d = string.byte(text, i, i + 3)
		local to = { (CODE[a] - 32) * 0.75 * k, (CODE[b] - 46) * 0.75 * k, CODE[c] / 64 * 2 * math.pi, CODE[d] / 2 * k }
		local turned = (to[3] - was[3] + math.pi) % (2 * math.pi) - math.pi
		local many = math.max(1, math.ceil(math.sqrt((to[1] - was[1]) ^ 2 + (to[2] - was[2]) ^ 2) / 4), math.ceil(math.abs(turned) / 0.8))
		for n = 1, many do -- и по дороге между позами
			local u = n / many
			table.insert(out, { was[1] + (to[1] - was[1]) * u, was[2] + (to[2] - was[2]) * u, was[3] + turned * u, was[4] + (to[4] - was[4]) * u })
		end
		was = { to[1], to[2], was[3] + turned, to[4] }
	end
	return out
end
-- Полная сцена и тесная. yaw: поворот зверя в осях вещи. k: во сколько раз больше дворового.
return function(s: string, id: string, yaw: number, k: number): (Way?, Way?)
	local way = math.floor(yaw / (math.pi / 4) + 0.5) % 8
	local key = `{s}{id}{way}{k}`
	local old = made[key]
	if old then
		return old.full, old.tight
	end
	local all = split[s] or string.split(TRIPS[s] or "", ",")
	split[s] = all
	local best: string? = nil
	for _, turn in { 0, 4, 1, 7 } do -- у круглой вещи меряны не все стороны: напротив то же самое
		for _, one in string.split(all[INDEX[id]] or "", ".") do
			local at = string.find(one, ":", 1, true)
			if at and not best and string.find(string.sub(one, 1, at - 1), tostring((way + turn) % 8), 1, true) then
				best = string.sub(one, at + 1)
			end
		end
	end
	local text = best or ""
	local cut = string.find(text, "=", 1, true)
	local full = open(if cut then string.sub(text, 1, cut - 1) else text, k)
	local tight = if cut then open(string.sub(text, cut + 1), k) else full
	made[key] = { full = full, tight = tight }
	return full, tight
end
''')
print(len(raw), 'строк из', 2 * len(lines) * len(order))
