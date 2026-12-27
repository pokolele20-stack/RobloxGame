--!strict
-- Поводья: верёвка из узлов. Провисает, волна бежит от упряжки к концу, свободный конец отстаёт. Считается ровными шагами, поэтому при любой частоте кадров одна и та же.
-- Узлы хранятся в осях base (сани, но ровно стоймя): ход и скат саней её не дёргают, это делают руки и упряжка.
local Env = require(script.Parent.Env)
local Make = require(script.Parent.Make)
local Rig = require(script.Parent.Rig)
local V3 = Vector3.new

local Rope = {}
Rope.__index = Rope
local LAST = 24 -- узел, за который держат
local ARC = 3 -- кусков между узлами
local BEND = 1.93 -- ближе этого (в звеньях) соседи узла не сходятся
local STEP, PULLS, STIFF = 1 / 120, 5, 0.14 -- STIFF: ремень гнётся дугой, а не ломается
local SLACK = 1.015 -- в руках ремень почти натянут
local LEATHER = Color3.fromHex("5E2F17")
export type Rope = any
-- air: 0 едут, 1 в полёте. hold: насколько конец в руке. goal, lure: куда и как сильно сносит свободный конец, чтобы рука его там застала. floor: ниже чего верёвке нельзя, wall: левее чего нельзя, там тела (оси base).
export type Pull = { from: Vector3, hand: Vector3, hold: number, air: number, toss: Vector3?, goal: Vector3, lure: number, floor: (Vector3) -> number, wall: ((Vector3) -> number)? }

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
		self.seg = (hand - from).Magnitude / LAST * SLACK
		for k = 0, LAST do
			p[k + 1] = from:Lerp(hand, k / LAST)
			q[k + 1] = p[k + 1]
		end
		self.a, self.b = from, hand
	end
	local lure, goal = o.lure, base:PointToObjectSpace(o.goal)
	if o.toss then
		self.long = (hand - from).Magnitude / LAST * 1.24
		-- Отпустил: конец взлетает, остальной ремень за ним.
		for k = 1, LAST do
			q[k + 1] = p[k + 1]:Lerp(q[k + 1], 0.45) - (o.toss :: Vector3) * STEP * (k / LAST) ^ 2 -- взмах руки уходит в ремень не весь, иначе он взлетит выше голов
		end
	end
	local grab = 1 - (1 - o.hold) ^ (1 / PULLS) -- на весь шаг, а не на каждую подтяжку: рука берёт ремень, а не дёргает
	self.rest += dt
	local n = math.floor(self.rest / STEP)
	self.rest -= n * STEP
	for i = 1, n do
		self.t += STEP
		local u = i / n
		local a, b = self.a:Lerp(from, u), self.b:Lerp(hand, u)
		-- Поймал: слабина выбирается за два-три кадра.
		if o.hold > 0.5 then
			self.seg += ((b - a).Magnitude / LAST * SLACK - self.seg) * (1 - math.exp(-STEP / 0.022))
		elseif self.long then -- моток соскочил с ладони, дальше длина не меняется
			self.seg += (self.long - self.seg) * (1 - math.exp(-STEP / 0.04))
		end
		for k = 1, LAST do
			local at = p[k + 1]
			local v = (at - q[k + 1]) / STEP
			local w = k / LAST
			-- Ветер от хода стелет ремень назад и бежит по нему волной; в полёте он легче.
			local wave = self.t * 11 - k * 0.55 + self.phase
			local wind = V3((4 + 8 * o.air) * math.sin(wave * 0.7 + 1) * w, 2 * o.air + (4 + 16 * o.air) * math.sin(wave) * w, 13 - 9 * o.air)
			local acc = (wind - v) * (1.1 + 1.4 * w) + V3(0, -42 + 14 * o.air * (if o.hold > 0 then 1 else 0.3), 0)
			if lure > 0 then
				local pulled = lure * w ^ 5
				acc += (goal - at) * pulled - v * 2 * math.sqrt(pulled) -- доходит до места и не проскакивает
			end
			q[k + 1] = at
			p[k + 1] = at + v * STEP + acc * STEP * STEP
		end
		for k = 2, LAST do
			p[k] += ((p[k - 1] + p[k + 1]) / 2 - p[k]) * STIFF * (if o.hold > 0 then 1 else 1 - 0.75 * k / LAST) -- свободный конец мягкий, иначе он торчит палкой
		end
		for _ = 1, PULLS do
			p[1] = a
			if o.hold > 0 then
				p[LAST + 1] = p[LAST + 1]:Lerp(b, grab)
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
			for k = 2, LAST do
				local d = p[k + 1] - p[k - 1]
				local far, least = d.Magnitude, self.seg * BEND
				if far > 1e-3 and far < least then
					local fix = d * ((least - far) / far * 0.5)
					p[k - 1] -= if k == 2 then V3() else fix
					p[k + 1] += fix
				end
			end
		end
		local wall = o.wall
		if wall then
			for k = 2, if o.hold > 0.7 then LAST else LAST + 1 do -- у ладони ремень ведёт рука
				local push = (wall(p[k]) - p[k].X) * 0.35
				if push > 0 then
					p[k] += V3(push, 0, 0)
					q[k] += V3(push * 0.9, 0, 0) -- огибает тело, а не отскакивает
				end
			end
		end
		p[1] = a
		if o.hold >= 1 then
			p[LAST + 1] = b
		end
		for k = 2, LAST do
			local at = p[k]
			local low = o.floor(at)
			if at.Y < low then
				p[k] = V3(at.X, low, at.Z)
				q[k] = p[k]:Lerp(V3(q[k].X, low, q[k].Z), 0.8) -- лёг, а не отскочил
			end
		end
	end
	if n > 0 then
		self.a, self.b = from, hand
	end
	-- Рисуется между шагами, рука и упряжка всегда на месте. Узлы сглажены сплайном: ремень не должен быть виден ломаной.
	local rest = self.rest / STEP
	local at: { Vector3 } = {}
	local eye = Env.camera().CFrame.Position
	for k = 1, LAST + 1 do
		at[k] = base * (p[k] + (p[k] - q[k]) * rest)
	end
	at[1] = o.from
	if o.hold >= 1 then
		at[LAST + 1] = o.hand
	end
	self.tip = at[LAST + 1]
	-- Где ремень лёг на край саней, сгиб расходится по соседним узлам.
	for _ = 1, 6 do
		for k = 2, LAST do
			local a, c = at[k] - at[k - 1], at[k + 1] - at[k]
			local bent = 1 - a:Dot(c) / math.max(a.Magnitude * c.Magnitude, 1e-4)
			at[k] += ((at[k - 1] + at[k + 1]) / 2 - at[k]) * math.clamp(bent * 1.6, 0, 0.6)
		end
	end
	local last = o.from
	for i, part in self.parts do
		local k = (i - 1) // ARC + 1
		local u = ((i - 1) % ARC + 1) / ARC
		local b, c = at[k], at[k + 1]
		local a, e = at[k - 1] or b * 2 - c, at[k + 2] or c * 2 - b
		local to = (a * (1 - u) ^ 3 + b * (4 - 6 * u * u + 3 * u ^ 3) + c * (1 + 3 * u + 3 * u * u - 3 * u ^ 3) + e * u ^ 3) / 6
		local d = to - last
		-- У самого объектива ремень тоньше: не закрывает людей.
		local wide = thick * math.clamp(((last - eye).Magnitude - 2) / 12, 0.12, 1)
		local size = V3(wide, wide, math.max(0.05, d.Magnitude + 0.08))
		if math.abs(part.Size.Z - size.Z) > 0.05 or math.abs(part.Size.X - wide) > 0.008 then -- размер менять дорого: стыки и так внахлёст
			part.Size = size
		end
		table.insert(Rig.moveParts, part)
		table.insert(Rig.moveFrames, CFrame.lookAt(last + d / 2, to + Vector3.zAxis * 1e-4))
		last = to
	end
end

return Rope
