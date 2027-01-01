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
-- Выполняет кусок кадра. Ошибка в нём пишется в журнал один раз и не останавливает остальные куски.
local told: { [string]: boolean }, many = {}, 0
function Env.safe<A...>(fn: (A...) -> (), ...: A...)
	local ok, why: any = (xpcall :: any)(fn, debug.traceback, ...)
	if not ok and not told[why] and many < 20 then
		told[why], many = true, many + 1
		task.spawn(error, why, 0)
	end
end
Env.film = false -- камеру держит сцена у шара
Env.stage = false -- камера улетела к моржу (PostNote): места лагеря живут, хотя кнопок нет
Env.egg = false -- игрок у своего готового яйца: клавиша открывает его
Env.build = false -- открыта стройка: надписи лагеря лезли бы на полку
Env.later = task.delay -- через сколько секунд. Запись кадров идёт быстрее настоящих часов и ставит сюда свои
return Env
