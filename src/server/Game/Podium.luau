--!strict
-- Пьедестал в лагере: первые трое из той же таблицы, что в окне «Топ», и сильнейший зверь каждого.
-- Человека на сервере обычно нет, поэтому его команда читается из сохранения. Клиенту: атрибут Workspace «Podium»,
-- по строке на место: метры|вид:сияние:уровень:ступень|имя.
local DataStoreService = game:GetService("DataStoreService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")
local Workspace = game:GetService("Workspace")

local Balance = require(ReplicatedStorage.Shared.Balance)
local PetData = require(ReplicatedStorage.Shared.PetData)
local Config = require(ReplicatedStorage.LihFolkConfig)
local Leaderboard = require(ServerScriptService.LihFolk.Leaderboard)
local P = require(script.Parent.Profile)

local Podium = {}
local KEEP = 1800 -- столько секунд прочитанная команда считается свежей
local seen: { [number]: { at: number, pet: string } } = {}

-- Сильнейший в упряжке, при равной силе радужный.
function Podium.pet(data: any): string
	local team = {}
	for _, uid in if type(data) == "table" and type(data.Team) == "table" and type(data.Pets) == "table" then data.Team else {} do
		local pet = data.Pets[uid]
		if type(pet) == "table" and PetData.pets[pet.s] then
			table.insert(team, pet)
		end
	end
	if #team == 0 then
		return ""
	end
	local top, low = Balance.edge(team :: any)
	table.sort(team, function(a: any, b: any): boolean
		local x, y = Balance.pull(a, top, low), Balance.pull(b, top, low)
		return if x == y then a.m == "radiant" and b.m ~= "radiant" else x > y
	end)
	local pet: any = team[1]
	return `{pet.s}:{pet.m}:{PetData.level(pet.x)}` .. (if pet.g then ":" .. pet.g else "")
end

local function petOf(userId: number): string
	local player = Players:GetPlayerByUserId(userId)
	local data = if player then P.get(player) else nil
	if data then
		return Podium.pet(data)
	end
	local old = seen[userId]
	if old and os.clock() - old.at < KEEP then
		return old.pet
	end
	local ok, raw = pcall(function(): any
		return (DataStoreService:GetDataStore(Config.PlayerData.storeName):GetAsync(`U_{userId}`))
	end)
	-- Не прочиталось: остаётся прежний зверь, следующая попытка через минуту.
	local pet = if ok then Podium.pet(type(raw) == "table" and type(raw.Data) == "table" and raw.Data.Game) elseif old then old.pet else ""
	seen[userId] = { at = if ok then os.clock() else os.clock() - KEEP + 60, pet = pet }
	return pet
end

function Podium.refresh()
	local lines = {}
	for i, row in Leaderboard.GetRows("Best") do
		if i > 3 then
			break
		end
		table.insert(lines, `{row.value}|{petOf(row.userId)}|{row.displayName}`)
	end
	Workspace:SetAttribute("Podium", table.concat(lines, "\n"))
end

function Podium.Init()
	task.spawn(function()
		while true do
			Podium.refresh()
			task.wait(10)
		end
	end)
end

return Podium
