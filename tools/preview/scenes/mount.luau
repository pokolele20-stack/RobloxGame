-- Верхом: настоящий код Mount на ровном снегу. SCENE=mount strip.sh <дело>_<вид>: sit, rush, ride, turn, jump, trick, idle, down, all; виды film (камера игры), side, left, front, back, top, near.
-- Зверь: _dome трицератопс, _fire дракон, _hoop кобра, без пометки волк. _far дальше камера.
-- _r6, _tall (0.8), _hz24, _hz60, _phone, _camp (в лагере), _guest: верхом чужой, корень приходит по сети рывками и с опозданием.
local arg = "--ARG"
local what, view = string.match(arg, "^(%w+)_(%a+)")
local hz = tonumber(string.match(arg, "hz(%d+)") or "") or 30
local Mount, Walk, Gait = mod("Mount"), mod("Walk"), mod("Gait")
local V3 = Vector3.new
_G.Near, _G.Warm, _G.Tint = 150, true, true
env.view = if string.find(arg, "phone") then Vector2.new(844, 390) else Vector2.new(1500, 700)
local now = 1000
Mount.now = function() return now end
mod("Lake").now = Mount.now
State.set(state({ speed = 9e6, best = 40000, runs = 20, hatched = 20, settings = { mill = true } }))
World.init() Hud.init() Windows.init()
local camp = string.find(arg, "_camp") ~= nil
if camp then Camp.build() end
World.zone(1)
char:Destroy()
local ICE = 0.5
local AT = if camp then V3(0, 0, 0) else V3(4000, 0, 4000)
local ground: any = nil
if not camp then
	local p = Instance.new("Part") ground = p p.Anchored = true p.Size = V3(1600, 2, 1600) p.CFrame = CFrame.new(4000, ICE - 1, 4000) p.Color = Color3.fromHex("E6EFFA") p.Parent = WS
	for i = -40, 40 do for _, x in { -14, 14 } do local q = Instance.new("Part") q.Anchored = true q.CanCollide = false q.Size = V3(1, 0.1, 1) q.CFrame = CFrame.new(4000 + x, ICE + 0.02, 4000 + i * 8) q.Color = Color3.fromHex("9FB4D8") q.Parent = WS end end
end
local bodies = {}
local function ready(model)
	local joints = {}
	for _, o in model:GetDescendants() do
		if o:IsA("AnimationConstraint") then
			local m = Instance.new("Motor6D")
			m.Name, m.C0, m.C1, m.Part0, m.Part1 = o.Name, o.Attachment0.CFrame, o.Attachment1.CFrame, o.Attachment0.Parent, o.Attachment1.Parent
			m.Parent = o.Parent o:Destroy()
		end
	end
	for _, o in model:GetDescendants() do
		if o:IsA("Motor6D") then joints[o] = o.C0 elseif o:IsA("BasePart") then o.Anchored = o.Name == "HumanoidRootPart" end
	end
	table.insert(bodies, { model = model, joints = joints })
	return model
end
if string.find(arg, "_r6") then
	real:Destroy()
	local look = Instance.new("HumanoidDescription")
	for part, hex in { Head = "F5CD30", LeftArm = "F5CD30", RightArm = "F5CD30", Torso = "1D74D8", LeftLeg = "8FC63D", RightLeg = "8FC63D" } do look[part .. "Color"] = Color3.fromHex(hex) end
	real = game:GetService("Players"):CreateHumanoidModelFromDescription(look, Enum.HumanoidRigType.R6)
	real.HumanoidRootPart.Transparency = 1
end
if string.find(arg, "_tall") then real:ScaleTo(0.8) end
real.Name = "Me" real.Parent = WS me.Character = real
ready(real)
me.Parent = true
local hum, r = real:FindFirstChildOfClass("Humanoid"), real.HumanoidRootPart
local high = if real:FindFirstChild("LeftFoot") then hum.HipHeight + r.Size.Y / 2 else 3
if what == "tour" then AT = V3(0, 0, -34) end
r.CFrame = CFrame.new(AT.X, ICE + high, AT.Z) * CFrame.Angles(0, if what == "tour" then math.pi else 0, 0)
-- Физики нет: ходит и прыгает сцена.
local hop, vy = 0, 0
local aloft = false
local gait, pace = if real:FindFirstChild("LeftFoot") then Walk.measure(real) else nil, Vector3.zero
Mount.move = function(one, vx, vz, yaw)
	local p = one.root.Position
	pace = V3(vx, 0, vz)
	one.root.CFrame = CFrame.new(p.X + vx / hz, p.Y, p.Z + vz / hz) * CFrame.Angles(0, yaw, 0)
end
local stick, sent = Vector3.zero, {}
Mount.input = function() return stick end
Net.Send = function(name) if name == "Mount.Off" then me.attrs.Mount = nil end end
local cam = WS.CurrentCamera
-- Чужой: его ведёт не этот экран. Корень приходит двадцать раз в секунду с опозданием 0,15 с и между письмами плавно догоняет, как по сети.
local KIND = "storm_wolf" -- слово в имени сцены: часть имени вида (_phoenix, _shoebill) или короткое из списка
for word, kind in { dome = "prism_ceratops", fire = "inferno_dragon", hoop = "hoop_cobra", mammoth = "frost_mammoth", hare = "frost_jerboa" } do if string.find(arg, "_" .. word) then KIND = kind end end
for kind in require(Shared.Mounts).KIND do for _, word in string.split(kind, "_") do if string.find(arg .. "_", "_" .. word .. "_", 1, true) then KIND = kind end end end
for kind in require(Shared.Mounts).KIND do if string.find(arg, kind, 1, true) then KIND = kind end end -- имя целиком важнее одного слова: crystal есть у трёх зверей
local SEA: { [string]: { any } } = { kraken = { "candy_kraken", 1.5, 2.2 }, nautilus = { "crystal_nautilus", 1.3, 1.2 }, narwhal = { "frost_narwhal", 1.3, 0.5 }, hippocampus = { "candy_hippocampus", 1.3, 1 }, glaucus = { "candy_glaucus", 1.2, 0 }, angler = { "toxic_angler", 1.3, 1 }, hydra = { "toxic_hydra", 1.6, 2 }, anomalocaris = { "star_anomalocaris", 1.3, 0.5 }, leviathan = { "astral_leviathan", 1.6, 1.5 }, moth = { "moon_moth", 1.4, 1 } } -- вид, во сколько раз дальше камера, насколько выше целит
local sea = nil
for word, v in SEA do if string.find(arg, "_" .. word) then sea = v end end
local guest = string.find(arg, "_guest") ~= nil
if string.find(arg, "_beside") then Mount.source = function() local at = me.Character.HumanoidRootPart.Position return CFrame.new(at) * CFrame.Angles(0, 0.5, 0) * CFrame.new(-4.5, 0, -8) * CFrame.Angles(0, 2.3, 0) end end -- зверь уже стоит рядом, как во дворе
local mail, truth, sentAt = {}, nil, 0
if guest then
	local ghost = person("Зритель", { Plot = 2 }, nil) ghost.UserId, ghost.Parent = 99, true
	env.player = ghost
	env.players = { me }
	truth = r.CFrame
end
local function net(dt)
	if not guest then return end
	local one = Mount.all[me]
	if one and one.phase == "up" and one.t > 0.35 then truth = truth:Lerp(CFrame.new(one.goal.X, truth.Y, one.goal.Z) * one.goal.Rotation, 1 - math.exp(-dt * 6)) end
	if one and one.phase == "down" and one.t > 0.35 then local to = one.goal * CFrame.new(one.side * (one.look.wide + 1.15), 0, one.look.seat.Z * one.body.s) * CFrame.Angles(0, one.side * math.pi / 2, 0) truth = to + V3(0, high, 0) end
	if one and one.phase == "ride" and stick.Magnitude > 0 then truth *= CFrame.Angles(0, -0.5 * dt, 0) * CFrame.new(0, 0, -34 * stick.Magnitude * dt) end
	truth = CFrame.new(truth.X, ICE + high + hop, truth.Z) * truth.Rotation
	if now - sentAt > 0.05 then sentAt = now table.insert(mail, { now + 0.15, truth }) end
	while mail[2] and mail[2][1] <= now do table.remove(mail, 1) end
	if mail[2] and mail[1][1] <= now then r.CFrame = mail[1][2]:Lerp(mail[2][2], (now - mail[1][1]) / (mail[2][1] - mail[1][1])) end
end
local VIEW = { wide = { V3(-20, 9, -20), V3(0, 7, -2), 42 }, long = { V3(-30, 8, 4), V3(0, 4, 4), 42 }, feet = { V3(-24, 4, 0.5), V3(0, 2.9, 0.5), 42 }, close = { V3(14.5, 5, 0), V3(0, 4.6, 0), 42 }, open = { V3(-13, 5, -13), V3(-1, 4, 0), 42 }, side = { V3(19, 5, 0), V3(0, 4.3, 0), 42 }, left = { V3(-19, 5, 0), V3(0, 4.3, 0), 42 }, legs = { V3(15, 3, 0.5), V3(0, 2.7, 0.5), 34 }, near = { V3(11, 7, 1), V3(0, 6, 0.5), 45 }, front = { V3(2.5, 6, -19), V3(0, 4.6, 0), 42 }, back = { V3(3, 10, 17), V3(0, 5, 0), 45 }, top = { V3(1, 26, 9), V3(0, 3, 0), 40 }, face = { V3(-6, 7.5, -17), V3(0, 4.6, 0), 42 }, quarter = { V3(-13, 7, -13), V3(0, 4.4, 0), 42 } }
local see, eye, turn, last = nil, nil, nil, nil
local big = if sea then sea[2] elseif string.find(arg, "_mammoth") then 1.6 elseif string.find(arg, "_hare") then 1.6 elseif string.find(arg, "_hoop") then 1.5 else 1
local rise = if sea then sea[3] else 0 -- высоким камера целит выше
if sea and what == "jump" then big *= if string.find(arg, "_glaucus") then 1.85 elseif big > 1.4 then 1.1 else 1.3 rise += 2.6 elseif what == "run" and string.find(arg, "_hydra") then big = 1.25 end -- прыжок целиком в кадре
local view0 = nil -- камера игрока до правок Mount.eye
local function lens(dt)
	local one = Mount.all[me]
	if view == "film" then
		-- Как в игре: сама камера стоит, куда игрок её поставил, идёт за поворотом только на ходу; остальное делает Mount.eye.
		local _, yaw = r.CFrame:ToEulerAnglesYXZ()
		eye = eye or yaw
		if one and view0 then local look = (view0 :: CFrame).LookVector eye = math.atan2(-look.X, -look.Z) end
		if one and one.phase == "ride" and stick.Magnitude > 0 then eye += math.clamp((yaw - eye + math.pi) % (2 * math.pi) - math.pi, -2.2 * dt, 2.2 * dt) end
		local l = Mount.lens()
		cam.CFrame = CFrame.new(r.Position + V3(0, 1.5, 0) + r.CFrame:VectorToWorldSpace(hum.CameraOffset)) * CFrame.Angles(0, eye, 0) * CFrame.Angles(-0.3, 0, 0) * CFrame.new(0, 0, if l then l.dist else 12.5)
		cam.FieldOfView = 70
		return
	end
	local v = VIEW[view]
	local at = if one and one.body.base then one.at else CFrame.new(r.Position - V3(0, high, 0)) * r.CFrame.Rotation
	local _, yaw = at:ToEulerAnglesYXZ()
	if (what == "sit" or what == "down") and (one or last) then last = if one then (if what == "sit" and last then last:Lerp(one.goal, 0.2) else one.goal) else last _, yaw = last:ToEulerAnglesYXZ() at = last end
	turn = turn or yaw
	turn += ((yaw - turn + math.pi) % (2 * math.pi) - math.pi) * (if what == "turn" then 0 else 1 - math.exp(-dt * 10))
	local p = V3(at.X, ICE, at.Z)
	see = if see then see:Lerp(p, 1 - math.exp(-dt * 30)) else p
	local spin = CFrame.new(see) * CFrame.Angles(0, turn, 0)
	cam.CFrame, cam.FieldOfView = CFrame.lookAt(spin * (v[1] * (if string.find(arg, "_far") then 1.8 else big)), spin * (v[2] * (if string.find(arg, "_far") then 1.35 else big) + V3(0, rise, 0))), v[3]
end
local function step(dt)
	now += dt tapeClock += dt
	if ground then ground.CFrame = CFrame.new(r.Position.X, ICE - 1, r.Position.Z) end -- запись бросает деталь, если до её середины далеко: земля едет с игроком
	Mount.drive(dt)
	if hop > 0 or vy > 0 then vy -= 196.2 * dt vy = Mount.fall(vy, dt) or vy hop = math.max(0, hop + vy * dt) if hop == 0 then vy = 0 end end
	net(dt)
	if camp then ICE = Mount.ground(V3(r.Position.X, 3, r.Position.Z), 2, 8) or ICE end -- физики нет: на дороге и на снегу вокруг пол разный
	if not guest then r.CFrame = CFrame.new(r.Position.X, ICE + high + hop, r.Position.Z) * r.CFrame.Rotation end
	for _, b in bodies do for m, c0 in b.joints do m.C0, m.Transform = c0, CFrame.identity end end -- C0 тоже: иначе езда снимет мерку с тела посреди шага, и руки мимо
	local on = Mount.all[me]
	if gait and (not on or on.phase == "come") then -- пока не в седле, ноги ведёт походка, как в игре
		if not on then pace = Vector3.zero end
		if aloft then gait.g, aloft = Gait.new(gait.body, gait.g.clock), false end -- после седла походка с чистого листа, как в Walk: иначе стопа тянется к следу до посадки
		for _ = 1, 2 do Walk.put(gait.parts, Gait.step(gait.g, dt / 2, r.CFrame + pace * dt, pace, ICE, nil), 1) end
	elseif on then
		aloft = true
	end
	Mount.pose(dt)
	World.update(dt)
	if camp then Camp.update(dt, true) end
	Mount.update(dt) FxRec.update(dt) mod("YardLand").step(dt) Rig.flush()
	for _, b in bodies do for m, c0 in b.joints do m.C0 = c0 * m.Transform end end
	lens(dt)
	if view == "film" then Mount.eye(dt) view0 = Mount.base() or cam.CFrame end
end
-- Замеры: место костей, лап, седла и рук.
local gone -- зверь, с которого слезли: его кости пишутся, пока не уйдёт
_G.Mark = function(f)
	local top = real:FindFirstChild("Head")
	f.who = if top then { top.Position.X, top.Position.Y, top.Position.Z } else nil -- камеру меряет camnum.py
	local glass = Mount.lens()
	f.dist = if glass then glass.dist else 12.5
	local one = Mount.all[me]
	if not one and gone then
		f.bones = {}
		for _, n in gone.rig.nodes do f.bones[n.name] = { n.world:GetComponents() } end
	end
	if not one or not one.body.base then return end
	local b = one.body
	gone = b
	local list = {}
	local function put(p) return { r3(p.X * 10) / 10, math.floor(p.Y * 1000) / 1000, math.floor(p.Z * 1000) / 1000 } end
	for _, l in b.legs do
		local edge = if l.roll >= 0 then -l.tip else l.heel
		local tip = b.rig.nodes[l.b[3] or l.b[2]].world * (if l.palm then l.palm:Inverse() else CFrame.identity) * (if l.b[3] then V3(0, -l.a.Y, edge) else l.v2 - V3(0, l.a.Y, 0)) -- по настоящей кости, а не по расчёту
		list[l.name] = { if l.tear then "off" else l.mode, 0, 0, 0, math.floor(l.roll * 100) / 100, math.floor(tip.X * 1000) / 1000, math.floor(tip.Y * 1000) / 1000, math.floor(tip.Z * 1000) / 1000 }
	end
	for _, l in b.armList or {} do -- щупальца: сустав, которым стоит на снегу
		if l.kind ~= "B" then
			local tip = b.rig.nodes[l.i[3]].world.Position - V3(0, 0.95 * b.s, 0)
			list[l.name] = { if l.mode == "step" then "step" elseif l.mode == "on" and not l.lost then "on" else "free", 0, 0, 0, 0, math.floor(tip.X * 1000) / 1000, math.floor(tip.Y * 1000) / 1000, math.floor(tip.Z * 1000) / 1000 }
		end
	end
	local seat = one.at * require(Client.mounts.Kit).seat(b)
	local g1, g2 = one.at * require(Client.mounts.Kit).grip(b, -1), one.at * require(Client.mounts.Kit).grip(b, 1)
	local hands = one.hands or { 0, 0 }
	f.m = { s = b.s, hz = hz, floor = ICE, at = { one.at.X, one.at.Y, one.at.Z }, hand = hands, phase = one.phase, state = b.state, legs = list, seat = { seat:GetComponents() }, grip = { put(g1), put(g2) }, w = one.w, roll = b.own and b.own.w or 0, spec = one.doll.spec and one.doll.spec.hip.Y, speed = r3(b.info.speed), ph = r3(b.phase), y = r3(b.body.Y), pitch = r3(select(1, b.body:ToEulerAnglesYXZ())), trick = one.trick }
	local men = {}
	for _, p in real:GetChildren() do if p:IsA("BasePart") and p.Name ~= "HumanoidRootPart" then men[p.Name] = { { p.CFrame:GetComponents() }, { p.Size.X, p.Size.Y, p.Size.Z } } end end
	f.man = men
	local bones = {}
	for _, n in b.rig.nodes do local w = n.world bones[n.name] = { w:GetComponents() } end
	f.bones = bones
end
lens(0)
local function run(sec, record, act)
	for i = 1, math.floor(sec * hz + 0.5) do
		if act then act(i / hz) end
		step(1 / hz)
		if record then snap(arg) end
	end
end
local function sit(record)
	run(0.3, false)
	me.attrs.Mount = require(Shared.Mounts).write(KIND .. ":normal:10", now)
	run(if require(Client.mounts[require(Shared.Mounts).KIND[KIND]]).glide then 4.8 else 3.9, record) -- дракон дольше летит
end
local function jump() if hop == 0 then vy = 50 * (Mount.all[me] and Mount.all[me].look.spring or 1) end end
if what == "sit" then sit(true)
elseif what == "rush" then -- ручка вперёд с самого нажатия: обрыв хвоста посадки и схода, без рывка
	stick = V3(0, 0, -1) run(0.3, false) me.attrs.Mount = require(Shared.Mounts).write(KIND .. ":normal:10", now) local told = false
	run(8, true, function(t) if t > 5.5 and not told then told = true me.attrs.Mount = nil end end)
elseif what == "push" then stick = V3(0, 0, -1) sit(true) run(0.7, true) -- жмёт вперёд с самого начала: хвост посадки обрывается
elseif what == "idle" then sit(false) for i = 1, 14 do run(1, true) local one = Mount.all[me] if one then one.tired = 4 end end
elseif what == "ride" then
	sit(false)
	run(6.4, true, function(t) stick = if t < 0.2 then Vector3.zero elseif t < 1.7 then V3(0, 0, -0.17) elseif t < 3 then V3(0, 0, -0.36) elseif t < 5 then V3(0, 0, -1) else Vector3.zero end)
elseif what == "run" then sit(false) stick = V3(0, 0, -1) run(1.5, false) run(1.95, true)
elseif what == "walk" then sit(false) stick = V3(0, 0, -0.17) run(1.5, false) run(1.6, true)
elseif what == "trot" then sit(false) stick = V3(0, 0, -0.36) run(1.5, false) run(1.2, true)
elseif what == "turn" then
	sit(false)
	run(6.5, true, function(t) stick = if t < 0.8 then V3(0, 0, 1) elseif t < 2 then Vector3.zero elseif t < 3 then V3(0, 0, -1) elseif t < 4 then V3(1, 0, -0.3).Unit elseif t < 5 then V3(0, 0, 1) else Vector3.zero end)
elseif what == "jump" then sit(false) stick = V3(0, 0, -1) run(1.4, false) run(0.2, true) jump() if KIND == "inferno_dragon" then run(0.62, true) Mount.jump() run(2.1, true) else run(1.3, true) end
elseif what == "hop" then sit(false) run(0.3, false) run(0.1, true) jump() run(if KIND == "inferno_dragon" then 2.4 else 1.4, true)
elseif what == "trick" then sit(false) run(5.2, false) run((if string.find(arg, "_mammoth") then 6 else 6.8), true)
elseif what == "down" then sit(false) run(0.4, false) if guest then me.attrs.Mount = nil else mod("Mount").press() end run(if KIND == "frost_jerboa" then 5 else 3.6, true)
elseif what == "tour" then -- по лагерю: сел, проехал, прыгнул, трюк, слез
	sit(true)
	run(4.6, true, function(t) local a = 0.55 * math.sin((t - 0.6) * 1.5) stick = if t < 0.3 then Vector3.zero elseif t < 0.9 then V3(0, 0, 0.36) else V3(math.sin(a), 0, math.cos(a)) end)
	jump() run(1.4, true) stick = Vector3.zero run(0.8, true) local one = Mount.all[me] if one then one.tired = 4 end run(6.4, true) Mount.press() run(4, true)
elseif what == "all" then
	sit(true)
	run(5, true, function(t) stick = if t < 0.4 then Vector3.zero elseif t < 1 then V3(0, 0, -0.3) else V3(math.clamp((t - 2.6) * 2, 0, 1), 0, -1).Unit end)
	jump() run(if KIND == "inferno_dragon" then 2.4 else 1.5, true) stick = Vector3.zero run(4, true) Mount.press() run(3.4, true)
end
return tapeOut()
