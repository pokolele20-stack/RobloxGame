-- Движение гонки вдвоём. ARG: мой мир, мир соперника и часть цифрами, 131 это миры 1 и 3, часть 1.
-- Части: 1 выезд и старт, 2 езда, соперник отстаёт, 3 меня поймали, я смотрю второго до его победы, 4 награждение, 5 поймали соперника, моя победа и повтор поимки.
-- Затемнение настоящей длины, его доля лежит в кадре полем z. render.mjs duel131 1 640
local mineW, hisW, part = ARG // 100, ARG // 10 % 10, ARG % 10
--DUO
local EVERY = 3
local n = 0
do local old = _G.Mark _G.Mark = function(f, ids) old(f, ids) f.z = math.floor(dark * 100) / 100 end end
local function rec() n += 1 if n % EVERY == 0 then snap() task.wait() end end -- пауза: без неё облако обрывает долгую запись
local SEED = 777
begin(SEED)
if part == 1 then each = rec run(Rules.LEAD_IN + 1.6)
elseif part == 2 then
	run(Rules.LEAD_IN + 1) task.wait() slipHis = 3
	each = rec run(15)
elseif part == 3 then
	run(Rules.LEAD_IN + 9) myDead, slowFade = true, true
	while not mySim.caught and mySim.lead > 30 do tick() end
	each = rec while not mySim.caught do tick() end run(3.6)
	each = nil while not settled() do tick() end
	each = rec finish() run(3)
elseif part == 5 then
	run(Rules.LEAD_IN + 9) hisDead, slowFade = true, true
	while not his.caught do tick() end
	run(0.3)
	while not settled() do tick() end
	each = rec finish() run(6)
else
	run(Rules.LEAD_IN + 3) mySim.t, his.t = 59.9, 59.9
	each = rec run(1.2)
	DuelView.finish({ result = "won", mine = 7421, his = 7388, coins = 200, cup = true, wins = 5, paid = true, real = true, left = false })
	run(8)
end
return tapeOut()
