--!strict
-- Воздушный шар и стройка лагеря: сколько ящиков набралось, что строится следующим. Замысел в docs/trek.md, темп считает tools/test/trek.py.
-- Время серверное, секунды с дробью (Workspace:GetServerTimeNow). Функции меняют только переданный раздел сохранения и ничего не ждут: их зовут сервер и проверки.
local PetData = require(script.Parent.PetData)

local Trek = {
	FULL = 10, -- ящиков в полном мешке
	TIME = 8 * 3600, -- за сколько он наполняется
	CURVE = 0.7, -- сначала быстрее: короткий полёт тоже что-то даёт
	QUICK = 60, -- пока не построено ничего, мешок полон за минуту
	RIDERS = 4, -- мест в корзине
	SEND = 10, -- раньше обратно не позвать: шар ещё взлетает
	LAND = 15, -- столько он садится и сдувается, потом летит снова
	CURIOS = 1, -- диковинок в каждом мире
	STONE = 10, -- когда построено всё, столько ящиков стоит камень в постамент памятника
	STONES = 12, -- столько камней видно, дальше растёт только число
	CURIO = 0.02, -- удача найти диковинку на каждый ящик, на семидесятом наверняка
	SURE = 70,
	WORLDS = 8,
	STOVE = { 1, 2, 4 }, -- сколько яиц сидит на печи и как долго
	STOVE_TIME = 8 * 3600,
	SEATS = { 2, 4, 6 }, -- места на карусели
	SOUP = 600, -- сколько стоит сваренный суп
	HORN = 20, -- как часто можно трубить
}
-- Мир меняет только вид мешка.
Trek.LOOK = { "haul_snow", "haul_snow", "haul_snow", "haul_lava", "haul_candy", "haul_lava", "haul_candy", "haul_lava" }
-- Порядок стройки задан: сначала по одной постройке каждого вида, потом печь, карусель и памятник растут дальше.
Trek.ORDER = {
	{ id = "stove", stage = 1, cost = 10 }, { id = "home", stage = 1, cost = 10 }, { id = "wheel", stage = 1, cost = 10 }, { id = "kettle", stage = 1, cost = 10 },
	{ id = "horn", stage = 1, cost = 10 }, { id = "scope", stage = 1, cost = 10 }, { id = "stand", stage = 1, cost = 10 },
	{ id = "stove", stage = 2, cost = 30 }, { id = "wheel", stage = 2, cost = 30 }, { id = "stand", stage = 2, cost = 30 },
	{ id = "stove", stage = 3, cost = 60 }, { id = "wheel", stage = 3, cost = 60 }, { id = "stand", stage = 3, cost = 60 },
} :: { Step }
export type Step = { id: string, stage: number, cost: number }
Trek.IDS = { "stove", "home", "wheel", "kettle", "horn", "scope", "stand" }

export type Fly = { from: number, w: number, quick: boolean?, who: { string } } -- who: номера питомцев в корзине
export type Data = {
	Step: number, Have: number, Stones: number, -- сколько ступеней построено, сколько ящиков лежит в следующей, камней в памятнике
	Fly: Fly?, Gone: number, Down: number, -- когда шар позвали в последний раз
	Miss: number, Curio: { [string]: boolean }, -- ящиков без находки, «мир:номер» найденных
	Eggs: { { egg: string, at: number } },
}
function Trek.default(): Data
	return { Step = 0, Have = 0, Stones = 0, Gone = 0, Down = 0, Miss = 0, Curio = {}, Eggs = {} }
end

-- Ступени всех построек после step покупок.
function Trek.built(step: number): { [string]: number }
	local out: { [string]: number } = {}
	for _, id in Trek.IDS do
		out[id] = 0
	end
	for i = 1, math.min(step, #Trek.ORDER) do
		out[Trek.ORDER[i].id] = Trek.ORDER[i].stage
	end
	return out
end
function Trek.level(t: Data, id: string): number
	return Trek.built(t.Step)[id] or 0
end
-- Что строится следующим и сколько это стоит. Когда построено всё, это ещё один камень.
function Trek.next(step: number): Step
	return Trek.ORDER[step + 1] or { id = "stand", stage = 3, cost = Trek.STONE }
end
-- Насколько полон мешок, от 0 до 1.
function Trek.fill(from: number, quick: boolean?, now: number): number
	local t = math.max(0, now - from)
	return if quick then math.min(1, t / Trek.QUICK) else math.min(1, t / Trek.TIME) ^ Trek.CURVE
end
function Trek.load(from: number, quick: boolean?, now: number): number
	return math.floor(Trek.FULL * Trek.fill(from, quick, now) + 1e-6)
end
-- Когда в мешке будет n ящиков, секунд от взлёта.
function Trek.when(n: number, quick: boolean?): number
	return if quick then Trek.QUICK * n / Trek.FULL else Trek.TIME * (n / Trek.FULL) ^ (1 / Trek.CURVE)
end

-- Кто полетит: свободные, сначала разные виды, сильные раньше.
function Trek.crew(pets: { [string]: any }, team: { string }): { string }
	local all: { { uid: string, s: string, p: number } } = {}
	for uid, pet in pets do
		if PetData.pets[pet.s] and not table.find(team, uid) then
			table.insert(all, { uid = uid, s = pet.s, p = PetData.power(pet.s, pet.m, pet.x, pet.g) })
		end
	end
	table.sort(all, function(a: any, b: any)
		return if a.p == b.p then a.uid < b.uid else a.p > b.p
	end)
	local out: { string }, seen: { [string]: boolean } = {}, {}
	for pass = 1, 2 do
		for _, one in all do
			if #out < Trek.RIDERS and (pass == 1) == not seen[one.s] and not table.find(out, one.uid) then
				seen[one.s] = true
				table.insert(out, one.uid)
			end
		end
	end
	return out
end
function Trek.flying(t: Data, uid: string): boolean
	return t.Fly ~= nil and table.find(t.Fly.who, uid) ~= nil
end
-- Кого взяли в упряжку или отдали, тот в корзине больше не сидит. Шар летит дальше и ящиков не теряет.
function Trek.recall(t: Data, pets: { [string]: any }, team: { string })
	local fly = t.Fly
	if fly then
		for i = #fly.who, 1, -1 do
			if not pets[fly.who[i]] or table.find(team, fly.who[i]) then
				table.remove(fly.who, i)
			end
		end
	end
end
function Trek.send(t: Data, who: { string }, world: number, now: number): string?
	if t.Fly or now < t.Down + Trek.LAND then
		return "Busy"
	end
	if #who == 0 then
		return "Nobody"
	end
	t.Fly = { from = now, w = world, quick = if t.Step == 0 then true else nil, who = who }
	t.Gone += 1
	return nil
end
export type Got = { n: number, step: number, have: number, stones: number, w: number, curio: string? } -- step, have и stones: какими были до возвращения
-- Позвали: ящики сразу идут в стройку. Второй такой же запрос видит пустое небо. roll от 0 до 1, pick выбирает находку.
function Trek.call(t: Data, now: number, roll: number, pick: number): (string?, Got?)
	local fly = t.Fly
	if not fly then
		return "Empty", nil
	end
	if now < fly.from + Trek.SEND then
		return "TooEarly", nil
	end
	local n = Trek.load(fly.from, fly.quick, now)
	if n < 1 then -- мешок пустой, звать незачем
		return "TooEarly", nil
	end
	local got: Got = { n = n, step = t.Step, have = t.Have, stones = t.Stones, w = fly.w }
	t.Fly, t.Down = nil, now
	t.Have += n
	while t.Have >= Trek.next(t.Step).cost do
		t.Have -= Trek.next(t.Step).cost
		if Trek.ORDER[t.Step + 1] then
			t.Step += 1
		else
			t.Stones += 1
		end
	end
	if n > 0 and t.Gone > 1 then -- в первый раз смотрят на постройку
		local left: { string } = {}
		for w = 1, fly.w do
			for i = 1, Trek.CURIOS do
				if not t.Curio[`{w}:{i}`] then
					table.insert(left, `{w}:{i}`)
				end
			end
		end
		t.Miss = math.min(1000, t.Miss + n)
		if #left > 0 and (t.Miss >= Trek.SURE or roll < Trek.CURIO * n) then
			got.curio = left[math.clamp(math.floor(pick * #left) + 1, 1, #left)]
			t.Curio[got.curio :: string], t.Miss = true, 0
		end
	end
	return nil, got
end
-- Стройку видят все: сколько ступеней, сколько ящиков в следующей, сколько камней.
function Trek.write(t: Data): string
	return `{t.Step}:{t.Have}:{t.Stones}`
end
function Trek.read(text: string?): (number, number, number)
	local a, b, c = string.match(text or "", "^(%d+):(%d+):(%d+)$")
	return math.min(tonumber(a) or 0, #Trek.ORDER), tonumber(b) or 0, tonumber(c) or 0
end
-- Диковинки строкой: из каких миров.
function Trek.writeCurios(t: Data): string
	local out = ""
	for w = 1, Trek.WORLDS do
		out ..= if t.Curio[`{w}:1`] then tostring(w) else ""
	end
	return out
end
-- Полёт строкой: взлёт, мир, быстрый ли, кто в корзине ("вид.мутация.ступень" через |).
function Trek.writeFly(from: number, w: number, quick: boolean?, who: { any }): string
	local list = {}
	for i, pet in who do
		list[i] = `{pet.s}.{pet.m}.{pet.g or ""}`
	end
	return string.format("%.2f:%d:%d:%s", from, w, if quick then 1 else 0, table.concat(list, "|"))
end
export type Rider = { s: string, m: string, g: string? }
export type Sky = { from: number, w: number, quick: boolean, who: { Rider } }
local function riders(text: string): { Rider }
	local who: { Rider } = {}
	for s: any, m: any, g: any in string.gmatch(text, "([%w_]+)%.(%w+)%.(%w*)") do
		if PetData.pets[s] then
			table.insert(who, { s = s, m = m, g = if g ~= "" then g else nil })
		end
	end
	return who
end
function Trek.readFly(text: string?): Sky?
	local from, w, quick, who = string.match(text or "", "^([%d%.]+):(%d+):(%d):(.*)$")
	return if from then { from = tonumber(from) or 0, w = math.clamp(tonumber(w) or 1, 1, Trek.WORLDS), quick = quick == "1", who = riders(who :: string) } else nil
end
-- Возвращение строкой: когда позвали, сколько привёз, какой была стройка, мир, находка, кто в корзине.
function Trek.writeDown(at: number, got: Got, who: string): string
	return string.format("%.2f:%d:%d:%d:%d:%d:%s:%s", at, got.n, got.step, got.have, got.stones, got.w, if got.curio then string.gsub(got.curio, ":", "_") else "", who)
end
export type Land = { at: number, n: number, step: number, have: number, stones: number, w: number, curio: string?, who: { Rider } }
function Trek.readDown(text: string?): Land?
	local at, n, step, have, stones, w, curio, who = string.match(text or "", "^([%d%.]+):(%d+):(%d+):(%d+):(%d+):(%d+):([%d_]*):(.*)$")
	return if at then { at = tonumber(at) or 0, n = tonumber(n) or 0, step = math.min(tonumber(step) or 0, #Trek.ORDER), have = tonumber(have) or 0, stones = tonumber(stones) or 0, w = math.clamp(tonumber(w) or 1, 1, Trek.WORLDS), curio = if curio ~= "" then curio else nil, who = riders(who :: string) } else nil
end

-- Кто сейчас во дворе (атрибут Home): тех, кто ещё сидит в корзине или носит ящики, там нет.
function Trek.landed(home: string, down: string?, now: number): string
	local land = Trek.readDown(down)
	if land and now - land.at < Trek.LAND then
		for _, who in land.who do
			home = string.gsub(home, `{who.s}:{who.m}:[^,]*,?`, "")
		end
	end
	return home
end

-- Раздел из сохранения приводится к возможному. Возвращает, было ли что чинить. known: знает ли сервер такое яйцо.
function Trek.fix(raw: any, now: number, known: (any) -> boolean): (Data, boolean)
	if raw == nil then -- сохранение до шара
		return Trek.default(), false
	end
	local t: any = if type(raw) == "table" then raw else {}
	local bad = t ~= raw
	local clean: any = Trek.default()
	local function number(v: any, low: number, high: number, whole: boolean?): number
		local n = if type(v) == "number" and math.abs(v) < math.huge then math.clamp(if whole == false then v else math.floor(v), low, high) else low
		bad = bad or n ~= v
		return n
	end
	local function map(v: any): any
		bad = bad or type(v) ~= "table"
		return if type(v) == "table" then v else {}
	end
	clean.Step = number(t.Step, 0, #Trek.ORDER)
	clean.Have = number(t.Have, 0, Trek.next(clean.Step).cost - 1)
	clean.Stones = number(t.Stones, 0, if clean.Step == #Trek.ORDER then 1e6 else 0)
	clean.Gone, clean.Down, clean.Miss = number(t.Gone, 0, 1e9), number(t.Down, 0, now + 2, false), number(t.Miss, 0, 1000)
	if t.Fly ~= nil then
		local fly = map(t.Fly)
		local who = {}
		for _, uid in map(fly.who) do
			if type(uid) == "string" and #who < Trek.RIDERS then
				table.insert(who, uid)
			else
				bad = true
			end
		end
		if type(fly.from) == "number" then
			clean.Fly = { from = number(fly.from, 0, now + 2, false), w = number(fly.w, 1, Trek.WORLDS), quick = if fly.quick == true and clean.Step == 0 then true else nil, who = who }
		else
			bad = true
		end
	end
	for key, yes in map(t.Curio) do
		local a, b = string.match(tostring(key), "^(%d):(%d)$")
		local w, i = tonumber(a) or 0, tonumber(b) or 0
		if yes == true and w >= 1 and w <= Trek.WORLDS and i >= 1 and i <= Trek.CURIOS then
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
	return clean, bad
end

return Trek
