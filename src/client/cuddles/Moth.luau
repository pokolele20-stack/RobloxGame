--!strict
-- Лунный мотылёк. Летит на гостя, как на лампу: покружил, пропал из виду и сел сзади на плечи.
-- Главный миг: у гостя выросли крылья. Он машет руками, поднимается над двором и делает круг. Приземлились, и мотылёк свесился с макушки посмотреть ему в глаза.
local Cuddle = require(script.Parent.Parent.Cuddle)
local Kit = require(script.Parent.Kit)
local Fx = require(script.Parent.Parent.Fx)
local Sound = require(script.Parent.Parent.Sound)

local V3, CF, A = Vector3.new, CFrame.new, CFrame.Angles
local sin, cos, pi, abs, clamp = math.sin, math.cos, math.pi, math.abs, math.clamp
local hill, ease = Cuddle.hill, Cuddle.ease

local OF: Cuddle.Species = {
	soft = { TailL2 = { V3(0, -0.4, 1.6), 2.2, 0.35, 20, 0.4 }, TailR2 = { V3(0, -0.4, 1.6), 2.2, 0.35, 20, 0.4 } },
	legs = {}, toe = 0, paw = 0, hull = {}, poles = {}, spine = { "Head" },
}
local MOON, LILAC = Color3.fromHex("FBF4FF"), Color3.fromHex("C9B4FF")
-- Крылья: back назад (минус вперёд), up кверху; конец крыла запаздывает.
local function wings(v: any, back: number, tip: number, up: number)
	for side, s in { L = 1, R = -1 } :: { [string]: number } do
		v.add(`WingF{side}1`, 0, back * s, -up * s)
		v.add(`WingF{side}2`, 0, tip * s, -0.6 * up * s)
		v.add(`WingH{side}1`, 0, 0.8 * back * s, 0.4 * up * s)
	end
end
-- Порхает: phase общая у тела и крыльев, на взмахе тело подскакивает.
local function flap(v: any, phase: number, amp: number): number
	wings(v, 0.25 + amp * sin(phase), 0.8 * amp * sin(phase - 0.9), 0.1 * amp * cos(phase))
	v.add("Abdo1", 0.12 * amp * sin(phase - 0.5), 0, 0)
	v.add("Abdo2", 0.18 * amp * sin(phase - 1), 0, 0)
	return 0.16 * amp * cos(phase)
end
local function feel(v: any, x: number, y: number)
	v.add("FeelL1", x, y, 0)
	v.add("FeelR1", x, -y, 0)
end
local function dust(c: Cuddle.Scene, at: Vector3, count: number, speed: number)
	Fx.burst(CF(at), count, { color = MOON, color2 = LILAC, size = 0.55, life = 0.9, speed = speed, spread = 180, gravity = 3, glow = 1 })
end

local HIDE, LATCH, LIFT, DOWN, PEEK = 2.35, 3.05, 4.5, 7.35, 7.95
local Z, FACE = -7.2, 2 * pi + 0.6
local REST = V3(0, 3.85, 0.42) -- где тело у стоящего на месте
local RIDE = V3(0, 6.05, 1.75) -- где оно за плечами гостя
-- Полёт: место гостя и куда он повёрнут.
local function flight(t: number): (Vector3, number, number)
	local u = clamp((t - LIFT) / (DOWN - LIFT), 0, 1)
	local k = hill(t, LIFT, LIFT + 0.6, DOWN - 0.7, DOWN)
	local x, z = 1.9 * k * sin(2 * pi * u), -0.9 * (1 - cos(2 * pi * u))
	return V3(x, 3.1 * hill(t, LIFT, LIFT + 0.9, DOWN - 1, DOWN), Z + z), FACE + 2 * pi * ease((t - LIFT - 0.55) / 1.6), k
end
local bones: { [string]: { Cuddle.Key } } = {
	Head = { { 0, 0 }, { 1.0, -0.1 }, { HIDE, 0 }, { LATCH, -0.1 }, { 3.4, -0.35, 0, 0.12 }, { 3.9, -0.2, 0.2 }, { 4.2, -0.2, -0.2 }, { LIFT, 0.1 }, { DOWN, -0.2 }, { PEEK, -0.5 }, { 8.6, -0.55, 0, 0.25 }, { 9.3, -0.55, 0, -0.25 }, { 12, -0.5, 0, 0.1 } },
}
-- Лапки расставлены по плечам: голова гостя между ними.
for side, s in { L = -1, R = 1 } :: { [string]: number } do
	for leg, k in { F = 0.6, M = 0.55, B = 0.5 } :: { [string]: number } do
		bones[`Leg{leg}{side}`] = { { 0, 0 }, { HIDE, 0, 0, s * k * 1.2 }, { LATCH, -0.2, 0, s * k }, { PEEK, -0.2, 0, s * k }, { 8.35, if s < 0 and leg ~= "B" then -1 else -0.2, 0, s * k * 0.7 }, { 12, if s < 0 and leg ~= "B" then -1 else -0.2, 0, s * k * 0.7 } }
	end
end
local WAY: Cuddle.Way = {
	id = "moon_moth", long = 10, of = OF, spot = V3(-0.5, -15.5, 0), quick = { { LIFT - 0.1, LIFT + 0.4 }, { DOWN - 0.1, DOWN + 0.3 } }, show = { 8.2, 11 },
	leave = { { 0.7, LATCH, nil :: any, LATCH }, { LATCH, DOWN + 0.2, nil :: any, 7.8 }, { DOWN + 0.2, 10, nil :: any, 10 } },
	body = { { 0, 0, 0, 0 }, { 0.6, 0, 0.6, -0.4 }, { 12, 0, 0.6, -0.4 } }, turn = { { 0, 0.05 }, { 12, 0.05 } },
	bones = bones, feet = {},
	man = {
		at = { { 0, -0.5, -0.03, -15.5 }, { 0.95, 0, -0.06, Z }, { 1.7, 0, -0.1, Z }, { 2.4, 0, -0.06, Z }, { LATCH, 0, -0.06, Z }, { LATCH + 0.12, 0, -0.3, Z }, { 3.4, 0, -0.06, Z }, { 4.1, 0, -0.06, Z }, { LIFT - 0.12, 0, -0.75, Z }, { LIFT, 0, -0.1, Z }, { DOWN, 0, -0.1, Z }, { DOWN + 0.14, 0, -0.55, Z }, { DOWN + 0.45, 0, -0.06, Z }, { 12, 0, -0.06, Z } },
		turn = { { 0, -0.13, pi, 0 }, { 0.95, 0.08, pi, 0 }, { 1.25, 0.05, pi + 0.4, 0 }, { 1.75, 0.05, 2 * pi, 0 }, { 2.1, 0, FACE, 0 }, { LATCH, 0, FACE, 0 }, { LATCH + 0.12, -0.12, FACE, 0 }, { 3.5, 0.05, FACE, 0 }, { LIFT - 0.12, -0.2, FACE, 0 }, { LIFT + 0.3, -0.12, FACE, 0 }, { DOWN - 0.3, 0.05, FACE, 0 }, { DOWN + 0.14, -0.18, FACE, 0 }, { DOWN + 0.5, 0, FACE, 0 }, { 12, 0, FACE, 0 } },
		chest = { { 0, -0.05 }, { 1, 0.1 }, { 2.2, 0 }, { LATCH + 0.12, -0.25 }, { 3.4, 0.08 }, { 3.75, 0.05, -0.3 }, { 4.1, 0.05, 0.3 }, { LIFT - 0.12, -0.3 }, { LIFT + 0.3, 0.12 }, { DOWN - 0.3, 0.1 }, { DOWN + 0.14, -0.3 }, { PEEK, 0.08 }, { 12, 0.08 } },
		nod = { { 0, 0.15 }, { 1, 0.35 }, { 1.7, 0.35 }, { 2.15, 0.1, 0.55 }, { 2.4, 0.1, 0.55 }, { 2.62, 0.1, -0.55 }, { 2.9, 0.1, -0.5 }, { LATCH + 0.1, -0.35, 0 }, { 3.35, 0.35, 0 }, { 3.6, 0.05, 0.6 }, { 3.85, 0.05, 0.6 }, { 4.05, 0.05, -0.6 }, { 4.2, 0.05, -0.6 }, { LIFT, 0.2, 0 }, { 5.6, -0.15, 0 }, { 6.6, 0.1, 0 }, { DOWN + 0.14, -0.2 }, { PEEK, 0.18 }, { 8.7, 0.18, 0, 0.12 }, { 9.4, 0.18, 0, -0.12 }, { 12, 0.18 } },
		gaze = { { 0, "Head", 0, 3.5, -1, hold = 1.8 } },
		R = {
			{ 0, "r", 0.22, -1.95, -0.15, hold = 0.45 }, { 1.1, "r", 0.7, 0.3, -0.9 }, { 1.8, "r", 0.7, 0.2, -0.9 }, { 2.3, "r", 0.9, -0.3, -0.75 }, { 2.85, "r", 0.9, -0.3, -0.75 }, { LATCH + 0.12, "r", 1.1, 0.1, -0.3 }, { 3.5, "r", 0.8, -1.1, -0.2 }, { 4.0, "r", 1.2, -0.7, 0.1 }, { LIFT - 0.12, "r", 1.4, 0.7, 0.1 }, { LIFT + 0.05, "r", 1.5, -0.6, 0 }, { LIFT + 0.4, "r", 1.6, 0.1, 0.05 }, { DOWN - 0.1, "r", 1.6, 0.1, 0.05 },
			{ DOWN + 0.14, "r", 1.3, 0.5, -0.2 }, { PEEK, "r", 0.7, -0.9, -0.5 }, { 8.5, "r", 0.75, -1.3, 0.05 }, { 12, "r", 0.75, -1.3, 0.05 },
		},
		L = {
			{ 0, "l", 0.22, -1.95, -0.1, hold = 0.45 }, { 1.2, "l", 0.7, 0.2, -0.9 }, { 1.8, "l", 0.7, 0.3, -0.9 }, { 2.3, "l", 0.9, -0.3, -0.75 }, { 2.85, "l", 0.9, -0.3, -0.75 }, { LATCH + 0.12, "l", 1.1, 0.1, -0.3 }, { 3.5, "l", 0.8, -1.1, -0.2 }, { 4.0, "l", 1.2, -0.7, 0.1 }, { LIFT - 0.12, "l", 1.4, 0.7, 0.1 }, { LIFT + 0.05, "l", 1.5, -0.6, 0 }, { LIFT + 0.4, "l", 1.6, 0.1, 0.05 }, { DOWN - 0.1, "l", 1.6, 0.1, 0.05 },
			{ DOWN + 0.14, "l", 1.3, 0.5, -0.2 }, { PEEK, "l", 0.7, -0.5, -0.8 }, { 8.4, "Head", -0.66, 3.3, -1.32, n = V3(-0.9, 0, -0.4), up = 0.05 }, { 8.75, "Head", -0.55, 3.05, -1.3, n = V3(-0.8, -0.5, -0.35), up = 0.05 }, { 9.1, "Head", -0.66, 3.3, -1.32, n = V3(-0.9, 0, -0.4), up = 0.05 }, { 9.45, "Head", -0.55, 3.05, -1.3, n = V3(-0.8, -0.5, -0.35), up = 0.05 }, { 12, "Head", -0.66, 3.3, -1.32, n = V3(-0.9, 0, -0.4), up = 0.05 },
		},
		air = { { LIFT, DOWN, 0 } },
	},
	cam = {
		{ 0, -12.89, 5, -17.89, 0, 5, -5, 62 }, { 1.0, -10.4, 4.8, -17.4, 0, 5.2, -6.6, 56 }, { 1.7, -9.48, 4.67, -17.28, 0, 5.26, -6.89, 55.63 }, { 2.4, -8.6, 4.6, -17, 0, 5.3, -7, 55 }, { 3.6, -7.19, 6.86, -16.93, -0.03, 5.34, -7.25, 51.97 }, { 4.35, -6.9, 4.97, -17.73, 0.09, 6.32, -7.23, 59.74 }, { LIFT + 0.6, -7.16, 4.34, -16.88, -0.2, 6.18, -8.15, 55.6 }, { 5.75, -7.74, 4.83, -16.76, -0.34, 7.43, -7.64, 57.89 }, { 6.4, -7.37, 6.1, -17.69, 0, 7.2, -7.8, 58 }, { DOWN + 0.1, -6.53, 3.35, -16.4, -0.03, 5.07, -7.27, 55.56 }, { 8.6, -6.62, 6.82, -17.45, 0, 5.8, -7.2, 53.54 }, { 9.3, -7.6, 6.74, -15.7, -0.24, 5.71, -6.76, 55.85 }, { 10, -6.39, 6.81, -16.07, -0.01, 5.75, -7.1, 58.1 },
	},
	live = function(c: Cuddle.Scene, v: any, t: number)
		local fly = 1 - ease((t - LATCH + 0.1) / 0.2)
		local beat = 14 * t
		local hop = flap(v, beat, 0.75 * fly)
		feel(v, 0.08 * sin(t * 5), 0.06 * sin(t * 3.7))
		-- Круг вокруг гостя: справа, перед носом, слева и за спину.
		local a = 2 * pi * ease((t - 0.9) / (HIDE - 0.9))
		local orbit = V3(0, 0, Z) + V3(4.5 * sin(a), 5.6 + 0.5 * sin(2 * a) + hop, 4.5 * cos(a))
		local seat, yaw, up = flight(t)
		local on, turn = ease((t - HIDE - 0.1) / (LATCH - HIDE - 0.1)), CFrame.Angles(0, yaw, 0)
		local k = ease((t - 0.55) / 0.5)
		v.body = ((v.body :: Vector3) + V3(0, hop, 0)):Lerp(orbit - REST, k)
		v.turn = (v.turn :: Vector3):Lerp(V3(0.1, a + 0.5 * pi * hill(t, 0.9, 1.1, 2.1, HIDE), 0.3 * hill(t, 0.9, 1.1, 2.1, HIDE)), k)
		-- Взмах всего полёта: крылья, руки и тело в одном такте.
		local w = (t - LIFT) * 2 * pi * 1.9
		local row = up
		if on > 0 then
			local push = 0.22 * row * sin(w - 0.5)
			local lean = v.man.turn :: Vector3
			local bank = -0.22 * row * cos(2 * pi * clamp((t - LIFT) / (DOWN - LIFT), 0, 1))
			v.man.at = V3(seat.X, (v.man.at :: Vector3).Y + seat.Y + push, seat.Z)
			if t > LATCH then
				v.man.turn = V3(lean.X, yaw, lean.Z + bank)
			end
			local peek = ease((t - PEEK + 0.35) / 0.4)
			local frame = CF(v.man.at) * A(0, yaw, 0) * A(lean.X, 0, lean.Z + bank)
			local spot = frame * (RIDE + V3(0, 0.35 * peek, -0.55 * peek))
			v.body = (v.body :: Vector3):Lerp(spot - REST, on)
			v.turn = (v.turn :: Vector3):Lerp(V3(0.3 - 0.25 * peek + 0.7 * lean.X, yaw, lean.Z + bank), on)
			-- Расправил за спиной, гребёт, а в конце медленно складывает и раскрывает.
			local open = ease((t - 3.45) / 0.25)
			local idle = (1 - row) * on
			wings(v, on * (1.1 * (1 - open)) + idle * open * (0.25 + 0.3 * sin(t * 3)) + row * (0.15 + 0.6 * sin(w)), row * 0.5 * sin(w - 0.9) + idle * 0.15 * sin(t * 3 - 0.8), 0.25 * row * cos(w))
			v.hands.R, v.hands.L = V3(0, 0.65 * row * cos(w), 0), V3(0, 0.65 * row * cos(w), 0)
			-- Усы лезут в глаза.
			feel(v, -1.1 * hill(t, LATCH + 0.05, LATCH + 0.2, 3.5, 3.75) - 0.15 * peek, 0.2 * hill(t, LATCH, LATCH + 0.2, 3.5, 3.75) * sin(t * 17) + 0.1 * peek * sin(t * 6))
			-- Ноги тянутся следом.
			c.mark.kick = 0.35 * sin(w - 1.2)
		end
		if (row > 0.2 or t > 1 and t < HIDE) and (c.mark.d or 0) < t then
			c.mark.d = t + 0.05
			dust(c, Cuddle.on(c, if (t * 20) % 2 < 1 then "WingHL1" else "WingHR1", V3(if (t * 20) % 2 < 1 then -1.8 else 1.8, 1.6, 0.3)), 1, 2)
		end
	end,
	after = function(c: Cuddle.Scene, v: any, t: number)
		local k = hill(t, LIFT - 0.02, LIFT + 0.12, DOWN - 0.12, DOWN)
		if k > 0 then
			local kick = c.mark.kick or 0
			v.hang = { k = k, L = V3(-0.42, -1.95 + 0.1 * abs(kick), 0.55 - kick), R = V3(0.42, -1.95 + 0.1 * abs(kick), 0.75 + kick) }
		end
	end,
	cues = {
		{ 1.0, function() Sound.play("bo_fly", 1.9, 0.3) end }, { 1.7, function() Sound.play("bo_fly", 2, 0.25) end },
		{ LATCH, function(c: Cuddle.Scene) dust(c, (c.base * CF(0, 5.4, Z)).Position, 12, 9) Sound.play("step", 1.7, 0.4) end }, { 3.48, function(c: Cuddle.Scene) dust(c, (c.base * CF(0, 4.6, Z + 0.8)).Position, 14, 12) Sound.play("near", 2.2, 0.4) end },
		{ LIFT, function(c: Cuddle.Scene) Kit.snow(c, 0, Z, 14, 1.4, 13) Sound.play("jump", 1.2, 0.45) end }, { LIFT + 0.1, function() Sound.play("bo_fly", 1.3, 0.45) end }, { 5.6, function() Sound.play("bo_fly", 1.4, 0.35) end }, { 6.4, function() Sound.play("bo_fly", 1.5, 0.3) end },
		{ DOWN + 0.02, function(c: Cuddle.Scene) Kit.snow(c, 0, Z, 10, 1.2, 10) Sound.play("snow_hit", 1.2, 0.45) end },
		{ PEEK + 0.15, function(c: Cuddle.Scene) dust(c, (c.base * CF(0, 6.4, Z)).Position, 6, 6) Sound.play("near", 2.5, 0.3) end }, { 8.8, function() Sound.voice("moon_moth", "soft", nil, 0.25) end },
	},
}
local kit: any = WAY
kit.kit = { wings = wings, flap = flap, feel = feel, dust = dust, MOON = MOON, LILAC = LILAC }
return WAY
