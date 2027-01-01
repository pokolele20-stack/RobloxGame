--!strict
-- Сладкий тапир, он же баку. Характер: соня. Засыпает, где стоит, и всякий раз просыпается так, будто и не спал. Главный миг: втянул хоботом сон, в носу защекотало, и он чихает сахарной ватой; седока подбрасывает, на голову ему садится розовый клок, и он его съедает.
-- Садятся на него, как на пуф: баку лёг и задремал, игрок берётся за вату и плюхается сверху, баку подскакивает спросонья: сперва круп, за ним плечи. Слезают так же мягко: баку ложится, седок съезжает с бока.
-- Как ходят тапиры на самом деле: спина горбом, голова низко, хобот всё время ищет; шаг в четыре такта, лапы ставит мягко. Бегает неожиданно быстро: короткие ноги частят, шея вытянута вперёд, круп подбрасывает выше плеч.
-- Числа в мерках и радианах модели (assets/models/candy_baku.json), что значит каждое, сказано в Kit.
local Fx = require(script.Parent.Parent.Fx)
local Kit = require(script.Parent.Kit)
local Make = require(script.Parent.Parent.Make)
local Saddle = require(script.Parent.Saddle)
local Sound = require(script.Parent.Parent.Sound)
local Stance = require(script.Parent.Parent.Stance)
local V3, CF, A = Vector3.new, CFrame.new, CFrame.Angles
local sin, cos, pi, max, min, abs, clamp = math.sin, math.cos, math.pi, math.max, math.min, math.abs, math.clamp
local wave, hill, keys, ease = Kit.wave, Kit.hill, Kit.keys, Kit.ease
local TAU = pi * 2

local Beast: any = {
	firm = true, height = 9, run = 34, touch = 0.53, toe = 0.2, tread = 0.2, peel = 0.3, fidget = true, close = 0.95, bye = true, nose = 6.2, zoom = 17, bounce = 16, start = 0.7, turn = 0.95, pin = true, spring = 1.05, loft = 0.14, bow = 0.3, room = 12,
	seat = V3(0, 3.98, 1.35), grip = { V3(0.55, 5, 0.42), V3(0.5, 4.75, 0.72) }, wide = 1.9, hang = V3(1.75, -1.3, -0.45),
	pad = { { -0.3, 4.1, 1.05, 0.5 }, { 0, 4.15, 1.05, 0.5 }, { 0.3, 4.1, 1.05, 0.5 }, { -0.3, 3.9, 1.2, 0 }, { 0, 4, 1.2, 0 }, { 0.3, 3.9, 1.2, 0 }, { -0.3, 3.92, 1.4, 0 }, { 0, 3.94, 1.4, 0 }, { 0.3, 3.92, 1.4, 0 }, { -0.3, 3.9, 1.6, 0 }, { 0, 3.88, 1.6, 0 }, { 0.3, 3.9, 1.6, 0 }, { -0.3, 3.53, 1.8, 0 }, { 0, 3.72, 1.8, 0 }, { 0.3, 3.53, 1.8, 0 } },
	legs = { LegFL = { tip = 0.85, heel = 0.1 }, LegFR = { tip = 0.85, heel = 0.1 }, LegBL = { tip = 1.1, heel = 0 }, LegBR = { tip = 1.1, heel = 0 } },
	gaits = {
		{ name = "walk", gait = { from = 0, rate = function(v) return 0.8 + 0.12 * v end, duty = 0.62, high = { F = 0.5, B = 0.42 }, curl = { F = 0.75, B = 0.5 }, off = { LegBL = 0, LegFL = 0.24, LegBR = 0.5, LegFR = 0.74 }, hit = 0.25 } },
		{ name = "trot", gait = { from = 9, rate = function(v) return 1.5 + 0.062 * v end, duty = 0.42, high = { F = 0.75, B = 0.6 }, curl = { F = 0.95, B = 0.65 }, off = { LegFL = 0, LegBR = 0.03, LegFR = 0.5, LegBL = 0.53 }, hit = 0.4 } },
		{ name = "gallop", gait = { from = 18, rate = function(v) return 1.7 + 0.034 * v end, duty = 0.29, high = { F = 0.95, B = 0.85 }, curl = { F = 1.25, B = 0.8 }, off = { LegBL = 0, LegBR = 0.1, LegFL = 0.43, LegFR = 0.54 }, hit = 0.7 } },
	},
	stride = {
		walk = { B = { roll0 = 0.45, flat = 0.598, from = 0.152, sl = 0.415, ext = 0.921, swing = { { -0.1, V3(0.862, -0.79, 1.82) }, { 0, V3(0.739, -1.28, 1.93) }, { 0.235, V3(1.16, -0.688, 1.87) }, { 0.486, V3(1.11, -0.757, 1.25) }, { 0.82, V3(-0.02, -1.42, 0.385) }, { 0.91, V3(-1.16, -1.57, -0.527) }, { 1, V3(0.45, -1.31, -9.72e-05) }, { 1.1, V3(-1.17, -1.6, -0.242) } } }, F = { roll0 = 0.297, flat = 0.56, from = 0.153, sl = 0.201, ext = 0.92, swing = { { -0.1, V3(0.996, -1.17, 1.46) }, { 0, V3(1.25, -1.54, 1.33) }, { 0.25, V3(1.59, -1.28, 1.34) }, { 0.375, V3(1.65, -1.14, 1.29) }, { 0.746, V3(0.515, -1.51, 0.342) }, { 0.91, V3(-0.632, -1.22, -0.7) }, { 1, V3(0.297, -1.69, -0.0915) }, { 1.1, V3(-0.635, -1.18, -0.432) } } } },
		trot = { B = { roll0 = 0.449, flat = 0.6, from = 0.15, sl = 0.101, ext = 0.921, swing = { { -0.1, V3(0.751, -0.927, 1.93) }, { 0, V3(0.807, -1.23, 1.96) }, { 0.134, V3(1.28, -0.891, 1.96) }, { 0.521, V3(1.57, -0.809, 1.15) }, { 0.82, V3(0.783, -1.15, 0.501) }, { 0.91, V3(0.317, -0.874, -0.0499) }, { 1, V3(0.449, -1.34, 2.99e-05) }, { 1.1, V3(0.307, -0.808, 0.6) } } }, F = { roll0 = 0.205, flat = 0.55, from = 0.15, sl = 0.0431, ext = 0.952, swing = { { -0.1, V3(0.218, -0.88, 1.58) }, { 0, V3(1.05, -1.52, 1.46) }, { 0.277, V3(1.53, -1.04, 1.48) }, { 0.559, V3(1.02, -1.1, 0.602) }, { 0.701, V3(0.718, -1.21, 0.384) }, { 0.91, V3(0.196, -0.988, 0.142) }, { 1, V3(0.205, -1.74, -0.171) }, { 1.1, V3(0.191, -0.904, 0.78) } } } },
		gallop = { B = { roll0 = 0.279, flat = 0.6, from = 0.15, sl = 0.0861, ext = 0.921, swing = { { -0.1, V3(-0.435, -0.764, 2.09) }, { 0, V3(0.785, -0.885, 2.14) }, { 0.19, V3(1.02, -0.581, 2.11) }, { 0.574, V3(0.499, -1.09, 1.54) }, { 0.785, V3(0.039, -1.7, 0.706) }, { 0.91, V3(-1.47, -1.61, -0.564) }, { 1, V3(0.279, -1.44, 2.97e-05) }, { 1.1, V3(-1.48, -1.43, 0.909) } } }, F = { roll0 = 0.0278, flat = 0.6, from = 0.15, sl = -0.0537, ext = 0.94, swing = { { -0.1, V3(-1.42, -1.52, 0.802) }, { 0, V3(0.872, -1.46, 1.48) }, { 0.438, V3(1.51, -1.09, 1.32) }, { 0.646, V3(0.651, -1.45, 0.555) }, { 0.82, V3(-0.129, -1.57, 0.0811) }, { 0.91, V3(-1.2, -1.54, -0.539) }, { 1, V3(0.0278, -1.93, -0.246) }, { 1.1, V3(-1.2, -1.59, 0.794) } } } },
	},
	soft = {
		Mane = { 2.6, 0.3, 0.16 }, EarL = { 2.6, 0.3, 0.4 }, EarR = { 2.5, 0.3, 0.4 }, Tail = { 2.2, 0.4, 0.25 }, Tail2 = { 1.9, 0.34, 0.35 }, Tail3 = { 1.7, 0.3, 0.45 },
		Trunk = { 3, 0.5, 0.1 }, Trunk2 = { 2.8, 0.45, 0.14 }, Trunk3 = { 2.6, 0.4, 0.18 }, Trunk4 = { 2.6, 0.4, 0.18 }, Trunk5 = { 2.6, 0.4, 0.18 },
	},
	poses = {},
}
local P = Beast.poses

-- Хобот: lift поднимает всю дугу, open разматывает кольцо на конце, sway качает вбок, волна бежит к кончику.
local function trunk(o: Kit.Pose, lift: number, open: number, sway: number, t: number)
	o.Trunk = V3(0.55 * lift + 0.03 * sin(t * 1.3), 0.4 * sway * sin(t), 0)
	o.Trunk2 = V3(0.45 * lift + 0.04 * sin(t * 1.3 - 0.6), 0.5 * sway * sin(t - 0.6), 0)
	o.Trunk3 = V3(0.2 * lift - 0.35 * open + 0.05 * sin(t * 1.3 - 1.2), 0.5 * sway * sin(t - 1.2), 0)
	o.Trunk4 = V3(-1.1 * open + 0.07 * sin(t * 1.3 - 1.8), 0.4 * sway * sin(t - 1.8), 0)
	o.Trunk5 = V3(-1.5 * open + 0.09 * sin(t * 1.3 - 2.4), 0.3 * sway * sin(t - 2.4), 0)
end
-- Хвост: облако откинуто назад, иначе оно закрывает седока от камеры. down насколько опущено.
local function tail(o: Kit.Pose, down: number, sway: number, t: number)
	o.Tail = V3(0.1 * down + 0.03 * sin(t * 1.3), 0.5 * sway * sin(t), 0)
	o.Tail2 = V3(0.85 * down + 0.05 * sin(t * 1.3 - 0.8), 0.8 * sway * sin(t - 0.8), 0)
	o.Tail3 = V3(0.4 * down + 0.08 * sin(t * 1.3 - 1.6), sway * sin(t - 1.6), 0)
end
local function ears(o: Kit.Pose, out: number, back: number) -- out оттопырены, back прижаты
	o.EarL, o.EarR = V3(0, -out, -back), V3(0, out, back)
end

-- Наклон вокруг точки c: она остаётся на месте, остальное качается. Ось корпуса в Chest.
local AXIS, RUMP = V3(0, 3.11, 0.17), V3(0, 2.7, 1.3)
local function pivot(o: Kit.Pose, a: number, c: Vector3)
	local p = c - AXIS
	o.pitch += a
	o.y += p.Y - (p.Y * cos(a) - p.Z * sin(a))
	o.z = (o.z or 0) + p.Z - (p.Y * sin(a) + p.Z * cos(a))
end

-- Стоит: дышит глубоко и медленно, покачивается, хобот ищет.
local function rest(o: Kit.Pose, _: number, i: Kit.Info)
	local t = i.t
	local breath, lean = sin(t * 1.5), sin(t * 0.55)
	o.x, o.y, o.roll = 0.08 * lean, -0.14 + 0.035 * breath, -0.022 * lean
	o.arch, o.pitch, o.swell = 0.02 * breath, 0.008 * sin(t * 0.6), 0.04 + 0.05 * breath
	o.neck, o.nose = -0.06 + 0.03 * breath, -0.03 + 0.03 * sin(t * 0.7)
	o.look, o.tilt = 0.18 * sin(t * 0.47) + 0.08 * sin(t * 1.1 + 1), 0.05 * sin(t * 0.6 + 2)
	o.jaw = 0.05
	trunk(o, 0.15, 0, 0.35, t * 1.1)
	tail(o, 1, 0.28, t * 1.2)
	ears(o, 0.1 + 0.35 * max(0, sin(t * 0.83)) ^ 10 * sin(t * 19), 0)
	o.Mane = V3(0.03 * breath, 0, 0.02 * lean)
end
-- Круг 14 с: клюёт носом и засыпает стоя, вскидывается и делает вид, что сторожил; зевает, задрав хобот; встряхивается всей ватой.
local WAKE = 5.2
function P.idle(o: Kit.Pose, p: number, i: Kit.Info)
	rest(o, p, i)
	local t = (i.t + 13.4) % 14
	local nap = hill(t, 0.8, 3, WAKE, WAKE + 0.2)
	local nod = nap * (0.5 + 0.5 * sin((t - 3) * 2.9)) ^ 3
	local start, guard = hill(t, WAKE, WAKE + 0.12, WAKE + 0.2, WAKE + 0.75), hill(t, WAKE + 0.1, WAKE + 0.4, 7, 7.5)
	local yawn, shake = hill(t, 8.2, 9, 9.9, 10.5), hill(t, 11.6, 11.8, 12.5, 12.9)
	local q = (t - 11.6) * TAU * 3
	o.neck += -0.3 * nap - 0.1 * nod + 0.24 * start + 0.06 * guard + 0.12 * yawn - 0.06 * shake
	o.nose += -0.18 * nap - 0.08 * nod + 0.16 * start + 0.34 * yawn
	o.y += -0.1 * nap + 0.14 * start - 0.1 * yawn - 0.08 * shake
	o.pitch += -0.02 * nap + 0.04 * start + 0.03 * yawn
	o.look = o.look * (1 - max(nap, yawn)) + 0.55 * guard * sin((t - WAKE) * 4.2)
	o.tilt = o.tilt * (1 - nap) + 0.1 * nap + 0.3 * shake * sin(q)
	o.twist, o.roll = 0.1 * shake * sin(q - 0.8), o.roll + 0.05 * shake * sin(q - 1.5)
	o.jaw += 0.7 * yawn + 0.12 * nap
	trunk(o, 0.15 - 0.25 * nap + 0.9 * start + 1.5 * yawn, 0.25 * nap + 0.35 * yawn, 0.35 * (1 - max(nap, yawn)) + 0.5 * shake, t * 1.1 + (if shake > 0 then q * 0.5 else 0))
	tail(o, 1 - 0.3 * start, 0.28 * (1 - nap), t * 1.2)
	ears(o, -0.2 * nap + 0.75 * start + 0.3 * guard, 0.15 * yawn)
	o.EarL += V3(0, 0, 0.5 * shake * sin(q - 0.6))
	o.EarR += V3(0, 0, 0.5 * shake * sin(q - 0.6))
	o.Mane = V3(0.03 * sin(t * 1.5) - 0.1 * start, 0, 0.16 * shake * sin(q - 1))
end
function P.walk(o: Kit.Pose, p: number, i: Kit.Info)
	o.y = -0.16 + 0.04 * wave(p, 0.1, 2)
	o.pitch, o.roll = 0.014 * wave(p, 0.2, 2), 0.05 * wave(p, 0.05)
	o.x, o.bend = -0.07 * wave(p, 0.05), 0.05 * wave(p, 0.28)
	o.twist, o.arch = 0.05 * wave(p, 0.28), 0.03 + 0.015 * wave(p, 0.4, 2)
	o.BL, o.BR, o.FL, o.FR = V3(0, 0, 1.2), V3(0, 0, 1.2), V3(0, 0, 1.28), V3(0, 0, 1.28)
	o.neck, o.nose = -0.16 + 0.05 * wave(p, 0.36, 2), -0.06 + 0.03 * wave(p, 0.42, 2)
	o.look, o.tilt = 0.06 * sin(i.t * 1.2), 0.04 * wave(p, 0.1)
	trunk(o, 0.2, 0, 0.45, TAU * p)
	tail(o, 1, 0.3, TAU * p - 1)
	ears(o, 0.12 + 0.12 * wave(p, 0.45, 2), 0.05)
end
-- Проснулся: бежит мелко и упруго, вата подпрыгивает, уши хлопают.
function P.trot(o: Kit.Pose, p: number, i: Kit.Info)
	o.y = -0.25 + 0.08 * wave(p, 0.42, 2)
	o.pitch, o.roll = -0.01 + 0.02 * wave(p, 0.28, 2), 0.04 * wave(p, 0.2)
	o.BL, o.BR, o.FL, o.FR = V3(0, 0, 1.26), V3(0, 0, 1.26), V3(0, 0, 1.18), V3(0, 0, 1.18)
	o.bend, o.arch = 0.04 * wave(p, 0.25), 0.03 + 0.02 * wave(p, 0.4, 2)
	o.neck, o.nose = -0.1 + 0.05 * wave(p, 0.52, 2), 0.02 + 0.03 * wave(p, 0.6, 2)
	o.tilt = 0.03 * wave(p, 0.3)
	trunk(o, 0.45 + 0.1 * wave(p, 0.6, 2), 0, 0.3, TAU * p)
	tail(o, 1 + 0.12 * wave(p, 0.6, 2), 0.22, TAU * p)
	ears(o, 0.3 + 0.3 * wave(p, 0.5, 2), 0.05)
	local _ = i
end
-- Галоп: шея вытянута, хобот трубой вперёд, круп подбрасывает, уши парусом.
function P.gallop(o: Kit.Pose, p: number, i: Kit.Info)
	local on = 0.8 + 0.2 * clamp((i.speed - 18) / 16, 0, 1)
	local turn = min(abs(i.turn), 2)
	o.y = -0.19 - 0.05 * turn + on * 0.18 * wave(p, 0.78)
	o.z = -0.08 * wave(p, 0.35)
	o.pitch = on * 0.125 * wave(p, 0.3) - 0.01 + 0.02 * turn
	o.arch = 0.02 + on * 0.15 * wave(p, 0.9)
	o.roll = 0.03 * wave(p, 0.06)
	o.BL, o.BR, o.FL, o.FR = V3(0, 0, 1.2), V3(0, 0, 1.2), V3(0, 0, 1.01), V3(0, 0, 1.01)
	o.neck = -0.12 - on * 0.14 * wave(p, 0.3)
	o.nose, o.jaw = 0.08 - on * 0.05 * wave(p, 0.35), 0.16 + 0.05 * wave(p, 0.1)
	o.tilt = 0.03 * wave(p, 0.12)
	trunk(o, 0.72 + 0.28 * wave(p, 0.5), 0.15, 0.12, TAU * p)
	tail(o, 1.1 + 0.16 * wave(p, 0.62), 0.12, TAU * p)
	ears(o, 0.5 + 0.35 * wave(p, 0.55), 0.1)
end

-- Прыжок: own.leap от толчка (0) до земли (1). Пухлый мячик: оттолкнулся всеми, в воздухе раскинулся и хлопает ушами, на снег садится мягко, на передние.
local FRONT = { { 0, V3(0, 0.5, -0.1) }, { 0.22, V3(0.1, 0.95, -0.55) }, { 0.5, V3(0.25, 0.75, -0.9) }, { 0.8, V3(0.05, 0.4, -0.7) }, { 1, V3(0, 0.12, -0.5) } }
local BACK = { { 0, V3(0, 0, 0.55) }, { 0.2, V3(0, 0.25, 0.95) }, { 0.5, V3(0.2, 0.8, 0.75) }, { 0.8, V3(0, 0.6, 0) }, { 1, V3(0, 0.2, -0.35) } }
function P.air(o: Kit.Pose, _: number, i: Kit.Info)
	local u = i.own.leap or 0.5
	local fast = clamp(i.speed / Beast.run, 0, 1)
	o.fFL, o.fFR, o.fBL, o.fBR = 1, 1, 1, 1
	o.FL, o.FR = keys(FRONT, u + 0.02), keys(FRONT, u - 0.04)
	o.BL, o.BR = keys(BACK, u), keys(BACK, u - 0.05)
	o.cFL = keys({ { 0, 0.6 }, { 0.22, 1.3 }, { 0.5, 0.75 }, { 0.8, 0.4 }, { 1, 0.1 } }, u)
	o.cFR = o.cFL
	o.cBL = keys({ { 0, 0.6 }, { 0.2, 0.9 }, { 0.5, 1 }, { 0.8, 0.5 }, { 1, 0 } }, u)
	o.cBR = o.cBL
	o.pitch = keys({ { 0, 0.14 - 0.14 * fast }, { 0.2, 0.18 - 0.06 * fast }, { 0.55, 0.02 }, { 0.8, -0.14 }, { 1, -0.08 } }, u)
	o.arch = keys({ { 0, -0.05 }, { 0.4, -0.12 }, { 0.8, 0.08 }, { 1, 0.1 } }, u)
	o.y = keys({ { 0, -0.3 + 0.08 * fast }, { 0.2, -0.1 }, { 0.6, 0 }, { 1, -0.1 } }, u)
	o.neck, o.nose, o.jaw = keys({ { 0, 0 }, { 0.3, 0.14 }, { 0.65, 0 }, { 1, -0.18 } }, u), keys({ { 0, 0.04 }, { 0.3, 0.12 }, { 1, -0.06 } }, u), 0.3
	trunk(o, keys({ { 0, 0.3 }, { 0.35, 1.3 }, { 0.7, 0.9 }, { 1, 0.3 } }, u), 0.2, 0.1, i.t * 6)
	tail(o, keys({ { 0, 1.15 }, { 0.5, 0.8 }, { 1, 0.45 } }, u), 0.12, i.t * 5)
	ears(o, 0.5 + 0.6 * sin(u * 19), 0)
	o.Mane = V3(keys({ { 0, 0.08 }, { 0.5, -0.08 }, { 1, -0.16 } }, u), 0, 0)
end
function P.land(o: Kit.Pose, p: number, i: Kit.Info)
	rest(o, p, i)
	o.y -= 0.4
	o.FL, o.FR, o.BL, o.BR = V3(0.12, 0, -0.15), V3(0.12, 0, -0.15), V3(0.1, 0, 0), V3(0.1, 0, 0)
	o.neck -= 0.12
	o.Mane = V3(0.14, 0, 0)
	ears(o, -0.2, 0.1)
end

-- Лёг и задремал: own.hind и own.fore от 0 (лежит) до 1 (стоит): встаёт крупом вперёд. own.jolt вскинулся спросонья, own.flop ватой вниз от чужого веса. Хвост и голова отходят от игрока.
local DEEP, SPAN = 1.58, 2.35
function P.lie(o: Kit.Pose, p: number, i: Kit.Info)
	local own = i.own
	local side = own.near or -1
	local hind, fore = own.hind or 0, own.fore or 0
	local jolt, flop, doze = own.jolt or 0, own.flop or 0, own.doze or 0
	rest(o, p, i)
	local low = DEEP * (1 - (hind + fore) / 2)
	o.x, o.roll = 0, 0
	o.y += -low - 0.1 * flop + 0.12 * jolt
	o.pitch = -DEEP * (hind - fore) / SPAN * 0.9 - 0.04 * flop
	o.arch = 0.05 * (1 - hind)
	local f, h = 1 - fore, 1 - hind
	local tuck: number = own.tuck or 0
	local ahead, under = max(f, tuck), max(h, tuck) -- лапы идут вперёд раньше, чем опустится тело: иначе колено уходит под снег
	o.FL, o.FR = V3(0.3, 0, -0.9) * ahead, V3(0.3, 0, -0.8) * ahead
	o.BL, o.BR = V3(0.35, 0, -0.75) * under, V3(0.35, 0, -0.6) * under
	o.neck = o.neck * (1 - doze) + 0.14 * f - 0.3 * doze * f + 0.28 * jolt
	o.nose = o.nose * (1 - doze) - 0.05 * doze + 0.22 * jolt
	o.look = (o.look * 0.4 + (own.glance or 0)) * (1 - doze)
	o.tilt = -side * 0.12 * doze
	o.jaw = 0.05 + 0.2 * jolt
	trunk(o, 1 * f + 0.15 * fore + 0.9 * jolt, 0.1, 0.2, i.t)
	o.Trunk5 += V3(0.12 * doze * sin(i.t * 4), 0, 0)
	local away = own.shy or 0
	o.Tail = V3(0.05 + 0.25 * f, -away * 0.95 + 0.05 * sin(i.t * 1.3), 0)
	o.Tail2 = V3(0.7, -away * 0.5 + 0.08 * sin(i.t * 1.3 - 0.8), 0)
	o.Tail3 = V3(0.35, -away * 0.25 + 0.1 * sin(i.t * 1.3 - 1.6), 0)
	ears(o, 0.1 - 0.25 * doze + 0.8 * jolt, 0)
	o.Mane = V3(-0.14 * flop - 0.1 * jolt, 0, 0)
end

-- Трюк, 5 с. own.trick от 0 до 1. Учуял сон: звезда кружит над снегом, хобот ловит её и втягивает. Щекочет: «а…», «а-а…» всё выше на задних, вата дыбом, замер. Чих: голова и хобот хлещут вперёд, облако ваты со звёздами, самого отбрасывает назад. Мотает головой, подбирается на место, оборачивается на седока и клянчит хоботом вату.
local LONG = 5
local CATCH, AH, AHH, CHOO, LANDS, BACKS = 0.85, 1.05, 1.72, 2.55, 2.95, 3.5
local KICK = 0.85 -- на сколько отбрасывает, мерки модели
local function shoved(t: number): number -- насколько отброшен назад
	return KICK * (ease((t - CHOO - 0.03) / (LANDS - CHOO)) - ease((t - BACKS) / 0.5))
end
function P.trick(o: Kit.Pose, p: number, i: Kit.Info)
	local t = (i.own.trick or 0) * LONG
	rest(o, p, i)
	local on = hill(t, 0, 0.25, LONG - 0.35, LONG)
	local calm = 1 - on
	local hunt = hill(t, 0.05, 0.35, CATCH - 0.08, CATCH + 0.12)
	local gulp = hill(t, CATCH - 0.06, CATCH + 0.04, CATCH + 0.06, CATCH + 0.22)
	local one, two = hill(t, AH, AH + 0.4, AH + 0.42, AHH + 0.05), hill(t, AHH, CHOO - 0.28, CHOO - 0.1, CHOO + 0.14)
	local blow = hill(t, CHOO - 0.02, CHOO + 0.07, CHOO + 0.3, CHOO + 0.62)
	local shake = hill(t, LANDS + 0.1, LANDS + 0.25, BACKS - 0.1, BACKS + 0.12)
	local beg = hill(t, BACKS + 0.12, BACKS + 0.45, 4.5, 4.85) -- клянчит
	local side = i.own.view or 1
	local quiver = two * sin(t * 46)
	local q = (t - LANDS) * TAU * 3.1
	local up = 0.45 * one + two -- набирает воздух
	local back = shoved(t)
	local fly = if t > CHOO + 0.03 and t < LANDS then (t - CHOO - 0.03) / (LANDS - CHOO - 0.03) else 0
	o.x, o.roll = o.x * calm, o.roll * calm + 0.05 * shake * sin(q - 1.4)
	o.y += 0.05 * one - 0.22 * two + 0.62 * hill(fly, 0, 0.48, 0.5, 1) - 0.3 * hill(t, LANDS - 0.02, LANDS + 0.1, LANDS + 0.12, LANDS + 0.42) - 0.1 * shake + 0.01 * quiver
	o.z = 0.1 * up + back
	o.pitch -= 0.2 * blow * (if t < LANDS then 1 - fly else 0) + 0.16 * hill(fly, 0, 0.3, 0.6, 1)
	pivot(o, 0.1 * one + 0.34 * two, RUMP) -- оседает на круп, передние отрываются
	o.arch += -0.05 * up + 0.14 * blow
	o.swell += 0.12 * one + 0.3 * two - 0.1 * blow
	o.neck = o.neck * calm + 0.1 * hunt + 0.1 * one + 0.26 * two - 0.5 * blow - 0.06 * shake + 0.12 * beg
	o.nose = o.nose * calm + 0.12 * hunt + 0.16 * one + 0.34 * two - 0.3 * blow + 0.2 * beg + 0.04 * beg * sin(t * 9) + 0.02 * quiver
	local chase = (t - 0.1) * 7.5
	o.look = o.look * calm + 0.16 * hunt * sin(chase - 0.5) + 0.1 * shake * sin(q + 0.4) + 0.75 * side * beg
	o.tilt = o.tilt * calm + 0.32 * shake * sin(q) - 0.14 * side * beg
	o.twist = 0.1 * shake * sin(q - 0.8)
	o.jaw = 0.05 + 0.3 * one + 0.75 * two + 0.35 * blow + 0.2 * beg
	-- Хобот: тянется за звездой, глотает, на вдохе задран и дрожит, в чихе бьёт вперёд размотанный.
	local lift = 0.15 * calm + 0.85 * hunt + 0.5 * gulp + 0.75 * one + 1.75 * two + 0.55 * blow + 0.25 * shake + (1.35 + 0.25 * sin(t * 9)) * beg
	local open = 0.85 * hunt * (1 - gulp) + 0.25 * two + 0.95 * blow + 0.3 * beg
	trunk(o, lift, open, 0.35 * calm + 0.55 * shake, if shake > 0 then q * 0.5 else t * 1.1)
	o.Trunk += V3(0.03 * quiver, 0.3 * hunt * sin(chase), 0)
	o.Trunk2 += V3(0.05 * quiver, 0.3 * hunt * sin(chase - 0.4), 0)
	o.Trunk3 += V3(0.07 * quiver, 0.25 * hunt * sin(chase - 0.8), 0)
	tail(o, 1 - 0.25 * two + 0.35 * blow, 0.28 * calm + 0.3 * shake, if shake > 0 then q * 0.5 else t * 1.2)
	ears(o, 0.1 + 0.3 * hunt + 0.3 * one + 0.6 * two - 0.5 * blow + 0.35 * beg, 0.25 * blow)
	o.EarL += V3(0, 0, 0.5 * shake * sin(q - 0.6))
	o.EarR += V3(0, 0, 0.5 * shake * sin(q - 0.6))
	o.Mane = V3(-0.1 * up + 0.3 * blow, 0, 0.16 * shake * sin(q - 1))
	if two > 0.35 and t < CHOO + 0.03 then
		o.fFL, o.fFR = 1, 1
		o.FL, o.FR = V3(0.1, 0.25, 0.1) * two, V3(0.1, 0.12, 0.2) * two
		o.cFL, o.cFR = 0.5 * two, 0.4 * two
	elseif fly > 0 then -- все четыре в воздухе
		o.fFL, o.fFR, o.fBL, o.fBR = 1, 1, 1, 1
		local tuck = hill(fly, 0, 0.4, 0.5, 1)
		o.FL, o.FR = V3(0.12, 0.35 * tuck, -0.35 * tuck), V3(0.12, 0.3 * tuck, -0.25 * tuck)
		o.BL, o.BR = V3(0.12, 0.3 * tuck, 0.3 * tuck), V3(0.12, 0.35 * tuck, 0.4 * tuck)
		o.cFL, o.cFR, o.cBL, o.cBR = 0.7 * tuck, 0.6 * tuck, 0.5 * tuck, 0.5 * tuck
	elseif t >= LANDS and t < BACKS + 0.1 then
		o.FL, o.FR, o.BL, o.BR = V3(0, 0, KICK), V3(0, 0, KICK), V3(0, 0, KICK), V3(0, 0, KICK)
	end
end
Beast.trick = { long = LONG, sound = CHOO / LONG, event = "big" }

local PINK, ROSE, BLUE, SUN, GOLD = Color3.fromHex("FFD0E6"), Color3.fromHex("FF9CCB"), Color3.fromHex("C4EAFF"), Color3.fromHex("FFF3A8"), Color3.fromHex("FFD34A")
local FLUFF: Make.Burst = { color = PINK, color2 = ROSE, size = 1.1, life = 0.7, speed = 6, smoke = true, spread = 80, gravity = 3 }
local GUST: Make.Burst = { color = PINK, color2 = BLUE, size = 3.4, life = 1.1, speed = 24, smoke = true, spread = 26, gravity = 6, drag = 2 }
local STARS: Make.Burst = { color = SUN, color2 = GOLD, size = 0.5, life = 1.1, speed = 26, spread = 34, gravity = 26, glow = 1 }
local TWINKLE: Make.Burst = { color = SUN, color2 = GOLD, size = 0.35, life = 0.6, speed = 4, spread = 180, gravity = 0, glow = 1 }
local function tip(b: Kit.Body): CFrame -- кончик хобота
	return Kit.bone(b, "Trunk5") * CF((V3(0, 3.35, -4.72) - b.homes.Trunk5 / b.s) * b.s)
end
-- Клок ваты: три кома.
local TUFT: { any } = { { V3(0, 0, 0), V3(1.2, 0.95, 1.1), PINK }, { V3(0.45, 0.12, 0.25), V3(0.8, 0.7, 0.75), ROSE }, { V3(-0.4, 0.2, -0.2), V3(0.75, 0.65, 0.7), PINK } }
local function tuft(one: any, tools: any, key: string, at: CFrame, size: number)
	for n, q in TUFT do
		if size < 0.04 then
			tools.bare(one, key .. n)
		else
			tools.lump(one, key .. n, q[2] * size, at * CF(q[1] * size), q[3])
		end
	end
end
function Beast.stunt(one: any, u: number, s: Stance.Spec, hands: any, _: number, tools: any)
	local t, b = u * LONG, one.body
	local base: CFrame = one.at
	local size = b.s
	-- Седок: следит за звездой; тянется вбок глянуть, что там; понял, загородился; подбросило, руки вверх; на голове клок: снял, откусил дважды, стряхнул крошки.
	local hunt, peek = hill(t, 0.15, 0.45, CATCH, CATCH + 0.2), hill(t, AH, AH + 0.3, AHH, AHH + 0.2)
	local dread = hill(t, AHH + 0.1, AHH + 0.5, CHOO - 0.02, CHOO + 0.08)
	local flung = hill(t, CHOO + 0.04, CHOO + 0.16, LANDS - 0.06, LANDS + 0.14)
	local thud = hill(t, LANDS, LANDS + 0.12, LANDS + 0.15, LANDS + 0.5)
	local take, eat = hill(t, 3.3, 3.5, 3.58, 3.85), hill(t, 3.58, 3.85, 4.5, 4.75)
	local chew = eat * sin(t * 21)
	local chase = (t - 0.1) * 7.5
	s.back += V3(-0.05 * hunt + 0.2 * peek - 0.2 * dread - 0.16 * flung + 0.4 * thud, 0.25 * peek, 0.14 * peek)
	s.look += V3(0.22 * hunt * sin(chase - 0.9) + 0.25 * peek, 0.16 * hunt - 0.1 * peek + 0.1 * dread + 0.2 * flung - 0.25 * thud - 0.12 * take - 0.06 * eat + 0.03 * chew, 0.1 * peek)
	s.lf += V3(0.35 * flung, 0.3 * flung, 0)
	s.rf += V3(0.35 * flung, 0.3 * flung, 0)
	hands.lh, hands.rh = { free = max(0.96 * dread, flung) }, { free = max(0.96 * dread, flung, take, eat) }
	s.lh = s.lh:Lerp(V3(-0.15, 0.95, -0.75), dread):Lerp(V3(1.05, 1.35, -0.3), flung)
	s.rh = s.rh:Lerp(V3(-0.2, 0.85, -0.7), dread):Lerp(V3(1.15, 1.25, -0.15), flung):Lerp(V3(-0.25, 1.75, -0.35), take):Lerp(V3(-0.42, 0.5 + 0.04 * chew, -0.85), eat)
	Saddle.rest(one, s, 0.55 * hill(t, CHOO + 0.08, CHOO + 0.3, CHOO + 0.3, LANDS + 0.22))
	-- Звезда кружит, сужая круги, и ныряет в хобот.
	local star = clamp((t - 0.02) / (CATCH - 0.02), 0, 1)
	if star < 1 then
		local nose = tip(b).Position
		local wide = 1.5 * (1 - star) * size
		local free = V3(wide * sin(chase), (6.9 + 0.4 * sin(t * 9)) * size, -7 * size + 0.6 * wide * cos(chase))
		local at = base * CF(free:Lerp(nose, ease((star - 0.45) / 0.55)))
		local full = 0.75 * size * ease(t / 0.15) * (1 - 0.6 * ease((star - 0.8) / 0.2))
		for n = 0, 1 do -- две пластинки крестом: читается звездой с любой стороны
			tools.lump(one, "star" .. n, V3(full, full, 0.35 * full), at * A(0, t * 5, 0) * A(0, 0, n * pi / 4), if n == 0 then SUN else GOLD).Material = Enum.Material.Neon
		end
	else
		tools.bare(one, "star0")
		tools.bare(one, "star1")
	end
	-- Клочья чиха летят вперёд и тают.
	for n = 1, 10 do
		local w = (t - CHOO - 0.02 - 0.018 * n) / (0.75 + 0.05 * (n % 4))
		local key = "puff" .. n
		if w > 0 and w < 1 then
			local way, r = n * 2.4, 0.3 + 0.7 * ((n * 0.37) % 1)
			local out = 1 - (1 - w) ^ 2.2
			local from = V3(0, 3.6, -6.4 + KICK) * size
			local at = from + V3(2.9 * r * sin(way) * out, 2.3 * r * cos(way) * out + 1.3 * out - 3 * w * w, -(4.5 + 5 * r) * out) * size
			local big = (0.9 + 0.7 * r) * size * min(1, 0.35 + 4 * w) * (1 - ease((w - 0.6) / 0.4))
			tools.lump(one, key, V3(big, 0.85 * big, big) * 1.1, base * CF(at) * A(way + 2 * w, way, 0), if n % 3 == 0 then BLUE elseif n % 3 == 1 then PINK else ROSE)
		else
			tools.bare(one, key)
		end
	end
	local own = b.own
	if u < 0.03 then
		own.lit = 0
	end
	local n = 0
	local function on(second: number, run: () -> ())
		n += 1
		if t >= second and own.lit == n - 1 then
			own.lit = n
			run()
		end
	end
	on(CATCH, function()
		Fx.burst(base * tip(b), 8, TWINKLE)
		tools.hear(base.Position, "snow_shake", 1.9, 0.5)
	end)
	on(AH + 0.05, function()
		Sound.voice(one.look.voice or b.rig.id, "puff", base.Position, 0.8)
	end)
	on(CHOO + 0.02, function()
		local nose = base * CF(0, 3.6 * size, -6.2 * size) * A(-pi / 2 + 0.18, 0, 0)
		Fx.burst(nose, 22, GUST)
		Fx.burst(nose, 26, STARS)
		Kit.hit(b, 2 * size)
		tools.hear(base.Position, "snow_out", 1.25, 1)
	end)
	on(LANDS, function()
		Kit.hit(b, 2.6 * size)
		tools.puff((base * CF(0, 0.2, (KICK - 1.2) * size)).Position, 0.7)
		tools.puff((base * CF(0, 0.2, (KICK + 1.6) * size)).Position, 0.7)
		Fx.burst(base * CF(0, 4.5 * size, 0.6 * size), 10, FLUFF)
		tools.hear(base.Position, "land", 0.95, 0.8)
	end)
end
-- Клок на голове седока: сел сверху, снят рукой, съеден в два укуса.
function Beast.wear(one: any, u: number, tools: any)
	local t, man, k = u * LONG, one.doll.man, one.doll.k
	local head = one.char:FindFirstChild("Head") :: BasePart?
	if not head or t < 2.75 or t > 4.6 then
		tuft(one, tools, "cap", CF(), 0)
		return
	end
	local top: CFrame = man.head * CF(0, head.Size.Y * 0.62, 0)
	local drop = ease((t - 2.75) / 0.36)
	local at = top * CF(0.1, 2.6 * (1 - drop) * k, 0)
	local hand = Stance.hand(one.doll, "R")
	if hand then
		at = at:Lerp(CF((hand * CF(0, -0.25 * k, 0)).Position) * top.Rotation, ease((t - 3.44) / 0.1))
	end
	local left = 1 - 0.38 * ease((t - 3.95) / 0.08) - 0.3 * ease((t - 4.22) / 0.08) - 0.32 * ease((t - 4.46) / 0.08)
	tuft(one, tools, "cap", at, 0.95 * k * ease((t - 2.75) / 0.15) * left)
	local bites = (if t > 3.97 then 1 else 0) + (if t > 4.24 then 1 else 0) + (if t > 4.48 then 1 else 0)
	if bites > (one.body.own.bites or 0) then
		Fx.burst(at, 4, FLUFF)
	end
	one.body.own.bites = bites
end

-- Посадка: баку спит на пузе. Игрок берётся за вату обеими руками, подпрыгивает и плюхается на спину, нога описывает дугу над крупом. Баку просыпается рывком и встаёт: круп, за ним плечи.
local STAND = 0.95 -- где стоит игрок вдоль зверя, studs
local SAT, UP = 0.98, 1.12
local function bedside(one: any): number
	return one.look.wide + 1.5
end
function Beast.berth(one: any): CFrame
	return A(0, -one.side * pi / 2, 0) * CF(-one.side * bedside(one), 0, -STAND)
end
Beast.board = { long = 1.9, root = 0.62, free = 1.5, sat = SAT, weight = 6, pose = function(one: any, t: number): (string?, number)
	local own = one.body.own
	own.near, own.glance = one.side, 0
	own.shy = one.side * hill(t, -0.1, 0.18, 1.2, 1.7)
	own.doze = ease(t / 0.3) * (1 - ease((t - SAT) / 0.1))
	own.flop = hill(t, SAT - 0.05, SAT + 0.06, SAT + 0.1, SAT + 0.4)
	own.jolt = hill(t, SAT + 0.04, SAT + 0.16, SAT + 0.24, SAT + 0.7)
	local down = 1 - ease((t - 0.05) / 0.42)
	own.tuck = if t < 0.5 then 1 else 0
	own.hind, own.fore = max(down, ease((t - UP) / 0.34)), max(down, ease((t - UP - 0.18) / 0.36))
	return if t < 1.72 then "lie" else nil, if t < 0.5 then 0.2 else 0.3
end }
type Trip = { [string]: { any } }
function Beast.climb(one: any, t: number, tools: any): (Stance.Spec, any)
	local b, k, st = one.body, one.doll.k, one.doll.d.stand
	local q = Kit.seat(b)
	local ride = Saddle.sit(one)
	local z, h = q.Z, q.Y
	local y = ride.hip.Y * k
	local X, Z = -bedside(one), STAND
	local function v(x: number, yy: number, zz: number): Vector3
		return V3(x, yy, zz) / k
	end
	local S: Trip = {
		hip = { { 0, v(X, 0, Z) }, { 0.14, v(X + 0.05, -0.1, Z) }, { 0.32, v(X + 0.15, -0.6 * k, Z), hold = true }, { 0.48, v(X * 0.8, 0.25, Z) }, { 0.66, v(X * 0.45, max(0.75, y + 1.2), z + 0.1) }, { 0.82, v(X * 0.1, y + 0.95, z) }, { SAT, v(0, y, z), hold = true }, { 1.2, ride.hip } },
		lean = { { 0, V3(0, -1.57, 0) }, { 0.3, V3(0.16, -1.45, 0) }, { 0.48, V3(0.25, -1.15, 0) }, { 0.66, V3(0.4, -0.55, 0.15) }, { 0.84, V3(0.2, -0.12, 0.05) }, { SAT, V3(-0.05, 0, 0) }, { 1.2, ride.lean } },
		back = { { 0, V3(0.05, 0, 0) }, { 0.3, V3(0.18, 0, 0) }, { 0.55, V3(0.05, 0, 0) }, { 0.8, V3(0.1, 0, 0) }, { SAT + 0.1, V3(0.42, 0, 0), hold = true }, { 1.28, V3(-0.06, 0, 0) }, { 1.5, V3(0.2, 0, 0) }, { 1.9, ride.back } },
		look = { { 0, V3(-1.2, -0.1, 0) }, { 0.3, V3(-0.5, -0.35, 0) }, { 0.66, V3(-0.5, -0.3, 0) }, { SAT, V3(0, -0.3, 0) }, { 1.25, V3(0, 0.2, 0) }, { 1.9, ride.look } },
		lf = { { 0, v(-X + 0.05, 0, Z - 0.42), hold = true }, { 0.4, v(-X + 0.05, 0, Z - 0.42), hold = true }, { 0.56, v(-X * 0.95, 0.75, Z - 0.3) }, { 0.76, v(1.5, max(0.8, h - 0.9), z - 0.1) }, { 0.92, v(ride.lf.X * k + 0.35, h - 0.9 * k, z - 0.4) }, { 1.12, ride.lf } },
		rf = { { 0, v(X - 0.05, 0, Z + 0.42), hold = true }, { 0.37, v(X - 0.05, 0, Z + 0.42), hold = true }, { 0.5, v(X * 0.95, 0.8, Z + 1) }, { 0.62, v(X * 0.5, h + 0.5, z + 1.4) }, { 0.74, v(0.2, h + 0.85, z + 1.2) }, { 0.86, v(1.6, h + 0.2, z + 0.5) }, { 0.98, v(ride.rf.X * k + 0.3, h - 1 * k, z - 0.2) }, { 1.14, ride.rf } },
		lt = { { 0, V3(-1.57, 0, 0) }, { 0.5, V3(-1, 0.3, 0) }, { 0.9, V3(0, 0.5, 0) }, { 1.15, ride.lt } },
		rt = { { 0, V3(1.57, 0, 0) }, { 0.5, V3(1, 0.5, 0) }, { 0.72, V3(0.7, 1, 0) }, { 0.92, V3(0.3, 0.7, 0) }, { 1.15, ride.rt } },
		lh = { { 0, V3(0.3, -1.3, -0.5) }, { 0.25, V3(0.2, -0.3, -1.2) }, { SAT, ride.lh } },
		rh = { { 0, V3(0.2, -1.4, -0.4) }, { 0.12, V3(-0.3, -1.1, -0.7) }, { 0.25, V3(-0.35, -0.3, -1.2) }, { 0.8, V3(0.8, 0.4, -0.7) }, { SAT, ride.rh } },
	}
	local s = Stance.play(S :: any, t, ride)
	if t > 0.8 then
		local low = Kit.touch(b, s.hip * k + V3(0, st, 0), A(0, s.lean.Y, 0) * A(-s.lean.X, 0, -s.lean.Z), one.low, one.deep) * ease((t - 0.82) / 0.1)
		s.hip += V3(0, if t > SAT + 0.02 then low else max(0, low), 0) / k
	end
	if t > SAT and not one.hits.flop then -- плюх: из ваты летит пух
		one.hits.flop = true
		Kit.hit(b, 1.5 * b.s)
		Fx.burst(one.at * CF(0, h, z - 0.6), 9, FLUFF)
		tools.hear(one.at.Position, "snow_shake", 1.3, 0.6)
	end
	local o: any = { step = true }
	local up = V3(-0.5, 0.8, 0.3)
	o.lh = { at = Kit.grip(b, -1), n = up, w = ease((t - 0.08) / 0.2) }
	local hold, grab = hill(t, 0.12, 0.3, 0.62, 0.76), ease((t - 0.86) / 0.16)
	o.rh = if grab > 0 then { at = Kit.grip(b, 1), n = V3(0.5, 0.8, 0.3), w = grab } else { at = q * V3(-0.5, 0.05, 0.05), n = V3(0, 1, 0), w = hold }
	return s, o
end

-- Сход: баку зевает и ложится, седок переносит ногу через круп, сползает по боку на снег и стоит к зверю лицом.
Beast.leave = { long = 1.15, off = 0.38, feet = 0.78, aside = 2, pose = function(one: any, t: number): (string?, number)
	local own = one.body.own
	own.near, own.flop, own.jolt = one.side, 0, 0
	own.shy = one.side * ease(t / 0.3)
	own.tuck = if t < 0.5 then 1 else 0
	own.hind = 1 - ease((t - 0.03) / 0.4)
	own.fore = own.hind
	own.doze = 0.5 * hill(t, 0.3, 0.9, 5, 6)
	own.glance = one.side * -0.4 * hill(t, 0.5, 0.9, 5, 6)
	return "lie", 0.2
end }
local DROP = 1.1
local function side(one: any): number
	return one.look.wide + 1.6
end
function Beast.spot(one: any): CFrame
	return CF(one.side * side(one), 0, DROP) * A(0, one.side * pi / 2, 0)
end
function Beast.slide(one: any, t: number, _: any): (Stance.Spec, any)
	local b, k = one.body, one.doll.k
	local q = Kit.seat(b)
	local ride = Saddle.sit(one)
	local z, h = q.Z, q.Y
	local y = ride.hip.Y * k
	local X, Z = -side(one), DROP
	local function v(x: number, yy: number, zz: number): Vector3
		return V3(x, yy, zz) / k
	end
	local S: Trip = {
		hip = { { 0, ride.hip }, { 0.16, v(0, y + 0.3, z - 0.1) }, { 0.32, v(X * 0.3, y + 0.55, z) }, { 0.48, v(X * 0.72, max(y + 0.3, 0.1), (z + Z) / 2) }, { 0.64, v(X, -0.2, Z) }, { 0.78, v(X, -0.6 * k, Z) }, { 1, v(X, -0.05, Z) }, { 1.15, v(X, 0, Z) } },
		lean = { { 0, ride.lean }, { 0.18, V3(0.2, -0.3, 0) }, { 0.34, V3(0.3, -0.95, 0) }, { 0.5, V3(0.15, -1.5, 0) }, { 0.78, V3(0.25, -1.57, 0) }, { 1.15, V3(0, -1.57, 0) } },
		back = { { 0, ride.back }, { 0.3, V3(0.2, 0, 0) }, { 0.55, V3(0.05, 0, 0) }, { 0.8, V3(0.3, 0, 0) }, { 1.15, V3(0, 0, 0) } },
		look = { { 0, ride.look }, { 0.18, V3(-0.3, -0.35, 0) }, { 0.48, V3(-1.3, -0.45, 0) }, { 0.8, V3(-1.3, -0.2, 0) }, { 1.15, V3(-1, 0.1, 0) } },
		rf = { { 0, ride.rf }, { 0.12, v(1.6, h - 0.5 * k, z + 0.3) }, { 0.23, v(1, h + 0.75, z + 0.8) }, { 0.34, v(-0.6, h + 0.75, z + 0.9) }, { 0.48, v(X * 0.75, h * 0.6 + 0.3, Z + 0.6) }, { 0.64, v(X - 0.1, 0, Z + 0.42), hold = true }, { 1.15, v(X - 0.05, 0, Z + 0.42) } },
		lf = { { 0, ride.lf }, { 0.2, v(1.75, h - 1.2 * k, z) }, { 0.4, v(-X * 0.8, 0.5, z) }, { 0.58, v(-X + 0.05, 0, Z - 0.42), hold = true }, { 1.15, v(-X + 0.02, 0, Z - 0.42) } },
		lt = { { 0, ride.lt }, { 0.3, V3(-0.6, 0.5, 0) }, { 0.55, V3(-1.5, 0.3, 0) }, { 0.7, V3(-1.57, 0, 0) }, { 1.15, V3(-1.57, 0, 0) } },
		rt = { { 0, ride.rt }, { 0.2, V3(0.5, 1, 0) }, { 0.36, V3(1.1, 0.6, 0) }, { 0.55, V3(1.5, 0.3, 0) }, { 0.7, V3(1.57, 0, 0) }, { 1.15, V3(1.57, 0, 0) } },
		lh = { { 0, ride.lh }, { 0.35, V3(1, 0.1, -0.7) }, { 0.6, V3(1.1, 0.2, -0.4) }, { 0.85, V3(0.7, -0.8, -0.6) }, { 1.15, V3(0.35, -1.5, -0.1) } },
		rh = { { 0, ride.rh }, { 0.35, V3(1, 0.1, -0.7) }, { 0.6, V3(1.1, 0.2, -0.4) }, { 0.85, V3(0.7, -0.8, -0.6) }, { 1.15, V3(0.35, -1.5, -0.1) } },
	}
	local s = Stance.play(S :: any, t, ride)
	local o: any = { step = true }
	o.lh = { at = Kit.grip(b, -1), n = V3(-0.5, 0.8, 0.3), w = 1 - ease((t - 0.22) / 0.16) }
	o.rh = { at = Kit.grip(b, 1), n = V3(0.5, 0.8, 0.3), w = 1 - ease((t - 0.08) / 0.14) }
	return s, o
end

return Beast :: Kit.Look
