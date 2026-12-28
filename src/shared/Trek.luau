--!strict
-- Походы питомцев и стройка лагеря: времена, добыча, цены и правила. Замысел в docs/trek.md, темп считает tools/test/trek.py.
-- Время всюду серверное, os.time(). Функции меняют только переданный раздел сохранения и ничего не ждут: их зовут сервер и проверки.
local PetData = require(script.Parent.PetData)

local Trek = {
	GOODS = { "res_ice", "res_log", "res_crystal", "res_brick", "res_candy", "res_coal", "res_shroom", "res_star" }, -- по номеру мира
	SHORT = { time = 3600, load = 3 },
	LONG = { time = 8 * 3600, load = 10 },
	FIRST = 240, -- самый первый поход: вернутся через четыре минуты с полным рюкзаком
	HOME = 1.4, -- питомец из этого мира несёт больше
	RIDES = 4, -- сколько заездов в день приносят по одной вещи
	CURIOS = 3, -- диковинок в каждом мире
	CURIO = { short = 0.08, long = 0.2 }, -- удача найти диковинку, на седьмой поход в мир наверняка
	SURE = 7,
	SLOTS = 3,
	STAGES = 3,
	STOVE = { 1, 2, 4 }, -- сколько яиц сидит на печи и как долго
	STOVE_TIME = 8 * 3600,
	SEATS = { 2, 4, 6 }, -- места на карусели
	SOUP = { cost = 4, time = 600 }, -- суп: сколько вещей и сколько держится
	STATUE = 30, -- сменить фигуру на памятнике, льдом
	HORN = 20, -- как часто можно трубить
	MOST = 1e6,
}
export type Build = { id: string, world: { number }, cost: { number } } -- world: какого мира вещь просит каждая ступень
local PRICE = { 10, 40, 120 }
Trek.BUILDS = {
	{ id = "trail", world = { 1, 2, 5 }, cost = { 0, 10, 40 } }, -- первая ступень есть у каждого
	{ id = "stove", world = { 2, 4, 6 }, cost = PRICE },
	{ id = "home", world = { 2, 3, 7 }, cost = PRICE },
	{ id = "wheel", world = { 2, 5, 8 }, cost = PRICE },
	{ id = "kettle", world = { 1, 4, 6 }, cost = PRICE },
	{ id = "horn", world = { 1, 3, 8 }, cost = PRICE },
	{ id = "scope", world = { 1, 3, 8 }, cost = PRICE },
	{ id = "stand", world = { 1, 4, 7 }, cost = PRICE },
} :: { Build }
Trek.byId = {} :: { [string]: Build }
for _, b in Trek.BUILDS do
	Trek.byId[b.id] = b
end

-- at: когда вернётся, 0 дома. uid и w остаются после возвращения: «Всех» шлёт тех же туда же.
export type Out = { w: number, at: number, n: number, uid: string?, s: string?, m: string?, g: string?, long: boolean?, from: number? }
export type Data = {
	Goods: { number }, Built: { [string]: number }, Out: { Out }, Gone: number,
	Miss: { number }, Curio: { [string]: boolean }, -- походов в мир без находки, «мир:номер» найденных
	Ride: { Day: number, Got: number }, Eggs: { { egg: string, at: number } }, Stand: string?,
}
function Trek.default(): Data
	return {
		Goods = table.create(#Trek.GOODS, 0), Built = { trail = 1 }, Out = { { w = 1, at = 0, n = 0 }, { w = 1, at = 0, n = 0 }, { w = 1, at = 0, n = 0 } }, Gone = 0,
		Miss = table.create(#Trek.GOODS, 0), Curio = {}, Ride = { Day = -1, Got = 0 }, Eggs = {},
	}
end

function Trek.level(t: Data, id: string): number
	return t.Built[id] or 0
end
-- Сколько принесёт.
function Trek.load(species: string, world: number, long: boolean): number
	local pet = PetData.pets[species]
	return math.floor((if long then Trek.LONG.load else Trek.SHORT.load) * (if pet and pet.zone == world then Trek.HOME else 1) + 0.5)
end
-- Кто где: "slot" питомца в пути или nil.
function Trek.where(t: Data, uid: string, now: number): number?
	for i, out in t.Out do
		if out.uid == uid and out.at > now then
			return i
		end
	end
	return nil
end
-- Ушёл из упряжки в поход и снова понадобился: возвращается пустым. Кто уже пришёл с добычей, её не теряет.
function Trek.recall(t: Data, pets: { [string]: any }, team: { string }, now: number)
	for _, out in t.Out do
		if out.at > now and (not out.uid or not pets[out.uid] or table.find(team, out.uid)) then
			out.at = 0
		end
	end
end
function Trek.send(t: Data, slot: number, uid: string, pet: any, world: number, long: boolean, now: number): string?
	local out = t.Out[slot]
	if not out or slot > Trek.level(t, "trail") then
		return "Locked"
	end
	if out.at > 0 then
		return "Busy"
	end
	for _, other in t.Out do
		if other.uid == uid and other.at > 0 then
			return "Busy"
		end
	end
	local first = t.Gone == 0
	long = long or first
	out.w, out.uid, out.s, out.m, out.g, out.long, out.from = world, uid, pet.s, pet.m, pet.g, long, now
	out.n = Trek.load(pet.s, world, long)
	out.at = now + (if first then Trek.FIRST elseif long then Trek.LONG.time else Trek.SHORT.time)
	t.Gone += 1
	return nil
end
-- Забирает добычу. Второй такой же запрос видит пустое место. roll от 0 до 1, pick выбирает находку.
function Trek.take(t: Data, slot: number, now: number, roll: number, pick: number): (string?, { w: number, n: number, curio: number? }?)
	local out = t.Out[slot]
	if not out or out.at == 0 then
		return "Empty", nil
	end
	if out.at > now then
		return "TooEarly", nil
	end
	out.at = 0
	local w = out.w
	t.Goods[w] = math.min(Trek.MOST, t.Goods[w] + out.n)
	local left: { number } = {}
	for i = 1, Trek.CURIOS do
		if not t.Curio[`{w}:{i}`] then
			table.insert(left, i)
		end
	end
	local found: number? = nil
	if #left > 0 then
		t.Miss[w] += 1
		if t.Miss[w] >= Trek.SURE or roll < (if out.long then Trek.CURIO.long else Trek.CURIO.short) then
			found = left[math.clamp(math.floor(pick * #left) + 1, 1, #left)]
			t.Curio[`{w}:{found}`], t.Miss[w] = true, 0
		end
	end
	return nil, { w = w, n = out.n, curio = found }
end
-- Заезд приносит вещь того мира, до которого доехал. Возвращает мир или nil, если на сегодня всё.
function Trek.ride(t: Data, world: number, day: number): number?
	if t.Ride.Day ~= day then
		t.Ride = { Day = day, Got = 0 }
	end
	if t.Ride.Got >= Trek.RIDES then
		return nil
	end
	t.Ride.Got += 1
	t.Goods[world] = math.min(Trek.MOST, t.Goods[world] + 1)
	return world
end
-- Строит именно ступень stage: повторный запрос следующую не купит.
function Trek.build(t: Data, id: string, stage: number): string?
	local b = Trek.byId[id]
	if not b or stage < 1 or stage > Trek.STAGES then
		return "Unknown"
	end
	if Trek.level(t, id) ~= stage - 1 then
		return "Done"
	end
	if not Trek.pay(t, b.world[stage], b.cost[stage]) then
		return "NotEnough"
	end
	t.Built[id] = stage
	return nil
end
function Trek.pay(t: Data, world: number, cost: number): boolean
	if t.Goods[world] < cost then
		return false
	end
	t.Goods[world] -= cost
	return true
end
function Trek.curios(t: Data): number
	local n = 0
	for _ in t.Curio do
		n += 1
	end
	return n
end

-- Ступени всех построек одной строкой по порядку BUILDS: её видят все игроки.
function Trek.write(t: Data): string
	local out = {}
	for i, b in Trek.BUILDS do
		out[i] = tostring(Trek.level(t, b.id))
	end
	return table.concat(out, "")
end
function Trek.read(text: string?): { [string]: number }
	local out: { [string]: number } = {}
	for i, b in Trek.BUILDS do
		out[b.id] = tonumber(string.sub(text or "", i, i)) or (if b.id == "trail" then 1 else 0)
	end
	return out
end

-- Раздел из сохранения приводится к возможному. Возвращает, было ли что чинить. known: знает ли сервер такое яйцо.
function Trek.fix(raw: any, now: number, known: (any) -> boolean): (Data, boolean)
	local t: any = if type(raw) == "table" then raw else {}
	local bad = raw ~= nil and t ~= raw
	if raw == nil then -- сохранение до походов
		return Trek.default(), false
	end
	local clean: any = Trek.default()
	local function number(v: any, low: number, high: number): number
		local n = if type(v) == "number" and math.abs(v) < math.huge then math.clamp(math.floor(v), low, high) else low
		bad = bad or n ~= v
		return n
	end
	local function map(v: any): any
		bad = bad or type(v) ~= "table"
		return if type(v) == "table" then v else {}
	end
	local goods, miss, built, outs, ride = map(t.Goods), map(t.Miss), map(t.Built), map(t.Out), map(t.Ride)
	for i in Trek.GOODS do
		clean.Goods[i], clean.Miss[i] = number(goods[i], 0, Trek.MOST), number(miss[i], 0, 1000)
	end
	for _, b in Trek.BUILDS do
		if built[b.id] ~= nil then
			clean.Built[b.id] = number(built[b.id], if b.id == "trail" then 1 else 0, Trek.STAGES)
		end
	end
	for i in clean.Out do
		local out = map(outs[i])
		if out.at ~= 0 and not (PetData.pets[out.s] and PetData.MUTATION[out.m] and type(out.uid) == "string") then
			bad = true
			continue
		end
		clean.Out[i] = {
			w = number(out.w, 1, #Trek.GOODS), at = number(out.at, 0, now + Trek.LONG.time), n = number(out.n, 0, 100), long = if out.long ~= nil then out.long == true else nil, from = if out.from ~= nil then number(out.from, 0, now + Trek.LONG.time) else nil,
			uid = if type(out.uid) == "string" then out.uid else nil, s = out.s, m = out.m, g = if PetData.TIER[out.g] then out.g else nil,
		}
	end
	clean.Gone = number(t.Gone, 0, 1e9)
	clean.Ride = { Day = number(ride.Day, -1, 1e9), Got = number(ride.Got, 0, 100) }
	for key, yes in map(t.Curio) do
		local a, b = string.match(tostring(key), "^(%d):(%d)$")
		local w, i = tonumber(a) or 0, tonumber(b) or 0
		if yes == true and Trek.GOODS[w] and i >= 1 and i <= Trek.CURIOS then
			clean.Curio[key] = true
		else
			bad = true
		end
	end
	for _, nest in map(t.Eggs) do
		if type(nest) == "table" and known(nest.egg) and #clean.Eggs < Trek.STOVE[#Trek.STOVE] then
			table.insert(clean.Eggs, { egg = nest.egg, at = number(nest.at, 0, now + Trek.STOVE_TIME) })
		else
			bad = true
		end
	end
	local s, m = string.match(tostring(t.Stand), "^([%w_]+):(%w+)")
	if s and PetData.pets[s :: string] and PetData.MUTATION[m :: string] then
		clean.Stand = t.Stand
	elseif t.Stand ~= nil then
		bad = true
	end
	return clean, bad
end

return Trek
