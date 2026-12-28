--!strict
-- Сладкий слизень. Весь из жвачки: коснулся носа, и ладонь прилипла. Гость тянет, слизень тянет, нити тонкие как волос.
-- Главный миг: нити сжались, слизень влетел гостю в грудь и обнял всеми плавниками. Потом надул пузырь на двоих, и пузырь лопнул.
local Debris = game:GetService("Debris")
local Cuddle = require(script.Parent.Parent.Cuddle)
local Kit = require(script.Parent.Kit)
local Fx = require(script.Parent.Parent.Fx)
local Make = require(script.Parent.Parent.Make)
local Rig = require(script.Parent.Parent.Rig)
local Sound = require(script.Parent.Parent.Sound)

local V3, CF = Vector3.new, CFrame.new
local sin, pi, abs, max = math.sin, math.pi, math.abs, math.max
local hill, ease = Cuddle.hill, Cuddle.ease

local OF: Cuddle.Species = {
	soft = { AntL = { V3(-0.8, 3.3, -2.6), 3, 0.35, 10, 0.5 }, AntR = { V3(0.8, 3.3, -2.6), 3, 0.35, 10, 0.5 } },
	legs = {}, toe = 0, paw = 0, hull = {}, poles = {}, spine = { "Chest", "Head" },
}
local GUM, SHINE, WHITE = Color3.fromHex("FF7AC8"), Color3.fromHex("FFD1EF"), Color3.new(1, 1, 1)
local WHITE_ONE = V3(1, 1, 1)
local NAMES = { "Tail", "Tail2", "Tail3", "Tail4" }
-- Хвост: w куда загнут, up кверху; волна бежит к кончику.
local function tail(v: any, t: number, wag: number, beat: number, up: number)
	for i, name in NAMES do
		v.add(name, up * 0.3, wag * (0.5 + 0.25 * i) * sin(t * beat - 0.6 * i), 0)
	end
end
-- Плавники: hug обнимает вперёд, flap гребёт.
local function fins(v: any, t: number, hug: number, flap: number, beat: number)
	for i, name in { "A", "C", "D" } do
		for side, s in { L = -1, R = 1 } :: { [string]: number } do
			local w = flap * sin(t * beat - 0.7 * i)
			v.add(`Fin{name}{side}1`, 0, s * (1.15 - 0.2 * i) * hug, s * w)
			if name ~= "D" then
				v.add(`Fin{name}{side}2`, 0, s * (0.75 - 0.15 * i) * hug, 0.8 * s * flap * sin(t * beat - 0.7 * i - 0.8))
			end
		end
	end
end
local function feel(v: any, x: number, l: number, r: number)
	v.add("AntL", x + l, 0, 0)
	v.add("AntR", x + r, 0, 0)
end
local function piece(c: Cuddle.Scene, size: Vector3, color: Color3, shape: any?, life: number?): BasePart
	local p = Make.part(size, c.base, color, Rig.root, Enum.Material.SmoothPlastic, shape)
	Debris:AddItem(p, life or 12)
	return p
end
-- Нить жвачки от a к b: чем длиннее, тем тоньше и меньше провисает. show 0: нити нет.
local function cord(c: Cuddle.Scene, id: string, a: Vector3, b: Vector3, thick: number, sag: number, show: boolean)
	local parts = c.mark[id]
	if not parts then
		if not show then
			return
		end
		parts = {}
		for i = 1, 6 do
			parts[i] = piece(c, V3(0.1, 0.1, 0.1), if i % 2 == 0 then GUM else Color3.fromHex("FF8FD2"), Enum.PartType.Cylinder)
		end
		c.mark[id] = parts
	end
	local last = a
	for i, p in parts do
		local u = i / 6
		local at = a:Lerp(b, u) - V3(0, sag * 4 * u * (1 - u), 0)
		local mid = abs(2 * (i - 0.5) / 6 - 1)
		local w = thick * (0.45 + 0.75 * mid * mid)
		p.Transparency = if show then 0 else 1
		if show and (at - last).Magnitude > 0.01 then
			p.Size = V3((at - last).Magnitude + 0.5 * w, w, w)
			p.CFrame = CFrame.lookAt((last + at) / 2, at) * CFrame.Angles(0, pi / 2, 0)
		end
		last = at
	end
end
local function splat(at: Vector3, count: number, speed: number)
	Fx.burst(CF(at), count, { color = GUM, color2 = SHINE, size = 0.7, life = 0.6, speed = speed, spread = 180, gravity = 26 })
end

local ONE, TUG, TWO, PULL, SNAP, HIT, BLOW, POP, AGAIN = 1.2, 1.55, 2.15, 2.5, 4.2, 4.42, 6.15, 7.7, 8.75
local Z = -7.15
local NOSE = { L = V3(0.3, 2.0, -2.82), R = V3(-0.3, 2.0, -2.82) }
local ARM = { L = { 0, "l", -0.1, 0.05, -1.6 } :: any, R = { 0, "r", -0.1, 0.1, -1.6 } :: any }
local HUGR, HUGL = { "Head", -0.6, 2.0, -2.62, n = V3(-0.5, 0, -0.85), up = 0.05 }, { "Head", 0.6, 2.0, -2.62, n = V3(0.5, 0, -0.85), up = 0.05 }
local function hug(t: number, h: any, hold: number, dy: number?): any
	return { t, h[1], h[2], h[3] + (dy or 0), h[4], n = h.n, up = h.up, hold = hold }
end
local bones: { [string]: { Cuddle.Key } } = {
	Chest = { { 0, 0 }, { ONE, 0.05 }, { TUG + 0.1, -0.1 }, { 1.9, 0.08 }, { PULL, 0 }, { 3.9, 0.22 }, { SNAP, 0.3 }, { HIT, -0.15 }, { 4.8, 0.05 }, { BLOW, 0.1 }, { 7.5, 0.18 }, { POP + 0.1, -0.12 }, { 8.2, 0 }, { AGAIN, -0.05 }, { 12, -0.05 } },
	Head = {
		{ 0, 0 }, { 0.8, 0.12, 0, 0.1 }, { ONE, 0.05 }, { TUG, -0.12 }, { TUG + 0.12, -0.2 }, { 1.85, 0.12, 0, 0.2 }, { TWO, 0.02, 0, 0 }, { PULL, -0.05 }, { 3.2, -0.2, 0.08, 0.1 }, { 3.7, -0.22, -0.08, -0.1 }, { SNAP - 0.03, -0.28 }, { HIT - 0.04, 0.25 }, { HIT + 0.08, -0.05 }, { 5.0, 0.1, -0.1, 0.15 }, { 5.4, 0.1, -0.1, -0.15 }, { 5.8, 0.1, -0.05, 0.12 },
		{ BLOW, 0, 0, 0 }, { 6.5, 0.14 }, { 7.5, 0.05 }, { POP + 0.08, 0.28 }, { 8.0, -0.18, 0.2, 0.1 }, { 8.35, -0.18, -0.2, -0.1 }, { AGAIN, 0.08, 0, 0 }, { 9.2, 0.1, -0.1, 0.15 }, { 9.7, 0.1, -0.1, -0.15 }, { 12, 0.1, -0.1, 0 },
	},
	Jaw = { { 0, 0 }, { 0.7, -0.15 }, { ONE, 0 }, { TUG + 0.1, -0.2 }, { 1.9, 0 }, { PULL, -0.05 }, { SNAP, -0.3 }, { HIT, -0.35 }, { 4.8, -0.12 }, { BLOW, 0 }, { BLOW + 0.1, -0.2 }, { POP - 0.05, -0.28 }, { POP + 0.1, 0 }, { 8.1, 0 }, { 8.6, -0.18 }, { 12, -0.12 } },
}
local WAY: Cuddle.Way = {
	id = "candy_glaucus", long = 10.1, of = OF, spot = V3(-0.5, -16.5, 0), quick = { { SNAP - 0.03, HIT + 0.35 }, { POP - 0.03, POP + 0.3 } }, show = { 8.9, 11 },
	leave = { { 0.7, SNAP, nil :: any, SNAP + 0.1 }, { SNAP, BLOW, nil :: any, BLOW }, { BLOW, 10.1, nil :: any, 10.1 } },
	body = {
		{ 0, 0, 0.35, 0 }, { 0.8, 0, 0.45, -0.25 }, { ONE, 0, 0.4, 0 }, { TUG + 0.1, 0, 0.35, -0.5 }, { 1.9, 0, 0.4, 0.15 }, { TWO, 0, 0.4, 0 }, { PULL, 0, 0.4, 0 }, { 3.4, 0, 0.5, 0.75 }, { SNAP - 0.04, 0, 0.6, 1.1 },
		{ HIT, 0, 0.7, -4.1, snap = true } :: any, { 4.75, 0, 0.55, -4.8 }, { 5.15, 0, 1.0, -5.3 }, { 5.9, 0, 1.0, -5.3 }, { BLOW, 0, 0.35, -5.3 }, { 7.5, 0, 0.4, -4.3 }, { POP + 0.12, 0, 0.7, -3.4 }, { 8.2, 0, 0.35, -3.9 }, { AGAIN, 0, 1.0, -5.3 }, { 12, 0, 1.0, -5.3 },
	},
	turn = { { 0, 0 }, { ONE, 0.05 }, { TUG + 0.1, -0.12 }, { 1.9, 0.08 }, { PULL, 0 }, { SNAP - 0.04, 0.18 }, { HIT, -0.2, snap = true } :: any, { 4.75, -0.34 }, { 5.9, -0.34 }, { BLOW + 0.1, -0.1 }, { 7.5, 0 }, { POP + 0.1, 0.2 }, { 8.2, 0 }, { AGAIN, -0.34 }, { 12, -0.34 } },
	bones = bones, feet = {},
	man = {
		at = {
			{ 0, -0.5, -0.03, -16.5 }, { 0.95, 0, -0.06, Z }, { ONE, 0, -0.08, Z }, { TUG, 0, -0.2, Z - 0.4 }, { TUG + 0.12, 0, -0.25, Z - 0.5 }, { 1.85, 0, -0.06, Z + 0.05 }, { TWO, 0, -0.1, Z }, { PULL, 0, -0.15, Z - 0.2 }, { 3.3, 0, -0.35, Z - 1.6 }, { SNAP - 0.05, 0, -0.5, Z - 2.6 },
			{ HIT, 0, -0.3, -10.8 }, { HIT + 0.15, 0, -0.2, -11.6 }, { 4.8, 0, -0.25, -12.1 }, { 5.15, 0, -0.1, -12.4 }, { 6, 0, -0.06, -12.4 }, { POP, 0, -0.06, -12.1 }, { POP + 0.1, 0, -0.2, -12.5 }, { 8.2, 0, -0.06, -12.4 }, { AGAIN, 0, -0.06, -12.1 }, { 12, 0, -0.06, -12.5 },
		},
		turn = {
			{ 0, -0.13, pi, 0 }, { 0.9, 0, pi - 0.3, 0 }, { TUG, 0.15, pi - 0.35, 0 }, { 1.85, -0.05, pi - 0.45, 0 }, { TWO, 0, pi - 0.2, 0 }, { PULL, 0.1, pi - 0.2, 0 }, { 3.3, 0.3, pi - 0.25, 0 }, { SNAP - 0.05, 0.38, pi - 0.25, 0 }, { HIT, 0.1, pi - 0.3, 0 }, { HIT + 0.15, 0.32, pi - 0.3, 0 }, { 4.85, 0.12, pi - 0.25, 0.1 }, { 5.2, -0.02, pi - 0.15, -0.05 }, { 5.5, 0, pi - 0.15, 0 },
			{ BLOW + 0.2, 0.05, pi - 0.45, 0 }, { 7.5, 0.12, pi - 0.45, 0 }, { POP + 0.1, 0.25, pi - 0.5, 0 }, { 8.2, 0, pi - 0.8, 0 }, { AGAIN, 0, pi - 0.1, 0 }, { 12, 0, pi - 0.1, 0 },
		},
		chest = { { 0, -0.05 }, { ONE, -0.05 }, { TUG, 0.1 }, { 1.85, -0.1 }, { PULL, -0.05 }, { 3.3, 0.05 }, { SNAP - 0.05, 0.1 }, { HIT, -0.1 }, { HIT + 0.15, 0.25 }, { 4.85, 0 }, { 6, 0 }, { 7.5, 0.1 }, { POP + 0.1, 0.25 }, { 8.2, -0.05 }, { 12, 0 } },
		nod = { { 0, 0.05 }, { ONE, 0 }, { TUG + 0.1, -0.1, 0, 0.2 }, { 1.85, 0, 0, -0.2 }, { TWO, -0.1 }, { 3.0, 0.1, 0, 0.15 }, { 3.6, 0.15, 0, -0.15 }, { SNAP, 0.2 }, { HIT + 0.12, 0.45 }, { 4.9, 0.1 }, { 5.3, 0.1, 0, 0.2 }, { 5.8, 0.1, 0, -0.1 }, { 6.6, 0 }, { 7.5, 0.1 }, { POP + 0.1, 0.5 }, { 8.1, 0 }, { AGAIN, 0.1, 0, 0.15 }, { 9.4, 0.1, 0, 0.25 }, { 12, 0.1, 0, 0.1 } },
		gaze = { { 0, "Head", 0, 2.2, -2.8, hold = 1.5 }, { 1.7, "w", -5, 3.6, -9.5, hold = 0.2 }, { TWO, "Head", 0, 2.2, -2.8, hold = 1.9 }, { 4.9, "w", -9, 4.6, -16, hold = 0.9 }, { 6.3, "Jaw", 0, 1.8, -3.2, hold = 1.4 }, { 8.0, "w", -9, 4.4, -15, hold = 0.4 }, { AGAIN, "Head", -0.4, 2.6, -2, hold = 0.2 }, { 9.3, "w", -9, 4.6, -16, hold = 3 } },
		R = {
			{ 0, "r", 0.22, -1.95, -0.15, hold = 0.45 }, { 1.0, "r", 0.1, 0, -1.3 }, { ONE, "Head", NOSE.R.X, NOSE.R.Y, NOSE.R.Z, n = V3(-0.4, 0.3, -0.85), up = 0.03, hold = 0.25 }, { TUG + 0.05, "r", ARM.R[3], ARM.R[4], ARM.R[5] }, { 1.85, "Head", NOSE.R.X, NOSE.R.Y, NOSE.R.Z, n = V3(-0.4, 0.3, -0.85), up = 0.03, hold = PULL - 1.85 }, { PULL + 0.2, "r", ARM.R[3], ARM.R[4], ARM.R[5], hold = SNAP - PULL - 0.25 },
			{ HIT, "r", 1.2, 0.3, -0.6 }, { HIT + 0.15, "r", 1.4, 0.8, 0 }, { 4.8, "r", 1.4, 0.2, 0.2 }, hug(5.15, HUGR, 0.3), hug(5.6, HUGR, 0.2, 0.2), { 6.3, "r", 0.7, -0.7, -0.7 }, { 7.0, "r", 0.6, -0.2, -1.0 }, { POP - 0.05, "r", 0.6, 0, -1.0 }, { POP + 0.1, "r", 1.4, 0.6, 0.1 }, { 8.1, "h", 0.35, -0.1, -0.85 }, { 8.3, "h", 0.6, 0.15, -0.6 }, hug(AGAIN + 0.05, HUGR, 0.2), hug(9.2, HUGR, 0.1, 0.22), hug(9.5, HUGR, 0.1), hug(9.8, HUGR, 3, 0.22),
		},
		L = {
			{ 0, "l", 0.22, -1.95, -0.1, hold = 0.45 }, { TUG, "l", 0.7, -0.6, -0.5 }, { 1.85, "l", 0.6, 0.1, -0.9 }, { TWO, "Head", NOSE.L.X, NOSE.L.Y, NOSE.L.Z, n = V3(0.4, 0.3, -0.85), up = 0.03, hold = PULL - TWO }, { PULL + 0.22, "l", ARM.L[3], ARM.L[4], ARM.L[5], hold = SNAP - PULL - 0.27 },
			{ HIT, "l", 1.2, 0.2, -0.6 }, { HIT + 0.17, "l", 1.4, 0.9, 0 }, { 4.85, "l", 1.4, 0.1, 0.2 }, hug(5.2, HUGL, 0.6), { 6.35, "l", 0.7, -0.8, -0.6 }, { 7.0, "l", 0.6, -0.3, -1.0 }, { POP - 0.05, "l", 0.6, 0, -1.0 }, { POP + 0.12, "l", 1.4, 0.7, 0.1 }, { 8.3, "l", 0.7, -0.9, -0.4 }, hug(AGAIN + 0.1, HUGL, 3),
		},
		air = { { HIT + 0.02, HIT + 0.24, 0.25 } },
	},
	cam = {
		{ 0, -14.45, 5.05, -11.06, 0.33, 4.83, -5.66, 62 }, { 1.1, -11.17, 5.81, -4.56, -0.05, 4.22, -5.57, 55.44 }, { TWO, -11.04, 5.8, -5.34, -0.56, 3.91, -4.65, 51.95 }, { 3.12, -11.23, 5.51, -6.72, 0, 4.12, -5.06, 53.69 }, { SNAP - 0.1, -10.97, 11.11, -10.38, -0.26, 4.12, -6.93, 55.86 }, { 4.9, -11.27, 5.85, -12.81, -1.59, 3.55, -10.65, 56.18 }, { 6.0, -9.24, 4.8, -15.76, -0.05, 4.21, -11.01, 53.6 }, { 6.75, -10.86, 4.65, -12.98, 0, 4.1, -10.8, 51 }, { 7.5, -10, 4.77, -14.33, 0, 4.07, -10.33, 51 }, { 8.6, -11.36, 4.4, -13.83, 0, 4.1, -11, 50 }, { 9.35, -10.84, 5.21, -14.19, 0, 4.14, -11.11, 49.09 }, { 10.1, -8.31, 5.23, -16.93, -0.03, 4.12, -11.03, 54.92 },
	},
	live = function(c: Cuddle.Scene, v: any, t: number)
		local pull = hill(t, PULL, 3.2, SNAP - 0.02, SNAP)
		local cling = hill(t, HIT - 0.06, HIT + 0.12, BLOW - 0.1, BLOW + 0.3) + hill(t, AGAIN - 0.2, AGAIN + 0.1, 11, 12)
		local joy = hill(t, 4.8, 5.1, BLOW - 0.1, BLOW + 0.2) + hill(t, AGAIN, AGAIN + 0.3, 11, 12)
		v.body += V3(0, 0.1 * sin(t * 2.6) * (1 - pull), 0)
		tail(v, t, 0.14 + 0.2 * joy + 0.22 * pull, 4 + 9 * max(joy, pull), 0.4 * joy)
		fins(v, t, cling, 0.16 + 0.22 * pull, 5 + 11 * pull)
		feel(v, -0.7 * pull + 0.9 * hill(t, POP, POP + 0.12, 8.5, 8.9) - 0.15 * joy, 0.12 * sin(t * 4.3), 0.12 * sin(t * 4.3 + 1.4))
		-- Тянут изо всех сил: дрожат оба, чем дальше, тем сильнее.
		local shake = pull * ease((t - 3) / 1.1)
		v.body += V3(0.05 * shake * sin(t * 44), 0, 0)
		v.turn += V3(0, 0.05 * shake * sin(t * 9), 0.04 * shake * sin(t * 31))
		v.man.at += V3(0.03 * shake * sin(t * 40 + 1), 0, 0)
		v.man.chest += V3(0, 0.12 * pull * sin(t * 7), 0)
		-- Пузырь тяжелеет, оба замерли и косятся на него.
		local blow = hill(t, BLOW, BLOW + 0.2, POP - 0.05, POP)
		v.add("Chest", 0.05 * blow * sin(t * 8), 0, 0)
		v.add("Jaw", 0.04 * blow * sin(t * 16), 0, 0)
		if joy > 0.6 and (c.mark.heart or 0) < t then
			c.mark.heart = t + 0.3
			Fx.burst(CF(Cuddle.on(c, "Head", V3(if sin(t * 9) > 0 then 0.9 else -0.9, 2.9, -2))), 1, { color = SHINE, color2 = GUM, size = 0.7, life = 0.9, speed = 4, spread = 50, gravity = -3, glow = 1 })
		end
	end,
	after = function(c: Cuddle.Scene, _: any, t: number)
		if not c.man then
			return
		end
		local long = hill(t, PULL, SNAP, 20, 21)
		for side, from in { R = ONE + 0.2, L = TWO } :: { [string]: number } do
			local at = Cuddle.on(c, "Head", (NOSE :: any)[side])
			local tip = Cuddle.where(c, (ARM :: any)[side])
			local on = t > from and t < SNAP + 0.03 and (tip - at).Magnitude > 0.35
			cord(c, "gum" .. side, tip, at, 0.42 - 0.3 * long, 0.5 * (1 - long) ^ 2 + 0.05, on)
		end
		-- Пузырь на губах, после хлопка лоскуты на макушке и на носу.
		if t > BLOW and t < POP then
			local ball = c.mark.ball
			if not ball then
				ball = { piece(c, WHITE_ONE, GUM, Enum.PartType.Ball, 4), piece(c, WHITE_ONE, WHITE, Enum.PartType.Ball, 4) }
				ball[1].Transparency, ball[2].Transparency = 0.3, 0.25
				c.mark.ball = ball
			end
			local u = (t - BLOW) / (POP - BLOW)
			local size = 0.35 + 2.1 * u + 0.12 * sin(t * 13) * u
			local at = Cuddle.on(c, "Jaw", V3(0, 1.62, -2.9)) + c.base:VectorToWorldSpace(V3(0, 0.1 * size, -0.46 * size))
			ball[1].Size, ball[1].CFrame = V3(size, size * (0.94 + 0.06 * sin(t * 13 + 2)), size), CF(at)
			ball[2].Size = V3(0.24, 0.24, 0.24) * size
			ball[2].CFrame = CF(at + c.base:VectorToWorldSpace(V3(-0.32, 0.26, -0.08)) * size)
		elseif t >= POP then
			local rags = c.mark.rags
			if not rags then
				for _, p in c.mark.ball or {} do
					p:Destroy()
				end
				c.mark.ball = nil
				rags = {}
				for i, r in { { 0, 0.62, 0, 1.45, 0.34 }, { 0.5, 0.3, -0.42, 0.6, 0.7 }, { -0.12, -0.05, -0.64, 0.42, 0.42 }, { -0.6, 0.35, 0.1, 0.4, 0.8 } } do
					rags[i] = { piece(c, V3(r[4], r[5], r[4]), if i % 2 == 0 then SHINE else GUM, Enum.PartType.Ball, 4), CF(r[1], r[2], r[3]) }
				end
				c.mark.rags = rags
			end
			local gone = ease((t - 9.7) / 0.35)
			for i, r in rags do
				r[1].CFrame = c.man.head * r[2] * CF(0, -0.12 * ease((t - POP) / 1.4) * (i % 2), 0)
				r[1].Transparency = gone
			end
		end
	end,
	cues = {
		{ 0.5, function() Sound.voice("candy_glaucus", "soft", nil, 0.25) end }, { ONE, function(c: Cuddle.Scene) splat(Cuddle.on(c, "Head", NOSE.R), 4, 5) Sound.play("splat", 1.7, 0.4) end }, { TUG, function() Sound.play("boing", 0.8, 0.35) end }, { 1.85, function() Sound.play("splat", 1.9, 0.3) end },
		{ TWO, function(c: Cuddle.Scene) splat(Cuddle.on(c, "Head", NOSE.L), 4, 5) Sound.play("splat", 1.6, 0.4) end }, { PULL + 0.1, function() Sound.play("creak", 0.9, 0.4) end }, { 3.2, function() Sound.play("creak", 1.2, 0.4) end }, { 3.75, function() Sound.play("creak", 1.5, 0.45) end },
		{ SNAP, function() Sound.play("boing", 1.4, 0.55) end }, { HIT, function(c: Cuddle.Scene) Fx.shake(0.35) splat((c.base * CF(0, 3.4, -10)).Position, 16, 14) Kit.snow(c, 0, -10.6, 12, 1.3, 11) Sound.play("splat", 0.8, 0.6) end },
		{ 4.75, function(c: Cuddle.Scene) Kit.snow(c, 0, -11.8, 8, 1.1, 9) Sound.play("snow_kick", 1.1, 0.4) end }, { 5.3, function() Sound.voice("candy_glaucus", "soft", nil, 0.35) end },
		{ BLOW, function() Sound.voice("candy_glaucus", "puff", nil, 0.3) end }, { BLOW + 0.7, function() Sound.play("creak", 2.1, 0.3) end }, { POP - 0.35, function() Sound.play("creak", 2.6, 0.35) end },
		{ POP, function(c: Cuddle.Scene) Fx.shake(0.25) splat(Cuddle.on(c, "Jaw", V3(0, 1.8, -3.6)), 24, 18) Sound.play("splat", 1.2, 0.6) Sound.play("crack", 1.8, 0.35) end },
		{ AGAIN, function() Sound.play("splat", 1.8, 0.3) end }, { 9.0, function() Sound.voice("candy_glaucus", "soft", nil, 0.35) end },
	},
}
local kit: any = WAY
kit.kit = { tail = tail, fins = fins, feel = feel, piece = piece, cord = cord, splat = splat, GUM = GUM, SHINE = SHINE, hug = hug, HUGR = HUGR, HUGL = HUGL }
return WAY
