--!strict
-- Короткие встречи со сладким слизнем: каток из сиропа и рожки, которые прячутся.
local Cuddle = require(script.Parent.Parent.Cuddle)
local Kit = require(script.Parent.Kit)
local Fx = require(script.Parent.Parent.Fx)
local Sound = require(script.Parent.Parent.Sound)
local FULL: any = require(script.Parent.Glaucus)
local kit = FULL.kit

local V3, CF, A = Vector3.new, CFrame.new, CFrame.Angles
local sin, cos, pi, abs = math.sin, math.cos, math.pi, math.abs
local hill, ease = Cuddle.hill, Cuddle.ease
local OF: Cuddle.Species = FULL.of
local tail, fins, feel, piece, splat = kit.tail, kit.fins, kit.feel, kit.piece, kit.splat
local HUGR, HUGL, hug = kit.HUGR, kit.HUGL, kit.hug

-- Каток. Слизень обежал гостя кругом, за ним блестит сироп. Гость шагнул, поехал по кольцу, размахивая руками, и влетел слизню в щёки.
local RUN, DONE, SLIP, BUMP = 0.9, 2.3, 2.65, 4.1
local MID = V3(0, 0, -11)
local RING = 3.3
local N = 24
local function lap(t: number): number -- сколько кольца пройдено слизнем
	return ease((t - RUN) / (DONE - RUN))
end
local function slide(t: number): number -- и гостем
	local u = math.clamp((t - SLIP) / (BUMP - SLIP), 0, 1)
	return u * u * (1.6 - 0.6 * u)
end
local SYRUP: Cuddle.Way = {
	id = "candy_glaucus", long = 5.7, come = 0.7, of = OF, spot = V3(-0.5, -18, 0), quick = { { SLIP, SLIP + 0.3 }, { BUMP - 0.05, BUMP + 0.3 } }, leave = { { 0.7, 5.7, nil :: any, 5.7 } }, show = { 4.6, 7 },
	body = { { 0, 0, 0.35, 0 }, { RUN, 0, 0.3, 0 }, { DONE, 0, 0.35, 0 }, { SLIP, 0, 0.35, 0.3 }, { 3.7, 0, 0.4, 0.2 }, { BUMP, 0, 0.3, -1.0 }, { BUMP + 0.12, 0, 0.3, 0.1 }, { BUMP + 0.5, 0, 0.95, -0.3 }, { 7, 0, 0.95, -0.3 } },
	turn = { { 0, 0 }, { DONE, 0 }, { SLIP, 0.1 }, { 3.7, 0.05 }, { BUMP, -0.2 }, { BUMP + 0.12, -0.05 }, { BUMP + 0.5, -0.18 }, { 7, -0.18 } },
	bones = {
		Head = { { 0, 0 }, { RUN, -0.1 }, { DONE, -0.05 }, { SLIP - 0.1, 0.1, 0, 0.25 }, { 2.95, 0.15, 0.6 }, { 3.2, 0.1, -0.6 }, { 3.65, 0.1, 0.4 }, { BUMP - 0.05, 0.12, 0 }, { BUMP + 0.12, -0.15 }, { BUMP + 0.5, 0.1, -0.1, 0.12 }, { 5.0, 0.1, -0.1, -0.15 }, { 5.5, 0.1, -0.1, 0.12 }, { 7, 0.1 } },
		Jaw = { { 0, 0 }, { SLIP, 0 }, { SLIP + 0.2, -0.25 }, { BUMP - 0.1, -0.25 }, { BUMP + 0.1, 0 }, { BUMP + 0.6, -0.15 }, { 7, -0.15 } },
	}, feet = {},
	man = {
		at = { { 0, -0.5, -0.03, -18 }, { 0.85, 0, -0.06, MID.Z }, { DONE, 0, -0.06, MID.Z }, { SLIP - 0.12, 0, -0.1, MID.Z + 1.6 }, { SLIP, 0, -0.1, MID.Z + RING }, { BUMP, 0, -0.1, MID.Z + RING }, { BUMP + 0.14, 0, 0.1, MID.Z + RING - 0.5 }, { BUMP + 0.35, 0, -0.3, MID.Z + RING - 0.4 }, { BUMP + 0.6, 0, -0.06, MID.Z + RING - 1.0 }, { 7, 0, -0.06, MID.Z + RING - 1.0 } },
		turn = { { 0, -0.13, pi, 0 }, { 0.85, 0, pi, 0 }, { 1.2, 0, pi - 0.8, 0 }, { 1.6, 0, pi - 2.6, 0 }, { 2.0, 0, pi - 4.6, 0 }, { DONE, 0, -pi - 0.3, 0 }, { SLIP - 0.1, -0.1, -pi, 0 }, { SLIP + 0.12, 0.35, -pi, 0 }, { 3.05, -0.3, -pi, 0.2 }, { 3.4, 0.35, -pi, -0.25 }, { 3.75, -0.25, -pi, 0.25 }, { BUMP - 0.03, 0.15, -pi, 0 }, { BUMP + 0.12, -0.15, -pi - 0.2, 0 }, { BUMP + 0.6, 0, -pi - 0.1, 0 }, { 7, 0, -pi - 0.1, 0 } },
		chest = { { 0, -0.05 }, { DONE, 0 }, { SLIP, -0.1 }, { SLIP + 0.15, 0.25 }, { 3.05, -0.35 }, { 3.4, 0.3, 0.3 }, { 3.75, -0.3, -0.3 }, { BUMP, 0.15 }, { BUMP + 0.15, -0.15 }, { BUMP + 0.6, 0 }, { 7, 0 } },
		nod = { { 0, 0.05 }, { RUN, -0.1 }, { DONE, 0 }, { SLIP - 0.2, -0.35 }, { SLIP + 0.12, 0.4 }, { 3.2, 0 }, { 3.7, 0.2 }, { BUMP + 0.12, 0.2 }, { 4.9, 0.12, 0, 0.18 }, { 5.4, 0.12, 0, -0.1 }, { 7, 0.12, 0, 0.1 } },
		gaze = { { 0, "Head", 0, 2.2, -2.8, hold = 1.9 }, { BUMP - 0.1, "Head", 0, 2.6, -2, hold = 0.35 }, { 4.8, "w", -9, 4.4, -13, hold = 3 } },
		R = {
			{ 0, "r", 0.22, -1.95, -0.15, hold = 0.45 }, { 1.0, "r", 0.6, -0.9, -0.5 }, { DONE, "r", 0.7, -0.6, -0.5 }, { SLIP - 0.05, "r", 0.7, -0.6, -0.5 }, { SLIP + 0.12, "r", 1.5, 0.7, 0.1, hold = 0.75 }, { BUMP - 0.12, "r", 0.7, 0.2, -1.3 }, { BUMP + 0.12, "r", 1.1, 0.6, -0.6 }, hug(BUMP + 0.55, HUGR, 0.2), hug(5.1, HUGR, 0.1, 0.22), hug(5.4, HUGR, 0.1), hug(7, HUGR, 1, 0.2),
		},
		L = {
			{ 0, "l", 0.22, -1.95, -0.1, hold = 0.45 }, { 1.0, "l", 0.6, -0.9, -0.5 }, { DONE, "l", 0.7, -0.6, -0.5 }, { SLIP - 0.05, "l", 0.7, -0.6, -0.5 }, { SLIP + 0.14, "l", 1.5, 0.7, 0.1, hold = 0.75 }, { BUMP - 0.1, "l", 0.7, 0.2, -1.3 }, { BUMP + 0.12, "l", 1.1, 0.7, -0.6 }, hug(BUMP + 0.6, HUGL, 3),
		},
		air = { { SLIP - 0.05, BUMP + 0.3, 0 } },
	},
	cam = {
		{ 0, -14.68, 7.42, -11.67, 0.5, 2.8, -7.29, 55.65 }, { 1.25, -12, 16, -8, 0.4, 4.2, -10.8, 55 }, { 2, -13, 16.2, -6, -0.6, 4.4, -9.2, 55 }, { 3.4, -13.01, 6.89, -11.71, 0.01, 2.69, -8.41, 60.73 }, { BUMP + 0.4, -10.44, 5.38, -8.99, 0, 3.97, -6.73, 54 }, { 5.7, -9, 5, -12.6, 0, 4.1, -7, 51 },
	},
	live = function(c: Cuddle.Scene, v: any, t: number)
		-- Слизень: змейкой вокруг гостя, лицом по ходу.
		local a = 2 * pi * lap(t)
		local on = hill(t, RUN, RUN + 0.35, DONE - 0.35, DONE)
		local r = 6.8
		local ring = MID + V3(r * sin(a), 0, r * cos(a))
		local home = V3(0, 0, MID.Z + r) * hill(t, RUN - 0.4, RUN, DONE, DONE + 0.3)
		v.body += (if t > RUN and t < DONE then V3(ring.X, 0, ring.Z) else home)
		v.turn += V3(0, a - pi / 2 * on, 0.3 * on)
		-- Гость едет, ноги разъезжаются.
		local skate = hill(t, SLIP - 0.05, SLIP + 0.1, BUMP - 0.1, BUMP)
		if t > SLIP and t < BUMP then
			local b = 2 * pi * slide(t)
			v.man.at += V3(-RING * sin(b), 0, RING * cos(b) - RING)
			v.man.turn += V3(0, -b - 0.9 * skate, 0)
		elseif t >= BUMP then
			v.man.turn += V3(0, -2 * pi, 0)
		end
		local w = t * 17
		v.hands.R, v.hands.L = V3(0, 0.7 * sin(w), 0.7 * cos(w)) * skate, V3(0, -0.7 * sin(w), -0.7 * cos(w)) * skate
		local joy = hill(t, BUMP + 0.3, BUMP + 0.6, 6, 7)
		v.body += V3(0, 0.1 * sin(t * 2.6), 0)
		tail(v, t, 0.14 + 0.16 * joy + 0.14 * on, 5 + 7 * joy + 6 * on, 0.35 * joy)
		fins(v, t, joy, 0.18 + 0.15 * on, 6 + 7 * on)
		feel(v, 0.5 * on - 0.2 * joy, 0.12 * sin(t * 4.3), 0.12 * sin(t * 4.3 + 1.4))
	end,
	after = function(c: Cuddle.Scene, v: any, t: number)
		local skate = hill(t, SLIP - 0.05, SLIP + 0.1, BUMP, BUMP + 0.3)
		if skate > 0 then
			local w = t * 8.5
			v.hang = { k = skate, L = V3(-0.5, -2.0 + 0.55 * math.max(0, sin(w)), -0.55 * sin(w) - 0.1), R = V3(0.5, -2.0 + 0.55 * math.max(0, -sin(w)), 0.55 * sin(w) - 0.1) }
		end
		-- Сироп остаётся там, где прошёл слизень.
		local pads = c.mark.pads
		if not pads then
			pads = {}
			for i = 1, N do
				pads[i] = piece(c, V3(0.08, 0.1, 0.1), if i % 2 == 0 then kit.GUM else Color3.fromHex("FF8FD2"), Enum.PartType.Cylinder, 7)
				pads[i].Reflectance = 0.12
			end
			c.mark.pads = pads
		end
		local u, gone = lap(t) * N, ease((t - 5.0) / 0.6)
		for i, p in pads do
			local k = ease((u - i + 1.4) / 1.4) * (1 - gone)
			p.Transparency = if k < 0.02 then 1 else 0.12
			if k >= 0.02 then
				local b = 2 * pi * i / N
				local size = (1.75 + 0.35 * sin(i * 2.4)) * k
				p.Size = V3(0.08, size, size)
				p.CFrame = c.base * CF(MID + V3((RING + 0.12 * sin(i * 5)) * sin(b), 0.05 + 0.008 * (i % 3), (RING + 0.12 * sin(i * 5)) * cos(b))) * A(0, 0, pi / 2)
			end
		end
	end,
	cues = {
		{ RUN, function() Sound.play("bo_fly", 1.6, 0.3) end }, { 1.5, function() Sound.play("splat", 1.5, 0.25) end }, { 2.0, function() Sound.play("splat", 1.7, 0.25) end },
		{ SLIP, function(c: Cuddle.Scene) splat((c.base * CF(0, 0.4, MID.Z + RING)).Position, 6, 7) Sound.play("oops", 1.3, 0.4) end }, { SLIP + 0.1, function() Sound.play("bo_fly", 1.2, 0.35) end }, { 3.4, function() Sound.play("bo_fly", 1.5, 0.35) end },
		{ BUMP, function(c: Cuddle.Scene) Fx.shake(0.25) splat((c.base * CF(0, 3.4, -6.8)).Position, 14, 13) Sound.play("splat", 0.8, 0.55) Sound.play("boing", 1.1, 0.35) end }, { 4.8, function() Sound.voice("candy_glaucus", "soft", nil, 0.35) end },
	},
}

-- Рожки. Ткнёшь один, он прячется, зато второй торчком. Спрятались оба, гость наклонился посмотреть, и оба разом стукнули его в лоб.
local Z = -7.0
local POKES = { { 1.25, "L" }, { 1.75, "R" }, { 2.15, "L" }, { 2.45, "R" } }
local BOTH, PEER, BONK = 2.8, 3.2, 3.95
local TIP = { L = V3(-0.78, 3.28, -2.7), R = V3(0.78, 3.28, -2.7) }
local right: { Cuddle.Key } = { { 0, "r", 0.22, -1.95, -0.15, hold = 0.45 }, { 1.0, "r", 0.3, 0.9, -1.1 } }
local left: { Cuddle.Key } = { { 0, "l", 0.22, -1.95, -0.1, hold = 0.45 }, { 1.2, "l", 0.5, -0.6, -0.7 } }
for i, k in POKES do
	local keys, s = if k[2] == "L" then right else left, if k[2] == "L" then -1 else 1
	local side = if k[2] == "L" then "r" else "l"
	if i > 1 then
		table.insert(keys, { (k[1] :: number) - 0.22, side, 0.35, 0.9, -1.0 } :: any)
	end
	table.insert(keys, { k[1], "w", 1.45 * s, 5.75, -5.7 } :: any)
	table.insert(keys, { (k[1] :: number) + 0.14, side, 0.4, 0.7, -1.0 } :: any)
end
for i, keys in { right, left } do
	local side, s = if i == 1 then "r" else "l", if i == 1 then -1 else 1
	for _, k in {
		{ BOTH, "w", 1.45 * s, 5.75, -5.7 }, { BOTH + 0.16, side, 0.7, 0.5, -1.0 }, { PEER + 0.1, if i == 1 then "h" else side, if i == 1 then 0.35 else 0.5, if i == 1 then 0.35 else -0.9, if i == 1 then -0.72 else -0.7 }, { BONK - 0.02, if i == 1 then "h" else side, if i == 1 then 0.35 else 0.5, if i == 1 then 0.35 else -0.9, if i == 1 then -0.72 else -0.7 },
		{ BONK + 0.14, side, 1.35, 0.6, -0.2 }, { 4.5, side, 0.7, -0.5, -0.9 }, hug(4.8, if i == 1 then HUGR else HUGL, 0.2), hug(5.15, if i == 1 then HUGR else HUGL, 0.1, 0.22), hug(5.45, if i == 1 then HUGR else HUGL, 0.1), hug(7, if i == 1 then HUGR else HUGL, 1, 0.2),
	} do
		table.insert(keys, k :: any)
	end
end
-- Насколько рожок спрятан.
local function hide(t: number, side: string): number
	local k = hill(t, BOTH, BOTH + 0.07, BONK - 0.06, BONK)
	for i, p in POKES do
		if p[2] == side then
			local at = p[1] :: number
			k = math.max(k, hill(t, at, at + 0.07, at + 0.36, at + 0.46))
		end
	end
	return k
end
local HORNS: Cuddle.Way = {
	id = "candy_glaucus", long = 5.6, come = 0.7, of = OF, spot = V3(-0.5, -16.5, 0), quick = { { BONK - 0.03, BONK + 0.3 } }, leave = { { 0.7, 5.6, nil :: any, 5.6 } }, show = { 4.7, 7 },
	body = { { 0, 0, 0.35, 0 }, { 0.9, 0, 0.3, -0.2 }, { BOTH, 0, 0.3, -0.2 }, { BOTH + 0.15, 0, 0.05, 0.3 }, { BONK - 0.1, 0, 0.05, 0.4 }, { BONK, 0, 0.5, -0.5 }, { 4.4, 0, 0.3, 0 }, { 4.8, 0, 0.95, 0.1 }, { 7, 0, 0.95, 0.1 } },
	turn = { { 0, 0 }, { 0.9, -0.1 }, { BOTH, -0.1 }, { BOTH + 0.15, -0.22 }, { BONK - 0.1, -0.25 }, { BONK, 0.02 }, { 4.4, 0 }, { 4.8, -0.18 }, { 7, -0.18 } },
	bones = {
		Head = { { 0, 0 }, { 1.0, 0.05 }, { BOTH, 0 }, { BOTH + 0.15, -0.15 }, { PEER + 0.2, -0.15, 0.12 }, { BONK - 0.15, -0.2, -0.1 }, { BONK, -0.1, 0 }, { BONK + 0.2, 0.15 }, { 4.8, 0.1, -0.1, 0.12 }, { 5.2, 0.1, -0.1, -0.14 }, { 5.6, 0.1, -0.1, 0.1 }, { 7, 0.1 } },
		Jaw = { { 0, 0 }, { BONK - 0.05, 0 }, { BONK + 0.12, -0.3 }, { 4.6, -0.12 }, { 7, -0.15 } },
	}, feet = {},
	man = {
		at = { { 0, -0.5, -0.03, -16.5 }, { 0.85, 0, -0.06, Z }, { BOTH, 0, -0.03, Z }, { PEER, 0, -0.12, Z + 0.1 }, { BONK - 0.03, 0, -0.18, Z + 0.15 }, { BONK + 0.14, 0, -0.15, Z - 0.7 }, { 4.5, 0, -0.06, Z - 0.5 }, { 4.8, 0, -0.06, Z - 0.5 }, { 7, 0, -0.06, Z - 0.5 } },
		turn = { { 0, -0.13, pi, 0 }, { 0.85, 0, pi - 0.25, 0 }, { BOTH + 0.2, 0, pi - 0.3, 0 }, { PEER + 0.1, -0.22, pi - 0.45, 0.08 }, { BONK - 0.03, -0.26, pi - 0.45, -0.05 }, { BONK + 0.14, 0.3, pi - 0.4, 0 }, { 4.5, 0.05, pi - 0.3, 0 }, { 4.8, 0, pi - 0.1, 0 }, { 7, 0, pi - 0.1, 0 } },
		chest = { { 0, -0.05 }, { 1.2, 0, -0.15 }, { 1.75, 0, 0.15 }, { 2.15, 0, -0.15 }, { 2.45, 0, 0.15 }, { BOTH, 0.05 }, { PEER + 0.1, -0.25 }, { BONK - 0.03, -0.3 }, { BONK + 0.14, 0.25 }, { 4.5, 0 }, { 7, 0 } },
		nod = { { 0, 0.05 }, { 1.0, 0.2 }, { 1.5, 0.2, 0, 0.15 }, { 2.0, 0.2, 0, -0.15 }, { BOTH, 0.25 }, { PEER + 0.1, -0.05, 0, 0.2 }, { 3.7, -0.05, 0, -0.2 }, { BONK - 0.02, 0 }, { BONK + 0.12, 0.6 }, { 4.5, 0.1, 0, 0.12 }, { 5.1, 0.1, 0, 0.2 }, { 7, 0.1, 0, 0 } },
		gaze = { { 0, "Head", 0, 2.9, -2.4, hold = 1.7 }, { 2.95, "w", -7, 4.4, -11.5, hold = 0.2 }, { PEER + 0.15, "Head", 0, 2.6, -2.4, hold = 0.6 }, { 4.35, "w", -8, 4.6, -12, hold = 3 } },
		R = right, L = left,
	},
	cam = {
		{ 0, -13.65, 5.66, -11.23, 0.67, 3.45, -6.06, 62 }, { 1.0, -9.92, 9.52, -7.07, 0.08, 5.43, -5.59, 56.27 }, { 1.9, -9.75, 8.62, -7.15, 0.07, 4.5, -6.15, 56.22 }, { BOTH, -9.56, 5.8, -9.2, 0, 4.6, -5.8, 59 }, { BONK, -9.16, 4.62, -9.9, 0.04, 4.02, -5.9, 58.74 }, { 4.8, -9.28, 5.2, -11.6, -0.28, 4.6, -6.2, 55.89 }, { 5.6, -8.99, 5.06, -11.84, 0.23, 5.07, -6.38, 62 },
	},
	live = function(c: Cuddle.Scene, v: any, t: number)
		local l, r = hide(t, "L"), hide(t, "R")
		-- Спрятан один: второй вытянулся вверх и дрожит от любопытства.
		local solo = hill(t, 1.2, 1.3, BOTH - 0.05, BOTH)
		local bonk = hill(t, BONK - 0.05, BONK + 0.02, BONK + 0.08, BONK + 0.3)
		local pat = hill(t, 4.5, 4.8, 6, 7)
		v.add("AntL", 1.25 * l - 0.25 * r * (1 - l) * solo - 1.5 * bonk - 0.35 * pat + 0.14 * pat * sin(t * 7), 0, 0.05 * (1 - l) * r * sin(t * 30))
		v.add("AntR", 1.25 * r - 0.25 * l * (1 - r) * solo - 1.5 * bonk - 0.35 * pat + 0.14 * pat * sin(t * 7 + 2), 0, 0.05 * (1 - r) * l * sin(t * 30))
		v.add("Head", 0, 0, 0.1 * (l - r) * solo)
		v.body += V3(0.12 * (l - r) * solo, 0.1 * sin(t * 2.6), 0)
		-- Спрятался и хихикает.
		local giggle = hill(t, PEER, PEER + 0.2, BONK - 0.2, BONK - 0.1)
		v.body += V3(0, 0.04 * giggle * abs(sin(t * 17)), 0)
		tail(v, t, 0.14 + 0.18 * (pat + giggle), 4 + 8 * (pat + giggle), 0.35 * pat)
		fins(v, t, pat + 0.35 * giggle, 0.16, 5)
	end,
	cues = {
		{ BOTH, function(c: Cuddle.Scene) splat(Cuddle.on(c, "Head", V3(0, 3, -2.4)), 5, 6) Sound.play("boing", 1.9, 0.4) end }, { PEER + 0.25, function() Sound.voice("candy_glaucus", "soft", nil, 0.25) end },
		{ BONK, function(c: Cuddle.Scene) Fx.shake(0.2) Fx.burst(CF(Cuddle.on(c, "Head", V3(0, 2.8, -3.4))), 14, { color = kit.SHINE, color2 = kit.GUM, size = 0.8, life = 0.5, speed = 12, spread = 180, glow = 1 }) Sound.play("boing", 1.2, 0.5) Sound.play("near", 2, 0.35) end },
		{ 4.9, function() Sound.voice("candy_glaucus", "soft", nil, 0.35) end },
	},
}
for i, k in POKES do
	table.insert(HORNS.cues, i, { k[1], function(c: Cuddle.Scene) Fx.burst(CF(Cuddle.on(c, "Head", (TIP :: any)[k[2]])), 4, { color = kit.SHINE, color2 = kit.GUM, size = 0.5, life = 0.4, speed = 7, spread = 180, glow = 1 }) Sound.play("boing", 1.5 + 0.12 * i, 0.35) end })
end
return { SYRUP, HORNS }
