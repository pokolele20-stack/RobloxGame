--!strict
-- Поводья: верёвка из узлов. Провисает, волна бежит от упряжки к концу, свободный конец отстаёт. Считается ровными шагами, поэтому при любой частоте кадров одна и та же.
-- Узлы хранятся в осях base (сани, но ровно стоймя): ход и скат саней её не дёргают, это делают руки и упряжка.
local Make = require(script.Parent.Make)
local Rig = require(script.Parent.Rig)
local V3 = Vector3.new

local Rope = {}
Rope.__index = Rope
local GRIP, LAST = 22, 25 -- за какой узел держат и последний: дальше руки висит хвост
local ARC = 2 -- кусков между узлами
local STEP, PULLS, STIFF = 1 / 120, 8, 0.06 -- STIFF: ремень гнётся дугой, а не ломается
local SLACK = 1.015 -- в руках ремень почти натянут
local LEATHER = Color3.fromHex("5E2F17")
export type Rope = any
-- air: 0 едут, 1 в полёте. hold: насколько конец в руке. goal, lure: куда и как сильно сносит свободный конец, чтобы рука его там застала. floor: ниже чего верёвке нельзя (оси base).
export type Pull = { from: Vector3, hand: Vector3, hold: number, air: number, toss: Vector3?, goal: Vector3, lure: number, floor: (Vector3) -> number }

function Rope.new(phase: number): Rope
	local self: any = setmetatable({ parts = {}, p = {}, q = {}, a = V3(), b = V3(), seg = 0, rest = 0, t = 0, tip = V3(), phase = phase }, Rope)
	for k = 1, LAST * ARC do
		local part = Make.part(V3(0.2, 0.2, 1), CFrame.identity, LEATHER, Rig.root)
		part.CastShadow = false
		self.parts[k] = part
	end
	return self
end
function Rope.cut(self: Rope)
	for _, part in self.parts do
		part:Destroy()
	end
end

function Rope.step(self: Rope, dt: number, base: CFrame, o: Pull, thick: number)
	local p: { Vector3 }, q: { Vector3 } = self.p, self.q
	local from, hand = base:PointToObjectSpace(o.from), base:PointToObjectSpace(o.hand)
	if #p == 0 then
		self.seg = (hand - from).Magnitude / GRIP * SLACK
		for k = 0, LAST do
			p[k + 1] = from:Lerp(hand, math.min(1, k / GRIP)) - V3(0, math.max(0, k - GRIP) * self.seg, 0)
			q[k + 1] = p[k + 1]
		end
		self.a, self.b = from, hand
	end
	local lure, goal = o.lure, base:PointToObjectSpace(o.goal)
	if o.toss then
		-- Отпустил: конец взлетает, остальной ремень за ним.
		for k = 1, LAST do
			q[k + 1] -= (o.toss :: Vector3) * STEP * math.min(1, k / GRIP) ^ 2
		end
	end
	self.rest += dt
	local n = math.floor(self.rest / STEP)
	self.rest -= n * STEP
	for i = 1, n do
		self.t += STEP
		local u = i / n
		local a, b = self.a:Lerp(from, u), self.b:Lerp(hand, u)
		-- Поймал: слабина выбирается за два-три кадра.
		if o.hold > 0.5 then
			self.seg += ((b - a).Magnitude / GRIP * SLACK - self.seg) * (1 - math.exp(-STEP / 0.022))
		elseif o.air > 0 then -- свободному хватает длины провиснуть, куда бы ни ушла упряжка
			self.seg += math.max(0, (goal - a).Magnitude / GRIP * 1.1 - self.seg) * (1 - math.exp(-STEP / 0.12))
		end
		for k = 1, LAST do
			local at = p[k + 1]
			local v = (at - q[k + 1]) / STEP
			local w = k / LAST
			-- Ветер от хода стелет ремень назад и бежит по нему волной; в полёте ремень почти невесом и висит дугой.
			local wave = self.t * 11 - k * 0.55 + self.phase
			local wind = V3((4 + 8 * o.air) * math.sin(wave * 0.7 + 1) * w, 2 * o.air + (4 + 26 * o.air) * math.sin(wave) * w, 13 - 9 * o.air)
			local acc = (wind - v) * (1.1 + 1.4 * w) + V3(0, -42 + 26 * o.air, 0)
			if lure > 0 then
				acc += (goal - at - v * 0.12) * (lure * w ^ 5)
			end
			q[k + 1] = at
			p[k + 1] = at + v * STEP + acc * STEP * STEP
		end
		for k = 2, LAST do
			if k ~= GRIP + 1 or o.hold <= 0 then
				p[k] += ((p[k - 1] + p[k + 1]) / 2 - p[k]) * STIFF
			end
		end
		for _ = 1, PULLS do
			p[1] = a
			if o.hold > 0 then
				p[GRIP + 1] = p[GRIP + 1]:Lerp(b, o.hold)
			end
			for k = 1, LAST do
				local d = p[k + 1] - p[k]
				local far = d.Magnitude
				if far > 1e-3 then -- ни растянуть, ни сжать: лишняя длина уходит в провис
					local fix = d * ((far - self.seg) / far)
					if k == 1 then
						p[2] -= fix
					else
						p[k] += fix * 0.5
						p[k + 1] -= fix * 0.5
					end
				end
			end
		end
		p[1] = a
		if o.hold >= 1 then
			p[GRIP + 1] = b
		end
		for k = 2, LAST do
			local at = p[k]
			local low = o.floor(at)
			if at.Y < low and k ~= GRIP + 1 then
				p[k] = V3(at.X, low, at.Z)
			end
		end
	end
	if n > 0 then
		self.a, self.b = from, hand
	end
	-- Рисуется между шагами, рука и упряжка всегда на месте. Между узлами дуга: ремень не должен быть виден ломаной.
	local rest = self.rest / STEP
	local at: { Vector3 } = {}
	for k = 1, LAST + 1 do
		at[k] = base * (p[k] + (p[k] - q[k]) * rest)
	end
	at[1] = o.from
	if o.hold >= 1 then
		at[GRIP + 1] = o.hand
	end
	self.tip = at[GRIP + 1]
	local last = o.from
	for i, part in self.parts do
		local k = (i - 1) // ARC + 1
		local u = ((i - 1) % ARC + 1) / ARC
		local b, c = at[k], at[k + 1]
		local a, e = at[k - 1] or b * 2 - c, at[k + 2] or c * 2 - b
		local to = b + ((c - a) * u + (a * 2 - b * 5 + c * 4 - e) * u * u + (b * 3 - a - c * 3 + e) * u * u * u) * 0.5
		local d = to - last
		local size = V3(thick, thick, math.max(0.05, d.Magnitude + 0.06))
		if (part.Size - size).Magnitude > 0.02 then
			part.Size = size
		end
		part.CFrame = CFrame.lookAt(last + d / 2, to + Vector3.zAxis * 1e-4)
		last = to
	end
end

return Rope
