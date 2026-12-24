-- Правила игры на дорожке: сколько даёт идеальная, обычная и никакая игра против простого стояния, одинаково ли считают клиент и сервер,
-- не принимает ли сервер лишнего.
local M, Balance = require("Mill"), require("Balance")
local bad = 0
local function check(ok, name, more)
	if not ok then bad += 1 end
	print((if ok then "ok   " else "FAIL ") .. name .. (if more then "  " .. more else ""))
end

-- Бот видит вещи заранее. miss: доля вещей, на которые не успел среагировать.
local function bot(seed, time, miss)
	local p, moves, events = M.new(seed), {}, {}
	math.randomseed(seed)
	local plan = {}
	local lane, last, jump = 2, 0, -9
	for k = 0, math.floor(time / M.PHASE) do
		local skip = 0
		for _, it in M.phase(seed, k) do
			if it.kind ~= "snow" then
				if skip > 0 then skip -= 1
				elseif math.random() < miss then skip = math.random(1, 4)
				else
					while lane ~= it.lane do
						local way = if it.lane > lane then 1 else -1
						last = math.max(last + 0.13, it.at - 0.22)
						table.insert(plan, { last, way })
						lane += way
					end
					if it.high and it.at - jump > M.AIR - 0.02 then
						jump = it.at - (if it.kind == "gold" then 0.3 else 0.08)
						table.insert(plan, { jump, 0 })
					end
				end
			end
		end
	end
	table.sort(plan, function(a, b) return a[1] < b[1] end)
	for _, m in plan do
		local ms = math.floor(m[1] * 1000 + 0.5)
		if ms / 1000 <= time and M.move(p, ms / 1000, m[2], events) then
			table.insert(moves, { ms, m[2] })
		end
	end
	M.step(p, time, events)
	return p, moves, events
end

local function ratio(miss, time)
	local sum, low, high, hits = 0, 99, 0, 0
	for seed = 1, 40 do
		local p, _, events = bot(seed * 977, time, miss)
		local r = 1 + p.gain / time / Balance.MILL_TRAIN
		sum += r
		low, high = math.min(low, r), math.max(high, r)
		for _, e in events do hits += if e.kind == "hit" then 1 else 0 end
	end
	return sum / 40, low, high, hits / 40
end

local all, count = 0, 0
for seed = 1, 60 do
	for k = 0, 9 do
		local seen, snow = {}, {}
		for i, it in M.phase(seed * 31, k) do
			local key = string.format("%.3f:%d:%s", it.at, it.lane, tostring(it.high))
			if seen[key] or it.at < k * M.PHASE or it.at > (k + 1) * M.PHASE or it.lane < 1 or it.lane > 3 then bad += 1 print("FAIL вещь", key, it.kind) end
			seen[key] = true
			if it.kind ~= "snow" then all += 1 end
		end
		count += 1
	end
end
print(string.format("лапок в минуту: %.0f", all / count * 2))
for _, time in { 60, 180, 600, 1800 } do
	for _, row in { { "идеально", 0 }, { "хорошо", 0.08 }, { "обычно", 0.25 }, { "плохо", 0.5 } } do
		local mean, low, high, hits = ratio(row[2], time)
		print(string.format("%4d с  %-9s ×%.2f стояния (%.2f–%.2f), ударов %.1f", time, row[1], mean, low, high, hits))
		if row[1] == "идеально" then
			check(high <= 3.05, "идеальная игра не больше трёх стояний", string.format("%.2f", high))
			check(hits == 0, "идеальную дорогу можно пройти без ударов", tostring(hits))
		elseif row[1] == "обычно" and time > 60 then
			check(mean >= 1.5 and mean <= 2, "обычная игра в полтора-два раза больше стояния")
		end
	end
end
-- Стоит и ничего не жмёт
do
	local sum = 0
	for seed = 1, 40 do
		local p = M.new(seed * 977)
		M.step(p, 300, {})
		sum += 1 + p.gain / 300 / Balance.MILL_TRAIN
	end
	print(string.format("ничего не жмёт: ×%.2f", sum / 40))
	check(sum / 40 < 1.3, "без нажатий почти ничего")
end
-- Перекладина: два кома рядом с третьей полуминуты, прыжок берёт её целиком, третий ряд свободен
do
	local beams, early, broken = 0, 0, 0
	for seed = 1, 60 do for k = 0, 5 do
		local list = M.phase(seed * 31, k)
		for i, it in list do
			if it.beam == 1 then
				beams += 1
				if k < M.BEAMS then early += 1 end
				local pair, free = false, true
				for _, other in list do
					if other.kind == "snow" and math.abs(other.at - it.at) < 1e-6 and other ~= it then
						if other.beam == 2 and other.lane == it.lane + 1 then pair = true else free = false end
					end
				end
				if not pair or not free then broken += 1 end
			end
		end
	end end
	check(beams > 60 and early == 0 and broken == 0, "перекладины целые и не раньше срока", `{beams} {early} {broken}`)
end
-- Каждую лапку можно взять: у идеального бота собрано всё
do
	local p, _, events = bot(4242, 119, 0)
	local want, got = 0, 0
	for k = 0, 3 do for _, it in M.phase(4242, k) do want += if it.kind ~= "snow" and it.at <= 119 then 1 else 0 end end
	for _, e in events do got += if e.kind == "paw" or e.kind == "gold" then 1 else 0 end
	check(want == got, "собирается всё", got .. "/" .. want)
end
-- Клиент шагает кадрами, сервер посылками: счёт один
for seed = 1, 30 do
	local whole, moves = bot(seed * 131, 100, 0.25)
	local server, sent, k, sum = M.new(seed * 131), 0, 1, 0
	while sent < 100000 do
		sent = math.min(100000, sent + 1500)
		local part = {}
		while moves[k] and moves[k][1] <= sent do table.insert(part, moves[k]) k += 1 end
		local b = M.pack(sent, part)
		if not M.valid(b) then bad += 1 print("FAIL посылка не прошла проверку") end
		sum += M.replay(server, b, 101) or -1e9
	end
	local frames, i = M.new(seed * 131), 1
	for f = 1, 100 * 60 do
		local t = f / 60
		while moves[i] and moves[i][1] / 1000 <= t do M.move(frames, moves[i][1] / 1000, moves[i][2], {}) i += 1 end
		M.step(frames, t, {})
	end
	if math.abs(sum - whole.gain) > 1e-6 or math.abs(frames.gain - whole.gain) > 1e-6 then bad += 1 print("FAIL счёт разошёлся", seed, sum, whole.gain, frames.gain) end
end
print("ok   кадры и посылки считают одинаково")
-- Враньё
local p = M.new(5)
check(M.replay(p, M.pack(9000, {}), 5) == nil, "время не обгоняет часы сервера")
check(M.replay(p, M.pack(4000, {}), 5) ~= nil, "честная посылка проходит")
check(M.replay(p, M.pack(3000, { { 2500, 1 } }), 9) == 0 and p.t == 4 and p.lane == 2, "та же посылка второй раз ничего не меняет")
check(M.replay(p, M.pack(5000, { { 3500, 1 } }), 9) == nil, "нажатие из прошлого не принимается")
check(M.replay(p, M.pack(5000, { { 5500, 1 } }), 9) == nil, "нажатие из будущего не принимается")
check(M.replay(p, M.pack(5000, { { 4500, 7 } }), 9) == nil, "такого нажатия нет")
check(not M.valid(buffer.create(7)) and not M.valid(buffer.create(3)) and not M.valid(buffer.create(4 + 5 * 61)) and not M.valid("x"), "кривая посылка не проходит")
do
	local q = M.new(5)
	local spam = {}
	for i = 1, 60 do table.insert(spam, { 1000 + i * 10, if i % 2 == 0 then 1 else -1 }) end
	M.replay(q, M.pack(2000, spam), 3)
	check(q.gain == 0 and q.t == 2, "дребезг рядов ничего не даёт")
end
print(if bad == 0 then "ИТОГ: всё хорошо" else "ИТОГ: ошибок " .. bad)
