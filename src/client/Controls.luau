--!strict
-- Управление санями: клавиатура, геймпад, палец. Палец: провёл в сторону — сани едут туда.
local UserInputService = game:GetService("UserInputService")

local Controls = { steer = 0, jump = false, nitro = false, tap = false } -- tap: нажали что угодно, этим пропускают сцену
local keys: { [string]: boolean } = {}
local stick = 0
local touch: InputObject? = nil
local anchorX = 0
local drag = 0

local LEFT = { [Enum.KeyCode.A] = true, [Enum.KeyCode.Left] = true }
local RIGHT = { [Enum.KeyCode.D] = true, [Enum.KeyCode.Right] = true }
local JUMP = { [Enum.KeyCode.Space] = true, [Enum.KeyCode.W] = true, [Enum.KeyCode.Up] = true, [Enum.KeyCode.ButtonA] = true }
local NITRO = { [Enum.KeyCode.LeftShift] = true, [Enum.KeyCode.RightShift] = true, [Enum.KeyCode.E] = true, [Enum.KeyCode.ButtonX] = true, [Enum.KeyCode.ButtonR2] = true }

function Controls.init()
	UserInputService.InputBegan:Connect(function(input: InputObject, used: boolean)
		if input.UserInputType == Enum.UserInputType.Touch or input.UserInputType == Enum.UserInputType.MouseButton1 or JUMP[input.KeyCode] then
			Controls.tap = true
		end
		if input.UserInputType == Enum.UserInputType.Touch and not used and not touch then
			touch = input
			anchorX = input.Position.X
			drag = 0
			return
		end
		-- Клавиши читаются, даже если их уже взял Roblox: Shift он забирает под поворот камеры. Не читаются, только когда игрок печатает.
		if UserInputService:GetFocusedTextBox() then
			return
		end
		if LEFT[input.KeyCode] then
			keys.left = true
		elseif RIGHT[input.KeyCode] then
			keys.right = true
		elseif JUMP[input.KeyCode] then
			Controls.jump = true
		elseif NITRO[input.KeyCode] then
			Controls.nitro = true
		end
	end)
	UserInputService.InputChanged:Connect(function(input: InputObject)
		if input == touch then
			drag = math.clamp((input.Position.X - anchorX) / 46, -1, 1)
			-- Точка отсчёта подтягивается за пальцем, чтобы разворот был мгновенным.
			if math.abs(input.Position.X - anchorX) > 60 then
				anchorX = input.Position.X - math.sign(input.Position.X - anchorX) * 60
			end
		elseif input.KeyCode == Enum.KeyCode.Thumbstick1 then
			stick = if math.abs(input.Position.X) > 0.15 then input.Position.X else 0
		end
	end)
	UserInputService.InputEnded:Connect(function(input: InputObject)
		if input == touch then
			touch = nil
			drag = 0
		elseif LEFT[input.KeyCode] then
			keys.left = false
		elseif RIGHT[input.KeyCode] then
			keys.right = false
		end
	end)
	-- Клавишу отпустили в другом окне: Roblox об этом не скажет, и сани уехали бы вбок.
	UserInputService.WindowFocusReleased:Connect(function()
		table.clear(keys)
	end)
end

-- Чем игрок нажимает прямо сейчас: от этого зависят подсказки. pad, touch или keys.
function Controls.device(): string
	if string.find(UserInputService:GetLastInputType().Name, "Gamepad") then
		return "pad"
	end
	return if UserInputService.TouchEnabled and not UserInputService.KeyboardEnabled then "touch" else "keys"
end

-- Считывает ввод за кадр. Нажатия прыжка и нитро действуют один кадр.
function Controls.read(): { steer: number, jump: boolean, nitro: boolean }
	local steer = (if keys.right then 1 else 0) - (if keys.left then 1 else 0) + stick + drag
	local out = { steer = math.clamp(steer, -1, 1), jump = Controls.jump, nitro = Controls.nitro }
	Controls.jump, Controls.nitro = false, false
	return out
end

return Controls
