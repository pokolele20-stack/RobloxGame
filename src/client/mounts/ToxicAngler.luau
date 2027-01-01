--!strict
-- Ядовитый удильщик. Характер: ворчливый обжора, который сам ведётся на свою приманку. Главный миг: седок повис на фонаре, а зверь щёлкает под ним пастью.
-- Как плывёт на самом деле: толкает хвост, он ходит вбок. Волна начинается у таза и к плавнику растёт, плавник последним и хлещет; нос в это время чуть уходит в сторону хвоста, голова держит прямо. За полный взмах два толчка: каждый раз, когда хвост летит через середину.
-- Грудные плавники на ходу прижаты и только правят, стоя опирается на них и на подбородок. Удочка и челюсть тяжёлые: всегда опаздывают.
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
local flip = Sea.flip
local LONG = 4.7 -- трюк, секунды

local SPRAY: Make.Burst = { color = Color3.fromHex("8FC9EA"), color2 = Color3.fromHex("D3ECF9"), size = 1.3, life = 0.55, speed = 16, smoke = true, glow = 0, spread = 26, drag = 1.5, gravity = 28 }
local CLOD: Make.Burst = { color = Color3.fromHex("8CC6E8"), color2 = Color3.fromHex("CDE9F8"), size = 0.5, life = 0.65, speed = 20, smoke = true, glow = 0, spread = 28, gravity = 66 }
local DROOL: Make.Burst = { color = Color3.fromHex("7BE05A"), color2 = Color3.fromHex("C4F59B"), size = 0.4, life = 0.7, speed = 9, smoke = true, glow = 0, spread = 45, gravity = 44 }

local Angler: any = {
	height = 8.1, run = 37, soak = 0.55, nose = 5.4, zoom = 21, bounce = 11, bow = 0.35, stoop = 0.02, turn = 0.95, room = 13, spring = 1.05, loft = 0.17, settle = 0.24, off = 7, print = 0, fidget = true, bye = true, close = 0.8, touch = 0.9,
	hinge = V3(0, 3.1, 0.7), on = "Head", seat = V3(0, 5, -0.55), grip = { V3(0.8, 4.85, -1.15) }, wide = 3, hang = V3(1, -0.95, -1.7), legs = {},
	pad = { { 0, 4.55, -1.45, 0 }, { 0, 4.78, -1, 0 }, { 0, 4.93, -0.75, 0 }, { 0, 4.98, -0.5, 0 }, { 0, 5.05, -0.25, 0 }, { 0, 5.1, 0, 0 }, { 0.4, 4.83, -0.75, 0 }, { -0.4, 4.83, -0.75, 0 }, { 0.4, 4.9, -0.25, 0 }, { -0.4, 4.9, -0.25, 0 } },
	gaits = { -- шаг это полный взмах: влево и вправо
		{ name = "walk", gait = { from = 0, rate = function(v) return 0.5 + 0.035 * v end, duty = 0.5, high = {}, curl = {}, hit = 0, off = {} } },
		{ name = "gallop", gait = { from = 13, rate = function(v) return 0.95 + 0.014 * v end, duty = 0.5, high = {}, curl = {}, hit = 0, off = {} } },
	},
	soft = {},
	poses = {},
}
local P = Angler.poses

---------------------------------------------------------------------------
-- Хвост, удочка, плавники, пасть
---------------------------------------------------------------------------
-- q1 q2 q3: хвост вправо (таз, стебель, плавник), u1 u2: хвост вниз. r1 r2: удочка назад (корень, верх), ry: фонарь влево. fs fd ft: грудные плавники назад, вниз, ребром; fl fr: добавка вниз каждому. gape: пасть открыта челюстью.
local DEFAULT: { [string]: number } = { q1 = 0, q2 = 0, q3 = 0, u1 = 0, u2 = 0, r1 = 0.15, r2 = 0, ry = 0, fs = 0, fd = 0, ft = 0, fl = 0, fr = 0, gape = 0 }
local SWAY, AHEAD = 0.42, 0.34 -- на столько удочка отклонена в езде вбок и вперёд, рад: между лицом седока и фонарём просвет
function Angler.finish(o: any, b: any, dt: number)
	for k, v in DEFAULT do
		o[k] = o[k] or v
	end
	local tail = b.tail or Sea.chain(b, { { "Tail1", 5, 0.62 }, { "Tail2", 4.4, 0.55 }, { "TailFan", 3.6, 0.42 }, { "FinB", 4, 0.4 }, { "FinC", 4, 0.4 } })
	b.tail = tail
	local wag = clamp(b.spin[4] * 0.12, -0.36, 0.36) -- на повороте хвост заносит
	Sea.bend(b, tail[1], V3(o.u1, o.q1 - 0.5 * wag, 0), dt)
	Sea.bend(b, tail[2], V3(o.u2, o.q2 - 0.8 * wag, 0), dt)
	Sea.bend(b, tail[3], V3(0.5 * o.u2, o.q3 - wag, 0), dt)
	local lag = clamp(tail[1].v.Y * 0.05, -0.35, 0.35)
	Sea.bend(b, tail[4], V3(0.1 * o.pitch0, -lag, 0.5 * lag), dt)
	Sea.bend(b, tail[5], V3(0, -1.4 * lag, 0), dt)
	-- Удочка: верёвка с фонарём на конце. Разгон отклоняет её назад, торможение кидает вперёд.
	local rod = b.rod or Sea.chain(b, { { "Rod1", 2.9, 0.4 }, { "Rod2", 2.1, 0.3 } })
	b.rod = rod
	local push = clamp((b.info.accel :: number) * 0.004, -0.25, 0.25) - clamp(b.bobV * 0.012, -0.3, 0.3)
	-- В езде удочка отведена вбок: голова седока и середина дороги открыты. Сторона меняется только в крутом повороте, наружу от него.
	local part = b.part or { side = 1, x = 0, v = 0, on = 0 }
	b.part = part
	if abs(b.turn) > 1.2 and b.turn * part.side < 0 then
		part.side = -part.side
	end
	local want = if b.state == "offer" or b.state == "trick" or not b.base then 0 else part.side
	part.v += ((want - part.x) * 30 - part.v * 10.5) * dt
	part.x += part.v * dt
	part.on += ((if want == 0 then 0 else 1) - part.on) * (1 - exp(-dt * 7))
	push = push * (1 - 0.85 * part.on)
	local lean = (AHEAD + 0.34 * clamp(1.6 - b.s, 0, 0.4)) * part.on -- малышу седок велик: фонарь ещё дальше
	Sea.bend(b, rod[1], V3(o.r1 + 0.6 * push - lean, 0.35 * o.ry - 0.15 * wag - 0.18 * part.x, -SWAY * part.x), dt)
	Sea.bend(b, rod[2], V3(o.r2 + push, 0.65 * o.ry - 0.2 * wag - 0.2 * part.x, -0.5 * wag), dt)
	local bank = clamp(b.spin[2] * 0.12, -0.42, 0.42)
	for _, side in { -1, 1 } do
		local x = if side < 0 then "L" else "R"
		local key = "fin" .. x
		local q = b[key] or Sea.chain(b, { { "FinA" .. x .. "1", 4, 0.5 } })[1]
		b[key] = q
		local down = o.fd + o["f" .. string.lower(x)] - side * bank
		Sea.bend(b, q, V3(o.ft, -side * (o.fs + 0.7 * side * bank), -side * down), dt)
	end
	-- Челюсть на пружине: хлопает, а не закрывается. Тряхнуло тело, клацнула.
	local jaw = b.jawed or { x = 0, v = 0 }
	b.jawed = jaw
	local n = max(1, math.ceil(dt / 0.01))
	for _ = 1, n do
		jaw.v += (900 * (o.gape + clamp(-b.bobV * 0.02, -0.12, 0.3) - jaw.x) - 34 * jaw.v) * dt / n
		jaw.x = clamp(jaw.x + jaw.v * dt / n, -0.34, 0.8)
	end
	o.jaw = jaw.x
	-- Ход: подбородок вспарывает снег, плавник хлещет.
	local p, was = b.phase, b.was0 or 0
	b.was0 = p
	local fast = b.state == "gallop"
	if b.base and dt > 0 and (fast or b.state == "walk") then
		local base = b.base :: CFrame
		local function passed(at: number): boolean
			return (p - at) % 1 < 0.5 and (was - at) % 1 >= 0.5
		end
		for half = 0, 1 do
			if passed(0.05 + 0.5 * half) and fast then
				for _, side in { -1, 1 } do
					Fx.burst(base * CF(side * 1.3, 0.25, -3.6) * A(0, -side * 0.9, 0) * A(-0.9, 0, 0), 6, SPRAY)
				end
				Fx.burst(base * CF(0, 0.3, -4) * A(-1.1, 0, 0), 4, CLOD)
				Sea.hear(base.Position, "snow_hit", 0.95 + 0.1 * sin(b.t * 31), 0.2)
			end
			if passed(0.3 + 0.5 * half) then -- плавник прошёл середину: снег летит вбок
				local at = base * (Kit.bone(b, "TailFan") * (V3(0, 2.7, 4.8) * b.s - b.homes.TailFan))
				local away = if half == 0 then -1 else 1
				Fx.burst(CF(at.X, base.Y + 0.3, at.Z) * base.Rotation * A(0, -away * pi / 2, 0) * A(0.35, 0, 0) * A(-0.5, 0, 0), if fast then 8 else 3, SPRAY)
			end
		end
	end
end
-- Подбородок и концы плавников лежат на снегу, а не под ним.
function Angler.plant(b: any, _: CFrame?)
	if not b.finL then
		return
	end
	local jaw = b.rig.nodes[b.index.Jaw]
	if not b.raw or b.rawT ~= b.t then
		b.raw, b.rawT = jaw.rot, b.t
	end
	jaw.rot = b.raw
	local low = 9
	for _, q in { V3(0.45, 0.67, -2.3), V3(-0.45, 0.67, -2.3), V3(0, 1.75, -3.5), V3(0, 0.95, -1.7) } do
		low = min(low, (Kit.bone(b, "Jaw") * (q * b.s - b.homes.Jaw)).Y)
	end
	if low < -0.45 then
		jaw.rot = A(min(0.9, (-0.45 - low) / (2.7 * b.s)), 0, 0) * jaw.rot
	end
	for _, side in { -1, 1 } do
		local name = if side < 0 then "FinAL1" else "FinAR1"
		local node = b.rig.nodes[b.index[name]]
		local y = 9
		for _, q in { V3(2.45, 1.4, 2.1), V3(3.45, 2.7, 1.9), V3(1.5, 1.35, 1.9) } do
			y = min(y, (Kit.bone(b, name) * (V3(q.X * side, q.Y, q.Z) * b.s - b.homes[name])).Y)
		end
		if y < 0.05 then
			node.rot = A(0, 0, side * min(0.9, (0.05 - y) / (2.1 * b.s))) * node.rot
		end
	end
end

---------------------------------------------------------------------------
-- Позы
---------------------------------------------------------------------------
local function rest(o: any, i: Kit.Info)
	local t = i.t
	local air = sin(t * 1.5)
	o.y, o.pitch, o.roll = -0.5 + 0.03 * air, 0.02 + 0.02 * sin(t * 1.5 - 0.7), 0.015 * sin(t * 0.8)
	o.pitch0 = 0
	o.look, o.nose, o.tilt = 0.16 * sin(t * 0.55), 0.03 + 0.05 * air, 0.05 * sin(t * 0.7)
	o.gape = -0.04 + 0.07 * air
	o.q1, o.q2, o.q3 = 0.12 * sin(t * 1.2), 0.2 * sin(t * 1.2 - 0.7), 0.3 * sin(t * 1.2 - 1.4)
	o.u1, o.u2 = 0.04 * sin(t * 1.5), 0.08 * sin(t * 1.5 - 0.6)
	o.r1, o.r2, o.ry = 0.34 + 0.03 * sin(t * 1.1), 0.06 * sin(t * 1.1 - 0.9), 0.14 * sin(t * 0.9)
	o.fs, o.fd, o.ft = -0.1 + 0.06 * sin(t * 1.5), 0.3, 0 -- опёрся на плавники
end
function P.idle(o: any, _: number, i: Kit.Info)
	rest(o, i)
	-- Раз в 7 секунд засматривается на свой же фонарь и клацает.
	local t = (i.t + 2) % 7
	local eye, snap = hill(t, 0.3, 0.8, 1.7, 2), hill(t, 1.25, 1.62, 1.66, 1.76)
	o.nose += 0.14 * eye
	o.r1 -= 0.14 * eye
	o.ry *= 1 - eye
	o.gape += 0.32 * snap
	o.pitch += 0.03 * snap
end
-- Взмах: волна к хвосту растёт и опаздывает.
local function beat(o: any, p: number, on: number)
	local two = function(at: number): number return wave(p, at, 2) end
	o.q1, o.q2, o.q3 = 0.3 * on * wave(p, 0), 0.5 * on * wave(p, 0.12), 0.72 * on * wave(p, 0.27)
	o.yaw = -0.11 * on * wave(p, 0.04)
	o.x = 0.1 * on * wave(p, 0.3)
	o.look = 0.13 * on * wave(p, 0.05) -- голова держит прямо
	o.roll = 0.07 * on * wave(p, 0.22)
	o.tilt = -0.06 * on * wave(p, 0.24)
	o.z = -0.17 * on * two(0.42)
	o.y = -0.34 + 0.15 * on * (1 + two(0.3))
	o.pitch0 = 0.07 * on * two(0.2)
	o.pitch = 0.03 + o.pitch0
	o.nose = 0.05 * on * two(0.27)
	o.gape = 0.06 + 0.13 * on * two(0.4)
	o.u1, o.u2 = 0.05 * on * two(0.1), 0.06 * on * two(0.2)
	o.r1, o.r2 = 0.36 + 0.05 * on * two(0.05), -0.05 + 0.1 * on * two(0.2)
	o.ry = -0.16 * on * wave(p, 0.2)
end
function P.walk(o: any, p: number, i: Kit.Info)
	beat(o, p, 0.6)
	o.y = -0.36 + 0.06 * (1 + wave(p, 0.3, 2))
	o.fs, o.fd = 0.1, 0.3
	o.fl, o.fr = 0.3 * wave(p, 0.2), -0.3 * wave(p, 0.2) -- перебирает плавниками, как лапами
	o.look += 0.1 * sin(i.t * 0.8)
end
function P.gallop(o: any, p: number, i: Kit.Info)
	local on = 0.85 + 0.15 * clamp((i.speed - 20) / 16, 0, 1)
	beat(o, p, on)
	o.fs, o.fd, o.ft = 0.55, 0.1 + 0.16 * on * wave(p, 0.5, 2), 0.1
	o.fl, o.fr = 0.14 * wave(p, 0.3), -0.14 * wave(p, 0.3)
	o.r1 += 0.06
end
-- Прыжок: хлестнул хвостом вниз, вылетел, пасть в воздухе нараспашку, приземлился и клацнул.
function P.air(o: any, _: number, i: Kit.Info)
	local u = i.own.leap or 0.5
	o.y = -0.05
	o.pitch = keys({ { 0, 0.26 }, { 0.24, 0.32 }, { 0.58, 0.02 }, { 0.88, -0.2 }, { 1, -0.18 } }, u)
	o.pitch0 = 0
	o.u1 = keys({ { 0, 0.4 }, { 0.3, 0.16 }, { 0.7, -0.1 }, { 1, -0.15 } }, u)
	o.u2 = keys({ { 0, 0.5 }, { 0.35, 0.3 }, { 0.75, -0.15 }, { 1, -0.2 } }, u)
	o.q3 = 0.16 * sin(u * 9)
	o.fs, o.fd = 0.1, 0.35 - 0.95 * hill(u, 0.05, 0.35, 0.65, 1)
	o.gape = 0.05 + 0.4 * hill(u, 0.15, 0.45, 0.8, 1)
	o.nose = 0.16 * hill(u, 0.1, 0.45, 0.7, 1)
	o.r1, o.r2 = 0.5 - 0.3 * u, 0.2 - 0.5 * u
end
function P.land(o: any, _: number, i: Kit.Info)
	rest(o, i)
	o.fd, o.pitch, o.gape, o.r1 = -0.05, 0, -0.08, 0.2
end
P.lie = P.land
local KEYS = { "x", "y", "z", "pitch", "roll", "yaw", "look", "nose", "tilt", "gape", "q1", "q2", "q3", "u1", "u2", "r1", "r2", "ry", "fs", "fd", "ft", "fl", "fr" }
function P.offer(o: any, _: number, i: Kit.Info)
	rest(o, i)
	Sea.offer(o, i.own, KEYS)
end
P.away = P.offer

---------------------------------------------------------------------------
-- Седок: на макушке, под дугой удочки, ноги упёр в лоб, держится за шипы
---------------------------------------------------------------------------
local RIM = V3(0.55, 6.1, -4.8) -- край фонаря снизу
local function lamp(b: any, side: number): Vector3
	return Kit.bone(b, "Rod2") * (V3(RIM.X * side, RIM.Y, RIM.Z) * b.s - b.homes.Rod2)
end
function Angler.rest(b: any, side: number): Vector3
	local g = Angler.grip[1]
	local at = Kit.bone(b, "Head") * (V3(g.X * side, g.Y, g.Z) * b.s - b.homes.Head)
	local w = b.own.hang or 0
	return if w > 0 then at:Lerp(lamp(b, side), w) else at
end

---------------------------------------------------------------------------
-- Приход и посадка: приманил фонарём, подставил подбородок, игрок хватается за клыки, зверь вскидывает морду и закидывает его на макушку
---------------------------------------------------------------------------
local AT = 0.62 -- игрок стоит впереди слева: на столько зверь повернулся к нему
local REACH = 7 -- от середины зверя до игрока
local function ahead(far: number, turn: number): Vector3 -- точка перед мордой, когда тело повёрнуто налево на turn
	return V3(0, 0, 1.13) + V3(-sin(turn), 0, -cos(turn)) * (far + 1.13)
end
local P0 = ahead(REACH, AT)
function Angler.berth(one: any): CFrame
	return (CF(-P0.X * one.side, 0, P0.Z) * A(0, -one.side * (AT - pi), 0)):Inverse()
end
local RISE, OUT = 1.55, 0.4
function Angler.enter(one: any, _: CFrame)
	if one.hits.dig then
		one.gap = RISE
	end
end
local function invite(side: number, w: number, t: number): any -- голова к игроку, подбородок на снегу, фонарь качается у него перед носом
	return {
		yaw = -side * AT * w, y = -0.5 - 0.1 * w, pitch = 0.02 - 0.05 * w, look = 0, tilt = -side * 0.1 * w, nose = 0.03 + 0.16 * w, gape = 0.02 + 0.1 * w,
		r1 = 0.34 - 0.5 * w, r2 = 0.34 * w, ry = 0.2 * w * sin(t * 4.5), fd = 0.3 + 0.1 * w, fs = -0.1 - 0.15 * w,
		q1 = 0.1 * w * sin(t * 5), q2 = 0.16 * w * sin(t * 5 - 0.7), q3 = 0.24 * w * sin(t * 5 - 1.4),
	}
end
local function flop(b: any, base: CFrame, power: number, tools: any)
	Kit.hit(b, 4 * b.s * power)
	for n = 0, 7 do
		Fx.burst(base * A(0, n * pi / 4, 0) * CF(0, 0.2, -2.8) * A(-0.85, 0, 0), math.ceil(5 * power), SPRAY)
	end
	tools.hear(base.Position, "land", 0.7, 0.55 * power)
end
function Angler.arrive(one: any, base: CFrame, dt: number, tools: any): (CFrame, string?, number)
	local b, t = one.body, one.t
	local left = one.gap - t
	b.own.hang = 0
	b.own.put = invite(one.side, ease(1 - left / 0.5), t)
	if not one.hits.dig then
		return base, if left < 0.5 then "offer" else nil, 0.28
	end
	base = one.goal
	local y, u = Sea.rise(one, t, tools, OUT, 9, 2.4, 1.3, 5)
	local tip = if u > 0 then keys({ { 0, 0.8 }, { 0.24, 0.4 }, { 0.42, -0.12 }, { 0.56, 0 }, { 0.8, 0 } }, u) else 0.8
	if u > 0.5 and not one.hits.flop then
		one.hits.flop = true
		flop(b, base, 1, tools)
	end
	local _ = dt
	return base * CF(0, y, 0) * A(tip, 0, 0), if u > 0.48 then "offer" else "air", if u > 0.48 then 0.24 else 0.05
end

local ON, DIP, FLING, LET, SAT = 0.38, 0.45, 0.46, 0.66, 1.19 -- обеими ногами на подбородке; морда просела; пошла вверх; отпустил клыки; сел
Angler.board = { long = 1.63, root = 0.4, free = 1.15, sat = SAT, weight = 4, pose = function(one: any, t: number): (string?, number)
	local side = one.side
	local w = invite(side, 1, one.body.t)
	local back = ease((t - LET + 0.04) / 0.42) -- развернулся под ним
	local dip, toss = hill(t, 0.27, DIP, FLING, LET), hill(t, FLING - 0.04, LET + 0.07, LET + 0.13, 1.11)
	local give = hill(t, SAT - 0.02, SAT + 0.1, SAT + 0.13, SAT + 0.4)
	w.yaw *= 1 - back
	w.tilt *= 1 - back
	w.pitch = -0.03 - 0.05 * dip + 0.2 * toss - 0.03 * give
	w.nose = 0.19 - 0.1 * dip + 0.32 * toss - 0.16 * back - 0.1 * give
	w.gape = 0.12 + 0.05 * dip - 0.42 * hill(t, FLING, LET, LET + 0.05, 0.89) + 0.2 * give - 0.08 * back
	local brace = hill(t, 0.04, 0.25, 0.28, DIP) -- напрягся под первой ногой, под второй просел до снега и тут же толкнул
	w.y = -0.6 + 0.34 * brace - 0.06 * dip + 0.2 * toss + 0.1 * back
	-- Удочка отлетает назад, чтобы не мешать, и возвращается, когда он сел: фонарь качнулся над ним.
	local away = ease(t / 0.3) * (1 - ease((t - SAT - 0.05) / 0.42))
	w.r1 = w.r1 * (1 - back) + 0.34 * back
	w.r1 += (1.25 - w.r1) * away
	w.r2 = 0.34 * (1 - ease(t / 0.3))
	w.ry = 0
	w.fd = 0.4 + 0.35 * toss
	w.u1, w.u2 = 0.2 * toss, 0.3 * toss -- хвост упирается
	w.q1, w.q2, w.q3 = side * 0.3 * hill(t, LET, 0.81, 0.91, 1.31), side * 0.4 * hill(t, LET + 0.05, 0.91, 1.01, 1.41), side * 0.5 * hill(t, LET + 0.1, 1.01, 1.11, 1.51)
	one.body.own.put = w
	return "offer", 0.08
end }
local function chin(b: any, side: number, p: Vector3): Vector3
	return flip(Kit.bone(b, "Jaw") * (p * b.s - b.homes.Jaw), side)
end
function Angler.climb(one: any, t: number): (Stance.Spec, any)
	local b, k, side = one.body, one.doll.k, one.side
	local ride: any = Saddle.sit(one)
	if side > 0 then
		ride = Stance.flip(ride)
	end
	Angler.plant(b) -- челюсть уже там, где её покажут
	local H = ride.hip * k
	local stand = one.doll.d.stand
	local face = AT - pi
	local out = V3(-sin(AT), 0, -cos(AT)) -- от морды к игроку
	local across = V3(-cos(AT), 0, sin(AT)) -- вправо от игрока
	local ledge = chin(b, side, V3(0, 2, -3.4))
	local hip: Vector3
	local dip = hill(t, 0.3, DIP + 0.02, FLING + 0.03, LET - 0.02)
	if t < LET then
		local up = ease((t - 0.04) / (ON - 0.04))
		local deck = ledge + out * (0.5 + 0.4 * k + 0.2 * dip * k) + V3(0, -0.5 * k, 0)
		hip = P0:Lerp(deck, up) + V3(0, -0.22 * k * sin(pi * up) - 0.55 * k * dip, 0) + out * 0.25 * k * sin(pi * up)
		hip = Sea.soft(one, "deck", t, hip, if t < ON then 90 else 28)
		local was: Vector3, h = one.fly or hip, t - (one.flyT or t)
		if h > 0.001 then
			one.flyV = ((one.flyV or Vector3.zero) :: Vector3):Lerp((hip - was) / h, min(1, h * 24))
		end
		one.fly, one.flyT = hip, t
	else
		local off = one.flyT or LET
		local u = clamp((t - off) / (SAT - off), 0, 1)
		local from = (one.fly or hip) :: Vector3
		local long, v = SAT - off, (one.flyV or Vector3.zero) :: Vector3
		v = V3(clamp(v.X, -2, 10), clamp(v.Y, 14, 31), clamp(v.Z, -4, 12))
		local u2, u3 = u * u, u * u * u
		hip = from * (2 * u3 - 3 * u2 + 1) + v * long * (u3 - 2 * u2 + u) + H * (3 * u2 - 2 * u3) + V3(2, -15, 5) * long * (u3 - u2)
	end
	local s = Stance.of({})
	s.hip = hip / k
	local air = hill(t, LET - 0.02, LET + 0.14, SAT - 0.16, SAT)
	local turn = face * (1 - ease((t - LET + 0.02) / 0.4)) -- разворот в воздухе
	local bent = hill(t, 0.1, ON, FLING + 0.02, LET)
	s.lean = V3((0.5 - 0.12 * dip) * bent + 0.15 * hill(t, 0, 0.1, 0.2, 0.3) + 0.35 * air, turn, 0.12 * air)
	s.back = V3(0.35 * bent + 0.25 * dip + 0.3 * air, 0, 0)
	s.look = V3(0, -0.45 * bent + 0.5 * hill(t, FLING, LET, LET + 0.05, 0.86) - 0.25 * hill(t, 0.91, 1.01, 1.09, 1.21), 0)
	-- Ноги: правая на подбородок, левая за ней; на взлёте тянутся, в воздухе поджаты.
	local aside = across * 0.5 * k
	local rf = Sea.step(t, P0 + aside, ledge + across * 0.42 * k, 0.02, 0.22, 0.6)
	local lf = Sea.step(t, P0 - aside, ledge - across * 0.42 * k, 0.17, ON - 0.01, 0.6)
	local pel = hip + V3(0, stand, 0)
	local spin = A(0, turn, 0) * A(-0.5 * air, 0, 0)
	local off = ease((t - LET + 0.02) / 0.1)
	local done = ease((t - SAT + 0.2) / 0.2)
	local r0: Vector3, l0: Vector3 = ride.rf * k, V3(-ride.lf.X, ride.lf.Y, ride.lf.Z) * k
	local function hang(x: number, goal: Vector3): Vector3
		local tuck = ease((t - LET - 0.04) / 0.18)
		local trail = pel + spin * (V3(0.4 * x * (1 + 0.6 * tuck), -2.3 + 0.95 * tuck, 0.5 - 1.1 * tuck + 0.12 * x) * stand / 3)
		return trail:Lerp(goal, done)
	end
	rf = rf:Lerp(hang(1, r0), off)
	lf = lf:Lerp(hang(-1, l0), off)
	s.lf, s.rf = V3(-lf.X, max(0, lf.Y), lf.Z) / k, V3(rf.X, max(0, rf.Y), rf.Z) / k
	local toe = 0.6 * hill(t, LET - 0.06, LET + 0.06, 0.91, 1.09)
	s.lt, s.rt = V3(turn, toe + 0.35 * hill(t, 0.18, 0.24, 0.3, 0.4), 0), V3(-turn, toe + 0.35 * hill(t, 0, 0.06, 0.12, 0.22), 0)
	-- Руки: к клыкам, рывок вверх, потом к шипам на лбу.
	local reach, fling = hill(t, 0, 0.14, LET - 0.04, LET + 0.06), hill(t, LET - 0.04, LET + 0.1, 0.89, 1.07)
	for _, x in { "lh", "rh" } do
		(s :: any)[x] = V3(0.35, -1.75, -0.1):Lerp(V3(0.5, -0.6, -1.4), reach):Lerp(V3(1.1, 1.25, -0.3), fling)
	end
	s = Stance.mix(s, ride, ease((t - SAT + 0.1) / 0.14))
	local give = hill(t, SAT - 0.02, SAT + 0.1, SAT + 0.13, SAT + 0.4)
	s.back += V3(0.28 * give, 0, 0)
	s.look += V3(0, -0.2 * give + 0.4 * hill(t, SAT + 0.1, SAT + 0.2, SAT + 0.28, SAT + 0.44), 0) -- проводил глазами фонарь
	local o: any = { step = t < LET }
	local tooth = ease((t - 0.1) / 0.14) * (1 - ease((t - LET + 0.05) / 0.06))
	local hold = ease((t - SAT + 0.06) / 0.14)
	if hold > 0 then
		o.lh = { at = flip(Kit.grip(b, if side < 0 then -1 else 1), side), n = V3(-0.45, 0.85, 0.1), w = hold }
		o.rh = { at = flip(Kit.grip(b, if side < 0 then 1 else -1), side), n = V3(0.45, 0.85, 0.1), w = hold }
	elseif tooth > 0 then
		local a, c = chin(b, side, V3(0.5, 3.15, -2.85)), chin(b, side, V3(-0.5, 3.15, -2.85))
		local first = (a - ledge):Dot(across) > 0
		o.rh = { at = if first then a else c, n = V3(0, 1, 0), w = tooth }
		o.lh = { at = if first then c else a, n = V3(0, 1, 0), w = tooth }
	end
	return s, o
end

---------------------------------------------------------------------------
-- Сход: зверь опустил челюсть на снег и склонил лоб, игрок съезжает по нему, как с горки, и морда подкидывает его через клыки
---------------------------------------------------------------------------
local OFF, LAND = 0.32, 0.76
local ASIDE = 0.78 -- повернул морду вбок от дороги
local GO = ahead(9.2, ASIDE)
Angler.leave = { long = 1.18, off = OFF, feet = LAND, pose = function(one: any, t: number): (string?, number)
	local side = one.side
	local bow = ease(t / 0.22) * (1 - ease((t - 0.34) / 0.2))
	local turn = ease(t / 0.32) * (1 - 0.35 * ease((t - 0.8) / 0.36))
	local w = invite(side, 0, one.body.t)
	w.yaw = -side * ASIDE * turn
	w.nose = 0.03 - 0.4 * bow + 0.2 * hill(t, 0.36, 0.5, 0.56, 0.95)
	w.pitch = 0.02 - 0.12 * bow
	w.gape = 0.02 + 0.3 * hill(t, 0.06, 0.26, 0.52, 0.66) - 0.14 * hill(t, 0.58, 0.68, 0.72, 0.9) -- потом клацнул вслед
	w.y = -0.5 + 0.1 * bow
	w.r1, w.r2 = 0.34 + 0.75 * bow, 0
	w.fd, w.fs = 0.4, -0.2
	w.u1, w.u2 = -0.2 * bow, -0.25 * bow -- зад приподнял
	w.q1, w.q2, w.q3 = side * 0.25 * hill(t, 0, 0.2, 0.3, 0.7), side * 0.3 * hill(t, 0.05, 0.28, 0.4, 0.8), side * 0.4 * hill(t, 0.1, 0.36, 0.5, 0.9)
	one.body.own.put, one.body.own.part = w, side
	return "offer", 0.1
end }
function Angler.spot(one: any): CFrame
	return CF(-GO.X * one.side, 0, GO.Z) * A(0, -one.side * ASIDE, 0)
end
function Angler.slide(one: any, t: number): (Stance.Spec, any)
	local b, k, side = one.body, one.doll.k, one.side
	local ride: any = Saddle.sit(one)
	if side > 0 then
		ride = Stance.flip(ride)
	end
	local stand, knees = one.doll.d.stand, one.doll.d.knees
	local head = Kit.bone(b, "Head")
	local function brow(y: number, z: number): Vector3 -- таз на лбу в этой точке
		return flip(head * (V3(0, y, z) * b.s - b.homes.Head), side) + V3(0, one.low + 0.05 - stand, 0)
	end
	local s = Stance.of({})
	local turn = clamp((-side) * (b.o.yaw or 0), -0.1, 1)
	local face = V3(-sin(ASIDE), 0, -cos(ASIDE))
	local hip: Vector3
	local u = clamp((t - 0.1) / (0.42 - 0.1), 0, 1)
	local go = u * u -- съезжает всё быстрее
	if t < 0.42 then
		local z = -0.55 - 1.4 * go
		hip = (ride.hip * k):Lerp(brow(keys({ { -2.3, 4.05 }, { -1.5, 4.56 }, { -1, 4.8 }, { -0.5, 5 } }, z), z), ease(t / 0.16))
		local was: Vector3, h = one.fly or hip, t - (one.flyT or t)
		if h > 0.001 then
			one.flyV = ((one.flyV or Vector3.zero) :: Vector3):Lerp((hip - was) / h, min(1, h * 30))
		end
		one.fly, one.flyT = hip, t
	else
		local off = one.flyT or 0.42
		local from = (one.fly or ride.hip * k) :: Vector3
		local long, v = LAND - off, (one.flyV or Vector3.zero) :: Vector3
		v = V3(clamp(v.X, -13, 0), max(v.Y, 0), clamp(v.Z, -13, 0)) + V3(0, 11, 0)
		local down = GO - face * 1.1
		local e = clamp((t - off) / long, 0, 1)
		local e2, e3 = e * e, e * e * e
		hip = from * (2 * e3 - 3 * e2 + 1) + v * long * (e3 - 2 * e2 + e) + down * (3 * e2 - 2 * e3) + (face * 9 + V3(0, if knees then -17 else -4, 0)) * long * (e3 - e2)
		if t > LAND then
			local w = t - LAND
			hip = down + face * (1.1 * (1 - exp(-6.6 * w)) / (1 - exp(-6.6 * (1.18 - LAND)))) + V3(0, if knees then -17 * k * w * exp(-11 * w) * (1 - ease((w - 0.2) / 0.2)) else 0, 0)
		end
	end
	s.hip = hip / k
	local fly, dip = hill(t, 0.36, 0.5, 0.6, LAND), hill(t, LAND - 0.02, LAND + 0.1, LAND + 0.12, LAND + 0.34)
	local lying = hill(t, 0.08, 0.26, 0.4, 0.6)
	local yaw = turn + (ASIDE - turn) * ease((t - 0.3) / 0.2)
	s.lean = V3(-0.42 * lying + 0.22 * dip, yaw, 0)
	s.back = V3(0.12 * lying + 0.28 * dip, 0, 0)
	s.look = V3(0, 0.25 * lying - 0.3 * hill(t, 0.5, 0.62, 0.72, 0.88), 0)
	local pel = hip + V3(0, stand, 0)
	local spin = A(0, yaw, 0)
	local r0: Vector3, l0: Vector3 = ride.rf * k, V3(-ride.lf.X, ride.lf.Y, ride.lf.Z) * k
	local function leg(x: number, from: Vector3, late: number): Vector3
		local slide = V3(0.34 * x, -0.95, -1.75) -- ноги вперёд по лбу
		local drop = V3(0.45 * x, -2, -0.75 + 0.12 * x)
		local out = from:Lerp(pel + spin * (slide:Lerp(drop, ease((t - 0.4) / 0.2)) * k * stand / 3 / k), ease((t - 0.02) / 0.2))
		local first = GO - face * 1.1 + spin * V3(0.5 * k * x, 0, 0)
		out = out:Lerp(first, ease((t - LAND + 0.13) / 0.13))
		out = Sea.step(t, out, GO + spin * V3(0.5 * k * x, 0, 0), late, late + 0.17, 0.3)
		return V3(out.X * x, max(0, out.Y), out.Z) / k
	end
	s.lf, s.rf = leg(-1, l0, LAND + 0.1), leg(1, r0, LAND + 0.22)
	local toe = -0.3 * lying + 0.3 * hill(t, 0.5, 0.6, 0.66, LAND)
	s.lt, s.rt = V3(yaw, toe, 0), V3(-yaw, toe, 0)
	local joy, calm = hill(t, 0.14, 0.3, 0.6, LAND + 0.04), ease((t - LAND - 0.12) / 0.26)
	s.lh = V3(0.6, -1.3, 0.4):Lerp(V3(0.95, 1.35, 0.1), joy):Lerp(V3(0.9, -0.7, -0.8), dip):Lerp(V3(0.35, -1.9, 0), calm)
	s.rh = V3(0.6, -1.3, 0.4):Lerp(V3(1.05, 1.25, 0.1), joy):Lerp(V3(0.95, -0.6, -0.7), dip):Lerp(V3(0.35, -1.9, 0), calm)
	s = Stance.mix(ride, s, ease(t / 0.14))
	local o: any = { step = t > 0.5 }
	local hold = 1 - ease((t - 0.08) / 0.1)
	if hold > 0 then
		o.lh = { at = flip(Kit.grip(b, if side < 0 then -1 else 1), side), n = V3(-0.45, 0.85, 0.1), w = hold }
		o.rh = { at = flip(Kit.grip(b, if side < 0 then 1 else -1), side), n = V3(0.45, 0.85, 0.1), w = hold }
	end
	return s, o
end
-- Прощается по-своему: помигал фонарём вправо-влево, клацнул два раза и нырнул.
function Angler.depart(q: any, dt: number, tools: any): (CFrame, string?, number, boolean)
	local b, t = q.body, q.t
	local side: number = b.own.part or -1
	b.own.bye = t
	local nod = hill(t, 0, 0.25, 1, 1.25)
	local at, w, gone = Sea.leave(q, dt, 1.15, 25, 1.85, 0.75)
	local go = ease((t - 1.15) / 0.25)
	local put: any = {}
	beat(put, ((t - 1.15) * 1.3) % 1, go)
	put.fs, put.fd = -0.1 + 0.6 * go, 0.3 - 0.2 * go
	put.y = -0.5 * (1 - go) - 0.1 * go
	put.yaw = put.yaw - side * 0.5 * (1 - ease((t - 0.8) / 0.5))
	put.nose = put.nose + 0.14 * nod
	put.gape = put.gape * go + 0.34 * (hill(t, 0.3, 0.46, 0.48, 0.56) + hill(t, 0.62, 0.78, 0.8, 0.88))
	put.ry = put.ry + 0.5 * nod * sin(t * 9)
	put.r1 = put.r1 - 0.1 * nod
	put.pitch = put.pitch - 0.9 * ease((w - 0.12) / 0.45)
	b.own.put = put
	for n, when in { 0.55, 0.87 } do
		if t > when and not q["snap" .. n] then
			q["snap" .. n] = true
			tools.hear(at.Position, "chomp", 0.9 + 0.1 * n, 0.45)
		end
	end
	if w > 0.24 and not q.dug then
		q.dug = true
		tools.puff((q.at * CF(0, 0.3, -3.8)).Position, 1.6)
		tools.hear(q.at.Position, "land", 0.8, 0.5)
	end
	return at * CF(0, 1.6 * sin(pi * min(1, w * 2)) - 13 * ease((w - 0.25) / 0.75), 0), "away", 0.15, gone
end

---------------------------------------------------------------------------
-- Трюк: сам себе наживка
---------------------------------------------------------------------------
Angler.trick = { long = LONG, sound = 0.34, event = "big" }
local TOOK, UP, BITE1, BITE2, WHIP, FREE, BACK = 0.5, 0.58, 1.55, 2.4, 2.95, 3.14, 3.78 -- взялся; подняло; клац; клац; удочка назад; отпустил; сел
local SWING = { { UP, 0.5 }, { 1.02, -0.5 }, { 1.45, 0.28 }, { 1.9, -0.36 }, { 2.3, 0.22 }, { 2.72, -0.3 }, { 2.95, -0.42 }, { FREE, -0.75 } } -- плюс: тело позади фонаря
function P.trick(o: any, _: number, i: Kit.Info)
	rest(o, i)
	local t = (i.own.trick or 0) * LONG
	local out = ease((t - UP) / 0.55) * (1 - ease((t - WHIP) / 0.22))
	local bite1, bite2 = hill(t, BITE1 - 0.55, BITE1 - 0.12, BITE1 - 0.05, BITE1 + 0.03), hill(t, BITE2 - 0.55, BITE2 - 0.12, BITE2 - 0.05, BITE2 + 0.03)
	local open = max(bite1, bite2)
	local lunge = hill(t, BITE1 - 0.15, BITE1 + 0.05, BITE1 + 0.07, BITE1 + 0.42) + 1.15 * hill(t, BITE2 - 0.15, BITE2 + 0.05, BITE2 + 0.07, BITE2 + 0.38)
	local give = hill(t, BACK - 0.02, BACK + 0.1, BACK + 0.13, BACK + 0.45)
	local whip = hill(t, WHIP - 0.3, WHIP + 0.2, WHIP + 0.26, WHIP + 0.75)
	local munch = hill(t, BACK + 0.2, BACK + 0.35, LONG - 0.3, LONG - 0.05)
	-- Фонарь опускается седоку в руки, уносит его вперёд и закидывает обратно.
	local take = hill(t, 0.06, TOOK - 0.06, UP, UP + 0.42)
	o.r1 = 0.34 + 0.81 * take - 0.42 * out + 0.64 * whip + 0.07 * out * sin((t - UP) * 5) - 0.35 * open * out
	o.r2 = -0.85 * take + 0.5 * out + 0.06 * out * sin((t - UP) * 5 - 0.8) + 0.1 * whip
	o.ry = 0.12 * out * sin((t - UP) * 3.2) - 1.1 * hill(t, FREE - 0.06, FREE + 0.16, BACK - 0.14, BACK + 0.4) -- отпустил, фонарь отскочил вбок
	o.ry += 0.6 * hill(t, 0.1, 0.36, 0.82, 1.3) -- берётся сбоку: лицо не за фонарём
	o.gape = 0.02 + 0.48 * open - 0.12 * lunge + 0.12 * give + 0.1 * munch * sin(t * 15)
	o.nose = 0.04 + 0.1 * out + 0.3 * open - 0.12 * lunge + 0.1 * hill(t, FREE, FREE + 0.15, BACK - 0.1, BACK)
	o.pitch = 0.02 - 0.05 * open + 0.16 * lunge + 0.12 * whip - 0.03 * give
	o.y = -0.5 - 0.06 * open + 0.34 * lunge - 0.05 * give
	o.z = 0.3 * open - 0.3 * lunge
	o.u1, o.u2 = -0.1 * open + 0.22 * lunge, -0.15 * open + 0.28 * lunge
	local wag = out * sin(t * 9)
	o.q1, o.q2, o.q3 = 0.12 * wag, 0.2 * out * sin(t * 9 - 0.7), 0.3 * out * sin(t * 9 - 1.4) -- вилял бы как пёс
	o.fs, o.fd = -0.1 - 0.25 * open + 0.3 * lunge, 0.3 + 0.2 * open - 0.5 * lunge
	o.look, o.tilt = 0, 0.14 * out * sin(t * 3)
end
function Angler.stunt(one: any, u: number, s: any, hands: any, _: number, tools: any)
	local b, k, t, hits = one.body, one.doll.k, u * LONG, one.hits
	local own, stand = b.own, one.doll.d.stand
	if t < 0.2 then
		hits.bite1, hits.bite2, hits.whip, hits.sat = false, false, false, false
		one.fly = nil
	end
	own.hang = ease((t - 0.24) / (TOOK - 0.24)) * (1 - ease((t - FREE) / 0.1))
	local function once(name: string, when: number): boolean
		if t > when and not hits[name] then
			hits[name] = true
			return true
		end
		return false
	end
	local at: Vector3 = one.at.Position
	if once("bite1", BITE1) or once("bite2", BITE2) then
		tools.hear(at, "chomp", 0.8, 0.8)
		Kit.hit(b, 0.5 * b.s)
		Fx.burst(one.at * CF(0, 3.6, -4.4) * A(0.5, 0, 0), 10, DROOL)
	end
	if once("whip", WHIP) then
		tools.hear(at, "whoosh", 0.8, 0.6)
	end
	if once("sat", BACK) then
		tools.hear(at, "land", 0.9, 0.5)
		Kit.hit(b, 3 * b.s)
	end
	local glance = hill(t, 0.02, 0.2, TOOK, UP + 0.1)
	-- Увидел фонарь, привстал и взялся обеими руками; в конце похлопал по лбу.
	s.look += V3(0, 0.55 * glance, 0)
	if t < UP + 0.4 then
		local rise = ease((t - 0.2) / (UP - 0.2))
		s.hip += V3(0, 0.55 * rise, -0.15 * rise)
		s.lean += V3(0.12 * rise, 0, 0)
	end
	if t < UP or t > BACK then
		one.fly, one.flyT, one.flyV = s.hip * k, t, nil
		own.bob = nil
		local give = hill(t, BACK - 0.02, BACK + 0.1, BACK + 0.14, BACK + 0.42)
		local pat = hill(t, BACK + 0.3, BACK + 0.42, LONG - 0.28, LONG - 0.06)
		s.back += V3(0.34 * give + 0.12 * pat, 0, 0)
		if t > BACK then
			hands.rh = { free = max(1 - ease((t - BACK) / 0.14), pat) }
			hands.lh = { free = 1 - ease((t - BACK) / 0.14) }
			s.rh = s.rh:Lerp(V3(0.75, -0.85 + 0.35 * abs(sin(t * 11)), -1.15), pat)
		end
		return
	end
	-- Висит на прямых руках: кисти на фонаре, тело качается под ним. Сорвало вперёд, отмахнуло назад; перед каждым щелчком поджался, на хлёсте ноги отстали.
	local grab = (lamp(b, -1) + lamp(b, 1)) / 2
	-- Руки пружинят: рывок зверя доходит до таза мягче, чем до фонаря.
	grab = Sea.soft(one, "grab", t, grab, 24 + 120 * ease((t - WHIP + 0.15) / 0.1))
	local low = 3.2 * k
	local swing = keys(SWING, t)
	local roll = 0.1 * sin((t - UP) * 3.2 - 0.9) * ease((t - UP) / 0.5) * (1 - ease((t - WHIP) / 0.15))
	if not own.bob then
		local away: Vector3 = (one.fly or s.hip * k) + V3(0, stand, 0) - grab
		own.bob = { swing = math.atan2(away.Z, -away.Y) - swing, long = away.Magnitude - low }
	end
	local fade = 1 - ease((t - UP) / 0.34)
	swing += own.bob.swing * fade
	low += own.bob.long * fade
	local cord = V3(sin(roll) * cos(swing), -cos(roll) * cos(swing), sin(swing)) * low
	local st: any = Stance.of({})
	local hip: Vector3 = grab + cord + A(-swing, 0, 0) * V3(0, 0, (-0.8 - 0.9 * max(0, swing + 0.15)) * k) - V3(0, stand, 0) -- голова и грудь перед краем фонаря, не среди его нитей
	local tuck = hill(t, BITE1 - 0.16, BITE1 - 0.03, BITE1 + 0.12, BITE1 + 0.45) + hill(t, BITE2 - 0.16, BITE2 - 0.03, BITE2 + 0.1, BITE2 + 0.4)
	local flipped = 0
	if t < FREE then
		local was: Vector3, h = one.fly or hip, t - (one.flyT or t)
		if h > 0.001 and h < 0.2 then
			one.flyV = ((one.flyV or Vector3.zero) :: Vector3):Lerp((hip - was) / h, min(1, h * 24))
		end
		one.fly, one.flyT = hip, t
	else
		local long = BACK - FREE
		local e = clamp((t - FREE) / long, 0, 1)
		local from: Vector3, v: Vector3 = one.fly or hip, one.flyV or Vector3.zero
		v = V3(clamp(v.X, -6, 6), clamp(v.Y, 10, 18), clamp(v.Z, 2, 16))
		local e2, e3 = e * e, e * e * e
		local home: Vector3 = s.hip * k
		hip = from * (2 * e3 - 3 * e2 + 1) + v * long * (e3 - 2 * e2 + e) + home * (3 * e2 - 2 * e3) + V3(0, -17, 2) * long * (e3 - e2)
		flipped = -2 * pi * ease(clamp(e / 0.9, 0, 1))
	end
	local free = ease((t - FREE) / 0.1)
	st.hip = hip / k
	st.lean = V3(near(swing * (1 - free) + flipped), 0, -roll * (1 - free))
	st.back = V3(0.25 * tuck + 0.35 * hill(t, FREE, FREE + 0.14, BACK - 0.2, BACK), 0, 0)
	st.look = V3(0.3 * sin(t * 3) * (1 - tuck), -0.55 * max(tuck, hill(t, UP + 0.3, UP + 0.6, FREE - 0.3, FREE)) , 0)
	local pel = hip + V3(0, stand, 0)
	local spin = A(-st.lean.X, 0, -st.lean.Z)
	local done = ease((t - BACK + 0.16) / 0.16)
	local r0: Vector3, l0: Vector3 = s.rf * k, V3(-s.lf.X, s.lf.Y, s.lf.Z) * k
	local function leg(x: number, goal: Vector3): Vector3
		local kick = 0.35 * sin(t * 11 + (if x < 0 then 0 else pi)) * (1 - tuck) * (1 - free) -- болтает ногами
		local curl = max(tuck, hill(t, FREE, FREE + 0.14, BACK - 0.22, BACK - 0.06))
		local p = V3(0.4 * x, -2.55 + 1.5 * curl, kick + 0.15 - 0.95 * curl)
		return (pel + spin * (p * stand / 3)):Lerp(goal, done)
	end
	local rf, lf = leg(1, r0), leg(-1, l0)
	st.lf, st.rf = V3(-lf.X, max(0, lf.Y), lf.Z) / k, V3(rf.X, max(0, rf.Y), rf.Z) / k
	local toe = 0.5 * (1 - tuck) * (1 - done)
	st.lt, st.rt = V3(0.1, toe, 0), V3(0.1, toe, 0)
	st.lh, st.rh = V3(0.9, 1.1, -0.3), V3(0.9, 1.1, -0.3)
	local m = Stance.mix(table.clone(s), st, ease((t - UP) / 0.26) * (1 - ease((t - BACK + 0.1) / 0.1)))
	for key, v in m :: any do
		s[key] = v
	end
	hands.lh, hands.rh = { free = free * (1 - ease((t - BACK + 0.06) / 0.12)) }, { free = free * (1 - ease((t - BACK + 0.06) / 0.12)) }
end
function Angler.thud(one: any, power: number, tools: any)
	flop(one.body, one.at, min(0.35, 0.14 * power), tools)
	tools.hear(one.at.Position, "chomp", 0.8, 0.4 * min(1, power))
end

return Angler :: Kit.Look
