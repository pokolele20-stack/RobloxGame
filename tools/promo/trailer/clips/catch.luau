-- Бросок йети: прыжок, удар лапой по саням и рёв в лицо.
setup({ "sun_lion:normal:300", "storm_wolf:normal:300" }, "sled_husky")
RunView.begin(false, 5, State.data.stats)
roll(2.6)
s.d, s.v, s.lead, s.wildNext = 900, 120, 26, 999
roll(0.5)
local n = 0
while n < 140 do
	if not s.caught then s.lead, s.ghost, s.slow = 0.001, 0, 0.8 end
	TV.open(s.d - 60, s.d + 300, s.taken) bare()
	frame(1 / FPS)
	if s.caught then
		n += 1
		local up = math.clamp(math.min(n - 4, 30 - n) / 9, 0, 1) up = up * up * (3 - 2 * up) -- камера провожает прыжок вверх и падает вместе с лапой
		look(36, 20 - 0.03 * math.max(0, n - 30), 3, 4, -4, 14 + 6 * up, 62)
		snap()
	end
end
return tapeOut()
