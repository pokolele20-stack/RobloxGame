-- Миры глазами игрока: у ворот, в пути дважды и сверху сбоку. shoot.sh worlds:1,2,3,4 Рекорд большой: ворота уже открыты, иначе фильм у ворот рвётся от перестановок саней.
local Controls, Sim, Zones, Path = mod("Controls"), require(Shared.Sim), require(Shared.Zones), mod("Path")
local s
local old = Sim.new
Sim.new = function(...) s = old(...) return s end
Hud.init()
local pets, t = team({ "storm_wolf:normal:900", "snow_markhor:normal:300", "night_panther:gold:200", "frost_jerboa:normal:100" })
State.set(state({ speed = 1e13, pets = pets, team = t, best = 90000, runs = 1, sleds = { sled_start = true, sled_husky = true }, sled = "sled_husky" }))
RunView.begin(false, 977, State.data.stats)
local function drive(sec)
	for _ = 1, sec * 30 do
		s.lead = 150
		local target, best = 0, nil
		for i = math.floor(s.d / 200), math.floor((s.d + 150) / 200) do for _, it in Sim.chunk(s, i) do
			if it.d > s.d + 4 and it.d < s.d + 110 and (it.kind == "block" or it.kind == "roller") and not s.taken[it.id] and (not best or it.d < best.d) then best = it end
		end end
		if best then local bs = -1e9 for x = -21, 21, 7 do local clear = 99
			for _, it in Sim.chunk(s, math.floor(best.d / 200)) do if (it.kind == "block" or it.kind == "roller") and math.abs(it.d - best.d) < 8 then clear = math.min(clear, math.abs(Sim.itemX(it, s.t) - x)) end end
			local sc = math.min(clear, 12) * 10 - math.abs(x - s.x) if sc > bs then bs, target = sc, x end end end
		Controls.read = function() return { steer = math.clamp((target - s.x) / 4, -1, 1), jump = false, nitro = false } end
		frame(1 / 30)
	end
end
for _, i in { --ARG
} do
	local z = Zones.list[i]
	local function at(name, d, sec) s.d, s.v, s.stats.cruise = d, 170, 170 drive(sec) shot(name .. i, if name == "g" then nil else "3d") end
	at("g", z.start + (if i == 1 then 60 else -230), 0.9)
	at("m", z.start + 700, 2.5)
	at("n", z.start + 1500, 2.5)
	local cam = WS.CurrentCamera
	cam.CFrame = CFrame.lookAt(Path.frame(s.d - 60, 95, 85).Position, Path.frame(s.d + 60, 0, 0).Position)
	cam.FieldOfView = 70
	shot("top" .. i, "3d")
end
return done()
