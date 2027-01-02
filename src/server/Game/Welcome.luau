--!strict
-- Первые двести новичков: плашка VIP и космическое яйцо. Прошёл первую погоню (Runs ставит Early = -1), открыл первое яйцо, и подарок пришёл.
-- Номер сначала записывается за игроком в общем списке на все серверы, потом подарок ложится в одно сохранение с этим номером.
-- Сбой между ними не страшен: повтор отдаёт тот же номер. Кто играл раньше, у того Early = 0, и сюда он не попадает.
local DataStoreService = game:GetService("DataStoreService")
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local ServerScriptService = game:GetService("ServerScriptService")

local Inventory = require(ServerScriptService:WaitForChild("LihFolk").Inventory)
local P = require(script.Parent.Profile)
local Pets = require(script.Parent.Pets)
local Push = require(script.Parent.Push)

local COUNT, EGG = 200, "egg_space"
local TAG = { Text = "VIP", Color = "FFFF00" }
local AGAIN = 15 -- секунд до нового вопроса, если хранилище не ответило
local LIVE = RunService:IsRunning() and not RunService:IsStudio()

local memory: any = nil -- вне живого сервера в общий список не пишем
local Welcome = {
	-- Проверки подставляют свою память.
	write = function(change: (any) -> any): boolean
		return (pcall(function()
			if LIVE then
				DataStoreService:GetDataStore("Welcome_1"):UpdateAsync("all", change :: any)
			else
				memory = change(memory) or memory
			end
		end))
	end,
}
local wait_: { [Player]: number } = setmetatable({}, { __mode = "k" }) :: any -- до какой секунды не спрашивать

-- Номер игрока: прежний, если уже записан, новый, пока есть, 0, когда кончились. nil: хранилище не ответило.
-- dry: админ проходит игру новичком, в список он не пишется и чужого места не занимает.
function Welcome.reserve(id: string, dry: boolean?): number?
	local got: number? = nil
	local ok = Welcome.write(function(was: any): any
		got = nil
		local all = was or { N = 0, O = {} }
		assert(type(all) == "table" and type(all.N) == "number" and type(all.O) == "table", "список новичков испорчен") -- с пустого раздали бы вторые двести
		if dry then
			got = if all.N >= COUNT then 0 else all.N + 1
			return nil
		elseif all.O[id] or all.N >= COUNT then
			got = all.O[id] or 0
			return nil
		end
		all.N += 1
		all.O[id] = all.N
		got = all.N
		return all
	end)
	return if ok then got else nil
end

function Welcome.give(player: Player)
	local data = P.get(player)
	-- Первое яйцо открывают по подсказкам: второе рядом с ним до этого не появляется.
	if not data or data.Early ~= -1 or data.Hatched == 0 or os.clock() < (wait_[player] or 0) then
		return
	end
	wait_[player] = os.clock() + AGAIN
	local no = Welcome.reserve(tostring(player.UserId), player:GetAttribute("Trial") == true)
	if not no or P.get(player) ~= data or data.Early ~= -1 then
		return -- не ответило или игрок вышел: спросим снова, номер останется за ним
	elseif no == 0 then
		data.Early = -2
		return
	elseif not Inventory.Add(player, EGG, 1, { force = true }) then
		return
	end
	data.Early = no
	data.Tag = data.Tag or table.clone(TAG)
	Pets.fillNests(player) -- сам зовёт P.changed
	Push("Announce"):Fire(player, { kind = "welcome", id = EGG })
end

function Welcome.Init()
	task.spawn(function()
		while true do
			task.wait(1)
			for _, player in Players:GetPlayers() do
				task.spawn(Welcome.give, player)
			end
		end
	end)
end

return Welcome
