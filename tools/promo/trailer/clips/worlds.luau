-- Миры и их хранители: камера едет перед упряжкой и смотрит назад, звери бегут на зрителя.
setup({ "sun_lion:normal:900", "storm_wolf:normal:900" }, "sled_candy", 1e7)
RunView.begin(false, 5, State.data.stats)
roll(2.6)
s.stats.cruise = 185
-- мир, место, отрыв хранителя, сторона камеры, вынос камеры, её высота, угол
for _, w in { { 3, 8300, 34, -1, 70, 9, 50 }, { 4, 11300, 30, 1, 78, 3.4, 46 }, { 5, 16300, 34, -1, 74, 6, 50 }, { 7, 26600, 30, 1, 76, 5, 50 }, { 8, 32600, 36, -1, 82, 8, 48 } } do
	s.zone, s.d, s.v, s.lead, s.x, s.ghost, s.wildNext = w[1], w[2], 185, w[3], 0, 0, 999
	mod("Guard").side = w[4] -- хранитель бежит с той же стороны, где камера: упряжка его не закрывает
	mod("Guard").spawn(w[1], 1) mod("Guard").chase(4, s, false)
	World.zone(w[1])
	cut("w" .. w[1])
	for i = 1, 46 do
		bare() TV.open(s.d - 60, s.d + 400, s.taken)
		frame(1 / FPS) s.lead = w[3]
		look(w[5] - i * 0.25, w[4] * 15, w[6], -8, w[4] * -3, 11, w[7])
		if i > 14 then snap() end
	end
end
return tapeOut()
