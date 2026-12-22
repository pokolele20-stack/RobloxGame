--!strict
-- Заезд на экране: шаг физики, сани, йети, камера, эффекты, конец заезда.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")
local Shared = ReplicatedStorage:WaitForChild("Shared")
local Sim = require(Shared:WaitForChild("Sim"))
local Balance = require(Shared:WaitForChild("Balance"))
local Zones = require(Shared:WaitForChild("Zones"))
local Track = require(Shared:WaitForChild("Track"))
local Weather = require(Shared:WaitForChild("Weather"))
local PetData = require(Shared:WaitForChild("PetData"))
local Net = require(ReplicatedStorage:WaitForChild("LihFolk"):WaitForChild("Net"))
local Env = require(script.Parent.Env)
local Rig = require(script.Parent.Rig)
local Animator = require(script.Parent.Animator)
local TrackView = require(script.Parent.TrackView)
local Party = require(script.Parent.Party)
local Path = require(script.Parent.Path)
local World = require(script.Parent.World)
local Fx = require(script.Parent.Fx)
local Sound = require(script.Parent.Sound)
local Controls = require(script.Parent.Controls)
local State = require(script.Parent.State)
local Hud = require(script.Parent.Hud)
local L = require(script.Parent.L10n)
local Ui = require(script.Parent.Ui)
local Make = require(script.Parent.Make)

local RunView = { active = false }

type Phase = "off" | "start" | "ride" | "caught" | "waiting"
local phase: Phase = "off"
local clock = 0
local sim: Sim.State? = nil
local party: any = nil
local yeti: Rig.Rig? = nil
local yetiX, yetiMood = 0, "run" :: Animator.Mood
local yetiSide = 1
local yetiD = 0 -- докуда хранитель уже расчистил дорогу
local ASIDE = 30 -- на сколько сбоку от саней бежит хранитель, когда догоняет
local camPos: Vector3?, camLook: Vector3? = nil, nil
local fov = 72
local counts = { near = 0, smash = 0 }
local acc = 0
local sledFling = 0
local roarUntil = 0
local guardId = ""
local guardIn = 0 -- 1 сразу после смены хранителя: выбегает сбоку
local bigger = 1
local recordAt = 0
local HERO_TEAM = "inferno_dragon:normal:16,astral_leviathan:normal:13,spirit_stag:normal:16,storm_wolf:normal:17"
-- Дикий зверь впереди. out: секунды с тех пор, как пойман или ушёл.
type Beastie = { rig: Rig.Rig, x: number, gap: number, ring: Frame, label: TextLabel, board: BillboardGui, out: number?, won: boolean }
local wild: Beastie? = nil

local function character(): (BasePart?, Humanoid?)
	local char = Env.player.Character
	if not char then
		return nil, nil
	end
	return char:FindFirstChild("HumanoidRootPart") :: BasePart?, char:FindFirstChildOfClass("Humanoid")
end

local function seat(on: boolean)
	local _, humanoid = character()
	if humanoid then
		humanoid.Sit = on
		humanoid:SetStateEnabled(Enum.HumanoidStateType.Jumping, not on)
		humanoid.WalkSpeed = if on then 0 else 28
		if not on then
			humanoid:ChangeState(Enum.HumanoidStateType.GettingUp)
		end
	end
end

local function hold(at: CFrame, velocity: Vector3)
	local root = character()
	if root then
		root.CFrame = at
		root.AssemblyLinearVelocity = velocity
		root.AssemblyAngularVelocity = Vector3.zero
	end
end

-- Хранитель мира выходит на трассу.
local function guard(zone: number)
	local z = Zones.list[zone]
	if z.guard == guardId and yeti then
		return
	end
	if yeti then
		yeti:destroy()
	end
	guardId = z.guard
	guardIn = 1
	local rig = Rig.new(guardId, Rig.heightFor(guardId, z.guardSize * bigger), nil, if bigger > 1 then "gold" else "normal", guardId)
	rig.anim.onStep = function(at: Vector3)
		local s = sim
		if phase == "ride" and s and s.lead < 70 then
			Fx.shake(1.3 * (1 - s.lead / 75))
			Sound.play("step", 0.5, 1.6 * (1 - s.lead / 80)) -- топот погони: чем ближе, тем громче
			Fx.burst(CFrame.new(at), 5, { color = Color3.new(1, 1, 1), size = 6, life = 0.6, speed = 18, smoke = true })
		end
	end
	yeti = rig
end

-- На сколько подпрыгнуть зверю в точке трассы: через пропасть, а если small, то и через препятствия.
local flight = false
local function over(s: Sim.State, d: number, x: number, half: number, small: boolean): number
	local up = 0
	for index = math.max(0, math.floor((d - 90) / Track.CHUNK)), math.floor((d + 24) / Track.CHUNK) do
		for _, item in Sim.chunk(s, index) do
			if item.kind == "gap" then
				local u = (d - item.d + 20) / ((item.move :: number) + 32)
				if u > 0 and u < 1 then
					up = math.max(up, 60 * u * (1 - u))
				end
			elseif small and (item.kind == "block" or item.kind == "roller" or item.kind == "drop" or item.kind == "bounce") and math.abs(item.d - d) < 19 and not s.taken[item.id] then
				if math.abs(Sim.itemX(item, s.t) - x) < item.r + half then
					up = math.max(up, 10.5 * (1 - ((d - item.d) / 19) ^ 2))
				end
			end
		end
	end
	return up
end

local function dropWild()
	if wild then
		wild.rig:destroy()
		wild = nil
	end
end

-- Дикий зверь выбежал на дорогу: над ним имя, редкость и кольцо приручения.
local function meet(s: Sim.State)
	dropWild()
	local w = s.wild :: Sim.Chase
	local pet = PetData.pets[w.pet]
	local rarity = PetData.RARITY[pet.rarity]
	local color = Color3.fromHex(rarity.color)
	local rig = Party.petRig(w.pet, "normal", 7 + pet.rarity * 1.7)
	local anchor = Make.anchor(CFrame.identity, rig.model)
	anchor.Name = "Board"
	local board = Ui.new("BillboardGui", { Size = UDim2.fromScale(20, 6), StudsOffsetWorldSpace = Vector3.new(0, 5, 0), AlwaysOnTop = true, LightInfluence = 0 }, anchor)
	local label = Ui.text(board, L.name(pet), UDim2.new(), UDim2.fromScale(1, 0.55), 30, { color = color })
	label.TextScaled = true
	local back, fill = Ui.bar(board, UDim2.fromScale(0.5, 0.62), UDim2.fromScale(0.8, 0.26), { rarity.color, "FFFFFF" }, Vector2.new(0.5, 0))
	back.BackgroundTransparency = 0.2
	wild = { rig = rig, x = 0, gap = w.gap, ring = fill, label = label, board = board, out = nil, won = false }
	Hud.pop(L.t("wild_near"), rarity.color, true)
	Sound.play("wild")
end

local function updateWild(dt: number, s: Sim.State)
	local v = wild
	if not v then
		return
	end
	local w = s.wild
	local mood: Animator.Mood = "run"
	if w then
		v.x, v.gap = w.x, w.gap
		v.ring.Size = UDim2.fromScale(w.meter, 1)
		mood = if w.meter > 0.5 then "panic" else "run"
	else
		local out = (v.out or 0) + dt
		v.out = out
		if v.won then
			-- Пойман: прыжком к саням.
			v.gap += (-party.length - v.gap) * (1 - math.exp(-dt * 4))
			v.x += (s.x - v.x) * (1 - math.exp(-dt * 5))
			mood = "joy"
		else
			v.gap += 190 * dt
			v.x += math.sign(v.x + 0.01) * 30 * dt
		end
		v.board.Enabled = false
		if out > 1.1 then
			dropWild()
			return
		end
	end
	local lift = if v.won then math.sin(math.min(1, (v.out or 0) / 0.9) * math.pi) * 14 else 0
	local ahead = s.d + party.length + v.gap
	lift = math.max(lift, over(s, ahead, v.x, v.rig.size.X / 2, true))
	local at = Path.frame(ahead, v.x, lift)
	Animator.step(v.rig, dt, at, if lift > 1.2 and mood ~= "joy" then "air" else mood, s.v)
	local board = v.rig.model:FindFirstChild("Board") :: BasePart?
	if board then
		board.CFrame = at * CFrame.new(0, v.rig.height, 0)
	end
end

function RunView.begin(intro: boolean, seed: number, stats: Balance.RunStats, done: { number }?)
	TrackView.start(seed, intro)
	sim = Sim.new(seed, stats, intro, done)
	-- Первый заезд везёт взятая взаймы легендарная упряжка: видно, к чему идти.
	party = Party.new(Party.parse(if intro then HERO_TEAM else Env.player:GetAttribute("Team") :: string?), if intro then "sled_husky" else (Env.player:GetAttribute("Sled") :: string?) or "sled_start");
	(party :: any).loud = true
	local event = ((Workspace:GetAttribute("YetiEvent") :: number?) or 0) > Workspace:GetServerTimeNow()
	bigger = if event then 1.25 else 1
	guardId = ""
	guard(1)
	guardIn = 0
	recordAt = if intro then 0 else (Env.player:GetAttribute("Best") :: number?) or 0
	counts = { near = 0, smash = 0 }
	yetiX, yetiD, sledFling, acc, clock = 0, 0, 0, 0, 0
	flight = false
	yetiMood = "roar"
	camPos, camLook = nil, nil
	phase = "start"
	RunView.active = true
	seat(true)
	World.zone(1)
	World.setEvent(event)
	if intro then
		World.weather("clear") -- первая погоня всегда при ясном небе
	end
	Hud.runStart(sim :: any, intro)
	Sound.play("roar")
	Sound.music("run")
end

local function stop()
	phase = "off"
	RunView.active = false
	TrackView.clear()
	if party then
		party:destroy()
		party = nil
	end
	if yeti then
		yeti:destroy()
		yeti = nil
	end
	dropWild()
	World.setEvent(false)
	World.weather(Weather.of((Workspace:GetAttribute("Window") :: number?) or 0).id)
	World.zone(1)
	seat(false)
	Hud.runEnd()
	Sound.ride(nil)
	Sound.music("camp")
end
RunView.stop = stop

-- Отправляет итог и возвращает в лагерь.
local function finish()
	local s = sim :: Sim.State
	phase = "waiting"
	local result = Net.Request("Run.Finish", s.d, s.coins, s.eggs, counts.near, counts.smash, s.coinCount, s.got, s.topCombo, s.lost or 0)
	Hud.fade(function()
		stop()
		local root = character()
		if root then
			root.CFrame = State.campSpawn()
			root.AssemblyLinearVelocity = Vector3.zero
		end
	end)
	Hud.result(if result.ok then result.data else nil, s)
end

function RunView.revive()
	if phase ~= "caught" and phase ~= "waiting" then
		return
	end
	Sim.revive(sim :: Sim.State)
	phase = "ride"
	sledFling = 0
	yetiMood = "run"
	Sound.bend(1)
	Hud.closeRevive()
	Hud.pop(L.t("saved"), "7CFF5C", true)
	Sound.play("nitro")
	Fx.shake(2)
end

local function caught()
	phase = "caught"
	clock = 0
	yetiMood = "roar"
	Sound.play("roar")
	Sound.play("caught")
	Sound.ride(nil)
	Sound.bend(0.55)
	Fx.shake(5)
	Hud.flash("FF3D4F")
	task.spawn(function()
		task.wait(1.1)
		if phase ~= "caught" then
			return
		end
		-- Окно спасения: 6 секунд. Покупка или бесплатное спасение вызывают RunView.revive через сервер.
		if Hud.askRevive(sim :: Sim.State) then
			-- Покупка открыта: ждём ответа Roblox, йети держит сани.
			return
		end
		if phase == "caught" then
			finish()
		end
	end)
end

-- Покупка спасения закрыта без оплаты.
function RunView.giveUp()
	if phase == "caught" then
		finish()
	end
end

local function react(s: Sim.State, events: { Sim.Event })
	for _, e in events do
		local item = e.item
		if e.kind == "coin" and item then
			local at = TrackView.take(item.id)
			if at then
				Fx.coin(at)
			end
			Sound.play("coin", 1.4 + math.min(0.6, (s.coinCount % 12) * 0.05))
			Hud.coin()
		elseif e.kind == "egg" and item then
			local at = TrackView.take(item.id)
			if at then
				Fx.burst(at, 26, { color = Color3.fromHex("FFF27A"), color2 = Color3.fromHex("FF8AF0"), size = 2.6, life = 0.8, speed = 34 })
			end
			Sound.play("egg")
			Hud.pop(L.t("egg_found"), "FFE04A", true)
			Fx.shake(0.8)
		elseif e.kind == "near" then
			counts.near += 1
			Sound.play("near", 1 + math.min(1, (e.value or 1) * 0.06))
			Hud.combo(e.value or 1)
		elseif e.kind == "wild" then
			meet(s)
		elseif e.kind == "tamed" and wild then
			local caught = wild :: Beastie
			caught.won = true
			Sound.play("tame")
			Hud.pop(L.t("tamed"), "B8FF3D", true)
			Hud.flash("B8FF3D")
			Fx.burst(caught.rig:node("Body"), 40, { color = Color3.fromHex("B8FF3D"), color2 = Color3.fromHex("FFE04A"), size = 3, life = 0.9, speed = 44 })
			Fx.shake(1.5)
		elseif e.kind == "escaped" then
			Hud.pop(L.t("escaped"), "FF8A7A")
		elseif e.kind == "rage" and item then
			TrackView.take(item.id)
			Sound.play("nitro")
			Hud.pop(L.t("rage"), "FF7A3D", true)
			Hud.flash("FF9A3D")
			Fx.shake(3)
		elseif (e.kind == "shield_up" or e.kind == "magnet_up") and item then
			TrackView.take(item.id)
			Sound.play("egg")
			Hud.pop(L.t(e.kind), if e.kind == "shield_up" then "8FC8FF" else "FFE04A", true)
		elseif e.kind == "mud" then
			Sound.play("land", 0.7)
			Hud.pop(L.t("mud"), "D9A86B")
		elseif e.kind == "bounce" and item then
			flight = true
			TrackView.take(item.id)
			Sound.play("jump", 0.7)
			Hud.pop(L.t("fly"), "FFFFFF", true)
		elseif e.kind == "smash" and item then
			counts.smash += 1
			local at = TrackView.take(item.id)
			Fx.smash(at or party.frame, Zones.list[item.zone].edge, party.frame.LookVector * s.v)
			Sound.play("smash")
			Fx.shake(2)
			Hud.pop(L.t("smash"), "FF9A3D")
		elseif (e.kind == "crash" or e.kind == "shield") and item then
			local at = TrackView.take(item.id)
			Fx.smash(at or party.frame, Zones.list[item.zone].edge, party.frame.LookVector * s.v)
			Sound.play("crash")
			Fx.shake(if e.kind == "crash" then 4.5 else 2)
			if e.kind == "crash" then
				Hud.combo(0)
				Hud.flash("FF3D4F")
				yetiMood = "roar"
				roarUntil = clock + 0.9
				Sound.play("roar", 1.2)
			else
				Hud.pop(L.t("shield"), "8FE3FF")
			end
		elseif e.kind == "boost" then
			Sound.play("boost")
			Hud.pop(L.t("boost"), "5CFFF2")
			Fx.shake(1)
		elseif e.kind == "ramp" then
			flight = true
			Sound.play("jump", 0.8)
			Hud.pop(L.t("fly"), "FFFFFF", true)
		elseif e.kind == "jump" then
			Sound.play("jump")
		elseif e.kind == "land" then
			flight = false
			Sound.play("land")
			Fx.burst(party.frame, 16, { color = Color3.new(1, 1, 1), size = 3, life = 0.5, speed = 24, smoke = true })
			Fx.shake(1)
		elseif e.kind == "nitro" then
			Sound.play("nitro")
			Hud.pop(L.t("nitro"), "FF6BF2", true)
			Fx.shake(2.5)
		elseif e.kind == "zone" then
			World.zone(e.value :: number)
			guard(e.value :: number)
			yetiMood = "roar"
			roarUntil = clock + 1.2
			Sound.play("roar", 0.9)
			Hud.zone(e.value :: number)
			Sound.play("zone")
		elseif e.kind == "caught" then
			caught()
		elseif e.kind == "finish" then
			Sound.play("win")
			task.spawn(finish)
		end
	end
end

-- Хранитель не обегает препятствия, а сносит их.
local function trample(s: Sim.State, from: number, to: number)
	for index = math.max(0, math.floor(from / Track.CHUNK)), math.floor(math.max(0, to) / Track.CHUNK) do
		for _, item in Sim.chunk(s, index) do
			if item.d > from and item.d <= to and (item.kind == "block" or item.kind == "drop") and math.abs(item.x - yetiX) < 15 then
				local at = TrackView.take(item.id)
				if at then
					Fx.smash(at, Zones.list[item.zone].edge, party.frame.LookVector * s.v * 0.6)
					Sound.play("smash", 0.7, 0.6)
				end
			end
		end
	end
end

local function camera(dt: number, s: Sim.State)
	local cam = Env.camera()
	cam.CameraType = Enum.CameraType.Scriptable
	local k = 1 - math.exp(-dt * 9)
	local pos: Vector3, look: Vector3
	if phase == "start" then
		-- Старт: камера впереди саней, виден йети за спиной, потом облёт за сани.
		local t = math.clamp(clock / 1.9, 0, 1)
		local e = t * t * (3 - 2 * t)
		local front = Path.frame(s.d + 34, 13, 7)
		local back = Path.frame(s.d - 29, 0, 25)
		pos = front.Position:Lerp(back.Position, e) + Vector3.new(math.sin(e * math.pi) * 30, 4 * math.sin(e * math.pi), 0)
		look = Path.frame(s.d - 20, 0, 11).Position:Lerp(Path.frame(s.d + 30, 0, 1).Position, e)
		k = 1
	elseif phase == "caught" or phase == "waiting" then
		local a = clock * 0.35
		local at = Path.frame(s.d - 6, s.x, 0)
		pos = (at * CFrame.new(math.cos(a) * 34 + 6, 13, math.sin(a) * 20 - 34)).Position
		look = (at * CFrame.new(0, 13, 2)).Position
		k = 1 - math.exp(-dt * 5)
	else
		-- Чем ближе хранитель, тем дальше камера: он входит в кадр сбоку, дорога и сани остаются открыты.
		local danger = math.clamp((58 - s.lead) / 50, 0, 1)
		local back = 29 + danger * 25
		local high = 25 + danger * 3
		local clear = math.max(0, ASIDE - (yetiX - s.x) * yetiSide) -- хранителю не хватило места сбоку: камера отходит в другую сторону
		pos = Path.frame(s.d - back, s.x * (0.62 + danger * 0.38) - yetiSide * clear * danger, high + s.y * 0.35).Position
		look = Path.frame(s.d + 30, s.x * 0.5, 1 + s.y * 0.6).Position
	end
	camPos = if camPos then camPos:Lerp(pos, if phase == "ride" then 1 - math.exp(-dt * 16) else k) else pos
	camLook = if camLook then camLook:Lerp(look, if phase == "ride" then 1 - math.exp(-dt * 14) else k) else look
	local wantFov = 70 + math.clamp((s.v - 60) / 140, 0, 1) * 14 + (if s.nitro > 0 then 14 elseif s.boost > 0 then 7 else 0)
	fov += (wantFov - fov) * (1 - math.exp(-dt * 5))
	cam.FieldOfView = fov
	cam.CFrame = CFrame.lookAt(camPos :: Vector3, camLook :: Vector3) * CFrame.Angles(0, 0, -s.vx / 1500) * Fx.shakeOffset(dt)
end

function RunView.update(dt: number)
	if phase == "off" or not sim then
		return
	end
	local s = sim :: Sim.State
	clock += dt
	local mood: Animator.Mood = "run"
	if phase == "start" then
		mood = if clock < 0.7 then "idle" else "panic"
		if clock > 1.9 then
			phase = "ride"
			yetiMood = "run"
			Hud.pop(L.t("run"), "FFE04A", true)
			Fx.shake(1.5)
		end
	elseif phase == "ride" then
		-- Физика идёт ровными шагами 1/60, чтобы итог не зависел от частоты кадров.
		acc = math.min(acc + dt, 0.1)
		local input = Controls.read()
		while acc >= 1 / 60 and phase == "ride" do
			acc -= 1 / 60
			react(s, Sim.step(s, 1 / 60, input))
			input.jump, input.nitro = false, false
		end
		if s.slow > 0.45 then
			mood = "trip"
		elseif s.lead < 42 then
			mood = "panic"
		end
	else
		mood = "trip"
	end

	TrackView.update(s.d, s.t)
	updateWild(dt, s)
	if recordAt > 200 and s.d > recordAt then
		recordAt = 0
		Hud.pop(L.t("record"), "FFE04A", true)
		Sound.play("win")
		for side = -1, 1, 2 do
			Fx.burst(Path.frame(s.d + 12, side * 24, 8), 40, { color = Color3.fromHex("FFE04A"), color2 = Color3.fromHex("FF6BF2"), size = 2.6, life = 1.2, speed = 60, gravity = 40 })
		end
	end
	if phase == "caught" or phase == "waiting" then
		-- Хранитель схватил сани, держит перед мордой и трясёт.
		sledFling += (1 - sledFling) * (1 - math.exp(-dt * 6))
		party:update(dt, s.d, s.x, 0, 0, 0, mood)
		local head = (yeti :: Rig.Rig):node("Head").Position
		local ground = Path.frame(s.d, s.x, 0)
		local grip = ground:PointToObjectSpace(head) + Vector3.new(0, -1, -7)
		party.frame = ground * CFrame.new(Vector3.zero:Lerp(grip, sledFling)) * CFrame.Angles(0.25 * math.sin(clock * 11), 0.4 * math.sin(clock * 3), 0.35 * math.sin(clock * 9))
		party.sled:place(party.frame)
	else
		party:setFire(s.nitro > 0 or s.boost > 0.2)
		party:update(dt, s.d, s.x, s.y, if phase == "start" then 30 else s.v, s.vx, mood, function(d: number, x: number, half: number): number
			return over(s, d, x, half, true)
		end, flight)
		Sound.ride(if phase == "start" then 30 else s.v, s.y > 0.4)
	end
	hold(party:seatFrame() * CFrame.new(0, 1.6, 0), if phase == "ride" then party.frame.LookVector * s.v else Vector3.zero)

	if yeti then
		local lead = if phase == "start" then 46 - clock * 4 elseif phase == "ride" then math.max(s.lead, 10) else 10
		local held = phase == "caught" or phase == "waiting"
		-- Сбоку от саней, со свободной стороны. Сторону меняет только далеко за камерой, чтобы не пробежать перед ней.
		if math.abs(s.x) > 6 and lead > 64 then
			yetiSide = -math.sign(s.x)
		end
		local aside = if held then 0 else yetiSide * ASIDE * math.clamp((95 - lead) / 40, 0, 1)
		guardIn = math.max(0, guardIn - dt / 1.3)
		local want = if held then s.x else math.clamp(s.x + aside, -Balance.TRACK_HALF - 8, Balance.TRACK_HALF + 8)
		yetiX += (want - yetiX) * (1 - math.exp(-dt * (if held then 10 else 3)))
		if phase == "ride" then
			if clock > roarUntil then
				yetiMood = if s.lead < 34 then "grab" else "run"
			end
		elseif held then
			yetiMood = if clock < 0.5 then "grab" else "joy"
		end
		local behind = s.d - lead - (if held then 0 else 4) - guardIn * 30
		if phase == "ride" then
			if lead < 70 then
				trample(s, yetiD, behind + 8)
			end
			yetiD = behind + 8
		end
		local at = Path.frame(behind, yetiX + yetiSide * guardIn * guardIn * 60, over(s, behind, yetiX, 0, false) - 0.2)
		Animator.step(yeti, dt, at, yetiMood, if held or phase == "start" then 0 else s.v * 1.1)
	end
	camera(dt, s)
	Hud.run(s, dt)
end

return RunView
