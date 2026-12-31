-- Стоит ли ехать на дорогу с вопросом: три привычки, слабый и сильный игрок, настоящие заезды.
-- calm: всегда прямо, coin: всегда к монетам, ask: всегда на вопрос, wise: на вопрос только с большим отрывом.
-- RUNS заездов на каждого, FROM первое зерно, MODE и WHO: только эта привычка и этот игрок. Строка СЧЁТ складывается с другими запусками.
local Track, Sim, Balance, Fork, Ask, Zones, Strike, Pilot = require("Track"), require("Sim"), require("Balance"), require("Fork"), require("Ask"), require("Zones"), require("Strike"), require("Pilot")
Fork.ASK = MODE ~= "old"
-- WORLD: в каком мире едут, вопрос стоит только в нём. Слабый только что открыл этот мир, сильный скоро откроет следующий.
local W = WORLD or 1
Fork.WORLDS = { W == 1, W == 2 }
if TUNE then TUNE(Fork, Ask) end
local PEOPLE = {
	weak = { speed = ({ 700, 14000 })[W], skill = 0.6, hop = 0.3, sled = "sled_start", up = {} },
	strong = { speed = ({ 9000, 4e5 })[W], skill = 0.93, hop = 0.95, sled = "sled_crystal", up = { runners = 7, magnet = 3, nitro = 3 } },
}
local p = PEOPLE[WHO]
local stats = Balance.runStats(p.speed, p.up, Balance.sleds[p.sled])
local home = Zones.launch(p.speed, 0)
local out = { n = 0, t = 0, coins = 0, way = 0, lucky = 0, forks = 0, asks = 0, heap = 0, woe = 0, long = 0, crash = 0, part = 0, gain = 0, cut = 0 } -- part и gain: секунды и монеты на самих развилках с вопросом, cut: сколько из них не доехали
local open = 1 while Zones.ready(p.speed) > open do open += 1 end
home = Zones.launch(p.speed, Zones.list[open].start + 1500)
for i = 1, RUNS do
	local seed = (FROM + i) * 7 + 13
	math.randomseed(seed * 3 + 1)
	local luck = Random and nil or (seed * 48271) % 2147483647
	local function roll() luck = (luck * 48271) % 2147483647 return luck / 2147483647 end
	for _ = 1, 5 do roll() end
	local s = Sim.new(seed, stats, false, { 1, 2, 3, 4, 5, 6, 7, 8 }, home, open)
	local seen, target, plan, told = {}, 0, {}, nil
	local cross = nil -- развилка с вопросом, по которой едем: когда въехали и сколько монет было
	local function purse() return Balance.distanceCoins(s.d, s.from) + s.coins * (1 + stats.coins) end
	while not s.done and not s.caught and s.t < 500 do
		local to, jump, duck, idle = Pilot.read(s, seen, p.skill)
		local g = s.giant
		if g and not seen[g] then seen[g] = math.random() < p.skill and 1 or 2 end
		if g and g.t > 0.35 then
			if seen[g] == 1 then local where where, jump, duck = Strike.play(g, s.d, s.x, s.v) target = where or target end
		else target = to end
		local f = Track.forkOver(seed, s.d, s.d + s.v * 1.2)
		if f and s.d < f.at and s.d > f.at - s.v * 1.1 then
			if not plan[f.id] then
				local go = if MODE == "wise" then (if s.lead >= WISE then "ask" else "coin") else MODE
				plan[f.id] = go
				if f.ask then out.forks += 1 end
			end
			local go = plan[f.id]
			if f.ask then target = (if go == "ask" then f.ask elseif go == "coin" then -f.ask else 0) * 18
			elseif f.kind == "rich" and go ~= "calm" then target = -f.open * 18 -- на развилке надвое все трое едут одинаково
			else target = f.open * 18 end
		end
		local q = Track.forkOver(seed, s.d, s.d)
		if cross and (not q or q.id ~= cross.id) then out.part += s.t - cross.t out.gain += purse() - cross.coins cross = nil end
		if q and q.ask and not cross then cross = { id = q.id, t = s.t, coins = purse() } end
		local help = nil
		if s.ask and told ~= s.ask.id then
			told = s.ask.id
			local what = Ask.roll(roll())
			help = Ask.MARK + what
			out.asks += 1
			if what == 1 then out.heap += 1 elseif what == 3 then out.woe += 1 end
			s.pilotHop = math.random() < p.hop
		end
		if s.ask and s.ask.pull then -- малинник: оттаскивает через треть секунды
			s.pilotFelt = (s.pilotFelt or 0) + 1 / 30
			target = s.lane * 18
			if s.pilotFelt > 0.35 and s.pilotHop then target, s.pilotFelt = (s.lane - s.ask.pull) * 18, 0 end
		elseif s.ask and s.ask.zone == 1 and s.ask.what == 3 and s.pilotHop and s.d > s.ask.out + 6 and s.d < s.ask.bed then jump = true end
		for _, e in Sim.step(s, 1 / 30, { steer = Sim.toward(s, target), jump = jump, duck = duck, nitro = s.energy >= 1 and s.lead < 90, help = help }) do
			if e.kind == "crash" then out.crash += 1 end
			if e.kind == "bed" and SPILL then s.coins *= 1 - SPILL end -- проба: в неприятности из саней высыпается доля собранного
		end
	end
	if cross then out.cut += 1 out.part += s.t - cross.t out.gain += purse() - cross.coins end
	for _, id in s.eggs do if Ask.lucky(id) then out.lucky += 1 end end
	out.n += 1 out.t += s.t out.way += Balance.distanceCoins(s.d, s.from) out.coins += s.coins * (1 + stats.coins) out.long += s.d - s.from
end
local line = "СЧЁТ " .. WHO .. " " .. MODE
for _, k in { "n", "t", "coins", "way", "lucky", "forks", "asks", "heap", "woe", "long", "crash", "part", "gain", "cut" } do line ..= string.format(" %s=%.1f", k, out[k]) end
print(line, "из мира", home, "открыто", open)
