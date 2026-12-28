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
-- Куда поставить того, кто только что вошёл или вернулся из заезда. Пришёл к другу: первый раз рядом с его местом.
State.near = nil :: number? -- номер места друга (Together)
State.at = nil :: CFrame? -- где поставили в последний раз: туда смотрит камера
function State.landing(keep: boolean?): CFrame
	local near = State.near
	local at = if near then Plots.spawn(near) * CFrame.new(5, 0, 0) else State.campSpawn()
	if not keep then
		State.near = nil
	end
	State.at = at
	return at
end

return State
