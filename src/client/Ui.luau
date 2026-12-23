--!strict
-- Набор интерфейса. Экран сделан из того же, что и лагерь: доски с неровно спиленными углами, вырезанные буквы, верёвки.
-- Цвет сплошной, без градиентов, бликов и обводок. Картинки рисует tools/ui/draw.py: белые, красятся ImageColor3.
-- Размеры заданы для экрана высотой 720; общий UIScale подгоняет их под экран.
local TweenService = game:GetService("TweenService")
local TextService = game:GetService("TextService")
local GuiService = game:GetService("GuiService")
local Env = require(script.Parent.Env)
local Sound = require(script.Parent.Sound)

local Ui = {}
local hex = Color3.fromHex
Ui.INK = hex("33261E")
Ui.DIM = hex("8A7254") -- второстепенное на берёзе
Ui.CREAM = hex("FFF6E4")
Ui.WHITE = Color3.new(1, 1, 1)
Ui.C = {
	red = hex("C6403A"), blue = hex("2F6AA8"), green = hex("4E8A3E"), gold = hex("D9962B"), timber = hex("5B4030"),
	bark = hex("B9A885"), card = hex("DECFA8"), pale = hex("F8F0DD"), track = hex("C7B48C"),
}
-- Редкость: обычный, редкий, эпический, легендарный, тайный.
Ui.RANK = { hex("7E8A99"), hex("2F7FC4"), hex("8A4BC4"), hex("D8871A"), hex("C72F63") }

-- Буквы вырезаны, как на указателе. В Denk One нет кириллицы, русский набран Oswald.
local font = { face = Font.new("rbxasset://fonts/families/DenkOne.json"), measure = Enum.Font.DenkOne, wide = 1 }
function Ui.russian()
	font = { face = Font.new("rbxasset://fonts/families/Oswald.json", Enum.FontWeight.Bold), measure = Enum.Font.Oswald, wide = 1.14 } -- жирный шире измеряемого
end
function Ui.font(): Font
	return font.face
end
-- Ширина строки в точках.
function Ui.wide(text: string, px: number): number
	return TextService:GetTextSize(text, px, font.measure, Vector2.new(4000, 200)).X * font.wide
end

type Props = { [string]: any }
local function new(class: string, props: Props, parent: Instance?): any
	local o = Instance.new(class) :: any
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

-- Картинки: у доски тянется середина, спилы на углах остаются своего размера.
local PIC: { [string]: { id: string, slice: Rect? } } = {
	plank = { id = "89042047453590", slice = Rect.new(36, 28, 196, 160) }, chip = { id = "78929156413329", slice = Rect.new(20, 16, 98, 72) },
	card = { id = "125366415560550", slice = Rect.new(28, 24, 204, 174) }, slot = { id = "102893039965897", slice = Rect.new(12, 12, 64, 50) },
	station = { id = "102521752333325" }, arrow = { id = "123183752141684", slice = Rect.new(24, 57, 264, 59) }, octo = { id = "70537850546371" }, sheet = { id = "107236690557897" },
	burst = { id = "103017627805730" }, check = { id = "140150473964567" }, cross = { id = "114246351851416" }, rope = { id = "121172024560712" },
	coin = { id = "140111629913533" }, egg = { id = "100166870271169" },
	rush = { id = "111394956913212" }, shield = { id = "112867281608218" }, magnet = { id = "137723814050057" }, bo = { id = "119907473148120" },
}
function Ui.pic(parent: Instance?, name: string, pos: UDim2, size: UDim2, color: Color3?, anchor: Vector2?): ImageLabel
	local pic = PIC[name]
	local o = new("ImageLabel", { BackgroundTransparency = 1, Image = "rbxassetid://" .. pic.id, ImageColor3 = color or Ui.WHITE, Position = pos, Size = size, AnchorPoint = anchor or Vector2.zero }, parent)
	if pic.slice then
		o.ScaleType, o.SliceCenter, o.SliceScale = Enum.ScaleType.Slice, pic.slice, 0.5
	elseif name == "rope" then
		o.ScaleType, o.TileSize = Enum.ScaleType.Tile, UDim2.fromOffset(12, 24)
	elseif name ~= "sheet" then
		o.ScaleType = Enum.ScaleType.Fit
	end
	return o
end

-- Плоская дощечка под содержимое. Мелкие детали берут картинку с мелкими спилами.
function Ui.panel(parent: Instance?, pos: UDim2, size: UDim2, color: Color3, anchor: Vector2?): ImageLabel
	local small = size.Y.Scale == 0 and size.Y.Offset > 0 and size.Y.Offset < 60
	return Ui.pic(parent, if small then "slot" else "card", pos, size, color, anchor)
end

type TextOpt = { anchor: Vector2?, color: Color3?, align: Enum.TextXAlignment?, wrap: boolean?, over: boolean?, top: boolean? }
-- over: текст прямо поверх игры, светлый с мягкой тенью вокруг букв.
-- Мельче 11 пикселей на экране не читается: на телефоне мелкие строки крупнее.
local least = 0
function Ui.text(parent: Instance?, text: string, pos: UDim2, size: UDim2, px: number, o: TextOpt?): TextLabel
	local opt: any = o or {}
	px = math.max(px, least)
	local label = new("TextLabel", {
		BackgroundTransparency = 1, Position = pos, Size = size, AnchorPoint = opt.anchor or Vector2.zero, Text = text, TextSize = px, FontFace = font.face,
		TextColor3 = opt.color or (if opt.over then Ui.CREAM else Ui.INK), TextXAlignment = opt.align or Enum.TextXAlignment.Center, TextWrapped = opt.wrap == true,
		TextYAlignment = if opt.top then Enum.TextYAlignment.Top else Enum.TextYAlignment.Center,
	}, parent)
	if opt.over then
		new("UIStroke", { Thickness = math.clamp(px / 13, 1.6, 3.5), Color = hex("2A1C14"), Transparency = 0.35, ApplyStrokeMode = Enum.ApplyStrokeMode.Contextual }, label)
	end
	return label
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
type ButtonOpt = { anchor: Vector2?, px: number?, coin: boolean?, align: Enum.TextXAlignment?, pic: string?, quiet: boolean? }
-- Кнопка-дощечка. right — вторая надпись у правого края: цена. quiet — без звука и без проседания, для карточек.
function Ui.button(parent: Instance?, text: string, pos: UDim2, size: UDim2, color: Color3, onClick: () -> (), o: ButtonOpt?): Button
	local opt: any = o or {}
	local name = opt.pic or (if size.Y.Offset < 58 then "chip" else "plank")
	local pic = PIC[name]
	local lip = if name == "chip" then 4 elseif name == "card" or name == "slot" then 0 elseif name == "octo" then 9 else 6
	local b = new("ImageButton", { BackgroundTransparency = 1, Image = "rbxassetid://" .. pic.id, ImageColor3 = color, Position = pos, Size = size, AnchorPoint = opt.anchor or Vector2.zero, AutoButtonColor = false }, parent)
	if pic.slice then
		b.ScaleType, b.SliceCenter, b.SliceScale = Enum.ScaleType.Slice, pic.slice, 0.5
	end
	local px = opt.px or 24
	local face = Ui.box(b, UDim2.new(), UDim2.new(1, 0, 1, -lip))
	local label = Ui.text(face, text, UDim2.fromOffset(14, 0), UDim2.new(1, -28, 1, 0), px, { color = Ui.CREAM, align = opt.align })
	local right = Ui.text(face, "", UDim2.fromOffset(14, 0), UDim2.new(1, -28, 1, 0), px, { color = Ui.CREAM, align = Enum.TextXAlignment.Right })
	if opt.coin then
		-- Число и монета стоят парой по центру.
		local w = Ui.wide(text, px)
		label.Position = UDim2.fromOffset(-px * 0.6, 0)
		label.Size = UDim2.fromScale(1, 1)
		Ui.pic(face, "coin", UDim2.new(0.5, w / 2 - px * 0.6 + 6, 0.5, 0), UDim2.fromOffset(px * 1.25, px * 1.25), nil, Vector2.new(0, 0.5))
	end
	local scale = Ui.scale(b)
	local last = 0
	local run: thread? = nil
	if not opt.quiet then
		b.MouseEnter:Connect(function()
			Ui.tween(scale, 0.12, { Scale = 1.03 }, Enum.EasingStyle.Quad)
		end)
		b.MouseLeave:Connect(function()
			Ui.tween(scale, 0.12, { Scale = 1 }, Enum.EasingStyle.Quad)
		end)
		b.MouseButton1Down:Connect(function()
			Ui.tween(scale, 0.06, { Scale = 0.95 }, Enum.EasingStyle.Quad)
		end)
	end
	-- onClick не вызывается чаще 5 раз в секунду и пока прошлое нажатие ждёт ответа сервера.
	b.Activated:Connect(function()
		Ui.tween(scale, 0.2, { Scale = 1 })
		if os.clock() - last < 0.2 or run and coroutine.status(run) ~= "dead" then
			return
		end
		last = os.clock()
		Sound.play("click")
		run = task.spawn(onClick)
	end)
	return {
		frame = b, label = label, right = right, scale = scale,
		set = function(c: Color3)
			b.ImageColor3 = c
		end,
	}
end

function Ui.bar(parent: Instance?, pos: UDim2, size: UDim2, color: Color3, anchor: Vector2?): (Frame, Frame)
	local back = new("Frame", { BackgroundColor3 = Ui.C.track, Position = pos, Size = size, AnchorPoint = anchor or Vector2.zero, BorderSizePixel = 0 }, parent)
	local fill = new("Frame", { BackgroundColor3 = color, Size = UDim2.fromScale(0, 1), BorderSizePixel = 0 }, back)
	return back, fill
end

-- Бирка с подписью: редкость, «новое».
function Ui.tag(parent: Instance?, text: string, pos: UDim2, px: number, color: Color3, anchor: Vector2?): ImageLabel
	local f = Ui.pic(parent, "slot", pos, UDim2.fromOffset(Ui.wide(text, px) + px * 1.1, px * 1.55), color, anchor)
	Ui.text(f, text, UDim2.new(), UDim2.fromScale(1, 1), px, { color = Ui.CREAM })
	return f
end

-- Лист окна на двух верёвках, падает сверху.
function Ui.sheet(parent: Instance?, pos: UDim2, size: UDim2): ImageLabel
	local f = Ui.pic(parent, "sheet", pos, size, nil, Vector2.new(0.5, 0.5))
	f.Active = true -- нажатие по листу не уходит в гнездо, которое стоит за ним
	for _, x in { 0.156, 0.844 } do
		Ui.pic(f, "rope", UDim2.new(x, 0, 0, 16), UDim2.fromOffset(12, 480), hex("C9A878"), Vector2.new(0.5, 1)).ZIndex = 0
	end
	if not Env.test then
		f.Position = pos - UDim2.fromOffset(0, 620)
		Ui.tween(f, 0.38, { Position = pos })
	end
	return f
end

function Ui.scroll(parent: Instance?, pos: UDim2, size: UDim2): ScrollingFrame
	return new("ScrollingFrame", {
		BackgroundTransparency = 1, Position = pos, Size = size, CanvasSize = UDim2.new(), AutomaticCanvasSize = Enum.AutomaticSize.Y, BorderSizePixel = 0,
		ScrollBarThickness = 6, ScrollBarImageColor3 = Ui.C.timber, ScrollingDirection = Enum.ScrollingDirection.Y,
	}, parent)
end

function Ui.grid(parent: Instance, cell: UDim2, gap: number)
	new("UIGridLayout", { CellSize = cell, CellPadding = UDim2.fromOffset(gap, gap), SortOrder = Enum.SortOrder.LayoutOrder, HorizontalAlignment = Enum.HorizontalAlignment.Left }, parent)
	new("UIPadding", { PaddingBottom = UDim.new(0, 8), PaddingRight = UDim.new(0, 10) }, parent)
end
function Ui.list(parent: Instance, gap: number)
	new("UIListLayout", { Padding = UDim.new(0, gap), SortOrder = Enum.SortOrder.LayoutOrder, HorizontalAlignment = Enum.HorizontalAlignment.Left }, parent)
	new("UIPadding", { PaddingBottom = UDim.new(0, 8), PaddingRight = UDim.new(0, 10) }, parent)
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
function Ui.fit()
	local view = Env.view()
	local s = math.clamp(math.min(view.Y / 720, view.X / 1180), 0.5, 1.6)
	least = math.ceil(11 / s)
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

return Ui
