--!strict
-- Щекотун у пяток короля йети: крадётся, щекочет, притворяется, летит от чиха, сидит в охапке вместо мишки, взлетает от хохота, сползает по животу.
-- Поза считается от секунды дела и смеха, одинаково у всех на экране.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Rules = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Doze"))
local Stance = require(script.Parent.Stance)
local Steps = require(script.Parent.Steps)
local Yeti = require(script.Parent.DozeYeti)

local Man = {}
local V3, CF, A = Vector3.new, CFrame.new, CFrame.Angles
local sin, cos, pi, max, exp, clamp = math.sin, math.cos, math.pi, math.max, math.exp, math.clamp
local of, mix, ease = Stance.of, Stance.mix, Stance.ease
local bell = Yeti.bell
local Y, K = Rules.AT, Rules.K
type Spec = Stance.Spec
-- Что видит поза: смех, где подошва, где морда, кого держат.
export type Scene = { now: number, laugh: number, sole: CFrame?, face: Vector3, eye: number?, kick: number } -- eye: секунда с тех пор, как приоткрыл глаз
export type Out = { at: CFrame, s: Spec, o: any, name: string, soft: number?, feather: CFrame?, fist: number?, snow: number?, mound: number? } -- mound: сугроб, из которого торчат ноги. feather: перо в руке, единичное: просто в кулаке, fist: насколько уже в кулаке, а не там, где сказано, snow: сколько снега на голове

local TICKLE = of({ hip = V3(0, -0.42, 0), lean = V3(0.2, 0, 0), back = V3(0.12, 0, 0), lf = V3(0.62, 0, 0.35), rf = V3(0.6, 0, -0.45), lt = V3(0.25, 0, 0), rt = V3(0.1, 0, 0), lh = V3(0.2, 0.3, -0.95), rh = V3(0.4, -0.6, -1.4) })
-- Наружный щекочет с колена, пониже: из-за него видно и подошву, и соседа.
local KNEEL = of({ hip = V3(0, -1.08, 0.05), lean = V3(0.12, 0, 0), back = V3(0.15, 0, 0), lf = V3(0.6, 0, -0.7), rf = V3(0.5, 0, 0.8), rt = V3(0, 0.9, 0), lh = V3(0.2, 0.3, -0.95), rh = V3(0.4, -0.6, -1.4) })
local function base(i: number): Spec
	local s = if i > 2 then KNEEL else TICKLE
	return if i % 2 == 1 then Stance.flip(s) else s
end
local LONG = 3.25 -- от ладони до кончика пера

-- Перо в кулаке: tip куда достаёт кончик.
local function feather(hand: Vector3, tip: Vector3): CFrame
	local up = (tip - hand).Unit
	local flat = up:Cross(V3(0, 1, 0))
	local side = (if flat.Magnitude > 0.1 then flat.Unit else V3(1, 0, 0)):Cross(up) -- опахало стоит ребром к земле: сбоку видно всё перо
	return CFrame.fromMatrix(hand, side, up, side:Cross(up)) * CF(0, -0.3, 0)
end
-- Куда мажет перо по подошве: сверху вниз и поперёк, у каждого своя манера.
local function stroke(i: number, t: number, laugh: number): Vector3
	local w = 8 + 6 * laugh -- чем громче хохот, тем он старательнее
	local manner = i % 4
	local low = V3(0, if i > 2 then -0.9 else 0, 0)
	if manner == 1 then
		return V3(0.5 * sin(t * w * 0.5), 1.35 * sin(t * w), 0) + low
	elseif manner == 2 then
		return V3(1.15 * sin(t * w), 1.1 * sin(t * w * 0.31) + 0.35, 0) -- поперёк, от пятки до пальцев и обратно
	elseif manner == 3 then
		return V3(0.75 * cos(t * w * 0.9), 0.75 * sin(t * w * 0.9) - 0.3, 0) + low -- кругами
	end
	return V3(0.2 * sin(t * 2), 0.4 + 0.9 * sin(t * w * 1.4) ^ 3, 0) + low -- тычками
end

-- Дуга считается раз на дорогу.
local arcs: { [string]: { from: Vector3, arc: Vector3 } } = {}
local function around(key: string, from: CFrame, to: CFrame): Vector3
	local old = arcs[key]
	if old and (old.from - from.Position).Magnitude < 0.05 then
		return old.arc
	end
	local arc = Rules.arc(from.Position, to.Position)
	arcs[key] = { from = from.Position, arc = arc }
	return arc
end
-- Где торчит перо i, пока его не взяли: из снега у места щекотуна, со стороны его рабочей руки.
function Man.nest(i: number): CFrame
	local x = if i % 2 == 1 then -1 else 1
	return Rules.spot(i) * CF(1.75 * x, 0.35, -0.7) * A(-0.12, 0.5 * x, -0.2 * x)
end
local GRAB = 0.15 -- столько после остановки: кулак сомкнулся на пере
-- Подбежал на носках, на последнем шаге нагнулся, выдернул перо и сразу занёс.
local function sneak(i: number, start: CFrame, goal: CFrame, t: number, k: number, long: number): Out
	local left = i % 2 == 1 -- у левой пятки перо в левой
	local come = long - Rules.PICK
	local far = ((goal.Position - start.Position) * V3(1, 0, 1)).Magnitude
	local w = Steps.go(start, goal, 1 - (1 - clamp((t - 0.03) / max(come - 0.05, 0.1), 0, 1)) ^ 1.25, k, max(1.5, far / 7) * k, 0.6, 0.45 * k, 0.45, nil, nil, around("come" .. i, start, goal))
	local run = 1 - ease((t - come + 0.25) / 0.25)
	local s = of({ hip = V3(0.08 * w.sway, -0.3 + 0.3 * w.bob, 0), lean = V3(0.34 * run + 0.06, 0, 0.05 * w.sway), back = V3(0.14, 0.16 * w.sway, 0), look = V3(0, 0.12, 0), lf = w.lf, rf = w.rf, lt = w.lt, rt = w.rt })
	-- Бежит крадучись: локти прижаты, кисти перед грудью, как у воришки
	local swing = V3(0, 0.1 * w.bob, 0.3 * w.sway)
	local a, b = V3(0.45, -0.55, -1.0) + swing, V3(0.45, -0.55, -1.0) + V3(0, 0.1 * w.bob, -0.3 * w.sway)
	local e = t - come
	local nest = Man.nest(i)
	local down = ease((e + 0.22) / 0.3) * (1 - ease((e - GRAB) / 0.24))
	local pull = ease((e - GRAB) / 0.2)
	local x = if left then -1 else 1
	s.hip += V3(0.2 * x * down, -0.5 * down, 0)
	s.lean += V3(0.42 * down, 0, 0.22 * x * down)
	s.back += V3(0.2 * down, 0, 0)
	if left then
		s.lh, s.rh = a, b
	else
		s.lh, s.rh = b, a
	end
	local at = nest * CF(0, 1.4 * pull, 0)
	local o: any = { gaze = if e < -0.25 then nil else at * V3(0, 1.6, 0) }
	local hold = { at = at * V3(0, 1.2 - 0.9 * pull, 0), w = ease((e + 0.16) / 0.24) * (1 - ease((e - GRAB - 0.1) / 0.16)) }
	if left then
		o.lh = hold
	else
		o.rh = hold
	end
	return { at = w.at, s = s, o = o, name = "tickle", soft = 0.12, feather = if e >= GRAB then at else nil, fist = if e >= GRAB then ease((e - GRAB - 0.1) / 0.16) else nil }
end

-- Глаз приоткрылся: каждый выкручивается как умеет.
local function innocent(i: number, e: number): (Spec, number) -- поза и насколько она уже взята
	local w = bell(e, 0.06, 0.26, 1.95, 2.35)
	local jump = bell(e, 0, 0.07, 0.1, 0.24)
	local kind = i % 4
	local s: Spec
	if kind == 1 then -- руки за спину, глядит в небо, свистит и качается с пятки на носок
		local sway = sin(e * 6)
		s = of({ hip = V3(0.08 * sway, 0.02, 0.05), lean = V3(-0.08, 0, 0.05 * sway), back = V3(-0.05, 0, 0), look = V3(0.5 + 0.3 * sin(e * 3), 0.62, 0.15 * sway), lh = V3(-0.2, -1.35, 0.95), rh = V3(-0.2, -1.35, 0.95), lf = V3(0.5, 0, 0), rf = V3(0.5, 0, 0), rt = V3(0.35, max(0, 0.5 * sin(e * 9)), 0) })
	elseif kind == 2 then -- притворился деревцем: на одной ноге, ветки врозь, дрожит
		local quiver = 0.03 * sin(e * 38)
		s = of({ hip = V3(-0.35, 0, 0), lean = V3(0, 0, 0.1 + quiver), back = V3(0, 0, -0.12), look = V3(0, 0.05, 0.3), lh = V3(1.5, 0.75 + quiver, 0), rh = V3(1.1, 1.35 - quiver, 0), lf = V3(0.15, 0, 0), rf = V3(0.35, 1.15, 0.1), rt = V3(0.9, 0.5, 0) })
	elseif kind == 3 then -- если я его не вижу, то и он меня
		s = of({ hip = V3(0, -0.75, 0), lean = V3(0.25, 0, 0), back = V3(0.35, 0, 0.03 * sin(e * 30)), look = V3(0, -0.3, 0), lh = V3(-0.62, 0.72, -0.72), rh = V3(-0.62, 0.72, -0.72), lf = V3(0.45, 0, 0), rf = V3(0.45, 0, 0), lt = V3(-0.3, 0, 0), rt = V3(-0.3, 0, 0) })
	else -- зевает и потягивается: сам только проснулся
		local up = bell(e, 0.15, 0.7, 1.3, 1.9)
		s = of({ hip = V3(0, 0.05 * up, 0.05), lean = V3(-0.1 * up, 0, 0), back = V3(-0.25 * up, 0, 0.1 * sin(e * 3)), look = V3(0, 0.5 * up, 0.2), lh = V3(0.75, 1.6, 0):Lerp(V3(-0.5, 0.75, -0.8), 1 - up), rh = V3(0.6, 1.75, 0.1), lt = V3(0, 0.5 * up, 0), rt = V3(0, 0.5 * up, 0) })
	end
	local fear = 0.035 * sin(e * 41 + i) -- мелкая дрожь у всех
	s.lean += V3(0, 0, fear * 0.6)
	s.look += V3(fear, 0, 0)
	return mix(s, of({ hip = V3(0, 0.12, 0.1), lean = V3(-0.15, 0, 0), look = V3(0, 0.3, 0), lh = V3(0.9, 0.6, -0.8), rh = V3(0.9, 0.5, -0.8) }), jump), w
end

-- long: столько он идёт к корзине и к пятке.
function Man.tickle(i: number, t: number, long: number, start: CFrame, k: number, arm: number, c: Scene): Out
	local goal = Rules.spot(i)
	local left = i % 2 == 1 -- у левой пятки всё зеркально: перо в левой, лицо к своему зрителю
	if t < long then
		local out = sneak(i, start, goal, t, k, long)
		local s = out.s
		local near = clamp((t - long + 0.2) / 0.2, 0, 1)
		if near > 0 then
			s = mix(s, base(i), near)
			local hop = V3(0, 0.3 * sin(pi * near), 0) -- в стойку перепрыгивает, а не разъезжается
			s.lf += hop
			s.rf += hop
			s.hip += hop * 0.5
		end
		out.s, out.o.gaze = s, out.o.gaze or c.face
		return out
	end
	local e = t - long
	local L = c.laugh
	local hot = ease((L - 0.55) / 0.3)
	-- Сам еле держится: плечи трясутся, рот зажат ладонью, приседает от удара пяткой.
	local shake = (0.35 + 0.65 * L) * max(0, sin(e * 11)) * (0.6 + 0.4 * sin(e * 1.3))
	local duck = hot * max(0, sin(c.now % 600 * 8.5 * 0.75 + (if i % 2 == 1 then -1 else 1))) ^ 2
	local s: any = table.clone(if i > 2 then KNEEL else TICKLE)
	local sway = sin(e * 2.1 + i)
	if i > 2 then
		duck *= 0.35 -- уже на колене
	end
	s.hip += V3(0.13 * sway, -0.06 * shake - 0.3 * duck, 0.12 * duck)
	s.lean += V3(0.05 * sin(e * 1.7) - 0.1 * duck, 0, 0.05 * sway)
	s.back += V3(0.1 * shake, 0.1 * sin(e * 2.6), 0.06 * sway)
	-- Ближняя рука ловит равновесие, а как прыснет со смеху, зажимает рот
	local mouth = max(bell(e % 4.2, 1.2, 1.45, 2.5, 2.8), hot * bell(e % 2.6, 0.3, 0.5, 1.4, 1.7))
	s.lh = V3(0.95 + 0.1 * sway, -1.05 + 0.15 * sin(e * 3.1), 0.55):Lerp(V3(-0.5, 0.66, -0.95) + V3(0, 0.04 * shake, 0), mouth)
	local away = bell((e + i) % 5.5, 3.6, 4, 4.7, 5.1) * (1 - hot) -- оглянулся на друзей: видели?
	s.look = V3(0, 0.1, 0.12 * sway)
	local o: any = {}
	if c.sole then
		o.gaze = (if (e + 2) % 4 < 2.1 then c.sole.Position else c.face):Lerp(goal * V3(if left then 9 else -9, 5, -3), away)
	end
	-- Перо достаёт до подошвы, кулак держит его с той стороны, где плечо.
	if left then
		s = Stance.flip(s)
	end
	local out: Out = { at = goal, s = s, o = o, name = "tickle", feather = nil }
	if c.sole then
		local tip = c.sole * (stroke(i, e, L) + V3(0, 0, -0.05))
		local x = if left then -1 else 1
		local from = goal * (V3(1.0 * x, (if i > 2 then 1.7 else 2.7) - 0.35 * duck, -0.3) * k)
		local way = tip - from
		local hand = tip - way.Unit * LONG * 0.985
		-- Кулак не дальше руки
		local far = (hand - goal * (V3(1.0 * x, if i > 2 then 2.1 else 3.1, 0) * k)).Magnitude
		if far > 1.75 * arm then
			hand = (goal * (V3(1.0 * x, if i > 2 then 2.1 else 3.1, 0) * k)):Lerp(hand, 1.75 * arm / far)
		end
		local w = ease(e / 0.22)
		if left then
			o.lh = { at = hand, w = w }
		else
			o.rh = { at = hand, w = w }
		end
		out.feather = feather(hand, tip)
	end
	if c.eye then
		local pose, w = innocent(i, c.eye)
		out.s = mix(s, pose, w)
		-- Отвернулся от короля: щекотал не я. Глаз горит над плечами, а лица видно
		local out_ = Rules.AT:VectorToWorldSpace(V3(if left then -14 else 14, 0, -40) - Rules.AT:PointToObjectSpace(goal.Position) * V3(1, 0, 1))
		local l = goal:VectorToObjectSpace(out_)
		out.at = goal * A(0, math.atan2(-l.X, -l.Z) * w, 0)
		local hop = V3(0, 0.45 * math.sqrt(max(0, sin(pi * w))), 0) -- из стойки в стойку подскоком
		out.s.lf += hop
		out.s.rf += hop
		out.s.hip += hop * 0.4
		for _, g in { o.lh or false, o.rh or false } :: { any } do
			if g then
				g.w *= 1 - w
			end
		end
		if w > 0.5 then
			o.gaze = nil
			out.feather = CF()
		end
	end
	return out
end

---------------------------------------------------------------------------
-- Чих: втягивает, держится, уносит кувырком, приземлился в снег, сел с шапкой снега, отряхнулся
---------------------------------------------------------------------------
local AIR = 0.95
local BLOWN: { [string]: { any } } = {
	hip = { { 0, V3(0, -0.6, -0.1) }, { 0.12, V3(0, -0.2, 0.3) }, { 0.3, V3(0, 0, 0) }, { 0.8, V3(0, -0.6, 0) }, { 0.95, V3(0, -2.05, 0.4), hold = true }, { 1.1, V3(0, -1.85, 0.4) }, { 1.24, V3(0, -2.15, 0.4), hold = true }, { 1.5, V3(0, -2.1, 0.4) }, { 1.75, V3(0, -1.66, 0.3), hold = true }, { 2.3, V3(0, -1.66, 0.28) }, { 2.5, V3(-0.1, -1.3, 0.1) }, { 2.75, V3(-0.05, -0.55, 0.05) }, { 3.05, V3(0, 0, 0) } },
	back = { { 0, V3(0.3, 0, 0) }, { 0.15, V3(0.5, 0, 0) }, { 0.45, V3(0.55, 0, 0) }, { 0.95, V3(0, 0, 0) }, { 1.24, V3(0, 0, 0) }, { 1.75, V3(0.25, 0, 0) }, { 2.5, V3(0.35, 0, 0) }, { 3.05, V3(0, 0, 0) } },
	look = { { 0, V3(0, 0.1, 0) }, { 0.5, V3(0, 0.4, 0) }, { 1.24, V3(0, 1, 0) }, { 1.7, V3(0, 0.2, 0) }, { 1.86, V3(0.65, 0, 0.15) }, { 1.98, V3(-0.65, 0, -0.15) }, { 2.1, V3(0.6, 0, 0.12) }, { 2.22, V3(-0.4, 0, 0) }, { 2.45, V3(0, -0.4, 0) }, { 3.05, V3(0, 0.25, 0) } },
	lh = { { 0, V3(0.2, 0.7, -1.2) }, { 0.14, V3(1.1, 0.7, -1.5) }, { 0.35, V3(1.6, 1.1, -0.4) }, { 0.6, V3(1.4, 1.3, 0.5) }, { 0.95, V3(1.9, 0.3, 0.3) }, { 1.24, V3(1.95, 0.3, -0.1) }, { 1.55, V3(1.6, 0, 0.3) }, { 1.75, V3(0.9, -1.45, 1.0), hold = true }, { 2.3, V3(0.9, -1.45, 1.0), hold = true }, { 2.55, V3(0.6, -1.6, -0.8) }, { 2.8, V3(0.5, -0.9, -1.1) }, { 3.05, V3(0.35, -1.9, 0) } },
	rh = { { 0, V3(0.2, 0.7, -1.2) }, { 0.14, V3(1.3, 0.3, -1.4) }, { 0.35, V3(1.5, -0.3, -0.9) }, { 0.6, V3(1.5, 1.2, -0.7) }, { 0.95, V3(1.9, 0.1, 0.3) }, { 1.24, V3(1.95, 0.1, -0.1) }, { 1.55, V3(1.6, 0, 0.3) }, { 1.75, V3(0.9, -1.45, 1.0), hold = true }, { 1.85, V3(0.9, -1.4, 0.9) }, { 2.05, V3(-0.1, 1.25, -0.5) }, { 2.17, V3(0.35, 1.3, -0.35) }, { 2.29, V3(-0.1, 1.25, -0.5) }, { 2.55, V3(0.5, -1.6, -0.8) }, { 2.8, V3(0.4, -0.9, -1.1) }, { 3.05, V3(0.35, -1.9, 0) } },
	lf = { { 0, V3(0.55, 0, -0.4) }, { 0.14, V3(0.6, 0.6, -1.4) }, { 0.35, V3(0.7, 1.5, -1.5) }, { 0.65, V3(0.8, 1.0, -1.4) }, { 0.95, V3(0.85, 2.0, -1.5) }, { 1.1, V3(0.85, 1.1, -1.9) }, { 1.26, V3(0.8, 0, -1.6), hold = true }, { 2.22, V3(0.7, 0, -1.5), hold = true }, { 2.34, V3(0.6, 0.3, -1.0) }, { 2.46, V3(0.5, 0, -0.55), hold = true }, { 3.05, V3(0.5, 0, -0.55), hold = true } },
	rf = { { 0, V3(0.55, 0, 0.6) }, { 0.14, V3(0.6, 0.3, -0.9) }, { 0.35, V3(0.75, 1.1, -1.7) }, { 0.65, V3(0.8, 1.5, -1.2) }, { 0.95, V3(0.9, 2.4, -1.4) }, { 1.14, V3(0.9, 1.4, -1.8) }, { 1.34, V3(0.85, 0, -1.55), hold = true }, { 2.28, V3(0.7, 0, -1.35), hold = true }, { 2.4, V3(0.65, 0.5, -0.3) }, { 2.52, V3(0.5, 0, 0.7), hold = true }, { 2.66, V3(0.5, 0, 0.7), hold = true }, { 2.8, V3(0.5, 0.35, 0.1) }, { 2.95, V3(0.5, 0, -0.5), hold = true } },
	lt = { { 0, Vector3.zero }, { 0.95, V3(0.3, -0.7, 0) }, { 1.5, V3(0.35, -0.75, 0) }, { 1.75, V3(0.25, -0.2, -0.85) }, { 2.3, V3(0.25, -0.2, -0.85) }, { 2.5, Vector3.zero } },
	rt = { { 0, V3(0, 0.5, 0) }, { 0.95, V3(0.3, -0.7, 0) }, { 1.5, V3(0.35, -0.75, 0) }, { 1.75, V3(0.25, -0.2, -0.85) }, { 2.3, V3(0.2, 0, -0.7) }, { 2.5, V3(0, 0.9, 0) }, { 2.85, Vector3.zero } },
}
local BLOWNLEAN = { { 1.24, V3(-1.5, 0, 0), hold = true }, { 1.5, V3(-1.42, 0, 0) }, { 1.75, V3(-0.22, 0, 0) }, { 2.3, V3(-0.12, 0, 0) }, { 2.5, V3(0.7, 0, 0.12) }, { 2.75, V3(0.4, 0, 0) }, { 3.05, V3(0, 0, 0) } } :: { any }
Man.AIR = AIR
Man.bell = bell
function Man.blown(i: number, t: number, k: number, c: Scene, start: CFrame): Out
	local from, to = Rules.spot(i), Rules.land(i, Rules.FAR)
	-- Чих застал на полпути: встречает его там, где стоял, а к своему месту приземления сносит в полёте
	local short = (start.Position - from.Position) * V3(1, 0, 1)
	if short.Magnitude > 0.4 then
		from += short
	end
	local b = t - Rules.BLAST
	b = if b > 1.24 then 1.24 + (b - 1.24) * 1.35 else b -- поднимается бодро
	if b < 0 then
		-- Воздух тянет к морде: скользит на полшага, упирается, шарахается, закрылся руками
		local pull = ease((t - 0.25) / 0.8)
		local s = mix(base(i), of({ hip = V3(0, -0.6, 0.25), lean = V3(-0.35, 0, 0), back = V3(0.3, 0, 0.05 * sin(t * 21)), look = V3(0, 0.25, 0), lf = V3(0.55, 0, -0.4), rf = V3(0.6, 0, 0.7), rt = V3(0.3, 0.3, 0), lh = V3(0.3, 0.55, -1.25), rh = V3(0.35, 0.35, -1.3) }), pull)
		local wind = 0.06 * sin(t * 17) * pull
		s.lh += V3(wind, wind, 0)
		-- Застигнут на ходу: доворачивается к морде подскоком, а не рывком
		local round = ease(t / 0.3)
		if short.Magnitude > 0.4 and round < 1 then
			local hop = V3(0, 0.6 * sin(pi * round), 0)
			s.lf, s.rf, s.hip = s.lf + hop, s.rf + hop, s.hip + hop * 0.6
			from = CF(from.Position) * start.Rotation:Lerp(from.Rotation, round)
		end
		return { at = from, s = s, o = { gaze = c.face }, name = "gasp", soft = 0.2, feather = if t < 0.5 then CF() else nil }
	end
	local w = clamp(b / AIR, 0, 1)
	local slide = 1 - (1 - clamp((b - AIR) / 0.6, 0, 1)) ^ 2
	local far = to.Position - from.Position
	local ground = from.Position + far * (0.84 * w + 0.16 * slide)
	local high = 4 * (5.6 + i % 3) * w * (1 - w)
	local _, y0 = from:ToEulerAnglesYXZ()
	local _, y1 = to:ToEulerAnglesYXZ()
	local at = CF(ground + V3(0, high, 0)) * A(0, y0 + ((y1 - y0 + pi) % (2 * pi) - pi) * ease(w), 0)
	local s: any = Stance.play(BLOWN, b)
	-- Кувырок назад: полный круг с четвертью, шлёпнулся на спину. Крутится вокруг пояса, а не вокруг пяток.
	local turn = if b < 1.24 then -(2 * pi + 1.5) * clamp(b / AIR, 0, 1) ^ 0.9 else 0
	s.lean = if b < 1.24 then V3(turn, 0, 0.25 * sin(b * 7) * (1 - w)) else Stance.at(BLOWNLEAN, b)
	local snow = if b > AIR and b < 2.02 then ease((b - AIR) / 0.1) else 0
	return { at = at, s = s, o = { sunk = true, quick = true }, name = "blown", soft = 0.1, snow = snow }
end

---------------------------------------------------------------------------
-- Пятка: замер с пером, увидел её над собой, шлёп, полёт с полутора оборотами, головой в сугроб, ноги бегут по воздуху, выскочил, отряхнулся
---------------------------------------------------------------------------
Man.DIVE = 0.9 -- столько летит
local STUCK = 1.75 -- столько после удара торчит
local PLANT = 0.55 -- таз над снегом, когда голова внизу
function Man.kicked(i: number, t: number, k: number, stand: number, c: Scene, start: CFrame): Out
	local from, to = Rules.spot(i), Rules.land(i, Rules.FAR - 4)
	local b = t - Rules.BOOT
	if b < 0 then
		local see = ease((t - 0.08) / 0.16)
		local s = mix(base(i), of({ hip = V3(0, -0.5, 0.35), lean = V3(-0.3, 0, 0), back = V3(-0.2, 0, 0.04 * sin(t * 40)), look = V3(0, 0.75, 0), lh = V3(0.75, 0.75, -0.9), rh = V3(0.8, 0.55, -0.95), lf = V3(0.6, 0, -0.35), rf = V3(0.6, 0, 0.55), rt = V3(0.2, 0.35, 0) }), see)
		return { at = from, s = s, o = { gaze = if c.sole then c.sole.Position + V3(0, 1.5, 0) else c.face }, name = "uhoh", soft = 0.1, feather = CF() }
	end
	local _, y0 = from:ToEulerAnglesYXZ()
	local _, y1 = to:ToEulerAnglesYXZ()
	local swing = (y1 - y0 + pi) % (2 * pi) - pi
	local air = Man.DIVE
	if b < air then
		-- Прилип к пятке плашмя, потом сорвался: руки и ноги отстают от живота
		local stuck = ease(b / 0.07)
		local w = clamp((b - 0.05) / (air - 0.05), 0, 1)
		local ground = from.Position:Lerp(to.Position, 0.14 * stuck + 0.86 * w)
		local high = 4 * 9.5 * w * (1 - w)
		local turn = -3 * pi * clamp((b - 0.1) / (air - 0.16), 0, 1) ^ 0.92
		local flail = sin(b * 26)
		local s = mix(
			of({ hip = V3(0, -0.1, 0.5), back = V3(0.5, 0, 0), look = V3(0, 0.3, 0), lh = V3(0.8, 0.5, -1.6), rh = V3(0.8, 0.2, -1.6), lf = V3(0.6, 0.5, -1.7), rf = V3(0.6, 0.2, -1.7) }),
			of({ hip = V3(0, -0.5, 0), back = V3(-0.25, 0, 0), look = V3(0, 0.2, 0), lh = V3(1.5, 0.7 + 0.8 * flail, -0.3), rh = V3(1.5, 0.7 - 0.8 * flail, -0.3), lf = V3(0.7, 0.9 + 0.5 * flail, 0.5), rf = V3(0.7, 0.9 - 0.5 * flail, -0.5) }),
			ease((b - 0.1) / 0.15)
		)
		-- Стопы в осях тела: крутятся вместе с ним вокруг пояса
		local belt = V3(0, (stand / k) + s.hip.Y, 0)
		local spin = A(-turn, 0, 0)
		s.lf, s.rf = belt + spin * (s.lf - belt), belt + spin * (s.rf - belt)
		local dive = ease((w - 0.8) / 0.2)
		s.lh, s.rh = s.lh:Lerp(V3(0.4, 1.7, 0), dive), s.rh:Lerp(V3(0.4, 1.7, 0), dive)
		s.hip += V3(0, (PLANT - stand) / k * dive + 0.5 * dive, 0)
		s.lean = V3(turn, 0, 0)
		return { at = CF(ground + V3(0, high, 0)) * A(0, y0 + swing * ease(w), 0), s = s, o = { sunk = true, quick = true, air = 1 }, name = "kicked", soft = 0.05 }
	end
	local e = b - air
	local out = STUCK - air
	if e < out then
		-- Торчит: ноги шлёпнулись, повисли, побежали по воздуху, упёрся и тужится
		local flop = exp(-e * 7) * sin(e * 22)
		local pedal = ease((e - 0.18) / 0.15) * (1 - ease((e - out + 0.18) / 0.15))
		local a = e * 19
		local tense = ease((e - out + 0.2) / 0.18)
		local hip = V3(0.05 * sin(e * 13), (PLANT - stand) / k - 0.3 * exp(-e * 12) - 0.25 * tense, 0)
		local top = stand / k + hip.Y
		local function foot(x: number): Vector3
			local up = 1.75 - 0.5 * pedal * (0.5 + 0.5 * cos(a + (if x > 0 then pi else 0))) - 0.75 * tense
			return V3(0.5 + 0.25 * exp(-e * 5), top + up, 0.95 * pedal * sin(a + (if x > 0 then pi else 0)) + 0.9 * flop + 0.35 * tense)
		end
		local s = of({ hip = hip, lean = V3(-3 * pi + 0.12 * flop, 0, 0.1 * sin(e * 11) * pedal), lh = V3(0.4, 1.7, 0), rh = V3(0.4, 1.7, 0), lf = foot(-1), rf = foot(1) })
		return { at = to, s = s, o = { sunk = true, quick = true, air = 1 }, name = "stuck", soft = 0.04, mound = 1 }
	end
	-- Выскочил: ещё пол-оборота, приземлился на корточки, отряхнул голову
	local g = e - out
	local w = clamp(g / 0.38, 0, 1)
	if w < 1 then
		local turn = -3 * pi - pi * ease(w)
		local rise = V3(0, ((PLANT - stand) / k) * (1 - ease(w * 1.5)) - 0.5 * w, 0)
		local s = of({ hip = rise, lean = V3(turn, 0, 0), back = V3(0.45, 0, 0), lh = V3(0.6, 1.2, -0.7):Lerp(V3(1, -0.4, -0.9), w), rh = V3(0.6, 1.2, -0.7):Lerp(V3(1, -0.4, -0.9), w) })
		local belt = V3(0, stand / k + rise.Y, 0)
		local spin = A(-turn, 0, 0)
		local tuck = 1.15 + 0.4 * w
		s.lf, s.rf = belt + spin * V3(0.5, -tuck, -0.5 * (1 - w)), belt + spin * V3(0.5, -tuck, -0.4 * (1 - w))
		local down = ease((w - 0.45) / 0.45) -- выпрямил ноги к снегу
		s.lf, s.rf = s.lf:Lerp(V3(0.6, 0, 0), down), s.rf:Lerp(V3(0.6, 0, 0), down)
		return { at = to + V3(0, 4 * 2.6 * w * (1 - w), 0), s = s, o = { sunk = true, quick = true, air = 1 }, name = "popped", soft = 0.05, mound = 1 - ease(g / 0.3), snow = 1 }
	end
	local q = g - 0.38
	local dip, wag = exp(-q * 6) * sin(clamp(q * 7, 0, pi)), bell(q, 0.12, 0.25, 0.55, 0.7)
	local s = of({ hip = V3(0, -0.5 * (1 - ease(q / 0.5)) - 0.9 * dip, 0), lean = V3(0.3 * (1 - ease(q / 0.6)) + 0.3 * dip, 0, 0), back = V3(0.3 * wag, 0, 0), look = V3(0.75 * wag * sin(q * 34), 0.1, 0.2 * wag * sin(q * 34 + 1)), lh = V3(0.7, -1.3, -0.6):Lerp(V3(0.35, -1.9, 0), ease((q - 0.4) / 0.4)), rh = V3(0.7, -1.3, -0.6):Lerp(V3(0.35, -1.9, 0), ease((q - 0.4) / 0.4)), lf = V3(0.6, 0, 0), rf = V3(0.6, 0, 0) })
	return { at = to, s = s, o = { quick = true }, name = "popped", soft = 0.05, snow = 1 - ease((q - 0.28) / 0.12) }
end

---------------------------------------------------------------------------
-- В охапке
---------------------------------------------------------------------------
-- Где тело в лапах, в мире (середина таза).
function Man.held(i: number, u: number, now: number, laugh: number, stand: number): CFrame
	local spot = Rules.spot(i)
	local own = Y:Inverse() * spot * CF(0, stand, 0)
	local unit = CF(own.Position / K) * own.Rotation
	local left = Rules.side(i) == "L"
	local function flip(c: CFrame): CFrame
		local x, y, z, a, b, c1, d, e, f, g, h, l = c:GetComponents()
		return CFrame.new(-x, y, z, a, -b, -c1, -d, e, f, -g, h, l)
	end
	local at: CFrame
	if u >= Rules.GRAB then
		at = Yeti.lap(now, laugh)
	else
		at = Yeti.catch(if left then flip(unit) else unit, u, now)
		at = if left then flip(at):Lerp(at, ease((u - 2.4) / 0.6)) else at
	end
	return Y * CF(at.Position * K) * at.Rotation
end
local function dangle(t: number, kick: number, calm: number): Spec -- ноги болтаются, руки поверх лапы
	local w = t * (4 + 6.5 * kick)
	local a = 0.25 + 0.5 * kick
	return of({ lean = V3(0, 0.12 * sin(w * 0.7) * kick, 0.05 * sin(t * 1.9) * (1 - calm)), back = V3(0.08, 0.35 * sin(w * 0.8) * kick, 0.1 * sin(w) * kick),
		lf = V3(0.5, 0.5 + 0.35 * a * sin(w), -0.55 - 0.95 * a * sin(w + 0.6)), rf = V3(0.5, 0.5 - 0.35 * a * sin(w), -0.55 + 0.95 * a * sin(w + 0.6)), lt = V3(0.15, 0.6, 0), rt = V3(0.15, 0.6, 0),
		lh = V3(0.15, -0.72 + 0.1 * kick * sin(w * 1.3), -1.0), rh = V3(0.15, -0.72 - 0.1 * kick * sin(w * 1.3), -1.0) })
end
function Man.hug(i: number, u: number, t: number, stand: number, c: Scene): Out
	local body = Man.held(i, u, c.now, c.laugh, stand)
	local at = body * CF(0, -stand, 0)
	local s: any
	local o: any = { sunk = true, quick = true }
	if u < 1.05 then
		-- Над головой растёт тень: поднял глаза, присел, зажмурился, схватили
		local see, cower = ease((u - 0.3) / 0.2), ease((u - 0.5) / 0.3)
		local startled = of({ hip = V3(0, -0.1, 0.15), lean = V3(-0.2, 0, 0), back = V3(-0.15, 0, 0), look = V3(0, 0.9, 0), lh = V3(0.95, 0.2, -0.7), rh = V3(0.95, 0.1, -0.7) })
		local small = of({ hip = V3(0, -0.85, 0), lean = V3(0.2, 0, 0.04 * sin(u * 40)), back = V3(0.35, 0, 0), look = V3(0, 0.1, 0), lh = V3(-0.35, 1.35, -0.5), rh = V3(-0.35, 1.35, -0.5), lf = V3(0.45, 0, 0.1), rf = V3(0.45, 0, -0.1) })
		s = mix(mix(base(i), startled, see), small, cower)
		return { at = at, s = s, o = o, name = "hug", soft = 0.2, feather = if u < 0.35 then CF() else nil }
	end
	local lift = 1 - ease((u - 2.3) / 0.7)
	local tired, asleep = ease((u - 7.5) / 1.5) * (1 - c.kick), ease((u - 11.5) / 1.6) * (1 - ease(c.kick * 2)) * (1 - ease(c.laugh * 1.5))
	s = dangle(t, max(lift * 0.9, c.kick), tired)
	if lift < 1 then
		local w = 1 - lift
		-- Помахал друзьям: вытащите. Потом вздохнул, подпёр щёку, задремал.
		local wave = bell((u - 3.2) % 4.4, 0.2, 0.5, 1.7, 2.1) * w * (1 - tired) * (1 - c.kick)
		s.rh = (s.rh :: Vector3):Lerp(V3(0.75 + 0.3 * sin(t * 10), 1.45, -0.4), wave)
		s.look = V3(0.25 * sin(t * 0.9) * (1 - tired), 0.05 - 0.25 * tired - 0.2 * asleep, 0.1 * sin(t * 1.3) + 0.42 * asleep)
		s.lh = (s.lh :: Vector3):Lerp(V3(-0.35, 0.35, -0.75), tired * (1 - asleep))
		s.back += V3(0.12 * asleep + 0.03 * sin(t * 1.65) * asleep, 0, 0.12 * asleep)
	else
		s.look = V3(0, 0.3 * sin(u * 5), 0)
	end
	return { at = at, s = s, o = o, name = "hug", soft = 0.2 }
end

---------------------------------------------------------------------------
-- Подбросил от хохота: сальто, приземлился на ноги, «та-дам»
---------------------------------------------------------------------------
local FLY = 1.2
Man.LANDS = Rules.TOSS + FLY
function Man.flung(i: number, t: number, stand: number, c: Scene): Out
	local from = Man.held(i, 99, c.now, 0.9, stand)
	local b = t - Rules.TOSS
	if b < 0 then
		return { at = from * CF(0, -stand, 0), s = dangle(t, 1, 0), o = { sunk = true, quick = true }, name = "hug" }
	end
	local to = Rules.land(i, Rules.NEAR)
	local w = clamp(b / FLY, 0, 1)
	if w < 1 then
		local goal = to.Position + V3(0, stand, 0)
		local peak = 7.5 -- выше прямой посередине
		local p = from.Position:Lerp(goal, w) + V3(0, 4 * peak * w * (1 - w), 0)
		local rise = clamp(w * 1.05, 0, 1)
		local yaw = from.Rotation:Lerp(to.Rotation, ease((w - 0.35) / 0.6))
		local spin = A(-2 * pi * ease(rise), 0, 0) -- одно сальто
		local tuck = bell(w, 0.12, 0.35, 0.6, 0.9)
		local s = mix(of({ lean = V3(-0.15, 0, 0), back = V3(-0.3, 0, 0), lh = V3(1.3, 1.3, -0.2), rh = V3(1.3, 1.3, -0.2), lf = V3(0.6, 0.3, 0.3), rf = V3(0.6, 0.2, -0.3), lt = V3(0, 0.6, 0), rt = V3(0, 0.6, 0) }), of({ hip = V3(0, 0, 0), back = V3(0.6, 0, 0), look = V3(0, -0.3, 0), lh = V3(0.1, -1.05, -1.25), rh = V3(0.1, -1.05, -1.25), lf = V3(0.4, 1.5, -1.0), rf = V3(0.4, 1.45, -1.0) }), tuck)
		return { at = CF(p) * yaw * spin * CF(0, -stand, 0), s = s, o = { sunk = true, quick = true }, name = "flung", soft = 0.16 }
	end
	local e = b - FLY
	local s: any = Stance.play({
		hip = { { 0, V3(0, -0.3, 0) }, { 0.13, V3(0, -1.25, 0.1) }, { 0.4, V3(0, -0.5, 0) }, { 0.62, V3(0, 0.08, 0) }, { 1.1, V3(0, 0, 0) }, { 1.4, V3(0, 0, 0) } },
		lean = { { 0, V3(0, 0, 0) }, { 0.13, V3(0.55, 0, 0) }, { 0.4, V3(0.15, 0, 0) }, { 0.62, V3(-0.12, 0, 0) }, { 1.4, V3(0, 0, 0) } },
		back = { { 0, V3(0, 0, 0) }, { 0.13, V3(0.35, 0, 0) }, { 0.62, V3(-0.22, 0, 0) }, { 1.05, V3(-0.18, 0, 0) }, { 1.4, V3(0, 0, 0) } },
		look = { { 0, V3(0, 0, 0) }, { 0.13, V3(0, -0.4, 0) }, { 0.62, V3(0, 0.3, 0) }, { 1.4, V3(0, 0.2, 0) } },
		lh = { { 0, V3(1.4, 0.6, 0) }, { 0.13, V3(1.2, -0.9, 0.7) }, { 0.36, V3(1.1, 0.2, -0.8) }, { 0.62, V3(1.05, 1.65, 0) }, { 1.05, V3(1.1, 1.55, 0) }, { 1.4, V3(0.4, -1.8, 0) } },
		rh = { { 0, V3(1.4, 0.6, 0) }, { 0.13, V3(1.2, -0.9, 0.7) }, { 0.36, V3(1.1, 0.2, -0.8) }, { 0.62, V3(1.05, 1.65, 0) }, { 1.05, V3(1.1, 1.55, 0) }, { 1.4, V3(0.4, -1.8, 0) } },
		lf = { { 0, V3(0.7, 0, 0) }, { 0.13, V3(0.7, 0, 0), hold = true }, { 0.45, V3(0.7, 0, 0), hold = true }, { 0.6, V3(0.55, 0.15, 0) }, { 0.72, V3(0.45, 0, 0), hold = true } }, rf = { { 0, V3(0.7, 0, 0) }, { 0.13, V3(0.7, 0, 0) }, { 1.4, V3(0.65, 0, 0) } },
		lt = { { 0, V3(0.2, 0.5, 0) }, { 0.1, V3(0.3, 0, 0) }, { 1.4, V3(0.1, 0, 0) } }, rt = { { 0, V3(0.2, 0.5, 0) }, { 0.1, V3(0.3, 0, 0) }, { 1.4, V3(0.1, 0, 0) } },
	}, e)
	return { at = to, s = s, o = { quick = true }, name = "tada", soft = 0.08 }
end

---------------------------------------------------------------------------
-- Лапы разжались: сполз по животу, сел в снег, «тс-с», на цыпочках прочь
---------------------------------------------------------------------------
local BELLY = CF(0, 0, -9.2) -- мерки лепки: между ног, перед животом
function Man.slid(i: number, t: number, stand: number, k: number, c: Scene): Out
	local from = Man.held(i, 99, c.now, 0, stand)
	local b = t - Rules.OPEN
	if b < 0 then
		return { at = from * CF(0, -stand, 0), s = Man.hug(i, 13, t, stand, c).s, o = { sunk = true, quick = true }, name = "hug" }
	end
	local down = Y * CF(BELLY.Position * K) -- лицом к гостям
	local sit = of({ hip = V3(0, -1.66, 0), lean = V3(-0.25, 0, 0), back = V3(0.15, 0, 0), look = V3(0, 0.1, 0), lh = V3(0.8, -1.35, 0.7), rh = V3(0.8, -1.35, 0.7), lf = V3(0.6, 0, -1.7), rf = V3(0.6, 0, -1.6), lt = V3(0.25, -0.2, -0.85), rt = V3(0.25, -0.2, -0.85) })
	if b < 0.8 then
		-- Едет по животу, как с горки: сначала медленно
		local w = clamp(b / 0.8, 0, 1) ^ 1.8
		local start = from * CF(0, -stand, 0)
		local p = start.Position:Lerp(down.Position, w) + Y:VectorToWorldSpace(V3(0, 0.6, -1.4)) * sin(pi * w)
		local at = CF(p) * start.Rotation:Lerp(down.Rotation, w)
		local whee = bell(b, 0.1, 0.35, 0.6, 0.8)
		local s = mix(dangle(t, 0.2, 1), sit, ease(b / 0.5))
		s.lh, s.rh = s.lh:Lerp(V3(0.9, 1.5, -0.2), whee), s.rh:Lerp(V3(0.9, 1.5, -0.2), whee)
		s.look = V3(0, 0.1, 0.42 * (1 - ease(b / 0.25)))
		return { at = at, s = s, o = { sunk = true, quick = true }, name = "slid", soft = 0.2 }
	end
	local e = b - 0.8
	if e < 1.05 then
		-- Сел, проснулся, оглянулся наверх: спит. Палец к губам.
		local s: any = table.clone(sit)
		local bump = exp(-e * 9) * sin(e * 24)
		s.hip += V3(0, 0.25 * max(0, bump), 0)
		local up, hush = bell(e, 0.12, 0.32, 0.5, 0.68), bell(e, 0.55, 0.72, 1, 1.2)
		s.back += V3(-0.2 * up, 0.5 * up, 0)
		s.look = V3(1.2 * up, 0.1 + 0.6 * up, 0)
		s.rh = s.rh:Lerp(V3(-0.35, 0.72, -0.95), hush)
		return { at = down, s = s, o = { sunk = true, quick = true }, name = "sat", soft = 0.12 }
	end
	local goal = Y * CF((i % 2 * 2 - 1) * -9, 0, -28) * A(0, pi, 0)
	local g = e - 1.05
	local w = Steps.go(down, goal, (g - 0.35) / 1.1, k, 2.4 * k, 0.85, 0.42 * k, 0.5)
	local s = of({ hip = V3(0.1 * w.sway, -0.4 + 0.12 * w.bob, 0), lean = V3(0.28, 0, 0.07 * w.sway), back = V3(0.2, 0.12 * w.sway, 0), look = V3(0, 0.1, 0), lh = V3(0.75, -0.75, -0.95), rh = V3(0.75, -0.75, -0.95), lf = w.lf, rf = w.rf, lt = w.lt, rt = w.rt })
	-- Встал через колени
	s = mix(sit, s, ease(g / 0.4))
	return { at = w.at, s = s, o = { quick = true }, name = "tiptoe", soft = 0.2 }
end
return Man
