--!strict
-- Сторож: очки подозрения, приманки, общий лимит запросов, персонажи, выход и бан.
-- Награды считает сервер, и читер их здесь не получит, даже если знает весь этот файл: репозиторий открыт. Здесь только последствия.
local DataStoreService = game:GetService("DataStoreService")
local HttpService = game:GetService("HttpService")
local PhysicsService = game:GetService("PhysicsService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local ServerScriptService = game:GetService("ServerScriptService")
local ServerStorage = game:GetService("ServerStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Balance = require(Shared.Balance)
local Zones = require(Shared.Zones)
local Lesson = require(Shared.Lesson)
local Plots = require(Shared.Plots)
local Config = require(ReplicatedStorage:WaitForChild("LihFolkConfig")) :: any
local Secrets = require(ServerStorage:WaitForChild("LihFolkSecrets")) :: any
local Net = require(ReplicatedStorage:WaitForChild("LihFolk").Net)
local RateLimit = require(ReplicatedStorage.LihFolk.RateLimit)
local LF = ServerScriptService:WaitForChild("LihFolk")
local PlayerData = require(LF.PlayerData)
local Leaderboard = require(LF.Leaderboard)
local Save = require(script.Parent.Save)

-- Studio и облачные проверки: бан только пишется в журнал.
local LIVE = RunService:IsRunning() and not RunService:IsStudio()

-- Проверки подставляют сюда свои часы и смотрят, что было вызвано.
local Watch = {
	now = os.clock,
	log = warn :: (string) -> (),
	kick = function(player: Player, text: string)
		player:Kick(text)
	end,
	ban = function(config: any)
		if LIVE then
			Players:BanAsync(config)
		end
	end,
	-- Выход не сразу: иначе видно, какой именно запрос его вызвал.
	delay = function(): number
		return math.random(5, 40)
	end,
}

type Rule = { kind: string, weight: number, cap: number, fade: number } -- очков за сигнал, больше cap правило не даёт, fade очков уходит за минуту
local RULES: { [string]: Rule } = {
	-- Верные: настоящая игра такого не шлёт никогда. Одного хватает.
	trap = { kind = "certain", weight = 15, cap = 15, fade = 1 }, -- вызвана приманка
	garbage = { kind = "certain", weight = 15, cap = 15, fade = 1 }, -- невозможные типы подряд в разных запросах
	revive = { kind = "certain", weight = 15, cap = 15, fade = 1 }, -- спасение в ленте, которого сервер не выдавал
	-- Запросы. spam ниже PART: частые нажатия и плохая сеть сами по себе ничего не значат.
	types = { kind = "requests", weight = 0.5, cap = 10, fade = 1 },
	spam = { kind = "requests", weight = 0.1, cap = 4, fade = 2 },
	-- Лента заезда (Runs.Suspect).
	bad = { kind = "run", weight = 5, cap = 10, fade = 0.5 },
	fast = { kind = "run", weight = 5, cap = 10, fade = 0.5 },
	rate = { kind = "run", weight = 5, cap = 10, fade = 0.5 },
	gift = { kind = "run", weight = 1, cap = 2, fade = 0.5 },
	drift = { kind = "run", weight = 1, cap = 2, fade = 0.5 }, -- разный процессор считает синусы чуть по-разному
	late = { kind = "notice", weight = 1, cap = 1, fade = 1 }, -- отдельный вид с потолком в одно очко: виден в журнале, но ничего не решает
	-- Экономика.
	pass = { kind = "economy", weight = 5, cap = 10, fade = 0.1 }, -- пропуск объявлен купленным, а Roblox покупки не видит
	refused = { kind = "economy", weight = 0.1, cap = 4, fade = 2 }, -- просит то, чего кнопки не предлагают
	-- Персонаж: возвращаем в лагерь, это только пометка.
	place = { kind = "movement", weight = 1, cap = 6, fade = 1 },
}
-- Меньше ровных 15 и 5: между сигналами проходит время, очки успевают чуть уйти, и три сигнала по 5 до пятнадцати не дотягивали.
local FULL = 13.5 -- столько очков вместе...
local PART = 4.5 -- ...и хотя бы столько в двух видах
local ODD, ODD_NAMES = 20, 8 -- невозможных типов за минуту и в скольких разных запросах. Ошибка нашего клиента сидит в одном-двух
local QUIET = 30 -- строка в журнал о том же правиле не чаще
local BANS = { 86400, 7 * 86400, -1 } -- второй раз сутки, третий неделя, дальше навсегда
local REFUSED = { NotOwned = true, AlreadyClaimed = true, Locked = true, Unavailable = true }
-- Приманки: таких запросов в клиенте нет и быть не должно.
Watch.TRAPS = { "Coins.Add", "Pets.Give", "Speed.Set", "Admin.Run" }

type Row = {
	marks: { [string]: { score: number, at: number } }, said: { [string]: number },
	odd: { since: number, count: number, names: { [string]: boolean }, kinds: number }, done: boolean,
}
local rows: { [Player]: Row } = {}
local function rowOf(player: Player): Row
	local row = rows[player]
	if not row then
		row = { marks = {}, said = {}, odd = { since = -math.huge, count = 0, names = {}, kinds = 0 }, done = false }
		rows[player] = row
	end
	return row
end

-- Сумма очков и в скольких видах набрано всерьёз.
function Watch.level(player: Player): (number, number)
	local now, sum = Watch.now(), 0
	local kinds: { [string]: number } = {}
	for name, mark in rowOf(player).marks do
		local rule = RULES[name]
		mark.score = math.max(0, mark.score - (now - mark.at) / 60 * rule.fade)
		mark.at = now
		sum += mark.score
		kinds[rule.kind] = (kinds[rule.kind] or 0) + mark.score
	end
	local full = 0
	for _, score in kinds do
		full += if score >= PART then 1 else 0
	end
	return sum, full
end

-- Имени игрока в журнале нет, только номер.
local function journal(player: Player, name: string, text: string, every: number)
	local said, now = rowOf(player).said, Watch.now()
	if now - (said[name] or -math.huge) >= every then
		said[name] = now
		local ok, ping = pcall(player.GetNetworkPing, player)
		Watch.log(`[Watch] {player.UserId} {name}: {text}, сеть {if ok then math.floor(ping * 1000) else "?"} мс, версия {game.PlaceVersion}`)
	end
end

-- Отмеченный игрок не пишется в таблицы рекордов (Main.server) и уходит из тех, где уже есть.
function Watch.marked(profile: any): boolean
	return profile.Data.Watch.Strikes > 0
end
-- only: одна таблица, без него все.
function Watch.forget(player: Player, profile: any, only: string?)
	if not only then
		profile.Data.Leaderboards.Values = {}
	end
	for name, board in Config.Leaderboard.boards do
		if only and name ~= only then
			continue
		end
		task.spawn(function()
			local ok, err = pcall(function()
				if LIVE then
					DataStoreService:GetOrderedDataStore(Leaderboard.storeNameFor(board, os.time())):RemoveAsync(tostring(player.UserId))
				end
			end)
			if not ok then
				Watch.log(`[Watch] {player.UserId} остался в таблице: {err}`)
			end
		end)
	end
end

-- Первый раз выход, дальше бан. Счёт ложится в сохранение сразу: выйти раньше нас не поможет.
local function act(player: Player, name: string)
	local row = rowOf(player)
	if row.done or not Secrets.Watch.punish then
		return
	end
	row.done = true
	task.spawn(function()
		local case = string.upper(string.sub(HttpService:GenerateGUID(false), 1, 8))
		local profile = PlayerData.WaitForProfile(player, 30)
		local strikes = 1
		if profile then
			local mark = profile.Data.Watch
			mark.Strikes += 1
			mark.Case, mark.Rule, mark.At = case, name, os.time()
			PlayerData.MarkDirty(profile)
			Watch.forget(player, profile)
			strikes = mark.Strikes
		end
		-- Навсегда только по верному сигналу.
		local most = if RULES[name].kind == "certain" then #BANS else #BANS - 1
		local seconds = BANS[math.min(strikes - 1, most)]
		Watch.log(`[Watch] {player.UserId} случай {case}: {name}, раз {strikes}, {if seconds then `бан {seconds} с` else "выход"}`)
		task.wait(Watch.delay())
		local text = `Removed for unfair play. Case {case}.\nУдаление за нечестную игру. Случай {case}.`
		if seconds then
			for attempt = 1, 3 do
				local ok, err = pcall(Watch.ban, {
					UserIds = { player.UserId }, Duration = seconds, DisplayReason = text,
					PrivateReason = `case={case} rule={name} strike={strikes} version={game.PlaceVersion}`,
					ExcludeAltAccounts = true, ApplyToUniverse = true,
				})
				if ok then
					break
				end
				Watch.log(`[Watch] {player.UserId} бан не прошёл: {err}`)
				task.wait(2 ^ attempt)
			end
		end
		Watch.kick(player, text)
	end)
end

function Watch.report(player: Player, name: string, detail: string?)
	local rule = RULES[name]
	if not rule then
		return Watch.log(`[Watch] нет правила {name}`)
	end
	Watch.level(player) -- старые очки сначала затухают
	local marks = rowOf(player).marks
	local score = if marks[name] then marks[name].score else 0
	local mark = { score = math.min(rule.cap, score + rule.weight), at = Watch.now() }
	marks[name] = mark
	local sum, full = Watch.level(player)
	if mark.score >= 1 then -- одно лишнее нажатие честного игрока в журнал не идёт
		journal(player, name, `{detail or ""}, очков {math.floor(sum * 10) / 10}`, QUIET)
	end
	if rule.kind == "certain" or sum >= FULL and full >= 2 then
		act(player, name)
	end
end

-- Обход всех игроков: ошибка на одном не останавливает остальных.
function Watch.safe(player: Player, run: (Player, ...any) -> (), ...: any)
	local ok, err = pcall(run, player, ...)
	if not ok then
		journal(player, "ошибка", tostring(err), 60)
	end
end

local function onViolation(player: Player, name: string, code: string, detail: string?)
	if name == "Codes.Redeem" then
		return -- длинный текст в поле кода может вставить кто угодно
	elseif code == "TooFast" then
		-- Сам отказ дешёвый, а счёт очков нет: на поток в тысячи запросов хватит десяти раз в секунду.
		local mark = rowOf(player).marks.spam
		if not mark or Watch.now() - mark.at >= 0.1 then
			Watch.report(player, "spam", name)
		end
		return
	elseif table.find(Watch.TRAPS, name) then
		return Watch.report(player, "trap", name)
	end
	Watch.report(player, "types", `{name} {detail or ""}`)
	local row, now = rowOf(player), Watch.now()
	if now - row.odd.since > 60 then
		row.odd = { since = now, count = 0, names = {}, kinds = 0 }
	end
	local odd = row.odd
	odd.count += 1
	if not odd.names[name] then
		odd.names[name] = true
		odd.kinds += 1
	end
	if odd.count >= ODD and odd.kinds >= ODD_NAMES then
		Watch.report(player, "garbage", `{odd.count} за минуту в {odd.kinds} запросах`)
	end
end

---------------------------------------------------------------------------
-- Персонажи
---------------------------------------------------------------------------
-- Игроки проходят друг сквозь друга: каждый сам считает физику своего персонажа, и разогнанный телом швырял бы соседей.
function Watch.dress(char: Instance)
	local function put(part: Instance)
		if part:IsA("BasePart") then
			part.CollisionGroup = "Players"
		end
	end
	char.DescendantAdded:Connect(put)
	for _, part in char:GetDescendants() do
		put(part)
	end
end

-- wrong: место или скорость, которых не бывает. away: провалился под карту или улетел в небо; в заезде персонажа по трассе везёт клиент.
-- В фильме персонаж ждёт под полом на -60, на крыши залезать можно.
function Watch.place(at: Vector3, speed: Vector3, running: boolean): string?
	if not (at.Magnitude < 1e6 and speed.Magnitude < 5000) then -- с NaN любое сравнение ложно
		return "wrong"
	end
	return if not running and (at.Y < -200 or at.Y > 400) then "away" else nil
end

function Watch.patrol(player: Player)
	local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart") :: BasePart?
	if not root then
		return
	end
	local at, speed = root.Position, root.AssemblyLinearVelocity
	local why = Watch.place(at, speed, player:GetAttribute("Running") == true)
	if why then
		local plot = player:GetAttribute("Plot") :: number?
		root.CFrame = if plot then Plots.spawn(plot) else CFrame.new(0, 4, 120)
		root.AssemblyLinearVelocity, root.AssemblyAngularVelocity = Vector3.zero, Vector3.zero
		if why == "wrong" then
			Watch.report(player, "place", `место {at}, скорость {speed}`)
		end
	end
end

---------------------------------------------------------------------------
-- Загрузка
---------------------------------------------------------------------------
function Watch.loaded(player: Player, profile: any)
	local fixed = Save.check(profile.Data)
	if #fixed > 0 then
		Watch.log(`[Watch] {player.UserId} сохранение исправлено: {table.concat(fixed, ", ")}`)
		PlayerData.MarkDirty(profile)
	end
	-- Кто прошёл урок до появления метки gift, подарок уже получил. Делается до первого запроса, пока l_mush не снять.
	if profile.Data.Game.Settings.l_mush then
		profile.Data.Game.Settings.gift = true
	end
	local mark, data = profile.Data.Watch, profile.Data.Game
	-- Вторым шагом «Пути каюра» встала тренировка. Кто был дальше первого, сдвигается на один: иначе цели, уже взятые, наградили бы ещё раз.
	if not mark.Steps then
		mark.Steps = true
		data.Journey.Step += if data.Journey.Step > 1 then 1 else 0
		PlayerData.MarkDirty(profile)
	end
	if not mark.Pace then
		mark.Pace = true
		data.Speed = Zones.lifted(data.Speed)
		PlayerData.MarkDirty(profile)
	end
	-- 25.12.2026 миры стали длиннее. Рекорд один раз переводится: та же доля того же мира.
	if not mark.Long then
		mark.Long = true
		data.Best = Zones.moved(data.Best)
		PlayerData.MarkDirty(profile)
	end
	-- До 23.12.2026 расстояние присылал клиент. Старый рекорд один раз срезается до того, что возможно с этими санями;
	-- перерождение обнуляет «Скорость», поэтому после него предел берётся для самой большой.
	if not mark.Fair then
		mark.Fair = true
		local stats = Balance.runStats(if data.Rebirths > 0 then Balance.MAX_STAT else data.Speed, data.Up, Balance.bestSled(data.Sleds))
		data.Best = math.min(data.Best, math.floor((Balance.maxDistance(stats, 900, 5))))
	end
	-- Уроки препятствий появились 26.12.2026. Кто уже проехал мир, его препятствия знает.
	if not mark.Taught then
		mark.Taught = true
		data.Learned = Lesson.passed(data.Best)
		PlayerData.MarkDirty(profile)
	end
end

-- Зовётся сразу после PlayerData.Configure: проверка сохранения должна подключиться раньше всех, а общий лимит обернуть все запросы.
function Watch.Init()
	PlayerData.RegisterSlice("Watch", function()
		return { Strikes = 0, Fair = false, Claimed = {} } -- Claimed: пропуска, о покупке которых пришёл сигнал, а подтверждения ещё нет (Store)
	end)
	PlayerData.Loaded:Connect(Watch.loaded)
	Net.Violation:Connect(onViolation)
	for _, name in Watch.TRAPS do
		Net.Handle(name, {
			rate = { burst = 3, perSecond = 1 },
			args = table.create(10, function(): boolean
				return true
			end),
			handler = function(player: Player)
				Watch.report(player, "trap", name)
				return Net.ok()
			end,
		})
	end

	-- Общий лимит на все запросы игрока. Рукой столько не нажать, ленту заезда (Net.Listen) он не трогает.
	local handle = Net.Handle
	local budget = RateLimit.new(40, 20, function(): number
		return Watch.now()
	end)
	Net.Handle = function(name: string, spec: Net.HandleSpec)
		local wrapped = table.clone(spec)
		wrapped.handler = function(player: Player, ...: any): Net.Result
			if not budget:Allow(player) then
				Watch.report(player, "spam", "общий лимит")
				return Net.fail("TooFast")
			end
			local result = spec.handler(player, ...)
			if type(result) == "table" and REFUSED[result.code] then
				Watch.report(player, "refused", `{name} {result.code}`)
			end
			return result
		end
		handle(name, wrapped)
	end

	local add = Leaderboard.Add
	Leaderboard.Add = function(player: Player, board: string, amount: number)
		local profile = PlayerData.Get(player)
		if profile and not Watch.marked(profile) then
			add(player, board, amount)
		end
	end

	PhysicsService:RegisterCollisionGroup("Players")
	PhysicsService:CollisionGroupSetCollidable("Players", "Players", false)
	local function enter(player: Player)
		player.CharacterAdded:Connect(Watch.dress)
		if player.Character then
			Watch.dress(player.Character)
		end
	end
	Players.PlayerAdded:Connect(enter)
	for _, player in Players:GetPlayers() do
		enter(player)
	end
	Players.PlayerRemoving:Connect(function(player: Player)
		rows[player] = nil
	end)
	task.spawn(function()
		while true do
			task.wait(1)
			for _, player in Players:GetPlayers() do
				Watch.safe(player, Watch.patrol)
			end
		end
	end)
end

return Watch
