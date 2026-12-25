-- Горки: дорога без ступенек, на месте горки только монеты, подъём и полёт длятся сколько задумано, погоня на них не меняется.
local Hills, Track, Sim, Balance = require("Hills"), require("Track"), require("Sim"), require("Balance")
local bad = 0
local function check(name, ok, extra) if not ok then bad += 1 print("FAIL", name, extra) end end
for _, h in Hills.list do
	local was, slope
	local steep = 0
	for d = h.a - 5, h.foot + 5, 0.5 do
		local y = Hills.height(d)
		if was then
			local k = (y - was) / 0.5
			check("ступенька", math.abs(y - was) < 0.7, d)
			if slope then check("излом", math.abs(k - slope) < 0.12, string.format("%d: %.2f -> %.2f", d, slope, k)) end
			slope = k steep = math.max(steep, math.abs(k))
		end
		was = y
	end
	print(string.format("горка %d мир %d: %d..%d, высота %d, круче всего %.0f°", h.id, h.zone, h.a, h.foot, h.high, math.deg(math.atan(steep))))
end
for _, h in Hills.list do
	local x0, x1, y0, y1
	local sharp = 0
	for d = h.from - 20, h.to + 20 do
		local x, y = Track.curve(d, true)
		if x1 then sharp = math.max(sharp, math.abs(x - 2 * x0 + x1), math.abs(y - 2 * y0 + y1)) end
		x1, x0, y1, y0 = x0, x, y0, y
	end
	check("вираж у горки", sharp < 0.03, sharp)
end
for seed = 1, 60 do
	for _, h in Hills.list do
		for i = math.floor(h.from / 200) - 2, math.floor(h.to / 200) do
			for _, it in Track.chunk(seed, i) do
				local long = if it.kind == "gap" then it.move else 0
				if it.kind ~= "coin" then check("на горке лишнее", it.d + long < h.from or it.d > h.to, `{seed} {it.kind} {it.d} {h.from} {h.to}`) end
			end
			local p = Track.piece(seed, i)
			if p then check("большое препятствие на горке", p.to < h.from or p.from > h.to, seed) end
		end
		for _, w in Track.wildOf(seed) do check("дикий зверь на горке", w.pet == "" or w.d > h.to or w.d + Balance.paceAt(w.d) * 8 < h.from, `{seed} {w.zone} {w.d}`) end
		for _, g in Track.giantsOf(seed) do check("великан на горке", g.d > h.to or g.d < h.from, `{seed} {g.d}`) end
	end
end
-- Сани на ходу хранителя: сколько длится и что с отрывом.
for _, h in Hills.list do
	local v = Balance.paceAt(h.a)
	local force = Balance.yetiPace(h.a)
	local s = Sim.new(5, { speed = 0, force = force, cruise = v, shields = 0, magnet = 1, nitro = 1, basket = 9, coins = 1 }, false)
	s.d, s.v, s.lead, s.t, s.from, s.zone = h.from + 1, v, 90, 200, 0, h.zone
	local t = {}
	local jumped = false
	while s.d < h.to do
		local jump = Hills.flying(s.d)
		for _, e in Sim.step(s, 1 / 60, { steer = 0, jump = jump, nitro = false }) do
			t[e.kind] = s.t
			if e.kind == "jump" and Hills.flying(s.d) then jumped = true end
		end
		if s.caught then break end
	end
	check("прыжок в полёте", not jumped)
	print(string.format("горка %d: подъём %.2f с, полёт %.2f с, отрыв 90 -> %.1f", h.id, t.hill_fly - t.hill_up, t.hill_land - t.hill_fly, s.lead))
end
print(if bad == 0 then "ВСЁ ПРОШЛО" else `ошибок {bad}`)
if SIZES then for zone = 1, 8 do local s = Hills.size(zone) print(string.format("%d %d %.1f %d %.2f %d", zone, s.up, s.high, s.fly, s.low, s.down)) end end
