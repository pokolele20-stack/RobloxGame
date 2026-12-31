--!strict
-- Верёвка постоянной длины: точки на ниточках. Концы держит сцена, остальное падает, ложится на снег и тащится за концами. Места в осях дороги: x, высота, z назад.
local Cord = {}
local V3 = Vector3.new
export type Cord = { n: number, seg: number, long: number, p: { Vector3 }, o: { Vector3 } }

local G, REST = 95, 0.2 -- высота, на которой верёвка лежит на снегу
-- spots: где лежит вначале, от конца к концу.
function Cord.new(spots: { Vector3 }, long: number): Cord
	return { n = #spots, seg = long / (#spots - 1), long = long, p = spots, o = table.clone(spots) }
end

-- Один мелкий шаг: a и b концы, оба уже на своих местах.
function Cord.step(c: Cord, h: number, a: Vector3, b: Vector3)
	local p, o, n, seg = c.p, c.o, c.n, c.seg
	local fall = V3(0, -G * h * h, 0)
	for i = 2, n - 1 do
		local at = p[i]
		local go = at - o[i]
		if at.Y <= REST + 0.02 then
			go *= V3(0.9, 1, 0.9) -- снег держит
		end
		o[i], p[i] = at, at + go * 0.998 + fall
	end
	p[1], p[n], o[1], o[n] = a, b, a, b
	for k = 1, 10 do
		local most = 0
		for j = 1, n - 1 do -- то от саней, то от ватрушки: иначе верёвка раскачивает сама себя
			local i = if k % 2 == 1 then j else n - j
			local way = p[i + 1] - p[i]
			local far = way.Magnitude
			if far > seg then
				most = math.max(most, far - seg)
				way *= (1 - seg / far) * (if i == 1 or i == n - 1 then 1 else 0.5)
				if i > 1 then
					p[i] += way
				end
				if i < n - 1 then
					p[i + 1] -= way
				end
			end
		end
		if k > 1 and most < 0.03 * seg then -- на месте хватает двух проходов
			break
		end
	end
	for i = 2, n - 3 do -- толстая: в острый угол не складывается
		local way = p[i + 2] - p[i]
		local far = way.Magnitude
		if far < 1.5 * seg and far > 1e-3 then
			way *= 0.06 * (1.5 * seg / far - 1)
			p[i] -= way
			p[i + 2] += way
		end
	end
	for i = 2, n - 1 do
		local at = p[i]
		if at.Y < REST then
			p[i] = V3(at.X, REST, at.Z)
		end
	end
	-- Кончилась: струна.
	local tight = math.clamp(((b - a).Magnitude / c.long - 0.985) / 0.015, 0, 1)
	if tight > 0 then
		for i = 2, n - 1 do
			p[i] = p[i]:Lerp(a:Lerp(b, (i - 1) / (n - 1)), tight)
		end
	end
end
return Cord
