-- Движение гонки вдвоём. ARG: мой мир, мир соперника и часть цифрами, 131 это миры 1 и 3, часть 1.
-- Части: 1 выезд и старт, 2 езда и обгон, 3 меня поймали и я смотрю второго, 4 награждение, 5 поймали соперника. render.mjs duel131 1 640
local mineW, hisW, part = ARG // 100, ARG // 10 % 10, ARG % 10
--DUO
local EVERY = 3
local n = 0
local function rec() n += 1 if n % EVERY == 0 then snap() task.wait() end end -- пауза: без неё облако обрывает долгую запись
local SEED = 777
begin(SEED)
if part == 1 then each = rec run(Rules.LEAD_IN + 1.6)
elseif part == 2 then
	run(Rules.LEAD_IN + 1) task.wait() slipHis = 3
	each = rec run(15)
elseif part == 3 then
	run(Rules.LEAD_IN + 4) myDead = true
	while not mySim.caught and mySim.lead > 30 do tick() end
	each = rec while not mySim.caught do tick() end run(5.5)
elseif part == 5 then
	run(Rules.LEAD_IN + 4) hisDead = true
	while not his.caught and his.lead > 24 do tick() end
	each = rec while not his.caught do tick() end run(3.5)
else
	run(Rules.LEAD_IN + 3) mySim.t, his.t = 59.9, 59.9
	each = rec run(1.2)
	DuelView.finish({ result = "won", mine = 7421, his = 7388, coins = 200, cup = true, wins = 5, paid = true, real = true, left = false })
	run(8)
end
return tapeOut()
