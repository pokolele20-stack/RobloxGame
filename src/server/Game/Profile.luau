--!strict
-- Данные игрока этой игры: один slice "Game", множители, рассылка состояния клиенту.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")
local HttpService = game:GetService("HttpService")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Balance = require(Shared.Balance)
local Products = require(Shared.Products)
local PetData = require(Shared.PetData)
local Weather = require(Shared.Weather)
local LF = ServerScriptService:WaitForChild("LihFolk")
local PlayerData = require(LF.PlayerData)
local Inventory = require(LF.Inventory)
local Currency = require(LF.Currency)
local Shop = require(LF.Shop)
local Policy = require(LF.Policy)
local Net = require(ReplicatedStorage:WaitForChild("LihFolk").Net)
local Push = require(script.Parent.Push)

export type PetRow = { s: string, m: string, x: number, t: number?, b: number? } -- вид, окрас, опыт, окно последней тренировки, рекорд тяги
export type Data = {
	Speed: number, Best: number, Tread: number, Up: { [string]: number }, Rebirths: number,
	Pets: { [string]: PetRow }, Team: { string }, Index: { [string]: boolean },
	Nests: { { egg: string, at: number } }, Boosts: { [string]: number }, LastSeen: number,
	Quests: { Day: number, List: { { id: string, goal: number, have: number, claimed: boolean } } },
	Sleds: { [string]: boolean }, Sled: string, Pity: { number }, -- сколько яиц подряд без зверя такой редкости (по B.PITY)
	Journey: { Step: number, Have: number }, Album: number, -- шаг «Пути каюра», сколько призов альбома выдано
	Wild: { Window: number, Got: { number } }, Trade: { Window: number, Sold: { number } },
	Intro: boolean, Runs: number, Hatched: number, FreeRevive: number, Calls: number, YetiEvent: number, Settings: { [string]: boolean },
}

local P = { check = nil :: ((Player, Data) -> ())? } -- check: «Путь каюра» смотрит цели после каждого изменения
local statePush: any = nil
local pending: { [Player]: boolean } = {}
local friends: { [Player]: number } = {}

-- Настройки и отметки «это обучение уже было».
local SETTINGS = { "music", "sound", "ru", "l_steer", "l_jump", "l_mush", "l_roller", "l_swing", "l_pulse", "l_drop", "l_mud", "l_bounce", "l_ramp", "l_egg", "l_power", "l_wild" }

function P.default(): Data
	local first = HttpService:GenerateGUID(false)
	return {
		Speed = 0, Best = 0, Tread = 1, Up = {}, Rebirths = 0,
		Pets = { [first] = { s = "frost_jerboa", m = "normal", x = 0 } }, Team = { first }, Index = { ["frost_jerboa:normal"] = true },
		Sleds = { sled_start = true }, Sled = "sled_start", Pity = { 0, 0, 0 }, Journey = { Step = 1, Have = 0 }, Album = 0,
		Wild = { Window = 0, Got = {} }, Trade = { Window = 0, Sold = {} },
		Nests = {}, Boosts = {}, LastSeen = 0, Quests = { Day = -1, List = {} },
		Intro = false, Runs = 0, Hatched = 0, FreeRevive = -1, Calls = 0, YetiEvent = 0, Settings = {},
	}
end

function P.get(player: Player): (Data?, any)
	local profile = PlayerData.Get(player)
	if not profile then
		return nil, nil
	end
	return profile.Data.Game :: Data, profile
end

-- Окно трассы и его погода.
function P.window(): number
	return (Workspace:GetAttribute("Window") :: number?) or 0
end
function P.weather(): Weather.Weather
	return Weather.of(P.window())
end

-- Множители ------------------------------------------------------------------
function P.boosted(data: Data, name: string): boolean
	return (data.Boosts[name] or 0) > os.time()
end

function P.indexCount(data: Data): number
	local n = 0
	for _ in data.Index do
		n += 1
	end
	return n
end
-- Сколько разных видов собрано.
function P.species(data: Data): number
	local n = 0
	for id in PetData.pets do
		for kind in PetData.MUTATION do
			if data.Index[`{id}:{kind}`] then
				n += 1
				break
			end
		end
	end
	return n
end

function P.trainMult(player: Player, data: Data): number
	local mult = (1 + 0.02 * P.indexCount(data)) * P.weather().train
	if Shop.OwnsPass(player, "SpeedX2") then
		mult *= 2
	end
	if Shop.OwnsPass(player, "Vip") then
		mult *= 1.2
	end
	if P.boosted(data, "speed") then
		mult *= 2
	end
	return mult
end

function P.coinMult(player: Player): number
	local data = P.get(player)
	if not data then
		return 1
	end
	local mult = Balance.rebirthMult(data.Rebirths) * P.weather().coins * (1 + 0.1 * (friends[player] or 0))
	if Shop.OwnsPass(player, "CoinsX2") then
		mult *= 2
	end
	if Shop.OwnsPass(player, "Vip") then
		mult *= 1.2
	end
	if P.boosted(data, "coins") then
		mult *= 2
	end
	return mult
end

function P.luck(player: Player, data: Data): number
	local luck = 1
	if Shop.OwnsPass(player, "Lucky") and Policy.CanBuyPaidRandom(player) then
		luck += 0.5
	end
	if P.boosted(data, "luck") then
		luck += 1
	end
	return luck * P.weather().luck
end

function P.team(data: Data): { PetRow }
	local out = {}
	for _, uid in data.Team do
		if data.Pets[uid] then
			table.insert(out, data.Pets[uid])
		end
	end
	return out
end

function P.teamSlots(player: Player, data: Data): number
	return Balance.teamSlots(data.Rebirths, Shop.OwnsPass(player, "PackLeader"))
end
function P.nestSlots(player: Player): number
	return if Shop.OwnsPass(player, "Nests") then Balance.NEST_SLOTS_PASS else Balance.NEST_SLOTS
end

-- «Скорость» в секунду на базе со всеми множителями.
function P.rate(player: Player, data: Data): number
	return Balance.trainRate(Balance.teamPower(P.team(data) :: any), data.Tread, data.Rebirths) * P.trainMult(player, data)
end

function P.runStats(player: Player, data: Data): Balance.RunStats
	local stats = Balance.runStats(data.Speed, data.Up, Balance.bestSled(data.Sleds))
	if Shop.OwnsPass(player, "Magnet") then
		stats.magnet += 14
	end
	return stats
end

-- Питомцы ---------------------------------------------------------------------
function P.addPet(data: Data, species: string, mutation: string, x: number?): (string, boolean)
	local uid = HttpService:GenerateGUID(false)
	local xp: number = if x then x else 0
	data.Pets[uid] = { s = species, m = mutation, x = xp } :: PetRow
	local key = `{species}:{mutation}`
	local isNew = data.Index[key] == nil
	data.Index[key] = true
	return uid, isNew
end

function P.petCount(data: Data): number
	local n = 0
	for _ in data.Pets do
		n += 1
	end
	return n
end

-- Сильнейшие питомцы на все места упряжки.
function P.equipBest(player: Player, data: Data)
	local uids = {}
	for uid in data.Pets do
		table.insert(uids, uid)
	end
	table.sort(uids, function(a, b)
		local pa, pb = data.Pets[a], data.Pets[b]
		-- Неразлучные звери считаются сильнейшими.
		local x = PetData.power(pa.s, pa.m, pa.x) * (if PetData.pets[pa.s].bond then 1e9 else 1)
		local y = PetData.power(pb.s, pb.m, pb.x) * (if PetData.pets[pb.s].bond then 1e9 else 1)
		return if x == y then a < b else x > y
	end)
	data.Team = table.move(uids, 1, math.min(#uids, P.teamSlots(player, data)), 1, {})
end

-- Показ: атрибуты видят все игроки, полное состояние только владелец -----------
function P.publish(player: Player, data: Data)
	local team = {}
	for _, pet in P.team(data) do
		table.insert(team, `{pet.s}:{pet.m}:{PetData.level(pet.x)}`)
	end
	local nests = {}
	for _, nest in data.Nests do
		table.insert(nests, `{nest.egg}@{nest.at}`)
	end
	player:SetAttribute("Team", table.concat(team, ","))
	player:SetAttribute("Nests", table.concat(nests, ","))
	player:SetAttribute("NestSlots", P.nestSlots(player))
	player:SetAttribute("Tread", data.Tread)
	player:SetAttribute("Sled", data.Sled)
	player:SetAttribute("Rebirths", data.Rebirths)
	player:SetAttribute("Speed", data.Speed)
	player:SetAttribute("Rate", P.rate(player, data))
	player:SetAttribute("Best", data.Best)
end

function P.view(player: Player, data: Data): any
	local profile = PlayerData.Get(player)
	return {
		speed = data.Speed, rate = P.rate(player, data), best = data.Best, tread = data.Tread, up = data.Up,
		rebirths = data.Rebirths, pets = data.Pets, team = data.Team, slots = P.teamSlots(player, data),
		index = data.Index, nests = data.Nests, nestSlots = P.nestSlots(player), boosts = data.Boosts,
		quests = data.Quests.List, intro = data.Intro, runs = data.Runs, hatched = data.Hatched,
		items = if profile then profile.Data.Inventory.Stacks else {}, coins = Currency.Get(player, "Coins") or 0,
		coinMult = P.coinMult(player), luck = P.luck(player, data), stats = P.runStats(player, data),
		freeRevive = data.FreeRevive ~= math.floor(os.time() / 86400) or Shop.OwnsPass(player, "Vip") or Products.products.Revive.id == 0, -- пока спасение не продаётся, оно бесплатное раз за заезд
		calls = data.Calls, -- оплаченные зовы Большого Бо, которые ещё не пригодились
		sleds = data.Sleds, sled = data.Sled, pity = data.Pity, journey = data.Journey, species = P.species(data),
		wild = if data.Wild.Window == P.window() then data.Wild.Got else {}, sold = if data.Trade.Window == P.window() then data.Trade.Sold else {},
		friends = friends[player] or 0, settings = data.Settings,
		purchases = if profile then profile.Data.Purchases else {},
	}
end

-- Вызывать после каждого изменения.
function P.changed(player: Player)
	local data, profile = P.get(player)
	if not data then
		return
	end
	PlayerData.MarkDirty(profile)
	if P.check then
		P.check(player, data)
	end
	P.publish(player, data)
	if pending[player] then
		return
	end
	pending[player] = true
	task.delay(0.1, function()
		pending[player] = nil
		local now = P.get(player)
		if now then
			statePush:Fire(player, P.view(player, now))
		end
	end)
end

local function countFriends()
	for _, player in Players:GetPlayers() do
		task.spawn(function()
			local n = 0
			for _, other in Players:GetPlayers() do
				if other ~= player then
					local ok, yes = pcall(player.IsFriendsWithAsync, player, other.UserId)
					if ok and yes then
						n += 1
					end
				end
			end
			if player.Parent and friends[player] ~= n then
				friends[player] = n
				P.changed(player)
			end
		end)
	end
end

function P.Init()
	PlayerData.RegisterSlice("Game", P.default)
	statePush = Push("State")
	Net.Handle("State.Get", {
		rate = { burst = 4, perSecond = 1 },
		args = {},
		handler = function(player: Player)
			local data = P.get(player)
			return if data then Net.ok(P.view(player, data)) else Net.fail("NotReady")
		end,
	})
	Net.Handle("Setting", {
		rate = { burst = 6, perSecond = 2 },
		args = { Net.T.oneOf(SETTINGS), Net.T.boolean },
		handler = function(player: Player, key: string, off: boolean)
			local data = P.get(player)
			if not data then
				return Net.fail("NotReady")
			end
			data.Settings[key] = off
			P.changed(player)
			return Net.ok()
		end,
	})
	Currency.AddMultiplier("Coins", P.coinMult)
	Inventory.Changed:Connect(P.changed)
	Shop.PassChanged:Connect(P.changed)
	PlayerData.Releasing:Connect(function(_player: Player, profile: any)
		profile.Data.Game.LastSeen = os.time()
	end)
	Players.PlayerAdded:Connect(function()
		task.delay(3, countFriends)
	end)
	Players.PlayerRemoving:Connect(function(player: Player)
		friends[player] = nil
		pending[player] = nil
		task.delay(1, countFriends)
	end)
end

return P
