--!strict
-- Начало игры: кража. Позы йети и игрока от трёх чисел: сколько прошёл на цыпочках (s), на какой секунде подмены (w), насколько обернулся с улыбкой (l).
-- Те же функции читает отмотка, поэтому кража и её обратный ход совпадают.
local Rig = require(script.Parent.Rig)
local Kit = require(script.Parent.IntroKit)
local Den = require(script.Parent.IntroDen)

local Heist = {}
local V3, CF, A = Vector3.new, CFrame.new, CFrame.Angles
local sin, pi, clamp, floor = math.sin, math.pi, math.clamp, math.floor
local ease, track, palm, flat, mix = Kit.ease, Kit.track, Kit.palm, Kit.flat, Kit.mix
local LAIR, BED = Den.LAIR, Den.BED

-- h: что сейчас в сцене. b: часы дыхания, calm: дышит ли, frost: снег на игроке, thaw: секунды с тех пор, как стряхнул его, stir: шевеление, still: замер и ловит равновесие, face: повернулся к выходу, hush: палец к губам, slide: снесло по льду, ready: сколько стоит у лапы, out: уходит
export type State = { s: number, w: number, l: number, b: number, calm: number, frost: number?, thaw: number?, stir: { kind: number, e: number }?, still: number?, face: number?, hush: number?, slide: number?, ready: number?, out: boolean? }

---------------------------------------------------------------------------
-- Йети спит
---------------------------------------------------------------------------
local PAW = palm(V3(-6.4, 1.3, -11.4), V3(0.2, 0.9, -0.3), V3(1, 0.1, 0.35))
local HOLD_G = { 0.75, 0.75, 0.75, 0.75, 0.8 }
Heist.SLEEP = {
	p = V3(0, -3.9, 0), r = V3(-0.36, 0, 0), chest = V3(-0.05, 0, 0), neck = V3(0.27, -0.05, -0.12), head = V3(0.27, -0.12, -0.2), jaw = 0,
	HL = PAW, HR = CF(8.6, 1.5, -9.5) * A(0, 0.35, -0.2), gL = HOLD_G, gR = { 0.5, 0.55, 0.5, 0.45, 0.4 }, eL = V3(-1, 0.1, 0.4), eR = V3(1, -0.2, 0.5),
	FL = CF(-5, 1.3, 2) * A(0, 0.5, 0), FR = CF(5.4, 1.3, 1) * A(0, -0.6, 0), lid = { 1, 1 }, brow = { -0.5, -0.5 }, beard = V3(0.3, 0, 0), cape = V3(0, 0, 0),
} :: Kit.Pose
local SLEEP = Heist.SLEEP
local NEST = CF(-6.1, 1.62, -11.82) * A(0, pi + 0.3, 0.12) -- яйцо в лапе, в мерках йети
function Heist.nest(K: number): CFrame
	return BED * CF(NEST.Position * K) * NEST.Rotation
end
function Heist.breathe(pose: Kit.Pose, b: number, calm: number): Kit.Pose
	local u, v = sin(b * 2 * pi / 3.4) * calm, sin(b * 2 * pi / 3.4 - 0.5) * calm
	return Kit.with(pose, {
		p = pose.p + V3(0, 0.28 * u, 0), chest = pose.chest + V3(0.045 * u, 0, 0), neck = pose.neck + V3(-0.03 * v, 0, 0.01 * v), head = pose.head + V3(0.015 * v, 0, 0),
		jaw = pose.jaw + 0.05 * math.max(0, v), cape = pose.cape + V3(0.06 * v, 0, 0.03 * v), beard = pose.beard + V3(0.05 * v, 0, 0),
	})
end
local breathe = Heist.breathe

-- Три шевеления, e: секунды от первого признака. До TELL он только собирается, до CALM смотрит в щёлку.
Heist.TELL, Heist.CALM, Heist.STIR = 0.7, 1.25, 1.75
local TELL, CALM, STIR = Heist.TELL, Heist.CALM, Heist.STIR
local function bell(e: number, a: number, b: number, c: number, d: number): number
	return ease((e - a) / (b - a)) * (1 - ease((e - c) / (d - c)))
end
local function stirred(p: Kit.Pose, kind: number, e: number): Kit.Pose
	local tell, look = bell(e, 0, 0.45, TELL, TELL + 0.3), bell(e, TELL - 0.12, TELL + 0.1, CALM, STIR - 0.1)
	local out = { lid = { 1 - 0.55 * look, 1 }, brow = { -0.5 + 1.3 * look, -0.5 + 0.4 * tell } } :: any
	if kind == 1 then -- морщит нос: храп сорвался, морда вздрагивает и чихает
		local itch = sin(e * 24) * bell(e, 0.02, 0.14, 0.5, 0.66)
		local up, sneeze = bell(e, 0.12, 0.6, TELL - 0.1, TELL), bell(e, TELL - 0.1, TELL, TELL + 0.06, TELL + 0.4)
		out.brow = { -0.5 + 1.2 * math.max(0, itch) + 1.3 * look, -0.5 + 1.2 * math.max(0, -itch) }
		out.head = p.head + V3(0.24 * up - 0.3 * sneeze, 0.06 * itch, 0.13 * itch + 0.06 * look)
		out.neck = p.neck + V3(0.14 * up - 0.08 * sneeze, 0, 0.04 * itch)
		out.jaw = p.jaw + 0.38 * up + 0.12 * sneeze
		out.beard = p.beard + V3(0.5 * sneeze, 0, 0.3 * itch)
		out.cape = p.cape + V3(-0.25 * sneeze, 0, 0)
	elseif kind == 2 then -- набирает воздуха и отряхивается, как пёс: с гривы летит иней
		local up, wag = bell(e, 0, 0.5, TELL - 0.08, TELL + 0.05), bell(e, TELL - 0.05, TELL + 0.08, TELL + 0.3, TELL + 0.6)
		local w = sin((e - TELL) * 30)
		out.p = p.p + V3(0, 0.5 * up, 0)
		out.chest = p.chest + V3(-0.12 * up, 0, 0.05 * wag * sin((e - TELL) * 30 + 1))
		out.neck = p.neck + V3(0.12 * up, 0.08 * wag * w, 0.12 * wag * w)
		out.head = p.head + V3(0.12 * up, 0.12 * wag * sin((e - TELL) * 30 - 0.7), 0.24 * wag * sin((e - TELL) * 30 - 0.7) - 0.16 * up)
		out.jaw = p.jaw + 0.12 * up + 0.1 * wag
		out.beard = p.beard + V3(0, 0, 0.6 * wag * sin((e - TELL) * 30 - 1.6))
		out.cape = p.cape + V3(0.3 * up, 0, 0.35 * wag * sin((e - TELL) * 30 - 1.4))
	else -- тянется во сне: правая лапа перебирает пальцами и проходит у игрока над головой
		local drum = bell(e, 0, 0.12, TELL - 0.1, TELL + 0.2)
		local go = bell(e, 0.3, TELL + 0.35, CALM - 0.1, STIR)
		local over = palm(V3(-4.6, 4.9, -14.6), V3(0.05, -1, -0.1), V3(-1, -0.05, -0.3))
		out.HR = p.HR:Lerp(over, go) + V3(0, 2.6 * sin(pi * go) + 0.35 * drum * (1 - go), 0)
		local g = {}
		for i = 1, 4 do
			g[i] = 0.5 - 0.32 * drum * math.max(0, sin(e * 17 - i * 0.9)) - 0.38 * go
		end
		g[5] = 0.4
		out.gR = g
		out.chest = p.chest + V3(0.04 * go, 0.22 * go, 0.03 * go)
		out.neck = p.neck + V3(0.05 * look, 0, 0)
	end
	return Kit.with(p, out)
end

---------------------------------------------------------------------------
-- Подмена, секунды w
---------------------------------------------------------------------------
local BEND, GRIP, POP, KICK, CATCH, HOME = 0.4, 1.05, 1.95, 3.3, 3.75, 5.7
-- Снаружи часы короче: упор на натянутом яйце стоит на месте, и CUT секунд из него вырезано. HOLD: до вырезки и после поза одна.
local CUT, HOLD_AT = 0.45, 1.35
local function inside(w: number): number
	return if w > HOLD_AT then w + CUT else w
end
Heist.SWAP, Heist.POP, Heist.CATCH = HOME - CUT, POP - CUT, CATCH - CUT
Heist.OUT = 4.45 - CUT -- йети ещё трётся о ком, а игрок уже уходит
local DOWN = { 0.8, 0.85, 0.85, 0.8, 0.9 }
local OFFER = V3(-5.8, 0.95, -11.5) -- куда подставил ладонь
local PAWS: { Kit.Key } = {
	{ 0, { HL = PAW, gL = HOLD_G } },
	{ BEND, { HL = PAW, gL = HOLD_G } },
	{ GRIP - 0.1, { HL = PAW, gL = { 0.75, 0.75, 0.75, 0.75, 2 } } },
	{ HOLD_AT, { HL = PAW * CF(0, 0.1, -0.2), gL = { 0.6, 0.6, 0.6, 0.62, 2 } } },
	{ POP - 0.1, { HL = PAW * CF(0, 0.1, -0.2), gL = { 0.6, 0.6, 0.6, 0.62, 2 } } },
	{ POP + 0.22, { HL = palm(V3(-6.4, 1.5, -10.5), V3(0.2, 0.8, -0.55), V3(1, 0.1, 0.15)), gL = { 0.35, 0.32, 0.36, 0.4, 1.7 } } },
	{ POP + 0.5, { HL = palm(V3(-6.6, 2.6, -10.2), V3(0.35, 0, -1), V3(0.9, 0.5, 0.3)), gL = { 0.9, 0.95, 0.95, 0.9, 1 } } },
	{ 2.72, { HL = palm(V3(-4, 2.6, -10.5), V3(0.1, -1, -0.1), V3(0.5, 0, -1)), gL = { 0.35, 0.3, 0.3, 0.35, 0.4 } } }, -- ищет яйцо: хлопает по снегу
	{ 2.9, { HL = palm(V3(-3.9, 1.2, -10.8), V3(0, -1, 0), V3(0.5, 0, -1)), gL = { 0.2, 0.15, 0.15, 0.2, 0.3 } } },
	{ 3.05, { HL = palm(V3(-4.2, 1.9, -10.8), V3(0.1, -1, 0), V3(0.6, 0, -1)), gL = { 0.5, 0.5, 0.5, 0.5, 0.5 } } },
	{ 3.24, { HL = palm(V3(-5, 2.3, -10.8), V3(0.2, -0.05, -1), V3(0.9, 0.35, 0)), gL = { 0.4, 0.4, 0.4, 0.4, 0.5 } } }, -- переворачивает ребром
	{ 3.42, { HL = palm(V3(-5.6, 1.35, -11.1), V3(0, 1, -0.15), V3(1, 0.1, 0.2)), gL = { 0.25, 0.25, 0.25, 0.25, 0.8 } } }, -- ладонь вверх: дай
	{ 3.58, { HL = palm(OFFER, V3(0, 1, -0.12), V3(1, 0.1, 0.3)), gL = { 0.5, 0.55, 0.6, 0.6, 0.9 } } },
	{ CATCH - 0.03, { HL = palm(OFFER, V3(0, 1, -0.12), V3(1, 0.1, 0.3)), gL = { 0.3, 0.3, 0.3, 0.3, 0.9 } } },
	{ CATCH + 0.12, { HL = palm(OFFER - V3(0, 0.18, 0), V3(0, 1, -0.12), V3(1, 0.1, 0.3)), gL = { 0.35, 0.35, 0.35, 0.35, 0.9 } } }, -- просела под комом
	{ CATCH + 0.42, { HL = palm(OFFER, V3(0, 1, -0.12), V3(1, 0.1, 0.3)), gL = HOLD_G } },
	{ CATCH + 0.72, { HL = palm(V3(-5.6, 2.9, -11.5), V3(0.1, 0.9, -0.4), V3(0.95, 0.3, 0)), gL = HOLD_G } }, -- поднёс к морде
	{ 4.75, { HL = palm(V3(-4.9, 3.4, -11.6), V3(0.5, 0.55, 0.3), V3(0.9, 0.25, 0.1)), gL = HOLD_G } }, -- к щеке
	{ 5.2, { HL = palm(V3(-5.2, 3.1, -11.5), V3(0.4, 0.7, 0.3), V3(0.95, 0.2, 0.2)), gL = HOLD_G } },
	{ HOME, { HL = PAW, gL = HOLD_G } },
}
local FACE: { Kit.Key } = {
	{ 0, { neck = SLEEP.neck, head = SLEEP.head, jaw = 0, brow = { -0.5, -0.5 } } },
	{ POP, { neck = SLEEP.neck, head = SLEEP.head, jaw = 0, brow = { -0.5, -0.5 } } },
	{ POP + 0.3, { neck = V3(0.3, -0.05, -0.08), head = V3(0.32, -0.1, -0.12), jaw = 0.12, brow = { 0.6, 0.3 } } },
	{ 2.95, { neck = V3(0.32, 0, -0.08), head = V3(0.34, 0.03, -0.14), jaw = 0.05, brow = { 0.7, 0.5 } } },
	{ KICK, { neck = V3(0.31, 0.02, -0.1), head = V3(0.32, 0.06, -0.18), jaw = 0.1, brow = { 0.6, 0.3 } } },
	{ CATCH + 0.3, { neck = V3(0.3, 0.02, -0.1), head = V3(0.3, 0.06, -0.2), jaw = 0.1, brow = { -0.2, -0.2 } } },
	{ 4.85, { neck = V3(0.24, 0.06, -0.14), head = V3(0.2, 0.12, -0.32), jaw = 0.02, brow = { -0.9, -0.9 } } },
	{ 5.1, { neck = V3(0.27, 0, -0.1), head = V3(0.26, 0, -0.18), jaw = 0.16, brow = { -1, -1 } } }, -- вздыхает
	{ 5.38, { neck = V3(0.25, 0.04, -0.14), head = V3(0.22, 0.06, -0.3), jaw = 0.12, brow = { -0.8, -0.8 } } },
	{ HOME, { neck = SLEEP.neck, head = SLEEP.head, jaw = 0, brow = { -0.5, -0.5 } } },
}
function Heist.yeti(h: State): Kit.Pose
	local p = SLEEP
	local w = inside(h.w)
	if w > 0 and w < HOME then
		p = Kit.with(p, Kit.with(Kit.pose(PAWS, w), Kit.pose(FACE, w)))
	end
	p = breathe(p, h.b, h.calm)
	if h.stir then
		p = stirred(p, h.stir.kind, h.stir.e)
	end
	return p
end

---------------------------------------------------------------------------
-- Игрок
---------------------------------------------------------------------------
local DOOR = V3(-12.6, 0, 7.6)
local WAY = V3(-11.5, 0, 21) - DOOR
Heist.NEAR = WAY.Magnitude - 1.5 -- дошёл до лапы
Heist.POPPED = Heist.NEAR - 1.7 -- сюда отлетел с яйцом
Heist.STEAL = 1.5 -- отсюда машет проснувшемуся
function Heist.line(s: number): CFrame
	local at = DOOR + WAY.Unit * s
	return LAIR * CFrame.lookAt(at, at + WAY)
end
local SPOT = Heist.line(Heist.POPPED) -- здесь стоит с яйцом, всё про ком в мерках от этого места
Heist.DRIFT = SPOT * CF(3.2, 0, -0.9) -- сугроб у фонаря, под правой рукой
Heist.BALL = 2.9
-- Середина кома и его размер: провёл ладонью по гребню сугроба, поднял, отдал в лапу.
local DIG, FREE = 2.68, CATCH + 0.22
local SCOOP: { { any } } = {
	{ DIG, V3(2.7, 1.9, -0.3), 0.2 }, { 2.9, V3(2.6, 2, -1.1), 0.5 }, { 3.12, V3(2.3, 2.4, -2), 0.88 }, { 3.36, V3(1.6, 3.3, -2.8), 1 }, { 3.6, V3(0.1, 3.75, -4.3), 1 }, { CATCH, V3(-0.3, 3.2, -5.3), 1 }, { 9, V3(-0.3, 3.2, -5.3), 1 },
}
local function scoop(w: number): (Vector3, number)
	for i = #SCOOP - 1, 1, -1 do
		local a, b = SCOOP[i], SCOOP[i + 1]
		if w >= a[1] or i == 1 then
			local u = clamp((w - a[1]) / (b[1] - a[1]), 0, 1)
			return SPOT * (a[2] :: Vector3):Lerp(b[2], u), a[3] + (b[3] - a[3]) * u
		end
	end
	return SPOT.Position, 1
end
local function round(at: CFrame, grow: number): CFrame -- у модели середина выше точки, за которую ставят
	return at * CF(0, -0.147 * Heist.BALL * grow, 0)
end
function Heist.snug(K: number): CFrame -- ком в лапе на месте яйца
	return round(Heist.nest(K) * CF(0, 1.3, 0), 1)
end
local HOLD = CF(0.25, -1.75, -1.85) * A(-0.12, 0, 0.1)
local UNDER = CF(-1.25, -1.6, -1.45) * A(-0.12, 0, 0.2) -- под левой рукой
Heist.HOLD = HOLD
function Heist.grips(egg: CFrame, r: number): (Vector3, Vector3)
	return egg * V3(-r, 1.35, 0.25), egg * V3(r * 0.92, 1.05, 0.35)
end

local SNEAK = flat({ hip = { 0.4, 0.4 }, knee = { 0.7, 0.7 }, arm = { 1.15, 1.15 }, folds = { 1.35, 1.35 }, wide = { 0.3, 0.3 }, lean = 0.38, neck = 0.28 })
local REACH = flat({ hip = { 0.5, 0.3 }, knee = { 0.8, 0.6 }, arm = { 1.5, 1.5 }, folds = { 0.3, 0.3 }, wide = { 0.2, 0.2 }, lean = 0.95, neck = 0.1 })
local PULL = flat({ hip = { 1.2, 0.4 }, knee = { 0.9, 0.5 }, arm = { 1.5, 1.5 }, folds = { 0.15, 0.15 }, wide = { 0.2, 0.2 }, lean = -0.22, neck = 0.35 })
local CARRY = flat({ hip = { 0.3, 0.3 }, knee = { 0.5, 0.5 }, arm = { 1.1, 1.1 }, folds = { 0.8, 0.8 }, wide = { 0.35, 0.35 }, lean = -0.12, neck = 0.12 })
local SHY = flat({ hip = { 0.5, 0.2 }, knee = { 0.7, 0.4 }, arm = { 1.1, 1.1 }, folds = { 0.85, 0.85 }, wide = { 0.3, 0.3 }, lean = -0.42, neck = -0.1 })
local SMILE = flat({ hip = { 0.3, 0.25 }, knee = { 0.45, 0.4 }, arm = { 1.1, 1.1 }, folds = { 0.8, 0.8 }, wide = { 0.35, 0.35 }, lean = -0.05, neck = 0.02, turn = 0.75, twist = 0.35 })
local STIFF = flat({ hip = { 0.05, 0 }, knee = { 0.05, 0.05 }, arm = { 0.1, 0.1 }, folds = { 0.1, 0.1 }, wide = { 1.45, 1.45 }, lean = 0, neck = 0 })
Heist.CARRY, Heist.STIFF = CARRY, STIFF

-- Стопы: каждая стоит на своём следу, пока тело не уйдёт, перекатывается на носок, потом высоко, по-воровски, переносится. Второе число: насколько поднята пятка.
local STEP, DUTY = 2.6, 0.54
local function foot(s: number, off: number, side: number, high: number, wide: number, roll: number): (Vector3, number)
	local f = s / STEP - off
	local k = floor(f)
	f -= k
	local spot, lift, heel = (k + off + DUTY / 2) * STEP, 0, roll * ease((f / DUTY - 0.55) / 0.45)
	if f > DUTY then
		local u = (f - DUTY) / (1 - DUTY)
		spot += STEP * ease(u)
		lift = high * sin(pi * ease(u) ^ 0.8)
		heel = roll * (1 - ease(u / 0.6))
	end
	return Heist.line(spot) * V3(side * wide, lift + 0.62 * sin(heel), 0), heel
end
local TURN = 1.75 -- на столько оборачивается
export type Hero = { root: CFrame, shape: any, holds: any, egg: CFrame, ball: CFrame, grow: number, touch: { Vector3 }? }
function Heist.hero(h: State, d: any, r: number, yeti: Rig.Rig): Hero
	local K, w = yeti.scale, inside(h.w)
	local near, popped = Heist.NEAR, Heist.POPPED
	-- Отлетел назад с яйцом: два быстрых шага.
	local s = if w > 0 and w < HOME and not h.out then near + (popped - near) * ease((w - POP + 0.03) / 1.4) else h.s
	local still = h.still or 0
	local face, slide = h.face or 0, V3(0, 0, h.slide or 0)
	local at = Heist.line(s) * CF(slide) * A(0, TURN * ease(face), 0)
	local sneaky = s / STEP * 2 * pi
	local bob = 0.09 * sin(2 * sneaky) - (if not d.knees then 0.2 elseif w > POP then 0.06 else 0.24) -- на полусогнутых: прямое колено щёлкало бы
	local tug = 0 -- сколько яйцо поддалось
	if w > GRIP and w < POP then
		tug = 0.4 * bell(w, GRIP + 0.06, GRIP + 0.29, GRIP + 0.76, GRIP + 0.92) + 0.25 * ease((w - POP + 0.1) / 0.1)
	end
	local grab, brace = ease((w - 0.05) / 0.35) * (1 - ease((w - POP) / 0.3)), ease((w - GRIP) / 0.3) * (1 - ease((w - POP) / 0.6))
	local back = ease((w - 0.08) / 0.4) * (1 - ease((w - POP) / 0.9)) -- правая нога шагнула назад, подальше от большого пальца лапы
	local loaded = w > POP
	local shape = SNEAK
	if w > 0 then
		shape = mix(shape, REACH, ease(w / BEND))
		shape = mix(shape, PULL, ease((w - GRIP + 0.05) / 0.3))
		shape = mix(shape, SHY, ease((w - POP - 0.1) / 0.5))
		shape = mix(shape, CARRY, ease((w - 2.9) / 0.35))
	end
	if h.l > 0 then
		shape = mix(shape, SMILE, ease(h.l))
	end
	local calm = sin(h.b * 2 * pi / 1.9)
	shape = table.clone(shape)
	-- Косится на морду: она слева. У самого носа лапа, тут глаза на неё.
	local glance = ((0.55 * ease(sin(h.b * 1.1) * 2) + 0.35 * still) * (1 - ease(w / 0.5)) + 0.9 * bell(w, 0.6, 0.85, 1.12, 1.34) + bell(w, 3.95, 4.2, 5.4, 5.7)) * (1 - (h.face or 0))
	shape[13] += 1.05 * glance
	shape[14] += 0.4 * glance
	shape[13] -= 0.7 * bell(w, 2.1, 2.4, 2.95, 3.3) + 0.55 * bell(w, 3.1, 3.45, 3.95, 4.3)
	shape[11] += 0.02 * calm + 0.05 * sin(sneaky) * (if loaded then 0.4 else 1)
	shape[13] += 0.12 * sin(sneaky * 0.5)
	shape[9] += 0.16 * sin(h.b * 7) * still -- замер на одной ноге и ловит равновесие
	shape[10] += 0.16 * sin(h.b * 7 + 1.9) * still
	local root = at * CF(0.8 * grab, d.stand + bob + 0.03 * calm - (if loaded then 0 else 0.1 * grab * (1 - 0.1 * brace)) + 0.1 * bell(w, POP, POP + 0.15, POP + 0.6, POP + 0.85), -0.35 * grab - tug) * A(-0.12 * grab + 0.3 * brace, 0, 0.05 * sin(sneaky) + 0.035 * sin(h.b * 7) * still)
	-- Черпает из сугроба, потом тянется к лапе.
	local dig, give = bell(w, 2.3, 2.85, 3, 3.45), bell(w, 3.25, 3.7, FREE, FREE + 0.35)
	root *= CF(0.6 * dig, -(if d.knees then 0.22 else 0.12) * dig, -1.3 * give) * A(0, -0.4 * dig, -0.25 * dig)
	shape[11] += 0.55 * dig + 0.3 * give
	shape[12] += 0.25 * dig
	shape[14] -= 0.3 * dig
	-- Ждёт нажатия: примеряется к пальцу, отдёргивает руки, переступает.
	local ready = h.ready or 0
	local on = math.min(ready, 1) * (1 - ease(w / 0.3))
	local try = ease(on) * (0.5 - 0.5 * math.cos(ready * 2 * pi / 1.5))
	if ready > 0 then
		local sway = sin(ready * 2 * pi / 1.1) * on
		root *= CF(0.16 * sway, -0.12 * math.abs(sway) - 0.15 * try, -0.25 * try) * A(-0.1 * try, 0, 0.05 * sway)
		shape[13] += 0.9 * ease(sin(ready * 2 * pi / 1.5 + 2.6)) * on - 0.25 * try
	end
	local frost = h.frost or 0
	if frost > 0 then
		shape = mix(shape, STIFF, ease(frost))
	end
	-- Яйцо: в лапе, потом в руках.
	local nest = Heist.nest(K)
	local egg = nest + at.LookVector * -tug
	if loaded then
		egg = egg:Lerp(root * HOLD:Lerp(UNDER, bell(w, 2.15, 2.5, FREE + 0.15, FREE + 0.55)), ease((w - POP) / 0.35))
	end
	local holds: any, touch: { Vector3 }? = {}, nil
	local splay = ease(w / 0.4) * (1 - ease((w - 2.7) / 0.5)) -- тянет, расставив колени: в упоре нога иначе выворачивается
	for i, name in { "LF", "RF" } do
		local side, wide = if i == 1 then -1 else 1, if d.knees then 0.55 else 0.5
		local spot, heel = foot(s, (i - 1) * 0.5, side, if loaded then 0.32 else 0.85, wide, 0.5 * (1 - still))
		if face > 0 then -- переступает: сперва одна нога, потом другая
			local u = clamp(face * 2 - (i - 1), 0, 1)
			spot = spot:Lerp(Heist.line(s) * A(0, TURN * ease(u), 0) * V3(side * wide, 0, 0), ease(u * 3)) + V3(0, 0.36 * sin(pi * ease(u)), 0)
			heel *= 1 - ease(u * 3)
		end
		if ready > 0 then
			spot += V3(0, 0.4 * math.max(0, sin(ready * 2 * pi / 1.1 + i * pi) - 0.25) * on, 0)
		end
		if not d.knees then -- прямая нога стоит на ребре подошвы, а не уходит им в снег
			spot += V3(0, 0.24 * math.abs((spot - Heist.line(s).Position):Dot(at.LookVector)), 0)
		end
		holds[name] = { spot + at.Rotation * slide, (V3(0, math.cos(heel), 0) + at.LookVector * sin(heel)).Unit, V3(side * (0.35 + 0.6 * splay), 0.1, -1) }
	end
	-- Руки, пока ждёт нажатия: тянутся к пальцу и отдёргиваются.
	local tip0 = Kit.on(yeti, "FingersTL2", V3(0, 0.1, -0.3)).Position + V3(0, 0.85, 0) - at.LookVector * 0.75
	local restL = (root * V3(-1, 0.3, -1.3)):Lerp(tip0 - at.RightVector * 0.5, 0.72 * try)
	local restR = (root * V3(1, 0.3, -1.3)):Lerp(tip0 + at.RightVector * 0.5, 0.72 * try)
	local held = math.min(ready * 2, 1)
	if ready > 0 and w <= 0 then
		holds.LH, holds.RH = { restL, nil, nil, held }, { restR, nil, nil, held }
	elseif w > 0 then
		local a: any, b: any = Heist.grips(egg * CF(0, 0.6 * (1 - ease((w - POP) / 0.35)), 0), r)
		b = b:Lerp(egg * V3(r * 0.95, 2.05, 0.5), 1 - ease((w - POP) / 0.35)) -- выше края ладони
		if w < GRIP + 0.1 then -- сначала палец
			local tip = Kit.on(yeti, "FingersTL2", V3(0, 0.1, -0.3)).Position + V3(0, 0.85, 0) - at.LookVector * 0.75
			local side = at.RightVector * 0.5
			local go = ease((w - GRIP + 0.4) / 0.5)
			a, b = (tip - side * 1.4):Lerp(a, go), (tip + side * 1.4):Lerp(b, go) + (V3(0, 0.3, 0) - at.LookVector * 0.15) * sin(pi * go) -- поверх края ладони
		else
			touch = { a, b }
		end
		local free = bell(w, 2.28, DIG, FREE, FREE + 0.4)
		if free > 0 then -- правая ведёт ком: ладонь сзади, на подъёме снизу
			local C, big = scoop(w)
			local to = (root * V3(1, 0.6, 0) - C).Unit
			local grab = C + (to - Vector3.yAxis * 0.9 * bell(w, 3.05, 3.36, 3.45, 3.7)).Unit * big * Heist.BALL * 0.51
			b = b:Lerp(grab, free) + (root.UpVector * 0.4 + root.RightVector * 0.5) * sin(pi * free) * (if w < DIG or w > FREE then 1 else 0)
			touch = { a, b }
		end
		local k = ease((w - 0.02) / 0.4)
		local hush = ease(h.hush or 0)
		if hush > 0 then
			b = b:Lerp(root * (CF(0, 1.5, 0) * A(0, shape[13], 0) * V3(0.12, -0.35, -0.85)), hush) + root.LookVector * (0.7 * sin(pi * hush))
			touch = nil
		end
		if k < 1 then -- руки идут от себя: недостижимая цель дёрнула бы всё тело
			a, b = restL:Lerp(a, k), restR:Lerp(b, k)
		end
		k = math.max(k, held)
		holds.LH, holds.RH = { a, nil, nil, k }, { b, nil, nil, k }
	end
	if back > 0 then
		-- Правая отставлена назад: в неё и упирается.
		holds.RF[1] += at.LookVector * (-0.75 * back) + V3(0, 1.2 * back * (1 - back) + (if d.knees then 0 else 0.3 * back), 0)
	end
	-- Ком: растёт под ладонью, потом едет в лапе.
	local C, grow = scoop(w)
	local ball = if w < DIG then CF(0, -400, 0) else round(CF(C) * A(-3.2 * grow, 0, 0), grow)
	if w >= CATCH then
		local paw = yeti:node("ArmL3")
		local bed = BED * CF(PAW.Position * K) * PAW.Rotation
		local hand = palm(OFFER, V3(0, 1, -0.12), V3(1, 0.1, 0.3))
		local from = (BED * CF(hand.Position * K) * hand.Rotation):Inverse() * ball
		ball = paw * (if w >= HOME then bed:Inverse() * Heist.snug(K) else from:Lerp(bed:Inverse() * Heist.snug(K), ease((w - CATCH) / 0.75)))
	end
	return { root = root, shape = shape, holds = holds, egg = egg, ball = ball, grow = grow, touch = touch }
end

return Heist
