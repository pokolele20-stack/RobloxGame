-- Друг прыгает на хранителя. dive:<мир>:<с какой секунды сцены>:<кадров>:<шаг в 1/30 с>:<имя>:<me|pal кто смотрит>:<own|front|side|gui с облаком|ask окно прыжка и итог|hud счётчик попаданий|trace запись всей сцены числами для divenum.py>:<ru>:<сани>:<кадров в секунду>
local arg = string.split("--ARG", ":") for i = 1, 11 do if arg[i] == "" then arg[i] = nil end end
local zone, from, count, step, name, who, eye = tonumber(arg[1]) or 1, tonumber(arg[2]) or 0, tonumber(arg[3]) or 8, tonumber(arg[4]) or 6, arg[5] or "dv", arg[6] or "me", arg[7] or "own"
local sled = arg[9] or "sled_husky"
local crew = { "storm_wolf", "snow_markhor" }
local Sim, Double, Guard, Path, Party = require(Shared.Sim), mod("Double"), mod("Guard"), mod("Path"), mod("Party")
local Controls, PairView, Dive = mod("Controls"), mod("PairView"), mod("Dive")
if arg[8] == "ru" then mod("L10n").ru = true end
local V3 = Vector3.new
local cam = WS.CurrentCamera
Hud.init() Windows.init() Camp.build() PairView.init()
local function human(shirt, skin, legs)
	local look = Instance.new("HumanoidDescription")
	for part, hex in { Head = skin, LeftArm = shirt, RightArm = shirt, Torso = shirt, LeftLeg = legs, RightLeg = legs } do look[part .. "Color"] = Color3.fromHex(hex) end
	local m = game:GetService("Players"):CreateHumanoidModelFromDescription(look, Enum.HumanoidRigType.R15)
	m.Parent = WS m.HumanoidRootPart.Transparency = 1 m.HumanoidRootPart.Anchored = true
	return m
end
char.Parent = nil
local mine = human("1D74D8", "F5CD30", "2B2B4A") me.Character = mine root = mine.HumanoidRootPart
for _, p in mine:GetDescendants() do if p:IsA("BasePart") then p.CFrame += V3(0, -300, 0) end end
local pal = human("E0489D", "FFD8A8", "3A2B5A") pal.Parent = nil
local mia = { UserId = 77, Character = pal, DisplayName = "Mia" }
function mia:GetAttribute() return nil end
env.players = { me, mia }
local spec = {} for _, id in crew do table.insert(spec, id .. ":normal:200") end
local pets, t = team(spec)
local seen = {} for _, id in { "steer", "jump", "mush", "duck", "egg", "power", "wild", "giant", "hill" } do seen["g_" .. id] = true end
State.set(state({ speed = 4000, pets = pets, team = t, runs = 9, sled = sled, sleds = { sled_start = true, [sled] = true }, best = 3000, settings = seen }))
local s, party
do local old = Sim.new Sim.new = function(...) s = old(...) return s end end
do local old = Party.new Party.new = function(...) party = old(...) return party end end
Controls.read = function() return { steer = 0, jump = false, duck = false, nitro = false } end
if eye ~= "ask" and eye ~= "hud" then for _, g in gui:GetChildren() do if g:IsA("ScreenGui") then g.Enabled = false end end end
RunView.begin(false, 5, State.data.stats, nil, nil, zone, nil, true, nil, { run = 1, drive = who ~= "pal", id = 77, name = "Mia", team = table.concat(spec, ","), sled = sled })
PairView.go(1)
local FPS = tonumber(arg[10]) or 30
if who == "pal" then
	mod("PairTape").step = function(_, st, dt, react) react(st, Sim.step(st, dt, { steer = 0, jump = false, duck = false, nitro = false })) end
end
local lead: number? = 40
local function go(sec) for _ = 1, math.floor(sec * FPS + 0.5) do if lead then s.lead = lead s.ghost = 9 end frame(1 / FPS, false) mod("SnowMan").update(1 / FPS) end end
if eye == "hud" then s.dazed = 0 go(12) shot(name .. "_01") s.dazed = 7 go(0.2) shot(name .. "_02") s.dazed = 8 go(0.2) shot(name .. "_03") return done() end
go(11) s.d = require(Shared.Zones).list[zone].start + 1500 go(1.5)
lead = nil s.ghost = 0 s.lead = -1
go(1.6)
s.dazed = 9
task.wait(2.3) go(0.1)
if eye == "ask" then
	shot(name .. "_01")
	RunView.dive() go(0.3) shot(name .. "_02")
	go(11) shot(name .. "_03") go(1) shot(name .. "_04")
	return done()
end
RunView.dive()
if eye == "dump" then
	go(3.2)
	local g, out = Guard.rig, {}
	local at = (require(script and Shared.Zones or Shared.Zones).list[zone].guard) .. " h" .. g.height .. " scale " .. g.scale
	for _, o in g.nodes do local p = g.root:PointToObjectSpace(o.world.Position) / (g.height / 30) table.insert(out, string.format("%s %.0f,%.0f,%.0f", o.name, p.X, p.Y, -p.Z)) end
	error("DUMP " .. at .. " " .. table.concat(out, " "))
end
if eye == "trace" then
	-- Каждый кадр от прыжка до кучи: кости хранителя, тело друга, сани и куча, камера. Разбирает tools/preview/divenum.py.
	local Ways, Enc = mod("DiveWays"), game:GetService("EncodingService")
	local c, run = nil, Ways.run
	Ways.run = function(o, name, k) c = o return run(o, name, k) end
	local function flat(at) local o = { at:GetComponents() } for i = 1, 12 do o[i] = math.floor(o[i] * 1000 + 0.5) / 1000 end return o end
	local g, tape, still = Guard.rig, {}, {}
	local back = rest(g.model)
	local bones = {} for _, b in g.model:GetDescendants() do if b:IsA("Bone") then table.insert(bones, b) end end
	for n = 1, FPS * 16 do
		go(1 / FPS)
		if not Dive.on() or not c then if c then break end continue end
		local f = { t = c.t, q = c.q, b = {}, p = {}, o = {}, cam = { flat(cam.CFrame), cam.FieldOfView }, hid = c.pal.model.Parent == nil }
		for _, b in bones do f.b[b.Name] = flat(b.TransformedWorldCFrame * back[b.Name]) end
		for _, p in c.pal.model:GetDescendants() do if p:IsA("BasePart") and p.Transparency < 1 then f.p[p.Name] = { flat(p.CFrame), flat(CFrame.new(p.Size)), p.Color:ToHex() } end end
		if n % 2 == 1 then
			for _, p in WS.Live:GetDescendants() do
				if p:IsA("BasePart") and p.Transparency < 1 and not p:IsDescendantOf(g.model) and not p:IsDescendantOf(c.pal.model) and (p.Position - c.at.Position).Magnitude < 60 and p.Size.Magnitude < 40 then
					local now = flat(p.CFrame) local key = table.concat(now, ",")
					if n > 1 and still[p] == key and n % 30 ~= 1 then continue end
					still[p] = key
					table.insert(f.o, { now, flat(CFrame.new(p.Size)), p.Color:ToHex() })
				end
			end
		end
		table.insert(tape, H:JSONEncode(f))
	end
	local y = {} for i = 0, 40 do local at = c.base.Position.Z - 30 + i * 6 y[i + 1] = { at, Path.frame(Path.START_Z - at).Position.Y } end
	table.insert(tape, 1, H:JSONEncode({ id = g.id, scale = g.scale, K = c.K, height = g.height, zone = zone, fps = FPS, throw = c.way.throw, base = flat(c.base), road = y, look = g.model:GetAttribute("Look") }))
	return buffer.tostring(Enc:Base64Encode(Enc:CompressBuffer(buffer.fromstring(table.concat(tape, "\n")), Enum.CompressionAlgorithm.Zstd, 12)))
end
if from > 0 then go(from) end
if eye == "film" then for _ = 1, count do go(1 / FPS) snap() end return tapeOut() end -- запись для ролика: SCENE=dive strip.sh
local n = 0
local function snap()
	local g = Guard.rig.root
	local K = Guard.rig.height / 30
	if eye == "front" then cam.CFrame = CFrame.lookAt(g * (V3(0, 20, -44) * K), g * (V3(0, 18, 0) * K)) cam.FieldOfView = 60
	elseif eye == "side" then cam.CFrame = CFrame.lookAt(g * (V3(-46, 18, -8) * K), g * (V3(0, 18, -6) * K)) cam.FieldOfView = 60 end
	n += 1 shot(string.format("%s_%02d", name, n), if eye == "gui" then nil else "3d")
end
snap()
for _ = 2, count do for _ = 1, step do go(1 / FPS) end snap() end
return done()
