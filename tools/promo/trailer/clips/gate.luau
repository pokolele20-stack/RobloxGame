-- Старт: йети перелетает ворота и приземляется за санями, упряжка срывается с места.
setup({ "sun_lion:normal:300", "storm_wolf:normal:300" }, "sled_husky")
Camp.build()
RunView.begin(false, 1, State.data.stats)
s.intro = true -- упряжка сразу бежит
for i = 1, 66 do
	frame(1 / FPS)
	local u, down = i / 60, math.clamp((i - 10) / 18, 0, 1)
	down = down * down * (3 - 2 * down)
	look(54 - 4 * u, -22, 3.6, -20, -1.5, 23 - 8 * down, 50 - 3 * u) -- взгляд падает вместе с йети
	snap()
end
return tapeOut()
