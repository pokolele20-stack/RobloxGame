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
function Path.curve(d: number, plain: boolean?, side: number?): (number, number)
	local x, y = Track.curve(d, plain)
	return x + aside(d, side), y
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
function Path.off(d: number, x: number): number
	return math.min(math.abs(x - (Path.curve(d, nil, -1))), math.abs(x - (Path.curve(d, nil, 1))))
end

-- plain: земля вокруг горки, а не сама горка. side: дорога развилки, 0 это земля посередине между ними.
function Path.frame(d: number, x: number?, y: number?, plain: boolean?, side: number?): CFrame
	plain = plain or Path.flat -- в гонке вдвоём горок нет
	d += Path.fore
	local cx, cy = Path.curve(d, plain, side)
	local ax, ay = Path.curve(d - 3, plain, side)
	local bx, by = Path.curve(d + 3, plain, side)
	local pos = Vector3.new(cx, cy, Path.START_Z - d)
	return CFrame.lookAt(pos, pos + Vector3.new((bx - ax) / 6, (by - ay) / 6, -1)) * CFrame.new((x or 0) + Path.lane, y or 0, 0)
end
return Path
