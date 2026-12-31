--!strict
-- Места лагеря: кто чем занят. Общее для всех мест: занять можно, только если свободен и стоишь рядом, уйти можно всегда, ушедший место освобождает.
-- Что делать дальше, решает файл места (Doze и другие): Places.add. Наград нет, в сохранение ничего не пишется.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")
local Marks = require(ReplicatedStorage:WaitForChild("Shared").Places)
local Net = require(ReplicatedStorage:WaitForChild("LihFolk").Net)
local P = require(script.Parent.Profile)
local Duels = require(script.Parent.Duels)
local Runs = require(script.Parent.Runs)
local Drill = require(script.Parent.Drill)

local T = Net.T
export type Busy = { place: string, kind: string, at: number, a: number, b: number, till: number, free: boolean? } -- free: сервер отпустит сам, выйти раньше нельзя (летит, падает)
-- use: игрок просит дело kind с числом a. leave: игрок уходит (или занят другим), вернуть true: место отпустит его позже само. tick: четыре раза в секунду. gone: игрока больше нет в деле.
export type Place = { use: (Player, string, number) -> (), leave: ((Player, Busy) -> boolean?)?, tick: ((number) -> ())?, gone: ((Player, Busy) -> ())? }
local Places = {
	-- Проверки подставляют своё.
	now = function(): number
		return Workspace:GetServerTimeNow()
	end,
	roll = function(): number
		return math.random()
	end,
	first = nil :: ((Player, () -> ()) -> boolean)?, -- игрок верхом: сперва слезет, потом займёт место (Mounts)
	place = function(player: Player): Vector3?
		local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart") :: BasePart?
		return if root then root.Position else nil
	end,
}
local list: { [string]: Place } = {}
local busy: { [Player]: Busy } = {}
Places.busy = busy

function Places.add(name: string, place: Place)
	assert(not list[name], "место " .. name .. " уже есть")
	list[name] = place
end
-- Свободен ли для лагерных дел. riding: верхом тоже считается.
function Places.free(player: Player, riding: boolean?): boolean
	local data = P.get(player)
	return data ~= nil and (riding == true or player:GetAttribute("Mount") == nil) and data.Intro and not Runs.where(player) and not Duels.busy(player) and not Drill.busy(player) and player:GetAttribute("Running") ~= true and player:GetAttribute("Snowman") == nil and player:GetAttribute("Lake") == nil
end
-- Свободен, ничем не занят и стоит не дальше far от точки.
function Places.near(player: Player, at: Vector3, far: number): boolean
	local p = Places.place(player)
	return p ~= nil and busy[player] == nil and Places.free(player) and (p - at).Magnitude <= far
end
function Places.far(player: Player, at: Vector3): number -- сколько идти
	local p = Places.place(player)
	return if p then ((p - at) * Vector3.new(1, 0, 1)).Magnitude else 0
end
function Places.clear(player: Player)
	local b = busy[player]
	if b then
		busy[player] = nil
		if player.Parent then
			player:SetAttribute("Place", nil)
		end
		local gone = list[b.place].gone
		if gone then
			gone(player, b)
		end
	end
end
-- Новое дело. Старое того же места закрывается без gone: игрок остаётся в месте.
function Places.set(player: Player, place: string, kind: string, a: number, b: number, long: number?, free: boolean?, at: number?): Busy
	local now = at or Places.now()
	local new: Busy = { place = place, kind = kind, at = now, a = a, b = b, till = if long then now + long else math.huge, free = free }
	busy[player] = new
	player:SetAttribute("Place", Marks.write(new :: any))
	return new
end
function Places.leave(player: Player)
	local b = busy[player]
	if not b or b.free then
		return
	end
	local leave = list[b.place].leave
	if not (leave and leave(player, b)) then
		Places.clear(player)
	end
end
function Places.use(player: Player, place: string, kind: string, a: number)
	local one = list[place]
	if one and not (Places.first and Places.first(player, function()
		one.use(player, kind, a)
	end)) then
		one.use(player, kind, a)
	end
end
function Places.tick()
	local now = Places.now()
	for player, b in table.clone(busy) do
		if busy[player] == b and (not player.Parent or now > b.till or not Places.free(player)) then
			Places.clear(player)
		end
	end
	for _, one in list do
		if one.tick then
			one.tick(now)
		end
	end
end
function Places.Init()
	Net.Listen("Place.Use", { rate = { burst = 6, perSecond = 3 }, args = { T.string(8), T.string(8), T.integer(0, 64) }, handler = Places.use })
	Net.Listen("Place.Leave", { rate = { burst = 3, perSecond = 1 }, args = {}, handler = Places.leave })
	Players.PlayerRemoving:Connect(Places.clear)
	task.spawn(function()
		while true do
			task.wait(0.25)
			Places.tick()
		end
	end)
end
return Places
