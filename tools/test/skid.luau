-- Крутой поворот по кадрам: сани, камера и ватрушка на верёвке при 30 и 60 кадрах. Числа и пределы: docs/road.md.
local Track, Sim, Balance, Fork, Skid = require("Track"), require("Sim"), require("Balance"), require("Fork"), require("Skid")
Fork.SHARP = true
local bad = 0
local function check(ok, what) if not ok then bad += 1 if bad < 25 then print("ПЛОХО", what) end end end
local deg = 180 / math.pi
-- Точка дороги в мире (z вперёд) и куда она смотрит.
local function road(t, d)
	if d <= t.from then local p = t.way[1] return p.x + (d - t.from) * math.sin(p.h), p.z + (d - t.from) * math.cos(p.h), p.h end
	local n = #t.way
	if d >= t.to then local p = t.way[n] return p.x + (d - t.to) * math.sin(p.h), p.z + (d - t.to) * math.cos(p.h), p.h end
	local at = (d - t.from) / (t.to - t.from) * (n - 1)
	local i = math.min(n - 1, math.floor(at) + 1)
	local p, q, u = t.way[i], t.way[i + 1], at - i + 1
	return p.x + (q.x - p.x) * u, p.z + (q.z - p.z) * u, p.h + (q.h - p.h) * u
end
local function frame(t, d, x) local a, b, h = road(t, d) return a + x * math.cos(h), b - x * math.sin(h), h end
local function steep(t, d) return if d > t.from and d < t.to then Fork.steep(t, d) else 0 end
local function wrap(a) return (a + math.pi) % (2 * math.pi) - math.pi end

-- Одна поездка: сани считает Sim шагом 1/60, картинку раз в skip шагов.
local function ride(seed, t, how, skip, talk)
	local pace = Balance.paceAt(t.from)
	local s = Sim.new(seed, { cruise = pace, force = pace * 2, nitro = 2, magnet = 4, shields = 0, train = 1 }, false, { 1, 2, 3, 4, 5, 6, 7, 8 }, t.zone, nil, true)
	s.d, s.v, s.lead, s.giantNext, s.wildNext, s.zone = t.from - pace * 1.6, pace, 60, 0, 99, t.zone
	local dt = skip / 60
	local sled, r, done, k, tilt = Skid.sled(), nil, {}, 0, { x = 0, v = 0 }
	local out = { gamma = 0, rate = 0, acc = 0, jerk = 0, stretch = 0, cam = 0, camAcc = 0, yaw = 0, yawAcc = 0, edge = 0, path = {}, slack = 0 }
	local was = {}
	local hx, hz
	while s.d < t.to + pace * 2 do
		k += 1
		local w, input = s.drift, { steer = 0, jump = false, nitro = false }
		if w and how == "ok" and not done[w.at] and s.d > w.at + s.v * 0.05 then input.steer, done[w.at] = w.side, true end
		for _, e in Sim.step(s, 1 / 60, input) do if e.kind == "scrape" then out.hit = k end end
		s.lead = 60 if s.d > t.to or s.d < t.from - 60 then s.ghost = 9 elseif s.d < t.from then s.ghost = 0 end -- чурбаны на подъезде и после не считаем: здесь только дуга
		if k % skip ~= 0 then continue end
		local amp = if not s.drift then nil elseif s.drift.out then -0.35 elseif s.drift.ok and not s.drift.free then 1 else 0.6
		sled.want = amp or (if steep(t, s.d) == 0 then 0.6 else sled.want or 0.6)
		local slide = Skid.step(sled, steep(t, s.d + s.v * Skid.AHEAD), sled.want, dt)
		Skid.chase(tilt, s.vx / 52 * 0.6, 14, dt)
		-- Крюк: сани повёрнуты вокруг носа.
		local x = s.x - Skid.SLIP * slide
		local cx, cz, h = frame(t, s.d, x)
		local yaw = h + Skid.YAW * slide + 0.33 * tilt.x
		local nx, nz = cx + 5 * math.sin(h), cz + 5 * math.cos(h)
		local ax, az = nx - 11.5 * math.sin(yaw), nz - 11.5 * math.cos(yaw)
		if not r then r = { x = ax - Skid.LONG * math.sin(h), z = az - Skid.LONG * math.cos(h), vx = s.v * math.sin(h), vz = s.v * math.cos(h) } hx, hz = ax, az end
		local n = Skid.count(dt)
		local hvx, hvz = (ax - hx) / dt, (az - hz) / dt
		local ox, oz = r.vx, r.vz
		for i = 1, n do
			local u, step = (i - 1) / n, dt / n
			local fx, fz = Skid.pull(r, hx + (ax - hx) * u, hz + (az - hz) * u, hvx, hvz)
			r.vx += fx * step r.vz += fz * step r.x += r.vx * step r.z += r.vz * step
		end
		hx, hz = ax, az
		local far = math.sqrt((ax - r.x) ^ 2 + (az - r.z) ^ 2)
		local rope = math.atan2(ax - r.x, az - r.z)
		local course = math.atan2(hvx, hvz) -- ход саней
		local gamma = wrap(rope - h) * deg -- плюс: ватрушка слева от хода
		local acc = { (r.vx - ox) / dt, (r.vz - oz) / dt }
		local ex, ez = frame(t, s.d - 53, 0) local lx, lz = frame(t, s.d + 45, 0)
		local cam = math.atan2(lx - ex, lz - ez)
		if was.rope and k > 40 and not (out.hit and k > out.hit) then
			local rate, camV, yawV = wrap(rope - h - was.rope) * deg / dt, wrap(cam - was.cam) * deg / dt, wrap(yaw - was.yaw) * deg / dt
			out.gamma = math.max(out.gamma, math.abs(gamma)) out.rate = math.max(out.rate, math.abs(rate))
			out.acc = math.max(out.acc, math.sqrt(acc[1] ^ 2 + acc[2] ^ 2)) out.stretch = math.max(out.stretch, far / Skid.LONG - 1)
			if far < Skid.LONG then out.slack += dt end
			if was.acc and talk then local j = math.sqrt((acc[1] - was.acc[1]) ^ 2 + (acc[2] - was.acc[2]) ^ 2) if j > 8 then print('рывок', math.round(j), (s.d - t.from) / pace, 'v', s.v, 'буст', s.boost) end end
			if was.acc then out.jerk = math.max(out.jerk, math.sqrt((acc[1] - was.acc[1]) ^ 2 + (acc[2] - was.acc[2]) ^ 2) / dt) end
			out.cam, out.yaw = math.max(out.cam, math.abs(camV)), math.max(out.yaw, math.abs(yawV))
			if was.camV then out.camAcc, out.yawAcc = math.max(out.camAcc, math.abs(camV - was.camV) / dt), math.max(out.yawAcc, math.abs(yawV - was.yawV) / dt) end
			was.camV, was.yawV = camV, yawV
			-- Как далеко ватрушка от середины дороги
			local best = 1e9
			for i = 1, #t.way do best = math.min(best, (t.way[i].x - r.x) ^ 2 + (t.way[i].z - r.z) ^ 2) end
			if s.d - 21 > t.from and s.d - 21 < t.to then out.edge = math.max(out.edge, math.sqrt(best)) end
			table.insert(out.path, { s.t, gamma, r.x, r.z })
			if talk and k % (6 * talk) == 0 then
				print(string.format("%.1f с  круто %5.2f  x саней %5.1f  задок %5.1f  крен %5.1f  верёвка %5.1f гр, %5.0f гр/с  растянута %4.1f%%  ускорение %4.0f  камера %5.1f гр/с", (s.d - t.from) / pace, steep(t, s.d), s.x, Skid.YAW * slide * deg, Skid.ROLL * slide * deg, gamma, rate, (far / Skid.LONG - 1) * 100, math.sqrt(acc[1] ^ 2 + acc[2] ^ 2), camV))
			end
		end
		was.acc = acc was.rope, was.cam, was.yaw = rope - h, cam, yaw
		if s.t > 40 then break end
	end
	return out
end
local shown = {}
for _, zone in { 1, 4, 8 } do for k = 1, 40 do
	local hit = nil
	for _, t in Track.turnsOf(k * 7 + 13) do if t.zone == zone and t.from < 98000 then hit = t break end end
	if not hit or shown[zone] == 3 then continue end
	shown[zone] = (shown[zone] or 0) + 1
	for _, how in { "ok", "late" } do
		local a, b = ride(k * 7 + 13, hit, how, 1, if zone == 1 and shown[1] == 1 and how == "ok" then 1 else nil), ride(k * 7 + 13, hit, how, 2)
		if shown[zone] == 1 then for fps, o in { [60] = a, [30] = b } do
			print(string.format("мир %d %s %d к/с: верёвка до %.0f гр, %.0f гр/с, ускорение до %.0f, рывок %.0f, растянута %.1f%%, провисла %.2f с, от середины %.1f; камера %.0f гр/с, %.0f гр/с2; сани %.0f гр/с, %.0f гр/с2", zone, how, fps, o.gamma, o.rate, o.acc, o.jerk, o.stretch * 100, o.slack, o.edge, o.cam, o.camAcc, o.yaw, o.yawAcc))
		end end
		local off = 0
		for i, p in b.path do local q = a.path[2 * i - 1] or p local best = 1e9 for j = math.max(1, 2 * i - 2), math.min(#a.path, 2 * i + 2) do best = math.min(best, math.sqrt((a.path[j][3] - p[3]) ^ 2 + (a.path[j][4] - p[4]) ^ 2)) end off = math.max(off, best) end
		if shown[zone] == 1 then print("  30 и 60 расходятся не больше чем на", math.round(off * 100) / 100) end
		check(a.gamma < 31, `угол верёвки {zone} {how} {a.gamma}`) check(a.rate < 60, `скорость угла {zone} {how} {a.rate}`) check(a.stretch < 0.03 and b.stretch < 0.03, `длина {zone} {how} {a.stretch} {b.stretch}`)
		check(off < 0.6, `частоты расходятся {zone} {how} {off}`)
	end
end end
print(if bad == 0 then "ВСЁ ПРОШЛО" else `плохо: {bad}`)
