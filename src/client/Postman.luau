--!strict
-- Морж-почтальон: тело по пружинам. Сцена говорит, куда смотреть и какое дело идёт, а вес, отставание головы, живота, шарфа и сумки считаются здесь.
-- Ласты держат яйцо по-настоящему: конец ласта тянется к его боку, где бы оно ни было. Длины в единицах лепки, наружу всё в studs.
-- Порядок: Postman.play(p, имя), каждый кадр Postman.step(p, dt, место). Потом p.egg это место яйца, p.said говорит, что в этот миг случилось.
local Rig = require(script.Parent.Rig)

local Postman = {}
local V3, CF = Vector3.new, CFrame.new
local sin, cos, rad, exp, clamp, pi, max, min, abs = math.sin, math.cos, math.rad, math.exp, math.clamp, math.pi, math.max, math.min, math.abs
local ZERO = Vector3.zero
local SIDES: { [string]: number } = { L = -1, R = 1 }

type Spring = { x: Vector3, v: Vector3 }
-- egg: середина яйца, free: 0 едет вместе с грудью, 1 стоит в осях всего тела. L, R: насколько ласт держит яйцо, иначе он в своей точке at и смотрит в way, roll: ладонь вверх.
type Hand = { hold: number, at: Vector3, way: Vector3, roll: number }
type Pose = {
	body: Vector3, move: Vector3, chest: Vector3, neck: Vector3, head: Vector3, egg: Vector3, free: number, tilt: Vector3, L: Hand, R: Hand,
	lid: number, squint: number, brow: number, sad: number, jaw: number, cheek: number, flukeL: number, flukeR: number, hop: number, squash: number, cap: Vector3, tip: Vector3, flap: number, mind: number, size: number,
}
export type Postman = {
	rig: Rig.Rig, k: number, t: number, look: Vector3?, sink: number, act: string?, u: number, holds: boolean, egg: CFrame, grown: number, said: { string }, cheer: number,
	soft: { [string]: Spring }, heard: { [string]: boolean }, seen: { [string]: Vector3 }, next: number, blink: number, side: number, home: CFrame, give: Vector3?, back: { [string]: Vector3 },
}
Postman.EGG = 0.5 -- во сколько раз яйцо в ластах мельче вылепленного, в единицах лепки моржа
Postman.MID = 2.3 -- p.egg это середина его самого широкого места, она настолько выше низа вылепленного яйца
local R = 1.17 -- его радиус там
Postman.REST = V3(0, 3.75, -4.75) -- где оно лежит в покое: у живота, корона под клыками
local REST = Postman.REST
local HAND0 = V3(0, -0.24, -1.9).Unit -- куда смотрит ласт у вылепленного

-- Чем он сидит на досках: точки таза, x зеркалится. По ним таз не проваливается, как бы ни наклонился.
local SEAT = { V3(1.9, 0.22, 1.27), V3(2.1, 0.52, 2.4), V3(1.42, 0.2, -0.34), V3(1, 0.1, 2.64), V3(2.6, 0.75, 1.29), V3(1.36, 0.69, 3.38), V3(2.1, 1.39, -2.2), V3(1, 1.08, -2.63), V3(0.6, 0.64, -2.1), V3(0.2, 0.14, 2.97) }
local HIP = V3(0, 1, 0.6)
local LOW = 0.05
local HEEL, BALL = V3(0, -0.6, 1.1), V3(0, -0.56, -0.95) -- пятка и подушечка ступни от её кости

local function ease(u: number): number
	u = clamp(u, 0, 1)
	return u * u * (3 - 2 * u)
end
Postman.ease = ease
local function hill(t: number, a: number, b: number, c: number, d: number): number
	return ease((t - a) / (b - a)) * (1 - ease((t - c) / (d - c)))
end
Postman.hill = hill
-- Удар: сразу, дальше тает качаясь.
local function knock(t: number, at: number, hz: number, fade: number): number
	return if t < at then 0 else sin((t - at) * hz * 2 * pi) * exp(-(t - at) * fade)
end

function Postman.new(height: number): Postman
	local rig = Rig.new("post_walrus", height)
	return {
		rig = rig, k = rig.scale, t = 0, look = nil, sink = 0, act = nil, u = 0, holds = true, egg = CF(), grown = 1, said = {}, cheer = 0, soft = {}, heard = {}, seen = {}, next = 3, blink = 2, side = 1, home = CF(), give = nil, back = {},
	}
end

local function soft(p: Postman, key: string, want: Vector3, hz: number, damp: number, dt: number): Vector3
	local s = p.soft[key]
	if not s then
		s = { x = want, v = ZERO }
		p.soft[key] = s
	end
	local w = hz * 2 * pi
	local n = max(1, math.ceil(dt * w * 1.6))
	for _ = 1, n do
		local h = dt / n
		s.v += ((want - s.x) * w * w - s.v * 2 * damp * w) * h
		s.x += s.v * h
	end
	return s.x
end
local function num(p: Postman, key: string, want: number, hz: number, damp: number, dt: number): number
	return soft(p, key, V3(want, 0, 0), hz, damp, dt).X
end

local function sag(p: Postman, dt: number): number
	return clamp(soft(p, "sink", ZERO, 3.4, 0.24, dt).Y, -0.35, 0.12)
end

local function rest(): Pose
	return {
		body = ZERO, move = ZERO, chest = ZERO, neck = ZERO, head = ZERO, egg = REST, free = 0, tilt = ZERO,
		L = { hold = 1, at = V3(-2.3, 3.5, -3.1), way = V3(0.75, -0.2, -0.6), roll = 20 }, R = { hold = 1, at = V3(2.3, 3.5, -3.1), way = V3(-0.75, -0.2, -0.6), roll = 20 },
		lid = 0, squint = 0, brow = 0, sad = 0, jaw = 0, cheek = 0, flukeL = 0, flukeR = 0, hop = 0, squash = 0, cap = ZERO, tip = ZERO, flap = 0, mind = 0, size = 1,
	}
end

---------------------------------------------------------------------------
-- Дела. u: секунд с начала. say: звук или искры, один раз в свой миг.
---------------------------------------------------------------------------
type Say = (string, number) -> ()
type Act = { long: number, play: (any, number, Postman, Say) -> () }
local ACTS: { [string]: Act } = {}
Postman.ACTS = ACTS

local BRIM = V3(3.15, 8.05, -2.1) -- куда приходит запястье у козырька
local function toBrim(q: Pose, w: number, lift: Vector3)
	q.R.hold = min(q.R.hold, 1 - ease(w * 1.6))
	local out = sin(pi * clamp(w, 0, 1)) -- рука идёт дугой, мимо щеки и усов
	q.R.at = V3(2.3, 3.5, -3.1):Lerp(BRIM + lift, ease(w)) + V3(0.9, 0, -1.1) * out
	q.R.way = V3(-0.75, -0.2, -0.6):Lerp(V3(-0.74, 0.6, -0.3), ease(w)).Unit
	q.R.roll = 20 - 95 * ease(w)
	q.egg += V3(-0.42, 0.1, 0.12) * ease(w * 1.4) -- яйцо остаётся в одном ласте, прижатое к животу
	q.tilt += V3(0, 0, 9) * ease(w * 1.4)
end

-- Пересел: вес на один бок, другой ласт приподнялся и шлёпнул.
ACTS.shift = {
	long = 2.1,
	play = function(q: any, u: number, p: Postman, say: Say)
		local s = p.side
		local w = hill(u, 0.12, 0.62, 1.15, 1.75)
		q.body += V3(0, 5 * s * w, -9 * s * w + 2.5 * s * hill(u, 0, 0.14, 0.14, 0.34))
		q.move += V3(0.42 * s * w, 0.1 * w, 0)
		q.chest += V3(0, 0, 6 * s * w)
		q.head += V3(0, 0, 4 * s * w)
		local lift = 30 * hill(u, 0.35, 0.75, 0.95, 1.08) + 7 * knock(u, 1.08, 3, 5)
		if s > 0 then q.flukeL += lift else q.flukeR += lift end
		q.squint = max(q.squint, 0.5 * w)
		say("slap", 1.08)
	end,
}
-- Дует на яйцо: вдох всем телом, щёки шаром, долгий выдох, потом протирает бок ластом.
ACTS.blow = {
	long = 4.6,
	play = function(q: any, u: number, p: Postman, say: Say)
		local near = hill(u, 0, 0.6, 2.75, 3.3)
		local breath = hill(u, 0.55, 1.15, 1.25, 1.6)
		local out = hill(u, 1.3, 1.5, 2.3, 2.75)
		q.mind = max(q.mind, hill(u, 0, 0.3, 4, 4.5))
		q.egg += V3(0, 0.55, -0.75) * near
		q.chest += V3(7 * breath - 4 * out, 0, 0)
		q.body += V3(3 * breath - 2 * out, 0, 0)
		q.move += V3(0, 0.16 * breath - 0.1 * out, 0)
		q.neck += V3(4 * breath - 2 * out, 0, 0)
		q.head += V3(4 * breath - 3 * out, 0, 0)
		q.cheek = max(q.cheek, hill(u, 0.75, 1.2, 1.35, 2.6))
		q.jaw += 9 * out
		q.brow += 0.9 * breath - 0.4 * out
		q.squint = max(q.squint, 0.75 * out)
		local rub = hill(u, 2.85, 3.2, 4.0, 4.4)
		q.R.hold = min(q.R.hold, 1 - rub)
		local a = (u - 2.9) * 2 * pi * 1.7
		q.R.at = V3(1.85, 4.75 + 0.42 * sin(a), -3.75 + 0.34 * cos(a))
		q.R.way, q.R.roll = V3(-0.62, 0.05, -0.75), 8
		q.tilt += V3(0, 7 * sin(a) * rub, -5 * rub)
		q.head += V3(0, 0, -7 * rub)
		say("breath", 0.6) say("blow", 1.35) say("rub", 3.05) say("rub", 3.6) say("shine", 4.05)
	end,
}
-- Прижал яйцо к щеке и покачивается с закрытыми глазами.
ACTS.hug = {
	long = 4.8,
	play = function(q: any, u: number, _: Postman, say: Say)
		local w = hill(u, 0.1, 0.9, 3.9, 4.6)
		local a = sin((u - 0.6) * 2 * pi / 1.7)
		q.egg += V3(-0.75, 0.5, -0.3) * w
		q.tilt += V3(0, 0, -16) * w
		q.head += V3(0, 5, 13) * w
		q.neck += V3(-2, 0, 5) * w
		q.body += V3(0, 2 * a, 4.5 * a) * w
		q.chest += V3(0, 0, -2.5 * a) * w
		q.lid = max(q.lid, w)
		q.cheek = max(q.cheek, 0.25 * w)
		q.brow += 0.7 * w
		q.flukeL += 9 * max(0, a) * w
		q.flukeR += 9 * max(0, -a) * w
		say("hum", 0.8)
	end,
}
-- Узнал: брови вверх, привстал, приподнял фуражку.
ACTS.greet = {
	long = 3.2,
	play = function(q: any, u: number, _: Postman, say: Say)
		local up = hill(u, 0.02, 0.24, 0.5, 1)
		local w = clamp((u - 0.3) / 0.5, 0, 1) * (1 - clamp((u - 2.3) / 0.6, 0, 1))
		local raise = hill(u, 0.85, 1.12, 1.75, 2.15)
		q.brow += 1.5 * up + 0.7 * raise
		q.move += V3(0, 0.34 * up - 0.12 * hill(u, 0, 0.08, 0.08, 0.2), 0)
		q.body += V3(5 * up - 9 * raise, 0, 0)
		q.chest += V3(3 * up - 7 * raise, 0, 0)
		q.head += V3(-6 * raise, 0, -4 * raise)
		q.jaw += 13 * hill(u, 0.12, 0.3, 0.75, 1.1) + 9 * raise
		q.squint = max(q.squint, 0.7 * raise)
		q.cheek = max(q.cheek, 0.35 * raise)
		toBrim(q, w, V3(0.15, 1.0, -0.35) * raise)
		q.cap += V3(0.1, 0.95, -0.2) * raise
		q.tip += V3(-10, 0, -20) * raise
		say("hello", 0.15) say("cap", 0.98) say("capdown", 2.12)
	end,
}
-- Отметка: присел, три раза подпрыгнул на заду, ласты хлопают, яйцо поднято к гостю.
ACTS.joy = {
	long = 3.6,
	play = function(q: any, u: number, _: Postman, say: Say)
		local w = hill(u, 0.05, 0.35, 2.7, 3.4)
		q.brow += 1.5 * w
		q.lid = max(q.lid, hill(u, 1.1, 1.24, 2.25, 2.5)) -- зажмурился от радости
		q.jaw += 17 * hill(u, 0.2, 0.42, 2.4, 3.1)
		q.cheek = max(q.cheek, 0.5 * w)
		q.egg += V3(0, 0.55, -0.7) * w
		say("joy", 0.2)
		for i = 0, 2 do
			-- Присел 0.26, оттолкнулся ступнями, взлетел 0.4, сел всем весом.
			local a = u - 0.12 - i * 0.78
			local high = 1 - 0.14 * i
			local s = if i % 2 == 0 then 1 else -1
			local crouch = hill(a, 0, 0.2, 0.22, 0.32)
			local fly = clamp((a - 0.26) / 0.4, 0, 1)
			local land = hill(a, 0.64, 0.7, 0.72, 0.98)
			local air = 4 * fly * (1 - fly)
			q.squash += 0.5 * crouch + 0.62 * high * land - 0.16 * air
			q.chest += V3(-9 * crouch - 8 * land + 5 * air, 0, 0)
			q.head += V3(7 * crouch + 6 * land + 5 * air, 0, -4 * s * air)
			q.hop += 1.0 * high * air
			q.body += V3(0, 0, 5 * s * air)
			q.tilt += V3(0, 0, -9 * s * air)
			local toe = hill(a, 0.68, 0.76, 0.8, 0.98) -- сел, и носки подбросило
			q.flukeL += 24 * toe
			q.flukeR += 24 * toe
			say("push", 0.38 + i * 0.78)
			say("thump", 0.78 + i * 0.78)
		end
	end,
}
-- Вручение. Обещание взглядом, прощальный взгляд на яйцо, наклон всем весом, отпустил, выпрямился, отдал честь.
Postman.GIVE = { low = 2.35, let = 3.2, free = 3.55, salute = 4.75, done = 6.9 } -- яйцо внизу, гость взялся, ласты ушли, ласт у козырька, конец
local G = Postman.GIVE
ACTS.give = {
	long = G.done,
	play = function(q: any, u: number, p: Postman, say: Say)
		local to = p.give or V3(0, 0.2, -7.6)
		-- Прижал в последний раз.
		local bye = hill(u, 0.25, 0.7, 0.95, 1.4)
		q.egg += V3(-0.25, 0.45, -0.25) * bye
		q.head += V3(0, 0, 9) * bye
		q.lid = max(q.lid, hill(u, 0.4, 0.62, 0.95, 1.2))
		q.sad += 0.8 * hill(u, 0.3, 0.7, 1.5, 2.3)
		q.mind = max(q.mind, hill(u, 0.1, 0.3, 1.9, 2.3))
		-- Замах назад, потом наклон: сначала таз, за ним грудь, руки приходят последними.
		q.body += V3(5, 0, 0) * hill(u, 1.0, 1.32, 1.36, 1.75)
		local a, b, c = hill(u, 1.35, 2.2, 3.55, 4.4), hill(u, 1.45, 2.3, 3.6, 4.5), hill(u, 1.5, G.low, G.free + 0.1, 4.2)
		q.body += V3(-24, 0, 0) * a
		q.move += V3(0, 0.1, -0.55) * a
		q.chest += V3(-19, 0, 0) * b
		q.neck += V3(24, 0, 0) * b
		q.head += V3(19, 0, 0) * b
		q.free = c
		if u < G.let then
			q.egg = q.egg:Lerp(to, c) + V3(0, 0.75, 0) * sin(pi * ease((u - 1.5) / (G.low - 1.5))) -- дугой, через верх
		else
			q.egg = to -- дальше яйцо у гостя: ласты ещё придерживают и расходятся
		end
		local let = ease((u - G.let) / (G.free - G.let))
		for side, h in { [-1] = q.L, [1] = q.R } :: { [number]: Hand } do
			h.hold = min(h.hold, 1 - let)
			local open = to + V3(side * (2.1 + 0.7 * let), 0.5, 1.35)
			local back = ease((u - G.free - 0.1) / 0.9)
			h.at = open:Lerp(V3(side * 2.3, 3.2, -3.1), back)
			h.way = V3(-side * 0.1, 0.1, -1):Lerp(V3(-side * 0.75, -0.2, -0.6), back).Unit
			h.roll = 60 - 40 * back
		end
		q.brow += 1.1 * hill(u, G.let - 0.1, G.let + 0.2, 4.3, 4.8)
		q.jaw += 8 * hill(u, G.free, G.free + 0.3, 4.2, 4.6)
		-- Выпрямился с перелётом и отдал честь: рука взлетает быстро, стоит твёрдо, падает.
		q.body += V3(6, 0, 0) * hill(u, 4.35, 4.7, 5.9, 6.4)
		q.chest += V3(5, 0, 0) * hill(u, 4.4, G.salute, 5.9, 6.4)
		q.move += V3(0, 0.22, 0) * hill(u, 4.4, G.salute, 5.9, 6.4)
		local w = clamp((u - 4.45) / 0.36, 0, 1) * (1 - clamp((u - 6.05) / 0.45, 0, 1))
		if w > 0 then
			local keep = q.egg
			q.R.hold = 0
			toBrim(q, w, V3(0.12, 0.05, 0.1))
			q.egg = keep
		end
		q.brow -= 0.35 * hill(u, 4.5, 4.8, 5.7, 6.1)
		q.squint = max(q.squint, 0.7 * hill(u, 5.75, 6, 6.5, 6.9))
		q.cheek = max(q.cheek, 0.5 * hill(u, 5.75, 6, 6.5, 6.9))
		say("bye", 0.45) say("lean", 1.4) say("low", G.low) say("pass", G.let) say("salute", G.salute) say("smile", 5.8)
	end,
}
-- Следующее яйцо достаёт из сумки: заглянул, запустил ласт, вытащил.
ACTS.fetch = {
	long = 3,
	play = function(q: any, u: number, p: Postman, say: Say)
		local w = hill(u, 0.1, 0.6, 1.0, 1.65)
		local wow = hill(u, 0.92, 1.2, 1.6, 2.1) -- отпрянул: вот оно
		local bag = V3(3.55, 4.1, -0.4)
		q.body += V3(0, -9, -3) * w
		q.chest += V3(-3, -15, -5) * w
		q.neck += V3(-4, -14, 0) * w
		q.head += V3(-7, -20, -5) * w + V3(12, 0, 0) * wow
		q.chest += V3(7, 0, 0) * wow
		q.flap = max(q.flap, hill(u, 0.35, 0.7, 1.7, 2.1))
		local go = ease((u - 1.05) / 0.85)
		q.free = 1 - go
		q.egg = bag:Lerp(REST, go) + V3(1.0, -0.2, -2.5) * sin(pi * go) -- наружу и вперёд, мимо морды
		q.size = ease((u - 0.95) / 0.7)
		q.L.hold = min(q.L.hold, ease((u - 1.55) / 0.45))
		q.R.hold = ease((u - 0.8) / 0.3)
		q.R.at = V3(2.3, 3.5, -3.1):Lerp(V3(4.4, 5.1, -1), ease(u / 0.75))
		q.R.way = V3(-0.75, -0.2, -0.6):Lerp(V3(-0.2, -0.9, 0.3), ease(u / 0.75)).Unit
		q.brow += 0.8 * hill(u, 0.9, 1.1, 1.9, 2.4)
		q.squint = max(q.squint, 0.6 * hill(u, 1.7, 2, 2.5, 2.9))
		say("flap", 0.45) say("rummage", 0.7) say("shine", 1.2) say("flapdown", 1.95)
	end,
}
-- Просыпается под снегом: ворочается, рывком выпрямляется, отряхивает голову.
ACTS.rise = {
	long = 4.7,
	play = function(q: any, u: number, _: Postman, say: Say)
		local low = 1 - ease((u - 1.0) / 0.34)
		local up = hill(u, 1.02, 1.3, 1.35, 1.8)
		local over = ease((u - 2.55) / 0.35) * (1 - ease((u - 3.15) / 0.6)) -- нагнулся за яйцом
		-- Спит, свернувшись вокруг яйца: таз на досках, грудь и голова легли вперёд.
		q.body += V3(-9 * low + 7 * up - 7 * over, 0, 0)
		q.squash += 0.75 * low + 0.25 * over
		q.chest += V3(-15 * low - 15 * over, 0, 0)
		q.neck += V3(-5 * low, 0, 0)
		q.head += V3(9 * low + 4 * over, 0, 7 * low)
		q.body += V3(0, 0, 3.5 * sin(u * 9)) * hill(u, 0.15, 0.4, 0.7, 0.95)
		local shake = hill(u, 1.55, 1.75, 2.2, 2.55)
		local a = sin((u - 1.55) * 2 * pi * 3.1)
		q.head += V3(-3, 22 * a, 5 * a) * shake
		q.neck += V3(0, 9 * a, 0) * shake
		q.chest += V3(0, 4 * a, 0) * shake
		q.lid = max(q.lid, 1 - ease((u - 1.15) / 0.2), shake)
		q.brow += 1.4 * hill(u, 3.9, 4.1, 4.4, 4.7)
		q.mind = max(q.mind, hill(u, 2.45, 2.7, 3.7, 4.1))
		-- Яйцо всё это время стоит перед ним на досках, ласты на нём. Поднимает: сперва подался к нему, потом выпрямился вместе с ним.
		local go = ease((u - 3.05) / 0.8)
		local down = V3(0, Postman.MID * Postman.EGG + 0.12, -5.65)
		q.free = 1 - go
		q.egg = down:Lerp(REST, go) + V3(0, 0.35, -0.45) * sin(pi * go)
		local grip = max(low, ease((u - 2.7) / 0.3))
		q.L.hold, q.R.hold = min(q.L.hold, grip), min(q.R.hold, grip)
		say("stir", 0.2) say("rise", 1.02) say("shed", 1.7) say("shed", 2.05) say("shine", 3.75)
	end,
}

function Postman.play(p: Postman, name: string?)
	p.act, p.u = name, 0
	table.clear(p.heard)
end
-- Свободен ли для нового дела: вручение и пробуждение не прерываются.
function Postman.free(p: Postman): boolean
	return p.act == nil or p.act == "shift" or p.act == "blow" or p.act == "hug"
end

---------------------------------------------------------------------------
-- Кости
---------------------------------------------------------------------------
local function turn(r: Vector3): CFrame
	return CFrame.fromEulerAnglesYXZ(rad(r.X), rad(r.Y), rad(r.Z))
end
-- Кратчайший поворот одного направления в другое.
local function swing(a: Vector3, b: Vector3): CFrame
	a, b = a.Unit, b.Unit
	local axis = a:Cross(b)
	if axis.Magnitude < 1e-5 then
		return CFrame.identity
	end
	return CFrame.fromAxisAngle(axis.Unit, math.atan2(axis.Magnitude, a:Dot(b)))
end
local function put(p: Postman, name: string, at: CFrame)
	p.rig.nodes[p.rig.index[name]].rot = at
end
local function where(p: Postman, name: string): CFrame -- кость в осях тела, studs
	local node = p.rig.nodes[p.rig.index[name]]
	return (if node.parent then where(p, p.rig.nodes[node.parent].name) else CFrame.identity) * node.offset * node.rot
end

local function arm(p: Postman, side: string, s: number, at: Vector3, way: Vector3, roll: number)
	local nodes, index = p.rig.nodes, p.rig.index
	local one, two, three = nodes[index["Flip" .. side .. "1"]], nodes[index["Flip" .. side .. "2"]], nodes[index["Flip" .. side .. "3"]]
	local base = where(p, "Chest") * one.offset
	local a, b = two.offset.Position, three.offset.Position
	local goal = base:PointToObjectSpace(at)
	local full = a.Magnitude + b.Magnitude
	local far = goal.Magnitude
	if far > full * 0.88 then -- у предела локоть выпрямляется мягко
		far = full * (0.88 + 0.11 * (1 - exp((0.88 - far / full) / 0.11)))
	end
	far = max(far, abs(a.Magnitude - b.Magnitude) + 0.1 * p.k)
	local dir = goal.Unit
	local pole = V3(s, -0.75, 0.55)
	local out = (pole - dir * pole:Dot(dir)).Unit
	local along = (a:Dot(a) + far * far - b:Dot(b)) / (2 * far)
	local elbow = dir * along + out * max(0, a:Dot(a) - along * along) ^ 0.5
	local r1 = swing(a, elbow)
	local r2 = swing(b, r1:VectorToObjectSpace(dir * far - elbow))
	one.rot, two.rot = r1, r2
	local want = CFrame.fromAxisAngle(way, rad(roll) * s) * swing(HAND0, way)
	three.rot = (base * r1 * r2).Rotation:Inverse() * want
end

-- Насколько мотнуло: ускорение точки в осях её кости.
local function jerk(p: Postman, key: string, at: CFrame, dt: number): Vector3
	local now = at.Position / p.k
	local was, v = p.seen[key] or now, p.back[key] or ZERO
	local speed = (now - was) / dt
	p.seen[key], p.back[key] = now, speed
	local pull = (speed - v) / dt
	if pull.Magnitude > 60 then
		pull = pull.Unit * 60
	end
	return (at:VectorToObjectSpace(pull))
end

-- at: где стоит, лицом в -Z.
function Postman.step(p: Postman, dt: number, at: CFrame)
	dt = clamp(dt, 1 / 240, 0.1)
	local k = p.k
	p.t += dt
	table.clear(p.said)
	local t = p.t
	local q: any = rest()

	-- Дыхание: четыре с лишним секунды, живот вперёд, грудь вверх, голова чуть отстаёт.
	local b, b2 = sin(t * 2 * pi / 4.3), sin(t * 2 * pi / 4.3 - 0.7)
	q.chest += V3(1.5 * b, 0.6 * sin(t * 0.43), 0.8 * sin(t * 0.31))
	q.body += V3(0, 0, 0.9 * sin(t * 0.52))
	q.move += V3(0, 0.05 * b, 0)
	q.head += V3(-1.3 * b2, 0, 1.2 * sin(t * 0.37))
	q.egg += V3(0, 0.07 * b, -0.06 * b)

	local act = if p.act then ACTS[p.act] else nil
	if act then
		p.u += dt
		act.play(q, p.u, p, function(name: string, when: number)
			local key = name .. when
			if p.u >= when and not p.heard[key] then
				p.heard[key] = true
				if name ~= "none" and p.u < when + 0.3 then
					table.insert(p.said, name)
				end
			end
		end)
		if p.u >= act.long then
			p.act = nil
		end
	end
	if not p.holds and p.act ~= "give" and p.act ~= "fetch" then -- яиц больше нет: ласты на животе
		q.L.hold, q.R.hold = 0, 0
	end
	if p.cheer > 0 then
		q.squint, q.cheek = max(q.squint, 0.35 * p.cheer), max(q.cheek, 0.25 * p.cheer)
		q.brow += 0.35 * p.cheer
	end

	-- Взгляд: сначала глаза, потом голова, потом грудь.
	local head = where(p, "Head")
	local goal = p.look
	local rests: any = p.rig.nodes[p.rig.index.Chest]
	local target = if goal then at:PointToObjectSpace(goal) else V3(0, 6 * k, -40 * k)
	target = target:Lerp(where(p, "Chest") * (REST * k - rests.home), q.mind)
	local d = target - head.Position
	local yaw = clamp(math.deg(math.atan2(-d.X, -d.Z)), -100, 100)
	local pitch = clamp(math.deg(math.atan2(d.Y, V3(d.X, 0, d.Z).Magnitude)), -48, 40)
	local slow = soft(p, "gaze", V3(pitch, yaw, 0), 0.75, 0.9, dt)
	local quick = soft(p, "eyes", V3(pitch, yaw, 0), 3.2, 1, dt)
	local gy, gx = clamp(slow.Y, -72, 72), slow.X
	local body = soft(p, "body", q.body + V3(0.12 * gx, gy * 0.14, 0), 1.5, 0.62, dt)
	local move = soft(p, "move", q.move, 3.4, 0.6, dt)
	local chest = soft(p, "chest", q.chest + V3(0.14 * gx, gy * 0.2, -gy * 0.04), 1.9, 0.6, dt)
	local neck = soft(p, "neck", q.neck + V3(0.2 * gx, gy * 0.24, 0), 2.3, 0.62, dt)
	local face = soft(p, "head", q.head + V3(clamp(0.26 * gx, -11, 14), gy * 0.36, gy * 0.05), 2.8, 0.6, dt)
	local squash = num(p, "squash", q.squash, 4.6, 0.42, dt)
	local hip = CF(move) * turn(body)
	local deep = 9
	for _, v in SEAT do
		deep = min(deep, (hip * (v - HIP)).Y, (hip * (V3(-v.X, v.Y, v.Z) - HIP)).Y)
	end
	move += V3(0, max(0, LOW - HIP.Y - deep) + q.hop, 0) -- сидит на досках, прыжок поверх: пружина съела бы его высоту
	hip = CF(move * k) * turn(body)

	put(p, "Body", hip)
	put(p, "Chest", CF(V3(0, -squash, -0.25 * squash) * k) * turn(chest))
	put(p, "Neck", turn(neck))
	put(p, "Head", turn(face))

	-- Живот, сумка, шарф, фуражка: их тащит за телом.
	local shove = jerk(p, "chest", where(p, "Chest"), dt)
	local nod = jerk(p, "head", where(p, "Head"), dt)
	local belly = soft(p, "belly", V3(clamp(-shove.Y * 0.5, -9, 9) - 1.6 * b, 0, clamp(shove.X * 0.6, -8, 8)), 2.1, 0.22, dt)
	put(p, "Belly", CF(V3(0, 0.035 * b + belly.X * 0.012 - 0.35 * squash, -0.07 * b - 0.3 * squash) * k) * turn(belly))
	local bag = soft(p, "bag", V3(clamp(shove.Z * 0.9, -22, 22) - body.X * 0.7, 0, clamp(-shove.X * 0.9, -14, 5) - body.Z * 0.4), 1.5, 0.16, dt)
	put(p, "Bag", turn(V3(bag.X, 0, min(bag.Z, 3))))
	put(p, "Flap", turn(V3(0, 0, num(p, "flap", 105 * q.flap + clamp(-shove.Y * 0.8, 0, 12), 2.6, 0.4, dt))))
	local lean = body.X + chest.X -- шарф висит вниз, как бы ни наклонился морж
	local tail = soft(p, "scarf", V3(clamp(shove.Z * 1.2, -20, 20) - lean * 0.85, 0, clamp(-shove.X * 1.4, -20, 20) - (body.Z + chest.Z) * 0.8), 1.35, 0.2, dt)
	put(p, "ScarfA", turn(V3(max(tail.X, -4) * 0.6, 0, tail.Z * 0.6)))
	local last = soft(p, "scarf2", V3(max(tail.X, -4) * 0.75, 0, tail.Z * 0.9), 1.9, 0.2, dt)
	put(p, "ScarfA2", turn(last))
	local cap = soft(p, "cap", q.cap, 4.2, 0.55, dt)
	local tip = soft(p, "tip", q.tip + V3(clamp(nod.Z * 0.14, -4, 4), 0, clamp(-nod.X * 0.14, -4, 4)), 3, 0.4, dt)
	put(p, "Cap", CF(V3(cap.X, max(0, cap.Y + clamp(-nod.Y * 0.006, 0, 0.16)), cap.Z) * k) * turn(tip))

	-- Морда. Глаза доворачивают туда, куда голова ещё не пришла.
	local ex, ey = clamp(quick.X - (body.X + chest.X + neck.X + face.X), -20, 16), clamp(quick.Y - (body.Y + chest.Y + neck.Y + face.Y), -26, 26)
	if t > p.blink then
		p.blink = t + 1.6 + math.random() * 3.4
		p.soft.shut = { x = V3(0.05, 0, 0), v = V3(22, 0, 0) }
	end
	local shut = num(p, "shut", 0, 4.2, 0.9, dt)
	local lid = clamp(num(p, "lid", max(q.lid, q.squint * 0.42), 5, 0.9, dt) + shut * 1.25, 0, 1)
	local brow, sad = num(p, "brow", q.brow, 3.6, 0.5, dt), num(p, "sad", q.sad, 3, 0.8, dt)
	local jaw = num(p, "jaw", q.jaw, 4.4, 0.6, dt)
	local cheek = num(p, "cheek", q.cheek, 3.4, 0.5, dt)
	put(p, "Jaw", turn(V3(-max(0, jaw), 0, 0)))
	for side, s in SIDES do
		put(p, "Eye" .. side, CF(V3(0, 0, 0.16) * k * ease((lid - 0.55) / 0.35)) * turn(V3(ex, ey, 0))) -- закрытый глаз уходит под веко вместе с бликом
		put(p, "Lid" .. side, turn(V3(-Postman.LID * lid, 0, 0)))
		put(p, "Brow" .. side, CF(V3(0, 0.2 * brow - 0.25 * lid * 0.4, 0) * k) * turn(V3(0, 0, -s * (5 + 4 * brow + 15 * sad))))
		put(p, "Cheek" .. side, CF(V3(0.2 * s, 0.03, -0.1) * k * cheek))
		local pad = soft(p, "pad" .. side, V3(clamp(-nod.Y * 0.35, -9, 9) + 5 * cheek - 0.3 * jaw, 0, s * (2.2 * b2 + 5 * q.squint)), 3.2, 0.3, dt)
		put(p, "Pad" .. side, turn(pad))
		local fluke = num(p, "fluke" .. side, if s < 0 then q.flukeL else q.flukeR, 4.5, 0.55, dt)
		-- Таз качается, а ступни стоят на досках сами: носок поднимается от пятки, в прыжке пятка идёт вверх, носок толкается последним.
		local own: any = p.rig.nodes[p.rig.index["Fluke" .. side]]
		local toe, heel = CF(HEEL * k), CF(BALL * k)
		local push = -clamp(math.deg(math.atan(q.hop / 2.05)), 0, 30)
		local foot = CF(own.home + V3(0.25 * move.X, max(0, q.hop - 0.45) * 0.8, 0.2 * move.Z) * k)
			* toe * turn(V3(max(0, fluke), -s * 0.25 * max(0, fluke), 0)) * toe:Inverse() * heel * turn(V3(push, 0, 0)) * heel:Inverse()
		put(p, "Fluke" .. side, (where(p, "Body") * own.offset):Inverse() * foot)
	end

	-- Яйцо и ласты.
	local own = where(p, "Chest") * CF(-rests.home)
	local spot = soft(p, "egg", q.egg, if p.act == "give" then 7 else 3.4, if p.act == "give" then 1 else 0.72, dt)
	local lay = soft(p, "tilt", q.tilt, 2.6, 0.5, dt)
	local egg = own * CF(spot * k) * turn(lay)
	egg = egg:Lerp(CF(spot * k) * turn(lay), q.free)
	local grown = q.size
	for side, s in SIDES do
		local h: Hand = if s < 0 then q.L else q.R
		local w = num(p, "hold" .. side, h.hold, 4, 1, dt)
		-- У бока яйца: чуть ниже середины, ладонь вверх, будто оно может выскользнуть.
		local wrist = egg * (V3(s * (R * (0.4 + 0.6 * grown) + 0.62), -0.28, 1.28) * k)
		local way = egg:VectorToWorldSpace(V3(-s * 0.2, -0.2, -1).Unit)
		local free = own * (h.at * k)
		if p.act == "give" and p.u > G.low - 0.5 and p.u < 4.3 then
			free = h.at * k
		end
		local to = free:Lerp(wrist, clamp(w, 0, 1))
		local aim = own:VectorToWorldSpace(h.way.Unit):Lerp(way, clamp(w, 0, 1)).Unit
		local hand = soft(p, "hand" .. side, to / k, 6, 0.85, dt)
		if w > 0.97 then -- держит: ласт не отстаёт от яйца
			hand = to / k
			p.soft["hand" .. side].x = hand
		end
		arm(p, side, s, hand * k, soft(p, "way" .. side, aim, 5, 0.85, dt).Unit, num(p, "roll" .. side, h.roll + (38 - h.roll) * w, 4, 0.8, dt))
	end

	-- Помост на снегу: от посадки проседает и качается. Сцена опускает его на p.sink вместе с моржом.
	for _, name in p.said do
		if name == "thump" or name == "slap" then
			p.soft.sink = p.soft.sink or { x = ZERO, v = ZERO }
			p.soft.sink.v -= V3(0, if name == "thump" then 4.2 else 1, 0)
		end
	end
	p.sink = sag(p, dt)
	at += V3(0, p.sink, 0)
	p.home = at
	p.egg, p.grown = at * egg, grown
	p.rig:place(at)
end
Postman.LID = 98 -- на столько градусов веко закрывает глаз

return Postman
