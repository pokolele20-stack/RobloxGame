-- Проба путей двора: поле расстояний, поток по клеткам, спрямление, дуги, проверка корпуса, расписание без встреч.
-- Звёздочка всех гарантий: зверь поворачивается на месте только там, где до ближайшей вещи не меньше его полного радиуса R.
local Walk = {}
local W, H = 63, 98
local N = W * H
local CAP = 14
local GAP = 0.15 -- запас между корпусом и вещью
local abs, min, max, sqrt, floor, ceil, sin, cos, atan2, pi = math.abs, math.min, math.max, math.sqrt, math.floor, math.ceil, math.sin, math.cos, math.atan2, math.pi
Walk.SIDE, Walk.FROM, Walk.TO, Walk.GATE = 29.2, 2, 95.6, 8

-- Свой счётчик случайных: одинаковый везде, числа целые.
function Walk.rng(seed) local s = seed % 2147483646 + 1 return function(n) s = s * 16807 % 2147483647 return if n then s % n + 1 else s / 2147483647 end end

-- Вещь: x z, hx hz полуразмеры (hz nil: круг), c s косинус и синус поворота, h высота, flat: сквозь неё ходят.
local function far(o, x, z) -- расстояние до края вещи, внутри отрицательное
	local dx, dz = x - o.x, z - o.z
	if not o.hz then return sqrt(dx * dx + dz * dz) - o.hx end
	local a, b = abs(dx * o.c - dz * o.s) - o.hx, abs(dx * o.s + dz * o.c) - o.hz
	if a > 0 then return if b > 0 then sqrt(a * a + b * b) else a end
	return if b > 0 then b else max(a, b)
end
Walk.far = far
local function edge(x, z) return min(Walk.SIDE - abs(x), z - Walk.FROM, Walk.TO - z) end

local B = 8
local BW, BH = ceil(W / B), ceil(H / B)
function Walk.field(items)
	local D, F = table.create(N, 0), nil
	for i = 0, N - 1 do D[i + 1] = min(CAP, edge(i % W - 31, i // W + 0.5)) end
	local bucket = table.create(BW * BH)
	for i = 1, BW * BH do bucket[i] = {} end
	for _, o in items do
		if o.flat then continue end
		local r = (if o.hz then sqrt(o.hx * o.hx + o.hz * o.hz) else o.hx) + CAP
		for iz = max(0, floor(o.z - r)), min(H - 1, ceil(o.z + r)) do
			for ix = max(0, floor(o.x - r + 31)), min(W - 1, ceil(o.x + r + 31)) do
				local k = iz * W + ix + 1
				local d = far(o, ix - 31, iz + 0.5)
				if d < D[k] then D[k] = d end
			end
		end
		for bz = 0, BH - 1 do for bx = 0, BW - 1 do
			if far(o, bx * B - 31 + B / 2, bz * B + B / 2) < CAP + B * 0.72 then table.insert(bucket[bz * BW + bx + 1], o) end
		end end
	end
	F = { D = D, items = items, bucket = bucket }
	return F
end
local function exact(F, x, z)
	local d = min(CAP, edge(x, z))
	local bx, bz = min(BW - 1, max(0, (x + 31) // B)), min(BH - 1, max(0, z // B))
	for _, o in F.bucket[bz * BW + bx + 1] do local e = far(o, x, z) if e < d then d = e end end
	return d
end
Walk.exact = exact
local function cell(x, z) return min(H - 1, max(0, floor(z))) * W + min(W - 1, max(0, floor(x + 31.5))) + 1 end
local function spot(k) return (k - 1) % W - 31, (k - 1) // W + 0.5 end
Walk.cell, Walk.spot = cell, spot

-- Корпус: круги радиуса w вдоль туловища и тонкий хвост.
function Walk.body(front, back, tail, wide, tall)
	local b = { front = front, back = back, tail = tail, w = wide, tall = tall, R = 0, discs = {}, fine = {} }
	for name, step in { discs = 0.7, fine = 0.2 } do
		local a, c = -front + wide, back - wide -- вдоль оси, вперёд отрицательное
		if a > c then a = (a + c) / 2 c = a end
		local n = ceil((c - a) / (wide * step))
		for i = 0, n do table.insert(b[name], { if n == 0 then a else a + (c - a) * i / n, if n == 0 or name == "fine" then wide else sqrt(wide ^ 2 + ((c - a) / n / 2) ^ 2) }) end
		local thin = 0.08 * tall
		if tail > back + 0.5 then local m = ceil((tail - back) / (if name == "fine" then thin * 0.5 else thin * 1.2)) for i = 1, m do table.insert(b[name], { back - thin + (tail - back) * i / m, thin }) end end
	end
	for _, d in b.fine do b.R = max(b.R, abs(d[1]) + d[2]) end
	b.speed, b.run, b.spin, b.acc = min(9, max(7, tall * 1.1)), min(17, max(13, tall * 2.2)), min(5, 18 / b.R), if b.R > 8 then 9 else 14
	return b
end
-- yaw 0 смотрит на дорогу (-z). Ось назад: (sin yaw, cos yaw).
local function fits(F, b, x, z, yaw)
	local k = cell(x, z)
	local cx, cz = spot(k)
	if F.D[k] - sqrt((x - cx) ^ 2 + (z - cz) ^ 2) >= b.R + GAP then return true end
	local s, c = sin(yaw), cos(yaw)
	for _, d in b.discs do if exact(F, x + s * d[1], z + c * d[1]) < d[2] + GAP then return false end end
	return true
end
Walk.fits = fits

-- Поток от клетки по всем, где до вещей не меньше rho. Целые цены, поэтому порядок один на всех машинах.
local DIRS = { { 1, 0, 10 }, { -1, 0, 10 }, { 0, 1, 10 }, { 0, -1, 10 }, { 1, 1, 14 }, { 1, -1, 14 }, { -1, 1, 14 }, { -1, -1, 14 } }
local RING = 64
function Walk.flood(F, from, rho)
	local D = F.D
	local cost, prev = table.create(N, math.huge), table.create(N, 0)
	local ring = table.create(RING) for i = 1, RING do ring[i] = {} end
	cost[from] = 0 ring[1][1] = from
	local left, now, count = 1, 0, 0
	while left > 0 do
		local list = ring[now % RING + 1]
		local i = 1
		while i <= #list do
			local k = list[i] i += 1 left -= 1
			if cost[k] == now then
				count += 1
				local x, z = (k - 1) % W, (k - 1) // W
				for _, d in DIRS do
					local nx, nz = x + d[1], z + d[2]
					if nx >= 0 and nx < W and nz >= 0 and nz < H then
						local n = nz * W + nx + 1
						local e = D[n]
						if e >= rho then
							local c = now + d[3] + (if e < rho + 1 then 12 elseif e < rho + 2.5 then 4 else 0)
							if c < cost[n] then cost[n], prev[n] = c, k local q = ring[c % RING + 1] q[#q + 1] = n left += 1 end
						end
					end
				end
			end
		end
		table.clear(list)
		now += 1
	end
	return { cost = cost, prev = prev, count = count, rho = rho }
end
-- Прямая, вдоль которой до вещей не меньше rho.
local function clear(F, ax, az, bx, bz, rho)
	local dx, dz = bx - ax, bz - az
	local len = sqrt(dx * dx + dz * dz)
	local t = 0
	while true do
		local u = if len > 0 then min(1, t / len) else 0
		local d = exact(F, ax + dx * u, az + dz * u) - rho
		if d < -1e-6 then return false end
		if t >= len then return true end
		t += max(d, 0.15)
	end
end
-- Ломаная от клетки к клетке по потоку, спрямлённая.
local function trace(F, flood, to, rho, S)
	local raw, k = {}, to
	while k ~= 0 do table.insert(raw, k) k = flood.prev[k] end
	local n = #raw
	local list = { { spot(raw[n]) } }
	local i = n
	while i > 1 do
		local j, ax, az = 1, spot(raw[i])
		local step = i - 1
		j = i - 1
		while step >= 1 do -- прыжок назад вдвое короче, пока видно
			local t = i - step
			local bx, bz = spot(raw[t])
			if t < j and clear(F, ax, az, bx, bz, rho - 0.36) then j = t break end
			step //= 2
		end
		while j > 1 do local bx, bz = spot(raw[max(1, j - 3)]) if clear(F, ax, az, bx, bz, rho - 0.36) then j = max(1, j - 3) if j == 1 then break end else break end end
		table.insert(list, { spot(raw[j]) })
		i = j
	end
	if S then S.verts = #list end
	return list
end

-- Отрезок жизни: таблица мигов { t, x, z, yaw, y }, между ними линейно.
local function sm(u) return u * u * (3 - 2 * u) end
local function wrap(a) return (a + pi) % (2 * pi) - pi end
local function push(L, t, x, z, yaw, y, v) table.insert(L, { t, x, z, yaw, y or 0, v }) end
-- На сколько повернуться на месте от одного направления к другому, чтобы никого не задеть телом: коротким путём, длинным или никак.
local function sweep(F, b, x, z, yaw, to)
	local d = wrap(to - yaw)
	local k = cell(x, z) local cx, cz = spot(k)
	if F.D[k] - sqrt((x - cx) ^ 2 + (z - cz) ^ 2) >= b.R + GAP then return d end
	for pass = 1, 2 do
		local n, ok = ceil(abs(d) * b.R / 0.6), true
		for i = 1, n do if not fits(F, b, x, z, yaw + d * i / n) then ok = false break end end
		if ok then return d end
		d = if d > 0 then d - 2 * pi else d + 2 * pi
	end
	return nil
end
local function turn(L, b, d)
	local last = L[#L]
	if abs(d) < 1e-3 then return end
	local time = max(0.35, abs(d) * 1.5 / b.spin)
	local n = ceil(time / 0.05)
	for i = 1, n do push(L, last[1] + time * i / n, last[2], last[3], last[4] + d * sm(i / n)) end
end
-- Геометрия { x, z, yaw }: время по точкам с разгоном, торможением и пределом поворота.
local function ride(L, b, pts, vmax, v0)
	local n = #pts
	if n < 2 then return end
	local v, ds = table.create(n), table.create(n)
	for i = 1, n do
		local p, q = pts[i], pts[i + 1]
		ds[i] = if q then sqrt((q[1] - p[1]) ^ 2 + (q[2] - p[2]) ^ 2) else 0
	end
	for i = 1, n do
		local bend = 0
		if i > 1 and ds[i - 1] > 1e-6 then bend = abs(wrap(pts[i][3] - pts[i - 1][3])) / ds[i - 1] end
		if i < n and ds[i] > 1e-6 then bend = max(bend, abs(wrap(pts[i + 1][3] - pts[i][3])) / ds[i]) end
		v[i] = min(vmax, b.spin / max(bend, 1e-4))
	end
	v[1], v[n] = v0 or 0, 0
	for i = 2, n do v[i] = min(v[i], sqrt(v[i - 1] ^ 2 + 2 * b.acc * ds[i - 1])) end
	for i = n - 1, 1, -1 do v[i] = min(v[i], sqrt(v[i + 1] ^ 2 + 2 * b.acc * ds[i])) end
	local t = L[#L][1]
	for i = 2, n do
		t += 2 * ds[i - 1] / max(0.4, v[i] + v[i - 1])
		if i == 2 then L[#L][7] = v[1] end
		push(L, t, pts[i][1], pts[i][2], L[#L][4] + wrap(pts[i][3] - L[#L][4]), 0, v[i])
	end
end
local function straight(pts, ax, az, bx, bz, yaw)
	local len = sqrt((bx - ax) ^ 2 + (bz - az) ^ 2)
	local n = max(1, ceil(len / 0.5))
	for i = if #pts == 0 then 0 else 1, n do table.insert(pts, { ax + (bx - ax) * i / n, az + (bz - az) * i / n, yaw }) end
end
-- Ломаная с округлёнными углами. Кривая с нулевым изгибом на концах: поворот нарастает плавно. Где кривая не проходит, встаёт и поворачивается на месте.
-- Возвращает куски пути и повороты между ними, или nil: корпус не проходит.
local function shape(F, b, list)
	local parts, pts = {}, {}
	local cx, cz = list[1][1], list[1][2]
	local function test(from) for i = from, #pts do local p = pts[i] if not fits(F, b, p[1], p[2], p[3]) then return false end end return true end
	for i = 2, #list do
		local p, q = list[i], list[i + 1]
		local dx, dz = p[1] - cx, p[2] - cz
		local len = sqrt(dx * dx + dz * dz)
		if len < 0.05 then if q then return nil end break end
		local yaw = atan2(-dx, -dz)
		if not q then
			local from = #pts + 1 straight(pts, cx, cz, p[1], p[2], yaw)
			if not test(from) then return nil end
			break
		end
		local ex, ez = q[1] - p[1], q[2] - p[2]
		local next = sqrt(ex * ex + ez * ez)
		local yaw2 = atan2(-ex, -ez)
		local by = abs(wrap(yaw2 - yaw))
		local cut, ok = min(len * 0.98, next / 2, 3 + b.R), false
		if by > 2.4 then cut = 0 end
		while cut > 0.4 do
			local save = #pts
			local ax, az = p[1] - dx / len * cut, p[2] - dz / len * cut
			local ox, oz = p[1] + ex / next * cut, p[2] + ez / next * cut
			straight(pts, cx, cz, ax, az, yaw)
			local n = max(4, ceil((2 * cut + b.R * by) / 0.5))
			for k = 1, n do
				local u = k / n local w = 1 - u
				local c0, c1, c2, c3, c4 = w ^ 4, 4 * w ^ 3 * u, 6 * w * w * u * u, 4 * w * u ^ 3, u ^ 4
				local mx, mz, nx, nz = (ax + p[1]) / 2, (az + p[2]) / 2, (ox + p[1]) / 2, (oz + p[2]) / 2
				local x, z = c0 * ax + c1 * mx + c2 * p[1] + c3 * nx + c4 * ox, c0 * az + c1 * mz + c2 * p[2] + c3 * nz + c4 * oz
				local tx = w ^ 3 * (mx - ax) + 3 * w * w * u * (p[1] - mx) + 3 * w * u * u * (nx - p[1]) + u ^ 3 * (ox - nx)
				local tz = w ^ 3 * (mz - az) + 3 * w * w * u * (p[2] - mz) + 3 * w * u * u * (nz - p[2]) + u ^ 3 * (oz - nz)
				table.insert(pts, { x, z, atan2(-tx, -tz) })
			end
			if test(save + 1) then ok = true cx, cz = ox, oz break end
			for k = #pts, save + 1, -1 do pts[k] = nil end
			cut /= 2
		end
		if not ok then
			local d = sweep(F, b, p[1], p[2], yaw, yaw2)
			if not d then return nil end
			local from = #pts + 1 straight(pts, cx, cz, p[1], p[2], yaw)
			if not test(from) then return nil end
			table.insert(parts, { pts = pts, turn = d })
			pts, cx, cz = {}, p[1], p[2]
		end
	end
	if #pts > 1 then table.insert(parts, { pts = pts }) end
	return if #parts > 0 then parts else nil
end

---------------------------------------------------------------------------
-- Расписание. Отрезок принимается, только если за всё его время ни один сосед не задет, а потом оба могут стоять сколько угодно.
---------------------------------------------------------------------------
local function pose(a, t) -- x, z, yaw, y
	local L = a.leg
	if not L or t >= L[#L][1] then return a.x, a.z, a.yaw, 0 end
	if t <= L[1][1] then local p = L[1] return p[2], p[3], p[4], p[5] end
	local lo, hi = a.cur or 1, #L
	if L[lo][1] > t then lo = 1 end
	if lo + 1 <= #L and L[lo + 1][1] >= t then hi = lo + 1 end
	while hi - lo > 1 do local m = (lo + hi) // 2 if L[m][1] <= t then lo = m else hi = m end end
	a.cur = lo
	local p, q = L[lo], L[hi]
	local T = q[1] - p[1]
	local u = if T > 0 then (t - p[1]) / T else 1
	local v0, v1 = p[7] or p[6], q[6]
	if v0 and v1 and v0 + v1 > 0.4 then u = (v0 * u + 0.5 * (v1 - v0) * u * u) * 2 / (v0 + v1) end -- между точками разгон ровный
	return p[2] + (q[2] - p[2]) * u, p[3] + (q[3] - p[3]) * u, p[4] + (q[4] - p[4]) * u, p[5] + (q[5] - p[5]) * u
end
Walk.pose = pose
local function touch(b1, x1, z1, y1, b2, x2, z2, y2, room, name)
	local d = (x1 - x2) ^ 2 + (z1 - z2) ^ 2
	if d >= (b1.R + b2.R + room) ^ 2 then return false end
	local s1, c1, s2, c2 = sin(y1), cos(y1), sin(y2), cos(y2)
	for _, p in b1[name] do
		local px, pz = x1 + s1 * p[1], z1 + c1 * p[1]
		for _, q in b2[name] do
			local r = p[2] + q[2] + room
			if (px - x2 - s2 * q[1]) ^ 2 + (pz - z2 - c2 * q[1]) ^ 2 < r * r then return true end
		end
	end
	return false
end
Walk.touch = touch
-- Задевает ли отрезок L (после него зверь стоит) кого-то из соседей. По пути 0,4 запаса.
local function meets(S, a, L)
	local tmp = { leg = L, x = L[#L][2], z = L[#L][3], yaw = L[#L][4] }
	for _, o in S.pets do
		if o ~= a and o.here then
			local t, stop = L[1][1], max(L[#L][1], if o.leg then o.leg[#o.leg][1] else 0)
			while true do
				local x, z, y = pose(tmp, t)
				local x2, z2, y2 = pose(o, t)
				if touch(a.b, x, z, y, o.b, x2, z2, y2, 0.4, "discs") then return true end
				if t >= stop then break end
				t = min(stop, t + 0.1)
			end
			-- Место, где он встанет, и поворот на нём соседу не мешают: иначе оба застрянут.
			if (a.fail or 0) < 3 and (L[#L][2] - o.x) ^ 2 + (L[#L][3] - o.z) ^ 2 < (a.b.R + o.b.R + 0.4) ^ 2 then return true end
		end
	end
	return false
end

local function pad(b, x, z) return abs(x) < Walk.GATE + b.R and z > 82 - b.R end -- его круг задел бы место гостя
-- Подход к вещи: S у самой вещи, лицом к ней, Q на той же прямой чуть дальше, откуда до S идут прямо.
local function approach(F, b, o, a, need)
	local ux, uz = sin(a), cos(a)
	local lo, hi = 0, 30 -- край вещи по этому лучу
	for _ = 1, 12 do local m = (lo + hi) / 2 if far(o, o.x + ux * m, o.z + uz * m) > 0 then hi = m else lo = m end end
	local at = hi + b.front + 0.35
	local sx, sz = o.x + ux * at, o.z + uz * at
	if pad(b, sx, sz) or not fits(F, b, sx, sz, a) then return nil end -- смотрит на вещь: ось назад совпадает с лучом
	for back = 1, 9 do
		local k = cell(o.x + ux * (at + back), o.z + uz * (at + back))
		local qx, qz = spot(k)
		if F.D[k] >= need and not pad(b, qx, qz) then
			local yaw = atan2(qx - sx, qz - sz)
			local len = sqrt((qx - sx) ^ 2 + (qz - sz) ^ 2)
			if abs(wrap(yaw - a)) < 0.4 then
				for i = 0, ceil(len / 0.5) do local u = min(1, i * 0.5 / len) if not fits(F, b, qx + (sx - qx) * u, qz + (sz - qz) * u, yaw) then return nil end end
				return { k = k, sx = sx, sz = sz, yaw = yaw, back = len }
			end
		end
	end
	return nil
end

function Walk.new(items, bodies, seed)
	local S = { F = Walk.field(items), items = items, pets = {}, r = Walk.rng(seed), t = 0, stat = { legs = 0, leaps = 0, hops = 0, cost = {}, wait = 0, out = 0, went = 0, late = {} } }
	for i, b in bodies do S.pets[i] = { b = b, i = i, here = false, x = 0, z = 0, yaw = 0, next = 0, last = {} } end
	return S
end
-- Ближайшая клетка, где зверь помещается хоть одним боком и никому не мешает. Возвращает клетку и куда смотреть.
local function nest(S, a, x, z, from, yaw0)
	local D, need, b = S.F.D, a.b.w + GAP, a.b
	from = (from or 0) ^ 2
	local list = {}
	for k = 1, N do
		if D[k] >= need then
			local cx, cz = spot(k)
			if not a.guest and pad(b, cx, cz) then continue end
			local d = (cx - x) ^ 2 + (cz - z) ^ 2 + (if D[k] >= b.R + GAP then 0 else 60) -- просторное место лучше
			if d >= from then table.insert(list, { d, k }) end
		end
	end
	table.sort(list, function(p, q) return if p[1] == q[1] then p[2] < q[2] else p[1] < q[1] end)
	for i, one in list do
		local cx, cz = spot(one[2])
		local ok = true
		for _, o in S.pets do
			if o ~= a and o.here then
				local r = (b.R + o.b.R + 0.4) ^ 2
				if (cx - o.x) ^ 2 + (cz - o.z) ^ 2 < r then ok = false break end
				if o.leg and o.leg[#o.leg][1] > S.t then for i = 1, #o.leg, 4 do if (cx - o.leg[i][2]) ^ 2 + (cz - o.leg[i][3]) ^ 2 < r then ok = false break end end end
				if not ok then break end
			end
		end
		if ok then
			for h = 0, 15 do
				local yaw = (yaw0 or 0) + (if h % 2 == 0 then 1 else -1) * ((h + 1) // 2) * pi / 8
				if fits(S.F, b, cx, cz, yaw) then return one[2], yaw, sqrt(one[1]) end
			end
		end
	end
	return nil
end
Walk.nest, Walk.clear, Walk.sweep = nest, clear, sweep
function Walk.settle(S) -- крупные выбирают место первыми
	local order = {}
	for _, a in S.pets do if not a.here and not a.guest then table.insert(order, a) end end
	table.sort(order, function(a, b) return if a.b.R == b.b.R then a.i < b.i else a.b.R > b.b.R end)
	for _, a in order do
		local k, yaw = nest(S, a, S.r(40) - 20, S.r(70) + 14, 0, S.r() * 6)
		a.leg, a.trail = nil, nil
		if k then a.x, a.z = spot(k) a.qx, a.qz = a.x, a.z a.here, a.yaw, a.next = true, yaw, S.t + S.r() * 4 else S.stat.out += 1 end
	end
end
local function commit(S, a, L, q)
	local e = L[#L]
	a.leg, a.cur, a.x, a.z, a.yaw = L, 1, e[2], e[3], e[4] % (2 * pi)
	a.qx, a.qz = q[1], q[2]
	a.next = e[1] + 2 + S.r() * 6
	S.stat.legs += 1
	if S.log then table.insert(S.log, { a.i, L }) end
end
-- Прыжок: сперва вверх, потом вперёд. Высоту берёт такую, чтобы ни один круг тела не задел вещь под собой. most: выше не прыгает.
-- Задний забор 6 высотой по бокам калитки: гость, что в неё не проходит, обязан его перелететь.
Walk.FENCE = { { x = -18.6, z = 96.8, hx = 10.6, hz = 1.2, h = 6, c = 1, s = 0 }, { x = 18.6, z = 96.8, hx = 10.6, hz = 1.2, h = 6, c = 1, s = 0 } }
local function leapTo(S, a, L, x, z, most, to)
	local last = L[#L]
	local x0, z0, yaw = last[2], last[3], last[4]
	local d = sqrt((x - x0) ^ 2 + (z - z0) ^ 2)
	local up = 2.5 + a.b.tall * 0.15
	local by = if to then wrap(to - yaw) else 0
	for i = 0, 60 do
		local u = i / 60
		local w = sm(u)
		local sy, cy = sin(yaw + by * w), cos(yaw + by * w)
		local px, pz = x0 + (x - x0) * w, z0 + (z - z0) * w
		local F = S.F
		local list = F.bucket[min(BH - 1, max(0, pz // B)) * BW + min(BW - 1, max(0, (px + 31) // B)) + 1]
		for i = 1, #list + (if pz + a.b.R > 95.6 then 2 else 0) do
			local o = list[i] or Walk.FENCE[i - #list]
			if o ~= S.fresh and far(o, px, pz) < a.b.R then
				for _, q in a.b.discs do
					if far(o, px + sy * q[1], pz + cy * q[1]) < q[2] + (if min(w, 1 - w) * d < 0.6 then 0.03 else 0.25) then
						local h = 4 * u * (1 - u)
						if h < 1e-6 then return false end
						up = max(up, (o.h + 0.5) / h)
						break
					end
				end
				if up > most then return false end
			end
		end
	end
	local time = min(1.4, max(0.45 + d / 26, 0.35 + up / 18))
	local n = ceil(time / 0.03)
	for i = 1, n do local u = i / n local w = sm(u) push(L, last[1] + time * u, x0 + (x - x0) * w, z0 + (z - z0) * w, yaw + by * w, 4 * up * u * (1 - u)) end
	L.leap = L.leap or {} table.insert(L.leap, { last[1], last[1] + time })
	return true
end
-- Решение одного зверя: куда теперь. true, если пошёл.
function Walk.decide(S, a)
	local F, b, D = S.F, a.b, S.F.D
	local from = cell(a.qx, a.qz)
	local floods = {}
	local rhos = { b.R + GAP, (b.R + b.w) / 2 + GAP, b.w + GAP + 0.3 }
	local function flood(i) floods[i] = floods[i] or Walk.flood(F, from, rhos[i]) return floods[i] end
	local goals = {}
	local n = #S.items
	local home = a.guest and S.t > a.till
	if home then goals[1] = { k = cell(0, 88), sx = 0, sz = 88.5, back = 0 } end
	for _ = 1, if n > 0 and not home then 10 else 0 do -- вещи: свежие раньше виденных
		local o = S.items[S.r(n)]
		if o.spot and not a.last[o] and #goals < 4 then
			local g = approach(F, b, o, (S.r(16) - 1) * pi / 8, rhos[3])
			if g then g.o = o table.insert(goals, g) end
		end
	end
	for pass = 1, 2 do -- просто погулять: сперва на просторе, потом где поместится
		for _ = 1, 40 do
			if #goals >= 5 + pass * 3 or home then break end
			local k = S.r(N)
			if D[k] >= (if pass == 1 then b.R + GAP else rhos[3]) then
				local x, z = spot(k)
				if (x - a.qx) ^ 2 + (z - a.qz) ^ 2 > 36 and not pad(b, x, z) then table.insert(goals, { k = k, sx = x, sz = z, back = 0 }) end
			end
		end
	end
	local function start() -- пятится от вещи, у которой стоял
		local L = {} push(L, S.t, a.x, a.z, a.yaw)
		if (a.x - a.qx) ^ 2 + (a.z - a.qz) ^ 2 > 0.1 then local pts = {} straight(pts, a.x, a.z, a.qx, a.qz, a.yaw) ride(L, b, pts, 4) end
		return L
	end
	for _, g in goals do
		if g.k == from then continue end
		for i = 1, 3 do
			if i < 3 and (D[g.k] < rhos[i] or D[from] < rhos[i]) then continue end
			local f = flood(i)
			if f.cost[g.k] == math.huge then continue end
			local way = trace(F, f, g.k, rhos[i], S)
			way[1] = { a.qx, a.qz } -- стоит не всегда ровно в середине клетки
			local parts = shape(F, b, way)
			if not parts then continue end
			local L = start()
			local d = sweep(F, b, a.qx, a.qz, a.yaw, parts[1].pts[1][3])
			if not d then continue end
			turn(L, b, d)
			local long = f.cost[g.k] / 10
			for _, p in parts do
				if #p.pts > 1 then ride(L, b, p.pts, if long > 28 and b.R < 9 then b.run else b.speed) end
				if p.turn then turn(L, b, p.turn) end
			end
			if g.yaw then
				local e = L[#L]
				local d2 = sweep(F, b, e[2], e[3], e[4], g.yaw)
				if not d2 then continue end
				turn(L, b, d2)
				local s = {} straight(s, e[2], e[3], g.sx, g.sz, g.yaw) ride(L, b, s, 4)
			end
			if not meets(S, a, L) then
				local trail = {} for j = #L, 1, -1 do local p = L[j] table.insert(trail, { p[2], p[3], p[4] }) end
				commit(S, a, L, { spot(g.k) })
				a.trail = trail
				S.stat.verts = (S.stat.verts or 0) + S.verts S.stat.walks = (S.stat.walks or 0) + 1
				if i > 1 then S.stat.narrow = (S.stat.narrow or 0) + 1 end
				if g.o then a.last[g.o] = true S.stat.went += 1 local m = 0 for _ in a.last do m += 1 end if m > 6 then table.clear(a.last) end end
				return true
			end
			break
		end
	end
	-- Не развернуться: пятится той же дорогой, которой пришёл. Она свободна, пока двор не меняли.
	if a.trail and (a.fail or 0) >= 1 then
		local L, pts = {}, {} push(L, S.t, a.x, a.z, a.yaw)
		local function flush() if #pts > 1 then ride(L, b, pts, 5) end pts = {} end
		for i, p in a.trail do
			local q = a.trail[i - 1]
			if q and (p[1] - q[1]) ^ 2 + (p[2] - q[2]) ^ 2 < 1e-9 then
				if abs(p[3] - q[3]) > 1e-9 then flush() local e = L[#L] push(L, e[1] + max(0.05, abs(p[3] - q[3]) * 1.5 / b.spin), p[1], p[2], e[4] + wrap(p[3] - e[4])) end
			end
			if #pts == 0 or (p[1] - pts[#pts][1]) ^ 2 + (p[2] - pts[#pts][2]) ^ 2 > 1e-9 then table.insert(pts, p) else pts[#pts] = p end
		end
		flush()
		if not meets(S, a, L) then S.stat.back = (S.stat.back or 0) + 1 commit(S, a, L, { L[#L][2], L[#L][3] }) a.trail = nil return true end
	end
	-- Пешком некуда: прыгает через то, что ему не выше груди. Давно сидит взаперти: и через стену.
	local most = if (a.fail or 0) >= 3 then 16 else b.tall * 0.55 + 3
	for _ = 1, 40 do
		local w, r = S.r(32) * pi / 16, b.w + 4 + S.r(if most == 16 then 34 else 16)
		local k = cell(a.qx + sin(w) * r, a.qz + cos(w) * r)
		local x, z = spot(k)
		if D[k] >= rhos[3] and not pad(b, x, z) and ((a.fail or 0) >= 2 or flood(3).cost[k] == math.huge) then
			local yaw = atan2(a.qx - x, a.qz - z)
			if not fits(F, b, x, z, yaw) then continue end
			local L = start()
			local d = sweep(F, b, a.qx, a.qz, a.yaw, yaw) -- развернулся и прыгнул, а в тесноте разворот в воздухе
			if d then turn(L, b, d) end
			if leapTo(S, a, L, x, z, most, yaw) and not meets(S, a, L) then S.stat.leaps += 1 commit(S, a, L, { x, z }) a.trail = nil return true end
		end
	end
	return false
end
-- Гость спрыгивает с настила: в калитку, а кто в неё не проходит, через забор на ближайшее свободное место.
function Walk.guest(S, b)
	local a = S.pets[4]
	if a and a.here then return false end
	a = { b = b, i = 4, here = false, guest = true, till = S.t + 25, last = {}, next = 0, yaw = 0, x = 0, z = 0 }
	S.pets[4] = a
	S.stat.calls = (S.stat.calls or 0) + 1
	local k, yaw = nest(S, a, 0, 88, 0, 0)
	if not k then S.pets[4] = nil return false end
	local L = {} push(L, S.t, 0, 98 + b.R + 1, 0)
	local x, z = spot(k)
	a.here = true
	if not leapTo(S, a, L, x, z, 20, yaw) or meets(S, a, L) then S.pets[4] = nil return false end
	commit(S, a, L, { x, z })
	S.stat.guests = (S.stat.guests or 0) + 1
	return true
end
local function leave(S, a) -- домой: из калитки или прыжком через забор
	local L = {} push(L, S.t, a.x, a.z, a.yaw)
	if (a.x - a.qx) ^ 2 + (a.z - a.qz) ^ 2 > 0.1 then local pts = {} straight(pts, a.x, a.z, a.qx, a.qz, a.yaw) ride(L, a.b, pts, 4) end
	local d = sweep(S.F, a.b, a.qx, a.qz, a.yaw, pi)
	if d then turn(L, a.b, d) end
	if not leapTo(S, a, L, a.qx * 0.2, 98 + a.b.R + 1, if (a.fail or 0) > 4 then 30 else 20, pi) or meets(S, a, L) then return false end
	commit(S, a, L, { 0, 200 })
	a.gone = L[#L][1]
	return true
end
function Walk.run(S, till)
	while true do
		local a = nil
		for _, o in S.pets do if o.here and o.next < till and (not a or o.next < a.next) then a = o end end
		if not a then S.t = till return end
		S.t = max(S.t, a.next)
		local c = os.clock()
		if a.guest and a.gone then S.pets[4] = nil S.stat.home = (S.stat.home or 0) + 1 continue end
		local at = a.guest and S.t > a.till and (cell(a.qx, a.qz) == cell(0, 88) or (a.fail or 0) >= 2) and leave(S, a)
		if at then a.next = a.gone + 0.01
		elseif Walk.decide(S, a) then a.fail = 0 else S.stat.wait += 1 a.fail = (a.fail or 0) + 1 a.next = S.t + min(6, 1 + 0.5 * a.fail) + S.r() end
		table.insert(S.stat.cost, os.clock() - c)
	end
end
-- Хозяин поставил, убрал или передвинул вещь. new: вещь, которая появилась. Возвращает, когда ей можно коснуться снега.
function Walk.edit(S, new)
	S.F = Walk.field(S.items)
	local ready = S.t + 0.5
	for _, a in S.pets do
		if not a.here then continue end
		local b, F = a.b, S.F
		local bad = false
		if new then
			local L = a.leg
			if L and L[#L][1] > S.t then
				for i = 1, #L do local p = L[i] if p[1] >= S.t - 0.1 and p[5] == 0 and p[3] < 98 and not fits(F, b, p[2], p[3], p[4]) then bad = true break end end
				local e = L[#L] if e[3] < 98 and not fits(F, b, e[2], e[3], e[4]) then bad = true end
			else bad = not fits(F, b, a.x, a.z, a.yaw) end
			a.trail = nil
			if (a.x - a.qx) ^ 2 + (a.z - a.qz) ^ 2 > 0.1 and not bad then for i = 0, 6 do if not fits(F, b, a.x + (a.qx - a.x) * i / 6, a.z + (a.qz - a.z) * i / 6, a.yaw) then a.qx, a.qz = a.x, a.z break end end end
		end
		if bad then
			local x, z, yaw, y = pose(a, S.t)
			local L = {}
			if y > 0 then -- в воздухе: сперва приземлится
				local old = a.leg for i = 1, #old do local p = old[i] if p[1] >= S.t then table.insert(L, p) if p[5] <= 1e-6 then break end end end
				if #L == 0 then push(L, S.t, x, z, yaw) end
				x, z = L[#L][2], L[#L][3]
				L.leap = old.leap
			else push(L, S.t, x, z, yaw) end
			a.leg = nil a.x, a.z = x, z
			if #L == 0 then push(L, S.t, x, z, yaw) end
			local nx, nz, ny
			local done, least = false, 0
			S.fresh = new
			for _ = 1, 24 do
				local k, yw, d = nest(S, a, x, z, least, L[#L][4])
				if not k then break end
				nx, nz = spot(k)
				if leapTo(S, a, L, nx, nz, 16, yw) then done = true break end
				least = d + 1
			end
			S.fresh = nil
			if not done then a.here = false a.x, a.z, a.yaw = 0, 200, 0 S.stat.gone = (S.stat.gone or 0) + 1 ready = max(ready, L[#L][1] + 0.9) continue end
			S.stat.hops += 1
			local d = sqrt((nx - x) ^ 2 + (nz - z) ^ 2) S.stat.hop = max(S.stat.hop or 0, d)
			commit(S, a, L, { nx, nz })
			ready = max(ready, L[#L][1])
		end
	end
	table.insert(S.stat.late, ready - S.t)
	return ready
end
return Walk
