--!strict
-- Морозный тушканчик. Роет ход под снегом прямо к игроку и выныривает у него под ногами: игрок взлетает и падает ему на темя, между ушей. За уши и держится.
-- Скачет на двух ногах, хвост противовесом. Трюк: встаёт столбиком, барабанит лапой, раскручивает уши, повисает в воздухе и шлёпается. Уходит обратно под снег.
-- Числа в мерках и радианах модели (assets/models/frost_jerboa.json), что значит каждое, сказано в Kit.
local Fx = require(script.Parent.Parent.Fx)
local Kit = require(script.Parent.Kit)
local Make = require(script.Parent.Parent.Make)
local Saddle = require(script.Parent.Saddle)
local Stance = require(script.Parent.Parent.Stance)
local V3, CF, A = Vector3.new, CFrame.new, CFrame.Angles
local sin, cos, pi, max, abs, clamp = math.sin, math.cos, math.pi, math.max, math.abs, math.clamp
local wave, hill, keys, ease = Kit.wave, Kit.hill, Kit.keys, Kit.ease
local TAU = pi * 2

local Beast: any = {
	height = 11.4, run = 38, fidget = true, nose = 1.7, zoom = 21, bounce = 15, start = 0.05, room = 6, spring = 1.32, touch = 0, print = 0.45, bow = 0.5, wide = 2.1,
	on = "Head", hold = "Ear", seat = V3(0, 3.36, 0.1), grip = { V3(0.46, 3.6, -0.6), V3(0.42, 3.45, -0.58) }, hang = V3(2.05, -1.2, -0.55),
	pad = { { -0.3, 3.29, -0.1, 0 }, { 0, 3.4, -0.1, 0 }, { 0.3, 3.29, -0.1, 0 }, { -0.3, 3.26, 0.1, 0 }, { 0, 3.38, 0.1, 0 }, { 0.3, 3.26, 0.1, 0 }, { -0.3, 3.11, 0.3, 0 }, { 0, 3.21, 0.3, 0 }, { 0.3, 3.11, 0.3, 0 } },
	push = 1,
	legs = { LegBL = { tip = 1.45, heel = 0.05 }, LegBR = { tip = 1.45, heel = 0.05 } },
	gaits = {
		{ name = "hop", gait = { from = 0, rate = function(v) return 1.35 + 0.05 * v end, duty = 0.42, high = { F = 0, B = 0.5 }, curl = { F = 0, B = 0.7 }, off = { LegBL = 0, LegBR = 0.04 }, hit = 0.5 } },
		{ name = "bound", gait = { from = 13, rate = function(v) return 1.5 + 0.012 * v end, duty = 0.21, high = { F = 0, B = 1.05 }, curl = { F = 0, B = 1 }, off = { LegBL = 0, LegBR = 0.03 }, hit = 0.9 } },
	},
	soft = {
		EarL1 = { 4, 0.5, 0.15 }, EarR1 = { 3.9, 0.5, 0.15 }, EarL2 = { 2.3, 0.28, 0.7 }, EarR2 = { 2.15, 0.28, 0.7 },
		Tail = { 2.6, 0.45, 0.2 }, Tail2 = { 2.2, 0.35, 0.3 }, Tail3 = { 1.9, 0.3, 0.45 },
	},
	poses = {},
}
local P = Beast.poses

local function ears(o: Kit.Pose, root: number, tip: number, out: number) -- назад и врозь; у корня за них держится седок, поэтому корень ходит мало
	o.EarL1, o.EarR1 = V3(root, 0, out * 0.4), V3(root, 0, -out * 0.4)
	o.EarL2, o.EarR2 = V3(tip, 0, out), V3(tip, 0, -out)
end
local function paws(o: Kit.Pose, up: number, t: number) -- лапки у груди
	o.ArmL1, o.ArmR1 = V3(0.25 + up + 0.08 * sin(t), 0, 0), V3(0.25 + up + 0.08 * sin(t + 0.7), 0, 0)
	o.ArmL2, o.ArmR2 = V3(0.3 + 0.4 * up, 0, 0), V3(0.3 + 0.4 * up, 0, 0)
end

-- Стоит: часто дышит, нос дёргается, каждое ухо слушает своё.
local function rest(o: Kit.Pose, _: number, i: Kit.Info)
	local t = i.t
	o.x, o.roll = 0.05 * sin(t * 1.1), -0.02 * sin(t * 1.1)
	o.y, o.arch = -0.04 + 0.018 * sin(t * 5), 0.015 * sin(t * 5)
	o.nose, o.look, o.tilt = 0.03 * sin(t * 1.3) + 0.015 * sin(t * 23) * max(0, sin(t * 0.9)), 0.16 * sin(t * 0.7), 0.05 * sin(t * 0.9 + 1)
	ears(o, 0, 0.06 * sin(t * 1.3), 0.08)
	o.EarL2 += V3(0.35 * max(0, sin(t * 0.77)) ^ 10, 0.4 * max(0, sin(t * 0.77)) ^ 10, 0)
	o.EarR2 += V3(0.35 * max(0, sin(t * 0.61 + 2)) ^ 10, -0.4 * max(0, sin(t * 0.61 + 2)) ^ 10, 0)
	paws(o, 0, t * 2)
	o.Tail, o.Tail2, o.Tail3 = V3(-0.05, 0.2 * sin(t * 1.4), 0), V3(0, 0.25 * sin(t * 1.4 - 0.7), 0), V3(0.1 * sin(t * 2.1), 0.3 * sin(t * 1.4 - 1.3), 0)
end
-- Круг 11 с: прислушался; умылся лапками; почесался задней; подпрыгнул от нетерпения.
function P.idle(o: Kit.Pose, p: number, i: Kit.Info)
	rest(o, p, i)
	local t = (i.t + 10) % 11
	local hark = hill(t, 0.4, 0.7, 1.9, 2.3)
	local wash = hill(t, 3, 3.4, 4.8, 5.2)
	local itch = hill(t, 6.3, 6.7, 7.8, 8.1)
	local h = clamp((t - 9.3) / 0.75, 0, 1)
	o.y += 0.12 * hark - 0.08 * wash - 0.2 * itch
	o.pitch = 0.1 * hark - 0.05 * wash
	o.look = o.look * (1 - max(hark, wash, itch)) + 0.5 * hark * sin((t - 0.7) * 5)
	o.nose += -0.1 * wash + 0.06 * hark
	o.tilt += 0.06 * wash * sin(t * 15) + 0.17 * itch + 0.03 * itch * sin(t * 40)
	o.EarL2 += V3(-0.15 * hark, 0.6 * hark, 0)
	o.EarR2 += V3(-0.15 * hark, -0.6 * hark, 0)
	local rub = sin(t * 15)
	o.ArmL1 += V3(wash * (1.15 + 0.4 * rub), 0, 0)
	o.ArmR1 += V3(wash * (1.15 - 0.4 * rub), 0, 0)
	o.ArmL2 += V3(0.7 * wash, 0, 0)
	o.ArmR2 += V3(0.7 * wash, 0, 0)
	if itch > 0 then
		o.x -= 0.2 * itch
		o.roll += 0.08 * itch
		if itch > 0.5 then
			o.fBR = 1
		end
		o.BR, o.cBR = V3(0.25, 0.75 + 0.12 * sin(t * 40), -0.15) * itch, 0.5 * itch
	end
	if h > 0 and h < 1 then
		o.y += keys({ { 0, 0 }, { 0.25, -0.22 }, { 0.55, 0.5 }, { 0.85, -0.16 }, { 1, 0 } }, h)
		if h > 0.32 and h < 0.78 then
			o.fBL, o.fBR = 1, 1
		end
		o.BL, o.BR = V3(0, 0, 0), V3(0, 0, 0)
		ears(o, 0, 0.5 * hill(h, 0.3, 0.5, 0.6, 0.9), 0.1)
	end
end

-- Высота скачка: в опоре проседает, в полёте дуга.
local function arc(p: number, duty: number, deep: number, high: number): number
	if p < duty then
		return -deep * sin(pi * p / duty)
	end
	local u = (p - duty) / (1 - duty)
	return high * 4 * u * (1 - u)
end
function P.hop(o: Kit.Pose, p: number, i: Kit.Info)
	rest(o, p, i)
	o.x, o.roll, o.look = 0, 0, 0
	o.y = -0.05 + arc(p, 0.42, 0.2, 0.32)
	o.pitch, o.arch = 0.09 * wave(p, 0.5), 0.05 * wave(p, 0.15)
	o.nose = -0.04 * wave(p, 0.55)
	ears(o, 0.05, 0.18 + 0.28 * wave(p, 0.62), 0.08)
	paws(o, 0.2, TAU * p)
	o.Tail, o.Tail2, o.Tail3 = V3(-0.1 + 0.18 * wave(p, 0.55), 0, 0), V3(0.2 * wave(p, 0.67), 0, 0), V3(0.3 * wave(p, 0.8), 0, 0)
end
-- Большие скачки: толчок, вытянулся, подобрал ноги, вынес их вперёд. Хвост машет навстречу телу.
function P.bound(o: Kit.Pose, p: number, i: Kit.Info)
	o.y = -0.1 + arc(p, 0.21, 0.42, 0.72)
	o.pitch = -0.1 + 0.2 * wave(p, 0.3)
	o.arch = 0.03 + 0.14 * wave(p, 0.98)
	o.neck, o.nose = 0, -0.03 + 0.06 * wave(p, 0.35)
	o.BL, o.BR = V3(0, 0, -0.35), V3(0, 0, -0.35)
	o.roll, o.tilt = 0.02 * sin(TAU * p), 0
	ears(o, 0.16, 0.75 + 0.35 * wave(p, 0.55), 0.1)
	paws(o, 0.45 + 0.25 * wave(p, 0.4), TAU * p)
	o.Tail, o.Tail2, o.Tail3 = V3(-0.12 + 0.34 * wave(p, 0.3), 0, 0), V3(0.36 * wave(p, 0.42), 0, 0), V3(0.5 * wave(p, 0.55), 0, 0)
	local _ = i
end
-- Прыжок: вдвое выше обычного, вниз спускается на крутящихся ушах.
function P.air(o: Kit.Pose, _: number, i: Kit.Info)
	local u = i.own.leap or 0.5
	o.fBL, o.fBR = 1, 1
	o.BL = keys({ { 0, V3(0, 0, 0.7) }, { 0.2, V3(0, 0.15, 0.9) }, { 0.5, V3(0, 0.55, 0) }, { 0.85, V3(0, 0.3, -0.45) }, { 1, V3(0, 0, -0.5) } }, u)
	o.BR = o.BL + V3(0, 0.08 * sin(i.t * 13), 0.12 * sin(i.t * 13)) * hill(u, 0.3, 0.5, 0.8, 0.95)
	o.cBL = keys({ { 0, 1.1 }, { 0.3, 1.2 }, { 0.6, 0.4 }, { 1, -0.15 } }, u)
	o.cBR = o.cBL
	o.pitch = keys({ { 0, 0.24 }, { 0.4, 0.12 }, { 0.8, -0.06 }, { 1, -0.02 } }, u)
	o.arch = keys({ { 0, -0.1 }, { 0.5, 0.06 }, { 1, 0.1 } }, u)
	o.nose = 0.04
	ears(o, 0.1, 0.5 - 0.5 * hill(u, 0.3, 0.5, 0.9, 1.1), 0.1)
	paws(o, 0.6, i.t * 11)
	o.Tail, o.Tail2, o.Tail3 = keys({ { 0, V3(0.35, 0, 0) }, { 0.5, V3(-0.1, 0, 0) }, { 1, V3(-0.4, 0, 0) } }, u), V3(0.2 * sin(u * 5), 0, 0), V3(0.3 * sin(u * 5 - 1), 0, 0)
end
function P.land(o: Kit.Pose, p: number, i: Kit.Info)
	rest(o, p, i)
	o.y -= 0.35
	ears(o, 0.05, 0.4, 0.3)
end
-- Припал к снегу и опустил морду горкой: с темени съезжают вперёд.
function P.lie(o: Kit.Pose, p: number, i: Kit.Info)
	rest(o, p, i)
	o.x, o.roll, o.look, o.tilt = 0, 0, 0, 0
	o.y, o.pitch = -0.5, -0.12
	o.neck = -0.34
	ears(o, 0.1, 0.9, 0.5)
end

-- Уши пропеллером: b.own.whirl от 0 до 1. Кончики идут по кругу навстречу друг другу, корни стоят, поэтому за них можно держаться.
function Beast.finish(_: Kit.Pose, b: Kit.Body, dt: number)
	local own = b.own
	local want = own.whirlTo or 0
	if b.state == "air" then
		want = hill(own.leap or 0, 0.35, 0.5, 0.92, 1.05)
	elseif b.state ~= "trick" then
		want = 0
	end
	own.whirl = (own.whirl or 0) + (want - (own.whirl or 0)) * (1 - math.exp(-dt * 9))
	own.turned = ((own.turned or 0) + dt * TAU * 5.5 * own.whirl) % TAU
	if own.whirl > 0.02 then
		for _, q in b.soft do
			if q.name == "EarL2" or q.name == "EarR2" then
				local side = if q.name == "EarL2" then -1 else 1
				local goal = V3(1.15 * cos(own.turned), 0, 1.15 * side * sin(own.turned))
				q.x = q.x:Lerp(goal, own.whirl)
				q.v *= 1 - own.whirl
			end
		end
	end
end

-- Трюк, 6 с.
local LONG = 6
local DRUM, FLY, DROP, HIT = 0.95, 2.45, 4.25, 4.72
function P.trick(o: Kit.Pose, p: number, i: Kit.Info)
	local t = (i.own.trick or 0) * LONG
	rest(o, p, i)
	local tall = hill(t, 0.05, 0.4, 2, 2.3)
	local drum = hill(t, DRUM, DRUM + 0.12, 2, 2.15)
	local set = hill(t, 2.05, 2.35, 2.4, 2.6)
	local up = keys({ { FLY - 0.05, 0 }, { FLY + 0.45, 1 }, { DROP, 1.1 }, { DROP + 0.12, 1.12 }, { HIT, 0 } }, t)
	local oops = hill(t, DROP - 0.1, DROP + 0.05, HIT, HIT + 0.1)
	local flat = hill(t, HIT - 0.03, HIT + 0.08, HIT + 0.2, HIT + 0.55)
	local shake = hill(t, 5.15, 5.3, 5.65, 5.95)
	local hang = if up > 0.02 then 1 else 0
	o.y += 0.16 * tall - 0.4 * set + 1.45 * up + 0.07 * up * sin(t * 7) - 0.55 * flat + 0.02 * drum * sin(t * 58)
	o.x += 0.16 * up * sin(t * 2.6)
	o.pitch = 0.12 * tall - 0.12 * flat + 0.06 * up * sin(t * 3.4)
	o.roll += 0.07 * up * sin(t * 2.6 + 0.8)
	o.look = o.look * (1 - max(tall, up)) + 0.55 * hill(t, 0.2, 0.4, 0.75, 0.95) * sin((t - 0.2) * 8)
	o.nose += 0.02 * drum * sin(t * 58) - 0.14 * oops
	o.tilt += 0.26 * shake * sin(t * 24)
	-- Барабанит правой: лапа падает на пятку-ось.
	local beat = abs(sin((t - DRUM) * pi * 7))
	if drum > 0.5 and hang == 0 then
		o.fBR = 1
	end
	o.BR, o.cBR = V3(0.05, 0.34 * beat, -0.1) * drum, -0.42 * beat * drum
	if hang == 1 then
		o.fBL, o.fBR = 1, 1
		local paddle = t * 9
		o.BL = V3(0, -0.15 + 0.14 * sin(paddle), 0.25 + 0.3 * cos(paddle)):Lerp(V3(0, 0, -0.1), oops)
		o.BR = V3(0, -0.15 - 0.14 * sin(paddle), 0.25 - 0.3 * cos(paddle)):Lerp(V3(0, 0, -0.1), oops)
		o.cBL, o.cBR = 0.8 - oops, 0.8 - oops
	end
	ears(o, 0, 0.05 + 0.5 * flat - 0.3 * oops, 0.08 + 0.5 * flat)
	paws(o, 0.3 * tall + 0.9 * up, t * (3 + 9 * up))
	o.Tail = V3(-0.1 - 0.25 * tall + 0.55 * up, 0.35 * up * sin(t * 5), 0)
	o.Tail3 += V3(0, 0.5 * up * sin(t * 5 - 1.2), 0)
	o.swell = 0.06 * set
end
Beast.trick = { long = LONG, sound = 2.5 / LONG, event = "big" }

local GUST: Make.Burst = { color = Color3.new(1, 1, 1), color2 = Color3.fromHex("CFE4F7"), size = 1.1, life = 0.7, speed = 13, smoke = true, spread = 12, gravity = 4 }
local TAP: Make.Burst = { color = Color3.new(1, 1, 1), color2 = Color3.fromHex("BBD6F0"), size = 0.4, life = 0.5, speed = 13, spread = 40, gravity = 55 }
function Beast.stunt(one: any, u: number, s: Stance.Spec, _: any, _: number, tools: any)
	local t, b = u * LONG, one.body
	local own, base: CFrame = b.own, one.at
	if u < 0.03 then
		own.lit = 0
	end
	own.whirlTo = hill(t, 2.05, 2.5, DROP - 0.12, DROP + 0.05)
	local drum = hill(t, DRUM, DRUM + 0.12, 2, 2.15)
	local up = hill(t, FLY, FLY + 0.45, DROP + 0.1, HIT)
	-- События: удары лапой, вихрь под ним, шлепок.
	local n = if t < DRUM then 0 elseif t < 2.1 then 1 + math.floor((t - DRUM) * 7) elseif t < FLY then 10 elseif t < DROP then 11 + math.floor((t - FLY) / 0.13) elseif t < HIT then 30 elseif t < 5.2 then 31 else 32
	if n > own.lit then
		own.lit = n
		if n < 10 then
			local at = (base * CF(0.6 * b.s, 0.1, -0.6 * b.s)).Position
			Fx.burst(CF(at), 5, TAP)
			tools.hear(at, "step", 0.75, 0.9)
		elseif n > 10 and n < 30 then
			for k = 0, 4 do
				local a = n * 1.1 + k * TAU / 5
				Fx.burst(base * A(0, a, 0) * CF(0, 0.4, -2.2) * A(-1.35, 0.5, 0), 1, GUST)
			end
			if n % 3 == 0 then
				tools.hear(base.Position, "snow_shake", 1.5, 0.35)
			end
		elseif n == 31 then
			tools.puff(base.Position + V3(0, 0.3, 0), 2)
			tools.puff((base * CF(0, 0.3, -2)).Position, 1.2)
			tools.hear(base.Position, "land", 0.9, 0.9)
			Kit.hit(b, 5 * b.s)
		elseif n == 32 then
			Fx.burst(CF(base.Position + V3(0, 3 * b.s, 0)), 14, TAP)
			tools.hear(base.Position, "snow_shake", 1.1, 0.5)
		end
	end
	-- Седок: дрожит от барабана всем телом, на взлёте вцепился в уши и болтает ногами, смотрит вниз; шлёпнулись, мотнул головой.
	local fear = hill(t, DROP - 0.05, DROP + 0.08, HIT, HIT + 0.15)
	local slam = hill(t, HIT, HIT + 0.1, HIT + 0.16, HIT + 0.5)
	local shake = hill(t, 5.2, 5.35, 5.7, 5.98)
	s.back += V3(0.03 * drum * sin(t * 58 - 1) - 0.12 * up + 0.42 * slam, 0.12 * up * sin(t * 3), 0.04 * drum * sin(t * 47) - 0.1 * shake * sin(t * 24 - 1))
	s.look += V3(0.5 * up * sin(t * 2.4), 0.05 * drum * sin(t * 58 - 2) - 0.45 * hill(t, 2.7, 3, 3.7, 4.1) - 0.3 * fear - 0.2 * slam, -0.2 * shake * sin(t * 24 - 1.6))
	local kick = up * (1 - fear)
	s.lf += V3(0.45 * kick, 0.35 * kick + 0.3 * kick * sin(t * 9) + 0.6 * fear, -0.4 * kick * cos(t * 9))
	s.rf += V3(0.45 * kick, 0.35 * kick - 0.3 * kick * sin(t * 9) + 0.6 * fear, 0.4 * kick * cos(t * 9))
	Saddle.rest(one, s, 0.45 * fear * hill(t, DROP, DROP + 0.2, HIT - 0.05, HIT + 0.05))
end

-- Приходит под снегом: бугор бежит к игроку змейкой, за ним сыплется снег.
local TUNNEL = 1.35
function Beast.enter(one: any, floor: CFrame)
	if one.hits.dig then
		one.start = floor * CF(11, 0, -17) * A(0, pi / 2, 0)
	end
	one.gap = TUNNEL
end
function Beast.berth(_: any): CFrame
	return CF(0, 0, -0.2)
end
function Beast.arrive(one: any, base: CFrame, _: number, tools: any): (CFrame, string?, number)
	local own, t = one.body.own, one.t
	own.board = 0
	local left = one.gap - t
	local at = (base * CF(1.5 * sin(t * 9) * hill(left, 0.05, 0.4, 1.1, 1.35), 0, 0)).Position
	tools.mound(one, at, 0.72 * ease(t / 0.2) + 0.05 * sin(t * 40), sin(t * 46), 0.62)
	local n = math.floor(t / 0.09)
	if n ~= own.dug then
		own.dug = n
		tools.puff(at + V3(0, 0.4, 0), 0.5)
		if n % 2 == 0 then
			tools.hear(at, "snow_shake", 0.75, 0.45)
		end
	end
	return base, "board", 0.02
end
-- Зовёт, видит бегущий бугор, ведёт его взглядом; когда тот под ногами, разводит руки.
function Beast.call(one: any, t: number, left: number, at: Vector3): (Stance.Spec, any)
	local s, how = Saddle.call(one, t, left + 0.5, at)
	local near = ease((0.42 - left) / 0.3)
	s.back += V3(0.18 * near, 0, 0)
	s.look = s.look:Lerp(V3(0, -0.55, 0), near)
	s.lh, s.rh = s.lh:Lerp(V3(1.1, -0.9, -0.5), near), s.rh:Lerp(V3(1.1, -0.9, -0.5), near)
	how.reach = 0
	return s, how
end

-- Посадка: снег под ногами вспухает, игрок ловит равновесие; взрыв, зверь вылетает и выносит его на темени; наверху седок отрывается, приземлились, плюхнулся, схватил уши.
local POP, TOP, DOWN = 0.36, 0.68, 0.98
Beast.board = { long = 1.65, root = 0.5, free = 0.95, sat = DOWN + 0.05, weight = 6, pose = function(one: any, t: number): (string?, number)
	one.body.own.board = t
	return if t < 1.3 then "board" else nil, if t < 1.3 then 0.02 else 0.3
end }
function P.board(o: Kit.Pose, p: number, i: Kit.Info)
	local t = i.own.board or 0
	rest(o, p, i)
	o.x, o.roll, o.look, o.tilt = 0, 0, 0, 0
	o.y = keys({ { POP - 0.05, -6.6 }, { TOP - 0.14, 0.75 }, { TOP, 1.3 }, { TOP + 0.12, 1 }, { DOWN, -0.25 }, { DOWN + 0.12, -0.62 }, { DOWN + 0.34, 0.1 }, { DOWN + 0.55, -0.04 } }, t)
	o.pitch = keys({ { POP, 0.32 }, { TOP, 0.12 }, { DOWN, -0.05 }, { DOWN + 0.12, -0.1 }, { DOWN + 0.4, 0 } }, t)
	if t < DOWN - 0.02 then
		o.fBL, o.fBR = 1, 1
	end
	o.BL = keys({ { POP, V3(0, -0.1, 0.7) }, { TOP, V3(0, 0.25, 0.1) }, { DOWN, V3(0, 0.2, -0.1) } }, t)
	o.BR, o.cBL, o.cBR = o.BL, keys({ { POP, 1.1 }, { TOP, 0.6 }, { DOWN, 0 } }, t), keys({ { POP, 1.1 }, { TOP, 0.6 }, { DOWN, 0 } }, t)
	ears(o, 0.1, keys({ { POP, 1.3 }, { TOP, 0.4 }, { DOWN, -0.5 }, { DOWN + 0.15, 0.6 }, { DOWN + 0.4, 0 } }, t), 0.1 + 0.4 * hill(t, DOWN, DOWN + 0.1, DOWN + 0.2, DOWN + 0.5))
	paws(o, 0.8 * hill(t, POP, TOP, TOP, DOWN + 0.2), t * 12)
	o.Tail = V3(keys({ { POP, 0.5 }, { TOP, 0.1 }, { DOWN, -0.6 }, { DOWN + 0.4, 0 } }, t), 0, 0)
end
function Beast.climb(one: any, t: number, tools: any): (Stance.Spec, any)
	local b, k, own = one.body, one.doll.k, one.body.own
	local ride = Saddle.sit(one)
	local spot: CFrame = one.goal
	local swell = 0.72 + 0.4 * ease(t / POP)
	local gone = ease((t - POP) / 0.3)
	tools.mound(one, spot.Position, swell * (1 - gone), sin(t * 60) * (1 - gone), 0.62 + 0.2 * ease(t / POP))
	if t > POP and not one.hits.out then
		one.hits.out = true
		tools.blast(spot.Position)
	end
	if t > DOWN and not one.hits.down then
		one.hits.down = true
		tools.puff(spot.Position, 1.6)
		tools.hear(spot.Position, "land", 0.85, 0.7)
	end
	-- Стоит на бугре: ноги врозь, руки ловят равновесие.
	local lift = 1.5 * ease(t / POP)
	local wob = sin(t * 34) * ease(t / 0.12)
	local y0 = 0.2
	local s = Stance.of({}) :: Stance.Spec
	s.hip = V3(0.12 * wob, lift - 0.35 * ease(t / 0.2), y0) / k
	s.lean, s.back = V3(0.05, 0, 0.09 * wob), V3(0.22, 0, -0.12 * wob)
	s.look = V3(0, -0.5, 0)
	s.lf, s.rf = V3(0.75, lift - 0.05, y0 - 0.1) / k, V3(0.75, lift - 0.05, y0 + 0.1) / k
	s.lh, s.rh = V3(1.5, -0.5 + 0.35 * wob, -0.4), V3(1.5, -0.5 - 0.35 * wob, -0.4)
	-- Темя догнало его: дальше он на звере. w: насколько тело уже там.
	local w = if t < POP then 0 else ease((ride.hip.Y * k - lift + 1.6) / 1.8)
	if w > 0 then
		local fly = hill(t, POP + 0.1, TOP + 0.02, TOP + 0.05, DOWN + 0.05)
		local r = table.clone(ride)
		local over = 1.7 * hill(t, TOP - 0.1, TOP + 0.1, TOP + 0.12, DOWN + 0.05)
		r.hip += V3(0, over, 0) / k
		r.lf += V3(0.25 * fly, over + 0.75 * fly, -0.35 * fly) / k
		r.rf += V3(0.25 * fly, over + 0.95 * fly, -0.1 * fly) / k
		r.lean += V3(-0.16 * fly, 0, 0.12 * fly)
		local slump = hill(t, DOWN, DOWN + 0.12, DOWN + 0.16, DOWN + 0.45)
		r.back += V3(-0.1 * fly + 0.5 * slump, 0, 0)
		r.look += V3(0, 0.15 * fly - 0.3 * slump, 0)
		local wave2 = sin(t * 26)
		r.lh = r.lh:Lerp(V3(0.8, 1.3 + 0.25 * wave2, -0.4), fly)
		r.rh = r.rh:Lerp(V3(0.8, 1.4 - 0.25 * wave2, -0.3), fly)
		local floor = s.hip.Y
		s = Stance.mix(s, r, w)
		s.hip = V3(s.hip.X, max(s.hip.Y, if w < 1 then floor else -9), s.hip.Z)
	end
	if t > DOWN + 0.04 then
		Saddle.rest(one, s)
	end
	local grab = ease((t - DOWN + 0.06) / 0.2)
	local o: any = { step = true }
	if grab > 0 then
		o.lh, o.rh = { at = Kit.grip(b, -1), n = V3(-0.45, 0.85, 0.1), w = grab }, { at = Kit.grip(b, 1), n = V3(0.45, 0.85, 0.1), w = grab }
	end
	local _ = own
	return s, o
end

-- Сход: зверь припал и опустил морду, седок съезжает по лбу, как с горки, и встаёт перед ним.
Beast.leave = { long = 1.25, off = 0.4, feet = 0.78, pose = function(_: any, _: number): (string?, number)
	return "lie", 0.3
end }
local OUT = -5.2
function Beast.spot(_: any): CFrame
	return CF(0, 0, OUT)
end
function Beast.slide(one: any, t: number): (Stance.Spec, any)
	local b, k = one.body, one.doll.k
	local ride = Saddle.sit(one)
	local y = ride.hip.Y * k
	local h = Kit.seat(b).Y
	local function v(x: number, yy: number, zz: number): Vector3
		return V3(x, yy, zz) / k
	end
	local S: any = {
		hip = { { 0, ride.hip }, { 0.2, ride.hip + V3(0, 0.18, -0.25) / k }, { 0.42, v(0, y - 0.35, -1.5) }, { 0.6, v(0, y * 0.42 - 0.3, -3.1) }, { 0.76, v(0, -0.95, OUT + 0.75) }, { 0.86, v(0, -1.05, OUT + 0.35) }, { 1.08, v(0, -0.15, OUT) }, { 1.25, v(0, 0, OUT) } },
		lean = { { 0, ride.lean }, { 0.25, V3(-0.12, 0, 0) }, { 0.45, V3(-0.5, 0, 0) }, { 0.62, V3(-0.42, 0, 0) }, { 0.8, V3(0.12, 0, 0) }, { 0.92, V3(0.42, 0, 0) }, { 1.25, V3(0, 0, 0) } },
		back = { { 0, ride.back }, { 0.3, V3(0.3, 0, 0) }, { 0.6, V3(0.15, 0, 0) }, { 0.9, V3(0.35, 0, 0) }, { 1.25, Vector3.zero } },
		look = { { 0, ride.look }, { 0.3, V3(0, -0.4, 0) }, { 0.9, V3(0, 0, 0) }, { 1.25, V3(0, 0.05, 0) } },
		lf = { { 0, ride.lf }, { 0.2, v(1, h - 0.1, -1.6) }, { 0.42, v(0.6, h * 0.72, -3.4) }, { 0.6, v(0.55, h * 0.3, OUT + 0.1) }, { 0.74, v(0.52, 0, OUT - 0.25), hold = true }, { 1.25, v(0.5, 0, OUT - 0.1) } },
		rf = { { 0, ride.rf }, { 0.22, v(1, h, -1.5) }, { 0.44, v(0.6, h * 0.76, -3.2) }, { 0.63, v(0.55, h * 0.3, OUT + 0.3) }, { 0.78, v(0.52, 0, OUT + 0.15), hold = true }, { 1.25, v(0.5, 0, OUT + 0.1) } },
		lt = { { 0, ride.lt }, { 0.3, V3(0.1, 0, 0) }, { 1.25, Vector3.zero } },
		rt = { { 0, ride.rt }, { 0.3, V3(0.1, 0, 0) }, { 1.25, Vector3.zero } },
		lh = { { 0, ride.lh }, { 0.45, V3(0.9, -0.3, 0.2) }, { 0.65, V3(1, 0.5, -0.4) }, { 0.9, V3(0.7, -0.9, -0.7) }, { 1.25, V3(0.35, -1.9, 0) } },
		rh = { { 0, ride.rh }, { 0.45, V3(0.9, -0.3, 0.2) }, { 0.65, V3(1, 0.7, -0.4) }, { 0.9, V3(0.7, -0.9, -0.7) }, { 1.25, V3(0.35, -1.9, 0) } },
	}
	local s = Stance.play(S, t, ride)
	local o: any = { step = true }
	local w = 1 - ease((t - 0.12) / 0.16)
	o.lh, o.rh = { at = Kit.grip(b, -1), n = V3(-0.45, 0.85, 0.1), w = w }, { at = Kit.grip(b, 1), n = V3(0.45, 0.85, 0.1), w = w }
	return s, o
end

-- Уходит: помахал ушами, подпрыгнул и нырнул в снег головой.
function P.dive(o: Kit.Pose, p: number, i: Kit.Info)
	local t = i.own.dive or 0
	rest(o, p, i)
	o.x, o.roll, o.look = 0, 0, 0
	local nod = hill(t, 0.05, 0.2, 0.7, 0.85)
	o.tilt = 0.16 * nod * sin(t * 13)
	o.y = keys({ { 0.7, 0 }, { 0.88, -0.35 }, { 1.12, 1.35 }, { 1.24, 1.1 }, { 1.55, -6.6 } }, t)
	o.pitch = keys({ { 0.85, 0 }, { 1.05, 0.25 }, { 1.35, -1.35 } }, t)
	o.z = keys({ { 0.88, 0 }, { 1.55, -1.7 } }, t)
	if t > 0.95 then
		o.fBL, o.fBR = 1, 1
		o.BL, o.BR, o.cBL, o.cBR = V3(0, 0, 0.75), V3(0, 0, 0.75), 1.1, 1.1
	end
	ears(o, 0, 0.25 * nod * sin(t * 13) + keys({ { 0.9, 0 }, { 1.2, 0.9 } }, t), 0.25 * nod)
	paws(o, 1.4 * hill(t, 0.9, 1.15, 2, 3), t)
	o.Tail = V3(-0.5 * hill(t, 1, 1.2, 1.4, 1.6), 0, 0)
end
function Beast.depart(s: any, dt: number, tools: any): (CFrame, string?, number, boolean)
	local own = s.body.own
	own.dive = s.t
	if s.t > 1.3 and not s.out then
		s.out = true
		tools.blast((s.at * CF(0, 0, -2.6)).Position)
	end
	local _ = dt
	return s.at, "dive", 0.25, s.t > 1.65
end

return Beast :: Kit.Look
