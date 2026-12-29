--!strict
-- Экран: указатель и записки в лагере, приборы заезда, спасение, итог.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")
local UserInputService = game:GetService("UserInputService")
local MarketplaceService = game:GetService("MarketplaceService")
local Shared = ReplicatedStorage:WaitForChild("Shared")
local Balance = require(Shared:WaitForChild("Balance"))
local Zones = require(Shared:WaitForChild("Zones"))
local Products = require(Shared:WaitForChild("Products"))
local Packs = require(Shared:WaitForChild("Packs"))
local Sim = require(Shared:WaitForChild("Sim"))
local PetData = require(Shared:WaitForChild("PetData"))
local Eggs = require(Shared:WaitForChild("Eggs"))
local Track = require(Shared:WaitForChild("Track"))
local Weather = require(Shared:WaitForChild("Weather"))
local Journey = require(Shared:WaitForChild("Journey"))
local Net = require(ReplicatedStorage:WaitForChild("LihFolk"):WaitForChild("Net"))
local Env = require(script.Parent.Env)
local Ui = require(script.Parent.Ui)
local L = require(script.Parent.L10n)
local State = require(script.Parent.State)
local Sound = require(script.Parent.Sound)
local World = require(script.Parent.World)
local Controls = require(script.Parent.Controls)
local PetIcon = require(script.Parent.PetIcon)
local Advice = require(script.Parent.Advice)

local Hud = {
	open = nil :: ((string, boolean?) -> ())?, -- открыть окно по имени, ставит Windows
	run_ = nil :: ((world: number?) -> ())?, -- начать заезд, ставит Main
	offer = nil :: ((string) -> ())?, -- показать, что в наборе, ставит Offer
	person = nil :: ((Player) -> ())?, -- нажали на игрока в списке, ставит Main
	invite = nil :: (() -> ())?, -- позвать друга в игру, ставит Duel
	train_ = nil :: ((string) -> ())?, -- тренировать зверя, ставит Main
	training = false, -- идёт тренировка или игра на дорожке: заезд, окна и круги лагеря ждут
	milling = false, -- из них именно игра на дорожке, ставит Mill
	mill_ = nil :: ((boolean?) -> ())?, -- играть на дорожке, ставит Main. true: по шагу обучения
	snow_ = nil :: (() -> ())?, -- кнопка снежка, ставит Snow
	leaveMill = nil :: (() -> ())?, -- сойти с дорожки, ставит CampView
	world = nil :: number?, -- из какого мира был последний заезд, если его выбирали
	onMill = nil :: (() -> ())?, -- игра не началась, игрок бежит в лагере, ставит CampView
	goMill = nil :: (() -> ())?, -- встать на неё, ставит CampView
	-- Стрелки указателя. Внутри окна это вкладки.
	SIGNS = {
		{ id = "m_pets", tabs = { "pets", "nests", "index", "tracks" }, pic = "storm_wolf.normal", color = Ui.C.red, body = Ui.C.cyan },
		{ id = "m_up", tabs = { "upgrades", "garage", "trade" }, pic = "sled_husky", color = Ui.C.orange, body = Ui.C.blue },
		{ id = "m_rebirth", tabs = { "rebirth" }, pic = "tuft", color = Ui.C.leaf, body = Color3.fromHex("2BC7C0") },
		{ id = "m_today", tabs = { "quests", "gifts", "daily", "top" }, pic = "treat", color = Ui.C.pink, body = Ui.C.violet },
		{ id = "shop", tabs = { "shop" }, pic = "potion_luck", color = Ui.C.violet, body = Ui.C.pink },
		{ id = "settings", tabs = { "settings" }, pic = "gear", color = Ui.C.slate, body = Ui.C.blue },
	},
	dug = 0, -- монеты за откопанные ноги в этом заезде: их считает SnowTrail
	marks = {} :: { [string]: boolean }, -- где игрока что-то ждёт
	window = nil :: string?, -- какое окно открыто, ставит Windows
	hint = "", -- подсказка в лагере, её выбирает CampView
}
local C, V2 = Ui.C, Vector2.new
local LEFT, RIGHT = Enum.TextXAlignment.Left, Enum.TextXAlignment.Right
local camp: Frame, ride: Frame, over: Frame, pops: Frame, popsTop: Frame, cover: Frame, flash: Frame
local refs: { [string]: any } = {}
local shownSpeed, shownCoins = 0, 0
local danger: { Frame } = {}
local lines: { { f: Frame, a: number, r: number, v: number } } = {}
local onMill = false -- игрок бежит на дорожке: внизу «Играть», «Стоп» и «Старт»
local mobile = UserInputService.TouchEnabled and not UserInputService.KeyboardEnabled

---------------------------------------------------------------------------
-- Лагерь
---------------------------------------------------------------------------
local function buildSignpost(parent: Instance)
	local post = Ui.box(parent, UDim2.fromOffset(16, 124), UDim2.fromOffset(230, 640))
	refs.post = post
	-- Стрелка рядом с первой кнопкой сворачивает меню, у края экрана остаётся она одна.
	refs.menu = Ui.button(parent, "", UDim2.fromOffset(222, 132), UDim2.fromOffset(48, 50), C.ink, function()
		Hud.fold("f_menu")
	end, { quiet = true })
	refs.menu.frame.Name = "FoldMenu"
	refs.menuArrow = Ui.pic(refs.menu.frame, "arrow", UDim2.new(0.5, 0, 0.5, -3), UDim2.fromOffset(28, 28), nil, V2(0.5, 0.5))
	refs.menuMark = Ui.badge(refs.menu.frame, UDim2.new(1, -4, 0, 4), 19)
	-- Пока ни один товар за Robux не создан, магазину показывать нечего.
	local selling = false
	for _, list in { Products.passes, Products.products } do
		for key in list do
			selling = selling or Hud.sold(key)
		end
	end
	if not selling then
		for i, sign in Hud.SIGNS do
			if sign.id == "shop" then
				table.remove(Hud.SIGNS, i)
				break
			end
		end
	end
	local TILT = { -1.6, 1.2, -1, 1.5, -1.2, 1 }
	for i, sign in Hud.SIGNS do
		local text = L.t(sign.id)
		local b = Ui.button(post, "", UDim2.fromOffset(0, (i - 1) * 80), UDim2.fromOffset(200, 70), sign.color, function()
			if Hud.open then
				Hud.open(sign.tabs[1]) -- всегда то, что написано на кнопке; где что-то ждёт, показывает значок на вкладке
			end
		end)
		local shine = Ui.pic(b.frame, "slant", UDim2.new(1, -9, 0, 5), UDim2.fromOffset(52, 54), Ui.WHITE, V2(1, 0))
		shine.ImageTransparency, shine.ScaleType = 0.82, Enum.ScaleType.Stretch
		b.label.Text, b.label.TextXAlignment, b.label.TextSize = text, LEFT, Ui.fitpx(text, 98, 25, true)
		b.label.Position, b.label.Size, b.label.ZIndex = UDim2.fromOffset(92, 0), UDim2.new(1, -98, 1, 0), 2
		if sign.pic == "gear" then
			Ui.pic(b.frame, "gear", UDim2.fromOffset(42, 32), UDim2.fromOffset(62, 62), nil, V2(0.5, 0.5))
		else
			Ui.sticker(b.frame, sign.pic, UDim2.fromOffset(42, 26), UDim2.fromOffset(92, 92)).Rotation = -5
		end
		if sign.id == "m_rebirth" then
			-- Сколько осталось до перерождения, видно всегда.
			b.label.Size = UDim2.new(1, -98, 1, -20)
			refs.rebirthBar, refs.rebirthFill = Ui.bar(b.frame, UDim2.new(0, 92, 1, -27), UDim2.new(1, -108, 0, 11), C.yellow)
		end
		b.frame.Rotation = TILT[i]
		refs["button_" .. sign.id] = b.frame
		refs["sign" .. i] = Ui.badge(b.frame, UDim2.new(1, -8, 0, 6), 21)
	end
end

-- Карточка-кнопка: содержимое кладётся поверх.
local function note(parent: Instance, pos: UDim2, size: UDim2, anchor: Vector2, color: Color3, onClick: () -> ()): Ui.Button
	return Ui.button(parent, "", pos, size, color, onClick, { pic = "card", anchor = anchor })
end

-- Что игрок свернул. Помнится между входами. Во время обучения меню открыто: ведущий показывает на кнопки.
local folds: { [string]: boolean } = {}
local shut = false -- стартовый набор закрыт до следующего входа
local function folded(key: string): boolean
	if folds[key] == nil then
		return State.data ~= nil and State.data.settings[key] == true
	end
	return folds[key]
end

-- Крестик на углу карточки.
local function closer(parent: Instance, name: string, pos: UDim2, act: () -> ())
	local b = Ui.button(parent, "", pos, UDim2.fromOffset(42, 44), C.slate, act, { anchor = V2(0.5, 0.5), pic = "octo", quiet = true })
	b.frame.Name, b.frame.ZIndex = name, 5
	Ui.pic(b.frame, "cross", UDim2.new(0.5, 0, 0.5, -2), UDim2.fromOffset(18, 18), nil, V2(0.5, 0.5)).ZIndex = 5
end

-- Игроки сервера справа: место, лицо, имя, яйцо мира, до которого дошёл, скорость. Своя строка жёлтая.
-- У кого есть кубки гонок, вместо яйца они. Нажатие на чужую строку зовёт на гонку, админу открывает его панель: справа на ней зелёный значок гонки.
-- На телефоне строки выше, чтобы попасть пальцем, а видимых меньше: остальные листаются.
local function whoSize(): (number, number)
	return if Ui.phone() then 66 else 42, if Ui.phone() then 3 else 5
end
local quiet = false -- открыто окно
local whoKey = ""
local whoRows: { [Player]: { key: string, frame: GuiObject, speed: TextLabel } } = {} -- строка игрока живёт, пока на ней то же самое: обгоны только меняют места
local whoOther: number? = nil -- первая чужая строка: на неё показывает подсказка про гонку
-- Имя, которое влезает в ширину: длинное кончается точками.
local function clip(name: string, px: number, wide: number): string
	if Ui.wide(name, px) <= wide then
		return name
	end
	local n = utf8.len(name) or #name
	while n > 1 do
		n -= 1
		local cut = string.sub(name, 1, (utf8.offset(name, n + 1) or #name + 1) - 1) .. "…"
		if Ui.wide(cut, px) <= wide then
			return cut
		end
	end
	return name
end
-- Клетчатый флажок на зелёной плитке: сюда нажать, чтобы позвать на гонку.
local function raceMark(parent: Instance, size: number)
	local b = Ui.panel(parent, UDim2.new(1, -5, 0.5, -2), UDim2.fromOffset(size + 4, size), C.green, V2(1, 0.5), "chip")
	local cell = math.floor(size * 0.15 + 0.5)
	local flag = Ui.box(b, UDim2.new(0.5, 1, 0.5, -3), UDim2.fromOffset(cell * 3, cell * 3.4), V2(0.5, 0.5))
	local function piece(x: number, y: number, w: number, h: number, color: Color3)
		Ui.new("Frame", { BackgroundColor3 = color, BorderSizePixel = 0, Position = UDim2.fromOffset(x, y), Size = UDim2.fromOffset(w, h) }, flag)
	end
	piece(-3, 0, 3, cell * 3.4, Ui.INK) -- древко
	for x = 0, 2 do
		for y = 0, 1 do
			piece(x * cell, y * cell, cell, cell, if (x + y) % 2 == 0 then Ui.WHITE else Ui.INK)
		end
	end
end
local function showWho(force: boolean?)
	local rows: { { player: Player, speed: number, zone: number } } = {}
	for _, player in Env.players() do
		table.insert(rows, { player = player, speed = (player:GetAttribute("Speed") :: number?) or 0, zone = Zones.indexAt((player:GetAttribute("Best") :: number?) or 0) })
	end
	table.sort(rows, function(a: any, b: any)
		return if a.speed ~= b.speed then a.speed > b.speed else a.player.UserId < b.player.UserId
	end)
	local key = ""
	for _, row in rows do
		key ..= `{row.player.UserId}:{row.zone}:{row.player:GetAttribute("Admin")}:{row.player:GetAttribute("Wins")} `
	end
	-- Порядок прежний: меняются только числа, строка не пропадает из-под пальца.
	if key == whoKey and not force then
		for _, row in rows do
			whoRows[row.player].speed.Text = L.num(row.speed)
		end
		return
	end
	whoKey = key
	local list = refs.whoList
	refs.who.right.Text = tostring(#rows)
	local small = folded("f_who")
	local top = if refs.stepFill:GetAttribute("On") ~= true then 0 elseif folded("f_step") then 78 else 108
	list.Visible = not small and refs.who.frame.Visible
	refs.who.frame.Position, refs.who.frame.Size = UDim2.new(1, -20, 0, top), UDim2.fromOffset(if small then 160 else 300, 40)
	list.Position = UDim2.new(1, -320, 0, top + 42)
	local ROW, MAX = whoSize()
	local low = top + 42 + math.min(#rows, MAX) * ROW
	if refs.whoInvite then
		refs.whoInvite.Visible, refs.whoInvite.Position = list.Visible, UDim2.new(1, -20, 0, low)
	end
	refs.boosts.Position = UDim2.new(1, -24, 0, if small then top + 48 else low + 8 + (if refs.whoInvite then refs.whoInvite.Size.Y.Offset else 0))
	list.Size = UDim2.fromOffset(304, math.min(#rows, MAX) * ROW)
	whoOther = nil
	if not list:FindFirstChildOfClass("UIListLayout") then
		Ui.new("UIListLayout", { Padding = UDim.new(0, 2), SortOrder = Enum.SortOrder.LayoutOrder }, list)
	end
	local here: { [Player]: boolean } = {}
	for i, row in rows do
		here[row.player] = true
		local mine = row.player == Env.player
		if not mine then
			whoOther = whoOther or i
		end
		local look = `{ROW}:{row.zone}:{row.player:GetAttribute("Admin")}:{row.player:GetAttribute("Wins")}:{Env.player:GetAttribute("Admin")}:{L.ru}:{Ui.auto}`
		local old = whoRows[row.player]
		if old then
			if old.key == look then
				old.frame.LayoutOrder, old.speed.Text = i, L.num(row.speed)
				continue
			end
			old.frame:Destroy()
		end
		local size = UDim2.fromOffset(300, ROW - 2)
		local color = if mine then C.yellow else C.slate
		local f: GuiObject = if not mine or Env.player:GetAttribute("Admin")
			then Ui.button(list, "", UDim2.new(), size, color, function()
				if Hud.person then
					Hud.person(row.player)
				end
			end, { quiet = true, pic = "chip" }).frame
			else Ui.panel(list, UDim2.new(), size, color, nil, "chip")
		f.LayoutOrder = i
		local ink = if mine then Ui.INK else nil
		local big = ROW > 50
		local px = if big then 23 else 19
		local face = if big then 44 else 30
		Ui.new("ImageLabel", { BackgroundTransparency = 1, Image = `rbxthumb://type=AvatarHeadShot&id={row.player.UserId}&w=48&h=48`, AnchorPoint = V2(0, 0.5), Position = UDim2.new(0, 8, 0.5, -3), Size = UDim2.fromOffset(face, face) }, f)
		local left = face + 14
		local wins = (row.player:GetAttribute("Wins") :: number?) or 0
		local mark = if big then 40 else 28
		local wide = (if big then 142 else 154) - left -- дальше кубок с числом, скорость и значок гонки
		local name = clip(row.player.DisplayName, px, wide)
		Ui.text(f, name, UDim2.fromOffset(left, 0), UDim2.new(0, wide + 6, 1, -5), px, { align = LEFT, raw = true, color = if row.player:GetAttribute("Admin") and not mine then C.yellow else ink })
		if wins > 0 then
			Ui.cup(f, UDim2.new(0, left + wide + 18, 0.5, -3), 22)
			Ui.text(f, L.num(wins), UDim2.fromOffset(left + wide + 31, 0), UDim2.new(0, 28, 1, -5), Ui.fitpx(L.num(wins), 27, 17), { align = LEFT, color = ink })
		else
			Ui.sticker(f, Eggs.forZone(row.zone), UDim2.new(0, left + wide + 24, 0.5, -3), UDim2.fromOffset(38, 38))
		end
		local speed = Ui.text(f, L.num(row.speed), UDim2.new(1, if mine then -78 else -mark - 74, 0, 0), UDim2.new(0, if mine then 66 else 62, 1, -5), 19, { align = RIGHT, color = ink })
		if not mine then
			raceMark(f, mark)
		end
		whoRows[row.player] = { key = look, frame = f, speed = speed }
	end
	for player, row in whoRows do
		if not here[player] then
			row.frame:Destroy()
			whoRows[player] = nil
		end
	end
end
-- На какой высоте чужая строка списка, если она сейчас видна. Список прижат к правому краю.
function Hud.other(): number?
	local row, max = whoSize()
	local list: any = refs.whoList
	return if list.Visible and not quiet and whoOther and whoOther <= max then list.Position.Y.Offset + (whoOther - 0.5) * row else nil
end

-- Друга на сервере нет: кнопка под списком. Появляется, когда Roblox разрешает приглашать (Duel).
function Hud.who()
	if Hud.invite and not refs.whoInvite then
		local f = Ui.button(refs.who.frame.Parent, L.t("duel_invite"), UDim2.new(1, -20, 0, 0), UDim2.fromOffset(300, if Ui.phone() then 62 else 38), C.blue, function()
			if Hud.invite then
				Hud.invite()
			end
		end, { anchor = V2(1, 0), px = 20, quiet = true }).frame
		f.Name = "InviteFriend"
		refs.whoInvite = f
	end
	showWho(true)
end

-- Совет над кнопкой заезда: что купить или сделать сейчас. По карману: цена на зелёной плите, нажал и купил.
-- Не хватает: полоса, сколько накоплено, нажатие открывает нужное окно.
-- Числа на карточке меняются на месте: пересозданная под пальцем карточка теряла нажатие.
local tipKey, tipNumbers = "", ""
local tipLive: ((tip: any, coins: number) -> ())? = nil
local function showTip(data: any)
	-- Во время обучения советует ведущий.
	local tip = if not onMill and (data.settings.g_done or data.rebirths > 0) then Advice.pick(data) else nil
	local small = folded("f_tip")
	local key = if tip then `{tip.id}{tip.name}{tip.pic}{tip.cost}{tip.can}{small}` else ""
	local numbers = if tip then `{tip.now}{tip.next}{L.num(data.coins)}` else ""
	if key == tipKey then
		if tip and tipLive and numbers ~= tipNumbers then
			tipLive(tip, data.coins)
		end
		tipNumbers = numbers
		return
	end
	tipKey, tipNumbers, tipLive = key, numbers, nil
	if refs.tip then
		refs.tip:Destroy()
		refs.tip = nil
	end
	refs.best.Visible = tip == nil and not onMill
	refs.hintBoard.Position = UDim2.new(0.5, 0, 1, if not tip then -134 elseif small then -176 else -196)
	if not tip then
		return
	end
	if small then
		-- Свёрнут до картинки: зелёная, когда есть на что потратить.
		local b = Ui.button(refs.bottom, "", UDim2.new(0.5, 0, 1, -106), UDim2.fromOffset(66, 58), if tip.can then C.green else C.slate, function()
			Hud.fold("f_tip")
		end, { anchor = V2(0.5, 1), quiet = true })
		b.frame.Name = "TipSmall"
		Ui.sticker(b.frame, tip.pic, UDim2.new(0.5, 0, 0.5, -6), UDim2.fromOffset(62, 62))
		refs.tip = b.frame
		return
	end
	local f = Ui.button(refs.bottom, "", UDim2.new(0.5, 0, 1, -106), UDim2.fromOffset(430, 76), if tip.can then C.cyan else C.slate, function()
		if tip.can and tip.ask then
			if Hud.ask(table.unpack(tip.ask :: { any })) then
				Sound.play("buy")
			end
		elseif Hud.open then
			Hud.open(tip.window)
		end
	end, { pic = "card", anchor = V2(0.5, 1) }).frame
	f.Name = "Tip"
	refs.tip = f
	Ui.sticker(f, tip.pic, UDim2.fromOffset(46, 30), UDim2.fromOffset(98, 98)).Rotation = -5
	Ui.text(f, tip.name, UDim2.fromOffset(100, 6), UDim2.fromOffset(182, 32), Ui.fitpx(tip.name, 182, 23, true), { align = LEFT })
	local values = Ui.box(f, UDim2.new(), UDim2.fromScale(1, 1))
	Ui.change(values, tip.now, tip.next, 100, 34, 182, 21)
	local have: TextLabel?, fill: Frame? = nil, nil
	if tip.can then
		local plate = Ui.panel(f, UDim2.new(1, -14, 0.5, -3), UDim2.fromOffset(126, 50), C.green, V2(1, 0.5))
		local text = if tip.cost then L.num(tip.cost) else tip.verb or ""
		Ui.text(plate, text, UDim2.fromOffset(if tip.cost then -14 else 0, 0), UDim2.new(1, 0, 1, -5), Ui.fitpx(text, 106, 24, true))
		if tip.cost then
			Ui.sticker(plate, "coin", UDim2.new(0.5, Ui.wide(text, 24) / 2 + 6, 0.5, -3), UDim2.fromOffset(36, 36))
		end
	else
		local cost = tip.cost :: number
		have = Ui.text(f, L.t("of", L.num(data.coins), L.num(cost)), UDim2.new(1, -144, 0, 8), UDim2.fromOffset(126, 28), 18)
		local _, bar = Ui.bar(f, UDim2.new(1, -144, 0, 40), UDim2.fromOffset(126, 14), C.yellow)
		bar.Size = UDim2.fromScale(math.clamp(data.coins / cost, 0.03, 1), 1)
		fill = bar
	end
	tipLive = function(new: any, coins: number)
		values:ClearAllChildren()
		Ui.change(values, new.now, new.next, 100, 34, 182, 21)
		if have and fill then
			have.Text = L.t("of", L.num(coins), L.num(new.cost))
			fill.Size = UDim2.fromScale(math.clamp(coins / new.cost, 0.03, 1), 1)
		end
	end
	closer(f, "CloseTip", UDim2.new(1, -4, 0, 2), function()
		Hud.fold("f_tip")
	end)
end

-- Кнопка «Позвать друга»: в лагере и на листе итога. Кого звать, знает Together. Друг на сервере один: на кнопке его лицо и имя.
Hud.mate = nil :: (() -> (string?, Player?))? -- one: зовём этого друга, many: выбор, out: приглашение Roblox, nil: звать некого и нельзя
Hud.friend_ = nil :: (() -> ())?
local function friendButton(parent: Instance, kind: string, who: Player?, pos: UDim2, size: Vector2, anchor: Vector2, px: number): Ui.Button
	local b = Ui.button(parent, "", pos, UDim2.fromOffset(size.X, size.Y), C.blue, function()
		if Hud.friend_ then
			Hud.friend_()
		end
	end, { anchor = anchor })
	b.frame.Name = "Friend"
	local name = if kind == "one" and who then who.DisplayName else nil
	local text = if name then L.t("to_name", name) else L.t("to_friend")
	local left = 12
	if who and name then
		local ring = Ui.new("Frame", { BackgroundColor3 = C.yellow, BorderSizePixel = 0, AnchorPoint = V2(0, 0.5), Position = UDim2.new(0, 10, 0.5, -3), Size = UDim2.fromOffset(size.Y - 26, size.Y - 26) }, b.frame)
		local pic = Ui.new("ImageLabel", { BackgroundColor3 = C.slate, BorderSizePixel = 0, Image = `rbxthumb://type=AvatarHeadShot&id={who.UserId}&w=150&h=150`, Position = UDim2.fromOffset(3, 3), Size = UDim2.new(1, -6, 1, -6) }, ring)
		for _, o in { ring, pic } do
			Ui.new("UICorner", { CornerRadius = UDim.new(0.5, 0) }, o)
		end
		left = size.Y - 10
	end
	local wide = size.X - left - 10
	Ui.text(b.frame, text, UDim2.fromOffset(left, 0), UDim2.new(1, -left - 10, 1, -7), Ui.fitpx(text, wide, px), { wrap = true, raw = name ~= nil })
	return b
end
-- Кнопка в лагере слева от старта. Сменился сервер или друзья на нём: рисуется заново.
local friendKey = ""
function Hud.friends()
	local kind: string?, who: Player? = nil, nil
	if Hud.mate then
		kind, who = Hud.mate()
	end
	local data = State.data
	if not data or data.settings.g_done ~= true and data.rebirths == 0 then
		kind = nil -- идёт обучение: лишняя кнопка сбивает
	end
	local key = `{kind}:{if who then who.UserId else 0}`
	if key == friendKey then
		return
	end
	friendKey = key
	if refs.friend then
		refs.friend.frame:Destroy()
		refs.friend = nil
	end
	if kind then
		refs.friend = friendButton(refs.bottom, kind, who, UDim2.new(0.5, -160, 1, -8), V2(172, 80), V2(1, 1), if kind == "one" then 23 else 28)
		refs.friend.frame.Visible = refs.go.frame.Visible
	end
end

-- Круглая кнопка действия: картинка, слово и клавиша над ней. Стикер рисуется крупнее значка.
local function big(parent: Instance, text: string, key: string, pic: string, turn: number, pos: UDim2, size: number, color: Color3, act: () -> ()): Ui.Button
	local b = Ui.button(parent, text, pos, UDim2.fromOffset(size, size), color, act, { anchor = V2(1, 1), px = Ui.fitpx(text, size * 0.76, size * 0.21, true), pic = "octo", press = true })
	b.label.Position, b.label.Size = UDim2.fromScale(0, 0.58), UDim2.fromScale(1, 0.3)
	local face = b.label.Parent :: Frame
	face.ZIndex = 3
	Ui.pic(face, pic, UDim2.fromScale(0.5, 0.36), UDim2.fromScale(0.44, 0.44), nil, V2(0.5, 0.5)).Rotation = turn
	if not mobile then
		Ui.tag(b.frame, key, UDim2.fromScale(0.5, 0), 17, Ui.WHITE, V2(0.5, 0.6)).ZIndex = 4
	end
	return b
end

-- Кнопка снежка: в лагере справа от старта, в заезде слева от прыжка. Одна на бросок, пинок и «выбраться».
local SNOW: { [string]: { string } } = { throw = { "snow_throw", "snow_mitt", "F" }, kick = { "snow_kick", "snow_hero", "F" }, out = { "snow_out", "snow_hero", "Space" } }
type SnowButton = { b: Ui.Button, pics: { [string]: ImageLabel }, key: ImageLabel?, kind: string? }
local function snowButton(parent: Instance, pos: UDim2, size: number, anchor: Vector2): SnowButton
	local b = Ui.button(parent, "", pos, UDim2.fromOffset(size, size), C.cyan, function()
		if Hud.snow_ then
			Hud.snow_()
		end
	end, { anchor = anchor, px = 22, pic = "octo" })
	b.label.Position, b.label.Size = UDim2.fromScale(0, 0.64), UDim2.fromScale(1, 0.26);
	(b.label.Parent :: Frame).ZIndex = 3
	local pics = {}
	for _, name in { "snow_mitt", "snow_hero" } do
		pics[name] = Ui.sticker(b.frame, name, UDim2.fromScale(0.5, 0.34), UDim2.fromOffset(size * 0.86, size * 0.86), V2(0.5, 0.5))
		pics[name].ZIndex = 2
	end
	b.frame.Visible = false
	local key = nil
	if not mobile then
		key = Ui.tag(b.frame, "Space", UDim2.fromScale(0.5, 0), 17, Ui.WHITE, V2(0.5, 0.6));
		(key :: ImageLabel).ZIndex = 4
	end
	return { b = b, pics = pics, key = key, kind = nil }
end

local function buildCamp()
	local safe
	camp, safe = Ui.screen("Camp", 1)
	Ui.pic(safe, "bolt", UDim2.fromOffset(18, -4), UDim2.fromOffset(50, 50))
	refs.speed = Ui.text(safe, "0", UDim2.fromOffset(72, -4), UDim2.fromOffset(260, 48), 44, { align = LEFT, over = true })
	refs.rate = Ui.text(safe, "", UDim2.fromOffset(72, 6), UDim2.fromOffset(280, 34), 22, { align = LEFT, over = true, color = C.yellow })
	Ui.sticker(safe, "coin", UDim2.fromOffset(43, 72), UDim2.fromOffset(54, 54))
	refs.coins = Ui.text(safe, "0", UDim2.fromOffset(72, 49), UDim2.fromOffset(260, 46), 40, { align = LEFT, over = true })
	refs.mult = Ui.text(safe, "", UDim2.fromOffset(72, 58), UDim2.fromOffset(80, 34), 22, { align = LEFT, over = true, color = C.yellow })
	buildSignpost(safe)

	local bottom = Ui.box(camp, UDim2.new(0.5, 0, 1, -20), UDim2.fromOffset(900, 110), V2(0.5, 1))
	refs.bottom = bottom
	refs.go = Ui.button(bottom, "", UDim2.new(0.5, 0, 1, 0), UDim2.fromOffset(300, 98), C.green, function()
		Hud.race()
	end, { anchor = V2(0.5, 1), pic = "card" })
	refs.button_go = refs.go.frame
	Ui.title(refs.go.frame, L.t("go"), UDim2.new(0.5, 24, 0.5, -4), Ui.fitpx(L.t("go"), 200, 56, true), V2(0.5, 0.5))
	refs.goWorld = Ui.box(refs.go.frame, UDim2.new(0, 40, 0.5, -6), UDim2.fromOffset(116, 116), V2(0.5, 0.5)) -- мир, из которого поедет
	refs.best = Ui.text(bottom, "", UDim2.new(0.5, 0, 1, -102), UDim2.fromOffset(420, 28), 22, { anchor = V2(0.5, 1), over = true })
	-- Что делать новичку.
	refs.hintBoard = Ui.panel(bottom, UDim2.new(0.5, 0, 1, -134), UDim2.fromOffset(0, 54), C.yellow, V2(0.5, 1))
	refs.hint = Ui.text(refs.hintBoard, "", UDim2.new(), UDim2.new(1, 0, 1, -5), 26, { color = Ui.INK })

	-- На дорожке вместо них: играть, сойти, сразу в заезд.
	local belt = Ui.box(bottom, UDim2.new(), UDim2.fromScale(1, 1))
	belt.Name, belt.Visible = "Belt", false
	refs.belt = belt
	refs.play = Ui.button(belt, "", UDim2.new(0.5, 0, 1, 0), UDim2.fromOffset(300, 98), C.orange, function()
		if Hud.mill_ then
			Hud.mill_()
		end
	end, { anchor = V2(0.5, 1), pic = "card" })
	refs.play.frame.Name = "Play"
	Ui.pic(refs.play.frame, "bolt", UDim2.new(0, 48, 0.5, -6), UDim2.fromOffset(92, 92), nil, V2(0.5, 0.5)).Rotation = -8
	Ui.title(refs.play.frame, L.t("play"), UDim2.new(0.5, 40, 0, 34), Ui.fitpx(L.t("play"), 186, 46, true), V2(0.5, 0.5))
	refs.playHow = Ui.text(refs.play.frame, "", UDim2.fromOffset(94, 58), UDim2.new(1, -108, 0, 26), 20)
	refs.stop = Ui.button(belt, L.t("stop"), UDim2.new(0.5, -164, 1, -8), UDim2.fromOffset(150, 74), C.slate, function()
		if Hud.leaveMill then
			Hud.leaveMill()
		end
	end, { anchor = V2(1, 1), px = 28 })
	refs.stop.frame.Name = "StopMill"
	refs.race = Ui.button(belt, L.t("go"), UDim2.new(0.5, 164, 1, -8), UDim2.fromOffset(150, 74), C.green, function()
		Hud.race()
	end, { anchor = V2(0, 1), px = Ui.fitpx(L.t("go"), 122, 28, true) })
	refs.race.frame.Name = "RaceMill"
	refs.playKey = Ui.tag(refs.play.frame, "E", UDim2.fromOffset(18, 4), 19, Ui.WHITE, V2(0.5, 0.5))

	-- На дорожке полоса: сколько «Скорости» набрано до закрытого мира. Сами миры выбирают в окне по кнопке «Старт».
	local strip = Ui.box(safe, UDim2.new(0.5, 0, 0, 0), UDim2.fromOffset(460, 32), V2(0.5, 0))
	refs.worlds, strip.Name = strip, "Worlds"
	refs.worldBar, refs.worldFill = Ui.bar(strip, UDim2.new(), UDim2.fromScale(1, 1), C.green)
	refs.worldText = Ui.text(strip, "", UDim2.fromOffset(4, -1), UDim2.new(1, -8, 1, 0), 23, { over = true })
	refs.sky = Ui.text(safe, "", UDim2.new(0.5, 0, 0, 0), UDim2.fromOffset(600, 26), 19, { anchor = V2(0.5, 0), over = true })
	refs.event = Ui.text(safe, "", UDim2.new(0.5, 0, 0, 24), UDim2.fromOffset(700, 30), 23, { anchor = V2(0.5, 0), over = true })
	-- Путь каюра: одна цель, всегда на экране.
	local step = note(safe, UDim2.new(1, -20, 0, -2), UDim2.fromOffset(330, 98), V2(1, 0), C.blue, function()
		Hud.follow()
	end)
	refs.step = step
	closer(step.frame, "CloseStep", UDim2.new(0, 6, 1, -10), function()
		Hud.fold("f_step")
	end)
	refs.stepSmall = Ui.button(safe, "", UDim2.new(1, -20, 0, -2), UDim2.fromOffset(74, 70), C.blue, function()
		Hud.fold("f_step")
	end, { anchor = V2(1, 0), quiet = true })
	refs.stepSmall.frame.Name = "StepSmall"
	refs.stepText = Ui.text(step.frame, "", UDim2.fromOffset(108, 10), UDim2.new(1, -124, 0, 46), 21, { align = LEFT, wrap = true })
	refs.stepBar, refs.stepFill = Ui.bar(step.frame, UDim2.new(0, 108, 1, -34), UDim2.new(1, -206, 0, 13), C.yellow)
	refs.stepHave = Ui.text(step.frame, "", UDim2.new(1, -96, 1, -40), UDim2.fromOffset(78, 24), 17, { align = RIGHT })
	refs.boosts = Ui.text(safe, "", UDim2.new(1, -24, 0, 108), UDim2.fromOffset(300, 110), 20, { anchor = V2(1, 0), align = RIGHT, over = true, top = true })
	-- Игроки сервера: кто на какой скорости и до какого мира дошёл.
	refs.who = Ui.button(safe, L.t("who"), UDim2.new(1, -20, 0, 108), UDim2.fromOffset(300, 40), C.violet, function()
		Hud.fold("f_who")
	end, { anchor = V2(1, 0), px = 21, align = LEFT, quiet = true })
	refs.who.right.TextSize = 21
	refs.whoList = Ui.scroll(safe, UDim2.new(1, -320, 0, 150), UDim2.fromOffset(304, 0))
	refs.whoList.Name = "Who"
	-- Зелья: сколько есть. Сюда же прилетает каждое новое.
	local potions = note(camp, UDim2.new(1, -24, 1, -24), UDim2.fromOffset(152, 112), V2(1, 1), C.violet, function()
		if Hud.open then
			Hud.open("potions")
		end
	end)
	potions.frame.Name = "Potions"
	Ui.sticker(potions.frame, "potion_coins", UDim2.fromOffset(50, 42), UDim2.fromOffset(88, 88)).Rotation = -14
	Ui.sticker(potions.frame, "potion_speed", UDim2.fromOffset(92, 40), UDim2.fromOffset(100, 100)).Rotation = 8
	Ui.text(potions.frame, L.t("potions"), UDim2.new(0, 6, 1, -40), UDim2.new(1, -12, 0, 28), Ui.fitpx(L.t("potions"), 136, 25, true))
	refs.potions = potions
	refs.snowCamp = snowButton(camp, UDim2.new(0.5, 160, 1, -24), 100, V2(0, 1))
	refs.potionCount = Ui.tag(potions.frame, "00", UDim2.new(1, 8, 0, -12), 22, C.red, V2(1, 0), 5)
	-- Стартовый набор: зверь крупно, под ним ценник. До леса не показывается.
	local starter = Ui.button(camp, "", UDim2.new(1, -24, 1, -24), UDim2.fromOffset(172, 142), C.orange, function()
		-- Сначала показываем, что внутри. Покупка кнопкой в самом окне.
		if Hud.offer then
			Hud.offer("StarterPack")
		end
	end, { pic = "card", anchor = V2(1, 1) })
	starter.frame.Name = "Starter"
	Ui.rays(starter.frame, UDim2.fromScale(0.5, 0.45), 0.22)
	PetIcon.pet(starter.frame, Packs.byKey.StarterPack.pet, "normal", UDim2.fromScale(0.5, 0.26), UDim2.fromOffset(160, 160))
	local price = Ui.panel(starter.frame, UDim2.new(0.5, 0, 1, 6), UDim2.fromOffset(188, 46), C.yellow, V2(0.5, 1))
	Ui.text(price, L.name(Products.products.StarterPack), UDim2.fromOffset(12, 0), UDim2.new(1, -24, 1, -5), Ui.fitpx(L.name(Products.products.StarterPack), 104, 19, true), { align = LEFT, color = Ui.INK })
	refs.starterPrice = Ui.text(price, "", UDim2.fromOffset(12, 0), UDim2.new(1, -24, 1, -5), 19, { align = RIGHT, color = Ui.INK })
	refs.starter = starter
	closer(starter.frame, "CloseStarter", UDim2.new(1, -4, 0, 4), function()
		shut = true
		Hud.quiet(false)
	end)
end

---------------------------------------------------------------------------
-- Приборы заезда
---------------------------------------------------------------------------
local CHASE = 440 -- длина полосы погони
local LOW = 106 -- докуда от верха она занимает место
local TOOTH = 60 -- глубина зубьев опасности
-- Плашка с картинкой и числом: бампер, магнит.
local function chip(parent: Instance, pic: string, color: Color3): (ImageLabel, TextLabel)
	local f = Ui.panel(parent, UDim2.new(), UDim2.fromOffset(96, 48), color)
	Ui.pic(f, pic, UDim2.fromOffset(26, 20), UDim2.fromOffset(46, 46), nil, V2(0.5, 0.5))
	return f, Ui.text(f, "", UDim2.fromOffset(48, 0), UDim2.new(1, -58, 1, -5), 28)
end

local pads: { { any } } = {} -- кнопки езды: кнопка, край экрана, отступы
local function buildRide()
	local safe
	ride, safe = Ui.screen("Ride", 1)
	refs.rideSafe = safe
	refs.dist = Ui.text(safe, "0", UDim2.fromOffset(22, -12), UDim2.fromOffset(460, 76), 74, { align = LEFT, over = true })
	refs.ahead = Ui.text(safe, "", UDim2.fromOffset(25, 60), UDim2.fromOffset(420, 28), 22, { align = LEFT, over = true })
	refs.shields, refs.shieldsText = chip(safe, "shield", C.blue)
	refs.magnet, refs.magnetText = chip(safe, "magnet", C.orange)
	-- Погоня: сани слева, хранитель подбирается к ним справа, полоса между ними тает и краснеет.
	local chase = Ui.box(safe, UDim2.new(0.5, 0, 0, -8), UDim2.fromOffset(CHASE, LOW), V2(0.5, 0))
	refs.chase = chase
	Ui.panel(chase, UDim2.fromOffset(0, 28), UDim2.fromOffset(CHASE, 36), Ui.INK)
	refs.chaseLine = Ui.new("Frame", { Position = UDim2.fromOffset(10, 37), Size = UDim2.fromOffset(CHASE - 20, 13), BorderSizePixel = 0 }, chase)
	Ui.new("UICorner", { CornerRadius = UDim.new(0, 3) }, refs.chaseLine)
	refs.chaseText = Ui.text(chase, "", UDim2.new(), UDim2.fromOffset(200, 30), 28, { over = true, anchor = V2(0.5, 0) })
	refs.chaseText.ZIndex = 2
	-- Добыча.
	Ui.sticker(safe, "coin", UDim2.new(1, -46, 0, 20), UDim2.fromOffset(62, 62))
	refs.runCoins = Ui.text(safe, "0", UDim2.new(1, -84, 0, -4), UDim2.fromOffset(240, 48), 42, { anchor = V2(1, 0), align = RIGHT, over = true })
	refs.runEggs = Ui.text(safe, "", UDim2.new(1, -84, 0, 54), UDim2.fromOffset(240, 40), 34, { anchor = V2(1, 0), align = RIGHT, over = true })
	-- Награда летит в кошелёк. Число там растёт само.
function Hud.earn(coins: number)
	if coins <= 0 then
		return
	end
	local to = (refs.coins.AbsolutePosition + refs.coins.AbsoluteSize / 2 - pops.AbsolutePosition) / pops.AbsoluteSize
	for i = 1, 9 do
		local a = i * 2.4
		local pic = Ui.sticker(pops, "coin", UDim2.fromScale(0.5, 0.5), UDim2.fromOffset(74, 74))
		Ui.tween(pic, 0.35, { Position = UDim2.new(0.5, math.cos(a) * (60 + i * 9), 0.5, math.sin(a) * (50 + i * 6)) }, Enum.EasingStyle.Quad)
		task.delay(0.4 + i * 0.06, function()
			Ui.tween(pic, 0.45, { Position = UDim2.fromScale(to.X, to.Y), Size = UDim2.fromOffset(40, 40) }, Enum.EasingStyle.Quad)
			task.wait(0.45)
			pic:Destroy()
			Sound.play("coin", 1 + i * 0.05, 0.6)
		end)
	end
end

-- Серия близких проездов.
	refs.combo = Ui.text(safe, "", UDim2.new(1, -84, 0, 98), UDim2.fromOffset(240, 30), 26, { anchor = V2(1, 0), align = RIGHT, over = true, color = C.yellow })
	refs.comboScale = Ui.scale(refs.combo)
	-- Закончить заезд самому. Далеко от больших пальцев и с вопросом.
	refs.bail = Ui.sure(safe, L.t("jump_off"), L.t("jump_sure"), UDim2.new(1, -22, 0, 136), UDim2.fromOffset(164, 60), function()
		Hud.bail_()
	end, { anchor = V2(1, 0), px = 27 })
	refs.bail.frame.Name, refs.bail.frame.Visible = "Bail", false
	-- Рывок и прыжок. Рывок наливается цветом снизу, пока копятся силы. На телефоне под правым большим пальцем вверх и вниз, рывок над ними, под левым стрелки.
	local touch = mobile or Env.test and Ui.phone()
	local side = if touch then 138 else 160
	local nitro = big(ride, L.t("mush"), "Shift", "rush", 0, UDim2.new(), side, C.slate, function()
		Controls.nitro = true
	end)
	refs.nitro = nitro
	local tide = Ui.box(nitro.frame, UDim2.fromScale(0, 1), UDim2.fromScale(1, 0), V2(0, 1))
	tide.ClipsDescendants = true
	local full = (nitro.frame :: any).Fill:Clone() :: ImageLabel
	full.AnchorPoint, full.Position, full.Size, full.Parent = V2(0, 1), UDim2.fromScale(0, 1), UDim2.fromOffset(side, side), tide
	refs.energy, refs.energyFill = tide, full
	refs.snowRide = snowButton(ride, UDim2.new(1, -332, 1, -24), 118, V2(1, 1))
	refs.jump = big(ride, L.t("jump"), "Space", "arrow", -90, UDim2.new(), if touch then 158 else 118, C.blue, function()
		Controls.jump = true
	end)
	pads = { { nitro, 1, -26, -24 }, { refs.jump, 1, -200, -24 } }
	if touch then
		refs.duck = big(ride, L.t("duck"), "S", "arrow", 90, UDim2.new(), 128, C.blue, function()
			Controls.duck = true
		end)
		for id, way in { left = -1, right = 1 } :: { [string]: number } do
			local b = Ui.button(ride, "", UDim2.new(), UDim2.fromOffset(158, 158), C.blue, function()
				Controls.turn(way)
			end, { anchor = V2(1, 1), pic = "octo", press = true })
			b.frame.Name = "Steer" .. id
			Ui.pic(b.frame, "arrow", UDim2.fromScale(0.5, 0.46), UDim2.fromScale(0.58, 0.58), nil, V2(0.5, 0.5)).Rotation = if way < 0 then 180 else 0
			refs[id] = b
		end
		pads = { { refs.jump, 1, -26, -24 }, { refs.duck, 1, -200, -24 }, { nitro, 1, -36, -198 }, { refs.left, 0, 184, -24 }, { refs.right, 0, 360, -24 } }
	end
	-- Опасность: красные зубья с краёв экрана, чем ближе хранитель, тем глубже.
	for i, at in { V2(0, -1), V2(0, 1), V2(-1, 0), V2(1, 0) } do
		local flat = at.X == 0
		local f = Ui.box(ride, UDim2.fromScale(0.5 + at.X / 2, 0.5 + at.Y / 2), if flat then UDim2.new(1, 0, 0, TOOTH) else UDim2.new(0, TOOTH, 1, 0), V2(0.5 + at.X / 2, 0.5 + at.Y / 2))
		f.ZIndex = 0
		danger[i] = f
		for layer, color in { Ui.WHITE, C.red } do
			local n = if flat then 11 else 6
			for k = 1, n do
				local along, deep = (k - 0.5) / n, 8 - layer * 8 -- белый слой глубже: у красного получается кант
				Ui.new("Frame", { BackgroundColor3 = color, BorderSizePixel = 0, AnchorPoint = V2(0.5, 0.5), Rotation = 45, Size = UDim2.fromOffset(104, 104), Position = if flat then UDim2.new(along, 0, 0.5 + at.Y / 2, -at.Y * deep) else UDim2.new(0.5 + at.X / 2, -at.X * deep, along, 0) }, f)
			end
		end
	end
	-- Полосы скорости от центра к краям.
	for i = 1, 14 do
		local f = Ui.new("Frame", { BackgroundColor3 = Ui.WHITE, BackgroundTransparency = 1, AnchorPoint = V2(0.5, 0.5), Size = UDim2.fromOffset(120, 3), BorderSizePixel = 0, ZIndex = 0 }, ride)
		local a = i / 14 * math.pi * 2 + math.random() * 0.3
		f.Rotation = math.deg(a)
		table.insert(lines, { f = f, a = a, r = math.random(), v = 0.8 + math.random() * 0.8 })
	end
end

function Hud.init()
	buildCamp()
	buildRide()
	pops, popsTop = Ui.screen("Pops", 7) -- выше окон (4) и итога (6): ответ на нажатие виден всегда
	over = Ui.screen("Over", 6)
	local gui = Ui.new("ScreenGui", { Name = "Cover", ResetOnSpawn = false, IgnoreGuiInset = true, DisplayOrder = 50 }, Env.gui)
	cover = Ui.new("Frame", { BackgroundColor3 = Ui.INK, BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1), BorderSizePixel = 0 }, gui)
	flash = Ui.new("Frame", { BackgroundColor3 = Ui.WHITE, BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1), BorderSizePixel = 0 }, gui)
	ride.Visible = false
	State.changed:Connect(Hud.refresh)
end

-- Кнопка меню или «Старт»: на неё показывает обучение.
function Hud.sign(id: string): GuiObject?
	return refs["button_" .. id]
end

-- Пока открыто окно, на экране остаются только указатель и деньги.
local guided = false -- идёт шаг обучения: синяя цель и рекорд спорили бы с ним
function Hud.guide(on: boolean)
	guided = on
	Hud.quiet(quiet)
end
-- Зелья и набор справа внизу. На телефоне там кнопка прыжка Roblox: набор или зелья встают слева от неё.
-- Места сбоку нет или его занял набор: зелья слева от списка игроков.
local function place()
	local starter, potions = refs.starter.frame, refs.potions.frame
	local high = UDim2.new(1, -372, 0, 290)
	if mobile or Ui.phone() then
		local k, left = camp.Size.X.Scale, 0
		local touch = Env.gui:FindFirstChild("TouchGui")
		local jump = touch and touch:FindFirstChild("JumpButton", true) :: GuiObject?
		left = if jump and jump.AbsoluteSize.X > 0 then (camp.AbsolutePosition.X + camp.AbsoluteSize.X - jump.AbsolutePosition.X) * k + 14 else 110 * k
		starter.Position = UDim2.new(1, -left, 1, -24)
		potions.Position = if starter.Visible then high else starter.Position
		return
	end
	local narrow = camp.Size.X.Scale * Env.view().X < 1270
	starter.Position = UDim2.new(1, -24, 1, if narrow then -134 else -24)
	potions.Position = if narrow then high else UDim2.new(1, if starter.Visible then -216 else -24, 1, -24)
end

-- «Старт»: миров открыто несколько, сначала выбрать, в какой. Один: сразу в путь.
function Hud.race()
	local data = State.data
	if data and Hud.open and Zones.from(data.speed, data.best) > 1 then
		Hud.open("tracks")
	elseif Hud.run_ then
		Hud.run_()
	end
end

function Hud.quiet(on: boolean): boolean
	local was = quiet
	quiet = on
	for _, key in { "bottom", "sky", "event", "boosts", "rate" } do
		refs[key].Visible = not on
	end
	refs.worlds.Visible = onMill and not on
	local low = if refs.worlds.Visible then 38 else 0 -- на дорожке сверху полоса до следующего мира
	refs.sky.Position, refs.event.Position = UDim2.new(0.5, 0, 0, low), UDim2.new(0.5, 0, 0, low + 24)
	refs.best.Visible = not guided and refs.tip == nil and not onMill
	local goal = not on and not guided and refs.stepFill:GetAttribute("On") == true
	refs.step.frame.Visible, refs.stepSmall.frame.Visible = goal and not folded("f_step"), goal and folded("f_step")
	refs.who.frame.Visible, refs.whoList.Visible = not on, not on and not folded("f_who")
	if refs.whoInvite then
		refs.whoInvite.Visible = refs.whoList.Visible
	end
	refs.potions.frame.Visible = refs.who.frame.Visible and not guided
	refs.starter.frame.Visible = not on and not shut and refs.starterPrice:GetAttribute("On") == true
	local data = State.data
	local menu = data ~= nil and data.settings.g_done == true and folded("f_menu")
	refs.post.Visible = not menu and not (on and Ui.phone()) -- на телефоне окно во весь экран: кнопка из-под него торчала углом
	refs.menu.frame.Visible = not on and data ~= nil and data.settings.g_done == true
	refs.menu.frame.Position = UDim2.fromOffset(if menu then 16 else 222, 132)
	refs.menuArrow.Rotation = if menu then 0 else 180
	return was
end

-- Встал на дорожку или сошёл с неё.
function Hud.belt(on: boolean)
	if onMill == on then
		return
	end
	onMill = on
	refs.belt.Visible, refs.go.frame.Visible = on, not on
	if refs.friend then
		refs.friend.frame.Visible = not on
	end
	if on then
		local device = Controls.device()
		refs.playHow.Text = L.t("mill_" .. device)
		refs.playHow.TextSize = Ui.fitpx(refs.playHow.Text, 190, 20, true)
		refs.playKey.Visible = device ~= "touch";
		(refs.playKey:FindFirstChildOfClass("TextLabel") :: TextLabel).Text = if device == "pad" then "X" else "E"
		if not Env.test then
			refs.play.scale.Scale = 0.7
			Ui.tween(refs.play.scale, 0.3, { Scale = 1 })
		end
	end
	if State.data then
		showTip(State.data)
	end
	Hud.quiet(quiet)
end

-- Что сейчас делает кнопка снежка: throw, kick, out или ничего.
function Hud.snow(kind: string?, riding: boolean?)
	for i, s in { refs.snowCamp, refs.snowRide } :: { SnowButton } do
		local now = if (i == 2) == (riding == true) then kind else nil
		if s.kind == now then
			continue
		end
		s.kind = now
		s.b.frame.Visible = now ~= nil
		if now then
			local row = SNOW[now]
			s.b.label.Text = L.t(row[1])
			s.b.label.TextSize = Ui.fitpx(s.b.label.Text, 86, 22, true)
			for name, pic in s.pics do
				pic.Visible = name == row[2]
			end
			local word = s.key and s.key:FindFirstChildWhichIsA("TextLabel", true)
			if s.key and word then
				word.Text = row[3]
				s.key.Size = UDim2.fromOffset(Ui.wide(row[3], 17) + 22, s.key.Size.Y.Offset)
			end
			if not Env.test then
				s.b.scale.Scale = 0.6
				Ui.tween(s.b.scale, 0.25, { Scale = 1 })
			end
		end
	end
end

-- Свернуть или развернуть панель лагеря.
function Hud.fold(key: string)
	folds[key] = not folded(key)
	task.spawn(Hud.ask, "Setting", key, folds[key])
	Hud.quiet(quiet)
	showWho(true)
	if State.data then
		showTip(State.data)
	end
	Sound.play("click")
end

local function showMarks()
	local all = 0
	for i, sign in Hud.SIGNS do
		local n = 0
		for _, tab in sign.tabs do
			n += if Hud.marks[tab] then 1 else 0
		end
		local mark = refs["sign" .. i]
		all += n
		mark.Visible = n > 0;
		(mark:FindFirstChildOfClass("TextLabel") :: TextLabel).Text = tostring(n)
	end
	refs.menuMark.Visible = all > 0 and not refs.post.Visible;
	(refs.menuMark:FindFirstChildOfClass("TextLabel") :: TextLabel).Text = tostring(all)
end

function Hud.dot(name: string, on: boolean)
	if Hud.marks[name] ~= on then
		Hud.marks[name] = on
		showMarks()
	end
end

-- Новое зелье показывается посреди экрана и улетает в кнопку: видно, куда оно легло. Ждёт, пока закроют окно.
local bottles: { [string]: number }? = nil
local coming: { string } = {}
local flying = false
local function showPotions(data: any)
	local was: { [string]: number }?, now: { [string]: number }, all = bottles, {}, 0
	for _, id in { "potion_speed", "potion_coins", "potion_luck" } do
		now[id] = data.items[id] or 0
		all += now[id]
		if was and now[id] > was[id] and not table.find(coming, id) then
			table.insert(coming, id)
		end
	end
	bottles = now
	refs.potionCount.Visible = all > 0;
	(refs.potionCount:FindFirstChildOfClass("TextLabel") :: TextLabel).Text = tostring(all)
end
local function flyPotion()
	if flying or #coming == 0 or not refs.potions.frame.Visible then
		return
	end
	flying = true
	task.spawn(function()
		local id = table.remove(coming, 1) :: string
		local to = refs.potions.frame.Position
		local pic = Ui.sticker(refs.potions.frame.Parent, id, UDim2.fromScale(0.5, 0.42), UDim2.fromOffset(70, 70))
		pic.Name, pic.ZIndex = "NewPotion", 6
		Sound.play("level")
		Ui.tween(pic, 0.3, { Size = UDim2.fromOffset(230, 230), Rotation = -8 }, Enum.EasingStyle.Back)
		task.wait(0.75)
		Ui.tween(pic, 0.45, { Position = UDim2.new(1, to.X.Offset - 76, to.Y.Scale, to.Y.Offset - 66), Size = UDim2.fromOffset(84, 84), Rotation = 14 }, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
		task.wait(0.45)
		pic:Destroy()
		local s = Ui.scale(refs.potions.frame)
		s.Scale = 1.18
		Ui.tween(s, 0.35, { Scale = 1 }, Enum.EasingStyle.Back)
		flying = false
	end)
end

-- Отметки «здесь что-то ждёт» и цифры лагеря.
function Hud.refresh(data: any)
	showPotions(data)
	Hud.dot("rebirth", Balance.canRebirth(data.speed, data.best, data.rebirths))
	refs.best.Text = if data.best > 0 then L.t("best_far", L.far(data.best)) else ""
	refs.mult.Text = if data.coinMult > 1.01 then "×" .. L.num(data.coinMult) else ""
	Hud.dot("garage", (function()
		for _, sled in Balance.sledList do
			if not data.sleds[sled.id] and sled.zone <= Zones.indexAt(data.best) and ((sled.cost and data.coins >= sled.cost) or (sled.tufts and (data.items.tuft or 0) >= sled.tufts)) then
				return true
			end
		end
		return false
	end)())
	Hud.showStep(data)
	showTip(data)
	Hud.showWorlds(data)
	refs.starterPrice:SetAttribute("On", Hud.sold("StarterPack") and (data.purchases.StarterPack or 0) == 0 and Packs.ready(data.best))
	Hud.price("StarterPack", refs.starterPrice)
	local up = Balance.treadmills[data.tread + 1] ~= nil and data.coins >= Balance.treadmills[data.tread + 1].cost
	for _, id in Balance.UPGRADE_ORDER do
		local level = data.up[id] or 0
		up = up or (level < Balance.upgrades[id].max and data.coins >= Balance.upgradeCost(id, level))
	end
	Hud.dot("upgrades", up)
	local quest = false
	for _, q in data.quests do
		quest = quest or (q.have >= q.goal and not q.claimed)
	end
	Hud.dot("quests", quest)
	local count = 0
	for _ in data.pets do
		count += 1
	end
	Hud.dot("pets", #data.team < data.slots and count > #data.team)
	Hud.friends()
	Hud.quiet(not refs.bottom.Visible)
end

-- Цель «Пути каюра» словами.
local function stepText(step: Journey.Step): string
	local what: any = L.far(step.goal)
	if step.kind == "sled" then
		for _, sled in Balance.sledList do
			what = if sled.tier == step.goal then L.name(sled) else what
		end
	end
	return L.t("j_" .. step.kind, what)
end

-- Что за неё дадут.
local function stepGift(step: Journey.Step, data: any): string
	return if step.item then Eggs.fit(step.item, Zones.indexAt(data.best)) else "coins"
end

local shownWorlds = ""
function Hud.showWorlds(data: any)
	local from, nextZone = Zones.from(data.speed, data.best), Zones.list[data.world + 1]
	local key = `{from}/{data.world}`
	if key ~= shownWorlds then
		shownWorlds = key
		refs.goWorld:ClearAllChildren()
		Ui.sticker(refs.goWorld, "w_" .. Zones.list[from].id, UDim2.fromScale(0.5, 0.5), UDim2.fromScale(1, 1)).Rotation = -6
	end
	refs.worldBar.Visible, refs.worldText.Visible = nextZone ~= nil, nextZone ~= nil
end

local shownStep = 0
function Hud.showStep(data: any)
	local index = data.journey.Step
	local step = Journey.steps[index]
	refs.stepFill:SetAttribute("On", step ~= nil)
	if not step then
		return
	end
	if shownStep ~= index then
		shownStep = index
		local old = refs.step.frame:FindFirstChild("Prize")
		if old then
			old:Destroy()
		end
		local small = refs.stepSmall.frame:FindFirstChild("Prize")
		if small then
			small:Destroy()
		end
		small = Ui.box(refs.stepSmall.frame, UDim2.fromOffset(0, -4), UDim2.fromOffset(74, 70))
		small.Name = "Prize"
		local gift = stepGift(step, data)
		PetIcon.item(small, gift, UDim2.fromScale(0.5, 0.5), if step.item then 78 else 58)
		local prize = Ui.box(refs.step.frame, UDim2.fromOffset(4, -8), UDim2.fromOffset(104, 104))
		prize.Name = "Prize"
		PetIcon.item(prize, gift, UDim2.fromScale(0.5, 0.5), if step.item then 108 else 84)
		refs.stepText.Text = stepText(step)
	end
	refs.stepFill.Size = UDim2.fromScale(math.clamp(data.journey.Have / step.goal, 0.03, 1), 1)
	-- То же число, что в словах цели, без сокращения. Полоска занимает место, которое оно оставило.
	refs.stepHave.Text = L.t("of", L.far(data.journey.Have), L.far(step.goal))
	refs.stepBar.Size = UDim2.new(1, -136 - Ui.wide(refs.stepHave.Text, refs.stepHave.TextSize), 0, 13)
end

-- Нажатие на цель ведёт туда, где она выполняется. Если это заезд, сначала спрашивает.
local WHERE = { hatch = "nests", sled = "garage", tread = "upgrades", up = "upgrades", level = "pets", fuse = "pets", rebirth = "rebirth", index = "index", trade = "trade", drill = "pets" }
function Hud.follow()
	local step = State.data and Journey.steps[State.data.journey.Step]
	if not step then
		return
	end
	local window = WHERE[step.kind]
	if window and Hud.open then
		Hud.open(window)
	elseif not window then
		Hud.askRun(step, State.data)
	end
end

-- Ближайший ещё не пойманный зверь нынешней трассы.
function Hud.nextWild(data: any): Track.Wild?
	for _, w in Track.wildOf((Workspace:GetAttribute("TrackSeed") :: number?) or 1) do
		if w.pet ~= "" and not table.find(data.wild, w.zone) then
			return w
		end
	end
	return nil
end

function Hud.knows(data: any, species: string): boolean
	for m in PetData.MUTATION do
		if data.index[`{species}:{m}`] ~= nil then
			return true
		end
	end
	return false
end

-- Раз в кадр в лагере: бегущие цифры, таймеры.
local tickAt = 0
function Hud.campUpdate(dt: number)
	local data = State.data
	if not data then
		return
	end
	local speed = (Env.player:GetAttribute("Speed") :: number?) or data.speed
	local coins = (Env.player:GetAttribute("Coins") :: number?) or data.coins
	local k = 1 - math.exp(-dt * 6)
	shownSpeed += (speed - shownSpeed) * k
	shownCoins += (coins - shownCoins) * k
	if math.abs(speed - shownSpeed) < 1 then
		shownSpeed = speed
	end
	if math.abs(coins - shownCoins) < 1 then
		shownCoins = coins
	end
	refs.speed.Text = L.num(shownSpeed)
	refs.rebirthFill.Size = UDim2.fromScale(math.clamp(speed / Balance.rebirthNeed(data.rebirths), 0.01, 1), 1) -- та же доля, что в окне
	local nextZone = Zones.list[data.world + 1]
	if nextZone then
		refs.worldFill.Size = UDim2.fromScale(math.clamp(shownSpeed / nextZone.need, 0.02, 1), 1)
		refs.worldText.Text = L.t("world_next", L.t("z_" .. nextZone.id), L.num(shownSpeed), L.num(nextZone.need))
		refs.worldText.TextSize = Ui.fitpx(refs.worldText.Text, 446, 23, true)
	end
	refs.coins.Text = L.num(shownCoins)
	tickAt -= dt
	if tickAt > 0 then
		return
	end
	tickAt = 0.25
	refs.mult.Position = UDim2.fromOffset(82 + Ui.wide(refs.coins.Text, 40), 58)
	refs.rate.Position = UDim2.fromOffset(82 + Ui.wide(refs.speed.Text, 44), 6)
	refs.rate.Text = L.t("rate", L.num((Env.player:GetAttribute("Rate") :: number?) or data.rate))
	local now = Workspace:GetServerTimeNow()
	local ready = false
	for _, nest in data.nests do
		ready = ready or nest.at <= now
	end
	Hud.dot("nests", ready)
	local weather = Weather.of((Workspace:GetAttribute("Window") :: number?) or 0)
	local novice = data.runs < 3 -- погода трассы и часы йети пока ни о чём не говорят
	refs.sky.Text = if novice then "" else L.t("sky", L.name(weather), if L.ru then weather.dru else weather.den, L.time(((Workspace:GetAttribute("WindowEnds") :: number?) or now) - now))
	refs.hint.Text = if Hud.hint ~= "" then L.t(Hud.hint) else ""
	refs.hintBoard.Visible = Hud.hint ~= ""
	refs.hintBoard.Size = UDim2.fromOffset(Ui.wide(refs.hint.Text, 26) + 52, 54)
	refs.rate.TextColor3 = if Env.player:GetAttribute("Training") then C.yellow else Ui.WHITE
	local boosts = {}
	for _, key in { "speed", "coins", "luck" } do
		local left = (data.boosts[key] or 0) - now
		if left > 0 then
			table.insert(boosts, L.t("potion_" .. key) .. "  " .. L.time(left))
		end
	end
	if data.friends > 0 then
		table.insert(boosts, L.t("friend_boost", data.friends * 10))
	end
	refs.boosts.Text = table.concat(boosts, "\n")
	flyPotion()
	local event = (Workspace:GetAttribute("YetiEvent") :: number?) or 0
	local on = event > now
	local period = (Workspace:GetAttribute("YetiPeriod") :: number?) or 1200
	refs.event.Text = if on then `{L.t("event_on")}. {L.time(event - now)}` elseif novice or period - now % period > 180 then "" else L.t("event_in", L.time(period - now % period))
	refs.event.TextSize = if on then 26 else 19
	showWho()
	place()
end

---------------------------------------------------------------------------
-- Заезд
---------------------------------------------------------------------------
local function boarded(): boolean
	return popsTop:FindFirstChildWhichIsA("ImageLabel") ~= nil
end
local wasReady, chaser = false, 0
local ousted: any, swapT = nil, 1 -- прежний хранитель на полоске: его сшибает новый
local glow = 0 -- сила красных краёв сейчас
local gone = 0 -- насколько приборы убраны за верхний край
local steady = false -- камера встала за санями
local hushed = false -- камера ещё на Бо: тропы погони пока нет
local skipLine: TextLabel? = nil
local dueling = false -- гонка вдвоём: сверху её полоса с двумя лицами (DuelHud), от приборов заезда только кнопки и красные края
function Hud.runStart(s: any, intro: boolean, duel: boolean?)
	dueling = duel == true
	hushed = false
	camp.Visible = false
	ride.Visible = true
	local old = refs.chase:FindFirstChild("Sled")
	if old then
		old:Destroy()
	end
	if State.data then
		local view = PetIcon.thing(refs.chase, State.data.sled, UDim2.fromOffset(-8, 34), UDim2.fromOffset(98, 98))
		view.Name = "Sled"
	end
	chaser, glow, gone = 0, 0, 0
	wasReady = false
	steady = false
	Hud.combo(0)
end

-- Слой поверх заезда и кнопки, на которые показывает обучение.
function Hud.top(): Frame
	return popsTop
end
function Hud.press(id: string, size: number)
	for _, name in if id == "steer" then { "left", "right" } else { if id == "mush" then "nitro" else id } do
		if refs[name] then
			refs[name].scale.Scale = size
		end
	end
end

function Hud.runEnd()
	ride.Visible = false
	camp.Visible = true
end

-- Приборы заезда: на время сцены спасения их нет.
-- calm: только кнопки. Тропа погони легла бы на морду Бо, пока камера ещё на нём.
Hud.alone = false -- от хранителя спас друг: держать его некому, он просто далеко
function Hud.riding(on: boolean, calm: boolean?)
	ride.Visible = on
	hushed = calm == true
end
Hud.bail_ = nil :: any -- каюр решил спрыгнуть
function Hud.bail(on: boolean)
	refs.bail.frame.Visible = on
end
-- Сцену можно пропустить касанием: мелкая строка внизу, иначе об этом не узнать.
function Hud.skip(on: boolean)
	if on and not skipLine then
		skipLine = Ui.text(pops, L.t("skip"), UDim2.new(0.5, 0, 1, -22), UDim2.fromOffset(400, 34), 24, { anchor = V2(0.5, 1), over = true })
	elseif not on and skipLine then
		skipLine:Destroy()
		skipLine = nil
	end
end

function Hud.coin()
	refs.runCoins.TextSize = 50
end

function Hud.egg()
	refs.runEggs.TextSize = 50
end

-- Серия близких проездов: множитель монет мелко под добычей.
function Hud.combo(n: number)
	refs.combo.Visible = n > 1
	refs.combo.Text = L.t("combo_coins", L.num(Balance.comboMult(n)))
	refs.comboScale.Scale = 1.25
end

-- Великан или хранитель показывает себя: тропа погони и метры уезжают за верхний край, чтобы не закрывать морду. Об опасности тем временем говорят красные края.
function Hud.away(dt: number, on: boolean)
	gone += ((if on then 1 else 0) - gone) * (1 - math.exp(-dt * 9))
	local e = gone * gone * (3 - 2 * gone)
	-- Над приборами ещё полоса Roblox: на маленьком экране она в единицах интерфейса вдвое выше.
	local up = (LOW + 30 + refs.rideSafe.Position.Y.Offset) * e
	refs.chase.Position = UDim2.new(0.5, 0, 0, -8 - up)
	refs.dist.Position, refs.ahead.Position = UDim2.fromOffset(22, -12 - up), UDim2.fromOffset(25, 60 - up)
end

Hud.share = nil :: ((far: number) -> number)? -- пассажир чужих саней: на табло его доля
-- Окно «Вдвоём» после заезда, ставит Duo. go: что начать, когда его закроют. true: окно вышло.
Hud.duo = function(_go: any?): boolean
	return false
end
Hud.aft = false -- сижу сзади: рывок и прыжок у того, кто рулит
local bare = false -- короткий наезд камеры посреди заезда: приборы не закрывают ворота, кнопки остаются
-- start: йети только выпрыгивает, камера ещё не за санями. Приборы и кнопки выезжают после, при поимке пропадают: остаются хранитель и метры.
function Hud.run(s: any, dt: number, start: boolean)
	refs.rideSafe.Visible = not start and not s.caught and not dueling and not bare
	if not start and not steady then
		steady = true
		for _, pad in pads do
			pad[1].frame.Position = UDim2.new(pad[2], pad[3], 1, 224 + pad[4])
			Ui.tween(pad[1].frame, 0.4, { Position = UDim2.new(pad[2], pad[3], 1, pad[4]) }, Enum.EasingStyle.Quad)
		end
	end
	refs.comboScale.Scale += (1 - refs.comboScale.Scale) * math.min(1, dt * 9)
	-- Плашки встают в ряд, без дыр.
	refs.shields.Visible, refs.magnet.Visible = s.shields > 0, s.magnet > 0
	refs.shieldsText.Text, refs.magnetText.Text = tostring(s.shields), tostring(math.ceil(s.magnet))
	refs.shields.Position = UDim2.fromOffset(24, 98)
	refs.magnet.Position = UDim2.fromOffset(if s.shields > 0 then 126 else 24, 98)
	local far = math.floor(s.ended or s.d) -- целые метры, как в Runs: доля метра стоит в дальних мирах десятки монет. У ворот сани докатываются уже без счёта
	refs.dist.Text = L.t("far", L.far(far))
	local nextZone = Zones.list[s.zone + 1]
	refs.ahead.Text = if nextZone and s.stop and nextZone.start > s.stop then L.t("world_gate", L.t("z_" .. nextZone.id), L.num(nextZone.need)) elseif nextZone then L.t("ahead", L.t("z_" .. nextZone.id), L.far(nextZone.start - s.d)) else L.t("z_" .. Zones.list[s.zone].id)
	local mult = if State.data then State.data.coinMult else 1
	refs.runCoins.Text = L.num(math.floor((s.coins * (1 + s.stats.coins) + Balance.distanceCoins(far, s.from) + Hud.dug) * mult)) -- как в Runs: иначе итог не сойдётся с табло
	local share = Hud.share
	if share then
		refs.runCoins.Text = L.num(math.floor(share(far)))
	end
	refs.runEggs.Visible = share == nil
	refs.runCoins.TextSize += (42 - refs.runCoins.TextSize) * math.min(1, dt * 10)
	refs.runEggs.TextSize += (34 - refs.runEggs.TextSize) * math.min(1, dt * 6)
	refs.runEggs.Text = `{math.min(#s.eggs, s.stats.basket)}/{s.stats.basket}` .. (if #s.eggs > s.stats.basket then ` +{#s.eggs - s.stats.basket}` else "")
	refs.runEggs.TextColor3 = if #s.eggs >= s.stats.basket then C.yellow else Ui.WHITE
	refs.chase.Visible = not s.intro and not hushed and not bare
	for _, pad in pads do
		pad[1].frame.Visible = steady and not s.caught and not Hud.aft
	end
	-- Погоня.
	if chaser ~= s.zone then
		local fresh = chaser == 0 -- начало заезда: сменять ещё некого
		chaser = s.zone
		if ousted then
			ousted:Destroy()
		end
		ousted, swapT = refs.chase:FindFirstChild("Guard"), 1
		if ousted and fresh then
			ousted:Destroy()
			ousted = nil
		elseif ousted then
			ousted.Name, swapT = "Ousted", -0.3 -- за это время приборы успевают начать уезжать под наезд камеры
		end
		if refs.rideSafe:FindFirstChild("Egg") then
			refs.rideSafe.Egg:Destroy()
		end
		refs.guard = PetIcon.pet(refs.chase, Zones.list[s.zone].guard, "normal", UDim2.new(), UDim2.fromOffset(100, 100))
		refs.guard.Name = "Guard"
		(PetIcon.thing(refs.rideSafe, "egg_" .. Zones.list[s.zone].id, UDim2.new(1, -46, 0, 74), UDim2.fromOffset(62, 62)) :: any).Name = "Egg"
	end
	local near = math.clamp(1 - s.lead / 75, 0, 1)
	local x = 46 + math.clamp(s.lead / Balance.LEAD_MAX, 0, 1) * (CHASE - 46)
	-- Новый падает сверху прежнему на голову, тот кувырком летит с экрана. Ждёт, пока полоска снова на виду.
	if swapT < 1 and refs.chase.Visible and gone < 0.05 then
		swapT = math.min(1, swapT + dt / 0.9)
	end
	local fall = math.clamp(swapT / 0.3, 0, 1)
	local thud = if swapT < 1 then math.exp(-math.max(0, swapT - 0.3) * 14) * math.sin(math.max(0, swapT - 0.3) * 40) else 0
	refs.guard.Position = UDim2.fromOffset(x, 28 - math.abs(math.sin(s.t * (9 + near * 5))) * (4 + near * 6) - 170 * (1 - fall * fall) + 14 * thud)
	refs.guard.Rotation = -24 * (1 - fall) - 9 * thud
	if ousted then
		local u = math.max(0, swapT - 0.27) / 0.73
		ousted.Position = UDim2.fromOffset(x - 260 * u, 28 - 190 * u + 620 * u * u)
		ousted.Rotation = -430 * u
		if swapT >= 1 then
			ousted:Destroy()
			ousted = nil
		end
	end
	refs.chaseLine.Size = UDim2.fromOffset(math.min(x, CHASE - 10) - 10, 13)
	refs.chaseLine.BackgroundColor3 = if near > 0.5 then C.yellow:Lerp(C.red, near * 2 - 1) else C.green:Lerp(C.yellow, near * 2)
	refs.chaseText.TextColor3 = if near > 0.5 then C.red:Lerp(Ui.WHITE, 0.25) else Ui.WHITE
	refs.chaseText.Position = UDim2.fromOffset(x, 74)
	refs.chaseText.Text = if s.held > 0 then L.t(if Hud.alone then "held_far" else "held", math.ceil(s.held)) else L.t("far", math.max(0, math.floor(s.lead)))
	local pulse = if s.caught then 0 else near * (0.8 + 0.2 * math.sin(s.t * (6 + near * 10)))
	glow += (pulse - glow) * (1 - math.exp(-dt * 8))
	for i, f in danger do
		local out = (1 - glow) * 84 -- при нуле зубья целиком за краем
		f.Visible = glow > 0.03
		if not f.Visible then
			continue
		end
		f.Position = if i < 3 then UDim2.new(0.5, 0, i - 1, (i * 2 - 3) * out) else UDim2.new(i - 3, (i * 2 - 7) * out, 0.5, 0)
	end
	refs.energy.Size = UDim2.fromScale(1, math.clamp(s.energy, 0, 1))
	local ready = s.energy >= Sim.MIN_ENERGY and s.nitro <= 0
	if ready ~= wasReady then
		wasReady = ready
		refs.energyFill.ImageColor3 = if ready then C.red else C.orange
	end
	local egg = refs.rideSafe:FindFirstChild("Egg")
	if egg then
		egg.Visible = share == nil
	end
	refs.nitro.scale.Scale = if s.energy >= 1 then 1 + 0.05 * math.sin(s.t * 9) elseif ready then 1 else 0.92
	-- Полосы скорости.
	local power = if s.caught then 0 elseif s.nitro > 0 then 1 elseif s.boost > 0 then 0.6 else math.clamp((s.v - 110) / 160, 0, 0.35)
	for _, line in lines do
		line.r += dt * line.v * 2.4
		if line.r > 1 then
			line.r -= 1
		end
		-- Невидимую полосу не двигаем: каждая перестановка на экране это работа для телефона.
		if power == 0 then
			line.f.Visible = false
			continue
		end
		line.f.Visible = true
		local r = 0.28 + line.r * 0.5
		line.f.Position = UDim2.fromScale(0.5 + math.cos(line.a) * r, 0.5 + math.sin(line.a) * r)
		line.f.Size = UDim2.fromOffset(60 + 160 * line.r, 3)
		line.f.BackgroundTransparency = 1 - power * 0.75 * line.r
	end
end

-- Мелкая строка сбоку, одна за раз: в заезде слева под приборами, иначе вверху по центру. Дорогу не закрывает. pic: наклейка рядом.
local shown: Frame? = nil
local function clearPop()
	if shown then
		shown:Destroy()
		shown = nil
	end
end
function Hud.hush() -- сцена началась: слова заезда уходят
	clearPop()
end
function Hud.pop(text: string, pic: string?)
	clearPop()
	local side, top = ride.Visible, popsTop.Position
	local wide = Ui.wide(text, 24) + (if pic then 60 else 16)
	local f = Ui.box(pops, if side then UDim2.new(0, top.X.Offset + 24, 0, top.Y.Offset + 160) else UDim2.new(0.5, 0, 0, top.Y.Offset + LOW + 20), UDim2.fromOffset(wide, 44), if side then nil else V2(0.5, 0))
	shown = f
	if pic then
		Ui.sticker(f, pic, UDim2.new(0, 22, 0.5, 0), UDim2.fromOffset(44, 44))
	end
	Ui.text(f, text, UDim2.fromOffset(if pic then 52 else 0, 0), UDim2.new(1, if pic then -52 else 0, 1, 0), 24, { over = true, align = if side then LEFT else nil })
	task.delay(1.4, function()
		if shown == f then
			clearPop()
		end
	end)
end

-- Карточка приезжает из-за края, стоит и уезжает обратно.
local function hang(f: GuiObject, rest: UDim2, away: UDim2, hold: number)
	f.Position = if Env.test then rest else away
	if Env.test then
		return
	end
	Ui.tween(f, 0.4, { Position = rest })
	-- За сценой вылупления карточку не видно: её время там не идёт.
	while hold > 0 do
		local dt = task.wait()
		hold -= if (Env.gui :: any).Pops.Enabled then dt else 0
	end
	Ui.tween(f, 0.3, { Position = away }, Enum.EasingStyle.Back, Enum.EasingDirection.In)
	task.wait(0.32)
	f:Destroy()
end

-- Ответы игры висят вверху экрана. В заезде там тропа погони, а под ней урок или вывеска мира: ответ встаёт под ними.
-- Возвращает, докуда занято.
local function taken(): number
	local chase = ride.Visible and refs.chase.Visible
	local board = boarded()
	return (if chase or board then popsTop.Position.Y.Offset else 0) + (if chase then LOW else 0) + (if board then 100 else 0)
end
-- Урок, пока ответ ещё висит, встаёт под ним. y: его обычное место.
function Hud.under(y: number): number
	clearPop()
	for _, f in pops:GetChildren() do
		y = math.max(y, ((f:GetAttribute("Low") :: number?) or 0) + 6 - popsTop.Position.Y.Offset)
	end
	return y
end

-- Сцена у ворот: приборы убраны, число на замке. Подпись снизу говорит, что сцену можно пропустить.
local hint: TextLabel? = nil
function Hud.film(on: boolean)
	ride.Visible = not on
	if on then
		Hud.under(0)
	end
	if hint then
		hint:Destroy()
		hint = nil
	end
end
function Hud.clear(on: boolean)
	if on == bare then
		return
	end
	bare = on
	popsTop.Visible, pops.Visible = not on, not on
	if on then
		clearPop()
	end
end
function Hud.skippable()
	if not hint then
		local text = L.t("tap_skip")
		hint = Ui.text(popsTop.Parent, text, UDim2.new(1, -26, 1, -20), UDim2.fromOffset(Ui.wide(text, 24) + 40, 34), 24, { over = true, anchor = V2(1, 1), align = Enum.TextXAlignment.Right })
	end
end

function Hud.flash(hex: string)
	flash.BackgroundColor3 = Color3.fromHex(hex)
	flash.BackgroundTransparency = 0.55
	Ui.tween(flash, 0.3, { BackgroundTransparency = 1 }, Enum.EasingStyle.Quad)
end

-- Затемнение, действие в темноте, проявление.
function Hud.fade(act: () -> ())
	Ui.tween(cover, 0.22, { BackgroundTransparency = 0 }, Enum.EasingStyle.Quad)
	task.wait(0.25)
	local ok, err = pcall(act)
	Ui.tween(cover, 0.35, { BackgroundTransparency = 1 }, Enum.EasingStyle.Quad)
	if not ok then
		task.spawn(error, err, 0) -- в журнал, а экран всё равно проявляется: иначе игрок остался бы в темноте навсегда
	end
end

-- Награда висит вверху экрана, из заезда ждёт его конца. Сообщение под ней, а если открыто окно или лист итога, у его нижнего края: там кнопок нет.
local prize: ImageLabel? = nil -- карточка награды, пока висит
-- Короткое сообщение, одно на экране. Новое сменяет старое и заметно подпрыгивает, даже если слова те же.
-- news: новость не сбивает ответ на нажатие, а ждёт, пока он уйдёт. Из нескольких остаётся последняя.
local toast: ImageLabel? = nil
local later: { any }? = nil
local function spot(f: ImageLabel): UDim2
	if Hud.window or over:FindFirstChildWhichIsA("ImageLabel") then
		return UDim2.new(0.5, if Hud.window then 88 else 0, 0.5, 300)
	end
	local y = taken()
	y += if ride.Visible then 0 elseif prize and prize.Parent then 100 else 4
	f:SetAttribute("Low", y + 50)
	return UDim2.new(0.5, 0, 0, y)
end
-- color: синее ответ, фиолетовое новость, красное отказ. raw: в строке имя игрока, её не переводят.
function Hud.toast(text: string, news: boolean?, color: Color3?, raw: boolean?)
	if toast and news then
		later = { text, raw }
		return
	end
	if toast then
		toast:Destroy()
	end
	local f = Ui.panel(pops, UDim2.new(), UDim2.fromOffset(Ui.wide(text, 24) + 48, 50), color or (if news then C.violet else C.blue), V2(0.5, 0))
	toast = f
	f.Position = spot(f)
	Ui.text(f, text, UDim2.new(), UDim2.new(1, 0, 1, -5), 24, { raw = raw })
	Ui.tween(Ui.scale(f, if Env.test then 1 else 0.7), 0.18, { Scale = 1 })
	task.delay(3, function()
		if toast == f then
			f:Destroy()
			toast = nil
			if later then
				local next = later
				later = nil
				Hud.toast(next[1], true, nil, next[2])
			end
		end
	end)
end

-- Награда на карточке: картинка предмета, за что, что получено. Идут по очереди, и чем дальше очередь, тем короче висит каждая.
local prizes: { { string } } = {}
local prizing = false
function Hud.prize(title: string, item: string, text: string)
	table.insert(prizes, { title, item, text })
	if prizing then
		return
	end
	prizing = true
	while #prizes > 0 do
		-- В заезде награда закрывала бы дорогу, а в сцене вылупления и на тренировке экраны выключены: доска подождёт конца.
		while World.indoors or ride.Visible or not (Env.gui :: any).Pops.Enabled do
			task.wait(0.3)
		end
		local row = table.remove(prizes, 1) :: { string }
		local f = Ui.panel(pops, UDim2.new(), UDim2.fromOffset(math.max(Ui.wide(row[1], 21), Ui.wide(row[3], 34), 150) + 150, 86), C.violet, V2(0.5, 0))
		prize = f
		Ui.rays(f, UDim2.fromOffset(60, 40), 0.2)
		PetIcon.item(f, row[2], UDim2.fromOffset(62, 42), if row[2] == "coins" then 92 else 108)
		Ui.text(f, row[1], UDim2.fromOffset(124, 9), UDim2.new(1, -140, 0, 26), 21, { align = LEFT })
		Ui.text(f, row[3], UDim2.fromOffset(124, 34), UDim2.new(1, -140, 0, 40), 34, { align = LEFT, color = C.yellow })
		if not Env.test then
			Sound.play("win")
		end
		local rest, away = UDim2.new(0.5, 0, 0, 12), UDim2.new(0.5, 0, 0, -200)
		-- Сообщение пришло раньше доски: уступает ей место.
		local note = toast
		if note then
			Ui.tween(note, 0.2, { Position = spot(note) })
		end
		hang(f, rest, away, if #prizes > 0 then 0.9 else 2.3)
	end
	prizing = false
end

---------------------------------------------------------------------------
-- Цены и покупки за Robux
---------------------------------------------------------------------------
-- Создан ли товар в Roblox. Пока номера нет, его нигде не показывают.
function Hud.sold(key: string): boolean
	return (Products.passes[key] or Products.products[key]).id ~= 0
end

local prices: { [string]: string } = {}
function Hud.price(key: string, label: TextLabel)
	if prices[key] then
		label.Text = prices[key]
		return
	end
	local pass = Products.passes[key]
	local def = pass or Products.products[key]
	if def.id == 0 then
		label.Text = L.t("soon")
		return
	end
	label.Text = ""
	task.spawn(function()
		local ok, info = pcall(function()
			return MarketplaceService:GetProductInfoAsync(def.id, if pass then Enum.InfoType.GamePass else Enum.InfoType.Product)
		end)
		if ok and info and info.PriceInRobux then
			prices[key] = utf8.char(0xE002) .. tostring(info.PriceInRobux)
		end
		-- Roblox не ответил: на кнопке стоит обычная цена, точную всё равно покажет окно покупки.
		label.Text = prices[key] or utf8.char(0xE002) .. tostring(def.price)
	end)
end

function Hud.buy(key: string): boolean
	local r = Net.Request(if Products.passes[key] then "Shop.PromptPass" else "Shop.PromptProduct", key)
	if not r.ok then
		Hud.fail("", r.code)
	end
	return r.ok
end

-- Отказ сервера словами. Один код в разных запросах значит разное, поэтому сначала ищется «запрос:код».
local ERR: { [string]: string } = {
	SoldOut = "sold_out", NotEnough = "not_enough", BagFull = "bag_full", Restricted = "restricted", Unavailable = "not_sold", AlreadyOwned = "owned", LimitReached = "owned",
	TooEarly = "too_early", NotComplete = "too_early", Locked = "too_early", AlreadyClaimed = "taken", Empty = "nest_empty", LastPet = "last_pet", Max = "max", NotOwned = "gone", Late = "too_late",
	Tired = "drill_tired", Gone = "admin_gone", ["Admin:BagFull"] = "admin_full", ["Drill.Start:Max"] = "drill_max", ["Duel.Answer:Late"] = "duel_missed",
	TooFast = "busy", Busy = "busy", NotReady = "busy", NetworkError = "no_link",
	["Codes.Redeem:NotFound"] = "code_bad", ["Codes.Redeem:Invalid"] = "code_bad", ["Codes.Redeem:AlreadyRedeemed"] = "code_used", ["Codes.Redeem:Locked"] = "code_wait",
	["Run.FreeRevive:Unavailable"] = "taken", ["Pets.Fuse:NotEnough"] = "fuse_why", ["Pets.FuseAll:NotEnough"] = "fuse_why", ["Pets.Feed:NotEnough"] = "none_left", ["Potion.Use:NotEnough"] = "none_left", ["Rebirth:NotEnough"] = "slow",
	["Balloon.Send:Nobody"] = "sky_nobody",
}
function Hud.fail(name: string, code: string)
	Hud.toast(L.t(ERR[`{name}:{code}`] or ERR[code] or "failed"), nil, C.red)
end

-- Запрос к серверу. Отказ показывается игроку, возвращается nil.
function Hud.ask(name: string, ...: any): any
	local r = Net.Request(name, ...)
	if not r.ok then
		Hud.fail(name, r.code)
		return nil
	end
	return r.data or true
end

---------------------------------------------------------------------------
-- Спасение и итог
---------------------------------------------------------------------------
local reviveFrame: Frame? = nil
-- Что сейчас с зовом: open ждём игрока, ask думает сервер, prompt открыта покупка Roblox, paid Бо уже в пути.
local call = "open"
function Hud.closeRevive()
	if reviveFrame then
		reviveFrame:Destroy()
		reviveFrame = nil
	end
end

-- Окно покупки Roblox закрылось.
function Hud.promptDone(bought: boolean)
	call = if bought then "paid" else "open"
end

local WAIT = 6 -- сколько секунд думает игрок
local owed = false -- оплата не дошла, пока окно ждало: об этом скажет лист итога
local AGAIN = 4 -- и сколько у него остаётся после отказа, чтобы нажать ещё раз
-- Окно поимки: внизу экрана, чтобы была видна морда того, кто поймал, и свет впереди. Возвращается, когда игрок сдался, время вышло или Бо пришёл.
function Hud.askRevive(s: any)
	Hud.closeRevive()
	clearPop()
	local f = Ui.box(over, UDim2.new(0.5, 0, 1, -24), UDim2.fromOffset(640, 230), V2(0.5, 1))
	reviveFrame = f
	local who = L.t("caught", L.guard(Zones.list[s.zone].guard))
	Ui.title(f, who, UDim2.fromScale(0.5, 0), Ui.fitpx(who, 620, 56, true), V2(0.5, 0))
	Ui.text(f, L.t("caught_at", L.far(s.d)), UDim2.fromOffset(0, 60), UDim2.new(1, 0, 0, 32), 26, { over = true, color = C.yellow })
	local free = State.data and ((State.data.freeRevive and s.revives == 0) or State.data.calls > 0)
	if not free and Products.products.Revive.id == 0 then
		-- Платного зова ещё нет в продаже, бесплатный потрачен: мёртвую кнопку не показываем.
		if not Env.test then
			task.wait(1.6)
		end
		Hud.closeRevive()
		return
	end
	call = "open"
	local left, since = WAIT, 0
	local quit, slow = false, false
	local go: Ui.Button
	local function face()
		local busy = call == "ask" or call == "paid" -- при открытой покупке кнопка живая: окно Roblox могло и не появиться
		go.set(if busy then C.slate elseif free then C.green else C.yellow)
		go.label.Text = L.t(if not busy then "call" elseif call == "paid" then "call_on" else "busy")
		go.right.Visible = not busy
	end
	local function price()
		if free then
			go.right.Text = L.t(if State.data.freeRevive and s.revives == 0 then "free" else "call_paid")
		else
			Hud.price("Revive", go.right)
		end
	end
	-- Ответ сервера. Опоздавший не страшен: Бо придёт, если сани ещё держат, иначе зов останется за игроком.
	local function ask()
		if free then
			local r = Net.Request("Run.FreeRevive")
			if reviveFrame ~= f then
				return
			end
			call = if r.ok then "paid" else "open"
			if r.ok then
				return
			elseif r.code == "Unavailable" then
				free = false
				price()
				Hud.toast(L.t("free_gone"))
			else
				Hud.fail("", r.code)
			end
			return
		end
		local opened = Hud.buy("Revive")
		if reviveFrame == f and (call == "ask" or slow) then
			call = if opened then "prompt" else "open"
		end
	end
	go = Ui.button(f, L.t("call"), UDim2.new(0.5, 103, 1, -24), UDim2.fromOffset(440, 88), C.yellow, function()
		if call == "open" or call == "prompt" then
			call, since, slow = "ask", 0, false
			task.spawn(ask)
		end
	end, { anchor = V2(0.5, 1), px = 32, align = LEFT })
	Ui.sticker(go.frame, "big_bo", UDim2.fromOffset(46, 28), UDim2.fromOffset(136, 136)).Rotation = -6
	go.label.Position, go.label.Size = UDim2.fromOffset(120, 0), UDim2.new(1, -144, 1, 0)
	go.right.Position, go.right.Size, go.right.TextSize = go.label.Position, go.label.Size, 26
	face()
	price()
	Ui.button(f, L.t("give_up"), UDim2.new(0.5, -133, 1, -28), UDim2.fromOffset(196, 70), C.slate, function()
		quit = true
	end, { anchor = V2(1, 1), px = 24 })
	local back, fill = Ui.bar(f, UDim2.new(0.5, 103, 1, 0), UDim2.fromOffset(428, 15), C.orange, V2(0.5, 1))
	fill.Size = UDim2.fromScale(1, 1)
	if Env.test then
		return
	end
	local was = call
	while not quit and reviveFrame == f do
		local dt = task.wait()
		if reviveFrame ~= f then
			break -- пока ждали кадра, окно закрыли: Бо уже пришёл или начался новый заезд
		end
		if call ~= was then
			if call == "open" then
				left = math.max(left, AGAIN) -- покупку закрыли или она не прошла: можно нажать ещё раз
			end
			was, since = call, 0
			face()
			back.Visible = call == "open"
		end
		since += dt
		if call == "open" then
			left -= dt
			fill.Size = UDim2.fromScale(math.clamp(left / WAIT, 0, 1), 1)
			if left <= 0 then
				break
			end
		elseif call == "ask" and since > 8 then
			call, slow = "open", true
			Hud.toast(L.t("no_link"))
		elseif call == "paid" and since > 20 then
			owed = not free
			break -- ответ потерялся: сервер оставит зов за игроком
		end
	end
	if reviveFrame == f then
		Hud.closeRevive()
	end
end

-- Лист итога убирают его кнопки, а ещё открытое окно и новый заезд: игрок может дойти до них пешком.
local sheet: ImageLabel? = nil
function Hud.closeResult()
	if sheet then
		sheet:Destroy()
		sheet = nil
		Hud.quiet(false)
	end
end

-- Цель выполняется в заезде: что сделать, сколько уже есть, ехать ли сейчас.
function Hud.askRun(step: Journey.Step, data: any)
	Hud.closeResult()
	Hud.quiet(true)
	local f = Ui.sheet(over, UDim2.fromScale(0.5, 0.5), UDim2.fromOffset(580, 300), C.blue, C.cyan, math.min(1.5, Ui.fill(580, 340)))
	sheet = f
	local text = stepText(step)
	PetIcon.item(f, stepGift(step, data), UDim2.fromOffset(74, 44), 140)
	Ui.text(f, text, UDim2.fromOffset(150, 8), UDim2.fromOffset(410, 62), Ui.fitpx(text, 400, 42, true), { align = LEFT })
	local bed, fill = Ui.bar(f, UDim2.new(0.5, 0, 0, 122), UDim2.new(1, -60, 0, 46), C.yellow, V2(0.5, 0))
	fill.Size = UDim2.fromScale(math.clamp(data.journey.Have / step.goal, 0.03, 1), 1)
	Ui.text(bed, L.t("of", L.far(data.journey.Have), L.far(step.goal)), UDim2.new(), UDim2.fromScale(1, 1), 27)
	Ui.button(f, L.t("duel_no"), UDim2.new(0, 30, 1, -32), UDim2.fromOffset(200, 76), C.slate, Hud.closeResult, { anchor = V2(0, 1), px = 28 })
	Ui.button(f, L.t("go_yes"), UDim2.new(1, -30, 1, -32), UDim2.fromOffset(310, 76), C.green, function()
		Hud.closeResult()
		if Hud.run_ then
			Hud.run_()
		end
	end, { anchor = V2(1, 1), px = 36 })
end

-- Одна подсказка после заезда: что помешало уехать дальше и что это лечит. Кнопка сразу покупает, а если монет мало, ставит на дорожку.
local function why(f: ImageLabel, data: any, s: any, result: any)
	local reason, stat = Advice.after(data, s, result)
	local buy = stat ~= nil and stat.can
	Ui.sticker(f, if buy and stat then stat.pic else `mill_{math.ceil(data.tread / 2)}`, UDim2.fromOffset(56, 32), UDim2.fromOffset(112, 112)).Rotation = -6
	Ui.text(f, reason, UDim2.fromOffset(114, 6), UDim2.fromOffset(350, 34), Ui.fitpx(reason, 350, 26, true), { align = LEFT })
	local line = Ui.box(f, UDim2.fromOffset(114, 40), UDim2.fromOffset(350, 30))
	local cure = if buy and stat then stat.name else L.t("why_run")
	local px = Ui.fitpx(cure, if buy then 190 else 350, 22, true)
	Ui.text(line, cure, UDim2.new(), UDim2.new(1, 0, 0, 30), px, { align = LEFT, color = Ui.DIM })
	if buy and stat then
		local x = Ui.wide(cure, px) + 12
		Ui.change(line, stat.now, stat.next, x, 0, 346 - x, 22)
	end
	local b: Ui.Button
	b = Ui.button(f, if buy and stat then L.num(stat.cost :: number) else L.t("why_go"), UDim2.new(1, -14, 0.5, -3), UDim2.fromOffset(150, 58), C.green, function()
		if not buy or not stat then
			Hud.closeResult()
			if Hud.goMill then
				Hud.goMill()
			end
		elseif Hud.ask(table.unpack(stat.ask :: { any })) then
			Sound.play("buy")
			b.frame.Visible = false
			local done = Ui.panel(f, UDim2.new(1, -60, 0.5, -3), UDim2.fromOffset(58, 60), C.green, V2(0.5, 0.5), "chip")
			Ui.pic(done, "check", UDim2.new(0.5, 0, 0.5, -2), UDim2.fromOffset(36, 36), nil, V2(0.5, 0.5))
			line:ClearAllChildren()
			Ui.text(line, L.t("why_done"), UDim2.new(), UDim2.new(1, 0, 0, 30), 22, { align = LEFT, color = C.yellow })
		end
	end, { anchor = V2(1, 0.5), px = 26, coin = buy })
	b.frame.Name = "Cure"
end

-- Итог заезда: в шапке расстояние, ниже карточки монет и добычи, внизу чего не хватило и кнопки.
function Hud.result(result: any, s: any)
	Hud.closeRevive()
	Hud.closeResult()
	clearPop()
	if owed then
		owed = false
		task.delay(0.4, function()
			Hud.toast(L.t("call_late")) -- поверх листа, а не под ним
		end)
	end
	if not result then
		Hud.toast(L.t("failed"), nil, C.red)
		return
	end
	Hud.quiet(true)
	local data = State.data
	local far = result.distance
	local f = Ui.sheet(over, UDim2.fromScale(0.5, if Ui.phone() then 0.51 else 0.54), UDim2.fromOffset(696, 530), C.orange, C.violet, Ui.fill(if result.lost_pet then 1160 else 740, 560))
	sheet = f
	if data then
		Ui.sticker(f, data.sled, UDim2.fromOffset(74, 34), UDim2.fromOffset(170, 170)).Rotation = -6
	end
	local dist = Ui.text(f, L.t("far", L.far(far)), UDim2.fromOffset(160, 2), UDim2.fromOffset(400, 72), 62, { align = LEFT })
	if result.best then
		Ui.tag(f, L.t("record"), UDim2.new(1, -22, 0, 36), 28, C.yellow, V2(1, 0.5), 4)
	end
	-- Карточки. Добычи больше четырёх: в два ряда.
	local TOP, TALL = 108, 168
	local purse = Ui.panel(f, UDim2.fromOffset(28, TOP), UDim2.fromOffset(204, TALL), C.gold)
	Ui.rays(purse, UDim2.fromScale(0.5, 0.36), 0.25)
	Ui.sticker(purse, "coin", UDim2.new(0.5, 0, 0, 56), UDim2.fromOffset(134, 134)).Rotation = 8
	local coins = Ui.text(purse, "+" .. L.num(result.coins), UDim2.new(0, 0, 1, -62), UDim2.new(1, 0, 0, 50), 42)
	local haul: { { any } } = {}
	for _, beast in result.wild or {} do
		table.insert(haul, { `{beast.s}.{beast.m}`, if beast.g then Ui.TIER[beast.g] else Ui.RANK[PetData.pets[beast.s].rarity] })
	end
	for _, egg in result.eggs do
		table.insert(haul, { egg, Ui.EGG[egg] or C.blue })
	end
	local rows = if #haul > 4 then 2 else 1
	local cols = math.ceil(#haul / rows)
	local w, h = 422 / math.max(cols, 1), (TALL + 10) / rows
	for i, row in haul do
		local x, y = (i - 1) % cols, math.floor((i - 1) / cols)
		local card = Ui.panel(f, UDim2.fromOffset(246 + x * w, TOP + y * h), UDim2.fromOffset(w - 10, h - 10), row[2], nil, "card")
		local size = math.min(w * 1.25, h * 1.12)
		Ui.rays(card, UDim2.fromScale(0.5, 0.45), 0.2)
		Ui.sticker(card, row[1], UDim2.fromScale(0.5, 0.44), UDim2.fromOffset(size, size))
	end
	if #haul == 0 then
		local card = Ui.panel(f, UDim2.fromOffset(246, TOP), UDim2.fromOffset(422, TALL), C.slate)
		Ui.sticker(card, "nest", UDim2.new(0.5, 0, 0, 62), UDim2.fromOffset(150, 150)).ImageTransparency = 0.4
		Ui.text(card, L.t("haul_none"), UDim2.new(0, 12, 1, -56), UDim2.new(1, -24, 0, 40), 25)
	end
	if (result.lost or 0) > 0 then
		Ui.tag(f, L.t("eggs_lost", result.lost), UDim2.fromOffset(660, TOP + TALL + 6), 19, C.red, V2(1, 0.5), -2)
	end
	-- Ближайшая цель, до которой немного не хватило: повод поехать ещё раз.
	local text = ""
	if data then
		local best = math.max(data.best, result.distance)
		local nextZone = Zones.list[Zones.indexAt(best) + 1]
		local wild = Hud.nextWild(data)
		local shut = data.world and Zones.list[data.world + 1]
		text = if result.gate then ""
			elseif wild and wild.d > result.distance and wild.d - result.distance < 1500
			then L.t("goal_wild", L.far(wild.d - result.distance), L.t("some_" .. PetData.pets[wild.pet].rarity .. "_low"))
			elseif not result.best and best - result.distance < 1500 then L.t("goal_record", L.far(best - result.distance + 1))
			elseif shut and nextZone == shut then L.t("world_gate", L.t("z_" .. shut.id), L.num(shut.need))
			elseif nextZone then L.t("goal_zone", L.far(nextZone.start - result.distance), L.t("z_" .. nextZone.id))
			else ""
	end
	local goal = Ui.panel(f, UDim2.fromOffset(28, 294), UDim2.new(1, -56, 0, 84), C.blue)
	goal.Name = "Why"
	if data then
		why(goal, data, s, result)
		Ui.text(f, text, UDim2.new(0, 28, 0, 378), UDim2.new(1, -56, 0, 28), Ui.fitpx(text, 600, 21, true))
	end
	-- Ушедшего зверя можно вернуть «Лассо».
	if result.lost_pet and Products.products.Lasso.id ~= 0 then
		local side = Ui.panel(f, UDim2.new(1, 6, 0.5, 0), UDim2.fromOffset(226, 320), Ui.RANK[PetData.pets[result.lost_pet].rarity], V2(0, 0.5))
		side.Active = true -- как и лист: щелчок мимо кнопки не уходит в гнездо за карточкой
		Ui.rays(side, UDim2.fromScale(0.5, 0.36), 0.22)
		PetIcon.pet(side, result.lost_pet, "normal", UDim2.new(0.5, 0, 0, 96), UDim2.fromOffset(250, 250))
		Ui.text(side, L.t("lasso_info", L.name(PetData.pets[result.lost_pet])), UDim2.fromOffset(14, 194), UDim2.new(1, -28, 0, 46), 21, { wrap = true })
		local take = Ui.button(side, L.t("lasso"), UDim2.new(0.5, 0, 1, -20), UDim2.fromOffset(200, 58), C.yellow, function()
			Hud.buy("Lasso")
		end, { anchor = V2(0.5, 1), px = 23, align = LEFT })
		Hud.price("Lasso", take.right)
		-- Передумал платить: предложение остаётся.
		local link = MarketplaceService.PromptProductPurchaseFinished:Connect(function(_, id: number, bought: boolean)
			if bought and id == Products.products.Lasso.id then
				side.Visible = false
			end
		end)
		f.Destroying:Once(function()
			link:Disconnect()
		end)
	end
	-- Внизу три дела: в лагерь, с другом, ещё раз.
	local kind: string?, who: Player? = nil, nil
	if Hud.mate and data and (data.settings.g_done == true or data.rebirths > 0) then
		kind, who = Hud.mate()
	end
	Ui.button(f, L.t("camp"), UDim2.new(0, 30, 1, -36), UDim2.fromOffset(if kind then 142 else 190, 76), C.slate, function()
		Hud.closeResult()
		Hud.duo()
	end, { anchor = V2(0, 1), px = if kind then 24 else 28 })
	if kind then
		friendButton(f, kind, who, UDim2.new(0, 180, 1, -36), V2(210, 76), V2(0, 1), if kind == "one" then 25 else 29)
	end
	Ui.button(f, L.t("again"), UDim2.new(1, -30, 1, -34), UDim2.fromOffset(if kind then 268 else 430, 88), C.green, function()
		Hud.closeResult()
		-- Ещё раз туда же, если этот мир всё ещё открыт.
		local world = if Hud.world and Hud.world <= Zones.from(State.data.speed, State.data.best) then Hud.world else nil
		local function go()
			if Hud.run_ then
				Hud.run_(world)
			end
		end
		if not Hud.duo(go) then
			go()
		end
	end, { anchor = V2(1, 1), px = if kind then 36 else 42 })
	if Env.test then
		return
	end
	Sound.play(if result.best then "win" else "buy")
	task.spawn(function()
		-- Цифры набегают.
		local t = 0
		while f.Parent and t < 1 do
			t = math.min(1, t + task.wait() / 0.8)
			local e = 1 - (1 - t) ^ 3
			coins.Text = "+" .. L.num(result.coins * e)
			dist.Text = L.t("far", L.far(far * e))
		end
	end)
end

function Hud.show(on: boolean)
	camp.Visible = on
end
function Hud.home(): boolean
	return camp.Visible
end
-- В лагере и без окна: можно показывать своё.
function Hud.free(): boolean
	return camp.Visible and not quiet
end

return Hud
