--!strict
-- Край лагеря: где кончается долина, насколько отодвинуты горы и куда нельзя сажать лес. Посчитано по подножиям гор (out/lake/edge.py при сборке, 27.12).
local Land = {}
local exp = math.exp

-- Точки обходят подножия, прямая между последней и первой перекрывает трассу.
Land.EDGE = { { 262, -178 }, { 312, -109 }, { 332, -41 }, { 343, 30 }, { 364, 107 }, { 323, 174 }, { 284, 236 }, { 210, 263 }, { 157, 302 }, { 115, 384 }, { 37, 379 }, { -34, 355 }, { -101, 342 }, { -166, 318 }, { -236, 292 }, { -318, 262 }, { -353, 188 }, { -361, 107 }, { -369, 30 }, { -324, -39 }, { -303, -105 }, { -254, -178 } }
-- Горы: на сколько дальше и выше, чем в старой тесной долине. У озера и у горки отступают ещё.
Land.TALL = 1.12
function Land.push(a: number): number
	return 96 + 58 * exp(-((a - 2.5) / 0.42) ^ 2) + 36 * exp(-((a - 0.51) / 0.34) ^ 2)
end
-- Замок стоит за озером и светит окнами над льдом.
Land.CASTLE = CFrame.new(-346, -4, 309) * CFrame.Angles(0, -2.35, 0)

-- Места с делами и дорога к ним: деревьев нет. { x, z, радиус }
local SPOTS = { { -238, 222, 66 }, { -168, 224, 20 }, { -140, 226, 18 }, { -112, 228, 16 }, { 300, 206, 74 }, { 262, 40, 40 }, { -268, 31, 28 } }
-- Дальше margin от скал, иначе кроны торчали прямо из камня.
function Land.clear(x: number, z: number, margin: number): boolean
	for _, s in SPOTS do
		if (x - s[1]) ^ 2 + (z - s[2]) ^ 2 < (s[3] + margin * 0.3) ^ 2 then
			return false
		end
	end
	local inside = false
	for i, a in Land.EDGE do
		local b = Land.EDGE[i % #Land.EDGE + 1]
		local wide, deep = b[1] - a[1], b[2] - a[2]
		local u = math.clamp(((x - a[1]) * wide + (z - a[2]) * deep) / (wide * wide + deep * deep), 0, 1)
		if math.sqrt((x - a[1] - wide * u) ^ 2 + (z - a[2] - deep * u) ^ 2) < margin then
			return false
		end
		if (a[2] > z) ~= (b[2] > z) and x < wide * (z - a[2]) / deep + a[1] then
			inside = not inside
		end
	end
	return inside
end
return Land
