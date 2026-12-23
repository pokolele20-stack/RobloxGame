--!strict
-- Экран загрузки. Полоса честная: сначала считает модели, пришедшие с сервера, потом файлы моделей, картинок и звуков.
-- Живёт отдельно от остального кода: игры на компьютере игрока ещё нет, поэтому рисует из простых рамок, без загруженных картинок.
-- Слов нет: настройки языка к этому моменту тоже не пришли.
local ContentProvider = game:GetService("ContentProvider")
local Players = game:GetService("Players")
local ReplicatedFirst = game:GetService("ReplicatedFirst")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local Workspace = game:GetService("Workspace")

local Loading = {}

local MODELS = 186 -- сколько файлов в assets/rbxm: доля, пока не пришли все
local PATIENCE = 15 -- столько ждём остальное, когда нужное для начала уже есть
local LIMIT = 45 -- дальше не держим, даже если файл так и не скачался
local WORKERS = 16
local STUCK = 20 -- один зависший файл не держит очередь дольше: остальное грузим дальше, он дойдёт сам

-- Что нужно для фильма и первой погони, по порядку.
local FIRST = { "yeti_king", "cave", "egg_snow", "nest", "start_gate", "sled_husky", "inferno_dragon", "astral_leviathan", "spirit_stag", "storm_wolf",
	"snow_a", "snow_b", "snow_c", "snow_o1", "snow_o2", "snow_r", "snow_s", "snow_side", "snow_bit1", "snow_bit2", "snow_big", "coin", "ramp", "boost", "chest",
	"pine_a", "pine_b", "pine_c", "mount_a", "mount_b", "board", "lantern", "fence", "flag", "cabin", "lodge" }

local hex = Color3.fromHex
local V2 = Vector2.new
local gui: ScreenGui? = nil
local parts: any = {}
local held = false
local began = 0
local share = { come = 0, first = 0, rest = 0 } -- доли от 0 до 1
local shown = 0

local function box(parent: Instance, x: UDim2, size: UDim2, color: Color3, o: { [string]: any }?): Frame
	local f = Instance.new("Frame")
	f.BorderSizePixel, f.BackgroundColor3, f.Position, f.Size, f.AnchorPoint = 0, color, x, size, V2(0.5, 0.5)
	for key, value in o or {} do
		if key == "round" then
			local c = Instance.new("UICorner")
			c.CornerRadius = UDim.new(0, value)
			c.Parent = f
		else
			(f :: any)[key] = value
		end
	end
	f.Parent = parent
	return f
end
local function at(x: number, y: number): UDim2
	return UDim2.new(0.5, x, 0.5, y)
end
local px = UDim2.fromOffset

local function text(parent: Instance, words: string, pos: UDim2, size: UDim2, height: number, color: Color3): TextLabel
	local label = Instance.new("TextLabel")
	label.BackgroundTransparency, label.Text, label.TextSize, label.TextColor3 = 1, words, height, color
	label.FontFace = Font.new("rbxasset://fonts/families/DenkOne.json")
	label.Position, label.Size, label.AnchorPoint = pos, size, V2(0.5, 0.5)
	label.Parent = parent
	return label
end

-- Йети спит за сугробом, над ним вывеска, под ним полоса. Размеры для экрана высотой 720.
function Loading.draw(parent: Instance): ScreenGui
	local screen = Instance.new("ScreenGui")
	screen.Name, screen.ResetOnSpawn, screen.IgnoreGuiInset, screen.DisplayOrder = "Loading", false, true, 100
	screen.AutoLocalize = false
	screen.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
	local back = box(screen, UDim2.fromScale(0.5, 0.5), UDim2.fromScale(1, 1), hex("BFE2F7"))
	local all = box(back, UDim2.fromScale(0.5, 0.5), UDim2.fromScale(1, 1), hex("BFE2F7"), { BackgroundTransparency = 1 })
	local scale = Instance.new("UIScale")
	scale.Parent = all
	-- Горы: ромбы, низ которых закрыт снегом.
	for _, m in { { -560, 150, 300 }, { -330, 190, 230 }, { 350, 180, 250 }, { 590, 140, 330 }, { -820, 170, 280 }, { 860, 190, 260 } } do
		local peak = box(all, at(m[1], m[2]), px(m[3], m[3]), hex("94B4D8"), { Rotation = 45 })
		box(peak, UDim2.fromOffset(m[3] * 0.16, m[3] * 0.16), px(m[3] * 0.32, m[3] * 0.32), hex("EAF4FC"))
	end
	-- Йети.
	local beast = box(all, at(0, 60), px(10, 10), Color3.new(), { BackgroundTransparency = 1 })
	parts.beast = beast
	local mid = function(x: number, y: number): UDim2
		return UDim2.new(0.5, x, 0.5, y)
	end
	for side = -1, 1, 2 do
		-- Рог завивается вниз.
		for i, h in { { 178, -70, 96, 66, -14 }, { 246, -52, 82, 58, 28 }, { 286, 0, 70, 48, 78 }, { 278, 52, 54, 36, 124 }, { 250, 80, 38, 24, 160 } } do
			box(beast, mid(side * h[1], h[2]), px(h[3], h[4]), if i % 2 == 0 then hex("5B4F8C") else hex("6C60A2"), { Rotation = side * h[5], round = 14 })
		end
	end
	for i, s in { { 0, -178, 74 }, { -62, -160, 58 }, { 62, -160, 58 }, { -114, -132, 44 }, { 114, -132, 44 } } do
		local spike = box(beast, mid(s[1], s[2]), px(s[3], s[3]), if i % 2 == 1 then hex("74D0F5") else hex("A9E4FA"), { Rotation = 45 })
		spike.Size = px(s[3] * 0.8, s[3] * 0.8)
	end
	box(beast, mid(0, 40), px(400, 360), hex("A3C6F4"), { round = 150 })
	for i = -4, 4 do
		box(beast, mid(i * 40, -112 + math.abs(i) ^ 1.7 * 7), px(46, 46), if i % 2 == 0 then hex("DCEBFC") else hex("C3DAF8"), { Rotation = 45 + i * 7, round = 6 })
	end
	box(beast, mid(0, 50), px(280, 190), hex("3A4678"), { round = 80 })
	for side = -1, 1, 2 do
		box(beast, mid(side * 72, -14), px(120, 34), hex("DCEBFC"), { Rotation = side * 13, round = 12 })
		-- Веко дугой вниз: спит.
		local lid = box(beast, mid(side * 66, 24), px(70, 30), hex("3A4678"), { BackgroundTransparency = 1 })
		for i, a in { { -24, -5, 34 }, { 0, 3, 0 }, { 24, -5, -34 } } do
			box(lid, mid(a[1], a[2]), px(30, 8), hex("9DB7F0"), { Rotation = a[3], round = 4 })
		end
		if side > 0 then
			parts.lid = lid
			parts.eye = box(beast, mid(side * 66, 24), px(62, 0), hex("9DFBFF"), { Rotation = 6, round = 13 })
			box(parts.eye, UDim2.fromScale(0.5, 0.5), UDim2.new(0, 10, 0.84, 0), hex("11142B"), { round = 4 })
		end
		box(beast, mid(side * 16, 66), px(16, 11), hex("11142B"), { round = 5 })
		box(beast, mid(side * 74, 98), px(22, 52), hex("FFF3D6"), { Rotation = side * 6, round = 9 })
	end
	for i, name in { "z1", "z2", "z3" } do
		parts[name] = text(all, "z", at(170, -120), px(80, 80), 38 + i * 14, hex("5B7FB0"))
	end
	-- Сугробы.
	box(all, at(-420, 560), px(1500, 700), hex("DCEAF6"), { round = 350 })
	box(all, at(470, 600), px(1700, 760), hex("E9F2FA"), { round = 380 })
	box(all, at(0, 660), px(1500, 760), hex("F5FAFE"), { round = 380 })
	box(back, UDim2.new(0.5, 0, 1, 0), UDim2.new(1, 0, 0.12, 0), hex("F5FAFE"), { AnchorPoint = V2(0.5, 1) })
	local low = box(back, UDim2.fromScale(0.5, 0.5), UDim2.fromScale(1, 1), hex("FFFFFF"), { BackgroundTransparency = 1 })
	local lowScale = Instance.new("UIScale")
	lowScale.Parent = low
	-- Вывеска на верёвках.
	for side = -1, 1, 2 do
		box(low, UDim2.new(0.5, side * 236, 0, 40), px(9, 190), hex("C9A878"))
	end
	local sign = box(low, UDim2.new(0.5, 0, 0, 128), px(640, 118), hex("5B4030"), { round = 8, Rotation = -1 })
	box(sign, UDim2.fromScale(0.5, 0.34), px(612, 3), hex("4A3325"))
	box(sign, UDim2.fromScale(0.44, 0.7), px(520, 3), hex("4A3325"))
	for side = -1, 1, 2 do
		box(sign, UDim2.new(0.5, side * 236, 0, 18), px(13, 13), hex("2E2019"), { round = 6 })
	end
	for _, s in { { -250, 90, 22 }, { -170, 130, 30 }, { 40, 90, 20 }, { 210, 150, 28 } } do
		box(sign, UDim2.new(0.5, s[1], 0, 1), px(s[2], s[3]), hex("F5FAFE"), { round = s[3] / 2 })
	end
	text(sign, "Race a Yeti", UDim2.fromScale(0.5, 0.52), UDim2.fromScale(1, 1), 92, hex("FFF6E4"))
	-- Полоса: жёлоб в доске, по нему катится яйцо.
	local rail = box(low, UDim2.new(0.5, 0, 1, -92), px(620, 44), hex("5B4030"), { round = 8 })
	local track = box(rail, UDim2.fromScale(0.5, 0.5), px(596, 20), hex("3A281D"), { round = 4 })
	parts.fill = box(track, UDim2.fromScale(0, 0.5), UDim2.fromScale(0, 1), hex("C6403A"), { AnchorPoint = V2(0, 0.5), round = 4 })
	local egg = box(track, UDim2.fromScale(0, 0.5), px(38, 46), hex("EAF4FC"), { round = 19 })
	box(egg, UDim2.fromScale(0.5, 0.52), UDim2.new(1, 0, 0, 11), hex("4FA3DD"))
	box(egg, UDim2.fromScale(0.5, 0.52), px(9, 9), hex("EAF4FC"), { Rotation = 45 })
	parts.egg = egg
	parts.number = text(low, "0%", UDim2.new(0.5, 0, 1, -44), px(200, 40), 30, hex("5B4030"))
	parts.scale, parts.lowScale, parts.all, parts.low, parts.back = scale, lowScale, all, low, back
	screen.Parent = parent
	return screen
end

-- Кадр экрана: t секунды, k доля загрузки, view размер экрана.
function Loading.paint(t: number, k: number, view: Vector2)
	local s = math.clamp(math.min(view.Y / 720, view.X / 1180), 0.5, 1.6)
	parts.scale.Scale, parts.lowScale.Scale = s, s
	parts.low.Size = UDim2.fromScale(1 / s, 1 / s)
	parts.beast.Position = at(0, 64 + 7 * math.sin(t * 1.5))
	parts.fill.Size = UDim2.fromScale(k, 1)
	parts.egg.Position = UDim2.fromScale(k, 0.5)
	parts.egg.Rotation = k * 1100
	parts.number.Text = `{math.floor(k * 100 + 0.5)}%`
	-- Загрузилось: открылся один глаз.
	local open = math.clamp((k - 0.985) / 0.015, 0, 1)
	parts.eye.Size = px(62, 34 * open)
	parts.eye.Visible, parts.lid.Visible = open > 0, open == 0
	for i, name in { "z1", "z2", "z3" } do
		local u = (t * 0.32 + i / 3) % 1
		parts[name].Position = at(190 + u * 190, -96 - u * 44 + 8 * math.sin(u * 9)) -- в сторону: выше висит вывеска и отрезала бы буквы
		parts[name].TextTransparency = 1 - math.sin(u * math.pi) * 0.9 * (1 - open)
	end
end

-- Персонаж стоит на месте, пока экран закрыт.
local function pin(char: Model)
	local root = char:WaitForChild("HumanoidRootPart", 20)
	if held and root and root:IsA("BasePart") then
		root.Anchored = true
	end
end

-- Загружает список по WORKERS штук сразу и двигает свою долю полосы.
local function fetch(list: { Instance }, key: string)
	local next, done, live = 0, 0, 0
	for _ = 1, math.min(WORKERS, #list) do
		live += 1
		task.spawn(function()
			while next < #list do
				next += 1
				local item, since, came = list[next], os.clock(), false
				task.spawn(function()
					pcall(ContentProvider.PreloadAsync, ContentProvider, { item })
					came = true
				end)
				while not came and os.clock() - since < STUCK do
					task.wait()
				end
				done += 1;
				(share :: any)[key] = done / #list
			end
			live -= 1
		end)
	end
	while live > 0 do
		task.wait()
	end
	(share :: any)[key] = 1
end

local function load()
	local models = ReplicatedStorage:WaitForChild("Models")
	while not game:IsLoaded() do
		share.come = math.min(1, #models:GetChildren() / MODELS)
		task.wait(0.1)
	end
	share.come = 1
	local shared = ReplicatedStorage:WaitForChild("Shared")
	local palettes = require(shared:WaitForChild("Palettes")) :: { [string]: string }
	local assets = require(shared:WaitForChild("Assets")) :: { [string]: string }
	local first: { Instance }, rest: { Instance } = {}, {}
	local seen: { [string]: boolean } = {}
	local function skin(to: { Instance }, key: string)
		if palettes[key] and not seen[key] then
			seen[key] = true
			local d = Instance.new("Decal")
			d.Texture = palettes[key]
			table.insert(to, d)
		end
	end
	for _, id in FIRST do
		local model = models:FindFirstChild(id)
		if model and not seen[id] then
			seen[id] = true
			table.insert(first, model)
			skin(first, id .. ":normal")
		end
	end
	for key, id in assets do
		local o: any = Instance.new(if key == "studs" then "Decal" else "Sound")
		o[if key == "studs" then "Texture" else "SoundId"] = id
		table.insert(first, o)
	end
	for _, model in models:GetChildren() do
		if not seen[model.Name] then
			table.insert(rest, model)
			skin(rest, model.Name .. ":normal")
		end
	end
	for key in palettes do
		skin(rest, key)
	end
	fetch(first, "first")
	fetch(rest, "rest")
end

function Loading.open()
	local player = Players.LocalPlayer
	gui = Loading.draw(player:WaitForChild("PlayerGui"))
	ReplicatedFirst:RemoveDefaultLoadingScreen()
	held, began = true, os.clock()
	player.CharacterAdded:Connect(pin)
	if player.Character then
		task.spawn(pin, player.Character)
	end
	local link: RBXScriptConnection
	link = RunService.RenderStepped:Connect(function(dt: number)
		if not gui then
			link:Disconnect()
			return
		end
		-- Последние проценты за постройкой лагеря: сто и открытый глаз только тогда, когда правда пора.
		local real = if parts.done then 1 else 0.24 * share.come + 0.48 * share.first + 0.24 * share.rest
		shown += (real - shown) * (1 - math.exp(-dt * (if parts.done then 14 else 7)))
		if real - shown < 0.003 then
			shown = real
		end
		Loading.paint(os.clock() - began, shown, (Workspace.CurrentCamera :: Camera).ViewportSize)
	end)
	task.spawn(load)
end

-- Ждёт, пока можно начинать. also: построенный интерфейс, его картинки тоже нужны сразу.
function Loading.ready(also: Instance)
	if not gui then
		return
	end
	local pictures = false
	task.spawn(function()
		pcall(ContentProvider.PreloadAsync, ContentProvider, { also })
		pictures = true
	end)
	while true do
		local passed = os.clock() - began
		local enough = pictures and share.first == 1
		if (enough and (share.rest == 1 or passed > PATIENCE)) or passed > LIMIT then
			break
		end
		task.wait()
	end
	parts.done = true
	while shown < 1 do
		task.wait()
	end
	task.wait(0.25)
end

-- Экран уезжает вверх, как поднятый щит.
function Loading.close()
	local screen = gui
	if not screen then
		return
	end
	held = false
	local char = Players.LocalPlayer.Character
	local root = char and char:FindFirstChild("HumanoidRootPart") :: BasePart?
	if root then
		root.Anchored = false
	end
	local slide = TweenService:Create(parts.back, TweenInfo.new(0.45, Enum.EasingStyle.Quad, Enum.EasingDirection.In), { Position = UDim2.fromScale(0.5, -0.55) })
	slide:Play()
	slide.Completed:Wait()
	gui = nil
	screen:Destroy()
end

return Loading
