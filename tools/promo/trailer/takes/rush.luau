-- Рывок: сани набирают ход и пробивают ряд препятствий насквозь, йети отстаёт, но не сворачивает.
setup(HERO, "sled_husky")
RunView.begin(false, 1, State.data.stats)
roll(2.6)
hold.lead, hold.v = 26, 105
local item
for i = 9, 24 do for _, it in Sim.chunk(s, i) do if it.kind == "block" and math.abs(it.x) < 9 and it.d > 1900 and not item then item = it end end end
hold.x = item.x
place(1, item.d - 420)
wipe(item.d - 500, item.d - 20) wipe(item.d + 60, item.d + 400)
s.energy = 0
while s.d < item.d + 230 do
	local on = s.d > item.d - 95
	steady() bare()
	if on then
		if s.nitro <= 0 then s.energy = 1 press.nitro = true end
		hold.v = math.min(190, hold.v + 190 / HZ) hold.lead = math.min(52, hold.lead + 22 / HZ)
	end
	step(1 / HZ, s.d > item.d - 170)
end
return tapeOut()
