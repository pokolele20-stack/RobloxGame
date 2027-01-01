--!strict
-- Ночная пантера. Характер: тень. Ходит так, что снег не скрипит; голова ниже лопаток, глаза на одной высоте, под шкурой перекатываются плечи. Ласковая, но делает вид, что случайно.
-- Садятся на неё по хвосту: один из двух хвостов ложится петлёй, игрок встаёт на него, хвост поднимает его на спину. Сходят с потягушки: пантера припадает на передние, и седок сбегает по плечу.
-- Главный миг: прыгает по осколкам луны вверх, садится на месяц и качает хвостами, пока седок смотрит сверху.
-- Как ходят пантеры на самом деле: шаг длинный и низкий, задняя лапа встаёт в след передней, круп чуть выше лопаток; в галопе спина складывается пополам и распрямляется, хвост держит равновесие.
-- Числа в мерках и радианах модели (assets/models/night_panther.json), что значит каждое, сказано в Kit.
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
	firm = true, peel = 0.3, height = 9, run = 40, touch = 0.5, fidget = true, close = 0.84, bye = true, nose = 5.4, zoom = 18.5, bounce = 13, loft = 0.18, start = 0.68, spring = 1.15, bow = 0.5,
	seat = V3(0, 5.85, 1.9), reins = true, grip = { V3(0.75, 7.1, 0.1), V3(0.7, 7, 0.35) }, wide = 1.7, hang = V3(1.7, -1.7, -0.2),
	pad = { { -0.3, 6.79, 0.40, 1.00 }, { 0, 6.88, 0.40, 1.00 }, { 0.3, 6.79, 0.40, 1.00 }, { -0.3, 6.47, 0.70, 1.00 }, { 0, 6.87, 0.70, 1.00 }, { 0.3, 6.47, 0.70, 1.00 }, { -0.3, 6.32, 1.00, 1.00 }, { 0, 6.85, 1.00, 1.00 }, { 0.3, 6.32, 1.00, 1.00 }, { -0.3, 6.12, 1.30, 1.00 }, { 0, 6.29, 1.30, 1.00 }, { 0.3, 6.12, 1.30, 1.00 }, { -0.3, 5.82, 1.60, 0.00 }, { 0, 6.27, 1.60, 1.00 }, { 0.3, 5.82, 1.60, 0.00 }, { -0.3, 5.51, 1.90, 0.00 }, { 0, 5.95, 1.90, 0.00 }, { 0.3, 5.51, 1.90, 0.00 }, { -0.3, 5.64, 2.20, 0.00 }, { 0, 5.92, 2.20, 0.00 }, { 0.3, 5.64, 2.20, 0.00 }, { -0.3, 5.45, 2.50, 0.00 }, { 0, 5.81, 2.50, 0.00 }, { 0.3, 5.43, 2.50, 0.00 }, { -0.3, 5.51, 2.80, 0.00 }, { 0, 5.80, 2.80, 0.00 }, { 0.3, 5.49, 2.80, 0.00 }, { -0.3, 5.52, 3.10, 0.00 }, { 0, 5.86, 3.10, 0.00 }, { 0.3, 5.52, 3.10, 0.00 }, { -0.3, 5.45, 3.40, 0.00 }, { 0, 5.84, 3.40, 0.00 }, { 0.3, 5.45, 3.40, 0.00 } },
	push = 1.7,
	legs = { LegFL = { tip = 1.65, heel = 0.3 }, LegFR = { tip = 1.65, heel = 0.3 }, LegBL = { tip = 2.1, heel = -0.05 }, LegBR = { tip = 2.1, heel = -0.05 } },
	gaits = {
		{ name = "walk", gait = { from = 0, rate = function(v) return 0.68 + 0.068 * v end, duty = 0.64, high = { F = 0.65, B = 0.5 }, curl = { F = 0.9, B = 0.5 }, off = { LegBL = 0, LegFL = 0.22, LegBR = 0.5, LegFR = 0.72 }, hit = 0.2 } },
		{ name = "trot", gait = { from = 11, rate = function(v) return 1.25 + 0.05 * v end, duty = 0.44, high = { F = 1, B = 0.92 }, curl = { F = 1, B = 0.65 }, off = { LegFL = 0, LegBR = 0.03, LegFR = 0.5, LegBL = 0.53 }, hit = 0.3 } },
		{ name = "gallop", gait = { from = 20, rate = function(v) return 1.72 + 0.02 * v end, duty = 0.32, high = { F = 1.3, B = 1.1 }, curl = { F = 1.3, B = 0.8 }, off = { LegBL = 0, LegBR = 0.08, LegFL = 0.46, LegFR = 0.58 }, hit = 0.5 } },
	},
	stride = {
		walk = { B = { roll0 = 0.218, flat = 0.462, from = 0.15, sl = 0.52, ext = 0.921, swing = { { -0.1, V3(0.234, -1.58, 3.33) }, { 0, V3(0.599, -1.76, 3.46) }, { 0.141, V3(0.431, -1.35, 3.41) }, { 0.419, V3(0.0572, -1.72, 2.41) }, { 0.648, V3(0.104, -1.86, 1.4) }, { 0.91, V3(-0.368, -2.14, 1.05) }, { 1, V3(0.218, -2.13, -0.00025) }, { 1.1, V3(-0.371, -2.2, 1.54) } } }, F = { roll0 = 0.151, flat = 0.57, from = 0.15, sl = 0.13, ext = 0.92, swing = { { -0.1, V3(1.2, -1.85, 2.85) }, { 0, V3(1.1, -2.14, 2.69) }, { 0.155, V3(1.48, -1.81, 2.9) }, { 0.49, V3(1.54, -1.85, 2.05) }, { 0.665, V3(0.826, -2.11, 1.01) }, { 0.91, V3(0.176, -1.83, 0.215) }, { 1, V3(0.151, -2.76, -0.000552) }, { 1.1, V3(0.175, -1.77, 0.664) } } } },
		trot = { B = { roll0 = 0.14, flat = 0.39, from = 0.36, sl = 0.34, ext = 0.921, swing = { { -0.1, V3(0.544, -1.58, 3.3) }, { 0, V3(0.438, -1.85, 3.41) }, { 0.09, V3(0.8, -1, 3.42) }, { 0.381, V3(1.76, -0.951, 2.39) }, { 0.71, V3(0.635, -1.43, 1.73) }, { 0.91, V3(-0.203, -2.41, 1.83) }, { 1, V3(0.14, -2.32, 0.000248) }, { 1.1, V3(-0.21, -2.34, 2.8) } } }, F = { roll0 = 0.108, flat = 0.593, from = 0.15, sl = 0.0493, ext = 0.921, swing = { { -0.1, V3(0.716, -1.82, 2.82) }, { 0, V3(0.872, -2.19, 2.66) }, { 0.202, V3(1.43, -1.7, 2.96) }, { 0.546, V3(1.46, -1.73, 1.99) }, { 0.664, V3(0.9, -2.01, 1.18) }, { 0.91, V3(-0.193, -1.52, -0.0473) }, { 1, V3(0.108, -2.8, -0.000805) }, { 1.1, V3(-0.195, -1.39, 0.897) } } } },
		gallop = { B = { roll0 = 0.0424, flat = 0.6, from = 0.15, sl = -0.000327, ext = 0.922, swing = { { -0.1, V3(0.0734, -0.852, 3.18) }, { 0, V3(0.784, -1.54, 3.57) }, { 0.275, V3(1.78, -1.45, 2.82) }, { 0.463, V3(1.63, -0.928, 2.07) }, { 0.82, V3(-0.378, -1.87, 1.23) }, { 0.91, V3(-1.19, -1.57, 0.801) }, { 1, V3(0.0424, -2.29, 0.000161) }, { 1.1, V3(-1.19, -1.14, 2.94) } } }, F = { roll0 = 0.14, flat = 0.483, from = 0.221, sl = 0.0553, ext = 0.954, swing = { { -0.1, V3(-0.574, -1.18, 2.78) }, { 0, V3(0.937, -1.46, 3.25) }, { 0.377, V3(1.8, -1.57, 2.71) }, { 0.505, V3(1.73, -1.8, 2.1) }, { 0.82, V3(0.52, -2.47, 2.22) }, { 0.91, V3(-0.875, -2.41, 2.64) }, { 1, V3(0.14, -3.41, -0.0629) }, { 1.1, V3(-0.882, -1.93, 4.7) } } } },
	},
	soft = {
		TailL1 = { 2, 0.4, 0.4 }, TailL2 = { 1.8, 0.36, 0.5 }, TailL3 = { 1.6, 0.32, 0.6 }, TailR1 = { 2.1, 0.4, 0.4 }, TailR2 = { 1.7, 0.36, 0.5 }, TailR3 = { 1.5, 0.32, 0.6 },
		EarL = { 3.6, 0.35, 0.7 }, EarR = { 3.4, 0.35, 0.7 },
	},
	lay = { { "TailL1", "TailL2", 0.5 }, { "TailL2", "TailL3", 0.5 }, { "TailL3" }, { "TailR1", "TailR2", 0.5 }, { "TailR2", "TailR3", 0.5 }, { "TailR3" } },
	poses = {},
}
local P = Beast.poses

local function ears(o: Kit.Pose, back: number, out: number)
	o.EarL, o.EarR = V3(back, 0, out), V3(back, 0, -out)
end
-- Хвосты: low опущены, tip куда смотрят кончики (1 назад, 0 вверх: вверх они закрывают седока от камеры), out разведены, sway машут; правый отстаёт от левого, кончик от корня.
local function tails(o: Kit.Pose, low: number, tip: number, out: number, sway: number, t: number)
	for n, side in { "L", "R" } do
		local way, q = if n == 1 then -1 else 1, t - 0.7 * (n - 1)
		o["Tail" .. side .. "1"] = V3(low + 0.04 * sin(q * 1.3), way * out + sway * sin(q), 0)
		o["Tail" .. side .. "2"] = V3(0.5 * tip, way * 0.3 * out + 1.1 * sway * sin(q - 0.9), 0)
		o["Tail" .. side .. "3"] = V3(0.75 * tip, -way * 0.5 * out + 1.3 * sway * sin(q - 1.9), 0)
	end
end
local function flick(t: number, every: number, at: number, long: number): number -- дёрнула
	local u = (t % every - at) / long
	return if u > 0 and u < 1 then sin(u * pi) * sin(u * 15) else 0
end

-- Стоит: почти не дышит, плечи расслаблены, следит за чем-то одними ушами.
local function rest(o: Kit.Pose, _: number, i: Kit.Info)
	local t = i.t
	local breath, lean = sin(t * 1.5), sin(t * 0.55)
	o.x, o.y, o.roll = 0.1 * lean, -0.2 + 0.04 * breath, -0.025 * lean
	o.arch, o.pitch, o.swell = 0.02 + 0.015 * breath, 0.01 * sin(t * 0.5), 0.03 + 0.04 * breath
	o.neck = -0.14 + 0.03 * breath + 0.03 * sin(t * 0.37)
	o.look, o.tilt = 0.24 * sin(t * 0.4) + 0.08 * sin(t * 0.9 + 1), 0.05 * sin(t * 0.63 + 2)
	o.nose, o.jaw = 0.02 + 0.03 * sin(t * 0.55), 0.04
	ears(o, 0, 0)
	o.EarL += V3(0, 0.55 * flick(t, 3.3, 0, 0.3), 0)
	o.EarR += V3(0, 0.55 * flick(t, 4.7, 1, 0.28), 0)
	tails(o, 0.24, 0.85, 0.34, 0.16, t * 1.4)
end
-- Круг 13 с: вылизала лапу и провела ею за ухом; потом замерла и проводила взглядом кого-то невидимого.
function P.idle(o: Kit.Pose, p: number, i: Kit.Info)
	rest(o, p, i)
	local t = (i.t + 7) % 13
	local paw, lick, hunt = hill(t, 0.5, 1.1, 3.1, 3.7), hill(t, 1.1, 1.4, 2.3, 2.6), hill(t, 7, 7.25, 9.6, 10.2)
	local wash = paw * (1 - lick) * hill(t, 2.3, 2.6, 3.1, 3.5)
	if paw > 0 then
		o.fFR = ease(paw * 2.5)
		o.FR = V3(-0.45, 1.2 + 0.12 * lick * sin(t * 13), -1.1 + 0.3 * wash * sin(t * 9)) * paw
		o.cFR = 0.95 * paw
	end
	o.x -= 0.3 * paw
	o.roll += 0.05 * paw
	o.neck += -0.22 * paw + 0.04 * lick * sin(t * 13) + 0.05 * hunt
	o.nose += -0.35 * paw + 0.07 * lick * sin(t * 13 + 0.6) - 0.05 * wash * sin(t * 9) + 0.05 * hunt
	o.look = o.look * (1 - max(paw, hunt)) + 0.28 * paw + hunt * keys({ { 7, 0 }, { 7.3, 0.55 }, { 8.1, 0.6 }, { 9.3, -0.5 }, { 10.2, 0 }, { 11, 0 } }, t)
	o.tilt += 0.18 * wash * sin(t * 9 + 1)
	o.jaw += 0.18 * lick * (0.5 + 0.5 * sin(t * 13 + 1))
	o.y -= 0.12 * hunt
	ears(o, 0.12 * paw - 0.2 * hunt, 0.15 * paw)
end
function P.walk(o: Kit.Pose, p: number, i: Kit.Info)
	o.y = -0.3 + 0.06 * wave(p, 0.12, 2)
	o.pitch, o.roll = -0.03 + 0.02 * wave(p, 0.2, 2), 0.06 * wave(p, 0.05)
	o.x, o.bend = -0.12 * wave(p, 0.05), 0.1 * wave(p, 0.3)
	o.twist, o.arch = 0.07 * wave(p, 0.28), 0.03 * wave(p, 0.4, 2) -- twist: лопатки ходят поочерёдно
	o.neck, o.nose = -0.34 + 0.05 * wave(p, 0.32, 2), 0.06
	o.look, o.tilt, o.jaw = -0.05 * wave(p, 0.3), 0.03 * wave(p, 0.55), 0.04
	o.BL, o.BR, o.FL, o.FR = V3(0, 0, 1.83), V3(0, 0, 1.83), V3(0, 0, 2.48), V3(0, 0, 2.48)
	ears(o, 0.05, 0)
	tails(o, 0.24, 0.85, 0.32, 0.14, TAU * p)
	local _ = i
end
function P.trot(o: Kit.Pose, p: number, i: Kit.Info)
	o.y = -0.34 + 0.15 * wave(p, 0.44, 2)
	o.pitch, o.roll = -0.03 + 0.02 * wave(p, 0.3, 2), 0.04 * wave(p, 0.2)
	o.bend, o.arch = 0.08 * wave(p, 0.25), 0.04 + 0.03 * wave(p, 0.4, 2)
	o.neck, o.nose = -0.32 + 0.05 * wave(p, 0.55, 2), 0.05
	o.jaw = 0.06
	o.BL, o.BR, o.FL, o.FR = V3(0, 0, 1.53), V3(0, 0, 1.53), V3(0, 0, 2.22), V3(0, 0, 2.22)
	ears(o, 0.15, 0)
	tails(o, 0.16, 0.85, 0.3, 0.1, TAU * p)
	local _ = i
end
-- Галоп: складывается пополам, задние обгоняют передние; толчок, и вся вытянулась в струну.
function P.gallop(o: Kit.Pose, p: number, i: Kit.Info)
	local on = 0.8 + 0.2 * clamp((i.speed - 20) / 20, 0, 1)
	o.y = -0.36 + on * (0.14 * wave(p, 0.93) + 0.18 * wave(p, 0.92, 2))
	o.z = -0.14 * wave(p, 0.35)
	o.pitch = -0.04 + on * 0.13 * wave(p, 0.3)
	o.arch = on * 0.42 * wave(p, 0.91)
	o.roll = 0.035 * wave(p, 0.05)
	o.BL, o.BR, o.FL, o.FR = V3(0, 0, 2.75), V3(0, 0, 2.75), V3(0, 0, 2.65), V3(0, 0, 2.65)
	o.neck = -0.4 + 0.1 * wave(p, 0.86)
	o.nose, o.jaw = 0.08, 0.1 + 0.05 * wave(p, 0.1)
	ears(o, 0.5, 0.1)
	tails(o, 0.06 + 0.16 * wave(p, 0.6), 0.85 - 0.15 * wave(p, 0.72), 0.26, 0.05, TAU * p)
end

-- Прыжок: own.leap от толчка (0) до земли (1). Кошачий: вытянулся весь, передние лапы вперёд с раскрытой пятернёй, приземляется мягко, на передние, спина складывается.
local FRONT = { { 0, V3(0, 1.1, -0.3) }, { 0.22, V3(0, 1.8, -1.3) }, { 0.5, V3(0, 1.4, -2.1) }, { 0.8, V3(0, 0.45, -1.8) }, { 1, V3(0, 0, -1.1) } }
local BACK = { { 0, V3(0, 0.1, 1.3) }, { 0.3, V3(0, 0.9, 1.9) }, { 0.55, V3(0, 1.3, 1.5) }, { 0.85, V3(0, 1.1, -0.2) }, { 1, V3(0, 0.6, -1.1) } }
function P.air(o: Kit.Pose, _: number, i: Kit.Info)
	local u = i.own.leap or 0.5
	o.fFL, o.fFR, o.fBL, o.fBR = 1, 1, 1, 1
	o.FL, o.FR = keys(FRONT, u), keys(FRONT, u - 0.05)
	o.BL, o.BR = keys(BACK, u), keys(BACK, u - 0.06)
	o.cFL = keys({ { 0, 1.2 }, { 0.3, 0.8 }, { 0.6, 0.2 }, { 1, -0.1 } }, u)
	o.cFR = o.cFL
	o.cBL = keys({ { 0, 0.7 }, { 0.4, 1.1 }, { 0.75, 0.6 }, { 1, 0.1 } }, u)
	o.cBR = o.cBL
	o.pitch = keys({ { 0, 0.24 }, { 0.3, 0.2 }, { 0.6, -0.04 }, { 0.9, -0.18 }, { 1, -0.18 } }, u)
	o.arch = keys({ { 0, -0.1 }, { 0.4, -0.16 }, { 0.75, 0.1 }, { 1, 0.24 } }, u)
	o.y = keys({ { 0, -0.65 }, { 0.2, -0.4 }, { 0.46, 0.06 }, { 1, -0.1 } }, u)
	o.neck, o.nose, o.jaw = keys({ { 0, -0.15 }, { 0.5, -0.4 }, { 1, -0.2 } }, u), keys({ { 0, 0.1 }, { 0.6, -0.12 }, { 1, -0.05 } }, u), 0.12
	ears(o, 0.6, 0.12)
	tails(o, keys({ { 0, 0.25 }, { 0.5, -0.1 }, { 1, -0.3 } }, u), 0.8, 0.35, 0.06, i.t * 6) -- к земле хвост идёт вверх: держит равновесие
end
function P.land(o: Kit.Pose, p: number, i: Kit.Info)
	rest(o, p, i)
	o.y -= 0.75
	o.FL, o.FR = V3(0.1, 0, -0.35), V3(0.1, 0, -0.2)
	o.neck -= 0.1
	tails(o, 0.2, 0.8, 0.35, 0.14, i.t * 3)
end

-- Принимает седока: own.load вес игрока на бедре, own.watch смотрит на игрока, own.stretch потягивается на сходе, own.aside убрала хвосты от игрока (finish). Всё от 0 до 1, ведут посадка и сход.
function P.lie(o: Kit.Pose, _: number, i: Kit.Info)
	local own, side = i.own, i.own.near or -1
	local breath = sin(i.t * 1.5)
	local load, watch, stretch = own.load or 0, own.watch or 0, own.stretch or 0
	local low = 1 - stretch
	o.y = (-1.95 + 0.04 * breath) * low - 1.5 * stretch - 0.06 * load
	o.z = 0.55 * stretch
	o.pitch, o.arch = -0.03 * low - 0.3 * stretch, 0.03 * low - 0.2 * stretch
	o.roll = side * 0.05 * load
	o.FL, o.FR = V3(0.15, 0, -1.3) * low + V3(0.2, 0, -2.1) * stretch, V3(0.15, 0, -1.05) * low + V3(0.2, 0, -1.9) * stretch
	o.BL, o.BR = V3(0.45, 0, -0.45) * low + V3(0.2, 0, 0.2) * stretch, V3(0.45, 0, -0.25) * low + V3(0.2, 0, 0.35) * stretch
	o.neck = -0.1 + 0.03 * breath + 0.12 * watch + 0.3 * stretch + 0.14 * (own.yawn or 0)
	o.nose = 0.02 + 0.06 * watch + 0.2 * stretch + 0.24 * (own.yawn or 0)
	o.look = side * -0.85 * watch + 0.1 * sin(i.t * 0.7)
	o.tilt = side * 0.14 * watch
	o.jaw = 0.04 + 1.15 * stretch * (own.yawn or 0)
	ears(o, 0.45 * stretch, 0.1)
	local pull = own.pull or 0 -- второй, глубокий прогиб: вес уходит назад, грудь к снегу, мышцы дрожат
	o.z += 0.45 * pull
	o.y -= 0.16 * pull
	o.pitch -= (0.09 + 0.006 * sin(i.t * 46)) * pull
	o.arch -= 0.09 * pull
	o.neck += 0.16 * pull
	tails(o, 0.34 - 0.5 * stretch - 0.22 * pull, 0.9 - 0.5 * stretch + 0.5 * pull, 0.4 + 0.35 * pull, 0.1 + 0.2 * stretch, i.t * (1.6 + 2.4 * stretch))
end
-- Трюк. own.trick от 0 до 1. Увидела в небе осколок луны, припала, прыгнула на него, с него выше, и под лапами сгустился месяц; он качает её, как гамак. Он рассыпается звёздами, пантера падает на четыре лапы и делает вид, что так и было задумано.
local LONG = 5
local G = 36 -- тяжесть та же, что на бегу, мерки модели за секунду в квадрате
local STEP, SIDE, MOON, ROUND = 2.1, 1, 4.6, 6 -- высота осколка и насколько он сбоку, высота месяца, радиус его дуги
local WAY: { any } = { { 0, 0, 0 }, { 0.22, 0.05, 0 }, { 0.56, -1.05, 0 } } -- высота тела: { время, высота, скорость } для Kit.herm
local function jump(ext: number, high: number): (number, number) -- из присяда: оторвалась на ext, верх на high
	local a = WAY[#WAY]
	local v = math.sqrt(2 * G * (high - ext))
	local off = a[1] + 2 * (ext - a[2]) / v
	table.insert(WAY, { off, ext, v })
	return off, off + v / G
end
local function fall(top: number, high: number, ext: number, soak: number): number -- падает с high в миг top, коснулась на ext, просела до soak
	local w = math.sqrt(2 * G * (high - ext))
	local on = top + w / G
	table.insert(WAY, { on, ext, -w })
	table.insert(WAY, { on + 2 * (ext - soak) / w, soak, 0 })
	return on
end
local OFF1, TOP1 = jump(0.35, STEP + 0.75)
local ON1 = fall(TOP1, STEP + 0.75, STEP + 0.1, STEP - 0.75)
local OFF2, TOP2 = jump(STEP + 0.35, MOON + 0.7)
local ON2 = fall(TOP2, MOON + 0.7, MOON + 0.1, MOON - 1.35)
local DROP = 3.72 -- месяц рассыпался
table.insert(WAY, { ON2 + 1, MOON - 1.5, 0 })
table.insert(WAY, { DROP, MOON - 1.5, 0 })
local HIT = fall(DROP, MOON - 1.5, 0.05, -1.3)
table.insert(WAY, { HIT + 0.52, 0, 0 })
table.insert(WAY, { 9, 0, 0 })
local function rock(t: number): number -- месяц качается, всё тише
	return if t < ON2 then 0 else 0.24 * sin((t - ON2) * 4.4) * math.exp(-0.25 * (t - ON2)) * ease((t - ON2) / 0.25)
end
local function dip(t: number, on: number): number -- осколок и месяц проседают под весом
	return if t < on then 0 else -0.32 * sin(min(1, (t - on) / 0.45) * pi)
end
local function between(t: number, on: number, off: number): number -- лапа стоит с on до off; подлетая и отрываясь, переходит плавно
	return ease((t - on + 0.17) / 0.17) * (1 - ease((t - off) / 0.15))
end
function P.trick(o: Kit.Pose, p: number, i: Kit.Info)
	local own = i.own
	local t = (own.trick or 0) * LONG
	rest(o, p, i)
	local calm = 1 - hill(t, 0, 0.25, LONG - 0.35, LONG - 0.02)
	local up: number = Kit.herm(WAY, t)
	local spy, crouch = hill(t, 0.04, 0.24, 0.42, 0.6), hill(t, 0.25, 0.5, OFF1 - 0.06, OFF1 + 0.04)
	local one, two = hill(t, OFF1 - 0.12, OFF1 + 0.02, OFF1 + 0.1, ON1), hill(t, OFF2 - 0.1, OFF2 + 0.02, OFF2 + 0.1, ON2)
	local sat = hill(t, ON2, ON2 + 0.4, DROP - 0.06, DROP + 0.06)
	local drop = hill(t, DROP - 0.02, DROP + 0.1, HIT, HIT + 0.24)
	local proud = hill(t, HIT + 0.22, HIT + 0.42, LONG - 0.2, LONG)
	local wag = hill(t, 0.3, 0.42, 0.56, 0.64) * sin((t - 0.3) * 26)
	own.steps, own.soar = t, max(up, 0)
	o.y = o.y * (1 - 0.5 * ease(up)) + up
	o.x = o.x * calm + 0.1 * wag + SIDE * hill(t, OFF1, ON1 - 0.05, OFF2, ON2 - 0.05)
	o.yaw = 0.05 * wag - 0.16 * one + 0.2 * two
	o.roll = o.roll * calm - 0.1 * one + 0.12 * two + 0.5 * drop * sin((t - DROP) * 15) * (1 - ease((t - DROP) / 0.4))
	local sway = rock(t)
	o.z = 0.25 * crouch + 0.2 * sat
	o.pitch += 0.05 * spy - 0.06 * crouch + 0.34 * hill(t, OFF1 - 0.12, OFF1 + 0.02, OFF1 + 0.12, ON1 - 0.02) + 0.36 * hill(t, OFF2 - 0.12, OFF2 + 0.02, OFF2 + 0.14, ON2 - 0.02) + sway - 0.14 * drop
	o.arch += 0.06 * crouch - 0.16 * (one + two) + 0.12 * sat + 0.16 * drop + 0.12 * hill(t, HIT, HIT + 0.08, HIT + 0.12, HIT + 0.45)
	o.neck = o.neck * calm + 0.25 * spy - 0.14 * crouch - 0.1 * (one + two) - 0.02 * sat - 0.1 * drop
	o.nose = o.nose * calm + 0.4 * spy + 0.22 * crouch + 0.2 * hill(t, ON1, ON1 + 0.1, OFF2, OFF2 + 0.2) - 0.1 * drop + 0.16 * proud
	o.look = o.look * calm + 0.15 * spy - 0.6 * sat * hill(t, ON2 + 0.35, ON2 + 0.6, ON2 + 1, ON2 + 1.25) + 0.45 * proud
	o.tilt = o.tilt * calm - 0.16 * sat * hill(t, ON2 + 0.35, ON2 + 0.6, ON2 + 1, ON2 + 1.25) + 0.1 * proud
	o.jaw = 0.05 + 0.5 * hill(t, DROP + 0.04, DROP + 0.14, HIT, HIT + 0.1)
	ears(o, -0.1 * spy - 0.15 * crouch + 0.35 * (one + two) + 0.5 * drop, 0.08 + 0.1 * sat)
	-- Хвосты: в прыжке струной, на месяце свисают и качаются маятником навстречу друг другу, в падении трубой.
	tails(o, 0.24 - 0.1 * crouch - 0.3 * (one + two) + 0.5 * sat - 0.45 * drop, 0.85 - 0.2 * drop - 0.25 * sat, 0.34 + 0.45 * drop, 0.1 + 0.3 * crouch + 0.22 * sat, t * (if sat > 0 then 4.4 else 8))
end
Beast.trick = { long = LONG, sound = (OFF2 - 0.05) / LONG, event = "soft", high = MOON - 0.7 }

-- Лапы в трюке: стоят на снегу, на осколке, на месяце; между ними поджаты к телу. Места в осях земли переводятся в оси тела.
local NEAR, FAR = { 0.75, 0.3, 0.1 }, { 0.3, 0.1, 0 } -- насколько отвести хвост у игрока и дальний, по звеньям
local TUCK = { V3(0, 1.5, -0.9), V3(0, 1.1, -0.4) } -- передние и задние в полёте, сдвиг от места лапы стоя
function Beast.finish(o: any, b: Kit.Body, dt: number)
	local own, s = b.own, b.s
	own.off = (own.off or 0) + ((own.aside or 0) - (own.off or 0)) * (1 - math.exp(-dt * 8))
	if own.off > 0.01 then -- игрок рядом: оба хвоста уходят на другую сторону и назад и машут там
		local away = -(own.near or -1)
		for n, side in { "L", "R" } do
			local near = (if n == 1 then -1 else 1) ~= away
			for k, turn in (if near then NEAR else FAR) do
				local key = "Tail" .. side .. k
				local more = if near then 0.25 elseif k == 1 then 0.45 else 0.1 -- тянется, хвосты вверх: ближний заслонил бы игрока от камеры
				o[key] = (o[key] or V3()) + V3(0, (turn + more * (own.stretch or 0)) * away, 0) * own.off
			end
		end
	end
	local t: number = own.steps or 0
	if b.state ~= "trick" then
		own.steps, t = 0, 0
	end
	if t < OFF1 - 0.05 or t > HIT + 0.02 then
		return
	end
	local hinge = CF(b.homes.Chest)
	local at = CF((o.x or 0) * s, (o.y or 0) * s + b.bob, (o.z or 0) * s) * hinge * A((o.pitch or 0) + (o.arch or 0) / 2, (o.yaw or 0) - (o.bend or 0) * 0.4, o.roll or 0) * hinge:Inverse()
	local sway = rock(t)
	local swing = CF(0, MOON + ROUND + dip(t, ON2), 0) * A(sway, 0, 0) * CF(0, -ROUND - MOON, 0)
	for _, l in b.legs do
		local late = (if l.front then -0.05 else 0.05) + (if l.side < 0 then 0 else 0.03) -- передние отрываются и садятся раньше
		local home = l.a / s
		local q = TUCK[if l.front then 1 else 2] * V3(l.side, 1, 1) * s
		local reach = hill(t, OFF1, OFF1 + 0.14, ON1 - 0.28, ON1 - 0.14) + hill(t, OFF2, OFF2 + 0.14, ON2 - 0.28, ON2 - 0.14)
		q = q:Lerp(V3(0, if l.front then 0.7 else 0.25, if l.front then -1.7 else 1.5) * s, 0.55 * hill(t, OFF1 - 0.02, OFF1 + 0.08, OFF1 + 0.16, ON1 - 0.2) + 0.55 * hill(t, OFF2 - 0.02, OFF2 + 0.08, OFF2 + 0.16, ON2 - 0.2)) * (0.45 + 0.55 * clamp(reach, 0, 1))
		q = q:Lerp(V3(0, -0.35, if l.front then -0.5 else 0.1) * s, hill(t, DROP + 0.05, DROP + 0.22, 9, 10)) -- к земле тянется всеми четырьмя
		local function hold(place: Vector3, w: number)
			q = q:Lerp(at:Inverse() * (place * s + V3(0, l.a.Y, 0)) - l.a, w)
		end
		hold(V3(home.X, 0, home.Z), between(t, -1, OFF1 + late))
		hold(V3(SIDE + 0.6 * l.side, STEP + dip(t, ON1), if l.front then -1.1 else 1.5), between(t, ON1 + late, OFF2 + late))
		local z = if l.front then -2.5 else 2.9
		hold(swing * V3(0.95 * l.side, MOON + ROUND - math.sqrt(ROUND * ROUND - z * z), z), between(t, ON2 + late, DROP + 0.02 - late))
		hold(V3(home.X * 1.05, 0, home.Z - 0.15), ease((t - HIT + 0.1) / 0.1))
		o["f" .. l.key] = 1
		o[l.key] = V3(q.X * l.side, q.Y, q.Z) / s
		local air = 1 - max(between(t, -1, OFF1 + late), between(t, ON1 + late, OFF2 + late), between(t, ON2 + late, DROP + 0.02 - late), ease((t - HIT + 0.1) / 0.1))
		o["c" .. l.key] = (if l.front then 0.7 else 0.75) * air + (o.pitch or 0) + (o.arch or 0) / 2
	end
end

local PALE, GOLD, VIOLET = Color3.fromHex("FFF6CF"), Color3.fromHex("FFE48A"), Color3.fromHex("C86BFF")
local STAR: Make.Burst = { color = PALE, color2 = GOLD, size = 0.5, life = 0.8, speed = 7, spread = 80, gravity = 9 }
local DUSK: Make.Burst = { color = VIOLET, color2 = Color3.fromHex("5B3FC0"), size = 0.45, life = 0.6, speed = 6, spread = 70, gravity = 3 }
-- Месяц: дуга из гранёных кусков, толстая посередине и острая на концах. grow: сколько выросло, gone: сколько рассыпалось.
local function crescent(one: any, tools: any, name: string, count: number, at: CFrame, radius: number, half: number, thick: number, wide: number, grow: number, gone: number)
	local s = one.body.s
	for k = 1, count do
		local key = name .. k
		if grow <= 0.02 or gone >= 1 then
			tools.bare(one, key)
			continue
		end
		local u = (k - 0.5) / count * 2 - 1
		local a = u * half * (0.4 + 0.6 * grow)
		local fat = thick * cos(u * pi / 2) ^ 0.75 * grow * (1 - gone) + 0.05
		local off = gone * (2 - gone)
		local place = at * A(-a, 0, 0) * CF((k % 3 - 1) * 1.6 * off, -(radius + fat / 2 - 0.06) * s - 2.2 * off * gone, 0) * A(off * 3 * (k % 2 - 0.5), off * 2, 0)
		local long = 2 * half * radius / count * 1.5 * (0.4 + 0.6 * grow) * (1 - gone)
		tools.lump(one, key, V3(wide * (0.45 + 0.55 * cos(u * pi / 2)) * grow * (1 - gone) + 0.05, fat, long) * s, place, if k % 2 == 0 then GOLD else PALE).Material = Enum.Material.Neon
	end
end
function Beast.stunt(one: any, u: number, s: Stance.Spec, hands: any, _: number, tools: any)
	local t, b = u * LONG, one.body
	local base: CFrame = one.at
	local own, k = b.own, b.s
	local sway = rock(t)
	crescent(one, tools, "shard", 5, base * CF(SIDE * k, (STEP + 3 + dip(t, ON1)) * k, 0.2 * k), 3, 0.75, 0.8, 1.9, ease((t - 0.3) / 0.35), ease((t - OFF2 - 0.03) / 0.4))
	crescent(one, tools, "moon", 13, base * CF(0, (MOON + ROUND + dip(t, ON2)) * k, 0) * A(sway, 0, 0), ROUND, 1.2, 1.7, 2.3, ease((t - TOP2 + 0.24) / 0.36), ease((t - DROP + 0.02) / 0.4))
	local fly1, fly2 = hill(t, OFF1 - 0.1, OFF1 + 0.06, ON1 - 0.1, ON1 + 0.06), hill(t, OFF2 - 0.1, OFF2 + 0.06, ON2 - 0.1, ON2 + 0.06)
	local sat, drop = hill(t, ON2 + 0.25, ON2 + 0.6, DROP - 0.05, DROP + 0.06), hill(t, DROP, DROP + 0.12, HIT - 0.02, HIT + 0.14)
	local thump = hill(t, HIT + 0.03, HIT + 0.15, HIT + 0.18, HIT + 0.45) + 0.5 * hill(t, ON1, ON1 + 0.08, ON1 + 0.1, ON1 + 0.25) + 0.5 * hill(t, ON2, ON2 + 0.1, ON2 + 0.14, ON2 + 0.4)
	-- Прыжок: прижался к гриве. Месяц: откинулся и тянется рукой к звёздам. Падение: обе руки вверх.
	s.back += V3(0.3 * (fly1 + fly2) - 0.24 * sat - 0.12 * drop + 0.26 * thump, 0.12 * sat, 0.1 * sat * sin(t * 4.4 - 0.5) - 0.1 * fly1 + 0.1 * fly2)
	s.look += V3(0.2 * sat, 0.25 * hill(t, 0.06, 0.3, 0.45, 0.65) + 0.1 * (fly1 + fly2) + 0.42 * sat - 0.3 * drop - 0.15 * thump, 0.1 * sat)
	hands.rh = { free = max(sat, drop) }
	hands.lh = { free = drop }
	local wave_ = 0.12 * sin(t * 7)
	s.rh = s.rh:Lerp(V3(0.55 + wave_, 1.7, -0.7), sat):Lerp(V3(0.75, 1.75 + wave_, -0.2), drop)
	s.lh = s.lh:Lerp(V3(0.75, 1.75 - wave_, -0.2), drop)
	Saddle.rest(one, s, 0.3 * hill(t, DROP, DROP + 0.2, DROP + 0.22, HIT + 0.2))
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
	local shard, moon = base * CF(SIDE * k, STEP * k, 0), base * CF(0, MOON * k, 0)
	on(0.3, function()
		Fx.burst(shard, 8, STAR)
	end)
	on(OFF1, function()
		tools.puff((base * CF(0, 0.2, 2)).Position, 0.5)
		tools.hear(base.Position, "jump", 1.15, 0.7)
	end)
	on(ON1, function()
		Kit.hit(b, 1 * k)
		Fx.burst(shard, 12, STAR)
		tools.hear(base.Position, "crystal", 1.25, 0.6)
	end)
	on(OFF2 + 0.05, function()
		Fx.burst(shard, 16, STAR)
		Fx.burst(shard, 8, DUSK)
	end)
	on(ON2, function()
		Kit.hit(b, 1.2 * k)
		for a = -2, 2 do
			Fx.burst(moon * CF(0, 0.25 * a * a, 1.6 * a), 5, STAR)
		end
		tools.hear(base.Position, "crystal", 0.9, 0.7)
	end)
	on(DROP, function()
		for a = -3, 3 do
			Fx.burst(moon * CF(0, 0.2 * a * a, 1.5 * a), 7, if a % 2 == 0 then STAR else DUSK)
		end
		Sound.voice(one.look.voice or b.rig.id, "puff", base.Position, 1)
	end)
	on(HIT, function()
		Kit.hit(b, 3 * k)
		tools.puff((base * CF(0, 0.3, -1.5)).Position, 0.9)
		tools.puff((base * CF(0, 0.3, 2.6)).Position, 0.8)
		tools.hear(base.Position, "land", 1.05, 0.7)
	end)
end

-- Посадка. Пантера лежит и смотрит через плечо; хвосты убирает на другую сторону. Он хватается за гриву, встаёт левой ногой на согнутое заднее бедро, перекидывает правую и садится.
local SAT = 1.36
local STAND = 2.3 -- где стоит игрок вдоль зверя, studs: против заднего бедра
local function bedside(one: any): number
	return one.look.wide + 2.1 + 0.5 * max(0, one.doll.k - 1)
end
function Beast.berth(one: any): CFrame
	return A(0, -one.side * pi / 2, 0) * CF(-one.side * bedside(one), 0, -STAND)
end
local function manners(one: any)
	local own = one.body.own
	own.near, own.aside, own.load, own.watch, own.stretch, own.yawn, own.pull = one.side, 1, 0, 0, 0, 0, 0
	return own
end
Beast.board = { long = 1.85, root = 0.7, free = 1.46, sat = SAT, weight = 7, pose = function(one: any, t: number): (string?, number)
	local own = manners(one)
	own.watch = 1 - ease((t - 0.55) / 0.35)
	own.load = hill(t, 0.5, 0.66, 0.92, 1.1)
	own.aside = 1 - ease((t - 1.5) / 0.3)
	return if t < SAT + 0.04 then "lie" else nil, if t < SAT then 0.3 else 0.42
end }
local RUFF = { V3(-1.3, 6.9, -0.2), V3(-0.75, 6.75, 0.9) } -- за что держится: левая за гриву на плече, правая за холку; мерки модели
local function ruff(one: any, n: number): Vector3 -- в осях зверя, X в сторону игрока: в минус
	local b = one.body
	local left = one.side < 0
	local p = Kit.bone(b, "Chest") * (RUFF[n] * (if left then V3(1, 1, 1) else V3(-1, 1, 1)) * b.s - b.homes.Chest)
	return V3(if left then p.X else -p.X, p.Y, p.Z)
end
local function thigh(one: any): Vector3 -- бедро лежащей, на которое ступает
	local b, left = one.body, one.side < 0
	local key = if left then "LegBL1" else "LegBR1"
	local p = Kit.bone(b, key) * (V3(2.1 * one.side, 3.68, 2.2) * b.s - b.homes[key])
	return V3(-abs(p.X), p.Y, p.Z)
end
type Trip = { [string]: { any } }
function Beast.climb(one: any, t: number): (Stance.Spec, any)
	local b, k, st = one.body, one.doll.k, one.doll.d.stand
	local q = Kit.seat(b)
	local ride = Saddle.sit(one)
	local z, h = q.Z, q.Y
	local y = ride.hip.Y * k
	local X, Z = -bedside(one), STAND
	local r, g, g2 = thigh(one), ruff(one, 1), ruff(one, 2)
	local function v(x: number, yy: number, zz: number): Vector3
		return V3(x, yy, zz) / k
	end
	local up = r.Y - 0.25 * k -- на бедре стоит, чуть согнув колено
	local S: Trip = {
		hip = { { 0, v(X, 0, Z) }, { 0.2, v(X + 0.2, -0.05, Z) }, { 0.4, v(X + 0.35, -0.45, Z), hold = true }, { 0.58, v((X + r.X) / 2, max(0.2, up * 0.45), (Z + r.Z) / 2) }, { 0.78, v(r.X * 0.9, up, r.Z) }, { 0.94, v(r.X * 0.62, max(up, y + 0.15) + 0.25, (r.Z + z) / 2) }, { 1.1, v(r.X * 0.26, y + 0.6, z + 0.35) }, { 1.22, v(0, y + 0.35, z + 0.08) }, { SAT, v(0, y, z), hold = true }, { 1.56, ride.hip } },
		lean = { { 0, V3(0, -1.57, 0) }, { 0.3, V3(0.08, -1.3, 0) }, { 0.56, V3(0.1, -1, 0) }, { 0.8, V3(0.12, -0.75, 0) }, { 1, V3(0.3, -0.35, 0.1) }, { 1.18, V3(0.18, 0, 0) }, { SAT, V3(-0.02, 0, 0) }, { 1.56, ride.lean } },
		back = { { 0, V3(0.1, 0, 0) }, { 0.4, V3(0.2, 0, 0) }, { 0.6, V3(0, 0, 0) }, { 0.95, V3(0.14, 0.08, 0) }, { 1.18, V3(0.02, 0, 0) }, { 1.46, V3(0.4, 0, 0), hold = true }, { 1.66, V3(-0.1, 0, 0) }, { 1.85, ride.back } },
		look = { { 0, V3(-1.1, -0.2, 0) }, { 0.3, V3(-1.35, -0.45, 0) }, { 0.62, V3(-0.7, 0.05, 0) }, { 0.95, V3(-0.2, -0.1, 0) }, { SAT, V3(0, -0.28, 0) }, { 1.6, V3(0, 0.12, 0) }, { 1.85, ride.look } },
		lf = { { 0, v(-X + 0.05, 0, Z - 0.45) }, { 0.1, v(-X + 0.05, 0, Z - 0.45) }, { 0.18, v(-X - 0.15, 0.25, Z - 0.45) }, { 0.27, v(-X - 0.3, 0, Z - 0.4), hold = true }, { 0.4, v(-X - 0.3, 0, Z - 0.4) }, { 0.5, v(-(X + r.X) / 2 + 0.1, r.Y * 0.75 + 0.3, r.Z - 0.1) }, { 0.6, v(-r.X, r.Y, r.Z), hold = true }, { 1, v(-r.X, r.Y, r.Z), hold = true }, { 1.16, v(ride.lf.X * k + 0.4, h - 1.2 * k, z + 0.35) }, { 1.3, v(ride.lf.X * k + 0.25, h - 1.7 * k, z - 0.1) }, { 1.54, ride.lf } },
		rf = { { 0, v(X - 0.05, 0, Z + 0.45), hold = true }, { 0.54, v(X - 0.05, 0, Z + 0.45), hold = true }, { 0.68, v(X - 0.2, r.Y * 0.5, r.Z + 1) }, { 0.8, v(r.X - 0.1, h * 0.85, r.Z + 1.5) }, { 0.92, v(-1.5, h + 0.55, z + 2.3) }, { 1.06, v(0.5, h + 0.95, z + 1.95) }, { 1.18, v(1.75, h + 0.1, z + 0.95) }, { 1.29, v(ride.rf.X * k + 0.35, h - 1.3 * k, z + 0.1) }, { 1.4, v(ride.rf.X * k + 0.25, h - 1.7 * k, z - 0.2) }, { 1.58, ride.rf } },
		lt = { { 0, V3(-1.57, 0, 0) }, { 0.3, V3(-1.2, 0.1, 0) }, { 0.8, V3(-0.8, 0.15, 0) }, { 1.1, V3(-0.2, 0.4, 0) }, { 1.4, ride.lt } },
		rt = { { 0, V3(1.57, 0, 0) }, { 0.4, V3(1.2, 0, 0) }, { 0.76, V3(0.8, 0.8, 0) }, { 1.05, V3(0.3, 0.9, 0) }, { 1.4, ride.rt } },
		lh = { { 0, V3(0.3, -1.3, -0.5) }, { 0.3, V3(0.3, 0.1, -1.1) }, { 1.1, V3(0.4, 0.1, -1.2) }, { SAT, ride.lh } },
		rh = { { 0, V3(0.3, -1.3, -0.5) }, { 0.3, V3(0.9, -0.2, -0.6) }, { 0.6, V3(0.6, 0.1, -1) }, { 1.1, V3(0.4, 0.1, -1.2) }, { SAT, ride.rh } },
	}
	local s = Stance.play(S :: any, t, ride)
	if t > 1.1 then
		local low = Kit.touch(b, s.hip * k + V3(0, st, 0), A(0, s.lean.Y, 0) * A(-s.lean.X, 0, -s.lean.Z), one.low, one.deep) * ease((t - 1.12) / 0.1)
		s.hip += V3(0, if t > SAT + 0.02 then low else max(0, low), 0) / k
	end
	if t > 0.42 and not one.hits.step then -- вес пришёл на хвост
		one.hits.step = true
		Kit.hit(b, 1 * b.s)
	end
	local o: any = { step = true }
	local let = 1 - ease((t - 1) / 0.12)
	local grab = ease((t - 1.16) / 0.16)
	local n = V3(-0.5, 0.8, 0.3)
	o.lh = if t > 1.13 then { at = Kit.grip(b, -1), n = V3(-0.6, 0.7, 0.1), w = grab } else { at = g, n = n, w = ease((t - 0.42) / 0.2) * let }
	o.rh = if t > 1.13 then { at = Kit.grip(b, 1), n = V3(0.6, 0.7, 0.1), w = grab } else { at = g2, n = n, w = ease((t - 0.58) / 0.2) * let }
	return s, o
end

-- Сход с потягушки: пантера припадает на передние и зевает, круп вверх; седок перекидывает ногу назад, ступает ей на плечо и сбегает на снег сбоку от её головы.
local EXIT, TURN = -0.1, 0.55
Beast.leave = { long = 1.2, off = 0.4, feet = 0.8, aside = 2.4, pose = function(one: any, t: number): (string?, number)
	local own = manners(one)
	own.stretch = ease(t / 0.45) * (1 - 0.4 * ease((t - 1) / 0.4))
	own.yawn = hill(t, 0.3, 0.7, 0.85, 1.2)
	own.pull = hill(t, 0.42, 0.86, 0.88, 1.3)
	own.watch = 0.7 * ease((t - 0.95) / 0.35) - 0.4 * hill(t, 0.15, 0.42, 0.8, 1.05) -- пока он слезает мимо морды, отворачивается, потом провожает взглядом
	return "lie", 0.34
end }
function Beast.spot(one: any): CFrame
	return CF(one.side * (one.look.wide + 2), 0, EXIT) * A(0, -one.side * TURN, 0)
end
local function shoulder(one: any): Vector3 -- плечо, на которое ступает
	local b = one.body
	local p = Kit.bone(b, "Chest") * (V3(1.6 * one.side, 5.1, -0.9) * b.s - b.homes.Chest)
	return V3(-abs(p.X), p.Y + 0.1, p.Z)
end
function Beast.slide(one: any, t: number): (Stance.Spec, any)
	local b, k = one.body, one.doll.k
	local q = Kit.seat(b)
	local ride = Saddle.sit(one)
	local z, h = q.Z, q.Y
	local y = ride.hip.Y * k
	local X, Z = -(one.look.wide + 2), EXIT
	local r = shoulder(one)
	local function v(x: number, yy: number, zz: number): Vector3
		return V3(x, yy, zz) / k
	end
	local c, e = cos(TURN), sin(TURN)
	local function foot(side: number, fore: number, lift: number, out: number): Vector3 -- место на снегу в осях стоящего игрока
		local x, zz = side, -fore
		return v((X + x * c + zz * e) * out, lift, Z - x * e + zz * c)
	end
	local S: Trip = {
		hip = { { 0, ride.hip }, { 0.16, v(0, y + 0.12, z - 0.1) }, { 0.32, v(-0.9, y + 0.85, z - 0.45) }, { 0.48, v(r.X - 0.1, max(y + 0.45, r.Y + 0.25), r.Z + 0.6) }, { 0.64, v(X + 0.6, max(0.6, r.Y * 0.55), Z + 0.35) }, { 0.8, v(X + 0.1, -0.05, Z + 0.05) }, { 0.92, v(X, -0.5, Z) }, { 1.1, v(X, 0, Z) }, { 1.2, v(X, 0, Z) } },
		lean = { { 0, ride.lean }, { 0.18, V3(0.15, 0.05, 0) }, { 0.36, V3(0.35, 0.25, 0) }, { 0.55, V3(0.1, 0.5, 0) }, { 0.8, V3(0, TURN, 0) }, { 0.92, V3(0.26, TURN, 0) }, { 1.2, V3(0, TURN, 0) } },
		back = { { 0, ride.back }, { 0.3, V3(0.12, 0, 0) }, { 0.55, V3(-0.02, 0, 0) }, { 0.8, V3(0.05, 0, 0) }, { 0.93, V3(0.3, 0, 0) }, { 1.2, V3(0, 0, 0) } },
		look = { { 0, ride.look }, { 0.25, V3(0.35, -0.35, 0) }, { 0.5, V3(0.5, -0.45, 0) }, { 0.85, V3(0.5, -0.3, 0) }, { 1.05, V3(0.1, 0, 0) }, { 1.2, V3(0.1, 0, 0) } },
		rf = { { 0, ride.rf }, { 0.1, v(ride.rf.X * k + 0.3, h - 0.7 * k, z + 0.7) }, { 0.2, v(1.1, h + 0.55, z + 1.5) }, { 0.31, v(-0.5, h + 0.75, z + 1.2) }, { 0.44, v(-1.9, h + 0.1, z + 0.1) }, { 0.62, v(X + 0.3, max(0.5, h * 0.35), Z + 0.1) }, { 0.77, foot(0.45, 0.25, 0, 1), hold = true }, { 1.2, foot(0.45, 0.2, 0, 1) } },
		lf = { { 0, ride.lf }, { 0.12, v(-r.X + 0.35, h - 1.2 * k, z - 0.8) }, { 0.25, v(-r.X, r.Y, r.Z), hold = true }, { 0.5, v(-r.X, r.Y, r.Z), hold = true }, { 0.66, v(-X + 0.35, max(0.4, r.Y * 0.4), Z - 0.3) }, { 0.8, foot(-0.45, -0.1, 0, -1), hold = true }, { 1.2, foot(-0.45, 0, 0, -1) } },
		lt = { { 0, ride.lt }, { 0.3, V3(1, 0.5, 0) }, { 0.5, V3(1.57, 0.5, 0) }, { 0.8, V3(1.57, 0, 0) }, { 1.2, V3(1.57, 0, 0) } },
		rt = { { 0, ride.rt }, { 0.2, V3(-0.5, 1, 0) }, { 0.36, V3(-1.3, 0.8, 0) }, { 0.5, V3(-1.57, 0.5, 0) }, { 0.8, V3(-1.57, 0, 0) }, { 1.2, V3(-1.57, 0, 0) } },
		lh = { { 0, ride.lh }, { 0.3, V3(0.9, 0.2, -0.6) }, { 0.5, V3(0.9, 1.3, -0.3) }, { 0.78, V3(1, 0.9, -0.5) }, { 0.95, V3(0.7, -0.6, -0.8) }, { 1.2, V3(0.35, -1.5, -0.1) } },
		rh = { { 0, ride.rh }, { 0.3, V3(0.9, 0.2, -0.6) }, { 0.5, V3(0.9, 1.3, -0.3) }, { 0.78, V3(1, 0.9, -0.5) }, { 0.95, V3(0.7, -0.6, -0.8) }, { 1.2, V3(0.35, -1.5, -0.1) } },
	}
	local s = Stance.play(S :: any, t, ride)
	local o: any = { step = true }
	local n = V3(-0.5, 0.8, 0.3)
	o.lh = if t < 0.2 then { at = Kit.grip(b, -1), n = n, w = 1 - ease((t - 0.1) / 0.1) } else { at = ruff(one, 1), n = n, w = ease((t - 0.2) / 0.1) * (1 - ease((t - 0.46) / 0.12)) }
	o.rh = { at = Kit.grip(b, 1), n = V3(0.6, 0.7, 0.1), w = 1 - ease((t - 0.02) / 0.14) }
	return s, o
end

return Beast :: Kit.Look
