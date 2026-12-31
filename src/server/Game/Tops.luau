--!strict
-- Кого админ убрал из таблиц рекордов навсегда. Список один на все серверы и лежит отдельно от сохранения:
-- поэтому убрать можно и того, кто не в игре, сброс прогресса отметку не трогает, и с отметкой сторожа (Watch.marked) она не связана.
-- Записи в самих таблицах остаются, но не показываются и не растут: «Вернуть» возвращает прежнее место, как только сервер прочтёт таблицу заново (до двух минут).
local DataStoreService = game:GetService("DataStoreService")
local RunService = game:GetService("RunService")
local ServerScriptService = game:GetService("ServerScriptService")

local Leaderboard = require(ServerScriptService:WaitForChild("LihFolk").Leaderboard)

local PULL = 60 -- секунд до других серверов
local LIVE = RunService:IsRunning() and not RunService:IsStudio()

type Book = { [string]: number } -- UserId и когда убран
local memory: any = nil -- вне живого сервера в общий список не пишем
local function shelf(): DataStore
	return DataStoreService:GetDataStore("TopsOff_1")
end
local Tops = {
	-- Проверки подставляют свою память.
	read = function(): (boolean, any)
		return pcall(function(): any
			return if LIVE then (shelf():GetAsync("all")) else memory
		end)
	end,
	write = function(change: (any) -> any): boolean
		return (pcall(function()
			if LIVE then
				shelf():UpdateAsync("all", change :: any)
			else
				memory = change(memory) or memory
			end
		end))
	end,
}
local boards: { [string]: any } = {}
local book: Book = {}

function Tops.off(id: number): boolean
	return book[tostring(id)] ~= nil
end
function Tops.list(): { number }
	local out = {}
	for id in book do
		table.insert(out, tonumber(id) :: number)
	end
	table.sort(out)
	return out
end

-- Из готовых таблиц строка уходит сразу, не дожидаясь, пока сервер прочтёт их заново.
local function use(now: Book)
	book = now
	for name in boards do
		local rows = Leaderboard.GetRows(name)
		for i = #rows, 1, -1 do
			if Tops.off(rows[i].userId) then
				table.remove(rows, i)
			end
		end
		for i, row in rows do
			row.rank = i
		end
	end
end

-- Испорченный список это ошибка, а не пустой: с пустого вернулись бы все.
local function parse(value: any): Book
	assert(value == nil or type(value) == "table", "список убранных испорчен")
	return if value then table.clone(value) else {}
end

function Tops.pull(): boolean
	local ok, value: any = Tops.read()
	if ok then
		ok, value = pcall(parse, value)
	end
	if ok then
		use(value)
	end
	return ok
end

-- false: хранилище не ответило, ничего не поменялось.
function Tops.set(id: number, off: boolean): boolean
	local seen: Book? = nil
	local ok = Tops.write(function(was: any): any
		seen = nil
		local all = parse(was)
		all[tostring(id)] = if off then all[tostring(id)] or os.time() else nil
		seen = all
		return all
	end)
	if not ok or not seen then
		return false
	end
	use(seen :: Book)
	return true
end

-- Зовётся до Leaderboard.Init: у каждой таблицы убранный даёт ноль, а ноль не пишется.
function Tops.Init(config: any)
	boards = config.boards
	config.exclude = Tops.off
	for _, board in boards do
		local source: ((Player, any) -> number)? = board.source
		if source then
			board.source = function(player: Player, profile: any): number
				return if Tops.off(player.UserId) then 0 else source(player, profile)
			end
		end
	end
	local add = Leaderboard.Add
	Leaderboard.Add = function(player: Player, board: string, amount: number)
		if not Tops.off(player.UserId) then
			add(player, board, amount)
		end
	end
	task.spawn(function()
		repeat
			Tops.pull()
			task.wait(PULL)
		until not LIVE
	end)
end

return Tops
