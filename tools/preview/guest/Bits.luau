-- Общее для черновых сцен гостя: комья снега и зёрна летят честной дугой, чистая функция времени, упали и остались лежать.
local Bits = {}
local V3, CF, A = Vector3.new, CFrame.new, CFrame.Angles
local G = 42
-- list: { секунда, откуда V3, скорость V3, размер, лежит ли потом, вещь или nil }. Место в осях сцены.
function Bits.new(c, Thing, list)
	local all = {}
	for i, k in list do
		local o
		if k[6] then o = Thing.new(k[6]) else
			local p = Instance.new("Part") p.Shape = Enum.PartType.Ball p.Anchored = true p.CanCollide = false p.Material = Enum.Material.SmoothPlastic
			p.Color = Color3.fromHex(if i % 3 == 0 then "DCEBFF" else "FFFFFF") p.CFrame = CF(0, -60, 0) p.Name = "clump" p.Parent = workspace
			o = { put = function(cf, s) p.Size = V3(s, s, s) p.CFrame = cf end }
		end
		local v, y0 = k[3], k[2].Y
		local land = (v.Y + math.sqrt(v.Y * v.Y + 2 * G * math.max(0, y0 - 0.1))) / G
		all[i] = { k = k, o = o, land = land, spin = V3(3 + i * 1.7 % 5, 2 + i * 2.3 % 6, 0) }
	end
	return all
end
function Bits.at(b, t)
	local k = b.k
	local u = math.clamp(t - k[1], 0, b.land)
	local p = k[2] + k[3] * u - V3(0, G / 2 * u * u, 0)
	return p, u >= b.land
end
function Bits.step(c, all, t)
	for i, b in all do
		if b.held then continue end
		local since = t - b.k[1]
		if since < 0 then b.o.put(CF(0, -60, 0), 0.05) continue end
		local p, down = Bits.at(b, t)
		local s = b.k[4] * math.min(1, since / 0.06)
		if not b.k[5] and since > b.land then s *= math.max(0.02, 1 - (since - b.land) / 0.35) end
		local u = math.min(since, b.land)
		b.o.put(c.base * CF(if since > b.land + 0.4 and not b.k[5] then V3(0, -60, 0) else p) * A(b.spin.X * u, b.spin.Y * u, 0), s)
	end
end
-- Веер комьев из-под лап: сколько, вокруг какого направления.
function Bits.spray(list, t, x, z, dx, dz, n, speed, size, wide)
	for i = 1, n do
		local a = ((i * 0.618) % 1 - 0.5) * (wide or 1.6)
		local s = speed * (0.55 + 0.6 * ((i * 0.377) % 1))
		local ca, sa = math.cos(a), math.sin(a)
		table.insert(list, { t + 0.09 * ((i * 0.71) % 1), V3(x + 0.8 * a, 0.3, z), V3((dx * ca - dz * sa) * s, s * (0.55 + 0.5 * ((i * 0.29) % 1)), (dz * ca + dx * sa) * s), size * (0.5 + 0.7 * ((i * 0.53) % 1)) })
	end
end
return Bits
