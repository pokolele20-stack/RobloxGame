-- Счастливые яйца в игре: четыре в своих гнёздах, четыре у соседа, готовое на толчке, шансы и сцена вылупления. lucky или lucky:lava — чьё вылупление снимать.
local world = if "--ARG" == "" then "lava" else "--ARG"
local LuckyIds, now = {}, os.time()
local Eggs = require(Shared.Eggs)
for z = 1, #Zones.list do LuckyIds[z] = Eggs.lucky(z) end
Hud.init() Windows.init() Camp.build() World.zone(1)
local pets, t = team({ "frost_jerboa:normal:0" })
local function own(from, at)
	local nests = {}
	for i = 0, 3 do table.insert(nests, { egg = LuckyIds[from + i], at = at }) end
	State.set(state({ best = 40000, pets = pets, team = t, nestSlots = 4, slots = 3, hatched = 9, nests = nests, luck = 2, items = { [LuckyIds[1]] = 2, egg_snow = 1 } }))
	root.CFrame = CFrame.new(-19, 3.6, 158) * CFrame.Angles(0, math.pi / 2, 0)
	for _ = 1, 40 do frame(1 / 30, true) end
end
WS.CurrentCamera.FieldOfView = 50
local Plots = require(Shared.Plots)
local mid = (Plots.nest(1, 1).Position + Plots.nest(1, 4).Position) / 2
local face = Plots.nest(1, 1).LookVector
for k, from in { 1, 5 } do
	own(from, now + 500)
	WS.CurrentCamera.CFrame = CFrame.lookAt(mid + face * 34 + Vector3.new(0, 12, 0), mid + Vector3.new(0, 4, 0))
	shot("lucky_nest" .. k, "3d")
end
own(5, now - 5)
for i = 1, 4 do for _ = 1, 9 do frame(1 / 30, true) end shot("lucky_ready" .. i, "3d") end
local Hatch, Fx = mod("Hatch"), mod("Fx")
World.indoors = true
for _, g in gui:GetChildren() do if g:IsA("ScreenGui") then g.Enabled = false end end
local e = Hatch.begin({ s = "storm_wolf", m = "normal", x = 0, new = true, egg = "egg_lucky_" .. world })
local function run(sec) for _ = 1, math.max(1, math.floor(sec * 30 + 0.5)) do e:step(1 / 30) Fx.update(1 / 30) World.update(1 / 30) Rig.flush() end end
run(0.6) shot("lucky_hatch1", "3d")
e:tap() run(0.1) e:tap() run(0.1) shot("lucky_hatch2", "3d")
run(0.2) e:tap() run(0.3) e:tap() run(0.3) shot("lucky_hatch3", "3d")
e:tap() run(0.3) e:tap() run(0.2) shot("lucky_hatch4", "3d") run(0.2) shot("lucky_hatch5", "3d") run(0.4) shot("lucky_hatch6", "3d")
return done()
