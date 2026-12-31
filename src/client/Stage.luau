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
local Relic = require(script.Parent.Relic)
local Dome = require(script.Parent.Dome)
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
-- Способности: у быка ram, stomp, mend, у кобры hoop, dash, molt, у трицератопса dome, reign, bloom. t: секунды сценки. Возвращает настроение зверя и скорость бега на месте.
-- Позу по телу (разлёт черепков, колесо, капюшон) ведёт Relic, тот же, что в заезде.
---------------------------------------------------------------------------
type Act = { long: number, start: ((any) -> ())?, step: (any, number, number) -> (string, number), stop: ((any) -> ())? }
local ACTS: { [string]: Act } = {}
local function hill(t: number, a: number, b: number, c: number, d: number): number
	return smooth((t - a) / (b - a)) * (1 - smooth((t - c) / (d - c)))
end
-- Повернуть зверя к точке: угол вокруг вертикали.
local function yaw(dir: Vector3): number
	return math.atan2(-dir.X, -dir.Z)
end
-- Что-то случилось один раз за сценку.
local function once(self: any, name: string, now: boolean): boolean
	if now and not self.did[name] then
		self.did[name] = true
		return true
	end
	return false
end
local AWAY = CF(0, -400, 0)

-- Бык сносит преграду: отскочил вглубь, разбежался прямо на игрока, удар рассыпает и преграду, и его самого, черепки слетаются обратно.
ACTS.ram = {
	long = 3,
	step = function(self: any, t: number): (string, number)
		local go = 0.45
		local hit, dir = go + self.relic.HIT, -self.back
		if once(self, "go", t >= go) then
			self.relic:act()
			say(self, "shatter_bull.call", 1, 0.5)
		end
		local off = smooth(t / 0.42)
		local rush = math.clamp((t - hit + 0.62) / 0.62, 0, 1) ^ 1.7 -- разбег копится и кончается ударом
		local z = 17 * off - 13 * rush - 4 * smooth((t - hit - 0.1) / 0.7) -- сколько от своего места вглубь
		local wall = self.walls[1]
		local up = spring((t - 0.12) / 0.35)
		wall:PivotTo(if t < hit then CF(self.back * (4 - self.nose - 0.8) + V3(0, -0.6 - (1 - up) * 8, 0)) * A(0, yaw(dir) + 0.3, 0) else AWAY)
		if once(self, "hit", t >= hit) then
			self.jolt = 1.5
			self:burst(self.back * (4 - self.nose) + V3(0, 3, 0), 22, 18)
			say(self, "smash", 0.9)
			say(self, "glass", 0.8, 0.6)
		end
		if once(self, "back", t >= hit + 0.95) then
			say(self, "tok", 1.5)
		end
		local turn = yaw(dir) * smooth(t / 0.3) * (1 - smooth((t - hit - 0.8) / 0.7))
		self.spot = CF(self.back * z + V3(0, 3.2 * sin(math.pi * math.clamp(t / 0.42, 0, 1)), 0)) * A(0, turn, 0)
		return if t < 0.42 then "air" elseif t > hit - 0.62 and t < hit + 0.1 then "run" else "idle", 60
	end,
	stop = function(self: any)
		self.walls[1]:PivotTo(AWAY)
	end,
}
-- Бык самый сильный: встал на дыбы и обрушился передними копытами. Из земли кругом вырастают кристаллы, черепки подпрыгивают.
ACTS.stomp = {
	long = 2.6,
	step = function(self: any, t: number): (string, number)
		local down = 0.92
		local rear = hill(t, 0.05, 0.6, down - 0.16, down)
		self.relic.rear = rear
		self.relic.scatter = 0.34 * hill(t, down, down + 0.1, down + 0.25, down + 0.75)
		local z = self.nose * 0.55
		self.spot = CF(0, -0.5 * hill(t, 0, 0.1, 0.1, 0.25), z) * A(0.62 * rear - 0.09 * hill(t, down, down + 0.06, down + 0.1, down + 0.4), 0, 0) * CF(0, 0, -z)
		if once(self, "down", t >= down) then
			self.jolt = 1.6
			self:burst(V3(0, 0.3, -z * 1.3), 18, 15)
			say(self, "smash", 0.6)
			say(self, "shatter_bull.big", 1, 0.6)
		end
		for i, p in self.flame do
			local n = (i - 1) // 15 -- три круга, дальние выше и позже
			local a = i % 15 / 15 * math.pi * 2 + n * 0.21
			local from = down + n * 0.07 + i % 4 * 0.015
			local on = spring((t - from) / 0.3) * (1 - smooth((t - down - 0.85 - n * 0.07) / 0.35))
			local front = math.max(0, V3(-sin(a), 0, -math.cos(a)):Dot(LOOK)) -- со стороны игрока низкие: ноги видно
			local high = (2 + n * 0.9 + i % 3 * 0.7) * (1 - 0.72 * front)
			p.Transparency = if on <= 0.03 then 1 else 0
			p.Size = V3(1.1, math.max(0.05, high * on), 1.1)
			p.CFrame = CF(0, -0.6, -z * 0.4) * A(0, a, 0) * CF(0, 0, -(5.6 + n * 1.9)) * A(-0.32, 0, 0) * CF(0, high * on * 0.5, 0)
		end
		return if t > down and t < down + 1.3 then "roar" else "idle", 0
	end,
	stop = function(self: any)
		self.relic.rear, self.relic.scatter = 0, 0
		for _, p in self.flame do
			p.Transparency = 1
		end
	end,
}
-- Бык сразу взрослый: собирается из черепков, с каждым щелчком крупнее. self.level: какой уровень сейчас показать.
local GROW = { { 0.55, 0.45 }, { 1, 0.62 }, { 1.45, 0.8 }, { 1.9, 1 } }
local function grow(self: any, t: number, each: (number) -> ()): number
	local size, level, last = 1 - 0.7 * smooth(t / 0.28), 1, 0
	for i, row in GROW do
		if t >= row[1] then
			local was = if i > 1 then GROW[i - 1][2] else 0.3
			size, level, last = was + (row[2] - was) * spring((t - row[1]) / 0.34), 1 + (self.pack.level - 1) * i / #GROW, row[1]
			if once(self, "grow" .. i, true) then
				each(i)
			end
		end
	end
	self:grown(size)
	self.level = math.floor(level)
	return if last > 0 then t - last else 9
end
local function grownStop(self: any)
	self:grown(1)
	self.level = nil
	self.relic.scatter, self.relic.flare, self.relic.rattle = 0, 0, 0
end
ACTS.mend = {
	long = 3.1,
	step = function(self: any, t: number): (string, number)
		if once(self, "break", t > 0.02) then
			self:burst(V3(0, TALL * 0.5, 0), 14, 14)
			say(self, "glass", 1, 0.6)
		end
		local since = grow(self, t, function(i)
			self.jolt = 0.2 + 0.2 * i
			self:burst(V3(0, TALL * GROW[i][2] * 0.4, 0), 4, 9)
			say(self, "tok", 0.8 + i * 0.16)
		end)
		-- Между щелчками черепки висят вокруг и дрожат, на щелчке встают на место.
		local apart = if t < GROW[1][1] then smooth(t / 0.25) else 0
		for i = 2, #GROW do
			apart = math.max(apart, hill(t, GROW[i][1] - 0.3, GROW[i][1] - 0.12, GROW[i][1] - 0.02, GROW[i][1] + 0.1) * (1 - i * 0.16))
		end
		self.relic.scatter = apart * 0.9
		return if t > 2 and since > 0.2 then "roar" else "idle", 0
	end,
	stop = grownStop,
}

-- Кобра катится колесом по кругу за своим местом и сносит две преграды, из них летят монеты. Круг вытянут вглубь: по бокам кнопки и цена.
local ROLL, OVER = 0.62, 2.5 -- когда поехала и когда вернулась на место
ACTS.hoop = {
	long = 3.7,
	start = function(self: any)
		self.relic:act(OVER - 0.35)
		say(self, "boost", 1.2)
	end,
	step = function(self: any, t: number): (string, number)
		local wide, deep = 3.1 * self.q, 9.5 * self.q
		local function way(a: number): Vector3
			return self.back * deep * (1 - math.cos(a)) - self.right * wide * sin(a)
		end
		local u = math.clamp((t - ROLL + 0.25) / (OVER - ROLL + 0.25), 0, 1)
		local lap = 2 * math.pi * (u * u * (3 - 2 * u) * 0.5 + u * 0.5)
		local ahead = self.back * deep * sin(lap) - self.right * wide * math.cos(lap)
		local turn = yaw(ahead)
		local on = smooth(t / 0.35) * (1 - smooth((t - OVER) / 0.5))
		if turn < 0 and lap > math.pi then
			turn += 2 * math.pi -- доворачивает в ту же сторону
		end
		self.spot = CF(way(lap)) * A(0, if t > OVER then (turn - 2 * math.pi) * on else turn * on, 0)
		self.v = (wide + deep) * math.pi / (OVER - ROLL + 0.25)
		for i, wall in self.walls do
			local at = 2 * math.pi * (0.1 + 0.34 * i)
			local hit = lap >= at
			wall:PivotTo(if hit then AWAY else CF(way(at) + V3(0, -0.6 - (1 - spring((t - 0.1 * i) / 0.35)) * 7, 0)) * A(0, at, 0))
			if once(self, "hit" .. i, hit) then
				self.jolt = 0.9
				self.paid[i] = t
				self:burst(way(at) + V3(0, 2.5, 0), 12, 14)
				say(self, "smash")
				say(self, "coin", 1.3 + i * 0.2)
			end
		end
		-- Монеты: из каждой преграды по пять, веером вверх и вниз на землю.
		for i, coin in self.coins do
			local wall = (i - 1) // 5 + 1
			local from = self.paid[wall]
			local age = if from then t - from else -1
			if age < 0 or age > 1.15 then
				coin:PivotTo(AWAY)
			else
				local a = i * 1.3 + wall
				local p = way(2 * math.pi * (0.1 + 0.34 * wall)) + V3(math.cos(a) * 7 * age, 3 + (19 + i % 3 * 3) * age - 22 * age * age, sin(a) * 7 * age) * self.q
				coin:PivotTo(CF(p) * A(0, age * 11 + i, 0))
			end
		end
		return "idle", 0
	end,
	stop = function(self: any)
		for _, list in { self.walls, self.coins } do
			for _, m in list do
				m:PivotTo(AWAY)
			end
		end
	end,
}
-- Кобра на рывке: прижалась, ветер бьёт полосами. Обычные кончаются, а у неё загорается ещё секунда.
ACTS.dash = {
	long = 3.2,
	step = function(self: any, t: number): (string, number)
		local on = hill(t, 0.1, 0.45, 2.55, 2.95)
		self.relic.dive = 0.62 * on
		self.relic.rattle = hill(t, 0, 0.1, 0.3, 0.45) + on * 0.3
		self.relic.flare = hill(t, 2.65, 2.85, 2.95, 3.2)
		if once(self, "go", t > 0.38) then
			self.jolt = 1
			say(self, "nitro")
			say(self, "hoop_cobra.big", 1, 0.6)
		end
		if once(self, "more", t > 1.55) then
			self.jolt = 1.2
			self:burst(V3(0, 1, 3), 12, 12)
			say(self, "nitro", 1.4)
		end
		local more = smooth((t - 1.55) / 0.12)
		local near = if LOOK.X > 0 then 1 else -1 -- со стороны игрока полосы идут по земле, тело не закрывают
		for i, p in self.flame do
			local live = if i % 2 == 0 then hill(t, 0.38, 0.5, 1.35, 1.55) else hill(t, 1.55, 1.65, 2.5, 2.7)
			local u = (t * (1.5 + i % 5 * 0.16) + i * 0.137) % 1
			local side = if i % 4 < 2 then 1 else -1
			p.Transparency = if live * hill(u, 0, 0.12, 0.75, 1) < 0.05 then 1 else 0
			local k = hill(u, 0, 0.12, 0.75, 1) * live * (1 + 0.45 * more)
			p.Size = V3(0.26 * k, 0.26 * k, (4 + i % 3 * 1.6) * k + 0.05) * self.q
			p.CFrame = CF(side * (4.6 + i % 7 * 1.1) * self.q, (if side == near then 0.2 + i % 3 * 0.4 else 0.4 + i % 6 * 1.3) * self.q, (-15 + 32 * u) * self.q)
		end
		self.spot = CF(self.right * 1.6 * self.q * on) * CF(0.55 * sin(t * 10) * on, 0, -2.6 * on - 1.7 * hill(t, 1.5, 1.68, 1.9, 2.5) + 0.8 * hill(t, 0, 0.2, 0.25, 0.42)) * A(0, 0.13 * math.cos(t * 10) * on, 0.05 * sin(t * 10) * on)
		return if on > 0.3 then "run" else "idle", 60 * on
	end,
	stop = function(self: any)
		self.relic.dive, self.relic.rattle, self.relic.flare = 0, 0, 0
		for _, p in self.flame do
			p.Transparency = 1
		end
	end,
}
-- Кобра растёт линьками: дрожит, старая чешуя слетает, капюшон раскрывается шире.
ACTS.molt = {
	long = 3.2,
	step = function(self: any, t: number): (string, number)
		grow(self, t, function(i)
			self.jolt = 0.2 + 0.2 * i
			self:burst(V3(0, TALL * GROW[i][2] * 0.5, 0), 6, 10)
			say(self, "tok", 0.7 + i * 0.2)
		end)
		local shake = 0
		for _, row in GROW do
			shake = math.max(shake, hill(t, row[1] - 0.26, row[1] - 0.14, row[1] - 0.02, row[1] + 0.03))
		end
		self.relic.rattle = math.max(shake, hill(t, 2, 2.1, 2.9, 3.1))
		self.relic.flare = hill(t, 1.95, 2.15, 2.6, 3)
		self.spot = CF(0.22 * sin(t * 62) * shake, 0, 0) * A(0, 0.05 * sin(t * 47) * shake, 0)
		return "idle", 0
	end,
	stop = grownStop,
}

-- Трицератопс накрывает сани: воротник вскинулся, дуги слетели с него и раскрылись, две преграды разбиваются о стенку. Боком к игроку: видно и зверя, и купол.
local WIDE = 0.36
local RISE, LEAVE = 0.55, 3.35 -- когда вскинул воротник и когда купол сложился
ACTS.dome = {
	long = 4.2,
	start = function(self: any)
		if not self.sled then
			self.sled = Rig.static("sled_husky", 5.4 * WIDE * self.q, AWAY, nil, self.view)
			self.dome = Dome.new(self.view, true, WIDE * self.q)
			self.dome.solid = 1
		end
	end,
	step = function(self: any, t: number, dt: number): (string, number)
		local q = self.q
		local seat = self.right * 0.7 * q - self.back * 1.5 * q -- сани перед зверем: сам он отошёл назад и смотрит поверх купола
		local ahead = -self.right
		local site = CF(seat) * A(0, yaw(ahead) + 0.28, 0)
		local up = spring(t / 0.4) * (1 - smooth((t - 3.85) / 0.3))
		self.sled:PivotTo(if up > 0.02 then site * CF(0, -5 * q * (1 - up), 0) else AWAY)
		if once(self, "act", t >= RISE) then
			self.relic:act()
			say(self, "prism_ceratops.call", 1, 0.6)
			say(self, "whip", 0.9)
		end
		local left = if t < RISE then 0 elseif t < RISE + 1.6 then Dome.LONG - (t - RISE) else math.max(0, LEAVE - t) -- середина пропущена: в игре он стоит дольше
		self.relic.held = left
		local wide = Dome.SIZE.Z * WIDE * q
		for i, wall in self.walls do
			local hit = 0.95 + 0.75 * i
			local far = wide + 1.6 * q + math.max(0, hit - t) * 26 * q
			local on = t > hit - 0.8 and t < hit
			wall:PivotTo(if on then CF(seat + ahead * far + V3(0, -0.4, 0)) * A(0, i * 1.7, 0) else AWAY)
			if once(self, "hit" .. i, t >= hit) then
				self.jolt = 0.9
				self.paid[i] = t
				self.dome:blast()
				self:burst(seat + ahead * wide + V3(0, 2.5 * q, 0), 12, 14)
				say(self, "glass", 1.2)
				say(self, "coin", 1.3 + i * 0.2)
			end
		end
		for i, coin in self.coins do
			local wall = (i - 1) // 5 + 1
			local from = self.paid[wall]
			local age = if from then t - from else -1
			if age < 0 or age > 1.05 then
				coin:PivotTo(AWAY)
			else
				local a = i * 1.3 + wall
				local p = seat + ahead * wide + V3(math.cos(a) * 3.5 * age, 1.5 + (9 + i % 3 * 2) * age - 13 * age * age, sin(a) * 3.5 * age) * q
				coin:PivotTo(CF(p) * A(0, age * 11 + i, 0))
			end
		end
		self.dome:update(dt, left, site, self.relic:crown())
		local off = smooth(t / 0.4) * (1 - smooth((t - 3.7) / 0.45))
		self.pan = V3(0, -0.11 * q * 15 * off, 0) -- камера ниже: купол встаёт над вещами набора
		self.spot = CF((self.back * 9 - self.right * 0.6) * q * off) * CF(0, 0.5 * math.abs(sin(off * math.pi * 3)), 0)
		return "idle", 0
	end,
	stop = function(self: any)
		self.relic.held = 0
		self.pan = nil
		self.sled:PivotTo(AWAY)
		self.dome:hide()
		for _, list in { self.walls, self.coins } do
			for _, m in list do
				m:PivotTo(AWAY)
			end
		end
	end,
}
-- Самый сильный: привстал, ударил передними, и за спиной дугами поднялась радуга.
local HUES = { "FF4058", "FF8A1F", "FFD21F", "3FD04A", "18C8C0", "2F86FF", "8A4BFF" }
ACTS.reign = {
	long = 3.1,
	start = function(self: any)
		if not self.bow then
			self.bow = {}
			for i, hue in HUES do
				local model = Rig.static("dome_rib", nil, AWAY, nil, self.view)
				local p: any = model:FindFirstChildWhichIsA("BasePart")
				if p:IsA("MeshPart") then
					p.TextureID = ""
				end
				p.Color, p.Material = hex(HUES[#HUES + 1 - i]), Enum.Material.SmoothPlastic
				self.bow[i] = p
			end
		end
	end,
	step = function(self: any, t: number): (string, number)
		local down = 0.86
		local rear = hill(t, 0.05, 0.55, down - 0.14, down)
		self.relic.rear = rear
		self.relic.shut = hill(t, 0.02, 0.4, down - 0.05, down + 0.16)
		self.relic.flare = hill(t, down, down + 0.15, down + 1.4, down + 1.9)
		local z = self.nose * 0.5
		self.spot = CF(0, -0.4 * hill(t, 0, 0.1, 0.1, 0.25), z) * A(0.44 * rear - 0.08 * hill(t, down, down + 0.06, down + 0.1, down + 0.4), 0, 0) * CF(0, 0, -z)
		if once(self, "down", t >= down) then
			self.jolt = 1.5
			self:burst(V3(0, 0.3, -z * 1.3), 18, 15)
			say(self, "smash", 0.6)
			say(self, "prism_ceratops.big", 1, 0.7)
			say(self, "glass", 0.7, 0.6)
		end
		local site = CF(self.back * 5 * self.q) * A(0, yaw(self.back), 0)
		for i, p in self.bow do -- дуги растут от земли, малая первой
			local on = spring((t - down - 0.03 - 0.015 * i) / 0.34) * (1 - smooth((t - 2.3 - 0.015 * i) / 0.3))
			if on > 0.03 then
				local r = TALL * (0.74 + 0.062 * i) * self.q * on
				p.Size = V3(r * 2, r, 1.2 * self.q)
				p.CFrame = site * CF(0, r * 0.5, 0)
			else
				p.CFrame = AWAY
			end
		end
		return if t > down and t < down + 1.2 then "roar" else "idle", 0
	end,
	stop = function(self: any)
		self.relic.rear, self.relic.shut, self.relic.flare = 0, 0, 0
		for _, p in self.bow do
			p.CFrame = AWAY
		end
	end,
}
-- Сразу взрослый: растёт толчками, и с каждым воротник раскрывается шире, как цветок.
ACTS.bloom = {
	long = 3.1,
	step = function(self: any, t: number): (string, number)
		local since = grow(self, t, function(i)
			self.jolt = 0.2 + 0.2 * i
			self:burst(V3(0, TALL * GROW[i][2] * 0.6, 0), 5, 10)
			say(self, "tok", 0.8 + i * 0.18)
		end)
		local open = 0
		for i, row in GROW do
			open += (if i == #GROW then 0.46 else 0.18) * smooth((t - row[1]) / 0.16)
		end
		self.relic.shut = smooth(t / 0.25) * (1 - open)
		self.relic.flare = hill(t, 1.95, 2.1, 2.6, 3)
		self.relic.rattle = 0.5 * hill(t, 1.6, 1.75, 1.85, 1.95)
		if once(self, "full", t > GROW[#GROW][1]) then
			say(self, "prism_ceratops.call", 1, 0.6)
		end
		return if t > 2 and since > 0.2 then "roar" else "idle", 0
	end,
	stop = function(self: any)
		grownStop(self)
		self.relic.shut = 0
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
	local self: any = setmetatable({ view = view, pack = pack, still = o.still == true, t = 0, clock = 0, size = 1, jolt = 0, embers = {}, chips = {}, flame = {}, walls = {}, coins = {}, did = {}, paid = {}, act = nil }, Stage)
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
	for _, row in { { "a", 15, 24, 20, 2 }, { "b", 11, 19, 6, 4 }, { "o1", 6, 15, 12, 2.4 }, { "c", 15, 40, 30, 1 }, { "bit1", 2.4, 9, -4, 1 } } :: { { any } } do
		local id = `{world}_{row[1]}`
		if Rig.known(id) then
			local at = CF(row[3] * q, -1.55, row[4] * q)
			Rig.static(id, row[2] * q, at * A(0, row[5], 0), nil, box)
			disc(box, at * CF(1.2 * q, 0.02, -1 * q), row[2] * 0.42 * q, 0.08, ground:Lerp(Ui.INK, 0.35))
		end
	end
	self.shade = disc(view, CF(0, -0.52, 0), TALL * 0.4, 0.1, Ui.INK)
	self.shade.Transparency = 0.62

	-- Вещи сценок: светлые полосы, осколки, преграды этого мира и монеты.
	local one, two = hex(pack.trail[1]), hex(pack.trail[2])
	local function hidden(p: BasePart): BasePart
		p.Transparency = 1
		return p
	end
	for i = 1, if o.still then 0 else 2 do
		self.walls[i] = Rig.static(`{world}_o1`, 7, AWAY, nil, view)
	end
	for i = 1, if o.still then 0 else 10 do
		self.coins[i] = Rig.static("coin", (if pack.pet == "prism_ceratops" then 1.4 else 2.1) * q, AWAY, nil, view)
	end
	for i = 1, if o.still then 0 else 45 do
		self.flame[i] = hidden(Make.shard(V3(2, 3, 2.6), CF(), if i % 3 == 0 then two else one, view, true))
	end
	for i = 1, if o.still then 0 else 26 do
		self.chips[i] = { p = hidden(Make.shard(V3(0.6, 0.9, 0.6) * (0.6 + i % 4 * 0.25), CF(), if i % 3 == 0 then Ui.WHITE elseif i % 3 == 1 then one else two, view, true)), life = 0, at = Vector3.zero, v = Vector3.zero }
	end
	for i = 1, if o.still then 7 else 16 do
		self.embers[i] = { p = Make.shard(V3(0.34, 0.5, 0.34) * (0.7 + i % 4 * 0.25) * q, CF(), if i % 3 == 0 then Ui.WHITE else one, view, true), x = sin(i * 2.4) * 17 * q, z = math.cos(i * 1.7) * 9 * q, y = i / 14 % 1, v = 0.05 + i % 5 * 0.012 }
	end
	self.q = q
	self.nose = rig.size.Z * 0.5 -- от середины зверя до морды
	self.relic = Relic.new(rig, {
		root = view,
		burst = function(at: CFrame, n: number, b: any)
			self:burst(at.Position, math.ceil(n / 3), b.speed * 0.45)
		end,
	})
	if self.relic and o.still then
		self.relic.nod = 1
	end
	for _ = 1, 24 do
		if o.still and self.relic then
			self.relic:before(1 / 30, 0) -- картинка в магазине сразу в позе: воротник уже раскрыт
		end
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
	table.clear(self.did)
	table.clear(self.paid)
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
	self.spot, self.v = nil, nil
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
		if self.relic and self.pack.pet == "prism_ceratops" then -- воротник к зрителю: радость задрала бы голову, и веер был бы виден с ребра
			self.relic.flare = hill(t % 6, 0, 0.3, 1.3, 1.8)
			at *= A(0, 0.2, 0)
		else
			mood = if t % 6 < 1.7 then "joy" else "idle"
		end
	end
	local relic = self.relic
	if relic then
		relic:before(dt, pace)
	end
	Animator.step(rig, dt, at, mood :: any, pace)
	if relic then
		relic:after(dt, at, self.v or pace)
	end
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
	cam.CFrame = self.lens * CF(self.pan or Vector3.zero) * CF(sin(t * 0.55) * sway, sin(t * 0.4) * 0.25 * sway + sin(t * 60) * 0.35 * self.jolt, -0.6 * self.jolt)
end

function Stage.destroy(self: any)
	if self.dome then
		self.dome:destroy()
	end
	if self.relic then
		self.relic:destroy()
	end
	self.rig:destroy()
	self.view:Destroy()
end

return Stage
