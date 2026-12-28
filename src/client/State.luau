--!strict
-- Последнее состояние игрока с сервера и подписка на его изменения.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local LF = ReplicatedStorage:WaitForChild("LihFolk")
local Net = require(LF:WaitForChild("Net"))
local Signal = require(LF:WaitForChild("Signal"))
local Plots = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Plots"))
local Env = require(script.Parent.Env)

local State = { data = nil :: any, changed = Signal.new() }

function State.set(data: any)
	State.data = data
	State.changed:Fire(data)
end

function State.load()
	Net.On("State", State.set)
	while not State.data do
		local r = Net.Request("State.Get")
		if r.ok then
			State.set(r.data)
		else
			task.wait(0.5)
		end
	end
end

-- Место игрока в лагере: на дороге перед своим проходом.
function State.campSpawn(): CFrame
	return Plots.spawn((Env.player:GetAttribute("Plot") :: number?) or 1)
end

return State
