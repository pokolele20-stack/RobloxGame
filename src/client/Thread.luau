--!strict
-- Кривая для длинного тела: червь идёт по своей дуге, лапа осьминога тянется до ряда. Точки гладко соединяются, на любой доле длины берётся место и направление.
export type Curve = { p: { Vector3 }, s: { number }, long: number }

local Thread = {}
local STEPS = 7 -- отрезков между соседними точками

-- keep: старая кривая, её таблицы пойдут под новую.
function Thread.curve(points: { Vector3 }, keep: Curve?): Curve
	local c: Curve = keep or { p = {}, s = {}, long = 0 }
	local n, long = 0, 0
	local last: Vector3? = nil
	for i = 1, #points - 1 do
		local a, b = points[i], points[i + 1]
		local before, after = points[i - 1] or a * 2 - b, points[i + 2] or b * 2 - a
		for k = if i == 1 then 0 else 1, STEPS do
			local u = k / STEPS
			local v = u * u
			local w = v * u
			local at = (a * 2 + (b - before) * u + (before * 2 - a * 5 + b * 4 - after) * v + (a * 3 - before - b * 3 + after) * w) * 0.5
			if last then
				long += (at - last).Magnitude
			end
			last = at
			n += 1
			c.p[n], c.s[n] = at, long
		end
	end
	for i = n + 1, #c.p do
		c.p[i], c.s[i] = nil :: any, nil :: any
	end
	c.long = long
	return c
end

-- Место и направление на расстоянии s от начала. За концами кривая идёт прямо.
function Thread.at(c: Curve, s: number): (Vector3, Vector3)
	local list, n = c.s, #c.s
	local lo, hi = 1, n
	while hi - lo > 1 do
		local mid = (lo + hi) // 2
		if list[mid] <= s then
			lo = mid
		else
			hi = mid
		end
	end
	local a, b = c.p[lo], c.p[hi]
	local gap = math.max(list[hi] - list[lo], 1e-4)
	local dir = (b - a) / gap
	-- Направление тоже гладкое: между серединами соседних отрезков.
	local u = (s - list[lo]) / gap
	local way = dir
	if u < 0.5 and lo > 1 then
		way = dir:Lerp((a - c.p[lo - 1]) / math.max(list[lo] - list[lo - 1], 1e-4), 0.5 - math.max(u, 0))
	elseif u > 0.5 and hi < n then
		way = dir:Lerp((c.p[hi + 1] - b) / math.max(list[hi + 1] - list[hi], 1e-4), math.min(u, 1) - 0.5)
	end
	return a + dir * (s - list[lo]), way.Unit
end

-- Кость на кривой: смотрит вдоль неё, спина обращена к up.
function Thread.frame(at: Vector3, way: Vector3, up: Vector3): CFrame
	return CFrame.lookAt(at, at + way, up)
end

return Thread
