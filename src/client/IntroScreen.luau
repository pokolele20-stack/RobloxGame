--!strict
-- Поверх начала игры: подпись, подсказка с клавишей, пропуск и снежное облако во весь кадр.
local Controls = require(script.Parent.Controls)
local Ui = require(script.Parent.Ui)
local L = require(script.Parent.L10n)

local Screen = { hold = false, steer = function(_: number) end } -- hold: кнопку держат, steer: нажали стрелку на сенсоре
local V2 = Vector2.new
local frame: Frame, line: TextLabel?, snow: Frame? = nil :: any, nil, nil

function Screen.open(skip: () -> ()): Frame
	Screen.close()
	frame = Ui.screen("Film", 40)
	snow = Ui.new("Frame", { BackgroundColor3 = Ui.WHITE, BackgroundTransparency = 1, BorderSizePixel = 0, AnchorPoint = V2(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromScale(1.4, 1.4) }, frame)
	line = Ui.text(frame, "", UDim2.fromScale(0.5, 0.88), UDim2.fromScale(0.8, 0.09), 44, { over = true, anchor = V2(0.5, 1) })
	Ui.button(frame, L.t("skip"), UDim2.new(1, -20, 1, -5), UDim2.fromOffset(Ui.wide(L.t("skip"), 28) + 64, 58), Ui.C.slate, skip, { anchor = V2(1, 1), px = 28 })
	return frame
end
function Screen.close()
	if line then
		Screen.ask(nil);
		(frame.Parent :: Instance):Destroy()
		line, snow = nil, nil
	end
end
function Screen.words(text: string?, up: boolean?) -- up: под подписью встанет подсказка
	local l = line :: TextLabel
	l.Text = text or ""
	l.Position = if up then UDim2.new(0.5, 0, 1, -128) else UDim2.fromScale(0.5, 0.88)
end
function Screen.white(k: number)
	(snow :: Frame).BackgroundTransparency = 1 - k
end

-- Что нажать: на сенсоре сама кнопка, на клавиатуре и геймпаде клавиша. kind: hold, tap, steer.
local hint: { kind: string, frame: Frame, scale: UIScale, caps: { GuiObject }, since: number }? = nil
function Screen.ask(kind: string?, text: string?)
	local old = hint
	if old and old.kind == kind then
		return
	elseif old then
		old.frame:Destroy()
		hint = nil
	end
	if not kind then
		return
	end
	local how = Controls.device()
	local f = Ui.new("Frame", { BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1) }, frame)
	local caps: { GuiObject } = {}
	local scale
	if kind == "steer" and how == "touch" then
		for side = -1, 1, 2 do -- стрелки выше «Пропустить»
			local b = Ui.button(f, if side < 0 then "<" else ">", UDim2.new(0.5 + side * 0.4, 0, 1, -84), UDim2.fromOffset(120, 120), Ui.C.yellow, function()
				Screen.steer(side)
			end, { anchor = V2(0.5, 1), px = 64 })
			table.insert(caps, b.frame)
		end
		scale = Ui.scale(f)
	else
		local names = if kind == "still" then {} elseif kind == "steer" then (if how == "pad" then { "L" } else { "A", "D" }) elseif how == "touch" then {} elseif how == "pad" then { "A" } else { "Space" }
		local wide = 0
		for _, name in names do
			wide += math.max(56, Ui.wide(name, 26) + 34) + 8
		end
		local w = Ui.wide(text or "", 30) + 68 + wide
		local board = Ui.panel(f, UDim2.new(0.5, 0, 1, -34), UDim2.fromOffset(w, 84), Ui.C.yellow, V2(0.5, 1))
		scale = Ui.scale(board, 0.8)
		Ui.tween(scale, 0.16, { Scale = 1 })
		local x = 28
		for _, name in names do
			local size = math.max(56, Ui.wide(name, 26) + 34)
			local key = Ui.panel(board, UDim2.fromOffset(x, 11), UDim2.fromOffset(size, 54), Ui.WHITE)
			Ui.text(key, name, UDim2.new(), UDim2.new(1, 0, 1, -5), 26, { color = Ui.INK })
			table.insert(caps, key)
			x += size + 8
		end
		Ui.text(board, text or "", UDim2.fromOffset(x + 6, 0), UDim2.new(0, w, 1, -8), 30, { color = Ui.INK, align = Enum.TextXAlignment.Left })
	end
	hint = { kind = kind, frame = f, scale = scale, caps = caps, since = os.clock() }
end
-- call: игрок не понял, подсказка качается.
function Screen.nudge(call: boolean)
	local n = hint
	if not n then
		return
	end
	local t = os.clock() - n.since
	if t > 0.2 then
		n.scale.Scale = if call then 1 + 0.09 * math.abs(math.sin(os.clock() * 5)) else 1
	end
	if n.kind ~= "hold" or not Screen.hold then
		for i, key in n.caps do
			if key.Size.Y.Offset < 60 then
				key.Position = UDim2.fromOffset(key.Position.X.Offset, if math.sin(os.clock() * 6 + i * math.pi) > 0.2 then 15 else 10)
			end
		end
	end
end

return Screen
