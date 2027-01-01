--!strict
-- «Что нового»: сверху съёмка владельца, как он катается на быке, снизу коротко, что добавили и что починили.
-- Кому: играл раньше и ещё ни разу не ездил верхом. Один раз, в лагере, когда игрок стоит и ничем не занят.
-- Ролик это листы по шесть кадров: видео в Roblox стоит 2 000 Robux и требует паспорта. Режет листы tools/promo/sheets.sh.
-- Новое обновление: сменить KEY (и список SETTINGS на сервере), листы и строки news_ в L10n.
local ReplicatedFirst = game:GetService("ReplicatedFirst")
local Workspace = game:GetService("Workspace")
local Loading = require(ReplicatedFirst:WaitForChild("First"):WaitForChild("Loading"))
local Build = require(script.Parent.Build)
local Deal = require(script.Parent.Deal)
local DuelHud = require(script.Parent.DuelHud)
local Env = require(script.Parent.Env)
local Hud = require(script.Parent.Hud)
local L = require(script.Parent.L10n)
local Sound = require(script.Parent.Sound)
local State = require(script.Parent.State)
local Ui = require(script.Parent.Ui)
local World = require(script.Parent.World)

local News = {}
local KEY = "n_ride"
local ADDED, FIXED = { "news_ride", "news_grow", "news_home" }, { "news_best", "news_sled", "news_stay" }
local SHEETS = {
	87301876844054, 84782118324872, 97599714754783, 100427689176261, 116177739075079, 107628604240106,
	81792874436437, 97748871327995, 136604188214761, 91824424148300, 99368694342311, 122293734576528,
	101446689416107, 129420799045673, 136268629794902, 132436084924858, 105901727149906, 101337421524697,
	123099394224227, 82640559899892, 109889957834769, 95169449383763, 79714012557906, 91931812441857,
}
local PER, FPS = 6, 30 -- кадров на листе, два в ряд; в секунду
local CELL, PAD, FRAME = Vector2.new(512, 340), Vector2.new(2, 3), Vector2.new(508, 334)
local AHEAD = 6 -- столько следующих листов держим готовыми, 1,2 с. Все сразу заняли бы 100 МБ памяти телефона
local C, V2, MID, LEFT = Ui.C, Vector2.new, Vector2.new(0.5, 0.5), Enum.TextXAlignment.Left
local OPEN, SHUT = 0.3, 0.16
local WAIT = 40 -- столько секунд другие окна уступают этому

local layer: Frame
local sheet: any = nil
local state = "" -- load, ready, fail
local since: number? = nil
local back: boolean? = nil -- зашёл не в первый раз

function News.due(): boolean
	local data = State.data
	return data ~= nil and back == true and state ~= "fail" and data.settings[KEY] ~= true and (data.did.ride or 0) == 0 and next(data.pets) ~= nil
end
local function seen()
	if State.data.settings[KEY] ~= true then
		State.data.settings[KEY] = true
		task.spawn(Hud.ask, "Setting", KEY, true)
	end
end

local function picture(i: number): string
	return "rbxassetid://" .. SHEETS[i]
end
local function load()
	state = "load"
	task.spawn(function()
		local all: { Instance } = {}
		for i in SHEETS do
			table.insert(all, Ui.new("ImageLabel", { Image = picture(i) }))
		end
		Loading.now(all, 60)
		state = if Loading.has(all) then "ready" else "fail" -- не скачалось: в другой раз
		for _, one in all do
			one:Destroy()
		end
	end)
end

-- Ролик: лист с кадром на весь экранчик, следующие стоят под ним точкой, чтобы смена не мигала.
local function film(s: any, dt: number)
	local long = #SHEETS * PER
	local at = (s.at + dt * FPS) % long
	local i = at // PER + 1
	local now = s.pages[i]
	if now and s.top ~= i and not Env.test and not now.IsLoaded then
		return -- лист ещё не готов: стоим на прошлом кадре
	end
	s.at = at
	local keep = {}
	for k = 0, AHEAD do
		keep[(i - 1 + k) % #SHEETS + 1] = true
	end
	for k in keep do
		if not s.pages[k] then
			s.pages[k] = Ui.new("ImageLabel", { Name = "Page" .. k, BackgroundTransparency = 1, BorderSizePixel = 0, Image = picture(k), ImageRectOffset = PAD, ImageRectSize = FRAME, Size = UDim2.fromOffset(1, 1) }, s.screen)
		end
	end
	local page = s.pages[i]
	local n = at // 1 % PER
	page.ImageRectOffset = V2(n % 2, n // 2) * CELL + PAD
	if s.top ~= i then
		page.Size, page.ZIndex = UDim2.fromScale(1, 1), 2
		s.top = i
		for k, one in s.pages do
			if not keep[k] then
				one:Destroy()
				s.pages[k] = nil
			end
		end
	end
end

local function finish(quick: boolean) -- quick: игрок уже занят другим, кнопками распоряжаются там
	sheet.root:Destroy()
	sheet = nil
	Build.steer(true)
	if not quick then
		Hud.show(true)
	end
end
function News.open(): boolean
	return sheet ~= nil
end
function News.close()
	if sheet and not sheet.out then
		sheet.out = 0
	end
end

-- На компьютере и планшете список под роликом, на телефоне справа: там экран низкий.
local function build(): any
	local size, view = layer.Size, Env.view()
	local W, H = view.X * size.X.Scale, view.Y * size.Y.Scale -- в точках окна
	local low = Ui.phone()
	local w, h = if low then 1330 else 760, if low then 560 else 680
	local top = if low then 112 else 64 -- полоса Roblox
	local z = math.min(1.15, (W - 24) / w, (H - top - 52) / h)
	local root = Ui.box(layer, UDim2.new(), UDim2.fromScale(1, 1))
	root.Name, root.Active = "News", true
	local veil = Ui.new("Frame", { Name = "Veil", BackgroundColor3 = Ui.INK, BackgroundTransparency = 1, BorderSizePixel = 0, Size = UDim2.fromScale(1, 1) }, root)
	local box = Ui.box(root, UDim2.fromOffset(W / 2, top + (H - top - 20) / 2), UDim2.fromOffset(w, h), MID)
	local scale = Ui.scale(box)
	Ui.panel(box, UDim2.new(), UDim2.fromScale(1, 1), C.slate, nil, "card").Name = "Plate"
	local wide = 712
	local high = if low then 428 else 400
	local back = Ui.new("Frame", { Name = "Film", BackgroundColor3 = Color3.new(1, 1, 1), BorderSizePixel = 0, Position = UDim2.fromOffset(24, 46), Size = UDim2.fromOffset(wide, high) }, box)
	local screen = Ui.new("Frame", { Name = "Screen", BackgroundColor3 = Ui.INK, BorderSizePixel = 0, ClipsDescendants = true, Position = UDim2.fromOffset(6, 6), Size = UDim2.new(1, -12, 1, -12) }, back)
	local title = L.t("news_title")
	Ui.title(box, title, UDim2.fromOffset(28, -18), Ui.fitpx(title, w - 150, 62, true))
	local col = if low then w - wide - 78 else (w - 68) / 2
	local line = if low then 56 else 42
	local px = if low then 31 else 23
	for i, one in { { "news_new", ADDED, C.yellow }, { "news_fixed", FIXED, C.green } } :: { any } do
		local x = if low then wide + 52 else 28 + (i - 1) * (col + 12)
		local y = if low then 70 + (i - 1) * 240 else 46 + high + 30
		Ui.tag(box, L.t(one[1]), UDim2.fromOffset(x, y), if low then 30 else 24, one[3], V2(0, 0.5), if i == 1 then -3 else 2)
		for k, key in one[2] do
			local text = L.t(key)
			local label = Ui.text(box, text, UDim2.fromOffset(x, y + (if low then 30 else 22) + (k - 1) * line), UDim2.fromOffset(col, line), px, { align = LEFT, wrap = true })
			label.Name = key
			while label.TextSize > 15 and not label.TextFits do
				label.TextSize -= 1
			end
		end
	end
	local text = L.t("news_go")
	local go = Ui.button(box, text, UDim2.fromOffset(if low then 24 + wide / 2 else w / 2, h - (if low then 46 else 8)), UDim2.fromOffset(300, 80), C.green, function()
		if sheet and not sheet.out then
			sheet.go = true
			News.close()
		end
	end, { px = Ui.fitpx(text, 250, 36, true), anchor = MID })
	go.frame.Name = "Go"
	Deal.close(box, UDim2.new(1, -18, 0, 8), News.close)
	return { root = root, view = view, size = size, veil = veil, scale = scale, z = z, screen = screen, pages = {}, at = 0, t = 0 }
end

-- Раз в секунду, когда игрок свободен в лагере. Второе: остальным окнам подождать.
function News.tick(): (boolean, boolean)
	if sheet or not News.due() or World.indoors then
		return false, false
	end
	since = since or os.clock()
	if state == "" then
		load()
	end
	local player = Env.player
	local hum = player.Character and player.Character:FindFirstChildOfClass("Humanoid")
	local now = Workspace:GetServerTimeNow()
	local busy = not hum or hum.Health <= 0 or hum.Sit or hum.MoveDirection.Magnitude > 0.1 -- идёт сам: не останавливаем
		or player:GetAttribute("Mount") ~= nil or ((player:GetAttribute("Snowman") :: number?) or 0) > now or Env.build or DuelHud.open()
		or ((Workspace:GetAttribute("YetiEvent") :: number?) or 0) > now -- йети проснулся и раздаёт яйца
	if state ~= "ready" or busy then
		return false, os.clock() - (since :: number) < WAIT
	end
	News.show()
	return true, true
end
function News.show()
	Hud.hush()
	Hud.show(false)
	Build.steer(false)
	sheet = build()
	Sound.play("whoosh", 0.9, 0.5)
end

function News.step(dt: number)
	local s = sheet
	if s.view ~= Env.view() or s.size ~= layer.Size then -- телефон повернули: слова встают заново, ролик идёт дальше
		local new = build()
		new.t, new.at, new.out, new.go = s.t, s.at, s.out, s.go
		s.root:Destroy()
		sheet, s = new, new
	end
	s.t += dt
	local k = math.min(1, s.t / OPEN)
	local grow = 1 + 2.2 * (k - 1) ^ 3 + 1.2 * (k - 1) ^ 2
	if s.out then
		s.out += dt
		k = math.max(0, 1 - s.out / SHUT)
		grow = k
		if s.out >= SHUT then
			local go = s.go
			finish(false)
			if go and Hud.open then
				Hud.open("pets")
			end
			return
		end
	end
	s.veil.BackgroundTransparency = 1 - 0.55 * k
	s.scale.Scale = s.z * math.max(0.001, grow)
	film(s, dt)
	if s.t > 2 then
		seen()
	end
end
function News.update(dt: number)
	if back == nil and State.data then
		back = State.data.runs >= 1
	end
	if not sheet then
		return
	elseif Env.player:GetAttribute("Running") == true or Hud.training then
		finish(true) -- уже едем
	elseif DuelHud.open() then
		finish(false) -- друг зовёт: ответить важнее
	else
		News.step(math.min(dt, 0.1))
	end
end

function News.init()
	layer = Ui.screen("News", 6)
end
return News
