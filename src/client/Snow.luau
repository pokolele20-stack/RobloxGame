--!strict
-- Снежки в лагере: выбор цели, бросок, полёт, попадание, снеговики и пинки. Решает сервер (Game/Snow), здесь всё видно и слышно.
-- Свой бросок начинается сразу, не дожидаясь ответа: сервер потом только поправляет, куда летит.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local StarterPlayer = game:GetService("StarterPlayer")
local UserInputService = game:GetService("UserInputService")
local Workspace = game:GetService("Workspace")
local Rules = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Snow"))
local Net = require(ReplicatedStorage:WaitForChild("LihFolk"):WaitForChild("Net"))
local CampBo = require(script.Parent.CampBo)
local Env = require(script.Parent.Env)
local Fx = require(script.Parent.Fx)
local Hud = require(script.Parent.Hud)
local L = require(script.Parent.L10n)
local Move = require(script.Parent.SnowMove)
local Man = require(script.Parent.SnowMan)
local Sound = require(script.Parent.Sound)
local State = require(script.Parent.State)
local Trail = require(script.Parent.SnowTrail)
local Ui = require(script.Parent.Ui)
local Walk = require(script.Parent.Walk)

local Snow = { under = nil :: ((number) -> ())? }
local V3 = Vector3.new
local FLAT = V3(1, 0, 1)
local BO = CampBo.AT * V3(0, 25, -13) -- куда в него попадают: шерсть на груди
local WIDE = math.cos(math.rad(52)) -- цель выбирается перед камерой
local CLOSE = 14 -- а рядом с любой стороны
local BALL, BIG, BO_BALL = 1.15, 10, 4.4

type Hit = { to: number, from: number?, by: string?, name: string?, n: number, frozen: boolean? }
type Flight = { from: number, to: number, part: BasePart, size: number, start: Vector3, aim: Vector3, t: number, wind: number, clock: number, gone: boolean, sure: boolean, v: Vector3?, hit: Hit? }
type Kick = { to: number, way: Vector3, left: number }
local flights: { Flight } = {}
local kicks: { Kick } = {}
local men: { [Player]: { man: Man.Man, parts: { BasePart }, faces: { Decal }, till: number, char: Model } } = {}
local ready = 0 -- когда снова можно бросать
local foe: number? = nil -- кто попал последним: месть вперёд остальных
local target: number? = nil
local kind: string? = nil
local held: { hum: Humanoid }? = nil
local roll: { t: number, way: Vector3 }? = nil
local face: { char: Model, to: Vector3, left: number }? = nil
local look = 0
local pressed = 0
local quiet = false -- уехал: свой снеговик исчез, пока сервер это не подтвердит

local function find(id: number): Player?
	for _, player in Env.players() do
		if player.UserId == id then
			return player
		end
	end
	return nil
end
local function rootOf(player: Player?): (BasePart?, Humanoid?)
	local char = player and player.Character
	local root = char and char:FindFirstChild("HumanoidRootPart") :: BasePart?
	return root, if char then char:FindFirstChildOfClass("Humanoid") else nil
end
local function feet(root: BasePart, hum: Humanoid?): Vector3
	return root.Position - V3(0, root.Size.Y / 2 + (if not hum then 2 elseif hum.RigType == Enum.HumanoidRigType.R6 then 2 else hum.HipHeight), 0)
end
local function here(player: Player): boolean
	return player:GetAttribute("Running") ~= true
end
local function frozen(player: Player): boolean
	-- Срок вышел, а сервер ещё не ответил: снеговик стоит, пока отметку не снимут.
	return ((player:GetAttribute("Snowman") :: number?) or 0) > Workspace:GetServerTimeNow() - 1.5
end
function Snow.frozen(): boolean
	return men[Env.player] ~= nil
end

-- Поворачивает своего персонажа к цели, пока идёт замах.
local function turn(to: Vector3)
	local char = Env.player.Character
	if char and Env.player:GetAttribute("Mount") == nil then -- верхом корпус ведёт зверь
		face = { char = char, to = to, left = 0.42 }
	end
end

-- Всплеск снега там, куда прилетело.
local function splat(at: Vector3, big: number, floor: number)
	big = if big > 2 then 2 * (big / 2) ^ 0.55 else big -- комья Бо огромные: иначе снег закрывал бы весь экран
	Man.puff(at, big)
	Man.chunks(at, math.floor(4 + big * 3), 13 + 5 * big, 0.5 * big, floor)
end

local function launch(from: number, to: number, aim: Vector3, t: number, wind: number, big: boolean?, sure: boolean)
	local size = if big then BIG elseif from == Rules.BO then BO_BALL else BALL
	local part = Man.ball(size)
	part.Size *= 0.02
	table.insert(flights, { from = from, to = to, part = part, size = size, start = aim, aim = aim, t = t, wind = wind, clock = 0, gone = false, sure = sure })
end

local function hold(on: boolean)
	local _, hum = rootOf(Env.player)
	if on and hum and not held then
		held = { hum = hum }
		hum.WalkSpeed, hum.JumpPower, hum.JumpHeight, hum.AutoRotate = 0, 0, 0, false
	elseif not on and held then
		local h = held
		held, roll = nil, nil
		if h.hum.Parent then
			-- Обычные числа, а не прежние: слепить могли на льду или лежащего, там скорость и прыжок другие.
			h.hum.JumpPower, h.hum.JumpHeight, h.hum.AutoRotate = StarterPlayer.CharacterJumpPower, StarterPlayer.CharacterJumpHeight, true
			if h.hum.WalkSpeed == 0 and not h.hum.Sit then
				h.hum.WalkSpeed = 28
			end
		end
	end
end

-- Настоящее тело прячется целиком, вместо него снеговик.
local function veil(m: { parts: { BasePart }, faces: { Decal } }, on: number)
	for _, part in m.parts do
		part.LocalTransparencyModifier = on
	end
	for _, decal in m.faces do
		decal.LocalTransparencyModifier = on
	end
end
local function melt(player: Player, loud: boolean)
	local m = men[player]
	men[player] = nil
	veil(m, 0)
	if player == Env.player then
		hold(false)
	end
	if not loud then
		m.man:destroy()
		return
	end
	m.man:burst()
	Sound.play("snow_out", nil, if player == Env.player then 1 else 0.5)
	Move.play(player.Character, "shiver")
	local root = rootOf(player)
	if player == Env.player and root then
		root.AssemblyLinearVelocity = V3(0, 34, 0)
		Fx.shake(0.8)
	end
end
local function freeze(player: Player, char: Model, root: BasePart, hum: Humanoid?, till: number)
	local _, yaw = root.CFrame:ToOrientation()
	local man = Man.new(char, CFrame.new(feet(root, hum)) * CFrame.Angles(0, yaw, 0))
	local parts, faces = {}, {}
	for _, o in char:GetDescendants() do
		if o:IsA("BasePart") then
			table.insert(parts, o)
		elseif o:IsA("Decal") then
			table.insert(faces, o)
		end
	end
	men[player] = { man = man, parts = parts, faces = faces, till = till, char = char }
	Sound.play("snow_man", nil, if player == Env.player then 1 else 0.55)
	if player == Env.player then
		hold(true)
		Fx.shake(1.2)
	end
end

local function hurt(hit: Hit)
	local player = find(hit.to)
	local root = rootOf(player)
	if not player or not root then
		return
	end
	local mine = player == Env.player
	local from = if hit.from == Rules.BO then BO elseif hit.from then (function(): Vector3?
		local r = rootOf(find(hit.from :: number))
		return if r then r.Position else nil
	end)() else nil
	if hit.frozen then
		if mine then
			Hud.pop(L.t("snow_you", hit.by or L.t("big_bo")), "snow_hero")
		elseif hit.by == Env.player.DisplayName then
			Hud.pop(L.t("snow_made", hit.name or ""), "snow_hero")
		end
		return
	end
	local way = if from then (root.Position - from) * FLAT else root.CFrame.LookVector * -1
	if mine then
		foe = hit.from
		Fx.shake(0.7)
	end
	Move.play(player.Character, "hit", if way.Magnitude > 0.1 then way.Unit else Vector3.zAxis)
	Man.stick(player.Character :: Model, from or root.Position - way, 2 + hit.n)
end

local function fly(f: Flight, dt: number): boolean
	f.clock += dt
	local part = f.part
	local to = rootOf(find(f.to))
	local spin = CFrame.Angles(f.clock * 11, f.clock * 7, 0)
	if f.clock < f.wind then
		-- Ещё в руке: снежок лепится и растёт.
		if f.from == Rules.BO then
			local at, grown = CampBo.ball(f.size / 2)
			part.Size = Vector3.one * f.size * grown
			part.CFrame = CFrame.new(at)
			f.start = at
			return true
		end
		local char = (find(f.from) :: any) and (find(f.from) :: Player).Character
		local at = char and Move.hand(char) or nil
		if not at then
			return false
		end
		local k = math.min(1, f.clock / (f.wind * 0.45))
		part.Size = Vector3.one * f.size * math.max(0.02, k * (2 - k))
		part.CFrame = CFrame.new(at) * spin
		f.start = at
		return true
	end
	if not f.gone then
		f.gone = true
		local trail = part:FindFirstChildOfClass("Trail")
		if trail then
			trail.Enabled = true
		end
		part.Size = Vector3.one * f.size
		Sound.play("snow_throw", if f.size > 4 then 0.6 else nil, if f.from == Env.player.UserId then 1 else 0.5)
	end
	local floor = f.aim.Y - 3
	if f.v then
		-- Мимо: летит дальше и падает в снег.
		f.v -= V3(0, 110 * dt, 0)
		part.CFrame = CFrame.new(part.Position + f.v * dt) * spin
		if part.Position.Y > floor + 0.3 and f.clock < f.wind + f.t + 2 then
			return true
		end
		splat(V3(part.Position.X, floor + 0.3, part.Position.Z), f.size / BALL * 0.7, floor)
		Sound.play("snow_hit", 0.85, 0.35)
		return false
	end
	local u = math.min(1, (f.clock - f.wind) / f.t)
	local near = f.to == Rules.BO or to ~= nil and ((to.Position - f.aim) * V3(1, 0.4, 1)).Magnitude < Rules.HIT
	local w = math.clamp((u - 0.35) / 0.5, 0, 1)
	local goal = if near and to then f.aim:Lerp(to.Position + V3(0, 0.7, 0), w * w * (3 - 2 * w)) else f.aim
	local high = (1 + (goal - f.start).Magnitude * 0.055) * (if f.from == Rules.BO then 0.7 else 1)
	part.CFrame = CFrame.new(f.start:Lerp(goal, u) + V3(0, high * 4 * u * (1 - u), 0)) * spin
	if u < 1 then
		return true
	elseif not near then
		f.v = (goal - f.start) / f.t - V3(0, high * 4 / f.t, 0)
		return true
	end
	splat(goal, f.size / BALL, if to then to.Position.Y - 3 else goal.Y - 25)
	Sound.play("snow_hit", if f.size > 4 then 0.7 else nil, if f.to == Env.player.UserId or f.from == Env.player.UserId then 1 else 0.45)
	if f.to == Rules.BO then
		CampBo.laugh()
	end
	if f.hit then
		hurt(f.hit)
	end
	return false
end

-- Место груди у цели.
local function chest(id: number): Vector3?
	if id == Rules.BO then
		return BO
	end
	local root = rootOf(find(id))
	return if root then root.Position else nil
end

-- Кого сейчас достанет: снеговик под ногой, обидчик, ближайший перед камерой, а если никого нет, Большой Бо.
local function choose(me: BasePart): (string?, number?)
	local cam = Env.camera().CFrame
	local best, who, what = math.huge, nil :: number?, nil :: string?
	for _, player in Env.players() do
		local root = rootOf(player)
		if not root or player == Env.player or not here(player) then
			continue
		end
		local way = root.Position - me.Position
		local far = way.Magnitude
		if men[player] then
			if far < Rules.KICK and far - 100 < best and Env.player:GetAttribute("Mount") == nil then
				best, who, what = far - 100, player.UserId, "kick"
			end
		elseif far < Rules.REACH and not frozen(player) then
			local line = ((root.Position - cam.Position) * FLAT).Unit:Dot((cam.LookVector * FLAT).Unit)
			if line > WIDE or far < CLOSE then
				local score = far * (2 - line) * (if player.UserId == foe then 0.4 elseif player.UserId == target then 0.8 else 1)
				if score < best then
					best, who, what = score, player.UserId, "throw"
				end
			end
		end
	end
	if not who and (BO - me.Position).Magnitude < Rules.REACH then
		return "throw", Rules.BO
	end
	return what, who
end

local function act()
	if Trail.on() then
		Trail.throw()
		return
	end
	local now = os.clock()
	local id = target
	if kind == "out" then
		local m = men[Env.player]
		if m and not roll and now - pressed > 0.12 then
			pressed = now
			m.man:shake()
			Sound.play("snow_shake", nil, 0.8)
			Fx.shake(0.25)
			Net.Send("Snow.Break")
		end
		return
	end
	local at = if id then chest(id) else nil
	local me = rootOf(Env.player)
	if not id or not at or not me or now < ready then
		return
	end
	turn(at)
	if kind == "kick" then
		ready = now + Rules.KICK_COOL
		Move.play(Env.player.Character, "kick")
		local way = (at - me.Position) * FLAT
		table.insert(kicks, { to = id, way = if way.Magnitude > 0.1 then way.Unit else Vector3.zAxis, left = Rules.TOUCH })
		Net.Send("Snow.Kick", id)
	else
		ready = now + Rules.COOL
		Move.play(Env.player.Character, "toss")
		launch(Env.player.UserId, id, at, Rules.flight((at - me.Position).Magnitude), Rules.WIND, false, false)
		Net.Send("Snow.Throw", id)
	end
end

-- Ответы сервера.
local function ball(e: any)
	if State.data.settings.snow_off or not Hud.home() then
		return
	end
	if e.from == Env.player.UserId then
		for _, f in flights do
			if f.from == e.from and f.to == e.to and not f.sure then
				f.sure = true
				if f.to ~= Rules.BO and not f.v then
					f.aim, f.t = e.at, e.t
				end
				return
			end
		end
	end
	if e.from == Rules.BO then
		if e.aim then -- уже замахнулся и решил, куда
			for _, f in flights do
				if f.from == e.from and f.to == e.to and not f.gone then
					f.aim, f.t = e.at, e.t
					CampBo.aim(e.at)
				end
			end
			return
		end
		CampBo.throw(e.at, e.big == true)
		launch(e.from, e.to, e.at, e.t, if e.big then Rules.BO_HEAVE else Rules.BO_WIND, e.big, true)
		return
	end
	local who = find(e.from)
	if who and who ~= Env.player then
		Move.play(who.Character, "toss")
		launch(e.from, e.to, if e.to == Rules.BO then BO else e.at, e.t, Rules.WIND, false, true)
	end
end
local function hit(e: Hit)
	if not Hud.home() then
		return
	end
	-- Снежок ещё в воздухе: снег разлетится, когда он долетит.
	for _, f in flights do
		if f.to == e.to and (f.from == e.from or e.frozen) and not f.v and not f.hit then
			f.hit = e
			return
		end
	end
	hurt(e)
end
local function rolled(e: any)
	local who = find(e.from)
	if not who or who == Env.player then
		return -- свой пинок уже идёт
	end
	Move.play(who.Character, "kick")
	table.insert(kicks, { to = e.to, way = e.way, left = Rules.TOUCH })
end

-- Свой персонаж катится: стены отражают.
local function slide(dt: number)
	local r = roll
	local root = rootOf(Env.player)
	if not r or not root then
		return
	end
	local total = Rules.ROLL * Rules.ROLL_TIME / 2
	local step = total * (Man.done(r.t + dt) - Man.done(r.t))
	r.t += dt
	local params = RaycastParams.new()
	params.RespectCanCollide = true
	local skip: { Instance } = {}
	for _, player in Env.players() do
		if player.Character then
			table.insert(skip, player.Character)
		end
	end
	params.FilterDescendantsInstances = skip
	local wall = Workspace:Blockcast(CFrame.new(root.Position + V3(0, 0.6, 0)), V3(3, 2, 3), r.way * (step + 0.6), params)
	if wall and math.abs(wall.Normal.Y) < 0.6 then
		local n = (wall.Normal * FLAT).Unit
		r.way -= 2 * r.way:Dot(n) * n
		step = 0
		Sound.play("snow_hit", 0.7, 0.6)
	elseif root.Position.Z + r.way.Z * step < -165 then
		r.way *= V3(1, 0, -1)
	end
	local m = men[Env.player]
	if m then
		m.man.way = r.way
	end
	root.CFrame += r.way * step
	root.AssemblyLinearVelocity *= V3(0, 1, 0)
	if r.t >= Rules.ROLL_TIME then
		roll = nil
	end
end

-- Значок над тем, в кого полетит. Обидчик на красном.
local mark: BillboardGui? = nil
local plate: Frame, round: UIStroke
local function sign(show: boolean)
	local head: BasePart? = nil
	local player = if show and target and target ~= Rules.BO then find(target :: number) else nil
	if player and player.Character then
		head = player.Character:FindFirstChild("Head") :: BasePart?
	end
	local g = mark
	if not g then
		local new = Ui.new("BillboardGui", { Name = "SnowMark", Size = UDim2.fromOffset(58, 58), StudsOffsetWorldSpace = V3(0, 4.6, 0), AlwaysOnTop = true, LightInfluence = 0, ResetOnSpawn = false }, Env.gui) :: BillboardGui
		plate = Ui.new("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(44, 44), BorderSizePixel = 0 }, new) :: Frame
		Ui.new("UICorner", { CornerRadius = UDim.new(1, 0) }, plate)
		round = Ui.new("UIStroke", { Thickness = 3, Color = Ui.INK }, plate) :: UIStroke
		Ui.sticker(new, "snow_mitt", UDim2.fromScale(0.5, 0.5), UDim2.fromOffset(64, 64), Vector2.new(0.5, 0.5))
		mark, g = new, new
	end
	local me = rootOf(Env.player)
	local b = g :: BillboardGui
	b.Enabled, b.Adornee = head ~= nil, head :: any
	if head and me then
		plate.BackgroundColor3 = if target == foe then Ui.C.red else Ui.C.cyan
		-- Рядом над головой уже висит «Race me»: значок поднимается над ним.
		b.SizeOffset = Vector2.new(0, if (head.Position - me.Position).Magnitude < 21 then 1.05 else 0)
	end
end

-- Уезжает из лагеря: снеговик не мешает.
function Snow.leave()
	quiet = true
	if men[Env.player] then
		melt(Env.player, false)
	end
end

function Snow.update(dt: number)
	Man.update(dt)
	Man.stuck(dt)
	Trail.update(dt)
	local home = Hud.home()
	for i = #flights, 1, -1 do
		if not home or not fly(flights[i], dt) then
			Man.gone(flights[i].part)
			table.remove(flights, i)
		end
	end
	for i = #kicks, 1, -1 do
		local k = kicks[i]
		k.left -= dt
		if k.left <= 0 then
			table.remove(kicks, i)
			local player = find(k.to)
			local m = player and men[player]
			if m then
				m.man:kick(k.way)
				local mine = player == Env.player
				Sound.play("snow_kick", nil, if mine then 1 else 0.6)
				if mine then
					roll = { t = 0, way = k.way }
					Fx.shake(1)
				end
			end
		end
	end
	-- Снеговики стоят там, где их игроки.
	local cam = Env.camera().CFrame.Position
	for _, player in Env.players() do
		local root, hum = rootOf(player)
		local till = (player:GetAttribute("Snowman") :: number?) or 0
		local m = men[player]
		if player == Env.player and till == 0 then
			quiet = false
		end
		local want = frozen(player) and root ~= nil and here(player) and home and not (player == Env.player and quiet)
		if m and (not root or m.char ~= player.Character) then
			men[player] = nil
			m.man:destroy()
			if player == Env.player then
				hold(false)
			end
		elseif m and not want then
			melt(player, home and here(player) and till == 0)
		elseif want and not m and root and (root.Position - cam).Magnitude < 300 then
			-- Последний снежок ещё летит: сначала он.
			local wait = false
			for _, f in flights do
				wait = wait or f.to == player.UserId and not f.v and f.clock > f.wind
			end
			if not wait then
				freeze(player, player.Character :: Model, root, hum, till)
			end
		end
		m = men[player]
		if m and root then
			if till < m.till - 0.05 and player ~= Env.player then
				m.man:shake() -- сосед вырывается
			end
			m.till = till
			local left = till - Workspace:GetServerTimeNow()
			m.man.struggle = math.max(m.man.struggle, 1 - left / 0.9)
			veil(m, 1)
			m.man:step(dt, feet(root, hum))
		end
	end
	for player, m in men do
		if not player.Parent and not Env.test then
			men[player] = nil
			m.man:destroy()
		end
	end
	slide(dt)
	-- Замах: лицом к цели.
	local f = face
	if f then
		f.left -= dt
		local root, hum = rootOf(Env.player)
		if root and hum and f.char == Env.player.Character and not held then
			hum.AutoRotate = f.left <= 0
			local way = (f.to - root.Position) * FLAT
			if f.left > 0 and way.Magnitude > 0.5 then
				root.CFrame = root.CFrame:Lerp(CFrame.lookAt(root.Position, root.Position + way), 1 - math.exp(-dt * 20))
			end
		end
		if f.left <= 0 then
			face = nil
		end
	end
	-- Что делает кнопка.
	look -= dt
	if look <= 0 then
		look = 0.1
		local data = State.data
		local me = rootOf(Env.player)
		kind, target = nil, nil
		if men[Env.player] then
			kind = "out"
		elseif Hud.free() and me and data and data.settings.g_done and not data.settings.snow_off and not Hud.training then
			kind, target = choose(me)
		end
		if not Trail.on() then
			Hud.snow(kind)
		end
		sign(kind == "throw" or kind == "kick")
	end
end

function Snow.init()
	Hud.snow_ = act
	Net.On("Snow.Ball", ball)
	Net.On("Snow.Hit", hit)
	Net.On("Snow.Roll", rolled)
	Trail.init()
	RunService.Stepped:Connect(function(_, dt: number)
		Env.safe(Walk.step, dt) -- сначала походка, броски поверх неё
		if Snow.under then
			Env.safe(Snow.under, dt) -- места лагеря, где игрока ведут не ноги
		end
		Env.safe(Move.step, dt)
	end)
	UserInputService.InputBegan:Connect(function(input: InputObject, used: boolean)
		if UserInputService:GetFocusedTextBox() then
			return
		elseif input.KeyCode == Enum.KeyCode.F or input.KeyCode == Enum.KeyCode.ButtonR1 then
			if not used and kind ~= "out" then
				act()
			end
		elseif kind == "out" and (input.KeyCode == Enum.KeyCode.Space or input.KeyCode == Enum.KeyCode.ButtonA) then
			act()
		end
	end)
	-- На телефоне прыжок это кнопка Roblox.
	UserInputService.JumpRequest:Connect(function()
		if kind == "out" and UserInputService.TouchEnabled and os.clock() - pressed > 0.2 then
			act()
		end
	end)
end

-- Для проверок и кадров.
Snow.ball, Snow.hit, Snow.rolled, Snow.act, Snow.men = ball, hit, rolled, act, men
return Snow
