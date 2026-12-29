--!strict
-- Окно «Вдвоём»: выходит один раз после заезда, как только игрок закрыл итог. Пять сцен настоящей игры идут разом:
-- как позвать друга и что он делает в санях. Сцена это 66 кадров на пяти листах (tools/ui/clips.py), конец
-- растворяется в начале: рывка назад нет. Лист не больше 1024: крупнее Roblox сжимает вдвое, а номера клеток считает по-старому,
-- и в окошко попадали четыре кадра сразу или чернота.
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
	{ "invite", { "84032795259113", "95592860354251", "108980913010816", "126365291324407", "114425099764473" }, C.blue, 4.57 },
	{ "throw", { "109141189548131", "77280832485145", "80955986795258", "112185129355977", "123479328044073" }, C.cyan, 3.07 },
	{ "bat", { "73697766626750", "127829406452559", "121270161546997", "121373356342488", "126138274045796" }, C.green, 3.87 },
	{ "swap", { "131841380201079", "91322089096601", "103835364700221", "91958943774603", "116440088547987" }, C.violet, 4.07 },
	{ "save", { "107623608230155", "105552373619649", "90501727335677", "135099505559998", "117917730081534" }, C.red, 5.0 },
} :: { any }
local W, H, COLS, PAGE, COUNT = 340, 186, 3, 15, 66 -- кадр, сколько их в ряду, на листе и всего
local MELT = 0.45 -- секунд конец сцены тает поверх начала
local WIDE, TALL = 1240, 634
local HOLD = 4 -- сколько секунд окно нельзя закрыть
local TAP, HIT = 1, 0.62 -- в первой сцене до этой секунды видна кнопка «Позвать», палец жмёт на секунде HIT

local layer: Frame
local sheet: ImageLabel? = nil
local after: (() -> ())? = nil
local pics: { { ImageLabel } } = {} -- листы каждой сцены, верхний последний
local later: any, hand: Frame, ask: ImageLabel, press: UIScale
local clock, loading, ready = 0, false, false

-- Грузим заранее, пока игрок едет. Пришли не все листы: окно подождёт следующего заезда, с чёрными клетками оно не выходит.
local kept: { ImageLabel } = {}
function Duo.load()
	if loading or ready or State.data.settings.duo == true or State.data.runs < 1 then
		return
	end
	loading = true
	for _, clip in if #kept == 0 then CLIPS else {} do
		for _, id in clip[2] do
			table.insert(kept, Ui.new("ImageLabel", { Image = "rbxassetid://" .. id }))
		end
	end
	task.spawn(function()
		local good = 0
		pcall(function()
			ContentProvider:PreloadAsync(kept, function(_, status: Enum.AssetFetchStatus)
				good += if status == Enum.AssetFetchStatus.Success then 1 else 0
			end)
		end)
		loading, ready = false, good >= #kept
	end)
end

function Duo.close()
	if sheet then
		sheet:Destroy()
		sheet, pics = nil, {}
		table.clear(kept)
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

-- Кадр сцены в доле u: лист с ним виден, остальные прозрачны. Конец сцены лежит на последних листах, начало на первом, поэтому они видны вместе.
local function frame(pages: { ImageLabel }, u: number, fade: number)
	local n = math.clamp(math.floor(u * COUNT), 0, COUNT - 1)
	local pic = pages[n // PAGE + 1]
	n %= PAGE
	pic.ImageRectOffset, pic.ImageTransparency = V2(n % COLS * W + 2, n // COLS * H + 2), fade
end
-- Кадры и палец на время clock.
function Duo.step(dt: number)
	clock += dt
	for i, pages in pics do
		local long = CLIPS[i][4]
		local loop = long - MELT
		local at = clock % loop
		for _, pic in pages do
			pic.ImageTransparency = 1
		end
		frame(pages, at / long, 0)
		if clock >= loop and at < MELT then
			frame(pages, (loop + at) / long, at / MELT)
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
		local pic = Ui.new("Frame", { BackgroundColor3 = Ui.INK, BorderSizePixel = 0, Position = UDim2.fromOffset(10, 10), Size = UDim2.new(1, -20, 0, 208), ClipsDescendants = true }, card)
		Ui.new("UICorner", { CornerRadius = UDim.new(0, 14) }, pic)
		local pages = {}
		for k, id in clip[2] do
			pages[k] = Ui.new("ImageLabel", { Name = "Clip", BackgroundTransparency = 1, Image = "rbxassetid://" .. id, ImageRectSize = V2(W - 4, H - 4), Size = UDim2.fromScale(1, 1), ZIndex = k }, pic)
			Ui.new("UICorner", { CornerRadius = UDim.new(0, 14) }, pages[k])
		end
		table.insert(pics, pages)
		local text = L.t("duo_" .. clip[1])
		Ui.text(card, text, UDim2.fromOffset(14, 218), UDim2.new(1, -28, 0, 38), Ui.fitpx(text, 360, 29, true))
		if i == 1 then
			ask = Ui.panel(pic, UDim2.fromScale(0.5, 0.5), UDim2.fromOffset(250, 70), C.blue, V2(0.5, 0.5))
			Ui.text(ask, L.t("duo_call"), UDim2.fromOffset(12, 0), UDim2.new(1, -24, 1, -7), Ui.fitpx(L.t("duo_call"), 220, 28, true))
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
