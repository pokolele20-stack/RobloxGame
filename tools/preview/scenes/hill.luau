-- Раскадровка горки. hill:<мир>:<камера: back|side|far|front|guard|team|seat>:<момент: up|lip|fly|land, с которого снимать>:<кадров>:<шаг в 1/30 с>:<имя>:<solo|duo>:<звери через ;>:<отрыв>
local arg = string.split("--ARG", ":") for i = 1, 10 do if arg[i] == "" then arg[i] = nil end end
local zone, eye, from, count, step, name, who = tonumber(arg[1]) or 1, arg[2] or "back", arg[3] or "up", tonumber(arg[4]) or 8, tonumber(arg[5]) or 6, arg[6] or "hl", arg[7] or "solo"
local crew = string.split(arg[8] or "storm_wolf;snow_markhor", ";")
local LEAD = tonumber(arg[9]) or 42
local Sim, Double, Guard, Path, Party, Hills = require(Shared.Sim), mod("Double"), mod("Guard"), mod("Path"), mod("Party"), require(Shared.Hills)
local Controls, PairView = mod("Controls"), mod("PairView")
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
State.set(state({ speed = 4000, pets = pets, team = t, runs = 9, sled = "sled_husky", best = 3000, settings = seen }))
local s, party
do local old = Sim.new Sim.new = function(...) s = old(...) return s end end
do local old = Party.new Party.new = function(...) party = old(...) return party end end
Controls.read = function() return { steer = 0, jump = false, duck = false, nitro = false } end
for _, g in gui:GetChildren() do if g:IsA("ScreenGui") then g.Enabled = false end end
RunView.begin(false, 5, State.data.stats, nil, nil, zone, nil, true, nil, if who == "solo" then nil else { run = 1, drive = who ~= "guest", id = 77, name = "Mia", team = table.concat(spec, ","), sled = "sled_husky" })
if who ~= "solo" then PairView.go(1) end
local FPS = 30
if who == "guest" then -- лента соседа: заезд считает сама сцена
	mod("PairTape").step = function(_, st, dt, react) react(st, Sim.step(st, dt, { steer = 0, jump = false, duck = false, nitro = false })) end
end
local function go(sec) for _ = 1, math.floor(sec * FPS + 0.5) do s.lead = LEAD s.ghost = 9 frame(1 / FPS, false) end end
local h = Hills.list[zone * 2 - 1]
local v = require(Shared.Balance).paceAt(h.a)
s.stats.cruise = v
go(11) s.d = h.a - v * 1.6 go(1)
local start = if from == "up" then h.a - 20 elseif from == "mid" then h.a + (h.crest - h.a) * 0.55 elseif from == "lip" then h.crest - 14 elseif from == "fly" then h.lip + 20 else h.land - 26
while s.d < start do go(1 / FPS) end
local n = 0
local function look()
	if eye == "own" then return end
	local base = Path.frame(s.d, s.x * 0.6, 0)
	local p = base.Position
	local f, r = V3(base.LookVector.X, 0, base.LookVector.Z).Unit, base.RightVector
	local function at(x, y, z, tx, ty, tz, fov) cam.CFrame = CFrame.lookAt(p + r * x + V3(0, y, 0) - f * z, p + r * tx + V3(0, ty, 0) - f * tz) cam.FieldOfView = fov end
	if eye == "side" then at(-34, 6, 6, 0, 3, -4, 50)
	elseif eye == "crew" then at(-11, 12, -9, 0, 4.6, 2, 52)
	elseif eye == "front" then at(-15, 4, -22, 0, 4, 2, 56)
	elseif eye == "team" then at(-26, 9, -40, 0, 3, -16, 54)
	elseif eye == "slope" then
		local b = Path.frame(s.d + 16, 0, 0)
		cam.CFrame = CFrame.lookAt(b * V3(-24, 9, -16), b * V3(0, 3, 2)) cam.FieldOfView = 54
	elseif eye == "pets" then -- едет рядом с парой в её же наклоне
		local b = Path.frame(s.d + party.pets[1].ahead, 0, 0)
		cam.CFrame = CFrame.lookAt(b * V3(-26, 12, -20), b * V3(0, 4, 1)) cam.FieldOfView = 58
	elseif eye == "far" then
		local m = Path.frame((h.a + h.land) / 2, -(h.foot - h.a) * 0.72, h.high * 0.75, true)
		cam.CFrame = CFrame.lookAt(m.Position, Path.frame((h.a + h.land) / 2 + 10, 0, h.high * 0.35, true).Position) cam.FieldOfView = 62
	elseif eye == "low" then
		cam.CFrame = CFrame.lookAt(Path.frame(h.land + 60, -44, 12, true).Position, Path.frame(h.lip, 0, h.high * 0.6, true).Position) cam.FieldOfView = 66
	elseif eye == "back2" then at(26, 16, 40, 0, -6, -30, 66)
	elseif eye == "guard" then
		local g = Guard.rig.root.Position
		cam.CFrame = CFrame.lookAt(g - r * 70 + V3(0, 26, 0) + f * 40, g + V3(0, 4, 0)) cam.FieldOfView = 56
	end
end
-- kit: девять видов одной горки за один проход. К каждому приложены места моделей, по ним tools/preview/hill.py ставит ещё не загруженные.
if eye == "kit" then
	local spots = { up = { Path.frame(h.a, 0, 0, true):GetComponents() }, pit = { Path.frame((h.lip + h.land) / 2, 0, 0, true):GetComponents() }, land = { Path.frame(h.land, 0, 0, true):GetComponents() }, seg = {} }
	for d = h.a, h.lip - 20, 20 do
		local a, b = Path.frame(d).Position, Path.frame(d + 10).Position
		table.insert(spots.seg, { CFrame.lookAt(a, b):GetComponents() })
	end
	local function take(kind) eye = kind look() n += 1 shot(string.format("hill%d_%02d", zone, n), "3d") shots[#shots].spots = spots eye = "back" end
	take("far") go(1 / FPS) take("back") take("low")
	local function till(d) while s.d < d do go(1 / FPS) end end
	till(h.a + (h.crest - h.a) * 0.45) take("back") take("side")
	till(h.crest - 10) take("back")
	till(h.lip + (h.land - h.lip) * 0.3) take("back") take("back2")
	till(h.land + 6) take("back")
	return done()
end
local function snap() look() n += 1 shot(string.format("%s_%02d", name, n), "3d") end
snap()
for _ = 2, count do for _ = 1, step do go(1 / FPS) end snap() end
return done()
