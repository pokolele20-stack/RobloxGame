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
require(Game.Trial).Init() -- раньше Watch: своя игра админа возвращается до проверки сохранения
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
Config.Leaderboard.boards.Donate.source = function(player: Player, profile: any): number
	return if Watch.marked(profile) or Admin.is(player) then 0 else require(Game.Store).spent(player, profile)
end
require(Game.Tops).Init(Config.Leaderboard) -- кого админ убрал из таблиц навсегда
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
-- Сломалась одна часть лагеря: остальные работают, и вход в игру не зависает на загрузке.
local function start(init: () -> ())
	local ok, why: any = (xpcall :: any)(init, debug.traceback)
	if not ok then
		task.spawn(error, why, 0)
	end
end
start(require(Game.Journey).Init)
start(require(Game.DailyQuests).Init)
start(require(Game.Pets).Init)
start(require(Game.Fallen).Init)
start(require(Game.Runs).Init)
start(require(Game.First).Init)
start(require(Game.Decor).Init) -- раньше Progress: двор готов к первому показу
start(require(Game.Progress).Init)
start(require(Game.Drill).Init)
start(require(Game.Duels).Init)
start(require(Game.Pairs).Init)
start(require(Game.Tows).Init)
start(require(Game.Together).Init)
start(require(Game.Post).Init) -- после Together: слушает те же поездки
start(require(Game.Snow).Init)
start(require(Game.Paths).Init)
start(require(Game.Yard).Init)
start(require(Game.Lake).Init)
start(require(Game.Doze).Init)
start(require(Game.Hill).Init)
start(require(Game.Tower).Init)
start(require(Game.Drums).Init)
start(require(Game.Spring).Init)
start(require(Game.Mounts).Init)
start(require(Game.Places).Init)
start(require(Game.Events).Init)
start(require(Game.Merchant).Init)
start(require(Game.Trek).Init)
start(require(Game.Store).Init)
start(require(Game.Podium).Init)
start(require(Game.Welcome).Init)
Admin.Init()

Receipts.Start()
PlayerData.Start()
