--!nonstrict
-- Едет сам: горка и лёд. Путь задан линией, скорость считает тяжесть и трение, тело лежит на том, что под ним. Всё от секунды сцены.
--   local r = Ride.run(k, t, { way = function(s) return x, z, yaw end, long = длина, push = с какой скоростью тронулся, hold = где начинает тормозить })   r.t: когда встал
--   way: место середины лап в осях сцены по пройденному пути s
local Kit = require(script.Parent.Kit)
local Tops = require(script.Parent.Parent.Tops)
local CF, V3, A = CFrame.new, Vector3.new, CFrame.Angles
local min, max, atan2, sin, cos, clamp = math.min, math.max, math.atan2, math.sin, math.cos, math.clamp

local Ride = {}
export type Way = (s: number) -> (number, number, number)
export type Run = { a: number, t: number, s: (number) -> number, v: (number) -> number, when: (number) -> number, top: number }

-- Высота и наклон тела в точке пути: прямая через передние и задние лапы, поднятая так, чтобы ничто между ними не торчало сквозь неё. k.slope(x, z) в осях двора: по чему едет тело, если не по самой вещи.
function Ride.under(k: any, x: number, z: number, yaw: number, t: number): (number, number)
	Kit.breathe()
	local spot, thing = k.info.spot, k.info.thing
	local half = max(1.2, 0.13 * k.h, k.foot.half * 0.9, 2 * (k.foot.front - k.foot.toe)) -- двуногий тоже переезжает край плавно, на всю ступню
	local c, d = spot * V3(x, 0, z), spot:VectorToWorldSpace(V3(sin(yaw), 0, cos(yaw))) -- середина и назад вдоль тела, в осях двора
	local cx, cz, dx, dz = c.X, c.Z, d.X, d.Z
	local slope, floor, dip = k.slope, k.floor, k.dip
	local up = {}
	for i = -4, 4 do
		local sum = 0
		for j = -1, 1 do
			local far = half * i / 4 + j * 0.12 * k.len
			local px, pz = cx + dx * far, cz + dz * far
			local y = if slope then slope(px, pz) elseif floor then floor(px, pz) else Tops.yard(thing, px, pz)
			sum += (if dip then max(0, y - dip(px, pz, t)) else y) / 3
		end
		up[i] = sum
	end
	local tan = (up[-4] - up[4]) / (2 * half) -- лицо к -z: спереди выше, значит нос вверх
	local y = -1e9
	for i = -4, 4 do
		y = max(y, up[i] + tan * half * i / 4)
	end
	return y, atan2(up[-4] - up[4], 2 * half)
end

function Ride.run(k: any, t: number, o: { way: Way, long: number, push: number, hold: number, pull: number?, rub: number?, most: number?, tilt: number?, least: number? }): Run -- least: медленнее не тормозит, упирается на ходу
	k:wait(t)
	local a, p0 = k:last()[1], k:last().y
	local way = o.way
	local list, s, v = { { 0, 0 } }, 0, o.push
	local dt, pull, rub = 1 / 60, o.pull or 46, o.rub or 5
	local top, ramp = v, max(2, math.ceil(v / 2.5))
	local lie: { { number } } = {} -- высота и наклон в каждом шаге
	while s < o.long - 0.02 and #list < 400 do
		local x, z, yaw = way(s)
		local high, slope = Ride.under(k, x, z, yaw, -1)
		table.insert(lie, { high, slope })
		if s < o.hold then
			v = clamp(v + (-pull * sin(slope) - rub) * dt, 1.2, o.most or 17)
			top = max(top, v)
		else -- тормозит ровно до конца пути
			v = max(o.least or 0.35, v - v * v / (2 * max(0.05, o.long - s)) * dt)
		end
		local go = v * (if #list < ramp then #list / ramp elseif #list < 5 * ramp then 1.125 else 1) -- трогается не за кадр, а за 0,04–0,1 с, и тут же навёрстывает отставание
		s = min(o.long, s + go * dt)
		table.insert(list, { s, go })
	end
	local n = #list
	do
		local x, z, yaw = way(s)
		local high, slope = Ride.under(k, x, z, yaw, -1)
		table.insert(lie, { high, slope })
	end
	local b = a + (n - 1) * dt
	local function get(i: number): (number) -> number
		return function(now: number): number
			local u = clamp((now - a) / dt, 0, n - 1)
			local j = math.floor(u)
			local p, q = list[j + 1], list[min(n, j + 2)]
			return p[i] + (q[i] - p[i]) * (u - j)
		end
	end
	local r: Run = { a = a, t = b, s = get(1), v = get(2), top = top, when = function(want: number): number
		for i, q in list do
			if q[1] >= want then
				return a + (i - 1) * dt
			end
		end
		return b
	end }
	local raw, soft: { { number } } = {}, {}
	local function step(i: number): { number } -- опора в шаге i; если она мнётся со временем, то в свой миг
		local q = if k.dip then raw[i] else lie[i]
		if not q then
			local x, z, yaw = way(list[i][1])
			q = { Ride.under(k, x, z, yaw, a + (i - 1) * dt) }
			raw[i] = q
		end
		return q
	end
	local function bed(i: number): { number } -- сглажено на 0,07 с в обе стороны: по граням льда тело едет, а не дрожит
		local q = soft[i]
		if not q then
			local w, high, slope, all = min(4, i - 1, n - i), 0, 0, 0
			for j = -w, w do
				local p, m = step(i + j), w + 1 - math.abs(j)
				high += p[1] * m
				slope += p[2] * m
				all += m
			end
			q = { high / all, slope / all }
			soft[i] = q
		end
		return q
	end
	local mid = k.foot.mid
	local asked, spot0, slope0 = -1e9, CF(), 0 -- в кадре об одной секунде спрашивают трое: тело, лапы и наклон
	local function place(now: number): (CFrame, number)
		if now ~= asked then
			local x, z, yaw = way(r.s(now))
			local u = clamp((now - a) / dt, 0, n - 1)
			local j = math.floor(u)
			local p, q = bed(j + 1), bed(min(n, j + 2))
			local y, slope = p[1] + (q[1] - p[1]) * (u - j), p[2] + (q[2] - p[2]) * (u - j)
			asked, spot0, slope0 = now, CF(x, y, z) * A(0, yaw, 0) * CF(0, 0, -mid), slope
		end
		return spot0, slope0
	end
	local ex, ez, eyaw = way(o.long)
	local last = CF(ex, 0, ez) * A(0, eyaw, 0) * CF(0, 0, -mid)
	table.insert(k.stops, { b, last.X, last.Z, y = place(b).Y, yaw = eyaw, how = "slide" })
	local before = k.over
	k.over = function(now: number, p: any)
		if before then
			before(now, p)
		end
		if now >= a and now <= b then
			local at = place(now)
			local u = (now - a) / 0.3
			if u < 1 then -- трогается с того места, где стоял
				at = CF(at.X, p0 + (at.Y - p0) * u * u * (3 - 2 * u), at.Z) * at.Rotation
			end
			p.at, p.drag, p.tau, p.up = at, true, nil, 0
		end
	end
	local when, here, tan = -1, CF(), 0
	local toe, turn = max(0.3, k.foot.front - k.foot.toe), k.info.spot.Rotation
	local own = k.info.spot:Inverse()
	local wide = max(1.2, 0.13 * k.h, k.foot.half) * 1.15 + 0.12 * k.len
	k.line = function(x: number, z: number, now: number): number?
		if now < a + 0.02 or now > b then
			return nil
		end
		if now ~= when then
			local c = k.path(now).at
			local _, slope = place(now)
			when, here, tan = now, c * CF(0, 0, mid), math.tan(slope) * min(1, (now - a) / 0.15)
		end
		local p = here.Rotation:Inverse() * (own * V3(x, 0, z) - V3(here.X, 0, here.Z))
		local y = max(0, here.Y - p.Z * tan)
		if math.abs(p.Z) < wide and math.abs(p.X) < k.foot.wide * 1.3 + 0.5 then
			-- Каждая ступня лежит там, где под ней опора: под своим наклоном она касается самой высокой точки под собой.
			local own, look = -1e9, here.Rotation
			for d = -1, 1, 0.5 do
				local q = V3(x, 0, z) + turn * look * V3(0, 0, d * toe)
				own = max(own, (if k.slope then k.slope(q.X, q.Z) elseif k.floor then k.floor(q.X, q.Z) else Tops.yard(k.info.thing, q.X, q.Z)) - (if k.dip then k.dip(q.X, q.Z, now) else 0) + d * toe * tan)
			end
			return max(0, own)
		end
		return if (V3(p.X, 0, p.Z)).Magnitude < 1.5 * k.h then min(y, Tops.yard(k.info.thing, x, z)) else nil -- круп и хвост над краем, который тело уже переехало: он их не поднимает
	end
	k:curve(a, b + 0.04, "pitch", function(now: number): number
		local _, slope = place(clamp(now, a, b))
		return slope * (o.tilt or 1) * clamp((now - a) / 0.15, 0, 1)
	end)
	k.incline = function(now: number): number? -- ступни лежат по склону
		if now < a or now > b then
			return nil
		end
		local _, slope = place(now)
		return slope * (o.tilt or 1)
	end
	return r
end
-- Гладкая линия: прямо по направлению yaw от точки, потом поворот дугой радиуса r на угол turn.
function Ride.arc(from: Vector3, yaw: number, straight: number, r: number, turn: number): (Way, number)
	local dir = if turn < 0 then -1 else 1
	local long = straight + r * math.abs(turn)
	return function(s: number): (number, number, number)
		local p = CF(from) * A(0, yaw, 0) * CF(0, 0, -min(s, straight))
		local w = 0
		if s > straight and turn ~= 0 then
			w = (s - straight) / r * dir
			p = p * CF(-dir * r, 0, 0) * A(0, w, 0) * CF(dir * r, 0, 0)
		end
		return p.X, p.Z, yaw + w
	end, long
end
return Ride
