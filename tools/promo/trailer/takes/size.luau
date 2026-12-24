-- «Размер»: пять зверей приходят к игроку один за другим, каждый больше прошлого (docs/tiktok.md). Рост как в лагере: Party.reach(зверь, 6, 1), не выше 24.
-- Двигает их игра телом из сцен вылупления (Acting): путь по местам, лапы не скользят. Оси как там: зритель со стороны -Z (вперёд по трассе), право экрана это -X.
Hud.init() Windows.init()
local pets, team5 = team({ "frost_jerboa:normal:100" })
State.set(state({ speed = 9000, pets = pets, team = team5, best = 0, runs = 9, sleds = { sled_start = true }, sled = "sled_start", settings = SEEN }))
RunView.begin(false, 1, State.data.stats)
roll(1)
local BASE = Zones.list[2].start + 1500 -- лес: на зелёном видны и синие, и огненные
place(2, BASE)
wipe(BASE - 420, BASE + 420) TV.fill(BASE - 420, BASE + 420) bare()
s.d, s.x, s.y, s.v = BASE, 0, 0, 0
if GuardT.rig then GuardT.rig:destroy() GuardT.rig = nil end
local V, clamp, sin, cos, pi, exp = Vector3.new, math.clamp, math.sin, math.cos, math.pi, math.exp
local HERE = mod("Path").frame(BASE, 0, 0)
WS.CurrentCamera.CFrame = HERE * CFrame.new(0, 12, -60) * CFrame.Angles(0, math.pi, 0) -- запись берёт только то, что рядом с камерой
local function ease(u) u = clamp(u, 0, 1) return u * u * (3 - 2 * u) end
math.randomseed(7)
local ActingT, AnimT = mod("Acting"), mod("Animator")
local t = 0
local cues = {}
local function cue(at, fn) table.insert(cues, { at = at, fn = fn }) end
local shook = 0 -- толчок от тяжёлой лапы: игрока и мелких подбрасывает
local function snow(at, n, size, speed) FxRec.burst(HERE * CFrame.new(at), n, { color = Color3.fromHex("F4FFE6"), color2 = Color3.fromHex("C9EFA8"), size = size, life = 0.9, speed = speed, spread = 80, smoke = true, gravity = 6, drag = 2 }) end
local function slam(at, k)
	snow(at + V(0, 0.4, 0), math.floor(10 + 14 * k), 1.2 + 1.8 * k, 10 + 16 * k)
	SoundRec.play("smash", 0.5, k) shook = math.max(shook, k)
end
local cast = {}
-- life: секунда, с которой зверь в кадре. stops: путь, moves: движения тела { имя, секунда, длина, сила, сторона }.
local function join(id, level, life, stops, moves, keys)
	local reach = math.min((6 + (PetData.pets[id].size - 6)) * PetData.grown(level), 24)
	local rig = PartyT.petRig(id, "normal", reach)
	local a = ActingT.new(HERE)
	rig.anim.act = a
	a.keys = keys or {}
	local one = { id = id, rig = rig, a = a, life = life, where = ActingT.path(stops), h = rig.size.Y, hop = 0, hopV = 0 }
	a.onFoot = function(_, at, power) if t > life and one.h * power > 9 then snow(at, 3, one.h * 0.06, 6) if one.h > 14 then SoundRec.play("smash", 0.8, 0.3) end end end
	for _, m in moves do ActingT.add(a, m[1], m[2], m[3], m[4], m[5]) end
	table.insert(cast, one)
	print(id, "рост", rig.size.Y, "ширина", rig.size.X, "длина", rig.size.Z)
	return one
end
-- Зайчик прискакивает к ногам, потом вздрагивает от каждого следующего.
join("frost_jerboa", 1, 0, { { -0.1, -6.6, 9, yaw = -0.2 }, { 0.32, -5.4, 2.4, yaw = -0.2, how = "leap", high = 3, sink = 0.05, set = 0.08 }, { 0.38, -5.4, 2.4, yaw = -0.2 }, { 0.8, -3.2, -3.6, yaw = 0.1, how = "leap", high = 3.4, sink = 0.06, set = 0.16 }, { 2.3, -3.2, -3.6, yaw = 0.1 },
	{ 4.5, -3.2, -3.6, yaw = -0.5 }, { 9, -3.2, -3.6, yaw = 0.2 }, { 13, -3.2, -3.6, yaw = 0 } },
	{ { "tilt", 1.0, 0.8, 1.2, 1 }, { "crouch", 2.0, 0.7, 1 }, { "look", 4.2, 1.2, 1, 1 }, { "crouch", 6.7, 1.6, 1.2 }, { "tilt", 9.4, 1, 1.2, -1 }, { "sneeze", 10.6, 0.9, 1 } })
-- Кабан влетает юзом слева.
join("lava_babirusa", 6, 1.5, { { 1.5, 26, 9, yaw = 1.2 }, { 2.05, 11, 5, how = "run" }, { 2.5, 6.4, 3.4, yaw = 0.25, how = "slide" }, { 9, 6.4, 3.4, yaw = 0.25 }, { 13, 6.4, 3.4, yaw = 0.1 } },
	{ { "land", 2.42, 0.5, 1 }, { "shake", 2.8, 0.8, 1 }, { "look", 4.3, 1.2, 1, -1 }, { "crouch", 7.0, 1.4, 1 }, { "roar", 9.6, 0.9, 0.8 } })
-- Раптор: прыжок из-за спины, когти рядом с игроком.
join("magma_therizino", 10, 3.2, { { 3.2, -22, 26, yaw = -0.6 }, { 3.55, -17, 20, how = "run" }, { 4.1, -8.6, 9, yaw = -0.2, how = "leap", high = 9, sink = 0.12, set = 0.4 }, { 9, -8.6, 9, yaw = -0.2 }, { 13, -8.6, 9, yaw = -0.05 } },
	{ { "roar", 4.45, 1.0, 1 }, { "look", 6.0, 1.1, 1, 1 }, { "crouch", 7.05, 1.2, 0.8 }, { "shake", 9.8, 0.8, 0.8 } })
-- Мамонт: выходит шагом, каждый шаг подбрасывает мелких, потом встаёт на дыбы и бьёт.
join("frost_mammoth", 12, 4.4, { { 4.4, 24, 34, yaw = 0.4 }, { 6.2, 10.5, 19, how = "walk", yaw = 0.3 }, { 9, 10.5, 19, yaw = 0.2 }, { 13, 10.5, 19, yaw = 0.05 } },
	{ { "stomp", 6.1, 0.9, 1.2, 1 }, { "look", 7.8, 1.4, 1, -1 }, { "roar", 9.9, 1.1, 0.9 } })
-- Король йети падает сзади всех, рычит.
local yeti = join("yeti_king", 20, 7.0, { { 7.0, -4, 70, yaw = 0, y = 70 }, { 7.05, -4, 70, yaw = 0, y = 70 }, { 7.95, -1, 34, yaw = 0, how = "leap", high = 12, sink = 0.05, set = 0.6 }, { 13, -1, 34, yaw = 0 } },
	{ { "land", 7.95, 0.8, 1.4 }, { "roar", 8.75, 1.5, 1.2 }, { "stomp", 11.0, 1.0, 1, 1 } })
cue(0.8, function() snow(V(-3.2, 0.3, -3.6), 6, 0.9, 7) end)
cue(2.1, function() slam(V(10, 0, 5), 0.35) end)
for i = 0, 4 do cue(2.1 + i * 0.08, function() snow(V(10 - i, 0.3, 4.4), 7, 1.7, 12) end) end
cue(4.1, function() slam(V(-8.6, 0, 9), 0.6) end)
for _, at in { 4.9, 5.35, 5.8 } do cue(at, function() shook = math.max(shook, 0.45) end) end
cue(6.62, function() slam(V(8, 0, 10), 0.9) end)
cue(7.95, function() slam(V(-1, 0, 34), 2) snow(V(-1, 0.5, 22), 40, 5, 44) snow(V(-14, 0.5, 28), 20, 4, 34) snow(V(12, 0.5, 28), 20, 4, 34) end)
cue(9.2, function() SoundRec.play("roar", 0.7, 1) end)

-- Игрок стоит: дышит, вертит головой, от ударов подскакивает, а на йети оборачивается всем телом.
local joints = {}
for _, o in real:GetDescendants() do
	if not o:IsA("AnimationConstraint") then continue end
	local m = Instance.new("Motor6D")
	m.Part0, m.Part1, m.C0, m.C1 = o.Attachment0.Parent, o.Attachment1.Parent, o.Attachment0.CFrame, o.Attachment1.CFrame
	m.Parent = o.Parent
	joints[o.Name] = { m = m, at = CFrame.new(o.Attachment0.CFrame.Position), rest = o.Attachment0.CFrame }
	o:Destroy()
end
for _, p in real:GetDescendants() do if p:IsA("BasePart") then p.Anchored = p == root end end
local function bend(name, x, y, z) for k, j in joints do if string.find(k, name) then j.m.C0 = j.at * CFrame.Angles(x, y or 0, z or 0) * j.at:Inverse() * j.rest end end end
local function keyed(keys, now) local a = keys[1] for _, b in keys do if b[1] > now then return a[2] + (b[2] - a[2]) * ease((now - a[1]) / (b[1] - a[1])) end a = b end return a[2] end
local BODY = { { 0, 0.35 }, { 2.0, 0.35 }, { 2.3, 0.75 }, { 3.9, 0.75 }, { 4.35, -0.5 }, { 6.2, -0.4 }, { 6.8, 0.5 }, { 7.6, 0.5 }, { 8.4, 2.9 }, { 10.6, 2.9 }, { 11.3, 0.1 }, { 13, 0 } } -- поворот тела: 0 лицом к зрителю, плюс к левому краю экрана
local LOOK = { { 0, -0.5 }, { 0.8, -0.45 }, { 1.9, -0.45 }, { 2.3, 0 }, { 3.9, 0 }, { 4.4, 0.35 }, { 6.0, 0.3 }, { 6.5, 0.45 }, { 7.7, 0.3 }, { 8.4, 0.75 }, { 10.6, 0.7 }, { 11.3, 0 }, { 13, 0 } } -- голова: минус вниз, плюс вверх
local ARMS = { { 0, 0 }, { 2.0, 0 }, { 2.2, 0.5 }, { 2.9, 0 }, { 4.0, 0 }, { 4.2, 0.7 }, { 5.2, 0.1 }, { 6.6, 0.1 }, { 6.75, 0.9 }, { 7.6, 0.2 }, { 7.95, 0.3 }, { 8.1, 1.3 }, { 9.6, 0.5 }, { 11.0, 0.1 }, { 11.4, 2.6 }, { 13, 2.6 } } -- руки в стороны от испуга, в конце вверх
local up, upV = 0, 0
for i = 1, math.floor(12.6 * HZ) do
	t += 1 / HZ
	for k = #cues, 1, -1 do if cues[k].at <= t then local c = table.remove(cues, k) c.fn() end end
	if shook > 0 then upV = math.max(upV, 9 + 9 * math.min(shook, 1.6)) for _, one in cast do if one.h < 9 and t > one.life + 0.9 then one.hopV = 8 + 9 * math.min(shook, 1.6) end end shook = 0 end
	upV -= 60 / HZ up = math.max(0, up + upV / HZ) if up == 0 then upV = math.max(upV, 0) end
	for _, one in cast do
		one.a.t = t
		one.hopV -= 60 / HZ one.hop = math.max(0, one.hop + one.hopV / HZ) if one.hop == 0 then one.hopV = math.max(0, one.hopV) end
		local at, mood, speed = ActingT.follow(one.a, one.rig.anim, one.where(math.max(t, one.life)))
		AnimT.step(one.rig, 1 / HZ, if t < one.life then HERE * CFrame.new(0, -400, 0) else HERE * CFrame.new(0, one.hop, 0) * at, mood, speed)
	end
	local breathe, arms, yaw, look = sin(t * 2.6), keyed(ARMS, t), keyed(BODY, t), keyed(LOOK, t)
	root.CFrame = HERE * CFrame.new(1.2, 3 + up, -1) * CFrame.Angles(0, yaw, 0)
	bend("Shoulder", 0.05 * breathe + 0.15 * up, 0, 0)
	joints.LeftShoulder.m.C0 = joints.LeftShoulder.at * CFrame.Angles(0.06 * breathe, 0, -0.12 - arms) * joints.LeftShoulder.at:Inverse() * joints.LeftShoulder.rest
	joints.RightShoulder.m.C0 = joints.RightShoulder.at * CFrame.Angles(0.06 * breathe, 0, 0.12 + arms) * joints.RightShoulder.at:Inverse() * joints.RightShoulder.rest
	bend("Elbow", 0.25 + 0.2 * arms) bend("Neck", look, 0.12 * sin(t * 0.9), 0) bend("Waist", 0.35 * look + 0.02 * breathe)
	bend("Hip", 0.25 * math.min(up, 1.5)) bend("Knee", -0.6 * math.min(up, 1.5))
	tapeClock += 1 / HZ
	FxRec.update(1 / HZ) World.update(1 / HZ) Rig.flush()
	snap()
	if i % 15 == 0 then task.wait() end
end
return tapeOut()
