--!strict
-- Начало игры: сама история. Один отсчёт q: ноль это миг хватки, раньше кража, рёв, бегство. Всё здесь чистые функции q,
-- поэтому та же история идёт вперёд, замирает и отматывается назад, а при 24 и 60 кадрах она одна.
local Env = require(script.Parent.Env)
local Rig = require(script.Parent.Rig)
local Make = require(script.Parent.Make)
local Path = require(script.Parent.Path)
local Double = require(script.Parent.Double)
local Kit = require(script.Parent.IntroKit)
local Den = require(script.Parent.IntroDen)
local Heist = require(script.Parent.IntroHeist)

local Story = {}
local V3, CF, A = Vector3.new, CFrame.new, CFrame.Angles
local sin, cos, pi, clamp, floor = math.sin, math.cos, math.pi, math.clamp, math.floor
local LANE = require(game:GetService("ReplicatedStorage"):WaitForChild("Shared"):WaitForChild("Balance")).LANE
local ease, track, palm = Kit.ease, Kit.track, Kit.palm

Story.EGG = 3.6
Story.NOSE = V3(0, 0.6, -5.4) -- в мерках йети от шеи
Story.HEIGHT = 30 -- рост йети во всём начале один
Story.FROM = -16 -- игрок у входа, йети спит с яйцом
local LAIR, BED = Den.LAIR, Den.BED

---------------------------------------------------------------------------
-- Сани: стоят, срываются, едут ровно
---------------------------------------------------------------------------
local CRUISE, GO, RAMP = 62, -3.6, 1.3 -- 62: ход первой погони в Sim
Story.JOLT = -0.24 -- полоз налетает на сугроб: сани в воздухе, яйцо выскальзывает
-- Звери рвут от когтей: после мига хватки сани идут быстрее ровно настолько, чтобы лапа осталась позади.
local SPURT = 24
local function area(t: number, long: number): number -- путь под ease(t / long)
	local u = clamp(t / long, 0, 1)
	return long * (u ^ 3 - u ^ 4 / 2) + math.max(0, t - long)
end
function Story.speed(q: number): number
	return CRUISE * ease((q - GO) / RAMP) + SPURT * (ease(q / 0.22) - ease((q - 1) / 0.7))
end
function Story.d(q: number): number
	return CRUISE * area(q - GO, RAMP) + SPURT * (area(q, 0.22) - area(q - 1, 0.7))
end
function Story.base(q: number): CFrame
	return Path.frame(Story.d(q))
end
-- Уворот: side выбирает игрок, влево -1. До нажатия сани идут посередине.
Story.side = -1
function Story.x(q: number): number
	return Story.side * LANE * ease(q / 0.44)
end

---------------------------------------------------------------------------
-- Йети
---------------------------------------------------------------------------
-- Путь: из логова через вход, дугой к дороге и по ней. s меряется расстоянием вдоль трассы, до дороги оно меньше нуля.
local JOIN = 14
local line: { { at: Vector3, s: number } } = {}
do
	local e, w = LAIR.Position * V3(1, 0, 1), V3(0, 0, Path.START_Z - JOIN)
	local p1, p2 = e + LAIR.LookVector * 45, w + V3(0, 0, 60)
	local last, long = e, 0
	local all = {}
	for i = 0, 60 do
		local u = i / 60
		local k = 1 - u
		local at = e * k ^ 3 + p1 * (3 * k * k * u) + p2 * (3 * k * u * u) + w * u ^ 3
		long += (at - last).Magnitude
		last = at
		all[i + 1] = { at = at, s = long }
	end
	for _, p in all do
		p.s += JOIN - long
	end
	line = all
end
local OUT = line[1].s -- здесь он на пороге
local LIE = OUT - (BED.Position - LAIR.Position).Magnitude -- здесь лежал
local function way(s: number): CFrame
	if s >= JOIN then
		return Path.frame(s)
	elseif s <= OUT then
		local dir = LAIR.LookVector
		local at = line[1].at + dir * (s - OUT)
		return CFrame.lookAt(at, at + dir)
	end
	local i = 1
	while line[i + 1].s < s do
		i += 1
	end
	local a, b = line[i], line[i + 1]
	local u = (s - a.s) / (b.s - a.s)
	local before, after = line[math.max(1, i - 1)].at, line[math.min(#line, i + 2)].at
	local at = a.at:Lerp(b.at, u)
	return CFrame.lookAt(at, at + (b.at - before).Unit:Lerp((after - a.at).Unit, u))
end
Story.way = way
local RUN = { { -6.3, LIE }, { -5.9, LIE + 14 }, { -5.35, OUT - 3 }, { -4.5, OUT - 3 }, { -4.18, OUT + 17 }, { -3.85, OUT + 25 }, { -3.2, OUT + 46 }, { -2.6, -46 }, { -2.2, -17 }, { -1.9, 7.8 }, { -1.5, 41.6 }, { -1, 82.1 } }
local LAND = 0.4
-- Догоняет на 19,5 studs в секунду, в миг хватки он в 19 позади саней.
function Story.yetiAt(q: number): number
	if q > LAND then -- проехал мордой по снегу и встал
		return Story.d(0) - 19 + 81.5 * LAND + 81.5 * 0.35 * (1 - math.exp(-(q - LAND) / 0.35))
	end
	return if q > -1.5 then Story.d(0) - 19 + 81.5 * q else track(RUN, q)
end

-- Галоп: лапы стоят там, где встали, и отрываются, когда тело ушло вперёд. Всё от пройденного пути, поэтому не скользят ни на какой скорости.
local STRIDE, LEAP = 67, -0.55 -- LEAP: миг, когда задние оттолкнулись в последний раз
Story.LEAP = LEAP
local PHASE = 0.74 - Story.yetiAt(LEAP) / STRIDE
type Limb = { key: string, off: number, duty: number, x: number, y: number, fore: number, high: number }
local LIMBS: { Limb } = {
	{ key = "HR", off = 0, duty = 0.22, x = 6.4, y = 1.5, fore = 5.9, high = 4.2 },
	{ key = "HL", off = 0.1, duty = 0.22, x = -6.4, y = 1.5, fore = 5.9, high = 4.2 },
	{ key = "FR", off = 0.42, duty = 0.18, x = 4, y = 1.3, fore = -3.4, high = 1.5 },
	{ key = "FL", off = 0.5, duty = 0.18, x = -4, y = 1.3, fore = -3.4, high = 1.5 },
}
local function phase(s: number): number
	return s / STRIDE + PHASE
end
local function limb(l: Limb, s: number, K: number): CFrame
	local f = phase(s) - l.off
	local k = floor(f)
	f -= k
	local spot = (k + l.off - PHASE + l.duty / 2) * STRIDE + l.fore * K
	local lift, pitch = 0, 0
	if f < l.duty then
		pitch = -0.55 * ease((f / l.duty - 0.6) / 0.4)
		lift = 0.5 * ease((f / l.duty - 0.6) / 0.4)
	else
		local u = (f - l.duty) / (1 - l.duty)
		spot += STRIDE * (0.3 * ease(u) + 0.7 * u)
		lift = 0.5 * (1 - ease(u / 0.3)) + l.high * sin(pi * (0.6 * ease(u) + 0.4 * u))
		pitch = -0.55 * (1 - ease(u / 0.25)) - 1.1 * sin(pi * u) + 0.25 * ease((u - 0.7) / 0.15) * (1 - ease((u - 0.88) / 0.12))
	end
	return way(spot) * CF(l.x * K, (l.y + lift) * K, 0) * A(pitch, 0, 0)
end
-- Для чисел: насколько лапа разошлась со своим следом.
function Story.planted(q: number, K: number): { [string]: CFrame }
	local out, s = {}, Story.yetiAt(q)
	for _, l in LIMBS do
		if (phase(s) - l.off) % 1 < l.duty * 0.6 then
			out[l.key] = limb(l, s, K)
		end
	end
	return out
end
local FIST, OPEN = { 0.12, 0.08, 0.08, 0.12, 0.25 }, { 1, 1.05, 1, 0.95, 1 }
-- s: где он на трассе, fast: насколько полный ход. Конец погони берёт отсюда же.
function Story.gallop(s: number, fast: number, stand: CFrame, K: number): Kit.Pose
	local f = phase(s)
	local function w(at: number): number
		return sin(2 * pi * (f - at))
	end
	local turn = select(2, (way(s - 7):ToObjectSpace(way(s + 7))):ToEulerAnglesYXZ())
	local out: Kit.Pose = {
		p = V3(0.3 * w(0.1), -2.3 + 1.2 * fast * w(0.62), 0.5 * w(0.4)), r = V3(-0.13 * fast * w(0.02) - 0.04, 0.05 * w(0.2), 0.04 * w(0.1) + turn * 0.55 * fast),
		chest = V3(0.15 * fast * w(0.5), 0.06 * w(0.3), 0.05 * w(0.2)), neck = V3(0.12 + 0.12 * fast * w(0.1), -turn * 0.3, 0), head = V3(0.14 + 0.1 * fast * w(0.2), -turn * 0.4, 0.05 * w(0.35)),
		jaw = 0.62 + 0.22 * w(0.15), brow = { 1, 1 }, lid = { 0, 0 }, beard = V3(0.35 + 0.25 * w(0.3), 0, 0.12 * w(0.5)), cape = V3(0.35 + 0.25 * w(0.75), 0, 0.15 + 0.12 * w(0.85)),
		gL = FIST, gR = FIST,
	}
	for _, l in LIMBS do
		local at = stand:ToObjectSpace(limb(l, s, K))
		local goal = at.Position / K
		out[l.key] = CF(goal) * at.Rotation
		-- Колено вперёд, локоть назад, всегда поперёк самой ноги: иначе на полном выносе сустав перещёлкивает.
		local arm, side = string.sub(l.key, 1, 1) == "H", math.sign(l.x)
		local from = if arm then V3(side * 5.4, 13.2, -1.9) else V3(side * 2.5, 6.4, 4.5)
		local across = Vector3.xAxis:Cross((goal - from).Unit)
		out[(if arm then "e" else "k") .. string.sub(l.key, 2)] = if arm then V3(side * 0.9, 0, 0) - across else V3(side * 0.3, 0, 0) + across
	end
	return out
end
local function gallop(q: number, stand: CFrame, K: number): Kit.Pose
	return Story.gallop(Story.yetiAt(q), clamp((Story.yetiAt(q + 0.05) - Story.yetiAt(q - 0.05)) / 0.1 / 80, 0, 1), stand, K) -- на малом ходу тело не скачет
end
Story.steps = {} :: { { q: number, at: CFrame } } -- куда и когда встают лапы: оттуда летит снег

-- Прыжок и хватка. Тело летит по дуге (peak в −0,2), правая лапа из-за плеча накрывает сани.
local function rise(q: number): number
	return if q < LAND then 2.1 - 15.8 * (q + 0.2) ^ 2 else -3.6 - 0.9 * ease((q - LAND) / 0.12) + 1.1 * ease((q - 0.75) / 0.5)
end
local JUMP: { Kit.Key } = {
	{ -1.05, { r = V3(-0.1, 0, 0), chest = V3(0.05, 0, 0), neck = V3(0.2, 0, 0), head = V3(0.2, 0, 0), jaw = 0.6, HR = CF(8, 3.5, -6) * A(-0.5, 0, 0), HL = CF(-7, 3, -7) * A(-0.4, 0, 0), gR = FIST, gL = FIST, eR = V3(1, 0.3, 0.6), eL = V3(-1, 0.2, 0.6), beard = V3(0.4, 0, 0), cape = V3(0.2, 0, 0.1) } },
	{ -0.7, { r = V3(0.02, -0.12, -0.04), chest = V3(0.16, -0.28, 0), neck = V3(0.1, 0.12, 0), head = V3(0.12, 0.12, -0.05), jaw = 0.35, HR = palm(V3(11, 12, -1.5), V3(0.3, -0.2, -1), V3(0.35, 1, 0.2)), HL = CF(-6.5, 2.2, -8.5) * A(-0.2, 0, 0), gR = { 0.3, 0.35, 0.35, 0.3, 0.4 }, gL = FIST, eR = V3(1, 0.3, 0.9), eL = V3(-1, 0.2, 0.6), beard = V3(0.1, 0, 0), cape = V3(0.1, 0, 0.1) } },
	{ -0.42, { p = V3(0, 0, 0), r = V3(-0.04, -0.1, -0.05), chest = V3(0.1, -0.2, 0), neck = V3(0.2, 0.1, 0), head = V3(0.2, 0.1, 0), jaw = 0.75, HR = palm(V3(9.5, 18.5, -5), V3(0, -0.35, -1), V3(0.1, 1, -0.2)), HL = palm(V3(-10, 9, -9), V3(0.3, -0.7, -0.7), V3(-0.3, 0.6, -1)), gR = OPEN, gL = { 0.6, 0.7, 0.7, 0.6, 0.7 }, eR = V3(1, 0.4, 0.7), eL = V3(-1, 0, 0.6), beard = V3(-0.1, 0, 0), cape = V3(0.35, 0, 0.2) } },
	{ -0.18, { p = V3(-0.6, -0.4, 1.4), r = V3(-0.14, 0.02, 0.03), chest = V3(0, 0, 0), neck = V3(0.27, 0.06, 0), head = V3(0.28, 0.1, 0.02), jaw = 1.02, HR = palm(V3(7.6, 14.6, -7), V3(-0.75, -0.6, -0.2), V3(-0.3, 0.55, -1)), HL = palm(V3(-11, 13, -8.5), V3(0.45, -0.7, -0.8), V3(-0.2, 0.6, -1)), gR = { 0.95, 1, 1, 0.95, 0.9 }, gL = OPEN, eR = V3(1, 0.6, 0.4), eL = V3(-1, -0.2, 0.6), beard = V3(0.2, 0, 0.1), cape = V3(0.55, 0, 0.3) } },
	-- Стоп-кадр: ладонь с одного бока, пасть с другого, игрок в просвете.
	{ 0, { p = V3(-1.2, -0.7, 2.6), r = V3(-0.28, 0.12, 0.1), chest = V3(-0.12, 0.25, 0), neck = V3(0.27, 0.1, 0), head = V3(0.24, 0.16, 0.05), jaw = 1, HR = palm(V3(5.8, 12.9, -8.6), V3(-0.95, -0.35, -0.1), V3(-0.3, 0.05, -1)), HL = palm(V3(-10.5, 13.5, -9), V3(0.45, -0.7, -0.8), V3(-0.2, 0.5, -1)), gR = { 0.5, 0.55, 0.55, 0.5, 0.5 }, gL = { 0.95, 1, 1, 0.9, 1 }, eR = V3(1, 0.6, 0.3), eL = V3(-1, -0.2, 0.6), beard = V3(0.35, 0, 0.1), cape = V3(0.5, 0, 0.3) } },
	{ 0.16, { p = V3(-0.6, 0, 1.4), r = V3(-0.36, 0.08, 0.08), chest = V3(-0.14, 0.15, 0), neck = V3(0.14, 0, 0), head = V3(0.06, 0.06, 0.05), jaw = 0.75, HR = palm(V3(2.6, 8.4, -9), V3(-0.7, -0.7, -0.1), V3(-0.4, 0.05, -1)), HL = palm(V3(-8, 7, -11.5), V3(0.3, -0.9, -0.4), V3(0, 0.1, -1)), gR = { 0.05, 0.05, 0.05, 0.05, 0.1 }, gL = OPEN, eR = V3(1, 0.5, 0.4), eL = V3(-1, 0.1, 0.6), beard = V3(0.2, 0, 0.1), cape = V3(0.4, 0, 0.3) } },
	{ 0.4, { p = V3(0, 0, 0), r = V3(-0.52, 0.04, 0.04), chest = V3(-0.1, 0.05, 0), neck = V3(-0.05, 0, 0), head = V3(-0.25, 0, 0.1), jaw = 0.1, HR = CF(5.4, 1.4, -13) * A(-0.2, -0.3, 0), HL = CF(-8, 1.4, -11.5) * A(-0.2, 0.3, 0), gR = OPEN, gL = OPEN, eR = V3(1, 0.4, 0.4), eL = V3(-1, 0.4, 0.4), beard = V3(-0.3, 0, 0), cape = V3(-0.2, 0, 0.2) } },
	{ 0.62, { r = V3(-0.66, 0, 0.06), chest = V3(-0.05, 0, 0), neck = V3(-0.1, 0, 0), head = V3(-0.42, 0, 0.12), jaw = 0, HR = CF(6.4, 1.4, -11) * A(0, -0.4, 0), HL = CF(-8.4, 1.4, -9.6) * A(0, 0.4, 0), gR = OPEN, gL = OPEN, eR = V3(1, 0.4, 0.4), eL = V3(-1, 0.4, 0.4), beard = V3(0.2, 0, 0), cape = V3(-0.4, 0, 0.1) } },
	{ 1.15, { r = V3(-0.42, 0, 0), chest = V3(-0.1, 0, 0), neck = V3(0, 0, 0), head = V3(-0.3, 0.1, 0.05), jaw = 0, HR = CF(7.4, 1.4, -9.4) * A(0, -0.3, 0), HL = CF(-8, 1.4, -8.8) * A(0, 0.3, 0), gR = FIST, gL = FIST, eR = V3(1, 0.3, 0.5), eL = V3(-1, 0.3, 0.5), beard = V3(0, 0, 0), cape = V3(0.1, 0, 0) } },
	{ 1.75, { r = V3(-0.1, 0, 0), chest = V3(0, 0, 0), neck = V3(0.25, 0, 0), head = V3(0.25, 0, 0), jaw = 0.8, HR = CF(7.4, 1.4, -8.8) * A(0, -0.2, 0), HL = CF(-7.6, 1.4, -8.4) * A(0, 0.2, 0), gR = FIST, gL = FIST, eR = V3(1, 0.2, 0.5), eL = V3(-1, 0.2, 0.5), beard = V3(0.4, 0, 0), cape = V3(0.3, 0, 0.1) } },
}
local AIR: { Kit.Key } = { -- ноги в полёте: брошены назад, колени вниз
	{ -0.55, { kL = V3(-0.35, -0.6, -0.8), kR = V3(0.35, -0.6, -0.8), FL = CF(-4.2, 2.4, 9.5) * A(-1, 0, 0), FR = CF(4.2, 2, 9.5) * A(-1, 0, 0) } },
	{ -0.25, { kL = V3(-0.35, -0.8, -0.5), kR = V3(0.35, -0.8, -0.5), FL = CF(-4.6, 4.2, 9) * A(-1.35, 0, 0), FR = CF(4.4, 3, 8) * A(-1.15, 0, 0) } },
	{ 0, { kL = V3(-0.35, -0.8, -0.5), kR = V3(0.35, -0.8, -0.5), FL = CF(-4.4, 3.4, 7.5) * A(-1.1, 0, 0), FR = CF(4.4, 2, 5) * A(-0.7, 0, 0) } },
	{ 0.4, { kL = V3(-0.35, -1, -0.1), kR = V3(0.35, -1, -0.1), FL = CF(-4.4, 5, 9.5) * A(-1.5, 0, 0), FR = CF(4.4, 4, 9) * A(-1.3, 0, 0) } },
	{ 0.62, { kL = V3(-0.35, -1, -0.1), kR = V3(0.35, -1, -0.1), FL = CF(-4.6, 6.2, 8) * A(-1.9, 0, 0), FR = CF(4.6, 5.6, 8.2) * A(-1.8, 0, 0) } },
	{ 1.1, { kL = V3(-0.35, -0.4, -0.9), kR = V3(0.35, -0.4, -0.9), FL = CF(-4.6, 1.4, 6) * A(-0.4, 0, 0), FR = CF(4.6, 1.4, 6.4) * A(-0.4, 0, 0) } },
	{ 1.4, { kL = V3(-0.35, 0.1, -1), kR = V3(0.35, 0.1, -1), FL = CF(-4.6, 1.3, 5) , FR = CF(4.6, 1.3, 5.4) } },
}
local BRACE = { { -1.05, -2.2 }, { -0.78, -3.4 }, { -0.66, -2.2 }, { -0.55, 0.16 } } -- присел и распрямился
local LAG = { chest = 0.02, neck = 0.035, head = 0.05, gR = -0.015, gL = 0.03, beard = 0.05, cape = 0.06 }

-- Кража на отмотке: какой она была в миг q.
function Story.heist(q: number): Heist.State
	return {
		s = if q < -13.6 then track({ { -16, 0 }, { -15.7, 0 }, { -14.6, Heist.NEAR } }, q) else track({ { -13.2, Heist.POPPED }, { -12.2, Heist.STEAL }, { -12, Heist.STEAL } }, q),
		w = clamp((q + 14.6) / 1.4, 0, 1) * Heist.SWAP, l = 0, b = q, calm = 1 - ease((q + 13) / 1),
	}
end
local SLEEP = Heist.SLEEP
local UP = { lid = { 0, 0 }, brow = { -1, -1 } }
local WAKE: { Kit.Key } = {
	{ -12, SLEEP },
	{ -11.5, Kit.with(SLEEP, { lid = { 1, 1 }, head = V3(0.29, -0.12, -0.2) }) },
	{ -11.25, Kit.with(SLEEP, { lid = { 0.15, 1 }, head = V3(0.24, -0.1, -0.17), brow = { 0.6, -0.4 } }) },
	{ -10.95, Kit.with(SLEEP, { lid = { 0, 0.3 }, head = V3(0.24, -0.1, -0.15), brow = { 0.2, 0 } }) },
	{ -10.55, Kit.with(SLEEP, Kit.with(UP, { p = V3(0, -3.3, 0), r = V3(-0.28, 0, 0), neck = V3(0.12, 0.08, -0.08), head = V3(0.1, 0.3, -0.05), HL = palm(V3(-6, 3.7, -12.2), V3(0.1, 0.8, 0.5), V3(1, 0.2, 0.15)), gL = { 0.95, 1, 1, 0.95, 1 }, jaw = 0.05 })) },
	{ -10.15, Kit.with(SLEEP, Kit.with(UP, { p = V3(0, -3.2, 0), r = V3(-0.27, 0, 0), neck = V3(0.12, 0.1, -0.06), head = V3(0.08, 0.34, -0.08), HL = palm(V3(-6, 3.8, -12.2), V3(0.1, 0.8, 0.5), V3(1, 0.2, 0.15)), gL = { 0.6, 0.6, 0.6, 0.6, 0.7 }, jaw = 0.08 })) },
	{ -9.7, Kit.with(SLEEP, Kit.with(UP, { p = V3(0, -3, 0), r = V3(-0.22, 0, 0), neck = V3(0.12, 0, 0), head = V3(0.12, -0.08, 0), HL = palm(V3(-6.6, 3.4, -11.9), V3(0.3, 0.8, 0.1), V3(0.9, 0, -0.3)), gL = { 0.9, 0.9, 0.95, 0.9, 0.9 }, jaw = 0.12 })) },
	{ -9.25, Kit.with(SLEEP, Kit.with(UP, { p = V3(0, -2.6, 0.2), r = V3(-0.18, 0, 0), neck = V3(0.02, 0, 0), head = V3(0.02, -0.06, 0), brow = { 0.2, 0.2 }, HL = palm(V3(-7.6, 2.4, -10.8), V3(0.9, 0, -0.2), V3(0.2, 0, -1)), gL = { 0.6, 0.6, 0.6, 0.6, 0.6 }, jaw = 0.06 })) },
	{ -8.9, Kit.with(SLEEP, { p = V3(0, -1.6, 0.6), r = V3(-0.1, 0, 0), chest = V3(-0.1, 0, 0), neck = V3(-0.2, 0, 0), head = V3(-0.25, 0, 0), jaw = 0.1, HL = CF(-8, 1.6, -9.5) * A(0, 0.2, 0), HR = CF(8, 1.6, -9.5) * A(0, -0.2, 0), gL = FIST, gR = FIST, lid = { 0, 0 }, brow = { 1, 1 }, FL = CF(-4.4, 1.3, 3.4) * A(0, 0.2, 0), FR = CF(4.4, 1.3, 3.4) * A(0, -0.2, 0) }) },
	{ -8.4, { p = V3(0, -1.5, -0.3), r = V3(-0.04, 0, 0), chest = V3(0.2, 0, 0), neck = V3(0.18, 0, 0), head = V3(0.34, 0, 0), jaw = 1.05, lid = { 0, 0 }, brow = { 1, 1 }, beard = V3(0.6, 0, 0), cape = V3(0.3, 0, 0.2), HL = CF(-7.8, 1.6, -7.6) * A(0, 0.3, 0), HR = CF(7.8, 1.6, -7.6) * A(0, -0.3, 0), gL = FIST, gR = FIST, FL = CF(-4, 1.3, 4), FR = CF(4, 1.3, 4), eL = V3(-1, 0.1, 0.5), eR = V3(1, 0.1, 0.5) } },
	{ -7.3, { p = V3(0, -1.8, -0.6), r = V3(-0.07, 0, 0), chest = V3(0.15, 0.05, 0), neck = V3(0.18, 0, 0), head = V3(0.28, 0.05, 0), jaw = 1, lid = { 0, 0 }, brow = { 1, 1 }, beard = V3(0.5, 0, 0), cape = V3(0.3, 0, 0.2), HL = CF(-7.8, 1.6, -7.6) * A(0, 0.3, 0), HR = CF(7.8, 1.6, -7.6) * A(0, -0.3, 0), gL = FIST, gR = FIST, FL = CF(-4, 1.3, 4), FR = CF(4, 1.3, 4), eL = V3(-1, 0.1, 0.5), eR = V3(1, 0.1, 0.5) } },
	{ -6.6, { p = V3(0, -2.4, 0.6), r = V3(-0.08, -0.2, 0), chest = V3(-0.1, -0.2, 0), neck = V3(0.1, 0.1, 0), head = V3(0.15, 0.1, 0), jaw = 0.4, lid = { 0, 0 }, brow = { 1, 1 }, beard = V3(0.1, 0, 0), cape = V3(0.1, 0, 0), HL = CF(-7.5, 1.6, -8) * A(0, 0.2, 0), HR = CF(7.5, 1.6, -8) * A(0, -0.2, 0), gL = FIST, gR = FIST, FL = CF(-4, 1.3, 4), FR = CF(4, 1.3, 4), eL = V3(-1, 0.1, 0.5), eR = V3(1, 0.1, 0.5) } },
}
-- Застрял плечами во входе: рвётся, упирается в косяки, выламывается наружу. Поверх галопа.
local BREAK: { Kit.Key } = {
	{ -5.75, { p = V3(0, -1.5, 0), r = V3(-0.15, 0.1, 0), chest = V3(0, -0.15, 0), neck = V3(-0.2, 0, 0), head = V3(-0.3, 0, 0), jaw = 0.4, HR = CF(8.5, 9, -4) * A(0.6, 0, 0), HL = CF(-7.5, 4, -7) * A(0.3, 0, 0), gR = FIST, gL = FIST, FL = CF(-4, 1.3, 4.6), FR = CF(4, 1.3, 5) * A(-0.2, 0, 0) } },
	{ -5.35, { p = V3(0, 0.2, -0.6), r = V3(-0.24, 0, 0.03), chest = V3(-0.08, 0, 0), neck = V3(0.16, 0, 0), head = V3(0.22, -0.05, 0), jaw = 0.95, HR = palm(V3(9.2, 9.5, -7), V3(1, -0.1, -0.1), V3(0, 0.8, -0.6)), HL = palm(V3(-6, 11, -13.5), V3(0.1, -0.7, -0.9), V3(-0.1, 0.6, -1)), gR = OPEN, gL = OPEN, FL = CF(-4, 1.3, 5) * A(-0.3, 0, 0), FR = CF(4, 1.3, 3) } },
	{ -5.18, { p = V3(0, -0.5, 0.9), r = V3(-0.1, 0, -0.03), chest = V3(0.1, 0, 0), neck = V3(-0.02, 0, 0), head = V3(-0.12, 0.2, 0.18), jaw = 0.3, HR = palm(V3(9.2, 9.5, -7), V3(1, -0.1, -0.1), V3(0, 0.8, -0.6)), HL = palm(V3(-7, 8, -12.5), V3(0.1, -0.9, -0.4), V3(-0.1, 0.1, -1)), gR = OPEN, gL = { 0.6, 0.7, 0.7, 0.6, 0.7 }, FL = CF(-4, 1.3, 5) * A(-0.3, 0, 0), FR = CF(4, 1.3, 3) } },
	{ -4.92, { p = V3(-0.4, 0.4, -1), r = V3(-0.3, -0.12, 0.05), chest = V3(-0.1, -0.2, 0), neck = V3(0.18, 0.06, 0), head = V3(0.3, -0.08, -0.12), jaw = 1.05, HR = palm(V3(9.2, 9.5, -7), V3(1, -0.1, -0.1), V3(0, 0.8, -0.6)), HL = palm(V3(-4.5, 5, -16), V3(0.1, -1, -0.2), V3(0.1, -0.1, -1)), gR = OPEN, gL = { 0.95, 1, 1, 0.95, 1 }, FL = CF(-4, 1.3, 5) * A(-0.45, 0, 0), FR = CF(4, 1.3, 3) } },
	{ -4.64, { p = V3(0, -1.1, 1.2), r = V3(-0.06, 0, 0), chest = V3(0.14, 0, 0), neck = V3(-0.1, 0, 0), head = V3(-0.2, 0, 0), jaw = 0.15, HR = palm(V3(9.2, 9.5, -7), V3(1, -0.1, 0), V3(0, 0.8, -0.6)), HL = palm(V3(-9.2, 9.5, -7), V3(-1, -0.1, 0), V3(0, 0.8, -0.6)), gR = OPEN, gL = OPEN, FL = CF(-4, 1.3, 5), FR = CF(4, 1.3, 3) } },
	{ -4.38, { p = V3(0, 2, -0.5), r = V3(-0.3, 0, 0), chest = V3(-0.05, 0, 0), neck = V3(0.16, 0, 0), head = V3(0.24, 0, 0), jaw = 1.1, HR = palm(V3(8.4, 11, -11), V3(0.4, -0.5, -1), V3(0, 1, -0.6)), HL = palm(V3(-8.4, 12, -11), V3(-0.4, -0.5, -1), V3(0, 1, -0.6)), gR = OPEN, gL = OPEN, FL = CF(-4, 3, 8) * A(-0.9, 0, 0), FR = CF(4, 2.4, 7.4) * A(-0.8, 0, 0) } },
	{ -4.12, { p = V3(0, -2.9, -0.3), r = V3(-0.26, 0, 0), chest = V3(-0.14, 0, 0), neck = V3(-0.05, 0, 0), head = V3(-0.12, 0.1, 0.1), jaw = 0.45, HR = CF(6.6, 1.5, -8.6), HL = CF(-6.6, 1.5, -9.2), gR = OPEN, gL = OPEN, FL = CF(-4, 1.6, 2.6), FR = CF(4, 1.6, 3.4) } },
}
local KNEES = { kL = V3(-0.35, 0.1, -1), kR = V3(0.35, 0.1, -1) } -- куда колени смотрят сами, если поза молчит
-- Поза и место йети в миг q. over: поправки сцены поверх (ухо, лапа, палец).
function Story.yetiPose(q: number, K: number): (CFrame, Kit.Pose)
	if q < -6.3 then
		return BED, if q < -12 then Heist.yeti(Story.heist(q)) else Kit.pose(WAKE, q)
	end
	local s = Story.yetiAt(q)
	local stand = way(s)
	if q < -5.7 then
		stand = CF(stand.Position) * BED.Rotation:Lerp(stand.Rotation, ease((q + 6.3) / 0.6))
	end
	local pose = gallop(q, stand, K)
	if q < -5.75 then
		pose = Kit.blend(Kit.with(Kit.pose(WAKE, -6.6), KNEES), pose, ease((q + 6.3) / 0.45))
	end
	if q < -3.75 then
		pose = Kit.blend(pose, Kit.with(pose, Kit.pose(BREAK, q)), ease((q + 6) / 0.25) * (1 - ease((q + 4.12) / 0.34)))
	end
	if q > -1.05 then
		local up = if q < LEAP then track(BRACE, q) else rise(q)
		local jump = Kit.pose(JUMP, q, LAG)
		local on, off = ease((q + 1.05) / 0.35), ease((q - LEAP) / 0.22)
		local feet = { FL = pose.FL, FR = pose.FR, kL = (pose.kL :: Vector3):Lerp(KNEES.kL, on), kR = (pose.kR :: Vector3):Lerp(KNEES.kR, on) }
		pose = Kit.blend(pose, Kit.with(pose, Kit.with(jump, { p = (jump.p or V3(0, 0, 0)) + V3(0, up, 0) })), on)
		pose = Kit.with(pose, Kit.blend(feet, Kit.pose(AIR, q), off))
		local blind = ease((q - LAND + 0.16) / 0.16) * (1 - ease((q - 1.3) / 0.2))
		pose.lid = { blind, blind }
		-- Валится туда, где сани были: лапа падает рядом с ними, а не на них.
		local past = ease(q / 0.28) * (1 - ease((q - 1.2) / 0.5))
		if past > 0 then
			local side = Story.side
			if side < 0 then -- сани ушли под морду и левую лапу: он успевает перенести их поверху
				local quick, over = ease(q / 0.16) * (1 - ease((q - 1.2) / 0.5)), sin(pi * clamp(q / 0.36, 0, 1))
				stand *= CF(5 * K * quick, 2.4 * K * over, 0)
				pose.p += V3(2 * quick, 2.7 * over, 0)
				pose.HL = CF(4 * quick, 1.6 * over, 0) * pose.HL
				pose.HR = CF(-quick, -2.4 * over, 0) * pose.HR
			else
				pose.p += V3(-4 * past, 0, 0)
				pose.HL = CF(-1.6 * past, 0, 0) * pose.HL
				pose.HR = CF(-5 * past, 0, 0) * pose.HR
			end
		end
	end
	return stand, pose
end

---------------------------------------------------------------------------
-- Игрок
---------------------------------------------------------------------------
local flat, mix = Kit.flat, Kit.mix
local function pose(p: any): any
	return flat(p)
end
local SIT = pose({ hip = { 1.5, 1.3 }, knee = { 1.35, 1.15 }, arm = { 1.2, 1.1 }, folds = { 0.4, 0.3 }, wide = { 0.3, 0.3 }, lean = 0.25, neck = 0.1 })
local LOOK = pose({ hip = { 1.45, 1.35 }, knee = { 1.3, 1.25 }, arm = { 1.25, 1 }, folds = { 0.4, 0.4 }, wide = { 0.35, 0.25 }, lean = 0.2, neck = 0.12, turn = 1.1, twist = 0.55 })
local HALF = pose({ hip = { 1.25, 0.7 }, knee = { 1.5, 1.25 }, arm = { 1.4, 1.1 }, folds = { 0.4, 0.4 }, wide = { 0.35, 0.3 }, lean = 0.3, neck = 0.3, turn = 0.7, twist = 0.35 })
local BACK = pose({ hip = { 0.95, 0.25 }, knee = { 1.3, 0.55 }, arm = { 1.6, 1.4 }, folds = { 0.35, 0.3 }, wide = { 0.35, 0.45 }, lean = -0.2, neck = 0.35, turn = 0.15 })
local FLY = pose({ hip = { 1.3, 0.1 }, knee = { 1.7, 0.7 }, arm = { 1.9, 2.5 }, folds = { 0.2, 0.2 }, wide = { 0.7, 0.35 }, lean = -0.15, neck = 0, turn = 0.35, twist = 0.1 })
local GRASP = pose({ hip = { 1.2, 0.5 }, knee = { 1.3, 1 }, arm = { 1.7, 1.6 }, folds = { 0.1, 0.1 }, wide = { 0.3, 0.3 }, lean = 0.45, neck = 0.15, turn = 0.3 })
local HUDDLE = pose({ hip = { 1.5, 1.2 }, knee = { 1.5, 1.3 }, arm = { 1.1, 1.1 }, folds = { 0.7, 0.7 }, wide = { 0.3, 0.3 }, lean = 0.28, neck = 0.15 })
local RIDE = {
	{ -3.9, SIT }, { -3.3, LOOK }, { -2.75, SIT }, { -2.2, SIT }, { -1.85, LOOK }, { -1.3, LOOK }, { -0.95, SIT }, { -0.62, HALF }, { -0.24, BACK }, { 0, FLY }, { 0.13, GRASP }, { 0.42, HUDDLE }, { 0.62, LOOK }, { 1.15, LOOK }, { 1.5, SIT },
}
local SEAT = { -- место от сиденья: x, y, z и поворот
	{ -3.9, V3(0, 1.7, -0.6), V3(0, 0, 0) }, { -3.55, V3(0, 1.5, -0.3), V3(-0.12, 0, 0) }, { -3.2, V3(0, 1.9, -0.5), V3(0.05, 0.1, 0) }, { -2.6, V3(0, 1.9, -0.6), V3(0, 0.1, 0) }, { -1.6, V3(0, 1.95, -0.6), V3(0, 0.35, 0) },
	{ -0.95, V3(0, 1.8, -0.6), V3(-0.05, 0.2, 0) }, { -0.6, V3(0.05, 2.3, -0.5), V3(0, 0.6, 0) }, { -0.24, V3(0.1, 3, -0.3), V3(0.1, 0.9, 0.05) }, { 0, V3(2.2, 8.5, 0.6), V3(-0.15, 0.8, 0.35) },
	{ 0.13, V3(2.6, 4.6, -3.6), V3(-0.35, 0.1, 0.1) }, { 0.42, V3(0.2, 2.3, -0.7), V3(0, 0.3, 0.05) }, { 0.62, V3(0, 1.6, -0.3), V3(0, 0.3, 0) }, { 1.15, V3(0, 1.75, -0.2), V3(0, 0.3, 0) }, { 1.5, V3(0, 1.6, 0), V3(0, 0, 0) },
}
local function keyed(list: { { any } }, t: number): any
	local n = {}
	local out = {}
	for i = 1, 16 do
		for j, k in list do
			n[j] = { k[1], k[2][i] }
		end
		out[i] = track(n, t)
	end
	return out
end
local function column(list: { { any } }, i: number): { { any } }
	local out = {}
	for j, k in list do
		out[j] = { k[1], k[i] }
	end
	return out
end
local SEAT_P, SEAT_R = column(SEAT, 2), column(SEAT, 3)
local function rotated(at: Vector3, r: Vector3): CFrame
	return CF(at) * A(0, r.Y, 0) * A(r.X, 0, r.Z)
end

-- Бегство: из пещеры в обнимку с яйцом, ноги уехали на льду, дальше сидя, яйцо между колен, через сугроб в сани.
local ICE, SNOW = LAIR * V3(-2, 0, -9), V3(42, 0, -173) -- где поскользнулся, где сугроб подбросил
local TRIP = -6.32
local TO = -3.9
Story.TO, Story.GO = TO, GO
local STEAL = Heist.line(Heist.STEAL).Position -- где он стоит, когда йети проснулся
local FLEE = { { -7.15, STEAL + LAIR.LookVector * 5 }, { -6.95, STEAL + LAIR.LookVector * 5.6 }, { -6.55, LAIR * V3(-6, 0, -2) }, { TRIP, ICE }, { -5.74, V3(76, 0, -148) }, { -5.22, V3(58, 0, -156.5) }, { -4.75, SNOW } }
local TWIRL = { { TRIP - 0.05, 0 }, { -5.66, 2.6 }, { -5.1, 3.7 }, { -4.75, 2 * pi } } -- разворачивает лицом к йети и дальше
local SKID = pose({ hip = { 1.45, 1.45 }, knee = { 0.35, 0.35 }, arm = { 1.15, 1.15 }, folds = { 0.6, 0.6 }, wide = { 0.35, 0.35 }, lean = -0.24, neck = 0.3 })
local LAP = CF(0, -0.55, -2.15) * A(-0.05, 0, 0)
local BUM = 0.92 -- корень, когда сидит на снегу
local HERO_G = 90

---------------------------------------------------------------------------
-- Сцена: кто в ней есть
---------------------------------------------------------------------------
export type Cast = { yeti: Rig.Rig, hero: any, egg: any, ball: Rig.Rig, dress: any, reel: any, folder: Folder, bits: { any }, prints: { any }, snow: { Rig.Rig }, drop: BasePart, icicle: Model, wide: number, touch: { Vector3 }? }

local HOLD, grips, PAW = Heist.HOLD, Heist.grips, Heist.SLEEP.HL :: CFrame
local FLAKE = A(-0.15, 0.6, 0.35)
local CAUGHT = 0.12 -- поймал яйцо на лету
local CRUSH = -10.05 -- ком рассыпался в лапе
local HATOFF, HATON = -8.42, -6.55
local HATFROM, HATV = Heist.line(Heist.STEAL) * V3(0, 5.1, 0.6), LAIR.LookVector * 30 + V3(0, 20.5, 0)
---------------------------------------------------------------------------
-- Мелочи кражи: снеговик, капля с кома, сосулька
---------------------------------------------------------------------------
-- Снег с потолка сыплется на игрока ком за комом: ноги, грудь, голова, плечи. thaw: секунды с тех пор, как стряхнул.
local SNOWMAN: { { any } } = { { 4.3, V3(0, -2.2, 0), V3(-5, 9, 6) }, { 3, V3(0, -0.75, 0), V3(7, 14, -3) }, { 1.6, V3(0, 2.75, 0.2), V3(-4, 22, -5) }, { 1.2, V3(-2.6, 0.3, 0), V3(-13, 12, 2) }, { 1.2, V3(2.6, 0.3, 0), V3(13, 14, 3) } }
local HIGH, EACH = 14, 0.09
local function snowman(c: Cast, root: CFrame, h: Heist.State?)
	local fell, thaw = h and h.fell or 0, h and h.thaw or 0
	for i, s in SNOWMAN do
		local at = CF(0, -80, 0)
		local t = fell - (i - 1) * EACH
		if thaw > 0 and thaw < 0.7 then
			at = root * CF(s[2] + s[3] * thaw - V3(0, HERO_G / 2 * thaw * thaw, 0)) * A(thaw * 6, i, thaw * 4)
		elseif t > 0 and thaw <= 0 then
			local y = math.max(0, HIGH - HERO_G / 2 * t * t)
			local since = t - math.sqrt(2 * HIGH / HERO_G)
			local shake = if since > 0 then 0.1 * math.exp(-since * 9) * sin(since * 40) else 0
			at = root * CF(s[2] + V3(0, y + shake, 0)) * A(0.12 * y, i * 1.3, 0.08 * y)
		end
		c.snow[i]:place(at)
	end
end
-- Капля стекает по кому и падает йети на нос.
local DRIP = -11.95
local function drip(c: Cast, q: number)
	local at = CF(0, -80, 0)
	local t = q - DRIP
	if t > 0 and t < 0.62 then
		local ball = c.yeti:node("ArmL3") * ((BED * CF(PAW.Position * c.yeti.scale) * PAW.Rotation):Inverse() * Heist.snug(c.yeti.scale)) * V3(0, 1.9, 0)
		local nose = Kit.on(c.yeti, "Head", Story.NOSE).Position
		local edge = ball:Lerp(nose, 0.42) + V3(0, 0.1, 0)
		if t < 0.36 then
			at = CF(ball:Lerp(edge, ease(t / 0.36) ^ 1.3))
		else
			local u = (t - 0.36) / 0.26
			at = CF(edge:Lerp(nose, u) + V3(0, 3 * u * (1 - u), 0))
		end
	end
	c.drop.CFrame = at
end
-- Сосулька срывается с потолка, втыкается в снег рядом с игроком и дрожит. e: секунды от срыва.
local FROM = LAIR * V3(-5.6, 39, 20.6)
local STUCK = 1.15 -- на такой высоте остриё сидит в снегу
function Story.icicle(c: Cast, e: number?)
	local at = CF(FROM) -- висит
	if e and e > 0 then
		local shiver = 0.05 * sin(e * 60) * (1 - ease(e / 0.12)) -- хрустнула
		local fall = math.sqrt(2 * (FROM.Y - STUCK) / HERO_G)
		at = CF(FROM.X, math.max(STUCK, FROM.Y - HERO_G / 2 * e * e), FROM.Z) * A(shiver, 0, shiver)
		if e > fall then
			local t = e - fall
			at *= CF(0, -STUCK, 0) * A(0.07 + 0.16 * math.exp(-t * 6) * sin(t * 44), 0, -0.05 + 0.09 * math.exp(-t * 6) * sin(t * 37)) * CF(0, STUCK, 0)
		end
	end
	c.icicle:PivotTo(at)
end

-- Ставит игрока, яйцо, ком и шарф. Возвращает место тела.
local function person(c: Cast, q: number, K: number, h: Heist.State?): CFrame
	local d = c.hero
	local r = c.wide
	local root, shape, egg
	local holds: any = {}
	c.touch = nil
	local hat: CFrame? = nil
	local wind, flap: any = V3(0, 0, 0), 0
	local ball: CFrame? = nil
	if h then
		local x = Heist.hero(h, d, r, c.yeti)
		root, shape, holds, egg, ball, c.touch = x.root, x.shape, x.holds, x.egg, x.ball, x.touch
	elseif q >= TO then
		local seat = c.reel:seat()
		root = seat * rotated(track(SEAT_P, q), track(SEAT_R, q))
		shape = keyed(RIDE, q)
		-- Приземлился: яйцо подскакивает из рук, ловит его обеими.
		local pop = clamp((q - TO - 0.04) / 0.36, 0, 1)
		egg = root * HOLD + V3(0, 4 * 1.5 * pop * (1 - pop), 0)
		if q > Story.JOLT and q < CAUGHT + 0.38 then
			-- Выскользнуло: летит само, по дуге, от мига толчка. Поймал и притянул к себе.
			local t = q - Story.JOLT
			local from = Story.base(Story.JOLT):Inverse() * Story.slip(c)
			-- Меряется от саней: на рывке они его догоняют.
			local away = V3(17 * t, 29 * t - HERO_G / 2 * t * t, -24 * math.min(t, -Story.JOLT))
			local free = Story.base(q) * CF(from.Position + away) * from.Rotation:Lerp(FLAKE, ease(t / -Story.JOLT)) -- снежинкой к камере
			egg = free:Lerp(egg, ease((q - CAUGHT) / 0.38))
		end
		egg = egg:Lerp(seat * CF(0, 1, -2.1), ease((q - 1.2) / 0.3)) -- тут его держит заезд
		wind, flap = seat.Rotation * V3(0.25, 0.12, 1), clamp((q - GO) / 0.8, 0, 1)
	elseif q >= -7.15 then
		local at: Vector3, face
		if q < -4.75 then
			at = track(FLEE, q)
			local dir = track(FLEE, math.min(q + 0.03, -4.75)) - track(FLEE, q - 0.03)
			-- Разворачивается через плечо, а не щелчком.
			local from = Heist.line(Heist.STEAL).Rotation
			local l = from:VectorToObjectSpace(if dir.Magnitude > 0.01 then dir else LAIR.LookVector)
			face = CF(at) * from * A(0, (math.atan2(-l.X, -l.Z) % (2 * pi)) * ease((q + 7.15) / 0.34), 0)
			local down = ease((q - TRIP) / 0.3) -- ноги уехали вперёд, сел
			local t = q - TRIP
			local hop = if t > 0 then 0.9 * sin(pi * clamp(t / 0.3, 0, 1)) + 0.35 * sin(pi * clamp((t - 0.3) / 0.2, 0, 1)) else 0
			if q < -6.85 then -- стопы отрываются по одной
				local was = Heist.hero({ s = Heist.STEAL, w = Heist.SWAP, l = 0, b = q, calm = 1, slide = 5 }, d, r, c.yeti).holds
				holds.RF = { was.RF[1], was.RF[2], nil, 1 - ease((q + 7.13) / 0.16) }
				holds.LF = { was.LF[1], was.LF[2], nil, 1 - ease((q + 7.05) / 0.18) }
			end
			local run = Double.run((at - track(FLEE, -7.15)).Magnitude / 19)
			run.arm, run.folds, run.wide = { 1.3, 1.3 }, { 0.6, 0.6 }, { 0.3, 0.3 }
			run.knee = { run.knee[1] * 0.7, run.knee[2] * 0.7 }
			local off = ease((q + 7.15) / 0.25)
			shape = mix(mix(Heist.CARRY, flat(run), off), SKID, down)
			local kick = sin(q * 24) * ease((t - 0.3) / 0.2) -- перебирает ногами
			root = face * CF(0, (d.stand - 0.02 + 0.12 * off) * (1 - down) + BUM * down + hop, 0) * A(0, track(TWIRL, q), 0) * A(0.06 * down + 0.3 * sin(pi * clamp(t / 0.36, 0, 1)), 0, 0.05 * sin(q * 9) * down)
			egg = root * HOLD:Lerp(LAP, down)
			if down > 0 then
				for i, name in { "LF", "RF" } do
					local side = if i == 1 then -1 else 1
					holds[name] = { root * V3(side * 1.6, -0.85 + 0.6 * math.max(0, side * kick), -2.9), nil, root.Rotation * V3(side * 0.9, 0.5, -0.6), down }
				end
			end
			wind, flap = -face.LookVector, off
		else
			-- С сугроба по дуге в сани.
			local t, all = q + 4.75, TO + 4.75
			local land = c.reel:seat() * rotated(track(SEAT_P, TO), track(SEAT_R, TO))
			local from = V3(SNOW.X, BUM, SNOW.Z)
			local v = (land.Position - from) / all + V3(0, HERO_G / 2 * all, 0)
			local p = from + v * t - V3(0, HERO_G / 2 * t * t, 0)
			local u = t / all
			local dir = SNOW - track(FLEE, -4.8)
			local flight = CFrame.lookAlong(Vector3.zero, dir.Unit):Lerp(CFrame.lookAt(V3(from.X, 0, from.Z), V3(land.X, 0, land.Z)).Rotation, ease(u / 0.4))
			root = CF(p) * (flight * A(0.06 + 0.6 * sin(pi * u), 0, 0.25 * sin(pi * u))):Lerp(land.Rotation, ease((u - 0.3) / 0.7))
			shape = mix(SKID, SIT, ease((u - 0.4) / 0.6))
			egg = root * LAP:Lerp(HOLD, ease((u - 0.2) / 0.6))
			for i, name in { "LF", "RF" } do -- ноги болтаются врозь
				local side = if i == 1 then -1 else 1
				holds[name] = { root * V3(side * 1.6, -0.7 + 0.5 * sin(t * 16 + i * 2), -2.6), nil, root.Rotation * V3(side * 0.9, 0.5, -0.6), 1 - ease((u - 0.55) / 0.4) }
			end
			wind, flap = -v.Unit, 1
		end
	else
		-- Стоит с яйцом, машет, рёвом его сносит назад по льду.
		local push = 5 * ease((q + 8.5) / 1.1)
		local x = Heist.hero({ s = Heist.STEAL, w = Heist.SWAP, l = 0, b = q, calm = 1 - ease((q + 9) / 0.4), slide = push }, d, r, c.yeti)
		root, holds, egg, c.touch = x.root, x.holds, x.egg, x.touch
		local wave = ease((q + 9.8) / 0.3) * (1 - ease((q + 9) / 0.27))
		local blown = ease((q + 8.5) / 0.25) * (1 - ease((q + 7.4) / 0.25))
		shape = mix(x.shape, flat({ hip = { 0.65, -0.45 }, knee = { 0.4, 0.35 }, arm = { 1.1, 1.1 }, folds = { 0.8, 0.8 }, wide = { 0.35, 0.35 }, lean = 0.18, neck = 0.3 }), blown)
		root *= A(-0.2 * blown, 0, 0)
		egg = root * HOLD
		holds.LH, holds.RH = { (grips(egg, r)) }, { select(2, grips(egg, r)) }
		if wave > 0 then
			holds.RH = { (holds.RH[1] :: Vector3):Lerp(root * V3(1.75 + 0.45 * sin(q * 15), 2.2, -0.6), wave) }
			c.touch = nil
		end
		wind, flap = LAIR.LookVector, blown
		ball = if q < CRUSH then c.yeti:node("ArmL3") * ((BED * CF(PAW.Position * K) * PAW.Rotation):Inverse() * Heist.snug(K)) else nil
	end
	if h or q < -7.15 then
		-- руки и ноги уже расставлены
	elseif q < Story.JOLT + 0.02 then
		local a, b = grips(egg, r)
		holds.LH, holds.RH = a, b
		c.touch = { a, b }
	elseif q >= Story.JOLT then
		local u = ease((q - Story.JOLT) / 0.24)
		local a, b = grips(egg, r)
		local back, other = ease((q - CAUGHT + 0.22) / 0.22), ease((q - 0.02) / 0.36)
		-- Тянется за яйцом левой, правой держит шарф у горла. Потом хватает обеими.
		-- Дальше руки не тянутся: далёкая цель утащила бы всё тело.
		local function near(at: Vector3, x: number): Vector3
			local from = root * V3(x, 0.8, 0)
			return from + (at - from).Unit * math.min((at - from).Magnitude, 2.1)
		end
		holds.LH = near(a:Lerp(root * V3(-1.5, 0.9, -2.1), 0.35 * u * (1 - back)), -1.1)
		holds.RH = near(b:Lerp(root * V3(0.9, 1.5, -1.25), u * (1 - other)) + root:VectorToWorldSpace(V3(0.5, 0, -1.2)) * (sin(pi * other) * u * (if d.knees then 0.35 else 1)), 1.1)
		if other >= 1 then
			c.touch = { a, b }
		end
	end
	root = Kit.hero(d, shape, root, holds)
	c.egg:place(egg)
	c.ball:place(ball or CF(0, -80, 0))
	-- Шапку сдувает рёвом к выходу, на бегу он ныряет прямо в неё.
	if q > HATOFF and q < HATON + 0.25 and not h then
		local t = math.min(q - HATOFF, 0.62)
		local flown = CF(HATFROM + HATV * t - V3(0, HERO_G / 2 * t * t, 0)) * LAIR.Rotation * A(-5.6 * t, 1.2 * t, 0.6 * t)
		local head = ((d.model:FindFirstChild("Head") or d.root) :: BasePart)
		local on = ease((q - HATON) / 0.25)
		hat = flown:Lerp(head.CFrame * CF(0, head.Size.Y * 0.3, 0.04) * A(0.12, 0, 0.06), on)
		if q < HATOFF + 0.1 then
			hat = (head.CFrame * CF(0, head.Size.Y * 0.3, 0.04)):Lerp(flown, (q - HATOFF) / 0.1)
		end
	end
	-- Шарф стелется по ветру, в миг хватки его цепляет коготь.
	local neck = root * V3(0, 1.4, 0)
	local long = 1.6 + 2.8 * flap
	local tip: any = neck + (V3(0, -1.6, 0) + root.Rotation * V3(0.3, 0, 0.7)):Lerp(wind * long, flap) + V3(0, 0.5 * sin(q * 11) * flap, 0) + root.RightVector * (0.45 * sin(q * 8.3 + 1) * flap)
	local hook = ease((q + 0.2) / 0.17) * (1 - ease((q - 0.03) / 0.08))
	if hook > 0 then
		tip = tip:Lerp((Kit.on(c.yeti, "FingersBR2", V3(0, 0.5, 3.3))).Position, hook)
	end
	Kit.wear(c.dress, d, tip, V3(0, 0.7 * flap * (1 - hook) - 0.25 * (1 - flap), 0), hat, 0.35 * flap * (1 - 0.6 * hook), Vector3.yAxis:Lerp(Story.base(q).Rotation * V3(-0.6, 0.1, -0.8), ease(hook * 1.2)))
	return root
end
-- Где было яйцо в руках в миг толчка: оттуда оно летит. Считается один раз.
local slipped: CFrame? = nil
function Story.slip(c: Cast): CFrame
	local at = slipped
	if not at then
		c.reel:reach(Story.JOLT)
		local q = Story.JOLT
		local x = (q - c.reel.from) * 30
		local i = floor(x) + 1
		local frame = c.reel.rows[i].frame:Lerp(c.reel.rows[i + 1].frame, x - i + 1) * CFrame.new(c.reel.party.seat)
		at = frame * rotated(track(SEAT_P, q), track(SEAT_R, q)) * HOLD
		slipped = at
	end
	return at :: CFrame
end

---------------------------------------------------------------------------
-- Снег и обломки: у каждого куска свой бросок, место считается по времени. На отмотке они сами собираются обратно
---------------------------------------------------------------------------
type Bit = { part: BasePart, born: number, at: Vector3, v: Vector3, spin: Vector3, turn: CFrame, rest: number, lies: number, state: number }
local HIDE = CF(0, -90, 0)
local function throw(c: Cast, id: string, size: number, born: number, at: Vector3, v: Vector3, dice: Random, rest: number?)
	local model = Rig.static(id, size, HIDE, nil, c.folder)
	local floorY = rest or size * 0.15
	local h = at.Y - floorY
	local lies = born + (v.Y + math.sqrt(math.max(0, v.Y * v.Y + 2 * HERO_G * h))) / HERO_G
	for _, part in model:GetDescendants() do
		if part:IsA("BasePart") then
			part.CastShadow = size > 2.4
			table.insert(c.bits, { part = part, born = born, at = at, v = v, spin = dice:NextUnitVector() * (2 + dice:NextNumber() * 7) / math.max(1, size * 0.4), turn = A(dice:NextNumber() * 6, dice:NextNumber() * 6, 0), rest = floorY, lies = lies, state = -1 })
		end
	end
end
local function scatter(c: Cast, q: number)
	for _, b in c.bits :: { Bit } do
		local state = if q < b.born then 0 elseif q > b.lies then 2 else 1
		if state == 1 or state ~= b.state then
			b.state = state
			local at = HIDE
			if state > 0 then
				local t = math.min(q, b.lies) - b.born
				local spin = b.spin * t
				at = CF(b.at + b.v * t - V3(0, HERO_G / 2 * t * t, 0)) * CFrame.fromAxisAngle(b.spin.Unit, spin.Magnitude) * b.turn
			end
			table.insert(Rig.moveParts, b.part)
			table.insert(Rig.moveFrames, at)
		end
	end
	for _, p in c.prints do
		local on = q >= p.q
		if p.on ~= on then
			p.on = on
			p.part.Transparency = if on then 0 else 1
		end
	end
end

function Story.cast(party: any, reel: any, hero: any): Cast
	local folder = Instance.new("Folder")
	folder.Name, folder.Parent = "Intro", Rig.root
	local yeti = Rig.new("yeti_king", Story.HEIGHT, nil, "normal", "yeti_king")
	local K = yeti.scale
	local egg = Rig.new("egg_snow", Story.EGG)
	local c: Cast = { yeti = yeti, hero = hero, egg = egg, ball = Rig.new("snowball", Heist.BALL), dress = Kit.dress(Rig.root), reel = reel, folder = folder, bits = {}, prints = {}, snow = {}, drop = Make.part(V3(0.62, 0.62, 0.62), CF(0, -80, 0), Color3.fromHex("9FE4FF"), folder, nil, Enum.PartType.Ball), icicle = Rig.static("den_spike", 4.4, CF(FROM), nil, folder), wide = egg.size.X * 0.42 }
	slipped = nil
	for i, s in SNOWMAN do
		c.snow[i] = Rig.new(if i < 3 then "snowball" else "clod_b", s[1])
	end
	local dice = Random.new(11)
	local function n(a: number, b: number): number
		return dice:NextNumber(a, b)
	end
	-- Лапы йети: где и когда встают, снег из-под каждой и след.
	for _, l in LIMBS do
		local was = floor(phase(Story.yetiAt(-5.4)) - l.off)
		for i = 0, 160 do
			local q = -5.4 + i * 0.03
			local k = floor(phase(Story.yetiAt(q)) - l.off)
			if k > was then
				was = k
				local at = limb(l, Story.yetiAt(q), K)
				local dir = way(Story.yetiAt(q)).LookVector
				table.insert(Story.steps, { q = q, at = at })
				local print_ = Make.part(V3(0.12, 5.4, 6.4), CF(at.Position * V3(1, 0, 1) + V3(0, 0.06, 0)) * way(Story.yetiAt(q)).Rotation * A(0, 0, pi / 2), Color3.fromHex("BCD3EC"), folder, nil, Enum.PartType.Cylinder)
				print_.CastShadow, print_.Transparency = false, 1
				table.insert(c.prints, { q = q + 0.03, part = print_ })
				for _ = 1, 5 do
					throw(c, if dice:NextNumber() < 0.5 then "clod_a" else "clod_b", 0.5 + n(0, 1) ^ 2 * 1.7, q + 0.02, at.Position * V3(1, 0, 1) + V3(n(-2, 2), 0.2, n(-2, 2)), dir * n(6, 34) + V3(n(-15, 15), n(14, 34), n(-8, 8)), dice)
				end
			end
		end
	end
	-- Полозья: мелкая крошка всю дорогу.
	for i = 0, 44 do
		local q = -3.3 + i * 0.072
		local base = Story.base(q)
		throw(c, "clod_b", n(0.25, 0.7), q, base * V3((if i % 2 == 0 then -1 else 1) * n(2.4, 3.4), 0.1, n(3, 6)), base.Rotation * V3((if i % 2 == 0 then -1 else 1) * n(2, 9), n(7, 17), -Story.speed(q) * n(0.35, 0.7)), dice)
	end
	-- Снег из-под волка летит прямо в объектив.
	for _ = 1, 14 do
		local q = -1.8 + n(0, 0.35)
		local at = Story.base(q)
		throw(c, "clod_b", n(0.3, 1), q, at * V3(n(-8, -3), 0.3, n(-26, -16)), at.Rotation * V3(n(-24, -6), n(9, 22), -CRUISE * n(0.8, 1.1)), dice)
	end
	-- Сугроб, на который налетел полоз: стоит на дороге, потом весь в воздухе.
	local base = Story.base(Story.JOLT)
	for i = 1, 60 do
		local x = n(-1, 1)
		throw(c, if i % 2 == 0 then "clod_a" else "clod_b", 0.3 + n(0, 1) ^ 2.4 * 1.4, Story.JOLT - n(0, 0.03), base * V3(x * 4.6, n(0.2, 1.8), -7 + n(-3, 2)), base.Rotation * V3(x * (if x < 0 then n(3, 11) else n(8, 26)), n(9, 34), -CRUISE * n(0.72, 1.16)), dice)
	end
	-- Мордой в снег: борозда встаёт фонтаном.
	for i = 1, 54 do
		local q = 0.36 + 0.6 * (i / 54) ^ 1.5
		local at = way(Story.yetiAt(q) + 22) * V3(n(-7, 7), 0.3, n(-3, 3))
		local slow = math.exp(-(q - 0.36) / 0.4)
		throw(c, if i % 2 == 0 then "clod_a" else "clod_b", 0.5 + n(0, 1) ^ 2 * 3 * slow, q, at, V3(n(-24, 24) * slow, n(16, 44) * slow + 6, -n(20, 74) * slow), dice)
	end
	-- Вход: от удара сыплется снег с козырька, потом йети выламывается вместе с косяками.
	for i = 1, 24 do
		local on = if i < 14 then -5.36 else -4.93
		throw(c, if i % 3 == 0 then "den_rock" else "clod_a", 0.5 + n(0, 1) ^ 2 * 2, on + n(0, 0.12), LAIR * V3(n(-15, 15), n(22, 31), n(-7, -4)), LAIR.LookVector * n(0, 9) + V3(n(-4, 4), n(-2, 4), n(-4, 4)), dice, 0.4)
	end
	for i = 1, 26 do
		local side = if i % 2 == 0 then -1 else 1
		throw(c, "den_rock", 1.4 + n(0, 1) ^ 2 * 4.6, -4.5 + n(0, 0.1), LAIR * V3(side * n(9, 17), n(3, 28), n(-9, -4)), LAIR:VectorToWorldSpace(V3(side * n(4, 26), n(4, 34), -n(14, 52))), dice, 0.6)
	end
	for _ = 1, 26 do
		throw(c, "clod_a", 0.6 + n(0, 1) ^ 2 * 3, -4.5 + n(0, 0.14), LAIR * V3(n(-15, 15), n(2, 30), n(-8, -4)), LAIR:VectorToWorldSpace(V3(n(-26, 26), n(4, 32), -n(16, 64))), dice)
	end
	-- Едет на пятой точке: снег летит из-под него веером.
	for i = 1, 30 do
		local on = TRIP + 0.27 + (i / 30) ^ 1.1 * 1.25
		local at, side = track(FLEE, on), if i % 2 == 0 then -1 else 1
		local dir = (track(FLEE, on + 0.03) - at).Unit
		throw(c, "clod_a", 0.3 + n(0, 1) ^ 2 * 0.75, on, at + V3(0, 0.2, 0) + dir:Cross(V3(0, 1, 0)) * side, dir * n(16, 34) + dir:Cross(V3(0, 1, 0)) * side * n(5, 13) + V3(0, n(7, 15), 0), dice)
	end
	-- Растаявший ком течёт между пальцев.
	for _ = 1, 16 do
		throw(c, "clod_b", n(0.3, 1.1), CRUSH + n(0, 0.35), BED * (V3(-6 + n(-1, 1), 3.4, -12.6 + n(-0.6, 0.6)) * K), V3(n(-4, 4), n(-2, 5), n(-4, 4)), dice)
	end
	-- Сугроб, с которого игрок летит в сани.
	for i = 1, 14 do
		throw(c, "clod_b", n(0.4, 1.3), -4.76, V3(SNOW.X + n(-2, 2), 1, SNOW.Z + n(-2, 2)), V3(n(-34, -8), n(8, 24), n(-16, 6)), dice)
	end
	Rig.static("clod_a", 7, CF(SNOW * V3(1, 0, 1) + V3(-2, -4.6, -0.6)) * A(0, 0.6, 0), nil, folder)
	return c
end
Story.drive = function(q: number): (number, number, number, any, number, number)
	return Story.d(q), 0, Story.speed(q), if q < GO then "idle" else "panic", Story.x(q), (Story.x(q + 0.02) - Story.x(q - 0.02)) / 0.04
end

-- Вся сцена в миг q. h: кража, которую ведёт игрок.
function Story.show(c: Cast, q: number, h: Heist.State?): CFrame
	c.reel:show(q)
	local K = c.yeti.scale
	local steal = h or if q < -12 then Story.heist(q) else nil
	local stand, p = Story.yetiPose(q, K)
	Kit.yeti(c.yeti, stand, if h then Heist.yeti(h) else p)
	local root = person(c, q, K, steal)
	scatter(c, q)
	snowman(c, root, h)
	drip(c, q)
	if not h then
		Story.icicle(c, if q < -13.75 then nil else q + 13.75)
	end
	return root
end
-- Один раз показать всё, чего ещё не было видно: дорогие первые кадры уходят под загрузку.
function Story.warm(c: Cast)
	for _, q in { -2.6, -5.4, -9, -16 } do
		Story.yetiPose(q, c.yeti.scale)
	end
	scatter(c, -2.6)
end
function Story.clear(c: Cast)
	c.yeti:destroy()
	if c.egg then
		c.egg:destroy()
	end
	c.ball:destroy()
	for _, s in c.snow do
		s:destroy()
	end
	if c.dress then
		c.dress.hat:destroy()
	end
	c.folder:Destroy()
	table.clear(Story.steps)
end
Story.camera = Env.camera

return Story
