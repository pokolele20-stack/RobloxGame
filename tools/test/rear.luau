-- Сколько даёт друг на заднем месте: один и тот же каюр едет один, с новичком и с метким. Доля пути против езды в одиночку.
local Balance, Sim, Foe, Pilot = require("Balance"), require("Sim"), require("Foe"), require("Pilot")
-- { пауза между бросками, доля в мишень, доля в тело, отбивает глыбу, бросок остановит за столько мишеней }
local WHO = { { "никого" }, { "балласт", 9e9, 0, 0, 0 }, { "новичок", 1.1, 0.25, 0.4, 0.4 }, { "обычный", 0.95, 0.45, 0.35, 0.7 }, { "меткий", 0.8, 0.8, 0.15, 0.95 } }
local N = 14
for _, case in { { 1, 400 }, { 1, 20000 }, { 3, 20000 }, { 3, 1e9 }, { 6, 1e9 } } do
	local line, base = "мир " .. case[1] .. " скорость " .. case[2], 0
	for k, who in WHO do
		local sum, won, lost, reels = 0, 0, 0, 0
		for seed = 1, N do
			math.randomseed(seed)
			local s = Sim.new(seed, Balance.runStats(case[2], { runners = 8, magnet = 3, nitro = 4 }, Balance.sleds.sled_husky), false, nil, case[1])
			if k > 1 then Foe.begin(s) end
			local next, memory, bat = 0, {}, nil
			while s.t < 900 and not s.caught and not s.done do
				local help = nil
				local f = s.foe
				if k > 1 then
					if f and not f.rush then
						if bat ~= f.id and f.t > Foe.HIT and Foe.open(f) then bat = f.id if math.random() < who[5] then help = if math.random() < 0.3 then Foe.FACE else Foe.SIDE end end
						next = s.t + 0.5
					elseif s.t > next then
						next = s.t + who[2]
						local r = math.random()
						help = if r < who[3] then 2 elseif r < who[3] + who[4] then 1 else nil
					end
				end
				local x, jump, duck = Pilot.read(s, memory, 0.82)
				for _, e in Sim.step(s, 1 / 30, { steer = Sim.toward(s, x), jump = jump, duck = duck, nitro = s.energy >= 1, help = help }) or {} do
					if e.kind == "rush_win" then won += 1 elseif e.kind == "rush_lost" then lost += 1 elseif e.kind == "reel" then reels += 1 end
				end
			end
			sum += s.d - Balance.startAt(case[1])
		end
		if k == 1 then base = sum end
		line ..= string.format("  | %s %d%% (бросков %.1f/%.1f, сбил %.1f)", who[1], sum / base * 100, won / N, (won + lost) / N, reels / N)
	end
	print(line)
end
