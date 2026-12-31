--!strict
-- Купол трицератопса: семь дуг веером вокруг поперечной оси под санями и шесть просветов между ними, всего 13 частей, как лучей в его воротнике.
-- Когда он стоит, решает Sim.shelter (s.dome), здесь только вид. Дуги слетают с воротника стопкой, ложатся у носа саней и раскрываются назад.
-- Конец виден по-разному: дрожит последнюю секунду и складывается вперёд; в воздухе захлопывается быстрее; хранитель его ломает, и дуги разлетаются.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shared = ReplicatedStorage:WaitForChild("Shared")
local Sim = require(Shared:WaitForChild("Sim"))
local Rig = require(script.Parent.Rig)
local Sound = require(script.Parent.Sound)

local Dome = {}
Dome.__index = Dome
local V3, CF, ANG = Vector3.new, CFrame.new, CFrame.Angles
local RULE = Sim.DOME
local HUES = { "FF4058", "FF8A1F", "FFD21F", "3FD04A", "18C8C0", "2F86FF", "8A4BFF" }
local RIBS = #HUES
local LOW, STEP = 12, 26 -- угол первой дуги от дороги впереди и шаг до следующей, градусы
local SIZE = V3(8.2, 10.6, 10.6) -- полширины, высота, вылет вперёд и назад
local WHITE, AWAY = Color3.new(1, 1, 1), CF(0, -500, 0)
Dome.FLY, Dome.OPEN = 0.17, 0.22 -- сколько летит стопка и сколько раскрывается одна дуга
Dome.END = { fold = 0.4, snap = 0.24, smash = 0.9 }
Dome.SIZE = SIZE
Dome.LONG = RULE.time + RULE.rise -- столько он стоит вместе с подъёмом

local function ease(u: number): number
	u = math.clamp(u, 0, 1)
	return u * u * (3 - 2 * u)
end
local function back(u: number): number
	local k = math.clamp(u, 0, 1) - 1
	return 1 + 2.4 * k ^ 3 + 1.4 * k ^ 2
end

export type Bit = { p: BasePart, full: Vector3, i: number, pane: boolean, hue: Color3, clear: number, show: number, tint: number, k: number }
export type Dome = { bits: { Bit }, holds: { Instance }, root: Instance, stage: boolean, age: number?, left: number, over: { t: number, how: string }?, hit: number, turn: { number }, from: CFrame?, last: CFrame, ticks: number, quiet: boolean, size: number, solid: number, veil: number, blast: (Dome) -> (), update: (Dome, number, number, CFrame, CFrame?) -> (), close: (Dome, string) -> (), hide: (Dome) -> (), destroy: (Dome) -> () }

-- solid: насколько он плотнее игрового (0..1): в окне набора сквозь него ехать не надо, должен читаться целым. veil: насколько спрятан (0..1), когда камера сцены подошла вплотную.
-- root: куда класть части. stage: окно набора, там части двигает само окно. size: во сколько раз больше обычного.
function Dome.new(root: Instance, stage: boolean?, size: number?): Dome
	local self: any = setmetatable({ bits = {}, holds = {}, root = root, stage = stage == true, age = nil, left = 0, over = nil, hit = 9, turn = table.create(RIBS, LOW), from = nil, last = CFrame.identity, ticks = 0, quiet = stage == true, size = size or 1, solid = 0, veil = 0 }, Dome)
	return self
end

-- Части собираются, когда купол понадобился первый раз: одна модель, остальные её копии.
local function build(self: any)
	for _, kind in { "rib", "pane" } do
		local pane = kind == "pane"
		local model = Rig.static(`dome_{kind}`, nil, CFrame.identity, nil, self.root)
		table.insert(self.holds, model)
		local first: BasePart = model:FindFirstChildWhichIsA("MeshPart") or model:FindFirstChildWhichIsA("BasePart") :: BasePart
		for i = 1, if pane then RIBS - 1 else RIBS do
			local p: any = first:Clone()
			local hue = Color3.fromHex(HUES[i])
			if pane then
				hue = hue:Lerp(Color3.fromHex(HUES[i + 1]), 0.5)
			end
			if p:IsA("MeshPart") then
				p.TextureID = ""
			end
			p.Material, p.CastShadow, p.Color, p.Transparency = Enum.Material.SmoothPlastic, false, hue, 1
			p.CFrame = AWAY
			p.Parent = model
			table.insert(self.bits, { p = p, full = first.Size, i = i, pane = pane, hue = hue, clear = if pane then 0.8 elseif i > 4 then 0.45 else 0.12, show = 1, tint = 0, k = 1 })
		end
		first:Destroy()
	end
end

local function move(self: any, p: BasePart, at: CFrame)
	if self.stage then
		p.CFrame = at
	else
		table.insert(Rig.moveParts, p)
		table.insert(Rig.moveFrames, at)
	end
end
-- Свойства меняются, только когда разница видна: на телефоне каждая запись стоит дороже счёта.
local function look(b: any, clear: number, tint: number)
	if math.abs(clear - b.show) > 0.03 or clear == 1 and b.show ~= 1 then
		b.show = clear
		b.p.Transparency = clear
	end
	if math.abs(tint - b.tint) > 0.08 or tint == 0 and b.tint ~= 0 then
		b.tint = tint
		b.p.Color = b.hue:Lerp(WHITE, tint)
	end
end
local function sound(self: any, name: string, pitch: number, loud: number)
	if not self.quiet then
		Sound.play(name, pitch, loud)
	end
end

-- О стенку что-то разбилось.
function Dome.blast(self: any)
	self.hit = 0
end

-- fold: срок вышел, snap: взлетели, smash: сломал хранитель.
function Dome.close(self: any, how: string)
	if self.age and (not self.over or how == "smash" and self.over.t < 0.05) then
		self.over = { t = 0, how = how }
		if how == "smash" then
			sound(self, "glass", 0.6, 1)
		else
			sound(self, "whip", 0.8, 0.5)
		end
	end
end

-- left: сколько ему ещё стоять (s.dome). at: где сани. from: воротник зверя, оттуда дуги вылетают и туда возвращаются.
function Dome.update(self: any, dt: number, left: number, at: CFrame, from: CFrame?)
	local all = RULE.time + RULE.rise
	if left > 0 and (self.over or not self.age) then
		if #self.bits == 0 then
			build(self)
		end
		self.over, self.age, self.hit, self.ticks = nil, 0, 9, 0
	end
	if not self.age then
		return
	end
	local over = self.over
	if left > 0 then
		self.age = all - left
	elseif not over then
		self:close("fold")
		over = self.over
	end
	self.hit += dt
	self.from = from or self.from
	self.last = at
	local age: number, hit: number = self.age, self.hit
	local warn = if over then 0 else math.clamp((RULE.warn - left) / 0.15, 0, 1)
	if left > 0 and left < RULE.warn then
		local n = math.floor((RULE.warn - left) / (RULE.warn / 3)) + 1
		if n > self.ticks then
			self.ticks = n
			sound(self, "tok", 0.7 + 0.12 * n, 0.8)
		end
	end
	local away = 1 -- 0: у воротника, 1: на месте
	local smash = 0
	if over then
		over.t += dt
		local long = Dome.END[over.how]
		if over.t >= long then
			self.age, self.over = nil, nil
			for _, b in self.bits do
				look(b, 1, 0)
				move(self, b.p, AWAY)
			end
			return
		end
		if over.how == "smash" then
			smash = over.t
		else
			away = 1 - ease((over.t / long - 0.55) / 0.45)
		end
	else
		away = 1 - (1 - math.clamp(age / Dome.FLY, 0, 1)) ^ 2
	end
	-- Стопка летит дугой от воротника к саням и растёт по пути.
	local size = self.size * (0.3 + 0.7 * away)
	local hub = at
	local source = self.from
	if away < 1 and source then
		local p = source.Position:Lerp(at.Position, away) + V3(0, 3 * self.size * 4 * away * (1 - away), 0)
		hub = CF(p) * source.Rotation:Lerp(at.Rotation, away)
	end
	local turn = self.turn
	for i = 1, RIBS do
		local want = LOW + STEP * (i - 1)
		local flat = LOW + 3 * i
		local now
		if over and over.how ~= "smash" then
			now = want + (flat - want) * ease((over.t / Dome.END[over.how] - 0.05 * (RIBS - i)) / 0.5)
		else
			now = flat + (want - flat) * back((age - Dome.FLY * 0.8 - 0.012 * i) / (Dome.OPEN * (0.6 + 0.4 * i / RIBS)))
			-- Удар прогибает переднюю дугу внутрь, волна уходит назад.
			local t = hit - 0.025 * (i - 1)
			if t > 0 and t < 0.6 then
				now += 9 * math.exp(-7 * t) * math.sin(22 * t) * (1 - 0.1 * i)
			end
			now += warn * 1.5 * math.sin(age * 38 + i * 2)
		end
		turn[i] = now
	end
	local wide, high = SIZE.X / 10 * size, SIZE.Y / 10 * size
	for _, b in self.bits do
		local i = b.i
		local a = if b.pane then (turn[i] + turn[i + 1]) / 2 else turn[i]
		local spread = if b.pane then math.clamp((turn[i + 1] - turn[i]) / STEP, 0.05, 1.3) else 1
		local clear, tint = b.clear + ((if b.pane then 0.58 else 0.05) - b.clear) * self.solid, 0
		local t = hit - 0.025 * (i - 1)
		if t > 0 and t < 0.3 then
			tint = 0.8 * (1 - t / 0.3)
			clear -= if b.pane then 0.25 * (1 - t / 0.3) else 0
		end
		if b.pane then
			clear += (1 - clear) * (1 - ease((age - 0.2 - 0.02 * i) / 0.2)) -- просветы затягиваются, когда дуги встали
		end
		if warn > 0 then -- просветы гаснут с хвоста, дуги мигают: сейчас сложится
			local pulse = 0.5 + 0.5 * math.sin((RULE.warn - left) * 6 * math.pi)
			clear = if b.pane then clear + (1 - clear) * ease((RULE.warn - left) / RULE.warn * 1.8 - 0.13 * (RIBS - i)) else clear + 0.4 * pulse * warn
			tint = math.max(tint, 0.6 * pulse * warn)
		end
		local frame = hub * ANG(math.rad(a - 90), 0, 0) * CF(0, b.full.Y / 2 * high, 0)
		if over then
			clear += (1 - clear) * (if b.pane then ease(over.t / 0.15) elseif smash > 0 then ease(smash / 0.9 - 0.35) else 0)
			if smash > 0 then
				local out = math.rad(a)
				local s = smash
				frame = CF(at:VectorToWorldSpace(V3((i % 3 - 1) * 26 * s, (26 * math.sin(out) + 12) * s - 48 * s * s, -30 * math.cos(out) * s)) :: Vector3) * frame * ANG(4 * s * (i % 2 * 2 - 1), 1.5 * s, 3 * s * (i % 3 - 1))
			end
		end
		clear += ((if b.pane then 1 else 0.93) - clear) * self.veil
		look(b, math.clamp(clear, 0, 1), tint)
		-- Размер меняется, пока купол растёт или складывается; стоящий купол только едет.
		local k = size * (1 + (if b.pane then spread * 10 else 0))
		if math.abs(k - b.k) > 0.03 * size then
			b.k = k
			b.p.Size = V3(b.full.X * wide, b.full.Y * high, math.max(0.05, b.full.Z * high * spread))
		end
		move(self, b.p, frame)
	end
end

-- Убрать сразу, без складывания: сценку в окне сменили.
function Dome.hide(self: any)
	self.age, self.over = nil, nil
	for _, b in self.bits do
		look(b, 1, 0)
		move(self, b.p, AWAY)
	end
end

function Dome.destroy(self: any)
	for _, hold in self.holds do
		hold:Destroy()
	end
	table.clear(self.holds)
	table.clear(self.bits)
	self.age, self.over = nil, nil
end

return Dome
