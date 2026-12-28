--!strict
-- Въезд в лаву. Камера взлетает к жерлу, в огне открываются два глаза. Виверна вскакивает на край, распахивает крылья на фоне огня и бросается вниз.
-- Камера падает вместе с ним вдоль реки лавы. У самой дороги виверна раскрывает крылья, тормозит, от взмаха ложится пепел, и она скользит следом за санями.
local Animator = require(script.Parent.Parent.Animator)
local Alive = require(script.Parent.Parent.Alive)
local Path = require(script.Parent.Parent.Path)
local Fx = require(script.Parent.Parent.Fx)
local Make = require(script.Parent.Parent.Make)
local Rig = require(script.Parent.Parent.Rig)
local Sound = require(script.Parent.Parent.Sound)
local Guard = require(script.Parent.Parent.Guard)
local Stage = require(script.Parent.Stage)

local V3, CF, A = Vector3.new, CFrame.new, CFrame.Angles
local sin, pi = math.sin, math.pi
local hex = Color3.fromHex
local ease, hill, now, drip = Stage.ease, Stage.hill, Stage.now, Stage.drip
local FIRE, GOLD, ASH = hex("FF7420"), hex("FFE84A"), hex("8D7F92")

local WAKE, OPEN, DIVE, FLARE, LEAP = 0.98, 1.16, 1.46, 2.06, 2.5
local PEAK = { 238, 130 } -- гора
local TURN = -0.6 -- река лавы смотрит на дорогу и к воротам
local PERCH, SIDE, HOVER = 136, 58, 9
-- Полёт: край жерла, рывок вверх, вдоль реки, над обочиной.
local WAY = { V3(227, 88.5, 122), V3(214, 108, 113), V3(168, 14, 80), V3(PERCH, HOVER, SIDE) }

local scene: any = {
	big = "lava_big", props = {}, spot = { PEAK[1], PEAK[2], -5, TURN },
	perch = { PERCH, SIDE },
	time = 3.8, back = 2.8, leap = LEAP, fly = 1.3, arc = 20, wake = WAKE + 0.05, travel = 132,
	keys = {
		{ 0, -20, 0, 17, 120, 10, 14, 64 },
		{ 0.4, 48, 13, 45, 208, 94, 68, 60 },
		{ 0.75, 104, 40, 71, 228, 121, 92, 48 },
		{ 1.04, 146, 59, 84, 229, 123, 89, 38 }, -- у самого жерла
		{ 1.4, 159, 60, 88, 226, 120, 105, 43 },
		{ 1.7, 161, 44, 68, 207, 107, 88, 46 },
		{ 1.88, 150, 28, 45, 180, 88, 52, 55 }, -- падает рядом с ней
		{ 2.1, 122, 11, 26, 142, 63, 28, 61 },
		{ 2.4, 101, 3, 21, PERCH - 2, SIDE - 6, 30, 59 },
		{ 2.8, 91, -3, 21, PERCH - 2, SIDE - 16, 24, 58 },
		{ 3.8, 84, -8, 21, PERCH + 40, 20, 8, 64 },
	},
}

-- Выброс за спиной: гранёные языки и клубы вырастают из жерла за десятую секунды, на них читается силуэт, потом опадают брызгами.
-- Камни вылетают следом и пролетают мимо камеры, пока она падает.
local kit = Instance.new("Folder")
kit.Name = "ArriveLava"
local GOBS = 12
for i, id in { "arrive_blast", "arrive_puffs" } do
	table.insert(scene.props, { id, PEAK[1], PEAK[2], -500, i })
end
for i = 1, GOBS do
	table.insert(scene.props, { if i % 2 == 0 then "arrive_gob1" else "arrive_gob2", PEAK[1], PEAK[2], -500, i })
end
local rocks: { any } = {} -- часть, где и когда она у камеры
for i = 1, 14 do
	local s = 0.8 + (i * 7 % 5) * 0.32
	local ember = i % 3 == 0
	local part = Make.part(if ember then Vector3.one * s else V3(s * 1.7, s * 1.1, s * 1.4), CF(0, -500, 0), if ember then FIRE else hex("4A3550"), kit, if ember then Enum.Material.Neon else Enum.Material.SmoothPlastic, if i % 3 ~= 2 then Enum.PartType.CornerWedge else Enum.PartType.Wedge)
	part.CastShadow = false
	rocks[i] = { part, V3(200 - (i % 7) * 6, 74 - i * 4.2, 62 + (i * 5 % 14) * 3.2), 1.66 + 0.032 * i }
end
local function erupt(c: any, t: number)
	if not c.camera or t < OPEN - 0.05 or t > LEAP then
		if kit.Parent then
			kit.Parent = nil
			for _, prop in c.props do
				prop:place(Stage.AWAY)
			end
		end
		return
	end
	kit.Parent = Rig.root
	local face = Path.frame(c.origin + PEAK[1] + 4, c.side * (PEAK[2] + 4), 97) * A(0, c.side * 2.45, 0) * CF(0, 0, 13)
	local fall = ease((t - DIVE - 0.1) / 0.32)
	for i = 1, 2 do
		local s = t - OPEN - 0.03 * (i - 1)
		local k = 0.88 * ease(s / 0.1) * (1 + 0.16 * math.exp(-math.max(0, s) * 9) * sin(math.max(0, s) * 38)) * (1 - fall)
		local wild = 1 + 0.05 * sin(t * 47 + i) -- языки дрожат
		Stage.grow(c.props[i], k * (1 + 0.3 * fall), k * wild * (if i == 1 then 1 - 0.35 * fall else 1), k)
		c.props[i]:place(if s > 0 and fall < 1 then face * CF(0, if i == 2 then 14 * math.max(0, s) + 10 * fall else 0, 4 * (i - 1)) else Stage.AWAY)
	end
	for i = 1, GOBS do -- капли: каждая от своего языка, падают остриём назад
		local s = t - DIVE - 0.04 - 0.02 * (i % 4)
		local prop = c.props[2 + i]
		local a = (i - 0.5) / GOBS * 2.6 - 1.3
		local v = V3(sin(a) * (34 + i * 5 % 13), 26 + math.cos(a) * 34, -10 - i * 7 % 17)
		local p = V3(sin(a) * 36, 14 + math.cos(a) * 42, 0) + v * s - V3(0, 62 * s * s, 0)
		if s > 0 and s < 0.95 then
			local k = ease(s / 0.1) * (1 - ease((s - 0.75) / 0.2)) * (1 + i % 3 * 0.3)
			Stage.grow(prop, k, k * 1.1, k)
			local now_ = v - V3(0, 124 * s, 0)
			prop:place(face * CF(p) * A(0, 0, math.atan2(now_.X, -now_.Y)))
		else
			prop:place(Stage.AWAY)
		end
	end
	for i, r in rocks do
		local s, T = t - (DIVE - 0.1), r[3] - (DIVE - 0.1)
		local a = V3(PEAK[1] - 8, 84, PEAK[2] - 6)
		local v = (r[2] - a) / T + V3(0, 45 * T, 0)
		local q = a + v * s - V3(0, 45 * s * s, 0)
		r[1].CFrame = if s > 0 and q.Y > -4 then Path.frame(c.origin + q.X, c.side * q.Z, q.Y) * A(s * (7 + i % 4 * 3), i, s * 5) else CF(0, -500, 0)
	end
end

local function fly(u: number): (Vector3, Vector3)
	local a, b, c, d = WAY[1], WAY[2], WAY[3], WAY[4]
	local v = 1 - u
	return a * v * v * v + b * 3 * v * v * u + c * 3 * v * u * u + d * u * u * u, (b - a) * 3 * v * v + (c - b) * 6 * v * u + (d - c) * 3 * u * u
end

function scene.pose(c: any, t: number, dt: number)
	local rig = c.rig
	local anim = rig.anim
	local open = ease((t - OPEN) / 0.14)
	local dive = ease((t - DIVE) / 0.16) * (1 - ease((t - FLARE + 0.1) / 0.16))
	local u = math.clamp((t - DIVE + 0.06) / (FLARE + 0.1 - DIVE), 0, 1)
	u ^= 1.25
	local air = t > DIVE
	local where, along = fly(u)
	local cry = hill(t, OPEN + 0.02, OPEN + 0.12, DIVE - 0.08, DIVE + 0.04) + hill(t, FLARE + 0.12, FLARE + 0.2, LEAP - 0.06, LEAP)
	local shut = math.max(1 - open, dive)
	local bob = if t > FLARE then 2.4 * sin((t - FLARE) * 15) * ease((t - FLARE) / 0.2) else 0
	anim.crouch, anim.clasp = 0, nil
	anim.tweak = function(o: any)
		o.blink = t < WAKE
		o.spread = 1
		if t < DIVE then
			o.beat = 0.95 * open - 1.2 * ease((t - DIVE + 0.12) / 0.12)
			o.lift += -0.13 * (1 - open) + 0.04 * open
			o.neck += 0.55 * (ease((t - WAKE) / 0.14) - 1) + 0.22 * open
			o.head += 0.3 * (1 - ease((t - WAKE) / 0.14))
		else
			o.beat = if t > FLARE - 0.12 then 0.95 * math.cos((t - FLARE + 0.02) * 15) else 0
			o.neck -= 0.4 * dive
			o.tail += 0.35 * dive
		end
		o.jaw -= 1.05 * cry
		o.pitch += 0.12 * cry
		return nil
	end
	-- Крылья сложены: на жерле и в пике. Четвёртое число: поза вместо прежней.
	local e = {}
	for i, y in { 1.35 + 0.4 * (1 - open), 1.1 + 0.9 * (1 - open), 0.6 + 0.5 * (1 - open) } do -- в жерле плотнее
		local z = if i == 1 then -0.12 else 0.06 * sin(t * 60 - i) * dive
		e["WingL" .. i], e["WingR" .. i] = { 0.05, y, -z, shut }, { 0.05, -y, z, shut }
	end
	for i, name in { "Tail", "Tail2", "Tail3", "Tail4" } do
		e[name] = { (if i == 1 then 0.5 else 0.3) + 0.12 * sin(t * 18 - i), 0.2 * sin(t * 13 - i), 0, dive } -- хвост стрелой
	end
	for _, s in { "L", "R" } do -- лапы: поджаты в пике, вперёд когтями на торможении
		local brake = hill(t, FLARE - 0.12, FLARE + 0.02, LEAP - 0.2, LEAP)
		e["LegB" .. s .. "1"] = { -0.9 * dive + 0.75 * brake, 0, 0 }
		e["LegB" .. s .. "2"] = { 0.3 * dive - 0.3 * brake, 0, 0 }
	end
	anim.extra = e
	local tuck = 1.95 * math.max(dive, 1 - open) -- вдоль спины к хвосту; в жерле иначе концы крыльев вылезают сквозь склон
	anim.move = { WingL1 = A(tuck, 0, 0), WingR1 = A(tuck, 0, 0) }
	if t < DIVE then -- сидит в жерле, видны рога и глаза, потом вскакивает на край
		local peek, out = ease((t - WAKE + 0.12) / 0.2), ease((t - OPEN + 0.04) / 0.14)
		where = V3(237, 48 + 14 * peek, 129):Lerp(WAY[1], out) + V3(0, 4 * hill(t, OPEN - 0.02, OPEN + 0.07, OPEN + 0.09, OPEN + 0.2), 0)
	end
	c.d, c.x, c.up = c.origin + where.X, c.side * where.Z, where.Y + bob
	local head = math.atan2(-along.Z, along.X) -- куда летит: 0 вперёд по дороге
	local face = 2.52 - 0.32 * ease((t - DIVE) / 0.5)
	local yaw = face + (head % (2 * pi) - face) * dive
	c.yaw = c.side * yaw
	local down = math.atan2(-along.Y, math.sqrt(along.X ^ 2 + along.Z ^ 2))
	local tip = -(0.95 + 0.55 * down) * dive + 0.42 * hill(t, FLARE - 0.08, FLARE + 0.06, FLARE + 0.16, FLARE + 0.36)
	local roll = 0.35 * sin((t - DIVE) * 9) * dive
	local mid = 10 * rig.scale
	anim.road, anim.sunk = c.x, 2.6
	anim.tau, anim.floor, anim.up, anim.vault, anim.fall = if air then 0.5 else nil, 0, if air then 40 else nil, false, nil
	Animator.step(rig, dt, Path.frame(c.d, c.x, c.up) * A(0, c.yaw, 0) * CF(0, mid, 0) * A(tip, 0, roll) * CF(0, -mid, 0), if air then "air" else "idle", 0)
end

local function dust(at: CFrame, count: number, size: number, speed: number)
	Fx.burst(at, count, { color = ASH, color2 = hex("5B3350"), size = size, life = 0.9, speed = speed, spread = 85, smoke = true, gravity = 8 })
end
function scene.touch(c: any, t: number, was: number)
	local rig = c.rig
	local K = rig.scale
	erupt(c, t)
	if now(t, was, WAKE) then
		Sound.play("steam", 0.8)
	end
	if now(t, was, OPEN) then -- жерло плюнуло огнём, крылья на его фоне
		Sound.voice(c.rig.id, "roar")
		Sound.play("fire", 0.7)
		Fx.shake(1.5)
		local at = Path.frame(c.origin + PEAK[1], c.side * PEAK[2], 88)
		Fx.burst(at, 34, { color = FIRE, color2 = GOLD, size = 6, life = 1.1, speed = 60, spread = 60, gravity = 40 })
		dust(Path.frame(c.d, c.x, c.up), 14, 7, 30)
	end
	if now(t, was, DIVE) then
		Sound.play("whoosh", 0.7)
	end
	if drip(t, was, DIVE + 0.04, FLARE, 0.05) then -- искры с реки, над которой она несётся
		Fx.burst(rig:node("Tail2"), 5, { color = GOLD, color2 = FIRE, size = 2.2, life = 0.7, speed = 14, spread = 180, gravity = 14 })
		local where = fly(((t - DIVE) / (FLARE - DIVE)) ^ 1.25)
		Fx.burst(Path.frame(c.origin + where.X + 6, c.side * (where.Z + 8), math.max(0, where.Y - 16)), 4, { color = FIRE, color2 = GOLD, size = 3, life = 0.6, speed = 30, spread = 50, gravity = 70 })
	end
	if now(t, was, FLARE) then
		Sound.play("whoosh", 0.5)
		Sound.play("land", 0.7)
		Fx.shake(3)
		local at = Path.frame(c.origin + PERCH, c.side * SIDE, -2)
		dust(at, 26, 8, 62)
		Fx.burst(at, 16, { color = FIRE, color2 = GOLD, size = 2.4, life = 0.9, speed = 50, spread = 80, gravity = 30 })
		Alive.push(c.origin + PERCH, c.side * SIDE, 60, 1)
	end
	if drip(t, was, FLARE + 0.2, LEAP, 0.2) then
		dust(Path.frame(c.origin + PERCH, c.side * SIDE, -2), 10, 6, 44)
		Sound.play("whoosh", 0.6, 0.6)
	end
	if now(t, was, FLARE + 0.14) then
		Sound.voice(c.rig.id, "effort")
		Fx.burst(rig:node("Jaw") * CF(0, 0, -2 * K), 16, { color = FIRE, color2 = GOLD, size = 4, life = 0.5, speed = 46, spread = 35 })
	end
end
function scene.free(c: any)
	c.rig.anim.move = nil
end
-- Не прыжок, а скольжение: крылья раскрыты, один взмах посередине, второй перед землёй.
function scene.air(c: any, u: number)
	local anim = c.rig.anim
	local flap = 0.9 * math.cos(u * scene.fly * 13)
	local glide = hill(u, 0.35, 0.5, 0.62, 0.78)
	anim.tweak = function(o: any)
		o.spread = 1
		o.beat = flap * (1 - glide) + 0.25 * glide
		return nil
	end
end
function scene.clear(c: any)
	kit.Parent = nil
	if c.rig then
		c.rig.anim.move = nil
	end
end
function scene.land(c: any)
	c.rig.anim.tweak = nil
	local at = Path.frame(Guard.d, Guard.x, 1)
	dust(at, 30, 8, 46)
	Fx.burst(at, 18, { color = FIRE, color2 = GOLD, size = 3, life = 0.8, speed = 44, spread = 90, gravity = 40 })
	Sound.play("smash", 0.7)
	Sound.voice(c.rig.id, "roar")
	c.rig.anim.hit = -9
end

return scene
