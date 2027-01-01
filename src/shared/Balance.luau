--!strict
-- Все формулы игры в одном месте. Чистый Luau: тот же файл гоняет симулятор темпа в tools/test.
local Zones = require(script.Parent.Zones)
local PetData = require(script.Parent.PetData)

local B = {}

-- Скорость ------------------------------------------------------------------
B.LEAD_START = 130 -- на сколько studs йети позади на старте
B.LEAD_MAX = 160
B.PULL = 0.47 -- миры вдвое длиннее во времени, поэтому и догоняет хранитель вдвое медленнее: до ворот доезжают с той же «Скоростью», что и раньше
B.TRACK_HALF = 27 -- половина ширины трассы
B.LANE = 18 -- между серединами полос, их три
B.SKID = 46 -- сколько studs самое большее скользят пойманные сани
B.HELD = 10 -- сколько секунд после спасения Большой Бо держит хранителя
B.RUN_TRAIN = 5 -- в заезде тренировка идёт в 5 раз быстрее
B.DRILL_TRAIN = 2 -- тянет груз с питомцем: риска нет, поэтому далеко до заезда
B.PASSIVE = 0.5 -- стоит без дела
B.OFFLINE_CAP = 8 * 3600
B.OFFLINE_RATE = 0.1
B.MAX_STAT = 1e15

-- Сила хода саней от накопленной «Скорости». Ею меряется погоня, на экране сани едут медленнее: B.screen.
function B.force(speed: number, runners: number): number
	return (64 + 12.2 * math.log10(1 + speed / 40)) * (1 + 0.006 * runners)
end

-- Скорость на экране (studs/с). Сильные сани быстрее, но не настолько, чтобы дорогу было не разглядеть.
function B.screen(force: number): number
	return 4.2 * force ^ 0.6
end

-- Сила хода хранителя на расстоянии d: { расстояние, скорость }, между точками прямая.
-- Подобрана так, чтобы каждый следующий мир требовал примерно в 20 раз больше накопленной «Скорости».
local PACE = { { 0, 58 }, { 3600, 90 }, { 9000, 108 }, { 19000, 140 }, { 30000, 167 }, { 42000, 194 }, { 55000, 223 }, { 69000, 252 }, { 84000, 282 }, { 145000, 405 } }
function B.yetiPace(d: number): number
	for i = 2, #PACE do
		local a, b = PACE[i - 1], PACE[i]
		if d < b[1] or i == #PACE then
			return a[2] + (d - a[1]) / (b[1] - a[1]) * (b[2] - a[2])
		end
	end
	return 0
end

-- Она же в studs/с: по ней расставлено всё на дороге.
function B.paceAt(d: number): number
	return B.screen(B.yetiPace(d))
end

-- Откуда начинается заезд из мира home: сразу за его воротами.
B.PAST = 132 -- от ворот до саней на старте: между ними целиком помещается хранитель, самый длинный тоже
B.NEAR = 7500 -- мир с половиной (Zones.launch): за 1500 до ворот леса, сразу после горки
function B.startAt(home: number): number
	return if home == 1.5 then B.NEAR elseif home > 1 then Zones.list[home].start + B.PAST else 0
end
-- Скорость хранителя в заезде. В дальнем мире он бежит ещё спросонья и разгоняется до своей скорости за WARM секунд:
-- иначе ловил бы сани, едва те тронулись.
local WAKE, WARM = 0.74, 110
function B.chasePace(d: number, t: number, from: number): number
	return B.yetiPace(d) * (if from > 0 then math.min(1, t / 3) * math.min(1, WAKE + (1 - WAKE) * t / WARM) else 1)
end

-- Дорожки: множитель тренировки и цена.
B.treadmills = {
	{ id = 1, mult = 1, cost = 0, color = "9FB4CC", glow = "7FE3FF" },
	{ id = 2, mult = 2, cost = 500, color = "5FC96B", glow = "C8FF5C" },
	{ id = 3, mult = 4, cost = 15000, color = "4A9BFF", glow = "5CF0FF" },
	{ id = 4, mult = 8, cost = 300000, color = "9A5CFF", glow = "FF8AF0" },
	{ id = 5, mult = 16, cost = 4e6, color = "FF7A2B", glow = "FFE04A" },
	{ id = 6, mult = 32, cost = 6e7, color = "E8364F", glow = "FFB347" },
	{ id = 7, mult = 64, cost = 1e9, color = "FFC928", glow = "FFFFFF" },
	{ id = 8, mult = 128, cost = 2e10, color = "2A2466", glow = "FF6BF2" },
}

-- Улучшения за монеты.
B.upgrades = {
	runners = { max = 25, base = 60, growth = 1.9 },
	magnet = { max = 10, base = 120, growth = 3.2 },
	nitro = { max = 10, base = 150, growth = 3.4 },
} :: { [string]: { max: number, base: number, growth: number } }
B.UPGRADE_ORDER = { "runners", "magnet", "nitro" }

-- Сани. Характеристики даёт лучшая купленная модель (tier), вид выбирается отдельно.
-- speed: прибавка к скорости, shields: сколько ударов держит, basket: сколько яиц увозит.
export type Sled = { id: string, en: string, ru: string, tier: number, cost: number?, zone: number, speed: number, shields: number, basket: number, magnet: number, nitro: number, coins: number, tufts: number?, album: boolean?, pass: string? }
local function sled(id: string, en: string, ru: string, tier: number, cost: number?, zone: number, speed: number, shields: number, basket: number, magnet: number?, nitro: number?, coins: number?): Sled
	return { id = id, en = en, ru = ru, tier = tier, cost = cost, zone = zone, speed = speed, shields = shields, basket = basket, magnet = magnet or 0, nitro = nitro or 0, coins = coins or 0 }
end
B.sledList = {
	sled("sled_start", "Wooden Sled", "Деревянные сани", 1, 0, 1, 0, 0, 1),
	sled("sled_husky", "Husky Sled", "Сани хаски", 2, 250, 1, 0.02, 0, 2),
	sled("sled_moss", "Forest Sled", "Лесные сани", 3, 6000, 2, 0.04, 1, 2),
	sled("sled_crystal", "Crystal Sled", "Кристальные сани", 4, 120000, 3, 0.06, 1, 2, 3),
	sled("sled_sun", "Desert Sled", "Пустынные сани", 5, 2e6, 4, 0.08, 1, 2, 3, 0.4),
	sled("sled_candy", "Candy Sled", "Сладкие сани", 6, 3e7, 5, 0.1, 2, 2, 3, 0.4, 0.15),
	sled("sled_lava", "Lava Sled", "Лавовые сани", 7, 5e8, 6, 0.12, 2, 3, 4, 0.8, 0.15),
	sled("sled_shroom", "Mushroom Sled", "Грибные сани", 8, 8e9, 7, 0.14, 2, 3, 5, 0.8, 0.25),
	sled("sled_comet", "Comet Sled", "Сани-комета", 9, 1.5e11, 8, 0.17, 3, 3, 7, 1.2, 0.4),
	sled("sled_yeti", "Yeti Sled", "Сани йети", 0, nil, 1, 0, 0, 0),
	sled("sled_aurora", "Swan Sled", "Сани-лебедь", 0, nil, 1, 0, 0, 0),
	sled("sled_drakkar", "Dragon Sled", "Сани-дракон", 0, nil, 1, 0, 0, 0),
}
B.sleds = {} :: { [string]: Sled }
for _, row in B.sledList do
	B.sleds[row.id] = row
end
B.sleds.sled_yeti.tufts = 5
B.sleds.sled_aurora.album = true
B.sleds.sled_drakkar.pass = "Drakkar"

function B.bestSled(owned: { [string]: boolean }): Sled
	local best = B.sledList[1]
	for _, row in B.sledList do
		if owned[row.id] and row.tier > best.tier then
			best = row
		end
	end
	return best
end

function B.upgradeCost(id: string, level: number): number
	local u = B.upgrades[id]
	return math.floor(u.base * u.growth ^ level)
end

-- Перерождение.
B.REBIRTH_FROM = Zones.list[2].start -- раньше леса не перерождаются: иначе «Скорость» обнуляется раньше первого нового мира
-- После десятого каждое вдвое дороже прежнего. Потолок ниже предела «Скорости» в сохранении (P.MAX_STAT), стены нет.
function B.rebirthNeed(rebirths: number): number
	return math.min(9e14, math.floor(30000 * 6 ^ math.min(rebirths, 10) * 2 ^ math.max(0, rebirths - 10)))
end
function B.canRebirth(speed: number, best: number, rebirths: number): boolean
	return speed >= B.rebirthNeed(rebirths) and best >= B.REBIRTH_FROM
end
function B.rebirthMult(rebirths: number): number
	return 1 + 0.3 * rebirths
end
function B.teamSlots(rebirths: number, packLeader: boolean): number
	local slots = 3
	for _, need in { 1, 3, 6, 10, 15 } do
		if rebirths >= need then
			slots += 1
		end
	end
	return if packLeader then slots + 2 else slots
end

B.NEST_SLOTS = 3
B.NEST_SLOTS_PASS = 6
B.PET_CAP = 150
B.PET_CAP_PASS = 400
B.FUSE_COUNT = 4

-- Счётчик удачи: не позже этого яйца выйдет зверь такой редкости.
B.PITY = { { rarity = 4, every = 80 }, { rarity = 3, every = 15 }, { rarity = 2, every = 4 } }
B.TREAT_XP = 900

export type Mate = { s: string, m: string, x: number?, g: string? }
local WEAK = 0.5 -- обычный слабее этой доли от сильнейшего в счёт не идёт: иначе он, встав на пустое место, убавил бы силу неразлучному и всей упряжке
-- Сильнейший и слабейший обычный зверь упряжки. Неразлучные (PetData.bond) меряются по ним, а друг друга не раздувают.
function B.edge(team: { Mate }): (number, number)
	local top, low, own = 1, 0, {}
	for _, pet in team do
		if not PetData.bond(pet.s, pet.m) then
			local power = PetData.power(pet.s, pet.m, pet.x, pet.g)
			top = math.max(top, power)
			table.insert(own, power)
		end
	end
	for _, power in own do
		if power >= top * WEAK then
			low = if low == 0 then power else math.min(low, power)
		end
	end
	return top, low
end
-- Сила, которую зверь даёт рядом с такими. Её и показывают игроку.
-- Купленный неразлучный не слабее последнего в упряжке: он занял место того, кто слабее, и команда от него не проигрывает. Сияющему этого не положено.
function B.pull(pet: Mate, top: number, low: number): number
	local power, bond = PetData.power(pet.s, pet.m, pet.x, pet.g), PetData.bond(pet.s, pet.m)
	return if bond then math.max(power, top * bond, if pet.m == "radiant" then 0 else low) else power
end

function B.teamPower(team: { Mate }): number
	local sum = 0
	local top, low = B.edge(team)
	for _, pet in team do
		sum += B.pull(pet, top, low)
	end
	return math.max(1, sum)
end

-- Сильнейшая упряжка на n мест, номера в pets. Неразлучным нужен рядом хоть один сильный обычный, поэтому перебирается, сколько обычных взять.
-- При равной силе места занимают все, а из равных по числу едет больше неразлучных.
function B.best(pets: { Mate }, n: number): { number }
	local plain: { number }, bonds: { number }, own: { number } = {}, {}, {}
	for i, pet in pets do
		own[i] = PetData.power(pet.s, pet.m, pet.x, pet.g)
		table.insert(if PetData.bond(pet.s, pet.m) then bonds else plain, i)
	end
	table.sort(plain, function(a, b)
		return if own[a] == own[b] then a < b else own[a] > own[b]
	end)
	local best: { number }, most, low = {}, -1, 0
	for k = 0, math.min(n, #plain) do
		local top = if k > 0 then math.max(1, own[plain[1]]) else 1
		low = if k > 0 and own[plain[k]] >= top * WEAK then own[plain[k]] else low
		local gives: { [number]: number } = {}
		for _, i in bonds do
			gives[i] = B.pull(pets[i], top, low)
		end
		local crew = table.clone(bonds)
		table.sort(crew, function(a, b)
			return if gives[a] == gives[b] then (if own[a] == own[b] then a < b else own[a] > own[b]) else gives[a] > gives[b]
		end)
		local sum = 0
		local took: { number } = table.move(crew, 1, math.min(#crew, n - k), 1, {}) :: any
		for _, i in took do
			sum += gives[i]
		end
		for i = 1, k do
			sum += own[plain[i]]
			table.insert(took, plain[i])
		end
		if sum > most * (1 + 1e-9) or sum > most * (1 - 1e-9) and #took > #best then
			best, most = took, sum
		end
	end
	return best
end

-- Куда встанет новый зверь: номер места в упряжке из slots мест. nil: он её не усиливает. gone у места: зверя на нём уже нет.
-- Неразлучный встаёт и при равной силе: он особый.
function B.join(team: { any }, slots: number, pet: Mate): number?
	if #team < slots then
		return #team + 1
	end
	local crew = table.clone(team)
	local place, best = nil, B.teamPower(crew) * (if PetData.bond(pet.s, pet.m) then 1 - 1e-9 else 1 + 1e-9)
	for i, was in team do
		if was.gone or not PetData.bond(was.s, was.m) then
			crew[i] = pet
			local power = B.teamPower(crew)
			if power > best then
				place, best = i, power
			end
			crew[i] = was
		end
	end
	return place
end

B.ALBUM = 0.02 -- прибавка к тренировке за каждую строку альбома
-- Что даст зверь, если его выдать: сила рядом с этой упряжкой, его «Скорость» в секунду и «Скорость» всей упряжки после выдачи.
-- rate: «Скорость» сейчас. index: сколько строк в альбоме, если такого зверя в нём ещё нет.
function B.gift(team: { any }, slots: number, rate: number, pet: Mate, index: number?): (number, number, number)
	local crew = table.move(team, 1, math.min(#team, slots), 1, {}) :: { any }
	local each = rate / B.teamPower(crew)
	local at = B.join(team, slots, pet)
	if at and at <= slots then
		crew[at] = pet
	end
	local top, low = B.edge(crew)
	local power = B.pull(pet, top, low)
	return power, power * each, B.teamPower(crew) * each * (if index then 1 + B.ALBUM / (1 + B.ALBUM * index) else 1)
end

-- Прирост «Скорости» в секунду без ускорителей.
function B.trainRate(teamPower: number, treadmill: number, rebirths: number): number
	return teamPower * B.treadmills[treadmill].mult * B.rebirthMult(rebirths)
end

-- Монеты за stud пути в каждом мире. Платится за время в пути, поэтому медленный на экране мир платит за stud больше.
local PAY = {}
for i, z in Zones.list do
	local mid = B.yetiPace(if Zones.list[i + 1] then (z.start + Zones.list[i + 1].start) / 2 else z.start + 7000)
	PAY[i] = mid / B.screen(mid) / 25
end

-- Монеты за путь от from до d (без множителей).
-- most: дороже этого метр не считается (пассажир в мире, до которого сам не доезжал).
function B.distanceCoins(d: number, from: number?, most: number?): number
	local total, start = 0, from or 0
	for i, z in Zones.list do
		local stop = if Zones.list[i + 1] then Zones.list[i + 1].start else math.huge
		total += math.max(0, math.min(d, stop) - math.max(start, z.start)) * PAY[i] * math.min(z.coin, most or math.huge)
	end
	return math.floor(total)
end

-- Параметры саней в заезде.
-- force: сила хода, cruise: та же сила на экране.
export type RunStats = { speed: number, force: number, cruise: number, shields: number, magnet: number, nitro: number, basket: number, coins: number, ram: number?, hoop: number?, dome: number? }
function B.runStats(speed: number, up: { [string]: number }, ride: Sled): RunStats
	local force = B.force(speed, up.runners or 0) * (1 + ride.speed)
	return {
		speed = speed,
		force = force,
		cruise = B.screen(force),
		shields = ride.shields,
		magnet = 5 + 1.6 * (up.magnet or 0) + ride.magnet,
		nitro = 1.6 + 0.12 * (up.nitro or 0) + ride.nitro,
		basket = ride.basket,
		coins = ride.coins,
	}
end

-- Прибавки ступеней упряжки и зверей из наборов к параметрам заезда: каждой по одной, большей.
function B.perks(stats: RunStats, team: { any })
	local best: { [string]: number }, own: { [string]: number } = {}, {}
	for _, pet in team do
		for id, n in if pet.g then PetData.TIER[pet.g].perk else {} do
			best[id] = math.max(best[id] or 0, n)
		end
		for id, n in PetData.pets[pet.s].perk or {} do
			own[id] = math.max(own[id] or 0, n)
		end
	end
	for _, list in { best, own } do
		for id, n in list do
			(stats :: any)[id] = ((stats :: any)[id] or 0) + n
		end
	end
end

-- Столько секунд после границы мира хранитель не ловит (Sim).
B.SAFE = 4

-- Наибольшее честное расстояние за t секунд (для проверки на сервере): сани всё время на рывке,
-- хранитель догоняет их по тем же правилам, что в Sim. Второе число: на какой секунде он их поймает.
-- aid: на сколько хранитель отстал от снежков пассажира за весь заезд.
function B.maxDistance(stats: RunStats, t: number, revives: number, from: number?, aid: number?): (number, number)
	local step, v = 0.1, stats.cruise * 1.5
	local start = from or 0
	local spare = 560 + v * 2 -- на горке хранитель не ловит, она не длиннее 500. Ещё горки сдвигают миг поимки: после гребня сани уходят вперёд ровного расчёта на секунду-две. Повороты и ухабы копят ещё до 1,2% пути, поэтому к пути даётся 2%
	local d, lead, ghost, left, held = start, B.LEAD_START, 0, revives, 0
	local zone = Zones.indexAt(start)
	local help = aid or 0
	for now = step, t, step do
		d += v * step
		ghost -= step
		held -= step
		if Zones.list[zone + 1] and d >= Zones.list[zone + 1].start then
			zone += 1
			ghost = math.max(ghost, B.SAFE)
		end
		lead = math.min(B.LEAD_MAX, lead + math.max(stats.force * 1.5 - B.chasePace(d, now, start), if held > 0 then 0 else -math.huge) * B.PULL * step)
		if lead <= 0 and help > 0 then -- в расчёте помощь копится до последнего: честный заезд дальше не уедет
			lead, help = math.min(help, B.LEAD_MAX), help - math.min(help, B.LEAD_MAX)
		end
		if lead <= 0 and ghost <= 0 then
			if left == 0 then
				return d + spare + (d - start) * 0.02, now
			end
			left -= 1
			lead, ghost, held = B.LEAD_MAX, 3, B.HELD
			d += B.SKID
		end
	end
	return d + spare + (d - start) * 0.02, t
end

-- Подарки за время в игре: секунды с начала сессии.
B.gifts = {
	{ at = 120, kind = "coins", amount = 1 },
	{ at = 300, kind = "egg", amount = 1 },
	{ at = 600, kind = "potion_speed", amount = 1 },
	{ at = 900, kind = "coins", amount = 3 },
	{ at = 1500, kind = "egg", amount = 1 },
	{ at = 2100, kind = "potion_coins", amount = 1 },
	{ at = 3000, kind = "potion_luck", amount = 1 },
	{ at = 3900, kind = "egg", amount = 1 },
}

B.POTION_SECONDS = 900

-- Трасса, погода, дикие звери и товар торговца меняются вместе.
B.WINDOW = 300
B.YETI_RIDE = 800 -- столько проехать во время события, чтобы получить яйцо йети
-- Комбо близких проездов умножает монеты.
B.COMBO_MAX = 3
function B.comboMult(combo: number): number
	return math.min(B.COMBO_MAX, 1 + combo * 0.1)
end

return B
