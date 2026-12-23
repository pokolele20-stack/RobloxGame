--!strict
-- Окна на листе фанеры. Соседние окна одной стрелки указателя открываются вкладками.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")
local UserInputService = game:GetService("UserInputService")
local Shared = ReplicatedStorage:WaitForChild("Shared")
local Balance = require(Shared:WaitForChild("Balance"))
local PetData = require(Shared:WaitForChild("PetData"))
local Eggs = require(Shared:WaitForChild("Eggs"))
local Products = require(Shared:WaitForChild("Products"))
local Zones = require(Shared:WaitForChild("Zones"))
local Track = require(Shared:WaitForChild("Track"))
local Merchant = require(Shared:WaitForChild("Merchant"))
local Drill = require(Shared:WaitForChild("Drill"))
local Journey = require(Shared:WaitForChild("Journey"))
local QuestPool = require(Shared:WaitForChild("QuestPool"))
local Config = require(ReplicatedStorage:WaitForChild("LihFolkConfig")) :: any
local Net = require(ReplicatedStorage:WaitForChild("LihFolk"):WaitForChild("Net"))
local Env = require(script.Parent.Env)
local Ui = require(script.Parent.Ui)
local L = require(script.Parent.L10n)
local State = require(script.Parent.State)
local Hud = require(script.Parent.Hud)
local Hatch = require(script.Parent.Hatch)
local Sound = require(script.Parent.Sound)
local PetIcon = require(script.Parent.PetIcon)

local Windows = {}
local C, V2 = Ui.C, Vector2.new
local layer: Frame
local current: string? = nil
local frame: any = nil
local body: any = nil
local selected: string? = nil
local board = "Best"
local giftDone: { [number]: boolean } = {} -- взятые только что: ответ сервера ещё в пути
local function giftGot(i: number): boolean
	return giftDone[i] or table.find(State.data.gifts, i) ~= nil
end
local doomed: string? = nil -- кого переспросили, точно ли отпустить
local typed = "" -- недописанный код
local timers: { () -> () } = {}
local builders: { [string]: (Frame, any) -> () } = {}
local LEFT = Enum.TextXAlignment.Left
local RIGHT = Enum.TextXAlignment.Right
local ask = Hud.ask
local refresh: () -> ()

local MID = Vector2.new(0.5, 0)
-- Пояснение мелким шрифтом.
local function note(b: Instance, text: string, y: number, w: number?): TextLabel
	return Ui.text(b, text, UDim2.fromOffset(2, y), UDim2.new(1, -(w or 0), 0, 24), 19, { align = LEFT, color = Ui.DIM })
end

-- Карточка с цветом редкости: бледное поле и плотная полоса снизу.
local function rankCard(card: Instance, rarity: number)
	local strip = Ui.pic(card, "slot", UDim2.new(0, 0, 1, 0), UDim2.new(1, 0, 0, 32), Ui.RANK[rarity], Vector2.new(0, 1))
	strip.Name = "Strip"
end
local function pale(rarity: number): Color3
	return Ui.RANK[rarity]:Lerp(C.pale, 0.72)
end

---------------------------------------------------------------------------
-- Питомцы
---------------------------------------------------------------------------
function builders.pets(b: Frame, data: any)
	local uids: { string } = {}
	for uid: any in data.pets do
		table.insert(uids, uid)
	end
	local inTeam = {}
	for _, uid in data.team do
		inTeam[uid] = true
	end
	table.sort(uids, function(x: string, y: string): boolean
		if inTeam[x] ~= inTeam[y] then
			return inTeam[x] == true
		end
		local a, c = data.pets[x], data.pets[y]
		local pa, pc = PetData.power(a.s, a.m, a.x), PetData.power(c.s, c.m, c.x)
		return if pa == pc then x < y else pa > pc
	end)
	if not selected or not data.pets[selected] then
		selected = uids[1]
	end
	local list = Ui.scroll(b, UDim2.fromOffset(0, 52), UDim2.new(1, -296, 1, -52))
	list.Name = "List"
	Ui.grid(list, UDim2.fromOffset(132, 146), 10)
	Ui.text(b, L.t("in_harness", #data.team, data.slots), UDim2.fromOffset(2, 0), UDim2.fromOffset(240, 44), 25, { align = LEFT })
	Ui.button(b, L.t("fuse_all"), UDim2.new(1, -460, 0, 0), UDim2.fromOffset(168, 46), C.timber, function()
		local got = ask("Pets.FuseAll")
		if got then
			Hatch.show(got.best) -- сцена прячет все экраны: сообщение ждёт её конца
			Hud.toast(L.t("fused", got.count))
		end
	end, { anchor = V2(1, 0), px = 21 })
	Ui.button(b, L.t("best_team"), UDim2.new(1, -304, 0, 0), UDim2.fromOffset(148, 46), C.blue, function()
		ask("Team.Best")
	end, { anchor = V2(1, 0), px = 21 })
	-- Модели первых шестидесяти строятся сразу, остальные когда до них докрутят.
	local bare: { [GuiObject]: any } = {}
	table.insert(timers, function()
		for frame, pet in bare do
			local y = frame.AbsolutePosition.Y - list.AbsolutePosition.Y
			if y > -frame.AbsoluteSize.Y and y < list.AbsoluteSize.Y * 1.5 then
				bare[frame] = nil
				PetIcon.pet(frame, pet.s, pet.m, UDim2.fromScale(0.5, 0.41), UDim2.fromOffset(120, 120)).ZIndex = 0
			end
		end
	end)
	local window = (Workspace:GetAttribute("Window") :: number?) or 0
	for i, uid in uids do
		local pet = data.pets[uid]
		local rarity = PetData.pets[pet.s].rarity
		local card = Ui.button(list, "", UDim2.new(), UDim2.fromOffset(132, 146), if uid == selected then Ui.WHITE else pale(rarity), function()
			selected, doomed = uid, nil
			Windows.rebuild()
		end, { pic = "card", quiet = true })
		card.frame.LayoutOrder = i
		if i <= 60 then
			PetIcon.pet(card.frame, pet.s, pet.m, UDim2.fromScale(0.5, 0.41), UDim2.fromOffset(120, 120))
		else
			bare[card.frame] = pet
		end
		rankCard(card.frame, rarity)
		Ui.text(card.frame, L.num(PetData.power(pet.s, pet.m, pet.x)), UDim2.new(0, 12, 1, -32), UDim2.new(1, -24, 0, 31), 23, { align = LEFT, color = Ui.CREAM })
		Ui.text(card.frame, L.t("lv", PetData.level(pet.x)), UDim2.new(0, 12, 1, -32), UDim2.new(1, -24, 0, 31), 16, { align = RIGHT, color = Ui.CREAM })
		if inTeam[uid] then
			Ui.pic(card.frame, "check", UDim2.new(1, -8, 0, 8), UDim2.fromOffset(26, 26), C.red, V2(1, 0))
		end
		if pet.m ~= "normal" then
			Ui.text(card.frame, L.name(PetData.MUTATION[pet.m]), UDim2.fromOffset(12, 7), UDim2.fromOffset(90, 20), 16, { align = LEFT })
		end
		-- Отдохнул и готов тренироваться.
		if Drill.rested(pet, window) and not Drill.grown(pet) then
			Ui.pic(card.frame, "rush", UDim2.new(1, -9, 1, -36), UDim2.fromOffset(28, 28), C.green, V2(1, 1))
		end
	end
	-- Карточка выбранного.
	if not selected then
		return
	end
	local uid = selected :: string
	local pet = data.pets[uid]
	local rarity = PetData.pets[pet.s].rarity
	local side = Ui.panel(b, UDim2.new(1, 0, 0, 0), UDim2.new(0, 284, 1, 0), C.card, V2(1, 0))
	local level = PetData.level(pet.x)
	PetIcon.pet(side, pet.s, pet.m, UDim2.new(0.5, 0, 0, 60), UDim2.fromOffset(134, 134))
	Ui.text(side, L.name(PetData.pets[pet.s]), UDim2.fromOffset(8, 118), UDim2.new(1, -16, 0, 34), 28)
	Ui.tag(side, (if pet.m ~= "normal" then L.name(PetData.MUTATION[pet.m]) .. ", " else "") .. L.name(PetData.RARITY[rarity]), UDim2.new(0.5, 0, 0, 152), 17, Ui.RANK[rarity], MID)
	-- Взросление: уровень и сколько осталось до следующего.
	local from, to = PetData.levelXp(level), PetData.levelXp(level + 1)
	Ui.text(side, L.t("age", level), UDim2.fromOffset(22, 180), UDim2.fromOffset(120, 24), 20, { align = LEFT })
	Ui.text(side, L.t("pulls", L.num(PetData.power(pet.s, pet.m, pet.x))), UDim2.new(1, -22, 0, 180), UDim2.fromOffset(140, 24), 20, { anchor = V2(1, 0), align = RIGHT })
	local _, fill = Ui.bar(side, UDim2.new(0.5, 0, 0, 206), UDim2.new(1, -44, 0, 7), C.gold, MID)
	fill.Size = UDim2.fromScale(if level >= PetData.MAX_LEVEL then 1 else math.clamp((pet.x - from) / (to - from), 0.03, 1), 1)
	-- Тренировка: главная кнопка, под словом состояние зверя.
	local grown, rested = Drill.grown(pet), Drill.rested(pet, window)
	local go = Ui.button(side, L.t("train"), UDim2.new(0.5, 0, 0, 219), UDim2.new(1, -36, 0, 66), if rested and not grown then C.red else C.bark, function()
		if grown or not rested then
			Hud.toast(L.t(if grown then "drill_max" else "drill_tired"))
		elseif Hud.train_ then
			Hud.train_(uid)
		end
	end, { anchor = MID, px = 27 })
	go.label.Position, go.label.Size = UDim2.fromOffset(0, 4), UDim2.new(1, 0, 0, 32)
	local rest = Ui.text(go.label.Parent, L.t(if grown then "drill_adult" else "drill_rested"), UDim2.fromOffset(0, 33), UDim2.new(1, 0, 0, 22), 20, { color = Ui.CREAM })
	if not grown and not rested then
		table.insert(timers, function()
			rest.Text = L.t("drill_resting", L.time(((Workspace:GetAttribute("WindowEnds") :: number?) or 0) - Workspace:GetServerTimeNow()))
		end)
	end
	local on = inTeam[uid]
	local y = 290 -- четыре кнопки помещаются до низа карточки
	local function act(text: string, color: Color3, run: () -> ()): Ui.Button
		local made = Ui.button(side, text, UDim2.new(0.5, 0, 0, y), UDim2.new(1, -36, 0, 44), color, run, { anchor = MID, px = 21 })
		y += 47
		return made
	end
	act(L.t(if on then "unequip" else "equip"), if on then C.timber else C.blue, function()
		ask("Team.Toggle", uid)
	end)
	local treats = data.items.treat or 0
	if level < PetData.MAX_LEVEL and treats > 0 then
		act(L.t("feed", treats), C.green, function()
			if ask("Pets.Feed", uid) then
				Sound.play("feed")
			end
		end)
	end
	local same = 0
	for _, other in data.pets do
		if other.s == pet.s and other.m == pet.m then
			same += 1
		end
	end
	if pet.m ~= "rainbow" and same > 1 then
		act(if same >= 4 then L.t("fuse") else L.t("fuse_have", same), if same >= 4 then C.gold else C.bark, function()
			if same < 4 then
				Hud.toast(L.t("fuse_why"))
				return
			end
			local got = ask("Pets.Fuse", pet.s, pet.m)
			if got then
				selected = got.uid
				Hatch.show(got)
			end
		end)
	end
	if not on then
		local del: Ui.Button
		del = act(L.t(if doomed == uid then "sure" else "delete"), C.bark, function()
			if doomed ~= uid then
				doomed = uid
				del.label.Text = L.t("sure")
				return
			end
			selected = nil
			ask("Pets.Delete", { uid })
		end)
	end
end

---------------------------------------------------------------------------
-- Гнёзда
---------------------------------------------------------------------------
function builders.nests(b: Frame, data: any)
	local cols = 3
	local tall = data.nestSlots <= 3
	local h = if tall then 320 else 190
	for i = 1, data.nestSlots do
		local x, y = (i - 1) % cols, math.floor((i - 1) / cols)
		local card = Ui.panel(b, UDim2.new((x + 0.5) / cols, 0, 0, 44 + y * (h + 8)), UDim2.new(1 / cols, -12, 0, h), C.card, MID)
		local nest = data.nests[i]
		if nest then
			local size = if tall then 208 else 104
			local view = PetIcon.thing(card, nest.egg, UDim2.new(0.5, 0, 0, size * 0.54), UDim2.fromOffset(size, size))
			Ui.text(card, L.name(Eggs.eggs[nest.egg]), UDim2.fromOffset(20, size + 2), UDim2.new(1, -40, 0, 28), 23, { align = LEFT })
			local canPay = Env.player:GetAttribute("PaidRandomAllowed") ~= false and Hud.sold("SkipHatch")
			local time = Ui.text(card, "", UDim2.fromOffset(20, size + 2), UDim2.new(1, -40, 0, 28), 23, { align = RIGHT })
			local open = Ui.button(card, L.t("hatch"), UDim2.new(0.5, 0, 1, -14), UDim2.new(1, -36, 0, 52), C.red, function()
				local got = ask("Nest.Open", i)
				if got then
					Hatch.show(got)
				end
			end, { anchor = V2(0.5, 1), px = 26 })
			local skip = Ui.button(card, L.t("hatch_now"), UDim2.new(0.5, 0, 1, -14), UDim2.new(1, -36, 0, 48), C.green, function()
				if ask("Nest.Skip", i) then
					Hud.buy("SkipHatch")
				end
			end, { anchor = V2(0.5, 1), px = 21, align = LEFT })
			Hud.price("SkipHatch", skip.right)
			table.insert(timers, function()
				local left = nest.at - Workspace:GetServerTimeNow()
				local ready = left <= 0
				time.Text = if ready then "" else L.time(left)
				open.frame.Visible = ready
				skip.frame.Visible = not ready and canPay
				view.Rotation = if ready then math.sin(os.clock() * 14) * 7 else 0
			end)
		else
			local view = PetIcon.thing(card, "nest", UDim2.new(0.5, 0, 0, h * 0.36), UDim2.fromOffset(h * 0.62, h * 0.62))
			view.ImageTransparency = 0.35
			Ui.text(card, L.t("empty_nest"), UDim2.new(0, 24, 0.66, 0), UDim2.new(1, -48, 0.3, 0), 20, { wrap = true, color = Ui.DIM })
		end
	end
	local bag = 0
	for id, count in data.items do
		if Eggs.eggs[id] then
			bag += count
		end
	end
	Ui.text(b, L.t("in_bag", bag), UDim2.fromOffset(2, -2), UDim2.new(1, 0, 0, 30), 24, { align = LEFT })
	if tall and Hud.sold("Nests") then
		local more = Ui.button(b, L.name(Products.passes.Nests), UDim2.new(1, -6, 0, -8), UDim2.fromOffset(270, 42), C.green, function()
			Hud.buy("Nests")
		end, { anchor = V2(1, 0), px = 20, align = LEFT })
		Hud.price("Nests", more.right)
	end
	-- Шансы яйца видны до покупки. Рядом счётчик: когда редкий, эпический и легендарный выйдут наверняка.
	local first = data.nests[1]
	if first and tall then
		local parts = {}
		for _, row in Eggs.odds(Eggs.eggs[first.egg], data.luck) do
			table.insert(parts, `{L.name(PetData.pets[row.id])} {string.format("%.1f", row.chance)}%`)
		end
		Ui.text(b, `{L.name(Eggs.eggs[first.egg])}: ` .. table.concat(parts, ", "), UDim2.new(0, 2, 1, -118), UDim2.new(1, -4, 0, 62), 19, { wrap = true, align = LEFT, top = true })
	end
	local sure: { any } = {}
	for i = #Balance.PITY, 1, -1 do
		local p = Balance.PITY[i]
		table.insert(sure, L.name(PetData.RARITY[p.rarity]))
		table.insert(sure, math.max(1, p.every - (data.pity[i] or 0)))
	end
	Ui.text(b, L.t("pity", table.unpack(sure)) .. " " .. L.t("luck", L.num(data.luck)), UDim2.new(0, 2, 1, -50), UDim2.new(1, -4, 0, 44), 18, { wrap = true, align = LEFT, top = true, color = Ui.DIM })
end

---------------------------------------------------------------------------
-- Мастерская
---------------------------------------------------------------------------
local function row(parent: Instance, order: number, h: number, color: Color3?): ImageLabel
	local f = Ui.panel(parent, UDim2.new(), UDim2.new(1, -6, 0, h), color or C.card)
	f.LayoutOrder = order
	return f
end

-- Зелья из сумки: в мастерской и в магазине.
local function potionBag(list: Instance, data: any, order: number)
	local have = false
	local potions = Ui.box(list, UDim2.new(), UDim2.new(1, -4, 0, 100))
	potions.LayoutOrder = order + 1
	for i, id in { "potion_speed", "potion_coins", "potion_luck" } do
		local count = data.items[id] or 0
		have = have or count > 0
		local card = Ui.panel(potions, UDim2.new((i - 1) / 3, (i - 1) * 3, 0, 0), UDim2.new(1 / 3, -6, 0, 92), C.card)
		PetIcon.item(card, id, UDim2.new(0, 48, 0.5, 0), 82)
		Ui.text(card, L.t(id), UDim2.fromOffset(94, 12), UDim2.new(1, -100, 0, 26), 19, { align = LEFT })
		Ui.text(card, L.t("have", count), UDim2.fromOffset(94, 48), UDim2.fromOffset(90, 26), 18, { align = LEFT, color = Ui.DIM })
		if count > 0 then
			Ui.button(card, L.t("use"), UDim2.new(1, -12, 1, -10), UDim2.fromOffset(92, 38), C.red, function()
				if ask("Potion.Use", id) then
					Sound.play("buy")
				end
			end, { anchor = V2(1, 1), px = 19 })
		end
	end
	local bag = Ui.text(list, L.t("your_bag"), UDim2.new(), UDim2.new(1, -12, 0, 36), 27, { align = LEFT })
	bag.LayoutOrder = order
	bag.Visible, potions.Visible = have, have
end

function builders.upgrades(b: Frame, data: any)
	local list = Ui.scroll(b, UDim2.new(), UDim2.fromScale(1, 1))
	list.Name = "List"
	Ui.list(list, 10)
	local tread = Balance.treadmills[data.tread]
	local nextTread = Balance.treadmills[data.tread + 1]
	local t = row(list, 0, 150)
	PetIcon.thing(t, `mill_{math.ceil(data.tread / 2)}`, UDim2.new(0, 86, 0.5, 0), UDim2.fromOffset(150, 150))
	Ui.text(t, L.t("treadmill", data.tread), UDim2.fromOffset(176, 34), UDim2.fromOffset(430, 40), 32, { align = LEFT })
	Ui.text(t, L.t("treadmill_info", L.num(tread.mult)) .. (if nextTread then " " .. L.t("treadmill_next", L.num(nextTread.mult)) else ""), UDim2.fromOffset(176, 74), UDim2.fromOffset(430, 30), 21, { align = LEFT, color = Ui.DIM })
	if nextTread then
		Ui.button(t, L.num(nextTread.cost), UDim2.new(1, -24, 0.5, 0), UDim2.fromOffset(200, 68), if data.coins >= nextTread.cost then C.red else C.bark, function()
			if ask("Tread.Buy") then
				Sound.play("buy")
			end
		end, { anchor = V2(1, 0.5), px = 28, coin = true })
	else
		Ui.text(t, L.t("max"), UDim2.new(1, -24, 0.5, 0), UDim2.fromOffset(200, 40), 24, { anchor = V2(1, 0.5), color = Ui.DIM })
	end
	for i, id in Balance.UPGRADE_ORDER do
		local level, max = data.up[id] or 0, Balance.upgrades[id].max
		local f = row(list, i, 100)
		Ui.text(f, L.t("up_" .. id), UDim2.fromOffset(26, 16), UDim2.fromOffset(330, 34), 28, { align = LEFT })
		Ui.text(f, L.t("up_" .. id .. "_d"), UDim2.fromOffset(26, 48), UDim2.fromOffset(480, 28), 20, { align = LEFT, color = Ui.DIM })
		-- Ступени засечками: видно, сколько пройдено и сколько впереди.
		for k = 1, max do
			Ui.new("Frame", { BackgroundColor3 = if k <= level then C.red else C.track, Position = UDim2.new(0, 26 + (k - 1) * math.min(16, 460 / max), 1, -18), Size = UDim2.fromOffset(math.min(12, 460 / max - 2), 7), BorderSizePixel = 0 }, f)
		end
		if level < max then
			local cost = Balance.upgradeCost(id, level)
			Ui.button(f, L.num(cost), UDim2.new(1, -24, 0.5, 0), UDim2.fromOffset(200, 62), if data.coins >= cost then C.red else C.bark, function()
				if ask("Up.Buy", id) then
					Sound.play("buy")
				end
			end, { anchor = V2(1, 0.5), px = 26, coin = true })
		else
			Ui.text(f, L.t("max"), UDim2.new(1, -24, 0.5, 0), UDim2.fromOffset(200, 40), 24, { anchor = V2(1, 0.5), color = Ui.DIM })
		end
	end
	potionBag(list, data, #Balance.UPGRADE_ORDER + 1)
end

---------------------------------------------------------------------------
-- Магазин
---------------------------------------------------------------------------
-- Чем показан товар: вещью из игры.
local LOOK = {
	SpeedX2 = "mill_3", CoinsX2 = "coins", PackLeader = "sled_husky", Vip = "flag_gold", Nests = "nest", Magnet = "potion_coins", Drakkar = "sled_drakkar", Lucky = "potion_luck",
	TrackReroll = "sign", TrainHour = "mill_1", CoinsS = "coins", CoinsM = "chest", CoinsL = "sled_sun", Potions = "potion_speed", YetiEvent = "egg_yeti",
}
function builders.shop(b: Frame, data: any)
	local list = Ui.scroll(b, UDim2.new(), UDim2.fromScale(1, 1))
	list.Name = "List"
	Ui.list(list, 8)
	local allowed = Env.player:GetAttribute("PaidRandomAllowed") ~= false
	local function buy(card: Instance, item: any, passes: boolean, size: UDim2): Ui.Button
		local owned = if passes then Env.player:GetAttribute("Pass_" .. item.key) == true else (item.def.limit ~= nil and (data.purchases[item.key] or 0) >= item.def.limit)
		local made = Ui.button(card, "", UDim2.new(1, -14, 1, -12), size, if owned or item.def.id == 0 then C.bark else C.green, function()
			if not owned then
				Hud.buy(item.key)
			end
		end, { anchor = V2(1, 1), px = 21 })
		if owned then
			made.label.Text = L.t("owned")
		else
			Hud.price(item.key, made.label)
		end
		return made
	end
	local function section(title: string, rows: { any }, order: number, passes: boolean)
		if #rows == 0 then
			return
		end
		local head = Ui.text(list, title, UDim2.new(), UDim2.new(1, -12, 0, 36), 27, { align = LEFT })
		head.LayoutOrder = order
		local box = Ui.box(list, UDim2.new(), UDim2.new(1, -4, 0, math.ceil(#rows / 2) * 136))
		box.LayoutOrder = order + 1
		for i, item in rows do
			local x, y = (i - 1) % 2, math.floor((i - 1) / 2)
			local card = Ui.panel(box, UDim2.new(x * 0.5, x * 5, 0, y * 136), UDim2.new(0.5, -5, 0, 126), C.card)
			PetIcon.item(card, LOOK[item.key], UDim2.new(0, 64, 0.5, 0), if LOOK[item.key] == "coins" then 76 else 112)
			Ui.text(card, L.name(item.def), UDim2.fromOffset(128, 12), UDim2.new(1, -140, 0, 28), 24, { align = LEFT })
			Ui.text(card, if L.ru then item.def.dru else item.def.den, UDim2.fromOffset(128, 40), UDim2.new(1, -144, 0, 42), 17, { align = LEFT, wrap = true, top = true, color = Ui.DIM })
			buy(card, item, passes, UDim2.fromOffset(132, 40))
		end
	end
	-- Два набора со зверем: крупно и сверху.
	local packs = Ui.box(list, UDim2.new(), UDim2.new(1, -4, 0, 190))
	packs.LayoutOrder = 0
	packs.Visible = false
	for i, pack in { { "StarterPack", "storm_wolf" }, { "PhoenixPack", "phoenix" } } do
		if not Hud.sold(pack[1]) then
			continue
		end
		packs.Visible = true
		local def = Products.products[pack[1]]
		local card = Ui.panel(packs, UDim2.new((i - 1) * 0.5, (i - 1) * 5, 0, 0), UDim2.new(0.5, -5, 0, 182), pale(PetData.pets[pack[2]].rarity))
		PetIcon.pet(card, pack[2], "normal", UDim2.new(0, 100, 0.5, 0), UDim2.fromOffset(174, 174))
		Ui.text(card, L.name(def), UDim2.fromOffset(204, 18), UDim2.new(1, -216, 0, 34), 30, { align = LEFT })
		Ui.text(card, if L.ru then def.dru else def.den, UDim2.fromOffset(204, 54), UDim2.new(1, -222, 0, 70), 18, { align = LEFT, wrap = true, top = true, color = Ui.DIM })
		buy(card, { key = pack[1], def = def }, false, UDim2.fromOffset(150, 46))
	end
	local function collect(source: any): { any }
		local rows: { any } = {}
		for key, def in source do
			if LOOK[key] and Hud.sold(key) and not def.hidden and (allowed or not (def.paidModifier or def.paidRandom)) then
				table.insert(rows, { key = key, def = def })
			end
		end
		table.sort(rows, function(x: any, y: any): boolean
			return x.def.order < y.def.order
		end)
		return rows
	end
	section(L.t("passes"), collect(Products.passes), 1, true)
	section(L.t("boosts"), collect(Products.products), 3, false)
	potionBag(list, data, 5)
end

---------------------------------------------------------------------------
-- Дела, посылки, календарь
---------------------------------------------------------------------------
function builders.quests(b: Frame, data: any)
	for i, q in data.quests do
		local def = QuestPool.byId[q.id]
		local f = Ui.panel(b, UDim2.new(0, 0, 0, (i - 1) * 142), UDim2.new(1, 0, 0, 132), C.card)
		PetIcon.item(f, def.reward.item, UDim2.new(0, 78, 0.5, 0), 118)
		if def.reward.count > 1 then
			Ui.tag(f, "×" .. def.reward.count, UDim2.fromOffset(98, 88), 20, C.timber)
		end
		Ui.text(f, L.name(def), UDim2.fromOffset(164, 24), UDim2.new(1, -390, 0, 40), 27, { align = LEFT })
		local _, fill = Ui.bar(f, UDim2.fromOffset(164, 80), UDim2.new(1, -500, 0, 9), C.red)
		fill.Size = UDim2.fromScale(math.clamp(q.have / q.goal, 0.02, 1), 1)
		Ui.text(f, L.t("of", L.num(q.have), L.num(q.goal)), UDim2.new(1, -320, 0, 70), UDim2.fromOffset(130, 28), 20, { align = LEFT, color = Ui.DIM })
		if q.claimed then
			Ui.pic(f, "check", UDim2.new(1, -90, 0.5, 0), UDim2.fromOffset(46, 46), C.green, V2(0.5, 0.5))
		elseif q.have >= q.goal then
			Ui.button(f, L.t("claim"), UDim2.new(1, -22, 0.5, 0), UDim2.fromOffset(170, 66), C.red, function()
				if ask("Quest.Claim", i) then
					Sound.play("win")
				end
			end, { anchor = V2(1, 0.5), px = 26 })
		end
	end
	local left = note(b, "", 434)
	table.insert(timers, function()
		left.Text = L.t("quests_new", L.time(86400 - Workspace:GetServerTimeNow() % 86400))
	end)
end

function builders.gifts(b: Frame, _data: any)
	note(b, L.t("gifts_info"), -4)
	for i, gift in Balance.gifts do
		local x, y = (i - 1) % 4, math.floor((i - 1) / 4)
		local f = Ui.panel(b, UDim2.new(x / 4, 4, 0, y * 228 + 28), UDim2.new(1 / 4, -8, 0, 220), C.card)
		local id = if gift.kind == "egg" then "egg_snow" else gift.kind
		if gift.kind == "egg" then
			local best = (Env.player:GetAttribute("Best") :: number?) or 0
			id = Eggs.forZone(Zones.indexAt(best))
		end
		PetIcon.item(f, id, UDim2.new(0.5, 0, 0, 76), if id == "coins" then 88 else 128)
		Ui.text(f, L.item(id), UDim2.fromOffset(8, 136), UDim2.new(1, -16, 0, 26), 20)
		local get = Ui.button(f, "", UDim2.new(0.5, 0, 1, -10), UDim2.new(1, -28, 0, 46), C.bark, function()
			if not giftGot(i) and ask("Gift.Claim", i) then
				giftDone[i] = true
				Sound.play("win")
			end
		end, { anchor = V2(0.5, 1), px = 22 })
		table.insert(timers, function()
			local since = Workspace:GetServerTimeNow() - ((Env.player:GetAttribute("Joined") :: number?) or Workspace:GetServerTimeNow())
			local ready = since >= gift.at and not giftGot(i)
			get.label.Text = if giftGot(i) then L.t("claimed") elseif ready then L.t("claim") else L.time(gift.at - since)
			get.set(if ready then C.red else C.bark)
		end)
	end
end

-- Есть ли готовая посылка: для отметки на указателе.
function Windows.giftReady(): boolean
	local joined = Env.player:GetAttribute("Joined") :: number?
	if not joined or not State.data then
		return false
	end
	for i, gift in Balance.gifts do
		if not giftGot(i) and Workspace:GetServerTimeNow() - joined >= gift.at then
			return true
		end
	end
	return false
end

local dailyStatus: any = nil
function Windows.loadDaily()
	local r = Net.Request("Daily.Status")
	if r.ok then
		dailyStatus = r.data
		Hud.dot("daily", dailyStatus.canClaim == true)
	end
end

function builders.daily(b: Frame, _data: any)
	if not dailyStatus then
		return
	end
	local track = Config.Daily.track
	local can = dailyStatus.canClaim == true
	local today = dailyStatus.rewardIndex
	-- Отрывной календарь: сегодняшний листок белый, забранные зачёркнуты.
	for i, reward in track do
		local wide = i == 7
		local x, y = (i - 1) % 3, math.floor((i - 1) / 3)
		local pos = if wide then UDim2.new(0.75, 4, 0, 0) else UDim2.new(x / 4, 4, 0, y * 206)
		local size = if wide then UDim2.new(0.25, -8, 0, 404) else UDim2.new(1 / 4, -8, 0, 198)
		local got = i < today or (i == today and not can)
		local f = Ui.panel(b, pos, size, if i == today and can then Ui.WHITE else C.card)
		Ui.text(f, L.t("day", i), UDim2.fromOffset(16, 8), UDim2.new(1, -32, 0, 28), 22, { align = LEFT, color = if i == today and can then C.red else Ui.DIM })
		local rows = if reward.rewards then reward.rewards else { reward }
		for k, r in rows do
			local cy = if wide then 104 + (k - 1) * 158 else 96
			PetIcon.item(f, r.item, UDim2.new(0.5, 0, 0, cy), 112)
			Ui.text(f, L.item(r.item) .. (if r.count > 1 then " ×" .. r.count else ""), UDim2.fromOffset(4, cy + 60), UDim2.new(1, -8, 0, 28), 19)
		end
		if got then
			Ui.pic(f, "cross", UDim2.new(0.5, 0, 0.5, 0), UDim2.fromOffset(96, 96), C.red, V2(0.5, 0.5)).ImageTransparency = 0.25
		end
	end
	if can then
		Ui.button(b, L.t("claim"), UDim2.new(0.5, 0, 1, 2), UDim2.fromOffset(300, 66), C.red, function()
			if ask("Daily.Claim") then
				Sound.play("win")
				Windows.loadDaily()
				refresh()
			end
		end, { anchor = V2(0.5, 1), px = 28 })
	else
		note(b, L.t("tomorrow"), 420)
	end
end

---------------------------------------------------------------------------
-- Сани, торговец, следы
---------------------------------------------------------------------------
function builders.garage(b: Frame, data: any)
	local best = Balance.bestSled(data.sleds)
	note(b, L.t("garage_best"), -4)
	local list = Ui.scroll(b, UDim2.fromOffset(0, 26), UDim2.new(1, 0, 1, -26))
	list.Name = "List"
	Ui.grid(list, UDim2.fromOffset(282, 308), 10)
	local reached = Zones.indexAt(data.best)
	for i, sled in Balance.sledList do
		local has = data.sleds[sled.id] == true or (sled.pass ~= nil and Env.player:GetAttribute("Pass_" .. sled.pass) == true)
		if sled.pass and not has and not Hud.sold(sled.pass) then
			continue
		end
		local worn = data.sled == sled.id
		local near = sled.zone <= reached
		local card = Ui.panel(list, UDim2.new(), UDim2.new(), if worn then Ui.WHITE else C.card)
		card.LayoutOrder = i
		PetIcon.thing(card, sled.id, UDim2.new(0.5, 0, 0, 96), UDim2.fromOffset(250, 190))
		Ui.text(card, L.name(sled), UDim2.fromOffset(18, 184), UDim2.new(1, -36, 0, 30), 25, { align = LEFT })
		local stats = {}
		if sled.tier == 0 then
			table.insert(stats, L.t("s_look"))
		else
			for _, line in { { "s_speed", sled.speed * 100 }, { "s_shields", sled.shields }, { "s_basket", sled.basket }, { "s_coins", sled.coins * 100 } } do
				if (line[2] :: number) > 0 then
					table.insert(stats, L.count(line[1] :: string, math.round(line[2] :: number)))
				end
			end
		end
		Ui.text(card, table.concat(stats, ", "), UDim2.fromOffset(18, 212), UDim2.new(1, -36, 0, 40), 17, { wrap = true, align = LEFT, top = true, color = Ui.DIM })
		if sled == best then
			Ui.tag(card, L.t("strongest"), UDim2.new(1, -12, 0, 12), 16, C.gold, V2(1, 0))
		end
		local text, color, act = "", C.bark, nil :: (() -> ())?
		local coin = false
		if worn then
			text = L.t("worn")
		elseif has then
			text, color = L.t("wear"), C.blue
			act = function()
				ask("Sled.Wear", sled.id)
			end
		elseif sled.pass then
			color = C.green
			act = function()
				Hud.buy(sled.pass :: string)
			end
		elseif sled.album then
			text = L.t("s_album")
		elseif not near then
			text = L.t("garage_zone", L.t("z_" .. Zones.list[sled.zone].id))
		else
			local fur = data.items.tuft or 0
			local can = if sled.cost then data.coins >= sled.cost else fur >= (sled.tufts :: number)
			coin = sled.cost ~= nil
			text = if sled.cost then L.num(sled.cost) else L.t("s_tufts", fur, sled.tufts)
			color = if can then C.red else C.bark
			act = function()
				if not can and sled.tufts then
					Hud.toast(L.t("s_tufts", fur, sled.tufts))
				elseif ask("Sled.Buy", sled.id) then
					Sound.play("win")
					Hud.prize(L.t("sled_new"), sled.id, L.name(sled))
				end
			end
		end
		if act then
			local buy = Ui.button(card, text, UDim2.new(0.5, 0, 1, -10), UDim2.new(1, -28, 0, 46), color, act, { anchor = V2(0.5, 1), px = 22, coin = coin })
			if sled.pass and not has then
				Hud.price(sled.pass, buy.label)
			end
		else
			Ui.text(card, text, UDim2.new(0, 18, 1, -50), UDim2.new(1, -36, 0, 36), 19, { align = LEFT })
		end
	end
end

-- Сколько осталось до новой трассы: строка внизу окна.
local function untilNext(b: Frame)
	local label = Ui.text(b, "", UDim2.new(0, 2, 1, -36), UDim2.new(1, -300, 0, 30), 22, { align = LEFT })
	table.insert(timers, function()
		label.Text = L.t("tracks_new", L.time(((Workspace:GetAttribute("WindowEnds") :: number?) or 0) - Workspace:GetServerTimeNow()))
	end)
end

function builders.trade(b: Frame, data: any)
	note(b, L.t("trade_info"), -4)
	for i, good in Merchant.goods((Workspace:GetAttribute("Window") :: number?) or 0) do
		local id, cost = Merchant.offer(good, data.best)
		local left = good.stock - ((data.sold[i] :: number?) or 0)
		local card = Ui.panel(b, UDim2.new((i - 1) / 5, 4, 0, 32), UDim2.new(1 / 5, -8, 0, 380), C.card)
		PetIcon.item(card, id, UDim2.new(0.5, 0, 0, 104), 168)
		Ui.text(card, L.item(id), UDim2.fromOffset(12, 204), UDim2.new(1, -24, 0, 58), 23, { wrap = true })
		Ui.text(card, if left > 0 then L.t("left", left) else L.t("sold_out"), UDim2.fromOffset(6, 266), UDim2.new(1, -12, 0, 26), 19, { color = Ui.DIM })
		if left > 0 then
			Ui.button(card, L.num(cost), UDim2.new(0.5, 0, 1, -14), UDim2.new(1, -26, 0, 58), if data.coins >= cost then C.red else C.bark, function()
				local got = ask("Trade.Buy", i)
				if got then
					Sound.play("buy")
					Hud.toast("+1 " .. L.item(got.item))
				end
			end, { anchor = V2(0.5, 1), px = 24, coin = true })
		end
	end
	untilNext(b)
end

function builders.tracks(b: Frame, data: any)
	note(b, L.t("tracks_info"), -4)
	for i, w in Track.wildOf((Workspace:GetAttribute("TrackSeed") :: number?) or 1) do
		local x, y = (i - 1) % 4, math.floor((i - 1) / 4)
		local zone = Zones.list[i]
		local pet = PetData.pets[w.pet]
		local card = Ui.panel(b, UDim2.new(x / 4, 4, 0, 28 + y * 212), UDim2.new(1 / 4, -8, 0, 204), if pet then pale(pet.rarity) else C.card)
		Ui.text(card, L.t("z_" .. zone.id), UDim2.fromOffset(14, 6), UDim2.new(1, -28, 0, 24), 18, { align = LEFT, color = Ui.DIM })
		if pet then
			local known = Hud.knows(data, w.pet)
			PetIcon.pet(card, w.pet, "normal", UDim2.new(0.5, 0, 0, 86), UDim2.fromOffset(118, 118), not known)
			Ui.text(card, if known then L.name(pet) else L.t("some_" .. pet.rarity), UDim2.fromOffset(8, 146), UDim2.new(1, -16, 0, 26), 21)
			rankCard(card, pet.rarity)
			Ui.text(card, L.t("far", L.far(w.d)), UDim2.new(0, 14, 1, -32), UDim2.new(1, -28, 0, 31), 19, { color = Ui.CREAM })
			if table.find(data.wild, i) then
				Ui.pic(card, "check", UDim2.new(1, -12, 0, 12), UDim2.fromOffset(38, 38), C.red, V2(1, 0))
			end
		else
			Ui.text(card, L.t("tracks_none"), UDim2.fromOffset(14, 60), UDim2.new(1, -28, 0, 80), 21, { wrap = true, color = Ui.DIM })
		end
	end
	untilNext(b)
	if Hud.sold("TrackReroll") then
		local again = Ui.button(b, L.name(Products.products.TrackReroll), UDim2.new(1, -4, 1, 4), UDim2.fromOffset(280, 46), C.green, function()
			Hud.buy("TrackReroll")
		end, { anchor = V2(1, 1), px = 21, align = LEFT })
		Hud.price("TrackReroll", again.right)
	end
end

---------------------------------------------------------------------------
-- Дневник, лучшие, начать заново, настройки
---------------------------------------------------------------------------
function builders.index(b: Frame, data: any)
	local have = 0
	for _ in data.index do
		have += 1
	end
	note(b, L.t("index_bonus", have * 2), -4)
	-- Призы за число видов: на полосе стоят сами награды.
	local total = #PetData.order
	local bar, fill = Ui.bar(b, UDim2.fromOffset(110, 62), UDim2.new(1, -170, 0, 9), C.gold)
	fill.Size = UDim2.fromScale(math.clamp(data.species / total, 0.01, 1), 1)
	Ui.text(b, L.t("of", data.species, total), UDim2.fromOffset(2, 44), UDim2.fromOffset(104, 44), 25, { align = LEFT })
	for _, prize in Journey.album do
		local at = UDim2.new(prize.at / total, 0, 0.5, 0)
		PetIcon.item(bar, prize.item, at - UDim2.fromOffset(0, 8), 58)
		if data.species >= prize.at then
			Ui.pic(bar, "check", at + UDim2.fromOffset(18, -20), UDim2.fromOffset(22, 22), C.red, V2(0.5, 0.5))
		else
			Ui.text(bar, tostring(prize.at), at + UDim2.fromOffset(0, 30), UDim2.fromOffset(60, 20), 17, { anchor = V2(0.5, 0.5), color = Ui.DIM })
		end
	end
	local list = Ui.scroll(b, UDim2.fromOffset(0, 112), UDim2.new(1, 0, 1, -112))
	list.Name = "List"
	Ui.grid(list, UDim2.fromOffset(136, 170), 10)
	for i, id in PetData.order do
		local pet = PetData.pets[id]
		local known = Hud.knows(data, id)
		local card = Ui.panel(list, UDim2.new(), UDim2.new(), if known then pale(pet.rarity) else C.card)
		card.LayoutOrder = i
		PetIcon.pet(card, id, "normal", UDim2.new(0.5, 0, 0, 58), UDim2.fromOffset(108, 108), not known)
		Ui.text(card, if known then L.name(pet) else "?", UDim2.new(0, 6, 1, -57), UDim2.new(1, -12, 0, 24), 16)
		local strip = Ui.pic(card, "slot", UDim2.new(0, 0, 1, 0), UDim2.new(1, 0, 0, 32), if known then Ui.RANK[pet.rarity] else C.bark, V2(0, 1))
		-- Четыре засечки: обычный, ледяной, золотой, радужный.
		for k, m in PetData.MUTATION_ORDER do
			local got = data.index[`{id}:{m}`] ~= nil
			Ui.pic(strip, "slot", UDim2.new(0.5, (k - 2.5) * 24, 0.5, 0), UDim2.fromOffset(17, 17), if got then Color3.fromHex(PetData.MUTATION[m].color) else Ui.INK:Lerp(C.bark, 0.35), V2(0.5, 0.5))
		end
	end
end

local boards: { [string]: any } = {}
-- Таблицы листают быстрее, чем сервер разрешает спрашивать: спросить ещё раз, пока игрок на неё смотрит.
local function loadBoard(key: string)
	while current == "top" and board == key do
		local r = Net.Request("Leaderboard.Get", key)
		if r.ok then
			boards[key] = r.data
			refresh()
			return
		end
		task.wait(1)
	end
end
function builders.top(b: Frame, _data: any)
	for i, key in { "Best", "Week", "Rebirths" } do
		Ui.button(b, L.t(({ "top_best", "week", "rebirths" })[i]), UDim2.fromOffset((i - 1) * 196, -4), UDim2.fromOffset(188, 46), if board == key then C.red else C.timber, function()
			board = key
			Windows.rebuild()
			loadBoard(key)
		end, { px = 21 })
	end
	local list = Ui.scroll(b, UDim2.fromOffset(0, 52), UDim2.new(1, 0, 1, -52))
	list.Name = "List"
	Ui.list(list, 6)
	local rows = boards[board] or {}
	if #rows == 0 then
		Ui.text(list, L.t(if boards[board] then "top_empty" else "busy"), UDim2.new(), UDim2.new(1, 0, 0, 60), 22, { color = Ui.DIM })
	end
	for i, entry in rows do
		local f = row(list, i, 50, if i == 1 then Ui.WHITE else nil)
		Ui.text(f, tostring(entry.rank), UDim2.fromOffset(18, 0), UDim2.fromOffset(60, 50), 26, { align = LEFT, color = if i <= 3 then C.red else Ui.DIM })
		Ui.text(f, entry.displayName, UDim2.fromOffset(84, 0), UDim2.new(1, -300, 1, 0), 24, { align = LEFT })
		Ui.text(f, if board == "Rebirths" then L.num(entry.value) else L.t("far", L.far(entry.value)), UDim2.new(1, -240, 0, 0), UDim2.new(0, 220, 1, 0), 24, { align = RIGHT })
	end
end

function builders.rebirth(b: Frame, data: any)
	local need = Balance.rebirthNeed(data.rebirths)
	Ui.text(b, "×" .. L.num(Balance.rebirthMult(data.rebirths + 1)), UDim2.fromOffset(0, 0), UDim2.fromOffset(280, 120), 112, { align = LEFT, color = C.red })
	Ui.text(b, L.t("rebirth_gain", L.num(Balance.rebirthMult(data.rebirths))), UDim2.fromOffset(300, 16), UDim2.new(1, -310, 0, 60), 27, { align = LEFT, wrap = true })
	if Balance.teamSlots(data.rebirths + 1, false) > Balance.teamSlots(data.rebirths, false) then
		Ui.text(b, L.t("rebirth_slot"), UDim2.fromOffset(300, 80), UDim2.new(1, -310, 0, 30), 24, { align = LEFT, color = Ui.DIM })
	end
	for i, key in { "rebirth_keep", "rebirth_lose" } do
		local card = Ui.panel(b, UDim2.new((i - 1) * 0.5, (i - 1) * 6, 0, 142), UDim2.new(0.5, -6, 0, 150), C.card)
		Ui.text(card, L.t(key), UDim2.fromOffset(24, 16), UDim2.new(1, -48, 0, 34), 28, { align = LEFT })
		Ui.text(card, L.t(key .. "_d"), UDim2.fromOffset(24, 54), UDim2.new(1, -48, 0, 80), 21, { wrap = true, align = LEFT, top = true, color = Ui.DIM })
	end
	local _, fill = Ui.bar(b, UDim2.fromOffset(2, 350), UDim2.new(1, -4, 0, 10), C.gold)
	local have = Ui.text(b, "", UDim2.fromOffset(2, 316), UDim2.new(1, -4, 0, 30), 22, { align = LEFT })
	-- Скорость растёт, пока окно открыто.
	local function speed(): number
		return (Env.player:GetAttribute("Speed") :: number?) or data.speed
	end
	local again = Ui.button(b, L.t("rebirth_do"), UDim2.new(1, -4, 1, 0), UDim2.fromOffset(320, 76), C.bark, function()
		if speed() < need then
			Hud.toast(L.t("rebirth_need", L.num(need)))
			return
		end
		if ask("Rebirth") then
			Windows.close()
			Hud.flash("FFFFFF")
			Hud.pop(L.t("rebirth_done"))
			Sound.play("win")
		end
	end, { anchor = V2(1, 1), px = 32 })
	table.insert(timers, function()
		local now = speed()
		fill.Size = UDim2.fromScale(math.clamp(now / need, 0.01, 1), 1)
		have.Text = L.t("rebirth_have", L.num(now), L.num(need))
		again.set(if now >= need then C.red else C.bark)
	end)
end

function builders.settings(b: Frame, data: any)
	local function line(i: number, text: string, value: string, on: boolean, act: () -> ())
		local f = Ui.panel(b, UDim2.new(0, 0, 0, (i - 1) * 92), UDim2.new(1, 0, 0, 82), C.card)
		Ui.text(f, text, UDim2.fromOffset(28, 0), UDim2.new(0.5, 0, 1, 0), 28, { align = LEFT })
		Ui.button(f, value, UDim2.new(1, -20, 0.5, 0), UDim2.fromOffset(180, 54), if on then C.blue else C.bark, act, { anchor = V2(1, 0.5), px = 24 })
	end
	for i, key in { "music", "sound" } do
		local off = data.settings[key] == true
		line(i, L.t(key), L.t(if off then "off" else "on"), not off, function()
			ask("Setting", key, not off)
		end)
	end
	-- Экран построен на одном языке, другой включается при следующем входе.
	local ru = data.settings.ru == true
	line(3, "Language", if ru then "Русский" else "English", true, function()
		if ask("Setting", "ru", not ru) then
			Hud.toast(if ru then "English from the next time you join" else "Русский включится при следующем входе")
		end
	end)
	local f = Ui.panel(b, UDim2.new(0, 0, 0, 276), UDim2.new(1, 0, 0, 82), C.card)
	Ui.text(f, L.t("codes"), UDim2.fromOffset(28, 0), UDim2.fromOffset(160, 82), 28, { align = LEFT })
	local slot = Ui.pic(f, "slot", UDim2.new(0, 200, 0.5, 0), UDim2.new(1, -420, 0, 52), Ui.WHITE, V2(0, 0.5))
	local box = Ui.new("TextBox", {
		BackgroundTransparency = 1, Position = UDim2.fromOffset(18, 0), Size = UDim2.new(1, -36, 1, 0), Text = typed, PlaceholderText = L.t("code_hint"), TextSize = 23, PlaceholderColor3 = Ui.DIM,
		FontFace = Ui.font(), TextColor3 = Ui.INK, ClearTextOnFocus = false, TextXAlignment = LEFT,
	}, slot)
	box:GetPropertyChangedSignal("Text"):Connect(function()
		typed = box.Text
	end)
	Ui.button(f, L.t("redeem"), UDim2.new(1, -20, 0.5, 0), UDim2.fromOffset(180, 54), C.red, function()
		if ask("Codes.Redeem", box.Text) then
			Hud.toast(L.t("code_ok"))
			box.Text = ""
			Sound.play("win")
		end
	end, { anchor = V2(1, 0.5), px = 24 })
end

---------------------------------------------------------------------------
-- Лист окна
---------------------------------------------------------------------------
function Windows.close()
	current = nil
	table.clear(timers)
	if frame then
		frame:Destroy()
		frame, body = nil, nil
		Hud.quiet(false)
	end
end

function Windows.rebuild()
	if not current or not body or not State.data then
		return
	end
	local at = Vector2.zero
	local list = body:FindFirstChild("List")
	if list and list:IsA("ScrollingFrame") then
		at = list.CanvasPosition
	end
	table.clear(timers)
	body:ClearAllChildren()
	builders[current](body, State.data)
	local fresh = body:FindFirstChild("List")
	if fresh and fresh:IsA("ScrollingFrame") then
		fresh.CanvasPosition = at
	end
	for _, run in timers do
		run()
	end
end

-- Заголовок окна и вкладки соседей: открытая крупно, остальные мельче на той же строке.
local heads: Frame? = nil
local function drawHead(f: GuiObject, name: string)
	if heads then
		heads:Destroy()
	end
	local box = Ui.box(f, UDim2.fromOffset(40, 28), UDim2.new(1, -140, 0, 54))
	heads = box
	local x = 0
	for _, sign in Hud.SIGNS do
		if not table.find(sign.tabs, name) then
			continue
		end
		for _, tab in sign.tabs do
			local px = if tab == name then 42 else 25
			local w = Ui.wide(L.t(tab), px)
			local b = Ui.new("TextButton", {
				BackgroundTransparency = 1, Position = UDim2.fromOffset(x, if tab == name then 0 else 9), Size = UDim2.fromOffset(w + 6, 46), Text = L.t(tab), TextSize = px, FontFace = Ui.font(),
				TextColor3 = if tab == name then Ui.INK else Ui.DIM, TextXAlignment = LEFT, AutoButtonColor = false,
			}, box)
			if tab ~= name then
				if Hud.marks[tab] then
					Ui.pic(b, "slot", UDim2.new(1, 0, 0, 8), UDim2.fromOffset(12, 12), C.red)
				end
				b.Activated:Connect(function()
					Sound.play("click")
					Windows.open(tab)
				end)
			end
			x += w + 38
		end
	end
end

-- stay: не закрывать, если окно уже открыто. Так его открывает круг на снегу.
function Windows.open(name: string, stay: boolean?)
	if not (layer.Parent :: ScreenGui).Enabled or Hud.training then
		return -- идёт сцена вылупления или тренировка
	end
	if current == name then
		if not stay then
			Windows.close()
		end
		return
	end
	doomed = nil
	Hud.closeResult()
	if not body then
		Windows.close() -- лист «Пока тебя не было»
		local f = Ui.sheet(layer, UDim2.new(0.5, 72, 0.5, 26), UDim2.fromOffset(960, 620))
		frame = f
		Ui.button(f, "", UDim2.new(1, -26, 0, 26), UDim2.fromOffset(60, 54), C.red, Windows.close, { anchor = V2(1, 0) })
		Ui.pic(f, "cross", UDim2.new(1, -56, 0, 51), UDim2.fromOffset(26, 26), Ui.CREAM, V2(0.5, 0.5))
		body = Ui.box(f, UDim2.fromOffset(38, 96), UDim2.new(1, -76, 1, -132))
		Hud.quiet(true)
	end
	current = name
	drawHead(frame, name)
	body:ClearAllChildren()
	Windows.rebuild()
	if name == "daily" then
		task.spawn(function()
			Windows.loadDaily()
			if current == "daily" then
				refresh()
			end
		end)
	elseif name == "top" and not Env.test then
		task.spawn(loadBoard, board)
	end
end

-- Перерисовка уничтожает кнопки. Пока палец или мышь нажаты либо игрок печатает, она ждёт: иначе нажатие пропадёт.
local press: InputObject? = nil
local stale = false
function refresh()
	stale = press ~= nil and press.UserInputState ~= Enum.UserInputState.End and press.UserInputState ~= Enum.UserInputState.Cancel or UserInputService:GetFocusedTextBox() ~= nil
	if not stale then
		Windows.rebuild()
	end
end

function Windows.update()
	if stale then
		refresh()
	end
	for _, run in timers do
		run()
	end
end

-- «Пока тебя не было».
function Windows.offline(info: any)
	Windows.close()
	local f = Ui.sheet(layer, UDim2.fromScale(0.5, 0.5), UDim2.fromOffset(560, 330))
	frame = f
	Hud.quiet(true)
	Ui.text(f, L.t("offline"), UDim2.fromOffset(40, 40), UDim2.new(1, -80, 0, 44), 36, { align = LEFT })
	Ui.text(f, L.t("offline_info", L.time(info.seconds)), UDim2.fromOffset(40, 84), UDim2.new(1, -80, 0, 30), 22, { align = LEFT, color = Ui.DIM })
	Ui.text(f, L.t("offline_gain", L.num(info.speed)), UDim2.fromOffset(40, 128), UDim2.new(1, -80, 0, 72), 54, { align = LEFT, color = C.red })
	Ui.button(f, L.t("great"), UDim2.new(1, -36, 1, -34), UDim2.fromOffset(220, 68), C.red, Windows.close, { anchor = V2(1, 1), px = 28 })
end

function Windows.init()
	layer = Ui.screen("Windows", 4)
	Hud.open = Windows.open
	UserInputService.InputBegan:Connect(function(input: InputObject)
		if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
			press = input
		elseif (input.KeyCode == Enum.KeyCode.Backspace or input.KeyCode == Enum.KeyCode.ButtonB) and (layer.Parent :: ScreenGui).Enabled and not UserInputService:GetFocusedTextBox() then
			Windows.close()
		end
	end)
	State.changed:Connect(refresh)
	Net.On("Hatched", function(got: any)
		while Hud.training do
			task.wait(0.2) -- купленный зверь появится, когда игрок вернётся в лагерь
		end
		Hatch.show(got)
	end)
	-- Окна, привязанные к трассе, перерисовываются вместе с ней.
	Workspace:GetAttributeChangedSignal("Window"):Connect(function()
		if current == "tracks" or current == "trade" or current == "pets" then
			refresh()
		end
	end)
	Net.On("Offline", function(info: any)
		while not Hud.free() do
			task.wait(0.2) -- уже уехал или читает другой лист: этот подождёт
		end
		Windows.offline(info)
	end)
end

return Windows
