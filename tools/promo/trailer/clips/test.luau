local Sim = require(Shared.Sim)
local Controls = mod("Controls")
local s local old = Sim.new Sim.new = function(...) s = old(...) return s end
Hud.init() Windows.init()
local pets, t = team({ "inferno_dragon:normal:900", "storm_wolf:normal:300", "sun_lion:gold:200" })
State.set(state({ speed = 9000, pets = pets, team = t, best = 0, runs = 9, sleds = { sled_start = true, sled_husky = true }, sled = "sled_husky", settings = { l_steer = true, l_jump = true, l_mush = true } }))
Controls.read = function() return { steer = 0, jump = false, nitro = false } end
RunView.begin(false, 5, State.data.stats)
for i = 1, 45 do frame(1 / FPS, false) snap() end
return tapeOut()
