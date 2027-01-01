--!strict
-- Как зверь приходит во двор: бежит по дороге после заезда, выпрыгивает от гнёзд, где только что появился, или с настила, когда дождался места.
-- Когда и куда он встанет, решает сервер (Walk.add, дверь n), здесь только дорога до этого места. Дальше его ведёт план.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shared = ReplicatedStorage:WaitForChild("Shared")
local Plots = require(Shared:WaitForChild("Plots"))
local Walk = require(Shared:WaitForChild("Walk"))
local Acting = require(script.Parent.Acting)
local Life = require(script.Parent.YardLife)

local Door = {}
local ROAD, DECK = -0.45, 0.35 -- дорога и настил от снега двора
local SET = 0.32 -- посадка

-- Отрыв и посадка не за один кадр. Парящему не от чего оттолкнуться, у него разгон дольше.
local function smooth(way: (number) -> Acting.Place, a: number, b: number, soft: number): (number) -> Acting.Place
	local r = math.min(0.5, soft / (b - a))
	return function(t: number): Acting.Place
		local u = (t - a) / (b - a)
		if u <= 0 or u >= 1 then
			return way(t)
		end
		local v = if u < r then u * u / (2 * r) elseif u > 1 - r then 1 - r - (1 - u) ^ 2 / (2 * r) else u - r / 2
		local place = way(a + v / (1 - r) * (b - a))
		place.tau = u
		return place
	end
end

-- Ведёт нового жильца до его места. Опоздал (план пришёл поздно): начинает с середины дороги, а не у порога.
function Door.enter(y: any, pet: Life.Pet, track: Walk.Track)
	local n, x, z, from = track.n, track.x, track.z, track.from
	if n == 0 then
		return
	end
	local side = Plots.side(y.plot)
	local body = track.body
	local soft = if body.leg == 0 then 9 else 0.08
	local x0, z0, y0, high = 0, -11 - body.R * 0.5, ROAD, 8 + body.tall * 0.25
	local stops: { any } = {}
	local function face(ax: number, az: number, bx: number, bz: number): number
		return math.atan2(ax - bx, az - bz)
	end
	if n == Walk.DOOR.deck then
		x0, z0, y0, high = math.clamp(x, -4, 4), 106 + body.R * 0.4, DECK, 8 + body.tall * 0.25
	elseif n == Walk.DOOR.nest then
		x0 = -side * 17
	else
		x0 = x * 0.5
	end
	local far = math.sqrt((x - x0) ^ 2 + (z - z0) ^ 2)
	local long = math.clamp(far / 32, 0.85, 1.25)
	local off = from - long -- отрыв
	local yaw = face(x0, z0, x, z)
	if n == Walk.DOOR.road then -- с дороги: галопом вдоль неё, дугой к ограде и с хода прыгает
		local way = side * -1
		local run = math.clamp(body.run * 1.5, 18, 26)
		local a: { number }, b: { number } = { x0 + way * 9, z0 - 4 }, { x0 + way * 62, z0 - 9 }
		local t1 = off - 0.02 - math.sqrt(81 + 16) / run
		local t2 = t1 - 53 / run
		stops = {
			{ t2 - 9, b[1], b[2], y = ROAD, how = "run" }, { t2, b[1], b[2], y = ROAD, how = "run", yaw = face(b[1], b[2], a[1], a[2]) },
			{ t1, a[1], a[2], y = ROAD, how = "run", yaw = face(b[1], b[2], x0, z0) }, { off, x0, z0, y = ROAD, how = "run", yaw = yaw },
		} :: { any }
	else -- стоит, оглядывается на свой новый двор, разворачивается и прыгает
		stops = { { off - 9, x0, z0, y = y0, yaw = yaw + 0.9 }, { off - 0.75, x0, z0, y = y0, yaw = yaw + 0.9 }, { off - 0.3, x0, z0, y = y0, yaw = yaw }, { off, x0, z0, y = y0, yaw = yaw } } :: { any }
	end
	table.insert(stops, { from, x, z, "leap", how = "leap", high = high, yaw = track.w, sink = 0.34, set = SET })
	table.insert(stops, { from + 9, x, z, yaw = track.w })
	local way = smooth(Acting.path(stops), off, from, soft)
	pet.extra = function(t: number): Acting.Place?
		if pet.c >= from + SET then -- спрашивают и про будущее: кончилось, только когда до конца дошёл сам зверь
			pet.extra = nil
		end
		return if t < from + SET then way(t) else nil
	end
end
return Door
