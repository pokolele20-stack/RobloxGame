--!strict
-- Въезд в пустыню. У дороги к храму стоят каменные звери, все в одной позе. Камера идёт вдоль ряда, и последний провожает сани головой.
-- С плеч сыплется песок, камень трескается, под ним Аммат. Топает по постаменту, щёлкает пастью и прыгает с него следом.
local Animator = require(script.Parent.Parent.Animator)
local Alive = require(script.Parent.Parent.Alive)
local Path = require(script.Parent.Parent.Path)
local Fx = require(script.Parent.Parent.Fx)
local Sound = require(script.Parent.Parent.Sound)
local Guard = require(script.Parent.Parent.Guard)
local Stage = require(script.Parent.Stage)

local V3, CF, A = Vector3.new, CFrame.new, CFrame.Angles
local sin, pi = math.sin, math.pi
local hex = Color3.fromHex
local ease, hill, now = Stage.ease, Stage.hill, Stage.now
local WHITE, SAND, STONE = Color3.new(1, 1, 1), hex("FFE1A0"), hex("E0A35C")

local WAKE, CRACK, STOMP, SNAP, LEAP = 1.12, 1.66, 1.98, 2.13, 2.5
local PERCH, SIDE = 152, 58
local TOP = 3.4 -- верх постамента

local scene: any = {
	big = "desert_big", spot = { 316, 118, -5, 0.2 },
	-- Аллея: справа ряд, где он последний, слева такой же.
	props = {
		{ "arrive_statue", 52, SIDE, -2.6, pi / 2 }, { "arrive_statue", 102, SIDE, -2.6, pi / 2 }, { "arrive_plinth", PERCH, SIDE, -2.6, pi / 2 },
		{ "arrive_statue", 102, -SIDE, -2.6, -pi / 2 }, { "arrive_statue", PERCH, -SIDE, -2.6, -pi / 2 },
	},
	perch = { PERCH, SIDE },
	time = 3.8, back = 2.8, leap = LEAP, fly = 1.3, wake = WAKE + 0.06, travel = 132,
	keys = {
		{ 0, -20, 0, 17, 120, 10, 14, 64 },
		{ 0.4, 10, -7, 19, 118, 30, 24, 63 },
		{ 0.8, 58, -15, 15, 156, 54, 30, 58 },
		{ 1.15, 98, -19, 17, PERCH + 4, SIDE - 2, 29, 45 },
		{ 1.5, 112, -20, 21, PERCH + 1, SIDE - 5, 30, 35 }, -- голова поворачивается за санями
		{ 1.95, 113, -23, 23, PERCH, SIDE - 6, 27, 37 },
		{ 2.4, 110, -26, 21, PERCH - 3, SIDE - 9, 24, 47 },
		{ 2.8, 105, -25, 20, PERCH - 3, SIDE - 14, 19, 56 },
		{ 3.8, 84, -8, 21, PERCH + 30, 20, 8, 64 },
	},
}

function scene.pose(c: any, t: number, dt: number)
	local rig = c.rig
	local anim = rig.anim
	local live = ease((t - CRACK) / 0.2)
	local wag = hill(t, CRACK - 0.02, CRACK + 0.06, STOMP - 0.14, STOMP - 0.02)
	local paw = hill(t, CRACK + 0.04, STOMP - 0.09, STOMP - 0.07, STOMP)
	local hit = if t > STOMP then math.exp(-(t - STOMP) * 9) else 0
	local gather = ease((t - LEAP + 0.24) / 0.24)
	-- Пасть: распахнул и щёлкнул, два раза.
	local gape = hill(t, STOMP - 0.05, SNAP - 0.05, SNAP - 0.03, SNAP + 0.03) + hill(t, SNAP + 0.05, SNAP + 0.14, SNAP + 0.16, SNAP + 0.22)
	c.guise(rig, t < CRACK)
	local q = t * 30
	anim.crouch = 0
	anim.tweak = function(o: any, foot: any)
		o.lift += -0.12 * gather - 0.05 * hit + 0.02 * paw
		o.pitch += 0.1 * paw - 0.1 * hit - 0.1 * gather
		o.neck += 0.12 * paw - 0.16 * hit
		o.jaw += 0.14 * (1 - live) - 0.8 * gape
		o.head += 0.16 * gape
		o.tilt += 0.24 * sin(q) * wag
		o.chestY += 0.12 * sin(q - 0.9) * wag
		o.roll += 0.06 * sin(q - 1.6) * wag
		o.tail -= 0.2 * gather
		o.blink = t < WAKE
		local f = foot.LegFR
		if f then
			f[1], f[2], f[3] = f[1] + 0.7 * paw, f[2] - 0.3 * paw, f[3] + 0.5 * paw
		end
		return nil
	end
	anim.extra = {
		ManeL = { 0, 0, 0.25 * sin(q - 1.2) * wag }, ManeR = { 0, 0, 0.25 * sin(q - 1.2) * wag }, Crown = { 0.14 * sin(q - 1.6) * wag - 0.12 * hit, 0, 0 },
		Tail2 = { 0, 0.22 * sin(q - 2.4) * wag, 0 }, Tail3 = { 0, 0.26 * sin(q - 3.2) * wag, 0 },
	}
	Stage.dim(c, 1 - live)
	anim.clasp = nil
	anim.road, anim.sunk, anim.tau = c.x, 2.6, nil -- земля для лап это верх постамента
	c.yaw, c.up = c.side * pi / 2, TOP
	-- Камень не дышит: пока спит, время для него стоит.
	Animator.step(rig, if t < WAKE then 0 else dt, Path.frame(c.d, c.x, TOP) * A(0, c.yaw, 0), "idle", 0)
end

local function pour(c: any, bone: string, count: number, size: number, speed: number)
	local K = c.rig.scale
	Fx.burst(c.rig:node(bone) * CF(0, K, 0), count, { color = SAND, color2 = STONE, size = size, life = 0.9, speed = speed, spread = 60, gravity = 70 })
end
function scene.touch(c: any, t: number, was: number)
	local K = c.rig.scale
	if now(t, was, WAKE) then
		Sound.play("creak", 0.5)
	end
	if Stage.drip(t, was, WAKE, CRACK, 0.09) then
		for i, bone in { "Crown", "ManeL", "ManeR", "Jaw" } do
			pour(c, bone, 3, 1.3, 7)
		end
	end
	if now(t, was, WAKE + 0.28) then
		Sound.play("crack", 0.7, 0.7)
	end
	if now(t, was, CRACK) then -- камень осыпался
		Sound.play("smash", 0.8)
		Sound.play("crack", 0.9)
		for _, bone in { "Head", "Chest", "Body", "Tail" } do
			local at = c.rig:node(bone)
			Fx.burst(at, 14, { color = SAND, color2 = STONE, size = 4.6, life = 0.8, speed = 40, spread = 180, gravity = 30, smoke = true })
			pour(c, bone, 9, 2.2, 34)
		end
		Alive.chips(c.rig:node("Chest"), Vector3.zero, 14)
	end
	if Stage.drip(t, was, CRACK + 0.06, STOMP - 0.05, 0.08) then
		pour(c, "ManeL", 5, 1.7, 40)
		pour(c, "ManeR", 5, 1.7, 40)
	end
	if now(t, was, STOMP) then
		Sound.play("smash", 0.6)
		Fx.shake(4)
		local at = Path.frame(c.d, c.x, TOP) * A(0, c.yaw, 0) * CF(1.6 * K, 0, -3 * K)
		Fx.burst(at, 18, { color = SAND, color2 = WHITE, size = 4.5, life = 0.6, speed = 38, spread = 75, smoke = true })
		Alive.chips(at, Vector3.zero, 8)
	end
	for i = 0, 1 do
		if now(t, was, SNAP + 0.19 * i) then
			Sound.play("chomp", 1.1 - 0.2 * i)
			Sound.play("snap", 0.8)
		end
	end
	if now(t, was, LEAP) then
		Fx.burst(Path.frame(c.d, c.x, TOP), 18, { color = SAND, color2 = WHITE, size = 5, life = 0.7, speed = 34, spread = 80, smoke = true })
		Alive.chips(Path.frame(c.d, c.x, TOP), Vector3.zero, 8)
		Sound.play("land", 0.6)
	end
end
function scene.free(c: any)
	c.guise(c.rig, false)
	Stage.dim(c, 0)
end
function scene.land(c: any)
	c.rig.anim.tweak = nil
	Fx.smash(Path.frame(Guard.d, Guard.x, 1), Vector3.zero)
	Fx.burst(Path.frame(Guard.d, Guard.x, 1), 30, { color = WHITE, color2 = SAND, size = 7, life = 0.8, speed = 42, smoke = true })
	Sound.play("smash", 0.6)
	Sound.play("roar")
	c.rig.anim.hit = -9
end

return scene
