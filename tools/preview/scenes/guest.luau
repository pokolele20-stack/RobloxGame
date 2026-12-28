-- Черновая сцена гостя (tools/preview/guest/*.luau) во дворе игры или на голом полу. Запускает tools/preview/guest.sh.
local V3 = Vector3.new
local view = "--ARG"
local hz = tonumber(string.match(view, "hz(%d+)") or "") or 30
local bare = string.find(view, "bare") ~= nil
local Double, Cuddle, Party, Animator, Env = mod("Double"), mod("Cuddle"), mod("Party"), mod("Animator"), mod("Env")
local base, tick = CFrame.new(), function(_) end
_G.Near = if bare then 500 else 130
env.view = Vector2.new(1500, 700)
if bare then
	for _, c in WS:GetChildren() do if c:IsA("BasePart") and c.ClassName ~= "Terrain" then c:Destroy() end end
	local floor = Instance.new("Part") floor.Size = V3(300, 2, 300) floor.CFrame = CFrame.new(0, -1, 0) floor.Anchored = true floor.Color = Color3.fromHex("DCE8F2") floor.Parent = WS
	for i = 1, 40 do local p = Instance.new("Part") p.Size = V3(0.5, 0.06, 0.5) p.Anchored = true p.CFrame = CFrame.new((i * 37) % 60 - 30, 0, (i * 23) % 50 - 25) p.Color = Color3.fromHex("BFD2E4") p.Parent = WS end
else
	local Yard, Plots = mod("Yard"), require(Shared.Plots)
	local now = 3
	Yard.now = function() return now end
	local pets, t = team({ "sun_lion:normal:600", "snow_markhor:normal:80" })
	State.set(state({ speed = 9e6, best = 40000, rebirths = 1, pets = pets, team = t, tread = 4, runs = 20, hatched = 20, settings = { mill = true } }))
	me.attrs.Best, me.attrs.Rebirths, me.attrs.Home = 40000, 1, ""
	me.UserId = 1
	World.init() Hud.init() Windows.init() Camp.build() Yard.init()
	World.zone(1)
	local yard = Plots.yard(1)
	local s = DRAFT.spotYard or { 0, 58, 0 }
	base = yard * CFrame.new(s[1], 0.45, s[2]) * CFrame.Angles(0, s[3], 0)
	char:Destroy() real.Name = "Me" real.Parent = WS me.Character = real
	real:PivotTo(yard * CFrame.new(3, 3.4, -20)) real.HumanoidRootPart.Anchored = true
	local cam = WS.CurrentCamera cam.CameraType = Enum.CameraType.Scriptable
	cam.CFrame = CFrame.lookAt((yard * CFrame.new(8, 17, 11)).Position, (yard * CFrame.new(-3, 2.5, 52)).Position)
	local slow = 0
	tick = function(dt)
		now += dt slow += dt
		World.update(dt) Camp.update(dt, true) Yard.tick(dt)
	end
	Camp.update(1 / 30, true)
	local mid = (yard * CFrame.new(0, 0, 40)).Position
	for _, p in Rig.root:GetDescendants() do
		if p:IsA("BasePart") and p.Anchored and ((p.Position - mid) * V3(1, 0, 1)).Magnitude - math.max(p.Size.X, p.Size.Z) / 2 > 75 and not p:FindFirstAncestor("Yards") and not (p:FindFirstAncestorWhichIsA("Model") and p:FindFirstAncestorWhichIsA("Model"):GetAttribute("Skin")) then p:Destroy() end
	end
	for _ = 1, 36 do tapeClock += 1 / 30 tick(1 / 30) end
	for _, p in Rig.root:GetDescendants() do if p:IsA("Model") and p.Name == "yard_ball" and DRAFT.ownBall then p:Destroy() end end
end
-- Вещь из черновой лепки: сетки ставятся по списку мест, без загрузки в Roblox.
local Thing = {}
function Thing.new(id)
	if string.find(id, "^prop:") then -- готовая модель игры
		local m = mod("Rig").static(string.sub(id, 6), nil, CFrame.new(0, -50, 0), nil, WS)
		local o = { model = m, at = CFrame.new() }
		local was = 1
		function o.put(cf, k) o.at = cf if k and math.abs(k - was) > 0.001 then m:ScaleTo(k) was = k end m:PivotTo(cf) end
		return o
	end
	local m = Instance.new("Model") m.Name = id
	local list = {}
	for name, b in BOX[id] do
		local p = Instance.new("MeshPart") p.Name = name p.Anchored = true p.CanCollide = false p.TextureID = "rbxassetid://1" p.Size = V3(b[2][1], b[2][2], b[2][3]) p.Parent = m
		table.insert(list, { p, V3(b[1][1], b[1][2], b[1][3]), p.Size })
	end
	m.Parent = WS
	local o = { model = m, at = CFrame.new() }
	function o.put(cf, k)
		k = k or 1 o.at = cf
		local s = if typeof(k) == "Vector3" then k else V3(k, k, k)
		for _, p in list do p[1].Size = p[3] * s p[1].CFrame = cf * CFrame.new(p[2] * s) end
	end
	o.put(CFrame.new(0, -60, 0))
	return o
end

local way = DRAFT
local rig = Party.petRig(way.id, "normal", Party.reach({ s = way.id, m = "normal", level = 10 } :: any, 6, 0.55))
for _ = 1, 50 do Animator.step(rig, 1 / 60, base, "idle", 0) end
Rig.flush()
if bare then real.Parent = WS end
local double = Double.cast(real)
if bare then real.Parent = nil end
local c = Cuddle.new(way, rig, base, double)
c.double = double
if way.begin then way.begin(c, Thing) end
local cam = WS.CurrentCamera
local VIEW = { side = { V3(34, 10, -14), V3(0, 5, -13), 50 }, left = { V3(-34, 10, -14), V3(0, 5, -13), 50 }, front = { V3(8, 7, -40), V3(0, 5, -10), 45 }, near = { V3(11, 6, -13), V3(0, 5, -12), 50 }, back = { V3(-12, 8, 12), V3(0, 4, -12), 50 }, top = { V3(2, 40, -13), V3(0, 0, -12.9), 50 } }
local function lens()
	local v = nil for k, x in VIEW do if string.find(view, k) then v = x end end
	if v then cam.CFrame, cam.FieldOfView = base * CFrame.lookAt(v[1], v[2]), v[3] else cam.CFrame, cam.FieldOfView = Cuddle.camera(c) end
	if way.shake then cam.CFrame *= way.shake(c) end
end
_G.Mark = function(f)
	local inv = base:Inverse()
	local function r(cf) local k = { (inv * cf):GetComponents() } for i = 1, 12 do k[i] = math.floor(k[i] * 1e4 + 0.5) / 1e4 end return k end
	local p = {}
	for _, o in double.model:GetChildren() do if o:IsA("BasePart") and o.Transparency < 1 then p[o.Name] = { r(o.CFrame), { o.Size.X, o.Size.Y, o.Size.Z } } end end
	f.p = { t = c.t, on = c.touch, parts = p, scale = rig.scale, fit = c.mark.fit, lean = c.mark.lean and { c.mark.lean.X, c.mark.lean.Y, c.mark.lean.Z } }
	f.p.note = c.note c.note = nil
	f.p.cam, f.p.fov = r(cam.CFrame), cam.FieldOfView
	f.p.bones = {} for _, n in rig.nodes do f.p.bones[n.name] = r(n.world) end
	if #tape == 0 then f.p.up = {} for _, n in rig.nodes do if n.parent then f.p.up[n.name] = rig.nodes[n.parent].name end end end
end
local STEP = 1 / hz
while not c.done do
	tapeClock += STEP
	tick(STEP)
	Cuddle.step(c, STEP)
	if way.also then way.also(c, STEP) end
	lens() FxRec.update(STEP) Rig.flush() snap()
end
return tapeOut()
