local Controls, Sim, Track = mod("Controls"), require(Shared.Sim), require(Shared.Track)
Hud.init()
local pets, t = team({ "frost_narwhal:normal:900:celestial", "snow_markhor:normal:300:apocalyptic", "frost_jerboa:gold:200:mythic", "leaf_pangolin:normal:100", "moss_shoebill:normal:40" })
State.set(state({ speed = 9000, pets = pets, team = t, best = 2400, runs = 1, sleds = { sled_start = true, sled_husky = true }, sled = "sled_husky" }))
local s
local old = Sim.new
Sim.new = function(...) s = old(...) return s end
RunView.begin(false, 977, State.data.stats)
for _ = 1, 20 do frame(1 / 30) end
shot("start")
local pin
local function drive(sec)
	for _ = 1, sec * 30 do
		if pin then s.lead = pin end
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
drive(4) shot("snow2")
local function at(name, d, lead, sec) pin, s.d, s.v, s.stats.cruise = lead, d, 170, 170 drive(sec or 2.5) shot(name) end
at("danger", 3300, 24) at("danger2", 3900, 12) at("crystal", 7200, 70) at("desert", 11200, 90) at("candy", 16000, 40) at("lava", 21000, 60) at("shroom", 26500, 90)
s.nitro = 2 at("space", 32500, 80)
pin = nil s.lead = -5 s.ghost = 0 frame(1 / 30) for _ = 1, 40 do frame(1 / 30) end
Hud.askRevive(s) shot("caught")
return done()
