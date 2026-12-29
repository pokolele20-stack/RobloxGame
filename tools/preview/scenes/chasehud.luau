-- Полоска погони на границе мира: новый хранитель сшибает прежнего. ARG: телефон или пусто.
local Sim = require(Shared.Sim)
if "--ARG" == "phone" then env.view = Vector2.new(844, 390) end
Hud.init()
local pets, t = team({ "snow_markhor:normal:200", "frost_jerboa:gold:60", "leaf_pangolin:normal:20" })
State.set(state({ speed = 9000, pets = pets, team = t, best = 9000, runs = 9 }))
local s
local old = Sim.new
Sim.new = function(...) s = old(...) return s end
RunView.begin(false, 977, State.data.stats)
for _ = 1, 150 do frame(1 / 30) end
s.d = require(Shared.Zones).list[2].start - 12
for _ = 1, 160 do
	s.lead = 45
	frame(1 / 30)
	local o = gui:FindFirstChild("Ousted", true)
	if o and gui:FindFirstChild("Guard", true).Rotation > -23.9 then break end
end
for i = 1, 14 do -- прежний уже летит
	 shot(string.format("chasehud_%02d", i), "gui") s.lead = 45 frame(1 / 30) frame(1 / 30) end
return done()
