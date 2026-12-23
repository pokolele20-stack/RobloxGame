--!strict
-- Порядок запуска сервера: данные → валюта и предметы → игра → покупки → загрузка игроков.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")
local ServerStorage = game:GetService("ServerStorage")

local LF = ServerScriptService:WaitForChild("LihFolk")
local Game = script.Parent:WaitForChild("Game")
local Config = require(ReplicatedStorage:WaitForChild("LihFolkConfig")) :: any
local Secrets = require(ServerStorage:WaitForChild("LihFolkSecrets")) :: any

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

Config.Leaderboard.boards.Best.source = function(_player: Player, profile: any): number
	return if Watch.marked(profile) then 0 else profile.Data.Game.Best
end
Config.Leaderboard.boards.Rebirths.source = function(_player: Player, profile: any): number
	return if Watch.marked(profile) then 0 else profile.Data.Game.Rebirths
end
require(LF.Leaderboard).Init(Config.Leaderboard)
require(LF.Codes).Init(Secrets.Codes)
require(LF.DailyRewards).Init(Config.Daily)

require(Game.Profile).Init()
require(Game.Journey).Init()
require(Game.DailyQuests).Init()
require(Game.Pets).Init()
require(Game.Runs).Init()
require(Game.Progress).Init()
require(Game.Drill).Init()
require(Game.Events).Init()
require(Game.Merchant).Init()
require(Game.Store).Init()

Receipts.Start()
PlayerData.Start()
