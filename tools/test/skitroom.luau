-- Сколько мест для сценок у обочины: по мирам, при разной строгости к тишине на дороге. Трассы настоящие.
local Balance, Track, Zones, Hills = require("Balance"), require("Track"), require("Zones"), require("Hills")
local SOFT = { coin = true, egg = true, power = true, rage = true, boost = true }
for i = 1, #Zones.list do
	local z, stop = Zones.list[i], (Zones.list[i + 1] or { start = Zones.list[i].start + 14000 }).start
	local v = Balance.runStats(math.max(z.need, 300) * 1.3, {}, Balance.sledList[2]).cruise
	local line = {}
	for _, w in { { 1.45, -0.05 }, { 1.7, 0.2 }, { 1.9, 0.3 }, { 2, 0.4 }, { 2.2, 0.5 } } do
		local total, runs = 0, 12
		for seed = 1, runs do
			local at = {}
			for k = z.start // Track.CHUNK, stop // Track.CHUNK do for _, it in Track.chunk(seed * 37, k, false, nil) do if not SOFT[it.kind] then table.insert(at, it.d) if it.move then table.insert(at, it.d + it.move) end end end end
			table.sort(at)
			local d, j = z.start + 600, 1
			while d < stop - 300 do
				while at[j] and at[j] <= d - w[1] * v do j += 1 end
				if (not at[j] or at[j] >= d + w[2] * v) and not Hills.over(d - 220, d + 220) then total += 1 d += v * 12 + 300 else d += 12 end
			end
		end
		table.insert(line, string.format("%.1f", total / runs))
	end
	print(z.id, "ход", math.floor(v), "мест на мир:", table.concat(line, "  "), "миля мира, с", math.floor((stop - z.start) / v))
end
