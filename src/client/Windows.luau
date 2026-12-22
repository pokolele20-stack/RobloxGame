--!strict
-- Окна: питомцы, гнёзда, прокачка, магазин, задания, подарки, награды, альбом, топ, перерождение, настройки.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")
local Shared = ReplicatedStorage:WaitForChild("Shared")
local Balance = require(Shared:WaitForChild("Balance"))
local PetData = require(Shared:WaitForChild("PetData"))
local Eggs = require(Shared:WaitForChild("Eggs"))
local Products = require(Shared:WaitForChild("Products"))
local Zones = require(Shared:WaitForChild("Zones"))
local Track = require(Shared:WaitForChild("Track"))
local Merchant = require(Shared:WaitForChild("Merchant"))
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
local giftDone: { [number]: boolean } = {}
local timers: { () -> () } = {}
local builders: { [string]: (Frame, any) -> () } = {}
local LEFT = Enum.TextXAlignment.Left
local RIGHT = Enum.TextXAlignment.Right

local function hex(s: string): Color3
	return Color3.fromHex(s)
end

local ERR = { SoldOut = "sold_out", NotEnough = "not_enough", EquipFull = "full", BagFull = "bag_full", Restricted = "restricted" }
-- Запрос с сообщением об ошибке.
local function ask(name: string, ...: any): any
	local r = Net.Request(name, ...)
	if not r.ok then
		Hud.toast(L.t(ERR[r.code] or "failed"), "FF8A7A")
		return nil
	end
	return r.data or true
end

local function rarityOf(pet: any): any
	return PetData.RARITY[PetData.pets[pet.s].rarity]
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
	local list = Ui.scroll(b, UDim2.fromOffset(0, 56), UDim2.new(1, -300, 1, -56))
	list.Name = "List"
	Ui.grid(list, UDim2.fromOffset(124, 144), 12)
	Ui.text(b, `{L.t("team")} {#data.team}/{data.slots}`, UDim2.fromOffset(8, 4), UDim2.fromOffset(300, 44), 30, { align = LEFT })
	Ui.button(b, L.t("fuse_all"), UDim2.new(1, -516, 0, 0), UDim2.fromOffset(170, 50), C.gold, function()
		local got = ask("Pets.FuseAll")
		if got then
			Hud.toast(L.t("fused", got.count), "FFE04A")
			Hatch.show(got.best)
		end
	end, { anchor = V2(1, 0), px = 22 })
	Ui.button(b, L.t("best_team"), UDim2.new(1, -316, 0, 0), UDim2.fromOffset(190, 50), C.lime, function()
		ask("Team.Best")
	end, { anchor = V2(1, 0), px = 24 })
	for i, uid in uids do
		local pet = data.pets[uid]
		local r = rarityOf(pet)
		local card = Ui.new("TextButton", { BackgroundColor3 = Ui.WHITE, Text = "", AutoButtonColor = false, LayoutOrder = i, BorderSizePixel = 0 }, list)
		Ui.corner(card, 18)
		Ui.stroke(card, if uid == selected then 6 else 4, if uid == selected then hex("FFE04A") else Ui.INK)
		Ui.grad(card, { hex(r.color):Lerp(Ui.WHITE, 0.45):ToHex(), r.color })
		-- Модели строятся только для видимой части списка: остальное добирается при прокрутке.
		if i <= 60 then
			PetIcon.pet(card, pet.s, pet.m, UDim2.fromScale(0.5, 0.42), UDim2.fromOffset(112, 112))
		end
		Ui.text(card, L.num(PetData.power(pet.s, pet.m, pet.x)), UDim2.new(0, 0, 1, -32), UDim2.new(1, 0, 0, 28), 24)
		Ui.text(card, tostring(PetData.level(pet.x)), UDim2.new(1, -36, 1, -32), UDim2.fromOffset(30, 28), 17, { align = RIGHT, color = hex("FFE75C") })
		if inTeam[uid] then
			Ui.icon(card, "check", UDim2.new(1, -16, 0, 16), UDim2.fromOffset(38, 38))
		end
		if pet.m ~= "normal" then
			Ui.text(card, L.name(PetData.MUTATION[pet.m]), UDim2.fromOffset(6, 4), UDim2.fromOffset(100, 22), 15, { align = LEFT, color = hex(PetData.MUTATION[pet.m].color) })
		end
		card.Activated:Connect(function()
			Sound.play("click")
			selected = uid
			Windows.rebuild()
		end)
	end
	-- Карточка выбранного.
	if not selected then
		return
	end
	local uid = selected :: string
	local pet = data.pets[uid]
	local r = rarityOf(pet)
	local side = Ui.panel(b, UDim2.new(1, 0, 0, 0), UDim2.new(0, 288, 1, 0), { "4A4F99", "2C2C66" }, { anchor = V2(1, 0), radius = 22 })
	local level = PetData.level(pet.x)
	PetIcon.pet(side, pet.s, pet.m, UDim2.new(0.5, 0, 0, 104), UDim2.fromOffset(214, 214))
	Ui.text(side, L.name(PetData.pets[pet.s]), UDim2.fromOffset(6, 198), UDim2.new(1, -12, 0, 34), 26)
	Ui.text(side, L.name(r) .. (if pet.m ~= "normal" then " · " .. L.name(PetData.MUTATION[pet.m]) else ""), UDim2.fromOffset(0, 230), UDim2.new(1, 0, 0, 22), 18, { color = hex(r.color) })
	Ui.text(side, `{L.t("power")} {L.num(PetData.power(pet.s, pet.m, pet.x))}`, UDim2.fromOffset(0, 252), UDim2.new(1, 0, 0, 28), 25, { color = hex("B8FF3D") })
	-- Взросление: уровень и сколько осталось до следующего.
	local from, to = PetData.levelXp(level), PetData.levelXp(level + 1)
	local age, fill = Ui.bar(side, UDim2.new(0.5, 0, 0, 284), UDim2.fromOffset(250, 24), C.gold, V2(0.5, 0))
	fill.Size = UDim2.fromScale(if level >= PetData.MAX_LEVEL then 1 else math.clamp((pet.x - from) / (to - from), 0.05, 1), 1)
	Ui.text(age, L.t("age", level), UDim2.new(), UDim2.fromScale(1, 1), 17)
	local treats = data.items.treat or 0
	if level < PetData.MAX_LEVEL then
		Ui.button(side, L.t("feed", treats), UDim2.new(0.5, 0, 0, 316), UDim2.fromOffset(250, 42), if treats > 0 then C.pink else C.grey, function()
			if treats > 0 and ask("Pets.Feed", uid) then
				Sound.play("feed")
			end
		end, { anchor = V2(0.5, 0), px = 21, radius = 14 })
	end
	local on = inTeam[uid]
	Ui.button(side, L.t(if on then "unequip" else "equip"), UDim2.new(0.5, 0, 0, 366), UDim2.fromOffset(250, 46), if on then C.grey else C.lime, function()
		ask("Team.Toggle", uid)
	end, { anchor = V2(0.5, 0), px = 24, radius = 14 })
	local same = 0
	for _, other in data.pets do
		if other.s == pet.s and other.m == pet.m then
			same += 1
		end
	end
	if pet.m ~= "rainbow" then
		Ui.button(side, `{L.t("fuse")}  ({same}/4)`, UDim2.new(0.5, 0, 0, 420), UDim2.fromOffset(250, 44), if same >= 4 then C.gold else C.grey, function()
			if same < 4 then
				return
			end
			local got = ask("Pets.Fuse", pet.s, pet.m)
			if got then
				selected = got.uid
				Hatch.show(got)
			end
		end, { anchor = V2(0.5, 0), px = 21 })
	end
	if not on then
		local sure = false
		local del: Ui.Button
		del = Ui.button(side, L.t("delete"), UDim2.new(0.5, 0, 0, 471), UDim2.fromOffset(150, 32), C.red, function()
			if not sure then
				sure = true
				del.label.Text = L.t("sure")
				return
			end
			selected = nil
			ask("Pets.Delete", { uid })
		end, { anchor = V2(0.5, 0), px = 18, radius = 12 })
	end
end

---------------------------------------------------------------------------
-- Гнёзда
---------------------------------------------------------------------------
function builders.nests(b: Frame, data: any)
	local cols = math.min(3, data.nestSlots)
	for i = 1, data.nestSlots do
		local x, y = (i - 1) % cols, math.floor((i - 1) / cols)
		local tall = data.nestSlots <= 3
		local h = if tall then 380 else 232
		local card = Ui.panel(b, UDim2.new((x + 0.5) / cols, 0, 0, 50 + y * (h + 10)), UDim2.fromOffset(270, h), { "6E74C8", "3F3F86" }, { anchor = V2(0.5, 0), radius = 24 })
		local nest = data.nests[i]
		if nest then
			local egg = Eggs.eggs[nest.egg]
			local size = if tall then 220 else 116
			local view = PetIcon.thing(card, nest.egg, UDim2.new(0.5, 0, 0, size * 0.52), UDim2.fromOffset(size, size))
			Ui.text(card, L.name(egg), UDim2.fromOffset(0, size - 2), UDim2.new(1, 0, 0, 28), 23)
			local time = Ui.text(card, "", UDim2.fromOffset(0, size + 24), UDim2.new(1, 0, 0, 34), 30, { color = hex("FFE75C") })
			local open = Ui.button(card, L.t("hatch"), UDim2.new(0.5, 0, 1, -14), UDim2.fromOffset(236, 60), C.lime, function()
				local got = ask("Nest.Open", i)
				if got then
					Hatch.show(got)
				end
			end, { anchor = V2(0.5, 1), px = 30 })
			local canPay = Env.player:GetAttribute("PaidRandomAllowed") ~= false
			local skip = Ui.button(card, L.t("hatch_now"), UDim2.new(0.5, 0, 1, -14), UDim2.fromOffset(236, 56), C.pink, function()
				Net.Request("Nest.Skip", i)
				Hud.buy("SkipHatch")
			end, { anchor = V2(0.5, 1), px = 20 })
			skip.label.Size = UDim2.fromScale(0.64, 1)
			Hud.price("SkipHatch", Ui.text(skip.frame, "", UDim2.fromScale(0.64, 0), UDim2.fromScale(0.34, 0.92), 21, { color = hex("FFF3B0") }))
			table.insert(timers, function()
				local left = nest.at - Workspace:GetServerTimeNow()
				local ready = left <= 0
				time.Text = if ready then "" else L.time(left)
				open.frame.Visible = ready
				skip.frame.Visible = not ready and canPay
				view.Rotation = if ready then math.sin(os.clock() * 14) * 7 else 0
			end)
		else
			Ui.icon(card, "egg", UDim2.fromScale(0.5, 0.38), UDim2.fromOffset(110, 110)).ImageTransparency = 0.65
			Ui.text(card, L.t("empty_nest"), UDim2.new(0, 16, 0.64, 0), UDim2.new(1, -32, 0.3, 0), 21, { wrap = true, color = hex("D9DCFF") })
		end
	end
	local bag = 0
	for id, count in data.items do
		if Eggs.eggs[id] then
			bag += count
		end
	end
	Ui.text(b, L.t("in_bag", bag) .. "     " .. L.t("luck", L.num(data.luck)), UDim2.fromOffset(4, -8), UDim2.new(1, 0, 0, 30), 23, { align = LEFT })
	-- Счётчик удачи: когда редкий, эпический и легендарный выйдут наверняка.
	local sure: { any } = {}
	for i = #Balance.PITY, 1, -1 do
		local p = Balance.PITY[i]
		table.insert(sure, L.name(PetData.RARITY[p.rarity]))
		table.insert(sure, math.max(1, p.every - (data.pity[i] or 0)))
	end
	Ui.text(b, L.t("pity", table.unpack(sure)), UDim2.fromOffset(4, 18), UDim2.new(1, -260, 0, 24), 17, { align = LEFT, color = hex("FFE75C") })
	-- Шансы яйца в первом гнезде видны до покупки.
	local first = data.nests[1]
	if first and data.nestSlots <= 3 then
		local parts = {}
		for _, row in Eggs.odds(Eggs.eggs[first.egg], data.luck) do
			table.insert(parts, `{L.name(PetData.pets[row.id])} {string.format("%.1f", row.chance)}%`)
		end
		Ui.text(b, L.t("odds") .. ": " .. table.concat(parts, ",  "), UDim2.new(0, 0, 1, -64), UDim2.new(1, 0, 0, 60), 19, { wrap = true, color = hex("D9DCFF") })
	end
	if data.nestSlots <= 3 then
		local more = Ui.button(b, L.name(Products.passes.Nests), UDim2.new(1, 0, 0, -10), UDim2.fromOffset(240, 46), C.gold, function()
			Hud.buy("Nests")
		end, { anchor = V2(1, 0), px = 20 })
		more.label.Size = UDim2.fromScale(0.66, 1)
		Hud.price("Nests", Ui.text(more.frame, "", UDim2.fromScale(0.64, 0), UDim2.fromScale(0.34, 0.9), 20, { color = hex("B8FF3D") }))
	end
end

---------------------------------------------------------------------------
-- Прокачка
---------------------------------------------------------------------------
local function row(parent: Instance, order: number, h: number, pair: { string }?): Frame
	local f = Ui.panel(parent, UDim2.new(), UDim2.new(1, -10, 0, h), pair or { "6E74C8", "3F3F86" }, { radius = 20 })
	f.LayoutOrder = order
	return f
end

function builders.upgrades(b: Frame, data: any)
	local list = Ui.scroll(b, UDim2.new(), UDim2.fromScale(1, 1))
	list.Name = "List"
	Ui.list(list, 12)
	local tread = Balance.treadmills[data.tread]
	local nextTread = Balance.treadmills[data.tread + 1]
	local t = row(list, 0, 118, { hex(tread.color):Lerp(Ui.WHITE, 0.25):ToHex(), tread.color })
	Ui.icon(t, "bolt", UDim2.new(0, 62, 0.5, 0), UDim2.fromOffset(96, 96))
	Ui.text(t, L.t("treadmill", data.tread), UDim2.fromOffset(124, 16), UDim2.fromOffset(460, 40), 34, { align = LEFT })
	Ui.text(t, L.t("treadmill_info", L.num(tread.mult)) .. (if nextTread then "  →  ×" .. L.num(nextTread.mult) else ""), UDim2.fromOffset(124, 60), UDim2.fromOffset(460, 36), 26, { align = LEFT, color = hex("FFF3B0") })
	if nextTread then
		Ui.button(t, L.num(nextTread.cost), UDim2.new(1, -18, 0.5, 0), UDim2.fromOffset(230, 72), if data.coins >= nextTread.cost then C.lime else C.grey, function()
			if ask("Tread.Buy") then
				Sound.play("buy")
			end
		end, { anchor = V2(1, 0.5), px = 30, icon = "coin" })
	else
		Ui.text(t, L.t("max"), UDim2.new(1, -240, 0, 0), UDim2.new(0, 220, 1, 0), 36)
	end
	local ICONS = { runners = "vip", magnet = "luck", nitro = "bolt" }
	for i, id in Balance.UPGRADE_ORDER do
		local level, max = data.up[id] or 0, Balance.upgrades[id].max
		local f = row(list, i, 92)
		Ui.icon(f, ICONS[id], UDim2.new(0, 54, 0.5, 0), UDim2.fromOffset(72, 72))
		Ui.text(f, L.t("up_" .. id), UDim2.fromOffset(106, 10), UDim2.fromOffset(330, 34), 28, { align = LEFT })
		Ui.text(f, L.t("up_" .. id .. "_d"), UDim2.fromOffset(106, 46), UDim2.fromOffset(480, 30), 20, { align = LEFT, color = hex("D9DCFF") })
		Ui.text(f, L.t("level", level, max), UDim2.new(1, -470, 0, 10), UDim2.fromOffset(220, 32), 21, { align = RIGHT, color = hex("FFE75C") })
		if level < max then
			local cost = Balance.upgradeCost(id, level)
			Ui.button(f, L.num(cost), UDim2.new(1, -18, 0.5, 0), UDim2.fromOffset(210, 60), if data.coins >= cost then C.lime else C.grey, function()
				if ask("Up.Buy", id) then
					Sound.play("buy")
				end
			end, { anchor = V2(1, 0.5), px = 26, icon = "coin" })
		else
			Ui.text(f, L.t("max"), UDim2.new(1, -228, 0, 0), UDim2.new(0, 210, 1, 0), 30)
		end
	end
end

---------------------------------------------------------------------------
-- Магазин
---------------------------------------------------------------------------
function builders.shop(b: Frame, data: any)
	local list = Ui.scroll(b, UDim2.new(), UDim2.fromScale(1, 1))
	list.Name = "List"
	Ui.list(list, 14)
	local allowed = Env.player:GetAttribute("PaidRandomAllowed") ~= false
	local function section(title: string, rows: { any }, order: number, passes: boolean)
		local head = Ui.text(list, title, UDim2.new(), UDim2.new(1, -20, 0, 40), 34, { align = LEFT })
		head.LayoutOrder = order
		local h = math.ceil(#rows / 2) * 132
		local box = Ui.box(list, UDim2.new(), UDim2.new(1, -8, 0, h))
		box.LayoutOrder = order + 1
		for i, item in rows do
			local x, y = (i - 1) % 2, math.floor((i - 1) / 2)
			local pair = if item.key == "StarterPack" or item.key == "PhoenixPack" then C.gold elseif passes then C.purple else C.blue
			local card = Ui.panel(box, UDim2.new(x * 0.5, 4 + x * 4, 0, y * 132), UDim2.new(0.5, -12, 0, 120), pair, { radius = 22 })
			if item.key == "StarterPack" then
				PetIcon.pet(card, "storm_wolf", "normal", UDim2.new(0, 56, 0.5, 0), UDim2.fromOffset(120, 120))
			elseif item.key == "PhoenixPack" then
				PetIcon.pet(card, "phoenix", "normal", UDim2.new(0, 56, 0.5, 0), UDim2.fromOffset(120, 120))
			elseif item.key == "Drakkar" then
				PetIcon.thing(card, "sled_drakkar", UDim2.new(0, 56, 0.5, 0), UDim2.fromOffset(116, 116))
			else
				Ui.icon(card, item.def.icon, UDim2.new(0, 54, 0.5, 0), UDim2.fromOffset(86, 86))
			end
			Ui.text(card, L.name(item.def), UDim2.fromOffset(108, 8), UDim2.new(1, -116, 0, 32), 25, { align = LEFT })
			Ui.text(card, if L.ru then item.def.dru else item.def.den, UDim2.fromOffset(108, 38), UDim2.new(1, -116, 0, 40), 18, { align = LEFT, wrap = true, stroke = 1.5 })
			local owned = if passes then Env.player:GetAttribute("Pass_" .. item.key) == true else (item.def.limit ~= nil and (data.purchases[item.key] or 0) >= item.def.limit)
			local buy = Ui.button(card, "", UDim2.new(1, -10, 1, -8), UDim2.fromOffset(150, 40), if owned then C.grey else C.lime, function()
				if not owned then
					Hud.buy(item.key)
				end
			end, { anchor = V2(1, 1), px = 22, radius = 13 })
			if owned then
				buy.label.Text = L.t("owned")
			else
				Hud.price(item.key, buy.label)
			end
		end
	end
	local function collect(source: any): { any }
		local rows: { any } = {}
		for key, def in source do
			if not def.hidden and (allowed or not (def.paidModifier or def.paidRandom)) then
				table.insert(rows, { key = key, def = def })
			end
		end
		table.sort(rows, function(x: any, y: any): boolean
			return x.def.order < y.def.order
		end)
		return rows
	end
	-- Зелья из сумки.
	local potions = Ui.box(list, UDim2.new(), UDim2.new(1, -8, 0, 84))
	potions.LayoutOrder = 0
	for i, id in { "potion_speed", "potion_coins", "potion_luck" } do
		local have = data.items[id] or 0
		local card = Ui.panel(potions, UDim2.new((i - 1) / 3, 4, 0, 0), UDim2.new(1 / 3, -10, 0, 76), C.pink, { radius = 20 })
		PetIcon.item(card, id, UDim2.new(0, 38, 0.5, 0), 62)
		Ui.text(card, `{L.t(id)}`, UDim2.fromOffset(72, 6), UDim2.new(1, -76, 0, 30), 20, { align = LEFT })
		Ui.text(card, "× " .. have, UDim2.fromOffset(72, 36), UDim2.fromOffset(60, 30), 24, { align = LEFT, color = hex("FFF3B0") })
		Ui.button(card, L.t("use"), UDim2.new(1, -8, 1, -7), UDim2.fromOffset(110, 36), if have > 0 then C.lime else C.grey, function()
			if have > 0 and ask("Potion.Use", id) then
				Sound.play("buy")
			end
		end, { anchor = V2(1, 1), px = 18, radius = 12 })
	end
	section(L.t("boosts"), collect(Products.products), 1, false)
	section(L.t("passes"), collect(Products.passes), 3, true)
end

---------------------------------------------------------------------------
-- Задания, подарки, ежедневная награда
---------------------------------------------------------------------------
function builders.quests(b: Frame, data: any)
	for i, q in data.quests do
		local def = QuestPool.byId[q.id]
		local f = Ui.panel(b, UDim2.new(0, 0, 0, (i - 1) * 150 + 8), UDim2.new(1, 0, 0, 136), ({ C.blue, C.purple, C.gold })[i], { radius = 24 })
		PetIcon.item(f, def.reward.item, UDim2.new(0, 72, 0.5, 0), 112)
		if def.reward.count > 1 then
			Ui.text(f, "×" .. def.reward.count, UDim2.fromOffset(84, 92), UDim2.fromOffset(60, 32), 26)
		end
		Ui.text(f, L.name(def), UDim2.fromOffset(150, 16), UDim2.new(1, -380, 0, 44), 28, { align = LEFT })
		local bar, fill = Ui.bar(f, UDim2.fromOffset(150, 76), UDim2.new(1, -400, 0, 34), C.lime)
		fill.Size = UDim2.fromScale(math.clamp(q.have / q.goal, 0.04, 1), 1)
		Ui.text(bar, `{L.num(q.have)} / {L.num(q.goal)}`, UDim2.new(), UDim2.fromScale(1, 1), 22)
		local ready = q.have >= q.goal and not q.claimed
		Ui.button(f, L.t(if q.claimed then "claimed" else "claim"), UDim2.new(1, -20, 0.5, 0), UDim2.fromOffset(200, 74), if ready then C.lime else C.grey, function()
			if ready and ask("Quest.Claim", i) then
				Sound.play("win")
			end
		end, { anchor = V2(1, 0.5), px = 26 })
	end
	local left = Ui.text(b, "", UDim2.new(0, 0, 1, -40), UDim2.new(1, 0, 0, 36), 24, { color = hex("D9DCFF") })
	table.insert(timers, function()
		left.Text = L.t("quests_new") .. " " .. L.time(86400 - Workspace:GetServerTimeNow() % 86400)
	end)
end

function builders.gifts(b: Frame, _data: any)
	for i, gift in Balance.gifts do
		local x, y = (i - 1) % 4, math.floor((i - 1) / 4)
		local f = Ui.panel(b, UDim2.new(x / 4, 6, 0, y * 250 + 6), UDim2.new(1 / 4, -12, 0, 238), if i % 2 == 0 then C.pink else C.blue, { radius = 24 })
		local id = if gift.kind == "egg" then "egg_snow" elseif gift.kind == "coins" then "potion_coins" else gift.kind
		if gift.kind == "egg" then
			local best = (Env.player:GetAttribute("Best") :: number?) or 0
			id = Eggs.forZone(Zones.indexAt(best))
		end
		PetIcon.item(f, id, UDim2.new(0.5, 0, 0, 76), 124)
		Ui.text(f, if gift.kind == "coins" then L.t("coins") else L.item(id), UDim2.fromOffset(4, 136), UDim2.new(1, -8, 0, 28), 20)
		local get = Ui.button(f, "", UDim2.new(0.5, 0, 1, -12), UDim2.new(1, -30, 0, 54), C.grey, function()
			if not giftDone[i] and ask("Gift.Claim", i) then
				giftDone[i] = true
				Sound.play("win")
			end
		end, { anchor = V2(0.5, 1), px = 24 })
		table.insert(timers, function()
			local since = Workspace:GetServerTimeNow() - ((Env.player:GetAttribute("Joined") :: number?) or Workspace:GetServerTimeNow())
			local ready = since >= gift.at and not giftDone[i]
			get.label.Text = if giftDone[i] then L.t("claimed") elseif ready then L.t("claim") else L.time(gift.at - since)
			get.set(if ready then C.lime else C.grey)
		end)
	end
end

-- Есть ли готовый подарок: для точки на кнопке.
function Windows.giftReady(): boolean
	local joined = Env.player:GetAttribute("Joined") :: number?
	if not joined then
		return false
	end
	for i, gift in Balance.gifts do
		if not giftDone[i] and Workspace:GetServerTimeNow() - joined >= gift.at then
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
	for i, reward in track do
		local wide = i == 7
		local x, y = (i - 1) % 3, math.floor((i - 1) / 3)
		local pos = if wide then UDim2.new(0.75, 6, 0, 6) else UDim2.new(x / 4, 6, 0, y * 224 + 6)
		local size = if wide then UDim2.new(0.25, -12, 0, 436) else UDim2.new(1 / 4, -12, 0, 212)
		local got = i < today or (i == today and not can)
		local f = Ui.panel(b, pos, size, if wide then C.gold elseif i == today and can then C.lime else C.blue, { radius = 24 })
		Ui.text(f, L.t("day", i), UDim2.fromOffset(0, 8), UDim2.new(1, 0, 0, 30), 24)
		local rows = if reward.rewards then reward.rewards else { reward }
		for k, r in rows do
			local cy = if wide then 120 + (k - 1) * 150 else 104
			PetIcon.item(f, r.item, UDim2.new(0.5, 0, 0, cy), 116)
			Ui.text(f, L.item(r.item) .. (if r.count > 1 then " (" .. r.count .. ")" else ""), UDim2.fromOffset(2, cy + 60), UDim2.new(1, -4, 0, 30), 19)
		end
		if got then
			Ui.icon(f, "check", UDim2.new(1, -24, 0, 24), UDim2.fromOffset(52, 52))
		end
	end
	Ui.button(b, L.t(if can then "claim" else "tomorrow"), UDim2.new(0.5, 0, 1, 0), UDim2.fromOffset(360, 62), if can then C.lime else C.grey, function()
		if can and ask("Daily.Claim") then
			Sound.play("win")
			Windows.loadDaily()
			Windows.rebuild()
		end
	end, { anchor = V2(0.5, 1), px = 28 })
end

---------------------------------------------------------------------------
-- Сани, торговец, следы
---------------------------------------------------------------------------
function builders.garage(b: Frame, data: any)
	local best = Balance.bestSled(data.sleds)
	Ui.text(b, L.t("garage_best"), UDim2.fromOffset(4, -6), UDim2.new(1, 0, 0, 30), 19, { align = LEFT, color = hex("D9DCFF") })
	local list = Ui.scroll(b, UDim2.fromOffset(0, 30), UDim2.new(1, 0, 1, -30))
	list.Name = "List"
	Ui.grid(list, UDim2.fromOffset(286, 300), 14)
	local reached = Zones.indexAt(data.best)
	for i, sled in Balance.sledList do
		local has = data.sleds[sled.id] == true or (sled.pass ~= nil and Env.player:GetAttribute("Pass_" .. sled.pass) == true)
		local worn = data.sled == sled.id
		local near = sled.zone <= reached
		local card = Ui.panel(list, UDim2.new(), UDim2.new(), if worn then C.lime elseif has then C.blue elseif near then C.purple else C.navy, { radius = 24 })
		card.LayoutOrder = i
		PetIcon.thing(card, sled.id, UDim2.new(0.5, 0, 0, 98), UDim2.fromOffset(250, 190))
		Ui.text(card, L.name(sled), UDim2.fromOffset(6, 176), UDim2.new(1, -12, 0, 30), 23)
		local stats = {}
		if sled.tier == 0 then
			table.insert(stats, L.t("s_look"))
		else
			for _, row in { { "s_speed", sled.speed * 100 }, { "s_shields", sled.shields }, { "s_basket", sled.basket }, { "s_coins", sled.coins * 100 } } do
				if (row[2] :: number) > 0 then
					table.insert(stats, L.t(row[1] :: string, math.round(row[2] :: number)))
				end
			end
		end
		Ui.text(card, table.concat(stats, "   "), UDim2.fromOffset(8, 204), UDim2.new(1, -16, 0, 38), 16, { wrap = true, color = hex(if sled == best then "FFE75C" else "E6E9FF") })
		local text, pair, act = "", C.grey, nil :: (() -> ())?
		local icon: string? = nil
		if worn then
			text = L.t("worn")
		elseif has then
			text, pair = L.t("wear"), C.lime
			act = function()
				ask("Sled.Wear", sled.id)
			end
		elseif sled.pass then
			pair = C.gold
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
			text = if sled.cost then L.num(sled.cost) else L.t("s_tufts", fur, sled.tufts)
			icon = if sled.cost then "coin" else nil
			pair = if can then C.lime else C.grey
			act = function()
				if ask("Sled.Buy", sled.id) then
					Sound.play("win")
					Hud.prize(L.t("new"), sled.id, L.name(sled))
				end
			end
		end
		local buy = Ui.button(card, text, UDim2.new(0.5, 0, 1, -12), UDim2.fromOffset(258, 48), pair, function()
			if act then
				act()
			end
		end, { anchor = V2(0.5, 1), px = if #text > 24 then 16 else 23, radius = 15, icon = icon })
		if sled.pass and not has then
			Hud.price(sled.pass, buy.label)
		end
	end
end

-- Сколько осталось до новой трассы: строка внизу окна.
local function untilNext(b: Frame, y: number)
	local label = Ui.text(b, "", UDim2.new(0, 4, 1, y), UDim2.new(1, -260, 0, 40), 26, { align = LEFT, color = hex("FFF3B0") })
	table.insert(timers, function()
		label.Text = L.t("tracks_new", L.time(((Workspace:GetAttribute("WindowEnds") :: number?) or 0) - Workspace:GetServerTimeNow()))
	end)
end

function builders.trade(b: Frame, data: any)
	Ui.text(b, L.t("trade_info"), UDim2.fromOffset(4, -6), UDim2.new(1, 0, 0, 30), 21, { align = LEFT, color = hex("D9DCFF") })
	for i, good in Merchant.goods((Workspace:GetAttribute("Window") :: number?) or 0) do
		local id, cost = Merchant.offer(good, data.best)
		local left = good.stock - ((data.sold[i] :: number?) or 0)
		local card = Ui.panel(b, UDim2.new((i - 1) / 5, 5, 0, 40), UDim2.new(1 / 5, -10, 0, 380), if i == 5 then C.gold else { "6E74C8", "3F3F86" }, { radius = 24 })
		PetIcon.item(card, id, UDim2.new(0.5, 0, 0, 104), 176)
		Ui.text(card, L.item(id), UDim2.fromOffset(6, 200), UDim2.new(1, -12, 0, 58), 22, { wrap = true })
		Ui.text(card, if left > 0 then L.t("left", left) else L.t("sold_out"), UDim2.fromOffset(6, 262), UDim2.new(1, -12, 0, 28), 19, { color = hex(if left > 0 then "FFF3B0" else "FF8A7A") })
		Ui.button(card, L.num(cost), UDim2.new(0.5, 0, 1, -14), UDim2.new(1, -20, 0, 60), if left > 0 and data.coins >= cost then C.lime else C.grey, function()
			if left > 0 then
				local got = ask("Trade.Buy", i)
				if got then
					Sound.play("buy")
					Hud.toast("+1 " .. L.item(got.item), "B8FF3D")
				end
			end
		end, { anchor = V2(0.5, 1), px = 24, icon = "coin" })
	end
	untilNext(b, -36)
end

function builders.tracks(b: Frame, data: any)
	Ui.text(b, L.t("tracks_info"), UDim2.fromOffset(4, -6), UDim2.new(1, 0, 0, 30), 21, { align = LEFT, color = hex("D9DCFF") })
	for i, w in Track.wildOf((Workspace:GetAttribute("TrackSeed") :: number?) or 1) do
		local x, y = (i - 1) % 4, math.floor((i - 1) / 4)
		local zone = Zones.list[i]
		local got = table.find(data.wild, i) ~= nil
		local pet = PetData.pets[w.pet]
		local color = if pet then PetData.RARITY[pet.rarity].color else "5A5F9C"
		local card = Ui.panel(b, UDim2.new(x / 4, 5, 0, 32 + y * 206), UDim2.new(1 / 4, -10, 0, 196), if pet then { hex(color):Lerp(Ui.WHITE, 0.4):ToHex(), color } else C.navy, { radius = 22 })
		Ui.text(card, L.t("z_" .. zone.id), UDim2.fromOffset(6, 4), UDim2.new(1, -12, 0, 26), 18)
		if pet then
			local known = Hud.knows(data, w.pet)
			PetIcon.pet(card, w.pet, "normal", UDim2.new(0.5, 0, 0, 88), UDim2.fromOffset(130, 130), not known)
			Ui.text(card, if known then L.name(pet) else "???", UDim2.fromOffset(4, 142), UDim2.new(1, -8, 0, 24), 18)
			Ui.text(card, `{L.name(PetData.RARITY[pet.rarity])} · {L.num(w.d)} {L.t("m")}`, UDim2.fromOffset(4, 165), UDim2.new(1, -8, 0, 24), 17, { color = hex("FFFBD6") })
			if got then
				Ui.icon(card, "check", UDim2.new(1, -20, 0, 40), UDim2.fromOffset(54, 54))
			end
		else
			Ui.text(card, L.t("tracks_none"), UDim2.fromOffset(10, 60), UDim2.new(1, -20, 0, 80), 20, { wrap = true, color = hex("9AA0D8") })
		end
	end
	untilNext(b, -40)
	if Products.products.TrackReroll.id ~= 0 then
		local again = Ui.button(b, L.name(Products.products.TrackReroll), UDim2.new(1, -4, 1, 2), UDim2.fromOffset(260, 46), C.gold, function()
			Hud.buy("TrackReroll")
		end, { anchor = V2(1, 1), px = 20 })
		again.label.Size = UDim2.fromScale(0.66, 1)
		Hud.price("TrackReroll", Ui.text(again.frame, "", UDim2.fromScale(0.64, 0), UDim2.fromScale(0.34, 0.9), 20, { color = hex("B8FF3D") }))
	end
end

---------------------------------------------------------------------------
-- Альбом, топ, перерождение, настройки
---------------------------------------------------------------------------
function builders.index(b: Frame, data: any)
	local have = 0
	for _ in data.index do
		have += 1
	end
	Ui.text(b, L.t("index_bonus", have * 2), UDim2.fromOffset(4, -6), UDim2.new(1, 0, 0, 30), 21, { align = LEFT, color = hex("B8FF3D") })
	-- Призы за число видов: на полосе стоят сами награды.
	local total = #PetData.order
	local bar, fill = Ui.bar(b, UDim2.fromOffset(8, 48), UDim2.new(1, -40, 0, 26), C.gold)
	fill.Size = UDim2.fromScale(math.clamp(data.species / total, 0.02, 1), 1)
	Ui.text(bar, `{data.species} / {total}`, UDim2.fromOffset(10, 0), UDim2.new(0, 120, 1, 0), 18, { align = LEFT })
	for _, prize in Journey.album do
		local at = UDim2.new(prize.at / total, 0, 0.5, 0)
		PetIcon.item(bar, prize.item, at, 66)
		Ui.text(bar, if data.species >= prize.at then "✓" else tostring(prize.at), at + UDim2.fromOffset(0, 24), UDim2.fromOffset(60, 22), 18, { anchor = V2(0.5, 0.5), color = hex("FFF3B0") })
	end
	local list = Ui.scroll(b, UDim2.fromOffset(0, 104), UDim2.new(1, 0, 1, -104))
	list.Name = "List"
	Ui.grid(list, UDim2.fromOffset(140, 164), 12)
	for i, id in PetData.order do
		local pet = PetData.pets[id]
		local r = PetData.RARITY[pet.rarity]
		local known = Hud.knows(data, id)
		local card = Ui.panel(list, UDim2.new(), UDim2.new(), if known then { hex(r.color):Lerp(Ui.WHITE, 0.45):ToHex(), r.color } else C.navy, { radius = 18 })
		card.LayoutOrder = i
		PetIcon.pet(card, id, "normal", UDim2.fromScale(0.5, 0.42), UDim2.fromOffset(118, 118), not known)
		Ui.text(card, if known then L.name(pet) else "???", UDim2.new(0, 2, 1, -46), UDim2.new(1, -4, 0, 24), 16)
		-- Четыре точки: обычный, ледяной, золотой, радужный.
		for k, m in PetData.MUTATION_ORDER do
			local got = data.index[`{id}:{m}`] ~= nil
			local dot = Ui.new("Frame", { BackgroundColor3 = if got then hex(PetData.MUTATION[m].color) else Ui.INK, Position = UDim2.new(0.5, (k - 2.5) * 24, 1, -13), Size = UDim2.fromOffset(14, 14), AnchorPoint = V2(0.5, 0.5), BorderSizePixel = 0 }, card)
			Ui.corner(dot, 7)
			Ui.stroke(dot, 2)
		end
	end
end

local boards: { [string]: any } = {}
function builders.top(b: Frame, _data: any)
	for i, key in { "Best", "Week", "Rebirths" } do
		Ui.button(b, L.t(({ "best", "week", "rebirths" })[i]), UDim2.new((i - 1) / 3, 6, 0, 0), UDim2.new(1 / 3, -12, 0, 52), if board == key then C.lime else C.blue, function()
			board = key
			local r = Net.Request("Leaderboard.Get", key)
			boards[key] = if r.ok then r.data else {}
			Windows.rebuild()
		end, { px = 22 })
	end
	if not boards[board] and not Env.test then
		local key = board
		boards[key] = {}
		task.spawn(function()
			local r = Net.Request("Leaderboard.Get", key)
			boards[key] = if r.ok then r.data else {}
			if current == "top" then
				Windows.rebuild()
			end
		end)
	end
	local list = Ui.scroll(b, UDim2.fromOffset(0, 64), UDim2.new(1, 0, 1, -64))
	list.Name = "List"
	Ui.list(list, 8)
	for i, entry in boards[board] or {} do
		local f = row(list, i, 52, if i == 1 then C.gold elseif i <= 3 then C.purple else nil)
		Ui.text(f, tostring(entry.rank), UDim2.fromOffset(8, 0), UDim2.fromOffset(60, 46), 28)
		Ui.text(f, entry.displayName, UDim2.fromOffset(80, 0), UDim2.new(1, -300, 1, 0), 25, { align = LEFT })
		Ui.text(f, L.num(entry.value) .. (if board == "Rebirths" then "" else " " .. L.t("m")), UDim2.new(1, -230, 0, 0), UDim2.new(0, 212, 1, 0), 26, { align = RIGHT, color = hex("FFF3B0") })
	end
end

function builders.rebirth(b: Frame, data: any)
	local need = Balance.rebirthNeed(data.rebirths)
	local speed = (Env.player:GetAttribute("Speed") :: number?) or data.speed
	local ready = speed >= need
	Ui.icon(b, "rays", UDim2.fromScale(0.5, 0.22), UDim2.fromOffset(460, 460)).ImageTransparency = 0.6
	Ui.icon(b, "crown", UDim2.fromScale(0.5, 0.2), UDim2.fromOffset(170, 170))
	Ui.text(b, L.t("rebirth_gain", L.num(Balance.rebirthMult(data.rebirths)), L.num(Balance.rebirthMult(data.rebirths + 1))), UDim2.fromScale(0, 0.42), UDim2.new(1, 0, 0, 44), 34, { color = hex("B8FF3D") })
	if Balance.teamSlots(data.rebirths + 1, false) > Balance.teamSlots(data.rebirths, false) then
		Ui.text(b, L.t("rebirth_slot"), UDim2.fromScale(0, 0.52), UDim2.new(1, 0, 0, 36), 28, { color = hex("FFE75C") })
	end
	for i, key in { "rebirth_keep", "rebirth_lose" } do
		local card = Ui.panel(b, UDim2.new((i - 1) * 0.5, 8, 0.6, 0), UDim2.new(0.5, -16, 0, 84), if i == 1 then C.lime else C.red, { radius = 20 })
		Ui.text(card, L.t(key), UDim2.fromOffset(12, 4), UDim2.new(1, -24, 0, 30), 23)
		Ui.text(card, L.t(key .. "_d"), UDim2.fromOffset(12, 32), UDim2.new(1, -24, 0, 46), 18, { wrap = true })
	end
	local bar, fill = Ui.bar(b, UDim2.new(0.5, 0, 0.78, 0), UDim2.new(0.7, 0, 0, 36), C.gold, V2(0.5, 0))
	fill.Size = UDim2.fromScale(math.clamp(speed / need, 0.04, 1), 1)
	Ui.text(bar, `{L.num(speed)} / {L.num(need)}`, UDim2.new(), UDim2.fromScale(1, 1), 24)
	Ui.button(b, L.t("rebirth_do"), UDim2.new(0.5, 0, 1, 4), UDim2.fromOffset(380, 66), if ready then C.lime else C.grey, function()
		if not ready then
			Hud.toast(L.t("rebirth_need", L.num(need)), "FFD93D")
			return
		end
		if ask("Rebirth") then
			Windows.close()
			Hud.flash("FFE04A")
			Hud.pop(L.t("rebirth") .. "!", "FFE04A", true)
			Sound.play("win")
		end
	end, { anchor = V2(0.5, 1), px = 32 })
end

function builders.settings(b: Frame, data: any)
	for i, key in { "music", "sound" } do
		local off = data.settings[key] == true
		local f = Ui.panel(b, UDim2.new(0, 0, 0, (i - 1) * 100 + 6), UDim2.new(1, 0, 0, 88), { "6E74C8", "3F3F86" }, { radius = 22 })
		Ui.text(f, L.t(key), UDim2.fromOffset(28, 0), UDim2.new(0.5, 0, 1, 0), 32, { align = LEFT })
		Ui.button(f, L.t(if off then "off" else "on"), UDim2.new(1, -18, 0.5, 0), UDim2.fromOffset(160, 60), if off then C.grey else C.lime, function()
			ask("Setting", key, not off)
		end, { anchor = V2(1, 0.5), px = 26 })
	end
	local f = Ui.panel(b, UDim2.new(0, 0, 0, 220), UDim2.new(1, 0, 0, 130), C.purple, { radius = 22 })
	Ui.text(f, L.t("codes"), UDim2.fromOffset(28, 6), UDim2.new(0.5, 0, 0, 40), 30, { align = LEFT })
	local box = Ui.new("TextBox", {
		BackgroundColor3 = Ui.WHITE, Position = UDim2.fromOffset(24, 54), Size = UDim2.new(1, -260, 0, 58), Text = "", PlaceholderText = L.t("code_hint"), TextSize = 28,
		FontFace = Ui.FONT, TextColor3 = Ui.INK, ClearTextOnFocus = false, BorderSizePixel = 0,
	}, f)
	Ui.corner(box, 16)
	Ui.stroke(box, 4)
	Ui.button(f, L.t("redeem"), UDim2.new(1, -20, 0, 54), UDim2.fromOffset(200, 58), C.lime, function()
		local r = Net.Request("Codes.Redeem", box.Text)
		Hud.toast(L.t(if r.ok then "code_ok" elseif r.code == "AlreadyRedeemed" then "code_used" else "code_bad"), if r.ok then "B8FF3D" else "FF8A7A")
		if r.ok then
			box.Text = ""
			Sound.play("win")
		end
	end, { anchor = V2(1, 0), px = 24 })
end

---------------------------------------------------------------------------
-- Рамка окна
---------------------------------------------------------------------------
function Windows.close()
	current = nil
	table.clear(timers)
	if frame then
		frame:Destroy()
		frame, body = nil, nil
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

function Windows.open(name: string)
	local again = current == name
	Windows.close()
	if again then
		return
	end
	current = name
	local f = Ui.panel(layer, UDim2.new(0.5, 60, 0.5, 6), UDim2.fromOffset(960, 612), { "5358B0", "2B2B68" }, { anchor = V2(0.5, 0.5), radius = 34, stroke = 6 })
	frame = f
	local head = Ui.panel(f, UDim2.fromOffset(0, 0), UDim2.new(1, 0, 0, 66), C.pink, { radius = 30, stroke = 5 })
	Ui.text(head, L.t(name), UDim2.fromOffset(30, 0), UDim2.new(1, -120, 1, 0), 42, { align = LEFT })
	local x = Ui.button(f, "X", UDim2.new(1, 14, 0, -14), UDim2.fromOffset(72, 72), C.red, Windows.close, { anchor = V2(1, 0), px = 40, radius = 22 })
	x.frame.Rotation = 6
	body = Ui.box(f :: Frame, UDim2.fromOffset(24, 82), UDim2.new(1, -48, 1, -104))
	Windows.rebuild()
	if not Env.test then
		local scale = Ui.scale(f, 0.6)
		Ui.tween(scale, 0.25, { Scale = 1 })
	end
	if name == "daily" then
		task.spawn(function()
			Windows.loadDaily()
			if current == "daily" then
				Windows.rebuild()
			end
		end)
	end
end

function Windows.update()
	for _, run in timers do
		run()
	end
end

-- Окно «Пока тебя не было».
function Windows.offline(info: any)
	local f = Ui.panel(layer, UDim2.fromScale(0.5, 0.5), UDim2.fromOffset(560, 330), C.navy, { anchor = V2(0.5, 0.5), radius = 30, stroke = 6 })
	Ui.text(f, L.t("offline"), UDim2.new(0.5, 0, 0, -30), UDim2.fromOffset(700, 60), 46, { anchor = V2(0.5, 0), color = hex("FFE04A") })
	Ui.text(f, L.t("offline_info", L.time(info.seconds)), UDim2.fromOffset(20, 50), UDim2.new(1, -40, 0, 40), 24)
	Ui.icon(f, "bolt", UDim2.new(0.5, -110, 0, 148), UDim2.fromOffset(110, 110))
	Ui.text(f, "+" .. L.num(info.speed), UDim2.new(0.5, -50, 0, 112), UDim2.fromOffset(300, 72), 58, { align = LEFT, color = hex("B8FF3D") })
	Ui.button(f, L.t("great"), UDim2.new(0.5, 0, 1, -20), UDim2.fromOffset(280, 72), C.lime, function()
		f:Destroy()
	end, { anchor = V2(0.5, 1), px = 32 })
end

function Windows.init()
	layer = Ui.screen("Windows", 4)
	Hud.open = Windows.open
	State.changed:Connect(function()
		Windows.rebuild()
	end)
	Net.On("Hatched", Hatch.show)
	-- Окна, привязанные к трассе, перерисовываются вместе с ней.
	Workspace:GetAttributeChangedSignal("Window"):Connect(function()
		if current == "tracks" or current == "trade" then
			Windows.rebuild()
		end
	end)
	Net.On("Offline", Windows.offline)
end

return Windows
