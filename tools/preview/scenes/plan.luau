-- План лагеря сверху и участки со всех сторон. plan:top только план, plan:1 участок 1 (дворы трёх ступеней идут по участкам 1, 2, 3), plan:new вход новичка, plan:big самые крупные звери.
local arg = "--ARG"
local Plots = require(Shared.Plots)
local HOMES = { "storm_wolf:normal:3,moss_shoebill:normal:3,frost_jerboa:normal:3", "sun_lion:normal:9,grove_tortoise:normal:9,ember_tarsier:normal:9", "phoenix:normal:25,frost_mammoth:normal:25,moon_moth:normal:25" }
local BIG = { "void_tarasque:normal:25,crystal_dragon:normal:25,celestial_qilin:normal:25,inferno_dragon:normal:25,yeti_king:normal:25", "storm_wolf:normal:3,frost_jerboa:normal:2,snow_markhor:normal:5", "frost_jerboa:normal:1" }
local now = os.time()
local function about(i)
	return { Plot = i, Team = if arg == "big" then BIG[1] else BIG[i % 3 + 1], Home = if arg == "big" then "crystal_dragon:normal:25,yeti_king:normal:25,sand_moloch:normal:25" else HOMES[(i - 1) % 3 + 1], Nests = `egg_lava@{now + 90},egg_snow@{now - 9},egg_pine@{now + 900}`,
		NestSlots = if i % 2 == 0 then 6 else 3, Tread = i, Sled = "sled_start", Rebirths = ({ 0, 1, 3 })[(i - 1) % 3 + 1], Best = ({ 0, 3000, 40000 })[(i - 1) % 3 + 1], Speed = 100, Coins = 0, Rate = 1, Running = false }
end
local plot = tonumber(arg) or 1
env.player = me
local fresh = arg == "new"
local few, two = team(if fresh then { "frost_jerboa:normal:0" } else { "storm_wolf:normal:300", "crystal_dragon:gold:1200", "sun_lion:normal:600" })
State.set(state(if fresh then { speed = 60, pets = few, team = two, runs = 1, hatched = 0, nests = { { egg = "egg_snow", at = now - 5 } } } else { speed = 9000, pets = few, team = two, hatched = 9, settings = { g_done = true, mill = true } }))
if not fresh then for k, v in about(plot) do me.attrs[k] = v end end
local many = if fresh then 1 else 8
for i = 1, many do
	if i ~= plot then table.insert(env.players, person("Player" .. i, about(i), nil)) end
end
Hud.init() Windows.init() Camp.build()
local spawn_ = State.campSpawn()
root.CFrame = spawn_
WS.CurrentCamera.FieldOfView = 70
local yards, t0 = mod("Yard"), 10000
yards.now = function() return t0 end
yards.init()
local function step(n) for _ = 1, n do t0 += 1 / 30 frame(1 / 30, true) yards.tick(1 / 30) end end
step(500) task.wait()
if arg == "top" then
	local place = mod("Place") mod("Lake").init()
	for _, n in { "Doze", "Hill", "Tower", "Drums", "Spring", "Bluff" } do if Client:FindFirstChild(n) then mod(n).init() end end
	place.init() mod("Lake").now = function() return t0 end place.now = mod("Lake").now
	for _ = 1, 900 do mod("Lake").update(1 / 30) place.update(1 / 30) end
end
local plain = shot
shot = function(name, what)
	drawSigns()
	local hidden = {}
	if what == "3d" then for _, g in gui:GetChildren() do if g:IsA("ScreenGui") and g ~= signs and g.Enabled then g.Enabled = false table.insert(hidden, g) end end end
	plain("plan_" .. name, if what == "3d" then nil else what)
	for _, g in hidden do g.Enabled = true end
end
local function look(from, to, fov) local c = WS.CurrentCamera c.FieldOfView = fov or 70 c.CFrame = CFrame.lookAt(from, to) step(12) c.CFrame = CFrame.lookAt(from, to) end
if arg == "top" then
	env.view = Vector2.new(1500, 1100)
	WS.CurrentCamera.CFrame = CFrame.lookAt(Vector3.new(0, 620, 40), Vector3.new(0, 0, 39.9), Vector3.new(0, 0, -1)) WS.CurrentCamera.FieldOfView = 47 step(4)
	plain("plan_top", "3d")
	return done()
end
if fresh then
	step(40) shot("new")
	look(Vector3.new(-3, 40, spawn_.Z + 40), Vector3.new(-60, 0, spawn_.Z - 20)) shot("new_side", "3d")
	return done()
end
local b = Plots.frame(plot)
local function from(name, a, z, fov) look((b * a), (b * z), fov) shot(`{arg}_{name}`, "3d") end
from("over", Vector3.new(0, 150, 50), Vector3.new(0, 0, 50.1), 70)
from("road", Vector3.new(0, 9, -62), Vector3.new(0, 4, 20))
from("slant", Vector3.new(-50, 45, -70), Vector3.new(0, 0, 40))
from("back", Vector3.new(0, 40, 175), Vector3.new(0, 0, 40))
from("aisle", Vector3.new(32 * -Plots.side(plot), 9, -58), Vector3.new(32 * -Plots.side(plot), 5, 40))
from("inside", Vector3.new(-6, 14, -20), Vector3.new(-6, 2, 40))
return done()
