--!strict
-- Счастливое яйцо на своих ногах: переминается, замечает и подпрыгивает, удирает вразвалку, болтает ногами, когда поймано, садится в гнездо.
-- Счёт один на все восемь яиц, обувь меняет числа (SHOES), лыжи вместо шагов скользят. Модели: tools/sculpt/kit_lucky.py.
-- Ступня на земле закреплена в мире: корпус едет над ней, пока она не поднимется. Голень уходит внутрь яйца, поэтому колена нет.
-- Точку на земле под яйцом (root) двигает тот, кто зовёт: шаг подстраивается под любую её скорость.
--   local rig = Rig.new(Eggs.lucky(zone)); local egg = LuckyEgg.from(rig); egg:act("run"); каждый кадр egg:step(dt, root); egg:apply(rig); rig:place(root)
--   LuckyEgg.seat(rig): сразу сидит (гнездо, печь).
-- Размеры в единицах лепки, перед -Z. Проверка и кадры: tools/test/luckywalk.luau.
local V, CF, ANG = Vector3.new, CFrame.new, CFrame.Angles
local sin, cos, exp, abs, min, max, clamp, PI, TAU = math.sin, math.cos, math.exp, math.abs, math.min, math.max, math.clamp, math.pi, 2 * math.pi

export type Act = "stand" | "notice" | "run" | "caught" | "sit"
-- cad: во сколько раз чаще шаг. lift: подъём ступни. roll: крен вразвалку. toe: от щиколотки до носка, за него держится перекат. g: тяжесть.
-- limp: на сколько выше левая нога. splay: разворот носков. wag: размах вещи сзади. tall: на сколько выше корпус над высокой обувью. sit: ступни у сидящего (вынос вперёд, на сколько задран носок).
type Shoe = { cad: number, lift: number, roll: number, toe: number, heel: number, g: number, limp: number, splay: number, glide: boolean, wag: number, tall: number, sit: { number } }
local function shoe(t: { [string]: any }): Shoe
	return { cad = t.cad or 1, lift = t.lift or 0.6, roll = t.roll or 0.2, toe = t.toe or 1.6, heel = t.heel or 0.8, g = t.g or 55, limp = t.limp or 0, splay = t.splay or 0, glide = t.glide == true, wag = t.wag or 1, tall = t.tall or 0, sit = t.sit or { 2.5, 0.85 } }
end
local SHOES: { [string]: Shoe } = {
	snow = shoe({ glide = true, toe = 2.5, heel = 1.3, lift = 0.35, splay = -0.23, sit = { 2.35, 0.45 } }), -- в покое плуг: носки вместе
	pine = shoe({ cad = 0.9, lift = 0.75, roll = 0.24, toe = 1.65, wag = 0.5, sit = { 2.75, 0.85 } }), -- сапоги велики, топает высоко
	crystal = shoe({ limp = 0.2, lift = 0.5, sit = { 2.65, 0.8 } }), -- одна нога на каблуке
	desert = shoe({ cad = 0.92, lift = 0.32, roll = 0.26, tall = 0.32, sit = { 2.95, 0.8 } }), -- бинты не гнутся, шаркает и валится с боку на бок
	candy = shoe({ lift = 0.6, roll = 0.22, toe = 1.9, heel = 1.4, tall = 0.3, sit = { 3.15, 0.3 } }), -- пончик широкий, остаётся под бантом
	lava = shoe({ cad = 1.2, lift = 0.85, roll = 0.17 }), -- жжётся: чаще и выше
	shroom = shoe({ cad = 0.92, lift = 1.05, toe = 2.5, splay = 0.12, sit = { 2.6, 0.6 } }), -- ласту надо поднять целиком
	space = shoe({ cad = 0.85, lift = 0.8, toe = 1.7, heel = 0.95, g = 30, wag = 0.4, sit = { 1.6, 0 } }), -- висит в прыжке; сидя сапоги плашмя под кольцом
}
local HIP, ANKLE, LIFT, GRIP = V(0.95, 2.3, 0), V(1.15, 0.55, 0), 1.75, V(0, 7.6, 0)
local SIDE = { -1, 1 } -- левая нога зверя слева по ходу: -X
local LONG = (HIP - ANKLE).Magnitude
local JUMP = 1.5

-- Пружина: value догоняет цель. hz: сколько раз в секунду качнулась бы сама, damp: 1 без качания.
type Spring = { x: number, v: number }
local function pull(s: Spring, goal: number, hz: number, damp: number, dt: number)
	local w = TAU * hz
	s.v += (w * w * (goal - s.x) - 2 * damp * w * s.v) * dt
	s.x += s.v * dt
end
local function ease(u: number): number
	u = clamp(u, 0, 1)
	return u * u * (3 - 2 * u)
end

-- slack: остаток прежнего места после смены опоры, тает сам, поэтому ступня не прыгает.
-- at: точка пола под щиколоткой, yaw: разворот, pitch: носок вверх, bank: наклон на ребро. mode: down стоит, swing несётся к to, free висит.
type Foot = { at: Vector3, yaw: number, pitch: number, bank: number, mode: string, from: Vector3, yaw0: number, pitch0: number, to: Vector3, u: number, time: number, high: number,
	hang: Spring, side: Spring, droop: Spring, slack: Vector3, last: Vector3?, was: string }

local Lucky = {}
Lucky.__index = Lucky
Lucky.SHOES = SHOES
Lucky.LIFT = LIFT

function Lucky.new(world: string, pivots: { [string]: Vector3 })
	local function s(): Spring
		return { x = 0, v = 0 }
	end
	local function foot(): Foot
		return { at = V(0, 0, 0), yaw = 0, pitch = 0, bank = 0, mode = "down", from = V(0, 0, 0), yaw0 = 0, pitch0 = 0, to = V(0, 0, 0), u = 0, time = 1, high = 0, hang = s(), side = s(), droop = s(), slack = V(0, 0, 0), last = nil :: Vector3?, was = "down" }
	end
	return setmetatable({
		shoe = SHOES[world] or shoe({}), pivots = pivots, now = "stand" :: Act, was = "stand" :: Act, t = 0, phase = 0, clock = 0, grip = 0, air = false, leap = 0,
		x = s(), y = s(), z = s(), roll = s(), pitch = s(), yaw = s(), cap = s(), capRoll = s(), capPitch = s(), tailA = s(), tailB = s(), tailC = s(),
		foot = { foot(), foot() }, root = nil :: CFrame?, vel = V(0, 0, 0), body = CF(0, 0, 0), first = true, pose = {} :: { [string]: CFrame },
	}, Lucky)
end
export type Egg = typeof(Lucky.new("", {}))

function Lucky.act(self: Egg, act: Act)
	if act ~= self.now then
		self.was, self.now, self.t = self.now, act, 0
	end
end

local function flat(v: Vector3): Vector3
	return V(v.X, 0, v.Z)
end

function Lucky.home(self: Egg, i: number, root: CFrame, ahead: number?): Vector3
	return root * V(SIDE[i] * ANKLE.X, 0, -(ahead or 0))
end

-- Ступня отрывается и летит к to за time секунд.
function Lucky.lift(self: Egg, i: number, to: Vector3, time: number, high: number)
	local f = self.foot[i]
	f.mode, f.from, f.to, f.u, f.time, f.high, f.yaw0, f.pitch0 = "swing", f.at, to, 0, time, high, f.yaw, f.pitch
end

-- Переминается: сперва вес уходит на опорную ногу, потом другая отрывается, шлёпает и стоит.
function Lucky.stand(self: Egg, dt: number, root: CFrame, yaw: number): (number, number, number, number)
	local half = 0.95
	local n = math.floor(self.t / half)
	local u = (self.t - n * half) / half
	local i = n % 2 + 1 -- эта нога поднимается
	local f = self.foot[i]
	local up = -SIDE[i]
	if u > 0.4 and u - dt / half <= 0.4 and f.mode == "down" then
		self:lift(i, self:home(i, root), 0.34, self.shoe.lift * 0.75)
	end
	local on = if u < 0.72 then 1 else 0.55 -- нога встала: вес начинает возвращаться
	return up * 0.62 * on, -0.06 - 0.05 * sin(u * TAU), up * -0.13 * on, 0.03 * sin(self.t * 1.7)
end

-- Удирает вразвалку. Фаза одна на обе ноги, правая сдвинута на половину.
function Lucky.run(self: Egg, dt: number, root: CFrame, yaw: number): (number, number, number, number)
	local k = self.shoe
	local speed = self.vel.Magnitude
	local duty = 0.56
	local period = clamp(1.55 / (duty * max(speed, 0.1)), 0.3, 0.62) / k.cad
	self.phase += dt / (if k.glide then 0.6 else period)
	if k.glide then
		-- Лыжи едут сами: корпус перекладывается с ноги на ногу, лыжи по очереди выезжают вперёд и встают на ребро.
		local s = sin(self.phase * PI)
		for i, f in self.foot do
			if f.mode == "down" then
				local goal = self:home(i, root, 0.3 * s * SIDE[i])
				f.at = flat(goal) + V(0, root.Position.Y, 0)
				f.yaw, f.bank = yaw - 0.1 * s, -0.16 * s
			end
		end
		return 0.5 * s, -0.42 + 0.16 * abs(s), -0.24 * s, -0.16
	end
	for i, f in self.foot do
		local u = (self.phase + (i - 1) * 0.5) % 1
		if u >= duty then
			if f.mode == "down" and u < 0.9 then
				self:lift(i, f.at, (1 - u) * period, k.lift)
			end
			if f.mode == "swing" then -- место приземления считается заново: скорость могла измениться
				local left = (1 - f.u) * f.time
				f.to = self:home(i, root) + self.vel * (left + duty * period / 2)
			end
		elseif f.mode == "down" then
			f.pitch = -min(0.5, 0.8 / k.toe) * max(0, u / duty - 0.62) / 0.38 -- перекат: пятка поднимается, носок держит
		end
	end
	-- Опора посередине между серединами опорных фаз; крен в сторону опорной ноги, там же корпус выше всего.
	local w = cos((self.phase - duty / 2) * TAU)
	return -0.42 * w, 0.14 + k.tall + 0.12 * w * w, k.roll * w, -0.1 - 0.012 * speed
end

-- Заметило: макушка подскочила, замерло, присело, прыгнуло. Полёт честный: по скорости толчка и тяжести.
function Lucky.notice(self: Egg, dt: number, root: CFrame, yaw: number): (number, number, number, number)
	local t = self.t
	if t - dt <= 0 then
		self.cap.v += 9
		self.leap = 0
	end
	if t < 0.16 then
		return 0, 0.1, 0, 0.12
	elseif t < 0.44 then
		return 0, -0.45, 0, -0.12
	elseif self.leap == 0 then
		self.leap = 1
	end
	return 0, 0, 0, 0
end

function Lucky.step(self: Egg, dt: number, root: CFrame)
	local n = max(1, math.ceil(dt * 120))
	local from = self.root or root
	for i = 1, n do
		self:tick(dt / n, from:Lerp(root, i / n))
	end
end

function Lucky.tick(self: Egg, dt: number, root: CFrame)
	local k = self.shoe
	local old = self.root or root
	self.root = root
	local speed = if dt > 0 then (root.Position - old.Position) / dt else V(0, 0, 0)
	self.vel = self.vel:Lerp(flat(speed), 1 - exp(-dt * 14))
	local look = root.LookVector
	local yaw = math.atan2(-look.X, -look.Z)
	if self.first then
		self.first = false
		for i, f in self.foot do
			f.at, f.yaw = self:home(i, root), yaw - SIDE[i] * k.splay
		end
	end
	self.t += dt
	self.clock += dt
	local now, feet = self.now, self.foot
	local held = now == "caught"
	local gx, gy, groll, gpitch, gz, gyaw = 0, 0, 0, 0, 0, 0

	if now == "stand" then
		gx, gy, groll, gpitch = self:stand(dt, root, yaw)
	elseif now == "run" then
		gx, gy, groll, gpitch = self:run(dt, root, yaw)
		gyaw = if k.glide then 0 else 0.13 * sin((self.phase - 0.28) * TAU)
	elseif now == "notice" then
		gx, gy, groll, gpitch = self:notice(dt, root, yaw)
	elseif now == "sit" then
		-- Ноги по очереди выходят вперёд, корпус отклоняется назад и садится, потом задираются носки.
		-- Звать можно ещё в руках, пока яйцо опускают: ступни держатся за root, а не за мир.
		local t, move = self.t, root.Position - old.Position
		for i, f in feet do
			f.at, f.from, f.to = f.at + move, f.from + move, f.to + move
			local start = 0.12 + (i - 1) * 0.2
			if f.mode == "free" or f.mode == "down" and t >= start and t - dt < start then -- из рук ноги идут вперёд сразу
				f.pitch = if f.mode == "free" then f.droop.x else f.pitch
				self:lift(i, root * V(SIDE[i] * ANKLE.X, 0, -k.sit[1]), 0.26, 0.2)
			end
		end
		gy = if t < 0.52 then 0.18 * ease(t / 0.2) else -LIFT
		gz, gpitch = if t < 0.62 then 0.12 else 0, if k.sit[2] == 0 then 0 elseif t < 0.5 then 0.1 elseif t < 0.8 then 0.2 else 0
		gx = if t < 0.36 then 0.25 * -SIDE[if t < 0.3 then 1 else 2] else 0
	end

	-- Высота: на земле ноги пружинят, в воздухе только тяжесть.
	if self.leap == 1 then
		local v = math.sqrt(2 * k.g * JUMP * min(1, 40 / k.g + 0.27))
		self.y.v = max(self.y.v, self.y.v + v * v / (2 * 0.9) * dt)
		self.y.x += self.y.v * dt
		if self.y.x >= 0.12 or now ~= "notice" then
			self.leap, self.air = 2, true
			for _, f in feet do
				f.mode = "free"
				f.hang.x, f.hang.v, f.side.x, f.side.v, f.droop.x, f.droop.v = 0, 0, 0, 0, 0, -9
			end
		end
	elseif self.air then
		self.y.v -= k.g * dt
		self.y.x += self.y.v * dt
		if self.y.x <= 0 and self.y.v < 0 then
			self.air = false
			self.cap.v += 0.55 * abs(self.y.v) -- макушка подлетает на ударе
			for i, f in feet do
				f.mode, f.at, f.pitch = "down", flat(f.at) + V(0, root.Position.Y, 0), min(0, f.droop.x)
			end
		end
	elseif not held then
		local soft = if now == "sit" and self.t > 0.52 then 2.1 else 2.9
		pull(self.y, gy, soft, 0.5, dt)
		if now == "sit" and self.y.x < -LIFT then -- пол: яйцо твёрдое, отскакивает немного
			self.y.x = -LIFT
			self.cap.v += max(0, -self.y.v - 1) * 0.5
			self.y.v = max(0, -0.25 * self.y.v)
		end
	else
		pull(self.y, 0, 2.2, 0.6, dt)
	end
	if held then -- держат за макушку: корпус маятник, ноги брыкаются рывками и устают
		local beat = self.t % 2.6
		local kick = if beat < 1.7 then ease(beat / 0.15) * (1 - 0.55 * beat / 1.7) else 0
		groll = 0.3 * kick * sin(self.t * TAU * 1.15)
		gpitch = 0.14 * kick * sin(self.t * TAU * 2.3)
		for i, f in feet do
			if f.mode ~= "free" then
				f.mode = "free"
				f.hang.x, f.hang.v, f.side.x, f.droop.x = 0, 0, 0, f.pitch
			end
			-- Нога маятник в бедре: своя тяжесть, рывок мышц и толчок от корпуса.
			local a = f.hang
			local goal = kick * 0.85 * sin(self.t * TAU * 2.3 + (i - 1) * PI)
			a.v += (-(34 / LONG) * sin(a.x) - 13 * a.v + 150 * kick * (goal - a.x)) * dt
			a.x += a.v * dt
			pull(f.side, SIDE[i] * (0.1 + 0.16 * kick) + 0.35 * self.roll.x, 1.9, 0.35, dt)
			pull(f.droop, -0.7 - 0.16 * a.v * (if k.glide then 0.4 else 1), 3, 0.35, dt)
		end
	elseif self.air then
		for i, f in feet do -- в полёте ноги отстают, разъезжаются и к земле снова под корпусом
			local up = clamp(self.y.x / 0.9, 0, 1)
			f.hang.x = 0
			pull(f.side, SIDE[i] * 0.42 * up, 6, 0.6, dt)
			pull(f.droop, if self.y.v > 0 then -0.75 * up else -0.2 * up, 5, 0.6, dt)
		end
	elseif now ~= "sit" and self.now ~= "notice" then
		for i, f in feet do
			if f.mode == "free" then -- отпустили: ступня опускается на пол
				f.pitch = f.droop.x
				self:lift(i, self:home(i, root), 0.2, 0)
			end
		end
	end

	local r = if held then 0.9 elseif now == "stand" then 1.6 elseif now == "run" and not k.glide then 4.5 else 2.5 -- на бегу крен отстаёт, но не на четверть шага
	local calm = if now == "stand" then 1.65 elseif now == "run" and not k.glide then 4 else 2.6 -- переминается тяжело, удирает резво
	pull(self.x, gx, calm, 0.6, dt)
	pull(self.z, gz, 2.4, 0.7, dt)
	pull(self.roll, groll, r, if held then 0.2 elseif now == "run" then 0.6 else 0.42, dt)
	pull(self.pitch, gpitch, r, if held then 0.2 else 0.45, dt)
	pull(self.yaw, gyaw, 2.4, 0.5, dt)

	-- Корпус в мире. Пойманный качается вокруг точки, за которую держат.
	self.grip += ((if held then 1 else 0) - self.grip) * (1 - exp(-dt * 9))
	local pin = V(0, 1.2, 0):Lerp(GRIP, self.grip)
	local limp = 0
	if k.limp > 0 and not held and not self.air then
		limp = k.limp * (if feet[1].mode == "down" and now ~= "sit" then ease(0.5 - self.x.x) else 0)
	end
	local body = root * CF(self.x.x, self.y.x + limp, self.z.x) * CF(pin) * ANG(self.pitch.x, self.yaw.x, self.roll.x) * CF(-pin)
	self.body = body
	local rel = root:Inverse()
	local pose = self.pose
	pose.Body = rel * body

	for i, f in feet do
		local s = SIDE[i]
		local name = if i == 1 then "L" else "R"
		local hip = body * V(s * HIP.X, HIP.Y, 0)
		local foot: CFrame
		if f.mode == "free" then
			-- Висит на бедре: hang вперёд-назад, side вбок, носок обвисает.
			local long = LONG * (if held then 1.06 + 0.6 * k.tall else 1)
			local base = body.Rotation * ANG(f.hang.x, 0, f.side.x)
			local ankle = hip + base * (V(s * (ANKLE.X - HIP.X), ANKLE.Y - HIP.Y, 0) * (long / LONG))
			foot = CF(ankle) * base * ANG(f.droop.x, 0, 0)
			if self.air then
				local low = root.Position.Y + ANKLE.Y * cos(f.droop.x) + k.toe * max(0, sin(-f.droop.x)) -- ниже пола ступня не уходит
				foot = CF(0, max(0, low - ankle.Y), 0) * foot
			end
			f.at, f.yaw, f.bank = flat(ankle) + V(0, root.Position.Y, 0), yaw, 0
		else
			local lift = 0
			if f.mode == "swing" then
				f.u += dt / f.time
				local u = f.u
				if u >= 1 then
					f.mode, f.at, f.pitch, f.bank = "down", f.to, 0, 0
					u = 1
				else
					f.at = f.from:Lerp(f.to, ease(u))
					local far = clamp((f.to - f.from).Magnitude / 2, 0.35, 1)
					f.pitch = if u < 0.45 then f.pitch0 * (1 - ease(u / 0.45)) - 0.3 * far * sin(u / 0.45 * PI) else 0.42 * far * min(1, 1.7 / k.toe) * sin((u - 0.45) / 0.55 * PI)
				end
				f.yaw = f.yaw0 + (yaw - s * k.splay * (if now == "run" then 0.4 else 1) - f.yaw0) * ease(u)
				-- выше щиколотке нельзя: ступня упёрлась бы в яйцо
				lift = clamp(0.75 - k.toe * sin(max(0, -f.pitch)), 0, f.high) * sin(min(u, 1) * PI)
			elseif now == "sit" then -- сидит: пятка у яйца, носок вверх, иногда шевелит
				local u = ease((self.t - 0.62 - 0.08 * i) / 0.4)
				f.pitch = k.sit[2] * u + 0.1 * k.sit[2] * u * sin(self.t * 5 + i * 1.8)
				lift = ANKLE.Y * (cos(f.pitch) - 1) + k.heel * sin(max(0, f.pitch))
			elseif now ~= "run" and f.pitch ~= 0 then
				f.pitch *= exp(-dt * 16)
			end
			-- Наклон считается от носка или пятки, которыми ступня касается пола: сама точка опоры стоит.
			local edge = if f.pitch < 0 then -k.toe else k.heel
			foot = if now == "sit" and f.mode == "down" then CF(f.at + V(0, lift + ANKLE.Y, 0)) * ANG(0, f.yaw, 0) * ANG(f.pitch, 0, 0) -- вокруг щиколотки
				else CF(f.at + V(0, lift, 0)) * ANG(0, f.yaw, 0) * CF(0, 0, edge) * ANG(f.pitch, 0, 0) * CF(0, 0, -edge) * ANG(0, 0, f.bank) * CF(0, ANKLE.Y, 0)
		end
		if f.mode ~= f.was and f.last and (f.mode == "free" or f.was == "free" and f.mode == "swing") then
			local d = root * f.last - foot.Position
			f.slack = V(d.X, if f.mode == "free" then max(0, d.Y) else d.Y, d.Z)
		end
		f.was = f.mode
		f.slack *= exp(-dt * 13)
		foot = CF(f.slack) * foot
		f.last = rel * foot.Position
		pose["Foot" .. name] = rel * foot * CF(-s * ANKLE.X, -ANKLE.Y, 0)
		-- Голень смотрит из бедра в щиколотку и вся держится на щиколотке: лишняя длина уходит в яйцо.
		local ankle = foot.Position
		local up = hip - ankle
		up = if up.Magnitude > 0.05 then up.Unit else V(0, 1, 0)
		local rest = V(s * (HIP.X - ANKLE.X), HIP.Y - ANKLE.Y, 0).Unit
		up = body:VectorToObjectSpace(up)
		local axis = rest:Cross(up)
		local turn = CF(ankle) * body.Rotation * (if axis.Magnitude > 1e-4 then CFrame.fromAxisAngle(axis.Unit, math.atan2(axis.Magnitude, rest:Dot(up))) else CFrame.identity)
		pose["Leg" .. name] = rel * turn * CF(-s * ANKLE.X, -ANKLE.Y, 0)
	end

	-- Макушка и хвост догоняют корпус: их тянет в сторону, обратную рывку.
	local jolt = self.y.v
	pull(self.cap, 0, 4.2, 0.28, dt)
	if self.cap.x < 0 then
		self.cap.x, self.cap.v = 0, abs(self.cap.v) * 0.3
	end
	pull(self.capRoll, -0.03 * self.roll.v, 3.6, 0.3, dt)
	pull(self.capPitch, -0.03 * self.pitch.v, 3.6, 0.3, dt)
	pull(self.tailA, clamp(-0.05 * jolt, -0.5, 0.5) - 0.05 * self.pitch.v, 1.7, 0.24, dt)
	pull(self.tailB, -0.12 * self.yaw.v - 0.07 * self.x.v, 1.6, 0.25, dt)
	pull(self.tailC, -0.16 * self.roll.v + 0.05 * sin(self.clock * 2.1), 1.8, 0.24, dt)
	local cap, tail = self.pivots.Cap, self.pivots.Tail
	if cap then
		pose.Cap = pose.Body * CF(cap) * CF(0, min(0.55, self.cap.x), 0) * ANG(clamp(self.capPitch.x, -0.12, 0.12), 0, clamp(self.capRoll.x, -0.12, 0.12)) * CF(-cap)
	end
	if tail then
		pose.Tail = pose.Body * CF(tail) * ANG(k.wag * clamp(self.tailA.x, -0.5, 0.5), k.wag * clamp(self.tailB.x, -0.5, 0.5), k.wag * clamp(self.tailC.x, -0.45, 0.45)) * CF(-tail)
	end
end

-- По готовой модели (Rig.new("egg_lucky_lava")): мир и точки вращения берутся из неё.
function Lucky.from(rig: any): Egg
	local pivots: { [string]: Vector3 } = {}
	for name, value in rig.model:GetAttributes() do
		if string.sub(name, 1, 2) == "P_" then
			pivots[string.sub(name, 3)] = value :: any
		end
	end
	return Lucky.new(string.sub(rig.id, 11), pivots)
end
-- Уже сидит: в гнезде и на печи яйцо появляется таким, без посадки.
function Lucky.seat(rig: any): Egg
	local self = Lucky.from(rig)
	self:act("sit")
	self:step(3, CF(0, 0, 0))
	self:apply(rig)
	return self
end

-- Ставит узлы модели. Поза считана от точки на земле в размере лепки, а Rig ставит всё, кроме корпуса, от корпуса.
function Lucky.apply(self: Egg, rig: any)
	local body = self.pose.Body:Inverse()
	for name, at in self.pose do
		at = if name == "Body" then at else body * at
		local pivot = self.pivots[name] or V(0, 0, 0)
		local move = at * CF(pivot)
		rig:shift(name, CF((move.Position - pivot) * rig.scale) * move.Rotation)
	end
end

return Lucky
