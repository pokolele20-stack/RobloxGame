-- Тренировка вдвоём: расписание табличек и сколько уровней даёт один заход. python3 tools/test/bundle.py tools/test/drill.luau, затем luau out/test.luau
local Rules, PetData = require("Drill"), require("PetData")
local least, most, bad = math.huge, 0, 0
for seed = 1, 3000 do
	local list = Rules.boards(seed)
	least, most = math.min(least, #list), math.max(most, #list)
	for i, b in list do
		if i > 1 and b.at < list[i - 1].at + list[i - 1].stay then bad += 1 end
		if b.at + b.stay > Rules.TIME then bad += 1 end
		for _, h in Rules.HELP do if b.side == 1 and b.at < h.at + h.stay and b.at + b.stay > h.at then bad += 1 end end
	end
end
print(string.format("табличек за заход %d–%d, накладок %d", least, most, bad))
-- rate: рывков в секунду, aim: доля пойманных табличек
local function session(x, rate, aim, seed)
	local streak, sum = 0, math.min(rate, Rules.RATE) * Rules.TIME
	for i in Rules.boards(seed) do
		if math.random() < aim then sum += Rules.mult(streak) streak += 1 else streak = 0 end
	end
	local at = 0
	while at < sum do x += Rules.xp(PetData.level(x)) at += 1 end
	return x, sum
end
for _, who in { { "малыш", 1.6, 0.35 }, { "обычный", 2.4, 0.65 }, { "мастер", 3, 1 } } do
	local x, n, meters, row = 0, 0, 0, {}
	while PetData.level(x) < PetData.MAX_LEVEL do
		local m
		x, m = session(x, who[2], who[3], n + 1)
		n += 1 meters += m
		if n <= 6 then table.insert(row, PetData.level(x)) end
	end
	print(string.format("%-8s до 20 уровня заходов %d, в среднем %.0f м за заход, уровни после первых шести: %s", who[1], n, meters / n, table.concat(row, " ")))
end
for _, level in { 1, 5, 10, 15, 19 } do
	local x = PetData.levelXp(level)
	print(string.format("уровень %d: ×50 до %d, ×100 до %d", level, PetData.level(x + Rules.helpXp(level, 50) + 1e-3), PetData.level(x + Rules.helpXp(level, 100) + 1e-3)))
end
