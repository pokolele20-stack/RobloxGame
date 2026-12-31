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
local Hud = require(script.Parent.Hud)
local Windows = require(script.Parent.Windows)
local Intro = require(script.Parent.Intro)
local Sound = require(script.Parent.Sound)
local World = require(script.Parent.World)

local AdminPanel = { film = nil :: (() -> ())?, race = nil :: ((Player) -> ())? } -- задаёт Main
local C, V2 = Ui.C, Vector2.new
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

type Row = { id: string, pic: string?, icon: string?, color: Color3, name: string, ask: string, thing: string, sums: { number } }
-- Полки: что можно дать. sums: готовые числа, другое вписывают руками.
local function shelf(): { Row }
	local out: { Row } = {}
	local function put(id: string, color: Color3, name: string, ask: string, thing: string, sums: { number }, pic: string?, icon: string?)
		table.insert(out, { id = id, pic = pic, icon = icon, color = color, name = name, ask = ask, thing = thing, sums = sums })
	end
	if kind == "pets" then
		for i = #PetData.order, 1, -1 do
			local id = PetData.order[i]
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

local function chip(parent: Instance, text: string, x: number, y: number, w: number, on: boolean, act: () -> ())
	Ui.button(parent, text, UDim2.fromOffset(x, y), UDim2.fromOffset(w, 46), if on then C.yellow else C.slate, function()
		act()
		Windows.rebuild()
	end, { px = 21 })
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
		if player ~= Env.player then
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
	for i, name in { "pets", "items", "sleds", "stats", "tags" } do
		chip(b, L.t("admin_" .. name), 226 + (i - 1) * 131, 0, 125, kind == name, function()
			kind, picked, amount = name, "", ""
		end)
	end
	if kind == "tags" then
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
	local low = if kind == "pets" then 214 else 64
	local list = Ui.scroll(b, UDim2.fromOffset(224, 48), UDim2.new(1, -224, 1, -56 - low))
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
	if kind == "pets" then
		for i, m in PetData.MUTATION_ORDER do
			local text = if m == "normal" then L.t("admin_plain") else L.name(PetData.MUTATION[m])
			local dot = Ui.button(b, text, UDim2.new(0, 226 + (i - 1) * 164, 1, -112), UDim2.fromOffset(156, 46), if coat == m then C.yellow else C.slate, function()
				coat = m
				Windows.rebuild()
			end, { px = 21 })
			dot.frame.Name = "Coat"
		end
		for i, id in { "", table.unpack(PetData.TIER_ORDER) } do
			local text = if id == "" then L.t("no_tier") else L.name(PetData.TIER[id])
			Ui.button(b, text, UDim2.new(0, 226 + (i - 1) % 5 * 131, 1, -208 + (i - 1) // 5 * 48), UDim2.fromOffset(125, 44), if tier == id then C.yellow else C.slate, function()
				tier = id
				Windows.rebuild()
			end, { px = Ui.fitpx(text, 100, 20, true) }).frame.Name = "Tier"
		end
	end
	local x = 226
	if #now.sums > 0 then
		Ui.text(b, L.t(if now.ask == "pet" or now.ask == "tread" or now.ask == "up" then "admin_level" else "admin_count"), UDim2.new(0, x, 1, -56), UDim2.fromOffset(92, 48), 22, { align = LEFT })
		field(b, UDim2.new(0, x + 94, 1, -56), UDim2.fromOffset(120, 48), amount, "1", function(text: string)
			amount = text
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
		end
	end, { anchor = V2(1, 1), px = 32 })
	give.frame.Name = "Give"
end

-- Список игроков и то, что касается всего сервера.
local function crowd(b: Frame)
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

-- shelf_: какая полка открыта, sure: сразу с вопросом о запрете входа.
function AdminPanel.open(player: Player?, shelf_: string?, sure: boolean?)
	target, kind, doubt, amount = player, shelf_ or kind, if sure then "ban" else nil, ""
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
