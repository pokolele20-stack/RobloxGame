--!strict
-- Админ. Всем: плашка и строка в чате о его входе, метка над головой и перед именем в чате.
-- Ему самому: окно с игроками, вещами и событиями. Всё решает сервер (Game/Admin), здесь только кнопки.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TextChatService = game:GetService("TextChatService")
local UserInputService = game:GetService("UserInputService")
local Workspace = game:GetService("Workspace")
local Shared = ReplicatedStorage:WaitForChild("Shared")
local Balance = require(Shared:WaitForChild("Balance"))
local PetData = require(Shared:WaitForChild("PetData"))
local Eggs = require(Shared:WaitForChild("Eggs"))
local Net = require(ReplicatedStorage:WaitForChild("LihFolk"):WaitForChild("Net"))
local Env = require(script.Parent.Env)
local Ui = require(script.Parent.Ui)
local L = require(script.Parent.L10n)
local Goods = require(script.Parent.Goods)
local Hud = require(script.Parent.Hud)
local Windows = require(script.Parent.Windows)
local Intro = require(script.Parent.Intro)
local Sound = require(script.Parent.Sound)
local World = require(script.Parent.World)

local AdminPanel = { film = nil :: (() -> ())?, race = nil :: ((Player) -> ())? } -- задаёт Main
local C, V2 = Ui.C, Vector2.new
local W, H = 874, 478 -- место внутри окна (Windows)
local LEFT = Enum.TextXAlignment.Left

local function mine(): boolean
	return Env.player:GetAttribute("Admin") == true
end

---------------------------------------------------------------------------
-- Что видят все
---------------------------------------------------------------------------
local plates: { { string } } = {}
local plating = false
-- Крупная плашка вверху экрана, по одной. Ждёт, пока игрок свободен в лагере: ни дорогу в заезде, ни окно она не закрывает. В чате строка сразу.
function AdminPanel.plate(title: string, text: string)
	table.insert(plates, { title, text })
	if plating then
		return
	end
	plating = true
	while #plates > 0 do
		while not Env.test and (not Hud.free() or Hud.training or Intro.active or World.indoors) do
			task.wait(0.3)
		end
		local row = table.remove(plates, 1) :: { string }
		local px = Ui.fitpx(row[2], 640, 40, true)
		local wide = math.max(400, math.min(640, Ui.wide(row[2], px)) + 180)
		local f = Ui.panel(Hud.top(), UDim2.new(0.5, 0, 0, 78), UDim2.fromOffset(wide, 116), C.red, V2(0.5, 0))
		f.Name = "AdminPlate"
		Ui.rays(f, UDim2.new(0, 70, 0.5, 0), 0.2)
		Ui.sticker(f, "yeti_king.normal", UDim2.fromOffset(62, 42), UDim2.fromOffset(158, 158)).Rotation = -6
		Ui.tag(f, L.t("admin_tag"), UDim2.fromOffset(150, -14), 22, C.yellow, nil, -3)
		Ui.text(f, row[1], UDim2.fromOffset(250, 8), UDim2.new(1, -270, 0, 26), 21, { align = LEFT, raw = true })
		Ui.text(f, row[2], UDim2.fromOffset(152, 34), UDim2.new(1, -172, 0, 66), px, { align = LEFT, wrap = true, raw = true })
		if Env.test then
			break
		end
		Sound.play("win")
		local s = Ui.scale(f, 0.6)
		Ui.tween(s, 0.3, { Scale = 1 })
		task.wait(5)
		f:Destroy()
	end
	plating = false
end

-- В строках чата работают теги: чужое имя не должно стать разметкой.
local function plain(text: string): string
	return (string.gsub(string.gsub(string.gsub(text, "&", "&amp;"), "<", "&lt;"), ">", "&gt;"))
end
local function mark(): string
	return `<font color="#{C.red:ToHex()}"><b>[{L.t("admin_tag")}]</b></font> `
end

-- Плашка и строка в чате. who: имя мелко над словами.
local function tell(who: string, text: string)
	task.spawn(AdminPanel.plate, who, text)
	task.spawn(function()
		local list = TextChatService:WaitForChild("TextChannels", 20)
		local channel = list and list:WaitForChild("RBXSystem", 20)
		if channel then
			(channel :: TextChannel):DisplaySystemMessage(mark() .. plain(if who ~= "" then `{who}: {text}` else text))
		end
	end)
end

-- Метка над головой. Поднята над именем в точках экрана: издали она иначе ложилась бы на имя.
function AdminPanel.wear(char: Instance)
	local head = char:WaitForChild("Head", 20)
	if not head or head:FindFirstChild("AdminTag") then
		return
	end
	local g = Ui.new("BillboardGui", { Name = "AdminTag", Size = UDim2.fromOffset(120, 44), StudsOffsetWorldSpace = Vector3.new(0, 2.2, 0), SizeOffset = V2(0, 1), MaxDistance = 100, LightInfluence = 0, AutoLocalize = false }, head)
	Ui.tag(g, L.t("admin_tag"), UDim2.fromScale(0.5, 0.5), 22, C.red, V2(0.5, 0.5))
end

-- Плашка, которую игроку повесил админ: слова и цвет в атрибуте Tag. У самого админа она стоит над его меткой.
function AdminPanel.badge(player: Player)
	local head = player.Character and player.Character:FindFirstChild("Head")
	if not head then
		return
	end
	local old = head:FindFirstChild("PlayerTag")
	if old then
		old:Destroy()
	end
	local tag = player:GetAttribute("Tag") :: string?
	if not tag then
		return
	end
	local text = string.sub(tag, 7)
	local g = Ui.new("BillboardGui", { Name = "PlayerTag", Size = UDim2.fromOffset(Ui.wide(text, 22) + 60, 44), StudsOffsetWorldSpace = Vector3.new(0, 2.2, 0), SizeOffset = V2(0, if player:GetAttribute("Admin") then 1.95 else 1), MaxDistance = 100, LightInfluence = 0, AutoLocalize = false }, head)
	local plate = Ui.tag(g, text, UDim2.fromScale(0.5, 0.5), 22, Color3.fromHex(string.sub(tag, 1, 6)), V2(0.5, 0.5));
	(plate:FindFirstChildOfClass("TextLabel") :: TextLabel).AutoLocalize = false
end

-- fresh: игрок вошёл при нас. Кто уже был на сервере, у того только метка.
local function meet(player: Player, fresh: boolean)
	local done = false
	local function look()
		if done or player:GetAttribute("Admin") ~= true then
			return
		end
		done = true
		if fresh then
			tell("", L.t("admin_in", player.DisplayName))
		end
		player.CharacterAdded:Connect(AdminPanel.wear)
		if player.Character then
			task.spawn(AdminPanel.wear, player.Character)
		end
	end
	player:GetAttributeChangedSignal("Admin"):Connect(look)
	look()
	local function badge()
		AdminPanel.badge(player)
	end
	player:GetAttributeChangedSignal("Tag"):Connect(badge)
	player:GetAttributeChangedSignal("Admin"):Connect(badge)
	player.CharacterAdded:Connect(function(char: Model)
		char:WaitForChild("Head", 20)
		badge()
	end)
	badge()
end

---------------------------------------------------------------------------
-- Окно админа
---------------------------------------------------------------------------
local target: Player? = nil
local kind = "pets"
local picked, coat, tier, amount = "", "normal", "", ""
local message = ""
local words, ink = "", "FF4D5E" -- плашка: слова и цвет
local worded: Player? = nil -- чьи они
local doubt: string? = nil -- переспрашиваем: «kick» выгнать, «ban» закрыть вход
local whose: Player? = nil -- о ком who
local who: any = nil -- что у него есть (сервер, «look»)
local marked: { [string]: boolean } = {} -- кого забрать
local copies: { any }? = nil -- копии перед сбросом: список открыт
type Sure = { title: string, lines: { string }, pets: { any }?, go: string, act: () -> () }
local sure: Sure? = nil -- вопрос перед изъятием и сбросом: у кого и что
local fill: (() -> ())? = nil -- числа и порядок зверей на полке выдачи

local function face(parent: Instance, player: Player, pos: UDim2, px: number)
	local f = Ui.panel(parent, pos, UDim2.fromOffset(px, px + 6), C.cyan, V2(0.5, 0.5), "card")
	Ui.new("ImageLabel", { BackgroundTransparency = 1, Image = `rbxthumb://type=AvatarHeadShot&id={player.UserId}&w=150&h=150`, Position = UDim2.fromOffset(8, 6), Size = UDim2.new(1, -16, 1, -20) }, f)
end

local function send(what: string, id: string?, n: number?, extra: string?): boolean
	return target ~= nil and Hud.ask("Admin", what, (target :: Player).UserId, id or "", n or 0, extra or "") ~= nil
end

local function field(parent: Instance, pos: UDim2, size: UDim2, text: string, hint: string, set: (string) -> ()): TextBox
	local slot = Ui.pic(parent, "slot", pos, size, Ui.WHITE)
	local box = Ui.new("TextBox", {
		BackgroundTransparency = 1, Position = UDim2.fromOffset(14, 0), Size = UDim2.new(1, -28, 1, 0), Text = text, PlaceholderText = hint, TextSize = 24, PlaceholderColor3 = C.off,
		FontFace = Ui.font(), TextColor3 = Ui.INK, ClearTextOnFocus = false, TextXAlignment = LEFT, ClipsDescendants = true,
	}, slot)
	box:GetPropertyChangedSignal("Text"):Connect(function()
		set(box.Text)
	end)
	return box
end

-- Спросить сервер, что у игрока есть: по этому считаются сила и «Скорость».
local function study(player: Player)
	local got = Hud.ask("Admin", "look", player.UserId, "", 0, "")
	if got and whose == player then
		who = got
		if fill then
			fill()
		elseif kind == "take" and Hud.window == "admin" then
			Windows.rebuild()
		end
	end
end
local function meetPlayer(player: Player)
	whose, who, marked, copies, sure = player, nil, {}, nil, nil
	task.spawn(study, player)
end

-- Сила, «Скорость» в секунду и «Скорость» игрока после выдачи: с выбранным окрасом, уровнем и ступенью.
local function weigh(id: string): (number, number, number)
	local n = tonumber(amount)
	local level = if n and n == n then math.clamp(math.floor(n), 1, PetData.MAX_LEVEL) else 1
	local pet = { s = id, m = coat, x = PetData.levelXp(level), g = if tier == "" then nil else tier }
	if who then
		return Goods.gift(who, pet)
	end
	return PetData.power(id, coat, pet.x, pet.g), 0, 0
end
-- Все виды от сильного к слабому.
local function ranked(): { string }
	local power: { [string]: number }, out = {}, table.clone(PetData.order)
	for _, id in out do
		power[id] = weigh(id)
	end
	table.sort(out, function(x, y)
		return if power[x] == power[y] then x < y else power[x] > power[y]
	end)
	return out
end

type Row = { id: string, pic: string?, icon: string?, color: Color3, name: string, ask: string, thing: string, sums: { number } }
-- Полки: что можно дать. sums: готовые числа, другое вписывают руками.
local function shelf(): { Row }
	local out: { Row } = {}
	local function put(id: string, color: Color3, name: string, ask: string, thing: string, sums: { number }, pic: string?, icon: string?)
		table.insert(out, { id = id, pic = pic, icon = icon, color = color, name = name, ask = ask, thing = thing, sums = sums })
	end
	if kind == "pets" then
		for _, id in ranked() do
			put(id, Ui.RANK[PetData.pets[id].rarity], L.name(PetData.pets[id]), "pet", id, { 1, 10, PetData.MAX_LEVEL }, `{id}.{coat}`)
		end
	elseif kind == "items" then
		for i = #Eggs.order, 1, -1 do
			local id = Eggs.order[i]
			put(id, Ui.EGG[id] or C.blue, L.name(Eggs.eggs[id]), "item", id, { 1, 10, 100 }, id)
		end
		for _, row in { { "potion_speed", C.blue }, { "potion_coins", C.orange }, { "potion_luck", C.green }, { "treat", C.pink }, { "tuft", C.cyan } } :: { { any } } do
			local id = row[1]
			put(id, row[2], L.item(id), "item", id, { 1, 10, 100 }, id)
		end
	elseif kind == "sleds" then
		for _, sled in Balance.sledList do
			if not sled.pass then
				put(sled.id, C.orange, L.name(sled), "sled", sled.id, {}, sled.id)
			end
		end
	else
		put("coins", C.orange, L.t("coins"), "coins", "", { 1e4, 1e6, 1e9 }, "coin")
		put("speed", C.blue, L.t("speed"), "speed", "", { 1e4, 1e6, 1e9 }, nil, "bolt")
		put("rebirths", C.violet, L.t("rebirths"), "rebirths", "", { 1, 5, 10 }, "tuft")
		put("tread", C.leaf, L.t("admin_tread"), "tread", "", { 1, 4, #Balance.treadmills }, "mill_4")
		for id, look in { runners = { "sled_husky", C.orange }, magnet = { "Magnet", C.red }, nitro = { "potion_speed", C.leaf } } :: { [string]: { any } } do
			put(id, look[2], L.t("up_" .. id), "up", id, { 0, 5, Balance.upgrades[id].max }, look[1])
		end
	end
	return out
end

-- Кнопки в ряд от x на ширину room: каждой столько места, сколько её слову.
type Chip = { text: string, color: Color3, act: () -> (), name: string? }
local function chips(parent: Instance, list: { Chip }, x: number, y: UDim, room: number, high: number, size: number?)
	local px = size or 21
	local sum = 0
	for _, one in list do
		sum += Ui.wide(one.text, px)
	end
	local pad = (room - sum - 6 * (#list - 1)) / #list
	for _, one in list do
		local w = Ui.wide(one.text, px) + pad
		local made = Ui.button(parent, one.text, UDim2.new(0, x, y.Scale, y.Offset), UDim2.fromOffset(w, high), one.color, one.act, { px = px })
		made.label.Position, made.label.Size = UDim2.fromOffset(4, 0), UDim2.new(1, -8, 1, 0)
		made.frame.Name = one.name or "Chip"
		x += w + 6
	end
end

-- Карточка зверя: сила слева сверху, картинка, имя, внизу его «Скорость» в секунду. Уровень справа сверху, если зверь уже чей-то.
type Card = { button: Ui.Button, power: TextLabel, each: TextLabel }
local CARD = V2(150, 150)
local function petCard(parent: Instance, at: UDim2, pet: any, color: Color3, on: boolean, act: () -> (), level: number?): Card
	local card = Ui.button(parent, "", at, UDim2.fromOffset(CARD.X, CARD.Y), if on then C.yellow else color, act, { pic = "card", quiet = true })
	local f, ink = card.frame, if on then Ui.INK else nil
	Ui.sticker(f, `{pet.s}.{pet.m}`, UDim2.new(0.5, 0, 0, 54), UDim2.fromOffset(90, 90))
	Ui.sticker(f, "s_power", UDim2.fromOffset(18, 17), UDim2.fromOffset(30, 30))
	local power = Ui.text(f, "", UDim2.fromOffset(34, 3), UDim2.fromOffset(80, 28), 21, { align = LEFT })
	if level then
		Ui.text(f, L.t("admin_lvl", level), UDim2.new(1, -68, 0, 3), UDim2.fromOffset(58, 28), 18, { align = Enum.TextXAlignment.Right, color = C.yellow })
	end
	Ui.text(f, L.name(PetData.pets[pet.s]), UDim2.fromOffset(6, 82), UDim2.new(1, -12, 0, 38), 18, { wrap = true, color = ink })
	local each = Ui.text(f, "", UDim2.fromOffset(6, 117), UDim2.new(1, -12, 0, 24), 21, { color = if on then Ui.INK else C.yellow })
	return { button = card, power = power, each = each }
end

-- Любой цвет: двенадцать тонов по пять оттенков, серые, а точный кодом.
local SHADES = { { 0.4, 1 }, { 0.7, 1 }, { 1, 1 }, { 1, 0.7 }, { 1, 0.42 } }
local GREYS = { 1, 0.8, 0.55, 0.3, 0.1 }
local function tagShelf(b: Frame, player: Player)
	if worded ~= player then
		local tag = player:GetAttribute("Tag") :: string?
		worded, words, ink = player, if tag then string.sub(tag, 7) else "", if tag then string.sub(tag, 1, 6) else "FF4D5E"
	end
	local stand = Ui.box(b, UDim2.fromOffset(556, 58), UDim2.fromOffset(316, 54))
	local function show()
		stand:ClearAllChildren()
		local text = if words == "" then L.t("admin_tags") else words
		Ui.tag(stand, text, UDim2.fromScale(0.5, 0.5), Ui.fitpx(text, 250, 28, true), Color3.fromHex(ink), V2(0.5, 0.5))
	end
	local box: TextBox
	box = field(b, UDim2.fromOffset(226, 60), UDim2.fromOffset(320, 50), words, L.t("admin_words"), function(text: string)
		local cut = utf8.offset(text, 21)
		if cut then
			box.Text = string.sub(text, 1, cut - 1)
			return
		end
		words = text
		show()
	end)
	show()
	for x = 1, 13 do
		for y = 1, 5 do
			local color = if x == 13 then Color3.new(GREYS[y], GREYS[y], GREYS[y]) else Color3.fromHSV((x - 1) / 12, SHADES[y][1], SHADES[y][2])
			local code = string.upper(color:ToHex())
			local cell = Ui.button(b, "", UDim2.fromOffset(226 + (x - 1) * 50, 126 + (y - 1) * 50), UDim2.fromOffset(47, 47), color, function()
				ink = code
				Windows.rebuild()
			end, { quiet = true, pic = "chip" })
			cell.frame.Name = "Shade"
			if code == ink then
				Ui.pic(cell.frame, "check", UDim2.new(0.5, 0, 0.5, -2), UDim2.fromOffset(28, 28), if Ui.light(color) then Ui.INK else nil, V2(0.5, 0.5))
			end
		end
	end
	Ui.text(b, L.t("admin_color"), UDim2.new(0, 226, 1, -56), UDim2.fromOffset(82, 48), 22, { align = LEFT })
	field(b, UDim2.new(0, 310, 1, -56), UDim2.fromOffset(150, 48), ink, "FF4D5E", function(text: string)
		local code = string.match(text, "^#?(%x%x%x%x%x%x)$")
		if code then
			ink = string.upper(code)
			show()
		end
	end)
	Ui.button(b, L.t("admin_off"), UDim2.new(1, -200, 1, 2), UDim2.fromOffset(170, 66), C.slate, function()
		if send("tag") then
			words = ""
			Windows.rebuild()
		end
	end, { anchor = V2(1, 1), px = 26 })
	local give = Ui.button(b, L.t("admin_give"), UDim2.new(1, 0, 1, 2), UDim2.fromOffset(188, 66), C.green, function()
		if string.find(words, "%S") and send("tag", words, 0, ink) then
			Hud.toast(L.t("admin_done"))
		end
	end, { anchor = V2(1, 1), px = 32 })
	give.frame.Name = "Give"
end

-- Полка «Питомцы»: у каждого вида видно, что он даст этому игроку, сильные впереди. Уровень и ступень меняют порядок на месте: список не прыгает, выбранный тот же.
local function petShelf(b: Frame)
	local tall = 214
	local list = Ui.scroll(b, UDim2.fromOffset(224, 48), UDim2.new(1, -224, 1, -56 - tall))
	list.Name = "List"
	Ui.grid(list, UDim2.fromOffset(CARD.X, CARD.Y), 8)
	local cards: { [string]: Card } = {}
	for _, id in PetData.order do
		cards[id] = petCard(list, UDim2.new(), { s = id, m = coat }, Ui.RANK[PetData.pets[id].rarity], id == picked, function()
			picked = id
			Windows.rebuild()
		end)
	end
	local stand = Ui.box(b, UDim2.new(0, 226 + 4 * 112, 1, -160), UDim2.new(1, -226 - 4 * 112, 0, 44)) -- «Скорость» игрока сейчас и с выбранным
	fill = function()
		if not list.Parent then
			return
		end
		for i, id in ranked() do
			local power, each = weigh(id)
			local card = cards[id]
			card.button.frame.LayoutOrder = i
			card.power.Text = L.num(power)
			card.each.Text = if who then "+" .. L.num(each) .. L.t("per_sec") else ""
		end
		stand:ClearAllChildren()
		if who then
			local _, _, after = weigh(picked)
			if after > who.rate * (1 + 1e-9) then
				Ui.sticker(stand, "s_power", UDim2.fromOffset(16, 20), UDim2.fromOffset(34, 34))
				Ui.change(stand, L.num(who.rate), L.num(after) .. L.t("per_sec"), 32, 6, 164, 24)
			else
				Ui.text(stand, L.t("admin_same"), UDim2.fromOffset(6, 0), UDim2.new(1, -8, 1, 0), 21, { wrap = true })
			end
		end
	end;
	(fill :: () -> ())()
	local dots: { Chip } = {}
	for i, m in PetData.MUTATION_ORDER do
		dots[i] = { text = if m == "normal" then L.t("admin_plain") else L.name(PetData.MUTATION[m]), color = if coat == m then C.yellow else C.slate, name = "Coat", act = function()
			coat = m
			Windows.rebuild()
		end }
	end
	chips(b, dots, 226, UDim.new(1, -112), W - 226, 46)
	local rows: { { Chip } } = { {}, {} }
	for i, id in { "", table.unpack(PetData.TIER_ORDER) } do
		table.insert(rows[if i <= 5 then 1 else 2], { text = if id == "" then L.t("no_tier") else L.name(PetData.TIER[id]), color = if tier == id then C.yellow else C.slate, name = "Tier", act = function()
			tier = id
			Windows.rebuild()
		end })
	end
	chips(b, rows[1], 226, UDim.new(1, -208), W - 226, 44, 18)
	chips(b, rows[2], 226, UDim.new(1, -160), 4 * 112 - 6, 44, 18)
end

-- Вопрос вместо полки: у кого и что убирается. Без «да» ничего не уходит.
local function question(b: Frame, q: Sure)
	local f = Ui.panel(b, UDim2.fromOffset(226, 0), UDim2.new(1, -226, 1, 0), C.blue, nil, "card")
	Ui.text(f, q.title, UDim2.fromOffset(22, 10), UDim2.new(1, -44, 0, 44), Ui.fitpx(q.title, W - 280, 32, true), { align = LEFT, raw = true })
	local y = 62
	local pets = q.pets or {}
	for i = 1, math.min(#pets, if #pets > 5 then 4 else 5) do
		local pet = pets[i]
		Ui.sticker(f, `{pet.s}.{pet.m}`, UDim2.fromOffset(46, y + 20), UDim2.fromOffset(54, 54))
		local name = (if pet.g then L.name(PetData.TIER[pet.g]) .. " " else "") .. (if pet.m ~= "normal" then L.name(PetData.MUTATION[pet.m]) .. " " else "") .. L.name(PetData.pets[pet.s])
		local text = L.t("admin_pet_line", name, tostring(PetData.level(pet.x)))
		Ui.text(f, text, UDim2.fromOffset(82, y), UDim2.new(1, -104, 0, 40), Ui.fitpx(text, W - 340, 24, true), { align = LEFT })
		y += 44
	end
	if #pets > 5 then
		Ui.text(f, L.t("admin_more", #pets - 4), UDim2.fromOffset(82, y), UDim2.new(1, -104, 0, 40), 24, { align = LEFT })
		y += 44
	end
	Ui.text(f, table.concat(q.lines, "\n"), UDim2.fromOffset(22, y + 6), UDim2.new(1, -44, 1, -y - 104), 23, { align = LEFT, wrap = true, top = true, color = if q.pets then C.yellow else nil })
	Ui.button(f, L.t("admin_no"), UDim2.new(0, 18, 1, -22), UDim2.fromOffset(240, 66), C.green, function()
		sure = nil
		Windows.rebuild()
	end, { anchor = V2(0, 1), px = 28 })
	Ui.button(f, q.go, UDim2.new(1, -18, 1, -22), UDim2.fromOffset(300, 66), C.red, q.act, { anchor = V2(1, 1), px = Ui.fitpx(q.go, 260, 28, true) }).frame.Name = "Sure"
end

-- Копии перед полным сбросом: какую вернуть.
local function undo(b: Frame, player: Player, list: { any })
	local name = player.DisplayName
	Ui.button(b, L.t("back"), UDim2.fromOffset(226, 58), UDim2.fromOffset(150, 50), C.slate, function()
		copies = nil
		Windows.rebuild()
	end, { px = 23 })
	if #list == 0 then
		Ui.text(b, L.t("admin_undo_none"), UDim2.fromOffset(236, 130), UDim2.new(1, -250, 0, 80), 26, { wrap = true })
	end
	for i, copy in list do
		local when = os.date("%d.%m %H:%M", copy.at) :: string
		local f = Ui.panel(b, UDim2.fromOffset(226, 58 + 62 * i), UDim2.new(1, -226, 0, 58), C.blue, nil, "plank")
		Ui.text(f, when, UDim2.fromOffset(18, 0), UDim2.fromOffset(130, 52), 21, { align = LEFT, raw = true })
		local text = L.t("admin_copy", L.far(copy.best), tostring(copy.rebirths), tostring(copy.pets))
		Ui.text(f, text, UDim2.fromOffset(152, 0), UDim2.new(1, -300, 0, 52), Ui.fitpx(text, W - 226 - 300, 21, true), { align = LEFT, wrap = true })
		Ui.button(f, L.t("admin_back"), UDim2.new(1, -8, 0.5, -3), UDim2.fromOffset(130, 46), C.green, function()
			sure = { title = L.t("admin_undo_ask", name), lines = { L.t("admin_undo_text", when) }, go = L.t("admin_back"), act = function()
				if send("back", "", copy.at) then
					target = nil
					Hud.toast(L.t("admin_ready"))
					Windows.rebuild()
				end
			end }
			Windows.rebuild()
		end, { anchor = V2(1, 0.5), px = 21 }).frame.Name = "Copy"
	end
end

-- Полка «Отнять»: питомцы игрока, сброс по частям и целиком, возврат, топ.
local PARTS = { { "speed", "speed" }, { "coins", "coins" }, { "pets", "admin_pets" }, { "rebirths", "rebirths" }, { "all", "admin_all" } }
local function taking(b: Frame, player: Player)
	if not who then
		Ui.text(b, L.t("busy"), UDim2.fromOffset(226, 160), UDim2.new(1, -226, 0, 60), 30)
		return
	end
	if copies then
		undo(b, player, copies)
		return
	end
	local name = player.DisplayName
	local crew = {}
	for i, uid in who.team do
		if i <= who.slots and who.pets[uid] then
			table.insert(crew, who.pets[uid])
		end
	end
	local top, low = Balance.edge(crew)
	local each = who.rate / Balance.teamPower(crew)
	local power: { [string]: number }, uids, chosen, dear = {}, {} :: { string }, {} :: { string }, 0
	for uid: string, pet in who.pets do
		power[uid] = Balance.pull(pet, top, low)
		table.insert(uids, uid)
	end
	table.sort(uids, function(x, y)
		return if power[x] == power[y] then x < y else power[x] > power[y]
	end)
	for _, uid in uids do
		if marked[uid] then
			table.insert(chosen, uid)
		end
	end
	local list = Ui.scroll(b, UDim2.fromOffset(224, 48), UDim2.new(1, -224, 1, -48 - 122))
	list.Name = "List"
	Windows.grid(list, W - 224, H - 170, CARD, 8, #uids, function(i: number, at: UDim2)
		local uid = uids[i]
		local pet = who.pets[uid]
		local card = petCard(list, at, pet, if pet.g then Ui.TIER[pet.g] else Ui.RANK[PetData.pets[pet.s].rarity], marked[uid] == true, function()
			marked[uid] = if marked[uid] then nil else true
			Windows.rebuild()
		end, PetData.level(pet.x))
		card.power.Text, card.each.Text = L.num(power[uid]), "+" .. L.num(power[uid] * each) .. L.t("per_sec")
		if table.find(who.team, uid) then
			Ui.sticker(card.button.frame, "sled_husky", UDim2.fromOffset(26, 64), UDim2.fromOffset(46, 46)) -- едет в упряжке
		end
		if PetData.pets[pet.s].paid then
			Ui.tag(card.button.frame, utf8.char(0xE002), UDim2.new(1, -8, 0, 34), 20, C.orange, V2(1, 0), 4)
		end
	end)
	local function go(part: string, id: string)
		local count = 0
		for _, pet in who.pets do
			count += if PetData.dear(pet) then 0 else 1
		end
		local now = if part == "pets" then count elseif part == "rebirths" then who.rebirths else L.num(who[part] or 0)
		sure = { title = L.t("admin_reset_ask", name, L.t(id)), lines = { if part == "all" then L.t("admin_reset_all") else L.t("admin_reset_" .. part, tostring(now)) }, go = L.t("admin_reset_do"), act = function()
			if send("reset", part) then
				Hud.toast(L.t("admin_ready"))
				sure = nil
				if part == "all" then
					target = nil -- он уже выходит
				else
					study(player)
				end
				Windows.rebuild()
			end
		end }
		Windows.rebuild()
	end
	local resets: { Chip } = {}
	for i, row in PARTS do
		resets[i] = { text = L.t(row[2]), color = if row[1] == "all" then C.red else C.slate, name = "Reset", act = function()
			go(row[1], row[2])
		end }
	end
	local word = L.t("admin_reset")
	Ui.text(b, word, UDim2.new(0, 230, 1, -118), UDim2.fromOffset(90, 44), 22, { align = LEFT })
	chips(b, resets, 310, UDim.new(1, -118), W - 310, 48)
	local low2: { Chip } = { { text = L.t("admin_undo"), color = C.slate, act = function()
		local got = Hud.ask("Admin", "copies", player.UserId, "", 0, "")
		if got and target == player then
			copies = got
			Windows.rebuild()
		end
	end } }
	if player ~= Env.player then -- сам админ в таблицы и так не попадает
		table.insert(low2, { text = L.t(if who.off then "admin_top_return" else "admin_top"), color = C.slate, act = function()
			local off = not who.off
			sure = { title = L.t(if off then "admin_top_off" else "admin_top_on", name), lines = { if off then L.t("admin_top_text") else "" }, go = L.t(if off then "admin_cut" else "admin_back"), act = function()
				if Hud.ask("Admin.Top", player.UserId, off) then
					Hud.toast(L.t("admin_ready"))
					sure = nil
					study(player)
					Windows.rebuild()
				end
			end }
			Windows.rebuild()
		end })
	end
	table.insert(low2, { text = L.t("admin_take_n", #chosen), color = if #chosen > 0 then C.red else C.off, name = "Take", act = function()
		if #chosen == 0 then
			Hud.toast(L.t("admin_take_who"))
			return
		end
		local pets, lines, paid = {}, {}, 0
		for i, uid in chosen do
			pets[i] = who.pets[uid]
			paid += if PetData.pets[pets[i].s].paid then 1 else 0
		end
		if paid > 0 then
			table.insert(lines, L.t("admin_take_paid", paid))
		end
		if #chosen == #uids then
			table.insert(lines, L.t("admin_take_last"))
		end
		sure = { title = L.t("admin_take_ask", name), lines = lines, pets = pets, go = L.t("admin_take_n", #chosen), act = function()
			local got = Hud.ask("Admin.Take", player.UserId, chosen)
			if got then
				Hud.toast(L.t("admin_taken", got.count))
				sure, marked = nil, {}
				study(player)
				Windows.rebuild()
			end
		end }
		Windows.rebuild()
	end })
	chips(b, low2, 226, UDim.new(1, -62), W - 226, 62)
end

-- Кому и что дать.
local function person(b: Frame, player: Player)
	local side = Ui.panel(b, UDim2.new(), UDim2.new(0, 214, 1, 0), C.red)
	Ui.rays(side, UDim2.fromOffset(107, 80), 0.2)
	face(side, player, UDim2.fromOffset(107, 74), 116)
	Ui.text(side, player.DisplayName, UDim2.fromOffset(12, 138), UDim2.new(1, -24, 0, 34), Ui.fitpx(player.DisplayName, 188, 27, true), { raw = true })
	local y = 178
	-- half: левая или правая половина строки.
	local function act(text: string, color: Color3, run: () -> (), half: number?)
		local w = if half then 88 else 182
		Ui.button(side, text, UDim2.fromOffset(if half == 2 then 110 else 16, y), UDim2.fromOffset(w, 50), color, run, { px = Ui.fitpx(text, w - 12, 23, true) })
		y += if half == 1 then 0 else 55
	end
	if doubt then
		Ui.text(side, L.t(if doubt == "ban" then "admin_sure" else "admin_kick_sure"), UDim2.fromOffset(14, y), UDim2.new(1, -28, 0, 50), 21, { wrap = true })
		y += 55
		for _, row in if doubt == "ban" then { { "admin_week", 7 }, { "admin_ever", 0 } } else { { "admin_kick", 0 } } :: { { any } } do
			act(L.t(row[1]), C.ink, function()
				if send(doubt :: string, "", row[2]) then
					target, doubt = nil, nil
					Windows.rebuild()
				end
			end)
		end
		act(L.t("admin_no"), C.green, function()
			doubt = nil
			Windows.rebuild()
		end)
	else
		act(L.t("admin_players"), C.slate, function()
			target = nil
			Windows.rebuild()
		end)
		if player == Env.player then
			act(L.t("admin_novice"), C.green, function()
				sure = { title = L.t("admin_novice_ask"), lines = { L.t("admin_novice_text") }, go = L.t("admin_novice_go"), act = function()
					send("reset", "novice")
				end }
				Windows.rebuild()
			end)
		else
			act(L.t("duel_ask"), C.violet, function()
				if AdminPanel.race then
					AdminPanel.race(player)
				end
			end)
			act(L.t("admin_bring"), C.green, function()
				send("bring")
			end, 1)
			act(L.t("admin_visit"), C.green, function()
				send("visit")
			end, 2)
			act(L.t("admin_kick"), C.ink, function()
				doubt = "kick"
				Windows.rebuild()
			end)
			act(L.t("admin_ban"), C.ink, function()
				doubt = "ban"
				Windows.rebuild()
			end)
		end
	end
	fill = nil
	if whose ~= player then
		meetPlayer(player)
	end
	if sure then
		question(b, sure)
		return
	end
	local tabs: { Chip } = {}
	for i, name in { "pets", "items", "sleds", "stats", "tags", "take" } do
		tabs[i] = { text = L.t("admin_" .. name), color = if kind == name then C.yellow else C.slate, act = function()
			kind, picked, amount, copies = name, "", "", nil
			Windows.rebuild()
		end }
	end
	chips(b, tabs, 226, UDim.new(0, 0), W - 226, 46)
	if kind == "take" then
		taking(b, player)
		return
	elseif kind == "tags" then
		tagShelf(b, player)
		return
	end
	local rows = shelf()
	local now = rows[1]
	for _, row in rows do
		now = if row.id == picked then row else now
	end
	picked = now.id
	if amount == "" and #now.sums > 0 then
		amount = tostring(now.sums[1])
	end
	if kind == "pets" then
		petShelf(b)
	else
		local list = Ui.scroll(b, UDim2.fromOffset(224, 48), UDim2.new(1, -224, 1, -56 - 64))
		list.Name = "List"
		Ui.grid(list, UDim2.fromOffset(150, 142), 8)
		for i, row in rows do
			local card = Ui.button(list, "", UDim2.new(), UDim2.new(), if row == now then C.yellow else row.color, function()
				picked = row.id
				if #row.sums > 0 and not table.find(row.sums, tonumber(amount) or -1) then
					amount = tostring(row.sums[1])
				end
				Windows.rebuild()
			end, { pic = "card", quiet = true })
			card.frame.LayoutOrder = i
			if row.pic then
				Ui.sticker(card.frame, row.pic, UDim2.new(0.5, 0, 0, 44), UDim2.fromOffset(124, 124))
			else
				Ui.pic(card.frame, row.icon :: string, UDim2.new(0.5, 0, 0, 48), UDim2.fromOffset(76, 76), nil, V2(0.5, 0.5))
			end
			Ui.text(card.frame, row.name, UDim2.fromOffset(8, 92), UDim2.new(1, -16, 0, 40), 18, { wrap = true, color = if row == now then Ui.INK else nil })
		end
	end
	local x = 226
	if #now.sums > 0 then
		Ui.text(b, L.t(if now.ask == "pet" or now.ask == "tread" or now.ask == "up" then "admin_level" else "admin_count"), UDim2.new(0, x, 1, -56), UDim2.fromOffset(92, 48), 22, { align = LEFT })
		field(b, UDim2.new(0, x + 94, 1, -56), UDim2.fromOffset(120, 48), amount, "1", function(text: string)
			amount = text
			if fill then
				fill()
			end
		end)
		for i, n in now.sums do
			Ui.button(b, L.num(n), UDim2.new(0, x + 222 + (i - 1) * 74, 1, -56), UDim2.fromOffset(68, 50), if tonumber(amount) == n then C.yellow else C.slate, function()
				amount = tostring(n)
				Windows.rebuild()
			end, { px = 18 })
		end
	end
	local give = Ui.button(b, L.t("admin_give"), UDim2.new(1, 0, 1, 2), UDim2.fromOffset(188, 66), C.green, function()
		if send(now.ask, now.thing, tonumber(amount) or 0, if tier == "" then coat else `{coat}:{tier}`) then
			Hud.toast(L.t("admin_done"))
			study(player)
		end
	end, { anchor = V2(1, 1), px = 32 })
	give.frame.Name = "Give"
end

-- Список игроков и то, что касается всего сервера.
local function crowd(b: Frame)
	whose = nil -- выберут снова, спросим заново
	local list = Ui.scroll(b, UDim2.new(), UDim2.new(1, 0, 1, -148))
	list.Name = "List"
	Ui.grid(list, UDim2.fromOffset(204, 156), 10)
	for i, player in Env.players() do
		local card = Ui.button(list, "", UDim2.new(), UDim2.new(), if player == Env.player then C.red else Ui.RANK[(i - 1) % 4 + 1], function()
			target = player
			Windows.rebuild()
		end, { pic = "card", quiet = true })
		card.frame.LayoutOrder = if player == Env.player then 0 else i
		face(card.frame, player, UDim2.new(0.5, 0, 0, 62), 96)
		Ui.text(card.frame, player.DisplayName, UDim2.fromOffset(10, 112), UDim2.new(1, -20, 0, 30), Ui.fitpx(player.DisplayName, 180, 23, true), { raw = true })
	end
	local function me(what: string, text: string?)
		target = Env.player
		local ok = send(what, text)
		target = nil
		return ok
	end
	local yeti = Ui.button(b, L.t("admin_yeti"), UDim2.new(0, 0, 1, -72), UDim2.new(1 / 3, -8, 0, 66), C.violet, function()
		me("yeti")
	end, { anchor = V2(0, 1), px = 23, pic = "plank" })
	Ui.sticker(yeti.frame, "yeti_king.normal", UDim2.fromOffset(44, 26), UDim2.fromOffset(96, 96)).Rotation = -6
	local trail = Ui.button(b, L.t("admin_track"), UDim2.new(1, 0, 1, -72), UDim2.new(1 / 3, -8, 0, 66), C.leaf, function()
		me("track")
	end, { anchor = V2(1, 1), px = 23, pic = "plank" })
	Ui.sticker(trail.frame, "sign", UDim2.fromOffset(44, 26), UDim2.fromOffset(92, 92)).Rotation = -5
	local film = Ui.button(b, L.t("admin_film"), UDim2.new(0.5, 0, 1, -72), UDim2.new(1 / 3, -8, 0, 66), C.blue, function()
		if AdminPanel.film then
			AdminPanel.film()
		end
	end, { anchor = V2(0.5, 1), px = 23, pic = "plank" })
	Ui.sticker(film.frame, "egg_snow", UDim2.fromOffset(44, 26), UDim2.fromOffset(92, 92)).Rotation = -5
	field(b, UDim2.new(0, 2, 1, -58), UDim2.new(1, -206, 0, 54), message, L.t("admin_say_hint"), function(text: string)
		message = text
	end)
	Ui.button(b, L.t("admin_say"), UDim2.new(1, 0, 1, 2), UDim2.fromOffset(190, 62), C.orange, function()
		if me("say", string.sub(message, 1, (utf8.offset(message, 121) or #message + 1) - 1)) then
			message = ""
			Windows.rebuild()
		end
	end, { anchor = V2(1, 1), px = 27 })
end

-- shelf_: какая полка открыта, ban: сразу с вопросом о запрете входа.
function AdminPanel.open(player: Player?, shelf_: string?, ban: boolean?)
	target, kind, doubt, amount, whose = player, shelf_ or kind, if ban then "ban" else nil, "", nil
	Windows.close()
	Windows.open("admin")
end

-- Кого нажали: луч идёт только по персонажам, снег и дома ему не мешают.
local function hit(at: Vector2): Player?
	local chars: { Instance } = {}
	for _, player in Env.players() do
		table.insert(chars, player.Character :: Instance) -- нет персонажа: nil не вставится
	end
	local ray = Env.camera():ScreenPointToRay(at.X, at.Y)
	local params = RaycastParams.new()
	params.FilterType, params.FilterDescendantsInstances = Enum.RaycastFilterType.Include, chars
	local got = Workspace:Raycast(ray.Origin, ray.Direction * 500, params)
	for _, player in if got then Env.players() else {} do
		if player.Character and (got :: RaycastResult).Instance:IsDescendantOf(player.Character) then
			return player
		end
	end
	return nil
end

local function arm()
	Windows.add("admin", "yeti_king.normal", C.red, C.blue, function(b: Frame)
		if target and not table.find(Env.players(), target) then
			target = nil -- успел выйти
		end
		if target then
			person(b, target)
		else
			crowd(b)
		end
	end)
	local _, safe = Ui.screen("Admin", 2)
	local b = Ui.button(safe, "", UDim2.new(1, -362, 0, -2), UDim2.fromOffset(66, 70), C.red, function()
		AdminPanel.open()
	end, { anchor = V2(1, 0), pic = "octo" })
	b.frame.Name = "AdminButton"
	Ui.pic(b.frame, "shield", UDim2.new(0.5, 0, 0.5, -3), UDim2.fromOffset(42, 42), nil, V2(0.5, 0.5))
	b.frame.Visible = Hud.free()
	UserInputService.InputBegan:Connect(function(input: InputObject, busy: boolean)
		if not busy and Hud.free() and input.UserInputType == Enum.UserInputType.MouseButton1 then
			local player = hit(V2(input.Position.X, input.Position.Y))
			if player then
				AdminPanel.open(player)
			end
		end
	end)
	-- На телефоне палец ещё и крутит камеру: считается только короткое касание.
	UserInputService.TouchTap:Connect(function(points: { Vector2 }, busy: boolean)
		if not busy and Hud.free() then
			local player = hit(points[1])
			if player then
				AdminPanel.open(player)
			end
		end
	end)
	task.spawn(function()
		while true do
			b.frame.Visible = Hud.free()
			task.wait(0.2)
		end
	end)
end

function AdminPanel.init()
	-- Обработчик сообщений чата в игре один.
	if not Env.test then
		TextChatService.OnIncomingMessage = function(message: TextChatMessage): any
			local from = message.TextSource and Players:GetPlayerByUserId(message.TextSource.UserId)
			local tag = from and from:GetAttribute("Tag") :: string?
			local admin = from and from:GetAttribute("Admin") == true
			if admin or tag then
				local look = Instance.new("TextChatMessageProperties")
				look.PrefixText = (if admin then mark() else "") .. (if tag then `<font color="#{string.sub(tag, 1, 6)}"><b>[{plain(string.sub(tag, 7))}]</b></font> ` else "") .. message.PrefixText
				return look
			end
			return nil
		end
	end
	for _, player in Env.players() do
		meet(player, player == Env.player)
	end
	Players.PlayerAdded:Connect(function(player: Player)
		meet(player, true)
	end)
	if mine() then
		arm()
	else
		-- Сервер ставит метку почти сразу, но может и после постройки экрана.
		local link: RBXScriptConnection
		link = Env.player:GetAttributeChangedSignal("Admin"):Connect(function()
			if mine() then
				link:Disconnect()
				arm()
			end
		end)
	end
	Net.On("Announce", function(info: any)
		if info.kind == "say" then
			tell(info.name, info.text)
		elseif info.kind == "welcome" then
			Hud.prize(L.t("early_title"), info.id, L.t("early_gift"))
		elseif info.kind == "gift" then
			-- Что выдал админ.
			local pic, text = info.id, ""
			if info.what == "pet" then
				local parts = string.split(info.m, ":")
				local m = PetData.MUTATION[parts[1]]
				pic, text = `{info.id}.{parts[1]}`, (if parts[2] then L.name(PetData.TIER[parts[2]]) .. " " else "") .. (if m.id ~= "normal" then L.name(m) .. " " else "") .. L.name(PetData.pets[info.id])
			elseif info.what == "item" then
				text = L.item(info.id) .. (if info.n > 1 then ` ×{L.num(info.n)}` else "")
			elseif info.what == "sled" then
				text = L.name(Balance.sleds[info.id])
			elseif info.what == "coins" or info.what == "speed" or info.what == "rebirths" then
				pic, text = if info.what == "coins" then "coins" elseif info.what == "speed" then "mill_2" else "tuft", `{L.t(info.what)} +{L.num(info.n)}`
			else
				pic, text = "mill_4", L.t(if info.what == "tread" then "admin_tread" else "up_" .. info.id) .. ": " .. L.num(info.n)
			end
			Hud.prize(L.t("admin_gift"), pic, text)
		end
	end)
end

return AdminPanel
