-- Старт: упряжка стоит запряжённая, йети перелетает ворота, звери срываются с места. Вбок йети уходит плавной дугой почти три секунды.
setup(HERO, "sled_husky")
Camp.build()
RunView.begin(false, 1, State.data.stats)
for _ = 1, 40 do World.update(0.1) end
hold.lead, hold.v = 24, 20
local t = 0
for _ = 1, math.floor(5.2 * HZ) do
	t += 1 / HZ
	local go = math.clamp((t - 2.3) / 1.1, 0, 1)
	hold.v = 20 + 90 * go * go * (3 - 2 * go)
	hold.lead = 24 + 10 * math.clamp((t - 2.3) / 1.4, 0, 1)
	local u = math.clamp((t - 2) / 2.8, 0, 1)
	GuardT.ASIDE = 1.2 + 30 * u * u * (3 - 2 * u)
	steady() bare()
	step(1 / HZ, true)
end
return tapeOut()
