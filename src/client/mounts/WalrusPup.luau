--!strict
-- Моржонок в фуражке. Характер: старательный юнга, всё делает пузом: катится на нём, плюхается и качается, а потом важно отдаёт честь. Главный миг: крутится юлой на пузе со снежком на носу.
-- Как ходят моржи (Gordon 1981, Beentjes 1990): молодые шагают передними ластами, грудь поднята, зад едет следом. На скользком льду ложатся на грудь, гребут обоими передними назад, а зад с поднятыми задними ластами ходит змейкой.
-- Фазы гребка: ласты легли впереди плеч, прошли под грудью назад и приподняли её, оторвались за плечом, прижались к боку и по дуге вышли вперёд; между гребками едет на пузе.
-- Посадка: игрок запрыгивает на зад, зверь качается на пузе, как качели, игрок взбегает по спине и садится. Сход: моржонок кренится набок, игрок съезжает по боку.
-- Числа в мерках и радианах модели (assets/models/walrus_pup.json), что значит каждое, сказано в Kit.
local Fx = require(script.Parent.Parent.Fx)
local Kit = require(script.Parent.Kit)
local Make = require(script.Parent.Parent.Make)
local Saddle = require(script.Parent.Saddle)
local Stance = require(script.Parent.Parent.Stance)
local V3, CF, A = Vector3.new, CFrame.new, CFrame.Angles
local sin, cos, pi, max, min, abs, clamp = math.sin, math.cos, math.pi, math.max, math.min, math.abs, math.clamp
local wave, hill, keys, ease = Kit.wave, Kit.hill, Kit.keys, Kit.ease
local TAU = pi * 2

local Beast: any = {
	height = 9.7, run = 28, nose = 7.4, zoom = 25, bounce = 12, start = 0.9, wide = 3.2, print = 0, room = 12, spring = 1, soak = 0.6, touch = 0.05, close = 0.8, bye = true, fidget = true, bow = 0.5, stoop = 0.05, off = 9,
	hinge = V3(0, 3, 2.6), seat = V3(0, 5.95, 2.5), hang = V3(2.6, -0.1, -1.2), grip = { V3(0.9, 6.35, 0.3), V3(0.85, 6.15, 0.75) },
	pad = { { -0.5, 6.48, 0, 0.7 }, { 0, 6.51, 0, 0.7 }, { 0.5, 6.48, 0, 0.7 }, { -0.5, 6.13, 0.7, 0.3 }, { 0, 6.15, 0.7, 0.3 }, { 0.5, 6.13, 0.7, 0.3 }, { -0.5, 5.98, 1.4, 0 }, { 0, 5.95, 1.4, 0 }, { 0.5, 5.98, 1.4, 0 }, { -0.5, 6, 2.1, 0 }, { 0, 5.95, 2.1, 0 }, { 0.5, 6, 2.1, 0 }, { -0.5, 5.9, 2.8, 0 }, { 0, 5.92, 2.8, 0 }, { 0.5, 5.9, 2.8, 0 }, { -0.5, 5.7, 3.5, 0 }, { 0, 5.78, 3.5, 0 }, { 0.5, 5.7, 3.5, 0 } },
	legs = { LegFL = { tip = 2.35, heel = 0.35 }, LegFR = { tip = 2.35, heel = 0.35 } },
	gaits = {
		{ name = "walk", gait = { from = 0, rate = function(v) return 0.5 + 0.16 * v end, duty = 0.6, high = { F = 0.6, B = 0 }, curl = { F = 0.3, B = 0 }, off = { LegFL = 0, LegFR = 0.5 }, hit = 0.3 } },
		{ name = "run", gait = { from = 9, rate = function(v) return 0.85 + 0.02 * v end, duty = 0.2, high = { F = 0.8, B = 0 }, curl = { F = 0.4, B = 0 }, off = { LegFL = 0, LegFR = 0.03 }, hit = 0.3 } },
	},
	stride = {
		walk = { F = { roll0 = 0, flat = 0.2, from = 0.55, sl = 0.3, ext = 0.97, swing = { { 0, V3(0.5, -3, 1.2) }, { 0.3, V3(0.45, -2.6, 0.8) }, { 0.65, V3(0.1, -2.5, -0.7) }, { 1, V3(0, -3.1, -1.4) } } } },
		run = { F = { roll0 = 0, flat = 0.2, from = 0.45, sl = 0.3, ext = 0.97, swing = { { 0, V3(0.5, -2.3, 2.1) }, { 0.22, V3(0.7, -1.9, 2.6) }, { 0.5, V3(0.55, -1.46, 1.85) }, { 0.78, V3(0.1, -1.4, -1.1) }, { 1, V3(0, -2.4, -2.2) } } } },
	},
	soft = { Tail = { 4, 0.4, 0.2 }, LegBL2 = { 3.5, 0.45, 0.25 }, LegBR2 = { 3.5, 0.45, 0.25 }, Cap = { 5, 0.35, 0.12 } },
	poses = {},
}
local P = Beast.poses

local function grow(one: any): number -- числа в studs сняты при росте 7,6, рост зависит от уровня питомца
	return one.look.height / 7.6
end
local function high(one: any): number -- таз над шкурой: под ним лежат бёдра, прямая нога R6 лежит поперёк широкой спины
	return if one.doll.d.knees then 0.56 + 0.35 * max(0, one.doll.k - 1) else 0.72
end
function Beast.sit(one: any): Stance.Spec
	local s = Saddle.sit(one)
	s.hip += V3(0, high(one) / one.doll.k, 0)
	if not one.doll.d.knees then
		s.lf += V3(0.5, 0.75, -0.3)
		s.rf += V3(0.5, 0.75, -0.3)
	end
	local yaw = one.body.o.yaw or 0 -- на юле поворачивается вместе со спиной
	s.lean += V3(0, yaw, 0)
	s.look += V3(yaw, 0, 0)
	s.lt, s.rt = V3(0.9 + yaw, s.lt.Y, -1.2), V3(0.9 - yaw, s.rt.Y, -1.2)
	return s
end

---------------------------------------------------------------------------
-- Позы
---------------------------------------------------------------------------
-- Задние ласты: lift вверх от снега, yaw влево-вправо (плюс вправо), fan раскрыты.
local function rear(o: Kit.Pose, lift: number, yaw: number, fan: number)
	o.LegBL1, o.LegBR1 = V3(-0.4 * lift, 0.5 * yaw - 0.1 * fan, 0), V3(-0.4 * lift, 0.5 * yaw + 0.1 * fan, 0)
	o.LegBL2, o.LegBR2 = V3(-0.6 * lift, 0.7 * yaw - 0.3 * fan, 0), V3(-0.6 * lift, 0.7 * yaw + 0.3 * fan, 0)
	o.Tail = V3(-0.3 * lift, 0.4 * yaw, 0)
end
-- Передний ласт держит тело, а не снег: x наружу, y вверх, z назад от своего места; curl ладонь назад.
local function fin(o: Kit.Pose, key: string, at: Vector3, curl: number, on: number?)
	o["f" .. key], o[key], o["c" .. key] = on or 1, at, curl
end
local function breathe(o: Kit.Pose, t: number)
	local air = sin(t * 2)
	o.y, o.swell, o.pitch = 0.02 * air, 0.05 * air, 0
	o.chest = 0.02 * air
	o.look, o.tilt = 0.3 * sin(t * 0.5) + 0.12 * sin(t * 1.3), 0.08 * sin(t * 0.7 - 0.6)
	o.nose, o.jaw = 0.04 * sin(t * 2 - 0.7), 0.04 + 0.04 * max(0, sin(t * 1.1))
	o.Cap = Vector3.zero
	rear(o, 0.06 + 0.05 * sin(t * 1.4), 0.1 * sin(t * 0.8), 0.25 + 0.15 * sin(t * 1.1))
end
-- Круг 13 с: принюхался к снегу, усы ходят; хлопает ластами; почесал бок; чихнул, фуражка съехала, поправил.
local CYCLE = 13
function P.idle(o: Kit.Pose, _: number, i: Kit.Info)
	breathe(o, i.t)
	local t = (i.t + 12) % CYCLE
	local sniff, clap = hill(t, 0.6, 1.2, 2.6, 3.2), hill(t, 4, 4.3, 5.4, 5.8)
	local draw, puff = hill(t, 8.2, 8.9, 8.95, 9.05), hill(t, 8.95, 9.03, 9.1, 9.5)
	local fix = hill(t, 9.7, 10.05, 10.6, 11)
	o.look *= 1 - max(sniff, clap, draw, puff, fix)
	o.chest -= 0.16 * sniff - 0.1 * clap - 0.08 * draw + 0.14 * puff
	o.neck = -0.45 * sniff + 0.15 * clap + 0.2 * draw - 0.3 * puff
	o.nose += -0.3 * sniff + 0.1 * clap + 0.3 * draw - 0.35 * puff
	o.look += 0.5 * sniff * sin((t - 0.6) * 2.6)
	o.jaw += 0.3 * clap + 0.2 * draw + 0.5 * puff
	o.Cap += V3(-0.16 * puff - 0.1 * hill(t, 9, 9.15, 9.9, 10.15), 0, 0.12 * hill(t, 9, 9.15, 9.9, 10.15))
	if clap > 0.02 then -- сел повыше и хлопает
		local beat = 0.5 + 0.5 * cos((t - 4.3) * 15)
		o.pitch += 0.1 * clap
		fin(o, "FL", V3(-1.9 - 1.05 * beat, 2.3, -1.9) * clap, 1.2 * clap)
		fin(o, "FR", V3(-1.9 - 1.05 * beat, 2.3, -1.9) * clap, 1.2 * clap)
	elseif fix > 0.02 then
		fin(o, "FL", V3(-0.35, 4.9, -1.5) * fix + V3(0.9, 0, 0) * sin(pi * fix), -1.5 * fix)
		o.roll, o.tilt = -0.08 * fix, o.tilt + 0.2 * fix
	end
	rear(o, 0.06 + 0.5 * clap + 0.3 * puff, 0.1 * sin(t * 0.8) + 0.25 * clap * sin(t * 15), 0.25 + 0.5 * clap)
end

-- Шаг: грудь переносит с ласта на ласт, зад едет следом и виляет.
function P.walk(o: Kit.Pose, p: number, i: Kit.Info)
	o.y = 0
	o.chest = 0.02 + 0.05 * wave(p, 0.3, 2)
	o.x, o.roll = -0.16 * wave(p, 0.3), 0.09 * wave(p, 0.3)
	o.bend, o.yaw = 0.14 * wave(p, 0.02), 0
	o.neck, o.nose = 0.03 + 0.06 * wave(p, 0.42, 2), -0.05 * wave(p, 0.5, 2)
	o.look, o.tilt, o.jaw = -0.1 * wave(p, 0.02), -0.07 * wave(p, 0.36), 0.08
	o.FL, o.FR = V3(0.1, 0, 0.3), V3(0.1, 0, 0.3)
	o.Cap = V3(0, 0, 0)
	rear(o, 0.12, 0.5 * wave(p, 0.2), 0.3)
	local _ = i
end
-- Бег: лежит на груди и катится; гребок приподнимает грудь, потом она шлёпает о снег; зад и задние ласты ходят змейкой.
function P.run(o: Kit.Pose, p: number, i: Kit.Info)
	local pull, slap = hill(p, 0.02, 0.14, 0.2, 0.42), hill(p, 0.4, 0.5, 0.52, 0.75)
	o.y = 0.06 * pull
	o.pitch = -0.05 + 0.05 * pull
	o.chest = -0.1 + 0.16 * pull - 0.05 * slap
	o.arch = -0.03 * pull + 0.05 * slap
	o.bend = 0.13 * wave(p, 0.3)
	o.x, o.roll = 0.06 * wave(p, 0.3), 0.04 * wave(p, 0.4)
	o.neck, o.nose = 0.1 - 0.08 * pull + 0.05 * slap, 0.03 - 0.06 * slap
	o.look, o.tilt, o.jaw = -0.05 * wave(p, 0.3), -0.06 * wave(p, 0.45), 0.14 + 0.12 * slap
	o.FL, o.FR = V3(0.35, 0, 0.35), V3(0.35, 0, 0.35)
	o.Cap = V3(-0.06 - 0.06 * pull, 0, 0)
	rear(o, 0.55, 0.75 * wave(p, 0.55), 0.35)
	local _ = i
end
-- Прыжок: выгнулся рыбкой, ласты как крылья, плюхается на пузо.
function P.air(o: Kit.Pose, _: number, i: Kit.Info)
	local u = i.own.leap or 0.5
	local open = keys({ { 0, 0 }, { 0.25, 0.9 }, { 0.6, 1 }, { 1, 1 } }, u)
	o.dug = if i.own.dug then 1 else nil
	o.pitch = keys({ { 0, 0.02 }, { 0.35, 0.16 }, { 0.75, -0.06 }, { 1, -0.02 } }, u)
	o.chest = keys({ { 0, 0.04 }, { 0.5, 0.12 }, { 1, 0.14 } }, u)
	o.arch = -0.06 - 0.16 * hill(u, 0.1, 0.5, 0.7, 1)
	o.neck, o.nose, o.jaw = 0.12, 0.06, 0.3
	local flap = 0.5 * sin(u * 16) * hill(u, 0.15, 0.3, 0.7, 0.9)
	for _, key in { "FL", "FR" } do
		fin(o, key, V3(1.5 * open, 3 * open + flap, 1.1 * open), 0.5 * open, keys({ { 0.06, 6 }, { 0.2, 1 } }, u))
	end
	o.Cap = V3(0.2 * hill(u, 0.5, 0.7, 0.9, 1.1), 0, 0)
	rear(o, keys({ { 0, 0 }, { 0.3, 0.9 }, { 1, 0.9 } }, u), 0.35 * sin(u * 14), 0.9)
end
function P.land(o: Kit.Pose, _: number, i: Kit.Info)
	breathe(o, i.t)
	o.pitch, o.chest = -0.05, -0.12
	o.neck, o.nose, o.jaw = 0.1, 0.02, 0.3
	rear(o, 0.7, 0, 0.8)
end

---------------------------------------------------------------------------
-- Трюк: юла со снежком на носу
---------------------------------------------------------------------------
-- Черпнул носом снежок, оттолкнулся ластами, крутится на пузе; встал, подбросил снежок, хлопает, поймал на нос, отдал честь, чихнул.
local LONG = 4.7
local SCOOP, TOSS, CATCH, SNEEZE = 0.34, 2.9, 3.62, 4.3
local STROKE = { 0.72, 1.08 } -- гребки
local function whirl(t: number): number
	return keys({ { 0.7, 0 }, { 0.92, 0.55 }, { 1.08, 0.95 }, { 1.3, 2.1 }, { 1.6, 4.9 }, { 2.05, 9.4 }, { 2.35, 11.6 }, { 2.62, 2 * TAU } }, t)
end
local BALL = 0.95 -- радиус снежка
function P.trick(o: Kit.Pose, _: number, i: Kit.Info)
	local t = (i.own.trick or 0) * LONG
	local way = -(i.own.view or 1)
	breathe(o, i.t)
	local calm = 1 - hill(t, 0, 0.1, LONG - 0.3, LONG)
	o.look, o.tilt = o.look * calm, o.tilt * calm
	local dig = hill(t, 0.05, SCOOP - 0.08, SCOOP + 0.04, 0.6)
	local hold = hill(t, SCOOP, 0.62, SNEEZE - 0.12, SNEEZE - 0.02) -- нос вверх, на нём снежок
	local spin = hill(t, 0.95, 1.35, 2.3, 2.7)
	local dip, flick = hill(t, TOSS - 0.24, TOSS - 0.09, TOSS - 0.07, TOSS + 0.02), hill(t, TOSS - 0.05, TOSS + 0.05, TOSS + 0.12, TOSS + 0.4)
	local sink = hill(t, CATCH - 0.02, CATCH + 0.09, CATCH + 0.12, CATCH + 0.35)
	local clap, salute = hill(t, TOSS + 0.08, TOSS + 0.2, CATCH - 0.2, CATCH - 0.05), hill(t, CATCH + 0.12, CATCH + 0.3, SNEEZE - 0.14, SNEEZE - 0.02)
	local draw, puff = hill(t, SNEEZE - 0.2, SNEEZE - 0.03, SNEEZE - 0.02, SNEEZE + 0.05), hill(t, SNEEZE - 0.01, SNEEZE + 0.06, SNEEZE + 0.1, LONG - 0.02)
	o.pitch = -0.04 * dig + 0.03 * spin
	o.chest += -0.2 * dig + 0.1 * spin + 0.16 * clap + 0.1 * salute - 0.1 * dip + 0.12 * flick - 0.1 * sink + 0.1 * draw - 0.16 * puff
	o.arch = 0.04 * dig - 0.07 * spin
	o.neck = -0.85 * dig + 0.02 * hold * (1 - dig) + 0.1 * flick - 0.16 * sink + 0.14 * draw - 0.3 * puff
	o.nose += -0.4 * dig + 0.5 * hold * (1 - dig) - 0.3 * dip + 0.16 * flick - 0.1 * sink + 0.12 * draw - 0.4 * puff
	o.jaw = 0.05 + 0.3 * clap + 0.15 * spin + 0.3 * draw + 0.45 * puff
	o.tilt += -0.1 * way * spin + 0.16 * way * salute
	o.yaw = Kit.near(whirl(t) * way)
	o.roll = 0.06 * way * spin * sin(t * 7)
	-- Держит снежок: голова ловит равновесие мелко и с опозданием.
	local poise = hold * (1 - dig) * (1 - clap)
	o.look += 0.07 * poise * sin(t * 9.5)
	o.tilt += 0.06 * poise * sin(t * 9.5 - 0.9)
	o.Cap = V3(-0.2 * hold * (1 - dig) - 0.1 * flick + 0.14 * sink - 0.28 * puff, 0, 0.1 * way * spin)
	rear(o, 0.1 + 0.55 * spin + 0.3 * clap + 0.5 * puff, 0.35 * way * spin + 0.3 * clap * sin(t * 15), 0.3 + 0.6 * max(spin, clap))
	-- Ласты: гребут в разные стороны, на юле раскрыты крыльями, хлопают, дальний от камеры держит, ближний отдаёт честь.
	local row = 0
	for _, from in STROKE do
		row += keys({ { from - 0.2, 0 }, { from, -1 }, { from + 0.2, 1 }, { from + 0.32, 0 } }, t)
	end
	local oar, wing = hill(t, 0.5, 0.66, 1.3, 1.5), hill(t, 1.25, 1.55, 2.35, 2.7)
	local beat = 0.5 + 0.5 * cos((t - TOSS - 0.16) * TAU / 0.18)
	for n, key in { "FL", "FR" } do
		local side = n * 2 - 3
		local at = V3(0.5, 0.12 + 0.4 * max(0, -row * side * way), -1.5 * row * side * way) * oar
		at = at:Lerp(V3(1.5, 2.9 + 0.35 * sin(t * 12 + side), 0.3), wing):Lerp(V3(-1.9 - 1.05 * beat, 3, -2.1), clap)
		local curl = 0.3 * wing + 1.2 * clap
		if side == way then
			at = at:Lerp(V3(-0.35, 4.9, -1.5), salute) + V3(1, 0, 0) * sin(pi * salute)
			curl = curl * (1 - salute) - 1.5 * salute
		end
		local on = max(oar, wing, clap, if side == way then salute else 0)
		if on > 0.02 then
			fin(o, key, at, curl, on)
		end
	end
end
Beast.trick = { long = LONG, sound = (CATCH + 0.05) / LONG, event = "big" }
local SPRAY: Make.Burst = { color = Color3.new(1, 1, 1), color2 = Color3.fromHex("C6DBF1"), size = 0.75, life = 0.6, speed = 17, spread = 26, gravity = 46 }
local PUFF: Make.Burst = { color = Color3.new(1, 1, 1), color2 = Color3.fromHex("C6DBF1"), size = 0.7, life = 0.6, speed = 13, spread = 60, gravity = 30, drag = 1.5 }
local function nose(one: any): Vector3 -- середина снежка на носу, от земли под зверем
	local b = one.body
	return Kit.bone(b, "Head") * ((V3(0, 6.95, -7.55) + V3(0, 0.72, -0.69) * BALL * 0.9) * b.s - b.homes.Head)
end
function Beast.stunt(one: any, u: number, s: Stance.Spec, hands: any, _: number, tools: any)
	local t, b = u * LONG, one.body
	local own, base: CFrame, G = b.own, one.at, grow(one)
	local way = -(own.view or 1)
	if u < 0.03 then
		own.lit, own.from = 0, nil
	end
	-- Снежок: вырос в снегу у носа, лежит на носу, летит вверх и обратно, разлетается от чиха.
	local p = nose(one)
	local r = BALL * b.s * 2
	local w = ease((t - SCOOP + 0.12) / 0.3)
	if t > SCOOP - 0.1 and t < SNEEZE then
		if t > TOSS and t < CATCH then
			own.from = own.from or p
			local v = (t - TOSS) / (CATCH - TOSS)
			p = (own.from :: Vector3):Lerp(p, ease(v)) + V3(0, 4 * 3.1 * G * v * (1 - v), 0)
		end
		tools.lump(one, "ball", V3(1, 1, 1) * r * w, base * CF(p) * A(t * 2.2 * (if t > TOSS and t < CATCH then 3 else 0), t * 3, 0))
	else
		tools.bare(one, "ball")
	end
	-- 1 черпнул, 2 и 3 гребки, 4…15 снег из-под пуза, 16 подбросил, 17…20 хлопки, 21 поймал, 22 чихнул.
	local n = if t < SCOOP - 0.04 then 0 elseif t < STROKE[1] + 0.04 then 1 elseif t < STROKE[2] + 0.04 then 2 elseif t < 1.35 then 3 elseif t < 2.6 then 4 + math.floor((t - 1.35) / 0.105) elseif t < TOSS then 15 elseif t < CATCH then 16 + clamp(math.floor((t - TOSS - 0.07) / 0.18) + 1, 0, 4) elseif t < SNEEZE then 21 else 22
	if n > own.lit then
		own.lit = n
		local yaw = b.o.yaw or 0
		if n == 1 then
			Fx.burst(base * CF(0, 0.3, -7.2 * b.s) * A(-0.9, 0, 0), 8, SPRAY)
			tools.hear(base.Position, "snow_shake", 1.3, 0.7)
		elseif n < 4 then
			for side = -1, 1, 2 do
				Fx.burst(base * A(0, yaw, 0) * CF(side * 4 * b.s, 0.25, -2) * A(-0.7, if side == way then pi else 0, 0), 6, SPRAY)
			end
			tools.hear(base.Position, "snow_shake", 1 + 0.1 * n, 0.8)
		elseif n < 15 then
			for m = 0, 2 do
				Fx.burst(base * A(0, yaw + m * TAU / 3, 0) * CF(0, 0.25, -3 * b.s) * A(0, way * 1.1, 0) * A(-1.15, 0, 0), 3, SPRAY)
			end
			if n % 3 == 0 then
				tools.hear(base.Position, "snow_shake", 1.35, 0.4)
			end
		elseif n == 16 then
			tools.hear(base.Position, "jump", 1.3, 0.5)
		elseif n > 16 and n < 21 then
			tools.hear(base.Position, "step", 1.5, 0.6)
		elseif n == 21 then
			Fx.burst(base * CF(nose(one)), 5, PUFF)
			tools.hear(base.Position, "land", 1.5, 0.5)
			Kit.hit(b, 2 * b.s)
		elseif n == 22 then
			Fx.burst(base * CF(nose(one)) * A(-0.3, 0, 0), 16, PUFF)
			Fx.burst(base * CF(nose(one)) * A(-1.3, 0, 0), 12, SPRAY)
			tools.hear(base.Position, "snow_shake", 0.8, 1)
			Kit.hit(b, -2 * b.s)
		end
	end
	-- Седок: глянул через плечо зверя вниз; прижался на гребках; на юле откинулся, руки в стороны; ждёт снежок, задрав голову, и хлопает; отдал честь; от чиха подпрыгнул.
	local peek, brace = hill(t, 0.06, 0.24, 0.4, 0.6), hill(t, 0.6, 0.74, 1.15, 1.4)
	local wide, skid = hill(t, 1.3, 1.6, 2.25, 2.5), keys({ { 2.3, 0 }, { 2.56, 1 }, { 2.8, -0.45 }, { 3.02, 0 } }, t)
	local watch, clap = hill(t, TOSS - 0.05, TOSS + 0.15, CATCH - 0.05, CATCH + 0.2), hill(t, TOSS + 0.1, TOSS + 0.24, CATCH - 0.16, CATCH - 0.02)
	local salute, hop = hill(t, CATCH + 0.14, CATCH + 0.34, SNEEZE - 0.1, SNEEZE + 0.02), hill(t, SNEEZE, SNEEZE + 0.09, SNEEZE + 0.1, SNEEZE + 0.28)
	s.back += V3(0.25 * peek + 0.28 * brace - 0.2 * wide - 0.12 * watch + 0.25 * hop, 0.4 * skid * way, 0.15 * way * peek - 0.2 * skid * way)
	s.look += V3(0.3 * way * skid, -0.45 * peek + 0.2 * wide + 0.6 * watch - 0.1 * hop, 0.1 * sin(t * 9.5 - 1.6) * hill(t, 0.7, 0.9, 1.1, 1.3))
	local kick = V3(0.45, 0.4, 0) * wide + V3(0.3, 0.35, 0) * hop
	s.lf += kick
	s.rf += kick
	local flap, smack = sin(t * 12), 0.5 + 0.5 * cos((t - TOSS - 0.2) * TAU / 0.18)
	local free = max(wide, clap)
	hands.lh, hands.rh = { free = free }, { free = max(free, salute) }
	s.lh = s.lh:Lerp(V3(1.45, 0.5 + 0.2 * flap, 0.5), wide):Lerp(V3(-0.05 + 0.45 * smack, 0.35, -1.15), clap)
	s.rh = s.rh:Lerp(V3(1.45, 0.5 - 0.2 * flap, 0.5), wide):Lerp(V3(-0.05 + 0.45 * smack, 0.35, -1.15), clap):Lerp(V3(0.1, 1.15, -0.75), salute)
	s.hip -= V3(0, high(one) / one.doll.k, 0) -- опору ищет с той же высоты, что и Saddle.sit
	Saddle.rest(one, s, high(one) + 0.35 * hop)
end

---------------------------------------------------------------------------
-- Посадка: качели
---------------------------------------------------------------------------
local X0, Z0 = 1.3, 7.8 -- где стоит игрок: позади задних ластов, чуть сбоку, studs
local STEP1, STEP2, STEP3, SAT = 0.42, 0.68, 0.92, 1.26 -- правая на заду, левая, правая, сел
function Beast.berth(one: any): CFrame
	local side = one.side
	return (CF(side * X0 * grow(one), 0, Z0 * grow(one)) * A(0, side * 0.12, 0)):Inverse()
end
function P.board(o: Kit.Pose, _: number, i: Kit.Info)
	local t, side = i.own.board or 0, i.own.side or -1
	breathe(o, i.t)
	-- Лёг грудью и ждёт, косится назад; на зад запрыгнули: перёд взлетает, ласты машут; игрок бежит к голове: перёд падает, грудь шлёпает о снег, зад подлетает.
	local down = ease((t + 0.4) / 0.35) * (1 - ease((t - 1.5) / 0.4))
	local up, dive = hill(t, STEP1 - 0.02, STEP1 + 0.2, STEP1 + 0.24, STEP3 + 0.06), hill(t, STEP3 - 0.04, STEP3 + 0.14, SAT - 0.06, SAT + 0.3)
	local sag = hill(t, SAT - 0.03, SAT + 0.08, SAT + 0.12, SAT + 0.4)
	o.pitch = -0.03 * down + 0.13 * up - 0.06 * dive
	o.chest += -0.12 * down + 0.32 * up - 0.06 * dive
	o.arch = -0.04 * up + 0.05 * sag
	o.y = -0.08 * sag
	o.neck = 0.05 * down + 0.18 * up - 0.1 * sag
	o.nose += 0.2 * up - 0.1 * dive
	o.look = side * keys({ { -0.3, 0 }, { -0.05, -1.1 }, { 0.3, -1.1 }, { 0.5, -0.2 }, { 1.6, 0 } }, t)
	o.tilt = -side * 0.2 * hill(t, -0.3, -0.05, 0.3, 0.5)
	o.jaw += 0.5 * up + 0.25 * sag
	o.Cap = V3(-0.2 * up + 0.12 * dive, 0, 0)
	if up > 0.01 then
		local flap = sin(t * 30)
		fin(o, "FL", V3(1 * up, 1.3 * up + 0.5 * up * flap, -0.3 * up), 0.2 * up)
		fin(o, "FR", V3(1 * up, 1.3 * up - 0.5 * up * flap, -0.3 * up), 0.2 * up)
	end
	rear(o, 0.05 + 0.9 * dive, 0.2 * sin(t * 9) * (1 - up), 0.3 + 0.6 * max(up, dive))
end
Beast.board = { view = 1.2, long = 1.7, root = 0.5, free = 1.42, sat = SAT, weight = 4, pose = function(one: any, t: number): (string?, number)
	one.body.own.board, one.body.own.side = t, one.side
	return if t < 1.62 then "board" else nil, if t < 1.62 then 0.4 else 0.3
end }
local KICK: Make.Burst = { color = Color3.new(1, 1, 1), color2 = Color3.fromHex("C6DBF1"), size = 0.6, life = 0.55, speed = 14, spread = 34, gravity = 58 }
-- Издалека выныривает из сугроба и едет на пузе, тормозит боком; стоял рядом, подходит сам.
local DIG, FLOP = 0.4, 0.36
function Beast.arrive(one: any, base: CFrame, dt: number, tools: any): (CFrame, string?, number)
	local b, t = one.body, one.t
	local left = one.gap - t
	local want: string?, swift = nil, 0.18
	b.own.side = one.side
	local w = one.way
	if w and abs(w.turn) > 3.6 then -- игрок сзади, у ластов: нос его не заденет, поэтому короткой стороной, а не кругом
		w.turn -= TAU * (if w.turn > 0 then 1 else -1)
		w.out, w.late = 0, 0
	end
	if not one.hits.dig then -- тяжёлый: поворачивается не быстрее 3,8 рад/с
		local _, yaw = base:ToEulerAnglesYXZ()
		local off = (yaw - (one.face or yaw) + pi) % TAU - pi
		one.face = (one.face or yaw) + clamp(off, -3.8 * dt, 3.8 * dt)
		base = CF(base.Position) * A(0, one.face, 0)
	end
	if one.hits.dig then
		local p = one.start.Position
		local w = if t < DIG then ease(t / DIG) else 1 - ease((t - DIG) / 0.3)
		tools.mound(one, p, w, if t < DIG then w * sin(t * 46) else 0, 1)
		if t > DIG and not one.hits.out then
			one.hits.out = true
			tools.blast(p)
		end
		local j = (t - DIG) / 0.5
		if j < 1 then
			b.own.leap = clamp(0.1 + 0.9 * j, 0, 1)
			base *= CF(0, -7 * grow(one) * (1 - ease((j + 0.08) / 0.42)) + 2.2 * max(0, sin(pi * clamp((j - 0.1) / 0.9, 0, 1))), 0)
			want, swift = "air", 0.05
			b.own.dug = j < 0.35
		elseif not one.hits.down then
			one.hits.down = true
			Kit.hit(b, 4.5 * b.s)
			tools.puff(base.Position, 1.3)
			tools.hear(base.Position, "land", 0.9, 0.8)
		end
	end
	if left < FLOP and want == nil then
		b.own.board = -left
		want, swift = "board", 0.3
		if left < 0.12 and not one.hits.flop then -- шлёпнулся грудью
			one.hits.flop = true
			Kit.hit(b, 3 * b.s)
			tools.puff((base * CF(0, 0.2, -1.6)).Position, 0.9)
			tools.hear(base.Position, "land", 1.25, 0.5)
		end
	end
	return base, want, swift
end
function Beast.call(one: any, t: number, left: number, at: Vector3): (Stance.Spec, any)
	local s, how = Saddle.call(one, t, left + 0.35, at)
	how.reach = 0
	return s, how
end
-- Точка на шкуре там, где она сейчас, для левого бока: мерки модели.
local function hide(one: any, p: Vector3): Vector3
	local b = one.body
	local q = V3(-one.side * p.X, p.Y, p.Z) * b.s
	local w = clamp((0.9 - p.Z) / 1.4, 0, 1)
	local r = (Kit.bone(b, "Body") * (q - b.homes.Body)):Lerp(Kit.bone(b, "Chest") * (q - b.homes.Chest), w)
	return V3(-one.side * r.X, r.Y, r.Z)
end
local SPINE = { { -1, 6.8 }, { 0, 6.5 }, { 1, 6.08 }, { 2, 6 }, { 3, 5.95 }, { 4, 5.72 }, { 5, 5.05 }, { 6, 4.38 }, { 7, 3.75 } } -- верх спины, снято с сетки
local function back(one: any, x: number, z: number): Vector3
	return hide(one, V3(x, keys(SPINE, z) - 0.1 * x * x, z))
end
function Beast.climb(one: any, t: number, tools: any): (Stance.Spec, any)
	local b, k = one.body, one.doll.k
	local ride = Beast.sit(one)
	local function v(p: Vector3): Vector3
		return p / k
	end
	local function l(p: Vector3): Vector3
		return V3(-p.X, p.Y, p.Z) / k
	end
	local yaw = -0.12
	local G = V3(-X0, 0, Z0) * grow(one)
	local stiff = not one.doll.d.knees -- у R6 колена нет: приседает чуть-чуть
	local dip = if stiff then 0.12 else 0.5
	local right, left, next = back(one, -0.15, 5.6), back(one, -0.55, 4.1), back(one, 0.6, 2.7)
	local S: any = {
		hip = { { 0, v(G) }, { 0.13, v(G + V3(0, -dip * k, -0.1)) }, { 0.29, v(G:Lerp(right, 0.5) + V3(0, 1, 0)) }, { STEP1, v(right + V3(-0.1, -0.35 * k, 0.55)) }, { STEP1 + 0.1, v(right + V3(-0.1, -0.3 * k, -0.1)) }, { STEP2, v(left + V3(0.15, -0.15 * k, 0.3)) }, { STEP3, v(next + V3(-0.3, 0, 0.2)) }, { 1.08, v(ride.hip * k + V3(0, 0.95, 0.15)) }, { SAT, ride.hip } },
		lean = { { 0, V3(0, yaw, 0) }, { 0.13, V3(0.3, yaw, 0) }, { 0.3, V3(0.15, yaw, 0) }, { STEP1, V3(0.35, yaw, 0) }, { STEP3, V3(0.2, 0, 0) }, { 1.08, V3(0, 0, 0) }, { SAT, ride.lean } },
		back = { { 0, Vector3.zero }, { 0.13, V3(0.35, 0, 0) }, { STEP1, V3(0.3, 0, 0.1) }, { STEP2, V3(0.22, 0.1, -0.12) }, { STEP3, V3(0.15, -0.1, 0.12) }, { SAT, ride.back } },
		look = { { 0, V3(yaw, -0.25, 0) }, { STEP1, V3(0, -0.3, 0) }, { STEP3, V3(0, -0.1, 0) }, { SAT, ride.look } },
		rf = { { 0, v(G + V3(0.45, 0, -0.05)) }, { 0.15, v(G + V3(0.45, 0, -0.05)) }, { 0.27, v(G:Lerp(right, 0.4) + V3(0.2, 2.1, 0)) }, { STEP1, v(right) }, { STEP2, v(right) }, { STEP2 + 0.11, v(right:Lerp(next, 0.5) + V3(0.1, 1, 0)) }, { STEP3, v(next) }, { STEP3 + 0.06, v(next) }, { 1.1, v(ride.rf * k + V3(0.3, 0.9, 0.5)) }, { SAT, ride.rf } },
		lf = { { 0, l(G + V3(-0.45, 0, 0.05)) }, { 0.2, l(G + V3(-0.45, 0, 0.05)) }, { 0.34, l(G:Lerp(right, 0.5) + V3(-0.4, 1.7, 0)) }, { STEP2 - 0.12, l(left + V3(-0.1, 1, 1)) }, { STEP2, l(left) }, { STEP3, l(left) }, { 1.08, v(ride.lf * k + V3(0.4, 1, 1.3)) }, { SAT, ride.lf } },
		lt = { { 0, V3(yaw + 0.15, 0, 0) }, { STEP3, V3(0.15, 0.15, 0) }, { SAT, ride.lt } },
		rt = { { 0, V3(0.15 - yaw, 0, 0) }, { STEP3, V3(0.15, 0.15, 0) }, { SAT, ride.rt } },
		lh = { { 0, V3(0.3, -1.6, 0) }, { 0.13, V3(0.5, -1.3, 0.8) }, { 0.3, V3(0.9, 0.5, -0.6) }, { STEP1, V3(1.2, 0.1, -0.3) }, { STEP2, V3(1.2, 0.35, 0.3) }, { STEP3, V3(1.2, 0.2, -0.3) }, { 1.1, V3(0.8, 0.5, -0.7) }, { SAT, ride.lh } },
		rh = { { 0, V3(0.3, -1.6, 0) }, { 0.13, V3(0.5, -1.3, 0.8) }, { 0.3, V3(0.9, 0.7, -0.6) }, { STEP1, V3(1.2, 0.3, 0.2) }, { STEP2, V3(1.2, 0.1, -0.4) }, { STEP3, V3(1.2, 0.35, 0.2) }, { 1.1, V3(0.8, 0.5, -0.7) }, { SAT, ride.rh } },
	}
	local s = if t < SAT then Stance.play(S, t, ride) else ride
	if t >= SAT then
		local sag = hill(t, SAT - 0.02, SAT + 0.1, SAT + 0.14, SAT + 0.42)
		s.back += V3(0.36 * sag, 0, 0)
		s.look += V3(0, -0.15 * sag, 0)
	end
	for n, at in { STEP1, STEP2, STEP3 } do
		if t > at and not one.hits["s" .. n] then
			one.hits["s" .. n] = true
			Kit.hit(b, (if n == 1 then 3 else 1.4) * b.s)
			tools.hear(one.goal.Position, "step", 1.3 + 0.1 * n, 0.45)
			if n == 1 then
				tools.puff((one.goal * CF(0, 0.2, 4)).Position, 0.8)
			end
		end
	end
	if t > STEP3 + 0.12 and not one.hits.slap then -- перёд упал на грудь
		one.hits.slap = true
		tools.puff((one.goal * CF(0, 0.2, -2)).Position, 1)
		tools.hear(one.goal.Position, "land", 1.15, 0.6)
	end
	local o: any = { step = true }
	local grab = ease((t - SAT + 0.1) / 0.2)
	if grab > 0 then
		o.lh, o.rh = { at = Kit.grip(b, -1), n = V3(-0.45, 0.85, 0.1), w = grab }, { at = Kit.grip(b, 1), n = V3(0.45, 0.85, 0.1), w = grab }
	end
	return s, o
end

---------------------------------------------------------------------------
-- Сход: кренится, игрок съезжает по боку
---------------------------------------------------------------------------
local QUICK = 1.28 / 1.13 -- запись на 1,28 с, управление отдаётся раньше 1,2
function P.ramp(o: Kit.Pose, _: number, i: Kit.Info)
	local t, side = (i.own.ramp or 0) * QUICK, i.own.side or -1
	breathe(o, i.t)
	local tip = hill(t, 0.1, 0.44, 0.5, 0.92)
	o.roll = -side * 0.5 * tip
	o.x = -side * 0.35 * tip
	o.twist = side * 0.12 * tip
	o.tilt = side * 0.35 * tip
	o.look = side * keys({ { 0, 0 }, { 0.4, -0.5 }, { 0.8, -1 }, { 1.28, -1 } }, t)
	o.chest += -0.06 * tip
	o.jaw += 0.3 * tip
	local key = if side < 0 then "FR" else "FL" -- дальний ласт отрывается и машет
	fin(o, key, V3(0.9 * tip, (1.4 + 0.4 * sin(t * 18)) * tip, 0), 0.2 * tip, if t < 0.86 then 1 else 0)
	fin(o, if side < 0 then "FL" else "FR", V3(0, 0, 0), 0, if t < 0.3 then 1 else 0) -- поднятый в жесте ласт опускается сам, а не одним кадром
	rear(o, 0.3 * tip, side * 0.3 * tip, 0.3 + 0.5 * tip)
end
Beast.leave = { long = 1.13, off = 0.4, feet = 0.74, pose = function(one: any, t: number): (string?, number)
	one.body.own.ramp, one.body.own.side = t, one.side
	return "ramp", 0.28
end }
local AWAY, SIDE = 4.5, 0.6
local function wide(one: any): number -- у малыша бок уже, а ноги игрока те же
	return max(1.15, grow(one))
end
function Beast.spot(one: any): CFrame
	return CF(one.side * min(AWAY * wide(one), (one.free or 99) - 1), 0, SIDE * wide(one)) * A(0, one.side * 1.2, 0)
end
function Beast.slide(one: any, t: number): (Stance.Spec, any)
	t *= QUICK
	local b, k = one.body, one.doll.k
	local ride = Beast.sit(one)
	local function v(p: Vector3): Vector3
		return p / k
	end
	local function l(p: Vector3): Vector3
		return V3(-p.X, p.Y, p.Z) / k
	end
	local yaw, R = -1.2, wide(one) -- лицом к зверю
	local X, SIDE = -min(AWAY * R, (one.free or 99) - 1), SIDE * R
	local y, z = ride.hip.Y * k, ride.hip.Z * k
	local over = 1.2 * max(0, one.doll.d.stand - 3) -- длинной ноге надо больше места над боком
	local f = A(0, yaw, 0)
	local r0, l0 = V3(X, 0, SIDE) + f * V3(0.45, 0, 0), V3(X, 0, SIDE) + f * V3(-0.45, 0, 0)
	local S: any = {
		hip = { { 0, ride.hip }, { 0.14, v(V3(-0.1, y + over + 0.45, z)) }, { 0.3, v(V3(-0.9 * R, y + over + 0.75, z + 0.1)) }, { 0.46, v(V3(-2.1 * R, y + over + 0.2, SIDE)) }, { 0.62, v(V3(-3.5 * R, y + over - 1.5, SIDE)) }, { 0.76, v(V3(X + 0.15, 0.1, SIDE)) }, { 0.9, v(V3(X, -0.62, SIDE)) }, { 1, v(V3(X, -0.6, SIDE)) }, { 1.28, v(V3(X, 0, SIDE)) } },
		lean = { { 0, ride.lean }, { 0.16, V3(0.3, -0.1, 0) }, { 0.34, V3(0.4, -0.5, 0) }, { 0.55, V3(0.12, yaw, 0) }, { 0.9, V3(0.25, yaw, 0) }, { 1.28, V3(0, yaw, 0) } },
		back = { { 0, ride.back }, { 0.3, V3(0.3, 0, 0) }, { 0.6, V3(0.05, 0, 0) }, { 0.94, V3(0.35, 0, 0) }, { 1.28, Vector3.zero } },
		look = { { 0, ride.look }, { 0.2, V3(-0.1, -0.3, 0) }, { 0.55, V3(yaw, -0.3, 0) }, { 1.28, V3(yaw, 0.05, 0) } },
		rf = { { 0, ride.rf }, { 0.1, v(V3(2, y + over + 0.9, z + 0.6)) }, { 0.2, v(V3(1.3, y + over + 1.9, z + 1.9)) }, { 0.32, v(V3(-0.6 * R, y + over + 1.6, z + 2.3)) }, { 0.46, v(V3(-2.6 * R, y + over + 0.4, z + 1.2)) }, { 0.62, v(V3(-3.6 * R, y + over - 1.6, SIDE + 0.5)) }, { 0.76, v(r0 + V3(0, 0.25, 0)) }, { 0.82, v(r0), hold = true }, { 1.28, v(r0) } },
		lf = { { 0, ride.lf }, { 0.2, l(V3(-2.4 * R, y + over + 0.3, z - 0.4)) }, { 0.4, l(V3(-3 * R, y + over - 0.3, z - 0.5)) }, { 0.62, l(V3(-3.9 * R, y + over - 2, SIDE - 0.4)) }, { 0.74, l(l0 + V3(0, 0.2, 0)) }, { 0.8, l(l0), hold = true }, { 1.28, l(l0) } },
		lt = { { 0, ride.lt }, { 0.5, V3(yaw + 0.1, 0.2, 0) }, { 1.28, V3(yaw + 0.1, 0, 0) } },
		rt = { { 0, ride.rt }, { 0.5, V3(-yaw + 0.1, 0.2, 0) }, { 1.28, V3(-yaw + 0.1, 0, 0) } },
		lh = { { 0, ride.lh }, { 0.5, V3(0.7, 0.5, -0.8) }, { 0.8, V3(0.9, 0.2, -0.5) }, { 1, V3(0.6, -1, -0.5) }, { 1.28, V3(0.3, -1.7, 0) } },
		rh = { { 0, ride.rh }, { 0.5, V3(0.7, 0.5, -0.8) }, { 0.8, V3(0.9, 0.2, -0.5) }, { 1, V3(0.6, -1, -0.5) }, { 1.28, V3(0.3, -1.7, 0) } },
	}
	local s = Stance.play(S, t, ride)
	local o: any = { step = true }
	o.lh = { at = Kit.grip(b, -1), n = V3(-0.45, 0.85, 0.1), w = 1 - ease((t - 0.42) / 0.16) }
	o.rh = { at = Kit.grip(b, 1), n = V3(0.45, 0.85, 0.1), w = 1 - ease((t - 0.3) / 0.16) }
	return s, o
end

---------------------------------------------------------------------------
-- Прощание, следы, удар
---------------------------------------------------------------------------
-- Сел повыше, машет ластом игроку, разворачивается, едет на пузе и ныряет в сугроб.
function P.bye(o: Kit.Pose, _: number, i: Kit.Info)
	local t = i.own.bid or 0
	local side = i.own.side or -1
	breathe(o, i.t)
	local up, nod = hill(t, 0.1, 0.48, 0.95, 1.2), hill(t, 0.72, 0.84, 0.88, 1.05)
	o.pitch = 0.07 * up
	o.chest += 0.16 * up - 0.06 * nod
	o.neck, o.nose = 0.1 * up - 0.14 * nod, 0.1 * up - 0.18 * nod
	o.look = side * -0.55 * hill(t, -0.3, 0, 0.95, 1.2)
	o.tilt, o.jaw = side * 0.16 * up, 0.05 + 0.3 * up
	o.Cap = V3(-0.12 * nod, 0, 0)
	if up > 0.02 then
		fin(o, if side < 0 then "FL" else "FR", V3(1.35 + 0.7 * sin(t * 17), 4.9, -0.5) * up, -1.3 * up)
	end
	rear(o, 0.25 * up, 0.35 * up * sin(t * 12), 0.3 + 0.4 * up)
end
function Beast.depart(s: any, dt: number, tools: any): (CFrame, string?, number, boolean)
	local b = s.body
	local look, own, t = b.look, b.own, s.t
	own.bid = t
	local go = t - 1.1
	if go <= 0 then
		return s.at, "bye", 0.22, false
	end
	s.v = min(look.run * (if abs(s.turn) > 0.8 then 0.25 else 0.85), s.v + 32 * dt)
	local curve = clamp(s.turn * 6, -4.2, 4.2) * min(1, go / 0.2) * dt
	s.turn -= curve
	s.at = s.at * A(0, curve, 0) * CF(0, 0, -s.v * dt)
	local dive = clamp((go - 1.15) / 0.62, 0, 1)
	if dive <= 0 then
		return s.at, nil, 0.25, false
	end
	local G = grow(b)
	own.leap = 0.1 + 0.6 * dive
	if dive > 0.5 and not s.dug then
		s.dug = true
		tools.blast((s.at * CF(0, 0, -4 * G)).Position)
		tools.puff((s.at * CF(0, 0, -4 * G)).Position, 1.6)
	end
	return s.at * CF(0, (2.4 * sin(pi * min(1, dive * 1.5)) - 15 * max(0, dive - 0.45) ^ 1.3 * 2) * G, 0) * A(-1.3 * ease((dive - 0.15) / 0.5), 0, 0), "air", 0.12, dive >= 1
end
function Beast.footfall(b: Kit.Body, _: string, at: Vector3, _: number, tools: any)
	local fast = clamp(b.info.speed / b.look.run, 0, 1)
	tools.puff(at + V3(0, 0.15, 0), 0.25 + 0.35 * fast)
	if fast > 0.4 then -- гребок и борозда от пуза
		local base = b.base :: CFrame
		Fx.burst(CF(at + V3(0, 0.25, 0)) * base.Rotation * A(0.6, 0, 0), 2 + math.floor(4 * fast), KICK)
		Fx.burst(base * CF(0, 0.2, 2.5 * b.s) * A(0.9, 0, 0), 3, KICK)
	end
	tools.hear(at, "step", 1.15, 0.1 + 0.18 * fast)
end
function Beast.thud(one: any, power: number, tools: any) -- плюхнулся пузом
	local base: CFrame = one.at
	for k = 0, 5 do
		Fx.burst(base * CF(0, 0.3, 0) * A(0, k * TAU / 6, 0) * CF(0, 0, -2.8) * A(-0.8, 0, 0), 2 + math.floor(4 * power), SPRAY)
	end
	tools.puff(base.Position + V3(0, 0.2, 0), 1 + power)
end

return Beast :: Kit.Look
