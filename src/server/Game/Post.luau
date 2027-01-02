--!strict
-- Событие «Сияющее яйцо»: отметки за поездки с друзьями, сто номеров на все серверы и вручение. Правила в shared/Post, описание в docs/event.md.
-- Номер сначала записывается за игроком в общем списке, потом яйцо кладётся в сумку вместе с отметкой Got в том же сохранении.
-- Сбой между ними не страшен: повтор отдаёт тот же номер.
local DataStoreService = game:GetService("DataStoreService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local ServerScriptService = game:GetService("ServerScriptService")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Rules = require(Shared.Post)
local Zones = require(Shared.Zones)
local LF = ServerScriptService:WaitForChild("LihFolk")
local Net = require(ReplicatedStorage:WaitForChild("LihFolk").Net)
local Inventory = require(LF.Inventory)
local P = require(script.Parent.Profile)
local Push = require(script.Parent.Push)
local Pairs = require(script.Parent.Pairs)
local Tows = require(script.Parent.Tows)
local Duels = require(script.Parent.Duels)
local Pets = require(script.Parent.Pets)
local Places = require(script.Parent.Places)
local Stats = require(script.Parent.Stats)

local function today(): number
	return os.time() // 86400
end
type Book = { N: number, O: { [string]: number } } -- сколько отдано и кому какой номер
local LIVE = RunService:IsRunning() and not RunService:IsStudio()

local function shelf(): DataStore
	return DataStoreService:GetDataStore("Post_1")
end
local Post = {
	on = Rules.ON,
	-- Проверки подставляют свою память и свои часы.
	read = function(): (boolean, any)
		return pcall(function(): any
			return (shelf():GetAsync("all"))
		end)
	end,
	write = function(change: (any) -> any): boolean
		return (pcall(function()
			shelf():UpdateAsync("all", change :: any)
		end))
	end,
	now = os.time,
	age = function(player: Player): number
		return player.AccountAge
	end,
	near = function(player: Player): boolean
		return Places.near(player, Rules.SPOT.Position, Rules.NEAR)
	end,
}

local book: Book? = nil -- последнее, что известно об общем списке
local asking: { [Player]: boolean } = setmetatable({}, { __mode = "k" }) :: any

-- Испорченный список это ошибка, а не пустой: с пустого раздали бы вторую сотню.
local function parse(value: any): Book
	if value == nil then
		return { N = 0, O = {} }
	end
	assert(type(value) == "table" and type(value.N) == "number" and type(value.O) == "table", "список яиц испорчен")
	local n, own = value.N, {}
	for id, number in value.O do
		assert(type(id) == "string" and type(number) == "number", "номер яйца испорчен")
		own[id] = number
		n = math.max(n, number)
	end
	return { N = n, O = own }
end

local function show()
	Workspace:SetAttribute("PostLeft", if book then math.max(0, Rules.EGGS - book.N) else nil)
end
local function key(player: Player): string
	return tostring(Duels.id(player))
end

function Post.pull(): boolean
	local ok, value: any = Post.read()
	if ok then
		ok, value = pcall(parse, value)
	end
	if ok and (not book or value.N >= book.N) then -- чтение отстаёт на несколько секунд: число назад не прыгает
		book = value
		show()
	end
	return ok
end

-- Номер игрока: прежний, если уже записан, новый, пока есть, 0, когда кончились. nil: хранилище не ответило, спросить ещё раз.
function Post.reserve(id: string): number?
	local got: number? = nil
	local seen: Book? = nil
	local ok = Post.write(function(was: any): any
		got, seen = nil, nil
		local all = parse(was)
		seen = all
		if all.O[id] then
			got = all.O[id]
			return nil
		elseif all.N >= Rules.EGGS then
			got = 0
			return nil
		end
		all.N += 1
		all.O[id] = all.N
		got = all.N
		return all
	end)
	if not ok then
		return nil
	end
	if seen then
		book = seen
		show()
	end
	return got
end

-- Собрал пять по три: номер бронируется сразу, где бы игрок ни был. Дойти до моржа можно потом.
local function book_(player: Player)
	local data = P.get(player)
	if not data or player:GetAttribute("Trial") or data.Post.Got ~= 0 or data.Post.No ~= 0 or asking[player] or not Rules.full(data.Post.F) then
		return
	end
	asking[player] = true
	local no = Post.reserve(key(player))
	asking[player] = nil
	local now = P.get(player) -- пока ждали, игрок мог выйти: номер останется за ним в общем списке
	if no and now and now.Post.Got == 0 then
		now.Post.No = if no == 0 then -1 else no
		P.changed(player)
	end
end

---------------------------------------------------------------------------
-- Отметки
---------------------------------------------------------------------------
local function mark(player: Player, other: Player, far: number, secs: number)
	local data = P.get(player)
	if not data or data.Post.Got ~= 0 or Rules.full(data.Post.F) then
		return
	end
	local id, now = key(other), Post.now()
	local why = Rules.why(far, secs, Post.age(other), data.Post.F[id], now)
	if why then
		if why ~= "full" then
			Push("Post.Mark"):Fire(player, { id = Duels.id(other), name = other.DisplayName, why = why })
		end
		return
	end
	local n = Rules.add(data.Post.F, id, now)
	local full = Rules.full(data.Post.F)
	P.changed(player)
	Push("Post.Mark"):Fire(player, { id = Duels.id(other), name = other.DisplayName, n = n, full = full })
	Stats.event(player, "Post ride")
	if full then
		Stats.event(player, "Post done")
		task.spawn(book_, player)
	end
end

function Post.rode(driver: Player, guest: Player, far: number, secs: number)
	if Post.on and P.friends(driver, guest) then
		mark(driver, guest, far, secs)
		mark(guest, driver, far, secs)
	end
end

---------------------------------------------------------------------------
-- Вручение
---------------------------------------------------------------------------
function Post.take(player: Player): (string?, any)
	local data = P.get(player)
	if not Post.on or not data then
		return "NotReady", nil
	elseif data.Post.Got ~= 0 then
		return "Taken", nil
	elseif not Rules.full(data.Post.F) then
		return "NotYet", nil
	elseif not Post.near(player) then
		return "Far", nil
	end
	for _, b in Places.busy do -- морж отдаёт по одному яйцу: сцену видят все
		if b.place == "post" then
			return "Busy", nil
		end
	end
	if data.Post.No == 0 then
		book_(player)
	end
	local data = P.get(player) -- пока ждали ответа, игрок мог выйти, а второе нажатие забрать яйцо
	if not data or data.Post.No == 0 then
		return "Later", nil
	elseif data.Post.Got ~= 0 then
		return "Taken", nil
	end
	local no = data.Post.No
	local egg = if no > 0 then Rules.EGG else Rules.late(data.Best)
	-- Дальше без ожиданий: яйцо и отметка о нём попадают в одно сохранение.
	if not Inventory.Add(player, egg, 1, { force = true }) then
		return "Later", nil
	end
	data.Post.Got = if no > 0 then 1 else 2
	Stats.event(player, if no > 0 then "Post egg" else "Post late egg")
	Pets.fillNests(player) -- сам зовёт P.changed
	Places.set(player, "post", "take", math.max(no, 0), Zones.indexAt(data.Best), Rules.SCENE, true)
	return nil, { egg = egg, no = if no > 0 then no else nil }
end

-- Что видит игрок: места друзей, готово ли яйцо и какой номер. way: окно «Ивент начался» сегодня ещё не выходило, seen: выходило хоть раз.
function Post.view(data: any): any
	return if Post.on then { list = Rules.top(data.Post.F), no = data.Post.No, got = data.Post.Got, full = Rules.full(data.Post.F), way = data.Post.Day ~= today(), seen = data.Post.Day >= 0 } else nil
end

-- Кому хранилище не ответило, тех спрашиваем снова.
function Post.tick()
	for _, player in Players:GetPlayers() do
		task.spawn(book_, player)
	end
end

function Post.Init()
	Push("Post.Mark")
	if not Post.on then
		return
	end
	Workspace:SetAttribute("Post", true)
	P.post = Post.view
	Places.add("post", { use = function() end }) -- занять самому нельзя, место даёт Post.take
	local was = Pairs.rode
	Pairs.rode = function(driver: Player, guest: Player, far: number, secs: number)
		if was then
			was(driver, guest, far, secs)
		end
		Post.rode(driver, guest, far, secs)
	end
	Tows.rode = Post.rode -- третий на ватрушке тоже ехал с каюром
	Net.Handle("Post.Take", {
		rate = { burst = 3, perSecond = 0.5 },
		args = {},
		handler = function(player: Player)
			local code, data = Post.take(player)
			return if code then Net.fail(code) else Net.ok(data)
		end,
	})
	-- Окно «Ивент начался» сегодня уже вышло.
	Net.Handle("Post.Way", {
		rate = { burst = 3, perSecond = 0.5 },
		args = {},
		handler = function(player: Player)
			local data = P.get(player)
			if not data then
				return Net.fail("NotReady")
			end
			data.Post.Day = today()
			return Net.ok()
		end,
	})
	if not LIVE then
		return
	end
	task.spawn(function()
		while true do
			Post.pull()
			local all: Book? = book
			task.wait(if all and all.N >= Rules.EGGS then Rules.DONE else Rules.PULL)
		end
	end)
	task.spawn(function()
		while true do
			task.wait(15)
			Post.tick()
		end
	end)
end

return Post
