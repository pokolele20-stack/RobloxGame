-- Каждая кнопка на живой логике. Код места берётся из самого места, и сервер, и клиент исполняются целиком, начиная с Main.
-- Подменены только службы, которых в облаке нет: игроки, ввод, магазин, хранилище, кадр экрана. Провод между клиентом и сервером настоящий по правилам:
-- задержка, копия таблиц через BindableFunction, проверка аргументов и частоты в самой Net.
-- Запускать через buttons.sh: сценарий длиннее пяти минут, которые даёт облако, поэтому идёт тремя частями.
local HALF = 1
local Real = game
local RS, SSS, SP = game:GetService("ReplicatedStorage"), game:GetService("ServerScriptService"), game:GetService("StarterPlayer")
local WS, Http, Logs, SoundService = game:GetService("Workspace"), game:GetService("HttpService"), game:GetService("LogService"), game:GetService("SoundService")
local LAG = 0.04 -- задержка сети в одну сторону, секунд

local log, fails, began = {}, 0, os.clock()
local function note(text)
	table.insert(log, string.format("%5.1f  %s", os.clock() - began, text))
end
local function check(name, ok, extra)
	if not ok then
		fails += 1
	end
	note((if ok then "ok   " else "FAIL ") .. name .. (if extra ~= nil and not ok then " — " .. tostring(extra) else ""))
	return ok
end
local seenError = {}
Logs.MessageOut:Connect(function(text, kind)
	-- Рывки ×50 и ×100 для тренировки вдвоём в магазине ещё не заведены, и сервер об этом честно пишет.
	if (kind == Enum.MessageType.MessageError or kind == Enum.MessageType.MessageWarning) and not seenError[text] and not string.find(text, "Pull%d+ has id 0") and not string.find(text, "DomePack has id 0") then
		seenError[text] = true
		check("консоль чистая", false, string.sub(text, 1, 400))
	end
end)

---------------------------------------------------------------------------
-- Подмены
---------------------------------------------------------------------------
local function signal()
	local s = { list = {} }
	function s.Connect(_, fn)
		local c = { Connected = true, fn = fn }
		function c.Disconnect()
			c.Connected = false
			local at = table.find(s.list, c)
			if at then
				table.remove(s.list, at)
			end
		end
		table.insert(s.list, c)
		return c
	end
	function s.Wait()
		local thread, c = coroutine.running(), nil
		c = s:Connect(function(...)
			c:Disconnect()
			task.spawn(thread, ...)
		end)
		return coroutine.yield()
	end
	function s.Fire(_, ...)
		for _, c in table.clone(s.list) do
			if c.Connected then
				task.spawn(c.fn, ...)
			end
		end
	end
	return s
end
-- Настоящая копия значений между скриптами: у таблицы со смешанными или дырявыми ключами часть пропадёт, как и в RemoteFunction.
local pipe = Instance.new("BindableFunction")
pipe.OnInvoke = function(...)
	return ...
end
local function wire(...)
	return pipe:Invoke(...)
end

local here = {} -- кто сейчас на сервере
local Players = { PlayerAdded = signal(), PlayerRemoving = signal(), MaxPlayers = 8 }
function Players.GetPlayers()
	return table.clone(here)
end
function Players.GetPlayerByUserId(_, id)
	for _, p in here do
		if p.UserId == id then
			return p
		end
	end
	return nil
end
local LOOK = Instance.new("HumanoidDescription")
local function newPlayer(name, id)
	local attrs = Instance.new("Folder")
	local gui = Instance.new("Folder")
	gui.Name = "PlayerGui"
	gui.Parent = attrs
	local p = { Name = name, DisplayName = name, UserId = id, LocaleId = "en-us", CharacterAdded = signal(), CameraMinZoomDistance = 4, CameraMaxZoomDistance = 60, gui = gui, attrs = attrs, heard = {} }
	for _, method in { "GetAttribute", "SetAttribute", "GetAttributeChangedSignal", "WaitForChild", "FindFirstChild" } do
		p[method] = function(_, ...)
			return (attrs :: any)[method](attrs, ...)
		end
	end
	function p.IsA(_, class)
		return class == "Player" or class == "Instance"
	end
	function p.HasAppearanceLoaded()
		return true
	end
	function p.IsFriendsWithAsync()
		return false
	end
	function p.Kick(_, why)
		check("игрока не выгнало", false, why)
	end
	local char = Real:GetService("Players"):CreateHumanoidModelFromDescription(LOOK, Enum.HumanoidRigType.R15)
	char.Name = name
	char.Parent = WS
	p.Character = char
	return p
end

-- Хранилище в памяти: живые сохранения игроков проверка не трогает.
local stores = {}
local Store = {}
function Store.GetRequestBudgetForRequestType()
	return 100
end
local function openStore(name)
	assert(type(name) == "string" and #name > 0 and #name <= 50, "имя хранилища")
	stores[name] = stores[name] or {}
	local rows = stores[name]
	local s = {}
	function s.UpdateAsync(_, key, fn)
		assert(type(key) == "string" and #key <= 50, "ключ хранилища")
		task.wait(LAG)
		local new = fn(if rows[key] then Http:JSONDecode(rows[key]).v else nil, nil)
		if new ~= nil then
			rows[key] = Http:JSONEncode({ v = new })
		end
		return new
	end
	function s.GetAsync(_, key)
		task.wait(LAG)
		return if rows[key] then Http:JSONDecode(rows[key]).v else nil
	end
	function s.SetAsync(_, key, value)
		rows[key] = Http:JSONEncode({ v = value })
	end
	function s.GetSortedAsync(_, up, size)
		local page = {}
		for key, text in rows do
			table.insert(page, { key = key, value = Http:JSONDecode(text).v })
		end
		table.sort(page, function(a, b)
			return if up then a.value < b.value else a.value > b.value
		end)
		return {
			GetCurrentPage = function()
				return table.move(page, 1, math.min(#page, size), 1, {})
			end,
		}
	end
	return s
end
function Store.GetDataStore(_, name)
	return openStore(name)
end
function Store.GetOrderedDataStore(_, name)
	return openStore(name)
end

-- Магазин Roblox: окно покупки одно, номер товара сверяется с настоящим каталогом.
local market = { PromptProductPurchaseFinished = signal(), PromptGamePassPurchaseFinished = signal() } :: any
local dialog, passes, verdict = nil, {}, nil
local paper -- последний чек: его можно прислать ещё раз
local catalog = {}
local function lookUp(id, kind)
	assert(type(id) == "number" and id > 0 and id % 1 == 0, "номер товара: " .. tostring(id))
	catalog[id] = catalog[id] or Real:GetService("MarketplaceService"):GetProductInfoAsync(id, kind)
	return catalog[id]
end
function market.GetProductInfoAsync(_, id, kind)
	return lookUp(id, kind)
end
function market.UserOwnsGamePassAsync(_, userId, id)
	assert(type(userId) == "number")
	return passes[id] == true
end
local function prompt(player, id, kind)
	assert(table.find(here, player), "покупку предлагают тому, кого нет")
	if not dialog then
		dialog = { player = player, id = id, name = lookUp(id, kind).Name, pass = kind == Enum.InfoType.GamePass }
	end
end
function market.PromptProductPurchase(_, player, id)
	prompt(player, id, Enum.InfoType.Product)
end
function market.PromptGamePassPurchase(_, player, id)
	prompt(player, id, Enum.InfoType.GamePass)
end
-- Игрок отвечает окну покупки. late: деньги дошли до сервера уже после того, как окно закрылось.
local function pay(yes, late)
	local d = dialog
	dialog, verdict = nil, nil
	if not d then
		return false
	end
	if d.pass then
		passes[d.id] = passes[d.id] or yes
		market.PromptGamePassPurchaseFinished:Fire(d.player, d.id, yes)
		return true
	end
	local function receipt()
		paper = { PlayerId = d.player.UserId, ProductId = d.id, PurchaseId = Http:GenerateGUID(false), CurrencySpent = 1, PlaceIdWherePurchased = 1 }
		verdict = market.ProcessReceipt(paper)
	end
	if yes and not late then
		receipt()
	end
	market.PromptProductPurchaseFinished:Fire(d.player.UserId, d.id, yes)
	if yes and late then
		task.wait(0.4)
		receipt()
	end
	return true
end

local policy = { ArePaidRandomItemsRestricted = false, IsPaidItemTradingAllowed = true }

---------------------------------------------------------------------------
-- Загрузчик: исходник модуля из места плюс одна строка с подменами
---------------------------------------------------------------------------
local desk = {}
_G.Buttons = desk
local remotes = { list = {} } -- папка каналов
local function newRemote(class)
	local r = { ClassName = class, queue = {}, OnServerEvent = signal(), sent = 0, came = 0 } :: any
	function r.IsA(_, what)
		return what == class
	end
	function r.Destroy() end
	r.OnClientEvent = {
		Connect = function(_, fn)
			r.client = r.client or signal()
			local c = r.client:Connect(fn)
			-- Пришедшее до подписки Roblox хранит и отдаёт первому слушателю.
			for _, args in r.queue do
				task.spawn(fn, table.unpack(args, 1, args.n))
			end
			r.queue = {}
			return c
		end,
	}
	function r.FireClient(_, player, ...)
		if player.mute then
			table.insert(player.heard, { r.Name, ... })
			return -- сосед без своего экрана
		end
		assert(table.find(here, player), "сообщение тому, кого нет")
		local args = table.pack(wire(...))
		r.sent += 1
		task.delay(LAG, function()
			r.came += 1
			if r.client then
				r.client:Fire(table.unpack(args, 1, args.n))
			else
				table.insert(r.queue, args)
			end
		end)
	end
	function r.FireAllClients(_, ...)
		if here[1] then
			r:FireClient(here[1], ...)
		end
	end
	return r
end
local player, data -- нынешний игрок и его данные на сервере
local asked, offline = {}, false -- какие запросы ушли; offline: связь пропала
local function newSide(services, client)
	local side = { hooks = {}, made = {}, places = {}, pressed = {}, last = {}, count = 0, view = Vector2.new(1280, 720) }
	local boxes = {}
	local fake = setmetatable({
		JobId = "buttons", PlaceId = 1,
		GetService = function(_, name)
			return services[name] or Real:GetService(name)
		end,
		IsLoaded = function()
			return true
		end,
		BindToClose = function() end,
	}, {
		__index = function(_, key)
			return (Real :: any)[key]
		end,
	})
	-- Каналы создаёт и ищет только Net, поэтому своё хранилище и свой Instance получает только она.
	local storage = setmetatable({
		FindFirstChild = function(_, name)
			return if name == "LihFolkRemotes" and remotes.made then remotes else RS:FindFirstChild(name)
		end,
		WaitForChild = function(_, name)
			return if name == "LihFolkRemotes" then remotes else RS:WaitForChild(name)
		end,
	}, { __index = RS :: any })
	local netGame = {
		GetService = function(_, name)
			return if name == "ReplicatedStorage" then storage else fake:GetService(name)
		end,
	}
	local netInstance = {
		new = function(class)
			if class == "Folder" then
				remotes.made = true
				return remotes
			end
			local r = newRemote(class)
			table.insert(remotes.list, r)
			-- Без ответа: лента заезда. Приходит раньше запроса, отправленного следом.
			function r.FireServer(_, ...)
				local args = table.pack(wire(...))
				local from = player
				task.delay(LAG, function()
					if not offline then
						r.OnServerEvent:Fire(from, table.unpack(args, 1, args.n))
					end
				end)
			end
			if class == "RemoteFunction" then
				function r.InvokeServer(self, ...)
					local args = table.pack(wire(...))
					task.wait(LAG)
					assert(not offline, "связь пропала")
					local row = { self.Name, table.unpack(args, 1, args.n) } :: any
					table.insert(asked, row)
					local out = self.OnServerInvoke(player, table.unpack(args, 1, args.n))
					row.answer = out.code
					note(self.Name .. " " .. out.code)
					task.wait(LAG)
					return wire(out)
				end
			end
			return r
		end,
	}
	-- Кнопка создана в этом месте кода: первая строка вне Ui и та, что её позвала.
	local function place()
		local out = {}
		for level = 3, 12 do
			local from, line = debug.info(level, "sl")
			if not from then
				break
			end
			from = string.match(from, "(%w+)$") or from
			if from ~= "Ui" and line > 0 then
				table.insert(out, from .. ":" .. line)
				if #out == 2 then
					break
				end
			end
		end
		return out[1] or "?", table.concat(out, "<")
	end
	local function on(o, name)
		return {
			Connect = function(_, fn)
				local mine = side.hooks[o] or {}
				side.hooks[o] = mine
				mine[name] = mine[name] or {}
				table.insert(mine[name], fn)
				if name == "Activated" then
					local line, full = place()
					side.made[o] = { line = line, full = full }
					side.places[full] = line
				end
			end,
		}
	end
	local buttons = {} -- сколько кнопок в исходнике: в счёт идут только загруженные
	function side.ready(source) -- исходник под проверку. Готовятся заранее и с паузами: все разом облако обрывает по времени
		if not boxes[source] and #source.Source <= 190000 then -- длиннее таблица форм тел: кнопок в ней нет, а больше 200 000 знаков не записать
			local text, count = source.Source, 0
			if client then
				local n
				for _, name in { "Activated", "MouseEnter", "MouseLeave", "MouseButton1Down" } do
					text, n = string.gsub(text, "([%w_%.]+)%." .. name .. ":Connect%(", "__t.on(%1, \"" .. name .. "\"):Connect(")
					count += if name == "Activated" and source.Name ~= "Ui" then n else 0
				end
				for _, name in { "Triggered", "MouseClick" } do
					text = string.gsub(text, "(%b())%." .. name .. ":Connect%(", "__t.on(%1, \"" .. name .. "\"):Connect(")
				end
				count += if source.Name ~= "Ui" then select(2, string.gsub(string.gsub(text, "Ui%.sure%(", "Ui.button("), "Ui%.button%(", "")) else 0
				if string.find(text, "%.Activated:") or string.find(text, "MouseButton1Click") then
					check("нажатие в " .. source.Name .. " проверка не видит", false)
				end
				text = string.gsub(text, "%(Workspace%.CurrentCamera :: Camera%)%.ViewportSize", "__t.side.view")
				text = string.gsub(text, "%(screens%[1%]%.frame%.Parent :: ScreenGui%)%.AbsoluteSize", "__t.side.view")
			end
			if source.Name == "Paths" then -- игрок здесь таблица, дети у него в папке
				text = string.gsub(text, "box%.Parent = player", "box.Parent = (player :: any).attrs")
			end
			desk[#desk + 1] = { on = on, side = side, script = source, require = side.require, game = if source.Name == "Net" then netGame else fake, Instance = if source.Name == "Net" then netInstance else Instance }
			local box = Instance.new("ModuleScript")
			box.Name = source.Name
			box.Source = `local __t = _G.Buttons[{#desk}] local game, require, script, Instance = __t.game, __t.require, __t.script, __t.Instance {text}\n{if source:IsA("ModuleScript") then "" else "return 1"}`
			boxes[source], buttons[source] = box, count
		end
	end
	function side.require(source)
		side.ready(source)
		local box = boxes[source]
		if not box then
			return require(source)
		end
		side.count += buttons[source]
		buttons[source] = 0
		return require(box)
	end
	return side
end
function remotes.IsA(_, what)
	return what == "Folder"
end
function remotes.FindFirstChild(_, name)
	for _, r in remotes.list do
		if r.Name == name then
			return r
		end
	end
	return nil
end
function remotes.WaitForChild(_, name)
	while not remotes:FindFirstChild(name) do
		task.wait()
	end
	return remotes:FindFirstChild(name)
end

---------------------------------------------------------------------------
-- Сервер
---------------------------------------------------------------------------
local server = newSide({
	Players = Players, DataStoreService = Store, MarketplaceService = market,
	PolicyService = {
		GetPolicyInfoForPlayerAsync = function()
			task.wait(LAG)
			return table.clone(policy)
		end,
	},
	UserService = {
		GetUserInfosByUserIdsAsync = function(_, ids)
			local out = {}
			for _, id in ids do
				table.insert(out, { Id = id, Username = "user" .. id, DisplayName = "User " .. id })
			end
			return out
		end,
	},
}, false)
server.require(SSS.Server.Main)
note("сервер поднялся, каналов " .. #remotes.list)
local G = SSS.Server.Game
local P, Currency, Inventory = server.require(G.Profile), server.require(SSS.LihFolk.Currency), server.require(SSS.LihFolk.Inventory)

-- Заезд сервер проигрывает по ленте. Поэтому всё, что проверка подстраивает в санях, случается и у него, на том же шаге физики.
local trip -- последний заезд сервера: acts[шаг] = что подстроено
do
	local Sim = server.require(RS.Shared.Sim)
	local new, step, trips = Sim.new, Sim.step, {}
	Sim.new = function(...)
		local s = new(...)
		trip = { step = 0, acts = {}, sim = s }
		trips[s] = trip
		return s
	end
	Sim.step = function(s, ...)
		local t = trips[s]
		if t then
			t.step += 1
			for _, act in t.acts[t.step] or {} do
				act(s)
			end
		end
		return step(s, ...)
	end
end

---------------------------------------------------------------------------
-- Клиент
---------------------------------------------------------------------------
local C -- нынешний клиент
local BOOT = os.clock()
local function till(fn, limit)
	local stop = os.clock() + (limit or 3)
	assert(os.clock() - BOOT < 270, "облако скоро оборвёт задачу: часть не уложилась в 5 минут")
	while os.clock() < stop do
		local got = fn()
		if got then
			return got
		end
		task.wait()
	end
	return fn()
end
-- Сцены здесь иногда идут быстрее часов (C.speed). Часы сервера обгоняют настоящие на столько же, иначе он сочтёт заезд ускоренным.
local ahead = 0
do
	local Runs = server.require(G.Runs)
	local now = Runs.now
	Runs.now = function() return now() + ahead end
end
local function join(name, id, o)
	local input = { InputBegan = signal(), InputChanged = signal(), InputEnded = signal(), TouchTap = signal(), JumpRequest = signal(), WindowFocusReleased = signal(), TouchEnabled = o.touch == true, KeyboardEnabled = o.touch ~= true, MouseEnabled = o.touch ~= true, GamepadEnabled = false }
	function input.GetMouseLocation()
		return C.mouse or C.view / 2
	end
	function input.IsKeyDown(_, code)
		return C.down == code
	end
	function input.GetFocusedTextBox()
		return C.typing
	end
	function input.GetLastInputType()
		return if o.touch then Enum.UserInputType.Touch else Enum.UserInputType.Keyboard
	end
	player = newPlayer(name, id)
	player.Parent = Players
	local render, stepped = signal(), signal()
	local before = {}
	for _, o2 in WS:GetChildren() do
		before[o2] = true
	end
	local menu = { LocaleId = o.locale or "en-us" } -- язык игры в меню Roblox
	player.LocaleId = menu.LocaleId
	C = newSide({
		Players = setmetatable({ LocalPlayer = player }, { __index = Players }), MarketplaceService = market, UserInputService = input,
		RunService = setmetatable({
			RenderStepped = render, Stepped = stepped, -- в облаке Stepped сам не идёт: без подмены позы тел не считались бы
			BindToRenderStep = function(_, _, _, fn) render:Connect(fn) end,
			IsServer = function() return false end,
			IsClient = function() return true end,
			IsStudio = function() return false end,
		}, { __index = function(_, key) return (Real:GetService("RunService") :: any)[key] end }),
		GuiService = { GetGuiInset = function() return Vector2.new(0, 58), Vector2.zero end, TopbarInset = Rect.new(200, 0, 1280, 58) },
		StarterGui = { SetCoreGuiEnabled = function() end },
		LocalizationService = { GetTranslatorForPlayerAsync = function() return menu end },
		SocialService = { CanSendGameInviteAsync = function() return true end, PromptGameInvite = function() C.invited = true end },
		TextChatService = { WaitForChild = function() return nil end },
		ContentProvider = { PreloadAsync = function(_, list, done)
			for _ in if done then list else {} do
				done("", Enum.AssetFetchStatus.Success)
			end
		end },
		ReplicatedFirst = { WaitForChild = function(_, n) return Real:GetService("ReplicatedFirst"):WaitForChild(n) end, RemoveDefaultLoadingScreen = function() end },
	}, true)
	C.player, C.input, C.gui, C.touch, C.view, C.alive, C.speed, C.before, C.menu = player, input, player.gui, o.touch, o.view or C.view, true, 1, before, menu
	table.insert(here, player)
	Players.PlayerAdded:Fire(player)
	local side = C
	task.spawn(function()
		while side.alive do
			local dt = task.wait()
			if side.alive then
				stepped:Fire(os.clock(), dt) -- раз в кадр и на ускорении: позам этого хватает, а часть укладывается в пять минут
			end
			for _ = 1, if side.alive then side.speed else 0 do
				render:Fire(dt)
			end
			ahead += dt * math.max(0, side.speed - 1)
		end
	end)
	local spent = os.clock()
	for _, from in { Real:GetService("ReplicatedFirst").First, RS.Shared, SP.StarterPlayerScripts.Client } do
		for _, source in from:GetDescendants() do
			if source:IsA("ModuleScript") then
				C.ready(source)
				if os.clock() - spent > 0.5 then
					task.wait()
					spent = os.clock()
				end
			end
		end
	end
	C.require(Real:GetService("ReplicatedFirst").First.Start)
	task.spawn(C.require, SP.StarterPlayerScripts.Client.Main)
	C.mod = function(n)
		return C.require(SP.StarterPlayerScripts.Client[n])
	end
	data = till(function()
		return (P.get(player))
	end, 10)
	check("данные игрока загружены", data ~= nil)
	-- Игрок свободен в лагере, а камера чужая или сдвинута с него дольше пяти секунд: её кто-то забыл отпустить. Показ цели в обучении короче (Guide, LOOK).
	task.spawn(function()
		local mods: any, since, said = {}, os.clock(), false
		for _, n in { "Hud", "RunView", "World", "Env", "Yard", "Guide" } do
			mods[n] = C.mod(n)
		end
		while side.alive do
			task.wait()
			local hum = player.Character and player.Character:FindFirstChildOfClass("Humanoid")
			local cam = WS.CurrentCamera
			local ok, free = pcall(mods.Hud.free) -- до первого экрана интерфейса ещё нет
			local own = cam.CameraType == Enum.CameraType.Custom and (not hum or player:GetAttribute("Mount") ~= nil or hum.CameraOffset.Magnitude < 4)
			if C ~= side or own or not ok or not free or mods.RunView.active or mods.Hud.training or mods.World.indoors or mods.Env.stage or mods.Yard.busy() then
				since = os.clock()
			elseif os.clock() - since > 5 and not said then
				said = true
				check("свободен, а камера не у игрока", false, `{cam.CameraType}, сдвиг {hum and hum.CameraOffset}, камера {cam.CFrame.Position}`)
			end
		end
	end)
	local Sim = C.require(RS.Shared.Sim)
	local new, step = Sim.new, Sim.step
	Sim.new = function(...)
		C.sim, C.steps, C.acts, C.trip = new(...), 0, {}, trip
		return C.sim
	end
	Sim.step = function(s, ...)
		if s == C.sim then
			C.steps += 1
			local acts = C.acts
			if #acts > 0 then
				C.acts, C.trip.acts[C.steps] = {}, acts
				for _, act in acts do
					act(s)
				end
			end
		end
		return step(s, ...)
	end
end
-- Подстроить что-то в едущих санях: у игрока и у сервера.
local function bend(act)
	table.insert(C.acts, act)
	till(function() return #C.acts == 0 end)
end
local function leave()
	table.remove(here, table.find(here, player))
	Players.PlayerRemoving:Fire(player)
	player.Parent = nil
	C.alive = false
	for _, r in remotes.list do -- письма новому игроку ждут его экрана, а не уходят к вышедшему
		r.client, r.queue = nil, {}
	end
	for _, o in WS:GetChildren() do
		if not C.before[o] and not o:IsA("Terrain") and not o:IsA("Camera") then
			o:Destroy()
		end
	end
	SoundService:ClearAllChildren()
	task.wait(0.5)
end

---------------------------------------------------------------------------
-- Экран: где что лежит и что сверху
---------------------------------------------------------------------------
local wall = Instance.new("Part")
wall.Anchored, wall.Position, wall.Parent = true, Vector3.new(0, -900, 0), Real:GetService("StarterGui")
local surface = Instance.new("SurfaceGui")
surface.SizingMode, surface.ZIndexBehavior, surface.Parent = Enum.SurfaceGuiSizingMode.FixedSize, Enum.ZIndexBehavior.Sibling, wall

-- Раскладку считает сам Roblox на копии экрана. Список идёт в порядке рисования: последний сверху.
local function layout()
	surface.CanvasSize = C.view
	surface:ClearAllChildren()
	local out = {}
	local screens = {}
	for i, g in C.gui:GetChildren() do
		if g:IsA("ScreenGui") and g.Enabled then
			table.insert(screens, { g, g.DisplayOrder * 1000 + i })
		end
	end
	table.sort(screens, function(a, b)
		return a[2] < b[2]
	end)
	for _, s in screens do
		for _, o in s[1]:GetDescendants() do
			if o.Parent:IsA("ViewportFrame") then
				o.Archivable = false
			end
		end
		local holder = Instance.new("Frame")
		holder.Size, holder.BackgroundTransparency, holder.Parent = UDim2.fromScale(1, 1), 1, surface
		local function walk(real, copy, clip)
			local kids = {}
			local copies = copy:GetChildren()
			local n = 0
			for _, k in real:GetChildren() do
				if not k.Archivable then
					continue
				end
				n += 1
				if k:IsA("GuiObject") and k.Visible then
					table.insert(kids, { k, copies[n], k.ZIndex * 10000 + n })
				end
			end
			table.sort(kids, function(a, b)
				return a[3] < b[3]
			end)
			for _, k in kids do
				local at, size = k[2].AbsolutePosition, k[2].AbsoluteSize
				local row = { o = k[1], copy = k[2], lo = at, hi = at + size, clip = clip, screen = s[1].Name }
				table.insert(out, row)
				local inner = clip
				if k[1].ClipsDescendants then
					inner = { lo = if clip then clip.lo:Max(row.lo) else row.lo, hi = if clip then clip.hi:Min(row.hi) else row.hi }
				end
				if k[1]:IsA("ScrollingFrame") then
					k[2].CanvasPosition = k[1].CanvasPosition -- у свежей копии прокрутка сброшена
				end
				if not k[1]:IsA("ViewportFrame") then
					walk(k[1], k[2], inner)
				end
			end
		end
		for _, k in s[1]:GetChildren() do
			local c = k:Clone()
			if c then
				c.Parent = holder
			end
		end
		walk(s[1], holder, nil)
	end
	return out
end
local function inside(p, box)
	return p.X >= box.lo.X and p.X <= box.hi.X and p.Y >= box.lo.Y and p.Y <= box.hi.Y
end
-- Крупные названия набраны отдельными буквами.
local function spelled(box)
	local text = {}
	for _, o in box:GetChildren() do
		table.insert(text, o.Text)
	end
	return table.concat(text)
end
local function words(o)
	local out = {}
	for _, t in { o, table.unpack(o:GetDescendants()) } do
		if t.Name == "Title" then
			table.insert(out, spelled(t))
		elseif (t == o or t.Parent.Name ~= "Title") and (t:IsA("TextLabel") or t:IsA("TextButton")) and t.Text ~= "" then
			table.insert(out, t.Text)
		end
		-- Крупное название набрано отдельными буквами.
		local line = ""
		for _, letter in t:GetChildren() do
			line ..= if letter:IsA("TextLabel") and utf8.len(letter.Text) == 1 then letter.Text else ""
		end
		if line ~= "" then
			table.insert(out, line)
		end
	end
	return table.concat(out, " / ")
end
-- Видимые кнопки, у которых есть нажатие.
local function buttons()
	local out = {}
	for _, row in layout() do
		if C.made[row.o] then
			table.insert(out, row)
		end
	end
	return out
end
-- Кнопка по тексту на ней (целиком одна из надписей) или по месту в коде «Модуль:строка».
local function find(text, among)
	for _, row in buttons() do
		if among and not row.o:IsDescendantOf(among) then
			continue
		end
		for _, t in string.split(words(row.o), " / ") do
			if t == text then
				return row.o
			end
		end
	end
	return nil
end
local function rowOf(o)
	for _, row in layout() do
		if row.o == o then
			return row
		end
	end
	return nil
end
-- Доводит список до кнопки и смотрит, достанет ли до неё палец.
local function reach(b)
	local row = rowOf(b)
	local still = 0
	for _ = 1, 40 do -- лист окна ещё падает: игрок ждёт, пока он встанет. Движение может начаться не с первого кадра
		local before = row
		task.wait()
		row = rowOf(b)
		still = if row and before and (row.lo - before.lo).Magnitude < 1 then still + 1 else 0
		if not row or still >= 3 then
			break
		end
	end
	for _ = 1, 3 do
		row = rowOf(b)
		if not row then
			return nil, "не видна"
		end
		local mid = (row.lo + row.hi) / 2
		if not row.clip or inside(mid, row.clip) then
			break
		end
		local list = b:FindFirstAncestorWhichIsA("ScrollingFrame")
		if not list then
			return nil, "обрезана"
		end
		local far = mid - (row.clip.lo + row.clip.hi) / 2
		list.CanvasPosition += if list.ScrollingDirection == Enum.ScrollingDirection.X then Vector2.new(far.X, 0) else Vector2.new(0, far.Y)
	end
	local mid = (row.lo + row.hi) / 2
	if not inside(mid, { lo = Vector2.zero, hi = C.view }) then
		return nil, "за краем экрана"
	end
	local top
	for _, r in layout() do
		if (r.o:IsA("GuiButton") or r.o:IsA("TextBox") or r.o.Active) and inside(mid, r) and (not r.clip or inside(mid, r.clip)) then
			top = r
		end
	end
	if top and top.o ~= b then
		return nil, "закрыта: " .. top.screen .. " " .. words(top.o)
	end
	return mid
end
local function fire(o, name, ...)
	local mine = C.hooks[o]
	for _, fn in mine and mine[name] or {} do
		task.spawn(fn, ...)
	end
end
-- Нажатие целиком: навёл, нажал, подержал, отпустил. Пока держит, игра живёт дальше.
local old = {} -- надписи, которые висели до нажатия
local hidden = {} -- что игрок так и не увидел: сообщения, закрытые другим экраном
local function press(b, twice)
	if not b then
		return false, "нет такой кнопки"
	end
	-- Окно могло перерисоваться, пока игрок вёл палец: он нажмёт такую же новую кнопку. На ту же самую жмёт не чаще четырёх раз в секунду, если это не twice.
	local text, spot = words(b), C.made[b].full
	if not twice then
		task.wait(math.max(0, 0.25 - (os.clock() - (C.last[b] or 0))))
	end
	local mid, why = reach(b)
	if not mid and not b:IsDescendantOf(C.gui) then
		for _, row in buttons() do
			if C.made[row.o].full == spot and words(row.o) == text then
				b = row.o
				mid, why = reach(b)
				break
			end
		end
	end
	if not mid then
		return false, why
	end
	local touch = { UserInputType = if C.touch then Enum.UserInputType.Touch else Enum.UserInputType.MouseButton1, KeyCode = Enum.KeyCode.Unknown, Position = Vector3.new(mid.X, mid.Y, 0), UserInputState = Enum.UserInputState.Begin }
	old = {}
	for _, t in C.gui.Pops:GetDescendants() do
		old[t] = true
	end
	fire(b, "MouseEnter")
	C.input.InputBegan:Fire(touch, true)
	fire(b, "MouseButton1Down")
	task.wait(0.06)
	touch.UserInputState = Enum.UserInputState.End
	C.input.InputEnded:Fire(touch, true)
	if not b:IsDescendantOf(C.gui) then
		return false, "пропала под пальцем"
	end
	C.pressed[C.made[b].full] = true
	C.last[b] = os.clock()
	fire(b, "Activated", touch, 1)
	return true
end
local function key(code, hold)
	local k = { UserInputType = Enum.UserInputType.Keyboard, KeyCode = code, Position = Vector3.zero, UserInputState = Enum.UserInputState.Begin }
	C.input.InputBegan:Fire(k, code == Enum.KeyCode.LeftShift) -- Shift Roblox забирает себе
	task.wait(hold or 0.06)
	k.UserInputState = Enum.UserInputState.End
	C.input.InputEnded:Fire(k, false)
end
-- Нажать и дождаться следствия.
local function tap(name, b, result, limit)
	local ok, why = press(b)
	if not ok then
		return check(name, false, why)
	end
	table.clear(hidden)
	local got = till(result, limit or 2)
	local text, why = next(hidden)
	return check(name, got, if why then `«{text}» {why}` else "нажалась, но ничего не изменилось")
end
-- Чем закрыта надпись на экране. nil: игрок её видит.
local function covered(label)
	local rows = layout()
	local at
	for i, r in rows do
		at = if r.o == label then i else at
	end
	if not at then
		return "не на экране"
	end
	local me = rows[at]
	local mid = (me.lo + me.hi) / 2
	if me.clip and not inside(mid, me.clip) then
		return "за краем списка"
	end
	for i = at + 1, #rows do
		local r = rows[i]
		local o = r.o
		local solid = if o:IsA("ImageLabel") or o:IsA("ImageButton") then o.Image ~= "" and o.ImageTransparency < 0.5 else false
		if (solid or o.BackgroundTransparency < 0.5) and inside(mid, r) and (not r.clip or inside(mid, r.clip)) and not o:IsDescendantOf(label.Parent) then
			return `закрыта: {r.screen} {o.Name} {o.Parent and o.Parent.Name} {r.lo} {r.hi}`
		end
	end
	return nil
end
-- Надпись есть и игрок её видит. В окнах список прокручивается, там хватает того, что она есть.
local function shows(text, screen)
	if not C.gui:FindFirstChild(screen) then return nil end
	for _, t in C.gui[screen]:GetDescendants() do
		if (t:IsA("TextLabel") or t:IsA("TextButton")) and t.Text == text then
			local why = screen ~= "Windows" and covered(t)
			if not why then
				return t
			end
			hidden[text] = why
		end
	end
	return nil
end
-- То же для куска строки.
local function holds(text, screen)
	for _, t in C.gui[screen]:GetDescendants() do
		if t:IsA("TextLabel") and t.Visible and string.find(t.Text, text, 1, true) then
			return t
		end
	end
	return nil
end
-- Сообщение, появившееся после нажатия и видное игроку. Возвращает проверку для tap.
local function said(text)
	return function()
		for _, t in C.gui.Pops:GetDescendants() do
			if t:IsA("TextLabel") and t.Text == text and not old[t] then
				local why = covered(t)
				hidden[text] = why
				return not why
			end
		end
		return false
	end
end
local function screenNow()
	local out = {}
	for _, row in layout() do
		if (row.o:IsA("TextLabel") or row.o:IsA("TextButton")) and row.o.Text ~= "" and #out < 60 then
			table.insert(out, row.screen .. ":" .. row.o.Text)
		end
	end
	return table.concat(out, " | ")
end


---------------------------------------------------------------------------
-- Подготовка данных на сервере и ожидание, пока их увидит клиент
---------------------------------------------------------------------------
local L, State, Hud, RunView, Intro, Controls
local function client(name, id, o)
	join(name, id, o)
	L, State, Hud, RunView, Intro, Controls = C.mod("L10n"), C.mod("State"), C.mod("Hud"), C.mod("RunView"), C.mod("Intro"), C.mod("Controls")
	-- В облаке Humanoid сам не ходит: во дворе к зверю его ведёт проверка, с той скоростью, которую просит игра.
	local Lake, Yard = C.mod("Lake"), C.mod("Yard")
	local go, last = Lake.move, 0
	Lake.move = function(one, vx, vz, yaw)
		go(one, vx, vz, yaw)
		local dt = math.min(0.1, os.clock() - last)
		last = os.clock()
		if Yard.busy() then
			one.root.CFrame += Vector3.new(vx, 0, vz) * dt
		end
	end
end
-- Ждёт на клиенте состояние, отправленное после вызова: то, что уже в пути, старое.
local function sync()
	local channel
	for _, r in remotes.list do
		channel = if r.Name == "State" then r else channel
	end
	local n = channel.sent
	P.changed(player)
	till(function() return channel.sent > n end)
	n = channel.sent
	till(function() return channel.came >= n end)
	task.wait()
end
local function coins(n)
	repeat -- «Путь каюра» мог тут же выдать награду
		Currency.Set(player, "Coins", n, "test")
		sync()
	until Currency.Get(player, "Coins") == n
end
local function money()
	return Currency.Get(player, "Coins")
end
local function give(id, n)
	Inventory.Add(player, id, n, { force = true })
	sync()
end
local function have(id)
	return Inventory.Count(player, id)
end
-- Сколько у игрока этого всего. Яйцо из рюкзака само ложится в свободное гнездо, поэтому считается и там.
local EGGS = server.require(RS.Shared.Eggs).order
local function owned(id)
	if id == "coins" then
		return money()
	end
	local n = 0
	for _, egg in if id == "egg" then EGGS else { id } do
		n += have(egg)
		for _, nest in data.Nests do
			n += if nest.egg == egg then 1 else 0
		end
	end
	return n
end
local function pet(species, mutation, x)
	return (P.addPet(data, species, mutation or "normal", x))
end
-- Запрос ушёл и дошёл до обработчика. from: номер, с которого смотреть журнал.
local function sent(name, from)
	for i = from + 1, #asked do
		if asked[i][1] == name then
			return asked[i]
		end
	end
	return nil
end

local Products, Balance, PetData = server.require(RS.Shared.Products), server.require(RS.Shared.Balance), server.require(RS.Shared.PetData)
local function title()
	local box = C.gui.Windows:FindFirstChild("Title", true)
	return if box then spelled(box) else nil
end
local function tabButton(text)
	for _, o in C.gui.Windows:GetDescendants() do
		if o.Name == "Tab" and words(o) == text then
			return o
		end
	end
	return nil
end
-- n: которая из одинаковых кнопок, по порядку на экране.
local function win(text, n)
	if not n then
		return find(text, C.gui.Windows)
	end
	-- n-я по месту на экране: по рядам сверху вниз, в ряду слева направо. Порядок в дереве у равных по ZIndex случаен.
	local out = {}
	for _, row in buttons() do
		if row.o:IsDescendantOf(C.gui.Windows) and string.find(words(row.o), text, 1, true) then
			table.insert(out, row)
		end
	end
	table.sort(out, function(a, b)
		return if math.abs(a.lo.Y - b.lo.Y) > 4 then a.lo.Y < b.lo.Y else a.lo.X < b.lo.X
	end)
	return out[n] and out[n].o
end
-- Окно открывается так, как его открывает игрок: кнопка слева, у питомцев потом вкладка.
local function cross()
	for _, row in buttons() do
		if row.o:IsDescendantOf(C.gui.Windows) and row.o.Name == "Close" then
			return row.o
		end
	end
	return nil
end
local function open(tab)
	local want = L.t(tab)
	if title() == want then
		return
	end
	local news = C.gui.Guide:FindFirstChild("Close", true)
	if news then
		press(news) -- карточка о новом выходит по часам и могла попасть на это место
	end
	if tab == "potions" then
		press(cross())
		till(function()
			press(C.gui.Guide:FindFirstChild("Close", true))
			press(C.gui.Camp:FindFirstChild("Potions", true)) -- лагерь ещё выезжает после закрытого окна
			return title() == want
		end, 4)
	end
	if tab == "tracks" or tab == "garage" or tab == "trade" or tab == "top" then
		press(cross())
		till(function() return title() == nil end, 2)
		Hud.open(tab) -- круги в лагере проверяет часть 1, «Старт» с выбором мира части 1 и 9
		till(function() return title() == want end, 2)
	end
	for _, sign in if title() == want then {} else Hud.SIGNS do
		if table.find(sign.tabs, tab) then
			if not tabButton(want) then
				if C.view.Y < 500 and cross() then
					press(cross()) -- на телефоне окно во весь экран: сначала его закрывают
					till(function() return find(L.t("go"), C.gui.Camp) end, 2)
				end
				tap("указатель " .. L.t(sign.id), find(L.t(sign.id), C.gui.Camp), title)
			end
			if title() ~= want then
				tap("вкладка " .. want, tabButton(want), function() return title() == want end)
			end
		end
	end
	check("окно " .. want, title() == want, title())
end
-- Кнопка на той карточке окна, где написано name.
local function onCard(name, text)
	for _, t in C.gui.Windows:GetDescendants() do
		if t:IsA("TextLabel") and t.Text == name then
			for _, b in t.Parent:GetChildren() do
				if C.made[b] and b.Visible and (not text or string.find(words(b), text, 1, true)) then
					return b
				end
			end
		end
	end
	return nil
end
-- Сообщение, а следом доска награды: видно и то и другое.
local function answers(name)
	server.require(G.Push)("Announce"):Fire(player, { kind = "pass" })
	till(function() return shows(L.t("pass_wait"), "Pops") end, 1)
	server.require(G.Push)("Journey"):Fire(player, { step = 1, item = "treat", count = 1 })
	till(function() return shows(L.t("step_done"), "Pops") end, 1)
	task.wait(1) -- доска спустилась и висит
	check(name .. ": доска не закрыла сообщение", shows(L.t("step_done"), "Pops") and shows(L.t("pass_wait"), "Pops"), Http:JSONEncode(hidden))
end
-- Монеты на экране как на счету. Число догоняет счёт не сразу.
local function counted(name)
	check(name .. ": монеты в лагере как на счету", till(function() return shows(L.num(money()), "Camp") end, 3), L.num(money()))
end
-- Монеты на итоге. Цифры набегают почти секунду, сверять надо то, на чём они встали.
local function paid(name, sum)
	till(function() return find(L.t("again"), C.gui.Over) end, 5)
	task.wait(1.2)
	check(name .. ": монет столько, сколько пришло", shows("+" .. L.num(sum), "Over"), `{L.num(sum)}: {screenNow()}`)
end
local prompts = { at = 0, left = 3 } -- окно покупки сервер открывает не чаще раза в две секунды, три подряд с запасом
local function buys(name, b, key, yes, late)
	prompts.left = math.min(3, prompts.left + (os.clock() - prompts.at) * 0.4)
	if prompts.left < 1 then
		task.wait((1 - prompts.left) / 0.4)
		prompts.left = 1
	end
	prompts.left -= 1
	prompts.at = os.clock()
	local find = b
	b = if type(b) == "function" then b() else b
	if key == "TrackReroll" or key == "YetiEvent" then -- сначала страница с шансами
		tap(name .. ": открыть шансы", b, function() return win(L.t("buy")) end, 3)
		local again
		tap(name .. ": назад", win(L.t("back")), function() again = if type(find) == "function" then find() else win(L.name(Products.products[key])) return again end, 3)
		b = again
		tap(name .. ": шансы", b, function() return win(L.t("buy")) end, 3)
		check(name .. ": проценты видны", holds("%", "Windows"))
		b = win(L.t("buy"))
	end
	local id = (Products.products[key] or Products.passes[key]).id
	tap(name .. ": окно покупки", b, function() return dialog ~= nil end, 3)
	check(name .. ": товар " .. key, dialog ~= nil and dialog.id == id, dialog and dialog.name)
	pay(yes, late)
	if yes and Products.products[key] then
		check(name .. ": покупка засчитана", verdict == Enum.ProductPurchaseDecision.PurchaseGranted, verdict)
	end
end
-- Сцена вылупления: стучать, пока не закроется. code: клавишей, без неё пальцем.
local function hatched(name, code)
	local screen = till(function()
		local g = C.gui:FindFirstChild("Hatch")
		return g and g:FindFirstChildWhichIsA("TextButton", true)
	end, 3)
	if not check(name .. ": сцена открылась", screen) then
		return
	end
	local n = 0
	while n < 260 and C.gui.Hatch:FindFirstChildWhichIsA("TextButton", true) do
		n += 1
		-- Лишние нажатия появление не обрывают: пропускает только своя кнопка.
		local back = C.gui.Hatch:FindFirstChildWhichIsA("TextButton", true)
		for _, o in if n % 12 == 0 then back:GetDescendants() else {} do
			if C.made[o] and o.Visible then
				press(o)
				break
			end
		end
		if code then
			key(code)
		else
			press(C.gui.Hatch:FindFirstChildWhichIsA("TextButton", true))
		end
		task.wait(0.12)
	end
	check(name .. ": сцена закрылась нажатиями", n < 260)
	check(name .. ": экран вернулся", C.gui.Camp.Enabled and C.gui.Windows.Enabled)
end

---------------------------------------------------------------------------
-- 1. Новый игрок: фильм, первая погоня с обучением, первый итог
---------------------------------------------------------------------------
stores.LB_Best_v3 = { ["555"] = Http:JSONEncode({ v = 4321 }) }
stores.Sled_v1 = stores.Sled_v1 or {} -- таблицу уже держит сервер, подменять её нельзя
stores.Sled_v1.U_555 = Http:JSONEncode({ v = { Schema = 1, Data = { Game = { Team = { "a", "b" }, Pets = { a = { s = "frost_jerboa", m = "normal", x = 0 }, b = { s = "astral_leviathan", m = "radiant", x = 90000, g = "shadow" } } } } } })
stores.LB_Rebirths_v1 = { ["556"] = Http:JSONEncode({ v = 7 }) }
local function first()
	check("фильм начался", till(function() return Intro and Intro.active end, 40))
	check("экран загрузки ушёл", till(function() return not C.gui:FindFirstChild("Loading") end, 20)) -- фильм стоит под ним с самого начала
	-- Снежное облако закрывает экран, за ним уже погоня.
	tap("пропустить фильм", find(L.t("skip"), C.gui.Film), function() return RunView.active end, 10)
	C.speed = 2
	local taught = {}
	local stop = os.clock() + 40
	while RunView.active and os.clock() < stop do
		for id, code in { l_jump = Enum.KeyCode.Space, l_mush = Enum.KeyCode.LeftShift } do
			if shows(L.t(id), "Pops") and not taught[id] then
				local s = C.sim
				local v = s.v
				key(code)
				taught[id] = till(function() return not shows(L.t(id), "Pops") and data.Settings[id] end, 3) == true
				check("обучение " .. id .. ": клавиша сработала, урок записан", taught[id])
			end
		end
		local skip = HALF ~= 6 and find(L.t("skip"), C.gui:FindFirstChild("Film")) -- шестая часть смотрит пропасть до конца
		if HALF == 6 and not taught.pull and C.gui:FindFirstChild("Film") and shows(L.t("intro_pull"), "Film") then -- пальцы йети отгибает игрок: без нажатий сцена ждала бы 2,6 секунды и дольше
			local fast, from, n = C.speed, os.clock(), 0
			C.speed = 1
			while C.gui:FindFirstChild("Film") and shows(L.t("intro_pull"), "Film") and n < 40 do
				key(Enum.KeyCode.Space)
				task.wait(0.14)
				n += 1
			end
			taught.pull = true
			check("пальцы отогнуты нажатиями", n >= 8 and os.clock() - from < 5.5, `{n} за {os.clock() - from}`)
			C.speed = fast
		end
		if skip and not C.pressed[C.made[skip].full] then
			tap("пропустить пропасть", skip, function() return not RunView.active end, 12)
		end
		task.wait()
	end
	C.speed = 1
	check("все три урока встретились", data.Settings.l_steer and taught.l_jump and taught.l_mush, Http:JSONEncode(taught))
	check("первая погоня записана", till(function() return data.Intro end, 4) and money() == 100)
	check("итогового листа после первой погони нет", not find(L.t("again"), C.gui.Over))
	check("в лагере видна кнопка «Старт»", find(L.t("go"), C.gui.Camp))
	counted("после первой погони")
end

---------------------------------------------------------------------------
-- 2. Лагерь: указатель, карточки, закрытие окон
---------------------------------------------------------------------------
-- После обучения и после отказа само выходит окно «Вдвоём».
local function shut() -- крестик окна «Вдвоём»: появляется после первого момента
	local b = C.gui.Duo:FindFirstChild("Close", true)
	return if b and b.Visible then b else nil
end
local function films(name)
	check(name .. ": вышло окно «Вдвоём»", till(function() return C.gui.Duo:FindFirstChild("Duo", true) end, 5), screenNow())
	tap(name .. ": окно «Вдвоём» закрыть", till(shut, 12), function() return not C.gui.Duo:FindFirstChild("Duo", true) and data.Settings.duo == true end)
end
-- Обучение: каждый шаг закрывается делом. Дальше проверка идёт без него.
local function guide()
	local Guide = C.mod("Guide")
	local function step(id)
		return check("обучение: шаг " .. id, till(function() return shows(L.t(id), "Guide") end, 4), screenNow())
	end
	local runs, best = data.Runs, data.Best
	data.Settings.duo = nil
	sync()
	step("g_nest")
	check("обучение: предложений и точек нет", not C.gui.Offer:FindFirstChild("Offer", true) and Hud.learning == true)
	data.Hatched += 1
	sync()
	step("g_ride")
	local function aimed(sign)
		return till(function()
			local p = C.gui:FindFirstChild("Pointer", true)
			return p and p.Parent == Hud.sign(sign) and p.Visible
		end, 3)
	end
	check("обучение: стрелка у кнопки «Старт»", aimed("go"))
	-- Второй заезд позади, первый ящик во дворе.
	data.Runs = math.max(2, data.Runs + 1)
	data.Did.crate, data.Yard.Box, data.Yard.Gift = 1, 1, true
	sync()
	check("обучение: ящик во дворе", player:GetAttribute("Crate") == true)
	check("обучение: третий шаг, питомец", till(function() return shows(L.t("g_pet"), "Guide") or shows(L.t("g_build"), "Guide") end, 20), screenNow())
	local petted = shows(L.t("g_pet"), "Guide") ~= nil
	data.Did.pet = 1
	sync()
	if petted then
		check("обучение: дальше верхом или сразу стройка", till(function() return shows(L.t("g_mount"), "Guide") or shows(L.t("g_build"), "Guide") end, 20), screenNow())
	end
	data.Did.ride = 1
	sync()
	check("обучение: шаг g_build", till(function() return shows(L.t("g_build"), "Guide") end, 20), screenNow())
	check("обучение: стрелка у «Строить»", aimed("build"))
	-- Зверя продали посреди обучения: счётчик не идёт назад.
	task.wait(1.5)
	data.Hatched -= 1
	sync()
	task.wait(1)
	check("обучение: шаг назад не ходит", shows(L.t("g_build"), "Guide"), screenNow())
	data.Hatched += 1
	data.Did.put, data.Yard.Box = 1, 0
	sync()
	check("обучение: откуда берутся ящики", till(function() return shows(L.t("g_crates"), "Guide") end, 6), screenNow())
	check("обучение: первый ящик со двора ушёл", player:GetAttribute("Crate") == false)
	check("обучение: шаг g_up", till(function() return shows(L.t("g_up"), "Guide") end, 10), screenNow())
	check("обучение: стрелка у «Прокачки»", aimed("m_up"))
	Currency.Set(player, "Coins", 0, "test")
	data.Did.aid = nil
	remotes:FindFirstChild("First.Aid").OnServerEvent:Fire(player)
	check("обучение: на первую покупку хватает", till(function() return money() >= 60 end, 3), money())
	tap("обучение: открыть прокачку стрелкой", Hud.sign("m_up"), function() return title() == L.t("upgrades") end)
	check("обучение: стрелка у самой покупки", till(function()
		local p = C.gui.Windows:FindFirstChild("Pointer", true)
		return Hud.leadButton and p and p.Parent == Hud.leadButton
	end, 3))
	tap("обучение: купить", Hud.leadButton, function() return (data.Did.up or 0) > 0 end, 4)
	check("обучение: окно закрылось само", till(function() return title() == nil end, 8), title())
	check("обучение: шаг g_drill", till(function() return shows(L.t("g_drill"), "Guide") end, 6), screenNow())
	data.Did.drill = (data.Did.drill or 0) + 1
	sync()
	check("обучение закончилось само", till(function() return data.Settings.g_done and not Guide.active() end, 4))
	films("обучение пройдено")
	data.Hatched, data.Up.runners, data.Did = 0, nil, {}
	for _, p in data.Pets do
		p.t = nil
	end
	-- Объяснение нового: одна карточка, потом больше не выходит.
	local function news()
		Guide.news("g_rebirth")
	end
	news()
	tap("объяснение закрыть", till(function() return C.gui.Guide:FindFirstChild("Close", true) end), function() return not C.gui.Guide:FindFirstChild("News", true) end)
	news()
	tap("объяснение: показать", find(L.t("g_look"), C.gui.Guide), function() return title() == L.t("rebirth") end)
	press(cross())
	for _, id in { "g_fuse", "g_rebirth", "g_trade" } do
		data.Settings[id] = true
	end
	sync()
	-- До леса не доезжал: сам набор не лезет и кнопки его в лагере нет.
	local packs = require(RS.Shared.Packs)
	data.Best = 8000
	sync()
	check("до леса предложения нет", not till(function() return C.gui.Offer:FindFirstChild("Offer", true) end, 6))
	check("до леса кнопки набора нет", C.gui.Camp:FindFirstChild("Starter", true).Visible == false)
	data.Best = math.max(best, 9100)
	data.Runs += 1 -- вопросы обучения уже выходили на прошлом счёте заездов: второе окно ждёт следующего
	sync()
	-- Лес позади: спокойно постоял в лагере, и вышло предложение.
	check("предложение вышло само после заезда", till(function() return C.gui.Offer:FindFirstChild("Offer", true) end, 8), screenNow())
	buys("предложение, отказ", C.gui.Offer:FindFirstChild("Buy", true), if Products.products.DomePack.id ~= 0 then "DomePack" else "PhoenixPack", false)
	tap("предложение само: крестик", C.gui.Offer:FindFirstChild("Close", true), function() return not C.gui.Offer:FindFirstChild("Offer", true) end)
	check("предложение: сервер запомнил день", till(function() return State.data.offered == true end, 3))
	-- Подписи: нажал, и зверь показал именно это.
	local Offer = C.mod("Offer")
	local function lit(i)
		return C.gui.Offer:FindFirstChild("Skill" .. i, true):FindFirstChild("Fill", true).ImageColor3
	end
	Offer.show(packs.byKey.PhoenixPack)
	task.wait(1.8)
	for i = 3, 1, -1 do
		tap("способность " .. i, C.gui.Offer:FindFirstChild("Skill" .. i, true), function() return lit(i) ~= lit(i % 3 + 1) end)
	end
	Offer.close()
	data.Runs, data.Best, data.World = runs, best, 1
	sync()
end
-- Предложение зверя: только после заезда, цена из Roblox, крестик сразу.
local function offer()
	local BIG = if Products.products.DomePack.id ~= 0 then "DomePack" else "PhoenixPack"
	local Offer = C.mod("Offer")
	local pack = Offer.pick(State.data)
	check("предложение: сначала большой набор", pack and pack.key == BIG)
	check("предложение: второй раз подряд молчит", not Offer.tick())
	local function show()
		Offer.show(pack)
	end
	show()
	tap("предложение закрыть", till(function() return C.gui.Offer:FindFirstChild("Close", true) end), function() return not C.gui.Offer:FindFirstChild("Offer", true) end)
	show()
	Hud.open("pets") -- кнопки меню под предложением не видны: окно открывает подсказка или сообщение
	check("предложение ушло, когда открыли окно", till(function() return not C.gui.Offer:FindFirstChild("Offer", true) end, 1))
	press(cross())
	show()
	buys("предложение", C.gui.Offer:FindFirstChild("Buy", true), BIG, true)
	hatched("предложение: зверь вышел в лагерь")
	check("предложение: зверь у игрока", till(function() return (State.data.purchases[BIG] or 0) > 0 end, 3))
	check("предложение: купленное больше не предлагают", till(function()
		local next = Offer.pick(State.data)
		return next and next.key == (if BIG == "DomePack" then "PhoenixPack" else "StarterPack")
	end, 3))
end
local function camp()
	for _, sign in Hud.SIGNS do
		for _, tab in sign.tabs do
			open(tab)
			check("в окне " .. L.t(tab) .. " что-то есть", #C.gui.Windows:GetDescendants() > 20)
		end
		tap("указатель " .. L.t(sign.id) .. " закрывает своё окно", find(L.t(sign.id), C.gui.Camp), function() return title() ~= L.t(sign.tabs[#sign.tabs]) end)
		if title() then
			tap("крестик", cross(), function() return title() == nil end)
		end
	end
	open("pets")
	key(Enum.KeyCode.Backspace)
	check("Backspace закрывает окно", till(function() return title() == nil end, 1))
	if title() then
		press(cross())
	end
	open("settings")
	key(Enum.KeyCode.ButtonB)
	check("кнопка B геймпада закрывает окно", till(function() return title() == nil end, 1))
	if title() then
		press(cross())
	end
	-- Нажатие по пустому месту листа не уходит в мир: за окном могут быть гнёзда.
	open("settings")
	task.wait(0.5)
	local solid = false
	for _, row in layout() do
		solid = solid or row.screen == "Windows" and (row.o.Active or row.o:IsA("GuiButton")) and inside(C.view * Vector2.new(0.55, 0.9), row)
	end
	check("лист не пропускает нажатия сквозь себя", solid)
	press(cross())
	-- Совет над кнопкой заезда: не по карману открывает окно, по карману покупает сразу.
	local function tip() return C.gui.Camp:FindFirstChild("Tip", true) end
	coins(0)
	tap("совет: цель открывает окно", till(tip), function() return title() ~= nil end)
	press(cross())
	coins(70)
	check("совет: улучшение по карману", till(function() return tip() and shows(L.t("up_runners"), "Camp") end), screenNow())
	tap("совет: купить", tip(), function() return money() == 10 and data.Up.runners == 1 end)
	data.Up.runners = nil
	coins(0)
	local who = C.gui.Camp:FindFirstChild("Who", true)
	check("список игроков: я в нём", shows(player.DisplayName, "Camp"))
	tap("список игроков свернуть", find(L.t("who"), C.gui.Camp), function() return not who.Visible end)
	tap("список игроков развернуть", find(L.t("who"), C.gui.Camp), function() return who.Visible end)
	local goal = till(function() return find(L.t("j_hatch"), C.gui.Camp) end)
	C.step = function() return goal end
	tap("карточка цели", goal, function() return title() == L.t("nests") end)
	press(cross())
	task.wait(0.2)
	-- Каждая цель ведёт в своё окно.
	local way = { hatch = "nests", sled = "garage", tread = "upgrades", up = "upgrades", level = "pets", fuse = "pets", rebirth = "rebirth", index = "index", trade = "trade", drill = "pets" }
	for i, step in server.require(RS.Shared.Journey).steps do
		local tab = way[step.kind]
		if tab then
			way[step.kind] = nil
			data.Journey = { Step = i, Have = 0 }
			sync()
			tap("цель " .. step.kind .. " ведёт в своё окно", C.step(), function() return title() == L.t(tab) end)
			press(cross())
			task.wait(0.2)
		end
	end
	check("все виды целей встретились", next(way) == nil, next(way))
	-- Цель, которую выполняют в заезде: сначала вопрос.
	data.Journey = { Step = 3, Have = 0 }
	sync()
	tap("цель в заезде: спросили", C.step(), function() return find(L.t("go_yes"), C.gui.Over) and shows(L.t("j_far", L.far(2500)), "Over") end)
	task.wait(0.6)
	check("цель в заезде: сам заезд не начался", not RunView.active and Hud.home())
	tap("цель в заезде: не сейчас", find(L.t("duel_no"), C.gui.Over), function() return not find(L.t("go_yes"), C.gui.Over) and Hud.free() end)
	check("цель в заезде: остался в лагере", not RunView.active)
	press(C.step())
	till(function() return find(L.t("go_yes"), C.gui.Over) end)
	open("pets")
	check("цель в заезде: открыли окно, вопрос ушёл", not find(L.t("go_yes"), C.gui.Over))
	press(cross())
	task.wait(0.2)
	data.Journey = { Step = 1, Have = 0 }
	data.Runs = 3 -- «Начать заново» показывают не сразу
	sync()
	-- Свернуть и развернуть каждую панель. Свёрнутое помнит сервер.
	local function named(name) return C.gui.Camp:FindFirstChild(name, true) end
	local function drawn(name)
		local o = named(name)
		while o and o:IsA("GuiObject") do
			if not o.Visible then return false end
			o = o.Parent
		end
		return o ~= nil
	end
	tap("цель свернуть", named("CloseStep"), function() return drawn("StepSmall") and data.Settings.f_step end)
	tap("цель развернуть", named("StepSmall"), function() return not drawn("StepSmall") and data.Settings.f_step == false end)
	-- Числа на совете растут на месте: карточка под пальцем не пересоздаётся.
	coins(0)
	if till(function() return named("Tip") end) then
		local card = named("Tip")
		coins(7)
		check("совет: монеты прибавились, карточка та же", till(function() return shows(L.num(7), "Camp") end) and card == named("Tip") and card:IsDescendantOf(C.gui), screenNow())
	end
	tap("совет свернуть", named("CloseTip"), function() return drawn("TipSmall") and data.Settings.f_tip end)
	tap("совет развернуть", named("TipSmall"), function() return drawn("CloseTip") and data.Settings.f_tip == false end)
	task.wait(0.5)
	tap("меню свернуть", named("FoldMenu"), function() return not find(L.t("settings"), C.gui.Camp) and data.Settings.f_menu end)
	tap("меню развернуть", named("FoldMenu"), function() return find(L.t("settings"), C.gui.Camp) and data.Settings.f_menu == false end)
	-- Перерождение в меню слева всегда.
	local slow = data.Speed
	data.Speed = Balance.rebirthNeed(0) + 5
	sync()
	tap("меню: перерождение", find(L.t("m_rebirth"), C.gui.Camp), function() return title() == L.t("rebirth") end)
	press(cross())
	data.Speed = slow
	sync()
	-- Кольца на снегу.
	local root = player.Character.HumanoidRootPart
	local home = root.CFrame
	for _, ring in { { "trade", -28, 236 }, { "garage", 26, 236 }, { "top", 0, 244 }, { "tracks", -41, -152 } } do
		root.CFrame = CFrame.new(ring[2], 4, ring[3])
		check("круг " .. ring[1] .. " открывает окно", till(function() return title() == L.t(ring[1]) end))
		root.CFrame = home
		task.wait(0.1)
	end
	press(cross())
end

---------------------------------------------------------------------------
-- 3. Гнёзда
---------------------------------------------------------------------------
local function nest(egg, wait)
	table.insert(data.Nests, { egg = egg, at = os.time() + wait })
end
local function nests()
	open("nests")
	-- В гнезде лежит яйцо первой погони.
	data.Nests[1].at = os.time() - 1
	sync()
	local n, count = data.Hatched, P.petCount(data)
	local from = #asked
	local purse = money()
	tap("открыть яйцо", win(L.t("hatch")), function() return sent("Nest.Open", from) end)
	hatched("первое яйцо")
	check("шаг пути пройден: награда на доске и на счету", till(function() return shows(L.t("step_done"), "Pops") and money() > purse and shows("+" .. L.num(money() - purse), "Pops") end, 4), `{purse} -> {money()}: {Http:JSONEncode(hidden)} {words(C.gui.Pops)} {C.mod("World").indoors} {C.gui.Pops.Enabled}`)
	check("зверь появился в данных", data.Hatched == n + 1 and P.petCount(data) == count + 1)
	check("после сцены открыто то же окно", title() == L.t("nests"), title())
	-- Два готовых: двойное нажатие открывает одно, второе остаётся.
	data.Nests = {}
	nest("egg_snow", -1)
	nest("egg_snow", -1)
	nest("egg_pine", 600)
	sync()
	n = data.Hatched
	local b = win(L.t("hatch"))
	press(b)
	press(b, true)
	hatched("двойное нажатие", Enum.KeyCode.Space)
	check("двойное нажатие открыло не больше одного яйца", data.Hatched == n + 1, data.Hatched - n)
	-- Готово второе гнездо, а не первое: открывается именно оно.
	data.Nests = {}
	nest("egg_snow", 900)
	nest("egg_pine", -1)
	nest("egg_crystal", 900)
	sync()
	press(win(L.t("hatch")))
	hatched("второе гнездо", Enum.KeyCode.Return)
	check("открылось готовое яйцо, остальные на месте", #data.Nests == 2 and data.Nests[1].egg == "egg_snow" and data.Nests[2].egg == "egg_crystal", Http:JSONEncode(data.Nests))
	-- За Robux сразу открывается то, у которого нажали.
	data.Nests = {}
	nest("egg_snow", 900)
	nest("egg_pine", 900)
	sync()
	-- Сначала видно, чьё яйцо и какие шансы: у соснового свои звери, не снежные.
	local function chances(name, i, id)
		tap(name, win(L.t("hatch_now"), i), function()
			local odds = C.require(RS.Shared.Eggs).odds(C.require(RS.Shared.Eggs).eggs[id], State.data.luck)
			for _, row in odds do
				if not shows(L.percent(row.chance), "Windows") or not shows(L.name(PetData.pets[row.id]), "Windows") then
					return false
				end
			end
			return win(L.t("back"))
		end)
	end
	chances("шансы второго яйца", 2, "egg_pine")
	tap("шансы: назад", win(L.t("back")), function() return win(L.t("hatch_now"), 2) and not win(L.t("back")) end)
	chances("шансы второго яйца ещё раз", 2, "egg_pine")
	buys("открыть сразу второе", win(L.t("hatch_now")), "SkipHatch", true)
	hatched("купленное второе яйцо", Enum.KeyCode.ButtonA)
	check("купленное открылось, первое на месте", #data.Nests == 1 and data.Nests[1].egg == "egg_snow", Http:JSONEncode(data.Nests))
	-- Яйцо ещё не готово: за Robux.
	data.Nests = {}
	nest("egg_pine", 600)
	sync()
	n = data.Hatched
	chances("шансы единственного яйца", 1, "egg_pine")
	buys("открыть сразу, отказ", win(L.t("hatch_now")), "SkipHatch", false)
	task.wait(0.3)
	check("без оплаты яйцо на месте", data.Hatched == n and #data.Nests == 1)
	buys("открыть сразу", win(L.t("hatch_now")), "SkipHatch", true)
	hatched("купленное яйцо", Enum.KeyCode.Space)
	check("купленное яйцо открыто", data.Hatched == n + 1)
	buys("ещё три гнезда", win(L.name(Products.passes.Nests)), "Nests", true)
	check("гнёзд стало шесть", till(function() return State.data.nestSlots == 6 end) and not win(L.name(Products.passes.Nests)))
	press(cross())
	-- Гнездо в самом лагере: клавиша у гнезда и нажатие на яйцо.
	for _, way in { "ProximityPrompt", "ClickDetector" } do
		data.Nests = {}
		nest("egg_snow", -1)
		sync()
		n = data.Hatched
		local o = till(function()
			for _, d in WS.Live:GetDescendants() do
				-- У своих зверей на дорожках такие же: они зовут тренироваться.
				if d:IsA(way) and d:FindFirstAncestor("Nests") and (way == "ClickDetector" and d.MaxActivationDistance > 0 or way == "ProximityPrompt" and d.Enabled) then
					return d
				end
			end
			return nil
		end)
		if check(way .. " у готового гнезда включён", o) then
			fire(o, if way == "ClickDetector" then "MouseClick" else "Triggered", player)
			hatched(way)
			check(way .. ": яйцо открыто", data.Hatched == n + 1)
		end
	end
end

---------------------------------------------------------------------------
-- 4. Звери
---------------------------------------------------------------------------
local function cards()
	local out = {}
	for _, name in { "Strip", "List" } do -- команда и запас
		local list = C.gui.Windows:FindFirstChild(name, true)
		for _, o in list and list:GetChildren() or {} do
			if o:IsA("ImageButton") and o.Name ~= "Empty" then
				table.insert(out, o)
			end
		end
	end
	table.sort(out, function(a, b) return a.LayoutOrder < b.LayoutOrder end)
	return out
end
-- Нажимает карточку первого зверя, который подходит. Порядок карточек: упряжка, потом сильные.
local function pick(fits)
	local uids = {}
	for uid in data.Pets do
		table.insert(uids, uid)
	end
	local function rank(uid)
		local a = data.Pets[uid]
		return (if table.find(data.Team, uid) then 1e12 else 0) + PetData.power(a.s, a.m, a.x)
	end
	table.sort(uids, function(x, y)
		local a, b = rank(x), rank(y)
		return if a ~= b then a > b else x < y
	end)
	for i, uid in uids do
		if fits(uid, data.Pets[uid], table.find(data.Team, uid) ~= nil) then
			local ok, why = press(cards()[i])
			check("карточка зверя", ok, why)
			till(function() return cards()[i] and cards()[i].Fill.ImageColor3 == C.mod("Ui").C.yellow end, 1)
			return uid
		end
	end
	check("нужный зверь есть", false)
	return nil
end
local function spare(_, _, on)
	return not on
end
local function harnessed(_, _, on)
	return on
end
-- Отпустить оптом: режим, отметки, быстрый набор, подтверждение. В упряжке один зверь.
local function bulk()
	local function named(name) return C.gui.Windows:FindFirstChild(name, true) end
	local function drop(n) return function() return named("Drop") and words(named("Drop")) == L.t("drop_n", n) end end
	local before = table.clone(data.Pets)
	local rare, lucky, bond, epic = pet("frost_mammoth"), pet("frost_jerboa"), pet("phoenix"), nil
	data.Pets[lucky].g = "lucky"
	for id, row in PetData.pets do
		epic = if row.rarity == 3 and not row.bond then id else epic
	end
	epic = pet(epic)
	local junk = {}
	for _ = 1, 30 do
		table.insert(junk, (pet("frost_jerboa")))
	end
	sync()
	tap("оптом: войти", named("Bulk"), function() return shows(L.t("drop_who"), "Windows") and not named("Bulk") end)
	-- Карточка по зверю: порядок тот же, что в окне.
	local function card(uid)
		local ids = {}
		for id in State.data.pets do
			table.insert(ids, id)
		end
		table.sort(ids, function(x, y)
			local a, b = State.data.pets[x], State.data.pets[y]
			local on, off = table.find(State.data.team, x) ~= nil, table.find(State.data.team, y) ~= nil
			local pa, pb = PetData.power(a.s, a.m, a.x, a.g), PetData.power(b.s, b.m, b.x, b.g)
			return if on ~= off then on elseif pa ~= pb then pa > pb else x < y
		end)
		for _, b in cards() do
			if b.LayoutOrder == table.find(ids, uid) then
				return b
			end
		end
		return nil
	end
	check("оптом: никто не отмечен", drop(0)())
	check("оптом: команда на месте", named("Strip") and card(data.Team[1]))
	tap("оптом: отпускать некого", named("Drop"), said(L.t("drop_who")))
	tap("оптом: зверь из команды не отмечается", card(data.Team[1]), said(L.t("drop_team")))
	tap("оптом: купленный не отмечается", card(bond), said(L.t("drop_bond")))
	check("оптом: по-прежнему никто", drop(0)())
	tap("оптом: ступенчатый отмечен руками", card(lucky), drop(1))
	check("оптом: на карточке галка", till(function() return card(lucky):FindFirstChild("Picked") end, 1))
	tap("оптом: отметка снята", card(lucky), drop(0))
	check("оптом: галки нет", till(function() return not card(lucky):FindFirstChild("Picked") end, 1))
	-- Быстрый набор: ни ступенчатых, ни легендарных, ни купленных.
	local function upto(rarity)
		local n = 0
		for uid, row in data.Pets do
			n += if PetData.pets[row.s].rarity <= rarity and not row.g and PetData.MUTATION[row.m].order <= 2 and not PetData.pets[row.s].bond and not table.find(data.Team, uid) then 1 else 0
		end
		return n
	end
	for _, rarity in { 3, 1, 2 } do
		local row = PetData.RARITY[rarity]
		tap("оптом: все до редкости " .. row.id, win(L.name(row)), drop(upto(rarity)))
	end
	tap("оптом: снять всё", win(L.t("drop_none")), drop(0))
	press(win(L.name(PetData.RARITY[1])))
	till(drop(upto(1)))
	press(named("Drop"))
	check("оптом: спросили и показали, кто уйдёт", till(function() return shows(L.t("drop_sure"), "Windows") and holds("×", "Windows") end), screenNow())
	check("оптом: пока никто не ушёл", data.Pets[junk[1]] ~= nil)
	tap("оптом: отмена", win(L.t("admin_no")), function() return shows(L.t("drop_upto"), "Windows") and drop(upto(1))() end)
	tap("оптом: назад", win(L.t("back")), function() return named("Bulk") and not named("Drop") end)
	check("оптом: галок в списке не осталось", till(function() return not named("Picked") end, 1))
	tap("оптом: войти снова, отметок нет", named("Bulk"), drop(0))
	-- Отмеченный попал в команду, пока выбирали: из набора он выпал.
	press(win(L.name(PetData.RARITY[1])))
	till(drop(upto(1)))
	local n, team = upto(1), data.Team
	data.Team = { junk[1] }
	sync()
	check("оптом: взятый в команду выпал из набора", till(drop(n - 1)), words(named("Drop")))
	data.Team = team
	sync()
	press(win(L.t("drop_none")))
	till(drop(0))
	for i = 2, 3 do
		press(card(junk[i]))
	end
	till(drop(2))
	local had = P.petCount(data)
	press(named("Drop"))
	press(till(function() return shows(L.t("drop_sure"), "Windows") and named("Drop") end), true)
	task.wait(0.7)
	check("оптом: двойное нажатие никого не отпустило", P.petCount(data) == had and shows(L.t("drop_sure"), "Windows"))
	tap("оптом: отпустить", named("Drop"), said(L.t("drop_done", 2)))
	check("оптом: ушли двое отмеченных", P.petCount(data) == had - 2 and not data.Pets[junk[2]] and not data.Pets[junk[3]] and data.Pets[junk[1]], had - P.petCount(data))
	check("оптом: окно снова обычное", till(function() return named("Bulk") and not named("Drop") end, 1))
	data.Pets = before
	sync()
end
local function pets()
	data.Pets, data.Team, data.Rebirths = {}, {}, 0
	for _ = 1, 3 do
		table.insert(data.Team, pet("snow_markhor"))
	end
	for _ = 1, 5 do
		pet("frost_jerboa")
	end
	local strong = pet("storm_wolf")
	sync()
	open("pets")
	local uid = pick(spare)
	check("выбран зверь из запаса", uid == strong)
	local other = pick(function(id, _, on) return not on and id ~= uid end)
	tap("мест нет: слабейший уступает", win(L.t("equip")), function() return table.find(data.Team, other) and #data.Team == 3 and shows(L.t("team_swap", L.name(PetData.pets.snow_markhor)), "Pops") end)
	sync()
	uid = pick(harnessed)
	tap("распрячь", win(L.t("unequip")), function() return not table.find(data.Team, uid) end)
	sync()
	uid = pick(spare)
	tap("запрячь", win(L.t("equip")), function() return table.find(data.Team, uid) end)
	sync()
	-- Пустое место берёт сильнейшего из запаса.
	uid = pick(harnessed)
	press(win(L.t("unequip")))
	till(function() return #data.Team == 2 end)
	sync()
	tap("пустое место", till(function() return C.gui.Windows:FindFirstChild("Empty", true) end), function() return #data.Team == 3 and table.find(data.Team, strong) end)
	sync()
	-- В упряжке один слабый: «Лучшие» ставят сильного и занимают все места.
	for id, row in data.Pets do
		data.Team = if row.s == "frost_jerboa" then { id } else data.Team
	end
	sync()
	tap("лучшие", win(L.t("best_team")), function() return table.find(data.Team, strong) and #data.Team == P.teamSlots(player, data) end)
	sync()
	-- Умения ступени: нажал на картинку, под ней сказано, что она даёт.
	local plain = data.Pets[strong].g
	data.Pets[strong].g = "eternal"
	sync()
	pick(function(id) return id == strong end)
	local icons = till(function()
		local out = {}
		for _, o in C.gui.Windows:GetDescendants() do
			if o.Name == "Skill" then table.insert(out, o) end
		end
		return #out == 6 and out
	end) or {}
	check("у вечного шесть картинок", #icons == 6, #icons)
	tap("умение: щит", icons[3], function() return shows(L.t("sk_shields2_d", 2), "Windows") end)
	data.Pets[strong].g = plain
	sync()
	data.Team = { strong }
	sync()
	pick(harnessed)
	tap("последнего не распрячь", win(L.t("unequip")), said(L.t("last_pet")))
	Inventory.RemoveStack(player, "treat", have("treat"))
	give("treat", 2)
	for left = 2, 1, -1 do
		local x = data.Pets[strong].x
		tap("накормить", till(function() return win("×" .. left) end), function() return data.Pets[strong].x > x and have("treat") == left - 1 end)
	end
	check("лакомства кончились, кнопки нет", till(function() return not win(L.t("feed")) end))
	-- Слияние. Зайцев пять, маркхоров три.
	pick(function(_, row) return row.s == "snow_markhor" end)
	tap("слить: мало одинаковых", win(L.t("fuse_have", 3)), said(L.t("fuse_why")))
	pick(function(_, row) return row.s == "frost_jerboa" end)
	local function golden()
		local n = 0
		for _, row in data.Pets do
			n += if row.s == "frost_jerboa" and row.m == PetData.MUTATION_ORDER[2] then 1 else 0
		end
		return n
	end
	tap("слить четырёх", win(L.t("fuse")), function() return P.petCount(data) == 6 end)
	hatched("слияние", Enum.KeyCode.Space)
	check("из четырёх вышел один нового окраса", golden() == 1, golden())
	tap("слить всё: нечего", win(L.t("fuse_all")), said(L.t("fuse_why")))
	for _ = 1, 8 do
		pet("frost_jerboa")
	end
	sync()
	tap("слить всё", win(L.t("fuse_all")), function() return P.petCount(data) == 8 - 2 + 2 end)
	hatched("слить всё")
	task.wait(2.2) -- сообщение начинается после сцены, а не под ней: столько его ещё видно
	check("сказано, сколько вышло новых зверей", shows(L.t("fused", 2), "Pops"), screenNow())
	check("из восьми вышли ещё два нового окраса", golden() == 3, golden())
	task.wait(1)
	-- Отпустить: с переспросом, и переспрос относится только к этому зверю.
	local function free() return find(L.t("delete"), C.gui.Windows:FindFirstChild("Side", true)) end -- такое же слово на кнопке «оптом» над списком
	uid = pick(spare)
	press(free())
	check("переспрос", till(function() return win(L.t("sure")) end) and data.Pets[uid])
	pick(function(id, _, on) return not on and id ~= uid end)
	check("у другого зверя переспроса нет", free())
	pick(function(id) return id == uid end)
	if check("переспрос сброшен", free()) then
		press(free())
	end
	tap("отпустить", till(function() return win(L.t("sure")) end), function() return not data.Pets[uid] end)
	bulk()
	-- Много зверей: у карточек внизу списка тоже есть картинки.
	for _ = 1, 70 do
		pet("frost_jerboa")
	end
	sync()
	local list = C.gui.Windows:FindFirstChild("List", true)
	list.CanvasPosition = Vector2.new(0, 1e5)
	task.wait(0.6)
	local all = cards()
	check("у последней карточки есть картинка", #all > 0 and all[#all].LayoutOrder > 70 and all[#all]:FindFirstChild("Pet"), #all) -- построены только ряды на виду и рядом
	-- Полно: самый слабый уходит и оставляет лакомство.
	local cap = if player:GetAttribute("Pass_Nests") then Balance.PET_CAP_PASS else Balance.PET_CAP
	for _ = P.petCount(data) + 1, cap do
		pet("frost_jerboa")
	end
	data.Nests = {}
	nest("egg_snow", -1)
	sync()
	open("nests")
	press(win(L.t("hatch")))
	hatched("зверей под завязку", Enum.KeyCode.Space)
	check("зверей столько же, пришло лакомство", P.petCount(data) == cap and have("treat") == 1, P.petCount(data))
	data.Pets, data.Team = {}, {}
	table.insert(data.Team, pet("storm_wolf"))
	sync()
	press(cross())
end

---------------------------------------------------------------------------
-- 4½. Тренировка вдвоём: из окна, у зверя в лагере, крест, итог, «Дальше» и «В лагерь». Счёт и помощь за Robux проверяет drillplay.
---------------------------------------------------------------------------
local function drill()
	C.mod("Offer").tick = function() return false end -- предложение, вышедшее само, закрыло бы кнопки посреди проверки
	for _, side in { C, server } do
		side.require(RS.Shared.Drill).TIME = 5
	end
	-- Со сменой трассы все звери отдыхают разом, посреди проверки усталости она лишняя.
	local left = WS:GetAttribute("WindowEnds") - os.time()
	if left < 40 then
		task.wait(left + 2)
	end
	local function rest(x)
		data.Pets, data.Team = {}, {}
		for _, s in { "storm_wolf", "snow_markhor" } do
			table.insert(data.Team, pet(s, "normal", x))
		end
		sync()
		return data.Team[1]
	end
	local function invited()
		for _, d in WS.Live:GetDescendants() do
			if d:IsA("ProximityPrompt") and d.Enabled and not d:FindFirstAncestor("Nests") then
				return d
			end
		end
		return nil
	end
	local function back(name)
		check(name .. ": лагерь и его кнопки вернулись", till(function() return not Hud.training and C.gui.Camp.Enabled and C.gui.Pops.Enabled and find(L.t("go"), C.gui.Camp) end, 3), screenNow())
	end
	local uid = rest(0)
	open("pets")
	pick(function(id) return id == uid end)
	tap("тренировать из окна", win(L.t("train")), function() return Hud.training and not C.gui.Windows.Enabled and shows(L.t("drill_tap"), "Drill") end, 8)
	key(Enum.KeyCode.Space)
	check("рывок с клавиши дошёл до сервера", till(function() return data.Pets[uid].x > 0 end, 3))
	for _ = 1, 3 do
		key(Enum.KeyCode.Space)
		task.wait(0.4)
	end
	check("урок про табличку", till(function() return shows(L.t("drill_sign"), "Drill") and shows("×1.5", "Drill") end, 4))
	task.wait(0.3)
	key(Enum.KeyCode.A)
	key(Enum.KeyCode.D)
	check("табличка сбита клавишей, урок записан", till(function() return data.Settings.l_drill and not shows(L.t("drill_sign"), "Drill") end, 3))
	local function quit()
		for _, row in buttons() do
			if row.screen == "Drill" and row.o.Size.Y.Offset == 46 then
				return row.o
			end
		end
		return nil
	end
	tap("крест просит подтвердить", till(quit), function() return find(L.t("camp"), C.gui.Drill) end)
	press(find(L.t("camp"), C.gui.Drill))
	back("ушёл посреди тяги")
	open("pets")
	pick(function(id) return id == uid end)
	tap("уставшего не тренировать", win(L.t("train")), said(L.t("drill_tired")))
	press(cross())
	uid = rest(4000)
	local prompt = till(invited, 3)
	if check("зверь на дорожке зовёт тренироваться", prompt) then
		fire(prompt, "Triggered", player)
		-- Из двух хозяин выбирает в окне питомцев: оно открыто на первом.
		tap("дорожка: выбор в окне, тренировать", till(function() return C.gui.Windows.Enabled and find(L.t("train"), C.gui.Windows) end, 4), function() return Hud.training and C.gui:FindFirstChild("Drill") end, 8)
		-- Первое нажатие пропускает вступление, остальные это рывки: кто ни разу не потянул, тот не устал.
		local function tug()
			for _ = 1, 5 do
				task.wait(0.8)
				key(Enum.KeyCode.Space)
			end
		end
		tug()
		tap("итог: дальше", till(function() return find(L.t("drill_next"), C.gui.Drill) end, 16), function() return not find(L.t("camp"), C.gui.Drill) end, 5)
		tug()
		check("вместе с первым устал и второй", till(function() return find(L.t("camp"), C.gui.Drill) end, 16) and not find(L.t("drill_next"), C.gui.Drill))
		tap("итог: в лагерь", find(L.t("camp"), C.gui.Drill), function() return not Hud.training end, 4)
		back("после итога")
	end
	data.Pets, data.Team = {}, {}
	table.insert(data.Team, pet("storm_wolf"))
	sync()
end

---------------------------------------------------------------------------
-- 5. Мастерская, сани, начать заново
---------------------------------------------------------------------------
-- Какими были бы сани при той же скорости, но без купленного: скорость растёт сама, сравнивать с прежней нельзя.
local function plain(up, sled)
	return Balance.runStats(State.data.stats.speed, up, Balance.sleds[sled])
end
local function workshop()
	data.Tread, data.Up = 1, {}
	coins(0)
	open("upgrades")
	tap("дорожка: нет монет", win(L.num(Balance.treadmills[2].cost)), said(L.t("not_enough")))
	for _, id in Balance.UPGRADE_ORDER do
		tap("улучшение " .. id .. ": нет монет", win(L.num(Balance.upgradeCost(id, 0))), said(L.t("not_enough")))
	end
	answers("в окне")
	coins(1e6)
	counted("мастерская")
	local rate = player:GetAttribute("Rate")
	tap("купить дорожку", win(L.num(Balance.treadmills[2].cost)), function() return data.Tread == 2 end)
	check("новая дорожка тренирует быстрее", till(function() return player:GetAttribute("Rate") >= rate * Balance.treadmills[2].mult / Balance.treadmills[1].mult * 0.99 end, 3), `{rate} -> {player:GetAttribute("Rate")}`)
	for _, id in Balance.UPGRADE_ORDER do
		local stat = ({ runners = "cruise", magnet = "magnet", nitro = "nitro" })[id] -- что улучшение меняет в заезде
		local before = money()
		tap("купить " .. id, win(L.num(Balance.upgradeCost(id, 0))), function() return data.Up[id] == 1 and money() < before end)
		check("улучшение " .. id .. " действует", till(function() return State.data.stats[stat] > plain({}, "sled_start")[stat] end), State.data.stats[stat])
	end
	data.Tread = #Balance.treadmills
	for _, id in Balance.UPGRADE_ORDER do
		data.Up[id] = Balance.upgrades[id].max
	end
	sync()
	check("на пределе кнопок покупки нет", not win(L.num(Balance.treadmills[2].cost)) and shows(L.t("max"), "Windows"))
	-- Пять строк, блоков закрашено столько, сколько куплено.
	data.Tread, data.Up, data.Speed, data.Best = 3, { magnet = 4 }, 100, 0
	data.Sleds = { sled_start = true, sled_husky = true } -- следующие сани из второго мира, а он далеко
	coins(1e6)
	local function full(id)
		local f, n, all = C.gui.Windows:FindFirstChild("Stat_" .. id, true), 0, 0
		for _, o in f and f:GetChildren() or {} do
			n += if o.Name == "Full" then 1 else 0
			all += if o.Name == "Full" or o.Name == "Block" then 1 else 0
		end
		return `{n} из {all}`
	end
	for id, want in { tread = "3 из 8", runners = "0 из 25", sled = "2 из 9", magnet = "4 из 10", nitro = "0 из 10" } do
		check("прокачка: блоки " .. id, till(function() return full(id) == want end, 2), full(id))
	end
	tap("прокачка: сани ведут в гараж", find(L.t("garage"), C.gui.Windows:FindFirstChild("Stat_sled", true)), function() return title() == L.t("garage") end)
	open("upgrades")
	press(cross())
	give("potion_speed", 1)
	check("новое зелье летит в кнопку", till(function() return C.gui.Camp:FindFirstChild("NewPotion", true) end, 4) and till(function() return not C.gui.Camp:FindFirstChild("NewPotion", true) end, 4))
	tap("кнопка зелий открывает окно", C.gui.Camp:FindFirstChild("Potions", true), function() return title() == L.t("potions") end)
	tap("пустое зелье ведёт к торговцу", till(function() return find(L.t("trade"), C.gui.Windows:FindFirstChild("potion_coins", true)) end, 1) or find(L.t("trade"), C.gui.Windows), function() return title() == L.t("trade") end)
	open("potions")
	data.Boosts = {}
	local calm, skies = P.weather(), P.weather
	P.weather = function() return calm end -- погода не меняется, пока меряем зелья
	local force = { -- на что действует зелье и насколько
		speed = { function() return P.rate(player, data) end, 2 }, coins = { function() return P.coinMult(player) end, 2 }, luck = { function() return P.luck(player, data) end, 1.5 },
	}
	for _, key in { "speed", "coins", "luck" } do
		give("potion_" .. key, 1)
		local n = have("potion_" .. key)
		local was = force[key][1]()
		tap("выпить зелье " .. key, find(L.t("use"), C.gui.Windows:FindFirstChild("potion_" .. key, true)), function() return (data.Boosts[key] or 0) > os.time() and have("potion_" .. key) == n - 1 end)
		check("зелье " .. key .. " действует", force[key][1]() >= was * force[key][2] * 0.99, `{was} -> {force[key][1]()}`)
	end
	P.weather = skies
end

local function garage()
	data.Sleds, data.Sled, data.Best = { sled_start = true }, "sled_start", 0
	coins(0)
	open("garage")
	local function name(id)
		return L.name(Balance.sleds[id])
	end
	-- Нажали на саму карточку: знаки раскрылись словами, ещё раз: снова картинка.
	local function body()
		for _, t in C.gui.Windows:GetDescendants() do
			if t:IsA("TextLabel") and t.Text == name("sled_husky") then
				return t.Parent
			end
		end
		return nil
	end
	tap("сани: что значат знаки", body(), function() return shows(L.t("s_basket"), "Windows") end)
	tap("сани: снова картинка", body(), function() return not shows(L.t("s_basket"), "Windows") end)
	tap("сани: нет монет", onCard(name("sled_husky")), said(L.t("not_enough")))
	coins(300)
	counted("гараж")
	tap("купить сани", onCard(name("sled_husky")), function() return data.Sleds.sled_husky and data.Sled == "sled_husky" and money() < 300 end)
	check("новые сани быстрее и вместительнее", till(function() return State.data.stats.force > plain(data.Up, "sled_start").force and State.data.stats.basket >= Balance.sleds.sled_husky.basket end), Http:JSONEncode(State.data.stats))
	check("купленные сани показаны на доске", till(function() return shows(L.t("sled_new"), "Pops") end))
	tap("надеть другие сани", till(function() return onCard(name("sled_start"), L.t("wear")) end), function() return data.Sled == "sled_start" end)
	check("сани далёкого мира: сказано, куда доехать", shows(L.t("garage_zone", L.t("z_pine")), "Windows") and not onCard(name("sled_moss")))
	task.wait(0.5) -- после надевания список перерисовывается
	tap("сани йети: не хватает шерсти", till(function() return onCard(name("sled_yeti")) end), said(L.t("s_tufts", 0, 5)))
	give("tuft", 5)
	tap("сани йети за шерсть", onCard(name("sled_yeti")), function() return data.Sleds.sled_yeti and have("tuft") == 0 end)
	buys("драккар", onCard(name("sled_drakkar")), "Drakkar", true)
	tap("надеть драккар", till(function() return onCard(name("sled_drakkar"), L.t("wear")) end), function() return data.Sled == "sled_drakkar" end)
end

local function rebirth()
	data.Rebirths, data.Speed, data.Tread = 0, 10, 1 -- на лучшей дорожке скорость набралась бы, пока открывается окно
	sync()
	open("rebirth")
	tap("заново: мало скорости", win(L.t("rebirth_do")), said(L.t("rebirth_need", L.num(Balance.rebirthNeed(0)))))
	data.Speed, data.Best = Balance.rebirthNeed(0) + 5, 0
	coins(1e9)
	task.wait(1.1)
	tap("заново: сначала лес", win(L.t("rebirth_do")), said(L.t("rebirth_far")))
	data.Best = Balance.REBIRTH_FROM
	sync()
	task.wait(1.1) -- скорость на экран приходит раз в секунду
	tap("начать заново", win(L.t("rebirth_do")), function() return data.Rebirths == 1 and data.Speed < 1000 and money() < 1e8 end) -- не ноль: «Путь каюра» мог тут же дать награду
	check("окно закрылось", till(function() return title() == nil end))
	hatched("перерождение", Enum.KeyCode.Space)
end

---------------------------------------------------------------------------
-- 6. Трасса: следы, торговец, лучшие
---------------------------------------------------------------------------
-- Кнопка карточки по месту в сетке: доля ширины и строка.
local function cell(x, y)
	for _, row in buttons() do
		local card = row.o.Parent
		if row.o:IsDescendantOf(C.gui.Windows) and card:IsA("GuiObject") and card.Size.X.Scale > 0 and card.Size.X.Scale < 0.3 and math.abs(card.Position.X.Scale - x) < 0.01 and math.abs(card.Position.Y.Offset - y) < 20 then
			return row.o
		end
	end
	return nil
end
local function trail()
	-- Товары меняются каждые пять минут. Если до смены меньше пятнадцати секунд, сначала её дождаться.
	local rest = Balance.WINDOW - os.time() % Balance.WINDOW
	if rest < 15 then
		task.wait(rest + 1.5)
	end
	open("tracks")
	buys("сменить трассу", win(L.name(Products.products.TrackReroll)), "TrackReroll", true)
	check("трасса сменилась", WS:GetAttribute("TrackSeed") ~= seed)
	data.Best = 3500
	coins(0)
	open("trade")
	tap("торговец: нет монет", cell(2 / 5, 26), said(L.t("not_enough")))
	tap("торговец: шансы яйца", cell(0, 26), function() return win(L.t("back")) end)
	tap("торговец: назад", win(L.t("back")), function() return cell(0, 26) end)
	coins(1e9)
	local goods = server.require(RS.Shared.Merchant).goods(WS:GetAttribute("Window"))
	for i, good in goods do
		local before = money()
		local id = server.require(RS.Shared.Merchant).offer(good, data.Best, data.Rebirths)
		local n = owned(id)
		local b = cell((i - 1) / 5, 26)
		if string.sub(id, 1, 4) == "egg_" then
			local _, cost = server.require(RS.Shared.Merchant).offer(good, data.Best, data.Rebirths)
			tap("яйцо у торговца: шансы", b, function() return win(L.t("back")) and holds("%", "Windows") end)
			b = win(L.num(cost))
		end
		tap("купить у торговца " .. good.kind, b, function() return data.Trade.Sold[i] == 1 and money() < before end)
		check("сказано, что куплено", till(said("+1 " .. L.item(id))))
		check("торговец отдал " .. id, owned(id) == n + 1, `{n} -> {owned(id)}`)
		task.wait(0.2)
	end
	check("разобранного товара не купить", till(function() return not cell(3 / 5, 26) and shows(L.t("sold_out"), "Windows") end))
	open("top")
	check("таблица рекордов заполнена", till(function() return shows("User 555", "Windows") end), screenNow())
	-- Чемпиона на сервере нет, а на пьедестале он со своим сильнейшим зверем.
	server.require(G.Podium).refresh()
	local champ = `4321|astral_leviathan:radiant:{PetData.level(90000)}:shadow|User 555`
	check("пьедестал: тот же первый, что в таблице", string.find("\n" .. WS:GetAttribute("Podium") .. "\n", "\n" .. champ .. "\n", 1, true), WS:GetAttribute("Podium"))
	check("пьедестал: в лагере его имя и метры", till(function()
		for _, t in WS:GetDescendants() do
			if t:IsA("TextLabel") and t.Text == "User 555\n" .. L.t("far", L.far(4321)) then
				return true
			end
		end
		return false
	end, 5))
	tap("вкладка перерождений", win(L.t("rebirths")), function() return shows("User 556", "Windows") end)
	tap("вкладка недели", win(L.t("week")), function() return shows(L.t("top_empty"), "Windows") end)
	-- Быстрое листание упирается в ограничение частоты: пустой таблица от этого не становится.
	for _ = 1, 2 do
		for _, key in { "rebirths", "week", "top_best" } do
			press(win(L.t(key)))
		end
	end
	check("после быстрого листания таблица цела", till(function() return shows("User 555", "Windows") end))
end

---------------------------------------------------------------------------
-- 7. Сегодня: дела, награда дня, посылки
---------------------------------------------------------------------------
local function today()
	for _, q in data.Quests.List do
		q.have, q.claimed = q.goal, false
	end
	sync()
	open("m_today")
	for i, q in data.Quests.List do
		local def = server.require(RS.Shared.QuestPool).byId[q.id]
		local prize = def.reward
		local id = server.require(RS.Shared.Eggs).fit(prize.item, server.require(RS.Shared.Zones).indexAt(data.Best)) -- яйцо не дальше следующего мира
		local n = owned(id)
		tap("забрать за дело " .. q.id, till(function() return onCard(L.name(def), L.t("claim")) end), function() return q.claimed or data.Quests.List[i].claimed end)
		check("за дело " .. q.id .. " выдано " .. id, owned(id) == n + prize.count, `{n} -> {owned(id)}`)
		sync()
		check("второй раз за дело не забрать", till(function() return not onCard(L.name(def), L.t("claim")) end))
	end
	local n = have("potion_speed")
	tap("забрать награду дня", till(function() return onCard(L.t("t_daily"), L.t("claim")) end), function() return have("potion_speed") == n + 1 end)
	check("второй раз не забрать", till(function() return shows(L.t("tomorrow"), "Windows") and not onCard(L.t("t_daily"), L.t("claim")) end))
	local function due(at) -- проверка идёт третью минуту, первая посылка к этому времени уже пришла бы
		for _, side in { server, C } do
			for _, gift in side.require(RS.Shared.Balance).gifts do
				gift.at = at
			end
		end
	end
	due(9e6)
	task.wait(0.4) -- награда дня перерисовала окно
	tap("посылка ещё не пришла", onCard(L.t("t_gift")), said(L.t("too_early")))
	due(0)
	for i = 1, #Balance.gifts do
		task.wait(0.3)
		local gift = Balance.gifts[i]
		local was, plus = owned(gift.kind), if gift.kind == "coins" then 150 else gift.amount
		tap("посылка " .. i, till(function() return onCard(L.t("t_gift"), L.t("claim")) end), function() return owned(gift.kind) >= was + plus end)
		check("в посылке " .. i .. " то, что обещано: " .. gift.kind, owned(gift.kind) >= was + plus, `{was} -> {owned(gift.kind)}`)
	end
	check("посылки кончились", till(function() return shows(L.t("claimed"), "Windows") and not onCard(L.t("t_gift")) end))
end

---------------------------------------------------------------------------
-- 8. Настройки и коды
---------------------------------------------------------------------------
local function settings()
	open("settings")
	task.wait(0.6) -- последняя посылка ещё перерисует окно, а кнопки «Вкл» на вид одинаковы
	for key, group in { music = "Music", sound = "Effects" } do
		local other = if key == "music" then "Effects" else "Music"
		local function loud(name)
			return SoundService:FindFirstChild(name).Volume > 0
		end
		check(key .. " слышно", loud(group))
		tap(key .. " выключить", onCard(L.t(key), L.t("on")), function() return data.Settings[key] == true and onCard(L.t(key), L.t("off")) end)
		check(key .. " молчит, остальное слышно", till(function() return not loud(group) end, 1) and loud(other))
		tap(key .. " включить", onCard(L.t(key), L.t("off")), function() return data.Settings[key] == false and onCard(L.t(key), L.t("on")) end)
		check(key .. " снова слышно", till(function() return loud(group) end, 1))
	end
	tap("вызовы на гонку выключить", onCard(L.t("duel_set"), L.t("on")), function() return data.Settings.duel_off == true and onCard(L.t("duel_set"), L.t("off")) end)
	tap("вызовы на гонку включить", onCard(L.t("duel_set"), L.t("off")), function() return data.Settings.duel_off == false and onCard(L.t("duel_set"), L.t("on")) end)
	tap("снежки выключить", onCard(L.t("snow_set"), L.t("on")), function() return data.Settings.snow_off == true and onCard(L.t("snow_set"), L.t("off")) end)
	tap("снежки включить", onCard(L.t("snow_set"), L.t("off")), function() return data.Settings.snow_off == false and onCard(L.t("snow_set"), L.t("on")) end)
	-- У сервера проверки язык Roblox английский: второй язык русский. Меняется сразу, без перезахода.
	check("сначала всё на английском", not L.ru and not C.mod("Ui").auto and not data.Settings.ru)
	tap("русский включить", win("Русский"), function() return L.ru and title() == "Настройки" and find("Питомцы", C.gui.Camp) and data.Settings.ru == true end)
	task.wait(0.3)
	tap("английский вернуть", till(function() return win("English") end), function() return not L.ru and title() == "Settings" and find("Pets", C.gui.Camp) and not data.Settings.ru end)
	-- Язык сменили в меню Roblox: экран идёт следом, прежний выбор в наших настройках снят.
	C.menu.LocaleId = "ru-ru"
	check("меню Roblox: русский", till(function() return L.ru and title() == "Настройки" and find("Питомцы", C.gui.Camp) end, 3), title())
	tap("английский в настройках сильнее меню", win("English"), function() return not L.ru and data.Settings.en == true and title() == "Settings" end)
	C.menu.LocaleId = "de-de"
	check("меню Roblox: немецкий переводит Roblox", till(function() return C.mod("Ui").auto and not L.ru and data.Settings.en == false end, 3))
	C.menu.LocaleId = "en-us"
	check("меню Roblox: английский", till(function() return not C.mod("Ui").auto and not L.ru end, 3))
	for _, row in { { {}, "en-us", false, false }, { {}, "ru-ru", true, false }, { {}, "es-es", false, true }, { { ru = true }, "en-us", true, false }, { { en = true }, "es-es", false, false }, { { en = true, ru = true }, "ru-ru", false, false } } do
		L.locale = row[2]
		local auto = L.pick(row[1])
		check(`язык {row[2]} en {row[1].en} ru {row[1].ru}`, L.ru == row[3] and auto == row[4], `{L.ru} {auto}`)
	end
	L.ru, L.locale = false, "en-us"
	-- Окно «Как играть» и обучение с начала.
	tap("подсказки снова", onCard(L.t("how"), L.t("hints_again")), function() return data.Learned.ball == 1 and shows(L.t("hints_ok"), "Pops") end)
	tap("как играть", onCard(L.t("how"), L.t("how_open")), function() return title() == L.t("guide") end)
	data.Settings.g_done = true
	sync()
	tap("обучение снова", win(L.t("how_again")), function() return title() == nil and C.mod("Guide").active() end, 8)
	tap("обучение пропустить", till(function() return find(L.t("skip"), C.gui.Guide) end), function() return data.Settings.g_done == true and not C.mod("Guide").active() end)
	till(function() return C.gui.Guide:FindFirstChild("News", true) end, 2)
	C.mod("Guide").closeNews() -- карточка о новом мире выходит по часам и держит окно «Вдвоём»
	check("обучение пропущено: окна «Вдвоём» сразу нет", not till(function() return C.gui.Duo:FindFirstChild("Duo", true) end, 2), screenNow())
	data.Runs += 1
	sync()
	films("обучение пропущено")
	open("settings")
	local function code(text)
		local box = C.gui.Windows:FindFirstChildWhichIsA("TextBox", true)
		C.typing = box
		box.Text = text
		task.wait(0.05)
		key(Enum.KeyCode.Backspace)
		check("стереть букву в коде: окно на месте", title() ~= nil)
		C.typing = nil
	end
	-- Пока игрок печатает, окно не перерисовывается, а набранное не теряется и потом.
	code("SLE")
	sync()
	check("недописанный код уцелел", C.gui.Windows:FindFirstChildWhichIsA("TextBox", true).Text == "SLE")
	code("nope")
	tap("неверный код", win(L.t("redeem")), said(L.t("code_bad")))
	code("sled")
	local n = have("potion_speed")
	tap("верный код", win(L.t("redeem")), said(L.t("code_ok")))
	check("код выдал вещи", have("potion_speed") == n + 2)
	code("sled")
	tap("код второй раз", win(L.t("redeem")), said(L.t("code_used")))
	-- Слишком быстро: верный код нельзя назвать несуществующим.
	code("yeti")
	n = have("potion_coins")
	press(win(L.t("redeem")))
	check("быстрый ввод: верный код не назван неверным", not till(said(L.t("code_bad")), 0.8))
	if have("potion_coins") == n then
		task.wait(4)
		tap("тот же код чуть позже", win(L.t("redeem")), function() return have("potion_coins") == n + 2 end)
	end
	press(cross())
end

---------------------------------------------------------------------------
-- 9. Заезд: руль, прыжок, рывок, поимка, спасение, итог, лассо
---------------------------------------------------------------------------
local K = Enum.KeyCode
-- Ждёт, пока хранитель выйдет и сани поедут под управлением. Препятствия дальше не страшны.
local function driving(name, wait)
	C.speed = 3 -- выход хранителя каждый раз смотреть незачем, а задача в облаке живёт не дольше пяти минут
	check(name .. ": сани едут", till(function() return RunView.active and C.sim and C.sim.t > 0.05 and not C.sim.caught end, wait or 6))
	C.speed = 1
	bend(function(s) s.ghost = 1e9 end)
end
local function ride(name, b)
	C.sim = nil
	tap(name, b, function() return RunView.active end, 3)
	driving(name)
end
local function go()
	return find(L.t("go"), C.gui.Camp)
end
-- «Старт» с несколькими мирами открывает выбор: там жмём самый дальний из открытых.
local tapped = press
press = function(b, twice)
	local start = b and words(b) == L.t("go") and b:IsDescendantOf(C.gui.Camp)
	local ok, why = tapped(b, twice)
	if start and ok and title() == L.t("tracks") then
		local open = 0
		for _, row in buttons() do
			open += if row.o:IsDescendantOf(C.gui.Windows) and words(row.o) == L.t("world_go") then 1 else 0
		end
		return tapped(win(L.t("world_go"), open))
	end
	return ok, why
end
-- Хранитель догоняет. Возвращает кнопку «Вырваться». Короче ста метров сервер заездом не считает.
local function catch()
	bend(function(s) s.ghost, s.held, s.lead, s.d = 0, 0, -5, math.max(s.d, s.from + 400) end)
	return till(function() return find(L.t("call"), C.gui.Over) end, 6)
end
local function sheet()
	return C.gui.Over:FindFirstChildWhichIsA("TextLabel", true)
end
-- Каюр спрыгивает сам: одного нажатия хватает, где бы сани ни были (замечание 01.01.2027: срабатывала не с первого раза).
local function hopOff(name)
	local Hop = C.mod("Hop")
	local function bail()
		local o = C.gui.Ride:FindFirstChild("Bail", true)
		return if o and o.Visible then o else nil
	end
	bend(function(s) s.ghost, s.d = 1e9, math.max(s.d, s.from + 200) end)
	-- Дорога у каждого заезда своя: пока впереди великан, горка или ворота, кнопки нет (RunView.canBail). Игрок дождался бы её.
	local b = till(bail, 30)
	check(name .. ": кнопка есть", b, screenNow())
	local at = os.clock()
	tap(name .. ": спрыгнуть с первого раза", b, function() return C.sim.quit and Hop.on() and not bail() end, 9)
	at = os.clock()
	check(name .. ": сцена, потом конец", till(function() return not Hop.busy() end, 6) and os.clock() - at > 2, os.clock() - at)
end
local function turns(name, code, side)
	local k = { UserInputType = Enum.UserInputType.Keyboard, KeyCode = code, Position = Vector3.zero }
	C.input.InputBegan:Fire(k, false)
	check(name .. " рулит", till(function() return C.sim.vx * side > 15 end, 1), C.sim.vx)
	C.input.InputEnded:Fire(k, false)
	check(name .. " отпущена, сани выровнялись", till(function() return math.abs(C.sim.vx) < 3 end, 2), C.sim.vx)
end
local function jumps(name, act)
	till(function() return not C.sim.air end)
	act()
	check(name .. ": прыжок", till(function() return C.sim.air end, 0.5))
end
local function mushes(name, act)
	bend(function(s) s.nitro, s.energy = 0, 1 end)
	act()
	check(name .. ": рывок", till(function() return C.sim.nitro > 0 and C.sim.energy < 0.2 end, 0.5), C.sim.energy)
end
local function runs()
	for _, id in { "l_roller", "l_swing", "l_pulse", "l_drop", "l_mud", "l_bounce", "l_ramp", "l_egg", "l_power", "l_wild" } do
		data.Settings[id] = true
	end
	data.Settings.g_trade, data.Settings.g_fuse = true, true -- карточки подсказок выходят по часам и закрыли бы «Старт»
	data.FreeRevive, data.Speed, data.Runs = -1, 5e3, 3
	data.Journey = { Step = 1000, Have = 0 } -- награды «Пути каюра» не должны сойти за плату за заезд
	sync()
	local from = #asked
	local b = go()
	-- Заезд просят дважды и тут же открывают окно: заезд один, окно на дорогу не попадает.
	press(b)
	press(b, true)
	press(find(L.t("m_pets"), C.gui.Camp))
	driving("в путь")
	local n = 0
	for i = from + 1, #asked do
		n += if asked[i][1] == "Run.Start" then 1 else 0
	end
	check("двойное нажатие начинает один заезд", n == 1, n)
	check("окно не осталось поверх заезда", title() == nil, title())
	check("сани едут с купленным", math.abs(C.sim.stats.cruise / State.data.stats.cruise - 1) < 0.01 and C.sim.stats.basket == State.data.stats.basket, Http:JSONEncode({ C.sim.stats, State.data.stats }))
	server.require(G.Push)("Announce"):Fire(player, { kind = "pass" })
	server.require(G.Push)("Journey"):Fire(player, { step = 1, item = "treat", count = 1 })
	check("в заезде: ответ на покупку виден", till(function() return shows(L.t("pass_wait"), "Pops") end, 1))
	task.wait(1)
	check("в заезде: доска награды ждёт конца", not holds(L.t("step_done"), "Pops"))
	local under -- что закрыло хоть одну отметку тропы
	for _, o in C.gui.Ride:FindFirstChild("Guard", true).Parent:GetChildren() do
		under = under or covered(o)
	end
	check("ответы не закрыли тропу погони", not under, under)
	if title() then
		C.mod("Windows").close()
	end
	turns("A", K.A, -1)
	turns("стрелка влево", K.Left, -1)
	turns("D", K.D, 1)
	turns("стрелка вправо", K.Right, 1)
	local stick = { UserInputType = Enum.UserInputType.Gamepad1, KeyCode = K.Thumbstick1, Position = Vector3.new(-0.9, 0, 0) }
	C.input.InputChanged:Fire(stick, false)
	check("стик рулит", till(function() return C.sim.vx < -15 end, 1), C.sim.vx)
	stick.Position = Vector3.new(0.05, 0, 0)
	C.input.InputChanged:Fire(stick, false)
	check("стик отпущен, сани выровнялись", till(function() return math.abs(C.sim.vx) < 3 end, 2), C.sim.vx)
	for name, code in { ["пробел"] = K.Space, W = K.W, ["стрелка вверх"] = K.Up, ["геймпад A"] = K.ButtonA } do
		jumps(name, function() key(code) end)
	end
	jumps("кнопка прыжка", function() press(find(L.t("jump"), C.gui.Ride)) end)
	for name, code in { ["левый Shift"] = K.LeftShift, ["правый Shift"] = K.RightShift, E = K.E, ["геймпад X"] = K.ButtonX, ["геймпад R2"] = K.ButtonR2 } do
		mushes(name, function() key(code) end)
	end
	mushes("кнопка рывка", function() press(find(L.t("mush"), C.gui.Ride)) end)
	bend(function(s) s.nitro, s.energy = 0, 0.1 end)
	press(find(L.t("mush"), C.gui.Ride))
	check("рывок без сил не начинается", C.sim.nitro == 0)
	-- Игрок печатает в чате: буквы не рулят и не прыгают.
	local function typed()
		C.speed = 0 -- кадры стоят: ввод читает проверка, а не сани
		task.wait(0.05)
		C.mod("Controls").read()
		key(K.Space)
		key(K.E)
		local r = C.mod("Controls").read()
		C.speed = 1
		return r.jump, r.nitro
	end
	C.typing = {}
	local jump, nitro = typed()
	check("набор в чате сани не трогает", not jump and not nitro)
	C.typing = nil
	jump, nitro = typed()
	check("те же клавиши без набора: прыжок и рывок", jump and nitro)
	-- Клавиша зажата, а окно игры потеряло фокус: отпускания Roblox не пришлёт.
	C.input.InputBegan:Fire({ UserInputType = Enum.UserInputType.Keyboard, KeyCode = K.D, Position = Vector3.zero }, false)
	till(function() return C.sim.vx > 15 end, 1)
	C.input.WindowFocusReleased:Fire()
	check("после потери фокуса руль отпущен", till(function() return math.abs(C.sim.vx) < 3 end, 1), C.sim.vx)
	C.input.InputEnded:Fire({ UserInputType = Enum.UserInputType.Keyboard, KeyCode = K.D, Position = Vector3.zero }, false)

	-- Поимка: бесплатно раз в сутки, потом за Robux.
	b = catch()
	check("первое спасение даром", b and find(L.t("free"), b.Parent) == b)
	tap("вырваться даром", b, function() return not C.sim.caught and not sheet() end, 9) -- Бо бежит и отбивает 6,6 с
	check("бесплатное спасение потрачено", data.FreeRevive == math.floor(os.time() / 86400))
	driving("после спасения")
	b = catch()
	check("второе за Robux, цена на кнопке", till(function() return find(utf8.char(0xE002) .. "19", C.gui.Over) == b end), b and words(b))
	buys("вырваться за Robux", b, "Revive", true)
	check("сани снова едут", till(function() return not C.sim.caught and not sheet() end, 9))
	driving("после покупки")
	-- Покупка дошла позже, чем закрылось окно.
	buys("вырваться, деньги идут долго", catch(), "Revive", true, true)
	check("сани едут, когда деньги дошли", till(function() return not C.sim.caught and not sheet() end, 9))
	driving("после долгой покупки")
	-- Зверь ушёл: на итоге его можно вернуть.
	local wild
	for _, w in C.require(RS.Shared.Track).wildOf(C.sim.seed) do
		if w.pet ~= "" and w.d < 3000 then
			wild = w
			break
		end
	end
	bend(function(s) s.d, s.lost = wild.d + 30, wild.zone end)
	data.Best = 0
	local purse = money()
	buys("отказ платить", catch(), "Revive", false)
	check("заезд закончен, итог на экране", till(function() return not RunView.active and find(L.t("again"), C.gui.Over) end, 9)) -- после отказа Бо можно позвать ещё 4 секунды
	check("рекорд записан", data.Best > wild.d - 1, data.Best)
	paid("итог заезда", money() - purse)
	check("за заезд заплачено", money() >= purse + Balance.distanceCoins(data.Best), money() - purse)
	n = P.petCount(data)
	local lasso = find(L.t("lasso"), C.gui.Over)
	buys("лассо, отказ", lasso, "Lasso", false)
	task.wait(0.3)
	lasso = find(L.t("lasso"), C.gui.Over)
	check("после отказа лассо можно купить снова", lasso)
	if lasso then
		buys("лассо", lasso, "Lasso", true)
		hatched("зверь на лассо", Enum.KeyCode.Space)
		check("зверь вернулся", P.petCount(data) == n + 1)
		check("купленное лассо убрано с итога", not find(L.t("lasso"), C.gui.Over))
	end
	-- Итог и окна не лежат друг на друге.
	press(find(L.t("m_pets"), C.gui.Camp))
	task.wait(0.4)
	check("окно и итог не открыты вместе", not (title() and sheet()))
	if title() then
		press(cross())
	end
	if sheet() then
		ride("ещё раз", find(L.t("again"), C.gui.Over))
	else
		ride("в путь", go())
	end
	check("итог убран с дороги", not sheet())
	hopOff("свой конец")
	check("свой конец: заплачено за метры", till(function() return find(L.t("again"), C.gui.Over) end, 6) and data.Runs > 3, screenNow())
	ride("и снова в путь", find(L.t("again"), C.gui.Over))
	local Zones = server.require(RS.Shared.Zones)
	-- Одна подсказка на итоге: что помешало и чем лечится. Кнопка покупает сразу.
	local function cure()
		local f = C.gui.Over:FindFirstChild("Cure", true)
		return f and f.Visible and (if f:IsA("GuiButton") then f else f:FindFirstChildWhichIsA("GuiButton", true))
	end
	data.Tread, data.Up = 1, {}
	coins(1e6)
	catch()
	tap("сдаться", find(L.t("give_up"), C.gui.Over), function() return not RunView.active and find(L.t("again"), C.gui.Over) end, 4)
	check("итог: сказано, что помешало", till(function() return shows(L.t("why_slow", L.name(PetData.pets[Zones.list[C.sim.zone].guard])), "Over") end, 1), screenNow())
	tap("итог: лечение куплено сразу", cure(), function() return data.Tread == 2 end)
	check("итог: второй раз не купить", till(function() return not cure() and shows(L.t("why_done"), "Over") end), screenNow())
	-- Окно «Вдвоём»: один раз, закрыть сразу нельзя, начатое не теряется.
	local function duo(name)
		return C.gui.Duo:FindFirstChild(name, true)
	end
	local learned = data.Settings.g_done
	data.Settings.g_done, data.Settings.duo = true, nil
	sync()
	till(function() return State.data.settings.g_done == true and State.data.settings.duo == nil end, 3)
	C.mod("Duo").load() -- сцены собираются на старте заезда, а этот начался раньше, чем стёрли отметку
	check("вдвоём: сцены собраны", till(C.mod("Duo").due, 20), screenNow())
	tap("итог: в лагерь", find(L.t("camp"), C.gui.Over), function() return not sheet() and duo("Duo") end)
	check("вдвоём: сразу не закрыть", duo("Close") and not shut(), screenNow())
	local Env, Loading = C.mod("Env"), C.require(game.ReplicatedFirst.First.Loading)
	local function gone() -- после окна: сцен нет, камера у игрока, свет лагеря
		return not workspace:FindFirstChild("DuoFilm") and not Env.stage and C.mod("World").stage == nil and Env.camera().CameraType == Enum.CameraType.Custom and Env.camera().FieldOfView == 70
	end
	local was = Env.camera().CFrame
	check("вдвоём: момент идёт", till(function() return Env.camera().CFrame ~= was end, 2))
	check("вдвоём: крестик после первого момента", till(shut, 12), screenNow())
	tap("вдвоём: третий момент", duo("Moment3"), function() return duo("Moment3") and duo("Moment3").Rail.Visible end, 8)
	tap("вдвоём: закрыть", shut(), function() return not duo("Duo") and Hud.free() and data.Settings.duo == true end)
	check("вдвоём: всё убрано", till(gone, 8))
	check("вдвоём: лагерь снова на экране", till(go))
	check("вдвоём: второй раз не выходит", not Hud.duo())
	State.data.settings.duo = nil
	C.mod("Duo").load() till(C.mod("Duo").due, 20) -- закрытое окно свои сцены убрало
	local went = false
	Hud.duo(function() went = true end)
	tap("вдвоём: позвать", till(function() return duo("Call") end), function() return not duo("Duo") and went end)
	-- Поломки: закрыли, пока остальные моменты ещё строятся; модели не скачаны; начался заезд.
	till(gone, 8)
	local Duo = C.mod("Duo")
	Duo.show(nil, true)
	task.wait(0.4)
	Duo.close()
	check("вдвоём: закрыто посреди сборки, сцен не осталось", till(gone, 8))
	local has, now = Loading.has, Loading.now
	local ready = false
	Loading.has = function() return true end
	Loading.now = function() while not ready do task.wait() end end
	Duo.show(nil, true)
	task.wait(1.2)
	check("вдвоём: модели качаются, окно ждёт с картинкой", duo("Veil") and duo("Veil").BackgroundTransparency < 0.01 and duo("Veil"):FindFirstChildWhichIsA("ImageLabel", true) ~= nil, screenNow())
	ready = true
	check("вдвоём: скачалось, момент пошёл", till(function() return duo("Moment1") and duo("Moment1").Rail.Visible and duo("Veil").BackgroundTransparency > 0.9 end, 20), screenNow())
	Duo.close()
	till(gone, 8)
	Loading.has, Loading.now = function() return false end, function() end
	went = false
	Duo.show(function() went = true end, true)
	check("вдвоём: не скачалось совсем, игра идёт дальше", till(function() return went and not duo("Duo") end, 10), screenNow())
	Loading.has, Loading.now = has, now
	till(gone, 8)
	went = false
	Duo.show(function() went = true end, true)
	till(function() return duo("Moment1") and duo("Moment1").Rail.Visible end, 20)
	Env.player:SetAttribute("Running", true)
	check("вдвоём: начался заезд, окно убрано, камеру не трогаем", till(function() return not duo("Duo") and not workspace:FindFirstChild("DuoFilm") end, 8) and not went)
	Env.player:SetAttribute("Running", nil)
	Env.camera().CameraType, Env.camera().FieldOfView = Enum.CameraType.Custom, 70
	Hud.show(true)
	data.Settings.g_done = learned
	sync()
	-- Окно покупки не открылось (у Roblox уже висело другое): из сцены поимки есть выход.
	ride("заезд из лагеря", go())
	tap("вырваться, покупка молчит", catch(), function() return dialog end)
	dialog = nil
	tap("вырваться ещё раз", till(function() return find(L.t("call"), C.gui.Over) end), function() return dialog end)
	tap("сдаться, не дождавшись покупки", till(function() return find(L.t("give_up"), C.gui.Over) end), function() return not RunView.active and find(L.t("again"), C.gui.Over) end, 4)
	-- Деньги дошли, когда заезд уже кончился.
	b = data.Calls
	pay(true)
	check("опоздавший зов остался за игроком, и об этом сказано", data.Calls == b + 1 and till(function() return shows(L.t("call_kept"), "Pops") end), data.Calls)
	check("заезд не ожил", not RunView.active)
	ride("ещё раз", find(L.t("again"), C.gui.Over))
	-- Игрок ничего не нажал: через шесть секунд итог.
	catch()
	local tread, up, spare = data.Tread, data.Up, data.Sleds
	data.Tread, data.Up, data.Sleds = #Balance.treadmills, {}, {}
	for _, id in Balance.UPGRADE_ORDER do
		data.Up[id] = Balance.upgrades[id].max
	end
	for id in Balance.sleds do
		data.Sleds[id] = true
	end
	sync()
	check("без нажатий заезд кончается сам", till(function() return not RunView.active and find(L.t("again"), C.gui.Over) end, 9))
	-- Покупать нечего: кнопка ведёт тренировать питомца. Все устали: кнопки нет, сказано ехать ещё.
	check("итог: покупать нечего, зовут тренировать питомца", till(function() return cure() and shows(L.t("why_drill"), "Over") end, 2), screenNow())
	tap("итог: тренировать", cure(), function() return not sheet() and Hud.training and C.gui:FindFirstChild("Drill") end, 6)
	local function out()
		for _, row in buttons() do
			if row.screen == "Drill" and row.o.Size.Y.Offset == 46 then
				return row.o
			end
		end
		return nil
	end
	press(till(out, 6))
	press(till(function() return find(L.t("camp"), C.gui.Drill) end, 4))
	check("после тренировки снова лагерь", till(function() return not Hud.training and go() end, 6), screenNow())
	for _, p in data.Pets do
		p.t = workspace:GetAttribute("Window") or 0
	end
	sync()
	Hud.result({ distance = 900, coins = 5, eggs = {} }, { crashes = 0, zone = 1 })
	check("итог: все устали, кнопки нет", till(sheet, 3) and till(function() return not cure() and shows(L.t("why_run"), "Over") end, 2), screenNow())
	Hud.closeResult()
	data.Tread, data.Up, data.Sleds = tread, up, spare
	sync()
	-- Сервер не ответил.
	offline = true
	tap("в путь без связи", go(), said(L.t("failed")))
	check("игрок остался в лагере", not RunView.active and go())
	open("pets")
	tap("окно без связи", win(L.t("best_team")), said(L.t("no_link")))
	offline = false
	press(cross())
	-- Круг у ворот.
	local root = player.Character.HumanoidRootPart
	local ring
	root.CFrame = CFrame.new(0, 4, C.mod("Path").START_Z + 72)
	check("круг у ворот начинает заезд", till(function() return RunView.active end, 3))
	driving("от ворот")
	catch()
	press(find(L.t("give_up"), C.gui.Over))
	till(function() return find(L.t("camp"), C.gui.Over) end, 5)
	press(find(L.t("camp"), C.gui.Over))

	-- Миры за скорость: карточка об открытии, полоса сверху, окно, старт из выбранного, закрытые ворота.
	data.Settings.g_done, data.Speed = true, Zones.list[3].need
	data.Best = 100
	sync()
	-- Скорости хватает, а сам не доезжал: зовут доехать, начать отсюда нельзя.
	check("мир открылся за скорость: карточка зовёт доехать", till(function() return shows(L.t("g_world_d"), "Guide") and find(L.t("go"), C.gui.Guide) end, 6), screenNow())
	tap("карточка мира: крестик", C.gui.Guide:FindFirstChild("Close", true), function() return not C.gui.Guide:FindFirstChild("News", true) end)
	data.Best = Zones.list[3].start + 10
	sync()
	local card = till(function()
		press(C.gui.Offer:FindFirstChild("Close", true)) -- предложение зверя могло выйти раньше
		return find(L.t("world_go"), C.gui.Guide)
	end, 9)
	check("доехал сам: карточка предлагает начать отсюда", card and shows(L.t("g_start_d"), "Guide"), screenNow())
	ride("из карточки в новый мир", card)
	check("старт из третьего мира", C.sim.home == 3 and C.sim.from > Zones.list[3].start and C.sim.stop == Zones.list[4].start - 300, `{C.sim.home} {C.sim.stop}`)
	catch()
	press(find(L.t("give_up"), C.gui.Over))
	tap("после заезда из мира: в лагерь", till(function() return find(L.t("camp"), C.gui.Over) end, 5), function() return not sheet() and go() end)
	-- Карточка цели, которую выполняют в заезде: едет только после «Поехали».
	data.Journey = { Step = 19, Have = 0 }
	sync()
	tap("цель: спросили", till(function() return find(L.t("j_smash"), C.gui.Camp) end), function() return find(L.t("go_yes"), C.gui.Over) end)
	ride("цель: поехали", find(L.t("go_yes"), C.gui.Over))
	check("цель: вопроса поверх заезда нет", not sheet())
	catch()
	press(find(L.t("give_up"), C.gui.Over))
	tap("цель: в лагерь", till(function() return find(L.t("camp"), C.gui.Over) end, 5), function() return not sheet() and go() end)
	data.Journey = { Step = 1000, Have = 0 }
	sync()
	tapped(go())
	check("«Старт» открывает выбор мира", till(function() return title() == L.t("tracks") end, 2), title())
	local starts = 0
	for _, row in buttons() do
		starts += if row.o:IsDescendantOf(C.gui.Windows) and words(row.o) == L.t("world_go") then 1 else 0
	end
	check("начать можно из трёх миров, остальные ждут", starts == 3, starts)
	ride("старт из второго мира", win(L.t("world_go"), 2))
	check("выбран второй мир", C.sim.home == 2, C.sim.home)
	purse = money()
	bend(function(s) s.d, s.lead = s.stop - 60, 60 end)
	check("закрытые ворота кончают заезд итогом", till(function() return not RunView.active and find(L.t("again"), C.gui.Over) end, 15), screenNow())
	check("за дорогу до ворот заплачено", money() > purse, money() - purse)
	press(find(L.t("camp"), C.gui.Over))
end

---------------------------------------------------------------------------
-- 10. Магазин
---------------------------------------------------------------------------
local function shop()
	C.mod("Offer").tick = function() return false end -- предложение, вышедшее само, закрыло бы кнопки посреди проверки
	local Packs = require(RS.Shared.Packs)
	data.Runs, data.Best = 3, math.max(data.Best, 9100)
	sync()
	tap("стартовый набор: показать, что внутри", till(function() local b = C.gui.Camp:FindFirstChild("Starter", true) return b and b.Visible and b end), function() return C.gui.Offer:FindFirstChild("Offer", true) end)
	check("набор: в окне зверь и вещи", (function()
		local all = words(C.gui.Offer)
		return string.find(all, L.name(PetData.pets[Packs.byKey.StarterPack.pet]), 1, true) and string.find(all, "×3", 1, true), all
	end)())
	buys("набор из окна", C.gui.Offer:FindFirstChild("Buy", true), "StarterPack", false)
	tap("набор: закрыть окно", C.gui.Offer:FindFirstChild("Close", true), function() return not C.gui.Offer:FindFirstChild("Offer", true) end)
	for _, key in { "PhoenixPack", "StarterPack" } do -- афиша открывает окно своего набора
		open("shop")
		tap("афиша " .. key, C.gui.Windows:FindFirstChild("Poster" .. key, true):FindFirstChild("Look"), function() return C.gui.Offer:FindFirstChild("Offer", true) and string.find(words(C.gui.Offer), L.name(Packs.byKey[key]), 1, true) end)
		tap("афиша " .. key .. ": закрыть окно", C.gui.Offer:FindFirstChild("Close", true), function() return not C.gui.Offer:FindFirstChild("Offer", true) end)
	end
	open("shop")
	local function pets2()
		return P.petCount(data)
	end
	-- Что меняет пропуск: было -> должно стать.
	local function drakkar()
		local was = data.Sled
		data.Sled = "sled_drakkar"
		local on = P.sled(player, data) == "sled_drakkar"
		data.Sled = was
		return if on then 1 else 0
	end
	local power = {
		SpeedX2 = { function() return P.rate(player, data) end, function(n) return n * 2 end }, CoinsX2 = { function() return P.coinMult(player) end, function(n) return n * 2 end },
		Vip = { function() return P.rate(player, data) end, function(n) return n * 1.2 end }, PackLeader = { function() return P.teamSlots(player, data) end, function(n) return n + 2 end },
		Nests = { function() return P.nestSlots(player) end, function(n) return n + 3 end }, Drakkar = { drakkar, function() return 1 end },
		Magnet = { function() return P.runStats(player, data).magnet end, function(n) return n + 14 end }, Lucky = { function() return P.luck(player, data) end, function(n) return n + 0.4 end },
	}
	local sky, skies = P.weather(), P.weather
	P.weather = function() return sky end -- погода меняется раз в пять минут и могла сменить удачу между «было» и «стало»
	local least = { TrainHour = function() return P.rate(player, data) * 3500 end } -- сама скорость тоже растёт, поэтому мало увидеть «больше»
	for _, key in { "CoinsS", "CoinsM", "CoinsL" } do
		least[key] = function() return math.max(400, Balance.distanceCoins(data.Best)) * Products.products[key].mult end
	end
	local inside2 = { StarterPack = { potion_speed = 3, potion_coins = 3 }, PhoenixPack = { potion_speed = 3, potion_coins = 3, treat = 20 }, DomePack = { potion_speed = 5, potion_coins = 5, treat = 40 }, Potions = { potion_speed = 3, potion_coins = 3 } }
	local gain = {
		StarterPack = pets2, PhoenixPack = pets2, DomePack = pets2, TrainHour = function() return data.Speed end, CoinsS = money, CoinsM = money, CoinsL = money,
		Potions = function() return have("potion_speed") end, YetiEvent = function() return WS:GetAttribute("YetiEvent") end, TrackReroll = function() return WS:GetAttribute("Window") end,
	}
	for _, source in { Products.passes, Products.products } do
		for key, def in source do
			if def.hidden or def.id == 0 then
				continue
			end
			local name = L.name(def)
			local pass = source == Products.passes
			if pass and player:GetAttribute("Pass_" .. key) then
				check(name .. ": уже куплено", onCard(name, L.t("owned")))
				continue
			end
			if not pass and not check(name .. ": проверка знает, что товар выдаёт", gain[key]) then
				continue -- новый товар: дописать его в gain
			end
			if pass and not check(name .. ": проверка знает, что пропуск меняет", power[key]) then
				continue
			end
			local before = if pass then power[key][1]() else gain[key]()
			local want = if pass then power[key][2](before) * 0.999 else before + (if least[key] then least[key]() else 1e-6)
			local items = {}
			for id in inside2[key] or {} do
				items[id] = have(id)
			end
			local pack = Packs.byKey[key]
			local function b()
				local poster = pack and C.gui.Windows:FindFirstChild("Poster" .. key, true)
				if pack then
					return poster and poster:FindFirstChild("Buy", true)
				end
				return onCard(name, utf8.char(0xE002) .. lookUp(def.id, if pass then Enum.InfoType.GamePass else Enum.InfoType.Product).PriceInRobux)
			end
			if pack then
				local price = utf8.char(0xE002) .. lookUp(def.id, Enum.InfoType.Product).PriceInRobux
				check(name .. ": на кнопке настоящая цена", till(function() return b() and string.find(words(b()), price, 1, true) end))
			else
				check(name .. ": на кнопке настоящая цена", till(b))
			end
			buys(name, b, key, true)
			if pack then
				hatched(name)
			end
			if pass then
				check(name .. ": теперь твоё", till(function() return player:GetAttribute("Pass_" .. key) and onCard(name, L.t("owned")) end))
				check(name .. ": действует", till(function() return power[key][1]() >= want end, 1), `{before} -> {power[key][1]()}, ждали {want}`)
			else
				-- Раз в пять минут меняется погода: метель ×2 могла кончиться между «было» и выдачей, тогда час стоит вдвое меньше.
				want = if key == "TrainHour" then math.min(want, before + least[key]()) else want
				check(name .. ": выдано", till(function() return gain[key]() >= want end), `{before} -> {gain[key]()}, ждали {want}`)
				for id, n in items do
					check(name .. ": внутри " .. id, have(id) == n + inside2[key][id], `{n} -> {have(id)}`)
				end
			end
			if key == "Potions" then
				open("potions")
				tap("выпить купленное", find(L.t("use"), C.gui.Windows:FindFirstChild("potion_speed", true)), function() return gain.Potions() == before + 2 end)
				task.wait(1) -- окно перерисовалось после выпитого
				buys("зелья из окна зелий", function() return find(L.t("w_Potions"), C.gui.Windows) end, "Potions", true)
				check("зелья из окна зелий: выдано", till(function() return gain.Potions() >= before + 2 + (want - before) end), gain.Potions())
				open("shop")
			end
			if pack then
				check(name .. ": второй раз не продаётся", till(function() return not b() end))
			elseif def.limit then
				check(name .. ": второй раз не продаётся", till(function() return onCard(name, L.t("owned")) end))
				local from = #asked
				press(onCard(name, L.t("owned")))
				task.wait(0.2)
				check(name .. ": купленное не спрашивает денег", not sent("Shop.PromptProduct", from) and not dialog)
			end
		end
	end
	P.weather = skies
	press(cross())
end

---------------------------------------------------------------------------
-- 10б. Набор купола: покупка целиком, первым двадцати 999, потом 2999. Полные гнёзда, повтор чека, выход между оплатой и выдачей
---------------------------------------------------------------------------
local function dome_()
	C.mod("Offer").tick = function() return false end
	local Packs = require(RS.Shared.Packs)
	local pack = Packs.byKey.DomePack
	local function mine() -- сколько таких зверей и один из них
		local n, one = 0, nil
		for uid, pet in data.Pets do
			if pet.s == pack.pet then
				n += 1
				one = uid
			end
		end
		return n, one
	end
	local function poster()
		local f = C.gui.Windows:FindFirstChild("PosterDomePack", true)
		return f and f:FindFirstChild("Buy", true)
	end
	data.Runs, data.Best = 3, math.max(data.Best, 9100)
	-- Гнёзда забиты до отказа, в упряжке три сильных, среди остальных один слабейший.
	local team = {}
	data.Pets, data.Team = {}, {}
	for i = 1, 3 do
		team[i] = P.addPet(data, "astral_leviathan", "normal", 90000)
	end
	data.Team = table.clone(team)
	while P.petCount(data) < Balance.PET_CAP do
		P.addPet(data, "storm_wolf", "normal")
	end
	local weak = nil
	for uid in data.Pets do
		if not weak and not table.find(team, uid) then
			weak = uid
		end
	end
	data.Pets[weak].s = "frost_jerboa"
	sync()
	open("shop")
	local shown = till(function() return poster() and string.find(words(poster()), "999", 1, true) and poster() end, 8)
	check("купол: афиша в магазине с ценой", shown and string.find(words(shown), "999", 1, true), shown and words(shown))
	local bull = C.gui.Windows:FindFirstChild("PosterPhoenixPack", true)
	check("купол: афиша рядом с быком, слева от него", bull and shown and bull.Position.Y == C.gui.Windows:FindFirstChild("PosterDomePack", true).Position.Y and bull.Position.X.Offset > 0)
	local treats, speed, purse = have("treat"), data.Speed, money()
	buys("купол, отказ", poster, "DomePack", false)
	task.wait(0.3)
	check("купол: отказался, ничего не выдано", mine() == 0 and have("treat") == treats and P.petCount(data) == Balance.PET_CAP)
	buys("купол", poster, "DomePack", true)
	hatched("купол")
	local n, uid = mine()
	check("купол: один зверь", n == 1, n)
	check("купол: уровень", uid and PetData.level(data.Pets[uid].x) == pack.level)
	check("купол: сразу в упряжке", table.find(data.Team, uid) ~= nil and player:GetAttribute("Team") and string.find(player:GetAttribute("Team"), pack.pet, 1, true))
	check("купол: гнёзда полны, ушёл слабейший, упряжка цела", P.petCount(data) == Balance.PET_CAP and data.Pets[weak] == nil and data.Pets[team[1]] and data.Pets[team[2]] and data.Pets[team[3]], P.petCount(data))
	check("купол: вкусняшки, ещё одна за ушедшего", have("treat") == treats + 41, have("treat") - treats)
	check("купол: скорость и монеты", data.Speed > speed and money() >= purse + math.max(400, Balance.distanceCoins(data.Best)) * pack.races)
	check("купол: умение в заезде", P.runStats(player, data).dome == 1)
	check("купол: след виден", player:GetAttribute("Flair") == "DomePack", player:GetAttribute("Flair"))
	open("shop")
	check("купол: второй раз не продаётся", till(function() return not poster() end))
	local r = C.require(RS.LihFolk.Net).Request("Shop.PromptProduct", "DomePack")
	check("купол: сервер второй раз не продаст", r and r.code == "LimitReached" and not dialog, r and r.code)
	press(cross())
	-- Roblox прислал тот же чек ещё раз.
	purse, treats = money(), have("treat")
	check("купол: повтор чека принят", market.ProcessReceipt(paper) == Enum.ProductPurchaseDecision.PurchaseGranted)
	check("купол: по повтору второй раз не выдано", mine() == 1 and money() == purse and have("treat") == treats and P.petCount(data) == Balance.PET_CAP)
	-- Перезашёл: зверь на месте, повтор старого чека снова ничего не даёт.
	local old = paper
	leave()
	client("Newbie", 101, {})
	till(function() return State.data and C.gui:FindFirstChild("Camp") and find(L.t("go"), C.gui.Camp) end, 20)
	check("купол: после возвращения зверь в упряжке", mine() == 1 and table.find(data.Team, (select(2, mine()))) ~= nil)
	check("купол: старый чек после возвращения", market.ProcessReceipt(old) == Enum.ProductPurchaseDecision.PurchaseGranted and mine() == 1, (mine()))
	-- Другой игрок заплатил и вышел раньше, чем чек дошёл.
	leave()
	client("Second", 104, {})
	data.Settings.duo = true
	check("купол: у другого игрока зверя нет", mine() == 0)
	local late = { PlayerId = 104, ProductId = Products.products.DomePack.id, PurchaseId = Http:GenerateGUID(false), CurrencySpent = 1, PlaceIdWherePurchased = 1 }
	leave()
	check("купол: вышел после оплаты, чек ждёт", market.ProcessReceipt(late) == Enum.ProductPurchaseDecision.NotProcessedYet)
	client("Second", 104, {})
	check("купол: вернулся, чек дошёл", market.ProcessReceipt(late) == Enum.ProductPurchaseDecision.PurchaseGranted)
	check("купол: зверь выдан один раз", mine() == 1 and table.find(data.Team, (select(2, mine()))) ~= nil, (mine()))
	check("купол: повтор после выдачи", market.ProcessReceipt(late) == Enum.ProductPurchaseDecision.PurchaseGranted and mine() == 1, (mine()))
	-- Чек дошёл, и игрок вышел в ту же секунду: выданное сохранено.
	leave()
	client("Second", 104, {})
	check("купол: вышел сразу после выдачи, всё на месте", mine() == 1 and data.Packs.DomePack == Packs.VERSION, (mine()))
	check("купол: двое купили, осталось 18", WS:GetAttribute("LeftDomePack") == 18, WS:GetAttribute("LeftDomePack"))
end

-- Двадцать первых разобрали: цена 2999, а набор тот же. Часть 19.
local function late_()
	C.mod("Offer").tick = function() return false end
	local pack, Scarce = require(RS.Shared.Packs).byKey.DomePack, server.require(G.Scarce)
	local function mine()
		local n = 0
		for _, p in data.Pets do
			n += if p.s == pack.pet then 1 else 0
		end
		return n
	end
	local function poster()
		local f = C.gui.Windows:FindFirstChild("PosterDomePack", true)
		return f and f:FindFirstChild("Buy", true)
	end
	data.Runs, data.Best = 3, math.max(data.Best, 9100)
	sync()
	open("shop")
	local shown = till(function() return poster() and string.find(words(poster()), "999", 1, true) and poster() end, 8)
	check("купол: пока 999 и видно, сколько осталось", shown and string.find(words(shown), "999", 1, true) and not string.find(words(shown), "2999", 1, true) and shows(L.t("deal_left", 20, 20), "Windows"), shown and words(shown))
	for i = 1, 20 do
		Scarce.sold("DomePack", "x" .. i)
	end
	check("купол: цена на открытой афише сменилась сама", till(function() return string.find(words(poster()), "2999", 1, true) end, 6), words(poster()))
	check("купол: бирки «осталось» больше нет", C.gui.Windows:FindFirstChild("PosterDomePack", true):FindFirstChild("Left", true).Visible == false)
	local r = C.require(RS.LihFolk.Net).Request("Shop.PromptProduct", "DomePack")
	check("купол: по 999 сервер больше не продаёт", r and r.code == "SoldOut" and not dialog, r and r.code)
	buys("купол за 2999", poster, "DomeLate", true)
	hatched("купол за 2999")
	check("купол за 2999: один зверь и отметка покупки", mine() == 1 and State.data.purchases.DomePack == 1 and State.data.purchases.DomeLate == 1, (mine()))
	local mid = P.get(player) and select(2, P.get(player))
	check("купол за 2999: в топе доната 2999, а не 3998", server.require(G.Store).spent(player, mid) == 2999, server.require(G.Store).spent(player, mid))
	open("shop")
	check("купол за 2999: второй раз не продаётся", till(function() return not poster() end))
	r = C.require(RS.LihFolk.Net).Request("Shop.PromptProduct", "DomeLate")
	check("купол за 2999: сервер второй раз не продаст", r and r.code == "LimitReached" and not dialog, r and r.code)
end

---------------------------------------------------------------------------
-- 10а. Админ: сначала чужой ничего не видит, потом тот же игрок становится создателем места
---------------------------------------------------------------------------
local function admin()
	local friend = newPlayer("Friend", 102)
	friend.mute, friend.Parent = true, Players
	local kicked = 0
	function friend.Kick()
		kicked += 1
	end
	table.insert(here, friend)
	Players.PlayerAdded:Fire(friend)
	local his = till(function() return P.get(friend) end, 10)
	his.Intro = true
	check("не админ: ни кнопки, ни метки", not C.gui:FindFirstChild("AdminButton", true) and not WS:FindFirstChild("AdminTag", true))
	local Admin, Watch = server.require(G.Admin), server.require(G.Watch)
	Admin.filter = function(_, text) return text end
	Admin.owner = function(p)
		return p == player
	end
	Admin.enter(player)
	check("админ: всем видно, кто вошёл", till(function() return shows(L.t("admin_in", player.DisplayName), "Pops") end, 3), screenNow())
	check("админ: метка над головой", till(function() return player.Character.Head:FindFirstChild("AdminTag") end, 3) and not friend.Character.Head:FindFirstChild("AdminTag"))
	till(function() return not shows(L.t("admin_in", player.DisplayName), "Pops") end, 8)
	-- Скорость за проверку выросла, и карточка нового мира или предложение могли выйти поверх лагеря.
	for _, layer in { C.gui.Guide, C.gui.Offer } do
		local close = layer:FindFirstChild("Close", true)
		if close then
			press(close)
		end
	end
	C.mod("Offer").tick = function() return false end -- и больше не выходит
	-- Нажатие на строку списка открывает этого игрока.
	local seen = till(function() return find(friend.DisplayName, C.gui.Camp) end)
	check("админ: список игроков на экране", seen ~= nil, screenNow())
	tap("админ: игрок из списка справа", till(function() return find(friend.DisplayName, C.gui.Camp) end), function() return title() == L.t("admin") and win(L.t("admin_give")) end)
	press(cross())
	task.wait(0.4)
	local function panel()
		if title() ~= L.t("admin") then
			tap("админ: кнопка в углу", till(function() return C.gui.Admin:FindFirstChild("AdminButton", true) end), function() return title() == L.t("admin") end)
		end
		tap("админ: выбрать игрока", till(function() return win("Friend") end), function() return win(L.t("admin_kick")) end)
		task.wait(0.4) -- ответ сервера о питомцах перерисует полку «Отнять»
	end
	panel()
	local function gives(name, card, done)
		tap("админ: карточка " .. name, win(card), function() return win(L.t("admin_give")) end)
		tap("админ: выдать " .. name, win(L.t("admin_give")), done, 3)
		task.wait(0.4) -- запросы не чаще пяти в секунду
	end
	local n = P.petCount(his)
	tap("админ: окрас", win(L.name(PetData.MUTATION.gold)), function() return true end)
	tap("админ: ступень второго ряда", win(L.name(PetData.TIER.cosmic)), function() return true end)
	tap("админ: ступень", win(L.name(PetData.TIER.mythic)), function() return true end)
	gives("зверя", L.name(PetData.pets.phoenix), function()
		for _, p in his.Pets do
			if p.s == "phoenix" and p.m == "gold" and p.g == "mythic" then
				return P.petCount(his) == n + 1
			end
		end
		return false
	end)
	-- Карточки стоят от сильного к слабому, набранный уровень меняет числа на месте.
	local box = C.gui.Windows:FindFirstChildWhichIsA("TextBox", true)
	local function shelf()
		local out = {}
		for _, f in C.gui.Windows:FindFirstChild("List", true):GetChildren() do
			if f:IsA("ImageButton") then
				local words = {}
				for _, l in f:GetDescendants() do
					if l:IsA("TextLabel") and l.Text ~= "" then
						table.insert(words, l.Text)
					end
				end
				table.insert(out, { order = f.LayoutOrder, words = words })
			end
		end
		table.sort(out, function(a, z) return a.order < z.order end)
		return out
	end
	local function head(level)
		local best, top = nil, 0
		for id in PetData.pets do
			local power = PetData.power(id, "gold", PetData.levelXp(level), "mythic")
			if power > top then
				best, top = id, power
			end
		end
		local first = shelf()[1].words
		return table.find(first, L.name(PetData.pets[best])) and table.find(first, L.num(top)) ~= nil
	end
	box.Text = "1"
	check("админ: сильнейший первым", till(function() return #shelf() == #PetData.order and head(1) end, 3), shelf()[1] and table.concat(shelf()[1].words, " "))
	box.Text = "20"
	check("админ: уровень набран, числа сменились", till(function() return head(20) end, 3), shelf()[1] and table.concat(shelf()[1].words, " "))
	tap("админ: полка вещей", win(L.t("admin_items")), function() return win(L.item("treat")) end)
	local treats = Inventory.Count(friend, "treat")
	press(win(L.item("treat")))
	tap("админ: готовое число", win("10"), function() return true end)
	gives("вещь", L.item("treat"), function() return Inventory.Count(friend, "treat") == treats + 10 end)
	tap("админ: полка чисел", win(L.t("admin_stats")), function() return win(L.t("admin_tread")) end)
	local coins2 = Currency.Get(friend, "Coins")
	gives("монеты", L.t("coins"), function() return Currency.Get(friend, "Coins") == coins2 + 1e4 end)
	-- Плашка над головой: слова, цвет, снять.
	tap("админ: полка плашки", win(L.t("admin_tags")), function() return C.gui.Windows:FindFirstChild("Shade", true) end)
	C.gui.Windows:FindFirstChildWhichIsA("TextBox", true).Text = "Captain"
	tap("админ: цвет плашки", C.gui.Windows:FindFirstChild("Shade", true), function() return shows("Captain", "Windows") end)
	tap("админ: повесить плашку", C.gui.Windows:FindFirstChild("Give", true), function()
		local g = friend.Character.Head:FindFirstChild("PlayerTag")
		return his.Tag and his.Tag.Text == "Captain" and friend:GetAttribute("Tag") == his.Tag.Color .. "Captain" and g and g:FindFirstChildWhichIsA("TextLabel", true).Text == "Captain"
	end, 3)
	tap("админ: снять плашку", win(L.t("admin_off")), function() return his.Tag == nil and not friend.Character.Head:FindFirstChild("PlayerTag") end, 3)
	-- Полка «Отнять»: забрать, сбросить, вернуть, убрать из топа. Без подтверждения ничего не уходит.
	local Tops, journal, logged = server.require(G.Tops), {}, Watch.log
	Watch.log = function(text) table.insert(journal, text) end
	local function named(name, n)
		local seen2 = 0
		for _, f in C.gui.Windows:GetDescendants() do
			if f.Name == name and f:IsA("ImageButton") then
				seen2 += 1
				if seen2 == (n or 1) then
					return f
				end
			end
		end
		return nil
	end
	tap("админ: полка «Отнять»", win(L.t("admin_take")), function() return win(L.t("admin_undo")) end, 4)
	local many = P.petCount(his)
	tap("админ: никто не выбран", named("Take"), function() return shows(L.t("admin_take_who"), "Pops") and P.petCount(his) == many end)
	tap("админ: отметить питомца", win(L.name(PetData.pets.phoenix)), function() return win(L.t("admin_take_n", 1)) end)
	tap("админ: забрать переспрашивает", named("Take"), function() return named("Sure") and shows(L.t("admin_take_paid", 1), "Windows") and P.petCount(his) == many end)
	tap("админ: передумал забирать", win(L.t("admin_no")), function() return not named("Sure") and win(L.t("admin_take_n", 1)) and P.petCount(his) == many end)
	press(named("Take"))
	tap("админ: забрать", till(function() return named("Sure") end), function()
		for _, p in his.Pets do
			if p.s == "phoenix" then
				return false
			end
		end
		return P.petCount(his) == many - 1 and win(L.t("admin_take_n", 0)) and not win(L.name(PetData.pets.phoenix))
	end, 4)
	his.Speed = 5e5
	tap("админ: сброс скорости переспрашивает", till(function() return named("Reset") end), function() return named("Sure") and his.Speed == 5e5 end)
	tap("админ: сброс скорости", named("Sure"), function() return his.Speed < 1e5 and Currency.Get(friend, "Coins") > 0 and named("Reset") end, 4)
	tap("админ: копий ещё нет", win(L.t("admin_undo")), function() return shows(L.t("admin_undo_none"), "Windows") end, 4)
	tap("админ: назад от копий", win(L.t("back")), function() return named("Reset") end)
	tap("админ: убрать из топа переспрашивает", win(L.t("admin_top")), function() return named("Sure") and not Tops.off(102) end)
	tap("админ: убрать из топа", named("Sure"), function() return Tops.off(102) and win(L.t("admin_top_return")) end, 4)
	press(cross())
	task.wait(0.4)
	C.mod("Windows").open("top")
	tap("топ: вернуть переспрашивает", till(function() return named("Return") end, 5), function() return named("Sure") and Tops.off(102) end)
	tap("топ: передумал", win(L.t("admin_no")), function() return not named("Sure") and named("Return") and Tops.off(102) end)
	press(named("Return"))
	tap("топ: вернуть", till(function() return named("Sure") end), function() return not Tops.off(102) and not named("Return") end, 4)
	press(cross())
	task.wait(0.4)
	panel()
	his.Speed = 4e5
	tap("админ: полный сброс переспрашивает", named("Reset", 5), function() return named("Sure") and shows(L.t("admin_reset_all"), "Windows") and kicked == 0 end)
	tap("админ: полный сброс", named("Sure"), function() return kicked == 1 and not win(L.t("admin_give")) end, 4)
	-- Игрок «не вышел»: в проверке он остаётся, поэтому копию возвращаем под именем нового входа.
	kicked = 0
	panel()
	tap("админ: копия в списке", win(L.t("admin_undo")), function() return named("Copy") end, 4)
	tap("админ: возврат переспрашивает", named("Copy"), function() return named("Sure") and kicked == 0 end)
	press(win(L.t("admin_no")))
	tap("админ: закрыть копии", till(function() return win(L.t("back")) end), function() return named("Reset") end)
	check("админ: пять строк в журнале, имён в нём нет", #journal == 5 and not string.find(table.concat(journal), "Friend"), table.concat(journal, " | "))
	Watch.log = logged
	local at = friend.Character.HumanoidRootPart
	at.CFrame = CFrame.new(300, 4, 300)
	tap("админ: позвать", win(L.t("admin_bring")), function() return (at.Position - player.Character.HumanoidRootPart.Position).Magnitude < 12 end)
	at.CFrame = CFrame.new(60, 4, 160)
	tap("админ: к нему", win(L.t("admin_visit")), function() return (at.Position - player.Character.HumanoidRootPart.Position).Magnitude < 12 end)
	-- Нажатие на игрока открывает админу панель, гонка живёт в ней отдельной кнопкой.
	tap("админ: позвать на гонку", win(L.t("duel_ask")), function() return C.gui.Duel:FindFirstChild("Ask", true) and not title() end)
	tap("админ: закрыть карточку гонки", C.gui.Duel:FindFirstChild("Close", true), function() return not C.gui.Duel:FindFirstChild("Ask", true) end)
	tap("админ: снова игрок из списка", till(function() return find(friend.DisplayName, C.gui.Camp) end), function() return title() == L.t("admin") and win(L.t("admin_ban")) end)
	local bans = {}
	Watch.ban = function(o)
		table.insert(bans, o.Duration)
	end
	tap("админ: запрет переспрашивает", win(L.t("admin_ban")), function() return win(L.t("admin_no")) and #bans == 0 end)
	tap("админ: передумал", win(L.t("admin_no")), function() return win(L.t("admin_ban")) and #bans == 0 end)
	tap("админ: назад к игрокам", win(L.t("admin_players")), function() return not win(L.t("admin_give")) end)
	panel()
	press(win(L.t("admin_ban")))
	tap("админ: запрет на неделю", till(function() return win(L.t("admin_week")) end), function() return bans[1] == 7 * 86400 and kicked == 1 end)
	till(function() return win("Friend") end)
	panel()
	tap("админ: выгнать переспрашивает", win(L.t("admin_kick")), function() return win(L.t("admin_no")) and kicked == 1 end)
	tap("админ: выгнать", win(L.t("admin_kick")), function() return kicked == 2 end)
	tap("админ: новая трасса", till(function() return win(L.t("admin_track")) end), function() return sent("Admin", #asked - 1) and asked[#asked].answer == "Ok" end)
	tap("админ: разбудить йети", win(L.t("admin_yeti")), function() return asked[#asked].answer == "Ok" and asked[#asked][2] == "yeti" end)
	Admin.filter = function(_, text)
		return text
	end
	C.gui.Windows:FindFirstChildWhichIsA("TextBox", true).Text = "Snow party at the gate"
	tap("админ: объявление", win(L.t("admin_say")), function() return asked[#asked].answer == "Ok" and asked[#asked][2] == "say" end, 4)
	task.wait(0.5)
	check("объявление не ложится на окно", not shows("Snow party at the gate", "Pops"))
	press(cross())
	check("админ: объявление видно, когда окно закрыли", till(function() return shows("Snow party at the gate", "Pops") end, 4), screenNow())
	task.wait(0.4) -- прежнее окно ещё уезжает
	tap("админ: снова кнопка в углу", till(function() return C.gui.Admin:FindFirstChild("AdminButton", true) end), function() return title() == L.t("admin") end)
	-- Фильм для админа: идёт до конца или до пропуска, потом снова лагерь, заезд не начался.
	local rode = #asked
	tap("админ: показать фильм", till(function() return win(L.t("admin_film")) end), function() return Intro.active and not Hud.home() end)
	C.speed = 3
	tap("админ: пропустить фильм", till(function() return find(L.t("skip"), C.gui:FindFirstChild("Film")) end), function()
		Intro.update(0.05) -- облако не считает время, занятое расчётами: сам фильм шёл бы вдесятеро дольше
		return not Intro.active and Hud.home() and not RunView.active
	end, 20)
	C.speed = 1
	check("после фильма заезд не начался", #asked == rode, #asked - rode)
	table.remove(here, table.find(here, friend))
	Players.PlayerRemoving:Fire(friend)
	friend.Parent = nil
end

---------------------------------------------------------------------------
-- 11. Тот же игрок вернулся с телефона, по-русски, из страны с ограничением на случайные покупки
---------------------------------------------------------------------------
local function phone()
	data.Settings.ru = true
	data.Runs = 5
	data.Nests = { { egg = "egg_pine", at = os.time() + 900 } }
	leave()
	local changed, left = 0, os.clock()
	check("время ухода сдвинуто", till(function() -- прощальная запись доходит не сразу
		for name, list in stores do
			if string.find(name, "Sled_v1", 1, true) then
				for id, text in list do
					local now, n = string.gsub(text, '"LastSeen":%d+', '"LastSeen":' .. os.time() - 7200)
					list[id], changed = now, changed + n
				end
			end
		end
		return changed > 0
	end, 20))
	table.insert(log, string.format("время записи ухода: %.1f", os.clock() - left))
	policy.ArePaidRandomItemsRestricted = true
	client("Newbie", 101, { locale = "ru-ru", touch = true, view = Vector2.new(844, 390) })
	check("вернувшийся сразу в лагере", till(function() return C.gui:FindFirstChild("Camp") and C.gui.Camp:FindFirstChildWhichIsA("Frame").Visible and (find(L.t("go"), C.gui.Camp) or find(L.t("great"), C.gui.Windows)) end, 20))
	check("язык русский", L.ru and L.t("go") == "Старт")
	check("«Пока тебя не было» на экране", till(function() return find(L.t("great"), C.gui.Windows) end, 9), (function()
		local out = {}
		for _, o in C.gui:GetDescendants() do
			if o:IsA("TextLabel") and o.Text ~= "" and o.Parent and (o:FindFirstAncestor("Windows") or o:FindFirstAncestor("Duo") or o:FindFirstAncestor("Guide") or o:FindFirstAncestor("Over")) then
				table.insert(out, o.Text)
			end
		end
		for _, r in remotes.list do
			if r.Name == "Offline" then
				table.insert(out, `Offline {r.sent} {r.came}`)
			end
		end
		table.insert(out, `free {Hud.free()} home {Hud.home()} window {Hud.window} train {Hud.training}`)
		return table.concat(out, " | ")
	end)()) -- сервер ждёт ответа о пропусках до шести секунд
	-- Лист не закрыли и сразу поехали: на дорогу он не попадает.
	check("под листом нет «Старт»", not go())
	C.sim = nil
	player.Character.HumanoidRootPart.CFrame = CFrame.new(0, 4, C.mod("Path").START_Z + 72)
	check("ворота спрашивают, в какой мир", till(function() return title() == L.t("tracks") end, 4), title())
	tap("мир выбран у ворот", win(L.t("world_go")), function() return RunView.active end, 3)
	driving("от ворот мимо листа")
	check("лист не остался поверх заезда", not find(L.t("great"), C.gui.Windows))
	-- Палец ведёт сани, большие пальцы жмут кнопки.
	local finger = { UserInputType = Enum.UserInputType.Touch, KeyCode = K.Unknown, Position = Vector3.new(200, 200, 0), UserInputState = Enum.UserInputState.Begin }
	C.input.InputBegan:Fire(finger, false)
	finger.Position = Vector3.new(260, 200, 0)
	C.input.InputChanged:Fire(finger, false)
	check("палец вправо", till(function() return C.sim.vx > 15 end, 1))
	for name, side in { Steerleft = -1, Steerright = 1 } do
		press(C.gui.Ride:FindFirstChild(name, true))
		check(name .. " рулит", till(function() return C.sim.vx * side > 15 end, 1), C.sim.vx)
		check(name .. ": одна полоса", till(function() return math.abs(C.sim.vx) < 3 end, 2), C.sim.vx)
	end
	jumps("прыжок вторым пальцем", function() press(find(L.t("jump"), C.gui.Ride)) end)
	mushes("рывок вторым пальцем", function() press(find(L.t("mush"), C.gui.Ride)) end)
	check("палец проведён, полоса сменилась одна", C.sim.lane == 1 and till(function() return math.abs(C.sim.vx) < 3 end, 1), `{C.sim.lane} {C.sim.vx}`)
	finger.Position = Vector3.new(180, 200, 0)
	C.input.InputChanged:Fire(finger, false)
	check("тот же палец влево", till(function() return C.sim.vx < -15 end, 1))
	C.input.InputEnded:Fire(finger, false)
	check("палец убран", till(function() return math.abs(C.sim.vx) < 3 end, 1))
	catch()
	tap("сдаться", find(L.t("give_up"), C.gui.Over), function() return find(L.t("again"), C.gui.Over) end, 5)
	tap("в лагерь", find(L.t("camp"), C.gui.Over), function() return not sheet() end)
	-- Лист приходит, когда игрок уже в лагере.
	server.require(G.Push)("Offline"):Fire(player, { seconds = 3600, speed = 100 })
	tap("«Пока тебя не было»: ладно", till(function() return find(L.t("great"), C.gui.Windows) end), function() return not find(L.t("great"), C.gui.Windows) and go() end)
	-- Все окна на телефоне: каждая видимая кнопка достаётся пальцем.
	for _, sign in Hud.SIGNS do
		for _, tab in sign.tabs do
			open(tab)
			task.wait(0.5)
			local far = {}
			for _, row in buttons() do
				if row.o:IsDescendantOf(C.gui.Windows) then
					local mid, why = reach(row.o)
					if not mid and row.o:IsDescendantOf(C.gui) then
						table.insert(far, words(row.o) .. " " .. why)
					end
				end
			end
			check("телефон, " .. L.t(tab) .. ": все кнопки достаются", #far == 0, table.concat(far, "; "))
		end
	end
	open("nests")
	check("яйцо нельзя открыть за Robux там, где это запрещено", not win(L.t("hatch_now")))
	open("shop")
	check("удача не продаётся там, где это запрещено", not shows(L.name(Products.passes.Lucky), "Windows"))
	press(cross())
	leave()
end

---------------------------------------------------------------------------
-- 12. Медленная сеть: второе нажатие раньше ответа, окно закрыли раньше ответа
---------------------------------------------------------------------------
local function twice(name, b, request)
	local from = #asked
	press(b)
	task.wait(0.15) -- дольше защиты от дребезга, но раньше ответа
	press(b, true)
	task.wait(LAG * 2 + 0.2)
	local n = 0
	for i = from + 1, #asked do
		n += if asked[i][1] == request then 1 else 0
	end
	check("дважды подряд: " .. name .. ", запрос один", n == 1, n)
end
local function slow()
	LAG = 0.35
	data.Tread, data.Up, data.Sleds, data.Sled, data.Best, data.Rebirths = 1, {}, { sled_start = true }, "sled_start", 100, 0
	data.Trade.Window = 0
	data.Pets, data.Team = {}, {}
	for _ = 1, 9 do
		pet("frost_jerboa")
	end
	data.Team = { pet("storm_wolf") }
	data.Nests = {}
	data.Quests.List[1].claimed, data.Quests.List[1].have = false, data.Quests.List[1].goal
	give("treat", 9)
	coins(1e9)
	open("upgrades")
	twice("дорожка", win(L.num(Balance.treadmills[2].cost)), "Tread.Buy")
	twice("улучшение", win(L.num(Balance.upgradeCost("magnet", 0))), "Up.Buy")
	open("garage")
	twice("сани", onCard(L.name(Balance.sleds.sled_husky)), "Sled.Buy")
	open("trade")
	twice("торговец", cell(2 / 5, 26), "Trade.Buy")
	open("m_today")
	twice("дело", (function()
		for _, q in data.Quests.List do
			local b = onCard(L.name(server.require(RS.Shared.QuestPool).byId[q.id]), L.t("claim"))
			if b then
				return b
			end
		end
		return nil
	end)(), "Quest.Claim")
	open("pets")
	pick(spare)
	twice("слияние", win(L.t("fuse")), "Pets.Fuse")
	hatched("слияние на медленной сети", Enum.KeyCode.Space)
	open("settings")
	C.gui.Windows:FindFirstChildWhichIsA("TextBox", true).Text = "run"
	twice("код", win(L.t("redeem")), "Codes.Redeem")
	open("shop")
	-- Ряд ниже края окна строится через несколько кадров после открытия.
	twice("покупка", till(function() return onCard(L.name(Products.products.CoinsS)) end), "Shop.PromptProduct")
	pay(false)
	open("rebirth")
	data.Speed, data.Best = 1e9, math.max(data.Best, Balance.REBIRTH_FROM)
	sync()
	task.wait(1.5)
	twice("начать заново", win(L.t("rebirth_do")), "Rebirth")
	hatched("перерождение на медленной сети")
	-- Яйцо открыто, окно тут же закрыто: после сцены лагерь целый.
	data.Nests = {}
	nest("egg_snow", -1)
	nest("egg_snow", -1)
	sync()
	open("nests")
	press(win(L.t("hatch")))
	press(cross())
	hatched("окно закрыли раньше ответа", Enum.KeyCode.Space)
	check("после сцены лагерь целый", not title() and go(), `окно {title()}, старт {go()}`)
	-- Открыл яйцо и сразу «Старт»: сцена не пропадает, заезд начинается после неё.
	C.sim = nil
	open("nests")
	press(win(L.t("hatch")))
	press(cross())
	press(go())
	hatched("яйцо перед самым стартом", Enum.KeyCode.Space)
	driving("после яйца")
	-- «Вырваться» дважды: одно спасение.
	data.FreeRevive = -1
	sync()
	local b = catch()
	twice("вырваться даром", b, "Run.FreeRevive")
	driving("после спасения на медленной сети", 10) -- Бо отбивает 6,6 с, да ещё ответ в пути
	b = catch()
	twice("сдаться", find(L.t("give_up"), C.gui.Over), "Run.Finish")
	till(function() return find(L.t("again"), C.gui.Over) end, 4)
	C.sim = nil
	twice("ещё раз", find(L.t("again"), C.gui.Over), "Run.Start")
	driving("ещё раз на медленной сети")
	catch()
	press(find(L.t("give_up"), C.gui.Over))
	tap("в лагерь", till(function() return find(L.t("camp"), C.gui.Over) end, 5), function() return not sheet() and go() end)
	LAG = 0.04
end

---------------------------------------------------------------------------
-- 12а. Гонка вдвоём. Сосед без экрана: его кнопки и ленту нажимает проверка, сервер между ними настоящий.
---------------------------------------------------------------------------
local function duel()
--RACER
	Racer = Racer(server.require(RS.Shared.Sim))
	local FAST = 1.8 -- быстрее нельзя: куски лент пойдут чаще, чем принимает сервер
	local friend = newPlayer("Friend", 102)
	friend.mute, friend.Parent = true, Players
	friend.Character.HumanoidRootPart.Anchored = true
	friend.Character:PivotTo(CFrame.new(600, 5, 600))
	table.insert(here, friend)
	Players.PlayerAdded:Fire(friend)
	local his = till(function() return P.get(friend) end, 10)
	local Rules, SimS, TapeS, View = server.require(RS.Shared.Duel), server.require(RS.Shared.Sim), server.require(RS.Shared.Tape), C.mod("DuelView")
	local RSZ = server.require(RS.Shared.Zones).list
	local function says(name, ...) -- запрос соседа
		local r = remotes:FindFirstChild(name)
		if r.ClassName == "RemoteFunction" then
			return r.OnServerInvoke(friend, wire(...))
		end
		r.OnServerEvent:Fire(friend, wire(...))
		return nil
	end
	local function heard(name) -- последнее, что сервер ему сказал
		for i = #friend.heard, 1, -1 do
			if friend.heard[i][1] == name then
				return friend.heard[i][2] or true
			end
		end
		return nil
	end
	local function named(name)
		local o = C.gui.Duel:FindFirstChild(name, true) or C.gui.Call:FindFirstChild(name, true)
		return if o and C.made[o] then o else nil
	end
	local function line()
		return find(friend.DisplayName, C.gui.Camp)
	end
	local function toCard()
		task.wait(0.6)
		tap("гонка: игрок из списка", till(line), function() return named("Ask") end)
	end
	data.Speed, data.Best, data.Settings.g_done = 1e6, RSZ[3].start + 10, true -- доехал до третьего мира
	sync()
	tap("гонка: позвать друга в игру", till(function() return C.gui.Camp:FindFirstChild("InviteFriend", true) end), function() return C.invited end)
	-- Сосед ещё в обучении: кнопка говорит, почему нельзя.
	toCard()
	check("гонка: новичка не позвать", till(function() return find(L.t("duel_New"), C.gui.Duel) end), screenNow())
	his.Intro = true
	check("гонка: освободился, кнопка сама стала зелёной", till(function() return find(L.t("duel_ask"), C.gui.Duel) end, 6))
	tap("гонка: выбрать мир", named("World2"), function() return shows(L.t("duel_lane", L.t("z_" .. RSZ[2].id)), "Duel") end)
	check("гонка: закрытых миров в ряду нет", named("World3") and not named("World4"))
	tap("гонка: закрыть карточку", named("Close"), function() return not named("Ask") end)
	-- Табличка над игроком, который стоит рядом.
	friend.Character:PivotTo(player.Character.HumanoidRootPart.CFrame * CFrame.new(0, 0, -9))
	local plate = till(function()
		local g = C.gui:FindFirstChild("DuelPlate")
		return g and g.Enabled and g.Adornee == friend.Character.Head and g:FindFirstChild("RaceHim")
	end)
	if check("гонка: табличка над соседом", plate) then
		C.pressed[C.made[plate].full] = true
		fire(plate, "Activated", { UserInputType = Enum.UserInputType.MouseButton1, UserInputState = Enum.UserInputState.End }, 1)
		check("гонка: табличка открыла карточку", till(function() return named("Ask") end))
	end
	till(function() return find(L.t("duel_ask"), C.gui.Duel) end)
	tap("гонка: позвать", named("Ask"), function() return heard("Duel.Invite") and find(L.t("duel_stop"), C.gui.Duel) end)
	check("гонка: сосед видит, какой мир я взял", heard("Duel.Invite").world == 2)
	task.wait(1)
	tap("гонка: отозвать", named("Ask"), function() return heard("Duel.Off") and heard("Duel.Off").kind == "gone" and find(L.t("duel_ask"), C.gui.Duel) end)
	task.wait(1.5)
	tap("гонка: позвать снова", named("Ask"), function() return find(L.t("duel_stop"), C.gui.Duel) end)
	task.wait(0.2)
	says("Duel.Answer", false, 1)
	check("гонка: отказ виден", till(function() return shows(L.t("duel_refused", "Friend"), "Pops") and find(L.t("duel_Cooldown"), C.gui.Duel) end), screenNow())
	press(named("Close"))
	-- Он зовёт меня.
	friend.heard = {}
	says("Duel.Ask", player.UserId, 1)
	tap("гонка: не сейчас", till(function() return named("No") end), function() return heard("Duel.Off") and heard("Duel.Off").kind == "no" and not named("Yes") end)
	ahead += 700
	says("Duel.Ask", player.UserId, 1)
	till(function() return named("Yes") end)
	local wheel = nil -- лента соседа: good объезжает, иначе едет прямо до поимки
	local shift = ahead
	local held = false -- у соседа пропала сеть после четвёртой секунды: он позади, исход не решён
	View.now = function() return WS:GetServerTimeNow() + ahead - shift end
	local function rides(good)
		local start = till(function() return heard("Duel.Start") end)
		shift = ahead
		says("Duel.Ready")
		local go = till(function() return heard("Duel.Go") end, 6)
		if not check("гонка: оба готовы, старт назначен", start and go) then
			return
		end
		local s, reel, me = Rules.new(start.seed, start.world), TapeS.new(), {}
		local bot = Racer.new(0.2, 0.01, math.random)
		wheel = me
		task.spawn(function()
			local t = 0
			while wheel == me and not s.caught and not s.done do
				task.wait()
				while t < View.now() - go and not s.caught and not s.done and not (held and t > 4) do
					t += 1 / 60
					local dt, eaten = TapeS.write(reel, 1 / 60, 1 / 60, if good then Racer.input(bot, s) else { steer = 0, jump = false, duck = false, nitro = false })
					TapeS.ride(s, dt, eaten)
					if reel.age >= Rules.PIECE or s.caught or s.done then
						says("Duel.Tape", TapeS.cut(reel, s))
					end
				end
			end
		end)
	end
	tap("гонка: мир на карточке вызова", named("World1"), function() return named("Yes") end)
	-- Первая: стою на месте, меня ловят, досматриваю соседа и ухожу.
	tap("гонка: согласиться", named("Yes"), function() return RunView.active and heard("Duel.Start") end, 3)
	held = true
	rides(true)
	C.speed = FAST
	check("гонка: отсчёт", till(function() return shows("2", "Duel") end, 6), screenNow())
	check("гонка: полоса с отрывом", till(function() return shows("1:00", "Duel") or shows("0:59", "Duel") end, 6), screenNow())
	check("гонка: приборов заезда нет, кнопки рывка и прыжка есть", find(L.t("nitro"), C.gui.Ride) ~= nil or #buttons() > 0)
	-- Персонаж погиб посреди гонки: она идёт дальше.
	local fresh = Real:GetService("Players"):CreateHumanoidModelFromDescription(LOOK, Enum.HumanoidRigType.R15)
	fresh.Parent = WS
	player.Character:Destroy()
	player.Character = fresh
	player.CharacterAdded:Fire(fresh)
	check("гонка: сброс персонажа её не ломает", till(function() return fresh.HumanoidRootPart.Anchored end) and RunView.active)
	C.speed = FAST
	-- Стоит на своей полосе и ничего не жмёт: длинные стены и балки перегораживают всю дорогу, и хранитель догоняет самое позднее через 20 секунд гонки.
	local out = till(function() return named("Leave") end, 33)
	check("гонка: пойман, жду второго", out and till(function() return shows(L.t("duel_watch", "Friend"), "Duel") end), screenNow())
	C.speed = 1
	tap("гонка: сдаться", out, function() return not RunView.active and go() end, 3)
	held = false -- сеть вернулась, он доезжает до победы один
	check("гонка: сосед победил", till(function() return heard("Duel.End") and heard("Duel.End").result == "won" end, 30) and his.Wins == 1)
	check("гонка: персонаж снова свободен", till(function() return not fresh.HumanoidRootPart.Anchored end))
	check("гонка: кубок в списке", till(function() return shows("1", "Camp") end))
	-- Он вышел, пока у меня темнеет экран: возвращаюсь в лагерь, а не сижу на пустой линии.
	wheel = nil
	friend.heard = {}
	ahead += 700
	says("Duel.Ask", player.UserId, 1)
	press(till(function() return named("Yes") end))
	till(function() return heard("Duel.Start") end)
	task.wait(0.05)
	says("Duel.Leave")
	check("гонка: вышел в затемнение, я в лагере", till(function() return not View.active and not RunView.active and go() end, 5), screenNow())
	task.wait(1)
	check("гонка: и остаюсь в лагере", not View.active and go() ~= nil, screenNow())
	-- Зову, жму «Старт», а он в этот миг согласился. Сеть 200 мс в одну сторону: меню лагеря не ложится поверх гонки.
	friend.heard = {}
	ahead += 700
	LAG = 0.2
	C.mod("Duel").open(friend)
	till(function() return find(L.t("duel_ask"), C.gui.Duel) end, 6)
	press(named("Ask"))
	till(function() return heard("Duel.Invite") end)
	task.wait(0.6)
	press(go())
	says("Duel.Answer", true, 1)
	rides(false)
	task.wait(1.5)
	check("гонка: старт и согласие разом, еду гонку", View.active and RunView.active and not C.mod("Hud").home(), screenNow())
	LAG = 0.04
	wheel = nil
	says("Duel.Leave")
	check("гонка: и из неё возвращаюсь", till(function() local h = named("Home") if h then press(h) end return not View.active and not RunView.active and go() end, 20), screenNow())
	-- Вторая: оба едут прямо, итог, реванш, и сосед выходит из игры.
	wheel = nil
	friend.heard = {}
	ahead += 700
	says("Duel.Ask", player.UserId, 1)
	tap("гонка: согласиться ещё раз", till(function() return named("Yes") end), function() return RunView.active end, 3)
	rides(false)
	C.speed = FAST
	local again = till(function() return named("Again") end, 40)
	C.speed = 1
	task.wait(1)
	local finish = heard("Duel.End")
	check("гонка: лист итога", again and finish and shows(L.t("far", L.far(finish.his)), "Duel"), screenNow())
	-- Сервер уже считает обоих свободными, а у меня ещё пьедестал. Общие сани: гонка убрана целиком, меню лагеря не поверх дороги, потом камера снова у игрока.
	friend.heard = {}
	check("пьедестал и сани: поехали", server.require(G.Pairs).begin(player, friend, 1))
	says("Pair.Ready")
	local PV = C.mod("PairView")
	check("пьедестал и сани: одна сцена", till(function() return heard("Pair.Go") and PV.active and not View.active and not named("Again") end, 6) and RunView.active and not C.mod("Hud").home(), screenNow())
	task.wait(1.5)
	check("пьедестал и сани: и дальше едем", RunView.active and PV.active and not View.active and not C.mod("Hud").home(), screenNow())
	says("Pair.Leave")
	server.require(G.Runs).leave(friend)
	RunView.leave()
	check("пьедестал и сани: вернулся, камера у игрока", till(function() return not RunView.active and not PV.active and go() and WS.CurrentCamera.CameraType == Enum.CameraType.Custom and not player.Character.HumanoidRootPart.Anchored end, 5), screenNow())
	server.require(G.Runs).leave(player)
	-- Ещё одна гонка, теперь с реваншем.
	friend.heard = {}
	ahead += 700
	says("Duel.Ask", player.UserId, 1)
	press(till(function() return named("Yes") end))
	rides(false)
	C.speed = FAST
	again = till(function() return named("Again") end, 40)
	C.speed = 1
	task.wait(1)
	friend.heard = {}
	tap("гонка: реванш", again, function() return find(L.t("duel_again_wait"), C.gui.Duel) and heard("Duel.Rematch") end)
	says("Duel.Again", true)
	check("гонка: реванш начался", till(function() return heard("Duel.Start") and not named("Again") end, 4))
	rides(false)
	C.speed = FAST
	till(function() return shows("0:57", "Duel") end, 10)
	local wins = data.Wins
	table.remove(here, table.find(here, friend))
	friend.Parent = nil
	Players.PlayerRemoving:Fire(friend)
	check("гонка: сосед вышел, победа моя", till(function() return shows(L.t("duel_gone"), "Duel") end, 10), screenNow())
	check("гонка: на третьей секунде награды за это нет", shows(L.t("duel_none"), "Duel") and data.Wins == wins, screenNow())
	C.speed = 1
	task.wait(1)
	tap("гонка: в лагерь", till(function() return named("Home") end), function() return not RunView.active and go() and not named("Home") end, 3)
	-- Гонка кончилась: новость, которая ждала, выходит теперь.
	tap("новость: закрыть", till(function() local f = C.gui.Guide:FindFirstChild("News", true) return f and f:FindFirstChild("Close", true) end, 60), function() return not C.gui.Guide:FindFirstChild("News", true) end) -- между карточками 90 секунд
	friend.Character:Destroy()
end

---------------------------------------------------------------------------
-- 12б. Снежки: кнопка кидает, пинает и выбирается, в лагере и в заезде
---------------------------------------------------------------------------
local function snow()
	local pal = newPlayer("Olaf", 103)
	pal.mute, pal.Parent = true, Players
	local root, his = player.Character.HumanoidRootPart, pal.Character.HumanoidRootPart
	his.Anchored = true
	table.insert(here, pal)
	Players.PlayerAdded:Fire(pal)
	local save = till(function() return P.get(pal) end, 10)
	-- Начал заново, а обучение не закончил: снежки у него всё равно есть.
	save.Intro, save.Settings.g_done, data.Settings.g_done, data.Intro, data.Rebirths = true, true, nil, true, math.max(1, data.Rebirths)
	sync()
	check("снежки: после ребёрта обучение считается пройденным", till(function() return data.Settings.g_done == true end, 5))
	local function says(name, ...)
		local r = remotes:FindFirstChild(name)
		if r.ClassName == "RemoteFunction" then
			return r.OnServerInvoke(pal, wire(...))
		end
		r.OnServerEvent:Fire(pal, wire(...))
		return nil
	end
	local function heard(name, fits)
		for _, row in pal.heard do
			if row[1] == name and (not fits or fits(row[2])) then return true end
		end
		return false
	end
	local all = {} -- что сервер разослал всем: соседу без своего экрана это не приходит
	for _, name in { "Snow.Hit", "Snow.Roll" } do
		local r = remotes:FindFirstChild(name)
		local old = r.FireAllClients
		r.FireAllClients = function(self, m, ...)
			table.insert(all, { name, m })
			return old(self, m, ...)
		end
	end
	local function told(name, fits)
		for _, row in all do
			if row[1] == name and (not fits or fits(row[2])) then return true end
		end
		return false
	end
	local function near()
		pal.Character:PivotTo(root.CFrame * CFrame.new(0, 0, -7))
	end
	local function button(id) return find(L.t(id), C.gui.Camp) end
	near()
	for i = 1, 3 do
		tap("снежок " .. i, till(function() return button("snow_throw") end, 4), function() return told("Snow.Hit", function(m) return m.to == 103 and (m.n == i or i == 3 and m.frozen) end) end, 3)
		task.wait(0.9)
	end
	check("друг стал снеговиком", till(function() return pal:GetAttribute("Snowman") end, 2))
	near()
	tap("пнуть снеговика", till(function() return button("snow_kick") end, 3), function() return told("Snow.Roll") end)
	check("друг оттаял", till(function() return not pal:GetAttribute("Snowman") end, 9))
	near()
	for _ = 1, 3 do
		says("Snow.Throw", player.UserId)
		task.wait(1.1)
	end
	local out = till(function() return button("snow_out") end, 3)
	check("меня слепили: кнопка «выбраться»", out, screenNow())
	local began = os.clock()
	for _ = 1, 20 do
		if player:GetAttribute("Snowman") then
			press(out, true)
			task.wait(0.1)
		end
	end
	check("выбрался нажатиями раньше срока", till(function() return not player:GetAttribute("Snowman") end, 1) and os.clock() - began < 5, os.clock() - began)
	task.wait(1)
	ride("снежки: заезд", go())
	check("друг тоже едет", says("Run.Start", C.sim.home).ok)
	pal.Character:PivotTo(root.CFrame * CFrame.new(0, 0, -30))
	pal.heard = {}
	tap("снежок на трассе", till(function() return find(L.t("snow_throw"), C.gui.Ride) end, 4), function() return heard("Snow.Face", function(m) return m.to == 103 end) end)
	task.wait(4) -- после снеговика и броска в меня пять секунд не попасть
	says("Snow.Throw", player.UserId)
	check("снег в лицо на трассе", till(function() return C.gui:FindFirstChild("SnowFace") end, 3), screenNow())
	catch()
	tap("снежки: сдаться", find(L.t("give_up"), C.gui.Over), function() return not RunView.active and find(L.t("camp"), C.gui.Over) end, 4)
	tap("снежки: в лагерь", find(L.t("camp"), C.gui.Over), function() return not sheet() and go() end)
	table.remove(here, table.find(here, pal))
	pal.Parent = nil
	Players.PlayerRemoving:Fire(pal)
	pal.Character:Destroy()
end

---------------------------------------------------------------------------
-- 12в. Сани на двоих: сначала каюр я, а друг кидается, потом наоборот
---------------------------------------------------------------------------
local function pair()
	local friend = newPlayer("Friend", 104)
	friend.mute, friend.Parent = true, Players
	friend.Character.HumanoidRootPart.Anchored = true
	friend.Character:PivotTo(CFrame.new(600, 5, 600))
	table.insert(here, friend)
	Players.PlayerAdded:Fire(friend)
	local his = till(function() return P.get(friend) end, 10)
	his.Intro, his.Speed, his.Settings.g_done, data.Settings.g_done, data.Intro, data.Speed = true, 1e4, true, true, true, 1e4
	sync()
	local SimS, TapeS = server.require(RS.Shared.Sim), server.require(RS.Shared.Tape)
	-- Глыбы проверяет pairserver. Здесь дорога под них пустела бы, и ловили бы каюра вдвое дольше.
	for _, load in { server.require, C.require } do load(RS.Shared.Foe).EVERY = { 1e6, 1e6 } end
	local function says(name, ...)
		local r = remotes:FindFirstChild(name)
		if r.ClassName == "RemoteFunction" then
			return r.OnServerInvoke(friend, wire(...))
		end
		r.OnServerEvent:Fire(friend, wire(...))
		return nil
	end
	local function heard(name)
		for i = #friend.heard, 1, -1 do
			if friend.heard[i][1] == name then
				return friend.heard[i][2] or true
			end
		end
		return nil
	end
	local function on(screen, name)
		local o = C.gui[screen]:FindFirstChild(name, true)
		return if o and C.made[o] then o else nil
	end

	-- Метка над головой на экране одна: её несёт дублёр, у спрятанного настоящего она погашена.
	for _, who in { player, friend } do
		local g = Instance.new("BillboardGui")
		g.Name, g.Parent = "TestTag", who.Character.Head
	end
	local function tags(who): string
		local own, copies = who.Character.Head.TestTag.Enabled, 0
		for _, o in WS:GetDescendants() do
			if o.Name == "TestTag" and o.Enabled and o.Parent.Parent.Name == "Double" then copies += 1 end
		end
		return `{own} {copies}`
	end
	local wheel = nil
	local function together(name)
		friend.heard = {}
		ahead += 700
		task.wait(1)
		press(till(function() return find(friend.DisplayName, C.gui.Camp) end))
		press(till(function() return find(L.t("pair_ask"), C.gui.Duel) end))
		till(function() return heard("Duel.Invite") end)
		C.sim = nil
		C.speed = 2
		says("Duel.Answer", true, 1)
		till(function() return heard("Pair.Start") end)
		says("Pair.Ready")
		check(name .. ": едем", till(function() return heard("Pair.Go") and C.sim and C.sim.t > 3 end, 12), screenNow())
		C.speed = 1
	end
	if HALF == 7 then
		-- Седьмая часть. Смена мест на горке: я отдаю поводья, друг рулит, потом бросает, и я снова за рулём.
		together("смена мест")
		local top = server.require(RS.Shared.Hills).list[1]
		local RunsS, PV = server.require(G.Runs), C.mod("PairView")
		local function button() local o = on("Swap", "Swap") return if o and o.Parent.Visible and o.AbsoluteSize.X > 40 then o else nil end -- первый кадр кнопка растёт из точки
		check("смена мест: на ровном месте кнопки нет", not button())
		bend(function(s) s.d, s.lead, s.ghost, s.wild, s.giant, s.chunks = top.from + 5, 100, 1e9, nil, nil, {} s.foe, s.foeAt, s.giantNext, s.wildNext = nil, nil, 0, 1e6 end) -- звери и глыбы случайны, у горки им не место
		tap("смена мест: позвать", till(button), function() return heard("Pair.Swap") ~= nil and find(L.t("swap_wait"), C.gui.Swap) end, 2)
		check("смена мест: один не решает", C.sim.swap == nil)
		says("Pair.Ask")
		check("смена мест: летим", till(function() return C.mod("Swap").flying() end, 9) and not button(), screenNow())
		check("смена мест: рулит друг", till(function() return PV.active and not PV.drive end, 9) and player:GetAttribute("Rides") == friend.UserId, screenNow())
		local copy, line, part = SimS.copy(RunsS.sim(player)), TapeS.new(), 0
		for _, h in friend.heard do if h[1] == "Pair.Tape" then part = h[2] end end
		line.part = part + 1
		wheel = line
		task.spawn(function()
			local last = os.clock()
			while wheel == line do
				task.wait()
				while last < os.clock() do
					last += 1 / 60
					TapeS.ride(copy, TapeS.write(line, 1 / 60, 1 / 60, { steer = SimS.toward(copy, 18), jump = false, nitro = false }))
					if TapeS.full(line, true) then says("Pair.Drive", TapeS.cut(line, copy)) end
				end
			end
		end)
		local spotD = C.sim.d
		check("смена мест: кнопок каюра нет", till(function() return on("Pair", "Throw") and on("Pair", "Throw").Visible end) and not shows(L.t("nitro"), "Ride") and not shows(L.t("jump"), "Ride"), screenNow())
		check("смена мест: друг меня везёт", till(function() return C.sim.d > spotD + 150 and math.abs(C.sim.x - 18) < 3 end, 8), `{C.sim.d - spotD} {C.sim.x}`)
		tap("смена мест: я кидаю", on("Pair", "Throw"), function() return heard("Pair.Thrown") end)
		wheel = nil
		says("Pair.Leave")
		check("смена мест: друг вышел, руль у меня", till(function() return PV.drive and not PV.friend() and shows(L.t("jump"), "Ride") end, 5) and heard("Pair.End") ~= nil and player:GetAttribute("Rides") == nil, screenNow())
		spotD = C.sim.d
		check("смена мест: еду сам", till(function() return C.sim.d > spotD + 100 end, 5) and RunsS.sim(player) ~= nil and till(function() return RunsS.sim(player).d > spotD end), C.sim.d - spotD)
		hopOff("после смены мест")
		tap("после смены мест: в лагерь", till(function() return find(L.t("camp"), C.gui.Over) end, 6), function() return not sheet() and go() end)
		friend.Character:Destroy()
		return
	end
	local Hop = C.mod("Hop")
	if HALF == 4 then -- вторая половина идёт шестой частью: заезд до поимки длится сколько повезёт, и вместе они не влезают в пять минут облака
		-- Я каюр.
		task.wait(0.6)
		tap("сани: игрок из списка", till(function() return find(friend.DisplayName, C.gui.Camp) end), function() return on("Duel", "Ask") end)
		tap("сани: позвать к себе", till(function() return find(L.t("pair_ask"), C.gui.Duel) end), function() return heard("Duel.Invite") and heard("Duel.Invite").ride == true end)
		check("сани: жду ответа", till(function() return find(L.t("duel_stop"), C.gui.Duel) and not find(L.t("pair_ask"), C.gui.Duel) end), screenNow())
		C.sim = nil
		says("Duel.Answer", true, 1)
		check("сани: еду", till(function() return RunView.active and heard("Pair.Start") end, 4), screenNow())
		check("сани: у друга нет экрана, ждём", till(function() return shows(L.t("duel_watch", "Friend"), "Pair") end, 4), screenNow())
		says("Pair.Ready")
		C.speed = 2
		check("сани: поехали", till(function() return heard("Pair.Go") and C.sim and C.sim.t > 0.5 end, 10), screenNow())
		check("сани: меток надо мной нет", tags(player) == "false 0", tags(player))
		check("сани: у каюра нет кнопок пассажира", not find(L.t("pair_off"), C.gui.Pair))
		check("сани: лента идёт другу", till(function() return heard("Pair.Tape") end))
		for i = 1, 5 do
			says("Pair.Throw", 1, 0.1, 0)
			says("Pair.Hit", 1)
			task.wait(0.7)
		end
		check("сани: попадания дошли до каюра", till(function() return C.sim.dazed == 5 end, 2), C.sim.dazed)
		local out = catch()
		check("сани: поймали", out, screenNow())
		C.speed = 1
		tap("сани: сдаться", find(L.t("give_up"), C.gui.Over), function() return heard("Pair.End") end, 4)
		check("сани: другу итог с монетами", heard("Pair.End") and heard("Pair.End").distance > 100 and heard("Pair.End").hits == 5, heard("Pair.End") and heard("Pair.End").hits)
		tap("сани: в лагерь", till(function() return find(L.t("camp"), C.gui.Over) end), function() return not sheet() and go() end)

		-- Друг каюр, я пассажир. Ленту пишет проверка.
		local wheel = nil
		local function drives()
			local start = till(function() return heard("Pair.Start") end)
			says("Pair.Ready")
			if not check("сани: меня везут", start and till(function() return heard("Pair.Go") end, 6)) then
				return nil
			end
			local r = start.run
			local s, reel, me = SimS.new(r.seed, r.stats, r.intro, r.done, r.home, r.open, r.calm, r.learn), TapeS.new(), { part = 1 }
			me.s, wheel = s, me
			server.require(RS.Shared.Foe).begin(s) -- как у сервера и у каюра: едут вдвоём, глыбы летят
			if start.egg then -- и яйцо на той же дороге: без него лента каюра поехала бы по другой трассе
				server.require(RS.Shared.Egg3).begin(s, start.egg, SimS.clear)
			end
			task.spawn(function()
				-- Сцена с пинком идёт и у него.
				local stop = os.clock() + 3.4
				while os.clock() < stop do task.wait() end
				local last = os.clock()
				while wheel == me and not s.caught do
					task.wait()
					local now = os.clock()
					while last < now and not s.caught do
						last += 1 / 60 / C.speed
						-- blind: каюр правит прямо в препятствия, и ловят его быстро.
						local steer = 0
						if me.blind then for k = 0, 1 do for _, it in SimS.chunk(s, math.floor(s.d / 200) + k) do
							if steer == 0 and ({ block = 1, roller = 1, swing = 1, pulse = 1, ball = 1, column = 1, vine = 1, pit = 1, flame = 1 })[it.kind] and it.d > s.d + 4 and it.d < s.d + 60 then steer = SimS.toward(s, it.x) end
						end end end
						local help = nil
						for i = (me.seen or 0) + 1, #friend.heard do
							if friend.heard[i][1] == "Pair.Help" then help = friend.heard[i][2] end
						end
						me.seen = #friend.heard
						local dt, eaten = TapeS.write(reel, 1 / 60, 1 / 60, { steer = steer, jump = false, nitro = false, help = help })
						TapeS.ride(s, dt, eaten)
						if TapeS.full(reel, true) or s.caught then
							local part, b = TapeS.cut(reel, s)
							me.part = part
							says("Pair.Drive", part, b)
						end
					end
				end
			end)
			return me
		end
		friend.heard = {}
		ahead += 700
		says("Duel.Ask", player.UserId, 1, true)
		check("сани: друг зовёт", till(function() return shows(L.t("pair_wants"), "Call") end), screenNow())
		tap("сани: сажусь", till(function() return find(L.t("pair_yes"), C.gui.Call) end), function() return RunView.active and heard("Pair.Start") end, 4)
		C.speed = 2
		local me = drives()
		check("сани: еду пассажиром", me and till(function() return on("Pair", "Throw") and find(L.t("pair_off"), C.gui.Pair) and C.sim.t > 1 end, 12), screenNow())
		check("сани: меток над каюром нет", tags(friend) == "false 0", tags(friend))
		check("сани: кнопок каюра нет", not find(L.t("nitro"), C.gui.Ride) and not find(L.t("jump"), C.gui.Ride))
		-- Мышь на середине зверя.
		local beast = C.mod("Guard").rig:node("Body").Position:Lerp(C.mod("Guard").rig:node("Head").Position, 0.4)
		local spot = WS.CurrentCamera:WorldToViewportPoint(beast)
		local real = WS.CurrentCamera.ViewportSize
		C.mouse = Vector2.new(spot.X / real.X * C.view.X, spot.Y / real.Y * C.view.Y)
		task.wait(0.1)
		local throw = on("Pair", "Throw")
		tap("сани: бросок", throw, function() return heard("Pair.Thrown") end)
		check("сани: попал", till(function() return heard("Pair.Help") end, 3), screenNow())
		tap("сани: сойти, спросили", on("Pair", "HopOff"), function() return find(L.t("jump_sure"), C.gui.Pair) end)
		task.wait(0.5)
		C.speed = 1
		tap("сани: сойти", on("Pair", "HopOff"), function() return RunView.active and Hop.on() and heard("Pair.Off") == true end, 4)
		-- Прячутся в ближайшем кадре: сцена началась ответом сервера, между кадрами.
		local began = os.clock()
		local gone = till(function() return not on("Pair", "HopOff").Visible and not on("Pair", "Throw").Visible end, 0.3)
		check("сани: лечу, кнопок нет", gone, `{os.clock() - began} с, сойти {on("Pair", "HopOff").Visible}, бросок {on("Pair", "Throw").Visible}, прыжок {Hop.on()}`)
		-- Каюр посреди моего прыжка вышел из игры.
		task.wait(1)
		wheel = nil
		says("Run.Finish", if me then me.part else 1, buffer.create(8))
		local before = C.sim.d
		task.wait(1)
		check("сани: каюр пропал, а я долетаю", RunView.active and Hop.busy() and C.sim.d > before + 10 and C.sim.d < before + 3 * C.sim.v, C.sim.d - before)
		tap("сани: итог после полёта", till(function() return on("Duel", "Ok") end, 10), function() return not on("Duel", "Ok") and not RunView.active and go() end, 4)
		check("сани: после заезда метки на месте", player.Character.Head.TestTag.Enabled and friend.Character.Head.TestTag.Enabled)

		-- Ещё раз, до поимки: лист пассажира.
		friend.heard = {}
		ahead += 700
		C.speed = 1
		says("Duel.Ask", player.UserId, 1, true)
		press(till(function() return find(L.t("pair_yes"), C.gui.Call) end))
		C.speed = 2
		me = drives()
		check("сани: снова еду", me and till(function() return on("Pair", "Throw") and C.sim.t > 6 end, 15), screenNow())
		if me then
			me.blind = true
			C.speed = 1 -- вдвое быстрее нельзя: за минуту лента обгонит часы сервера, и сторож её остановит
			till(function() return me.s.caught end, 100)
			check("сани: поймали обоих", till(function() return C.sim.caught end, 6), screenNow())
			check("сани: пассажир ждёт каюра", till(function() return shows(L.t("duel_watch", "Friend"), "Pair") end, 6), screenNow())
			C.speed = 1
			says("Run.Finish", me.part, buffer.create(8))
			tap("сани: лист закрыть", till(function() return on("Duel", "Ok") end, 6), function() return not on("Duel", "Ok") and not RunView.active and go() end, 4)
		end
		wheel = nil

		-- И ещё раз: накидал, поймали, прыгнул на хранителя. В пустыне: там он друга глотает, и дублёра на время нет в мире.
		friend.heard = {}
		ahead += 700
		local desert = server.require(RS.Shared.Zones).list[4]
		his.Speed, his.Best, data.Speed, data.Best = desert.need, desert.start + 10, desert.need, desert.start + 10
		sync()
		says("Duel.Ask", player.UserId, 4, true)
		press(till(function() return find(L.t("pair_yes"), C.gui.Call) end))
		C.speed = 2
		me = drives()
		check("прыжок: мы в пустыне", me and me.s.home == 4 or me and me.s.zone == 4, me and me.s.zone)
		check("прыжок: еду", me and till(function() return on("Pair", "Throw") and C.sim.t > 6 end, 15), screenNow())
		if me then
			C.speed = 1
			for i = 1, 9 do
				C.require(RS.LihFolk.Net).Send("Pair.Hit", 1)
				task.wait(0.75)
			end
			check("прыжок: попаданий хватает", till(function() return C.sim.dazed >= 8 end, 4) and shows(L.t("dive_ready"), "Pair"), `{C.sim.dazed} {screenNow()}`)
			me.blind = true
			till(function() return me.s.caught end, 100)
			tap("прыжок: кнопка", till(function() return on("Pair", "Jump") end, 8), function() return heard("Pair.Save") ~= nil and not on("Pair", "Jump") end, 4)
			check("прыжок: сцена идёт", till(function() return C.mod("Dive").on() end, 2), screenNow())
			-- Сцена началась ответом сервера, между кадрами: кнопка гаснет в ближайшем кадре.
			check("прыжок: сойти посреди сцены нельзя", till(function() return not on("Pair", "HopOff") or not on("Pair", "HopOff").Visible end, 0.3))
			tap("прыжок: итог после сцены", till(function() return on("Duel", "Ok") end, 20), function() return not on("Duel", "Ok") and not RunView.active and go() end, 4)
			check("прыжок: сцена убрана", not C.mod("Dive").on())
			check("прыжок: снова виден и приборы лагеря на месте", player.Character.Head.LocalTransparencyModifier == 0 and go() and C.gui.Cover:FindFirstChildOfClass("Frame").BackgroundTransparency > 0.9, `{player.Character.Head.LocalTransparencyModifier} {C.gui.Cover:FindFirstChildOfClass("Frame").BackgroundTransparency}`)
			says("Run.Finish", me.part, buffer.create(8))
		end
		wheel = nil
		friend.Character:Destroy()
		return
	end
	-- А теперь каюр я, а друг прыгает: еду дальше один, потом обычный конец.
	friend.heard = {}
	ahead += 700
	task.wait(1)
	press(till(function() return find(friend.DisplayName, C.gui.Camp) end))
	press(till(function() return find(L.t("pair_ask"), C.gui.Duel) end))
	till(function() return heard("Duel.Invite") end)
	C.sim = nil
	C.speed = 2
	says("Duel.Answer", true, 4)
	till(function() return heard("Pair.Start") end)
	says("Pair.Ready")
	check("прыжок друга: еду", till(function() return heard("Pair.Go") and C.sim and C.sim.t > 0.5 end, 12), screenNow())
	C.speed = 1
	for i = 1, 9 do
		says("Pair.Hit", 1)
		task.wait(0.75)
	end
	catch()
	says("Pair.Jump")
	check("прыжок друга: сцена идёт", till(function() return C.mod("Dive").on() end, 5), screenNow())
	check("прыжок друга: еду дальше один", till(function() return not C.mod("Dive").on() end, 20) and RunView.active and not C.mod("PairView").friend(), screenNow())
	catch()
	tap("прыжок друга: сдаться", till(function() return find(L.t("give_up"), C.gui.Over) end, 8), function() return not RunView.active and find(L.t("camp"), C.gui.Over) end, 6)
	tap("прыжок друга: в лагерь", till(function() return find(L.t("camp"), C.gui.Over) end), function() return not sheet() and go() end)
	-- Друг сам прыгает с саней и посреди прыжка выходит из игры, а я еду дальше и потом спрыгиваю тоже.
	together("вдвоём")
	hopOff("вдвоём")
	check("вдвоём: итог обоим", till(function() return heard("Pair.End") end, 4) and heard("Pair.End").coins > 0, heard("Pair.End") and heard("Pair.End").distance)
	tap("вдвоём: в лагерь", till(function() return find(L.t("camp"), C.gui.Over) end, 6), function() return not sheet() and go() end)
	together("друг прыгает")
	says("Pair.Leave")
	check("друг прыгает: сцена у меня, а я еду", till(function() return Hop.on() end, 3) and RunView.active and not C.sim.quit and shows(L.t("pair_leap", "Friend"), "Pops"), screenNow())
	bend(function(s) s.ghost = 1e9 end)
	task.wait(1.1)
	table.remove(here, table.find(here, friend))
	friend.Parent = nil
	Players.PlayerRemoving:Fire(friend)
	local went = C.sim.d
	check("друг пропал посреди прыжка: хранитель отстал", till(function() return C.sim.aid > 0 end, 2))
	check("друг пропал посреди прыжка: долетел, я еду", till(function() return not Hop.on() end, 6) and RunView.active and C.sim.d > went + 50 and not C.mod("PairView").friend(), C.sim.d - went)
	hopOff("один после друга")
	tap("один после друга: в лагерь", till(function() return find(L.t("camp"), C.gui.Over) end, 6), function() return not sheet() and go() end)
	friend.Character:Destroy()
end

---------------------------------------------------------------------------
-- 12а. Двор: кнопка под зверем, полная сцена, второй раз короткая и уход посреди неё
---------------------------------------------------------------------------
local function yard()
	local Rules, Plots = server.require(RS.Shared.Yard), server.require(RS.Shared.Plots)
	local YardC, plot, root = C.mod("Yard"), player:GetAttribute("Plot"), player.Character.HumanoidRootPart
	local species = nil
	for s in Rules.ROLE do species = if species == nil or s < species then s else species end
	data.Pets, data.Team = {}, {} -- один во дворе: рядом с ездовым большая кнопка звала бы верхом
	local role = Rules.name(pet(species))
	data.Settings.g_done = true
	sync()
	check("двор: зверь поселился", till(function() return string.find(player:GetAttribute("Home") or "", species, 1, true) end), player:GetAttribute("Home"))
	local Walk = server.require(RS.Shared.Walk)
	local function clock() return Rules.clock(player:GetAttribute("Yard"), WS:GetServerTimeNow()) end
	-- Идёт за зверем, пока тот не встанет и не появится кнопка.
	local function near()
		local since = nil -- кнопка должна продержаться: зверь мог уже уходить
		return till(function()
			local x, z = 0, 20 -- зверя ещё не поселили: ждём посреди двора
			local all = YardC.all[player]
			for _, k in if all then all.tracks else {} do if k.role == role then x, z = Walk.place(k, clock().t) end end
			root.CFrame = Plots.yard(plot) * CFrame.new(x + 6, 3, z)
			if not YardC.busy() then WS.CurrentCamera.CFrame = CFrame.lookAt((Plots.yard(plot) * CFrame.new(x + 16, 9, z + 6)).Position, (Plots.yard(plot) * CFrame.new(x, 3, z)).Position) end
			local o = C.gui:FindFirstChild("YardAsk") and C.gui.YardAsk:FindFirstChild("PetHim", true)
			local small = o and C.gui.YardAsk:FindFirstChild("pet", true) -- верхом можно на любом: большая зовёт в седло, гладит маленькая
			if small and small.Visible then o = small end
			for _, b in if o then { o, table.unpack(o:GetDescendants()) } else {} do
				if C.made[b] and C.gui.YardAsk:FindFirstChildWhichIsA("Frame").Visible then
					since = since or os.clock()
					return if os.clock() - since > 0.3 then b else nil
				end
			end
			since = nil
			return nil
		end, 45)
	end
	local function held() return clock().held end
	tap("двор: погладить", near(), held)
	check("двор: пока гладит, занят", YardC.busy())
	local full = os.clock()
	check("двор: полная сцена досмотрена и записана", till(function() return data.Met[species] and not YardC.busy() end, 30), Http:JSONEncode(data.Met))
	full = os.clock() - full
	table.insert(log, string.format("время полная сцена: %.1f", full))
	check("двор: кнопки вернулись", till(function() return find(L.t("go"), C.gui.Camp) end), screenNow())
	check("двор: зверь пошёл дальше", till(function() return not held() end, 5), player:GetAttribute("Yard"))
	tap("двор: погладить ещё раз", near(), held)
	local start = os.clock()
	check("двор: второй раз сцена короткая", till(function() return not YardC.busy() end, 20) and os.clock() - start < full * 0.9, os.clock() - start) table.insert(log, string.format("время короткая сцена: %.1f", os.clock() - start)) -- до 3,2 с из них игрок идёт к месту: в облаке он не ходит и ждёт весь срок
	till(function() return not held() end, 5)
	-- Зверь из упряжки вышел погулять: кнопка под жильцом работает и при нём.
	tap("двор: погладить третий раз", near(), held)
	task.wait(2)
	player.Character:FindFirstChildOfClass("Humanoid").Jump = true
	check("двор: ушёл посреди сцены", till(function() return not YardC.busy() end, 2))
	check("двор: зверь отпущен", till(function() return not held() end, 5), player:GetAttribute("Yard"))
	player.Character:FindFirstChildOfClass("Humanoid").Jump = false
	-- Угощение и мяч: миска и мяч у входа, зверь прибегает на кнопку сам.
	local function at_(spot, word) -- подошёл к вещи, большая кнопка говорит word
		root.CFrame = Plots.yard(plot) * CFrame.new(spot.X, 3, spot.Z - 2)
		local layer = C.gui:FindFirstChild("YardAsk")
		local o = layer and layer:FindFirstChild("PetHim", true)
		if not YardC.busy() then WS.CurrentCamera.CFrame = CFrame.lookAt((Plots.yard(plot) * CFrame.new(spot.X, 9, spot.Z - 14)).Position, (Plots.yard(plot) * CFrame.new(spot.X, 3, spot.Z)).Position) end
		if not o or not o.Visible or not layer:FindFirstChildWhichIsA("Frame").Visible or not shows(L.t(word), "YardAsk") then return nil end
		for _, b in { o, table.unpack(o:GetDescendants()) } do if C.made[b] then return b end end
		return nil
	end
	check("двор: кто не ест и не играет, у миски не зовётся", not till(function() return at_(Rules.BOWL, "yard_treat") end, 2))
	for id, one in data.Pets do if one.s == species then data.Pets[id] = nil end end
	for i, id in data.Team do if not data.Pets[id] then data.Team[i] = nil end end
	species = "storm_wolf"
	role = Rules.name(pet(species))
	sync()
	check("двор: волк поселился", till(function() return string.find(player:GetAttribute("Home") or "", species, 1, true) and YardC.all[player].by[role] and YardC.all[player].by[role].s == species end, 12), player:GetAttribute("Home"))
	data.Met[species] = nil
	tap("двор: угостить", till(function() return at_(Rules.BOWL, "yard_treat") end, 20), held, 20)
	check("двор: пока угощает, кнопок нет", YardC.busy() and till(function() return not C.gui.YardAsk:FindFirstChildWhichIsA("Frame").Visible end))
	local fed = os.clock()
	check("двор: угощение досмотрено", till(function() return not YardC.busy() end, 16) and os.clock() - fed > 5 and find(L.t("go"), C.gui.Camp) ~= nil, screenNow())
	check("двор: угощение знакомства не даёт", not data.Met[species])
	check("двор: волк пошёл дальше", till(function() return not held() end, 7), player:GetAttribute("Yard"))
	tap("двор: бросить мяч", till(function() return at_(Rules.TOY, "yard_toss") end, 20), held, 20)
	task.wait(4.5)
	player.Character:FindFirstChildOfClass("Humanoid").Jump = true
	check("двор: ушёл посреди броска", till(function() return not YardC.busy() end, 2))
	player.Character:FindFirstChildOfClass("Humanoid").Jump = false
	check("двор: волк доиграл и свободен", till(function() return not held() and not YardC.all[player].scene end, 9), player:GetAttribute("Yard"))
	check("двор: кнопки лагеря на месте", till(function() return find(L.t("go"), C.gui.Camp) end), screenNow())
end

---------------------------------------------------------------------------
-- 16. Стройка во дворе: полка, перетаскивание, четыре кнопки, назад и все выходы
---------------------------------------------------------------------------
local function build_()
	local Build, Things, Decor, Plots = C.mod("Build"), C.mod("YardDecor"), server.require(RS.Shared.Decor), server.require(RS.Shared.Plots)
	local cam, plot, root = WS.CurrentCamera, player:GetAttribute("Plot"), player.Character.HumanoidRootPart
	local Kind = Enum.UserInputType
	data.Settings.g_done, data.Yard.Box, data.Best = true, 30, math.max(data.Best, 3000)
	sync()
	root.CFrame = Plots.yard(plot) * CFrame.new(3, 3, 30)
	local screen = C.gui.Build:FindFirstChildWhichIsA("Frame"):FindFirstChildWhichIsA("Frame", true)
	while screen.Parent.Parent ~= C.gui.Build do screen = screen.Parent end
	for _, o in C.gui.Build:FindFirstChildWhichIsA("Frame"):GetChildren() do if o:IsA("Frame") and o.ZIndex and not o.Visible then screen = o end end
	local function open() return screen.Visible end
	local function named(name) return screen:FindFirstChild(name, true) end
	local function stands() return Decor.unpack(data.Yard.L) end
	local function same() local y = Things.all[player] return Decor.pack(y.list) == data.Yard.L end -- экран и сервер об одном
	local function ring() local b = named("bin") return b ~= nil and b.Visible end
	local function spot(t) -- где вещь на экране
		local q = cam.CFrame:PointToObjectSpace((Plots.yard(plot) * Decor.at(t)).Position)
		local k = C.view.Y / 2 / math.tan(math.rad(cam.FieldOfView / 2)) / -q.Z
		return Vector2.new(C.view.X / 2 + q.X * k, C.view.Y / 2 - q.Y * k)
	end
	local function middle(o) local r = rowOf(o) return (r.lo + r.hi) / 2 end
	local function finger(kind, p, touch, phase, used) touch.Position = Vector3.new(p.X, p.Y - 58, 0) C.input[phase]:Fire(touch, used or false) task.wait(0.05) end
	local function new() return { UserInputType = Kind.Touch, KeyCode = Enum.KeyCode.Unknown } end
	local function drag(from, to, stay) -- палец ведёт в три шага
		local f = new()
		finger("", from, f, "InputBegan", from.X < 200)
		for i = 1, 3 do finger("", from:Lerp(to, i / 3), f, "InputChanged") end
		if not stay then finger("", to, f, "InputEnded") end
		return f
	end
	local function key(code) C.input.InputBegan:Fire({ UserInputType = Kind.Keyboard, KeyCode = code, Position = Vector3.zero }, false) task.wait(0.05) end
	local function enter()
		local was = tap("стройка: открыть", till(function() local b = C.gui.Camp:FindFirstChild("Build", true) return b and b.Visible and find(L.t("build"), C.gui.Camp) end, 4), open)
		till(function() return cam.CameraType == Enum.CameraType.Scriptable and math.abs(cam.FieldOfView - 48) < 0.01 end, 3)
		task.wait(0.3)
		return was
	end
	local function free() return cam.CameraType == Enum.CameraType.Custom and cam.FieldOfView == 70 and find(L.t("go"), C.gui.Camp) ~= nil and not open() end

	check("стройка: готовый двор на экране", till(function() return Things.all[player] and #Things.all[player].items == #stands() and #stands() > 5 end, 6), data.Yard.L)
	enter()
	check("стройка: рука показывает новичку", till(function() return named("Mitt") end, 3))
	check("стройка: кошелёк", till(function() return find("30", screen) == nil and named("cross") and shows("30", "Build") end, 3), screenNow())
	local n, start = #stands(), data.Yard.L
	-- Нажал картинку: встала сама, за ящик.
	tap("стройка: поставить нажатием", named("box"), function() return #stands() == n + 1 and data.Yard.Box == 29 and ring() end)
	check("стройка: рука ушла", till(function() return named("Mitt") == nil end))
	check("стройка: двор на экране тот же", till(same), data.Yard.L)
	local was = stands()[n + 1]
	tap("стройка: повернуть", named("turn"), function() return stands()[n + 1].r ~= was.r end)
	tap("стройка: ещё такая", named("two"), function() return #stands() == n + 2 and data.Yard.Box == 28 end)
	do -- вплотную
		local a, b = stands()[n + 1], stands()[n + 2]
		check("стройка: встала вплотную", math.abs(a.cx - b.cx) + math.abs(a.cz - b.cz) == 2, data.Yard.L)
	end
	tap("стройка: убрать", named("bin"), function() return #stands() == n + 1 and data.Yard.Own.box == Decor.count(stands(), "box") + 1 and not ring() end)
	check("стройка: число на полке", till(function() return find("×1", screen) or shows("×1", "Build") end), screenNow())
	local at
	-- Вытащил с полки: сначала лежавшая, ящик не тратится.
	at = middle(named("box"))
	drag(at, Vector2.new(700, 330))
	check("стройка: вытащил с полки", till(function() return #stands() == n + 2 and data.Yard.Box == 28 and same() end), `{at} {#stands()} {n} {data.Yard.Box} {stands()[#stands()].id}`)
	tap("стройка: готово", named("check"), function() return not ring() end)
	-- Нажал на вещь, ткнул в другую клетку.
	local i = #stands()
	local f = new()
	at = spot(stands()[i])
	finger("", at, f, "InputBegan") finger("", at, f, "InputEnded")
	check("стройка: выбрал нажатием", till(ring))
	was = stands()[i]
	local aim = Decor.near(stands(), { id = "box", cx = 8, cz = 20, r = was.r }, i)
	f, at = new(), spot(aim)
	finger("", at, f, "InputBegan") finger("", at, f, "InputEnded")
	check("стройка: ткнул в другую клетку", till(function() local t = stands()[i] return t.cx ~= was.cx or t.cz ~= was.cz end), data.Yard.L)
	-- Второй палец не ломает перетаскивание.
	was = stands()[i]
	f = drag(spot(was), Vector2.new(620, 400), true)
	local two = new()
	finger("", Vector2.new(900, 300), two, "InputBegan") finger("", Vector2.new(950, 350), two, "InputChanged") finger("", Vector2.new(950, 350), two, "InputEnded")
	check("стройка: вещь осталась под первым пальцем", Things.item(i).hold ~= nil)
	finger("", Vector2.new(620, 400), f, "InputEnded")
	check("стройка: сдвинул", till(function() local t = stands()[i] return (t.cx ~= was.cx or t.cz ~= was.cz) and same() end), data.Yard.L)
	-- Касание пропало: вещь падает на свой след.
	was = stands()[i]
	drag(spot(was), Vector2.new(760, 330), true)
	C.input.WindowFocusReleased:Fire()
	check("стройка: касание потерялось, вещь встала", till(function() return Things.item(i).hold == nil and #stands() == i and same() end), data.Yard.L)
	-- Знак «палец поднят» не пришёл вовсе: следующее касание работает.
	f = drag(spot(stands()[i]), Vector2.new(700, 400), true)
	f.UserInputState = Enum.UserInputState.End
	drag(Vector2.new(640, 640), Vector2.new(640, 640))
	check("стройка: потерянный палец не держит вещь", till(function() return Things.item(i).hold == nil and same() end) and #stands() == i, data.Yard.L)
	-- На занятое: рядом.
	drag(spot(stands()[i]), spot(stands()[1]))
	check("стройка: на занятом съехала рядом", till(function() return #stands() == i and same() and #Decor.unpack(data.Yard.L) == i end), data.Yard.L)
	-- Обратно на полку и клавиши.
	drag(spot(stands()[i]), Vector2.new(60, 400))
	check("стройка: утащил на полку", till(function() return #stands() == i - 1 and same() end), data.Yard.L)
	tap("стройка: назад", named("back"), function() return #stands() == i end)
	C.down = Enum.KeyCode.LeftControl key(Enum.KeyCode.Z) C.down = nil
	check("стройка: Ctrl+Z", till(same, 3) and till(function() return #stands() == i end))
	f = new() at = spot(stands()[1]) finger("", at, f, "InputBegan") finger("", at, f, "InputEnded")
	check("стройка: выбрал старую вещь", till(ring))
	was = stands()[1]
	key(Enum.KeyCode.Right)
	check("стройка: стрелка сдвинула", till(function() return stands()[1].cz > was.cz and same() end), data.Yard.L)
	key(Enum.KeyCode.Delete)
	check("стройка: Delete убрал", till(function() return #stands() == i - 1 and not ring() end), data.Yard.L)
	tap("стройка: как было", named("Reset"), function() return data.Yard.L == start end)
	check("стройка: купленное не пропало", data.Yard.Own.box >= 2 and data.Yard.Box == 28, Http:JSONEncode(data.Yard.Own))
	-- Закрытое и дорогое не ставится. Закрытая карточка внизу полки.
	tap("стройка: закрытая вещь", named("piano"), function() return shows(L.t("build_closed", L.t("z_" .. server.require(RS.Shared.Zones).list[6].id)), "Pops") end)
	data.Yard.Box = 0 sync()
	tap("стройка: крест", named("cross"), function() return not open() end)
	check("стройка: камера вернулась", till(free, 3), screenNow())
	check("стройка: двор снова ведёт атрибут", till(function() return Things.all[player].L == data.Yard.L end, 6))
	enter()
	till(function() return shows("0", "Build") end, 3)
	tap("стройка: ящиков нет", named("bench"), function() return shows(L.t("build_box"), "Pops") end)
	-- Выходы без креста. Поворот телефона.
	C.view = Vector2.new(720, 1280)
	check("стройка: поворот экрана", till(function() return not open() and cam.CameraType == Enum.CameraType.Custom end, 2))
	C.view = Vector2.new(1280, 720)
	C.mod("Ui").fit()
	data.Yard.Box = 9 sync()
	-- Смерть с вещью в руке.
	enter()
	drag(spot(stands()[1]), Vector2.new(700, 330), true)
	local hum = player.Character:FindFirstChildOfClass("Humanoid")
	local real = player.Character
	player.Character = nil
	check("стройка: персонаж погиб", till(function() return not open() and cam.CameraType == Enum.CameraType.Custom end, 2))
	player.Character = real
	check("стройка: вещь из руки на месте", till(function() return Things.item(1) == nil or Things.item(1).hold == nil end) and data.Yard.L == start, data.Yard.L)
	-- Сервер отказал: двор на экране возвращается к его ответу, ящики тоже.
	enter()
	till(function() return shows("9", "Build") end, 3)
	data.Yard.Box = 0
	tap("стройка: отказ сервера", named("snowball"), function() return shows(L.t("build_box"), "Pops") end)
	check("стройка: после отказа всё как на сервере", till(function() return same() and shows("0", "Build") end, 3) and #stands() == n, data.Yard.L)
	data.Yard.Box = 9 sync()
	-- Геймпад: рамка по клеткам, выбрать, сдвинуть, повернуть, отпустить.
	local gone = stands()[1]
	key(Enum.KeyCode.DPadRight)
	for _ = 1, 40 do
		local w, d = Decor.size(gone.id, gone.r)
		local c = Build.cell()
		if c.X < gone.cx then key(Enum.KeyCode.DPadUp) elseif c.X >= gone.cx + w then key(Enum.KeyCode.DPadDown) elseif c.Y < gone.cz then key(Enum.KeyCode.DPadRight) elseif c.Y >= gone.cz + d then key(Enum.KeyCode.DPadLeft) end
	end
	key(Enum.KeyCode.ButtonA)
	check("стройка: геймпад выбрал", till(ring))
	key(Enum.KeyCode.DPadRight)
	check("стройка: геймпад сдвинул", till(function() return stands()[1].cz ~= gone.cz and same() end), data.Yard.L)
	key(Enum.KeyCode.ButtonL1)
	check("стройка: геймпад назад", till(function() return data.Yard.L == start and same() end), data.Yard.L)
	key(Enum.KeyCode.ButtonB)
	check("стройка: геймпад закрыл", till(free, 3))
	-- Оранжевое вокруг вещи, где тесно всем жильцам; где просторно или жильцов нет, его нет.
	do
		local Walk, was = server.require(RS.Shared.Walk), player:GetAttribute("Home")
		local who = { "astral_leviathan" }
		local function pads(color)
			local folder, k = Things.all[player].folder.Parent.Parent:FindFirstChild("Build"), 0
			for _, p in if folder then folder:GetChildren() else {} do
				if p.Name == "Pad" and p.Transparency < 1 and (not color or p.Color:ToHex() == color) then k += 1 end
			end
			return k
		end
		player:SetAttribute("Home", "")
		enter()
		tap("стройка: вещь без жильцов", named("box"), function() return #stands() == n + 1 and ring() end)
		task.wait(0.8)
		check("стройка: жильцов нет, площадки нет", pads() == 0, tostring(pads()))
		tap("стройка: крест без жильцов", named("cross"), function() return not open() end)
		till(free, 3)
		data.Settings.tight_hint = nil sync()
		task.wait(0.5)
		player:SetAttribute("Home", "astral_leviathan:normal:60") -- самый длинный: ему тесно и в почти пустом дворе
		enter()
		local k = #stands()
		local rest = stands() table.remove(rest, k)
		local function room(t) -- сколько жильцов встанет
			local all, c = table.clone(rest), 0
			table.insert(all, t)
			local F = Walk.field(Walk.boxes(all))
			for _, one in who do c += if (Walk.able(F, one, 1, t)) > 0 then 1 else 0 end
			return c
		end
		local wide, tight = {}, {}
		for cz = 0, 26, 2 do for cx = 0, 16 do
			local t = { id = "box", cx = cx, cz = cz, r = stands()[k].r }
			if Decor.free(rest, t) then table.insert(if room(t) > 0 then wide else tight, t) end
		end end
		local function move(list) -- тычком в клетку, пока не попадёт мимо чужих вещей
			for _, t in list do
				if not ring() then local f, at = new(), spot(stands()[k]) finger("", at, f, "InputBegan") finger("", at, f, "InputEnded") till(ring) end
				local f, at = new(), spot(t)
				finger("", at, f, "InputBegan") finger("", at, f, "InputEnded")
				if till(function() local q = stands()[k] return q and q.cx == t.cx and q.cz == t.cz end, 1) then return t end
			end
			return nil
		end
		check("стройка: есть просторное место", move(wide) ~= nil, tostring(#wide))
		task.wait(1.5)
		check("стройка: просторно, лишнего на полу нет", pads() == 0, `{pads()} {data.Yard.L} {player:GetAttribute("Home")}`)
		check("стройка: есть тесное место", move(tight) ~= nil, tostring(#tight))
		check("стройка: оранжевая площадка", till(function() return pads("ff9a1f") >= 1 and pads("35d15e") == 0 end, 3), `{pads()} {data.Yard.L}`)
		check("стройка: тесная вещь качается", till(function() return Things.item(k).tight == true and Things.item(k).rock > 0.5 end, 2))
		check("стройка: сказала словами", till(function() return shows(L.t("build_tight"), "Pops") end, 2), screenNow())
		check("стройка: отметка дошла до сохранения", till(function() return data.Settings.tight_hint == true end, 4))
		tap("стройка: готово у тесной", named("check"), function() return not ring() end)
		check("стройка: оранжевая осталась после галочки", pads("ff9a1f") >= 1, tostring(pads()))
		local f, at = new(), spot(stands()[k])
		finger("", at, f, "InputBegan") finger("", at, f, "InputEnded") till(ring)
		tap("стройка: убрать тесную", named("bin"), function() return #stands() == n end)
		check("стройка: площадки убраны вместе с вещью", till(function() return pads() == 0 end, 2), tostring(pads()))
		tap("стройка: крест после площадок", named("cross"), function() return not open() end)
		check("стройка: двор как был", till(function() return data.Yard.L == start end, 3), data.Yard.L)
		till(free, 3)
		player:SetAttribute("Home", was)
	end
	-- Камеру опускали, а тут снова всё закрыли: так уходят в приглашение, поединок и прорубь.
	enter()
	C.mod("CampView").leave()
	for _, quit in C.mod("CampView").places do quit() end
	check("стройка: приглашение закрыло", till(free, 2), screenNow())
	-- Дальний двор: мелкого нет, крупное стоит; подошли ближе, появилось всё.
	do
		local Env, far = C.mod("Env"), 0
		local other: any = setmetatable({ attrs = { Plot = 1 + (plot + 3) % 8, Decor = Decor.pack(Decor.START[3]) } }, { __index = player })
		function other:GetAttribute(k) return if self.attrs[k] ~= nil then self.attrs[k] else player:GetAttribute(k) end
		local players = Env.players
		Env.players = function() local out = table.clone(players()) table.insert(out, other) return out end
		local eye = Plots.yard(other.attrs.Plot) * CFrame.new(0, 40, 49)
		local function count() local k = 0 for _, it in Things.all[other] and Things.all[other].items or {} do k += if it.model and it.shown then 1 else 0 end return k end
		cam.CameraType = Enum.CameraType.Scriptable
		cam.CFrame = eye + Vector3.new(0, 200, 0) task.wait(1.5) far = count()
		cam.CFrame = eye task.wait(2)
		check("стройка: чужой двор вблизи полный", count() == #Decor.START[3], `{count()} из {#Decor.START[3]}`)
		check("стройка: издалека только крупное", far > 0 and far < count(), tostring(far))
		cam.CFrame = eye + Vector3.new(0, 900, 0) task.wait(1)
		check("стройка: совсем далеко пусто", count() == 0, tostring(count()))
		Env.players = players
		cam.CameraType = Enum.CameraType.Custom
	end
	-- Позвали в заезд с вещью с полки в руке: всё, что поставлено, сохранено.
	enter()
	tap("стройка: ещё одна", named("snowball"), function() return #stands() == n + 1 end)
	drag(middle(named("nest")), Vector2.new(700, 330), true)
	task.spawn(C.mod("Hud").run_, 1)
	check("стройка: заезд закрыл", till(function() return not open() and RunView.active end, 8), screenNow())
	check("стройка: поставленное цело", #stands() == n + 1 and hum.Health > 0, data.Yard.L)
	check("стройка: вещи двора в заезде убраны", till(function() return Things.all[player].folder.Parent.Parent == nil end))
end

---------------------------------------------------------------------------
-- 12б. Места лагеря: озеро, лунка, руки
---------------------------------------------------------------------------
local function places_()
	local Rules, Lake, World_ = server.require(RS.Shared.Lake), C.mod("Lake"), server.require(G.Lake)
	local root = player.Character.HumanoidRootPart
	local hum = player.Character:FindFirstChildOfClass("Humanoid")
	data.Settings.g_done = true
	sync()
	check("озеро: построилось после входа", till(function() return Lake.ready end, 12))
	local function ask() -- наша кнопка на экране
		local layer = C.gui:FindFirstChild("YardAsk")
		local o = layer and layer:FindFirstChild("PetHim", true)
		for _, b in if o then { o, table.unpack(o:GetDescendants()) } else {} do
			if C.made[b] and layer:FindFirstChildWhichIsA("Frame").Visible then return b end
		end
		return nil
	end
	local function stand(at)
		root.Anchored = true -- в облаке нет физики, иначе он висит и падает
		root.CFrame = CFrame.new(at) * CFrame.Angles(0, 1, 0)
		root.Anchored = false
		if WS.CurrentCamera.CameraType ~= Enum.CameraType.Scriptable then WS.CurrentCamera.CFrame = CFrame.lookAt(at + Vector3.new(4, 8, 14), at) end
	end
	local function kind() local m = Rules.read(player:GetAttribute("Lake")) return m and m.kind end
	local seat = Rules.seat(1) * Vector3.new(4, 3, 2)
	local function by() return till(function() stand(seat) return ask() end, 6) end
	tap("озеро: рыбачить", by(), function() return kind() == "fish" end)
	check("озеро: камера у лунки", till(function() return WS.CurrentCamera.CameraType == Enum.CameraType.Scriptable end))
	check("озеро: пока рыбачит, кнопки нет", till(function() return ask() == nil end))
	Lake.jump()
	check("озеро: встал прыжком", till(function() return kind() == nil and WS.CurrentCamera.CameraType == Enum.CameraType.Custom end, 4), player:GetAttribute("Lake"))
	-- Друг протягивает руку
	local friend = newPlayer("Friend", 102)
	friend.mute, friend.Parent = true, Players
	table.insert(here, friend)
	Players.PlayerAdded:Fire(friend)
	local his = till(function() return P.get(friend) end, 10)
	his.Intro = true
	till(function() return friend.Character and friend.Character:FindFirstChild("HumanoidRootPart") end, 5)
	local spot = Rules.AT + Vector3.new(10, 3, -20)
	friend.Character.HumanoidRootPart.CFrame = CFrame.new(spot + Vector3.new(7, 0, 0))
	stand(spot)
	till(function() stand(spot) return Lake.all[player] and Lake.all[friend] end, 5)
	World_.hand(friend)
	local function near() return till(function() stand(spot) return ask() end, 6) end
	tap("озеро: за руки", near(), function() return kind() == "ring" end, 3)
	check("озеро: друг тоже держит", Rules.read(friend:GetAttribute("Lake")) and Rules.read(friend:GetAttribute("Lake")).kind == "ring", friend:GetAttribute("Lake"))
	task.wait(0.6)
	Lake.jump()
	check("озеро: отпустил", till(function() return kind() ~= "ring" end, 3), player:GetAttribute("Lake"))
	check("озеро: тело отпущено", till(function() return kind() == nil and not root.Anchored end, 5))
	till(function() stand(Vector3.new(0, 4, 60)) return Lake.all[player] == nil end, 3)
	check("озеро: на берегу обычный шаг", Lake.all[player] == nil and hum.WalkSpeed > 20 and hum.AutoRotate, hum.WalkSpeed)
	check("озеро: кнопки лагеря на месте", till(function() return find(L.t("go"), C.gui.Camp) end), screenNow())
end

---------------------------------------------------------------------------
-- 12б. Остальные места лагеря (Client/Place): кнопка у вещи, камера, прыжок, свободное тело
---------------------------------------------------------------------------
-- Верхом: подошёл и сел, проехал, прыгнул, слез; издалека не сесть; попал в озеро, в стройку и в заезд, не слезая.
local function mount_()
	local Mount, Marks = C.mod("Mount"), server.require(RS.Shared.Mounts)
	local root = player.Character.HumanoidRootPart
	local hum = player.Character:FindFirstChildOfClass("Humanoid")
	data.Settings.g_done = true
	data.Pets, data.Team = {}, {}
	local uid = pet("storm_wolf")
	data.Team = { uid }
	sync()
	local function layer() return C.gui:FindFirstChild("YardAsk") end
	local function small() -- маленькая кнопка «Верхом» или «Слезть»
		for _, b in if layer() then layer():GetDescendants() else {} do
			if C.made[b] and b.Name == "ride" or C.made[b] and b.Parent and b.Parent.Name == "ride" then
				local f = b.Name == "ride" and b or b.Parent
				if f.Visible and layer():FindFirstChildWhichIsA("Frame").Visible then return b end
			end
		end
		return nil
	end
	local function on() return player:GetAttribute("Mount") ~= nil end
	local function phase() local one = Mount.all[player] return one and one.phase end
	local function stand(at)
		root.Anchored = true
		root.CFrame = CFrame.new(at) * CFrame.Angles(0, 1, 0)
		root.Anchored = false
		if WS.CurrentCamera.CameraType ~= Enum.CameraType.Scriptable then WS.CurrentCamera.CFrame = CFrame.lookAt(at + Vector3.new(4, 8, 14), at) end
	end
	local Yard, Plots = C.mod("Yard"), server.require(RS.Shared.Plots)
	local yard = Plots.yard(player:GetAttribute("Plot"))
	local function beside() -- подошёл к своему зверю во дворе
		local at = Yard.spot(uid)
		if not at then return false end
		local p = (yard:Inverse() * at).Position
		stand((yard * CFrame.new(p.X + (if p.X > 0 then -6 else 6), 3.5, p.Z)).Position)
		return true
	end
	check("верхом: волк во дворе", till(beside, 20) == true)
	local function call() -- позвал, как обучение: не чаще раза в три секунды
		for _ = 1, 5 do
			beside()
			if Yard.beckon(uid) then return true end
			task.wait(3)
		end
		return false
	end
	check("верхом: пришёл на зов", call())
	local function big() -- большая кнопка «Верхом»
		local o = layer() and layer():FindFirstChild("PetHim", true)
		if not o or not o.Visible or not layer():FindFirstChildWhichIsA("Frame").Visible or not shows(L.t("mount_on"), "YardAsk") then return nil end
		for _, b in { o, table.unpack(o:GetDescendants()) } do if C.made[b] then return b end end
		return nil
	end
	local function ride(name) -- до седла
		check(name .. ": сел", till(function() return phase() == "ride" end, 9), phase())
	end
	tap("верхом: кнопка у зверя", till(function() beside() return big() end, 16), on, 4)
	check("верхом: пока садится, кнопки нет", till(function() return small() == nil end))
	check("верхом: во дворе его нет", till(function() return Mount.away[player] ~= nil end, 3))
	ride("верхом")
	check("верхом: стоит, есть «Слезть»", till(small, 6) ~= nil)
	-- Колесо мыши: ближе и дальше, и обратно не отбрасывает.
	do
		local cam, was = WS.CurrentCamera, WS.CurrentCamera.CFrame
		local l = Mount.lens()
		till(function() return player.CameraMinZoomDistance < l.dist - 3 end, 4)
		check("верхом: можно приблизить и отдалить", player.CameraMinZoomDistance < l.dist - 3 and player.CameraMaxZoomDistance > l.dist + 10, `{player.CameraMinZoomDistance} {l.dist} {player.CameraMaxZoomDistance}`)
		local focus = root.Position + Vector3.new(0, 1.5 + l.high, 0)
		for _, far in { 32, 12 } do
			cam.CameraType = Enum.CameraType.Custom
			cam.CFrame = CFrame.lookAt(focus + Vector3.new(0, 0.4, 0.9).Unit * far, focus)
			Mount.eye(1 / 60) Mount.update(1 / 60)
			check("верхом: камера остаётся на " .. far, math.abs(l.dist - far) < 0.5, l.dist)
		end
		cam.CFrame = was
	end
	-- Едет: облако физики не считает, поэтому корень ведёт сама проверка.
	local from = root.Position
	Mount.input = function() return yard.LookVector end -- к дороге: там не во что упереться
	local far = 0
	Mount.move = function(_, x, z, yaw) local p = root.Position + Vector3.new(x, 0, z) / 60 far += Vector3.new(x, 0, z).Magnitude / 60 root.CFrame = CFrame.new(p) * CFrame.Angles(0, yaw, 0) end
	Mount.ground = function() return from.Y - 3 end
	check("верхом: поехал", till(function() return far > 20 end, 6), far)
	check("верхом: на ходу кнопки нет", small() == nil)
	check("верхом: в седле", phase() == "ride" and on())
	Mount.input = function() return Vector3.zero end
	till(function() return Mount.all[player].body.info.speed < 1 end, 3)
	-- Прыжок.
	local high = root.Position.Y
	local t0, flew = os.clock(), false
	till(function()
		local t = os.clock() - t0
		root.CFrame = CFrame.new(root.Position.X, high + math.max(0, 50 * t - 98 * t * t), root.Position.Z) * root.CFrame.Rotation
		flew = flew or Mount.all[player].air > 0
		return t > 0.9
	end, 2)
	root.CFrame = CFrame.new(root.Position.X, high, root.Position.Z) * root.CFrame.Rotation
	check("верхом: прыгнул и приземлился верхом", flew and till(function() return Mount.all[player] and Mount.all[player].air == 0 end, 2) and on())
	tap("верхом: слезть", till(small, 6), function() return not on() end, 4)
	check("верхом: на земле", till(function() return Mount.all[player] == nil end, 5), phase())
	check("верхом: волк вернулся во двор", till(function() return Mount.away[player] == nil end, 6))
	check("верхом: прыжок и поворот вернулись", hum.AutoRotate and hum.JumpPower > 0 and hum.CameraOffset.Magnitude < 0.1, `{hum.AutoRotate} {hum.JumpPower} {hum.CameraOffset}`)
	-- Из окна: зверя нет рядом и даже во дворе, он выпрыгивает из сугроба у ног.
	stand((yard * CFrame.new(0, 3.5, -60)).Position)
	task.wait(1.2)
	open("pets")
	pick(function(id) return id == uid end)
	tap("верхом из окна", win(L.t("mount_on")), function() return on() and C.mod("Hud").window == nil end, 4)
	check("верхом из окна: прибежал из сугроба", till(function() local one = Mount.all[player] return one ~= nil and one.hits.dig == true end, 2))
	ride("верхом из окна")
	local other, file = pet("void_tarasque"), Marks.KIND.void_tarasque -- закрыт только на время этой проверки
	for _, load in { server.require, C.require } do load(RS.Shared.Mounts).KIND.void_tarasque = nil end
	sync()
	open("pets")
	pick(function(id) return id == other end)
	tap("верхом из окна: на этом пока нельзя", win(L.t("mount_soon")) or win(L.t("mount_on")), said(L.t("mount_soon")))
	check("верхом из окна: остался на своём", on() and phase() == "ride")
	C.mod("Windows").close()
	tap("верхом из окна: слезть", till(small, 6), function() return not on() end, 4)
	check("верхом из окна: на земле", till(function() return Mount.all[player] == nil end, 5), phase())
	data.Pets[other] = nil
	for _, load in { server.require, C.require } do load(RS.Shared.Mounts).KIND.void_tarasque = file end
	sync()
	-- Озеро: сперва слезает.
	local function mounted(name)
		task.wait(1.2)
		till(beside, 12)
		call()
		tap(name .. ": кнопка", till(function() beside() return big() end, 16), on, 4)
		ride(name)
	end
	mounted("озеро верхом")
	local net = Mount.send
	net("Lake.Hand")
	check("озеро верхом: слез", till(function() return not on() end, 3))
	till(function() return Mount.all[player] == nil end, 5)
	-- Стройка: зверь стоит под игроком и ждёт (замечание 01.01.2027).
	mounted("стройка верхом")
	local spot = root.Position
	C.mod("Build").open()
	Mount.input = function() return yard.LookVector end
	task.wait(2)
	check("стройка верхом: зверь под игроком", on() and phase() == "ride", phase())
	check("стройка верхом: стоит на месте", ((root.Position - spot) * Vector3.new(1, 0, 1)).Magnitude < 1, (root.Position - spot).Magnitude)
	check("стройка верхом: «Слезть» не мешает", small() == nil)
	Mount.input = function() return Vector3.zero end
	C.mod("Build").close()
	till(function() return C.mod("Hud").free() end, 4)
	check("стройка верхом: закрыл, сидит дальше", on() and phase() == "ride", phase())
	check("стройка верхом: «Слезть» вернулась", till(small, 6) ~= nil)
	-- В окне у своего зверя «Слезть»: слез, и второй не прибегает.
	open("pets")
	pick(function(id) return id == uid end)
	check("верхом из окна: у своего «Слезть»", win(L.t("mount_on")) == nil)
	tap("верхом из окна: слез", win(L.t("mount_off")), function() return not on() end, 5)
	C.mod("Windows").close()
	local again = till(function() return on() end, 5)
	check("верхом из окна: второй не прибежал", not again and Mount.all[player] == nil)
	-- Зверя продали под седлом.
	mounted("продан под седлом")
	local kept = data.Pets[uid]
	data.Pets[uid], data.Team = nil, {}
	sync()
	check("продан под седлом: слез сам", till(function() return not on() and Mount.all[player] == nil end, 6), phase())
	data.Pets[uid], data.Team = kept, { uid }
	sync()
	-- Заезд прямо из седла.
	mounted("заезд верхом")
	C.mod("Hud").run_()
	check("заезд верхом: начался", till(function() return player:GetAttribute("Running") == true end, 12))
	check("заезд верхом: зверя под игроком нет", till(function() return Mount.all[player] == nil and not on() end, 3), phase())
	check("заезд верхом: тело свободно", hum.CameraOffset.Magnitude < 0.1 and C.mod("Walk").off[player] == nil)
end

local function spots_()
	local Place, Marks = C.mod("Place"), server.require(RS.Shared.Places)
	local World_ = server.require(G.Places)
	local root = player.Character.HumanoidRootPart
	data.Settings.g_done = true
	sync()
	check("места: построились после входа", till(function() return Place.ready end, 15))
	local function ask()
		local layer = C.gui:FindFirstChild("YardAsk")
		local o = layer and layer:FindFirstChild("PetHim", true)
		for _, b in if o then { o, table.unpack(o:GetDescendants()) } else {} do
			if C.made[b] and layer:FindFirstChildWhichIsA("Frame").Visible then return b end
		end
		return nil
	end
	local function stand(at)
		if WS.CurrentCamera.CameraType == Enum.CameraType.Scriptable then return end
		root.Anchored = true
		root.CFrame = CFrame.new(at) * CFrame.Angles(0, 1, 0)
		root.Anchored = false
		WS.CurrentCamera.CFrame = CFrame.lookAt(at + Vector3.new(4, 8, 14), at)
	end
	local function kind() local m = Marks.read(player:GetAttribute("Place")) return m and m.kind end
	local function free() return till(function() return kind() == nil and not root.Anchored and WS.CurrentCamera.CameraType == Enum.CameraType.Custom end, 9) end
	-- Спящий йети
	local Doze = server.require(RS.Shared.Doze)
	local by = Doze.AT * Vector3.new(6, 3, -30)
	if not till(function() stand(by) return ask() end, 6) then -- кнопка изредка не выходит: что ей мешает
		local open = {}
		for _, o in C.gui:GetChildren() do if o:IsA("ScreenGui") and o.Enabled then table.insert(open, o.Name) end end
		note(`йети: кнопки нет: свободен {C.mod("Hud").free()}, камера {WS.CurrentCamera.CameraType.Name}, место {kind()}, бежит {player:GetAttribute("Running")}, озеро {C.mod("Lake").all[player] ~= nil}, далеко {(root.Position - by).Magnitude // 1}, экраны {table.concat(open, " ")}`)
	end
	tap("йети: пощекотать", till(function() stand(by) return ask() end, 6), function() return kind() == "tickle" end)
	check("йети: камера у пяток", till(function() return WS.CurrentCamera.CameraType == Enum.CameraType.Scriptable end))
	check("йети: пока щекочет, кнопки нет", till(function() return ask() == nil end))
	check("йети: смех растёт", till(function() local s = Doze.read(WS:GetAttribute("Doze")) return Doze.level(s, WS:GetServerTimeNow()) > 0.1 end, 10), WS:GetAttribute("Doze"))
	Place.jump()
	check("йети: ушёл прыжком", free(), player:GetAttribute("Place"))
	World_.roll = function() return 0.1 end
	tap("йети: снова", till(function() stand(by) return ask() end, 6), function() return kind() == "tickle" end)
	check("йети: сгрёб", till(function() return kind() == "held" end, 26), player:GetAttribute("Place"))
	task.wait(3.4)
	check("йети: вертится и выбирается", till(function() Place.jump() task.wait(0.35) return kind() == "flung" end, 14), WS:GetAttribute("Doze"))
	check("йети: свободен", free(), player:GetAttribute("Place"))
	World_.roll = function() return math.random() end
	-- Горка
	local Hill = server.require(RS.Shared.Hill)
	local top = Hill.AT * Vector3.new(6, Hill.TOP + 3, 7)
	tap("горка: сесть", till(function() stand(top) return ask() end, 6), function() return kind() == "sit" end)
	check("горка: камера у ватрушки", till(function() return WS.CurrentCamera.CameraType == Enum.CameraType.Scriptable end))
	Place.jump()
	check("горка: встал прыжком", free(), player:GetAttribute("Place"))
	tap("горка: снова", till(function() stand(top) return ask() end, 6), function() return kind() == "sit" end)
	check("горка: поехал сам", till(function() return kind() == "ride" end, 9), player:GetAttribute("Place"))
	task.wait(2.4)
	Place.jump()
	check("горка: спрыгнул на ходу", till(function() return kind() == "spill" end, 3), player:GetAttribute("Place"))
	check("горка: свободен", free(), player:GetAttribute("Place"))
	-- Вышка
	local Tower = server.require(RS.Shared.Tower)
	local low, edge = Tower.AT * Vector3.new(3, 3, 13), Tower.AT * Vector3.new(2, Tower.TOP + 3, 2)
	tap("вышка: наверх", till(function() stand(low) return ask() end, 6), function() return kind() == "climb" end)
	check("вышка: долез", till(function() return kind() == nil end, 9) and free() and root.Position.Y > Tower.TOP, root.Position.Y)
	tap("вышка: взяться", till(function() stand(edge) return ask() end, 6), function() return kind() == "hang" end)
	check("вышка: камера у края", till(function() return WS.CurrentCamera.CameraType == Enum.CameraType.Scriptable end))
	Place.jump()
	check("вышка: отошёл прыжком", free(), player:GetAttribute("Place"))
	tap("вышка: снова", till(function() stand(edge) return ask() end, 6), function() return kind() == "hang" end)
	check("вышка: поехал", till(function() return kind() == "zip" end, 22), player:GetAttribute("Place"))
	task.wait(2.6)
	Place.jump()
	check("вышка: отпустил руки", till(function() return kind() == "drop" end, 3), player:GetAttribute("Place"))
	check("вышка: свободен", free(), player:GetAttribute("Place"))
	-- Барабаны
	local Drums = server.require(RS.Shared.Drums)
	for i = 1, 4 do
		local by = (Drums.seat(i) * CFrame.new(0, 3, if i == 1 then 4.2 else 3)).Position
		tap("барабаны: сесть " .. i, till(function() stand(by) return ask() end, 6), function() return kind() == "play" end)
		if i == 1 then
			check("барабаны: камера", till(function() return WS.CurrentCamera.CameraType == Enum.CameraType.Scriptable end))
			task.wait(3)
		end
		Place.jump()
		check("барабаны: встал " .. i, free(), player:GetAttribute("Place"))
	end
	-- Источник
	local Spring = server.require(RS.Shared.Spring)
	local foot = (Spring.AT * Spring.FOOT * CFrame.new(1, 3, 2)).Position
	tap("источник: залезть", till(function() stand(foot) return ask() end, 6), function() return kind() == "sit" end)
	tap("источник: брызнуть", till(ask, Spring.ENTER + 6), function() return player:GetAttribute("Splash") ~= nil end)
	check("источник: кнопка вернулась", till(ask, 4) ~= nil)
	Place.jump()
	check("источник: вышел", free(), player:GetAttribute("Place"))
	check("места: кнопки лагеря на месте", till(function() return find(L.t("go"), C.gui.Camp) end), screenNow())
end

---------------------------------------------------------------------------
-- 12е. Уступ: шар отправили, позвали, построилось. Кнопки у построек
---------------------------------------------------------------------------
local function bluff_()
	local Place, Marks = C.mod("Place"), server.require(RS.Shared.Places)
	local Rules, Trek = server.require(RS.Shared.Bluff), server.require(RS.Shared.Trek)
	local root = player.Character.HumanoidRootPart
	data.Settings.g_done = true
	local team = data.Team
	for uid in data.Pets do if not table.find(team, uid) then data.Pets[uid] = nil end end
	sync()
	local plot = player:GetAttribute("Plot")
	check("уступ: места построились", till(function() return Place.ready end, 15))
	local function ask(word)
		local layer = C.gui:FindFirstChild("YardAsk")
		local o = layer and layer:FindFirstChild("PetHim", true)
		for _, b in if o then { o, table.unpack(o:GetDescendants()) } else {} do
			if C.made[b] and layer:FindFirstChildWhichIsA("Frame").Visible and find(L.t(word), layer) then return b end
		end
		return nil
	end
	local function stand(at)
		if WS.CurrentCamera.CameraType == Enum.CameraType.Scriptable then return end
		root.Anchored = true
		root.CFrame = CFrame.new(at)
		root.Anchored = false
		WS.CurrentCamera.CFrame = CFrame.lookAt(at + Vector3.new(4, 8, 14), at)
	end
	local function kind() local m = Marks.read(player:GetAttribute("Place")) return m and m.kind end
	local function free() return till(function() return kind() == nil and not root.Anchored and WS.CurrentCamera.CameraType == Enum.CameraType.Custom end, 12) end
	local by = Rules.spot(plot, "balloon") + Vector3.new(0, 3, 0)
	local function off(name, seen) tap(name, till(function() stand(by) return ask("sky_send") end, 20), seen) end
	off("шар: без свободных зверей объясняет", function() return shows(L.t("sky_nobody"), "Pops") end)
	pet("frost_jerboa") pet("snow_markhor")
	sync()
	off("шар: отправить", function() return player:GetAttribute("Fly") ~= nil and kind() == "send" end)
	check("шар: камера сцены", till(function() return WS.CurrentCamera.CameraType == Enum.CameraType.Scriptable end))
	check("шар: сцена кончилась, управление вернулось", free(), player:GetAttribute("Place"))
	check("шар: часы над мешком", till(function() stand(by) local g = WS:FindFirstChild("Clock", true) return g and g.Enabled end, 8))
	data.Trek.Fly.from -= 60
	sync()
	tap("шар: позвать", till(function() stand(by) return ask("sky_call") end, 12), function() return player:GetAttribute("Down") ~= nil and kind() == "call" end)
	check("шар: первая постройка", data.Trek.Step == 1 and player:GetAttribute("Camp") == "1:0:0", player:GetAttribute("Camp"))
	check("шар: пока несёт мешок, кнопки нет", ask("sky_send") == nil and ask("sky_call") == nil)
	check("шар: встретил, управление вернулось", free(), player:GetAttribute("Place"))
	check("шар: полоса следующей постройки", till(function()
		local g = WS:FindFirstChild("Boxes", true)
		local seen = {}
		for _, o in if g and g.Enabled then g:GetDescendants() else {} do
			seen[if o:IsA("TextLabel") then o.Text else ""] = true
		end
		return seen["0/10"] and seen[L.t("build_" .. Trek.ORDER[2].id)]
	end, 10))
	-- Вышел из сцены прыжком: шар улетает сам
	off("шар: отправить снова", function() return kind() == "send" end)
	task.wait(3)
	Place.jump() C.mod("Place").input = function() return Vector3.new(0, 0, 1) end
	check("шар: ушёл посреди сцены", till(function() return kind() == nil end, 5) and data.Trek.Fly ~= nil, player:GetAttribute("Place"))
	C.mod("Place").input = function() return Vector3.zero end
	-- Мешок пуст 18 минут: вместо кнопки часы до первого ящика
	task.wait(9)
	local function left() stand(by) local g = WS:FindFirstChild("Clock", true) return g and g.Enabled and g:FindFirstChildWhichIsA("TextLabel", true).Text end
	check("шар: мешок пуст, звать нечем", not data.Trek.Fly.quick and till(function() return left() end, 8) and ask("sky_call") == nil, left())
	check("шар: часы до первого ящика", till(function() local a = left() return a and a ~= "" and Trek.when(1) < 1200 and a == L.t("sky_first", L.time(data.Trek.Fly.from + Trek.when(1) - Place.now())) end, 4), left())
	data.Trek.Fly.from -= 1200
	sync()
	check("шар: первый ящик есть, можно звать", till(function() stand(by) return ask("sky_call") end, 6) ~= nil)
	-- Постройки
	data.Trek.Step = 7
	sync()
	local function at(id, off_) return Rules.spot(plot, id) + Vector3.new(0, 3, 0) end
	tap("котёл: сварить", till(function() stand(at("kettle")) return ask("camp_cook") end, 14), function() return player:GetAttribute("Soup") ~= nil end)
	tap("котёл: поесть", till(function() stand(at("kettle")) return ask("camp_eat") end, 6), function() return kind() == "eat" end)
	check("котёл: свободен", free(), player:GetAttribute("Place"))
	tap("рог: протрубить", till(function() stand(at("horn")) return ask("camp_blow") end, 6), function() return kind() == "blow" end)
	check("рог: свободен", free(), player:GetAttribute("Place"))
	tap("труба: посмотреть", till(function() stand(at("scope")) return ask("camp_look") end, 6), function() return kind() == "look" end)
	Place.jump()
	check("труба: свободен", free(), player:GetAttribute("Place"))
	tap("карусель: сесть", till(function() stand(Rules.at(plot, "wheel") * Vector3.new(0, 3, -13)) return ask("camp_ride") end, 6), function() return kind() == "sit" end)
	Place.jump()
	check("карусель: свободен", free(), player:GetAttribute("Place"))
	-- Ушёл тренировать прямо из карусели: потом ноги свободны.
	local seat = till(function() stand(Rules.at(plot, "wheel") * Vector3.new(0, 3, -13)) return ask("camp_ride") end, 6)
	tap("карусель: сесть ещё раз", seat, function() return kind() == "sit" end)
	local uid = next(data.Pets)
	data.Pets[uid].t = nil
	sync()
	task.spawn(function() Hud.train_(uid) end)
	check("карусель: началась тренировка", till(function() return C.gui:FindFirstChild("Drill") and Hud.training end, 6), screenNow())
	press(till(function()
		for _, row in buttons() do
			if row.screen == "Drill" and row.o.Size.Y.Offset == 46 then return row.o end
		end
		return nil
	end, 12))
	press(till(function() return find(L.t("camp"), C.gui.Drill) end))
	check("карусель: после тренировки ходит", till(function() return not Hud.training end, 8) and not root.Anchored and not player:GetAttribute("Place"), `якорь {root.Anchored}, место {player:GetAttribute("Place")}`)
	check("уступ: кнопки лагеря на месте", till(function() return find(L.t("go"), C.gui.Camp) end), screenNow())
end

---------------------------------------------------------------------------
-- 12д. Друзья: одна кнопка в лагере и на листе итога, выбор, полоска ожидания, встреча. Правила сервера проверяет together.luau.
---------------------------------------------------------------------------
local function mates_()
	data.Settings.g_done, data.Settings.duel_hint, data.Intro, data.Speed = true, true, true, 1e4
	data.Best = math.max(data.Best, 1500)
	sync()
	local Tog, Plots = server.require(G.Together), server.require(RS.Shared.Plots)
	local function friendly(screen) -- та самая кнопка
		return function()
			local o = C.gui[screen]:FindFirstChild("Friend", true)
			return if o and C.made[o] then o else nil
		end
	end
	local function arrives(name, id)
		local one = newPlayer(name, id)
		one.mute, one.Parent = true, Players
		one.Character.HumanoidRootPart.Anchored = true
		one.Character:PivotTo(CFrame.new(600, 5, 600))
		table.insert(here, one)
		Players.PlayerAdded:Fire(one)
		local his = till(function() return P.get(one) end, 10)
		his.Intro, his.Speed, his.Settings.g_done = true, 1e4, true
		return one, his
	end
	local function says(who, name, ...)
		local r = remotes:FindFirstChild(name)
		if r.ClassName == "RemoteFunction" then
			return r.OnServerInvoke(who, wire(...))
		end
		r.OnServerEvent:Fire(who, wire(...))
		return nil
	end
	local function heard(who, name)
		for i = #who.heard, 1, -1 do
			if who.heard[i][1] == name then
				return who.heard[i][2] or true
			end
		end
		return nil
	end
	local function on(screen, name)
		local o = C.gui[screen]:FindFirstChild(name, true)
		return if o and C.made[o] then o else nil
	end
	for _, name in { "Offer", "Guide" } do C.mod(name).tick = function() return false end end -- карточки, которые выходят сами, закрыли бы лагерь посреди проверки
	C.invited = nil
	check("друзья: на пустом сервере кнопка есть", till(function() return shows(L.t("to_call"), "Camp") end), screenNow())
	tap("друзья: зовём из Roblox", friendly("Camp")(), function() return C.invited end)
	-- Пришёл друг: на кнопке его лицо, одно нажатие.
	P.isFriend = function() return true end
	local friend = arrives("Friend", 104)
	P.meet(player, {}) P.meet(friend, { player })
	sync()
	check("друзья: на кнопке лицо", till(function()
		local b = friendly("Camp")()
		for _, o in if b then b:GetDescendants() else {} do if o:IsA("ImageLabel") and string.find(o.Image, "id=" .. friend.UserId, 1, true) then return true end end
		return false
	end), screenNow())
	tap("друзья: одно нажатие, и он видит карточку", friendly("Camp")(), function() return heard(friend, "Duel.Invite") and heard(friend, "Duel.Invite").ride == true and on("Call", "Stop") end)
	check("друзья: подарок обещан", heard(friend, "Duel.Invite").gift == true)
	tap("друзья: передумал", on("Call", "Stop"), function() return heard(friend, "Duel.Off") and heard(friend, "Duel.Off").kind == "gone" and not on("Call", "Stop") end)
	-- Открыто несколько миров: сперва выбор, друг уже отмечен. Едут в тот, который нажали.
	local was, fast = data.Best, data.Speed
	data.Best, data.Speed = server.require(RS.Shared.Zones).list[4].start + 10, 1e12
	sync()
	for _, world in { 2, 4 } do
		ahead += 700
		friend.heard = {}
		tap("миры: выбор открылся", friendly("Camp")(), function() return on("Duel", "World4") and not on("Duel", "World5") and not heard(friend, "Duel.Invite") end)
		press(till(function() return on("Duel", "World" .. world) end))
		tap("миры: друг видит тот самый мир", on("Duel", "Go"), function() return heard(friend, "Duel.Invite") and heard(friend, "Duel.Invite").world == world and on("Call", "Stop") end)
		check("миры: на полоске он же", C.gui.Call:FindFirstChild("Where" .. world, true) ~= nil, screenNow())
		press(on("Call", "Stop"))
		task.wait(2)
	end
	data.Best, data.Speed = was, fast
	sync()
	-- С листа итога, пока друг едет: зов ждёт.
	friend.heard = {}
	ahead += 700
	says(friend, "Run.Start")
	C.sim = nil
	press(go())
	driving("друзья: свой заезд", 10)
	catch()
	press(find(L.t("give_up"), C.gui.Over))
	till(function() return find(L.t("again"), C.gui.Over) end, 5)
	tap("друзья: позвать с листа итога", friendly("Over")(), function() return not sheet() and shows(L.t("to_later", "Friend"), "Pops") end, 4)
	check("друзья: в заезде карточки у него нет", heard(friend, "Duel.Invite") == nil)
	server.require(G.Runs).leave(friend)
	check("друзья: вернулся, карточка пришла сама", till(function() return heard(friend, "Duel.Invite") and on("Call", "Stop") end, 6), screenNow())
	-- Он зовёт, пока открыт лист итога: карточка поверх листа и нажимается.
	press(on("Call", "Stop"))
	ahead += 700
	task.wait(0.6)
	C.mod("Hud").result({ coins = 5, eggs = {}, distance = 900, best = false, wild = {}, lost = 0 }, { d = 900, zone = 1 })
	says(friend, "Duel.Ask", player.UserId, 1, true)
	check("друзья: карточка поверх листа", till(function() return shows(L.t("pair_wants"), "Call") end), screenNow())
	tap("друзья: не сейчас", on("Call", "No"), function() return not on("Call", "No") end)
	press(find(L.t("camp"), C.gui.Over))
	-- Друг и ещё один игрок: выбор.
	local other = arrives("Other", 105)
	P.isFriend = function(x, y) return x ~= other and y ~= other end
	P.part(other) P.meet(other, { player, friend })
	sync()
	ahead += 700
	check("друзья: двое, на кнопке снова сани", till(function() local b = friendly("Camp")() if not b then return false end for _, o in b:GetDescendants() do if o:IsA("ImageLabel") and string.find(o.Image, "id=", 1, true) and string.find(o.Image, "rbxthumb", 1, true) then return false end end return true end), screenNow())
	tap("друзья: выбор", friendly("Camp")(), function() return on("Duel", "Mate1") and on("Duel", "Mate2") and on("Duel", "Out") end)
	tap("друзья: закрыть выбор", on("Duel", "Close"), function() return not on("Duel", "Mate1") end)
	press(friendly("Camp")())
	C.invited = nil
	tap("друзья: друг не здесь", till(function() return on("Duel", "Out") end), function() return C.invited and not on("Duel", "Out") end)
	press(friendly("Camp")())
	-- Из выбора можно снова открыть окно «Вдвоём»: закрыть его можно сразу, «Позвать друга» в нём та же кнопка, что в лагере.
	tap("друзья: чем вдвоём лучше", till(function() return on("Duel", "How") end), function() return C.gui.Duo:FindFirstChild("Duo", true) and not on("Duel", "Mate1") end)
	tap("друзья: окно закрывается сразу", shut(), function() return not C.gui.Duo:FindFirstChild("Duo", true) and Hud.free() end)
	press(friendly("Camp")())
	press(till(function() return on("Duel", "How") end))
	tap("друзья: из окна обратно в выбор", till(function() return on("Duo", "Call") end), function() return on("Duel", "Mate1") and not C.gui.Duo:FindFirstChild("Duo", true) end)
	tap("друзья: закрыть выбор второй раз", on("Duel", "Close"), function() return not on("Duel", "Mate1") end)
	local went = false
	C.mod("Duo").show(function() went = true end)
	tap("друзья: из окна снова в выбор, заезд не начался", till(function() return on("Duo", "Call") end), function() return on("Duel", "Mate1") and not C.gui.Duo:FindFirstChild("Duo", true) and not went end)
	other.heard = {}
	press(till(function() return on("Duel", "Mate2") end))
	tap("друзья: не друга тоже можно", on("Duel", "Go"), function() return heard(other, "Duel.Invite") and on("Call", "Stop") end)
	press(on("Call", "Stop"))
	task.wait(2)
	press(friendly("Camp")())
	friend.heard = {}
	press(till(function() return on("Duel", "Go") end))
	check("друзья: никого не отметил, никого не позвал", on("Duel", "Go") and not heard(friend, "Duel.Invite"))
	press(on("Duel", "Mate1"))
	tap("друзья: первым в ряду друг", on("Duel", "Go"), function() return heard(friend, "Duel.Invite") end)
	says(friend, "Duel.Answer", false, 1)
	check("друзья: отказ виден, полоска ушла", till(function() return shows(L.t("duel_refused", "Friend"), "Pops") and not on("Call", "Stop") end), screenNow())
	-- Втроём: второй зов с полоски, первый согласился и ждёт, передумал.
	ahead += 700
	task.wait(1)
	friend.heard, other.heard = {}, {}
	press(friendly("Camp")())
	press(till(function() return on("Duel", "Mate1") end))
	press(on("Duel", "Go"))
	tap("втроём: позвать ещё одного", till(function() return on("Call", "More") end), function() return on("Duel", "Mate1") and not on("Duel", "Mate2") end)
	tap("втроём: остался только второй", on("Duel", "Go"), function() return heard(other, "Duel.Invite") and on("Call", "Stop") and not on("Call", "More") end)
	says(friend, "Duel.Answer", true, 1)
	check("втроём: первый ждёт второго", till(function() return heard(friend, "Together.Wait") end) and not RunView.active)
	tap("втроём: передумал, отпустил обоих", on("Call", "Stop"), function() return heard(friend, "Duel.Off") and heard(other, "Duel.Off") and not on("Call", "Stop") end)
	-- Оба отмечены сразу: первый не уезжает, пока второй не ответил.
	ahead += 700
	task.wait(1)
	friend.heard, other.heard = {}, {}
	press(friendly("Camp")())
	press(till(function() return on("Duel", "Mate1") end))
	tap("вдвоём разом: отметил первого", on("Duel", "Mate2"), function() return shows(L.t("to_both"), "Duel") end)
	tap("вдвоём разом: зов ушёл обоим", on("Duel", "Go"), function() return heard(friend, "Duel.Invite") and heard(other, "Duel.Invite") and on("Call", "Stop") and not on("Call", "More") end)
	says(friend, "Duel.Answer", true, 1)
	task.wait(0.5)
	check("вдвоём разом: первый согласился и ждёт", heard(friend, "Together.Wait") and not heard(friend, "Pair.Start") and not RunView.active)
	says(other, "Duel.Answer", true, 1)
	check("вдвоём разом: второй согласился, едут трое", till(function() return heard(friend, "Pair.Start") and heard(other, "Pair.Start") and RunView.active end, 6), screenNow())
	says(friend, "Pair.Ready") says(other, "Pair.Ready")
	check("вдвоём разом: поехали", till(function() return heard(friend, "Pair.Go") and C.sim and C.sim.t > 0.5 end, 12), screenNow())
	check("вдвоём разом: поймали", catch(), screenNow())
	tap("вдвоём разом: сдаться", find(L.t("give_up"), C.gui.Over), function() return heard(friend, "Pair.End") and heard(other, "Pair.End") end, 4)
	tap("вдвоём разом: в лагерь", till(function() return find(L.t("camp"), C.gui.Over) end), function() return not RunView.active and Hud.free() end, 4)
	task.wait(1)
	-- Друг зовёт двоих, другой успел раньше: я на ватрушке.
	ahead += 700
	friend.heard, other.heard = {}, {}
	says(friend, "Duel.Ask", player.UserId, 1, true)
	says(friend, "Duel.Ask", 105, 1, true)
	says(other, "Duel.Answer", true, 1)
	press(till(function() return on("Call", "Yes") end, 5))
	check("втроём: я на ватрушке", till(function() return RunView.active and C.mod("Tube").on() end, 6) and heard(friend, "Pair.Start") and heard(other, "Pair.Start"), screenNow())
	says(friend, "Pair.Ready") says(other, "Pair.Ready")
	check("втроём: поехали", till(function() return heard(friend, "Pair.Go") and heard(other, "Pair.Go") end, 10))
	local function cover(who) local char = who.Character return char.HumanoidRootPart.LocalTransparencyModifier, char:FindFirstChildOfClass("Humanoid").DisplayDistanceType end
	check("в заезде: пассажир не висит в лагере", till(function() return cover(other) == 1 end, 3), cover(other))
	check("в заезде: над головами пусто", till(function() local _, a = cover(friend) local _, b = cover(other) return a == Enum.HumanoidDisplayDistanceType.None and b == a end, 3))
	says(friend, "Pair.Leave")
	server.require(G.Runs).leave(friend)
	check("втроём: заезд кончился, я в лагере", till(function() return not RunView.active and not C.mod("Tube").on() end, 8), screenNow())
	check("в лагере: друга и имя снова видно", till(function() local k, name = cover(other) return k == 0 and name == Enum.HumanoidDisplayDistanceType.Viewer end, 5), cover(other))
	task.wait(1)
	C.mod("DuelHud").closeCard()
	friend.heard, other.heard = {}, {}
	-- Я сам пришёл по приглашению друга: стою рядом, карточка от него без нажатий.
	ahead += 700
	friend:SetAttribute("Plot", 4)
	Tog.join = function() return { ReferredByPlayerId = 104 } end
	task.spawn(Tog.arrive, player)
	check("друзья: встал рядом с другом", till(function() return (player.Character.HumanoidRootPart.Position - Plots.spawn(4).Position).Magnitude < 9 end, 4), screenNow())
	check("друзья: другу сказано, кто пришёл", heard(friend, "Together.Came") and heard(friend, "Together.Came").new == false)
	tap("друзья: сажусь к тому, кто звал", till(function() return on("Call", "Yes") end, 5), function() return RunView.active and heard(friend, "Pair.Start") and heard(friend, "Pair.Start").drive == true end, 5)
	says(friend, "Pair.Ready")
	check("друзья: поехали вместе", till(function() return heard(friend, "Pair.Go") end, 8))
end

-- Новичок по приглашению: фильм и первая погоня как у всех, потом он рядом с другом и сразу садится к нему.
local function guest()
	local Tog, Plots = server.require(G.Together), server.require(RS.Shared.Plots)
	local friend = newPlayer("Friend", 104)
	friend.mute, friend.Parent = true, Players
	table.insert(here, friend)
	Players.PlayerAdded:Fire(friend)
	local his = till(function() return P.get(friend) end, 10)
	his.Intro, his.Speed, his.Settings.g_done = true, 1e4, true
	friend:SetAttribute("Plot", 4)
	local function heard(name)
		for i = #friend.heard, 1, -1 do
			if friend.heard[i][1] == name then
				return friend.heard[i][2] or true
			end
		end
		return nil
	end
	Tog.join = function() return { ReferredByPlayerId = 104 } end
	task.spawn(Tog.arrive, player)
	check("гость: другу сказано, что он смотрит начало", till(function() return heard("Together.Came") end, 3) and heard("Together.Came").new == true)
	first()
	check("гость: после погони стоит рядом с другом", till(function() return (player.Character.HumanoidRootPart.Position - Plots.spawn(4).Position).Magnitude < 9 end, 3), tostring(player.Character.HumanoidRootPart.Position))
	local yes = till(function()
		local o = C.gui.Call:FindFirstChild("Yes", true)
		return if o and C.made[o] then o else nil
	end, 6)
	check("гость: в карточке обещан подарок", yes and till(function() return shows(L.t("to_gift"), "Call") end, 2), tostring(hidden[L.t("to_gift")]) .. " | " .. screenNow()) -- карточка выезжает сверху
	tap("гость: садится", yes, function() return RunView.active and heard("Pair.Start") and heard("Pair.Start").drive == true end, 5)
	remotes:FindFirstChild("Pair.Ready").OnServerEvent:Fire(friend)
	check("гость: поехали", till(function() return heard("Pair.Go") end, 8))
	-- Друг вышел: гость снова в лагере, и обучение идёт с того же места.
	server.require(G.Runs).leave(friend)
	check("гость: после заезда ведут к яйцу", till(function() return not RunView.active and Hud.home() and shows(L.t("g_nest"), "Guide") end, 12), screenNow())
	data.Hatched += 1
	sync()
	tap("гость: пропустил обучение", till(function() return find(L.t("skip"), C.gui.Guide) end, 6), function() return data.Settings.g_done == true and not C.mod("Guide").active() end)
	check("гость: окна «Вдвоём» сразу нет", not till(function() return C.gui.Duo:FindFirstChild("Duo", true) end, 3), screenNow())
	data.Runs += 1
	sync()
	films("гость")
end

---------------------------------------------------------------------------
-- 14. Тела: два игрока бегают и катаются, друг приходит по кускам, теряет детали и гибнет. Мои позы не должны останавливаться.
-- Однажды тело, загруженное не целиком, гасило позы всех мест у всех.
---------------------------------------------------------------------------
local function bodies_()
	local Place, Lake = C.mod("Place"), C.mod("Lake")
	local root = player.Character.HumanoidRootPart
	data.Settings.g_done = true data.Intro = true
	sync()
	till(function() return Place.ready end, 20)
	local n, under = 0, C.mod("Place").pose
	C.mod("Place").pose = function(dt) n += 1 under(dt) end
	local friend = newPlayer("Friend", 102)
	friend.mute, friend.Parent = true, Players
	table.insert(here, friend)
	Players.PlayerAdded:Fire(friend)
	till(function() return P.get(friend) end, 10).Intro = true
	local LakeR = server.require(RS.Shared.Lake)
	root.Anchored = false
	local function go(name, sec, fn)
		local before, t = n, 0
		while t < sec do
			local dt = task.wait() t += dt
			fn(t, dt)
		end
		check("тела: " .. name .. ", позы идут", n - before > sec * 20, n - before)
	end
	local fr = friend.Character.HumanoidRootPart
	local function cam(at) if WS.CurrentCamera.CameraType ~= Enum.CameraType.Scriptable then WS.CurrentCamera.CFrame = CFrame.lookAt(at + Vector3.new(4, 8, 24), at) end end
	local base = Vector3.new(0, 4, 90)
	local r = Random.new(3)
	local vel = Vector3.zero
	go("бег обоих", 8, function(t, dt)
		if r:NextNumber() < 0.03 then vel = Vector3.new(r:NextNumber(-30, 30), r:NextNumber(-50, 50), r:NextNumber(-30, 30)) end
		for i, o in { root, fr } do
			local p = o.Position + vel * dt * (if i == 1 then 1 else -1)
			o.CFrame = CFrame.lookAlong(Vector3.new(math.clamp(p.X, -30, 30), math.clamp(p.Y, 2.9, 14), math.clamp(p.Z, 60, 120)), Vector3.new(vel.X, 0, vel.Z + 0.01))
			o.AssemblyLinearVelocity = vel * (if i == 1 then 1 else -1)
		end
		cam(base)
	end)
	local mid = LakeR.AT + Vector3.new(10, 3, -20)
	go("лёд обоих", 6, function(t, dt)
		if r:NextNumber() < 0.03 then vel = Vector3.new(r:NextNumber(-30, 30), 0, r:NextNumber(-30, 30)) end
		for i, o in { root, fr } do
			local p = o.Position + vel * dt * (if i == 1 then 1 else -1)
			o.CFrame = CFrame.lookAlong(Vector3.new(math.clamp(p.X, mid.X - 20, mid.X + 20), LakeR.AT.Y + LakeR.ICE + 3, math.clamp(p.Z, mid.Z - 20, mid.Z + 20)), Vector3.new(vel.X, 0, vel.Z + 0.01))
			o.AssemblyLinearVelocity = vel * (if i == 1 then 1 else -1)
		end
		cam(mid)
	end)
	fr.Anchored = true
	local function fresh()
		local char = Real:GetService("Players"):CreateHumanoidModelFromDescription(LOOK, Enum.HumanoidRigType.R15)
		char.Name = "Friend"
		return char
	end
	-- Друг появляется по кускам, как при загрузке с сервера
	local char = fresh()
	local kids = char:GetDescendants()
	for _, o in kids do if o:IsA("AnimationConstraint") then (o :: any).Attachment1 = nil end end
	friend.Character:Destroy() friend.Character = char char.Parent = WS
	char.HumanoidRootPart.Anchored = true char:PivotTo(CFrame.new(mid + Vector3.new(5, 0, 0)))
	go("друг без второго крепления", 3, function() cam(mid) end)
	for _, name in { "LeftHand", "UpperTorso", "LeftFoot", "LowerTorso", "Head", "HumanoidRootPart" } do
		local c = fresh()
		c[name]:Destroy()
		friend.Character:Destroy() friend.Character = c c.Parent = WS
		if c.PrimaryPart then c.PrimaryPart.Anchored = true end
		c:PivotTo(CFrame.new(mid + Vector3.new(5, 0, 0)))
		go("друг без " .. name, 2, function() cam(mid) end)
	end
	local c = fresh()
	friend.Character:Destroy() friend.Character = c c.Parent = WS c.HumanoidRootPart.Anchored = true c:PivotTo(CFrame.new(mid + Vector3.new(5, 0, 0)))
	go("друг целый", 2, function() cam(mid) end)
	c.LeftUpperArm:Destroy()
	go("друг потерял руку", 2, function() cam(mid) end)
	c.Humanoid.Health = 0
	go("друг погиб", 2, function() cam(mid) end)
	friend.Character = nil
	go("друга нет", 1, function() cam(mid) end)
	local one = Lake.all[player]
	check("тела: на льду своя поза, а не бег Roblox", one and one.w >= 1 and one.doll.name ~= nil and one.doll.name ~= "", one and one.doll.name)
end

---------------------------------------------------------------------------
-- 17. Обучение стройке: до конца, с уходом на каждом шаге, ещё раз по «?», у кого не показывается; бонус на экране
---------------------------------------------------------------------------
local function teach_()
	local Build, Things, Decor, Plots, Controls = C.mod("Build"), C.mod("YardDecor"), server.require(RS.Shared.Decor), server.require(RS.Shared.Plots), C.mod("Controls")
	local cam, plot, root = WS.CurrentCamera, player:GetAttribute("Plot"), player.Character.HumanoidRootPart
	data.Settings.g_done, data.Best = true, 700
	root.CFrame = Plots.yard(plot) * CFrame.new(3, 3, 30)
	local gui = C.gui.Build
	local function named(name) local o = gui:FindFirstChild(name, true) return if o and o.Visible then o else nil end
	local function open() return named("cross") ~= nil end
	local function stands() return Decor.unpack(data.Yard.L) end
	local function free() return cam.CameraType == Enum.CameraType.Custom and cam.FieldOfView == 70 and find(L.t("go"), C.gui.Camp) ~= nil and not open() end
	local function says(key, ...) return shows(L.t(key, ...), "Build") ~= nil end
	local function meter(kind) local m = named("Bonus_" .. kind) return m and m:FindFirstChildWhichIsA("TextLabel", true).Text end
	local function word(card) local g = named(card):FindFirstChild("Gives") local out = {} for _, o in g:GetDescendants() do if o:IsA("TextLabel") and o.Text ~= "" then table.insert(out, o.Text) end end return table.concat(out, " ") end
	-- Двор с нуля: list стоит, больше ничего не куплено.
	local function fresh(list, own, box, done, gift)
		till(function() return not open() end)
		local have = own or {}
		if not own then for _, t in list do have[t.id] = (have[t.id] or 0) + 1 end end
		data.Yard = { V = 1, L = Decor.pack(list), Own = have, Box = box or 0, Track = -1, Gift = gift or false }
		data.Settings.build_done = done
		sync()
		till(function() local y = Things.all[player] return y and Decor.pack(y.list) == data.Yard.L end, 6)
		task.wait(4.2) -- столько после стройки экран ещё верит себе, а не атрибуту
	end
	local function enter(wait)
		till(free, 4)
		local ok = tap("обучение: открыть стройку", till(function() local b = C.gui.Camp:FindFirstChild("Build", true) return b and b.Visible and find(L.t("build"), C.gui.Camp) end, 4), open)
		if wait ~= false then till(function() return cam.CameraType == Enum.CameraType.Scriptable and math.abs(cam.FieldOfView - 48) < 0.01 end, 3) end
		return ok
	end
	local function spot(t)
		local q = cam.CFrame:PointToObjectSpace((Plots.yard(plot) * Decor.at(t)).Position)
		local k = C.view.Y / 2 / math.tan(math.rad(cam.FieldOfView / 2)) / -q.Z
		return Vector2.new(C.view.X / 2 + q.X * k, C.view.Y / 2 - q.Y * k)
	end
	local function poke(p)
		local f = { UserInputType = Enum.UserInputType.Touch, KeyCode = Enum.KeyCode.Unknown, Position = Vector3.new(p.X, p.Y - 58, 0) }
		C.input.InputBegan:Fire(f, false) task.wait(0.05) C.input.InputEnded:Fire(f, false) task.wait(0.05)
	end
	local start = Decor.START[1]
	local n = #start
	local before = Decor.bonus(start)
	-- Шаги по одному: каждый делает то, что просят.
	local steps = {
		{ "bl_take", function() tap("обучение: взял вещь", named("box"), function() return #stands() == n + 1 end) end },
		{ "bl_move", function() local t = stands()[n + 1] poke(spot(Decor.near(stands(), { id = "box", cx = t.cx + 4, cz = t.cz + 2, r = t.r }, n + 1))) check("обучение: переставил", till(function() local q = stands()[n + 1] return q.cx ~= t.cx or q.cz ~= t.cz end), data.Yard.L) end },
		{ "bl_tick", function() tap("обучение: галочка", named("check"), function() return named("bin") == nil end) end },
		{ "bl_exit", function() tap("обучение: крест", named("cross"), function() return not open() end) end },
	}
	local plus = `{L.t("bonus_speed")} +3%`
	local function at(i) return says(steps[i][1], plus) end

	-- 1. До конца, без ящиков: первую вещь подарил сервер.
	fresh(start)
	check("обучение: до первого нажатия его нет", named("Lesson") == nil and gui:FindFirstChild("Lesson", true) == nil)
	enter()
	check("обучение: началось само", till(function() return at(1) end, 3), screenNow())
	check("обучение: вещь подарена", data.Yard.Own.box == 1 and data.Yard.Gift == true and data.Yard.Box == 0)
	check("обучение: рука тащит вещь", till(function() return named("Mitt") end))
	check("обучение: шаг сам не идёт дальше", (function() task.wait(3) return at(1) and #stands() == n end)())
	check("бонус: плашки двора", meter("speed") == `+{before.speed}%` and meter("coins") == `+{before.coins}%` and meter("luck") == `+{before.luck}%`, `{meter("speed")} {meter("coins")} {meter("luck")}`)
	check("бонус: на карточке", string.find(word("box"), "+3%", 1, true) ~= nil and string.find(word("box"), "+1", 1, true) ~= nil, word("box"))
	steps[1][2]()
	check("обучение: шаг «поставь на клетку»", till(function() return at(2) end), screenNow())
	check("бонус: число летит от вещи", till(function() return gui:FindFirstChild("Plus", true) end))
	check("бонус: число прибавилось", till(function() return meter("speed") == `+{before.speed + 3}%` end, 4), meter("speed"))
	check("бонус: сервер насчитал столько же", P.yard(data).speed == before.speed + 3)
	check("бонус: следующая такая на карточке уже меньше", word("box") == "+1%", word("box"))
	steps[2][2]()
	check("обучение: шаг «галочка»", till(function() return at(3) end), screenNow())
	check("бонус: перенос числа не сменил", (function() task.wait(0.8) return meter("speed") == `+{before.speed + 3}%` end)(), meter("speed"))
	steps[3][2]()
	check("обучение: шаг «закрой»", till(function() return at(4) end), screenNow())
	steps[4][2]()
	check("обучение: последние слова в лагере", till(function() return shows(L.t("bl_end", plus), "Pops") end, 3), screenNow())
	check("обучение: сервер запомнил", till(function() return data.Settings.build_done == true end, 4))
	-- 2. Второй раз не показывается, но есть «?».
	enter()
	check("обучение: второй раз молчит", (function() task.wait(1.6) return named("Lesson") == nil and named("Mitt") == nil end)(), screenNow())
	tap("обучение: ещё раз по вопросу", named("Learn"), function() return says("bl_tap") end)
	poke(spot(stands()[1]))
	check("обучение: ставить нечего, учит на том, что стоит", till(function() return says("bl_move") end), screenNow())
	tap("обучение: галочка по вопросу", named("check"), function() return says("bl_exit") end)
	tap("обучение: пропустить", named("Skip"), function() return named("Lesson") == nil and named("Skip") == nil and named("Mitt") == nil end)
	data.Yard.Box = 3 sync()
	tap("обучение: крест после пропуска", named("cross"), function() return not open() end)
	enter()
	tap("обучение: вопрос с ящиками", named("Learn"), function() return says("bl_take") end)
	-- Убранная вещь уносит бонус, число падает.
	poke(spot(stands()[n + 1]))
	tap("бонус: убрать вещь", named("bin"), function() return #stands() == n end)
	check("бонус: число ушло", till(function() return meter("speed") == `+{before.speed}%` end, 3) and P.yard(data).speed == before.speed, meter("speed"))
	tap("бонус: назад вернул вещь", named("back"), function() return #stands() == n + 1 end)
	check("бонус: и число вернулось", till(function() return meter("speed") == `+{before.speed + 3}%` end, 3), meter("speed"))
	tap("обучение: выход посреди повтора", named("cross"), function() return not open() end)

	-- 3. Пропустил сразу: двор цел, больше не покажется, подарок остался на полке.
	fresh(start)
	enter()
	till(function() return at(1) end, 3)
	tap("обучение: пропустить сразу", named("Skip"), function() return named("Lesson") == nil and named("Mitt") == nil end)
	check("обучение: пропуск запомнен, двор цел", till(function() return data.Settings.build_done == true end, 4) and #stands() == n and data.Yard.Own.box == 1)
	tap("обучение: крест", named("cross"), function() return not open() end)

	-- 4. Уход на каждом шаге и разными дорогами. Не поставил ничего: покажется снова; поставил: уже нет.
	local real = player.Character
	local ways = {
		{ "крест", function() Build.close() end },
		{ "приглашение", function() C.mod("CampView").leave() for _, quit in C.mod("CampView").places do quit() end end },
		{ "смерть", function() player.Character = nil till(function() return not open() end) player.Character = real end },
		{ "поворот экрана", function() C.view = Vector2.new(720, 1280) till(function() return not open() end) C.view = Vector2.new(1280, 720) C.mod("Ui").fit() end },
	}
	for i = 1, 4 do
		local way = ways[i]
		fresh(start)
		enter()
		till(function() return at(1) end, 3)
		for k = 1, i - 1 do steps[k][2]() till(function() return at(k + 1) end) end
		check(`обучение: дошёл до шага {i}`, at(i), screenNow())
		way[2]()
		check(`обучение: ушёл на шаге {i} ({way[1]}), экран чист`, till(free, 4) and gui:FindFirstChild("Lesson", true) == nil and gui:FindFirstChild("Mitt", true) == nil, screenNow())
		task.wait(4.2)
		enter()
		task.wait(1.4)
		check(`обучение: после шага {i} {if i == 1 then "покажется снова" else "не покажется"}`, (named("Lesson") ~= nil) == (i == 1), screenNow())
		check(`обучение: после шага {i} подарок один`, data.Yard.Own.box == 1, tostring(data.Yard.Own.box))
		Build.quit()
	end
	-- Ушёл до ответа сервера о подарке.
	fresh(start)
	enter(false) task.wait(0.65) Build.quit() task.wait(1)
	enter()
	check("обучение: ушёл, не дождавшись подарка: всё равно начнётся", till(function() return at(1) end, 4) and data.Yard.Own.box == 1, screenNow())
	-- Заезд посреди шага.
	steps[1][2]()
	Build.quit()

	-- 5. У кого само не показывается.
	local mine = table.clone(start) table.insert(mine, Decor.near(mine, { id = "nest", cx = 8, cz = 14, r = 0 }))
	fresh(mine) enter() task.wait(1.6)
	check("обучение: старому строителю не показывается", named("Lesson") == nil and data.Yard.Gift == false and named("Learn") ~= nil, screenNow())
	Build.quit()
	-- Правило одинаковых: словами один раз, плашки при этом видны.
	fresh(mine, nil, 9) enter()
	tap("бонус: первая", named("box"), function() return #stands() == #mine + 1 end)
	tap("бонус: ещё такая", named("two"), function() return #stands() == #mine + 2 end)
	check("бонус: вторая даёт половину, сказано словами", till(function() return says("build_half") end) and shows(meter("speed"), "Build") ~= nil, screenNow())
	check("бонус: слова уходят сами", till(function() return not says("build_half") end, 5), screenNow())
	tap("бонус: третья", named("two"), function() return #stands() == #mine + 3 end)
	check("бонус: второй раз не повторяет", (function() task.wait(0.8) return not says("build_half") end)(), screenNow())
	Build.quit()
	fresh({}, { box = 0, fire = 1 }) enter() task.wait(1.6)
	check("обучение: кто всё убрал, тому тоже", named("Lesson") == nil and data.Yard.Gift == false, screenNow())
	Build.quit()
	-- С ящиками подарок не нужен: учит на первой, что по карману.
	fresh(start, nil, 5) enter()
	check("обучение: с ящиками своё покупает", till(function() return at(1) end, 3) and data.Yard.Gift == false and data.Yard.Own.box == nil, screenNow())
	Build.quit()
	-- Без единого зверя в запасе и в упряжке.
	do
		local home, crew = player:GetAttribute("Home"), player:GetAttribute("Team")
		fresh(start)
		player:SetAttribute("Home", "") player:SetAttribute("Team", "")
		enter()
		check("обучение: без зверей работает", till(function() return at(1) end, 3), screenNow())
		steps[1][2]() check("обучение: без зверей идёт дальше", till(function() return at(2) end), screenNow())
		Build.close()
		till(free, 3)
		player:SetAttribute("Home", home) player:SetAttribute("Team", crew)
	end
	-- 6. Геймпад: рамка сразу на вещи, дальше кнопками.
	do
		local device = Controls.device
		Controls.device = function() return "pad" end
		fresh(start) enter()
		check("обучение: геймпад начал", till(function() return at(1) and named("Mitt") end, 3), screenNow())
		-- Рамку Roblox на карточке здесь не проверить: в облаке SelectedObject всегда пуст.
		steps[1][2]()
		till(function() return at(2) end)
		local t = stands()[n + 1]
		key(Enum.KeyCode.DPadRight)
		check("обучение: геймпад сдвинул, шаг дальше", till(function() return at(3) end) and (stands()[n + 1].cz ~= t.cz or stands()[n + 1].cx ~= t.cx), screenNow())
		key(Enum.KeyCode.ButtonA)
		check("обучение: геймпад поставил", till(function() return at(4) end), screenNow())
		key(Enum.KeyCode.ButtonB)
		check("обучение: геймпад закрыл", till(free, 3), screenNow())
		Controls.device = device
	end
end

---------------------------------------------------------------------------
-- 12в. Путь новичка с третьего шага нажатиями, без подсказок сервера. cases: что может пойти не так.
---------------------------------------------------------------------------
local function path_(cases)
	local Plots, Decor = server.require(RS.Shared.Plots), server.require(RS.Shared.Decor)
	local Mount, Yard, Guide
	local root, hum
	local function body()
		Mount, Yard, Guide = C.mod("Mount"), C.mod("Yard"), C.mod("Guide")
		root = player.Character.HumanoidRootPart
		hum = player.Character:FindFirstChildOfClass("Humanoid")
		Mount.ground = function() return 0.45 end
		Mount.input = function() return Vector3.zero end
		Mount.move = function(_, x, z, yaw) root.CFrame = CFrame.new(root.Position + Vector3.new(x, 0, z) / 60) * CFrame.Angles(0, yaw, 0) end
	end
	body()
	local yard = Plots.yard(player:GetAttribute("Plot"))
	local function stand(x, z)
		local at = (yard * CFrame.new(x, 3.5, z)).Position
		root.Anchored = true
		root.CFrame = CFrame.new(at) * yard.Rotation * CFrame.Angles(0, math.pi, 0)
		root.Anchored = false
		if WS.CurrentCamera.CameraType ~= Enum.CameraType.Scriptable then WS.CurrentCamera.CFrame = CFrame.lookAt((yard * CFrame.new(x, 12, z - 14)).Position, at) end
	end
	local function card(id) return shows(L.t(id), "Guide") ~= nil end
	local function step(name, id, limit) return check(name, till(function() return card(id) end, limit or 12), `{hidden[L.t(id)]} {screenNow()}`) end
	local function big(word) -- большая кнопка у зверя с этими словами
		local layer = C.gui:FindFirstChild("YardAsk")
		local o = layer and layer:FindFirstChild("PetHim", true)
		if not o or not o.Visible or not layer:FindFirstChildWhichIsA("Frame").Visible or not shows(L.t(word), "YardAsk") then return nil end
		for _, b in { o, table.unpack(o:GetDescendants()) } do if C.made[b] then return b end end
		return nil
	end
	local function on() return player:GetAttribute("Mount") ~= nil end
	local function phase() local one = Mount.all[player] return one and one.phase end
	local began = os.clock()
	local function lap(name) table.insert(log, string.format("время %s: %.1f", name, os.clock() - began)) began = os.clock() end
	-- Новичок после первых двух шагов. Чего в set нет, то как в начале.
	local function reset(list, set)
		data.Pets, data.Team, data.Did = {}, {}, { crate = 1 }
		for _, s in list do table.insert(data.Team, pet(s)) end
		data.Hatched, data.Runs, data.Nests, data.Rebirths = 1, 2, {}, 0
		data.Yard = { V = 1, L = Decor.pack(Decor.START[1]), Own = {}, Box = 1, Track = -1, Gift = true }
		for _, t in Decor.START[1] do data.Yard.Own[t.id] = (data.Yard.Own[t.id] or 0) + 1 end
		data.Settings.g_done, data.Settings.duo, data.Settings.build_done, data.Settings.l_drill = nil, nil, nil, nil
		for k, v in set or {} do data[k] = v end
		sync()
	end
	local function again(name) -- вышел и вошёл
		leave()
		client("Newbie", 101, {})
		check(name .. ": вошёл в лагерь", till(function() return C.gui:FindFirstChild("Camp") and find(L.t("go"), C.gui.Camp) end, 20))
		body()
		yard = Plots.yard(player:GetAttribute("Plot"))
	end
	local function petted(name)
		stand(3, 15)
		tap(name .. ": погладить", till(function() stand(3, 15) return big("yard_pet") end, 25), function() return Yard.busy() end, 4)
		check(name .. ": в сцене кнопок лагеря нет", till(function() return Yard.busy() and not find(L.t("go"), C.gui.Camp) end, 2), screenNow())
		check(name .. ": отмечено", till(function() return (data.Did.pet or 0) > 0 end, 12), screenNow())
	end
	local function sit(name)
		tap(name .. ": верхом", till(function() return big("mount_on") end, 16), on, 4)
		check(name .. ": в седле", till(function() return phase() == "ride" end, 9), phase())
	end
	local goal = Plots.yard(player:GetAttribute("Plot")) * server.require(RS.Shared.Yard).CRATE
	local function drive(name)
		Mount.input = function() local way = (yard * server.require(RS.Shared.Yard).CRATE - root.Position) * Vector3.new(1, 0, 1) return if phase() == "ride" and way.Magnitude > 12 then way.Unit else Vector3.zero end
		check(name .. ": у ящика слез сам", till(function() return not on() end, 15), phase())
		Mount.input = function() return Vector3.zero end
		check(name .. ": на земле", till(function() return Mount.all[player] == nil end, 6), phase())
	end
	local function edge(y) local f = C.gui.Guide:FindFirstChild("GuideCard", true) return f and f.Visible and f.Position.Y.Scale == y end
	local function sign() -- надпись над своим яйцом
		for _, f in WS:GetDescendants() do
			if f.Name == "Nests" then local g = f:FindFirstChildWhichIsA("BillboardGui", true) if g then return g end end
		end
		return nil
	end
	if not cases then
		reset({ "frost_jerboa", "snow_markhor" }, { Nests = { { egg = "egg_snow", at = os.time() + 3000 } } })
		stand(0, -14)
		step("путь: погладь", "g_pet")
		check("путь: издалека не зовёт", not till(function() return big("yard_pet") end, 2))
		lap("до двора")
		petted("путь")
		lap("погладил")
		step("путь: верхом", "g_mount")
		sit("путь")
		check("путь: в седле карточка наверху", till(function() return edge(0) end, 2))
		drive("путь")
		check("путь: слез, карточка снова внизу", till(function() return edge(1) end, 3))
		lap("верхом")
		local gap = ((root.Position - yard * server.require(RS.Shared.Yard).CRATE) * Vector3.new(1, 0, 1)).Magnitude
		check("путь: стоит в шаге от саней", gap > 5 and gap < 22, gap)
		step("путь: строить", "g_build")
		again("путь: на ящике")
		check("путь: ящик ждёт", player:GetAttribute("Crate") == true)
		step("путь: строить после входа", "g_build", 16)
		stand(4, 50)
		lap("вошёл снова")
		local gui = C.gui.Build
		local function named(name) local o = gui:FindFirstChild(name, true) return if o and o.Visible then o else nil end
		tap("путь: открыть стройку", till(function() local b = C.gui.Camp:FindFirstChild("Build", true) return b and b.Visible and find(L.t("build"), C.gui.Camp) end, 4), function() return named("cross") ~= nil end)
		till(function() return shows(L.t("bl_take"), "Build") end, 5)
		check("путь: в стройке надписи над яйцом нет", till(function() local g = sign() return g and not g.Enabled end, 2), sign())
		tap("путь: взять вещь", till(function() return named("box") end, 4), function() return data.Did.put ~= nil end, 4)
		local t = till(function() return named("check") end, 4)
		if t then tap("путь: галочка", t, function() return named("bin") == nil end) end
		tap("путь: закрыть стройку", named("cross"), function() return named("cross") == nil end)
		check("путь: надпись над яйцом вернулась", till(function() local g = sign() return g and g.Enabled end, 2), sign())
		step("путь: откуда ящики", "g_crates")
		step("путь: прокачка", "g_up")
		lap("стройка")
		return
	end
	if cases == "up" then
		reset({}, { Did = {}, Runs = 1, Hatched = 0, Nests = { { egg = "egg_snow", at = os.time() - 5 } } })
		again("путь: на яйце")
		step("путь: яйцо после входа", "g_nest", 16)
		reset({ "frost_jerboa" }, { Did = {}, Runs = 1 })
		again("путь: на заезде")
		step("путь: заезд после входа", "g_ride", 16)
		reset({ "frost_jerboa", "snow_markhor" }, { Did = { crate = 1, pet = 1, ride = 1, put = 1 } })
		again("путь: на прокачке")
		step("путь: прокачка после входа", "g_up", 16)
		lap("вошёл снова")
		Currency.Set(player, "Coins", 0, "test") data.Did.aid = nil sync()
		Hud.toast("плашка из лагеря")
		check("путь: плашка видна", shows("плашка из лагеря", "Pops") ~= nil)
		tap("путь: открыть прокачку", Hud.sign("m_up"), function() return title() == L.t("upgrades") end)
		check("путь: окно убрало плашку", shows("плашка из лагеря", "Pops") == nil)
		check("путь: доплата", till(function() return Currency.Get(player, "Coins") >= 60 end, 4), Currency.Get(player, "Coins"))
		tap("путь: купить", till(function() return Hud.leadButton end, 3), function() return (data.Did.up or 0) > 0 end, 4)
		check("путь: окно закрылось само", till(function() return title() == nil end, 8), title())
		step("путь: тренировка", "g_drill")
		again("путь: на тренировке")
		step("путь: тренировка после входа", "g_drill", 16)
		lap("прокачка")
		for _, side in { C, server } do side.require(RS.Shared.Drill).TIME = 8 end
		task.spawn(Hud.train_, data.Team[1]) -- возвращается только после итога
		check("путь: тренировка идёт", till(function() return C.gui:FindFirstChild("Drill") end, 8))
		local done = till(function() task.wait(0.34) key(Enum.KeyCode.Space) return find(L.t("camp"), C.gui.Drill) end, 40)
		check("путь: итог, дорога одна", done ~= nil and find(L.t("drill_next"), C.gui.Drill) == nil, screenNow())
		task.wait(1.2)
		tap("путь: из тренировки", done, function() return not Hud.training end, 4)
		lap("тренировка")
		films("путь пройден")
		check("путь: обучение закрыто", data.Settings.g_done == true and not Guide.active())
		return
	end
	-- Зайчика продали, осталась та, на ком не ездят: шаг кончается поглаживанием.
	local kinds = {} -- ездят на всех: один закрыт на время проверки
	for i, load in { server.require, C.require } do kinds[i] = load(RS.Shared.Mounts).KIND end
	local file = kinds[1].leaf_pangolin
	for _, k in kinds do k.leaf_pangolin = nil end
	reset({ "leaf_pangolin" })
	petted("без езды")
	step("без езды: сразу стройка", "g_build")
	for _, k in kinds do k.leaf_pangolin = file end
	-- Пропуск верхом: езда не обрывается, слезает сам.
	reset({ "frost_jerboa" }) again("пропуск верхом")
	petted("пропуск верхом")
	sit("пропуск верхом")
	tap("пропуск верхом: пропустить", find(L.t("skip"), C.gui.Guide), function() return data.Settings.g_done == true and not Guide.active() end, 4)
	check("пропуск верхом: всё ещё в седле", on() and phase() == "ride", phase())
	tap("пропуск верхом: слезть", till(function() for _, o in C.gui.YardAsk:GetDescendants() do if C.made[o] and o.Visible and (o.Name == "ride" or o.Parent.Name == "ride") and o:FindFirstAncestorWhichIsA("Frame").Visible then return o end end return nil end, 6), function() return not on() end, 4)
	check("пропуск верхом: окна сразу нет", not till(function() return C.gui.Duo:FindFirstChild("Duo", true) end, 2), screenNow())
	check("пропуск верхом: ящик остался", player:GetAttribute("Crate") == true)
	-- Персонаж погиб верхом.
	reset({ "frost_jerboa" }) again("погиб верхом")
	petted("погиб верхом")
	sit("погиб верхом")
	local real = player.Character
	player.Character = nil
	check("погиб верхом: зверя под ним нет", till(function() return Mount.all[player] == nil and not on() end, 5), phase())
	player.Character = real
	step("погиб верхом: дальше стройка", "g_build")
	-- Ещё раз: двор полон, ящиков нет, зверь устал.
	data.Yard.Box, data.Did = 0, { pet = 3, ride = 2, put = 4, up = 2, drill = 1, crate = 1, aid = 1 }
	data.Settings.g_done, data.Settings.duo, data.Settings.build_done = true, true, true
	for _, p in data.Pets do p.t = P.window() end
	again("ещё раз")
	Guide.again()
	step("ещё раз: яиц нет, сразу заезд", "g_ride")
	data.Runs += 1 sync()
	petted("ещё раз")
	step("ещё раз: верхом без ящика", "g_mount2")
	data.Did.ride += 1 sync()
	step("ещё раз: стройка", "g_build")
	data.Did.put += 1 sync()
	step("ещё раз: прокачка", "g_up")
	for _, p in data.Pets do p.t = P.window() end
	data.Did.up += 1 sync()
	check("ещё раз: зверь устал, тренировки нет, конец", till(function() return not Guide.active() end, 12), screenNow())
end

---------------------------------------------------------------------------
-- 13. Есть ли в коде кнопка, которую проверка не видела или не нажала
---------------------------------------------------------------------------
local places, pressed, count = {}, {}, 0
local function tally()
	count = math.max(count, C.count)
	for full, line in C.places do
		places[line] = places[line] or {}
		places[line][full] = places[line][full] or C.pressed[full] == true
	end
end
---------------------------------------------------------------------------
local ok, err = xpcall(function()
	client("Newbie", 101, {})
	if HALF == 12 then
		guest()
	else
		data.Settings.duo = true -- окно «Вдвоём» проверяют guide и guest, остальным оно не мешает
		first()
	end
	if HALF == 3 then
		snow()
		duel()
		drill()
	elseif HALF == 20 then -- вместе с третьей частью не влезает в пять минут облака
		data.Settings.g_done = true
		sync()
		admin()
	elseif HALF == 4 or HALF == 6 or HALF == 7 then
		pair()
	elseif HALF == 8 then
		yard()
	elseif HALF == 9 then
		places_()
	elseif HALF == 10 then
		spots_()
	elseif HALF == 11 then
		mates_()
	elseif HALF == 12 then
		tally()
	elseif HALF == 13 then
		bluff_()
	elseif HALF == 14 then
		bodies_()
	elseif HALF == 5 then
		data.Settings.g_done, data.Settings.duo = true, true -- обучение пройдено: без этого кнопка зелий спрятана, а окно «Вдвоём» выходит первым
		sync()
		shop()
		slow()
		tally()
		phone()
	elseif HALF == 1 then
		guide()
		camp()
		nests()
		workshop()
		garage()
		rebirth()
		trail()
		today()
		settings()
	elseif HALF == 16 then
		build_()
	elseif HALF == 17 then
		teach_()
	elseif HALF == 18 then
		data.Settings.g_done = true
		sync()
		dome_()
	elseif HALF == 19 then
		data.Settings.g_done = true
		sync()
		late_()
	elseif HALF == 21 then
		mount_()
	elseif HALF == 22 then
		path_()
	elseif HALF == 23 then
		path_(true)
	elseif HALF == 24 then
		path_("up")
	elseif HALF == 15 then
		data.Settings.g_done = true
		sync()
		pets()
		offer()
	else
		data.Settings.g_done = true -- в обучении дорога с итогового листа одна
		sync()
		runs()
	end
	tally()
end, function(e) return `{e} @ {string.gsub(debug.traceback(), "%s+", " ")}` end)
check("сценарий дошёл до конца", ok, err)

-- Нажатые кнопки складывает buttons.sh: половина знает только о своих.
for line, all in places do
	for full, done in all do
		table.insert(log, `кнопка {if done then 1 else 0} {line} {full}`)
	end
end
return table.concat(log, "\n") .. `\nвсего {count}\nошибок {fails}`
