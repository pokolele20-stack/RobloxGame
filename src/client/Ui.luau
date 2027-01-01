--!strict
-- Набор интерфейса «наклейки»: сочные плоские цвета, белый кант, чернильная кромка снизу, спилы на углах, как у моделей.
-- Картинки зверей, яиц и вещей с белым кантом вылезают за край карточек. Детали рисует tools/ui/draw.py, наклейки tools/ui/stickers.py.
-- Без градиентов и блеска. Размеры заданы для экрана высотой 720; общий UIScale подгоняет их под экран.
local TweenService = game:GetService("TweenService")
local GuiService = game:GetService("GuiService")
local Env = require(script.Parent.Env)
local Sound = require(script.Parent.Sound)
local Stickers = require(script.Parent.Stickers)

local Ui = {}
Ui.auto = false -- экран переводит Roblox: ставит Main до постройки
local hex = Color3.fromHex
Ui.INK = hex("22194A") -- чернила: обводка букв, кромка, текст на светлом
Ui.DIM = hex("DDF3FF") -- второстепенное на цвете
Ui.WHITE = Color3.new(1, 1, 1)
Ui.C = {
	red = hex("FF4D5E"), orange = hex("FF9A1F"), yellow = hex("FFE23D"), green = hex("3FDC5A"), leaf = hex("2FBF5B"), cyan = hex("2EC4F0"), blue = hex("35A2FF"),
	violet = hex("8A4DFF"), pink = hex("FF62B0"), slate = hex("4A6A9C"), ink = Ui.INK, off = hex("8FA3C4"), -- off: недоступно
	gold = hex("FFB02E"),
}
-- Редкость: обычный, редкий, эпический, легендарный, тайный.
Ui.RANK = { hex("6F8FB8"), hex("2C8DFF"), hex("9A4DFF"), hex("FF9A1F"), hex("FF3F7F") }
Ui.TIER = {
	lucky = hex("2FAE3F"), mythic = hex("B02CFF"), haunted = hex("14A596"), apocalyptic = hex("E3301C"),
	cosmic = hex("3F3FD9"), celestial = hex("1FA8FF"), shadow = hex("331C63"), eternal = hex("FFF3C4"),
} :: { [string]: Color3 }
-- Цвет карточки яйца: как его мир.
Ui.EGG = { egg_radiant = hex("B06CFF"), egg_snow = hex("35B6FF"), egg_pine = hex("2FBF5B"), egg_crystal = hex("9358FF"), egg_desert = hex("FFB02E"), egg_candy = hex("FF62B0"), egg_lava = hex("FF5A3C"), egg_shroom = hex("16B8A6"), egg_space = hex("4B46D8"), egg_yeti = hex("2C6BE0") } :: { [string]: Color3 }
for id, color in table.clone(Ui.EGG) do
	Ui.EGG[(string.gsub(id, "^egg_", "egg_lucky_"))] = color
end

local FACE = Font.new("rbxassetid://12187374954", Enum.FontWeight.Heavy) -- Fira Sans Black: есть и русские буквы
function Ui.font(): Font
	return FACE
end
-- Ширина букв при размере 1000, шаг 10: спросить у Roblox ширину своего шрифта сразу нельзя.
local WIDE: { { any } } = {
	{ 32, ",-@JHc[.44?G-<-ELBFFJHJBKJ--FFFCoLMJPEBPP24PE]PSLSNKHOJaLMH4E4IE8GKALH8II11I2_IJKL<C;IEZEFA474F" },
	{ 215, "F" },
	{ 8211, "E]" },
	{ 1025, "E" },
	{ 1040, "LLMDOEiHPPOP]PSPLJHKcLTMeiWbLGiLGIG>HH[CJJIIRJJJKABFaELGZ]N[EB^H" },
	{ 1105, "H" },
}
local widths: { [number]: number } = {}
for _, row in WIDE do
	for i = 1, #row[2] do
		widths[row[1] + i - 1] = (string.byte(row[2], i) - 25) / 100
	end
end
widths[160] = widths[32] -- неразрывный пробел в русских тысячах
-- Ширина строки в точках.
function Ui.wide(text: string, px: number): number
	local sum = 0
	for _, code in utf8.codes(text) do
		sum += widths[code] or 0.6
	end
	return sum * px
end

-- Размер, при котором самое длинное слово (или вся строка, если line) влезает в ширину.
function Ui.fitpx(text: string, width: number, px: number, line: boolean?): number
	local widest = if line then Ui.wide(text, px) else 0
	if not line then
		for word in string.gmatch(text, "%S+") do
			widest = math.max(widest, Ui.wide(word, px))
		end
	end
	return if widest > width then math.floor(px * width / widest) else px
end

type Props = { [string]: any }
local guis: { [Instance]: boolean } = {} -- все экраны и вывески: Ui.speak меняет на них язык
local function new(class: string, props: Props, parent: Instance?): any
	local o = Instance.new(class) :: any
	if class == "ScreenGui" or class == "BillboardGui" or class == "SurfaceGui" or class == "ProximityPrompt" then
		o.AutoLocalize = Ui.auto -- иначе Roblox переводит сам, без спроса
		guis[o] = true
		o.Destroying:Once(function()
			guis[o] = nil
		end)
	end
	for key, value in props do
		o[key] = value
	end
	o.Parent = parent
	return o
end
Ui.new = new

function Ui.box(parent: Instance?, x: UDim2, size: UDim2, anchor: Vector2?): Frame
	return new("Frame", { BackgroundTransparency = 1, Position = x, Size = size, AnchorPoint = anchor or Vector2.zero, BorderSizePixel = 0 }, parent)
end

-- Плита из двух картинок: кант с кромкой и заливка. У плиты тянется середина, спилы на углах остаются своего размера.
local SLAB: { [string]: { rim: string, fill: string, slice: Rect?, lip: number } } = {
	win = { rim = "76591759000165", fill = "100135305110868", slice = Rect.new(66, 66, 90, 90), lip = 11 },
	plank = { rim = "83889294182256", fill = "96206472713547", slice = Rect.new(34, 34, 58, 58), lip = 6 },
	chip = { rim = "118707564258023", fill = "133457526777392", slice = Rect.new(24, 24, 48, 48), lip = 5 },
	card = { rim = "81185335740424", fill = "140687586796716", slice = Rect.new(42, 42, 66, 66), lip = 7 },
	octo = { rim = "73494392305010", fill = "122116121316054", lip = 10 },
	world = { rim = "110152859194742", fill = "81536075520466", lip = 6 }, -- вывеска в самом мире, тянется целиком
}
-- Плоские, без канта: вкладки, поля ввода, счётчики.
local FLAT: { [string]: { id: string, slice: Rect } } = { flat = { id = "140435208816768", slice = Rect.new(22, 22, 42, 42) }, slot = { id = "84631636192691", slice = Rect.new(14, 14, 34, 34) } }
local PIC: { [string]: { id: string } } = {
	rays = { id = "121914129459713" }, slant = { id = "122942269437001" }, check = { id = "101085508371800" }, cross = { id = "134452176419900" }, bolt = { id = "128830108004613" }, arrow = { id = "91332690036078" }, rush = { id = "127786935505589" }, shield = { id = "98796489388769" }, magnet = { id = "138944604848032" }, lock = { id = "133401741033881" }, gear = { id = "134012873229324" },
	note = { id = "86569125213415" },
	speaker = { id = "133733478182279" },
	globe = { id = "107056088721291" },
	coin = { id = "140111629913533" }, egg = { id = "100166870271169" },
}
-- Знак или плоская плашка. Знаки красятся color, цветные картинки оставляем белыми.
function Ui.pic(parent: Instance?, name: string, pos: UDim2, size: UDim2, color: Color3?, anchor: Vector2?): ImageLabel
	local flat = FLAT[name]
	local o = new("ImageLabel", { BackgroundTransparency = 1, Image = "rbxassetid://" .. (if flat then flat.id else PIC[name].id), ImageColor3 = color or Ui.WHITE, Position = pos, Size = size, AnchorPoint = anchor or Vector2.zero, ScaleType = Enum.ScaleType.Fit }, parent)
	if flat then
		o.ScaleType, o.SliceCenter, o.SliceScale = Enum.ScaleType.Slice, flat.slice, 0.5
	end
	return o
end

local function slab(class: string, parent: Instance?, kind: string, pos: UDim2, size: UDim2, color: Color3, anchor: Vector2?): any
	local s = SLAB[kind]
	local root = new(class, { BackgroundTransparency = 1, Image = "rbxassetid://" .. s.rim, Position = pos, Size = size, AnchorPoint = anchor or Vector2.zero }, parent)
	local fill = new("ImageLabel", { Name = "Fill", BackgroundTransparency = 1, Image = "rbxassetid://" .. s.fill, ImageColor3 = color, Size = UDim2.fromScale(1, 1), ZIndex = 0 }, root)
	for _, o in { root, fill } do
		if s.slice then
			o.ScaleType, o.SliceCenter, o.SliceScale = Enum.ScaleType.Slice, s.slice, 0.5
		end
	end
	return root
end
-- Карточка с кантом. kind: card, plank, chip; без него размер решает сам. Содержимое кладётся прямо в неё, снизу lip точек кромки.
function Ui.panel(parent: Instance?, pos: UDim2, size: UDim2, color: Color3, anchor: Vector2?, kind: string?): ImageLabel
	local h = if size.Y.Scale == 0 then size.Y.Offset else 999
	return slab("ImageLabel", parent, kind or (if h < 56 then "chip" elseif h < 100 then "plank" else "card"), pos, size, color, anchor)
end
function Ui.paint(o: Instance, color: Color3)
	(o:FindFirstChild("Fill") :: ImageLabel).ImageColor3 = color
end

-- Лучи внутри карточки, расходятся от точки at. Кладутся сразу после карточки, под остальное.
-- Угол плиты срезан, поэтому лучи со всех сторон отступают на половину среза: иначе светлые квадратики торчат за углы. cut: срез, у окна 31 точка, у карточки 19.
function Ui.rays(parent: Instance, at: UDim2, strength: number?, cut: number?): ImageLabel
	local c = math.ceil((cut or 19) / 2)
	local clip = Ui.box(parent, UDim2.fromOffset(c, c), UDim2.new(1, -c * 2, 1, -c * 2 - (if cut then 11 else 7)))
	clip.ClipsDescendants = true
	return new("ImageLabel", { BackgroundTransparency = 1, Image = "rbxassetid://" .. PIC.rays.id, ImageTransparency = 1 - (strength or 0.16), Position = at, Size = UDim2.fromOffset(1500, 1500), AnchorPoint = Vector2.new(0.5, 0.5) }, clip)
end

-- Наклейка: зверь, яйцо, сани или вещь с белым кантом. Для зверя имя вида «storm_wolf.gold».
function Ui.sticker(parent: Instance?, name: string, pos: UDim2, size: UDim2, anchor: Vector2?): ImageLabel
	local at = Stickers.at[name] or Stickers.at[string.gsub(name, "%.%w+$", ".normal")]
	return new("ImageLabel", {
		BackgroundTransparency = 1, Image = if at then "rbxassetid://" .. Stickers.pages[at[1]] else "", ImageRectOffset = if at then Vector2.new(at[2], at[3]) else Vector2.zero, ImageRectSize = Vector2.new(Stickers.CELL, Stickers.CELL),
		Position = pos, Size = size, AnchorPoint = anchor or Vector2.new(0.5, 0.5), ScaleType = Enum.ScaleType.Fit,
	}, parent)
end

-- На светлом текст чернильный, на остальном белый с чернильной обводкой.
function Ui.light(color: Color3): boolean
	return color.R * 0.3 + color.G * 0.59 + color.B * 0.11 > 0.8
end
type TextOpt = { anchor: Vector2?, color: Color3?, align: Enum.TextXAlignment?, wrap: boolean?, over: boolean?, top: boolean?, plain: boolean?, raw: boolean? }
-- Перевод Roblox бывает длиннее нашей строки: размер убавляется, пока строка не влезет.
local function squeeze(label: TextLabel)
	local full, now, last, busy = label.TextSize, label.TextSize, Vector2.zero, false
	local function fit()
		if busy or label.TextBounds == last or label.AbsoluteSize.X < 1 or label.TextScaled then
			return
		end
		if label.TextSize ~= now then
			full = label.TextSize -- размер сменила сама игра
		end
		busy = true -- смена размера зовёт сюда же: без отметки вызовы вкладывались один в другой до предела Roblox
		label.TextSize = full
		while not label.TextFits and label.TextSize > 9 do
			label.TextSize -= 1
		end
		now, last, busy = label.TextSize, label.TextBounds, false
	end
	label:GetPropertyChangedSignal("TextBounds"):Connect(fit)
end
-- plain: без обводки. raw: имя игрока, не переводится. over: поверх игры, обводка толще. Мельче 11 пикселей на экране не читается: на телефоне мелкие строки крупнее.
local least = 0
function Ui.text(parent: Instance?, text: string, pos: UDim2, size: UDim2, px: number, o: TextOpt?): TextLabel
	local opt: any = o or {}
	px = math.max(px, least)
	local label = new("TextLabel", {
		BackgroundTransparency = 1, Position = pos, Size = size, AnchorPoint = opt.anchor or Vector2.zero, Text = text, TextSize = px, FontFace = FACE,
		TextColor3 = opt.color or Ui.WHITE, TextXAlignment = opt.align or Enum.TextXAlignment.Center, TextWrapped = opt.wrap == true,
		TextYAlignment = if opt.top then Enum.TextYAlignment.Top else Enum.TextYAlignment.Center,
	}, parent)
	new("UIStroke", { Thickness = math.clamp(px / (if opt.over then 8 else 10), 1.4, 6), Color = Ui.INK, ApplyStrokeMode = Enum.ApplyStrokeMode.Contextual, Enabled = opt.color ~= Ui.INK and not opt.plain }, label)
	if opt.raw then
		label.AutoLocalize = false
	elseif Ui.auto then
		squeeze(label)
	end
	return label
end

-- «Сейчас → станет»: старое число белым, новое жёлтым, между ними стрелка. width: сколько места на всё.
function Ui.change(parent: Instance?, now: string, next: string?, x: number, y: number, width: number, px: number): TextLabel
	local gap = px * 1.15
	px = Ui.fitpx(now .. (next or ""), width - (if next then gap else 0), math.max(px, least), true)
	local label = Ui.text(parent, now, UDim2.fromOffset(x, y), UDim2.fromOffset(width, px * 1.4), px, { align = Enum.TextXAlignment.Left })
	if next then
		x += Ui.wide(now, px)
		Ui.pic(parent, "arrow", UDim2.fromOffset(x + gap / 2, y + px * 0.7), UDim2.fromOffset(px * 0.8, px * 0.8), nil, Vector2.new(0.5, 0.5))
		Ui.text(parent, next, UDim2.fromOffset(x + gap, y), UDim2.fromOffset(width, px * 1.4), px, { align = Enum.TextXAlignment.Left, color = Ui.C.yellow })
	end
	return label
end

-- Заголовок из отдельных букв, каждая чуть повёрнута: как набранный вручную. Возвращает и ширину.
local TILT, HOP = { -4, 3, -2, 4, -3, 2 }, { 0, -2, 1, -1, 2 }
function Ui.title(parent: Instance?, text: string, pos: UDim2, px: number, anchor: Vector2?): (Frame, number)
	local wide = Ui.wide(text, px)
	local box = Ui.box(parent, pos, UDim2.fromOffset(wide, px), anchor)
	box.Name = "Title"
	box:SetAttribute("Text", text)
	box:SetAttribute("Px", px)
	if Ui.auto then
		Ui.text(box, text, UDim2.new(), UDim2.fromScale(1, 1), px, { align = Enum.TextXAlignment.Left }) -- переводчику нужна строка целиком
		return box, wide
	end
	local x, i = 0, 0
	for _, code in utf8.codes(text) do
		local letter = utf8.char(code)
		local w = Ui.wide(letter, px)
		i += 1
		local label = Ui.text(box, letter, UDim2.fromOffset(x + w / 2, px / 2 + HOP[i % 5 + 1] * px / 60), UDim2.fromOffset(w + 8, px), px, { anchor = Vector2.new(0.5, 0.5) })
		label.Rotation = TILT[i % 6 + 1]
		x += w
	end
	return box, wide
end

-- Язык сменили посреди игры. turn: строка старого языка на новом или nil, если она не наша. auto: экран переводит Roblox.
function Ui.speak(auto: boolean, turn: (string) -> string?)
	local fresh = auto and not Ui.auto
	Ui.auto = auto
	for g in guis do
		(g :: any).AutoLocalize = auto
		for _, o in g:GetDescendants() do
			if o.Name == "Title" and o:GetAttribute("Text") then
				local text, px, at, anchor, parent = turn(o:GetAttribute("Text") :: string) or o:GetAttribute("Text") :: string, o:GetAttribute("Px") :: number, (o :: Frame).Position, (o :: Frame).AnchorPoint, o.Parent
				local was = (o :: Frame).Size.X.Offset
				o:Destroy()
				Ui.title(parent, text, at, math.min(px, Ui.fitpx(text, math.max(was, 200), px, true)), anchor)
			elseif o:IsA("TextLabel") and o.AutoLocalize and o.Text ~= "" and not (o.Parent and o.Parent.Name == "Title") then
				local text = turn(o.Text)
				if text and text ~= o.Text then
					local px = (o:GetAttribute("Px") :: number?) or o.TextSize
					o:SetAttribute("Px", px)
					local wide = if o.Size.X.Offset > 20 then o.Size.X.Offset else o.AbsoluteSize.X / math.max(0.01, if o.TextBounds.Y > 0 then o.TextBounds.Y / o.TextSize else 1)
					o.Text, o.TextSize = text, if wide > 20 then Ui.fitpx(text, wide, px, not o.TextWrapped) else px
				end
				if fresh then
					squeeze(o)
				end
			end
		end
	end
end

function Ui.tween(o: Instance, t: number, props: Props, style: Enum.EasingStyle?, dir: Enum.EasingDirection?): Tween?
	if Env.test then
		for key, value in props do
			(o :: any)[key] = value
		end
		return nil
	end
	local tw = TweenService:Create(o, TweenInfo.new(t, style or Enum.EasingStyle.Back, dir or Enum.EasingDirection.Out), props)
	tw:Play()
	return tw
end

function Ui.scale(o: Instance, s: number?): UIScale
	return new("UIScale", { Scale = s or 1 }, o)
end

export type Button = { frame: ImageButton, label: TextLabel, right: TextLabel, scale: UIScale, set: (color: Color3) -> () }
type ButtonOpt = { anchor: Vector2?, px: number?, coin: boolean?, align: Enum.TextXAlignment?, pic: string?, quiet: boolean?, press: boolean? }
-- Кнопка-плита. right: вторая надпись у правого края, цена. pic: вид плиты. quiet: без проседания, для карточек.
function Ui.button(parent: Instance?, text: string, pos: UDim2, size: UDim2, color: Color3, onClick: () -> (), o: ButtonOpt?): Button
	local opt: any = o or {}
	local kind = opt.pic or (if size.Y.Offset < 56 then "chip" else "plank")
	local b = slab("ImageButton", parent, kind, pos, size, color, opt.anchor)
	b.AutoButtonColor = false
	local px = opt.px or 24
	local face = Ui.box(b, UDim2.new(), UDim2.new(1, 0, 1, -SLAB[kind].lip))
	face.Name = "Face"
	local label = Ui.text(face, text, UDim2.fromOffset(14, 0), UDim2.new(1, -28, 1, 0), px, { align = opt.align })
	local right = Ui.text(face, "", UDim2.fromOffset(14, 0), UDim2.new(1, -28, 1, 0), px, { align = Enum.TextXAlignment.Right })
	if opt.coin then
		-- Число и монета стоят парой по центру.
		local w = Ui.wide(text, px)
		label.Position = UDim2.fromOffset(-px * 0.6, 0)
		label.Size = UDim2.fromScale(1, 1)
		Ui.sticker(face, "coin", UDim2.new(0.5, w / 2 - px * 0.6 + 5, 0.5, 0), UDim2.fromOffset(px * 1.5, px * 1.5), Vector2.new(0, 0.5))
	end
	local function set(c: Color3)
		Ui.paint(b, c)
		for _, t in { label, right } do
			t.TextColor3 = if Ui.light(c) then Ui.INK else Ui.WHITE;
			(t:FindFirstChildOfClass("UIStroke") :: UIStroke).Enabled = not Ui.light(c)
		end
	end
	set(color)
	local scale = Ui.scale(b)
	local last = 0
	local run: thread? = nil
	if not opt.quiet then
		b.MouseEnter:Connect(function()
			Ui.tween(scale, 0.12, { Scale = 1.04 }, Enum.EasingStyle.Quad)
		end)
		b.MouseLeave:Connect(function()
			Ui.tween(scale, 0.12, { Scale = 1 }, Enum.EasingStyle.Quad)
		end)
		b.MouseButton1Down:Connect(function()
			Ui.tween(scale, 0.06, { Scale = 0.93 }, Enum.EasingStyle.Quad)
		end)
	end
	-- press: кнопка езды, действует от касания, а не когда палец подняли. Activated после него лишний, один он приходит с геймпада.
	if opt.press then
		local held = false
		b.InputBegan:Connect(function(input: InputObject)
			if input.UserInputType == Enum.UserInputType.Touch and input.UserInputState == Enum.UserInputState.Begin or input.UserInputType == Enum.UserInputType.MouseButton1 then
				held = true
				onClick()
			end
		end)
		b.Activated:Connect(function()
			Ui.tween(scale, 0.25, { Scale = 1 })
			if not held then
				onClick()
			end
			held = false
		end)
		return { frame = b, label = label, right = right, scale = scale, set = set }
	end
	-- onClick не вызывается чаще 5 раз в секунду и пока прошлое нажатие ждёт ответа сервера.
	b.Activated:Connect(function()
		Ui.tween(scale, 0.25, { Scale = 1 })
		if os.clock() - last < 0.2 or run and coroutine.status(run) ~= "dead" then
			return
		end
		last = os.clock()
		Sound.play("click")
		run = task.spawn(onClick)
	end)
	return { frame = b, label = label, right = right, scale = scale, set = set }
end

-- Кнопка, которую нечаянно не нажать: первое нажатие переспрашивает, действует второе. Молчат дольше, и вопрос снят.
function Ui.sure(parent: Instance?, text: string, ask: string, pos: UDim2, size: UDim2, onClick: () -> (), o: ButtonOpt?): Button
	local asked = -9
	local b: Button
	b = Ui.button(parent, text, pos, size, Ui.C.slate, function()
		local since = os.clock() - asked
		if since > Ui.SURE then
			asked = os.clock()
			b.label.Text = ask
			b.set(Ui.C.red)
			task.delay(Ui.SURE, function()
				if os.clock() - asked >= Ui.SURE then
					b.label.Text = text
					b.set(Ui.C.slate)
				end
			end)
		elseif since > 0.35 then -- двойной тычок вопросом не считается
			asked = -9
			b.label.Text = text
			b.set(Ui.C.slate)
			onClick()
		end
	end, o)
	return b
end
Ui.SURE = 2.5

-- Полоса: чернильное ложе, внутри заливка. Возвращает ложе и заливку, ширина заливки в долях.
function Ui.bar(parent: Instance?, pos: UDim2, size: UDim2, color: Color3, anchor: Vector2?): (Frame, Frame)
	local back = new("Frame", { BackgroundColor3 = Ui.INK, Position = pos, Size = size, AnchorPoint = anchor or Vector2.zero, BorderSizePixel = 0 }, parent)
	new("UICorner", { CornerRadius = UDim.new(0, 4) }, back)
	local bed = Ui.box(back, UDim2.fromOffset(2, 2), UDim2.new(1, -4, 1, -4))
	local fill = new("Frame", { BackgroundColor3 = color, Size = UDim2.fromScale(0, 1), BorderSizePixel = 0 }, bed)
	new("UICorner", { CornerRadius = UDim.new(0, 3) }, fill)
	return back, fill
end

-- Бирка с подписью: редкость, «готово», «новое». tilt поворачивает, как наклеенную от руки.
function Ui.tag(parent: Instance?, text: string, pos: UDim2, px: number, color: Color3, anchor: Vector2?, tilt: number?): ImageLabel
	px = math.max(px, least)
	local f = Ui.panel(parent, pos, UDim2.fromOffset(Ui.wide(text, px) + px * 1.4, px * 1.5 + 10), color, anchor, "chip")
	f.Rotation = tilt or 0
	Ui.text(f, text, UDim2.new(), UDim2.new(1, 0, 1, -5), px, if Ui.light(color) then { color = Ui.INK } else nil)
	return f
end

-- Кружок с числом: сколько ждёт. Жёлтый, стоит на углу.
function Ui.badge(parent: Instance?, pos: UDim2, px: number): (ImageLabel, TextLabel)
	local f = Ui.panel(parent, pos, UDim2.fromOffset(px * 1.6, px * 1.6 + 4), Ui.C.yellow, Vector2.new(0.5, 0.5), "chip")
	return f, Ui.text(f, "", UDim2.new(), UDim2.new(1, 0, 1, -4), px, { color = Ui.INK })
end

-- Окно: цветная шапка, белая полоса, тело с лучами. Возвращает плиту; шапка высотой HEAD.
Ui.HEAD = 76
-- k: во сколько раз крупнее общего масштаба (Ui.fill, Ui.room).
function Ui.sheet(parent: Instance?, pos: UDim2, size: UDim2, head: Color3?, color: Color3?, k: number?): ImageLabel
	local f = slab("ImageLabel", parent, "win", pos, size, color or Ui.C.cyan, Vector2.new(0.5, 0.5))
	f.Active = true -- нажатие по листу не уходит в гнездо, которое стоит за ним
	Ui.rays(f, UDim2.fromScale(0.5, 0.5), 0.12, 31)
	if head then
		local cap = Ui.box(f, UDim2.new(), UDim2.new(1, 0, 0, Ui.HEAD))
		cap.ClipsDescendants = true
		local top = new("ImageLabel", { Name = "Cap", BackgroundTransparency = 1, Image = "rbxassetid://" .. SLAB.win.fill, ImageColor3 = head, Size = UDim2.new(1, 0, 0, size.Y.Offset), ScaleType = Enum.ScaleType.Slice, SliceCenter = SLAB.win.slice, SliceScale = 0.5 }, cap)
		top.ZIndex = 0
		new("Frame", { BackgroundColor3 = Ui.WHITE, BorderSizePixel = 0, Position = UDim2.fromOffset(6, Ui.HEAD), Size = UDim2.new(1, -12, 0, 6) }, f)
	end
	local full = k or 1
	if not Env.test then
		Ui.tween(Ui.scale(f, 0.7 * full), 0.28, { Scale = full })
	elseif full ~= 1 then
		Ui.scale(f, full)
	end
	return f
end

function Ui.scroll(parent: Instance?, pos: UDim2, size: UDim2): ScrollingFrame
	return new("ScrollingFrame", {
		BackgroundTransparency = 1, Position = pos, Size = size, CanvasSize = UDim2.new(), AutomaticCanvasSize = Enum.AutomaticSize.Y, BorderSizePixel = 0,
		ScrollBarThickness = 12, ScrollBarImageColor3 = Ui.INK, ScrollingDirection = Enum.ScrollingDirection.Y,
	}, parent)
end

-- Длина списка числом. Сама Roblox меряет и лучи под карточками, обрезанные рамкой: ниже последнего ряда листалось пустое место.
function Ui.long(list: ScrollingFrame, tall: number)
	list.AutomaticCanvasSize, list.CanvasSize = Enum.AutomaticSize.None, UDim2.fromOffset(0, tall)
end

function Ui.grid(parent: Instance, cell: UDim2, gap: number)
	new("UIGridLayout", { CellSize = cell, CellPadding = UDim2.fromOffset(gap, gap), SortOrder = Enum.SortOrder.LayoutOrder, HorizontalAlignment = Enum.HorizontalAlignment.Left }, parent)
	new("UIPadding", { PaddingTop = UDim.new(0, 10), PaddingBottom = UDim.new(0, 10), PaddingRight = UDim.new(0, 12) }, parent)
end
function Ui.list(parent: Instance, gap: number)
	new("UIListLayout", { Padding = UDim.new(0, gap), SortOrder = Enum.SortOrder.LayoutOrder, HorizontalAlignment = Enum.HorizontalAlignment.Left }, parent)
	new("UIPadding", { PaddingTop = UDim.new(0, 10), PaddingBottom = UDim.new(0, 10), PaddingRight = UDim.new(0, 12) }, parent)
end

-- Экран с общим масштабом: 720 по высоте = 1. На телефоне элементы крупнее относительно экрана.
-- Второй кадр начинается под полосой Roblox: там всё, что прижато к верху.
local screens: { { frame: Frame, scale: UIScale, safe: Frame } } = {}
function Ui.screen(name: string, order: number): (Frame, Frame)
	local gui = new("ScreenGui", { Name = name, ResetOnSpawn = false, IgnoreGuiInset = true, DisplayOrder = order, ZIndexBehavior = Enum.ZIndexBehavior.Sibling }, Env.gui)
	local frame = Ui.box(gui, UDim2.fromScale(0.5, 0.5), UDim2.fromScale(1, 1), Vector2.new(0.5, 0.5))
	local safe = Ui.box(frame, UDim2.new(), UDim2.fromScale(1, 1))
	table.insert(screens, { frame = frame, scale = Ui.scale(frame), safe = safe })
	Ui.fit()
	return frame, safe
end
local function factor(): number
	local view = Env.view()
	return math.clamp(math.min(view.Y / 720, view.X / 1180), 0.5, 1.6)
end
-- Телефон: всё мельче вполовину, поэтому кнопки и мелкие строки берут крупнее.
function Ui.phone(): boolean
	return factor() < 0.7
end
-- Экран без выреза камеры.
local function screen(): Vector2
	return if Env.test or #screens == 0 then Env.view() else (screens[1].frame.Parent :: ScreenGui).AbsoluteSize
end
-- На телефоне лист занимает весь экран. Во сколько раз его увеличить, чтобы он влез целиком. На большом экране 1.
-- always: почти во весь экран и там.
function Ui.fill(w: number, h: number, always: boolean?): number
	local view = screen()
	return if always or Ui.phone() then math.min((view.X - 24) / w, (view.Y - 12) / h) / factor() else 1
end
-- Окно на телефоне: ширина и высота листа в его точках, увеличение и на сколько точек экрана середина ниже середины экрана.
-- Стоит под полосой Roblox, по бокам виден лагерь. Высота листа 470, ширина до 1040: на это рассчитаны карточки. wide: листу нужно шире.
function Ui.room(wide: boolean?): (number, number, number, number)
	local view = screen()
	local bar = if Env.test then 58 else GuiService:GetGuiInset().Y
	local h = view.Y - bar - 8
	local z = math.min(h / 470, (view.X - 24) / 1000)
	return if wide then math.clamp((view.X - 60) / z, 1000, 1160) else math.min(1040, (view.X - 24) / z), h / z, z / factor(), (bar - 2) / 2 / factor()
end
-- Самая мелкая строка внутри увеличенного листа. Без k: как на всём экране.
function Ui.least(k: number?)
	least = math.ceil(if k then 13 / (factor() * k) else 11 / factor())
end
function Ui.fit()
	local s = factor()
	Ui.least()
	local top = (if Env.test then 58 else GuiService:GetGuiInset().Y) / s
	for _, row in screens do
		row.scale.Scale = s
		row.frame.Size = UDim2.fromScale(1 / s, 1 / s)
		row.safe.Position = UDim2.fromOffset(0, top)
		row.safe.Size = UDim2.new(1, 0, 1, -top)
	end
end

-- Картинка питомца: модель внутри ViewportFrame.
function Ui.model(parent: Instance, rig: any, pos: UDim2, size: UDim2, anchor: Vector2?): ViewportFrame
	local view = new("ViewportFrame", { BackgroundTransparency = 1, Position = pos, Size = size, AnchorPoint = anchor or Vector2.new(0.5, 0.5), Ambient = Color3.fromRGB(205, 200, 200), LightColor = Color3.new(1, 1, 1), LightDirection = Vector3.new(-0.6, -1, 0.7) }, parent)
	rig.model.Parent = view
	local cam = Instance.new("Camera")
	cam.FieldOfView = 30
	-- Рамка по костям в нынешней позе, у предмета без костей по его размеру.
	local lo, hi = Vector3.one * 1e6, Vector3.one * -1e6
	for _, bone in rig.model:GetDescendants() do
		if bone:IsA("Bone") then
			local at = bone.TransformedWorldCFrame.Position
			lo, hi = lo:Min(at), hi:Max(at)
		end
	end
	local s = rig.size
	if lo.X > hi.X then
		lo, hi = Vector3.new(-s.X / 2, 0, -s.Z / 2), Vector3.new(s.X / 2, s.Y, s.Z / 2)
	else
		-- Тело выступает за кости на столько же, на сколько меш лепки шире её скелета.
		local a, b = Vector3.one * 1e6, Vector3.one * -1e6
		for _, node in rig.nodes do
			if node.home then
				a, b = a:Min(node.home), b:Max(node.home)
			end
		end
		local flesh = (((rig.full or s) - (b - a)) * Vector3.new(0.3, 0.45, 0.3)):Max(Vector3.new(0.1, 0.12, 0.1) * s.Y)
		lo, hi = lo - flesh, hi + flesh
	end
	local mid, half = (lo + hi) / 2, (hi - lo) / 2
	local back = Vector3.new(-0.45, 0.2, -0.87).Unit
	local wide = half.X * 0.89 + half.Z * 0.46
	local tall = half.Y + (half.X + half.Z) * 0.12
	-- Размах крыльев может слегка выйти за край: важнее крупное тело.
	local reach = math.max(tall, wide * 0.86)
	cam.CFrame = CFrame.lookAt(mid + back * (reach / math.tan(math.rad(15)) + half.Z * 0.8), mid)
	cam.Parent = view
	view.CurrentCamera = cam
	return view
end

-- Кубок наклейкой: белый кант, под ним золото. size: высота. ink: ещё и чернильная обводка, для золотой карточки.
function Ui.cup(parent: Instance, pos: UDim2, size: number, ink: boolean?): Frame
	local box = Ui.box(parent, pos, UDim2.fromOffset(size, size), Vector2.new(0.5, 0.5))
	local function piece(x: number, y: number, w: number, h: number, round: number, color: Color3, grow: number, z: number)
		local f = Ui.new("Frame", { BackgroundColor3 = color, BorderSizePixel = 0, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(x, y), Size = UDim2.new(w, grow, h, grow), ZIndex = z }, box)
		Ui.new("UICorner", { CornerRadius = UDim.new(round, 0) }, f)
	end
	local rim = math.max(6, size * 0.12)
	if ink then
		for _, r in { { 0.23, 0.27, 0.36, 0.32, 0.5 }, { 0.77, 0.27, 0.36, 0.32, 0.5 }, { 0.5, 0.29, 0.54, 0.42, 0.3 }, { 0.5, 0.17, 0.54, 0.2, 0.12 }, { 0.5, 0.6, 0.13, 0.32, 0.2 }, { 0.5, 0.83, 0.46, 0.15, 0.25 } } do
			piece(r[1], r[2], r[3], r[4], r[5], Ui.INK, rim + 7, 0)
		end
	end
	for z, row in { { Ui.WHITE, rim }, { Ui.C.gold, 0 } } :: { { any } } do
		for side = -1, 1, 2 do -- ручки: кольца, середину закрывает чаша
			piece(0.5 + side * 0.27, 0.27, 0.36, 0.32, 0.5, row[1], row[2], z)
		end
		piece(0.5, 0.29, 0.54, 0.42, 0.3, row[1], row[2], z + 2)
		piece(0.5, 0.17, 0.54, 0.2, 0.12, row[1], row[2], z + 2)
		piece(0.5, 0.6, 0.13, 0.32, 0.2, row[1], row[2], z + 2)
		piece(0.5, 0.83, 0.46, 0.15, 0.25, row[1], row[2], z + 2)
	end
	for side = -1, 1, 2 do
		piece(0.5 + side * 0.32, 0.27, 0.14, 0.15, 0.5, Ui.WHITE, 0, 2)
	end
	piece(0.36, 0.25, 0.08, 0.2, 0.5, Ui.C.yellow, 0, 5)
	return box
end

return Ui
