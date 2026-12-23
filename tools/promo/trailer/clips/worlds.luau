-- Миры с большими зверями, по секунде с небольшим на каждый.
setup({ "astral_leviathan:normal:900", "inferno_dragon:normal:900", "void_tarasque:normal:900" }, "sled_candy", 1e7)
RunView.begin(false, 5, State.data.stats)
roll(2.6)
s.stats.cruise = 190
for _, w in { { 3, 7200, 60 }, { 4, 11300, 24 }, { 5, 16300, 30 }, { 6, 21200, 22 }, { 7, 26600, 28 }, { 8, 32600, 20 } } do
	s.zone, s.d, s.v, s.lead, s.x = w[1], w[2], 185, w[3], 0
	s.ghost = 0
	mod("Guard").spawn(w[1], 1) mod("Guard").chase(4, s, false)
	World.zone(w[1])
	cut("w" .. w[1])
	for i = 1, 50 do frame(1 / FPS) s.lead = w[3] if i > 12 then snap() end end
end
return tapeOut()
