--!strict
-- Перерождение: игрок отдаёт монеты и «Скорость», его поднимает, всё втягивается в него, взрыв света, он падает на колено и встаёт сильнее. Вокруг воет его команда.
-- Мир, приёмы и камера взяты у вылупления (Hatch, HatchWorld, HatchCam), игрока играет двойник (Double).
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shared = ReplicatedStorage:WaitForChild("Shared")
local PetData = require(Shared:WaitForChild("PetData"))
local Zones = require(Shared:WaitForChild("Zones"))
local Env = require(script.Parent.Env)
local Ui = require(script.Parent.Ui)
local L = require(script.Parent.L10n)
local Hud = require(script.Parent.Hud)
local State = require(script.Parent.State)
local Sound = require(script.Parent.Sound)
local World = require(script.Parent.World)
local Animator = require(script.Parent.Animator)
local Acting = require(script.Parent.Acting)
local Rig = require(script.Parent.Rig)
local Party = require(script.Parent.Party)
local Make = require(script.Parent.Make)
local Double = require(script.Parent.Double)
local HatchWorld = require(script.Parent.HatchWorld)
local HatchCam = require(script.Parent.HatchCam)
local Hatch = require(script.Parent.Hatch)

local Reborn = {}
local STAGE = Hatch.STAGE
local Show = setmetatable({}, { __index = Hatch.Show }) :: any
Show.__index = Show
local V2, V3, CF, A, rnd = Vector2.new, Vector3.new, CFrame.new, CFrame.Angles, math.random
local sin, cos, pi, exp, clamp, max = math.sin, math.cos, math.pi, math.exp, math.clamp, math.max
local WHITE, GOLD, BOLT = Color3.new(1, 1, 1), Color3.fromHex("FFD23D"), Color3.fromHex("FFE23D")
local AWAY = CF(0, -400, 0)

local TALL = 10 -- мера съёмки: в ней ключи камеры
local HILL = 1.3 -- высота пригорка
-- Секунды: пошли монеты, оторвался от земли, всё втягивается, взрыв, верхняя точка, удар о землю, число.
local OUT, LIFT, HUSH, HIT, TOP, LAND, NAME = 0.95, 1.6, 2.86, 3.32, 3.74, 4.2, 5.4
local TICK = 0.15 -- столько стоит каждая цифра
local MORE = 1.9 -- раньше этого нажатие сцену не закрывает: число ещё не ударило

local function soft(u: number): number
	u = clamp(u, 0, 1)
	return u * u * (3 - 2 * u)
end
local function span(t: number, a: number, b: number): number
	return soft((t - a) / (b - a))
end

---------------------------------------------------------------------------
-- Игрок
---------------------------------------------------------------------------
-- Ключи позы: чего в ключе нет, то ноль. hl kl левая нога, hr kr правая, al ar плечи вперёд, wl wr в стороны, fl fr локти, tip носки вниз, yaw куда смотрит.
local POSE: { { any } } = {
	{ 0, { kl = 0.08, kr = 0.08, al = 0.05, ar = 0.05, wl = 0.14, wr = 0.14, fl = 0.25, fr = 0.25, neck = -0.12, yaw = 0.16 } },
	{ 0.32, { al = -0.12, ar = -0.12, wl = 0.3, wr = 0.3, fl = 0.35, fr = 0.35, lean = -0.08, neck = 0.14, yaw = 0.16 } }, -- вдох
	{ 0.86, { hl = 1.02, kl = 1.5, hr = 0.9, kr = 1.42, al = 1.05, ar = 1.05, wl = -0.3, wr = -0.3, fl = 1.7, fr = 1.7, lean = 0.6, neck = -0.2, yaw = 0.1 } }, -- присел, собрал в кулаки
	{ 1.18, { hl = 0.62, kl = 0.95, hr = 0.54, kr = 0.9, al = 0.3, ar = 0.3, wl = 1.35, wr = 1.35, fl = 0.2, fr = 0.2, lean = -0.02, neck = 0.3, yaw = 0 } }, -- раскрылся
	{ 1.5, { hl = 0.5, kl = 0.78, hr = 0.44, kr = 0.74, al = 0.25, ar = 0.25, wl = 1.2, wr = 1.2, fl = 0.4, fr = 0.4, lean = -0.08, neck = 0.34 } },
	{ 1.74, { hl = 0.05, kl = 0.08, kr = 0.06, al = 0.05, ar = 0.05, wl = 1.05, wr = 1.05, fl = 0.35, fr = 0.35, lean = -0.14, neck = 0.28, tip = 0.45 } }, -- на носках
	{ 2.2, { hl = 0.34, kl = 0.7, hr = -0.12, kr = 0.4, al = -0.2, ar = -0.2, wl = 1.2, wr = 1.2, fl = 0.35, fr = 0.35, lean = -0.18, neck = 0.3, tip = 0.5 } },
	{ 2.8, { hl = 0.2, kl = 0.55, hr = -0.2, kr = 0.62, al = -0.3, ar = -0.3, wl = 1.5, wr = 1.5, fl = 0.2, fr = 0.2, lean = -0.2, neck = 0.32, tip = 0.5 } },
	{ 3.08, { hl = 1.7, kl = 2.2, hr = 1.55, kr = 2.1, al = 1.5, ar = 1.5, wl = -0.25, wr = -0.25, fl = 2, fr = 2, lean = 0.7, neck = -0.5, tip = 0.3 } }, -- сжался
	{ 3.3, { hl = 1.8, kl = 2.3, hr = 1.65, kr = 2.2, al = 1.55, ar = 1.55, wl = -0.3, wr = -0.3, fl = 2.1, fr = 2.1, lean = 0.8, neck = -0.55, tip = 0.3 } },
	{ 3.42, { hl = -0.3, kl = 0.5, hr = 0.3, kr = 0.35, wl = 1.75, wr = 1.75, fl = 0.05, fr = 0.05, lean = -0.42, neck = 0.6, tip = 0.5 } }, -- распахнулся
	{ 3.74, { hl = -0.1, kl = 0.6, hr = 0.35, kr = 0.7, al = 0.1, ar = 0.1, wl = 1.7, wr = 1.7, fl = 0.25, fr = 0.25, lean = -0.2, neck = 0.3, tip = 0.4, yaw = -0.12 } },
	{ 4.08, { hl = 0.95, kl = 1.05, hr = 0.05, kr = 0.8, al = 0.5, ar = 0.2, wl = 1.9, wr = 1.9, fl = 0.5, fr = 0.7, lean = 0.3, neck = -0.25, yaw = -0.35 } }, -- ищет землю
	{ LAND, { hl = 1.32, kl = 1.34, hr = 0.02, kr = 1.42, al = -0.5, ar = 1.3, wl = 0.8, wr = 0.05, fl = 0.4, fr = 0.05, lean = 1.12, neck = 0, yaw = -0.42 } }, -- колено и кулак
	{ LAND + 0.14, { hl = 1.42, kl = 1.46, hr = 0.08, kr = 1.56, al = -0.95, ar = 1.42, wl = 0.6, wr = 0.05, fl = 0.4, fr = 0.02, lean = 1.3, neck = 0, yaw = -0.42 } },
	{ LAND + 0.46, { hl = 1.32, kl = 1.36, hr = 0, kr = 1.46, al = -0.8, ar = 1.25, wl = 0.5, wr = 0.05, fl = 0.5, fr = 0.05, lean = 1.1, neck = 0.6, yaw = -0.42 } }, -- поднял голову
	{ LAND + 0.82, { hl = 0.86, kl = 0.98, hr = 0.42, kr = 1.2, al = 0.1, ar = 0.35, wl = 0.4, wr = 0.35, fl = 0.7, fr = 0.6, lean = 0.42, neck = 0.1, yaw = -0.24 } },
	{ LAND + 1.12, { hl = 0.1, kl = 0.12, hr = -0.12, kr = 0.1, al = -0.25, ar = -0.25, wl = 0.42, wr = 0.42, fl = 0.6, fr = 0.6, lean = -0.12, neck = 0.16, yaw = -0.06 } }, -- встал, грудь вперёд
	{ LAND + 1.5, { hl = 0.2, kl = 0.34, hr = 0.02, kr = 0.3, al = -0.2, ar = 0.5, wl = 0.4, wr = 0.2, fl = 0.8, fr = 2.1, lean = 0.12, neck = -0.05, yaw = -0.06 } }, -- замах кулаком
	{ LAND + 1.72, { hl = 0.06, kl = 0.04, hr = -0.1, kr = 0.04, al = -0.35, ar = 2.95, wl = 0.35, wr = 0.1, fl = 0.9, fr = 0.08, lean = -0.14, neck = 0.3, tip = 0.25, yaw = -0.1 } },
	{ LAND + 2.7, { hl = 0.08, kl = 0.1, hr = -0.1, kr = 0.1, al = -0.25, ar = 2.8, wl = 0.35, wr = 0.12, fl = 0.8, fr = 0.2, lean = -0.08, neck = 0.18, yaw = -0.06 } },
	{ LAND + 3.4, { hl = 0.08, kl = 0.1, hr = -0.1, kr = 0.1, al = -0.12, ar = -0.12, wl = 0.36, wr = 0.36, fl = 0.55, fr = 0.55, lean = -0.05, neck = 0.08, yaw = -0.04 } },
}
-- Руки, спина и шея доезжают пружиной: { частота, затухание }. Ноги идут точно по ключам, иначе стопа поедет.
local LAG: { [string]: { number } } = {
	al = { 22, 0.55 }, ar = { 22, 0.55 }, wl = { 19, 0.5 }, wr = { 19, 0.5 }, fl = { 24, 0.55 }, fr = { 24, 0.55 }, lean = { 27, 0.72 }, neck = { 18, 0.6 },
}

-- Высота над пригорком: тянет вверх плавно, взрыв подбрасывает, падает с разгоном.
local function hop(t: number): number
	if t < HUSH then
		return 3.3 * span(t, LIFT, HUSH + 0.1)
	elseif t < HIT then
		return 3.3 - 0.35 * span(t, HUSH, HIT)
	elseif t < TOP then
		return 2.95 + 1.65 * (1 - (1 - (t - HIT) / (TOP - HIT)) ^ 3)
	elseif t < LAND then
		return 4.6 * (1 - ((t - TOP) / (LAND - TOP)) ^ 2.3)
	end
	return 0
end

local function play(e: any, dt: number)
	local d: Double.Double? = e.hero
	local t = e.t
	local n, i = #POSE, 1
	while i < n - 1 and POSE[i + 1][1] <= t do
		i += 1
	end
	local w = POSE[i + 1][1] - POSE[i][1]
	local u = clamp((t - POSE[i][1]) / w, 0, 1)
	local p: { [string]: number } = {}
	for _, name in { "hl", "kl", "hr", "kr", "al", "ar", "wl", "wr", "fl", "fr", "lean", "neck", "tip", "yaw" } do
		local v = Acting.glide(POSE, i, u, w, function(key: any): number
			return key[2][name] or 0
		end)
		local lag = LAG[name]
		if lag then
			local s = e.lag[name]
			if not s then
				s = { v, 0 }
				e.lag[name] = s
			end
			for _ = 1, 3 do
				local h = dt / 3
				s[2] += ((v - s[1]) * lag[1] ^ 2 - 2 * lag[2] * lag[1] * s[2]) * h
				s[1] += s[2] * h
			end
			v = s[1]
		end
		p[name] = v
	end
	local up = hop(t)
	local air = clamp(up / 0.8, 0, 1)
	local breath = sin(t * 2.6)
	local calm = span(t, LAND + 2.7, LAND + 3.6) -- переминается, пока ждёт нажатия
	p.yaw += 0.1 * calm * sin(t * 0.9)
	p.hl += 0.07 * calm * (1 + sin(t * 1.1))
	p.kl += 0.16 * calm * (1 + sin(t * 1.1))
	p.neck += 0.06 * calm * sin(t * 0.7)
	p.al += 0.07 * calm * sin(t * 1.1)
	p.ar -= 0.07 * calm * sin(t * 1.1)
	local shake = sin(t * 61) * 0.02 * span(t, 2.1, 2.8) * (1 - span(t, HIT, HIT + 0.1)) -- дрожит от натуги
	e.up = up
	e.here = V3(0, HILL + up, 0)
	e.heart = V3(0, HILL + up + 3.2 - 0.6 * max(0, p.lean), 0)
	if not d then
		return
	end
	local k = if d.knees then 1 else 0.35 -- у старого тела нет колен: ноги почти прямые
	-- Передняя стопа стоит на месте, тело ходит над ней.
	local leg = d.legs[1]
	local front = leg.thigh * sin(p.hl * k) + leg.shin * sin((p.hl - p.kl) * k)
	local at = STAGE * CF(0, HILL - 0.03 + (if d.knees then 0 else -0.9 * span(t, LAND - 0.1, LAND) * (1 - span(t, LAND + 0.5, LAND + 1.1))), 0) * A(0, p.yaw, 0) * CF(shake, 0, front * (1 - air))
	Double.act(d, at, {
		hip = { p.hl * k, p.hr * k }, knee = { p.kl, p.kr }, arm = { p.al + 0.03 * breath, p.ar + 0.03 * breath }, wide = { p.wl, p.wr }, folds = { p.fl, p.fr }, fold = 0,
		lean = p.lean - 0.018 * breath, neck = p.neck + 0.02 * breath, tip = p.tip, hop = up,
	})
end

---------------------------------------------------------------------------
-- Команда: полукругом за спиной, крупные дальше от камеры
---------------------------------------------------------------------------
local ARC, FROM = 0.98, 0.48 -- сколько полукруга на каждую сторону и сколько пусто за спиной игрока
local function crew(e: any)
	local pets: { any } = {}
	for i, one in Party.parse(Env.player:GetAttribute("Team") :: string?) do
		if i <= 5 then
			local rig = Party.petRig(one.s, one.m, math.min(Party.reach(one, 4.8, 0.42), 11.5), 8.6, one.g)
			table.insert(pets, { rig = rig, h = rig.height })
			e.pets = pets
		end
	end
	table.sort(pets, function(a: any, b: any): boolean
		return a.h > b.h
	end)
	local rows: { { any } } = { {}, {} }
	for i, p in pets do
		table.insert(rows[i % 2 + 1], p)
	end
	for side, row in rows do
		-- Широкие звери отодвигают весь ряд. Не помещаются и так: все чуть мельче.
		local sum, push, k, broad = 0, 0, 1, 4
		for _, p in row do
			broad = max(broad, p.rig.full.X)
		end
		repeat
			sum = 0
			for _, p in row do
				p.r = 10.5 + (broad - 4) * push
				p.half = (p.rig.full.X * 0.88 + 0.8) / 2 / p.r
				sum += p.half * 2
			end
			push += 0.25
		until sum <= ARC * 0.92 or push > 1.25
		k = math.min(1, ARC / max(sum, 0.01))
		local gap = math.min(0.3, (ARC - sum * k) / max(1, #row))
		local a, sign = FROM, side * 2 - 3
		for _, p in row do
			p.rig:resize(k)
			p.h = p.rig.height
			a += p.half * k + gap / 2
			local far = max(p.r, 7.6 + p.rig.full.Z * 0.5) -- лапы не на склоне
			p.x, p.z = sin(a) * far * sign, cos(a) * far
			a += p.half * k + gap / 2
		end
	end
	for i, p in pets do
		local body = Acting.new(STAGE)
		local dir = V3(p.x, 0, p.z).Unit
		local yaw = math.atan2(p.x, p.z)
		local side = if p.x > 0 then 1 else -1
		local h, fly = p.h, p.rig.gait == "fly"
		local float = if fly then h * 0.12 else 0
		-- Волна сдвинула, постоял, увидел игрока и запрыгал. У каждого своя секунда.
		local hit = HIT + V3(p.x, 0, p.z).Magnitude / 90
		local back = dir * (1.1 + 5 / h)
		local x, z = p.x + back.X, p.z + back.Z
		local look = yaw * 0.72
		local stops: { any } = { { 0, p.x, p.z, y = float, yaw = look }, { hit, p.x, p.z, y = float, yaw = look }, { hit + 0.4, x, z, y = float, yaw = look, how = if fly then "fly" else "slide" } }
		local t = LAND + 0.5 + (i * 0.37) % 0.8
		table.insert(stops, { t, x, z, y = float, yaw = look })
		local heavy = clamp(h / 9, 0.5, 1.2)
		for n = 1, if h > 8 then 3 else 5 do
			local long = 0.3 + 0.16 * heavy + 0.03 * (n % 2)
			local rest = 0.24 + 0.3 * heavy + ((i * 3 + n * 5) % 7) * 0.06
			local near = 1 - n / 5
			local px, pz = p.x + back.X * near, p.z + back.Z * near
			local face = yaw * 0.45 + 0.16 * (if n % 2 == 0 then 1 else -1)
			if fly then
				table.insert(stops, { t + long, px, pz, y = float + h * 0.3, yaw = face, how = "fly" })
				table.insert(stops, { t + long * 2.2, px, pz, y = float, yaw = face, how = "fly" })
				t += long * 2.2 + rest * 0.5
			else
				table.insert(stops, { t + long, px, pz, yaw = face, how = "leap", high = clamp(h * 0.24, 1, 1.9) * (1 - 0.1 * (n % 3)), sink = 0.2 + 0.08 * heavy, set = 0.2 + 0.14 * heavy })
				t += long + rest + 0.25
			end
			table.insert(stops, { t, px, pz, y = float, yaw = face })
		end
		local cry = LIFT + 0.12 + (i * 0.29) % 0.5
		Acting.add(body, "look", 0.35 + i * 0.13, 1.1, 0.5, side)
		Acting.add(body, if i % 2 == 0 then "roar" else "howl", cry, 1.5, 1, side)
		Acting.add(body, "crouch", HUSH + 0.02 + i * 0.03, 1.05, 0.9)
		Acting.add(body, "land", LAND + 0.02 + i * 0.02, 0.5, 0.35)
		Acting.add(body, "tilt", LAND + 0.3 + i * 0.05, 0.7, 0.7, side)
		Acting.add(body, if h > 8 then "roar" else "shake", t - 0.1, 1.3, 0.9, side)
		p.body, p.where, p.over = body, Acting.path(stops), t + 1.6
	end
end

---------------------------------------------------------------------------
-- То, что он отдаёт: монеты и молнии
---------------------------------------------------------------------------
local moved, frames = Rig.moveParts, Rig.moveFrames
local function place(p: BasePart, at: CFrame)
	table.insert(moved, p)
	table.insert(frames, at)
end

local COUNT = 24
local function spiral(e: any)
	local list = {}
	for i = 1, COUNT do
		local o: any = { at = OUT + (i - 1) * 0.06, i = i, parts = {} }
		if i % 3 == 0 then
			-- Молния: два клина, перевёрнутых навстречу друг другу.
			for k = -1, 1, 2 do
				local p = Make.wedge(V3(0.24, 0.92, 0.5), STAGE * AWAY, BOLT, e.props)
				p.Material, p.CastShadow = Enum.Material.Neon, false
				table.insert(o.parts, { p, CF(0, 0.42 * k, 0.1 * k) * A(if k < 0 then pi else 0, 0, 0) })
			end
		else
			local model = e:prop("coin", 1, AWAY)
			for _, p in model:GetDescendants() do
				if p:IsA("BasePart") then
					p.CastShadow = false
					table.insert(o.parts, { p, (STAGE * AWAY * CF(0, 0.5, 0)):ToObjectSpace(p.CFrame) })
				end
			end
		end
		list[i] = o
		if i % 2 == 1 then
			e:cue(o.at, function()
				Sound.play("coin", 0.75 + i * 0.03, 0.32)
			end)
		end
	end
	local turn = 0
	e:live(function(t: number, dt: number)
		turn += (2.6 + 10.5 * span(t, 1.5, 3)) * dt
		local tight = span(t, 1.9, HUSH + 0.1)
		local core = e.heart
		for _, o in list do
			local age = t - o.at
			local gone = (t - HUSH - (o.i % 6) * 0.018) / 0.24
			if age < 0 or gone >= 1 then
				if o.on ~= false then
					o.on = false
					for _, one in o.parts do
						place(one[1], STAGE * AWAY)
					end
				end
				continue
			end
			o.on = true
			o.turn = o.turn or turn
			local a = turn - o.turn + o.i % 2 * pi
			-- Из груди наружу и вниз, к коленям, оттуда вокруг него вверх.
			local y = -2.4 * sin(clamp(age / 0.9, 0, 1) * pi / 2) + 7.2 * (1 - exp(-max(0, age - 0.35) * 0.8))
			local r = (1 - exp(-age * 3)) * (3.7 + 0.12 * y) * (1 - 0.36 * tight)
			local rel = V3(sin(a) * r, y - 0.6 * tight + 0.4 * r * cos(a), cos(a) * r) -- кольца наклонены: спереди идут ниже лица
			local k = 1 - clamp(gone, 0, 1) ^ 2.2
			local at = STAGE * CF(core + rel * k) * A(0, a + pi / 2 + t * 2.4 + o.i, 0) * A(0.3 * sin(t * 3 + o.i), 0, 0.25)
			for _, one in o.parts do
				place(one[1], at * one[2])
			end
		end
	end)
end

-- Камни вокруг пригорка: поднимаются вместе с ним, взрыв их разносит.
local function stones(e: any)
	for i = 1, 11 do
		local a, r, s = (i * 4 % 11 - 5) * 0.42, 5.2 + i % 4 * 1.3, 0.5 + rnd() * 0.7
		local p = e:shard(V3(s, s * 1.2, s * 0.9), AWAY, e.zone.ground:Lerp(e.zone.side, 0.3 + rnd() * 0.5))
		local on, high, gone = LIFT + 0.1 + i * 0.06, 1.8 + (i * 1.7) % 3, false
		local low = max(0, 1.1 - (r - 3) * 0.2)
		e:live(function(t: number)
			if gone then
				return
			end
			local up = span(t, on, HUSH + 0.2)
			local y = low + high * up + 0.12 * sin(t * 5 + i) * up
			local wind = a + 0.5 * up
			e:put(p, CF(sin(wind) * r, y, cos(wind) * r) * A(up * 1.4 + i, up * 1.1, i))
			if t >= HIT then
				gone = true
				e:toss(p, V3(sin(wind), 0.55 + rnd() * 0.4, cos(wind)) * (26 + rnd() * 16))
			end
		end)
	end
end

---------------------------------------------------------------------------
-- Взрыв
---------------------------------------------------------------------------
local RING = 26
local function blast(e: any)
	-- Вал земли расходится от пригорка и гаснет.
	local ring = {}
	for i = 1, RING do
		ring[i] = Make.wedge(V3(1, 1, 1), STAGE * AWAY, e.zone.ground:Lerp(WHITE, 0.1 + 0.14 * (i % 2)), e.props)
		ring[i].CastShadow = false
	end
	local star, halo = e:orb("star", WHITE, 1), e:orb("glow", Color3.fromHex("FFE9A0"), 1)
	local shafts = {}
	for i, wide in { 20, 10, 4 } do
		shafts[i] = { s = HatchWorld.shaft(e, if i == 3 then WHITE else GOLD:Lerp(WHITE, 0.2 * i), e.props), wide = wide }
	end
	e:live(function(t: number)
		local core = e.heart
		-- Последняя искра в темноте, из неё и вырывается свет.
		local spark = span(t, HUSH + 0.14, HIT) * (1 + 0.2 * sin(t * 40))
		local big = clamp((t - HIT) / 0.09, 0, 1) * (1 - span(t, HIT + 0.09, HIT + 0.55))
		local at = CF(core + (STAGE:PointToObjectSpace(Env.camera().CFrame.Position) - core).Unit * 2.4)
		e:put(star, if (t < HIT and spark > 0) or big > 0 then at else AWAY)
		e:put(halo, if big > 0 then CF(core) else AWAY)
		HatchWorld.size(star, if t < HIT then 2.2 * spark else 24 * big)
		HatchWorld.size(halo, 34 * big ^ 0.6)
		local wave = (t - HIT) / 0.85
		for i, p in ring do
			local r = 3 + 34 * (1 - (1 - clamp(wave, 0, 1)) ^ 1.7)
			local a = i / RING * pi * 2
			-- Передние звенья у самой камеры не нужны: они закрыли бы низ кадра.
			if wave < 0 or wave >= 1 or r > 8 and cos(a) < 0 then
				e:put(p, AWAY)
				continue
			end
			local high = (2.5 + 0.7 * sin(i * 2.7)) * (1 - wave) ^ 1.3 * clamp(wave * 9, 0.2, 1)
			p.Size = V3(2 * pi * r / RING * 1.06, high, 1.4 + 2.6 * wave)
			e:put(p, CF(sin(a) * r, high / 2 - 0.35 * wave + 0.9 * clamp(1 - r / 11, 0, 1), cos(a) * r) * A(0, a, 0))
		end
		-- Столб в небо: вспыхнул во всю ширину и сжался в нить.
		local on = clamp((t - HIT) / 0.07, 0, 1)
		local left = 1 - span(t, HIT + 0.25, HIT + 1.25)
		for i, o in shafts do
			local beam = o.s.beam
			beam.Width0, beam.Width1 = o.wide * left * (1.1 + 0.08 * sin(t * 30 + i)), o.wide * left
			beam.Transparency = NumberSequence.new(1 - on * left ^ 0.5 * (0.45 + 0.17 * i))
			e:put(o.s.top, CF(0, 100, 3))
			e:put(o.s.foot, CF(0, -76, 3))
		end
	end)
	e:cue(HIT, function()
		e.lit = true
		e:flash(WHITE)
		e:boom(5, "smash", 0.72)
		e:boom(0, "boost", 0.8)
		Sound.bend(1)
		e.world.washTo = 0
		e.world.light = 0.5
		HatchWorld.reveal(e.world)
		e:burst(e.heart, 18, GOLD, 34, 0.9)
		e:dust(e.zone.ground, 22, V3(0, 0.6, 0))
		e:gust(Vector3.zero, 0.9)
	end)
end

---------------------------------------------------------------------------
-- Число: было, стало
---------------------------------------------------------------------------
local function mult(x: number): string
	return "×" .. L.num(x)
end
local function caption(e: any)
	local o = e.o
	local f = Ui.box(e.back, UDim2.fromScale(0.5, 0.79), UDim2.fromOffset(900, 220), V2(0.5, 0.5))
	local was, will = mult(o.was), mult(o.will)
	local a, z = Ui.wide(was, 74), Ui.wide(will, 118)
	local x = -(a + z + 96) / 2
	local gain = L.t("rebirth_gain")
	local c: any = { shown = 0, steps = clamp(math.round((o.will - o.was) * 10), 1, 10) }
	c.was = Ui.text(f, was, UDim2.new(0.5, x + a / 2, 0, 66), UDim2.fromOffset(a + 30, 100), 74, { anchor = V2(0.5, 0.5), over = true })
	c.arrow = Ui.pic(f, "arrow", UDim2.new(0.5, x + a + 48, 0, 66), UDim2.fromOffset(62, 62), nil, V2(0.5, 0.5))
	c.will = Ui.text(f, was, UDim2.new(0.5, x + a + 96 + z / 2, 0, 60), UDim2.fromOffset(z + 40, 140), 118, { anchor = V2(0.5, 0.5), over = true, color = Ui.C.yellow })
	c.gain = Ui.text(f, gain, UDim2.new(0.5, 0, 0, 142), UDim2.fromOffset(860, 46), Ui.fitpx(gain, 840, 36, true), { anchor = V2(0.5, 0.5), over = true })
	c.pops = { { c.was, 0 }, { c.arrow, 0.1 }, { c.will, 0.18 }, { c.gain, 0.26 } }
	c.slam = 0.42 + TICK * c.steps
	if o.slot then
		table.insert(c.pops, { Ui.tag(f, L.t("rebirth_slot"), UDim2.new(0.5, 0, 0, 194), 27, Ui.C.pink, V2(0.5, 0.5), -2), c.slam + 0.3 })
	end
	for _, one in c.pops do
		one[3] = Ui.scale(one[1], 0)
	end
	e.text = c
end
-- Выскочил, перелетел размер и сел.
local function pop(t: number): number
	return if t <= 0 then 0 else 1 - exp(-t * 13) * cos(t * 21)
end
local function count(e: any, t: number)
	local c = e.text
	for _, one in c.pops do
		one[3].Scale = pop(t - one[2])
	end
	local n = clamp(math.floor((t - 0.42) / TICK) + 1, 0, c.steps)
	if n ~= c.shown then
		c.shown, c.since = n, t
		c.will.Text = mult(e.o.was + (e.o.will - e.o.was) * n / c.steps)
		if n < c.steps then
			Sound.play("click", 0.8 + 0.18 * n)
		else
			Sound.play("win")
			e:boom(1.2, "land", 1.2)
			e:burst(e.heart + V3(0, 3.4, 0), 6, GOLD, 9, 0.35, true)
		end
	end
	if c.since then
		-- Щелчок подбрасывает цифры, последний бьёт.
		local s, last = t - c.since, c.shown == c.steps
		c.pops[3][3].Scale = 1 + (if last then 0.75 else 0.16) * exp(-s * (if last then 9 else 16)) * cos(s * (if last then 17 else 24))
		c.will.Rotation = (if last then 7 else 3 * (c.shown % 2 * 2 - 1)) * exp(-s * 8) * cos(s * 19)
	end
end

---------------------------------------------------------------------------
-- Сцена
---------------------------------------------------------------------------
local SHOTS = {
	{ t = 0, turn = 0.4, high = 0.44, look = 0.4, see = 1.12 },
	{ t = 0.9, turn = 0.34, high = 0.38, look = 0.4, see = 1 },
	{ t = 1.55, turn = 0.24, high = 0.26, look = 0.5, see = 1.24 },
	{ t = 2.75, turn = -0.36, high = 0.18, look = 0.32, see = 1.4, fov = 48 },
	{ t = 3.28, turn = -0.44, high = 0.3, look = 0.26, see = 0.95, fov = 44 },
	{ t = 3.6, turn = -0.42, high = 0.34, look = 0.2, see = 2, fov = 46 },
	{ t = 4.16, turn = -0.34, high = 0.3, look = 0.28, see = 1.2, fov = 42 },
	{ t = 4.8, turn = -0.14, high = 0.3, look = 0.3, see = 0.92 },
}

local function build(e: any)
	local zone = e.zone
	e:disc(e.R, 3, CF(0, -1.5, 0), zone.ground)
	-- Пригорок: три утопленных шара, край выходит пологий и неровный.
	for i, m in { { 24, 0, 0, 0 }, { 19, -5.5, 3, 0.45 }, { 17, 5, 4.5, 0.6 } } do
		e:ball(V3(m[1], 7, m[1] * 0.86), CF(m[2], HILL - 3.5 - m[4], m[3]) * A(0, i, 0), zone.ground)
	end
	for i, x in { -0.8, 0.86, -1.7, 1.75 } do
		local id = zone.id .. "_" .. ({ "a", "b", "c", "a" })[i]
		local tree = e:prop(id, Rig.tall(id), CF(x * 21, -0.75, 20 - i % 2 * 3) * A(0, i * 1.7, 0))
		table.insert(e.plants, { p = tree, k = 0.4 })
	end
	crew(e)
	e.unit = 2 * TALL
	e.world = HatchWorld.new(e, zone.id, e.folder)
	e.folder.Parent = Rig.root
	e.props = Instance.new("Folder")
	e.props.Parent = e.folder
	e.hero = Double.cast()
	-- Днём, потом мир темнеет: светит только то, что вышло из игрока.
	local w = e.world
	w.light, w.want, w.wash = 0.9, 0.95, Color3.fromHex("5A6BFF")
	spiral(e)
	stones(e)
	blast(e)
	local lamp: PointLight = e:glow(e.heart, Color3.fromHex("FFD88A"), 18, 0)
	local sparks = Make.soft(lamp.Parent :: Instance, { tex = "glow", colors = { "FFF3B0", "FFC23D" }, size = 0.5, rate = 26, life = 1.2, speed = 5, up = 5, glow = 1 })
	sparks.Enabled = false
	e:live(function(t: number)
		e:put(lamp.Parent, CF(e.heart))
		sparks.Enabled = t > OUT and t < HUSH
		lamp.Brightness = if t < HUSH then 2.2 * span(t, OUT, 2) * (1 + 0.12 * sin(t * 23)) elseif t < HIT then 2.2 - 1.5 * span(t, HUSH, HUSH + 0.2) else 5 * (1 - span(t, HIT, HIT + 1.6))
		if t < HIT then
			w.want = 0.95 - 0.68 * span(t, 0.7, 1.7) - 0.12 * span(t, 1.7, 2.6) - 0.13 * span(t, HUSH, HUSH + 0.12)
			w.washTo = 0.55 * span(t, 0.8, 1.8)
		elseif t < HIT + 1.2 then
			w.want = 0.6 + 0.4 * span(t, HIT + 0.2, HIT + 0.9) -- день наступает следом за столбом, иначе его на светлом небе не видно
		end
	end)
	e:cue(0.3, function()
		Sound.voice("bo", "breath", nil, 0.5)
	end)
	e:cue(1.2, function()
		Sound.bend(0.5)
		e:boom(0.3, "zone", 0.62)
	end)
	e:cue(LIFT, function()
		e:puff_(V3(0, HILL, 0), 9, 1.5, 11)
		e:boom(0.7, "nitro", 0.85)
	end)
	e:cue(LIFT + 0.5, function()
		if #e.pets > 0 then
			e:boom(0.6, "wild", 0.85)
		end
	end)
	e:cue(2.4, function()
		e:gust(V3(0, 0, 60), 0.3)
		e:boom(0.9, "bo_growl", 0.8)
	end)
	e:cue(LAND, function()
		e:slam(V3(0, HILL * 0.4, 0), 1.1, "smash")
		e:boom(2.4, "land", 0.7)
	end)
	e:cue(LAND + 0.75, function()
		if #e.pets > 0 then
			Sound.play("tame", 1.1, 0.7)
		end
	end)
end

function Reborn.begin(o: { was: number, will: number, slot: boolean }): any
	local zone = Zones.list[Zones.indexAt(if State.data then State.data.best else 0)]
	local e: any = setmetatable({
		o = o, zone = zone, stage = STAGE, tall = TALL, wide = 18, long = 6, R = 24, yawTo = 0, unit = 20, time = NAME, clock = 0, t = 0, phase = "act",
		pet = { rarity = 3 }, show = 2, rare = GOLD, tint = GOLD, rainbow = false, act = { shots = SHOTS, hero = { turn = 0.16, high = 0.34, look = 0.1, see = 1.22 } }, -- поля, которые читают HatchWorld и HatchCam
		lives = {}, cues = {}, fly = {}, turn = {}, plants = {}, pets = {}, lag = {}, here = V3(0, HILL, 0), heart = V3(0, HILL + 3, 0), done = false,
	}, Show)
	e.folder = Instance.new("Folder")
	e.folder.Name = "Hatch"
	e.props = e.folder
	local ok, err = pcall(function()
		build(e)
		Hatch.panel(e)
		e:step(0)
	end)
	if not ok then
		e:destroy()
		error(err, 0)
	end
	return e
end

function Show.step(e: any, dt: number)
	e.clock += dt
	e.t += dt
	local t = e.t
	play(e, dt)
	e:drift(dt)
	e:tick(t, dt)
	for _, p in e.pets do
		p.body.t, p.body.free = t, t > p.over
		local at, mood, speed = Acting.follow(p.body, p.rig.anim, p.where(t))
		Animator.step(p.rig, dt, STAGE * at, mood :: any, speed)
	end
	if t >= NAME and not e.named then
		e.named = true
		caption(e)
	end
	if e.named then
		count(e, t - NAME)
	end
	e.skip.frame.Visible = not e.named and t > 0.5
	e.more.Visible = e.named == true and t > NAME + MORE
	HatchCam.step(e, dt)
	HatchWorld.step(e.world, dt)
end

function Show.tap(e: any)
	if e.named and e.t > NAME + MORE then
		e.done = true
	end
end
-- «Пропустить»: сразу к числу. Он уже стоит, мир светлый.
function Show.hurry(e: any)
	if e.named then
		return
	end
	table.clear(e.cues)
	table.clear(e.lag)
	e.t = NAME
	if not e.lit then
		e.lit = true
		Sound.bend(1)
		HatchWorld.reveal(e.world)
	end
	e.world.washTo, e.world.washed, e.world.light = 0, 0, 0.9
end

function Show.destroy(e: any)
	World.gloom = 0
	Sound.bend(1)
	e.folder:Destroy()
	if e.hero then
		Double.destroy(e.hero)
	end
	for _, p in e.pets do
		p.rig:destroy()
	end
	if e.back then
		e.back:Destroy()
	end
end

-- Ждёт, пока игрок не закроет сцену.
function Reborn.show(o: { was: number, will: number, slot: boolean })
	local over = false
	Hud.fade(function()
		task.spawn(function()
			Hatch.play(function(): any
				return Reborn.begin(o)
			end)
			over = true
		end)
	end)
	while not over do
		task.wait()
	end
end

return Reborn
