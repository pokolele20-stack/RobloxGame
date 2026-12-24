-- Забеги для «Don't lose him»: лес, дикий олень впереди саней. wild:a олень и бревно, wild:b из тумана выходит хранитель, wild:c олень бежит у борта, хранитель догоняет, wild:e олень уже в упряжке.
-- Оленя, круг и туман ставит сцена (wild.mjs), здесь только бег по настоящей дороге.
_G.Near = 1500
local TEAM = { "snow_markhor:normal:900" }
if ARG == "e" then TEAM = { "snow_markhor:normal:900", "spirit_stag:normal:1700" } end
setup(TEAM, "sled_husky")
RunView.begin(false, 1, State.data.stats)
roll(2.6)
local START = ({ a = 5900, b = 6700, c = 7500, e = 8300 })[ARG]
hold.v, hold.lead, hold.side = 60, 130, 1
-- зверь идёт по своему пути: { секунда, поперёк, впереди саней }
local WAY = {
	a = { { -4, 40, 40 }, { 0, 34, 30 }, { 0.9, 6, 26 }, { 1.7, -9, 24 }, { 2.7, 8, 22 }, { 3.7, -8, 20 }, { 4.7, 6, 18 }, { 5.35, 11, 19 }, { 6.0, 3, 26 }, { 7.0, 8, 60 }, { 8.2, 26, 150 }, { 9.5, 60, 260 } },
	b = { { -4, 6, 24 }, { 0, -6, 20 }, { 1.0, 7, 18 }, { 2.0, -7, 16 }, { 3.0, 3, 14 }, { 3.7, -2, 15 }, { 4.3, -14, 26 }, { 5.0, -40, 60 }, { 6, -90, 120 }, { 8, -160, 200 } },
	c = { { -4, 14, 10 }, { 0, 12, 2 }, { 1.3, 9.6, -18 }, { 2.3, 7.9, -29 }, { 9, 7.7, -29 } },
	e = {},
}
local HIM = { -- за кем едут сани
	a = { { 0, 9 }, { 1.2, 7 }, { 2.1, -7 }, { 3.1, 6 }, { 4.1, -6 }, { 5.0, 2 }, { 5.6, 0 }, { 9, 0 } },
	b = { { 0, 4 }, { 0.5, -5 }, { 1.4, 6 }, { 2.4, -5 }, { 3.2, 1 }, { 3.7, 2 }, { 4.5, 7 }, { 9, 5 } },
	c = { { 0, 0 }, { 9, 0 } }, e = { { 0, 0 }, { 9, 0 } },
}
local function along(k, t, i)
	if t <= k[1][1] then return k[1][i] end
	for n = 2, #k do
		if t < k[n][1] then
			local a, b = k[n - 1], k[n]
			local z, w, h = k[n - 2] or a, k[n + 1] or b, b[1] - a[1]
			local m0, m1 = (b[i] - z[i]) / math.max(b[1] - z[1], 0.01), (w[i] - a[i]) / math.max(w[1] - a[1], 0.01)
			local u = (t - a[1]) / h
			return (1 + 2 * u) * (1 - u) ^ 2 * a[i] + u * (1 - u) ^ 2 * h * m0 + u * u * (3 - 2 * u) * b[i] + u * u * (u - 1) * h * m1
		end
	end
	return k[#k][i]
end
local clock = -3.5
local way = WAY[ARG]
local met = false
Sim.chase = function(q, _, events) -- в игре зверь петляет сам, здесь его ведёт сценарий
	if #way == 0 or clock < -3.4 then return end
	if not met then
		met = true
		q.wild = { zone = 2, pet = "spirit_stag", x = 0, gap = 90, meter = 0, t = 0, phase = 0, rarity = 4 }
		table.insert(events, { kind = "wild", value = 2 })
	end
	if q.wild then q.wild.x, q.wild.gap, q.wild.meter = along(way, clock, 2), along(way, clock, 3), 0 end
end
place(2, START)
wipe(START - 300, START + 1200)
GuardT.spawn(2, 1, 40, true)
GuardT.ASIDE = if ARG == "c" then 15 else 24
local function each()
	clock += 1 / HZ
	hold.x = along(HIM[ARG], clock, 2)
	if ARG == "b" then hold.lead = 130 - 116 * math.clamp((clock - 2.4) / 1.3, 0, 1) ^ 0.8 + 60 * math.clamp((clock - 4.8) / 2, 0, 1) end
	if (ARG == "b" and math.abs(clock - 3.15) < 0.0084) or (ARG == "c" and math.abs(clock - 5.6) < 0.0084) then GuardT.roar(1.3) end
	if ARG == "c" then hold.lead = 120 - 84 * math.clamp((clock - 1.6) / 2.4, 0, 1) - 22 * math.clamp((clock - 4) / 3, 0, 1) end
	if ARG == "a" and clock > 5.9 then hold.v = 60 * math.exp(-(clock - 5.9) * 2.2) end
	bare()
end
run(3.5, HZ, false, each)
print("старт", s.d, s.x, crew.length)
run(({ a = 8.5, b = 6.5, c = 8, e = 6 })[ARG], HZ, true, each)
print("конец", s.d, s.x)
return tapeOut()
