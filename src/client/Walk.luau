--!strict
-- Кому сейчас ставить походку (Gait): свой персонаж и все чужие рядом. Поза ложится после анимаций Roblox и до бросков (SnowMove).
-- Молчит, когда персонажа ведёт другой код: сидит, на дорожке, в заезде, в снеговике, закреплён сценой, показывает эмоцию. R6 ходит по-старому.
local Workspace = game:GetService("Workspace")
local Double = require(script.Parent.Double)
local Env = require(script.Parent.Env)
local Gait = require(script.Parent.Gait)

local Walk = { mill = false, off = {} :: { [any]: boolean? } } -- mill: свой персонаж на дорожке
local FAR = 120 -- дальше обычная анимация: разницы не видно
type Part = { motor: any, base: CFrame?, back: CFrame? }
type One = { char: Model, d: Double.Double, root: BasePart, hum: Humanoid, body: Gait.Body, g: Gait.Gait, parts: { [string]: Part }, own: { [string]: boolean }?, w: number, ask: number, emote: boolean, level: number, skip: number }
local all: { [Player]: One } = {}
local bare: { [Player]: Model } = {} -- тело без колен или ещё не собралось: меряется заново раз в секунду
local later = 0
local params = RaycastParams.new()
params.RespectCanCollide = true
params.CollisionGroup = "Players" -- дублёр после сцены стоит в игроке, и Humanoid включает ему столкновения: без группы стопы вставали на его пояс

-- Мерки и шарниры. nil: R6 или тело ещё грузится.
local function measure(char: Model): One?
	local d = Double.of(char)
	local hum, foot = char:FindFirstChildOfClass("Humanoid"), char:FindFirstChild("LeftFoot") :: BasePart?
	if not d or not hum or not foot or not d.knees or not d.joints.Root or not d.joints.RightAnkle or not d.joints.Waist or not d.joints.Neck then
		return nil
	end
	local a, b = d.legs[1], d.legs[2]
	local body: Gait.Body = { stand = d.stand, base = (d.joints :: any).Root.base.Position, hips = { a.hip, b.hip }, thigh = a.thigh, shin = a.shin, sole = a.sole, toe = 0.45 * foot.Size.Z }
	local parts: { [string]: Part } = {}
	for name, j in d.joints do
		local turn = j.base.Rotation
		local plain = turn == CFrame.identity
		parts[name] = { motor = j.motor, base = if plain then nil else turn, back = if plain then nil else turn:Inverse() }
	end
	-- Движения стандартного сценария: всё, что играет кроме них, эмоция.
	local own: { [string]: boolean }? = nil
	local animate = char:FindFirstChild("Animate")
	if animate then
		local set: { [string]: boolean } = {}
		for _, name in { "idle", "walk", "run", "jump", "fall", "climb", "swim", "swimidle", "sit", "mood", "pose", "toolnone", "toolslash", "toollunge" } do
			local box = animate:FindFirstChild(name)
			for _, o in if box then box:GetChildren() else {} do
				if o:IsA("Animation") then
					set[string.match(o.AnimationId, "%d+$") or ""] = true
				end
			end
		end
		own = set
	end
	return { char = char, d = d, root = d.root, hum = hum, body = body, g = Gait.new(body, math.random() * 60), parts = parts, own = own, w = 0, ask = 0, emote = false, level = 9, skip = 0 }
end

local function emote(one: One): boolean
	local animator = one.hum:FindFirstChildOfClass("Animator")
	for _, track in if animator then animator:GetPlayingAnimationTracks() else {} do
		local anim = track.Animation
		local known = if one.own then anim ~= nil and one.own[string.match(anim.AnimationId, "%d+$") or ""] else track.Priority == Enum.AnimationPriority.Core
		if not known and track.WeightTarget > 0.05 and track.Length > 0 then
			return true
		end
	end
	return false
end

local function quiet(player: Player, one: One): boolean
	local hum = one.hum
	return one.emote or hum.Sit or hum.PlatformStand or hum.Health <= 0 or one.root.Anchored or player:GetAttribute("Running") == true or player:GetAttribute("Training") ~= nil and player:GetAttribute("Training") ~= false
		or Walk.off[player] == true or ((player:GetAttribute("Snowman") :: number?) or 0) > Workspace:GetServerTimeNow() or player == Env.player and (Walk.mill or hum.WalkSpeed == 0)
end

-- Ставит позу. w: 1 только походка, меньше смешивает с тем, что уже стоит.
function Walk.put(parts: { [string]: Part }, pose: { [string]: CFrame }, w: number)
	for name, turn in pose do
		local p = parts[name]
		if p then
			local want = if p.base then (p.back :: CFrame) * turn * p.base else turn
			p.motor.Transform = if w < 1 then p.motor.Transform:Lerp(want, w) else want
		end
	end
end

local function move(one: One, dt: number, silent: boolean)
	local root = one.root
	local vel = root.AssemblyLinearVelocity
	-- Поза видна после шага физики: корень к тому времени уйдёт на скорость.
	local at = root.CFrame + vel * dt
	local look = at.LookVector
	if one.w <= 0 then
		one.g = Gait.new(one.body, one.g.clock)
		one.level = 9
	end
	one.w = math.clamp(one.w + (if silent then -dt else dt) * 7, 0, 1)
	one.level = if math.abs(vel.Y) > 3 then 0 else one.level + dt
	local stand = one.body.stand
	local hit = Workspace:Raycast(at.Position, Vector3.new(0, -stand - 3, 0), params)
	local gap = if hit then at.Position.Y - hit.Position.Y - stand else 9
	local floor: number?, slope: Vector3? = nil, nil
	if hit and gap < 0.6 and not (vel.Y > 30 and gap > 0.1) then
		floor, slope = hit.Position.Y, hit.Normal
	elseif one.level > 0.12 then
		floor = at.Position.Y - stand -- стоит на самом краю: луч прошёл мимо
	end
	local pose = Gait.step(one.g, dt, CFrame.lookAlong(at.Position, Vector3.new(look.X, 0, look.Z)), vel, floor, slope)
	Walk.put(one.parts, pose, one.w * one.w * (3 - 2 * one.w))
end

local function each(player: Player, cam: CFrame, dt: number, fresh: boolean)
	local char = player.Character
	local one = all[player] :: One?
	if not char then
		all[player], bare[player] = nil, nil
		return
	elseif if one then one.char ~= char or fresh and not Double.same(one.d) else fresh or bare[player] ~= char then
		one = measure(char)
		all[player], bare[player] = one :: any, if one then nil else char
	end
	if not one or not one.root.Parent then
		return
	end
	local way = one.root.Position - cam.Position
	local far = way.Magnitude
	one.skip += dt
	if player ~= Env.player and (far > FAR + 10 or far > 12 and way:Dot(cam.LookVector) < 0) then
		return -- далеко или за спиной камеры
	end
	if one.skip > 0.3 then
		one.g = Gait.new(one.body, one.g.clock)
	end
	one.skip = 0
	one.ask -= dt
	if one.ask <= 0 then
		one.ask = 0.1
		one.emote = emote(one)
	end
	local silent = quiet(player, one) or far > FAR and player ~= Env.player
	if one.w > 0 or not silent then
		move(one, dt, silent)
	end
end
-- Каждый шаг после анимаций персонажей (RunService.Stepped).
function Walk.step(dt: number)
	later -= dt
	local fresh = later <= 0
	if fresh then
		later = 1
		local list: { Instance } = {}
		for _, player in Env.players() do
			if player.Character then
				table.insert(list, player.Character)
			end
		end
		params.FilterDescendantsInstances = list
		for player in all do
			if not player.Parent then
				all[player] = nil
			end
		end
		for player in bare do
			if not player.Parent then
				bare[player] = nil
			end
		end
	end
	local cam = Env.camera().CFrame
	for _, player in Env.players() do
		Env.safe(each, player, cam, dt, fresh)
	end
end

Walk.measure, Walk.move = measure, move -- для проверок и кадров
return Walk
