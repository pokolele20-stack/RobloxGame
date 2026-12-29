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
local Flee = require(script.Parent.IntroFlee)

local Story = {}
local V3, CF, A = Vector3.new, CFrame.new, CFrame.Angles
local sin, cos, pi, clamp, floor = math.sin, math.cos, math.pi, math.clamp, math.floor
local LANE = require(game:GetService("ReplicatedStorage"):WaitForChild("Shared"):WaitForChild("Balance")).LANE
local ease, track, palm = Kit.ease, Kit.track, Kit.palm

Story.EGG = 3.6
Story.NOSE = V3(0, 0.6, -5.4) -- в мерках йети от шеи
Story.HEIGHT = 30 -- рост йети во всём начале один
Story.FROM = -17.6 -- игрок у входа, йети спит с яйцом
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
-- Игрок падает на край саней: этот удар и сталкивает их с полосы. До того они дважды получают своё: он прилетел животом с разбега.
Story.HIT, Story.SLAM = 0.4, 0.98 -- удар о край; второй полоз шлёпнулся обратно
local HIT = Story.HIT
local PARK, SHOVE = 9, 4.5 -- стоят у правого края, прыжок сдвигает их к середине
function Story.slew(q: number): number
	local u = clamp((q - HIT) / 0.5, 0, 1)
	return LANE * (0.65 * u * (2 - u) + 0.35 * ease(u))
end
function Story.x(q: number): number
	if q > -1.5 then
		return Story.side * Story.slew(q)
	end
	return SHOVE * math.exp(-math.max(0, q - Flee.TO) / 0.16) + (PARK - SHOVE) * (1 - ease((q - GO) / 1.7))
end
-- Крен, клевок и занос поверх езды: { секунд от удара, сколько }. Больше нуля крен на тот полоз, куда упал.
local KNOCK = { { 0, 0 }, { 0.07, 0.2 }, { 0.2, -0.13 }, { 0.34, 0.07 }, { 0.5, -0.03 }, { 0.7, 0 } }
local NOD = { { 0, 0 }, { 0.09, -0.17 }, { 0.24, 0.1 }, { 0.4, -0.05 }, { 0.6, 0 } }
local SKID = { { 0, 0 }, { 0.16, 0.24 }, { 0.42, -0.13 }, { 0.68, 0.06 }, { 0.95, 0 } }
local HEEL = { { 0, 0 }, { 0.09, 0.4 }, { 0.24, 0.52 }, { 0.4, 0.42 }, { 0.58, -0.17 }, { 0.72, 0.08 }, { 0.86, -0.035 }, { 1, 0 } }
local TAIL = { { 0, 0 }, { 0.2, 0.3 }, { 0.5, 0.12 }, { 0.72, -0.12 }, { 0.95, 0.04 }, { 1.15, 0 } }
function Story.sway(q: number): (number, number, number) -- поворот, клевок, крен
	if q < -1.5 then
		local t = q - Flee.TO
		return track(SKID, t), track(NOD, t), track(KNOCK, t)
	end
	local t, s = q - HIT, Story.side
	return -s * track(TAIL, t), track(NOD, t) * 0.7, -s * track(HEEL, t)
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
local RUN = { { -7.65, LIE }, { -7.25, LIE + 14 }, { -6.7, OUT - 3 }, { -5.85, OUT - 3 }, { -5.53, OUT + 17 }, { -5.1, OUT + 45 }, { -4.72, -60 }, { -4.45, -47.5 }, { -4.2, -43 }, { -3.5, -42 }, { -2.9, -39 }, { -2.55, -31 }, { -2.2, -14.5 }, { -1.9, 7.8 }, { -1.5, 41.6 }, { -1, 82.1 } }
local LAND = 0.56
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
	return if q < LAND then 2.1 - (if q < -0.2 then 15.8 else 9.87) * (q + 0.2) ^ 2 else -3.6 - 0.9 * ease((q - LAND) / 0.12) + 1.1 * ease((q - 0.75) / 0.5)
end
local JUMP: { Kit.Key } = {
	{ -1.05, { r = V3(-0.1, 0, 0), chest = V3(0.05, 0, 0), neck = V3(0.2, 0, 0), head = V3(0.2, 0, 0), jaw = 0.6, HR = CF(8, 3.5, -6) * A(-0.5, 0, 0), HL = CF(-7, 3, -7) * A(-0.4, 0, 0), gR = FIST, gL = FIST, eR = V3(1, 0.3, 0.6), eL = V3(-1, 0.2, 0.6), beard = V3(0.4, 0, 0), cape = V3(0.2, 0, 0.1) } },
	{ -0.7, { r = V3(0.02, -0.12, -0.04), chest = V3(0.16, -0.28, 0), neck = V3(0.1, 0.12, 0), head = V3(0.12, 0.12, -0.05), jaw = 0.35, HR = palm(V3(11, 12, -1.5), V3(0.3, -0.2, -1), V3(0.35, 1, 0.2)), HL = CF(-6.5, 2.2, -8.5) * A(-0.2, 0, 0), gR = { 0.3, 0.35, 0.35, 0.3, 0.4 }, gL = FIST, eR = V3(1, 0.3, 0.9), eL = V3(-1, 0.2, 0.6), beard = V3(0.1, 0, 0), cape = V3(0.1, 0, 0.1) } },
	{ -0.42, { p = V3(0, 0, 0), r = V3(-0.04, -0.1, -0.05), chest = V3(0.1, -0.2, 0), neck = V3(0.2, 0.1, 0), head = V3(0.2, 0.1, 0), jaw = 0.75, HR = palm(V3(9.5, 18.5, -5), V3(0, -0.35, -1), V3(0.1, 1, -0.2)), HL = palm(V3(-10, 9, -9), V3(0.3, -0.7, -0.7), V3(-0.3, 0.6, -1)), gR = OPEN, gL = { 0.6, 0.7, 0.7, 0.6, 0.7 }, eR = V3(1, 0.4, 0.7), eL = V3(-1, 0, 0.6), beard = V3(-0.1, 0, 0), cape = V3(0.35, 0, 0.2) } },
	{ -0.18, { p = V3(-0.6, -0.4, 1.4), r = V3(-0.14, 0.02, 0.03), chest = V3(0, 0, 0), neck = V3(0.27, 0.06, 0), head = V3(0.28, 0.1, 0.02), jaw = 1.02, HR = palm(V3(7.6, 14.6, -7), V3(-0.75, -0.6, -0.2), V3(-0.3, 0.55, -1)), HL = palm(V3(-11, 13, -8.5), V3(0.45, -0.7, -0.8), V3(-0.2, 0.6, -1)), gR = { 0.95, 1, 1, 0.95, 0.9 }, gL = OPEN, eR = V3(1, 0.6, 0.4), eL = V3(-1, -0.2, 0.6), beard = V3(0.2, 0, 0.1), cape = V3(0.55, 0, 0.3) } },
	-- Стоп-кадр: ладонь с одного бока, пасть с другого, игрок в просвете.
	{ 0, { p = V3(-1.2, -0.7, 2.6), r = V3(-0.28, 0.12, 0.1), chest = V3(-0.12, 0.25, 0), neck = V3(0.27, 0.1, 0), head = V3(0.24, 0.16, 0.05), jaw = 1, HR = palm(V3(5.8, 12.9, -8.6), V3(-0.95, -0.35, -0.1), V3(-0.3, 0.05, -1)), HL = palm(V3(-10.5, 13.5, -9), V3(0.45, -0.7, -0.8), V3(-0.2, 0.5, -1)), gR = { 0.5, 0.55, 0.55, 0.5, 0.5 }, gL = { 0.95, 1, 1, 0.9, 1 }, eR = V3(1, 0.6, 0.3), eL = V3(-1, -0.2, 0.6), beard = V3(0.35, 0, 0.1), cape = V3(0.5, 0, 0.3) } },
	-- Коготь держит шарф, пока тот не размотался, потом кулак смыкается на пустоте.
	{ 0.16, { p = V3(-1, -0.4, 2), r = V3(-0.3, 0.12, 0.1), chest = V3(-0.1, 0.22, 0), neck = V3(0.18, 0.06, 0), head = V3(0.1, 0.12, 0.05), jaw = 0.9, HR = palm(V3(5.2, 13.6, -8.4), V3(-0.95, -0.35, -0.1), V3(-0.3, 0.05, -1)), HL = palm(V3(-10, 12, -10), V3(0.4, -0.8, -0.7), V3(-0.1, 0.4, -1)), gR = { 0.45, 0.5, 0.5, 0.45, 0.4 }, gL = OPEN, eR = V3(1, 0.6, 0.3), eL = V3(-1, 0, 0.6), beard = V3(0.3, 0, 0.1), cape = V3(0.5, 0, 0.3) } },
	{ 0.34, { p = V3(-0.6, 0, 1.4), r = V3(-0.36, 0.08, 0.08), chest = V3(-0.14, 0.15, 0), neck = V3(0.14, 0, 0), head = V3(0.06, 0.06, 0.05), jaw = 0.75, HR = palm(V3(2.8, 10, -9), V3(-0.7, -0.7, -0.1), V3(-0.4, 0.05, -1)), HL = palm(V3(-8, 7, -11.5), V3(0.3, -0.9, -0.4), V3(0, 0.1, -1)), gR = { 0.05, 0.05, 0.05, 0.05, 0.1 }, gL = OPEN, eR = V3(1, 0.5, 0.4), eL = V3(-1, 0.1, 0.6), beard = V3(0.2, 0, 0.1), cape = V3(0.4, 0, 0.3) } },
	{ 0.56, { p = V3(0, 0, 0), r = V3(-0.52, 0.04, 0.04), chest = V3(-0.1, 0.05, 0), neck = V3(-0.05, 0, 0), head = V3(-0.25, 0, 0.1), jaw = 0.1, HR = CF(5.4, 1.4, -13) * A(-0.2, -0.3, 0), HL = CF(-8, 1.4, -11.5) * A(-0.2, 0.3, 0), gR = OPEN, gL = OPEN, eR = V3(1, 0.4, 0.4), eL = V3(-1, 0.4, 0.4), beard = V3(-0.3, 0, 0), cape = V3(-0.2, 0, 0.2) } },
	{ 0.76, { r = V3(-0.66, 0, 0.06), chest = V3(-0.05, 0, 0), neck = V3(-0.1, 0, 0), head = V3(-0.42, 0, 0.12), jaw = 0, HR = CF(6.4, 1.4, -11) * A(0, -0.4, 0), HL = CF(-8.4, 1.4, -9.6) * A(0, 0.4, 0), gR = OPEN, gL = OPEN, eR = V3(1, 0.4, 0.4), eL = V3(-1, 0.4, 0.4), beard = V3(0.2, 0, 0), cape = V3(-0.4, 0, 0.1) } },
	{ 1.2, { r = V3(-0.42, 0, 0), chest = V3(-0.1, 0, 0), neck = V3(0, 0, 0), head = V3(-0.3, 0.1, 0.05), jaw = 0, HR = CF(7.4, 1.4, -9.4) * A(0, -0.3, 0), HL = CF(-8, 1.4, -8.8) * A(0, 0.3, 0), gR = FIST, gL = FIST, eR = V3(1, 0.3, 0.5), eL = V3(-1, 0.3, 0.5), beard = V3(0, 0, 0), cape = V3(0.1, 0, 0) } },
	{ 1.75, { r = V3(-0.1, 0, 0), chest = V3(0, 0, 0), neck = V3(0.25, 0, 0), head = V3(0.25, 0, 0), jaw = 0.8, HR = CF(7.4, 1.4, -8.8) * A(0, -0.2, 0), HL = CF(-7.6, 1.4, -8.4) * A(0, 0.2, 0), gR = FIST, gL = FIST, eR = V3(1, 0.2, 0.5), eL = V3(-1, 0.2, 0.5), beard = V3(0.4, 0, 0), cape = V3(0.3, 0, 0.1) } },
}
local AIR: { Kit.Key } = { -- ноги в полёте: брошены назад, колени вниз
	{ -0.55, { kL = V3(-0.35, -0.6, -0.8), kR = V3(0.35, -0.6, -0.8), FL = CF(-4.2, 2.4, 9.5) * A(-1, 0, 0), FR = CF(4.2, 2, 9.5) * A(-1, 0, 0) } },
	{ -0.25, { kL = V3(-0.35, -0.8, -0.5), kR = V3(0.35, -0.8, -0.5), FL = CF(-4.6, 4.2, 9) * A(-1.35, 0, 0), FR = CF(4.4, 3, 8) * A(-1.15, 0, 0) } },
	{ 0, { kL = V3(-0.35, -0.8, -0.5), kR = V3(0.35, -0.8, -0.5), FL = CF(-4.4, 3.4, 7.5) * A(-1.1, 0, 0), FR = CF(4.4, 2, 5) * A(-0.7, 0, 0) } },
	{ 0.56, { kL = V3(-0.35, -1, -0.1), kR = V3(0.35, -1, -0.1), FL = CF(-4.4, 5, 9.5) * A(-1.5, 0, 0), FR = CF(4.4, 4, 9) * A(-1.3, 0, 0) } },
	{ 0.76, { kL = V3(-0.35, -1, -0.1), kR = V3(0.35, -1, -0.1), FL = CF(-4.6, 6.2, 8) * A(-1.9, 0, 0), FR = CF(4.6, 5.6, 8.2) * A(-1.8, 0, 0) } },
	{ 1.15, { kL = V3(-0.35, -0.4, -0.9), kR = V3(0.35, -0.4, -0.9), FL = CF(-4.6, 1.4, 6) * A(-0.4, 0, 0), FR = CF(4.6, 1.4, 6.4) * A(-0.4, 0, 0) } },
	{ 1.4, { kL = V3(-0.35, 0.1, -1), kR = V3(0.35, 0.1, -1), FL = CF(-4.6, 1.3, 5) , FR = CF(4.6, 1.3, 5.4) } },
}
local BRACE = { { -1.05, -2.2 }, { -0.78, -3.4 }, { -0.66, -2.2 }, { -0.55, 0.16 } } -- присел и распрямился
local LAG = { chest = 0.02, neck = 0.035, head = 0.05, gR = -0.015, gL = 0.03, beard = 0.05, cape = 0.06 }

-- Кража на отмотке: какой она была в миг q.
function Story.heist(q: number): Heist.State
	return {
		s = if q < -15.2 then track({ { -17.6, 0 }, { -17.3, 0 }, { -16.2, Heist.NEAR } }, q) else track({ { -14.8, Heist.POPPED }, { -13.8, Heist.STEAL }, { -13.6, Heist.STEAL } }, q),
		w = clamp((q + 16.2) / 1.4, 0, 1) * Heist.SWAP, l = 0, b = q, calm = 1 - ease((q + 14.6) / 1),
	}
end
local SLEEP = Heist.SLEEP
local UP = { lid = { 0, 0 }, brow = { -1, -1 } }
local WAKE: { Kit.Key } = {
	{ -13.6, SLEEP },
	{ -13.1, Kit.with(SLEEP, { lid = { 1, 1 }, head = V3(0.29, -0.12, -0.2) }) },
	{ -12.85, Kit.with(SLEEP, { lid = { 0.15, 1 }, head = V3(0.24, -0.1, -0.17), brow = { 0.6, -0.4 } }) },
	{ -12.55, Kit.with(SLEEP, { lid = { 0, 0.3 }, head = V3(0.24, -0.1, -0.15), brow = { 0.2, 0 } }) },
	{ -12.15, Kit.with(SLEEP, Kit.with(UP, { p = V3(0, -3.3, 0), r = V3(-0.28, 0, 0), neck = V3(0.12, 0.08, -0.08), head = V3(0.1, 0.3, -0.05), HL = palm(V3(-6, 3.7, -12.2), V3(0.1, 0.8, 0.5), V3(1, 0.2, 0.15)), gL = { 0.95, 1, 1, 0.95, 1 }, jaw = 0.05 })) },
	{ -11.75, Kit.with(SLEEP, Kit.with(UP, { p = V3(0, -3.2, 0), r = V3(-0.27, 0, 0), neck = V3(0.12, 0.1, -0.06), head = V3(0.08, 0.34, -0.08), HL = palm(V3(-6, 3.8, -12.2), V3(0.1, 0.8, 0.5), V3(1, 0.2, 0.15)), gL = { 0.6, 0.6, 0.6, 0.6, 0.7 }, jaw = 0.08 })) },
	{ -11.3, Kit.with(SLEEP, Kit.with(UP, { p = V3(0, -3, 0), r = V3(-0.22, 0, 0), neck = V3(0.12, 0, 0), head = V3(0.12, -0.08, 0), HL = palm(V3(-6.6, 3.4, -11.9), V3(0.3, 0.8, 0.1), V3(0.9, 0, -0.3)), gL = { 0.9, 0.9, 0.95, 0.9, 0.9 }, jaw = 0.12 })) },
	{ -10.85, Kit.with(SLEEP, Kit.with(UP, { p = V3(0, -2.6, 0.2), r = V3(-0.18, 0, 0), neck = V3(0.02, 0, 0), head = V3(0.02, -0.06, 0), brow = { 0.2, 0.2 }, HL = palm(V3(-7.6, 2.4, -10.8), V3(0.9, 0, -0.2), V3(0.2, 0, -1)), gL = { 0.6, 0.6, 0.6, 0.6, 0.6 }, jaw = 0.06 })) },
	{ -10.5, Kit.with(SLEEP, { p = V3(0, -1.6, 0.6), r = V3(-0.1, 0, 0), chest = V3(-0.1, 0, 0), neck = V3(-0.2, 0, 0), head = V3(-0.25, 0, 0), jaw = 0.1, HL = CF(-8, 1.6, -9.5) * A(0, 0.2, 0), HR = CF(8, 1.6, -9.5) * A(0, -0.2, 0), gL = FIST, gR = FIST, lid = { 0, 0 }, brow = { 1, 1 }, FL = CF(-4.4, 1.3, 3.4) * A(0, 0.2, 0), FR = CF(4.4, 1.3, 3.4) * A(0, -0.2, 0) }) },
	{ -10, { p = V3(0, -1.5, -0.3), r = V3(-0.04, 0, 0), chest = V3(0.2, 0, 0), neck = V3(0.18, 0, 0), head = V3(0.34, 0, 0), jaw = 1.05, lid = { 0, 0 }, brow = { 1, 1 }, beard = V3(0.6, 0, 0), cape = V3(0.3, 0, 0.2), HL = CF(-7.8, 1.6, -7.6) * A(0, 0.3, 0), HR = CF(7.8, 1.6, -7.6) * A(0, -0.3, 0), gL = FIST, gR = FIST, FL = CF(-4, 1.3, 4), FR = CF(4, 1.3, 4), eL = V3(-1, 0.1, 0.5), eR = V3(1, 0.1, 0.5) } },
	{ -8.9, { p = V3(0, -1.8, -0.6), r = V3(-0.07, 0, 0), chest = V3(0.15, 0.05, 0), neck = V3(0.18, 0, 0), head = V3(0.28, 0.05, 0), jaw = 1, lid = { 0, 0 }, brow = { 1, 1 }, beard = V3(0.5, 0, 0), cape = V3(0.3, 0, 0.2), HL = CF(-7.8, 1.6, -7.6) * A(0, 0.3, 0), HR = CF(7.8, 1.6, -7.6) * A(0, -0.3, 0), gL = FIST, gR = FIST, FL = CF(-4, 1.3, 4), FR = CF(4, 1.3, 4), eL = V3(-1, 0.1, 0.5), eR = V3(1, 0.1, 0.5) } },
	{ -8.2, { p = V3(0, -2.4, 0.6), r = V3(-0.08, -0.2, 0), chest = V3(-0.1, -0.2, 0), neck = V3(0.1, 0.1, 0), head = V3(0.15, 0.1, 0), jaw = 0.4, lid = { 0, 0 }, brow = { 1, 1 }, beard = V3(0.1, 0, 0), cape = V3(0.1, 0, 0), HL = CF(-7.5, 1.6, -8) * A(0, 0.2, 0), HR = CF(7.5, 1.6, -8) * A(0, -0.2, 0), gL = FIST, gR = FIST, FL = CF(-4, 1.3, 4), FR = CF(4, 1.3, 4), eL = V3(-1, 0.1, 0.5), eR = V3(1, 0.1, 0.5) } },
}
-- Застрял плечами во входе: рвётся, упирается в косяки, выламывается наружу. Поверх галопа.
local BREAK: { Kit.Key } = {
	{ -7.1, { p = V3(0, -1.5, 0), r = V3(-0.15, 0.1, 0), chest = V3(0, -0.15, 0), neck = V3(-0.2, 0, 0), head = V3(-0.3, 0, 0), jaw = 0.4, HR = CF(8.5, 9, -4) * A(0.6, 0, 0), HL = CF(-7.5, 4, -7) * A(0.3, 0, 0), gR = FIST, gL = FIST, FL = CF(-4, 1.3, 4.6), FR = CF(4, 1.3, 5) * A(-0.2, 0, 0) } },
	{ -6.7, { p = V3(0, 0.2, -0.6), r = V3(-0.24, 0, 0.03), chest = V3(-0.08, 0, 0), neck = V3(0.16, 0, 0), head = V3(0.22, -0.05, 0), jaw = 0.95, HR = palm(V3(9.2, 9.5, -7), V3(1, -0.1, -0.1), V3(0, 0.8, -0.6)), HL = palm(V3(-6, 11, -13.5), V3(0.1, -0.7, -0.9), V3(-0.1, 0.6, -1)), gR = OPEN, gL = OPEN, FL = CF(-4, 1.3, 5) * A(-0.3, 0, 0), FR = CF(4, 1.3, 3) } },
	{ -6.53, { p = V3(0, -0.5, 0.9), r = V3(-0.1, 0, -0.03), chest = V3(0.1, 0, 0), neck = V3(-0.02, 0, 0), head = V3(-0.12, 0.2, 0.18), jaw = 0.3, HR = palm(V3(9.2, 9.5, -7), V3(1, -0.1, -0.1), V3(0, 0.8, -0.6)), HL = palm(V3(-7, 8, -12.5), V3(0.1, -0.9, -0.4), V3(-0.1, 0.1, -1)), gR = OPEN, gL = { 0.6, 0.7, 0.7, 0.6, 0.7 }, FL = CF(-4, 1.3, 5) * A(-0.3, 0, 0), FR = CF(4, 1.3, 3) } },
	{ -6.27, { p = V3(-0.4, 0.4, -1), r = V3(-0.3, -0.12, 0.05), chest = V3(-0.1, -0.2, 0), neck = V3(0.18, 0.06, 0), head = V3(0.3, -0.08, -0.12), jaw = 1.05, HR = palm(V3(9.2, 9.5, -7), V3(1, -0.1, -0.1), V3(0, 0.8, -0.6)), HL = palm(V3(-4.5, 5, -16), V3(0.1, -1, -0.2), V3(0.1, -0.1, -1)), gR = OPEN, gL = { 0.95, 1, 1, 0.95, 1 }, FL = CF(-4, 1.3, 5) * A(-0.45, 0, 0), FR = CF(4, 1.3, 3) } },
	{ -5.99, { p = V3(0, -1.1, 1.2), r = V3(-0.06, 0, 0), chest = V3(0.14, 0, 0), neck = V3(-0.1, 0, 0), head = V3(-0.2, 0, 0), jaw = 0.15, HR = palm(V3(9.2, 9.5, -7), V3(1, -0.1, 0), V3(0, 0.8, -0.6)), HL = palm(V3(-9.2, 9.5, -7), V3(-1, -0.1, 0), V3(0, 0.8, -0.6)), gR = OPEN, gL = OPEN, FL = CF(-4, 1.3, 5), FR = CF(4, 1.3, 3) } },
	{ -5.73, { p = V3(0, 2, -0.5), r = V3(-0.3, 0, 0), chest = V3(-0.05, 0, 0), neck = V3(0.16, 0, 0), head = V3(0.24, 0, 0), jaw = 1.1, HR = palm(V3(8.4, 11, -11), V3(0.4, -0.5, -1), V3(0, 1, -0.6)), HL = palm(V3(-8.4, 12, -11), V3(-0.4, -0.5, -1), V3(0, 1, -0.6)), gR = OPEN, gL = OPEN, FL = CF(-4, 3, 8) * A(-0.9, 0, 0), FR = CF(4, 2.4, 7.4) * A(-0.8, 0, 0) } },
	{ -5.47, { p = V3(0, -2.9, -0.3), r = V3(-0.26, 0, 0), chest = V3(-0.14, 0, 0), neck = V3(-0.05, 0, 0), head = V3(-0.12, 0.1, 0.1), jaw = 0.45, HR = CF(6.6, 1.5, -8.6), HL = CF(-6.6, 1.5, -9.2), gR = OPEN, gL = OPEN, FL = CF(-4, 1.6, 2.6), FR = CF(4, 1.6, 3.4) } },
}
-- Лапа накрыла сугроб, а игрок уже летит в сани. Проехал на пузе, смотрит на пустую ладонь, обиделся и снова в бег.
local SLAM: { Kit.Key } = {
	{ -4.95, { p = V3(0, -0.6, 0), r = V3(-0.08, -0.1, 0), chest = V3(0.12, -0.25, 0), neck = V3(0.1, 0.1, 0), head = V3(0.16, 0.1, 0), jaw = 0.5, HR = palm(V3(10.5, 14, -2), V3(0.2, -0.3, -1), V3(0.2, 1, 0.2)), HL = CF(-7, 1.4, -8.5), gR = { 0.5, 0.5, 0.5, 0.5, 0.6 }, gL = FIST, FL = CF(-4.4, 1.5, 4) * A(-0.3, 0, 0), FR = CF(4.4, 1.3, 1.5), lid = { 0, 0 }, brow = { 1, 1 }, beard = V3(0.4, 0, 0), cape = V3(0.4, 0, 0.2) } },
	{ -4.62, { p = V3(0.4, 0.8, -0.8), r = V3(-0.2, -0.12, -0.05), chest = V3(0.04, -0.12, 0), neck = V3(0.2, 0.06, 0), head = V3(0.26, 0, 0), jaw = 1, HR = palm(V3(8.6, 16.5, -9), V3(-0.05, -0.55, -1), V3(0, 1, -0.5)), HL = CF(-7, 1.4, -8.5), gR = OPEN, gL = OPEN, FL = CF(-4.4, 2, 7) * A(-0.8, 0, 0), FR = CF(4.4, 1.6, 6) * A(-0.6, 0, 0), lid = { 0, 0 }, brow = { 1, 1 }, beard = V3(0.1, 0, 0), cape = V3(0.5, 0, 0.3) } },
	{ -4.36, { p = V3(0.8, -2.6, -1.6), r = V3(-0.42, 0.06, -0.06), chest = V3(-0.1, 0.12, 0), neck = V3(0.34, 0, 0), head = V3(0.5, 0.06, 0), jaw = 0.95, HR = palm(V3(5.2, 1.2, -18.4), V3(0, -1, -0.1), V3(-0.05, 0.05, -1)), HL = CF(-7.4, 1.4, -10) * A(0, 0.2, 0), gR = { 0.85, 0.9, 0.9, 0.85, 0.9 }, gL = OPEN, FL = CF(-4.4, 1.6, 8.4) * A(-0.9, 0, 0), FR = CF(4.4, 1.5, 7) * A(-0.7, 0, 0), lid = { 0.05, 0.05 }, brow = { 1, 1 }, beard = V3(-0.2, 0, 0), cape = V3(0, 0, 0.1) } },
	{ -4.12, { p = V3(0.8, -3.2, -1.8), r = V3(-0.46, 0.06, 0.02), chest = V3(-0.06, 0.08, 0), neck = V3(0.36, 0, 0), head = V3(0.56, 0.02, 0.05), jaw = 0.7, HR = palm(V3(5.2, 1, -17.6), V3(0, -1, -0.1), V3(-0.05, 0.05, -1)), HL = CF(-7.4, 1.4, -10.4) * A(0, 0.2, 0), gR = { 0.3, 0.3, 0.3, 0.3, 0.4 }, gL = OPEN, FL = CF(-4.6, 1.4, 6.5) * A(-0.6, 0, 0), FR = CF(4.6, 1.4, 6) * A(-0.5, 0, 0), lid = { 0.12, 0.12 }, brow = { 0.6, 0.6 }, beard = V3(0.2, 0, 0), cape = V3(-0.2, 0, 0) } },
	{ -3.92, { p = V3(0.4, -2.6, -0.9), r = V3(-0.35, 0.03, 0), chest = V3(-0.06, 0.08, 0), neck = V3(0.28, 0, 0), head = V3(0.4, 0.02, 0.05), jaw = 0.35, HR = palm(V3(4.7, 4.4, -14.8), V3(-0.71, -0.5, 0.5), V3(-0.71, 0.5, -0.5)), HL = CF(-7.3, 1.4, -9.7) * A(0, 0.2, 0), gR = { 0.3, 0.3, 0.3, 0.3, 0.4 }, gL = OPEN, FL = CF(-4.6, 1.4, 6.5) * A(-0.6, 0, 0), FR = CF(4.6, 1.4, 6) * A(-0.5, 0, 0), lid = { 0.15, 0.15 }, brow = { -0.2, -0.2 }, beard = V3(0.2, 0, 0), cape = V3(-0.2, 0, 0) } },
	{ -3.72, { p = V3(0, -2, 0), r = V3(-0.2, 0, 0), chest = V3(-0.05, 0.1, 0), neck = V3(-0.02, -0.1, 0), head = V3(-0.1, -0.22, 0.08), jaw = 0.1, HR = palm(V3(4, 7.6, -11.4), V3(-0.1, 0.45, 1), V3(-0.1, 1, -0.3)), HL = CF(-7.2, 1.4, -9) * A(0, 0.2, 0), gR = { 0.25, 0.25, 0.25, 0.25, 0.4 }, gL = OPEN, FL = CF(-4.4, 1.3, 4), FR = CF(4.4, 1.3, 3.6), lid = { 0, 0 }, brow = { -0.8, -0.8 }, beard = V3(0.1, 0, 0), cape = V3(0, 0, 0) } },
	{ -3.4, { p = V3(0, -1.9, 0), r = V3(-0.18, 0, 0), chest = V3(-0.05, 0.1, 0), neck = V3(-0.02, -0.1, 0), head = V3(-0.08, -0.26, -0.1), jaw = 0.12, HR = palm(V3(3.8, 8, -11.2), V3(-0.1, 0.45, 1), V3(-0.1, 1, -0.3)), HL = CF(-7.2, 1.4, -9) * A(0, 0.2, 0), gR = { 0.95, 1, 1, 0.95, 0.9 }, gL = OPEN, FL = CF(-4.4, 1.3, 4), FR = CF(4.4, 1.3, 3.6), lid = { 0, 0 }, brow = { -0.2, -0.2 }, beard = V3(0.1, 0, 0.05), cape = V3(0, 0, 0) } },
	{ -3.2, { p = V3(0, -1.9, 0), r = V3(-0.18, 0, 0), chest = V3(-0.05, 0.1, 0), neck = V3(-0.02, -0.1, 0), head = V3(-0.08, -0.26, -0.1), jaw = 0.5, HR = palm(V3(5.8, 4.8, -10.2), V3(-0.71, -0.5, 0.5), V3(-0.71, 0.5, -0.5)), HL = CF(-7.2, 1.4, -9) * A(0, 0.2, 0), gR = { 0.5, 0.5, 0.5, 0.5, 0.5 }, gL = OPEN, FL = CF(-4.4, 1.3, 4), FR = CF(4.4, 1.3, 3.6), lid = { 0, 0 }, brow = { 0.6, 0.6 }, beard = V3(0.1, 0, 0.05), cape = V3(0, 0, 0) } },
	{ -3, { p = V3(0, -1.5, 0), r = V3(-0.06, 0, 0), chest = V3(0.16, 0, 0), neck = V3(0.16, 0, 0), head = V3(0.3, 0, 0), jaw = 1.05, HR = CF(7.6, 1.5, -8) * A(0, -0.2, 0), HL = CF(-7.4, 1.4, -8.4) * A(0, 0.2, 0), gR = FIST, gL = FIST, FL = CF(-4.2, 1.3, 4), FR = CF(4.2, 1.3, 3.8), lid = { 0, 0 }, brow = { 1, 1 }, beard = V3(0.5, 0, 0), cape = V3(0.3, 0, 0.2) } },
}
local KNEES = { kL = V3(-0.35, 0.1, -1), kR = V3(0.35, 0.1, -1) } -- куда колени смотрят сами, если поза молчит
-- Поза и место йети в миг q. over: поправки сцены поверх (ухо, лапа, палец).
function Story.yetiPose(q: number, K: number): (CFrame, Kit.Pose)
	if q < -7.65 then
		return BED, if q < -13.6 then Heist.yeti(Story.heist(q)) else Kit.pose(WAKE, q)
	end
	local s = Story.yetiAt(q)
	local stand = way(s)
	if q < -7.05 then
		stand = CF(stand.Position) * BED.Rotation:Lerp(stand.Rotation, ease((q + 7.65) / 0.6))
	end
	if q > -5 and q < -2.4 then -- тянется к сугробу у саней: он правее дороги
		stand *= A(0, -0.39 * ease((q + 4.95) / 0.4) * (1 - ease((q + 3.2) / 0.7)), 0)
	end
	local pose = gallop(q, stand, K)
	if q < -7.1 then
		pose = Kit.blend(Kit.with(Kit.pose(WAKE, -8.2), KNEES), pose, ease((q + 7.65) / 0.45))
	end
	if q < -5.1 then
		pose = Kit.blend(pose, Kit.with(pose, Kit.pose(BREAK, q)), ease((q + 7.35) / 0.25) * (1 - ease((q + 5.47) / 0.34)))
	elseif q < -2.4 then
		pose = Kit.blend(pose, Kit.with(pose, Kit.pose(SLAM, q)), ease((q + 4.95) / 0.3) * (1 - ease((q + 2.85) / 0.4)))
		local step = 1.6 * sin(pi * clamp((q + 2.85) / 0.4, 0, 1)) -- срывается с места: лапы переступают, а не едут
		pose.FL, pose.FR = CF(0, step, 0) * pose.FL, CF(0, step, 0) * pose.FR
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
		local past = ease((q - 0.16) / 0.36) * (1 - ease((q - 1.2) / 0.5))
		if past > 0 then
			local side = Story.side
			if side < 0 then -- сани ушли под морду и левую лапу: он успевает перенести их поверху
				local quick, over = ease((q - 0.16) / 0.22) * (1 - ease((q - 1.2) / 0.5)), sin(pi * clamp((q - 0.14) / 0.42, 0, 1))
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
-- Животом на сиденье, на колени, а рывок упряжки опрокидывает назад.
local PRONE = pose({ hip = { 0.1, -0.1 }, knee = { 1.2, 0.7 }, arm = { 1.7, 1.7 }, folds = { 0.5, 0.5 }, wide = { 0.4, 0.4 }, lean = 0, neck = 0.6 })
local KNEEL = pose({ hip = { 0.9, 1.1 }, knee = { 1.9, 2 }, arm = { 1.2, 1.2 }, folds = { 0.5, 0.5 }, wide = { 0.35, 0.35 }, lean = 0.25, neck = 0.25 })
local TOSS = pose({ hip = { 1.7, 1.25 }, knee = { 0.5, 0.9 }, arm = { 1.4, 1.4 }, folds = { 0.4, 0.4 }, wide = { 0.35, 0.35 }, lean = -0.25, neck = 0.45 })
-- Край саней: боком поперёк борта, ноги в воздух, потом подтянулся.
local SPLAT = pose({ hip = { 0.5, -0.2 }, knee = { 0.4, 0.9 }, arm = { 1.6, 1.6 }, folds = { 0.3, 0.3 }, wide = { 0.8, 0.8 }, lean = 0.1, neck = 0.3 })
local OVER = pose({ hip = { 0.3, 1.1 }, knee = { 1.1, 0.5 }, arm = { 1.4, 1.4 }, folds = { 0.6, 0.6 }, wide = { 0.35, 0.35 }, lean = 0.3, neck = 0.5 })
local HAUL = pose({ hip = { 1.3, 1.7 }, knee = { 1.7, 1.4 }, arm = { 1.1, 1.1 }, folds = { 0.8, 0.8 }, wide = { 0.35, 0.35 }, lean = 0.55, neck = 0.15 })
local GRASP = pose({ hip = { 1.2, 0.5 }, knee = { 1.3, 1 }, arm = { 1.7, 1.6 }, folds = { 0.1, 0.1 }, wide = { 0.3, 0.3 }, lean = 0.45, neck = 0.15, turn = 0.3 })
local HUDDLE = pose({ hip = { 1.5, 1.2 }, knee = { 1.5, 1.3 }, arm = { 1.1, 1.1 }, folds = { 0.7, 0.7 }, wide = { 0.3, 0.3 }, lean = 0.28, neck = 0.15 })
local RIDE = {
	{ Flee.TO, Flee.DIVE }, { -3.8, PRONE }, { -3.62, PRONE }, { -3.4, KNEEL }, { -3.12, TOSS }, { -2.82, HUDDLE }, { -2.5, LOOK }, { -2.15, SIT }, { -1.85, LOOK }, { -1.3, LOOK }, { -0.95, SIT }, { -0.62, HALF }, { -0.24, BACK }, { 0, FLY },
	{ 0.2, GRASP }, { HIT, SPLAT }, { 0.6, OVER }, { 0.78, OVER }, { 0.98, HAUL }, { 1.2, HUDDLE }, { 1.36, LOOK }, { 1.6, LOOK }, { 1.85, SIT },
}
local SEAT = { -- место от сиденья: x, y, z и поворот
	{ Flee.TO, V3(0, 1.5, 1.5), Flee.LAID }, { -3.8, V3(0, 1, 0.9), V3(-1.25, 0.08, 0.1) }, { -3.62, V3(-0.1, 1.45, 0.6), V3(-0.95, 0.1, -0.06) }, { -3.4, V3(0, 2, 0.5), V3(-0.35, 0.2, 0) }, { -3.12, V3(0, 1.85, 0.9), V3(0.42, 0.15, 0.06) }, { -2.82, V3(0, 1.6, -0.2), V3(-0.12, 0.1, 0) },
	{ -2.5, V3(0, 1.9, -0.5), V3(0.03, 0.2, 0) }, { -1.6, V3(0, 1.95, -0.6), V3(0, 0.35, 0) },
	{ -0.95, V3(0, 1.8, -0.6), V3(-0.05, 0.2, 0) }, { -0.6, V3(0.05, 2.3, -0.5), V3(0, 0.6, 0) }, { -0.24, V3(0.1, 3, -0.3), V3(0.1, 0.9, 0.05) }, { 0, V3(2.2, 8.5, 0.6), V3(-0.15, 0.8, 0.35) },
}
-- После удара о край, x в сторону падения: осел, подскочил, поехал наружу, схватился, втянулся, плюхнулся. RIMR: насколько лежит на боку головой за борт.
local RIM = { { HIT, V3(1.3, 1.5, -0.2) }, { 0.46, V3(1.45, 0.95, -0.2) }, { 0.57, V3(1.75, 1.5, -0.15) }, { 0.7, V3(2.35, 0.95, -0.1) }, { 0.84, V3(2.15, 1.15, 0) }, { 1.0, V3(1.1, 1.9, 0) }, { 1.18, V3(0.1, 1.95, 0) }, { 1.34, V3(0, 1.6, 0) }, { 1.55, V3(0, 1.75, -0.1) }, { 1.85, V3(0, 1.6, 0) } }
local RIMR = { { HIT, 1.3 }, { 0.46, 1.5 }, { 0.58, 1.95 }, { 0.72, 1.8 }, { 0.86, 1.45 }, { 1.02, 0.7 }, { 1.2, -0.12 }, { 1.36, 0.05 }, { 1.5, 0 } }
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

-- Падение с когтя: коготь тянет шарф, шарф разматывается и крутит, дальше летит сам и бьётся боком поперёк борта.
local function drop(q: number): CFrame
	local s = Story.side
	if q >= HIT then
		local at = track(RIM, q)
		return CF(at.X * s, at.Y, at.Z) * A(0.3 * (1 - ease((q - 0.8) / 0.4)), 0, -s * track(RIMR, q))
	end
	local u = q / HIT
	local from, to = SEAT[#SEAT][2] :: Vector3, RIM[1][2] :: Vector3
	local r = SEAT[#SEAT][3] :: Vector3
	return CF(from.X + (to.X * s - from.X) * (0.4 * u + 0.6 * ease(u)), from.Y + (to.Y - from.Y) * u * u, from.Z + (to.Z - from.Z) * u)
		* A(0, r.Y + (2 * pi - r.Y) * (0.3 * ease(u) + 0.7 * ease((u - 0.1) / 0.9)), 0)
		* A(r.X + (0.3 - r.X) * ease((u - 0.25) / 0.75), 0, r.Z * (1 - ease(u / 0.5)) - s * 1.3 * ease((u - 0.3) / 0.7))
end
local TO = Flee.TO
Story.TO, Story.GO = TO, GO
local HERO_G = 90

---------------------------------------------------------------------------
-- Сцена: кто в ней есть
---------------------------------------------------------------------------
export type Cast = { yeti: Rig.Rig, hero: any, egg: any, ball: Rig.Rig, dress: any, reel: any, folder: Folder, bits: { any }, prints: { any }, snow: { Rig.Rig }, drop: BasePart, icicle: Model, mound: Model, dangle: { a: number, t: number }, wide: number, touch: { Vector3 }? }

local HOLD, grips, PAW = Heist.HOLD, Heist.grips, Heist.SLEEP.HL :: CFrame
local TUCK = CF(-0.62, -1.25, -1.85) * A(-0.12, 0.15, 0.14) -- яйцо зажато левым локтем: висит, а не отдаёт
local CRUSH = -11.65 -- ком рассыпался в лапе
local HATOFF, HATFLY = -10.02, 0.95 -- сорвало рёвом, через HATFLY секунд лежит на дороге
local HATFROM = Heist.line(Heist.STEAL) * V3(0, 5.1, 0.6)
local HATV = (Flee.HAT.Position - HATFROM) / HATFLY + V3(0, HERO_G / 2 * HATFLY, 0)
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
local DRIP = -13.55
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

-- Стоит с яйцом, машет. От рёва упёрся, и его сдувает по льду до самого порога.
local SLID = Heist.line(Heist.STEAL):PointToObjectSpace(Flee.BLOWN)
local function blow(q: number): number
	return ease((q + 10.1) / 1.45)
end
local function blown(c: Cast, d: any, r: number, q: number): (CFrame, any, any, CFrame)
	local x = Heist.hero({ s = Heist.STEAL, w = Heist.SWAP, l = 0, b = q, calm = 1 - ease((q + 10.6) / 0.4), slide = SLID * blow(q) }, d, r, c.yeti)
	local holds = x.holds
	local wave = ease((q + 11.4) / 0.3) * (1 - ease((q + 10.6) / 0.27))
	local on = ease((q + 10.12) / 0.25)
	local shape = mix(x.shape, flat({ hip = { 0.65, -0.45 }, knee = { 0.4, 0.35 }, arm = { 1.1, 1.1 }, folds = { 0.8, 0.8 }, wide = { 0.35, 0.35 }, lean = 0.3, neck = 0.35 }), on)
	local gust = sin(q * 23) * on -- напор рвёт, он то приседает, то отжимает его
	local root = x.root * CF(0.05 * sin(q * 17) * on, -0.3 * on + 0.07 * gust, -0.35 * on) * A(-0.42 * on + 0.05 * gust, 0.05 * sin(q * 14) * on, 0.06 * sin(q * 19) * on)
	for i, name in { "LF", "RF" } do -- одна нога впереди, другая упёрлась сзади, обе скребут снег
		local side = if i == 1 then -1 else 1
		holds[name][1] += root:VectorToWorldSpace(V3(side * 0.25, 0, -side * 0.55)) * V3(1, 0, 1) * on
	end
	local egg = root * Heist.HOLD
	local a, b = Heist.grips(egg, r)
	holds.LH, holds.RH = { a }, { b:Lerp(root * V3(1.75 + 0.45 * sin(q * 15), 2.2, -0.6), wave) }
	return root, shape, holds, egg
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
		root = seat * (if q > 0 then drop(q) else rotated(track(SEAT_P, q), track(SEAT_R, q)))
		shape = keyed(RIDE, q)
		-- Ноги в воздухе не ждут: дрыгаются, пока он висит, летит и лежит на борту.
		local kick = 0.5 * ease((q + 0.06) / 0.1) * (1 - ease((q - 0.95) / 0.2))
		for i = 1, 2 do
			local w = q * 21 + c.dangle.t * 9 + i * pi
			local far = math.max(kick, 0.55 * c.dangle.a)
			shape[i] += far * sin(w)
			shape[i + 2] += far * 0.9 * (1 + sin(w - 1.2)) * 0.6
		end
		-- В санях: шлёпнулся на яйцо, подгрёб его к себе.
		egg = root * Flee.AHEAD:Lerp(HOLD, ease((q - TO - 0.12) / 0.5))
		-- Толчок: одна рука хватается за шарф, другая зажимает яйцо локтем. От удара о борт оно выскакивает и ложится в нос саней.
		egg = egg:Lerp(root * TUCK, ease((q - Story.JOLT) / 0.2))
		if q > HIT then
			local u = clamp((q - HIT) / 0.34, 0, 1)
			local from = drop(HIT) * TUCK
			local again = clamp((q - HIT - 0.34) / 0.16, 0, 1)
			egg = seat * (from:Lerp(CF(0, 1, -2.1), u) + V3(0, 5.6 * u * (1 - u) + 1.2 * again * (1 - again), 0))
		end
		wind, flap = seat.Rotation * V3(0.25, 0.12, 1), clamp((q - GO) / 0.8, 0, 1)
	elseif q >= Flee.START then
		local x = if q < Flee.JUMP then Flee.run(d, r, q) else Flee.dive(d, r, q, c.reel:seat() * rotated(track(SEAT_P, TO), track(SEAT_R, TO)))
		root, shape, holds, egg, wind, flap = x.root, x.shape, x.holds, x.egg, x.wind, x.flap
		local w = ease((q - Flee.START) / 0.2)
		if w < 1 then -- из упора против рёва
			local a, b, e, f = blown(c, d, r, Flee.START)
			root, shape, egg = a:Lerp(root, w), mix(b, shape, w), f:Lerp(egg, w)
			for name, hold in holds do
				hold[1] = (e[name][1] :: Vector3):Lerp(hold[1], w)
			end
		end
	else
		root, shape, holds, egg = blown(c, d, r, q)
		if q < -10.55 then
			c.touch = { holds.LH[1], holds.RH[1] }
		end
		wind, flap = (LAIR * V3(-0.55, 0.2, -1) - LAIR.Position).Unit, ease((q + 10.1) / 0.25) -- мимо камеры, а не ей в лицо
		ball = if q < CRUSH then c.yeti:node("ArmL3") * ((BED * CF(PAW.Position * K) * PAW.Rotation):Inverse() * Heist.snug(K)) else nil
	end
	if h or q < TO then
		-- руки и ноги уже расставлены
	elseif q < Story.JOLT + 0.02 then
		local a, b = grips(egg, r)
		holds.LH, holds.RH = a, b
		c.touch = { a, b }
	elseif q >= Story.JOLT then
		local u = ease((q - Story.JOLT) / 0.24)
		local a, b = grips(egg, r)
		local free = ease((q - 0.17) / 0.12) * (1 - ease((q - 1.12) / 0.16)) -- шарф соскочил с когтя: правая ловит воздух, потом борт
		-- Левой держит яйцо, правой шарф у горла.
		-- Дальше руки не тянутся: далёкая цель утащила бы всё тело.
		local function near(at: Vector3, x: number): Vector3
			local from = root * V3(x, 0.8, 0)
			return from + (at - from).Unit * math.min((at - from).Magnitude, 2.1)
		end
		local back = ease((q - 1.12) / 0.16)
		local left = egg * V3(-r * 0.95, 1.15, 0.2)
		local right = (root * V3(0.9, 1.5, -1.25)):Lerp(b, back):Lerp(root * V3(1.9, 1.3 + 0.5 * sin(q * 26), -0.5), free)
		-- Вываливается: хватает борт обеими, на руках и втягивается.
		local rim = ease((q - 0.56) / 0.1) * (1 - ease((q - 1.04) / 0.16))
		if q > HIT then
			left = (root * V3(-1.6, 1.2, -1.2)):Lerp(a, back)
		end
		if rim > 0 then
			local seat = c.reel:seat()
			left, right = left:Lerp(seat * V3(Story.side * 2.2, 0.75, -1.5), rim), right:Lerp(seat * V3(Story.side * 2.1, 0.75, -0.7), rim)
		end
		holds.LH, holds.RH = near(a:Lerp(left, u), -1.1), near(b:Lerp(right, u), 1.1)
	end
	local swing = c.dangle.a
	if swing > 0 then -- висит на когте и раскачивается вокруг него
		local pin = Kit.on(c.yeti, "FingersBR2", V3(0, 0.5, 3.3)).Position
		local w = c.dangle.t * 5.2
		local turn = CF(pin) * A(0.16 * swing * sin(w), 0.35 * swing * sin(w * 0.6 + 1), 0.13 * swing * sin(w * 0.8 + 0.7)) * CF(-pin)
		root = turn * root
		holds.LH, holds.RH = turn * (holds.LH :: Vector3), turn * (holds.RH :: Vector3)
	end
	root = Kit.hero(d, shape, root, holds)
	c.egg:place(egg)
	c.ball:place(ball or CF(0, -80, 0))
	-- Шапку сдувает рёвом на дорогу, на бегу он подхватывает её и нахлобучивает.
	local head = ((d.model:FindFirstChild("Head") or d.root) :: BasePart)
	local worn = head.CFrame * CF(0, head.Size.Y * 0.3, 0.04) * A(0.12, 0, 0.06)
	if q > HATOFF and q < Flee.WORN and not h then
		local t = math.min(q - HATOFF, HATFLY)
		local fly = 1 - t / HATFLY
		hat = CF(HATFROM + HATV * t - V3(0, HERO_G / 2 * t * t, 0)) * Flee.HAT.Rotation * A(-11 * fly, 2.4 * fly, 1.2 * fly)
		hat = worn:Lerp(hat :: CFrame, clamp(t / 0.1, 0, 1))
		if q > Flee.SNATCH then
			local hand = holds.LH[1] :: Vector3
			local lift = ease((q - Flee.SNATCH) / (Flee.WORN - Flee.SNATCH))
			hat = CF(hand + V3(0, -0.2, 0)) * Flee.HAT.Rotation:Lerp(worn.Rotation, lift)
			hat = (hat :: CFrame):Lerp(worn, ease((q - Flee.WORN + 0.12) / 0.12))
		end
	elseif q >= Flee.WORN and q < TO + 0.5 and not h then -- на бегу подпрыгивает на макушке
		hat = worn * CF(0, 0.12 * math.max(0, sin(q * 30)) * flap, 0) * A(0.08 * sin(q * 30 - 1) * flap, 0, 0)
	end
	-- Шарф стелется по ветру, в миг хватки его цепляет коготь.
	local neck = root * V3(0, 1.4, 0)
	local long = 1.6 + 2.8 * flap
	local tip: any = neck + (V3(0, -1.6, 0) + root.Rotation * V3(0.3, 0, 0.7)):Lerp(wind * long, flap) + V3(0, 0.5 * sin(q * 11) * flap, 0) + root.RightVector * (0.45 * sin(q * 8.3 + 1) * flap)
	local hook = ease((q + 0.2) / 0.17) * (1 - ease((q - 0.17) / 0.07)) -- размотался весь и соскочил с когтя
	if hook > 0 then
		tip = tip:Lerp((Kit.on(c.yeti, "FingersBR2", V3(0, 0.5, 3.3))).Position, hook)
	end
	Kit.wear(c.dress, d, tip, V3(0, 0.7 * flap * (1 - hook) - 0.25 * (1 - flap), 0), hat, 0.35 * flap * (1 - 0.6 * hook), Vector3.yAxis:Lerp(Story.base(q).Rotation * V3(-0.6, 0.1, -0.8), ease(hook * 1.2)))
	return root
end
---------------------------------------------------------------------------
-- Снег и обломки: у каждого куска свой бросок, место считается по времени. На отмотке они сами собираются обратно
---------------------------------------------------------------------------
type Bit = { part: BasePart, born: number, at: Vector3, v: Vector3, spin: Vector3, turn: CFrame, rest: number, lies: number, state: number, only: number? }
local HIDE = CF(0, -90, 0)
local function throw(c: Cast, id: string, size: number, born: number, at: Vector3, v: Vector3, dice: Random, rest: number?, only: number?)
	local model = Rig.static(id, size, HIDE, nil, c.folder)
	local floorY = rest or size * 0.15
	local h = at.Y - floorY
	local lies = born + (v.Y + math.sqrt(math.max(0, v.Y * v.Y + 2 * HERO_G * h))) / HERO_G
	for _, part in model:GetDescendants() do
		if part:IsA("BasePart") then
			part.CastShadow = size > 2.4
			table.insert(c.bits, { part = part, born = born, at = at, v = v, spin = dice:NextUnitVector() * (2 + dice:NextNumber() * 7) / math.max(1, size * 0.4), turn = A(dice:NextNumber() * 6, dice:NextNumber() * 6, 0), rest = floorY, lies = lies, state = -1, only = only })
		end
	end
end
local function scatter(c: Cast, q: number)
	for _, b in c.bits :: { Bit } do
		local state = if q < b.born or b.only and b.only ~= Story.side then 0 elseif q > b.lies then 2 else 1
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
	local c: Cast = { yeti = yeti, hero = hero, egg = egg, ball = Rig.new("snowball", Heist.BALL), dress = Kit.dress(Rig.root), reel = reel, folder = folder, bits = {}, prints = {}, snow = {}, drop = Make.part(V3(0.62, 0.62, 0.62), CF(0, -80, 0), Color3.fromHex("9FE4FF"), folder, nil, Enum.PartType.Ball), icicle = Rig.static("den_spike", 4.4, CF(FROM), nil, folder), mound = Rig.static("clod_a", 3.4, CF(Flee.MOUND), nil, folder), dangle = { a = 0, t = 0 }, wide = egg.size.X * 0.42 }
	for i, s in SNOWMAN do
		c.snow[i] = Rig.new(if i < 3 then "snowball" else "clod_b", s[1])
	end
	local dice = Random.new(11)
	local function n(a: number, b: number): number
		return dice:NextNumber(a, b)
	end
	-- Лапы йети: где и когда встают, снег из-под каждой и след.
	for _, l in LIMBS do
		local was = floor(phase(Story.yetiAt(-5.55)) - l.off)
		for i = 0, 165 do
			local q = -5.55 + i * 0.03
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
	-- Сани на одном полозе: он режет снег веером. Потом шлёпается второй.
	for i = 1, 68 do
		local side = if i % 2 == 0 then -1 else 1
		local slam = i > 52
		local q = if slam then Story.SLAM + n(0, 0.03) else HIT + 0.02 + 0.44 * (i / 52)
		local at = Path.frame(Story.d(q), side * Story.slew(q)) * V3(side * (if slam then -2.5 else 2.6) + n(-0.3, 0.3), 0.15, n(-4, 5))
		throw(c, if i % 3 == 0 then "clod_a" else "clod_b", 0.25 + n(0, 1) ^ 2 * 1.2, q, at, V3(side * (if slam then -n(4, 14) else n(16, 46)), n(9, if slam then 18 else 30), -Story.speed(q) * n(0.55, 0.95)), dice, nil, side)
	end
	-- Мордой в снег: борозда встаёт фонтаном.
	for i = 1, 54 do
		local q = 0.52 + 0.6 * (i / 54) ^ 1.5
		local at = way(Story.yetiAt(q) + 22) * V3(n(-7, 7), 0.3, n(-3, 3))
		local slow = math.exp(-(q - 0.52) / 0.4)
		throw(c, if i % 2 == 0 then "clod_a" else "clod_b", 0.5 + n(0, 1) ^ 2 * 3 * slow, q, at, V3(n(-24, 24) * slow, n(16, 44) * slow + 6, -n(20, 74) * slow), dice)
	end
	-- Вход: от удара сыплется снег с козырька, потом йети выламывается вместе с косяками.
	for i = 1, 24 do
		local on = if i < 14 then -6.71 else -6.28
		throw(c, if i % 3 == 0 then "den_rock" else "clod_a", 0.5 + n(0, 1) ^ 2 * 2, on + n(0, 0.12), LAIR * V3(n(-15, 15), n(22, 31), n(-7, -4)), LAIR.LookVector * n(0, 9) + V3(n(-4, 4), n(-2, 4), n(-4, 4)), dice, 0.4)
	end
	for i = 1, 26 do
		local side = if i % 2 == 0 then -1 else 1
		throw(c, "den_rock", 1.4 + n(0, 1) ^ 2 * 4.6, -5.85 + n(0, 0.1), LAIR * V3(side * n(9, 17), n(3, 28), n(-9, -4)), LAIR:VectorToWorldSpace(V3(side * n(4, 26), n(4, 34), -n(14, 52))), dice, 0.6)
	end
	for _ = 1, 26 do
		throw(c, "clod_a", 0.6 + n(0, 1) ^ 2 * 3, -5.85 + n(0, 0.14), LAIR * V3(n(-15, 15), n(2, 30), n(-8, -4)), LAIR:VectorToWorldSpace(V3(n(-26, 26), n(4, 32), -n(16, 64))), dice)
	end
	-- Рёв волочит по льду: две борозды и крошка из-под стоп.
	local function print(q: number, at: Vector3, dir: Vector3, size: Vector3)
		local part = Make.part(size, CFrame.lookAlong(at + V3(0, 0.05, 0), dir), Color3.fromHex("BCD3EC"), folder)
		part.CastShadow, part.Transparency = false, 1
		table.insert(c.prints, { q = q, part = part })
	end
	local slide = Heist.line(Heist.STEAL)
	for i = 1, 26 do
		local on, side = -9.95 + i * 0.045, if i % 2 == 0 then -1 else 1
		local at, was = slide * (SLID * blow(on) + V3(side * 0.7, 0, 0)), slide * (SLID * blow(on - 0.09) + V3(side * 0.7, 0, 0))
		local dir = at - was
		if dir.Magnitude > 0.2 then
			print(on, at:Lerp(was, 0.5), dir, V3(0.5, 0.05, dir.Magnitude + 0.1))
			throw(c, "clod_b", 0.2 + n(0, 1) ^ 2 * 0.5, on, at + V3(0, 0.2, 0), dir.Unit * n(3, 12) + V3(n(-4, 4), n(4, 11), n(-4, 4)), dice)
		end
	end
	-- Каждый шаг бега: след и снег из-под стопы. На льду летит веером, с разгона комьями.
	for i, step in Flee.steps do
		if i > 2 then
			local ground = V3(step.at.X, step.y, step.at.Z)
			local v = Flee.speed(step.q)
			local slip = step.slip > 0.4
			print(step.a + 0.01, ground - step.dir * step.slip * 0.4, step.dir, V3(0.62, 0.05, 1.2 + step.slip))
			for _ = 1, if slip then 5 else 6 do
				throw(c, if dice:NextNumber() < 0.4 then "clod_a" else "clod_b", 0.18 + n(0, 1) ^ 2 * (if slip then 0.45 else 0.85), step.q + n(0, 0.03), ground + V3(n(-0.4, 0.4), 0.15, n(-0.4, 0.4)), -step.dir * n(2, if slip then 17 else 4 + v * 0.35) + V3(n(-4, 4), n(5, 9 + v * 0.35), n(-4, 4)), dice)
			end
		end
	end
	-- Лапа накрывает сугроб, с которого он прыгнул.
	for i = 1, 26 do
		local a = i / 26 * 2 * pi
		throw(c, if i % 2 == 0 then "clod_a" else "clod_b", 0.4 + n(0, 1) ^ 2 * 1.9, -4.37, Flee.MOUND + V3(cos(a) * n(0, 1.6), 0.6, sin(a) * n(0, 1.6)), V3(cos(a) * n(6, 22), n(12, 34), sin(a) * n(6, 22)), dice)
	end
	-- Растаявший ком течёт между пальцев.
	for _ = 1, 16 do
		throw(c, "clod_b", n(0.3, 1.1), CRUSH + n(0, 0.35), BED * (V3(-6 + n(-1, 1), 3.4, -12.6 + n(-0.6, 0.6)) * K), V3(n(-4, 4), n(-2, 5), n(-4, 4)), dice)
	end
	-- Сугроб у саней: с него он прыгает, под лапой его не станет.
	for i = 1, 12 do
		throw(c, "clod_b", n(0.3, 1), Flee.JUMP - 0.03, Flee.MOUND + V3(n(-0.6, 0.6), 1, n(-0.6, 0.6)), V3(n(4, 16), n(8, 20), n(2, 14)), dice)
	end
	return c
end
Story.drive = function(q: number): (number, number, number, any, number, number)
	return Story.d(q), 0, Story.speed(q), if q < GO then "idle" else "panic", Story.x(q), (Story.x(q + 0.02) - Story.x(q - 0.02)) / 0.04
end

-- Вся сцена в миг q. h: кража, которую ведёт игрок.
function Story.show(c: Cast, q: number, h: Heist.State?): CFrame
	c.reel:show(q)
	local K = c.yeti.scale
	local steal = h or if q < -13.6 then Story.heist(q) else nil
	local stand, p = Story.yetiPose(q, K)
	Kit.yeti(c.yeti, stand, if h then Heist.yeti(h) else p)
	local squash = ease((q + 4.39) / 0.05)
	c.mound:PivotTo(CF(Flee.MOUND + V3(0, -1.75 - 3 * squash, 0)) * A(0, 0.6, 0))
	local root = person(c, q, K, steal)
	scatter(c, q)
	snowman(c, root, h)
	drip(c, q)
	if not h then
		Story.icicle(c, if q < -15.35 then nil else q + 15.35)
	end
	return root
end
-- Один раз показать всё, чего ещё не было видно: дорогие первые кадры уходят под загрузку.
function Story.warm(c: Cast)
	for _, q in { -2.6, -4.4, -6.7, -10.6, -17.6 } do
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
