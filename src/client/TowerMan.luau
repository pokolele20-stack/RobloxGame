--!strict
-- Ездок на вышке: лезет, стоит у края, висит в гирлянде, бьёт колокол ногами или расплющивается о него, отпускает руки и падает в снег.
-- Всё считается от секунды дела, одинаково у всех на экране. Правила и числа в Shared/Tower.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Rules = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Tower"))
local Stance = require(script.Parent.Stance)
local Steps = require(script.Parent.Steps)

local Man = {}
local V3, CF, A = Vector3.new, CFrame.new, CFrame.Angles
local sin, cos, pi, max, min, exp, clamp = math.sin, math.cos, math.pi, math.max, math.min, math.exp, math.clamp
local of, mix, ease = Stance.of, Stance.mix, Stance.ease
local Y = Rules.AT
type Spec = Stance.Spec
export type Body = { k: number, stand: number, arm: number }
export type Out = { at: CFrame, s: Spec, o: any, name: string, soft: number?, snow: number? }

local function bell(t: number, a: number, b: number, c: number, d: number): number
	return ease((t - a) / (b - a)) * (1 - ease((t - c) / (d - c)))
end
Man.bell = bell
local function hang(b: Body, c: CFrame): CFrame -- c: середина таза в осях вышки
	return Y * c * CF(0, -b.stand, 0)
end
local function air(): any
	return { sunk = true, quick = true }
end
local function long(b: Body): number -- от ладони над головой до таза
	return 3.1 * b.k + 1.72 * b.arm - b.stand
end

---------------------------------------------------------------------------
-- Лестница: рука и нога наискосок, каждая хватает свою ступень
---------------------------------------------------------------------------
local STARTS = 1 -- на какой ступени стопа, когда взялся
local function up(roll: number, e: number): (number, number) -- доля подъёма, испуг
	local _, gulp = Rules.climb(roll, 0)
	local at = Rules.CLIMB * 0.56
	if not gulp or e < at then
		return clamp(e / Rules.CLIMB, 0, 1), 0
	elseif e < at + Rules.GULP then
		return at / Rules.CLIMB, bell(e - at, 0, 0.12, Rules.GULP - 0.2, Rules.GULP)
	end
	return clamp((e - Rules.GULP) / Rules.CLIMB, 0, 1), 0
end
Man.up = up
function Man.climb(roll: number, walk: number, t: number, start: CFrame, b: Body): Out
	local foot = Y * Rules.FOOT * CF(0, 0, 0.5)
	if t < walk then
		local w = Steps.go(start, foot, clamp((t - 0.04) / (walk - 0.12), 0, 1), b.k, 2.9 * b.k, 0.7, 0.42 * b.k, 0.1)
		local look = ease(t / walk)
		return { at = w.at, s = of({ hip = V3(0.06 * w.sway, -0.12 + 0.1 * w.bob, 0), lean = V3(0.12, 0, 0.04 * w.sway), back = V3(0, 0.2 * w.sway, 0), look = V3(0, 0.7 * look, 0), lh = V3(0.4, -1.55, -0.75 * w.sway - 0.2):Lerp(V3(0.1, 0.6, -1.4), ease((look - 0.7) / 0.3)), rh = V3(0.4, -1.55, 0.75 * w.sway - 0.2):Lerp(V3(0.1, 0.6, -1.4), ease((look - 0.7) / 0.3)), lf = w.lf, rf = w.rf, lt = w.lt, rt = w.rt }), o = { quick = true }, name = "walk", soft = 0.15 }
	end
	local e = t - walk
	local all = Rules.climb(roll, 0)
	local u, fear = up(roll, e)
	local H = Rules.RUNG
	local rise = Rules.TOP - 1.0
	local y = u * rise -- сколько поднялся
	local p = y / H
	local over = clamp((e - (all - Rules.OVER)) / Rules.OVER, 0, 1)
	-- Рука держит ступень, пока тело не поднимется на две, потом перехватывает
	local function rung(shift: number): (number, number) -- высота в ступенях, насколько сейчас в воздухе
		local q = (p + shift) / 2
		local k = math.floor(q)
		local w = clamp((q - k - 0.5) / 0.5, 0, 1)
		return (k + ease(w)) * 2 - shift, sin(pi * w)
	end
	local lh, la = rung(0)
	local rh, ra = rung(1)
	local lf, lb = rung(1)
	local rf, rb = rung(0)
	local top = Rules.TOP + 2.6 -- выше ступеней нет, держатся за концы жердей
	local ladder = Rules.LADDER
	local base = CF(0, y, ladder + 0.92 * b.k)
	local shake = fear * 0.05 * sin(e * 43)
	local s: any = of({
		hip = V3(0.13 * sin(p * pi) + shake, -0.12 * b.k + 0.05 * sin(p * 2 * pi), 0.12 - 0.15 * fear),
		lean = V3(0.12 + 0.12 * fear, 0, 0.07 * sin(p * pi)),
		back = V3(0.05, 0.16 * sin(p * pi), shake),
		look = V3(0, 0.45, 0):Lerp(V3(0.75, -0.75, 0.2 + shake * 2), fear),
	})
	local function foot_(r: number, lift: number): Vector3 -- стопа на ступени под телом
		local h = max(0, (r + STARTS) * H - y)
		return V3(0.52, min(h, 2.3 * b.k) / b.k, (-0.76 + 0.4 * lift) / b.k)
	end
	s.lf, s.rf = foot_(lf, lb), foot_(rf, rb)
	s.lt, s.rt = V3(0.4, 0.1, 0), V3(0.4, 0.1, 0)
	local o: any = { quick = true, sunk = true, ground = -50, step = true }
	local function grip(r: number, lift: number, x: number): any
		local h = (r + (if b.k > 0.9 then 3 else 2)) * H
		return { at = Y * V3(0.85 * x, min(h, top), ladder + 0.12 + 0.4 * lift), w = 1 }
	end
	o.lh, o.rh = grip(lh, la, -1), grip(rh, ra, 1)
	-- Вцепился: руки обнимают лестницу
	if fear > 0 then
		o.lh.w, o.rh.w = 1 - fear, 1 - fear
		s.lh, s.rh = V3(-0.25, 0.1, -1.35), V3(-0.25, 0.45, -1.35)
	end
	local at = Y * base
	if over > 0 then
		-- Подтянулся, нога на настил, встал и отряхнул ладони
		local home = Rules.HOME
		local w = ease(over * 1.15)
		local from = base.Position
		local z = from:Lerp(home.Position, w)
		at = Y * CF(z.X, from.Y + (home.Position.Y - from.Y) * ease(over * 1.9), z.Z)
		local stand = of({ hip = V3(0, -0.5 * (1 - ease((over - 0.55) / 0.45)), 0), lean = V3(0.3 * (1 - w), 0, 0), lh = V3(0.1, -0.5, -1.0), rh = V3(0.1, -0.5, -1.0) })
		stand.lf = V3(0.45, 0.9 * bell(over, 0.05, 0.3, 0.35, 0.55), -0.5 * bell(over, 0.1, 0.35, 0.5, 0.9))
		stand.rf = V3(0.45, 1.1 * bell(over, 0.4, 0.6, 0.65, 0.85), 0.5 * bell(over, 0.2, 0.4, 0.55, 0.85))
		s = mix(s, stand, ease(over * 2.2))
		local let = 1 - ease((over - 0.3) / 0.25)
		o.lh = { at = Y * V3(-1.75, Rules.TOP + 3.2, ladder), w = let }
		o.rh = { at = Y * V3(1.75, Rules.TOP + 3.2, ladder), w = let }
	end
	return { at = at, s = s, o = o, name = "climb", soft = 0.12 }
end

---------------------------------------------------------------------------
-- У края
---------------------------------------------------------------------------
function Man.bar(d: number): Vector3
	return V3(0, Rules.rope(d) - Rules.BAR, -d)
end
local function bars(o: any, at: CFrame, b: Body, w: number)
	local x = min(1.12, 0.8 * b.k + 0.27) -- на ширине плеч: уже руки выворачивало
	o.lh = { at = Y * (at * V3(-x, 0, 0)), w = w }
	o.rh = { at = Y * (at * V3(x, 0, 0)), w = w }
end
-- Стоит у края i-м. ready: гусь уже здесь. front: рост переднего.
function Man.wait(i: number, from: number, walk: number, t: number, start: CFrame, b: Body, front: number, ready: number): Out
	local spot = Rules.spot(i)
	if from > 0 then -- передний ушёл, все подвинулись
		start = Y * Rules.spot(from)
		walk = 0.45
	end
	if t < walk then
		local w = Steps.go(start, Y * spot, clamp((t - 0.04) / (walk - 0.1), 0, 1), b.k, 2.9 * b.k, 0.6, 0.42 * b.k, 0.1)
		return { at = w.at, s = of({ hip = V3(0.06 * w.sway, -0.12 + 0.1 * w.bob, 0), lean = V3(0.12, 0, 0.04 * w.sway), back = V3(0, 0.2 * w.sway, 0), lh = V3(0.4, -1.55, -0.75 * w.sway - 0.2), rh = V3(0.4, -1.55, 0.75 * w.sway - 0.2), lf = w.lf, rf = w.rf, lt = w.lt, rt = w.rt }), o = { quick = true }, name = "walk", soft = 0.15 }
	end
	local e = t - walk
	local c = e % 5.2
	local take = ease((e - 0.1) / 0.35)
	local o: any = { quick = true }
	local s: any = of({ hip = V3(0, -0.12, 0), lf = V3(0.5, 0, 0.1), rf = V3(0.5, 0, -0.15) })
	local bounce = max(0, sin(e * 5.5)) -- мнётся, коленки вместе
	if i == 1 then
		local peek = bell(c, 0.6, 1.0, 1.7, 2.0) -- глянул вниз, отшатнулся
		local back = bell(c, 1.75, 1.95, 2.2, 2.6)
		local wave = bell(c, 3.0, 3.3, 4.4, 4.8)
		s.hip += V3(0, -0.12 * bounce, 0.25 * back + 0.35 * peek) -- выглядывает под ручкой, головой в неё не лезет
		s.lean = V3(0.16 * peek - 0.2 * back, 0, 0.05 * sin(e * 2.1))
		s.look = V3(-0.5 * wave, -0.75 * peek + 0.35 * back, 0)
		s.lt, s.rt = V3(-0.25 * bounce, 0, 0), V3(-0.25 * bounce, 0.15 * bounce, 0)
		-- Ждёт гуся: руки вверху, хватает воздух; прилетел, взялся
		s.lh, s.rh = V3(0.35, 1.45, -0.25 + 0.15 * sin(e * 7)), V3(0.35, 1.45, -0.25 - 0.15 * sin(e * 7))
		s.rh = s.rh:Lerp(V3(0.95 + 0.3 * sin(e * 12), 1.3, 0), wave)
		bars(o, CF(Man.bar(Rules.FROM)), b, take * ready)
		o.rh.w *= 1 - wave
		return { at = Y * spot, s = s, o = o, name = "wait", soft = 0.18 }
	end
	-- Сзади: ладони на плечах переднего, выглядывает сбоку, подпрыгивает от нетерпения
	local side = if i == 2 then 1 else -1
	local peep = bell(c, 0.5, 0.9, 2.0, 2.4)
	local wave = bell(c, 3.2, 3.5, 4.5, 4.9)
	s.hip += V3(0.32 * peep * side, -0.16 * bounce, 0)
	s.lean = V3(0.12, 0, 0.22 * peep * side)
	s.look = V3(-0.3 * peep * side - 0.9 * wave * side, 0.1, 0.1 * peep * side)
	s.lh, s.rh = V3(0.2, 0.2, -1.5), V3(0.2, 0.2, -1.5)
	local ahead = Rules.spot(i - 1)
	o.lh = { at = Y * (ahead * V3(-0.48 * front, 2.8 * front, 0.62 * front)), w = take }
	o.rh = { at = Y * (ahead * V3(0.48 * front, 2.8 * front, 0.62 * front)), w = take }
	local free = if side > 0 then "rh" else "lh"
	o[free].w *= 1 - wave
	s[free] = (s[free] :: Vector3):Lerp(V3(0.95 + 0.3 * sin(e * 12), 1.3, 0), wave)
	return { at = Y * spot, s = s, o = o, name = "wait", soft = 0.18 }
end

---------------------------------------------------------------------------
-- Гирлянда
---------------------------------------------------------------------------
-- Где руки звена i и как оно наклонено. bodies: рост каждого.
function Man.link(n: number, i: number, t: number, bodies: { Body }): (Vector3, CFrame, number)
	local d, v = Rules.gone(n, t)
	local hand = Man.bar(d)
	local rot, angle = CF(), 0
	for k = 1, i do
		local b = bodies[k]
		local fwd, side = Rules.swing(n, k, t)
		local size = long(b) + b.stand - 0.45 * b.k -- до стоп, за них держится следующий
		-- Нижний не уходит под снег: его волочит, ноги отстают
		local room = hand.Y - 0.35
		if t < Rules.stop(n) and size * cos(fwd) > room then
			fwd = -math.acos(clamp(room / size, 0, 1))
		end
		rot, angle = A(fwd, 0, side), fwd
		if k < i then
			hand += rot:VectorToWorldSpace(if k > 1 then V3(0, 0.3 * b.k - size, 1.2 * b.k) else V3(0, -size, 0))
		end
	end
	return hand, rot, v
end
local function pocket(b: Body, hand: Vector3, rot: CFrame, i: number): CFrame -- таз висящего. Кто держит за ноги, висит чуть сзади: пятки перед носом, а не в голове
	return CF(hand) * rot * (if i > 1 then CF(0, -long(b) + 0.3 * b.k, 1.2 * b.k) else CF(0, -long(b), 0))
end
local function dangle(n: number, i: number, t: number, v: number): Spec
	local s = t - Rules.JUMP
	local held = i < n -- за ноги держатся: ноги вместе
	local kick = sin(s * 11)
	local free = if held then 0 else 1
	local start = 1 - ease((s - 0.9) / 0.6) -- первую секунду бежит по воздуху
	local fast = ease(v / 40)
	local hop = 0.9 * bell(s - Rules.YANK * (i - 1), -0.04, 0.04, 0.25, 0.5) -- поджал ноги, срываясь с края
	local flap = 0.1 * sin(s * 17 + i) * fast
	return of({
		back = V3(-0.12 * fast, 0.1 * sin(s * 1.9 + i), 0), look = V3(0.35 * sin(s * 1.3 + i * 2), 0.25 + 0.2 * sin(s * 2.3), 0.1 * sin(s * 1.9)),
		lh = V3(0.12, 1.7, -0.1), rh = V3(0.12, 1.7, -0.1),
		lf = V3(0.38 + 0.12 * free, 0.1 + hop + free * (0.5 * start * max(0, kick) + 0.12), free * (0.75 * start * kick + 0.18 * sin(s * 5.2)) + 0.25 * fast + flap),
		rf = V3(0.38 + 0.12 * free, 0.1 + hop + free * (0.5 * start * max(0, -kick) + 0.12), free * (-0.75 * start * kick - 0.18 * sin(s * 5.2)) + 0.25 * fast - flap),
		lt = V3(0.1, 0.6, 0), rt = V3(0.1, 0.6, 0),
	})
end
local function ankles(o: any, hand: Vector3, rot: CFrame, front: number, k: number)
	local x = 0.8 * front + 0.38 * k -- ладони обхватывают щиколотки снаружи, а не проходят в них
	o.lh = { at = Y * (CF(hand) * rot * V3(-x, 0, 0.1)), w = 1 }
	o.rh = { at = Y * (CF(hand) * rot * V3(x, 0, 0.1)), w = 1 }
end

-- Рывок в упор кладёт гирлянду вниз: поджал ноги, остаток пролетает над снегом.
local function skim(b: Body, c: CFrame, s: any): CFrame
	local up = max(0, c.UpVector.Y)
	local need = 0.3 + 1.0 * (1 - up) * b.k - (c.Position.Y - b.stand * up)
	if need <= 0 then
		return c
	end
	local tuck = min(need, 1.5 * b.k) * clamp((up - 0.8) / 0.2, 0, 1) -- лёжа колени не поджимает: они смотрят в снег
	s.lf += V3(0, tuck / b.k, -0.3 * tuck)
	s.rf += V3(0, tuck / b.k, -0.3 * tuck)
	return c + V3(0, need - tuck, 0)
end
local function drive(n: number, i: number, t: number, bodies: { Body }, ready: number): Out
	local b = bodies[i]
	local front = if i > 1 then bodies[i - 1].k else 1
	local o = air()
	local away = Rules.JUMP + Rules.YANK * (i - 1)
	local spot = Rules.spot(i)
	if t < away then
		-- Раз: осел назад, два: качнулся, три: шагнул с края
		local crouch = bell(t, 0.02, 0.4, 0.5, 0.8)
		local go = ease((t - 0.62) / (away - 0.62))
		local s = of({ hip = V3(0, -0.15 - 0.55 * crouch, 0.55 * crouch - 0.5 * go), lean = V3(-0.1 * crouch + 0.22 * go, 0, 0), back = V3(0.25 * crouch, 0, 0), look = V3(0, 0.15 - 0.3 * crouch, 0), lh = V3(0.2, 1.4, -0.4), rh = V3(0.2, 1.4, -0.4), lf = V3(0.5, 0, 0.1), rf = V3(0.5, 0.8 * go, -0.15 - 0.9 * go), lt = V3(0, 0.5 * go, 0), rt = V3(0, 0.3 * go, 0) })
		o.sunk = false
		if i == 1 then
			bars(o, CF(Man.bar((Rules.gone(n, t)))), b, ready)
		else
			local ahead = Rules.spot(i - 1) * CF(0, -0.35 * crouch, 0.4 * crouch - (0.4 + Rules.BACK) * go)
			o.lh = { at = Y * (ahead * V3(-0.48 * front, 2.8 * front, 0.62 * front)), w = 1 - go }
			o.rh = { at = Y * (ahead * V3(0.48 * front, 2.8 * front, 0.62 * front)), w = 1 - go }
		end
		return { at = Y * spot * CF(0, 0, -(0.35 + Rules.BACK) * go), s = s, o = o, name = "ready", soft = 0.12 }
	end
	local hand, rot, v = Man.link(n, i, t, bodies)
	local c = pocket(b, hand, rot, i)
	local s = dangle(n, i, t, v)
	local u = clamp((t - away) / (0.34 + 0.1 * (i - 1)), 0, 1)
	if u < 1 then
		-- Сдёрнуло с края: сперва вперёд, потом вниз, иначе прошёл бы сквозь настил
		local a = spot * CF(0, b.stand - 0.2, -0.35 - Rules.BACK)
		local wz, wy = ease(u), ease((u - 0.28) / 0.44) -- ныряет под переднего, а не сквозь него
		local p = V3(c.X * wz, a.Y + (c.Y - a.Y) * wy, a.Z + (c.Z - a.Z) * wz)
		c = CF(p) * CF():Lerp(c.Rotation, ease(u)) * (if i > 1 then A(-0.9 * sin(pi * u), 0, 0) else CF())
	end
	if i == 1 then
		bars(o, CF(hand), b, 1)
		-- Один: посередине пути поджал колени и машет лагерю
		if n == 1 then
			local e = t - Rules.JUMP
			local wave = bell(e, 2.1, 2.4, 3.9, 4.2)
			local tuck = bell(e, 1.5, 1.8, 4.1, 4.5)
			s.lh = s.lh:Lerp(V3(1.35 + 0.25 * sin(e * 13), 0.95, -0.1), wave)
			o.lh.w = 1 - wave
			s.look = s.look:Lerp(V3(1.1, 0, 0), wave)
			s.lf, s.rf = s.lf:Lerp(V3(0.5, 1.7, -1.1), tuck), s.rf:Lerp(V3(0.5, 1.9, -0.9), tuck)
			c *= A(0, 0.35 * wave, 0.12 * wave)
		end
	else
		ankles(o, hand, rot, front, b.k)
		if u < 1 then
			o.lh.w, o.rh.w = ease((u - 0.35) / 0.4), ease((u - 0.35) / 0.4)
		end
	end
	if i > 1 and i == n then
		local brace = 1.1 * ease((t - Rules.stop(n) + 0.22) / 0.2) -- видит упор и поджимает ноги заранее
		s.lf += V3(0, brace, -0.3 * brace)
		s.rf += V3(0, brace, -0.3 * brace)
		if t >= Rules.stop(n) then
			c = skim(b, c, s)
		end
	end
	return { at = hang(b, c), s = s, o = o, name = "zip", soft = 0.1, snow = if hand.Y < 6 and i > 1 then 0 else nil }
end

---------------------------------------------------------------------------
-- Колокол и копна
---------------------------------------------------------------------------
-- e: секунда от удара. Колокол качается, к нему прилипают.
function Man.gong(e: number): CFrame
	return CF(0, Rules.BELLTOP, Rules.BELL.Z) * A(Rules.ring(e), 0, 0)
end
local DIZZY = of({ lean = V3(-0.1, 0, 0), back = V3(0.25, 0, 0), lh = V3(0.9, -1.4, 0.7), rh = V3(0.9, -1.4, 0.7), lf = V3(0.7, 1.75, -1.75), rf = V3(0.7, 1.75, -1.75), lt = V3(0.35, -0.7, 0), rt = V3(0.35, -0.7, 0) })
local function flip(n: number, e: number, bodies: { Body }): Out
	local b = bodies[1]
	local o = air()
	local hand, rot = Man.link(n, 1, Rules.hit(n), bodies)
	local c0 = pocket(b, hand, rot, 1)
	local land = Rules.LANDS[1]
	local AIR = 0.92
	if e < AIR then
		local hold = 1 - ease((e - 0.03) / 0.07)
		local u = clamp((e - 0.05) / (AIR - 0.05), 0, 1)
		local p = c0.Position:Lerp(land + V3(0, b.stand - 0.35 * b.k, 0), u) + V3(0, 4 * 3.2 * u * (1 - u), 0)
		local tuck = bell(u, 0.12, 0.35, 0.6, 0.85)
		local s = mix(of({ lh = V3(0.12, 1.7, -0.1), rh = V3(0.12, 1.7, -0.1), lf = V3(0.6, 0.55, -0.1), rf = V3(0.6, 0.55, -0.1) }), of({ back = V3(0.5, 0, 0), look = V3(0, -0.3, 0), lh = V3(0.2, -0.9, -1.1), rh = V3(0.2, -0.9, -1.1), lf = V3(0.42, 1.75, -0.95), rf = V3(0.42, 1.75, -0.95) }), tuck)
		s = mix(s, of({ lh = V3(1.2, 0.8, 0), rh = V3(1.2, 0.8, 0), lf = V3(0.55, 0, 0), rf = V3(0.55, 0, 0) }), ease((u - 0.75) / 0.25))
		bars(o, CF(hand), b, hold)
		return { at = hang(b, CF(p) * A(1.42 + (2 * pi - 1.42) * ease(u * 1.02), 0, 0)), s = s, o = o, name = "flip", soft = 0.1 }
	end
	-- Приземлился и бежит задом, руки мельницей
	local q = e - AIR
	local out = Rules.OUTS[1]
	local RUN = 0.95
	if q < RUN then
		local w = Steps.go(Y * CF(land), Y * CF(out), 1 - (1 - q / RUN) ^ 1.25, b.k, 1.75 * b.k, 0.55, 0.45 * b.k, 0.3, true)
		local mill = q * 15
		return { at = w.at, s = of({ hip = V3(0.05 * w.sway, -0.5 * exp(-5 * q) - 0.2 + 0.08 * w.bob, 0.15), lean = V3(-0.28 + 0.1 * sin(mill), 0, 0.08 * w.sway), back = V3(0.15, 0.1 * w.sway, 0), look = V3(0, 0.25, 0), lh = V3(0.75, 1.3 * sin(mill), 1.3 * cos(mill)), rh = V3(0.75, 1.3 * sin(mill + 2.4), 1.3 * cos(mill + 2.4)), lf = w.lf, rf = w.rf, lt = w.lt, rt = w.rt }), o = { quick = true }, name = "back", soft = 0.12 }
	end
	q -= RUN
	-- Замер, поглядел на колокол, взлетел от радости
	local s = Stance.play({
		hip = { { 0, V3(0, -0.35, 0.1) }, { 0.35, V3(0, -0.05, 0) }, { 0.75, V3(0, -0.85, 0) }, { 0.92, V3(0, 0, 0) }, { 1.0, V3(0, 1.3, 0) }, { 1.17, V3(0, 1.75, 0) }, { 1.38, V3(0, 0, 0) }, { 1.5, V3(0, -0.5, 0) }, { 1.75, V3(0, 0, 0) } },
		lean = { { 0, V3(-0.15, 0, 0) }, { 0.35, V3(0, 0, 0) }, { 0.75, V3(0.2, 0, 0) }, { 1.17, V3(-0.15, 0, 0) }, { 1.5, V3(0, 0, 0) } },
		look = { { 0, V3(0, 0.3, 0) }, { 0.75, V3(0, 0.45, 0) }, { 1.17, V3(0, 0.5, 0) }, { 1.75, V3(0, 0.15, 0) } },
		lh = { { 0, V3(1.2, 0.2, 0.2) }, { 0.35, V3(0.6, -1.2, 0) }, { 0.75, V3(0.6, -0.9, 0.9) }, { 1.12, V3(0.9, 1.6, 0) }, { 1.5, V3(0.95, 1.3, 0) }, { 1.9, V3(0.4, -1.9, 0) } },
		rh = { { 0, V3(1.2, -0.2, 0.2) }, { 0.35, V3(0.6, -1.2, 0) }, { 0.75, V3(0.6, -0.9, 0.9) }, { 1.1, V3(0.4, 1.8, 0) }, { 1.5, V3(0.5, 1.5, 0) }, { 1.9, V3(0.4, -1.9, 0) } },
		lf = { { 0, V3(0.45, 0, 0) }, { 0.92, V3(0.45, 0, 0) }, { 1.0, V3(0.45, 1.3, 0) }, { 1.17, V3(0.6, 2.4, 0.5) }, { 1.38, V3(0.5, 0, 0) } },
		rf = { { 0, V3(0.45, 0, 0) }, { 0.92, V3(0.45, 0, 0) }, { 1.0, V3(0.45, 1.3, 0) }, { 1.17, V3(0.6, 2.1, 0.2) }, { 1.38, V3(0.5, 0, 0) } },
		lt = { { 0, Vector3.zero }, { 0.95, V3(0, 0.6, 0) }, { 1.3, Vector3.zero } }, rt = { { 0, Vector3.zero }, { 0.95, V3(0, 0.6, 0) }, { 1.3, Vector3.zero } },
	}, q)
	return { at = Y * CF(out), s = s, o = { quick = true }, name = "yes", soft = 0.12 }
end
-- Сорвался рано: прилип к колоколу лепёшкой, дрожит вместе с ним, сполз, сел, в голове звон.
local function splat(n: number, e: number, bodies: { Body }): Out
	local b = bodies[1]
	local o = air()
	local STICK, SIT = 1.15, 1.85
	local flat_ = of({ look = V3(0.9, 0, 0), lh = V3(1.6, 0.75, -0.25), rh = V3(1.55, 0.95, -0.25), lf = V3(1.25, 0.35, -0.2), rf = V3(1.3, 0.2, -0.2), lt = V3(0.8, 0.2, 0), rt = V3(0.8, 0.2, 0) })
	local ground = CF(0, 0, -(Rules.LONG + 1.6))
	if e < STICK then
		local buzz = 0.09 * exp(-1.6 * e) * sin(e * 70)
		local c = Man.gong(e) * CF(buzz, 10.5 - Rules.BELLTOP - 0.9 * ease((e - 0.5) / 0.65), 2.75 + 0.25 * b.k)
		return { at = hang(b, c * A(-0.1, 0, buzz)), s = flat_, o = o, name = "splat", soft = 0.06 }
	end
	local c1 = Man.gong(STICK) * CF(0, 9.6 - Rules.BELLTOP, 2.75 + 0.25 * b.k)
	local sit = ground * CF(0, b.stand - 1.56 * b.k, 0)
	if e < SIT then -- отклеился: сперва голова и руки, потом весь
		local u = (e - STICK) / (SIT - STICK)
		local p = c1.Position:Lerp(sit.Position, u) + V3(0, 9 * u * (1 - u) * 0.6, 0)
		return { at = hang(b, CF(p) * A(0.5 * sin(pi * u), 0, 0.25 * sin(pi * u))), s = mix(flat_, DIZZY, ease(u * 1.6)), o = o, name = "peel", soft = 0.1 }
	end
	local q = e - SIT
	if q < 1.25 then
		local w = q * 6.2
		local daze = 1 - ease((q - 0.75) / 0.35)
		local shake = bell(q, 0.85, 0.92, 1.1, 1.22)
		local dip = 0.3 * exp(-6 * q) * math.abs(cos(11 * q)) * (1 - ease(1 - q * 12)) -- шлёпнулся и подпрыгнул
		local s: any = table.clone(DIZZY)
		s.look = V3(0.4 * cos(w) * daze + 0.8 * sin(q * 34) * shake, -0.1 + 0.3 * sin(w) * daze, 0.35 * cos(w + 1) * daze)
		s.back += V3(0.12 * sin(w) * daze, 0, 0.16 * cos(w) * daze)
		return { at = hang(b, sit * CF(0, dip, 0)), s = s, o = o, name = "sat", soft = 0.12 }
	end
	local u = clamp((q - 1.25) / 0.7, 0, 1)
	local s = mix(DIZZY, of({ hip = V3(0, -0.3 * (1 - u), 0), lean = V3(0.35 * (1 - u), 0, 0), lh = V3(0.6, -1.2, -0.3), rh = V3(0.1, 1.15, -0.35), look = V3(0, -0.2, 0.2), lf = V3(0.55, 0, 0.1), rf = V3(0.55, 0, -0.1) }), ease(u * 1.3))
	local r = ease(u)
	s.lf, s.rf = V3(0.7 - 0.15 * r, 1.75 * (1 - r), -1.75 * (1 - r)), V3(0.7 - 0.15 * r, 1.75 * (1 - r), -1.75 * (1 - r)) -- стопы стоят, тело поднимается над ними
	local p = sit.Position:Lerp((ground * CF(0, b.stand, -1.75 * b.k)).Position, r)
	return { at = hang(b, CF(p)), s = s, o = o, name = "rise", soft = 0.14 }
end
-- Пролетел под колоколом: рыбкой в копну, пропахал, вынул голову, сел, съехал вбок и встал.
local function heap(n: number, i: number, e: number, bodies: { Body }): Out -- e: секунда от срыва
	local b = bodies[i]
	local o = air()
	local slip = Rules.stop(n) + Rules.SLIP
	local hand, rot = Man.link(n, i, slip, bodies)
	local c0 = pocket(b, hand, rot, i)
	local land, out = Rules.LANDS[i], Rules.OUTS[i]
	local function on(x: number, z: number, high: number): Vector3
		return V3(x, Rules.pile(x, -z) + high, z)
	end
	local AIR, PLOW = 0.62, 0.55
	local fly = of({ back = V3(-0.2, 0, 0), look = V3(0, 0.7, 0), lh = V3(0.4, 1.7, -0.1), rh = V3(0.4, 1.7, -0.1), lf = V3(0.6, 0.2, 0.4), rf = V3(0.6, 0.1, -0.2), lt = V3(0, 0.8, 0), rt = V3(0, 0.8, 0) })
	local dig = on(land.X, land.Z - 5, 0.15)
	if e < AIR then
		local u = e / AIR
		local go = if n > 2 then (if i == 2 then 1 - (1 - u) ^ 1.4 else u ^ 1.5) else u -- второй уходит вперёд, третий чуть отстаёт: не налетает на него
		local p = c0.Position:Lerp(on(land.X, land.Z, 0.75 * b.k), go) + V3(0, 4 * (if i == 2 and n > 2 then 2.1 elseif i == 2 then 1.1 else 0.3) * u * (1 - u) - (if i == 2 then 1.1 * bell(u, 0, 0.16, 0.3, 0.6) else 0), 0) -- сперва вниз из-под ног переднего
		local r = c0.Rotation:Lerp(A(-1.62, 0, 0), ease(u * 1.3))
		local s = mix(dangle(n, n, slip, 40), fly, ease(u * 3))
		local spread = bell(u, 0, 0.12, 0.3, 0.6) -- отпустил ноги переднего и развёл руки, чтобы не задеть его
		s.lh, s.rh = s.lh:Lerp(V3(1.5, 0.4, 0.2), spread), s.rh:Lerp(V3(1.5, 0.4, 0.2), spread)
		return { at = hang(b, skim(b, CF(p) * r * A(0, 0.9 * sin(pi * u) * (if i == 2 then 1 else -1), 0), s)), s = s, o = o, name = "dive", soft = 0.1 }
	end
	local q = e - AIR
	local tail = of({ look = V3(0, 0.2, 0), lh = V3(0.7, 1.4, 0), rh = V3(0.7, 1.4, 0), lf = V3(0.45, 0.55, 0.5), rf = V3(0.45, 0.4, -0.5), lt = V3(0, 0.6, 0), rt = V3(0, 0.6, 0) })
	local OUT, SIT, GO, STOP = 1.05, 1.55, 2.15, 2.8
	if q < OUT then
		local w = 1 - (1 - clamp(q / PLOW, 0, 1)) ^ 2
		local p = on(land.X, land.Z, 0.75 * b.k):Lerp(dig, w)
		local kick = sin(q * 15) * ease((q - 0.3) / 0.15)
		local s = mix(fly, tail, ease((q - 0.1) / 0.3))
		s.lf += V3(0, 0.3 * max(0, kick), 0.5 * kick)
		s.rf += V3(0, 0.3 * max(0, -kick), -0.5 * kick)
		return { at = hang(b, CF(p) * A(-1.62 - 0.75 * ease((q - 0.25) / 0.3) + 0.06 * kick, 0, 0.1 * kick)), s = s, o = o, name = "plow", soft = 0.1, snow = 1 }
	end
	local way = (out - dig) * V3(1, 0, 1)
	local face = CFrame.lookAt(Vector3.zero, way)
	local sit = CF(on(dig.X, dig.Z, b.stand - 1.75 * b.k)) * face
	if q < SIT then
		local u = (q - OUT) / (SIT - OUT)
		local p = dig:Lerp(sit.Position, u) + V3(0, 4 * 1.8 * u * (1 - u), 0)
		return { at = hang(b, CF(p) * A(-2.37, 0, 0):Lerp(face, ease(u * 1.15))), s = mix(tail, DIZZY, ease((u - 0.3) / 0.6)), o = o, name = "pull", soft = 0.1, snow = 1 }
	end
	local s: any = table.clone(DIZZY)
	if q < STOP then
		local r = ease((q - GO) / (STOP - GO))
		local x, z = dig.X + (out.X - dig.X) * r, dig.Z + (out.Z - dig.Z) * r
		local a, c = on(x, z, 0), on(x + way.X * 0.03, z + way.Z * 0.03, 0)
		local slope = CFrame.lookAt(a, c)
		local lie = CF(a) * face:Lerp(slope.Rotation, bell(q, GO, GO + 0.15, STOP - 0.15, STOP))
		local h = q - SIT
		local shake = bell(h, 0.12, 0.2, 0.42, 0.55)
		local whee = bell(q, GO - 0.1, GO + 0.12, STOP - 0.12, STOP + 0.1)
		s.look = V3(0.85 * sin(h * 34) * shake, 0.1, 0.3 * sin(h * 34 + 1) * shake)
		s.back += V3(0, 0.3 * sin(h * 34 + 0.5) * shake, 0)
		s.lh, s.rh = s.lh:Lerp(V3(0.7, 1.6, 0.2 * sin(q * 14)), whee), s.rh:Lerp(V3(0.7, 1.6, -0.2 * sin(q * 14)), whee)
		return { at = hang(b, lie * CF(0, b.stand - 1.75 * b.k, 0)), s = s, o = o, name = "sat", soft = 0.12, snow = if h < 0.28 then 1 else nil }
	end
	local u = clamp((q - STOP - 0.05) / 0.5, 0, 1)
	local on_ = CF(out) * face
	local p = (on_ * CF(0, b.stand - 1.75 * b.k, 0)).Position:Lerp((on_ * CF(0, b.stand, -1.75 * b.k)).Position, ease(u))
	local s2: any = mix(DIZZY, of({ lean = V3(0.3 * (1 - u), 0, 0), lh = V3(0.6, -1.4, -0.2), rh = V3(0.6, -1.4, -0.2) }), ease(u * 1.2))
	local r = ease(u)
	s2.lf, s2.rf = V3(0.7 - 0.15 * r, 1.75 * (1 - r), -1.75 * (1 - r)), V3(0.7 - 0.15 * r, 1.75 * (1 - r), -1.75 * (1 - r))
	return { at = hang(b, CF(p) * face), s = s2, o = o, name = "rise", soft = 0.14 }
end
function Man.zip(n: number, i: number, t: number, roll: number, bodies: { Body }, ready: number): Out
	local hit = Rules.hit(n)
	if i == 1 then
		if t < hit then
			return drive(n, i, t, bodies, ready)
		end
		return if Rules.ending(roll) == "flip" then flip(n, t - hit, bodies) else splat(n, t - hit, bodies)
	end
	local slip = Rules.stop(n) + Rules.SLIP
	return if t < slip then drive(n, i, t, bodies, ready) else heap(n, i, t - slip, bodies)
end

---------------------------------------------------------------------------
-- Отпустил руки в пути: машет крыльями, пузом в снег, поднял большой палец, встал
---------------------------------------------------------------------------
function Man.fall(n: number, i: number, at0: number, bodies: { Body }): (Vector3, Vector3, number)
	local b = bodies[i]
	local hand, rot, v = Man.link(n, i, at0, bodies)
	local c = pocket(b, hand, rot, i).Position
	local long_ = clamp(math.sqrt(max(0.5, c.Y - 0.5) / 30), 0.25, 1)
	return c, V3(c.X, 0, c.Z - v * 0.55 * long_), long_
end
function Man.drop(n: number, i: number, at0: number, t: number, bodies: { Body }): Out
	local b = bodies[i]
	local o = air()
	local c, land, AIR = Man.fall(n, i, at0, bodies)
	local lie = CF(land + V3(0, 0.42 * b.k, 0)) * A(-1.57, 0, 0)
	local star = of({ look = V3(0.5, 0.1, 0), lh = V3(1.6, 0.9, 0), rh = V3(1.6, 0.9, 0), lf = V3(1.2, 0.3, 0.1), rf = V3(1.2, 0.3, 0.1), lt = V3(0.4, 0.4, 0), rt = V3(0.4, 0.4, 0) })
	if t < AIR then
		local u = t / AIR
		local _, rot = Man.link(n, i, at0, bodies)
		local p = V3(c.X, c.Y + (lie.Y - c.Y) * u * u, c.Z + (land.Z - c.Z) * u)
		local s = of({ look = V3(0, -0.2, 0), back = V3(-0.2, 0, 0), lh = V3(1.4, 0.8 * sin(t * 26), 0.3), rh = V3(1.4, 0.8 * sin(t * 26), 0.3), lf = V3(0.6, 0.6 * max(0, sin(t * 19)), 0.8 * sin(t * 19)), rf = V3(0.6, 0.6 * max(0, -sin(t * 19)), -0.8 * sin(t * 19)) })
		return { at = hang(b, CF(p) * rot:Lerp(lie.Rotation, ease((u - 0.2) / 0.7))), s = mix(s, star, ease((u - 0.8) / 0.2)), o = o, name = "fall", soft = 0.1 }
	end
	local e = t - AIR
	local dip = 0.4 * exp(-6 * e) * cos(13 * e)
	if e < 1.5 then
		local s: any = table.clone(star)
		local thumb = bell(e, 0.55, 0.8, 1.25, 1.5) -- жив: рука вверх из снега
		s.rh = s.rh:Lerp(V3(0.4, 0.3, 1.7), thumb)
		return { at = hang(b, lie * CF(0, 0, 0.7 * dip)), s = s, o = o, name = "flat", soft = 0.1, snow = 1 }
	end
	local u = clamp((e - 1.5) / 0.95, 0, 1)
	local p = lie.Position:Lerp(land + V3(0, b.stand, 0.6), ease(u))
	local shake = bell(e, 2.3, 2.38, 2.6, 2.75)
	local s = mix(star, of({ lh = V3(0.6, -1.5, -0.4), rh = V3(0.6, -1.5, -0.4), lf = V3(0.55, 0, -0.3), rf = V3(0.55, 0, 0.3), look = V3(0.8 * sin(e * 34) * shake, 0, 0) }), ease(u * 1.4))
	s.lf += V3(0, 0.6 * sin(pi * u), 0)
	return { at = hang(b, CF(p) * A(-1.57 * (1 - ease(u * 1.1)), 0, 0)), s = s, o = o, name = "rise", soft = 0.14, snow = if e < 2.45 then 1 else nil }
end
return Man
