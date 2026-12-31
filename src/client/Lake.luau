--!strict
-- Ледяное озеро. Ступил на лёд: под ногами выросли лезвия, и он едет. Руку подают кнопкой, у лунки рыбачат, звезда посередине раскручивает.
-- Правила и числа в Shared/Lake, позы в LakeSkate и LakeFish. Свой персонаж считается здесь же и едет через Humanoid, чужие видны по тому, где они и что пишет сервер.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local Workspace = game:GetService("Workspace")
local Rules = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Lake"))
local Net = require(ReplicatedStorage:WaitForChild("LihFolk"):WaitForChild("Net"))
local Ask = require(script.Parent.YardAsk)
local Double = require(script.Parent.Double)
local Env = require(script.Parent.Env)
local Fish = require(script.Parent.LakeFish)
local Fx = require(script.Parent.Fx)
local Hud = require(script.Parent.Hud)
local Make = require(script.Parent.Make)
local Man = require(script.Parent.Man)
local Rig = require(script.Parent.Rig)
local Skate = require(script.Parent.LakeSkate)
local Snow = require(script.Parent.Snow)
local Sound = require(script.Parent.Sound)
local Stance = require(script.Parent.Stance)
local State = require(script.Parent.State)
local Ui = require(script.Parent.Ui)
local Walk = require(script.Parent.Walk)

local Lake = { ready = false }
local V3, CF, A = Vector3.new, CFrame.new, CFrame.Angles
local sin, cos, pi, abs, max, min, exp = math.sin, math.cos, math.pi, math.abs, math.max, math.min, math.exp
local clamp = math.clamp
local ease, near = Stance.ease, Rules.near
local moveParts, moveFrames = Rig.moveParts, Rig.moveFrames
local WALK = 28 -- шаг в лагере
local QUIET, SEE = 140, 210 -- дальше пустое озеро не считается, дальше игроки едут без наших поз
local ICE = Rules.AT.Y + Rules.ICE
local folder = Instance.new("Folder")
folder.Name = "Lake"

-- Съёмка и проверки подставляют своё.
function Lake.now(): number
	return Workspace:GetServerTimeNow()
end
local controls: any = nil
function Lake.input(): Vector3 -- куда просит игрок, в мире, длина до 1
	if not controls then
		local scripts = Env.player:FindFirstChild("PlayerScripts")
		local module = scripts and scripts:FindFirstChild("PlayerModule")
		if not module then
			return Vector3.zero
		end
		controls = (require :: any)(module):GetControls()
	end
	local v = controls:GetMoveVector() :: Vector3
	local _, yaw = Env.camera().CFrame:ToEulerAnglesYXZ()
	local w = A(0, yaw, 0) * V3(v.X, 0, v.Z)
	return if w.Magnitude > 1 then w.Unit else w
end
-- Свой персонаж едет через Humanoid: так его видят остальные и держат стены.
function Lake.move(one: any, vx: number, vz: number, yaw: number)
	local hum, root = one.hum :: Humanoid, one.root :: BasePart
	local v = V3(vx, 0, vz)
	hum.WalkSpeed = max(0.5, v.Magnitude)
	hum:Move(if v.Magnitude > 0.4 then v.Unit else Vector3.zero, false)
	root.CFrame = CF(root.Position) * A(0, yaw, 0)
end

local PRINT = 30
type Act = { kind: string, at: number, a: number, over: number }
type Pen = { part: BasePart, at: Vector3?, mid: Vector3?, go: Vector3 }
type One = {
	player: Player, char: Model, root: BasePart, hum: Humanoid, doll: Stance.Doll, joints: { any }, on: boolean, w: number, text: string?, mark: Rules.Mark?, since: number, start: CFrame, shown: CFrame, go: Vector3,
	m: Skate.Move, was: Vector3, yaw: number, air: number, long: number, landed: number, blade: number, blades: { BasePart }, trails: { Trail }, pens: { Pen }, feet: { BasePart }, spray: ParticleEmitter, jet: BasePart, hits: { [string]: boolean }, last: number, gap: { [string]: any }, side: number,
	face: BasePart?, smack: { rig: Rig.Rig, at: number, side: number }?,
}
local all: { [Player]: One } = {}
Lake.all = all
local own: Act? = nil -- своё падение или вращение: начинается сразу, сервер узнаёт следом
local sim: Rules.Skate? = nil
local held: { hum: Humanoid, jump: number, high: number }? = nil
local lines: { Fish.Line } = {}
local jumped, pushed, asked, joined, tired, circle, fov, dropAt = false, 0, 0, 0, 0, 0, 0, 0
local cam: { from: CFrame, fov: number, zoom: number, t: number, out: number? }? = nil
local shade: Rig.Rig? = nil
local cracks: { { model: BasePart, t: number, at: CFrame, size: Vector3 } } = {}

local function hear(at: Vector3, name: string, pitch: number, loud: number)
	local far = (Env.camera().CFrame.Position - at).Magnitude
	if far < 95 then
		Sound.play(name, pitch, loud * (1 - far / 95))
	end
end
Lake.hear = hear
local SNOW: Make.Burst = { color = Color3.new(1, 1, 1), color2 = Color3.fromHex("DDF1FF"), size = 0.8, life = 0.55, speed = 14, smoke = true, spread = 50, gravity = 26 }
local GRIT: Make.Burst = { color = Color3.new(1, 1, 1), color2 = Color3.fromHex("BFE6FF"), size = 0.5, life = 0.6, speed = 18, spread = 40, gravity = 60 }
local function chips(at: Vector3, k: number)
	local a, b = table.clone(SNOW), table.clone(GRIT)
	a.size, a.speed = 0.6 + 0.5 * k, 8 + 8 * k
	b.speed = 10 + 12 * k
	Fx.burst(CF(at), math.ceil(5 + 8 * k), a)
	Fx.burst(CF(at), math.ceil(5 + 9 * k), b)
end

---------------------------------------------------------------------------
-- Постройка: по вещи за кадр, когда игрок уже в лагере
---------------------------------------------------------------------------
local todo: { () -> () } = {}
local function solid(size: Vector3, at: CFrame): Part
	local p = Make.part(size, at, Color3.new(1, 1, 1), folder)
	p.Transparency, p.CanCollide, p.CastShadow = 1, true, false
	return p
end
local function put(id: string, look: ((BasePart) -> ())?)
	table.insert(todo, function()
		local model = Rig.static(id, nil, CF(Rules.AT), nil, folder)
		local f = look
		for _, p in model:GetChildren() do
			if f and p:IsA("BasePart") then
				f(p)
			end
		end
	end)
end
local function plan()
	table.insert(todo, function() -- опора: лёд плоский, вал с двумя проходами
		solid(V3(1, 123, 123), CF(Rules.AT + V3(0, Rules.ICE - 0.5, 0)) * A(0, 0, pi / 2)).Shape = Enum.PartType.Cylinder
		local n = 30
		for i = 1, n do
			local a, b = 2 * pi * (i - 1) / n, 2 * pi * i / n
			local mid = (a + b) / 2
			local way = 0
			for _, g in Rules.GATES do
				local off = abs(near(g[1], mid)) * 50 - g[2]
				way = if off < 5.2 then 1 else way
			end
			if way == 0 then
				local p, q = V3(cos(a), 0, sin(a)) * (Rules.edge(a) + 1.4), V3(cos(b), 0, sin(b)) * (Rules.edge(b) + 1.4)
				local o = Rules.AT + (p + q) / 2 + V3(0, 1.3, 0)
				solid(V3(4.6, 2.6, (q - p).Magnitude + 1.6), CFrame.lookAt(o, o + (q - p)))
			end
		end
		for _, g in Rules.GATES do
			for side = -1, 1, 2 do
				local a = g[1]
				local p = V3(cos(a), 0, sin(a)) * (Rules.edge(a) + 1.4) + V3(-sin(a), 0, cos(a)) * side * (g[2] + 0.6)
				solid(V3(1.8, 12, 1.8), CF(Rules.AT + p + V3(0, 6, 0)))
			end
		end
	end)
	put("lake_bed", function(p)
		p.CastShadow = false
	end)
	put("lake_ice", function(p)
		p.Transparency, p.Reflectance, p.CastShadow = 0.36, 0.08, false
	end)
	put("lake_frost", function(p)
		p.Transparency, p.CastShadow = 0.25, false
	end)
	put("lake_bank", function(p)
		p.CastShadow = false
	end)
	put("lake_lights", function(p)
		p.CastShadow = false
	end)
	table.insert(todo, function()
		Rig.static("lake_hole", nil, CF(Rules.AT + V3(Rules.HOLE.x, 0.24, Rules.HOLE.z)), nil, folder)
		for i = 1, Rules.SEATS do
			Rig.static("lake_seat", nil, Rules.seat(i), nil, folder)
		end
	end)
	table.insert(todo, function()
		local r = Rig.new("lake_shade")
		for _, p in r.model:GetDescendants() do
			if p:IsA("BasePart") then
				p.CastShadow = false
				p.Color = if p.Material == Enum.Material.Neon then p.Color else Color3.fromHex("5B6FA8") -- темнее дна, иначе её не видно
			end
		end
		shade = r
	end)
	for i = 1, Rules.SEATS do
		table.insert(todo, function()
			lines[i] = Fish.new(i, folder)
		end)
	end
	table.insert(todo, Fish.prepare)
	table.insert(todo, function()
		for i = 1, 3 do
			local model = Rig.static("lake_crack", nil, CF(0, -50, 0), nil, folder)
			local p = model:FindFirstChildWhichIsA("BasePart") :: BasePart
			p.CastShadow = false
			cracks[i] = { model = p, t = 99, at = p.CFrame.Rotation, size = p.Size }
		end
		Lake.ready = true
	end)
end

---------------------------------------------------------------------------
-- Игрок на льду
---------------------------------------------------------------------------
local FEET = { { "LeftFoot", "Left Leg" }, { "RightFoot", "Right Leg" } }
local function dress(one: One) -- лезвия, следы, крошка из-под лезвий
	local boot = folder:FindFirstChild("Blade") or Rig.static("lake_blade", nil, CF(0, -80, 0), nil, nil)
	for i, names in FEET do
		local foot = (one.char:FindFirstChild(names[1]) or one.char:FindFirstChild(names[2])) :: BasePart?
		local source = (boot :: Instance):FindFirstChildWhichIsA("BasePart") :: BasePart?
		if foot and source then
			local p = source:Clone()
			local k = clamp(foot.Size.Z * 1.2 / 2, 0.5, 0.8)
			local rest = CF(0, 80, 0) * source.CFrame
			p.Size *= k
			p.Anchored, p.CanCollide, p.CanTouch, p.CanQuery, p.Massless, p.CastShadow = false, false, false, false, true, false
			local weld = Instance.new("Weld")
			weld.Part0, weld.Part1 = foot, p
			weld.C0 = CF(0, -foot.Size.Y / 2 - 0.36 * k, -0.02) * CF(rest.Position * k) * rest.Rotation
			weld.Parent, p.Parent = p, folder
			one.blade = 0.36 * k
			-- Колею тянет не сама стопа, а невидимая точка за ней: стопа на толчках ходит вбок, и след выходил углами.
			local pen = Make.anchor(CF(0, -80, 0), folder)
			local a, b = Instance.new("Attachment"), Instance.new("Attachment")
			a.CFrame, b.CFrame = CF(-0.07, 0, 0), CF(0.07, 0, 0)
			a.Parent, b.Parent = pen, pen
			local t = Instance.new("Trail")
			t.Attachment0, t.Attachment1, t.Lifetime, t.MinLength, t.MaxLength = a, b, 5, 0.12, 0
			t.Color, t.LightEmission, t.LightInfluence, t.Enabled = ColorSequence.new(Color3.new(1, 1, 1)), 0.15, 1, false
			t.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.3), NumberSequenceKeypoint.new(0.6, 0.55), NumberSequenceKeypoint.new(1, 1) })
			t.Parent = pen
			table.insert(one.pens, { part = pen, at = nil, mid = nil, go = Vector3.zero })
			table.insert(one.blades, p)
			table.insert(one.trails, t)
			table.insert(one.feet, foot)
		end
	end
	(boot :: Instance).Name = "Blade"
	(boot :: Instance).Parent = folder
end
local function meet(player: Player, char: Model): One?
	local d = Double.of(char)
	local hum = char:FindFirstChildOfClass("Humanoid")
	if not d or not hum or not (d.joints.Root or d.joints.RootJoint) then
		return nil
	end
	local root = d.root
	local joints = {}
	for _, j in d.joints :: any do
		table.insert(joints, j.motor)
	end
	local _, yaw = root.CFrame:ToEulerAnglesYXZ()
	local jet = Make.anchor(root.CFrame, folder)
	local spray = Make.emitter(jet, { color = Color3.new(1, 1, 1), color2 = Color3.fromHex("D6EEFF"), size = 0.75, life = 0.5, speed = 17, spread = 26, rate = 55, smoke = true, gravity = 30 })
	spray.Enabled = false
	local at = CF(root.Position.X, ICE, root.Position.Z) * A(0, yaw, 0)
	local one: One = {
		player = player, char = char, root = root, hum = hum, doll = Stance.doll(d), joints = joints, on = true, w = 0, text = nil, mark = nil, since = 0, start = at, shown = at, go = Vector3.zero,
		m = { speed = 0, turn = 0, slip = 0, brake = false, push = false, beat = 0, calm = 9, still = 0, side = 1, t = math.random() * 40 }, was = root.Position, yaw = yaw, air = 0, long = 0.55, landed = 9, blade = 0.25,
		blades = {}, trails = {}, pens = {}, feet = {}, spray = spray, jet = jet, hits = {}, last = 0, gap = {}, side = 1, face = char:FindFirstChild("Head") :: BasePart?, smack = nil,
	}
	dress(one)
	all[player] = one
	hear(root.Position, "glass", 1.9, 0.14)
	chips(at.Position, 0.35)
	return one
end
local function part(one: One)
	all[one.player] = nil
	Walk.off[one.player] = nil
	one.jet:Destroy()
	for _, p in one.blades do
		p:Destroy()
	end
	if one.smack then
		one.smack.rig.model:Destroy()
	end
	for _, pen in one.pens do
		pen.part:Destroy()
	end
end

---------------------------------------------------------------------------
-- Своё: занятие, управление, выход
---------------------------------------------------------------------------
local function mine(): One?
	return all[Env.player]
end
local function act(kind: string, a: number, long: number)
	if own or Lake.now() < tired and kind ~= "fall" then
		return
	end
	own = { kind = kind, at = Lake.now(), a = a, over = long }
	Net.Send("Lake.Trick", kind, a)
end
local function crash(a: number)
	if not own or own.kind == "spin" then
		own = nil
		act("fall", a, Rules.FALL[a])
		dropAt = Lake.now() + 6
	end
end
local function nojump(on: boolean, hum: Humanoid)
	if on and not held then
		held = { hum = hum, jump = hum.JumpPower, high = hum.JumpHeight }
		hum.JumpPower, hum.JumpHeight = 0, 0
	elseif not on and held then
		local h = held
		held = nil
		if h.hum.Parent then
			h.hum.JumpPower, h.hum.JumpHeight = h.jump, h.high
		end
	end
end
-- Отдаёт тело Roblox: шаг, поворот, прыжок, камера.
local function release(one: One)
	nojump(false, one.hum)
	sim, own = nil, nil
	one.root.Anchored = false
	if one.hum.WalkSpeed > 0 then
		one.hum.WalkSpeed = WALK
		one.hum.AutoRotate = true
	end
	one.hum.CameraOffset = Vector3.zero
end
local function view(on: boolean)
	local c = Env.camera()
	if on and not cam then
		local root = (mine() :: One).root
		cam = { from = c.CFrame, fov = c.FieldOfView, zoom = clamp((c.CFrame.Position - root.Position - V3(0, 1.5, 0)).Magnitude, 8, 24), t = 0, out = nil }
		c.CameraType = Enum.CameraType.Scriptable
		Hud.show(false)
	elseif not on and cam and not cam.out then
		cam.from, cam.fov, cam.out = c.CFrame, c.FieldOfView, 0
		Hud.show(true)
	end
end
-- Началось другое дело (заезд, тренировка, дуэль): всё отпускается разом. left: сервер ещё не стёр эту запись, второй раз по ней не начинаем.
local left: string? = nil
function Lake.quit()
	local one = mine()
	if one then
		left = one.text
		if one.mark and one.mark.kind ~= "fling" or own then
			Net.Send("Lake.Leave")
		end
		release(one)
		one.mark = nil
		part(one)
	end
	if cam then
		if not cam.out then
			Hud.show(true)
		end
		cam = nil
		Env.camera().CameraType, Env.camera().FieldOfView = Enum.CameraType.Custom, 70
	elseif fov > 0 then
		Env.camera().FieldOfView = 70
	end
	fov = 0
end

local function kindOf(one: One): string?
	if one.player == Env.player and own then
		return own.kind
	end
	return if one.mark then one.mark.kind else nil
end

local function place(one: One, at: CFrame) -- переставляет корень, камера догоняет плавно
	local root = one.root
	local gap = root.Position - at.Position
	root.CFrame = at
	root.AssemblyLinearVelocity = Vector3.zero
	if not cam then
		one.hum.CameraOffset = at:VectorToObjectSpace(gap) + one.hum.CameraOffset
	end
end

-- Пришла новая строка: другое занятие. Тело в кадре едет от того места, где его видели.
local function change(one: One, m: Rules.Mark?)
	local was = one.mark
	one.mark = m
	-- Толчок, кто-то вошёл или вышел: хоровод тот же, держатся дальше.
	if was and m and was.ring and m.ring and was.ring.id == m.ring.id then
		return
	end
	one.start, one.since, one.gap.go = one.shown, 0, one.go
	table.clear(one.hits)
	one.gap.off = if was and was.kind == "fish" and not (m and m.kind == "fish") then 1 else nil
	if one.player ~= Env.player then
		return
	end
	local root = one.root
	local kind = if m then m.kind else nil
	if kind == "ring" or kind == "fish" or kind == "fling" then
		own = nil
	end
	if was and was.kind == "fish" and kind ~= "fish" then
		view(false)
		local seat = Rules.seat(was.a // 10)
		root.Anchored = false
		place(one, seat * Fish.SIDE * CF(0, one.doll.d.stand, 0))
	end
	if kind == "ring" and m then
		local r = m.ring :: Rules.Ring
		local _, yaw = root.CFrame:ToEulerAnglesYXZ()
		place(one, CF(Rules.AT + V3(r.x, Rules.ICE + one.doll.d.stand, r.z)) * A(0, yaw, 0))
		root.Anchored, sim = true, nil
		tired = Lake.now() + 1
	elseif kind == "fling" and m then
		local p = one.shown.Position
		root.Anchored = false
		place(one, CF(p.X, ICE + one.doll.d.stand, p.Z) * one.shown.Rotation)
		local _, yaw = one.shown:ToEulerAnglesYXZ()
		sim = Rules.skate(p.X - Rules.AT.X, p.Z - Rules.AT.Z, m.a, m.b, yaw)
		joined = Lake.now() + 5
		tired = Lake.now() + 3
	elseif kind == "fish" and m then
		root.Anchored, sim = true, nil
		place(one, Rules.seat(m.a // 10) * CF(0, one.doll.d.stand, 0))
		view(true)
	elseif was and was.kind == "ring" and not kind then
		root.Anchored = false
	end
end

local GET_UP = { 2.2, 2.1, 4.55 } -- с этой секунды падения он встаёт
-- Каждый кадр после чтения кнопок: скорость, поворот, выход прыжком.
local function drive(dt: number)
	local one = mine()
	local jump = jumped
	jumped = false
	if not one or not one.on or Snow.frozen() or one.hum.WalkSpeed == 0 or one.hum.Sit then
		return
	end
	local hum, root = one.hum, one.root
	local now = Lake.now()
	local kind = kindOf(one)
	local want = Lake.input()
	hum.CameraOffset *= exp(-dt * 5.5)
	if kind == "ring" then
		pushed -= dt
		if jump then
			Net.Send("Lake.Leave")
		elseif want.Magnitude > 0.4 and pushed <= 0 then
			pushed = 0.5
			Net.Send("Lake.Push")
		end
		return
	elseif kind == "fish" then
		local m = one.mark :: Rules.Mark
		if jump or want.Magnitude > 0.6 and now - m.at > 1.2 then
			Net.Send("Lake.Leave")
			change(one, nil)
			one.text = Env.player:GetAttribute("Lake") :: string?
		end
		return
	end
	local s = sim
	if not s then
		local v = root.AssemblyLinearVelocity
		local _, yaw = root.CFrame:ToEulerAnglesYXZ()
		s = Rules.skate(0, 0, v.X, v.Z, yaw)
		sim = s
		hum.AutoRotate = false
	end
	local k = s :: Rules.Skate
	k.x, k.z = root.Position.X - Rules.AT.X, root.Position.Z - Rules.AT.Z
	local was = math.sqrt(k.vx * k.vx + k.vz * k.vz)
	if one.air > 0 then
		k.x += k.vx * dt
		k.z += k.vz * dt
	elseif kind == "fall" and own then
		local t = now - own.at
		if jump and t < GET_UP[own.a] and t > 0.5 then -- прыжок: вставай раньше
			own.at = now - GET_UP[own.a]
		end
		Rules.slide(k, 0, 0, dt, t < GET_UP[own.a] or was > 1)
	elseif kind == "spin" and own then
		local t = now - own.at
		if t > 0.6 and want.Magnitude > 0.7 or t > Rules.SPIN then
			own, tired = nil, now + 1.5
			Net.Send("Lake.Leave")
		end
		k.vx *= exp(-dt * 2.6)
		k.vz *= exp(-dt * 2.6)
		k.x += k.vx * dt
		k.z += k.vz * dt
	elseif kind == "fling" then
		k.vx *= exp(-dt * 0.35)
		k.vz *= exp(-dt * 0.35)
		k.x += k.vx * dt
		k.z += k.vz * dt
		if one.since > 0.55 then
			local go = math.atan2(-k.vx, -k.vz)
			k.yaw += clamp(near(k.yaw, go), -7 * dt, 7 * dt)
		end
		local a = math.atan2(k.z, k.x)
		if math.sqrt(k.x * k.x + k.z * k.z) > Rules.edge(a) - 2 and not Rules.open(a) then
			Rules.slide(k, 0, 0, dt)
		end
	else
		Rules.slide(k, want.X, want.Z, dt)
	end
	-- Врезался, подрезали лезвие, въехал в другого
	if one.air <= 0 and k.hit > 9 then
		chips(root.Position - V3(0, 1.5, 0), clamp(k.hit / 26, 0.4, 1.3))
		hear(root.Position, "snow_hit", 0.85, 0.7)
		if k.hit > 19 then
			crash(1)
		end
	elseif kind ~= "fall" and one.air <= 0 and was > 24 and not (kind == "fling" and one.since < 0.5) then -- только что отпустил: о своих не бьётся
		for _, other in all do
			local at = if other.mark and other.mark.ring then other.shown.Position else other.root.Position -- кто в хороводе, того корень не там, где тело
			if other ~= one and ((at - root.Position) * V3(1, 0, 1)).Magnitude < 3.4 and now > dropAt then
				local v = V3(k.vx, 0, k.vz) - V3(other.m.speed * -sin(other.yaw), 0, other.m.speed * -cos(other.yaw))
				if v.Magnitude > 26 then
					crash(1)
					k.vx, k.vz = -k.vx * 0.35, -k.vz * 0.35
				end
			end
		end
	end
	-- Звезда посередине или круг стиком на месте: раскручивает.
	circle = if want.Magnitude > 0.5 and was < 14 then circle * exp(-dt * 0.9) + k.turn * dt else 0
	local star = k.x * k.x + k.z * k.z < 30 and (want.Magnitude < 0.2 and one.m.calm > 0.1 or was < 9)
	if not own and not kind and one.air <= 0 and (star and was < 30 or abs(circle) > 6.6) and now > tired then
		circle = 0
		act("spin", 0, Rules.SPIN)
	end
	if own and now - own.at > own.over then
		tired = now + (if own.kind == "spin" then 5 else 0)
		own = nil
	end
	nojump(own ~= nil and own.kind == "fall", hum)
	one.m.push, one.m.brake, one.m.beat = want.Magnitude > 0.1 and not k.brake, k.brake, k.beat
	Lake.move(one, k.vx, k.vz, k.yaw)
end

---------------------------------------------------------------------------
-- Каждый кадр: кто где
---------------------------------------------------------------------------
local function watch(one: One, dt: number)
	local root, m = one.root, one.m
	local p = root.Position
	local v = (p - one.was) * V3(1, 0, 1) / max(dt, 1e-3)
	one.was = p
	local speed = if v.Magnitude > 70 then m.speed else v.Magnitude
	local _, yaw = root.CFrame:ToEulerAnglesYXZ()
	local turn = clamp(near(one.yaw, yaw) / max(dt, 1e-3), -12, 12)
	one.yaw = yaw
	local soft = 1 - exp(-dt * 9)
	local s = if one.player == Env.player then sim else nil
	if s then
		speed = math.sqrt(s.vx * s.vx + s.vz * s.vz)
		m.speed, m.slip = speed, s.slip
		m.turn += (s.turn - m.turn) * soft
	else
		local before = m.speed
		m.speed += (speed - m.speed) * soft
		m.turn += (turn - m.turn) * soft
		m.slip = if m.speed > 3 then near(math.atan2(-v.X, -v.Z), yaw) else 0
		-- Чужой виден только по тому, как едет: скорость держится или растёт, значит толкается.
		m.push = m.speed > 2 and m.speed - before > -2.5 * dt
		m.brake = abs(m.slip) > 1.05 and m.speed > 4
		if m.push then
			m.beat += dt * (1.05 + 0.75 * max(0, 1 - m.speed / 24))
		end
	end
	m.t += dt
	m.calm = if m.push then 0 else m.calm + dt
	m.still = if m.speed < 1 then m.still + dt else 0
	if m.brake then
		m.side = if near(yaw, math.atan2(-v.X, -v.Z)) < 0 then 1 else -1 -- куда едет: вправо от себя или влево
	end
	one.since += dt
	-- В воздухе?
	local up = p.Y - one.doll.d.stand - ICE
	local tied = one.mark and (one.mark.kind == "ring" or one.mark.kind == "fish")
	if up > 0.45 and not tied then
		if one.air == 0 then
			local g = Workspace.Gravity
			local jump = if one.hum.UseJumpPower then one.hum.JumpPower else math.sqrt(2 * g * one.hum.JumpHeight)
			one.long = clamp(2 * jump / g, 0.4, 1)
			chips(V3(p.X, ICE, p.Z), 0.4)
		end
		one.air += dt
	elseif one.air > 0 then
		if one.air > 0.12 then
			one.landed = 0
			chips(V3(p.X, ICE, p.Z), clamp(m.speed / 26, 0.4, 1))
			hear(p, "ice", 1.5, 0.3)
		end
		one.air = 0
	end
	one.landed += dt
end

-- Звук и снег по секундам занятия: один раз за занятие.
local function once(one: One, name: string, at: number, t: number): boolean
	if t >= at and not one.hits[name] then
		one.hits[name] = true
		return t < at + 0.4
	end
	return false
end
-- Точка колеи идёт за стопой на шаг: два сглаживания подряд, оба по пройденному пути, поэтому дуга одинакова на любой скорости.
local SOFT = 0.55
local function draw(pen: Pen, at: Vector3?)
	if not at then
		pen.at = nil
		return
	end
	local goal = V3(at.X, ICE + 0.05, at.Z)
	local was, mid = pen.at, pen.mid
	if not was or not mid or (goal - was).Magnitude > 6 then
		pen.at, pen.mid, pen.go = goal, goal, Vector3.zero
	else
		local k = 1 - exp(-(goal - mid).Magnitude / SOFT)
		mid = mid:Lerp(goal, k)
		local new = was:Lerp(mid, 1 - exp(-(mid - was).Magnitude / SOFT))
		pen.at, pen.mid = new, mid
		if (new - was).Magnitude > 0.02 then
			pen.go = (new - was).Unit
		end
	end
	local to = pen.at :: Vector3
	table.insert(moveParts, pen.part)
	table.insert(moveFrames, if pen.go.Magnitude > 0 then CFrame.lookAt(to, to + pen.go) else CF(to))
end
local function effects(one: One, kind: string?, t: number, a: number)
	local p = one.shown.Position
	local m = one.m
	local ride = one.on and one.air == 0 and (kind == nil or kind == "hand" or kind == "fling" or kind == "ring" or kind == "spin")
	for i, trail in one.trails do
		local foot = one.feet[i]
		local on = ride and foot ~= nil and foot.Position.Y - foot.Size.Y / 2 - one.blade - ICE < 0.22
		draw(one.pens[i], if on then (foot.CFrame * CF(0, 0, 0.1)).Position else nil)
		trail.Enabled = on
	end
	local hard = ride and (kind == nil or kind == "hand") and (m.brake and m.speed > 5 or abs(m.slip) > 0.42 and m.speed > 15 or abs(m.turn * m.speed) > 52 and m.speed > 16)
	one.spray.Enabled = hard or kind == "fall" and t > 0.5 and t < 1.6 and m.speed > 6
	if one.spray.Enabled then
		local go = one.yaw - m.slip -- снег летит туда, куда едет, чуть вверх
		table.insert(moveParts, one.jet)
		table.insert(moveFrames, CF(p + V3(0, 0.35, 0)) * A(0, go, 0) * A(-1.0, 0, 0))
		one.spray.Rate = if m.brake then 90 else 45
	end
	one.last += 1
	if hard and m.brake and not one.hits.brake then
		one.hits.brake = true
		hear(p, "snow_kick", 1.15, 0.55)
	elseif not m.brake then
		one.hits.brake = nil
	end
	if kind == nil and m.push and m.speed > 2 then
		local n = math.floor(m.beat)
		if one.gap.beat ~= n then
			one.gap.beat = n
			hear(p, "snow_kick", 2.1 + 0.2 * (n % 2), 0.12)
		end
	end
	if kind == "fall" then
		if once(one, "hit", Skate.HIT[a] or 0.5, t) then
			chips(p + V3(0, 0.3, 0), 1.1)
			hear(p, "land", 1.25, 0.8)
			hear(p, "oops", 1.2, 0.35)
		end
		if a == 3 and once(one, "knock", Skate.KNOCK, t) then
			local c = cracks[1]
			for _, o in cracks do
				c = if o.t > c.t then o else c
			end
			c.t = 0
			table.insert(moveParts, c.model)
			c.at = CF(V3(p.X, ICE + 0.03, p.Z)) * one.shown.Rotation * CF(0, 0, -3.1) * c.model.CFrame.Rotation
			table.insert(moveFrames, c.at)
			chips(c.at.Position, 0.9)
			hear(p, "ice", 0.75, 0.9)
			hear(p, "bong", 0.7, 0.4)
		end
	elseif kind == "spin" then
		if once(one, "go", 0.3, t) then
			hear(p, "bo_fly", 1.5, 0.3)
		end
		if t > 1.2 and t < 2.4 and one.last % 5 == 0 then
			Fx.burst(CF(p + V3(0, 0.3, 0)), 4, { color = Color3.new(1, 1, 1), color2 = Color3.fromHex("BFEFFF"), size = 0.55, life = 0.7, speed = 13, spread = 85, gravity = 10 })
		end
		if once(one, "ta", 2.72, t) then
			hear(p, "ice", 1.7, 0.4)
			chips(p, 0.6)
		end
	elseif kind == "fling" and once(one, "off", 0, t) then
		hear(p, "bo_fly", 1.2, 0.5)
		chips(p, 0.8)
	end
end

-- Что показывать сейчас: вид, секунда, число.
local function doing(one: One): (string?, number, number, Rules.Mark?)
	if one.player == Env.player and own then
		return own.kind, Lake.now() - own.at, own.a, nil
	end
	local m = one.mark
	if not m then
		return nil, 0, 0, nil
	end
	return m.kind, Lake.now() - m.at, m.a, m
end

local function read(one: One)
	local text = one.player:GetAttribute("Lake") :: string?
	if text ~= one.text then
		one.text = text
		if one.player == Env.player then
			if text and text == left then
				return
			end
			left = nil
		end
		local m = Rules.read(text)
		if one.player == Env.player and m and own and m.kind == own.kind then
			own.a = if own.kind == "fall" then m.a else own.a -- сервер решил, что подо льдом рыбина
			own.over = if own.kind == "fall" then Rules.FALL[m.a] or own.over else own.over
			return
		elseif one.player == Env.player and m and (m.kind == "fall" or m.kind == "spin") then
			return -- своё уже кончилось
		end
		change(one, m)
	end
end

-- Хоровод один на всех, кто в нём: угол, скорость и высота рук. Строка о толчке приходит с опозданием, поэтому угол её нагоняет, а не прыгает.
local rounds: { [number]: { seen: number, phi: number, w: number, k: number } } = {}
local function whirl(r: Rules.Ring): (number, number, number)
	local now = Lake.now()
	local phi, w = Rules.spin(r, now)
	local sum, n = 0, 0
	for _, one in all do
		if one.mark and one.mark.ring and one.mark.ring.id == r.id then
			sum, n = sum + one.doll.k, n + 1
		end
	end
	local s = rounds[r.id]
	if not s or now - s.seen > 1 then
		for id, o in rounds do
			if now - o.seen > 1 then
				rounds[id] = nil
			end
		end
		s = { seen = now, phi = phi, w = w, k = sum / n }
		rounds[r.id] = s
	end
	local dt = now - s.seen
	s.seen = now
	s.w += (w - s.w) * (1 - exp(-dt * 6))
	s.phi += s.w * dt
	s.phi += near(s.phi, phi) * (1 - exp(-dt * 5))
	s.k += (sum / n - s.k) * (1 - exp(-dt * 6))
	return s.phi, s.w, s.k
end

-- Поза. Каждый шаг после анимаций Roblox и походки, до бросков снега.
local function pose(one: One, dt: number)
	local root, doll, m = one.root, one.doll, one.m
	local from = root.CFrame + (if one.root.Anchored or m.still > 0 then Vector3.zero else root.AssemblyLinearVelocity * dt) -- друг в хороводе стоит корнем, а скорость у него могла остаться
	local _, yaw = from:ToEulerAnglesYXZ()
	local up = max(0, from.Position.Y - doll.d.stand - ICE)
	local floor = V3(from.Position.X, ICE + (if up < 0.3 and one.on then 0 else up) + one.blade, from.Position.Z)
	local at = CF(floor) * A(0, yaw, 0)
	local kind, t, a, mark = doing(one)
	local name, spec, soft: number? = "", nil :: any, nil
	local o: any = { from = from, ground = ICE + one.blade }
	if kind == "ring" and mark then
		local r = mark.ring :: Rules.Ring
		local now = Lake.now()
		local phi, w, tall = whirl(r)
		local far
		spec, far = Skate.ring(now, w, r.n, mark.k)
		-- Своё место и кисти помнятся от хоровода: кто-то вошёл или отпустил, и все переезжают, а не прыгают.
		local soon = 1 - exp(-dt * 7)
		local spot = 2 * pi * (mark.k - 1) / r.n
		one.gap.ang = (one.gap.ang or spot) + clamp(near(one.gap.ang or spot, spot) * soon, -4 * dt, 4 * dt)
		local ang = phi + one.gap.ang
		-- Руки тянутся: каждый встаёт так далеко, как они пускают, и висит на них.
		far = one.gap.far or far
		local foot = if one.feet[1] then one.feet[1].Size.Z / doll.k else 1
		-- Носки у самой середины, но не друг у друга на ногах.
		local toe = min(spec.lf.Z * -1, far / doll.k - (if r.n == 2 then 0.25 + 0.6 * foot elseif r.n == 3 then 1.6 else 2))
		spec.lf, spec.rf = V3(spec.lf.X, spec.lf.Y, -toe), V3(spec.rf.X, spec.rf.Y, -toe)
		local mid = Rules.AT + V3(r.x, Rules.ICE + one.blade, r.z)
		local goal = CFrame.lookAt(mid + V3(cos(ang), 0, sin(ang)) * far, mid)
		local long = clamp((one.start.Position - mid).Magnitude / 13, 0.6, 1) -- издалека съезжаются дольше
		one.gap.ringed = if one.since >= long then 1 else one.gap.ringed
		at = goal
		if not one.gap.ringed then -- ехал: докатывается, а не встаёт как вкопанный
			local e = ease(one.since / long)
			local p = (one.start.Position - mid) * V3(1, 0, 1)
			local go = (one.gap.go or Vector3.zero) * V3(1, 0, 1)
			local q = p + go * min(1, 4.5 * p.Magnitude / max(go.Magnitude, 0.1)) * (1 - exp(-5 * one.since)) / 5
			-- Заходит по кругу снаружи и встаёт на место, а не идёт сквозь тех, кто уже держится.
			local a0 = math.atan2(p.Z, p.X)
			local u = min(1, one.since / long)
			one.gap.turn = (one.gap.turn or 0) + w * dt * e
			-- Докрутить осталось столько, чтобы прийти на место вместе с кругом. Пока идёт, круг могли толкнуть.
			local rest = near(a0 + one.gap.turn + w * long * (0.5 - u ^ 3 + u ^ 4 / 2) + (one.gap.lead or 0), phi + spot + w * long * (1 - u))
			one.gap.lead = (one.gap.lead or 0) + (if one.gap.lead then clamp(rest * soon, -2.5 * dt, 2.5 * dt) else rest)
			local a = a0 + near(a0, math.atan2(q.Z, q.X)) * (1 - e) + one.gap.turn + one.gap.lead * e
			one.gap.ang = a - phi
			local to = mid + V3(cos(a), 0, sin(a)) * (q.Magnitude + (far - q.Magnitude) * e)
			-- Лицом к середине поворачивается от неё же: пока круг крутится, на другую сторону не перескочит.
			local function face(p: Vector3): number
				return math.atan2(p.X - mid.X, p.Z - mid.Z)
			end
			local _, look = one.start:ToEulerAnglesYXZ()
			at = CF(to) * A(0, face(to) + near(face(one.start.Position), look) * (1 - e), 0)
		end
		local k = doll.k
		local high = ICE + 0.3 + 2.75 * tall - (doll.held or 0) -- высота одна на двоих; тело ещё приподнимут над льдом, кисть остаётся
		local turn = A(0, -phi, 0)
		local inward = -V3(cos(ang), 0, sin(ang))
		local function point(side: number): Vector3
			local q, reach = spot + side * pi / 2, 0.5
			if r.n > 2 then
				q, reach = spot + side * (pi / r.n - 0.02 - 0.07 / Rules.WIDE[r.n]), Rules.WIDE[r.n] * cos(pi / r.n) -- держатся за пальцы: глубже предплечья вошли бы друг в друга
			end
			local new = V3(cos(q), 0, sin(q)) * reach
			local old = one.gap["at" .. side] :: Vector3?
			new = if old then old:Lerp(new, soon) else new
			one.gap["at" .. side] = new
			return V3(mid.X, high, mid.Z) + turn * new + (if r.n == 2 then inward * 0.12 else Vector3.zero) -- вдвоём пальцы чуть заходят за пальцы
		end
		local gripped = if one.gap.held then 1 else ease(one.since / 0.35) -- тянется к нему ещё издалека
		one.gap.held = if gripped >= 1 then 1 else nil
		o.lh = { at = point(1), n = if r.n == 2 then -inward else V3(0, 1, 0), w = gripped }
		o.rh = { at = point(-1), n = if r.n == 2 then -inward else V3(0, -1, 0), w = gripped }
		if one.since > long - 0.1 then
			local gap = -9
			for side, g in { L = o.lh, R = o.rh } :: { [string]: any } do
				if doll.man.limbs[side .. "H"] then
					gap = max(gap, (Man.shoulder(doll.man, side) - g.at).Magnitude - doll.arm * 2.05 * 0.97)
				end
			end
			one.gap.far = clamp(far - clamp(gap, -0.4, 0.4) * (1 - exp(-dt * 10)), if doll.d.knees then 1.1 else 0.7, 5) -- ближе колени вошли бы в колени; у R6 рука палкой и короче
		end
		o.gaze = mid + V3(0, 3.8 * k + 1.4 * max(0, sin(now * 0.9 + mark.k * 2)) * clamp((w - 5) / 5, 0, 1), 0)
		name, soft = "ring" .. r.n, 0.45
	else
		if one.gap.ringed or one.gap.far then
			one.gap.ringed, one.gap.far, one.gap.held, one.gap.ang, one.gap.at1, one.gap["at-1"], one.gap.lead, one.gap.turn = nil, nil, nil, nil, nil, nil, nil, nil
		end
		local line = if kind == "fish" and mark then lines[mark.a // 10] else nil
		if line and mark then
			local more
			at, spec, more = Fish.pose(line, mark, t, doll.k, doll.d.stand + one.blade, one.start)
			at += V3(0, one.blade, 0)
			for key, v in more do
				o[key] = v
			end
			name, soft = "fish", 0.18
		elseif kind == "fall" then
			spec = Skate.fall(a, t)
			at *= A(0, Skate.fallTurn(a, t), 0)
			name, soft = "fall" .. (if a == 1 then "1" else "2"), 0.1
		elseif kind == "spin" then
			spec = Skate.spin(t)
			at *= A(0, Skate.angle(t), 0)
			name, soft = "spin", 0.12
		elseif kind == "fling" and mark then
			spec = Skate.fling(t)
			if one.since < 0.9 and one.player ~= Env.player then -- корень друга ещё стоит, где взялись за руки, и долетает по сети с опозданием, а тело уже летит
				local q = one.start.Position + V3(mark.a, 0, mark.b) * one.since - Rules.AT
				local far = V3(q.X, 0, q.Z).Magnitude
				q *= min(1, (Rules.edge(math.atan2(q.Z, q.X)) - 2) / max(far, 1)) -- не сквозь сугроб
				q += Rules.AT
				local w = ease((one.since - 0.3) / 0.6)
				at = CF(V3(q.X, floor.Y, q.Z):Lerp(floor, w)) * one.start.Rotation:Lerp(at.Rotation, w)
			end
			name, soft = "fling", 0.12
		elseif one.air > 0 then
			local big = m.speed > 9
			spec = Skate.leap(one.air, one.long, nil)
			if big then
				at *= A(0, Skate.leapTurn(one.air, one.long), 0)
			end
			name, soft = "leap", 0.08
		elseif one.landed < (if m.push or m.brake then 0.85 else Skate.LAND) and m.speed > 6 then
			spec = Skate.leap(0, one.long, one.landed)
			name, soft = "land", 0.07
		else
			name, spec, soft = Skate.ride(m)
			if kind == "hand" then
				spec = Skate.hand(spec, t, one.side)
			end
		end
		if one.gap.off then -- с чурбака прыгают, а не переносятся
			local w = one.since / 0.45
			if w >= 1 or kind or (one.start.Position - at.Position).Magnitude < 0.6 and one.since < 0.05 then
				one.gap.off = nil
			else
				at = one.start:Lerp(at, ease(w))
				name, spec, soft = "off", Fish.off(w), 0.09
			end
		end
	end
	local next = at - V3(0, one.blade, 0)
	one.go = (next.Position - one.shown.Position) / max(dt, 1e-3)
	one.go *= min(1, 45 / max(one.go.Magnitude, 1))
	one.shown = next
	-- Вход на лёд и сход: поза подмешивается к походке.
	local w = ease(one.w)
	local before: { CFrame } = {}
	if w < 1 then
		for i, motor in one.joints do
			before[i] = motor.Transform
		end
	end
	Stance.put(doll, at, Stance.turnTo(doll, name, spec, dt, soft), dt, o)
	-- След поцелуя: носит его, пока не сойдёт со льда или не сотрётся.
	if kind == "fish" and mark and not one.smack and one.face then
		local side = Fish.printed(mark, t)
		if side then
			one.smack = { rig = Rig.new("lake_kiss"), at = mark.at + t, side = side }
		end
	end
	local smack, face = one.smack, one.face
	if smack and face then
		if Lake.now() > smack.at + PRINT then
			smack.rig.model:Destroy()
			one.smack = nil
		else
			Rig.place(smack.rig, doll.man.head * Fish.cheek(face.Size / 2, smack.side) * CF(0, -0.32, 0))
		end
	end
	if w < 1 then
		for i, motor in one.joints do
			motor.Transform = before[i]:Lerp(motor.Transform, w)
		end
	end
end
function Lake.pose(dt: number)
	local eye = Env.camera().CFrame
	for player, one in all do
		if one.char.Parent and one.w > 0 then
			-- В хороводе корень друга остался, где был, а тело нарисовано у середины: смотрим на оба места.
			for _, p in { one.root.Position, one.shown.Position } do
				local way = p - eye.Position
				if player == Env.player or way.Magnitude < SEE and (way.Magnitude < 14 or way:Dot(eye.LookVector) > 0) then
					Env.safe(pose, one, dt)
					break
				end
			end
		end
	end
end

---------------------------------------------------------------------------
-- Кнопка: подать руку или сесть с удочкой
---------------------------------------------------------------------------
local offer: { kind: string, at: CFrame, t: number }? = nil
local prompt: ProximityPrompt? = nil
local handle: Part? = nil
local showing = false
local function press()
	local o = offer
	if not o then
		return
	end
	asked = Lake.now() + 0.8
	if o.kind == "hand" then
		Net.Send("Lake.Hand")
	else
		Net.Send("Lake.Fish", if o.kind == "fish2" then 2 else 1)
	end
end
Lake.press = press
local function invite(one: One, dt: number)
	local best: any, found: CFrame?, high = nil, nil, 0
	local me = one.root.Position
	local kind = kindOf(one)
	local now = Lake.now()
	if (kind == nil) and Hud.free() and now > asked and one.air == 0 and Env.player:GetAttribute("Running") ~= true then
		for i, line in lines do
			local far = (line.seat.Position - me).Magnitude
			if far < 8.5 and not line.busy and one.m.speed < 20 then
				best, found, high = "fish" .. i, line.seat, 1.6
			end
		end
		if not best then
			local reach = Rules.REACH - (if offer and offer.kind == "hand" then 0 else 3)
			for _, other in all do
				local m = other.mark
				if other ~= one and other.on and (not m or m.kind == "hand" or m.kind == "ring" and (m.ring :: Rules.Ring).n < Rules.MOST) then
					local at = other.shown
					local far = (at.Position - me).Magnitude
					if far < reach then
						reach, best, found, high = far, "hand", at, 5.2
						if m and m.kind == "hand" and far < 5 and now > joined then -- въехал в протянутую руку
							joined, asked = now + 2, now + 0.8
							Net.Send("Lake.Hand")
						end
					end
				end
			end
		end
	end
	if best and found then
		if offer and offer.kind == best then
			offer.at, offer.t = found, offer.t + dt
		else
			offer = { kind = best, at = found, t = 0 }
		end
	else
		offer = nil
	end
	local o = offer
	if o and not prompt then
		handle = Make.anchor(o.at, folder)
		local p = Ui.new("ProximityPrompt", { ActionText = "", ObjectText = "", MaxActivationDistance = Rules.REACH + 8, RequiresLineOfSight = false, Enabled = false, Style = Enum.ProximityPromptStyle.Custom, KeyboardKeyCode = Enum.KeyCode.E, GamepadKeyCode = Enum.KeyCode.ButtonX }, handle) :: ProximityPrompt
		p.Triggered:Connect(press)
		prompt = p
	end
	local seen = o ~= nil and o.t > 0.25
	if prompt then
		prompt.Enabled = seen
	end
	if seen and o then
		table.insert(moveParts, handle :: Part)
		table.insert(moveFrames, o.at + V3(0, 2.5, 0))
		showing = true
		Ask.show(if o.kind == "hand" then "lake_hands" else "lake_fish", o.at, high, 1.2, me, dt, press, if o.kind == "hand" then "lake_hand" else "lake_fish")
	elseif showing then
		showing = false
		Ask.hide()
	end
end

---------------------------------------------------------------------------
-- Рыбина подо льдом
---------------------------------------------------------------------------
local shadeAt, shadeYaw = Rules.fish(0), 0
local function swim(dt: number, now: number)
	local r = shade
	if not r then
		return
	end
	local goal, hide = Rules.fish(now), 0
	local rush = 1.6
	for _, one in all do -- кого-то сейчас вытащит или стукнет снизу
		local kind, t, a, m = doing(one)
		if kind == "fall" and a == 3 and t > 0.9 and t < 3.3 then
			local p = (one.shown * CF(0, 0, -5.4)).Position - Rules.AT
			goal, rush = V3(p.X, 0, p.Z), 5
		elseif kind == "fish" and m and a % 10 == 3 then
			local u = t - Rules.CAST - m.b - Rules.PULL
			if u > -Rules.PULL - 1 and u < Fish.DIVE + 1.2 then
				goal, rush = V3(Rules.HOLE.x, 0, Rules.HOLE.z), 4
				hide = if u > 1.3 then 1 else 0
			end
		end
	end
	local step = (goal - shadeAt) * (1 - exp(-dt * rush))
	step = if step.Magnitude > 34 * dt then step.Unit * 34 * dt else step
	shadeAt += step
	if step.Magnitude > 0.5 * dt then
		shadeYaw += near(shadeYaw, math.atan2(-step.X, -step.Z)) * (1 - exp(-dt * 5))
	end
	local v = step.Magnitude / max(dt, 1e-3)
	local beat = sin(now * (2.6 + v * 0.05))
	Rig.set(r, "Mid", 0, 0.16 * beat, 0)
	Rig.set(r, "Tail", 0, 0.34 * sin(now * (2.6 + v * 0.05) - 0.9), 0)
	Rig.place(r, CF(Rules.AT + shadeAt + V3(0, if hide > 0 then -3 else 0.24, 0)) * A(0, shadeYaw - 0.08 * beat, 0))
end

---------------------------------------------------------------------------
-- Камера у лунки и в хороводе
---------------------------------------------------------------------------
local function lens(dt: number)
	local c = Env.camera()
	local one = mine()
	local v = cam
	if v then
		v.t += dt
		local m = one and one.mark
		if v.out then
			v.out += dt
			local w = ease(v.out / 0.45)
			local root = one and one.root or nil
			if root then
				local focus = root.Position + V3(0, 1.5, 0)
				local look = v.from.LookVector
				local back = CFrame.lookAt(focus - look * v.zoom, focus)
				c.CFrame, c.FieldOfView = v.from:Lerp(back, w), v.fov + (70 - v.fov) * w
			end
			if w >= 1 or not root then
				cam = nil
				c.CameraType, c.FieldOfView = Enum.CameraType.Custom, 70
			end
		elseif m and m.kind == "fish" then
			local eye, see, wide = Fish.camera(m, Lake.now() - m.at)
			local seat = Rules.seat(m.a // 10)
			local w = ease(v.t / 1.3)
			c.CFrame, c.FieldOfView = v.from:Lerp(CFrame.lookAt(seat * eye, seat * see), w) * Fx.shakeOffset(dt), v.fov + (wide - v.fov) * w
		else
			view(false)
		end
	elseif one then
		-- Чем быстрее хоровод, тем шире видно
		local r = one.mark and one.mark.ring
		local goal = 0
		if r then
			local _, w = Rules.spin(r, Lake.now())
			goal = 13 * clamp((w - Rules.CALM) / 7, 0, 1)
		elseif one.m.speed > 24 then
			goal = 5
		end
		if fov > 0.02 or goal > 0 then
			fov += (goal - fov) * (1 - exp(-dt * 3))
			c.FieldOfView = 70 + fov
			if fov <= 0.02 then
				c.FieldOfView, fov = 70, 0
			end
		end
	end
end

local seen, begun = 0, false
local skip = 0
-- Озеро строится по частям. rest зовётся после каждой: экран загрузки ждёт, пока готово всё, иначе вещи возникали бы на глазах.
local function begin()
	if not begun then
		begun = true
		folder.Parent = Rig.root
		plan()
	end
end
function Lake.raise(rest: () -> ())
	begin()
	while todo[1] do
		(table.remove(todo, 1) :: () -> ())()
		rest()
	end
end
function Lake.update(dt: number)
	local camp = Hud.home() or cam ~= nil or Env.test
	if not Lake.ready then
		if camp and State.data and State.data.intro then
			begin()
			if todo[1] then
				(table.remove(todo, 1) :: () -> ())()
			end
		end
		return
	end
	local eye = Env.camera().CFrame
	local far = (eye.Position - Rules.AT).Magnitude
	local me = mine()
	if not camp then
		if me then
			Lake.quit()
		end
		for _, one in all do
			part(one)
		end
		return
	elseif far > QUIET and not me and next(all) == nil then
		seen += dt
		if seen < 0.5 then
			return
		end
		seen = 0
	elseif far > 45 and not me and not cam and next(all) == nil then -- никого нет: рыбина и поплавки через два кадра на третий
		seen += dt
		skip = (skip + 1) % 3
		if skip ~= 0 then
			return
		end
		dt, seen = seen, 0
	end
	local now = Lake.now()
	for _, player in Env.players() do
		local char = player.Character
		local one = all[player]
		if one and (one.char ~= char or not one.root.Parent) then
			if player == Env.player then
				own, sim, held = nil, nil, nil
				if cam then
					if not cam.out then
						Hud.show(true)
					end
					cam = nil
					eye = Env.camera().CFrame
					Env.camera().CameraType, Env.camera().FieldOfView = Enum.CameraType.Custom, 70
				end
			end
			part(one)
			one = nil :: any
		end
		local root = char and char:FindFirstChild("HumanoidRootPart") :: BasePart?
		if not root then
			continue
		end
		local p = root.Position
		local busy = one and one.mark ~= nil
		local on = busy or p.Y < 26 and Rules.on(p, if one and one.on then 1.2 else -0.4) and player:GetAttribute("Running") ~= true and player:GetAttribute("Mount") == nil and ((player:GetAttribute("Snowman") :: number?) or 0) <= now
		if one or on and (p - eye.Position).Magnitude < SEE then
			local it = one or meet(player, char :: Model)
			if it then
				if on and not it.on and player == Env.player then
					sim = nil
				elseif not on and it.on then -- съехал: дальше идёт ногами
					hear(p, "snow_hit", 1.5, 0.3)
					if player == Env.player then
						release(it)
					end
				end
				it.on = on
				it.w = clamp(it.w + (if on then dt else -dt) * 4.5, 0, 1)
				Walk.off[player] = if on and it.w >= 1 then true else nil
				if not on and it.w <= 0 then
					part(it)
				else
					read(it)
					watch(it, dt)
					local kind, t, a = doing(it)
					effects(it, kind, t, a)
				end
			end
		end
	end
	for player, one in all do
		if not player.Parent then
			part(one)
		end
	end
	-- Удочки
	for i, line in lines do
		local used = false
		for _, one in all do
			local m = one.mark
			if m and m.kind == "fish" and m.a // 10 == i then
				used = true
				Fish.step(line, m, now - m.at, one.doll.k, function(name: string, pitch: number, loud: number)
					hear(line.seat.Position, name, pitch, loud)
				end, one.doll.man.head, if one.face then one.face.Size / 2 else nil)
			end
		end
		if not used then
			Fish.idle(line, dt)
		end
	end
	for _, c in cracks do
		if c.t < 9 then
			c.t += dt
			local k = min(1, c.t / 0.07) * (if c.t > 7 then max(0, 1 - (c.t - 7) / 1.5) else 1)
			c.model.Size = c.size * V3(max(k, 0.01), 1, max(k, 0.01))
			if c.t >= 9 then
				table.insert(moveParts, c.model)
				table.insert(moveFrames, CF(0, -50, 0))
			end
		end
	end
	if far < QUIET then -- тень рыбины издалека не видно
		swim(dt, now)
	end
	me = mine()
	if me then
		invite(me, dt)
	elseif showing then
		showing = false
		Ask.hide()
	end
	lens(dt)
end

Lake.fall = crash -- съёмка роняет, когда ей надо
function Lake.drive(dt: number)
	drive(dt)
end
function Lake.jump()
	jumped = true
end
function Lake.init()
	Snow.under = Lake.pose
	if Env.test then
		return
	end
	UserInputService.JumpRequest:Connect(Lake.jump)
	RunService:BindToRenderStep("Lake", Enum.RenderPriority.Input.Value + 1, drive)
end

return Lake
