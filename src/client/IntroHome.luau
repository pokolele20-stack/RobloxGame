--!strict
-- После падения йети: упряжка вылетает из снежного облака в лагерь, сани заносит, они садятся задком в сугроб. Яйцо и игрока выбрасывает к гнезду.
-- Дракон и левиафан улетают, двое других подбегают к яйцу. Все места считаются от самого гнезда.
local Rig = require(script.Parent.Rig)
local Animator = require(script.Parent.Animator)
local Double = require(script.Parent.Double)
local Fx = require(script.Parent.Fx)
local Sound = require(script.Parent.Sound)
local Party = require(script.Parent.Party)
local Kit = require(script.Parent.IntroKit)
local Story = require(script.Parent.IntroStory)

local Home = {}
local V3, CF, A = Vector3.new, CFrame.new, CFrame.Angles
local sin, cos, pi, clamp, max = math.sin, math.cos, math.pi, math.clamp, math.max
local ease, flat, mix = Kit.ease, Kit.flat, Kit.mix
local G = 100
local ROAD = V3(0, 0, 1) -- едут от ворот в лагерь
local LONG, ROLL = 96, 1.6 -- сколько проезжают и за сколько секунд
local EDGE = 7 -- от гнезда до дороги: помост, за ним бордюр, он выше на CURB
local CURB = 0.45

local SIT = flat({ hip = { 1.5, 1.3 }, knee = { 1.35, 1.15 }, arm = { 1.7, 1.7 }, folds = { 0.5, 0.5 }, wide = { 0.4, 0.4 }, lean = 0.25, neck = 0.1 })
local THROWN = flat({ hip = { 1.7, 1.4 }, knee = { 1, 0.8 }, arm = { 2.2, 2 }, folds = { 0.2, 0.2 }, wide = { 0.5, 0.5 }, lean = 0.7, neck = -0.2 })
local CROUCH = flat({ hip = { 1.4, 1.1 }, knee = { 1.9, 1.7 }, arm = { -0.5, -0.5 }, folds = { 0.5, 0.5 }, wide = { 0.35, 0.35 }, lean = 0.5, neck = 0.3 })
local LEAPS = flat({ hip = { 1.1, -0.3 }, knee = { 0.9, 0.8 }, arm = { 0.9, 1.7 }, folds = { 0.5, 0.5 }, wide = { 0.8, 0.8 }, lean = 0.1, neck = 0.1 })
local STAND = flat({ hip = { 0.05, 0.02 }, knee = { 0.08, 0.06 }, arm = { 0.05, 0.05 }, folds = { 0.25, 0.25 }, wide = { 0.16, 0.16 }, lean = 0.02, neck = 0.1 })
local PROUD = flat({ hip = { 0.05, 0.02 }, knee = { 0.08, 0.06 }, arm = { -0.35, -0.35 }, folds = { 1.5, 1.5 }, wide = { 0.75, 0.75 }, lean = -0.1, neck = -0.05 })

export type Home = any
-- o: party, who, dress, nest (место гнезда).
function Home.new(o: any): Home
	local folder = Instance.new("Folder")
	folder.Name, folder.Parent = "Home", Rig.root
	local nest: CFrame = o.nest
	local out, along = nest.LookVector, nest.RightVector
	local side = if along:Dot(ROAD) < 0 then 1 else -1 -- игрок по эту сторону гнезда, звери по другую, дальше по дороге
	local stop = (nest.Position + out * 18) * V3(1, 0, 1) - ROAD * 3
	-- Сугроб, в который они въезжают задком.
	local drift, lies = {}, {}
	local dice = Random.new(7)
	for i, s in { { 0.5, 7, 6 }, { -5, 6, 5.4 }, { 5.4, 6, 5.2 }, { 2.8, 9.6, 6.4 }, { -3.6, 9.6, 6 }, { -4.2, 2.6, 3.4 }, { 4.6, 2.2, 3 } } do
		drift[i] = Rig.static(if i % 2 == 0 then "clod_b" else "clod_a", s[3], CF(stop - out * s[2] + ROAD * s[1] - V3(0, s[3] * 0.42, 0)) * A(0, dice:NextNumber() * 6, 0), nil, folder)
		lies[i] = drift[i]:GetPivot()
	end
	local bits = {}
	for i = 1, 22 do
		bits[i] = { rig = Rig.new(if i % 2 == 0 then "clod_a" else "clod_b", dice:NextNumber(0.5, 1.8)), v = ROAD * dice:NextNumber(-20, 20) + V3(0, dice:NextNumber(14, 36), 0) - out * dice:NextNumber(-4, 22), spin = dice:NextUnitVector() }
	end
	local party = o.party
	local egg = party.loot or Rig.new("egg_snow", Story.EGG)
	party.loot = nil
	-- Кто летает, улетит. Двое наземных прибегут к яйцу: низкий встанет сбоку, высокий за яйцом.
	local guests = {}
	for i = #party.pets, 1, -1 do
		local p = party.pets[i]
		p.lift, p.push = nil, nil
		if #guests < 2 and not string.find(p.rig.id, "dragon") and not string.find(p.rig.id, "leviathan") then
			table.insert(guests, p)
		end
	end
	table.sort(guests, function(a: any, b: any)
		return a.rig.size.Y < b.rig.size.Y
	end)
	for i, p in guests do
		p.guest = i
	end
	local self = {
		party = party, who = o.who, dress = o.dress, folder = folder, side = side, nest = nest, out = out, stop = stop, t = 0, egg = egg, grown = Rig.tall("egg_snow") / Story.EGG, big = 1, h = egg.size.Y,
		bits = bits, drift = drift, lies = lies, heard = {}, stand = CFrame.identity, gone = 0, roll = ROLL,
	}
	-- Яйцо: из саней на край настила, оттуда в гнездо.
	self.hop = nest * V3(side * 0.6, CURB, -EDGE + 0.9)
	self.air, self.leap = 0.6, 0.34
	self.set = 0.1 + self.air + self.leap + 0.35 -- лежит в гнезде и уже выросло
	self.spot = nest * V3(side * 5.4, 0, -2.8) -- где встанет игрок
	self.jolt = self.set + 0.42 -- вздрогнуло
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
-- Высота пола: дорога, бордюр или помост.
local function floor(self: Home, at: Vector3): number
	local z = self.nest:PointToObjectSpace(at).Z
	return self.nest.Y * ease((z + EDGE + 1) / 1.4) + CURB * ease((z + EDGE + 1) / 1.4) * (1 - ease((z + 4.6) / 0.8))
end

-- Точка пути упряжки: far, сколько осталось до остановки (меньше нуля: дальше неё).
local function road(self: Home, far: number): Vector3
	local mid = self.nest.Position + self.out * 29 -- середина дороги
	local at = (self.stop - (self.stop - mid) * V3(1, 0, 1) * (1 - ease(1 - far / 56))) * V3(1, 0, 1)
	at = V3(at.X, 0, self.stop.Z)
	local x = (LONG - far) / 30 -- вылетели из облака и коснулись дороги
	return at - ROAD * far + V3(0, 5 * max(0, 1 - x * x), 0)
end
local function left(t: number): number
	return LONG * (1 - clamp(t / ROLL, 0, 1)) ^ 1.5
end
-- Сани: место и поворот.
local function sledAt(self: Home, t: number): CFrame
	local far = left(t)
	local at = road(self, far)
	local turned = ease(1 - (far - 1) / 52)
	local skid = sin(pi * clamp(1 - far / 52, 0, 1))
	local hit = t - ROLL -- въехали: качнулись и осели
	local rock = if hit > 0 then math.exp(-hit * 4) * sin(hit * 15) else 0
	local nose = -0.12 * clamp(at.Y / 3, 0, 1)
	local way = CFrame.lookAt(Vector3.zero, ROAD).Rotation
	-- Носом к дороге, задком к гнезду.
	local swing = math.asin(clamp(ROAD:Cross(self.out).Y, -1, 1)) * 1.08 * turned
	return CF(at + V3(0, 0.45, 0)) * A(0, swing, 0) * way * A(nose + 0.16 * rock + 0.1 * ease(hit / 0.2), 0, -self.side * 0.16 * skid + 0.05 * rock)
end

-- Яйцо: низ и поворот. Возвращает ещё, во сколько раз выросло.
local function eggAt(self: Home, t: number, seat: CFrame): (CFrame, number)
	local tall = self.h / 2
	local goal = self.nest * CF(0, 1.2, 0)
	local function fly(a: Vector3, b: Vector3, long: number, u: number): Vector3
		return a:Lerp(b, u) + V3(0, G / 2 * long ^ 2 * u * (1 - u), 0)
	end
	local function spin(u: number, from: CFrame, to: CFrame, turns: number): CFrame -- кувыркается вперёд по ходу
		local dir = (self.hop - seat.Position) * V3(1, 0, 1)
		return CFrame.fromAxisAngle(Vector3.yAxis:Cross(dir.Unit), turns * 2 * pi * u) * from.Rotation:Lerp(to.Rotation, ease(u))
	end
	local w = t - 0.1
	if w < 0 then
		return seat, 1
	elseif w < self.air then
		local u = w / self.air
		return CF(fly(seat * V3(0, tall, 0), self.hop + V3(0, tall, 0), self.air, u)) * spin(u, seat, goal, 1) * CF(0, -tall, 0), 1
	elseif w < self.air + self.leap then
		local u = (w - self.air) / self.leap
		return CF(fly(self.hop + V3(0, tall, 0), goal * V3(0, tall, 0), self.leap, u)) * spin(u, goal, goal, 1) * CF(0, -tall, 0), 1
	end
	-- В гнезде: осело, выросло с отскоком, потом вздрогнуло.
	local s = w - self.air - self.leap
	local up = ease(s / 0.2) + 0.13 * sin(pi * clamp((s - 0.1) / 0.25, 0, 1))
	local j = t - self.jolt
	local shiver = if j > 0 then math.exp(-j * 2.6) * sin(j * 34) * ease(j / 0.06) else 0
	return goal * A(0.1 * math.exp(-s * 7) * sin(s * 20), 0, 0.2 * shiver) * CF(0, 0.6 * math.abs(shiver), 0), 1 + (self.grown - 1) * up
end

local LOOSE = 0.12 -- когда постромки отпустило
-- Дракон и левиафан: оглянулись и ушли в небо.
local function leave(self: Home, p: any, t: number, dt: number)
	local look = ease(t / 0.25) * (1 - ease((t - 0.6) / 0.3))
	local go, dragon = max(0, t - 0.45), string.find(p.rig.id, "dragon") ~= nil
	local at: CFrame = p.off * A(0, self.side * pi / 2 * ease(go / 0.7), 0) -- над площадкой, в кадр
	local up = 2 * ease(t / 0.4) + 24 * go + 18 * go * go
	local to = if dragon
		then at * CF(-10 * sin(go * 1.6), up, -34 * go) * A(0.75 * ease(go / 0.4), 0.5 * sin(go * 1.6), 0.5 * sin(go * 2.2))
		else at * CF(13 * sin(go * 1.9), up, -26 * go) * A(0.55 * ease(go / 0.5), -0.7 * sin(go * 1.9 + 0.6), -0.35 * sin(go * 2.4))
	p.rig.anim.up = up
	Animator.step(p.rig, dt, to * A(0, 2.3 * look * (if dragon then 1 else -1), 0), if go > 0 then "run" else "idle", if go > 0 then 70 else 0)
end
-- Наземные: дугой к яйцу, встают мордой к нему, нюхают, вздрагивают вместе с ним.
local function visit(self: Home, p: any, t: number, dt: number)
	local size = p.rig.size.Z / 2
	local seen = self.nest.Position
	local spot = self.nest * (if p.guest == 1 then V3(-self.side * (4.4 + size), 0, -0.4) else V3(-self.side * 2.4, 0, 4.6 + size)) -- один сбоку, второй заглядывает из-за яйца
	local from = p.off.Position * V3(1, 0, 1)
	local bend = self.nest * V3(-self.side * 22, 0, -9) * V3(1, 0, 1) -- перед дорожкой, а не сквозь неё
	local far = (bend - from).Magnitude + (spot - bend).Magnitude
	local need = 0.86 * far / 36
	local u = t - (if p.guest == 1 then 0.26 else 0) -- дальний проходит первым
	local k = clamp(u / need, 0, 1)
	k = k + 0.35 * k * (1 - k) * (2 * k - 1) + 0.12 * sin(pi * k) * (1 - k) -- разгон и торможение
	local function curve(w: number): Vector3
		return (from:Lerp(bend, w)):Lerp(bend:Lerp(spot, w), w) * V3(1, 0, 1)
	end
	local at = curve(k)
	at += V3(0, floor(self, at), 0)
	local way = curve(math.min(k, 0.97) + 0.03) - curve(math.min(k, 0.97) - 0.03)
	local face = CFrame.lookAt(Vector3.zero, way).Rotation
	if u <= 0 then
		face = p.off.Rotation
	else
		face = p.off.Rotation:Lerp(face, ease(u / 0.25))
	end
	local w = max(0, u - need)
	face = face:Lerp(CFrame.lookAt(Vector3.zero, (seen - spot) * V3(1, 0, 1)).Rotation, ease((u - need + 0.2) / 0.3))
	local nose = (0.5 - 0.5 * cos(w * 6)) * ease(w / 0.3)
	local j = t - self.jolt
	local start = if j > 0 then math.exp(-j * 3.4) * ease(j / 0.07) else 0 -- отпрянул
	p.rig.anim.crouch = 0.3 * nose * (1 - start) + 0.7 * start
	p.last = CF(at) * face * CF(0, 0, -0.5 * nose + 1.1 * start)
	local pace = if u < need then 36 * clamp((need - u) / 0.25, 0.35, 1) else 0
	Animator.step(p.rig, dt, p.last, if pace > 0 then "run" else "idle", pace)
	if w > 0 then
		cue(self, "sniff" .. p.guest, "sniff", 1.1 + 0.2 * p.guest, 0.6)
	end
end
local function petsAt(self: Home, t: number, dt: number, v: number)
	local party = self.party
	local loose = t - ROLL - LOOSE
	for _, p in party.pets do
		if loose < 0 then
			-- Тянут: каждый на своём месте пути, лицом по ходу.
			local far = left(t) - p.ahead
			local at, ahead = road(self, far), road(self, far - 1.5)
			local way = CFrame.lookAt(Vector3.zero, (ahead - at) * V3(1, 0, 1)).Rotation
			p.off = CF(at) * way * CF(p.lane, 0, 0)
			Party.lead(p, dt, p.off, if v > 6 then "run" else "idle", v)
		elseif p.guest then
			visit(self, p, loose, dt)
		else
			leave(self, p, loose, dt)
		end
	end
	if loose < 0 then
		party:bind()
		return
	end
	-- Постромки отпустило: падают в снег.
	if not self.ropes then
		self.ropes = {}
		for _, list in { party.lines, party.half and { party.half } or {} } do
			for _, rope in list do
				table.insert(self.ropes, { part = rope, at = rope.CFrame })
			end
		end
		for _, p in party.pets do
			table.insert(self.ropes, { part = p.rope, at = p.rope.CFrame })
		end
		Sound.play("snap", 1, 0.8)
	end
	local fall = math.min(1, (loose / 0.3) ^ 2)
	for _, r in self.ropes do
		local look = r.at.LookVector * V3(1, 0, 1)
		local down = CFrame.lookAt(r.at.Position * V3(1, 0, 1) + V3(0, 0.2, 0), r.at.Position * V3(1, 0, 1) + V3(0, 0.2, 0) + (if look.Magnitude > 0.05 then look else ROAD))
		r.part.CFrame = r.at:Lerp(down, fall)
	end
end

local JUMP, FLY = 0.12, 0.62 -- выбросило из саней; сколько летит до настила
local function heroAt(self: Home, t: number, sled: CFrame)
	local d = self.who
	if not d then
		return
	end
	local seat = sled * CF(self.party.seat)
	local root: CFrame, shape: any
	local holds: any = {}
	local land = self.nest * V3(self.side * 7.6, 0, -EDGE + 1.4)
	local wind = Vector3.zero
	local sink = if d.joints.Waist then 1 else 0 -- у R6 колен нет, присесть он не может
	local N = self.nest.Rotation
	local toEgg = (self.nest.Position - self.spot) * V3(1, 0, 1)
	if t < JUMP then
		local hit = ease(t / 0.1)
		shape = mix(SIT, THROWN, hit)
		root = seat * CF(0, 1.6 + 0.5 * hit, 0.7 * hit) * A(0.3 * hit, 0, 0)
		wind = -sled.LookVector * V3(1, 0, 1)
		self.off = root
	else
		local u = (t - JUMP) / FLY
		local run = (self.spot - land) * V3(1, 0, 1)
		local way = CFrame.lookAt(Vector3.zero, run).Rotation
		if u < 1 then
			local from = self.off.Position
			local to = land + V3(0, d.stand - 0.3 * sink, 0)
			root = CF(from:Lerp(to, u) + V3(0, G / 2 * FLY ^ 2 * u * (1 - u), 0)) * self.off.Rotation:Lerp(way, ease(u / 0.8))
			shape = mix(mix(THROWN, LEAPS, ease(u / 0.35)), CROUCH, 0.5 * ease((u - 0.7) / 0.3))
			wind = (from - to).Unit
		else
			-- Два шага к гнезду, поворот лицом к нам, руки в боки. Яйцо вздрогнуло: смотрит на него, потом поворачивается весь.
			local go = t - JUMP - FLY
			local need = run.Magnitude / 9
			local k = clamp(go / need, 0, 1)
			local stop = ease((go - need * 0.6) / 0.3)
			local at = land + run * k
			local turn = ease((t - self.jolt - 0.5) / 0.45)
			local front = CFrame.lookAt(Vector3.zero, N * V3(-self.side * 0.35, 0, -1)).Rotation
			local face = way:Lerp(front, stop):Lerp(CFrame.lookAt(Vector3.zero, toEgg).Rotation, turn)
			shape = mix(mix(LEAPS, CROUCH, 0.5), flat(Double.run(run.Magnitude * k / 13)), ease(go / 0.15))
			shape = mix(shape, mix(STAND, PROUD, ease((go - need) / 0.3) * (1 - ease((t - self.jolt) / 0.2))), stop)
			local j = t - self.jolt
			local start = if j > 0 then math.exp(-j * 3) * ease(j / 0.07) else 0
			shape = table.clone(shape)
			local head = ease((j - 0.03) / 0.16) * (1 - turn)
			shape[13] += self.side * 1.0 * head
			shape[11] -= 0.12 * start
			root = CF(at.X, floor(self, at) + d.stand - sink * (0.12 * (1 - stop) + 0.25 * (1 - ease(go / 0.22)) + 0.12 * start) + 0.03 * sin(t * 2.6) * stop, at.Z) * face * A(0.02 * sin(t * 1.7) * stop, 0, 0)
			if stop > 0.6 then
				-- Переступает по одной ноге.
				for i, name in { "LF", "RF" } do
					local step = clamp((t - self.jolt - 0.5) / 0.45 * 2 - (i - 1), 0, 1)
					local stood = front:Lerp(CFrame.lookAt(Vector3.zero, toEgg).Rotation, ease(step))
					holds[name] = { CF(self.spot) * stood * V3((i * 2 - 3) * 0.5, 0.3 * sin(pi * step), 0), Vector3.yAxis, nil, ease((stop - 0.6) / 0.4) }
				end
			end
		end
	end
	Kit.hero(d, shape, root, holds)
	self.stand = root
	if self.dress then
		Kit.wear(self.dress, d, root * V3(0.3, -0.2, 0.8) + wind * 2.6, V3(0, -0.1, 0), nil, 0.2 * wind.Magnitude)
	end
end

-- Ставит всё. Возвращает true, когда камера уже за спиной игрока.
function Home.step(self: Home, dt: number): boolean
	Kit.dt = dt
	self.t += dt
	local t = self.t
	local on = t - ROLL
	local sled = sledAt(self, t)
	local party = self.party
	local v = if on < 0 then (left(t - 0.02) - left(t + 0.02)) / 0.04 else 0
	party.frame = sled
	party:swing(dt, 0, v)
	party.sled:place(sled)
	party.holder.CFrame = sled * CF(0, 0.4, party.sled.size.Z / 2)
	party.snow.Enabled = on < 0
	Home.white = 1 - ease((t - 0.05) / 0.4)
	petsAt(self, t, dt, v)
	local at, big = eggAt(self, on, sled * CF(party.seat) * CF(0, 1, -2.1))
	if self.egg then
		if math.abs(big - self.big) > 0.002 then
			self.egg:resize(big / self.big)
			self.big = big
		end
		self.egg:place(at)
	end
	heroAt(self, on, sled)
	for _, b in self.bits do
		local s = on - 0.02
		b.rig:place(if s > 0 and s < 1.4 then CF(self.stop - self.out * 4 + V3(0, 1.5, 0) + b.v * s - V3(0, G / 2 * s * s, 0)) * CFrame.fromAxisAngle(b.spin, s * 8) else CF(0, -300, 0))
	end
	-- Снег и звуки.
	if not self.heard.cloud then
		self.heard.cloud = true
		for i = -1, 1 do
			Fx.burst(CF(road(self, LONG + 4) + V3(i * 12, 4, 0)), 22, { color = Color3.new(1, 1, 1), size = 16, life = 1.3, speed = 30, spread = 70, smoke = true, drag = 1 })
		end
	end
	if t > 0.5 then
		cue(self, "land", "land", 1, 0.8, 0.6)
	end
	if on > -0.8 then
		cue(self, "skid", "snow_out", 1.1, 0.9)
	end
	if on > 0 then
		cue(self, "hit", "snow_hit", 0.6, 1, 1.6)
		cue(self, "pop", "boing", 1, 0.8)
	end
	if on > 0.1 + self.air then
		cue(self, "b1", "boing", 1.25, 0.6)
	end
	if on > self.set - 0.3 then
		cue(self, "b2", "boing", 1.5, 0.6)
		if not self.heard.win then
			Fx.burst(self.nest * CF(0, 3, 0), 26, { color = Color3.fromHex("FFE04A"), color2 = Color3.fromHex("9FF0FF"), size = 1.4, life = 0.9, speed = 22, gravity = 30 })
		end
		cue(self, "win", "win", 1, 0.8)
	end
	if on > self.jolt then
		cue(self, "jolt", "creak", 1.5, 0.7)
	end

	-- Камера: ждёт упряжку у остановки, провожает занос, через сани идёт к гнезду, потом одним движением за спину игроку.
	local s, nest = self.side, self.nest
	local lead = ease((t - 0.35) / 1)
	local eye: Vector3 = self.stop + self.out * (18 - 2 * lead) + ROAD * (12 - 8 * lead) + V3(0, 4.5 + 3.5 * lead, 0)
	local aim: Vector3 = road(self, left(t) - 14 * (1 - lead)) + V3(0, 3.5, 0)
	local k = ease((on + 0.12) / 0.95)
	eye = eye:Lerp(nest * V3(-s * 1.2, 6.2, -19), k) + V3(0, 7 * sin(pi * k), 0)
	aim = aim:Lerp(nest * V3(-s * 1.8, 3.9, 0), ease((on - 0.05) / 0.7))
	local k2 = ease((on - self.jolt - 0.45) / 1.05)
	if k2 > 0 then
		local head = self.stand.Position + V3(0, 1.5, 0)
		local away = ((self.spot - nest.Position) * V3(1, 0, 1)).Unit
		eye = eye:Lerp(head + (away + V3(0, 0.36, 0)).Unit * 12.5, k2) + (V3(0, 1, 0) - nest.LookVector) * (1.5 * sin(pi * k2))
		aim = aim:Lerp(head, k2)
	end
	Kit.camera(eye, aim, 60 + 10 * k2, t, 1 - k2)
	return on > self.jolt + 1.55
end

-- Игрок уже ходит сам: гости убегают по дороге, сани оседают в снег.
function Home.tail(self: Home, dt: number): boolean
	self.gone += dt
	local t = self.gone
	for _, p in self.party.pets do
		local w = t - 0.7 - 0.35 * (p.guest or 0)
		if not p.guest or not p.last then
			if p.off and t < 1.5 then -- дракон и левиафан ещё летят
				leave(self, p, self.t - ROLL - LOOSE + t, dt)
			end
			continue
		end
		if w < 0 then
			Animator.step(p.rig, dt, p.last, "idle", 0)
			continue
		end
		local from = p.last.Position * V3(1, 0, 1)
		local way = (self.stop + ROAD * 46 - from) * V3(1, 0, 1)
		local far = 15 * w * w + 6 * w
		if far > 74 then
			p.last = nil
			p.rig:place(CF(0, -500, 0))
			continue
		end
		local at = from + way.Unit * far
		Animator.step(p.rig, dt, CF(at + V3(0, floor(self, at), 0)) * p.last.Rotation:Lerp(CFrame.lookAt(Vector3.zero, way).Rotation, ease(w / 0.3)), "run", math.min(12 + 30 * w, 50))
	end
	local sink = ease((t - 3) / 2) * 9
	if sink > 0 then
		self.party.sled:place(CF(0, -sink, 0) * self.party.frame)
		for i, m in self.drift do
			m:PivotTo(CF(0, -sink, 0) * self.lies[i])
		end
		for _, r in self.ropes or {} do
			r.part.CFrame = CF(0, -sink, 0) * r.part.CFrame
		end
	end
	if t > 5.2 then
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
	self.party:destroy()
	for _, b in self.bits do
		b.rig:destroy()
	end
	self.folder:Destroy()
end
Home.white = 0

return Home
