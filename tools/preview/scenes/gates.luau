-- Хранители против ворот и арок, числами: сколько кадров тело было внутри и как высоко шло над ними. gates:3 вместо чисел кадры выхода в мире 3.
local Sim, Zones, Track = require(Shared.Sim), require(Shared.Zones), require(Shared.Track)
local Controls, Guard, Leap = mod("Controls"), mod("Guard"), require(Shared.Leap)
local only = tonumber("--ARG") -- номер мира
Hud.init() Windows.init() Camp.build()
local pets, t = team({ "storm_wolf:normal:200", "snow_markhor:normal:100", "sun_lion:normal:50" })
State.set(state({ speed = 4000, pets = pets, team = t, runs = 9, sled = "sled_husky", best = 3000 }))
Controls.read = function() return { steer = 0, jump = false, nitro = false } end
Hud.toast, Hud.pop = function() end, function() end
local s
local old = Sim.new
Sim.new = function(...) s = old(...) return s end
local out = {}
local function look(z, name, tick)
	local rig = Guard.rig
	if not rig then return end
	local d, up = Guard.d, rig.anim.up or 0
	local walls = { { "ворота", if z == 1 then -62 else Zones.list[z].start, 44, 14 } }
	for i = math.max(0, math.floor((d - 60) / Track.CHUNK)), math.floor((d + 60) / Track.CHUNK) do for _, it in Sim.chunk(s, i) do if it.kind == "swing" then table.insert(walls, { "арка", it.d, 54, 10 }) end end end
	for _, w in walls do
		if math.abs(d - w[2]) < w[4] + rig.size.Z * 0.35 then
			local key = name .. " " .. w[1] .. " " .. math.floor(w[2])
			local row = tick.rows[key] or { low = 999, bad = 0, all = 0 }
			tick.rows[key] = row
			row.low, row.all = math.min(row.low, up), row.all + 1
			if up < w[3] then row.bad += 1 end
		end
	end
	tick.top = math.max(tick.top, up)
	-- Бег на месте: лапы бегут, а тело стоит.
	if tick.d and math.abs(d - tick.d) * 60 < 6 and (rig.anim.mood == "run" or rig.anim.mood == "grab") then tick.still += 1 end
	tick.d = d
end
for _, v in if only then { 130 } else { 70, 140, 260, 420 } do
	for z = only or 1, only or 8 do
		RunView.begin(false, if z == 2 then (if v < 100 then 5 elseif v < 200 then 9 else 10) else 5 + z, State.data.stats) -- у этих зёрен во втором мире много арок
		local tick = { rows = {}, top = 0, still = 0, d = nil :: number? }
		local name = Zones.list[z].guard .. " v" .. v
		local still, moved, last = 0, 0, nil
		local function go(sec, from)
			for i = 1, math.floor(sec * 60) do
				if from then s.lead = math.max(18, 60 - i * 0.35) s.v = v s.slow = 0 end
				frame(1 / 60, false)
				if s.caught then break end
				look(z, name, tick)
				if only and i % 9 == 0 and i <= 126 then shot("g" .. z .. "_" .. string.format("%02d", i / 9), "3d") end
			end
		end
		if z == 1 then go(2.35) else
			for _ = 1, 150 do frame(1 / 60, false) end
			s.d, s.zone, s.lead, s.ghost, s.v = Zones.list[z].start - 40, z - 1, 60, 1e3, v
			go(if only then 2.2 else 14, true)
		end
		for k, r in tick.rows do table.insert(out, string.format("%s %s: ниже верха %d из %d кадров, низшая точка %.0f", if r.bad > 0 then "FAIL" else "ok  ", k, r.bad, r.all, r.low)) end
		local swings = 0 for i = math.floor(Zones.list[z].start / Track.CHUNK), math.floor(s.d / Track.CHUNK) do for _, it in Sim.chunk(s, i) do if it.kind == "swing" then swings += 1 end end end
		table.insert(out, string.format("   %s выше всего %.0f, проехал до %.0f, арок %d, лапы на месте %d кадров", name, tick.top, s.d, swings, tick.still))
		RunView.stop()
		task.wait()
	end
end
table.sort(out)
if only then return done() end
return table.concat(out, "\n")
