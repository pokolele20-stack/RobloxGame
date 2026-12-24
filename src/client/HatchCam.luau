--!strict
-- Камера вылупления. Появления нового вида дают съёмку ключами shots, старые прежними числами cam. Описание: docs/hatch.md.
local Env = require(script.Parent.Env)
local Fx = require(script.Parent.Fx)
local Acting = require(script.Parent.Acting)

local Cam = {}
local V3 = Vector3.new
local clamp, sin, cos, exp, tan, rad = math.clamp, math.sin, math.cos, math.exp, math.tan, math.rad
local HERO = { 0.42, 0.34, 0.86, 0.5 } -- поворот камеры, её высота и взгляд в ростах зверя, расстояние: для старых появлений
Cam.HERO = HERO

local function soft(u: number): number
	u = clamp(u, 0, 1)
	return u * u * (3 - 2 * u)
end

-- Ключ съёмки. t секунда, turn сторона (0 спереди, плюс: камера уходит к +X, это левый край кадра и правый бок зверя), high высота камеры и look куда смотрит, в ростах зверя,
-- see сколько ростов видно по высоте кадра (0.4 крупно морда, 1.45 весь зверь с подписью), node смотреть на кость, on насколько камера идёт за зверем (1 целиком, 0 стоит на месте),
-- side сдвиг взгляда вправо в ростах, fov, roll наклон, cut склейка.
export type Shot = { t: number, turn: number?, high: number?, look: number?, see: number?, node: string?, on: number?, side: number?, fov: number?, roll: number?, cut: boolean? }
export type Hero = { turn: number?, high: number?, look: number?, see: number?, side: number? }

-- Последний кадр: зверь занимает две трети высоты, лапы над подписью. На узком экране камера отходит, чтобы он вошёл по ширине.
function Cam.hero(e: any): Shot
	local h: Hero = e.act.hero or {}
	local view = Env.view()
	local plan = (h.see or 1.38) * (if e.tier then 1.19 else 1) -- у ступеней под именем ещё ряд умений: зверь выше и чуть мельче
	local see = math.max(plan, e.wide * 1.2 / (view.X / view.Y) / e.tall)
	return { t = e.time, turn = h.turn or 0.42, high = h.high or 0.3, look = (h.look or 0.36) - (if e.tier then 0.13 else 0) + (see - plan) * (if e.tier then 0.14 else 0.26), see = see, side = h.side or 0, on = 1 }
end

local NAMES = 9
local function build(e: any): { { any } }
	local groups: { { any } } = {}
	local keys = table.clone(e.act.shots)
	table.insert(keys, Cam.hero(e))
	local last: any = nil
	for _, s in keys do
		if not last or s.cut then
			local fresh: { any } = {}
			table.insert(groups, fresh)
		end
		local fov = s.fov or 40
		local dist = (s.see or 1.4) * e.tall / (2 * tan(rad(fov / 2)))
		local key = { s.t, s, { s.turn or 0.3, (s.high or 0.3) * e.tall, dist, (s.look or 0) * e.tall, fov, s.roll or 0, 0, 0, 0 } }
		table.insert(groups[#groups], key)
		last = s
	end
	return groups
end

local function shots(e: any, dt: number): (Vector3, Vector3, number, number)
	local groups = e.reel
	if not groups then
		groups = build(e)
		e.reel = groups
	end
	local g = 1
	while groups[g + 1] and groups[g + 1][1][1] <= e.t do
		g += 1
	end
	local keys = groups[g]
	local i = 1
	while keys[i + 1] and keys[i + 1][1] <= e.t do
		i += 1
	end
	if g ~= e.reelAt then
		e.reelAt, e.track = g, {}
	end
	-- Точка, вокруг которой стоит каждый ключ: место зверя или его кость. Она сама догоняет плавно.
	local here = e.here or Vector3.zero
	for k = math.max(1, i - 1), math.min(#keys, i + 2) do
		local s: any, v = keys[k][2], keys[k][3]
		local name = s.node or "*"
		local p = V3(here.X, math.max(0, here.Y), here.Z)
		if s.node and e.rig.index[s.node] then
			p = (e.stage:Inverse() * e.rig:node(s.node)).Position
			if p.Y < -100 then
				p = here
			end
		end
		local was = e.track[name]
		local now = if was then was[1]:Lerp(p, 1 - exp(-dt * 11)) else p
		if not was or was[2] ~= e.clock then
			e.track[name] = { now, e.clock }
		else
			now = was[1]
		end
		local on = s.on or 1
		v[7], v[8], v[9] = now.X * on, now.Y * (if s.node then 1 else on), now.Z * on
	end
	local a, b = keys[i], keys[i + 1]
	local v = table.create(NAMES, 0)
	for k = 1, NAMES do
		local function read(key: any): number
			return key[3][k]
		end
		v[k] = if b and e.t > a[1] then Acting.glide(keys, i, (e.t - a[1]) / (b[1] - a[1]), b[1] - a[1], read) else read(a)
	end
	-- После имени камера дышит: чуть обходит зверя и подходит.
	local late = math.max(0, e.t - e.time)
	local turn, dist = v[1] + 0.13 * sin(late * 0.42), v[3] * (1 - 0.035 * soft(late / 5))
	if e.up_ then
		dist *= e.up_.zoom
		turn += e.up_.swing
	end
	local side = (a[2].side or 0) * e.tall
	if b and e.t > a[1] then
		side += ((b[2].side or 0) * e.tall - side) * soft((e.t - a[1]) / (b[1] - a[1]))
	end
	local right = V3(-cos(turn), 0, -sin(turn)) * side
	local focus = V3(v[7], 0, v[9]) + right
	local pos = focus + V3(sin(turn) * dist, v[2], -cos(turn) * dist)
	local to = focus + V3(0, v[8] + v[4], 0)
	return V3(pos.X, math.max(0.7, pos.Y), pos.Z), to, v[5], v[6]
end

local function old(e: any, dt: number): (Vector3, Vector3)
	local hero = e.act.hero or HERO[1]
	local keys = e.act.cam
	local last = { e.time, hero, HERO[2], HERO[3], HERO[4] }
	local a, b = keys[1], keys[1]
	for i = 1, #keys + 1 do
		local k = keys[i] or last
		b = k
		if e.t < k[1] then
			break
		end
		a = k
	end
	local u = if b[6] or a == b then 0 else soft((e.t - a[1]) / (b[1] - a[1])) -- шестым в ключе true: склейка, а не проезд
	local yaw = a[2] + (b[2] - a[2]) * u + 0.16 * sin(math.max(0, e.t - e.time) * 0.45)
	local high, far, look = (a[3] + (b[3] - a[3]) * u) * e.tall, (a[4] + (b[4] - a[4]) * u) * e.far, (a[5] + (b[5] - a[5]) * u) * e.tall - e.far * 0.055 + e.up
	-- К последнему кадру зверь целиком в экране: поправка измерена по картинке.
	local fit = soft((e.t - e.time + 0.8) / 0.8)
	far *= 1 + (e.fit[3] - 1) * fit
	look += e.fit[2] * e.unit * fit
	high += e.fit[2] * e.unit * fit
	local p = e.here or Vector3.zero
	local spot = V3(p.X, math.max(0, p.Y), p.Z) * 0.45
	if e.up_ then
		far *= e.up_.zoom
		yaw += e.up_.swing
	end
	if a ~= e.lastKey and a[6] then
		e.spot = spot
	end
	e.lastKey = a
	e.spot = e.spot:Lerp(spot, 1 - exp(-dt * 7))
	return V3(sin(yaw) * far, high, -cos(yaw) * far) + e.spot * 0.5, V3(0, look, 0) + e.spot
end

-- Яйцо: близко и чуть сверху, с каждым ударом ближе. Перед раскрытием камера опускается к помосту и наезжает.
local function egg(e: any): (Vector3, Vector3)
	local tense = if e.phase == "brace" then soft(e.t / math.max(0.4, e.span - 0.1)) else 0
	local long = if e.span and e.span > 1 then 1 else 0.45
	local yaw = 0.3 + 0.1 * sin(e.clock * 0.6) - 0.22 * tense * long
	e.seen = yaw
	-- Ближе с каждым ударом и ещё ближе, когда из дыры смотрит глаз.
	local n = e.n
	local near = if n and n.eye then math.clamp(n.eye.near, 0, 1) else 0
	local far = 14.4 - math.min(e.hits or 0, 6) * 0.22 - e.kick * 1.2 - 1.1 * near - (3.2 - 0.6 * (1 - near)) * tense * long
	local high, look = 4.6 - 3.4 * tense * long, 3.75 + 0.5 * tense * long
	return V3(sin(yaw) * far, high, -cos(yaw) * far), V3(0, look, 0)
end

function Cam.step(e: any, dt: number)
	local cam = Env.camera()
	local pos, to, fov, roll = Vector3.zero, Vector3.zero, 40, 0
	if e.phase == "act" then
		if e.act.shots then
			pos, to, fov, roll = shots(e, dt)
		else
			pos, to = old(e, dt)
		end
		-- От яйца камера перетекает в первый ключ появления, если там не склейка.
		local was = e.left
		if was and not (e.act.shots and e.act.shots[1].cut) and e.t < 0.45 then
			local k = soft(e.t / 0.45)
			pos, to, roll = was[1]:Lerp(pos, k), was[2]:Lerp(to, k), was[3] + (roll - was[3]) * k
		end
	else
		pos, to = egg(e)
		roll = if e.n then e.n.roll else 0
		e.left = { pos, to, roll }
	end
	e.gap = (to - pos).Magnitude -- от камеры до того, на что она смотрит: Hatch.veer
	cam.CameraType = Enum.CameraType.Scriptable
	cam.FieldOfView = fov
	cam.CFrame = CFrame.lookAt(e.stage * pos, e.stage * to) * CFrame.Angles(0, 0, roll) * Fx.shakeOffset(dt)
end

return Cam
