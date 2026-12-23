-- Старт из мира и закрытые ворота следующего. shut:2,3 — номера миров.
local Controls, Sim = mod("Controls"), require(Shared.Sim)
local s
local old = Sim.new
Sim.new = function(...) s = old(...) return s end
Hud.init()
local pets, t = team({ "storm_wolf:normal:900", "snow_markhor:normal:300", "night_panther:gold:200", "frost_jerboa:normal:100" })
Controls.read = function() return { steer = 0, jump = false, nitro = false } end
for _, i in { --ARG
} do
	State.set(state({ speed = Zones.list[i].need * 2, world = i, pets = pets, team = t, best = Zones.list[i].start + 900, runs = 9, sled = "sled_husky" }))
	local stats = Balance.runStats(State.data.speed, {}, Balance.sledList[2])
	RunView.begin(false, 977, stats, nil, nil, i, i)
	for _ = 1, 45 do frame(1 / 30, false) end
	shot("shut" .. i .. "_1")
	for _ = 1, 60 do frame(1 / 30, false) end
	shot("shut" .. i .. "_2")
	s.d, s.lead, s.v, s.ghost = s.stop - 120, 60, 130, 99
	for _ = 1, 22 do s.lead = 60 frame(1 / 30, false) end
	shot("shut" .. i .. "_3")
	for k = 1, 3 do for _ = 1, 45 do frame(1 / 30, false) end drawSigns() shot("shut" .. i .. "_" .. 3 + k) end
	for _, o in gui.Pops:GetDescendants() do if o:IsA("TextLabel") then print("на экране:", o.Text, o.Parent.Position, o.Parent.Size) end end
	for _, o in WS.Live:GetDescendants() do if o.Name == "Lock" then print("замок", o.Parent.Position, o.Size) end end
	print(i, s.done, s.d, s.v, Zones.list[i + 1].start)
	RunView.stop()
end
return done()
