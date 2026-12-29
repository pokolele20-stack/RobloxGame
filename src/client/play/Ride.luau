--!strict
-- Едет сам: горка и лёд. Путь задан линией, скорость считает тяжесть и трение, тело лежит на том, что под ним. Всё от секунды сцены.
--   local r = Ride.run(k, t, { way = function(s) return x, z, yaw end, long = длина, push = с какой скоростью тронулся, hold = где начинает тормозить })   r.t: когда встал
--   way: место середины лап в осях сцены по пройденному пути s
local CF, V3, A = CFrame.new, Vector3.new, CFrame.Angles
local min, max, atan2, sin, clamp = math.min, math.max, math.atan2, math.sin, math.clamp

local Ride = {}
export type Way = (s: number) -> (number, number, number)
export type Run = { a: number, t: number, s: (number) -> number, v: (number) -> number, when: (number) -> number, top: number }

-- Высота под передними и задними лапами в точке пути: средняя и наклон.
function Ride.under(k: any, x: number, z: number, yaw: number, t: number): (number, number)
	local f = k.foot
	local look = A(0, yaw, 0)
	local half = max(0.6, f.half * 0.9)
	local function high(along: number): number
		local sum = 0
		for i = -2, 2 do
			local at = V3(x, 0, z) + look * V3(0, 0, along + i * 0.16 * k.len)
			local p = k:yard(at)
			local up = if k.floor then k.floor(p.X, p.Z) else k:top(at.X, at.Z)
			sum += (if k.dip then max(0, up - k.dip(p.X, p.Z, t)) else up) / 5
		end
		return sum
	end
	local a, b = high(-half), high(half)
	return (a + b) / 2, atan2(a - b, 2 * half)
end

function Ride.run(k: any, t: number, o: { way: Way, long: number, push: number, hold: number, pull: number?, rub: number?, most: number?, tilt: number? }): Run
	k:wait(t)
	local a = k:last()[1]
	local way = o.way
	local list, s, v = { { 0, o.push } }, 0, o.push
	local dt, pull, rub = 1 / 60, o.pull or 46, o.rub or 5
	local top = v
	while s < o.long - 0.02 and #list < 400 do
		local x, z, yaw = way(s)
		local _, slope = Ride.under(k, x, z, yaw, -1)
		if s < o.hold then
			v = clamp(v + (-pull * sin(slope) - rub) * dt, 1.2, o.most or 17)
			top = max(top, v)
		else -- тормозит ровно до конца пути
			v = max(0.35, v - v * v / (2 * max(0.05, o.long - s)) * dt)
		end
		s = min(o.long, s + v * dt)
		table.insert(list, { s, v })
	end
	local n = #list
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
	local mid = k.foot.mid
	local function place(now: number): (CFrame, number)
		local x, z, yaw = way(r.s(now))
		local y, slope = Ride.under(k, x, z, yaw, now)
		return CF(x, y, z) * A(0, yaw, 0) * CF(0, 0, -mid), slope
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
			p.at, p.drag, p.tau, p.up = place(now), true, nil, 0
		end
	end
	k:curve(a, b + 0.04, "pitch", function(now: number): number
		local _, slope = place(clamp(now, a, b))
		return slope * (o.tilt or 1)
	end)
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
