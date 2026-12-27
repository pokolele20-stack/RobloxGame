-- Въезд в мир: сколько секунд езды от ворот до первого, что можно задеть. Трассы и сани настоящие, без правок Sim и Track.
local Balance, Sim, Track, Zones = require("Balance"), require("Sim"), require("Track"), require("Zones")
local SOFT = { coin = true, egg = true, power = true, rage = true, boost = true }
local TRIES = 250
local FROM = 36 -- Arrive.FROM
local function travel(i) return if i == 8 then 62 else 132 end -- travel сцены: сколько сани проезжают, пока камера не за ними
local LEFT = 1.5 -- столько секунд пустой дороги должно остаться
for i = 2, #Zones.list do
	local z = Zones.list[i]
	for _, k in { 1, 30 } do -- скорость ровно по порогу мира и с большим запасом
		local gaps, rest = {}, {}
		for seed = 1, TRIES do
			local stats = Balance.runStats(z.need * k, {}, Balance.sledList[2])
			local s = Sim.new(seed, stats, false, nil, i - 1, i, false, nil)
			s.d, s.v, s.lead, s.zone, s.ghost, s.giantNext = z.start - 40, stats.cruise, 90, i - 1, 9, 0
			local at, back, first = nil, nil, nil
			while not first and s.t < 60 do
				for _, e in Sim.step(s, 1 / 60, { steer = 0, jump = false, nitro = false }) do if e.kind == "zone" then at = s.t end end
				s.ghost, s.slow, s.lead = 9, 0, 90
				if at and not back and s.d > z.start + FROM + travel(i) then back = s.t end
				if at then
					for index = s.d // Track.CHUNK, s.d // Track.CHUNK + 3 do
						for _, it in Sim.chunk(s, index) do
							if not SOFT[it.kind] and not s.taken[it.id] and it.d > s.d and it.d - s.d < s.v / 60 * 1.5 then first = s.t - at end
						end
					end
				end
			end
			table.insert(gaps, first or 60)
			table.insert(rest, if back then (first or 60) - (back - at) else 0)
		end
		table.sort(gaps) table.sort(rest)
		print(string.format("мир %d, скорость x%d: %.0f studs/с, пусто после ворот: худший %.2f с, каждый двадцатый %.2f, средний %.2f; после возврата камеры: худший %.2f, средний %.2f%s", i, k, Balance.runStats(z.need * k, {}, Balance.sledList[2]).cruise, gaps[1], gaps[math.ceil(TRIES * 0.05)], gaps[math.ceil(TRIES / 2)], rest[1], rest[math.ceil(TRIES / 2)], if rest[1] < LEFT then "  МАЛО" else ""))
	end
end
