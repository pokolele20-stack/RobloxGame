--!strict
-- Как зверь приходит во двор и уходит из него: из упряжки, с дороги, с настила (дождался места, кончил тренировку), от гнезда, где только что появился.
-- Бежит по земле: через открытый проём рядом с гнёздами, у задней ограды через калитку. Бордюр лёгкие перемахивают с хода, тяжёлые переступают (Kerb.LEAP).
-- Когда и куда он встанет, решает сервер (Walk.add, дверь n), здесь только дорога до этого места. Дальше его ведёт план.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shared = ReplicatedStorage:WaitForChild("Shared")
local Kerb = require(Shared:WaitForChild("Kerb"))
local Plots = require(Shared:WaitForChild("Plots"))
local Walk = require(Shared:WaitForChild("Walk"))
local Acting = require(script.Parent.Acting)
local Life = require(script.Parent.YardLife)

local Door = {}
local GO, STOP = 46, 30 -- как резко срывается с места и как тормозит
local BEND = 5 -- на скольких stud срезан угол
local SINK, SET = 0.16, 0.24 -- присед перед прыжком с хода и посадка

local function slots(y: any): number
	return (y.player:GetAttribute("NestSlots") :: number?) or 3
end
export type Ride = { place: (number) -> Acting.Place, from: number, till: number, land: (number, number) -> number } -- from: тронулся, till: добежал
-- Бег по кривой с секунды t0. yaw: куда смотрел, пока стоял. last: куда повернётся, когда встанет (нет: бежит не останавливаясь).
local function ride(y: any, pet: Life.Pet, points: { Kerb.Point }, v: number, t0: number, yaw: number, last: number?, high: number?): Ride
	local body, side, many = pet.track.body, Plots.side(y.plot), slots(y)
	local F = Life.field(y)
	local leaps = Kerb.LEAP[pet.s] == true
	local trail = Kerb.trail(points, BEND)
	local land = Kerb.land(side, many, if leaps then nil else F)
	if leaps then
		Kerb.over(trail, Kerb.ground(side, many, F), F, body, v)
		Kerb.hop(trail, body, v)
	end
	local rise = Kerb.rise(trail, body, land)
	local pace, long = Kerb.pace(trail.long, v, GO, if last then STOP else 0)
	local function when(s: number): number -- на какой секунде пробежит столько
		local a, b = 0, long + 9
		for _ = 1, 24 do
			local m = (a + b) / 2
			if pace(m) < s then
				a = m
			else
				b = m
			end
		end
		return a
	end
	local hops: { { number } } = {}
	for _, hop in trail.hops do
		table.insert(hops, { when(hop[1]), when(hop[2]), hop[3], rise(hop[1]), rise(hop[2]) })
	end
	local _, _, first = Kerb.at(trail, 0)
	local _, _, final = Kerb.at(trail, trail.long)
	local turn = Walk.wrap(yaw - first)
	local twirl = if last then Walk.wrap(last - final) else 0
	local rest = if last then math.max(0.25, math.abs(twirl) / math.clamp(body.whirl * 1.6, 2, 6)) else 0
	local function ease(u: number): number
		u = math.clamp(u, 0, 1)
		return u * u * (3 - 2 * u)
	end
	local function place(c: number): Acting.Place
		local t = c - t0
		local s = pace(t)
		local x, z, w = Kerb.at(trail, s)
		local h = rise(s)
		if high and high > 0.05 then -- стоял на вещи: сперва сходит
			h += high * (1 - ease((t + 0.45) / 0.45))
		end
		w += turn * (1 - ease(t / 0.4)) + twirl * ease((t - long + 0.15) / (rest + 0.15))
		local speed = if t > 0 and t < long then (pace(t + 0.02) - pace(t - 0.02)) / 0.04 else 0
		local out: Acting.Place = { at = CFrame.new(x, h, z) * CFrame.Angles(0, w, 0), mood = if speed > 1 then "run" else "idle", speed = speed, tau = nil, up = 0, drag = false }
		for _, hop in hops do
			if t > hop[1] - SINK and t < hop[1] then
				out.tau = (t - hop[1]) / SINK
			elseif t >= hop[1] and t < hop[2] then
				local u = (t - hop[1]) / (hop[2] - hop[1])
				out.tau, out.up = u, 4 * hop[3] * u * (1 - u)
				out.at = CFrame.new(x, hop[4] + (hop[5] - hop[4]) * u + out.up, z) * CFrame.Angles(0, w, 0)
			elseif t >= hop[2] and t < hop[2] + SET then
				out.tau = 1 + (t - hop[2]) / SET
			end
		end
		return out
	end
	return { place = place, from = t0, till = t0 + long + rest, land = land }
end
-- Дорога, на которой он ни в кого не врежется: пробует выйти правее, левее или чуть позже. Тесно везде: берёт, где теснее всего меньше.
local LANE, LATE, SLOW = { 0, 7, -7, 14, -14 }, { 0, 0.3, 0.65, 1.05, 1.5, 2.1, 2.8 }, { 1, 0.75 }
local ROOM = 0.3
type Seen = { body: Walk.Body, at: (number) -> (number?, number, number) }
-- Где каждый сосед будет на секунде t. Второе: когда добежит последний из них.
local function seen(y: any, pet: Life.Pet): ({ Seen }, number)
	local out: { Seen }, till = {}, 0
	for _, o: Life.Pet in y.pets do
		local r: Ride? = o.ride
		if r and o ~= pet and not o.gone then
			till = math.max(till, r.till)
		end
		if o == pet or o.c < -1e8 or o.gone and not r then
			continue
		end
		local spot: any = if o.parked and y.stall then y.stall.at(o.role) else nil
		table.insert(out, { body = o.track.body, at = function(t: number): (number?, number, number)
			if spot then
				if spot.free and t > spot.free + 3 then
					return nil, 0, 0 -- дальше он сам бежит и сам смотрит
				end
				return spot.x, spot.z, spot.yaw
			elseif r and t < r.till then
				local at = r.place(t).at
				return at.X, at.Z, math.atan2(-at.LookVector.X, -at.LookVector.Z)
			end
			local x, z, w = Walk.place(o.track, t)
			return x, z, w
		end })
	end
	return out, till
end
local function choose(y: any, pet: Life.Pet, make: (number, number) -> Ride): Ride
	local was = os.clock()
	local body = pet.track.body
	local list, last = seen(y, pet)
	local function bump(go: Ride, late: number, most: number): number
		local worst = 0
		for t = go.from, math.min(math.max(go.till, last - late), go.from + 9), 0.16 do -- и пока уже стоит: мимо него ещё бегут
			local place = go.place(t).at
			local yaw = math.atan2(-place.LookVector.X, -place.LookVector.Z)
			for _, o in list do
				local x, z, w = o.at(t + late)
				if x then
					worst = math.max(worst, Kerb.clash(body, place.X, place.Z, yaw, o.body, x, z, w) + ROOM)
				end
			end
			if worst > most then
				break
			end
		end
		return worst
	end
	local best: Ride, when, least = nil :: any, 0, math.huge
	for k, slow in SLOW do
		for i, lane in LANE do
			local go = make(lane, slow)
			for _, late in LATE do
				local cost = late * 0.8 + i * 0.1 + k * 0.4
				if cost < least then
					local score = bump(go, late, (least - cost) / 4) * 4 + cost
					if score < least then
						best, when, least = go, late, score
					end
				end
			end
		end
		if least < 2.5 then
			break
		end
	end
	if _G.DoorSay then print('тесно', pet.s, least, when, 'мс', (os.clock() - was) * 1000) end
	local place, late = best.place, when
	return { place = if late == 0 then place else function(c: number): Acting.Place
		return place(c - late)
	end, from = best.from + late, till = best.till + late, land = best.land }
end
-- Отдаёт зверя дороге, в конце возвращает плану. Если план за это время ушёл вперёд, догоняет его плавно.
local function lead(pet: Life.Pet, go: Ride)
	pet.land, pet.ride = go.land, go
	pet.extra = function(t: number): Acting.Place?
		if pet.c >= go.till then -- спрашивают и про будущее: кончилось, только когда до конца дошёл сам зверь
			pet.extra, pet.show, pet.look, pet.land, pet.ride = nil, nil, nil, nil, nil
			local p = go.place(go.till).at
			local x, z, w = Walk.place(pet.track, pet.c)
			pet.off = Vector3.new(p.X - x, 0, p.Z - z)
			pet.turn = Walk.wrap(math.atan2(-p.LookVector.X, -p.LookVector.Z) - w)
			local leg = pet.track.legs[1]
			if leg and leg.a - pet.c > 1.2 then -- ждёт, пока вбегут остальные: оглядывается на них
				local side = if p.X > 0 then 1 else -1
				pet.since = pet.c
				pet.show = { { name = "yard_wag", off = 0.1, time = 1.3, k = 1, dir = side }, { name = "look", off = 1.1, time = 1.3, k = 0.9, dir = side }, { name = "yard_listen", off = 2.5, time = 1.6, k = 0.5, dir = -side } } :: { any }
			end
		end
		return if t < go.till then go.place(t) else nil
	end
end
local function back(points: { Kerb.Point }): { Kerb.Point }
	local out = {}
	for i = #points, 1, -1 do
		table.insert(out, points[i])
	end
	return out
end
-- Откуда он прибежит и какой дорогой. Число: на сколько правее или левее выйти к проёму.
function Door.way(y: any, track: Walk.Track, spot: any?): (number) -> { Kerb.Point }
	local body, side, many, F = track.body, Plots.side(y.plot), slots(y), Life.field(y)
	local deck = track.n == Walk.DOOR.deck
	local out = Kerb.search(side, many, F, body, track.x, track.z, deck and not spot)
	return function(lane: number): { Kerb.Point }
		if spot then
			local way = back(out(spot.x + side * 5 + lane))
			table.insert(way, 1, { spot.x + side * 2.5, spot.z + (way[1][2] - spot.z) * 0.08 })
			table.insert(way, 1, { spot.x, spot.z })
			return way
		elseif deck then
			local way = back(out(math.clamp(track.x + lane, -3, 3)))
			table.insert(way, 1, { way[1][1], 108 + body.back })
			return way
		elseif track.n == Walk.DOOR.nest then
			local x = -side * (38 - 10.5 * (if many > 4 then 1.5 else many) - (if many > 4 then 0 else 6 + body.w))
			local way = back(out(x))
			while #way > 2 and way[2][2] < -3.5 do
				table.remove(way, 1)
			end
			way[1] = { way[1][1], -4 }
			return way
		end
		local way = back(out(side * 10 + lane))
		table.insert(way, 1, { way[1][1] + side * 9, -19 })
		table.insert(way, 1, { way[1][1] + side * 52, -21 })
		return way
	end
end

-- Ведёт нового жильца до его места. Опоздал (план пришёл поздно): начинает с середины дороги, а не у порога.
-- spot: стоит в упряжке у двора. Отпускают (spot.free), он отряхивается и сразу срывается с места: вперёд из постромок, дугой к проёму.
-- Вернёт, на какой секунде он добежит.
function Door.enter(y: any, pet: Life.Pet, track: Walk.Track, spot: any?, start: number?): number
	local n, from = track.n, track.from
	if n == 0 then
		return from
	end
	local way = Door.way(y, track, spot)
	local v = Kerb.run(track.body)
	local go = choose(y, pet, function(lane: number, slow: number): Ride
		local points = way(lane)
		local yaw = if spot then spot.yaw else math.atan2(points[1][1] - points[2][1], points[1][2] - points[2][2])
		if start then
			return ride(y, pet, points, v * slow, start, yaw, track.w)
		end
		local one = ride(y, pet, points, v, 0, yaw, track.w)
		return ride(y, pet, points, v, from - one.till, yaw, track.w)
	end)
	if spot and start and go.from > start + 0.5 then -- пропускает остальных: не стоит столбом, провожает их взглядом
		local show: { any } = pet.show :: any or {}
		local at, n2 = start - (pet.since or start) + 0.1, 0
		while at + 0.7 < go.from - (pet.since or start) do
			n2 += 1
			local long = math.min(1.1, go.from - (pet.since or start) - at)
			table.insert(show, { name = if n2 % 2 == 1 then "look" else "yard_snort", off = at, time = long, k = 1, dir = if track.x > 0 then 1 else -1 })
			at += long + 0.1
		end
		pet.show = show :: any
	end
	lead(pet, go)
	return go.till
end

-- Зовут в заезд: срывается с места, бежит к проёму и уносится по дороге к началу трассы. Живёт дальше по своим часам (pet.shift): двор о нём уже забыл.
-- wait: через сколько заметил. Своим игрок успевает увидеть только рывок, соседи видят всё.
function Door.leave(y: any, pet: Life.Pet, wait: number, now: number)
	local body, side, many = pet.track.body, Plots.side(y.plot), slots(y)
	local at = pet.act.base:ToObjectSpace(pet.at)
	local x, z, yaw = at.X, at.Z, math.atan2(-at.LookVector.X, -at.LookVector.Z)
	local since = pet.c
	local high = if z > 0 then at.Y else 0
	local t = since + wait + (if high > 0.3 then 0.45 else 0) -- лежал или стоял на вещи: сперва сойдёт
	local sign = if pet.act.base:VectorToObjectSpace(Vector3.zAxis).X > 0 then -1 else 1 -- к началу трассы, в мире это -Z
	local lane = -19 - 5 * (#(y.pets :: { any }) % 3)
	local out = if z > Kerb.NEAR then Kerb.search(side, many, Life.field(y), body, x, z) else nil
	local go = choose(y, pet, function(shift: number, slow: number): Ride
		local way: { Kerb.Point } = if out then out(x + sign * 6 + shift) else { { x, z } }
		local p = way[#way]
		table.insert(way, { p[1] + sign * 8, (math.min(p[2], -13) + lane) / 2 })
		table.insert(way, { p[1] + sign * 24, lane })
		table.insert(way, { p[1] + sign * 165, lane })
		-- Разворот на месте, но уже в движении: чем круче, тем дольше.
		local d = math.min(#way, 4)
		local to = math.atan2(x - way[d][1], z - way[d][2])
		local turn = Walk.wrap(to - yaw)
		local spin = if math.abs(turn) > 0.7 then math.abs(turn) / math.clamp(body.whirl * 2, 3.5, 9) else 0
		local one = ride(y, pet, way, math.clamp(body.run * 1.5, 16, 26) * slow, t + spin, to, nil, high)
		if spin > 0 then
			local place, since, long = one.place, t, spin
			one.place = function(c: number): Acting.Place
				local p2 = place(c)
				if c < since + long then
					local u = math.clamp((c - since) / long, 0, 1)
					p2.at = CFrame.new(p2.at.Position) * CFrame.Angles(0, yaw + turn * u * u * (3 - 2 * u), 0)
				end
				return p2
			end
		end
		return one
	end)
	pet.land, pet.ride = go.land, go
	pet.extra = go.place
	pet.gone, pet.parked, pet.till, pet.show, pet.look = true, nil, go.till, nil, nil
	pet.shift = pet.shift or since - now
	pet.hold, pet.off, pet.turn = nil, Vector3.zero, 0
end
-- Заезд не начался или план пришёл поздно: возвращается на своё место в плане. Вышел за проём: тем же проёмом и назад.
function Door.back(y: any, pet: Life.Pet, clock: number)
	local at = pet.act.base:ToObjectSpace(pet.at)
	local yaw = math.atan2(-at.LookVector.X, -at.LookVector.Z)
	local track = pet.track
	local x, z, w = Walk.place(track, clock + 2.5)
	local body = track.body
	local way: { Kerb.Point }
	local far = math.sqrt((x - at.X) ^ 2 + (z - at.Z) ^ 2)
	if at.Z < 1 then
		way = back(Kerb.out(Plots.side(y.plot), slots(y), Life.field(y), body, x, z, at.X))
		while #way > 2 and way[1][2] < at.Z + 1 and math.abs(way[1][1] - at.X) < 4 do
			table.remove(way, 1)
		end
		table.insert(way, 1, { at.X, at.Z })
	else
		way = { { at.X, at.Z }, { x, z } }
	end
	local to = if #way > 2 then math.atan2(at.X - way[3][1], at.Z - way[3][2]) else math.atan2(at.X - x, at.Z - z)
	local turn = Walk.wrap(to - yaw)
	local long = if far > 2 and math.abs(turn) > 0.5 then math.abs(turn) / math.clamp(body.whirl * 2, 3, 8) else 0
	pet.c, pet.gone, pet.shift, pet.till = clock, nil, nil, nil
	local go = ride(y, pet, way, if far > 9 then Kerb.run(body) else body.speed, clock + 0.15 + long, if far > 2 then to else yaw, w)
	local place = go.place
	go.place = function(c: number): Acting.Place
		local p = place(c)
		if long > 0 and c < clock + 0.15 + long then
			local u = math.clamp((c - clock - 0.15) / long, 0, 1)
			p.at = CFrame.new(p.at.Position) * CFrame.Angles(0, yaw + turn * u * u * (3 - 2 * u), 0)
		end
		return p
	end
	lead(pet, go)
end
return Door
