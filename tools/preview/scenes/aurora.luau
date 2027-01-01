-- Северное сияние над трассой: shoot.sh aurora:3 (номера миров). a: вперёд глазами каюра, b: назад глазами друга, c: вбок, как в сцене поимки, d: вверх.
local Sim, Path, World, Zones = require(Shared.Sim), mod("Path"), mod("World"), require(Shared.Zones)
local s
local old = Sim.new
Sim.new = function(...) s = old(...) return s end
Hud.init()
local pets, t = team({ "storm_wolf:normal:900", "snow_markhor:normal:300" })
State.set(state({ speed = 1e13, pets = pets, team = t, best = 90000, runs = 1, sleds = { sled_start = true }, sled = "sled_start" }))
RunView.begin(false, 977, State.data.stats)
for _, i in { --ARG
} do
	s.d, s.v, s.stats.cruise = Zones.list[i].start + 900, 120, 120
	World.weather("aurora")
	for _ = 1, 110 do s.lead = 150 frame(1 / 30) end
	local cam = WS.CurrentCamera
	shot("aurora_a" .. i, "3d")
	local function look(name, x, h, z, lx, ly, lz) cam.CFrame = CFrame.lookAt(Path.frame(s.d + z, x, h).Position, Path.frame(s.d + lz, lx, ly).Position) cam.FieldOfView = 60 shot(name .. i, "3d") end
	look("aurora_b", 3, 9, 12, 0, 12, -60)
	look("aurora_c", 24, 7, 6, -30, 14, -10)
	look("aurora_d", 0, 6, 0, 0, 40, 60)
end
return done()
