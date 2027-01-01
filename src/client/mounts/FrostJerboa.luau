--!strict
-- Морозный тушканчик. Роет ход под снегом прямо к игроку и выныривает у него под ногами: игрок взлетает и падает ему на темя, между ушей. За уши и держится.
-- Скачет на двух ногах, хвост противовесом. Трюк: встаёт столбиком, барабанит лапой, раскручивает уши, повисает в воздухе и шлёпается. Уходит обратно под снег.
-- brush: кисть хвоста { кость, середина, радиус }, mountride.sh следит, чтобы она не закрывала седока.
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
	height = 11.4, run = 38, soak = 0.5, loft = 0.16, fidget = true, bye = true, nose = 1.7, zoom = 21, bounce = 15, start = 0, room = 6, spring = 1.32, touch = 0.03, print = 0.45, bow = 0.4, stoop = 0.24, wide = 2.1,
	on = "Head", hold = "Ear", seat = V3(0, 3.36, 0), grip = { V3(0.46, 3.52, -0.5), V3(0.44, 3.45, -0.48) }, hang = V3(2.2, -1.2, -0.55),
	pad = { { -0.3, 3.29, -0.1, 0 }, { 0, 3.4, -0.1, 0 }, { 0.3, 3.29, -0.1, 0 }, { -0.3, 3.26, 0.1, 0 }, { 0, 3.38, 0.1, 0 }, { 0.3, 3.26, 0.1, 0 }, { -0.3, 3.11, 0.3, 0 }, { 0, 3.21, 0.3, 0 }, { 0.3, 3.11, 0.3, 0 } },
	push = 1, way = -1, brush = { "Tail3", V3(0, 4.05, 1.85), 0.6 },
	legs = { LegBL = { tip = 1.45, heel = 0.05 }, LegBR = { tip = 1.45, heel = 0.05 } },
	gaits = {
		{ name = "hop", gait = { from = 0, rate = function(v) return 1.35 + 0.05 * v end, duty = 0.42, high = { F = 0, B = 0.5 }, curl = { F = 0, B = 0.7 }, off = { LegBL = 0, LegBR = 0.03 }, hit = 0.2 } },
		{ name = "bound", gait = { from = 13, rate = function(v) return 1.37 + 0.0305 * v end, duty = 0.24, high = { F = 0, B = 1.05 }, curl = { F = 0, B = 1 }, off = { LegBL = 0, LegBR = 0.02 }, hit = 0.3 } },
	},
	-- Как скачет тушканчик: касается чуть впереди таза полусогнутой ногой; стопа стоит, тело проезжает над ней и оседает; нога распрямляется назад, последним отрывается палец;
	-- в полёте догоняет, складывается под телом, пятка у основания хвоста, и раскрывается перед самой землёй. Числа сняты tools/preview/gait.py.
	stride = {
		hop = { B = { roll0 = 0.106, flat = 0.345, from = 0.21, sl = 0.678, ext = 0.869, swing = { { -0.1, V3(0.986, -0.403, 0.991) }, { 0, V3(0.744, -0.394, 1.41) }, { 0.236, V3(1.47, -0.535, 0.954) }, { 0.461, V3(0.877, -0.62, 0.422) }, { 0.691, V3(0.282, -0.832, -0.084) }, { 0.781, V3(0.237, -0.922, 0.0266) }, { 1, V3(0.106, -0.827, 0.686) }, { 1.1, V3(0.233, -0.434, 0.713) } } } },
		bound = { B = { roll0 = 0.05, flat = 0.6, from = 0.2, sl = 0.00706, ext = 0.966, swing = { { -0.1, V3(0.258, -0.344, 1.43) }, { 0, V3(1.19, -0.558, 1.53) }, { 0.126, V3(1.7, -0.955, 1.21) }, { 0.488, V3(2.09, -0.92, 0.637) }, { 0.659, V3(1, -0.888, -0.266) }, { 0.749, V3(0.481, -0.984, -0.204) }, { 1, V3(0.05, -1.35, 0.135) }, { 1.1, V3(0.479, -0.437, 3.13) } } } },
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

-- Рывками из одного положения в другое: держит, потом быстро переводит. От -size до size.
local function dart(t: number, size: number): number
	local n = math.floor(t)
	local a, b = sin(n * 12.9) * size, sin((n + 1) * 12.9) * size
	return a + (b - a) * ease((t - n) / 0.2)
end
-- Стоит: часто дышит, нос дёргается, каждое ухо слушает своё.
local function rest(o: Kit.Pose, _: number, i: Kit.Info)
	local t = i.t
	o.x, o.roll = 0.05 * sin(t * 1.1), -0.02 * sin(t * 1.1)
	o.y, o.arch, o.swell = 0.12 + 0.035 * sin(t * 5), 0.03 * sin(t * 5), 0.03 * sin(t * 5 + 0.6)
	-- Голова поворачивается рывками, как у грызуна; нос принюхивается очередями, челюсть ему вторит.
	local sniff = max(0, sin(t * 1.7)) ^ 2 * sin(t * 27)
	o.nose, o.look, o.tilt = 0.05 * sin(t * 1.3) + 0.04 * sniff, dart(t * 0.8, 0.6), dart(t * 0.8 + 0.5, 0.17)
	o.jaw = 0.1 * max(0, sniff)
	-- Уши слушают порознь: то одно, то другое отворачивается на звук.
	ears(o, 0, 0.08 * sin(t * 1.3), 0.08)
	o.EarL2 += V3(0.3 * abs(dart(t * 0.9 + 2, 1)), 0.75 * dart(t * 0.9 + 2, 1), 0)
	o.EarR2 += V3(0.3 * abs(dart(t * 0.7 + 7, 1)), 0.75 * dart(t * 0.7 + 7, 1), 0)
	paws(o, 0, t * 2)
	-- Хвост отведён вбок: иначе кисть висит перед камерой и закрывает седока.
	o.Tail, o.Tail2, o.Tail3 = V3(0.12, 0.72 + 0.1 * sin(t * 1.4), 0), V3(0.2, 0.5 + 0.12 * sin(t * 1.4 - 0.7), 0), V3(0.24 + 0.1 * sin(t * 2.1), 0.3 + 0.2 * sin(t * 1.4 - 1.3), 0)
end
-- Круг 11 с: прислушался; умылся лапками; почесался задней; подпрыгнул от нетерпения.
function P.idle(o: Kit.Pose, p: number, i: Kit.Info)
	rest(o, p, i)
	local t = (i.t + 10) % 11
	local calm = ease((i.own.rest or 0) / 0.8) -- только что приземлился или встал: дело начинает плавно, а не с середины
	local hark = calm * hill(t, 0.4, 0.7, 1.9, 2.3)
	local wash = calm * hill(t, 3, 3.4, 4.8, 5.2)
	local itch = calm * hill(t, 6.3, 6.7, 7.8, 8.1)
	local h = clamp((t - 9.3) / 0.75, 0, 1)
	o.y += 0.3 * hark - 0.06 * wash - 0.12 * itch
	o.pitch = 0.2 * hark - 0.16 * wash
	o.arch += 0.14 * wash - 0.06 * hark
	o.neck = 0.05 * hark - 0.12 * wash
	o.look = o.look * (1 - max(hark, wash, itch)) + 0.5 * hark * sin((t - 0.7) * 5)
	o.nose += -0.2 * wash + 0.08 * hark
	o.tilt += 0.09 * wash * sin(t * 15) + 0.26 * itch + 0.03 * itch * sin(t * 40)
	-- Переступает: одна, следом другая, тело переносит вес.
	for _, from in { 2.45, 5.35, 8.5 } do
		local l, r = clamp((t - from) / 0.24, 0, 1), clamp((t - from - 0.24) / 0.24, 0, 1)
		if l > 0 and r < 1 then
			local a, c = sin(pi * l), sin(pi * r)
			o.fBL, o.fBR = if a > 0.05 then 1 else 0, if c > 0.05 then 1 else 0
			o.BL, o.BR = V3(0.08 * a, 0.3 * a, -0.12 * a), V3(0.08 * c, 0.3 * c, -0.12 * c)
			o.x += 0.13 * a - 0.13 * c
			o.roll += 0.05 * c - 0.05 * a
			o.y += 0.05 * (a + c)
		end
	end
	o.EarL2 += V3(-0.15 * hark, 0.6 * hark, 0)
	o.EarR2 += V3(-0.15 * hark, -0.6 * hark, 0)
	local rub = sin(t * 15)
	o.ArmL1 += V3(wash * (1.15 + 0.4 * rub), 0, 0)
	o.ArmR1 += V3(wash * (1.15 - 0.4 * rub), 0, 0)
	o.ArmL2 += V3(0.7 * wash, 0, 0)
	o.ArmR2 += V3(0.7 * wash, 0, 0)
	if itch > 0 then
		o.x -= 0.28 * itch
		o.roll += 0.13 * itch
		if itch > 0.5 then
			o.fBR = 1
		end
		o.BR, o.cBR = V3(0.28, 0.22 + 0.08 * sin(t * 40), -0.05) * itch, 0.5 * itch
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

-- Высота тела за скачок: коснулся на yd, осел до ym в доле qm опоры, оторвался на yt, в полёте поднялся ещё на high. Скорость нигде не рвётся.
local function arc(p: number, duty: number, yd: number, ym: number, yt: number, high: number, qm: number): number
	local a = 2 * high + math.sqrt(4 * high * (high + yt - yd))
	local c = a + yt - yd
	if p >= duty then
		local w = (p - duty) / (1 - duty)
		return yt + a * w - c * w * w
	end
	local k = duty / (1 - duty)
	return Kit.herm({ { 0, yd, (a - 2 * c) * k }, { qm, ym, 0 }, { 1, yt, a * k } }, p / duty)
end
-- Прыжки посадки и трюка: толчок, полёт и приземление одной линией без изломов скорости. Тяжесть везде одна, та же, что на бегу (G, в мерках модели за секунду в квадрате).
-- way: список { время, высота, скорость } для Kit.herm. Сила ног постоянна, поэтому толчок и просадка это параболы, а не рывок.
local G = 36
local function jump(way: { any }, ext: number, high: number): (number, number) -- из присяда: оторвался на ext, верх на high; когда оторвался и когда наверху
	local a = way[#way]
	local v = math.sqrt(2 * G * (high - ext))
	local off = a[1] + 2 * (ext - a[2]) / v
	table.insert(way, { off, ext, v })
	return off, off + v / G
end
local function fall(way: { any }, top: number, high: number, ext: number, soak: number): number -- падает с high в миг top, коснулся на ext, просел до soak; когда коснулся
	local w = math.sqrt(2 * G * (high - ext))
	local on = top + w / G
	table.insert(way, { on, ext, -w })
	table.insert(way, { on + 2 * (ext - soak) / w, soak, 0 })
	return on
end
-- Нога в воздухе: щиколотка от бедра и поворот стопы (X поворот, Y и Z место), как в stride.
local function dangle(o: any, key: string, q: Vector3)
	o["f" .. key], o["c" .. key], o[key] = 1, q.X, V3(0, q.Y + 0.83, q.Z - 0.34)
end
-- Прыжок вверх: вытянутая нога с опущенным носком, поджал под себя, раскрыл к земле.
local UPWARD = { { 0, V3(1.3, -1.45, 0.3) }, { 0.2, V3(1.45, -1.3, 0.5) }, { 0.5, V3(0.95, -0.7, 0.35) }, { 0.8, V3(0.4, -0.95, 0.15) }, { 1, V3(0.05, -1.2, 0.25) } }
function P.hop(o: Kit.Pose, p: number, i: Kit.Info)
	rest(o, p, i)
	o.x, o.roll, o.look = 0, 0, 0
	o.y = arc(p, 0.42, 0.146, -0.12, 0.34, 0.25, 0.473) + 0.1
	o.BL, o.BR = V3(0, 0, 1.21), V3(0, 0, 1.21) -- опора под тазом и за ним, а не перед мордой
	o.pitch, o.arch = 0.09 * wave(p, 0.5), 0.05 * wave(p, 0.15)
	o.nose = -0.04 * wave(p, 0.55)
	ears(o, 0.05, 0.18 + 0.28 * wave(p, 0.62), 0.08)
	paws(o, 0.2, TAU * p)
	o.Tail, o.Tail2, o.Tail3 = V3(0.14 + 0.18 * wave(p, 0.55), 0.72, 0), V3(0.22 + 0.2 * wave(p, 0.67), 0.5, 0), V3(0.28 + 0.26 * wave(p, 0.8), 0.3, 0)
end
-- Большие скачки: толчок, вытянулся, подобрал ноги, вынес их вперёд. Хвост машет навстречу телу.
function P.bound(o: Kit.Pose, p: number, i: Kit.Info)
	o.pitch = -0.06 + 0.13 * wave(p, 0.3)
	o.arch = 0.02 + 0.1 * wave(p, 0.98)
	o.y = arc(p, 0.24, 0.59, 0.24, 0.584, 0.381, 0.37) + 0.37 * (o.pitch + o.arch / 2) -- нос вверх опускает зад: таз держит свою высоту
	o.neck, o.nose = 0, -0.03 + 0.06 * wave(p, 0.35)
	o.BL, o.BR = V3(0, 0, 1.44), V3(0, 0, 1.44)
	o.roll, o.tilt = 0.02 * sin(TAU * p), 0
	ears(o, 0.16, 0.75 + 0.35 * wave(p, 0.55), 0.1)
	paws(o, 0.45 + 0.25 * wave(p, 0.4), TAU * p)
	o.Tail, o.Tail2, o.Tail3 = V3(0.4 + 0.18 * wave(p, 0.3), 0.66 + 0.08 * wave(p, 0.5), 0), V3(0.42 + 0.18 * wave(p, 0.42), 0.48 + 0.1 * wave(p, 0.6), 0), V3(0.45 + 0.25 * wave(p, 0.55), 0.3, 0) -- разогнут и отведён: кисть хвоста не закрывает седока и дорогу
	local _ = i
end
-- Прыжок: вдвое выше обычного, вниз спускается на крутящихся ушах.
function P.air(o: Kit.Pose, _: number, i: Kit.Info)
	local u = i.own.leap or 0.5
	local leg: Vector3 = keys(Beast.stride.bound.B.swing, u)
	local kick = hill(u, 0.35, 0.5, 0.75, 0.9)
	dangle(o, "BL", leg)
	dangle(o, "BR", leg + V3(0.15 * sin(i.t * 13), 0, 0.12 * sin(i.t * 13)) * kick)
	o.pitch = keys({ { 0, 0.24 }, { 0.4, 0.12 }, { 0.8, -0.06 }, { 1, -0.02 } }, u)
	o.arch = keys({ { 0, -0.1 }, { 0.5, 0.06 }, { 1, 0.1 } }, u)
	o.nose = 0.04
	ears(o, 0.1, 0.5 - 0.5 * hill(u, 0.3, 0.5, 0.9, 1.1), 0.1)
	paws(o, 0.6, i.t * 11)
	o.Tail, o.Tail2, o.Tail3 = keys({ { 0, V3(0.4, 0.5, 0) }, { 0.5, V3(0.2, 0.6, 0) }, { 1, V3(0.12, 0.7, 0) } }, u), V3(0.26 + 0.18 * sin(u * 5), 0.45, 0), V3(0.34 + 0.25 * sin(u * 5 - 1), 0.25, 0)
end
function P.land(o: Kit.Pose, p: number, i: Kit.Info)
	rest(o, p, i)
	o.y -= 0.35
	o.pitch = -0.05
	ears(o, 0.05, 0.4, 0.3)
end
-- Припал к снегу и опустил морду горкой: с темени съезжают вперёд.
function P.lie(o: Kit.Pose, p: number, i: Kit.Info)
	rest(o, p, i)
	o.x, o.roll, o.look, o.tilt = 0, 0, 0, 0
	o.y, o.pitch, o.swell = -0.5 + 0.045 * sin(i.t * 8), -0.12, 0.045 * sin(i.t * 8 + 0.6)
	o.neck = -0.34
	ears(o, 0.1, 0.9, 0.5)
end

-- Уши пропеллером: b.own.whirl от 0 до 1. Кончики идут по кругу навстречу друг другу, корни стоят, поэтому за них можно держаться.
function Beast.finish(_: Kit.Pose, b: Kit.Body, dt: number)
	local own = b.own
	local want = own.whirlTo or 0
	own.rest = clamp((own.rest or 0) + (if b.state == "idle" then dt else -2 * dt), 0, 0.8)
	if b.state == "air" then
		want = hill(own.leap or 0, 0.35, 0.5, 0.92, 1.05)
	elseif b.state ~= "trick" then
		want = 0
	end
	own.whirl = (own.whirl or 0) + (want - (own.whirl or 0)) * (1 - math.exp(-dt * 9))
	own.turned = ((own.turned or 0) + dt * TAU * (if b.state == "trick" then 2.5 else 3.1) * own.whirl) % TAU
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

-- Трюк, 5,85 с: барабанит лапой, три прыжка подряд один выше другого; в третьем закручивается, раскрывает уши пропеллером и опускается на них. own.trick от 0 до 1.
local LONG = 5.85
local DRUM, STOP = 0.35, 0.98 -- барабанит
local WAY: { any } = { { 0, 0, 0 }, { STOP, 0, 0 }, { STOP + 0.18, -0.35, 0 } }
local O1, T1 = jump(WAY, 0.5, 1.2)
local L1 = fall(WAY, T1, 1.2, 0.35, -0.5)
local O2, T2 = jump(WAY, 0.85, 2.3)
local L2 = fall(WAY, T2, 2.3, 0.35, -0.65)
local O3, TOPS = jump(WAY, 1.05, 4.3)
table.insert(WAY, { TOPS, 4.3, 0 })
table.insert(WAY, { TOPS + 0.16, 3.95, -3 }) -- уши поймали воздух
table.insert(WAY, { TOPS + 0.5, 3.45, -0.7 })
table.insert(WAY, { TOPS + 0.8, 3.1, -1.5 })
local DROP = TOPS + 1.1 -- уши выдохлись
table.insert(WAY, { DROP, 2.6, -1.7 })
local HIT = fall(WAY, DROP - 1.7 / G, 2.6 + 1.7 ^ 2 / (2 * G), 0.35, -0.95)
table.insert(WAY, { HIT + 0.3, -0.9, 0 })
table.insert(WAY, { HIT + 0.66, 0, 0 })
table.insert(WAY, { 9, 0, 0 })
local FLY = O3
-- Где тело, летит ли, доля текущего прыжка.
local function leap(t: number): (number, boolean, number)
	local up = Kit.herm(WAY, t)
	if t > O1 and t < L1 then
		return up, true, (t - O1) / (L1 - O1)
	elseif t > O2 and t < L2 then
		return up, true, (t - O2) / (L2 - O2)
	end
	return up, t > O3 and t < HIT, 0.5 * clamp((t - O3) / (TOPS - O3), 0, 1)
end
function P.trick(o: Kit.Pose, p: number, i: Kit.Info)
	local t = (i.own.trick or 0) * LONG
	rest(o, p, i)
	local tall = hill(t, 0.05, 0.3, STOP - 0.1, STOP + 0.06)
	local drum = hill(t, DRUM, DRUM + 0.1, STOP - 0.1, STOP)
	local up, flying, rise = leap(t)
	local press = clamp(-up, 0, 1)
	i.own.soar = 1.3 * max(up, 0)
	local big = hill(t, FLY, FLY + 0.3, DROP, HIT)
	local oops = hill(t, DROP - 0.12, DROP + 0.04, HIT, HIT + 0.1)
	local flat = hill(t, HIT - 0.02, HIT + 0.07, HIT + 0.2, HIT + 0.55)
	local shake = hill(t, 5.3, 5.52, 5.6, 5.84)
	local calm = 1 - max(tall, hill(t, STOP, STOP + 0.15, 5.5, 5.8), shake)
	o.y += 0.16 * tall + up + 0.02 * drum * sin(t * 58)
	o.x = o.x * calm + 0.25 * big * sin((t - FLY) * 3)
	o.pitch = 0.12 * tall - 0.12 * flat - 0.1 * press + 0.13 * hill(t, O1 - 0.1, O1, O1 + 0.05, L1) + 0.16 * hill(t, O2 - 0.1, O2, O2 + 0.08, L2) + 0.2 * hill(t, FLY - 0.12, FLY + 0.02, FLY + 0.15, TOPS) + 0.1 * big * sin(t * 3.4)
	o.roll += 0.1 * big * sin(t * 2.9 + 0.8)
	o.yaw = (TAU * 2 * keys({ { FLY, 0 }, { TOPS, 0.42 }, { DROP, 0.96 }, { HIT, 1 } }, t) + pi) % TAU - pi -- два оборота, к земле мордой туда же
	o.look = o.look * calm + 0.55 * hill(t, 0.12, 0.25, 0.4, 0.5) * sin((t - 0.12) * 16)
	o.nose += 0.02 * drum * sin(t * 58) - 0.16 * oops + 0.1 * press
	o.tilt = o.tilt * calm + 0.28 * shake * sin(t * 24)
	-- Барабанит правой: лапа падает на пятку-ось.
	local beat = abs(sin((t - DRUM) * pi * 7))
	if drum > 0.5 then
		o.fBR = 1
	end
	o.BR, o.cBR = V3(0.05, 0.34 * beat, -0.1) * drum, -0.42 * beat * drum
	if not flying and t > STOP and t < O3 then -- толкает: пятка уходит вверх, носок стоит до последнего
		o.rBL = 0.55 * ease((up + 0.1) / 1.15)
		o.rBR = o.rBL
	end
	if flying then
		local leg: Vector3 = keys(UPWARD, rise)
		-- На пропеллере перебирает ногами, к земле вытягивает обе.
		local spin = hill(t, TOPS - 0.1, TOPS + 0.2, DROP - 0.1, DROP + 0.05)
		local paddle = t * 11
		local function foot(side: number): Vector3
			return leg:Lerp(V3(1.1 + 0.3 * sin(paddle + 1.2) * side, -1.05 + 0.18 * sin(paddle) * side, 0.35 + 0.4 * cos(paddle) * side), spin):Lerp(V3(0.35, -1.3, 0.2), oops)
		end
		dangle(o, "BL", foot(1))
		dangle(o, "BR", foot(-1))
	end
	local fly = ease(up) * (1 - big)
	ears(o, 0, 0.05 + 0.5 * flat - 0.3 * oops + 0.35 * press + 0.5 * fly * cos(t * 9), 0.08 + 0.5 * flat)
	paws(o, 0.3 * tall + 0.8 * fly + 0.9 * big, 3 * t + 9 * clamp(t - FLY, 0, HIT - FLY))
	if i.own.view == 1 then -- игрок смотрит справа, со стороны хвоста: на время трюка хвост уходит влево
		o.Tail2 *= V3(1, -1, 1)
		o.Tail3 *= V3(1, -1, 1)
	end
	o.Tail = V3(0.05 - 0.2 * tall + 0.4 * big + 0.35 * press, 0.72 * (1 - big) * (if i.own.view == 1 then -1 else 1) + 0.35 * big * sin(t * 5), 0)
	o.Tail2 += V3(0.2 * fly + 0.2 * big, 0, 0)
	o.Tail3 += V3(0.25 * fly + 0.25 * big, 0.5 * big * sin(t * 5 - 1.2), 0)
	o.swell = 0.08 * press
end
Beast.trick = { long = LONG, sound = (FLY + 0.05) / LONG, event = "big", high = 4.3 }

local GUST: Make.Burst = { color = Color3.new(1, 1, 1), color2 = Color3.fromHex("CFE4F7"), size = 1.1, life = 0.7, speed = 13, smoke = true, spread = 12, gravity = 4 }
local TAP: Make.Burst = { color = Color3.new(1, 1, 1), color2 = Color3.fromHex("BBD6F0"), size = 0.4, life = 0.5, speed = 13, spread = 40, gravity = 55 }
function Beast.stunt(one: any, u: number, s: Stance.Spec, hands: any, _: number, tools: any)
	local t, b = u * LONG, one.body
	local own, base: CFrame = b.own, one.at
	if u < 0.03 then
		own.lit = 0
	end
	own.whirlTo = hill(t, FLY + 0.2, TOPS - 0.1, DROP - 0.12, DROP + 0.05)
	local drum = hill(t, DRUM, DRUM + 0.1, STOP - 0.1, STOP)
	local big = hill(t, FLY, FLY + 0.3, DROP, HIT)
	-- События: удары лапой, толчки и приземления, вихрь под ним, шлепок.
	local n = if t < DRUM then 0 elseif t < STOP then 1 + math.floor((t - DRUM) * 7) elseif t < O1 then 8 elseif t < L1 then 9 elseif t < O2 then 10 elseif t < L2 then 11 elseif t < FLY then 12 elseif t < TOPS - 0.1 then 13 elseif t < DROP then 14 + math.floor((t - TOPS + 0.1) / 0.13) elseif t < HIT then 30 elseif t < 5.34 then 31 else 32
	if n > own.lit then
		own.lit = n
		if n < 8 then
			local at = (base * CF(0.6 * b.s, 0.1, -0.6 * b.s)).Position
			Fx.burst(CF(at), 5, TAP)
			tools.hear(at, "step", 0.75, 0.9)
		elseif n == 9 or n == 11 or n == 13 then
			local hard = (n - 7) / 6
			tools.puff(base.Position + V3(0, 0.2, 0), 0.7 + 1.3 * hard)
			Fx.burst(CF(base.Position + V3(0, 0.3, 0)), 6 + math.floor(16 * hard), TAP)
			tools.hear(base.Position, "jump", 1.25 - 0.3 * hard, 0.5 + 0.3 * hard)
		elseif n == 10 or n == 12 then
			tools.puff(base.Position + V3(0, 0.2, 0), 0.4 + 0.08 * n)
			tools.hear(base.Position, "land", 1.1, 0.5)
			Kit.hit(b, 2 * b.s)
		elseif n > 13 and n < 30 then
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
	-- Седок: дрожит от барабана, подпрыгивает в каждом прыжке выше; в третьем отрывается совсем, машет руками над головой, падает обратно и хватается за уши.
	local fear = hill(t, DROP - 0.05, DROP + 0.08, HIT, HIT + 0.15)
	local slam = max(hill(t, HIT, HIT + 0.1, HIT + 0.16, HIT + 0.5), 0.5 * hill(t, L2, L2 + 0.14, L2 + 0.17, L2 + 0.4), 0.3 * hill(t, L1, L1 + 0.16, L1 + 0.18, L1 + 0.36))
	local shake = hill(t, 5.34, 5.56, 5.64, 5.84)
	local loose = hill(t, TOPS - 0.24, TOPS + 0.02, TOPS + 0.08, TOPS + 0.46)
	local jolt = 0.15 * hill(t, O1, T1, T1, L1 + 0.05) + 0.4 * hill(t, O2, T2, T2, L2 + 0.05)
	s.back += V3(0.03 * drum * sin(t * 58 - 1) - 0.16 * big - 0.12 * loose + 0.42 * slam, 0.12 * big * sin(t * 3), 0.04 * drum * sin(t * 47) - 0.12 * shake * sin(t * 24 - 1))
	s.look += V3(0.4 * big * sin(t * 2.4), 0.05 * drum * sin(t * 58 - 2) + 0.35 * hill(t, FLY, FLY + 0.2, TOPS, TOPS + 0.2) - 0.5 * hill(t, TOPS + 0.2, TOPS + 0.4, 4.4, 4.7) - 0.3 * fear - 0.2 * slam, -0.22 * shake * sin(t * 24 - 1.6))
	local kick = big * (1 - fear)
	s.lf += V3(0.45 * kick, 0.35 * kick + 0.3 * kick * sin(t * 9) + 0.6 * fear, -0.4 * kick * cos(t * 9))
	s.rf += V3(0.45 * kick, 0.35 * kick - 0.3 * kick * sin(t * 9) + 0.6 * fear, 0.4 * kick * cos(t * 9))
	if loose > 0 then
		hands.lh, hands.rh = { free = loose }, { free = loose }
		local wag = 0.3 * sin(t * 21)
		s.lh, s.rh = s.lh:Lerp(V3(0.7, 1.35 + wag, -0.3), loose), s.rh:Lerp(V3(0.7, 1.45 - wag, -0.3), loose)
		s.lf += V3(0.2, 0.9, 0) * loose
		s.rf += V3(0.2, 0.9, 0) * loose
	end
	Saddle.rest(one, s, 1.7 * loose + jolt + 0.45 * fear * hill(t, DROP, DROP + 0.2, HIT - 0.05, HIT + 0.05))
end

-- Ныряет дугой носом вперёд: тело крутится вокруг своей середины, она летит дугой, а под снегом уходит туда же, куда нырнула. Снег взрывается, остаётся лунка и затягивается.
-- u: сколько прошло с толчка, ahead: скорость вперёд, gone: когда пропал и хвост. who: у кого лежат детали лунки.
local LEAP, IN, GONE = 0.95, 0.8, 1.62 -- когда прыгнул; через сколько после этого тело вошло в снег; когда пропал и хвост
local AHEAD, UP, DOWNWARD = 11, 17, 26 -- скорость вперёд и вверх, половина тяжести
local SHADE, RIM = Color3.fromHex("8FAFD0"), Color3.fromHex("F6FBFF")
local function plunge(who: any, at: CFrame, u: number, ahead: number, gone: number, tools: any): CFrame
	local base, mid = at, 2.2 * who.body.s
	if u > 0 then
		local free = math.min(u, IN)
		local drop = keys({ { IN, 0 }, { IN + 0.195 * (gone - IN), 4.6 }, { IN + 0.56 * (gone - IN), 6.6 }, { gone, 26 } }, u)
		local tilt = keys({ { 0, 0 }, { 0.12, 0.08 }, { 0.34, -0.75 }, { 0.6, -1.75 }, { IN, -2.15 } }, u)
		local y = mid + UP * free - DOWNWARD * free * free
		base = at * CF(0, y - 0.92 * drop, -ahead * free - 0.3 * math.min(drop, 4)) * A(tilt, 0, 0) * CF(0, -mid, 0)
	end
	local hole = at * CF(0, 0, -ahead * IN - 0.6)
	who.props = who.props or {}
	if u > IN - 0.16 and not who.out then
		who.out = true
		tools.blast(hole.Position)
		tools.puff(hole.Position + V3(0, 0.4, 0), 2)
	end
	if who.out then
		local open = ease((u - IN + 0.16) / 0.14)
		local shut = ease((u - gone - 0.05) / 0.6)
		local w = open * (1 - shut)
		tools.prop(who, "hole", V3(4.6 * w + 0.1, 0.24, 4.6 * w + 0.1), hole * CF(0, 0.05, 0), SHADE)
		for n = 1, 9 do
			local a, k = n * TAU / 9 + 0.3 * sin(n * 5), 0.8 + 0.35 * sin(n * 7.3)
			local size = V3(1.9, 1.1 * (1 - 0.9 * shut), 1.6) * k * open
			tools.prop(who, "rim" .. n, size, hole * A(0, a, 0) * CF(0, 0.1 - 0.35 * shut, -2.5 * (1 - 0.75 * shut)), RIM)
		end
		if u > gone - 0.1 and not who.shut then
			who.shut = true
			tools.puff(hole.Position + V3(0, 0.3, 0), 0.9)
			tools.hear(hole.Position, "snow_shake", 0.8, 0.6)
		end
	end
	return base
end

-- Приходит под снегом: стоял рядом, так ныряет там, где стоял; бугор бежит к игроку змейкой, за ним сыплется снег.
local TUNNEL, NEAR = 1.35, 1.75 -- сколько идёт: из окна и если стоял рядом
local QUICKER, EARLY, SUNK = 1.35, 0.6, 1.25 -- рядом ныряет быстрее прощания, с какого места и когда скрылся
local GO = (LEAP + IN - EARLY) / QUICKER -- вошёл в снег, побежал бугор
function Beast.enter(one: any, floor: CFrame)
	if one.hits.dig then
		one.start = floor * CF(11, 0, -17) * A(0, pi / 2, 0)
		one.gap = TUNNEL
		return
	end
	one.gap = NEAR
	-- Ныряет к игроку, а не куда смотрел: там может стоять камера. Доворачивает в прыжке; вплотную уходит вбок, не под ноги.
	local to = floor.Position - one.start.Position
	local far = V3(to.X, 0, to.Z).Magnitude
	local _, yaw = one.start:ToEulerAnglesYXZ()
	local turn = (math.atan2(-to.X, -to.Z) + 1.5 * clamp((9 - far) / 3, 0, 1) - yaw + pi) % TAU - pi
	one.spun, one.aim, one.reach = turn, one.start * A(0, turn, 0), clamp((far - 6.6) / IN, 3, AHEAD)
end
function Beast.berth(_: any): CFrame
	return CF(0, 0, -0.2)
end
function Beast.arrive(one: any, base: CFrame, _: number, tools: any): (CFrame, string?, number)
	local own, t = one.body.own, one.t
	own.board = 0
	local left = one.gap - t
	local dive: any = nil
	if not one.hits.dig then
		local u = t * QUICKER + EARLY - LEAP
		own.dive = u + LEAP
		local mid = 2.2 * one.body.s
		dive = plunge(one, one.aim, u, one.reach, SUNK, tools)
		dive = dive * CF(0, mid, 0) * A(0, -one.spun * (1 - ease((t - 0.2) / 0.38)), 0) * CF(0, -mid, 0)
		if t < GO then
			one.body.ground = if u > 0 then nil else one.body.ground
			return dive, "dive", 0.2
		end
		local from: Vector3 = (one.aim * CF(0, 0, -one.reach * IN - 0.6)).Position
		local k = ease((t - GO) / (one.gap - GO))
		local to: Vector3, rot: CFrame = one.goal.Position, one.goal.Rotation
		base = CF(from:Lerp(to, k)) * rot -- бугор бежит от лунки
		if u > SUNK then
			dive = nil
		end
		t -= GO
	end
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
	if dive then
		one.body.ground = nil
		return dive, "dive", 0.2
	end
	return base, "board", 0.02
end
-- Зовёт, видит бегущий бугор, ведёт его взглядом; когда тот под ногами, разводит руки.
function Beast.call(one: any, t: number, left: number, at: Vector3): (Stance.Spec, any)
	local s, how = Saddle.call(one, t, left + 0.5, at)
	local near = ease((0.42 - left) / 0.3)
	s.back = V3(s.back.X + 0.18 * near, s.back.Y * (1 - near), s.back.Z * (1 - near)) -- бугор уже под ногами: стороны у него нет, туловище прямо
	s.look = s.look:Lerp(V3(0, -0.55, 0), near)
	s.lh, s.rh = s.lh:Lerp(V3(1.1, -0.9, -0.5), near), s.rh:Lerp(V3(1.1, -0.9, -0.5), near)
	how.reach = 0
	return s, how
end

-- Посадка: снег под ногами вспухает, игрок ловит равновесие; взрыв, зверь вылетает и выносит его на темени; наверху седок отрывается, приземлились, плюхнулся, схватил уши.
local POP = 0.36
local WAVE: { any } = { { 0, -6.6, 6.6 }, { POP, -2.91, 13.3 }, { POP + 0.087, -1.7, 13.3 } } -- темя вышло к подошвам, выпихнуло; дальше только тяжесть
local TOP = POP + 0.087 + 13.3 / G
local DOWN = fall(WAVE, TOP, -1.7 + 13.3 ^ 2 / (2 * G), 0.3, -0.58)
table.insert(WAVE, { DOWN + 0.52, 0.08, 0 })
table.insert(WAVE, { DOWN + 0.72, -0.02, 0 })
Beast.mound = true -- бугор с прихода остаётся под ногами
Beast.board = { long = 1.65, root = 0.5, free = 0.95, sat = DOWN + 0.05, weight = 6, pose = function(one: any, t: number): (string?, number)
	one.body.own.board = t
	return if t < 1.3 then "board" else nil, if t < 1.3 then 0.02 else 0.3
end }
function P.board(o: Kit.Pose, p: number, i: Kit.Info)
	local t = i.own.board or 0
	rest(o, p, i)
	o.x, o.roll, o.look, o.tilt = 0, 0, 0, 0
	o.y = Kit.herm(WAVE, math.min(t, DOWN + 0.72))
	o.pitch = keys({ { POP, 0.32 }, { TOP, 0.12 }, { DOWN, -0.05 }, { DOWN + 0.12, -0.1 }, { DOWN + 0.4, 0 } }, t)
	o.dug = if t < TOP then 1 else nil -- вылетает из-под снега: лапы ещё там, толкают вытянутыми
	if t < DOWN then -- вытянуты толчком, поджал, к земле снова вытянул: касается прямыми и проседает
		local leg: Vector3 = keys({ { POP, V3(1.1, -1.35, 1.2) }, { TOP - 0.2, V3(1.1, -1.25, 1) }, { TOP - 0.02, V3(0.8, -0.72, 0.4) }, { DOWN - 0.1, V3(0.25, -1.1, 0.1) }, { DOWN, V3(0.08, -1.25, 0.2) } }, t)
		dangle(o, "BL", leg)
		dangle(o, "BR", leg)
	end
	ears(o, 0.1, keys({ { POP, 1.3 }, { TOP, 0.4 }, { DOWN, -0.5 }, { DOWN + 0.15, 0.6 }, { DOWN + 0.4, 0 } }, t), 0.1 + 0.4 * hill(t, DOWN, DOWN + 0.1, DOWN + 0.2, DOWN + 0.5))
	paws(o, 0.8 * hill(t, POP, TOP, TOP, DOWN + 0.2), t * 12)
	o.Tail = V3(keys({ { POP, 0.5 }, { TOP, 0.1 }, { DOWN, -0.1 }, { DOWN + 0.4, 0.06 } }, t), 0.4, 0)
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
	local low = s.hip.Y * k
	local over = ride.hip.Y * k - low
	local w = ease((over + 2.5) / 4.8)
	if w > 0 then
		local fly = hill(t, POP + 0.1, TOP + 0.02, TOP + 0.05, DOWN + 0.05)
		local r = table.clone(ride)
		local loft = 1.3 * hill(t, TOP - 0.1, TOP + 0.08, TOP + 0.08, DOWN + 0.07)
		r.hip += V3(0, loft, 0) / k
		r.lf += V3(0.25 * fly, loft + 0.75 * fly, -0.35 * fly) / k
		r.rf += V3(0.25 * fly, loft + 0.95 * fly, -0.1 * fly) / k
		r.lean += V3(-0.16 * fly, 0, 0.12 * fly)
		local slump = hill(t, DOWN, DOWN + 0.12, DOWN + 0.16, DOWN + 0.45)
		r.back += V3(-0.1 * fly + 0.5 * slump, 0, 0)
		r.look += V3(0, 0.15 * fly - 0.3 * slump, 0)
		local wave2 = sin(t * 26)
		r.lh = r.lh:Lerp(V3(0.8, 1.3 + 0.25 * wave2, -0.4), fly)
		r.rh = r.rh:Lerp(V3(0.8, 1.4 - 0.25 * wave2, -0.3), fly)
		s = Stance.mix(s, r, w)
		if over < 2.4 and t < TOP then -- ноги приняли удар снизу: таз набирает скорость темени, а не прыгает к нему
			s.hip = V3(s.hip.X, (low + (over + 2.4) ^ 2 / 9.6) / k, s.hip.Z)
		end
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
local QUICK = 1.25 / 1.18 -- запись на 1,25 с, управление отдаётся раньше 1,2
Beast.watch = LEAP - 0.5 -- на прощании смотрит на игрока, пока не присел перед нырком
Beast.leave = { long = 1.18, off = 0.38, feet = 0.74, aside = 3, pose = function(_: any, _: number): (string?, number)
	return "lie", 0.3
end }
function Beast.spot(one: any): CFrame -- спрыгивает с бока, лицом от зверя
	return CF(one.side * (one.look.wide + 1.2), 0, 0) * A(0, -one.side * pi / 2, 0)
end
function Beast.slide(one: any, t: number): (Stance.Spec, any)
	t *= QUICK
	local b, k = one.body, one.doll.k
	local ride = Saddle.sit(one)
	local y, h, z = ride.hip.Y * k, Kit.seat(b).Y, ride.hip.Z * k -- сидит на темени, оно не над серединой зверя: к середине съезжает за весь толчок, а не рывком
	local X = -(one.look.wide + 1.2)
	local stiff = not one.doll.man.limbs.LF.b -- у R6 колена нет: садится на прямые ноги мягче, а не приседает
	local function v(x: number, yy: number, zz: number): Vector3
		return V3(x, yy, zz) / k
	end
	local S: any = {
		hip = { { 0, ride.hip }, { 0.18, v(ride.hip.X * k - 0.15, y - 0.06, z * 0.72) }, { 0.36, v(-1.35, y + 0.6, z * 0.3) }, { 0.5, v(-2.45, y + 0.42, z * 0.08) }, { 0.64, v(X + 0.15, y * 0.52, 0) }, { 0.76, v(X, if stiff then 0.35 else -0.1, 0) }, { 0.88, v(X, if stiff then 0.06 else -0.95, 0) }, { 1.08, v(X, if stiff then 0 else -0.12, 0) }, { 1.25, v(X, 0, 0) } },
		lean = { { 0, ride.lean }, { 0.18, V3(-0.2, 0.5, 0) }, { 0.38, V3(-0.15, 1.4, 0) }, { 0.6, V3(0, 1.57, 0) }, { 0.76, V3(0.08, 1.57, 0) }, { 0.9, V3(0.42, 1.57, 0) }, { 1.25, V3(0, 1.57, 0) } },
		back = { { 0, ride.back }, { 0.18, V3(0.25, 0, 0) }, { 0.45, V3(-0.12, 0, 0) }, { 0.88, V3(0.35, 0, 0) }, { 1.25, Vector3.zero } },
		look = { { 0, ride.look }, { 0.25, V3(0.9, -0.3, 0) }, { 0.6, V3(1.57, -0.4, 0) }, { 1.05, V3(1.57, -0.1, 0) }, { 1.25, V3(1.2, 0.1, 0) } },
		rf = { { 0, ride.rf }, { 0.14, v(1.25, h + 0.4, -0.7) }, { 0.26, v(0, h + 1.15, -0.95) }, { 0.38, v(-1.7, h + 0.75, -0.6) }, { 0.52, v(X + 0.3, h * 0.75, -0.35) }, { 0.66, v(X, h * 0.25, -0.3) }, { 0.76, v(X, 0, -0.3), hold = true }, { 1.25, v(X, 0, -0.28) } },
		lf = { { 0, ride.lf }, { 0.2, v(1.9, h - 0.9, 0.1) }, { 0.38, v(2.3, h - 0.1, 0.35) }, { 0.52, v(-X - 0.2, h * 0.62, 0.35) }, { 0.66, v(-X, h * 0.2, 0.3) }, { 0.74, v(-X, 0, 0.3), hold = true }, { 1.25, v(-X, 0, 0.28) } },
		lt = { { 0, ride.lt }, { 0.4, V3(1.4, 0.1, 0) }, { 1.25, V3(1.57, 0, 0) } },
		rt = { { 0, ride.rt }, { 0.4, V3(-1.4, 0.1, 0) }, { 1.25, V3(-1.57, 0, 0) } },
		lh = { { 0, ride.lh }, { 0.45, V3(1.1, 0.5, 0) }, { 0.65, V3(1.2, 0.7, -0.2) }, { 0.9, V3(0.7, -0.9, -0.6) }, { 1.25, V3(0.3, -1.7, 0) } },
		rh = { { 0, ride.rh }, { 0.45, V3(1.1, 0.5, 0) }, { 0.65, V3(1.2, 0.7, -0.2) }, { 0.9, V3(0.7, -0.9, -0.6) }, { 1.25, V3(0.3, -1.7, 0) } },
	}
	local s = Stance.play(S, t, ride)
	local w = 1 - ease((t - 0.1) / 0.14)
	local o: any = { step = true }
	o.lh, o.rh = { at = Kit.grip(b, -1), n = V3(-0.45, 0.85, 0.1), w = w }, { at = Kit.grip(b, 1), n = V3(0.45, 0.85, 0.1), w = w }
	return s, o
end

-- Уходит, 3 с: помахал ушами, отвернулся от игрока, присел и нырнул дугой носом вперёд. Снег взрывается, торчит один хвост, машет и уходит последним. Лунка затягивается.
function P.dive(o: Kit.Pose, p: number, i: Kit.Info)
	local t = i.own.dive or 0
	rest(o, p, i)
	o.x, o.roll, o.look = 0, 0, 0
	local nod = hill(t, -0.1, 0.1, 0.5, 0.65)
	local wait = 1 - ease((t - LEAP + 0.3) / 0.15) -- смотрит на сошедшего: часто дышит, принюхивается, дёргает то одним ухом, то другим
	local press = hill(t, LEAP - 0.3, LEAP - 0.12, LEAP - 0.06, LEAP + 0.06)
	local fly = hill(t, LEAP - 0.02, LEAP + 0.12, 9, 10)
	local wag = hill(t, LEAP + IN - 0.1, LEAP + IN + 0.05, LEAP + GONE - 0.25, LEAP + GONE)
	o.tilt = 0.2 * nod * sin(t * 13)
	o.y, o.swell = 0.1 + 0.06 * wait * sin(t * 9) - 0.5 * press, 0.05 * wait * sin(t * 9 + 0.6)
	o.nose, o.jaw = o.nose + 0.07 * wait * sin(t * 27), 0.1 * wait * max(0, sin(t * 27))
	o.pitch, o.neck = -0.1 * press, -0.15 * press + 0.1 * fly
	if t > LEAP then
		o.fBL, o.fBR = 1, 1
		o.dug = if t > LEAP + IN then 1 else nil
		local back = ease((t - LEAP) / 0.2)
		o.BL, o.BR = V3(0, 0.1 * back, 0.75 + 0.15 * back), V3(0, 0.05 * back, 0.75)
		o.cBL, o.cBR = 1.1, 1.2
	end
	ears(o, 0.4 * fly, 0.25 * nod * sin(t * 13) + 0.35 * press + 0.9 * fly, 0.25 * nod)
	o.EarL2 += V3(0, 0.7 * wait * hill(t, 0.02, 0.1, 0.16, 0.3), 0)
	o.EarR2 -= V3(0, 0.7 * wait * hill(t, 0.34, 0.42, 0.5, 0.64), 0)
	paws(o, 1.3 * fly, t)
	-- Хвост вытянут за телом, а когда торчит один, машет на прощание.
	local w = t * 17
	o.Tail = o.Tail:Lerp(V3(0.9, 0.22 * wag * sin(w), 0), fly)
	o.Tail2 = o.Tail2:Lerp(V3(1, 0.4 * wag * sin(w - 0.6), 0), fly)
	o.Tail3 = o.Tail3:Lerp(V3(0.75, 0.55 * wag * sin(w - 1.2), 0), fly)
end
function Beast.depart(s: any, dt: number, tools: any): (CFrame, string?, number, boolean)
	local b = s.body
	local own, t = b.own, s.t
	own.dive = t
	local step = s.turn * (1 - math.exp(-dt * 9)) * ease((t - 0.4) / 0.2)
	if t < LEAP then
		s.turn -= step
		s.at *= A(0, step, 0)
	end
	local base: CFrame = s.at
	local u = t - LEAP
	base = plunge(s, s.at, u, AHEAD, GONE, tools)
	local gone = u > GONE + 0.75
	if gone then
		tools.bare(s)
	end
	return base, "dive", if t < 0.45 then 0.4 else 0.2, gone -- после схода уши поднимаются мягко
end

return Beast :: Kit.Look
