-- Соперник на экране при хорошей и плохой сети: не прыгает, не пятится и приезжает туда же. python3 tools/test/bundle.py tools/test/duelghost.luau && ~/lt/luau out/test.luau
local Rules, Sim, Tape, Ghost = require("Duel"), require("Sim"), require("Tape"), require("DuelGhost")
local fails = 0
local function check(name, ok, extra) if not ok then fails += 1 end print((if ok then "ok   " else "FAIL ") .. name .. (if extra then " | " .. tostring(extra) else "")) end

-- Настоящий соперник: едет, уворачивается, иногда врезается. Куски с временем отправки.
local function ride(seed, fps)
	local s, reel, out, t = Rules.new(seed, 3), Tape.new(), {}, 0
	while not s.done and not s.caught do
		t += 1 / fps
		local want, best = s.x, nil
		for i = math.floor(s.d / 200), math.floor((s.d + 120) / 200) do for _, it in Sim.chunk(s, i) do
			if (it.kind == "block" or it.kind == "roller") and it.d > s.d + 3 and it.d < s.d + 110 and (not best or it.d < best.d) then best = it end
		end end
		if best and best.id % 7 ~= 0 then local top = -1e9 for x = -22, 22, 4 do local open = 11
			for _, it in Sim.chunk(s, math.floor(best.d / 200)) do if (it.kind == "block" or it.kind == "roller") and math.abs(it.d - best.d) < 7 then open = math.min(open, math.abs(Sim.itemX(it, s.t) - x)) end end
			if open * 10 - math.abs(x - s.x) > top then want, top = x, open * 10 - math.abs(x - s.x) end end end
		local dt, input = Tape.write(reel, 1 / fps, 1 / fps, { steer = math.clamp((want - s.x) / 4, -1, 1), jump = false, nitro = s.energy > 0.9 })
		Tape.ride(s, dt, input)
		if reel.age >= Rules.PIECE or s.done or s.caught then local part, b = Tape.cut(reel, s) table.insert(out, { t, part, b }) end
	end
	return s, out
end

local NETS = {
	["ровная сеть 120 мс"] = { 0.12, 0.02, 0, 60 }, ["мобильная 250 мс с разбросом"] = { 0.25, 0.12, 0, 60 },
	["телефон соперника 25 к/с"] = { 0.15, 0.05, 0, 25 }, ["обрывы по секунде"] = { 0.15, 0.05, 1, 60 },
}
for name, net in NETS do
	local worst, back, jerk, drift, seconds = 0, 0, 0, 0, 0
	local lost = 0
	local skew, frames = 0, 0 -- на сколько в среднем он нарисован впереди своей ленты: полоса покажет это как отрыв
	for seed = 1, 12 do
		local real, parts = ride(seed * 91, net[4])
		local g = Ghost.new(seed * 91, 3)
		local rand, line, last = Sim.chunk and require("Track").rng(seed), {}, 0
		for i, p in parts do
			local at = p[1] + net[1] + rand() * net[2]
			if net[3] > 0 and p[1] % 12 > 8 and p[1] % 12 < 8 + net[3] then at = p[1] - p[1] % 12 + 8 + net[3] + net[1] end
			last = math.max(last, at) line[i] = last -- порядок сеть хранит
		end
		local clock, n, was, speed = 0, 1, g.d, nil
		local crash = 0
		while not g.ended and clock < 75 do
			clock += 1 / 60
			while line[n] and line[n] <= clock do Ghost.push(g, parts[n][2], parts[n][3]) n += 1 end
			local hit = false
			Ghost.step(g, 1 / 60, clock, function(_, events) for _, e in events do if e.kind == "crash" or e.kind == "nitro" or e.kind == "boost" then hit = true end end end)
			crash = if hit then 0.4 else crash - 1 / 60
			local v = (g.d - was) * 60
			back = math.min(back, v) worst = math.max(worst, v)
			if speed and crash < 0 and clock > 0.5 and not g.ended then jerk = math.max(jerk, math.abs(v - speed)) end
			speed, was = v, g.d
			if g.dry == 0 and clock > 4 then drift = math.max(drift, math.abs(g.d - g.now.d))
				local a, b = g.was, g.now
				if b.t > a.t then skew += g.d - (a.d + (b.d - a.d) * math.clamp((g.play - a.t) / (b.t - a.t), 0, 1)) frames += 1 end
			end
		end
		if not g.ended or math.abs(g.s.d - real.d) > 1e-6 then lost += 1 end
		seconds = math.max(seconds, g.delay)
	end
	check(name .. ": приезжает туда же", lost == 0, lost)
	check(name .. ": полоса не врёт", math.abs(skew / frames) < 1, string.format("%.2f studs", skew / frames))
	check(name .. ": назад не едет", back >= 0, back)
	check(name .. ": быстрее настоящего не летает", worst < 330, math.floor(worst))
	check(name .. ": скорость меняется плавно", jerk <= 15.01, string.format("%.1f studs/с за кадр, расхождение с лентой %.1f studs, запас %.2f с", jerk, drift, seconds))
end
if fails > 0 then error(`провалов: {fails}`) end
print("всё хорошо")
