--!strict
-- Порядок запуска сервера: данные → валюта и предметы → игра → покупки → загрузка игроков.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")
local ServerStorage = game:GetService("ServerStorage")

local LF = ServerScriptService:WaitForChild("LihFolk")
local Game = script.Parent:WaitForChild("Game")
local Config = require(ReplicatedStorage:WaitForChild("LihFolkConfig")) :: any
local Secrets = require(ServerStorage:WaitForChild("LihFolkSecrets")) :: any

game:GetService("Workspace"):SetAttribute("Models", #ReplicatedStorage:WaitForChild("Models"):GetChildren()) -- полосе загрузки: сколько ждать

local PlayerData = require(LF.PlayerData)
PlayerData.Configure(Config.PlayerData)
local Watch = require(Game.Watch)
Watch.Init()
require(LF.Policy).Init()
require(LF.Currency).Init(Config.Currency)
require(LF.Inventory).Init(Config.Inventory)
local Receipts = require(LF.Receipts)
Receipts.Init(Config.Receipts)
require(LF.Shop).Init(Config.Shop)

-- Сторожем отмеченные и админ в общие таблицы не попадают.
local Admin = require(Game.Admin)
Config.Leaderboard.boards.Best.source = function(player: Player, profile: any): number
	return if Watch.marked(profile) or Admin.is(player) then 0 else profile.Data.Game.Best
end
Config.Leaderboard.boards.Rebirths.source = function(player: Player, profile: any): number
	return if Watch.marked(profile) or Admin.is(player) then 0 else profile.Data.Game.Rebirths
end
require(LF.Leaderboard).Init(Config.Leaderboard)
require(LF.Codes).Init(Secrets.Codes)
local Daily = require(LF.DailyRewards)
local evaluate = Daily.evaluate
-- Пропущенный день календарь не обнуляет: следующий подарок ждёт.
Daily.evaluate = function(last: number, streak: number, today: number, _: number, length: number)
	return evaluate(last, streak, today, math.huge, length)
end
Daily.Init(Config.Daily)

require(Game.Faults).Init()
require(Game.Profile).Init()
require(Game.Journey).Init()
require(Game.DailyQuests).Init()
require(Game.Pets).Init()
require(Game.Fallen).Init()
require(Game.Runs).Init()
require(Game.Progress).Init()
require(Game.Drill).Init()
require(Game.Mill).Init()
require(Game.Duels).Init()
require(Game.Pairs).Init()
require(Game.Tows).Init()
require(Game.Together).Init()
require(Game.Snow).Init()
require(Game.Yard).Init()
require(Game.Lake).Init()
require(Game.Doze).Init()
require(Game.Hill).Init()
require(Game.Tower).Init()
require(Game.Drums).Init()
require(Game.Spring).Init()
require(Game.Places).Init()
require(Game.Events).Init()
require(Game.Merchant).Init()
require(Game.Trek).Init()
require(Game.Store).Init()
Admin.Init()

Receipts.Start()
PlayerData.Start()
