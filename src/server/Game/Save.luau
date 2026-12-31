--!strict
-- Проверка сохранения при загрузке, до всех расчётов. Числа приводятся к возможным, а незнакомое (зверь новой версии на старом сервере)
-- откладывается в Unknown и возвращается, когда сервер его знает. Пределы щедрые: честное сохранение не меняется.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Balance = require(Shared.Balance)
local PetData = require(Shared.PetData)
local Eggs = require(Shared.Eggs)
local QuestPool = require(Shared.QuestPool)
local Zones = require(Shared.Zones)
local Lesson = require(Shared.Lesson)
local Trek = require(Shared.Trek)
local Decor = require(Shared.Decor)
local Config = require(ReplicatedStorage:WaitForChild("LihFolkConfig")) :: any
local P = require(script.Parent.Profile)

local Save = {}
local items = Config.Inventory.items

-- Ничего не ждёт и не падает на любых значениях. Возвращает названия исправленного.
function Save.check(all: { [string]: any }): { string }
	local fixed: { string } = {}
	-- Раздел, испорченный целиком, начинается заново: на нём споткнулась бы и загрузка остальных.
	for name, default in { Game = P.default(), Currency = {}, Inventory = {}, Purchases = {}, Daily = {}, Watch = {}, Codes = {} } :: { [string]: any } do
		if type(all[name]) ~= "table" then
			all[name] = default
			table.insert(fixed, name)
		end
	end
	for name, parts in { Currency = { "Balances", "Earned" }, Inventory = { "Stacks" }, Watch = { "Claimed" }, Codes = { "Redeemed" } } :: { [string]: { string } } do
		for _, part in parts do
			if type(all[name][part]) ~= "table" then
				all[name][part] = {}
				table.insert(fixed, part)
			end
		end
	end
	local data = all.Game
	local soon = math.floor(os.time() / Balance.WINDOW) * 10 + 20 -- окна трассы дальше этого ещё не было

	-- map[key] становится числом от low до high. Не число, NaN и бесконечность это ноль.
	local function number(map: any, key: any, low: number, high: number, whole: boolean?)
		local was = map[key]
		local now: number = if type(was) == "number" and math.abs(was) < math.huge then was else 0
		now = math.clamp(if whole then math.floor(now) else now, low, high)
		if now ~= was then
			map[key] = now
			table.insert(fixed, tostring(key))
		end
	end

	for name, default in P.default() :: any do
		if type(data[name]) ~= type(default) then
			data[name] = default
			table.insert(fixed, name)
		end
	end
	number(data, "Speed", 0, Balance.MAX_STAT)
	number(data, "Best", 0, 200000, true)
	number(data, "Rebirths", 0, 100, true)
	number(data, "Offered", -1, 1e6, true)
	for key in table.clone(data.Packs) do
		number(data.Packs, key, 0, 1000, true)
	end
	number(data, "Tread", 1, 100, true)
	number(data, "Road", 0, 100, true)
	for kind in data.Did do
		number(data.Did, kind, 0, 1e6, true)
	end
	number(data, "World", 1, #Zones.list, true)
	number(data, "Album", 0, 100, true)
	number(data, "Runs", 0, 1e9, true)
	number(data, "Hatched", 0, 1e9, true)
	number(data, "FreeRevive", -1, 1e9)
	number(data, "Calls", 0, 1e6, true)
	number(data, "Wins", 0, 1e7, true)
	number(data, "YetiEvent", 0, 1e11)
	number(data, "LastSeen", 0, 1e11)
	number(data, "Early", -2, 1e6, true)
	number(data.Journey, "Step", 1, 1000, true)
	number(data.Journey, "Have", 0, 1e9)
	number(data.Quests, "Day", -1, 1e9)
	number(data.Gifts, "Day", -1, 1e9)
	number(data.Gifts, "Sec", 0, 1e6)
	number(data.HotEgg, "Day", -1, 1e9)
	number(data.HotEgg, "Got", 0, 1e6, true)
	number(data.Pals, "Day", -1, 1e9)
	number(data.Pals, "Got", 0, 1e6, true)
	if type(data.Pals.List) ~= "table" then
		data.Pals.List = {}
		table.insert(fixed, "Pals")
	end
	for id in data.Pals.List do
		number(data.Pals.List, id, 1, 2, true)
	end
	number(data.Post, "No", -1, 1e6, true)
	number(data.Post, "Got", 0, 2, true)
	number(data.Post, "Day", -1, 1e9)
	if type(data.Post.F) ~= "table" then
		data.Post.F = {}
		table.insert(fixed, "Post")
	end
	for id, row in data.Post.F do
		if type(row) == "table" then
			number(row, "n", 1, 3, true)
			number(row, "t", 0, 1e11)
		else
			data.Post.F[id] = nil
			table.insert(fixed, "Post")
		end
	end
	for i in Balance.PITY do
		number(data.Pity, i, 0, 1e6, true)
	end
	for id in data.Up do
		number(data.Up, id, 0, 1000, true)
	end
	for name in data.Boosts do
		number(data.Boosts, name, 0, 1e11)
	end
	for id in data.Learned do
		number(data.Learned, id, 0, Lesson.SHOWS, true)
	end
	for id, was in data.Met do
		if was ~= true then
			data.Met[id] = nil
			table.insert(fixed, "Met")
		end
	end
	local tag = data.Tag
	if tag ~= nil and (type(tag) ~= "table" or type(tag.Text) ~= "string" or #tag.Text > 200 or type(tag.Color) ~= "string" or not string.match(tag.Color, "^%x%x%x%x%x%x$")) then
		data.Tag = nil
		table.insert(fixed, "Tag")
	end
	for i = #data.Quests.List, 1, -1 do
		local row = data.Quests.List[i]
		if type(row) == "table" and QuestPool.byId[row.id] then
			number(row, "have", 0, 1e9)
			number(row, "goal", 1, 1e9)
		else
			table.remove(data.Quests.List, i)
			table.insert(fixed, "Quests")
		end
	end
	for name, field in { Wild = "Got", Trade = "Sold" } :: { [string]: string } do
		local row = data[name]
		if type(row.Window) ~= "number" or not (row.Window <= soon) or type(row[field]) ~= "table" then
			data[name] = { Window = 0, [field] = {} }
			table.insert(fixed, name)
		end
	end
	for i in data.Trade.Sold do
		number(data.Trade.Sold, i, 0, 1e6)
	end

	-- Незнакомое уходит в Unknown[name], ставшее знакомым возвращается на место.
	local unknown: any = data.Unknown or {}
	local function sift(map: any, name: string, known: (any, any) -> boolean)
		local aside: any = unknown[name] or {}
		for key, value in aside do
			if known(key, value) and map[key] == nil then
				map[key], aside[key] = value, nil
				table.insert(fixed, `{name} назад`)
			end
		end
		for key, value in map do
			if not known(key, value) then
				map[key], aside[key] = nil, value
				table.insert(fixed, name)
			end
		end
		unknown[name] = if next(aside) ~= nil then aside else nil
	end
	sift(data.Pets, "Pets", function(_, pet)
		return type(pet) == "table" and PetData.pets[pet.s] ~= nil and PetData.MUTATION[pet.m] ~= nil and (pet.g == nil or PetData.TIER[pet.g] ~= nil)
	end)
	sift(data.Sleds, "Sleds", function(id)
		return Balance.sleds[id] ~= nil
	end)
	sift(all.Inventory.Stacks, "Stacks", function(id)
		return items[id] ~= nil
	end)
	-- Гнёзда лежат списком, откладываются так же.
	local nests, aside = {}, {}
	for _, list in { data.Nests, unknown.Nests or {} } do
		for _, nest in list do
			local known = type(nest) == "table" and Eggs.eggs[nest.egg] ~= nil
			if known then
				number(nest, "at", 0, os.time() + 86400)
			end
			table.insert(if known then nests else aside, nest)
		end
	end
	data.Nests, unknown.Nests = nests, if #aside > 0 then aside else nil
	local trek, mended = Trek.fix(data.Trek, os.time(), function(id)
		return Eggs.eggs[id] ~= nil
	end)
	data.Trek = trek
	if mended then
		table.insert(fixed, "Trek")
	end
	-- Двор: битое поле начинается заново, незнакомая вещь ждёт в Unknown, а стоящая без места или сверх купленного идёт на полку.
	local yard = data.Yard
	for name, default in P.default().Yard :: any do
		if type(yard[name]) ~= type(default) then
			yard[name] = default
			table.insert(fixed, "Yard")
		end
	end
	number(yard, "V", 1, 1000, true)
	number(yard, "Box", 0, 1e6, true)
	number(yard, "Track", -1, soon, true)
	sift(yard.Own, "Own", function(id)
		return Decor.items[id] ~= nil
	end)
	for id in yard.Own do
		number(yard.Own, id, 0, 1000, true)
	end
	local stand = Decor.pack(Decor.owned(Decor.unpack(yard.L), yard.Own))
	if stand ~= yard.L then
		yard.L = stand
		table.insert(fixed, "Yard")
	end
	-- Дорожка новой версии: пока крутится лучшая из знакомых.
	local last = #Balance.treadmills
	unknown.Tread = math.max(unknown.Tread or 0, data.Tread)
	data.Tread = math.min(unknown.Tread, last)
	unknown.Tread = if unknown.Tread > last then unknown.Tread else nil
	data.Unknown = if next(unknown) ~= nil then unknown else nil

	for id, list in data.Duels do
		if type(id) ~= "string" or type(list) ~= "table" then
			data.Duels[id] = nil
			table.insert(fixed, "Duels")
		else
			for i = #list, 1, -1 do
				if type(list[i]) ~= "number" or not (math.abs(list[i]) < 1e11) then
					table.remove(list, i)
				end
			end
		end
	end
	if data.Help ~= nil and type(data.Help) ~= "string" then
		data.Help = nil
		table.insert(fixed, "Help")
	end
	for _, pet in data.Pets do
		number(pet, "x", 0, 1e9)
		if pet.b ~= nil then
			number(pet, "b", 0, 1e6)
		end
		if pet.t ~= nil and not (type(pet.t) == "number" and pet.t <= soon) then
			pet.t = nil
		end
	end
	local seen: { [any]: boolean } = {}
	for i = #data.Team, 1, -1 do
		local uid = data.Team[i]
		if seen[uid] or not data.Pets[uid] then
			table.remove(data.Team, i)
			table.insert(fixed, "Team")
		else
			seen[uid] = true
		end
	end
	if not Balance.sleds[data.Sled] then
		data.Sled = "sled_start"
		table.insert(fixed, "Sled")
	end

	for name in all.Currency.Balances do
		number(all.Currency.Balances, name, 0, 1e15, true)
	end
	for name in all.Currency.Earned do
		number(all.Currency.Earned, name, 0, 2 ^ 53 - 1, true)
	end
	for id in all.Inventory.Stacks do
		number(all.Inventory.Stacks, id, 0, 1e6, true)
	end
	for key in all.Purchases do
		number(all.Purchases, key, 0, 1e6, true)
	end
	number(all.Daily, "LastDay", -1, 1e6, true)
	number(all.Daily, "Streak", 0, 1e6, true)
	number(all.Watch, "Strikes", 0, 100, true)
	return fixed
end

return Save
