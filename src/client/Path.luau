--!strict
-- Расстояние d и смещение вбок x -> точка и направление в мире. Трасса уходит от лагеря по -Z.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shared = ReplicatedStorage:WaitForChild("Shared")
local Track = require(Shared:WaitForChild("Track"))
local Fork = require(Shared:WaitForChild("Fork"))
-- fore и lane сдвигают вперёд и вбок всё, что ставится через Path.frame: так гонка вдвоём рисует дорожку соперника. Обычно нули.
-- flat: трасса без горок, развилок и дуг. seed: чья трасса построена, без неё дорога идёт без развилок и дуг.
-- hold: на какой из двух дорог развилки стоит то, что ставят сейчас. Без него дорога та, по которой едут сани.
local Path = { fore = 0, lane = 0, flat = false, seed = nil :: number?, hold = nil :: number? }
Path.START_Z = -190

-- Дорога, на которой сани: -1 левая, 1 правая. До выбора ведёт на ту, чья полоса под ними, и перетекает, если они перестроились.
local lean: { [number]: number } = {}
function Path.load(seed: number?)
	if Path.seed ~= seed then
		Path.seed = seed
		table.clear(lean)
	end
end
function Path.steer(d: number, lane: number, way: { [number]: number }, dt: number)
	local f = if Path.seed then Track.forkOver(Path.seed, d - 60, d + 500) else nil
	if f then
		local to = way[f.id] or Fork.side(f, lane)
		local now = lean[f.id] or to
		lean[f.id] = now + (to - now) * (1 - math.exp(-dt * 8))
	end
end

-- На сколько дуга и развилка уводят дорогу вбок. side: середина самой дороги развилки, как она лежит на земле.
local function aside(d: number, side: number?): number
	local seed = Path.seed
	if not seed or Path.flat then
		return 0
	end
	local f = Track.forkOver(seed, d, d)
	if f then
		if side then
			return side * Fork.apart(f, d)
		end
		return if d < f.at then 0 else (Path.hold or lean[f.id] or f.open) * (Fork.apart(f, d) - Fork.base(f, d))
	end
	local b = Track.bendAt(seed, d)
	return if b then Fork.bend(b, d) else 0
end
-- Крутые повороты (Fork.Turn) этой трассы. В них дорога разворачивается, а d остаётся длиной пути, поэтому после них точка d ближе к лагерю по Z, чем раньше.
-- Обратно, из точки мира в d, считает Path.near: вычитать Z самому нельзя.
local NONE: { Fork.Turn } = {}
local function turns(): { Fork.Turn }
	return if Path.seed and not Path.flat then Track.turnsOf(Path.seed) else NONE
end
local EVEN = 100 -- на столько до поворота и после него дорога выравнивается по высоте: земля вокруг него одной плитой
-- Третье число: расстояние вдоль -Z.
function Path.curve(d: number, plain: boolean?, side: number?): (number, number, number)
	local x, y = Track.curve(d, plain)
	local shift, lost = 0, 0
	for _, t in turns() do
		if d > t.to + EVEN then
			shift, lost = t.shift, t.lost
			continue
		elseif d < t.from - EVEN then
			break
		end
		local _, a = Track.curve(t.from)
		local _, b = Track.curve(t.to)
		local u = math.clamp(math.min(d - t.from, t.to - d) / EVEN + 1, 0, 1)
		y += ((a + b) / 2 - y) * u * u * (3 - 2 * u)
		if d > t.to then
			shift, lost = t.shift, t.lost
		elseif d > t.from then
			local at = (d - t.from) / (t.to - t.from) * (#t.way - 1)
			local i = math.min(#t.way - 1, math.floor(at) + 1)
			local p, q = t.way[i], t.way[i + 1]
			at -= i - 1
			return p.x + (q.x - p.x) * at, y, p.z + (q.z - p.z) * at
		end
		break
	end
	return x + shift + aside(d, side), y, d - lost
end
-- Крутизна дороги здесь: 1 круче всего направо, -1 налево, 0 вне крутых поворотов.
function Path.steep(d: number): number
	for _, t in turns() do
		if d < t.to then
			return if d > t.from then Fork.steep(t, d) else 0
		end
	end
	return 0
end

-- Где на дороге точка мира: её d. Рядом с крутым поворотом ищется ближайшее место ломаной, иначе хватает Z.
local WIDE = 60
function Path.near(p: Vector3): number
	local z = Path.START_Z - p.Z
	local lost = 0
	for _, t in turns() do
		local last = t.way[#t.way]
		if z < t.z - WIDE then
			break
		elseif z < last.z + WIDE then
			local best, d = math.huge, z + lost
			local step = (t.to - t.from) / (#t.way - 1)
			for i, q in t.way do
				local far = (q.x - p.X) ^ 2 + (q.z - z) ^ 2
				if far < best then
					best, d = far, t.from + (i - 1) * step + (p.X - q.x) * math.sin(q.h) + (z - q.z) * math.cos(q.h)
				end
			end
			return d
		end
		lost = t.lost
	end
	return z + lost
end

-- На сколько дорога саней отошла от середины развилки: в этих x стоят деревья и вал.
function Path.shift(d: number): number
	return if Path.seed and not Path.flat and Track.forkOver(Path.seed, d, d) then aside(d) else 0
end
-- На сколько дальше обычного от середины едут сразу после развилки: их полоса ещё не вернулась на место.
function Path.room(d: number): number
	local f = if Path.seed and not Path.flat then Track.forkOver(Path.seed, d, d) else nil
	return if f then Fork.base(f, d) else 0
end
-- Как далеко точка мира от середины ближайшей дороги.
function Path.off(p: Vector3): number
	local d, x = Path.near(p), p.X
	for _, t in turns() do
		if d > t.from and d < t.to then
			local cx, _, cz = Path.curve(d)
			return math.sqrt((cx - x) ^ 2 + (cz + p.Z - Path.START_Z) ^ 2)
		end
	end
	return math.min(math.abs(x - (Path.curve(d, nil, -1))), math.abs(x - (Path.curve(d, nil, 1))))
end

-- plain: земля вокруг горки, а не сама горка. side: дорога развилки, 0 это земля посередине между ними.
function Path.frame(d: number, x: number?, y: number?, plain: boolean?, side: number?): CFrame
	plain = plain or Path.flat -- в гонке вдвоём горок нет
	d += Path.fore
	local cx, cy, cz = Path.curve(d, plain, side)
	local ax, ay, az = Path.curve(d - 3, plain, side)
	local bx, by, bz = Path.curve(d + 3, plain, side)
	local pos = Vector3.new(cx, cy, Path.START_Z - cz)
	return CFrame.lookAt(pos, pos + Vector3.new((bx - ax) / 6, (by - ay) / 6, (az - bz) / 6)) * CFrame.new((x or 0) + Path.lane, y or 0, 0)
end
return Path
