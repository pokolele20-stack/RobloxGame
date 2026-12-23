-- Спасение: rescue:N поимка хранителем мира N, окно с кнопкой, сцена с Бо и первые секунды после толчка. rescue:Nru по-русски, rescue:Nphone на телефоне 844×390.
local Sim, Zones = require(Shared.Sim), require(Shared.Zones)
local Controls, Rescue = mod("Controls"), mod("Rescue")
local z, how = string.match("--ARG", "^(%d+)(%a*)$")
z = tonumber(z)
if how == "ru" then mod("L10n").ru = true Ui.russian() end
if how == "phone" then env.view = Vector2.new(844, 390) end
local s
local old = Sim.new
Sim.new = function(...) s = old(...) return s end
Hud.init() Windows.init() Camp.build()
local pets, t = team({ "storm_wolf:normal:200", "snow_markhor:normal:100", "sun_lion:normal:50" })
State.set(state({ speed = 4000, pets = pets, team = t, runs = 9, sled = "sled_husky", best = 9000, freeRevive = how == "ru", calls = 0 }))
Controls.read = function() return { steer = 0, jump = false, nitro = false } end
local function run(sec) for _ = 1, math.floor(sec * 60 + 0.5) do frame(1 / 60, false) end end
RunView.begin(false, 5, State.data.stats)
run(2.6)
s.ghost, s.d, s.zone, s.lead = 60, Zones.list[z].start - 6 + (if z == 1 then 500 else 0), math.max(1, z - 1), 120
run(3.5)
s.ghost, s.lead, s.v, s.slow = 0, 0.001, 90, 0.8
for _ = 1, 40 do if not s.caught then s.lead, s.slow = 0.001, 0.8 frame(1 / 60, false) end end
local name = "r" .. z .. "_"
run(2.2)
-- Пока Бо не вылеплен, место портрета занимает король: видно, как ложится голова.
local exists, pet = Rig.exists, mod("PetIcon").pet
if not exists("big_bo") then
	Rig.exists = function() return true end
	mod("PetIcon").pet = function(parent, id, ...) return pet(parent, if id == "big_bo" then "yeti_king" else id, ...) end
end
Hud.askRevive(s)
Rig.exists, mod("PetIcon").pet = exists, pet
task.wait(1) -- цена приходит от Roblox
for i = 0, 120 do frame(1 / 60, false) Rescue.tease(1 / 60, i / 60) end
shot(name .. "ask")
RunView.revive()
local at = 0
for i, x in { 0.5, 1.6, 2.7, 3.2, 4.0, 5.0, 6.3, 6.58, 6.75, 6.95, 7.3, 8.5 } do run(x - at) at = x shot(name .. "s" .. string.format("%02d", i)) end
return done()
