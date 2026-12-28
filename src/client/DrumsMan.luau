--!strict
-- Барабанщики: у каждого места своё тело. Батут: прыгает на шкуре и летит всё выше. Большой: колотушки из-за головы, всем корпусом. Пара: сидит на чурбаке, ладони мелькают, плечи ходят. Крышки: распахнулся, хлопнул, крутанулся.
-- Время берут из такта (Shared/Drums), поэтому у всех на экране одно и то же. Здесь только позы, предметы и звук в Drums.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Rules = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Drums"))
local Stance = require(script.Parent.Stance)
local Steps = require(script.Parent.Steps)

local Man = {}
local V3, CF, A = Vector3.new, CFrame.new, CFrame.Angles
local sin, cos, pi, max, min, exp, clamp, abs = math.sin, math.cos, math.pi, math.max, math.min, math.exp, math.clamp, math.abs
local of, mix, ease = Stance.of, Stance.mix, Stance.ease
type Spec = Stance.Spec
export type Body = { k: number, stand: number, arm: number }
export type Out = { at: CFrame, s: Spec, o: any, name: string, soft: number?, tools: number, mouth: boolean? }

local function bell(t: number, a: number, b: number, c: number, d: number): number
	return ease((t - a) / (b - a)) * (1 - ease((t - c) / (d - c)))
end
Man.bell = bell
-- Замах между ударами: 0 на шкуре, 1 вверху. Вверх плавно, вниз резко.
local function swing(b: number, last: number, next_: number): number
	local x = clamp((b - last) / max(next_ - last, 0.01), 0, 1)
	return if x < 0.62 then ease(x / 0.62) else 1 - ((x - 0.62) / 0.38) ^ 2.2
end
export type Arm = { up: number, high: number, since: number, power: number, left: number }
local function arm(i: number, b: number, phrase: number, side: number): Arm
	local last, next_ = Rules.near(i, b, phrase, side)
	local gap = next_.at - last.at
	return { up = swing(b, last.at, next_.at), high = min(1, 0.35 + 0.45 * gap) * (if next_.power > 1.5 then 1.35 else 1), since = (b - last.at) * Rules.BEAT, power = last.power, left = (next_.at - b) * Rules.BEAT }
end
Man.arm = arm

-- Куда бьёт большой барабан: точка на шкуре и откуда заносят. В осях места.
Man.TALL = V3(0, 3.02, -2.2)
Man.FACE = CF(0, 1.55, -4.05) * A(math.rad(52), 0, 0) -- ось бочки, шкура на 2,35 вверх
Man.STICK = 1.7
-- Где лежат ручки, пока никто не играет: колотушки на шкуре ручками к игроку, крышки на жерди. В осях места.
function Man.rest(i: number, side: number): CFrame
	return if i == 2 then Man.FACE * CF(0.78 * side, 2.52, 1.0) * A(0.12, -0.3 * side, 0) else CF(0.85 * side, 1.55, -2.1) * A(0.12, pi, 0)
end
Man.BONGO = { V3(-0.86, 2.24, -1.75), V3(0.86, 2.34, -1.75) }

-- Общее настроение: что сейчас с фразой. hush: замерли с поднятыми руками, after: секунда от общего удара.
export type Mood = { hush: number, slam: number, out: boolean, after: number, look: Vector3 }
function Man.mood(b: number, phrase: number): Mood
	local out = Rules.ending(phrase) == "out"
	local hush = bell(b, 22.35, 22.8, 23.6, 24)
	local after = (b - Rules.SLAM) * Rules.BEAT
	if out and b > Rules.AGAIN then
		after = (b - Rules.AGAIN) * Rules.BEAT
	end
	if out then
		hush = max(hush, bell(b, 27.0, 27.4, 27.75, 28))
	end
	return { hush = hush, slam = if after >= 0 then exp(-5 * after) else 0, out = out, after = after, look = Vector3.zero }
end
local function cheer(b: number, m: Mood): number -- радуются огоньку, пока он летает
	if m.out then
		return bell(b, 28.7, 29.3, 30.6, 31.3)
	end
	return bell(b, 24.7, 25.3, 28.2, 29)
end
local function lost(b: number, m: Mood): number -- огонь погас: опустили руки, переглянулись
	return if m.out then bell(b, 25.2, 25.8, 26.7, 27.1) else 0
end

---------------------------------------------------------------------------
-- 1. Батут
---------------------------------------------------------------------------
local TOP = Rules.TOP[1]
-- Прыжки: ножницы (рука против ноги), пятки назад с прогибом, ноги врозь, винт вытянувшись.
local LEAPS = {
	of({ hip = V3(0, -0.05, 0), lean = V3(-0.04, 0, 0), back = V3(-0.05, 0.3, 0), look = V3(0, 0.15, 0), lh = V3(0.9, 0.5, 1.0), rh = V3(0.6, 0.9, -1.3), lf = V3(0.42, 0.45, -1.15), rf = V3(0.42, 0.5, 1.1), lt = V3(0.1, 0.5, 0), rt = V3(0.1, 0.9, 0) }),
	of({ hip = V3(0, 0, -0.1), lean = V3(-0.12, 0, 0), back = V3(-0.22, 0, 0), look = V3(0, 0.35, 0), lh = V3(0.9, 1.5, 0.1), rh = V3(0.9, 1.5, 0.1), lf = V3(0.45, 0.75, 0.95), rf = V3(0.45, 0.75, 0.95), lt = V3(0, 0.9, 0), rt = V3(0, 0.9, 0) }),
	of({ hip = V3(0, -0.05, 0), lean = V3(0.12, 0, 0), back = V3(0.1, 0, 0), look = V3(0, 0.1, 0), lh = V3(1.5, 0.45, -0.7), rh = V3(1.5, 0.45, -0.7), lf = V3(1.5, 0.55, -0.35), rf = V3(1.5, 0.55, -0.35), lt = V3(0.5, 0.2, 0), rt = V3(0.5, 0.2, 0) }),
	of({ back = V3(-0.05, 0, 0), look = V3(0, 0.1, 0), lh = V3(-0.55, 0.1, -0.95), rh = V3(-0.55, -0.1, -0.95), lf = V3(0.3, 0.1, -0.05), rf = V3(0.24, 0.16, 0.1), lt = V3(0, 0.7, 0), rt = V3(0, 0.7, 0) }),
}
local function jump(b: number, phrase: number, u: Body, m: Mood, on: number): Out
	local last, next_ = Rules.near(1, b, phrase, 0)
	local e, left = (b - last.at) * Rules.BEAT, (next_.at - b) * Rules.BEAT
	local gap = e + left
	local press = Rules.PRESS
	local deep = min(1, 0.55 + 0.3 * last.power)
	local fly = clamp((e - press) / max(gap - press, 0.05), 0, 1)
	local air = if e > press then 4 * fly * (1 - fly) else 0
	local top = min(3.7, 3.4 * (gap - press) ^ 1.25) * (if gap > 1.6 then 0.55 else 1) * on
	local y = TOP - 0.55 * deep * Rules.dent(e) * (if e < press then 1 else 0) + top * air
	local squash = if e < press then sin(pi * e / press) else 0
	local ready = ease((0.16 - left) / 0.16) -- ноги ищут шкуру
	local big = next_.power > 1.5
	local open = bell(fly, 0.04, 0.3, 0.6, 0.88) * (if big then 0 else 1) -- фигура в воздухе: раскрылся и собрался к шкуре
	local star = (if big then bell(fly, 0.1, 0.35, 0.8, 0.97) else 0)
	local glad = cheer(b, m)
	local sag = lost(b, m)
	-- Третий прыжок такта с разворотом корпуса, чтобы не повторяться
	local n = math.floor(last.at / 2)
	local twist = if gap < 1.6 and fly > 0 and n % 4 == 3 and last.at < 20 then 2 * pi * ease(fly) else 0
	local wave = sin(b * pi)
	local s = of({
		hip = V3(0, -0.15 - (0.75 * deep) * squash, 0.18 * squash),
		lean = V3(0.22 * squash - 0.1 * air, 0, 0), back = V3(0.18 * squash - 0.15 * star, 0, 0), look = V3(0, -0.25 * squash + 0.2 * star, 0),
		lh = V3(0.5, -1.2, 0.5):Lerp(V3(0.75, 1.2 + 0.2 * wave, -0.2), air ^ 0.5):Lerp(V3(1.35, 1.35, 0), star),
		rh = V3(0.5, -1.2, 0.5):Lerp(V3(0.75, 1.2 - 0.2 * wave, -0.2), air ^ 0.5):Lerp(V3(1.35, 1.35, 0), star),
		lf = V3(0.6, 0, 0):Lerp(V3(1.45, 0.35, 0), star), rf = V3(0.6, 0, 0):Lerp(V3(1.45, 0.35, 0), star),
		lt = V3(0.15, 0.5 * air * (1 - ready), 0), rt = V3(0.15, 0.5 * air * (1 - ready), 0),
	})
	if open > 0 then
		s = mix(s, if twist ~= 0 then LEAPS[4] else LEAPS[n % 3 + 1], open)
	end
	if glad > 0 or sag > 0 then
		s.lh = s.lh:Lerp(V3(0.75, 1.55, -0.2 + 0.2 * sin(b * 9)), glad):Lerp(V3(0.35, -1.75, -0.1), sag)
		s.rh = s.rh:Lerp(V3(0.75, 1.55, -0.2 - 0.2 * sin(b * 9)), glad):Lerp(V3(0.6, 1.1, -0.25), sag)
		s.look += V3(0.7 * sin((b - 25.2) * 2.6) * sag, 0.4 * glad, 0.15 * sag)
	end
	return { at = CF(0, y, 0) * A(0, twist, 0), s = s, o = { quick = true, sunk = air > 0.02 or squash > 0, ground = 0, air = if e > press then 1 - ready else 0 }, name = "jump", tools = 0 }
end

---------------------------------------------------------------------------
-- 2. Большой барабан
---------------------------------------------------------------------------
local function tall(b: number, phrase: number, u: Body, m: Mood, on: number): Out
	local l, r = arm(2, b, phrase, -1), arm(2, b, phrase, 1)
	local o: any = { quick = true }
	local lu, ru = l.up * l.high, r.up * r.high
	local glad, sag = cheer(b, m), lost(b, m)
	local hold = m.hush
	-- Рука: в момент удара до точки на шкуре ровно длина колотушки, в замахе ладонь за головой
	local function grip(up: number, side: number): Vector3
		local hit = Man.TALL + V3(0.62 * side, 0, 0)
		local low = hit + V3(0.28 * side, 1.02, 1.33)
		local high = V3((0.72 + 0.25 * hold) * side, u.stand + 3.15 * u.k, 0.35)
		local p = low:Lerp(high, up)
		p += V3(0.45 * side, 0, 0.1) * sin(pi * clamp(up, 0, 1))
		p = p:Lerp(V3(1.0 * side, u.stand + 3.3 * u.k, -0.4 + 0.25 * sin(b * 9 + side)), glad)
		return p:Lerp(V3(0.95 * side, 2.1 * u.k + 0.2, -0.5), sag)
	end
	local lp, rp = grip(lu, -1), grip(ru, 1)
	o.lh, o.rh = { at = lp, w = on }, { at = rp, w = on }
	
	local both = (lu + ru) / 2
	local turn = (ru - lu) * 0.42
	local down = max(exp(-9 * l.since) * l.power, exp(-9 * r.since) * r.power)
	local step = sin(b * pi / 2)
	local s = of({
		hip = V3(0.14 * step, -0.2 - 0.22 * down + 0.12 * both, 0.12 * both - 0.08 * down),
		lean = V3(0.16 * down - 0.14 * both, 0, 0.05 * step), back = V3(0.16 * down - 0.18 * both - 0.12 * hold, turn, 0),
		look = V3(-turn * 0.8 + 0.75 * sin((b - 25.2) * 2.6) * sag, 0.12 * both - 0.3 * down + 0.4 * glad + 0.25 * hold, 0.08 * step),
		lh = V3(0.6, 0.6, -0.9), rh = V3(0.6, 0.6, -0.9),
		lf = V3(0.72, 0, -0.35), rf = V3(0.72, 0.0, 0.3), lt = V3(0.25, 0, 0), rt = V3(0.35, 0.25 * down, 0),
	})
	return { at = CF(), s = s, o = o, name = "tall", tools = 1 }
end

---------------------------------------------------------------------------
-- 3. Пара под ладони
---------------------------------------------------------------------------
local SEAT = 1.56
local function bongo(b: number, phrase: number, u: Body, m: Mood, on: number): Out
	local l, r = arm(3, b, phrase, -1), arm(3, b, phrase, 1)
	local o: any = { sunk = true, quick = true, step = true }
	local glad, sag = cheer(b, m), lost(b, m)
	local lu, ru = l.up * l.high, r.up * r.high
	local function palm(up: number, side: number): Vector3
		local hit = Man.BONGO[if side < 0 then 1 else 2]
		local p = hit + V3(-0.1 * side, 0.08, 0.35)
		local high = V3(0.85 * side, SEAT + 2.9 * u.k, -1.15 * u.k)
		p = p:Lerp(high, min(1, up * 0.62 + 0.4 * m.hush)) + V3(0.2 * side, 0, 0) * sin(pi * clamp(up, 0, 1))
		p = p:Lerp(V3(1.0 * side, SEAT + 3.7 * u.k, -0.3 + 0.2 * sin(b * 9 + side)), glad)
		return p:Lerp(V3(0.8 * side, SEAT + 0.55 * u.k, -1.0 * u.k), sag)
	end
	o.lh, o.rh = { at = palm(lu, -1), w = on }, { at = palm(ru, 1), w = on }
	local bob = abs(cos(b * pi)) -- голова кивает на каждую долю
	local roll = sin(b * pi / 2)
	local down = max(exp(-10 * l.since) * l.power, exp(-10 * r.since) * r.power)
	local tap = max(0, cos(b * pi * 2)) ^ 3
	local s = of({
		hip = V3(0.06 * roll, 0, 0), lean = V3(0.2 + 0.05 * down - 0.2 * m.hush - 0.15 * glad, 0, 0.07 * roll),
		back = V3(0.06 * down, (ru - lu) * 0.3, 0.09 * roll), look = V3(0.22 * roll + 0.75 * sin((b - 25.2) * 2.6 + 1) * sag, -0.3 + 0.34 * bob + 0.35 * glad + 0.25 * m.hush, -0.14 * roll),
		lh = V3(0.4, 0, -1.3), rh = V3(0.4, 0, -1.3),
		lf = V3(1.42, 1.02 / u.k, -0.34), rf = V3(1.42, 1.02 / u.k, -0.34), lt = V3(0.95, 0, 0), rt = V3(0.95, 0.28 * (1 - tap), 0),
	})
	local hop = 0.35 * glad * max(0, sin(b * pi * 2)) + 0.25 * m.slam
	return { at = CF(0, SEAT + 0.42 * u.k - u.stand + hop, 0.15), s = s, o = o, name = "bongo", tools = 0 }
end

---------------------------------------------------------------------------
-- 4. Крышки
---------------------------------------------------------------------------
local function lids(b: number, phrase: number, u: Body, m: Mood, on: number): Out
	local a = arm(4, b, phrase, 0)
	local last, next_ = Rules.near(4, b, phrase, 0)
	local o: any = { quick = true }
	local glad, sag = cheer(b, m), lost(b, m)
	-- Хлопки по очереди: у груди, над головой, сбоку. Место хлопка едет от прошлого к следующему.
	local function where(h: Rules.Hit): Vector3
		local n = math.floor(h.at * 2) % 8
		if h.power > 1.5 or n == 6 then
			return V3(0, u.stand + 3.8 * u.k, -0.15 * u.k)
		elseif n == 5 then
			return V3(0.55, 2.3 * u.k + 0.6, -1.25 * u.k)
		end
		return V3(0, u.stand + 0.35 * u.k, -1.45 * u.k)
	end
	local x = clamp((b - last.at) / (next_.at - last.at), 0, 1)
	local mid = where(last):Lerp(where(next_), ease((x - 0.15) / 0.7))
	local wide = 0.4 + a.up * a.high * 1.5 * u.k + 0.35 * m.hush
	local lift = 0.35 * sin(pi * a.up) -- руки идут дугой
	mid = mid:Lerp(V3(0, u.stand + 2.9 * u.k, -0.6), glad):Lerp(V3(0, 1.8 * u.k + 0.4, -0.7), sag)
	wide = wide + (1.15 + 0.25 * sin(b * 9) - wide) * glad
	wide = wide + (0.95 - wide) * sag
	o.lh, o.rh = { at = mid + V3(-wide, lift, 0.3 * a.up), w = on }, { at = mid + V3(wide, lift, 0.3 * a.up), w = on }
	local buzz = exp(-6 * a.since) * a.power -- хлопнул: дрожит весь
	local shiver = 0.06 * buzz * sin(b * 70)
	local kneel = if where(last).Y < 3 then exp(-4 * a.since) else 0
	-- После удара на третью долю крутится на пятке
	local turnIn = last.at % 4 == 3 and last.at < 19 and next_.at - last.at > 1.5
	local spin = if turnIn then 2 * pi * ease((x - 0.12) / 0.66) else 0
	local turning = if turnIn then bell(x, 0.01, 0.12, 0.76, 0.9) else 0
	local step = sin(b * pi)
	local s = of({
		hip = V3(0.1 * step + shiver, -0.15 - 0.3 * kneel - 0.25 * buzz + 0.15 * a.up, 0), lean = V3(0.12 * buzz - 0.12 * a.up * a.high, 0, 0.06 * step + shiver),
		back = V3(0.1 * buzz - 0.2 * a.up * a.high, 0, 0), look = V3(shiver * 5 + 0.75 * sin((b - 25.2) * 2.6 + 2) * sag, 0.15 * a.up + 0.35 * glad - 0.15 * kneel, -0.1 * step),
		lh = V3(1.0, 0.4, -0.8), rh = V3(1.0, 0.4, -0.8),
		lf = V3(0.5, 0.75 * turning, 0.1 + 0.35 * turning), rf = V3(0.5 * (1 - turning), 1.6 * turning * (1 - turning), -0.1 * (1 - turning)), lt = V3(0.15, 0.7 * turning, 0), rt = V3(0.15, 0.25 * turning, 0),
	})
	-- Кисти заданы в осях места, поэтому в развороте едут вместе с телом.
	for _, g in { o.lh, o.rh } do
		g.at = A(0, spin, 0) * g.at
	end
	return { at = A(0, spin, 0), s = s, o = o, name = "lids", tools = 1 }
end

local PLAY = { jump, tall, bongo, lids }
local REST = of({ lf = V3(0.5, 0, 0), rf = V3(0.5, 0, 0) })
local TAKE = Rules.TAKE
-- now: общие часы, t: секунда от начала, walk: сколько идёт до места.
function Man.play(i: number, now: number, t: number, walk: number, start: CFrame, u: Body): Out
	local seat = Rules.seat(i)
	local b, phrase = Rules.beat(now)
	local m = Man.mood(b, phrase)
	-- К батуту подходит сзади, с приступки прыгает; к чурбаку сбоку от барабанчиков, садится спиной
	local foot = if i == 1 then CF(0, 0, 4.4) elseif i == 3 then CF(0, 0, 0.1) else CF()
	if i == 3 then
		foot = CF(0, 0, 1.9)
	end
	if t < walk then
		local w = Steps.go(start, seat * foot, clamp((t - 0.04) / (walk - 0.1), 0, 1), u.k, 2.9 * u.k, 0.65, 0.42 * u.k, 0.1)
		return { at = w.at, s = of({ hip = V3(0.06 * w.sway, -0.12 + 0.1 * w.bob, 0), lean = V3(0.12, 0, 0.04 * w.sway), back = V3(0, 0.2 * w.sway, 0), lh = V3(0.4, -1.55, -0.75 * w.sway - 0.2), rh = V3(0.4, -1.55, 0.75 * w.sway - 0.2), lf = w.lf, rf = w.rf, lt = w.lt, rt = w.rt }), o = { quick = true }, name = "walk", soft = 0.14, tools = 0 }
	end
	local e = t - walk
	local tool = i == 2 or i == 4
	local on = if tool then ease((e - Rules.GRIP) / Rules.LIFT) else ease(e / TAKE)
	local out = PLAY[i](b, phrase, u, m, on)
	local o = out.o
	if tool and e < Rules.GRIP + Rules.LIFT then
		-- Наклонился, взялся за ручки, вес пошёл в руки, поднял
		local down = ease(e / (Rules.GRIP * 0.8))
		local tug = bell(e, Rules.GRIP * 0.75, Rules.GRIP, Rules.GRIP + 0.08, Rules.GRIP + 0.3)
		local reach = of({ hip = V3(0, -0.3 - 0.16 * tug, 0.32 + 0.1 * tug), lean = V3(if i == 4 then 0.62 else 0.3, 0, 0), back = V3(if i == 4 then 0.3 else 0.16, 0, 0), look = V3(0, -0.45, 0), lh = V3(0.3, -0.7, -1.2), rh = V3(0.3, -0.7, -1.2), lf = V3(0.6, 0, -0.35), rf = V3(0.6, 0, 0.3), lt = V3(0.15, 0, 0), rt = V3(0.25, 0.1, 0) })
		out.s = mix(mix(REST, reach, down), out.s, on)
		local held = ease((e - 0.06) / (Rules.GRIP - 0.14))
		for side, g in { [-1] = o.lh, [1] = o.rh } :: any do
			g.at, g.w = Man.rest(i, side).Position:Lerp(g.at, on), held
		end
	elseif e < TAKE then
		local v = clamp(e / TAKE, 0, 1)
		if i == 1 or i == 3 then
			-- Прыжок на место дугой
			local to = (out.at :: CFrame).Position
			local p = foot.Position:Lerp(to, ease(v))
			if i == 3 then -- на сиденье опускается в конце: сперва над краем, потом вниз
				p = V3(p.X, foot.Position.Y + (to.Y - foot.Position.Y) * ease((v - 0.45) / 0.55), p.Z)
			end
			p += V3(0, (if i == 1 then 2.6 else 1.1) * 4 * v * (1 - v) * 0.6, 0)
			out.at = CF(p) * CF():Lerp(out.at.Rotation, ease(v))
			o.sunk = true
			out.s = mix(of({ hip = V3(0, -0.3, 0), lh = V3(0.7, 0.9, -0.2), rh = V3(0.7, 0.9, -0.2), lf = V3(0.5, if i == 3 then 1.5 else 0.9, -0.4), rf = V3(0.5, if i == 3 then 1.3 else 0.6, 0.2) }), out.s, ease((v - 0.5) / 0.5))
			if i == 3 then
				local up = V3(0, 0.75 * ease((v - 0.5) / 0.3), 0)
				out.s.lf += up
				out.s.rf += up
			end
		end
	end
	if i == 3 and e >= TAKE then -- сел, и только потом опустил ноги
		local up = V3(0, 0.75 * (1 - ease((e - TAKE - 0.05) / 0.25)), 0)
		out.s.lf += up
		out.s.rf += up
	end
	-- Играет и поглядывает на зрителя: лицо видно из-за рук
	out.s.look += V3((if Rules.ANGLES[i] > 0 then -0.42 else 0.42) * on * (1 - m.hush), 0, 0)
	out.at = seat * (out.at :: CFrame)
	for _, side in { "lh", "rh" } do
		if o[side] then
			o[side].at = seat * (o[side].at :: Vector3)
		end
	end
	return out
end

---------------------------------------------------------------------------
-- Огонёк. pos и rot от костра, лицом к камере (к дороге) или к тому, кого передразнивает.
---------------------------------------------------------------------------
export type Spark = { high: number, yaw: number, pitch: number, roll: number, armL: number, armR: number, curl: number, nod: number, tail: number, size: number, happy: boolean, gone: boolean }
local function yawTo(i: number): number
	-- Место i лежит от костра под углом ANGLES[i] от +Z; лицо у модели -Z
	return Rules.ANGLES[i] + pi
end
-- n: сколько играют, who: кого копирует (0 никого), heat: 0…1 насколько разгорелся.
function Man.spark(b: number, phrase: number, n: number, who: number, heat: number, aim: number): Spark
	local m = Man.mood(b, phrase)
	local out = m.out
	local beat = b % 1
	local hop = abs(sin(b * pi)) -- вверх между долями, внизу на долю
	local side = if math.floor(b) % 2 == 0 then 1 else -1
	local s: Spark = { high = 0.75 * hop * heat, yaw = aim, pitch = 0.12 - 0.2 * hop, roll = 0.24 * side * sin(pi * beat), armL = 0.7 * sin(b * pi), armR = -0.7 * sin(b * pi), curl = 0.4 * sin(b * pi - 0.9), nod = 0.2 * (1 - hop), tail = 0.5 * sin(b * pi - 1.4), size = heat, happy = hop > 0.55, gone = false }
	if b < 20 and who > 0 then
		local a = arm(who, b, phrase, if who == 1 or who == 4 then 0 else -1)
		local r = arm(who, b, phrase, if who == 1 or who == 4 then 0 else 1)
		if who == 1 then -- прыгает вместе с батутчиком
			s.high = 2.6 * sin(pi * clamp((a.since - 0.2) / max(a.since + a.left - 0.2, 0.1), 0, 1)) * heat
			s.armL, s.armR, s.pitch = 1.2 * a.up, 1.2 * a.up, -0.1
		elseif who == 2 then
			s.armL, s.armR = -0.7 + 2.0 * a.up * a.high, -0.7 + 2.0 * r.up * r.high
			s.pitch = 0.3 - 0.35 * max(a.up * a.high, r.up * r.high)
		elseif who == 3 then
			s.armL, s.armR = -0.8 + 1.1 * a.up, -0.8 + 1.1 * r.up
			s.pitch, s.high = 0.35, 0.3 * hop
		else -- хлопает над головой
			s.armL, s.armR = 1.35 - 1.3 * a.up, 1.35 - 1.3 * a.up
			s.roll *= 0.5
		end
	elseif b >= 20 and b < 24 then -- дробь: дрожит и сжимается, потом тянется вверх вместе со всеми
		local low = bell(b, 20, 21.6, 22.1, 22.9)
		s.high, s.roll = -0.9 * low + 1.1 * m.hush, 0.12 * sin(b * 40) * low
		s.armL, s.armR = -0.6 * low + 1.5 * m.hush, -0.6 * low + 1.5 * m.hush
		s.pitch, s.size, s.happy = 0.2 * low - 0.15 * m.hush, heat * (1 - 0.16 * low + 0.1 * m.hush), false
	elseif b >= 24 and not out then
		-- Взлёт: сальто, завис, машет, салют, падает обратно в костёр
		local e = (b - 24) * Rules.BEAT
		local u = clamp(e / 2.7, 0, 1)
		local h = 7.5 + 2.5 * n
		local up = if u < 0.3 then 1 - (1 - u / 0.3) ^ 2 elseif u < 0.62 then 1 else 1 - ((u - 0.62) / 0.38) ^ 2
		s.high = h * up * heat
		s.pitch = -2 * pi * ease((u - 0.05) / 0.3)
		s.yaw = aim + 2 * pi * ease((u - 0.62) / 0.38)
		s.roll = 0.16 * sin(e * 9) * bell(u, 0.35, 0.42, 0.6, 0.66)
		s.armL, s.armR = 1.3, 1.3 + 0.35 * sin(e * 13)
		s.tail, s.happy = 0.8 * sin(e * 11), u > 0.33 and u < 0.62
		s.size = heat * (1 + 0.25 * bell(u, 0.1, 0.35, 0.6, 0.9) - 0.3 * bell(u, 0.88, 0.97, 1.05, 1.2))
	elseif b >= 24 then
		-- Чихнул от удара и погас. Второй удар: вылетает выше прежнего
		local e = (b - 24) * Rules.BEAT
		if e < 2 then
			s.high = 0.5 * exp(-4 * e) - 3.2 * ease((e - 0.25) / 0.35)
			s.armL, s.armR, s.pitch, s.happy = 1.4, 1.4, -0.2 + 0.8 * ease((e - 0.12) / 0.2), false
			s.size = heat * (1 - 0.7 * ease((e - 0.2) / 0.35))
			s.gone = e > 0.62
		else
			local q = e - 2
			local u = clamp(q / 1.9, 0, 1)
			s.high = (6 + 2 * n) * heat * (if u < 0.35 then 1 - (1 - u / 0.35) ^ 2 else 1 - ((u - 0.35) / 0.65) ^ 2)
			s.yaw = aim + 4 * pi * ease(u)
			s.pitch, s.roll, s.armL, s.armR, s.happy = 0, 0, 1.4, 1.4, u > 0.3
			s.size = heat * (1 + 0.45 * bell(u, 0, 0.2, 0.4, 0.9))
		end
	end
	return s
end
Man.yawTo = yawTo
return Man
