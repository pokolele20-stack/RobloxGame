-- Первый заезд: распределение по точности бота.
local kinds = {}
for seed = 1, 20 do for i = 1, 10 do for _, it in Track.chunk(seed * 977, i) do kinds[it.kind] = (kinds[it.kind] or 0) + 1 end end end
for k, v in kinds do print(k, v / 200) end
for _, sp in { 0, 100, 1e4, 1e6, 1e9 } do
	for _, k in { 0, 0.6, 0.9, 1 } do
		local d, h, t, e = 0, 0, 0, 0
		for i = 1, 20 do
			local s, hits = playRun(Balance.runStats(sp, {}), k, i * 977)
			d += s.d / 20 h += hits / 20 t += s.t / 20 e += #s.eggs / 20
		end
		print(string.format("скорость %g точность %.1f: %.0f studs %.0f с, ударов %.1f, яиц %.1f", sp, k, d, t, h, e))
	end
end
