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
-- spot: стоит в упряжке у двора. Отпускают (spot.free), он отряхивается, разворачивается дугой и бежит к ограде.
function Door.enter(y: any, pet: Life.Pet, track: Walk.Track, spot: any?)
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
	if spot then -- прыгает почти там, где добежал: не поперёк всего двора
		x0 = math.clamp(x0 + (spot.x - x0) * 0.75, -Walk.SIDE + body.R + 2, Walk.SIDE - body.R - 2)
	end
	local far = math.sqrt((x - x0) ^ 2 + (z - z0) ^ 2)
	local long = math.clamp(far / 32, 0.85, 1.25)
	local off = from - long -- отрыв
	local yaw = face(x0, z0, x, z)
	if spot then
		local run = math.clamp(body.run * 1.4, 15, 22)
		local dir = y.stall.dir
		local mx, mz = spot.x + (x0 - spot.x) * 0.45 + dir * 3, spot.z + (z0 - spot.z) * 0.4
		local one, two = math.sqrt((mx - spot.x) ^ 2 + (mz - spot.z) ^ 2), math.sqrt((x0 - mx) ^ 2 + (z0 - mz) ^ 2)
		local t1 = off - two / run
		local t0 = t1 - one / run - 0.18 - 0.1 * math.abs(Walk.wrap(yaw - spot.yaw)) / math.max(body.whirl / 3, 0.5)
		spot.free = t0 - 0.85
		pet.show, pet.since, pet.look = { { name = "shake", off = 0, time = 0.8, k = 1, dir = 1 } }, t0 - 0.9, 0.5
		stops = {
			{ t0 - 20, spot.x, spot.z, y = ROAD, yaw = spot.yaw }, { t0, spot.x, spot.z, y = ROAD, yaw = spot.yaw },
			{ t1, mx, mz, y = ROAD, how = "run", yaw = spot.yaw + Walk.wrap(face(mx, mz, x0, z0) - spot.yaw) * 0.7 }, { off, x0, z0, y = ROAD, how = "run", yaw = yaw },
		} :: { any }
	elseif n == Walk.DOOR.road then -- с дороги: галопом вдоль неё, дугой к ограде и с хода прыгает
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
			pet.extra, pet.show, pet.look = nil, nil, nil
		end
		return if t < from + SET then way(t) else nil
	end
end

-- Зовут в заезд: срывается с места, бежит к ограде, перемахивает её и уносится по дороге к началу трассы. Живёт дальше по своим часам (pet.shift): двор о нём уже забыл.
-- wait: через сколько заметил. Своим игрок успевает увидеть только рывок, соседи видят всё.
function Door.leave(y: any, pet: Life.Pet, wait: number, now: number)
	local body = pet.track.body
	local at = pet.act.base:ToObjectSpace(pet.at)
	local x, z, yaw = at.X, at.Z, math.atan2(-at.LookVector.X, -at.LookVector.Z)
	local since = pet.c
	local t = since + wait + (if at.Y > 0.3 then 0.55 else 0) -- лежал или стоял на вещи: сперва спрыгнет
	local sign = if pet.act.base:VectorToObjectSpace(Vector3.zAxis).X > 0 then -1 else 1 -- к началу трассы, в мире это -Z
	local run, tall = math.clamp(body.run * 1.5, 18, 26), body.tall
	local stops: { any } = { { t - 20, x, z, y = 0, yaw = yaw }, { t, x, z, y = 0, yaw = yaw } }
	local fences: { { number } } = {}
	local function hop(x1: number, z1: number, dist: number, y: number, to: number) -- чем дальше прыгать, тем выше дуга: под ней вещи
		local long = math.clamp(dist / 32, 0.8, 1.9)
		table.insert(fences, { t, t + long })
		t += long
		table.insert(stops, { t, x1, z1, y = y, how = "leap", high = 6 + tall * 0.25 + math.max(0, dist - 16) * 0.16, sink = 0.22, set = 0.28, yaw = to })
	end
	local out = -12 - body.R * 0.6
	local way = if z < 0 then nil else Walk.exit(Life.field(y), body, x, z)
	if z >= 0 then
		local px, pz = x, z
		for i = 2, if way then #way else 0 do
			local p = (way :: any)[i]
			local dx, dz = p[1] - px, p[2] - pz
			local d = math.sqrt(dx * dx + dz * dz)
			if d > 0.5 then
				local to = math.atan2(-dx, -dz)
				local turn = Walk.wrap(to - yaw)
				if i == 2 then -- разворот на месте, но уже в движении: чем круче, тем дольше
					local long = math.abs(turn) / math.clamp(body.whirl * 2, 3.5, 9)
					if math.abs(turn) > 0.7 then
						t += long
						table.insert(stops, { t, x + dx / d * 0.6, z + dz / d * 0.6, y = 0, yaw = to })
					end
					t += 0.12
				end
				yaw += turn
				px, pz = p[1], p[2]
				if p[3] then
					hop(px, pz, d, 0, yaw)
				else
					t += d / run
					table.insert(stops, { t, px, pz, y = 0, how = "run", yaw = yaw })
				end
			end
		end
		if not way then -- зажат вещами: прыгает через всё сразу
			yaw += Walk.wrap(-yaw)
			t += 0.35
			table.insert(stops, { t, x, z, y = 0, yaw = yaw })
		end
		hop(px + sign * 2, out, pz - out, ROAD, -sign * 0.5)
		x = px + sign * 2
	else
		out = z
	end
	-- Дальше галопом вдоль дороги, каждый по своей нити.
	local lane = -22 - 5 * (#(y.pets :: { any }) % 3)
	table.insert(stops, { t + 0.75, x + sign * 15, (out + lane) / 2 - 2, y = ROAD, how = "run", yaw = -sign * 1.2 })
	t += 0.75
	t += 150 / 30
	table.insert(stops, { t, x + sign * 165, lane, y = ROAD, how = "run", yaw = -sign * math.pi / 2 })
	table.insert(stops, { t + 60, x + sign * 166, lane, y = ROAD, yaw = -sign * math.pi / 2 })
	local path = Acting.path(stops)
	local go = path
	for _, one in fences do
		go = smooth(go, one[1], one[2], if body.leg == 0 then 0.3 else 0.08)
	end
	pet.extra, pet.gone, pet.parked, pet.till, pet.show, pet.look = go, true, nil, t, nil, nil
	pet.shift = pet.shift or since - now
	pet.hold, pet.off, pet.turn = nil, Vector3.zero, 0
end
-- Заезд не начался: возвращается на своё место в плане.
function Door.back(pet: Life.Pet, clock: number)
	local at = pet.act.base:ToObjectSpace(pet.at)
	local yaw = math.atan2(-at.LookVector.X, -at.LookVector.Z)
	local x, z, w = Walk.place(pet.track, clock + 2)
	local far = math.sqrt((x - at.X) ^ 2 + (z - at.Z) ^ 2)
	local till = clock + 0.3 + math.max(0.9, far / 20)
	x, z, w = Walk.place(pet.track, till)
	local y = math.min(at.Y, 0)
	local path = Acting.path({ { clock - 9, at.X, at.Z, y = y, yaw = yaw }, { clock + 0.3, at.X, at.Z, y = y, yaw = yaw }, { till, x, z, how = if far > 6 then "run" else "walk", yaw = w }, { till + 9, x, z, yaw = w } })
	pet.c, pet.gone, pet.shift, pet.till = clock, nil, nil, nil
	pet.extra = function(t: number): Acting.Place?
		if pet.c >= till then
			pet.extra = nil
		end
		return if t < till then path(t) else nil
	end
end
return Door
