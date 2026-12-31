--!strict
-- Гнёзда, открытие яиц, упряжка, слияние, удаление.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Balance = require(Shared.Balance)
local PetData = require(Shared.PetData)
local Eggs = require(Shared.Eggs)
local Zones = require(Shared.Zones)
local Trek = require(Shared.Trek)
local Net = require(ReplicatedStorage:WaitForChild("LihFolk").Net)
local Push = require(script.Parent.Push)
local LF = ServerScriptService:WaitForChild("LihFolk")
local Inventory = require(LF.Inventory)
local Shop = require(LF.Shop)
local P = require(script.Parent.Profile)
local Quests = require(script.Parent.DailyQuests)
local Journey = require(script.Parent.Journey)

local T = Net.T
local Pets = {}
local random = Random.new()

local function cap(player: Player): number
	return if Shop.OwnsPass(player, "Nests") then Balance.PET_CAP_PASS else Balance.PET_CAP
end

-- Кладёт яйца из сумки в свободные гнёзда, начиная с лучших.
function Pets.fillNests(player: Player)
	local data = P.get(player)
	if not data then
		return
	end
	for i = #Eggs.order, 1, -1 do
		local id = Eggs.order[i]
		while #data.Nests < P.nestSlots(player) and Inventory.Count(player, id) > 0 do
			if not Inventory.RemoveStack(player, id, 1) then
				break
			end
			-- Самое первое яйцо открывается за 5 секунд.
			local seconds = if data.Hatched == 0 and #data.Nests == 0 then 5 else Eggs.eggs[id].seconds
			table.insert(data.Nests, { egg = id, at = os.time() + seconds })
		end
	end
	-- Кому не хватило гнезда, те садятся на печь.
	local seats = Trek.STOVE[Trek.level(data.Trek, "stove")] or 0
	for i = #Eggs.order, 1, -1 do
		while #data.Trek.Eggs < seats and Inventory.RemoveStack(player, Eggs.order[i], 1) do
			table.insert(data.Trek.Eggs, { egg = Eggs.order[i], at = os.time() + Trek.STOVE_TIME })
		end
	end
	P.changed(player)
end

-- Новый зверь: на свободное место или вместо самого слабого, если он сильнее.
-- x: опыт, если зверь приходит уже взрослым.
function Pets.give(player: Player, data: P.Data, species: string, mutation: string, x: number?, tier: string?): (string, boolean)
	-- Места нет: самый слабый зверь вне упряжки уходит в лес и оставляет лакомство.
	if P.petCount(data) >= cap(player) then
		local weakest, low = nil, math.huge
		for uid, pet in data.Pets do
			local power = PetData.power(pet.s, pet.m, pet.x, pet.g)
			if power < low and not PetData.bond(pet.s, pet.m) and not table.find(data.Team, uid) then
				weakest, low = uid, power
			end
		end
		if weakest then
			data.Pets[weakest] = nil
			Inventory.Add(player, "treat", 1, { force = true })
		end
	end
	local uid, isNew = P.addPet(data, species, mutation, x, tier)
	if #data.Team < P.teamSlots(player, data) then
		table.insert(data.Team, uid)
	else
		-- Неразлучный встаёт в упряжку и при равной силе: он особый.
		local crew: { any } = {}
		for i, other in data.Team do
			crew[i] = data.Pets[other] or { s = "frost_jerboa", m = "normal", gone = true }
		end
		local place, best = nil, Balance.teamPower(crew) * (if PetData.bond(species, mutation) then 1 - 1e-9 else 1 + 1e-9)
		for i, was in table.clone(crew) do
			if was.gone or not PetData.bond(was.s, was.m) then
				crew[i] = data.Pets[uid]
				local power = Balance.teamPower(crew)
				if power > best then
					place, best = i, power
				end
				crew[i] = was
			end
		end
		if place then
			data.Team[place] = uid
		end
	end
	return uid, isNew
end

local function rank(pet: { g: string? }): number
	return if pet.g then PetData.TIER[pet.g].order else 0
end

-- Кого сплавить из одинаковых: одного с лучшей ступенью и трёх попроще. Взятые уходят из списка.
local function four(data: P.Data, same: { string }): { string }
	table.sort(same, function(a, b)
		local x, y = rank(data.Pets[a]), rank(data.Pets[b])
		return if x == y then a < b else x < y
	end)
	local out = { table.remove(same) :: string }
	for _ = 2, Balance.FUSE_COUNT do
		table.insert(out, table.remove(same, 1) :: string)
	end
	return out
end

-- Четыре зверя uids становятся одним с окрасом номер order. Уровень остаётся лучший.
local function fuse(player: Player, data: P.Data, species: string, order: number, uids: { string }): any
	local x = 0
	local tier: string? = nil -- лучшая ступень из четырёх зверей остаётся
	for _, uid in uids do
		local pet = data.Pets[uid]
		x = math.max(x, pet.x)
		tier = if rank(pet) > rank({ g = tier }) then pet.g else tier
		data.Pets[uid] = nil
		local at = table.find(data.Team, uid)
		if at then
			table.remove(data.Team, at)
		end
	end
	local mutation = PetData.MUTATION_ORDER[order]
	local uid, isNew = P.addPet(data, species, mutation, x, tier)
	if #data.Team < P.teamSlots(player, data) then
		table.insert(data.Team, uid)
	end
	Quests.report(player, "fuse", 1)
	return { uid = uid, s = species, m = mutation, g = tier, new = isNew }
end

-- Сцену вылупления играет клиент, персонаж в ней закреплён. Сервер знает только начало: сама она длится до 16 секунд, нажатиями короче.
local opened: { [Player]: number } = setmetatable({}, { __mode = "k" }) :: any
function Pets.hatching(player: Player): boolean
	return os.clock() - (opened[player] or -math.huge) < 12
end

-- Открывает гнездо. Таймер уже проверен вызывающим.
local function hatch(player: Player, data: P.Data, slot: number, from: { { egg: string, at: number } }?): any
	local nests = from or data.Nests
	local nest = nests[slot]
	local egg = Eggs.of(nest.egg, Zones.indexAt(data.Best))
	local luck = P.luck(player, data) * egg.luck
	-- Счётчик удачи поднимает нижнюю планку редкости.
	local least = 0
	if egg.zone > 0 then
		for i, row in Balance.PITY do
			data.Pity[i] += 1
			if data.Pity[i] >= row.every then
				least = math.max(least, row.rarity)
			end
		end
	end
	local first = data.Hatched == 0 and not egg.coat
	local species = if first then Eggs.first(random:NextNumber()) else Eggs.species(egg, luck, random:NextNumber(), least)
	local mutation = if egg.coat then egg.coat elseif first then "normal" else Eggs.mutation(random:NextNumber(), math.max(luck, P.weather().mutation))
	local tier = if first or egg.coat then nil else Eggs.tier(random:NextNumber(), luck)
	if egg.zone > 0 then
		for i, row in Balance.PITY do
			if PetData.pets[species].rarity >= row.rarity then
				data.Pity[i] = 0
			end
		end
	end
	table.remove(nests, slot)
	data.Hatched += 1
	opened[player] = os.clock()
	local uid, isNew = Pets.give(player, data, species, mutation, nil, tier)
	Quests.report(player, "hatch", 1)
	Pets.fillNests(player)
	if PetData.pets[species].rarity >= 4 or mutation == "gold" or mutation == "rainbow" or egg.coat or PetData.loud(tier) then
		Push("Announce"):FireAll({ kind = "hatch", name = player.DisplayName, s = species, m = mutation, g = tier })
	end
	return { uid = uid, s = species, m = mutation, g = tier, egg = nest.egg, new = isNew }
end

-- Платное «открыть сразу»: слот запоминается при показе покупки.
local skipSlot: { [Player]: number } = setmetatable({}, { __mode = "k" }) :: any
function Pets.grantSkip(player: Player): boolean
	local data = P.get(player)
	if not data or #data.Nests == 0 then
		return false
	end
	local slot = math.clamp(skipSlot[player] or 1, 1, #data.Nests)
	local result = hatch(player, data, slot)
	task.defer(function()
		Push("Hatched"):Fire(player, result)
	end)
	return true
end
function Pets.canSkip(player: Player): (boolean, string?)
	local data = P.get(player)
	if not data or #data.Nests == 0 then
		return false, "Empty"
	end
	return true, nil
end

function Pets.Init()
	Push("Announce")
	Push("Hatched")
	Journey.fill = Pets.fillNests
	-- Лакомство: опыт выбранному зверю.
	Net.Handle("Pets.Feed", {
		rate = { burst = 10, perSecond = 5 },
		args = { T.guid },
		handler = function(player: Player, uid: string)
			local data = P.get(player)
			local pet = data and data.Pets[uid]
			if not data or not pet then
				return Net.fail("NotOwned")
			end
			if PetData.level(pet.x) >= PetData.MAX_LEVEL then
				return Net.fail("Max")
			end
			if not Inventory.RemoveStack(player, "treat", 1) then
				return Net.fail("NotEnough")
			end
			pet.x += Balance.TREAT_XP
			P.changed(player)
			return Net.ok({ level = PetData.level(pet.x) })
		end,
	})
	Net.Handle("Nest.Open", {
		rate = { burst = 6, perSecond = 3 },
		args = { T.integer(1, 12) },
		handler = function(player: Player, slot: number)
			local data = P.get(player)
			if not data then
				return Net.fail("NotReady")
			end
			local nest = data.Nests[slot]
			if not nest then
				return Net.fail("Empty")
			end
			if nest.at > os.time() + 1 then -- часы игрока могут спешить на долю секунды
				return Net.fail("TooEarly")
			end
			return Net.ok(hatch(player, data, slot))
		end,
	})
	Net.Handle("Stove.Open", {
		rate = { burst = 6, perSecond = 3 },
		args = { T.integer(1, 4) },
		handler = function(player: Player, slot: number)
			local data = P.get(player)
			local egg = data and data.Trek.Eggs[slot]
			if not data or not egg then
				return Net.fail("Empty")
			end
			if egg.at > os.time() + 1 then
				return Net.fail("TooEarly")
			end
			return Net.ok(hatch(player, data, slot, data.Trek.Eggs))
		end,
	})
	Net.Handle("Nest.Skip", {
		rate = { burst = 3, perSecond = 1 },
		args = { T.integer(1, 12) },
		handler = function(player: Player, slot: number)
			skipSlot[player] = slot
			return Net.ok()
		end,
	})
	Net.Handle("Nest.Fill", {
		rate = { burst = 3, perSecond = 1 },
		args = {},
		handler = function(player: Player)
			Pets.fillNests(player)
			return Net.ok()
		end,
	})
	Net.Handle("Team.Toggle", {
		rate = { burst = 8, perSecond = 2 }, -- каждая смена перестраивает площадку у всех соседей
		args = { T.guid },
		handler = function(player: Player, uid: string)
			local data = P.get(player)
			if not data or not data.Pets[uid] then
				return Net.fail("NotOwned")
			end
			local at = table.find(data.Team, uid)
			if at and at <= P.teamSlots(player, data) then
				if #data.Team <= 1 then
					return Net.fail("LastPet")
				end
				table.remove(data.Team, at)
			elseif #data.Team >= P.teamSlots(player, data) then
				-- Мест нет: самый слабый уступает своё.
				if at then
					table.remove(data.Team, at)
				end
				local low, least = 1, math.huge
				local top, floor = P.edge(data)
				for i = 1, P.teamSlots(player, data) do
					local pet = data.Pets[data.Team[i]]
					local power = Balance.pull(pet :: any, top, floor) * (if PetData.bond(pet.s, pet.m) then 1.001 else 1) -- при равной силе остаётся неразлучный
					if power < least then
						low, least = i, power
					end
				end
				local out = data.Pets[data.Team[low]].s
				data.Team[low] = uid
				P.changed(player)
				return Net.ok({ out = out })
			else
				table.insert(data.Team, uid)
			end
			P.changed(player)
			return Net.ok()
		end,
	})
	Net.Handle("Team.Best", {
		rate = { burst = 4, perSecond = 1 },
		args = {},
		handler = function(player: Player)
			local data = P.get(player)
			if not data then
				return Net.fail("NotReady")
			end
			P.equipBest(player, data)
			P.changed(player)
			return Net.ok()
		end,
	})
	-- Сливает всё, что можно: по 4 одинаковых, начиная с обычных.
	Net.Handle("Pets.FuseAll", {
		rate = { burst = 2, perSecond = 0.5 },
		args = {},
		handler = function(player: Player)
			local data = P.get(player)
			if not data then
				return Net.fail("NotReady")
			end
			local made = {}
			for order = 1, #PetData.MUTATION_ORDER - 1 do
				local groups: { [string]: { string } } = {}
				for uid, pet in data.Pets do
					if pet.m == PetData.MUTATION_ORDER[order] then
						groups[pet.s] = groups[pet.s] or {}
						table.insert(groups[pet.s], uid)
					end
				end
				for species, same in groups do
					-- Ступень редкая: «соединить всех» не тратит вторую, такого зверя сливают только руками.
					local plain = 0
					for _, uid in same do
						plain += if data.Pets[uid].g then 0 else 1
					end
					while #same >= Balance.FUSE_COUNT and plain >= Balance.FUSE_COUNT - 1 do
						plain -= if plain == #same then Balance.FUSE_COUNT else Balance.FUSE_COUNT - 1
						table.insert(made, fuse(player, data, species, order + 1, four(data, same)))
					end
				end
			end
			if #made == 0 then
				return Net.fail("NotEnough")
			end
			P.changed(player)
			return Net.ok({ count = #made, best = made[#made] })
		end,
	})
	-- 4 одинаковых питомца становятся одним со следующей мутацией.
	Net.Handle("Pets.Fuse", {
		rate = { burst = 4, perSecond = 2 },
		args = { T.key(PetData.pets), T.key(PetData.MUTATION) },
		handler = function(player: Player, species: string, mutation: string)
			local data = P.get(player)
			if not data then
				return Net.fail("NotReady")
			end
			local order = PetData.MUTATION[mutation].order
			if not PetData.after(mutation) then
				return Net.fail("Max")
			end
			local same = {}
			for uid, pet in data.Pets do
				if pet.s == species and pet.m == mutation then
					table.insert(same, uid)
				end
			end
			if #same < Balance.FUSE_COUNT then
				return Net.fail("NotEnough")
			end
			local result = fuse(player, data, species, order + 1, four(data, same))
			P.changed(player)
			return Net.ok(result)
		end,
	})
	Net.Handle("Pets.Delete", {
		rate = { burst = 4, perSecond = 2 },
		args = { T.array(T.guid, Balance.PET_CAP_PASS) },
		handler = function(player: Player, uids: { string })
			local data = P.get(player)
			if not data then
				return Net.fail("NotReady")
			end
			local count = 0
			for _, uid in uids do
				if data.Pets[uid] and data.Pets[uid].m ~= "radiant" and not table.find(data.Team, uid) then
					data.Pets[uid] = nil
					count += 1
				end
			end
			if count == 0 then
				return Net.fail("NotOwned")
			end
			P.changed(player)
			return Net.ok({ count = count })
		end,
	})
end

return Pets
