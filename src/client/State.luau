--!strict
-- Последнее состояние игрока с сервера и подписка на его изменения.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local LF = ReplicatedStorage:WaitForChild("LihFolk")
local Net = require(LF:WaitForChild("Net"))
local Signal = require(LF:WaitForChild("Signal"))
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

-- Место игрока в лагере: два ряда по четыре площадки вдоль дороги.
function State.plotFrame(plot: number): CFrame
	local side = if plot % 2 == 1 then -1 else 1
	local row = math.floor((plot - 1) / 2)
	return CFrame.new(side * 66, 0, 130 - row * 76) * CFrame.Angles(0, side * math.pi / 2, 0)
end

function State.campSpawn(): CFrame
	local plot = (Env.player:GetAttribute("Plot") :: number?) or 1
	return State.plotFrame(plot) * CFrame.new(0, 4, -44)
end

return State
