--!strict
-- Админ: создатель места (у группы её владелец) раздаёт вещи и управляет сервером. Клиенту не верим:
-- право, цель, вещь и число каждого запроса проверяются здесь. Остальным отказ «Locked», его считает сторож.
local GroupService = game:GetService("GroupService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")
local TextService = game:GetService("TextService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Balance = require(Shared.Balance)
local PetData = require(Shared.PetData)
local Config = require(ReplicatedStorage:WaitForChild("LihFolkConfig")) :: any
local Net = require(ReplicatedStorage:WaitForChild("LihFolk").Net)
local LF = ServerScriptService:WaitForChild("LihFolk")
local PlayerData = require(LF.PlayerData)
local Currency = require(LF.Currency)
local Inventory = require(LF.Inventory)
local Leaderboard = require(LF.Leaderboard)
local P = require(script.Parent.Profile)
local Pets = require(script.Parent.Pets)
local Drill = require(script.Parent.Drill)
local Progress = require(script.Parent.Progress)
local Runs = require(script.Parent.Runs)
local Events = require(script.Parent.Events)
local Watch = require(script.Parent.Watch)
local Push = require(script.Parent.Push)

local T = Net.T
local items = Config.Inventory.items
local COINS = Config.Currency.currencies.Coins.max
local MAX_REBIRTHS = 100 -- больше не пропускает проверка сохранения (Save)
local DAYS = { 0, 1, 7 } -- 0: навсегда

local Admin = {
	-- Проверки подставляют сюда свои.
	owner = function(player: Player): boolean
		if game.CreatorId == 0 then
			return false
		elseif game.CreatorType == Enum.CreatorType.User then
			return player.UserId == game.CreatorId
		end
		for try = 1, 5 do -- один сбой Roblox не должен оставить владельца без панели
			local ok, info = pcall(GroupService.GetGroupInfoAsync, GroupService, game.CreatorId)
			if ok then
				return info.Owner ~= nil and info.Owner.Id == player.UserId
			end
			task.wait(try * 2)
		end
		return false
	end,
	find = function(id: number): Player?
		return Players:GetPlayerByUserId(id)
	end,
	-- Чужим людям текст показывают только через фильтр Roblox. Не ответил: объявления нет.
	filter = function(player: Player, text: string): string?
		local ok, out = pcall(function()
			return TextService:FilterStringAsync(text, player.UserId, Enum.TextFilterContext.PublicChat):GetNonChatStringForBroadcastAsync()
		end)
		return if ok then out else nil
	end,
}
local admins: { [Player]: boolean } = {}

function Admin.is(player: Player): boolean
	return admins[player] == true
end

local function whole(n: number, low: number, high: number): boolean
	return n % 1 == 0 and n >= low and n <= high
end

-- Выдача. Каждая возвращает true, если вещь есть в таблицах и число в границах, вещи вместо этого возвращают, сколько легло в сумку.
type Give = (player: Player, data: P.Data, id: string, n: number, extra: string) -> boolean | number
local GIVE: { [string]: Give } = {
	-- n: уровень, extra: окрас или «окрас:ступень».
	pet = function(player, data, id, n, extra)
		local parts = string.split(extra, ":")
		local coat, tier = parts[1], parts[2]
		if not PetData.pets[id] or not PetData.MUTATION[coat] or (tier and not PetData.TIER[tier]) or not whole(n, 1, PetData.MAX_LEVEL) then
			return false
		end
		Pets.give(player, data, id, coat, PetData.levelXp(n), tier)
		return true
	end,
	item = function(player, _, id, n)
		local def = items[id]
		if not def or not whole(n, 1, def.maxStack) then
			return false
		end
		local count = math.min(n, def.maxStack - Inventory.Count(player, id))
		if count > 0 then
			Inventory.Add(player, id, count, { force = true })
		end
		Pets.fillNests(player)
		return count
	end,
	-- Сани от пропуска не выдаются: без пропуска их всё равно не видно.
	sled = function(_, data, id)
		local sled = Balance.sleds[id]
		if not sled or sled.pass then
			return false
		end
		data.Sleds[id], data.Sled = true, id
		return true
	end,
	coins = function(player, _, _, n)
		if not whole(n, 1, COINS) then
			return false
		end
		local now = Currency.Get(player, "Coins") or 0
		return now >= COINS or Currency.Add(player, "Coins", math.min(n, COINS - now), "admin")
	end,
	speed = function(_, data, _, n)
		if not whole(n, 1, Balance.MAX_STAT) then
			return false
		end
		Progress.addSpeed(data, n)
		return true
	end,
	rebirths = function(_, data, _, n)
		if not whole(n, 1, MAX_REBIRTHS) then
			return false
		end
		data.Rebirths = math.min(MAX_REBIRTHS, data.Rebirths + n)
		return true
	end,
	-- Дорожка и мастерская: n это новый уровень, можно и понизить.
	tread = function(_, data, _, n)
		if not whole(n, 1, #Balance.treadmills) then
			return false
		end
		data.Tread = n
		return true
	end,
	up = function(_, data, id, n)
		local def = Balance.upgrades[id]
		if not def or not whole(n, 0, def.max) then
			return false
		end
		data.Up[id] = n
		return true
	end,
}

-- В заезде, на тренировке, в вылуплении и в фильме место персонажа держит клиент.
local function root(player: Player): BasePart?
	local data = P.get(player)
	if not data or not data.Intro or player:GetAttribute("Running") or Drill.busy(player) or Pets.hatching(player) then
		return nil
	end
	return player.Character and player.Character:FindFirstChild("HumanoidRootPart") :: BasePart?
end
local function move(player: Player, to: Player): Net.Result
	local a, b = root(player), root(to)
	if not a or not b then
		return Net.fail("Busy")
	end
	a.CFrame = b.CFrame * CFrame.new(5, 0, 0)
	a.AssemblyLinearVelocity = Vector3.zero
	return Net.ok()
end

type Act = (player: Player, target: Player, id: string, n: number, extra: string) -> Net.Result
local ACT: { [string]: Act } = {
	bring = function(player, target)
		return move(target, player)
	end,
	visit = function(player, target)
		return move(player, target)
	end,
	kick = function(player, target)
		if target == player then
			return Net.fail("Bad")
		end
		Watch.kick(target, "The admin asked you to leave.\nАдмин попросил тебя выйти.")
		return Net.ok()
	end,
	-- n: на сколько дней.
	ban = function(player, target, _, n)
		if target == player or not table.find(DAYS, n) then
			return Net.fail("Bad")
		end
		local text = "The admin closed the game to you.\nАдмин закрыл тебе вход."
		local ok = pcall(Watch.ban, {
			UserIds = { target.UserId }, Duration = if n == 0 then -1 else n * 86400, DisplayReason = text, PrivateReason = "admin", ExcludeAltAccounts = true, ApplyToUniverse = true,
		})
		if not ok then
			return Net.fail("Unknown")
		end
		Watch.kick(target, text)
		return Net.ok()
	end,
	-- Плашка над головой: слова и цвет «RRGGBB». Без слов снимается. Живёт в сохранении игрока.
	tag = function(player, target, text, _, color)
		local clean: string? = nil
		if text ~= "" then
			if not string.find(text, "%S") or (utf8.len(text) or 99) > 20 or not string.match(color, "^%x%x%x%x%x%x$") then
				return Net.fail("Bad")
			end
			clean = Admin.filter(player, text)
			if not clean or clean == "" then
				return Net.fail("Bad")
			end
		end
		local data = P.get(target)
		if not data then
			return Net.fail("NotReady")
		end
		data.Tag = if clean then { Text = clean, Color = color } else nil
		P.changed(target)
		return Net.ok()
	end,
	yeti = function(player)
		Events.wake(player.DisplayName)
		return Net.ok()
	end,
	track = function(player)
		Runs.reroll(player.DisplayName)
		return Net.ok()
	end,
	say = function(player, _, text)
		local clean = if string.find(text, "%S") then Admin.filter(player, text) else nil
		if not clean or clean == "" then
			return Net.fail("Bad")
		end
		Push("Announce"):FireAll({ kind = "say", name = player.DisplayName, text = clean })
		return Net.ok()
	end,
}

-- Метку видят все, и опоздавшие тоже: клиенты читают атрибут. Прав он не даёт.
function Admin.enter(player: Player)
	if Admin.owner(player) then
		admins[player] = true
		player:SetAttribute("Admin", true)
		local profile = PlayerData.WaitForProfile(player, 60)
		if profile then
			Watch.forget(player, profile) -- что успел набрать раньше, уходит из общих таблиц
		end
	end
end

function Admin.Init()
	local kinds = {}
	for _, list in { GIVE, ACT } :: { any } do
		for kind in list do
			table.insert(kinds, kind)
		end
	end
	Net.Handle("Admin", {
		rate = { burst = 12, perSecond = 5 },
		-- что сделать, с кем (UserId), вещь или текст, число, окрас
		args = { T.oneOf(kinds), T.integer(-1e6, 1e14), T.string(240), T.number(0, 1e15), T.string(24) },
		handler = function(player: Player, kind: string, id: number, what: string, n: number, extra: string)
			if not Admin.is(player) then
				return Net.fail("Locked")
			end
			local target = Admin.find(id)
			if not target then
				return Net.fail("Gone")
			end
			if ACT[kind] then
				return ACT[kind](player, target, what, n, extra)
			end
			local data = P.get(target)
			if not data then
				return Net.fail("NotReady")
			end
			local got = GIVE[kind](target, data, what, n, extra)
			if not got or got == 0 then
				return Net.fail(if got then "BagFull" else "Bad")
			end
			P.changed(target)
			Push("Announce"):Fire(target, { kind = "gift", what = kind, id = what, n = if type(got) == "number" then got else n, m = extra })
			return Net.ok()
		end,
	})

	local add = Leaderboard.Add
	Leaderboard.Add = function(player: Player, board: string, amount: number)
		if not Admin.is(player) then
			add(player, board, amount)
		end
	end
	Players.PlayerAdded:Connect(Admin.enter)
	for _, player in Players:GetPlayers() do
		task.spawn(Admin.enter, player)
	end
	Players.PlayerRemoving:Connect(function(player: Player)
		admins[player] = nil
	end)
end

return Admin
