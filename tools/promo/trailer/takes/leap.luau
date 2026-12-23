-- Прыжок через препятствие: сначала упряжка, через полсекунды то же препятствие сносит йети. Бежит он прямо за санями, никуда не сворачивая.
setup(HERO, "sled_husky")
RunView.begin(false, 1, State.data.stats)
roll(2.6)
hold.lead, hold.v = 40, 100
local item
for i = 4, 14 do for _, it in Sim.chunk(s, i) do if it.kind == "block" and math.abs(it.x) < 9 and not item then item = it end end end
hold.x = item.x
GuardT.ASIDE = 7
place(1, item.d - 330)
wipe(item.d - 400, item.d - 20) wipe(item.d + 20, item.d + 300)
local jumped = false
while s.d < item.d + 110 do
	steady() bare()
	if not jumped and s.d > item.d - 21 then jumped = true press.jump = true end
	step(1 / HZ, s.d > item.d - 110)
end
return tapeOut()
