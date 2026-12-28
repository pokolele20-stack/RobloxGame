--!strict
-- Въезд в грибы. Свет гаснет, над дорогой летит облачко спор и зажигает грибы один за другим. Последний прыжок, и споры залетают в нос спящей гидре.
-- Одна голова просыпается, будит вторую, третья набирает воздух и чихает: волна света разбегается по всему лесу. Две головы смотрят на третью, потом все три на сани.
local Animator = require(script.Parent.Parent.Animator)
local Alive = require(script.Parent.Parent.Alive)
local Path = require(script.Parent.Parent.Path)
local Fx = require(script.Parent.Parent.Fx)
local Make = require(script.Parent.Parent.Make)
local Rig = require(script.Parent.Parent.Rig)
local Sound = require(script.Parent.Parent.Sound)
local Guard = require(script.Parent.Parent.Guard)
local TrackView = require(script.Parent.Parent.TrackView)
local World = require(script.Parent.Parent.World)
local Stage = require(script.Parent.Stage)

local V3, CF, A = Vector3.new, CFrame.new, CFrame.Angles
local sin, cos, pi = math.sin, math.cos, math.pi
local hex = Color3.fromHex
local ease, hill, now, drip = Stage.ease, Stage.hill, Stage.now, Stage.drip
local WHITE, SPORE, MINT, PINK = Color3.new(1, 1, 1), hex("C8FF5A"), hex("5CFFD8"), hex("FF8AF0")

local SNIFF, WAKE, NUDGE, SWELL, SNEEZE, ROAR, LEAP = 1.02, 1.1, 1.26, 1.36, 1.78, 2.27, 2.5
local PERCH, SIDE = 134, 58
-- Грибы у дороги, к которым прыгают споры: d, x, когда загорается, модель, где у неё верх шляпки.
local LAMPS: { { any } } = { { 36, 47, 0.38, "shroom_b", 16 }, { 60, 56, 0.53, "shroom_a", 25 }, { 82, 45, 0.7, "shroom_b", 16 }, { 106, 80, 0.87, "shroom_a", 25 } }
local FIRST = V3(4, 22, 14)

local scene: any = {
	big = "shroom_big", spot = { 246, 132, -5, -0.5 }, props = {},
	perch = { PERCH, SIDE },
	time = 3.8, back = 2.8, leap = LEAP, fly = 1.3, wake = WAKE + 0.05, travel = 132,
	keys = {
		{ 0, -20, 0, 17, 120, 10, 14, 64 },
		{ 0.4, 0, -8, 18, 64, 44, 17, 62 },
		{ 0.78, 42, -13, 16, 108, 52, 17, 54 },
		{ 1.08, 78, -16, 17, PERCH, SIDE - 4, 15, 43 },
		{ 1.42, 90, -16, 19, PERCH, SIDE - 1, 18, 35 },
		{ 1.8, 92, -17, 20, PERCH, SIDE - 1, 20, 36 },
		{ 2.08, 91, -20, 22, PERCH + 5, SIDE + 2, 25, 47 }, -- отлетает: загорелся весь лес
		{ 2.42, 89, -22, 23, PERCH + 3, SIDE - 1, 25, 52 },
		{ 2.8, 86, -20, 21, PERCH, SIDE - 12, 22, 58 },
		{ 3.8, 84, -8, 21, PERCH + 40, 20, 8, 64 },
	},
}
for i, l in LAMPS do
	table.insert(scene.props, { l[4], l[1], l[2], -2.6, i * 1.3 })
end

-- Споры: девять огоньков роем.
local kit = Instance.new("Folder")
kit.Name = "ArriveSpores"
local motes: { Part } = {}
for i = 1, 9 do
	local s = 1.3 + (i % 3) * 0.5
	local p = Make.part(V3(s, s, s), CF(0, -500, 0), if i % 3 == 0 then WHITE else SPORE, kit, Enum.Material.Neon, Enum.PartType.Ball)
	p.CastShadow = false
	motes[i] = p
end

-- Где споры: от шляпки к шляпке, последний прыжок в ноздрю третьей головы.
local function swarm(c: any, t: number): Vector3
	local from, at = FIRST, 0.12
	for _, l in LAMPS do
		local to = V3(l[1], l[5] - 1, l[2])
		if t < l[3] then
			local u = math.clamp((t - at) / (l[3] - at), 0, 1)
			local p = from:Lerp(to, u) + V3(0, 14 * u * (1 - u) * 2, 0)
			return Path.frame(c.origin + p.X, c.side * p.Z, p.Y).Position
		end
		from, at = to, l[3]
	end
	local u = ease((t - at) / (SNIFF + 0.06 - at))
	local p = Path.frame(c.origin + from.X, c.side * from.Z, from.Y).Position
	local nose = (c.rig:node("HeadBL") * CF(0, 0, -2.6 * c.rig.scale)).Position
	return p:Lerp(nose, u) + V3(0, 16 * u * (1 - u), 0)
end

local function both(e: any, name: string, tail: string, x: number, y: number, z: number)
	e[name .. "R" .. tail] = { x, y, z }
	e[name .. "L" .. tail] = { x, -y, -z }
end

function scene.pose(c: any, t: number, dt: number)
	local rig = c.rig
	local anim = rig.anim
	local a = 1 - ease((t - WAKE) / 0.24) -- как крепко спит каждая голова
	local r = 1 - ease((t - NUDGE) / 0.22)
	local l = 1 - ease((t - SNIFF - 0.04) / 0.2)
	local twitch = hill(t, SNIFF, SNIFF + 0.08, SWELL, SWELL + 0.1) * sin(t * 46)
	local swell = hill(t, SWELL, SNEEZE - 0.07, SNEEZE - 0.05, SNEEZE + 0.03)
	local snap = hill(t, SNEEZE - 0.03, SNEEZE + 0.04, SNEEZE + 0.1, SNEEZE + 0.36)
	local stare = hill(t, SNEEZE + 0.08, SNEEZE + 0.17, ROAR - 0.06, ROAR + 0.04)
	local nudge = hill(t, NUDGE - 0.12, NUDGE - 0.04, NUDGE - 0.02, NUDGE + 0.1)
	local cry = hill(t, ROAR, ROAR + 0.08, LEAP - 0.08, LEAP)
	local gather = ease((t - LEAP + 0.2) / 0.2)
	local up = 1 - a
	local gasp = sin(t * 30) * swell
	anim.crouch, anim.clasp = 0, nil
	if anim.gaze then
		anim.gaze.k *= 1 - stare
	end
	anim.tweak = function(o: any)
		o.lift += -0.17 * a - 0.12 * gather + 0.04 * swell
		o.pitch += 0.16 * swell - 0.08 * gather + 0.1 * cry
		o.slide += -0.05 * swell + 0.07 * snap
		o.blink = t < WAKE or math.abs(t - SNEEZE - 0.02) < 0.07
		o.tail += 0.35 * swell - 0.4 * snap
		return nil
	end
	local e = {}
	e.NeckA = { -0.62 * a + 0.18 * cry - 0.25 * gather + 0.12 * swell, 0.5 * stare, 0.12 * nudge }
	e.NeckA2 = { -0.6 * a - 0.12 * stare + 0.12 * cry, 0.45 * stare, 0 }
	e.HeadA = { 0.75 * a - 0.35 * stare, 0.35 * stare, 0.2 * nudge }
	e.JawA = { -0.9 * cry, 0, 0 }
	-- Справа: толкает среднюю, потом тоже косится на чихнувшую.
	e.NeckBR = { -0.42 * r + 0.15 * cry - 0.2 * gather, -0.25 * r + 0.55 * nudge + 0.55 * stare, 0 }
	e.NeckBR2 = { -0.7 * r + 0.1 * cry, 0.3 * nudge + 0.4 * stare, 0 }
	e.HeadBR = { 0.7 * r - 0.1 * stare, 0.45 * stare, 0 }
	e.JawBR = { -0.85 * cry - 0.3 * stare, 0, 0 }
	-- Слева: втянула споры, раздувается, чихает, виновато пригибается.
	e.NeckBL = { -0.42 * l + 0.85 * swell - 0.75 * snap - 0.28 * stare + 0.15 * cry - 0.2 * gather, 0.25 * l - 0.4 * swell - 0.3 * snap, 0 }
	e.NeckBL2 = { -0.7 * l + 0.75 * swell - 0.8 * snap - 0.2 * stare + 0.1 * cry + 0.05 * twitch, -0.35 * swell - 0.25 * snap, 0 }
	e.HeadBL = { 0.7 * l + 0.6 * swell - 0.2 * snap + 0.35 * stare + 0.12 * twitch + 0.06 * gasp, 0, 0.1 * twitch }
	e.JawBL = { -0.75 * swell - 1.0 * snap - 0.85 * cry, 0, 0 }
	for i, name in { "TailA", "TailBL", "TailBR" } do
		e[name] = { -0.25 * a + 0.4 * snap, 0.14 * sin(t * 5 + i * 2) * up, 0 }
		e[name .. "2"] = { 0.3 * snap, 0.2 * sin(t * 5 + i * 2 - 0.9) * up, 0 }
	end
	anim.extra = e
	Stage.dim(c, if c.camera and t < SNEEZE + 0.04 then 1 else 0)
	anim.road, anim.sunk, anim.tau = c.x, 2.6, nil
	c.yaw = c.side * 2.15
	Animator.step(rig, dt, Path.frame(c.d, c.x, -2.6) * A(0, c.yaw, 0), "idle", 0)
end

-- Гасит всё светящееся вокруг сцены. Дальше у каждой детали свой миг, когда она загорится: от споры или от волны чиха.
local function snuff(c: any)
	c.lamps = {}
	local at = Path.frame(c.d, c.x, 0).Position
	local function add(part: BasePart, when: number?)
		if part.Transparency < 1 then
			table.insert(c.lamps, { part = part, was = part.Transparency, at = when or SNEEZE + 0.03 + (part.Position - at).Magnitude / 460 })
			part.Transparency = 1
		end
	end
	for i, prop in c.props do
		for _, part in prop.model:GetDescendants() do
			if part:IsA("BasePart") and string.find(part.Name, "Glow") then
				add(part, LAMPS[i][3])
			end
		end
	end
	for _, part in c.big.model:GetDescendants() do
		if part:IsA("BasePart") and string.find(part.Name, "Glow") then
			add(part)
		end
	end
	for _, part in TrackView.glows(c.origin - 20, c.origin + 620) do
		add(part)
	end
end
local function light(c: any, t: number)
	for i = #(c.lamps or {}), 1, -1 do
		local l = c.lamps[i]
		if t >= l.at then
			l.part.Transparency = l.was
			table.remove(c.lamps, i)
		end
	end
end

function scene.touch(c: any, t: number, was: number)
	local rig = c.rig
	local K = rig.scale
	if not c.camera then
		return
	end
	if not c.lamps then
		snuff(c)
		Sound.play("steam", 0.5, 0.5)
	end
	light(c, t)
	World.hush = (0.9 - 0.16 * ease((t - SNIFF) / 0.3)) * ease(t / 0.36) * (1 - ease((t - SNEEZE - 0.02) / 0.3))
	-- Рой.
	if t > 0.12 and t < SNIFF + 0.06 then
		kit.Parent = Rig.root
		local at = swarm(c, t)
		for i, p in motes do
			local w = t * 11 + i * 2.4
			p.CFrame = CF(at + V3(cos(w), sin(w * 1.3 + i), sin(w)) * (1.2 + 0.32 * i))
		end
		if drip(t, was, 0.12, SNIFF + 0.06, 0.034) then
			Fx.burst(CF(at), 3, { color = SPORE, color2 = MINT, size = 1.5, life = 0.8, speed = 5, spread = 180, gravity = 6 })
		end
	elseif t >= SNIFF + 0.06 and t < SNEEZE then -- вьются у ноздрей, и вдох их затягивает: морда вся на свету
		kit.Parent = Rig.root
		local nose = rig:node("HeadBL") * CF(0, 0.1 * K, -2.9 * K)
		local pull = 1 - 0.8 * ease((t - SWELL) / (SNEEZE - SWELL))
		for i, p in motes do
			local w = t * (9 + i % 3 * 2) + i * 2.4
			p.CFrame = nose * CF(V3(cos(w) * 1.7, sin(w * 1.2 + i) * 1.3, -0.5 + 0.8 * sin(w)) * K * pull)
		end
	elseif t >= SNEEZE and t < SNEEZE + 0.6 then -- вылетели обратно, половина мимо камеры
		kit.Parent = Rig.root
		local since = t - SNEEZE
		if was < SNEEZE then
			c.muzzle = (rig:node("HeadBL") * CF(0, 0, -2.6 * K)).Position
		end
		local lens = Path.frame(c.origin + 92, c.side * -20, 20).Position
		local aim = CF(c.muzzle, lens)
		for i, p in motes do
			local fan = 0.12 + 0.05 * i
			local way = (aim * A(fan * sin(i * 2.4) * 0.7, fan * cos(i * 2.4), 0)).LookVector
			p.CFrame = CF(c.muzzle + way * (190 * since) - V3(0, 26 * since * since, 0))
		end
	else
		kit.Parent = nil
	end
	if drip(t, was, SNEEZE, SNEEZE + 0.14, 0.03) then -- струя, пока шея летит вперёд
		local at = rig:node("HeadBL") * CF(0, -0.4 * K, -2.6 * K) * A(-pi / 2, 0, 0)
		Fx.burst(at, 12, { color = SPORE, color2 = WHITE, size = 4.4, life = 0.7, speed = 90, spread = 22, gravity = 14 })
		Fx.burst(at, 3, { color = SPORE, color2 = MINT, size = 4, life = 0.4, speed = 70, spread = 18, smoke = true })
	end
	for i, l in LAMPS do
		if now(t, was, l[3]) then
			Sound.play("boing", 0.8 + 0.18 * i, 0.7)
			Sound.play("sparkle", 0.8 + 0.18 * i, 0.6)
			local at = Path.frame(c.origin + l[1], c.side * l[2], l[5] - 2)
			Fx.burst(at, 16, { color = MINT, color2 = SPORE, size = 2.4, life = 0.8, speed = 22, spread = 100, gravity = 16 })
			Alive.push(c.origin + l[1], c.side * l[2], 14, 0.8)
		end
	end
	if now(t, was, SNIFF) then
		Sound.play("steam", 1.6, 0.6)
	end
	if now(t, was, WAKE) then
		Sound.play("snore", 0.8, 0.7)
	end
	if now(t, was, SWELL) then
		Sound.play("whoosh", 1.5, 0.6)
	end
	if now(t, was, SNEEZE) then
		Sound.voice(c.rig.id, "pain")
		Sound.play("splat", 0.8)
		Fx.shake(4)
		local at = rig:node("HeadBL") * CF(0, -0.4 * K, -2.6 * K)
		Fx.burst(at * A(-pi / 2, 0, 0), 46, { color = SPORE, color2 = MINT, size = 2.8, life = 1.0, speed = 105, spread = 30, gravity = 12 })
		Alive.push(c.d, c.x, 90, 1)
	end
	for i = 0, 3 do -- лес загорается кругами, звон уходит вдаль
		if now(t, was, SNEEZE + 0.06 + 0.09 * i) then
			Sound.play("sparkle", 1.1 + 0.15 * i, 0.8 - 0.15 * i)
			local d = 40 + 60 * i
			for s = -1, 1, 2 do
				Fx.burst(Path.frame(c.d + d, s * (44 + 22 * i), 14), 12, { color = if i % 2 == 0 then MINT else PINK, color2 = SPORE, size = 3, life = 1, speed = 20, spread = 180, gravity = -4 })
			end
		end
	end
	if now(t, was, ROAR) then
		Sound.voice(c.rig.id, "roar")
	end
	if now(t, was, LEAP) then
		Sound.play("land", 0.6)
	end
end
function scene.clear(c: any)
	kit.Parent = nil
	World.hush = 0
	light(c, 99)
	Stage.dim(c, 0)
end
-- В полёте каждая шея тянет в свою сторону.
function scene.air(c: any, u: number)
	local w = u * 15
	local on = hill(u, 0.12, 0.3, 0.7, 0.9)
	local e = {}
	both(e, "NeckB", "", 0.25 * sin(w) * on, -0.35 * on, 0)
	e.NeckA = { 0.25 * sin(w + 2) * on, 0.2 * sin(w * 0.7) * on, 0 }
	e.HeadBL, e.HeadBR = { 0.3 * cos(w) * on, 0, 0 }, { 0.3 * cos(w + 2) * on, 0, 0 }
	e.JawBL, e.JawBR, e.JawA = { -0.6 * on, 0, 0 }, { -0.4 * on, 0, 0 }, { -0.7 * on, 0, 0 }
	c.rig.anim.extra = e
end
function scene.land(c: any)
	c.rig.anim.tweak, c.rig.anim.extra = nil, nil
	World.hush = 0
	local at = Path.frame(Guard.d, Guard.x, 1)
	Fx.smash(at, Vector3.zero)
	Fx.burst(at, 30, { color = SPORE, color2 = MINT, size = 6, life = 0.9, speed = 44, spread = 90, smoke = true })
	Sound.play("smash", 0.6)
	Sound.voice(c.rig.id, "effort")
	c.rig.anim.hit = -9
end

return scene
