-- Игрок гладит питомца, настоящий код Cuddle: SCENE=cuddle strip.sh wolf_side|bird_near|jerboa_film. film: камера игры. Кадров 30, с hz24 и hz60 другая частота.
local arg = "--ARG"
local name, view, hz = string.match(arg, "^(%a+)%d?_(%a+)_?h?z?(%d*)")
hz = tonumber(hz) or 30
local Double, Cuddle, Party, Animator, Env = mod("Double"), mod("Cuddle"), mod("Party"), mod("Animator"), mod("Env")
local V3 = Vector3.new
_G.Near = 500
local file, more = ({ wolf = "Wolf", bird = "Bird", jerboa = "Jerboa", markhor = "Markhor", narwhal = "Narwhal", mammoth = "Mammoth", pangolin = "Pangolin", tortoise = "Tortoise", stag = "Stag" })[name], tonumber(string.match(arg, "^%a+(%d)")) -- wolf2_film: вторая короткая сцена, wolf_film: полная
local way = if more then require((Client.cuddles:FindFirstChild(file .. "Short") or { Name = file .. "Short" }))[more] else require(Client.cuddles:FindFirstChild(file) or { Name = file })
for _, c in WS:GetChildren() do if c:IsA("BasePart") and c.ClassName ~= "Terrain" then c:Destroy() end end
local floor = Instance.new("Part") floor.Size = V3(300, 2, 300) floor.CFrame = CFrame.new(0, -1, 0) floor.Anchored = true floor.Color = Color3.fromHex("DCE8F2") floor.Parent = WS
for i = 1, 40 do local p = Instance.new("Part") p.Size = V3(0.5, 0.06, 0.5) p.Anchored = true p.CFrame = CFrame.new((i * 37) % 60 - 30, 0, (i * 23) % 50 - 25) p.Color = Color3.fromHex("BFD2E4") p.Parent = WS end
local rig = Party.petRig(way.id, "normal", Party.reach({ s = way.id, m = "normal", level = 10 } :: any, 6, 0.55))
local base = CFrame.new(0, 0, 0)
for _ = 1, 50 do Animator.step(rig, 1 / 60, base, "idle", 0) end
Rig.flush()
local double = Double.cast(real)
real.Parent = nil
local c = Cuddle.new(way, rig, base, double)
local cam = WS.CurrentCamera
local VIEW = { side = { V3(24, 9, -8), V3(0, 4, -4), 42 }, left = { V3(-24, 9, -8), V3(0, 4, -4), 42 }, front = { V3(3, 8, -30), V3(0, 4, -2), 40 }, near = { V3(10, 7.5, -15), V3(0, 3.6, -3.5), 42 }, top = { V3(2, 34, -6), V3(0, 0, -5), 40 }, back = { V3(-13, 9, 11), V3(0, 3, -4), 45 } }
local function lens(t)
	if view == "film" then cam.CFrame, cam.FieldOfView = Cuddle.camera(c) return end
	local v = VIEW[view]
	cam.CFrame = base * CFrame.lookAt(v[1], v[2]) cam.FieldOfView = v[3]
end
_G.Mark = function(f)
	local p = {}
	for _, o in double.model:GetChildren() do if o:IsA("BasePart") and o.Transparency < 1 then local k = { o.CFrame:GetComponents() } for i = 1, 12 do k[i] = math.floor(k[i] * 1e4 + 0.5) / 1e4 end p[o.Name] = { k, { o.Size.X, o.Size.Y, o.Size.Z } } end end
	f.p = { t = c.t, on = c.touch, parts = p, scale = rig.scale }
	f.p.bones = {} for _, n in rig.nodes do local k = { n.world:GetComponents() } for i = 1, 12 do k[i] = math.floor(k[i] * 1e4 + 0.5) / 1e4 end f.p.bones[n.name] = k end
end
local STEP = 1 / hz
while not c.done do
	tapeClock += STEP
	Cuddle.step(c, STEP) lens(c.t) FxRec.update(STEP) Rig.flush()
	snap()
end
return tapeOut()
