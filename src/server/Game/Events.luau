--!strict
-- Событие «Йети проснулся»: каждые 20 минут по UTC на 4 минуты, на всех серверах сразу.
-- Место игрока в лагере тоже раздаётся здесь.
local Players = game:GetService("Players")
local Workspace = game:GetService("Workspace")
local Push = require(script.Parent.Push)

local Events = {}
local PERIOD, LENGTH = 1200, 240
local PLOTS = 8

function Events.wake(name: string?): boolean
	local ends = math.max(os.time(), (Workspace:GetAttribute("YetiEvent") :: number?) or 0) + LENGTH
	Workspace:SetAttribute("YetiEvent", ends)
	Push("Announce"):FireAll({ kind = "yeti", name = name })
	return true
end

local function givePlot(player: Player)
	local used = {}
	for _, other in Players:GetPlayers() do
		used[(other:GetAttribute("Plot") :: number?) or 0] = true
	end
	for i = 1, PLOTS do
		if not used[i] then
			player:SetAttribute("Plot", i)
			return
		end
	end
end

function Events.Init()
	-- Сервер мог открыться посреди события.
	local ends = math.floor(os.time() / PERIOD) * PERIOD + LENGTH
	Workspace:SetAttribute("YetiEvent", if ends > os.time() then ends else 0)
	Workspace:SetAttribute("YetiPeriod", PERIOD)
	Players.PlayerAdded:Connect(givePlot)
	for _, player in Players:GetPlayers() do
		givePlot(player)
	end
	task.spawn(function()
		local last = math.floor(os.time() / PERIOD)
		while true do
			task.wait(1)
			local now = math.floor(os.time() / PERIOD)
			if now ~= last then
				last = now
				Events.wake()
			end
		end
	end)
end

return Events
