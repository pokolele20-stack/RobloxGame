--!strict
-- Окно «Вдвоём»: выходит один раз после заезда, как только игрок закрыл итог. Пять сцен настоящей игры идут разом:
-- как позвать друга и что он делает в санях. Сцены живые (DuoFilm), из тех же моделей, что в заезде.
-- Всё скачивается, собирается и прогревается заранее, пока игрок едет: окно выходит уже резким и не ждёт.
local ReplicatedFirst = game:GetService("ReplicatedFirst")
local Loading = require(ReplicatedFirst:WaitForChild("First"):WaitForChild("Loading"))
local DrillHud = require(script.Parent.DrillHud)
local DuoFilm = require(script.Parent.DuoFilm)
local Env = require(script.Parent.Env)
local Hud = require(script.Parent.Hud)
local L = require(script.Parent.L10n)
local Sound = require(script.Parent.Sound)
local State = require(script.Parent.State)
local Ui = require(script.Parent.Ui)
local Zones = require(game:GetService("ReplicatedStorage"):WaitForChild("Shared"):WaitForChild("Zones"))

local Duo = {}
local C, V2 = Ui.C, Vector2.new
local CLIPS = { { "invite", C.blue }, { "throw", C.cyan }, { "bat", C.green }, { "swap", C.violet }, { "save", C.red } } :: { any }
local WIDE, TALL = 1240, 634
local HOLD = 4 -- сколько секунд окно нельзя закрыть
local TAP, HIT = 1, 0.62 -- в первой сцене до этой секунды видна кнопка «Позвать», палец жмёт на секунде HIT
local BUDGET = 0.0015 -- сколько секунд кадра можно тратить на сборку сцен
local WARM = 12 -- сколько кадров сцена рисуется почти прозрачной, чтобы её картинки попали в видеопамять

local layer: Frame
local sheet: ImageLabel? = nil
local after: (() -> ())? = nil
local films: { [string]: any } = {} -- готовые сцены
local slots: { [string]: Frame } = {} -- окошки карточек, куда их вставить
local later: any, hand: Frame, ask: ImageLabel, press: UIScale
local clock, wait, loading, ready = 0, HOLD, false, false

local function build(name: string, breathe: (() -> ())?)
	local view = Ui.new("ViewportFrame", { Name = "Clip", BorderSizePixel = 0, Size = UDim2.fromScale(1, 1) })
	Ui.new("UICorner", { CornerRadius = UDim.new(0, 14) }, view)
	local film = DuoFilm.new(name, view, breathe)
	film.age = 9
	films[name] = film
end
-- Сцены одна за другой: скачать, собрать по частям, прогреть на экране. Окно уже открыто: готовая сцена сразу встаёт в карточку.
local function prepare()
	if loading or ready then
		return
	end
	loading = true
	task.spawn(function()
		local since = os.clock()
		local function breathe()
			if os.clock() - since > BUDGET then
				task.wait()
				since = os.clock()
			end
		end
		local good = true
		for _, clip in CLIPS do
			local name = clip[1]
			local art = DuoFilm.art(name)
			Loading.now(art, 60)
			if not Loading.has(art) then
				good = false
				break -- не скачалось: окно подождёт следующего раза
			end
			since = os.clock()
			if not films[name] then
				build(name, breathe)
			end
			local view = films[name].view
			local plain = view.BackgroundTransparency
			view.ImageTransparency, view.BackgroundTransparency, view.Size, view.Parent = 0.99, 1, UDim2.fromOffset(374, 208), layer
			for i = 1, WARM do
				films[name]:step(i / WARM * 4)
				task.wait()
			end
			view.ImageTransparency, view.BackgroundTransparency, view.Size, view.Parent = 0, plain, UDim2.fromScale(1, 1), nil
			if slots[name] then
				films[name].age, view.Parent = 0, slots[name]
			end
		end
		loading, ready = false, good
		if not sheet and State.data.settings.duo == true then
			Duo.drop() -- окно успели закрыть
		end
	end)
end
-- Качаем и собираем заранее, пока игрок едет.
function Duo.load()
	if not Env.test and State.data.settings.duo ~= true and State.data.runs >= 1 then
		prepare()
	end
end

function Duo.drop()
	if loading then
		return -- достроит и уберёт сам
	end
	for _, film in films do
		film:destroy()
	end
	table.clear(films)
	ready = false
end
function Duo.close()
	if sheet then
		for _, film in films do
			film.view.Parent = nil
		end
		sheet:Destroy()
		sheet = nil
		table.clear(slots)
		Duo.drop()
		Hud.quiet(Hud.window ~= nil)
	end
end
local function leave()
	local go = after
	after = nil
	Duo.close()
	if go then
		go()
	end
end

-- Сцены и палец на время clock.
function Duo.step(dt: number)
	clock += dt
	for name, film in films do
		if slots[name] then
			film:step(clock)
			if film.age < 0.3 then -- достроена при открытом окне: проступает из цвета неба
				film.age += dt
				film.view.ImageTransparency = math.clamp(1 - film.age / 0.3, 0, 1)
			end
		end
	end
	local first: any = films.invite
	local at = if first then clock % (first.long / 30) else 0
	ask.Visible, hand.Visible = at < TAP, at < TAP
	-- Палец подходит снизу, жмёт, кнопка проседает и отпускает.
	local push = math.max(0, 1 - math.abs(at - HIT) / 0.13)
	local come = 1 - math.min(1, at / (HIT - 0.14))
	hand.Position = UDim2.fromOffset(150 + come * 34, 42 + come * come * 60 - push * 9)
	press.Scale = 1 - push * 0.1
	local left = math.ceil(wait - clock)
	later.label.Text = if left > 0 then tostring(left) else L.t("duo_later")
end

-- again: игрок сам открыл окно ещё раз, закрыть можно сразу.
function Duo.show(go: (() -> ())?, again: boolean?)
	Duo.close()
	after, clock = go, 0
	wait = if again then 0 else HOLD
	Hud.quiet(true)
	local f = Ui.sheet(layer, UDim2.fromScale(0.5, if Ui.phone() then 0.5 else 0.52), UDim2.fromOffset(WIDE, TALL), nil, C.orange, Ui.fill(WIDE, TALL, true))
	f.Name = "Duo"
	sheet = f
	Ui.title(f, L.t("duo_title"), UDim2.new(0.5, 0, 0, 16), 50, V2(0.5, 0)).ZIndex = 3
	for i, clip in CLIPS do
		local card = Ui.panel(f, UDim2.fromOffset(22 + (i - 1) % 3 * 400, 76 + (i - 1) // 3 * 270), UDim2.fromOffset(394, 266), clip[2], nil, "card")
		local pic = Ui.new("Frame", { BackgroundColor3 = Zones.list[DuoFilm.SETS[clip[1]].world].sky, BorderSizePixel = 0, Position = UDim2.fromOffset(10, 10), Size = UDim2.new(1, -20, 0, 208), ClipsDescendants = true }, card)
		Ui.new("UICorner", { CornerRadius = UDim.new(0, 14) }, pic)
		if Env.test and not films[clip[1]] then
			build(clip[1])
		end
		slots[clip[1]] = pic
		local film = films[clip[1]]
		if film and film.view.Parent ~= layer then -- в layer она ещё прогревается и встанет сама
			film.view.Parent = pic
		end
		local text = L.t("duo_" .. clip[1])
		Ui.text(card, text, UDim2.fromOffset(14, 218), UDim2.new(1, -28, 0, 38), Ui.fitpx(text, 360, 29, true))
		if i == 1 then
			-- Слева вверху только горы: друг и сани видны целиком.
			ask = Ui.panel(pic, UDim2.fromOffset(112, 38), UDim2.fromOffset(204, 58), C.blue, V2(0.5, 0.5))
			Ui.text(ask, L.t("duo_call"), UDim2.fromOffset(10, 0), UDim2.new(1, -20, 1, -7), Ui.fitpx(L.t("duo_call"), 178, 24, true))
			press = Ui.scale(ask, 1)
			hand = DrillHud.mitten(pic)
			ask.ZIndex, hand.ZIndex = 8, 9
		end
	end
	-- Шестая клетка: позвать прямо сейчас. Друг уже здесь: сразу зов в сани или выбор, начатый заезд отменяется, иначе он уехал бы без друга.
	-- Никого нет: приглашение Roblox. Звать нельзя совсем: кнопка просто закрывает окно.
	local x, y = 822, 346
	Ui.sticker(f, "sled_husky", UDim2.fromOffset(x + 197, y + 52), UDim2.fromOffset(136, 136)).Rotation = -5
	local call = Hud.mate and Hud.mate() ~= nil or Hud.invite ~= nil
	local big = Ui.button(f, L.t(if call then "duo_call" else "duo_ok"), UDim2.fromOffset(x, y + 100), UDim2.fromOffset(394, 96), C.green, function()
		local kind = Hud.mate and Hud.mate()
		if Hud.friend_ and (kind == "one" or kind == "many") then
			after = nil
			Duo.close()
			Hud.friend_()
			return
		elseif Hud.friend_ and kind then
			Hud.friend_()
		elseif Hud.invite then
			Hud.invite()
		end
		leave()
	end, { px = Ui.fitpx(L.t("duo_call"), 340, 40, true) })
	big.frame.Name = "Call"
	later = Ui.button(f, "", UDim2.fromOffset(x + 97, y + 204), UDim2.fromOffset(200, 60), C.slate, function()
		if clock >= wait then
			leave()
		end
	end, { px = 26 })
	later.frame.Name = "Later"
	if not Env.test then
		prepare()
	end
	Duo.step(0)
	if not Env.test then
		Sound.play("win")
	end
end

-- Пора ли: обучение пройдено, свои заезды уже были, окна ещё не видел.
function Duo.due(): boolean
	local data = State.data
	return data ~= nil and (ready or Env.test) and data.settings.duo ~= true and data.runs >= 1 and (data.settings.g_done == true or data.rebirths > 0)
end

function Duo.update(dt: number)
	if sheet and (Hud.window or not Hud.home()) then
		after = nil
		Duo.close() -- открыли окно или уехали
	elseif sheet then
		Duo.step(dt)
	end
end

function Duo.init()
	layer = Ui.screen("Duo", 6)
	-- Итог закрыт. true: окно вышло, начатое (новый заезд) продолжится после него.
	Hud.duo = function(go: any?): boolean
		if not Duo.due() then
			return false
		end
		State.data.settings.duo = true
		task.spawn(Hud.ask, "Setting", "duo", true)
		Duo.show(go)
		return true
	end
end

return Duo
