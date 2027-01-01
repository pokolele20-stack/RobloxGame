--!strict
-- Дорога, бордюр и проход во двор: какая где земля и какой дорогой зверь бежит из упряжки домой и обратно. Считают по нему и сервер (сколько ждать), и экран.
-- Спереди двор закрывают гнёзда. Мимо них открыт проём, а когда гнёзд шесть, проходят между ними по помосту или сбоку: ограда начинается в 14 от дороги.
-- Всё в координатах двора: z вглубь, дорога в минусе. Высоты от утоптанного снега.
local Walk = require(script.Parent.Walk)
local Yard = require(script.Parent.Yard)

local Kerb = {}
local abs, max, min, sqrt, atan2, clamp = math.abs, math.max, math.min, math.sqrt, math.atan2, math.clamp
Kerb.ROAD, Kerb.TOP, Kerb.LOW = -0.1, 0.8, -0.45 -- дорога, верх бордюра, снег между ним и двором
Kerb.NEAR, Kerb.FAR = -8, -11 -- бордюр
Kerb.LINE = -25 -- где стоит упряжка
Kerb.G = 196.2 -- тяжесть та же, что у прыжка верхом
local DECK, AISLE = 0.35, 0.05 -- помост под гнёздами и проход к настилу
Kerb.DEEP = Yard.TO -- за этой чертой настил
local SIDE, NEST = 31, 2.9 -- край двора и полгнезда
-- Кто перемахивает бордюр. Остальные переступают его на ходу, как и под седлом: они тяжёлые, коротконогие или ходят, а не скачут. Парящие проплывают над ним.
-- Список сверен с src/client/mounts: у мамонта прыжок 0,35 роста и только по команде, цератопс и кобра не прыгают совсем.
Kerb.LEAP = { storm_wolf = true, frost_jerboa = true, snow_markhor = true, spirit_stag = true, sun_lion = true, night_panther = true, celestial_qilin = true, ember_tarsier = true } :: { [string]: boolean }

-- Общая дорожка на настиле, боком к двору: зверь бежит к старту трассы. Числа модели (tools/sculpt/kit_mill.py) при k = 1: полотно на высоте TALL
-- от LAST до FIRST вдоль бега, сзади заход до FOOT, борта с WIDE.
export type Mill = { x: number, z: number, dir: number, k: number }
local TALL, LAST, FOOT, WIDE = 2.2, -8.5, -12.7, 4
-- Во сколько раз крупнее модели: по самому большому зверю игрока. Он на ней и бежит, и разворачивается, хвостом и мордой арку не задевая.
function Kerb.fit(list: { any }): number
	local k = 1.1
	for _, one in list do
		local b = Walk.body(one.s, one.k)
		k = max(k, b.w / 3.8, (b.nose + 0.9 * b.back) / 12.4, (b.tail + 0.9 * b.back) / 13.6)
	end
	return min(1.9, math.ceil(k * 20 - 0.01) / 20)
end
function Kerb.mill(side: number, k: number): Mill
	return { x = side * 8, z = Yard.TO + 18.5, dir = side, k = k }
end
-- Где на полотне бежит этот зверь: на столько вперёд от середины.
function Kerb.stand(m: Mill, b: Walk.Body): number
	return max(0.9 * b.back - 7.4 * m.k, min(3.7 * m.k - b.nose, 6.2 * m.k - b.tail, 0.3 * m.k)) -- перед мордой место лакомству
end
-- Высота над настилом: заход и полотно.
local function deck(m: Mill?, x: number, z: number): number
	if m and abs(z - m.z) < WIDE * m.k then
		local u = (x - m.x) * m.dir / m.k
		if u > FOOT and u < 7.6 then
			return DECK + TALL * m.k * min(1, (u - FOOT) / (LAST - FOOT))
		end
	end
	return DECK
end

-- Гнёзда стоят со стороны прохода. Здесь s: x, отсчитанный в их сторону. Где кончается их помост.
local function edge(slots: number): number
	return 38 - 10.5 * slots - 5.25
end
function Kerb.land(side: number, slots: number, F: Walk.Field?, mill: Mill?): (number, number) -> number -- F: и верх невысоких вещей, кто через них лезет
	local e = edge(slots)
	return function(x: number, z: number): number
		if z >= Yard.TO then
			return deck(mill, x, z)
		elseif z >= 0 and abs(x) < SIDE + 0.5 then
			if F then
				local top = 0
				for _, o in Walk.near(F, x, z) do
					if o.h <= Kerb.CLIMB and o.h > top and abs(x - o.x) < o.hx and abs(z - o.z) < o.hz then
						top = o.h
					end
				end
				return top
			end
			return 0
		elseif z <= Kerb.FAR then
			return Kerb.ROAD
		elseif z <= Kerb.NEAR then
			return Kerb.TOP
		end
		local s = -side * x
		if z > -7.8 and z < -0.2 and s > e and s < 32.7 then
			return DECK
		end
		return if s > 32.3 and s < 41.7 then AISLE else Kerb.LOW
	end
end
export type Point = { number } -- x, z
-- Сетка от дороги до дальнего забора: сколько от каждого места до ближайшей вещи, гнезда или ограды.
export type Ground = { D: { number }, T: { number } } -- T: то же до высоких вещей: через них не перелезть
local STEP, X0, Z0 = 1.5, -43.5, -13.5
local W, H = 59, math.ceil((Yard.TO + 1 - Z0) / STEP) + 1
local CAP, DEAR, WALL, RING = 13, 140, 300, 420
Kerb.CLIMB = 4.5 -- вещь не выше этого зажатый зверь переступает, опираясь на неё
local function spot(k: number): (number, number)
	return X0 + (k - 1) % W * STEP, Z0 + (k - 1) // W * STEP
end
local function cell(x: number, z: number): number
	return clamp(math.floor((z - Z0) / STEP + 0.5), 0, H - 1) * W + clamp(math.floor((x - X0) / STEP + 0.5), 0, W - 1) + 1
end
local known: { [any]: { [string]: Ground } } = setmetatable({}, { __mode = "k" }) :: any
function Kerb.ground(side: number, slots: number, F: Walk.Field): Ground
	local key = `{side}{slots}`
	known[F] = known[F] or {}
	local old = known[F][key]
	if old then
		return old
	end
	local D = table.create(W * H, CAP)
	local T = table.create(W * H, CAP)
	local function put(x0: number, x1: number, z0: number, z1: number, low: boolean?)
		for iz = max(0, math.ceil((z0 - CAP - Z0) / STEP)), min(H - 1, math.floor((z1 + CAP - Z0) / STEP)) do
			local z = Z0 + iz * STEP
			local b = max(z0 - z, z - z1)
			for ix = max(0, math.ceil((x0 - CAP - X0) / STEP)), min(W - 1, math.floor((x1 + CAP - X0) / STEP)) do
				local x = X0 + ix * STEP
				local a = max(x0 - x, x - x1)
				local d = if a > 0 and b > 0 then sqrt(a * a + b * b) else max(a, b)
				local k = iz * W + ix + 1
				D[k] = min(D[k], d)
				T[k] = if low then T[k] else min(T[k], d)
			end
		end
	end
	for _, o in F.boxes do
		Walk.rest()
		put(o.x - o.hx, o.x + o.hx, o.z - o.hz, o.z + o.hz, o.h <= Kerb.CLIMB)
	end
	local e = edge(slots)
	if e + SIDE > 12 then
		put(if side > 0 then -32.7 else e, if side > 0 then -e else 32.7, -7.8, -0.2)
	else -- гнёзда во всю ширину: кто уже, тот пройдёт по помосту между ними
		for i = 1, slots do
			local x = -side * (38 - 10.5 * i)
			put(x - NEST, x + NEST, -4 - NEST, -4 + NEST, true)
		end
	end
	for way = -1, 1, 2 do
		put(if way > 0 then 30.2 else -32, if way > 0 then 32 else -30.2, 14, Yard.TO)
		put(if way > 0 then 42 else -60, if way > 0 then 60 else -42, Kerb.NEAR, Yard.TO)
		put(if way > 0 then 8 else -32, if way > 0 then 32 else -8, Yard.TO - 2.2, Yard.TO) -- посередине калитка на настил
	end
	known[F][key] = { D = D, T = T }
	return known[F][key]
end
-- Расстояние до ближайшей преграды и куда от неё.
local function off(G: Ground, x: number, z: number): (number, number, number)
	local u, v = clamp((x - X0) / STEP, 0, W - 1.001), clamp((z - Z0) / STEP, 0, H - 1.001)
	local i, j = math.floor(u), math.floor(v)
	u -= i
	v -= j
	local k = j * W + i + 1
	local a, b, c, d = G.D[k], G.D[k + 1], G.D[k + W], G.D[k + W + 1]
	return (a * (1 - u) + b * u) * (1 - v) + (c * (1 - u) + d * u) * v, ((b - a) * (1 - v) + (d - c) * v) / STEP, ((c - a) * (1 - u) + (d - b) * u) / STEP
end
Kerb.off = off

local WAY, PRICE, SIDEWAYS = { 1, -1, W, -W, W + 1, W - 1, 1 - W, -W - 1 }, { 10, 10, 10, 10, 14, 14, 14, 14 }, { 1, -1, 0, 0, 1, -1, 1, -1 }
-- Из двора на дорогу, back: через заднюю калитку на настил. Ближе к вещам дороже, сквозь вещь совсем дорого, но дойдёт всегда.
-- Один поток на зверя, выходов из него сколько угодно: thread(goal), goal: к какому x ему потом.
local rings: { { number } } = {}
for i = 1, RING do
	rings[i] = {}
end
function Kerb.search(side: number, slots: number, F: Walk.Field, b: Walk.Body, x: number, z: number, back: boolean?): (number) -> { Point }
	local G = Kerb.ground(side, slots, F)
	local D, T, wide, round, half = G.D, G.T, b.w + 0.4, max(b.w + 0.6, b.R * 0.75), b.w * 0.75
	local last, thin = if back then H - 1 else 0, b.w * 0.6
	local cost, prev = table.create(W * H, math.huge), table.create(W * H, 0)
	local from = cell(x, z)
	cost[from] = 0
	table.insert(rings[1], from)
	local left, now, stop = 1, 0, math.huge
	while left > 0 do
		local list = rings[now % RING + 1]
		if now < stop then
			local i = 1
			while i <= #list do
				local k = list[i]
				i += 1
				left -= 1
				if cost[k] ~= now then
					continue
				end
				local col, row = (k - 1) % W, (k - 1) // W
				if row == last then
					stop = min(stop, now + 140) -- дальше этого обходить незачем
					continue
				end
				for j = 1, 8 do
					local n = k + WAY[j]
					if n < 1 or n > W * H or col == 0 and SIDEWAYS[j] < 0 or col == W - 1 and SIDEWAYS[j] > 0 then
						continue
					end
					local d = D[n]
					local c = now + PRICE[j]
					if d < round + 2 then
						c += if T[n] < thin then WALL elseif d < half then DEAR elseif d < wide then 45 elseif d < round then 12 else 3
					end
					if c < cost[n] then
						cost[n], prev[n] = c, k
						local q = rings[c % RING + 1]
						q[#q + 1] = n
						left += 1
					end
				end
			end
		else
			left -= #list
		end
		table.clear(list)
		now += 1
	end
	return function(goal: number): { Point }
		local best, low = from, math.huge
		for k = last * W + 1, last * W + W do
			local full = cost[k] + abs(X0 + (k - 1) % W * STEP - goal) * 1.6
			if full < low then
				best, low = k, full
			end
		end
		local raw, k = {}, best
		while k ~= 0 do
			table.insert(raw, k)
			k = prev[k]
		end
		local n = #raw
		local xs, zs, keep = { x }, { z }, { 0 }
		for i = 2, n do
			local at = raw[n + 1 - i]
			xs[i], zs[i] = spot(at)
			keep[i] = min(D[at], round)
		end
		-- Натянутая нитка: ломаная по клеткам выпрямляется, а от вещей её отжимает.
		for _ = 1, 36 do
			for i = 2, n - 1 do
				local px, pz = (xs[i] + (xs[i - 1] + xs[i + 1]) * 1.5) / 4, (zs[i] + (zs[i - 1] + zs[i + 1]) * 1.5) / 4
				local d, gx, gz = off(G, px, pz)
				if d < keep[i] then
					local len = max(0.3, sqrt(gx * gx + gz * gz))
					px += gx / len * (keep[i] - d) * 0.6
					pz += gz / len * (keep[i] - d) * 0.6
				end
				if i == n - 1 or not back and zs[i] < Kerb.NEAR + 1 then -- через бордюр прямо
					px = xs[i + 1]
				end
				xs[i], zs[i] = px, pz
			end
		end
		local way: { Point } = {}
		for i = 1, n do
			way[i] = { xs[i], zs[i] }
		end
		return way
	end
end
function Kerb.out(side: number, slots: number, F: Walk.Field, b: Walk.Body, x: number, z: number, goal: number, back: boolean?): { Point }
	return Kerb.search(side, slots, F, b, x, z, back)(goal)
end

-- Насколько два зверя зашли друг в друга: самое глубокое место. Хвост, грива и морда тоже тело.
function Kerb.clash(a: Walk.Body, x: number, z: number, w: number, b: Walk.Body, x2: number, z2: number, w2: number): number
	local far = sqrt((x - x2) ^ 2 + (z - z2) ^ 2)
	if far > a.R + b.R then
		return a.R + b.R - far
	end
	local s, c, s2, c2 = math.sin(w), math.cos(w), math.sin(w2), math.cos(w2)
	local deep = -math.huge
	for _, p in a.discs do
		local px, pz = x + s * p[1], z + c * p[1]
		for _, q in b.discs do
			deep = max(deep, p[2] + q[2] - sqrt((px - x2 - s2 * q[1]) ^ 2 + (pz - z2 - c2 * q[1]) ^ 2))
		end
	end
	return deep
end

-- Кривая по ломаной: углы срезаны, идёт с равным шагом.
export type Trail = { x: { number }, z: { number }, s: { number }, long: number, hops: { { number } } } -- hops: с какого по какой stud летит и насколько высоко
local GRAIN = 0.5
function Kerb.trail(points: { Point }, soft: number): Trail
	local xs, zs = { points[1][1] }, { points[1][2] }
	for i = 2, #points do
		local ax, az, bx, bz = points[i - 1][1], points[i - 1][2], points[i][1], points[i][2]
		local d = sqrt((bx - ax) ^ 2 + (bz - az) ^ 2)
		local n = max(1, math.ceil(d / GRAIN))
		for k = 1, n do
			table.insert(xs, ax + (bx - ax) * k / n)
			table.insert(zs, az + (bz - az) * k / n)
		end
	end
	local n = #xs
	for _ = 1, 3 do -- трижды среднее по соседям: вместо угла дуга
		local sx, sz = table.create(n + 1, 0), table.create(n + 1, 0)
		for i = 1, n do
			sx[i + 1], sz[i + 1] = sx[i] + xs[i], sz[i] + zs[i]
		end
		local nx, nz = table.create(n, 0), table.create(n, 0)
		for i = 1, n do
			local r = min(math.floor(soft / GRAIN / 2), i - 1, n - i)
			nx[i], nz[i] = (sx[i + r + 1] - sx[i - r]) / (2 * r + 1), (sz[i + r + 1] - sz[i - r]) / (2 * r + 1)
		end
		xs, zs = nx, nz
	end
	local s = table.create(n, 0)
	for i = 2, n do
		s[i] = s[i - 1] + sqrt((xs[i] - xs[i - 1]) ^ 2 + (zs[i] - zs[i - 1]) ^ 2)
	end
	return { x = xs, z = zs, s = s, long = s[n], hops = {} }
end
-- Место и поворот на s-м stud.
function Kerb.at(t: Trail, s: number): (number, number, number)
	local list = t.s
	local lo, hi = 1, #list
	while hi - lo > 1 do
		local mid = (lo + hi) // 2
		if list[mid] <= s then
			lo = mid
		else
			hi = mid
		end
	end
	local w = list[hi] - list[lo]
	local u = if w > 1e-6 then clamp((s - list[lo]) / w, 0, 1) else 0
	local function turn(i: number): number
		local a, b = max(1, i - 2), min(#list, i + 2)
		return atan2(-(t.x[b] - t.x[a]), -(t.z[b] - t.z[a]))
	end
	local one, two = turn(lo), turn(hi)
	return t.x[lo] + (t.x[hi] - t.x[lo]) * u, t.z[lo] + (t.z[hi] - t.z[lo]) * u, one + Walk.wrap(two - one) * u
end
-- Из калитки на дорожку: за её хвостом широкая дуга, дальше по заходу прямо на полотно. Возвращает точки после калитки и насколько срезать угол.
function Kerb.climb(m: Mill, b: Walk.Body): ({ Point }, number)
	local soft = clamp(b.R * 0.9, 5, 11)
	local foot = m.x + m.dir * FOOT * m.k
	local far = foot - m.dir * (1.5 + soft * 0.75)
	local gate = -m.dir * clamp(7.6 - b.w, 1, 5)
	return { { gate, Yard.TO - 2 }, { gate, Yard.TO + 2.5 }, { far, m.z - clamp(soft * 0.95, 7, 9.5) }, { far, m.z }, { foot, m.z }, { m.x + m.dir * Kerb.stand(m, b), m.z } }, soft
end
-- Лёгкий запрыгивает на полотно поверх захода и так же спрыгивает. s: где на кривой прыжок, считается по месту.
function Kerb.vault(t: Trail, m: Mill, b: Walk.Body, v: number)
	local one, two = nil :: number?, 0
	for i, x in t.x do
		local u = (x - m.x) * m.dir
		if abs(t.z[i] - m.z) < 1 and u > FOOT * m.k - 1.5 and u < LAST * m.k + 1.2 then
			one = one or t.s[i]
			two = t.s[i]
		end
	end
	if one and two > one + 2 then
		local long = two - one
		table.insert(t.hops, { one, two, clamp(Kerb.G * (long / v) ^ 2 / 8, clamp(0.25 * b.tall, 1.4, 2.6), 4.5) })
	end
end
-- Где на кривой бордюр. Кто прыгает, отрывается до него, летит столько, сколько велит тяжесть, и садится за ним.
function Kerb.hop(t: Trail, b: Walk.Body, v: number)
	local first, last = nil :: number?, 0
	for i, z in t.z do
		if z < Kerb.NEAR and z > Kerb.FAR then
			first = first or t.s[i]
			last = t.s[i]
		end
	end
	if first then
		local up = Kerb.TOP - Kerb.LOW + clamp(0.3 * b.tall, 1.8, 3.2)
		local half = v * sqrt(2 * up / Kerb.G)
		local mid = (first + last) / 2
		if mid - half > 0.5 and mid + half < t.long - 0.5 then
			table.insert(t.hops, { mid - half, mid + half, up })
		end
	end
end
-- Зажат вещами: лёгкий перелетает ту, что на пути, не выше, чем нужно ей и силе тяжести. Тяжёлый протискивается.
function Kerb.over(t: Trail, G: Ground, F: Walk.Field, b: Walk.Body, v: number)
	local from: number? = nil
	for i = 1, #t.s do
		local deep = t.z[i] > 1 and i < #t.s and off(G, t.x[i], t.z[i]) < b.w * 0.5
		if deep and not from then
			from = t.s[i]
		elseif not deep and from then
			local one, two = from - 1.5, t.s[i] + 1.5
			from = nil
			if one < 1 or two > t.long - 1 then
				continue
			end
			local top = 0
			for s = one, two, 0.75 do
				local x, z = Kerb.at(t, s)
				for _, o in F.boxes do
					if abs(x - o.x) < o.hx + b.w * 0.6 and abs(z - o.z) < o.hz + b.w * 0.6 then
						top = max(top, o.h)
					end
				end
			end
			if top > 0.6 and top < 9 then
				local need = top + clamp(0.3 * b.tall, 1.8, 3.2)
				local half = max((two - one) / 2, v * sqrt(2 * need / Kerb.G))
				local mid = (one + two) / 2
				local a, c = max(0.5, mid - half), min(t.long - 0.5, mid + half)
				local last = t.hops[#t.hops]
				if last and last[2] > a - 3 then
					last[2], last[3] = c, max(last[3], need)
				else
					table.insert(t.hops, { a, c, need })
				end
			end
		end
	end
end

-- Высота тела на каждом шаге кривой: между передними и задними ногами, без ступеней.
function Kerb.rise(t: Trail, b: Walk.Body, land: (number, number) -> number): (number) -> number
	local n = #t.s
	local raw = table.create(n, 0)
	for i = 1, n do
		raw[i] = land(t.x[i], t.z[i])
	end
	local r = max(2, math.floor(min(b.front, b.back) * 0.7 / GRAIN))
	for _ = 1, 2 do
		local out = table.create(n, 0)
		for i = 1, n do
			local all = 0
			for k = i - r, i + r do
				all += raw[clamp(k, 1, n)]
			end
			out[i] = all / (2 * r + 1)
		end
		raw = out
	end
	return function(s: number): number
		local u = clamp(s / max(t.long, 1e-3) * (n - 1) + 1, 1, n)
		local i = min(math.floor(u), n - 1)
		if n < 2 then
			return raw[1]
		end
		return raw[i] + (raw[i + 1] - raw[i]) * (u - i)
	end
end

-- Ход по кривой: трогается, бежит ровно и, если велено, встаёт. Возвращает stud на секунде t и сколько всего секунд.
function Kerb.pace(long: number, v: number, go: number, stop: number): ((number) -> number, number)
	local a, b = v * v / 2 / go, if stop > 0 then v * v / 2 / stop else 0
	if a + b > long then
		local k = sqrt(long / (a + b))
		v, a, b = v * k, a * k * k, b * k * k
	end
	local ta, tb = v / go, if stop > 0 then v / stop else 0
	local mid = (long - a - b) / v
	local all = ta + mid + tb
	return function(t: number): number
		if t <= 0 then
			return 0
		elseif t < ta then
			return go * t * t / 2
		elseif t < ta + mid or stop <= 0 then
			return a + (t - ta) * v
		elseif t < all then
			return long - stop * (all - t) ^ 2 / 2
		end
		return long
	end, all
end
-- Тот же ход, но в крутом повороте сбавляет: бежит по дуге не быстрее, чем успевает повернуться (spin, рад/с), и тормозит до неё, а не в ней.
-- В прыжке скорость одна от толчка до касания.
local BRAKE = 40
function Kerb.turns(t: Trail, v: number, go: number, stop: number, spin: number): ((number) -> number, number)
	local n = #t.s
	if n < 8 or t.long < 1 then
		return Kerb.pace(t.long, v, go, stop)
	end
	local top = table.create(n, v)
	local tight = false
	local function yaw(i: number): number
		local a, b = max(1, i - 2), min(n, i + 2)
		return atan2(-(t.x[b] - t.x[a]), -(t.z[b] - t.z[a]))
	end
	for i = 2, n - 1 do
		local long = t.s[i + 1] - t.s[i - 1]
		if long > 0.05 then
			local most = spin * long / max(1e-3, abs(Walk.wrap(yaw(i + 1) - yaw(i - 1))))
			if most < v then
				top[i], tight = max(most, 0.35 * v), true
			end
		end
	end
	if not tight then
		return Kerb.pace(t.long, v, go, stop)
	end
	for _, hop in t.hops do
		local least = v
		for i = 1, n do
			least = if t.s[i] >= hop[1] - 0.5 and t.s[i] <= hop[2] + 0.5 then min(least, top[i]) else least
		end
		for i = 1, n do
			top[i] = if t.s[i] >= hop[1] - 0.5 and t.s[i] <= hop[2] + 0.5 then least else top[i]
		end
	end
	top[1] = 0
	if stop > 0 then
		top[n] = 0
	end
	for i = 2, n do
		top[i] = min(top[i], sqrt(top[i - 1] ^ 2 + 2 * go * (t.s[i] - t.s[i - 1])))
	end
	for i = n - 1, 1, -1 do
		top[i] = min(top[i], sqrt(top[i + 1] ^ 2 + 2 * (if t.s[i] > t.long - v * v / 2 / max(stop, 1) and stop > 0 then stop else BRAKE) * (t.s[i + 1] - t.s[i])))
	end
	local at = table.create(n, 0)
	for i = 2, n do
		at[i] = at[i - 1] + 2 * (t.s[i] - t.s[i - 1]) / max(top[i] + top[i - 1], 0.05)
	end
	local all = at[n]
	return function(c: number): number
		if c <= 0 then
			return 0
		elseif c >= all then
			return if stop > 0 then t.long else t.long + (c - all) * top[n]
		end
		local lo, hi = 1, n
		while hi - lo > 1 do
			local mid = (lo + hi) // 2
			if at[mid] <= c then
				lo = mid
			else
				hi = mid
			end
		end
		local u = c - at[lo]
		local d = at[hi] - at[lo]
		return t.s[lo] + top[lo] * u + (if d > 1e-6 then (top[hi] - top[lo]) * u * u / d / 2 else 0)
	end, all
end
function Kerb.spin(b: Walk.Body): number -- поворот на бегу, рад/с
	return clamp(b.whirl * 2, 2.8, 4.6)
end
function Kerb.run(b: Walk.Body): number -- домой и к саням бегут резвее, чем по двору
	return clamp(b.run * 1.4, 12, 22)
end

-- Упряжка у двора: крупные по одному, остальные парами. Кто первый в паре, тот ближе к двору. list от саней вперёд.
local WIDE = 9
function Kerb.rows(list: { { role: string, body: Walk.Body } }): { { any } }
	local rows, i = {}, 1
	while list[i] do
		local a, b = list[i], list[i + 1]
		if b ~= nil and a.body.w * 2 < WIDE and b.body.w * 2 < WIDE then
			table.insert(rows, { a, b })
			i += 2
		else
			table.insert(rows, { a })
			i += 1
		end
	end
	return rows
end
-- Кто где стоит: тихоходы у самых саней, резвые впереди. Их и отпускают первыми, и никто никого не догоняет.
function Kerb.before(a: Walk.Body, b: Walk.Body, tie: boolean): boolean
	local u, v = Kerb.run(a), Kerb.run(b)
	return if abs(u - v) > 0.2 then u < v elseif a.tall ~= b.tall then a.tall > b.tall else tie
end
-- Отпускают с головы: задним передние загородили бы дорогу.
function Kerb.order(list: { { role: string, body: Walk.Body } }): { string }
	local out, rows = {}, Kerb.rows(list)
	for i = #rows, 1, -1 do
		for _, one in rows[i] do
			table.insert(out, one.role)
		end
	end
	return out
end
Kerb.HALT = 1.1 -- полотно останавливается
function Kerb.whirl(b: Walk.Body): number -- разворот на полотне
	return clamp(b.whirl * 2, 2.6, 6)
end
Kerb.FIRST, Kerb.NEXT = 0.55, 0.35 -- отпустили: через столько срывается первый и ещё через столько каждый следующий
-- Где селить n-го из many: первые уходят вглубь, последние остаются у входа, и никто никому не поперёк.
-- Крупный встаёт ближе к ограде, чтобы середина двора оставалась свободной.
function Kerb.seat(n: number, many: number, b: Walk.Body): (number, number)
	local x = math.clamp(5 + b.R, 10, 18)
	return if n % 2 == 1 then -x else x, min(66, 16 + 52 * (many - n) / max(many - 1, 3))
end
-- Пока не вбежит последний, остальные стоят, где встали: чужую дорогу они не знают.
function Kerb.calm(many: number): number
	return Kerb.FIRST + Kerb.NEXT * many + 5
end
-- За сколько секунд зверь добежит до места (x, z), с запасом: из упряжки n-м отпущенным, с дороги, с настила, от гнезда. Мест у сервера два числа, остальное знает экран.
function Kerb.need(door: number, b: Walk.Body, x: number, z: number, n: number?): number
	local v = Kerb.run(b)
	if n then
		return Kerb.FIRST + Kerb.NEXT * (n - 1) + (34 + 1.15 * (z - Kerb.LINE) + abs(x) * 0.3) / v + 0.7 + min(1.8, (n - 1) * 0.6) -- задним приходится пропускать передних
	elseif door == Walk.DOOR.deck then
		return (Yard.TO + 48 + b.R * 2 - z + abs(x) * 0.5) / v + Kerb.HALT + math.pi / Kerb.whirl(b) + 0.9 -- с дорожки: полотно встало, развернулся, сбежал
	elseif door == Walk.DOOR.nest then
		return (18 + z + abs(x) * 0.5) / v + 0.9
	end
	return (70 + z + abs(x) * 0.5) / v + 0.9
end
return Kerb
