--!strict
-- Въезд в пустыню. У дороги к храму стоят каменные звери, все в одной позе. Камера идёт вдоль ряда, и последний провожает сани головой.
-- С плеч сыплется песок, от глаз вниз бегут светящиеся трещины, каменная корка разлетается кусками и ложится у постамента, под ней Аммат. Топает по постаменту, щёлкает пастью и прыгает с него следом.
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
-- Корка и трещины: предмет, кость, середина на теле (печатает tools/sculpt/kit_arrive.py centres). Для кусков дальше: куда падает (d, x от постамента), сколько летит, как лежит.
local CRUST: { { any } } = {
	{ "arrive_crust1", "Head", V3(-0.110, 5.806, -3.122), -31, -8, 0.62, 4.6, A(0.12, 0.7, 0.25) }, -- маска скользит к камере
	{ "arrive_crust2", "Head", V3(0.330, 8.082, -2.531), 14, -12, 0.74, 5, A(1.2, 0.3, 0) },
	{ "arrive_crust3", "Neck", V3(1.035, 4.725, -2.995), 26, -9, 0.66, 3, A(0.3, 2, 1.4) },
	{ "arrive_crust4", "Neck", V3(-0.042, 5.438, -1.314), -12, 27, 0.72, 3, A(1.3, 1, 0) },
	{ "arrive_crust5", "Neck", V3(-1.142, 4.737, -2.996), -23, -15, 0.56, 3, A(0.2, 1, -1.3) },
	{ "arrive_crust6", "Chest", V3(0.031, 4.160, -1.957), -19, 3, 0.5, 2.4, A(-1.4, 0.4, 0) },
	{ "arrive_crust7", "Chest", V3(0.019, 5.355, -0.572), 21, 12, 0.7, 3.4, A(0.1, 1.2, 0) },
	{ "arrive_crust8", "Chest", V3(0.978, 2.880, -0.897), 25, 2, 0.5, 3, A(0, 0.5, 1.4) },
	{ "arrive_crust9", "Chest", V3(-1.080, 2.986, -0.905), -28, 7, 0.54, 3, A(0, 0.4, -1.5) },
	{ "arrive_crust10", "Body", V3(0.913, 3.520, 0.998), 23, 24, 0.6, 3.4, A(0.2, 0.2, 1.2) },
	{ "arrive_crust11", "Body", V3(-0.822, 3.177, 0.887), -24, 20, 0.6, 3.6, A(0, 0.9, -1.4) },
	{ "arrive_crust12", "Body", V3(0.026, 3.482, 3.251), 2, 36, 0.58, 3.4, A(1.3, 0, 0) },
	{ "arrive_crust13", "LegFL2", V3(-1.146, 1.464, -1.255), -17, -13, 0.42, 2.6, A(0, 1.9, 1.5) },
	{ "arrive_crust14", "LegFR2", V3(1.146, 1.464, -1.255), 18, -14, 0.42, 2.6, A(0, 0.8, 1.5) },
}
local CRACKS: { { any } } = {
	{ "arrive_crack_Head", "Head", V3(-0.237, 6.824, -2.464), 0.24 },
	{ "arrive_crack_Neck", "Neck", V3(0.032, 5.446, -2.446), 0.19 },
	{ "arrive_crack_Chest", "Chest", V3(0.002, 4.271, -0.843), 0.14 },
	{ "arrive_crack_Body", "Body", V3(-0.007, 2.967, 1.555), 0.1 },
	{ "arrive_crack_LegFL2", "LegFL2", V3(-1.161, 1.585, -1.192), 0.1 },
	{ "arrive_crack_LegFR2", "LegFR2", V3(1.123, 0.477, -1.539), 0.07 },
}
local FALL = 150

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

local ROW = #scene.props
for _, p in CRUST do
	table.insert(scene.props, { p[1], PERCH + p[4], SIDE + p[5], -60, 0 })
end
for _, p in CRACKS do
	table.insert(scene.props, { p[1], PERCH, SIDE, -60, 0 })
end

local function on(rig: any, bone: string, p: Vector3): CFrame
	return rig:node(bone) * CF(p * rig.scale - rig.nodes[rig.index[bone]].home)
end
-- Трещины проступают от глаз к лапам, потом куски летят по дугам, подскакивают и остаются лежать.
local function shed(c: any, t: number)
	local rig = c.rig
	for i, p in CRACKS do
		local prop = c.props[ROW + #CRUST + i]
		local lit = t >= CRACK - p[4] and t < CRACK
		if lit then
			prop:place(on(rig, p[2], p[3]))
		elseif prop.lit then
			prop:place(CF(0, -500, 0))
		end
		prop.lit = lit
	end
	if t < CRACK then
		return
	end
	c.shell = c.shell or {}
	for i, p in CRUST do
		local from = c.shell[i]
		if not from then
			from = on(rig, p[2], p[3])
			c.shell[i] = from
		end
		local T, up = p[6], p[7]
		local s = t - CRACK
		if s < T + 0.4 or not c.laid then
			local rest = Path.frame(c.origin + PERCH + p[4], c.side * (SIDE + p[5]), up - 2.6) * A(0, i * 1.7, 0) * p[8]
			local u = math.min(s / T, 1)
			local at = from.Position:Lerp(rest.Position, u) + V3(0, FALL / 2 * T * T * u * (1 - u), 0)
			local hop = if s > T then math.max(0, 1 - ((s - T) / 0.13 - 1) ^ 2) * 2.2 else 0
			local spin = (1 - u) * T * (6 + i % 4 * 2)
			local turn = from.Rotation:Lerp(rest.Rotation, ease(u * 1.1)) * A(spin * math.min(1, u * 8), 0, 0)
			c.props[ROW + i]:place(CF(at + V3(0, hop, 0)) * turn * A(0.12 * hop, 0, 0.08 * hop))
		end
	end
	c.laid = t > CRACK + 1.2
end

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
	shed(c, t)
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
	for i, p in CRACKS do
		if i < 5 and now(t, was, CRACK - p[4]) then
			Sound.play("crack", 0.6 + 0.15 * i, 0.8)
			Fx.burst(on(c.rig, p[2], p[3]), 6, { color = hex("FFF27A"), color2 = WHITE, size = 1.8, life = 0.4, speed = 24, spread = 180, gravity = 40 })
		end
	end
	for i, p in CRUST do
		if i % 3 == 1 and now(t, was, CRACK + p[6]) then
			Sound.play("land", 0.9 + 0.05 * i, 0.5)
			Fx.burst(Path.frame(c.origin + PERCH + p[4], c.side * (SIDE + p[5]), -1.6), 7, { color = SAND, color2 = WHITE, size = 4, life = 0.5, speed = 18, spread = 80, smoke = true })
		end
	end
	if now(t, was, CRACK - 0.05) then -- облако прикрывает сам миг, корка вылетает уже из него
		for _, bone in { "Head", "Chest", "Body", "LegFL2", "LegFR2", "Tail" } do
			Fx.burst(c.rig:node(bone), 12, { color = SAND, color2 = STONE, size = 8, life = 0.5, speed = 34, spread = 180, gravity = 10, smoke = true })
		end
	end
	if now(t, was, CRACK) then -- камень осыпался
		Sound.play("smash", 0.8)
		Sound.play("crack", 0.9)
		Fx.shake(3)
		for _, bone in { "Head", "Chest", "Body", "LegFL2", "LegFR2", "Tail" } do
			pour(c, bone, 7, 2.4, 40)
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
	shed(c, 99)
end
function scene.land(c: any)
	c.rig.anim.tweak = nil
	Fx.smash(Path.frame(Guard.d, Guard.x, 1), Vector3.zero)
	Fx.burst(Path.frame(Guard.d, Guard.x, 1), 30, { color = WHITE, color2 = SAND, size = 7, life = 0.8, speed = 42, smoke = true })
	Sound.play("smash", 0.6)
	Sound.voice(c.rig.id, "roar")
	c.rig.anim.hit = -9
end

return scene
