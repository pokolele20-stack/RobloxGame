-- Настоящий старт сервера в Roblox: те же вызовы, что в Main.server, с настоящей Net и без подделок. Печатает, какой шаг упал.
-- RBX_KEY_FILE=... bash tools/roblox/run_luau.sh tools/test/boot.luau
local RS, SSS, SS, WS = game:GetService("ReplicatedStorage"), game:GetService("ServerScriptService"), game:GetService("ServerStorage"), game:GetService("Workspace")
local log = {}
local function step(name, f)
	local ok, err = pcall(f)
	table.insert(log, (if ok then "ok   " else "FAIL ") .. name .. (if ok then "" else " — " .. tostring(err)))
end
local LF, Game = SSS.LihFolk, SSS.Server.Game
local Config, Secrets = require(RS.LihFolkConfig), require(SS.LihFolkSecrets)
step("PlayerData", function() require(LF.PlayerData).Configure(Config.PlayerData) end)
step("Trial", function() require(Game.Trial).Init() end)
step("Watch", function() require(Game.Watch).Init() end)
step("Policy", function() require(LF.Policy).Init() end)
step("Currency", function() require(LF.Currency).Init(Config.Currency) end)
step("Inventory", function() require(LF.Inventory).Init(Config.Inventory) end)
step("Receipts", function() require(LF.Receipts).Init(Config.Receipts) end)
step("Shop", function() require(LF.Shop).Init(Config.Shop) end)
Config.Leaderboard.boards.Best.source = function(_, p) return p.Data.Game.Best end
Config.Leaderboard.boards.Rebirths.source = function(_, p) return p.Data.Game.Rebirths end
step("Leaderboard", function() require(LF.Leaderboard).Init(Config.Leaderboard) end)
step("Codes", function() require(LF.Codes).Init(Secrets.Codes) end)
step("DailyRewards", function() require(LF.DailyRewards).Init(Config.Daily) end)
-- Список берётся из самого Main: модуль, забытый здесь, однажды уронил бы сервер.
for n in string.gmatch(SSS.Server.Main.Source, "require%(Game%.(%w+)%)%.Init") do
	step(n, function() require(Game[n]).Init(if n == "Tops" then Config.Leaderboard else nil) end)
end
step("Admin", function() require(Game.Admin).Init() end)
step("Receipts.Start", function() require(LF.Receipts).Start() end)
step("PlayerData.Start", function() require(LF.PlayerData).Start() end)
task.wait(2)
for k, v in WS:GetAttributes() do table.insert(log, k .. " = " .. tostring(v)) end
return table.concat(log, "\n")
