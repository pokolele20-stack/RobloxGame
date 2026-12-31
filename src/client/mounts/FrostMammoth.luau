--!strict
-- Снежный мамонт. Подсаживает хоботом: игрок встаёт на изгиб, мамонт поднимает его и забрасывает на загривок. Ходит иноходью, снег подскакивает от шага.
-- На месте не прыгает, а встаёт на дыбы и бьёт передними. Трюк: набирает снег хоботом и обливает себя и седока.
-- Числа в мерках и радианах модели (assets/models/frost_mammoth.json), что значит каждое, сказано в Kit.
local Fx = require(script.Parent.Parent.Fx)
local Kit = require(script.Parent.Kit)
local Make = require(script.Parent.Parent.Make)
local Saddle = require(script.Parent.Saddle)
local Stance = require(script.Parent.Parent.Stance)
local V3, CF, A = Vector3.new, CFrame.new, CFrame.Angles
local sin, cos, pi, max = math.sin, math.cos, math.pi, math.max
local wave, hill, keys, ease = Kit.wave, Kit.hill, Kit.keys, Kit.ease
local TAU = pi * 2

local Beast: any = {
	height = 12.2, run = 32, nose = 10.2, zoom = 25, bounce = 10, start = 0.7, bow = 0.45, hop = 0.35, spring = 0.63, room = 24, rear = 1.15, turn = 0.72, touch = 0.1, print = 0.75,
	from = CF(17, 0, -15) * A(0, pi / 2, 0),
	seat = V3(0, 9.5, 0.95), grip = { V3(0.95, 10.45, 0.22) }, wide = 2.7, hang = V3(1.95, -1.05, -0.05),
	pad = { { -0.3, 9.84, 0.70, 1.00 }, { 0, 9.56, 0.70, 1.00 }, { 0.3, 9.84, 0.70, 1.00 }, { -0.3, 9.40, 0.95, 1.00 }, { 0, 9.50, 0.95, 1.00 }, { 0.3, 9.40, 0.95, 1.00 }, { -0.3, 9.64, 1.20, 0.00 }, { 0, 9.84, 1.20, 0.00 }, { 0.3, 9.73, 1.20, 0.00 } },
	legs = { LegFL = { tip = 1.25, heel = 0.85, y = 0.15, z = -2.3 }, LegFR = { tip = 1.25, heel = 0.85, y = 0.15, z = -2.3 }, LegBL = { tip = 1, heel = 0.85, y = 0.15, z = 2.75 }, LegBR = { tip = 1, heel = 0.85, y = 0.15, z = 2.75 } },
	gaits = { -- иноходь: ноги одной стороны идут почти вместе
		{ name = "walk", gait = { from = 0, rate = function(v) return 0.55 + 0.11 * v end, duty = 0.62, high = { F = 0.75, B = 0.6 }, curl = { F = 0.3, B = 0.3 }, off = { LegBL = 0, LegFL = 0.14, LegBR = 0.5, LegFR = 0.64 }, hit = 0.55 } },
		{ name = "amble", gait = { from = 9, rate = function(v) return 0.95 + 0.06 * v end, duty = 0.42, high = { F = 0.95, B = 0.75 }, curl = { F = 0.4, B = 0.35 }, off = { LegBL = 0, LegFL = 0.12, LegBR = 0.5, LegFR = 0.62 }, hit = 0.8 } },
		{ name = "charge", gait = { from = 20, rate = function(v) return 1.2 + 0.036 * v end, duty = 0.3, high = { F = 1.25, B = 0.95 }, curl = { F = 0.5, B = 0.45 }, off = { LegBL = 0, LegFL = 0.16, LegBR = 0.5, LegFR = 0.66 }, hit = 1.1 } },
	},
	soft = {
		Trunk1 = { 3.2, 0.6, 0.12 }, Trunk2 = { 3, 0.5, 0.16 }, Trunk3 = { 2.8, 0.45, 0.2 }, Trunk4 = { 2.8, 0.4, 0.24 },
		EarL = { 1.9, 0.3, 0.35 }, EarR = { 1.8, 0.3, 0.35 }, Tail = { 1.6, 0.25, 0.6 },
	},
	poses = {},
}
local P = Beast.poses

-- Хобот: каждое звено прибавляет наклон вперёд-вверх (плюс) или под себя (минус), side качает его вбок волной.
local function trunk(o: Kit.Pose, a: number, b: number, c: number, d: number, side: number, t: number)
	o.Trunk1, o.Trunk2 = V3(a, 0.25 * side * sin(t), 0.35 * side * sin(t)), V3(b, 0, 0.45 * side * sin(t - 0.6))
	o.Trunk3, o.Trunk4 = V3(c, 0, 0.5 * side * sin(t - 1.2)), V3(d, 0, 0.5 * side * sin(t - 1.8))
end
local function ears(o: Kit.Pose, out: number, back: number) -- out: оттопырены
	o.EarL, o.EarR = V3(0, -out, back), V3(0, out, -back)
end

local function rest(o: Kit.Pose, _: number, i: Kit.Info)
	local t = i.t
	local sway = sin(t * 0.95) -- слоны качаются с боку на бок
	o.x, o.y, o.roll = 0.22 * sway, -0.12 + 0.03 * sin(t * 1.6), -0.03 * sway
	o.arch, o.pitch = 0.015 * sin(t * 1.6), 0.008 * sin(t * 0.7)
	o.neck, o.nose = 0.03 * sin(t * 1.6 - 0.6), -0.04 + 0.04 * sin(t * 0.8)
	o.look, o.tilt = 0.22 * sin(t * 0.5) + 0.1 * sin(t * 1.3), 0.05 * sin(t * 0.95 - 0.5)
	ears(o, 0.12 + 0.3 * max(0, sin(t * 0.9)) ^ 4 * sin(t * 7), 0)
	trunk(o, 0.04 + 0.06 * sin(t * 0.8), 0.05 * sin(t * 0.8 - 0.7), -0.1 + 0.1 * sin(t * 0.8 - 1.4), -0.15 + 0.15 * sin(t * 0.8 - 2), 0.5, t * 0.95)
	o.Tail = V3(0.1, 0.35 * sin(t * 2.3) * max(0, sin(t * 0.6)), 0)
end
-- Стоит: шарит хоботом по снегу, хлопает ушами, тянется хоботом к седоку, переступает передней. Круг 14 с.
function P.idle(o: Kit.Pose, p: number, i: Kit.Info)
	rest(o, p, i)
	local t = (i.t + 13) % 14
	local grope = hill(t, 0.3, 1.1, 2.6, 3.4)
	local flap = hill(t, 4.2, 4.5, 5.6, 6.1)
	local reach = hill(t, 7, 8, 9.3, 10.2)
	local dig, on = hill(t, 11, 11.3, 12.3, 12.7), hill(t, 10.8, 11.2, 12.4, 12.9)
	o.nose += -0.18 * grope + 0.12 * reach - 0.06 * on
	o.neck += -0.14 * grope + 0.06 * flap + 0.05 * reach
	o.look = o.look * (1 - max(grope, reach)) + 0.35 * reach
	o.tilt += 0.09 * flap * sin(t * 9)
	local beat = sin(t * 13)
	o.EarL += V3(0, -0.45 - 0.45 * beat, 0) * flap
	o.EarR += V3(0, 0.45 + 0.45 * beat, 0) * flap
	o.Trunk1 += V3(0.12 * grope + 1.9 * reach, 0.3 * grope * sin(t * 2.2), 0.3 * grope * sin(t * 2.2))
	o.Trunk2 += V3(0.1 * grope + 0.75 * reach, 0, 0.25 * grope * sin(t * 2.2 - 0.6))
	o.Trunk3 += V3(-0.1 * grope + 0.55 * reach, 0, 0.2 * grope * sin(t * 2.2 - 1.1))
	o.Trunk4 += V3(-0.45 * grope + (0.5 + 0.35 * sin(t * 6)) * reach + 0.18 * grope * sin(t * 11), 0, 0)
	o.x += 0.25 * on
	o.roll -= 0.03 * on
	if dig > 0.5 then
		o.fFL = 1
	end
	if dig > 0 then
		local scrape = (t - 11.3) * TAU / 0.6
		o.FL, o.cFL = V3(0, 0.25 + 0.3 * max(0, sin(scrape)), -0.4 + 0.6 * cos(scrape)) * dig, 0.15 + 0.2 * max(0, sin(scrape))
	end
end
function P.walk(o: Kit.Pose, p: number, i: Kit.Info)
	o.y = -0.34 + 0.09 * wave(p, 0.32, 2)
	o.x, o.roll = -0.24 * wave(p, 0.3), 0.055 * wave(p, 0.3) -- тело валится на ту сторону, что стоит
	o.pitch, o.arch = 0.015 * wave(p, 0.2, 2), 0.02 * wave(p, 0.4, 2)
	o.bend = 0.05 * wave(p, 0.05)
	o.neck, o.nose = 0.05 * wave(p, 0.45, 2), -0.05 + 0.03 * wave(p, 0.55, 2)
	o.look, o.tilt = -0.05 * wave(p, 0.35), -0.05 * wave(p, 0.42)
	ears(o, 0.12 + 0.12 * wave(p, 0.6, 2), 0)
	trunk(o, 0.06 + 0.06 * wave(p, 0.5, 2), 0, -0.1, -0.15, 0.9, TAU * (p + 0.1))
	o.Tail = V3(0.12, 0.3 * wave(p, 0.5), 0)
	local _ = i
end
-- Разогнался: тело идёт вперёд, голова кивает на каждый удар, хобот поджат, уши парусом.
function P.amble(o: Kit.Pose, p: number, i: Kit.Info)
	o.y = -0.55 + 0.2 * wave(p, 0.5, 2)
	o.x, o.roll = -0.3 * wave(p, 0.26), 0.085 * wave(p, 0.26)
	o.pitch, o.arch = -0.02 + 0.03 * wave(p, 0.3, 2), 0.03 + 0.05 * wave(p, 0.5, 2)
	o.bend, o.z = 0.06 * wave(p, 0.05), -0.1 * wave(p, 0.4, 2)
	o.neck, o.nose = 0.01 + 0.07 * wave(p, 0.62, 2), 0.05 * wave(p, 0.74, 2)
	o.look, o.tilt = -0.04 * wave(p, 0.3), -0.07 * wave(p, 0.36)
	ears(o, 0.5 + 0.3 * wave(p, 0.7, 2), 0)
	trunk(o, 0.55 + 0.12 * wave(p, 0.8, 2), 0.2 + 0.12 * wave(p, 0.92, 2), 0.25 + 0.12 * wave(p, 0.04, 2), 0.35, 0.7, TAU * (p + 0.1))
	o.Tail = V3(-0.7 + 0.2 * wave(p, 0.6, 2), 0.3 * wave(p, 0.5), 0)
	local _ = i
end

P.charge = P.amble

-- Прыжок. На месте: садится на задние, встаёт на дыбы, бьёт передними (own.rear 0…1). На бегу: тяжёлый подскок, own.leap от толчка до земли.
function P.air(o: Kit.Pose, p: number, i: Kit.Info)
	local r = i.own.rear or 0
	rest(o, p, i)
	if r > 0 then
		local up = keys({ { 0, 0 }, { 0.1, -0.12 }, { 0.42, 1 }, { 0.56, 1.02, hold = true }, { 0.74, 0 }, { 1, 0 } }, r)
		o.fFL, o.fFR = if r > 0.1 and r < 0.66 then 1 else 0, if r > 0.13 and r < 0.68 then 1 else 0
		local kick = sin((r - 0.3) * 30) * hill(r, 0.3, 0.38, 0.55, 0.62)
		o.pitch, o.y, o.z = 0.58 * up, 1.3 * up - 0.25 * hill(r, 0, 0.08, 0.1, 0.2), 0.75 * up
		o.y -= 0.35 * hill(r, 0.72, 0.8, 0.82, 1)
		o.arch = -0.12 * up
		o.FL, o.FR = V3(0, 1.1 * up, -0.9 * up + 0.7 * kick), V3(0, 1.1 * up, -0.9 * up - 0.7 * kick)
		o.cFL, o.cFR = 0.5 * up, 0.5 * up
		o.neck, o.nose = 0.1 * up, 0.35 * up - 0.12 * hill(r, 0.7, 0.8, 0.85, 1)
		trunk(o, 1.5 * max(0, up), 0.5 * max(0, up), 0.3 * max(0, up), 0.3 * max(0, up), 0.2, i.t * 6)
		ears(o, 0.9 * max(0, up), 0)
	else
		local u = i.own.leap or 0.5
		o.fFL, o.fFR, o.fBL, o.fBR = 1, 1, 1, 1
		o.FL, o.FR = keys({ { 0, V3(0, 0.6, 0) }, { 0.4, V3(0, 1.2, -1.1) }, { 1, V3(0, 0.1, -0.9) } }, u), keys({ { 0, V3(0, 0.4, 0.3) }, { 0.45, V3(0, 1, -0.7) }, { 1, V3(0, 0, -0.5) } }, u)
		o.BL, o.BR = keys({ { 0, V3(0, 0, 0.7) }, { 0.5, V3(0, 0.8, 0.8) }, { 1, V3(0, 0.2, -0.3) } }, u), keys({ { 0, V3(0, 0, 0.9) }, { 0.5, V3(0, 0.6, 1.1) }, { 1, V3(0, 0.1, 0) } }, u)
		o.pitch, o.y = keys({ { 0, 0.1 }, { 0.4, 0.08 }, { 1, -0.07 } }, u), -0.3
		o.neck, o.nose = 0.1, 0.08
		trunk(o, 0.7, 0.3, 0.25, 0.3, 0.3, i.t * 6)
		ears(o, 1 - 0.4 * u, 0)
	end
end
function P.land(o: Kit.Pose, p: number, i: Kit.Info)
	rest(o, p, i)
	o.y -= 0.45
	o.neck -= 0.1
	ears(o, 0.6, 0)
end
-- Опустился на передние колени: слезать ближе.
function P.lie(o: Kit.Pose, p: number, i: Kit.Info)
	rest(o, p, i)
	o.x, o.roll = 0, 0
	o.y, o.pitch = -1.5, -0.13
	o.FL, o.FR = V3(0.2, 0, -0.9), V3(0.2, 0, 0.5)
	o.nose = 0.05
	trunk(o, 0.35, 0.1, 0.1, 0.2, 0.4, i.t)
end

-- Трюк, 5,6 с: запускает хобот в снег, втягивает, забрасывает над собой и поливает; снег падает на обоих, мамонт отряхивает уши. own.trick от 0 до 1.
local LONG = 5.6
function P.trick(o: Kit.Pose, p: number, i: Kit.Info)
	local t = (i.own.trick or 0) * LONG
	rest(o, p, i)
	local dip = hill(t, 0.1, 0.7, 1.55, 1.9)
	local suck = hill(t, 0.7, 1.4, 1.9, 2.4)
	local swing = keys({ { 1.5, 0 }, { 2.15, 1.08 }, { 2.4, 1 }, { 3.9, 1 }, { 4.5, 0 } }, t)
	local blow = hill(t, 2.2, 2.35, 3.6, 3.9)
	local shake = hill(t, 4.1, 4.3, 5, 5.5)
	local calm = 1 - max(dip, swing > 0 and 1 or 0)
	o.y += -0.5 * dip + 0.18 * suck
	o.pitch += -0.05 * dip + 0.07 * swing
	o.swell = 0.16 * suck - 0.05 * blow
	o.neck, o.nose = o.neck * calm - 0.22 * dip + 0.1 * swing, -0.22 * dip + 0.04 * swing + 0.03 * blow * sin(t * 40)
	o.look, o.tilt = o.look * calm + 0.14 * blow * sin(t * 3.2), 0.05 * blow * sin(t * 3.2 + 1) + 0.24 * shake * sin(t * 21)
	local gulp = 0.07 * hill(t, 0.7, 0.8, 1.4, 1.55) * sin(t * 20)
	o.Trunk1 = V3(-0.05 * dip + 1.75 * swing + gulp, 0, 0.12 * blow * sin(t * 3.2))
	o.Trunk2 = V3(0.12 * dip + 0.75 * swing, 0, 0.15 * blow * sin(t * 3.2 - 0.4))
	o.Trunk3 = V3(-0.1 * dip + 0.3 * swing + gulp, 0, 0.15 * blow * sin(t * 3.2 - 0.8))
	o.Trunk4 = V3(-0.9 * dip - 0.75 * swing + 0.06 * blow * sin(t * 40), 0, 0.15 * blow * sin(t * 3.2 - 1.2))
	local beat = sin(t * 19)
	ears(o, 0.15 * dip + 0.55 * swing + 0.7 * shake * (0.6 + 0.6 * beat), 0)
	o.roll += 0.05 * shake * sin(t * 21 - 0.9)
end
Beast.trick = { long = LONG, sound = 2.2 / LONG, event = "big" }

-- Тяжёлый: снег подскакивает от каждого шага, под ногой глухо бухает.
function Beast.footfall(b: Kit.Body, _: string, at: Vector3, _: number, tools: any)
	local fast = math.clamp(b.info.speed / b.look.run, 0, 1)
	tools.puff(at + V3(0, 0.2, 0), 0.25 + 0.35 * fast)
	tools.hear(at, "land", 0.6, 0.1 + 0.25 * fast)
end
local SUCK: Make.Burst = { color = Color3.new(1, 1, 1), color2 = Color3.fromHex("D5E8F8"), size = 0.6, life = 0.35, speed = 5, spread = 70, gravity = -20 }
local JET: Make.Burst = { color = Color3.new(1, 1, 1), color2 = Color3.fromHex("CFE4F7"), size = 2.6, life = 1.3, speed = 22, smoke = true, spread = 16, gravity = 30 }
local BITS: Make.Burst = { color = Color3.new(1, 1, 1), color2 = Color3.fromHex("BBD6F0"), size = 0.7, life = 1.4, speed = 25, spread = 20, gravity = 38 }
local OFF: Make.Burst = { color = Color3.new(1, 1, 1), color2 = Color3.fromHex("D5E8F8"), size = 0.45, life = 0.7, speed = 13, spread = 90, gravity = 40 }
-- Конец хобота относительно земли под мамонтом; изгиб, на который встают.
local function tip(b: Kit.Body): CFrame
	return Kit.bone(b, "Trunk4") * CF((V3(0, 3.3, -9.3) - b.homes.Trunk4 / b.s) * b.s)
end
local function hook(b: Kit.Body): Vector3
	return Kit.bone(b, "Trunk4") * ((V3(0, 2.35, -8.55) - b.homes.Trunk4 / b.s) * b.s)
end
function Beast.stunt(one: any, u: number, s: Stance.Spec, hands: any, _: number, tools: any)
	local t, b = u * LONG, one.body
	local base: CFrame = one.at
	local list = b.own
	if u < 0.03 then
		list.lit = 0
	end
	-- Втягивает снег, потом струя: залпы каждые 0,12 с.
	local n = if t < 0.75 then 0 elseif t < 1.5 then 1 + math.floor((t - 0.75) / 0.18) elseif t < 2.3 then 5 elseif list.lit >= 30 then 30 elseif t < 3.75 then 6 + math.floor((t - 2.3) / 0.12) else 19
	if n > list.lit then
		list.lit = n
		local at = base * tip(b)
		if n < 6 then
			Fx.burst(CF(V3(at.X, base.Y + 0.2, at.Z)), 4, SUCK)
			tools.hear(at.Position, "snow_shake", 1.5, 0.3)
		elseif t < 3.8 then
			local way = at.RightVector:Cross((at.Position - base * Kit.bone(b, "Trunk4").Position).Unit) -- струя идёт вдоль конца хобота
			local out = (at.Position - base * Kit.bone(b, "Trunk4").Position).Unit
			local jet = CFrame.fromMatrix(at.Position, at.RightVector, out, way)
			Fx.burst(jet, 6, JET)
			Fx.burst(jet, 9, BITS)
			if n % 3 == 0 then
				tools.hear(at.Position, "snow_out", 1.25, 0.45)
			end
		end
	end
	if t > 4.4 and list.lit < 30 then -- снег слетает с головы седока и с ушей мамонта
		list.lit = 30
		local head = one.char:FindFirstChild("Head") :: BasePart?
		if head then
			Fx.burst(CF(head.Position), 14, OFF)
		end
		for _, ear in { "EarL", "EarR" } do
			Fx.burst(CF((base * Kit.bone(b, ear)).Position), 10, OFF)
		end
		tools.hear(base.Position, "snow_shake", 1, 0.7)
	end
	-- Седок: смотрит, что тот задумал; над ним поднимается хобот, он прячет голову под руку; потом стряхивает снег и смеётся, качаясь.
	local peek, hide, wipe = hill(t, 0.4, 0.8, 1.5, 1.9), hill(t, 2.15, 2.5, 3.9, 4.2), hill(t, 4.2, 4.5, 5.1, 5.5)
	s.back += V3(0.22 * peek + 0.34 * hide - 0.08 * wipe, 0.25 * peek - 0.12 * hide + 0.12 * wipe * sin(t * 17), 0.12 * peek + 0.1 * wipe * sin(t * 17))
	s.look += V3(0.25 * peek + 0.2 * wipe * sin(t * 17 - 0.6), -0.25 * peek - 0.35 * hide, 0.12 * wipe * sin(t * 17 - 1))
	local cover = max(hide, wipe)
	hands.rh = { free = cover }
	s.rh = s.rh:Lerp(V3(-0.35, 1.05 + 0.05 * sin(t * 22), -0.55):Lerp(V3(-0.1 + 0.35 * sin(t * 17), 0.75, -0.7), wipe), cover)
	Saddle.rest(one, s)
end

-- Зовёт стоя перед мордой: руки к хоботу.
function Beast.call(one: any, t: number, left: number, at: Vector3): (Stance.Spec, any)
	local s, how = Saddle.call(one, t, left, at)
	how.at = Kit.bone(one.body, "Trunk3").Position + V3(0.3 * one.side, 0, -0.75)
	return s, how
end
function Beast.berth(one: any): CFrame
	return CF(0, 0, -11.3) * A(0, pi, 0)
end

-- Посадка: встал на изгиб хобота, держится за него; мамонт приседает, поднимает и забрасывает; в воздухе разворот, плюхнулся на загривок.
local LIFT, TOSS, SAT = 0.62, 1.2, 1.78
Beast.board = { long = 2.35, root = 0.75, free = 1.7, sat = SAT, weight = 8, pose = function(one: any, t: number): (string?, number)
	one.body.own.board = t
	one.body.own.glance = 0
	return if t < 2 then "board" else nil, if t < 2 then 0.22 else 0.35
end }
function P.board(o: Kit.Pose, p: number, i: Kit.Info)
	local t = i.own.board or 0
	rest(o, p, i)
	o.x, o.roll, o.look, o.tilt = 0, 0, 0, 0
	local down = hill(t, 0, 0.25, LIFT - 0.05, LIFT + 0.2)
	local lift = keys({ { LIFT - 0.02, 0 }, { 0.9, 0.42 }, { TOSS, 1 }, { TOSS + 0.12, 1.12 }, { 1.6, 0.7 }, { 2.1, 0 } }, t)
	local squat = hill(t, 0.36, 0.56, 0.6, 0.85)
	o.y += -0.45 * squat + 0.25 * hill(t, 0.8, TOSS, TOSS + 0.1, 1.6)
	o.pitch = -0.05 * squat + 0.1 * lift
	o.neck, o.nose = 0, 0.04 * down - 0.08 * squat + 0.18 * lift - 0.2 * hill(t, TOSS + 0.05, TOSS + 0.25, SAT, 2.1)
	-- Сумма наклонов около нуля: изгиб остаётся ступенькой, пока хобот идёт вверх.
	o.Trunk1 = V3(0.3 * down + 0.05 * squat + 2.05 * lift, 0, 0)
	o.Trunk2 = V3(-0.1 * down - 0.35 * lift, 0, 0)
	o.Trunk3 = V3(-0.1 * down - 0.95 * lift, 0, 0)
	o.Trunk4 = V3(-0.1 * down - 1.15 * lift, 0, 0)
	ears(o, 0.35 * squat + 0.7 * lift, 0)
	o.Tail = V3(-0.5 * lift, 0, 0)
end
function Beast.climb(one: any, t: number): (Stance.Spec, any)
	local b, k = one.body, one.doll.k
	local ride = Saddle.sit(one)
	local stand = one.look.berth(one):Inverse().Position -- где он стоит, в осях мамонта
	local step = hook(b)
	local y0 = stand.Z
	local function v(p: Vector3): Vector3
		return p / k
	end
	-- Стоит на хоботе: стопы на изгибе, таз над ними, руки на хоботе перед ним. Лицом к мамонту: поворот пи.
	local on = ease((t - 0.16) / 0.24)
	local dip = hill(t, 0.36, 0.56, 0.62, 0.85)
	local fly = math.clamp((t - TOSS) / (SAT - TOSS), 0, 1)
	local s = Stance.of({}) :: Stance.Spec
	local feet = V3(0, 0, y0):Lerp(step, on) + V3(0, 0.35 * hill(t, 0.1, 0.22, 0.3, 0.42), 0)
	local hip = feet + V3(0, -0.5 * dip - 0.12 * on, 0)
	if fly > 0 then -- бросок: по дуге через темя, на лету разворот
		one.toss = one.toss or feet
		local from, to = one.toss, ride.hip * k
		local q = from:Lerp(to, fly)
		hip = V3(q.X, q.Y + 4 * 2.1 * fly * (1 - fly), q.Z)
	else
		one.toss = feet
	end
	local turn = ease((fly - 0.12) / 0.62)
	local tuck = hill(fly, 0.05, 0.3, 0.5, 0.85)
	local yaw = pi * (1 - turn)
	local face = A(0, yaw, 0)
	s.hip = v(hip)
	s.lean = V3(0.1 * on + 0.22 * dip - 0.12 * tuck, yaw, 0.18 * sin(pi * turn))
	s.back = V3(0.1 * on + 0.35 * dip + 0.25 * tuck, 0, 0)
	s.look = V3(yaw, 0.25 * on - 0.2 * dip - 0.35 * tuck, 0)
	-- Ноги: сперва правая на хобот, за ней левая; в полёте поджаты и врозь.
	local r1, l1 = ease((t - 0.08) / 0.2), ease((t - 0.24) / 0.2)
	local ground = V3(0, 0, y0)
	local function foot(side: number, u: number): Vector3
		local p = (ground + face * V3(0.5 * side, 0, 0)):Lerp(step + face * V3(0.34 * side, 0.02, 0), u) + V3(0, 0.55 * sin(pi * u), 0)
		if fly > 0 then
			local hang = hip + face * V3((0.5 + 0.75 * tuck) * side, 0.15 + 0.85 * tuck, -0.35 * tuck)
			p = p:Lerp(hang, ease(fly / 0.15))
		end
		return p
	end
	local rf, lf = foot(1, r1), foot(-1, l1)
	s.rf, s.lf = v(rf), v(V3(-lf.X, lf.Y, lf.Z))
	s.lt, s.rt = V3(yaw, 0.15, 0), V3(-yaw, 0.15, 0)
	s.lh, s.rh = V3(0.4 + 0.7 * tuck, -0.9 + 1.7 * tuck, -0.7), V3(0.4 + 0.7 * tuck, -0.9 + 1.7 * tuck, -0.7)
	local o: any = { step = true }
	if fly > 0.72 then -- сел: дальше обычная посадка с просадкой
		s = Stance.mix(s, ride, ease((fly - 0.72) / 0.28))
	end
	if t >= SAT then
		s = ride
		local slump = hill(t, SAT, SAT + 0.1, SAT + 0.14, SAT + 0.4)
		s.back += V3(0.45 * slump - 0.14 * hill(t, SAT + 0.25, SAT + 0.4, SAT + 0.42, 2.35), 0, 0)
		s.look += V3(0, -0.2 * slump, 0)
		s.hip -= V3(0, 0.05 * slump, 0)
		Saddle.rest(one, s)
	end
	if t < TOSS + 0.02 then -- держится за хобот
		local t3 = Kit.bone(b, "Trunk3")
		local w = 0.92 + 0.08 * ease(t / 0.2)
		o.lh = { at = t3 * V3(0.45 * b.s, 0.5 * b.s, -0.7 * b.s), n = V3(0.4, 0.2, -1), w = w }
		o.rh = { at = t3 * V3(-0.45 * b.s, 0.9 * b.s, -0.7 * b.s), n = V3(-0.4, 0.2, -1), w = ease((t - 0.1) / 0.2) }
	elseif t > SAT - 0.12 then
		local w = ease((t - SAT + 0.12) / 0.2)
		o.lh, o.rh = { at = Kit.grip(b, -1), n = V3(-0.45, 0.85, 0.1), w = w }, { at = Kit.grip(b, 1), n = V3(0.45, 0.85, 0.1), w = w }
	end
	return s, o
end

-- Сход: мамонт опускается на передние, седок перекидывает ногу и съезжает по лопатке спиной к ней.
Beast.leave = { long = 1.35, off = 0.45, feet = 0.92, pose = function(one: any, t: number): (string?, number)
	one.body.own.glance = one.side * -0.35 * hill(t, 0.3, 0.7, 5, 6)
	return "lie", 0.42
end }
function Beast.spot(one: any): CFrame -- слезает лицом от мамонта
	return CF(one.side * (one.look.wide + 1.35), 0, 0.2) * A(0, -one.side * pi / 2, 0)
end
function Beast.slide(one: any, t: number): (Stance.Spec, any)
	local b, k = one.body, one.doll.k
	local q = Kit.seat(b)
	local ride = Saddle.sit(one)
	local z, h = q.Z, q.Y
	local y = ride.hip.Y * k
	local X = -(one.look.wide + 1.35)
	local function v(x: number, yy: number, zz: number): Vector3
		return V3(x, yy, zz) / k
	end
	local S: any = {
		hip = { { 0, ride.hip }, { 0.2, v(-0.3, y + 0.15, z) }, { 0.42, v(-1.5, y - 0.35, z) }, { 0.62, v(-2.75, y * 0.62, 0.3) }, { 0.8, v(X + 0.45, y * 0.2, 0.2) }, { 0.92, v(X + 0.1, -0.25, 0.2) }, { 1.03, v(X, -0.8, 0.2) }, { 1.2, v(X, -0.12, 0.2) }, { 1.35, v(X, 0, 0.2) } },
		lean = { { 0, ride.lean }, { 0.25, V3(-0.05, 0.7, 0) }, { 0.45, V3(-0.35, 1.5, 0) }, { 0.7, V3(-0.4, 1.57, 0) }, { 0.92, V3(0.05, 1.57, 0) }, { 1.05, V3(0.35, 1.57, 0) }, { 1.35, V3(0, 1.57, 0) } },
		back = { { 0, ride.back }, { 0.4, V3(0.1, 0, 0) }, { 0.9, V3(0.1, 0, 0) }, { 1.05, V3(0.35, 0, 0) }, { 1.35, Vector3.zero } },
		look = { { 0, ride.look }, { 0.25, V3(0.9, -0.3, 0) }, { 0.6, V3(1.57, -0.45, 0) }, { 1.05, V3(1.57, -0.2, 0) }, { 1.35, V3(1.1, 0.1, 0) } },
		rf = { { 0, ride.rf }, { 0.16, v(1.5, h + 0.2, z - 1.1) }, { 0.3, v(0, h + 0.75, z - 1.6) }, { 0.44, v(-2.2, h - 0.2, z - 0.85) }, { 0.64, v(-4, y * 0.62 + 0.3, -0.25) }, { 0.8, v(X - 0.55, y * 0.18, -0.25) }, { 0.92, v(X - 0.15, 0, -0.28), hold = true }, { 1.35, v(X, 0, -0.28) } },
		lf = { { 0, ride.lf }, { 0.3, v(2.6, h - 0.9, z + 0.2) }, { 0.44, v(3, h - 0.9, z + 0.35) }, { 0.64, v(3.9, y * 0.62 + 0.1, 0.65) }, { 0.8, v(-X + 0.45, y * 0.18, 0.68) }, { 0.92, v(-X + 0.1, 0, 0.68), hold = true }, { 1.35, v(-X, 0, 0.68) } },
		lt = { { 0, ride.lt }, { 0.45, V3(1.4, 0.15, 0) }, { 1.35, V3(1.57, 0, 0) } },
		rt = { { 0, ride.rt }, { 0.45, V3(-1.4, 0.15, 0) }, { 1.35, V3(-1.57, 0, 0) } },
		lh = { { 0, ride.lh }, { 0.5, V3(0.9, -0.9, 0.3) }, { 0.8, V3(1.2, -0.3, 0) }, { 1.05, V3(0.6, -1.1, -0.6) }, { 1.35, V3(0.3, -1.6, 0) } },
		rh = { { 0, ride.rh }, { 0.5, V3(0.9, -0.9, 0.3) }, { 0.8, V3(1.2, -0.3, 0) }, { 1.05, V3(0.6, -1.1, -0.6) }, { 1.35, V3(0.3, -1.6, 0) } },
	}
	local s = Stance.play(S, t, ride)
	local o: any = { step = true }
	o.lh = { at = Kit.grip(b, -1), n = V3(-0.45, 0.85, 0.1), w = 1 - ease((t - 0.2) / 0.2) }
	o.rh = { at = Kit.grip(b, 1), n = V3(0.45, 0.85, 0.1), w = 1 - ease((t - 0.12) / 0.2) }
	return s, o
end

return Beast :: Kit.Look
