local Controls, Sim, Track = mod("Controls"), require(Shared.Sim), require(Shared.Track)
Hud.init()
local pets, t = team({ "frost_narwhal:normal:900:celestial", "snow_markhor:normal:300:apocalyptic", "frost_jerboa:gold:200:mythic", "leaf_pangolin:normal:100", "moss_shoebill:normal:40" })
-- Старт перед воротами леса (Zones.launch = 1.5): первые секунды и въезд.
State.set(state({ speed = 12000, pets = pets, team = t, best = 4200, runs = 5, sleds = { sled_start = true, sled_husky = true }, sled = "sled_start" }))
local s
local old = Sim.new
Sim.new = function(...) s = old(...) return s end
RunView.begin(false, 977, State.data.stats, nil, nil, 1.5, 2, false)
local function drive(sec)
	for _ = 1, sec * 30 do
		s.lead = math.max(s.lead, 60)
		s.slow, s.held = 0, 0
		Controls.read = function() return { steer = 0, jump = false, nitro = false } end
		frame(1 / 30)
	end
end
drive(0.6) shot("near1") drive(0.8) shot("near2") drive(1.2) shot("near3") drive(4) shot("near4")
s.d = 8850 drive(1.2) shot("near5") drive(1.6) shot("near6")
return done()
