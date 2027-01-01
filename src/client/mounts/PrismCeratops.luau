--!strict
-- Трицератопс-купол. Плывёт под снегом, наружу один воротник; встаёт перед игроком, подставляет рога и кивком забрасывает его к себе на спину.
-- Бег носорожий, тяжёлый: голова вниз, воротник сложен вперёд вокруг рогов, как остриё, и не закрывает дорогу. В покое он раскрыт.
-- Прыжок низкий, бьёт в снег сразу всеми. Трюк: роет ногой, встаёт на дыбы, бьёт передними, по воротнику бежит свет.
-- Числа в мерках модели (assets/models/prism_ceratops.json), что значит каждое, сказано в Kit.
local Fx = require(script.Parent.Parent.Fx)
local Kit = require(script.Parent.Kit)
local Make = require(script.Parent.Parent.Make)
local Rig = require(script.Parent.Parent.Rig)
local Saddle = require(script.Parent.Saddle)
local Sound = require(script.Parent.Parent.Sound)
local Stance = require(script.Parent.Parent.Stance)
local V3, CF, A = Vector3.new, CFrame.new, CFrame.Angles
local sin, cos, pi, max, min, abs, clamp, exp = math.sin, math.cos, math.pi, math.max, math.min, math.abs, math.clamp, math.exp
local wave, hill, keys, ease = Kit.wave, Kit.hill, Kit.keys, Kit.ease
local TAU = pi * 2

local Cera: any = {
	height = 9.1, run = 34, nose = 15.5, zoom = 18.5, close = 0.82, bounce = 13, start = 0, turn = 0.72, spring = 0.86, room = 18, back = true, bye = true, fidget = true, print = 1.2, tread = 0.26, off = 7.3,
	seat = V3(0, 13.4, -0.7), grip = { V3(1.07, 15.13, -2.86), V3(1.0, 14.7, -2.44) }, wide = 2.5, hang = V3(2.34, -1.2, 0.1),
	pad = { { -0.5, 14.52, -2.10, 1.00 }, { -0.17, 14.52, -2.10, 1.00 }, { 0.17, 14.52, -2.10, 1.00 }, { 0.5, 14.52, -2.10, 1.00 }, { -0.5, 13.32, -1.83, 1.00 }, { -0.17, 13.32, -1.83, 1.00 }, { 0.17, 13.32, -1.83, 1.00 }, { 0.5, 13.32, -1.83, 1.00 }, { -0.5, 13.65, -1.56, 1.00 }, { -0.17, 13.65, -1.56, 1.00 }, { 0.17, 13.65, -1.56, 1.00 }, { 0.5, 13.65, -1.56, 1.00 }, { -0.5, 13.70, -1.29, 1.00 }, { -0.17, 13.70, -1.29, 1.00 }, { 0.17, 13.70, -1.29, 1.00 }, { 0.5, 13.70, -1.29, 1.00 }, { -0.5, 13.72, -1.02, 1.00 }, { -0.17, 13.72, -1.02, 1.00 }, { 0.17, 13.72, -1.02, 1.00 }, { 0.5, 13.72, -1.02, 1.00 }, { -0.5, 13.52, -0.75, 1.00 }, { -0.17, 13.52, -0.75, 1.00 }, { 0.17, 13.52, -0.75, 1.00 }, { 0.5, 13.52, -0.75, 1.00 }, { -0.5, 13.32, -0.48, 1.00 }, { -0.17, 13.55, -0.48, 1.00 }, { 0.17, 13.55, -0.48, 1.00 }, { 0.5, 13.32, -0.48, 1.00 }, { -0.5, 13.12, -0.21, 1.00 }, { -0.17, 13.35, -0.21, 1.00 }, { 0.17, 13.35, -0.21, 1.00 }, { 0.5, 13.12, -0.21, 1.00 }, { -0.5, 12.93, 0.06, 1.00 }, { -0.17, 12.93, 0.06, 1.00 }, { 0.17, 12.93, 0.06, 1.00 }, { 0.5, 12.93, 0.06, 1.00 }, { -0.5, 12.54, 0.33, 0.00 }, { -0.17, 12.54, 0.33, 0.00 }, { 0.17, 12.54, 0.33, 0.00 }, { 0.5, 12.54, 0.33, 0.00 }, { -0.5, 12.80, 0.60, 0.00 }, { -0.17, 12.80, 0.60, 0.00 }, { 0.17, 12.80, 0.60, 0.00 }, { 0.5, 12.80, 0.60, 0.00 }, { -0.5, 12.84, 0.87, 0.00 }, { -0.17, 12.84, 0.87, 0.00 }, { 0.17, 12.84, 0.87, 0.00 }, { 0.5, 12.84, 0.87, 0.00 }, { -0.5, 12.87, 1.14, 0.00 }, { -0.17, 13.05, 1.14, 0.00 }, { 0.17, 13.05, 1.14, 0.00 }, { 0.5, 12.87, 1.14, 0.00 }, { -0.5, 12.90, 1.41, 0.00 }, { -0.17, 13.08, 1.41, 0.00 }, { 0.17, 13.08, 1.41, 0.00 }, { 0.5, 12.90, 1.41, 0.00 }, { -0.5, 12.93, 1.68, 0.00 }, { -0.17, 12.96, 1.68, 0.00 }, { 0.17, 12.96, 1.68, 0.00 }, { 0.5, 12.93, 1.68, 0.00 }, { -0.5, 12.97, 1.95, 0.00 }, { -0.17, 12.97, 1.95, 0.00 }, { 0.17, 12.97, 1.95, 0.00 }, { 0.5, 12.97, 1.95, 0.00 }, { -0.5, 12.92, 2.22, 0.00 }, { -0.17, 12.92, 2.22, 0.00 }, { 0.17, 12.92, 2.22, 0.00 }, { 0.5, 12.92, 2.22, 0.00 } },
	push = 3, strut = 0.48,
	legs = { LegFL = { tip = 1.7, heel = 1.2 }, LegFR = { tip = 1.7, heel = 1.2 }, LegBL = { tip = 2.1, heel = 0.7 }, LegBR = { tip = 2.1, heel = 0.7 } },
	gaits = {
		{ name = "walk", gait = { from = 0, rate = function(v) return 0.34 + 0.084 * v end, duty = 0.64, high = { F = 1.3, B = 1.0 }, curl = { F = 0.7, B = 0.45 }, off = { LegBL = 0, LegFL = 0.23, LegBR = 0.5, LegFR = 0.73 }, hit = 0.5 } },
		{ name = "trot", gait = { from = 11, rate = function(v) return 0.8 + 0.0235 * v end, duty = 0.41, high = { F = 1.7, B = 1.3 }, curl = { F = 0.95, B = 0.6 }, off = { LegFL = 0, LegBR = 0.05, LegFR = 0.5, LegBL = 0.55 }, hit = 0.7 } },
		{ name = "gallop", gait = { from = 27, rate = function(v) return 1.08 + 0.0125 * v end, duty = 0.275, high = { F = 2.0, B = 1.7 }, curl = { F = 1.2, B = 0.7 }, off = { LegBL = 0, LegBR = 0.12, LegFL = 0.37, LegFR = 0.49 }, hit = 1 } },
	},
	soft = { Tail = { 1.1, 0.4, 0.25 }, Tail2 = { 1.3, 0.35, 0.35 }, Tail3 = { 1.6, 0.3, 0.45 } },
	poses = {},
}
local P = Cera.poses

-- Воротник: тринадцать лучей. open 1 раскрыт, 0 сложен вперёд вокруг рогов; flare отводит назад; ripple пускает волну от верхнего луча к нижним.
local RAY: { { name: string, axis: Vector3, i: number, side: number } } = {}
for i, letter in { "A", "B", "C", "D", "E", "F", "G" } do
	for _, side in if i == 1 then { 0 } else { -1, 1 } do
		local a = math.rad(18.5) * (i - 1)
		table.insert(RAY, { name = "Frill" .. letter .. (if side == 0 then "" elseif side < 0 then "L" else "R"), axis = V3(-cos(a), side * sin(a), 0), i = i - 1, side = side })
		Cera.soft[RAY[#RAY].name] = { 3.2, 0.38, 0.12 }
	end
end
local TIP = { V3(0, 10.36, 0.99), V3(3.31, 9.54, 0.79), V3(6.06, 7.75, 0.24), V3(7.95, 5.27, -0.57), V3(8.83, 2.41, -1.51), V3(8.64, -0.48, -2.46), V3(7.46, -3.05, -3.3) } -- кончик луча от его кости
local HUES = { "FF3B55", "FF8A1F", "FFD21F", "4FD63A", "16C9B0", "2F8DFF", "8A3DFF" }
local lights: any = nil
function Cera.finish(o: any, b: any, dt: number)
	local sat = b.own.sat or 0 -- седок упал в седло: спина проседает с его скоростью, а не останавливает его
	if sat > 0 then
		o.y = (o.y or 0) - 20 / b.s * sat * math.exp(-sat / 0.055)
	end
	local fold = 1.32 * (1 - (o.open or 1)) - 0.4 * (o.flare or 0)
	local t = b.t
	for _, q in RAY do
		local a = fold + (o.ripple or 0) * sin(o.flow - 0.75 * q.i) + 0.03 * sin(t * 1.3 - 0.5 * q.i + q.side)
		local x, y, z = CFrame.fromAxisAngle(q.axis, a):ToEulerAnglesXYZ()
		o[q.name] = V3(x, y, z)
	end
	lights(b, dt)
end

-- Хвост: lift поднимает, sway качает, волна идёт от корня к кончику.
local function tail(o: Kit.Pose, lift: number, sway: number, t: number)
	o.Tail = V3(-lift + 0.03 * sin(t * 1.7), sway * sin(t), 0)
	o.Tail2 = V3(-lift * 0.6 + 0.04 * sin(t * 1.7 - 0.8), sway * 1.1 * sin(t - 0.8), 0)
	o.Tail3 = V3(-lift * 0.5 + 0.05 * sin(t * 1.7 - 1.6), sway * 1.3 * sin(t - 1.6), 0)
end
-- Наклон вокруг таза, а не груди: зад остаётся, где стоит. dy, dz: куда при этом сдвинут таз.
local HIP, HINGE = V3(0, 8.2, 6), V3(0, 9, 1)
local function rear(o: Kit.Pose, a: number, dy: number, dz: number)
	local p = HIP - HINGE
	o.pitch = (o.pitch or 0) + a
	o.y = (o.y or 0) + p.Y - (p.Y * cos(a) - p.Z * sin(a)) + dy
	o.z = (o.z or 0) + p.Z - (p.Y * sin(a) + p.Z * cos(a)) + dz
end

-- Стоит: глубокий вдох, переминается, голова тяжело ходит, по воротнику изредка пробегает волна.
function P.idle(o: Kit.Pose, _: number, i: Kit.Info)
	local t = i.t
	local breath, lean = sin(t * 1.45), sin(t * 0.57)
	o.x, o.y, o.roll = 0.24 * lean, -0.3 + 0.07 * breath, -0.02 * lean
	o.arch, o.pitch = 0.012 * breath, 0.01 * sin(t * 0.7)
	o.swell = 0.05 * (1 + breath)
	local glance = sin(t * 0.49) + 0.55 * sin(t * 1.13 + 2)
	local aside = clamp(1.6 * sin(t * 0.31 + 0.6), -1, 1) -- подолгу держит голову вбок и ниже, иначе воротник закрывал бы седока
	o.neck = -0.52 + 0.04 * breath + 0.07 * sin(t * 0.41)
	o.nose, o.look, o.tilt = -0.3 + 0.06 * sin(t * 0.63 + 1), 0.36 * aside + 0.1 * glance, 0.1 * aside + 0.05 * sin(t * 0.8)
	o.jaw = 0.05 + 0.05 * max(0, sin(t * 0.9)) ^ 4
	o.open, o.ripple, o.flow = 0.48, 0.16 * max(0, sin(t * 0.52)) ^ 6, t * 7 -- не до конца: из-за раскрытого не видно седока
	tail(o, 0.03, 0.2, t * 0.95)
end
function P.walk(o: Kit.Pose, p: number, i: Kit.Info)
	o.y = -0.25 + 0.12 * wave(p, 0.1, 2)
	o.pitch, o.roll = 0.02 * wave(p, 0.2, 2), 0.055 * wave(p, 0.02)
	o.FL, o.FR, o.BL, o.BR = V3(0, 0, 1.1), V3(0, 0, 1.1), V3(0, 0, 1.1), V3(0, 0, 1.1)
	o.x, o.bend = -0.22 * wave(p, 0.02), 0.07 * wave(p, 0.28)
	o.neck, o.nose = -0.34 + 0.07 * wave(p, 0.36, 2), -0.24 + 0.03 * wave(p, 0.42, 2)
	o.look, o.tilt = -0.06 * wave(p, 0.3), 0.04 * wave(p, 0.1)
	o.jaw, o.open, o.ripple, o.flow = 0.05, 0.62, 0.05, TAU * p * 2
	tail(o, 0.08, 0.2, TAU * p)
	local _ = i
end
function P.trot(o: Kit.Pose, p: number, i: Kit.Info)
	o.y = -0.6 + 0.22 * wave(p, 0.42, 2)
	o.pitch, o.roll = -0.03 + 0.055 * wave(p, 0.28, 2), 0.05 * wave(p, 0.2)
	o.FL, o.FR, o.BL, o.BR = V3(0, 0, 1.2), V3(0, 0, 1.2), V3(0, 0, 1.3), V3(0, 0, 1.3)
	o.bend = 0.05 * wave(p, 0.25)
	o.neck, o.nose = -0.54 + 0.09 * wave(p, 0.52, 2), -0.36 + 0.06 * wave(p, 0.6, 2)
	o.tilt = 0.04 * wave(p, 0.3)
	o.jaw, o.open, o.ripple, o.flow = 0.08, 0.28, 0.05, TAU * p * 2
	tail(o, 0.16, 0.16, TAU * p)
	local _ = i
end
-- Таран: задние толкают вдвоём, перёд взлетает; потом падает на обе передние, плечи ниже таза, голова с воротником ныряет, зад подбирается под брюхо.
function P.gallop(o: Kit.Pose, p: number, i: Kit.Info)
	local on = 0.8 + 0.2 * clamp((i.speed - 18) / 16, 0, 1)
	o.y = -0.75 + on * (0.34 * wave(p, 0.92) + 0.06 * wave(p, 0.98, 2))
	o.z = -0.2 * wave(p, 0.35)
	o.pitch = on * (0.17 * wave(p, 0.16) - 0.05)
	o.arch = 0.02 + on * 0.1 * wave(p, 0.88)
	o.roll = 0.035 * wave(p, 0.06)
	o.BL, o.BR, o.FL, o.FR = V3(0.6, 0, 2.9), V3(0.6, 0, 3.15), V3(-0.4, 0, 2), V3(-0.4, 0, 2) -- передние бьют под плечо, задние под таз: дальше нога не достаёт до снега и летит прямой палкой
	o.neck = -0.6 + on * 0.2 * wave(p, 0.16)
	o.nose = -0.42 + on * 0.16 * wave(p, 0.2)
	o.tilt = 0.035 * wave(p, 0.12)
	o.jaw, o.open, o.ripple, o.flow = 0.12, 0.05 + 0.05 * wave(p, 0.72), 0.06, TAU * p
	tail(o, 0.24 + 0.16 * wave(p, 0.6), 0.09, TAU * p)
end

-- Прыжок: не летит, а подбрасывает себя. Ноги поджаты все разом, к земле выпрямляются столбами.
local TUCK = { { 0, V3(0, 0.9, 1.0) }, { 0.2, V3(0, 2.7, 1.2) }, { 0.5, V3(0, 2.3, -0.2) }, { 0.78, V3(0, 0.5, -1.5) }, { 1, V3(0, 0, -1.0) } } -- передние: поджал под грудь, вынес вперёд к земле
local KICK = { { 0, V3(0, 0, 0.8) }, { 0.16, V3(0, 0.6, 1.6) }, { 0.42, V3(0, 2.5, 0.2) }, { 0.7, V3(0, 1.9, -1.1) }, { 1, V3(0, 0, -0.5) } } -- задние: дотолкнули, подобрались под брюхо
function P.air(o: Kit.Pose, _: number, i: Kit.Info)
	local u = i.own.leap or 0.5
	o.fFL, o.fFR, o.fBL, o.fBR = 1, 1, 1, 1
	o.FL, o.FR = keys(TUCK, u + 0.03), keys(TUCK, u - 0.02)
	o.BL, o.BR = keys(KICK, u), keys(KICK, u - 0.04)
	local curl = keys({ { 0, 0.9 }, { 0.2, 1.6 }, { 0.5, 1.2 }, { 0.78, 0.2 }, { 1, 0 } }, u)
	local toe = keys({ { 0, 0.6 }, { 0.2, 1.1 }, { 0.45, 0.8 }, { 0.8, 0.1 }, { 1, 0 } }, u)
	o.cFL, o.cFR, o.cBL, o.cBR = curl, curl * 0.9, toe, toe
	o.pitch = keys({ { 0, 0.17 }, { 0.35, 0.1 }, { 0.75, -0.06 }, { 1, 0 } }, u)
	o.y = keys({ { 0, -1.1 }, { 0.2, -0.6 }, { 0.6, 0 }, { 1, 0 } }, u)
	o.neck, o.nose = keys({ { 0, -0.1 }, { 0.5, -0.35 }, { 1, -0.7 } }, u), keys({ { 0, -0.05 }, { 0.5, -0.3 }, { 1, -0.6 } }, u)
	-- Хвост и воротник опаздывают: на взлёте тянутся вниз, наверху ещё догоняют, к земле их вздувает.
	o.jaw, o.open, o.ripple, o.flow = 0.2, keys({ { 0, 0.04 }, { 0.35, 0.08 }, { 0.8, 0.62 }, { 1, 0.8 } }, u), 0, 0
	tail(o, keys({ { 0, 0 }, { 0.3, -0.24 }, { 0.75, 0.42 }, { 1, 0.6 } }, u), 0.05, i.t * 4)
end
function P.land(o: Kit.Pose, p: number, i: Kit.Info)
	P.idle(o, p, i)
	o.y -= 0.8
	o.FL, o.FR = V3(0.25, 0, -0.4), V3(0.25, 0, -0.4)
	o.neck -= 0.25
	o.open = 0.8
	tail(o, -0.1, 0.1, i.t)
end
-- Под снегом: наружу один воротник.
function P.swim(o: Kit.Pose, p: number, i: Kit.Info)
	P.air(o, p, i)
	local up = i.own.rise or 0
	o.FL, o.FR, o.BL, o.BR = V3(0, 1, 0.5), V3(0, 1, -0.5), V3(0, 1, 0.4), V3(0, 1, -0.4)
	o.y, o.pitch = 0, 0.32 * sin(pi * up)
	o.neck, o.nose, o.look = -0.1 - 0.5 * up, -0.1 - 0.5 * up, 0.16 * sin(i.t * 7) * (1 - up)
	o.open, o.ripple, o.flow = 1, 0.16 * (1 - up), i.t * 11
end
-- Наклонился: рога лежат у груди игрока. own.nod: 1 ниже и туже, own.toss: 1 вскинул. Два числа, а не одно со знаком: иначе на переходе через ноль рога срываются с места за один кадр.
function P.bow(o: Kit.Pose, _: number, i: Kit.Info)
	local down, up = i.own.nod or 0, i.own.toss or 0
	local breath = sin(i.t * 1.6)
	o.y, o.pitch = -1.35 - 0.6 * down + 1.1 * up + 0.05 * breath, -0.12 - 0.05 * down + 0.2 * up
	o.z = 0.5 * down - 0.6 * up
	o.FL, o.FR, o.BL, o.BR = V3(0.35, 0, -0.9), V3(0.35, 0, -0.9), V3(0.2, 0, 0), V3(0.2, 0, 0)
	o.neck = -0.85 - 0.15 * down + 1.15 * up + 0.02 * breath
	o.nose = -1.0 - 0.1 * down + 1.5 * up
	o.jaw, o.open, o.flare, o.ripple, o.flow = 0.05 + 0.3 * up, 1, 0.75 + 0.35 * down, 0.03, i.t * 5 -- отведён назад, иначе накрыл бы игрока
	tail(o, 0.1 + 0.25 * down - 0.1 * up, 0.12, i.t * 1.4)
end
-- Припал на передние и подставил бок: можно съехать по пластинам плеча.
function P.kneel(o: Kit.Pose, _: number, i: Kit.Info)
	local breath = sin(i.t * 1.6)
	local side = i.own.side or -1
	o.y, o.pitch, o.roll, o.x = -1.9 + 0.05 * breath, -0.13, 0.13 * side, 0.35 * side
	o.FL, o.FR, o.BL, o.BR = V3(0.5, 0, -1.6), V3(0.5, 0, -1.6), V3(0.35, 0, 0), V3(0.35, 0, 0)
	o.neck, o.nose, o.look = -0.4, -0.35, i.own.glance or 0
	o.open, o.ripple, o.flow = 0.7, 0.04, i.t * 5
	tail(o, 0.1, 0.12, i.t * 1.4)
end

---------------------------------------------------------------------------
-- Трюк
---------------------------------------------------------------------------
local LONG = 6.3
local SLAM = 3.2
-- Передняя правая: выносит вперёд, врезается и выгребает снег под себя. Три раза, каждый злее.
local PAW = { { 0.12, V3(0, 0, 0) }, { 0.3, V3(0, 1.5, -1) }, { 0.44, V3(0, 0.1, -2) }, { 0.66, V3(0, 0, 1.5) }, { 0.8, V3(0, 1.7, -0.3) }, { 0.93, V3(0, 0.1, -2.1) }, { 1.13, V3(0, 0, 1.6) }, { 1.27, V3(0, 1.9, -0.3) }, { 1.38, V3(0, 0.1, -2.2) }, { 1.58, V3(0, 0, 1.7) }, { 1.75, V3(0, 0.5, 0.3) }, { 1.95, V3(0, 0, 0) } }
local DIGS = { 0.46, 0.95, 1.4 }
local REAR = { { 1.62, 0 }, { 1.95, -0.1 }, { 2.32, 0.86 }, { 2.62, 0.74 }, { 2.92, 0.9 }, { 3.08, 0.62 }, { SLAM, -0.13 }, { 3.5, 0.02 }, { 3.8, 0 } }
function P.trick(o: Kit.Pose, p: number, i: Kit.Info)
	local t = (i.own.trick or 0) * LONG
	P.idle(o, p, i)
	local dig = hill(t, 0.05, 0.4, 1.5, 1.75)
	local wind = hill(t, 1.5, 1.9, 1.96, 2.2)
	local high = hill(t, 2.0, 2.3, 3.0, SLAM)
	local hit = hill(t, SLAM - 0.06, SLAM + 0.03, SLAM + 0.12, SLAM + 0.6)
	local calm = 1 - hill(t, 0, 0.3, 3.9, 4.4)
	o.x, o.roll, o.look = o.x * calm - 0.45 * dig, o.roll * calm - 0.035 * dig, o.look * calm + 0.16 * dig * sin(t * 6.6)
	o.y -= 0.5 * dig + 0.9 * wind + 0.9 * hit
	o.neck = o.neck - 0.45 * dig - 0.1 * wind + 0.5 * high - 0.45 * hit
	o.nose = o.nose - 0.45 * dig - 0.1 * wind + 0.45 * high - 0.35 * hit
	rear(o, keys(REAR, t), -0.9 * high - 0.2 * wind, 0.7 * wind - 0.5 * high)
	o.yaw, o.roll, o.look = 0.09 * high * sin(t * 7.4), o.roll + 0.06 * high * sin(t * 7.4 + 1), o.look + 0.28 * high * sin(t * 7.4 - 0.7)
	o.BL, o.BR = V3(0.5, 0, -0.9) * max(wind, high), V3(0.5, 0, -0.9) * max(wind, high)
	-- Передние на дыбах месят воздух и летят вниз вместе.
	if t > 0.12 and t < SLAM - 0.02 then
		o.fFR = 1
		o.FR = if t < 1.95 then keys(PAW, t) else V3(0, 0, 0)
		o.cFR = 0.8 * hill(t, 0.14, 0.28, 0.32, 0.42) + 0.8 * hill(t, 0.68, 0.8, 0.82, 0.92) + 0.9 * hill(t, 1.15, 1.26, 1.28, 1.37)
	end
	if t > 1.98 and t < SLAM - 0.02 then
		o.fFL = 1
		local kick = (t - 2.2) * TAU * 1.55
		local up = hill(t, 2, 2.3, 2.98, SLAM - 0.02)
		o.FL = V3(0.2, 2.4 + 1.3 * sin(kick), -0.7 - 1.2 * cos(kick)) * up
		o.FR = V3(0.2, 2.4 - 1.3 * sin(kick), -0.7 + 1.2 * cos(kick)) * up
		o.cFL, o.cFR = (1 + 0.4 * sin(kick)) * up, (1 - 0.4 * sin(kick)) * up
	end
	o.jaw = 0.06 + 0.45 * hill(t, 2.1, 2.3, 2.9, 3.1)
	o.open = 0.6 - 0.25 * wind + 0.4 * max(high, hill(t, SLAM, SLAM + 0.05, 5.2, 6))
	o.flare = 1.1 * high - 0.2 * hit
	-- После удара волна: лучи отбрасывает по очереди сверху вниз.
	o.ripple = 0.12 * dig + 0.34 * hill(t, SLAM, SLAM + 0.08, SLAM + 0.5, SLAM + 1.4)
	o.flow = if t < 2 then t * 12 else (t - SLAM) * 13 + pi / 2
	o.swell = 0.4 * wind
	tail(o, 0.1 * dig + 0.35 * wind + 0.62 * high + 0.3 * hit, 0.2 * calm + 0.12, i.t * 1.6)
	o.Tail = (o.Tail :: any) + V3(-0.45 * high, 0, 0) -- корень задран, иначе хвост ушёл бы в снег
end
Cera.trick = { long = LONG, sound = 2.12 / LONG, event = "big" }

-- Свет на лучах: полоски вдоль каждого, загораются от верхнего к нижним. own.flash: сколько секунд назад ударил.
local SPARK: Make.Burst = { color = Color3.new(1, 1, 1), size = 0.9, life = 0.55, speed = 15, spread = 24, gravity = 14 }
local function ray0(i: number): Color3
	return Color3.fromHex(HUES[i + 1])
end
lights = function(b: any, dt: number)
	local since = b.own.flash
	if not since then
		return
	end
	since += dt
	b.own.flash = since
	if not b.rays then
		b.rays = {}
		for k, q in RAY do
			local color = ray0(q.i):Lerp(Color3.new(1, 1, 1), 0.35)
			local ray = Make.part(V3(0.46, 6.2, 2.75) * b.s, CF(0, -500, 0), color, Rig.root, Enum.Material.Neon)
			ray.CastShadow, ray.Transparency = false, 1
			b.rig.model.Destroying:Once(function()
				ray:Destroy()
			end)
			b.rays[k] = ray
		end
	end
	local done = since > 1.9
	for k, q in RAY do
		local t = since - 0.075 * q.i
		local on = hill(t, 0, 0.07, 0.2, 0.6) + 0.75 * hill(t, 0.62, 0.7, 0.8, 1.25)
		local far = TIP[q.i + 1]
		local out = V3(far.X * (if q.side == 0 then 1 else q.side), far.Y, far.Z).Unit
		local bone = b.base * Kit.bone(b, q.name)
		if t >= 0.04 and t - dt < 0.04 then -- с кончика срываются искры того же цвета
			local tip = bone * CF(out * 9.4 * b.s)
			local spark = table.clone(SPARK)
			spark.color2 = ray0(q.i)
			Fx.burst(CFrame.lookAt(tip.Position, tip.Position + bone:VectorToWorldSpace(out)) * A(-pi / 2, 0, 0), 7, spark)
		end
		local ray: BasePart = b.rays[k]
		local clear = 1 - 0.95 * min(1, on)
		if abs(clear - ray.Transparency) > 0.02 or done then
			ray.Transparency = if done then 1 else clear
		end
		local side = out:Cross(V3(0, 0, 1)).Unit -- пластина стоит ребром сквозь луч: светится и спереди, и со спины
		local at = bone * CFrame.fromMatrix((out * 5.4 + V3(0, 0, 0.55)) * b.s, side, out)
		table.insert(Rig.moveParts, ray)
		table.insert(Rig.moveFrames, if done then CF(0, -500, 0) else at)
	end
	if done then
		b.own.flash = nil
		for _, ray in b.rays do
			ray:Destroy()
		end
		b.rays = nil
	end
end

local CLOUD: Make.Burst = { color = Color3.new(1, 1, 1), color2 = Color3.fromHex("CFE4F7"), size = 3.2, life = 0.8, speed = 16, smoke = true, spread = 60, gravity = 16 }
local CHUNK: Make.Burst = { color = Color3.new(1, 1, 1), color2 = Color3.fromHex("BBD6F0"), size = 0.95, life = 0.85, speed = 30, spread = 40, gravity = 75 }
local HOP: Make.Burst = { color = Color3.new(1, 1, 1), color2 = Color3.fromHex("DDF1FF"), size = 0.5, life = 0.45, speed = 11, spread = 16, gravity = 60 }
local CLOD: Make.Burst = { color = Color3.new(1, 1, 1), color2 = Color3.fromHex("BBD6F0"), size = 0.7, life = 0.7, speed = 26, spread = 20, gravity = 70 }
local STEAM: Make.Burst = { color = Color3.new(1, 1, 1), color2 = Color3.fromHex("E8F2FF"), size = 1.1, life = 0.6, speed = 11, smoke = true, spread = 14, gravity = -3 }
local function ring(base: CFrame, far: number, count: number, each: number, o: Make.Burst)
	for a = 0, count - 1 do
		local way = (a + 0.37) / count * TAU
		Fx.burst(base * CF(sin(way) * far, 0.1, cos(way) * far * 1.15), each, o)
	end
end
-- Земля отвечает: на бегу снег подскакивает вокруг ведущей передней.
function Cera.footfall(b: any, name: string, at: Vector3, power: number, tools: any)
	local fast = b.info.speed / Cera.run
	if string.sub(name, 4, 4) == "F" and fast > 0.4 then -- снег летит вбок из-под каждой передней
		local side = if name == "LegFR" then 1 else -1
		local from = CF(at) * A(0, b.yaw, 0)
		Fx.burst(from * CF(0.8 * side, 0.1, 0) * A(-0.35, 0, -1.0 * side), math.ceil(4 + 5 * fast), CLOD)
		Fx.burst(from * CF(0.6 * side, 0.1, 0) * A(0, 0, -1.1 * side), 2, HOP)
		if side > 0 and power > 0.6 then
			ring(CF(at), 2.1 + 1.2 * fast, 5, 2, HOP)
		end
	end
	if fast > 0.3 then
		tools.hear(at, "bo_push", 1.5, 0.12 + 0.2 * fast)
	end
end
-- Сел с прыжка: удар всеми ногами.
function Cera.thud(one: any, power: number, tools: any)
	local base: CFrame = one.at
	ring(base, 5, 9, 4, HOP)
	ring(base, 3.4, 6, 3, CLOD)
	tools.hear(base.Position, "bo_fall", 1.1, 0.4 * power)
	if one.own then
		Fx.shake(0.35 * power)
	end
end

function Cera.stunt(one: any, u: number, s: Stance.Spec, hands: any, dt: number, tools: any)
	local t, b = u * LONG, one.body
	local base: CFrame = one.at
	local dig = hill(t, 0.1, 0.4, 1.4, 1.7)
	local wind, high = hill(t, 1.55, 1.9, 1.98, 2.15), hill(t, 2.0, 2.3, 3.0, SLAM)
	local toss = hill(t, SLAM + 0.02, SLAM + 0.16, SLAM + 0.18, SLAM + 0.42)
	local sink = hill(t, SLAM + 0.36, SLAM + 0.48, SLAM + 0.5, SLAM + 0.85)
	local glad = hill(t, SLAM + 0.75, SLAM + 1.1, 4.85, 5.1)
	local pat = hill(t, 4.95, 5.15, 6.0, 6.25) -- отмахал и хлопает зверя по пластине: молодец
	local jerk = 0
	for _, from in DIGS do
		jerk += hill(t, from, from + 0.1, from + 0.14, from + 0.34)
	end
	-- Смотрит вниз, как тот роет; пригибается; на дыбах жмётся к шее, ноги отлетают; удар подбрасывает.
	s.back += V3(0.12 * dig + 0.1 * jerk + 0.32 * wind + 0.5 * high - 0.25 * toss + 0.45 * sink - 0.16 * glad, -0.18 * dig, -0.1 * dig)
	s.lean += V3(0.1 * wind + 0.12 * high, 0, 0)
	s.look += V3(-0.55 * dig, -0.4 * dig - 0.15 * wind + 0.15 * high - 0.3 * sink + 0.5 * glad, 0.08 * glad * sin(t * 5))
	local q = Kit.seat(b)
	local slip = high * (0.75 + 0.25 * sin(t * 7.4 - 0.9)) -- висит на руках и сползает по спине к хвосту
	s.hip += q:VectorToWorldSpace(V3(0, 0, 0.62 * slip))
	s.lean += V3(0.3 * high, 0, 0)
	for side = -1, 1, 2 do
		local w, key = s :: any, if side < 0 then "lf" else "rf"
		local kick = high * sin(t * 9 + side)
		w[key] += V3(0.12 * toss - 0.15 * high, 0.45 * toss - 0.25 * high, 1.15 * high - 0.3 * toss + 0.28 * kick)
	end
	-- Свет побежал: оглядывается на купол и машет рукой.
	if pat <= 0 then
		hands.rh = { free = max(glad, 0.9 * toss) }
	end
	s.rh = s.rh:Lerp(V3(0.75, 0.9, -0.3), toss):Lerp(V3(0.55 + 0.35 * sin(t * 9), 1.7, -0.1), glad)
	if pat > 0 then
		local tap = abs(sin((t - 5.12) * 9.5))
		s.back += V3(0.4, -0.25, 0.25) * pat
		s.look += V3(-0.35, -0.35 + 0.12 * tap, 0.1) * pat
		hands.rh = { p = Kit.grip(b, 1) + V3(0.7, -0.1 + 0.7 * tap, -0.3), on = pat }
	end
	Saddle.rest(one, s, 1.05 * toss)
	local list = b.own
	if u < 0.03 then
		list.lit = 0
	end
	local n = 0
	local function on(second: number, run: () -> ())
		n += 1
		if t >= second and list.lit == n - 1 then
			list.lit = n
			run()
		end
	end
	for k, from in DIGS do
		on(from + 0.02, function() -- снег летит назад из-под ноги
			local foot = base * CF(3.7 * b.s, 0.2, -3.4 * b.s)
			Fx.burst(foot * A(0.95, 0, 0), 9 + 4 * k, CLOD)
			Fx.burst(foot * A(0.8, 0, 0), 5, CLOUD)
			tools.hear(base.Position, "snow_kick", 0.75 - 0.05 * k, 0.6)
		end)
	end
	on(1.72, function()
		local nose = base * Kit.bone(b, "Head") * CF(V3(0, -1.2, -7.6) * b.s)
		Fx.burst(nose * A(-pi / 2, 0, 0.5), 6, STEAM)
		Fx.burst(nose * A(-pi / 2, 0, -0.5), 6, STEAM)
		Sound.voice(b.rig.id, "puff", base.Position, 1)
	end)
	on(SLAM, function()
		Kit.hit(b, 9 * b.s)
		local front = base * CF(0, 0.2, -3.6 * b.s)
		ring(front, 2.2, 7, 5, CLOD)
		ring(front, 3.4, 8, 3, CLOUD)
		tools.hear(base.Position, "bo_fall", 0.8, 0.9)
		b.own.flash = 0
		if one.own then
			Fx.shake(0.8)
		end
	end)
	for i = 1, 3 do -- снег подпрыгивает, кольцо уходит
		on(SLAM + 0.11 * i, function()
			ring(base * CF(0, 0, -3 * b.s), 3.6 + 2.3 * i, 10 + 2 * i, 2, HOP)
		end)
	end
	local _ = dt
end
---------------------------------------------------------------------------
-- Приход, посадка, сход, уход
---------------------------------------------------------------------------
local FRONT = 9.9 -- от середины зверя до игрока, который держится за рога
function Cera.berth(_: any): CFrame
	return CF(0, 0, -FRONT) * A(0, pi, 0)
end
local RISE, STOP = 1.2, 1.58 -- начал подниматься, встал на ноги
function Cera.enter(one: any, _: CFrame)
	if one.hits.dig then
		one.gap = 1.82
	else
		one.gap = max(one.gap, 1.5)
	end
end
function Cera.arrive(one: any, base: CFrame, dt: number, tools: any): (CFrame, string?, number)
	local b, t = one.body, one.t
	if not one.hits.dig then -- пришёл своим ходом
		local left = one.gap - t
		if left < 0.3 and not one.hits.skid and b.info.speed > 5 then
			one.hits.skid = true
			Fx.burst(base * CF(0, 0.2, -4) * A(-1, 0, 0), 14, CLOD)
			tools.puff((base * CF(0, 0.3, -3)).Position, 0.8)
			tools.hear(base.Position, "snow_kick", 0.6, 0.7)
		end
		b.own.nod, b.own.toss = 0, 0
		return base, if left < 0.12 then "bow" else nil, 0.3
	end
	local g: CFrame = one.goal
	local u = clamp((t - 0.12) / (RISE - 0.12), 0, 1)
	local far = 21 * (1 - u) ^ 1.7
	local up = clamp((t - RISE) / (STOP - RISE), 0, 1)
	b.own.rise = up
	local deep = -11.2 + 1.5 * ease(t / 0.5)
	local e = 1 - (1 - up) ^ 2.2
	local at = g * CF(0.9 * sin(t * 5.2) * (1 - u), deep * (1 - e) + 1.5 * sin(pi * clamp(up * 1.05, 0, 1)) * up, far)
	-- Борозда: перед воротником вспухает снег, за ним сыплется.
	one.furrow = (one.furrow or 0) + dt
	local wake = ease(t / 0.3) * (1 - ease(up / 0.25))
	local m = one.mound
	if not m and up <= 0 then
		m = Make.part(V3(1, 1, 1), CF(0, -500, 0), Color3.new(1, 1, 1), Rig.root, nil, Enum.PartType.Ball)
		m.CastShadow = false
		one.mound = m
	end
	if m then -- горб снега, который он толкает перед собой
		m.Size = V3(8.4 + 0.5 * sin(t * 23), 2.9 * wake + 0.1, 11)
		m.CFrame = g * CF(0.9 * sin(t * 5.2) * (1 - u), -0.35 + 0.12 * sin(t * 31), far - 3.4)
	end
	if up <= 0 and one.furrow > 0.055 then
		one.furrow = 0
		local fin = g * CF(0.9 * sin(t * 5.2) * (1 - u), 0, far - 3)
		Fx.burst(fin * CF(0, 0.1, -1), 4, CLOD)
		Fx.burst(fin * CF(1.6, 0.1, 0.5), 2, CLOUD)
		Fx.burst(fin * CF(-1.6, 0.1, 0.5), 2, CLOUD)
		if not one.hits.hum then
			one.hits.hum = true
			tools.hear(fin.Position, "bo_push", 0.7, 0.8)
		end
	end
	if up > 0.12 and not one.hits.out then
		one.hits.out = true
		Fx.burst(g * CF(0, 1, -3), 20, CLOUD)
		Fx.burst(g * CF(0, 1, 1), 16, CLOUD)
		Fx.burst(g * CF(0, 1.5, -4), 26, CHUNK)
		tools.hear(g.Position, "snow_out", 0.55, 1)
		Sound.voice(b.rig.id, "call", g.Position, 0.9)
	end
	if up >= 1 and not one.hits.down then
		one.hits.down = true
		Kit.hit(b, 8 * b.s)
		ring(g, 4.6, 8, 3, HOP)
		tools.puff(g.Position, 1)
		tools.hear(g.Position, "bo_fall", 1, 0.7)
	end
	b.own.nod, b.own.toss = 0, 0
	return at, if up < 1 then "swim" else "bow", if up < 1 then 0.08 else 0.2
end
-- Место хвата на роге: 0,62 его длины.
local function horn(b: any, side: number): Vector3
	return Kit.bone(b, "Head") * (V3(3.15 * side, 20.1, -13.1) * b.s - b.homes.Head)
end
-- Свистнул, увидел плавник, попятился, протянул обе руки к рогам.
function Cera.call(one: any, t: number, left: number, at: Vector3): (Stance.Spec, any)
	local s, how = Saddle.call(one, min(t, 0.7), 9, at)
	local awe = hill(t, 0.75, 0.95, 1.3, 1.6)
	local reach = ease(1 - left / 0.4)
	s.back += V3(-0.22 * awe + 0.22 * reach, 0, 0)
	s.look += V3(0, 0.2 * awe, 0)
	s.lh, s.rh = s.lh:Lerp(V3(0.75, -0.7, -0.75), awe), s.rh:Lerp(V3(0.75, -0.7, -0.75), awe)
	how.reach = 0.75 * reach
	how.at, how.at2 = horn(one.body, -one.side), horn(one.body, one.side)
	return s, how
end

-- Держится за рога, приседает вместе с кивком, рывок выносит его дугой над воротником, в воздухе разворот, сел за шеей.
local THROW, FREE, SAT = 0.44, 0.8, 1.5
Cera.board = { view = 2.1, long = 2.1, root = 0.52, free = 1.44, sat = SAT, weight = 11, pose = function(one: any, t: number): (string?, number)
	local own = one.body.own
	own.nod = hill(t, 0.12, 0.32, THROW, THROW + 0.34)
	own.sat = if t < 2 then max(0, t - SAT) else 0
	own.toss = keys({ { 0, 0 }, { THROW, 0, hold = true }, { 0.6, 0.13 }, { FREE, 0.62 }, { 0.96, 1.02 }, { 1.14, 0.85 }, { 1.32, 0.5 } }, t)
	return if t < 1.2 then "bow" else nil, if t < 1.2 then 0.2 else 0.5
end }
local function way(one: any): number -- через какое плечо разворачивается: с той же стороны, с какой подошёл
	if one.t < 0.1 and not one.hits.way then
		one.hits.way = true
		local was = one.doll.spec
		one.hits.back = was ~= nil and was.lean.Y < 0
	end
	return if one.hits.back then -1 else 1
end
function Cera.climb(one: any, t: number): (Stance.Spec, any)
	local b, k, st = one.body, one.doll.k, one.doll.d.stand
	local w = way(one)
	local ride = Saddle.sit(one)
	local l, r = horn(b, 1), horn(b, -1) -- он лицом к зверю: левая рука на правом роге зверя
	local mid = (l + r) / 2
	local s = table.clone(ride)
	local o: any = { step = true }
	-- Таз: у земли на своём месте, на рывке вынесен вверх вместе с рогами, дальше летит камнем.
	local stand0 = V3(0, st, -FRONT)
	local hang = ease((t - THROW + 0.06) / 0.3)
	local neck = Kit.bone(b, "Neck").Position
	local out = ((mid - neck) * V3(0, 1, 1)).Unit
	local held = mid + out * 1.15 + V3(0, 0.35, 0)
	local crouch = hill(t, 0.14, 0.38, THROW - 0.01, THROW + 0.12)
	if t > 0.13 and not one.hits.snort then -- зверь фыркнул и просел: сейчас бросит
		one.hits.snort = true
		local nose = one.goal * Kit.bone(b, "Head") * CF(V3(0, -1.2, -7.6) * b.s)
		Fx.burst(nose * A(-pi / 2, 0, 0.7), 5, STEAM)
		Fx.burst(nose * A(-pi / 2, 0, -0.7), 5, STEAM)
		Sound.voice(b.rig.id, "puff", one.goal.Position, 0.8)
	end
	local hip = (stand0 + V3(0, -0.85 * crouch, -0.25 * crouch)):Lerp(held, hang)
	local sit = ride.hip * k + V3(0, st, 0)
	if t < FREE then -- с какой скоростью рога его несут, с такой он и сорвётся
		if one.loose and t > one.looseAt then
			one.fling = (hip - one.loose) / (t - one.looseAt)
		end
		one.loose, one.looseAt = hip, t
	elseif t < SAT then
		local p: Vector3, v0: Vector3 = one.loose or hip, one.fling or V3(0, 40, 6)
		local long, u = SAT - one.looseAt, t - one.looseAt
		local vy = clamp(v0.Y, 28, 33)
		local g = 2 * (vy * long - (sit.Y - p.Y)) / (long * long)
		local v = u / long
		local go = (sit - p) * V3(1, 0, 1)
		hip = p + go * v + V3(0, vy * u - g * u * u / 2, clamp(v0.Z, -12, 12) * long * v * (1 - v) ^ 2)
	else
		hip = sit - V3(0, 8 * (t - SAT) * math.exp(-(t - SAT) / 0.045), 0)
	end
	local fly = hill(t, FREE - 0.08, FREE + 0.08, SAT - 0.16, SAT + 0.02)
	local spin = ease((t - FREE - 0.1) / 0.5)
	local yaw = pi * w * (1 - spin)
	local settle = ease((t - SAT + 0.06) / 0.3)
	s.hip = (hip - V3(0, st, 0)) / k
	local dive = 0.25 * crouch + 0.75 * hill(t, THROW, FREE - 0.02, FREE + 0.02, FREE + 0.26)
	s.lean = V3(dive * (1 - spin) + 0.16 * fly, yaw, 0.3 * w * sin(pi * spin)):Lerp(ride.lean, settle)
	s.back = V3(0.1 + 0.3 * crouch - 0.22 * fly + 0.5 * hill(t, SAT - 0.03, SAT + 0.09, SAT + 0.11, SAT + 0.4), 0, 0):Lerp(ride.back, ease((t - SAT - 0.12) / 0.35))
	local gulp = hill(t, 0.13, 0.24, THROW, THROW + 0.1) -- понял: вжал голову в плечи, замотал ею
	s.look = V3(yaw + 0.16 * gulp * sin(t * 34), 0.1 - 0.3 * crouch - 0.4 * gulp - 0.35 * fly * spin, 0):Lerp(ride.look, settle)
	-- Ноги: стоят, пружинят, болтаются позади, поджаты над воротником, раскрываются к седлу.
	local c, q = cos(yaw), sin(yaw)
	local function foot(side: number, from: Vector3, to: Vector3): Vector3 -- в осях, которыми он повёрнут, от таза
		local lag, tuck = hill(t, THROW + 0.02, FREE - 0.06, FREE, FREE + 0.2), hill(t, FREE + 0.02, FREE + 0.24, SAT - 0.34, SAT - 0.02)
		local f = V3((0.5 + 0.55 * tuck) * side, -2.05 + 0.25 * lag + 0.75 * tuck, 1.1 * lag - 0.35 * tuck) * k
		local p = hip + V3(f.X * c + f.Z * q, f.Y, -f.X * q + f.Z * c)
		p = from:Lerp(p, ease((t - THROW - 0.03) / 0.1))
		p = p:Lerp(to, ease((t - SAT + 0.18) / 0.22))
		return V3(p.X * side, p.Y, p.Z) / k
	end
	local stepIn = hill(t, 0.05, 0.2, 9, 10) -- шагнул в упор
	local lift = hill(t, 0.05, 0.12, 0.13, 0.22)
	s.lf = foot(-1, V3(0.55 * k, 0, -FRONT - 0.35 * stepIn), V3(-ride.lf.X, ride.lf.Y, ride.lf.Z) * k)
	s.rf = foot(1, V3(-0.55 * k, 0.4 * lift, -FRONT + 0.75 * stepIn), ride.rf * k)
	s.lt = V3(yaw, 0.15 * crouch + 0.7 * hill(t, THROW, THROW + 0.12, SAT - 0.3, SAT), 0):Lerp(ride.lt, settle)
	s.rt = V3(-yaw, 0.35 * stepIn * (1 - settle) + 0.5 * hill(t, THROW, THROW + 0.12, SAT - 0.3, SAT), 0):Lerp(ride.rt, settle)
	-- Руки: на рогах до самого рывка, потом в стороны, потом за шею.
	local wing = hill(t, FREE + 0.02, FREE + 0.2, SAT - 0.12, SAT + 0.1)
	local free = V3(0.95, 0.35 + 0.25 * sin(t * 15) * wing, -0.1)
	s.lh, s.rh = s.lh:Lerp(free, wing), s.rh:Lerp(free, wing)
	local on = (0.75 + 0.25 * ease(t / 0.12)) * (1 - ease((t - FREE) / 0.07))
	if on > 0 then
		local again = hill(t, 0.02, 0.1, 0.12, 0.22) -- перехватил рог повыше, поудобнее
		o.lh, o.rh = { at = l, n = V3(-0.3, 0.9, 0.2), w = on }, { at = r + V3(0.35, 0.45, -0.1) * again, n = V3(0.3, 0.9, 0.2), w = on }
	else
		local grab = ease((t - SAT + 0.05) / 0.22)
		if grab > 0 then
			o.lh, o.rh = { at = Kit.grip(b, -1), n = V3(-0.45, 0.85, 0.1), w = grab }, { at = Kit.grip(b, 1), n = V3(0.45, 0.85, 0.1), w = grab }
		end
	end
	return s, o
end

-- Сход: правая нога через шею, сел боком, оттолкнулся от плеча и спрыгнул в двух шагах от зверя; тот оглядывается на него.
Cera.leave = { long = 1.2, off = 0.5, feet = 0.76, pose = function(one: any, t: number): (string?, number)
	local own = one.body.own
	own.side = one.side
	own.glance = -0.75 * one.side * ease((t - 0.45) / 0.4)
	return if t < 0.95 then "kneel" else nil, if t < 0.95 then 0.32 else 0.5
end }
local SPOT = V3(6.3, 0, 0.1) -- где встаёт
local function aside(one: any): number -- у стены ближе
	return clamp((one.free or 99) - 1, 4.1, SPOT.X)
end
function Cera.spot(one: any): CFrame
	return CF(aside(one) * one.side, 0, SPOT.Z) * A(0, -one.side * pi / 2, 0)
end
function Cera.slide(one: any, t: number): (Stance.Spec, any)
	local b, k = one.body, one.doll.k
	local q = Kit.seat(b)
	local ride = Saddle.sit(one)
	local z, h = q.Z, q.Y
	local y = ride.hip.Y * k
	local X = -aside(one)
	local function v(x: number, yy: number, zz: number): Vector3
		return V3(x, yy, zz) / k
	end
	local yaw = pi / 2
	local S: { [string]: { any } } = {
		hip = { { 0, ride.hip }, { 0.18, v(-0.1, y + 0.18, z + 0.2) }, { 0.38, v(-1.0, y - 0.15, z + 0.15) }, { 0.52, v(-2.4, y - 0.7, z + 0.1) }, { 0.76, v(X + 0.5, 0.05, SPOT.Z) }, { 0.9, v(X + 0.12, -0.9, SPOT.Z) }, { 1.08, v(X, -0.1, SPOT.Z) }, { 1.28, v(X, 0, SPOT.Z) } },
		lean = { { 0, ride.lean }, { 0.18, V3(-0.2, 0.35, -0.08) }, { 0.38, V3(-0.38, yaw, 0) }, { 0.54, V3(-0.1, yaw, 0) }, { 0.76, V3(-0.05, yaw, 0) }, { 0.9, V3(0.42, yaw, 0) }, { 1.1, V3(0.04, yaw, 0) }, { 1.28, V3(0, yaw, 0) } },
		back = { { 0, ride.back }, { 0.2, V3(0.05, 0.25, 0) }, { 0.45, V3(0.3, 0, 0) }, { 0.6, V3(-0.12, 0, 0) }, { 0.76, V3(0.1, 0, 0) }, { 0.9, V3(0.4, 0, 0) }, { 1.1, V3(-0.05, 0, 0) }, { 1.28, Vector3.zero } },
		look = { { 0, ride.look }, { 0.2, V3(0.9, -0.35, 0) }, { 0.7, V3(yaw, -0.45, 0) }, { 0.95, V3(yaw, -0.2, 0) }, { 1.28, V3(yaw - 0.9, 0.2, 0) } },
		lf = { { 0, ride.lf }, { 0.25, v(2.0, h - 1.5 * k, z + 0.1) }, { 0.45, v(2.9, h - 2.2 * k, z + 0.6) }, { 0.58, v(3.3, h - 2.9 * k, z + 0.6) }, { 0.74, v(-X + 0.1, 0.05, SPOT.Z + 0.5) }, { 0.78, v(-X + 0.1, 0, SPOT.Z + 0.5), hold = true }, { 1.3, v(-X + 0.1, 0, SPOT.Z + 0.5) } },
		rf = { { 0, ride.rf }, { 0.12, v(1.5, h - 0.6 * k, z - 1.0) }, { 0.24, v(0.1, h + 0.55, z - 1.65) }, { 0.36, v(-1.7, h - 0.2 * k, z - 1.2) }, { 0.48, v(-2.9, h - 2.1 * k, z - 0.5) }, { 0.6, v(-3.5, h - 2.7 * k, z - 0.5) }, { 0.76, v(X - 0.05, 0.02, SPOT.Z - 0.5) }, { 0.8, v(X - 0.05, 0, SPOT.Z - 0.5), hold = true }, { 1.3, v(X - 0.05, 0, SPOT.Z - 0.5) } },
		lt = { { 0, ride.lt }, { 0.4, V3(yaw, 0.5, 0) }, { 0.7, V3(yaw, 0.15, 0) }, { 1.28, V3(yaw, 0, 0) } },
		rt = { { 0, ride.rt }, { 0.25, V3(-0.5, 0.9, 0) }, { 0.45, V3(-yaw, 0.5, 0) }, { 0.7, V3(-yaw, 0.15, 0) }, { 1.28, V3(-yaw, 0, 0) } },
	}
	local s = Stance.play(S :: any, t, ride)
	local o: any = { step = true }
	-- Повернулся боком: левая опёрлась позади, правая, пропустив ногу, взялась за плечо спереди; обе толкают. В полёте руки врозь, на просадке вперёд.
	o.lh = { at = Kit.grip(b, -1):Lerp(q * V3(-0.8, -0.05, 0.75), ease((t - 0.04) / 0.18)), n = V3(-0.3, 0.9, 0), w = 1 - ease((t - 0.42) / 0.14) }
	o.rh = { at = Kit.grip(b, 1):Lerp(q * V3(-0.75, 0.1, -0.85), ease((t - 0.18) / 0.18)), n = V3(-0.3, 0.9, 0), w = 1 - ease((t - 0.44) / 0.14) }
	local fly, dip = hill(t, 0.46, 0.58, 0.7, 0.86), hill(t, 0.76, 0.9, 0.92, 1.12)
	s.lh = s.lh:Lerp(V3(1.3, 0.5, -0.1), fly):Lerp(V3(0.7, -0.6, -1.1), dip)
	s.rh = s.rh:Lerp(V3(1.3, 0.5, -0.1), fly):Lerp(V3(0.7, -0.6, -1.1), dip)
	return s, o
end

-- Уходит: отвернулся, разбежался и нырнул в снег, последним под ним прячется воротник.
function Cera.depart(q: any, dt: number, tools: any): (CFrame, string?, number, boolean)
	local b = q.body
	local go = q.t - 0.45
	if go > 0 and go < 1.7 then
		q.v = min(24, q.v + 26 * dt)
		local curve = Kit.veer(q, dt, 2.6, go / 0.3)
		q.at = q.at * A(0, curve * dt, 0) * CF(0, 0, -q.v * dt)
	elseif go >= 1.7 then
		q.at = q.at * CF(0, 0, -q.v * dt)
	end
	local dive = clamp((go - 1.35) / 0.55, 0, 1)
	b.own.leap = 0.3 + 0.7 * dive
	if dive > 0.2 and not q.dug then
		q.dug = true
		Fx.burst(q.at * CF(0, 0.5, -6), 18, CLOUD)
		Fx.burst(q.at * CF(0, 0.5, -6), 18, CHUNK)
		tools.hear(q.at.Position, "snow_hit", 0.6, 0.7)
	end
	if dive >= 1 then
		q.fin = (q.fin or 0) + dt
		if q.fin % 0.08 < dt then
			Fx.burst(q.at * CF(0, 0.1, -3), 4, CLOD)
		end
	end
	local sink = -10.4 * ease(dive) - 7 * ease(((q.fin or 0) - 0.15) / 0.6)
	b.own.rise = 0
	local at = q.at * CF(0, sink + 2 * sin(pi * min(1, dive * 1.5)), 0) * A(-0.5 * sin(pi * clamp(dive * 0.9 + 0.1, 0, 1)) * (if dive > 0 then 1 else 0), 0, 0)
	return at, if dive > 0.55 then "swim" elseif dive > 0 then "air" else nil, if dive > 0 then 0.15 else 0.4, (q.fin or 0) > 0.8
end

return Cera :: Kit.Look
