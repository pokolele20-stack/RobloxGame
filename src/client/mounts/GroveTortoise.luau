--!strict
-- Лесная черепаха. Характер: добродушная и неторопливая старушка, на спине живой дуб, седок сидит на его макушке как в гнезде; дерево клонится за каждым шагом с опозданием. Главный миг: плюхается на брюхо, загребает лапами и крутится волчком вместе с деревом, листья летят по кругу.
-- Ход взят с сухопутных черепах: шаг боковой последовательностью с диагональной связкой (задняя, через 0,42 круга передняя другой стороны), лапа на земле почти 0,8 круга, панцирь переваливается на опорную сторону. Быстро: диагональная рысь частыми короткими шагами, лапы толкают до полного разгиба назад.
-- Посадка: приседает и клонит дерево к игроку, он хватается за крону, дерево распрямляется и забрасывает его на макушку. Сход: дерево клонится, игрок съезжает по листве.
-- Числа в мерках и радианах модели (assets/models/grove_tortoise.json), что значит каждое, сказано в Kit.
local Fx = require(script.Parent.Parent.Fx)
local Kit = require(script.Parent.Kit)
local Make = require(script.Parent.Parent.Make)
local Saddle = require(script.Parent.Saddle)
local Stance = require(script.Parent.Parent.Stance)
local V3, CF, A = Vector3.new, CFrame.new, CFrame.Angles
local sin, cos, pi, max, min, abs, clamp = math.sin, math.cos, math.pi, math.max, math.min, math.abs, math.clamp
local wave, hill, keys, ease = Kit.wave, Kit.hill, Kit.keys, Kit.ease
local TAU = pi * 2

local LIFT = -0.1 -- на ходу корпус чуть ниже, чем стоя: у коротких лап есть запас вытянуться на толчке
local Beast: any = {
	height = 8.4, loft = 0.24, run = 28, nose = 7.2, zoom = 24, bounce = 12, start = 0.35, wide = 3.7, turn = 0.85, print = 0.9, room = 11, spring = 0.8, soak = 0.7, close = 1.12, bye = true, fidget = true, bow = 0.35, hop = 0.5, off = 8,
	on = "Crown", seat = V3(0, 11.45, 0.35), hang = V3(1.1, 0.24, -2.5), grip = { V3(2, 10.9, -0.35), V3(1.75, 11.1, -0.35) },
	pad = { { -0.3, 11.5, -0.9, 0 }, { 0.3, 11.5, -0.9, 0 }, { -0.3, 11.55, -0.3, 0 }, { 0.3, 11.55, -0.3, 0 }, { -0.3, 11.6, 0.3, 0 }, { 0.3, 11.6, 0.3, 0 }, { -0.3, 11.48, 0.9, 0 }, { 0.3, 11.48, 0.9, 0 }, { 0, 11.35, 1.4, 0 } },
	legs = { LegFL = { tip = 1.15, heel = 1.3, y = 0.25, z = -3.2 }, LegFR = { tip = 1.15, heel = 1.3, y = 0.25, z = -3.2 }, LegBL = { tip = 1, heel = 0.3, y = 0.25, z = 3.6 }, LegBR = { tip = 1, heel = 0.3, y = 0.25, z = 3.6 } }, -- щиколотка там, где локоть гнётся назад, а колено вперёд
	gaits = {
		{ name = "walk", gait = { from = 0, rate = function(v) return 0.4 + 0.24 * v end, duty = 0.72, high = { F = 0.55, B = 0.45 }, curl = { F = 0.35, B = 0.35 }, off = { LegBL = 0, LegFR = 0.42, LegBR = 0.5, LegFL = 0.92 }, hit = 0.25 } },
		{ name = "trot", gait = { from = 7, rate = function(v) return 1.15 + 0.06 * v end, duty = 0.42, high = { F = 0.75, B = 0.65 }, curl = { F = 0.5, B = 0.45 }, off = { LegBL = 0, LegFR = 0.03, LegBR = 0.5, LegFL = 0.53 }, hit = 0.45 } },
		{ name = "dash", gait = { from = 19, rate = function(v) return 1.35 + 0.06 * v end, duty = 0.35, high = { F = 0.95, B = 0.85 }, curl = { F = 0.6, B = 0.55 }, off = { LegBL = 0, LegFR = 0.04, LegBR = 0.5, LegFL = 0.54 }, hit = 0.6 } },
	},
	stride = {
		walk = { B = { roll0 = -0.0181, flat = 0.464, from = 0.198, sl = -0.0233, ext = 0.833, swing = { { -0.1, V3(0.555, -1.66, 2.55) }, { 0, V3(0.264, -2.79, 2.2) }, { 0.0987, V3(0.577, -1.78, 2.74) }, { 0.257, V3(2.72, -1.86, 2.41) }, { 0.638, V3(1.09, -2, 1.11) }, { 0.91, V3(2.46, -2.69, 0.747) }, { 1, V3(-0.0181, -2.97, 0.0213) }, { 1.1, V3(2.59, -2.57, 0.894) } } }, F = { roll0 = 0.0835, flat = 0.425, from = 0.342, sl = -0.441, ext = 0.963, swing = { { -0.1, V3(2.33, -1.84, 2.47) }, { 0, V3(0.785, -2.2, 2.11) }, { 0.243, V3(2.46, -1.86, 2.62) }, { 0.559, V3(0.754, -2.1, 2.27) }, { 0.663, V3(0.65, -2.58, 1.55) }, { 0.91, V3(1.95, -2.65, 0.837) }, { 1, V3(0.0835, -3.09, 0.0797) }, { 1.1, V3(1.95, -2.59, 0.992) } } } },
		trot = { B = { roll0 = -0.146, flat = 0.319, from = 0.244, sl = -0.0732, ext = 0.901, swing = { { -0.1, V3(1.76, -1.92, 2.2) }, { 0, V3(0.315, -2.49, 2.18) }, { 0.09, V3(1.99, -1.53, 2.9) }, { 0.362, V3(0.183, -1.87, 2.35) }, { 0.591, V3(-0.8, -2.43, 1.01) }, { 0.91, V3(0.501, -2.4, -0.941) }, { 1, V3(-0.146, -2.66, -0.708) }, { 1.1, V3(0.823, -2.51, -0.183) } } }, F = { roll0 = -0.345, flat = 0.265, from = 0.202, sl = -0.0352, ext = 0.841, swing = { { -0.1, V3(1.1, -2.42, 1.12) }, { 0, V3(0.765, -2.04, 2.14) }, { 0.489, V3(2.06, -1.62, 2.69) }, { 0.73, V3(3.15, -2.06, 1.93) }, { 0.82, V3(0.132, -1.91, 1.47) }, { 0.91, V3(0.673, -0.819, 0.714) }, { 1, V3(-0.345, -2.52, -0.201) }, { 1.1, V3(1.43, -2.09, 1.07) } } } },
		dash = { B = { roll0 = -0.0716, flat = 0.338, from = 0.217, sl = 1.27, ext = 0.963, swing = { { -0.1, V3(1.51, -1.76, 2.02) }, { 0, V3(0.4, -2.51, 2.57) }, { 0.09, V3(1.79, -1.29, 2.99) }, { 0.397, V3(0.591, -1.9, 2.36) }, { 0.56, V3(-0.383, -2.37, 1.48) }, { 0.844, V3(-0.204, -2.34, 0.0593) }, { 1, V3(-0.0716, -2.75, -0.455) }, { 1.1, V3(0.323, -2.58, 1.52) } } }, F = { roll0 = -0.477, flat = 0.524, from = 0.15, sl = 0.229, ext = 0.958, swing = { { -0.1, V3(2.25, -2.74, 1.1) }, { 0, V3(0.748, -1.99, 2.14) }, { 0.312, V3(3.17, -1.8, 2.64) }, { 0.402, V3(0.499, -2, 2.04) }, { 0.748, V3(0.0607, -2.28, 1.28) }, { 0.91, V3(1.67, -3.27, 3.21) }, { 1, V3(-0.477, -2.36, -0.286) }, { 1.1, V3(2.53, -4.66, 3.69) } } } },
	},
	soft = { Crown = { 1.25, 0.34, 0.13 }, Tail = { 2.2, 0.3, 0.4 }, Jaw = { 4, 0.6, 0.08 } },
	poses = {},
}
local P = Beast.poses

-- Точка дерева там, где она сейчас: p в мерках модели.
local function leaf(b: any, p: Vector3): Vector3
	return Kit.bone(b, "Crown") * (p * b.s - b.homes.Crown)
end
function Beast.rest(b: Kit.Body, side: number): Vector3 -- держится за ветки по бокам макушки
	local list = b.look.grip
	local g = list[1]:Lerp(list[2], b.own.short or 0)
	return leaf(b, V3(g.X * side, g.Y, g.Z))
end
local function high(one: any): number -- таз над листвой: под ним лежат бёдра, прямая нога R6 ложится ниже
	return (if one.doll.d.knees then 0.64 else 0.95) * max(1, one.doll.k)
end
-- Сидит как все, только в трюке разворачивается вместе с деревом.
function Beast.sit(one: any, _: any, dt: number): Stance.Spec
	local s = Saddle.sit(one)
	local own, up = one.body.own, s.hip.Y - Kit.seat(one.body).Y / one.doll.k
	local was = if dt > 0 then own.perch or up else up -- прыжок короткий: привстаёт за три кадра, а не за один
	own.perch = was + (up - was) * (1 - math.exp(-dt * 20))
	s.hip += V3(0, (if dt > 0 then own.perch - up else 0) + high(one) / one.doll.k, 0)
	s.lt, s.rt = V3(0.2, s.lt.Y, -0.2), V3(0.2, s.rt.Y, -0.2)
	local yaw = one.body.o.yaw or 0
	s.lean += V3(0, yaw, 0)
	s.look += V3(yaw, 0, 0)
	s.lt += V3(yaw, 0, 0)
	s.rt -= V3(yaw, 0, 0)
	return s
end

---------------------------------------------------------------------------
-- Позы
---------------------------------------------------------------------------
local function neck(o: Kit.Pose, out: number, up: number) -- out: вытянула шею вперёд, up: подняла голову
	o.neck, o.Neck2, o.nose = (o.neck or 0) - 0.35 * out + 0.3 * up, V3(-0.45 * out + 0.25 * up, 0, 0), (o.nose or 0) + 0.45 * out + 0.05 * up
end
-- Стопа сидит прямо на голени. Чтобы она лежала, голень стоит как в покое, а приседает бедро: передние лапы уходят назад, задние вперёд, под тело. low: насколько корпус ниже.
local function plant(o: Kit.Pose, low: number)
	local high = (1.58 - low) ^ 2 -- квадрат высоты бедра над коленом; дальше длины бедра в квадрате
	o.FL, o.BL = V3(0, 0, math.sqrt(max(0, 2.673 - high)) + 0.42), V3(0, 0, -math.sqrt(max(0, 2.534 - high)) - 0.19)
	o.FR, o.BR = o.FL, o.BL
end
local function breathe(o: Kit.Pose, t: number)
	local air = sin(t * 1.3)
	o.y = -0.14 + 0.03 * air
	plant(o, 0.14)
	o.x, o.roll = 0.16 * sin(t * 0.55), -0.02 * sin(t * 0.55)
	o.look, o.tilt = 0.3 * sin(t * 0.43) + 0.12 * sin(t * 1.07), 0.05 * sin(t * 0.55 - 0.6)
	o.nose = 0.03 * sin(t * 1.3 - 0.7)
	o.Crown = V3(0.02 * sin(t * 0.8), 0, 0.035 * sin(t * 0.55 - 0.9))
	o.Tail = V3(0, 0.25 * sin(t * 1.9) * max(0, sin(t * 0.5)), 0)
	o.Jaw = Vector3.zero
end
-- Поза мелькнула и ушла (шаг при остановке), а новая ещё не набрала: недостающее держит прошлый кадр, иначе дерево встаёт за три кадра и дёргает седока.
function Beast.finish(o: any, b: any, _: number)
	local sum = 0
	for _, w in b.w do
		sum += ease(w)
	end
	local was = b.own.was
	if was and sum < 0.999 then
		for key, v in o do
			if was[key] then
				o[key] = was[key] + (v - was[key]) * sum
			end
		end
	end
	b.own.was = table.clone(o)
end
-- Круг 15 с: жуёт; тянет шею к снегу и нюхает; отряхивается, с дуба сыплются листья; оглядывается вверх на седока; зевает.
local CYCLE = 15
function P.idle(o: Kit.Pose, _: number, i: Kit.Info)
	breathe(o, i.t)
	local t = (i.t + 14) % CYCLE
	local chew, sniff = hill(t, 0.2, 0.5, 2.3, 2.7), hill(t, 3.1, 3.9, 5.4, 6.1)
	local shake, peek, yawn = hill(t, 6.9, 7.1, 7.8, 8.2), hill(t, 9, 9.6, 11, 11.6), hill(t, 12.3, 12.9, 13.6, 14.2)
	o.look *= 1 - max(sniff, peek, yawn)
	neck(o, 1.15 * sniff + 0.25 * yawn - 0.3 * shake, 0.7 * peek + 0.9 * yawn)
	o.Jaw = V3(-0.14 * chew * (0.5 - 0.5 * cos(t * 9)) - 0.1 * sniff * max(0, sin(t * 8)) - 0.6 * yawn, 0, 0.05 * chew * sin(t * 4.5))
	o.nose += 0.05 * sniff * sin(t * 8)
	o.look += 0.95 * peek + 0.25 * sniff * sin(t * 1.9)
	o.tilt += 0.2 * peek
	o.pitch = -0.05 * sniff + 0.03 * yawn
	o.y -= 0.12 * sniff
	local q = sin(t * 24)
	o.roll += 0.06 * shake * q
	o.twist = 0.05 * shake * sin(t * 24 - 0.6)
	o.tilt += 0.16 * shake * sin(t * 24 + 0.7)
	o.Crown += V3(0, 0, 0.16 * shake * sin(t * 24 - 1))
	o.Tail += V3(0, 0.6 * shake * sin(t * 24 - 1.5), 0)
end
-- Шаг: панцирь валится на опорную сторону, голова тянется вперёд на каждый вынос передней, дерево клонится следом.
function P.walk(o: Kit.Pose, p: number)
	o.y = LIFT + 0.12 * wave(p, 0.36, 2) -- щиколотки нет: катится через прямую лапу маятником, как слон, над опорой тело выше всего
	o.x, o.roll = -0.3 * wave(p, 0.3), 0.07 * wave(p, 0.3)
	o.pitch = 0.02 * wave(p, 0.1, 2)
	o.bend, o.twist = 0.09 * wave(p, 0.02), 0.04 * wave(p, 0.4)
	neck(o, 0.3 + 0.22 * wave(p, 0.12, 2), 0.15)
	o.look, o.tilt = -0.07 * wave(p, 0.02), -0.06 * wave(p, 0.3)
	o.Crown = V3(0.03 * wave(p, 0.3, 2), 0, 0.09 * wave(p, 0.42))
	o.Tail = V3(0, 0.35 * wave(p, 0.3), 0)
	o.Jaw = Vector3.zero
	o.BL, o.BR, o.FL, o.FR = V3(0, 0, 0.232), V3(0, 0, 0.232), V3(0, 0, 2.43), V3(0, 0, 2.43)
end
-- Рысь: пара лап по диагонали, тело подскакивает дважды за круг, дуб пружинит вниз на каждый удар.
function P.trot(o: Kit.Pose, p: number)
	o.y = LIFT + 0.22 * wave(p, 0.21, 2)
	o.x, o.roll = -0.16 * wave(p, 0.2), 0.065 * wave(p, 0.2)
	o.pitch = 0.04 * wave(p, 0.05, 2) - 0.02
	o.bend, o.twist = 0.1 * wave(p, 0.02), 0.07 * wave(p, 0.27)
	neck(o, 0.65 + 0.26 * wave(p, 0.3, 2), 0.3)
	o.look, o.tilt = -0.08 * wave(p, 0.02), -0.05 * wave(p, 0.2)
	o.Crown = V3(0.1 + 0.1 * wave(p, 0.34, 2), 0.05 * wave(p, 0.3), 0.13 * wave(p, 0.36))
	o.Tail = V3(-0.2, 0.4 * wave(p, 0.3), 0)
	o.Jaw = Vector3.zero
	o.BL, o.BR, o.FL, o.FR = V3(0, 0, -0.132), V3(0, 0, -0.132), V3(0, 0, 2.21), V3(0, 0, 2.21)
end
function P.dash(o: Kit.Pose, p: number) -- частят только лапы: панцирь плывёт ровно, иначе крону наверху мотало бы вместе с седоком
	P.trot(o, p)
	o.y = LIFT - 0.1 + 0.07 * wave(p, 0.175, 2)
	o.x *= 0.35
	o.roll *= 0.3
	o.pitch = 0.012 * wave(p, 0.05, 2) - 0.05
	o.bend *= 0.6
	o.twist *= 0.5
	neck(o, 0.25, 0.1)
	o.Crown = V3(0.16 + 0.025 * wave(p, 0.34, 2), 0, 0.03 * wave(p, 0.36))
	o.Jaw = V3(-0.14 - 0.06 * wave(p, 0.3, 2), 0, 0) -- старается, рот приоткрыт
	o.BL, o.BR, o.FL, o.FR = V3(0, 0, 0.4), V3(0, 0, 0.4), V3(0, 0, 2.09), V3(0, 0, 2.09)
end

-- Лапы втянуты под панцирь: w насколько. Задняя сложена стопой вперёд: колено у панциря, подошва лежит, когти не роют снег.
local FOLD = V3(0.3, 1.8, -1.6)
local function tuck(o: Kit.Pose, w: number, front: number?)
	local f = front or w
	o.fFL, o.fFR, o.fBL, o.fBR = if f > 0.02 then 1 else 0, if f > 0.02 then 1 else 0, if w > 0.02 then 1 else 0, if w > 0.02 then 1 else 0
	local at, back = o.FL :: Vector3, o.BL :: Vector3
	local a, c = at:Lerp(V3(0.3, 2.1, 1.3), f), back:Lerp(FOLD, w)
	o.FL, o.FR, o.BL, o.BR = a, a, c, c
end
-- Прыжок: оттолкнулась всеми, в воздухе втянула лапы, к земле снова выставила.
function P.air(o: Kit.Pose, _: number, i: Kit.Info)
	local u = i.own.leap or 0.5
	breathe(o, i.t)
	o.x, o.roll = 0, 0
	local hide = hill(u, 0.05, 0.4, 0.6, 0.92)
	o.fFL, o.fFR, o.fBL, o.fBR = 1, 1, 1, 1
	local reach = 1 - hide
	local front, rear = V3(0.5, 0.25, -0.55 + 1.3 * u * u) * reach + V3(0.35, 1.7, 0.5) * hide, V3(0.5, 0.25 * u, 0.85 - 2 * u) * reach + V3(0.35, 1.7, -0.3) * hide
	o.FL, o.FR, o.BL, o.BR = front, front, rear, rear
	o.pitch = keys({ { 0, -0.03 }, { 0.3, 0.06 }, { 0.6, 0.03 }, { 1, -0.05 } }, u)
	o.y = 0.1 - 0.3 * ease(u / 0.4) -- толчок бега несёт корпус дальше вверх, без осечки
	neck(o, 0.5 - 0.9 * hide, 0.4)
	o.Crown = V3(0.17 - 0.1 * u, 0, 0)
end
function P.land(o: Kit.Pose, _: number, i: Kit.Info)
	breathe(o, i.t)
	o.y = -0.85
	neck(o, -0.2, -0.3)
	plant(o, 0.85)
end
-- Скользит на брюхе к хозяину.
local FLAT = -1.62 -- брюхо на снегу
function P.belly(o: Kit.Pose, _: number, i: Kit.Info)
	breathe(o, i.t)
	o.x, o.roll, o.y = 0, 0.03 * sin(i.t * 17), FLAT
	tuck(o, 1)
	neck(o, 0.5, 0.5)
	o.Crown = V3(0.12, 0, 0.05 * sin(i.t * 7))
end

---------------------------------------------------------------------------
-- Трюк «карусель», 4,8 с: косится на седока, бухается на брюхо, загребает передними, втягивает лапы и голову и крутится волчком с деревом; тормозит лапами, дерево докручивается дальше; встаёт, обоих ведёт.
---------------------------------------------------------------------------
local LONG = 4.8
local DROP, SPIN, BRAKE, STOP, RISE = 0.62, 1.55, 3.25, 3.72, 3.95
local STROKE = { 0.86, 1.24 } -- гребки
local function whirl(t: number): number -- сколько уже накрутила
	return keys({ { 0.84, 0 }, { 1.06, 0.55 }, { 1.24, 0.85 }, { 1.46, 2 }, { 1.8, 5 }, { 2.9, 15.1 }, { 3.3, 17.9 }, { STOP, 3 * TAU } }, t)
end
function P.trick(o: Kit.Pose, _: number, i: Kit.Info)
	local t = (i.own.trick or 0) * LONG
	local way = -(i.own.view or 1)
	breathe(o, i.t)
	local plot = hill(t, 0, 0.18, 0.3, 0.44)
	local down = ease((t - 0.42) / (DROP - 0.42)) * (1 - ease((t - RISE) / 0.34))
	local hide = hill(t, SPIN - 0.12, SPIN + 0.16, BRAKE - 0.16, BRAKE + 0.06)
	local dizzy = hill(t, RISE + 0.1, RISE + 0.35, LONG - 0.3, LONG)
	local calm = 1 - max(plot, down, dizzy)
	o.x, o.roll, o.look, o.tilt = o.x * calm, o.roll * calm, o.look * calm, o.tilt * calm
	-- Приподнялась на лапах, потом отпустила их и упала панцирем.
	o.y = o.y * (1 - down) + 0.28 * hill(t, 0.2, 0.38, 0.4, 0.5) + FLAT * down + 0.22 * hill(t, DROP + 0.02, DROP + 0.09, DROP + 0.1, DROP + 0.2)
	o.y -= 0.22 * hill(t, RISE + 0.3, RISE + 0.4, RISE + 0.44, RISE + 0.7) -- встала и осела
	o.look -= 0.75 * way * plot
	neck(o, 0.35 * plot - 1.7 * hide - 0.25 * (down - hide), 0.75 * plot + 0.3 * (down - hide) * down)
	tuck(o, 0)
	if down > 0.02 then
		tuck(o, 1)
		-- Гребок: лапы выставлены в стороны, левая тянет назад, правая толкает вперёд.
		local open = down * (1 - hide)
		local paddle = 0
		for _, from in STROKE do
			paddle += keys({ { from - 0.2, 0 }, { from, -1 }, { from + 0.22, 1 }, { from + 0.36, 0 } }, t)
		end
		local brake = hill(t, BRAKE - 0.1, BRAKE + 0.08, STOP, RISE + 0.1)
		local lift = 0.4 * hill(t, STROKE[1] + 0.2, STROKE[1] + 0.28, STROKE[2] - 0.08, STROKE[2])
		local function set(key: string, side: number, front: number)
			local base = V3(0.75, 1.72 + lift * (1 - brake), if front > 0 then 0.5 else -1.6)
			local sweep = V3(0, 0, 1.15 * paddle * -side * way * (1 - brake)) + V3(0.35, -0.02, 0.7 * side * way) * brake
			o[key] = (if front > 0 then V3(0.3, 2.1, 1.3) else FOLD):Lerp(base + sweep * (if front > 0 then 1 else 0.25), open)
		end
		set("FL", -1, 1) set("FR", 1, 1) set("BL", -1, -1) set("BR", 1, -1)
		if t > RISE then -- поставила лапы под себя
			local u = ease((t - RISE) / 0.16)
			local was = { FL = o.FL, FR = o.FR, BL = o.BL, BR = o.BR }
			plant(o, 0.14) -- сразу туда, где будут стоять
			for key, from in was :: { [string]: Vector3 } do
				o[key] = from:Lerp(o[key] + V3(0.12, -FLAT * down - 0.1, 0), u)
				o["f" .. key] = if u >= 1 then 0 else 1
			end
		end
	end
	o.yaw = Kit.near(whirl(t) * way)
	-- Волчок: чуть завалена на бок, и этот бок бежит по кругу; дуб отбрасывает наружу, а на тормозе он докручивается.
	local rush = hill(t, SPIN - 0.1, SPIN + 0.4, BRAKE - 0.1, STOP)
	o.roll += 0.075 * rush
	o.Crown = V3(0.06 * plot - 0.06 * hill(t, DROP, DROP + 0.1, DROP + 0.14, DROP + 0.4), 0.75 * way * keys({ { BRAKE, 0 }, { STOP, 1 }, { STOP + 0.28, -0.45 }, { STOP + 0.56, 0.2 }, { STOP + 0.84, 0 } }, t) - 0.3 * way * hill(t, 1, 1.5, 1.9, 2.5), 0.12 * rush)
	o.Tail = V3(0, 0.7 * way * rush, 0)
	o.Jaw = V3(-0.3 * hill(t, DROP - 0.1, DROP, DROP + 0.05, DROP + 0.3) - 0.2 * dizzy, 0, 0)
	if dizzy > 0 then
		local q = (t - RISE) * 8.5
		o.look += 0.5 * dizzy * sin(q)
		o.nose += 0.22 * dizzy * cos(q)
		o.tilt += 0.2 * dizzy * sin(q - 0.8)
		o.x += 0.45 * dizzy * sin(q * 0.75 - 1)
		o.roll += 0.08 * dizzy * sin(q * 0.75 - 1.3)
		o.Crown += V3(0.07 * dizzy * cos(q * 0.75 - 2), 0, 0.14 * dizzy * sin(q * 0.75 - 2))
	end
end
Beast.trick = { long = LONG, sound = (RISE + 0.15) / LONG, event = "big" }

local GREEN, LIME, DEEP = Color3.fromHex("43B04A"), Color3.fromHex("A8E25A"), Color3.fromHex("1F7A4C")
local DROPS: Make.Burst = { color = GREEN, color2 = LIME, size = 0.55, life = 1.3, speed = 5, spread = 70, gravity = 9, drag = 1.5 }
local FLING: Make.Burst = { color = LIME, color2 = DEEP, size = 0.6, life = 1, speed = 17, spread = 16, gravity = 12, drag = 1.2 }
local SPRAY: Make.Burst = { color = Color3.new(1, 1, 1), color2 = Color3.fromHex("C6DBF1"), size = 0.95, life = 0.6, speed = 19, spread = 26, gravity = 55 }
local KICK: Make.Burst = { color = Color3.new(1, 1, 1), color2 = Color3.fromHex("C6DBF1"), size = 0.75, life = 0.6, speed = 16, spread = 34, gravity = 62 }
local function shed(b: any, base: CFrame, n: number) -- с кроны сыплются листья
	for _, p in { V3(-2.6, 9.6, -1.4), V3(2.6, 9.6, -1), V3(-1.8, 9.6, 2.4), V3(2, 9.6, 2.2) } do
		Fx.burst(base * CF(leaf(b, p)), n, DROPS)
	end
end
function Beast.stunt(one: any, u: number, s: Stance.Spec, hands: any, _: number, tools: any)
	local t, b = u * LONG, one.body
	local base: CFrame = one.at
	local own = b.own
	if u < 0.03 then
		own.lit = 0
	end
	local way = -(own.view or 1)
	local floor = base * CF(0, 0.25, 0.2)
	local yaw = b.o.yaw or 0
	local rush = hill(t, SPIN - 0.1, SPIN + 0.4, BRAKE - 0.1, STOP)
	-- 1 удар брюхом, 2 и 3 гребки, 4…23 волчок, 24 тормоз, 25 встала.
	local n = if t < DROP then 0 elseif t < STROKE[1] + 0.05 then 1 elseif t < STROKE[2] + 0.05 then 2 elseif t < SPIN then 3 elseif t < BRAKE then 4 + math.floor((t - SPIN) / 0.085) elseif t < RISE then 24 else 25
	if n > own.lit then
		own.lit = n
		if n == 1 then
			Kit.hit(b, 7 * b.s)
			for k = 0, 7 do
				Fx.burst(floor * A(0, k * TAU / 8, 0) * CF(0, 0, -3) * A(-0.9, 0, 0), 5, SPRAY)
			end
			tools.puff(floor.Position, 1.8)
			tools.hear(floor.Position, "land", 0.6, 1)
			shed(b, base, 4)
		elseif n <= 3 then
			for _, side in { -1, 1 } do
				Fx.burst(floor * A(0, yaw, 0) * CF(3.2 * side, 0, -2.4) * A(if side * way > 0 then 1 else -1, 0, 0), 8, SPRAY)
			end
			tools.hear(floor.Position, "snow_shake", 0.9, 0.8)
		elseif n < 24 then -- снег веером из-под края панциря, листья по касательной
			for k = 0, 2 do
				local a = yaw + k * TAU / 3
				Fx.burst(floor * A(0, a, 0) * CF(0, 0, -3.2) * A(0, way * 1.1, 0) * A(-1.15, 0, 0), 3, SPRAY)
				Fx.burst(base * CF(0, 8, 0.8) * A(0, a + 0.8, 0) * CF(0, 0, -3.2) * A(0, way * 1.3, 0) * A(-1.4, 0, 0), 2, FLING)
			end
			if n % 4 == 0 then
				tools.hear(floor.Position, "snow_shake", 1.15 + 0.3 * rush, 0.45)
			end
		elseif n == 24 then
			for k = 0, 3 do
				Fx.burst(floor * A(0, yaw + pi / 4 + k * pi / 2, 0) * CF(0, 0, -3.6) * A(0, way * 1.3, 0) * A(-0.9, 0, 0), 9, SPRAY)
			end
			tools.hear(floor.Position, "snow_shake", 0.7, 1)
			shed(b, base, 3)
		else
			tools.puff(floor.Position, 0.8)
			tools.hear(floor.Position, "land", 0.9, 0.4)
		end
	end
	-- Седок: глянул вниз; подбросило; вцепился, пока она гребёт; на волчке раскинул руки и ноги; на тормозе его заносит дальше; голова кругом, трясёт ею.
	local peek, grip = hill(t, 0.08, 0.28, 0.4, 0.55), hill(t, 0.5, 0.62, SPIN, SPIN + 0.3)
	local pop, sag = hill(t, DROP - 0.08, DROP + 0.06, DROP + 0.08, DROP + 0.24), hill(t, DROP + 0.14, DROP + 0.24, DROP + 0.28, DROP + 0.55)
	local wide = hill(t, SPIN + 0.05, SPIN + 0.4, BRAKE - 0.05, BRAKE + 0.16)
	local skid = keys({ { BRAKE - 0.05, 0 }, { STOP - 0.1, 1 }, { STOP + 0.25, -0.55 }, { STOP + 0.55, 0.2 }, { STOP + 0.8, 0 } }, t)
	local daze, wake = hill(t, STOP + 0.1, STOP + 0.4, LONG - 0.5, LONG - 0.2), hill(t, LONG - 0.55, LONG - 0.42, LONG - 0.2, LONG - 0.02)
	local q = (t - RISE) * 7.5
	s.back += V3(0.22 * peek + 0.3 * grip + 0.35 * sag - 0.25 * wide + 0.1 * daze * cos(q), 0.55 * skid * way + 0.12 * daze * sin(q), -0.25 * skid * way + 0.16 * daze * sin(q))
	s.lean += V3(0, 0.25 * skid * way, -0.12 * skid * way)
	s.look += V3(-0.5 * way * peek + 0.4 * skid * way + 0.35 * daze * sin(q - 0.5) + 0.5 * wake * sin(t * 30), -0.55 * peek + 0.3 * wide - 0.15 * sag + 0.22 * daze * cos(q - 0.5), 0.2 * daze * sin(q - 0.9))
	local flap = sin(t * 11)
	s.lf += V3(0.75 * wide, (0.75 + 0.15 * flap) * wide, -0.15 * wide)
	s.rf += V3(0.75 * wide, (0.75 - 0.15 * flap) * wide, -0.15 * wide)
	hands.lh, hands.rh = { free = wide }, { free = max(wide, daze) }
	s.lh = s.lh:Lerp(V3(1.45, 0.55 + 0.2 * flap, 0.1), wide)
	s.rh = s.rh:Lerp(V3(1.45, 0.65 - 0.2 * flap, 0.1), wide):Lerp(V3(-0.25, 1.05, -0.75), daze)
	s.hip -= V3(0, high(one) / one.doll.k, 0) -- опору ищет с той же высоты, что и Saddle.sit, иначе поправка скачет между двумя
	Saddle.rest(one, s, high(one) + 0.5 * pop)
end

---------------------------------------------------------------------------
-- Мир отвечает
---------------------------------------------------------------------------
function Beast.footfall(b: Kit.Body, _: string, at: Vector3, _: number, tools: any)
	local fast = clamp(b.info.speed / b.look.run, 0, 1)
	tools.puff(at + V3(0, 0.15, 0), 0.25 + 0.4 * fast)
	if fast > 0.4 then
		Fx.burst(CF(at + V3(0, 0.25, 0)) * (b.base :: CFrame).Rotation * A(0.6, 0, 0), 2 + math.floor(4 * fast), KICK)
		if math.random() < 0.3 * fast then -- с дуба слетает лист
			Fx.burst((b.base :: CFrame) * CF(leaf(b, V3(3 * (math.random() * 2 - 1), 9.4, 2.5))), 1, DROPS)
		end
	end
	tools.hear(at, "step", 0.75, 0.12 + 0.2 * fast)
end
function Beast.thud(one: any, power: number, tools: any)
	local base: CFrame = one.at
	for k = 0, 5 do
		Fx.burst(base * CF(0, 0.3, 0) * A(0, k * TAU / 6, 0) * CF(0, 0, -2.6) * A(-0.8, 0, 0), 2 + math.floor(4 * power), KICK)
	end
	shed(one.body, base, 2 + math.floor(3 * power))
	tools.puff(base.Position + V3(0, 0.2, 0), 1 + power)
end

---------------------------------------------------------------------------
-- Посадка: дерево нагибается, игрок держится за крону, дерево распрямляется
---------------------------------------------------------------------------
local AWAY, MID = 6.1, 0.55 -- где стоит игрок: сбоку от середины и вдоль тела, снято при росте 6,6
local function grow(one: any): number -- рост зависит от уровня питомца
	return one.look.height / 6.6
end
local function away(one: any): number -- зверь меньше, а игрок прежний: встаёт чуть дальше от кроны
	return AWAY * grow(one) + (max(0, 1.27 - grow(one)) + 0.4 * max(0, one.doll.k - 1)) * one.doll.k
end
local BOW = 0.46 -- за сколько нагибается
function Beast.berth(one: any): CFrame
	local side = one.side
	return (CF(side * away(one), 0, MID * grow(one)) * A(0, side * pi / 2, 0)):Inverse()
end
-- Насколько нагнуто дерево: 1 к игроку, меньше нуля в другую сторону.
local function bow(t: number): number
	return keys({ { 0, 1 }, { 0.26, 1.13 }, { 0.44, 1.02 }, { 0.84, -0.12 }, { 1, -0.34 }, { 1.3, 0.14 }, { 1.56, -0.05 }, { 1.8, 0 } }, t)
end
local function lean(o: Kit.Pose, side: number, w: number, low: number, deep: number)
	o.roll = -side * 0.3 * max(w, 0.4 * w)
	o.x = side * 0.3 * w
	o.Crown = V3(0, 0, -side * 0.72 * w)
	o.y = -0.14 - low
	plant(o, if w > 0.5 then 0.14 + deep else 0.14)
	o.look, o.tilt = -side * 0.75 * max(0, w), -side * 0.15 * w
end
function P.board(o: Kit.Pose, _: number, i: Kit.Info)
	local t = i.own.board or 0
	local side = i.own.side or -1
	breathe(o, i.t)
	local w = bow(t)
	lean(o, side, w, 0.7 * max(0, w) + 0.3 * hill(t, 1.24, 1.36, 1.4, 1.75) - 0.3 * hill(t, 0.5, 0.78, 0.82, 1.1), 0.7)
	o.look = -side * keys({ { 0, 0.75 }, { 0.45, 0.85 }, { 0.9, 0.5 }, { 1.3, 0 } }, t)
	neck(o, 0.2, 0.5 * hill(t, 0.3, 0.8, 1.1, 1.5))
	o.Jaw = V3(-0.2 * hill(t, 0.45, 0.7, 0.9, 1.2), 0, 0)
end
local SAT = 1.3
Beast.board = { long = 1.78, root = 0.55, free = 1.5, sat = SAT, weight = 5, pose = function(one: any, t: number): (string?, number)
	one.body.own.board, one.body.own.side = t, one.side
	return if t < 1.75 then "board" else nil, if t < 1.75 then BOW else 0.3
end }
-- Приходит: вызвана издалека, вылетает из сугроба на брюхе и докатывается волчком; стоит рядом, просто подходит. Перед игроком нагибает дерево.
local DIG = 0.42
function Beast.arrive(one: any, base: CFrame, _: number, tools: any): (CFrame, string?, number)
	local b, t = one.body, one.t
	local left = one.gap - t
	local want: string?, swift = nil, 0.2
	b.own.side = one.side
	if left < BOW then
		b.own.board = 0
		want, swift = "board", BOW
	elseif one.hits.dig then
		local p = one.start.Position
		local w = if t < DIG then ease(t / DIG) else 1 - ease((t - DIG) / 0.3)
		tools.mound(one, p, w, if t < DIG then w * sin(t * 46) else 0, 1)
		if t > DIG and not one.hits.out then
			one.hits.out = true
			tools.blast(p)
		end
		local j = clamp((t - DIG) / max(0.1, one.gap - BOW - 0.12 - DIG), 0, 1)
		base *= CF(0, -9 * grow(one) * (1 - ease(j / 0.2)) + 1.1 * hill(j, 0.05, 0.22, 0.24, 0.42), 0) * A(0, TAU * one.side * (1 - j) ^ 2, 0)
		if j < 1 then
			want, swift = "belly", 0.1
		elseif not one.hits.down then -- встаёт с брюха в начале опоры, иначе лапа едет, догоняя свою долю шага
			one.hits.down = true
			b.phase = 0.43
		end
		local k = math.floor(t / 0.05)
		if j > 0.3 and j < 1 and k ~= b.own.trail then
			b.own.trail = k
			Fx.burst(base * CF(0, 0.3, 2.5) * A(0.9, 0, 0), 4, SPRAY)
		end
	end
	return base, want, swift
end
-- За что держится: у края кроны, что ближе к игроку. Слева направо по кругу листвы.
local function branch(one: any, z: number): Vector3
	return leaf(one.body, V3(2.75 * one.side, 10.35, 0.35 + z))
end
function Beast.call(one: any, t: number, left: number, at: Vector3): (Stance.Spec, any)
	local s, how = Saddle.call(one, t, left, at)
	local up = ease(1 - left / 0.4)
	s.look += V3(0, 0.35 * up, 0)
	how.at, how.at2 = branch(one, 0.75), branch(one, -0.75)
	return s, how
end
function Beast.climb(one: any, t: number, tools: any): (Stance.Spec, any)
	local b, k, side = one.body, one.doll.k, one.side
	local ride = Beast.sit(one, nil, 0)
	local stand = one.doll.d.stand
	local G = grow(one)
	local hold = branch(one, 0)
	hold = V3(-abs(hold.X) * (if hold.X * side < 0 then -1 else 1), hold.Y, hold.Z) -- всё считается для левого бока
	local face = keys({ { 0.3, -pi / 2 }, { 0.72, -pi / 2 + 0.15 }, { 1.2, 0 } }, t)
	-- Присел вместе с деревом, повис, дерево понесло вверх: тело сперва отстаёт, потом обгоняет руки и перелетает на макушку.
	local dip = hill(t, 0.02, 0.24, 0.3, 0.46)
	local off = ease((t - 0.36) / 0.16)
	local a = keys({ { 0.36, 4.1 }, { 0.6, 3.75 }, { 0.8, 3.1 }, { 0.98, 2.05 }, { 1.14, 1.2 }, { SAT, 0.55 } }, t)
	local far = keys({ { 0.36, 2.45 }, { 0.7, 2.6 + 0.00 }, { 0.98, 2.1 + 0.20 }, { SAT, 2.2 } }, t) * k
	local ground = V3(-away(one), -0.55 * k * dip, MID * G)
	local swing = hold + V3(cos(a), sin(a), 0) * far - V3(0, stand, 0)
	local hip = ground:Lerp(swing, off)
	local fly = ease((t - 1.0) / (SAT - 1.0))
	hip = hip:Lerp(ride.hip * k + V3(0, 2.05 * sin(pi * fly), 0), fly)
	local trail, knees = hill(t, 0.4, 0.66, 0.76, 1.02), hill(t, 0.72 - 0.08, 0.95 - 0.02, 1.04 + 0.04, SAT + 0.12)
	local s = Stance.of({}) :: Stance.Spec
	s.hip = hip / k
	s.lean = V3(0.12 * dip + 0.85 * trail, face, 0.3 * hill(t, 0.85, 1, 1.05, SAT))
	s.back = V3(0.25 * dip - 0.25 * trail + 0.45 * knees, 0, 0)
	s.look = V3(face, 0.4 * (1 - fly) - 0.35 * knees, 0)
	-- Ноги: стоят, оттолкнулись, летят следом, поджались над кроной, сели на листву.
	local function foot(x: number, late: number): Vector3
		local at = V3(-away(one), 0, MID * G) + A(0, -pi / 2, 0) * V3(0.5 * k * x, 0, 0.12 * x)
		local w = ease((t - 0.4 - late) / 0.16)
		local body = A(0, face, 0) * A(-s.lean.X * 1.15, 0, 0)
		local hang = hip + V3(0, stand, 0) + body * V3((0.45 + 0.23 * knees) * x * k, (-2.75 + 1.97 * knees + 0.2 * sin(t * 14 + x) * trail) * k, (0.35 * trail - 1.05 * knees) * k)
		return at:Lerp(hang, w)
	end
	local rf, lf = foot(1, 0), foot(-1, 0.05)
	s.rf, s.lf = rf / k, V3(-lf.X, lf.Y, lf.Z) / k
	s.rt, s.lt = V3(-face, 0.6 * trail, 0), V3(face, 0.6 * trail, 0)
	s.lh, s.rh = V3(0.8, 1.1, -0.7), V3(0.8, 1.1, -0.7)
	local w = ease((t - 1.08) / (SAT - 1.08))
	s = Stance.mix(s, ride, w)
	if t >= SAT then
		s = ride
		local sag = hill(t, SAT, SAT + 0.1, SAT + 0.14, SAT + 0.4)
		s.back += V3(0.4 * sag - 0.12 * hill(t, SAT + 0.22, SAT + 0.34, SAT + 0.36, 1.78), 0, 0)
		s.look += V3(0, -0.2 * sag, 0)
		if not one.hits.nest then
			one.hits.nest = true
			shed(b, one.at, 5)
			tools.hear(one.at.Position, "snow_shake", 1.5, 0.6)
		end
	elseif t > 0.5 and not one.hits.whip then
		one.hits.whip = true
		shed(b, one.at, 4)
		tools.hear(one.at.Position, "snow_shake", 1.25, 0.7)
	end
	local o: any = { step = true }
	local keep = 1 - ease((t - 1) / 0.14)
	if t < 1.14 then
		local function h(z: number, from: number): any
			return { at = branch(one, z), n = V3(0.6 * side, 0.75, 0), w = min(keep, 0.92 + 0.08 * ease((t - from) / 0.1)) }
		end
		-- Лицом к черепахе: слева от неё правая рука ближе к хвосту.
		o.lh, o.rh = h(-0.75, 0), h(0.75, 0)
		if side > 0 then
			o.lh, o.rh = o.rh, o.lh
		end
	elseif t > SAT - 0.1 then
		local g = ease((t - SAT + 0.1) / 0.2)
		o.lh, o.rh = { at = Kit.grip(b, -1), n = V3(-0.45, 0.85, 0.1), w = g }, { at = Kit.grip(b, 1), n = V3(0.45, 0.85, 0.1), w = g }
	end
	if side > 0 then -- Mount меняет руки местами
		o.lh, o.rh = o.rh, o.lh
	end
	return s, o
end

---------------------------------------------------------------------------
-- Сход: дерево нагибается, игрок съезжает по листве и спрыгивает
---------------------------------------------------------------------------
local QUICK = 1.3 / 1.13 -- запись на 1,3 с, управление отдаётся раньше 1,2
local function tip(t: number): number
	return keys({ { 0, 0 }, { 0.1, -0.1 }, { 0.42, 1 }, { 0.5, 0.96 }, { 0.78, -0.2 }, { 1.08, 0.1 }, { 1.3, 0 } }, t)
end
function P.ramp(o: Kit.Pose, _: number, i: Kit.Info)
	local t = (i.own.ramp or 0) * QUICK
	local side = i.own.side or -1
	breathe(o, i.t)
	local w = tip(t)
	lean(o, side, w, 0.7 * max(0, w), 0.7)
	o.look = -side * keys({ { 0, 0 }, { 0.4, 0.8 }, { 1, 0.9 }, { 1.3, 0.8 } }, t)
	neck(o, 0.1, 0.3)
end
Beast.leave = { long = 1.13, off = 0.42, feet = 0.76, pose = function(one: any, t: number): (string?, number)
	one.body.own.ramp, one.body.own.side = t, one.side
	return "ramp", 0.14
end }
local OUT = 7.2
function Beast.spot(one: any): CFrame
	return CF(one.side * min(OUT * grow(one), (one.free or 99) - 1), 0, MID * grow(one)) * A(0, -one.side * pi / 2, 0)
end
function Beast.slide(one: any, t: number): (Stance.Spec, any)
	t *= QUICK
	local b, k, side = one.body, one.doll.k, one.side
	local ride = Beast.sit(one, nil, 0)
	local stand, low = one.doll.d.stand, one.low
	local function on(x: number, y: number, z: number): Vector3 -- место на куполе, для левого бока
		local p = leaf(b, V3(x * side, y, z))
		return V3(-p.X * side, p.Y, p.Z)
	end
	local function v(p: Vector3): Vector3
		return p / k
	end
	local function lay(p: Vector3): Vector3 -- таз лежит на листве
		return V3(p.X, p.Y + low - stand, p.Z) / k
	end
	local yaw, X, Z = pi / 2, -min(OUT * grow(one), (one.free or 99) - 1), MID * grow(one)
	local a, c, d = on(1.3, 11.5, 0.5), on(3.2, 10.9, 0.6), on(4.8, 9.6, 0.6)
	local y = ride.hip.Y * k
	local stiff = not one.doll.man.limbs.LF.b -- у R6 колена нет: не приседает, а садится на прямые ноги мягче
	local S: any = {
		hip = { { 0, ride.hip }, { 0.12, ride.hip + V3(0.00, 0.25, 0) }, { 0.31, lay(a + V3(-0.23, 0.45, 0)) }, { 0.48, lay(c + V3(-0.10, 0.25, 0)) }, { 0.57, lay(d + V3(-0.29, 0.10, 0)) }, { 0.72, v(V3((d.X + X) / 2, d.Y * 0.48 - 1.6, Z)) }, { 0.84, v(V3(X + 0.3, if stiff then 0.3 else 0.05, Z)) }, { 0.91, v(V3(X, if stiff then 0.08 else -0.55, Z)) }, { 1, v(V3(X, if stiff then 0 else -0.78, Z)) }, { 1.3, v(V3(X, 0, Z)) } },
		lean = { { 0, ride.lean }, { 0.14, V3(0, 0.6, 0) }, { 0.3, V3(0, yaw, 0) }, { 0.44, V3(0.22, yaw, 0) }, { 0.58, V3(0.12, yaw, 0) }, { 0.72, V3(-0.05, yaw, 0) }, { 0.9, V3(0.25, yaw, 0) }, { 1.3, V3(0, yaw, 0) } },
		back = { { 0, ride.back }, { 0.3, V3(0.15, 0, 0) }, { 0.6, V3(0.15, 0, 0) }, { 0.95, V3(0.4, 0, 0) }, { 1.3, Vector3.zero } },
		look = { { 0, ride.look }, { 0.14, V3(0.9, -0.3, 0) }, { 0.5, V3(yaw, -0.4, 0) }, { 0.95, V3(yaw, -0.25, 0) }, { 1.3, V3(yaw, 0.05, 0) } },
		rf = { { 0, ride.rf }, { 0.12, v(V3(0, y + 1.9, -1.6)) }, { 0.3, v(a + V3(-1.75, 0.2, -0.45)) }, { 0.44, v(c + V3(-2, -0.5, -0.45)) }, { 0.58, v(d + V3(-2.3, -1, -0.45)) }, { 0.7, v(V3((d.X + X) / 2 - 1, max(0.7, d.Y * 0.62 - 1), Z - 0.5)) }, { 0.84, v(V3(X - 0.15, 0, Z - 0.48)), hold = true }, { 1.3, v(V3(X - 0.05, 0, Z - 0.45)) } },
		lf = { { 0, ride.lf }, { 0.12, v(V3(1.7, y + 1.8, -1)) }, { 0.3, v(V3(-a.X + 1.7, a.Y + 0.15, a.Z + 0.45)) }, { 0.44, v(V3(-c.X + 1.9, c.Y - 0.55, c.Z + 0.45)) }, { 0.58, v(V3(-d.X + 2.2, d.Y - 1.05, d.Z + 0.45)) }, { 0.7, v(V3(-(d.X + X) / 2 + 0.75, max(0.8, d.Y * 0.62 - 0.9), Z + 0.5)) }, { 0.84, v(V3(-X + 0.1, 0, Z + 0.48)), hold = true }, { 1.3, v(V3(-X, 0, Z + 0.45)) } },
		lt = { { 0, ride.lt }, { 0.3, V3(yaw, 0.1, 0) }, { 1.3, V3(yaw, 0, 0) } },
		rt = { { 0, ride.rt }, { 0.3, V3(-yaw, 0.1, 0) }, { 1.3, V3(-yaw, 0, 0) } },
		lh = { { 0, ride.lh }, { 0.28, V3(0.9, -0.9, 0.4) }, { 0.56, V3(1.2, 0.2, 0.1) }, { 0.72, V3(1.1, 0.45, -0.2) }, { 0.98, V3(0.7, -0.9, -0.6) }, { 1.3, V3(0.3, -1.7, 0) } },
		rh = { { 0, ride.rh }, { 0.28, V3(0.9, -0.9, 0.4) }, { 0.56, V3(1.2, 0.35, 0.1) }, { 0.72, V3(1.1, 0.55, -0.2) }, { 0.98, V3(0.7, -0.9, -0.6) }, { 1.3, V3(0.3, -1.7, 0) } },
	}
	local s = Stance.play(S, t, ride)
	local o: any = { step = true }
	o.lh = { at = Kit.grip(b, -1), n = V3(-0.45, 0.85, 0.1), w = 1 - ease((t - 0.04) / 0.14) }
	o.rh = { at = Kit.grip(b, 1), n = V3(0.45, 0.85, 0.1), w = 1 - ease((t - 0.08) / 0.14) }
	return s, o
end

---------------------------------------------------------------------------
-- Уходит: кивнула, развернулась, разбежалась, упала на брюхо и уехала в снег.
---------------------------------------------------------------------------
function P.nod(o: Kit.Pose, _: number, i: Kit.Info)
	local t = i.own.bid or 0
	local dip = hill(t, 0.45, 0.65, 0.72, 1)
	breathe(o, i.t)
	o.look, o.x, o.roll = -(i.own.side or -1) * 0.8, 0, 0
	neck(o, 0.5 * hill(t, 0, 0.4, 0.9, 1.2), 0.6 - 1.2 * dip)
	o.Crown = V3(-0.14 * dip, 0, -(i.own.side or -1) * 0.14 * dip)
end
function Beast.depart(s: any, dt: number, tools: any): (CFrame, string?, number, boolean)
	local b = s.body
	local look, own, t = b.look, b.own, s.t
	own.bid = t
	local go = t - 1.15
	if go <= 0 then
		return s.at, "nod", 0.25, false
	end
	s.v = min(look.run * (if abs(s.turn) > 0.8 then 0.25 else 0.8), s.v + 30 * dt)
	local curve = clamp(s.turn * 6, -4.2, 4.2) * min(1, go / 0.2) * dt
	s.turn -= curve
	s.at = s.at * A(0, curve, 0) * CF(0, 0, -s.v * dt)
	local dive = clamp((go - 1.15) / 0.85, 0, 1)
	if dive <= 0 then
		return s.at, nil, 0.25, false
	end
	if dive > 0.22 and not s.dug then
		s.dug = true
		tools.puff(s.at.Position, 1.6)
		tools.hear(s.at.Position, "land", 0.8, 0.6)
	elseif dive > 0.72 and s.dug and not s.gone then
		s.gone = true
		tools.blast(s.at.Position)
	end
	return s.at * CF(0, 0.9 * hill(dive, 0, 0.1, 0.12, 0.24) - 10 * max(0, dive - 0.6) ^ 1.5 * 3.6, 0) * A(0, TAU * 0.6 * dive * dive, 0), "belly", 0.14, dive >= 1
end

return Beast :: Kit.Look
