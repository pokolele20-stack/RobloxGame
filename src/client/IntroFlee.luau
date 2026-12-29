--!strict
-- Начало игры: побег. Рёв сдул игрока к порогу, ноги буксуют на льду, дальше настоящий бег с яйцом под мышкой и прыжок животом в сани.
-- Шаги даны списком: когда и где стопа приняла вес. Таз едет над ними, поэтому стопы не скользят, а назад всё идёт так же, как вперёд.
local Kit = require(script.Parent.IntroKit)
local Den = require(script.Parent.IntroDen)

local Flee = {}
local V3, CF, A = Vector3.new, CFrame.new, CFrame.Angles
local sin, cos, pi, clamp, floor, max, min = math.sin, math.cos, math.pi, math.clamp, math.floor, math.max, math.min
local ease, track, flat, mix = Kit.ease, Kit.track, Kit.flat, Kit.mix
local G = 90
local LAIR = Den.LAIR

Flee.START = -8.75 -- рёв стих, разворачивается
Flee.JUMP = -4.42 -- оттолкнулся от сугроба
Flee.TO = -3.9 -- шлёпнулся в сани
Flee.BLOWN = LAIR * V3(-7, 0, -3) -- сюда его сдуло
Flee.MOUND = V3(16.4, 0.4, -178.6)
local START, JUMP, TO = Flee.START, Flee.JUMP, Flee.TO

---------------------------------------------------------------------------
-- Дорога: от порога мимо скалы, через бортик, к сугробу у саней
---------------------------------------------------------------------------
local VIA = { Flee.BLOWN, V3(99, 0, -147.8), V3(86, 0, -146), V3(66, 0, -147.5), V3(46, 0, -155), V3(23.5, 0, -172.2), Flee.MOUND * V3(1, 0, 1), V3(7, 0, -187.5) }
local LINE: { { at: Vector3, s: number } } = {}
do
	local long, was = 0, VIA[1]
	for i = 1, #VIA - 1 do
		local a, b = VIA[i], VIA[i + 1]
		local h = (b - a).Magnitude
		local va = if i > 1 then (b - VIA[i - 1]).Unit * h else b - a
		local vb = if i + 2 <= #VIA then (VIA[i + 2] - a).Unit * h else b - a
		for j = (if i == 1 then 0 else 1), 12 do
			local u = j / 12
			local u2, u3 = u * u, u * u * u
			local at = a * (2 * u3 - 3 * u2 + 1) + va * (u3 - 2 * u2 + u) + b * (3 * u2 - 2 * u3) + vb * (u3 - u2)
			long += (at - was).Magnitude
			was = at
			table.insert(LINE, { at = at, s = long })
		end
	end
end
local function on(s: number): (Vector3, Vector3) -- место и куда идёт
	local n = #LINE
	local i = 1
	while i < n - 1 and LINE[i + 1].s < s do
		i += 1
	end
	local a, b = LINE[i], LINE[i + 1]
	local dir = (b.at - a.at).Unit
	local after = if i + 2 <= n then (LINE[i + 2].at - b.at).Unit else dir
	return a.at + dir * (s - a.s), dir:Lerp(after, clamp((s - a.s) / (b.s - a.s), 0, 1)).Unit
end
Flee.on = on
local function reach(x: number, z: number): number -- длина пути до точки
	local best, s = 1e9, 0
	for _, p in LINE do
		local far = (p.at - V3(x, 0, z)).Magnitude
		if far < best then
			best, s = far, p.s
		end
	end
	return s
end
local CURB, LAST = reach(23.5, -172.2), reach(Flee.MOUND.X, Flee.MOUND.Z)

---------------------------------------------------------------------------
-- Шаги
---------------------------------------------------------------------------
-- q: середина опоры, s: где она на пути, y: высота, slip: на сколько стопа проскользнула назад, wide: стопа в стороне от пути.
type Step = { q: number, s: number, y: number, slip: number, wide: number, a: number, b: number, side: number, at: Vector3, dir: Vector3 }
local STEPS: { Step } = {}
do
	local LIST: { { number } } = {
		{ -8.98, 0, 0, 0.6 }, { -8.8, 0, 0, 0.6 }, -- ещё упирается в рёв
		{ -8.62, 0.1, 1, 0.6 }, { -8.5, 0.4, 1.2, 0.7 }, { -8.38, 0.8, 1.3, 0.75 }, { -8.26, 1.4, 1.3, 0.65 }, { -8.14, 2.3, 1.1, 0.5 }, { -8, 4, 0.6, 0.4 }, -- буксует
		{ -7.82, 7, 0 }, { -7.62, 11.3, 0 }, { -7.41, 16.6, 0 }, { -7.2, 22.4, 0 }, { -6.99, 28.6, 0 }, { -6.78, 34.9, 0 }, { -6.57, 41.3, 0 }, { -6.36, 47.6, 0 }, { -6.15, 53.5, 0 },
		{ -5.97, 58, 0.5 }, { -5.83, 60.9, 0.3, 0.6 }, { -5.69, 63.6, 0, 0.55 }, { -5.53, 67.1, 0 }, { -5.34, 72, 0 },
	}
	-- Дальше до бортика и до сугроба шаги делят остаток поровну.
	for i, q in { -5.13, -4.91 } do
		table.insert(LIST, { q, 72 + (CURB - 72) * i / 2, 0 })
	end
	table.insert(LIST, { -4.7, CURB + (LAST - CURB) * 0.52, 0 })
	table.insert(LIST, { -4.49, LAST, 0 })
	for i, x in LIST do
		local at, dir = on(x[2])
		local v = if i > 1 and i < #LIST then (LIST[i + 1][2] - LIST[i - 1][2]) / (LIST[i + 1][1] - LIST[i - 1][1]) else 8
		local long = clamp(2.2 / max(v, 1), 0.075, 0.16)
		local side = if i % 2 == 0 then 1 else -1
		local y = if at.X > 25.2 then 0 elseif at.X > 21.8 then 1.2 else 0.4
		if i == #LIST then
			y, long = 1.25, 0.14
		end
		local spot = at + dir:Cross(Vector3.yAxis) * side * (x[4] or 0.36) + V3(0, y, 0)
		STEPS[i] = { q = x[1], s = x[2], y = y, slip = x[3], wide = x[4] or 0.36, a = x[1] - long * 0.45, b = x[1] + long * 0.55, side = side, at = spot, dir = dir }
	end
	STEPS[1].a = -20
end
Flee.steps = STEPS
local BODY, HIGH = {}, {}
for i, s in STEPS do
	BODY[i], HIGH[i] = { s.q, s.s + (if i < 3 then 0 else 0.25) }, { s.q, s.y }
end
local function near(q: number): (number, number) -- последний принявший вес шаг и доля пути до следующего
	local i = 1
	while i < #STEPS - 1 and STEPS[i + 1].q <= q do
		i += 1
	end
	return i, clamp((q - STEPS[i].q) / (STEPS[i + 1].q - STEPS[i].q), 0, 1)
end
local function speed(q: number): number
	return max(0, (track(BODY, q + 0.05) - track(BODY, q - 0.05)) / 0.1)
end
Flee.speed = speed

-- Насколько каждое дело сейчас идёт.
local function bell(q: number, a: number, b: number, c: number, d: number): number
	return ease((q - a) / (b - a)) * (1 - ease((q - c) / (d - c)))
end
local BACK = LAIR.Rotation * A(0, pi, 0) -- лицом к йети
local function yawOf(v: Vector3): number
	return math.atan2(-v.X, -v.Z)
end
-- Где таз и куда смотрит тело, без ног.
local function body(d: any, q: number): CFrame
	local at, dir = on(track(BODY, q))
	local i, u = near(q)
	local v = speed(q)
	local fast = clamp(v / 26, 0, 1)
	local gap = STEPS[i + 1].q - STEPS[i].q
	-- Полёт между опорами: выше всего посередине. На опоре таз проседает, вес чувствуется.
	local bob = min(0.52, G * gap * gap / 8 * 0.95 + 0.05) * sin(pi * u) ^ 1.3 * fast
	local slip, fall = bell(q, START, -8.5, -8.1, -7.7), bell(q, -6.06, -5.88, -5.78, -5.45)
	local grab, load = bell(q, -7.86, -7.64, -7.58, -7.36), bell(q, -4.7, -4.53, -4.49, JUMP)
	local y = track(HIGH, q) + d.stand - 0.2 + bob - 0.14 * fast * (1 - sin(pi * u)) - 0.3 * slip - 0.5 * fall - 0.45 * grab - 0.35 * load
	-- Разворот через левое плечо, потом лицом по пути.
	local from = yawOf(BACK.LookVector)
	local turn = ((yawOf(dir) - from) % (2 * pi)) * ease((q - START) / 0.62)
	local lead = STEPS[i].side
	local sway = (lead * (1 - u) - lead * u)
	local lean = 0.12 * slip * sin((q - START) * 21) + 0.055 * sway * fast + 0.16 * sin(pi * clamp((q + 6) / 0.5, 0, 1))
	local side = dir:Cross(Vector3.yAxis)
	return CF(at + V3(0, y, 0) + side * (0.1 * sway + 0.25 * slip * sin((q - START) * 13)))
		* A(0, from + turn - 0.14 * sway * fast, 0)
		* A(-(0.1 + 0.2 * fast + 0.28 * slip + 0.5 * fall + 0.22 * grab - 0.12 * load) + 0.05 * sin(2 * pi * u) * fast, 0, lean)
end

local function foot(d: any, j: number, q: number): (Vector3, Vector3) -- подошва и куда смотрит её верх
	local a = j
	while a + 2 <= #STEPS and STEPS[a + 2].a <= q do
		a += 2
	end
	local s = STEPS[a]
	local function stood(at: number): (Vector3, number, Vector3)
		local u = clamp((at - s.a) / (s.b - s.a), 0, 1)
		local heel = 0.95 * ease((u - 0.4) / 0.6)
		return s.at - s.dir * (s.slip * (u - 0.45)) + V3(0, 0.5 * sin(heel), 0) + s.dir * 0.12 * heel, heel, s.dir
	end
	local n = STEPS[a + 2]
	if q <= s.b or not n then
		local at, heel, dir = stood(q)
		return at, V3(0, cos(heel), 0) + dir * sin(heel)
	end
	-- В воздухе стопа меряется от таза: сначала пятка к ягодице, потом вынос коленом вперёд.
	local u = (q - s.b) / (n.a - s.b)
	local off = stood(s.b)
	local out, back, here = body(d, s.b), body(d, n.a), body(d, q)
	local from, to = off - out.Position, n.at - V3(0, 0, 0) + n.dir * (n.slip * 0.45) - back.Position
	local way = out.LookVector:Lerp(back.LookVector, u) * V3(1, 0, 1)
	way = if way.Magnitude > 0.01 then way.Unit else n.dir
	local high = clamp((to - from).Magnitude * 0.3, 0.35, 0.95)
	local at = here.Position + from:Lerp(to, ease(u)) + V3(0, high * sin(pi * u ^ 0.75), 0) + way * (0.45 * sin(pi * clamp(u * 1.7 - 0.7, 0, 1)) - 0.25 * sin(pi * clamp(u * 1.6, 0, 1)))
	local heel = 0.95 * (1 - ease(u / 0.75)) + 0.35 * sin(pi * clamp(u * 1.5, 0, 1)) - 0.3 * sin(pi * clamp((u - 0.5) * 2, 0, 1))
	return at, V3(0, cos(heel), 0) + way * sin(heel)
end

---------------------------------------------------------------------------
-- Тело
---------------------------------------------------------------------------
local RUN = flat({ hip = { 0.4, 0.4 }, knee = { 0.8, 0.8 }, arm = { 0.6, 1.2 }, folds = { 1.4, 0.7 }, wide = { 0.35, 0.3 }, lean = 0.16, neck = 0.3 })
local GAPE = flat({ hip = { 0.4, 0.4 }, knee = { 0.8, 0.8 }, arm = { 1, 1.2 }, folds = { 1.2, 0.7 }, wide = { 0.6, 0.3 }, lean = 0.06, neck = 0.2, turn = 1.15, twist = 0.6 }) -- оглянулся через левое плечо
local TUMBLE = flat({ hip = { 0.6, 0.6 }, knee = { 1, 1 }, arm = { 1.9, 1.3 }, folds = { 0.3, 0.6 }, wide = { 0.9, 0.3 }, lean = 0.34, neck = 0.7 })
Flee.UNDER = CF(0.62, -1.3, -1.85) * A(-0.12, -0.15, -0.14) -- яйцо под правой мышкой: левая сторона открыта камере
local UNDER = Flee.UNDER
local HOLD = CF(0.25, -1.75, -1.85) * A(-0.12, 0, 0.1) -- так он его нёс из пещеры

-- Где лежит сдутая шапка и когда он её подхватил.
Flee.SNATCH, Flee.WORN = -7.62, -7.24
do
	local at, dir = on(11.6)
	Flee.HAT = CF(at - dir:Cross(Vector3.yAxis) * 1.7 + V3(0, 0.55, 0)) * A(0.25, 2, 0.1)
end

export type Out = { root: CFrame, shape: any, holds: any, egg: CFrame, wind: Vector3, flap: number, hat: number? }
-- q от START до JUMP.
function Flee.run(d: any, r: number, q: number): Out
	local root = body(d, q)
	local i, u = near(q)
	local v = speed(q)
	local fast = clamp(v / 26, 0, 1)
	local beat = STEPS[i].side * cos(pi * u) -- 1: опора справа, -1: слева
	local look, fall = bell(q, -6.62, -6.36, -5.99, -5.84), bell(q, -6.04, -5.86, -5.76, -5.46)
	local slip = bell(q, START - 0.1, -8.55, -8.05, -7.8)
	local shape = mix(mix(RUN, GAPE, look), TUMBLE, fall)
	shape[14] += 0.3 * beat * fast * (1 - look) -- плечи против таза
	shape[13] += 0.5 * sin((q - START) * 9) * slip -- озирается
	shape[11] += 0.05 * cos(2 * pi * u) * fast
	shape[12] -= 0.06 * cos(2 * pi * u - 0.6) * fast
	local holds: any = {}
	for j, name in { "LF", "RF" } do
		local at, up = foot(d, j, q)
		holds[name] = { at, up, root:VectorToWorldSpace(V3((if j == 1 then -1 else 1) * 0.22, 0.25, -1)), nil, true }
	end
	-- Яйцо тяжёлое: отстаёт от тела на долю шага.
	local late = sin(2 * pi * (u - 0.2)) * fast
	local arm = ease((q - START) / 0.4)
	local egg = root * HOLD:Lerp(UNDER, arm) * CF(0, 0.1 * late + 0.25 * fall, -0.2 * fall) * A(0.05 * late, 0, 0.06 * beat * fast)
	-- Споткнулся: яйцо подскочило вперёд, выше колен, рисунком туда же, куда и на бегу. Поймал обеими руками и прижал подбородком.
	local lose, chin = bell(q, -5.98, -5.82, -5.78, -5.6), bell(q, -5.72, -5.52, -5.28, -4.98)
	egg = egg:Lerp(root * CF(0.35, 0.35 + 0.35 * sin(pi * clamp((q + 5.98) / 0.36, 0, 1)), -2.75) * A(0.3, -0.15, -0.2), lose):Lerp(root * CF(0.05, -0.85, -1.85) * A(-0.2, 0, 0.06 * beat), chin)
	shape[12] -= 0.55 * chin
	shape[11] += 0.08 * chin
	holds.RH = { egg * V3(r * 0.9, 1.15, 0.2) }
	-- Левая: колесом на льду, потом машет в такт бегу, хватает шапку, ловит равновесие.
	local a = (q - START) * 19
	local wheel = root * V3(-1.7 - 0.3 * sin(a), 0.9 + 1.5 * sin(a), 1.5 * cos(a) - 0.3)
	local swing = root * V3(-1.35 + 0.25 * beat, -0.45 + 0.55 * math.abs(beat) + 0.25 * beat, -0.35 - 1.25 * beat)
	local hand = swing:Lerp(wheel, slip)
	hand = hand:Lerp(root * V3(-2.1, 1.5 + 0.5 * sin(q * 30), 0.3), look * 0.7)
	hand = hand:Lerp(root * V3(-1.7, 0.6, -1.9), fall)
	hand = hand:Lerp(Flee.HAT.Position + V3(0, 0.2, 0), bell(q, -7.86, Flee.SNATCH, Flee.SNATCH + 0.02, -7.45))
	hand = hand:Lerp(root * V3(-0.55, 2.7, -0.25), bell(q, -7.56, -7.36, Flee.WORN, -7.05))
	hand = (egg * V3(-r, 1.35, 0.25)):Lerp(hand, ease((q - START) / 0.22))
	hand = hand:Lerp(egg * V3(-r, 1.1, 0.2), max(chin, 0.6 * lose))
	local shoulder = root * V3(-1.1, 0.75, 0)
	local far = hand - shoulder
	holds.LH = { shoulder + far.Unit * clamp(far.Magnitude, 1, 1.95), nil, root:VectorToWorldSpace(V3(-0.7, -0.6, 0.9)) }
	-- Последний шаг: обе руки несут яйцо вперёд, под прыжок.
	local both = ease((q + 4.72) / 0.24)
	if both > 0 then
		egg = egg:Lerp(root * Flee.AHEAD, both)
		holds.LH[1] = (holds.LH[1] :: Vector3):Lerp(egg * V3(-r, 1.25, 0.2), both)
		holds.RH[1] = egg * V3(r * 0.9, 1.15, 0.2)
	end
	return { root = root, shape = shape, holds = holds, egg = egg, wind = -root.LookVector, flap = clamp(v / 20, 0.12, 1) }
end

---------------------------------------------------------------------------
-- Прыжок и посадка животом
---------------------------------------------------------------------------
Flee.AHEAD = CF(0, -0.5, -1.95) * A(-0.35, 0, 0) -- яйцо выставлено вперёд
local DIVE = flat({ hip = { -0.1, 0.25 }, knee = { 0.5, 1.1 }, arm = { 2, 2 }, folds = { 0.2, 0.2 }, wide = { 0.3, 0.3 }, lean = -0.1, neck = 0.75 })
Flee.DIVE = DIVE
-- q от JUMP до TO. land: где тело в миг удара о сани.
function Flee.dive(d: any, r: number, q: number, land: CFrame): Out
	local t, all = q - JUMP, TO - JUMP
	local u = t / all
	local from = body(d, JUMP)
	local v = (land.Position - from.Position) / all + V3(0, G / 2 * all, 0)
	local p = from.Position + v * t - V3(0, G / 2 * t * t, 0)
	local root = CF(p) * from.Rotation:Lerp(land.Rotation, ease(u / 0.5)) * A(-0.18 * sin(pi * u), 0, 0.14 * sin(pi * u)) -- сразу ложится на воздух
	local was = Flee.run(d, r, JUMP)
	local shape = mix(was.shape, DIVE, ease(u / 0.35))
	shape[1] += 0.3 * sin(t * 17) * sin(pi * u) -- ноги машут врозь
	shape[2] -= 0.3 * sin(t * 17) * sin(pi * u)
	shape[3] += 0.4 * sin(t * 17 + 1.2) * sin(pi * u)
	shape[4] -= 0.4 * sin(t * 17 + 1.2) * sin(pi * u)
	local holds: any = {}
	for _, name in { "LF", "RF" } do -- толчковая отрывается последней
		local rel = from:PointToObjectSpace((was.holds[name] :: any)[1])
		holds[name] = { root * rel, root:VectorToWorldSpace(from:VectorToObjectSpace(was.holds[name][2])), nil, 1 - ease(u / 0.35), true }
	end
	local egg = root * Flee.AHEAD
	holds.LH, holds.RH = { egg * V3(-r, 1.25, 0.2) }, { egg * V3(r * 0.9, 1.15, 0.2) }
	return { root = root, shape = shape, holds = holds, egg = egg, wind = -v.Unit, flap = 1 }
end
Flee.LAID = V3(-1.15, 0, 0) -- как лежит в миг удара: наклон вперёд

return Flee
