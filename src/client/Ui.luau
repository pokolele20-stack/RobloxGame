--!strict
-- Набор интерфейса: толстая тёмная обводка, глянец, крупный шрифт, пружинящие кнопки.
-- Размеры заданы для экрана высотой 720; общий UIScale подгоняет их под экран.
local TweenService = game:GetService("TweenService")
local Env = require(script.Parent.Env)
local Sound = require(script.Parent.Sound)

local Ui = {}
Ui.INK = Color3.fromHex("1B1430")
Ui.WHITE = Color3.new(1, 1, 1)
-- В Fredoka One нет кириллицы, поэтому русский текст набран Nunito Heavy.
local FONT = if string.sub(string.lower(Env.player.LocaleId or ""), 1, 2) == "ru" then Font.new("rbxasset://fonts/families/Nunito.json", Enum.FontWeight.Heavy) else Font.new("rbxasset://fonts/families/FredokaOne.json")
Ui.FONT = FONT

Ui.ICON = {
	coin = "123354190295979", gem = "95185173526155", egg = "98548893591379", rays = "101267161684975", glow = "80473494275811",
	bolt = "107324795076832", trophy = "128272439902583", chest = "132576694731742", check = "138849230883364", paw = "78450155291337",
	crown = "79245885922094", gear = "109656514584266", scroll = "108484711010463", bunny = "99379900882593", vip = "79967576081450",
	luck = "89711711787550", clock = "112284857649151",
} :: { [string]: string }

Ui.C = {
	lime = { "B8FF3D", "3DBB1E" }, blue = { "5CD6FF", "1E7BFF" }, pink = { "FF9AE0", "F0359B" }, gold = { "FFE75C", "FF9D1E" },
	purple = { "C79BFF", "7A3DF0" }, red = { "FF8A7A", "E8283F" }, grey = { "C9D3E6", "7D8BA8" }, navy = { "3B3F7A", "23234F" }, white = { "FFFFFF", "DCE8FF" },
} :: { [string]: { string } }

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

function Ui.corner(o: Instance, r: number)
	new("UICorner", { CornerRadius = UDim.new(0, r) }, o)
end
function Ui.stroke(o: Instance, w: number, color: Color3?)
	new("UIStroke", { Thickness = w, Color = color or Ui.INK, ApplyStrokeMode = if o:IsA("TextLabel") then Enum.ApplyStrokeMode.Contextual else Enum.ApplyStrokeMode.Border }, o)
end
function Ui.grad(o: Instance, pair: { string }, rot: number?): UIGradient
	return new("UIGradient", { Color = ColorSequence.new(Color3.fromHex(pair[1]), Color3.fromHex(pair[2])), Rotation = rot or 90 }, o)
end

function Ui.box(parent: Instance?, x: UDim2, size: UDim2, anchor: Vector2?): Frame
	return new("Frame", { BackgroundTransparency = 1, Position = x, Size = size, AnchorPoint = anchor or Vector2.zero, BorderSizePixel = 0 }, parent)
end

-- Панель с градиентом, обводкой и светлым верхом.
function Ui.panel(parent: Instance?, pos: UDim2, size: UDim2, pair: { string }, o: { anchor: Vector2?, radius: number?, stroke: number? }?): Frame
	local opt: any = o or {}
	local r = opt.radius or 18
	local f = new("Frame", { BackgroundColor3 = Ui.WHITE, Position = pos, Size = size, AnchorPoint = opt.anchor or Vector2.zero, BorderSizePixel = 0 }, parent)
	Ui.corner(f, r)
	Ui.stroke(f, opt.stroke or 4)
	Ui.grad(f, pair)
	return f
end

function Ui.text(parent: Instance?, text: string, pos: UDim2, size: UDim2, px: number, o: { anchor: Vector2?, color: Color3?, align: Enum.TextXAlignment?, stroke: number?, wrap: boolean? }?): TextLabel
	local opt: any = o or {}
	local label = new("TextLabel", {
		BackgroundTransparency = 1, Position = pos, Size = size, AnchorPoint = opt.anchor or Vector2.zero, Text = text, TextSize = px, FontFace = FONT,
		TextColor3 = opt.color or Ui.WHITE, TextXAlignment = opt.align or Enum.TextXAlignment.Center, TextWrapped = opt.wrap == true, TextScaled = false,
	}, parent)
	local w = opt.stroke or math.clamp(px / 9, 1.5, 5)
	if w > 0 then
		Ui.stroke(label, w)
	end
	return label
end

function Ui.icon(parent: Instance?, name: string, pos: UDim2, size: UDim2, anchor: Vector2?): ImageLabel
	return new("ImageLabel", { BackgroundTransparency = 1, Image = "rbxassetid://" .. (Ui.ICON[name] or Ui.ICON.gem), Position = pos, Size = size, AnchorPoint = anchor or Vector2.new(0.5, 0.5), ScaleType = Enum.ScaleType.Fit }, parent)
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

export type Button = { frame: TextButton, label: TextLabel, scale: UIScale, face: UIGradient, set: (pair: { string }) -> (), on: (() -> ())? }
-- Кнопка: нижняя губа, глянец, обводка. onClick не вызывается чаще 5 раз в секунду.
function Ui.button(parent: Instance?, text: string, pos: UDim2, size: UDim2, pair: { string }, onClick: () -> (), o: { anchor: Vector2?, px: number?, icon: string?, radius: number? }?): Button
	local opt: any = o or {}
	local r = opt.radius or 16
	local b = new("TextButton", { BackgroundColor3 = Color3.fromHex(pair[2]):Lerp(Ui.INK, 0.35), Position = pos, Size = size, AnchorPoint = opt.anchor or Vector2.zero, Text = "", AutoButtonColor = false, BorderSizePixel = 0 }, parent)
	Ui.corner(b, r)
	Ui.stroke(b, 4)
	local face = new("Frame", { BackgroundColor3 = Ui.WHITE, Size = UDim2.new(1, 0, 1, -6), BorderSizePixel = 0 }, b)
	Ui.corner(face, r)
	local grad = Ui.grad(face, pair)
	local shine = new("Frame", { BackgroundColor3 = Ui.WHITE, BackgroundTransparency = 0.72, Position = UDim2.new(0, 6, 0, 4), Size = UDim2.new(1, -12, 0.36, 0), BorderSizePixel = 0 }, face)
	Ui.corner(shine, math.max(6, r - 6))
	local label: TextLabel
	if opt.icon then
		local h = size.Y.Offset
		Ui.icon(face, opt.icon, UDim2.new(0, h * 0.5 + 4, 0.5, 0), UDim2.fromOffset(h * 0.74, h * 0.74))
		label = Ui.text(face, text, UDim2.new(0, h * 0.9 + 4, 0, 0), UDim2.new(1, -h * 0.9 - 12, 1, 0), opt.px or 24)
	else
		label = Ui.text(face, text, UDim2.new(), UDim2.fromScale(1, 1), opt.px or 24)
	end
	local scale = Ui.scale(b)
	local last = 0
	b.MouseEnter:Connect(function()
		Ui.tween(scale, 0.15, { Scale = 1.05 })
	end)
	b.MouseLeave:Connect(function()
		Ui.tween(scale, 0.15, { Scale = 1 })
	end)
	b.MouseButton1Down:Connect(function()
		Ui.tween(scale, 0.08, { Scale = 0.92 }, Enum.EasingStyle.Quad)
	end)
	b.Activated:Connect(function()
		Ui.tween(scale, 0.25, { Scale = 1 })
		if os.clock() - last < 0.2 then
			return
		end
		last = os.clock()
		Sound.play("click")
		onClick()
	end)
	return {
		frame = b, label = label, scale = scale, face = grad,
		set = function(p: { string })
			grad.Color = ColorSequence.new(Color3.fromHex(p[1]), Color3.fromHex(p[2]))
			b.BackgroundColor3 = Color3.fromHex(p[2]):Lerp(Ui.INK, 0.35)
		end,
	}
end

function Ui.bar(parent: Instance?, pos: UDim2, size: UDim2, pair: { string }, anchor: Vector2?): (Frame, Frame)
	local back = new("Frame", { BackgroundColor3 = Color3.fromHex("2A2450"), Position = pos, Size = size, AnchorPoint = anchor or Vector2.zero, BorderSizePixel = 0 }, parent)
	Ui.corner(back, 99)
	Ui.stroke(back, 3)
	local fill = new("Frame", { BackgroundColor3 = Ui.WHITE, Size = UDim2.fromScale(0, 1), BorderSizePixel = 0 }, back)
	Ui.corner(fill, 99)
	Ui.grad(fill, pair)
	return back, fill
end

function Ui.scroll(parent: Instance?, pos: UDim2, size: UDim2): ScrollingFrame
	return new("ScrollingFrame", {
		BackgroundTransparency = 1, Position = pos, Size = size, CanvasSize = UDim2.new(), AutomaticCanvasSize = Enum.AutomaticSize.Y, BorderSizePixel = 0,
		ScrollBarThickness = 8, ScrollBarImageColor3 = Ui.INK, ScrollingDirection = Enum.ScrollingDirection.Y,
	}, parent)
end

function Ui.grid(parent: Instance, cell: UDim2, gap: number)
	new("UIGridLayout", { CellSize = cell, CellPadding = UDim2.fromOffset(gap, gap), SortOrder = Enum.SortOrder.LayoutOrder, HorizontalAlignment = Enum.HorizontalAlignment.Center }, parent)
	new("UIPadding", { PaddingTop = UDim.new(0, 8), PaddingBottom = UDim.new(0, 12), PaddingLeft = UDim.new(0, 4), PaddingRight = UDim.new(0, 12) }, parent)
end
function Ui.list(parent: Instance, gap: number)
	new("UIListLayout", { Padding = UDim.new(0, gap), SortOrder = Enum.SortOrder.LayoutOrder, HorizontalAlignment = Enum.HorizontalAlignment.Center }, parent)
	new("UIPadding", { PaddingTop = UDim.new(0, 8), PaddingBottom = UDim.new(0, 12), PaddingRight = UDim.new(0, 12), PaddingLeft = UDim.new(0, 4) }, parent)
end

-- Экран с общим масштабом: 720 по высоте = 1. На телефоне элементы крупнее относительно экрана.
local screens: { { frame: Frame, scale: UIScale } } = {}
function Ui.screen(name: string, order: number): Frame
	local gui = new("ScreenGui", { Name = name, ResetOnSpawn = false, IgnoreGuiInset = true, DisplayOrder = order, ZIndexBehavior = Enum.ZIndexBehavior.Sibling }, Env.gui)
	local frame = Ui.box(gui, UDim2.fromScale(0.5, 0.5), UDim2.fromScale(1, 1), Vector2.new(0.5, 0.5))
	table.insert(screens, { frame = frame, scale = Ui.scale(frame) })
	Ui.fit()
	return frame
end
function Ui.fit()
	local view = Env.view()
	local s = math.clamp(math.min(view.Y / 720, view.X / 1180), 0.5, 1.6)
	for _, row in screens do
		row.scale.Scale = s
		row.frame.Size = UDim2.fromScale(1 / s, 1 / s)
	end
end

-- Картинка питомца: модель внутри ViewportFrame.
function Ui.model(parent: Instance, rig: any, pos: UDim2, size: UDim2, anchor: Vector2?): ViewportFrame
	local view = new("ViewportFrame", { BackgroundTransparency = 1, Position = pos, Size = size, AnchorPoint = anchor or Vector2.new(0.5, 0.5), Ambient = Color3.fromRGB(190, 195, 215), LightColor = Color3.new(1, 1, 1), LightDirection = Vector3.new(-0.6, -1, 0.7) }, parent)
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
		-- Мех, рога и лапы выступают за кости.
		local flesh = Vector3.new(0.14, 0.17, 0.14) * s.Y
		lo, hi = lo - flesh, hi + flesh
	end
	local mid, half = (lo + hi) / 2, (hi - lo) / 2
	local back = Vector3.new(-0.45, 0.2, -0.87).Unit
	local wide = half.X * 0.89 + half.Z * 0.46
	local tall = half.Y + (half.X + half.Z) * 0.12
	-- Размах крыльев может слегка выйти за край: важнее крупное тело.
	local reach = math.max(tall, wide * 0.86) * 1.04
	cam.CFrame = CFrame.lookAt(mid + back * (reach / math.tan(math.rad(15)) + half.Z * 0.8), mid)
	cam.Parent = view
	view.CurrentCamera = cam
	return view
end

return Ui
