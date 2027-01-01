-- Езда на этой машине без облака: настоящие Mount, Kit, Saddle, Stance, Double, Man и файл вида, остальное заглушки. Зовёт ride.sh.
local fs, process, serde = require("@lune/fs"), require("@lune/process"), require("@lune/serde")
local luau, rbx = require("@lune/luau"), require("@lune/roblox")
local args = process.args
local KIND, WHAT, OUT = args[1], args[2], args[3]
local opt: any = {} for i = 4, #args do local name, v = string.match(args[i], "^(%w+)=(.+)$") opt[name or args[i]] = v or true end
local ROOT, HERE = "src/", "tools/local/"
local M3 = require("./math3")
local V3, CFrame, Color3, Enum = M3.Vector3, M3.CFrame, rbx.Color3, rbx.Enum
math.randomseed(tonumber(process.env.SEED) or 7)
-- Поддельные объекты -----------------------------------------------------
local stub: any
local stubMT = {}
stub = setmetatable({}, stubMT)
stubMT.__index = function(_, k) return stub end
stubMT.__newindex = function() end
stubMT.__call = function() return stub end
stubMT.__len = function() return 0 end
stubMT.__iter = function() return function() return nil end end
local I = {}
local PARTS = { Part = true, WedgePart = true, MeshPart = true, BasePart = true }
I.__index = function(t, k)
	local m = I[k] if m ~= nil then return m end
	local kids = rawget(t, "kids")
	for _, c in kids do if c.Name == k then return c end end
	if k == "Parent" then return rawget(t, "up") end
	if k == "Position" then return t.CFrame.Position end
	if k == "Changed" or k == "Destroying" or k == "AncestryChanged" or k == "Died" then return stub end
	return nil
end
I.__newindex = function(t, k, v)
	if k == "Parent" then
		local was = rawget(t, "up")
		if was and was.kids then local i = table.find(was.kids, t) if i then table.remove(was.kids, i) end end
		rawset(t, "up", v) if type(v) == "table" and rawget(v, "kids") then table.insert(v.kids, t) end
		return
	end
	rawset(t, k, v)
end
local function make(class, parent)
	local t = setmetatable({ kids = {}, ClassName = class, Name = class, attrs = {}, Transparency = 0, CFrame = CFrame.identity, Size = V3.one, Color = Color3.new(1, 1, 1) }, I)
	if parent then t.Parent = parent end
	return t
end
function I:IsA(c) return self.ClassName == c or c == "Instance" or c == "BasePart" and PARTS[self.ClassName] == true end
function I:FindFirstChild(n, deep) for _, c in self.kids do if c.Name == n then return c end if deep then local d = c:FindFirstChild(n, true) if d then return d end end end return nil end
function I:WaitForChild(n) return self:FindFirstChild(n) end
function I:FindFirstChildOfClass(n) for _, c in self.kids do if c.ClassName == n then return c end end return nil end
function I:FindFirstChildWhichIsA(c, deep) for _, d in (if deep then self:GetDescendants() else self.kids) do if d:IsA(c) then return d end end return nil end
function I:GetChildren() return table.clone(self.kids) end
function I:GetDescendants() local out = {} local function go(o) for _, c in o.kids do table.insert(out, c) go(c) end end go(self) return out end
function I:GetAttribute(n) return self.attrs[n] end
function I:SetAttribute(n, v) self.attrs[n] = v end
function I:Destroy() self.Parent = nil self.dead = true end
function I:IsDescendantOf() return true end
function I:GetPropertyChangedSignal() return stub end
function I:GetAttributeChangedSignal() return stub end
function I:Emit() end
function I:Move() end
function I:GetState() return Enum.HumanoidStateType.Running end
-- Мир --------------------------------------------------------------------
local now = 1000
local world = make("Workspace")
world.CurrentCamera = make("Camera") world.CurrentCamera.FieldOfView = 70 world.CurrentCamera.CameraType = Enum.CameraType.Custom
world.Gravity = 196.2
function world:GetServerTimeNow() return now end
function world:Raycast(from, way) if from.Y > 0 and from.Y + way.Y < 0 and way.Y < 0 then local u = from.Y / -way.Y return { Position = from + way * u, Normal = V3.yAxis, Distance = way.Magnitude * u, Instance = make("Part") } end return nil end
function world:Blockcast() return nil end
function world:Spherecast() return nil end
local me = make("Player") me.Name = "Me" me.Parent = world
me.UserId = 1
-- Загрузчик --------------------------------------------------------------
local FAKE, cache = {}, {}
local function node(path) return setmetatable({ path = path }, { __index = function(_, k)
	if k == "Parent" then return node(string.match(path, "^(.*)/[^/]+$") or "") end
	if k == "WaitForChild" or k == "FindFirstChild" then return function(_, n) return node(path .. "/" .. n) end end
	return node(path .. "/" .. k)
end }) end
local env
local function load(path)
	local name = string.match(path, "[^/]+$")
	if FAKE[name] ~= nil then return FAKE[name] end
	if cache[path] then return cache[path] end
	local file = ROOT .. path .. ".luau"
	assert(fs.isFile(file), "нет модуля " .. path)
	local src = fs.readFile(file)
	local e = table.clone(env) e.script = node(path)
	local fn = luau.load(src, { debugName = name, environment = e, codegenEnabled = true })
	cache[path] = fn()
	return cache[path]
end
env = {
	Vector3 = V3, CFrame = CFrame, Color3 = Color3, Enum = Enum, Vector2 = rbx.Vector2, UDim2 = rbx.UDim2, UDim = rbx.UDim,
	Instance = { new = function(c, p) return make(c, p) end }, workspace = world,
	RaycastParams = { new = function() return {} end }, OverlapParams = { new = function() return {} end }, TweenInfo = { new = function() return {} end }, NumberSequence = { new = function() return {} end }, ColorSequence = { new = function() return {} end }, NumberRange = { new = function() return {} end }, NumberSequenceKeypoint = { new = function() return {} end },
	typeof = function(x) if M3.isV(x) then return "Vector3" elseif M3.isC(x) then return "CFrame" end local t = type(x) if t == "userdata" then return rbx and typeof(x) end return if t == "table" and getmetatable(x) == I then "Instance" else t end,
	game = setmetatable({ GetService = function(_, n) if n == "Workspace" then return world elseif n == "ReplicatedStorage" then return node("") elseif n == "HttpService" then return { JSONEncode = function(_, t) return serde.encode("json", t) end } end return stub end }, { __index = function() return stub end }),
	require = function(n) return load(string.gsub(n.path, "^/Shared", "shared")) end,
	task = { spawn = function(f, ...) end, delay = function() end, defer = function() end, wait = function() end, cancel = function() end },
	os = { clock = function() return now end, time = function() return math.floor(now) end },
}
-- Зверь ------------------------------------------------------------------
local LAZY = { __index = function(n, key)
	if key == "world" then local own = n.own local w = (if n.parent then own.nodes[n.parent].world else own.stood) * n.offset * n.rot n.world = w return w end
	return nil
end }
local data = serde.decode("json", fs.readFile("out/local/" .. KIND .. ".bones.json"))
local spec = serde.decode("json", fs.readFile("assets/models/" .. KIND .. ".json"))
local CORE = V3.new(spec.core[1], spec.core[2], spec.core[3])
local rigs = {}
local Rig = { moveParts = {}, moveFrames = {}, root = make("Folder"), exists = function() return true end, core = function() return CORE end, heightFor = function() return 10 end, tall = function() return CORE.Y end, known = function() return true end, warm = function() end, flush = function() end }
local R = {} R.__index = R
function R:place(root) self.root, self.stood = root, root for _, n in self.nodes do n.world = nil end end
function R:flush() end
function R:destroy() self.dead = true local i = table.find(rigs, self) if i then table.remove(rigs, i) end end
function R:node(name) return self.nodes[self.index[name]].world end
function R:part() return nil end
function R:set() end
function Rig.resize(self, k) self.scale *= k self.height *= k self.size *= k self.full *= k for _, n in self.nodes do n.home *= k n.offset = CFrame.new(n.offset.Position * k) end end
function Rig.static(id, _, at, _, parent) local m = make("Model") m.Name = id local p = make("Part", m) p.Name = "Part" p.CFrame = at p.Color = Color3.new(0.95, 0.98, 1) m.Parent = parent return m end
local function petRig()
	local self = setmetatable({ id = KIND, model = make("Model"), nodes = {}, index = {}, scale = 1, height = CORE.Y, size = CORE, full = V3.new(spec.size[1], spec.size[2], spec.size[3]), ground = load("shared/Ground")[KIND], tint = {}, skin = nil }, R)
	self.model.Name = KIND self.model.PrimaryPart = make("Part") self.skin = self.model.PrimaryPart
	local left = table.clone(data.bones) local home = {}
	while #left > 0 do for i, b in left do if not b[3] or b[3] == "" or home[b[3]] then
		local h = V3.new(b[2][1], b[2][2], b[2][3]) home[b[1]] = h local up = if b[3] and b[3] ~= "" then self.index[b[3]] else nil
		table.insert(self.nodes, setmetatable({ name = b[1], parent = up, offset = CFrame.new(h - (if up then self.nodes[up].home else V3.zero)), home = h, parts = {}, rel = {}, rot = CFrame.identity, bone = { Transform = CFrame.identity }, base = CFrame.identity, back = CFrame.identity, own = self }, LAZY)) self.index[b[1]] = #self.nodes
		table.remove(left, i) break end end end
	table.insert(rigs, self)
	return self
end
-- Человек ----------------------------------------------------------------
local body = serde.decode("json", fs.readFile(HERE .. (if opt.r6 then "R6" else "R15") .. ".json"))
local K = if opt.small then 0.7 elseif opt.tall then 1.3 else 1
local char = make("Model", world) char.Name = "Me"
local hum = make("Humanoid", char) hum.HipHeight = body.hip * K hum.Health = 100 hum.MaxHealth = 100 hum.CameraOffset = V3.zero hum.WalkSpeed = 28 hum.JumpPower = 50 hum.JumpHeight = 7.2 hum.MoveDirection = V3.zero hum.RigType = if opt.r6 then Enum.HumanoidRigType.R6 else Enum.HumanoidRigType.R15
local parts = {}
for n, s in body.parts do local p = make("Part", char) p.Name = n p.Size = V3.new(s[1], s[2], s[3]) * K p.AssemblyLinearVelocity = V3.zero p.Anchored = true parts[n] = p end
local joints = {}
local function unpackCF(a) return CFrame.new(a[1] * K, a[2] * K, a[3] * K, a[4], a[5], a[6], a[7], a[8], a[9], a[10], a[11], a[12]) end
for _, j in body.joints do local m = make("Motor6D", parts[j[4]]) m.Name = j[1] m.C0, m.C1, m.Part0, m.Part1, m.Transform = unpackCF(j[5]), unpackCF(j[6]), parts[j[2]], parts[j[3]], CFrame.identity table.insert(joints, m) end
local root = parts.HumanoidRootPart
char.PrimaryPart = root me.Character = char
local high = if opt.r6 then 3 * K else hum.HipHeight + root.Size.Y / 2
root.CFrame = CFrame.new(0, high, 0)
local function solve() -- детали по шарнирам
	local done = { [root] = true }
	for _ = 1, 8 do for _, m in joints do if done[m.Part0] and not done[m.Part1] then m.Part1.CFrame = m.Part0.CFrame * m.C0 * m.Transform * m.C1:Inverse() done[m.Part1] = true end end end
end
-- Заглушки модулей --------------------------------------------------------
local bursts = {}
local props = make("Folder")
FAKE.Env = { view = function() return if opt.phone then rbx.Vector2.new(844, 390) else rbx.Vector2.new(1280, 720) end, safe = function(f, ...) f(...) end, player = me, test = true, film = nil, camera = function() return world.CurrentCamera end, players = function() return { me } end }
FAKE.Rig = Rig Rig.root = props Rig.destroy = function(r) r:destroy() end
-- Вещь из игры (рыба и прочее): в прогоне коробка её размера.
local BOXES = { lake_fish = { 1, 1.2, 2.8, "3F9FD8" } }
Rig.new = function(id, _)
	local q = BOXES[id] or { 1, 1, 1, "888888" }
	local p = make("Part", props) p.Size, p.Color, p.Transparency, p.CFrame = V3.new(q[1], q[2], q[3]), Color3.fromHex(q[4]), 0, CFrame.new(0, -500, 0)
	return { id = id, place = function(_, at) p.CFrame = at end, set = function() end, destroy = function() p:Destroy() end, resize = function(_, k) p.Size *= k end, model = p }
end
Rig.static = function(id, size, at, _, parent) local k = size or 1 local m = make("Model", parent or props) m.Name = id local p = make("MeshPart", m) p.Size, p.CFrame, p.Color, p.Shape = V3.new(k, k, k), at, Color3.new(1, 1, 1), id return m end
Rig.place, Rig.set = function(r, at) r:place(at) end, function() end
FAKE.Party = { petRig = petRig, saddle = function() return tonumber(opt.grow) or 1 end } -- grow=1.32: зверь двадцатого уровня
FAKE.Fx = setmetatable({ burst = function(at, n, o) table.insert(bursts, { at.X, at.Y, at.Z, n, o.size or 1, o.smoke and 1 or 0, o.color and { o.color.R, o.color.G, o.color.B } or { 1, 1, 1 } }) end, shake = function() end }, { __index = function() return function() return stub end end })
FAKE.Make = setmetatable({ part = function(size, at, color, parent, material, shape) local p = make("Part") p.Size, p.CFrame, p.Color, p.Material, p.Shape = size, at, color, material, shape p.Parent = parent or props return p end, wedge = function(size, at, color, parent) local p = make("WedgePart") p.Size, p.CFrame, p.Color = size, at, color p.Parent = parent or props return p end, soft = function() return { Enabled = true } end }, { __index = function() return function() return stub end end })
for _, n in { "Net", "YardAsk", "Hud", "YardLand", "Snow", "State", "Turn", "PetData", "L10n" } do FAKE[n] = stub end
local sounds = {}
FAKE.Sound = setmetatable({ play = function(n) table.insert(sounds, n) end, voice = function(id, n) table.insert(sounds, "голос " .. n) end }, { __index = function() return function() return stub end end })
FAKE.CampView = setmetatable({ runners = function() return {} end }, { __index = function() return function() return nil end end })
FAKE.Yard = { all = {} }
FAKE.Lake = setmetatable({ input = function() return V3.zero end }, { __index = function() return function() return nil end end })
FAKE.Walk = { off = {}, measure = function() return nil end }
local sent = {}
FAKE.Net = { Send = function(n) table.insert(sent, n) if n == "Mount.Off" then me.attrs.Mount = nil end end, On = function() return stub end }
local Marks = load("shared/Mounts")
local Mount = load("client/Mount")
local Kit = load("client/mounts/Kit")
-- Ход --------------------------------------------------------------------
local hz = if opt.hz30 then 30 else 60
local stick, hop, vy = V3.zero, 0, 0
Mount.input = function() return stick end
Mount.move = function(one, vx, vz, yaw) local p = root.Position root.CFrame = CFrame.new(p.X + vx / hz, p.Y, p.Z + vz / hz) * CFrame.Angles(0, yaw, 0) end
local near0 = if opt.from then string.split(opt.from, ":") else { "-4.5", "-8", "2.3" } -- from=x:z:поворот, где стоял зверь
Mount.source = function() if opt.dig then return nil end if opt.tail then return CFrame.new(root.Position) * CFrame.new(-1, 0, -11) * CFrame.Angles(0, 0.2, 0) end return CFrame.new(root.Position) * CFrame.Angles(0, if opt.back then 2.6 elseif opt.from then 0 else 0.5, 0) * CFrame.new(tonumber(near0[1]) or 0, 0, tonumber(near0[2]) or 0) * CFrame.Angles(0, tonumber(near0[3]) or 0, 0) end
Mount.now = function() return now end
local cam = world.CurrentCamera
local eye = -0.35
local GROW = math.max(1, tonumber(opt.grow) or 1) -- крупный качает седока на столько же шире
local frames, T = {}, 0
local function r3(x) return math.round(x * 1000) / 1000 end
local function comps(c) local o = { c:GetComponents() } for i = 1, 12 do o[i] = math.round(o[i] * 1e4) / 1e4 end return o end
local faults, old, worst = {}, {}, {}
local function note(key, v, limit, over) local w = worst[key] if not w or (if over then v > w[1] else v < w[1]) then worst[key] = { v, r3(T), 0 , limit } end if (if over then v > limit else v < limit) then worst[key][3] += 1 faults[key] = (faults[key] or 0) + 1 end end
local ARMS = KIND == "ember_tarsier" -- руки у него опорные, как ноги
local function legs(one, mark)
	local b = one.body
	if not b.base then return end
	if b.own.open then old, worst.rot = {}, nil return end -- рассыпался на куски: сустав, стопа и кость считать не от чего
	if b.rig:node("Body").Y < 1 then old, worst.rot = {}, nil return end -- под снегом не видно
	for _, l in b.legs do
		local n1, n2, n3 = b.rig.nodes[l.b[1]], b.rig.nodes[l.b[2]], l.b[3] and b.rig.nodes[l.b[3]]
		local hip, foot = n1.world.Position, n2.world * l.v2
		if not b.look.upright and not l.ball then -- плечо шаровое: рука поднимается, нога нет
			local knee, calm = n2.world.Position - hip, l.v1
			local up = (one.at * b.body).Rotation:Inverse() * knee
			local function rise(v, len) return math.deg(math.asin(math.clamp(v / len, -1, 1))) end
			note(mark .. ": бедро над горизонталью " .. l.name, rise(math.min(up.Y, knee.Y), up.Magnitude), math.max(20, rise(calm.Y, calm.Magnitude) + 20) + (if hip.Y - one.at.Y < 0.75 * l.h.Y or b.info.speed < 1 then 30 else 0), true)
		end
		if one.at.UpVector.Y > 0.9 and not l.front then note(mark .. ": пятка ниже таза", (hip.Y - foot.Y) / l.full, 0.02, false) end
		if one.at.UpVector.Y > 0.9 then
			local m = (n3 or n2).world * (if l.palm then l.palm:Inverse() else CFrame.identity) -- palm: кисть руки уложена на снег
			local low = math.min((m * (if n3 then V3.new(0, -l.a.Y, -l.tip) else l.v2 - V3.new(0, l.a.Y, 0))).Y, (m * (if n3 then V3.new(0, -l.a.Y, l.heel) else l.v2 - V3.new(0, l.a.Y, 0))).Y)
			if not (b.o and b.o.dug) and not (one.heave and one.heave.t < one.heave.grow + 0.22) then note(mark .. ": под снегом " .. l.name, one.at.Y - b.info.up - low, 0.4 * b.s, true) end -- dug: сам вылетает из снега
			if l.mode == "on" and vy <= 0 and old[l.name] and old[l.name].mode == "on" and not l.tear and not (b.o and b.o.dug) then note(mark .. ": висит над снегом " .. l.name, (if n3 then low else math.min((m * (l.v2 - V3.new(0, l.a.Y, l.tip))).Y, (m * (l.v2 - V3.new(0, l.a.Y, -l.heel))).Y)) - one.at.Y + b.info.up, 0.1 * b.s, true) end -- второй кадр подряд считается стоящей, tear: уже отрывается
			if l.mode == "on" and vy <= 0 and old[l.name] and old[l.name].mode == "on" and l.roll < 0.05 and old[l.name].roll < 0.05 then local p = m * V3.new(0, -l.a.Y, 0) if n3 then note(mark .. ": скользит " .. l.name, ((p - old[l.name].p) * V3.new(1, 0, 1)).Magnitude, 0.1, true) end end
			local toe = if n3 then m * V3.new(0, -l.a.Y, -l.tip) else m * (l.v2 - V3.new(0, l.a.Y, l.tip))
			local heel = if n3 then m * V3.new(0, -l.a.Y, l.heel) else m * (l.v2 - V3.new(0, l.a.Y, -l.heel))
			local was = old[l.name]
			if l.mode == "on" and vy <= 0 and was and was.mode == "on" and not l.tear and not (b.o and b.o.dug) then note(mark .. ": носок едет " .. l.name, (if l.roll + was.roll > 0 then V3.new(toe.X - was.toe.X, 0, toe.Z - was.toe.Z) else V3.new(heel.X - was.heel.X, 0, heel.Z - was.heel.Z)).Magnitude, 0.2 * b.s, true) end -- стоит, значит край, на котором катится стопа, на месте; кадр отрыва не в счёт
			if was and was.mode == "on" and l.mode ~= "on" and not l.front and b.info.speed > 0.85 * b.look.run and mark == "бег" and not b.look.upright then note(mark .. ": на отрыве стопа позади таза, доля ноги", was.behind, if n3 then 0.4 else 0.28, false) end -- то же правило в mountride
			old[l.name] = { toe = toe, heel = heel, p = m * V3.new(0, -l.a.Y, 0), mode = l.mode, roll = l.roll, behind = (CFrame.lookAlong(V3.zero, one.at.LookVector):Inverse() * (l.p + CFrame.Angles(0, l.yaw, 0) * V3.new(0, 0, -l.tip) - hip)).Z / (l.full + l.tip), r = old[l.name] and old[l.name].r }
		end
		if one.at.UpVector.Y > 0.9 and not l.ball then
			local knee = n2.world.Position
			local up = (if b.look.upright then one.at else one.at * b.body).Rotation:Inverse() * (knee - hip)
			local high, free = math.deg(math.asin(math.clamp(math.min(up.Y, (knee - hip).Y) / up.Magnitude, -1, 1))), math.deg(math.asin(math.clamp(l.v1.Y / l.v1.Magnitude, -1, 1)))
			note(mark .. ": бедро над горизонталью", high, math.max(if b.look.upright then 25 else 20, free + 20) + (if hip.Y - one.at.Y < 0.75 * l.h.Y or b.info.speed < 1 and not b.look.upright then 30 else 0), true)
		end
		if l.mode == "on" and vy <= 0 then note(mark .. ": не дотянулась " .. l.name, (foot - l.ankle).Magnitude, 0.12 * b.s, true) end
		l.miss = if l.mode == "on" and (foot - l.ankle).Magnitude > 0.12 * b.s then (l.miss or 0) + 1 else 0 -- то же, что в облаке: три кадра подряд, и на толчке тоже
		if l.miss > 2 then note(mark .. ": висит на опоре " .. l.name, (foot - l.ankle).Magnitude, 0, true) end
	end
	for _, n in b.rig.nodes do
		local was = worst.rot and worst.rot[n.name]
		local r = n.rot.Rotation
		if was then local _, a = (was:Inverse() * r):ToAxisAngle() note(mark .. ": кость/кадр " .. (if string.find(n.name, "Leg") then "ноги" else n.name), math.deg(math.abs(a)), if string.find(n.name, "Leg") or ARMS and string.find(n.name, "^Arm") then 25 else 22, true) end
		worst.rot = worst.rot or {} worst.rot[n.name] = r
	end
end
local chestWas, chestT = nil, 0
local hipWas, hipV, handWas = nil, nil, {}
local bodies: any = {}
local function snap(one, mark)
	local f = { t = r3(T), phase = if one then one.phase else "", mark = mark, b = bursts, snd = sounds } bursts, sounds = {}, {}
	local rig = (if one then one.body.rig else rigs[#rigs])
	if opt.debug and not one then local b = bodies[rig] if b then print("уход", r3(T), b.state, "look", r3(b.o.look or 0), "glance", b.own.glance and r3(b.own.glance), "watch", b.own.watch and r3(b.own.watch), b.own.watched and r3(b.own.watched), "side", b.own.side, "spin", r3(b.spin[1]), "w", b.w) end end
	if rig and rig.stood then
		f.rig = {} for _, n in rig.nodes do f.rig[n.name] = comps(n.world) end
	end
	solve()
	f.man = {} for n, p in parts do if n ~= "HumanoidRootPart" then f.man[n] = { comps(p.CFrame), { p.Size.X, p.Size.Y, p.Size.Z } } end end
	f.props = {} for _, p in props:GetDescendants() do if p:IsA("BasePart") and p.Color and p.Transparency < 0.98 and p.CFrame.Y > -50 and p.Size.Magnitude > 0.1 then table.insert(f.props, { comps(p.CFrame), { p.Size.X, p.Size.Y, p.Size.Z }, { p.Color.R, p.Color.G, p.Color.B }, r3(p.Transparency), if p.ClassName == "WedgePart" then "Wedge" else tostring(p.Shape or "") }) end end
	f.cam = comps(cam.CFrame)
	f.core = one and one.body.own.thin or 0
	f.veil = if Mount.veil and rig and Mount.veil.rig == rig then r3(Mount.veil.now) else 0
	if one and one.body.base and one.body.rig.stood then
		local b = one.body
		f.at = comps(one.at) f.hands = one.hands f.air = one.air f.trick = one.trick
		f.seat = comps(one.at * Kit.seat(b)) local g1, g2 = one.at * Kit.grip(b, -1), one.at * Kit.grip(b, 1) f.grip = { { g1.X, g1.Y, g1.Z }, { g2.X, g2.Y, g2.Z } }
		f.ph = r3(b.phase) f.arms = if b.own.arms then { L = b.own.arms.L and b.own.arms.L.dbg, R = b.own.arms.R and b.own.arms.R.dbg } else nil f.dbg = { r3(b.bob / b.s), r3(b.o.y or 0), r3(b.o.pitch or 0), r3(b.info.up / b.s) } f.state = b.state f.speed = r3(b.info.speed) f.s = b.s f.hip = one.doll.spec and { one.doll.spec.hip.X, one.doll.spec.hip.Y, one.doll.spec.hip.Z }
		legs(one, mark)
		f.feet = {} for _, l in b.legs do f.feet[l.name] = { l.mode, r3(l.u or 0), r3(l.q or 0), r3(l.roll), r3(one.at:PointToObjectSpace(l.p).Z), r3(one.at:PointToObjectSpace(l.ankle).Z), r3(l.ankle.Y), r3(l.lie or 0), l.way ~= nil, l.tear or false, l.lost or false, r3((b.rig.nodes[l.b[2]].world * l.v2 - l.ankle).Magnitude), r3((b.rig.nodes[l.b[2]].world * l.v2).Y) } end
	end
	local torso = parts.LowerTorso or parts.Torso
	if torso and one and one.phase == "come" then hipWas, hipV = nil, nil end
	if torso and one and one.phase ~= "come" then local p = one.at:PointToObjectSpace(torso.Position) local head = one.at:PointToObjectSpace(parts.Head.Position)
		-- Сколько таз проходит за кадр. В трюке с честным прыжком предел по тяжести: с высоты high (мерки модели) при G = 36 мерок/с² скорость у земли √(2·36·high), ещё десятая сверху на седока, его подбрасывает отдельно.
		local high = one.look.trick.high
		local most = if one.phase ~= "ride" then 0.75 * GROW elseif one.body and one.body.state == "trick" and high then 1.1 * math.sqrt(72 * high) * one.body.s / 60 else 0.35 * GROW
		if hipWas then note(mark .. ": таз за кадр", (p - hipWas).Magnitude, most, true) local v = p - hipWas if hipV then note(mark .. ": рывок таза", (v - hipV).Magnitude, 0.22 * GROW, true) end hipV = v else hipV = nil end hipWas = p
		local _ = head end
	if f.at then -- кости ног для bones.py: бедро, колено, щиколотка, пятка, пальцы
		f.legs = {}
		for _, l in one.body.legs do
			local function at(i, v) local p = rig.nodes[l.b[i]].world * v return { r3(p.X), r3(p.Y), r3(p.Z) } end
			local low, V0 = if l.b[3] then 3 else 2, V3.new(0, 0, 0)
			local a = if l.b[3] then V0 else l.v2
			f.legs[l.name] = { way = l.way ~= nil, roll = r3(l.roll), q = r3(l.q), tilt0 = r3(l.tilt0), p = { r3(one.at:PointToObjectSpace(l.p).Y), r3(one.at:PointToObjectSpace(l.p).Z) }, mode = l.mode, j = { at(1, V0), at(2, V0), at(low, a), at(low, a + V3.new(0, -l.a.Y, l.heel)), at(low, a + V3.new(0, -l.a.Y, -l.tip)) } }
		end
	end
	local chest = parts.UpperTorso or parts.Torso -- туловище игрока, и на сходе, и после него: не разворачивается рывком
	if chest and mark ~= "" and mark ~= "трюк" then
		if chestWas and T - chestT < 1.5 / hz then local _, a = (chestWas:Inverse() * chest.CFrame.Rotation):ToAxisAngle() note(mark .. ": туловище игрока за кадр", math.deg(math.abs(a)) * hz / 60, 24, true) end
		chestWas, chestT = chest.CFrame.Rotation, T
	else chestWas = nil end
	table.insert(frames, f)
end
-- net: зверя видно с чужого экрана. Место хозяина приходит 20 раз в секунду, неровно, и Roblox дотягивает между пакетами.
local net, mail, netAt = { real = nil, a = nil, b = nil, at = 0, long = 0.05 }, 0, math.random
local function relay(dt)
	local real = root.CFrame
	net.real = real
	mail -= dt
	if not net.b then net.a, net.b = real, real end
	local shown = net.a:Lerp(net.b, math.min(1, (T - net.at) / net.long))
	if mail <= 0 then
		net.a, net.b, net.at, net.long = shown, real * CFrame.new(0, 0.03 * (netAt() - 0.5), 0), T, 0.05 + 0.02 * netAt()
		mail = 0.04 + 0.02 * netAt()
	end
	root.CFrame = shown
end
local him = make("Player")
local function step(mark, rec)
	local dt = 1 / hz
	now += dt T += dt
	if net.real then root.CFrame = net.real FAKE.Env.player = me end
	if Mount.drive then Mount.drive(dt) end
	if T > 1 / hz then local v = cam.CFrame.LookVector eye = math.atan2(-v.X, -v.Z) end -- как в игре: камера помнит, куда её повернули (Mount.drive уже вернул ту, что была до трюка)
	if hop > 0 or vy ~= 0 then vy -= 196.2 * dt
		local one = Mount.all[me]
		if one and one.look.glide then vy = Mount.fall(vy, dt) or vy end
		hop = math.max(0, hop + vy * dt) if hop <= 0 then vy = 0 end end
	local p = root.Position
	root.CFrame = CFrame.new(p.X, high + hop, p.Z) * root.CFrame.Rotation
	root.AssemblyLinearVelocity = V3.new(0, vy, 0)
	for _, m in joints do m.Transform = CFrame.identity end
	local on = Mount.all[me]
	if on and on.phase == "ride" and stick.Magnitude > 0 then local _, yaw = root.CFrame:ToEulerAnglesYXZ() eye += math.clamp((yaw - eye + math.pi) % (2 * math.pi) - math.pi, -2.2 * dt, 2.2 * dt) end -- на ходу идёт за поворотом
	local l = Mount.lens and Mount.lens()
	cam.CFrame = CFrame.new(root.Position + V3.new(0, 1.5, 0) + root.CFrame:VectorToWorldSpace(hum.CameraOffset)) * CFrame.Angles(0, eye, 0) * CFrame.Angles(-0.3, 0, 0) * CFrame.new(0, 0, if l then l.dist else 12.5)
	if opt.net then relay(dt) FAKE.Env.player = him end
	Mount.pose(dt)
	Mount.update(dt)
	if Mount.eye then Mount.eye(dt) end
	local one = Mount.all[me]
	if rec then snap(one, mark) end
end
local function run(sec, mark, rec, act) for i = 1, math.floor(sec * hz + 0.5) do if act then act(i / hz) end step(mark, rec) end end
-- Стык схода и прощания: кости не прыгают.
do local was = Kit.new Kit.new = function(rig, look) local b = was(rig, look) bodies[rig] = b return b end end
local spot, pace, faced, most = {}, {}, {}, {}
local function part(mark, judge)
	local rig = rigs[#rigs]
	if not rig or not rig.stood then return end
	for _, n in rig.nodes do
		local p = n.world.Position
		local v = spot[n] and p - spot[n]
		if judge and v and pace[n] then note(mark .. ": скачок " .. n.name, (v - pace[n]).Magnitude * hz / 60, 0.35, true) end
		if faced[n] and hz >= 60 then -- поворот кости за кадр: те же пороги, что в mountride
			local _, a = (faced[n]:Inverse() * n.world.Rotation):ToAxisAngle()
			local head = string.find(n.name, "^Head") or string.find(n.name, "^Neck") or string.find(n.name, "^Jaw")
			a = math.deg(math.abs(a))
			note(mark .. ": поворот " .. n.name, a, if head then 14 else 32, true)
			local key = if head then "голова" else "остальные"
			if a > (most[key] or { 0 })[1] then most[key] = { a, n.name, mark } end
			if opt.debug and a > 30 then local b = bodies[rig] for _, l in (b and b.legs or {}) do print("  ", r3(T), n.name, math.floor(a), l.name, l.mode, "u", l.u, "dur", l.dur, "st", b.state, "v", b.info.speed, "f", b.o and b.o["f" .. l.key], "q", l.q, "off0", l.off0, "duty", b.duty, "ph", b.phase, "wait", l.wait, "gait", b.gait, "lie", l.lie, "roll", l.roll, "way", l.way ~= nil, "rise", l.rise) end end
		end
		faced[n] = n.world.Rotation
		spot[n], pace[n] = p, v
	end
end
local function off(hold)
	stick = V3.zero run(tonumber(process.env.WAIT) or 0.6, "перед сходом", true) me.attrs.Mount = nil
	local g = 0
	if hold then stick = V3.new(0.3, 0, -1).Unit end
	while Mount.all[me] and g < 200 do g += 1 step("сход", true) part("сход", false) end
	local name = if hold then "ушёл сразу" else "ушёл"
	for i = 1, math.floor((tonumber(process.env.GONE) or 1.8) * hz) do step(name, true) part(name, i < 0.06 * hz) end
end
local function sit(rec) run(0.3, "ждёт", false) me.attrs.Mount = Marks.write(KIND .. ":normal:40", now) run(0.1, "зов", rec) local guard = 0 while (not Mount.all[me] or Mount.all[me].phase ~= "ride") and guard < 400 do guard += 1 step(Mount.all[me] and (if Mount.all[me].phase == "come" then "приход" else "посадка") or "?", rec) end end
local function jump() if hop == 0 then vy = 50 * (Mount.all[me] and Mount.all[me].look.spring or 1) hop = 0.001 end end
local F = V3.new(0, 0, -1)
for _, w in string.split(WHAT, ",") do
	hipWas, hipV, old, worst.rot = nil, nil, {}, nil
	if w == "sit" then sit(true) run(0.5, "сел", true)
	elseif w == "go" then sit(false) -- просто верхом
	elseif w == "gait" then -- путь таза и плеч за шаг для tools/preview/gait.py
		sit(false)
		local one = Mount.all[me]
		local b = one.body
		local out = { s = b.s, legs = {}, gaits = {} }
		for _, l in b.legs do
			out.legs[l.name] = { h = { l.h.Y / b.s, l.h.Z / b.s }, v1 = { l.v1.Y / b.s, l.v1.Z / b.s }, v2 = { l.v2.Y / b.s, l.v2.Z / b.s }, a = { l.a.Y / b.s, l.a.Z / b.s }, tip = l.tip / b.s, heel = l.heel / b.s, bend = l.bend, front = l.front == true }
		end
		for _, k in { 0.18, 0.3, 0.45, 0.7, 1 } do
			stick = F * k run(1.6, "", false)
			local rows, last, from, turns, long = {}, b.phase, now, 0, 1
			run(2.5, "", false, function()
				if b.phase < last - 0.5 then turns += 1 if turns == 1 then from = now else long = (now - from) / (turns - 1) end end
				last = b.phase
				if turns < 1 then return end
				local row = { b.phase }
				for _, l in b.legs do
					local hip = (if l.front then b.chest else b.body * CFrame.new(l.up)) * (l.h - l.up)
					table.insert(row, hip.Y / b.s) table.insert(row, hip.Z / b.s)
				end
				table.insert(rows, row)
			end)
			local off, names = {}, {}
			for i, l in b.legs do off[l.name] = l.off names[i] = l.name end
			table.insert(out.gaits, { name = b.gait, k = k, v = b.info.speed / b.s, long = long, duty = b.duty, off = off, names = names, rows = rows })
		end
		fs.writeFile("out/gait_" .. KIND .. ".json", serde.encode("json", out))
	elseif w == "idle" then stick = V3.zero run(2, "стоит", true)
	elseif w == "creep" then stick = F * 0.18 run(3, "тронулся", true)
	elseif w == "walk" then stick = F * 0.17 run(1, "шаг", false) run(1.2, "шаг", true)
	elseif w == "trot" then stick = F * 0.36 run(1, "рысь", false) run(1, "рысь", true)
	elseif w == "start" then stick = V3.zero run(1, "", false) stick = F run(1, "разгон", true)
	elseif w == "run" then stick = F run(1.5, "бег", false) run(2.2, "бег", true)
	elseif w == "stop" then stick = F run(1, "", false) stick = V3.zero run(1, "встал", true)
	elseif w == "back" then stick = F run(2, "бег", true) stick = V3.new(1, 0, 0) run(0.7, "поворот", true) stick = -F run(0.7, "поворот", true) stick = V3.zero run(1, "встал", true) -- как в mountride: поперёк, назад, стоп
	elseif w == "turn" then stick = F run(0.6, "", false) run(2.2, "поворот", true, function(t) stick = V3.new(math.sin(t * 2.4), 0, -math.cos(t * 2.4)) end)
	elseif w == "jump" then stick = V3.zero run(if Mount.all[me] and Mount.all[me].body.snake then 1.8 else 0.8, "", false) jump() run(1.6, "прыжок", true)
	elseif w == "leap" then stick = F run((tonumber(process.env.RUN) or 1.2) - 3 / 60, "", false) run(3 / 60, "прыжок с бега", true) jump() run(1.6, "прыжок с бега", true)
	elseif w == "fly" then stick = F run(1, "", false) jump() run(0.5, "полёт", true) local was = FAKE.Env.player FAKE.Env.player = me Mount.jump() FAKE.Env.player = was run(2.4, "полёт", true)
	elseif w == "trick" then stick = V3.zero run(if Mount.all[me] and Mount.all[me].body.snake then 2 else 1, "", false) local one = Mount.all[me] one.calm, one.tired, one.hits.twice = 1, 9, true run(one.look.trick.long + 0.6, "трюк", true)
	elseif w == "morph" then -- вид с двумя телами (кобра): прыжок посреди перехода, в обе стороны
		for _, out in { false, true } do for _, x in { 0.15, 0.5, 0.85 } do
			local one = Mount.all[me]
			local name = (if out then "прыжок на раскрытии " else "прыжок на складывании ") .. x
			stick = if out then F else V3.zero run(1.8, "", false)
			stick = if out then V3.zero else F
			local i = 0
			hipWas, hipV, old, worst.rot = nil, nil, {}, nil
			while i < 90 and (if out then one.body.own.w >= 1 or one.body.own.w > 1 - x else one.body.own.w < x) do i += 1 step(name, true) end
			jump()
			local under = 9
			run(2, name, true, function() if opt.debug then local q=one.body.own print(string.format("%.2f hip %.2f up %.2f w %.2f seat %.2f st %s", T, one.root.Position.Y - high + one.doll.spec.hip.Y * one.doll.k - hop, hop, q.w, Kit.seat(one.body).Y, one.body.state)) end under = math.min(under, one.root.Position.Y - high + one.doll.spec.hip.Y * one.doll.k) end)
			note(name .. ": таз над снегом", 3.1 - under, 0, true) print(name, "таз над снегом от", under)
		end end
	elseif w == "down" then off((process.env.HOLD or "") ~= "")
	elseif w == "cut" then off(true)
	end
end
fs.writeFile(OUT, serde.encode("json", { kind = KIND, hz = hz, frames = frames }))
-- Крупная вещь (бугор, сугроб) пропала ровно на кадр: мигает.
local function big(f, at) for _, p in f.props do if math.max(p[2][1], p[2][2], p[2][3]) > 2.5 and (V3.new(p[1][1], p[1][2], p[1][3]) - at).Magnitude < 2 then return true end end return false end
for n = 2, #frames - 1 do local a, f, c = frames[n - 1], frames[n], frames[n + 1]
	if c.t - a.t < 2.5 / hz then for _, p in a.props do local at = V3.new(p[1][1], p[1][2], p[1][3]) if math.max(p[2][1], p[2][2], p[2][3]) > 2.5 and p[2][1] * p[2][2] * p[2][3] > 3 and not big(f, at) and big(c, at) then T = f.t note(f.mark .. ": вещь мигнула", 1, 0, true) end end end end
worst.rot = nil
local keys = {} for k in worst do table.insert(keys, k) end table.sort(keys)
for _, k in keys do local w = worst[k] if w[3] > 0 or opt.all then print(string.format("%s %s %.2f (предел %.2f) кадров %d, t%.2f", if w[3] > 0 then "ПЛОХО" else "ок", k, w[1], w[4], w[3], w[2])) end end
for who, m in most do print(string.format("поворот на сходе, %s: %.1f %s, %s", who, m[1], m[2], m[3])) end
print("кадров", #frames)
