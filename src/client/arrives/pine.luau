--!strict
-- Въезд в лес. У дороги дерево-исполин с домиками, у его корней старый замшелый пень. Пень открывает глаза и вырывается из земли: это леший, он тут врос и дремал.
-- Он отряхивается, бьёт ладонями в землю, по лесу катится волна крон, она и уносит камеру обратно к саням. Леший прыгает следом.
local Animator = require(script.Parent.Parent.Animator)
local Alive = require(script.Parent.Parent.Alive)
local Path = require(script.Parent.Parent.Path)
local Fx = require(script.Parent.Parent.Fx)
local Sound = require(script.Parent.Parent.Sound)
local Guard = require(script.Parent.Parent.Guard)

local V3, CF, A = Vector3.new, CFrame.new, CFrame.Angles
local sin, clamp, max = math.sin, math.clamp, math.max
local LEAF, LIGHT, BARK = Color3.fromHex("7FB83A"), Color3.fromHex("C9E86A"), Color3.fromHex("6B4A2E")

local WAKE, RISE, LIFT, SLAM, LEAP = 1.16, 1.5, 1.82, 2.2, 2.45
local PERCH, SIDE = 122, 58
local ROOT = 8.5 -- на сколько он врос в землю: лап и пасти не видно

local function ease(u: number): number
	u = clamp(u, 0, 1)
	return u * u * (3 - 2 * u)
end
local function hill(t: number, a: number, b: number, c: number, d: number): number
	return ease((t - a) / (b - a)) * (1 - ease((t - c) / (d - c)))
end

local scene: any = {
	big = "pine_big", spot = { 196, 108, -6, -0.7 },
	perch = { PERCH, SIDE },
	time = 3.8, back = 2.8, leap = LEAP, fly = 1.35, wake = WAKE, travel = 132,
	-- время | камера d, x, y | взгляд d, x, y | угол
	keys = {
		{ 0, -20, 0, 17, 120, 10, 14, 64 },
		{ 0.45, 34, -8, 27, 176, 70, 38, 60 },
		{ 0.85, 78, -20, 35, 162, 84, 35, 57 },
		{ 1.2, 92, -20, 20, PERCH + 3, SIDE - 1, 12, 43 }, -- глаза открылись: лицом во весь кадр
		{ 1.5, 93, -20, 18, PERCH + 2, SIDE - 1, 13, 43 },
		{ 1.9, 90, -28, 16, PERCH + 2, SIDE - 5, 16, 48 },
		{ 2.3, 88, -31, 16, PERCH + 1, SIDE - 7, 14, 52 },
		{ 2.8, 86, -28, 17, PERCH, SIDE - 8, 14, 56 },
		{ 3.8, 84, -8, 21, PERCH + 40, 20, 8, 64 },
	},
}

-- Светящиеся части, кроме глаз: глазами моргает сам Beast.
local function glow(rig: any): { BasePart }
	local out = {}
	for _, p in rig.model:GetDescendants() do
		if p:IsA("BasePart") and string.find(p.Name, "Glow") and not table.find(rig.anim.b.eyes, p) then
			table.insert(out, p)
		end
	end
	return out
end

function scene.pose(c: any, t: number, dt: number)
	local rig = c.rig
	local anim = rig.anim
	local side = c.side
	local up = ease((t - WAKE) / 0.4) -- проснулся
	local rear = hill(t, RISE, LIFT + 0.1, SLAM - 0.22, SLAM + 0.02)
	local hit = t - SLAM
	local down = if hit > 0 then ease(hit / 0.12) else 0
	local gather = ease((t - LEAP + 0.27) / 0.29)
	local shake = hill(t, WAKE + 0.05, WAKE + 0.15, LIFT - 0.1, LIFT + 0.1)
	local yaw = side * (2.05 - 0.25 * up)
	c.clock = (c.clock or 0) + dt
	c.guise(rig, t < WAKE)
	local deep = ROOT * (1 - ease((t - WAKE + 0.03) / 0.3))
	-- Спит: ствол осел на корни, голова на груди, руки лежат перед собой. Во сне дышит.
	local doze = 1 - up
	anim.crouch = 0
	anim.tweak = function(o: any, foot: any)
		o.lift += -0.15 * doze - 0.05 * down * (1 - gather) - 0.1 * gather + 0.05 * rear
		o.pitch += -0.1 * doze + 0.3 * rear - 0.24 * down * (1 - 0.5 * gather)
		o.neck += -0.3 * doze + 0.15 * rear
		o.head += -0.15 * doze + 0.1 * rear + 0.1 * down
		o.jaw += 0.3 * doze - 0.5 * rear - 0.45 * down * (1 - gather)
		o.chest += 0.15 * rear - 0.12 * down
		o.tilt += 0.2 * sin(t * 31) * shake
		o.chestY += 0.12 * sin(t * 31 - 0.8) * shake
		o.blink = t < WAKE
		return nil
	end
	-- Ладони: лежат у корней, взлетают над короной, бьют в землю.
	local x, d = c.x, c.d
	local at = Path.frame(d, x, -2.6 - deep) * A(0, yaw, 0)
	local K = rig.scale
	local hands: any = {}
	for i = -1, 1, 2 do
		local rest = V3(i * 9 * K, 1.9 * K, -8.5 * K)
		local high = V3(i * 11 * K, 23 * K, -4 * K)
		local floor = V3(i * 6.5 * K, 1.9 * K, -11.5 * K)
		local p = rest:Lerp(high, ease((t - RISE) / (LIFT + 0.12 - RISE)))
		local fall = clamp((t - SLAM + 0.24) / 0.24, 0, 1) ^ 1.6
		p = p:Lerp(floor, fall)
		local flat = A(0.9 * rear, 0, 0)
		hands[i] = { at = at * CF(p) * flat, k = 1, fist = 0.35 * doze }
	end
	anim.clasp = hands
	-- Смола в трещинах спящего не светится: издали это просто пень.
	c.glow = c.glow or glow(rig)
	local dim = if t < WAKE then 1 else 1 - ease((t - WAKE - 0.05) / 0.3)
	if c.dim ~= dim then
		c.dim = dim
		for _, p in c.glow do
			p.Transparency = dim
		end
	end
	anim.extra = {
		BrowL = { 0, 0, -0.35 * up }, BrowR = { 0, 0, 0.35 * up },
		CrownA = { 0.12 * sin(t * 31 - 1.4) * shake, 0, 0 }, CrownBL = { 0, 0, 0.2 * sin(t * 31 - 1.2) * shake }, CrownBR = { 0, 0, 0.2 * sin(t * 31 - 1.2) * shake },
	}
	anim.road, anim.sunk, anim.tau = x, 2.6, nil -- земля для лап уходит вниз вместе с ним
	c.yaw, c.up = yaw, -2.6
	Animator.step(rig, dt, at, "idle", 0)
end

local function now(t: number, was: number, a: number): boolean
	return was < a and t >= a
end
function scene.touch(c: any, t: number, was: number, s: any)
	local rig = c.rig
	local K = rig.scale
	if now(t, was, 0.6) then -- корона спящего шевельнулась: лист упал
		Fx.burst(rig:node("Head") * CF(0, 7 * K, 0), 5, { color = LEAF, color2 = LIGHT, size = 1.3, life = 1.4, speed = 8, spread = 90, gravity = 12 })
	end
	if now(t, was, WAKE) then
		for i = -1, 1 do
			Fx.burst(Path.frame(c.d, c.x, -1) * A(0, c.yaw, 0) * CF(i * 9 * K, 0, -7 * K), 9, { color = Color3.fromHex("8A6A45"), color2 = LEAF, size = 5, life = 0.7, speed = 34, spread = 60, gravity = 30, smoke = true })
		end
		Alive.chips(Path.frame(c.d, c.x, 0) * A(0, c.yaw, 0) * CF(0, 1, -9 * K), Vector3.zero, 8)
		Sound.play("creak", 0.7)
	end
	if now(t, was, WAKE + 0.12) then
		Fx.burst(rig:node("Head") * CF(0, 7 * K, 0), 20, { color = LEAF, color2 = LIGHT, size = 1.6, life = 1.3, speed = 22, spread = 90, gravity = 22 })
		Sound.play("vine", 0.8)
	end
	if now(t, was, LIFT) then
		Sound.play("roar", 0.8)
	end
	if now(t, was, SLAM) then
		Sound.play("smash", 0.55)
		Sound.play("timber", 0.8)
		Fx.shake(5)
		c.wave = 0
		for i = -1, 1, 2 do
			Fx.burst(Path.frame(c.d, c.x, -1) * A(0, c.yaw, 0) * CF(i * 6.5 * K, 0, -11.5 * K), 14, { color = Color3.new(1, 1, 1), color2 = LEAF, size = 5, life = 0.6, speed = 40, spread = 75, smoke = true })
		end
		Alive.chips(Path.frame(c.d, c.x, 0) * A(0, c.yaw, 0) * CF(0, 1, -10 * K), Vector3.zero, 8)
	end
	if t >= LEAP and was < LEAP then
		Fx.burst(Path.frame(c.d, c.x, -1), 14, { color = Color3.new(1, 1, 1), color2 = BARK, size = 5, life = 0.7, speed = 30, spread = 80, smoke = true })
		Sound.play("land", 0.6)
	end
	-- Волна крон: от удара в обе стороны вдоль дороги, быстрее саней.
	if c.wave and t - SLAM < 1.1 then
		local far = (t - SLAM) * 260
		for i = -1, 1, 2 do
			Alive.push(c.d + i * far, c.x * 0.8, 60, 4 * max(0, 1 - (t - SLAM) / 1.1))
			Alive.push(c.d + i * far, -c.x * 0.8, 60, 3.4 * max(0, 1 - (t - SLAM) / 1.1))
		end
	end
end
-- Ладони отрываются от земли не сразу: толкнулся ими и только потом летит как все.
function scene.air(c: any, u: number, at: CFrame)
	local k = 1 - ease(u / 0.5)
	local hands: any = {}
	for i = -1, 1, 2 do
		hands[i] = { at = at * CF(i * 6.5 * c.rig.scale, 1.9 * c.rig.scale, -11.5 * c.rig.scale), k = k, fist = 0 }
	end
	c.rig.anim.clasp = if k > 0 then hands else nil
end
function scene.free(c: any)
	c.guise(c.rig, false)
	for _, p in c.glow or {} do
		p.Transparency = 0
	end
end
function scene.land(c: any)
	c.rig.anim.tweak = nil
	Fx.smash(Path.frame(Guard.d, Guard.x, 1), Vector3.zero)
	Fx.burst(Path.frame(Guard.d, Guard.x, 1), 30, { color = Color3.new(1, 1, 1), color2 = LEAF, size = 7, life = 0.8, speed = 42, smoke = true })
	Sound.play("smash", 0.6)
	Sound.play("roar")
	c.rig.anim.hit = -9
end

return scene
