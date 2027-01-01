--!strict
-- Морозный нарвал. Характер: рыцарь с копьём, галантный и хвастливый. Главный миг: подбросил хвостом ледяной шар через голову и насадил его на рог.
-- Как плывут киты на самом деле: хвост ходит вверх и вниз, а не вбок. Волна рождается в пояснице и бежит к лопастям, лопасть отстаёт от хвоста на четверть взмаха и поэтому всё время отталкивает воду назад.
-- Толкают оба маха, вниз сильнее. Хвост пошёл вниз, тело отвечает вверх: нос вынырнул, проплыл дугой, упал и вспорол снег брюхом. Грудными плавниками не гребут: ими рулят, на скорости прижимают к бокам.
-- Числа в мерках модели; у посадки, схода и трюка в studs земли.
local Fx = require(script.Parent.Parent.Fx)
local Kit = require(script.Parent.Kit)
local Make = require(script.Parent.Parent.Make)
local Saddle = require(script.Parent.Saddle)
local Sea = require(script.Parent.Sea)
local Stance = require(script.Parent.Parent.Stance)
local V3, CF, A = Vector3.new, CFrame.new, CFrame.Angles
local sin, cos, pi, max, min, abs, clamp, exp = math.sin, math.cos, math.pi, math.max, math.min, math.abs, math.clamp, math.exp
local wave, hill, keys, ease, near = Kit.wave, Kit.hill, Kit.keys, Kit.ease, Kit.near
local step_, flipX = Sea.step, Sea.flip
local LONG = 4.7 -- трюк, секунды

local SPRAY: Make.Burst = { color = Color3.fromHex("8FC9EA"), color2 = Color3.fromHex("D3ECF9"), size = 1.7, life = 0.6, speed = 17, smoke = true, glow = 0, spread = 24, drag = 1.5, gravity = 26 }
local CLOD: Make.Burst = { color = Color3.fromHex("8CC6E8"), color2 = Color3.fromHex("CDE9F8"), size = 0.5, life = 0.7, speed = 26, smoke = true, glow = 0, spread = 26, gravity = 70 }
local SHARD: Make.Burst = { color = Color3.fromHex("62C4F0"), color2 = Color3.fromHex("BEEBFF"), size = 0.8, life = 0.95, speed = 26, smoke = true, glow = 0, spread = 180, gravity = 42 }
local PUFF: Make.Burst = { color = Color3.fromHex("BFE2F4"), color2 = Color3.new(1, 1, 1), size = 2.6, life = 0.6, speed = 13, smoke = true, glow = 0, spread = 180, drag = 2, gravity = 4 }
local FLAKE: Make.Burst = { color = Color3.fromHex("A5DBF5"), color2 = Color3.fromHex("E4F6FF"), size = 0.45, life = 1.1, speed = 3, smoke = true, glow = 0, spread = 60, gravity = 22 }
local BLOW: Make.Burst = { color = Color3.fromHex("8ED1F2"), color2 = Color3.fromHex("DDF3FC"), size = 0.9, life = 0.6, speed = 21, smoke = true, glow = 0, spread = 9, gravity = 44 }

local Narwhal: any = {
	height = 9, run = 38, soak = 0.55, nose = 11, zoom = 22, bounce = 11, bow = 0.5, turn = 0.9, room = 19, spring = 1.05, loft = 0.18, settle = 0.24, off = 7.2, print = 0, fidget = true, bye = true, close = 0.96, touch = 0.9,
	seat = V3(0, 5.08, -0.35), grip = { V3(0.62, 4.98, -1.75), V3(0.62, 4.96, -1.5) }, reins = true, wide = 2.4, hang = V3(2.05, -1.35, -0.75), legs = {},
	pad = { { 0, 5.32, -1.1, 1 }, { 0, 5.21, -0.6, 0.9 }, { 0, 5.28, -0.2, 0.7 }, { 0, 4.8, 0.3, 0.4 }, { 0, 5.3, 0.78, 0.2 }, { 0.5, 4.7, -0.8, 1 }, { -0.5, 4.7, -0.8, 1 }, { 0.5, 4.9, -0.3, 0.8 }, { -0.5, 4.9, -0.3, 0.8 }, { 0.5, 4.5, 0.3, 0.4 }, { -0.5, 4.5, 0.3, 0.4 } },
	gaits = { -- шаг это один полный взмах хвоста
		{ name = "walk", gait = { from = 0, rate = function(v) return 0.55 + 0.04 * v end, duty = 0.5, high = {}, curl = {}, hit = 0, off = {} } },
		{ name = "gallop", gait = { from = 14, rate = function(v) return 1.05 + 0.016 * v end, duty = 0.5, high = {}, curl = {}, hit = 0, off = {} } },
	},
	soft = {},
	poses = {},
}
local P = Narwhal.poses

---------------------------------------------------------------------------
-- Хвост и плавники
---------------------------------------------------------------------------
-- t1 t2 t3: три сустава хвоста, вниз; ty: весь хвост влево; tw: лопасти сложены вверх. fs: плавники назад, fd: вниз, fl fr: добавка вниз каждому, ft: развернуты ребром.
local DEFAULT: { [string]: number } = { t1 = 0.25, t2 = 0.3, t3 = 0.35, ty = 0, tw = 0, fs = 0, fd = 0, fl = 0, fr = 0, ft = 0, fold = 0, ll = 0, lr = 0 } -- ll lr: плавник положен горкой
local function tailAt(b: any, p: Vector3): Vector3 -- точка лопасти в осях земли под зверем
	return Kit.bone(b, "Tail3") * (p * b.s - b.homes.Tail3)
end
local function tread(b: any, side: number): Vector3 -- куда встаёт стопа на лопасти
	return tailAt(b, V3(side * 1.05, 7.6, 6.7))
end
local SHARE = { 0.64, 0.24, 0.12 }
function Narwhal.finish(o: any, b: any, dt: number)
	for k, v in DEFAULT do
		o[k] = o[k] or v
	end
	local tail = b.tail or Sea.chain(b, { { "Tail", 4.6, 0.62 }, { "Tail2", 4.2, 0.55 }, { "Tail3", 3.8, 0.5 } })
	b.tail = tail
	local wag = clamp(b.spin[4] * 0.1, -0.3, 0.3)
	local by = b.own.by or 0 -- игрок идёт мимо хвоста: хвост отведён на другую сторону
	o.ty -= 0.55 * by
	o.t1 -= 0.35 * abs(by)
	for n, l in tail do
		Sea.bend(b, l, V3(o["t" .. n], o.ty * SHARE[n] - wag * 0.6, 0), dt)
	end
	b.raw2, b.raw3 = b.rig.nodes[b.index.Tail2].rot, b.rig.nodes[b.index.Tail3].rot
	-- Лопасти гнутся против движения хвоста: концы отстают.
	local flex = clamp(tail[3].v.X * 0.03 + tail[2].v.X * 0.025, -0.4, 0.4)
	o.FlukeL, o.FlukeR = V3(-flex, 0, -o.tw), V3(-flex, 0, o.tw)
	local bank = clamp(b.spin[2] * 0.11, -0.4, 0.4) -- рулит: внутренний плавник вниз, наружный вверх
	for _, side in { -1, 1 } do
		local x = if side < 0 then "L" else "R"
		local down = o.fd + o["f" .. string.lower(x)] - side * bank
		-- Корень опаздывает, кончик опаздывает ещё сильнее.
		local key = "fin" .. x
		local q = b[key] or { Sea.chain(b, { { "Fin" .. x .. "1", 3.4, 0.55 } })[1], Sea.chain(b, { { "Fin" .. x .. "2", 2.6, 0.42 } })[1] }
		b[key] = q
		local flat = o["l" .. string.lower(x)]
		Sea.bend(b, q[1], V3(-o.ft, -side * o.fs, -side * (0.45 * down * (1 - flat) + 0.88 * flat)), dt)
		Sea.bend(b, q[2], V3(-0.3 * o.ft, -side * (0.3 * o.fs + o.fold), -side * (0.8 * down * (1 - flat) + 0.3 * o.fold + 0.55 * flat)), dt)
		o["FinB" .. x .. "1"] = V3(0, -side * 0.25 * o.fs, -side * (0.25 * o.fd + 0.12 * sin(b.t * 2 - 1)))
	end
	-- Ход: брюхо вспарывает снег, хвост хлещет по нему.
	local p, was = b.phase, b.was0 or 0
	b.was0 = p
	local fast = b.state == "gallop"
	if b.base and dt > 0 and (fast or b.state == "walk") then
		local base = b.base :: CFrame
		local function passed(at: number): boolean
			return (p - at) % 1 < 0.5 and (was - at) % 1 >= 0.5
		end
		if passed(0.86) and fast then
			Kit.hit(b, 1.5 * b.s)
			for _, side in { -1, 1 } do
				Fx.burst(base * CF(side * 1.7, 0.3, -3.4) * A(0, side * 0.9, 0) * A(-0.95, 0, 0), 8, SPRAY)
				Fx.burst(base * CF(side * 1.7, 0.3, -3.6) * A(0, side * 1.15, 0) * A(-0.85, 0, 0), 5, CLOD)
			end
			Sea.hear(base.Position, "snow_hit", 1.25 + 0.1 * sin(b.t * 31), 0.22)
		end
		if passed(0.42) then
			local at = base * tailAt(b, V3(0, 8.6, 6.6))
			if at.Y - base.Y < 2.4 then
				Fx.burst(CF(at.X, base.Y + 0.2, at.Z) * base.Rotation * A(0.9, 0, 0), if fast then 9 else 3, SPRAY)
			end
		end
	end
end
local LIE = { { "FinL1", "FinL2", 0.3 }, { "FinL2" }, { "FinR1", "FinR2", 0.3 }, { "FinR2" }, { "FinBL1" }, { "FinBR1" } }
-- Лопасть ложится на снег, а не уходит под него; под игроком она ещё и ровная (own.put.flat). Сколько раз ни позови, итог один.
function Narwhal.plant(b: any, full: CFrame?)
	if full then
		Sea.lie(b, LIE, 14)
	end
	local put = b.own.put
	local even = if put then put.flat or 0 else 0
	if not b.raw3 then
		return
	end
	b.rig.nodes[b.index.Tail2].rot, b.rig.nodes[b.index.Tail3].rot = b.raw2, b.raw3
	if even > 0 then
		local c = Kit.bone(b, "Tail3")
		local stalk = V3(0, 0.95, 0.31)
		local axis = c:VectorToWorldSpace(stalk)
		local x = c.RightVector
		b.rig.nodes[b.index.Tail3].rot = b.raw3 * CFrame.fromAxisAngle(stalk, -math.atan2(x.Y, axis:Cross(x).Y) * even)
	end
	for _ = 1, 3 do
		local low = 9
		for _, q in { V3(0, 9.7, 6.9), V3(3.4, 9.2, 6.9), V3(-3.4, 9.2, 6.9), V3(0, 6.2, 7.3) } do
			low = min(low, tailAt(b, q).Y)
		end
		if low > 0.1 then
			break
		end
		local node = b.rig.nodes[b.index.Tail2]
		node.rot = node.rot * A(-min(0.5, (0.12 - low) / (4.4 * b.s)), 0, 0)
	end
end

---------------------------------------------------------------------------
-- Позы
---------------------------------------------------------------------------
local function rest(o: any, i: Kit.Info)
	local t = i.t
	local air = sin(t * 1.7)
	o.y, o.pitch, o.roll = -0.12 + 0.05 * air, 0.02 * sin(t * 1.7 - 0.7), 0.02 * sin(t * 0.9)
	o.swell = 0.03 * air
	o.look, o.nose, o.tilt = 0.2 * sin(t * 0.5), 0.04 * sin(t * 0.8), 0.05 * sin(t * 0.6)
	o.t1, o.t2, o.t3 = 0.22 + 0.07 * sin(t * 1.3), 0.28 + 0.1 * sin(t * 1.3 - 0.8), 0.3 + 0.16 * sin(t * 1.3 - 1.6)
	o.ty = 0.12 * sin(t * 0.7)
	o.fs, o.fd = 0.15, 0.3 + 0.08 * sin(t * 1.7 - 1)
	o.jaw = 0.05 + 0.04 * air
end
function P.idle(o: any, _: number, i: Kit.Info)
	rest(o, i)
	-- Раз в 7 секунд салютует копьём.
	local t = (i.t + 3) % 7
	local up, cut = hill(t, 0.4, 0.9, 1.3, 1.5), hill(t, 1.35, 1.5, 1.6, 2.1)
	o.nose += 0.22 * up - 0.2 * cut
	o.pitch += 0.05 * up - 0.03 * cut
	o.tilt += 0.1 * up
end
-- Взмах. Таз хвоста первым, лопасть последней; тело отвечает хвосту: тот вниз, оно вверх.
local function beat(o: any, p: number, on: number)
	o.t1 = 0.34 + 0.3 * on * wave(p, 0.3)
	o.t2 = 0.4 + 0.36 * on * wave(p, 0.42)
	o.t3 = 0.5 + 0.55 * on * wave(p, 0.56)
	o.y = -0.2 + 0.66 * on * (1 + wave(p, 0.36)) -- дуга: в 0,86 брюхо режет снег
	o.pitch = -0.02 + 0.2 * on * wave(p, 0.13)
	o.arch = -0.07 * on * wave(p, 0.4) -- поясница участвует в волне
	o.z = -0.26 * on * wave(p, 0.34) - 0.06 * on * wave(p, 0.34, 2)
	o.nose = 0.13 * on * wave(p, 0.16)
	o.jaw = 0.06 + 0.1 * on * hill(p, 0.1, 0.25, 0.5, 0.75)
end
function P.walk(o: any, p: number, i: Kit.Info)
	beat(o, p, 0.42)
	o.fs, o.fd, o.ft = 0.25, 0.25 + 0.2 * wave(p, 0.5), 0
	o.roll = 0.025 * wave(p, 0.2)
	o.look = 0.1 * sin(i.t * 0.8)
end
function P.gallop(o: any, p: number, i: Kit.Info)
	local on = 0.8 + 0.2 * clamp((i.speed - 20) / 18, 0, 1)
	beat(o, p, on)
	o.fs, o.fold = 0.9, 0.45
	o.fd = 0.2 + 0.28 * on * wave(p, 0.9) -- у снега расправил, в полёте прижал
	o.roll = 0.02 * wave(p, 0.6)
end
-- Прыжок: ударил хвостом вниз, вылетел дугой, вошёл носом.
function P.air(o: any, _: number, i: Kit.Info)
	local u = i.own.leap or 0.5
	o.y = 0.1
	o.pitch = keys({ { 0, 0.3 }, { 0.22, 0.42 }, { 0.55, 0.02 }, { 0.85, -0.3 }, { 1, -0.3 } }, u)
	o.arch = keys({ { 0, -0.12 }, { 0.3, -0.05 }, { 0.65, 0.16 }, { 1, 0.02 } }, u)
	o.t1 = keys({ { 0, 0.75 }, { 0.25, 0.35 }, { 0.6, 0.3 }, { 1, 0 } }, u)
	o.t2 = keys({ { 0, 0.7 }, { 0.3, 0.45 }, { 0.65, 0.4 }, { 1, 0.1 } }, u)
	o.t3 = keys({ { 0, 0.4 }, { 0.3, 0.8 }, { 0.65, 0.5 }, { 1, 0.2 } }, u)
	o.fs, o.fd = 0.2, -0.35 + 0.5 * u
	o.nose = 0.1 * (1 - u)
end
function P.land(o: any, _: number, i: Kit.Info)
	rest(o, i)
	o.fd, o.t1, o.pitch = -0.1, 0.05, 0.03
end
P.lie = P.land
-- Посадка, сход, приход: числа хранит own.
local KEYS = { "t1", "t2", "t3", "ty", "fs", "fd", "fl", "fr", "ft", "pitch", "roll", "y", "look", "nose", "yaw", "tw", "ll", "lr", "fold" }
function P.offer(o: any, _: number, i: Kit.Info)
	rest(o, i)
	Sea.offer(o, i.own, KEYS)
end
P.away = P.offer

---------------------------------------------------------------------------
-- Приход и посадка: расстилает хвост, игрок встаёт на лопасть, хвост подкидывает его в седло
---------------------------------------------------------------------------
local SWAY = 0.75 -- на столько хвост отведён к игроку
local X, Z = -7.2, 12.5 -- где стоит игрок: позади, в вырезе между лопастями, лицом вдоль хвоста
function Narwhal.berth(one: any): CFrame
	return (CF(-X * one.side, 0, Z) * A(0, one.side * SWAY, 0)):Inverse()
end
local RISE, OUT = 1.6, 0.4
function Narwhal.enter(one: any, _: CFrame)
	if one.hits.dig then
		one.gap = RISE
	end
end
local LAID = { t1 = 1.1, t2 = 0.05, t3 = 0.2 }
local function lay(one: any, w: number): any -- хвост лёг к ногам игрока, нарвал глядит на него через плечо
	local side = one.side
	return { t1 = 0.25 - 0.9 * w * (1 - w) + (LAID.t1 - 0.25) * w ^ 4, t2 = 0.3 + (LAID.t2 - 0.3) * w, t3 = 0.35 + (LAID.t3 - 0.35) * w, ty = side * SWAY * w, flat = w, yaw = side * 0.1 * w, pitch = 0.05 * w, roll = side * 0.05 * w, look = -side * 0.95 * w, nose = 0.06 * w, fd = 0.45 * w }
end
function Narwhal.arrive(one: any, base: CFrame, dt: number, tools: any): (CFrame, string?, number)
	local b, t = one.body, one.t
	local left = one.gap - t
	b.own.put = lay(one, ease(1 - left / 0.44))
	b.own.by = if one.hits.dig then 0 else one.side * hill(t, 0, 0.35, one.gap - 0.5, one.gap - 0.2)
	if not one.hits.dig then
		return base, if left < 0.4 then "offer" else nil, 0.3
	end
	base = one.goal
	local y, u = Sea.rise(one, t, tools, OUT, 9, 2.6, 1.3)
	local tip = if u > 0 then keys({ { 0, 0.9 }, { 0.26, 0.55 }, { 0.42, -0.22 }, { 0.52, -0.1 }, { 0.75, 0 } }, u) else 0.9 -- вылетел рогом вверх, плюхнулся брюхом
	if u > 0.5 and not one.hits.flop then
		one.hits.flop = true
		Kit.hit(b, 5 * b.s)
		for n = 0, 7 do
			Fx.burst(base * A(0, n * pi / 4, 0) * CF(0, 0.2, -2.6) * A(-0.9, 0, 0), 5, SPRAY)
		end
		tools.hear(base.Position, "land", 0.75, 0.6)
	end
	local _ = dt
	return base * CF(0, y, 0) * A(tip, 0, 0), if u > 0.5 then "offer" else "air", if u > 0.5 then 0.25 else 0.05
end

local ON, COIL, FLING, LET, SAT = 0.44, 0.55, 0.58, 0.8, 1.24 -- встал на лопасть; она просела; пошла вверх; отпустила; сел
Narwhal.board = { long = 1.7, root = 0.4, free = 1.18, sat = SAT, weight = 4.2, pose = function(one: any, t: number): (string?, number)
	local w = lay(one, 1)
	local side = one.side
	one.body.own.by = nil
	local coil, go = hill(t, 0.4, COIL, FLING - 0.02, FLING + 0.08), ease((t - FLING) / 0.3)
	local calm = ease((t - 0.84) / 0.5)
	w.pitch = 0.05 + 0.08 * coil - 0.1 * hill(t, FLING, LET, 0.8, 1.05) + 0.07 * hill(t, SAT, SAT + 0.1, SAT + 0.14, SAT + 0.4) -- зад присел под тяжестью, потом его подняло махом
	w.y = -0.1 - 0.12 * coil
	w.t1 = (LAID.t1 + 0.1 * coil) * (1 - go) + 0.3 * go - 0.08 * calm
	w.t2 = LAID.t2 * (1 - go) + 0.12 * go + 0.18 * calm
	w.t3 = LAID.t3 * (1 - go) + 0.55 * go - 0.2 * calm
	w.flat = 1 - go
	w.ty = side * SWAY * (1 - ease((t - FLING) / 0.5))
	w.yaw = side * 0.1 * (1 - ease((t - FLING) / 0.3))
	w.look = -side * 0.95 * (1 - ease((t - FLING) / 0.3))
	w.roll = side * 0.05 * (1 - go)
	w.nose = 0.06 + 0.14 * hill(t, SAT - 0.1, SAT + 0.06, 1.3, 1.6)
	w.fd, w.fs = 0.45 - 0.5 * hill(t, FLING, LET, 0.95, 1.3), 0.15
	one.body.own.put = w
	return "offer", 0.1
end }
function Narwhal.call(one: any, t: number, left: number, at: Vector3): (Stance.Spec, any)
	local s = Saddle.call(one, t, max(left, 0.5), at)
	return s, { reach = 0 } -- до спины далеко: к хвосту идут ногами
end
-- Шагнул на лопасть одной ногой, другой, присел; хвост подкинул, он перелетел и сел верхом.
function Narwhal.climb(one: any, t: number): (Stance.Spec, any)
	local b, k, side = one.body, one.doll.k, one.side
	local ride = Saddle.sit(one)
	if side > 0 then
		ride = Stance.flip(ride)
	end
	Narwhal.plant(b) -- хвост уже лежит так, как будет показан
	local H = ride.hip * k
	local l, r = flipX(tread(b, if side < 0 then -1 else 1), side), flipX(tread(b, if side < 0 then 1 else -1), side)
	local deck = (l + r) / 2
	local s = Stance.of({})
	local hip: Vector3
	local coil = hill(t, 0.38, COIL, FLING + 0.06, LET - 0.02)
	if t < LET then
		local walk = ease((t - 0.02) / (ON - 0.02))
		hip = V3(X, 0, Z):Lerp(deck, walk) - V3(0, 0.12 * sin(pi * walk) + 0.62 * k * coil, 0)
		hip = Sea.soft(one, "deck", t, hip, if t < ON then 90 else 26) -- лопасть дёрнула, колени смягчили
		local was: Vector3, h = one.fly or hip, t - (one.flyT or t)
		if h > 0.001 then
			one.flyV = ((one.flyV or Vector3.zero) :: Vector3):Lerp((hip - was) / h, min(1, h * 24))
		end
		one.fly, one.flyT = hip, t
	else
		local off = one.flyT or LET
		local u = clamp((t - off) / (SAT - off), 0, 1)
		local from = (one.fly or hip) :: Vector3
		-- Улетает с той скоростью, что дала лопасть, и падает в седло сверху.
		local long, v = SAT - off, (one.flyV or Vector3.zero) :: Vector3
		v = V3(clamp(v.X, -6, 16), clamp(v.Y, 10, 24), clamp(v.Z, -26, 4))
		local u2, u3 = u * u, u * u * u
		hip = from * (2 * u3 - 3 * u2 + 1) + v * long * (u3 - 2 * u2 + u) + H * (3 * u2 - 2 * u3) + V3(0, -15, -12) * long * (u3 - u2)
	end
	s.hip = hip / k
	local air = hill(t, LET - 0.02, LET + 0.12, SAT - 0.14, SAT)
	local turn = -SWAY * (1 - ease((t - LET) / 0.26)) -- лицом вдоль хвоста, в полёте вперёд
	s.lean = V3(0.1 * hill(t, 0, 0.12, 0.3, 0.42) + 0.22 * coil + 0.3 * air * cos(pi * clamp((t - LET) / (SAT - LET), 0, 1)), turn, 0)
	s.back = V3(0.28 * coil - 0.2 * air, 0, 0)
	s.look = V3(0, -0.4 * hill(t, 0, 0.1, 0.34, 0.5) + 0.3 * hill(t, FLING, LET, 0.8, 0.95) - 0.2 * hill(t, 0.9, 1, 1.1, 1.2), 0)
	-- Ноги: шаг правой, шаг левой, на взлёте вытянулись, в воздухе поджал и развёл.
	local aside = A(0, -SWAY, 0) * V3(0.5 * k, 0, 0)
	local rf = step_(t, V3(X, 0, Z) + aside, r, 0.02, 0.22, 0.75)
	local lf = step_(t, V3(X, 0, Z) - aside, l, 0.2, ON - 0.02, 0.75)
	local wide = ease((t - 0.94) / 0.2)
	local function hang(x: number): Vector3
		local trail = V3(0.45 * x * k, 0.12 * k, 0.5 * k):Lerp(V3(1.15 * x * k, 0.75 * k, -0.55 * k), ease((t - LET - 0.05) / 0.22))
		return hip + trail + V3(0.5 * x * k, 0, 0) * wide
	end
	local off = ease((t - LET) / 0.1)
	local lf2: Vector3, rf2: Vector3 = lf:Lerp(hang(-1), off), rf:Lerp(hang(1), off)
	s.lf, s.rf = V3(-lf2.X, lf2.Y, lf2.Z) / k, rf2 / k
	local toe = 0.5 * hill(t, LET - 0.04, LET + 0.08, 1, 1.16)
	s.lt, s.rt = V3(turn, toe + 0.4 * hill(t, 0.16, 0.24, 0.28, 0.38), 0), V3(-turn, toe + 0.4 * hill(t, 0, 0.06, 0.1, 0.2), 0)
	-- Руки: развёл для равновесия, на броске взлетели, перед седлом потянулся к гребню.
	local bal, fling, reach = hill(t, 0.04, 0.2, 0.5, 0.64), hill(t, FLING, LET + 0.06, 0.98, 1.14), ease((t - 1.02) / 0.16)
	s.lh = V3(0.35, -1.8, -0.1):Lerp(V3(1.3, -0.35, -0.25), bal):Lerp(V3(1.2, 1.15, -0.1), fling):Lerp(V3(0.4, -0.5, -1.4), reach)
	s.rh = V3(0.35, -1.8, -0.1):Lerp(V3(1.3, -0.2, 0.1), bal):Lerp(V3(1.1, 1.3, 0.1), fling):Lerp(V3(0.4, -0.5, -1.4), reach)
	s = Stance.mix(s, ride, ease((t - SAT + 0.1) / 0.16))
	local give = hill(t, SAT - 0.02, SAT + 0.1, SAT + 0.13, SAT + 0.42)
	s.back += V3(0.34 * give, 0, 0)
	s.look += V3(0, -0.2 * give, 0)
	local o: any = { step = t < 0.3 }
	local hold = ease((t - 1.12) / 0.14)
	if hold > 0 then
		o.lh = { at = flipX(Kit.grip(b, if side < 0 then -1 else 1), side), n = V3(-0.45, 0.85, 0.1), w = hold }
		o.rh = { at = flipX(Kit.grip(b, if side < 0 then 1 else -1), side), n = V3(0.45, 0.85, 0.1), w = hold }
	end
	return s, o
end

---------------------------------------------------------------------------
-- Сход: перекинул ногу и съехал по плавнику, как с горки
---------------------------------------------------------------------------
local OFF, LAND = 0.3, 0.66
local GO, TURN = V3(-8.3, 0, 1.2), 1.15
Narwhal.leave = { long = 1.16, off = OFF, feet = LAND, pose = function(one: any, t: number): (string?, number)
	local side = one.side
	local down = ease(t / 0.24) * (1 - ease((t - 0.78) / 0.35))
	local load = hill(t, 0.3, 0.44, 0.5, 0.66)
	local w: any = { roll = -side * (0.13 * down - 0.1 * hill(t, 0.6, 0.76, 0.8, 1.1)), y = -0.14, fd = 0.2, fs = 0.1 + 0.25 * down, look = -side * 0.8 * ease((t - 0.2) / 0.35), nose = -0.05 * down, yaw = 0 }
	w[if side < 0 then "ll" else "lr"] = ease(t / 0.2) * (1 - ease((t - 0.84) / 0.3)) + 0.06 * load
	w[if side < 0 then "fr" else "fl"] = -0.3 * down
	local back = ease((t - LAND + 0.05) / 0.22) -- отвёл назад, чтобы не задеть, потом поднял
	w.fs += 0.75 * back
	w.fold = 0.4 * back
	one.body.own.put, one.body.own.part = w, side
	one.body.own.dig = if t < LAND + 0.2 then (if side < 0 then "FinL1" else "FinR1") else nil -- горка упёрлась краем в снег
	return "offer", 0.12
end }
function Narwhal.spot(one: any): CFrame
	return CF(-GO.X * one.side, 0, GO.Z) * A(0, -one.side * TURN, 0)
end
function Narwhal.slide(one: any, t: number): (Stance.Spec, any)
	local b, k, side = one.body, one.doll.k, one.side
	local ride = Saddle.sit(one)
	if side > 0 then
		ride = Stance.flip(ride)
	end
	local H = ride.hip * k
	if t < 0.14 then
		one.fly = H
	end
	H = one.fly or H
	local sit = one.doll.d.stand - one.low -- корень сидящего ниже места на столько
	local path = { -- где лежит таз
		{ 0, H }, { 0.14, H + V3(-0.3, 0.45, 0) }, { OFF, V3(-2.5, 5.2 - sit, -0.3) }, { 0.42, V3(-4.05, 3.4 - sit, 0) }, { 0.54, V3(-5.6, 1.9 - sit, 0.4) }, { LAND, V3(-6.9, 1.9 - sit, 0.8) }, { 0.8, V3(-7.6, -0.3 * k, 1.1) }, { 1.0, V3(GO.X, 0, GO.Z) },
	}
	local hip: Vector3 = keys(path, t)
	local turn = keys({ { 0, 0 }, { 0.1, 0.1 }, { OFF, 1.5 }, { 0.6, 1.5 }, { 0.95, TURN } }, t)
	local s = Stance.of({})
	s.hip = hip / k
	local back, up = hill(t, 0.12, 0.32, 0.46, 0.64), ease((t - 0.52) / 0.26)
	s.lean = V3(-0.3 * back + 0.14 * hill(t, 0.6, 0.72, 0.78, 1), turn, 0)
	s.back = V3(0.12 * back + 0.25 * hill(t, LAND - 0.04, LAND + 0.08, LAND + 0.12, 1), 0, 0)
	s.look = V3(turn, 0.15 * back - 0.3 * hill(t, 0.2, 0.36, 0.6, 0.8), 0)
	local spin = A(0, turn, 0)
	local sl, sr = V3(ride.lf.X * -k, ride.lf.Y * k, ride.lf.Z * k), ride.rf * k
	local function leg(x: number, from: Vector3, a: number, c: number, over: number): Vector3
		local ahead = hip + V3(0, sit, 0) + spin * V3(0.34 * k * x, -0.62 - 0.55 * up, -1.75 * k + 0.5 * up) -- вытянуты вперёд по горке
		local out = from:Lerp(ahead, ease((t - a) / (c - a))) + V3(0, over * sin(pi * clamp((t - a) / (c - a), 0, 1)), 0)
		local down = V3(GO.X, 0, GO.Z) + A(0, TURN, 0) * V3(0.5 * k * x, 0, 0)
		local first = V3(-7.1, 0, 0.95 + (if x < 0 then 0.5 else -0.4))
		out = out:Lerp(first, ease((t - 0.52) / (LAND - 0.52)))
		local a2 = if x < 0 then 0.72 else 0.84
		out = Sea.step(t, out, down, a2, a2 + 0.16, 0.35)
		return V3(out.X * x, max(0, out.Y), out.Z) / k
	end
	s.lf, s.rf = leg(-1, sl, 0.04, 0.26, 0.2), leg(1, sr, 0.03, 0.32, 1.5) -- правая идёт дугой над холкой
	local toe = -0.35 * hill(t, 0.2, 0.34, 0.5, LAND)
	s.lt, s.rt = V3(turn, toe, 0), V3(-turn, toe, 0)
	local calm = ease((t - 0.74) / 0.3)
	s.lh = V3(0.75, -1.25, 0.55):Lerp(V3(1.15, -0.5, -0.5), up):Lerp(V3(0.35, -1.95, 0), calm)
	s.rh = V3(0.75, -1.25, 0.55):Lerp(V3(1.2, -0.25, -0.3), up):Lerp(V3(0.35, -1.95, 0), calm)
	s = Stance.mix(ride, s, ease(t / 0.14))
	local o: any = { step = t > 0.5 }
	local hold1, hold2 = 1 - ease((t - 0.04) / 0.1), 1 - ease((t - 0.16) / 0.12)
	o.lh = if hold1 > 0 then { at = flipX(Kit.grip(b, if side < 0 then -1 else 1), side), n = V3(-0.45, 0.85, 0.1), w = hold1 } else nil
	o.rh = if hold2 > 0 then { at = flipX(Kit.grip(b, if side < 0 then 1 else -1), side), n = V3(0.45, 0.85, 0.1), w = hold2 } else nil
	return s, o
end

-- Прощается лопастью: поднял хвост, помахал, толкнулся, нырнул, последним ушёл хвост.
function Narwhal.depart(q: any, dt: number, tools: any): (CFrame, string?, number, boolean)
	local b, t = q.body, q.t
	local side: number = b.own.part or -1
	b.own.bye = t
	local up = hill(t, 0.06, 0.34, 1.0, 1.25)
	local at, w, gone = Sea.leave(q, dt, 1.15, 26, 1.75, 0.8)
	local flap = sin(t * 11)
	local drive = ease((t - 1.15) / 0.2)
	local stroke = t * 2.1 * pi * 2
	b.own.put = {
		t1 = 0.25 * (1 - up) - 0.35 * up + drive * (0.15 + 0.3 * sin(stroke)) * (1 - w) + 0.35 * ease(w * 1.6),
		t2 = 0.3 - 0.35 * up + 0.22 * up * flap + drive * 0.34 * sin(stroke - 0.8) * (1 - w) - 0.2 * w,
		t3 = 0.35 - 0.35 * up + 0.4 * up * sin(t * 11 - 0.9) + drive * 0.5 * sin(stroke - 1.6) * (1 - w),
		ty = -0.25 * up * sin(t * 2.6), look = -side * 0.8 * (1 - ease((t - 0.95) / 0.3)), nose = 0.06, fs = 0.95, fold = 0.4, fd = 0.2, y = -0.12, pitch = -0.06 * up,
	}
	if w > 0.22 and not q.dug then
		q.dug = true
		tools.puff((q.at * CF(0, 0.3, -5)).Position, 1.5)
		tools.hear(q.at.Position, "snow_hit", 0.8, 0.5)
	end
	if w > 0.8 and not q.slap then
		q.slap = true
		tools.puff((q.at * CF(0, 0.3, -2)).Position, 1)
	end
	local nose = 0.3 * sin(pi * min(1, w * 2.6)) - 1.15 * ease((w - 0.18) / 0.5)
	return at * CF(0, 1.5 * sin(pi * min(1, w * 2)) - 13 * ease((w - 0.3) / 0.7), 0) * CF(0, 1.5, -3) * A(nose, 0, 0) * CF(0, -1.5, 3), "away", 0.2, gone
end

---------------------------------------------------------------------------
-- Трюк: шар на рог
---------------------------------------------------------------------------
Narwhal.trick = { long = LONG, sound = 1.74 / LONG, event = "big" }
local SCOOP, TOSS, HIT, SNAP, SPOUT = 0.34, 0.52, 1.66, 2.24, 3.15 -- поддел, подбросил, насадил, разбил, фонтан из дыхала
local BALL = 1.55 -- радиус
local TIP = V3(0, 9.45, -10.7)
local function horn(b: any, back: number): Vector3 -- точка на роге, back от кончика
	local p = TIP + V3(0, -0.59, 0.81) * back
	return Kit.bone(b, "Head") * (p * b.s - b.homes.Head)
end
function P.trick(o: any, _: number, i: Kit.Info)
	rest(o, i)
	local t = (i.own.trick or 0) * LONG
	local scoop, flick = hill(t, 0, SCOOP, 0.4, 0.5), hill(t, 0.36, TOSS + 0.08, 0.84, 1.3)
	local aim = hill(t, 0.62, 1.15, HIT - 0.03, HIT + 0.1)
	local stab = hill(t, HIT - 0.15, HIT + 0.01, HIT + 0.06, HIT + 0.34)
	local show = hill(t, HIT + 0.05, HIT + 0.25, 2.02, 2.14)
	local wind, snap = hill(t, 2.0, 2.14, 2.16, 2.24), hill(t, 2.14, SNAP, 2.34, 2.9)
	local proud = hill(t, 2.5, 2.9, SPOUT - 0.2, SPOUT - 0.02)
	local gulp, blow = hill(t, SPOUT - 0.3, SPOUT - 0.08, SPOUT - 0.02, SPOUT + 0.1), hill(t, SPOUT - 0.04, SPOUT + 0.1, SPOUT + 0.5, SPOUT + 0.9)
	o.t1 = 0.22 + 0.9 * scoop - 0.75 * flick + 0.35 * aim - 0.1 * snap
	o.t2 = 0.28 + 0.3 * scoop - 0.3 * flick + 0.1 * aim - 0.15 * snap + 0.25 * blow
	o.t3 = 0.3 + 0.2 * scoop - 0.1 * flick + 0.3 * aim + 0.2 * snap
	o.ty = 0
	o.pitch = 0.1 * scoop - 0.14 * flick + 0.36 * aim + 0.3 * show + 0.06 * wind - 0.07 * snap + 0.07 * proud - 0.1 * gulp + 0.08 * blow
	o.nose = -0.1 * scoop + 0.16 * aim + 0.24 * stab + 0.1 * show + 0.22 * wind - 0.42 * snap + 0.14 * proud - 0.14 * gulp + 0.1 * blow
	o.z = 0.4 * aim - 0.9 * stab - 0.5 * show + 0.1 * wind - 0.14 * snap
	o.y = -0.14 - 0.12 * scoop + 0.45 * stab + 0.15 * show - 0.1 * snap
	o.tilt = 0.09 * show * sin((t - HIT) * 8) + 0.1 * proud
	o.look = 0.25 * show * sin((t - HIT) * 7) * 0.4 + 0.3 * proud * sin((t - 2.5) * 4)
	o.fd = 0.3 - 0.45 * stab + 0.35 * aim + 0.3 * blow
	o.fs = 0.15 + 0.2 * aim
	o.jaw = 0.06 + 0.3 * hill(t, HIT, HIT + 0.1, 1.95, 2.1) + 0.25 * proud
	o.swell = 0.25 * gulp
end
local ICE, DEEP, PALE = Color3.fromHex("DDF2FC"), Color3.fromHex("5FB2E2"), Color3.new(1, 1, 1)
local function lump(one: any, tools: any, at: CFrame, r: number) -- снежный ком: большой шар и налипшее
	tools.prop(one, "ball", V3(2, 2, 2) * r, at, ICE)
	for n, q in { { 0.72, 0.35, 0.3, 0.62 }, { -0.6, 0.55, -0.2, 0.58 }, { 0.1, -0.66, 0.5, 0.66 }, { -0.35, -0.3, -0.75, 0.6 }, { 0.35, 0.5, -0.65, 0.5 } } do
		tools.prop(one, "bit" .. n, V3(2, 2, 2) * r * q[4], at * CF(V3(q[1], q[2], q[3]) * r), if n % 2 == 0 then DEEP else PALE)
	end
end
function Narwhal.stunt(one: any, u: number, s: Stance.Spec, hands: any, _: number, tools: any)
	local b, t, hits = one.body, u * LONG, one.hits
	local base: CFrame = one.at
	if t < 0.3 then
		hits.toss, hits.stab, hits.snap, hits.blow, hits.flake = false, false, false, false, 0
	end
	local fluke = tailAt(b, V3(0, 8.4, 5.9))
	if t > 0.12 and t < TOSS then -- ком скатался на лопасти
		lump(one, tools, base * CF(fluke + V3(0, BALL * 0.5, 0)) * A(t * 3, 0, 0), BALL * ease((t - 0.1) / 0.26))
		one.ball = fluke + V3(0, BALL * 0.5, 0)
	elseif t >= TOSS and t < HIT then
		if not hits.toss then
			hits.toss = true
			tools.hear(base.Position, "whoosh", 0.75, 0.6)
			for _, x in { -1, 1 } do
				Fx.burst(base * CF(x * 1.5, 0.3, 7.5) * A(-1.3, 0, 0), 8, SPRAY)
			end
		end
		local from = (one.ball or fluke) :: Vector3
		local v = (t - TOSS) / (HIT - TOSS)
		local to = horn(b, 1.5)
		if v > 0.9 then -- к концу ведёт его к самому рогу
			to = horn(b, 1.5 * (v - 0.9) * 10)
		else
			to = horn(b, 0)
		end
		local p = from:Lerp(to, v) + V3(0, 4 * 6.3 * v * (1 - v), 0)
		lump(one, tools, base * CF(p) * A(-t * 5, 0, 0), BALL)
	elseif t >= HIT and t < SNAP then
		if not hits.stab then
			hits.stab = true
			Kit.hit(b, 4 * b.s)
			Fx.burst(base * CF(horn(b, 0.3)), 14, SHARD)
			tools.hear(base.Position, "ice", 1.1, 0.7)
		end
		local slip = 1.5 + 0.25 * hill(t, HIT, HIT + 0.08, HIT + 0.1, HIT + 0.3)
		local jelly = 1 + 0.1 * exp(-(t - HIT) * 7) * sin((t - HIT) * 34)
		lump(one, tools, base * CF(horn(b, slip)) * A(-HIT * 5 + 0.25 * sin((t - HIT) * 9), 0, 0), BALL * jelly)
	elseif t >= SNAP and not hits.snap then
		hits.snap = true
		tools.bare(one)
		local at = base * CF(horn(b, 1.5))
		Fx.burst(at, 34, SHARD)
		Fx.burst(at, 20, PUFF)
		tools.hear(at.Position, "glass", 0.9, 0.7)
		tools.hear(at.Position, "snow_out", 1.1, 0.6)
		one.burst = at.Position
	end
	if t > SNAP + 0.15 and t < 3.2 and t - (hits.flake or 0) > 0.07 then -- осколки сыплются снегом на обоих
		hits.flake = t
		local a = t * 47
		Fx.burst(base * CF(3.4 * sin(a), 13.5, -3.4 + 3.6 * cos(a * 1.7)) * A(pi, 0, 0), 3, FLAKE)
	end
	local hole = base * CF(Kit.bone(b, "Head") * (V3(0, 5.5, -2.9) * b.s - b.homes.Head))
	if t > SPOUT and t < SPOUT + 0.42 then
		Fx.burst(hole * A(0.3, 0, 0), 3, BLOW)
		if not hits.blow then
			hits.blow = true
			tools.hear(base.Position, "geyser", 1.25, 0.5)
		end
	end
	-- Седок: поглядел назад, проводил шар глазами, ахнул, закрылся от осколков, отпрянул от фонтана, вскинул руку.
	local behind = hill(t, 0.06, 0.24, 0.42, 0.62)
	local track = hill(t, 0.56, 0.72, 1.4, HIT)
	local jolt = hill(t, HIT, HIT + 0.06, HIT + 0.1, HIT + 0.34)
	local wow = hill(t, HIT + 0.05, HIT + 0.2, 2.06, 2.2)
	local hide = hill(t, SNAP - 0.06, SNAP + 0.1, 2.95, 3.15)
	local duck = hill(t, SPOUT - 0.02, SPOUT + 0.1, SPOUT + 0.3, SPOUT + 0.5)
	local joy = hill(t, 3.5, 3.72, 4.25, 4.6)
	local pump = abs(sin((t - 3.5) * 9))
	local follow = (t - 0.56) / (HIT - 0.56)
	s.back += V3(0.1 * behind - 0.3 * track * sin(pi * clamp(follow, 0, 1)) + 0.25 * jolt - 0.16 * wow + 0.5 * hide - 0.35 * duck - 0.16 * joy, 0.55 * behind + 0.06 * hide * sin(t * 21), 0.05 * joy * sin(t * 9))
	s.look += V3(1.0 * behind, -0.1 * behind + track * keys({ { 0, 0.5 }, { 0.3, 1.0 }, { 0.6, 0.8 }, { 1, 0.35 } }, clamp(follow, 0, 1)) + 0.3 * wow - 0.35 * hide + 0.2 * duck + 0.2 * joy, 0.12 * wow)
	s.hip += V3(0, 0.1 * joy * pump, 0)
	hands.lh, hands.rh = { free = max(hide, duck) }, { free = max(wow, hide, duck, joy) }
	s.rh = s.rh:Lerp(V3(0.75, 1.2, -0.5), wow):Lerp(V3(-0.15, 0.95, -0.75), hide):Lerp(V3(0.2, 0.3, -1.1), duck):Lerp(V3(0.55, 1.45 + 0.35 * pump, -0.1), joy)
	s.lh = s.lh:Lerp(V3(-0.1, 1.15, -0.5), hide):Lerp(V3(0.3, 0.45, -1.1), duck)
	local _ = near
end
function Narwhal.thud(one: any, power: number, tools: any) -- плюхнулся брюхом: снег волной в обе стороны
	for n = 0, 7 do
		Fx.burst(one.at * A(0, n * pi / 4 + 0.2, 0) * CF(0, 0.2, -2.8) * A(-0.85, 0, 0), math.ceil(5 * power), SPRAY)
	end
	tools.hear(one.at.Position, "snow_hit", 0.8, 0.6 * power)
end

return Narwhal :: Kit.Look
