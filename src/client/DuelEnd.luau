--!strict
-- Награждение: пьедестал в мире победителя. Он запрыгивает на верх и поднимает кубок, его звери пляшут,
-- второй хлопает, его упряжка глядит на победителя.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shared = ReplicatedStorage:WaitForChild("Shared")
local Animator = require(script.Parent.Animator)
local DuelRider = require(script.Parent.DuelRider)
local DuelTrack = require(script.Parent.DuelTrack)
local Env = require(script.Parent.Env)
local Fx = require(script.Parent.Fx)
local Make = require(script.Parent.Make)
local Party = require(script.Parent.Party)
local Path = require(script.Parent.Path)
local Rig = require(script.Parent.Rig)
local Sound = require(script.Parent.Sound)
local World = require(script.Parent.World)
local Zones = require(Shared:WaitForChild("Zones"))

local DE = {}
type Beast = { rig: Rig.Rig, at: CFrame, win: boolean, seed: number }
type Star = { rider: DuelRider.Rider?, from: CFrame, to: CFrame, win: boolean, at: number }
local stage: Folder? = nil
local beasts: { Beast } = {}
local stars: { Star } = {}
local cup: Model? = nil
local clock = 0
local done: { [string]: boolean } = {}
local draw = false
local HERE = 60 -- место на дороге
local TOP, SECOND = Vector3.new(0, 6, 0), Vector3.new(8.6, 4.2, 0) -- ступень «2» слева от зрителя

local GOLD, PALE = Color3.fromHex("FFB81F"), Color3.fromHex("FFE27A")
-- Золотой кубок из цилиндров и шаров, высота 3.
local function goblet(parent: Instance): Model
	local m = Instance.new("Model")
	local function add(size: Vector3, at: CFrame, color: Color3, shape: Enum.PartType?)
		Make.part(size, at, color, m, nil, shape)
	end
	local up = CFrame.Angles(0, 0, math.pi / 2)
	add(Vector3.new(0.4, 1.5, 1.5), CFrame.new(0, 0.2, 0) * up, GOLD, Enum.PartType.Cylinder)
	add(Vector3.new(0.7, 0.45, 0.45), CFrame.new(0, 0.7, 0) * up, PALE, Enum.PartType.Cylinder)
	add(Vector3.one * 1.9, CFrame.new(0, 1.75, 0), GOLD, Enum.PartType.Ball)
	add(Vector3.new(0.95, 2.1, 2.1), CFrame.new(0, 2.25, 0) * up, GOLD, Enum.PartType.Cylinder)
	add(Vector3.new(0.3, 2.35, 2.35), CFrame.new(0, 2.75, 0) * up, PALE, Enum.PartType.Cylinder)
	for side = -1, 1, 2 do -- ручки: три звена дугой
		for _, r in { { 1.2, 2.45, 0.9 }, { 1.55, 2, 0 }, { 1.2, 1.55, -0.9 } } do
			add(Vector3.new(0.28, 0.75, 0.28), CFrame.new(side * r[1], r[2], 0) * CFrame.Angles(0, 0, side * r[3]), PALE)
		end
	end
	m.WorldPivot = CFrame.identity
	m.Parent = parent
	return m
end

function DE.clear()
	for _, b in beasts do
		b.rig:destroy()
	end
	for _, s in stars do
		if s.rider then
			DuelRider.destroy(s.rider)
		end
	end
	beasts, stars, cup = {}, {}, nil
	if stage then
		stage:Destroy()
		stage = nil
	end
	World.stage = nil
end

-- side: { who: Model?, team: атрибут Team, world }. winner: 1 я, 2 соперник, 0 ничья.
function DE.start(sides: { { who: Model?, team: { Party.Member } } }, world: number, winner: number)
	DE.clear()
	DuelTrack.stage(world)
	World.zone(world)
	DuelTrack.on(1)
	local folder = Instance.new("Folder")
	folder.Parent = Rig.root
	stage = folder
	clock, draw = 0, winner == 0
	table.clear(done)
	local mid = Path.frame(HERE, 0, 0.1)
	Rig.static("podium", nil, mid, nil, folder)
	-- Тёплый фонарь перед пьедесталом: в ночных мирах без него лиц не видно. Имя то же, что у лампы Бо: запись движения знает её.
	local z = Zones.list[world]
	local night = z.clock > 17.5 or z.clock < 6.5
	local lamp = Make.part(Vector3.one, mid * CFrame.new(-3, 15, -15), Color3.new(), folder)
	lamp.Name, lamp.Transparency = "BoLamp", 1
	local light = Instance.new("PointLight")
	light.Color, light.Range, light.Brightness, light.Shadows = Color3.fromHex("FFE2B0"), 44, if night then 1.5 else 0, false
	light.Parent = lamp
	for i, side in sides do
		local win = winner == i or winner == 0
		-- Победитель идёт на верх, второй на ступень рядом. При ничьей оба на верху, плечом к плечу.
		local spot = if draw then TOP + Vector3.new(if i == 1 then -1.7 else 1.7, 0, 0) elseif win then TOP else SECOND
		-- Победитель и его звери справа от зрителя, второй слева: там же ляжет лист итога, и пляску он не закроет.
		local flank = if draw then (if i == 1 then -1 else 1) elseif win then -1 else 1
		local start = CFrame.new(flank * 5, 0, -10)
		table.insert(stars, { rider = DuelRider.new(side.who), from = mid * start, to = mid * CFrame.new(spot), win = win, at = if win then 0.45 else 0.75 })
		-- Звери встают дугой со своей стороны, крупные дальше.
		local along = 12.5
		for k = 1, math.min(3, #side.team) do
			local pet = side.team[k]
			local reach = Party.reach(pet, 5.6, 0.7)
			local rig = Party.petRig(pet.s, pet.m, math.min(reach, 8.6), 13, pet.g)
			local half = math.max(rig.size.X, (rig.full or rig.size).X * 0.75) / 2
			along += half
			local at = mid * CFrame.new(flank * along, -0.1, 2 - (k - 1) * 3.5)
			along += half + 1.5
			-- Морды к зрителю и чуть к середине.
			table.insert(beasts, { rig = rig, at = at * CFrame.Angles(0, flank * 0.42, 0), win = win, seed = k * 1.7 + i })
		end
	end
	if not draw then
		cup = goblet(folder);
		(cup :: Model):PivotTo(CFrame.new(0, -300, 0))
	end
	DuelTrack.on()
	Sound.ride(nil)
	Sound.music("camp")
end

local function once(name: string): boolean
	local new = not done[name]
	done[name] = true
	return new
end
local function ease(u: number): number
	u = math.clamp(u, 0, 1)
	return u * u * (3 - 2 * u)
end

local JUMP = 0.62
function DE.update(dt: number)
	if not stage then
		return
	end
	clock += dt
	DuelTrack.update(dt, { d = HERE, t = clock })
	DuelTrack.on(1)
	local mid = Path.frame(HERE, 0, 0.1)
	for i, s in stars do
		local r = s.rider
		local u = math.clamp((clock - s.at) / JUMP, 0, 1)
		local since = clock - s.at - JUMP
		-- Приземлился: пыль, звук и отскок в коленях.
		if u >= 1 and once("land" .. i) then
			Fx.burst(s.to, 12, { color = Color3.new(1, 1, 1), size = 2, life = 0.5, speed = 12, smoke = true })
			Sound.play("land", if s.win then 1 else 1.15)
			if s.win and once("cheer") then
				Sound.play("win")
				for side = -1, 1, 2 do
					Fx.burst(mid * CFrame.new(side * 7, 9, 1), 34, { color = Color3.fromHex("FFE04A"), color2 = Color3.fromHex("FF6BF2"), size = 1.5, life = 1.5, speed = 34, gravity = 28 })
				end
			end
		end
		if r then
			local flat = s.from.Position:Lerp(s.to.Position, ease(u))
			local base = s.from.Position.Y + (s.to.Position.Y - s.from.Position.Y) * math.min(1, u * 1.5)
			local at = CFrame.new(flat.X, base, flat.Z) * s.to.Rotation
			local arc = 3.4 * 4 * u * (1 - u)
			if u <= 0 then
				local dip = ease((clock - s.at + 0.3) / 0.3)
				DuelRider.stand(r, dt, at, { hip = 0.75 * dip, knee = 1.4 * dip, lean = 0.4 * dip, arm = -0.7 * dip })
			elseif u < 1 then
				DuelRider.stand(r, dt, at, { hip = 0.7 * (1 - u), knee = 1.1 * (1 - u) + 0.2, arm = 2.4, splay = 0.4 }, 0, arc)
			else
				local dip = math.exp(-since * 7)
				local sink = { hip = 0.9 * dip, knee = 1.7 * dip }
				local neck = 0
				if s.win then
					-- Кубок над головой, раз в секунду с небольшим подпрыгивает от радости.
					local beat = (since % 1.15) / 1.15
					local hop = if since > 0.7 and beat < 0.42 then 4 * (beat / 0.42) * (1 - beat / 0.42) * 0.85 else 0
					local squat = if since > 0.7 then math.max(0, 1 - math.abs(beat - 0.96) / 0.1) + math.max(0, 1 - math.abs(beat - 0.47) / 0.08) else 0
					DuelRider.stand(r, dt, at, { hip = sink.hip + 0.45 * squat, knee = sink.knee + 0.85 * squat, arm = 2.85, fold = 0.35, splay = 0.12, neck = 0.18, turn = 0.35 * math.sin(clock * 1.1) }, if draw then 0.22 else 0, hop)
				else
					-- Хлопает и поглядывает на победителя.
					local clap = math.sin(clock * 9)
					neck = if (clock * 0.32) % 1 < 0.6 then 0.75 else 0.1
					DuelRider.stand(r, dt, at, { hip = sink.hip + 0.04, knee = sink.knee + 0.08, arm = 1.15 + 0.06 * clap, fold = 1.0, splay = -0.28 + 0.2 * clap, neck = 0.12, turn = neck, lean = 0.05 })
				end
			end
			if s.win and cup and not draw then
				local grow = ease((clock - s.at - JUMP * 0.6) / 0.25)
				local head = r.d.root.CFrame * CFrame.new(0, 2.35, -0.55) * CFrame.Angles(-0.1, 0, 0.06 * math.sin(clock * 5))
				if grow > 0 then
					(cup :: Model):PivotTo(head)
				end
				if grow > 0 and once("cup") then
					Fx.burst(head, 18, { color = GOLD, color2 = Color3.new(1, 1, 1), size = 1.2, life = 0.7, speed = 14 })
				end
			end
		end
	end
	for _, b in beasts do
		local anim = b.rig.anim
		local mood: Animator.Mood = "idle"
		if b.win then
			-- Победители пляшут по очереди, а не строем, между прыжками рычат и встряхиваются.
			local lap = (clock * 0.42 + b.seed * 0.31) % 1
			mood = if clock > 0.9 and lap < 0.62 then "joy" else "idle"
		else
			-- Вторые живые: смотрят на победителя, роют снег, встряхиваются.
			anim.tweak = function(o: any)
				o.look += 0.5 * ease((clock - 1) / 0.6) * (if (clock * 0.21 + b.seed) % 1 < 0.7 then 1 else -0.2)
			end
		end
		Animator.step(b.rig, dt, b.at, mood, 0)
	end
	-- Камера спереди: подъезжает и понемногу облетает. Лист итога слева, поэтому пьедестал правее середины.
	local view = Env.view()
	local a = -0.3 + 0.34 * ease(clock / 7) + 0.05 * math.sin(clock * 0.35)
	local back = 27 + 10 * (1 - ease(clock / 1.7)) + 5 * ease((clock - 1.7) / 1.1)
	local shift = -8.5 * ease((clock - 1.7) / 1.1) * math.clamp(view.X / view.Y / 1.7, 0.8, 1.25)
	local eye = mid * CFrame.Angles(0, a, 0) * Vector3.new(0, 7.5, -back)
	local at = CFrame.lookAt(eye, (mid * CFrame.new(0, 7.8, 0)).Position)
	local cam = Env.camera()
	cam.CameraType, cam.FieldOfView = Enum.CameraType.Scriptable, 58
	cam.CFrame = at * CFrame.new(shift, 0, 0) * Fx.shakeOffset(dt)
	DuelTrack.on()
end

return DE
