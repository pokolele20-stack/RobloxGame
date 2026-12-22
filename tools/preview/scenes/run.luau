local Controls, Sim, Track = mod("Controls"), require(Shared.Sim), require(Shared.Track)
Hud.init()
local pets, t = team({ "frost_kitsune:normal", "red_fox:normal", "penguin:normal", "snow_bunny:gold", "capybara:normal" })
State.set(state({ speed = 9000, pets = pets, team = t, best = 2400, runs = 1 }))
local s
local old = Sim.new
Sim.new = function(...) s = old(...) return s end
RunView.begin(false, 977, State.data.stats)
for _ = 1, 20 do frame(1 / 30) end
shot("start")
local function drive(sec)
	for _ = 1, sec * 30 do
		local best
		for i = math.floor(s.d / 200), math.floor((s.d + 150) / 200) do for _, it in Sim.chunk(s, i) do
			if it.d > s.d + 4 and it.d < s.d + 110 and (it.kind == "block" or it.kind == "roller") and not s.taken[it.id] and (not best or it.d < best.d) then best = it end
		end end
		local target = 0
		if best then local bs = -1e9 for x = -21, 21, 7 do local clear = 99
			for _, it in Sim.chunk(s, math.floor(best.d / 200)) do if (it.kind == "block" or it.kind == "roller") and math.abs(it.d - best.d) < 8 then clear = math.min(clear, math.abs(Sim.itemX(it, s.t) - x)) end end
			local sc = math.min(clear, 12) * 10 - math.abs(x - s.x) if sc > bs then bs, target = sc, x end end end
		Controls.read = function() return { steer = math.clamp((target - s.x) / 4, -1, 1), jump = false, nitro = false } end
		frame(1 / 30)
	end
end
drive(5) shot("ride")
drive(7) shot("forest")
s.lead = 24 s.d = 2850 s.v = 100 drive(0.6) s.lead = 20 drive(0.2) shot("danger")
s.lead = 90 s.d = 6500 drive(1.5) s.lead = 90 s.nitro = 2 drive(0.4) shot("candy")
s.lead = 80 s.d = 8600 drive(2) shot("lava")
s.lead = 80 s.d = 13400 drive(2) shot("space")
s.lead = -5 s.ghost = 0 frame(1 / 30) for _ = 1, 40 do frame(1 / 30) end
Hud.askRevive(s) shot("caught")
return done()
