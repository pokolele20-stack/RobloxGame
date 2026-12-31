--!strict
-- Кнопка «Погладить» во дворе: наша наклейка вместо серой плашки Roblox. Клавишу и геймпад слушает ProximityPrompt, сам он ничего не рисует.
-- Под ней до трёх маленьких: угостить, мяч и верхом. Их клавиши слушает этот файл. Маленькие бывают и без большой: у дорожки «Верхом», в седле «Слезть».
-- Стоит под зверем или сбоку: не ложится на игрока, на морду и на кнопки экрана.
local UserInputService = game:GetService("UserInputService")
local Controls = require(script.Parent.Controls)
local Env = require(script.Parent.Env)
local L = require(script.Parent.L10n)
local Ui = require(script.Parent.Ui)

local Ask = {}
local V2, V3 = Vector2.new, Vector3.new
local max, min, abs = math.max, math.min, math.abs
local HIGH, PX = 46, 24
local BIG = 1.35 -- под палец крупнее
-- Сколько занято кнопками по краям, в точках экрана 720.
local LEFT, RIGHT, TOP, BOTTOM = 232, 392, 236, 162
local layer: Frame, box: Frame, main: Frame, chip: Ui.Button, icon: ImageLabel, cap: ImageLabel, key: TextLabel, pop: UIScale
local press: (() -> ())? = nil
export type More = { id: string, pic: string, act: () -> (), say: string? } -- say: подпись, без неё одна наклейка
-- Маленькие: наклейка, цвет, клавиши.
local SIDE, GAP, CAPTION = 60, 8, 22
local MORE: { [string]: any } = {
	treat = { color = Ui.C.orange, key = Enum.KeyCode.R, pad = Enum.KeyCode.DPadUp, hint = "R" }, ball = { color = Ui.C.violet, key = Enum.KeyCode.T, pad = Enum.KeyCode.DPadRight, hint = "T" },
	ride = { color = Ui.C.blue, key = Enum.KeyCode.G, pad = Enum.KeyCode.DPadLeft, hint = "G" },
}
local small: { [string]: { frame: GuiObject, cap: ImageLabel, pic: ImageLabel?, act: (() -> ())?, label: TextLabel } } = {}
local line = "" -- какие из них сейчас видны
Ask.shows = 0 -- сколько раз кнопку просили показать: кто просит вторым за кадр, тот уступает (Mount)
local shown, s, word, kind = false, "", "", ""
local wide, tall, size, side, at, grow = 0, HIGH, 1, 0, V2(), 0

local function build()
	layer = Ui.screen("YardAsk", 1)
	layer.Visible = false
	box = Ui.box(layer, UDim2.new(), UDim2.fromOffset(100, HIGH), V2(0.5, 0.5))
	box.Name = "Pet"
	pop = Ui.scale(box, 0)
	main = Ui.box(box, UDim2.new(), UDim2.fromOffset(100, HIGH), V2(0.5, 0))
	chip = Ui.button(main, "", UDim2.fromScale(0.5, 0.5), UDim2.fromScale(1, 1), Ui.C.green, function()
		if press then
			press()
		end
	end, { anchor = V2(0.5, 0.5), px = PX })
	chip.frame.Name = "PetHim"
	cap = Ui.panel(main, UDim2.new(0, 9, 0.5, -3), UDim2.fromOffset(32, 32), Ui.WHITE, V2(0, 0.5), "chip")
	key = Ui.text(cap, "E", UDim2.new(), UDim2.new(1, 0, 1, -4), 20, { color = Ui.INK })
	for id, m in MORE do
		local b = Ui.button(box, "", UDim2.new(), UDim2.fromOffset(SIDE, SIDE), m.color, function()
			local one = small[id]
			if one.act then
				one.act()
			end
		end, { anchor = V2(0.5, 0.5), pic = "chip" })
		b.frame.Name = id
		local hint = Ui.panel(b.frame, UDim2.new(1, 5, 0, -5), UDim2.fromOffset(24, 24), Ui.WHITE, V2(1, 0), "chip")
		hint.ZIndex = 2
		Ui.text(hint, m.hint, UDim2.new(), UDim2.new(1, 0, 1, -3), 15, { color = Ui.INK })
		b.label.TextXAlignment, b.label.Position, b.label.Size = Enum.TextXAlignment.Left, UDim2.fromOffset(SIDE - 2, 0), UDim2.new(1, -SIDE, 1, -4)
		small[id] = { frame = b.frame, cap = hint, pic = nil, act = nil, label = b.label }
	end
	UserInputService.InputBegan:Connect(function(input: InputObject, taken: boolean)
		if shown and not taken and not UserInputService:GetFocusedTextBox() then
			for id, m in MORE do
				local act = small[id].act
				if act and (input.KeyCode == m.key or input.KeyCode == m.pad) then
					act()
				end
			end
		end
	end)
end

-- Подпись и значок под того, кого гладим, и под то, чем играют.
local function dress(species: string, say: string, more: { More }, alone: boolean)
	local text, device = L.t(say), if Env.test and Ui.phone() then "touch" else Controls.device()
	local ids = ""
	for id in small do
		small[id].act = nil
	end
	for _, m in more do
		small[m.id].act = m.act
		ids ..= m.id .. m.pic .. (m.say or "") .. " "
	end
	if species == s and text == word and device == kind and ids == line then
		return
	end
	line = ids
	main.Visible = not alone
	s, word, kind = species, text, device
	if icon then
		icon:Destroy()
	end
	icon = Ui.sticker(main, if say == "yard_pet" then species .. ".normal" else species, UDim2.new(0, -6, 0.5, -4), UDim2.fromOffset(52, 52), V2(0, 0.5))
	icon.Visible, cap.Visible = device == "touch", device ~= "touch"
	key.Text = if device == "pad" then "X" else "E"
	size = if device == "touch" then BIG else 1
	local long = Ui.wide(text, PX) + 74
	-- Большая сверху, маленькие рядом под ней.
	local row = -GAP
	local widths: { number } = {}
	for i, m in more do
		widths[i] = if m.say then Ui.wide(L.t(m.say), CAPTION) + SIDE + 12 else SIDE
		row += widths[i] + GAP
	end
	local full, high = if alone then row else max(long, row), if alone then SIDE else HIGH + (if row > 0 then GAP + SIDE else 0)
	wide, tall = full * size, high * size
	box.Size = UDim2.fromOffset(full, high)
	main.Size, main.Position = UDim2.fromOffset(long, HIGH), UDim2.fromScale(0.5, 0)
	for _, one in small do
		one.frame.Visible, one.cap.Visible = false, device == "keys"
	end
	local x = -row / 2
	for i, m in more do
		local one = small[m.id]
		local b = one.frame
		if one.pic then
			one.pic:Destroy()
		end
		one.pic = Ui.sticker(b, m.pic, if m.say then UDim2.new(0, SIDE / 2, 0.5, -3) else UDim2.new(0.5, 0, 0.5, -3), UDim2.fromOffset(SIDE * 0.86, SIDE * 0.86), V2(0.5, 0.5))
		one.label.Text = if m.say then L.t(m.say) else ""
		one.label.TextSize = CAPTION
		b.Size = UDim2.fromOffset(widths[i], SIDE)
		b.Visible, b.Position = true, UDim2.new(0.5, x + widths[i] / 2, 1, -SIDE / 2)
		x += widths[i] + GAP
	end
	chip.label.Text, chip.label.TextXAlignment = text, Enum.TextXAlignment.Left
	chip.label.Position, chip.label.Size = UDim2.fromOffset(48, 0), UDim2.new(1, -52, 1, 0)
end

-- Прямоугольник на экране: середина и половины сторон.
local function over(a: Vector2, b: Vector2, mid: Vector2, half: Vector2): number
	return max(0, a.X + half.X - abs(b.X - mid.X)) * max(0, a.Y + half.Y - abs(b.Y - mid.Y))
end
-- species: чья наклейка, say: слово на кнопке, без него «Погладить». pet: где стоит зверь, high и long: его рост и длина от середины до морды, me: где игрок. more: маленькие кнопки под ней. act nil: большой кнопки нет.
function Ask.show(species: string, pet: CFrame, high: number, long: number, me: Vector3, dt: number, act: (() -> ())?, say: string?, more: { More }?)
	if not layer then
		build()
	end
	press = act
	Ask.shows += 1
	dress(species, say or "yard_pet", more or {}, act == nil)
	local cam, view = Env.camera(), Env.view()
	local k = 1 / layer.Size.Y.Scale -- точка экрана 720 в пикселях
	local lens = view.Y / (2 * math.tan(math.rad(cam.FieldOfView / 2)))
	local function spot(p: Vector3): Vector2
		local q = cam.CFrame:PointToObjectSpace(p)
		local d = max(2, -q.Z)
		return (V2(view.X / 2 + q.X / d * lens, view.Y / 2 - q.Y / d * lens)) / k
	end
	local floor = view / k
	local a, b = spot(pet.Position), spot(pet.Position + V3(0, high, 0))
	local nose, tail = spot(pet.Position + pet.LookVector * long), spot(pet.Position - pet.LookVector * long)
	local low, half = max(a.Y, nose.Y, tail.Y), V2(wide / 2, tall / 2)
	local from, to = min(a.X, nose.X, tail.X), max(a.X, nose.X, tail.X)
	local feet, head = spot(me - V3(0, 3, 0)), spot(me + V3(0, 2.2, 0))
	local body, bulk = (feet + head) / 2, V2(abs(feet.Y - head.Y) * 0.3, abs(feet.Y - head.Y) / 2)
	local face = V2(nose.X, (a.Y + b.Y * 2) / 3)
	local best, cost, pick = V2(), math.huge, side
	for i, want in { V2(a.X, low + 7 + tall / 2), V2(to + half.X + 14, a.Y - 20), V2(from - half.X - 14, a.Y - 20), V2(body.X + bulk.X + half.X + 14, body.Y), V2(body.X - bulk.X - half.X - 14, body.Y) } do
		local p = V2(math.clamp(want.X, LEFT + half.X, max(LEFT + half.X, floor.X - RIGHT - half.X)), math.clamp(want.Y, TOP + half.Y, floor.Y - BOTTOM - half.Y))
		local c = over(half, p, body, bulk) * 0.06 + over(half, p, face, V2(1, 1) * (a.Y - b.Y) * 0.22) * 0.05 + (p - want).Magnitude + (if i > 3 then 30 else 0) - (if i == side then 60 else 0)
		if c < cost then
			best, cost, pick = p, c, i
		end
	end
	at = if shown and pick == side then at:Lerp(best, 1 - math.exp(-dt * 14)) elseif shown then at:Lerp(best, 1 - math.exp(-dt * 9)) else best
	side = pick
	box.Position = UDim2.fromOffset(at.X, at.Y)
	layer.Visible, shown = true, true
	-- Выскакивает с перелётом и чуть дышит, зовёт.
	grow = min(1, grow + dt * 4.5)
	local u = grow - 1
	pop.Scale = size * (1 + 2.7 * u ^ 3 + 1.7 * u ^ 2 + 0.02 * math.sin(os.clock() * 4) * grow)
end
function Ask.hide()
	if shown then
		shown, grow, side = false, 0, 0
		layer.Visible = false
	end
end
-- Где кнопка сейчас, в пикселях: для проверки.
function Ask.rect(): (boolean, Vector2, Vector2)
	local k = if layer then 1 / layer.Size.Y.Scale else 1
	return shown, at * k, V2(wide, tall) * k
end
return Ask
