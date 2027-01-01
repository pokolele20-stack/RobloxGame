--!strict
-- Грибной броненосец. Характер: суетливый копатель, возит на спине грибную семейку и очень ею гордится; седок сидит на большой шляпке, как на табурете. Главный миг: батут, зверь подкидывает седока на шляпке всё выше, споры попадают в нос, и он чихает так, что отлетает назад.
-- Как движется броненосец: короткие ноги, частая рысь вразвалку, нос у самой земли; удирая, скачет, задние вместе догоняют передние, панцирь держит спину почти прямой; от испуга подпрыгивает вверх на всех четырёх.
-- Числа в мерках и радианах модели (assets/models/shroom_armadillo.json), что значит каждое, сказано в Kit.
local Fx = require(script.Parent.Parent.Fx)
local Kit = require(script.Parent.Kit)
local Make = require(script.Parent.Parent.Make)
local Saddle = require(script.Parent.Saddle)
local Stance = require(script.Parent.Parent.Stance)
local V3, CF, A = Vector3.new, CFrame.new, CFrame.Angles
local sin, pi, max, min, abs, clamp = math.sin, math.pi, math.max, math.min, math.abs, math.clamp
local wave, hill, keys, ease = Kit.wave, Kit.hill, Kit.keys, Kit.ease
local TAU = pi * 2

local Beast: any = {
	firm = true, toe = 0.2, peel = 0.15, settle = 0.16, near = 0.92, height = 5.9, loft = 0.2, run = 30, nose = 4.8, zoom = 19, bounce = 14, start = 0.5, wide = 2, turn = 1, track = "claw", room = 7, spring = 1, soak = 0.5, touch = 0.43, close = 0.85, bye = true, bow = 0.55, stoop = 0.02,
	hinge = V3(0, 2.4, 0.9), on = "Body", seat = V3(0.12, 5.93, 1.05), hang = V3(1.65, -1.45, -0.55), grip = { V3(0.5, 5.6, 0.42) },
	pad = { { 0.1, 5.9, 0.8, 0 }, { -0.3, 5.75, 1, 0 }, { 0.6, 5.85, 1, 0 }, { 0.1, 5.95, 1.15, 0 }, { 0.28, 5.97, 1.26, 0 }, { -0.25, 5.75, 1.4, 0 }, { 0.6, 5.75, 1.45, 0 } },
	legs = { LegFL = { tip = 1.3, heel = 0.3 }, LegFR = { tip = 1.3, heel = 0.3 }, LegBL = { tip = 1.3, heel = 0.3 }, LegBR = { tip = 1.3, heel = 0.3 } },
	gaits = {
		{ name = "walk", gait = { from = 0, rate = function(v) return 0.6 + 0.2 * v end, duty = 0.62, high = { F = 0.5, B = 0.4 }, curl = { F = 0.5, B = 0.3 }, off = { LegBL = 0, LegFL = 0.25, LegBR = 0.5, LegFR = 0.75 }, hit = 0.25 } },
		{ name = "trot", gait = { from = 8, rate = function(v) return 1.1 + 0.11 * v end, duty = 0.46, high = { F = 0.6, B = 0.5 }, curl = { F = 0.6, B = 0.4 }, off = { LegFL = 0, LegBR = 0.03, LegFR = 0.5, LegBL = 0.53 }, hit = 0.35 } },
		{ name = "bound", gait = { from = 18, rate = function(v) return 0.113 * v end, duty = 0.34, high = { F = 0.7, B = 0.6 }, curl = { F = 0.7, B = 0.4 }, off = { LegBL = 0, LegBR = 0.07, LegFL = 0.46, LegFR = 0.56 }, hit = 0.6 } },
	},
	stride = {
		walk = { B = { roll0 = 0.0494, flat = 0.4, from = 0.275, sl = 0.285, ext = 0.921, swing = { { -0.1, V3(-0.201, -1.55, 1.33) }, { 0, V3(0.359, -1.34, 1.69) }, { 0.231, V3(-0.00623, -1.33, 1.48) }, { 0.624, V3(-0.177, -1.5, 0.616) }, { 0.82, V3(-0.221, -1.48, 0.309) }, { 0.91, V3(-0.341, -1.26, -0.0915) }, { 1, V3(0.0494, -1.55, -2.49e-05) }, { 1.1, V3(-0.342, -1.3, 0.154) } } }, F = { roll0 = 0.05, flat = 0.447, from = 0.161, sl = 0.147, ext = 0.921, swing = { { -0.1, V3(1.21, -0.733, 1.75) }, { 0, V3(0.574, -1.16, 1.53) }, { 0.171, V3(1.36, -0.55, 1.88) }, { 0.508, V3(1.39, -0.784, 1.68) }, { 0.753, V3(0.0646, -1.23, 1.07) }, { 0.91, V3(-0.145, -1.1, 0.689) }, { 1, V3(0.05, -1.64, 0.000624) }, { 1.1, V3(-0.146, -1.06, 0.918) } } } },
		trot = { B = { roll0 = 0.0377, flat = 0.286, from = 0.154, sl = 0.101, ext = 0.92, swing = { { -0.1, V3(0.761, -0.968, 1.62) }, { 0, V3(0.565, -1.14, 1.83) }, { 0.193, V3(1.22, -0.56, 1.85) }, { 0.52, V3(1.54, -0.603, 1.22) }, { 0.673, V3(1.25, -0.659, 1.01) }, { 0.91, V3(0.31, -1.04, 1.4) }, { 1, V3(0.0377, -1.68, 1.3e-06) }, { 1.1, V3(0.307, -0.987, 1.93) } } }, F = { roll0 = 0.05, flat = 0.379, from = 0.169, sl = 0.0563, ext = 0.921, swing = { { -0.1, V3(1.06, -0.908, 1.66) }, { 0, V3(0.802, -1.07, 1.54) }, { 0.119, V3(1.43, -0.749, 1.77) }, { 0.5, V3(1.85, -1.01, 1.12) }, { 0.82, V3(0.144, -0.869, 0.264) }, { 0.91, V3(0.0309, -0.746, 0.8) }, { 1, V3(0.05, -1.7, 2.27e-05) }, { 1.1, V3(0.0286, -0.628, 1.32) } } } },
		bound = { B = { roll0 = 0.05, flat = 0.6, from = 0.15, sl = 0.00399, ext = 0.921, swing = { { -0.1, V3(0.161, -0.551, 1.75) }, { 0, V3(0.946, -0.864, 1.97) }, { 0.329, V3(1.88, -0.517, 1.67) }, { 0.652, V3(1, -0.879, 0.958) }, { 0.82, V3(0.0627, -1.12, 0.615) }, { 0.91, V3(-0.982, -1.12, -0.646) }, { 1, V3(0.05, -1.69, 1.81e-05) }, { 1.1, V3(-0.984, -1.01, 0.507) } } }, F = { roll0 = 0.05, flat = 0.486, from = 0.156, sl = 0.0634, ext = 0.922, swing = { { -0.1, V3(0.0108, -0.711, 1.14) }, { 0, V3(1.03, -0.851, 1.67) }, { 0.426, V3(1.99, -0.973, 1.22) }, { 0.516, V3(1.78, -1, 0.897) }, { 0.65, V3(0.822, -0.97, 0.375) }, { 0.91, V3(0.136, -1.19, 0.394) }, { 1, V3(0.05, -1.71, -0.012) }, { 1.1, V3(0.134, -1.08, 1.48) } } } },
	},
	soft = { Tail1 = { 3, 0.45, 0.2 }, Tail2 = { 2.6, 0.4, 0.3 }, EarL = { 4.5, 0.35, 0.15 }, EarR = { 4.5, 0.35, 0.15 }, Jaw = { 4, 0.6, 0.06 } },
	lay = { { "Tail1", "Tail2", 0.25 } },
	poses = {},
}
local P = Beast.poses
local function grow(one: any): number -- числа в studs сняты при росте 5,9, рост зависит от уровня питомца
	return one.look.height / 5.9
end
local SPRAY: Make.Burst = { color = Color3.new(1, 1, 1), color2 = Color3.fromHex("C6DBF1"), size = 0.6, life = 0.55, speed = 14, spread = 28, gravity = 50 }
local KICK: Make.Burst = { color = Color3.new(1, 1, 1), color2 = Color3.fromHex("C6DBF1"), size = 0.45, life = 0.45, speed = 11, spread = 32, gravity = 58 }
local SPORE: Make.Burst = { color = Color3.fromHex("FFE9B0"), color2 = Color3.fromHex("F58AA6"), size = 0.28, life = 1, speed = 7, spread = 60, gravity = -3, smoke = true }

-- Хвост: в покое кончик вверх; low опускает, side вправо.
local function tail(o: Kit.Pose, low: number, side: number, sway: number, t: number)
	o.Tail1 = V3(low, side + sway * sin(t), 0)
	o.Tail2 = V3(0.5 * low - 0.1, 0.8 * side + 1.2 * sway * sin(t - 0.9), 0)
end
-- Уши: back прижаты, side врозь.
local function ears(o: Kit.Pose, back: number, flick: number)
	o.EarL, o.EarR = V3(back + flick, 0, 0.12 * back), V3(back - flick, 0, -0.12 * back)
end
-- Стоит: нос работает без остановки, уши ловят звуки.
local function breathe(o: Kit.Pose, t: number)
	local air = sin(t * 2.3)
	o.y, o.swell, o.pitch = 0.03 + 0.02 * air, 0.05 * air, 0.006 * air
	o.x, o.roll = 0.05 * sin(t * 0.7), -0.015 * sin(t * 0.7)
	o.nose, o.look, o.tilt = -0.02 + 0.03 * sin(t * 9) * (0.5 + 0.5 * sin(t * 0.9)) + 0.05 * sin(t * 0.8), 0.24 * sin(t * 0.5) + 0.06 * sin(t * 1.3 + 1), 0.05 * sin(t * 0.7 + 2)
	o.jaw = 0.03 + 0.03 * air
	tail(o, 0.05, 0, 0.18, t * 1.4)
	ears(o, 0.05 * air, 0.2 * max(0, sin(t * 1.1) - 0.7) * sin(t * 24))
end
function P.idle(o: Kit.Pose, _: number, i: Kit.Info)
	breathe(o, i.t)
end
function P.walk(o: Kit.Pose, p: number, i: Kit.Info) -- вразвалку, нюхает дорогу
	o.y = 0.06 + 0.05 * wave(p, 0.12, 2)
	o.x, o.roll = -0.1 * wave(p, 0.05), 0.07 * wave(p, 0.05)
	o.pitch, o.bend, o.twist = 0.015 * wave(p, 0.2, 2), 0.08 * wave(p, 0.3), 0.04 * wave(p, 0.28)
	o.nose, o.look = -0.12 + 0.05 * wave(p, 0.32, 2), -0.1 * wave(p, 0.3)
	tail(o, 0.05, 0, 0.22, TAU * p)
	ears(o, 0.1, 0.06 * wave(p, 0.3))
	local _ = i
	o.BL, o.BR, o.FL, o.FR = V3(0, 0, 0.754), V3(0, 0, 0.754), V3(0, 0, 1.31), V3(0, 0, 1.31)
end
function P.trot(o: Kit.Pose, p: number, i: Kit.Info)
	o.y = 0.08 + 0.08 * wave(p, 0.44, 2)
	o.pitch, o.roll = 0.015 * wave(p, 0.3, 2), 0.06 * wave(p, 0.2)
	o.bend, o.twist = 0.05 * wave(p, 0.25), 0.03 * wave(p, 0.3)
	o.nose, o.jaw = -0.04 + 0.04 * wave(p, 0.55, 2), 0.06
	tail(o, -0.05 + 0.06 * wave(p, 0.5, 2), 0, 0.14, TAU * p)
	ears(o, 0.22 + 0.08 * wave(p, 0.5, 2), 0)
	local _ = i
	o.BL, o.BR, o.FL, o.FR = V3(0, 0, 0.942), V3(0, 0, 0.942), V3(0, 0, 1.47), V3(0, 0, 1.47)
end
function P.bound(o: Kit.Pose, p: number, i: Kit.Info) -- панцирь не гнётся: качается весь целиком, как бочонок
	o.y = 0.12 + 0.08 * wave(p, 0.93) + 0.07 * wave(p, 0.92, 2)
	o.z = -0.06 * wave(p, 0.35)
	o.pitch, o.arch = -0.01 + 0.085 * wave(p, 0.32), 0.09 * wave(p, 0.91)
	o.roll = 0.03 * wave(p, 0.05)
	o.nose, o.jaw = 0.1 - 0.07 * wave(p, 0.3), 0.14 + 0.08 * wave(p, 0.1)
	tail(o, -0.2 + 0.22 * wave(p, 0.6), 0, 0.08, TAU * p)
	ears(o, 0.45 + 0.14 * wave(p, 0.55), 0)
	local _ = i
	o.BL, o.BR, o.FL, o.FR = V3(0, 0, 1.28), V3(0, 0, 1.28), V3(0, 0, 1.7), V3(0, 0, 1.7)
end
local function legs(o: Kit.Pose, front: Vector3, back: Vector3, c: number, d: number)
	o.fFL, o.fFR, o.fBL, o.fBR = 1, 1, 1, 1
	o.FL, o.FR, o.BL, o.BR = front, front, back, back
	o.cFL, o.cFR, o.cBL, o.cBR = c, c, d, d
end
function P.air(o: Kit.Pose, _: number, i: Kit.Info) -- лапы врозь, как у настоящего, когда испугается
	local u = i.own.leap or 0.5
	o.dug = if i.own.dug then 1 else nil
	legs(o, keys({ { 0, V3(0, 0.4, -0.2) }, { 0.25, V3(0.25, 0.7, -0.7) }, { 0.6, V3(0.3, 0.6, -0.8) }, { 0.88, V3(0.05, 0.1, -0.5) }, { 1, V3(0, 0, -0.3) } }, u), keys({ { 0, V3(0, 0.05, 0.6) }, { 0.3, V3(0.25, 0.5, 0.9) }, { 0.6, V3(0.25, 0.6, 0.5) }, { 0.88, V3(0.05, 0.3, -0.1) }, { 1, V3(0, 0.1, -0.3) } }, u), keys({ { 0, 0.7 }, { 0.35, 0.5 }, { 0.7, 0.1 }, { 1, 0 } }, u), keys({ { 0, 0.5 }, { 0.4, 0.8 }, { 0.75, 0.4 }, { 1, 0.1 } }, u))
	o.y = keys({ { 0, -0.1 }, { 0.2, 0 }, { 0.5, 0.05 }, { 1, 0 } }, u)
	o.pitch = keys({ { 0, 0.16 }, { 0.3, 0.12 }, { 0.6, -0.02 }, { 1, -0.1 } }, u)
	o.nose, o.jaw = 0.12, 0.3
	tail(o, keys({ { 0, 0.15 }, { 0.5, -0.1 }, { 1, -0.35 } }, u), 0, 0.06, i.t * 6)
	ears(o, keys({ { 0, 0.5 }, { 0.5, 0.1 }, { 1, -0.35 } }, u), 0)
end
function P.land(o: Kit.Pose, _: number, i: Kit.Info)
	breathe(o, i.t)
	o.y, o.pitch = -0.32, -0.03
	o.nose, o.jaw = -0.08, 0.2
	tail(o, -0.2, 0, 0.1, i.t * 2)
	ears(o, 0.3, 0)
end

function Beast.rest(b: Kit.Body, side: number): Vector3 -- держится за край шляпки перед собой
	local g = b.look.grip[1]
	return Kit.bone(b, "Body") * (V3(g.X * side + 0.1, g.Y, g.Z) * b.s - b.homes.Body)
end

---------------------------------------------------------------------------
-- Трюк «батут»: трижды подбрасывает седока на шляпке, каждый раз выше; споры сыплются, нос зачесался, чихнул и отлетел назад
---------------------------------------------------------------------------
local LONG = 4.75
local HOP = { { 0.42, 0.88, 0.55 }, { 1, 1.58, 1 }, { 1.72, 2.48, 1.75 } } -- вылетел, сел, высота в studs
local SNEEZE, BACK = 3.42, 4.05 -- чихнул, пошёл обратно
local function toss(t: number): (number, number) -- высота седока и доля полёта
	for _, h in HOP do
		if t > h[1] and t < h[2] then
			local u = (t - h[1]) / (h[2] - h[1])
			return 4 * h[3] * u * (1 - u), sin(pi * u)
		end
	end
	return 0, 0
end
local function buck(t: number): number -- спина: принял, присел, толкнул
	local y = -0.3 * hill(t, 0.1, 0.3, 0.32, 0.42)
	for n, h in HOP do
		y += (0.14 + 0.05 * n) * hill(t, h[1] - 0.1, h[1] + 0.01, h[1] + 0.05, h[1] + 0.24) - (0.24 + 0.09 * n) * hill(t, h[2] - 0.01, h[2] + 0.07, h[2] + 0.08, h[2] + (if n < 3 then 0.15 else 0.4))
	end
	return y
end
function P.trick(o: Kit.Pose, _: number, i: Kit.Info)
	local t = (i.own.trick or 0) * LONG
	local way = -(i.own.view or 1)
	breathe(o, i.t)
	local calm = 1 - hill(t, 0, 0.12, LONG - 0.35, LONG)
	o.look, o.tilt, o.roll, o.x = o.look * calm, o.tilt * calm, o.roll * calm, o.x * calm
	local y = buck(t)
	local high, _ = toss(t)
	local peek = hill(t, 0.02, 0.2, 2.3, 2.6) -- косится вверх на седока
	-- «А... а... а-а-а»: вдох в три ступени, на третьей замер.
	local draw = 0.3 * hill(t, 2.6, 2.74, SNEEZE - 0.1, SNEEZE) + 0.3 * hill(t, 2.86, 3, SNEEZE - 0.1, SNEEZE) + 0.4 * hill(t, 3.1, 3.26, SNEEZE - 0.08, SNEEZE)
	local itch = hill(t, 2.5, 2.65, SNEEZE - 0.15, SNEEZE - 0.05) * sin(t * 40)
	local burst = hill(t, SNEEZE - 0.04, SNEEZE + 0.05, SNEEZE + 0.1, SNEEZE + 0.34)
	local shake = hill(t, SNEEZE + 0.3, SNEEZE + 0.42, BACK + 0.05, BACK + 0.3)
	local r = sin(t * 27)
	o.y += y + 0.12 * draw - 0.3 * burst
	o.pitch += 0.16 * y * -1 * (if t < 0.45 then 0.3 else 1) + 0.1 * draw - 0.12 * burst
	o.z = keys({ { SNEEZE - 0.02, 0 }, { SNEEZE + 0.12, 0.85 }, { SNEEZE + 0.3, 1 }, { BACK, 0.95 }, { LONG - 0.15, 0 } }, t)
	o.roll += 0.08 * shake * r
	o.twist, o.bend = 0.05 * shake * sin(t * 27 - 0.8), 0.06 * shake * sin(t * 27 - 1.2)
	o.swell += 0.35 * draw - 0.1 * burst
	o.nose += 0.12 * peek + 0.05 * high + 0.55 * draw + 0.03 * itch - 0.62 * burst
	o.look += way * -0.35 * peek * (1 - draw) + 0.3 * shake * sin(t * 27 - 1.5)
	o.tilt += way * 0.12 * peek + 0.2 * shake * sin(t * 27 - 1.5)
	o.jaw += 0.5 * draw + 0.75 * burst
	tail(o, 0.1 - 0.9 * y - 0.3 * draw + 0.5 * burst, 0, 0.5 * shake, t * 27)
	ears(o, -0.25 * peek + 0.7 * draw - 0.7 * burst, 0.5 * shake * r + 0.05 * itch)
end
Beast.trick = { long = LONG, sound = 0.09, event = "soft" }
function Beast.stunt(one: any, u: number, s: Stance.Spec, hands: any, _: number, tools: any)
	local t, b = u * LONG, one.body
	local own, base: CFrame, o = b.own, one.at, b.o
	local way = -(own.view or 1)
	if u < 0.03 then
		own.lit = 0
	end
	local cap = base * CF(0, 0, (o.z or 0) * b.s) * Kit.seat(b)
	local n = if t < HOP[1][1] then 0 elseif t < HOP[1][2] then 1 elseif t < HOP[2][1] then 2 elseif t < HOP[2][2] then 3 elseif t < HOP[3][1] then 4 elseif t < HOP[3][2] then 5 elseif t < SNEEZE then 6 else 7
	if n > own.lit then
		own.lit = n
		if n == 7 then -- чих: снег и споры из-под носа
			local nose = base * Kit.bone(b, "Head") * CF(0, 0, -2.6 * b.s)
			Fx.burst(nose * A(-1.5, 0, 0), 12, SPRAY)
			Fx.burst(nose * A(-1.3, 0, 0), 12, SPORE)
			tools.puff(nose.Position, 1.5)
			tools.hear(base.Position, "whoosh", 1.5, 0.8)
			tools.hear(base.Position, "land", 1.25, 0.6)
		elseif n % 2 == 1 then -- вылетел
			tools.hear(base.Position, "jump", 1.15 + 0.1 * n, 0.55)
		else -- сел: шляпка сыплет спорами
			for m = 0, 5 do
				Fx.burst(cap * A(0, m * pi / 3, 0) * CF(0, -0.3, -0.9) * A(-1.1, 0, 0), n + 1, SPORE)
			end
			tools.hear(base.Position, "land", 1.5 - 0.1 * n, 0.45 + 0.07 * n)
			Kit.hit(b, (0.5 + 0.25 * n) * b.s)
		end
	end
	-- Седок: держится за край; первый подскок удивился, на втором руки в стороны, на третьем вверх и ноги врозь; на чихе клюнул вперёд; хохочет и похлопывает шляпку.
	local k = one.doll.k
	local high, air = toss(t)
	local second, third = air * (if t > HOP[2][1] and t < HOP[2][2] then 1 else 0), air * (if t > HOP[3][1] and t < HOP[3][2] then 1 else 0)
	local sag = 0
	for m, h in HOP do
		sag += (0.5 + 0.2 * m) * hill(t, h[2] - 0.02, h[2] + 0.07, h[2] + 0.08, h[2] + (if m < 3 then 0.16 else 0.4))
	end
	local wait, clap = hill(t, 2.75, 3, SNEEZE - 0.06, SNEEZE + 0.02), hill(t, SNEEZE, SNEEZE + 0.09, SNEEZE + 0.12, SNEEZE + 0.45)
	local glad = hill(t, SNEEZE + 0.45, SNEEZE + 0.65, LONG - 0.35, LONG - 0.05)
	local ha = sin(t * 17)
	s.hip += V3(0, (high + 0.3 * hill(t, SNEEZE + 0.02, SNEEZE + 0.12, SNEEZE + 0.14, SNEEZE + 0.28)) / k, 0)
	s.back += V3(-0.1 * air + 0.22 * sag + 0.25 * wait + 0.4 * clap - 0.1 * glad + 0.05 * glad * ha, 0.1 * way * wait, 0)
	s.lean += V3(0.12 * clap, 0, 0)
	s.look += V3(0.25 * way * wait, 0.15 * air - 0.12 * sag - 0.35 * wait + 0.2 * glad, 0)
	local kick = V3(0.35 * second + 0.55 * third, 0.25 * air + 0.5 * third, 0) / k
	s.lf += kick
	s.rf += kick
	local free = max(second, third)
	hands.lh, hands.rh = { free = max(free, 0) }, { free = max(free, glad) }
	s.lh = s.lh:Lerp(V3(1.35, 0.15, 0.1), second):Lerp(V3(0.6, 1.55, 0.15), third)
	s.rh = s.rh:Lerp(V3(1.35, 0.15, 0.1), second):Lerp(V3(0.6, 1.55, 0.15), third):Lerp(V3(0.75, -1.05 + 0.2 * ha, -0.35), glad)
end

---------------------------------------------------------------------------
-- Посадка: зверь лёг на брюхо; ногой на край панциря, руками за шляпку, через неё верхом; шляпка пружинит
---------------------------------------------------------------------------
local X0, Z0 = 3.7, 0.9 -- где стоит игрок: у бока, лицом к нему, studs
local STEP, SAT = 0.42, 1 -- на панцире, сел
function Beast.berth(one: any): CFrame
	local side, g = one.side, grow(one)
	return (CF(side * X0 * g, 0, Z0 * g) * A(0, side * pi / 2, 0)):Inverse()
end
local function flat(o: Kit.Pose, down: number) -- лёг на брюхо
	o.y -= 0.8 * down
end
function P.board(o: Kit.Pose, _: number, i: Kit.Info)
	local t, side = i.own.board or 0, i.own.side or -1
	breathe(o, i.t)
	local down = ease(t / 0.28) * (1 - ease((t - SAT - 0.2) / 0.3))
	local sag = 0.6 * hill(t, STEP - 0.03, STEP + 0.07, STEP + 0.1, STEP + 0.3) + hill(t, SAT - 0.02, SAT + 0.07, SAT + 0.09, SAT + 0.22)
	local pop = hill(t, SAT + 0.1, SAT + 0.24, SAT + 0.27, SAT + 0.5)
	flat(o, down)
	o.y += 0.16 * pop - 0.12 * sag
	o.roll = -side * 0.07 * hill(t, STEP - 0.05, STEP + 0.1, 0.62, 0.85) -- под ногой качнулся к игроку
	o.look = side * keys({ { -0.35, 0 }, { -0.05, -0.6 }, { 0.55, -0.55 }, { 1.05, 0 } }, t)
	o.tilt = -side * 0.14 * down
	o.nose += 0.1 * down + 0.15 * pop
	o.jaw += 0.15 * sag
	tail(o, 0.05, -0.2 * side * down, 0.2, i.t * 5)
	ears(o, 0.25 * sag - 0.2 * pop, side * 0.15 * down)
end
Beast.board = { view = 1.25, long = 1.68, root = 0.4, free = 1.32, sat = SAT, weight = 2, pose = function(one: any, t: number): (string?, number)
	one.body.own.board, one.body.own.side = t, one.side
	return if t < 1.6 then "board" else nil, if t < 1.6 then 0.34 else 0.25
end }
local DIG = 0.4
function Beast.arrive(one: any, base: CFrame, dt: number, tools: any): (CFrame, string?, number)
	local b, t = one.body, one.t
	local left = one.gap - t
	local want: string?, swift = nil, 0.18
	b.own.side = one.side
	local way = one.way
	if way and abs(way.turn) > 2.6 then
		way.turn = if abs(way.turn) > 3.6 then way.turn - TAU * (if way.turn > 0 then 1 else -1) else way.turn -- доворачивает короткой стороной и начинает сразу
		way.out, way.late = 0, 0
	end
	if not one.hits.dig then -- и не крутится на месте: не быстрее 3,8 рад/с
		local _, yaw = base:ToEulerAnglesYXZ()
		local off = (yaw - (one.face or yaw) + pi) % TAU - pi
		one.face = (one.face or yaw) + clamp(off, -3.8 * dt, 3.8 * dt)
		base = CF(base.Position) * A(0, one.face, 0)
	else
		local p = one.start.Position
		local w = if t < DIG then ease(t / DIG) else 1 - ease((t - DIG) / 0.3)
		tools.mound(one, p, w, if t < DIG then w * sin(t * 46) else 0, 1)
		if t > DIG and not one.hits.out then
			one.hits.out = true
			tools.blast(p)
		end
		local j = (t - DIG) / 0.5
		if j < 1 then
			b.own.leap = clamp(0.1 + 0.9 * j, 0, 1)
			base *= CF(0, -8 * grow(one) * (1 - ease((j + 0.08) / 0.42)) + 2.2 * max(0, sin(pi * clamp((j - 0.1) / 0.9, 0, 1))), 0)
			want, swift = "air", 0.05
			b.own.dug = j < 0.45
		elseif not one.hits.down then
			one.hits.down = true
			Kit.hit(b, 3 * b.s)
			tools.puff(base.Position, 1.4)
			tools.hear(base.Position, "land", 1.05, 0.7)
		end
	end
	if left < 0.16 and want == nil then
		b.own.board = -left
		want, swift = "board", 0.26
	end
	return base, want, swift
end
function Beast.call(one: any, t: number, left: number, at: Vector3): (Stance.Spec, any)
	local s, how = Saddle.call(one, t, left + 0.35, at)
	how.reach = 0
	return s, how
end
local function spot(one: any, bone: string, p: Vector3): Vector3 -- точка зверя там, где она сейчас, как для левой стороны
	local b = one.body
	local r = Kit.bone(b, bone) * (V3(-one.side * p.X, p.Y, p.Z) * b.s - b.homes[bone])
	return V3(-one.side * r.X, r.Y, r.Z)
end
local function holds(one: any): (Vector3, Vector3)
	local near, far = Beast.rest(one.body, one.side), Beast.rest(one.body, -one.side)
	if one.side > 0 then
		near, far = V3(-near.X, near.Y, near.Z), V3(-far.X, far.Y, far.Z)
	end
	return near, far
end
local function shell(one: any): Vector3 -- край панциря, на который встаёт; пока лезет, зверь качается, ступень идёт плавно
	local p, hits = spot(one, "Body", V3(-1.72, 3.2, 0.62)), one.hits
	hits.shell = if hits.shell then hits.shell:Lerp(p, 0.25) else p
	return hits.shell
end
function Beast.climb(one: any, t: number, tools: any): (Stance.Spec, any)
	local b, k, g = one.body, one.doll.k, grow(one)
	local ride = Saddle.sit(one)
	if one.side > 0 then
		ride = Stance.flip(ride)
	end
	local function v(p: Vector3): Vector3
		return p / k
	end
	local function l(p: Vector3): Vector3
		return V3(-p.X, p.Y, p.Z) / k
	end
	local yaw = -pi / 2
	local G = V3(-X0, 0, Z0) * g
	local stiff = not one.doll.d.knees
	local dip = if stiff then 0.12 else 0.45
	local on = shell(one)
	local seat = ride.hip * k
	local top = spot(one, "Body", V3(-0.3, 5.3, 2)).Y -- над малыми грибами проносит ногу
	local S: any = {
		hip = { { 0, v(G) }, { 0.12, v(G + V3(0, -dip * k, 0)) }, { 0.28, v(G:Lerp(on, 0.5) + V3(-0.15, 0.95, 0)) }, { STEP, v(on + V3(-0.55, -0.25 * k, 0)) }, { 0.6, v(V3(-1.35 * g - 0.3, max(seat.Y, on.Y) + 0.35, seat.Z + 0.1)) }, { 0.8, v(seat + V3(-0.4, 0.75, 0.15)) }, { SAT, ride.hip } },
		lean = { { 0, V3(0, yaw, 0) }, { 0.12, V3(0.3, yaw, 0) }, { STEP, V3(0.35, yaw, 0) }, { 0.62, V3(0.45, yaw * 0.7, -0.1) }, { 0.82, V3(0.2, yaw * 0.2, -0.15) }, { SAT, ride.lean } },
		back = { { 0, Vector3.zero }, { 0.12, V3(0.3, 0, 0) }, { STEP, V3(0.2, 0, 0) }, { 0.82, V3(0.15, 0.1, 0.1) }, { SAT, ride.back } },
		look = { { 0, V3(yaw, 0, 0) }, { STEP, V3(yaw + 0.2, 0.1, 0) }, { 0.8, V3(-0.2, -0.2, 0) }, { SAT, ride.look } },
		lf = { { 0, l(G + V3(0.02, 0, -0.45)) }, { 0.13, l(G + V3(0.02, 0, -0.45)) }, { 0.28, l(G:Lerp(on, 0.55) + V3(-0.15, 1.5, -0.1)) }, { STEP, l(on) }, { 0.76, l(on) }, { 0.9, l(on:Lerp(V3(-ride.lf.X, ride.lf.Y, ride.lf.Z) * k, 0.55) + V3(-0.35, 0.15, -0.1)) }, { SAT, ride.lf } },
		rf = { { 0, v(G + V3(-0.02, 0, 0.45)) }, { 0.2, v(G + V3(-0.02, 0, 0.45)) }, { 0.36, v(G:Lerp(on, 0.4) + V3(-0.4, 1.2, 0.9)) }, { 0.54, v(V3(-1.9 * g, top - 0.9, seat.Z + 1.3)) }, { 0.7, v(V3(-0.1, top + 0.6, seat.Z + 1.9)) }, { 0.86, v(V3(1.9, top + 0.3, seat.Z + 0.8)) }, { SAT, ride.rf } },
		lt = { { 0, V3(yaw + 0.1, 0, 0) }, { STEP, V3(yaw + 0.2, 0.1, 0) }, { 0.8, V3(0.2, 0.1, 0) }, { SAT, ride.lt } },
		rt = { { 0, V3(0.1 - yaw, 0, 0) }, { STEP, V3(0.1 - yaw, 0.4, 0) }, { 0.7, V3(0.6, 0.5, 0) }, { SAT, ride.rt } },
		lh = { { 0, V3(0.3, -1.6, 0) }, { 0.12, V3(0.4, -0.6, -0.8) }, { 0.3, V3(0.5, 0.4, -1.2) }, { SAT, ride.lh } },
		rh = { { 0, V3(0.3, -1.6, 0) }, { 0.12, V3(0.4, -0.6, -0.8) }, { 0.3, V3(0.5, 0.4, -1.2) }, { 0.78, V3(0.9, 0.4, -0.7) }, { SAT, ride.rh } },
	}
	local s = if t < SAT then Stance.play(S, t, ride) else ride
	-- Шляпка подкинула: сел, привстал на ладонь и сел совсем.
	local boing = hill(t, SAT + 0.12, SAT + 0.24, SAT + 0.25, SAT + 0.4)
	s.hip += V3(0, 0.32 * boing, 0) / k
	if t >= SAT - 0.02 and not stiff then
		local sag = hill(t, SAT - 0.02, SAT + 0.07, SAT + 0.09, SAT + 0.2) + 0.6 * hill(t, SAT + 0.38, SAT + 0.45, SAT + 0.47, SAT + 0.62)
		s.back += V3(0.25 * sag, 0, 0)
		s.look += V3(0, -0.12 * sag + 0.1 * boing, 0)
	end
	for n, at in { STEP, SAT } do
		if t > at and not one.hits["s" .. n] then
			one.hits["s" .. n] = true
			Kit.hit(b, 1.1 * b.s)
			tools.hear(one.goal.Position, if n == 2 then "land" else "step", 1.35, 0.45)
			if n == 2 then
				for m = 0, 4 do
					Fx.burst(one.goal * Kit.seat(b) * A(0, m * TAU / 5, 0) * CF(0, -0.3, -0.9) * A(-1.1, 0, 0), 2, SPORE)
				end
			end
		end
	end
	local near, far = holds(one)
	local rim = spot(one, "Body", V3(-0.42, 5.62, 1.35))
	local to = ease((t - 0.72) / 0.2)
	return s, {
		step = true,
		lh = { at = near, n = V3(-0.3, 0.7, -0.4), w = ease((t - 0.22) / 0.14) },
		rh = { at = rim:Lerp(far, to) + V3(0, 0.7 * sin(pi * to), 0), n = V3(0, 0.9, -0.2), w = ease((t - 0.26) / 0.14) },
	}
end

---------------------------------------------------------------------------
-- Сход: развернулся на шляпке, ноги наружу, съехал по панцирю, как с горки
---------------------------------------------------------------------------
local QUICK = 1.28 / 1.13 -- запись на 1,28 с, управление отдаётся раньше 1,2
function P.ramp(o: Kit.Pose, _: number, i: Kit.Info)
	local t, side = (i.own.ramp or 0) * QUICK, i.own.side or -1
	breathe(o, i.t)
	local down = hill(t, 0, 0.24, 0.55, 0.9)
	flat(o, 0.85 * down)
	o.roll = -side * 0.12 * hill(t, 0.05, 0.28, 0.42, 0.62) -- наклонил горку к снегу
	o.look = side * keys({ { 0, 0 }, { 0.35, -0.2 }, { 0.8, -0.7 }, { 1.28, -0.7 } }, t)
	o.tilt = -side * 0.12 * down
	tail(o, 0.05, -0.2 * side * down, 0.2, i.t * 5)
	ears(o, 0.1, side * 0.15 * down)
end
Beast.leave = { long = 1.13, off = 0.4, feet = 0.74, pose = function(one: any, t: number): (string?, number)
	one.body.own.ramp, one.body.own.side = t, one.side
	return "ramp", 0.2
end }
local AWAY, ASIDE = 4.9, 0.95
function Beast.spot(one: any): CFrame
	return CF(one.side * min(AWAY * max(0.85, grow(one)), (one.free or 99) - 1), 0, ASIDE * grow(one)) * A(0, -one.side * 1.5, 0)
end
function Beast.slide(one: any, t: number): (Stance.Spec, any)
	t *= QUICK
	local b, k, g = one.body, one.doll.k, grow(one)
	local ride = Saddle.sit(one)
	if one.side > 0 then
		ride = Stance.flip(ride)
	end
	local function v(p: Vector3): Vector3
		return p / k
	end
	local function l(p: Vector3): Vector3
		return V3(-p.X, p.Y, p.Z) / k
	end
	local yaw = 1.5 -- спиной к зверю
	local X, Z = -min(AWAY * max(0.85, g), (one.free or 99) - 1), ASIDE * g
	local f = A(0, yaw, 0)
	local r0, l0 = V3(X, 0, Z) + f * V3(0.45, 0, 0), V3(X, 0, Z) + f * V3(-0.45, 0, 0)
	local seat = ride.hip * k
	local sz, T = seat.Z, Kit.seat(b).Y -- T: верх шляпки
	local S: any = {
		hip = { { 0, ride.hip }, { 0.14, v(seat + V3(-0.1, 0.15, 0)) }, { 0.28, v(seat + V3(-0.95, 0, 0)) }, { 0.42, v(V3(-2.1 * g - 0.1, seat.Y - 1.15 * g, Z)) }, { 0.54, v(V3(-3.1 * g, max(0.7, seat.Y - 2.1 * g), Z)) }, { 0.74, v(V3(X + 0.2, 0.1, Z)) }, { 0.88, v(V3(X, -0.55, Z)) }, { 0.98, v(V3(X, -0.53, Z)) }, { 1.28, v(V3(X, 0, Z)) } },
		lean = { { 0, ride.lean }, { 0.14, V3(0, 0.5, 0) }, { 0.28, V3(-0.15, 1.3, 0) }, { 0.42, V3(-0.4, 1.6, 0) }, { 0.58, V3(-0.15, yaw, 0) }, { 0.76, V3(0.05, yaw, 0) }, { 0.9, V3(0.25, yaw, 0) }, { 1.28, V3(0, yaw, 0) } },
		back = { { 0, ride.back }, { 0.28, V3(0.15, 0, 0) }, { 0.54, V3(0, 0, 0) }, { 0.94, V3(0.35, 0, 0) }, { 1.28, Vector3.zero } },
		look = { { 0, ride.look }, { 0.2, V3(0.9, -0.2, 0) }, { 0.45, V3(yaw, -0.25, 0) }, { 0.8, V3(yaw, -0.25, 0) }, { 1.28, V3(yaw, 0.1, 0) } },
		lf = { { 0, ride.lf }, { 0.15, l(V3(-1.8 * g, T - 1.3, sz - 1)) }, { 0.28, l(V3(-2.5 * g - 0.3, T - 0.9, sz)) }, { 0.42, l(V3(-3.4 * g - 0.4, max(1.2, T - 2.5 * g), Z + 0.35)) }, { 0.56, l(V3(-4.1 * g - 0.2, 1, Z + 0.4)) }, { 0.69, l(l0 + V3(0.1, 0.5, 0)) }, { 0.77, l(l0), hold = true }, { 1.28, l(l0) } },
		rf = { { 0, ride.rf }, { 0.1, v(V3(1, T - 0.25, sz - 1.5)) }, { 0.19, v(V3(-0.3, T + 0.05, sz - 1.9)) }, { 0.3, v(V3(-2.3 * g, T - 0.5, sz - 1)) }, { 0.43, v(V3(-3.4 * g - 0.4, max(1.3, T - 2.3 * g), Z - 0.4)) }, { 0.57, v(V3(-4.1 * g - 0.2, 1.1, Z - 0.45)) }, { 0.7, v(r0 + V3(0.1, 0.5, 0)) }, { 0.79, v(r0), hold = true }, { 1.28, v(r0) } },
		lt = { { 0, ride.lt }, { 0.28, V3(1.3, 0.4, 0) }, { 0.45, V3(1.57, 0.5, 0) }, { 0.8, V3(1.5, 0, 0) }, { 1.28, V3(1.5, 0, 0) } },
		rt = { { 0, ride.rt }, { 0.19, V3(-0.5, 0.6, 0) }, { 0.3, V3(-1.3, 0.5, 0) }, { 0.45, V3(-1.57, 0.5, 0) }, { 0.8, V3(-1.5, 0, 0) }, { 1.28, V3(-1.5, 0, 0) } },
		lh = { { 0, ride.lh }, { 0.28, V3(0.9, 0.2, -0.3) }, { 0.45, V3(0.9, 1.1, -0.1) }, { 0.74, V3(1.05, 0.6, -0.3) }, { 0.95, V3(0.65, -0.8, -0.6) }, { 1.28, V3(0.3, -1.65, 0) } },
		rh = { { 0, ride.rh }, { 0.28, V3(0.9, 0.2, -0.3) }, { 0.45, V3(0.9, 1.1, -0.1) }, { 0.74, V3(1.05, 0.6, -0.3) }, { 0.95, V3(0.65, -0.8, -0.6) }, { 1.28, V3(0.3, -1.65, 0) } },
	}
	local s = Stance.play(S, t, ride)
	local near, far = holds(one)
	return s, {
		step = true,
		lh = { at = near, n = V3(-0.3, 0.7, -0.4), w = 1 - ease((t - 0.04) / 0.12) },
		rh = { at = far, n = V3(0.3, 0.7, -0.4), w = 1 - ease((t - 0.1) / 0.14) },
	}
end

---------------------------------------------------------------------------
-- Прощание: обнюхал игрока, чихнул в сторону и поскакал; нырнул в снег, загребая передними
---------------------------------------------------------------------------
function P.bye(o: Kit.Pose, _: number, i: Kit.Info)
	local t, side = i.own.bid or 0, i.own.side or -1
	breathe(o, i.t)
	local sniff, draw = hill(t, -0.2, 0.1, 0.45, 0.6), hill(t, 0.5, 0.68, 0.72, 0.78)
	local burst = hill(t, 0.72, 0.84, 0.86, 1.1)
	o.look = side * (-0.75 * sniff + 0.1 * draw)
	o.nose += 0.06 * sniff * sin(t * 30) + 0.34 * draw - 0.42 * burst
	o.y += 0.08 * draw - 0.2 * burst
	o.z = 0.25 * burst
	o.jaw += 0.4 * draw + 0.6 * burst
	tail(o, 0.05 - 0.2 * draw + 0.3 * burst, 0, 0.3, i.t * 6)
	ears(o, 0.5 * draw - 0.6 * burst, 0.2 * sniff * sin(t * 20))
end
function Beast.depart(s: any, dt: number, tools: any): (CFrame, string?, number, boolean)
	local b = s.body
	local look, own, t = b.look, b.own, s.t
	own.bid = t
	local go = t - 1.15
	if t > 0.78 and not s.threw0 then
		s.threw0 = true
		Fx.burst(s.at * Kit.bone(b, "Head") * CF(0, 0, -2.6 * b.s) * A(-1.4, 0, 0), 8, SPORE)
		tools.hear(s.at.Position, "whoosh", 1.7, 0.5)
	end
	if go <= 0 then
		return s.at, "bye", 0.16, false
	end
	s.v = min(look.run * (if abs(s.turn) > 0.8 then 0.25 else 0.8), s.v + 30 * dt)
	local curve = clamp(s.turn * 6, -3.8, 3.8) * ease((go - 0.15) / 0.3) * dt
	s.turn -= curve
	local dive = clamp((go - 1.1) / 0.7, 0, 1)
	s.at = s.at * A(0, curve, 0) * CF(0, 0, -s.v * (1 - 0.6 * ease(dive / 0.6)) * dt)
	if dive <= 0 then
		return s.at, nil, 0.22, false
	end
	-- Роет на ходу: передние мелькают, снег летит назад, последним уходит хвост.
	own.dive = dive
	local n = math.floor(dive * 7)
	if n ~= (own.threw or 0) then
		own.threw = n
		for _, q in { -1, 1 } do
			Fx.burst(s.at * CF(q * 1.4 * b.s, 0.3, -1.5 * b.s) * A(0.9, 0, -q * 0.3), 5, SPRAY)
		end
	end
	if not s.threw and dive > 0.25 then
		s.threw = true
		tools.blast(s.at * V3(0, 0, -4 * b.s))
		tools.hear(s.at.Position, "snow_shake", 0.9, 0.9)
	end
	return s.at * CF(0, -8 * grow(b) * ease(dive) ^ 1.3, 0) * A(-0.55 * ease(dive / 0.55), 0, 0), "dive", 0.1, dive >= 1
end
function P.dive(o: Kit.Pose, _: number, i: Kit.Info)
	breathe(o, i.t)
	local q = (i.own.dive or 0) * 26
	o.dug = 1
	legs(o, V3(0.1, 0.8, -0.6), V3(0.1, 0.5, 0.6), 0.5, 0.5)
	o.FL, o.FR = V3(0.15, 0.8 + 0.5 * sin(q), -0.5 + 0.7 * sin(q + 1.5)), V3(0.15, 0.8 - 0.5 * sin(q), -0.5 - 0.7 * sin(q + 1.5))
	o.bend = 0.1 * sin(q)
	tail(o, -0.5, 0, 0.5, q)
	ears(o, 0.7, 0)
end
function Beast.thud(one: any, power: number, tools: any)
	local base: CFrame = one.at
	for n = 0, 5 do
		Fx.burst(base * A(0, n * pi / 3, 0) * CF(0, 0.3, -2) * A(-0.8, 0, 0), 2 + math.floor(3 * power), KICK)
	end
	tools.puff(base.Position + V3(0, 0.2, 0), 0.8 + 0.5 * power)
end
function Beast.footfall(b: Kit.Body, _: string, at: Vector3, _: number, _: any)
	if b.info.speed > 0.5 * b.look.run then
		Fx.burst(CF(at + V3(0, 0.2, 0)) * (b.base :: CFrame).Rotation * A(0.7, 0, 0), 2, KICK)
	end
end

return Beast :: Kit.Look
