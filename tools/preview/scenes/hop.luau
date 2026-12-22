-- Упряжка сбоку: прыжки через препятствия и через пропасть, хранитель сзади.
local Sim, Path, Controls = require(Shared.Sim), mod("Path"), mod("Controls")
Hud.init()
local pets, t = team({ "storm_wolf:normal:900", "snow_markhor:normal:300", "night_panther:normal:300", "leaf_pangolin:normal:100", "moss_shoebill:normal:40" })
State.set(state({ speed = 9000, pets = pets, team = t, best = 0, runs = 1, sled = "sled_husky", sleds = { sled_start = true, sled_husky = true } }))
env.view = Vector2.new(1600, 700)
local s
local old = Sim.new
Sim.new = function(...) s = old(...) return s end
RunView.begin(false, 977, State.data.stats)
for _ = 1, 70 do frame(1 / 30) end
Controls.read = function() return { steer = 0, jump = false, nitro = false } end
local block, gap
for i = 2, 40 do for _, it in Sim.chunk(s, i) do
	if it.kind == "block" and not block and math.abs(it.x) < 12 then block = it end
	if it.kind == "gap" and not gap then gap = it end
end end
local function side(name, d, x, back)
	s.d, s.x, s.vx, s.v, s.lead, s.ghost = d - 60, x, 0, 100, 26, 99
	while s.d < d do s.lead = 26 s.x = x frame(1 / 30) end
	local mid = Path.frame(s.d + 14, 0, 0)
	WS.CurrentCamera.FieldOfView = 50
	WS.CurrentCamera.CFrame = CFrame.lookAt((mid * CFrame.new(back or -62, 26, 14)).Position, (mid * CFrame.new(0, 5, 0)).Position)
	shot(name, "3d")
end
print("block", block.d, block.x, "gap", gap.d)
side("hop1", block.d - 32, block.x) side("hop2", block.d - 18, block.x)
side("gap1", gap.d - 34, 0) side("gap2", gap.d - 10, 0) side("gap3", gap.d + 22, 0) side("gap4", gap.d + 58, 0)
return done()
