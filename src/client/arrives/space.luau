--!strict
-- Въезд в космос. Тяжести нет: камера отрывается от саней и медленно переворачивается, дорога оказывается над головой. Вокруг плывут астероиды, за ними кит с планетой в рёбрах.
-- Один из камней открывает глаза и разворачивается: это тараск, он висит вниз головой. Барахтается, видит сани, отталкивается от соседней глыбы, и та улетает бить остальные. Пока он падает на дорогу, мир встаёт на место.
local Animator = require(script.Parent.Parent.Animator)
local Path = require(script.Parent.Parent.Path)
local Fx = require(script.Parent.Parent.Fx)
local Make = require(script.Parent.Parent.Make)
local Rig = require(script.Parent.Parent.Rig)
local Sound = require(script.Parent.Parent.Sound)
local Guard = require(script.Parent.Parent.Guard)
local Stage = require(script.Parent.Stage)

local V3, CF, A = Vector3.new, CFrame.new, CFrame.Angles
local sin, cos, pi = math.sin, math.cos, math.pi
local hex = Color3.fromHex
local ease, hill, now = Stage.ease, Stage.hill, Stage.now
local WHITE, VOID, STAR, DUST = Color3.new(1, 1, 1), hex("B43DFF"), hex("7DF3FF"), hex("9786CC")

local WAKE, OPEN, SEE, GRIP, LEAP = 1.02, 1.16, 1.72, 2.06, 2.42
local PERCH, SIDE, HIGH = 74, 72, 44 -- где висит, HIGH: низ тела, если бы он стоял прямо
local FACE = 2.42 -- к камере
local MID = 8 -- середина тела в мерках модели

-- Камни: модель, где (d, высота, x), как крутится. Первый: от него он отталкивается.
local ROCKS: { { any } } = {
	{ "arrive_rock1", V3(82, 101, 80), V3(0.12, 0.2, 0.05) },
	{ "arrive_rock2", V3(116, 26, 124), V3(0.5, 0.3, 0.2) },
	{ "arrive_rock3", V3(46, 92, 76), V3(-0.4, 0.6, 0.3) },
	{ "arrive_rock1", V3(136, 74, 150), V3(0.2, -0.24, 0.1) },
	{ "arrive_rock2", V3(150, 30, 66), V3(-0.3, 0.42, -0.2) },
	{ "arrive_rock3", V3(66, 18, 100), V3(0.6, -0.4, 0.2) },
	{ "arrive_rock2", V3(128, 104, 60), V3(0.32, 0.36, -0.3) },
}
-- Глыба после толчка летит в этот камень, они разлетаются.
local HIT, KNOCK = 7, 0.42

-- Свет на морду: ночью вниз головой её не разглядеть.
local lamp = Make.part(V3(0.1, 0.1, 0.1), CF(0, -500, 0), hex("D9C8FF"), nil :: any)
lamp.Name, lamp.Transparency = "ArriveLamp", 1
local bulb = Instance.new("PointLight")
bulb.Color, bulb.Range, bulb.Brightness, bulb.Shadows = hex("D9C8FF"), 60, 0, false
bulb.Parent = lamp

local scene: any = {
	big = "space_big", spot = { 258, 145, -5, -0.6 }, props = {},
	perch = { PERCH, SIDE },
	time = 3.8, back = 2.8, leap = LEAP, fly = 1.3, arc = 6, wake = WAKE, travel = 66, ahead = true, least = 0.03, brake = 0.25, -- сани почти замирают: время здесь тоже плывёт
	keys = {
		{ 0, -20, 0, 17, 120, 10, 14, 64 },
		{ 0.4, -14, -1, 27, 122, 44, 34, 63 },
		{ 0.8, 0, 6, 46, 112, 62, 58, 60 },
		{ 1.15, 10, 10, 57, 92, 66, 60, 54 },
		{ 1.55, 17, 13, 61, 90, 68, 57, 50 },
		{ 1.95, 17, 11, 61, 90, 68, 58, 52 },
		{ 2.4, 10, 2, 52, PERCH + 6, SIDE - 6, 62, 60 },
		{ 2.8, 4, -15, 32, PERCH - 2, SIDE - 28, 34, 66 },
		{ 3.8, 16, -10, 20, 105, 13, 9, 66 },
	},
}
for i, r in ROCKS do
	table.insert(scene.props, { r[1], r[2].X, r[2].Z, r[2].Y, i })
end

-- Полный оборот, посередине подольше: там дорога сверху, а он в кадре стоит прямо.
function scene.roll(t: number): number
	return pi * ease((t - 0.05) / 1.25) + pi * ease((t - 1.72) / 1.3)
end

local function rocks(c: any, t: number)
	local s = t - LEAP
	for i, r in ROCKS do
		local prop = c.props[i]
		local p, w = r[2], r[3]
		local at = p + V3(sin(t * 0.9 + i), sin(t * 1.1 + 2 * i), cos(t * 0.8 + i)) * 1.4
		local turn = t
		if i == 1 and s > 0 then
			local hit = ROCKS[HIT][2]
			local way = (hit - p) * 0.8
			local k = math.min(s, KNOCK) / KNOCK
			at += way * k + (if s > KNOCK then V3(30, 26, 10) * (s - KNOCK) else Vector3.zero)
			turn += s * 7
		elseif i == HIT and s > KNOCK then
			at += V3(70, 6, -46) * (s - KNOCK)
			turn -= (s - KNOCK) * 9
		end
		prop:place(Path.frame(c.origin + at.X, c.side * at.Z, at.Y) * A(i + w.X * turn, 2 * i + w.Y * turn, w.Z * turn))
	end
end

local function legs(e: any, k: number, x: number, z: number, y: number)
	-- Лапа парами: x бедро вперёд, z сгиб, y в стороны.
	for _, l in { "LegF", "LegM", "LegB" } do
		for s = -1, 1, 2 do
			local own = l .. (if s < 0 then "L" else "R")
			local bend = if l == "LegB" then -1 else 1
			local lead = if l == "LegF" then 1.2 elseif l == "LegM" then 0.2 else 0.9
			e[own .. "1"] = { lead * k + x, 0, y * s }
			e[own .. "2"] = { bend * (1.3 * k + z), 0, 0 }
		end
	end
end

function scene.pose(c: any, t: number, dt: number)
	local rig = c.rig
	local anim = rig.anim
	local ball = 1 - ease((t - OPEN) / 0.26)
	local burst = hill(t, OPEN + 0.06, OPEN + 0.24, OPEN + 0.3, OPEN + 0.6) -- раскрылся весь, лапы в стороны
	local swim = hill(t, OPEN + 0.26, OPEN + 0.42, GRIP - 0.12, GRIP + 0.02)
	local seen = hill(t, SEE, SEE + 0.12, LEAP - 0.12, LEAP)
	local jolt = hill(t, SEE, SEE + 0.07, SEE + 0.1, SEE + 0.24)
	local grip = ease((t - GRIP) / 0.24)
	local kick = ease((t - LEAP + 0.06) / 0.06)
	local w = t * 15
	c.guise(rig, t < OPEN + 0.04)
	-- Смотрит в камеру, а увидев сани, косится на них: они у него над головой.
	local eye = Path.frame(c.origin + 17, c.side * 12, 61).Position
	if anim.gaze then
		anim.gaze.at = eye:Lerp(anim.gaze.at, 0.3 * seen)
	end
	lamp.Parent = if c.camera then Rig.root else nil
	bulb.Brightness = 5 * ease((t - WAKE + 0.25) / 0.4)
	local heart = rig:node("Chest").Position
	lamp.Position = heart + (eye - heart).Unit * 24 - V3(0, 14, 0) -- камера перевёрнута, для неё это сверху
	Stage.dim(c, 1 - ease((t - OPEN - 0.04) / 0.1))
	anim.crouch, anim.clasp = 0, nil
	anim.tweak = function(o: any)
		o.blink = t < WAKE
		o.ears += 0.5 * jolt - 0.4 * burst
		o.jaw -= 0.75 * burst + 0.35 * swim + 0.6 * jolt
		o.look += 0.3 * sin((t - OPEN) * 11) * swim * (1 - seen)
		return nil
	end
	local e: any = {}
	legs(e, ball + 0.55 * grip * (1 - kick), -0.25 * kick, 0, 0.55 * burst)
	-- Плывёт на месте: лапы бегут волной, толку никакого.
	for i, l in { "LegF", "LegM", "LegB" } do
		for s = -1, 1, 2 do
			local own = l .. (if s < 0 then "L" else "R")
			local q = w + i * 2.1 + (if s < 0 then pi else 0)
			e[own .. "1"][1] += 0.55 * sin(q) * swim
			e[own .. "2"][1] += (if l == "LegB" then -1 else 1) * (0.35 + 0.35 * cos(q)) * swim
		end
	end
	e.Chest = { -0.5 * ball + 0.12 * burst, 0, 0.08 * sin(w * 0.5) * swim }
	e.Neck = { -1.15 * ball + 0.1 * burst + 0.12 * jolt, 0, 0 }
	e.Head = { -1.1 * ball + 0.1 * jolt, 0.18 * sin(w * 0.5 + 1) * swim * (1 - seen), 0.25 * jolt }
	e.Jaw = { 0.2 * ball, 0, 0 }
	e.ManeL, e.ManeR = { 0, 0, -0.5 * burst + 0.3 * ball }, { 0, 0, 0.5 * burst - 0.3 * ball }
	for i, name in { "Tail", "Tail2", "Tail3", "Tail4" } do
		e[name] = { (({ -0.9, -0.8, -0.7, -0.5 }) :: any)[i] * ball + 0.25 * burst, 0.24 * sin(w * 0.5 - i * 0.9) * (1 - ball), 0 }
	end
	e.Sun = { 0, (t - OPEN) * 5 * (1 - ball), 0 }
	anim.extra = e
	-- Висит вниз головой. Спящий медленно кувыркается, к пробуждению приходит ровно.
	local tumble = (1 - ease(t / (WAKE + 0.1))) * 0.9
	local float = V3(1.6 * sin(t * 1.3), 1.8 * sin(t * 1.9 + 1), 0)
	c.yaw = c.side * FACE
	c.d, c.x, c.up = c.origin + PERCH, c.side * SIDE, HIGH
	local mid = MID * rig.scale
	local rise = 9 * grip * (1 - kick) -- подтянулся лапами к глыбе
	anim.road, anim.sunk = c.x, 2.6
	anim.tau, anim.floor, anim.up, anim.vault, anim.fall = 0.5, 0, 40, false, nil
	local at = Path.frame(c.d, c.x, c.up) * A(0, c.yaw, 0) * CF(float * (1 - grip) + V3(0, mid + rise, 0))
	Animator.step(rig, dt, at * A(tumble + 0.16 * sin(t * 2.2) * swim + 0.12 * burst, tumble * 0.7, pi + tumble * 0.6 + 0.1 * sin(t * 3) * swim) * CF(0, -mid, 0), "air", 0)
	rocks(c, t)
end

function scene.touch(c: any, t: number, was: number)
	local rig = c.rig
	if t >= LEAP then
		rocks(c, t)
	end
	if now(t, was, 0.25) then
		Sound.play("whoosh", 0.4, 0.5)
	end
	if now(t, was, WAKE) then
		Sound.play("bong", 0.6, 0.7)
	end
	if now(t, was, OPEN) then -- каменная пыль повисла вокруг и никуда не падает
		Sound.play("crack", 0.7)
		Sound.play("sparkle", 0.7)
		local at = CF((rig:node("Body") * CF(0, 0, 0)).Position)
		Fx.burst(at, 30, { color = DUST, color2 = VOID, size = 2.6, life = 1.4, speed = 34, spread = 180, gravity = 0 })
		Fx.burst(at, 14, { color = STAR, color2 = WHITE, size = 2.4, life = 1.2, speed = 26, spread = 180, gravity = 0 })
	end
	if now(t, was, OPEN + 0.3) then
		Sound.play("vine", 1.2, 0.5)
	end
	if now(t, was, SEE) then
		Sound.play("bong", 1.5)
	end
	if now(t, was, GRIP + 0.2) then
		Sound.play("land", 0.7)
	end
	if now(t, was, LEAP) then
		Sound.play("smash", 0.6)
		Sound.play("roar", 1.1)
		Fx.shake(2)
		local p = ROCKS[1][2]
		Fx.burst(Path.frame(c.origin + p.X - 4, c.side * (p.Z - 5), p.Y - 14), 26, { color = DUST, color2 = STAR, size = 3.4, life = 1, speed = 44, spread = 180, gravity = 0 })
	end
	if now(t, was, LEAP + KNOCK) then
		Sound.play("crack", 0.6)
		local p = ROCKS[HIT][2]
		Fx.burst(Path.frame(c.origin + p.X, c.side * p.Z, p.Y), 22, { color = DUST, color2 = WHITE, size = 3, life = 1, speed = 40, spread = 180, gravity = 0 })
	end
end
function scene.free(c: any)
	c.guise(c.rig, false)
	Stage.dim(c, 0)
end
function scene.clear(_c: any)
	lamp.Parent = nil
end
-- Падает и переворачивается на лапы, как кошка.
function scene.turn(c: any, u: number): CFrame
	local mid = MID * c.rig.scale
	return CF(0, mid, 0) * A(-0.5 * hill(u, 0, 0.25, 0.4, 0.8), 0, pi * (1 - ease((u - 0.04) / 0.62))) * CF(0, -mid, 0)
end
function scene.air(c: any, u: number)
	local e: any = {}
	local long = hill(u, 0, 0.1, 0.2, 0.45)
	local tuck = hill(u, 0.2, 0.42, 0.5, 0.72)
	local reach = hill(u, 0.6, 0.8, 0.95, 1)
	legs(e, 0.6 * tuck, -0.35 * long + 0.2 * reach, 0, 0.4 * reach)
	e.Neck = { 0.25 * long - 0.4 * tuck + 0.3 * reach, 0, 0 }
	e.Jaw = { -0.7 * long - 0.7 * reach, 0, 0 }
	e.ManeL, e.ManeR = { 0, 0, -0.4 * reach }, { 0, 0, 0.4 * reach }
	for i, name in { "Tail", "Tail2", "Tail3" } do
		e[name] = { 0.3 * long - 0.4 * tuck, 0.2 * sin(u * 20 - i), 0 }
	end
	e.Sun = { 0, u * 6, 0 }
	c.rig.anim.extra = e
	bulb.Brightness = 5 * (1 - u)
end
function scene.land(c: any)
	lamp.Parent = nil
	c.rig.anim.tweak, c.rig.anim.extra = nil, nil
	local at = Path.frame(Guard.d, Guard.x, 1)
	Fx.smash(at, Vector3.zero)
	Fx.burst(at, 30, { color = VOID, color2 = STAR, size = 5, life = 0.9, speed = 46, spread = 90, gravity = 0 })
	Fx.burst(at, 16, { color = DUST, color2 = WHITE, size = 7, life = 0.7, speed = 36, spread = 90, smoke = true })
	Fx.shake(4)
	Sound.play("smash", 0.5)
	Sound.play("roar")
	c.rig.anim.hit = -9
end

return scene
