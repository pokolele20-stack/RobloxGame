--!strict
-- После падения йети: сани вылетают из снежного облака, через ворота в лагерь, разворот, сугроб. Яйцо выкатывается к гнезду, звери обнюхивают его и игрока.
local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local Plots = require(Shared:WaitForChild("Plots"))
local Env = require(script.Parent.Env)
local Rig = require(script.Parent.Rig)
local Make = require(script.Parent.Make)
local Animator = require(script.Parent.Animator)
local Double = require(script.Parent.Double)
local Fx = require(script.Parent.Fx)
local Sound = require(script.Parent.Sound)
local Camp = require(script.Parent.CampView)
local Kit = require(script.Parent.IntroKit)
local Story = require(script.Parent.IntroStory)

local Home = {}
local V3, CF, A = Vector3.new, CFrame.new, CFrame.Angles
local sin, cos, pi, clamp, max = math.sin, math.cos, math.pi, math.clamp, math.max
local ease, flat, mix = Kit.ease, Kit.flat, Kit.mix
local G = 100
local TOP, FOOT, HIGH = -262, -205, 19 -- скат, по которому съезжают
local DECK = 0.8 -- настил площадки

local SIT = flat({ hip = { 1.5, 1.3 }, knee = { 1.35, 1.15 }, arm = { 1.7, 1.7 }, folds = { 0.5, 0.5 }, wide = { 0.4, 0.4 }, lean = 0.25, neck = 0.1 })
local THROWN = flat({ hip = { 1.7, 1.4 }, knee = { 1, 0.8 }, arm = { 2.2, 2 }, folds = { 0.2, 0.2 }, wide = { 0.5, 0.5 }, lean = 0.7, neck = -0.2 })
local CROUCH = flat({ hip = { 1.4, 1.1 }, knee = { 1.9, 1.7 }, arm = { -0.5, -0.5 }, folds = { 0.5, 0.5 }, wide = { 0.35, 0.35 }, lean = 0.5, neck = 0.3 })
local LEAPS = flat({ hip = { 1.1, -0.3 }, knee = { 0.9, 0.8 }, arm = { 0.9, 1.7 }, folds = { 0.5, 0.5 }, wide = { 0.8, 0.8 }, lean = 0.1, neck = 0.1 })
local STAND = flat({ hip = { 0.05, 0.02 }, knee = { 0.08, 0.06 }, arm = { 0.05, 0.05 }, folds = { 0.25, 0.25 }, wide = { 0.16, 0.16 }, lean = 0.02, neck = 0.1 })
local STOOP = flat({ hip = { 0.35, 0.3 }, knee = { 0.6, 0.5 }, arm = { 0.6, 0.9 }, folds = { 0.4, 0.3 }, wide = { 0.2, 0.2 }, lean = 0.35, neck = 0.35 })

export type Home = any
-- o: party (сани без упряжки), who, dress, plot (номер площадки).
function Home.new(o: any): Home
	local folder = Instance.new("Folder")
	folder.Name, folder.Parent = "Home", Rig.root
	local side = Plots.side(o.plot)
	local nest = Plots.frame(o.plot) * CF(side * 7, DECK, -26)
	local stop = V3(side * 11, 0, nest.Z - 15)
	-- Скат: широкая снежная горка на дороге.
	local long = math.sqrt(HIGH ^ 2 + (FOOT - TOP) ^ 2)
	local tilt = math.atan(HIGH / (FOOT - TOP))
	Make.part(V3(58, 6, long + 6), CF(0, HIGH / 2 + 0.35, (TOP + FOOT) / 2) * A(tilt, 0, 0) * CF(0, -3, 0), Color3.fromHex("DDEAF6"), folder)
	for i = -1, 1, 2 do
		Make.part(V3(4, 7, long + 5), CF(i * 29, HIGH / 2 + 1, (TOP + FOOT) / 2) * A(tilt, 0, 0) * CF(0, -3, 0), Color3.fromHex("FFFFFF"), folder)
	end
	Make.part(V3(66, HIGH + 1, 40), CF(0, HIGH / 2 - 0.1, TOP - 22), Color3.fromHex("DDEAF6"), folder)
	for i = 1, 10 do
		local z = TOP - 8 + i * 6.6
		Rig.static(if i % 3 == 0 then "den_rock" else "snow_a", if i % 3 == 0 then 13 else 20 + i % 4 * 3, CF((i % 2 * 2 - 1) * (37 + i * 7 % 5 * 2), -2 + max(0, (FOOT - z) / (FOOT - TOP)) * 8, z) * A(0, i * 1.7, 0), nil, folder)
	end
	-- Сугроб, в который они въезжают задком.
	local drift = {}
	local dice = Random.new(7)
	for i, s in { { 0.5, 7.4, 8 }, { -5.4, 6.2, 7 }, { 6, 6, 6.6 }, { 2.8, 10.5, 9 }, { -3.8, 10.5, 8 }, { -4.2, 2.6, 4 }, { 4.6, 2.2, 3.6 } } do
		drift[i] = Rig.static(if i % 2 == 0 then "clod_b" else "clod_a", s[3], CF(stop + V3(s[1], -s[3] * 0.42, s[2])) * A(0, dice:NextNumber() * 6, 0), nil, folder)
	end
	local bits = {}
	for i = 1, 22 do
		bits[i] = { rig = Rig.new(if i % 2 == 0 then "clod_a" else "clod_b", dice:NextNumber(0.5, 2)), v = V3(dice:NextNumber(-20, 20), dice:NextNumber(14, 38), dice:NextNumber(-6, 24)), spin = dice:NextUnitVector() }
	end
	local pets = Camp.crew()
	local lies = {}
	for i, m in drift do
		lies[i] = m:GetPivot()
	end
	local egg = o.party.loot or Rig.new("egg_snow", Story.EGG)
	o.party.loot = nil
	for _, line in o.party.lines do
		line.Transparency = 1
	end
	local far = stop.Z - TOP
	local self = {
		party = o.party, who = o.who, dress = o.dress, folder = folder, side = side, nest = nest, stop = stop, far = far, roll = 1.5 + far / 195, t = 0, egg = egg, r = egg.size.X * 0.46, h = egg.size.Y,
		bits = bits, pets = pets, drift = drift, lies = lies, heard = {}, stand = CFrame.identity, deck = {}, gone = 0,
	}
	for i, p in pets do
		self.deck[i] = p.rig.deck
	end
	-- Путь яйца: { длительность, откуда, куда, полёт }.
	local to = nest.Position
	local start = V3(stop.X, 5.2, stop.Z)
	local flatway = (to - start) * V3(1, 0, 1)
	local dir = flatway.Unit
	local across = V3(-dir.Z, 0, dir.X) * -side
	local a = start + dir * 10 * V3(1, 0, 1)
	a = V3(a.X, 0.35, a.Z)
	local b = V3(to.X, 0, to.Z) - dir * 12.5
	local c = V3(to.X, DECK, to.Z) - dir * 5.6
	local e = c + across * 2.6 - dir * 0.4
	self.dir = dir
	self.path = { { 0.6, start, a, true }, { 0.52, a, b, true }, { 0.36, b, c, true }, { 0.62, c, e, false } }
	self.turns = math.max(1, math.floor(((c - start).Magnitude + 2.6) / (2 * pi * self.r) + 0.5)) * 2 * pi
	self.after = 0.6 + 0.52 + 0.36 + 0.62
	self.drop = self.after + 0.75 -- покрутилось и прыгает в гнездо
	self.set = self.drop + 0.5
	-- Где встанет игрок: перед гнездом, лицом к нему.
	self.spot = V3(side * 36.4, DECK, to.Z - 6.2)
	return self
end

local function cue(self: Home, key: any, name: string, pitch: number, loud: number, shake: number?)
	if not self.heard[key] then
		self.heard[key] = true
		Sound.play(name, pitch, loud)
		if shake then
			Fx.shake(shake)
		end
	end
end

-- Сани: место и поворот.
local function sledAt(self: Home, t: number): CFrame
	local u = clamp(t / self.roll, 0, 1)
	local z = TOP + self.far * (1 - (1 - u) ^ 1.6)
	local left = self.stop.Z - z
	local x = self.stop.X * ease(1 - left / 80)
	local y = max(0, (FOOT - z) / (FOOT - TOP)) * HIGH
	local nose = -math.atan(HIGH / (FOOT - TOP)) * (1 - ease((z - FOOT + 4) / 12))
	-- С подножия подскакивают.
	local hop = clamp((z - FOOT) / 24, 0, 1)
	y += 0.45 + 4 * 1.4 * hop * (1 - hop)
	local spin = self.side * (pi * 0.9) * ease(1 - left / 62)
	local skid = sin(pi * clamp(1 - left / 62, 0, 1))
	local hit = t - self.roll -- въехали: качнулись и осели
	local rock = if hit > 0 then math.exp(-hit * 4) * sin(hit * 15) else 0
	return CF(x, y, z) * A(0, pi + spin, 0) * A(nose + 0.16 * rock + 0.1 * ease(hit / 0.2), 0, self.side * -0.16 * skid + 0.05 * rock)
end

-- Яйцо: низ, поворот, на полу ли.
local function eggAt(self: Home, t: number): CFrame
	local r, tall = self.r, self.h / 2
	local gone = 0
	local place = self.path[4][3]
	local turn = self.turns
	local all = 0
	for _, p in self.path do
		all += ((p[3] - p[2]) * V3(1, 0, 1)).Magnitude
	end
	local walked = 0
	local at: Vector3? = nil
	for _, p in self.path do
		local long = ((p[3] - p[2]) * V3(1, 0, 1)).Magnitude
		if not at then
			if t < gone + p[1] then
				local u = max(0, t - gone) / p[1]
				local k = if p[4] then u else 1 - (1 - u) ^ 2
				at = p[2]:Lerp(p[3], k) + (if p[4] then V3(0, G / 2 * p[1] ^ 2 * u * (1 - u), 0) else Vector3.zero)
				turn = self.turns * (walked + long * k) / all
				place = at
			end
			walked += long
			gone += p[1]
		end
	end
	local axis = Vector3.yAxis:Cross(self.dir)
	local lift = math.sqrt((tall * cos(turn)) ^ 2 + (r * sin(turn)) ^ 2) -- на сколько середина выше пола
	local base = CF(place + V3(0, lift, 0)) * CFrame.fromAxisAngle(axis, turn)
	local on = t - self.after
	if on > 0 then
		-- Встало и крутится, как монетка: наклон ходит по кругу и гаснет.
		local wob = 0.34 * ease(on / 0.16) * (1 - ease(on / 0.75))
		local a = on * 11
		base = CF(place) * CFrame.fromAxisAngle(V3(cos(a), 0, sin(a)), wob) * A(0, 4 * pi * ease(on / 0.8) * 0.5, 0) * CF(0, tall, 0)
		local jump = t - self.drop
		if jump > 0 then
			local u = clamp(jump / 0.5, 0, 1)
			local goal = self.nest * CF(0, 1.2, 0)
			local p = place:Lerp(goal.Position, u) + V3(0, G / 2 * 0.25 * u * (1 - u), 0)
			local yaw = CF(place):Inverse() * CF(place) * A(0, 2 * pi, 0)
			base = CF(p) * yaw.Rotation:Lerp(goal.Rotation, ease(u)) * A(0.25 * sin(2 * pi * u), 0, 0) * CF(0, tall, 0)
			if jump > 0.5 then
				base = goal * A(0.12 * math.exp(-(jump - 0.5) * 6) * sin((jump - 0.5) * 18), 0, 0) * CF(0, tall, 0)
			end
		end
	end
	return base * CF(0, -tall, 0)
end

-- Звери с площадки: сбегают с дорожек в обход гнёзд. Один нюхает яйцо, другой игрока.
local function petsAt(self: Home, t: number, dt: number)
	local egg = self.path[4][3]
	for i, p in self.pets do
		if i > 2 then
			break
		end
		local size = p.rig.size.Z / 2
		local from = V3(p.at.X, DECK, p.at.Z)
		local mid = V3(self.nest.X + self.side * 5.8, DECK, self.nest.Z - 4.6) -- за гнездом, гнездо и яйцо из кадра не закрывают
		local spot = if i == 1 then egg + V3(self.side * (2.5 + size), 0, 1) else self.spot + V3(self.side * (0.9 + size), 0, -1.6)
		local a, b = (mid - from).Magnitude, (spot - mid).Magnitude
		local speed = 24
		local need = (a + b) / speed
		local u = t - (if i == 1 then 0.75 else self.drop + 0.35 - need) -- второй подбегает, когда яйцо освободило место
		if u < 0 then
			Animator.step(p.rig, dt, p.at, "run", math.clamp(p.rig.height * 2, 12, 24))
			continue
		end
		p.rig.deck = nil
		local function along(w: number): Vector3
			local far = clamp(w / need, 0, 1) * (a + b)
			return if far < a then from:Lerp(mid, far / a) else mid:Lerp(spot, (far - a) / b)
		end
		local at: CFrame
		local mood, pace = "run", speed
		local dir = along(math.min(u, need - 0.05) + 0.16) - along(math.min(u, need - 0.05) - 0.16) -- поворачивает дугой
		local way = CFrame.lookAt(Vector3.zero, dir).Rotation
		if u < need then
			local hop = max(0, 1 - u / 0.28)
			at = CF(along(u) + V3(0, (p.at.Y - DECK) * hop + 4 * 1.2 * hop * (1 - hop), 0)) * p.at.Rotation:Lerp(way, ease(u / 0.22))
		else
			mood, pace = "idle", 0
			local w = u - need
			local nose = 0.5 - 0.5 * cos(w * 5)
			local face = if i == 2 then self.spot elseif t > self.drop then self.nest.Position else egg
			at = CF(spot) * way:Lerp(CFrame.lookAt(spot, V3(face.X, spot.Y, face.Z)).Rotation, ease(w / 0.25)) * CF(0, 0, -0.45 * nose)
			p.rig.anim.crouch = 0.35 * nose
			if i == 2 then
				cue(self, "sniff", "peep", 1.2, 0.7)
				self.friend = p
			end
		end
		p.last = at
		Animator.step(p.rig, dt, at, mood, pace)
	end
end

local JUMP, FLY = 0.42, 0.74 -- выпрыгнул из саней; сколько летит через обочину
local function heroAt(self: Home, t: number, sled: CFrame, dt: number)
	local d = self.who
	if not d then
		return
	end
	local seat = sled * CF(self.party.seat)
	local root: CFrame, shape: any
	local holds: any = {}
	local over = V3(self.side * 27.2, 0, self.stop.Z + 4) -- за обочиной
	local flies = seat.Position + V3(0, 1.6, 0)
	local wind = Vector3.zero
	local sink = if d.joints.Waist then 1 else 0 -- у R6 колен нет, присесть он не может
	if t < JUMP then
		local hit = ease(t / 0.1) * (1 - ease((t - 0.16) / 0.2))
		shape = mix(mix(SIT, THROWN, hit), CROUCH, ease((t - 0.18) / 0.22))
		root = seat * CF(0, 1.6 + 0.5 * hit, -0.7 * hit) * A(-0.4 * hit, 0, 0)
		wind = -sled.LookVector
		self.off = root
	else
		local u = (t - JUMP) / FLY
		local face = CFrame.lookAt(Vector3.zero, (over - flies) * V3(1, 0, 1)).Rotation
		if u < 1 then
			local from = self.off.Position
			local land = over + V3(0, d.stand - 0.3 * sink, 0)
			root = CF(from:Lerp(land, u) + V3(0, G / 2 * FLY ^ 2 * u * (1 - u), 0)) * self.off.Rotation:Lerp(face, ease(u / 0.6))
			shape = mix(mix(CROUCH, LEAPS, ease(u / 0.35)), CROUCH, 0.5 * ease((u - 0.7) / 0.3))
			wind = (from - land).Unit
		else
			-- Добегает до яйца, поднимается на настил и встаёт.
			local go = t - JUMP - FLY
			local far = (self.spot - over) * V3(1, 0, 1)
			local need = far.Magnitude / 13
			local k = clamp(go / need, 0, 1)
			k = k + 0.18 * sin(pi * k) * (1 - k)
			local at = over + far * k
			local floor = DECK * ease((math.abs(at.X) - 31.4) / 1.6)
			local dir = CFrame.lookAt(Vector3.zero, far).Rotation
			local look = self.egg.root and (self.egg.root.Position - self.spot) * V3(1, 0, 1) or far
			local stop = ease((k - 0.75) / 0.25)
			local face2 = dir:Lerp(CFrame.lookAt(Vector3.zero, look).Rotation, stop)
			local run = flat(Double.run(far.Magnitude * k / 13))
			shape = mix(mix(mix(LEAPS, CROUCH, 0.5), run, ease(go / 0.22)), STAND, stop)
			local calm = sin(t * 2.6)
			local near = 0
			if self.friend then
				self.pat = (self.pat or 0) + dt
				near = ease(self.pat / 0.4) * (1 - ease((self.pat - 1.3) / 0.4))
			end
			shape = mix(shape, STOOP, 0.85 * near)
			root = CF(at.X, floor + d.stand - sink * (0.12 * (1 - stop) + 0.18 * (1 - ease(go / 0.2)) + 0.3 * near) + 0.15 * sin(pi * stop) + 0.03 * calm * stop, at.Z) * face2 * A(0.03 * sin(t * 1.7) * stop, 0, 0)
			if near > 0 then
				local p = self.friend
				local head = if p.rig.nodes and p.rig.nodes.Head then p.rig:node("Head").Position else p.last.Position + V3(0, p.rig.size.Y * 0.8, 0)
				local reach = head + V3(0, p.rig.size.Y * 0.2, 0)
				local palm = (root * V3(1.1, 0.8, 0))
				reach = palm + (reach - palm).Unit * math.min((reach - palm).Magnitude, 2)
				holds.RH = { reach + V3(0.12 * sin(self.pat * 11), 0, 0), nil, nil, near }
			end
			if stop > 0.6 then
				for i, name in { "LF", "RF" } do
					holds[name] = { CF(self.spot) * face2 * V3((i * 2 - 3) * 0.5, 0, 0), Vector3.yAxis, nil, ease((stop - 0.6) / 0.4) }
				end
			end
		end
	end
	Kit.hero(d, shape, root, holds)
	self.stand = root
	if self.dress then
		local tip = root * V3(0.3, -0.2, 0.8) + wind * 2.6
		Kit.wear(self.dress, d, tip, V3(0, -0.1, 0), nil, 0.2 * wind.Magnitude)
	end
end

-- Ставит всё. Возвращает true, когда яйцо в гнезде и камера уже за плечом игрока.
function Home.step(self: Home, dt: number): boolean
	self.t += dt
	local t = self.t
	local on = t - self.roll
	local sled = sledAt(self, t)
	local party = self.party
	party.frame = sled
	party.sled:place(sled)
	party.holder.CFrame = sled * CF(0, 0.4, party.sled.size.Z / 2)
	party.snow.Enabled = on < 0
	Home.white = 1 - ease((t - 0.1) / 0.5)
	-- Яйцо сидит в санях, на ударе вылетает.
	local seat = sled * CF(party.seat) * CF(0, 1, -2.1)
	if on <= 0 then
		self.egg:place(seat)
		self.path[1][2] = seat.Position
	else
		local at = eggAt(self, on)
		self.egg:place(at * CFrame.identity:Lerp((CF(self.path[1][2]):Inverse() * seat).Rotation, 1 - ease(on / 0.25)))
	end
	petsAt(self, on, dt)
	heroAt(self, on, sled, dt)
	for _, b in self.bits do
		local s = on - 0.02
		b.rig:place(if s > 0 and s < 1.4 then CF(self.stop + V3(0, 1.5, 4) + b.v * s - V3(0, G / 2 * s * s, 0)) * CFrame.fromAxisAngle(b.spin, s * 8) else CF(0, -300, 0))
	end
	-- Звуки.
	if on > -0.75 then
		cue(self, "skid", "snow_out", 1.1, 0.9)
	end
	if on > 0 then
		cue(self, "hit", "snow_hit", 0.6, 1, 1.6)
		cue(self, "pop", "boing", 1, 0.8)
	end
	if on > 0.6 then
		cue(self, "b1", "boing", 1.15, 0.6)
	end
	if on > 1.12 then
		cue(self, "b2", "boing", 1.3, 0.5)
	end
	if on > self.drop then
		cue(self, "b3", "boing", 1.5, 0.6)
	end
	if on > self.set then
		if not self.heard.win then
			Fx.burst(self.nest * CF(0, 3, 0), 26, { color = Color3.fromHex("FFE04A"), color2 = Color3.fromHex("9FF0FF"), size = 1.4, life = 0.9, speed = 22, gravity = 30 })
		end
		cue(self, "win", "win", 1, 0.8)
	end

	-- Камера: пятится перед санями через ворота, пропускает их, идёт за яйцом и встаёт за игроком.
	local s = self.side
	local egg: Vector3 = self.egg.root and self.egg.root.Position or seat.Position
	local lead = ease(t / 1.6)
	local eye: Vector3, aim: Vector3 = sled.Position + V3(-s * (7 + 7 * lead), 3.6 + 2 * lead, 23 - 7 * lead), sled.Position + V3(0, 3.4, -2)
	local rest, there = self.stop + V3(-s * 17, 8.5, -11), self.stop + V3(s * 7, 2.6, 3)
	local k = ease((on + 1.15) / 1.15)
	eye = eye:Lerp(rest, k)
	aim = aim:Lerp(there, k)
	local k2 = ease((on - 0.45) / 1.1)
	eye = eye:Lerp(self.nest.Position + V3(-s * 14.5, 6, 0.5), k2) + V3(0, 9 * sin(pi * k2), 0) -- над санями
	aim = aim:Lerp(egg:Lerp(self.nest.Position, ease((on - 1) / 0.8)) + V3(0, 1.6, 0), k2)
	local k3 = ease((on - self.set - 0.1) / 1)
	local head = self.stand.Position + V3(0, 1.5, 0)
	local look = A(0, -s * 0.5, 0) * ((self.nest.Position - self.spot) * V3(1, 0, 1)).Unit -- гнездо сбоку от игрока, а не за ним
	eye = eye:Lerp(head - (look - V3(0, 0.36, 0)).Unit * 12.5, k3)
	aim = aim:Lerp(head, k3)
	Kit.camera(eye, aim, 62 + 8 * k3, t, 1 - k3)
	return on > self.set + 1.15
end

-- Игрок уже ходит сам: звери бегут на дорожки, сани оседают в снег.
function Home.tail(self: Home, dt: number): boolean
	self.gone += dt
	local t = self.gone
	local busy = false
	for i, p in self.pets do
		if i > 2 or not p.last then
			continue
		end
		local w = t - 0.9 - 0.4 * i
		local from: CFrame = p.last
		local far = (p.at.Position - from.Position) * V3(1, 0, 1)
		local need = far.Magnitude / 20
		if w < 0 then
			busy = true
			Animator.step(p.rig, dt, from, "idle", 0)
		elseif w < need then
			busy = true
			local k = w / need
			local hop = clamp((w - need + 0.3) / 0.3, 0, 1)
			local y = DECK + (p.at.Y - DECK) * hop + 4 * 1.4 * hop * (1 - hop)
			local pos = from.Position + far * k
			Animator.step(p.rig, dt, CF(pos.X, y, pos.Z) * from.Rotation:Lerp(CFrame.lookAt(Vector3.zero, far).Rotation, ease(w / 0.2)):Lerp(p.at.Rotation, hop), "run", 20)
		elseif p.last then
			p.last = nil
			p.rig.deck = self.deck[i]
			p.free = nil
		end
	end
	local sink = ease((t - 3) / 2) * 9
	if sink > 0 then
		self.party.sled:place(CF(0, -sink, 0) * self.party.frame)
		for i, m in self.drift do
			m:PivotTo(CF(0, -sink, 0) * self.lies[i])
		end
	end
	if t > 5.2 and not busy then
		Home.destroy(self)
		return true
	end
	return false
end
-- Настоящее яйцо уже в гнезде: своё больше не нужно.
function Home.give(self: Home)
	if self.egg then
		self.egg:destroy()
		self.egg = nil
	end
end
function Home.destroy(self: Home)
	Home.give(self)
	for i, p in self.pets do
		p.rig.deck, p.free, p.last = self.deck[i], nil, nil
	end
	self.party:destroy()
	for _, b in self.bits do
		b.rig:destroy()
	end
	self.folder:Destroy()
end
Home.white = 0

return Home
