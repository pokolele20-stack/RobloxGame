--!strict
-- Две сцены у ворот мира. Закрыто: сани тормозят боком, передний зверь тычется носом в створки, хозяин ворот отказывает, падает замок с нужной скоростью.
-- Открылось: игрок впервые доехал до мира, который ему стал доступен, замок раскалывается, створки распахиваются на полном ходу.
-- Исход заезда здесь не решается: сервер кончает его событием gate, сцена только рисует. Раскадровка и числа в docs/gates.md.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shared = ReplicatedStorage:WaitForChild("Shared")
local Zones = require(Shared:WaitForChild("Zones"))
local Sim = require(Shared:WaitForChild("Sim"))
local Track = require(Shared:WaitForChild("Track"))
local Gate = require(script.Parent.Gate)
local Act = require(script.Parent.Act)
local Guard = require(script.Parent.Guard)
local Path = require(script.Parent.Path)
local Make = require(script.Parent.Make)
local Art = require(script.Parent.Art)
local Rig = require(script.Parent.Rig)
local Fx = require(script.Parent.Fx)
local Alive = require(script.Parent.Alive)
local Env = require(script.Parent.Env)
local Sound = require(script.Parent.Sound)
local State = require(script.Parent.State)
local Controls = require(script.Parent.Controls)
local L = require(script.Parent.L10n)

local GateFilm = {}

local BRAKE = 1.25 -- сколько тормозят
local TOUCH = 20 -- с какой скоростью передний зверь доезжает до створок
local FULL, SHORT = 5.2, 2.4 -- длина сцены от начала торможения
local SKIP = 1 -- раньше сцену не пропустить
GateFilm.SKIP = SKIP
local CLODS = 60
local AGAIN = 5 -- через сколько заездов те же ворота снова показывают сцену целиком

-- Камера у ворот: с какой стороны снимать удар, куда вбок смотреть и насколько широко. Голова хамелеона на правом конце арки, феники по краям.
-- top: сколько от шеи хозяина до макушки, back: на сколько отойти, чтобы он вошёл целиком.
local SET: { [string]: { side: number?, aim: number, fov: number, out: number?, up: number?, top: number, back: number?, eye: number?, over: number? } } = {
	any = { aim = 0, fov = 54, top = 13 },
	pine = { aim = 0, fov = 62, up = 5, top = 26, out = 27 },
	crystal = { side = -1, aim = 2, fov = 72, up = 4, top = 17, over = 16 },
	desert = { aim = 0, fov = 63, up = -1, top = 21, back = -8 },
	lava = { aim = 0, fov = 65, up = -1.5, out = 23, eye = 13, top = 21, back = 8 },
	candy = { aim = 0, fov = 60, up = 3, top = 11 },
	shroom = { aim = 0, fov = 55, up = -1.5, top = 13, out = 20 },
	space = { aim = 0, fov = 74, up = 7, top = 16 },
}

-- Голос хозяина: какой звук и какой высоты. Отказ и радость.
local VOICE: { [string]: { { any } } } = {
	pine = { { "roar", 1.35, 0.5 }, { "roar", 1.6, 0.5 } },
	crystal = { { "near", 0.5, 1 }, { "tame", 1.2, 0.8 } },
	desert = { { "roar", 2.5, 0.35 }, { "roar", 2.8, 0.4 } },
	candy = { { "roar", 1.9, 0.5 }, { "tame", 1, 0.9 } },
	lava = { { "roar", 0.6, 1 }, { "roar", 0.7, 1 } },
	shroom = { { "feed", 0.5, 1 }, { "feed", 0.7, 1 } },
	space = { { "near", 1.6, 1 }, { "hatch", 1.4, 0.7 } },
}
local function voice(id: string, glad: boolean)
	local v = VOICE[id][if glad then 2 else 1]
	Sound.play(v[1], v[2], v[3])
end

local function ease(u: number): number
	u = math.clamp(u, 0, 1)
	return u * u * (3 - 2 * u)
end

-- ===== память: какие ворота уже видел =====
local seen: { [number]: number } = {} -- мир: в каком по счёту заезде о него упирались
local opened: { [number]: boolean } = {}

local function runs(): number
	return if State.data then State.data.runs else 0
end

-- Ворота, которые игрок ещё ни разу не проезжал: по пути из from они стоят закрытыми и распахнутся перед ним.
function GateFilm.fresh(from: number, stop: number?): { [number]: boolean }
	local out: { [number]: boolean } = {}
	local best = if State.data then State.data.best else math.huge
	for i = 2, #Zones.list do
		local at = Zones.list[i].start
		if at > from + 200 and at > best and at < (stop or math.huge) and not opened[i] then
			out[i] = true
		end
	end
	return out
end

-- ===== закрыто =====
type Beast = { p: any, act: Act.Act, lane: number, lead: boolean, push: number, wait: number }
export type Film = any
local Film = {}
Film.__index = Film

function GateFilm.shut(index: number, s: Sim.State, party: any): Film
	local host = Gate.get(index) or Gate.put(index, true)
	local short = seen[index] ~= nil and runs() - seen[index] <= AGAIN
	seen[index] = runs()
	local g = Zones.list[index].start
	local stop = g - 2.4 - party.length -- сани здесь, когда нос переднего касается створок
	local way = math.max(20, stop - s.d)
	local v = math.max(s.v, 70)
	local brake = if short then 0.95 else BRAKE
	local slow = math.min(brake * (v + TOUCH) / 2, way - 5)
	local self: any = setmetatable({
		index = index, id = Zones.list[index].id, host = host, short = short, long = if short then SHORT else FULL, party = party,
		g = g, stop = stop, from = s.d, slow = stop - slow, v0 = v, v = s.v, t = -(way - slow) / v, x0 = s.x, d = s.d,
		side = Guard.side, -- сюда заносит задок саней, камера с другого борта: хранитель виден за санями
		set = SET[Zones.list[index].id] or SET.any,
		beasts = {}, said = {}, recoil = 0, back = 0, over = false, shot = 0, lock = nil, need = Zones.list[index].need, have = if State.data then State.data.speed else 0,
	}, Film)
	self.brake = 2 * (stop - self.slow) / (v + TOUCH)
	Guard.rest, Guard.calm = true, false
	self.hold = stop - 40 - Guard.reach()
	for i, p in party.pets do
		table.insert(self.beasts, { p = p, act = Act.new(p.rig.anim), lane = p.lane, lead = false, push = 0, wait = i })
	end
	local top = 0
	for _, p in party.pets do
		top = math.max(top, p.rig.height, (p.rig.full or p.rig.size).Y * 0.9) -- хвосты и рога тоже
	end
	self.tall = top
	self.high = math.clamp(top + 6, 19, 36) -- камера замка смотрит поверх голов
	local front = -math.huge
	for _, b in self.beasts do
		front = math.max(front, b.p.ahead)
	end
	for _, b in self.beasts do
		b.lead = b.p.ahead > front - 3
	end
	-- Веер снега или песка из-под полозьев: облако и комья. Комья сделаны заранее и летают по кругу.
	local z = Zones.list[index - 1]
	local pale = z.ground:Lerp(Color3.new(1, 1, 1), 0.3)
	local a = Make.anchor(party.frame, Rig.root)
	self.fanAt = a
	self.fan = Make.emitter(a, { color = z.ground:Lerp(Color3.new(1, 1, 1), 0.7), color2 = pale, size = 6, life = 0.9, speed = 40, smoke = true, tex = Art.smoke })
	self.fan.EmissionDirection = Enum.NormalId.Front
	self.fan.SpreadAngle = Vector2.new(40, 24)
	self.clods = {}
	self.due, self.turn = 0, 0
	for i = 1, CLODS do
		local size = 0.35 + 0.7 * math.random() ^ 2
		local p = Make.part(Vector3.one * size, CFrame.new(0, -300, 0), if i % 3 == 0 then pale else z.ground, Rig.root, nil, Enum.PartType.Ball)
		p.CastShadow = false
		table.insert(self.clods, { part = p, at = Vector3.new(0, -300, 0), v = Vector3.zero, spin = CFrame.identity, turn = CFrame.Angles(math.random() * 0.3, math.random() * 0.3, math.random() * 0.2), low = size * 0.2 })
	end
	host.hear = function()
		-- Титан бьёт кулаком о землю.
		Fx.shake(2.6)
		Fx.burst(Path.frame(g, -39, 1), 22, { color = z.ground, size = 6, life = 0.7, speed = 26, smoke = true })
		Sound.play("smash", 0.55)
		host:bump(0.55)
		if self.lock then
			self.lock:push(0.7, 0.3)
		end
	end
	Controls.tap = false
	return self
end

-- Один раз за сцену, когда время перешло через at.
function Film.once(self: any, name: string, at: number): boolean
	if self.said[name] or self.t < at then
		return false
	end
	self.said[name] = true
	return true
end

function Film.cut(self: any)
	self.shot += 1
	self.age = 0
	if self.shot == 4 then -- замок остался у самой камеры и на широком экране лез бы в край кадра
		self.lock:destroy()
		self.lock = nil
	end
end

function Film.step(self: any, dt: number, s: Sim.State): string
	local before = self.d
	self.t += dt
	self.age = (self.age or 0) + dt
	local t, brake, party, host = self.t, self.brake, self.party, self.host
	-- Путь: ровный ход, потом ровное торможение, у створок ещё катится и упирается.
	local touch = t - brake
	if t < 0 then
		self.d = self.slow + self.v0 * t
	elseif touch < 0 then
		self.d = self.slow + self.v0 * t + (TOUCH - self.v0) * t * t / (2 * brake)
	else
		-- Ткнулись: упряжка пружинит назад и замирает.
		self.d = self.stop + 1.1 * math.exp(-touch * 9) * math.sin(math.min(touch * 16, math.pi)) - 3.2 * ease((touch - 0.1) / 0.55)
	end
	self.v = (self.d - before) / math.max(dt, 1e-3)
	s.d, s.v = self.d, math.max(0, self.v)
	local settle = ease((t + 0.5) / (brake + 0.4))
	s.x = self.x0 * (1 - settle)
	s.vx, s.y = s.vx * math.exp(-dt * 4), s.y * math.exp(-dt * 7)
	s.lead = 46
	s.t += dt

	-- Сани разворачивает боком, к остановке задок возвращается не до конца и качается.
	local yaw = if t < 0 then 0 else 1.02 * ease(t / (brake * 0.62)) - 0.58 * ease((t - brake * 0.62) / (brake * 0.5))
	if touch > 0 then
		yaw += 0.09 * math.exp(-touch * 3.4) * math.sin(touch * 13)
	end
	party.yaw = -self.side * yaw
	local lean = if t < 0 then 0 else 0.2 * ease(t / 0.35) * (1 - ease((t - brake * 0.75) / 0.3)) - (if touch > 0 then 0.13 * math.exp(-touch * 5) * math.sin(touch * 15) else 0)
	party.bank = self.side * lean
	party.pitch = if t < 0 then 0 else -0.05 * ease(t / 0.3) * (1 - ease(touch / 0.25))
	local power = if t < 0 then 0 else math.clamp(self.v / 90, 0, 1)
	-- Веер бьёт вперёд и в сторону, куда едет борт.
	self.fanAt.CFrame = Path.frame(self.d - 1, s.x, 0.6) * CFrame.Angles(0.42, self.side * 0.5, 0)
	self.fan.Rate = 70 * power
	self.fan.Enabled = power > 0.05
	self:spray(dt, s.x, power)
	if self:once("skid", 0) then
		Sound.play("land", 0.7)
		Sound.play("near", 0.45, 1)
		Fx.shake(1.2)
		self:cut()
		if self.short then
			-- Игрок здесь уже был: замок висит с прошлого раза, падать ему незачем.
			self.lock = Gate.lock(host, true)
			self.lock:show(self.have, self.need, 0)
		end
	end

	-- Хозяин ворот просыпается, когда упряжка уже рядом.
	if self:once("wake", if self.short then -0.1 else brake + 0.05) then
		host:play("watch")
	end
	if self:once("bump", brake) then
		host:bump(2.3)
		Fx.shake(2.4)
		if self.lock then
			self.lock:push(2.2, 0.8) -- створки толкнули и его
		end
		Sound.play("crash", 0.75, 0.9)
		Fx.burst(Path.frame(self.g - 2, 0, 5), 16, { color = Zones.list[self.index].edge:Lerp(Color3.new(1, 1, 1), 0.6), size = 4.5, life = 0.6, speed = 20, smoke = true })
		for _, b in self.beasts do
			if b.lead then
				Act.hit(b.act)
			end
		end
	end
	if not self.short and self:once("near", brake - 0.22) then
		self:cut()
	end
	local drop = brake + if self.short then -0.1 else 0.8
	if not self.short and self:once("lock", drop) then
		self.lock = Gate.lock(host, false)
		self.lock:show(self.have, self.need, 0)
		host.peek = true -- провожает его глазами
		self:cut()
	end
	if not self.short and self:once("wait", drop + 2.4) then
		self:cut()
	end
	local lock = self.lock
	if lock then
		if lock:step(dt) then
			Fx.shake(2)
			Sound.play("smash", 0.8)
			Sound.play("coin", 0.32, 1)
			host:bump(0.35)
		end
		local from, long = drop + (if self.short then 0.34 else 0.42), if self.short then 0.4 else 0.8
		local u = ease((t - from) / long)
		lock:show(self.have, self.need, u)
		local left = math.max(0, self.need - self.have)
		if self:once("left", from + long) then
			lock:left(L.t("gate_left", L.num(math.ceil(left))))
			Sound.play("coin", 0.7)
		end
		if t > from and t < from + long and t - (self.tick or 0) > 0.11 then
			self.tick = t
			Sound.play("click", 0.8 + u * 0.8, 0.5)
		end
	end
	if self:once("no", drop + if self.short then 0.1 else 0.5) then
		host.peek = false
		host:play("no")
		voice(self.id, false)
	end
	if host.mode == "no" and host.since > 2.5 then
		host:play("watch")
	end

	-- Звери.
	for i, b in self.beasts do
		local w, p = b.act.want, b.p
		local late = 0.05 * (i % 3)
		w.brace = if t > late and touch < 0.12 then 1 else 0
		-- Задние по инерции подъезжают к передним, передний тычется в створки и пятится.
		local want = 0
		if touch > 0 and touch < 0.16 then
			want = if b.lead then 1.6 else 2.2
		elseif touch >= 0.16 then
			want = if b.lead then -1.8 else -0.4
		end
		b.push += (want - b.push) * (1 - math.exp(-dt * (if want > 0 then 20 else 7)))
		p.push = b.push
		p.mood = if t < 0 then nil else "idle"
		p.speed = if t < 0 then nil else 0
		local own = touch - 0.25 - 0.16 * (i % 4)
		w.no = if b.lead and touch > 0.22 and touch < 0.95 then 1 else 0
		w.sit = if own > (if b.lead then 0.75 else 0.35) then 1 else 0
		-- Оглядываются на игрока по очереди, потом смотрят на хозяина ворот.
		w.look = if own > 0.6 and own < 1.4 or touch > 3.3 + 0.14 * (i % 4) then (if b.lane >= 0 then 1 else -1) else 0
	end
	-- Хранитель порычал и сел ждать.
	local foe = Guard.rig
	if foe and touch > 0.75 then
		self.foe = self.foe or Act.new(foe.anim)
		self.foe.want.sit = 1
		self.foe.want.look = if touch > 2.4 then 0.35 else 0
	end
	if t > SKIP and Controls.tap then
		self.over = true
	end
	Controls.tap = false
	if t > self.long then
		self.over = true
	end
	return if t < 0 then "run" else "idle"
end

-- Комья: сани едут боком и сгребают их бортом вперёд. Долетевшие лежат валиком перед полозьями.
function Film.spray(self: any, dt: number, x: number, power: number)
	self.due += dt * 95 * power
	local r = math.random
	while self.due > 1 do
		self.due -= 1
		self.turn = self.turn % CLODS + 1
		local c = self.clods[self.turn]
		-- Место и скорость в координатах трассы: вбок, вверх, вперёд. Дорога холмистая.
		c.at = Vector3.new(x + (r() - 0.5) * 11, 0.4, self.d + 2 + r() * 2)
		c.v = Vector3.new((r() - 0.5) * 34, 12 + 32 * r() * (0.4 + 0.6 * power), self.v * (0.75 + 0.35 * r()) + 8)
	end
	for _, c in self.clods do
		if c.at.Y > -200 then
			c.v += Vector3.new(0, -95 * dt, 0)
			c.at += c.v * dt
			if c.at.Y < c.low then -- лёг: проскальзывает и замирает
				c.at = Vector3.new(c.at.X, c.low, c.at.Z)
				c.v = Vector3.new(c.v.X, 0, c.v.Z) * math.exp(-dt * 9)
			else
				c.spin *= c.turn
			end
			table.insert(Rig.moveParts, c.part)
			table.insert(Rig.moveFrames, Path.frame(c.at.Z, c.at.X, c.at.Y) * c.spin)
		end
	end
end

-- Где камера: точка, цель и угол обзора. Пока сани не тормозят, работает обычная камера заезда.
function Film.view(self: any): (CFrame?, number)
	if self.shot == 0 then
		return nil, 60
	end
	local g, side, age = self.g, self.side, self.age or 0
	local at, to, fov
	local set = self.set
	if self.short then
		-- Одним кадром: из-за упряжки на ворота. К остановке камера поднимается, и крылья передних зверей остаются под замком.
		local u = ease(age / (self.brake + 0.4))
		at = Path.frame(g - 76 + 10 * u, side * (13 - 7 * u), 17 + (self.high - 5) * 0.75 * u)
		to = Path.frame(g, set.aim, 19 + 1.5 * u)
		fov = 58
	elseif self.shot == 1 then
		-- Низко сбоку: веер летит к камере, сани разворачивает, вдали тормозит хранитель. Издали крупно, вблизи широко.
		local u = math.clamp(age / self.brake, 0, 1)
		at = Path.frame(self.stop + 12, -side * 25, 4.5 + 2 * u)
		to = Path.frame(self.d + 14 - 16 * ease(u), 0, 7 + 2 * u)
		fov = 30 + 30 * u ^ 1.6
	elseif self.shot == 2 then
		-- Удар: сбоку от передних зверей. Хозяин сразу в кадре целиком, упряжка в нижней трети.
		local u = ease((age - 0.05) / 0.8)
		side = set.side or side
		local two = self.id == "desert" -- лисиц две: снимаем дальнюю, поверх волка
		local over = if two then 21 else set.over -- и морда хамелеона низко: хвосты волка закрывали бы пасть
		at = Path.frame(g - 50 - (set.back or 0) + 4 * u, side * (if over then 23 else 29), (over or 8) + 0.25 * math.max(0, self.tall - 16))
		local face = self.host.rig:node(if two then (if side > 0 then "HeadL" else "HeadR") else "Head").Position + Vector3.new(0, set.top, 0)
		local eye = at.Position
		local function aim(p: Vector3): (number, number)
			local q = p - eye
			return math.atan2(q.Y, math.sqrt(q.X * q.X + q.Z * q.Z)), math.atan2(q.X, -q.Z)
		end
		local top, a = aim(face)
		local low, b = aim(Path.frame(g - 9, 0, 1).Position)
		local view = Env.view()
		local half = math.max((top - low) / 2 + 0.09, math.atan(math.tan(math.abs(a - b) / 2 + 0.14) / math.clamp(view.X / math.max(1, view.Y), 1, 2.4)))
		half = math.clamp(half, 0.42, 0.76)
		local pitch, yaw = top + 0.07 - half - 0.05 * (1 - u), (a + b) / 2
		to = CFrame.new(eye + Vector3.new(math.sin(yaw) * math.cos(pitch), math.sin(pitch), -math.cos(yaw) * math.cos(pitch)) * 50)
		fov = math.deg(half * 2)
	elseif self.shot == 4 then
		-- От ворот назад, глазами хозяина: звери сидят и оглядываются на игрока, хранитель сел ждать.
		at = Path.frame(g - (set.out or 8) - 1.2 * math.min(age, 1.5), -side * (if set.out then 24 else 21), set.eye or math.clamp(self.high - 5, 13, 21)) -- eye: у титана морда низко, снимаем из-под неё
		-- Чем дальше от арки, тем дальше и точка взгляда: иначе камера отворачивается вбок и край арки снова в кадре.
		to = Path.frame(if set.out then math.min(self.stop + 14, g - set.out - 36) else self.stop + 14, side * 5, 5)
		fov = 56
		local foe = Guard.rig
		if foe then
			-- Над головой хранителя остаётся десятая часть кадра: рост у них разный.
			local q = Path.frame(Guard.d, Guard.x, math.max(foe.height, (foe.full or foe.size).Y) * 1.08).Position - at.Position
			local p = to.Position - at.Position
			local far = math.sqrt(p.X * p.X + p.Z * p.Z)
			local top, now = math.atan2(q.Y, math.sqrt(q.X * q.X + q.Z * q.Z)), math.atan2(p.Y, far)
			local miss = math.max(0, top - now - math.rad(fov) * 0.4)
			local more = math.min(miss * 0.9, 0.3)
			fov += math.deg(more)
			to += Vector3.new(0, (math.tan(now + math.max(0, miss - more * 0.4)) - math.tan(now)) * far, 0)
		end
	else
		-- Замок и отказ: медленный наезд.
		local u = ease(age / 2.6)
		side = set.side or side
		at = Path.frame(g - 54 + 7 * u, side * (9 - 8 * u), self.high)
		to = Path.frame(g, set.aim, 26 - 1.5 * u + (set.up or 0))
		fov = set.fov
	end
	if self.short or self.shot == 3 then
		-- На вытянутом экране телефона замок крупнее, на высоком арка не режется с боков.
		local view = Env.view()
		local k = math.clamp(16 / 9 * view.Y / math.max(1, view.X), 0.94, 1.7)
		fov = math.deg(2 * math.atan(math.tan(math.rad(fov / 2)) * k))
	end
	return CFrame.lookAt(at.Position, to.Position), fov
end

function Film.finish(self: any)
	self.fanAt:Destroy()
	for _, c in self.clods do
		c.part:Destroy()
	end
	if self.lock then
		self.lock:destroy()
		self.lock = nil
	end
	for _, b in self.beasts do
		b.act.clear()
		b.p.push, b.p.mood, b.p.speed = nil, nil, nil
	end
	if self.foe then
		self.foe.clear()
	end
	self.host.hear, self.host.peek = nil, nil
	self.party.yaw, self.party.bank, self.party.pitch = 0, 0, 0
	Guard.rest = false
end

-- ===== открылось =====
-- t настоящее время с начала сцены. Наезд, замок дрожит, раскалывается, створки распахиваются, камера возвращается к саням.
local AHEAD, LATEST = 1, 0.5 -- за сколько секунд езды до ворот начинается сцена, самое раннее и самое позднее
local CRACK, BURST, BACK, PACE = 0.42, 0.52, 1.05, 0.28
local Open = {}
Open.__index = Open

-- Замок уже висит на закрытых воротах, хозяин дремлет.
function GateFilm.await(index: number): Film
	local host = Gate.get(index)
	local lock = Gate.lock(host, true)
	lock.rig.model.Parent = host.rig.model -- сцена спасения прячет ворота вместе с замком
	local need = Zones.list[index].need
	lock:show(need, need, 1)
	lock:left(L.t("speed"))
	return setmetatable({ index = index, id = Zones.list[index].id, host = host, lock = lock, g = Zones.list[index].start, said = {}, t = -1, over = false }, Open)
end
Open.once = Film.once

-- Нет ли препятствий на ближайших studs: наезд прячет сани, и врезаться в это время было бы нечестно.
local SAFE = { coin = true, egg = true, power = true, rage = true, boost = true, mud = true, ramp = true, crack = true, cap = true }
local function free(s: Sim.State, reach: number): boolean
	if s.ghost > 1 then
		return true
	end
	for index = math.floor(s.d / Track.CHUNK), math.floor((s.d + reach) / Track.CHUNK) do
		for _, item in Sim.chunk(s, index) do
			if not SAFE[item.kind] and item.d + (if item.kind == "thin" then item.move or 0 else 0) > s.d - 6 and item.d < s.d + reach and not s.taken[item.id] then
				return false
			end
		end
	end
	return true
end

-- Возвращает, во сколько раз замедлить игру.
function Open.step(self: any, dt: number, s: Sim.State, party: any): number
	local host, lock = self.host, self.lock
	local gap = self.g - s.d - party.length
	if self.t < 0 then
		if gap > 700 then
			return 1
		end
		if gap < 330 and not self.said.wake then
			self.said.wake = true
			host:play("watch")
			lock:push(0.5, 0.25)
		end
		local v = math.max(s.v, 60)
		if gap < v * LATEST or gap < v * AHEAD and free(s, v * 0.75) then
			self.t = 0
			opened[self.index] = true
			Sound.play("near", 0.6, 1)
		end
	else
		self.t += dt
	end
	local t = self.t
	if t >= 0 and t < CRACK then
		-- Дрожит и трещит по середине.
		lock.gap = 0.9 * ease(t / CRACK)
		lock:push((math.random() - 0.5) * 34 * dt, (math.random() - 0.5) * 34 * dt)
	end
	if self:once("split", 0.1) then
		Sound.play("crack", 0.8)
	end
	if self:once("crack", CRACK) then
		lock:crack()
		local at = lock:at()
		Fx.burst(at, 34, { color = Color3.fromHex("FFE04A"), color2 = Color3.fromHex("FFFFFF"), size = 2.8, life = 0.9, speed = 60, gravity = 70 })
		Fx.burst(at, 16, { color = Color3.new(1, 1, 1), size = 7, life = 0.5, speed = 34, smoke = true })
		Alive.chips(at, -Path.frame(self.g).LookVector, 14)
		Fx.shake(1.2)
		Sound.play("smash", 0.9)
		host:play("glad")
		voice(self.id, true)
	end
	if self:once("doors", BURST) then
		host:burst()
		Fx.shake(1.4)
		Sound.play("crash", 0.8, 0.8)
		Sound.play("win")
	end
	if not lock.gone then
		lock:step(dt)
	end
	if t > BURST and gap < 6 and not self.said.party then
		self.said.party = true
		local c = Zones.list[self.index]
		for side = -1, 1, 2 do
			Fx.burst(Path.frame(self.g + 14, side * 22, 12), 32, { color = c.edge:Lerp(Color3.new(1, 1, 1), 0.3), color2 = Color3.fromHex("FFE04A"), size = 2.4, life = 1.1, speed = 46, gravity = 40 })
		end
	end
	if gap < -150 then
		self.over = true
	end
	return if t < 0 then 1 else PACE + (1 - PACE) * math.max(1 - ease(t / 0.12), ease((t - BACK + 0.12) / 0.25))
end

-- Камера. Наезд от 0 до 1: взгляд и угол обзора уходят к воротам. Нырок от 0 до 1: потом камера опускается к саням и проходит под аркой.
function Open.camera(self: any, s: Sim.State): (number, number)
	if self.t < 0 then
		return 0, 0
	end
	local cam = self.g - (s.d - 30) -- сколько камере до арки
	return ease(self.t / 0.2) * (1 - ease((self.t - BACK + 0.1) / 0.32)), ease((self.t - BACK + 0.1) / 0.4) * (1 - ease((-cam - 6) / 50))
end

function Open.finish(self: any)
	self.lock:destroy()
end

return GateFilm
