local Walk = require("./walk")
local PETS = require("./pets")
local SCENE = require("./scene")
local A, BB, RAWS = ...
local FROM, TO, LONG = tonumber(A) or 1, tonumber(BB) or 100, 120
local pi = math.pi
local by = { chief = {}, guard = {}, imp = {} }
local body = {}
for _, p in PETS do body[p[1]] = Walk.body(p[3], p[4], p[5], p[6], p[7]) table.insert(by[p[2]], p[1]) end
local SETS = { { "frost_jerboa", "snow_markhor", "moss_shoebill" }, { "lava_babirusa", "storm_wolf", "frost_mammoth" }, { "star_anomalocaris", "astral_leviathan", "void_tarasque" } }
-- вид: hx, hz (nil круг), высота, точка внимания
local KIND = { { 1.2, nil, 1, true }, { 1.8, nil, 1.4, true }, { 3, 0.9, 1.6, true }, { 1.5, nil, 9, false }, { 4, 0.4, 2.6, false }, { 4, 0.6, 6, false }, { 4.4, nil, 8, true }, { 6, 5, 10, true }, { 2, 2, 3, true }, { 3.5, 2.2, 5, true } }
local function item(k, x, z, turn)
	local d, w = KIND[k], turn * pi / 12
	return { k = k, x = x, z = z, hx = d[1], hz = d[2], h = d[3], spot = d[4], c = math.cos(w), s = math.sin(w), turn = turn }
end
local function rad(o) return if o.hz then math.sqrt(o.hx ^ 2 + o.hz ^ 2) else o.hx end
-- Правила места: внутри ограды, не в калитке, не друг в друге.
local function legal(list, o, skip)
	local r = rad(o)
	for i = 0, 7 do local w = i * pi / 4 local x, z = o.x + r * math.cos(w), o.z + r * math.sin(w) if math.abs(x) > 29 or z < 3 or z > 95 then return false end end
	local dx, dz = math.max(0, math.abs(o.x) - 8), math.max(0, 82 - o.z)
	if dx * dx + dz * dz < r * r then return false end
	for _, q in list do
		if q ~= skip then
			-- точки края одной вещи до другой
			local n = 12
			for i = 0, n do
				local u = 2 * i / n - 1
				if o.hz then for _, e in { { u, 1 }, { u, -1 }, { 1, u }, { -1, u } } do local a, b = e[1] * o.hx, e[2] * o.hz if Walk.far(q, o.x + a * o.c + b * o.s, o.z - a * o.s + b * o.c) < 0.05 then return false end end
				else local w = i * 2 * pi / n if Walk.far(q, o.x + o.hx * math.cos(w), o.z + o.hx * math.sin(w)) < 0.05 then return false end end
				if q.hz then for _, e in { { u, 1 }, { u, -1 }, { 1, u }, { -1, u } } do local a, b = e[1] * q.hx, e[2] * q.hz if Walk.far(o, q.x + a * q.c + b * q.s, q.z - a * q.s + b * q.c) < 0.05 then return false end end
				else local w = i * 2 * pi / n if Walk.far(o, q.x + q.hx * math.cos(w), q.z + q.hx * math.sin(w)) < 0.05 then return false end end
			end
			if Walk.far(q, o.x, o.z) < 0.05 or Walk.far(o, q.x, q.z) < 0.05 then return false end
		end
	end
	return true
end
local GEN = {
	{ "редко, 12 вещей", function(add, r) for _ = 1, 12 do add(r(10), r(59) - 30, r(92) + 3, r(24)) end end },
	{ "обычно, 30", function(add, r) local n = 0 for _ = 1, 90 do if n < 30 and add(r(10), r(59) - 30, r(92) + 3, r(24)) then n += 1 end end end },
	{ "густо, 60", function(add, r) local n = 0 for _ = 1, 500 do if n < 60 and add(r(10), r(59) - 30, r(92) + 3, r(24)) then n += 1 end end end },
	{ "битком, до 100", function(add, r) local n = 0 for _ = 1, 2500 do if n < 100 and add(r(6), r(59) - 30, r(92) + 3, r(24)) then n += 1 end end end },
	{ "стены поперёк", function(add, r) for z = 16, 80, 16 do local hole = r(7) for i = 1, 7 do if i ~= hole then add(if r(2) == 1 then 6 else 5, -28.35 + i * 8.1 - 4.05, z, 0) end end end for _ = 1, 12 do add(r(3), r(59) - 30, r(92) + 3, r(24)) end end },
	{ "лабиринт", function(add, r) for z = 10, 80, 10 do for i = 1, 7 do if r(100) < 60 then add(if r(3) == 1 then 5 else 6, -28.35 + i * 8.1 - 4.05, z, 0) end if r(100) < 45 then add(6, -28.35 + i * 8.1, z + 5, 6) end end end end },
	{ "глухие стены", function(add, r) for z = 18, 78, 20 do for i = 1, 7 do add(6, -28.35 + i * 8.1 - 4.05, z, 0) end end for _ = 1, 8 do add(r(3), r(59) - 30, r(92) + 3, r(24)) end end },
	{ "загон вокруг середины", function(add, r) for i = 0, 11 do local w = i * pi / 6 add(6, 18 * math.cos(w), 45 + 22 * math.sin(w), math.round((pi / 2 - w) * 12 / pi) % 24) end for _ = 1, 20 do add(r(4), r(59) - 30, r(92) + 3, r(24)) end end },
	{ "сетка столбов", function(add, r) local g = 5 + r(6) for x = -27, 27, g do for z = 6, 78, g do add(4, x, z, 0) end end end },
}
-- Игрок: ходит шагом 16 куда вздумается, вещи твёрдые, звери мягко выносят (новое правило: в стену не жмёт, ведёт к ближайшему свободному снегу).
local function free(S, x, z) return Walk.exact(S.F, x, z) >= 1 end
local function inside(S, now, x, z) -- глубина в самом глубоком звере и куда выходить
	local deep, ox, oz = 0, 0, 0
	for _, a in S.pets do if a.here then
		local ax, az, yaw, y = Walk.pose(a, now)
		if y < 3 and (ax - x) ^ 2 + (az - z) ^ 2 < (a.b.R + 1) ^ 2 then
			local s, c = math.sin(yaw), math.cos(yaw)
			for _, d in a.b.discs do local dx, dz = x - ax - s * d[1], z - az - c * d[1] local f = math.sqrt(dx * dx + dz * dz) local over = d[2] + 1 - f if over > deep then deep, ox, oz = over, if f > 0.05 then dx / f else 1, if f > 0.05 then dz / f else 0 end end
		end
	end end
	return deep, ox, oz
end
local function exit(S, now, x, z) -- ближайший по дороге свободный снег
	local from = Walk.cell(x, z)
	local seen, list, prev = { [from] = true }, { from }, {}
	for i = 1, 500 do
		local k = list[i] if not k then return nil end
		local cx, cz = Walk.spot(k)
		if i > 1 and inside(S, now, cx, cz) < 0.05 and free(S, cx, cz) then
			while prev[k] and prev[k] ~= from do k = prev[k] end
			return Walk.spot(k)
		end
		for _, d in { { 1, 0 }, { -1, 0 }, { 0, 1 }, { 0, -1 }, { 1, 1 }, { -1, 1 }, { 1, -1 }, { -1, -1 } } do
			local nx, nz = cx + d[1], cz + d[2]
			if math.abs(nx) < 30 and nz > 0 and nz < 98 then local n = Walk.cell(nx, nz) if not seen[n] and free(S, nx, nz) then seen[n] = true prev[n] = k table.insert(list, n) end end
		end
	end
	return nil
end
local pl = { frames = 0, deep = 0, long = 0, wall = 0, worst = 0, jump = 0 }
local fit = { n = 0, full = 0, short = 0, sink = 0, most = 0, none = 0 }
local function scene(S, name, a) -- есть ли место поглаживанию там, где зверь встал
	local w = SCENE[name] if not w then return end
	fit.n += 1
	local ok = { false, false } local least = 99
	for i = 0, 31 do
		local yaw = i * pi / 16
		local ux, uz = -math.sin(yaw), -math.cos(yaw)
		if Walk.sweep(S.F, a.b, a.x, a.z, a.yaw, yaw) then
			for n = 1, 2 do local far = w[n] + 1.2 if not ok[n] and Walk.clear(S.F, a.x + ux * (a.b.front + 1.8), a.z + uz * (a.b.front + 1.8), a.x + ux * far, a.z + uz * far, 1.6) then ok[n] = true end end
			local count = 0 for _, o in S.items do for d = a.b.front, w[2] + 1.2, 0.5 do if Walk.far(o, a.x + ux * d, a.z + uz * d) < 1.6 then count += 1 break end end end
			local ex, ez = a.x + ux * (w[2] + 1), a.z + uz * (w[2] + 1)
			if math.abs(ex) < 28 and ez > -6 and ez < 95 then least = math.min(least, count) end
		end
	end
	if ok[1] then fit.full += 1 end
	if ok[2] or ok[1] then fit.short += 1 elseif least < 99 then fit.sink += least fit.most = math.max(fit.most, least) else fit.none += 1 end
end
local tot = { runs = 0, through = 0, deep = 0, meet = 0, legs = 0, leaps = 0, hops = 0, edits = 0, out = 0, gone = 0, went = 0, narrow = 0, wait = 0, dv = 0, spin = 0, acc = 0, jump = 0, hop = 0, late = 0, pets = 0, still = 0, trap = 0 }
local RAW = RAWS == "raw"
local HASH = 7
local cost, fieldCost, all, lates = {}, {}, {}, {}
local kinds = {}
local t00 = os.clock()
for run = FROM, TO do
	local r = Walk.rng(run * 7919)
	local gi = (run - 1) % #GEN + 1
	local gen = GEN[gi]
	local g = kinds[gi] or { runs = 0, items = 0, out = 0, legs = 0, leaps = 0, still = 0, pets = 0, room = 0, big = { 0, 0 } } kinds[gi] = g
	local items = {}
	local function add(k, x, z, turn) local o = item(k, x, z, turn) if #items < 100 and legal(items, o) then table.insert(items, o) return true end return false end
	gen[2](add, r)
	for _ = 1, 4 do add(r(3), r(59) - 30, r(92) + 3, r(24)) end
	local names = SETS[(run - 1) // #GEN % 4 + 1] or { by.imp[r(#by.imp)], by.chief[r(#by.chief)], by.guard[r(#by.guard)] }
	local list = {} for i, n in names do list[i] = body[n] end
	local c0 = os.clock()
	do -- карманы: места, где игрок стоит, но дойти от дороги нельзя. Низкие вещи (до 5) он перепрыгнет.
		local tall = {} for _, o in items do if o.h > 5 then table.insert(tall, o) end end
		local c1 = os.clock()
		local F = Walk.field(tall) local seen, list, free = {}, {}, 0
		for k, d in F.D do if d >= 1.3 then free += 1 if k <= 63 * 4 and k > 63 * 3 then seen[k] = true table.insert(list, k) end end end
		local i = 1 while list[i] do local k = list[i] i += 1 for _, n in { k - 1, k + 1, k - 63, k + 63 } do if F.D[n] and F.D[n] >= 1.3 and not seen[n] then seen[n] = true table.insert(list, n) end end end
		tot.pocket = (tot.pocket or 0) + (if free - #list > 4 then 1 else 0) tot.pocketMs = math.max(tot.pocketMs or 0, (os.clock() - c1) * 1000) g.pocket = (g.pocket or 0) + (if free - #list > 4 then 1 else 0)
	end
	local S = Walk.new(items, list, run)
	table.insert(fieldCost, os.clock() - c0)
	S.log = {}
	Walk.settle(S)
	for _, a in S.pets do g.pets += 1 tot.pets += 1 if not a.here then g.out += 1 tot.out += 1 end if a.b.R > 10 then g.big[1] += 1 if a.here then g.big[2] += 1 end end end
	-- Живут LONG секунд; хозяин 6 раз ставит вещь куда попало, половину раз прямо на зверя.
	local world, since = {}, {} -- вещи со временем жизни
	for _, o in items do table.insert(world, { o, -1, math.huge }) end for _, o in Walk.FENCE do table.insert(world, { o, -1, math.huge }) end
	local track = {}
	for i, a in S.pets do track[i] = { x = a.x, z = a.z, moved = 0, still = 0, leg = 0 } end
	local DT = 0.05
	local now = 0
	local me = nil
	for _ = 1, 200 do local x, z = r(56) - 28, r(90) + 3 if free(S, x, z) and Walk.exact(S.F, x, z) > 1.3 then me = { x = x, z = z, gx = x, gz = z, till = 0, bad = 0 } break end end
	local function walker(t)
		if not me then return end
		if t > me.till then me.gx, me.gz, me.till = r(56) - 28, r(90) + 3, t + 1 + r(4) if r(3) == 1 then me.gx, me.gz = me.x, me.z end end
		local x0, z0 = me.x, me.z
		for _ = 1, 3 do -- игра шагает 60 раз в секунду
			local dt = DT / 3
			local dx, dz = me.gx - me.x, me.gz - me.z local far = math.sqrt(dx * dx + dz * dz)
			if far > 0.3 then local vx, vz = dx / far * 16 * dt, dz / far * 16 * dt if free(S, me.x + vx, me.z + vz) then me.x += vx me.z += vz elseif free(S, me.x + vx, me.z) then me.x += vx elseif free(S, me.x, me.z + vz) then me.z += vz end end
			local deep, ox, oz = inside(S, t, me.x, me.z)
			if deep > 0 then
				local step = math.min(deep, 44 * dt)
				if free(S, me.x + ox * step, me.z + oz * step) then me.x += ox * step me.z += oz * step
				else
					local ex, ez = exit(S, t, me.x, me.z)
					if ex then local d = math.sqrt((ex - me.x) ^ 2 + (ez - me.z) ^ 2) local st = math.min(1, 44 * dt / math.max(d, 0.01)) me.x += (ex - me.x) * st me.z += (ez - me.z) * st end
				end
			end
		end
		pl.frames += 1
		local deep = inside(S, t, me.x, me.z)
		if deep > 0.5 then pl.deep += 1 me.bad += DT pl.worst = math.max(pl.worst, deep) pl.long = math.max(pl.long, me.bad) else me.bad = 0 end
		if Walk.exact(S.F, me.x, me.z) < 0.6 then pl.wall += 1 end
	end
	local function check(to)
		while now < to - 1e-6 do
			now += DT
			walker(now)
			local here = {}
			for i, a in S.pets do
				if not a.here then if track[i] then track[i].at = nil end continue end
				if a.gone and now > a.gone then continue end
				track[i] = track[i] or { x = 0, z = 0, still = 0, most = 0 }
				local x, z, yaw, y = Walk.pose(a, now)
				HASH = (HASH * 31 + math.floor((x + 100) * 4096) * 7 + math.floor((z + 100) * 4096) * 13 + math.floor(yaw * 4096)) % 2147483647
				local tr = track[i]
				if tr.at then
					local v = math.sqrt((x - tr.x) ^ 2 + (z - tr.z) ^ 2) / DT
					local w = math.abs((yaw - tr.yaw + pi) % (2 * pi) - pi) / DT
					if y == 0 and tr.y == 0 then
						tot.spin = math.max(tot.spin, w * a.b.R) -- скорость самого дальнего конца тела при повороте
						if tr.air == false then local ac = math.abs(v - tr.v) / DT tot.acc = math.max(tot.acc, ac) tot.fr = (tot.fr or 0) + 1 if ac > 20 then tot.ac20 = (tot.ac20 or 0) + 1 if a.leg.leap then tot.acleap = (tot.acleap or 0) + 1 else print('РЫВОК', run, names[i], now, ac, tr.v, v) end end table.insert(all, math.abs(w - tr.w) / DT) end
						tr.air = false
					else tr.air = true end
					if v > 45 and y == 0 then tot.jump += 1 end
					tr.v, tr.w = v, w
					if v < 0.05 and w < 0.02 then if tr.still == 0 and i < 4 then scene(S, names[i], a) end tr.still += DT tr.most = math.max(tr.most or 0, tr.still) else tr.still = 0 end
				end
				tr.x, tr.z, tr.yaw, tr.y, tr.at = x, z, yaw, y, true
				-- Сквозь вещи: густые круги настоящего корпуса против точной формы.
				local s, c = math.sin(yaw), math.cos(yaw)
				for _, w in world do
					if now >= w[2] and now < w[3] and not w[1].flat then
						local o = w[1]
						if Walk.far(o, x, z) < a.b.R and (y < o.h) then
							for _, d in a.b.fine do
								local deep = d[2] - Walk.far(o, x + s * d[1], z + c * d[1])
								if deep > 0.02 then
									tot.through += 1 tot.deep = math.max(tot.deep, deep) if y > 0 then tot.air = (tot.air or 0) + 1 end if tot.through < 6 then print("СКВОЗЬ", run, gen[1], names[i], now, deep, y, o.h) end
									break
								end
							end
						end
					end
				end
				for _, d in a.b.fine do if y == 0 and z < 98 and (math.abs(x + s * d[1]) + d[2] > Walk.SIDE + 0.02 or z + c * d[1] + d[2] > Walk.TO + 0.02 or z + c * d[1] - d[2] < Walk.FROM - 0.02) then tot.fence = (tot.fence or 0) + 1 tot.through += 1 break end end
				table.insert(here, { a, x, z, yaw, y })
			end
			for i = 1, #here do for j = i + 1, #here do local p, q = here[i], here[j] if p[5] == 0 and q[5] == 0 and Walk.touch(p[1].b, p[2], p[3], p[4], q[1].b, q[2], q[3], q[4], -0.02, "fine") then tot.meet += 1 if tot.meet < 4 then print("ВСТРЕЧА", run, now) end end end end
		end
	end
	for e = 1, 7 do
		local at = e * LONG / 7
		-- Часы идут мелкими шагами: проверка видит ровно то, что уже решено.
		for t = now + 1, at, 1 do Walk.run(S, t) check(t) if t % 40 < 1 then track[4] = nil S.t = t local gb = body[PETS[r(#PETS)][1]] Walk.guest(S, gb) end end
		S.t = now
		if e == 7 then break end
		local victim = S.pets[r(3)]
		local new, old
		for _ = 1, 40 do
			local x, z = r(59) - 30, r(92) + 3
			if victim.here and r(2) == 1 then x, z = Walk.pose(victim, now) x, z = math.round(x) + r(5) - 3, math.round(z) + r(5) - 3 end
			local mv = #items > 0 and r(2) == 1 and r(#items) or nil
			local o = item(if mv then items[mv].k else r(10), x, z, r(24))
			if legal(items, o, mv and items[mv]) then new = o if mv then old = items[mv] table.remove(items, mv) for _, w in world do if w[1] == old then w[3] = now end end end table.insert(items, o) break end
		end
		if new then
			tot.edits += 1
			local ready = Walk.edit(S, new)
			if me and not free(S, me.x, me.z) then pl.jump += 1 local ex, ez = exit(S, now, me.x, me.z) if ex then me.x, me.z = ex, ez else me = nil end end
			local before = {} for i, a in S.pets do before[i] = a.here end
			tot.late = math.max(tot.late, ready - now)
			table.insert(world, { new, ready, math.huge }) for i, a in S.pets do if not a.here then a.next = S.t end end Walk.settle(S) for i, a in S.pets do if a.here and not before[i] then track[i] = nil end end
		end
	end
	tot.runs += 1 g.runs += 1 g.items += #items
	local st = S.stat
	tot.legs += st.legs tot.leaps += st.leaps tot.hops += st.hops tot.went += st.went tot.narrow += st.narrow or 0 tot.wait += st.wait tot.gone += st.gone or 0 tot.hop = math.max(tot.hop, st.hop or 0)
	g.legs += st.legs g.leaps += st.leaps
	if S.pets[4] and S.t > S.pets[4].till + 25 then tot.lost = (tot.lost or 0) + 1 end
	for i = 1, 3 do local a = S.pets[i] local c = if a.b.R < 6 then 1 elseif a.b.R < 10 then 2 else 3 g.fit = g.fit or { 0, 0, 0, 0, 0, 0 } g.fit[c] += 1 if a.here then g.fit[c + 3] += 1 end end
	tot.verts = (tot.verts or 0) + (st.verts or 0) tot.walks = (tot.walks or 0) + (st.walks or 0) tot.back = (tot.back or 0) + (st.back or 0)
	for _, c in st.late do table.insert(lates, c) end for _, c in st.cost do table.insert(cost, c) end
	tot.calls = (tot.calls or 0) + (st.calls or 0) tot.guests = (tot.guests or 0) + (st.guests or 0) tot.home = (tot.home or 0) + (st.home or 0)
	for i, a in S.pets do if a.here and i < 4 then
		local free = 0 track[i] = track[i] or {} for _, d in S.F.D do if d >= a.b.R + 0.15 then free += 1 end end
		if (track[i].most or 0) > 110 then tot.whole = (tot.whole or 0) + 1 print('ВЕСЬ СРОК', run, gen[1], #items, names[i], string.format('R %.1f', a.b.R), free) end if (track[i].most or 0) > 40 then tot.still += 1 g.still += 1 if free > 400 then tot.trap += 1 print('было куда идти', run, gen[1], names[i], free, track[i].most) end end end end
end
local function q(list, p) table.sort(list) return list[math.max(1, math.ceil(#list * p))] or 0 end
local sum = 0 for _, c in cost do sum += c end
print(string.format("дворов %d, зверей %d, перестановок %d, шагов по дорогам %d, к вещам %d, узкими местами %d, прыжков через вещи %d, отскоков %d (дальний %.1f)", tot.runs, tot.pets, tot.edits, tot.legs, tot.went, tot.narrow, tot.leaps, tot.hops, tot.hop))
print(string.format("СКВОЗЬ ВЕЩЬ ИЛИ ОГРАДУ %d (глубина %.3f), ДРУГ В ДРУГА %d, скачков места %d; из них в прыжке %d", tot.through, tot.deep, tot.meet, tot.jump, tot.air or 0))
print(string.format("не вышли во двор %d, ушли после перестановки %d, стояли дольше 40 с %d, из них было куда идти %d, ждали %d раз", tot.out, tot.gone, tot.still, tot.trap, tot.wait))
print(string.format("конец тела на повороте до %.1f studs/с, разгон до %.1f, рывок поворота p99 %.1f макс %.1f рад/с2, вещь висит p50 %.2f p95 %.2f макс %.2f с", tot.spin, tot.acc, q(all, 0.99), q(all, 1), q(lates, 0.5), q(lates, 0.95), q(lates, 1)))
print(string.format("решение: средн %.2f мс, p95 %.2f, макс %.2f, всего %d; поле p50 %.2f макс %.2f мс; счёт %.0f с", sum / #cost * 1000, q(cost, 0.95) * 1000, q(cost, 1) * 1000, #cost, q(fieldCost, 0.5) * 1000, q(fieldCost, 1) * 1000, os.clock() - t00))
print(string.format('гостей звали %d, вошли %d, вернулись %d, не смогли уйти %d', tot.calls, tot.guests, tot.home, tot.lost or 0))
for i, g in kinds do local f = g.fit print(string.format("%-24s дворов %d, вещей %.0f, живут в конце: мелкие %d из %d, средние %d из %d, огромные %d из %d; шагов на зверя %.1f, прыжков %d, стояли %d", GEN[i][1], g.runs, g.items / g.runs, f[4], f[1], f[5], f[2], f[6], f[3], g.legs / (g.pets), g.leaps, g.still)) end
for k, v in pl do print('игрок', k, v) end for k, v in fit do print('сцена', k, v) end
if RAW then
	local function js(v) if type(v) == "table" then local o = {} if #v > 0 then for _, x in v do table.insert(o, js(x)) end return "[" .. table.concat(o, ",") .. "]" end for k, x in v do table.insert(o, '"' .. tostring(k) .. '":' .. js(x)) end return "{" .. table.concat(o, ",") .. "}" end return tostring(v) end
	local function thin(l) table.sort(l) local o = {} for i = 1, 200 do o[i] = l[math.max(1, math.ceil(#l * i / 200))] end return o end
	print("RAW" .. js({ tot = tot, cost = thin(cost), late = thin(lates), turn = thin(all), field = thin(fieldCost), n = #cost, sum = sum, kinds = kinds, pl = pl, fit = fit, verts = { tot.verts or 0, tot.walks or 0 } }))
end
print("ОТПЕЧАТОК", HASH, tot.legs, tot.leaps)
