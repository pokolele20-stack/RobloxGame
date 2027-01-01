-- Проверка трасс: каждую стену можно объехать без прыжка, предметы не лежат друг в друге. SEEDS трасс до конца последнего мира.
local Z = require("Zones").list
local WORLDS, END, DONE = #Z, Z[#Z].start + 14000, {} for i = 1, #Z do DONE[i] = i end -- все миры и конец трассы: новый мир проверяется сам
local Track, Balance = require("Track"), require("Balance")
local SEEDS, FAR = 60, END
local HALF, SLED = Balance.TRACK_HALF, 3.2
local HARD = { block = true, roller = true, swing = true, pulse = true, drop = true }
local bad = { stuck = 0, tight = 0, coin = 0, gift = 0, pair = 0, pad = 0 }
local sample, rows, minGap = {}, 0, 1e9
local function note(kind, text) bad[kind] += 1 if not sample[kind] then sample[kind] = text end end
for seed = 1, SEEDS do
	local hard, soft = {}, {}
	for index = 0, FAR // Track.CHUNK do
		for _, it in Track.chunk(seed * 7 + 13, index) do
			if it.side then continue end -- развилку проверяет fork.luau
			if HARD[it.kind] then table.insert(hard, it) else table.insert(soft, it) end
		end
	end
	table.sort(hard, function(a, b) return a.d < b.d end)
	-- Ряды и проходимость: множество достижимых x от ряда к ряду.
	local reach = {} for i = -23, 23 do reach[i] = true end
	local last = 0
	local i = 1
	while i <= #hard do
		local d, row = hard[i].d, {}
		while hard[i] and hard[i].d - d < 6 do table.insert(row, hard[i]) i += 1 end
		rows += 1
		local v = Balance.screen(Balance.yetiPace(d) + 12)
		if last > 0 then
			minGap = math.min(minGap, (d - last) / v)
			if (d - last) / v < 0.45 then note("tight", `зерно {seed} d={d // 1} через {(d - last) // 1}`) end
		end
		local can = math.floor(18 * math.max(0, ((d - last) / v - 0.2) / 0.3))
		local nxt, any = {}, false
		for x = -18, 18, 18 do
			local open = true
			for _, it in row do if it.kind == "block" and math.abs(it.x - x) < it.r + SLED - 1 then open = false end end
			if open then
				for y = math.max(-23, x - can), math.min(23, x + can) do if reach[y] then nxt[x] = true any = true break end end
			end
		end
		if not any then note("stuck", `зерно {seed} d={d // 1}`) for x = -23, 23 do nxt[x] = true end end
		reach, last = nxt, d
		for a = 1, #row do for b = a + 1, #row do
			if row[a].kind ~= "roller" and row[b].kind ~= "roller" and row[a].kind ~= "swing" and math.abs(row[a].x - row[b].x) < 9 then note("pair", `зерно {seed} d={d // 1}`) end
		end end
	end
	for _, s in soft do
		for _, h in hard do
			if h.d > s.d + 40 then break end
			local dd, dx = math.abs(h.d - s.d), math.abs(h.x - s.x)
			if h.kind == "block" or h.kind == "drop" or h.kind == "pulse" then
				if s.kind == "coin" and dd < 6 and dx < h.r + 1 and s.y < 9 then note("coin", `зерно {seed} d={s.d // 1} {h.kind}`) end
				if (s.kind == "egg" or s.kind == "power" or s.kind == "bounce" or s.kind == "boost" or s.kind == "mud") and dd < 11 and dx < h.r + s.r then note(if s.kind == "egg" or s.kind == "power" then "gift" else "pad", `зерно {seed} d={s.d // 1} {s.kind} в {h.kind}`) end
			end
			if (s.kind == "gap" and h.d > s.d - 24 and h.d < s.d + s.move + 14) then note("pad", `зерно {seed} d={h.d // 1} {h.kind} в пропасти`) end
		end
	end
end
print(`рядов {rows}, самый короткий промежуток {math.floor(minGap * 100) / 100} с`)
for k, v in bad do print(k, v, sample[k] or "") end
if bad.stuck + bad.tight + bad.pair + bad.pad + bad.gift > 0 then error("ПЛОХО: трасса") end
-- С трамплина над пропастью «вниз» не роняет сани в яму.
do
	local Sim = require("Sim")
	local low = 0
	for seed = 1, 20 do
		local s = Sim.new(seed * 91, Balance.runStats(5000, {}, Balance.sledList[1]), false, nil, 1, 1)
		while s.d < 5000 do
			s.lead = 100
			Sim.step(s, 1 / 60, { steer = 0, jump = false, duck = true, nitro = false })
			for index = math.max(0, math.floor((s.d - 60) / Track.CHUNK)), math.floor(s.d / Track.CHUNK) do
				for _, it in Sim.chunk(s, index) do
					if it.kind == "gap" and not s.taken[it.id] and s.d > it.d + 2 and s.d < it.d + it.move - 2 and s.y <= 0 then low += 1 end
				end
			end
		end
	end
	print("кадров на дне пропасти", low)
	assert(low == 0, "сани упали в пропасть")
end
