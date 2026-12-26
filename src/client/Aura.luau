--!strict
-- Сияние ступени: у каждой ступени своё.
-- Всё сияние зверя это одна модель aura_* со скелетом (tools/sculpt/auras.py): бабочка, перо, язык пламени сидят на своих костях, поэтому на телефоне это две-три детали.
-- Мерки: 10 единиц это рост зверя, X вправо, Y вверх, Z назад, ноль на земле под зверем. Числа ниже в этих единицах.
-- Кольца и круги сюда не возвращать: владелец их забраковал. Что стоит на земле, держится за землю, а не за тело: от дыхания оно не качается.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")
local Models = ReplicatedStorage:WaitForChild("Models")
local PetData = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("PetData"))
local Rig = require(script.Parent.Rig)
local Make = require(script.Parent.Make)
local Crest: { [string]: any } = require(script.Parent.Crest)

local Aura = {}

local sin, cos, abs, max, min, exp, pi, clamp, noise = math.sin, math.cos, math.abs, math.max, math.min, math.exp, math.pi, math.clamp, math.noise
local V3, CF, ANG = Vector3.new, CFrame.new, CFrame.Angles
local UP, SIDE = Vector3.yAxis, Vector3.xAxis
local FAR, CROWD, GONE = 90, 70, 280 -- дальше FAR от камеры реже считаю и гашу частицы (в толпе, когда сияний больше восьми, дальше CROWD), дальше GONE сияния нет
local AWAY = CF(0, -40, 0) -- сюда убирается то, что сейчас не нужно

type Aura = {
	rig: any, fx: { any }, nodes: { { [string]: any } }, off: { { [string]: Vector3 } }, core: Part, dots: { Attachment }, dust: { ParticleEmitter },
	s: number, -- единица в studs
	w: number, l: number, -- половина ширины и длины тела
	t: number, dt: number, tick: number, seed: number, rnd: Random,
	ground: CFrame, back: CFrame, mid: Vector3, go: number, speed: number, up: number, turn: number,
	step: (any) -> (), x: any, wait: number, tall: number, ridge: number?, crest: number?, head: number,
	view: number, -- поворот от зверя к камере, сглаженный
}

local function ease(u: number): number
	u = clamp(u, 0, 1)
	return u * u * (3 - 2 * u)
end
-- Выскакивает с перехлёстом.
local function pop(u: number): number
	u = clamp(u, 0, 1) - 1
	return 1 + 2.6 * u * u * u + 1.6 * u * u
end
-- Ставит ось Y вдоль up, лицо по возможности к -Z.
local function grow(at: Vector3, up: Vector3): CFrame
	up = up.Unit
	local x = SIDE - up * SIDE:Dot(up)
	return CFrame.fromMatrix(at, if x.Magnitude > 0.05 then x.Unit else Vector3.zAxis, up)
end
-- Ставит ось Z вдоль back, верх около up.
local function trail(at: Vector3, back: Vector3, up: Vector3): CFrame
	local z = back.Unit
	local x = up:Cross(z)
	x = if x.Magnitude > 0.02 then x.Unit else SIDE
	return CFrame.fromMatrix(at, x, z:Cross(x), z)
end

-- ---------- основа ----------

-- Кость name модели k на место at (в единицах, от земли под зверем). Для костей, которые растут прямо из корня.
local function put(a: Aura, k: number, name: string, at: CFrame)
	a.nodes[k][name].rot = at + (at.Position * (a.s - 1) - a.off[k][name])
end
-- То же для места в мире: след остаётся на земле, когда зверь убежал.
local function pin(a: Aura, k: number, name: string, world: CFrame)
	a.nodes[k][name].rot = a.back * world - a.off[k][name]
end
-- Только поворот вокруг своей точки: углы как в CFrame.Angles.
local XZY = Enum.RotationOrder.XZY
local function turn(a: Aura, k: number, name: string, by: Vector3)
	Rig.bend(a.nodes[k][name], by, XZY)
end
-- Точка на теле зверя, в единицах.
local function spot(a: Aura, p: { any }): Vector3
	local rig = a.rig
	return a.back * (rig:node(p[1]) * (V3(p[2], p[3], p[4]) * rig.scale)) / a.s
end
-- Место на земле в мире.
local function floor(a: Aura, x: number, z: number, yaw: number): CFrame
	local deck = a.rig.deck
	return a.ground * CF(x * a.s, if deck and abs(x) * a.s > deck.half then -deck.high else 0, z * a.s) * ANG(0, yaw, 0)
end
-- Зверь на дорожке: что растёт из земли, отодвигается за её борт, на пол площадки.
local function aside(a: Aura, x: number): number
	local deck = a.rig.deck
	return if deck then math.sign(x) * max(abs(x), deck.half / a.s + 1.6) else x
end

local function dust(a: Aura, at: number?, d: any): ParticleEmitter
	d.size *= a.s * 10
	d.speed *= a.s * 10
	d.up = (d.up or 0) * a.s * 10
	local parent: Instance = a.core
	if at then
		if not a.dots[at] then
			a.dots[at] = Instance.new("Attachment")
			a.dots[at].Parent = a.core
		end
		parent = a.dots[at]
	end
	local e = Make.soft(parent, d)
	table.insert(a.dust, e)
	return e
end
local function dot(a: Aura, i: number, at: Vector3)
	a.dots[i].Position = (at - a.mid) * a.s
end

-- ---------- мифический ----------

-- Рой бабочек: каждая летит куда хочет, садится на спину, складывает крылья и снова взлетает. На бегу летят рядом стайкой.
local function flies(a: Aura)
	a.x = {}
	for i = 1, 7 do
		a.x[i] = { p = V3((if i % 2 == 0 then 1 else -1) * (a.w + 2 + i * 0.4), 4 + i * 0.8, (i - 4) * 0.35 * a.l), v = Vector3.zero, left = i * 0.35, ph = i * 1.3, yaw = i * 0.9, open = 0, seat = nil, name = "F" .. i }
	end
	dust(a, 1, { tex = "star", colors = { "FFFFFF", "FF8CF0", "C24DFF" }, size = 0.07, rate = 7, life = 1.1, speed = 0.03, up = -0.12, glow = 0.7, spin = 60 })
	dust(a, 2, { tex = "star", colors = { "FFFFFF", "FF8CF0", "C24DFF" }, size = 0.07, rate = 7, life = 1.1, speed = 0.03, up = -0.12, glow = 0.7, spin = 60 })
	a.step = function()
		local dt, r, go = a.dt, a.rnd, a.go
		local line = Crest[a.rig.id]
		local seated = 0
		for _, f in a.x do
			seated += if f.seat then 1 else 0
		end
		for i, f in a.x do
			f.left -= dt
			if f.seat and go > 0.25 then
				f.seat, f.left = nil, 0
			end
			if f.left <= 0 then
				if not f.seat and go < 0.15 and seated < 3 and r:NextNumber() < 0.6 then
					local k = r:NextInteger(3, 8)
					local free = true
					for _, o in a.x do
						free = free and not (o.seat and abs(o.seat - k) < 2)
					end
					if free then
						f.seat, f.left, f.turn = k, 3.5 + r:NextNumber() * 3, r:NextNumber(-0.9, 0.9)
						seated += 1
					end
				elseif f.seat then
					f.seat = nil
					seated -= 1
				end
				if not f.seat then
					local side = if r:NextNumber() < 0.75 then math.sign(f.p.X) else -math.sign(f.p.X)
					f.goal = V3(side * (a.w + 2.2 + r:NextNumber() * 2.8), 2.8 + r:NextNumber() * (a.tall - 0.5), r:NextNumber(-0.3, 0.95) * a.l + go * a.l * 0.4)
					f.left = 0.8 + r:NextNumber() * 1.3
				end
			end
			local goal = f.goal or f.p
			local perch = f.seat and spot(a, line[f.seat])
			if perch then
				goal = perch + V3(0, 0.12, 0)
			else
				-- Через тело не летит: огибает сверху.
				if abs(f.p.X) < a.w + 0.8 and abs(f.p.Z) < a.l and f.p.Y < a.tall + 1.2 then
					goal = V3(goal.X, a.tall + 3, goal.Z)
				end
				-- Морду не закрывает: от головы относит назад.
				local face = f.p - V3(0, a.head - 1.5, -a.l * 0.8)
				if face.Magnitude < 4 then
					goal += V3(math.sign(f.p.X) * 0.6, 0.5, 1.4) * (4 - face.Magnitude)
				end
				for _, o in a.x do
					local d = f.p - o.p
					if o ~= f and d.Magnitude < 3 then
						goal += d * (3 - d.Magnitude)
					end
				end
				goal += V3(sin(a.t * 2.1 + i * 2) * 0.7, sin(a.t * 3.3 + i) * 0.8, cos(a.t * 1.7 + i * 3) * 0.7)
			end
			local gap = goal - f.p
			local near = perch and gap.Magnitude < 0.45
			if near then
				f.p, f.v = f.p + gap * (1 - exp(-dt * 14)), Vector3.zero
			else
				f.v += (gap * (if perch then 10 else 7) - f.v * (if perch then 5 else 3.2)) * dt
				f.v = if f.v.Magnitude > 13 then f.v.Unit * 13 else f.v
				f.p += f.v * dt
			end
			f.open += ((if near then 1 else 0) - f.open) * (1 - exp(-dt * 7))
			-- Взмах сильнее на подъёме, на спуске парит.
			f.ph += dt * (15 + clamp(f.v.Y, -4, 6) * 0.9 + go * 5)
			local beat = sin(f.ph)
			local fly = 0.3 + (0.95 - 0.35 * clamp(-f.v.Y / 5, 0, 1)) * beat
			local rest = 0.85 + 0.5 * sin(a.t * 1.7 + i * 2.2) * abs(sin(a.t * 0.6 + i))
			local wing = fly + (rest - fly) * f.open
			local flat = V3(f.v.X, 0, f.v.Z)
			local want = if near then f.turn elseif go > 0.3 then -f.v.X * 0.07 elseif flat.Magnitude > 0.6 then math.atan2(-flat.X, -flat.Z) else f.yaw
			f.yaw += ((want - f.yaw + pi) % (2 * pi) - pi) * (1 - exp(-dt * 6))
			put(a, 1, f.name, CF(f.p + V3(0, (1 - f.open) * beat * -0.16, 0)) * ANG(0, f.yaw, 0) * ANG((1 - f.open) * (0.5 - 0.25 * go), 0, clamp(-f.v.X * 0.03, -0.4, 0.4)))
			turn(a, 1, f.name .. "A", V3(0, 0, wing))
			turn(a, 1, f.name .. "B", V3(0, 0, -wing))
		end
		dot(a, 1, a.x[1].p)
		dot(a, 2, a.x[3].p)
	end
end

-- ---------- апокалипсис ----------

local function fire(a: Aura, wide: number, tall: number, deep: number)
	a.core.Size = V3(wide, tall, deep) * a.s
	dust(a, nil, { tex = "ember", colors = { "FFF0A0", "FF6A1F", "C81F10" }, size = 0.045, rate = 16, life = 1.3, speed = 0.06, up = 0.5, glow = 0.8, spin = 120 })
end

-- Горящая грива: языки сидят по хребту на своих костях, по ним волной бежит вспышка, от верхушек отрываются клочья. На бегу ложатся назад.
local function mane(a: Aura)
	local line = Crest[a.rig.id]
	local P, N = {}, {}
	a.x = {}
	for i = 1, 6 do
		a.x[i] = { left = i * 0.13, name = "L" .. i }
		put(a, 1, "L" .. i, AWAY)
	end
	fire(a, a.w, 2, a.l * 1.6)
	a.step = function()
		local t, go, dt = a.t, a.go, a.dt
		for k = 1, 8 do
			P[k] = spot(a, line[k])
		end
		for k = 1, 8 do
			local d = P[min(8, k + 1)] - P[max(1, k - 1)]
			local n = V3(0, d.Z, -d.Y)
			n = if n.Magnitude > 0.05 then n.Unit else UP
			N[k] = if n:Dot(P[k] - a.mid) < -0.3 then -n else n
		end
		-- Вспышка идёт от темени к хвосту раз в три секунды.
		local wave = (t % 3.1) / 1.0 * 1.5 - 0.25
		for i = 1, 10 do
			local f = 1 + (i - 1) / 9 * 6.6
			local k = math.floor(f)
			local p, n = P[k]:Lerp(P[k + 1], f - k), N[k]:Lerp(N[k + 1], f - k)
			local near = (wave - i / 10) * 4.5
			local flare = exp(-near * near)
			local live = 0.5 + 0.5 * noise(t * 2.2, i * 7.1, a.seed)
			local long = ({ 3.4, 4.6, 5.2, 4.9, 4.6, 4.3, 4.0, 3.6, 3.1, 2.7 })[i]
			local up = (n + V3(0, 0.25, 0.3 + 1.15 * go + 0.25 * sin(t * 1.3 + i * 0.5))).Unit
			local deep = long * (0.44 - 0.26 * live - 0.3 * flare)
			local beat = t * (8.3 + (i % 3) * 0.7)
			put(a, 1, `M{i}A`, grow(p - up * deep, up) * ANG(0.1 * sin(beat * 0.6 + i), i * 1.7 + 0.3 * sin(t * 1.1 + i), 0.13 * sin(beat * 0.7 + i * 2)))
			turn(a, 1, `M{i}B`, V3(0.14 * sin(beat - 0.9 + i), 0, 0.2 * sin(beat - 1 + i * 2)))
			turn(a, 1, `M{i}C`, V3(0.2 * sin(beat - 1.9 + i), 0, 0.34 * sin(beat - 2 + i * 2)))
			-- Малые языки по бокам вспыхивают сами по себе и прячутся в шерсть.
			for q, name in { "N", "O" } do
				local side = if q == 1 then 1 else -1
				local on = 0.5 + 0.5 * sin(t * (3.4 + i % 3) + i * 2.4 + q * 1.7)
				local out = (up + V3(side * (0.5 + 0.2 * sin(beat * 0.5 + q)), 0, 0)).Unit
				put(a, 1, name .. i, grow(p + V3(side * min(a.w * 0.42, 1.1), -0.5, 0) - out * (long * 0.4 * (1 - on * 0.75 - 0.4 * flare)), out) * ANG(0, i + q, 0.22 * sin(beat + q * 2)))
			end
		end
		for i, c in a.x do
			c.left -= dt
			if c.left <= 0 then
				c.left = 0.45 + a.rnd:NextNumber() * 0.4
				c.all = c.left
				local k = a.rnd:NextInteger(2, 7)
				c.p, c.v = P[k] + N[k] * 2.6, V3(a.rnd:NextNumber(-1, 1), 5.5 - 2 * go, 1.5 + 11 * go)
			end
			if c.p then
				c.p += c.v * dt
				local u = 1 - c.left / c.all
				-- Догорает, повернувшись ребром вверх и уменьшаясь за спиной языка.
				put(a, 1, c.name, grow(c.p, c.v + V3(sin(t * 11 + i) * 2, 0, 0)) * ANG(0, u * 5 + i, 0))
			end
		end
	end
end

-- ---------- целестиал ----------

-- Крылья из света. Взмах редкий: сильно вниз, мягко вверх, долгая пауза. Перья отстают от плеча и гнутся. На бегу крылья прижаты назад, в прыжке раскрываются.
local BEAT = { { 0, 1.02 }, { 0.11, 1.12 }, { 0.26, 0.2 }, { 0.5, 1.08 }, { 0.62, 1.0 }, { 1, 1.02 } }
local function flap(u: number): number
	u %= 1
	for i = 2, #BEAT do
		local p, q = BEAT[i - 1], BEAT[i]
		if u <= q[1] then
			return p[2] + (q[2] - p[2]) * ease((u - p[1]) / (q[1] - p[1]))
		end
	end
	return 1
end
local function wings(a: Aura)
	local line = Crest[a.rig.id]
	a.x = { fold = 0, air = 0, was = { 0, 0 } }
	dust(a, 1, { tex = "petal", colors = { "FFFFFF", "BDE8FF" }, size = 0.055, rate = 4, life = 2, speed = 0.03, up = -0.1, glow = 0.4, spin = 90 })
	dust(a, 2, { tex = "star", colors = { "FFFFFF", "FFF0A8", "5CC8FF" }, size = 0.09, rate = 6, life = 1.3, speed = 0.03, glow = 0.8 })
	a.step = function()
		local t, x, dt = a.t, a.x, a.dt
		x.air += ((if a.up > 1.2 then 1 else 0) - x.air) * (1 - exp(-dt * 9))
		x.fold += (a.go * (1 - x.air) - x.fold) * (1 - exp(-dt * 6))
		local root = spot(a, line[4])
		local fold, air = x.fold, x.air
		for k, side in { 1, -1 } do
			local tag = if k == 1 then "A" else "B"
			local u = t / 4.4 + (if k == 1 then 0 else 0.012)
			-- high: насколько крыло поднято; back: насколько отведено назад.
			local function high(late: number): number
				local idle = flap(u - late)
				local run = 0.72 + 0.1 * sin(t * 8 - late * 9)
				return idle + (run - idle) * fold + (0.42 - idle) * air
			end
			local h0, h1, h2 = high(0), high(0.02), high(0.045)
			local bend = clamp((h2 - high(0.075)) * 2.6, -0.55, 0.55)
			local back = 0.42 + 0.62 * fold - 0.2 * air
			local function out(h: number, b: number): Vector3
				return V3(side * cos(h) * cos(b), sin(h), cos(h) * sin(b))
			end
			local d0, d1 = out(h0 + 0.15, back * 0.7), out(h1 - 0.12 + 0.2 * fold, back + 0.15)
			local shoulder = root + V3(side * a.w * 0.22, -0.35, 0)
			local elbow = shoulder + d0 * 2.7
			local wrist = elbow + d1 * 2.5
			put(a, 1, "T" .. tag, grow(shoulder, d0))
			-- Плоскость крыла: вдоль и назад-вниз.
			local d2 = out(h2, back + 0.1)
			local rear = (V3(0, -0.55 + 0.25 * fold, 1) - d2 * d2:Dot(V3(0, -0.55 + 0.25 * fold, 1))).Unit
			local face = (d2:Cross(rear) * side).Unit
			local function plume(name: string, at: Vector3, angle: number, lift: number, tilt: number)
				local along = d2 * cos(angle) + rear * sin(angle)
				put(a, 1, name .. tag, CFrame.fromMatrix(at + face * lift, along:Cross(face), along, face) * ANG(tilt, 0, 0))
			end
			local spread = (1 - 0.42 * fold) * (1 + 0.1 * air)
			for i = 1, 6 do
				local f = (i - 1) / 5
				local shake = 0.025 * sin(t * 5 + i * 1.4) * (1 + 2 * fold)
				plume("P" .. i, wrist - d1 * (0.42 * (i - 1) * 0.6), (0.12 + 1.12 * f) * spread + shake + 0.3 * fold, 0.07 * i, 0)
				turn(a, 1, `Q{i}{tag}`, V3(-bend * side * side * (1.1 - 0.4 * f) - 0.12, 0, 0))
			end
			for i = 1, 5 do
				local f = (i - 1) / 4
				plume("S" .. i, elbow + (wrist - elbow) * (0.62 - f * 1.35), (1.3 + 0.42 * f) * (1 - 0.2 * fold) + 0.02 * sin(t * 4 + i), 0.42 + 0.06 * i, 0.03 * i)
			end
			for i = 1, 4 do
				local f = (i - 1) / 3
				plume("U" .. i, shoulder:Lerp(wrist, 0.98 - f * 0.78), (0.75 + 0.75 * f) * (1 - 0.2 * fold), 0.85, 0.05 * i)
			end
			if k == 1 then
				dot(a, 1, wrist + d2 * 3)
			else
				dot(a, 2, wrist + d2 * 4)
			end
		end
	end
end

-- ---------- вечный ----------

-- Корона из семи призм парит над головой, с плеч течёт радуга из семи полос. Призмы стоят порознь, раз в несколько секунд по ним пробегает оборот.
local function crown(a: Aura)
	local line = Crest[a.rig.id]
	local P = {}
	dust(a, 1, { tex = "star", colors = { "FFFFFF", "FFB0E0", "A0F0FF" }, size = 0.1, rate = 8, life = 1.4, speed = 0.05, up = 0.05, glow = 0.9 })
	dust(a, 2, { tex = "shard", colors = { "FF8CC8", "FFE06B", "6BE8FF" }, size = 0.06, rate = 9, life = 1.5, speed = 0.08, up = -0.05, glow = 0.6, spin = 120 })
	a.step = function()
		local t, go, x = a.t, a.go, a.x
		x.run += a.dt * 5 * go -- на бегу волна быстрее; копится, чтобы на разгоне не перескакивала
		local head = spot(a, line.head)
		x.head = if x.head then x.head:Lerp(head, 1 - exp(-a.dt * (1.2 + 5 * go))) else head
		local top = V3(x.head.X, a.head + 1.4, x.head.Z + 0.4 + 0.5 * go) -- высота от сглаженного темени: на вдохи и кивки корона не отвечает
		local face = ANG(0, a.view + 0.25 * sin(t * 0.5), 0) -- тиара открыта к игроку: видны все семь
		for i = 1, 7 do
			local q = (i - 4) * 0.5
			local tip = face * V3(sin(q), 0, -cos(q))
			local chime = ease(((t % 3.6) - 0.09 * i) / 0.75)
			local p = top + V3(tip.X * 2.1, 0.2 * sin(t * 1.6 + i * 0.95) + 0.35 * sin(chime * pi) + 0.32 * abs(q), tip.Z * 2.1 + 0.6 + 0.5 * go * abs(q))
			put(a, 1, "K" .. i, grow(p, UP + tip * 0.3 + V3(0, 0, 0.35 * go)) * ANG(0, i + chime * pi * 2, 0))
		end
		-- Радуга: круглой дугой со спины на землю, конец отгибается по снегу; на бегу летит следом волной, дальше своего места в упряжке не тянется.
		-- По длине она закручена, и завиток бежит к концу: плоская лента сбоку была видна ребром, как доска.
		local root = spot(a, line[4]) + V3(0, 0.1, 0)
		local wide = a.l + 5.5
		local wave = t * 1.7 + x.run
		for i = 0, 11 do
			local u = i / 11
			local free = min(1, u * 2)
			local tip = ease((u - 0.72) / 0.28)
			local arc = V3(1.1 * free * sin(u * 4 - wave), root.Y * (1 - u) + 0.6 * u + 6 * sin(u * pi) + 0.9 * tip, root.Z + wide * (1 - cos(u * pi)) / 2 + 2.6 * tip)
			local fly = root + V3(0.9 * free * sin(u * 5 - wave) - a.turn * 2.5 * u * u, 3.2 * sin(min(1, u * 1.25) * pi * 0.6) + 1.1 * free * sin(u * 7 - wave), 9.5 * u)
			P[i] = arc:Lerp(fly, go)
		end
		for i = 0, 11 do
			local u = i / 11
			local along = P[min(11, i + 1)] - P[max(0, i - 1)]
			put(a, 1, "N" .. (i + 1), trail(P[i], along, UP) * ANG(0, 0, min(1, u * 1.8) * (0.6 + 0.75 * sin(u * 5.5 - wave))))
		end
		dot(a, 1, top + V3(0, 1, 0))
		dot(a, 2, P[8])
	end
	a.x = { run = 0 }
end

-- ---------- удачливый ----------

-- Из земли проклёвываются кустики клевера, с них винтом взлетают четырёхлистники и опускаются, качаясь, как падающий лист. На бегу летят рядом.
local BED = { { 2.2, 1 }, { -2.3, 1 }, { 1.5, 1.05 }, { -1.6, 1.05 }, { 2.8, 1.2 }, { -0.9, 1.05 }, { 0.8, 1.1 }, { -2.8, 1.25 } } -- угол от морды и удаление
local function clover(a: Aura)
	a.x = { bush = {}, leaf = {} }
	for i = 1, 8 do
		a.x.bush[i] = { mode = 0, left = 0.15 * i, name = "S" .. i }
		put(a, 1, "S" .. i, AWAY)
	end
	for i = 1, 7 do
		a.x.leaf[i] = { u = i / 7, name = "L" .. i }
	end
	dust(a, 1, { tex = "star", colors = { "FFFFFF", "FFE56B", "8DF06A" }, size = 0.075, rate = 6, life = 1.1, speed = 0.03, up = -0.05, glow = 0.7, spin = 40 })
	dust(a, 2, { tex = "star", colors = { "FFFFFF", "FFE56B", "8DF06A" }, size = 0.075, rate = 6, life = 1.1, speed = 0.03, up = -0.05, glow = 0.7, spin = 40 })
	a.step = function()
		local t, dt, go, r = a.t, a.dt, a.go, a.rnd
		for i, b in a.x.bush do
			b.left -= dt
			if b.left <= 0 then
				b.mode = (b.mode + 1) % 4 -- 0 ждёт, 1 растёт, 2 стоит, 3 уходит
				if b.mode == 1 then
					local q = BED[i]
					local x, z = sin(q[1]) * (a.w + 1.6) * q[2], -cos(q[1]) * (a.l + 1) * q[2]
					if go > 0.3 then
						x, z = (if i % 2 == 0 then 1 else -1) * (a.w + 0.9 + r:NextNumber()), a.l * 0.4 - a.speed * 0.15 / a.s
					end
					b.at = floor(a, aside(a, x), z + r:NextNumber(-0.4, 0.4), r:NextNumber(0, 6))
				end
				b.left = if b.mode == 0 then r:NextNumber(0.1, 0.8) elseif b.mode == 1 then 0.45 elseif b.mode == 2 then (if go > 0.3 then 0.25 else r:NextNumber(3, 6)) else 0.5
				b.all = b.left
			end
			if b.mode == 0 then
				a.nodes[1][b.name].rot = AWAY
			else
				local u = 1 - b.left / b.all
				local down = if b.mode == 1 then 1 - pop(u) elseif b.mode == 3 then ease(u) else 0
				pin(a, 1, b.name, b.at * CF(0, -down * 3.4 * a.s, 0) * ANG(0.1 * sin(t * 1.9 + i), 0, 0.12 * sin(t * 1.4 + i * 2)))
			end
		end
		for i, f in a.x.leaf do
			f.u += dt / (5.4 + 0.3 * i) * (1 + 0.5 * go)
			if f.u >= 1 or not f.side then
				f.u = if f.side then 0 else f.u
				f.side = if (i + math.floor(t)) % 2 == 0 then 1 else -1
				f.out, f.far, f.top = r:NextNumber(2, 3.4), r:NextNumber(-0.75, 0.85), r:NextNumber(0.8, 1.15)
			end
			local u = f.u
			local up = ease(u / 0.24)
			local fall = clamp((u - 0.24) / 0.76, 0, 1)
			local sway = (t * 2.3 + i * 1.7) % (2 * pi)
			local top = a.tall * f.top + 0.8
			local y = -2.4 + (top + 2.4) * up * (1 - fall ^ 1.25) + 0.35 * abs(cos(sway)) * fall * (1 - fall) * 4
			local x = aside(a, f.side * (a.w + f.out + 0.9 * fall)) + 1.1 * sin(sway) * min(1, fall * 4)
			local spin = i + (if fall > 0 then 7.5 + fall * 4 else 7.5 - 7.5 * (1 - up) ^ 2) + go * t * 5
			local at = V3(x, y, f.far * a.l + go * a.l * (0.5 + 1.4 * fall))
			put(a, 1, f.name, CF(at) * ANG(0.25 + 0.25 * sin(t * 1.3 + i) - 0.5 * go, 0, -0.6 * cos(sway) * min(1, fall * 4)) * ANG(0, spin, 0))
			if i == 1 or i == 4 then
				dot(a, if i == 1 then 1 else 2, V3(at.X, max(0, at.Y), at.Z))
			end
		end
	end
end

-- ---------- призрачный ----------

-- Четыре привидения плавают вокруг зверя: со стороны игрока проходят над спиной, за зверем ныряют вниз, иногда замирают и заглядывают игроку в лицо. У земли мерцают блуждающие огоньки.
local function ghosts(a: Aura)
	a.x = {}
	for i = 1, 4 do
		a.x[i] = { q = i * pi / 2, name = "G" .. i, peek = 0, left = 2 + i * 1.7 }
	end
	dust(a, 1, { tex = "smoke", colors = { "7CF5DC", "2B8F9C" }, size = 0.16, rate = 5, life = 1.3, speed = 0.02, up = 0.02, glow = 0.35, alpha = 0.72, grow = 1.5 })
	dust(a, 2, { tex = "star", colors = { "FFFFFF", "A8FFE6" }, size = 0.07, rate = 6, life = 1.3, speed = 0.03, up = 0.06, glow = 0.8 })
	a.step = function()
		local t, dt, go, r = a.t, a.dt, a.go, a.rnd
		local see = V3(sin(a.view), 0, cos(a.view))
		for i, g in a.x do
			g.left -= dt
			if g.left <= 0 then
				g.stay = not g.stay and go < 0.3
				g.left = if g.stay then 1.1 + r:NextNumber() * 0.7 else r:NextNumber(4, 8)
			end
			g.peek += ((if g.stay then 1 else 0) - g.peek) * (1 - exp(-dt * 5))
			local lead = ((g.q - (a.x[i % 4 + 1].q or 0)) % (2 * pi)) -- держат расстояние: догнавший притормаживает
			g.q += dt * (0.7 + 0.2 * sin(t * 0.7 + i * 2) + clamp((lead - 3 * pi / 2) * -0.35, -0.4, 0.4)) * (1 - 0.85 * g.peek)
			local dir = V3(sin(g.q), 0, -cos(g.q))
			local near = ease(dir:Dot(see) * 0.8 + 0.45)
			local top = a.tall + 2.4 + max(0, a.head + 1.2 - a.tall - 2.4) * ease(0.35 - dir.Z * 1.2)
			local idle = V3(dir.X * (a.w + 2.8), (4.2 + 0.4 * i) * (1 - near) + top * near + 0.5 * sin(t * 1.9 + i * 1.6), dir.Z * (a.l + 1.4))
			local side = if i % 2 == 0 then 1 else -1
			local run = V3(side * (a.w + (if i > 2 then 2.4 else 0.6) + 0.7 * sin(t * 1.7 + i)), (if i > 2 then a.tall * 0.6 else a.tall + 1.7) + 0.8 * sin(t * 2.3 + i * 1.9), a.l * (if i > 2 then 0.75 else 0.15) + 1.2 * sin(t * 1.1 + i * 2))
			local want = idle:Lerp(run, ease(go * 1.4))
			g.p = if g.p then g.p + (want - g.p) * (1 - exp(-dt * 5)) else want
			-- Лицом вперёд по пути, в остановке к игроку.
			local way = V3(cos(g.q), 0, sin(g.q)):Lerp(V3(0, 0, -1), go):Lerp(see, g.peek)
			local yaw = math.atan2(-way.X, -way.Z)
			g.yaw = if g.yaw then g.yaw + ((yaw - g.yaw + pi) % (2 * pi) - pi) * (1 - exp(-dt * 6)) else yaw
			put(a, 1, g.name, CF(g.p) * ANG(0, g.yaw, 0) * ANG(0.12 * sin(t * 2.1 + i), 0, 0.16 * sin(t * 1.5 + i * 2) + 0.25 * g.peek * sin(t * 5)))
			for j, n in { "a", "b", "c" } do
				local late = t * (3.2 + 2 * go) - j * 0.9 + i * 1.3
				turn(a, 1, g.name .. n, V3(0.16 * sin(late) - 0.12 * go, 0.3 * sin(late * 0.8 + 1), 0))
			end
			for k = i, 6, 4 do -- огоньки: у лап, то ярче, то прячутся в землю
				local turnBy = k * 1.05 + t * 0.12
				local life = sin(t * 0.55 + k * 2.4)
				local y = if life > -0.35 then 0.5 + 1.6 * ease((life + 0.35) * 1.4) + 0.25 * sin(t * 3 + k) else 0.5 - 3 * ease((-0.35 - life) * 3)
				local x = aside(a, sin(turnBy) * (a.w + 2.3) + 0.3 * sin(t * 1.3 + k)) * (1 - 0.1 * go)
				put(a, 1, "W" .. k, CF(x, y, -cos(turnBy) * (a.l + 1.2) + go * 1.5) * ANG(0.12 * sin(t * 6 + k) + 0.8 * go, t * 0.8 + k, 0.14 * sin(t * 7.3 + k)))
			end
		end
		dot(a, 1, a.x[1].p + V3(0, -0.8, 0.8))
		dot(a, 2, a.x[3].p)
	end
end

-- ---------- космический ----------

-- Маленький звёздный кит плавает над зверем, за ним тянутся звёзды, порознь ходят три планеты. Изредка кит переворачивается через бок.
local function whale(a: Aura)
	a.x = { q = 0, left = 4, roll = 1 }
	local WAKE = {}
	dust(a, 1, { tex = "star", colors = { "FFFFFF", "7CE8FF", "FFF3B8" }, size = 0.085, rate = 10, life = 1.5, speed = 0.03, up = -0.05, glow = 0.8, spin = 30 })
	dust(a, 2, { tex = "star", colors = { "FFFFFF", "FF7BC8", "7CE8FF" }, size = 0.07, rate = 5, life = 1.6, speed = 0.05, up = 0.03, glow = 0.8 })
	local function path(q: number, t: number): Vector3
		local go = a.go
		local idle = V3(sin(q) * (a.w * 0.7 + 2.2), max(a.tall + 3.5, a.head + 1) + 0.7 * sin(q * 2 + 0.6), sin(q * 2) * a.l * 0.42 + a.l * 0.25)
		local run = V3(sin(q * 1.3) * 1.1 - a.turn * 1.5, a.tall + 2.5 + 0.5 * sin(q * 2), a.l * 0.55 + 0.7 * sin(q))
		return idle:Lerp(run, go)
	end
	a.step = function()
		local t, dt, go, x = a.t, a.dt, a.go, a.x
		x.q += dt * (0.62 + 0.16 * sin(t * 0.9)) * (1 + 0.6 * go)
		x.left -= dt
		if x.left <= 0 then
			x.left, x.roll = a.rnd:NextNumber(6, 9), 0
		end
		x.roll = min(1, x.roll + dt / 1.5)
		local p = path(x.q, t)
		x.p = if x.p then x.p:Lerp(p, 1 - exp(-dt * 7)) else p
		local way = path(x.q + 0.12, t) - p
		way = (V3(way.X, way.Y * 0.7, way.Z).Unit * (1 - go) + V3(way.X * 0.4, way.Y * 0.4, -1) * (go + 0.001)).Unit
		x.way = if x.way then (x.way + (way - x.way) * (1 - exp(-dt * 4))).Unit else way
		local yaw = math.atan2(-x.way.X, -x.way.Z)
		local bank = if x.yaw then ((yaw - x.yaw + pi) % (2 * pi) - pi) / max(dt, 0.004) else 0
		x.yaw = yaw
		x.bank = (x.bank or 0) + (clamp(bank * 0.35, -0.6, 0.6) - (x.bank or 0)) * (1 - exp(-dt * 4))
		put(a, 1, "W", trail(x.p, -x.way, UP) * ANG(0, 0, x.bank + 2 * pi * ease(x.roll)))
		local beat = t * (2.4 + 2.6 * go)
		turn(a, 1, "Wb", V3(0.1 * sin(beat), 0, 0))
		turn(a, 1, "Wc", V3(0.2 * sin(beat - 0.8), x.bank * 0.4, 0))
		turn(a, 1, "Wd", V3(0.34 * sin(beat - 1.6), 0, 0))
		turn(a, 1, "FR", V3(0, 0, 0.12 + 0.38 * sin(beat * 0.5)))
		turn(a, 1, "FL", V3(0, 0, -0.12 - 0.38 * sin(beat * 0.5)))
		-- Звёзды идут по пути кита, каждая сама по себе мерцает поворотом.
		for i = 1, 6 do
			local late = path(x.q - 0.42 - i * 0.17, t) + V3(0.6 * sin(i * 2.4 + t), -0.35 * i * 0.6 + 0.4 * sin(t * 1.6 + i), 0)
			WAKE[i] = late:Lerp(x.p + V3(0.9 * sin(i * 2.4 + t * 1.3), 0.4 * sin(t * 2 + i) - 0.12 * i, 2.6 + i * 1.35), go)
			put(a, 1, "S" .. i, CF(WAKE[i]) * ANG(0, a.view + 0.8 * sin(t * 1.4 + i), t * 0.6 + i))
		end
		-- Планеты ходят вокруг спины, морду не заслоняют: со стороны игрока поднимаются над хребтом.
		for i = 1, 3 do
			local q = t * (0.5 - 0.08 * i) + i * 2.1
			local see = ease((sin(q) * sin(a.view) - cos(q) * cos(a.view)) * 0.9 + 0.5)
			local y = (3.4 + 0.9 * i) * (1 - see) + (a.tall + 0.9 + 0.5 * i) * see
			local idle = V3(sin(q) * (a.w + 2.4 + 0.5 * i), y + 0.4 * sin(t * 1.1 + i), a.l * 0.45 - cos(q) * a.l * 0.8)
			local side = if i == 2 then 1 else -1
			local run = V3(side * (a.w + 1.7), if i == 3 then a.tall * 0.95 else 3.4, a.l * (0.2 + 0.25 * i) + 0.5 * sin(t * 1.4 + i * 2))
			local at = idle:Lerp(run, ease(go * 1.4))
			put(a, 1, "P" .. i, CF(aside(a, at.X), at.Y + 0.4 * go * sin(t * 3 + i), at.Z) * ANG(0.35, 0, 0.3) * ANG(0, t * (0.9 + 0.3 * i), 0))
		end
		dot(a, 1, WAKE[2])
		dot(a, 2, WAKE[5])
	end
end

-- ---------- теневой ----------

-- Из спины растут восемь щупалец мрака с горящей кромкой: расходятся веером, качаются и завиваются, раз в несколько секунд разом распахиваются. За зверем висит чёрная луна с горящим краем. На бегу щупальца стелются назад.
local REED = { { 3, 1, -0.5, 1.1 }, { 3, -1, -0.45, 1.1 }, { 4, 1, 0.05, 0.75 }, { 4, -1, 0, 0.8 }, { 5, 1, 0.45, 1 }, { 5, -1, 0.5, 0.95 }, { 6, 1, 0.95, 0.6 }, { 6, -1, 0.9, 0.65 } } -- точка хребта, сторона, наклон назад, наклон вбок
local function shade(a: Aura)
	local line = Crest[a.rig.id]
	a.x = {}
	dust(a, 1, { tex = "smoke", colors = { "3A1C70", "160C2C" }, size = 0.3, rate = 5, life = 1.7, speed = 0.05, up = 0.1, glow = 0, alpha = 0.5, grow = 1.5 })
	dust(a, 2, { tex = "star", colors = { "F3E6FF", "E05CFF", "7A3CFF" }, size = 0.085, rate = 9, life = 1.4, speed = 0.08, up = -0.04, glow = 0.8, spin = 60 })
	a.step = function()
		local t, dt, go, x = a.t, a.dt, a.go, a.x
		-- Щупальца сжимаются, потом резко распахиваются и медленно опадают.
		local u = (t % 6.5) / 6.5
		local bow = if u < 0.12 then ease(u / 0.12) else 1 - ease((u - 0.12) / 0.05)
		local flare = if u < 0.12 then 0 else ease((u - 0.12) / 0.05) * (1 - ease((u - 0.2) / 0.35))
		bow, flare = bow * (1 - go), flare * (1 - go)
		for i = 1, 8 do
			local q = REED[i]
			local side = q[2]
			local root = spot(a, line[q[1]]) + V3(side * a.w * 0.35, -0.7, 0)
			local sway = 0.13 * sin(t * 0.9 + i * 1.3)
			local out = q[4] * (1 - 0.6 * bow + 0.35 * flare) + sway
			local dir = V3(side * out, 1 - 0.25 * flare, q[3] * (1 + 0.3 * flare) + 0.1 * sin(t * 0.7 + i * 2)):Lerp(V3(side * (0.18 + 0.32 * q[4]) - a.turn * 0.3, 0.32 + 0.12 * sin(t * 5 + i * 2), 1.1), go)
			local name = "T" .. i
			put(a, 1, name .. "a", grow(root, dir) * ANG(0, if side > 0 then 0 else pi, 0))
			local rate, size = 1.7 + 5.5 * go, 1 - 0.35 * go
			for j, n in { "b", "c", "d" } do
				local late = t * rate - j * 0.95 + i * 1.7
				turn(a, 1, name .. n, V3((0.1 + 0.05 * j) * sin(late * 0.8 + 1) * size, 0, (0.1 + 0.08 * j) * sin(late) * size + (0.3 * bow - 0.22 * flare) * j * 0.6))
			end
		end
		local want = V3(-a.turn * 0.8, max(a.tall + 2.6, a.head + 1.2) - 1.7 * go, a.mid.Z + 0.5 * a.l + 0.8 * go)
		x.v = (x.v or Vector3.zero) + ((want - (x.p or want)) * 40 - (x.v or Vector3.zero) * 9) * dt
		x.p = (x.p or want) + x.v * dt
		local at = CF(x.p + V3(0, 0.3 * sin(t * 0.9), 0)) * ANG(0, a.view + 0.35 * sin(t * 0.4), 0)
		put(a, 1, "M", at * ANG(0, 0, 0.16 * sin(t * 0.7) + 0.5 * bow))
		for i = 1, 6 do
			-- Осколки ночи втягиваются в луну на поклоне и разлетаются после него.
			local wide = (3.3 + 0.6 * sin(t * 0.8 + i * 2.2)) * (1 - 0.65 * bow)
			local q2 = i * 1.047 + 0.5 * sin(t * 0.35 + i)
			put(a, 1, "S" .. i, at * CF(cos(q2) * wide, sin(q2) * wide * 0.8, 0.6 * sin(t + i * 2) + go * i * 0.35) * ANG(t * 0.9 + i, t * 0.6, 0.4))
		end
		dot(a, 1, V3(sin(t * 0.6) * a.w, 1, a.l * (0.5 + 0.5 * go)))
		dot(a, 2, x.p + V3(1.5 * sin(t * 1.3), -1.2, 0))
	end
end

-- Ступень: как двигать, затем модели и во сколько раз они крупнее, чем вылеплены.
local KIND: { [string]: { any } } = {
	lucky = { clover, "aura_clover", 1.6 },
	mythic = { flies, "aura_flies", 1.6 },
	haunted = { ghosts, "aura_ghosts", 1 },
	apocalyptic = { mane, "aura_mane", 1.05 },
	cosmic = { whale, "aura_whale", 1.2 },
	celestial = { wings, "aura_wings", 1.1 },
	shadow = { shade, "aura_shade", 1.1 },
	eternal = { crown, "aura_crown", 1.05 },
}

-- ---------- жизнь ----------

local list: { Aura } = {}
Aura.list = list

local function build(a: Aura, id: string)
	local rig = a.rig
	a.s, a.tick = rig.height / 10, math.random(0, 2) -- дальние считаются вразнобой
	a.w, a.l = rig.size.X / 2 / a.s, rig.size.Z / 2 / a.s
	a.fx, a.nodes, a.off, a.dots, a.dust = {}, {}, {}, {}, {}
	local row = KIND[id]
	for k = 2, #row, 2 do
		local source = Models:FindFirstChild(row[k]) :: Instance
		local fx = Rig.new(row[k], (source:GetAttribute("Size") :: Vector3).Y * a.s * row[k + 1]) :: any
		local nodes, off = {}, {}
		for _, node in fx.nodes do
			nodes[node.name], off[node.name] = node, node.offset.Position
		end
		for _, part in fx.model:GetChildren() do
			if part:IsA("BasePart") then
				part.CastShadow = false
			end
		end
		table.insert(a.fx, fx)
		table.insert(a.nodes, nodes)
		table.insert(a.off, off)
	end
	a.core = Make.anchor(CFrame.identity, Rig.root)
	a.core.Name = "Aura"
	local light = Instance.new("PointLight")
	light.Color, light.Range, light.Brightness, light.Shadows = Color3.fromHex(PetData.TIER[id].color), rig.height * 1.6, 0.35, false
	light.Parent = a.core
	row[1](a)
end

local function clear(a: Aura)
	for _, fx in a.fx do
		fx:destroy()
	end
	a.core:Destroy()
end

-- Вешает на зверя сияние ступени id. Живёт, пока жив зверь.
function Aura.new(rig: any, id: string)
	local size = rig.size.Y
	local a = { rig = rig, id = id, made = size, t = math.random() * 20, dt = 0, tick = 0, seed = math.random() * 50, rnd = Random.new(), go = 0, speed = 0, up = 0, turn = 0, wait = 0, tall = 10, head = 0 / 0, view = 0, mid = V3(0, 6, 0), ground = CFrame.identity, back = CFrame.identity } :: any
	if not Crest[rig.id] then
		return
	end
	build(a, id)
	table.insert(list, a)
	return a
end

-- Зовётся после того, как все звери встали на места, и до Rig.flush.
function Aura.update(dt: number)
	local eye = Workspace.CurrentCamera and (Workspace.CurrentCamera :: Camera).CFrame or CFrame.identity
	for i = #list, 1, -1 do
		local a: any = list[i]
		local rig = a.rig
		if not rig.model.Parent then
			clear(a)
			table.remove(list, i)
			continue
		end
		if abs(rig.height / 10 / a.s - 1) > 0.02 then -- зверь подрос
			clear(a)
			build(a, a.id)
		end
		local root = rawget(rig, "root") :: CFrame? -- у непоставленного зверя через метатаблицу нашлась бы папка Rig.root
		local at: CFrame? = rig.at or root
		if not at then
			continue
		end
		local up = rig.anim.up or 0
		local ground = at * CF(0, -up, 0)
		local gap = ground.Position - eye.Position
		-- Зверя убрали из вида или спрятали, пока он закрывает игрока: сияние прячется с ним.
		local hidden = root and (root.Position - at.Position).Magnitude > rig.height * 4 or rig.skin.LocalTransparencyModifier > 0.5
		local far = gap.Magnitude
		local seen = not hidden and far < GONE and (far < rig.height * 3 or gap:Dot(eye.LookVector) > -rig.height)
		-- Скорость и поворот по тому, как зверь на деле сдвинулся. Прыжок через полмира это не бег.
		local was = a.ground.Position
		local moved = (ground.Position - was).Magnitude
		local v = if moved < 40 and dt > 0 then moved / dt else 0
		v = max(v, rig.pace or 0)
		a.speed += (v - a.speed) * (1 - exp(-dt * 8))
		a.go += (clamp((a.speed - 12) / 50, 0, 1) - a.go) * (1 - exp(-dt * 6))
		local yaw = clamp(-a.ground.RightVector:Dot(ground.LookVector) / max(dt, 0.004), -3, 3)
		a.turn += ((if moved < 40 then yaw else 0) - a.turn) * (1 - exp(-dt * 6))
		a.ground, a.back, a.up = ground, ground:Inverse(), up / a.s
		a.t += dt
		a.wait += dt
		a.tick += 1
		-- На бегу искры держатся зверя: оставшись позади, они летели в лицо тем, кто в санях.
		local fast = a.speed > (if a.lock then 20 else 28)
		if a.lock ~= fast then
			a.lock = fast
			for _, e in a.dust do
				e.LockedToPart = fast
			end
		end
		local close = far < (if #list > 8 then CROWD else FAR)
		if a.close ~= (close and seen) then
			a.close = close and seen
			for _, e in a.dust do
				e.Enabled = a.close
			end
		end
		if not seen then
			for _, fx in a.fx do
				table.insert(Rig.moveParts, fx.skin)
				table.insert(Rig.moveFrames, ground * CF(0, -600, 0))
			end
			continue
		end
		-- Середина зверя без качки от дыхания; прыжок в ней остаётся. Стоя дышат медленно, поэтому и сглажено сильнее, чем на бегу.
		local soft = 0.45 + 1.4 * a.go
		local body = a.back * rig.nodes[1].world.Position / a.s - V3(0, a.up, 0)
		a.calm = if a.calm and a.calm.X == a.calm.X then a.calm:Lerp(body, 1 - exp(-dt * soft)) else body
		a.mid = a.calm + V3(0, a.up, 0)
		local see = a.back * eye.Position
		local side = math.atan2(see.X, see.Z)
		a.view += if a.view == 0 then side else ((side - a.view + pi) % (2 * pi) - pi) * (1 - exp(-dt * 2.5))
		if close or a.tick % 3 == 0 then
			local head = spot(a, Crest[rig.id].head).Y - a.up
			local line = Crest[rig.id]
			local top = max(spot(a, line[4]).Y, spot(a, line[6]).Y) + 0.8 - a.up
			a.ridge = if a.ridge then a.ridge + (top - a.ridge) * (1 - exp(-a.wait * soft)) else top
			a.tall = a.ridge + a.up -- чуть выше спины, дыхание сглажено
			a.crest = if a.crest then a.crest + (head - a.crest) * (1 - exp(-a.wait * (if head > a.crest then 1.5 else 0.03 + 0.6 * a.go))) else head
			a.head = a.crest + a.up -- темя: поднимается за головой, а назад почти не опускается, поэтому на кивки луна и кит не отвечают
			a.dt = min(a.wait, 0.1)
			a.wait = 0
			a.step(a)
			for _, fx in a.fx do
				fx:place(ground)
			end
			table.insert(Rig.moveParts, a.core)
			table.insert(Rig.moveFrames, (ground - ground.Position) + ground * (a.mid * a.s))
		else
			for _, fx in a.fx do
				table.insert(Rig.moveParts, fx.skin)
				table.insert(Rig.moveFrames, ground * fx.rest)
			end
		end
	end
end

return Aura
