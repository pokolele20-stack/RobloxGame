--!strict
-- Поверх начала и конца первой погони: подпись, подсказка с клавишей, пропуск и снежное облако во весь кадр.
local Controls = require(script.Parent.Controls)
local Ui = require(script.Parent.Ui)
local L = require(script.Parent.L10n)

local Screen = {}
local V2 = Vector2.new
local frame: Frame, line: TextLabel?, snow: Frame? = nil :: any, nil, nil

function Screen.open(skip: () -> ()): Frame
	Screen.close()
	frame = Ui.screen("Film", 40)
	snow = Ui.new("Frame", { BackgroundColor3 = Ui.WHITE, BackgroundTransparency = 1, BorderSizePixel = 0, AnchorPoint = V2(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromScale(1.4, 1.4) }, frame)
	line = Ui.text(frame, "", UDim2.fromScale(0.5, 0.88), UDim2.fromScale(0.8, 0.09), 44, { over = true, anchor = V2(0.5, 1) })
	Ui.button(frame, L.t("skip"), UDim2.new(1, -20, 0, 20), UDim2.fromOffset(Ui.wide(L.t("skip"), 28) + 64, 58), Ui.C.slate, skip, { anchor = V2(1, 0), px = 28 }) -- вверху: внизу на неё ложится большой палец
	return frame
end
function Screen.close()
	if line then
		Screen.ask(nil)
		local gui, cloud = frame.Parent :: Instance, snow :: Frame
		if cloud.BackgroundTransparency < 1 then -- облако тает уже над погоней
			for _, o in frame:GetChildren() do
				if o:IsA("GuiObject") and o ~= cloud then
					o:Destroy()
				end
			end
			Ui.tween(cloud, 0.45, { BackgroundTransparency = 1 })
			task.delay(0.5, gui.Destroy, gui)
		else
			gui:Destroy()
		end
		line, snow = nil, nil
	end
end
function Screen.words(text: string?)
	(line :: TextLabel).Text = text or ""
end
function Screen.white(k: number)
	(snow :: Frame).BackgroundTransparency = 1 - k
end

-- Просьба жать: на клавиатуре и геймпаде рядом клавиша.
local hint: { scale: UIScale, frame: GuiObject, key: GuiObject?, since: number }? = nil
function Screen.ask(text: string?)
	if hint and not text then
		hint.frame:Destroy()
		hint = nil
	end
	if hint or not text then
		return
	end
	local how = Controls.device()
	local name = if how == "touch" then nil elseif how == "pad" then "A" else "Space"
	local size = if name then math.max(56, Ui.wide(name, 26) + 34) else 0
	local w = Ui.wide(text, 30) + 68 + (if name then size + 8 else 0)
	local board = Ui.panel(frame, UDim2.new(0.5, 0, 1, -34), UDim2.fromOffset(w, 84), Ui.C.yellow, V2(0.5, 1))
	local scale = Ui.scale(board, 0.8)
	Ui.tween(scale, 0.16, { Scale = 1 })
	local key = nil
	if name then
		key = Ui.panel(board, UDim2.fromOffset(28, 11), UDim2.fromOffset(size, 54), Ui.WHITE)
		Ui.text(key, name, UDim2.new(), UDim2.new(1, 0, 1, -5), 26, { color = Ui.INK })
	end
	Ui.text(board, text, UDim2.fromOffset(if name then size + 42 else 34, 0), UDim2.new(0, w, 1, -8), 30, { color = Ui.INK, align = Enum.TextXAlignment.Left })
	hint = { frame = board, scale = scale, key = key, since = os.clock() }
end
-- call: игрок не понял, подсказка качается.
function Screen.nudge(call: boolean)
	local n = hint
	if not n then
		return
	end
	if os.clock() - n.since > 0.2 then
		n.scale.Scale = if call then 1 + 0.09 * math.abs(math.sin(os.clock() * 5)) else 1
	end
	if n.key then
		n.key.Position = UDim2.fromOffset(28, if math.sin(os.clock() * 6) > 0.2 then 15 else 10)
	end
end

return Screen
