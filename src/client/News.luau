--!strict
-- «Что нового»: сверху живой момент, как катаются на быке, снизу коротко, что добавили и что починили.
-- Выходит один раз у тех, кто играл до обновления: в лагере, когда игрок стоит и ничем не занят. Новичок всё это проходит в обучении.
-- Новое обновление: сменить KEY (и список SETTINGS на сервере), ролик и строки news_ в L10n.
local ReplicatedFirst = game:GetService("ReplicatedFirst")
local Workspace = game:GetService("Workspace")
local Loading = require(ReplicatedFirst:WaitForChild("First"):WaitForChild("Loading"))
local Build = require(script.Parent.Build)
local Deal = require(script.Parent.Deal)
local DuelHud = require(script.Parent.DuelHud)
local DuoFilm = require(script.Parent.DuoFilm)
local Env = require(script.Parent.Env)
local Hud = require(script.Parent.Hud)
local L = require(script.Parent.L10n)
local Sound = require(script.Parent.Sound)
local State = require(script.Parent.State)
local Ui = require(script.Parent.Ui)
local World = require(script.Parent.World)

local News = { film = "ride" }
local KEY = "n_ride"
local ADDED, FIXED = { "news_ride", "news_grow", "news_home" }, { "news_bull", "news_stay", "news_shell" }
local C, V2, MID, LEFT = Ui.C, Vector2.new, Vector2.new(0.5, 0.5), Enum.TextXAlignment.Left
local PLACE = CFrame.new(20000, 0, -20000) -- сцена стоит здесь, рядом с лагерем её нет
local PART = 0.38 -- доля экрана под словами, там же в ролике пустой снег
local LEAST, MOST = 0.0015, 0.006 -- сколько секунд кадра можно тратить на сборку
local DOWN, UP = 0.16, 0.26 -- экран закрывается белым и открывается
local WAIT = 40 -- столько секунд другие окна уступают этому

local layer: Frame
local sheet: any = nil
local film: any = nil
local state = "" -- load, ready, fail
local since: number? = nil
local fresh: boolean? = nil -- вошёл ещё новичком

local function smooth(u: number): number
	u = math.clamp(u, 0, 1)
	return u * u * (3 - 2 * u)
end

-- Кому: уже играл раньше, этого обновления ещё не видел.
function News.due(): boolean
	local data = State.data
	return data ~= nil and fresh == false and state ~= "fail" and data.settings[KEY] ~= true and data.runs >= 1 and (data.settings.g_done == true or data.rebirths > 0)
end
local function seen()
	if State.data.settings[KEY] ~= true then
		State.data.settings[KEY] = true
		task.spawn(Hud.ask, "Setting", KEY, true)
	end
end

local function load()
	state = "load"
	task.spawn(function()
		local art = DuoFilm.art(News.film)
		Loading.now(art, 30)
		if not Loading.has(art) then
			state = "fail" -- не скачалось: в другой раз
			return
		end
		local from, budget = os.clock(), LEAST
		film = DuoFilm.new(News.film, Workspace, PLACE, function()
			if os.clock() - from > budget then
				budget = math.clamp(task.wait() * 0.1, LEAST, MOST)
				from = os.clock()
			end
		end)
		state = "ready"
	end)
end
local function drop()
	if film then
		film:destroy()
		film = nil
	end
	state = ""
end

local function finish(quick: boolean) -- quick: игрок уже занят другим, камерой и кнопками распоряжаются там
	sheet.root:Destroy()
	sheet = nil
	World.stage, Env.stage = nil, false
	Build.steer(true)
	if not quick then
		local cam = Env.camera()
		cam.CameraType, cam.FieldOfView = Enum.CameraType.Custom, 70
		Hud.show(true)
	end
	drop()
end
function News.open(): boolean
	return sheet ~= nil
end
function News.close()
	if sheet and not sheet.out then
		sheet.out = 0
	end
end

local function build(): any
	local size, view = layer.Size, Env.view()
	local W, H = view.X * size.X.Scale, view.Y * size.Y.Scale -- в точках окна
	local root = Ui.box(layer, UDim2.new(), UDim2.fromScale(1, 1))
	root.Name, root.Active = "News", true
	local edge, high = 32, H * PART
	local top = H - high
	local plate = Ui.panel(root, UDim2.fromOffset(edge / 2, top), UDim2.fromOffset(W - edge, high - edge / 2), C.slate, nil, "card")
	plate.Name = "Plate"
	local title = L.t("news_title")
	Ui.title(root, title, UDim2.fromOffset(edge + 6, 34), Ui.fitpx(title, W - 2 * edge - 110, 64, true))
	local wide = 280 -- кнопка справа
	local col = (W - 2 * edge - wide - 60) / 2
	local line = (high - edge / 2 - 86) / 3
	for i, one in { { "news_new", ADDED, C.yellow }, { "news_fixed", FIXED, C.green } } :: { any } do
		local x = edge + 14 + (i - 1) * (col + 20)
		local tag = Ui.tag(root, L.t(one[1]), UDim2.fromOffset(x, top + 6), 26, one[3], V2(0, 0.5), if i == 1 then -3 else 2)
		tag.ZIndex = 3
		for k, key in one[2] do
			local text = L.t(key)
			local label = Ui.text(root, text, UDim2.fromOffset(x, top + 42 + (k - 1) * line), UDim2.fromOffset(col, line), Ui.fitpx(text, col, 30), { align = LEFT, wrap = true })
			label.Name = key
			while label.TextSize > 16 and not label.TextFits do
				label.TextSize -= 1
			end
		end
	end
	local text = L.t("news_go")
	local go = Ui.button(root, text, UDim2.fromOffset(W - edge - 12 - wide / 2, top + high / 2 - edge / 4), UDim2.fromOffset(wide, 96), C.green, function()
		if sheet and not sheet.out then
			sheet.go = true
			News.close()
		end
	end, { px = Ui.fitpx(text, wide - 50, 38, true), anchor = MID })
	go.frame.Name = "Go"
	Deal.close(root, UDim2.new(1, -62, 0, 62), News.close)
	local veil = Ui.new("Frame", { Name = "Veil", BackgroundColor3 = Color3.new(1, 1, 1), BackgroundTransparency = 1, BorderSizePixel = 0, Size = UDim2.fromScale(1, 1), ZIndex = 20 }, root)
	return { root = root, view = view, size = size, veil = veil, t = 0 }
end

-- Раз в секунду, когда игрок свободен в лагере. Второе: остальным окнам подождать.
function News.tick(): (boolean, boolean)
	if fresh then
		seen() -- на питомце катался в обучении
		return false, false
	elseif sheet or not News.due() or World.indoors then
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
	Env.stage = true
	Hud.hush()
	Hud.show(false)
	Build.steer(false)
	sheet = build()
	sheet.cover = 0
	Sound.play("whoosh", 0.9, 0.5)
end

function News.step(dt: number)
	local s = sheet
	if s.view ~= Env.view() or s.size ~= layer.Size then -- телефон повернули: слова встают заново, ролик идёт дальше
		local new = build()
		new.t, new.cover, new.lift, new.out, new.go = s.t, s.cover, s.lift, s.out, s.go
		new.veil.BackgroundTransparency = s.veil.BackgroundTransparency
		new.on, new.shown = s.on, s.shown
		s.root:Destroy()
		sheet, s = new, new
	end
	if s.out then
		s.out += dt
		s.veil.BackgroundTransparency = 1 - smooth(s.out / DOWN)
		if s.out >= DOWN then
			local go = s.go
			finish(false)
			if go then
				if Hud.open then
					Hud.open("pets")
				end
			end
			return
		end
	elseif s.cover then
		s.cover += dt
		s.veil.BackgroundTransparency = 1 - smooth(s.cover / DOWN)
		if s.cover >= DOWN then -- под белым: камера уходит к ролику или он начинается заново
			if not s.on then
				film:show(true)
				World.stage = film:light()
			end
			s.on, s.t, s.spray, s.cover, s.lift = true, 0, true, nil, -0.08
		end
	elseif s.lift then
		s.lift += dt
		s.veil.BackgroundTransparency = smooth(s.lift / UP)
		if s.lift >= UP then
			s.lift = nil
		end
	end
	if not s.on then
		return
	end
	s.t += dt
	s.shown = (s.shown or 0) + dt
	if s.shown > 2 then
		seen()
	end
	local cam = Env.camera()
	if cam.CameraType ~= Enum.CameraType.Scriptable then
		cam.CameraType = Enum.CameraType.Scriptable
	end
	cam.CFrame, cam.FieldOfView = film:step(s.t)
	film:spray(s.t, s.spray)
	s.spray = false
	for _, one in film:heard(s.t) do
		Sound.play(one[1], one[2], one[3] * 0.5)
	end
	if s.t >= film.long - DOWN and not s.cover and not s.out then
		s.cover = 0
	end
end
function News.update(dt: number)
	if fresh == nil and State.data then
		fresh = State.data.settings.g_done ~= true and State.data.rebirths == 0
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
