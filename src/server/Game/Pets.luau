--!strict
-- Гнёзда, открытие яиц, упряжка, слияние, удаление.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Balance = require(Shared.Balance)
local PetData = require(Shared.PetData)
local Eggs = require(Shared.Eggs)
local Net = require(ReplicatedStorage:WaitForChild("LihFolk").Net)
local LF = ServerScriptService:WaitForChild("LihFolk")
local Inventory = require(LF.Inventory)
local Shop = require(LF.Shop)
local P = require(script.Parent.Profile)
local Quests = require(script.Parent.DailyQuests)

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
	P.changed(player)
end

-- Открывает гнездо. Таймер уже проверен вызывающим.
local function hatch(player: Player, data: P.Data, slot: number): any
	local nest = data.Nests[slot]
	local egg = Eggs.eggs[nest.egg]
	local luck = P.luck(player, data)
	local species, mutation = Eggs.roll(egg, luck, random:NextNumber(), random:NextNumber())
	table.remove(data.Nests, slot)
	data.Hatched += 1
	local uid, isNew = P.addPet(data, species, mutation)
	if #data.Team < P.teamSlots(player, data) then
		table.insert(data.Team, uid)
	end
	Quests.report(player, "hatch", 1)
	Pets.fillNests(player)
	if PetData.pets[species].rarity >= 4 or mutation == "gold" or mutation == "rainbow" then
		Net.Push("Announce"):FireAll({ kind = "hatch", name = player.DisplayName, s = species, m = mutation })
	end
	return { uid = uid, s = species, m = mutation, egg = nest.egg, new = isNew }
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
		Net.Push("Hatched"):Fire(player, result)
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
	Net.Push("Announce")
	Net.Push("Hatched")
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
			if nest.at > os.time() then
				return Net.fail("TooEarly")
			end
			if P.petCount(data) >= cap(player) then
				return Net.fail("BagFull")
			end
			return Net.ok(hatch(player, data, slot))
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
		rate = { burst = 8, perSecond = 4 },
		args = { T.guid },
		handler = function(player: Player, uid: string)
			local data = P.get(player)
			if not data or not data.Pets[uid] then
				return Net.fail("NotOwned")
			end
			local at = table.find(data.Team, uid)
			if at then
				if #data.Team <= 1 then
					return Net.fail("LastPet")
				end
				table.remove(data.Team, at)
			elseif #data.Team >= P.teamSlots(player, data) then
				return Net.fail("EquipFull")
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
			local nextMutation = PetData.MUTATION_ORDER[order + 1]
			if not nextMutation then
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
			for i = 1, Balance.FUSE_COUNT do
				data.Pets[same[i]] = nil
				local at = table.find(data.Team, same[i])
				if at then
					table.remove(data.Team, at)
				end
			end
			local uid, isNew = P.addPet(data, species, nextMutation)
			if #data.Team < P.teamSlots(player, data) then
				table.insert(data.Team, uid)
			end
			Quests.report(player, "fuse", 1)
			P.changed(player)
			return Net.ok({ uid = uid, s = species, m = nextMutation, new = isNew })
		end,
	})
	Net.Handle("Pets.Delete", {
		rate = { burst = 4, perSecond = 2 },
		args = { T.array(T.guid, 100) },
		handler = function(player: Player, uids: { string })
			local data = P.get(player)
			if not data then
				return Net.fail("NotReady")
			end
			for _, uid in uids do
				if data.Pets[uid] and not table.find(data.Team, uid) then
					data.Pets[uid] = nil
				end
			end
			P.changed(player)
			return Net.ok()
		end,
	})
end

return Pets
