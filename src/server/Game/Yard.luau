--!strict
-- Дворы: кого и где гладят. Сервер сам считает, где сейчас питомец (Shared/Yard), и пускает только того, кто рядом.
-- Пока гладят, часы двора стоят: отметка "Yard" у хозяина. Награды за это нет.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")
local Shared = ReplicatedStorage:WaitForChild("Shared")
local Rules = require(Shared.Yard)
local Plots = require(Shared.Plots)
local Trek = require(Shared.Trek)
local Net = require(ReplicatedStorage:WaitForChild("LihFolk").Net)
local P = require(script.Parent.Profile)
local Duels = require(script.Parent.Duels)
local Runs = require(script.Parent.Runs)
local Drill = require(script.Parent.Drill)
local Push = require(script.Parent.Push)

local T = Net.T
local Yard = {
	-- Проверки подставляют своё.
	now = function(): number
		return Workspace:GetServerTimeNow()
	end,
	delay = task.delay,
	place = function(player: Player): Vector3?
		local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart") :: BasePart?
		return if root then root.Position else nil
	end,
}
local HELLO = 6 -- столько двор встречает хозяина после заезда
local hands: { [Player]: number } = {} -- до какого времени рука занята
type Touch = { owner: Player, clock: number, from: number, time: number, s: string, met: boolean } -- met: поглаживание, а не игра
local touches: { [Player]: Touch } = {} -- кто кого сейчас гладит
local turns: { [Player]: number } = {} -- номер остановки двора: старая не должна отпустить новую

local function plotOf(owner: Player): number
	return (owner:GetAttribute("Plot") :: number?) or 0
end
local function stop(owner: Player, clock: number, time: number, hello: boolean?)
	local turn = (turns[owner] or 0) + 1
	turns[owner] = turn
	owner:SetAttribute("Yard", string.format("0:%.3f", clock) .. (if hello then "h" else ""))
	Yard.delay(time, function()
		if turns[owner] == turn and owner.Parent then
			owner:SetAttribute("Yard", Rules.go(plotOf(owner), clock, Yard.now()))
		end
	end)
end

local function free(player: Player): boolean
	local data = P.get(player)
	return data ~= nil and data.Intro and not Runs.where(player) and not Duels.busy(player) and not Drill.busy(player) and player:GetAttribute("Running") ~= true and player:GetAttribute("Snowman") == nil
end

-- Встреча засчитана, если посмотрел хотя бы половину: следующая сцена будет короткой.
local function met(player: Player, s: string)
	local data = P.get(player)
	if data and not data.Met[s] then
		data.Met[s] = true
		P.changed(player)
	end
end

local function pet(player: Player, id: number, role: string, n: number, x: number, z: number, yaw: number)
	local owner = Duels.find(id)
	local at = Yard.place(player)
	local now = Yard.now()
	if not owner or not at or not Rules.LIFE[role] or plotOf(owner) == 0 or not free(player) or now < (hands[player] or 0) then
		return
	end
	local who: string? = nil
	for _, one in Rules.home(Trek.landed((owner:GetAttribute("Home") :: string?) or "", owner:GetAttribute("Down") :: string?, now)) do
		who = if one.role == role then one.s else who
	end
	local long = who and Rules.time(who, n)
	if not who or not long then
		return
	end
	local clock, held = Rules.clock(plotOf(owner), owner:GetAttribute("Yard") :: string?, now)
	-- Занят другим гостем. Встреча хозяина после заезда не мешает.
	if held and string.sub(owner:GetAttribute("Yard") :: string, -1) ~= "h" then
		return
	end
	local px, pz = Rules.place(role, clock)
	local me = Plots.yard(plotOf(owner)):PointToObjectSpace(at)
	if (Vector3.new(me.X - x, 0, me.Z - z)).Magnitude > Rules.REACH + 20 or (Vector3.new(x - px, 0, z - pz)).Magnitude > 34 then -- после сцены зверь ещё догоняет свой путь: место считается от гостя
		return
	end
	local time = Rules.TURN + long
	hands[player] = now + time
	stop(owner, clock, time + 0.4)
	local touch: Touch = { owner = owner, clock = clock, from = now, time = time, s = who, met = n < Rules.TREAT }
	touches[player] = touch
	Yard.delay(time, function()
		if touches[player] == touch then
			touches[player] = nil
			if touch.met then
				met(player, touch.s)
			end
		end
	end)
	Push("Yard.Petted"):FireAll({ by = player.UserId, owner = id, role = role, n = n, s = who, x = x, z = z, yaw = yaw % (2 * math.pi) })
end
-- Гость пошёл дальше посреди сцены: зверь встаёт, и двор живёт снова.
local function leave(player: Player)
	local touch = touches[player]
	if not touch then
		return
	end
	local now = Yard.now()
	touches[player], hands[player] = nil, now
	if touch.met and now - touch.from > touch.time / 2 then
		met(player, touch.s)
	end
	if touch.owner.Parent then
		-- С угощением и мячом зверь может быть далеко от места: доигрывает своё и только потом свободен.
		local gone = now - touch.from
		stop(touch.owner, touch.clock, if touch.met or gone < Rules.TURN then Rules.RISE else math.clamp(touch.time - gone, Rules.RISE, 4))
		Push("Yard.Left"):FireAll({ by = player.UserId, owner = touch.owner.UserId })
	end
end

local function watch(player: Player)
	player:GetAttributeChangedSignal("Running"):Connect(function()
		local plot = plotOf(player)
		if player:GetAttribute("Running") ~= true and plot > 0 then
			local clock, held = Rules.clock(plot, player:GetAttribute("Yard") :: string?, Yard.now())
			if not held then
				stop(player, clock, HELLO, true)
			end
		end
	end)
end

function Yard.Init()
	local num = T.number(-200, 200)
	Net.Listen("Yard.Pet", { rate = { burst = 3, perSecond = 1 }, args = { T.integer(0, 2 ^ 53), T.string(12), T.integer(1, 9), num, num, num }, handler = pet })
	Net.Listen("Yard.Leave", { rate = { burst = 3, perSecond = 1 }, args = {}, handler = leave })
	Push("Yard.Petted")
	Push("Yard.Left")
	Players.PlayerAdded:Connect(watch)
	for _, player in Players:GetPlayers() do
		watch(player)
	end
	Players.PlayerRemoving:Connect(function(player: Player)
		leave(player)
		hands[player], turns[player] = nil, nil
	end)
end

return Yard
