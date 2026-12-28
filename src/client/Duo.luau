--!strict
-- Окно «Вдвоём»: выходит один раз после заезда, как только игрок закрыл итог. Пять сцен настоящей игры идут разом:
-- как позвать друга и что он делает в санях. Сцена это лист из 66 кадров (tools/ui/clips.py), конец
-- растворяется в начале: рывка назад нет.
local ContentProvider = game:GetService("ContentProvider")
local DrillHud = require(script.Parent.DrillHud)
local Env = require(script.Parent.Env)
local Hud = require(script.Parent.Hud)
local L = require(script.Parent.L10n)
local Sound = require(script.Parent.Sound)
local State = require(script.Parent.State)
local Ui = require(script.Parent.Ui)

local Duo = {}
local C, V2 = Ui.C, Vector2.new
local CLIPS = { -- последнее число: сколько секунд идёт
	{ "invite", "128500009902846", C.blue, 4.57 },
	{ "throw", "71646020809989", C.cyan, 3.07 },
	{ "bat", "84608070926127", C.green, 3.87 },
	{ "swap", "123909225401765", C.violet, 4.07 },
	{ "save", "81524147892032", C.red, 5.0 },
} :: { any }
local W, H, COLS, COUNT = 340, 186, 6, 66
local MELT = 0.45 -- секунд конец сцены тает поверх начала
local WIDE, TALL = 1240, 634
local HOLD = 4 -- сколько секунд окно нельзя закрыть
local TAP, HIT = 1, 0.62 -- в первой сцене до этой секунды видна кнопка «Позвать», палец жмёт на секунде HIT

local layer: Frame
local sheet: ImageLabel? = nil
local after: (() -> ())? = nil
local pics: { { ImageLabel } } = {} -- сцена и её тающий конец
local later: any, hand: Frame, ask: ImageLabel, press: UIScale
local clock, loaded = 0, false

-- Грузим заранее, пока игрок едет: окно открывается сразу с картинками.
function Duo.load()
	if loaded or State.data.settings.duo == true or State.data.runs < 1 then
		return
	end
	loaded = true
	local all = {}
	for _, clip in CLIPS do
		table.insert(all, Ui.new("ImageLabel", { Image = "rbxassetid://" .. clip[2] }))
	end
	task.spawn(function()
		pcall(function()
			ContentProvider:PreloadAsync(all)
		end)
	end)
end

function Duo.close()
	if sheet then
		sheet:Destroy()
		sheet, pics = nil, {}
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

local function frame(pic: ImageLabel, u: number)
	local n = math.clamp(math.floor(u * COUNT), 0, COUNT - 1)
	pic.ImageRectOffset = V2(n % COLS * W + 2, n // COLS * H + 2)
end
-- Кадры и палец на время clock.
function Duo.step(dt: number)
	clock += dt
	for i, two in pics do
		local long = CLIPS[i][4]
		local loop = long - MELT
		local at = clock % loop
		frame(two[1], at / long)
		local old = clock >= loop and at < MELT
		two[2].ImageTransparency = if old then at / MELT else 1
		if old then
			frame(two[2], (loop + at) / long)
		end
	end
	local at = clock % (CLIPS[1][4] - MELT)
	ask.Visible, hand.Visible = at < TAP, at < TAP
	-- Палец подходит снизу, жмёт, кнопка проседает и отпускает.
	local push = math.max(0, 1 - math.abs(at - HIT) / 0.13)
	local come = 1 - math.min(1, at / (HIT - 0.14))
	hand.Position = UDim2.new(0.5, 50 + come * 40, 0.5, 14 + come * come * 70 - push * 10)
	press.Scale = 1 - push * 0.1
	local left = math.ceil(HOLD - clock)
	later.label.Text = if left > 0 then tostring(left) else L.t("duo_later")
end

-- again: игрок сам открыл окно ещё раз, закрыть можно сразу.
function Duo.show(go: (() -> ())?, again: boolean?)
	Duo.close()
	after, clock = go, if again then HOLD else 0
	Hud.quiet(true)
	local f = Ui.sheet(layer, UDim2.fromScale(0.5, if Ui.phone() then 0.5 else 0.52), UDim2.fromOffset(WIDE, TALL), nil, C.orange, Ui.fill(WIDE, TALL, true))
	f.Name = "Duo"
	sheet = f
	Ui.title(f, L.t("duo_title"), UDim2.new(0.5, 0, 0, 16), 50, V2(0.5, 0)).ZIndex = 3
	for i, clip in CLIPS do
		local card = Ui.panel(f, UDim2.fromOffset(22 + (i - 1) % 3 * 400, 76 + (i - 1) // 3 * 270), UDim2.fromOffset(394, 266), clip[3], nil, "card")
		local pic = Ui.new("ImageLabel", {
			Name = "Clip",
			BackgroundColor3 = Ui.INK, BorderSizePixel = 0, Image = "rbxassetid://" .. clip[2], ImageRectSize = V2(W - 4, H - 4),
			Position = UDim2.fromOffset(10, 10), Size = UDim2.new(1, -20, 0, 208), ClipsDescendants = true,
		}, card)
		Ui.new("UICorner", { CornerRadius = UDim.new(0, 14) }, pic)
		local old = pic:Clone()
		old.BackgroundTransparency, old.Name, old.Position, old.Size, old.Parent = 1, "Old", UDim2.new(), UDim2.fromScale(1, 1), pic
		table.insert(pics, { pic, old })
		local text = L.t("duo_" .. clip[1])
		Ui.text(card, text, UDim2.fromOffset(14, 218), UDim2.new(1, -28, 0, 38), Ui.fitpx(text, 360, 29, true))
		if i == 1 then
			ask = Ui.panel(pic, UDim2.fromScale(0.5, 0.5), UDim2.fromOffset(250, 70), C.blue, V2(0.5, 0.5))
			Ui.text(ask, L.t("duo_call"), UDim2.fromOffset(12, 0), UDim2.new(1, -24, 1, -7), Ui.fitpx(L.t("duo_call"), 220, 28, true))
			press = Ui.scale(ask, 1)
			hand = DrillHud.mitten(pic)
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
		if clock >= HOLD then
			leave()
		end
	end, { px = 26 })
	later.frame.Name = "Later"
	Duo.step(0)
	if not Env.test then
		Sound.play("win")
	end
end

-- Пора ли: обучение пройдено, свои заезды уже были, окна ещё не видел.
function Duo.due(): boolean
	local data = State.data
	return data ~= nil and data.settings.duo ~= true and data.runs >= 2 and (data.settings.g_done == true or data.rebirths > 0)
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
