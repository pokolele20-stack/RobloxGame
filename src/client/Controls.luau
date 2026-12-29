--!strict
-- Управление санями: клавиатура, геймпад, стрелки на экране (их ставит Hud). Одно нажатие: одна полоса. Взмах пальцем мимо стрелок тоже работает: вбок полоса, вверх прыжок, вниз пригнуться.
local UserInputService = game:GetService("UserInputService")

local Controls = { duck = false, jump = false, nitro = false, tap = false } -- tap: нажали что угодно, этим пропускают сцену
local queue: { number } = {} -- нажатия, которые ещё не стали поворотом: по одному за кадр
local tilt = { X = 0, Y = 0 } -- куда уже отклонён стик: следующий поворот только после возврата
local touch: InputObject? = nil
local anchor = Vector2.zero
local SWIPE = 34 -- столько точек пальцем это взмах

local LEFT = { [Enum.KeyCode.A] = true, [Enum.KeyCode.Left] = true }
local RIGHT = { [Enum.KeyCode.D] = true, [Enum.KeyCode.Right] = true }
local JUMP = { [Enum.KeyCode.Space] = true, [Enum.KeyCode.W] = true, [Enum.KeyCode.Up] = true, [Enum.KeyCode.ButtonA] = true }
local DUCK = { [Enum.KeyCode.S] = true, [Enum.KeyCode.Down] = true, [Enum.KeyCode.LeftControl] = true, [Enum.KeyCode.ButtonB] = true }
local NITRO = { [Enum.KeyCode.LeftShift] = true, [Enum.KeyCode.RightShift] = true, [Enum.KeyCode.E] = true, [Enum.KeyCode.ButtonX] = true, [Enum.KeyCode.ButtonR2] = true }

local function turn(way: number)
	if #queue < 2 then
		table.insert(queue, way)
	end
end

Controls.turn = turn

function Controls.init()
	UserInputService.InputBegan:Connect(function(input: InputObject, used: boolean)
		if input.UserInputType == Enum.UserInputType.Touch or input.UserInputType == Enum.UserInputType.MouseButton1 or JUMP[input.KeyCode] then
			Controls.tap = true
		end
		if input.UserInputType == Enum.UserInputType.Touch and not used then -- прежнее касание могло зависнуть: конец его не приходит, если игру свернули
			touch = input
			anchor = Vector2.new(input.Position.X, input.Position.Y)
			return
		end
		-- Клавиши читаются, даже если их уже взял Roblox: Shift он забирает под поворот камеры. Не читаются, только когда игрок печатает.
		if UserInputService:GetFocusedTextBox() then
			return
		end
		if LEFT[input.KeyCode] then
			turn(-1)
		elseif RIGHT[input.KeyCode] then
			turn(1)
		elseif JUMP[input.KeyCode] then
			Controls.jump = true
		elseif DUCK[input.KeyCode] then
			Controls.duck = true
		elseif NITRO[input.KeyCode] then
			Controls.nitro = true
		end
	end)
	UserInputService.InputChanged:Connect(function(input: InputObject)
		if input == touch then
			-- Взмах срабатывает сразу, не дожидаясь, пока палец поднимут. Отсчёт идёт дальше с этого места: одним касанием можно повернуть несколько раз.
			local at = Vector2.new(input.Position.X, input.Position.Y)
			local by = at - anchor
			if by.Magnitude > SWIPE then
				anchor = at
				if math.abs(by.X) > math.abs(by.Y) then
					turn(math.sign(by.X))
				elseif by.Y < 0 then
					Controls.jump = true
				else
					Controls.duck = true
				end
			end
		elseif input.KeyCode == Enum.KeyCode.Thumbstick1 then
			for _, axis in { "X", "Y" } do
				local v = (input.Position :: any)[axis]
				if math.abs(v) < 0.35 then
					tilt[axis] = 0
				elseif math.abs(v) > 0.6 and tilt[axis] ~= math.sign(v) then
					tilt[axis] = math.sign(v)
					if axis == "X" then
						turn(tilt.X)
					elseif v < 0 then
						Controls.duck = true
					end
				end
			end
		end
	end)
	UserInputService.InputEnded:Connect(function(input: InputObject)
		if input == touch then
			touch = nil
		end
	end)
end

-- Чем игрок нажимает прямо сейчас: от этого зависят подсказки. pad, touch или keys.
function Controls.device(): string
	if string.find(UserInputService:GetLastInputType().Name, "Gamepad") then
		return "pad"
	end
	return if UserInputService.TouchEnabled and not UserInputService.KeyboardEnabled then "touch" else "keys"
end

-- Считывает ввод за кадр. Каждое нажатие действует один кадр.
function Controls.read(): { steer: number, jump: boolean, duck: boolean, nitro: boolean }
	local out = { steer = table.remove(queue, 1) or 0, jump = Controls.jump, duck = Controls.duck, nitro = Controls.nitro }
	Controls.jump, Controls.duck, Controls.nitro = false, false, false
	return out
end

return Controls
