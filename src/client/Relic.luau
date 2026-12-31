--!strict
-- Звери из наборов: то, чего нет у обычных. Повадка в упряжке, постоянный след и главный миг способности.
-- Party зовёт before до позы (углы поверх пружин) и after после неё (кости, которые ведёт сама сцена), а road сводит их с тем, что решил Sim.beast.
-- В окне набора (Stage) зверь стоит как вылеплен: low = 0, посадки в упряжке нет, искры и щепки рисует само окно.
-- В упряжке обзор важнее вида: кобра стелется, капюшон и солнце лежат на шее, у быка сложены хвост, грива и черепки. Высокая стойка только в покое.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Make = require(script.Parent.Make)
local Fx = require(script.Parent.Fx)
local Rig = require(script.Parent.Rig)
local Sim = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Sim"))

local Relic = {}
Relic.__index = Relic

local V3, CF, ANG = Vector3.new, CFrame.new, CFrame.Angles
local sin, cos, pi, abs, max, min, exp, rad, clamp = math.sin, math.cos, math.pi, math.abs, math.max, math.min, math.exp, math.rad, math.clamp
local TAU = pi * 2
local SIDES: { { any } } = { { "L", 1 }, { "R", -1 } }

local function ease(u: number): number
	u = clamp(u, 0, 1)
	return u * u * (3 - 2 * u)
end
local function hill(t: number, a: number, b: number, c: number, d: number): number
	return ease((t - a) / (b - a)) * (1 - ease((t - c) / (d - c)))
end
-- Качнулось и успокоилось.
local function ring(t: number, rate: number, calm: number): number
	return if t <= 0 then 0 else exp(-calm * t) * sin(rate * t)
end
-- Свой поворот кости поверх посчитанной позы.
local function put(node: any, at: CFrame)
	node.rot, node.last, node.put = at, at, node.back * at * node.base
	node.bone.Transform = node.put
	node.world = nil
end

export type Relic = { rig: any, t: number, go: number?, push: number, lift: number, HIT: number, new: any, road: (Relic, any, number, number, (any) -> ()) -> number, before: (Relic, number, number) -> (), after: (Relic, number, CFrame, number) -> (), act: (Relic, number?) -> (), destroy: (Relic) -> () }

---------------------------------------------------------------------------
-- Кобра-колесо
---------------------------------------------------------------------------
local Cobra: any = { HIT = 0.95, LONG = 2.5, FRONT = 4 }
local FAN = { "A", "B", "C", "D", "E" }
local HOOD = { 31, 57, 83, 109, 135 } -- под каким углом лепесток вылеплен, от верха
local VEIL = { 25, 48, 71, 95, 120 }
local LOW: { [string]: number } = { Chest = -102, Neck = 10, Neck2 = 26, Neck3 = 20, Head = 48, Dawn = 196, Spine10 = 22 } -- стойка ложится вперёд, солнце на шею
local CHAIN = { "Head", "Neck3", "Neck2", "Neck", "Chest", "Body", "Spine1", "Spine2", "Spine3", "Spine4", "Spine5", "Spine6", "Spine7", "Spine8", "Spine9", "Spine10" }
local CURL = 0.62 -- когда колесо сомкнулось. Разматывается на self.open: рывок кончился

function Cobra.make(self: any)
	local rig = self.rig
	-- Чем кость смотрит вылепленной: вдоль тела к хвосту и спиной. Спина переносится от головы без перекрута.
	local home, rest, long = {}, {}, { 0 }
	for i, name in CHAIN do
		home[i] = rig.nodes[rig.index[name]].home
		if i > 1 then
			long[i] = long[i - 1] + (home[i] - home[i - 1]).Magnitude
		end
	end
	local t, up = V3(0, 0, 1), V3(0, 1, 0)
	for i = 1, #CHAIN do
		if i > 1 then
			local now = (home[min(i + 1, #CHAIN)] - home[i - 1]).Unit
			local axis = t:Cross(now)
			if axis.Magnitude > 1e-3 then
				up = CFrame.fromAxisAngle(axis.Unit, math.asin(clamp(axis.Magnitude, -1, 1))) * up
			end
			t = now
			up = (up - t * up:Dot(t)).Unit
		end
		rest[i] = CFrame.fromMatrix(Vector3.zero, t, up, t:Cross(up)):Inverse()
	end
	self.rest, self.long = rest, long
	self.round = (long[#CHAIN] + 0.26 * long[#CHAIN] / 4) / TAU -- радиус кольца по середине тела
	self.thick, self.tall = rig.height * 0.1, rig.height
	self.spots = {}
	for i = 1, if self.stage then 0 else 4 do
		local p = Make.part(V3(1.5, 0.06, 1.5), CF(0, -60, 0), Color3.fromHex(if i % 2 == 0 then "FFF0A8" else "9FFBF2"), Rig.root, Enum.Material.Neon)
		p.CastShadow, p.Transparency = false, 0.35
		self.spots[i] = p
	end
end

-- Насколько кольцо замкнуто: у головы раньше, у хвоста позже.
local function curled(t: number?, i: number, open: number): number
	if not t then
		return 0
	end
	local far = abs(i - 6) / 10 -- от опоры в обе стороны
	return ease((t - 0.18 - 0.12 * (1 - far)) / 0.34) * (1 - ease((t - open - 0.1 * (1 - far)) / 0.34))
end

function Cobra.before(self: any, dt: number, v: number)
	local t, go, OPEN = self.t, self.go, self.open
	local e = self.extra
	table.clear(e)
	if self.stage then
		return Cobra.pose(self, dt)
	end
	local w = t * clamp(v / 14, 3, 9)
	local wheel = if go then ease((go - 0.15) / 0.3) * (1 - ease((go - OPEN) / 0.4)) else 0
	local flare = 0.5 + 0.5 * sin(t * 1.7) -- капюшон дышит
	-- Перед броском втянула шею, после колеса веер раскрывается волной и ложится обратно.
	local coil = if go then hill(go, 0, 0.16, 0.2, 0.34) else 0
	local show = if go then go - OPEN - 0.2 else -1
	for name, x in LOW do
		e[name] = { rad(x), 0, 0 }
	end
	e.Chest[1] += 0.22 * coil + 0.04 * sin(w * 0.5)
	e.Chest[2] = 0.2 * sin(w)
	e.Neck[2] = -0.26 * sin(w - 0.5)
	e.Neck2[1] += 0.3 * coil
	e.Neck2[2] = -0.12 * sin(w - 1)
	e.Neck3[2] = 0.1 * sin(w - 1.4)
	e.Head[1] += -0.35 * coil + 0.05 * sin(w * 0.5 + 1)
	e.Head[2] = 0.08 * sin(w - 1.8)
	e.Jaw = { -0.5 * hill(go or 0, 0.05, 0.2, 0.5, 0.62) - 0.35 * hill(go or 0, OPEN + 0.15, OPEN + 0.3, OPEN + 0.5, OPEN + 0.8), 0, 0 }
	local shake = max(0, sin(t * 0.9)) ^ 6 + coil
	e.Spine10[2] += 0.16 * sin(t * 44) * shake
	for i, k in FAN do
		local fan = 1 - 0.55 * ease((show - 0.035 * i) / 0.16) * (1 - ease((show - 0.3 - 0.05 * i) / 0.4))
		local wave = 0.05 * sin(w * 1.3 - i * 0.7) + 0.045 * flare
		for _, s in SIDES do
			e["Hood" .. k .. s[1]] = { rad(-34 + 1.5 * i) + wave, 0, s[2] * (rad(158 + 5 * i - HOOD[i]) * fan - wave) }
			e["Veil" .. k .. s[1]] = { rad(-26 + 1.5 * i) + wave * 1.3, 0, s[2] * (rad(156 + 5.5 * i - VEIL[i]) * fan - wave * 1.4) }
		end
	end
	self.wheel = wheel
	self.push = if go then 7 * hill(go, 0.3, 0.8, OPEN - 0.2, OPEN + 0.7) else 0
	self.lift = if go then 2.2 * hill(go, 0.16, 0.4, 0.42, 0.62) else 0
end

-- Окно набора: стойка своя, вылепленная. Перед колесом втягивает шею, на броске и после колеса капюшон раскрывается волной, погремушка трещит.
function Cobra.pose(self: any, dt: number)
	local t, go, e = self.t, self.go, self.extra
	local flare, rattle = self.flare or 0, self.rattle or 0
	local coil = if go then hill(go, 0, 0.16, 0.2, 0.34) else 0
	e.Neck2 = { 0.3 * coil + 0.12 * flare, 0.05 * sin(t * 1.3), 0 }
	e.Head = { -0.35 * coil - 0.1 * flare, 0.06 * sin(t * 1.3 - 1), 0 }
	e.Jaw = { -0.5 * max(coil, flare), 0, 0 }
	e.Spine10 = { 0, 0.2 * sin(t * 44) * max(rattle, coil), 0 }
	e.Halo = { 0, 0, t * 0.5 }
	local dive = self.dive or 0 -- прижалась: доля посадки в упряжке
	local shut = self.shut or dive -- капюшон сложен
	if dive > 0 then
		for name, x in LOW do
			e[name] = e[name] or { 0, 0, 0 }
			e[name][1] += rad(x) * dive
		end
	end
	for i, k in FAN do
		local wave = 0.05 * sin(t * 2.2 - i * 0.8) + 0.16 * flare * sin(t * 13 - i * 1.1)
		for _, s in SIDES do
			e["Hood" .. k .. s[1]] = { 0.12 * flare - 0.5 * shut, 0, s[2] * (0.1 * flare - wave * 0.5 + shut * rad(150 - HOOD[i]) * 0.8) }
			e["Veil" .. k .. s[1]] = { 0.2 * flare - 0.4 * shut, 0, s[2] * (0.16 * flare - wave + shut * rad(150 - VEIL[i]) * 0.8) }
		end
	end
	self.push, self.lift, self.wheel = 0, 0, 0
end

function Cobra.after(self: any, dt: number, at: CFrame, v: number)
	local rig, go, OPEN = self.rig, self.go, self.open
	local nodes, index = rig.nodes, rig.index
	-- Общая походка мотает корпус целиком: змее оставлена треть, волну даёт она сама. Тело лежит на дороге, звенья кверху почти не гнутся,
	-- иначе на посадке хвост вставал бы дыбом.
	local px, py, pz = at:ToObjectSpace(rig.root):ToEulerAnglesYXZ()
	put(nodes[index.Body], CFrame.fromEulerAnglesYXZ(px, py, pz).Rotation:Inverse() * CFrame.fromEulerAnglesYXZ(px * 0.5, py * 0.35, pz * 0.25))
	for i = 1, if self.stage then 0 else 9 do
		local node = nodes[index["Spine" .. i]]
		local x, y, z = (node.rot :: CFrame):ToEulerAnglesYXZ()
		put(node, CFrame.fromEulerAnglesYXZ(clamp(x, -0.05, 0.05), clamp(y, -0.6, 0.6), clamp(z, -0.05, 0.05)))
	end
	if go and go > 0.18 and go < OPEN + 0.46 then
		local size = rig.height / self.tall -- на сцене вылупления растёт на ходу
		local R, thick = self.round * size, self.thick * size
		local out = R + thick
		-- Обороты: сколько прошло дороги, но целое число, чтобы разматываться головой вперёд.
		if not self.turns then
			self.turns = max(1, math.round(v * (OPEN - CURL) / (TAU * out)))
		end
		local u = clamp((go - CURL + 0.1) / (OPEN - CURL + 0.1), 0, 1)
		local spin = TAU * self.turns * (u + 0.12 * sin(TAU * u) / TAU)
		local base = pi - self.long[6] / self.round
		local lands = go - CURL
		local squash = 1 - 0.09 * ring(lands, 16, 7)
		local hub = at * CF(0, out * squash, 0) * ANG(0, 0, 0.05 * sin(go * 9))
		local goal: { CFrame } = {}
		for i = 1, #CHAIN do
			local a = self.long[i] / self.round + base + spin
			local o, q = V3(0, cos(a), -sin(a)), V3(0, -sin(a), -cos(a))
			goal[i] = hub * CFrame.fromMatrix(o * R, q, -o, q:Cross(-o)) * self.rest[i]
		end
		-- От корня в обе стороны: место кости в кольце пересчитывается в поворот от соседней.
		local where: { CFrame } = {}
		local function seat(i: number, from: number?)
			local node = nodes[index[CHAIN[i]]]
			local up = (if from then where[from] else rig.root) * node.offset
			local want = up:Inverse() * goal[i]
			local k = curled(go, i, OPEN)
			local rot = if k >= 1 then want else (node.rot :: CFrame):Lerp(want, k)
			put(node, rot)
			where[i] = up * rot
		end
		seat(6)
		for i = 5, 1, -1 do
			seat(i, i + 1)
		end
		for i = 7, #CHAIN do
			seat(i, i - 1)
		end
		-- Лепестки становятся боками колеса, солнце его ступицей.
		local k = curled(go, 3, OPEN)
		for i, n in FAN do
			for _, s in SIDES do
				for q, name in { "Hood", "Veil" } do
					local node = nodes[index[name .. n .. s[1]]]
					put(node, (node.rot :: CFrame):Lerp(CF(-s[2] * thick * (0.85 + 0.2 * q), 0, 0) * ANG(0, s[2] * rad(84), 0) * ANG(0, 0, s[2] * rad(8 * (3 - i))), k))
				end
			end
		end
		local tongue = nodes[index.Tongue]
		put(tongue, CF(0, 0, 0.26 * rig.height * k) * (tongue.rot :: CFrame)) -- язык в пасти, иначе чертил бы под дорогой
		local dawn, halo = nodes[index.Dawn], nodes[index.Halo]
		local arc = where[3] * dawn.offset * (dawn.rot :: CFrame)
		put(halo, (halo.rot :: CFrame):Lerp((arc * halo.offset):Inverse() * hub * ANG(0, pi / 2, 0) * ANG(0, 0, -spin), k))
		if go > CURL and go < OPEN and not self.rolled then
			self.rolled = true
			self.burst(at * CF(0, 0.6, 0), 14, { color = Color3.fromHex("FFE45A"), color2 = Color3.fromHex("4DFFF0"), size = 1.3, life = 0.45, speed = 26, spread = 70, gravity = 20, glow = 1 })
		end
		if go > OPEN + 0.3 and not self.landed then
			self.landed = true
			self.burst(at * CF(0, 0.6, -2), 18, { color = Color3.fromHex("FFE45A"), color2 = Color3.fromHex("FFFFFF"), size = 1.5, life = 0.5, speed = 30, spread = 80, gravity = 26, glow = 1 })
		end
	elseif self.turns then
		self.turns, self.rolled, self.landed = nil, nil, nil
	end
	-- Зайчики от чешуи: пятна света на дороге у самого тела, не впереди.
	local h = rig.height
	for i, p in self.spots do
		local a = self.t * (0.8 + 0.13 * i) + i * 1.9
		local side = if i % 2 == 0 then 1 else -1
		local grow = 0.55 + 0.45 * sin(a * 1.7)
		p.Size = V3(h * 0.1 * grow + 0.2, 0.06, h * 0.2 * grow + 0.3)
		p.Transparency = 0.3 + 0.5 * (1 - grow)
		self:move(p, at * CF(side * h * (0.24 + 0.06 * sin(a)), 0.07, h * (0.55 - 0.32 * i + 0.1 * cos(a))) * ANG(0, 0.5 * sin(a * 0.7) + 0.7 * side, 0))
	end
end

---------------------------------------------------------------------------
-- Бык-осколок
---------------------------------------------------------------------------
local Bull: any = { HIT = 0.75, LONG = 2.3, FRONT = 8 }
-- Черепок: куда отлетает (в долях роста, оси зверя), как крутится, когда возвращается.
local SHARDS: { [string]: { any } } = {
	ShHump = { V3(0.1, 0.42, 0.5), V3(2.4, 0.8, 1.1), 1.62 },
	ShHumpL = { V3(-0.52, 0.2, 0.3), V3(1.2, 2.6, -1.4), 1.3 }, ShHumpR = { V3(0.46, 0.3, 0.42), V3(-1.4, -2.2, 1.6), 1.38 },
	ShRumpL = { V3(-0.42, 0.24, 0.5), V3(-1.6, 2, 1.2), 1.46 }, ShRumpR = { V3(0.5, 0.16, 0.36), V3(1.8, -2.4, -1), 1.54 },
	FloatAL = { V3(-0.34, 0.14, 0.24), V3(1, 3, 2), 1.2 }, FloatAR = { V3(0.36, 0.2, 0.3), V3(-2, -3, 1), 1.24 },
	FloatBL = { V3(-0.4, -0.06, 0.4), V3(2, 2, -2), 1.32 }, FloatBR = { V3(0.36, 0, 0.34), V3(1, -3, 2), 1.4 },
}
local FOLD = { FloatAL = V3(0.12, -0.15, 0.02), FloatAR = V3(-0.12, -0.15, 0.02), FloatBL = V3(0.09, -0.1, 0.02), FloatBR = V3(-0.09, -0.1, 0.02) } -- в упряжке держатся ближе к холке
local CHIPS = 16

function Bull.make(self: any)
	self.chips, self.cracks, self.next = {}, {}, 1
	for i = 1, 9 do -- трещина света под копытом: три щепки на шаг, по кругу
		local p = Make.wedge(V3(0.16, 0.08, 1.4), CF(0, -60, 0), Color3.fromHex(if i % 3 == 0 then "D2FBFF" else "1FC8FF"), self.root)
		p.Material, p.CastShadow = Enum.Material.Neon, false
		self.cracks[i] = { p = p, age = 9, at = CFrame.identity }
	end
	local anim: any = self.rig.anim
	local old: any = anim.onStep
	anim.onStep = function(at: Vector3, heavy: number, leg: any)
		if type(old) == "function" then
			(old :: any)(at, heavy, leg)
		end
		for k = 0, 2 do
			local c = self.cracks[self.next]
			self.next = self.next % #self.cracks + 1
			c.age, c.at = 0, CF(at.X, at.Y - 0.12, at.Z) * ANG(0, k * TAU / 3 + at.Z, 0) * CF(0, 0, -0.9)
		end
	end
end

function Bull.before(self: any, dt: number, v: number)
	local t, go = self.t, self.go
	local e = self.extra
	local fold = if self.stage then 0 else 1 -- в окне грива, хвост и черепки стоят как вылеплены
	table.clear(e)
	local w = t * 7
	local charge = if go then hill(go, 0, 0.3, 0.72, 0.95) else 0
	local cry = if go then hill(go, 1.62, 1.76, 1.95, 2.25) else 0
	local lick = 1 + 0.8 * charge
	-- Пламя на ветру: грива прижата назад, веер хвоста сложен вдвое и стелется.
	e.ManeA = { -0.42 * fold - 0.3 * charge + 0.35 * cry + 0.1 * lick * sin(w), 0.07 * sin(w * 0.6), 0 }
	e.ManeB = { -0.5 * fold - 0.3 * charge + 0.35 * cry + 0.11 * lick * sin(w - 0.8), 0.08 * sin(w * 0.6 - 0.7), 0 }
	e.ManeC = { -0.42 * fold - 0.2 * charge + 0.3 * cry + 0.12 * lick * sin(w - 1.6), 0.09 * sin(w * 0.6 - 1.4), 0 }
	for _, s in SIDES do
		local q = s[2]
		e["ManeD" .. s[1]] = { 0.08 * sin(w - 0.4), q * (0.2 * fold + 0.09 * sin(w - 1)), 0 }
		e["TailB" .. s[1]] = { 0.08 * sin(w - 2.6), 0, -q * (0.46 - 0.46 * cry) * fold + 0.05 * sin(w * 0.7) }
		e["TailB" .. s[1] .. "2"] = { 0.12 * sin(w - 3.4), 0, -q * 0.12 * fold }
		e["TailC" .. s[1]] = { 0.09 * sin(w - 2.9), 0, -q * (0.8 - 0.8 * cry) * fold + 0.05 * sin(w * 0.7 - 0.4) }
	end
	e.Tail = { (-0.62 + 0.5 * cry) * fold - 0.2 * charge, 0.12 * sin(t * 2.2), 0 }
	e.TailA = { 0.08 * sin(w - 2.4), 0, 0.05 * sin(w * 0.7) }
	e.TailA2 = { 0.13 * sin(w - 3.2), 0, 0 }
	local rear = self.rear or 0 -- окно набора: встал на дыбы, передние ноги поджаты
	if rear > 0 then
		for _, s in SIDES do
			local k = if s[2] > 0 then 1 else 0.75
			e["LegF" .. s[1] .. "1"] = { 0.95 * rear * k, 0, 0 }
			e["LegF" .. s[1] .. "2"] = { -1.5 * rear * k, 0, 0 }
			e["LegF" .. s[1] .. "3"] = { -0.5 * rear, 0, 0 }
			e["LegB" .. s[1] .. "1"] = { -0.5 * rear, 0, 0 }
		end
	end
	-- Разбег рогами вперёд, после сборки вскинул голову.
	e.Head = { 0, 0.12 * cry * sin(t * 26), 0 }
	e.Jaw = { -0.45 * cry, 0, 0 }
	self.push = if go then 5 * hill(go, 0.35, 0.78, 1.1, 1.9) - 1.6 * hill(go, 0, 0.25, 0.3, 0.45) else 0
	self.lift = if go then 1.5 * hill(go, 0.5, 0.72, 0.78, 1.05) else 0
end

-- Наклон головы к дороге в сцене: замах вверх, рога вниз до самого удара, рывок вверх, рёв. Скачка его не сбивает.
local function aim(go: number): number
	local hit = Bull.HIT
	local dip = hill(go, 0.16, 0.46, hit + 0.02, hit + 0.17)
	local toss = ring(math.max(0, go - hit - 0.06), 9, 4.5) * (if go > hit + 0.06 then 1 else 0)
	return 0.3 * hill(go, 0, 0.14, 0.18, 0.34) - 0.98 * dip + 0.62 * toss + 0.42 * hill(go, 1.6, 1.78, 1.98, 2.28)
end

function Bull.after(self: any, dt: number, at: CFrame, v: number)
	local rig, go = self.rig, self.go
	local h, t = rig.height, self.t
	if go then
		local hold = hill(go, 0, 0.12, 2, Bull.LONG)
		for i, name in { "Neck", "Head" } do
			local look = at:VectorToObjectSpace(rig:node(name).LookVector)
			local now = math.atan2(look.Y, -look.Z)
			local want = aim(go) * (if i == 1 then 0.55 else 1)
			local node = rig.nodes[rig.index[name]]
			put(node, (node.rot :: CFrame) * ANG((want - now) * hold, 0, 0))
		end
	end
	for name, s in SHARDS do
		local node = rig.nodes[rig.index[name]]
		local float = FOLD[name]
		local i = #name + string.byte(name, -1) + string.byte(name, -2)
		local move, turn = Vector3.zero, CFrame.identity
		if float then
			move = float * (if self.stage then 0 else h) + V3(0, 0.02 * h * sin(t * 2.3 + i), 0.012 * h * cos(t * 1.9 + i))
			turn = ANG(0.12 * sin(t * 1.7 + i), 0.16 * sin(t * 1.3 + i * 2), 0.1 * sin(t * 2.1 + i))
		end
		if go then
			local crack = 0.03 * hill(go, 0.3, 0.7, 0.72, 0.8)
			local fly = go - Bull.HIT
			local back = s[3]
			if fly > 0 and go < back then
				local u = fly / (back - Bull.HIT)
				-- Разлёт с торможением, висит, потом рывком домой.
				local far = (1 - (1 - min(1, u / 0.45)) ^ 3) * (1 - ease((u - 0.55) / 0.45) ^ 1.4)
				move += s[1] * h * far
				local a = s[2] * far * 1.6
				turn *= ANG(a.X, a.Y, a.Z)
			else
				move += s[1].Unit * h * crack * (1 + 0.5 * sin(go * 90 + i))
				local seat = go - back
				if seat > 0 and seat < 0.4 then -- щёлкнул на место
					move -= s[1].Unit * h * 0.035 * ring(seat, 22, 10)
					if not self.snap[name] then
						self.snap[name] = true
						self.burst(CF((rig:node(name) :: any).Position), 5, { color = Color3.fromHex("FFD76A"), color2 = Color3.fromHex("D2FBFF"), size = 1.1, life = 0.3, speed = 16, spread = 180, glow = 1 })
					end
				end
			end
		end
		local apart = self.scatter or 0 -- окно набора: насколько черепки разлетелись
		if apart > 0 then
			move += s[1] * h * apart
			turn *= ANG(s[2].X * apart * 0.6, s[2].Y * apart * 0.6, s[2].Z * apart * 0.6)
		end
		if go or float or self.stage then
			put(node, CF(move) * turn * (node.rot :: CFrame))
		end
	end
	if go and go >= Bull.HIT and not self.broke then
		self.broke = true
		local from = at * CF(0, h * 0.42, -h * 0.35)
		self.burst(from, 26, { color = Color3.fromHex("D2FBFF"), color2 = Color3.fromHex("1FC8FF"), size = 1.6, life = 0.5, speed = 46, spread = 180, gravity = 10, glow = 1 })
		for i = 1, CHIPS do
			local k = 0.5 + self.rnd:NextNumber() * 0.9
			local p = Make.shard(V3(1.5 * k, 0.35, 1.8 * k), from, Color3.fromHex(({ "FFF3E2", "FFF3E2", "1D3FD0", "FFB72B" })[i % 4 + 1]), self.root)
			local a = i / CHIPS * TAU
			self.chips[i] = { p = p, off = V3(0, 0, 0), v = V3(cos(a) * (16 + 14 * k), 10 + 16 * sin(a) + 8 * k, 8 + 20 * self.rnd:NextNumber()), spin = V3(self.rnd:NextNumber(-9, 9), self.rnd:NextNumber(-9, 9), 5), home = 0.62 + 0.55 * i / CHIPS, seat = V3(cos(a) * 0.2, 0.42 + 0.12 * sin(a), 0.25 - 0.6 * i / CHIPS) * h, from = V3(0, h * 0.42, -h * 0.35) }
		end
	end
	-- Мелкие осколки летят рядом с быком и слетаются обратно.
	for i, c in self.chips do
		local age = (go or 9) - Bull.HIT
		if age > c.home + 0.02 then
			c.p:Destroy()
			self.chips[i] = nil
			continue
		end
		local slow = (1 - exp(-3.2 * age)) / 3.2
		local free = c.from + c.v * slow + V3(0, -9 * age * age, 0)
		local k = ease((age - c.home * 0.5) / (c.home * 0.5)) ^ 1.5
		local spot: Vector3 = (free :: any):Lerp(c.seat, k)
		self:move(c.p, at * CF(spot) * ANG(c.spin.X * age, c.spin.Y * age, c.spin.Z * age))
	end
	for _, c in self.cracks do
		if c.age < 0.5 then
			c.age += dt
			local u = c.age / 0.45
			c.p.Transparency = clamp(u, 0, 1)
			self:move(c.p, if u < 1 then c.at else CF(0, -60, 0))
		end
	end
end

---------------------------------------------------------------------------
-- Трицератопс-купол
---------------------------------------------------------------------------
-- Воротник из тринадцати лучей. В упряжке он лежит на спине плащом и дышит, на замахе вскидывается волной от темени к щекам и стоит, пока стоит купол.
local Prism: any = { HIT = 0.16, LONG = 0.9, FRONT = 0 }
local RAYS: { { any } } = { { "FrillA", 0, 0 } }
for i, k in { "B", "C", "D", "E", "F", "G" } do
	for _, s in SIDES do
		table.insert(RAYS, { "Frill" .. k .. s[1], rad(20 * i), s[2] })
	end
end
local LAID = 1.02 -- на сколько верхний луч лежит назад в упряжке, боковые меньше: ниже плечи

function Prism.make(self: any)
	self.up, self.upV = 0, 0 -- насколько воротник раскрыт, на пружине
end

function Prism.before(self: any, dt: number, v: number)
	local t, go, e = self.t, self.go, self.extra
	table.clear(e)
	local held = self.held or 0 -- купол стоит; в окне набора и на сцене ставит сама сцена
	local rest = if self.stage then 1 - (self.shut or 0) else 0
	local wind = if go then hill(go, 0, 0.1, 0.12, 0.2) else 0 -- замах: воротник прижат до конца, голова вниз
	local want = if go and go < 0.13 then 0 elseif held > 0 then 1 else rest
	local n = max(1, math.ceil(dt * 120))
	for _ = 1, n do
		self.upV += ((want - self.up) * 420 - self.upV * 17) * dt / n
		self.up += self.upV * dt / n
	end
	local up = self.up
	local toss = if go and go > 0.13 then ring(go - 0.13, 9, 5) else 0 -- вскинул голову и вернул
	local shake = (self.rattle or 0) + (if held > 0 and held < Sim.DOME.warn then 0.7 else 0)
	for _, ray in RAYS do
		local phi, s = ray[2], ray[3]
		local late = phi / rad(120)
		local lie = LAID * (1 - 0.62 * late)
		-- Волна от темени к щекам: ближние к темени лучи встают первыми.
		local open = clamp(up * (1 + 0.35 * late) - 0.35 * late * (1 - clamp(up, 0, 1)), -0.15, 1.25)
		local a = lie * (1 - open) + 0.3 * wind * (1 - late)
			+ 0.035 * (1 - 0.5 * open) * sin(t * 2.1 - late * 2.2) -- дышит
			+ 0.05 * (self.flare or 0) * sin(t * 9 - late * 4) - 0.14 * (self.flare or 0)
			+ 0.07 * shake * sin(t * 47 + late * 9 + s) - 0.12 * (self.nod or 0)
			+ (if self.stage then 0 else 0.02 * clamp(v / 100, 0, 1) * sin(t * 15 - late * 5)) -- ветер треплет края
		-- Поворот вокруг касательной к воротнику, разложенный на углы позы.
		local ax, ay = cos(phi), -sin(phi) * s
		local sn, cs = sin(a), cos(a)
		e[ray[1]] = { math.asin(clamp(sn * ax, -1, 1)), math.atan2(sn * ay, cs), math.atan2((1 - cs) * ax * ay, (1 - cs) * ay * ay + cs) }
	end
	-- Голова: клюнула на замахе, вскинулась на раскрытии и упрямо опущена, пока держит.
	local brace = clamp(up, 0, 1) * (if self.stage then 0 else 1)
	local nod = self.nod or 0 -- картинка в магазине: голова опущена, веер смотрит на игрока
	e.Neck = { -0.3 * wind + 0.34 * toss - 0.06 * brace - 0.2 * nod, 0, 0 }
	e.Head = { -0.34 * wind + 0.42 * toss + 0.1 * brace - 0.14 * nod, 0.12 * nod + 0.02 * shake * sin(t * 40), 0 }
	e.Jaw = { -0.4 * (if go then hill(go, 0.13, 0.22, 0.45, 0.7) else 0), 0, 0 }
	local rear = self.rear or 0
	if rear > 0 then -- окно набора: привстал перед ударом
		for _, s in SIDES do
			e["LegF" .. s[1] .. "1"] = { 0.85 * rear * (if s[2] > 0 then 1 else 0.8), 0, 0 }
			e["LegF" .. s[1] .. "2"] = { -1.3 * rear, 0, 0 }
			e["LegB" .. s[1] .. "1"] = { -0.4 * rear, 0, 0 }
		end
	end
	self.push = if go then 1.6 * hill(go, 0.12, 0.24, 0.4, 0.85) - 1.2 * wind else 0
	self.lift = 0
end

function Prism.after(self: any, dt: number, at: CFrame, v: number)
	if self.go and self.go >= Prism.HIT and not self.broke then
		self.broke = true
		self.burst(self:crown(), 16, { color = Color3.fromHex("FFD21F"), color2 = Color3.fromHex("2F86FF"), size = 1.4, life = 0.4, speed = 34, spread = 180, glow = 1 })
	end
end

---------------------------------------------------------------------------
local KIND: { [string]: any } = { hoop_cobra = Cobra, shatter_bull = Bull, prism_ceratops = Prism }

-- stage: окно набора. root: куда класть части, burst: чем рисовать искры.
function Relic.new(rig: Rig.Rig, stage: { root: Instance, burst: (CFrame, number, any) -> () }?): Relic?
	local kind = KIND[rig.id]
	if not kind or not rig.index.Body then
		return nil
	end
	local self: any = setmetatable({ rig = rig, kind = kind, t = 0, push = 0, lift = 0, extra = {}, snap = {}, chips = {}, rnd = Random.new(3), HIT = kind.HIT, open = 1.5, rate = 1, done = {}, stage = stage, root = if stage then stage.root else Rig.root, burst = if stage then stage.burst else Fx.burst }, Relic)
	rig.anim.extra = self.extra
	kind.make(self)
	return self
end

function Relic.move(self: any, p: BasePart, at: CFrame)
	if self.stage then
		p.CFrame = at -- части в ViewportFrame общая очередь не двигает
	else
		table.insert(Rig.moveParts, p)
		table.insert(Rig.moveFrames, at)
	end
end

-- Середина раскрытого воротника, лицом вперёд: отсюда слетает купол.
function Relic.crown(self: any): CFrame
	local rig = self.rig
	return CF((rig:node("FrillA") :: CFrame).Position) * rig.root.Rotation
end

-- Главный миг. Бык: удар о преграду через HIT секунд. Кобра: long секунд катится колесом.
function Relic.act(self: any, long: number?)
	self.go, self.broke, self.rate = 0, nil, 1
	self.open = max(1.5, (long or 0) + 0.2)
	table.clear(self.snap)
end

-- Сводит зверя с тем, что решил Sim.beast: бык успевает разбежаться к приговорённому препятствию, кобра сворачивается на весь рывок.
-- ahead, x: где зверь на трассе. Отдаёт, где ему бежать поперёк дороги. smash: препятствие разлетелось.
function Relic.road(self: any, s: Sim.State, ahead: number, x: number, smash: (any) -> ()): number
	if self.kind == Prism then
		if s.dome > 0 and (self.held or 0) <= 0 then
			self:act()
		end
		self.held = s.dome
		return x
	end
	local front = ahead + self.rig.size.Z * 0.35 + self.kind.FRONT
	if next(s.doom) == nil then
		table.clear(self.done)
	end
	if self.kind == Cobra then
		if not self.go and s.stats.hoop and s.nitro > 1 and not s.race then
			self:act(s.nitro)
		end
		for id, item in s.doom do
			if not self.done[id] and s.stats.hoop and front >= item.d then
				self.done[id] = true
				smash(item)
			end
		end
		return x
	end
	for id, item in s.doom do
		if not self.done[id] and s.stats.ram then
			local wait = max(0, item.d - front - (if self.aim then 0 else 4)) / max(s.v, 30)
			if self.aim ~= item and wait <= self.HIT then
				self:act()
				self.aim = item
			end
			if self.aim == item then
				self.rate = clamp((self.HIT - self.go) / max(wait, 0.04), 0.6, 2.4)
				if wait <= 0 then
					self.done[id], self.rate = true, 1
					self.go = max(self.go, self.HIT)
					smash(item)
				end
			end
		end
	end
	-- Препятствие взято на прицел: сани могут уйти с полосы, бык добегает по ней.
	local aim, go = self.aim, self.go
	if not aim or not go then
		self.aim = nil
		return x
	end
	local w = ease(go / 0.35) * (1 - ease((go - self.HIT - 0.05) / 0.5))
	return x + (Sim.itemX(aim, s.t) - x) * w
end

function Relic.before(self: any, dt: number, v: number)
	self.t += dt
	if self.go then
		self.go += dt * self.rate
		if self.go > (if self.kind == Cobra then self.open + 1 else self.kind.LONG) then
			self.go = nil
		end
	end
	self.kind.before(self, dt, v)
end

function Relic.after(self: any, dt: number, at: CFrame, v: number)
	self.kind.after(self, dt, at, v)
end

function Relic.destroy(self: any)
	for _, p in self.spots or {} do
		p:Destroy()
	end
	for _, c in self.chips do
		c.p:Destroy()
	end
	for _, c in self.cracks or {} do
		c.p:Destroy()
	end
end

return Relic
