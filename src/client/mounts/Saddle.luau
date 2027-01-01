--!strict
-- Седок: как сидит, чем занят в седле и как зовёт зверя. Общее для всех видов: файл вида берёт отсюда, что подходит, а посадку, сход и трюк пишет сам (StormWolf).
-- Числа в осях земли под зверем, в studs. k: размер тела игрока.
local Kit = require(script.Parent.Kit)
local Stance = require(script.Parent.Parent.Stance)

local Saddle = {}
local V3, A = Vector3.new, CFrame.Angles
local sin, pi, abs, max, clamp, exp = math.sin, math.pi, math.abs, math.max, math.clamp, math.exp
local ease, hill, near, wave = Kit.ease, Kit.hill, Kit.near, Kit.wave

-- Как повёрнут корень тела при таком наклоне: так его ставит Stance.put.
local function turnOf(s: Stance.Spec): CFrame
	return A(0, s.lean.Y, 0) * A(-s.lean.X, 0, -s.lean.Z)
end
-- Таз ложится на спину там, где она сейчас. over: насколько привстал.
function Saddle.rest(one: any, s: Stance.Spec, over: number?)
	local k, stand = one.doll.k, one.doll.d.stand
	if one.look.pad then
		local up = Kit.touch(one.body, s.hip * k + V3(0, stand, 0), turnOf(s), one.low, one.deep)
		-- Опора переходит с одной грани меха на другую: сама поправка догоняет за пару кадров, иначе таз подбрасывает. Далёкий скачок это другая поза, он берётся сразу.
		local e = one.lay
		if not e or abs(up - e.now) > 0.7 then
			e = { t = one.body.t, was = up, now = up }
			one.lay = e
		elseif e.t ~= one.body.t then
			e.dt, e.t, e.was = one.body.t - e.t, one.body.t, e.now
		end
		e.now = e.was + (up - e.was) * (1 - exp(-(e.dt or 0) * 28))
		s.hip += V3(0, (e.now + (over or 0)) / k, 0)
	end
end

-- Сидит и едет. Числа, которые копятся от кадра к кадру (lean, drag, rush, gaze), ведёт Saddle.feel.
function Saddle.sit(one: any): Stance.Spec
	local b, k = one.body, one.doll.k
	local i = b.info
	local q = Kit.seat(b)
	local _, _, rz = q:ToEulerAnglesYXZ()
	local rx = one.tip -- спина клюёт, а плечи за ней не успевают
	local fast = clamp(i.speed / one.look.run, 0, 1.1)
	local air = one.air > 0
	local rush = one.rush
	local pitch = (one.look.stoop or 0.05) + (0.42 * ease(fast) + 0.3 * rush) * (one.look.bow or 1) -- пригибается к холке, на разгоне почти ложится на шею
	local lean, drag = one.lean, one.drag
	-- В прыжке привстаёт на толчке, наверху висит над седлом, на земле садится глубоко.
	local toss = if air then 0.16 * hill(one.leap, 0, 0.12, 0.2, 0.4) * ease(one.air / 0.1) + 0.26 * hill(one.leap, 0.24, 0.46, 0.72, 1) else 0.1 * hill(one.landed, 0.1, 0.2, 0.2, 0.36)
	local beat = if air then 0 else ease(fast) * one.force -- удар шага; force: каждый шаг немного другой
	local hang = one.look.hang
	local tuck = 0.28 * ease(fast) + 0.35 * one.tuck + 0.12 * rush
	local function foot(side: number): Vector3
		local swing = 0.09 * beat * wave(b.phase, 0.5 + 0.04 * side)
		local f = q * V3(hang.X * side, hang.Y * k + 0.1 * tuck + 0.5 * swing, hang.Z + 0.75 * tuck + 0.06 * sin(b.t * 1.4 + side) + swing)
		return V3(f.X * side, f.Y, f.Z) / k
	end
	local crouch = one.crouch
	local s: Stance.Spec = {
		hip = (q.Position + q.UpVector * (one.low + 0.07) - V3(0, one.doll.d.stand, 0)) / k,
		lean = V3(pitch * 0.55 - rx * 0.6 + lean.X * 0.4 + 0.05 * beat * wave(b.phase, 0.1), 0, -rz * 0.75 + lean.Z * 0.5),
		back = V3(pitch * 0.75 + drag.X * 0.9 + crouch - 0.13 * beat * wave(b.phase, 0.3), drag.Y + 0.05 * beat * wave(b.phase, 0.62), drag.Z * 0.75 + 0.05 * beat * wave(b.phase, 0.18) * one.odd),
		look = V3(one.gaze, 0.04 + 0.1 * crouch + 0.25 * rush + 0.05 * beat * wave(b.phase, 0.44), -drag.Z * 0.5),
		lh = V3(0.3, -1.4, -0.9), rh = V3(0.3, -1.4, -0.9), lf = foot(-1), rf = foot(1), lt = V3(0.4, 0.15 + tuck, 0), rt = V3(0.4, 0.15 + tuck, 0), tilt = Vector3.zero,
	}
	Saddle.rest(one, s, toss)
	return s
end

-- Пружины седока. Таз идёт за спиной зверя, плечи за тазом, поэтому опаздывают; глаза, наоборот, впереди всех.
function Saddle.feel(one: any, dt: number)
	local b = one.body
	local i = b.info
	local fast = clamp(i.speed / one.look.run, 0, 1)
	local go = b.spin[1]
	local gaze = clamp(near(one.want) * 0.9 + go * 0.14, -1, 1)
	one.gaze += (gaze - one.gaze) * (1 - exp(-dt * 11))
	local rush = clamp(i.accel / 30, 0, 1) * (1 - 0.6 * fast)
	one.rush += (rush - one.rush) * (1 - exp(-dt * (if rush > one.rush then 9 else 2.2)))
	if b.phase < one.phase0 - 0.5 then -- новый шаг
		one.force, one.odd = 0.65 + 0.6 * math.random(), if math.random() < 0.5 then -1 else 1
	end
	one.phase0 = b.phase
	one.tip += (select(1, Kit.seat(b):ToEulerAnglesYXZ()) - one.tip) * (1 - exp(-dt * 15))
	local goal = V3(clamp(-i.accel * 0.011, -0.2, 0.42) + 0.06 * fast * wave(b.phase, 0.24) + clamp(-b.bobV * 0.012, -0.12, 0.16), clamp(go * 0.05, -0.2, 0.2), clamp(-go * 0.11 * (0.35 + fast), -0.42, 0.42))
	-- Поджатые ноги и согнутая спина перетекают из полёта в приземление: скачком нельзя.
	local air = one.air > 0
	local crouch = if air then 0.26 * hill(one.leap, 0, 0.12, 0.3, 0.6) - 0.22 * hill(one.leap, 0.6, 0.85, 0.95, 1.2) else 0.4 * hill(one.landed, 0, 0.12, 0.15, 0.5)
	one.crouch += (crouch - one.crouch) * (1 - exp(-dt * 18))
	one.tuck += ((if air then 1 else 0) - one.tuck) * (1 - exp(-dt * 13))
	local n = max(1, math.ceil(dt / 0.009))
	local h = dt / n
	for _ = 1, n do
		one.leanV += ((goal - one.lean) * 130 - one.leanV * 15) * h
		one.lean += one.leanV * h
		one.dragV += ((one.lean - one.drag) * 70 - one.dragV * 9) * h
		one.drag += one.dragV * h
	end
end

-- Зовёт: увидел, свистнул с пальцами у рта, хлопнул по бедру, потянулся к загривку. Ноги в это время ведёт походка (Walk), поэтому считаются только спина, голова и руки.
-- t: секунд от просьбы, left: сколько осталось до того, как зверь встанет рядом. at: где он сейчас.
function Saddle.call(one: any, t: number, left: number, at: Vector3): (Stance.Spec, any)
	local s = Stance.of({})
	local to = one.spot:PointToObjectSpace(at)
	local yaw = clamp(math.atan2(-to.X, -to.Z), -1.5, 1.5)
	local see = ease(t / 0.22)
	local draw, blow = hill(t, 0, 0.2, 0.24, 0.34), hill(t, 0.24, 0.34, 0.62, 0.78)
	local slap = hill(t, 0.72, 0.86, 1.05, 1.2)
	local hop = abs(sin((t - 0.8) * 13)) * slap
	local reach = ease(1 - left / 0.42)
	s.back = V3(-0.1 * draw + 0.14 * blow + 0.16 * slap + 0.1 * reach, 0.35 * yaw * see * (1 - reach), 0.05 * slap)
	s.look = V3(yaw * see, 0.12 * blow - 0.1 * slap - 0.1 * reach, 0.08 * slap)
	s.rh = s.rh:Lerp(V3(-0.42, 0.42, -1.02), max(0.55 * draw, blow)):Lerp(V3(0.3, -1.5 + 0.35 * hop, -0.25 - 0.2 * hop), slap)
	s.lh = s.lh:Lerp(V3(0.5, -1.6, -0.3), blow):Lerp(V3(0.35, -1.1, -1.1), 0.6 * slap)
	return s, { reach = reach }
end

-- Поза в осях игрока становится позой в осях зверя: rel, где стоит игрок относительно зверя. Нужна, чтобы зов перетёк в посадку.
function Saddle.shift(doll: Stance.Doll, rel: CFrame)
	local s = doll.spec
	if not s then
		return
	end
	local k = doll.k
	local _, yaw = rel:ToEulerAnglesYXZ()
	if yaw < -3 then -- лицом к лицу: всегда плюс пи, иначе между позами он крутанётся
		yaw += 2 * pi
	end
	local function put(v: Vector3, side: number): Vector3
		local p = rel * (V3(v.X * side, v.Y, v.Z) * k) / k
		return V3(p.X * side, p.Y, p.Z)
	end
	local out = table.clone(s)
	out.hip, out.lf, out.rf = put(s.hip, 1), put(s.lf, -1), put(s.rf, 1)
	out.lean += V3(0, yaw, 0)
	out.look += V3(yaw, 0, 0)
	out.lt += V3(yaw, 0, 0)
	out.rt -= V3(yaw, 0, 0)
	doll.spec = out
	if doll.eye then
		doll.eye = rel:VectorToWorldSpace(doll.eye)
	end
end

-- Жесты в седле, пока зверь стоит: поправился, погладил, оглянулся, потянулся.
local GESTURE: { [string]: { long: number, run: (any, Stance.Spec, number, number, any) -> () } } = {
	pat = { long = 1.9, run = function(one, s, u, side, o)
		local on = hill(u, 0, 0.22, 0.78, 1)
		local rub = sin(u * 26)
		local p = Kit.grip(one.body, side) + V3(0.35 * side, 0.12 + 0.1 * max(0, rub), -0.3 - 0.25 * sin(u * 13))
		s.back += V3(0.4, -0.2 * side, 0.12 * side) * on
		s.look += V3(-0.35 * side, -0.4, 0) * on
		o[if side > 0 then "rh" else "lh"] = { p = p, on = ease(on * 1.6) }
	end },
	slap = { long = 1.5, run = function(one, s, u, side, o) -- три хлопка по шее, наклонившись вбок: видно издали
		local on = hill(u, 0, 0.16, 0.8, 1)
		local up = abs(sin(clamp((u - 0.12) / 0.7, 0, 1) * pi * 3))
		s.back += V3(0.42, -0.3 * side, 0.3 * side) * on * math.min(1, one.doll.k ^ -3) -- высокому не надо ложиться на шею, рука длиннее
		s.lean += V3(0, 0, 0.12 * side) * on
		s.look += V3(-0.5 * side, -0.35 + 0.1 * up, 0.12 * side) * on
		o[if side > 0 then "rh" else "lh"] = { p = Kit.grip(one.body, side) + V3(0.75 * side, -0.1 + 0.75 * up, -0.35), on = on }
	end },
	shift = { long = 1.5, run = function(_, s, u, side)
		local up, sway = hill(u, 0.05, 0.3, 0.45, 0.8), sin(u * pi * 2) * hill(u, 0, 0.2, 0.8, 1)
		s.hip += V3(0.08 * sway * side, 0.1 * up, -0.05 * up)
		s.back += V3(0.16 * up, 0, 0.13 * sway * side)
		s.lean += V3(0, 0, 0.07 * sway * side)
		s.look += V3(0.2 * sway, -0.1 * up, 0)
	end },
	around = { long = 2.3, run = function(_, s, u, side, o)
		local on = hill(u, 0, 0.25, 0.72, 1)
		s.back += V3(-0.1, 0.5 * side, 0) * on
		s.look += V3(1.05 * side, 0.05, 0) * on
		o[if side > 0 then "lh" else "rh"] = { free = on } -- рука упирается в круп
		if side > 0 then
			s.lh = s.lh:Lerp(V3(0.45, -1.55, 0.75), on)
		else
			s.rh = s.rh:Lerp(V3(0.45, -1.55, 0.75), on)
		end
	end },
	stretch = { long = 2.2, run = function(_, s, u, side, o)
		local on = hill(u, 0.05, 0.35, 0.65, 1)
		s.back += V3(-0.3, 0.12 * side, 0.08 * side) * on
		s.look += V3(0, 0.45, 0.1 * side) * on
		o.lh, o.rh = { free = on }, { free = on }
		s.lh, s.rh = s.lh:Lerp(V3(0.55, 1.5, 0.1), on), s.rh:Lerp(V3(0.5, 1.65, -0.1), on)
	end },
	-- На бегу.
	glance = { long = 1.2, run = function(_, s, u, side)
		local on = hill(u, 0, 0.3, 0.6, 1)
		s.back += V3(-0.08, 0.35 * side, 0.05 * side) * on
		s.look += V3(1.0 * side, 0.05, 0) * on
	end },
	cheer = { long = 1.7, run = function(one, s, u, side, o)
		local on = hill(u, 0, 0.22, 0.75, 1)
		local spin = u * 19
		s.back += V3(-0.24, -0.12 * side, 0.1 * side) * on
		s.look += V3(0.1 * side, 0.2, 0) * on
		local key = if side > 0 then "rh" else "lh"
		o[key] = { free = on }
		;(s :: any)[key] = (s :: any)[key]:Lerp(V3(0.7 + 0.32 * sin(spin), 1.75, -0.2 + 0.35 * math.cos(spin)), on)
		local _ = one
	end },
	low = { long = 1.5, run = function(_, s, u, side)
		local on = hill(u, 0, 0.25, 0.7, 1)
		s.back += V3(0.3, 0, 0.06 * side) * on
		s.look += V3(0, 0.3, 0.1 * side) * on
	end },
}
Saddle.GESTURE = GESTURE
Saddle.RACE = { "glance", "low", "cheer", "glance" }
Saddle.ORDER = { "pat", "shift", "around", "shift", "pat", "stretch" }

-- Чем занять руки, без одного ритма: по шее хлопает раз в 4–7 секунд, между хлопками остальное вразнобой.
local OTHER = { "shift", "around", "around", "stretch", "glance", "shift", "around" }
function Saddle.fidget(one: any): string
	local now = one.body.t
	if now > (one.patAt or 0) then
		one.patAt = now + 4 + 3 * math.random()
		one.last = "slap"
		return "slap"
	end
	local pick = OTHER[math.random(#OTHER)]
	if pick == one.last then
		pick = if pick == "shift" then "around" else "shift"
	end
	one.last = pick
	return pick
end

-- Проводы, секунды: повернулся (корень вертит Mount), хлопнул по боку, машет рукой над головой, смотрит вслед. to: где зверь в осях игрока.
Saddle.BYE = 2.7
function Saddle.bye(one: any, t: number, to: Vector3): (Stance.Spec, any)
	local s = Stance.of({})
	local yaw = clamp(math.atan2(-to.X, -to.Z), -1.45, 1.45)
	local see = hill(t, 0, 0.2, 2.2, 2.65)
	local by = clamp(one.look.wide + 2.6 - V3(to.X, 0, to.Z).Magnitude, 0, 1) -- отошёл: по боку уже не хлопнуть, сразу машет
	local pat, tap = by * hill(t, 0.02, 0.2, 0.55, 0.75), abs(sin((t - 0.18) * 12))
	local wag, glad = hill(t, 0.2 + 0.55 * by, 0.5 + 0.5 * by, 2.1, 2.5), sin(t * 9.5)
	s.look = V3(yaw * see, (0.12 + 0.1 * wag) * see, 0.07 * wag * sin(t * 4.7))
	s.back = V3(0.1 * pat - 0.1 * wag, 0.3 * yaw * see, 0.05 * wag * glad)
	s.rh = s.rh:Lerp(V3(0.5 - 0.5 * yaw, 0.15 + 0.16 * tap, -1.25 + 0.12 * tap), pat):Lerp(V3(0.62 + 0.5 * glad, 1.6 - 0.22 * glad * glad, -0.8), wag) -- кисть перед головой и выше неё: взмах виден и сзади, и сбоку
	s.lh = s.lh:Lerp(V3(0.35, -1.45, -0.35), 0.6 * see)
	return s, {}
end

return Saddle
