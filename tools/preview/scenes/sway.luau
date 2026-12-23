-- Как хранитель ходит поперёк дороги, пока сани мечутся: наибольшая скорость и ускорение, доля времени, когда он закрывает сани. Числа.
local Sim, Controls = require(Shared.Sim), mod("Controls")
local Guard = mod("Guard")
local out = {}
local s local old = Sim.new Sim.new = function(...) s = old(...) return s end
Hud.init()
local pets, t = team({ "storm_wolf:normal:900", "snow_markhor:normal:300" })
State.set(state({ speed = 9000, pets = pets, team = t, best = 2400, runs = 3, sled = "sled_husky", sleds = { sled_husky = true } }))
for _, lead in { 20, 45, 75, 120 } do
	RunView.begin(false, 977, State.data.stats)
	local dir, top, jolt, last, lastV, flips, side = 1, 0, 0, nil, 0, 0, nil
	local near = math.huge
	Controls.read = function() return { steer = dir, jump = false, nitro = false } end
	for i = 1, 60 * 14 do
		if i % 75 == 0 then dir = -dir end
		s.lead, s.ghost = lead, 9
		frame(1 / 60)
		if i > 60 then
			local v = if last then (Guard.x - last) * 60 else 0
			top, jolt = math.max(top, math.abs(v)), math.max(jolt, math.abs(v - lastV) * 60)
			near = math.min(near, math.abs(Guard.x - s.x))
			lastV = v
			if side and side ~= Guard.side then flips += 1 end side = Guard.side
		end
		last = Guard.x
		if i % 60 == 0 then task.wait() end
	end
	out[#out + 1] = string.format("отставание %d: вбок до %.0f studs/с, ускорение до %.0f, сторону сменил %d раз, ближе всего к саням поперёк %.0f", lead, top, jolt, flips, near)
end
print(table.concat(out, "\n")) return "[]"
