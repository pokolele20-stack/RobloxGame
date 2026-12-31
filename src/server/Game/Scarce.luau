--!strict
-- Товары, у которых первая цена не для всех (count и late в shared/Products). Счёт один на все серверы.
-- Место бронируется, когда сервер открывает окно покупки: двадцать первый по старой цене окна не увидит. Дальше набор продаёт товар late.
-- Уже оплаченное выдаётся всегда: Receipts о счёте не спрашивает, здесь покупка только записывается.
local DataStoreService = game:GetService("DataStoreService")
local MarketplaceService = game:GetService("MarketplaceService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local ServerScriptService = game:GetService("ServerScriptService")
local Workspace = game:GetService("Workspace")

local Products = require(ReplicatedStorage:WaitForChild("Shared").Products)
local LF = ServerScriptService:WaitForChild("LihFolk")
local PlayerData = require(LF.PlayerData)
local Receipts = require(LF.Receipts)

local HOLD, PAID = 15 * 60, 24 * 3600 -- сколько ждёт место у открытого окна и сколько после «заплатил», пока идёт чек
local PULL = 60
local LIVE = RunService:IsRunning() and not RunService:IsStudio()

type Book = { O: { [string]: number }, H: { [string]: number } } -- кто купил и когда, за кем место и до какой секунды
local memory: { [string]: any } = {} -- вне живого сервера в общий счёт не пишем
local function shelf(): DataStore
	return DataStoreService:GetDataStore("Scarce_1")
end

local Scarce = {
	-- Проверки подставляют свою память и свои часы.
	read = function(key: string): (boolean, any)
		return pcall(function(): any
			return if LIVE then (shelf():GetAsync(key)) else memory[key]
		end)
	end,
	write = function(key: string, change: (any) -> any): boolean
		return (pcall(function()
			if LIVE then
				shelf():UpdateAsync(key, change :: any)
			else
				memory[key] = change(memory[key]) or memory[key]
			end
		end))
	end,
	now = os.time,
	waits = { 0, 2, 5, 15, 30, 60, 120 },
}

-- Испорченный счёт это ошибка, а не пустой: с пустого продали бы вторые двадцать.
local function parse(value: any): Book
	if value == nil then
		return { O = {}, H = {} }
	end
	assert(type(value) == "table" and type(value.O) == "table" and type(value.H) == "table", "счёт товара испорчен")
	return value
end
local function size(t: { [string]: number }): number
	local n = 0
	for _ in t do
		n += 1
	end
	return n
end
local function show(key: string, all: Book)
	Workspace:SetAttribute("Left" .. key, math.max(0, (Products.products[key] :: any).count - size(all.O)))
end

-- Можно ли открыть окно покупки по первой цене. Без ответа хранилища не продаём.
function Scarce.hold(key: string, id: string): (boolean, string?)
	local count, now = (Products.products[key] :: any).count, Scarce.now()
	local why: string? = nil
	local seen: Book? = nil
	local ok = Scarce.write(key, function(was: any): any
		why, seen = nil, nil
		local all = parse(was)
		for who, till in all.H do
			if till <= now or all.O[who] then
				all.H[who] = nil
			end
		end
		seen = all
		if all.O[id] then
			return nil
		end
		local others = size(all.H) - (if all.H[id] then 1 else 0)
		if size(all.O) >= count then
			why = "SoldOut"
			return nil
		elseif size(all.O) + others >= count then
			why = "Held"
			return nil
		end
		all.H[id] = math.max(all.H[id] or 0, now + HOLD)
		return all
	end)
	if not ok or not seen then
		return false, "NetworkError"
	end
	show(key, seen :: Book)
	return why == nil, why
end

-- Окно закрылось: отказался, место свободно; заплатил, место ждёт чека.
function Scarce.closed(key: string, id: string, paid: boolean)
	Scarce.write(key, function(was: any): any
		local all = parse(was)
		if all.O[id] or not all.H[id] then
			return nil
		end
		all.H[id] = if paid then Scarce.now() + PAID else nil
		return all
	end)
end

-- Покупка состоялась и сохранена. Хранилище не ответило: повторяем, а потом запишем при входе.
function Scarce.sold(key: string, id: string)
	for _, pause in Scarce.waits do
		task.wait(pause)
		local seen: Book? = nil
		local ok = Scarce.write(key, function(was: any): any
			local all = parse(was)
			seen = all
			if all.O[id] then
				return nil
			end
			all.O[id], all.H[id] = Scarce.now(), nil
			return all
		end)
		if ok and seen then
			show(key, seen :: Book)
			return
		end
	end
end

function Scarce.pull(key: string)
	local ok, value: any = Scarce.read(key)
	if ok then
		ok, value = pcall(parse, value)
	end
	if ok then
		show(key, value)
	end
end

function Scarce.Init()
	for key, def in Products.products :: { [string]: any } do
		if not def.count then
			continue
		end
		Receipts.SetPromptCheck(key, function(player: Player): (boolean, string?)
			return Scarce.hold(key, tostring(player.UserId))
		end)
		MarketplaceService.PromptProductPurchaseFinished:Connect(function(id: number, product: number, paid: boolean)
			if product == def.id then
				Scarce.closed(key, tostring(id), paid)
			end
		end)
		Receipts.Granted:Connect(function(player: Player, bought: string)
			if bought == key then
				Scarce.sold(key, tostring(player.UserId))
			end
		end)
		PlayerData.Loaded:Connect(function(player: Player, profile: any)
			if (profile.Data.Purchases[key] or 0) > 0 and (profile.Data.Purchases[def.late] or 0) == 0 then
				Scarce.sold(key, tostring(player.UserId))
			end
		end)
		task.spawn(function()
			repeat
				Scarce.pull(key)
				task.wait(PULL)
			until not LIVE
		end)
	end
end

return Scarce
