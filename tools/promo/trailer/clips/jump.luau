-- Прыжки сбоку: ARG мир. Сани едут прямо на каждое препятствие мира по очереди (стена, катящееся, особое, пропасть), камера спереди сверху или сбоку (+10), втрое медленнее.
-- Упряжка: крупный, средний и маленький, чтобы были видны и прыжок, и опора на верх.
local Sim, Track, PartyM, Zones2 = require(Shared.Sim), require(Shared.Track), mod("Party"), require(Shared.Zones)
local SIDE = ARG > 10 -- 11…18: сбоку, 1…8: спереди сверху
ARG %= 10
local new = PartyM.new
PartyM.new = function(_, sled) return new(PartyM.parse("snow_markhor:normal:9,sun_lion:normal:9,frost_mammoth:normal:9,frost_jerboa:normal:1,leaf_pangolin:normal:1"), sled) end
setup({ "storm_wolf:normal:300" }, "sled_husky", 1e6)
RunView.begin(false, 5, State.data.stats)
roll(2.6)
local from = Zones2.list[ARG].start
s.stats.cruise = 110
local seen = {}
local function go(item, x)
	s.zone, s.d, s.v, s.lead, s.ghost, s.x, s.y, s.air, s.stats.cruise = ARG, item.d - 130, 110, 200, 1e9, x, 0, false, 110
	cut(item.kind)
	for _ = 1, 400 do
		if s.d > item.d + 45 then break end
		s.lead, s.x, s.vx, s.v, s.ghost = 200, x, 0, 110, 1e9
		local close = s.d > item.d - 85
		frame(if close then 1 / FPS / 3 else 1 / FPS)
		if SIDE then look(30, 40, 11, 30, 0, 9, 78) else look(88, 24, 30, 20, 0, 4, 52) end
		if close then snap() end
	end
end
for i = from // Track.CHUNK + 1, from // Track.CHUNK + 14 do
	for _, item in Sim.chunk(s, i) do
		if not seen[item.kind] and (item.kind == "block" or item.kind == "roller" or item.kind == "gap" or item.kind == "drop" or item.kind == "swing" or item.kind == "pulse" or item.kind == "bounce") then
			seen[item.kind] = true
			go(item, math.clamp(item.x, -12, 12))
		end
	end
end
return tapeOut()
