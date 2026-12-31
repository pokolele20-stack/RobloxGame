-- Общее для сцен мест лагеря (Client/Place): лагерь, тела, гости, часы, камера, сервер понарошку. Дальше дописывается сцена места (doze и другие).
-- Флаги в имени: _r6, _small, _phone, _hzNN, _xN (пишется каждый N-й кадр), _bare без дальнего.
local arg = "--ARG"
local what, view = string.match(arg, "^(%w+)_(%a+)")
local function has(f) return string.find(arg, "_" .. f) ~= nil end
local hz = tonumber(string.match(arg, "hz(%d+)") or "") or 30
local V3, CF, A = Vector3.new, CFrame.new, CFrame.Angles
local Place, Walk, Marks = mod("Place"), mod("Walk"), require(Shared.Places)
_G.Near = 150
env.view = if has("phone") then Vector2.new(844, 390) else Vector2.new(1500, 700)
local now = 1000
for _, n in { "Doze", "Hill", "Tower", "Drums", "Spring", "Bluff" } do if Client:FindFirstChild(n) then mod(n).init() end end
if string.sub(what, 1, 4) == "post" then WS:SetAttribute("Post", true) WS:SetAttribute("PostLeft", if has("last") then 0 else 83) mod("PostView").init() end
Place.now = function() return now end
mod("Lake").now = Place.now
State.set(state({ speed = 9e6, best = 40000, runs = 20, hatched = 20, settings = { mill = true } }))
World.init() Hud.init() Windows.init() Camp.build()
World.zone(1)
char:Destroy()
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
local function human(hexes, r6)
	local look = Instance.new("HumanoidDescription")
	for part, hex in hexes do look[part .. "Color"] = Color3.fromHex(hex) end
	local m = game:GetService("Players"):CreateHumanoidModelFromDescription(look, if r6 then Enum.HumanoidRigType.R6 else Enum.HumanoidRigType.R15)
	m.HumanoidRootPart.Transparency = 1
	return m
end
if has("r6") then real:Destroy() real = human({ Head = "F5CD30", LeftArm = "F5CD30", RightArm = "F5CD30", Torso = "1D74D8", LeftLeg = "8FC63D", RightLeg = "8FC63D" }, true) end
if has("small") then real:ScaleTo(0.8) end
real.Name = "Me" real.Parent = WS me.Character = real
ready(real)
local COATS = { { "E0453A", "3A3F63", "F1C6A0" }, { "7A3FD0", "2B2B4A", "9A6A44" }, { "FFB02E", "2E6E4E", "FFD8A8" }, { "2FB58A", "3A2F55", "C98F63" }, { "F07FB4", "5A3A2E", "F1C6A0" } }
local function guest(i, scale)
	local c = COATS[i]
	local m = human({ Head = c[3], LeftArm = c[3], RightArm = c[3], Torso = c[1], LeftLeg = c[2], RightLeg = c[2] }, false)
	m.Name = "Друг" .. i
	if scale then m:ScaleTo(scale) end
	m.Parent = WS
	local p = person("Друг" .. i, { Plot = i + 1 }, m)
	p.UserId = i + 1 p.Parent = true
	table.insert(env.players, p)
	return p, ready(m)
end
me.Parent = true
local function stand(model, at) -- at: земля под ногами
	local hum, r = model:FindFirstChildOfClass("Humanoid"), model.HumanoidRootPart
	local high = if model:FindFirstChild("LeftFoot") then hum.HipHeight + r.Size.Y / 2 else 3
	r.CFrame = at * CF(0, high, 0)
	return high
end
local stick = Vector3.zero
Place.input = function() return stick end
local sent = {}
Net.Send = function(name, ...) table.insert(sent, { name, ... }) if name == "Place.Leave" then me.attrs.Place = nil end end
local function set(p, place, kind, a, b, at) p.attrs.Place = Marks.write({ place = place, kind = kind, at = at or now, a = a or 0, b = b or 0 }) end
local cam = WS.CurrentCamera
local VIEW, base = {}, CF() -- вид сцены: откуда, куда, угол, в осях base
local follow = nil -- функция: за чем едет камера сцены
local eye, see, yaw0, tilt = nil, nil, nil, -0.32
local function lens(dt)
	if view == "film" then
		if cam.CameraType == Enum.CameraType.Scriptable then -- после сцены камера игры смотрит туда же, куда смотрела сцена, как в Roblox
			tilt, eye = cam.CFrame:ToEulerAnglesYXZ()
			return
		end
		local r = real.HumanoidRootPart
		local at = r.CFrame * CF(real.Humanoid.CameraOffset) + V3(0, 1.5, 0)
		local _, yaw = r.CFrame:ToEulerAnglesYXZ()
		eye = eye or yaw0 or yaw
		cam.CFrame = CF(at.Position) * A(0, eye, 0) * A(tilt, 0, 0) * CF(0, 0, 12.5)
		return
	end
	local v = VIEW[view]
	if not v then return end
	local at = if follow then follow() else base
	see = if see then see:Lerp(at.Position, 1 - math.exp(-dt * 10)) else at.Position
	local o = CF(see) * at.Rotation
	cam.CFrame, cam.FieldOfView = CFrame.lookAt(o * v[1], o * v[2]), v[3]
end
local tickers = {}
local function step(dt)
	now += dt tapeClock += dt
	lens(dt)
	World.update(dt) Camp.update(dt, true) Place.update(dt) FxRec.update(dt) Rig.flush()
	for _, f in tickers do f(dt) end
	Place.pose(dt) Rig.flush()
	for _, b in bodies do for m, c0 in b.joints do m.C0 = c0 * m.Transform end end
	lens(0)
end
local function clearFar(at, far)
	for _, p in Rig.root:GetDescendants() do
		if p:IsA("BasePart") and p.Anchored and ((p.Position - at) * V3(1, 0, 1)).Magnitude - math.max(p.Size.X, p.Size.Z) / 2 > far and p.Size.X < 300 and p.Position.Y > -100 and not p:FindFirstAncestor("Places") and not p:FindFirstAncestor("Lake") and not string.find(p.Parent.Name, "doze") and not string.find(p.Parent.Name, "yeti") and not string.find(p.Parent.Name, "hill") and not string.find(p.Parent.Name, "tower") and not string.find(p.Parent.Name, "drum") and not string.find(p.Parent.Name, "campfire") and not string.find(p.Parent.Name, "spring") then p.Transparency = 1 end
	end
end
local function warmup() lens(0) for _ = 1, 165 do step(1 / 30) end if not Place.ready then error("места не построились") end end
local KEEP = {} -- имена моделей, чьи детали нужны замерам: { id = { узел = true } }
local extra = nil -- функция: что ещё положить в кадр
_G.Mark = function(f)
	f.p = { t = now, men = {} }
	local function put(o) local w = { o.CFrame:GetComponents() } for i = 1, 12 do w[i] = math.floor(w[i] * 1e4 + 0.5) / 1e4 end return { w, { o.Size.X, o.Size.Y, o.Size.Z } } end
	for _, b in bodies do
		local parts = {}
		for _, o in b.model:GetChildren() do if o:IsA("BasePart") then parts[o.Name] = put(o) end end
		table.insert(f.p.men, parts)
	end
	for _, one in Place.all do if one.player == me then f.p.at = { one.shown:GetComponents() } f.p.kind = one.doll.name end end
	if extra then f.p.extra = extra(put) end
end
local STEP = 1 / hz
local every, tick_ = tonumber(string.match(arg, "_x(%d)") or "") or 1, 0
local function run(sec) for _ = 1, math.floor(sec * hz + 0.5) do step(STEP) tick_ += 1 if tick_ % every == 0 then snap() end end end
local function warm(sec) for _ = 1, math.floor(sec * hz + 0.5) do step(STEP) end end
