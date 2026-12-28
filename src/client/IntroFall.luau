--!strict
-- Конец первой погони. Трамплин, сани не долетают, йети виснет у них на задке. Игрок поднимает три пальца, по три нажатия на каждый, четвёртый соскальзывает сам, йети падает.
-- u: секунды истории от края трамплина, их гонят часы FLY. Дальше пальцы (pry), последний (slip) и падение (g), slip и g в секундах.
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
local FLOOR = 4.8 -- верх поклажи в санях
local FAST, UP, G = 68, 56, 105 -- ход на трамплине, толчок вверх и тяжесть, как в Sim

local GRAB, CLING = 0.86, 1.14 -- схватил; сани легли на край
-- Экран и история: { секунда, u, скорость }.
local FLY = { { 0, 0, 1 }, { 0.3, 0.26, 0.55 }, { 1.05, 0.6, 0.42 }, { 1.55, GRAB, 0.75 }, { 2, CLING, 0.45 }, { 2.5, 1.45, 1 } }
local SLIP, OFF = 1.3, 0.85 -- последний палец дрожит, соскальзывает на OFF, и йети ещё миг висит в воздухе
-- Пальцы: от мизинца (он ближе к камере). LIFT: на сколько палец поднят после каждого нажатия, 1 раскрыт. Не жмут, он опускается на SAG.
local FINGERS = { "A", "B", "C" }
local HELD, LIFT, SAG, FREE = 0.26, { 0.5, 0.82, 1.3 }, 0.1, 1.95
local OFFHAND = 1.12 -- с этого места палец вырывается из рук и отскакивает
local NEXT = 0.42 -- за столько игрок переходит к следующему

---------------------------------------------------------------------------
-- Йети
---------------------------------------------------------------------------
local FIST, OPEN = { 0.12, 0.08, 0.08, 0.12, 0.25 }, { 1, 1.05, 1, 0.95, 1 }
local LEAP = 0.24 -- оттолкнулся
-- Поза без хватающей руки: она держит поручень сама.
local AIR: { Kit.Key } = {
	{ LEAP - 0.12, { p = V3(0, -3.6, 0), r = V3(-0.1, 0, 0), chest = V3(-0.1, 0, 0), neck = V3(0.2, 0, 0), head = V3(0.3, 0, 0), jaw = 0.4, HL = CF(-6.4, 2, -8), FL = CF(-4, 1.3, 1), FR = CF(4, 1.3, 2.4), gL = FIST, eL = V3(-1, 0.3, 0.6), beard = V3(0.4, 0, 0), cape = V3(0.4, 0, 0.1) } },
	{ LEAP + 0.14, { p = V3(0, 0, 0), r = V3(-0.35, 0, 0), chest = V3(0.12, 0, 0), neck = V3(0.3, 0, 0), head = V3(0.3, 0, 0), jaw = 0.9, HL = palm(V3(-8, 14, -9), V3(0.2, -0.8, -0.6), V3(0, 0.6, -1)), FL = CF(-4.4, -1, 6) * A(-1.2, 0, 0), FR = CF(4, 0.4, 5) * A(-1, 0, 0), gL = OPEN, eL = V3(-1, 0, 0.6), beard = V3(0.1, 0, 0), cape = V3(-0.2, 0, 0.1) } },
	{ GRAB, { p = V3(0, 0, 0), r = V3(0.1, 0.05, 0.05), chest = V3(0.1, 0, 0.05), neck = V3(0.25, 0, 0), head = V3(0.2, 0, 0.05), jaw = 1, HL = palm(V3(-9, 20, -8), V3(0.2, -0.6, -0.8), V3(-0.1, 0.8, -1)), FL = CF(-4.6, 0.5, 8) * A(-1.1, 0, 0), FR = CF(3.8, -0.6, 7) * A(-0.9, 0, 0), gL = OPEN, eL = V3(-1, 0, 0.6), beard = V3(-0.2, 0, 0), cape = V3(-0.5, 0, 0.2) } },
	{ CLING + 0.12, { p = V3(0, 0, 0), r = V3(0.62, 0.1, 0.14), chest = V3(0.18, 0, 0.12), neck = V3(0.1, 0, 0), head = V3(0.05, 0, 0.1), jaw = 0.5, HL = palm(V3(-10, 15, -5), V3(0.2, -0.3, -1), V3(-0.5, 1, -0.2)), FL = CF(-4.6, 0.5, -3) * A(0.4, 0, 0), FR = CF(3.6, -1.6, -5) * A(0.5, 0, 0), gL = OPEN, eL = V3(-1, -0.2, 0.6), beard = V3(-0.6, 0, 0), cape = V3(0.4, 0, 0.2) } },
	{ CLING + 0.55, { p = V3(0, 0, 0), r = V3(0.46, 0.12, 0.1), chest = V3(0.12, 0, 0.12), neck = V3(0.24, 0, 0), head = V3(0.2, -0.08, 0.1), jaw = 0.8, HL = palm(V3(-9, 17, -8), V3(0.2, -0.3, -1), V3(-0.3, 1, -0.2)), FL = CF(-4.6, 0.5, 7) * A(-0.9, 0, 0), FR = CF(3.6, -1.6, 3) * A(-0.5, 0, 0), gL = { 0.9, 1, 1, 0.9, 1 }, eL = V3(-1, -0.3, 0.3), beard = V3(-0.3, 0, 0.1), cape = V3(-0.3, 0, 0.2) } },
}
-- Повис в воздухе, глянул на лапу, замолотил руками и ушёл вниз спиной, лапами вверх.
local DROP: { Kit.Key } = {
	{ 0, { r = V3(0.46, 0.12, 0.1), chest = V3(0.12, 0, 0.12), neck = V3(0.24, 0, 0), head = V3(0.2, -0.08, 0.1), jaw = 0.12, brow = { -1, -1 }, HR = palm(V3(3, 25, -7.5), V3(0, -1, -0.15), V3(0, -0.1, -1)), HL = palm(V3(-9, 17, -8), V3(0.2, -0.3, -1), V3(-0.3, 1, -0.2)), gR = OPEN, gL = OPEN, eR = V3(1, -0.3, 0.3), eL = V3(-1, -0.3, 0.3), FL = CF(-4.6, 0.5, 7) * A(-0.9, 0, 0), FR = CF(3.6, -1.6, 3) * A(-0.5, 0, 0), beard = V3(-0.1, 0, 0), cape = V3(0, 0, 0.1) } },
	{ 0.3, { r = V3(0.5, 0.05, 0), chest = V3(0.05, 0, 0), neck = V3(0.3, 0, 0), head = V3(0.32, 0, 0), jaw = 0.2, brow = { -1, -1 }, HR = palm(V3(7, 21, -9), V3(-0.3, 0, -1), V3(0.3, 1, 0)), HL = palm(V3(-8, 20, -9), V3(0.3, 0, -1), V3(-0.3, 1, 0)), gR = OPEN, gL = OPEN, eR = V3(1, -0.3, 0.3), eL = V3(-1, -0.3, 0.3), FL = CF(-5, 1, 1) * A(0.2, 0, 0), FR = CF(4.8, 0.4, -2) * A(0.5, 0, 0), beard = V3(0, 0, 0), cape = V3(0.2, 0, 0.2) } },
	{ 0.75, { r = V3(0.85, 0, 0.06), chest = V3(0.1, 0, 0), neck = V3(0.35, 0, 0), head = V3(0.4, 0, 0), jaw = 1, brow = { 1, 1 }, HR = palm(V3(10, 19, -9), V3(-0.3, 0, -1), V3(0.6, 1, 0)), HL = palm(V3(-10, 19, -9), V3(0.3, 0, -1), V3(-0.6, 1, 0)), gR = OPEN, gL = OPEN, eR = V3(1, -0.3, 0.3), eL = V3(-1, -0.3, 0.3), FL = CF(-6, 3, -6) * A(1, 0, 0), FR = CF(5.6, 2, -7) * A(1.1, 0, 0), beard = V3(0.7, 0, 0), cape = V3(0.9, 0, 0.5) } },
	{ 2.4, { r = V3(1.35, 0, -0.12), chest = V3(0.12, 0, 0), neck = V3(0.4, 0, 0), head = V3(0.4, 0, 0), jaw = 1.05, brow = { 1, 1 }, HR = palm(V3(11, 18, -10), V3(-0.3, 0, -1), V3(0.6, 1, 0)), HL = palm(V3(-11, 18, -10), V3(0.3, 0, -1), V3(-0.6, 1, 0)), gR = OPEN, gL = OPEN, eR = V3(1, -0.3, 0.3), eL = V3(-1, -0.3, 0.3), FL = CF(-6.4, 3, -8) * A(1.2, 0, 0), FR = CF(6, 2, -8.4) * A(1.2, 0, 0), beard = V3(0.9, 0, 0), cape = V3(1, 0, 0.6) } },
}
local LAG = { chest = 0.02, neck = 0.04, head = 0.06, beard = 0.1, cape = 0.12, gL = 0.05 }

---------------------------------------------------------------------------
-- Игрок
---------------------------------------------------------------------------
local SIT = flat({ hip = { 1.5, 1.3 }, knee = { 1.35, 1.15 }, arm = { 1.2, 1.1 }, folds = { 0.4, 0.3 }, wide = { 0.3, 0.3 }, lean = 0.25, neck = 0.1 })
local AFLOAT = flat({ hip = { 1.9, 1.5 }, knee = { 0.7, 1 }, arm = { 0.9, 0.9 }, folds = { 0.15, 0.15 }, wide = { 0.95, 0.95 }, lean = -0.05, neck = -0.1 })
local CLUTCH = flat({ hip = { 1.4, 0.9 }, knee = { 1.4, 1.2 }, arm = { 1.4, 2.2 }, folds = { 0.3, 0.4 }, wide = { 0.5, 0.6 }, lean = -0.2, neck = 0 })
-- Поднимает палец: присел и взял снизу, выпрямился, выжал над головой. Палец вырвался: руки вверх, шаг назад.
local LOW = flat({ hip = { 1.7, 1.5 }, knee = { 2, 1.8 }, arm = { 1, 1 }, folds = { 0.15, 0.15 }, wide = { 0.15, 0.15 }, lean = 0.62, neck = 0.35 })
local MID = flat({ hip = { 0.6, 0.4 }, knee = { 0.8, 0.6 }, arm = { 1.5, 1.5 }, folds = { 1.1, 1.1 }, wide = { 0.2, 0.2 }, lean = 0.12, neck = 0.2 })
local HIGH = flat({ hip = { 0.1, 0.25 }, knee = { 0.1, 0.3 }, arm = { 2.75, 2.75 }, folds = { 0.15, 0.15 }, wide = { 0.15, 0.15 }, lean = -0.14, neck = 0.45 })
local FLING = flat({ hip = { 0.5, 0.1 }, knee = { 0.6, 0.4 }, arm = { 2.4, 2.6 }, folds = { 0.3, 0.2 }, wide = { 0.8, 0.8 }, lean = -0.4, neck = 0.1 })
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
		slip = nil :: number?, idle = 0, hang = 0, g = nil :: number?, pressed = false, auto = false, bits = {}, done = false, heard = {},
		view = { p = cam.CFrame.Position, l = (cam.CFrame * CF(0, 0, -40)).Position, f = cam.FieldOfView, r = 0 },
	}
	-- f, v: насколько поднят каждый палец и как быстро идёт. at: какой сейчас, n: сколько раз нажали, since: когда нажали, pop: когда вырвался прошлый.
	self.pry = { f = { HELD, HELD, HELD }, v = { 0, 0, 0 }, at = 1, n = 0, since = 9, pop = -0.2, wants = 0, off = 0 }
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
	local n, g = 2 * self.pry.off / 4 + 0.5 * ease(((self.slip or 0) - OFF) / 0.2), self.g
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
	local slip = 1.8 * n + 0.35 * sin(self.hang * 1.7) * (if g then 0 else 1)
	local fall = if g then ease(g / 0.5) else 0
	local rock = if g then 0.16 * math.exp(-g * 3) * sin(g * 13) else 0.02 * sin(self.hang * 2.3) + 0.012 * sin(self.hang * 5.1)
	d += (FAR - 3.6 + slip * k + 4 * fall - d) * k
	y += (3.3 - 0.5 * n - 2 * fall + 0.8 * bounce - y) * k
	nose += (0.42 - 0.1 * n - 0.21 * fall + 0.16 * bounce + rock - nose) * k
	return d, 0, y, nose
end

-- Пальцы. Нажатие толкает палец вверх, без нажатий он медленно давит обратно. Три толчка, и он вырывается.
local function pry(self: Fall, dt: number)
	local p = self.pry
	local left = dt
	p.since += dt
	p.pop += dt
	if self.pressed then
		self.pressed, self.idle, p.wants = false, 0, min(p.wants + 1, 2)
	end
	self.idle += dt
	if p.at <= #FINGERS and p.wants < 1 and p.since > (if self.auto then 0.36 else 0.45) and self.idle > (if self.auto then 0 else 2.6) then
		p.wants = 1 -- не нажимает: справится сам
	end
	if p.wants > 0 and p.at <= #FINGERS and p.pop > NEXT and p.since > 0.13 and p.n < #LIFT then
		p.wants -= 1
		p.n += 1
		p.since = 0
		Sound.play("peep", 0.62 + 0.1 * p.n + 0.05 * p.at, 0.6)
		Sound.play("creak", 0.9 + 0.12 * p.n, 0.6)
		Fx.shake(0.25 + 0.15 * p.n)
	end
	while left > 0 do
		local h = min(left, 1 / 120)
		left -= h
		for i = 1, #FINGERS do
			local goal, w, z = HELD, 24, 1
			if i < p.at then
				goal, w, z = FREE + 0.07 * sin(self.hang * 5 + i * 2), 26, 0.22
			elseif i == p.at and p.n > 0 then
				goal, w, z = LIFT[p.n] - SAG * (1 - math.exp(-p.since * 1.4)), 21, 0.8
			end
			p.v[i] += (w * w * (goal - p.f[i]) - 2 * z * w * p.v[i]) * h
			p.f[i] += p.v[i] * h
		end
		if p.at <= #FINGERS and p.f[p.at] > OFFHAND then
			p.v[p.at] += 9 -- отскочил
			p.at, p.n, p.pop, p.since = p.at + 1, 0, 0, 9
			Sound.play("boing", 0.7 + 0.14 * p.at, 0.8)
			Fx.shake(0.9)
			self.crumbs = true
		end
	end
	p.off += (p.at - 1 - p.off) * (1 - math.exp(-dt * 12))
	if p.at > #FINGERS and p.pop > 0.35 then
		self.slip = 0
	end
end

-- Ставит всё. Возвращает true, когда снежное облако закрыло кадр.
function Fall.step(self: Fall, dt: number): boolean
	Kit.dt = dt
	self.t += dt
	local t = self.t - self.run
	local u = if t < 0 then t else Kit.clock(FLY, t)
	if t > 2.5 then
		u = 1.45 + (t - 2.5)
	end
	local party, s, K, yeti = self.party, self.s, self.K, self.yeti
	local hanging = t > 2.45

	-- Пальцы.
	if self.g then
		self.g += dt
	elseif self.slip then
		self.slip += dt
		if self.slip > SLIP then
			self.g = 0
		end
	elseif hanging then
		pry(self, dt)
	else
		self.pressed = false
	end
	if hanging and not self.g then
		self.hang += dt
	end
	local g, slip, P = self.g, self.slip or 0, self.pry
	local yelp = if hanging and P.at > 1 then math.exp(-P.pop * 4) * ease(P.pop / 0.06) else 0 -- больно: палец только что вырвался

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

	-- Йети: галоп, прыжок, повис, упал.
	local rail = at * CF(1.5, 8.8, 8.9) -- пальцы лежат на спинке с мизинца, крайний свисает справа за борт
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
		-- Подтянулся: морда у самого края. С каждым пальцем съезжает.
		local up = 9 * ease((u - CLING - 0.1) / 0.7) - 0.6 * P.off - 0.8 * ease((slip - OFF) / 0.2)
		local hang = CF(rail.Position) * CF((-3 - 0.2 * up) * K, 0, 0) * A(-0.3 - swing, 0, 0) * CF(0, (up - 26) * K, 0) * A(0.3 + swing * 0.6, 0, 0)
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
			pose.jaw += 0.5 * yelp
			pose.head += V3(0.16 * yelp, 0.14 * yelp * sin(P.pop * 30), 0.1 * yelp * sin(P.pop * 30 + 1))
			local sees = ease((slip - 0.15) / 0.2) -- глянул на свою лапу
			pose.neck, pose.head, pose.jaw = pose.neck:Lerp(V3(0.1, -0.22, 0), sees), pose.head:Lerp(V3(0.12 + 0.02 * sin(slip * 50), -0.3, -0.16 - 0.14 * ease((slip - 0.55) / 0.3)), sees), pose.jaw + (0.14 + 0.06 * sin(slip * 46) - pose.jaw) * sees
		end
		-- Правая держит поручень: место и поворот от него.
		local hold = stand:Inverse() * rail
		local down, way = hold:VectorToWorldSpace(V3(0, -1, -0.15)), hold:VectorToWorldSpace(V3(0, -0.1, -1))
		local hook = palm(Vector3.zero, down, way)
		local gripped = CF(hold.Position / K + hook.Position) * hook.Rotation
		pose.HR = (CF(7, 6 + 18 * ease(k * 1.35), -6 - 2 * k) * A(-0.6 + 0.6 * k, 0, 0)):Lerp(gripped, grip)
		pose.eR = V3(1, -0.3, 0.3):Lerp(V3(0.1, -1, 0.5), ease((u - CLING) / 0.5)) -- подтянулся: локоть под санями, игрока не задевает
		local bye = ease((slip - OFF - 0.08) / 0.1) -- держаться уже нечем: моргнул и пошевелил пальцами
		local brow = 1 - 2 * max(ease((slip - 0.15) / 0.2), min(1, 1.6 * yelp))
		local blink = 1 - clamp(math.abs(slip - OFF - 0.2) / 0.08, 0, 1)
		pose.brow, pose.lid = { brow, brow }, { blink, blink }
		pose.head += V3(-0.06, 0.24, 0.1) * bye * (if g then 0 else 1)
		local fingers = {}
		for i = 1, 4 do -- три поднимает игрок, последний дрожит и соскальзывает
			local open = 0.95 - 0.69 * grip
			if i < 4 then
				open += P.f[i] - HELD + 0.012 * sin(self.t * 40) * (if P.at == i and P.n > 0 then 1 else 0)
			else
				open += 0.35 * ease((slip - 0.3) / 0.5) + 0.05 * sin(slip * 44) * ease(slip / 0.1) * (if slip < OFF then 1 else 0) + 1.2 * ease((slip - OFF + 0.06) / 0.14)
			end
			fingers[i] = open - bye * 0.3 * (0.5 + 0.5 * sin(slip * 26 + i * 1.1))
		end
		fingers[5] = 0.9 - 0.3 * grip
		pose.gR = fingers
		if g then
			local fast = max(0, g - 0.3)
			pose = Kit.blend(pose, Kit.pose(DROP, g, LAG), ease(g / 0.28))
			-- Мельница: руки кругами, ноги врозь, всё сильнее, пока летит.
			local mill = ease((g - 0.15) / 0.3)
			for name, side in { HR = 1, HL = -1 } :: { [string]: number } do
				local turn = g * 15 + (if side > 0 then 0 else pi * 0.8)
				pose[name] = CF(V3(side * 1.5 * sin(turn), 5 * cos(turn), 4.5 * sin(turn)) * mill) * pose[name]
			end
			pose.FL = CF(0, 1.6 * mill * sin(g * 13), 2.4 * mill * cos(g * 13)) * pose.FL
			pose.FR = CF(0, 1.6 * mill * sin(g * 13 + pi), 2.4 * mill * cos(g * 13 + pi)) * pose.FR
			stand = CF(stand.Position + V3(0, 0.9 * sin(pi * clamp(g / 0.3, 0, 1)) - 38 * fast * fast, 16 * fast)) * stand.Rotation * A(0, 0.25 * fast, 0)
		end
	end
	pose.lid = pose.lid or { 0, 0 }
	Kit.yeti(yeti, stand, pose)

	-- Игрок: сидит, вцепился, лезет к пальцу, упирается ногой и отгибает его, садится и видит, как соскальзывает второй, глядит вниз.
	local who = self.who
	if who then
		local climb = ease((u - CLING - 0.05) / 0.4)
		-- В полёте отрывает от сиденья, держится за борта. Рывок лапы бросает вперёд, удар о край вминает в сиденье.
		local air = ease(u / 0.25) * (1 - ease((u - GRAB) / 0.14))
		local flung = sin(pi * clamp((u - GRAB) / 0.24, 0, 1))
		local slam = if u > CLING then math.exp(-(u - CLING) * 7) * ease((u - CLING) / 0.05) else 0
		local shape = table.clone(mix(mix(SIT, AFLOAT, air), CLUTCH, ease((u - GRAB) / 0.15)))
		shape[11] += 0.45 * flung + 0.5 * slam
		shape[12] += 0.4 * slam
		local root: CFrame = seat * CF(0, 1.6 + 1.7 * air + 0.5 * flung - 0.25 * slam, 0.4 * air - 0.5 * flung) * A(-0.32 * air + 0.05 * air * sin(u * 17), (pi - 0.7) * ease((u - GRAB - 0.02) / 0.22), 0.1 * air * sin(u * 11))
		local holds: any = {}
		if air > 0 then
			holds.LH, holds.RH = { seat * V3(-2.1, 1.5, -0.4), nil, nil, air }, { seat * V3(2.1, 1.5, -0.4), nil, nil, air }
		end
		if climb > 0 then
			local now = min(P.at, #FINGERS)
			local lift = clamp((P.f[now] - HELD) / (OFFHAND - HELD), 0, 1)
			if P.at > #FINGERS then
				lift = 1
			end
			self.lift = lift + ((self.lift or lift) - lift) * math.exp(-dt * 16) -- тело догоняет палец, а не скачет за ним
			lift = self.lift
			local push = math.exp(-P.since * 7) * (if P.n > 0 then 1 else 0) -- толчок всем телом
			local tip: CFrame = Kit.on(yeti, `Fingers{FINGERS[now]}R2`, V3(0, -1.25, -0.1))
			local spot = at:PointToObjectSpace(tip.Position)
			local flung = if P.at > 1 then ease(P.pop / 0.08) * (1 - ease((P.pop - 0.16) / 0.24)) else 0
			-- Стоит у кончика пальца и поднимается вместе с ним.
			local goal = V3(spot.X, FLOOR + who.stand - 1.35 * (1 - ease(lift / 0.75)) + 0.12 * ease((lift - 0.8) / 0.2), spot.Z - 1.75 + 0.75 * lift)
			goal = V3(clamp(goal.X, -1.7, 1.7), goal.Y, max(goal.Z, 1.2))
			local was: Vector3 = self.stood or goal
			was = was:Lerp(goal, 1 - math.exp(-dt * 13))
			self.stood = was
			local lean = CF(was + V3(0, 0.3 * flung - 0.16 * push, -0.7 * flung)) * A(0, pi - 0.5, 0) * A(0, 0, 0.05 * push)
			local work = mix(mix(LOW, MID, ease(lift / 0.55)), HIGH, ease((lift - 0.45) / 0.5))
			local shaped = table.clone(mix(work, FLING, flung))
			shaped[11] += 0.16 * push + 0.02 * sin(self.t * 34) * (if P.n > 0 then 1 else 0)
			shaped[12] -= 0.25 * push
			shaped[13] += 0.35 -- глядит на палец и на морду за ним
			-- Последний держится сам: игрок сел и смотрит.
			local sat = if self.slip then ease(slip / 0.3) else 0
			local place = lean:Lerp(CF(-0.5, FLOOR + 1.6, 1.8) * A(0, pi - 0.35, 0) * A(0.2, 0, 0), sat)
			shaped = table.clone(mix(shaped, CLUTCH, sat))
			shaped[13] += 0.3 * sat
			shape = mix(shape, shaped, climb)
			root = root:Lerp(at * place, climb)
			-- Ладони снизу и с боков кончика, пока палец не вырвался.
			local hands = climb * (1 - sat) * (if P.at > #FINGERS then 0 elseif P.at > 1 then ease((P.pop - 0.2) / 0.2) else 1)
			self.hands = hands + ((self.hands or hands) - hands) * math.exp(-dt * 24)
			hands = self.hands
			if hands > 0.01 then
				local a, b = tip * V3(-0.95, -0.35, -0.25), tip * V3(0.95, -0.35, -0.25)
				local shoulder = (root :: any) * V3(-1, 0, 0)
				if (shoulder - a).Magnitude > (shoulder - b).Magnitude then
					a, b = b, a
				end
				holds.LH, holds.RH = { a, nil, V3(-1, -0.9, 0.1), hands }, { b, nil, V3(1, -0.9, 0.1), hands } -- локти вниз и в стороны
			end
			-- Стопы стоят на поклаже; ушло тело, переступает та, что отстала.
			local feet: any = self.feet or {}
			self.feet = feet
			for i, name in { "LF", "RF" } do
				local side = if i == 1 then -1 else 1
				local want = V3(was.X - side * 0.62, FLOOR, was.Z + side * 0.4)
				local f: any = feet[name] or { at = want, from = want, k = 1 }
				feet[name] = f
				local other: any = feet[if i == 1 then "RF" else "LF"]
				if f.k >= 1 and (want - f.at).Magnitude > 0.45 and (not other or other.k >= 0.6) then
					f.from, f.k = f.at, 0
				end
				if f.k < 1 then
					f.k = min(1, f.k + dt / 0.16)
					f.at = f.from:Lerp(want, ease(f.k)) + V3(0, 0.55 * sin(pi * f.k), 0)
				end
				holds[name] = { at * f.at, at.UpVector, V3(side * 0.5, 0.1, -1), climb * (1 - sat) }
			end
		end
		if g then -- высунулся и смотрит вниз
			local k = ease((g - 0.1) / 0.55)
			shape = mix(shape, PEEK, k)
			root = root:Lerp(at * CF(-0.6, 7.1, 6.4) * A(0, pi - 0.2, 0) * A(-0.45, 0, 0), k)
			local rest = ease((g - 0.3) / 0.35) -- оперся о спинку
			for _, hold in holds do
				hold[4] = (hold[4] or 1) * (1 - ease(g / 0.3))
			end
			if rest > 0 then
				holds.LH, holds.RH = { at * V3(0.7, 8.9, 8.6), nil, nil, rest }, { at * V3(-1.7, 8.9, 8.6), nil, nil, rest }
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
			Sound.play("creak", 0.8 + 0.1 * P.off, 0.4)
		end
		if slip > OFF then
			cue(self, "off2", "boing", 1.15, 0.7)
		end
		if slip > 0.2 then
			cue(self, "sees", "sniff", 0.6, 0.8)
		end
		if self.crumbs then
			self.crumbs = false
			spray(self, (at * CF(0, 8.5, 7)).Position, 5, 5, 12)
		end
	end
	if g then
		cue(self, "drop", "yeti_king.roar", 0.95, 1)
		if g > 1.45 and not self.heard.puff then
			cue(self, "puff", "bo_hit", 0.5, 1, 2)
			Sound.play("yeti_king.roar", 0.6, 0.5)
			self.puff = stand.Position * V3(1, 0, 1) + V3(0, -96, 0)
			for i = 1, 3 do
				Fx.burst(CF(self.puff + V3((i - 2) * 16, 0, 0)), 26, { color = Color3.new(1, 1, 1), size = 22, life = 2.2, speed = 95, spread = 32, smoke = true, drag = 0.6 })
			end
		end
	end

	-- Камера.
	local look = Fall.look(self, u, d, at, g)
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
function Fall.look(self: Fall, u: number, d: number, at: CFrame, g: number?): View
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
		return blend(sled(V3(-1.5, 12.6, -6), V3(-1.6, 6.6, 12), 60), { p = flat_ * V3(-6, 16, 2.5), l = self.yeti:node("Chest").Position + V3(0, 4, 0), f = 60, r = 0 }, ease((g - 0.1) / 0.6))
	elseif u < CLING then
		return road(V3(-38 + 6 * ease(u), 6, 8 + 40 * ease(u / 0.9)), V3(0, 11 - 8 * ease((u - 0.5) / 0.5), clamp(d - EDGE - 8, 0, LONG)), 66, 0.05)
	elseif self.t - self.run < 2.7 then
		return sled(V3(-27, 7, 1), V3(0, -0.5, 9), 64, 0.07)
	end
	-- Сбоку и чуть спереди: игрок в профиль, пальцы поперёк спинки, за ними морда. Потом из-за его плеча: морда слева, последний палец справа.
	return blend(sled(V3(-9 + 0.5 * self.pry.off, 10.8, -1.5), V3(-1, 7, 8.6), 56), sled(V3(-1.5, 12.6, -6), V3(-1.6, 6.6, 12), 60), ease(((self.slip or 0) - 0.02) / 0.4))
end

function Fall.press(self: Fall)
	self.pressed = true
end
-- ждёт нажатия: Main показывает кнопку
function Fall.asks(self: Fall): boolean
	return self.t - self.run > 2.7 and self.pry.at <= #FINGERS
end
function Fall.destroy(self: Fall)
	self.yeti:destroy()
	for _, b in self.bits do
		b.rig:destroy()
	end
	self.folder:Destroy()
end

return Fall
