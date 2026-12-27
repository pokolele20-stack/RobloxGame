--!strict
-- Конец первой погони. Трамплин, сани не долетают, йети виснет у них на задке. Игрок отгибает ему пальцы, постромки лопаются, йети падает.
-- u: секунды истории от края трамплина, их гонят часы FLY. Дальше три пальца (n: сколько отогнуто) и падение (g: секунды).
local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local Track = require(Shared:WaitForChild("Track"))
local Sim = require(Shared:WaitForChild("Sim"))
local Env = require(script.Parent.Env)
local Rig = require(script.Parent.Rig)
local Make = require(script.Parent.Make)
local Animator = require(script.Parent.Animator)
local Double = require(script.Parent.Double)
local Path = require(script.Parent.Path)
local Fx = require(script.Parent.Fx)
local Sound = require(script.Parent.Sound)
local Kit = require(script.Parent.IntroKit)
local Story = require(script.Parent.IntroStory)

local Fall = { white = 0 } -- white: насколько кадр уже в снежном облаке
local V3, CF, A = Vector3.new, CFrame.new, CFrame.Angles
local sin, cos, pi, clamp, max, min = math.sin, math.cos, math.pi, math.clamp, math.max, math.min
local ease, palm, flat, mix = Kit.ease, Kit.palm, Kit.flat, Kit.mix

-- Пропасть первой погони.
local EDGE, LONG = 0, 0
for i = 0, 12 do
	for _, item in Track.chunk(1, i, true) do
		if item.kind == "gap" then
			EDGE, LONG = item.d, item.move :: number
		end
	end
end
Fall.LIP = EDGE - Sim.RAMP -- край трамплина
Fall.FROM = Fall.LIP - 92 -- отсюда ведёт сцена, а не игрок
local LIP, FAR = Fall.LIP, EDGE + LONG
local FAST, UP, G = 68, 56, 105 -- ход на трамплине, толчок вверх и тяжесть, как в Sim

local GRAB, CLING = 0.86, 1.14 -- схватил; сани легли на край
-- Экран и история: { секунда, u, скорость }.
local FLY = { { 0, 0, 1 }, { 0.3, 0.26, 0.55 }, { 1.05, 0.6, 0.42 }, { 1.55, GRAB, 0.75 }, { 2, CLING, 0.45 }, { 2.5, 1.45, 1 } }
local BEND = 0.95 -- сколько отгибается палец
local FINGER = { "D", "C", "B" }

---------------------------------------------------------------------------
-- Йети
---------------------------------------------------------------------------
local FIST, OPEN = { 0.12, 0.08, 0.08, 0.12, 0.25 }, { 1, 1.05, 1, 0.95, 1 }
local POPS = { 0.62, 0.68, 0.62 } -- какая доля отгибания прошла, когда палец поддался и встал торчком
local LEAP = 0.24 -- оттолкнулся
-- Поза без хватающей руки: она держит поручень сама.
local AIR: { Kit.Key } = {
	{ LEAP - 0.12, { p = V3(0, -3.6, 0), r = V3(-0.1, 0, 0), chest = V3(-0.1, 0, 0), neck = V3(0.2, 0, 0), head = V3(0.3, 0, 0), jaw = 0.4, HL = CF(-6.4, 2, -8), FL = CF(-4, 1.3, 1), FR = CF(4, 1.3, 2.4), gL = FIST, eL = V3(-1, 0.3, 0.6), beard = V3(0.4, 0, 0), cape = V3(0.4, 0, 0.1) } },
	{ LEAP + 0.14, { p = V3(0, 0, 0), r = V3(-0.35, 0, 0), chest = V3(0.12, 0, 0), neck = V3(0.3, 0, 0), head = V3(0.3, 0, 0), jaw = 0.9, HL = palm(V3(-8, 14, -9), V3(0.2, -0.8, -0.6), V3(0, 0.6, -1)), FL = CF(-4.4, -1, 6) * A(-1.2, 0, 0), FR = CF(4, 0.4, 5) * A(-1, 0, 0), gL = OPEN, eL = V3(-1, 0, 0.6), beard = V3(0.1, 0, 0), cape = V3(-0.2, 0, 0.1) } },
	{ GRAB, { p = V3(0, 0, 0), r = V3(0.1, 0.05, 0.05), chest = V3(0.1, 0, 0.05), neck = V3(0.25, 0, 0), head = V3(0.2, 0, 0.05), jaw = 1, HL = palm(V3(-9, 20, -8), V3(0.2, -0.6, -0.8), V3(-0.1, 0.8, -1)), FL = CF(-4.6, 0.5, 8) * A(-1.1, 0, 0), FR = CF(3.8, -0.6, 7) * A(-0.9, 0, 0), gL = OPEN, eL = V3(-1, 0, 0.6), beard = V3(-0.2, 0, 0), cape = V3(-0.5, 0, 0.2) } },
	{ CLING + 0.12, { p = V3(0, 0, 0), r = V3(0.62, 0.1, 0.14), chest = V3(0.18, 0, 0.12), neck = V3(0.1, 0, 0), head = V3(0.05, 0, 0.1), jaw = 0.5, HL = palm(V3(-10, 15, -5), V3(0.2, -0.3, -1), V3(-0.5, 1, -0.2)), FL = CF(-4.6, 0.5, -3) * A(0.4, 0, 0), FR = CF(3.6, -1.6, -5) * A(0.5, 0, 0), gL = OPEN, eL = V3(-1, -0.2, 0.6), beard = V3(-0.6, 0, 0), cape = V3(0.4, 0, 0.2) } },
	{ CLING + 0.55, { p = V3(0, 0, 0), r = V3(0.46, 0.12, 0.1), chest = V3(0.12, 0, 0.12), neck = V3(0.24, 0, 0), head = V3(0.2, -0.08, 0.1), jaw = 0.8, HL = palm(V3(-9, 17, -8), V3(0.2, -0.3, -1), V3(-0.3, 1, -0.2)), FL = CF(-4.6, 0.5, 7) * A(-0.9, 0, 0), FR = CF(3.6, -1.6, 3) * A(-0.5, 0, 0), gL = { 0.9, 1, 1, 0.9, 1 }, eL = V3(-1, -0.3, 0.3), beard = V3(-0.3, 0, 0.1), cape = V3(-0.3, 0, 0.2) } },
}
-- Падает спиной вперёд, грозит кулаком.
local DROP: { Kit.Key } = {
	{ 0, { r = V3(0.46, 0.12, 0.1), chest = V3(0.12, 0, 0.12), neck = V3(0.24, 0, 0), head = V3(0.2, -0.08, 0.1), jaw = 0.7, brow = { 1, 1 }, HR = palm(V3(3, 25, -7.5), V3(0, -1, -0.15), V3(0, -0.1, -1)), HL = palm(V3(-9, 17, -8), V3(0.2, -0.3, -1), V3(-0.3, 1, -0.2)), gR = OPEN, gL = OPEN, eR = V3(1, -0.3, 0.3), eL = V3(-1, -0.3, 0.3), FL = CF(-4.6, 0.5, 7) * A(-0.9, 0, 0), FR = CF(3.6, -1.6, 3) * A(-0.5, 0, 0) } },
	{ 0.35, { r = V3(0.6, 0.1, 0.05), chest = V3(0.1, 0, 0), neck = V3(0.3, 0, 0), head = V3(0.35, 0, 0), jaw = 0.3, brow = { -1, -1 }, HR = palm(V3(7, 22, -7), V3(-0.2, 0, -1), V3(0.2, 1, 0)), HL = palm(V3(-10, 20, -6), V3(0.2, 0, -1), V3(-0.3, 1, 0)), gR = OPEN, gL = OPEN, eR = V3(1, -0.3, 0.3), eL = V3(-1, -0.3, 0.3), FL = CF(-5, 1, -2) * A(0.6, 0, 0), FR = CF(4.6, 0, -5) * A(0.8, 0, 0) } },
	{ 0.75, { r = V3(0.75, 0.05, 0), chest = V3(0.1, 0.1, 0), neck = V3(0.35, 0, 0), head = V3(0.4, 0, 0), jaw = 1, brow = { 1, 1 }, HR = CF(8, 21, -7) * A(1.5, 0, 0), HL = palm(V3(-11, 14, -3), V3(0.2, 0.3, -1), V3(-0.8, 1, 0)), gR = FIST, gL = OPEN, eR = V3(1, -0.3, 0.3), eL = V3(-1, -0.3, 0.3), FL = CF(-5, 0, 3) * A(-0.4, 0, 0), FR = CF(4.6, -1, -3) * A(0.4, 0, 0) } },
	{ 2.4, { r = V3(1.05, 0, -0.1), chest = V3(0.1, -0.1, 0), neck = V3(0.35, 0, 0), head = V3(0.4, 0, 0), jaw = 1, brow = { 1, 1 }, HR = CF(8, 21, -7) * A(1.5, 0, 0), HL = palm(V3(-12, 16, -3), V3(0.2, 0.3, -1), V3(-0.8, 1, 0)), gR = FIST, gL = OPEN, eR = V3(1, -0.3, 0.3), eL = V3(-1, -0.3, 0.3), FL = CF(-5, 1, -3) * A(0.4, 0, 0), FR = CF(4.6, 0, 3) * A(-0.4, 0, 0) } },
}
local LAG = { chest = 0.02, neck = 0.04, head = 0.06, beard = 0.1, cape = 0.12, gL = 0.05 }

---------------------------------------------------------------------------
-- Игрок
---------------------------------------------------------------------------
local SIT = flat({ hip = { 1.5, 1.3 }, knee = { 1.35, 1.15 }, arm = { 1.2, 1.1 }, folds = { 0.4, 0.3 }, wide = { 0.3, 0.3 }, lean = 0.25, neck = 0.1 })
local CLUTCH = flat({ hip = { 1.4, 0.9 }, knee = { 1.4, 1.2 }, arm = { 1.4, 2.2 }, folds = { 0.3, 0.4 }, wide = { 0.5, 0.6 }, lean = -0.2, neck = 0 })
local PULL = flat({ hip = { 1.5, 0.4 }, knee = { 1.7, 1.5 }, arm = { 1.6, 1.5 }, folds = { 0.3, 0.3 }, wide = { 0.1, 0.1 }, lean = 0.4, neck = 0.2 })
local HEAVE = flat({ hip = { 1.7, 0.9 }, knee = { 1.2, 1.1 }, arm = { 1.6, 1.5 }, folds = { 0.15, 0.15 }, wide = { 0.1, 0.1 }, lean = -0.4, neck = 0.35 })
local KICK = flat({ hip = { 1.9, 1.9 }, knee = { 0.35, 0.35 }, arm = { 0.95, 0.8 }, folds = { 0.4, 0.4 }, wide = { 0.8, 0.9 }, lean = -0.5, neck = 0.6 })
local COIL = flat({ hip = { 2.1, 2.1 }, knee = { 2, 2 }, arm = { 1.3, 1.1 }, folds = { 0.4, 0.4 }, wide = { 0.65, 0.75 }, lean = -0.2, neck = 0.6 })
local PEEK = flat({ hip = { 1.3, 1.1 }, knee = { 1.7, 1.5 }, arm = { 0.8, 2.4 }, folds = { 0.6, 0.3 }, wide = { 0.3, 0.5 }, lean = 0.5, neck = 0.1 })

---------------------------------------------------------------------------
-- Камера: { p, l, угол } от саней (at) или от трассы (road)
---------------------------------------------------------------------------
type View = { p: Vector3, l: Vector3, f: number, r: number }
local function blend(a: View, b: View, k: number): View
	return { p = a.p:Lerp(b.p, k), l = a.l:Lerp(b.l, k), f = a.f + (b.f - a.f) * k, r = a.r + (b.r - a.r) * k }
end

export type Fall = any
-- o: party, who (дублёр), dress, s (Sim.State), cam (откуда камера). Яйцо лежит в санях: party.loot.
function Fall.new(o: any): Fall
	local folder = Instance.new("Folder")
	folder.Name, folder.Parent = "Fall", Rig.root
	local yeti = Rig.new("yeti_king", Story.HEIGHT, nil, "normal", "yeti_king")
	local cam = Env.camera()
	local v = max(o.s.v, 40)
	local beast = o.beast or { x = -26, lead = 30 } -- откуда бежал хранитель заезда
	local self = {
		party = o.party, who = o.who, dress = o.dress, s = o.s, folder = folder, yeti = yeti, K = yeti.scale, beast = beast, t = 0, run = 2 * (LIP - o.s.d) / (v + FAST), from = o.s.d, v0 = v, x0 = o.s.x,
		n = 0, since = 9, bend = nil :: number?, idle = 0, hang = 0, grab = nil :: Vector3?, g = nil :: number?, pressed = false, auto = false, gone = {}, bits = {}, done = false, heard = {},
		view = { p = cam.CFrame.Position, l = (cam.CFrame * CF(0, 0, -40)).Position, f = cam.FieldOfView, r = 0 },
	}
	local dice = Random.new(4)
	local function n(a: number, b: number): number
		return dice:NextNumber(a, b)
	end
	-- Стенки ущелья и снег на дне.
	for side = 0, 1 do
		for row = 0, 4 do
			for i = -3, 3 do
				local far = i * 17 + n(-3, 3)
				Rig.static("den_rock", n(15, 22), Path.frame(EDGE + side * LONG + (side * 2 - 1) * (8 - row * 0.8), far, -17 - row * 15) * A(n(0, 0.5), n(0, 6), 0), nil, folder)
			end
		end
	end
	for _ = 1, 18 do
		Rig.static("clod_a", n(18, 34), Path.frame(EDGE + n(0, LONG), n(-60, 60), -104) * A(0, n(0, 6), 0), nil, folder)
	end
	-- Крошка: из-под полозьев на краю и из-под рук.
	for i = 1, 26 do
		self.bits[i] = { rig = Rig.new(if i % 2 == 0 then "clod_a" else "clod_b", n(0.4, 1.9)), t = 99, v = Vector3.zero, at = Vector3.zero, spin = dice:NextUnitVector() }
	end
	-- Звери по рядам: первой рвётся постромка вожака.
	local pets = {}
	for i, p in o.party.pets do
		pets[i] = p
	end
	self.rows = #o.party.lines
	self.pets = pets
	return self
end

local function cue(self: Fall, key: any, name: string, pitch: number, loud: number, shake: number?)
	if not self.heard[key] then
		self.heard[key] = true
		Sound.play(name, pitch, loud)
		if shake then
			Fx.shake(shake)
		end
	end
end
-- count комьев летят из точки.
local function spray(self: Fall, at: Vector3, count: number, wide: number, up: number)
	for _, b in self.bits do
		if count > 0 and b.t > 1.6 then
			count -= 1
			b.t, b.at = 0, at + V3(math.random() - 0.5, math.random() * 0.4, math.random() - 0.5) * wide
			b.v = V3((math.random() - 0.5) * 22, up * (0.4 + math.random()), (math.random() - 0.5) * 22)
		end
	end
end

-- Где сани: d, x, y, нос.
local function sledAt(self: Fall, u: number): (number, number, number, number)
	local n, g = self.n + (if self.bend then ease(self.bend / BEND) else 0), self.g
	if u < 0 then
		local t = u + self.run
		local d = self.from + self.v0 * t + (FAST - self.v0) * t * t / (2 * self.run)
		-- Трамплин поднимает нос последние метры.
		return d, self.x0 * (1 - ease(t / (self.run * 0.8))), 2.2 * ease((d - LIP + 14) / 14), 0.24 * ease((d - LIP + 16) / 12)
	end
	local d, y = LIP + FAST * u, 2.2 + UP * u - G / 2 * u * u
	local nose = 0.24 - 0.3 * ease(u / 0.8)
	-- Йети повис: задок провалился, сани бьются носом в край и садятся на него.
	local k = ease((u - GRAB) / (CLING - GRAB))
	local bounce = if u > CLING then math.exp(-(u - CLING) * 5) * sin((u - CLING) * 17) else 0
	-- Каждый палец облегчает сани: они ползут вперёд, нос опускается.
	local slip = 1.2 * n + 0.35 * sin(self.hang * 1.7) * (if g then 0 else 1)
	local fall = if g then ease(g / 0.5) else 0
	local rock = if g then 0.16 * math.exp(-g * 3) * sin(g * 13) else 0.02 * sin(self.hang * 2.3) + 0.012 * sin(self.hang * 5.1)
	d += (FAR - 3.6 + slip * k + 4 * fall - d) * k
	y += (3.3 - 0.35 * n - 2 * fall + 0.8 * bounce - y) * k
	nose += (0.42 - 0.07 * n - 0.21 * fall + 0.16 * bounce + rock - nose) * k
	return d, 0, y, nose
end

-- Лопнула постромка: зверь оглядывается и уходит по-своему. t: секунды.
local function leave(self: Fall, p: any, t: number, dt: number)
	local id = p.rig.id
	local at: CFrame = p.off
	local look = ease(t / 0.25) * (1 - ease((t - 0.75) / 0.3)) -- оглянулся на сани
	local side = if p.lane < 0 then 1 else -1
	local go = max(0, t - 0.7)
	local to = at
	local up = 0
	if string.find(id, "dragon") then -- спиралью вверх
		up = 2 * ease(t / 0.4) + 26 * go + 14 * go * go
		to = at * CF(-10 * sin(go * 1.6), up, -34 * go) * A(0.75 * ease(go / 0.4), 0.5 * sin(go * 1.6), 0.5 * sin(go * 2.2))
	elseif string.find(id, "leviathan") then -- уплывает в облака
		up = 1.5 * ease(t / 0.4) + 16 * go + 12 * go * go
		to = at * CF(13 * sin(go * 1.9), up, -26 * go) * A(0.55 * ease(go / 0.5), -0.7 * sin(go * 1.9 + 0.6), -0.35 * sin(go * 2.4))
	elseif string.find(id, "stag") then -- скачками по воздуху
		local leap = go / 0.62
		up = 8 * go + 6 * go * go + 4.5 * math.abs(sin(leap * pi))
		to = at * CF(9 * go, up, -46 * go) * A(0.3 * cos(leap * pi) * ease(go / 0.2) + 0.15, -0.2, 0)
	else -- молнией вдоль кромки
		local d = 90 * go * go + 20 * go
		to = at * CF(side * d, 0, 3 * sin(go * 6)) * A(0, -side * pi / 2 * ease(go / 0.22), 0)
	end
	to *= A(0, side * 2.3 * look, 0)
	p.rig.anim.up = up
	Animator.step(p.rig, dt, to, if go > 0 then "run" else "idle", if go > 0 then 70 else 0)
end

-- Ставит всё. Возвращает true, когда снежное облако закрыло кадр.
function Fall.step(self: Fall, dt: number): boolean
	self.t += dt
	local t = self.t - self.run
	local u = if t < 0 then t else Kit.clock(FLY, t)
	if t > 2.5 then
		u = 1.45 + (t - 2.5)
	end
	local party, s, K, yeti = self.party, self.s, self.K, self.yeti
	local hanging = t > 2.45

	-- Пальцы.
	self.since += dt
	if hanging and not self.g then
		self.hang += dt
		local bend = self.bend
		if bend then
			bend += dt
			self.bend = bend
			if bend >= BEND then
				self.n += 1
				self.bend, self.idle, self.pressed = nil, 0, false
				if self.n < 3 then
					self.since = 0
				else
					self.g = 0
				end
			end
		else
			self.idle += dt
			if self.pressed or self.idle > (if self.auto then 0.45 else 2.2) then
				self.bend, self.pressed = 0, false
			end
		end
	elseif self.g then
		self.g += dt
	else
		self.pressed = false
	end
	local g, bend, n = self.g, self.bend or 0, self.n

	-- Сани и упряжка.
	local d, x, y, nose = sledAt(self, u)
	s.d, s.x, s.y, s.v = d, x, y, if u < CLING then FAST else 0
	party.nose, party.noseV, party.dip, party.dipV, party.wasV, party.nod = 0, 0, 0, 0, s.v, 0
	party.pitch, party.bank = nose, 0.03 * ease((u - GRAB) / 0.2)
	local pull = ease((u - CLING) / 0.3) * (if g then 1 - ease(g / 0.4) else 1)
	for i, p in party.pets do
		-- Ближних натянутая постромка приподняла: гребут лапами воздух, остальные рвут снег.
		local wave = sin(self.hang * 9 + i * 1.7)
		p.lift = pull * max(0, (if p.row == 1 then 3.4 else 0.7) + 0.6 * wave)
		p.push = pull * (1.1 * wave - 1.5)
		p.mood, p.speed = if pull > 0.3 then "panic" else nil, if pull > 0.3 then 58 else nil
	end
	party:update(dt, d, x, y, s.v, 0, if u < CLING then "panic" else "idle", s, true)
	local at: CFrame = party.frame
	local seat = party:seatFrame()

	-- Постромки: рвётся на середине рывка, первым уходит вожак.
	local torn = n + (if bend > BEND * 0.55 then 1 else 0)
	for i, p in self.pets do
		if p.row > self.rows - torn then
			if not p.off then
				p.off, p.away = p.rig.at, 0
				p.rope.Transparency = 1
				party.lines[p.row].Transparency = 1
				cue(self, "snap" .. p.row, "snap", 1, 1, 0.8)
				spray(self, p.neck, 5, 2, 12)
			end
			p.away += dt
			leave(self, p, p.away, dt)
			if p.away > 2.6 and not self.gone[i] then
				self.gone[i] = true
				p.rig.model.Parent = nil
			end
		end
	end

	-- Йети: галоп, прыжок, повис, упал.
	local rail = at * CF(-2.2, 7.4, 10.5) -- держит левее середины, игрок справа от лапы
	local pose: Kit.Pose
	local stand: CFrame
	local grip = ease((u - GRAB + 0.32) / 0.3)
	if u < LEAP then
		local come = ease((u + self.run) / self.run)
		local sy = d - (self.beast.lead + 4) * (1 - come) - 37 * come
		stand = Path.frame(sy, self.beast.x * (1 - come))
		pose = Story.gallop(sy, 1, stand, K)
		if u > LEAP - 0.2 then
			pose = Kit.blend(pose, Kit.with(pose, Kit.pose(AIR, u)), ease((u - LEAP + 0.2) / 0.2))
			pose.HR = pose.HR:Lerp(CF(7, 6, -6) * A(-0.6, 0, 0), ease((u - LEAP + 0.2) / 0.2))
		end
		self.sprang = { d = sy, v = 0 }
	else
		-- Летит по дуге туда, где висеть; потом качается под поручнем маятником.
		local hung = max(0, u - GRAB)
		local swing = 1.05 * math.exp(-hung * 1.9) * cos(hung * 5.2)
		local hang = CF(rail.Position) * CF(-3 * K, 0, 0) * A(-0.3 - swing, 0, 0) * CF(0, -26 * K, 0) * A(0.3 + swing * 0.6, 0, 0)
		local k = clamp((u - LEAP) / (GRAB - LEAP), 0, 1)
		local from = Path.frame(self.sprang.d)
		stand = CF(from.Position:Lerp(hang.Position, k) + V3(0, 4 * 17 * k * (1 - k), 0)) * from.Rotation:Lerp(hang.Rotation, ease(k))
		pose = Kit.pose(AIR, u, LAG)
		if u > CLING + 0.55 then -- висит живой: тянется второй лапой, дрыгает ногами
			local h = self.hang
			pose.HL = CF(0.8 * sin(h * 2.1), 1.4 * sin(h * 1.7), -0.8 * sin(h * 2.1)) * pose.HL
			pose.FL = CF(0, 0.8 * sin(h * 6), 1.8 * sin(h * 6 + 1)) * pose.FL
			pose.FR = CF(0, 0.8 * sin(h * 6 + pi), 1.8 * sin(h * 6 + 1 + pi)) * pose.FR
			pose.head = pose.head + V3(0.05 * sin(h * 3), 0.08 * sin(h * 1.9), 0)
			pose.jaw = pose.jaw + 0.15 * sin(h * 4)
		end
		-- Правая держит поручень: место и поворот от него.
		local hold = stand:Inverse() * rail
		local down, way = hold:VectorToWorldSpace(V3(0, -1, -0.15)), hold:VectorToWorldSpace(V3(0, -0.1, -1))
		local hook = palm(Vector3.zero, down, way)
		local gripped = CF(hold.Position / K + hook.Position) * hook.Rotation
		pose.HR = (CF(7, 6 + 18 * ease(k * 1.35), -6 - 2 * k) * A(-0.6 + 0.6 * k, 0, 0)):Lerp(gripped, grip)
		pose.eR = V3(1, -0.3, 0.3)
		pose.brow, pose.lid = { 1, 1 }, { 0, 0 }
		local fingers = {}
		for i, name in { "A", "B", "C", "D" } do
			local mine = table.find(FINGER, name)
			local open = 0.95 - 0.67 * grip
			if mine then
				local b = if mine <= n then BEND elseif mine == n + 1 then bend else 0
				local w = b / BEND
				open += (1.05 + 0.1 * sin(self.hang * 6 + i * 2)) * ease((w - POPS[mine]) / 0.26) + 0.25 * sin(clamp((w - POPS[mine]) / 0.38, 0, 1) * pi)
				if mine == 2 and w > 0 and w < 1 then -- второй сперва загибается обратно
					open += 0.35 * sin(w * pi / 0.6) * (if w < 0.6 then 1 else 0) + 0.85 * ease((w - 0.55) / 0.18)
				else
					open += 0.85 * ease((w - 0.35) / 0.25) + 0.14 * sin(w * 40) * (if w > 0 and w < 0.45 then w else 0)
				end
			end
			fingers[i] = open
		end
		fingers[5] = 0.9 - 0.3 * grip
		pose.gR = fingers
		if g then
			local fast = max(0, g - 0.12)
			pose = Kit.blend(pose, Kit.pose(DROP, g, LAG), ease(g / 0.35))
			local shake = ease((g - 0.7) / 0.2)
			pose.HR = CF(1.6 * shake * sin(g * 15), 1.2 * shake * cos(g * 15), 0) * pose.HR
			stand = CF(stand.Position + V3(0, -25 * fast * fast, 9 * fast)) * stand.Rotation * A(0, 0.35 * fast, 0)
		end
	end
	pose.lid = pose.lid or { 0, 0 }
	Kit.yeti(yeti, stand, pose)

	-- Игрок: сидит, вцепился, лезет к пальцам, отгибает каждый по-своему, глядит вниз.
	local who = self.who
	if who then
		local climb = ease((u - CLING - 0.05) / 0.4)
		local shape = mix(SIT, CLUTCH, ease((u - GRAB) / 0.15))
		local root = seat * CF(0, 1.6 + 0.9 * ease(u / 0.3) * (1 - ease((u - GRAB) / 0.2)), 0) * A(0, (pi - 0.7) * ease((u - GRAB - 0.02) / 0.2), 0)
		local holds: any = {}
		if climb > 0 then
			local w = bend / BEND
			local work = { 0, 0, 0 }
			work[1] = ease(w / 0.2) * (1 - ease((w - 0.22) / 0.1)) * 0.6 + ease((w - 0.34) / 0.14) * (1 - ease((w - 0.75) / 0.25)) -- два рывка на себя
			work[2] = ease(w / 0.5) * (1 - ease((w - 0.78) / 0.22)) -- виснет всем телом
			work[3] = ease((w - 0.16) / 0.2) * (1 - ease((w - 0.75) / 0.25)) -- лёг на спину и пнул двумя ногами
			local function tip(which: number): Vector3
				return Kit.on(yeti, "Fingers" .. FINGER[which] .. "R2", V3(0, 0.2, -0.2)).Position
			end
			-- Перед кончиками пальцев, лицом к лапе. Лапа шире саней, поэтому место считается от пальца.
			local function stood(which: number): CFrame
				return at * CF(at:PointToObjectSpace(tip(which)).X + (if which == 3 then 1.9 else 1.7), 6.9, 5.3) * A(0, 2.15, 0) * A(-0.1, 0, 0)
			end
			local function at_(which: number, k: number): (any, CFrame)
				local heave = if which == 3 then CF(0, -0.9 + 0.3 * k, 0.6 - 0.5 * k) * A(0.75, 0, 0) else CF(0, 0.2 * k, 0.9 * k) * A(0.35 * k, 0, 0.1 * sin(self.hang * 2.6))
				return mix(if which == 3 then COIL else PULL, if which == 3 then KICK else HEAVE, k), stood(which) * heave
			end
			local which = min(n + 1, 3)
			local now, place = at_(which, if g then 0 else work[which])
			-- От пальца к пальцу перебирается, а не перескакивает.
			local go = ease(self.since / (if which == 3 then 0.75 else 0.5))
			if which > 1 and go < 1 then
				local old, from = at_(which - 1, 0)
				now, place = mix(old, now, go), from:Lerp(place, go) + V3(0, 0.5 * sin(pi * go), 0)
			end
			shape, root = mix(shape, now, climb), root:Lerp(place, climb)
			local left = -stood(which).RightVector
			local hands, feet = climb, 0
			-- Палец вырвался: кисти разлетаются в стороны, к следующему тянутся заново.
			local rel = if which < 3 then ease((w - POPS[which]) / 0.24) else 1
			if which < 3 and w < POPS[which] then
				self.grab = tip(which)
			end
			local grab = self.grab or tip(which)
			if which == 2 then
				rel = math.max(rel, 1 - go)
			elseif which == 3 then
				hands, feet = 1 - ease((self.since - 0.3) / 0.5), if g then 0 else go * (0.3 + 0.7 * work[3]) * (1 - ease((w - POPS[3]) / 0.3))
			end
			if hands > 0 then
				local bow = if which == 3 then ease(self.since / 0.4) else 0 -- локти опускаются
				holds.LH = { (grab + left * 0.25):Lerp(place * V3(-2.1, 1.1, -1.3), rel), nil, V3(-1, -0.35, 0.3):Lerp(V3(-0.3, -1, 0.2), bow), hands }
				holds.RH = { (grab - left * 0.35):Lerp(place * V3(2.1, 1.3, -1.2), rel), nil, V3(1, -0.35, 0.3):Lerp(V3(0.3, -1, 0.2), bow), hands }
			end
			if feet > 0 then
				holds.LF, holds.RF = { tip(3) + left * 0.35, nil, nil, feet }, { tip(3) - left * 0.35, nil, nil, feet }
			end
		end
		if g then -- высунулся и смотрит вниз
			local k = ease((g - 0.1) / 0.55)
			shape = mix(shape, PEEK, k)
			root = root:Lerp(at * CF(-0.6, 6.9, 6.2) * A(0, pi - 0.2, 0) * A(-0.45, 0, 0), k)
			for _, hold in holds do
				hold[4] = (hold[4] or 1) * (1 - ease(g / 0.3))
			end
		end
		root = Kit.hero(who, shape, root, holds)
		if self.dress then
			local wind = if u < GRAB then V3(0, 0.3, 1) else V3(0.5, 0.25 + 0.2 * sin(self.t * 5), 0.8)
			Kit.wear(self.dress, who, (root * V3(0, 1.4, 0)) + wind.Unit * (4.2 - 1.4 * ease((u - GRAB) / 0.3)), V3(0, 0.6, 0), nil, 0.35)
		end
	end

	-- Крошка, снег, звуки.
	for _, b in self.bits do
		b.t += dt
		b.rig:place(if b.t < 1.6 then CF(b.at + b.v * b.t - V3(0, 45 * b.t * b.t, 0)) * CFrame.fromAxisAngle(b.spin, b.t * 7) else CF(0, -300, 0))
	end
	if u > 0 then
		cue(self, "up", "jump", 0.8, 0.8)
	end
	if u > LEAP then
		cue(self, "leap", "bo_fly", 0.7, 1)
	end
	if u > GRAB then
		cue(self, "grab", "crash", 0.7, 1, 2.4)
	end
	if u > CLING and not self.heard.edge then
		cue(self, "edge", "bo_hit", 0.7, 1, 1.8)
		spray(self, (at * CF(0, -1, -2)).Position, 22, 9, 20)
	end
	if hanging and not g then
		if self.hang % 1.1 < dt then
			spray(self, (at * CF(0, -1.5, 1)).Position, 3, 7, 4)
			Sound.play("creak", 0.8 + 0.1 * n, 0.4)
		end
		if bend > BEND * 0.35 then
			cue(self, "bend" .. n, "peep", 0.8 + 0.12 * n, 0.8)
		end
	end
	if g then
		cue(self, "drop", "roar", 0.95, 1)
		if g > 1.45 and not self.heard.puff then
			cue(self, "puff", "bo_hit", 0.5, 1, 2)
			Sound.play("roar", 0.6, 0.5)
			self.puff = stand.Position * V3(1, 0, 1) + V3(0, -96, 0)
			for i = 1, 3 do
				Fx.burst(CF(self.puff + V3((i - 2) * 16, 0, 0)), 26, { color = Color3.new(1, 1, 1), size = 22, life = 2.2, speed = 95, spread = 32, smoke = true, drag = 0.6 })
			end
		end
	end

	-- Камера.
	local look = Fall.look(self, u, d, at, g, n, bend)
	local a = self.view
	local k = 1 - math.exp(-dt * (if u < 0 then 4 elseif u < CLING then 7 else 4.5))
	self.view = blend(a, look, k)
	local w = self.view
	Kit.camera(w.p, w.l, w.f, self.t, 1, w.r)
	-- Облако снизу накрывает объектив.
	if g and g > 1.75 and not self.heard.white then
		self.heard.white = true
		Fx.burst(CF(w.p + V3(0, -16, 0) + (w.l - w.p).Unit * 10), 60, { color = Color3.new(1, 1, 1), size = 20, life = 1.2, speed = 34, spread = 40, smoke = true })
	end
	Fall.white = if g then ease((g - 1.95) / 0.35) else 0
	if g and g > 2.35 then
		self.done = true
	end
	return self.done
end

-- Куда смотреть: разбег сбоку, полёт из пропасти, пальцы, звери, падение.
function Fall.look(self: Fall, u: number, d: number, at: CFrame, g: number?, n: number, bend: number): View
	local function road(p: Vector3, l: Vector3, f: number, r: number?): View -- p, l: x вбок, y вверх, z вперёд от начала пропасти
		return { p = Path.frame(EDGE + p.Z, p.X, p.Y).Position, l = Path.frame(EDGE + l.Z, l.X, l.Y).Position, f = f, r = r or 0 }
	end
	local flat_ = CF(at.Position) * CFrame.fromEulerAnglesYXZ(0, select(2, at:ToEulerAnglesYXZ()), 0)
	local function sled(p: Vector3, l: Vector3, f: number, r: number?): View
		return { p = flat_ * p, l = flat_ * l, f = f, r = r or 0 }
	end
	if u < 0 then
		-- Из-за саней обходит слева, поверх обочины: йети в это время справа.
		local out = sled(V3(-31, 15 + 30 * (1 - ease((u + self.run - 0.15) / 0.6)), 8 - 16 * ease((u + self.run) / 0.7)), V3(0, 5, 2), 66)
		return blend(out, road(V3(-38, 8, 6), V3(0, 9, d - EDGE), 66), ease((u + self.run * 0.5) / (self.run * 0.5)))
	elseif g then
		return blend(sled(V3(-9, 16, 3), V3(5, -10, 20), 66), sled(V3(-9, 15, 5), V3(5, -40, 30), 64), ease((g - 0.2) / 1))
	elseif u < CLING then
		return road(V3(-38 + 6 * ease(u), 6, 8 + 40 * ease(u / 0.9)), V3(0, 11 - 8 * ease((u - 0.5) / 0.5), clamp(d - EDGE - 8, 0, LONG)), 66, 0.05)
	elseif self.t - self.run < 2.7 then
		return sled(V3(-27, 7, 1), V3(0, -0.5, 9), 64, 0.07)
	end
	-- Слева у самых пальцев: лицо, руки, за ними пропасть. Палец поддался: взгляд уходит вперёд, на зверя, который сорвался с постромки.
	local near = sled(V3(-10 - 0.6 * n, 14, 2 + 0.8 * n), V3(0.6 - 1.1 * n, 7.7, 6.4), 46)
	local far = sled(V3(-11, 17, 11), V3(3, 5 + 1.6 * n, -6), 64)
	return blend(near, far, if bend > 0 then ease((bend / BEND - 0.8) / 0.2) elseif n > 0 then 1 - ease((self.since - 0.75) / 0.4) else 0)
end

function Fall.press(self: Fall)
	self.pressed = true
end
-- ждёт нажатия: Main показывает кнопку
function Fall.asks(self: Fall): boolean
	return self.t - self.run > 2.45 and not self.g and not self.bend
end
function Fall.destroy(self: Fall)
	self.yeti:destroy()
	for _, b in self.bits do
		b.rig:destroy()
	end
	self.folder:Destroy()
end

return Fall
