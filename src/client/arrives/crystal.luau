--!strict
-- Въезд в кристаллы. Фонарь саней попадает в грань у дороги, луч скачет от кристалла к кристаллу, влетает в сердце горы, и та вспыхивает.
-- От сердца он бьёт вниз, в тёмную глыбу у дороги. По ней загораются пластины паруса, от шеи к хвосту: это диметродон. Он щурится, отряхивает с себя свет и бросается следом.
local Animator = require(script.Parent.Parent.Animator)
local Alive = require(script.Parent.Parent.Alive)
local Path = require(script.Parent.Parent.Path)
local Fx = require(script.Parent.Parent.Fx)
local Make = require(script.Parent.Parent.Make)
local Rig = require(script.Parent.Parent.Rig)
local Sound = require(script.Parent.Parent.Sound)
local Guard = require(script.Parent.Parent.Guard)

local V3, CF, A = Vector3.new, CFrame.new, CFrame.Angles
local sin, clamp, max, rad = math.sin, math.clamp, math.max, math.rad
local hex = Color3.fromHex
local WHITE = Color3.new(1, 1, 1)
local PINK, TEAL, WARM, LEMON = hex("FF86EE"), hex("8CFFF4"), hex("FFE9A0"), hex("FFE34D")

local HEART, WAKE, SHAKE, LEAP = 0.92, 1.34, 1.98, 2.5
local PERCH, SIDE = 124, 60
local MOUNT = { 214, 108, -5, -0.4 }
local HIGH = 21 -- высота камня на кристалле у дороги
local A1, A2 = { 66, 41 }, { 132, -44 }

local function ease(u: number): number
	u = clamp(u, 0, 1)
	return u * u * (3 - 2 * u)
end
local function hill(t: number, a: number, b: number, c: number, d: number): number
	return ease((t - a) / (b - a)) * (1 - ease((t - c) / (d - c)))
end

local scene: any = {
	big = "crystal_big", spot = MOUNT,
	props = { { "crystal_a", A1[1], A1[2], -2.6, 0.4 }, { "crystal_a", A2[1], A2[2], -2.6, 2 } },
	perch = { PERCH, SIDE },
	time = 3.8, back = 2.8, leap = LEAP, fly = 1.3, wake = WAKE + 0.35, travel = 132,
	keys = {
		{ 0, -20, 0, 17, 120, 10, 14, 64 },
		{ 0.4, 8, -4, 28, 118, 14, 18, 63 },
		{ 0.75, 50, -12, 34, 184, 62, 40, 58 },
		{ 1.08, 74, -14, 32, 190, 92, 46, 50 }, -- сердце горы вспыхнуло
		{ 1.45, 88, -15, 27, PERCH + 3, SIDE, 21, 42 }, -- луч ударил вниз, пластины загораются
		{ 1.9, 88, -17, 24, PERCH - 1, SIDE - 1, 18, 42 },
		{ 2.35, 87, -20, 23, PERCH - 3, SIDE - 3, 18, 49 },
		{ 2.8, 86, -22, 20, PERCH - 2, SIDE - 8, 17, 56 },
		{ 3.8, 84, -8, 21, PERCH + 40, 20, 8, 64 },
	},
}

-- Свет: луч из четырёх отрезков (сердцевина и ореол), вспышки в гранях, пластины паруса. Всё собрано при запуске игры.
local kit = Instance.new("Folder")
kit.Name = "ArriveLight"
local function piece(size: Vector3, color: Color3, shape: Enum.PartType?): Part
	local p = Make.part(size, CF(0, -500, 0), color, kit, Enum.Material.Neon, shape)
	p.CastShadow, p.Transparency = false, 1
	return p
end
local BEAM: { { any } } = { -- когда выходит и доходит, цвет, толщина, когда начинает гаснуть
	{ 0.3, 0.46, WARM, 1.5, 0.62 }, { 0.46, 0.66, TEAL, 1.9, 0.84 }, { 0.66, HEART, PINK, 2.6, 1.2 }, { 1.1, WAKE, hex("FFC9F3"), 3.6, 1.78 },
}
local beams, flares, panes, spokes = {}, {}, {} :: { any }, {}
for i, b in BEAM do
	beams[i] = { core = piece(V3(1, 1, 1), WHITE), halo = piece(V3(1, 1, 1), b[3] :: Color3) }
	flares[i] = piece(V3(1, 1, 1), b[3] :: Color3, Enum.PartType.Ball)
end
for i = 1, 8 do
	spokes[i] = piece(V3(1, 1, 1), if i % 2 == 0 then WHITE else PINK)
end
-- Луч паруса i от 0 до 8: корень (y, z), наклон, длина. Размеры из tools/sculpt/dimetrodon.py.
local function ray(i: number): (number, number, number)
	local u = i / 8
	return -3.5 + 6.9 * u, rad(-46 + 98 * u), 2.5 + 4.7 * sin(math.pi * (0.08 + 0.82 * u)) ^ 0.9
end
for i = 0, 7 do
	for row = 1, 2 do
		table.insert(panes, { i = i, row = row, part = piece(V3(1, 1, 1), if row == 1 then PINK else LEMON) })
	end
end

local function hide()
	kit.Parent = nil
end
local function glow(rig: any): { BasePart }
	local out = {}
	for _, p in rig.model:GetDescendants() do
		if p:IsA("BasePart") and string.find(p.Name, "Glow") and not table.find(rig.anim.b.eyes, p) then
			table.insert(out, p)
		end
	end
	return out
end

-- Пластина между лучами i и i + 1, в осях своей кости.
local function pane(rig: any, p: any, k: number)
	local y0, a0, l0 = ray(p.i)
	local y1, a1, l1 = ray(p.i + 1)
	local low, high = if p.row == 1 then 0.36 else 0.6, if p.row == 1 then 0.6 else 0.86
	local a, l = (a0 + a1) / 2, (l0 + l1) / 2
	local mid = (low + high) / 2
	local K = rig.nodes[rig.index.SailB].home.Y / 5.3
	local z0, z1 = y0 + math.sin(a0) * l0 * mid, y1 + math.sin(a1) * l1 * mid
	local h0, h1 = 5.35 + math.cos(a0) * l0 * mid, 5.35 + math.cos(a1) * l1 * mid
	local bone = if p.i < 3 then "SailA" elseif p.i < 6 then "SailB" else "SailC"
	local at = V3(0, (h0 + h1) / 2, (z0 + z1) / 2) * K - rig.nodes[rig.index[bone]].home
	local wide = V3(0, h1 - h0, z1 - z0).Magnitude * 0.8
	p.part.Size = V3(0.95 * K, l * (high - low) * 0.92 * K, wide * K)
	p.part.CFrame = rig:node(bone) * CF(at) * A(a, 0, 0)
	p.part.Transparency = 1 - k
end

local function light(c: any, t: number, sled: CFrame)
	if t < BEAM[1][1] or t > SHAKE + 0.8 then
		if kit.Parent then
			hide()
		end
		return
	end
	kit.Parent = Rig.root
	local o = c.origin
	local side = c.side
	local sail = c.rig:node("SailB") * CF(0, 3 * c.rig.scale, -4 * c.rig.scale)
	local spots = {
		(sled * CF(0, 7, -3)).Position,
		Path.frame(o + A1[1], side * A1[2], -2.6 + HIGH, true).Position,
		Path.frame(o + A2[1], side * A2[2], -2.6 + HIGH, true).Position,
		(Path.frame(o + MOUNT[1], side * MOUNT[2], MOUNT[3], true) * A(0, side * MOUNT[4], 0) * CF(0, 61, 8)).Position,
		sail.Position,
	}
	c.spots = spots
	for i, b in BEAM do
		local from, to = b[1] :: number, b[2] :: number
		local head = clamp((t - from) / (to - from), 0, 1)
		local tail = ease((t - (b[5] :: number)) / 0.16) -- гаснет вслед за собой, от саней к парусу
		local one = beams[i]
		local long = (spots[i + 1] - spots[i]).Magnitude * (head - tail)
		if head > 0 and long > 0.5 then
			local p, q = spots[i]:Lerp(spots[i + 1], tail), spots[i]:Lerp(spots[i + 1], head)
			local at = CFrame.lookAt((p + q) / 2, q)
			local w = (b[4] :: any) * (1 + 0.12 * sin(t * 60 + i))
			one.core.Size, one.halo.Size = V3(w * 0.45, w * 0.45, long), V3(w, w, long)
			one.core.CFrame, one.halo.CFrame = at, at
			one.core.Transparency, one.halo.Transparency = 0, 0.55
		else
			one.core.Transparency, one.halo.Transparency = 1, 1
		end
		-- Вспышка там, куда луч дошёл: удар и ровное свечение, пока он держится.
		local hit = t - to
		local f = flares[i]
		if hit >= 0 and tail < 1 then
			local peak = if i == 3 then 46 elseif i == 4 then 0 else 6.5
			local size = peak * (0.35 + 0.65 * (1 - ease(hit / 0.4))) * ease(hit / 0.05) * (1 - tail)
			f.Size, f.CFrame = V3(size, size, size), CF(spots[i + 1])
			f.Transparency = if size > 0.2 then (if i == 3 then 0.45 else 0.25) else 1
		else
			f.Transparency = 1
		end
	end
	-- Сердце горы вспыхивает звездой: лучи вырываются из него и гаснут.
	local burst = t - HEART
	local k = if burst > 0 then ease(burst / 0.12) * (1 - ease((burst - 0.16) / 0.34)) else 0
	for i, p in spokes do
		p.Transparency = if k > 0.02 then 0.3 else 1
		if k > 0.02 then
			local long = (if i % 2 == 0 then 34 else 52) * ease(burst / 0.3)
			local face = Path.frame(o + MOUNT[1], side * MOUNT[2], MOUNT[3], true) * A(0, side * MOUNT[4], 0) * CF(0, 61, 21)
			p.Size = V3(2.6 * k, 16 + long * 0.7, 0.6)
			p.CFrame = face * A(0, 0, i * math.pi / 4 + 0.3 + burst * 0.5) * CF(0, 17 + long * 0.5, 0)
		end
	end
	for _, p in panes do
		local lit = t - WAKE - p.i * 0.062 - (p.row - 1) * 0.03
		local k = if lit > 0 then ease(lit / 0.06) * (0.52 + 0.4 * math.exp(-lit * 7)) else 0
		k *= 1 - ease((t - SHAKE - 0.12 - p.i * 0.045) / 0.3) -- стряхнул
		pane(c.rig, p, k)
	end
end

function scene.pose(c: any, t: number, dt: number)
	local rig = c.rig
	local anim = rig.anim
	local side = c.side
	local up = ease((t - WAKE - 0.2) / 0.46) -- поднялся на лапы
	local wag = hill(t, SHAKE - 0.03, SHAKE + 0.08, LEAP - 0.22, LEAP - 0.04)
	local gather = ease((t - LEAP + 0.24) / 0.24)
	local cry = hill(t, SHAKE + 0.12, SHAKE + 0.26, LEAP - 0.1, LEAP + 0.05)
	local doze = 1 - up
	local yaw = side * (2.95 - 0.35 * up)
	c.guise(rig, t < WAKE + 0.34)
	local q = t * 26
	anim.crouch = 0
	anim.tweak = function(o: any, foot: any)
		o.lift += -0.12 * doze - 0.13 * gather + 0.03 * wag
		o.pitch += 0.12 * cry - 0.1 * gather
		o.neck += -0.35 * doze + 0.22 * cry
		o.head += -0.05 * doze + 0.1 * cry
		o.jaw += 0.2 * doze - 0.75 * cry
		o.tail += 0.1 * doze - 0.2 * gather
		o.tilt += 0.26 * sin(q) * wag
		o.chestY += 0.13 * sin(q - 0.8) * wag
		o.roll += 0.07 * sin(q - 1.4) * wag
		o.ears += 0.5 * sin(q - 0.5) * wag
		-- Спит, приоткрыл, зажмурился от света, открыл.
		o.blink = t < WAKE + 0.3 or t > WAKE + 0.42 and t < WAKE + 0.56
		return nil
	end
	local fan = 0.16 * doze -- парус во сне прижат
	anim.extra = {
		SailA = { -fan, 0, 0.2 * sin(q - 1) * wag }, SailB = { 0, 0, 0.22 * sin(q - 1.7) * wag }, SailC = { fan, 0, 0.2 * sin(q - 2.4) * wag },
		Tail = { 0, 0.2 * sin(q - 2.2) * wag, 0 }, Tail2 = { 0, 0.26 * sin(q - 3) * wag, 0 }, Tail3 = { 0, 0.3 * sin(q - 3.8) * wag, 0 },
	}
	c.glow = c.glow or glow(rig)
	local dim = if t < WAKE then 1 else 1 - ease((t - WAKE - 0.3) / 0.1)
	if c.dim ~= dim then
		c.dim = dim
		for _, p in c.glow do
			p.Transparency = dim
		end
	end
	anim.clasp = nil
	anim.road, anim.sunk, anim.tau = c.x, 2.6, nil
	c.yaw, c.up = yaw, -2.6
	Animator.step(rig, dt, Path.frame(c.d, c.x, -2.6) * A(0, yaw, 0), "idle", 0)
end

local function now(t: number, was: number, a: number): boolean
	return was < a and t >= a
end
local function spark(at: Vector3, count: number, color: Color3, size: number, speed: number)
	Fx.burst(CF(at), count, { color = color, color2 = WHITE, size = size, life = 0.7, speed = speed, spread = 180, gravity = 10 })
end
function scene.touch(c: any, t: number, was: number, s: any, sled: CFrame)
	c.sled = sled
	light(c, t, sled)
	local spots = c.spots
	if not spots then
		return
	end
	if now(t, was, BEAM[1][1] :: number) then
		Sound.play("glass", 1.5, 0.5)
	end
	for i = 1, 2 do
		if now(t, was, BEAM[i][2] :: number) then
			spark(spots[i + 1], 10, BEAM[i + 1][3] :: Color3, 1.8, 30)
			Sound.play("glass", 1.1 + 0.25 * i, 0.6)
		end
	end
	if now(t, was, HEART) then
		spark(spots[4], 34, PINK, 4.5, 70)
		Sound.play("bong", 1.5, 0.7)
		Sound.play("sparkle", 0.9)
		Alive.push(c.origin + MOUNT[1], c.side * MOUNT[2], 120, 3)
	end
	if now(t, was, WAKE) then
		spark(spots[5], 18, PINK, 3, 46)
		Sound.play("glass", 0.9, 0.8)
	end
	if now(t, was, WAKE + 0.34) then -- последняя пластина: глыба стала зверем
		for i = -1, 1 do
			spark((c.rig:node("Body") * CF(0, 2 * c.rig.scale, i * 3 * c.rig.scale)).Position, 12, TEAL, 2.6, 40)
		end
		Sound.play("ice", 0.8)
	end
	for i = 0, 2 do -- отряхивается: свет слетает с паруса, от шеи к хвосту
		if now(t, was, SHAKE + 0.06 + 0.11 * i) then
			local at = (c.rig:node(({ "SailA", "SailB", "SailC" })[i + 1]) * CF(0, 4 * c.rig.scale, 0)).Position
			spark(at, 16, if i == 1 then LEMON else PINK, 2.8, 62)
			Sound.play("sparkle", 1 + 0.15 * i, 0.5)
		end
	end
	if now(t, was, SHAKE + 0.14) then
		Sound.play("roar", 0.8)
	end
	if now(t, was, LEAP) then
		Fx.burst(Path.frame(c.d, c.x, -1), 14, { color = WHITE, color2 = hex("B48CFF"), size = 5, life = 0.7, speed = 30, spread = 80, smoke = true })
		Sound.play("land", 0.6)
	end
end
function scene.free(c: any)
	c.guise(c.rig, false)
	for _, p in c.glow or {} do
		p.Transparency = 0
	end
end
function scene.clear(c: any)
	hide()
	if c.rig and c.rig.anim and not c.done then
		scene.free(c)
	end
end
function scene.land(c: any)
	hide()
	c.rig.anim.tweak = nil
	Fx.smash(Path.frame(Guard.d, Guard.x, 1), Vector3.zero)
	Fx.burst(Path.frame(Guard.d, Guard.x, 1), 30, { color = WHITE, color2 = hex("CDB8FF"), size = 7, life = 0.8, speed = 42, smoke = true })
	Sound.play("smash", 0.6)
	Sound.play("roar")
	c.rig.anim.hit = -9
end

return scene
