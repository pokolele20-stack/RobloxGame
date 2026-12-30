--!nonstrict
-- Плоская вещь-дорожка (ледянка, ковёр): зверь стоит посреди неё как угодно, а сцена идёт вдоль.
-- find выбирает конец, куда он почти смотрит и где двор свободен на всём пути, back отводит его на начало, march ведёт по ней поставленным шагом.
local Kit = require(script.Parent.Kit)
local V3, A = Vector3.new, CFrame.Angles
local pi, min, max, abs, sin = math.pi, math.min, math.max, math.abs, math.sin

local Lanes = {}
export type Lane = { d: Vector3, yaw: number, lo: number, hi: number, at: (number) -> (number, number) }
-- Место лап при этой середине и повороте -> место зверя.
function Lanes.body(k: any, x: number, z: number, yaw: number): Vector3
	return V3(x, 0, z) - A(0, yaw, 0) * V3(0, 0, k.foot.mid)
end
-- half: полдлины вещи. lo, hi: докуда назад и вперёд от её середины можно поставить лапы. short: дальше края не выходит. over: на сколько ещё выехать за край.
function Lanes.find(k: any, half: number, short: boolean?, over: number?): Lane?
	local best: Lane?, most = nil, 0
	for _, s in { 1, -1 } do
		local d = k.thing.LookVector * s
		local yaw = Kit.face(d)
		if abs(yaw) > pi / 2 + 0.05 then
			continue
		end
		local function reach(way: number, far: number): number
			local r = 0
			while r < far do
				local p = Lanes.body(k, d.X * way * (r + 0.5), d.Z * way * (r + 0.5), yaw)
				if not Kit.free(k.info, p.X, p.Z, yaw) then
					break
				end
				r += 0.5
			end
			return min(r, far)
		end
		local f = k.foot.half
		local hi, lo = reach(1, max(half + 0.5 - f, 3.6) + (over or 0)), reach(-1, if short then max(half - 0.3 - f, 2.6) + (over or 0) else half - 0.2 + f)
		local own = hi + lo - 1.5 * abs(yaw)
		if hi + lo > 5 and own > most then
			most = own
			best = { d = d, yaw = yaw, lo = -lo, hi = hi, at = function(q: number): (number, number)
				return d.X * q, d.Z * q
			end }
		end
	end
	return best
end
-- Выросший дракон отталкивается, хлопая крыльями вниз, и концы уходят в снег: на толчке крылья подняты.
function Lanes.wings(k: any)
	if k.big and k.s == "inferno_dragon" then
		for i, q in table.clone(k.stops) do
			if q.how == "leap" then
				local up = k.stops[i - 1][1]
				k:pose(up - 0.2, up - 0.06, up + 0.06, up + 0.3, { beat = 0.7 })
			end
		end
	end
end
-- Сцена кончается за REST до конца дела: стоять после главного нечего.
Lanes.REST = 0.4
function Lanes.finish(k: any, stop: number)
	k:finish(stop + 0.02)
	local land, rest = k.stops[#k.stops - 1], k:last()
	if land and land.how == "leap" and rest.how ~= "leap" then -- допрыгнул домой к самому концу: ещё приседает на посадке, а не втыкается прямыми лапами
		rest[1] = max(rest[1], land[1] + (land.set or 0.4) + 0.02)
	end
	k.ended = min(k.ended, stop + Lanes.REST)
end
-- Главный миг длится столько, сколько дело: сцену собирают, смотрят, сколько осталось, и собирают снова с k.extra лишних секунд на повторы.
function Lanes.fit(build: (any) -> any): (any) -> any
	return function(k: any): any
		k.extra = 0
		local scene = build(k)
		local left = k.full - Lanes.REST - ((k.ended or 0) - Lanes.REST)
		if not scene or left < 0.3 or (k.hurry or 0) > 0 then
			return scene
		end
		local q = Kit.new(k.info, k.lead)
		q.extra = left
		scene = build(q)
		k.ended = q.ended
		return scene
	end
end
-- На начало дорожки: лёгкие отскакивают задом, козликом, тяжёлые переступают. Возвращает, когда готов.
function Lanes.back(k: any, t: number, l: Lane, rate: number?): number
	local x, z = l.at(l.lo)
	local p = Lanes.body(k, x, z, l.yaw)
	local far = V3(p.X, 0, p.Z).Magnitude
	if k.kind == "hand" or k.kind == "heavy" or k.s == "grove_tortoise" or far < 1.5 then
		return k:go(t, p.X, p.Z, l.yaw, (rate or 0.62) * (1 + 0.5 * (k.hurry or 0)))
	end
	local n = if far > 6.5 + 0.3 * k.h then 2 else 1
	local s = k:last()
	local at = max(t, s[1])
	for i = 1, n do
		local u = i / n
		at = k:leap(at + (if i == 1 then 0.1 else 0.04), s[2] + (p.X - s[2]) * u, s[3] + (p.Z - s[3]) * u, 0, 0.7 + 0.07 * k.h, s.yaw + (l.yaw - s.yaw) * u)
	end
	return at + 0.06
end
-- Поставленный шаг: пары лап по диагонали (у двуногого по одной), каждая нога поднимается на high (доли ноги) и встаёт точно в своё место. on(секунда, номер, нога): нога встала.
function Lanes.march(k: any, a: number, b: number, n: number, high: number, tilt: number?, on: ((number, number, any) -> ())?)
	local beat = (b - a) / n
	for _, leg in k.legs do
		local group = if #k.legs == 2 then (if leg.side > 0 then 0 else 1) elseif (leg.side > 0) == leg.front then 0 else 1
		local spots: { [number]: Vector3 } = {}
		local function stand(i: number): (number) -> Vector3 -- где стоит после i-го такта: под телом на середине опоры
			return function(): Vector3
				if not spots[i] then
					local p = k:home(leg, min(b, a + beat * (i + 0.5)))
					spots[i] = V3(p.X, k:top(p.X, p.Z), p.Z)
				end
				return spots[i]
			end
		end
		local function start(): Vector3
			if not spots[-9] then
				local p = k:home(leg, a)
				spots[-9] = V3(p.X, k:top(p.X, p.Z), p.Z)
			end
			return spots[-9]
		end
		local points: { any } = { { a, start, 0 } }
		local from: any = start
		for i = 1 + group, n, 2 do
			local t0, t1 = a + beat * (i - 1), a + beat * i
			local was, to = from, stand(i)
			table.insert(points, { t0 + 0.02, was, 0 })
			table.insert(points, { t0 + beat * 0.55, function(): Vector3
				return was(0):Lerp(to(0), 0.62) + V3(0, high * k.len, 0)
			end, tilt or -0.5 })
			table.insert(points, { t1, to, 0, hit = true })
			if on then
				on(t1, i, leg)
			end
			from = to
		end
		k.paws[leg.name] = k.paws[leg.name] or {}
		table.insert(points, { b + 0.02, from, 0 })
		table.insert(k.paws[leg.name], { from = a, to = b + 0.28, l = leg, points = points })
	end
end
-- Качает корпусом и головой в такт шагу.
function Lanes.bob(k: any, a: number, b: number, n: number, name: string, amp: number, late: number?, double: boolean?)
	local w = pi * n / (b - a) * (if double then 2 else 1)
	k:curve(a, b, name, function(t: number): number
		return amp * sin(w * (t - a) - (late or 0)) * Kit.hill(t, a, a + 0.25, b - 0.25, b)
	end)
end
-- Держит позу и живёт: дышит, переминается, водит головой. Каждый канал ходит своим ходом, чтобы разом не замирали. q: канал -> размах.
local PACE = { chest = 1, lift = 1, neck = 1.13, roll = 0.62, slide = 0.8, look = 0.71, tilt = 0.9, whip = 1.4, arms = 1.2, spread = 1.3, pitch = 0.87, chestY = 0.55 }
function Lanes.live(k: any, a: number, b: number, w: number, q: { [string]: number })
	local soft = min(0.15, (b - a) / 3)
	for name, amp in q do
		local rate = w * (PACE[name] or 1)
		k:curve(a, b, name, function(t: number): number
			return amp * sin(rate * (t - a)) * Kit.hill(t, a, a + soft, b - soft, b)
		end)
	end
end
return Lanes
