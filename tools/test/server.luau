-- Прогон сервера в Roblox на поддельном игроке: заезд, яйца, покупки, перерождение, товары.
-- RBX_KEY_FILE=... bash tools/roblox/run_luau.sh tools/test/server.luau
local RS, SSS, SS = game:GetService("ReplicatedStorage"), game:GetService("ServerScriptService"), game:GetService("ServerStorage")
local log, fails = {}, 0
local function check(name, cond, extra)
	if not cond then fails += 1 end
	table.insert(log, (cond and "ok   " or "FAIL ") .. name .. (extra and (" — " .. tostring(extra)) or ""))
end
local Net = require(RS.LihFolk.Net)
local calls, pushes = {}, {}
Net.Handle = function(name, spec) calls[name] = spec end
Net.Push = function(name)
	return { Fire = function(_, p, d) pushes[name] = d or true end, FireAll = function(_, d) pushes[name] = d or true end }
end
local LF, G = SSS.LihFolk, SSS.Server.Game
local Config, Secrets = require(RS.LihFolkConfig), require(SS.LihFolkSecrets)
local PlayerData = require(LF.PlayerData)
local slices = {}
PlayerData.RegisterSlice = function(n, f) slices[n] = f end
PlayerData.Configure(Config.PlayerData)
require(LF.Currency).Init(Config.Currency)
local Inventory = require(LF.Inventory) Inventory.Init(Config.Inventory)
local Receipts = require(LF.Receipts)
local grants = {}
Receipts.SetCustomGrant = function(n, f) grants[n] = f end
Receipts.Init(Config.Receipts)
require(LF.Shop).Init(Config.Shop)
Config.Leaderboard.boards.Best.source = function() return 0 end
Config.Leaderboard.boards.Rebirths.source = function() return 0 end
local Leaderboard = require(LF.Leaderboard)
Leaderboard.Init(Config.Leaderboard)
Leaderboard.Add = function() end
require(LF.Codes).Init(Secrets.Codes)
require(LF.DailyRewards).Init(Config.Daily)
for _, n in { "Profile", "DailyQuests", "Pets", "Runs", "Progress", "Events", "Store" } do require(G[n]).Init() end

local P, Balance, Track = require(G.Profile), require(RS.Shared.Balance), require(RS.Shared.Track)
local player = Instance.new("Folder")
player.Name = "Fake"
local profile = { Data = {}, State = "active" }
for n, f in slices do profile.Data[n] = f() end
PlayerData.Get = function(p) return p == player and profile or nil end
PlayerData.MarkDirty = function() end
local data = profile.Data.Game
local function call(name, ...)
	local spec = calls[name]
	for i, v in spec.args do
		if not v((select(i, ...))) then return { ok = false, code = "BadArg" .. i } end
	end
	local ok, r = pcall(spec.handler, player, ...)
	return ok and r or { ok = false, code = "ERROR " .. tostring(r) }
end

local r = call("Run.Start")
check("первый старт — погоня", r.ok and r.data.intro, r.code)
r = call("Run.Finish", 1950, 60, {}, 0, 0, 60)
check("финиш погони: 100 монет и яйцо", r.ok and r.data.coins == 100 and #data.Nests == 1, r.code)
check("первое яйцо через 5 секунд", data.Nests[1].at - os.time() <= 5)
r = call("Nest.Open", 1) check("рано открыть нельзя", r.code == "TooEarly", r.code)
data.Nests[1].at = 0
r = call("Nest.Open", 1) check("яйцо открыто", r.ok, r.ok and (r.data.s .. ":" .. r.data.m) or r.code)
r = call("Nest.Skip", 1) check("skip", r.ok, r.code)
-- обычный заезд с подделкой результата
r = call("Run.Start") check("старт", r.ok and not r.data.intro, r.code)
local seed = r.data.seed
r = call("Run.Finish", 150000, 1e12, { 1001, 5 }, 5000, 5000, 20000)
check("подделка обрезана", r.ok and r.data.distance < 400, r.ok and (r.data.distance .. " studs, монет " .. r.data.coins .. ", яиц " .. #r.data.eggs) or r.code)
r = call("Run.Finish", 100, 0, {}, 0, 0, 0) check("финиш без старта отклонён", r.code == "NoRun")
-- честный: подменяем часы через большой Speed и ожидание невозможно, поэтому проверяем яйца напрямую
local n = 0
for i = 0, 20 do for _, it in Track.chunk(seed, i) do if it.kind == "egg" then n += 1 end end end
check("на трассе есть яйца", n > 5, n)
local Cur = require(LF.Currency)
Cur.Add(player, "Coins", 1000000, "t")
r = call("Tread.Buy") check("дорожка 2", r.ok and data.Tread == 2, r.code)
r = call("Up.Buy", "basket") check("корзина", r.ok and data.Up.basket == 1, r.code)
r = call("Up.Buy", "hack") check("чужой ключ отклонён", r.code == "BadArg1")
r = call("Rebirth") check("рано переродиться", r.code == "NotEnough")
data.Speed = 5000
r = call("Rebirth") check("перерождение", r.ok and data.Rebirths == 1 and data.Speed == 0 and Cur.Get(player, "Coins") == 0, r.code)
for _ = 1, 4 do P.addPet(data, "penguin", "normal") end
r = call("Pets.Fuse", "penguin", "normal") check("слияние 4 в 1", r.ok and r.data.m == "ice", r.code)
r = call("Team.Best") check("лучшие в упряжку", r.ok and #data.Team >= 2, #data.Team)
r = call("Team.Toggle", data.Team[1]) check("снять питомца", r.ok, r.code)
Inventory.Add(player, "potion_speed", 1)
local before = P.rate(player, data)
r = call("Potion.Use", "potion_speed") check("зелье удвоило тренировку", r.ok and math.abs(P.rate(player, data) / before - 2) < 0.01, r.code)
r = call("Daily.Status") check("ежедневная награда", r.ok, r.code)
r = call("Daily.Claim") check("ежедневная награда забрана", r.ok, r.code)
for name, grant in grants do
	local ok, res = pcall(grant, player, profile, {})
	if name ~= "YetiEvent" and name ~= "SkipHatch" then check("товар " .. name, ok and res == true, res) end
end
local count = 0
for _ in Config.Receipts.products do count += 1 end
local have = 0
for _ in grants do have += 1 end
check("у каждого товара есть выдача", count == have, count .. "/" .. have)
r = call("State.Get") check("состояние клиента", r.ok and r.data.stats ~= nil, r.code)
check("громовой волк в упряжке", string.find(player:GetAttribute("Team") or "", "thunder_wolf") ~= nil, player:GetAttribute("Team"))
table.insert(log, 1, fails == 0 and "ВСЁ ПРОШЛО" or ("ОШИБОК: " .. fails))
return table.concat(log, "\n")
