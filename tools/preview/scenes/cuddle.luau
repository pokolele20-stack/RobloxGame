-- Игрок гладит питомца, настоящий код Cuddle: SCENE=cuddle strip.sh wolf_side|bird_near|jerboa_film. film: камера игры. Кадров 30, с hz24 и hz60 другая частота. Несколько сцен через запятую: записи одна за другой.
local Double, Cuddle, Party, Animator, Env = mod("Double"), mod("Cuddle"), mod("Party"), mod("Animator"), mod("Env")
local V3 = Vector3.new
_G.Near = 500
for _, c in WS:GetChildren() do if c:IsA("BasePart") and c.ClassName ~= "Terrain" then c:Destroy() end end
local floor = Instance.new("Part") floor.Size = V3(300, 2, 300) floor.CFrame = CFrame.new(0, -1, 0) floor.Anchored = true floor.Color = Color3.fromHex("DCE8F2") floor.Parent = WS
for i = 1, 40 do local p = Instance.new("Part") p.Size = V3(0.5, 0.06, 0.5) p.Anchored = true p.CFrame = CFrame.new((i * 37) % 60 - 30, 0, (i * 23) % 50 - 25) p.Color = Color3.fromHex("BFD2E4") p.Parent = WS end
local all, BRIEF = {}, nil -- BRIEF: одни кости и тело, без картинок
for arg in string.gmatch("--ARG", "[^,]+") do
local name, view, hz = string.match(arg, "^(%a+)%d?_(%a+)_?h?z?(%d*)")
hz = tonumber(hz) or 30
local file, more = (string.gsub(name, "^%l", string.upper)), tonumber(string.match(arg, "^%a+(%d)")) -- wolf2_film: вторая короткая сцена, wolf_film: полная
local way = if more then require((Client.cuddles:FindFirstChild(file .. "Short") or { Name = file .. "Short" }))[more] else require(Client.cuddles:FindFirstChild(file) or { Name = file })
local fit = require(Client.cuddles:FindFirstChild("Fit") or { Name = "Fit" })[file] fit = fit and fit[(more or 0) + 1] way.fit = if fit and fit[1] then fit else nil
local rig = Party.petRig(way.id, "normal", Party.reach({ s = way.id, m = "normal", level = 10 } :: any, 6, 0.55) * (tonumber(string.match(arg, "_k(%d+)")) or 100) / 100) -- wolf_side_k75: зверь мельче, 0,75
local base = CFrame.new(0, 0, 0)
for _ = 1, 50 do Animator.step(rig, 1 / 60, base, "idle", 0) end
Rig.flush()
real.Parent = WS local double = Double.cast(real)
real.Parent = nil
if Cuddle.sized then way = Cuddle.sized(way, (tonumber(string.match(arg, "_k(%d+)")) or 100) / 100) end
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
	f.p = { t = c.t, on = c.touch, parts = p, scale = rig.scale, fit = c.mark.fit, lean = c.mark.lean and { c.mark.lean.X, c.mark.lean.Y, c.mark.lean.Z } }
	f.p.cam, f.p.fov = { cam.CFrame:GetComponents() }, cam.FieldOfView
	f.p.bones = {} for _, n in rig.nodes do local k = { n.world:GetComponents() } for i = 1, 12 do k[i] = math.floor(k[i] * 1e4 + 0.5) / 1e4 end f.p.bones[n.name] = k end
	if c.t < 0.1 then f.p.up = {} for _, n in rig.nodes do if n.parent then f.p.up[n.name] = rig.nodes[n.parent].name end end end
end
local STEP = 1 / hz
while not c.done do
	tapeClock += STEP
	Cuddle.step(c, STEP) lens(c.t) FxRec.update(STEP) Rig.flush()
	if BRIEF then local f = {} _G.Mark(f) table.insert(tape, game:GetService("HttpService"):JSONEncode(f)) else snap() end
end
local out = tapeOut()
if out then table.insert(all, out) end
table.clear(tape) table.clear(partId) table.clear(partWas) table.clear(emId)
Double.destroy(double) rig:destroy() real.Parent = WS
end
return table.concat(all, "|")
