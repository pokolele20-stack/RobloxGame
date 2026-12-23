-- Приручение дикого зверя.
local Track = require(Shared.Track)
setup({ "storm_wolf:normal:300", "sun_lion:normal:300" }, "sled_husky")
RunView.begin(false, 5, State.data.stats)
roll(2.6)
local w for i, x in Track.wildOf(5) do if x.pet ~= "" and x.zone >= 2 and not w then w = x s.wildNext = i end end
s.d, s.lead, s.v = w.d - 120, 150, 130
s.stats.cruise = 130
World.zone(w.zone) s.zone = w.zone
local n = 0
roll(1.2)
while n < 150 do frame(1 / FPS) local u = n / 150 look(48 - 12 * u, 17 - 5 * u, 6 + 2 * u, 0, -1, 7, 56) snap() n += 1 s.lead = 140 if #s.got > 0 and n > 100 then break end end
return tapeOut()
