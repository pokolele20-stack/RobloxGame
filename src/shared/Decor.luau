--!strict
-- Вещи двора: что можно поставить, сколько клеток занимает и где есть место. По этим числам рисует экран и решает сервер.
-- Система двора как в Shared/Yard: x от -31,5 до 31,5, z от 0 у дороги до 133. Клетка 3,5 stud, поворот четвертями, дробных мест нет.
local Decor = {}

Decor.CELL, Decor.W, Decor.L = 3.5, 18, 38
Decor.MAX, Decor.MANY = 80, 12 -- всего вещей и одинаковых
local FLOOR = 0.45 -- верх снега, как Yard.FLOOR

-- h: высота; у top это верх, на котором стоят, а tall вместе с краем и мордой: столько надо, чтобы перепрыгнуть.
-- kind: around обходят, top ходят по верху, inside залезают, under проходят под, roll катится, flat ровная. low можно перепрыгнуть.
-- cost ящиков, world с какого мира на полке, group цвет карточки, fan кто любит её больше всех, n номер в сохранении: не менять никогда.
export type Item = { n: number, en: string, ru: string, w: number, d: number, h: number, tall: number?, kind: string, low: boolean?, cost: number, world: number, group: string, fan: string, many: number?, front: boolean?, long: number? }
Decor.items = {
	snowball = { n = 1, en = "Snow Ball", ru = "Снежный ком", w = 1, d = 1, h = 3.8, kind = "roll", cost = 1, world = 1, group = "play", fan = "frost_jerboa" },
	drum = { n = 2, en = "Bounce Drum", ru = "Прыг-барабан", w = 3, d = 3, h = 2.6, tall = 3.6, kind = "top", cost = 3, world = 2, group = "play", fan = "grove_tortoise" },
	slide = { n = 3, en = "Tongue Slide", ru = "Горка-язык", w = 3, d = 5, h = 7, kind = "top", cost = 8, world = 2, group = "play", fan = "snow_markhor", front = true, long = 6.2 },
	tunnel = { n = 4, en = "Sock Tunnel", ru = "Труба-чулок", w = 2, d = 4, h = 6.8, kind = "inside", cost = 3, world = 1, group = "play", fan = "candy_baku" },
	box = { n = 5, en = "Gift Box", ru = "Коробка с бантом", w = 2, d = 2, h = 5.5, kind = "inside", cost = 1, world = 1, group = "play", fan = "night_panther" },
	post = { n = 6, en = "Scratch Post", ru = "Столб-чесун", w = 1, d = 1, h = 9.3, kind = "around", cost = 3, world = 1, group = "play", fan = "lava_babirusa" },
	piano = { n = 7, en = "Paw Piano", ru = "Лапопианино", w = 4, d = 2, h = 0.8, tall = 1.8, kind = "top", cost = 3, world = 6, group = "play", fan = "candy_kraken" },
	nest = { n = 8, en = "Straw Nest", ru = "Соломенное гнездо", w = 3, d = 3, h = 1.6, tall = 2.7, kind = "top", low = true, cost = 1, world = 1, group = "rest", fan = "void_tarasque", long = 6.6 },
	puff = { n = 9, en = "Mallow Puff", ru = "Зефирный пуф", w = 2, d = 2, h = 3, kind = "top", cost = 3, world = 6, group = "rest", long = 6, fan = "yeti_king" },
	bowl = { n = 10, en = "Big Bowl", ru = "Большая миска", w = 2, d = 2, h = 3.7, kind = "around", low = true, cost = 1, world = 1, group = "food", fan = "storm_wolf" },
	pond = { n = 11, en = "Splash Pond", ru = "Пруд-лужа", w = 4, d = 4, h = 3.6, kind = "inside", cost = 8, world = 2, group = "food", fan = "frost_narwhal" },
	shower = { n = 12, en = "Mammoth Shower", ru = "Душ-мамонтёнок", w = 2, d = 2, h = 6.7, kind = "around", cost = 3, world = 2, group = "food", fan = "frost_mammoth" },
	stove = { n = 13, en = "Bagel Stove", ru = "Печка-бубличница", w = 2, d = 2, h = 8.9, kind = "around", cost = 8, world = 1, group = "food", fan = "spirit_stag" },
	lantern = { n = 14, en = "Camp Lantern", ru = "Фонарь", w = 1, d = 1, h = 11.7, kind = "around", cost = 3, world = 1, group = "light", fan = "nebula_quetzal" },
	fire = { n = 15, en = "Cozy Fire", ru = "Костёр", w = 3, d = 3, h = 8, kind = "around", cost = 3, world = 1, group = "light", fan = "storm_wolf" },
	fir = { n = 16, en = "Snow Fir", ru = "Снежная ёлка", w = 2, d = 2, h = 13, kind = "around", cost = 3, world = 2, group = "nature", fan = "moss_shoebill" },
	drift = { n = 17, en = "Dive Drift", ru = "Сугроб-ныряльник", w = 3, d = 3, h = 5.6, kind = "inside", cost = 1, world = 2, group = "nature", fan = "frost_jerboa" },
	fence = { n = 18, en = "Paw Fence", ru = "Заборчик с лапой", w = 3, d = 1, h = 3.2, kind = "around", low = true, cost = 1, world = 1, group = "fence", fan = "spirit_stag", many = 40 },
	carpet = { n = 19, en = "Red Carpet", ru = "Красный ковёр", w = 2, d = 4, h = 0.15, kind = "flat", cost = 1, world = 1, group = "fence", fan = "sun_lion" },
	slip = { n = 20, en = "Slip Strip", ru = "Ледянка", w = 2, d = 4, h = 0.15, kind = "flat", cost = 1, world = 2, group = "fence", fan = "leaf_pangolin" },
	den = { n = 21, en = "Beast Den", ru = "Домик-зверь", w = 4, d = 4, h = 12, kind = "inside", cost = 8, world = 1, group = "home", fan = "astral_leviathan" },
	snail = { n = 22, en = "Snail Player", ru = "Патефон-улитка", w = 2, d = 2, h = 7, kind = "around", cost = 8, world = 8, group = "pretty", fan = "ember_tarsier" },
	gong = { n = 23, en = "Big Gong", ru = "Большой гонг", w = 3, d = 1, h = 9, kind = "around", cost = 3, world = 5, group = "pretty", fan = "storm_wolf" },
	puffer = { n = 24, en = "Puff Shroom", ru = "Пых-гриб", w = 2, d = 2, h = 5.6, kind = "around", cost = 3, world = 8, group = "pretty", fan = "inferno_dragon" },
	hoop = { n = 25, en = "Stretchy Hoop", ru = "Обруч-тянучка", w = 3, d = 1, h = 8, kind = "under", cost = 3, world = 1, group = "play", fan = "dune_secretary" },
	ball = { n = 26, en = "Giant Ball", ru = "Мяч-великан", w = 2, d = 2, h = 7, kind = "roll", cost = 3, world = 2, group = "play", fan = "sun_lion" },
	tent = { n = 27, en = "Royal Tent", ru = "Царский шатёр", w = 3, d = 3, h = 10.4, kind = "inside", cost = 8, world = 1, group = "rest", fan = "celestial_qilin" },
	fish = { n = 28, en = "Fish Line", ru = "Рыбная верёвка", w = 3, d = 1, h = 7.5, kind = "around", cost = 3, world = 2, group = "food", fan = "night_panther" },
	fountain = { n = 29, en = "Ice Fountain", ru = "Ледяной фонтан", w = 3, d = 3, h = 8, kind = "around", cost = 8, world = 2, group = "food", fan = "crystal_dragon" },
	leaves = { n = 30, en = "Leaf Pile", ru = "Куча листьев", w = 3, d = 3, h = 4.1, kind = "inside", cost = 1, world = 3, group = "nature", fan = "leaf_pangolin" },
	bush = { n = 31, en = "Berry Bush", ru = "Ягодный куст", w = 2, d = 2, h = 5.6, kind = "around", cost = 3, world = 3, group = "nature", fan = "moon_moth" },
	pup = { n = 32, en = "Snow Pup", ru = "Снежный щенок", w = 1, d = 1, h = 5, kind = "around", cost = 1, world = 2, group = "nature", fan = "storm_wolf" },
	arch = { n = 33, en = "High-Five Arch", ru = "Арка-ладошки", w = 4, d = 1, h = 18, kind = "under", cost = 8, world = 2, group = "fence", fan = "yeti_king" },
	tile = { n = 34, en = "Print Tile", ru = "Плитка со следом", w = 1, d = 1, h = 0.2, kind = "flat", cost = 1, world = 1, group = "fence", fan = "moss_shoebill", many = 40 },
	bench = { n = 35, en = "Fluffy Bench", ru = "Мохнатая скамейка", w = 3, d = 1, h = 4.2, kind = "around", cost = 3, world = 1, group = "home", fan = "celestial_qilin" },
	cactus = { n = 36, en = "Huggy Cactus", ru = "Кактус-обнимашка", w = 2, d = 1, h = 8, kind = "around", cost = 3, world = 5, group = "pretty", fan = "sand_moloch" },
} :: { [string]: Item }
Decor.order = {} :: { string } -- по номеру
for id in Decor.items do
	table.insert(Decor.order, id)
end
table.sort(Decor.order, function(a, b)
	return Decor.items[a].n < Decor.items[b].n
end)

-- cx, cz: ближняя к дороге левая клетка следа, с нуля. r: четверти оборота.
export type Thing = { id: string, cx: number, cz: number, r: number }

-- Сколько клеток вещь занимает вдоль x и z.
function Decor.size(id: string, r: number): (number, number)
	local it = Decor.items[id]
	if r % 2 == 1 then
		return it.d, it.w
	end
	return it.w, it.d
end

-- Середина следа на снегу, в системе двора.
function Decor.at(t: Thing): CFrame
	local w, d = Decor.size(t.id, t.r)
	return CFrame.new((t.cx + w / 2) * Decor.CELL - Decor.W * Decor.CELL / 2, FLOOR, (t.cz + d / 2) * Decor.CELL) * CFrame.Angles(0, t.r * math.pi / 2, 0)
end

-- Какая клетка следа должна быть первой, чтобы середина вещи пришлась ближе всего к точке двора.
function Decor.snap(id: string, r: number, x: number, z: number): Thing
	local w, d = Decor.size(id, r)
	return {
		id = id,
		cx = math.clamp(math.round((x + Decor.W * Decor.CELL / 2) / Decor.CELL - w / 2), 0, Decor.W - w),
		cz = math.clamp(math.round(z / Decor.CELL - d / 2), 0, Decor.L - d),
		r = r,
	}
end

-- Вход с дороги и площадка гостя свободны всегда: x, z, ширина, глубина в клетках.
Decor.KEEP = { { 7, 0, 4, 2 }, { 6, Decor.L - 4, 6, 4 } }
local function touch(ax: number, az: number, aw: number, ad: number, bx: number, bz: number, bw: number, bd: number): boolean
	return ax < bx + bw and bx < ax + aw and az < bz + bd and bz < az + ad
end

-- Задевает ли вещь место саней.
function Decor.blocks(t: Thing, crate: Vector3?): boolean
	if not crate then
		return false
	end
	local w, d = Decor.size(t.id, t.r)
	return touch(t.cx, t.cz, w, d, math.round((crate.X + 31.5) / 3.5) - 2, math.round(crate.Z / 3.5) - 2, 4, 4)
end

-- Место саней с ящиком у того, кто сейчас строит на этом экране (Build). Сервер передаёт его сам.
Decor.shut = nil :: Vector3?
-- Можно ли поставить. skip: номер вещи в списке, которую двигают. crate: место саней, false: не смотреть. Ровные лежат под остальными, но не друг на друге.
function Decor.free(list: { Thing }, t: Thing, skip: number?, crate: (Vector3 | false)?): boolean
	local it = Decor.items[t.id]
	if not it then
		return false
	end
	local w, d = Decor.size(t.id, t.r)
	if t.cx < 0 or t.cz < 0 or t.cx + w > Decor.W or t.cz + d > Decor.L then
		return false
	end
	if crate ~= false and Decor.blocks(t, crate or Decor.shut) then
		return false
	end
	if it.kind ~= "flat" then
		for _, k in Decor.KEEP do
			if touch(t.cx, t.cz, w, d, k[1], k[2], k[3], k[4]) then
				return false
			end
		end
	end
	for i, o in list do
		if i ~= skip and (Decor.items[o.id].kind == "flat") == (it.kind == "flat") then
			local ow, od = Decor.size(o.id, o.r)
			if touch(t.cx, t.cz, w, d, o.cx, o.cz, ow, od) then
				return false
			end
		end
	end
	return true
end

-- Ближайшее годное место к желаемому. Поворот сохраняем, поворачиваем сами только если иначе не встаёт. nil: двор полон.
function Decor.near(list: { Thing }, t: Thing, skip: number?, crate: Vector3?): Thing?
	for turn = 0, 1 do
		local r = (t.r + turn) % 4
		local w, d = Decor.size(t.id, r)
		local best: Thing?, least = nil, math.huge
		for cx = 0, Decor.W - w do
			for cz = 0, Decor.L - d do
				local far = (cx - t.cx) ^ 2 + (cz - t.cz) ^ 2
				if far < least then
					local try = { id = t.id, cx = cx, cz = cz, r = r }
					if Decor.free(list, try, skip, crate) then
						best, least = try, far
					end
				end
			end
		end
		if best then
			return best
		end
	end
	return nil
end

-- Свободный круг в шесть шагов поближе к желаемому месту: туда встают сани с ящиком. nil: двор занят весь.
function Decor.crate(list: { Thing }, want: Vector3): Vector3?
	local best: Vector3?, least = nil, math.huge
	for cx = 1, Decor.W - 5 do
		for cz = 2, Decor.L - 6 do -- у забора к нему не подойти
			local x, z = (cx + 2) * 3.5 - 31.5, (cz + 2) * 3.5
			local far = (x - want.X) ^ 2 + (z - want.Z) ^ 2
			if far < least then
				local ok = true
				for _, t in list do
					local w, d = Decor.size(t.id, t.r)
					ok = ok and not touch(cx, cz, 4, 4, t.cx, t.cz, w, d)
				end
				for _, k in Decor.KEEP do
					ok = ok and not touch(cx, cz, 4, 4, k[1], k[2], k[3], k[4])
				end
				if ok then
					best, least = Vector3.new(x, 0, z), far
				end
			end
		end
	end
	return best
end
-- Сколько таких стоит.
function Decor.count(list: { Thing }, id: string): number
	local n = 0
	for _, t in list do
		n += if t.id == id then 1 else 0
	end
	return n
end

-- Сколько одинаковых можно.
function Decor.many(id: string): number
	return Decor.items[id].many or Decor.MANY
end

-- Бонус двора. Правило одно: каждая стоящая вещь прибавляет своё, вторая такая же вдвое меньше, третья ещё вдвое. Дробь отбрасываем.
-- Вид зависит от рода вещи, сила от цены. Проценты одного вида складываются и упираются в потолок.
Decor.KINDS = { "speed", "coins", "luck" } -- тренировка, монеты, удача
Decor.KIND = { play = "speed", rest = "speed", food = "coins", light = "coins", home = "coins", nature = "luck", fence = "luck", pretty = "luck" } :: { [string]: string }
Decor.GIVE = { [1] = 3, [3] = 6, [8] = 10 } :: { [number]: number } -- ящиков стоит, процентов даёт первая
Decor.TOP = 60
Decor.GIFT = "box" -- что дарят новичку без ящиков
export type Bonus = { [string]: number }
-- Сколько процентов даёт n-я такая же.
function Decor.gives(id: string, n: number): number
	return Decor.GIVE[Decor.items[id].cost] // 2 ^ (n - 1)
end
function Decor.bonus(list: { Thing }): Bonus
	local out: Bonus, have: { [string]: number } = { speed = 0, coins = 0, luck = 0 }, {}
	for _, t in list do
		have[t.id] = (have[t.id] or 0) + 1
		out[Decor.KIND[Decor.items[t.id].group]] += Decor.gives(t.id, have[t.id])
	end
	for kind, n in out do
		out[kind] = math.min(Decor.TOP, n)
	end
	return out
end

-- Запись: четыре знака на вещь (номер двумя, потом место и поворот), порядок сохраняется.
local ABC = "0123456789abcdefghijklmnopqrstuvwxyzABCDEFGHIJKLMNOPQRSTUVWXYZ-_"
local function put(v: number, n: number): string
	local out = ""
	for _ = 1, n do
		out = ABC:sub(v % 64 + 1, v % 64 + 1) .. out
		v = v // 64
	end
	return out
end
local function get(s: string): number?
	local v = 0
	for c in s:gmatch(".") do
		local at = ABC:find(c, 1, true)
		if not at then
			return nil
		end
		v = v * 64 + at - 1
	end
	return v
end
local byN: { [number]: string } = {}
for id, it in Decor.items do
	byN[it.n] = id
end
function Decor.pack(list: { Thing }): string
	local out = {}
	for _, t in list do
		table.insert(out, put(Decor.items[t.id].n, 2) .. put((t.cz * Decor.W + t.cx) * 4 + t.r, 2))
	end
	return table.concat(out)
end
-- Чужое, битое и то, чему нет места, пропускаем.
function Decor.unpack(raw: any): { Thing }
	local list: { Thing } = {}
	local s: string = if type(raw) == "string" then raw else ""
	for i = 1, math.min(#s, Decor.MAX * 4), 4 do
		local n, v = get(s:sub(i, i + 1)), get(s:sub(i + 2, i + 3))
		local id = n and byN[n]
		if id and v and i + 3 <= #s then
			local t = { id = id, cx = v // 4 % Decor.W, cz = v // 4 // Decor.W, r = v % 4 }
			if Decor.free(list, t, nil, false) then
				table.insert(list, t)
			end
		end
	end
	return list
end

-- Из расстановки остаётся то, что куплено, и не больше предела одинаковых. Лишнее уходит на полку.
function Decor.owned(list: { Thing }, own: { [string]: number }): { Thing }
	local out: { Thing } = {}
	for _, t in list do
		if Decor.count(out, t.id) < math.min(own[t.id] or 0, Decor.many(t.id)) then
			table.insert(out, t)
		end
	end
	return out
end

-- Готовые дворы ступеней 1, 2, 3: справа огонь, лежанка и дом, слева горки и лёд, середина и проход к калитке свободны.
local function set(...: { any }): { Thing }
	local out: { Thing } = {}
	for i, t in { ... } do
		out[i] = { id = t[1], cx = t[2], cz = t[3], r = t[4] or 0 }
	end
	return out
end
Decor.START = {
	set(
		{ "fire", 14, 8 }, { "nest", 15, 12, 1 }, { "lantern", 13, 2 },
		{ "slip", 1, 5 }, { "drift", 1, 9 }, { "snowball", 4, 3 }, { "puffer", 0, 17, 3 }
	),
	set(
		{ "fire", 14, 8 }, { "nest", 15, 12, 1 }, { "bench", 17, 8, 1 }, { "lantern", 13, 2 }, { "bowl", 15, 4, 1 }, { "fir", 16, 0 },
		{ "slip", 1, 5 }, { "drift", 1, 9 }, { "snowball", 4, 3 }, { "box", 0, 1, 3 }, { "tunnel", 1, 13 }, { "puffer", 0, 18, 3 }, { "lantern", 0, 22 }, { "fir", 0, 25 }
	),
	set(
		{ "carpet", 8, 0 }, { "fire", 14, 8 }, { "bench", 17, 8, 1 }, { "nest", 15, 12, 1 }, { "den", 14, 16, 1 }, { "fountain", 14, 3 }, { "lantern", 12, 1 }, { "fir", 16, 0 }, { "snail", 16, 21, 1 }, { "fir", 16, 26 },
		{ "lantern", 5, 1 }, { "box", 0, 1, 3 }, { "snowball", 4, 3 }, { "slip", 1, 4 }, { "drift", 1, 8 }, { "pond", 0, 12 }, { "bowl", 0, 17, 3 }, { "puffer", 0, 20, 3 }, { "slide", 0, 23, 3 },
		{ "tile", 7, 3 }, { "tile", 10, 3 }, { "post", 17, 24 }
	),
} :: { { Thing } }

-- Двор ещё не трогали: стоит ровно то, что выдано на входе. given: на полке может лежать подаренное.
function Decor.novice(list: { Thing }, own: { [string]: number }, given: boolean?): boolean
	local L = Decor.pack(list)
	for _, ready in Decor.START do
		if L == Decor.pack(ready) then
			for id, n in own do
				if n > Decor.count(ready, id) + (if given and id == Decor.GIFT then 1 else 0) then
					return false
				end
			end
			return true
		end
	end
	return false
end

return Decor
