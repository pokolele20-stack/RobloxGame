--!strict
-- Каналы сервер → игроки. Net.Push создаёт канал и второй раз с тем же именем падает, поэтому каждый заводится один раз и хранится здесь.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Net = require(ReplicatedStorage:WaitForChild("LihFolk").Net)

local made: { [string]: Net.Push } = {}

return function(name: string): Net.Push
	local channel = made[name] or Net.Push(name)
	made[name] = channel
	return channel
end
