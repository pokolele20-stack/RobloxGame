-- Прыжки зверей: сани мечутся по трассе на разной скорости. Высота меняется плавно, полёт не короче 0,45 с, перед ним присед.
local Track, Sim, Balance, Leap = require("Track"), require("Sim"), require("Balance"), require("Leap")
local worst, short, early, hops, quick = 0, 1e9, 1e9, 0, 0
for seed = 1, 24 do
	local rand = Track.rng(seed * 977)
	local v = 60 + (seed % 6) * 55
	local s = { vx = 0, v = v, t = 0, seed = seed * 31 + 7, taken = {}, intro = false, done = {}, chunks = {} }
	s.v = v
	local dt = 1 / (30 + (seed % 4) * 30)
	local x, vx, want = 0, 0, 0
	local pets = { { 24, -5 }, { 24, 5 }, { 40, -5 }, { 40, 5 } }
	local state = {}
	for i in pets do state[i] = { hop = Leap.new(), up = 0, air = 0, crouch = 0 } end
	local d = 0
	while d < 9000 do
		s.t += dt
		if rand() < dt * 2.5 then want = (rand() - 0.5) * 42 end
		s.vx = math.clamp((want - x) * 6, -60, 60)
		x += s.vx * dt
		d += v * dt
		for i, p in pets do
			local st = state[i]
			local up, crouch = Leap.at(st.hop, s, d + p[1], x + p[2], 3, true)
			worst = math.max(worst, math.abs(up - st.up) / dt)
			if up > 0 and st.up == 0 then hops += 1 st.air = 0 early = math.min(early, st.crouch) if st.crouch < 0.3 then quick += 1 end end
			if up > 0 then st.air += dt elseif st.up > 0 then short = math.min(short, st.air) end
			st.up, st.crouch = up, crouch
		end
	end
end
print(`прыжков {hops}, самый короткий полёт {string.format("%.2f", short)} с, наибольшая скорость подъёма {worst // 1} studs/с, без приседа {quick}`)
assert(short > 0.45, "короткий полёт")
assert(quick < hops * 0.02, "прыжки без приседа")
