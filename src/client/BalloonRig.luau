--!strict
-- Шар-голова йети: 107 костей. Ткань, лицо, корзина, верёвки и колышки ставятся по числам s, время и сцены в Balloon.
-- Счёт нужен только в сценах: в небе и на снегу поза стоит, двигается весь шар целиком (Rig.place), а веки и зрачки отдельно (face).
local Rig = require(script.Parent.Rig)

local BalloonRig = {}
local V3, CF, A = Vector3.new, CFrame.new, CFrame.Angles
local sin, cos, pi, abs, max, min, exp, clamp = math.sin, math.cos, math.pi, math.abs, math.max, math.min, math.exp, math.clamp

-- air воздух 0…1, pitch наклон (1 лежит за корзиной, 0 стоит), puff щёки, o рот трубочкой, shut рот сжат, lid веко (0 открыто, 1 закрыто, больше: зажмурен, меньше: распахнут),
-- horn рога (0 лежат, 1 стоят), basket корзина, slack провис верёвок, pull натяг растяжек, look зрачки, brow брови, fly полёт, peg[j] колышек, whip[j] хлёст растяжки, rise горловина выше над корзиной.
export type Face = {
	air: number, pitch: number, puff: number, o: number, shut: number, lid: number, horn: number, hornz: number, basket: CFrame, slack: number, pull: number, look: Vector3, brow: number, fly: CFrame,
	peg: { [number]: CFrame }, whip: { [number]: Vector3 }, ripple: number, nod: number, roll: number, squash: number, rise: number, swing: Vector3,
}
export type Head = { rig: Rig.Rig, s: Face, at: CFrame, pegs: { [number]: Vector3 }, pose: (t: number) -> (), face: (lid: number, look: Vector3) -> (), place: (at: CFrame) -> (), mouth: () -> Vector3, destroy: () -> () }

local function ease(u: number): number
	u = clamp(u, 0, 1)
	return u * u * (3 - 2 * u)
end

local NECK, HIGHT = V3(0, 11.2, 0), 27.4
local EYES = { "L", "R" }

function BalloonRig.rest(): Face -- тряпка на снегу
	return { air = 0, pitch = 1, puff = 0, o = 0, shut = 1, lid = 1, horn = 0, hornz = 0, basket = CF(), slack = 1, pull = 0.15, look = V3(), brow = 0, fly = CF(), peg = {}, whip = {}, ripple = 0, nod = 0, roll = 0, squash = 0, rise = 0, swing = V3() }
end

function BalloonRig.new(at: CFrame): Head
	local rig = Rig.new("yeti_balloon")
	local bone: { [string]: Bone }, home: { [string]: Vector3 }, rest: { [string]: CFrame }, own: { [string]: CFrame }, up: { [string]: string } = {}, {}, {}, {}, {}
	local order: { string } = {}
	for _, n: any in rig.nodes do
		local x = n.bone :: Bone
		table.insert(order, n.name)
		bone[n.name], rest[n.name], home[n.name], own[n.name] = x, x.WorldCFrame, x.WorldPosition, x.CFrame
		local parent = x.Parent
		if parent and parent:IsA("Bone") then
			up[n.name] = parent.Name
		end
	end
	rig:place(at)

	-- Ткань: восемь столбцов по семь рядов, G00 макушка... от неё к горловине.
	local ID: { { string } } = {}
	local ring: { number } = {}
	for i = 0, 7 do
		local row = {}
		for j = 0, 7 do
			row[j + 1] = if i == 0 then "G00" else `G{i}{j}`
		end
		ID[i + 1] = row
		ring[i + 1] = home[row[1]].Y
	end
	local function id(i: number, j: number): string
		return ID[i + 1][j % 8 + 1]
	end
	type Share = { { any } }
	-- Доли точки между костями ткани, как в лепке.
	local function share(p: Vector3): Share
		local q = (math.atan2(-p.X, -p.Z) % (2 * pi)) / (pi / 4)
		local j, f = math.floor(q) % 8, q % 1
		local i = 0
		while i < 6 and p.Y < ring[i + 2] do
			i += 1
		end
		local g = clamp((ring[i + 1] - p.Y) / (ring[i + 1] - ring[i + 2]), 0, 1)
		return { { id(i, j), (1 - g) * (1 - f) }, { id(i, j + 1), (1 - g) * f }, { id(i + 1, j), g * (1 - f) }, { id(i + 1, j + 1), g * f } }
	end
	local where: { [string]: Share } = {}
	for _, n in { "BrowL", "BrowR", "HornL1", "HornR1", "MC", "TeethU", "TeethD", "Tongue" } do
		where[n] = share(home[n])
	end
	for k = 0, 9 do
		where[`M{k}`] = share(home[`M{k}`])
	end
	for _, e in EYES do
		where["Eye" .. e] = share(home["Eye" .. e] + V3(0, 0, -4))
	end
	local function frameOf(at_: { [string]: Vector3 }, i: number, j: number): CFrame
		local u = at_[id(i, j + 1)] - at_[id(i, j + 7)]
		local d = if i == 7 then at_[id(6, j)] - at_[id(7, j)] else at_[id(i - 1, j)] - at_[id(i + 1, j)]
		local z = u:Cross(d)
		if z.Magnitude < 0.05 then
			z = V3(0, 0, 1)
		end
		return CFrame.fromMatrix(V3(), u.Unit, z.Unit:Cross(u.Unit), z.Unit)
	end
	local back: { [string]: CFrame } = {} -- из точки покоя в оси кости
	for i = 1, 7 do
		for j = 0, 7 do
			local n = id(i, j)
			back[n] = frameOf(home, i, j):Inverse() * CF(-home[n])
		end
	end

	local s = BalloonRig.rest()
	local P: { [string]: Vector3 }, D: { [string]: CFrame }, spot: { [string]: CFrame }, eye: { [string]: CFrame }, base: { [string]: CFrame }, world: { [string]: CFrame } = {}, {}, {}, {}, {}, {}
	local function ride(p: Vector3, w: Share): CFrame -- точка покоя едет вместе с тканью
		local pos, rot, sum = V3(), CF(), 0
		for _, x in w do
			local k: number = x[2]
			if k > 0.001 then
				local d = D[x[1]]
				pos += (d * p) * k
				sum += k
				rot = if sum == k then d.Rotation else rot:Lerp(d.Rotation, k / sum)
			end
		end
		return CF(pos / sum) * rot
	end
	local function eyes(e: string, lid: number, look: Vector3)
		local f = eye[e]
		local shut, wide = clamp(lid, 0, 1), max(0, -lid)
		spot["Eye" .. e] = f * A(look.X, look.Y, 0) * rest["Eye" .. e].Rotation
		spot["Lid" .. e] = f * A((1 - shut) * 1.12 + 0.2 * wide - 0.12 * max(0, lid - 1), 0, 0) * rest["Lid" .. e].Rotation
		spot["Under" .. e] = f * A(-(1 - shut) - 0.2 * wide, 0, 0) * rest["Under" .. e].Rotation
	end

	local self = { rig = rig, s = s, at = at, pegs = {} } :: any
	for j = 0, 3 do
		self.pegs[j] = home[`P{j}`]
	end
	function self.pose(t: number)
		local air0 = ease(s.air)
		local thick = min(1.12, 0.94 + s.air * 0.06)
		local turn = A(s.pitch * pi / 2 + s.nod, 0, s.roll)
		local low = 99
		for i = 0, 7 do
			for j = 0, if i == 0 then 0 else 7 do
				local n = id(i, j)
				local q = home[n] - NECK
				local h = q.Y / HIGHT -- 0 горловина, 1 макушка
				local front, side = if i == 0 then 0 else cos(j * pi / 4), if i == 0 then 0 else sin(j * pi / 4)
				-- Воздух идёт ото рта: сначала щёки, потом лоб, макушка последней.
				local a = ease(clamp(s.air * 1.75 - 0.75 * abs(h - 0.26) / 0.74, 0, 1)) * thick
				local full = q
				if (i == 4 or i == 5 or i == 6) and (j == 1 or j == 7) then
					local k = s.puff * (if i == 5 then 1 elseif i == 4 then 0.62 else 0.5)
					full += V3(q.X, 0, q.Z).Unit * 4.6 * k + V3(0, 0.6 * k, 0)
				elseif j == 0 and i >= 4 and i < 7 then
					full += V3(0, 0, -1.6 * s.puff)
				end
				if s.squash ~= 0 then
					local wide = 1 + s.squash * 0.6 * sin(pi * h)
					full = V3(full.X * wide, full.Y * (1 - s.squash), full.Z * wide)
				end
				local v = full
				if a < 0.9999 then
					local fold = (if (i + j) % 2 == 0 then 1 else -0.2) * 0.75 + 0.45 * sin(i * 2.3 + j * 1.7)
					local flat = V3(q.X * (1.02 + 0.13 * abs(side)) + 0.7 * sin(i * 1.9 + j), q.Y * 0.97 + 0.8 * sin(j * 2.1 + i), -(if front > 0.1 then 1.5 + fold * 0.8 + 0.5 * front else -1.3))
					v = flat:Lerp(full, a)
					if s.ripple > 0 and i > 0 then
						v += V3(0, 0, -s.ripple * (0.5 + 0.5 * sin(t * 26 - i * 1.4 + j * 2)) * (1 - a))
					end
				end
				v = turn * v
				P[n] = v
				low = min(low, v.Y)
			end
		end
		-- Лежит: горловина у земли за корзиной. Стоит: над корзиной. Изнанка тряпки утоплена в снег, иначе её мех торчит сквозь лицо.
		low += 1.3 * (1 - air0)
		local neck = V3(0, max(0.15 - low, 0.6), 9.5):Lerp(NECK, ease(1 - s.pitch))
		neck = V3(neck.X, max(neck.Y, 0.15 - low) + s.rise, neck.Z)
		local C = s.fly * CF(s.basket.Position * 0.35) * s.basket.Rotation:Lerp(CF(), 0.65)
		for n, v in P do
			P[n] = C * (neck + v)
		end
		for i = 1, 7 do
			for j = 0, 7 do
				local n = id(i, j)
				D[n] = CF(P[n]) * frameOf(P, i, j) * back[n]
				spot[n] = D[n] * rest[n]
			end
		end
		do
			local x, z = P.G16 - P.G12, P.G14 - P.G10
			local f = CFrame.fromMatrix(V3(), x.Unit, z:Cross(x).Unit, x.Unit:Cross(z:Cross(x).Unit))
			D.G00 = CF(P.G00) * (if home.G16.X < home.G12.X then f * A(0, pi, 0) else f) * CF(-home.G00)
			spot.G00 = D.G00 * rest.G00
		end
		-- Лицо.
		for _, e in EYES do
			local way = if home["Eye" .. e].X < 0 then -1 else 1
			eye[e] = ride(home["Eye" .. e], where["Eye" .. e])
			eyes(e, s.lid, s.look)
			local tight = max(0, s.lid - 1)
			spot["Brow" .. e] = ride(home["Brow" .. e] + V3(0, s.brow * 1.6 - 1.3 * tight, 0), where["Brow" .. e]) * A(0, 0, way * (-0.16 * max(0, s.brow) + 0.3 * min(0, s.brow) - 0.45 * tight)) * rest["Brow" .. e].Rotation
			local limp, shake = 1 - s.horn, way * s.hornz -- мягкий рог падает наружу
			local one, two, three = "Horn" .. e .. "1", "Horn" .. e .. "2", "Horn" .. e .. "3"
			local bend = way * -1.25 * limp
			local w1 = ride(home[one], where[one]) * A(0.25 * limp, 0, bend + shake)
			local w2 = w1 * CF(home[two] - home[one]) * A(0, 0, bend * 0.45 + shake * 1.4)
			spot[one], spot[two] = w1 * rest[one].Rotation, w2 * rest[two].Rotation
			spot[three] = w2 * CF(home[three] - home[two]) * A(0, 0, bend * 0.35 + shake * 1.8) * rest[three].Rotation
		end
		local mc = home.MC
		local hid = clamp(s.o + s.shut, 0, 1)
		for k = 0, 9 do
			local n = `M{k}`
			local p0, th = home[n], k * pi / 5
			local x, y = -cos(th), sin(th)
			local round = V3(mc.X + x * 1.5, mc.Y + 0.6 + y * 1.5, mc.Z - 1.9)
			local tight = V3(mc.X + x * 2.6, mc.Y + 0.9 + y * 0.28 + 0.35 * cos(th * 2), mc.Z - 0.7)
			local p1 = p0 + (round - p0) * s.o + (tight - p0) * s.shut
			spot[n] = ride(p1, where[n]):Lerp(ride(p1, where.MC), hid) * rest[n].Rotation
		end
		spot.MC = ride(mc + V3(0, 0.6 * hid, -0.4 * s.o + 0.2), where.MC) * rest.MC.Rotation
		for _, n in { "TeethU", "TeethD", "Tongue" } do
			spot[n] = ride(home[n] + V3(0, 0, 4 * ease(min(1, hid * 1.6))), where.MC) * rest[n].Rotation
		end
		-- Корзина, мешочки, верёвки, колышки.
		local K = s.fly * s.basket
		local hang = K.Rotation:Inverse() * A(s.swing.X, 0, s.swing.Z) * K.Rotation
		spot.Basket = K * rest.Basket
		for j = 0, 3 do
			spot[`S{j}`] = K * CF(home[`S{j}`]) * hang * rest[`S{j}`].Rotation
			local a = pi / 4 + j * pi / 2
			local from = K * V3(-sin(a) * 7.83, 4.6, -cos(a) * 5.97)
			local peg = s.peg[j] or CF(home[`P{j}`])
			spot[`P{j}`] = peg * rest[`P{j}`].Rotation
			local mid = (from + peg * V3(0, 1, 0)) / 2 - V3(0, 2.2 * (1 - s.pull), 0) + (s.whip[j] or V3())
			spot[`T{j}`] = CF(V3(mid.X, max(mid.Y, 0.2), mid.Z)) * rest[`T{j}`].Rotation
		end
		for j = 0, 7 do
			local a = (j + 0.5) * pi / 4
			local mid = (K * V3(-sin(a) * 7.6, 5, -cos(a) * 5.8) + (P[id(7, j)] + P[id(7, j + 1)]) / 2) / 2 - V3(0, 3.2 * s.slack * (0.7 + 0.3 * sin(j * 2.4)), 0) + V3(sin(j * 3.1), 0, cos(j * 1.7)) * 1.4 * s.slack
			spot[`C{j}`] = CF(V3(mid.X, max(mid.Y, 0.25), mid.Z)) * rest[`C{j}`].Rotation
		end
		-- В кости: родители раньше детей.
		for _, n in order do
			local parent = up[n]
			local b = if parent then world[parent] * own[n] else rest[n]
			local want = spot[n] or b
			base[n], world[n] = b, want
			bone[n].Transform = b:Inverse() * want
		end
	end
	-- Одни веки и зрачки: моргнуть и посмотреть можно, не пересчитывая ткань.
	function self.face(lid: number, look: Vector3)
		for _, e in EYES do
			eyes(e, lid, look)
			for _, n in { "Eye", "Lid", "Under" } do
				bone[n .. e].Transform = base[n .. e]:Inverse() * spot[n .. e]
			end
		end
	end
	function self.place(to: CFrame)
		self.at = to
		rig:place(to)
	end
	function self.mouth(): Vector3
		return self.at * spot.MC.Position
	end
	function self.destroy()
		rig:destroy()
	end
	return self
end
return BalloonRig
