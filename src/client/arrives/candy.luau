--!strict
-- Въезд в сладости. Камера идёт над самой гладью карамельного озера: с торта срываются капли, по глади бегут круги, пузырь надувается и лопается, на миг показывается щупальце. Из-за торта тянется другое и снимает вишню.
-- Кракен плюхается на верхний ярус, тот сплющивается, крем лезет в стороны. Хвастается добычей, замечает сани, прячет вишню за спину и машет как ни в чём не бывало, а хвостик торчит. Потом глотает её и прыгает следом.
local Animator = require(script.Parent.Parent.Animator)
local Path = require(script.Parent.Parent.Path)
local Fx = require(script.Parent.Parent.Fx)
local Make = require(script.Parent.Parent.Make)
local Rig = require(script.Parent.Parent.Rig)
local Sound = require(script.Parent.Parent.Sound)
local Guard = require(script.Parent.Parent.Guard)
local Stage = require(script.Parent.Stage)

local V3, CF, A = Vector3.new, CFrame.new, CFrame.Angles
local sin, cos, exp, min, max, clamp = math.sin, math.cos, math.exp, math.min, math.max, math.clamp
local hex = Color3.fromHex
local ease, hill, now = Stage.ease, Stage.hill, Stage.now
local WHITE, PINK, SYRUP = Color3.new(1, 1, 1), hex("FF62B4"), hex("E8862A")

local GRAB, HOP, PLOP, WAKE, HIDE, LEAP = 1.2, 1.3, 1.58, 1.81, 1.92, 2.5
local CAKE, SIDE = 220, 106
local BASE = -5 -- низ торта
local TOP = 100 -- где сидит: в сплющенном верхнем ярусе
local EYE = V3(124, 134, 32) -- отсюда камера смотрит на него: d, высота, x
local CHERRY = V3(1.5, 122.3, 0) -- низ вишни над полом торта
local LAKE = { 108, 78, -2.6 }
local FACE = 2.35 -- поворот к камере

local scene: any = {
	big = "arrive_cake", spot = { CAKE, SIDE, BASE, 0.5 },
	props = {
		{ "arrive_lake", LAKE[1], LAKE[2], LAKE[3], -0.25 }, { "arrive_cherry", CAKE, SIDE, BASE + CHERRY.Y, 0.5 },
		{ "arrive_top", CAKE, SIDE, BASE, 0.5 }, { "arrive_squash", CAKE, SIDE, -500, 0.5 },
	},
	perch = { CAKE, SIDE },
	time = 3.8, back = 2.8, leap = LEAP, fly = 1.3, arc = 12, wake = WAKE + 0.02, travel = 132,
	keys = {
		{ 0, -20, 0, 17, 120, 10, 14, 64 },
		{ 0.35, 8, 34, 14, 190, 90, 12, 69 },
		{ 0.65, 34, 58, 12, CAKE, SIDE, 4, 73 }, -- над самой гладью: торт и отражение поровну
		{ 0.95, 58, 64, 13.5, CAKE, SIDE, 14, 73 },
		{ 1.25, 84, 62, 34, CAKE, SIDE, 84, 54 },
		{ 1.6, 108, 46, 92, CAKE, SIDE, 110, 40 },
		{ 1.95, EYE.X, EYE.Z, EYE.Y, CAKE, SIDE, 113, 33 }, -- чуть сверху: за ним леденцы и дорога, а не пустое небо
		{ 2.2, EYE.X, EYE.Z - 4, EYE.Y + 2, CAKE, SIDE, 113, 33 },
		{ 2.45, 117, 20, 118, CAKE - 4, SIDE - 6, 114, 42 },
		{ 2.8, 98, 6, 64, CAKE - 22, SIDE - 30, 100, 56 },
		{ 3.8, 84, -8, 21, CAKE, 20, 8, 64 },
	},
}

-- Озеро. Капли: откуда с торта, куда на гладь, когда упала. POP: пузырь у камеры. PEEK: щупальце.
local LEVEL = LAKE[3] + 1
local DROPS: { { any } } = { { V3(192, 46, 92), V3(168, 0, 84), 0.45 }, { V3(196, 64, 86), V3(174, 0, 100), 0.6 }, { V3(190, 44, 98), V3(150, 0, 94), 0.76 }, { V3(194, 60, 90), V3(138, 0, 90), 0.92 } }
local POP: { any }, PEEK: { any } = { V3(93, 0, 96), 0.95 }, { V3(124, 0, 72), 0.36, 0.7 }
local RUN: { any } = { PEEK[1], V3(182, 0, 97), 0.66, 0.96 } -- бугор: нырнувший бежит под гладью к торту
-- Всплеск и круг: где, когда, во сколько раз.
local HITS: { { any } } = { { DROPS[1][2], DROPS[1][3], 0.7 }, { DROPS[2][2], DROPS[2][3], 0.7 }, { DROPS[3][2], DROPS[3][3], 0.75 }, { DROPS[4][2], DROPS[4][3], 0.75 }, { POP[1], POP[2], 1 }, { PEEK[1], PEEK[2], 1.15 }, { PEEK[1], PEEK[3] - 0.04, 0.9 }, { V3(143, 0, 80), 0.76, 0.5 }, { V3(163, 0, 89), 0.86, 0.6 }, { RUN[2], RUN[4], 1.1 } }
local TEN, THICK = 6.2, 1.3 -- длина звена щупальца
local HOOK = { 0.12, 0.16, 0.05, -0.18, -0.42, -0.6, -0.7 } -- изгиб по звеньям: вопросительным знаком
local first: { [string]: number } = {} -- с какого номера в props стоят предметы озера
for _, list in { { "arrive_drop", #DROPS }, { "arrive_ring", #HITS }, { "arrive_splash", #HITS }, { "arrive_bubble", 2 } } do
	first[list[1] :: string] = #scene.props + 1
	for _ = 1, list[2] :: number do
		table.insert(scene.props, { list[1], LAKE[1], LAKE[2], -500, 0 })
	end
end
first.ten = #scene.props + 1
for i = 1, 7 do
	table.insert(scene.props, { `arrive_ten{i}`, LAKE[1], LAKE[2], -500, 0 })
end

local function pond(c: any, t: number)
	local function on(p: Vector3): CFrame
		return Path.frame(c.origin + p.X, c.side * p.Z, LEVEL + p.Y, true)
	end
	for i, d in DROPS do -- срывается с яруса и летит дугой, хвостиком назад
		local prop = c.props[first.arrive_drop + i - 1]
		local u = 1 - (d[3] - t) / 0.5
		local swell = ease((t - d[3] + 0.8) / 0.3) -- сперва набухает на краю крема
		if t < d[3] and swell > 0 then
			u = max(0, u)
			local at = d[1]:Lerp(d[2], u) + V3(0, 26 * u * (1 - u), 0)
			local way = d[2] - d[1] + V3(0, 26 * (1 - 2 * u), 0)
			local lean = if u > 0 then ease(u * 4) * math.atan2(way.X, -way.Y) else 0
			Stage.grow(prop, 1.2 * swell, (0.9 + 0.5 * u) * swell, 1.2 * swell)
			prop:place(on(at) * A(lean, 0, 0))
		else
			prop:place(Stage.AWAY)
		end
	end
	for i, h in HITS do
		local s = t - h[2]
		local ring, crown = c.props[first.arrive_ring + i - 1], c.props[first.arrive_splash + i - 1]
		if s > 0 and s < 0.85 then
			local r = h[3] * (0.35 + 1.75 * (1 - (1 - s / 0.85) ^ 2))
			Stage.grow(ring, r, 1.5 * h[3] * (1 - s / 0.85), r)
			ring:place(on(h[1]) * A(0, i, 0))
		else
			ring:place(Stage.AWAY)
		end
		if s > 0 and s < 0.36 and i ~= 8 and i ~= 9 then -- за бугром только круги
			local r = h[3] * (0.55 + 0.6 * ease(s / 0.36))
			Stage.grow(crown, r, h[3] * 1.15 * hill(s, -0.02, 0.09, 0.13, 0.36), r)
			crown:place(on(h[1]) * A(0, i * 1.3, 0))
		else
			crown:place(Stage.AWAY)
		end
	end
	local bubble = c.props[first.arrive_bubble]
	local fill = clamp((t - 0.3) / (POP[2] - 0.3), 0, 1) ^ 0.7
	if fill > 0 and t < POP[2] then -- дрожит всё чаще, перед хлопком вытягивается
		local tremble = 0.05 * sin(t * (30 + 40 * fill)) * fill
		local r = 0.85 * fill
		Stage.grow(bubble, r * (1 + tremble), r * (1 - tremble + 0.22 * ease((t - POP[2] + 0.08) / 0.08)), r * (1 + tremble))
		bubble:place(on(POP[1]) * A(0, c.side * 0.6, 0))
	else
		bubble:place(Stage.AWAY)
	end
	-- Бугор бежит к торту, за ним расходятся круги. Только когда он дошёл, хозяин лезет наверх.
	local hump, u = c.props[first.arrive_bubble + 1], (t - RUN[3]) / (RUN[4] - RUN[3])
	if u > 0 and u < 1 then
		local k = hill(u, 0, 0.22, 0.8, 1)
		Stage.grow(hump, 1.15 * k, (1.05 + 0.1 * sin(t * 40)) * k, 1.6 * k)
		hump:place(on(RUN[1]:Lerp(RUN[2], u ^ 0.85)) * A(0, -c.side * math.atan2(RUN[2].Z - RUN[1].Z, RUN[2].X - RUN[1].X), 0))
	else
		hump:place(Stage.AWAY)
	end
	-- Щупальце выныривает, разворачивает крючок, манит кончиком в сторону торта и уходит под гладь.
	local up = ease((t - PEEK[2]) / 0.16) * (1 - ease((t - PEEK[3] + 0.12) / 0.16))
	local at = on(PEEK[1]) * CF(0, -62 + 56 * up, 0) * A(0, -c.side * 1.8, 0) * A(0.1 * sin(t * 9), 0, 0.1 * sin(t * 7))
	local hook = 1.7 - 0.75 * ease((t - PEEK[2] - 0.05) / 0.2) + 0.28 * sin((t - PEEK[2]) * 19) * ease((t - PEEK[2] - 0.15) / 0.1)
	for i = 1, 7 do
		at *= A(HOOK[i] * (if i < 4 then 1 else hook) - 0.07 * sin(t * 17 - i * 0.75) * i / 7, 0, 0.07 * sin(t * 13 - i * 0.6))
		local link = c.props[first.ten + i - 1]
		Stage.grow(link, THICK, THICK, THICK)
		link:place(if up > 0 then at else Stage.AWAY)
		at *= CF(0, TEN * THICK, 0)
	end
end

-- Кость щупальца R и такая же слева.
local function both(e: any, name: string, tail: string, x: number, y: number, z: number)
	e["Tent" .. name .. "R" .. tail] = { x, y, z }
	e["Tent" .. name .. "L" .. tail] = { x, -y, -z }
end

local TIP = V3(9.92, 14.21, -3.85) -- завиток правого щупальца в мерках модели
local function tip(rig: any): Vector3
	local home = rig.nodes[rig.index.TentBR3].home
	return (rig:node("TentBR3") * CF(TIP * rig.scale - home)).Position
end

function scene.pose(c: any, t: number, dt: number)
	local rig = c.rig
	local anim = rig.anim
	local up = ease((t - HOP) / (PLOP - HOP))
	local hit = if t > PLOP then exp(-(t - PLOP) * 7) else 0
	local wob = hit * cos((t - PLOP) * 24)
	local brag = hill(t, PLOP - 0.1, PLOP + 0.08, WAKE - 0.02, WAKE + 0.06)
	local seen = exp(-max(0, t - WAKE) * 9) * (if t > WAKE then 1 else 0)
	local hide = ease((t - HIDE) / 0.17) * (1 - ease((t - LEAP + 0.12) / 0.12))
	local hello = hill(t, HIDE + 0.08, HIDE + 0.2, LEAP - 0.26, LEAP - 0.14)
	local gather = ease((t - LEAP + 0.22) / 0.22)
	local reach = hill(t, GRAB - 0.24, GRAB - 0.01, GRAB + 0.04, HOP + 0.22)
	local q = t * 2 * math.pi
	if anim.gaze then -- смотрит в камеру: сани далеко внизу, за ними он уткнулся бы лицом в торт
		anim.gaze.at = Path.frame(c.origin + EYE.X, c.side * EYE.Z, EYE.Y).Position
	end
	anim.crouch, anim.clasp = 0, nil
	anim.tweak = function(o: any)
		o.lift += -0.2 * wob - 0.12 * gather + 0.05 * seen
		o.pitch += 0.12 * brag + 0.14 * seen - 0.16 * gather
		o.tilt += 0.16 * sin(q * 1.6) * brag + 0.14 * hello
		o.look += 0.22 * sin(q * 0.9) * hello -- глаза бегают
		o.jaw -= 0.5 * brag + 0.7 * seen
		o.blink = brag > 0.5 and t < WAKE - 0.03
		return nil
	end
	local e = {}
	-- Нижние щупальца обнимают торт, на посадке разлетаются.
	local hug = 0.95 * up - 0.6 * hit
	local sway = 0.08 * sin(q * 0.8)
	both(e, "A", "", -hug, 0, 0)
	both(e, "A", "2", -0.35 * up + sway, 0, 0)
	both(e, "C", "", 0, 0, -hug)
	both(e, "C", "2", 0, 0, -0.35 * up - sway)
	both(e, "D", "", hug, 0, 0)
	both(e, "D", "2", 0.35 * up - sway, 0, 0)
	-- Правое: тянется через верх торта, держит вишню над собой, прячет за спину.
	local shake = 0.12 * sin(q * 3.2) * brag
	e.TentBR = { 0, 0.95 * reach - 1.75 * hide, 0.25 * reach + shake - 0.1 * hide }
	e.TentBR2 = { -0.12 * reach, 0.3 * reach - 0.5 * hide, 0.1 * brag }
	e.TentBR3 = { 0, 0, shake }
	-- Левое: ликует, потом машет.
	local wave = sin(q * 3.4)
	e.TentBL = { 0, 0, 0.35 * hello + 0.3 * wave * hello - shake }
	e.TentBL2 = { 0, 0, 0.3 * sin(q * 3.4 - 0.7) * hello - 0.15 * brag }
	e.TentBL3 = { 0, 0, 0.4 * sin(q * 3.4 - 1.4) * hello }
	e.Mantle = { 0.12 * wob + 0.14 * gather, 0, 0.05 * sin(q * 1.6 - 0.8) * brag }
	e.Crown = { -0.12 * wob, 0, 0.1 * sin(q * 1.6 - 1.4) * brag }
	anim.extra = e
	anim.road, anim.sunk, anim.tau = c.x, 2.6, nil
	-- Сначала за тортом: оттуда правое щупальце достаёт до вишни. Потом перемахивает на верхушку.
	local yaw = c.side * FACE
	c.yaw = yaw
	local rise = ease((t - RUN[4] + 0.02) / (GRAB - RUN[4] + 0.02))
	local behind = 24 * (1 - up) - 7 * up
	local y = -34 + 128 * rise + (TOP - 94) * up + 64 * up * (1 - up) - 5.5 * wob
	local at = Path.frame(CAKE + c.origin, c.side * SIDE, 0) * A(0, yaw, 0) * CF(-c.side * 9 * (1 - up), 0, behind)
	c.d, c.x, c.up = CAKE + c.origin, c.side * SIDE, TOP
	Animator.step(rig, dt, at * CF(0, y, 0), "idle", 0)
	-- Верхний ярус проваливается, на его месте валик крема. Пружинит вместе с хозяином.
	local cake = Path.frame(c.origin + CAKE, c.side * SIDE, BASE, true) * A(0, c.side * 0.5, 0)
	local push = ease((t - PLOP + 0.05) / 0.07)
	c.props[3]:place(if push < 1 then cake * CF(0, -19 * push, 0) else CF(0, -500, 0))
	c.props[4]:place(if push > 0.3 then cake * CF(0, -9 * (1 - ease((t - PLOP + 0.02) / 0.09)) - 3 * wob + 1.5 * ease((t - LEAP) / 0.1), 0) * A(0.03 * wob, 0, 0.05 * wob) else CF(0, -500, 0))
	-- Вишня: на торте, потом в завитке, потом за головой, видно только хвостик.
	if t < 2 then
		pond(c, t)
	end
	local cherry = c.props[2]
	if cherry then
		local rest = Path.frame(c.origin + CAKE, c.side * SIDE, BASE, true) * A(0, c.side * 0.5, 0) * CF(CHERRY)
		local held = CF(tip(rig) - V3(0, 3.6, 0)) * A(0, c.side * 0.5, 0.35 * sin(q * 3.2 - 0.6) * brag)
		if hide > 0 then
			local crown = rig:node("Crown").Position
			local eye = Path.frame(c.origin + EYE.X, c.side * EYE.Z, EYE.Y).Position
			local away = ((crown - eye) * V3(1, 0, 1)).Unit
			local where = crown + away * 9 + V3(0, -5 + 1.2 * sin(q * 1.7) * hello, 0) - away:Cross(V3(0, 1, 0)) * 10
			held = held:Lerp(CF(where) * CFrame.lookAlong(Vector3.zero, away).Rotation * A(0, 0, 0.3 + 0.22 * sin(q * 3.4)), hide)
		end
		local k = ease((t - GRAB) / 0.09)
		c.cherry = rest:Lerp(held, k)
		cherry:place(c.cherry)
	end
end

function scene.touch(c: any, t: number, was: number)
	local rig = c.rig
	if now(t, was, RUN[3]) then
		Sound.play("vine", 0.8)
	end
	for i, h in HITS do
		if now(t, was, h[2]) then
			Sound.play("splat", if i == 5 then 1.5 else 1.25 - 0.1 * i, if i > 4 then 0.8 else 0.35)
			if i == 5 then -- пузырь лопнул: брызги в камеру
				Sound.play("snap", 1.4, 0.7)
				Fx.burst(Path.frame(c.origin + h[1].X, c.side * h[1].Z, 6), 22, { color = hex("FFAE4A"), color2 = SYRUP, size = 2.4, life = 0.7, speed = 40, spread = 90, gravity = 60 })
			end
		end
	end
	if now(t, was, GRAB) then
		Sound.play("snap", 0.9)
		Sound.play("boing", 1.3)
		Fx.burst(c.cherry, 14, { color = WHITE, color2 = PINK, size = 2.6, life = 0.7, speed = 26, spread = 120, gravity = 60 })
	end
	if now(t, was, HOP + 0.08) then
		Sound.play("whoosh", 0.9)
	end
	if now(t, was, PLOP) then -- сливки в стороны
		Sound.play("splat", 0.7)
		Sound.play("land", 0.8)
		Fx.shake(2)
		local at = Path.frame(c.d, c.x, TOP + 4)
		Fx.burst(at, 26, { color = WHITE, color2 = hex("FFF1D6"), size = 4.2, life = 0.8, speed = 44, spread = 100, gravity = 90 })
		Fx.burst(at, 14, { color = WHITE, color2 = PINK, size = 5, life = 0.5, speed = 26, spread = 180, smoke = true })
	end
	if now(t, was, WAKE) then
		Sound.play("bong", 1.4)
	end
	if now(t, was, HIDE) then
		Sound.play("whoosh", 1.4, 0.7)
	end
	for i = 0, 1 do
		if now(t, was, HIDE + 0.24 + 0.2 * i) then
			Sound.play("sparkle", 1.2 + 0.2 * i, 0.5)
		end
	end
	if now(t, was, LEAP) then
		Fx.burst(Path.frame(c.d, c.x, TOP + 4), 20, { color = WHITE, color2 = PINK, size = 4, life = 0.7, speed = 38, spread = 90, gravity = 70 })
		Sound.play("boing", 0.7)
	end
	if t >= LEAP and c.props[2] and c.cherry then -- в прыжке отправляет вишню в рот
		local u = (t - LEAP) / 0.34
		if u < 1 then
			local jaw = rig:node("Jaw") * V3(0, -1.2 * rig.scale, -1.2 * rig.scale)
			local from = tip(rig) - V3(0, 3.6, 0)
			local k = ease((u - 0.3) / 0.7)
			c.props[2]:place(CF(from:Lerp(jaw, k) + V3(0, 14 * k * (1 - k), 0)) * A(6 * k, 0, 0))
		elseif c.props[2].model.Parent then
			c.props[2].model.Parent = nil
			Sound.play("chomp", 0.9)
			Fx.burst(rig:node("Jaw"), 12, { color = hex("F52C4C"), color2 = PINK, size = 2.4, life = 0.6, speed = 24, spread = 180, gravity = 50 })
		end
	end
end
function scene.air(c: any, u: number)
	local anim = c.rig.anim
	local t = u * scene.fly
	local toss = hill(t, 0.05, 0.2, 0.26, 0.42)
	local gulp = hill(t, 0.12, 0.26, 0.3, 0.36)
	anim.tweak = function(o: any)
		o.jaw -= 1.1 * gulp
		o.pitch += 0.2 * toss
		return nil
	end
	-- Зонтом: щупальца в стороны и вверх, к посадке собирает.
	local open = hill(u, 0.12, 0.4, 0.62, 0.95)
	local e = {}
	both(e, "A", "", 0.7 * open, 0, 0)
	both(e, "C", "", 0, 0, 0.7 * open)
	both(e, "D", "", -0.7 * open, 0, 0)
	both(e, "C", "2", 0, 0, 0.35 * sin(u * 26) * open)
	both(e, "D", "2", 0.35 * sin(u * 26 - 0.8) * open, 0, 0)
	e.TentBR = { 0, 1.1 * toss, 0.2 * toss }
	anim.extra = e
end
function scene.land(c: any)
	c.rig.anim.tweak, c.rig.anim.extra = nil, nil
	Fx.burst(Path.frame(Guard.d, Guard.x, 1), 30, { color = WHITE, color2 = PINK, size = 7, life = 0.8, speed = 42, smoke = true })
	Sound.play("splat", 0.6)
	Sound.play("smash", 0.8)
	Sound.voice(c.rig.id, "roar")
	c.rig.anim.hit = -9
end

return scene
