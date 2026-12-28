--!strict
-- Игрок, его интерфейс и камера. Проверочный прогон в облаке подставляет сюда своего игрока.
local Players = game:GetService("Players")
local Workspace = game:GetService("Workspace")
local Env = {}
local test = (_G :: any).TestEnv
Env.test = test ~= nil
Env.player = (if test then test.player else Players.LocalPlayer) :: Player
Env.gui = (if test then test.gui else Players.LocalPlayer:WaitForChild("PlayerGui")) :: Instance
function Env.camera(): Camera
	return Workspace.CurrentCamera :: Camera
end
function Env.players(): { Player }
	return if test then test.players else Players:GetPlayers()
end
function Env.view(): Vector2
	return if test then test.view else (Workspace.CurrentCamera :: Camera).ViewportSize
end
Env.film = false -- камеру держит сцена у шара
return Env
