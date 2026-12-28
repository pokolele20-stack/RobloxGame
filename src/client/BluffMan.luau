--!strict
-- Игрок у построек лагеря: садится на едущую карусель и катается, ест суп, трубит в рог, смотрит в трубу. Считается от секунды дела, одинаково у всех на экране.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Rules = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Bluff"))
local Stance = require(script.Parent.Stance)
local Steps = require(script.Parent.Steps)

local Man = {}
local V3, CF, A = Vector3.new, CFrame.new, CFrame.Angles
local sin, cos, max, min, exp, clamp = math.sin, math.cos, math.max, math.min, math.exp, math.clamp
local of, mix, ease = Stance.of, Stance.mix, Stance.ease
type Spec = Stance.Spec
export type Body = { k: number, stand: number }
export type Out = { at: CFrame, s: Spec, o: any, name: string, soft: number? }
local FLAT = V3(1, 0, 1)

local function bell(t: number, a: number, b: number, c: number, d: number): number
	return ease((t - a) / (b - a)) * (1 - ease((t - c) / (d - c)))
end
Man.bell = bell

-- Дошёл до точки to за long секунд.
local function go(start: CFrame, to: CFrame, t: number, long: number, b: Body): Out
	local w = Steps.go(start, to, clamp((t - 0.04) / (long - 0.1), 0, 1), b.k, 2.9 * b.k, 0.7, 0.45 * b.k, 0.1)
	local s = of({ hip = V3(0.06 * w.sway, -0.14 + 0.1 * w.bob, 0), lean = V3(0.13, 0, 0.04 * w.sway), back = V3(0.07, 0.2 * w.sway, 0), lh = V3(0.42, -1.7, 0.75 * w.sway), rh = V3(0.42, -1.7, -0.75 * w.sway), lf = w.lf, rf = w.rf, lt = w.lt, rt = w.rt })
	return { at = w.at, s = s, o = { quick = true }, name = "walk", soft = 0.15 }
end

---------------------------------------------------------------------------
-- Карусель
---------------------------------------------------------------------------
local SLED = of({ lean = V3(-0.16, 0, 0), back = V3(0.14, 0, 0), lh = V3(0.32, -1.35, -0.62), rh = V3(0.32, -1.35, -0.62), lf = V3(0.42, 2.3, -1.85), rf = V3(0.42, 2.3, -1.85), lt = V3(0.12, 0.05, 0), rt = V3(0.12, 0.05, 0) })
local ASTRIDE = of({ lean = V3(0.06, 0, 0), back = V3(0.02, 0, 0), lh = V3(-0.32, -0.42, -1.5), rh = V3(-0.32, 0.12, -1.5), lf = V3(1.32, 1.5, -0.35), rf = V3(1.32, 1.5, -0.35), lt = V3(0.35, 0.1, 0), rt = V3(0.35, 0.1, 0) })
-- base: карусель, turn(at): её поворот в секунду сервера at, born: когда сел.
function Man.wheel(base: CFrame, stage: number, i: number, turn: (number) -> number, born: number, t: number, long: number, start: CFrame, speed: number, b: Body): Out
	local low = 0.52 * b.k -- от таза до сиденья
	local function seat(at: number): CFrame
		return base * Rules.ride(stage, i, turn(born + at)) * CF(0, low, 0)
	end
	local rest: Spec = if stage == 3 then ASTRIDE else SLED
	local mount = seat(long)
	local out = (mount.Position - base.Position) * FLAT
	local edge = base.Position + out.Unit * Rules.RIM[stage]
	local by = CFrame.lookAt(edge, edge - out)
	if t < long then
		local w = go(start, by, t, long, b)
		local dip = ease((t - long + 0.18) / 0.18)
		w.s.hip -= V3(0, 0.5 * dip, 0)
		w.s.lean += V3(0.25 * dip, 0, 0)
		return w
	end
	local on = seat(t)
	local e = t - long - Rules.HOP
	if e < 0 then -- прыжок в едущее седло
		local u = 1 + e / Rules.HOP
		local from = by * CF(0, b.stand - 0.5 * b.k, 0)
		local p = from.Position:Lerp(on.Position, u) + V3(0, (if stage == 3 then 3.4 else 2.2) * 4 * u * (1 - u), 0)
		local turned = from.Rotation:Lerp(on.Rotation, ease(u))
		local tuck = of({ lean = V3(0.2, 0, 0), lh = V3(1.1, 0.7, -0.2), rh = V3(1.1, 0.7, -0.2), lf = V3(0.7, 0.7, 0.3), rf = V3(0.6, 1.1, -0.4), lt = V3(0.1, 0.5, 0), rt = V3(0.1, 0.4, 0) })
		return { at = CF(p) * turned * CF(0, -b.stand, 0), s = mix(tuck, rest, ease((u - 0.45) / 0.5)), o = { sunk = true, quick = true }, name = "hop", soft = 0.1 }
	end
	-- Плюхнулся: просел и отпружинил. Дальше тело отклоняет наружу и чуть назад, чем быстрее, тем сильнее.
	local v = speed / Rules.SPEED
	local s: any = table.clone(rest)
	local dip = 0.34 * exp(-6 * e) * cos(14 * e)
	local out_ = 0.16 * v * (if stage == 3 then 1 else -1)
	s.hip += V3(0, -max(dip, -0.1), 0)
	s.lean += V3(-0.05 * v + 0.3 * dip, 0, out_)
	s.back += V3(0, 0, 0.5 * out_)
	s.look += V3(0.5 * out_, 0, -0.4 * out_)
	local c = (e + i * 1.7) % 9
	local wave = bell(c, 3, 3.4, 5.2, 5.6) -- машет стоящим вокруг
	local cheer = bell(c, 7, 7.3, 8.2, 8.6) * v
	local far = if stage == 3 then "l" else "r" -- наружная рука
	local arm = far .. "h"
	s[arm] = s[arm]:Lerp(V3(0.75 + 0.35 * sin(e * 11), 1.75, -0.25), wave)
	s.look += V3((if far == "l" then 0.7 else -0.7) * wave, 0.05 * wave, 0)
	s.lh, s.rh = s.lh:Lerp(V3(0.7, 1.9, 0.1), cheer), s.rh:Lerp(V3(0.7, 1.9, 0.1), cheer)
	s.look += V3(0, 0.3 * cheer, 0)
	if stage ~= 3 then -- санки качаются, ноги болтаются
		s.lf += V3(0, 0.16 * sin(e * 4.4), 0)
		s.rf += V3(0, 0.16 * sin(e * 4.4 + 2.1), 0)
	else -- зверь идёт вверх, ездок вжимается, вниз, привстаёт
		s.hip += V3(0, 0.1 * v * sin(e * 2.85), 0)
	end
	return { at = on * CF(0, -b.stand, 0), s = s, o = { sunk = true, quick = true }, name = "ride", soft = 0.16 }
end
-- Сошёл: рядом с каруселью, лицом от неё.
function Man.off(base: CFrame, stage: number, i: number, turn: number): CFrame
	local out = ((base * Rules.ride(stage, i, turn)).Position - base.Position) * FLAT
	local p = base.Position + out.Unit * (Rules.RIM[stage] + 0.6)
	return CFrame.lookAt(p, p + out)
end

---------------------------------------------------------------------------
-- Котёл, рог, труба. spot: где стоят, лицом к постройке.
---------------------------------------------------------------------------
-- Зачерпнул, подул, выпил одним махом, погладил живот. Миска в кистях: её рисует Bluff по one.gap.bowl.
function Man.eat(spot: CFrame, t: number, long: number, start: CFrame, b: Body): (Out, number)
	if t < long then
		return go(start, spot, t, long, b), 0
	end
	local e = t - long
	local dig = bell(e, 0, 0.35, 0.55, 0.85)
	local blow = bell(e, 0.75, 1.0, 1.35, 1.5)
	local drink = bell(e, 1.4, 1.7, 2.3, 2.6)
	local rub = bell(e, 2.5, 2.75, 3.2, 3.5)
	local hold = V3(-0.42, -0.75, -1.1)
	local s: any = of({ lh = hold, rh = hold })
	s.hip = V3(0, -0.1 - 0.45 * dig, 0)
	s.lean = V3(0.5 * dig + 0.12 * blow - 0.3 * drink - 0.1 * rub, 0, 0)
	s.back = V3(0.25 * dig + 0.1 * blow - 0.15 * drink, 0, 0.05 * sin(e * 9) * rub)
	s.look = V3(0, -0.35 * dig - 0.25 * blow + 0.55 * drink, 0)
	for _, h in { "lh", "rh" } do
		s[h] = s[h]:Lerp(V3(-0.35, -1.1, -1.75), dig):Lerp(V3(-0.42, -0.1, -1.05), blow):Lerp(V3(-0.42, 0.5, -0.75), drink)
	end
	s.lh = s.lh:Lerp(V3(0.3, -1.8, 0), rub)
	s.rh = s.rh:Lerp(V3(-0.75, -1.25 + 0.14 * cos(e * 10), -0.62 + 0.05 * sin(e * 10)), rub)
	return { at = spot, s = s, o = { step = true }, name = "eat", soft = 0.2 }, min(ease(e / 0.3), 1 - ease((e - 2.35) / 0.25))
end
-- Набрал воздух всей грудью, привстал на носки и дунул, надуваясь, пока не кончился воздух.
function Man.blow(spot: CFrame, t: number, long: number, start: CFrame, b: Body): Out
	if t < long then
		return go(start, spot, t, long, b)
	end
	local e = t - long
	local take = bell(e, 0.1, 0.75, 0.8, 0.98)
	local push = bell(e, 0.86, 1.0, 2.4, 2.75)
	local spent = bell(e, 2.55, 2.85, 3.3, 3.6)
	local s: any = of({})
	s.hip = V3(0, 0.12 * take - 0.22 * push - 0.3 * spent, 0.1 * take)
	s.lean = V3(-0.24 * take + 0.3 * push + 0.34 * spent, 0, 0)
	s.back = V3(-0.26 * take + 0.16 * push + 0.3 * spent, 0, 0.015 * sin(e * 40) * push)
	s.look = V3(0, 0.4 * take - 0.1 * push - 0.3 * spent, 0.02 * sin(e * 34) * push)
	local cup = V3(-0.3, 0.42, -0.95)
	s.lh = V3(0.35, -1.95, 0):Lerp(V3(0.85, -1.0, 0.45), take):Lerp(cup, push):Lerp(V3(-0.1, -1.75, -0.6), spent)
	s.rh = V3(0.35, -1.95, 0):Lerp(V3(0.85, -1.0, 0.45), take):Lerp(cup, push):Lerp(V3(-0.1, -1.75, -0.6), spent)
	s.lt, s.rt = V3(0.1, 0.35 * take, 0), V3(0.1, 0.35 * take, 0)
	s.lf, s.rf = V3(0.55, 0, -0.3 * push), V3(0.55, 0, 0.35 * push)
	return { at = spot, s = s, o = { step = true }, name = "blow", soft = 0.2 }
end
-- Припал к трубе и водит ею по долине.
function Man.look(spot: CFrame, t: number, long: number, start: CFrame, b: Body): (Out, number)
	if t < long then
		return go(start, spot, t, long, b), 0
	end
	local e = t - long
	local turn = 0.42 * sin(e * 0.55) * ease(e / 1.5)
	local s: any = of({ hip = V3(0, -0.28, 0), lean = V3(0.24, 0, 0), back = V3(0.16, 0.3 * turn, 0), look = V3(turn, 0.12, 0.08), lh = V3(-0.25, 0.25, -1.15), rh = V3(-0.25, 0.25, -1.15), lf = V3(0.55, 0, 0.35), rf = V3(0.55, 0, -0.35) })
	return { at = spot, s = s, o = { step = true }, name = "look", soft = 0.3 }, turn
end

---------------------------------------------------------------------------
-- У шара. spot: где стоит, лицом к шару или к месту стройки. up: куда смотрит. Считается от секунды отправки, дорога входит в сцену.
---------------------------------------------------------------------------
local EASY = V3(0.35, -1.95, 0)
local WIDE = V3(1.15, 1.0, -0.35)
local ALOFT = V3(0.55, 1.95, -0.1)
local function stage(spot: CFrame, s: any, up: Vector3, name: string): Out
	return { at = spot, s = of(s), o = { gaze = up }, name = name, soft = 0.22 }
end
function Man.send(spot: CFrame, t: number, long: number, start: CFrame, b: Body, up: Vector3): Out
	if t < long then
		return go(start, spot, t, long, b)
	end
	local snap, heavy = 2.86, 5.12
	local lean = bell(t, 0.9, 1.6, snap - 0.05, snap + 0.05) -- шар втягивает воздух, и его тянет назад
	local joy = bell(t, snap, snap + 0.16, 3.4, 3.9)
	local jolt = bell(t, heavy - 0.02, heavy + 0.1, heavy + 0.14, heavy + 0.5)
	local wave = bell(t, 6.2, 6.5, 8.6, 9)
	local hold = V3(0.1, -1.25, -0.85)
	local s: any = {}
	s.hip = V3(0.1 * wave * sin(t * 6), -0.12 * lean - 0.4 * jolt + 0.16 * joy, 0.12 * lean)
	s.lean = V3(-0.16 * lean - 0.12 * joy + 0.22 * jolt - 0.1 * wave, 0, 0.05 * wave * sin(t * 6))
	s.back = V3(-0.1 * lean - 0.1 * joy + 0.1 * jolt, 0, 0)
	s.lh = EASY:Lerp(hold, lean):Lerp(WIDE, joy):Lerp(V3(0.9, -0.9, -0.3), jolt)
	s.rh = EASY:Lerp(hold, lean):Lerp(WIDE, joy):Lerp(V3(0.9, -0.9, -0.3), jolt):Lerp(ALOFT + V3(0.5 * sin(t * 11), 0, 0), wave)
	s.lf, s.rf = V3(0.5, 0, 0.12), V3(0.5, 0, -0.2)
	return stage(spot, s, up, "send")
end
local JOY = { { 3.78, 0.46, 1.9, 1 }, { 4.62, 0.4, 1.25, 0.8 }, { 5.98, 0.42, 1.5, 0.9 } } -- прыжки от радости: когда, сколько в воздухе, как высоко, насколько приседает
local PUMP = { { 5.24, 5.6 } } -- между ними кулаком в такт: с какой по какую секунду
-- Замахал шару, прикрылся ладонью от солнца, подпрыгнул вместе с землёй и обрадовался.
function Man.meet(spot: CFrame, t: number, long: number, start: CFrame, b: Body, up: Vector3): Out
	if t < long then
		return go(start, spot, t, long, b)
	end
	local hit, open = 2.77, 3.37
	local call = bell(t, long, long + 0.25, 1.2, 1.5)
	local shade = bell(t, 1.4, 1.7, 2.35, 2.6)
	local u = clamp((t - hit - 0.04) / 0.46, 0, 1)
	local air = 4 * u * (1 - u)
	local dip = bell(t, hit + 0.46, hit + 0.56, hit + 0.6, hit + 0.95)
	local amaze = bell(t, open, open + 0.15, open + 0.18, open + 0.4)
	-- Радость: присел с замахом, подпрыгнул с кулаком, приземлился в согнутые ноги, ещё прыжок пониже, потом кулаком в такт и на каждый удар оседает.
	local s: any = {}
	local lift, crouch, reach, punch, twist = 0, 0, 0, 0, 0
	for i, j in JOY do
		local at, long, high = j[1], j[2], j[3]
		local v = (t - at) / long
		crouch += 0.62 * j[4] * bell(t, at - 0.24, at - 0.09, at - 0.05, at + 0.05) + 0.78 * j[4] * bell(t, at + long - 0.03, at + long + 0.08, at + long + 0.11, at + long + 0.34)
		if v > 0 and v < 1 then
			lift += high * 4 * v * (1 - v)
		end
		reach += bell(t, at - 0.02, at + 0.12, at + long - 0.05, at + long + 0.16)
		twist += (if i % 2 == 0 then -1 else 1) * bell(t, at - 0.2, at + 0.1, at + long, at + long + 0.3)
	end
	local beat = 0
	for _, j in PUMP do
		local on = bell(t, j[1], j[1] + 0.12, j[2], j[2] + 0.18)
		if on > 0 then
			local c = ((t - j[1]) / 0.42) % 1
			beat, punch = on, on * (if c < 0.3 then ease(c / 0.3) else 1 - ease((c - 0.3) / 0.7))
			crouch += 0.16 * on * (1 - punch)
		end
	end
	crouch = min(crouch, 1)
	local glad = bell(t, JOY[1][1] - 0.24, JOY[1][1], 6.5, 6.9)
	local calm = ease((t - 6.6) / 0.5) -- отпускает к обычной стойке: дальше игрок сам
	local breath = calm * sin(t * 2.3)
	local tuck = V3(0.75, -0.75, 0.35) -- замах: локти назад
	local fist = ALOFT + V3(-0.25, 0.1, -0.1)
	local rest = V3(0.62, -0.15, -0.75) -- кулак у груди
	s.hip = V3(0.05 * twist + 0.09 * calm * sin(t * 1.5), -0.55 * dip + 0.05 * amaze - 0.62 * crouch - 0.05 * calm + 0.035 * breath, 0.1 * crouch)
	s.lean = V3(-0.12 * shade - 0.15 * amaze + 0.3 * dip + 0.34 * crouch - 0.14 * reach - 0.08 * punch, 0.22 * twist, 0.12 * air - 0.05 * calm * sin(t * 1.5))
	s.back = V3(-0.08 * shade + 0.12 * dip + 0.1 * crouch - 0.12 * reach - 0.08 * punch, 0.26 * twist + 0.2 * punch + 0.1 * calm * sin(t * 1.1), 0)
	s.lh = EASY:Lerp(V3(1.3, 0.9, 0), air):Lerp(V3(0.8, -1.1, -0.4), dip):Lerp(WIDE, amaze):Lerp(V3(0.75, -0.7, -0.35), glad):Lerp(tuck, min(1, crouch * 1.3) * glad):Lerp(V3(1.25, 0.55, -0.1), min(1, reach))
	s.rh = EASY:Lerp(ALOFT + V3(0.5 * sin(t * 11), 0, 0), call):Lerp(V3(-0.35, 0.72, -0.85), shade):Lerp(V3(1.3, 0.9, 0), air):Lerp(V3(0.8, -1.1, -0.4), dip):Lerp(WIDE, amaze):Lerp(rest, glad):Lerp(tuck, min(1, crouch * 1.3) * glad * (1 - beat)):Lerp(fist, min(1, reach + punch))
	local sway = calm * V3(0.06 * sin(t * 1.5), 0.05 * breath, 0.14 * sin(t * 1.5 + 0.6))
	s.lh += sway
	s.rh += V3(-sway.X, sway.Y, -sway.Z)
	local fold = clamp(lift / 1.2, 0, 1)
	s.lf, s.rf = V3(0.5, 0.35 * air + 0.7 * fold, 0.1 + 0.35 * fold), V3(0.5, 0.55 * air + 0.3 * fold, -0.15 + 0.1 * fold)
	return stage(spot * CF(0, (1.7 * air + lift) * b.k, 0), s, up, "meet")
end
return Man
