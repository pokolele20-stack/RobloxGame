--!strict
-- Ядовитая гидра. Характер: семейство на одном теле. Средняя голова степенная, левая любопытная и сует нос к седоку, правая обидчивая. Главный миг: головы перекидываются седоком, а средняя ловит его на нос.
-- Как ходит на самом деле: низкая и длинная, как варан. Хребет выгибается вбок в такт диагональным парам и выносит вперёд то плечо и то бедро, чьи лапы встают на снег; хвосты продолжают волну с опозданием. Шагом идёт в четыре такта (зад, перёд с того же бока), быстрее только рысью: ноги по диагонали, а на самом ходу между парами есть короткий миг без опоры. Галопа у таких нет.
-- Головы на длинных шеях не скачут вместе с телом: держатся почти ровно, шея гасит толчки; каждая запаздывает по-своему.
-- Числа в мерках модели; у посадки, схода и трюка в studs земли.
local Fx = require(script.Parent.Parent.Fx)
local Kit = require(script.Parent.Kit)
local Make = require(script.Parent.Parent.Make)
local Saddle = require(script.Parent.Saddle)
local Sea = require(script.Parent.Sea)
local Stance = require(script.Parent.Parent.Stance)
local V3, CF, A = Vector3.new, CFrame.new, CFrame.Angles
local sin, cos, pi, max, min, abs, clamp, exp, sqrt = math.sin, math.cos, math.pi, math.max, math.min, math.abs, math.clamp, math.exp, math.sqrt
local wave, hill, keys, ease, near = Kit.wave, Kit.hill, Kit.keys, Kit.ease, Kit.near
local flip = Sea.flip
local TAU = pi * 2
local LONG = 4.5 -- трюк, секунды

local SPRAY: Make.Burst = { color = Color3.fromHex("8FC9EA"), color2 = Color3.fromHex("D3ECF9"), size = 1.3, life = 0.55, speed = 14, smoke = true, glow = 0, spread = 26, drag = 1.5, gravity = 28 }
local CLOD: Make.Burst = { color = Color3.fromHex("8CC6E8"), color2 = Color3.fromHex("CDE9F8"), size = 0.5, life = 0.65, speed = 20, smoke = true, glow = 0, spread = 28, gravity = 66 }
local SPORE: Make.Burst = { color = Color3.fromHex("8CE86A"), color2 = Color3.fromHex("D6F7B4"), size = 0.5, life = 0.9, speed = 9, smoke = true, glow = 0, spread = 60, gravity = 10 }

local CAP = V3(0, 10.35, 1.5) -- верх шляпки: седло
local Hydra: any = {
	height = 11.5, run = 33, soak = 0.5, nose = 8, zoom = 20, bounce = 13, bow = 0.45, stoop = 0.03, turn = 0.85, room = 17, spring = 0.95, loft = 0.15, settle = 0.24, off = 7, print = 1.1, tread = 0.26, toe = 0.15, peel = 0.16, fidget = true, bye = true, close = 0.9, touch = 0.9, back = true,
	hinge = V3(0, 6.5, 1.2), seat = CAP, wide = 3.2, hang = V3(1.42, -1.35, -0.3), push = 2.2,
	pad = { { 0, 10.2, 0.8, 0 }, { 0, 10.38, 1.2, 0 }, { 0, 10.4, 1.6, 0 }, { 0, 10.33, 2, 0 }, { 0, 10.1, 2.4, 0 }, { 0.4, 10.32, 1.2, 0 }, { -0.4, 10.32, 1.2, 0 }, { 0.4, 10.3, 1.7, 0 }, { -0.4, 10.3, 1.7, 0 } },
	legs = { LegFL = { tip = 2, heel = 0.74 }, LegFR = { tip = 2, heel = 0.74 }, LegBL = { tip = 3, heel = 0.04 }, LegBR = { tip = 3, heel = 0.04 } },
	gaits = {
		{ name = "walk", gait = { from = 0, rate = function(v) return 0.42 + 0.06 * v end, duty = 0.66, high = { F = 1.1, B = 0.9 }, curl = { F = 0.7, B = 0.45 }, off = { LegBL = 0, LegFL = 0.23, LegBR = 0.5, LegFR = 0.73 }, hit = 0.45 } },
		{ name = "trot", gait = { from = 11, rate = function(v) return 0.92 + 0.024 * v end, duty = 0.44, high = { F = 1.4, B = 1.1 }, curl = { F = 0.95, B = 0.6 }, off = { LegFL = 0, LegBR = 0.04, LegFR = 0.5, LegBL = 0.54 }, hit = 0.65 } },
		{ name = "charge", gait = { from = 24, rate = function(v) return 1.1 + 0.0165 * v end, duty = 0.32, high = { F = 1.7, B = 1.5 }, curl = { F = 1.2, B = 0.7 }, off = { LegFL = 0, LegBR = 0.05, LegFR = 0.5, LegBL = 0.55 }, hit = 1 } },
	},
	stride = {
		walk = { B = { roll0 = 0.02, flat = 0.307, from = 0.265, sl = 0.25, ext = 0.962, swing = { { -0.1, V3(-0.388, -2.35, 4.53) }, { 0, V3(0.697, -1.8, 5.21) }, { 0.313, V3(-0.0908, -1.93, 4.67) }, { 0.657, V3(-0.318, -3.45, 2.75) }, { 0.82, V3(-0.531, -4.11, 1.91) }, { 0.91, V3(-0.737, -4.37, 1.04) }, { 1, V3(0.02, -3.05, 1.54) }, { 1.1, V3(-0.738, -4.44, 1.63) } } }, F = { roll0 = 0.292, flat = 0.599, from = 0.15, sl = 0.0935, ext = 0.921, swing = { { -0.1, V3(0.853, -2.02, 3.06) }, { 0, V3(1.13, -2.9, 3.29) }, { 0.427, V3(1.6, -2.4, 2.72) }, { 0.65, V3(0.951, -2.97, 0.857) }, { 0.82, V3(0.281, -2.51, -0.645) }, { 0.91, V3(-0.283, -2.07, -2.37) }, { 1, V3(0.292, -3.51, -0.57) }, { 1.1, V3(-0.286, -2, -1.81) } } } },
		trot = { B = { roll0 = 0.02, flat = 0.443, from = 0.15, sl = 0.354, ext = 0.922, swing = { { -0.1, V3(1, -2.18, 4.17) }, { 0, V3(0.852, -1.81, 4.97) }, { 0.395, V3(2.11, -1.89, 3.92) }, { 0.621, V3(1.42, -1.9, 3.06) }, { 0.811, V3(1.1, -0.897, 3.27) }, { 0.91, V3(0.119, -1.26, 3.48) }, { 1, V3(0.02, -3.2, 1.38) }, { 1.1, V3(0.118, -1.04, 4.98) } } }, F = { roll0 = 0.137, flat = 0.473, from = 0.154, sl = -0.101, ext = 0.93, swing = { { -0.1, V3(0.481, -1.47, 3.75) }, { 0, V3(1.1, -3.13, 3.13) }, { 0.337, V3(2.16, -2.35, 3.04) }, { 0.634, V3(0.987, -2.77, 0.621) }, { 0.813, V3(0.386, -2.72, -0.318) }, { 0.91, V3(-0.557, -1.8, -2.11) }, { 1, V3(0.137, -3.73, -0.874) }, { 1.1, V3(-0.561, -1.6, -0.634) } } } },
		charge = { B = { roll0 = 0.02, flat = 0.592, from = 0.15, sl = 0.388, ext = 0.921, swing = { { -0.1, V3(-0.21, 0.179, 4.9) }, { 0, V3(1.02, -1.66, 5.01) }, { 0.426, V3(2.18, -2.08, 3.66) }, { 0.614, V3(1.56, -1.98, 2.86) }, { 0.778, V3(1.15, -1.06, 2.66) }, { 0.892, V3(0.598, -1.41, 2.76) }, { 1, V3(0.02, -3.04, 1.38) }, { 1.1, V3(0.597, -0.791, 5.86) } } }, F = { roll0 = 0.02, flat = 0.25, from = 0.217, sl = -0.167, ext = 0.937, swing = { { -0.1, V3(-0.0507, -1.76, 3.53) }, { 0, V3(0.908, -2.73, 3.53) }, { 0.222, V3(1.88, -2.38, 3.35) }, { 0.446, V3(2, -2.53, 1.96) }, { 0.82, V3(-0.395, -1.89, -1.43) }, { 0.91, V3(-0.6, -1.9, -2.3) }, { 1, V3(0.02, -3.74, -1.46) }, { 1.1, V3(-0.6, -1.6, -0.9) } } } },
	},
	soft = {},
	poses = {},
}
local P = Hydra.poses
function Hydra.chair(b: any): CFrame -- гриб растёт на спине, а не на груди
	return b.body * CF(CAP * b.s)
end
function Hydra.rest(b: any, side: number): Vector3 -- край шляпки
	return b.body * (V3(0.78 * side, 10.02, 0.62) * b.s)
end

---------------------------------------------------------------------------
-- Шеи: каждая тянет голову к своему месту, локоть шеи сгибается сам
---------------------------------------------------------------------------
-- hA hL hR: куда сдвинута голова от своего места (у боковых x наружу); tA tL tR: голова вверх, наружу (средняя влево), набок к плечу; jA jL jR: пасть. eA eL eR: куда выгнута шея.
-- hold: насколько головы держатся на месте, пока тело скачет. tu tl tk: хвосты вниз, волна, боковые к середине; fa: веера лежат назад. ty: средний хвост влево, dl dr: боковой хвост вниз, al ar: боковой хвост влево.
local ZERO = Vector3.zero
local DEFAULT: { [string]: any } = { hA = ZERO, hL = ZERO, hR = ZERO, tA = ZERO, tL = ZERO, tR = ZERO, jA = 0, jL = 0, jR = 0, eA = V3(0, -0.35, -1), eL = V3(1, 0, -0.5), eR = V3(1, 0, -0.5), hold = 0.5, tu = 0, ty = 0, tk = 0, fa = 1, stiff = 1, sway = 0, flow = 0, dl = 0, dr = 0, al = 0, ar = 0, fl = 0, fr = 0, coil = 0 }
local HEADS = { { key = "A", bone = "A", side = 0, w = 2.5, z = 0.62, late = 4.5 }, { key = "L", bone = "BL", side = -1, w = 3.1, z = 0.52, late = 8 }, { key = "R", bone = "BR", side = 1, w = 2.8, z = 0.55, late = 6 } } -- late: как скоро шея повторяет изгиб хребта
local KEYS: { string } = { "x", "y", "z", "pitch", "roll", "yaw", "arch", "bend", "swell", "FL", "FR", "BL", "BR" }
for k in DEFAULT do
	table.insert(KEYS, k)
end
function Hydra.finish(o: any, b: any, dt: number)
	o.dug = if b.own.rising then 1 else nil -- вылетает из сугроба: лапы ещё в снегу
	for k, v in DEFAULT do
		if o[k] == nil then
			o[k] = v
		end
	end
	local wag = clamp(b.spin[4] * 0.11, -0.36, 0.36)
	local tails = b.tails or { Sea.chain(b, { { "TailA", 2.6, 0.5 }, { "TailA2", 2.3, 0.42 }, { "TailA3", 2.2, 0.36 } }), Sea.chain(b, { { "TailBL", 2.9, 0.5 }, { "TailBL2", 2.5, 0.42 }, { "TailBL3", 2.3, 0.34 } }), Sea.chain(b, { { "TailBR", 2.8, 0.5 }, { "TailBR2", 2.4, 0.42 }, { "TailBR3", 2.2, 0.34 } }) }
	b.tails = tails
	local push = clamp(b.bobV * 0.02, -0.25, 0.25)
	for n, q in tails do
		local side = n * 2 - 5 -- левый -1, правый 1
		local f = o.flow - 0.5 * n
		local s1, s2, s3 = o.sway * sin(f), o.sway * 1.3 * sin(f - 0.9), o.sway * 1.6 * sin(f - 1.8)
		if n == 1 then
			Sea.bend(b, q[1], V3(o.tu + push, o.ty + s1 - wag, 0), dt)
			Sea.bend(b, q[2], V3(0.8 * o.tu + push, 0.8 * o.ty + s2 - wag, 0), dt)
			Sea.bend(b, q[3], V3(1.15 * o.fa + push, s3 - 0.8 * wag, 0), dt)
		else
			local d, a, f2 = if side < 0 then o.dl else o.dr, if side < 0 then o.al else o.ar, if side < 0 then o.fl else o.fr
			Sea.bend(b, q[1], V3(0.7 * o.tu + d + push, -side * 0.42 * o.tk + a + s1 - wag, 0), dt)
			Sea.bend(b, q[2], V3(0.5 * o.tu + 0.5 * d + push, -side * 0.62 * o.tk + 0.6 * a + s2 - wag, 0), dt)
			Sea.bend(b, q[3], V3(0.95 * o.fa + f2 + push, -side * 0.5 * o.tk + s3 - 0.8 * wag, side * 0.35 * o.fa), dt)
		end
	end
	b.ndt = (b.ndt or 0) + dt
end
local function arc(a: Vector3, c: Vector3): CFrame -- кратчайший поворот от a к c
	local x = a:Cross(c)
	local m = x.Magnitude
	return if m < 1e-5 then CFrame.identity else CFrame.fromAxisAngle(x / m, math.atan2(m, a:Dot(c)))
end
local FAST = 8 -- рад/с
local function tame(was: CFrame, now: CFrame, most: number): CFrame
	local _, turn = (was:Inverse() * now):ToAxisAngle()
	return if abs(turn) > max(most, 1e-5) then was:Lerp(now, most / abs(turn)) else now
end
function Hydra.plant(b: any, _: CFrame?)
	local o = b.o
	if not o or o.hA == nil then
		return
	end
	local dt = b.ndt or 0
	b.ndt = 0
	local s, homes, nodes = b.s, b.homes, b.rig.nodes
	local chest: CFrame = b.chest
	local origin = homes.Chest
	local all = b.necks or {}
	b.necks = all
	-- Медленное тело: шеи меряют от него, поэтому толчки шага до голов доходят мягче.
	local mid: Vector3 = chest.Position
	local slow: Vector3 = b.slow or mid
	slow = slow:Lerp(mid, 1 - exp(-dt * 5))
	b.slow = slow
	local lag = (slow - mid) * o.hold
	lag = V3(lag.X, clamp(lag.Y, -0.9 * s, 0.9 * s), lag.Z)
	local _, face = chest:ToEulerAnglesYXZ()
	local level = CF(mid) * A(0, face, 0)
	local flat = chest:Lerp(level, 0.6) -- место головы считается почти от горизонта, а не от наклона груди
	local turn = b.spin
	local fast = if b.state == "trick" then 2 * FAST elseif b.state == "offer" then 0.72 * FAST else FAST -- в трюке шея бросает седока
	for _, q in HEADS do
		local n1, n2, hd = "Neck" .. q.bone, "Neck" .. q.bone .. "2", "Head" .. q.bone
		local off: Vector3, tip: Vector3, pole: Vector3 = o["h" .. q.key], o["t" .. q.key], o["e" .. q.key]
		local m = if q.side < 0 then V3(-1, 1, 1) else V3(1, 1, 1)
		off, pole = off * m, pole * m
		local look = clamp(turn[1] * 0.14, -0.45, 0.45) -- смотрят в поворот
		tip += V3(0, if q.side == 0 then look else look * -q.side, 0)
		off += V3(-1.1 * look, 0, 0)
		local e: any = all[q.key]
		if not e then
			e = { p = off, pv = ZERO, r = tip, rv = ZERO }
			all[q.key] = e
		end
		local n = max(1, math.ceil(dt / 0.009))
		local h = dt / n
		local w = q.w * TAU * (o.stiff or 1)
		for _ = 1, if dt > 0 then n else 0 do
			e.pv += ((off - e.p) * w * w - e.pv * 2 * q.z * w) * h
			e.p += e.pv * h
			e.rv += ((tip - e.r) * w * w * 1.5 - e.rv * 2.1 * q.z * w) * h
			local r = e.rv.Magnitude
			if r > 1.2 * fast then
				e.rv *= 1.2 * fast / r
			end
			e.r += e.rv * h
		end
		-- Хребет вьётся, а шея это гасит: до головы доходит меньше половины и позже, у каждой по-своему.
		local coil = o.coil
		e.c = (e.c or coil) + (coil - (e.c or coil)) * (1 - exp(-dt * q.late))
		local flat = CF(mid) * A(0, e.c - coil, 0) * (flat - mid)
		local j1 = homes[n1] - origin
		local goal = flat * (homes[hd] - origin + e.p * s) + lag
		local d = chest:PointToObjectSpace(goal) - j1
		local v1, v2 = homes[n2] - homes[n1], homes[hd] - homes[n2]
		local l1, l2 = v1.Magnitude, v2.Magnitude
		local far = clamp(d.Magnitude, abs(l1 - l2) + 0.35 * s, (l1 + l2) * 0.99)
		local dir = d.Unit
		local out = pole - dir * pole:Dot(dir)
		out = if out.Magnitude > 1e-3 then out.Unit else V3(0, 0, -1)
		local along = (l1 * l1 - l2 * l2 + far * far) / (2 * far)
		local k = dir * along + out * sqrt(max(0, l1 * l1 - along * along))
		local r1: CFrame = arc(v1.Unit, k.Unit)
		local r2: CFrame = arc(v2.Unit, r1:Inverse() * (dir * far - k).Unit)
		-- Почти прямая или сложенная шея перекидывает локоть за кадр: не даём ей повернуться быстрее живой.
		local live = e.r1 ~= nil -- второй раз за кадр dt ноль: шея уже на месте
		local w1: CFrame = if live then tame(e.r1, r1, fast * dt) else r1
		local w2: CFrame = if live then tame(e.r2, r2, fast * dt) else r2
		e.r1, e.r2 = w1, w2
		nodes[b.index[n1]].rot, nodes[b.index[n2]].rot = w1, w2
		local r = e.r
		local nose = A(0, -q.side * 0.47, 0) -- боковые морды смотрят чуть наружу: кивают вдоль своего носа
		local want: CFrame = flat.Rotation * A(0, if q.side == 0 then r.Y else -q.side * r.Y, 0) * nose * A(r.X, 0, if q.side == 0 then r.Z else -q.side * r.Z) * nose:Inverse()
		nodes[b.index[hd]].rot = (chest.Rotation * w1 * w2):Inverse() * want
		nodes[b.index["Jaw" .. q.bone]].rot = A(-o["j" .. q.key], 0, 0)
	end
end

---------------------------------------------------------------------------
-- Позы
---------------------------------------------------------------------------
-- Средняя дышит медленно и обводит взглядом даль. Левая то и дело вертится и оглядывается на седока. Правая держится ниже и в сторону.
local function rest(o: any, i: Kit.Info)
	local t = i.t
	local breath, lean = sin(t * 1.35), sin(t * 0.5)
	o.x, o.y, o.roll = 0.16 * lean, -0.35 + 0.06 * breath, -0.015 * lean
	o.pitch, o.arch, o.swell = 0.01 * sin(t * 0.7), 0.01 * breath, 0.04 * (1 + breath)
	o.hA, o.tA = V3(0.5 * sin(t * 0.37), -1.25 + 0.16 * breath, -1.5), V3(-0.12 + 0.05 * sin(t * 0.6), 0.4 * sin(t * 0.37 - 0.3), 0.05 * sin(t * 0.8))
	local peek = hill(t % 7.3, 1.2, 1.55, 3.0, 3.4) -- оглянулась на седока
	local dart = 0.45 * clamp(2.4 * sin(t * 0.93 + 1), -1, 1) * (1 - peek)
	o.hL, o.tL = V3(0.2 + 0.35 * peek, -0.5 + 0.12 * sin(t * 1.35 - 0.6) + 0.8 * peek, -0.2 + 1.1 * peek), V3(-0.05 + 0.1 * sin(t * 1.9) * (1 - peek), dart + 1.9 * peek, 0.1 * sin(t * 1.1) + 0.2 * peek)
	o.hR, o.tR = V3(0.35, -1.9 + 0.1 * sin(t * 1.35 - 1.1), -0.5), V3(-0.22 + 0.04 * sin(t * 0.9), 0.45 + 0.2 * sin(t * 0.43 + 2), -0.12)
	o.jA, o.jL, o.jR = 0.05 + 0.04 * breath, 0.06 + 0.1 * max(0, sin(t * 2.3)) ^ 3, 0.02
	o.tu, o.tk, o.fa = 0.02, 0.75, 1
	o.sway, o.flow = 0.09, t * 1.1
end
function P.idle(o: any, _: number, i: Kit.Info)
	rest(o, i)
	-- Раз в 11 секунд левая тычет правую носом, та огрызается, средняя косится вниз.
	local t = (i.t + 6) % 11
	local poke, snap = hill(t, 0.5, 0.95, 1.05, 1.4), hill(t, 1.08, 1.25, 1.32, 1.8)
	local hush = hill(t, 1.25, 1.6, 2.3, 2.8)
	o.hL += V3(-2.6, -0.9, -1.6) * poke
	o.tL += V3(-0.1, -1.1, 0) * poke
	o.tR += V3(0.3, -1.0, 0) * snap
	o.hR += V3(-0.9, 0.9, -0.6) * snap
	o.jR += 0.55 * hill(t, 1.06, 1.16, 1.2, 1.3) + 0.3 * hill(t, 1.34, 1.42, 1.44, 1.54)
	o.hL += V3(0.7, 0.4, 0.3) * hill(t, 1.22, 1.36, 1.8, 2.5)
	o.tA += V3(-0.45, 0, 0.12) * hush
	o.hA += V3(0, -0.5, -0.5) * hush
end
-- Ползёт, как варан: в миг, когда левая передняя и правая задняя встали на снег, хребет выгнут вправо (плечо и бедро вынесены вперёд), к концу толчка уже влево. Хвосты продолжают ту же волну и опаздывают.
local function coil(o: any, p: number, far: number, tail: number)
	o.bend = -far * wave(p, 0.03)
	o.yaw = 0.05 * far * wave(p, 0.2)
	o.coil = o.yaw + 0.6 * o.bend
	o.sway, o.flow = tail, TAU * (p + 0.18)
end
function P.walk(o: any, p: number, i: Kit.Info)
	o.FL, o.FR, o.BL, o.BR = V3(0, 0, 3.1), V3(0, 0, 3.1), V3(0, 0, 3.62), V3(0, 0, 3.62)
	o.y = -0.3 + 0.1 * wave(p, 0.1, 2)
	o.pitch, o.roll, o.x = 0.016 * wave(p, 0.2, 2), 0.045 * wave(p, 0.02), -0.16 * wave(p, 0.02)
	coil(o, p - 0.24, 0.21, 0.17)
	o.hA, o.tA = V3(0.25 * wave(p, 0.3), -1.8 + 0.16 * wave(p, 0.36, 2), -2.1 - 0.25 * wave(p, 0.36, 2)), V3(-0.14 + 0.04 * wave(p, 0.45, 2), 0.05 * wave(p, 0.3), 0)
	o.hL, o.tL = V3(0, -0.9 + 0.2 * wave(p, 0.45, 2), -0.7 - 0.3 * wave(p, 0.55)), V3(-0.08, 0.15 + 0.1 * wave(p, 0.2), 0.06 * wave(p, 0))
	o.hR, o.tR = V3(0.1, -1.7 + 0.2 * wave(p, 0.55, 2), -0.8 - 0.3 * wave(p, 0.1)), V3(-0.15, 0.25 + 0.08 * wave(p, 0.7), 0.06 * wave(p, 0.5))
	o.jA, o.jL, o.jR = 0.04, 0.08, 0.03
	o.tu, o.tk, o.fa = -0.02, 0.9, 1.1
	local _ = i
end
function P.trot(o: any, p: number, i: Kit.Info)
	o.FL, o.FR, o.BL, o.BR = V3(0, 0, 2.7), V3(0, 0, 2.7), V3(0, 0, 3.72), V3(0, 0, 3.72)
	o.y = -0.4 + 0.2 * wave(p, 0.46, 2)
	o.pitch, o.roll = -0.01 + 0.03 * wave(p, 0.3, 2), 0.035 * wave(p, 0.2)
	coil(o, p, 0.25, 0.19)
	o.hA, o.tA = V3(0, -2.4 + 0.2 * wave(p, 0.56, 2), -2.6 - 0.2 * wave(p, 0.5, 2)), V3(-0.2 + 0.05 * wave(p, 0.6, 2), 0, 0.02 * wave(p, 0.3))
	o.hL, o.tL = V3(-0.5, -1.3 + 0.3 * wave(p, 0.64, 2), -1.3), V3(-0.1 + 0.06 * wave(p, 0.7, 2), 0.05, 0.08 * wave(p, 0.1))
	o.hR, o.tR = V3(-0.3, -2.0 + 0.3 * wave(p, 0.72, 2), -1.3), V3(-0.14 + 0.06 * wave(p, 0.8, 2), 0.12, 0.08 * wave(p, 0.6))
	o.jA, o.jL, o.jR = 0.06, 0.12, 0.05
	o.tu, o.tk, o.fa = -0.1, 1.05, 1.25
	local _ = i
end
-- Полный ход: три морды вытянуты клином вперёд, средняя ниже всех, корона легла; пара оттолкнулась, миг в воздухе, другая пара приняла вес.
function P.charge(o: any, p: number, i: Kit.Info)
	o.FL, o.FR, o.BL, o.BR = V3(0, 0, 2.28), V3(0, 0, 2.28), V3(0, 0, 4.07), V3(0, 0, 4.07)
	local on = 0.8 + 0.2 * clamp((i.speed - 18) / 14, 0, 1)
	local hop = wave(p, 0.44, 2) -- выше всего между парами
	o.y = -0.5 + 0.3 * on * hop
	o.pitch = -0.03 + 0.055 * on * wave(p, 0.24, 2)
	o.arch = 0.06 * on * wave(p, 0.02, 2)
	o.roll = 0.05 * wave(p, 0.2)
	coil(o, p, 0.27 * on, 0.19)
	o.hA, o.tA = V3(0, -3.2 + 0.2 * wave(p, 0.58, 2), -3.6 - 0.25 * wave(p, 0.5, 2)), V3(-0.34 + 0.05 * wave(p, 0.62, 2), 0, 0.03 * wave(p, 0.3))
	o.hL, o.tL = V3(-0.9, -1.9 + 0.36 * wave(p, 0.66, 2), -2.0 - 0.3 * wave(p, 0.5)), V3(-0.12 + 0.08 * wave(p, 0.72, 2), -0.05, 0.09 * wave(p, 0.1))
	o.hR, o.tR = V3(-0.8, -2.4 + 0.36 * wave(p, 0.74, 2), -2.0 - 0.3 * wave(p, 0)), V3(-0.14 + 0.08 * wave(p, 0.8, 2), 0, 0.09 * wave(p, 0.6))
	o.jA, o.jL, o.jR = 0.1, 0.2 + 0.08 * wave(p, 0.7, 2), 0.1
	o.tu, o.tk, o.fa = -0.2 + 0.05 * wave(p, 0.6, 2), 1.2, 1.35
	o.hold = 0.65
end
local TUCK = { { 0, V3(0, 0.5, 0.8) }, { 0.2, V3(0, 1.5, 0.9) }, { 0.5, V3(0, 1.4, -0.2) }, { 0.78, V3(0, 0.35, -1.0) }, { 1, V3(0, 0, -0.7) } }
local KICK = { { 0, V3(0, 0, 0.9) }, { 0.16, V3(0, 0.3, 1.5) }, { 0.42, V3(0, 1.4, 0.3) }, { 0.7, V3(0, 1.5, -0.7) }, { 0.85, V3(0, 0.1, -0.3) }, { 1, V3(0, 0, -0.4) } }
function P.air(o: any, _: number, i: Kit.Info)
	local u = i.own.leap or 0.5
	o.fFL, o.fFR, o.fBL, o.fBR = 1, 1, 1, 1
	o.FL, o.FR = keys(TUCK, u + 0.03), keys(TUCK, u - 0.02)
	o.BL, o.BR = keys(KICK, u), keys(KICK, u - 0.04)
	local curl = keys({ { 0, 0.7 }, { 0.2, 1.3 }, { 0.5, 1 }, { 0.78, 0.2 }, { 1, 0 } }, u)
	local toe = keys({ { 0, 0.6 }, { 0.2, 1 }, { 0.45, 0.7 }, { 0.8, 0.1 }, { 1, 0 } }, u)
	o.cFL, o.cFR, o.cBL, o.cBR = curl, curl * 0.9, toe, toe
	o.pitch = keys({ { 0, 0.14 }, { 0.35, 0.08 }, { 0.75, -0.06 }, { 1, 0 } }, u)
	o.y = keys({ { 0, -0.7 }, { 0.2, -0.3 }, { 0.6, 0 }, { 1, 0 } }, u)
	-- Головы опаздывают каждая по-своему: на взлёте остались внизу, к земле ещё летят вверх.
	local late = function(d: number): number return keys({ { 0, -2.1 }, { 0.3, -1.8 }, { 0.7, -0.6 }, { 1, -0.3 } }, u - d) end
	o.hA, o.tA = V3(0, late(0), -2), V3(-0.25 + 0.3 * u, 0, 0)
	o.hL, o.tL = V3(0.3, late(0.06) + 0.8, -0.8), V3(-0.3 + 0.5 * u, 0.1, 0.1)
	o.hR, o.tR = V3(0.3, late(0.12) + 0.5, -0.8), V3(-0.35 + 0.5 * u, 0.15, 0.1)
	o.jA, o.jL, o.jR = 0.15, 0.4, 0.25
	o.tu, o.tk, o.fa, o.sway, o.flow = keys({ { 0, 0.15 }, { 0.3, 0.3 }, { 0.75, -0.3 }, { 1, -0.4 } }, u), 0.9, 1.1, 0.04, i.t * 4
end
function P.land(o: any, _: number, i: Kit.Info)
	rest(o, i)
	o.y -= 0.55
	o.FL, o.FR = V3(0.2, 0, -0.3), V3(0.2, 0, -0.3)
	o.hA, o.hL, o.hR = V3(0, -2.9, -2.4), V3(0.5, -2.2, -0.9), V3(0.5, -2.8, -0.9)
	o.tu = 0.05
end
P.lie = P.land
function P.offer(o: any, _: number, i: Kit.Info)
	rest(o, i)
	Sea.offer(o, i.own, KEYS)
end
P.away = P.offer
---------------------------------------------------------------------------
-- Седок: верхом на шляпке гриба
---------------------------------------------------------------------------
-- Таз вьётся вместе с хребтом, плечи повторяют за ним позже, голова смотрит вперёд.
function Hydra.sit(one: any, _: any, dt: number): Stance.Spec
	local s: any = Saddle.sit(one)
	local o = one.body.o
	local now: number = if o then (o.coil or 0) - (o.bend or 0) else 0 -- куда повёрнут таз зверя
	local e: any = one.wind or { a = 0, c = 0 }
	one.wind = e
	e.a += (now - e.a) * (1 - exp(-dt * 16))
	e.c += (e.a - e.c) * (1 - exp(-dt * 12))
	s.lean += V3(0, e.a, -0.5 * (e.a - e.c))
	s.back += V3(0, -1.2 * (e.a - e.c), 1.9 * e.c)
	s.look += V3(-0.4 * e.c, 0, -1.4 * e.c)
	return s
end
local NOSE = 0.47 -- боковые морды и так смотрят чуть наружу
local HOME = V3(-5, 9.69, -3.14) -- сустав левой головы
local S = Hydra.height / 13.52
local function letter(side: number): string
	return if side < 0 then "L" else "R"
end
local function to(at: Vector3, y: number): Vector3 -- куда сдвинуть боковую голову, чтобы сустав встал в точку (левая сторона), когда тело на высоте y
	return V3(HOME.X - at.X, at.Y - HOME.Y - y, at.Z - HOME.Z)
end
-- Точка на боковой голове: x вправо от её носа, y вверх, z назад от сустава.
local function crown(b: any, side: number, p: Vector3): Vector3
	return Kit.bone(b, "HeadB" .. letter(side)) * (A(0, -side * NOSE, 0) * V3(-side * p.X, p.Y, p.Z) * b.s)
end
local function aim(b: any, side: number): number -- куда смотрит тот, кто стоит на этой голове лицом к рогам (в осях левой стороны)
	local n = flip((Kit.bone(b, "HeadB" .. letter(side)).Rotation * A(0, -side * NOSE, 0)) * V3(0, 0, -1), side)
	return math.atan2(n.X, n.Z)
end
local function tip(b: any, p: Vector3): Vector3 -- точка на средней голове
	return Kit.bone(b, "HeadA") * (p * b.s)
end
local STAND = V3(0.44, 1.12, -1.2) -- где на голове стоят ноги
local function herm(from: Vector3, v: Vector3, goal: Vector3, w: Vector3, long: number, u: number): Vector3
	local u2, u3 = u * u, u * u * u
	return from * (2 * u3 - 3 * u2 + 1) + v * long * (u3 - 2 * u2 + u) + goal * (3 * u2 - 2 * u3) + w * long * (u3 - u2)
end
local function speed(one: any, hip: Vector3, t: number)
	local was: Vector3, h = one.fly or hip, t - (one.flyT or t)
	if h > 0.001 and h < 0.2 then
		one.flyV = ((one.flyV or ZERO) :: Vector3):Lerp((hip - was) / h, min(1, h * 26))
	end
	one.fly, one.flyT = hip, t
end

---------------------------------------------------------------------------
-- Приход и посадка: любопытная голова кладёт подбородок на снег, игрок встаёт ей на лоб, берётся за рога, она поднимает его к спине, и он перемахивает через рога на гриб
---------------------------------------------------------------------------
local FACE, LOW = 0.85, -1.3 -- куда смотрит голова на снегу; как низко присело тело
local DOWN = V3(-4.2, 2.35, -3.2)
local function off(far: number, turn: number, at: Vector3): Vector3 -- место перед мордой: far studs от её носа
	return V3(at.X, 0, at.Z) * S + V3(-sin(turn), 0, -cos(turn)) * (3.2 * S + far)
end
local P0 = off(1.35, FACE, DOWN)
function Hydra.berth(one: any): CFrame
	return (CF(-P0.X * one.side, 0, P0.Z) * A(0, -one.side * (FACE - pi), 0)):Inverse()
end
local BOW = V3(0.2, 0.15, -1) -- шея гнётся вперёд: голова идёт от снега к спине через бок, и локоть шеи по дороге не перекидывается
local function invite(side: number, t: number): any
	local near_, far = letter(side), letter(-side)
	local w: any = {
		y = LOW, roll = -side * 0.05, pitch = -0.02, stiff = 1.5, hold = 0.15,
		hA = V3(-side * 0.9, -1.1, -0.9), tA = V3(-0.42, -side * 0.62, 0), jA = 0.06,
		tu = 0.04, tk = 0.75,
	}
	w["h" .. near_], w["t" .. near_] = to(DOWN, LOW), V3(-0.12, FACE - NOSE + 0.05 * sin(t * 3.1), 0)
	w["e" .. near_], w["j" .. near_] = BOW, 0.02
	w["h" .. far], w["t" .. far] = V3(0.2, -0.6, -1.3), V3(-0.25, -0.95, 0.1) -- вторая ревниво косится
	return w
end
local DIG, LEAP = 0.42, 0.46
function Hydra.enter(one: any, _: CFrame)
	one.gap = max(one.gap, if one.hits.dig then DIG + LEAP + 0.72 else 0.85)
end
function Hydra.arrive(one: any, base: CFrame, _: number, tools: any): (CFrame, string?, number)
	local b, t = one.body, one.t
	local left = one.gap - t
	b.own.put = invite(one.side, t)
	if one.hits.dig then
		local p = one.start.Position
		local j = (t - DIG) / LEAP
		tools.mound(one, p, if t < DIG then ease(t / DIG) else 1 - ease((t - DIG) / 0.3), if t < DIG then ease(t / DIG) * sin(t * 46) else 0, one.look.height / 8.2)
		if j > 0 and not one.hits.out then
			one.hits.out = true
			tools.blast(p)
		end
		b.own.rising = j < 0.8
		if j < 1 then
			b.own.leap = clamp(0.12 + 0.88 * j, 0, 1)
			return base * CF(0, -1.35 * one.look.height * (1 - ease((j + 0.1) / 0.42)) + 3.3 * max(0, sin(pi * clamp((j - 0.1) / 0.9, 0, 1))), 0), "air", 0.05
		elseif not one.hits.down then
			one.hits.down = true
			b.phase = 0.43
			Kit.hit(b, (10 - 4.5 * clamp((1 - b.s) * 4, 0, 1)) * b.s)
			for _, x in { -1.6, 1.6 } do
				Fx.burst(base * CF(x, 0.2, -1.8) * A(-0.6, 0, 0), 8, SPRAY)
			end
			tools.hear(base.Position, "land", 0.75, 0.65)
		end
	end
	return base, if left < 0.42 then "offer" else nil, 0.3
end

local ON, LIFT, LET, SAT = 0.47, 0.46, 0.96, 1.32 -- обеими ногами на лбу; шея пошла вверх; оттолкнулся от рогов; сел
local UP = V3(-3.9, 9.7, -0.9)
Hydra.board = { long = 1.68, root = 0.42, free = 1.26, sat = SAT, weight = 5, pose = function(one: any, t: number): (string?, number)
	local side, clock = one.side, one.body.t
	local n, f = letter(side), letter(-side)
	local w = invite(side, clock)
	local up = ease((t - 0.37) / 0.52) -- понёс вверх, пока вторая нога ещё встаёт: седок ни на миг не замирает
	local brace = hill(t, 0.06, 0.26, 0.28, 0.4) -- подставил лоб под ногу, просел под весом и тут же понёс вверх
	local dip, toss = hill(t, 0.27, 0.41, 0.43, 0.62), hill(t, LET - 0.16, LET + 0.03, LET + 0.07, LET + 0.42)
	local back = ease((t - LET - 0.1) / 0.46)
	local give = hill(t, SAT - 0.02, SAT + 0.11, SAT + 0.14, SAT + 0.4)
	w.y = LOW + 0.95 * up - 0.1 * dip - 0.12 * give
	w.roll = -side * (0.05 + 0.04 * dip + 0.07 * hill(t, LIFT, LIFT + 0.2, LET - 0.06, LET + 0.2)) -- груз на длинной шее тянет тело набок
	w.pitch = -0.02 + 0.03 * up
	local at = DOWN:Lerp(UP, up) + V3(-1.5, 0, -0.7) * sin(pi * up) + V3(0, 0.45 * brace - 0.7 * dip + 1.5 * toss, 0)
	at = at:Lerp(V3(-5.2, 9.9, -1.6), back)
	w["h" .. n] = to(at, w.y)
	w["t" .. n] = V3(-0.12 + 0.1 * up - 0.2 * toss * (1 - back), FACE - NOSE + 0.82 * up + 0.45 * back, 0.1 * back)
	w["j" .. n] = 0.02 + 0.3 * hill(t, LET - 0.02, LET + 0.1, LET + 0.14, LET + 0.34)
	w.hA = V3(-side * (0.9 + 0.5 * up), -1.1 - 0.9 * up, -0.9 - 1.1 * up)
	w.tA = V3(-0.42 + 0.3 * up, -side * (0.62 + 0.25 * up), 0):Lerp(V3(-0.1, 0, 0), back)
	w["h" .. f] = V3(0.2, -0.6 - 0.5 * up, -1.3)
	w["t" .. f] = V3(-0.25 + 0.25 * up, -0.95 - 0.2 * up + 0.8 * back, 0.1)
	w.stiff = 2.4
	one.body.own.put = w
	return "offer", 0.08
end }
function Hydra.climb(one: any, t: number): (Stance.Spec, any)
	local b, k, side = one.body, one.doll.k, one.side
	local ride: any = Saddle.sit(one)
	if side > 0 then
		ride = Stance.flip(ride)
	end
	Hydra.plant(b) -- голова уже там, где её покажут
	local function at(p: Vector3): Vector3
		return flip(crown(b, side, p), side)
	end
	local H: Vector3 = ride.hip * k
	local stand = one.doll.d.stand
	local face0 = FACE - pi
	local yaw = aim(b, side)
	local out = V3(sin(yaw), 0, cos(yaw)) -- от рогов к носу
	local across = V3(cos(face0), 0, -sin(face0)) -- вправо от игрока
	local a, c = at(V3(-STAND.X, STAND.Y, STAND.Z)), at(STAND) -- правая и левая ступни на лбу
	local snout = at(V3(-0.2, 0.42, -2.4))
	local r1 = Sea.step(t, P0 + across * 0.5 * k, snout, 0.02, 0.22, 0.5)
	local rf = Sea.step(t, r1, a, 0.31, ON, 0.45)
	local lf = Sea.step(t, P0 - across * 0.5 * k, c, 0.17, 0.4, 0.7)
	local hip: Vector3
	local dip = hill(t, 0.36, LIFT + 0.05, LIFT + 0.1, LET - 0.12)
	local spring = ease((t - LET + 0.2) / 0.18) -- разгибается вместе с броском головы
	if t < LET then
		local up = ease((t - 0.08) / 0.42)
		local deck = (a + c) / 2 + out * 0.62 * k * (1 - 0.6 * spring) + V3(0, (-0.85 - 0.4 * dip + 0.7 * spring) * k, 0)
		hip = P0:Lerp(deck, up) + V3(0, -0.3 * k * sin(pi * up), 0)
		hip = Sea.soft(one, "deck", t, hip, if t < ON then 60 else 34)
		speed(one, hip, t)
	else
		local left = one.flyT or LET
		local v: Vector3 = one.flyV or ZERO
		v = V3(clamp(v.X, 6, 12), clamp(v.Y + 2.5, 13, 23), clamp(v.Z, -2, 9))
		hip = herm(one.fly or hip, v, H, V3(5, -15, 1), SAT - left, clamp((t - left) / (SAT - left), 0, 1))
	end
	local s = Stance.of({})
	s.hip = hip / k
	local air = hill(t, LET - 0.02, LET + 0.12, SAT - 0.14, SAT)
	local turn = yaw * (1 - ease((t - LET - 0.02) / 0.3)) -- доворачивается над седлом
	local bent = hill(t, 0.1, 0.38, LET - 0.16, LET)
	s.lean = V3(0.2 * bent + 0.5 * air + 0.14 * hill(t, 0, 0.1, 0.2, 0.34), turn, 0.1 * air)
	s.back = V3(0.15 * bent + 0.2 * dip + 0.15 * air, 0, 0)
	s.look = V3(0, -0.35 * bent + 0.5 * hill(t, LIFT, LIFT + 0.16, LET - 0.2, LET), 0)
	local pel = hip + V3(0, stand, 0)
	local spin = A(0, turn, 0) * A(-0.5 * air, 0, 0)
	local gone, done = ease((t - LET + 0.01) / 0.1), ease((t - SAT + 0.16) / 0.16)
	local r0: Vector3, l0: Vector3 = ride.rf * k, V3(-ride.lf.X, ride.lf.Y, ride.lf.Z) * k
	local function part(x: number, goal: Vector3): Vector3 -- ноги врозь, через рога
		local wide = ease((t - LET + 0.06) / 0.14)
		local p = V3((0.45 + 1.15 * wide) * x, -2.5 + 1.25 * wide, 0.5 - 0.75 * wide)
		return (pel + spin * (p * stand / 3)):Lerp(goal, done)
	end
	rf = rf:Lerp(part(1, r0), gone)
	lf = lf:Lerp(part(-1, l0), gone)
	s.lf, s.rf = V3(-lf.X, max(0, lf.Y), lf.Z) / k, V3(rf.X, max(0, rf.Y), rf.Z) / k
	local toe = 0.55 * hill(t, LET - 0.06, LET + 0.06, SAT - 0.14, SAT)
	s.lt = V3(turn, toe + 0.35 * hill(t, 0.17, 0.24, 0.31, 0.4), 0)
	s.rt = V3(-turn, toe + 0.35 * max(hill(t, 0.02, 0.08, 0.14, 0.22), hill(t, 0.32, 0.37, 0.42, ON)), 0)
	local reach, fling = hill(t, 0.1, 0.3, LET, LET + 0.1), hill(t, LET + 0.04, LET + 0.16, SAT - 0.14, SAT)
	for _, x in { "lh", "rh" } do
		(s :: any)[x] = V3(0.35, -1.75, -0.1):Lerp(V3(0.45, -1, -1.2), reach):Lerp(V3(1.5, 0.35, -0.3), fling)
	end
	s = Stance.mix(s, ride, ease((t - SAT + 0.1) / 0.14))
	local give = hill(t, SAT - 0.02, SAT + 0.1, SAT + 0.13, SAT + 0.4)
	s.back += V3(0.3 * give, 0, 0)
	s.look += V3(0.55 * hill(t, SAT + 0.06, SAT + 0.18, SAT + 0.24, SAT + 0.4), -0.15 * give, 0) -- глянул на голову, что подвезла
	local o: any = { step = t < LET }
	local horn = ease((t - 0.24) / 0.15) * (1 - ease((t - LET - 0.03) / 0.06))
	local hold = ease((t - SAT + 0.06) / 0.14)
	if hold > 0 then
		o.lh = { at = flip(Kit.grip(b, if side < 0 then -1 else 1), side), n = V3(-0.45, 0.85, 0.1), w = hold }
		o.rh = { at = flip(Kit.grip(b, if side < 0 then 1 else -1), side), n = V3(0.45, 0.85, 0.1), w = hold }
	elseif horn > 0 then
		o.rh = { at = at(V3(-0.62, 2.3, 0.2)), n = V3(0, 1, 0), w = horn }
		o.lh = { at = at(V3(0.62, 2.3, 0.2)), n = V3(0, 1, 0), w = horn }
	end
	return s, o
end

---------------------------------------------------------------------------
-- Сход: шея ложится мостками, игрок сбегает по ней в три шага, и голова поддаёт ему на прощание
---------------------------------------------------------------------------
local ASIDE = 0.75
local RAMP = V3(-4.5, 2.3, -3.9)
local LAND = 0.84
local JUMP = 0.58
local GO, FLOOR = off(2.9, ASIDE, RAMP), off(1.3, ASIDE, RAMP)
Hydra.leave = { long = 1.18, off = 0.34, feet = LAND, pose = function(one: any, t: number): (string?, number)
	local side, clock = one.side, one.body.t
	local n, f = letter(side), letter(-side)
	local w = invite(side, clock)
	local down = ease(t / 0.44)
	local toss = hill(t, JUMP - 0.12, JUMP + 0.03, JUMP + 0.07, JUMP + 0.34)
	local after = ease((t - JUMP - 0.1) / 0.42)
	w.y = -0.35 + (LOW + 0.35) * down + 0.45 * after
	w.roll = -side * 0.07 * down * (1 - after)
	local at = V3(-5, 9.2, -3.3):Lerp(RAMP, down) + V3(-0.9, 0, -0.6) * sin(pi * down) + V3(0, 1.5 * toss, 0)
	at = at:Lerp(V3(-4.9, 4.4, -4.4), after)
	w["h" .. n] = to(at, w.y)
	w["t" .. n] = V3(-0.1 - 0.15 * down + 0.45 * toss + 0.2 * after, (ASIDE - NOSE) * down, 0.12 * after)
	w["j" .. n] = 0.02 + 0.25 * after
	local off_, by = ease(t / 0.18), ease((t - 0.42) / 0.3) -- он бежит мимо: отклонилась и прижала гребень, потом проводила взглядом
	w.hA = V3(-side * (2.9 * off_ - 2.1 * by), -1.3 - 0.5 * after, -1.5 - 0.9 * off_ * (1 - by))
	w.tA = V3(-0.15 - 0.55 * off_ + 0.35 * by, side * 0.6 * off_ - side * 1.3 * by, -side * 0.15 * off_ * (1 - by))
	w["h" .. f] = V3(0.35, -1.6, -0.6)
	w["t" .. f] = V3(-0.22, 0.45 - 1.2 * down, 0)
	w.stiff = 0.7 + 1.7 * ease(t / 0.3)
	one.body.own.put, one.body.own.part = w, side
	return "offer", 0.1
end }
function Hydra.spot(one: any): CFrame
	return CF(-GO.X * one.side, 0, GO.Z) * A(0, -one.side * ASIDE, 0)
end
function Hydra.slide(one: any, t: number): (Stance.Spec, any)
	local b, k, side = one.body, one.doll.k, one.side
	local ride: any = Saddle.sit(one)
	if side > 0 then
		ride = Stance.flip(ride)
	end
	Hydra.plant(b)
	local stand, knees = one.doll.d.stand, one.doll.d.knees
	local key = letter(side)
	local function neck(name: string, p: Vector3, up: number): Vector3
		return flip(Kit.bone(b, name .. key) * (V3(-side * p.X, p.Y, p.Z) * b.s), side) + V3(0, up * b.s, 0)
	end
	local n1, n2 = neck("NeckB", V3(-1.3, 0.25, -0.4), 1.5), neck("NeckB", V3(-2.97, 0.56, -0.86), 1.35)
	local top = flip(crown(b, side, V3(0.1, 1.15, -0.9)), side)
	local face = V3(-sin(ASIDE), 0, -cos(ASIDE))
	local H: Vector3 = ride.hip * k
	local hip: Vector3
	if t < JUMP then
		hip = keys({ { 0, H }, { 0.1, H + V3(-0.1, 0.35 * k, -0.1) }, { 0.24, n1 + V3(0.2, -0.75 * k, 0.25) }, { 0.4, n2 + V3(0, -0.72 * k, 0) }, { 0.52, top + V3(0, -0.72 * k, 0) - face * 0.1 }, { JUMP + 0.04, top + V3(0, -0.3 * k, 0) + face * 0.5 } }, t)
		hip = Sea.soft(one, "run", t, hip, 48)
		speed(one, hip, t)
	else
		local left = one.flyT or JUMP
		local v: Vector3 = one.flyV or ZERO
		v = V3(clamp(v.X, -13, -4), clamp(v.Y, 2, 11), clamp(v.Z, -13, -4))
		hip = herm(one.fly or H, v, FLOOR, face * 7 + V3(0, if knees then -17 else -4, 0), LAND - left, clamp((t - left) / (LAND - left), 0, 1))
		if t > LAND then
			local w = t - LAND
			hip = FLOOR + (GO - FLOOR) * ((1 - exp(-6 * w)) / (1 - exp(-6 * (1.18 - LAND)))) + V3(0, if knees then -17 * k * w * exp(-11 * w) * (1 - ease((w - 0.2) / 0.14)) else 0, 0)
		end
	end
	local s = Stance.of({})
	s.hip = hip / k
	local run, fly, dip = hill(t, 0.06, 0.2, JUMP - 0.04, JUMP + 0.1), hill(t, JUMP - 0.04, JUMP + 0.08, LAND - 0.1, LAND), hill(t, LAND - 0.02, LAND + 0.1, LAND + 0.12, LAND + 0.3)
	local yaw = ASIDE * 1.25 * ease((t - 0.04) / 0.22) * (1 - 0.2 * ease((t - 0.4) / 0.2))
	s.lean = V3(0.08 * run - 0.12 * fly + 0.24 * dip, yaw, 0)
	s.back = V3(0.16 * run + 0.3 * dip, 0.16 * run * sin((t - 0.24) * 21), 0)
	s.look = V3(0, -0.32 * run - 0.2 * fly, 0)
	local pel = hip + V3(0, stand, 0)
	local spin = A(0, yaw, 0)
	local r0: Vector3, l0: Vector3 = ride.rf * k, V3(-ride.lf.X, ride.lf.Y, ride.lf.Z) * k
	local right = spin * V3(1, 0, 0)
	-- Левая на основание шеи, правая через гриб на её середину, левая на лоб, толчок.
	local lf = Sea.step(t, l0, n1 - right * 0.1, 0.02, 0.22, 0.5)
	lf = Sea.step(t, lf, top, 0.34, 0.5, 0.75)
	local rf = Sea.step(t, r0, n2 + right * 0.12, 0.08, 0.37, 1.3)
	local function air(x: number): Vector3
		local u = ease((t - JUMP) / 0.16)
		return pel + spin * (V3(0.35 * x, -1.9 - 0.35 * u, if x > 0 then -0.9 * u else 0.95 - 0.9 * u) * stand / 3)
	end
	rf = rf:Lerp(air(1), ease((t - 0.48) / 0.14))
	lf = lf:Lerp(air(-1), ease((t - JUMP) / 0.1))
	local function touch(p: Vector3, x: number, late: number): Vector3
		p = p:Lerp(FLOOR + right * 0.45 * k * x, ease((t - LAND + 0.12) / 0.12))
		return Sea.step(t, p, GO + right * 0.5 * k * x, late, late + 0.14, 0.3)
	end
	rf = touch(rf, 1, LAND + 0.08)
	lf = touch(lf, -1, LAND + 0.19)
	s.lf, s.rf = V3(-lf.X, max(0, lf.Y), lf.Z) / k, V3(rf.X, max(0, rf.Y), rf.Z) / k
	local toe = 0.3 * hill(t, JUMP - 0.05, JUMP + 0.04, JUMP + 0.1, LAND)
	s.lt, s.rt = V3(yaw, toe + 0.3 * hill(t, 0.3, 0.38, 0.42, 0.5), 0), V3(-yaw, toe + 0.3 * hill(t, 0.44, 0.52, 0.56, 0.7), 0)
	-- Руки в стороны: бежит, как по бревну.
	local joy, calm = hill(t, JUMP - 0.06, JUMP + 0.06, LAND - 0.1, LAND + 0.04), ease((t - LAND - 0.1) / 0.22)
	local sway = 0.35 * sin((t - 0.1) * 15)
	s.lh = V3(0.6, -1.3, 0.3):Lerp(V3(1.55, 0.1 + sway, -0.2), run):Lerp(V3(1.1, 1.2, 0), joy):Lerp(V3(0.95, -0.7, -0.8), dip):Lerp(V3(0.35, -1.9, 0), calm)
	s.rh = V3(0.6, -1.3, 0.3):Lerp(V3(1.55, 0.1 - sway, -0.2), run):Lerp(V3(1.2, 1.1, 0), joy):Lerp(V3(1, -0.6, -0.7), dip):Lerp(V3(0.35, -1.9, 0), calm)
	s = Stance.mix(ride, s, ease(t / 0.12))
	local o: any = { step = true }
	local hold = 1 - ease((t - 0.05) / 0.09)
	if hold > 0 then
		o.lh = { at = flip(Kit.grip(b, if side < 0 then -1 else 1), side), n = V3(-0.45, 0.85, 0.1), w = hold }
		o.rh = { at = flip(Kit.grip(b, if side < 0 then 1 else -1), side), n = V3(0.45, 0.85, 0.1), w = hold }
	end
	return s, o
end
-- Прощаются по-своему: та, что несла, тянется носом, средняя степенно кивает, обидчивая фыркает и отворачивается. Потом рысцой прочь и под снег.
function Hydra.depart(q: any, dt: number, tools: any): (CFrame, string?, number, boolean)
	local b, t = q.body, q.t
	local side: number = b.own.part or -1
	b.own.bye = t
	local n, f = letter(side), letter(-side)
	local nod, kiss, huff = hill(t, 0.25, 0.5, 0.56, 0.85), hill(t, 0.05, 0.4, 0.6, 0.95), hill(t, 0.32, 0.62, 0.9, 1.25)
	local w: any = { y = -0.5, roll = 0, stiff = 1.6, hold = 0.3, hA = V3(-side * 0.5, -1.3 - 1.1 * nod, -1.5 - 0.6 * nod), tA = V3(-0.1 - 0.35 * nod, -side * 0.75, 0), jA = 0.05 }
	w["h" .. n] = V3(0.3, -5 - 0.5 * kiss, -1.4 - 1 * kiss)
	w["t" .. n] = V3(0.05 + 0.15 * kiss, 0.3, 0.3 * sin(t * 7) * kiss)
	w["j" .. n] = 0.1 + 0.15 * kiss
	w["h" .. f] = V3(0.5 + 0.6 * huff, -1.4 + 0.8 * huff, -0.5)
	w["t" .. f] = V3(-0.1 + 0.25 * huff, -0.6 + 1.5 * huff, 0)
	w["j" .. f] = 0.3 * hill(t, 0.46, 0.56, 0.6, 0.72)
	b.own.put = w
	local at, sunk, gone = Sea.leave(q, dt, 1.15, 23, 2.15, 0.6, 1.9)
	b.own.leap = 0.35 + 0.65 * sunk
	if sunk > 0.2 and not q.dug then
		q.dug = true
		tools.puff((q.at * CF(0, 0.3, -4)).Position, 1.8)
		Fx.burst(q.at * CF(0, 0.5, -4.5), 14, CLOD)
		tools.hear(q.at.Position, "land", 0.7, 0.6)
	end
	local y = 2 * sin(pi * min(1, sunk * 1.5)) - 15 * ease((sunk - 0.2) / 0.8)
	return at * CF(0, y, 0) * A(-0.7 * ease((sunk - 0.15) / 0.5), 0, 0), if sunk > 0 then "air" elseif t < 1.1 then "offer" else nil, if sunk > 0 then 0.12 else 0.45, gone
end

---------------------------------------------------------------------------
-- Трюк: головы перекидываются седоком
---------------------------------------------------------------------------
Hydra.trick = { long = LONG, sound = 0.3, event = "big" }
-- подбросил гриб; поймала левая; бросила; поймала правая; бросила; поймала средняя на нос; бросила; сел
local A0, L1, L2, R1, R2, N1, N2, END = 0.56, 1, 1.38, 1.9, 2.28, 2.72, 3.42, 3.92
function P.trick(o: any, _: number, i: Kit.Info)
	rest(o, i)
	local t = (i.own.trick or 0) * LONG
	local on = ease(t / 0.35) * (1 - ease((t - END - 0.1) / 0.42))
	local squat, pop = hill(t, 0.05, 0.4, 0.44, A0), hill(t, 0.42, A0 + 0.03, A0 + 0.08, A0 + 0.5)
	local give = hill(t, END - 0.02, END + 0.11, END + 0.14, END + 0.45)
	local function catch(a: number): number -- подалась вниз под весом
		return hill(t, a - 0.03, a + 0.12, a + 0.15, a + 0.36)
	end
	local function toss(a: number): number
		return hill(t, a - 0.16, a + 0.03, a + 0.06, a + 0.4)
	end
	local cL, tL, cR, tR, cN, tN = catch(L1), toss(L2), catch(R1), toss(R2), catch(N1), toss(N2)
	o.y = -0.4 - 1.0 * squat + 0.5 * pop - 0.35 * (cL + cR + cN) + 0.25 * (tL + tR + tN) - 0.3 * give
	o.pitch = -0.02 * squat + 0.05 * tN + 0.03 * cN
	o.roll = 0.07 * hill(t, A0, L1 + 0.1, L2 - 0.1, L2 + 0.2) - 0.07 * hill(t, L2 + 0.1, R1 + 0.1, R2 - 0.1, R2 + 0.3)
	o.x = -0.35 * hill(t, A0, L1, L2, R1) + 0.35 * hill(t, L2 + 0.1, R1, R2, N1)
	o.swell = 0.06 * squat
	-- Левая: ловит охотно. Правая: смотрит мимо, в последний миг подставляется. Средняя: пригнулась, пока он летит над ней, потом нос вверх.
	local wantL = hill(t, 0.3, 0.8, L2 + 0.1, L2 + 0.7)
	local atL = V3(-5, 8.2, -3.3):Lerp(V3(-4.5, 10.4, -1.5), wantL) + V3(0, -1.7 * cL + 1.5 * tL, 0)
	o.hL = o.hL:Lerp(to(atL, o.y), on)
	local follow = hill(t, L2 + 0.1, L2 + 0.4, N2, END) -- дальше провожает его взглядом
	o.tL = o.tL:Lerp(V3(0.05 + 0.35 * hill(t, 0.3, 0.6, L1 - 0.2, L1) - 0.12 * cL + 0.3 * tL + 0.35 * follow, 0.15 - 0.9 * follow, 0), on)
	local wantR = hill(t, L2 + 0.22, R1 - 0.06, R2 + 0.1, R2 + 0.6)
	local atR = V3(-5.2, 8.1, -3.4):Lerp(V3(-4.5, 10.4, -1.5), wantR) + V3(0, -2.1 * cR + 1.5 * tR, 0)
	o.hR = o.hR:Lerp(to(atR, o.y), on)
	local sulk = hill(t, 0.2, 0.6, L2 + 0.15, R1 - 0.1)
	local watch = hill(t, N1 - 0.2, N1 + 0.1, N2, END)
	o.tR = o.tR:Lerp(V3(0.05 - 0.14 * cR + 0.3 * tR + 0.3 * watch, 0.15 + 0.85 * sulk - 0.9 * watch, 0.12 * cR), on)
	local duck, seal = hill(t, 0.3, 0.75, R1 - 0.05, N1 - 0.25), hill(t, R2 - 0.02, N1 - 0.06, N2 - 0.02, N2 + 0.34)
	local juggle = hill(t, N1 + 0.1, N1 + 0.25, N2 - 0.12, N2)
	local bowed = hill(t, N2 + 0.08, N2 + 0.3, END - 0.06, END + 0.3) -- убрала гребень с его дороги
	o.hA = o.hA:Lerp(V3(0, -3.6 * duck - 2 * bowed - 0.5 * seal - 1.3 * cN + 1.5 * tN, -2.6 * duck - 2.4 * bowed + 0.4 * seal) + V3(0.32 * sin((t - N1) * 7.5), 0, 0.16 * sin((t - N1) * 5)) * juggle, on)
	o.tA = o.tA:Lerp(V3(-0.3 * duck - 0.3 * bowed + 1.02 * seal - 0.1 * cN + 0.3 * tN, 0, 0.05 * juggle * sin((t - N1) * 7.5 - 0.6)), on)
	o.jA = 0.05 + 0.1 * duck
	o.jL = 0.05 + 0.3 * hill(t, L1 - 0.3, L1 - 0.1, L1, L1 + 0.1) + 0.3 * tL
	o.jR = 0.35 * tR + 0.25 * hill(t, R1, R1 + 0.06, R1 + 0.1, R1 + 0.25)
	o.stiff, o.hold = 1 + 1.3 * on, 0.5 - 0.35 * on
	o.tu = 0.02 + 0.25 * squat - 0.25 * (pop + tL + tR + tN)
	o.sway = 0.09 + 0.08 * on
end
function Hydra.stunt(one: any, u: number, s: any, hands: any, _: number, tools: any)
	local b, k, t, hits = one.body, one.doll.k, u * LONG, one.hits
	local stand = one.doll.d.stand
	local EVENTS = { { "pop", A0, "whoosh", 0.9 }, { "l1", L1, "land", 1.3 }, { "l2", L2, "whoosh", 1 }, { "r1", R1, "land", 1.2 }, { "r2", R2, "whoosh", 1.05 }, { "n1", N1, "land", 1.45 }, { "n2", N2, "whoosh", 0.85 }, { "sat", END, "land", 0.95 } }
	if t < 0.3 then
		for _, e in EVENTS do
			hits[e[1]] = false
		end
		one.fly = nil
	end
	local at: Vector3 = one.at.Position
	for _, e in EVENTS do
		if t > (e[2] :: number) and not hits[e[1]] then
			hits[e[1]] = true
			tools.hear(at, e[3], e[4], 0.5)
			if e[1] == "sat" then
				Kit.hit(b, 4 * b.s)
				Fx.burst(one.at * CF(0, 8, 1.2), 14, SPORE)
			elseif e[1] == "pop" then
				Fx.burst(one.at * CF(0, 7.8, 1.2), 12, SPORE)
			end
		end
	end
	-- Где стоит на голове: таз и две ступни. Ноги гасят удар и толкают с той тяжестью, что у всех в игре.
	local G = workspace.Gravity
	local function head(side: number, when: number, out: number): (Vector3, Vector3, Vector3)
		local r, l = crown(b, side, V3(-STAND.X, STAND.Y + 0.22, STAND.Z)), crown(b, side, STAND + V3(0, 0.22, 0)) -- между шипами воротника, не в них
		if r.Z > l.Z then -- смотрит вправо: правая ступня сзади
			r, l = l, r
		end
		local low = if side < 0 then Sea.squat(t - when, out - t, G * (L1 - A0) / 2, G * (R1 - L2) / 2) else Sea.squat(t - when, out - t, G * (R1 - L2) / 2, G * (N1 - R2) / 2)
		return (r + l) / 2 - V3(0, 0.25 * k + low, 0), l, r
	end
	local nose = tip(b, V3(0, 0.05, -3.95))
	local function ball(): Vector3
		return nose - V3(0, 0.12 * k + Sea.squat(t - N1, N2 - t, G * (N1 - R2) / 2, G * (END - N2) / 2 - 8), 0)
	end
	local gather = hill(t, 0.06, 0.4, 0.46, A0 + 0.1)
	if t < A0 or t > END then
		if t > A0 - Sea.PUSH and t < A0 then -- встал рывком, грибы подбросили
			local from = s.hip.Y * k
			local go = Sea.kick(from + 2, head(-1, L1, L2).Y, L1 - A0)
			s.hip += V3(0, go * (t - A0 + Sea.PUSH) ^ 2 / (2 * Sea.PUSH) / k, 0)
		end
		s.back += V3(0.35 * gather, 0, 0)
		s.look += V3(0, 0.4 * hill(t, 0, 0.2, 0.3, A0), 0)
		one.fly, one.flyT, one.flyV = s.hip * k, t, nil
		local give = hill(t, END - 0.02, END + 0.1, END + 0.14, END + 0.4)
		s.back += V3(0.34 * give, 0, 0)
		if t > END then
			local p = t - END
			s.hip -= V3(0, (if p < 0.07 then 1 - (1 - p / 0.07) ^ 2 else 1 - ease((p - 0.07) / 0.24)) * 1.35 / k, 0) -- плюхнулся: шляпка гриба прогнулась
		end
		if t > END then
			hands.lh, hands.rh = { free = 1 - ease((t - END) / 0.16) }, { free = 1 - ease((t - END) / 0.16) }
		end
		return
	end
	local hip: Vector3, lf: Vector3, rf: Vector3 = ZERO, ZERO, ZERO
	local pitch: number, yaw: number, roll: number = 0, 0, 0
	local tuck: number, star: number, held = 0, 0, false
	local RIGHT = -1.35
	local function flight(a: number, c: number, goal: Vector3): number
		a = min(a, one.flyT or a) -- с последнего кадра на голове: без остановки в воздухе
		local e
		hip, e = Sea.arc(one.fly, goal, t - a, c - a)
		return e
	end
	if t < L1 then
		local goal = head(-1, L1, L2)
		local e = flight(A0, L1, goal)
		yaw = RIGHT * ease(e)
		star = hill(e, 0, 0.3, 0.6, 1)
	elseif t < L2 then
		hip, lf, rf = head(-1, L1, L2)
		yaw = RIGHT
		held = true
	elseif t < R1 then
		local goal = head(1, R1, R2)
		local e = flight(L2, R1, goal)
		yaw = RIGHT
		pitch = TAU * ease((e - 0.06) / 0.84)
		tuck = hill(e, 0.05, 0.28, 0.66, 0.95)
	elseif t < R2 then
		hip, lf, rf = head(1, R1, R2)
		yaw = RIGHT
		held = true
		roll = 0.22 * hill(t, R1 + 0.02, R1 + 0.14, R1 + 0.18, R2 - 0.04) -- качнуло: чуть не уронила
	elseif t < N1 then
		local e = flight(R2, N1, ball())
		yaw = RIGHT + (-pi - RIGHT) * ease(e)
		star = hill(e, 0, 0.3, 0.7, 1)
	elseif t < N2 then
		hip = ball()
		held = true
		yaw = -pi
		roll = -0.13 * sin((t - N1) * 7.5 - 0.5) * hill(t, N1 + 0.1, N1 + 0.25, N2 - 0.15, N2)
		local right = A(0, yaw, 0) * V3(1, 0, 0)
		local kick = hill(t, N1 + 0.1, N1 + 0.28, N2 - 0.24, N2 - 0.06)
		lf = nose
		rf = (nose + right * 0.25 * k):Lerp(nose + right * 1.75 * k + V3(0, 0.95 * k, 0), kick) -- на одной ноге
	else
		local e = flight(N2, END, s.hip * k)
		pitch = TAU * ease((e - 0.04) / 0.8)
		tuck = hill(e, 0.05, 0.28, 0.6, 0.88)
		yaw = -pi - pi * ease((e - 0.35) / 0.55)
	end
	if held then
		one.fly, one.flyT = hip, t
	end
	local st: any = Stance.of({})
	st.hip = hip / k
	st.lean = V3(near(pitch), near(yaw), roll)
	local sink = if held then hill(t, L1, L1 + 0.13, L1 + 0.16, L1 + 0.36) + hill(t, R1, R1 + 0.13, R1 + 0.16, R1 + 0.36) + hill(t, N1, N1 + 0.13, N1 + 0.16, N1 + 0.36) else 0
	st.back = V3(0.5 * tuck + 0.35 * sink - 0.1 * star, 0, 0)
	st.look = V3(0, 0.25 * star - 0.35 * sink, 0)
	local pel = hip + V3(0, stand, 0)
	local spin = A(0, yaw, 0) * A(-pitch, 0, -roll)
	local function leg(x: number): Vector3
		local p = V3((0.42 + 0.75 * star) * x, -2.75 + 0.55 * star + 1.65 * tuck, -0.05 - 0.6 * tuck + 0.12 * x * star)
		return pel + spin * (p * stand / 3)
	end
	-- Ступни отрываются и ставятся не за кадр.
	local r2, l2 = leg(1), leg(-1)
	if held then
		local a = if t < L2 then L1 elseif t < R2 then R1 else N1
		local w = ease((t - a + 0.02) / 0.05)
		lf = l2:Lerp(lf, w)
		rf = r2:Lerp(rf, w)
	else
		lf = l2
		rf = r2
		local goals = if t < L1 then { L1, -1 } elseif t < R1 and t > L2 then { R1, 1 } else nil
		if goals then
			local _, l3, r3 = head(goals[2], goals[1], goals[1] + 0.4)
			local w = ease((t - goals[1] + 0.1) / 0.1)
			lf = lf:Lerp(l3, w)
			rf = rf:Lerp(r3, w)
		elseif t > R2 and t < N1 then
			local w = ease((t - N1 + 0.1) / 0.1)
			lf = lf:Lerp(nose, w)
			rf = rf:Lerp(nose + A(0, yaw, 0) * V3(0.25 * k, 0, 0), w)
		elseif t > N2 then
			local w = ease((t - END + 0.15) / 0.15)
			lf = lf:Lerp(V3(-s.lf.X, s.lf.Y, s.lf.Z) * k, w)
			rf = rf:Lerp(s.rf * k, w)
		end
	end
	st.lf, st.rf = V3(-lf.X, max(0, lf.Y), lf.Z) / k, V3(rf.X, max(0, rf.Y), rf.Z) / k
	local toe = if held then 0 else 0.5 * (1 - tuck)
	st.lt, st.rt = V3(near(yaw), toe, 0), V3(-near(yaw), toe, 0)
	local proud = hill(t, N1 + 0.14, N1 + 0.3, N2 - 0.16, N2)
	local sway = 0.3 * sin(t * 13) * (1 - proud)
	local arms = V3(1.45, 0.25, -0.2):Lerp(V3(0.5, -0.9, -1), tuck):Lerp(V3(1.2, 1.25, 0), max(star, proud))
	st.lh, st.rh = arms + V3(0, sway * (1 - tuck), 0), arms - V3(0, sway * (1 - tuck), 0)
	local m = Stance.mix(table.clone(s), st, ease((t - A0) / 0.14) * (1 - ease((t - END + 0.08) / 0.08)))
	m.hip = st.hip -- полёт начинается с седла и кончается в нём: подгонять нечего
	for key, v in m :: any do
		s[key] = v
	end
	local loose = ease((t - A0) / 0.1) * (1 - ease((t - END + 0.05) / 0.1))
	hands.lh, hands.rh = { free = loose }, { free = loose }
end
function Hydra.thud(one: any, power: number, tools: any)
	for _, x in { -1.7, 1.7 } do
		Fx.burst(one.at * CF(x, 0.2, -1.6) * A(-0.7, 0, 0), math.ceil(8 * min(1, power)), SPRAY)
	end
	tools.hear(one.at.Position, "land", 0.7, 0.5 * min(1, power))
end
-- Каждая поза говорит про все головы: иначе, пока одна гаснет, а другая набирает, шея выгнулась бы не туда.
for name, pose in P do
	P[name] = function(o: any, p: number, i: Kit.Info)
		pose(o, p, i)
		for k, v in DEFAULT do
			if o[k] == nil then
				o[k] = v
			end
		end
	end
end
return Hydra :: Kit.Look
