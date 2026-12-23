-- Сияния в игре: auras:1 пять младших ступеней, auras:2 пять старших. Площадка игрока, где звери бегут на дорожках, и заезд упряжкой. Крупно и в движении: tools/preview/auras.sh.
local Plots, Aura = require(Shared.Plots), mod("Aura")
Hud.init() Windows.init() Camp.build()
local names, from = {}, if "--ARG" == "2" then 3 else 0
for i, id in { "snow_markhor", "night_panther", "sun_lion", "frost_mammoth", "storm_wolf" } do names[i] = `{id}:normal:900:{PetData.TIER_ORDER[from + i]}` end
local pets, t = team(names)
State.set(state({ speed = 9000, rate = 100, coins = 100, pets = pets, team = t, runs = 9, hatched = 9, index = {}, nests = {} }))
root.CFrame = State.campSpawn()
for _, g in gui:GetChildren() do if g:IsA("ScreenGui") then g.Enabled = false end end
for _ = 1, 150 do frame(1 / 30, true) end
local base = Plots.frame(mod("Env").player:GetAttribute("Plot"))
local cam = WS.CurrentCamera
cam.FieldOfView = 60
for i, eye in { Vector3.new(-14, 22, -14), Vector3.new(8, 14, 6) } do
	for _ = 1, 25 do cam.CFrame = CFrame.lookAt(base * eye, base * Vector3.new(-6, 6, 24)) frame(1 / 30, true) end
	cam.CFrame = CFrame.lookAt(base * eye, base * Vector3.new(-6, 6, 24))
	shot("aura_camp--ARG_" .. i)
end
assert(#Aura.list >= 5, "сияний на площадке " .. #Aura.list)
RunView.begin(false, 977, State.data.stats)
for i = 1, 3 do for _ = 1, 70 do frame(1 / 30) end shot("aura_run--ARG_" .. i) end
return done()
