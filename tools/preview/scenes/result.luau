-- Итоги заезда: полная добыча, пустой, первая погоня, ушедший зверь; приборы с бампером и магнитом. Слова в запросе: phone 844×390, ru по-русски.
local arg = "--ARG"
local tail = (if string.find(arg, "phone") then "_phone" else "") .. (if string.find(arg, "ru") then "_ru" else "")
if string.find(arg, "phone") then env.view = Vector2.new(844, 390) end
mod("L10n").ru = string.find(arg, "ru") ~= nil
local Sim = require(Shared.Sim)
Hud.init() Windows.init() Camp.build()
local pets, t = team({ "snow_markhor:normal:200", "storm_wolf:normal:60" })
local base = { speed = 8.4e3, coins = 310, pets = pets, team = t, best = 5230, tread = 2, sled = "sled_moss", sleds = { sled_start = true, sled_moss = true }, nests = { { egg = "egg_snow", at = os.time() } } }
State.set(state(base))
root.CFrame = State.campSpawn()
for _ = 1, 20 do frame(1 / 30, true) end
WS.CurrentCamera.CFrame = CFrame.lookAt(Vector3.new(-8, 14, 150), Vector3.new(-66, 5, 122))
Hud.result({ coins = 128400, eggs = { "egg_candy", "egg_desert", "egg_pine" }, lost = 3, distance = 5230, best = true, wild = { { s = "dune_secretary", m = "normal" }, { s = "crystal_dragon", m = "gold" } } }, { d = 5230, crashes = 4 }) shot("r_full" .. tail)
Hud.result({ coins = 1240, eggs = {}, distance = 4100, best = false, wild = {}, lost = 0, lost_pet = "sun_lion" }, { d = 4100 }) shot("r_lasso" .. tail)
State.set(state((function() base.coins = 24000 base.up = { runners = 3 } return base end)()))
Hud.result({ coins = 640, eggs = { "egg_snow" }, distance = 2650, best = false, wild = {}, lost = 0 }, { d = 2650, zone = 1 }) shot("r_slow" .. tail)
Hud.result({ coins = 640, eggs = { "egg_snow" }, distance = 2700, best = false, wild = {}, lost = 0, gate = 3 }, { d = 2700, zone = 1 }) shot("r_gate" .. tail)
Hud.result({ coins = 100, eggs = {}, intro = true }, { d = 1093 }) shot("r_intro" .. tail)
Hud.closeResult()
local s
local old = Sim.new
Sim.new = function(...) s = old(...) return s end
Hud.show(false)
RunView.begin(false, 977, State.data.stats)
for _ = 1, 120 do frame(1 / 30) end
s.shields, s.magnet, s.lead, s.energy = 2, 7.4, 44, 0.4
Hud.combo(12)
frame(1 / 30) shot("r_ride" .. tail)
Hud.zone(5) Hud.pop(mod("L10n").t("tamed", "Sky Narwhal"), false, "frost_narwhal.normal") shot("r_zone" .. tail)
return done()
