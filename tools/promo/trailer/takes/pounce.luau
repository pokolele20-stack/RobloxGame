-- Бросок йети на сани: прыжок сверху и удар лапой.
setup(HERO, "sled_husky")
RunView.begin(false, 1, State.data.stats)
roll(2.6)
hold.lead, hold.v = 30, 120
GuardT.ASIDE = 6
place(1, 1250)
wipe(1100, 1900)
run(1.6, 60, false, bare)
run(0.5, HZ, true, bare)
local n = 0
while n < 1.9 * HZ do
	if not s.caught then s.lead, s.ghost, s.slow = 0.001, 0, 0.8 end
	bare()
	step(1 / HZ, true)
	if s.caught then n += 1 end
end
return tapeOut()
