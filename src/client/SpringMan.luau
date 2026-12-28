--!strict
-- Купальщики: подошёл к мостку, вспрыгнул, попробовал воду ногой и отдёрнул, влез, перешёл вброд, сел и растаял. Потом брызги и гейзер: каждого держит столб воды, и у каждого своя поза.
-- Всё от секунды дела, одинаково у всех. Числа в Shared/Spring, вода и капибара в Spring.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Rules = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Spring"))
local Stance = require(script.Parent.Stance)
local Steps = require(script.Parent.Steps)

local Man = {}
local V3, CF, A = Vector3.new, CFrame.new, CFrame.Angles
local sin, cos, pi, max, min, exp, clamp, abs = math.sin, math.cos, math.pi, math.max, math.min, math.exp, math.clamp, math.abs
local of, mix, ease = Stance.of, Stance.mix, Stance.ease
local Y = Rules.AT
type Spec = Stance.Spec
export type Body = { k: number, stand: number, arm: number }
export type Out = { at: CFrame, s: Spec, o: any, name: string, soft: number?, wet: number, towel: number } -- wet: 0 сухой, 1 сидит в воде. towel: полотенце на голове
-- slap: секунда от своего шлепка, aim: поворот к цели. hit: секунда от чужого шлепка
export type Play = { slap: number?, aim: number, hit: number?, from: number }

local function bell(t: number, a: number, b: number, c: number, d: number): number
	return ease((t - a) / (b - a)) * (1 - ease((t - c) / (d - c)))
end
Man.bell = bell
local function hang(b: Body, c: CFrame): CFrame -- c: середина таза в осях источника
	return Y * c * CF(0, -b.stand, 0)
end
local function walking(w: any): Spec
	return of({ hip = V3(0.06 * w.sway, -0.12 + 0.1 * w.bob, 0), lean = V3(0.12, 0, 0.04 * w.sway), back = V3(0, 0.2 * w.sway, 0), lh = V3(0.4, -1.55, -0.75 * w.sway - 0.2), rh = V3(0.4, -1.55, 0.75 * w.sway - 0.2), lf = w.lf, rf = w.rf, lt = w.lt, rt = w.rt })
end
local SOAK = of({ lean = V3(-0.28, 0, 0), back = V3(-0.12, 0, 0), look = V3(0, 0.3, 0), lh = V3(1.4, -0.6, 0.7), rh = V3(1.4, -0.6, 0.7), lf = V3(0.5, 1.45, -1.9), rf = V3(0.5, 1.45, -1.9), lt = V3(0.2, -1.0, 0), rt = V3(0.2, -1.0, 0) })

-- Сидит в воде. e: секунда как сел, свой ритм у каждого места.
function Man.soak(i: number, e: number, u: Body, p: Play?): Out
	local seat = Rules.seat(i)
	local c = e + i * 1.7
	local breath = sin(c * 1.5)
	local o: any = { sunk = true, quick = true }
	local s: any = table.clone(SOAK)
	local first = 1 - ease((e - 0.9) / 1.2) -- первый выдох: плечи упали, голова откинулась
	local toes = bell(c % 7.3, 0.4, 0.8, 2.4, 2.9)
	local lull = sin(c * 0.55)
	local dive = if e > 6 then bell((c + 3) % 17, 0.2, 0.9, 2.3, 2.9) else 0 -- сползает по самые глаза и пускает пузыри
	local wipe = if dive > 0 then 0 else bell(c % 11.9, 5.0, 5.4, 6.4, 6.9)
	s.lean += V3(-0.04 * breath - 0.1 * first + 0.2 * dive, 0, 0.04 * lull)
	s.look = V3(0.35 * lull, 0.28 + 0.08 * breath + 0.35 * first - 0.1 * dive, 0.2 * sin(c * 0.4))
	s.lf += V3(0, (0.42 + 0.1 * sin(c * 9)) * toes + 0.06 * sin(c * 1.9), -0.05 * toes)
	s.rf += V3(0, (0.42 + 0.1 * sin(c * 9 + 1.6)) * toes + 0.06 * sin(c * 1.9 + 1), -0.05 * toes)
	s.lt, s.rt = V3(0.2 + 0.25 * sin(c * 7) * toes, -1.0, 0), V3(0.2 - 0.25 * sin(c * 7) * toes, -1.0, 0)
	local sink = 0.12 * breath * 0.5 + 0.2 * first + 0.95 * dive
	local yaw, push, tip = 0, 0, 0
	-- Руки разложены по камням
	local rim = ease((e - 0.25) / 0.5) * (1 - dive)
	local lw, rw = rim, rim * (1 - wipe)
	s.rh = s.rh:Lerp(V3(0.1, 1.25 + 0.12 * sin(c * 16), -0.75), wipe)
	local slap, hit = p and p.slap, p and p.hit
	if slap and slap < 1.0 then
		-- Обе ладони за плечо, потом по воде и вперёд
		local wind, go = bell(slap, 0, 0.2, 0.22, 0.34), bell(slap, 0.22, 0.36, 0.5, 0.95)
		local free = ease(slap / 0.12) * (1 - ease((slap - 0.6) / 0.4))
		yaw = (p :: Play).aim * bell(slap, 0, 0.2, 0.6, 1.0)
		local a = V3(0.75, 1.2, 0.35):Lerp(V3(0.45, 0.35, -1.75), ease((slap - 0.2) / 0.14))
		s.lh, s.rh = s.lh:Lerp(a, free), s.rh:Lerp(a, free)
		lw, rw = lw * (1 - free), rw * (1 - free)
		s.lean += V3(-0.15 * wind + 0.7 * go, 0, 0)
		s.look = s.look:Lerp(V3(0, 0.1, 0), free)
		push, sink = 0.45 * go, sink * (1 - go) - 0.25 * go
	end
	if hit and hit < 1.6 then
		-- Прилетело в лицо: отпрянул, закрылся, потом мотает головой
		local duck, shake = bell(hit, -0.12, 0.02, 0.35, 0.7), bell(hit, 0.5, 0.6, 1.0, 1.3)
		local side = (p :: Play).from
		s.lh, s.rh = s.lh:Lerp(V3(0.15, 0.95, -0.95), duck), s.rh:Lerp(V3(0.15, 1.05, -0.95), duck)
		lw, rw = lw * (1 - duck), rw * (1 - duck)
		s.lean += V3(-0.3 * duck, 0, -0.16 * side * duck)
		s.look = s.look:Lerp(V3(-0.5 * side, -0.35, 0), duck) + V3(0.75 * sin(hit * 34) * shake, 0, 0.3 * sin(hit * 34 + 1) * shake)
		push -= 0.3 * duck
		tip = 0.08 * sin(hit * 34) * shake
	end
	local x = 1.5 + 0.12 * u.k
	o.lh = { at = Y * (seat * V3(-x, Rules.RIM + 0.16, 1.5)), w = lw }
	o.rh = { at = Y * (seat * V3(x, Rules.RIM + 0.16, 1.5)), w = rw }
	local low = Rules.HIP + 0.25 * (1 - u.k) -- маленький сидит выше: иначе вода по нос
	return { at = hang(u, seat * CF(0, low - sink, 0.55 - push - 0.7 * dive) * A(0, yaw, tip)), s = s, o = o, name = "soak", soft = 0.16, wet = 1, towel = 1 }
end

-- Вошёл: walk до мостка, дальше по долям.
function Man.enter(i: number, walk: number, t: number, start: CFrame, u: Body): Out
	local foot, plank = Rules.FOOT, Rules.PLANK
	if t < walk then
		local w = Steps.go(start, Y * foot, clamp((t - 0.04) / (walk - 0.1), 0, 1), u.k, 2.7 * u.k, 0.65, 0.42 * u.k, 0.1)
		return { at = w.at, s = walking(w), o = { quick = true }, name = "walk", soft = 0.14, wet = 0, towel = 0 }
	end
	local e = t - walk
	if e < Rules.HOP then
		local v = e / Rules.HOP
		local p = foot.Position:Lerp(plank.Position, ease(v)) + V3(0, 4 * 1.3 * v * (1 - v), 0)
		local s = of({ hip = V3(0, -0.25 * (1 - sin(pi * v)), 0), lean = V3(0.15, 0, 0), lh = V3(0.7, -0.6 + 1.2 * sin(pi * v), -0.4), rh = V3(0.7, -0.6 + 1.2 * sin(pi * v), -0.4), lf = V3(0.45, 1.0 * sin(pi * v), -0.3), rf = V3(0.45, 0.6 * sin(pi * v), 0.3) })
		return { at = Y * CF(p) * plank.Rotation, s = s, o = { quick = true, sunk = true }, name = "hop", soft = 0.1, wet = 0, towel = 0 }
	end
	e -= Rules.HOP
	if e < Rules.TOE then
		-- Нога тянется к воде, касается, «горячо!», прыгает на другой и дует; махнул рукой: лезу
		local down = bell(e, 0.12, 0.42, 0.5, 0.58)
		local ouch = bell(e, 0.52, 0.6, 0.98, 1.12)
		local brave = ease((e - 1.12) / 0.25)
		local hop = ouch * abs(sin((e - 0.55) * 15))
		local s = of({
			hip = V3(0.18 * max(down, ouch), -0.12 - 0.42 * down + 0.16 * hop, 0), lean = V3(0.1 * down - 0.2 * ouch + 0.2 * brave, 0, -0.16 * down + 0.12 * ouch),
			back = V3(0.1 * ouch, 0, 0), look = V3(0, -0.45 * down - 0.3 * ouch + 0.15 * brave, 0),
			lh = V3(1.15, 0.1, -0.1):Lerp(V3(0.25, 0.35, -1.0), ouch):Lerp(V3(0.8, 0.5, -0.3), brave), rh = V3(1.15, 0.25, -0.1):Lerp(V3(0.25, 0.25, -1.0), ouch):Lerp(V3(0.8, 0.5, -0.3), brave),
			lf = V3(0.42, 0, 0.05):Lerp(V3(0.35, -0.42, -1.35), down):Lerp(V3(0.35, 1.15 + 0.12 * sin(e * 42), -1.15), ouch), rf = V3(0.42, 0, 0.05), lt = V3(0, -0.5 * down + 0.4 * ouch, 0), rt = V3(0, 0.35 * hop, 0),
		})
		return { at = Y * plank * CF(0, 0, -0.35 * ease(e / 0.3)), s = s, o = { quick = true, sunk = true }, name = "toe", soft = 0.09, wet = 0, towel = 0 }
	end
	e -= Rules.TOE
	local inside = CF(0, Rules.FLOOR, -6.7) * plank.Rotation
	if e < Rules.IN then
		local v = e / Rules.IN
		local a = plank.Position + plank.LookVector * 0.35
		local p = a:Lerp(inside.Position, ease(v)) + V3(0, 0.9 * sin(pi * v) * (1 - v), 0)
		local s = of({ hip = V3(0, -0.45 * v, 0), lean = V3(0.12, 0, 0), look = V3(0, 0.2, 0), lh = V3(1.1, 0.7, -0.1), rh = V3(1.1, 0.7, -0.1), lf = V3(0.45, 0.5 * (1 - v), -0.5 * (1 - v)), rf = V3(0.45, 0.9 * sin(pi * v), 0.3 * (1 - v)) })
		return { at = Y * CF(p) * plank.Rotation, s = s, o = { quick = true, sunk = true }, name = "in", soft = 0.1, wet = v, towel = 0 }
	end
	e -= Rules.IN
	local seat = Rules.seat(i)
	if e < Rules.WADE then
		-- Вброд: руки над водой, корпус раскачивает, у места поворот спиной к камням
		local w = Steps.go(Y * inside, Y * seat * CF(0, Rules.FLOOR, 0), clamp(e / Rules.WADE, 0, 1), u.k, 2.5 * u.k, 0.5, 0.45 * u.k, 0.1)
		local s = walking(w)
		local on = min(1, e / 0.2)
		s.hip += V3(0, -0.2 * on, 0)
		s.lean += V3(0.06, 0, 0.09 * w.sway)
		s.lh, s.rh = V3(1.05, 0.55 + 0.18 * w.sway, -0.25 - 0.25 * w.sway), V3(1.05, 0.55 - 0.18 * w.sway, -0.25 + 0.25 * w.sway)
		-- Полотенце кладёт на голову на ходу
		local put = bell(e, 0.5, 0.75, 1.0, 1.25)
		s.rh = s.rh:Lerp(V3(-0.15, 1.75, -0.25), put)
		return { at = w.at, s = s, o = { quick = true }, name = "wade", soft = 0.12, wet = 1, towel = ease((e - 0.7) / 0.1) }
	end
	e -= Rules.WADE
	local v = clamp(e / Rules.SIT, 0, 1)
	local done = Man.soak(i, 0, u, nil)
	local from = seat * CF(0, Rules.FLOOR, 0)
	local lie = Y:ToObjectSpace(done.at * CF(0, u.stand, 0))
	local at = CF((from * V3(0, u.stand - 0.25, 0)):Lerp(lie.Position, ease(v))) * from.Rotation
	local s = mix(of({ hip = V3(0, -0.25, 0), lh = V3(1.05, 0.55, -0.25), rh = V3(1.05, 0.55, -0.25), lf = V3(0.45, 0.1, 0), rf = V3(0.45, 0.1, 0) }), done.s, ease(v))
	return { at = hang(u, at), s = s, o = { quick = true, sunk = true }, name = "sit", soft = 0.12, wet = 1, towel = 1 }
end

---------------------------------------------------------------------------
-- Гейзер
---------------------------------------------------------------------------
local AIR: { (number, number) -> (Spec, CFrame) } = {
	-- Звезда: лежит на спине и медленно вертится
	function(q, _)
		return of({ back = V3(-0.25, 0, 0), look = V3(0.3 * sin(q * 2), 0.3, 0), lh = V3(1.5, 0.75 + 0.15 * sin(q * 6), 0.1), rh = V3(1.5, 0.75 - 0.15 * sin(q * 6), 0.1), lf = V3(1.15, 0.35, -0.2 + 0.15 * sin(q * 5)), rf = V3(1.15, 0.35, -0.2 - 0.15 * sin(q * 5)), lt = V3(0.4, 0.4, 0), rt = V3(0.4, 0.4, 0) }), A(0, q * 1.7, 0) * A(1.05 + 0.1 * sin(q * 3), 0, 0)
	end,
	-- Сидит по-турецки, как будто так и надо
	function(q, _)
		return of({ look = V3(0, 0.15, 0.08 * sin(q * 2)), back = V3(0.03 * sin(q * 3), 0, 0), lh = V3(0.75, -0.95, -0.85), rh = V3(0.75, -0.95, -0.85), lf = V3(0.15, 1.75, -0.95), rf = V3(0.15, 1.75, -0.95), lt = V3(1.1, -0.4, 0), rt = V3(1.1, -0.4, 0) }), A(0, 0.25 * sin(q * 1.6), 0.08 * sin(q * 2.7))
	end,
	-- Летит, как герой: животом на струе, кулак вперёд
	function(q, _)
		return of({ back = V3(-0.35, 0, 0), look = V3(0, 0.85, 0), lh = V3(0.35, -1.5, 0.3), rh = V3(0.15, 1.85, -0.1), lf = V3(0.4, 0.1, 0.35 + 0.1 * sin(q * 9)), rf = V3(0.4, 0.5, 0.5 - 0.1 * sin(q * 9)), lt = V3(0, 0.8, 0), rt = V3(0, 0.8, 0) }), A(0, 0.5 * sin(q * 1.1), 0) * A(-1.35 + 0.1 * sin(q * 4), 0, 0.12 * sin(q * 2.2))
	end,
	-- Бежит по воздуху и гребёт
	function(q, _)
		local r = q * 15
		return of({ lean = V3(0.15, 0, 0), look = V3(0.3 * sin(q * 5), -0.5, 0), lh = V3(1.1, 0.9 * sin(r), 0.7 * cos(r)), rh = V3(1.1, -0.9 * sin(r), -0.7 * cos(r)), lf = V3(0.5, 0.5 + 0.6 * max(0, sin(r)), 0.9 * cos(r)), rf = V3(0.5, 0.5 + 0.6 * max(0, -sin(r)), -0.9 * cos(r)), lt = V3(0, 0.5, 0), rt = V3(0, 0.5, 0) }), A(0, 0.4 * sin(q * 2.3), 0.22 * sin(q * 5))
	end,
}
function Man.style(i: number, roll: number): number
	return (i + math.floor(roll * 97)) % 4 + 1
end
function Man.fly(i: number, roll: number, e: number, u: Body): Out
	local seat = Rules.seat(i)
	local soak = Man.soak(i, 3 + e, u, nil)
	local lift = Rules.lift(i, e)
	local o: any = { sunk = true, quick = true }
	local base = Rules.HIP + 0.25 * (1 - u.k)
	if e < Rules.RUMBLE then
		-- Вода задрожала: смотрит под себя, на соседа, вцепился в камни
		local r = ease((e - 0.25) / 0.4)
		local shiver = r * (0.3 + 0.7 * e / Rules.RUMBLE)
		local s = mix(soak.s, of({ lean = V3(0.12, 0, 0), look = V3(0, -0.75, 0), lh = V3(1.0, -0.4, 0.2), rh = V3(1.0, -0.4, 0.2), lf = V3(0.5, 1.5, -1.3), rf = V3(0.5, 1.5, -1.3), lt = V3(0.2, -0.6, 0), rt = V3(0.2, -0.6, 0) }), r)
		local glance = bell(e, 0.95, 1.1, 1.4, 1.55)
		s.look = s.look:Lerp(V3(if i % 2 == 0 then 1 else -1, 0.1, 0), glance) + V3(0, 0.05 * sin(e * 60) * shiver, 0)
		o.lh, o.rh = soak.o.lh, soak.o.rh
		return { at = hang(u, seat * CF(0.05 * sin(e * 71) * shiver, base + 0.18 * shiver + 0.05 * sin(e * 57) * shiver, 0.55 - 0.35 * r)), s = s, o = o, name = "rumble", soft = 0.1, wet = 1, towel = 1 }
	end
	local q = e - Rules.RUMBLE
	local air, turn = AIR[Man.style(i, roll)](q, i)
	local center = seat * CF(0, base, 0.2)
	if e < Rules.DOWN then
		local up = ease((q - 0.35) / 0.5) -- сперва сложило пополам, потом принял позу
		local jolt = of({ back = V3(0.45, 0, 0), look = V3(0, 0.6, 0), lh = V3(0.8, -1.3, 0.2), rh = V3(0.8, -1.3, 0.2), lf = V3(0.5, 0.9, -1.4), rf = V3(0.5, 0.9, -1.2), lt = V3(0.2, 0.3, 0), rt = V3(0.2, 0.3, 0) })
		local s = mix(jolt, air, up)
		local rot = CF():Lerp(turn, up)
		-- Вода кончилась: завис, посмотрел вниз, замахал, сжался в бомбочку
		local w = e - Rules.OFF
		if w > 0 then
			local oh = ease(w / 0.12)
			local flap = sin(w * 38)
			s = mix(s, of({ look = V3(0, -0.8, 0), lh = V3(1.3, 0.7 * flap, 0), rh = V3(1.3, 0.7 * flap, 0), lf = V3(0.5, 0.3, 0.1), rf = V3(0.5, 0.3, -0.1), lt = V3(0, 0.6, 0), rt = V3(0, 0.6, 0) }), oh)
			local ball = ease((w - Rules.HANG - 0.12) / 0.3)
			s = mix(s, of({ back = V3(0.5, 0, 0), look = V3(0, -0.35, 0), lh = V3(0.2, -0.95, -1.05), rh = V3(0.2, -0.95, -1.05), lf = V3(0.4, 1.7, -0.9), rf = V3(0.4, 1.7, -0.9) }), ball)
			rot = rot:Lerp(CF(), oh) * A(-2 * pi * ease((w - Rules.HANG) / (Rules.DOWN - Rules.OFF - Rules.HANG)), 0, 0)
		end
		return { at = hang(u, center * CF(0, lift + 0.9 * up * (if w > 0 then 0 else 1), 0) * rot), s = s, o = o, name = "geyser", soft = 0.1, wet = if q < 0.15 then 1 else 0, towel = 1 }
	end
	-- Бултых. Вынырнул, пустил фонтанчик, отряхнулся и снова растаял
	local w = e - Rules.DOWN
	local back = ease((w - 0.85) / 0.7)
	local pop = mix(of({ back = V3(0.4, 0, 0), look = V3(0, -0.3, 0), lh = V3(0.05, -0.95, -1), rh = V3(0.05, -0.95, -1), lf = V3(0.4, 1.7, -0.9), rf = V3(0.4, 1.7, -0.9) }), of({ lean = V3(-0.1, 0, 0), look = V3(0, 0.5, 0), lh = V3(-0.45, 0.72, -0.9), rh = V3(-0.45, 0.6, -0.94), lf = V3(0.5, 1.5, -1.4), rf = V3(0.5, 1.5, -1.4) }), ease((w - 0.25) / 0.3))
	local shake = bell(w, 0.95, 1.05, 1.35, 1.5)
	local s = mix(pop, soak.s, back)
	local low = bell(w, 0.7, 1.0, 1.35, 1.75) -- руки идут вниз перед собой и только потом в стороны
	s.lh, s.rh = pop.lh:Lerp(V3(0.15, 0.1, 0.1), back):Lerp(V3(-0.35, -0.8, -0.8), low), pop.rh:Lerp(V3(0.15, 0.1, 0.1), back):Lerp(V3(-0.35, -0.8, -0.8), low) -- на камни руки ведёт сам край, локти соседа не задевают
	s.look += V3(0.8 * sin(w * 34) * shake, 0, 0.3 * sin(w * 34 + 1) * shake)
	local grip = ease((w - 1.35) / 0.5)
	o.lh, o.rh = { at = soak.o.lh.at, w = grip }, { at = soak.o.rh.at, w = grip }
	local sat = Y:ToObjectSpace(soak.at * CF(0, u.stand, 0))
	return { at = hang(u, (center * CF(0, lift, 0)):Lerp(sat, back)), s = s, o = o, name = "plop", soft = 0.12, wet = 1, towel = 1 }
end
local _ = exp
return Man
