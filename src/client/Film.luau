--!strict
-- Фильм для нового игрока: он крадёт яйцо из-под носа у йети, йети просыпается, игрок бежит к саням. Последний кадр
-- совпадает с первым кадром заезда, поэтому погоня начинается без склейки.
-- Играет дублёр: копия персонажа с простыми шарнирами. Настоящий персонаж ждёт под полом.
local Env = require(script.Parent.Env)
local Rig = require(script.Parent.Rig)
local Make = require(script.Parent.Make)
local Party = require(script.Parent.Party)
local Path = require(script.Parent.Path)
local Animator = require(script.Parent.Animator)
local Camp = require(script.Parent.CampView)
local TrackView = require(script.Parent.TrackView)
local Fx = require(script.Parent.Fx)
local Sound = require(script.Parent.Sound)
local Ui = require(script.Parent.Ui)
local L = require(script.Parent.L10n)

local Film = { active = false }

local V2, V3, A = Vector2.new, Vector3.new, CFrame.Angles
local sin, cos, pi, min, max, clamp = math.sin, math.cos, math.pi, math.min, math.max, math.clamp
local LAIR = CFrame.new(96, 0, -150) * A(0, 2.5, 0) -- где спит йети, то же место, что в лагере
local NEST = V3(-0.5, 0, -24) -- яйцо у него под носом
local STAND = V3(2.4, 0, -26.8) -- отсюда игрок его берёт
local TEAM = "inferno_dragon:normal:16,astral_leviathan:normal:13,spirit_stag:normal:16,storm_wolf:normal:17"
local EGG = 3.6
local RISE = 1.3 -- столько йети встаёт замедленно
local GO = 1.45 -- на какой секунде кадра кулаки уже над головой
local SLAM = 3 -- когда они падают

local function ease(u: number): number
	u = clamp(u, 0, 1)
	return u * u * (3 - 2 * u)
end
local function mix(a: number, b: number, u: number): number
	return a + (b - a) * u
end

-- Дублёр -------------------------------------------------------------------

type Double = { model: Model, root: BasePart, joints: { [string]: { motor: Motor6D, base: CFrame } }, stand: number, leg: number, knees: boolean }
local hero: Double? = nil

local function castDouble(): Double?
	local char = Env.player.Character
	if not char or not char:FindFirstChild("HumanoidRootPart") then
		return nil
	end
	local was = char.Archivable
	char.Archivable = true
	local model = char:Clone()
	char.Archivable = was
	local root = model:FindFirstChild("HumanoidRootPart") :: BasePart
	local humanoid = model:FindFirstChildOfClass("Humanoid")
	if not humanoid then
		model:Destroy()
		return nil
	end
	model.Name = "Double"
	humanoid.RequiresNeck, humanoid.BreakJointsOnDeath, humanoid.EvaluateStateMachine = false, false, false
	humanoid.DisplayDistanceType = Enum.HumanoidDisplayDistanceType.None
	humanoid.HealthDisplayType = Enum.HumanoidHealthDisplayType.AlwaysOff
	-- У новых персонажей шарниры другого класса, и повернуть их кодом сразу нельзя: меняем на Motor6D.
	for _, o in model:GetDescendants() do
		if o:IsA("AnimationConstraint") then
			local a, b = o.Attachment0, o.Attachment1
			if a and b then
				local motor = Instance.new("Motor6D")
				motor.Name, motor.C0, motor.C1 = o.Name, a.CFrame, b.CFrame
				motor.Part0, motor.Part1 = a.Parent :: BasePart, b.Parent :: BasePart
				motor.Parent = b.Parent
			end
			o:Destroy()
		elseif o:IsA("LuaSourceContainer") or o:IsA("Animator") or o:IsA("Sound") or o:IsA("BallSocketConstraint") or o:IsA("ForceField") then
			o:Destroy()
		elseif o:IsA("BasePart") then
			o.CanCollide, o.CanTouch, o.CanQuery, o.Anchored = false, false, false, o == root
		end
	end
	local joints = {}
	for _, o in model:GetDescendants() do
		if o:IsA("Motor6D") then
			joints[(string.gsub(o.Name, " ", ""))] = { motor = o, base = o.C0 }
		end
	end
	local knees = joints.LeftKnee ~= nil
	model.Parent = Rig.root
	return {
		model = model, root = root, joints = joints, knees = knees,
		stand = if knees then humanoid.HipHeight + root.Size.Y / 2 else 3, leg = if knees then humanoid.HipHeight else 2,
	}
end

-- Поворот шарнира вокруг его точки в осях родителя: x вперёд-вверх.
local function bend(d: Double, name: string, x: number, y: number?, z: number?)
	local j = d.joints[name]
	if j then
		local at = CFrame.new(j.base.Position)
		j.motor.C0 = at * A(x, y or 0, z or 0) * at:Inverse() * j.base
	end
end

-- hip и knee: левая и правая нога; arm и fold: плечи и локти; lean: наклон спины. Опорная стопа всегда на земле.
type Pose = { hip: { number }, knee: { number }, arm: { number }, fold: number, lean: number, neck: number, turn: number?, tip: number?, hop: number?, splay: number? }
local SIDES = { "Left", "Right" }
local function act(d: Double, at: CFrame, p: Pose)
	local reach = 0
	for i, side in SIDES do
		local dir = if i == 1 then -1 else 1
		local hip, knee = p.hip[i], if d.knees then p.knee[i] else 0
		bend(d, side .. "Hip", hip)
		bend(d, side .. "Knee", -knee)
		bend(d, side .. "Ankle", clamp(knee - hip, -0.8, 0.8) - (p.tip or 0))
		bend(d, side .. "Shoulder", p.arm[i], 0, dir * (p.splay or 0))
		bend(d, side .. "Elbow", p.fold)
		reach = max(reach, if d.knees then (cos(hip) + cos(hip - knee)) / 2 else cos(hip))
	end
	bend(d, "Waist", -p.lean)
	bend(d, "Neck", p.neck, p.turn)
	d.root.CFrame = at * CFrame.new(0, d.stand - d.leg * (1 - reach) + (p.hop or 0) + (if d.knees then 0.12 * (p.tip or 0) else 0), 0) * A(if d.knees then 0 else -p.lean * 0.5, 0, 0)
end

-- Шаг: фаза u, размах, как высоко поднимается колено.
local function step(u: number, swing: number, lift: number): (number, number)
	u %= 1
	if u < 0.5 then
		return mix(swing, -swing, u * 2), 0.08
	end
	local q = u * 2 - 1
	return mix(-swing, swing, ease(q)) + lift * 0.55 * sin(pi * q), lift * sin(pi * q ^ 0.8)
end

local function tiptoe(d: Double, at: CFrame, phase: number)
	local l, lk = step(phase, 0.42, 1.5)
	local r, rk = step(phase + 0.5, 0.42, 1.5)
	local sway = sin(phase * 2 * pi)
	act(d, at * A(0, 0, sway * 0.05), { hip = { l, r }, knee = { lk, rk }, arm = { 1.15 + 0.25 * sway, 1.15 - 0.25 * sway }, fold = 1.1, lean = 0.4, neck = 0.3, tip = 0.5, turn = 0.15 * sway })
end

local OVER = 2.9 -- руки над головой держат яйцо
local function sprint(d: Double, at: CFrame, phase: number)
	local l, lk = step(phase, 1, 1.7)
	local r, rk = step(phase + 0.5, 1, 1.7)
	act(d, at * A(-0.16, 0, 0), { hip = { l, r }, knee = { lk, rk }, arm = { OVER, OVER }, fold = 0.15, lean = 0.12, neck = 0.1, hop = 0.5 * math.abs(sin(phase * 2 * pi)), turn = 0.25 * sin(phase * 1.3) })
end

-- Сцена ----------------------------------------------------------------------

local yeti: Rig.Rig? = nil
local egg: Rig.Rig? = nil
local party: any = nil
local props: Folder? = nil
local ground: Part? = nil -- трещины под ногами
local lid: Part? = nil -- шерстинка на уголке глаза
local gui: any = {}
local clock, shot, since = 0, 0, 0
local heroAt = CFrame.identity
local ask: (() -> any)? = nil
local go: ((any, any) -> ())? = nil
local answer: any = nil
local seed = 0
local home = CFrame.identity -- где стоял персонаж до фильма

local function hold(over: CFrame)
	if egg then
		egg:place(over)
	end
end
local function aloft(d: Double, wobble: number): CFrame
	return d.root.CFrame * CFrame.new(0, if d.knees then d.stand - 0.15 else 2.4, -0.15) * A(0, 0, wobble)
end

type Key = { p: Vector3, l: Vector3, f: number }
-- Кадр: от одного положения камеры к другому, плюс рука оператора.
local function film(dt: number, base: CFrame, a: Key, b: Key, u: number, hand: number?)
	local cam = Env.camera()
	cam.CameraType = Enum.CameraType.Scriptable
	local t, h = clock * 0.55, hand or 1
	local n = function(row: number): number
		return math.noise(t, row * 9.1, seed) * h
	end
	local pos, look = (base * a.p:Lerp(b.p, u)), (base * a.l:Lerp(b.l, u))
	cam.FieldOfView = mix(a.f, b.f, u)
	cam.CFrame = CFrame.lookAt(pos + V3(n(1), n(2), n(3)) * 0.35, look) * A(n(4) * 0.012, n(5) * 0.012, n(6) * 0.01) * Fx.shakeOffset(dt)
end

local function pant(rig: Rig.Rig, power: number)
	-- Пар из ноздрей.
	Fx.burst(rig:node("Head") * CFrame.new(0, -3.4, -7.4) * A(-pi / 2 - 0.3, 0, 0), math.floor(5 * power), { color = Color3.new(1, 1, 1), size = 1.8 * power, life = 1.3, speed = 9 * power, spread = 16, smoke = true })
end

-- Комья снега: летят и падают, катает их update.
type Clod = { part: BasePart, v: Vector3 }
local clods: { Clod } = {}
local function shed(at: CFrame, count: number, push: Vector3)
	for i = 1, count do
		local size = 0.7 + math.random() * 1.7
		local part = Make.part(Vector3.one * size, at * CFrame.new((math.random() - 0.5) * 16, math.random() * 5, (math.random() - 0.5) * 8), if i % 3 == 0 then Color3.fromHex("DCEAF7") else Color3.fromHex("F4F9FD"), props :: Folder, nil, Enum.PartType.Ball)
		table.insert(clods, { part = part, v = push * (0.4 + math.random()) + V3((math.random() - 0.5) * 26, 8 + math.random() * 22, (math.random() - 0.5) * 12) })
	end
	Fx.burst(at, 12, { color = Color3.new(1, 1, 1), size = 6, life = 1, speed = 16, smoke = true, gravity = 20 })
end
local function fall(dt: number)
	for i = #clods, 1, -1 do
		local c = clods[i]
		c.v -= V3(0, 90 * dt, 0)
		c.part.CFrame += c.v * dt
		if c.part.Position.Y < -2 then
			c.part:Destroy()
			table.remove(clods, i)
		end
	end
end

local function caption(key: string?)
	gui.words.Text = if key then L.t(key) else ""
end

local function run(from: Vector3, to: Vector3, d: number): CFrame
	return CFrame.lookAt(from, to) * CFrame.new(0, 0, -d)
end

-- Прямая от яйца к саням.
local function chase(): CFrame
	return CFrame.lookAt(LAIR * V3(STAND.X, 0, STAND.Z - 3), Path.frame(0, 4).Position * V3(1, 0, 1))
end

local SEAT = V3(0, 1.6, 0)
type Shot = { time: number, enter: (() -> ())?, play: (t: number, dt: number, u: number, cross: (number) -> boolean) -> () }
local SHOTS: { Shot } = {
	-- 1. Общий, от земли: игрок на цыпочках идёт к яйцу, перед ним гора меха.
	{ time = 2.8, enter = function()
		Sound.music("camp")
		Sound.play("roar", 0.45, 0.14) -- храп
		caption("film_egg")
	end, play = function(t, dt, u, cross)
		local way = clamp(6.2 * t - 0.75 * sin(t * 2 * pi / 0.75), 0, 18) -- шаг, замер, шаг
		if hero then
			heroAt = CFrame.lookAt(LAIR * (STAND + V3(0.6, 0, -18)), LAIR * STAND) * CFrame.new(0, 0, -way)
			tiptoe(hero, heroAt, way / 3.9)
		end
		for i = 1, 6 do
			if cross(i * 0.42) then
				Sound.play("step", 1.7, 0.2)
			end
		end
		if cross(1.2) and yeti then
			pant(yeti, 1)
		end
		film(dt, LAIR, { p = V3(-12.5, 2.6, -61), l = V3(1, 8.5, -16), f = 46 }, { p = V3(-10, 2.2, -55), l = V3(0.5, 7.5, -16), f = 43 }, ease(u * 0.9 + 0.05))
	end },
	-- 2. Сбоку, вплотную к морде: присел, поднял яйцо над головой, под ногой треснул лёд.
	{ time = 2.6, play = function(t, dt, u, cross)
		local crack = 2.1
		local down, up = ease((t - 0.15) / 0.45), ease((t - 0.75) / 0.7)
		local squat = down * (1 - up)
		local scared = if t > crack then sin(t * 70) * 0.03 else 0
		if hero then
			heroAt = CFrame.lookAt(LAIR * STAND, LAIR * V3(NEST.X, 0, NEST.Z))
			local arm = mix(mix(1.15, 1.0, down), OVER, up) + scared
			local shock = ease((t - crack) / 0.08)
			act(hero, heroAt * CFrame.new(scared, 0, 0), {
				hip = { 1.45 * squat + 0.1, 1.45 * squat + 0.1 }, knee = { 2.2 * squat + 0.12, 2.2 * squat + 0.12 }, arm = { arm, arm }, fold = mix(1.1, 0.12, max(down, up)),
				lean = 0.55 * squat, neck = 0.25 * squat + 0.2 * up * (1 - shock) - 0.1 * shock, turn = 0.5 * shock, hop = 0.14 * shock * (1 - ease((t - crack - 0.1) / 0.12)),
			})
			-- Яйцо переходит из гнезда в руки по дуге.
			local start = LAIR * CFrame.new(NEST + V3(0, 0.5, 0)) * A(0, pi, 0)
			local top = aloft(hero, 0.05 * sin(t * 5) * up)
			hold(start:Lerp(top, up) * CFrame.new(0, 0, -0.9 * sin(pi * up)))
		end
		if cross(0.75) then
			Sound.play("egg", 1, 0.5)
		end
		if cross(crack) then
			Sound.play("crack", 0.75, 1.5)
			Sound.bend(0.3)
			if ground then
				ground.Transparency = 0
				for _, line in ground:GetChildren() do
					(line :: BasePart).Transparency = 0
				end
			end
			Fx.shake(0.4)
		end
		if yeti and (cross(0.5) or cross(1.9)) then
			pant(yeti, 1.5)
		end
		film(dt, LAIR, { p = V3(-19, 3.4, -28.5), l = V3(2, 5.8, -21.5), f = 50 }, { p = V3(-17, 4, -27.5), l = V3(2, 5, -22), f = 48 }, ease(u), 0.7)
	end },
	-- 3. Глаз.
	{ time = 1.5, play = function(t, dt, u, cross)
		if yeti then
			yeti.anim.awake = ease((t - 0.45) / 0.16) * 0.55 + ease((t - 0.95) / 0.5) * 0.45
			local eye = (yeti:node("Head") * CFrame.new(-1.84, -0.43, -5.6)).Position
			local at = LAIR.Rotation + eye
			film(dt, at, { p = V3(-4.2, -1.4, -10.5), l = V3(0.8, 0.1, 0), f = 40 }, { p = V3(-2.6, -0.2, -5.8), l = V3(0.5, 0, 0), f = 36 }, ease(u), 0.5)
			if cross(0.45) then
				Sound.play("near", 0.45, 1.4)
				caption("film_noticed")
			end
			if cross(1) then
				pant(yeti, 2)
			end
		end
	end },
	-- 4. Снизу вверх: встал, взревел, ударил кулаками. Название.
	{ time = 3.45, enter = function()
		if yeti then
			yeti.anim.ease = 3
		end
	end, play = function(t, dt, u, cross)
		if hero then
			local back = 2.2 * ease((t - 0.5) / 1.6)
			local fear = sin(t * 60) * 0.03
			local a, ak = step(t * 1.4, 0.3 * clamp(back, 0, 1), 0.7 * clamp(back, 0, 1))
			local b, bk = step(t * 1.4 + 0.5, 0.3 * clamp(back, 0, 1), 0.7 * clamp(back, 0, 1))
			heroAt = CFrame.lookAt(LAIR * STAND, LAIR * V3(NEST.X, 0, NEST.Z)) * CFrame.new(0, 0, back)
			act(hero, heroAt * CFrame.new(fear, 0, 0), { hip = { a, b }, knee = { ak + 0.15, bk + 0.15 }, arm = { OVER, OVER }, fold = 0.12, lean = -0.12, neck = 0.5 * ease(t / 0.8) })
			hold(aloft(hero, fear * 2))
		end
		if cross(0.2) then
			Sound.play("roar", 0.85, 1.3)
		end
		if yeti and (cross(0.35) or cross(0.75) or cross(1.15)) then
			shed(CFrame.new(yeti:node("Chest").Position) * LAIR.Rotation * CFrame.new(0, 7, 2), 10, LAIR.LookVector * 10) -- снег со спины
		end
		if cross(GO) then
			Fx.shake(1)
		end
		if yeti and cross(SLAM) then
			Sound.play("smash", 0.55, 1.4)
			Fx.shake(5)
			for side = -1, 1, 2 do
				shed(LAIR * CFrame.new(side * 9, 1, -20), 16, LAIR.LookVector * 34 + V3(0, 6, 0))
			end
		end
		-- Буквы вбивает рёвом.
		local on = clamp((t - GO + 0.15) / 0.16, 0, 1)
		gui.title.Visible = on > 0 and t < SLAM
		gui.titleScale.Scale = 2.8 - 0.9 * on * (2 - on) + 0.06 * (t - GO) -- крупнее 100 точек шрифт не бывает, поэтому масштаб
		film(dt, LAIR, { p = V3(-6.5, 1.5, -44), l = V3(0, 12, -8), f = 60 }, { p = V3(-7.5, 1.2, -47), l = V3(0, 18, -8), f = 66 }, ease(t / (RISE + 0.3)))
	end },
	-- 5. Бежит на камеру, за спиной йети срывается с места.
	{ time = 1.6, enter = function()
		Sound.music("run")
		if yeti then
			yeti.anim.ease = nil
		end
	end, play = function(t, dt, u, cross)
		heroAt = chase() * CFrame.new(0, 0, -4 - 34 * t)
		if hero then
			sprint(hero, heroAt, 3.3 * t)
			hold(aloft(hero, 0.12 * sin(t * 21)))
		end
		for i = 0, 5 do
			if cross(i * 0.3 + 0.1) then
				Sound.play("step", 1.3, 0.5)
			end
		end
		film(dt, heroAt, { p = V3(2.6, 1.9, -13), l = V3(-5, 6.4, 8), f = 58 }, { p = V3(1.8, 1.6, -11.5), l = V3(-5, 6.6, 8), f = 62 }, ease(u), 1.6)
	end },
	-- 6. Прыжок в сани мимо перепуганной упряжки.
	{ time = 1.35, play = function(t, dt, u, cross)
		local seat = party:seatFrame() * CFrame.new(SEAT)
		local take, land = 0.38, 0.85
		local start = seat.Position + V3(30, 0, 12)
		local ledge = seat.Position + V3(8.5, 0, 3.4)
		local floor = V3(1, 0, 1)
		if hero then
			if t < take then
				heroAt = CFrame.lookAt((start:Lerp(ledge, t / take)) * floor, ledge * floor)
				sprint(hero, heroAt, 3.3 * t + 0.4)
				hold(aloft(hero, 0.12 * sin(t * 21)))
			else
				local k = clamp((t - take) / (land - take), 0, 1)
				local sit = ease((k - 0.55) / 0.45)
				local flat = CFrame.lookAt(ledge * floor, V3(seat.X, 0, seat.Z)):Lerp(seat * CFrame.new(0, -seat.Y, 0), ease(k))
				act(hero, flat, { hip = { mix(1.1, 1.5, sit), mix(-0.5, 1.5, sit) }, knee = { mix(1.6, 1.4, sit), mix(0.9, 1.4, sit) }, arm = { mix(OVER, 1.2, sit), mix(OVER, 1.2, sit) }, fold = 0.3 * sit, lean = 0.1, neck = 0 })
				local y = mix(hero.stand, seat.Y, k) + 11 * k * (1 - k) - 0.35 * ease((k - 0.9) * 10) * math.exp(-(t - land) * 9)
				hero.root.CFrame = CFrame.new(flat.X, y, flat.Z) * flat.Rotation
				hold(aloft(hero, 0):Lerp(hero.root.CFrame * CFrame.new(0, -0.6, -2.1), sit))
			end
		end
		if cross(take) then
			Sound.play("jump", 1.1)
		end
		if cross(land) then
			Sound.play("land")
			Fx.shake(1)
			Fx.burst(party.frame, 14, { color = Color3.new(1, 1, 1), size = 3, life = 0.6, speed = 20, smoke = true })
		end
		film(dt, CFrame.new(Path.frame(0).Position), { p = V3(15, 3.6, -13), l = V3(4, 5.7, 4), f = 58 }, { p = V3(13, 3.2, -14), l = V3(0, 5.3, 0), f = 52 }, ease(u), 1.4)
	end },
	-- 7. Первый кадр заезда: камера перед санями смотрит на ворота, по дороге несётся йети.
	{ time = 1.1, enter = function()
		Sound.play("roar", 1)
		party.loot = egg
		local f = ask
		if f then
			task.spawn(function()
				answer = f()
			end)
		end
	end, play = function(t, dt, u)
		if hero then
			local seat = party:seatFrame() * CFrame.new(SEAT)
			act(hero, seat, { hip = { 1.5, 1.5 }, knee = { 1.4, 1.4 }, arm = { 1.2, 1.2 }, fold = 0.3, lean = 0, neck = 0, turn = 0.6 * sin(t * 5) })
			hero.root.CFrame = seat
		end
		gui.open = ease((u - 0.35) / 0.6)
		-- Кончается на первом кадре RunView: камера сбоку от упряжки, d 22,4, x 29,4, высота 5; взгляд на d −34, высота 13.
		film(dt, CFrame.identity, { p = Path.frame(25.5, 34, 4).Position, l = Path.frame(-28, 0, 11).Position, f = 58 }, { p = Path.frame(22.4, 29.4, 5).Position, l = Path.frame(-34, 0, 13).Position, f = 62 }, ease(u), 1 - ease(u))
	end },
}

-- Йети живёт в каждом кадре: спит, встаёт, рычит, бежит.
local function beast(dt: number)
	local rig = yeti
	if not rig then
		return
	end
	local at, mood: Animator.Mood, speed = LAIR, "sleep", 0
	rig.anim.crouch = 1 - (rig.anim.awake or 0) * 0.4 -- во сне лежит на снегу
	if shot == 4 then
		mood = "roar"
		rig.anim.crouch = 0.6 * (1 - ease(since / 0.8))
	elseif shot >= 5 then
		rig.anim.crouch = 0
		mood, speed = "run", 46
		if shot == 5 then
			at = chase() * CFrame.new(-18 + 3 * since, 0, 33 - 29 * since) -- не быстрее: иначе лапа проходит сквозь столб ворот
			mood = "grab"
		elseif shot == 6 then
			at = run(V3(-26, 0, 0), V3(-14, 0, -60), since * 46)
		else
			speed = 34
			at = Path.frame(-140 - max(0, SHOTS[7].time - since) * 34)
		end
	end
	Animator.step(rig, if shot == 4 and since < RISE then dt * 0.55 else dt, at, mood, speed)
	if lid then
		lid.CFrame = rig:node("Head") * CFrame.new(-1.28, -0.95, -6.8) * A(0, 0.4, 0.35)
	end
end

local function bars()
	local h = 0.095 * (1 - (gui.open or 0)) * ease(clock / 0.5)
	gui.top.Size, gui.low.Size = UDim2.fromScale(1, h), UDim2.fromScale(1, h)
	local dim = gui.open or 0
	gui.skip.frame.Visible = dim < 0.5
end

local function screen()
	local frame = Ui.screen("Film", 40)
	gui.frame = frame
	local function bar(y: number): Frame
		return Ui.new("Frame", { BackgroundColor3 = Ui.INK, BorderSizePixel = 0, AnchorPoint = V2(0, y), Position = UDim2.fromScale(0, y), Size = UDim2.fromScale(1, 0) }, frame)
	end
	gui.top, gui.low, gui.open = bar(0), bar(1), 0
	gui.words = Ui.text(frame, "", UDim2.fromScale(0.5, 0.865), UDim2.fromScale(0.8, 0.08), 40, { over = true, anchor = V2(0.5, 1) })
	-- Название: буквы с толщиной, как вырезанные на воротах.
	local title = Ui.box(frame, UDim2.fromScale(0.665, 0.71), UDim2.fromOffset(520, 110), V2(0.5, 0.5))
	for i, color in { Ui.INK, Ui.CREAM } do
		local label = Ui.text(title, "Race a Yeti", UDim2.fromOffset(0, if i == 1 then 4 else 0), UDim2.fromScale(1, 1), 100, { color = color })
		label.FontFace = Font.new("rbxasset://fonts/families/DenkOne.json")
		Ui.new("UIStroke", { Thickness = 4, Color = Ui.INK, ApplyStrokeMode = Enum.ApplyStrokeMode.Contextual }, label)
	end
	title.Visible = false
	gui.title, gui.titleScale = title, Ui.scale(title)
	gui.skip = Ui.button(frame, L.t("skip"), UDim2.new(1, -20, 1, -5), UDim2.fromOffset(Ui.wide(L.t("skip"), 28) + 64, 58), Ui.C.timber, Film.skip, { anchor = V2(1, 1), px = 28 })
end

local function stage()
	local folder = Instance.new("Folder")
	folder.Name = "Film"
	folder.Parent = Rig.root
	props = folder
	-- Тёплое пятно света под яйцом: видно, за чем он пришёл.
	local glow = Make.part(V3(0.12, 9, 9), LAIR * CFrame.new(NEST) * A(0, 0, pi / 2), Color3.fromHex("FFE3A0"), folder, nil, Enum.PartType.Cylinder)
	glow.Transparency, glow.CastShadow = 0.35, false
	local lamp = Instance.new("PointLight")
	lamp.Color, lamp.Range, lamp.Brightness, lamp.Parent = Color3.fromHex("FFD27A"), 14, 3, glow
	Make.emitter(glow, { color = Color3.fromHex("FFE9B8"), size = 0.5, life = 1.6, speed = 3, rate = 10 })
	Rig.static("nest", 1.5, LAIR * CFrame.new(NEST), nil, folder)
	-- Передний план первого кадра.
	Rig.static("snow_bit2", nil, LAIR * CFrame.new(-15.5, 0, -52) * A(0, 1, 0), nil, folder)
	-- Трещины: тёмные щели от ног в стороны.
	local ice = Make.part(V3(0.05, 0.05, 0.05), LAIR * CFrame.new(STAND), Color3.fromHex("3E6FA6"), folder)
	for i = 0, 5 do
		local a, long = i * 1.05 + 0.3, 2.4 + (i * 7 % 3) * 0.7
		local near = LAIR * CFrame.new(STAND) * A(0, a, 0)
		local bendy = near * CFrame.new(0, 0, -long) * A(0, if i % 2 == 0 then 0.6 else -0.6, 0)
		Make.part(V3(0.32, 0.12, long), near * CFrame.new(0, 0, -long / 2), ice.Color, ice)
		Make.part(V3(0.2, 0.12, long * 0.8), bendy * CFrame.new(0, 0, -long * 0.4), ice.Color, ice)
	end
	for _, line in ice:GetChildren() do
		(line :: BasePart).Transparency = 1
	end
	ice.Transparency = 1
	ground = ice

	-- Уголок глаза выходит из-под нижнего века у носа. На крупном плане его прикрывает шерстинка.
	lid = Make.part(V3(0.24, 0.13, 0.22), LAIR, Color3.fromHex("131525"), folder)
	yeti = Rig.new("yeti_king", Rig.heightFor("yeti_king", 26), nil, "normal", "yeti_king")
	local rig = yeti :: Rig.Rig
	rig.anim.onStep = function(at: Vector3, heavy: number)
		if shot >= 5 then
			Fx.shake(if shot == 5 then 0.5 else 0.25)
			Sound.play("step", 0.5, 0.9)
			Fx.burst(CFrame.new(at), 5, { color = Color3.new(1, 1, 1), size = 6, life = 0.7, speed = 18, smoke = true })
		end
	end
	egg = Rig.new("egg_snow", EGG)
	hold(LAIR * CFrame.new(NEST + V3(0, 0.5, 0)) * A(0, pi, 0))
	party = Party.new(Party.parse(TEAM), "sled_husky")
end

local function clean()
	Film.active, Camp.film = false, false
	(yeti :: any):destroy()
	if hero then
		hero.model:Destroy()
	end
	if props then
		props:Destroy()
	end
	gui.frame.Parent:Destroy()
	yeti, hero, props, ground, lid, gui, clods = nil, nil, nil, nil, nil, {}, {}
end

-- request: запрос на сервер, уходит в начале последнего кадра; done получает ответ и упряжку с яйцом, когда фильм убран.
function Film.play(request: () -> any, done: (any, any) -> ())
	ask, go, answer = request, done, nil
	clock, shot, since, seed = 0, 0, 0, os.clock() % 97
	Camp.film = true
	local char = Env.player.Character
	local root = char and char:FindFirstChild("HumanoidRootPart") :: BasePart?
	home = if root then root.CFrame else home
	hero = castDouble()
	-- Трасса первой погони всегда одна и та же. Строится под фильмом: в последнем кадре она уже видна, и на стыке ничего не выскакивает.
	Camp.far(false)
	TrackView.start(1, true)
	stage()
	screen()
	Film.active = true
	Film.update(0)
end

-- Пропуск: сразу к последнему кадру.
function Film.skip()
	if Film.active and shot < #SHOTS then
		clock = 0
		for i = 1, #SHOTS - 1 do
			clock += SHOTS[i].time
		end
	end
end

function Film.update(dt: number)
	if not Film.active then
		return
	end
	-- Настоящий персонаж не падает и не попадает в кадр.
	local char = Env.player.Character
	local root = char and char:FindFirstChild("HumanoidRootPart") :: BasePart?
	if root then
		root.Anchored = true
		root.CFrame = CFrame.new(0, -60, 120)
	end
	clock += dt
	local start, now = 0, #SHOTS
	for i, s in SHOTS do
		if clock < start + s.time or i == #SHOTS then
			now = i
			break
		end
		start += s.time
	end
	local cut = now ~= shot
	shot, since = now, clock - start
	local s = SHOTS[now]
	if cut then
		gui.title.Visible = false
		caption(nil)
		if s.enter then
			s.enter()
		end
	end
	TrackView.update(0, clock, dt)
	beast(dt)
	fall(dt)
	party:update(dt, 0, 0, 0, if shot >= 4 then 12 else 0, 0, if shot >= 4 then "panic" else "idle")
	s.play(since, dt, min(1, since / s.time), function(at: number): boolean
		return since >= at and (since - dt < at or cut)
	end)
	bars()
	if shot == #SHOTS and since >= s.time and answer then
		local f, r, crew = go, answer, party
		party, egg = nil, nil
		clean()
		if root then
			root.CFrame, root.Anchored = home, false
		end
		if f then
			f(r, crew)
		end
	end
end

return Film
