--!strict
-- Экран загрузки. Полоса честная: сначала считает модели, пришедшие с сервера, потом файлы моделей, картинок и звуков.
-- Живёт отдельно от остального кода: игры на компьютере игрока ещё нет, поэтому рисует из простых рамок, без загруженных картинок.
-- Слов нет: настройки языка к этому моменту тоже не пришли. Пока грузится, в йети кидают снежки (Toy).
local ContentProvider = game:GetService("ContentProvider")
local Players = game:GetService("Players")
local ReplicatedFirst = game:GetService("ReplicatedFirst")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")
local Workspace = game:GetService("Workspace")
local Toy = require(script.Parent:WaitForChild("Toy"))

local Loading = {}

local PATIENCE = 8 -- столько с начала входа ждём трассу вернувшегося игрока, когда лагерь вокруг него уже есть
local LIMIT = 150 -- на случай, если связь пропала совсем. Обычно ждём, пока придёт всё: пустые сани хуже лишних секунд на полосе
local WORKERS = 32
local QUIET = 10 -- после входа докачиваем понемногу: игра уже идёт
local STUCK = 10 -- зависший файл уступает место и просится ещё раз в конце очереди
local DRESS = 30 -- столько ждём одежду персонажа

-- Новичку. FILM и CAVE: всё, что видно в фильме, его ждёт полоса. Лагерь, первое яйцо и дорога качаются, пока фильм идёт.
local FILM = { "yeti_king", "egg_snow", "intro_hat", "sled_husky", "inferno_dragon", "astral_leviathan", "spirit_stag", "storm_wolf", "clod_a", "clod_b", "start_gate", "board", "lantern", "flag", "fence",
	"snow_a", "snow_b", "snow_c", "snow_side", "snow_side2", "snow_bit1", "snow_bit2", "mount_a", "mount_b", "coin", "ramp", "boost", "flag_gold", "blot_a", "blot_b", "blot_c", "blot_d" }
local CAVE = { "den", "den_face", "den_shell", "den_wall", "den_spike", "den_rock", "sled_start", "chest", "snow_o1", "snow_o2", "snow_r", "snow_s", "snow_big", "snowball", "cave", "nest" }
-- Всем остальным: лагерь. Полноту стережёт around(): он проходит по тому, что правда стоит вокруг.
local CAMP = { "start_gate", "campfire", "lodge", "cabin", "garage", "stall", "podium", "board", "nest", "fence", "lantern", "flag", "sign", "yeti_king", "cave", "sled_crystal",
	"mount_a", "mount_b", "snow_a", "snow_b", "snow_c", "snow_big", "snow_bit1", "snow_bit2", "big_bo", "bo_finch", "bo_rowan" }

local PLACES = { "^lake_", "^tower_", "^drum_", "^spring_", "^doze_", "^yard_", "^lawn_", "^hill_[bdgt]%a+%d?$" } -- озеро, места на карте и двор: видны из лагеря сразу
local TRIES = 3 -- файл не пришёл из-за сети: спрашиваем ещё

local hex = Color3.fromHex
local V2 = Vector2.new
local gui: ScreenGui? = nil
local parts: any = {}
local held = false
local began = 0
local share = { come = 0, first = 0, next = 0, near = 0, rest = 0, now = 0 } -- доли от 0 до 1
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
local INK, WHITE = hex("22194A"), hex("FFFFFF")

local function text(parent: Instance, words: string, pos: UDim2, size: UDim2, height: number, color: Color3): TextLabel
	local label = Instance.new("TextLabel")
	label.BackgroundTransparency, label.Text, label.TextSize, label.TextColor3 = 1, words, height, color
	label.FontFace = Font.new("rbxassetid://12187374954", Enum.FontWeight.Heavy)
	label.Position, label.Size, label.AnchorPoint = pos, size, V2(0.5, 0.5)
	local line = Instance.new("UIStroke")
	line.Thickness, line.Color, line.Parent = height / 11, INK, label
	label.Parent = parent
	return label
end

-- Плита со спилами на углах, как в самой игре: чернильная кромка, белый кант, заливка. Собрана из полос и ромбов.
local function slab(parent: Instance, pos: UDim2, w: number, h: number, c: number, color: Color3): Frame
	local f = box(parent, pos, px(w, h), color, { BackgroundTransparency = 1 })
	for _, layer in { { 0, 10, INK, 0 }, { 0, 0, WHITE, 1 }, { 7, 0, color, 2 } } :: { { any } } do
		local e, z = layer[1] :: number, { ZIndex = layer[4] }
		local cc = c - e * 0.59
		local function put(x: number, y: number, a: number, b: number)
			box(f, UDim2.fromOffset(x, y + layer[2]), px(a, b), layer[3], z)
		end
		put(w / 2, h / 2, w - 2 * e - 2 * cc, h - 2 * e)
		put(w / 2, h / 2, w - 2 * e, h - 2 * e - 2 * cc)
		for _, x in { e + cc, w - e - cc } do
			for _, y in { e + cc, h - e - cc } do
				box(f, UDim2.fromOffset(x, y + layer[2]), px(cc * 1.415, cc * 1.415), layer[3], { ZIndex = layer[4], Rotation = 45 })
			end
		end
	end
	return f
end

local NAME = { { "R", 0.53 }, { "a", 0.46 }, { "c", 0.4 }, { "e", 0.47 }, { " ", 0.19 }, { "a", 0.46 }, { " ", 0.19 }, { "Y", 0.52 }, { "e", 0.47 }, { "t", 0.34 }, { "i", 0.24 } } :: { { any } }

-- Йети спит за сугробом, над ним вывеска, под ним полоса. Размеры для экрана высотой 720.
function Loading.draw(parent: Instance): ScreenGui
	local screen = Instance.new("ScreenGui")
	screen.Name, screen.ResetOnSpawn, screen.DisplayOrder = "Loading", false, 100
	screen.ScreenInsets = Enum.ScreenInsets.None -- и под вырезом камеры: иначе Roblox дотягивает фон до краёв, только пока он стоит, и на ходу вверх по бокам открывалась карта
	screen.AutoLocalize = false
	screen.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
	local back = box(screen, UDim2.fromScale(0.5, 0.5), UDim2.fromScale(1, 1), hex("2EC4F0"))
	local all = box(back, UDim2.fromScale(0.5, 0.5), UDim2.fromScale(1, 1), WHITE, { BackgroundTransparency = 1 })
	local scale = Instance.new("UIScale")
	scale.Parent = all
	local mid = at
	-- Лучи из-за головы.
	for i = 0, 5 do
		box(all, at(0, 60), px(2600, 150), hex("5BD3F5"), { Rotation = 15 + i * 30 })
	end
	-- Горы: ромбы, низ которых закрыт снегом.
	for i, m in { { -590, 190, 330 }, { -360, 230, 250 }, { 380, 220, 270 }, { 620, 180, 360 }, { -850, 210, 300 }, { 890, 230, 280 } } do
		local peak = box(all, at(m[1], m[2]), px(m[3], m[3]), if i % 2 == 0 then hex("35A2FF") else hex("2C7FE0"), { Rotation = 45 })
		box(peak, UDim2.fromOffset(m[3] * 0.17, m[3] * 0.17), px(m[3] * 0.34, m[3] * 0.34), WHITE)
	end
	-- Йети наклейкой: силуэт рисуется трижды, чернилами, белым кантом и цветом.
	local beast = box(all, at(0, 60), px(10, 10), WHITE, { BackgroundTransparency = 1 })
	parts.beast, parts.beastScale = beast, Instance.new("UIScale")
	parts.beastScale.Parent = beast
	parts.eyes, parts.lids, parts.pupils, parts.brows, parts.letters = {}, {}, {}, {}, {}
	local body: { { any } } = {}
	for side = -1, 1, 2 do
		-- Рог завивается вниз.
		for i, h in { { 178, -70, 96, 66, -14 }, { 246, -52, 82, 58, 28 }, { 286, 0, 70, 48, 78 }, { 278, 52, 54, 36, 124 }, { 250, 80, 38, 24, 160 } } do
			table.insert(body, { side * h[1], h[2], h[3], h[4], if i % 2 == 0 then hex("6A3FD0") else hex("8A4DFF"), side * h[5], 14 })
		end
	end
	for i, s in { { 0, -178, 59 }, { -62, -160, 46 }, { 62, -160, 46 }, { -114, -132, 35 }, { 114, -132, 35 } } do
		table.insert(body, { s[1], s[2], s[3], s[3], if i % 2 == 1 then hex("2EC4F0") else hex("9DEBFF"), 45, 0 })
	end
	table.insert(body, { 0, 40, 400, 360, hex("7FB4FF"), 0, 150 })
	for i = -4, 4 do
		table.insert(body, { i * 40, -112 + math.abs(i) ^ 1.7 * 7, 46, 46, if i % 2 == 0 then hex("E4F1FF") else hex("B9D8FF"), 45 + i * 7, 6 })
	end
	for _, layer in { { 38, 12, INK }, { 30, 0, WHITE }, { 0, 0 } } :: { { any } } do
		for _, b in body do
			box(beast, mid(b[1], b[2] + layer[2]), px(b[3] + layer[1], b[4] + layer[1]), layer[3] or b[5], { Rotation = b[6], round = if b[7] > 0 then b[7] + layer[1] / 2 else 0 })
		end
	end
	box(beast, mid(0, 50), px(280, 190), hex("2C2A6B"), { round = 80 })
	for side = -1, 1, 2 do
		parts.brows[side] = box(beast, mid(side * 72, -14), px(120, 34), hex("E4F1FF"), { Rotation = side * -9, round = 12 })
		-- Веко дугой вниз: спит.
		local lid = box(beast, mid(side * 66, 24), px(70, 30), WHITE, { BackgroundTransparency = 1 })
		for _, a in { { -24, -5, 34 }, { 0, 3, 0 }, { 24, -5, -34 } } do
			box(lid, mid(a[1], a[2]), px(32, 10), hex("9DEBFF"), { Rotation = a[3], round = 5 })
		end
		parts.lids[side] = lid
		parts.eyes[side] = box(beast, mid(side * 66, 24), px(62, 0), hex("FFE23D"), { Rotation = side * 6, round = 13 })
		parts.pupils[side] = box(parts.eyes[side], UDim2.fromScale(0.5, 0.5), UDim2.new(0, 11, 0.84, 0), INK, { round = 4 })
		box(beast, mid(side * 17, 62), px(20, 14), INK, { round = 7 })
		box(beast, mid(side * 74, 98), px(24, 54), WHITE, { Rotation = side * 6, round = 9 })
	end
	parts.mouth = box(beast, mid(0, 108), px(66, 0), INK, { round = 30, Visible = false })
	for i, name in { "z1", "z2", "z3" } do
		parts[name] = text(all, "z", at(170, -120), px(90, 90), 44 + i * 16, WHITE)
		parts[name .. "s"] = parts[name]:FindFirstChildOfClass("UIStroke")
	end
	-- Сугробы.
	box(all, at(-420, 560), px(1500, 700), hex("A9DDFB"), { round = 350 })
	box(all, at(470, 600), px(1700, 760), hex("CFECFD"), { round = 380 })
	box(all, at(0, 660), px(1500, 760), WHITE, { round = 380 })
	box(back, UDim2.new(0.5, 0, 1, 0), UDim2.new(1, 0, 0.12, 0), WHITE, { AnchorPoint = V2(0.5, 1) })
	local low = box(back, UDim2.fromScale(0.5, 0.5), UDim2.fromScale(1, 1), WHITE, { BackgroundTransparency = 1 })
	local lowScale = Instance.new("UIScale")
	lowScale.Parent = low
	-- Название на красной плите, буквы вразнобой.
	local sign = slab(low, UDim2.new(0.5, 0, 0, 112), 640, 136, 30, hex("FF4D5E"))
	parts.sign = sign
	local BIG, wide = 122, 0
	for _, letter in NAME do
		wide += letter[2] * BIG
	end
	local x = 320 - wide / 2
	for i, letter in NAME do
		local label = text(sign, letter[1], UDim2.fromOffset(x + letter[2] * BIG / 2, 66 + (i % 3 - 1) * 4), px(120, 130), BIG, if i > 7 then hex("FFE23D") else WHITE)
		label.Rotation, label.ZIndex = ({ -4, 3, -2, 4, -3 })[i % 5 + 1], 3
		table.insert(parts.letters, { label = label, x = x + letter[2] * BIG / 2, y = 66 + (i % 3 - 1) * 4, r = label.Rotation })
		x += letter[2] * BIG
	end
	-- Полоса: по чернильному жёлобу катится яйцо.
	local rail = slab(low, UDim2.new(0.5, 0, 1, -104), 660, 54, 15, INK)
	local track = box(rail, UDim2.fromScale(0.5, 0.5), px(632, 26), INK, { ZIndex = 3 })
	parts.fill = box(track, UDim2.fromScale(0, 0.5), UDim2.fromScale(0, 1), hex("FFE23D"), { AnchorPoint = V2(0, 0.5), round = 5 })
	local egg = box(track, UDim2.fromScale(0, 0.5), px(66, 78), INK, { round = 33 })
	box(egg, UDim2.fromScale(0.5, 0.5), px(60, 72), WHITE, { round = 30 })
	box(egg, UDim2.fromScale(0.5, 0.5), px(48, 60), hex("35B6FF"), { round = 24 })
	box(egg, UDim2.fromScale(0.5, 0.5), px(48, 16), WHITE)
	box(egg, UDim2.fromScale(0.5, 0.5), px(16, 16), hex("FF4D5E"), { Rotation = 45 })
	parts.egg = egg
	parts.number = text(low, "0%", UDim2.new(0.5, 0, 1, -40), px(220, 46), 40, WHITE)
	parts.scale, parts.lowScale, parts.all, parts.low, parts.back = scale, lowScale, all, low, back
	Toy.build(parts, back, box, text)
	-- Прозрачная кнопка на весь экран: ловит бросок и не пускает нажатия к кнопкам игры под экраном.
	local catch = Instance.new("TextButton")
	catch.Name, catch.Text, catch.BackgroundTransparency, catch.AutoButtonColor, catch.Size = "Catch", "", 1, false, UDim2.fromScale(1, 1)
	catch.Parent = back
	parts.catch = catch
	catch.InputBegan:Connect(function(input: InputObject)
		if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
			local p = V2(input.Position.X, input.Position.Y) - back.AbsolutePosition - back.AbsoluteSize / 2
			Toy.toss(p / scale.Scale, os.clock() - began, back.AbsoluteSize / 2 / scale.Scale, true)
		end
	end)
	screen.Parent = parent
	return screen
end

-- Кадр экрана: t секунды, k доля загрузки, view размер экрана.
function Loading.paint(t: number, k: number, view: Vector2)
	local s = math.clamp(math.min(view.Y / 720, view.X / 1180), 0.5, 1.6)
	parts.scale.Scale, parts.lowScale.Scale = s, s
	parts.low.Size = UDim2.fromScale(1 / s, 1 / s)
	parts.fill.Size = UDim2.fromScale(k, 1)
	parts.egg.Position = UDim2.fromScale(k, 0.5)
	parts.egg.Rotation = k * 1100
	parts.number.Text = `{math.floor(k * 100 + 0.5)}%`
	-- Загрузилось: открылся один глаз.
	local open = math.clamp((k - 0.985) / 0.015, 0, 1)
	open = math.max(open, Toy.paint(t, view / 2 / s, s, open))
	for i, name in { "z1", "z2", "z3" } do
		local u = (t * 0.32 + i / 3) % 1
		parts[name].Position = at(190 + u * 190, -96 - u * 44 + 8 * math.sin(u * 9)) -- в сторону: выше висит вывеска и отрезала бы буквы
		local faint = 1 - math.sin(u * math.pi) * (1 - open)
		parts[name].TextTransparency, parts[name .. "s"].Transparency = faint, faint
	end
end

-- Персонаж стоит на месте, пока экран закрыт.
local function pin(char: Model)
	local root = char:WaitForChild("HumanoidRootPart", 20)
	if held and root and root:IsA("BasePart") then
		root.Anchored = true
	end
end

-- Очередь имён: что нужно до входа (first), трасса своего мира (next), остальное от ближнего к дальнему (rest).
function Loading.plan(me: any, zones: { any }, names: { string }, eggs: any, post: boolean?): ({ string }, { string }, { string })
	local first, near, rest = {}, {}, {}
	local seen: { [string]: boolean } = {}
	local function put(to: { string }, id: string)
		if not seen[id] then
			seen[id] = true
			table.insert(to, id)
		end
	end
	-- Всё, что встретится в мире: предметы, яйцо, хранитель, хозяин ворот, горки.
	local function world(to: { string }, i: number)
		local z = zones[i]
		if z then
			put(to, z.guard)
			for _, id in names do
				if string.find(id, "^" .. z.id .. "_") and #id - #z.id <= 7 or string.find(id, "^%a+_" .. z.id) and not string.find(id, "^shell_") then
					put(to, id)
				end
			end
		end
	end
	local function places(to: { string })
		for _, id in names do
			for _, mask in PLACES do
				if string.find(id, mask) then
					put(to, id)
				end
			end
		end
	end
	-- Яйцо открывают в первые минуты: скорлупа и все, кто может вылупиться.
	local function egg(to: { string }, id: string)
		put(to, "shell_" .. string.sub(id, 5))
		put(to, "hatch_eye")
		for _, tier in eggs[id].tiers do
			for _, item in tier.items do
				put(to, item.id)
			end
		end
	end
	local home = 1
	if me:GetAttribute("Intro") == false then
		for _, list in { FILM, CAVE } do
			for _, id in list do
				put(first, id)
			end
		end
		world(near, 1)
		egg(near, "egg_snow")
		for _, id in CAMP do
			put(near, id)
		end
		put(near, "run_1")
		places(near)
	else
		for _, id in CAMP do
			put(first, id)
		end
		places(first)
		for i, z in zones do
			if ((me:GetAttribute("Speed") :: number?) or 0) >= z.need or ((me:GetAttribute("Best") :: number?) or 0) >= z.start then
				home = i
			end
		end
		put(first, "run_" .. math.ceil(((me:GetAttribute("Tread") :: number?) or 1) / 2))
		put(near, (me:GetAttribute("Sled") :: string?) or "sled_start")
	end
	for id in string.gmatch((me:GetAttribute("Team") :: string?) or "", "([%w_]+):%w+:%d+") do
		put(first, id)
	end
	-- Пока идёт почта, морж стоит у самого спавна: он сразу за входом, перед трассой.
	if post then
		put(near, "egg_radiant")
		for _, id in names do
			if string.find(id, "^post_") then
				put(near, id)
			end
		end
	end
	world(near, home)
	for id in string.gmatch((me:GetAttribute("Nests") :: string?) or "", "([%w_]+)@") do
		put(first, id)
		egg(near, id)
	end
	egg(near, "egg_" .. zones[home].id)
	for _, id in { "coin", "ramp", "boost", "chest", "snowball", "magnet", "shield" } do
		put(near, id)
	end
	-- Дальше то, что бывает в любом мире, потом следующие миры по порядку, потом звери по именам.
	for _, id in names do
		if string.find(id, "^ob_") or string.find(id, "^hatch_") then
			put(rest, id)
		end
	end
	for i = home + 1, #zones do
		world(rest, i)
		egg(rest, "egg_" .. zones[i].id)
	end
	for i = home - 1, 1, -1 do
		world(rest, i)
	end
	for _, id in names do
		put(rest, id)
	end
	return first, near, rest
end

-- Что в вещи качается из сети. SurfaceAppearance сюда нельзя: её ColorMap игре читать запрещено, и такая одежда на персонаже роняла загрузку.
local CONTENT: { [string]: { string } } = {
	MeshPart = { "MeshId", "TextureID" }, SpecialMesh = { "MeshId", "TextureId" }, Decal = { "Texture" }, Texture = { "Texture" }, Shirt = { "ShirtTemplate" }, Pants = { "PantsTemplate" },
	ShirtGraphic = { "Graphic" }, ParticleEmitter = { "Texture" }, Trail = { "Texture" }, Beam = { "Texture" }, Sound = { "SoundId" }, ImageLabel = { "Image" },
}
-- Модель разбирается на файлы: полоса считает файлы, и одна тяжёлая модель не сходит за один зависший файл. Скачанное второй раз не просим.
local got: { [string]: boolean } = {}
local function mark(o: Instance, set: { [string]: boolean }): boolean -- true: в наборе такого ещё не было
	local new = false
	for _, name in CONTENT[o.ClassName] or {} do
		local id = (o :: any)[name]
		if id ~= "" and not got[id] and not set[id] then
			set[id] = true
			new = true
		end
	end
	return new
end
local function split(list: { Instance }, seen: { [string]: boolean }?): { Instance }
	local out: { Instance } = {}
	local met = seen or {}
	local function take(o: Instance)
		if mark(o, met) then
			table.insert(out, o)
		end
	end
	for _, item in list do
		take(item)
		for _, o in item:GetDescendants() do
			take(o)
		end
	end
	return out
end

-- Загружает список по workers штук сразу и двигает свою долю полосы. Не пришёл или завис: просим ещё, но после остальных.
local urgent = 0 -- сцена ждёт свои модели прямо сейчас: тихая докачка уступает
local function fetch(list: { Instance }, key: string, workers: number, quiet: boolean?)
	local queue, tries = split(list), {} :: { [Instance]: number }
	local all, next, done, live = #queue, 0, 0, 0
	for _ = 1, math.min(workers, all) do
		live += 1
		task.spawn(function()
			while next < #queue do
				if quiet and urgent > 0 then
					task.wait(0.1)
					continue
				end
				next += 1
				local item, since = queue[next], os.clock()
				local good: boolean? = nil
				task.spawn(function()
					local fine = true
					pcall(ContentProvider.PreloadAsync :: any, ContentProvider, { item }, function(_: string, status: Enum.AssetFetchStatus)
						fine = fine and status ~= Enum.AssetFetchStatus.Failure and status ~= Enum.AssetFetchStatus.TimedOut
					end)
					good = fine
				end)
				while good == nil and os.clock() - since < STUCK do
					task.wait()
				end
				local n = (tries[item] or 0) + 1
				tries[item] = n
				if good then
					mark(item, got)
				elseif n < TRIES then
					table.insert(queue, item)
					task.wait(0.3)
					continue
				end
				done += 1;
				(share :: any)[key] = math.max((share :: any)[key], done / all) -- второй проход полосу назад не ведёт
			end
			live -= 1
		end)
	end
	while live > 0 do
		task.wait()
	end
	(share :: any)[key] = 1
end

-- Сцене нужны эти модели: качает их раньше всей остальной очереди и ждёт, но не дольше limit секунд. Скачанное возвращается сразу.
function Loading.now(list: { Instance }, limit: number)
	local left = split(list)
	if #left == 0 then
		return
	end
	local busy, since = true, os.clock()
	urgent += 1
	task.spawn(function()
		fetch(left, "now", WORKERS)
		busy = false
	end)
	while busy and os.clock() - since < limit do
		task.wait()
	end
	urgent -= 1
end
-- Уже скачано?
function Loading.has(list: { Instance }): boolean
	return #split(list) == 0
end

local function load()
	local models = ReplicatedStorage:WaitForChild("Models")
	while not game:IsLoaded() do
		share.come = math.min(1, #models:GetChildren() / ((Workspace:GetAttribute("Models") :: number?) or 400))
		task.wait(0.1)
	end
	share.come = 1
	-- Кто пришёл, известно с первой записью сервера: новичку сначала фильм, остальным лагерь.
	local player = Players.LocalPlayer
	while player:GetAttribute("Intro") == nil and os.clock() - began < LIMIT do
		task.wait()
	end
	local shared = ReplicatedStorage:WaitForChild("Shared")
	local palettes = require(shared:WaitForChild("Palettes")) :: { [string]: string }
	local assets = require(shared:WaitForChild("Assets")) :: { [string]: string }
	local names = {}
	for _, model in models:GetChildren() do
		table.insert(names, model.Name)
	end
	table.sort(names)
	local first, near, rest = Loading.plan(player, (require(shared:WaitForChild("Zones")) :: any).list, names, (require(shared:WaitForChild("Eggs")) :: any).eggs, workspace:GetAttribute("Post") == true)
	local seen: { [string]: boolean } = {}
	local function skin(to: { Instance }, key: string)
		if palettes[key] and not seen[key] then
			seen[key] = true
			local d = Instance.new("Decal")
			d.Texture = palettes[key]
			table.insert(to, d)
		end
	end
	local function files(list: { string }): { Instance }
		local out: { Instance } = {}
		for _, id in list do
			local model = models:FindFirstChild(id)
			if model then
				table.insert(out, model)
				skin(out, id .. ":normal")
			end
		end
		return out
	end
	local start, tail = files(first), {}
	for key, id in assets do
		local o: any = Instance.new(if key == "studs" then "Decal" else "Sound")
		o[if key == "studs" then "Texture" else "SoundId"] = id
		table.insert(if string.find(key, "^voices") then tail else start, o) -- голоса зверей вход не держат
	end
	fetch(start, "first", WORKERS)
	if player:GetAttribute("Intro") == false then
		share.next = 1 -- новичок лагеря сразу не увидит
	end
	fetch(files(near), "next", WORKERS)
	while gui do -- пока экран закрыт, очередь у того, что стоит вокруг
		task.wait(0.2)
	end
	for _, o in files(rest) do
		table.insert(tail, o)
	end
	for key in palettes do
		skin(tail, key)
	end
	fetch(tail, "rest", QUIET, true)
end

-- Всё, что стоит в мире на самом деле: лагерь или фильм, звери, одежда персонажей. Повторяет, пока появляется новое.
local function around()
	local seen: { [string]: boolean } = {}
	repeat
		local list = split({ Workspace }, seen)
		fetch(list, "near", WORKERS)
		for _ = 1, 6 do -- звери строятся по одному за кадр
			task.wait()
		end
	until #list == 0
end

-- Персонаж приходит раньше своей одежды, а фильм снимает с него копию.
function Loading.dressed()
	local player = Players.LocalPlayer
	local since = os.clock()
	while not player:HasAppearanceLoaded() and os.clock() - since < DRESS do
		task.wait()
	end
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
	-- Пробел и геймпад кидают в нос.
	local keys = UserInputService.InputBegan:Connect(function(input: InputObject)
		if input.KeyCode == Enum.KeyCode.Space or input.KeyCode == Enum.KeyCode.ButtonA then
			local size = parts.back.AbsoluteSize
			Toy.toss(V2(math.random(-90, 90), math.random(70, 170)), os.clock() - began, size / 2 / parts.scale.Scale, true)
		end
	end)
	local link: RBXScriptConnection
	link = RunService.RenderStepped:Connect(function(dt: number)
		if not gui then
			link:Disconnect()
			keys:Disconnect()
			return
		end
		-- Последние проценты за постройкой лагеря: сто и открытый глаз только тогда, когда правда пора.
		local real = if parts.done then 1 else 0.24 * share.come + 0.5 * share.first + 0.12 * share.near + 0.1 * share.next
		shown += (real - shown) * (1 - math.exp(-dt * (if parts.done then 14 else 7)))
		if real - shown < 0.003 then
			shown = real
		end
		Loading.paint(os.clock() - began, shown, (Workspace.CurrentCamera :: Camera).ViewportSize)
	end)
	task.spawn(load)
end

-- Ждёт, пока можно начинать. also: построенный интерфейс, его картинки тоже нужны сразу. camp: игрок уже стоит в лагере, иначе за экраном построен фильм.
-- last: последнее дело под экраном, когда всё скачано.
function Loading.ready(also: Instance, camp: boolean, last: (() -> ())?)
	if not gui then
		return
	end
	local pictures, world = false, false
	task.spawn(function()
		pcall(ContentProvider.PreloadAsync, ContentProvider, { also })
		pictures = true
	end)
	task.spawn(function()
		pcall(around) -- сломалось на чьей-то вещи: игра всё равно начинается
		world = true
	end)
	while true do
		local passed = os.clock() - began
		local enough = pictures and world and share.first == 1
		if (enough and (not camp or share.next == 1 or passed > PATIENCE)) or passed > LIMIT then
			break
		end
		task.wait()
	end
	if last then
		last()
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
	parts.catch.Visible = false -- экран уезжает, нажатия уже для игры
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
