--!strict
-- Админ: создатель места (у группы её владелец) раздаёт вещи и управляет сервером. Клиенту не верим:
-- право, цель, вещь и число каждого запроса проверяются здесь. Остальным отказ «Locked», его считает сторож.
local DataStoreService = game:GetService("DataStoreService")
local GroupService = game:GetService("GroupService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local ServerScriptService = game:GetService("ServerScriptService")
local TextService = game:GetService("TextService")
local UserService = game:GetService("UserService")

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
local Reset = require(script.Parent.Reset)
local Tops = require(script.Parent.Tops)
local Trial = require(script.Parent.Trial)
local Push = require(script.Parent.Push)

local T = Net.T
local items = Config.Inventory.items
local COINS = Config.Currency.currencies.Coins.max
local MAX_REBIRTHS = 100 -- больше не пропускает проверка сохранения (Save)
local DAYS = { 0, 1, 7 } -- 0: навсегда
local COPIES = 3 -- столько последних копий перед полным сбросом хранится у игрока
local LIVE = RunService:IsRunning() and not RunService:IsStudio()

type Copy = { At: number, Data: { [string]: any } } -- когда снята и разделы сохранения
local memory: { [string]: any } = {} -- вне живого сервера настоящие копии не трогаем
local function shelf(): DataStore
	return DataStoreService:GetDataStore("AdminCopies_1")
end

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
	-- Копии сохранений перед сбросом. Проверки подставляют свою память.
	read = function(id: number): (boolean, any)
		return pcall(function(): any
			return if LIVE then (shelf():GetAsync(tostring(id))) else memory[tostring(id)]
		end)
	end,
	write = function(id: number, change: (any) -> any): boolean
		return (pcall(function()
			local key = tostring(id)
			if LIVE then
				shelf():UpdateAsync(key, function(was: any): (any, any)
					return change(was), { id }
				end)
			else
				memory[key] = change(memory[key])
			end
		end))
	end,
}
local admins: { [Player]: boolean } = {}
-- Что сделать с сохранением, когда игрок выйдет. Сброс и возврат идут последним шагом перед записью: недоеханный заезд ничего в новое сохранение не впишет.
local leaving: { [Player]: (all: { [string]: any }) -> () } = {}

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

-- Едет, тренирует или вылупляет: сцену у него ведёт клиент, и питомца из неё не вынуть.
function Admin.busy(target: Player): boolean
	return target:GetAttribute("Running") == true or Drill.busy(target) or Pets.hatching(target)
end
-- В заезде, на тренировке, в вылуплении и в фильме место персонажа держит клиент.
local function root(player: Player): BasePart?
	local data = P.get(player)
	if not data or not data.Intro or Admin.busy(player) then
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

-- Журнал сервера, как у сторожа: только номера, без имён.
local function log(player: Player, target: Player | number, text: string)
	Watch.log(`[Admin] {player.UserId} -> {if type(target) == "number" then target else target.UserId}: {text}`)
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
	-- Для полок «Питомцы» и «Отнять»: что у игрока есть. Считает панель теми же формулами (Balance.gift).
	look = function(_, target)
		local data = P.get(target)
		if not data then
			return Net.fail("NotReady")
		end
		return Net.ok({
			pets = data.Pets, team = data.Team, slots = P.teamSlots(target, data), rate = P.rate(target, data), index = data.Index,
			speed = data.Speed, coins = Currency.Get(target, "Coins") or 0, rebirths = data.Rebirths, off = Tops.off(target.UserId),
		})
	end,
	-- id: что сбросить (Reset.PARTS). Полный сброс сначала кладёт копию и без неё не начинается. «novice»: админ сам проходит игру новичком (Trial).
	reset = function(player, target, part)
		local data, profile = P.get(target)
		if not data then
			return Net.fail("NotReady")
		elseif leaving[target] or not (table.find(Reset.PARTS, part) or part == "novice" and target == player and not Trial.on(player)) then
			return Net.fail(if leaving[target] then "Busy" else "Bad")
		elseif part ~= "all" and part ~= "novice" and Admin.busy(target) then
			return Net.fail("Busy")
		end
		if part == "all" or part == "novice" then
			leaving[target] = function() end -- второе нажатие, пока копия пишется, получит Busy
			local copy: Copy = { At = os.time(), Data = PlayerData.deepCopy(profile.Data) }
			local ok = Admin.write(target.UserId, function(was: any): any
				local list = if type(was) == "table" then was else {}
				table.insert(list, 1, copy)
				list[COPIES + 1] = nil
				return list
			end)
			if not ok or not P.get(target) then -- вышел, пока писали: его сохранение уже закрыто и осталось прежним
				leaving[target] = nil
				return Net.fail(if ok then "Gone" else "Unknown")
			end
			if part == "novice" then
				leaving[target] = Trial.start
				log(player, target, "проходит игру новичком")
				Watch.kick(target, "Join again: you start as a new player. Your own game is safe.\nTo get it back, leave and join once more.\n\nЗайди снова: начнёшь как новичок. Твоя игра цела.\nЧтобы вернуть её, выйди и зайди ещё раз.")
				return Net.ok()
			end
			leaving[target] = Reset.wipe
			log(player, target, "сброс всего")
			Watch.kick(target, "The admin restarted your progress. Join again to play.\nАдмин начал твою игру заново. Зайди ещё раз.")
			return Net.ok()
		end
		if part == "speed" then
			data.Speed = 0
		elseif part == "coins" then
			Currency.Set(target, "Coins", 0, "admin")
		elseif part == "rebirths" then
			data.Rebirths = 0
			P.equipBest(target, data) -- мест в упряжке стало меньше
			Watch.forget(target, profile, "Rebirths")
		else
			Reset.pets(data)
			P.starter(target, data)
		end
		P.changed(target)
		log(player, target, `сброс {part}`)
		return Net.ok()
	end,
	-- Копии для возврата: когда снята и что в ней было.
	copies = function(_, target)
		local ok, list = Admin.read(target.UserId)
		if not ok then
			return Net.fail("Unknown")
		end
		local out = {}
		for i, copy in if type(list) == "table" then list :: { Copy } else {} do
			local was, pets = copy.Data.Game, 0
			for _ in was.Pets do
				pets += 1
			end
			out[i] = { at = copy.At, best = was.Best, rebirths = was.Rebirths, pets = pets }
		end
		return Net.ok(out)
	end,
	-- n: время копии. Сама копия остаётся: не понравилось или запись не прошла, можно вернуть ещё раз.
	back = function(player, target, _, n)
		if not P.get(target) then
			return Net.fail("NotReady")
		elseif leaving[target] then
			return Net.fail("Busy")
		end
		local ok, list = Admin.read(target.UserId)
		if not ok then
			return Net.fail("Unknown")
		end
		for _, copy in if type(list) == "table" then list :: { Copy } else {} do
			if copy.At == n and not leaving[target] then
				local data = PlayerData.deepCopy(copy.Data)
				leaving[target] = function(all)
					Reset.back(all, data)
				end
				log(player, target, `возврат копии {n}`)
				Watch.kick(target, "The admin restored your progress. Join again to play.\nАдмин вернул твой прогресс. Зайди ещё раз.")
				return Net.ok()
			end
		end
		return Net.fail("Bad")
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

-- Имена тех, кто не в игре. Не ответил Roblox: вместо имени номер.
function Admin.names(ids: { number }): { { userId: number, name: string } }
	local known: { [number]: string } = {}
	for first = 1, #ids, 100 do
		local ok, infos = pcall(UserService.GetUserInfosByUserIdsAsync, UserService, table.move(ids, first, math.min(#ids, first + 99), 1, {}))
		for _, info in if ok then infos else {} do
			known[info.Id] = info.DisplayName
		end
	end
	local out = {}
	for i, id in ids do
		out[i] = { userId = id, name = known[id] or `#{id}` }
	end
	return out
end

-- Метку видят все, и опоздавшие тоже: клиенты читают атрибут. Прав он не даёт.
function Admin.enter(player: Player)
	if Admin.owner(player) then
		admins[player] = true
		local profile = PlayerData.WaitForProfile(player, 60)
		-- Проходит игру новичком: ни метки, ни кнопок, ни плашки о входе.
		if not profile or not profile.Data.Trial then
			player:SetAttribute("Admin", true)
		end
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

	-- Забрать питомцев. Кого у игрока уже нет, тот пропущен. Последнего тоже можно: без питомца игрок не останется (P.starter).
	Net.Handle("Admin.Take", {
		rate = { burst = 6, perSecond = 3 },
		args = { T.integer(-1e6, 1e14), T.array(T.guid, Balance.PET_CAP_PASS) },
		handler = function(player: Player, id: number, uids: { string })
			if not Admin.is(player) then
				return Net.fail("Locked")
			end
			local target = Admin.find(id)
			local data = target and P.get(target)
			if not target or not data then
				return Net.fail(if target then "NotReady" else "Gone")
			elseif Admin.busy(target) then
				return Net.fail("Busy")
			end
			local took: { string } = {}
			for _, uid in uids do
				local pet = data.Pets[uid]
				if pet then
					data.Pets[uid] = nil
					table.insert(took, `{pet.s}:{pet.m}:{PetData.level(pet.x)}` .. (if pet.g then ":" .. pet.g else ""))
				end
			end
			if #took == 0 then
				return Net.fail("NotFound")
			end
			Reset.crew(data)
			P.starter(target, data)
			P.changed(target)
			log(player, target, `забраны {table.concat(took, ", ")}`)
			return Net.ok({ count = #took })
		end,
	})
	-- Убрать из таблиц рекордов навсегда или вернуть, и того, кто не в игре. id 0: только список убранных.
	Net.Handle("Admin.Top", {
		rate = { burst = 6, perSecond = 2 },
		args = { T.integer(0, 1e14), T.boolean },
		handler = function(player: Player, id: number, off: boolean)
			if not Admin.is(player) then
				return Net.fail("Locked")
			end
			if id > 0 then
				if not Tops.set(id, off) then
					return Net.fail("Unknown")
				end
				log(player, id, if off then "убран из топа" else "возвращён в топ")
			end
			return Net.ok(Admin.names(Tops.list()))
		end,
	})
	PlayerData.Releasing:Connect(function(player: Player, profile: any)
		local change = leaving[player]
		leaving[player] = nil
		if change then
			change(profile.Data)
			if change == Reset.wipe then
				Watch.forget(player, profile)
			end
		end
	end)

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
