--!strict
-- Все характеристики игрока в одном месте: что даёт каждая, сколько сейчас, сколько станет и чем платить.
-- Из этого списка строятся окно «Прокачка», карточка-совет над кнопкой заезда и подсказка на листе итога: числа везде одни и те же.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")
local Shared = ReplicatedStorage:WaitForChild("Shared")
local Balance = require(Shared:WaitForChild("Balance"))
local PetData = require(Shared:WaitForChild("PetData"))
local Drill = require(Shared:WaitForChild("Drill"))
local Zones = require(Shared:WaitForChild("Zones"))
local L = require(script.Parent.L10n)

-- now и next: сколько сейчас и сколько станет, словами. cost: цена в монетах, без неё за монеты не покупается. can: можно прямо сейчас.
-- ask: какой запрос это делает. window: куда ведёт кнопка, если здесь не делается. verb: слово на кнопке. train: какого зверя тренировать.
export type Stat = { id: string, pic: string, name: string, what: string, now: string, next: string?, cost: number?, can: boolean, ask: { any }?, window: string, verb: string?, train: string?, max: boolean? }

local Advice = {}

local function two(n: number): string
	return L.dec(n, 2)
end

-- Кого из команды сейчас можно тренировать: самый младший.
function Advice.pupil(data: any): string?
	local window = (Workspace:GetAttribute("Window") :: number?) or 0
	local pupil, young = nil :: string?, math.huge
	for _, uid in data.team do
		local pet = data.pets[uid]
		if pet and not Drill.grown(pet) and Drill.rested(pet, window) and (pet.x or 0) < young then
			pupil, young = uid, pet.x or 0
		end
	end
	return pupil
end

-- Больше ли монет, чем стоит. По порядку: сначала то, что покупается за монеты.
function Advice.all(data: any): { Stat }
	local out: { Stat } = {}
	local cruise = data.stats.force :: number
	local function paid(id: string, pic: string, name: string, now: string, next: string?, cost: number?, ask: { any })
		table.insert(out, { id = id, pic = pic, name = name, what = L.t("st_" .. id), now = now, next = next, cost = cost, can = cost ~= nil and data.coins >= cost, ask = ask, window = "upgrades", max = cost == nil })
	end
	local tread, better = Balance.treadmills[data.tread], Balance.treadmills[data.tread + 1]
	paid("tread", `mill_{math.ceil((if better then better.id else tread.id) / 2)}`, L.t("treadmill", if better then better.id else tread.id), "+" .. L.num(data.rate), if better then "+" .. L.num(data.rate * better.mult / tread.mult) else nil, if better then better.cost else nil, { "Tread.Buy" })

	local function level(id: string): (number, number?)
		local n = data.up[id] or 0
		return n, if n < Balance.upgrades[id].max then Balance.upgradeCost(id, n) else nil
	end
	local n, cost = level("runners")
	paid("runners", data.sled, L.t("up_runners"), L.dec(cruise, 1), if cost then L.dec(cruise * (1 + 0.006 * (n + 1)) / (1 + 0.006 * n), 1) else nil, cost, { "Up.Buy", "runners" })

	-- Сани: следующие по силе. До их мира надо сперва доехать.
	local best, reached = Balance.bestSled(data.sleds), Zones.indexAt(data.best)
	local ahead: Balance.Sled? = nil
	for _, sled in Balance.sledList do
		ahead = if sled.tier == best.tier + 1 and sled.cost then sled else ahead
	end
	if ahead then
		local near = ahead.zone <= reached
		table.insert(out, {
			id = "sled", pic = ahead.id, name = L.name(ahead), what = if near then L.t("st_sled") else L.t("garage_zone", L.t("z_" .. Zones.list[ahead.zone].id)), now = L.dec(cruise, 1), next = L.dec(cruise * (1 + ahead.speed) / (1 + best.speed), 1),
			cost = if near then ahead.cost else nil, can = near and data.coins >= ahead.cost, ask = if near then { "Sled.Buy", ahead.id } else nil, window = "garage", verb = if near then nil else L.t("garage"),
		})
	else
		table.insert(out, { id = "sled", pic = best.id, name = L.name(best), what = L.t("st_sled"), now = L.dec(cruise, 1), can = false, window = "garage", max = true })
	end

	cost = select(2, level("magnet"))
	paid("magnet", "Magnet", L.t("up_magnet"), L.t("far", L.dec(data.stats.magnet, 1)), if cost then L.t("far", L.dec(data.stats.magnet + 1.6, 1)) else nil, cost, { "Up.Buy", "magnet" })
	cost = select(2, level("nitro"))
	paid("nitro", "s_nitro", L.t("up_nitro"), L.t("sec", two(data.stats.nitro)), if cost then L.t("sec", two(data.stats.nitro + 0.12)) else nil, cost, { "Up.Buy", "nitro" })

	-- Остальное делается в других окнах.
	local count, spare = 0, nil :: string?
	local same: { [string]: number } = {}
	local pupil = Advice.pupil(data)
	for uid, pet in data.pets do
		count += 1
		local kind = `{pet.s}.{pet.m}`
		local mine = table.find(data.team, uid) ~= nil
		if not mine then
			spare = spare or kind
		end
		if PetData.after(pet.m) then
			same[kind] = (same[kind] or 0) + 1
		end
	end
	local free = spare ~= nil and #data.team < data.slots and count > #data.team
	local first = data.pets[data.team[1]]
	table.insert(out, {
		id = "team", pic = if free then spare :: string elseif first then `{first.s}.{first.m}` else "PackLeader", name = L.t("st_team_n"), what = L.t("st_team"), now = L.t("of", #data.team, data.slots), next = if free then L.t("of", #data.team + 1, data.slots) else nil,
		can = free, ask = if free then { "Team.Best" } else nil, window = "pets", verb = L.t(if free then "equip" else "m_pets"),
	})
	local learner = if pupil then data.pets[pupil] else nil
	table.insert(out, {
		id = "drill", pic = "treat", name = L.t("st_drill_n"), what = if learner then L.t("st_drill") else L.t("drill_tired"), now = if learner then L.t("age", PetData.level(learner.x or 0)) else L.t("st_drill_no"),
		can = pupil ~= nil, train = pupil, window = "pets", verb = L.t(if pupil then "train" else "m_pets"),
	})
	local kind, most = "", 0
	for key, amount in same do
		if amount > most or amount == most and key < kind then
			kind, most = key, amount
		end
	end
	table.insert(out, {
		id = "fuse", pic = if kind ~= "" then kind else "nest", name = L.t("fuse"), what = L.t("st_fuse"), now = L.t("of", math.min(most, Balance.FUSE_COUNT), Balance.FUSE_COUNT), can = most >= Balance.FUSE_COUNT, window = "pets", verb = L.t(if most >= Balance.FUSE_COUNT then "fuse" else "m_pets"),
	})
	local need = Balance.rebirthNeed(data.rebirths)
	table.insert(out, {
		id = "rebirth", pic = "tuft", name = L.t("m_rebirth"), what = if data.speed < need then L.t("st_rebirth_at", L.num(need)) elseif data.best < Balance.REBIRTH_FROM then L.t("rebirth_far") else L.t("st_rebirth"), now = "×" .. L.dec(Balance.rebirthMult(data.rebirths), 1), next = "×" .. L.dec(Balance.rebirthMult(data.rebirths + 1), 1),
		can = Balance.canRebirth(data.speed, data.best, data.rebirths), window = "rebirth", verb = L.t("g_look"),
	})
	local bottles = data.items.potion_speed or 0
	table.insert(out, {
		id = "potion", pic = "potion_speed", name = L.t("potion_speed"), what = L.t("st_potion"), now = L.t("st_have", bottles), can = bottles > 0, ask = if bottles > 0 then { "Potion.Use", "potion_speed" } else nil, window = "trade", verb = L.t(if bottles > 0 then "use" else "trade"),
	})
	return out
end

local FIRST = { tread = 1, sled = 2 }
-- Что улучшить прямо сейчас. Сначала бесплатное (место в команде, четыре одинаковых), потом то, что по карману: дорожка, сани, самое дешёвое
-- из остального. Если монет мало, ближайшая цель. only: выбирать только из этих.
function Advice.pick(data: any, only: { string }?): Stat?
	local list: { Stat } = {}
	for _, stat in Advice.all(data) do
		if only and not table.find(only, stat.id) then
			continue
		elseif not only and (stat.id == "team" or stat.id == "fuse") and stat.can then
			return stat
		elseif stat.cost then
			table.insert(list, stat)
		end
	end
	table.sort(list, function(a: any, b: any)
		if a.can ~= b.can then
			return a.can
		end
		local x, y = if a.can then FIRST[a.id] or 3 else 0, if a.can then FIRST[b.id] or 3 else 0
		return if x ~= y then x < y else a.cost < b.cost
	end)
	return list[1]
end

-- После заезда: что именно помешало уехать дальше и что это лечит. stat без can: копить дольше, чем бежать, поэтому кнопка ведёт тренировать питомца.
-- s: заезд, каким он кончился. result: ответ сервера.
function Advice.after(data: any, s: any, result: any): (string, Stat?)
	local shut = Zones.list[(data.world or 1) + 1]
	local best = Balance.bestSled(data.sleds)
	local ahead: Balance.Sled? = nil
	for _, sled in Balance.sledList do
		ahead = if sled.tier == best.tier + 1 and sled.cost then sled else ahead
	end
	if result.gate and shut then
		return L.t("why_gate", L.num(shut.need)), Advice.pick(data, { "tread" })
	elseif (s.crashes or 0) >= 3 then
		local cure = if ahead and ahead.shields > best.shields then Advice.pick(data, { "sled" }) else nil
		if not cure or not cure.can then
			cure = Advice.pick(data, { "nitro", "sled" })
		end
		return if cure and cure.id == "nitro" and cure.can then L.t("why_boost") else L.t("why_crash", s.crashes), cure
	elseif (result.lost or 0) > 0 and ahead and ahead.basket > best.basket and data.coins >= (ahead.cost or math.huge) then
		return L.t("why_basket"), Advice.pick(data, { "sled" })
	end
	local guard = Zones.list[s.zone or Zones.indexAt(result.distance)].guard
	return L.t("why_slow", L.guard(guard)), Advice.pick(data, { "tread", "runners", "sled" })
end

return Advice
