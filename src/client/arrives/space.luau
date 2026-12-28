--!strict
-- Въезд в космос. Тяжести нет: камера отрывается от саней и медленно переворачивается, дорога оказывается над головой. Вокруг плывут астероиды, за ними кит с планетой в рёбрах.
-- Один из камней открывает глаза и разворачивается: это тараск, он висит вниз головой. Барахтается, озирается, видит сани, отталкивается от соседней глыбы, и та улетает бить остальные.
-- Он падает к дороге, мир встаёт на место, и с ударом возвращается тяжесть: камни сыплются рядом и скачут. Прыгает за санями уже с земли.
local Workspace = game:GetService("Workspace")
local Alive = require(script.Parent.Parent.Alive)
local Animator = require(script.Parent.Parent.Animator)
local Path = require(script.Parent.Parent.Path)
local Fx = require(script.Parent.Parent.Fx)
local Make = require(script.Parent.Parent.Make)
local Rig = require(script.Parent.Parent.Rig)
local Sound = require(script.Parent.Parent.Sound)
local Guard = require(script.Parent.Parent.Guard)
local Stage = require(script.Parent.Stage)

local V3, CF, A = Vector3.new, CFrame.new, CFrame.Angles
local sin, cos, exp, pi = math.sin, math.cos, math.exp, math.pi
local hex = Color3.fromHex
local ease, hill, now, drip = Stage.ease, Stage.hill, Stage.now, Stage.drip
local WHITE, VOID, STAR, DUST = Color3.new(1, 1, 1), hex("B43DFF"), hex("7DF3FF"), hex("9786CC")

local WAKE, OPEN, SEE, GRIP, KICK, HIT, LEAP = 1.02, 1.14, 1.74, 1.93, 2.18, 2.72, 3.08
local PERCH, SIDE, HIGH = 74, 72, 44 -- где висит, HIGH: низ тела, если бы он стоял прямо
local LAND = V3(86, -2.6, 52) -- куда падает: на фоне планеты в рёбрах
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
local STRUCK, KNOCK = 7, 0.42
-- Эти сыплются следом за ним: номер, куда, когда ударится, куда отскочит.
local FALLS: { [number]: { any } } = { [3] = { V3(116, 3, 54), 2.76, V3(13, 0, 6) }, [5] = { V3(108, 4, 78), 2.8, V3(8, 0, 13) }, [6] = { V3(70, 3, 74), 2.84, V3(-6, 0, 15) } }

-- Свет на морду: ночью вниз головой её не разглядеть.
-- Вторая лампа сзади: светлый край по гриве и шипам, иначе тёмный на тёмном небе.
local function light(name: string, color: string, range: number): (BasePart, PointLight)
	local part = Make.part(V3(0.1, 0.1, 0.1), CF(0, -500, 0), hex(color), nil :: any)
	part.Name, part.Transparency = name, 1
	local bulb = Instance.new("PointLight")
	bulb.Color, bulb.Range, bulb.Brightness, bulb.Shadows = hex(color), range, 0, false
	bulb.Parent = part
	return part, bulb
end
local lamp, bulb = light("ArriveLamp", "D9C8FF", 60)
local back, edge = light("ArriveRim", "A6E8FF", 60)
-- Свет держится за зверем: спереди сверху от камеры и сзади навстречу ей.
local function shine(c: any, front: number, rim: number, over: number)
	local root = if c.camera then Rig.root else nil
	lamp.Parent, back.Parent = root, root
	bulb.Brightness, edge.Brightness = front, rim
	if not root then
		return
	end
	local heart, cam = c.rig:node("Chest").Position, Workspace.CurrentCamera.CFrame
	local way = (cam.Position - heart).Unit
	lamp.Position = heart + way * 24 + V3(0, over, 0)
	back.Position = heart - way * 20 + cam.UpVector * 15
end

local scene: any = {
	big = "space_big", spot = { 258, 145, -5, -0.6 }, props = {},
	perch = { PERCH, SIDE },
	time = 4, back = 3.1, leap = LEAP, fly = 0.92, arc = 13, wake = WAKE, travel = 60, ahead = true, least = 0.03, brake = 0.25, -- сани почти замирают: время здесь тоже плывёт
	keys = {
		{ 0, -20, 0, 17, 120, 10, 14, 64 },
		{ 0.4, -14, -1, 27, 122, 44, 34, 63 },
		{ 0.8, 0, 6, 46, 112, 62, 58, 60 },
		{ 1.15, 10, 10, 57, 92, 66, 60, 54 },
		{ 1.55, 17, 13, 61, 90, 68, 57, 50 },
		{ 1.9, 17, 11, 61, 90, 68, 58, 52 },
		{ 2.18, 13, 3, 55, 84, 62, 54, 58 },
		{ 2.48, 7, -9, 39, 86, 54, 31, 62 }, -- падает вместе с ним
		{ 2.76, 3, -15, 29, LAND.X + 4, LAND.Z - 5, 13, 60 }, -- лапы, удар и камни целиком
		{ 3.1, 5, -15, 25, LAND.X + 2, LAND.Z - 9, 13, 60 },
		{ 4, 16, -10, 20, 105, 13, 9, 66 },
	},
}
for i, r in ROCKS do
	table.insert(scene.props, { r[1], r[2].X, r[2].Z, r[2].Y, i })
end
table.insert(scene.props, { "arrive_crater", LAND.X, LAND.Z, -500, 0 })

-- Полный оборот, посередине подольше: там дорога сверху, а он в кадре стоит прямо.
function scene.roll(t: number): number
	return pi * ease((t - 0.05) / 1.25) + pi * ease((t - 1.5) / 1.34)
end

local function rocks(c: any, t: number)
	local s = t - KICK
	for i, r in ROCKS do
		local prop = c.props[i]
		local p, w = r[2], r[3]
		local at = p + V3(sin(t * 0.9 + i), sin(t * 1.1 + 2 * i), cos(t * 0.8 + i)) * 1.4
		local turn = t
		if i == 1 and s > 0 then
			local hit = ROCKS[STRUCK][2]
			local way = (hit - p) * 0.8
			local k = math.min(s, KNOCK) / KNOCK
			at += way * k + (if s > KNOCK then V3(30, 26, 10) * (s - KNOCK) else Vector3.zero)
			turn += s * 7
		elseif i == STRUCK and s > KNOCK then
			at += V3(70, 6, -46) * (s - KNOCK)
			turn -= (s - KNOCK) * 9
		elseif FALLS[i] and s > 0 then
			local f = FALLS[i]
			local after = t - f[2]
			if after < 0 then
				local u = s / (f[2] - KICK)
				at = V3(at.X + (f[1].X - at.X) * u, at.Y + (f[1].Y - at.Y) * u ^ 1.8, at.Z + (f[1].Z - at.Z) * u)
				turn += s * 3
			else -- два отскока, второй ниже
				local a, b = math.clamp(after / 0.46, 0, 1), math.clamp((after - 0.46) / 0.3, 0, 1)
				at = f[1] + f[3] * (0.75 * a + 0.25 * b) + V3(0, 4 * (17 * a * (1 - a) + 5 * b * (1 - b)), 0)
				turn = f[2] + (f[2] - KICK) * 3 + 3.2 * a + 1.2 * b
			end
		end
		prop:place(Path.frame(c.origin + at.X, c.side * at.Z, at.Y) * A(i + w.X * turn, 2 * i + w.Y * turn, w.Z * turn))
	end
end

-- Земля под ним вздыбилась: плиты вырастают за два кадра с перехлёстом.
local function crater(c: any, t: number)
	local prop, s = c.props[#ROCKS + 1], t - HIT
	if s < 0 then
		prop:place(Stage.AWAY)
		return
	end
	local k = ease(s / 0.07) * (1 + 0.45 * exp(-s * 9) * cos(s * 30))
	local wide = 0.75 + 0.25 * ease(s / 0.09)
	Stage.grow(prop, 0.8 * wide, k, 1.05 * wide) -- поперёк уже: дальше бортик
	prop:place(Path.frame(c.origin + LAND.X, c.side * LAND.Z, LAND.Y))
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

-- Точка в осях дороги от ворот.
local function spot(c: any, p: Vector3): Vector3
	return Path.frame(c.origin + p.X, c.side * p.Z, p.Y).Position
end
function scene.pose(c: any, t: number, dt: number)
	local rig = c.rig
	local anim = rig.anim
	local ball = 1 - ease((t - OPEN) / 0.26)
	local burst = hill(t, OPEN + 0.06, OPEN + 0.2, OPEN + 0.24, OPEN + 0.42) -- раскрылся весь, лапы в стороны
	local swim = hill(t, OPEN + 0.16, OPEN + 0.34, GRIP - 0.06, GRIP + 0.06)
	local seen = hill(t, SEE, SEE + 0.1, KICK - 0.12, KICK)
	local jolt = hill(t, SEE, SEE + 0.07, SEE + 0.1, SEE + 0.22)
	local grip = ease((t - GRIP) / 0.22)
	local kick = ease((t - KICK + 0.06) / 0.06)
	local down = math.clamp((t - KICK) / (HIT - KICK), 0, 1)
	local ground = t >= HIT
	local w = t * 15
	c.guise(rig, t < OPEN + 0.04)
	-- Озирается: в одну сторону, в другую, и находит сани. Они у него над головой.
	if anim.gaze then
		local sled = anim.gaze.at
		local eye = spot(c, V3(17, 61, 12))
		local a, b = hill(t, OPEN + 0.14, OPEN + 0.24, OPEN + 0.3, OPEN + 0.42), hill(t, OPEN + 0.32, OPEN + 0.44, SEE - 0.06, SEE + 0.05)
		anim.gaze.at = eye:Lerp(spot(c, V3(66, 84, -10)), a):Lerp(spot(c, V3(-18, 42, 62)), b):Lerp(sled, if ground then 0.6 else 0.3 * seen)
	end
	Stage.dim(c, 1 - ease((t - OPEN - 0.04) / 0.1))
	local wake = ease((t - WAKE + 0.25) / 0.4)
	shine(c, (5 + 2.5 * grip) * wake, 5 * wake + 13 * grip, -14 + 30 * ease(down))
	anim.crouch, anim.clasp = 0, nil
	-- Удар: оседает на все лапы, отряхивается, приседает перед прыжком.
	local hit = hill(t, HIT, HIT + 0.1, HIT + 0.12, HIT + 0.32) -- лапы складываются за три кадра
	local shake = hill(t, HIT + 0.1, HIT + 0.16, HIT + 0.24, HIT + 0.32) * sin((t - HIT) * 42)
	local gather = ease((t - LEAP + 0.14) / 0.14)
	anim.tweak = function(o: any)
		o.blink = t < WAKE
		o.ears += 0.5 * jolt - 0.4 * burst - 0.5 * hit
		o.jaw -= 0.75 * burst + 0.35 * swim + 0.6 * jolt + 0.7 * hill(t, KICK, KICK + 0.1, HIT + 0.02, HIT + 0.12)
		if ground then
			o.lift -= 0.4 * hit + 0.2 * gather
			o.pitch += 0.2 * hit - 0.12 * gather
			o.look += 0.6 * shake
			o.tilt += 0.35 * shake
		end
		return nil
	end
	local e: any = {}
	if not ground then
		local spread = hill(down, 0, 0.2, 0.45, 0.8)
		local reach = ease((down - 0.55) / 0.35)
		legs(e, ball + 0.55 * grip * (1 - kick), -0.25 * kick + 0.2 * reach, 0, 0.55 * burst + 0.5 * spread + 0.2 * reach)
		-- Плывёт на месте: лапы бегут волной и разъезжаются, толку никакого.
		for i, l in { "LegF", "LegM", "LegB" } do
			for s = -1, 1, 2 do
				local own = l .. (if s < 0 then "L" else "R")
				local q = w + i * 2.1 + (if s < 0 then pi else 0)
				e[own .. "1"][1] += 0.62 * sin(q) * swim
				e[own .. "1"][3] += 0.3 * s * (0.6 + sin(q + 1.2)) * swim
				e[own .. "2"][1] += (if l == "LegB" then -1 else 1) * (0.35 + 0.45 * cos(q)) * swim
			end
		end
	end
	e.Chest = { -0.5 * ball + 0.12 * burst, 0, 0.14 * sin(w * 0.6) * swim }
	e.Neck = { -1.15 * ball + 0.1 * burst + 0.12 * jolt, 0, 0.12 * sin(w * 0.6 - 0.8) * swim }
	e.Head = { -1.1 * ball + 0.1 * jolt, 0, 0.25 * jolt + 0.24 * sin(w * 0.6 - 1.4) * swim * (1 - seen) }
	e.Jaw = { 0.2 * ball, 0, 0 }
	local flare = 0.5 * burst - 0.3 * ball + 0.35 * hill(down, 0.1, 0.4, 0.8, 1) + 0.45 * hit
	e.ManeL, e.ManeR = { 0, 0, -flare }, { 0, 0, flare }
	for i, name in { "Tail", "Tail2", "Tail3", "Tail4" } do
		e[name] = { (({ -0.9, -0.8, -0.7, -0.5 }) :: any)[i] * ball + 0.25 * burst - 0.3 * hit, 0.24 * sin(w * 0.5 - i * 0.9) * (1 - ball), 0 }
	end
	e.Sun = { 0, (t - OPEN) * 5 * (1 - ball), 0 }
	anim.extra = e
	c.yaw = c.side * FACE
	anim.sunk, anim.vault, anim.fall = 2.6, false, nil
	rocks(c, t)
	crater(c, t)
	if ground then
		c.d, c.x, c.up = c.origin + LAND.X, c.side * LAND.Z, LAND.Y
		anim.road, anim.tau, anim.floor, anim.up = c.x, nil, 0, nil
		Animator.step(rig, dt, Path.frame(c.d, c.x, c.up) * A(0, c.yaw, 0), "idle", 0)
		return
	end
	-- Висит вниз головой. Спящий медленно кувыркается, к пробуждению приходит ровно. В падении переворачивается на лапы, как кошка.
	local tumble = (1 - ease(t / (WAKE + 0.1))) * 0.9
	local float = V3(1.6 * sin(t * 1.3), 1.8 * sin(t * 1.9 + 1), 0) + V3(2.2 * sin(w * 0.6), 1.6 * sin(w * 0.45), 0) * swim
	local from = V3(PERCH, HIGH, SIDE)
	c.d, c.x = c.origin + from.X + (LAND.X - from.X) * down, c.side * (from.Z + (LAND.Z - from.Z) * down)
	c.up = HIGH + (LAND.Y - HIGH) * down ^ 1.45
	local mid = MID * rig.scale
	local rise = 9 * grip * (1 - kick) -- подтянулся лапами к глыбе
	anim.road = c.x
	anim.tau, anim.floor, anim.up = 0.5, 0, 40
	local over = pi * (1 - ease((down - 0.04) / 0.74))
	local at = Path.frame(c.d, c.x, c.up) * A(0, c.yaw, 0) * CF(float * (1 - grip) + V3(0, mid + rise, 0))
	Animator.step(rig, dt, at * A(tumble + 0.24 * sin(w * 0.6 + 0.6) * swim + 0.12 * burst - 0.45 * hill(down, 0, 0.3, 0.45, 0.9), tumble * 0.7 + 0.14 * sin(w * 0.45) * swim, over + tumble * 0.6 + 0.22 * sin(w * 0.6) * swim) * CF(0, -mid, 0), "air", 0)
end

function scene.touch(c: any, t: number, was: number)
	local rig = c.rig
	if t >= LEAP then
		rocks(c, t)
		crater(c, t)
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
	for i = 0, 2 do -- лапы загребают пустоту
		if now(t, was, OPEN + 0.24 + 0.2 * i) then
			Sound.play("whoosh", 1.5 + 0.2 * i, 0.4)
		end
	end
	if now(t, was, SEE) then
		Sound.play("bong", 1.5)
	end
	if now(t, was, GRIP + 0.2) then
		Sound.play("land", 0.7)
	end
	if now(t, was, KICK) then
		Sound.play("smash", 0.6)
		Sound.voice(c.rig.id, "effort")
		Fx.shake(2)
		local p = ROCKS[1][2]
		Fx.burst(Path.frame(c.origin + p.X - 4, c.side * (p.Z - 5), p.Y - 14), 26, { color = DUST, color2 = STAR, size = 3.4, life = 1, speed = 44, spread = 180, gravity = 0 })
	end
	if drip(t, was, KICK, HIT - 0.06, 0.034) then -- звёздный хвост за падающим
		Fx.burst(CF(rig:node("Body").Position + V3(0, 6, 0)), 4, { color = WHITE, color2 = STAR, size = 3.4, life = 0.7, speed = 12, spread = 180, gravity = 0 })
	end
	if now(t, was, HIT) then -- тяжесть вернулась
		Sound.play("smash", 0.5)
		Sound.play("land", 0.5)
		Fx.shake(4)
		local at = Path.frame(c.origin + LAND.X, c.side * LAND.Z, -2)
		Fx.smash(at, Vector3.zero)
		Fx.burst(at, 26, { color = DUST, color2 = WHITE, size = 8, life = 0.9, speed = 54, spread = 85, smoke = true, gravity = 8 })
		Fx.burst(at, 26, { color = VOID, color2 = STAR, size = 4, life = 0.9, speed = 60, spread = 80, gravity = 40 })
		Alive.push(c.origin + LAND.X, c.side * LAND.Z, 60, 1)
	end
	for _, f in FALLS do
		for i = 0, 1 do
			if now(t, was, f[2] + 0.46 * i) then
				Sound.play("crack", 0.8 + 0.2 * i, 0.5 - 0.2 * i)
				Fx.burst(Path.frame(c.origin + f[1].X, c.side * f[1].Z, -1), 7, { color = DUST, color2 = WHITE, size = 4, life = 0.5, speed = 20, spread = 80, smoke = true })
			end
		end
	end
	if now(t, was, LEAP) then
		Sound.play("whoosh", 0.6)
		Sound.voice(c.rig.id, "roar")
	end
	if now(t, was, KICK + KNOCK) then
		Sound.play("crack", 0.6)
		local p = ROCKS[STRUCK][2]
		Fx.burst(Path.frame(c.origin + p.X, c.side * p.Z, p.Y), 22, { color = DUST, color2 = WHITE, size = 3, life = 1, speed = 40, spread = 180, gravity = 0 })
	end
end
function scene.free(c: any)
	c.guise(c.rig, false)
	Stage.dim(c, 0)
end
function scene.clear(_c: any)
	lamp.Parent, back.Parent = nil, nil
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
	shine(c, 7.5 * (1 - u), 18 * (1 - u), 16)
end
function scene.land(c: any)
	lamp.Parent, back.Parent = nil, nil
	c.rig.anim.tweak, c.rig.anim.extra = nil, nil
	local at = Path.frame(Guard.d, Guard.x, 1)
	Fx.smash(at, Vector3.zero)
	Fx.burst(at, 30, { color = VOID, color2 = STAR, size = 5, life = 0.9, speed = 46, spread = 90, gravity = 0 })
	Fx.burst(at, 16, { color = DUST, color2 = WHITE, size = 7, life = 0.7, speed = 36, spread = 90, smoke = true })
	Fx.shake(4)
	Sound.play("smash", 0.5)
	Sound.voice(c.rig.id, "roar")
	c.rig.anim.hit = -9
end

return scene
