--!strict
--!native
--!optimize 2
-- Пути зверей по двору, где игрок сам расставил вещи. Сервер считает план вперёд, а где зверь в секунду T, у сервера и у всех экранов решает одна Walk.place.
-- Система двора как в Shared/Yard. Вещи: прямоугольники по клеткам (Shared/Decor), тело: круги вдоль туловища и хвоста.
-- Зверь встаёт только там, откуда сможет уйти, и отрезок принимается, если за всё его время никто никого не задел.
local Decor = require(script.Parent.Decor)
local Reach = require(script.Parent.Reach)
local Yard = require(script.Parent.Yard)
local Walk = {}

local abs, min, max, sqrt, floor, ceil, sin, cos, atan2, pi, clamp = math.abs, math.min, math.max, math.sqrt, math.floor, math.ceil, math.sin, math.cos, math.atan2, math.pi, math.clamp
local TAU = 2 * pi
local LONG = Yard.TO -- глубина двора
local STEP, W, H = 1.75, 37, floor(LONG / 1.75 + 0.5) + 1 -- точки сетки по полклетки: середина любого прохода попадает на точку
local N = W * H
local CAP = 14 -- дальше расстояние до вещей не считается
local REACH = 18 -- длиннее этого тел не бывает
local GAP, ROOM = 0.15, 0.4 -- запас до вещи и до соседа
local DT, TICK = 0.15, 0.05 -- шаг точек пути и шаг времени в записи
Walk.SIDE, Walk.FROM, Walk.TO, Walk.GATE = 29.2, 2, LONG - 2.4, 8 -- до забора; GATE: половина калитки
Walk.PAD = LONG - 9 -- где стоит гость из упряжки: z площадки у калитки

export type Box = { x: number, z: number, hx: number, hz: number, h: number, t: Decor.Thing?, i: number }
export type Body = { front: number, nose: number, cheek: number, back: number, tail: number, w: number, tall: number, leg: number, R: number, mass: number, discs: { { number } }, speed: number, run: number, spin: number, whirl: number, acc: number, sink: number, set: number }
type Point = { number }
export type Leg = {
	how: string, a: number, b: number, -- walk, run, back, leap: с какой по какую секунду
	x: { number }, z: { number }, w: { number }, open: boolean?, -- точки сплайна через DT. open: отрезок оборван на ходу
	up: number, soar: boolean?, -- прыжок: высота; soar: сперва вверх, потом вперёд
	qx: number?, qz: number?, trail: { Point }?, since: number?, stuck: number?, -- только у сервера: куда после него пятиться; since: когда решено, раньше этого не отменяют: на него уже рассчитывают соседи; stuck: с какой секунды до него не было дороги
}
export type Act = { act: string, a: number, b: number, cx: number, cz: number, x: number, z: number, since: number?, trip: { Point }?, whole: boolean?, fan: boolean? } -- trip, whole, fan: только у сервера, см. Goal. cx, cz: клетка вещи (-1: не у вещи), x z: куда смотрит
export type Track = { role: string, s: string, m: string, g: string, n: number, k: number, body: Body, legs: { Leg }, acts: { Act }, x: number, z: number, w: number, from: number, cur: number? } -- n, k: гость: который в упряжке и во сколько раз крупнее

-- Своя мера каждого вида: нос, круп, конец хвоста, полширины, рост, длина ноги (0: летает). Рост десятого уровня, как во дворе.
local SIZE: { [string]: { number } } = {
	storm_wolf = { 5.28, 5.97, 7.72, 2.41, 11.32, 5.45 },
	moss_shoebill = { 1.7, 1.77, 1.77, 1.22, 7.26, 3.74 },
	frost_jerboa = { 2.2, 1.95, 4.71, 1.65, 5.91, 2.78 },
	snow_markhor = { 4.67, 3.85, 3.85, 1.48, 7.26, 3.89 },
	frost_narwhal = { 5.68, 8.22, 8.22, 5.16, 7.75, 0 },
	frost_mammoth = { 8.59, 4.89, 5.06, 2.56, 11.32, 4.67 },
	leaf_pangolin = { 2.85, 1.56, 3.97, 1.49, 5.91, 2.51 },
	grove_tortoise = { 6.58, 4.31, 4.31, 2.95, 8.37, 3.36 },
	spirit_stag = { 4.26, 5.06, 6.01, 2.1, 11.32, 6.58 },
	lava_babirusa = { 5.05, 4.1, 4.58, 1.72, 7.26, 3.86 },
	candy_baku = { 8.65, 3.37, 4.07, 1.73, 7.26, 3.37 },
	sun_lion = { 5.29, 6.28, 8.63, 2.68, 11.32, 5.22 },
	ember_tarsier = { 1.96, 1.9, 3.28, 2.38, 5.91, 1.91 },
	night_panther = { 5.52, 5.32, 8.59, 2.3, 8.88, 4.39 },
	dune_ammit = { 4.29, 4.25, 7.27, 2.28, 8.88, 3.96 },
	celestial_qilin = { 6.03, 6.2, 7.98, 2.89, 14.57, 7.87 },
	yeti_king = { 10.6, 6.64, 6.64, 9.28, 14.57, 4.71 },
	sand_moloch = { 3.95, 3.26, 5.43, 3.47, 5.91, 2.76 },
	crystal_dimetrodon = { 6.02, 4.12, 8.53, 2.89, 8.88, 3.98 },
	void_tarasque = { 11.1, 9.93, 12.57, 6.98, 14.57, 5.9 },
	magma_therizino = { 2.73, 2.06, 2.69, 3.26, 8.88, 3.04 },
	dune_secretary = { 2.51, 1.77, 3.14, 1.18, 7.26, 4.17 },
	shroom_armadillo = { 3.68, 3.14, 4.43, 2.13, 5.91, 2.97 },
	phoenix = { 4.11, 2.81, 6.49, 1.82, 11.32, 4.38 },
	nebula_quetzal = { 2.78, 2.12, 5.04, 1.33, 8.88, 3.37 },
	inferno_dragon = { 4.44, 2.92, 8.77, 2.36, 11.32, 3.78 },
	toxic_hydra = { 4.75, 5.27, 9.76, 5.33, 11.32, 4.5 },
	toxic_angler = { 1.37, 4.37, 5.54, 2.17, 7.26, 0 },
	moon_moth = { 2.42, 2.37, 3.5, 1.08, 5.91, 0 },
	crystal_nautilus = { 1.35, 2.28, 2.28, 1.54, 5.91, 0 },
	prism_mantis = { 5.35, 5.69, 5.69, 3.39, 7.26, 2.68 },
	candy_glaucus = { 4.03, 3.08, 5.72, 2.51, 5.05, 0 },
	candy_hippocampus = { 4.01, 1.63, 4.84, 1.74, 8.88, 0 },
	candy_kraken = { 3.7, 3.36, 3.36, 3.48, 11.32, 0 },
	crystal_dragon = { 5.78, 7.05, 7.05, 5.64, 11.32, 0 },
	astral_leviathan = { 5.33, 10.6, 10.6, 6.17, 11.1, 0 },
	star_anomalocaris = { 8.37, 5.48, 5.48, 2.04, 7.26, 0 },
	walrus_pup = { 7.9, 7.1, 8.5, 4.6, 9.69, 3.2 },
	prism_ceratops = { 7.2, 4.3, 8.1, 4.6, 11.32, 3.7 },
	hoop_cobra = { 4.9, 5.6, 11.6, 4.3, 11.32, 0 },
	shatter_bull = { 5.7, 4.6, 7.6, 4.3, 11.32, 4.3 },
}
Walk.SIZE = SIZE
-- Морда у вещи: насколько вперёд от точки зверя выходит твёрдое (нос, клюв, бивни), когда он стоит и смотрит. Без усов, хобота, ушей и рогов.
-- Меряет сцена yardnose у 37 видов, мелких и выросших, у вещей до и после дела.
local SLOW: { [string]: boolean } = { grove_tortoise = true, void_tarasque = true, toxic_hydra = true, frost_mammoth = true, moss_shoebill = true, inferno_dragon = true } -- тяжёлые не скачут, а быстро идут
-- У этих бедро с голенью короткие, а дальше длинная стопа: ходят по ним, а не по всей ноге, иначе сустав за кадр проворачивается слишком далеко.
local LIMB: { [string]: number } = { dune_secretary = 1.95, moss_shoebill = 2.1, snow_markhor = 2.4, sand_moloch = 2.4, candy_baku = 2.7, crystal_dragon = 2.9 }
local NOSE: { [string]: number } = {
	storm_wolf = 6.7, moss_shoebill = 3.5, frost_jerboa = 2.9, snow_markhor = 5.6, frost_narwhal = 12.6, frost_mammoth = 11.5,
	leaf_pangolin = 4.7, grove_tortoise = 8.8, spirit_stag = 6.1, lava_babirusa = 7.5, candy_baku = 8.7, sun_lion = 7.1,
	ember_tarsier = 2.5, night_panther = 6.5, dune_ammit = 6.8, celestial_qilin = 8.2, yeti_king = 11.3, sand_moloch = 5.2,
	crystal_dimetrodon = 8.7, void_tarasque = 14.4, magma_therizino = 4.5, dune_secretary = 3.0, shroom_armadillo = 6.5, phoenix = 4.9,
	nebula_quetzal = 6.3, inferno_dragon = 5.2, toxic_hydra = 6.9, toxic_angler = 5.4, moon_moth = 3.1, crystal_nautilus = 4.0,
	prism_mantis = 7.1, candy_glaucus = 5.9, candy_hippocampus = 4.3, candy_kraken = 4.2, crystal_dragon = 10.6, astral_leviathan = 11.2,
	star_anomalocaris = 8.6, walrus_pup = 8.9, prism_ceratops = 11.4, hoop_cobra = 7.8, shatter_bull = 9.6,
}
Walk.NOSE = NOSE
-- На сколько дальше встать, когда подходит под 45 градусов: полширины головы, бивней, лап.
local CHEEK: { [string]: number } = {
	storm_wolf = 0.5, moss_shoebill = 0.5, frost_jerboa = 0.6, snow_markhor = 1.5, frost_narwhal = 0.5, frost_mammoth = 2.4,
	leaf_pangolin = 0.5, grove_tortoise = 0.5, spirit_stag = 0.5, lava_babirusa = 1.6, candy_baku = 1.3, sun_lion = 0.5,
	ember_tarsier = 2.1, night_panther = 0.9, dune_ammit = 0.5, celestial_qilin = 0.5, yeti_king = 1.8, sand_moloch = 0.9,
	crystal_dimetrodon = 0.5, void_tarasque = 0.6, magma_therizino = 1.1, dune_secretary = 0.5, shroom_armadillo = 1.0, phoenix = 0.5,
	nebula_quetzal = 0.5, inferno_dragon = 0.5, toxic_hydra = 4.2, toxic_angler = 0.5, moon_moth = 0.5, crystal_nautilus = 0.9,
	prism_mantis = 0.5, candy_glaucus = 0.5, candy_hippocampus = 0.5, candy_kraken = 0.6, crystal_dragon = 1.4, astral_leviathan = 0.5,
	star_anomalocaris = 0.5, walrus_pup = 1.4, prism_ceratops = 2.2, hoop_cobra = 1.2, shatter_bull = 1.4,
}
Walk.ACTS = { "look", "meet", "push", "climb", "enter", "pass", "step", "eat", "warm", "lie", "sniff", "peek", "sit", "listen", "scratch", "gone", "wait", "bowl" } -- wait: сидит перед хозяином и ждёт ласки
local GROUP: { [string]: string } = { food = "eat", light = "warm", rest = "lie", nature = "sniff", fence = "peek", home = "sit", pretty = "listen", play = "scratch" }
local KIND: { [string]: string } = { roll = "push", top = "climb", inside = "enter", under = "pass", flat = "step" }
-- Что зверь делает у вещи.
function Walk.act(id: string): string
	local it = Decor.items[id]
	return KIND[it.kind] or GROUP[it.group] or "look"
end

local function wrap(a: number): number
	return (a + pi) % TAU - pi
end
Walk.wrap = wrap
local function sm(u: number): number
	return u * u * (3 - 2 * u)
end

-- Свой счётчик случайных.
function Walk.rng(seed: number): (number?) -> number
	local s = seed % 2147483646 + 1
	return function(n: number?): number
		s = s * 16807 % 2147483647
		return if n then s % n + 1 else s / 2147483647
	end
end

---------------------------------------------------------------------------
-- Тело и двор
---------------------------------------------------------------------------
-- k: во сколько раз он крупнее десятого уровня. Великан считается уже себя: боком заденет вещь, зато во дворе уживаются 4–6 зверей, а не двое.
local TIGHT = 1.1
function Walk.body(s: string, k: number?): Body
	local d, u = SIZE[s] or SIZE.storm_wolf, k or 1
	if u > TIGHT then
		u = TIGHT + 0.4 * (u - TIGHT)
	end
	local front, back, tail, wide, tall, leg = d[1] * u, d[2] * u, d[3] * u, d[4] * u, d[5] * u, d[6] * u
	local discs: { { number } } = {}
	local a, c = wide - front, back - wide -- вдоль оси, вперёд отрицательное
	if a > c then
		a = (a + c) / 2
		c = a
	end
	local n = ceil((c - a) / (wide * 0.7))
	for i = 0, n do
		table.insert(discs, if n == 0 then { a, wide } else { a + (c - a) * i / n, sqrt(wide ^ 2 + ((c - a) / n / 2) ^ 2) })
	end
	local thin = 0.08 * tall
	if tail > back + 0.5 then
		local m = ceil((tail - back) / (thin * 1.2))
		for i = 1, m do
			table.insert(discs, { back - thin + (tail - back) * i / m, thin })
		end
	end
	local R = 0
	for _, o in discs do
		R = max(R, abs(o[1]) + o[2])
	end
	local mass = R -- без головы: от него ход, поворот и нрав
	local nose = max(discs[1][2] - discs[1][1], (NOSE[s] or 0) * u)
	if nose > front + 0.4 then -- голова уже тела
		local slim = min(wide, 0.09 * tall)
		local m = ceil((nose - front) / (slim * 1.2))
		for i = 1, m do
			table.insert(discs, { slim - front - (nose - front) * i / m, slim })
		end
		R = max(R, nose)
	end
	-- Шаг не длиннее двух ног в секунду, на месте крупный поворачивается медленнее: иначе лапы не успевают переступать.
	local limb = if LIMB[s] then LIMB[s] * u else 1e9
	return {
		front = front, nose = nose, cheek = (CHEEK[s] or 0) * u, back = back, tail = tail, w = wide, tall = tall, leg = leg, R = R, mass = mass, discs = discs,
		speed = min(if leg > 0 then clamp(leg * 1.9, 5, 9) else clamp(tall, 6, 9), max(4.6, limb * 2.6)), run = min(max(8.5, limb * (if s == "dune_secretary" then 6 else 4.8)),  if SLOW[s] then clamp(leg * 2.9, 8, 13) elseif leg > 0 then clamp(min(tall * 2.2, leg * 4.4), 10, 17) else clamp(tall * 2.2, 13, 17)),
		spin = clamp(16 / mass, 1.6, 3.4), whirl = clamp((if leg > 0 then 11 else 16) / mass, 1.1, 2.6), acc = clamp(46 / mass, 5, 13),
		sink = 0.2 + 0.02 * tall, set = 0.25 + 0.02 * tall,
	}
end

export type Field = { D: { number }, bucket: { { Box } }, boxes: { Box }, known: { [string]: any } } -- known: откуда и кому подойти к вещи
local B, BW, BH = 7, 9, ceil(LONG / 7)
local function far(o: Box, x: number, z: number): number -- расстояние до края вещи, внутри отрицательное
	local a, b = abs(x - o.x) - o.hx, abs(z - o.z) - o.hz
	if a > 0 then
		return if b > 0 then sqrt(a * a + b * b) else a
	end
	return if b > 0 then b else max(a, b)
end
local function edge(x: number, z: number): number -- посередине заднего забора калитка
	local side, back = Walk.GATE - abs(x), Walk.TO - z
	return min(Walk.SIDE - abs(x), z - Walk.FROM, if side <= 0 then back elseif back > 0 then sqrt(side * side + back * back) else side)
end
local function spot(k: number): (number, number)
	return (k - 1) % W * STEP - 31.5, (k - 1) // W * STEP
end
local function cell(x: number, z: number): number
	return clamp(floor(z / STEP + 0.5), 0, H - 1) * W + clamp(floor((x + 31.5) / STEP + 0.5), 0, W - 1) + 1
end
Walk.spot, Walk.cell = spot, cell

-- Твёрдые части вещей. По ровным ходят, под аркой проходят между опорами.
Walk.rest = function() end -- сервер отдаёт здесь кадр: одно решение бывает длиннее отведённого
local BOWL = Yard.BOWL
Walk.CRATE = 5.4 -- полстороны места под ящик на санях: круг в шесть шагов с запасом на тело
function Walk.boxes(list: { Decor.Thing }, crate: Vector3?): { Box }
	local out: { Box } = {}
	if crate then -- не вещь: t у него нет
		table.insert(out, { x = crate.X, z = crate.Z, hx = Walk.CRATE, hz = Walk.CRATE, h = 6, t = nil, i = 0 })
	end
	for i, t in list do
		local it = Decor.items[t.id]
		if it.kind == "flat" then
			continue
		end
		local w, d = Decor.size(t.id, t.r)
		local function box(cx: number, cz: number, w: number, d: number)
			table.insert(out, { x = (cx + w / 2) * 3.5 - 31.5, z = (cz + d / 2) * 3.5, hx = w * 1.75, hz = d * 1.75, h = it.tall or it.h, t = t, i = i })
		end
		if t.id == "arch" then
			box(t.cx, t.cz, 1, 1)
			box(t.cx + w - 1, t.cz + d - 1, 1, 1)
		else
			box(t.cx, t.cz, w, d)
		end
	end
	return out
end
local EDGE: { number } = table.create(N, 0)
for k = 1, N do
	EDGE[k] = if k > N - W then -1 else min(CAP, (edge(spot(k)))) -- по краю сетки пройти нельзя нигде, поэтому поток границ не проверяет
end
function Walk.field(boxes: { Box }): Field
	local D = table.clone(EDGE)
	local bucket: { { Box } } = table.create(BW * BH) :: any
	for i = 1, BW * BH do
		bucket[i] = {}
	end
	for _, o in boxes do
		Walk.rest()
		for iz = max(0, floor((o.z - o.hz - CAP) / STEP)), min(H - 1, ceil((o.z + o.hz + CAP) / STEP)) do
			local b = max(0, abs(iz * STEP - o.z) - o.hz)
			local row = iz * W + 1
			for ix = max(0, floor((o.x - o.hx - CAP + 31.5) / STEP)), min(W - 1, ceil((o.x + o.hx + CAP + 31.5) / STEP)) do
				local a = abs(ix * STEP - 31.5 - o.x) - o.hx
				local d = if a > 0 then (if b > 0 then sqrt(a * a + b * b) else a) else b
				if d < D[row + ix] then
					D[row + ix] = d
				end
			end
		end
		for bz = max(0, (o.z - o.hz - REACH) // B), min(BH - 1, (o.z + o.hz + REACH) // B) do
			for bx = max(0, (o.x - o.hx - REACH + 31.5) // B), min(BW - 1, (o.x + o.hx + REACH + 31.5) // B) do
				table.insert(bucket[bz * BW + bx + 1], o)
			end
		end
	end
	return { D = D, boxes = boxes, bucket = bucket, known = {} }
end
-- Весь двор: вещи, миска с мячом у входа и место саней с ящиком.
function Walk.land(list: { Decor.Thing }, crate: Vector3?): Field
	local boxes = Walk.boxes(list, crate)
	for _, at in { Yard.BOWL, Yard.TOY } do
		table.insert(boxes, { x = at.X, z = at.Z, hx = 1, hz = 1, h = 1.5, t = nil, i = 0 })
	end
	return Walk.field(boxes)
end
local function near(F: Field, x: number, z: number): { Box }
	return F.bucket[clamp(z // B, 0, BH - 1) * BW + clamp((x + 31.5) // B, 0, BW - 1) + 1]
end
Walk.near = near
local function exact(F: Field, x: number, z: number): number
	local d = min(CAP, edge(x, z))
	for _, o in near(F, x, z) do
		local a, b = abs(x - o.x) - o.hx, abs(z - o.z) - o.hz
		if a < d and b < d then
			local e = if a > 0 then (if b > 0 then sqrt(a * a + b * b) else a) elseif b > 0 then b else max(a, b)
			if e < d then
				d = e
			end
		end
	end
	return d
end
-- yaw 0 смотрит на дорогу (-z), ось назад: (sin yaw, cos yaw).
local function fits(F: Field, b: Body, x: number, z: number, yaw: number, gap: number?): boolean
	local k = cell(x, z)
	local cx, cz = spot(k)
	local room = gap or GAP
	if F.D[k] - sqrt((x - cx) ^ 2 + (z - cz) ^ 2) >= b.R + room then
		return true
	end
	local s, c = sin(yaw), cos(yaw)
	for _, d in b.discs do
		local px, pz, r = x + s * d[1], z + c * d[1], d[2] + room
		k = cell(px, pz)
		cx, cz = spot(k)
		if F.D[k] - abs(px - cx) - abs(pz - cz) < r and exact(F, px, pz) < r then
			return false
		end
	end
	return true
end
Walk.fits, Walk.exact = fits, exact

---------------------------------------------------------------------------
-- Где зверь в секунду T. Одна на всех: x, z, поворот, высота над снегом, tau прыжка (меньше 0 приседает, больше 1 гасит посадку), отрезок.
---------------------------------------------------------------------------
local function spline(c: { number }, i: number, a: number, b: number, d: number, e: number): number
	local n = #c
	return a * c[if i > 1 then i - 1 else 1] + b * c[i] + d * c[if i < n then i + 1 else n] + e * c[if i + 1 < n then i + 2 else n]
end
-- Доля пути и поворота в прыжке. soar: сперва вверх, у самой земли не сдвигается и не поворачивается.
local function arc(u: number, soar: boolean?): (number, number)
	if soar then
		local w = sm(clamp((u - 0.12) / 0.76, 0, 1))
		return w, w
	end
	return u, sm(u)
end
local function along(l: Leg, t: number): (number, number, number, number, number?)
	if l.how == "leap" then
		local u = clamp((t - l.a) / (l.b - l.a), 0, 1)
		local w, spin = arc(u, l.soar)
		return l.x[1] + (l.x[2] - l.x[1]) * w, l.z[1] + (l.z[2] - l.z[1]) * w, l.w[1] + (l.w[2] - l.w[1]) * spin, 4 * l.up * u * (1 - u), u
	end
	local many = floor((l.b - l.a) / DT + 0.5)
	local u = clamp((t - l.a) / DT, 0, many)
	local i = min(floor(u), many - 1)
	local f = u - i
	local g = 1 - f
	local a, b, c, d = g * g * g / 6, (3 * f * f * f - 6 * f * f + 4) / 6, (3 * f * f - 3 * f * f * f + 3 * f + 1) / 6, f * f * f / 6
	return spline(l.x, i + 1, a, b, c, d), spline(l.z, i + 1, a, b, c, d), spline(l.w, i + 1, a, b, c, d), 0, nil
end
function Walk.place(k: Track, t: number): (number, number, number, number, number?, Leg?)
	local legs = k.legs
	local n = #legs
	local i = k.cur or 1
	if i > n or i > 1 and legs[i].a > t then
		i = 1
	end
	while i < n and legs[i + 1].a <= t do
		i += 1
	end
	k.cur = i
	local l = legs[i]
	local sink = k.body.sink
	if not l or t < l.a then
		return k.x, k.z, k.w, 0, if l and l.how == "leap" and l.a - t < sink then (t - l.a) / sink else nil, nil
	end
	local x, z, w, y, tau = along(l, t)
	if t < l.b then
		return x, z, w, y, tau, l
	end
	-- Отрезок пройден: стоит на его конце. Перед прыжком приседает, после него гасит посадку.
	local next = legs[i + 1]
	if next and next.how == "leap" and next.a - t < sink then
		tau = (t - next.a) / sink
	else
		tau = if l.how == "leap" and t - l.b < k.body.set then 1 + (t - l.b) / k.body.set else nil
	end
	return x, z, w, 0, tau, nil
end
-- Чем он занят в эту секунду.
function Walk.doing(k: Track, t: number): Act?
	for i = #k.acts, 1, -1 do
		local a = k.acts[i]
		if t >= a.a then
			return if t < a.b then a else nil
		end
	end
	return nil
end
-- Есть ли он сейчас во дворе.
function Walk.here(k: Track, t: number): boolean
	local last = k.acts[#k.acts]
	return t >= k.from and not (last and last.act == "gone" and t >= last.a)
end
-- Ближайшая секунда не раньше t, когда никто не в прыжке: тогда двор можно остановить.
function Walk.calm(tracks: { Track }, t: number): number
	for _ = 1, 8 do
		local was = t
		for _, k in tracks do
			for _, l in k.legs do
				if l.how == "leap" and t > l.a - k.body.sink - 0.1 and t < l.b + k.body.set then
					t = l.b + k.body.set
				end
			end
		end
		if t == was then
			break
		end
	end
	return t
end

---------------------------------------------------------------------------
-- Запись плана строкой: "1|основа|зверь|зверь". Время от основы шагами 0,05 с, место и поворот по два знака.
-- Зверь: роль:вид:мутация:ступень:номер:рост: с какой секунды, поза, потом подряд отрезки и дела, у каждого своя буква:
-- w r b идёт, бежит, пятится (начало, сколько точек через 0,15 с, точки; заглавная: оборван на ходу), l L прыжок (начало, длится, высота, куда), a дело.
---------------------------------------------------------------------------
Walk.ease = 0 -- от 0 до 1: сервер не успевает считать (Paths), звери отдыхают дольше, а не стоят без плана
local REST = { "lie", "sit", "listen", "scratch" } -- спокойные дела на месте
local LEAD = 0.35 -- за столько новый план доходит до экранов. S.lag: и столько ещё занятый сервер его считает
local ABC = "0123456789abcdefghijklmnopqrstuvwxyzABCDEFGHIJKLMNOPQRSTUVWXYZ-_"
local CODE: { [number]: number } = {}
for i = 1, 64 do
	CODE[string.byte(ABC, i)] = i - 1
end
local function put(v: number, n: number): string
	v = clamp(floor(v + 0.5), 0, 64 ^ n - 1)
	local out = ""
	for _ = 1, n do
		out = string.sub(ABC, v % 64 + 1, v % 64 + 1) .. out
		v = v // 64
	end
	return out
end
local X0, XS, Z0, ZS, WS = -37.5, 75 / 4096, -5, (LONG + 22) / 4096, TAU / 4096
local function qx(x: number): number
	return clamp(floor((x - X0) / XS + 0.5), 0, 4095) * XS + X0
end
local function qz(z: number): number
	return clamp(floor((z - Z0) / ZS + 0.5), 0, 4095) * ZS + Z0
end
local function qw(w: number): number
	return floor(w / WS + 0.5) * WS
end
local function tick(t: number): number -- вверх до шага записи
	return ceil(t / TICK - 1e-4) * TICK
end
local function pose(x: number, z: number, w: number): string
	return put((x - X0) / XS, 2) .. put((z - Z0) / ZS, 2) .. put(floor(w / WS + 0.5) % 4096, 2)
end
local LETTER: { [string]: string } = { walk = "w", run = "r", back = "b" }
local HOW: { [string]: string } = { w = "walk", r = "run", b = "back" }
-- from: что кончилось раньше этой секунды, уже никому не нужно.
function Walk.write(tracks: { Track }, from: number): string
	local base = floor(from) - 10
	for _, k in tracks do -- долгий отрезок мог начаться раньше
		for _, l in k.legs do
			if l.b >= from - 1 then
				base = min(base, floor(l.a))
			end
		end
	end
	local out = { "1", tostring(base) }
	for _, k in tracks do
		Walk.rest()
		local over = k.acts[#k.acts]
		if over and over.act == "gone" and over.a < from - 2 then
			continue
		end
		local first = 1
		while first <= #k.legs and k.legs[first].b < from - 1 do
			first += 1
		end
		local x, z, w = k.x, k.z, k.w
		if first > 1 then
			local l = k.legs[first - 1]
			x, z, w = along(l, l.b)
		end
		local s = { `{k.role}:{k.s}:{k.m}:{k.g}:{k.n}:{math.round(k.k * 1000)}:`, put((max(k.from, base) - base) / TICK, 3), pose(x, z, w) }
		for i = first, #k.legs do
			local l = k.legs[i]
			local at = put((l.a - base) / TICK, 3)
			if l.how == "leap" then
				table.insert(s, (if l.soar then "L" else "l") .. at .. put((l.b - l.a) / TICK, 2) .. put(l.up * 16, 2) .. pose(l.x[2], l.z[2], l.w[2]))
			else
				table.insert(s, (if l.open then string.upper(LETTER[l.how]) else LETTER[l.how]) .. at .. put((l.b - l.a) / DT, 2))
				for j = 2, #l.x do
					table.insert(s, pose(l.x[j], l.z[j], l.w[j]))
				end
			end
		end
		for _, a in k.acts do
			if a.b >= from - 1 then
				local at = max(a.a, base)
				table.insert(s, "a" .. put((at - base) / TICK, 3) .. put((a.b - at) / TICK, 2) .. put(table.find(Walk.ACTS, a.act) or 1, 1) .. put(if a.cx < 0 then 4095 else a.cz * Decor.W + a.cx, 2) .. pose(a.x, a.z, 0))
			end
		end
		table.insert(out, table.concat(s))
	end
	return table.concat(out, "|")
end
function Walk.read(text: string?): { Track }
	local list: { Track } = {}
	local rows = string.split(text or "", "|")
	local base = tonumber(rows[2])
	if rows[1] ~= "1" or not base then
		return list
	end
	for r = 3, #rows do
		local row = rows[r]
		local role: any, s: any, m: any, g: any, n: any, size: any, at: any = string.match(row, "^(%w+):([%w_]+):(%w*):(%a*):(%d+):(%d+):()")
		if not role or not SIZE[s] then
			continue
		end
		local p: number, big = at, (tonumber(size) or 1000) / 1000
		local function get(n: number): number
			local v = 0
			for _ = 1, n do
				v = v * 64 + (CODE[string.byte(row, p) or 48] or 0)
				p += 1
			end
			return v
		end
		local x, z, w = 0, 0, 0
		local function read()
			x, z = get(2) * XS + X0, get(2) * ZS + Z0
			w += wrap(get(2) * WS - w)
		end
		local from = base + get(3) * TICK
		read()
		local k: Track = { role = role, s = s, m = m, g = g, n = tonumber(n) or 0, k = big, body = Walk.body(s, big), legs = {}, acts = {}, x = x, z = z, w = w, from = from, cur = nil }
		while p <= #row do
			local letter = string.sub(row, p, p)
			local small = string.lower(letter)
			p += 1
			local a = base + get(3) * TICK
			if letter == "a" then
				local long, act, c = get(2) * TICK, Walk.ACTS[get(1)] or "look", get(2)
				local ax, az = get(2) * XS + X0, get(2) * ZS + Z0
				p += 2
				table.insert(k.acts, { act = act, a = a, b = a + long, cx = if c == 4095 then -1 else c % Decor.W, cz = if c == 4095 then -1 else c // Decor.W, x = ax, z = az })
			elseif small == "l" then
				local long, up = get(2) * TICK, get(2) / 16
				local x0, z0, w0 = x, z, w
				read()
				table.insert(k.legs, { how = "leap", a = a, b = a + long, x = { x0, x }, z = { z0, z }, w = { w0, w }, up = up, soar = letter == "L" })
			elseif HOW[small] then
				local many, open = get(2), letter ~= small
				local l: Leg = { how = HOW[small], a = a, b = a + many * DT, x = { x }, z = { z }, w = { w }, open = open, up = 0 }
				for _ = 1, many + (if open then 1 else 0) do
					read()
					table.insert(l.x, x)
					table.insert(l.z, z)
					table.insert(l.w, w)
				end
				table.insert(k.legs, l)
				if open then -- дальше считается от места, где оборвали
					x, z, w = along(l, l.b)
				end
			else
				break
			end
		end
		table.insert(list, k)
	end
	return list
end

---------------------------------------------------------------------------
-- Дорога среди вещей
---------------------------------------------------------------------------
type Goal = { k: number, sx: number, sz: number, yaw: number?, t: Decor.Thing?, lx: number, lz: number, act: string, trip: { Point }?, whole: boolean?, more: { Goal }? } -- trip: куда сцена его уводит, whole: она здесь влезает, more: другие места у той же вещи, если к этому не пройти
export type Flood = { cost: { number }, prev: { number } }
local WAY, PRICE = { 1, -1, W, -W, W + 1, W - 1, 1 - W, -W - 1 }, { 10, 10, 10, 10, 14, 14, 14, 14 }
local RING = 40
local rings: { { { number } } } = {} -- свободные: поток бывает прерван на полпути, кольца у каждого свои
-- Цены от точки до всех, где до вещей не меньше rho. У самых вещей дороже: зверь держится середины. Кончает, когда дошёл до всех целей, без целей считает весь двор.
function Walk.flood(F: Field, from: number, rho: number, goals: { Goal }?): Flood
	local D = F.D
	local cost, prev = table.create(N, math.huge), table.create(N, 0)
	local want, wait = table.create(N, false), if goals then 0 else 1
	for _, g in goals or {} do
		if not want[g.k] and D[g.k] >= rho then
			want[g.k] = true
			wait += 1
		end
	end
	cost[from] = 0
	local ring: { { number } } = table.remove(rings) or {}
	for i = #ring + 1, RING do
		ring[i] = {}
	end
	ring[1][1] = from
	local left, now = 1, 0
	local tight, loose = rho + 1, rho + 2.5
	while left > 0 and wait > 0 do
		if now % 24 == 0 then
			Walk.rest()
		end
		local list: { number } = ring[now % RING + 1]
		local i = 1
		while i <= #list do
			local k = list[i]
			i += 1
			left -= 1
			if cost[k] ~= now then
				continue
			end
			if want[k] then
				want[k] = false
				wait -= 1
			end
			for j = 1, 8 do
				local n = k + WAY[j]
				local e = D[n]
				if e >= rho then
					local c = now + PRICE[j] + (if e < tight then 12 elseif e < loose then 4 else 0)
					if c < cost[n] then
						cost[n], prev[n] = c, k
						local q = ring[c % RING + 1]
						q[#q + 1] = n
						left += 1
					end
				end
			end
		end
		table.clear(list)
		now += 1
	end
	for i = 1, RING do
		table.clear(ring[i])
	end
	table.insert(rings, ring)
	return { cost = cost, prev = prev }
end
-- Прямая, вдоль которой до вещей не меньше rho.
local function clear(F: Field, ax: number, az: number, bx: number, bz: number, rho: number): boolean
	local dx, dz = bx - ax, bz - az
	local len = sqrt(dx * dx + dz * dz)
	local t = 0
	while true do
		local u = if len > 0 then min(1, t / len) else 0
		local x, z = ax + dx * u, az + dz * u
		local k = cell(x, z)
		local cx, cz = spot(k)
		local d = F.D[k] - sqrt((x - cx) ^ 2 + (z - cz) ^ 2) - rho -- по сетке с запасом, точно только у самых вещей
		if d < 0.6 then
			d = exact(F, x, z) - rho
			if d < -1e-6 then
				return false
			end
		end
		if t >= len then
			return true
		end
		t += max(d, 0.2)
	end
end
Walk.clear = clear
-- Ломаная от точки к точке по потоку, спрямлённая.
local function trace(F: Field, flood: Flood, to: number, rho: number): { Point }
	local raw, k = {}, to
	while k ~= 0 do
		table.insert(raw, k)
		k = flood.prev[k]
	end
	local i = #raw
	local list: { Point } = { { spot(raw[i]) } }
	while i > 1 do
		local ax, az = spot(raw[i])
		local j, step = i - 1, i - 1
		while step >= 2 do -- прыжок назад вдвое короче, пока видно
			local bx, bz = spot(raw[i - step])
			if clear(F, ax, az, bx, bz, rho) then
				j = i - step
				break
			end
			step //= 2
		end
		while j > 1 do
			local t = max(1, j - 2)
			local bx, bz = spot(raw[t])
			if not clear(F, ax, az, bx, bz, rho) then
				break
			end
			j = t
		end
		table.insert(list, { spot(raw[j]) })
		i = j
	end
	return list
end
Walk.trace = trace

-- Кусок пути до записи: { t, x, z, yaw, v }, время от нуля. now: прыгает сразу, без приседа.
type Part = { how: string, list: { Point }, up: number, soar: boolean, now: boolean? }
local function part(how: string, x: number, z: number, w: number): Part
	return { how = how, list = { { 0, x, z, w, 0 } }, up = 0, soar = false, now = nil }
end
-- На сколько повернуться на месте, никого не задев телом: коротким путём, длинным или никак.
local function sweep(F: Field, b: Body, x: number, z: number, yaw: number, to: number): number?
	local d = wrap(to - yaw)
	local k = cell(x, z)
	local cx, cz = spot(k)
	if F.D[k] - sqrt((x - cx) ^ 2 + (z - cz) ^ 2) >= b.R + GAP then
		return d
	end
	for _ = 1, 2 do
		local n, ok = ceil(abs(d) * b.R / 0.6), true
		for i = 1, n do
			if not fits(F, b, x, z, yaw + d * i / n) then
				ok = false
				break
			end
		end
		if ok then
			return d
		end
		d = if d > 0 then d - TAU else d + TAU
	end
	return nil
end
Walk.sweep = sweep
-- На сколько он вообще может повернуться на месте в обе стороны.
local function swing(F: Field, b: Body, x: number, z: number, yaw: number): (number, number)
	local n = ceil(TAU * b.R / 0.7)
	local ends = { -TAU, TAU }
	for side = 1, 2 do
		for i = 1, n do
			local d = (if side == 1 then -TAU else TAU) * i / n
			if not fits(F, b, x, z, yaw + d) then
				ends[side] = d * (i - 1) / i
				break
			end
		end
	end
	return ends[1], ends[2]
end
Walk.swing = swing
local function turn(p: Part, b: Body, d: number)
	local L = p.list
	local last = L[#L]
	if abs(d) < 0.01 then
		return
	end
	local time = max(0.4, abs(d) * 1.5 / b.whirl)
	local n = ceil(time / 0.1)
	for i = 1, n do
		table.insert(L, { last[1] + time * i / n, last[2], last[3], last[4] + d * sm(i / n), 0 })
	end
end
-- Точки { x, z, yaw }: время с разгоном, торможением и пределом поворота.
local function ride(p: Part, b: Body, pts: { Point }, vmax: number)
	local n = #pts
	if n < 2 then
		return
	end
	local v, ds = table.create(n, 0), table.create(n, 0)
	for i = 1, n - 1 do
		local a, q = pts[i], pts[i + 1]
		ds[i] = sqrt((q[1] - a[1]) ^ 2 + (q[2] - a[2]) ^ 2)
	end
	for i = 1, n do
		local bend = 0
		if i > 1 and ds[i - 1] > 1e-6 then
			bend = abs(wrap(pts[i][3] - pts[i - 1][3])) / ds[i - 1]
		end
		if i < n and ds[i] > 1e-6 then
			bend = max(bend, abs(wrap(pts[i + 1][3] - pts[i][3])) / ds[i])
		end
		v[i] = min(vmax, b.spin / max(bend, 1e-4))
	end
	v[1], v[n] = 0, 0
	for i = 2, n do
		v[i] = min(v[i], sqrt(v[i - 1] ^ 2 + 2 * b.acc * ds[i - 1]))
	end
	for i = n - 1, 1, -1 do
		v[i] = min(v[i], sqrt(v[i + 1] ^ 2 + 2 * b.acc * ds[i]))
	end
	local L = p.list
	local t = L[#L][1]
	for i = 2, n do
		t += 2 * ds[i - 1] / max(0.4, v[i] + v[i - 1])
		table.insert(L, { t, pts[i][1], pts[i][2], L[#L][4] + wrap(pts[i][3] - L[#L][4]), v[i] })
	end
end
local function straight(pts: { Point }, ax: number, az: number, bx: number, bz: number, yaw: number)
	local len = sqrt((bx - ax) ^ 2 + (bz - az) ^ 2)
	local n = max(1, ceil(len / 0.5))
	for i = if #pts == 0 then 0 else 1, n do
		table.insert(pts, { ax + (bx - ax) * i / n, az + (bz - az) * i / n, yaw })
	end
end
-- Ломаная с округлёнными углами: поворот нарастает и спадает плавно. Где дуга не проходит, встаёт и поворачивается на месте. nil: тело не проходит.
type Piece = { pts: { Point }, turn: number? }
local function shape(F: Field, b: Body, list: { Point }): { Piece }?
	local parts: { Piece }, pts: { Point } = {}, {}
	local cx, cz = list[1][1], list[1][2]
	local function test(from: number): boolean
		for i = from, #pts do
			if not fits(F, b, pts[i][1], pts[i][2], pts[i][3]) then
				return false
			end
		end
		return true
	end
	for i = 2, #list do
		local p, q = list[i], list[i + 1]
		local dx, dz = p[1] - cx, p[2] - cz
		local len = sqrt(dx * dx + dz * dz)
		if len < 0.05 then
			if q then
				return nil
			end
			break
		end
		local yaw = atan2(-dx, -dz)
		if not q then
			local from = #pts + 1
			straight(pts, cx, cz, p[1], p[2], yaw)
			if not test(from) then
				return nil
			end
			break
		end
		local ex, ez = q[1] - p[1], q[2] - p[2]
		local next = sqrt(ex * ex + ez * ez)
		local yaw2 = atan2(-ex, -ez)
		local by = abs(wrap(yaw2 - yaw))
		local cut, ok = min(len * 0.98, next / 2, 3 + b.R), false
		if by > 2.4 then
			cut = 0
		end
		while cut > 0.6 do
			local save = #pts
			local ax, az = p[1] - dx / len * cut, p[2] - dz / len * cut
			local ox, oz = p[1] + ex / next * cut, p[2] + ez / next * cut
			straight(pts, cx, cz, ax, az, yaw)
			local n = max(4, ceil((2 * cut + b.R * by) / 0.7))
			local mx, mz, nx, nz = (ax + p[1]) / 2, (az + p[2]) / 2, (ox + p[1]) / 2, (oz + p[2]) / 2
			for k = 1, n do
				local u = k / n
				local w = 1 - u
				local c0, c1, c2, c3, c4 = w ^ 4, 4 * w ^ 3 * u, 6 * w * w * u * u, 4 * w * u ^ 3, u ^ 4
				local t0, t1, t2, t3 = w ^ 3, 3 * w * w * u, 3 * w * u * u, u ^ 3
				local tx = t0 * (mx - ax) + t1 * (p[1] - mx) + t2 * (nx - p[1]) + t3 * (ox - nx)
				local tz = t0 * (mz - az) + t1 * (p[2] - mz) + t2 * (nz - p[2]) + t3 * (oz - nz)
				table.insert(pts, { c0 * ax + c1 * mx + c2 * p[1] + c3 * nx + c4 * ox, c0 * az + c1 * mz + c2 * p[2] + c3 * nz + c4 * oz, atan2(-tx, -tz) })
			end
			if test(save + 1) then
				ok = true
				cx, cz = ox, oz
				break
			end
			for k = #pts, save + 1, -1 do
				pts[k] = nil
			end
			cut /= 2
		end
		if not ok then
			local d = sweep(F, b, p[1], p[2], yaw, yaw2)
			if not d then
				return nil
			end
			local from = #pts + 1
			straight(pts, cx, cz, p[1], p[2], yaw)
			if not test(from) then
				return nil
			end
			table.insert(parts, { pts = pts, turn = d })
			pts, cx, cz = {}, p[1], p[2]
		end
	end
	if #pts > 1 then
		table.insert(parts, { pts = pts })
	end
	return if #parts > 0 then parts else nil
end

-- Кусок пути становится точками сплайна через DT, сразу с точностью записи: сервер и экраны считают по одним числам.
local function bake(p: Part, a: number): Leg
	local L = p.list
	local whole = L[#L][1]
	local n = max(1, ceil(whole / DT - 1e-6))
	local x, z, w = { L[1][2] }, { L[1][3] }, { L[1][4] }
	local i = 1
	for j = 0, n do
		local t = whole * j / n
		while i < #L - 1 and L[i + 1][1] <= t do
			i += 1
		end
		local s, e = L[i], L[min(i + 1, #L)]
		local T = e[1] - s[1]
		local u = if T > 0 then clamp((t - s[1]) / T, 0, 1) else 1
		local v0, v1 = s[5], e[5]
		if v0 + v1 > 0.4 then -- между точками разгон ровный
			u = (v0 * u + 0.5 * (v1 - v0) * u * u) * 2 / (v0 + v1)
		end
		table.insert(x, s[2] + (e[2] - s[2]) * u)
		table.insert(z, s[3] + (e[3] - s[3]) * u)
		table.insert(w, s[4] + (e[4] - s[4]) * u)
	end
	table.insert(x, L[#L][2]) -- первая и последняя точки двойные: трогается и встаёт без рывка
	table.insert(z, L[#L][3])
	table.insert(w, L[#L][4])
	for j = 1, #x do
		x[j], z[j], w[j] = qx(x[j]), qz(z[j]), qw(w[j])
	end
	return { how = p.how, a = a, b = a + (#x - 1) * DT, x = x, z = z, w = w, up = 0 }
end

---------------------------------------------------------------------------
-- Расписание
---------------------------------------------------------------------------
export type Pet = Track & {
	next: number, last: { string }, fail: number, stuck: number?, trail: { Point }?, qx: number, qz: number, -- q: куда от вещи пятиться
	guest: { till: number, seen: number }?, away: boolean?, swap: boolean?, loose: boolean?, facing: number?, ate: number?, far: number?, rim: number?, chance: number, -- chance: доля пробежек среди прогулок
	camp: { number }?, been: { Point }, -- откуда прыгал в последние разы: туда же не возвращается
}
export type State = { lag: number?, due: number?,
	F: Field, list: { Decor.Thing }, pets: { Pet }, r: (number?) -> number, t: number,
	meetAt: number, meet: { x: number, z: number, till: number, slots: { [Pet]: boolean } }?,
	went: { [string]: number }, born: number, -- вещь -> когда к ней в последний раз шли
	show: Decor.Thing?, -- новая вещь, к которой жильцов не нашлось: гость идёт к ней первой
	host: { a: Pet, x: number, z: number, yaw: number, long: number, front: boolean?, act: string? }?, -- кого позвал хозяин и где он стоит
	fed: number?, -- когда кто-то ел из миски
	crate: Vector3?, -- в круге ящик на санях: ни ходить, ни строить
	fresh: Decor.Thing?, eager: Pet?, stat: { [string]: number }, crowded: { [string]: boolean },
}
local function touch(b1: Body, x1: number, z1: number, w1: number, b2: Body, x2: number, z2: number, w2: number, room: number): boolean
	if (x1 - x2) ^ 2 + (z1 - z2) ^ 2 >= (b1.R + b2.R + room) ^ 2 then
		return false
	end
	local s1, c1, s2, c2 = sin(w1), cos(w1), sin(w2), cos(w2)
	for _, p in b1.discs do
		local px, pz = x1 + s1 * p[1] - x2, z1 + c1 * p[1] - z2
		for _, q in b2.discs do
			local r = p[2] + q[2] + room
			if (px - s2 * q[1]) ^ 2 + (pz - c2 * q[1]) ^ 2 < r * r then
				return true
			end
		end
	end
	return false
end
Walk.touch = touch
local function finish(a: Track): number
	local l = a.legs[#a.legs]
	return if l then l.b else -math.huge
end
local function last(a: Track): (number, number, number)
	local l = a.legs[#a.legs]
	if not l then
		return a.x, a.z, a.w
	end
	local x, z, w = along(l, l.b)
	return x, z, w
end
-- Размах: прямоугольники вдоль оси зверя (Reach). Тело не заходит никуда, крылья и плавники не заходят в соседа и далеко за забор.
local SOFT: { [string]: number } = { nest = 1.4, puff = 1.6, drift = 99, leaves = 99, pond = 99, snowball = 0.6, bush = 1.2, fir = 1.2, pup = 0.6 } -- на столько в них можно: солома, снег, вода
local OUT, IN = 0.8, 0.2 -- на сколько крылу можно за забор, на сколько телу в чужую вещь
local function apart(p: Reach.Rect, x1: number, z1: number, s1: number, c1: number, q: Reach.Rect, x2: number, z2: number, s2: number, c2: number): boolean
	local dx, dz = x2 + s2 * q[1] + c2 * q[5] - x1 - s1 * p[1] - c1 * p[5], z2 + c2 * q[1] - s2 * q[5] - z1 - c1 * p[1] + s1 * p[5]
	local c, s = abs(c1 * c2 + s1 * s2), abs(s1 * c2 - c1 * s2)
	return abs(dx * s1 + dz * c1) > p[2] + q[2] * c + q[3] * s or abs(dx * c1 - dz * s1) > p[3] + q[2] * s + q[3] * c
		or abs(dx * s2 + dz * c2) > q[2] + p[2] * c + p[3] * s or abs(dx * c2 - dz * s2) > q[3] + p[2] * s + p[3] * c
end
local function clash(a: Reach.Shape, x1: number, z1: number, w1: number, b: Reach.Shape, x2: number, z2: number, w2: number): boolean
	if (x1 - x2) ^ 2 + (z1 - z2) ^ 2 >= (a.R + b.R) ^ 2 then
		return false
	end
	local s1, c1, s2, c2 = sin(w1), cos(w1), sin(w2), cos(w2)
	for _, p in a.span do
		for _, q in b.span do
			if not apart(p, x1, z1, s1, c1, q, x2, z2, s2, c2) then
				return true
			end
		end
	end
	return false
end
Walk.clash = clash
local function gapTo(shape: Reach.Shape, x: number, z: number, s: number, c: number, px: number, pz: number): number -- от точки до размаха, внутри 0
	local least = math.huge
	for _, r in shape.span do
		local dx, dz = px - x, pz - z
		local a, b = max(0, abs(dx * s + dz * c - r[1]) - r[2]), max(0, abs(dx * c - dz * s - r[5]) - r[3])
		least = min(least, a * a + b * b)
	end
	return sqrt(least)
end
-- Чья земля во время дела: где зверь встал у вещи и сама вещь.
export type Turf = { { any } } -- размах, x, z, sin, cos
function Walk.turf(s: string, k: number, x: number, z: number, w: number, t: Decor.Thing): Turf
	local wide, deep = Decor.size(t.id, t.r)
	local box: Reach.Shape = { body = {}, span = { { 0, deep * 1.75, wide * 1.75, 0, 0 } }, R = sqrt(deep * deep + wide * wide) * 1.75 }
	return { { Reach.of(s, "stand", k), x, z, sin(w), cos(w) }, { box, (t.cx + wide / 2) * 3.5 - 31.5, (t.cz + deep / 2) * 3.5, 0, 1 } }
end
local function gapOf(turf: Turf, px: number, pz: number): number
	return min(gapTo(turf[1][1], turf[1][2], turf[1][3], turf[1][4], turf[1][5], px, pz), gapTo(turf[2][1], turf[2][2], turf[2][3], 0, 1, px, pz))
end
-- На своей ли он стороне: каждый край позы ближе к своей земле, чем к земле соседа. Оба меряют одинаково, поэтому не встретятся.
function Walk.mine(pose: Reach.Shape, x: number, z: number, w: number, own: Turf, other: Turf): boolean
	local near, home = math.huge, math.huge
	for i = 1, 2 do
		near = min(near, sqrt((x - other[i][2]) ^ 2 + (z - other[i][3]) ^ 2) - other[i][1].R)
		home = min(home, sqrt((x - own[i][2]) ^ 2 + (z - own[i][3]) ^ 2))
	end
	if near - home > 2 * pose.R then
		return true
	end
	local s, c = sin(w), cos(w)
	for _, r in pose.span do
		for i = -1, 1 do
			for j = -1, 1 do
				if i ~= 0 or j ~= 0 then
					local a, b = r[1] + i * r[2], r[5] + j * r[3]
					local px, pz = x + s * a + c * b, z + c * a - s * b
					if gapOf(other, px, pz) < gapOf(own, px, pz) - 0.6 then -- рамка шире зверя
						return false
					end
				end
			end
		end
	end
	return true
end
-- Размах в эту секунду. leg: чем идёт.
local function guise(k: Track, leg: Leg?): Reach.Shape
	return Reach.of(k.s, if leg then "walk" else "stand", k.k)
end
-- Когда он в следующий раз тронется.
local function starts(k: Track, t: number): number
	local till = math.huge
	for i = #k.legs, 1, -1 do
		if k.legs[i].a <= t then
			break
		end
		till = k.legs[i].a
	end
	return till
end
-- Умещается ли поза между забором и чужими вещами. y: насколько он сейчас над снегом.
local function roomy(F: Field, shape: Reach.Shape, x: number, z: number, w: number, own: Decor.Thing?, y: number?, slack: number?): boolean -- slack: на сколько ещё можно, у сцены рамка с запасом
	local s, c = sin(w), cos(w)
	local S, C, more = abs(s), abs(c), slack or 0
	for i, list in { shape.span, shape.body } do
		local out = more + if i == 1 then OUT else 0
		for _, r in list do
			local px, pz = x + s * r[1] + c * r[5], z + c * r[1] - s * r[5]
			local hx, hz = r[2] * S + r[3] * C, r[2] * C + r[3] * S
			if abs(px) + hx > Walk.SIDE + out or pz - hz < -out or pz + hz > Walk.TO + out and abs(px) + hx > Walk.GATE then
				return false
			end
		end
	end
	for _, r in shape.body do
		local px, pz = x + s * r[1] + c * r[5], z + c * r[1] - s * r[5]
		local hx, hz = r[2] * S + r[3] * C, r[2] * C + r[3] * S
		for _, o in F.boxes do
			local t = o.t
			local deep = more + if t then IN + (SOFT[t.id] or 0) else IN
			if t ~= own and o.h - deep > r[4] + (y or 0) then
				local dx, dz = o.x - px, o.z - pz
				if abs(dx) < o.hx + hx - deep and abs(dz) < o.hz + hz - deep and abs(dx * s + dz * c) < r[2] + o.hx * S + o.hz * C - deep and abs(dx * c - dz * s) < r[3] + o.hx * C + o.hz * S - deep then
					return false
				end
			end
		end
	end
	return true
end
Walk.roomy = roomy
-- На сколько он весь, с крыльями и хвостом, выступает за забор и за край у дороги. В проёме у площадки можно.
local function beyond(shape: Reach.Shape, x: number, z: number, w: number): number
	local s, c = sin(w), cos(w)
	local S, C, out = abs(s), abs(c), 0
	for _, list in { shape.span, shape.body } do
		for _, r in list do
			local px, pz = abs(x + s * r[1] + c * r[5]), z + c * r[1] - s * r[5]
			local hx, hz = r[2] * S + r[3] * C, r[2] * C + r[3] * S
			out = max(out, px + hx - Walk.SIDE, hz - pz, min(pz + hz - Walk.TO, px + hx - Walk.GATE)) -- в проёме
		end
	end
	return out
end
function Walk.beyond(a: Track, t: number): number
	local x, z, w, _, _, leg = Walk.place(a, t)
	return beyond(guise(a, leg), x, z, w)
end
local RIM = 1.5 -- на столько рамке размаха можно за забор на ходу и в прыжке. Рамка грубее зверя: сам он выходит меньше чем на 1
-- Не выносит ли по дороге крылья или хвост за забор дальше, чем можно. Уже стоит дальше: хотя бы не хуже.
local function inside(a: Pet, legs: { Leg }): boolean
	local shape, l0 = Reach.of(a.s, "walk", a.k), legs[1]
	local x0, z0 = l0.x[1], l0.z[1]
	local was = max(RIM, beyond(Reach.of(a.s, "stand", a.k), x0, z0, l0.w[1]))
	local most = max(was, (a.rim or 0) + 0.6) -- у самого старта. 0,6: круг там меряли через 30 градусов
	for _, l in legs do
		Walk.rest()
		local n = max(1, ceil((l.b - l.a) / 0.2))
		for i = 1, n do
			local x, z, w = along(l, l.a + (l.b - l.a) * i / n)
			local can = if (x - x0) ^ 2 + (z - z0) ^ 2 < 100 then most else RIM
			if beyond(shape, x, z, w) > (if z > LONG - 18 and abs(x) < 12 then max(can, RIM + 0.8) else can) + 0.05 then -- у площадки гостю надо развернуться
				return false
			end
		end
	end
	local l = legs[#legs] -- поблажка только на дорогу: встать хвостом за забор хуже, чем стоял, нельзя
	return beyond(Reach.of(a.s, "stand", a.k), l.x[#l.x], l.z[#l.z], l.w[#l.w]) <= was + 0.6
end
local LAX: { [string]: boolean } = { astral_leviathan = true, toxic_angler = true } -- этим мало где влезает полная сцена: простая лучше пустого двора
-- Последнее дело, если это полная сцена: остальные её обходят, а у любимой вещи простой она не бывает вовсе.
local function staged(o: Pet): any
	local his = o.acts[#o.acts]
	return if his and his.trip and (his.fan or his.whole and not LAX[o.s]) then his else nil
end
-- Задевают ли отрезки кого-то из соседей; после них зверь стоит. at: без отрезков стоит здесь с этой секунды.
-- Самый быстрый шаг отрезка, studs в секунду: между точками сплайн не быстрее.
local tops: { [Leg]: number } = setmetatable({}, { __mode = "k" }) :: any
local function fast(l: Leg): number
	local top = tops[l]
	if not top then
		local x, z = l.x, l.z
		top = 0
		for i = 2, #x do
			top = max(top, (x[i] - x[i - 1]) ^ 2 + (z[i] - z[i - 1]) ^ 2)
		end
		top = sqrt(top) / DT + 0.5
		tops[l] = top
	end
	return top
end
local function meets(S: State, a: Pet, legs: { Leg }, hop: boolean?, at: { number }?): boolean
	local b = a.body
	local first = if at then at[4] else legs[1].a
	local tmp: Track = { role = "", s = a.s, m = "", g = "", n = 0, k = a.k, body = b, legs = legs, acts = {}, x = if at then at[1] else legs[1].x[1], z = if at then at[2] else legs[1].z[1], w = if at then at[3] else legs[1].w[1], from = 0, cur = nil }
	local ex, ez = last(tmp)
	for _, o in S.pets do
		Walk.rest()
		local gone = if o.away then o.acts[#o.acts].a else math.huge
		if o == a or gone <= first then
			continue
		end
		local dear = staged(o)
		if dear and dear.b > first then -- его сцене не мешают ни пройти, ни встать
			local pose = Reach.of(o.s, "stand", o.k)
			local x0, z0, w0, _, _, l0 = Walk.place(tmp, first)
			local free = false -- уже в его сцене: пусть выйдет
			for _, p in dear.trip :: { Point } do
				free = free or clash(guise(tmp, l0), x0, z0, w0, pose, p[1], p[2], p[3])
			end
			for t = max(first, dear.a), if free then 0 else min(dear.b, finish(tmp) + 0.2), 0.2 do
				Walk.rest()
				local x, z, w, _, _, l = Walk.place(tmp, t)
				for _, p in dear.trip :: { Point } do
					if clash(guise(tmp, l), x, z, w, pose, p[1], p[2], p[3]) then
						return true
					end
				end
			end
		end
		local ox, oz = last(o)
		-- Место, где он встанет, и поворот на нём соседу не мешают: иначе оба застрянут.
		if a.fail < 1 and not hop and not o.away and (ex - ox) ^ 2 + (ez - oz) ^ 2 < (b.R + o.body.R + ROOM) ^ 2 then
			return true
		end
		local t, stop = first, min(gone, max(finish(tmp), finish(o), first))
		local room, wide = ROOM, at ~= nil or not hop
		local tx, tz, tw, _, _, tl = Walk.place(tmp, t)
		local ux, uz, uw, _, _, ul = Walk.place(o, t)
		if a.fail > 2 or touch(b, tx, tz, tw, o.body, ux, uz, uw, ROOM) then -- уже стоят вплотную: пусть разойдутся
			room = 0.05
		end
		local free = 0 -- до какой секунды размахи не сверяет: уже задевают друг друга и расходятся
		if wide and clash(guise(tmp, tl), tx, tz, tw, guise(o, ul), ux, uz, uw) then
			free = legs[#legs] and legs[#legs].b or 0
		end
		local quick = 0 -- быстрее этого они не сближаются: по самому быстрому отрезку каждого, прыгуны до 60
		for _, list in { legs, o.legs } do
			local top = 0
			for _, l in list do
				if l.b > first then
					top = max(top, if l.how == "leap" then 60 else fast(l))
				end
			end
			quick = min(60, quick + top)
		end
		quick = max(quick, 4)
		while true do
			local x, z, w, y, fly, l1 = Walk.place(tmp, t)
			local x2, z2, w2, y2, fly2, l2 = Walk.place(o, t)
			local s1, s2 = guise(tmp, l1), guise(o, l2)
			local far = sqrt((x - x2) ^ 2 + (z - z2) ^ 2)
			local gap = far - max(b.R + o.body.R + ROOM, s1.R + s2.R)
			if gap < 0 and y < y2 + o.body.tall + 1 and y2 < y + b.tall + 1 then -- 1: столько прыгун пролетает между пробами
				if touch(b, x, z, w, o.body, x2, z2, w2, room) or wide and t >= free and clash(s1, x, z, w, s2, x2, z2, w2) then
					return true
				end
			end
			if t >= stop then
				break
			end
			if gap < 0 then
				Walk.rest()
			end
			t = min(stop, if l1 or l2 or fly or fly2 then t + clamp(gap / quick, if fly or fly2 then 0.03 else 0.08, 2) else max(t + 0.01, min(starts(tmp, t), starts(o, t)))) -- быстрее два прыгуна не сойдутся
		end
	end
	return false
end
-- Задевает ли отрезок вещи телом. from: с какой секунды смотреть.
local function hits(F: Field, b: Body, l: Leg, from: number?): boolean
	if l.how == "leap" then
		for i = 1, 16 do
			local x, z, w, y = along(l, l.a + (l.b - l.a) * i / 16)
			for _, o in near(F, x, z) do
				if y < o.h and far(o, x, z) < b.R then
					for _, d in b.discs do
						if far(o, x + sin(w) * d[1], z + cos(w) * d[1]) < d[2] then
							return true
						end
					end
				end
			end
		end
		return false
	end
	local many = floor((l.b - l.a) / DT + 0.5)
	local clear = 0 -- столько studs пути впереди вещей заведомо нет: до ближайшей дальше, чем весь зверь
	for i = 0, many - 1 do
		if from and l.a + (i + 1) * DT < from then
			continue
		end
		local a, b1, c1, d1 = l.x[max(i, 1)], l.z[max(i, 1)], l.x[i + 1], l.z[i + 1]
		local e, f, g, h = l.x[i + 2], l.z[i + 2], l.x[min(i + 3, many + 1)], l.z[min(i + 3, many + 1)]
		clear -= max(abs(c1 - a) + abs(d1 - b1), abs(e - c1) + abs(f - d1), abs(g - e) + abs(h - f)) -- точки сплайна лежат между соседними узлами
		if clear > 0 then
			continue
		end
		local move = abs(l.x[i + 2] - l.x[i + 1]) + abs(l.z[i + 2] - l.z[i + 1]) + abs(l.w[i + 2] - l.w[i + 1]) * b.R
		local n = clamp(ceil(move / 0.6), 1, 5)
		for j = 1, n do
			local x, z, w = along(l, l.a + (i + j / n) * DT)
			if not fits(F, b, x, z, w, 0.03) then
				return true
			end
			if j == n then
				local k = cell(x, z)
				local cx, cz = spot(k)
				clear = F.D[k] - sqrt((x - cx) ^ 2 + (z - cz) ^ 2) - b.R - 0.03
			end
		end
	end
	return false
end

local function pad(b: Body, x: number, z: number): boolean -- его круг задел бы место гостя или вход с дороги
	return abs(x) < Walk.GATE + b.R and z > LONG - 14 - b.R or abs(x) < 5 + b.R * 0.5 and z < 4 + b.R * 0.5
end
-- Подход к вещи: S у самой вещи, лицом к ней, k на той же прямой дальше, откуда до S идут прямо.
local function approach(F: Field, b: Body, o: Box, a: number, need: number, act: string, extra: number, slide: number?): Goal?
	local ux, uz = sin(a), cos(a)
	local ox, oz = o.x, o.z
	if slide then -- не к середине, а к краю той же стороны
		local half = (abs(uz) * o.hx + abs(ux) * o.hz) * slide
		ox, oz = ox + uz * half, oz - ux * half
	end
	local e = min(if abs(ux) > 1e-6 then o.hx / abs(ux) else 1e9, if abs(uz) > 1e-6 then o.hz / abs(uz) else 1e9)
	local side, face = abs(uz), abs(ux)
	if face * o.hz < side * o.hx then
		side, face = face, side
	end
	local at = e + b.nose + (if act == "meet" or act == "wait" then extra else (b.cheek * side + extra) / face) -- наискось к стене щека ближе носа
	local sx, sz = ox + ux * at, oz + uz * at
	if act ~= "bowl" and pad(b, sx, sz) or not fits(F, b, sx, sz, a) then -- смотрит на вещь: ось назад совпадает с лучом
		return nil
	end
	for back = 1, 10 do
		local k = cell(ox + ux * (at + back), oz + uz * (at + back))
		local x, z = spot(k)
		if F.D[k] >= need and (act == "bowl" or not pad(b, x, z)) then
			local len = sqrt((x - sx) ^ 2 + (z - sz) ^ 2)
			local yaw = atan2(x - sx, z - sz)
			if len > 0.3 and abs(wrap(yaw - a)) < 0.4 then
				for i = 0, ceil(len / 0.5) do
					local u = min(1, i * 0.5 / len)
					if not fits(F, b, x + (sx - x) * u, z + (sz - z) * u, yaw) then
						return nil
					end
				end
				return { k = k, sx = sx, sz = sz, yaw = yaw, t = o.t, lx = ox, lz = oz, act = act }
			end
		end
	end
	return nil
end

-- С каких сторон подходить к вещи: сперва прямо, потом наискось. У горки только со стороны языка: съехав, он уже почти дома и не обходит её.
-- Вторым списком прямые стороны: у них можно встать и с краю.
function Walk.sides(t: Decor.Thing, side: number): ({ number }, { number })
	local list: { number }, flat: { number } = {}, {}
	if Decor.items[t.id].front then
		local a, s = wrap(t.r * pi / 2 + pi), if side % 2 == 0 then 1 else -1 -- a: куда вещь смотрит
		flat[1] = a
		for _, turn in if side < 2 then { s, -s, 0, 2 * s, -2 * s } else { 2 * s, s, 0, -s, -2 * s } do
			table.insert(list, a + turn * pi / 4)
		end
	else
		for i = 0, 7 do
			table.insert(list, ((side + i) % 4 + (if i < 4 then 0 else 0.5)) * pi / 2)
		end
		table.move(list, 1, 4, 1, flat)
	end
	return list, flat
end
function Walk.new(list: { Decor.Thing }, seed: number, t: number, crate: Vector3?): State
	local r = Walk.rng(seed)
	return { F = Walk.land(list, crate), list = list, host = nil, fed = nil :: number?, crate = crate, pets = {}, r = r, t = t, meetAt = t + 14 + r() * 10, meet = nil, fresh = nil, eager = nil, stat = {}, crowded = {}, went = {}, born = t - 40 }
end
local function count(S: State, name: string)
	S.stat[name] = (S.stat[name] or 0) + 1
end

-- Ближайшая точка, где зверь помещается хоть одним боком и никому не мешает: точка, куда смотреть и как далеко.
local function nest(S: State, a: Pet, x: number, z: number, from: number, yaw0: number, t: number): (number?, number, number)
	local D, need, b = S.F.D, a.body.w + GAP, a.body
	local far: { number } = table.create(N, 0)
	local rows: { { number } }, top = {}, 0 -- корзины по расстоянию: сортирует только ближние
	for k = 1, N do
		if k % 1024 == 0 then
			Walk.rest()
		end
		if D[k] >= need then
			local cx, cz = spot(k)
			if cz > LONG - 4 or not a.guest and pad(b, cx, cz) then
				continue
			end
			local d = (cx - x) ^ 2 + (cz - z) ^ 2 + (if D[k] >= b.R + GAP then 0 else 60) -- просторное место лучше
			if d >= from * from then
				local n = floor(sqrt(d)) + 1
				far[k] = d
				if rows[n] then
					table.insert(rows[n], k)
				else
					rows[n] = { k }
					top = max(top, n)
				end
			end
		end
	end
	for n = 1, top do
		local row = rows[n]
		if not row then
			continue
		end
		Walk.rest()
		table.sort(row, function(p, q)
			return if far[p] == far[q] then p < q else far[p] < far[q]
		end)
		for _, k in row do
			Walk.rest()
			local cx, cz = spot(k)
			local ok = true
			for _, o in S.pets do
				if o ~= a and not o.away then
					local r = (b.R + o.body.R + ROOM) ^ 2
					local ox, oz = last(o)
					ok = (cx - ox) ^ 2 + (cz - oz) ^ 2 >= r
					for i = #o.legs, 1, -1 do
						local l = o.legs[i]
						if not ok or l.b <= t then
							break
						end
						for j = 1, #l.x, 3 do
							if (cx - l.x[j]) ^ 2 + (cz - l.z[j]) ^ 2 < r then
								ok = false
								break
							end
						end
					end
					if not ok then
						break
					end
				end
			end
			if ok then
				for h = 0, 15 do
					local yaw = yaw0 + (if h % 2 == 0 then 1 else -1) * ((h + 1) // 2) * pi / 8
					if fits(S.F, b, cx, cz, yaw) and roomy(S.F, Reach.of(a.s, "stand", a.k), cx, cz, yaw) and not meets(S, a, {}, true, { cx, cz, yaw, t }) then
						return k, yaw, sqrt(far[k])
					end
				end
			end
		end
	end
	return nil, 0, 0
end
-- Куски пути по порядку становятся отрезками. nil: задевает вещь.
local function build(S: State, a: Pet, parts: { Part }, t: number, rim: boolean?): ({ Leg }?, boolean?) -- rim: сперва смотрит, не вынесет ли хвост за забор. Вторым: вынесет
	local legs: { Leg } = {}
	t = tick(t)
	for _, p in parts do
		Walk.rest()
		if p.how == "leap" then
			local s, e = p.list[1], p.list[2]
			t = tick(t + (if p.now then 0 else a.body.sink))
			table.insert(legs, { how = "leap", a = t, b = t + tick(e[1]), x = { qx(s[2]), qx(e[2]) }, z = { qz(s[3]), qz(e[3]) }, w = { qw(s[4]), qw(e[4]) }, up = ceil(p.up * 16) / 16, soar = p.soar })
			t = tick(t + tick(e[1]) + a.body.set)
		elseif #p.list > 1 then
			local l = bake(p, t)
			if rim and not inside(a, { l }) then
				return nil, true
			end
			if hits(S.F, a.body, l) then
				count(S, "rub")
				return nil, false
			end
			table.insert(legs, l)
			t = l.b
		end
	end
	return if #legs > 0 then legs else nil, false
end
local function commit(a: Pet, legs: { Leg }, x: number, z: number, since: number, trail: { Point }?): boolean
	for _, l in legs do
		l.since = since
		table.insert(a.legs, l)
	end
	local l = legs[#legs]
	a.qx, a.qz, a.trail = x, z, trail
	l.qx, l.qz, l.trail = x, z, trail
	legs[1].stuck = a.stuck
	a.fail, a.stuck = 0, nil
	a.next = l.b + (if l.how == "leap" then a.body.set else 0)
	return true
end
-- Дело с этой секунды. Следующее решение после него.
local function doing(S: State, a: Pet, act: string, long: number, x: number, z: number, t: Decor.Thing?, g: Goal?)
	local from = tick(a.next)
	local to = tick(from + long)
	table.insert(a.acts, { act = act, a = from, b = to, cx = if t then t.cx else -1, cz = if t then t.cz else -1, x = x, z = z, since = S.t, trip = if g then g.trip else nil, whole = g and g.whole, fan = t ~= nil and Decor.items[t.id].fan == a.s })
	a.next = to + S.r() * 0.6
end

-- Прыжок. Высоту берёт такую, чтобы ни один круг тела не задел вещь под собой, most: выше не прыгает.
-- Сперва пробует ровную дугу; если тело задевает у самого толчка, то сперва вверх, потом вперёд.
local ARC: { number } = { 0, 0.0025, 0.005, 0.01, 0.015 } -- доли прыжка для проверки: у толчка и посадки, где он низко, гуще
for i = 1, 47 do
	table.insert(ARC, i / 48)
end
for i = 5, 1, -1 do
	table.insert(ARC, 1 - ARC[i])
end
Walk.FENCE = { { x = -18.6, z = 96.8, hx = 10.6, hz = 1.2, h = 6, i = 0 }, { x = 18.6, z = 96.8, hx = 10.6, hz = 1.2, h = 6, i = 0 } } :: { Box }
local function leapTo(S: State, a: Pet, x0: number, z0: number, yaw: number, x: number, z: number, most: number, to: number, skip: { [Box]: boolean }?): Part?
	local b = a.body
	local d = sqrt((x - x0) ^ 2 + (z - z0) ^ 2)
	local by = clamp(wrap(to - yaw), -3, 3) -- ровно пол-оборота в записи читалось бы в другую сторону
	for pass = 1, 2 do
		Walk.rest()
		local soar = pass == 2
		local up, ok = 2 + b.tall * 0.12 + d * 0.05, true
		for i, u in ARC do
			local w, spin = arc(u, soar)
			local face = yaw + by * spin
			local sy, cy = sin(face), cos(face)
			local w0, spin0 = arc(max(0, u - (u - (ARC[i - 1] or 0)) / 2), soar) -- и полшага проверки в обе стороны
			local w1, spin1 = arc(u + ((ARC[i + 1] or 1) - u) / 2, soar)
			local gap = 0.03 + (if u % 1 == 0 then 0 else max(abs(by) * b.R * (spin1 - spin) + d * (w1 - w), abs(by) * b.R * (spin - spin0) + d * (w - w0)))
			local px, pz = x0 + (x - x0) * w, z0 + (z - z0) * w
			local list = near(S.F, px, pz)
			for j = 1, #list + (if pz + b.R > Walk.TO then 2 else 0) do
				local o = list[j] or Walk.FENCE[j - #list]
				if skip and skip[o] or far(o, px, pz) >= b.R + gap then
					continue
				end
				for _, q in b.discs do
					if far(o, px + sy * q[1], pz + cy * q[1]) < q[2] + gap then
						local h = 4 * u * (1 - u)
						up = if h > 1e-6 then max(up, (o.h + 0.5) / h) else math.huge
						break
					end
				end
				if up > most then
					break
				end
			end
			if up > most then
				ok = false
				break
			end
		end
		if ok and (z > LONG - 3 or fits(S.F, b, x, z, yaw + by, 0.03)) then
			-- Тяжесть одна на всех: высокий прыжок дольше.
			return { how = "leap", list = { { 0, x0, z0, yaw, 0 }, { clamp(max(0.42 + d / 30, 2 * sqrt(2 * up / 85), if soar then d / 22 else 0), 0.45, 4), x, z, yaw + by, 0 } }, up = up, soar = soar, now = nil }
		end
	end
	return nil
end

-- От вещи, у которой стоял, отходит задом туда, где можно повернуться.
-- С какой секунды он топчется здесь: дальше 4 stud не отходил. camp помнит это про убранные отрезки.
local function settled(a: Pet, x: number, z: number): number
	for i = #a.legs, 1, -1 do
		local l = a.legs[i]
		if (l.x[1] - x) ^ 2 + (l.z[1] - z) ^ 2 > 16 then
			return l.b
		end
	end
	local c = a.camp
	return if c and (c[1] - x) ^ 2 + (c[2] - z) ^ 2 < 16 then c[3] else a.from
end
-- С какой секунды просто стоит: ни шагу, ни занятия.
local function idle(a: Pet): number
	local since = max(finish(a), a.from)
	for i = #a.acts, max(1, #a.acts - 3), -1 do
		since = max(since, if a.acts[i].act ~= "look" then a.acts[i].b else 0)
	end
	return since
end
-- Где ближе всего, вперёд или назад по прямой, он повернётся весь внутри двора, и на сколько его там всё-таки вынесет за забор.
local function exit(F: Field, a: { s: string, k: number, body: Body }, x0: number, z0: number, w: number): (number, number, number)
	local shape = Reach.of(a.s, "walk", a.k)
	local function round(x: number, z: number): number -- на сколько вынесет, если повернётся здесь кругом
		local out = 0
		if abs(x) + shape.R > Walk.SIDE + RIM or z - shape.R < -RIM or z + shape.R > Walk.TO + RIM then
			for i = 0, 11 do
				out = max(out, beyond(shape, x, z, i * pi / 6))
			end
		end
		return out
	end
	local best, bx, bz = round(x0, z0), x0, z0
	local open = { true, true }
	for far = 1, if best > RIM then 14 else 0 do
		Walk.rest()
		for side = 1, 2 do
			local d = if side == 1 then -far else far -- вперёд у него минус
			local x, z = x0 + sin(w) * d, z0 + cos(w) * d
			open[side] = open[side] and z < LONG - 4 and fits(F, a.body, x, z, w, 0.08)
			local out = if open[side] then round(x, z) else math.huge
			if out < best - 0.5 then
				best, bx, bz = out, x, z
			end
		end
		if best <= RIM then
			break
		end
	end
	return best, bx, bz
end
-- Хвост и сложенные крылья длинные: развернётся у забора и вынесет их наружу. Сперва выходит прямо туда, где повернётся весь.
local function clearOf(S: State, a: Pet, w: number)
	local best, x, z = exit(S.F, a, a.qx, a.qz, w)
	a.rim = best -- чище здесь не повернуться
	if x ~= a.qx or z ~= a.qz then
		a.qx, a.qz, a.trail = x, z, nil
	end
end
local function start(S: State, a: Pet): ({ Part }, number, number, number)
	local x, z, w = last(a)
	local parts: { Part } = {}
	clearOf(S, a, w)
	if (x - a.qx) ^ 2 + (z - a.qz) ^ 2 > 0.1 then
		local p = part(if (a.qx - x) * sin(w) + (a.qz - z) * cos(w) < 0 then "walk" else "back", x, z, w)
		local pts: { Point } = {}
		straight(pts, x, z, a.qx, a.qz, w)
		for _, q in pts do
			if not fits(S.F, a.body, q[1], q[2], w, 0.08) then -- назад уже не выйти: решает оттуда, где стоит
				a.qx, a.qz, a.trail = x, z, nil
				return parts, x, z, w
			end
		end
		ride(p, a.body, pts, min(4, a.body.speed * 0.6))
		table.insert(parts, p)
		x, z = a.qx, a.qz
	end
	return parts, x, z, w
end

-- Куда зверь уходит от своего места за сцену: позы { вбок, назад, поворот, вверх } от места, где встал. Замер лежит у сервера (Game/Trips), way: с какой стороны, в осях вещи.
-- Две сцены: полная и тесная, которую экран берёт, когда полная кого-то заденет.
Walk.trip = function(_s: string, _id: string, _way: number, _k: number): ({ Point }?, { Point }?) -- nil: такой сцены у него нет
	return {}, {}
end
-- Те же позы на дворе, и какая из двух сцен влезает: 2 тесная, она самая верная, 1 только полная, 0 никакая.
local function journey(F: Field, a: { s: string, k: number }, t: Decor.Thing, x: number, z: number, yaw: number): ({ Point }, number)
	local s, c = sin(yaw), cos(yaw)
	local pose = Reach.of(a.s, "stand", a.k)
	local first: { Point } = {}
	local full, tight = Walk.trip(a.s, t.id, (yaw - t.r * pi / 2) % TAU, a.k)
	for i = 1, 2 do
		local way = if i == 1 then tight else full
		local out: { Point }, ok = {}, way ~= nil
		for n, p in way or {} do
			out[n] = { x + c * p[1] + s * p[2], z - s * p[1] + c * p[2], yaw + p[3], p[4] }
			ok = ok and roomy(F, pose, out[n][1], out[n][2], out[n][3], t, p[4], 0.35)
		end
		if ok then
			return out, 3 - i
		end
		first = if #first == 0 then out else first
	end
	return first, 0
end
local function thingAt(list: { Decor.Thing }, cx: number, cz: number): Decor.Thing?
	for _, t in list do
		if t.cx == cx and t.cz == cz then
			return t
		end
	end
	return nil
end
-- Не заденет ли сцена соседей: правило то же, по которому её потом сверяет экран (Kit.safe). from: примерно когда начнёт.
local function apiece(S: State, a: Pet, g: Goal, from: number): boolean
	local pose, t = Reach.of(a.s, "stand", a.k), g.t :: Decor.Thing
	local own = Walk.turf(a.s, a.k, g.sx, g.sz, g.yaw or 0, t)
	local trip = g.trip :: { Point }
	local careful = not LAX[a.s] or Decor.items[t.id].fan == a.s
	for _, o in S.pets do
		if o == a or o.away then
			continue
		end
		local x, z, w = last(o)
		if (x - g.sx) ^ 2 + (z - g.sz) ^ 2 > 60 ^ 2 then
			continue
		end
		Walk.rest()
		local his = o.acts[#o.acts]
		local still = Reach.of(o.s, "stand", o.k)
		for _, act in if careful then o.acts else {} do -- ждёт, пока соседи рядом закончат всё начатое
			local thing = if act.cx >= 0 and act.b > S.t then thingAt(S.list, act.cx, act.cz) else nil
			if thing then
				Walk.rest()
				local ax, az, aw = Walk.place(o, act.a)
				local turf = Walk.turf(o.s, o.k, ax, az, aw, thing)
				for _, p in trip do
					if not Walk.mine(pose, p[1], p[2], p[3], own, turf) then
						return false
					end
				end
			end
		end
		for _, l in if careful then o.legs else {} do -- кто уже идёт через эту сцену
			for now = max(S.t, l.a), l.b, 0.25 do
				Walk.rest()
				local lx, lz, lw = along(l, now)
				for _, p in trip do
					if clash(pose, p[1], p[2], p[3], Reach.of(o.s, "walk", o.k), lx, lz, lw) then
						return false
					end
				end
			end
		end
		Walk.rest()
		local busy = if his and his.cx >= 0 and his.b > from then thingAt(S.list, his.cx, his.cz) else nil
		local other = if busy then Walk.turf(o.s, o.k, x, z, w, busy) else nil
		for _, p in trip do
			if other then
				if not Walk.mine(pose, p[1], p[2], p[3], own, other) then
					return false
				end
			elseif clash(pose, p[1], p[2], p[3], still, x, z, w) then
				return false
			end
		end
		for _, p in if other and his.trip then his.trip else {} do
			if not Walk.mine(still, p[1], p[2], p[3], other :: Turf, own) then
				return false
			end
		end
	end
	return true
end

local OPEN: { number } = table.create(N, 0) -- дойти можно всюду
-- Место уже чьё-то: там кто-то встал.
local function taken(S: State, a: Pet, g: Goal): boolean
	local shape = Reach.of(a.s, "stand", a.k)
	for _, o in S.pets do
		if o ~= a and not o.away then
			local x, z, w = last(o)
			if clash(shape, g.sx, g.sz, g.yaw or 0, Reach.of(o.s, "stand", o.k), x, z, w) then
				return true
			end
		end
	end
	return false
end
-- Место у вещи с этой стороны, и влезает ли там сцена. На ходу голова качается: где есть место, встаёт чуть дальше. Двор стоит, поэтому ответ запоминает.
local function stand(F: Field, a: { s: string, k: number, body: Body }, o: Box, yaw: number, need: number, act: string, slide: number?): Goal?
	local key = `{a.s}{a.k},{o.i},{o.x},{yaw},{slide}`
	local old = F.known[key]
	if old ~= nil then
		return old or nil
	end
	F.known[key] = false
	local pose, t = Reach.of(a.s, "stand", a.k), o.t :: Decor.Thing
	for _, extra in { 0.5, 0.35 } do
		local try = approach(F, a.body, o, yaw, need, act, extra, slide)
		if try and roomy(F, pose, try.sx, try.sz, try.yaw :: number, t, 0, 0.4) then
			if exit(F, a, try.sx, try.sz, try.yaw :: number) > 2 * RIM then -- отсюда не уйти, не вынеся хвост за забор
				continue
			end
			local trip, how = journey(F, a, t, try.sx, try.sz, try.yaw :: number)
			try.trip, try.whole = trip, how > 0
			F.known[key] = try
			return try
		end
	end
	return nil
end
-- По росту ли вещь зверю на этом месте и где он у неё встанет. Дорогу к вещи не смотрит.
-- F: Walk.field(Walk.boxes(список)), вещь t уже в списке на новом месте. s: вид. k: во сколько раз он больше дворового (1: живёт здесь).
-- 0 встать негде, 1 встанет, но сцена не влезет, 2 всё влезает; вторым x, z и поворот в осях двора (0 смотрит к дороге), при 0 пусто. Без Walk.trip (на экране) единицы не бывает.
function Walk.able(F: Field, s: string, k: number, t: Decor.Thing): (number, { x: number, z: number, yaw: number }?)
	local a = { s = s, k = k, body = Walk.body(s, k) }
	local need, act = a.body.w + GAP + 0.3, Walk.act(t.id)
	if act == "step" then
		local at = Decor.at(t).Position
		if F.D[cell(at.X, at.Z)] >= need then
			return 2, { x = at.X, z = at.Z, yaw = 0 }
		end
		return 0, nil
	end
	local best: Goal? = nil
	for _, o in F.boxes do
		if o.t and o.t.cx == t.cx and o.t.cz == t.cz and o.t.id == t.id then
			for side = 0, 3 do
				local turns, flat = Walk.sides(t, side)
				for i = 1, #turns + 2 * #flat do
					local n = i - #turns
					Walk.rest()
					local g = stand(F, a, o, turns[i] or flat[(n - 1) % #flat + 1], need, act, if n < 1 then nil elseif n <= #flat then 0.9 else -0.9)
					if g and (not best or g.whole) then
						best = g
					end
					if best and best.whole then
						return 2, { x = best.sx, z = best.sz, yaw = best.yaw :: number }
					end
				end
			end
		end
	end
	if best then
		return 1, { x = best.sx, z = best.sz, yaw = best.yaw :: number }
	end
	return 0, nil
end
-- Где ему жить: из того места двора, откуда он пешком дойдёт до наибольшего числа вещей, а не из кармана между ними.
local function homes(S: State, a: { s: string, k: number, body: Body }): ({ number }, number, { { number } })
	local F, b = S.F, a.body
	local key = `{a.s}{a.k} дом`
	if F.known[key] then
		return F.known[key][1], F.known[key][2], F.known[key][3]
	end
	local need = b.w + GAP + 0.3
	local all: { { number } } = {} -- у каждой вещи точки, с которых к ней подходят
	for _, o in F.boxes do
		local t = o.t :: Decor.Thing
		if not t then
			continue
		end
		local act, spots = Walk.act(t.id), {}
		if act == "step" then
			continue
		end
		local turns, flat = Walk.sides(t, 0)
		for _, yaw in turns do
			Walk.rest()
			local g = stand(F, a, o, yaw, need, act)
			if g then
				table.insert(spots, g.k)
			end
		end
		if #spots == 0 then
			for _, yaw in flat do
				Walk.rest()
				local g = stand(F, a, o, yaw, need, act, 0.9) or stand(F, a, o, yaw, need, act, -0.9)
				if g then
					table.insert(spots, g.k)
				end
			end
		end
		if spots[1] then
			table.insert(all, spots)
		end
	end
	local best: { number }, most, seen = {}, 0, {} :: { [number]: boolean }
	for _ = 1, 4 do
		local from: number? = nil
		for _, spots in all do
			for _, k in spots do
				from = from or if seen[k] then nil else k
			end
		end
		if not from then
			break
		end
		local cost, n = Walk.flood(F, from, need).cost, 0
		for _, spots in all do
			local got = false
			for _, k in spots do
				if cost[k] < math.huge then
					seen[k], got = true, true
				end
			end
			n += if got then 1 else 0
		end
		if n > most then
			best, most = cost, n
		end
	end
	F.known[key] = { best, most, all }
	return best, most, all
end
-- В каком порядке селить: сперва тот, кому есть куда ходить, из них сперва крупный. Кому ходить некуда, не занимает чужого места.
function Walk.queue(S: State, list: { any })
	local rank: { [any]: number } = {}
	for _, one in list do
		local _, most = homes(S, { s = one.s, k = one.k or 1, body = Walk.body(one.s, one.k) })
		rank[one] = Walk.body(one.s, one.k).R + if most > 0 then 100 else 0
	end
	table.sort(list, function(p, q)
		return rank[p] > rank[q]
	end)
end

-- Хватит ли места ещё и ему: крупный занимает больше. Дальше этой доли двора звери стоят друг у друга на дороге (tools/test/full.luau).
Walk.SHARE = 0.3
function Walk.room(S: State, s: string, k: number?): boolean
	local F: any = S.F
	if not F.open then
		local n = 0
		for _, d in S.F.D do
			n += if d > 1.5 then 1 else 0
		end
		F.open = n
	end
	local sum = Walk.body(s, k).R ^ 2
	for _, a in S.pets do
		sum += if a.away or a.guest then 0 else a.body.R ^ 2
	end
	return #S.pets == 0 or sum <= Walk.SHARE * F.open
end
-- Поселить зверя. role: его имя во дворе, у каждого своё (Yard.home). Крупных селят первыми. false: места нет. at: где он стоял раньше.
local CHANCE: { [string]: number } = { imp = 0.85, chief = 0.45, guard = 0.15 } -- доля пробежек среди прогулок
-- door: приходит сам: селится поближе к { x, z } и встаёт там через door.wait секунд (reach: столько бежать до места, когда оно найдено, hold: раньше никуда не уходит, за ним ещё бегут), n говорит экранам, откуда он придёт (Walk.DOOR).
Walk.DOOR = { road = 1, deck = 2, nest = 3 }
export type Door = { x: number, z: number, wait: number, n: number, reach: ((Body, number, number) -> number)?, hold: number? }
function Walk.add(S: State, one: { role: string, s: string, m: string, g: string?, k: number? }, at: { number }?, door: Door?, now: number?): boolean
	for i = #S.pets, 1, -1 do -- на зверя один путь: пока прежний не ушёл, новый не селится
		local o = S.pets[i]
		if o.role == one.role then
			if not o.away or o.acts[#o.acts].a > S.t - 3 then
				return false
			end
			table.remove(S.pets, i)
		end
	end
	local r = S.r
	local a: Pet = {
		role = one.role, s = one.s, m = one.m, g = one.g or "", n = 0, k = one.k or 1, body = Walk.body(one.s, one.k), legs = {}, acts = {}, x = 0, z = 0, w = 0, from = S.t, cur = nil,
		next = S.t + 1 + r() * 4, last = {}, fail = 0, stuck = nil, trail = nil, qx = 0, qz = 0, guest = nil, away = nil, been = {}, chance = CHANCE[Yard.ROLE[one.s]] or 0.15,
	}
	local k, yaw = nil :: number?, 0
	local near = if at then {} else homes(S, a)
	if door and now then
		local t = tick(now + LEAD + (S.lag or 0))
		a.n, a.from = door.n, tick(t + door.wait)
		a.next = a.from + 0.8 + r()
		for try = 0, 5 do
			k, yaw = nest(S, a, door.x, door.z, try * 7, if door.n ~= Walk.DOOR.deck then pi else 0, t)
			if not k or near[k] == nil or near[k] < math.huge or try == 5 then
				break
			end
		end
		if not k then
			S.crowded[a.role] = true
			return false
		end
	end
	for try = 1, if near[1] and not k then 12 else 0 do
		local x0, z0 = r(40) - 20, r(LONG - 42) + 16
		k, yaw = nest(S, a, x0, z0, 0, r() * 6, S.t)
		if k and near[k] < math.huge and (S.F.D[k] >= a.body.R + GAP or try > 8) then -- сперва там, где и повернётся
			break
		end
		k = nil
	end
	if not k then
		k, yaw = nest(S, a, if at then at[1] else r(40) - 20, if at then at[2] else r(LONG - 42) + 16, 0, if at then at[3] else r() * 6, S.t)
	end
	if not k then
		S.crowded[a.role] = true
		return false
	end
	local x, z = spot(k)
	a.x, a.z, a.w = qx(x), qz(z), qw(yaw)
	if door and door.reach and now then -- сколько ему сюда бежать, видно только теперь
		a.from = tick(now + LEAD + (S.lag or 0) + door.reach(a.body, x, z))
		a.next = max(a.from + 0.8, now + (door.hold or 0)) + r()
	end
	a.qx, a.qz = a.x, a.z
	table.insert(S.pets, a)
	return true
end

-- Сколько секунд к вещи никто не приходил.
local function alone(S: State, g: Goal): number
	return if g.t then S.t - (S.went[`{g.t.cx},{g.t.cz}`] or S.born) else 0
end
-- Не займёт ли место, нужное соседу для начатой сцены.
local function spoils(S: State, a: Pet, x: number, z: number, w: number, t: Decor.Thing): boolean
	local own = Walk.turf(a.s, a.k, x, z, w, t)
	for _, o in S.pets do
		local dear = if o ~= a then staged(o) else nil
		local thing = if dear and dear.b > S.t then thingAt(S.list, dear.cx, dear.cz) else nil
		if dear and thing then
			Walk.rest()
			local pose, ox, oz, ow = Reach.of(o.s, "stand", o.k), last(o)
			local other = Walk.turf(o.s, o.k, ox, oz, ow, thing)
			for _, p in dear.trip do
				if not Walk.mine(pose, p[1], p[2], p[3], other, own) then
					return true
				end
			end
		end
	end
	return false
end
-- Игрок у входа всегда видит хотя бы троих: пока впереди меньше, остальные выбирают дела в ближней половине.
local FRONT = 62
Walk.FRONT = FRONT
local function bare(S: State, a: Pet): boolean
	local n = 0
	for _, o in S.pets do
		if o ~= a and not o.away and not o.guest then
			local _, z = last(o)
			n += if z < FRONT then 1 else 0
		end
	end
	return n < (if #S.pets > 5 then 4 else 3)
end
local function choices(S: State, a: Pet, need: number, cost: { number }, F: Field): { Goal } -- cost: докуда можно дойти
	local b, r = a.body, S.r
	local fresh = if S.eager == a then S.fresh else nil
	local ahead = not fresh and bare(S, a)
	local goals: { Goal }, later: { Goal } = {}, {}
	-- Вещи: любимая впятеро чаще, последних не повторяет: помнит половину тех, до кого дойдёт, от трёх до шести, новая раньше всех.
	local pool: { { any } }, whole = {}, 0
	local _, _, w0 = last(a)
	local function way(x: number, z: number): number -- секунд до неё: повернуться и дойти
		local dx, dz = x - a.qx, z - a.qz
		return sqrt(dx * dx + dz * dz) / b.speed + 1.5 * abs(wrap(atan2(-dx, -dz) - w0)) / b.whirl
	end
	for _, o in F.boxes do
		local t = o.t :: Decor.Thing
		if not t then
			continue
		end
		local seen = table.find(a.last, `{t.cx},{t.cz}`)
		local fan = Decor.items[t.id].fan == a.s
		if if fresh then t == fresh else not seen or fan and seen > 1 then
			local w = (if fan then 5 else 1) / (3 + way(o.x, o.z)) ^ 2 * (if ahead and o.z > FRONT then 0.03 else 1)
			whole += w
			table.insert(pool, { o, w })
		end
	end
	for i, t in S.list do
		if Decor.items[t.id].kind == "flat" and (if fresh then t == fresh else not table.find(a.last, `{t.cx},{t.cz}`)) then
			local w, d = Decor.size(t.id, t.r)
			local k = (if Decor.items[t.id].fan == a.s then 5 else 0.6) / 9 ^ 2
			whole += k
			table.insert(pool, { { x = (t.cx + w / 2) * 3.5 - 31.5, z = (t.cz + d / 2) * 3.5, hx = 0, hz = 0, h = 0, t = t, i = i } :: Box, k })
		end
	end
	local many = if #S.pets > 4 and not fresh then 3 else 5 -- в полном дворе выбирает из меньшего: до дальних всё равно редко доходит
	for _ = 1, 20 do
		Walk.rest()
		if #goals + #later >= many or #pool == 0 then
			break
		end
		local at, n = r() * whole, 1
		while n < #pool and at > pool[n][2] do
			at -= pool[n][2]
			n += 1
		end
		local o: Box = pool[n][1]
		whole -= pool[n][2]
		table.remove(pool, n)
		local t = o.t :: Decor.Thing
		local act = Walk.act(t.id)
		if act == "step" then -- на ровную встаёт
			local k = cell(o.x, o.z)
			local x, z = spot(k)
			if cost[k] < math.huge and F.D[k] >= need and not pad(b, x, z) and not spoils(S, a, x, z, 0, t) then
				table.insert(goals, { k = k, sx = x, sz = z, yaw = nil, t = t, lx = o.x, lz = o.z, act = act })
			end
		else
			local side = if r() < 0.25 then r(4) - 1 else floor(atan2(a.qx - o.x, a.qz - o.z) / (pi / 2) + 0.5) % 4 -- чаще с той стороны, откуда идёт
			local turns, flat = Walk.sides(t, side)
			local good: { Goal }, poor: { Goal } = {}, {} -- poor: встать есть где с запасом на наклон, а сцена не влезает: просто посмотрит
			local way0, soon = way(o.x, o.z), false
			for i = 1, #turns + 2 * #flat do -- последними края прямых сторон
				local n = i - #turns
				local yaw = turns[i] or flat[(n - 1) % #flat + 1]
				local slide = if n < 1 then nil elseif n <= #flat then 0.9 else -0.9
				Walk.rest()
				local g = stand(F, a, o, yaw, need, act, slide)
				if g and cost[g.k] < math.huge and not taken(S, a, g) then
					if fresh then
						table.insert(goals, g)
					elseif g.whole and apiece(S, a, g, S.t + way0) then
						table.insert(good, g)
						if #good == many - 1 then
							break
						end
					elseif Decor.items[t.id].fan ~= a.s and roomy(F, Reach.of(a.s, "stand", a.k), g.sx, g.sz, g.yaw or 0, t, 0, -0.4) and not spoils(S, a, g.sx, g.sz, g.yaw or 0, t) then
						if g.whole then -- мешает сосед, это пройдёт
							g = table.clone(g)
							g.whole, soon = false, true
						end
						table.insert(poor, g)
					end
				end
			end
			local ready = #good > 0
			table.move(poor, 1, min(2, #poor), #good + 1, good)
			if good[1] then
				local g = table.clone(good[1])
				g.more = table.move(good, 2, #good, 1, {})
				if ready or alone(S, g) > 90 and not soon then
					table.insert(goals, g)
				elseif LAX[a.s] or alone(S, g) > 25 then -- смотреть на вещь без сцены часто незачем
					table.insert(later, g)
				end
			end
		end
	end
	if fresh then
		return goals
	end
	table.move(later, 1, #later, #goals + 1, goals) -- где сцена не влезает, туда после прочих, если там недавно были
	-- Просто погулять: сперва на просторе, потом где поместится.
	-- Сперва туда, где никто не стоит ни на месте, ни на прямой: в полном дворе наугад дорога почти всегда занята.
	local others: { { number } } = {}
	for _, o in S.pets do
		if o ~= a and not o.away then
			local x, z = last(o)
			table.insert(others, { x, z, b.R + o.body.R + ROOM, b.w + o.body.R + ROOM })
		end
	end
	local function open(x: number, z: number): boolean
		local dx, dz = x - a.qx, z - a.qz
		local long = dx * dx + dz * dz
		for _, o in others do
			local ox, oz = o[1] - a.qx, o[2] - a.qz
			local u = clamp((ox * dx + oz * dz) / long, 0, 1)
			if (o[1] - x) ^ 2 + (o[2] - z) ^ 2 < o[3] ^ 2 or (ox - dx * u) ^ 2 + (oz - dz * u) ^ 2 < o[4] ^ 2 and ox * ox + oz * oz > o[4] ^ 2 then
				return false
			end
		end
		return true
	end
	if S.t - (S.fed or -1e9) > 25 and S.t - (a.ate or -1e9) > 90 and r() < 0.35 then -- проголодался: к миске у входа, по одному
		local bowl: Box = { x = BOWL.X, z = BOWL.Z, hx = 1, hz = 1, h = 1, t = nil, i = 0 }
		for i = 0, 4 do
			local g = approach(F, b, bowl, (if i % 2 == 0 then 1 else -1) * ((i + 1) // 2) * pi / 8, need, "bowl", 0.35)
			if g and cost[g.k] < math.huge and not taken(S, a, g) then
				table.insert(goals, 1, g)
				break
			end
		end
	end
	for pass = 1, 2 do
		for try = 1, 90 do
			if #goals >= 5 + pass * 2 then
				break
			end
			local k = r(N)
			if cost[k] < math.huge and F.D[k] >= (if pass == 1 then b.R + GAP else need) then
				local x, z = spot(k)
				if (x - a.qx) ^ 2 + (z - a.qz) ^ 2 > 36 and z < (if ahead and try <= 75 then FRONT else LONG - 4) and not pad(b, x, z) and (try > 60 or open(x, z)) then
					table.insert(goals, { k = k, sx = x, sz = z, yaw = nil, t = nil, lx = x * 0.4, lz = z - 14, act = "look" })
				end
			end
		end
	end
	return goals
end

-- Общая встреча: кружок мордами к середине. Место выбирает первый, кому пора идти.
local function gather(S: State)
	local F, r = S.F, S.r
	local best, most = 1, 0
	for _ = 1, 30 do
		local k = r(N)
		local _, z = spot(k)
		if F.D[k] > most and z > 12 and z < FRONT + 14 then
			best, most = k, F.D[k]
		end
	end
	S.meetAt = S.t + 58 + r() * 8
	if most < 4 then
		return
	end
	local x, z = spot(best)
	local till = S.t
	for _, a in S.pets do
		if not a.guest and not a.away then
			till = max(till, a.next + 7)
		end
	end
	S.meet = { x = x, z = z, till = min(till, S.t + 13) + 4, slots = {} }
end

-- Решение одного зверя: куда теперь. true, если пошёл.
local function decide(S: State, a: Pet): boolean
	local F, b, r = S.F, a.body, S.r
	local D = F.D
	local from = cell(a.qx, a.qz)
	local floods: { [number]: Flood } = {}
	local rhos = { b.R + GAP, (b.R + b.w) / 2 + GAP, b.w + GAP + 0.3 }
	local before, x0, z0, w0 = start(S, a)
	Walk.rest()
	local lo, hi = swing(F, b, x0, z0, w0)
	local function spin(to: number): number? -- повернуться в эту сторону коротким путём, длинным или никак
		local d = wrap(to - w0)
		if d >= lo and d <= hi then
			return d
		end
		d = if d > 0 then d - TAU else d + TAU
		return if d >= lo and d <= hi then d else nil
	end
	local patience = 4 -- сколько секунд ждёт, пока сосед освободит дорогу
	local tries, goals, crowd = 0, {} :: { Goal }, 0 -- crowd: сколько дорог закрыли соседи, а не вещи
	local function go(g: Goal, soon: boolean?, around: boolean?): boolean -- around: первый поворот длинным путём, хвостом во двор
		Walk.rest()
		for i = 1, 3 do
			if i < 3 and (D[g.k] < rhos[i] or D[from] < rhos[i]) then
				continue
			end
			local f = floods[i]
			if not f then
				f = Walk.flood(F, from, rhos[i], goals :: any)
				floods[i] = f
				Walk.rest()
			end
			if f.cost[g.k] == math.huge then
				continue
			end
			local long = f.cost[g.k] / 10 * STEP
			local how = if b.mass < 9.5 and long > 9 and (soon or r() < a.chance or long > 45) then "run" else "walk"
			local p = part(how, x0, z0, w0)
			if g.k ~= from then
				local way = trace(F, f, g.k, rhos[i])
				Walk.rest()
				way[1] = { a.qx, a.qz } -- стоит не всегда ровно в точке сетки
				tries += 1
				local d = spin(atan2(a.qx - way[2][1], a.qz - way[2][2]))
				if around then
					d = if d and d > 0 then d - TAU elseif d then d + TAU else nil
					if not d or d < lo or d > hi then
						return false
					end
				end
				local pieces = if d then shape(F, b, way) else nil
				if not pieces or not d then
					if i == 1 then
						continue
					end
					return false -- уже проходом то же самое
				end
				turn(p, b, d :: number)
				for _, q in pieces do
					ride(p, b, q.pts, if how == "run" then b.run else b.speed)
					if q.turn then
						turn(p, b, q.turn)
					end
				end
			end
			if g.yaw then
				local e = p.list[#p.list]
				Walk.rest()
				local d = sweep(F, b, e[2], e[3], e[4], g.yaw)
				if not d then
					continue
				end
				turn(p, b, d :: number)
				local pts: { Point } = {}
				straight(pts, e[2], e[3], g.sx, g.sz, g.yaw)
				ride(p, b, pts, min(5, b.speed))
			end
			local parts = table.clone(before)
			table.insert(parts, p)
			local legs, rim = build(S, a, parts, S.t, #parts == 1)
			if rim or legs and not inside(a, legs) then
				count(S, "rim")
				return not around and g.k ~= from and go(g, soon, true)
			end
			local late = 0
			while legs and meets(S, a, legs) do -- дорогу занял сосед: к вещи пропустит его и пойдёт, просто гулять пойдёт в другое место
				if late > patience or not g.yaw then
					crowd += 1
					return false
				end
				late += 1.4
				for _, l in legs do
					l.a += 1.4
					l.b += 1.4
				end

			end
			if not legs then
				return false
			end
			local trail: { Point } = {}
			local l = legs[#legs]
			local far, px, pz = 0, nil :: any, nil :: any
			for t = l.b, l.a, -0.1 do -- до первого места, где можно развернуться, но не дальше 16
				local x, z, w = along(l, t)
				far += if px then sqrt((x - px) ^ 2 + (z - pz) ^ 2) else 0
				px, pz = x, z
				table.insert(trail, { x, z, w })
				if far > 16 or far > 2 and D[cell(x, z)] >= b.R + 1.6 then
					break
				end
			end
			local x, z = spot(g.k)
			commit(a, legs, x, z, S.t, trail)
			count(S, "walks")
			return true
		end
		return false
	end

	local host = S.host
	if host and host.a == a then -- позвал хозяин: бежит и садится перед ним, лучше прямо, а не сбоку
		local center: Box = { x = host.x, z = host.z, hx = 0.1, hz = 0.1, h = 0, t = nil, i = 0 }
		-- Прибегает с той стороны, откуда бежал, чтобы не крутиться на месте, но лучше на глаза, а не за спину.
		local mine = atan2(a.qx - host.x, a.qz - host.z)
		local order: { number } = {}
		for i = 0, 15 do
			order[i + 1] = i * pi / 8
		end
		local function cost(w: number): number
			return abs(wrap(w - mine)) + 0.7 * max(0, abs(wrap(w - host.yaw)) - 0.9)
		end
		table.sort(order, function(p, q)
			return cost(p) < cost(q)
		end)
		-- Садится у хозяина перед глазами, даже если надо его обежать: сзади он встал бы между игроком и камерой. Сзади и сбоку, лишь когда спереди нет места.
		for side = 0, 1 do
			if side == 1 and host.front and crowd > 0 then
				return false
			end
			table.clear(goals)
			for far = 0, 3 do -- вплотную тесно: сядет чуть дальше
				for _, w in order do
					local g = if (abs(wrap(w - host.yaw)) > 0.9) == (side == 1) then approach(F, b, center, w, rhos[3], "wait", 3.4 + 2.5 * far) else nil
					if g then
						table.insert(goals, g)
					end
				end
			end
			for wait = 0, 1 do -- сначала место, куда можно бежать сразу
				tries, patience = 0, if wait == 0 then 1 else 4
				for _, g in goals do
					if tries < 20 and go(g, true) then
						doing(S, a, host.act or "wait", host.long, host.x, host.z)
						a.facing = host.yaw
						return true
					end
				end
				if crowd == 0 then
					break
				end
			end
		end
		return false
	end
	local home = a.guest
	local meet = S.meet
	if meet and S.t > meet.till - 3 then
		S.meet, meet = nil, nil
	end
	if not home and S.eager ~= a and not meet and S.t >= S.meetAt and #S.pets > 1 then
		gather(S)
		meet = S.meet
	end
	if meet and not home and S.eager ~= a and not meet.slots[a] then
		meet.slots[a] = true
		local center: Box = { x = meet.x, z = meet.z, hx = 0.1, hz = 0.1, h = 0, t = nil, i = 0 }
		local first = floor(atan2(a.qx - meet.x, a.qz - meet.z) / (pi / 8) + 0.5)
		for i = 0, 15 do
			local g = approach(F, b, center, (first + (if i % 2 == 0 then 1 else -1) * ((i + 1) // 2)) * pi / 8, rhos[3], "meet", 1.6 + 0.12 * b.tall)
			if g then
				table.insert(goals, g)
			end
		end
		for _, g in goals do
			if tries < 5 and go(g, true) then
				count(S, "met")
				doing(S, a, "meet", max(2.5, meet.till - a.next), meet.x, meet.z)
				a.next += r() * 1.6 -- расходятся не разом
				return true
			end
		end
		tries = 0
		table.clear(floods)
	end

	local leaving = home ~= nil and (S.t > home.till or home.seen >= 2)
	if leaving then
		local k = cell(0, Walk.PAD)
		goals = { { k = k, sx = 0, sz = Walk.PAD, yaw = nil, t = nil, lx = 0, lz = 60, act = "look" } :: Goal }
	else
		local f = Walk.flood(F, from, rhos[3])
		floods[3] = f
		goals = choices(S, a, rhos[3], f.cost, F)
	end
	local function visit(g: Goal)
		local t = g.t :: Decor.Thing
		table.insert(a.last, 1, `{t.cx},{t.cz}`)
		local _, reach = homes(S, a)
		a.last[clamp(reach // 2, 3, 6) + 1] = nil
		S.went[`{t.cx},{t.cz}`] = S.t
		-- не меньше 5,4 с: на меньшем сроке сцены не проверены и обрываются (tools/lab)
		doing(S, a, g.act, if home then max(Decor.items[t.id].long or 0, 5.4 + r()) elseif Decor.items[t.id].fan == a.s then 8.6 + r() * 1.6 else max(Decor.items[t.id].long or 0, 5.4 + r() * 1.2), g.lx, g.lz, t, g)
		count(S, if g.whole then "went" else "poor")
		if #S.pets > 4 and not home and S.eager ~= a and r() < 0.5 + 0.5 * Walk.ease then -- наигрался и отдыхает рядом: в полном дворе бегают по очереди
			local x, z, w = last(a)
			if not pad(b, x, z) and roomy(F, Reach.of(a.s, "stand", a.k), x, z, w, nil, 0, -1.6) then
				doing(S, a, REST[r(#REST)], 5 + r() * 4 + 7 * Walk.ease, x - sin(w) * 12, z - cos(w) * 12)
			end
		end
		if home then
			home.seen += 1
		end
	end
	-- Пешком некуда: прыгает через то, что ему не выше груди. Сперва прямо к вещи, потом просто на свободное место.
	local long = S.t - settled(a, x0, z0) -- сколько топчется на пятачке
	local hard, hops = S.t - idle(a) > 4, 0 -- стоит в углу давно: ищет место усерднее и дальше, и отойдя, и прямо отсюда
	local most = if a.fail >= 3 or long > 14 or hard then 16 else b.tall * 0.55 + 3
	local function hop(x: number, z: number, yaw: number): boolean
		Walk.rest()
		-- Развернулся и прыгнул. В тесноте разворот в воздухе, а если и отступить от вещи не даёт сосед, то прямо с места.
		hops += 1
		local still = if hard then hops % 2 == 1 else a.fail % 3 == 2
		local parts = if still then {} else table.clone(before)
		local px, pz, pw = x0, z0, w0
		if still then
			px, pz, pw = last(a)
		end
		local by = if still then nil else spin(atan2(px - x, pz - z))
		if by then
			local p = part("walk", px, pz, pw)
			turn(p, b, by)
			table.insert(parts, p)
			pw += by
		end
		local leap = leapTo(S, a, px, pz, pw, x, z, most, yaw)
		if not leap then
			return false
		end
		table.insert(parts, leap)
		local legs = build(S, a, parts, S.t)
		if hard and legs and leap.up < 14 and meets(S, a, legs) then -- над соседом перелетает выше
			leap.up = 14
			leap.list[2][1] = max(leap.list[2][1], 2 * sqrt(2 * 14 / 85))
			legs = build(S, a, parts, S.t)
		end
		if not legs or not inside(a, legs) or meets(S, a, legs) then
			return false
		end
		count(S, "leaps")
		return commit(a, legs, x, z, S.t)
	end
	local function vault(list: { Goal }, away: boolean?): boolean -- прыжком к вещи. away: не к той, что под носом
		for _, g in list do
			local far = (g.sx - x0) ^ 2 + (g.sz - z0) ^ 2
			if g.t and g.yaw and far < 900 and (not away or far > 16) and hop(g.sx, g.sz, g.yaw) then
				a.qx, a.qz = spot(g.k)
				local l = a.legs[#a.legs]
				l.qx, l.qz = a.qx, a.qz
				visit(g)
				return true
			end
		end
		return false
	end
	local near: { Goal } = {}
	if S.eager ~= a and long > 5 then -- топтаться на месте скучно: то, до чего рукой подать, в последнюю очередь
		for i = #goals, 1, -1 do
			if (goals[i].sx - x0) ^ 2 + (goals[i].sz - z0) ^ 2 < 16 then
				table.insert(near, 1, table.remove(goals, i) :: any)
			end
		end
	end
	local function walk(list: { Goal }): boolean
		for _, g in list do
			if tries < 7 and (g.k ~= from or g.yaw) and go(g, S.eager == a and g.t == S.fresh) then
				if g.t then
					visit(g)
				elseif g.act == "bowl" then
					S.fed, a.ate = S.t, S.t
					doing(S, a, "bowl", 5.5 + r() * 2, g.lx, g.lz)
				else
					local x, z, w = last(a)
					if #S.pets > 4 and S.eager ~= a and roomy(F, Reach.of(a.s, "stand", a.k), x, z, w, nil, 0, -1.6) then -- зверей много: гуляют по очереди, остальные заняты собой
						doing(S, a, REST[r(#REST)], 6 + r() * 4 + 7 * Walk.ease, x - sin(w) * 12, z - cos(w) * 12)
					else
						doing(S, a, "look", 2 + r() * 1.5, g.lx, g.lz)
					end
				end
				return true
			end
			for _, q in g.more or {} do
				if tries < 12 and go(q) then
					visit(q)
					return true
				end
			end
			if S.eager ~= a and S.t - (a.far or 0) > 120 and alone(S, g) > 90 then -- пешком не пройти, а ждёт давно: прыжком, и не чаще раза в две минуты
				local was = most
				most = 16
				local list = table.clone(g.more or {})
				table.insert(list, 1, g)
				if vault(list) then
					a.far = S.t
					return true
				end
				most = was
			end
		end
		return false
	end
	if walk(goals) or #near > 0 and not leaving and vault(choices(S, a, rhos[3], OPEN, F), true) then -- в кармане одна вещь: лучше выпрыгнет к другой
		return true
	end
	local bored = long > 16 and S.eager ~= a -- хватит топтаться: теперь только прочь с этого пятачка
	if not bored then
		tries = min(tries, 4)
		if walk(near) then
			return true
		end
		table.move(near, 1, #near, #goals + 1, goals)
	end
	-- Не развернуться: пятится той же дорогой, которой пришёл. Она свободна, пока двор не меняли.
	local trail = a.trail
	if a.fail == 0 and crowd > 0 and S.eager ~= a then
		return false
	end
	if trail and S.eager ~= a and not bored then
		a.trail = nil
		local p = part("back", trail[1][1], trail[1][2], trail[1][3])
		local pts: { Point } = {}
		local function flush()
			ride(p, b, pts, min(5, b.speed * 0.7))
			pts = {}
		end
		for i, q in trail do
			local was = trail[i - 1]
			if was and (q[1] - was[1]) ^ 2 + (q[2] - was[2]) ^ 2 < 1e-4 and abs(q[3] - was[3]) > 1e-3 then
				flush()
				local e = p.list[#p.list]
				table.insert(p.list, { e[1] + max(0.05, abs(q[3] - was[3]) * 1.5 / b.whirl), q[1], q[2], e[4] + wrap(q[3] - e[4]), 0 })
			end
			if #pts == 0 or (q[1] - pts[#pts][1]) ^ 2 + (q[2] - pts[#pts][2]) ^ 2 > 1e-4 then
				table.insert(pts, q)
			else
				pts[#pts] = q
			end
		end
		flush()
		local legs = build(S, a, { p }, S.t)
		if legs and inside(a, legs) and not meets(S, a, legs) then
			local l = legs[#legs]
			commit(a, legs, l.x[#l.x], l.z[#l.z], S.t)
			count(S, "back")
			doing(S, a, "look", 1 + r(), trail[1][1], trail[1][2])
			return true
		end
	end
	if vault(goals) or not leaving and S.eager ~= a and vault(choices(S, a, rhos[3], OPEN, F)) then -- вторым заходом и те вещи, к которым пешком не пройти
		return true
	end
	-- Стоит носом в угол или бок о бок с соседом: выезжает по дуге туда, где повернётся.
	if a.fail > 0 and S.eager ~= a then
		local ways: { { any } } = {}
		for way = 1, -1, -2 do -- сперва задом, потом вперёд
			for _, bend in { 0, 0.05, -0.05, 0.1, -0.1 } do
				Walk.rest()
				local x, z, w = x0, z0, w0
				local pts: { Point } = { { x, z, w } }
				local most, n = if a.fail > 4 then 0 else D[from] + 1, 0
				for i = 1, 40 do
					x, z, w = x + sin(w) * way * 0.5, z + cos(w) * way * 0.5, w + bend * 0.5
					if z > LONG - 4 or not home and pad(b, x, z) or not fits(F, b, x, z, w) then
						break
					end
					table.insert(pts, { x, z, w })
					local room = min(D[cell(x, z)], b.R + 1)
					if i > 5 and room > most then
						most, n = room, #pts
					end
				end
				if n > 0 then
					table.insert(ways, { most, table.move(pts, 1, n, 1, {}), way })
				end
			end
		end
		table.sort(ways, function(p: any, q: any)
			return p[1] > q[1]
		end)
		for i = 1, min(#ways, 6) do
			local pts = ways[i][2]
			local e = pts[#pts]
			local parts = table.clone(before)
			local p = part(if ways[i][3] < 0 then "walk" else "back", x0, z0, w0)
			ride(p, b, pts, min(5, b.speed * 0.7))
			table.insert(parts, p)
			local legs = build(S, a, parts, S.t)
			if legs and inside(a, legs) and not meets(S, a, legs) then
				commit(a, legs, e[1], e[2], S.t)
				count(S, "slid")
				doing(S, a, "look", 0.6 + r(), x0, z0)
				return true
			end
		end
	end
	if S.eager == a then
		return false
	end
	local left, open = if hard then 30 else 14, {}
	for k = 1, if hard then N else 0 do -- все места, где он поместится, а не наугад
		if D[k] >= rhos[3] then
			table.insert(open, k)
		end
	end
	for _ = 1, if hard then 400 else 80 do
		local w, d = r(32) * pi / 16, b.w + 4 + r(if a.fail >= 3 or bored or hard then 30 else 16)
		local k = if open[1] then open[r(#open)] else cell(a.qx + sin(w) * d, a.qz + cos(w) * d)
		local x, z = spot(k)
		if D[k] < rhos[3] or leaving and z < z0 or open[1] and ((x - x0) ^ 2 + (z - z0) ^ 2 > 34 ^ 2 or (x - x0) ^ 2 + (z - z0) ^ 2 < (b.w + 4) ^ 2) then
			continue
		end
		local yaw = if hard then r(16) * pi / 8 else atan2(a.qx - x, a.qz - z)
		if z > LONG - 4 or not home and pad(b, x, z) or not fits(F, b, x, z, yaw) or not roomy(F, Reach.of(a.s, "stand", a.k), x, z, yaw, nil, 0, if hard then -0.2 elseif left > 4 then -0.8 else 0) then -- там он ещё и отдохнёт: место с запасом
			continue
		end
		local old = false
		for _, q in a.been do
			old = old or (q[1] - x) ^ 2 + (q[2] - z) ^ 2 < 81
		end
		if old and left > 4 then
			left -= 0.2
			continue
		end
		if hop(x, z, yaw) then
			table.insert(a.been, 1, { x0, z0 })
			a.been[4] = nil
			doing(S, a, "look", 1 + r() * 1.5 + b.mass * 0.1, x0, z0)
			return true
		end
		left -= 1
		if left <= 0 then
			break
		end
	end
	return false
end

-- Уходит со двора прыжком через заднюю ограду. hurry: прямо сейчас, что бы ни мешало.
-- Издалека сперва добегает до ограды: прыжок через весь двор похож на полёт.
local RUNUP = 40
local function leave(S: State, a: Pet, most: number, hurry: boolean?, skip: { [Box]: boolean }?): boolean
	local _, deep = last(a)
	if not hurry and LONG - deep > RUNUP then
		local x = clamp(a.qx * 0.3, -6, 6)
		S.host = { a = a, x = x, z = LONG - 16, yaw = 0, long = 0.4, act = "look" }
		local went = decide(S, a)
		S.host = nil
		if went then
			return true
		end
		local px, pz, pw = last(a) -- дороги нет: прыжками, каждый не дальше, чем зверь прыгает через вещи
		local k, yaw = nest(S, a, px * 0.6, min(pz + 24, LONG - 16), 0, pi, S.t)
		local nx, nz = 0, 0
		if k then
			nx, nz = spot(k)
		end
		if k and nz > pz + 8 and (nx - px) ^ 2 + (nz - pz) ^ 2 < RUNUP ^ 2 then
			local leap = leapTo(S, a, px, pz, pw, nx, nz, most, yaw)
			local legs = if leap then build(S, a, { leap }, S.t) else nil
			if legs and not meets(S, a, legs, true) then
				commit(a, legs, nx, nz, S.t)
				doing(S, a, "look", 0.8 + S.r(), 0, LONG)
				return true
			end
		end
		return false
	end
	local parts, x0, z0, w0 = start(S, a)
	if hurry or a.fail % 2 == 0 then -- прямо с места: отступить от вещи может мешать сосед
		parts = {}
		x0, z0, w0 = last(a)
	else
		local d = sweep(S.F, a.body, x0, z0, w0, pi)
		if d then
			local p = part("walk", x0, z0, w0)
			turn(p, a.body, d)
			table.insert(parts, p)
			w0 += d
		end
	end
	local leap = leapTo(S, a, x0, z0, w0, clamp(x0 * 0.2, -4, 4), LONG + a.body.R + 1, most, pi, skip)
	if not leap then
		return false
	end
	leap.now = hurry
	table.insert(parts, leap)
	local legs = build(S, a, parts, S.t)
	for lift = 14, if hurry then 56 else 28, 14 do -- над соседями перелетает выше
		if not legs or not meets(S, a, legs, true) then
			break
		end
		leap.up = max(leap.up, lift)
		leap.list[2][1] = max(leap.list[2][1], min(2.6, 2 * sqrt(2 * leap.up / 85)))
		legs = build(S, a, parts, S.t)
	end
	if not legs or meets(S, a, legs, true) then
		return false
	end
	commit(a, legs, 0, 107, if hurry then 0 else S.t)
	table.insert(a.acts, { act = "gone", a = finish(a), b = finish(a) + 60, cx = -1, cz = -1, x = 0, z = 60, since = if hurry then 0 else S.t })
	a.away, a.next = true, math.huge
	return true
end
-- Одно решение, если кому-то пора раньше till. false: все заняты дальше.
function Walk.step(S: State, till: number): boolean
	local a: Pet? = nil
	for _, o in S.pets do
		if not o.away and o.next < till and (not a or o.next < a.next) then
			a = o
		end
	end
	if not a then
		return false
	end
	S.t = max(S.t, a.next)
	if a.swap and leave(S, a, 24) then
		return true
	end
	local home = a.guest
	if home then
		local x, z = last(a)
		if a.fail > 2 and S.t - settled(a, x, z) > 8 then -- не пускают: погостил, и домой
			home.till = min(home.till, S.t - 0.01)
		end
	end
	if home and (S.t > home.till or home.seen >= 2) and (cell(a.qx, a.qz) == cell(0, Walk.PAD) or a.fail >= 8) then
		-- Встал на площадке: дальше прыжок на дорожку ставит экран. Не дошёл: уходит через ограду сам.
		local _, z = last(a)
		if z < LONG - 18 then
			if leave(S, a, 24) then
				return true
			end
		else
			table.insert(a.acts, { act = "gone", a = tick(S.t + 0.2), b = tick(S.t + 60), cx = -1, cz = -1, x = 0, z = LONG + 12, since = S.t })
			a.away, a.next = true, math.huge
			return true
		end
	end
	local show = S.show
	if home and home.seen == 0 and show and table.find(S.list, show) then -- гостя позвали к новой вещи: сперва только к ней
		S.fresh, S.eager = show, a
		local went = decide(S, a)
		S.fresh, S.eager = nil, nil
		if went then
			return true
		end
	end
	if decide(S, a) then
		return true
	end
	a.fail += 1
	local stuck = a.stuck or S.t
	a.stuck = stuck
	count(S, "wait")
	local x, z = last(a)
	local out = not home and S.t - settled(a, x, z) > 30 -- места ему тут нет: уходит, как только сосед пропустит
	if out and leave(S, a, 40) then
		S.crowded[a.role] = true
		count(S, "gone")
		return true
	end
	local since = idle(a)
	if not out and S.t - since > 2.2 and S.eager ~= a then -- идти некуда: спокойно занят собой, а не топчется
		a.stuck, a.next = nil, S.t
		local _, _, w = last(a)
		local calm = roomy(S.F, Reach.of(a.s, "stand", a.k), x, z, w, nil, 0, -1.6) -- в тесном углу ложиться негде: наклонится и заденет, только осматривается
		doing(S, a, if calm then REST[S.r(#REST)] else "look", if calm then 4.5 + S.r() * 2.5 else 1.5 + S.r(), x - sin(w) * 12, z - cos(w) * 12)
		count(S, "rest")
		return true
	end
	a.next = S.t + (if out then 0.8 else min(1.6, 0.3 + 0.4 * a.fail)) * (if #S.pets > 4 then 1.5 else 1) + S.r() * 0.6
	return true
end

-- Убрать прошлое и тех, кто ушёл.
function Walk.trim(S: State, now: number)
	for i = #S.pets, 1, -1 do
		local a = S.pets[i]
		local gone = a.acts[#a.acts]
		if a.away and gone and gone.a < now - 3 then
			table.remove(S.pets, i)
			continue
		end
		while a.legs[2] and a.legs[2].a < now - 4 do
			local l = table.remove(a.legs, 1) :: Leg
			a.x, a.z, a.w = along(l, l.b)
			if not a.camp or (a.camp[1] - a.x) ^ 2 + (a.camp[2] - a.z) ^ 2 > 16 then
				a.camp = { a.x, a.z, l.b }
			end
			a.cur = nil
		end
		while a.acts[1] and a.acts[1].b < now - 4 do
			table.remove(a.acts, 1)
		end
	end
end

-- Всё, что решили на секундах позже at, забыто: дальше решают заново. Решают по порядку, поэтому на забытое опиралось только забытое.
-- Хозяин позвал: зверь бежит к нему или уже сидит и ждёт. Никакая перемена во дворе его не снимает, кроме вещи на его дороге (loose).
local function kept(a: Pet, at: number): Act?
	for i = #a.acts, 1, -1 do
		local act = a.acts[i]
		if act.act == "wait" and act.b > at then
			return if a.loose then nil else act
		end
	end
	return nil
end
local function forget(S: State, at: number)
	S.t = at
	S.meet, S.meetAt = nil, at + 3
	for _, a in S.pets do
		for _, act in a.acts do
			if act.act == "meet" and act.a <= at then
				S.meetAt = max(S.meetAt, act.a + 58) -- недавно уже виделись
			end
		end
		local dropped = false
		local wait = kept(a, at)
		local free = if wait then wait.b - 1e-3 else -math.huge -- решённое после зова забыть можно
		while #a.legs > 0 and (a.legs[#a.legs].since or 0) > at - 1e-3 and a.legs[#a.legs].a >= free do
			a.stuck = a.legs[#a.legs].stuck
			a.legs[#a.legs] = nil
			dropped = true
		end
		if a.away and not dropped then
			continue
		end
		while #a.acts > 0 and (a.acts[#a.acts].since or 0) > at - 1e-3 and a.acts[#a.acts].a >= free do
			local act = a.acts[#a.acts]
			local seen = act.cx >= 0 and table.find(a.last, `{act.cx},{act.cz}`)
			if seen then
				table.remove(a.last, seen)
			end
			a.acts[#a.acts] = nil
			dropped = true
		end
		a.cur, a.away = nil, nil
		if a.stuck and a.stuck > at then
			a.stuck = nil
		end
		local le, ae = a.legs[#a.legs], a.acts[#a.acts]
		local idle = max(a.from, if le then le.b else 0, if ae then ae.b else 0) -- стоит без дела с этой секунды: правка двора счёт не обнуляет
		if idle < at - 1 then
			a.stuck = min(a.stuck or idle, idle)
		end
		a.fail = if a.stuck then clamp(ceil((at - a.stuck) / 2), 1, 6) else 0
		if dropped or a.stuck or a.next > at + 1 then
			local l, act = a.legs[#a.legs], a.acts[#a.acts]
			local x, z = last(a)
			a.qx, a.qz, a.trail = if l and l.qx then l.qx else x, if l and l.qz then l.qz else z, if l then l.trail else nil
			a.next = max(if l then l.b + (if l.how == "leap" then a.body.set else 0) else at, if act then act.b else at, if a.guest then a.from + 0.6 else at)
		end
		a.next = max(a.next, at)
	end
end

-- Хозяин поставил, убрал или передвинул вещи. now: секунда двора, раньше неё план не меняется. true: план изменился.
Walk.undo = forget -- решённое позже этой секунды забыть: считали слишком долго
-- Запомнить двор как есть. Вернёт то, чем его вернуть. S.due: с какой секунды последняя правка меняет план.
function Walk.save(S: State): () -> ()
	local was, pets = table.clone(S), table.clone(S.pets)
	local keep: { { any } } = {}
	for _, a in pets do
		local c: any = table.clone(a)
		c.legs, c.acts, c.last, c.been = table.clone(a.legs), table.clone(a.acts), table.clone(a.last), table.clone(a.been)
		c.guest = if a.guest then table.clone(a.guest) else nil
		table.insert(keep, { a, c })
		for _, act in a.acts do
			table.insert(keep, { act, table.clone(act) })
		end
		for _, l in a.legs do
			local q = table.clone(l)
			q.x, q.z, q.w = table.clone(l.x), table.clone(l.z), table.clone(l.w)
			table.insert(keep, { l, q })
		end
	end
	return function()
		for _, one in keep do
			table.clear(one[1])
			for k, v in one[2] do
				one[1][k] = v
			end
		end
		table.clear(S :: any)
		for k, v in was :: any do
			(S :: any)[k] = v
		end
		S.pets = pets
	end
end
function Walk.edit(S: State, list: { Decor.Thing }, now: number, clock: (() -> number)?, crate: Vector3?): boolean -- clock: который час, когда поле уже посчитано
	local function key(t: Decor.Thing): string
		return `{t.id},{t.cx},{t.cz},{t.r}`
	end
	local old: { [string]: boolean }, cells: { [string]: string } = {}, {}
	local added: { Decor.Thing } = {}
	local lost: { [string]: boolean } = {} -- клетки, где той вещи больше нет: убрали или поставили другую
	for _, t in S.list do
		old[key(t)] = true
	end
	for _, t in list do
		cells[`{t.cx},{t.cz}`] = t.id
		if not old[key(t)] then
			table.insert(added, t)
		end
	end
	for _, t in S.list do
		lost[`{t.cx},{t.cz}`] = cells[`{t.cx},{t.cz}`] ~= t.id
	end
	local boxes = Walk.boxes(added, if crate ~= S.crate then crate else nil)
	S.crate = crate
	local only = Walk.field(boxes) -- двор, где стоит одно новое
	S.list, S.F = list, Walk.land(list, crate)
	table.clear(S.crowded)
	local at = tick((if clock then clock() else now) + LEAD + (S.lag or 0))
	-- С какой секунды план задет: кто-то идёт или стоит там, где теперь вещь, или шёл к той, которой нет.
	local cut, gone = math.huge, false
	local stuck: { [Pet]: boolean } = {}
	for _, a in S.pets do
		for i, l in if #boxes > 0 then a.legs else {} do -- убрали: считать нечего, и план уходит на экраны сразу
			Walk.rest()
			if l.b > at and l.z[#l.z] < LONG and hits(only, a.body, l, at) then
				a.loose = true
				if (l.since or 0) > at - 1e-3 then
					cut = min(cut, l.since :: number)
				else
					stuck[a] = true
				end
			end
		end
		local x, z, w, y = Walk.place(a, at)
		if #boxes > 0 and y == 0 and z < LONG - 3 and (Walk.here(a, at) or a.guest and a.from > at) and not fits(only, a.body, x, z, w, 0) then
			stuck[a], a.loose = true, true
		end
		for _, act in a.acts do
			if act.cx < 0 or act.b <= at or not lost[`{act.cx},{act.cz}`] then
				continue
			elseif (act.since or 0) > at then
				cut = min(cut, act.since :: number)
			else -- уже идёт к ней: дойдёт и осмотрится. Уже занят: бросает
				act.b = if act.a < at then at else act.b
				act.act, act.cx, act.cz = if act.a < at then act.act else "look", -1, -1
				gone = true
			end
		end
	end
	S.due = at
	cut = if next(stuck) then at else max(at, cut)
	local changed = cut < math.huge
	if changed then
		forget(S, cut)
	end
	if #boxes == 0 then
		return changed or gone
	end
	for _, a in S.pets do -- назад от вещи пятиться уже нельзя: поворачивается там, где стоит
		local x, z, w = last(a)
		a.trail = nil
		for i = 0, 8 do
			if not fits(only, a.body, x + (a.qx - x) * i / 8, z + (a.qz - z) * i / 8, w) then
				a.qx, a.qz = x, z
				break
			end
		end
	end
	local skip: { [Box]: boolean } = {}
	for _, o in S.F.boxes do
		if o.t and not old[key(o.t)] then
			skip[o] = true -- новая ещё висит: из-под неё выпрыгивают
		end
	end
	for a in stuck do
		while #a.legs > 0 and a.legs[#a.legs].a > at - 1e-3 do -- начать ещё не успел
			a.legs[#a.legs] = nil
		end
		local l = a.legs[#a.legs]
		local t = max(at, a.from + TICK) -- гость ещё в прыжке с настила: отскочит, как встанет
		a.away, a.cur = nil, nil
		if l and l.b > at then
			local n = ceil((at - l.a) / DT - 1e-4)
			if l.how ~= "leap" and n > 0 and n < #l.x - 1 then -- идёт: отскакивает прямо с хода, а из прыжка сперва приземлится
				for i = #l.x, n + 3, -1 do
					l.x[i], l.z[i], l.w[i] = nil :: any, nil :: any, nil :: any
				end
				l.b, l.open = l.a + n * DT, true
			end
			t = l.b
		end
		while #a.acts > 0 and a.acts[#a.acts].b > t do
			local act = a.acts[#a.acts]
			if act.a < t - TICK then
				act.b = tick(t)
				break
			end
			a.acts[#a.acts] = nil
		end
		local x, z, w = last(a)
		local least, done = 0, false
		for try = 1, if LONG - z > RUNUP then 48 else 24 do
			if try == 25 then -- низко не перепрыгнуть, а до ограды далеко: ближние места ещё раз, прыжком повыше
				least = 0
			end
			local k, yaw, d = nest(S, a, x, z, least, w, t)
			if not k or try > 24 and d > RUNUP + 10 then
				if try > 24 then
					break
				end
				continue
			end
			local nx, nz = spot(k)
			local leap = leapTo(S, a, x, z, w, nx, nz, if try > 24 then 44 else 18, yaw, skip)
			if leap then
				leap.now = true
				local legs = build(S, a, { leap }, t)
				if legs and not meets(S, a, legs, true) then
					commit(a, legs, nx, nz, 0)
					done = true
					break
				end
			end
			least = d + 0.5
		end
		if done then
			count(S, "hops")
			doing(S, a, "look", 1.6 + S.r(), boxes[1].x, boxes[1].z)
		else
			S.t = t
			S.crowded[a.role] = true
			count(S, "gone")
			if not leave(S, a, 90, true, skip) then
				table.insert(a.acts, { act = "gone", a = t, b = t + 60, cx = -1, cz = -1, x = 0, z = 60, since = 0 })
				a.away, a.next = true, math.huge
			end
		end
	end
	S.t = if changed then cut else S.t
	return changed or gone
end
-- Стройка затихла: ближайший свободный зверь бросает своё и бежит к новой вещи, не вышло у него, бежит следующий. true: кто-то пошёл.
function Walk.call(S: State, t: Decor.Thing, now: number): boolean
	local at = tick(now + LEAD + (S.lag or 0))
	S.due = at
	forget(S, at)
	local w, d = Decor.size(t.id, t.r)
	local tx, tz = (t.cx + w / 2) * 3.5 - 31.5, (t.cz + d / 2) * 3.5
	local order: { { any } } = {}
	for _, a in S.pets do
		if not a.guest and not a.away and not kept(a, at) then
			local x, z = last(a)
			table.insert(order, { max(0, finish(a) - at) + sqrt((x - tx) ^ 2 + (z - tz) ^ 2) / a.body.run, a })
		end
	end
	table.sort(order, function(p: any, q: any)
		return p[1] < q[1]
	end)
	S.meetAt = max(S.meetAt, at + 12)
	S.fresh = t
	local went = false
	for _, one in order do
		local a: Pet = one[2]
		local l, act = a.legs[#a.legs], a.acts[#a.acts]
		local next, long = a.next, if act then act.b else 0
		a.next = max(at, if l then l.b + (if l.how == "leap" then a.body.set else 0) else at)
		if act and act.b > a.next then
			act.b = max(act.a + TICK, tick(a.next))
		end
		S.t, S.eager = a.next, a
		local legs, acts = #a.legs, #a.acts
		went = decide(S, a)
		if went then
			for i = legs + 1, #a.legs do -- решено сейчас, а не когда выйдет: соседи на это уже рассчитывают
				a.legs[i].since = at
			end
			for i = acts + 1, #a.acts do
				a.acts[i].since = at
			end
			break
		end
		a.next = next
		if act then
			act.b = long
		end
	end
	S.t, S.fresh, S.eager = at, nil, nil
	return went
end
-- Идёт, а позвали: плавно встаёт на своей же дороге там, где сможет повернуться. Вернёт, как всё отменить.
local function halt(S: State, a: Pet, at: number): (() -> ())?
	local l = a.legs[#a.legs]
	if not l or l.how == "leap" or l.open or l.b < at + 1.4 then
		return nil
	end
	local slow = ceil(0.8 / DT) -- столько шагов записи тормозит
	local many = #l.x - 2
	local first = max(1, ceil((at - l.a) / DT - 1e-4))
	for n = first, many - slow // 2 - 2 do
		local x, z = along(l, l.a + (n + slow / 2) * DT)
		if z < Walk.FROM or z > LONG - 8 or S.F.D[cell(x, z)] < a.body.R + GAP then
			continue
		end
		local was = table.clone(l)
		local qx0, qz0, trail = a.qx, a.qz, a.trail
		local xs, zs, ws = {}, {}, {}
		for i = 1, n + 1 do
			xs[i], zs[i], ws[i] = l.x[i], l.z[i], l.w[i]
		end
		for j = 1, slow do
			local u = j / slow
			local px, pz, pw = along(was, l.a + (n + slow * (u - u * u / 2)) * DT)
			table.insert(xs, qx(px))
			table.insert(zs, qz(pz))
			table.insert(ws, qw(pw))
		end
		local e = #xs
		table.insert(xs, xs[e])
		table.insert(zs, zs[e])
		table.insert(ws, ws[e])
		l.x, l.z, l.w = xs, zs, ws
		l.b = l.a + (#xs - 1) * DT
		l.qx, l.qz, l.trail = xs[e], zs[e], nil
		a.qx, a.qz, a.trail, a.cur = xs[e], zs[e], nil, nil
		return function()
			for k in l :: any do
				(l :: any)[k] = nil
			end
			for k, v in was :: any do
				(l :: any)[k] = v
			end
			a.qx, a.qz, a.trail, a.cur = qx0, qz0, trail, nil
		end
	end
	return nil
end
-- Хозяин зовёт: бросает своё, бежит к нему и сидит перед ним long секунд. x, z, yaw: где хозяин и куда смотрит. true: побежал.
function Walk.beckon(S: State, role: string, x: number, z: number, yaw: number, long: number, now: number, front: boolean?): boolean -- front: только перед глазами, а если дорогу туда занял сосед, лучше спросить ещё раз
	local at = tick(now + LEAD + (S.lag or 0))
	local a: Pet? = nil
	for _, o in S.pets do
		a = if o.role == role and not o.guest and not o.away then o else a
	end
	if not a or a.from > at then
		return false
	end
	local wait = kept(a, at)
	if wait and (wait.x - x) ^ 2 + (wait.z - z) ^ 2 < 144 and wait.b > at + 4 then -- уже бежит сюда или сидит здесь
		return true
	end
	S.due, a.loose = at, true
	forget(S, at)
	local undo = halt(S, a, at)
	local l, act = a.legs[#a.legs], a.acts[#a.acts]
	if undo and act and act.a >= (l :: Leg).b then -- шёл к вещи: уже не дойдёт
		a.acts[#a.acts] = nil
		local cut, back = act, undo
		undo = function()
			back()
			table.insert((a :: Pet).acts, cut)
		end
		act = a.acts[#a.acts]
	end
	local next, long0 = a.next, if act then act.b else 0
	a.next = max(at, if l then l.b + (if l.how == "leap" then a.body.set else 0) else at)
	if act and act.b > a.next then
		act.b = max(act.a + TICK, tick(a.next))
	end
	S.meetAt = max(S.meetAt, at + 20)
	S.t, S.eager = a.next, a
	S.host = { a = a, x = clamp(x, -Walk.SIDE, Walk.SIDE), z = clamp(z, Walk.FROM + 2, LONG - 16), yaw = yaw, long = long, front = front }
	local legs, acts = #a.legs, #a.acts
	local went = decide(S, a)
	if not went then -- тесно: согласен пройти впритирку
		a.fail = max(a.fail, 3)
		went = decide(S, a)
		a.fail = if went then a.fail else 0
	end
	local hopped = false
	if not went and not front then -- зажат у вещи, повернуться негде: выпрыгивает на свободное место и бежит оттуда
		local px, pz, pw = last(a)
		local least = 2.5
		for _ = 1, 10 do
			local k, face, d = nest(S, a, px, pz, least, pw, a.next)
			if not k then
				break
			end
			local nx, nz = spot(k)
			local leap = leapTo(S, a, px, pz, pw, nx, nz, 16, face, {})
			local out = if leap then build(S, a, { leap }, a.next) else nil
			if out and not meets(S, a, out, true) then
				commit(a, out, nx, nz, a.next)
				hopped, S.t = true, a.next
				went = decide(S, a)
				if not went then
					doing(S, a, "look", 1.5, x, z)
				end
				break
			end
			least = d + 0.5
		end
	end
	for i = legs + 1, #a.legs do
		a.legs[i].since = at
	end
	for i = acts + 1, #a.acts do
		a.acts[i].since = at
	end
	a.loose = nil
	if not went and not hopped then
		a.next = next
		if undo then
			undo()
		end
		if act and act.b < long0 then
			act.b = long0
		end
	end
	S.t, S.eager, S.host = at, nil, nil
	return went
end
-- Ничем не занят и ещё пару секунд не будет: можно увести, дело не оборвётся.
function Walk.idle(a: Pet, now: number): boolean
	for _, act in a.acts do
		if act.a < now + 3 and act.b > now - 0.5 and (act.cx >= 0 or act.act == "wait") then
			return false
		end
	end
	return true
end
-- Дождался ласки: сидеть больше незачем, идёт играть.
-- Кого хозяин позвал: бежит или сидит. Вернёт, где хозяин стоял и до какой секунды зверь ждёт.
function Walk.waits(a: Pet, at: number): Act?
	for _, act in a.acts do
		if act.act == "wait" and act.b > at then
			return act
		end
	end
	return nil
end
function Walk.heard(S: State, role: string, now: number): boolean
	local at = tick(now + LEAD + (S.lag or 0))
	for _, a in S.pets do
		for _, act in if a.role == role then a.acts else {} do
			if act.act == "wait" and act.b > at and act.a < at then
				S.due = at
				act.b = at -- сперва срок, потом план: следующее дело начнётся сразу
				forget(S, at)
				a.next = at
				return true
			end
		end
	end
	return false
end
-- Состав двора меняется с этой секунды: остальные решают дальше заново.
function Walk.again(S: State, now: number)
	S.due = tick(now + LEAD + (S.lag or 0))
	forget(S, S.due :: number)
end
-- Гость из упряжки спрыгивает с настила на площадку у калитки. n: который он в упряжке, k: во сколько раз больше дворового. Встанет там через JUMP секунд: прыжок рисует экран.
Walk.JUMP = 2.4
function Walk.guest(S: State, one: { s: string, m: string, g: string? }, n: number, k: number, now: number, clock: (() -> number)?): boolean
	k = math.round(k * 1000) / 1000
	local b = Walk.body(one.s, k)
	if b.mass > 11 or not fits(S.F, b, 0, Walk.PAD, 0) then
		return false
	end
	local _, _, all = homes(S, { s = one.s, k = k, body = b })
	local cost, open = Walk.flood(S.F, cell(0, Walk.PAD), b.w + GAP + 0.3).cost, 0
	for _, spots in all do
		for _, spot0 in spots do
			if cost[spot0] < math.huge then
				open += 1
				break
			end
		end
	end
	if open < 2 then -- дойти ему не к чему: стоял бы на площадке
		return false
	end
	local at = tick((if clock then clock() else now) + LEAD + (S.lag or 0)) -- долгий счёт позади
	for _, o in S.pets do -- на площадке никого и никто к ней не идёт
		local x, z = Walk.place(o, at)
		if o.guest or touch(b, 0, Walk.PAD, 0, o.body, x, z, select(3, Walk.place(o, at)), 1) then
			return false
		end
		for _, l in o.legs do -- начатое он доделает, остальное ещё решат заново
			if (l.since or 0) <= at and l.b > at then
				for t = max(at, l.a), l.b, 0.1 do
					local lx, lz, lw = along(l, t)
					if touch(b, 0, Walk.PAD, 0, o.body, lx, lz, lw, 1) then
						return false
					end
				end
			end
		end
	end
	S.due = at
	forget(S, at) -- остальные решают дальше уже при нём
	table.insert(S.pets, {
		role = "visit", s = one.s, m = one.m, g = one.g or "", n = n, k = k, body = b, legs = {}, acts = {}, x = qx(0), z = qz(Walk.PAD), w = 0, from = tick(at + Walk.JUMP), cur = nil,
		next = at + Walk.JUMP + 0.6, last = {}, fail = 0, stuck = nil, trail = nil, qx = qx(0), qz = qz(Walk.PAD), guest = { till = at + Walk.JUMP + 26, seen = 0 }, away = nil, been = {}, chance = 0.6,
	})
	return true
end

-- С какой секунды вещь можно опустить на снег: до неё под ней ещё кто-то есть.
function Walk.free(tracks: { Track }, t: Decor.Thing, now: number): number
	local only = Walk.field(Walk.boxes({ t }))
	local free = now
	for _, k in tracks do
		for s = 0, 3.6, 0.05 do
			if Walk.here(k, now + s) then
				local x, z, w, y = Walk.place(k, now + s)
				if y < (Decor.items[t.id].tall or Decor.items[t.id].h) + 0.4 and z < LONG - 3 and not fits(only, k.body, x, z, w, 0.12) then
					free = max(free, now + s + 0.15)
				end
			end
		end
	end
	return free
end

return Walk
