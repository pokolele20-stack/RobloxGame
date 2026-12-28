--!strict
-- Сцена зверя из набора: кусок его мира, солнце за спиной и сам зверь внутри одного ViewportFrame.
-- Зверь вбегает издалека, тормозит, смотрит на игрока и показывает способности: каждая это сценка из ACTS, имя сценки стоит в shared/Packs.
-- Камера сама отходит, пока зверь не влезет в отведённое место: высокий меряется ростом, длинный длиной.
-- ViewportFrame не рисует теней и частиц: тень это плоский круг, пыль и искры настоящие осколки.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shared = ReplicatedStorage:WaitForChild("Shared")
local Zones = require(Shared:WaitForChild("Zones"))
local Packs = require(Shared:WaitForChild("Packs"))
local Ui = require(script.Parent.Ui)
local Rig = require(script.Parent.Rig)
local Party = require(script.Parent.Party)
local Animator = require(script.Parent.Animator)
local Make = require(script.Parent.Make)
local Sound = require(script.Parent.Sound)

local Stage = {}
Stage.__index = Stage
local V3, CF, A = Vector3.new, CFrame.new, CFrame.Angles
local hex, sin, exp = Color3.fromHex, math.sin, math.exp
local TALL = 10 -- рост зверя в сцене
local LENS = 26 -- угол камеры
local LOOK = V3(-0.5, 0.05, -0.87).Unit -- откуда смотрит камера: зверь виден на три четверти
local RUN, STOP = 0.95, 0.4 -- сколько вбегает и сколько тормозит
local LEAP = 0.62 -- прыжок из окна после покупки
local FROM = V3(-30, 0, 46) -- откуда вбегает: справа из глубины, там нет предметов

-- at, foot: где в кадре стоит зверь, доли ширины и высоты. room: сколько места ему отведено, доли ширины и высоты. still: картинка для магазина, без выхода.
export type Opt = { at: number, foot: number, room: Vector2, aspect: number, still: boolean? }

local function disc(parent: Instance, at: CFrame, r: number, high: number, color: Color3): Part
	return Make.part(V3(high, r * 2, r * 2), at * A(0, 0, math.pi / 2), color, parent, nil, Enum.PartType.Cylinder)
end
-- Пружина с перелётом: 0 -> 1.
function Stage.spring(u: number): number
	local k = math.clamp(u, 0, 1) - 1
	return 1 + 2.7 * k ^ 3 + 1.7 * k ^ 2
end
local spring = Stage.spring
local function smooth(u: number): number
	local k = math.clamp(u, 0, 1)
	return k * k * (3 - 2 * k)
end
local function say(self: any, name: string, pitch: number?, loud: number?)
	if not self.still then
		Sound.play(name, pitch, loud)
	end
end

---------------------------------------------------------------------------
-- Способности. t: секунды сценки. Возвращает настроение зверя и скорость бега на месте.
---------------------------------------------------------------------------
type Act = { long: number, start: ((any) -> ())?, step: (any, number, number) -> (string, number), stop: ((any) -> ())? }
local ACTS: { [string]: Act } = {}
-- Самый сильный: рёв, круг по земле, камни в стороны.
ACTS.roar = {
	long = 2.5,
	start = function(self: any)
		self.hit = false
	end,
	step = function(self: any, t: number): (string, number)
		if t > 0.32 and not self.hit then
			self.hit = true
			self.jolt = 1
			self:burst(V3(0, 0.4, 0), 16, 15)
			say(self, "roar", 1.25, 0.45)
		end
		for i, ring in self.rings do
			local u = math.clamp((t - 0.32 - (i - 1) * 0.2) / 0.8, 0, 1)
			local r = TALL * (0.3 + 1.7 * (1 - (1 - u) ^ 2))
			ring.Size, ring.Transparency = V3(0.12, r * 2, r * 2), if u <= 0 or u >= 1 then 1 else 0.25 + 0.75 * u
		end
		return if t < 1.7 then "roar" else "idle", 0
	end,
	stop = function(self: any)
		for _, ring in self.rings do
			ring.Transparency = 1
		end
	end,
}
-- Взрослый сразу: малыш вырастает в четыре рывка. self.level: какой уровень сейчас показать.
local GROW = { { 0.55, 0.4 }, { 0.95, 0.6 }, { 1.35, 0.8 }, { 1.75, 1 } }
ACTS.grow = {
	long = 3,
	step = function(self: any, t: number): (string, number)
		local size, level = 1 - 0.75 * smooth(t / 0.3), 1
		for i, row in GROW do
			if t >= row[1] then
				local was = if i > 1 then GROW[i - 1][2] else 0.25
				size, level = was + (row[2] - was) * spring((t - row[1]) / 0.34), 1 + (self.pack.level - 1) * i / #GROW
				if (self.grew or 0) < i then
					self.grew = i
					self:burst(V3(0, TALL * row[2] * 0.4, 0), 5, 9)
					say(self, "tok", 0.8 + i * 0.16)
				end
			end
		end
		self:grown(size)
		self.level = math.floor(level)
		return if t > 1.8 then "joy" else "idle", 0
	end,
	stop = function(self: any)
		self:grown(1)
		self.level, self.grew = nil, nil
	end,
}
-- Цветной след: зверь обегает круг за своей спиной и возвращается, на его пути встаёт огонь.
local LAP, BURN = 1.9, 3.7 -- сколько бежит круг и когда огонь погас
ACTS.trail = {
	long = BURN,
	start = function(self: any)
		say(self, "boost")
	end,
	step = function(self: any, t: number): (string, number)
		local lap = 2 * math.pi * smooth(t / LAP)
		local r = 6.5 * self.q
		-- a: сколько пройдено по кругу. Ноль это место, где зверь стоит, оттуда влево от игрока и назад.
		local function way(a: number): Vector3
			return self.back * r * (1 - math.cos(a)) - self.right * r * sin(a)
		end
		if t < LAP then
			local ahead = self.back * sin(lap) - self.right * math.cos(lap)
			local turn = math.atan2(-ahead.X, -ahead.Z)
			local on = math.min(1, t / 0.2, (LAP - t) / 0.25)
			self.spot = CF(way(lap)) * A(0, turn * smooth(on), 0)
		else
			if self.spot then
				self.spot = nil
				self.jolt = 0.5
				say(self, "fire")
			end
		end
		for i, p in self.flame do
			local at = 2 * math.pi * (i - 0.5) / #self.flame
			local age = (lap - at) * r / 16 -- огонь встаёт, когда зверь уже пробежал
			local on = math.clamp(age / 0.35, 0, 1) * math.clamp((BURN - t) / 0.5, 0, 1)
			local high = (2.4 + i * 7 % 5 * 0.7) * self.q * on * (0.85 + 0.15 * sin(self.t * 14 + i * 2))
			p.Transparency = if on <= 0.02 then 1 else 0
			p.Size = V3((1.6 + i % 3 * 0.4) * self.q, math.max(0.1, high), (1.4 + i % 4 * 0.3) * self.q)
			p.CFrame = CF(way(at) + V3((i * 3 % 4 - 1.5) * 0.4 * self.q, high / 2 - 0.5, 0)) * A(0, i * 1.3, 0)
		end
		return if t < LAP - 0.1 then "run" else "joy", 40
	end,
	stop = function(self: any)
		for _, p in self.flame do
			p.Transparency = 1
		end
		self.spot = nil
	end,
}
Stage.ACTS = ACTS

---------------------------------------------------------------------------
-- Постановка
---------------------------------------------------------------------------
function Stage.new(parent: Instance, pos: UDim2, size: UDim2, pack: Packs.Pack, o: Opt): any
	local world = Zones.list[pack.world].id
	local sky, ground = hex(pack.sky), hex(pack.ground)
	local view = Ui.new("ViewportFrame", {
		Name = "Stage", BackgroundColor3 = sky, BorderSizePixel = 0, Position = pos, Size = size,
		Ambient = Color3.fromRGB(205, 200, 200), LightColor = Color3.new(1, 1, 1), LightDirection = V3(0.6, -1, 0.7),
	}, parent)
	local self: any = setmetatable({ view = view, pack = pack, still = o.still == true, t = 0, clock = 0, size = 1, jolt = 0, embers = {}, chips = {}, rings = {}, flame = {}, act = nil }, Stage)
	local box = Instance.new("Model")
	box.Name = "Set"
	box.Parent = view
	local rig = Party.petRig(pack.pet, "normal", TALL)
	rig.direct = true -- внутри ViewportFrame общая очередь перестановок не нужна
	rig.model.Parent = view
	self.rig = rig
	local full = rig.full or rig.size

	-- Сколько studs по высоте влезает в кадр там, где стоит зверь. q: во сколько раз сцена больше обычной, на столько же растут предметы мира.
	local wide = full.X * math.abs(LOOK.Z) + full.Z * math.abs(LOOK.X)
	local see = math.max(full.Y / o.room.Y, wide / (o.aspect * o.room.X))
	local q = see / 15
	local far = see / 2 / math.tan(math.rad(LENS / 2))
	local aim = V3(0, see * (o.foot - 0.5), 0)
	local base = CFrame.lookAt(aim + LOOK * far, aim)
	local cam = Instance.new("Camera")
	cam.FieldOfView = LENS
	cam.Parent = view
	view.CurrentCamera = cam
	self.lens = base * CF((0.5 - o.at) * see * o.aspect, 0, 0)
	cam.CFrame = self.lens

	-- Земля до горизонта, солнце за спиной зверя, горы в два ряда и предметы мира по бокам. Под каждым предметом тень.
	local look, right = (base.LookVector * V3(1, 0, 1)).Unit, base.RightVector
	self.back, self.right = look, right
	disc(box, CF(0, -3, 0), 190 * q, 3, ground)
	disc(box, CF(0, -1.45, 0), 12 * q, 1.6, ground:Lerp(Color3.new(1, 1, 1), 0.12))
	local function back(z: number, x: number, y: number): CFrame
		local at = look * z * q + right * x * q + V3(0, y * q, 0)
		return CFrame.lookAt(at, at - look)
	end
	Make.part(V3(0.4, 40 * q, 40 * q), back(78, 3, 13) * A(0, math.pi / 2, 0), hex(pack.sun):Lerp(sky, 0.55), box, Enum.Material.Neon, Enum.PartType.Cylinder)
	Make.part(V3(0.4, 31 * q, 31 * q), back(77, 3, 13) * A(0, math.pi / 2, 0), hex(pack.sun), box, Enum.Material.Neon, Enum.PartType.Cylinder)
	-- Горы: плиты, поставленные углом вверх. z, x, высота вершины; ближние темнее.
	for _, row in { { 74, -58, 15 }, { 74, -33, 24 }, { 74, 36, 19 }, { 74, 62, 25 }, { 68, -47, 13 }, { 68, -15, 9 }, { 68, 24, 10 }, { 68, 49, 15 } } do
		local side, up = 46, row[3]
		Make.part(V3(0.4, side * q, side * q), back(row[1], row[2], up - side * 0.7071) * A(0, math.pi / 2, 0) * A(math.pi / 4, 0, 0), ground:Lerp(sky, if row[1] > 70 then 0.6 else 0.36), box)
	end
	for _, row in { { "a", 15, 24, 20, 2 }, { "b", 11, 19, 6, 4 }, { "o1", 6, 15, 12, 2.4 }, { "c", 15, 40, 30, 1 }, { "b", 15, 10, 50, 1 }, { "bit1", 2.4, 9, -4, 1 } } :: { { any } } do
		local id = `{world}_{row[1]}`
		if Rig.known(id) then
			local at = CF(row[3] * q, -1.55, row[4] * q)
			Rig.static(id, row[2] * q, at * A(0, row[5], 0), nil, box)
			disc(box, at * CF(1.2 * q, 0.02, -1 * q), row[2] * 0.42 * q, 0.08, ground:Lerp(Ui.INK, 0.35))
		end
	end
	self.shade = disc(view, CF(0, -0.52, 0), TALL * 0.4, 0.1, Ui.INK)
	self.shade.Transparency = 0.62

	-- Вещи сценок: круги рёва, огонь следа, осколки.
	local one, two = hex(pack.trail[1]), hex(pack.trail[2])
	local function hidden(p: BasePart): BasePart
		p.Transparency = 1
		return p
	end
	for i = 1, 2 do
		self.rings[i] = hidden(Make.part(V3(0.12, 1, 1), CF(0, -0.36 + i * 0.03, 0) * A(0, 0, math.pi / 2), if i == 1 then one else two, view, Enum.Material.Neon, Enum.PartType.Cylinder))
	end
	for i = 1, if o.still then 0 else 54 do
		self.flame[i] = hidden(Make.shard(V3(2, 3, 2.6), CF(), if i % 3 == 0 then two else one, view, true))
	end
	for i = 1, if o.still then 0 else 26 do
		self.chips[i] = { p = hidden(Make.shard(V3(0.6, 0.9, 0.6) * (0.6 + i % 4 * 0.25), CF(), if i % 3 == 0 then Ui.WHITE elseif i % 3 == 1 then one else two, view, true)), life = 0, at = Vector3.zero, v = Vector3.zero }
	end
	for i = 1, if o.still then 7 else 16 do
		self.embers[i] = { p = Make.shard(V3(0.34, 0.5, 0.34) * (0.7 + i % 4 * 0.25) * q, CF(), if i % 3 == 0 then Ui.WHITE else one, view, true), x = sin(i * 2.4) * 17 * q, z = math.cos(i * 1.7) * 9 * q, y = i / 14 % 1, v = 0.05 + i % 5 * 0.012 }
	end
	self.q = q
	for _ = 1, 24 do
		Animator.step(rig, 1 / 30, CF(0, -0.45, 0), if o.still then "idle" else "run", 40)
	end
	self.enter = not o.still
	if self.enter then
		Animator.step(rig, 1 / 30, self:way(0), "run", 60)
	end
	return self
end

-- Где зверь на выходе: u от 0 до 1. Бежит по прямой к месту, у самого места разворачивается к игроку.
function Stage.way(self: any, u: number): CFrame
	local at = FROM * (1 - u)
	local face = CFrame.lookAt(Vector3.zero, -FROM * V3(1, 0, 1)):Lerp(CFrame.identity, smooth((u - 0.8) / 0.2))
	return CF(at.X, -0.45, at.Z) * face
end

-- Размер зверя против взрослого.
function Stage.grown(self: any, size: number)
	local s = math.max(0.1, size)
	if math.abs(s - self.size) > 1e-3 then
		self.rig:resize(s / self.size)
		self.size = s
		self.shade.Size = V3(0.1, TALL * 0.8 * s, TALL * 0.8 * s)
	end
end

-- Осколки в стороны и вверх.
function Stage.burst(self: any, at: Vector3, n: number, power: number)
	for _, c in self.chips do
		if n <= 0 then
			break
		end
		if c.life <= 0 then
			n -= 1
			local a = n * 2.4 + self.t
			c.life, c.at, c.v = 0.95, at + V3(math.cos(a), 0, sin(a)) * TALL * 0.3, V3(math.cos(a), 0.9 + n % 3 * 0.35, sin(a)) * power
		end
	end
end

-- Показать способность сейчас. false: зверь ещё вбегает или уже прыгает из окна.
function Stage.play(self: any, name: string): boolean
	if self.enter or self.gone or not ACTS[name] then
		return false
	end
	self:cease()
	self.act, self.since = name, 0
	local start = ACTS[name].start
	if start then
		start(self)
	end
	return true
end
function Stage.cease(self: any)
	local act: Act? = if self.act then ACTS[self.act] else nil
	self.act = nil
	local stop = act and act.stop
	if stop then
		stop(self)
	end
end

-- Прыжок из окна на игрока. Сколько он длится, столько окну ещё жить.
function Stage.leap(self: any): number
	self:cease()
	self.enter, self.gone = false, 0
	self:burst(V3(0, 0.4, 0), 12, 13)
	say(self, "jump")
	return LEAP
end

function Stage.update(self: any, dt: number)
	self.t += dt
	local t, rig = self.t, self.rig
	local at, mood, pace = CF(0, -0.45, 0) * A(0, sin(t * 0.7) * 0.1, 0), "idle", 0
	if self.gone then
		-- Присел, оттолкнулся и мимо камеры.
		self.gone += dt
		local u = math.clamp((self.gone - 0.16) / (LEAP - 0.16), 0, 1)
		local to = self.lens.Position + LOOK * 4
		at = CF(Vector3.zero:Lerp(to, u ^ 1.6) + V3(0, sin(u * math.pi) * 5 - (if u == 0 then 0.6 else 0), 0))
		mood = if u > 0 then "air" else "idle"
		self.shade.Transparency = 0.62 + 0.38 * u
	elseif self.enter then
		if t < RUN then
			local u = t / RUN
			at, mood, pace = self:way(1 - (1 - u) ^ 1.35), "run", 60
		else
			if not self.braked then
				self.braked, self.jolt = true, 0.8
				self:burst(V3(0, 0, -2), 9, 9)
				say(self, "land")
			end
			-- Тормозит всеми лапами: наклон вперёд гаснет.
			local u = (t - RUN) / STOP
			at = CF(0, -0.45, -1.4 * sin(math.min(1, u) * math.pi)) * A(-0.16 * sin(math.min(1, u) * math.pi), 0, 0)
			self.enter = u < 1
		end
	elseif self.act then
		self.since += dt
		local act = ACTS[self.act]
		if self.since >= act.long then
			self:cease()
		else
			mood, pace = act.step(self, self.since, dt)
			at = CF(0, -0.45, 0) * (self.spot or CFrame.identity)
		end
	elseif self.still then
		-- Картинка в магазине: раз в несколько секунд красуется.
		mood = if t % 6 < 1.7 then "joy" else "idle"
	end
	Animator.step(rig, dt, at, mood :: any, pace)
	self.shade.CFrame = CF(at.X, -0.52, at.Z) * A(0, 0, math.pi / 2)
	for _, c in self.chips do
		if c.life > 0 then
			c.life -= dt
			c.v += V3(0, -34 * dt, 0)
			c.at += c.v * dt
			c.p.CFrame, c.p.Transparency = CF(c.at) * A(c.life * 9, c.life * 7, 0), if c.life > 0.3 then 0 else 1 - math.max(0, c.life) / 0.3
		end
	end
	for _, s in self.embers do
		s.y = (s.y + s.v * dt) % 1
		s.p.CFrame = CF(s.x + sin(t + s.z) * 0.8, s.y * 17 * self.q, s.z) * A(t * s.v * 20, t, 0)
		s.p.Transparency = if s.y > 0.85 then (s.y - 0.85) / 0.15 else 0
	end
	-- Камера чуть плывёт, поэтому дальнее и ближнее едут по-разному. На ударе вздрагивает.
	self.jolt *= exp(-dt * 7)
	local sway = if self.still then 0.3 else 0.8
	local cam: Camera = self.view.CurrentCamera
	cam.CFrame = self.lens * CF(sin(t * 0.55) * sway, sin(t * 0.4) * 0.25 * sway + sin(t * 60) * 0.35 * self.jolt, -0.6 * self.jolt)
end

function Stage.destroy(self: any)
	self.rig:destroy()
	self.view:Destroy()
end

return Stage
