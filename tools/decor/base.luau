-- Лагерь без моего двора: детали для сборки кадров стройки на месте (tools/decor/build.mjs).
local Plots = require(Shared.Plots)
local HOMES = { "storm_wolf:normal:3,moss_shoebill:normal:3,frost_jerboa:normal:3", "sun_lion:normal:9,grove_tortoise:normal:9,ember_tarsier:normal:9", "phoenix:normal:25,frost_mammoth:normal:25,moon_moth:normal:25" }
local BIG = { "void_tarasque:normal:25,crystal_dragon:normal:25,celestial_qilin:normal:25", "storm_wolf:normal:3,frost_jerboa:normal:2,snow_markhor:normal:5", "frost_jerboa:normal:1" }
local now = os.time()
local function about(i)
	return { Plot = i, Team = BIG[i % 3 + 1], Home = HOMES[(i - 1) % 3 + 1], Nests = `egg_lava@{now + 90},egg_snow@{now - 9},egg_pine@{now + 900}`,
		NestSlots = if i % 2 == 0 then 6 else 3, Tread = i, Sled = "sled_start", Rebirths = ({ 0, 1, 3 })[(i - 1) % 3 + 1], Best = ({ 0, 3000, 40000 })[(i - 1) % 3 + 1], Speed = 100, Coins = 0, Rate = 1, Running = false }
end
env.player = me
local few, two = team({ "storm_wolf:normal:300", "snow_markhor:normal:600" })
State.set(state({ speed = 9000, pets = few, team = two, hatched = 9, settings = { g_done = true, mill = true } }))
for k, v in about(1) do me.attrs[k] = v end
for i = 2, 8 do table.insert(env.players, person("Player" .. i, about(i), nil)) end
Hud.init() Windows.init() Camp.build()
root.CFrame = CFrame.new(0, 500, 0)
local base = Plots.yard(1)
WS.CurrentCamera.CFrame = CFrame.lookAt((base * CFrame.new(3, 16, -4)).Position, (base * CFrame.new(0, 4, 50)).Position)
local yards, t0 = mod("Yard"), 10000
yards.now = function() return t0 end
yards.init()
for _ = 1, 400 do t0 += 1 / 30 frame(1 / 30, true) yards.tick(1 / 30) end
local mine = yards.all[me]
for _, pet in mine.pets do pet.rig.model:Destroy() end
mine.folder:Destroy()
char:Destroy()
local cam = WS.CurrentCamera
cam.CFrame = CFrame.lookAt((base * CFrame.new(3, 16, -4)).Position, (base * CFrame.new(0, 4, 50)).Position)
local parts = {}
dumpParts(WS, parts, cam.CFrame.Position)
local boards = {}
for _, g in WS.Live:GetDescendants() do
	if g:IsA("SurfaceGui") and g.Name ~= "Art" or g:IsA("BillboardGui") and g.Enabled then
		local words = {} for _, o in g:GetDescendants() do if o:IsA("TextLabel") then table.insert(words, o.Text) end end
		local p = g.Parent
		if p:IsA("BasePart") then table.insert(boards, { g.ClassName, { p.CFrame:GetComponents() }, { p.Size.X, p.Size.Y, p.Size.Z }, words }) end
	end
end
local text = H:JSONEncode({ base = { base:GetComponents() }, parts = parts, boards = boards, fog = Lighting.Air.Color:ToHex(), sky = Lighting.Air.Decay:ToHex(), clock = Lighting.ClockTime })
local Enc = game:GetService("EncodingService")
return buffer.tostring(Enc:Base64Encode(Enc:CompressBuffer(buffer.fromstring(text), Enum.CompressionAlgorithm.Zstd, 5)))
