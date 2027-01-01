--!strict
-- Окна из наклеек: крупный предмет, цветная карточка, одно слово на кнопке. Соседние окна одной кнопки меню открываются вкладками.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")
local HttpService = game:GetService("HttpService")
local UserInputService = game:GetService("UserInputService")
local Shared = ReplicatedStorage:WaitForChild("Shared")
local Balance = require(Shared:WaitForChild("Balance"))
local PetData = require(Shared:WaitForChild("PetData"))
local Eggs = require(Shared:WaitForChild("Eggs"))
local Products = require(Shared:WaitForChild("Products"))
local Zones = require(Shared:WaitForChild("Zones"))
local Track = require(Shared:WaitForChild("Track"))
local Merchant = require(Shared:WaitForChild("Merchant"))
local Weather = require(Shared:WaitForChild("Weather"))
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
local Reborn = require(script.Parent.Reborn)
local Sound = require(script.Parent.Sound)
local Teach = require(script.Parent.Teach)
local PetIcon = require(script.Parent.PetIcon)
local Skills = require(script.Parent.Skills)
local Advice = require(script.Parent.Advice)
local Goods = require(script.Parent.Goods)
local Packs = require(Shared:WaitForChild("Packs"))
local Mounts = require(Shared:WaitForChild("Mounts"))
local Homes = require(Shared:WaitForChild("Yard"))
local Market = require(script.Parent.Market)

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
local picking: { [string]: boolean }? = nil -- отпускают оптом: кого отметили
local going = false -- отметили и нажали «Отпустить»: видно, кто уйдёт, и можно передумать
local asked = 0 -- когда спросили «Отпустить их?»: окно может перерисоваться, пока игрок думает
local typed = "" -- недописанный код
local deal: any = nil -- яйцо, которое хотят открыть за Robux: сначала видно, кто в нём
local told: string? = nil -- сани, у которых знаки раскрыты словами
local timers: { () -> () } = {}
local builders: { [string]: (Frame, any) -> () } = {}
local LEFT = Enum.TextXAlignment.Left
local RIGHT = Enum.TextXAlignment.Right
local ask = Hud.ask
local refresh: () -> ()

local MID, MIDDLE = Vector2.new(0.5, 0), Vector2.new(0.5, 0.5)
-- Место внутри окна в его точках. big: телефон: карточки крупнее, на виду их меньше, остальное листается.
local big, W, H = false, 874, 478
-- Высокое содержимое на телефоне листается целиком.
function Windows.fold(b: Frame, tall: number): Frame
	if not big then
		return b
	end
	local list = Ui.scroll(b, UDim2.new(), UDim2.fromScale(1, 1))
	list.Name = "List"
	Ui.long(list, tall)
	return Ui.box(list, UDim2.new(), UDim2.new(1, -16, 0, tall))
end
local zoom = 1 -- во сколько раз окно крупнее общего масштаба
local home: Vector2? = nil -- откуда начать листать, пока игрок не листал сам
-- Ряды длинного списка. Сразу строятся те, что на виду, остальные по одному за кадр, не дальше SPARE рядов от края: сотни карточек за раз роняют кадр.
-- high: высота самого списка в точках окна. y считается от верхнего отступа.
type Row = { y: number, h: number, make: () -> (), done: boolean? }
local SPARE, OVER = 12, 24 -- OVER: на столько картинки и бирки вылезают за карточку
local function lazy(list: ScrollingFrame, high: number, rows: { Row })
	local last = rows[#rows]
	Ui.new("UIPadding", { PaddingTop = UDim.new(0, 10), PaddingBottom = UDim.new(0, 10), PaddingRight = UDim.new(0, 12) }, list)
	Ui.long(list, if last then last.y + last.h + 20 else 0)
	table.insert(timers, function()
		local real = list.AbsoluteSize.Y
		local top = list.CanvasPosition.Y * (if real > 0 then high / real else 1) - 10
		local from, to = math.huge, 0
		Ui.least(if big then zoom else nil)
		for i, row in rows do
			if row.y < top + high + OVER and row.y + row.h > top - OVER then
				from, to = math.min(from, i), i
				if not row.done then
					row.done = true
					row.make()
				end
			end
		end
		for i = 1, SPARE do
			local row = rows[to + i]
			if not row or row.done then
				row = rows[from - i]
			end
			if row and not row.done then
				row.done = true
				row.make()
				break
			end
		end
		Ui.least()
	end)
end
-- Сетка карточек одного размера. make ставит карточку на место at.
local function grid(list: ScrollingFrame, wide: number, high: number, cell: Vector2, gap: number, count: number, make: (i: number, at: UDim2) -> (), lead: number?) -- lead: сколько места сверху занято другим
	local cols = math.max(1, math.floor((wide - 12 + gap) / (cell.X + gap) + 0.01))
	local rows: { Row } = {}
	for first = 1, count, cols do
		local y = (lead or 0) + #rows * (cell.Y + gap)
		table.insert(rows, { y = y, h = cell.Y, make = function()
			for i = first, math.min(first + cols - 1, count) do
				make(i, UDim2.fromOffset((i - first) * (cell.X + gap), y))
			end
		end })
	end
	lazy(list, high, rows)
end
Windows.grid = grid -- и для окна админа
-- Карточка с лучами от предмета. at: где предмет.
local function card(parent: Instance, pos: UDim2, size: UDim2, color: Color3, at: UDim2?): ImageLabel
	local f = Ui.panel(parent, pos, size, color, nil, "card")
	Ui.rays(f, at or UDim2.fromScale(0.5, 0.36), 0.2)
	return f
end
-- Белая галка на зелёной плашке: есть, взято, надето.
local function tick(parent: Instance, pos: UDim2, px: number, color: Color3?): ImageLabel
	local f = Ui.panel(parent, pos, UDim2.fromOffset(px, px + 4), color or C.green, MIDDLE, "chip")
	Ui.pic(f, "check", UDim2.new(0.5, 0, 0.5, -2), UDim2.fromOffset(px * 0.62, px * 0.62), nil, MIDDLE)
	return f
end
-- Чернильная плитка: время, состояние. Нажать её нельзя.
local function tile(parent: Instance, text: string, pos: UDim2, size: UDim2, px: number): TextLabel
	local f = Ui.panel(parent, pos, size, Ui.INK, V2(0.5, 1))
	return Ui.text(f, text, UDim2.new(), UDim2.new(1, 0, 1, -5), px, { plain = true })
end
-- Цвет вещи: яйцо как его мир, остальное по смыслу.
local TINT = { coins = C.orange, treat = C.pink, tuft = C.slate, potion_speed = C.blue, potion_coins = C.orange, potion_luck = C.leaf }
local function tint(id: string): Color3
	return Ui.EGG[id] or TINT[id]
end
local function worldColor(zone: number): Color3
	return Ui.EGG[Eggs.forZone(zone)]
end

---------------------------------------------------------------------------
-- Питомцы
---------------------------------------------------------------------------
local goods = "" -- что было на карточках магазина, когда его строили
local kept: any = nil -- список питомцев: key (что на карточках), uids (по порядку), cards (кнопка по зверю), look (кто как отмечен), run (достраивает ряды)
local panel: ImageLabel?, tired: TextLabel? = nil, nil -- карточка выбранного и строка, сколько ему отдыхать
local function resting()
	if tired then
		tired.Text = L.t("drill_resting", L.time(((Workspace:GetAttribute("WindowEnds") :: number?) or 0) - Workspace:GetServerTimeNow()))
	end
end
local function petColor(pet: any): Color3
	return if pet.g then Ui.TIER[pet.g] else Ui.RANK[PetData.pets[pet.s].rarity]
end
-- Жёлтая карточка у выбранного, у прежнего снова своя.
local function paint(uid: string?)
	for _, id in { selected or "", uid or "" } do
		local made, pet = kept.cards[id], State.data.pets[id]
		if made and pet then
			made.set(if id == uid then C.yellow else petColor(pet))
		end
	end
	selected = uid
end
-- Карточка справа от списка вместо прежней.
local function aside(b: Frame, color: Color3): (ImageLabel, number)
	if panel then
		panel:Destroy()
	end
	local wide = if big then 420 else 316
	local side = Ui.panel(b, UDim2.new(1, 0, 0, 0), UDim2.new(0, wide, 1, 0), color, V2(1, 0), "card")
	side.Name = "Side"
	panel, tired = side, nil
	return side, wide
end
-- Кого оптом не отпускают: строка с причиной.
local function held(uid: string): string?
	local pet = State.data.pets[uid]
	return if not pet then "gone" elseif table.find(State.data.team, uid) then "drop_team" elseif PetData.bond(pet.s, pet.m) then "drop_bond" else nil
end
-- Отмеченные карточки жёлтые с красной галкой, те, кого не отпустить, серые. За кадр не больше 16: разом сотня карточек роняет кадр.
local function dress()
	local marks, left = picking, 16
	for _, uid in kept.uids do
		local made, pet = kept.cards[uid], State.data.pets[uid]
		if made and pet then
			local look = if not marks then nil elseif marks[uid] then "on" elseif held(uid) then "held" else nil
			if kept.look[uid] ~= look then
				kept.look[uid] = look
				made.set(if look == "on" or uid == selected then C.yellow elseif look then C.off else petColor(pet))
				made.frame.Pet.ImageTransparency = if look == "held" then 0.5 else 0
				local mark = made.frame:FindFirstChild("Picked")
				if mark then
					mark:Destroy()
				end
				if look == "on" then
					tick(made.frame, UDim2.new(1, -18, 0, 20), 36, C.red).Name = "Picked"
				end
				left -= 1
				if left == 0 then
					return
				end
			end
		end
	end
end
-- Отпустить оптом: быстрый набор и «Отпустить N», затем кто уйдёт и последнее слово.
local function bulk(b: Frame, data: any)
	local marks = picking :: { [string]: boolean }
	local side, wide = aside(b, C.slate)
	local list: { string } = {}
	local kinds: { { pet: any, count: number } }, seen: { [string]: { pet: any, count: number } } = {}, {}
	for _, uid in kept.uids do
		local pet = data.pets[uid]
		if marks[uid] and pet then
			table.insert(list, uid)
			local key = `{pet.s}:{pet.m}:{pet.g}`
			if not seen[key] then
				seen[key] = { pet = pet, count = 0 }
				table.insert(kinds, seen[key])
			end
			seen[key].count += 1
		end
	end
	local low, tall = if big then -16 else -22, if big then 62 else 74 -- нижний ряд кнопок
	local drop = L.t("drop_n", #list)
	if going then
		Ui.text(side, L.t("drop_sure"), UDim2.fromOffset(12, 10), UDim2.new(1, -24, 0, 40), 31)
		Ui.text(side, L.t("drop_ever"), UDim2.fromOffset(12, 48), UDim2.new(1, -24, 0, 28), 21)
		local size = Vector2.new(wide - 28, H - 84 - tall + low - 12)
		local cell = if big then 88 else 86
		local hold = Ui.scroll(side, UDim2.fromOffset(16, 82), UDim2.fromOffset(size.X, size.Y))
		grid(hold, size.X, size.Y, V2(cell, 92), 8, #kinds, function(i: number, at: UDim2)
			local kind = kinds[i]
			local f = Ui.panel(hold, at, UDim2.fromOffset(cell, 92), petColor(kind.pet), nil, "card")
			PetIcon.pet(f, kind.pet.s, kind.pet.m, UDim2.new(0.5, 0, 0, 38), UDim2.fromOffset(84, 84))
			if kind.count > 1 then
				Ui.text(f, "×" .. kind.count, UDim2.new(0, 4, 1, -34), UDim2.new(1, -10, 0, 26), 21, { align = RIGHT })
			end
		end)
		Ui.button(side, L.t("admin_no"), UDim2.new(0, 14, 1, low), UDim2.fromOffset(wide * 0.38 - 14, tall), C.blue, function()
			going = false
			Windows.rebuild()
		end, { anchor = V2(0, 1), px = 22 })
		local room = wide * 0.62 - 20
		Ui.button(side, drop, UDim2.new(1, -14, 1, low), UDim2.fromOffset(room, tall), C.red, function()
			if os.clock() - asked < 0.6 then
				return -- двойное нажатие: первая кнопка стояла на этом же месте
			end
			local got = ask("Pets.Delete", list)
			if got then
				picking, going = nil, false
				Hud.toast(L.t("drop_done", got.count))
				refresh()
			end
		end, { anchor = V2(1, 1), px = Ui.fitpx(drop, room - 28, 26, true) }).frame.Name = "Drop"
		return
	end
	Ui.text(side, L.t("drop_upto"), UDim2.fromOffset(12, 14), UDim2.new(1, -24, 0, 32), 25)
	-- Легендарных, тайных, ступенчатых, золотых и радужных быстрый набор не трогает: их отмечают руками. На телефоне кнопки в ряд.
	for i = 1, 3 do
		local name, step = L.name(PetData.RARITY[i]), (wide - 28 + 6) / 3
		Ui.button(side, name, if big then UDim2.fromOffset(14 + (i - 1) * step, 54) else UDim2.fromOffset(14, 54 + (i - 1) * 66), if big then UDim2.fromOffset(step - 6, 62) else UDim2.new(1, -28, 0, 60), Ui.RANK[i], function()
			for _, uid in kept.uids do
				local pet = State.data.pets[uid]
				local rarity = if pet then PetData.pets[pet.s].rarity else 0
				if rarity <= 3 and not pet.g and PetData.MUTATION[pet.m].order <= 2 and not held(uid) then
					marks[uid] = if rarity <= i then true else nil
				end
			end
			Windows.rebuild()
		end, { px = Ui.fitpx(name, if big then step - 34 else 260, 25, true) })
	end
	Ui.button(side, L.t("drop_none"), UDim2.fromOffset(14, if big then 128 else 264), UDim2.new(1, -28, 0, if big then 62 else 60), C.ink, function()
		table.clear(marks)
		Windows.rebuild()
	end, { px = 25 })
	Ui.button(side, drop, UDim2.new(0.5, 0, 1, low), UDim2.new(1, -28, 0, tall), if #list > 0 then C.red else C.off, function()
		if #list == 0 then
			Hud.toast(L.t("drop_who"))
			return
		end
		going, asked = true, os.clock()
		Windows.rebuild()
	end, { anchor = V2(0.5, 1), px = 32 }).frame.Name = "Drop"
end
-- Выбранный зверь: крупно, под ним всё, что с ним можно сделать.
local function details(b: Frame, data: any)
	if not selected then
		return
	end
	local uid = selected :: string
	local pet = data.pets[uid]
	local rarity = PetData.pets[pet.s].rarity
	-- Умения картинками: сначала свои, за ними то, что даёт ступень. Нажал на картинку, под ней написано, что она даёт.
	local skills = Skills.own(pet.s)
	if pet.m == "radiant" then
		table.insert(skills, 1, Skills.glow(pet.s))
	end
	local own = #skills
	if pet.g then
		table.move(Skills.of(pet.g), 1, 9, own + 1, skills)
	end
	local rich = #skills > 0
	local side, wide = aside(b, if pet.g and pet.g ~= "eternal" then Ui.TIER[pet.g] else Ui.RANK[rarity])
	-- На телефоне карточка ниже и шире: зверь слева, имя и бирки справа от него.
	Ui.rays(side, if big then UDim2.fromOffset(92, 80) else UDim2.fromScale(0.5, 0.21), 0.3)
	local level = PetData.level(pet.x)
	local size = if big then (if rich then 164 else 206) elseif rich then 162 else 238
	PetIcon.pet(side, pet.s, pet.m, if big then UDim2.fromOffset(if rich then 84 else 100, if rich then 72 else 96) else UDim2.new(0.5, 0, 0, if rich then 66 else 90), UDim2.fromOffset(size, size))
	local skillY, ageY, goY = if big then 158 else 150, if big then 206 else 234, if big then 246 else 286
	local tagX, tagY = if big then 190 else -8, if big then 56 else 12
	if pet.g then
		local tier = L.name(PetData.TIER[pet.g])
		Ui.tag(side, tier, UDim2.fromOffset(tagX, tagY + 40), 21, Ui.TIER[pet.g], nil, 3)
	end
	if rich then
		local line = Ui.text(side, "", UDim2.fromOffset(8, skillY + 24), UDim2.new(1, -16, 0, 24), 17)
		local shown: { any } = {}
		local step = (wide - 16) / #skills
		for i, skill in skills do
			local b: any
			local function show()
				for _, other in shown do
					other.set(Ui.INK)
				end
				b.set(C.green)
				line.Text = skill.text
				line.TextSize = Ui.fitpx(skill.text, wide - 20, 18, true)
			end
			b = Ui.button(side, "", UDim2.new(0.5, (i - (#skills + 1) / 2) * math.min(56, step), 0, skillY), UDim2.fromOffset(math.min(50, step - 4), 52), Ui.INK, show, { anchor = MIDDLE, pic = "octo" })
			Ui.sticker(b.frame, skill.pic, UDim2.new(0.5, 0, 0.5, -3), UDim2.fromOffset(math.min(48, step), math.min(48, step)))
			b.frame.Name = "Skill"
			table.insert(shown, b)
			if i == (if own > 0 then 1 else math.min(2, #skills)) then
				show()
			end
		end
	end
	Ui.tag(side, L.name(PetData.RARITY[rarity]), UDim2.fromOffset(tagX, tagY), 21, Ui.INK, nil, -5)
	if pet.m ~= "normal" then
		Ui.tag(side, L.name(PetData.MUTATION[pet.m]), UDim2.new(1, if big then -10 else 8, 0, if big then 58 else 12), 21, Color3.fromHex(PetData.MUTATION[pet.m].color), V2(1, 0), 5)
	end
	local name = L.name(PetData.pets[pet.s])
	Ui.text(side, name, if big then UDim2.fromOffset(186, 12) else UDim2.fromOffset(12, 198), if big then UDim2.new(1, -198, 0, 38) else UDim2.new(1, -24, 0, 36), Ui.fitpx(name, if big then 216 else 280, 31, true), { align = if big then LEFT else nil })
	-- Взросление: уровень и сколько осталось до следующего.
	local from, to = PetData.levelXp(level), PetData.levelXp(level + 1)
	Ui.text(side, L.t("age", level), UDim2.fromOffset(20, ageY), UDim2.fromOffset(180, 26), 21, { align = LEFT })
	Ui.text(side, L.t("pulls", L.num(Balance.pull(pet, Goods.edge(data)))), UDim2.new(1, -20, 0, ageY), UDim2.fromOffset(180, 26), 21, { anchor = V2(1, 0), align = RIGHT })
	local _, fill = Ui.bar(side, UDim2.new(0.5, 0, 0, ageY + (if big then 25 else 28)), UDim2.new(1, -40, 0, if big then 13 else 16), C.yellow, MID)
	fill.Size = UDim2.fromScale(if level >= PetData.MAX_LEVEL then 1 else math.clamp((pet.x - from) / (to - from), 0.03, 1), 1)
	-- Большая кнопка одна: зверя из запаса зовут в команду, того, кто уже в ней, тренируют. Остальное мельче, по две в ряд.
	local on = table.find(data.team, uid) ~= nil
	local grown, rested = Drill.grown(pet), Drill.rested(pet, (Workspace:GetAttribute("Window") :: number?) or 0)
	local ready = rested and not grown
	local function train()
		if not ready then
			Hud.toast(L.t(if grown then "drill_max" else "drill_tired"))
		elseif Hud.train_ then
			Hud.train_(uid)
		end
	end
	local function toggle()
		local got = ask("Team.Toggle", uid)
		if type(got) == "table" then -- мест не было: самый слабый уступил своё
			Hud.toast(L.t("team_swap", L.name(PetData.pets[got.out])))
		end
	end
	local acts: { { any } } = { if on then { L.t("unequip"), C.blue, toggle } else { L.t("train"), if ready then C.blue else C.off, train } }
	local treats = data.items.treat or 0
	if level < PetData.MAX_LEVEL and treats > 0 then
		table.insert(acts, { L.t("feed"), C.pink, function()
			if ask("Pets.Feed", uid) then
				Sound.play("feed")
			end
		end })
	end
	local same = 0
	for _, other in data.pets do
		if other.s == pet.s and other.m == pet.m then
			same += 1
		end
	end
	if PetData.after(pet.m) and same > 1 then
		table.insert(acts, { if same >= 4 then L.t("fuse") else L.t("fuse_have", same), if same >= 4 then C.violet else C.off, function()
			if same < 4 then
				Hud.toast(L.t("fuse_why"))
				return
			end
			local got = ask("Pets.Fuse", pet.s, pet.m)
			if got then
				selected = got.uid
				Hatch.show(got)
			end
		end })
	end
	local del: Ui.Button
	if not on and pet.m ~= "radiant" then -- сияющего не отпускают: такой же не вернётся
		table.insert(acts, { L.t(if doomed == uid then "sure" else "delete"), C.red, function()
			if doomed ~= uid then
				doomed = uid
				del.label.Text = L.t("sure")
				return
			end
			selected = nil
			ask("Pets.Delete", { uid })
		end })
	end
	-- Рядом вторая: позвать его и сесть верхом, где бы он ни гулял. У того, кто устал или вырос, под словом сказано.
	local goH = if big then 54 elseif #acts > 2 then 64 else 86
	local go = Ui.button(side, L.t(if on then "train" else "equip"), UDim2.fromOffset(14, goY), UDim2.new(0.58, -17, 0, goH), if ready or not on then C.green else C.off, if on then train else toggle, { px = 26 })
	if on and not ready then
		go.label.Size = UDim2.new(1, -28, 0.5, 4)
		local rest = Ui.text(go.label.Parent, L.t("drill_adult"), UDim2.fromScale(0, 0.5), UDim2.new(1, 0, 0.5, -2), if big then 18 else 21)
		if big then
			go.label.TextSize = 22
		end
		if not grown then
			tired = rest
			resting()
		end
	end
	local tame = Mounts.KIND[pet.s] ~= nil
	local under = Mounts.read(Env.player:GetAttribute("Mount") :: string?)
	Ui.button(side, L.t(if under and under.role == Homes.name(uid) then "mount_off" else "mount_on"), UDim2.new(1, -14, 0, goY), UDim2.new(0.42, -17, 0, goH), if tame then C.violet else C.off, function()
		if not tame then
			Hud.toast(L.t("mount_soon"))
		elseif Hud.ride then
			Hud.ride(uid)
		end
	end, { anchor = V2(1, 0), px = 26 }).frame.Name = "Ride"
	for i, act in acts do
		local alone = i == #acts and i % 2 == 1
		local at = UDim2.new(if i % 2 == 1 then 0 else 0.5, if i % 2 == 1 then 14 else 4, 0, if #acts > 2 then 354 + (i - 1) // 2 * 56 else 380)
		local room = UDim2.new(if alone then 1 else 0.5, if alone then -28 else -18, 0, if #acts > 2 then 54 else 72)
		local step = (wide - 28 + 6) / #acts
		if big then -- одним рядом
			at = UDim2.fromOffset(14 + (i - 1) * step, 303)
			room = UDim2.fromOffset(step - 6, 48)
		end
		local made = Ui.button(side, act[1], at, room, act[2], act[3], { px = Ui.fitpx(act[1], if big then step - 26 else 118, 23, true) })
		if big then
			made.label.Position, made.label.Size = UDim2.fromOffset(4, 0), UDim2.new(1, -8, 1, 0)
		end
		if act[2] == C.red then
			del = made
		elseif act[2] == C.pink then
			-- Сколько вкусняшек есть.
			made.label.TextXAlignment, made.label.Position, made.label.Size = LEFT, UDim2.fromOffset(12, 0), UDim2.new(1, -66, 1, 0)
			made.label.TextSize = Ui.fitpx(act[1], if big then step - 62 else 64, 23, true)
			Ui.sticker(made.frame, "treat", UDim2.new(1, if big then -24 else -30, 0.4, 0), UDim2.fromOffset(if big then 44 else 54, if big then 44 else 54))
			Ui.text(made.frame, "×" .. treats, UDim2.new(1, -8, 1, -30), UDim2.fromOffset(60, 24), 19, { anchor = V2(1, 0), align = RIGHT })
		end
	end
end

local TEAM_ROW = 5
function builders.pets(b: Frame, data: any)
	local uids: { string } = {}
	for uid: any in data.pets do
		table.insert(uids, uid)
	end
	local inTeam = {}
	for _, uid in data.team do
		inTeam[uid] = true
	end
	local strong, low = Goods.edge(data)
	table.sort(uids, function(x: string, y: string): boolean
		if inTeam[x] ~= inTeam[y] then
			return inTeam[x] == true
		end
		local a, c = data.pets[x], data.pets[y]
		local pa, pc = Balance.pull(a, strong, low), Balance.pull(c, strong, low)
		return if pa == pc then x < y else pa > pc
	end)
	if picking then
		for uid in picking do
			if held(uid) then
				picking[uid] = nil
			end
		end
	elseif not selected or not data.pets[selected] then
		selected = uids[1]
	end
	local wide = if big then 420 else 316 -- карточка выбранного
	-- Список тот же, если ни одна карточка не изменилась: выбор зверя и чужие новости его не трогают.
	local window = (Workspace:GetAttribute("Window") :: number?) or 0
	local parts = { tostring(L.ru) }
	for _, uid in uids do
		local pet = data.pets[uid]
		table.insert(parts, `{uid}:{pet.s}:{pet.m}:{pet.x}:{pet.g}:{inTeam[uid]}:{Drill.rested(pet, window)}`)
	end
	table.insert(parts, tostring(data.slots))
	local key = table.concat(parts, ",")
	local same = kept and kept.key == key
	-- Сверху команда: сколько мест, столько и плиток, по пять в ряд. Под ней запас. Листаются вместе: плиткам не надо ужиматься.
	local mates, room = #data.team, W - wide - 12
	local slotH = if big then 108 else 116
	local crewH = math.ceil(data.slots / TEAM_ROW) * (slotH + 10)
	local lead = crewH + 62 -- где начинаются плитки запаса
	if not same then
		if kept then
			kept.list:Destroy()
		end
		local list = Ui.scroll(b, UDim2.fromOffset(0, 46), UDim2.new(1, -wide - 12, 1, -46))
		kept = { key = key, uids = uids, cards = {}, look = {}, list = list, strip = Ui.box(list, UDim2.new(), UDim2.fromOffset(room - 12, crewH)) }
		kept.list.Name, kept.strip.Name = "List", "Strip"
	end
	local list = kept.list
	local function show()
		Ui.least(if big then zoom else nil)
		if picking then
			bulk(b, State.data)
		else
			details(b, State.data)
		end
		Ui.least()
	end
	-- В ряду четверо.
	local cell, high = (room - 12 - 30) / 4, if big then 130 else 148
	-- Строка и кнопки, они прижаты к правому краю.
	local x, on = room - 12, b
	local function top(text: string, width: number, color: Color3, act: () -> ()): Ui.Button
		local made = Ui.button(on, text, UDim2.fromOffset(x, 0), UDim2.fromOffset(width, 48), color, act, { anchor = V2(1, 0), px = Ui.fitpx(text, width - 16, 23, true) })
		made.label.Position, made.label.Size = UDim2.fromOffset(6, 0), UDim2.new(1, -12, 1, 0)
		x -= width + 6
		return made
	end
	local function say(line: string)
		Ui.text(on, line, UDim2.fromOffset(4, 0), UDim2.fromOffset(x - 8, 46), Ui.fitpx(line, x - 8, 27, true), { align = LEFT })
	end
	-- Зелёная, пока упряжку можно собрать сильнее.
	local crew, all = {}, {}
	for i, uid in uids do
		all[i] = data.pets[uid]
		if i <= mates then
			table.insert(crew, data.pets[uid])
		end
	end
	local better = {}
	for i, at in Balance.best(all, data.slots) do
		better[i] = all[at]
	end
	top(L.t("best_team"), 156, if #better > #crew or Balance.teamPower(better) > Balance.teamPower(crew) * 1.0001 then C.green else C.off, function()
		ask("Team.Best")
	end)
	say(L.t("in_harness", mates, data.slots))
	if kept.mid then
		kept.mid:Destroy()
	end
	x, on = room - 12, Ui.box(list, UDim2.fromOffset(0, crewH + 2), UDim2.fromOffset(room - 12, 50))
	kept.mid = on
	if picking then
		top(L.t("back"), 142, C.slate, function()
			picking, going = nil, false
			Windows.rebuild()
		end)
		say(L.t("drop_who"))
	else
		-- Соединять и отпускать новичку ещё некого.
		if #uids >= 4 then
			top(L.t("delete"), 122, C.slate, function()
				picking, doomed = {}, nil
				paint(nil)
				Windows.rebuild()
			end).frame.Name = "Bulk"
			top(L.t("fuse_all"), 142, C.violet, function()
				local got = ask("Pets.FuseAll")
				if got then
					Hatch.show(got.best) -- сцена прячет все экраны: сообщение ждёт её конца
					Hud.toast(L.t("fused", got.count))
				end
			end)
		end
		say(L.t("spare", #uids - mates))
	end
	if same then
		table.insert(timers, kept.run)
		paint(selected)
	else
		-- Плитка зверя: кто это и сила. Остальное на карточке справа.
		local function put(on: Instance, i: number, at: UDim2, w: number, h: number)
			local uid = uids[i]
			local pet = data.pets[uid]
			local made = Ui.button(on, "", at, UDim2.fromOffset(w, h), if uid == selected then C.yellow else petColor(pet), function()
				doomed = nil
				if picking then
					local why = held(uid)
					if why then
						Hud.toast(L.t(why))
						return
					end
					picking[uid], going = if picking[uid] then nil else true, false
				else
					paint(uid)
				end
				show()
			end, { pic = "card", quiet = true })
			kept.cards[uid] = made
			local f = made.frame
			f.LayoutOrder = i;
			(Ui.rays(f, UDim2.fromScale(0.5, 0.4), 0.2).Parent :: Frame).ZIndex = 0
			local size = math.min(w, h) + 4
			PetIcon.pet(f, pet.s, pet.m, UDim2.new(0.5, 0, 0, h * 0.42), UDim2.fromOffset(size, size)).ZIndex = 0
			local power = L.num(Balance.pull(pet, strong, low))
			Ui.text(f, power, UDim2.new(0, 2, 1, -38), UDim2.new(1, -4, 0, 32), Ui.fitpx(power, w - 10, 26, true))
			if pet.g and on == list then -- в команде плитки низкие, бирка закрыла бы зверя
				local text = L.name(PetData.TIER[pet.g])
				Ui.tag(f, text, UDim2.new(0.5, 0, 0, 4), Ui.fitpx(text, w - 28, 17, true), Ui.TIER[pet.g], MIDDLE, -3)
			end
		end
		local step = (room - 12 + 6) / TEAM_ROW
		for i = 1, data.slots do
			local at = UDim2.fromOffset((i - 1) % TEAM_ROW * step, (i - 1) // TEAM_ROW * (slotH + 10))
			if i <= mates then
				put(kept.strip, i, at, step - 6, slotH)
			else -- пустое место зовёт сильнейшего из запаса, а если никого нет, к яйцам
				local free = Ui.button(kept.strip, "+", at, UDim2.fromOffset(step - 6, slotH), C.slate, function()
					local first = kept.uids[#State.data.team + 1]
					if first then
						ask("Team.Toggle", first)
					else
						Windows.open("nests")
					end
				end, { pic = "card", px = 52 })
				free.frame.Name = "Empty"
			end
		end
		if #uids == mates then
			Ui.text(list, L.t("spare_none"), UDim2.fromOffset(8, lead), UDim2.new(1, -20, 0, 64), 25, { color = Ui.DIM })
		end
		grid(list, room, H - 46, V2(cell, high), 10, #uids - mates, function(i: number, at: UDim2)
			put(list, mates + i, at, cell, high)
		end, lead)
		if #uids == mates then
			Ui.long(list, lead + 84)
		end
		kept.run = timers[#timers]
	end
	table.insert(timers, resting)
	table.insert(timers, dress)
	show()
end

---------------------------------------------------------------------------
-- Гнёзда
---------------------------------------------------------------------------
local function pay(parent: Instance, cost: number, have: number, pos: UDim2, size: UDim2, px: number, act: () -> ()): Ui.Button
	return Ui.button(parent, L.num(cost), pos, size, if have >= cost then C.green else C.off, act, { anchor = V2(0.5, 1), px = px, coin = true })
end

-- Что ещё бывает у зверя сверх вида: окрас строкой, ступени плашками. Возвращает низ.
local function extras(hold: Frame, x0: number, span: number, y: number, luck: number): number
	local boost = math.max(luck, Weather.of((Workspace:GetAttribute("Window") :: number?) or 0).mutation)
	local coats, rest = {}, 1 -- бросок идёт от редкого окраса к частому: при большой удаче частому достаётся остаток
	for i = #PetData.MUTATION_ORDER, 2, -1 do
		local coat = PetData.MUTATION[PetData.MUTATION_ORDER[i]]
		local share = math.min(rest, coat.chance * boost)
		rest -= share
		table.insert(coats, 1, `{L.name(coat)} {L.percent(share * 100)}`)
	end
	local text = L.t("tier_odds", table.concat(coats, ", "))
	Ui.text(hold, text, UDim2.fromOffset(x0 + 2, y), UDim2.fromOffset(span - 14, 22), Ui.fitpx(text, span - 20, 17), { align = LEFT })
	local tall = if big then 58 else 38
	for i, id in PetData.TIER_ORDER do
		local chip = Ui.panel(hold, UDim2.fromOffset(x0 + (i - 1) % 4 * span / 4, y + 23 + (i - 1) // 4 * tall), UDim2.fromOffset(span / 4 - 11, tall - 2), Ui.TIER[id], nil, "plank")
		local tier = L.name(PetData.TIER[id])
		local dark = if id == "eternal" then Ui.INK else nil
		Ui.text(chip, tier, UDim2.fromOffset(4, if big then 3 else -1), UDim2.new(1, -8, 0, if big then 25 else 19), Ui.fitpx(tier, 115, 16), { color = dark, plain = dark ~= nil })
		local odd = L.t("tier_odd", L.far(1 / (PetData.TIER[id].chance * luck) + 0.5))
		Ui.text(chip, odd, UDim2.fromOffset(4, if big then 26 else 15), UDim2.new(1, -8, 0, if big then 24 else 18), Ui.fitpx(odd, 115, 15), { color = dark, plain = dark ~= nil })
	end
	return y + 23 + tall * 2
end
-- Страница перед покупкой, где решает случай: слева вещь, справа шансы, внизу «Назад» и цена. На телефоне шансы листаются, кнопки стоят на месте.
-- fill рисует шансы и возвращает их высоту.
local function chances(b: Frame, pic: string, color: Color3, name: string, luck: number, back: () -> (), fill: (Frame, number, number) -> number): TextLabel
	local left = card(b, UDim2.fromOffset(5, 12), UDim2.new(0, 280, 1, -20), color, UDim2.fromScale(0.5, 0.36))
	Ui.sticker(left, pic, UDim2.new(0.5, 0, 0, if big then 104 else 150), UDim2.fromOffset(if big then 230 else 320, if big then 230 else 320)).Rotation = -4
	Ui.text(left, name, UDim2.new(0, 14, 1, -154), UDim2.new(1, -28, 0, 44), Ui.fitpx(name, 240, 34, true))
	if luck > 1 then
		Ui.tag(left, L.t("luck", L.num(luck)), UDim2.fromOffset(-6, 6), 22, C.leaf, nil, -4)
	end
	local note = tile(left, "", UDim2.new(0.5, 0, 1, -22), UDim2.new(1, -40, 0, 64), 34)
	local hold, x0, span = b, 300, 570
	if big then
		local list = Ui.scroll(b, UDim2.fromOffset(300, 0), UDim2.new(1, -300, 1, -88))
		list.Name = "List"
		hold, x0, span = Ui.box(list, UDim2.new(), UDim2.new(1, -16, 0, 424)), 0, W - 316
	end
	local tall = fill(hold, x0, span)
	if big then
		hold.Size = UDim2.new(1, -16, 0, tall)
		Ui.long(hold.Parent :: ScrollingFrame, tall)
	end
	Ui.button(b, L.t("back"), UDim2.new(0, 300, 1, -4), UDim2.fromOffset(170, 78), C.slate, back, { anchor = V2(0, 1), px = 28 })
	return note
end
-- Кто выйдет из яйца.
local function inside(egg: any, luck: number): (Frame, number, number) -> number
	return function(hold: Frame, x0: number, span: number): number
		local odds = Eggs.odds(egg, luck)
		local cols = math.ceil(#odds / 2)
		for i, row in odds do
			local x, y = (i - 1) % cols, (i - 1) // cols
			local pet = PetData.pets[row.id]
			local f = card(hold, UDim2.fromOffset(x0 + x * span / cols, 12 + y * 138), UDim2.fromOffset(span / cols - 12, 130), Ui.RANK[pet.rarity], UDim2.fromScale(0.3, 0.42))
			PetIcon.pet(f, row.id, "normal", UDim2.new(0.31, 0, 0, 48), UDim2.fromOffset(118, 118))
			Ui.text(f, L.percent(row.chance), UDim2.fromScale(0.56, 0.2), UDim2.fromScale(0.42, 0.3), if cols > 2 then 25 else 34)
			Ui.text(f, L.name(pet), UDim2.new(0, 8, 1, -38), UDim2.new(1, -16, 0, 30), Ui.fitpx(L.name(pet), span / cols - 36, 23, true))
		end
		return extras(hold, x0, span, 283, luck)
	end
end
-- Перед покупкой «Сразу»: чьё это яйцо и кто из него выйдет, с шансами.
local function egg(b: Frame, data: any, nest: any)
	local luck = data.luck * Eggs.eggs[nest.egg].luck
	local time = chances(b, nest.egg, Ui.EGG[nest.egg], L.name(Eggs.eggs[nest.egg]), luck, function()
		Windows.deal(nil)
	end, inside(Eggs.of(nest.egg, Zones.indexAt(data.best)), luck))
	table.insert(timers, function()
		local wait = nest.at - Workspace:GetServerTimeNow()
		time.Text = L.time(wait)
		if wait <= 0 then
			task.defer(refresh) -- дождались: дальше открывают даром
		end
	end)
	local buy = Ui.button(b, L.t("hatch_now"), UDim2.new(0, 482, 1, -4), UDim2.fromOffset(376, 86), C.yellow, function()
		if ask("Nest.Skip", deal.i) then
			Hud.buy("SkipHatch")
		end
	end, { anchor = V2(0, 1), px = 36, align = LEFT })
	buy.label.Position, buy.right.Position = UDim2.fromOffset(28, 0), UDim2.fromOffset(0, 0)
	Hud.price("SkipHatch", buy.right)
end

-- Шансы товара key или яйца торговца. slot: место у торговца, window: его товары.
local odds: any = nil
local spot: Vector2? = nil -- докуда был пролистан магазин: туда же и вернуть
local function turn(to: any): Vector2?
	local list = body and body:FindFirstChild("List")
	local at = if list and list:IsA("ScrollingFrame") then list.CanvasPosition else nil
	if list and not kept then
		list:Destroy() -- у страницы шансов своя прокрутка
	end
	odds = to
	Windows.rebuild()
	return at
end
function Windows.gamble(key: string, slot: number?)
	spot = turn({ key = key, slot = slot, window = Workspace:GetAttribute("Window") })
end
local function leave()
	turn(nil)
	local list = body and body:FindFirstChild("List")
	if spot and list and list:IsA("ScrollingFrame") then
		list.CanvasPosition = spot
	end
end
local function chips(hold: Frame, x0: number, span: number, y: number, head: string, rows: { { any } }): number
	Ui.text(hold, head, UDim2.fromOffset(x0 + 2, y), UDim2.fromOffset(span - 14, 24), 20, { align = LEFT })
	local tall = if big then 48 else 34
	for i, row in rows do
		local chip = Ui.panel(hold, UDim2.fromOffset(x0 + (i - 1) % 3 * span / 3, y + 25 + (i - 1) // 3 * tall), UDim2.fromOffset(span / 3 - 11, tall - 3), row[3], nil, "plank")
		local text = `{row[1]} {L.percent(row[2])}`
		Ui.text(chip, text, UDim2.fromOffset(4, 0), UDim2.new(1, -8, 1, -4), Ui.fitpx(text, span / 3 - 24, if big then 21 else 17, true))
	end
	return y + 25 + math.ceil(#rows / 3) * tall
end
-- Новая трасса: дикие звери, погода и торговец.
local function track(data: any): (Frame, number, number) -> number
	return function(hold: Frame, x0: number, span: number): number
		local zone = math.max(2, data.world)
		Ui.text(hold, L.t("odds_wild", L.t("z_" .. Zones.list[zone].id)), UDim2.fromOffset(x0 + 2, 6), UDim2.fromOffset(span - 14, 24), 20, { align = LEFT })
		for i = 1, #Track.CHANCE + 1 do
			local chance = Track.CHANCE[i]
			local f = card(hold, UDim2.fromOffset(x0 + (i - 1) * span / 5, 32), UDim2.fromOffset(span / 5 - 9, 118), if chance then Ui.RANK[i] else C.slate)
			local id = nil
			for _, pet in PetData.order do
				if chance and PetData.pets[pet].zone == zone and PetData.pets[pet].rarity == i then
					id = pet
				end
			end
			if id then
				PetIcon.pet(f, id, "normal", UDim2.new(0.5, 0, 0, 40), UDim2.fromOffset(84, 84), not Hud.knows(data, id))
			end
			Ui.text(f, L.percent(if chance then chance * Track.SHOWS else 100 - 100 * Track.SHOWS), UDim2.new(0, 4, 1, -52), UDim2.new(1, -8, 0, 26), 22)
			local name = if chance then L.name(PetData.RARITY[i]) else L.t("odds_empty")
			Ui.text(f, name, UDim2.new(0, 4, 1, -29), UDim2.new(1, -8, 0, 20), Ui.fitpx(name, span / 5 - 24, 16))
		end
		Ui.text(hold, L.t("odds_rest"), UDim2.fromOffset(x0 + 2, 152), UDim2.fromOffset(span - 14, 22), Ui.fitpx(L.t("odds_rest"), span - 20, 17), { align = LEFT })
		local sky, trade = {}, {}
		for _, row in Weather.list do
			table.insert(sky, { L.name(row), row.weight, C.blue })
		end
		local y = chips(hold, x0, span, 178, L.t("odds_sky"), sky)
		for _, id in { "potion_speed", "potion_coins", "potion_luck" } do
			table.insert(trade, { L.t(id), 100 / 3, tint(id) })
		end
		for _, kind in { "egg_next", "egg_yeti" } do
			local id = Merchant.offer({ kind = kind, stock = 1, runs = 1 }, data.best, data.rebirths)
			table.insert(trade, { L.item(id), (if kind == "egg_next" then Merchant.RARE.egg_next else Merchant.RARE.egg_yeti) * 100, Ui.EGG[id] })
		end
		table.insert(trade, { L.t("treat"), 100 - (Merchant.RARE.egg_next + Merchant.RARE.egg_yeti) * 100, C.pink })
		y = chips(hold, x0, span, y + 4, L.t("odds_trade"), trade)
		return if big then extras(hold, x0, span, y + 6, data.luck) else y
	end
end
-- Рисует страницу шансов. Нет её или товар уже сменился: вернёт false.
local function gambled(b: Frame, data: any): boolean
	local o = odds
	if not o then
		return false
	end
	local zone = Zones.indexAt(data.best)
	if o.slot then
		local window = (Workspace:GetAttribute("Window") :: number?) or 0
		local good = Merchant.goods(window)[o.slot]
		if window ~= o.window or good.stock <= ((data.sold[o.slot] :: number?) or 0) then
			odds = nil
			return false
		end
		local id, cost = Merchant.offer(good, data.best, data.rebirths)
		local note = chances(b, id, Ui.EGG[id], L.item(id), data.luck, leave, inside(Eggs.of(id, zone), data.luck))
		note.Text = "×" .. good.stock
		pay(b, cost, data.coins, UDim2.new(0, 670, 1, -4), UDim2.fromOffset(376, 86), 36, function()
			local got = ask("Trade.Buy", o.slot)
			if got then
				Sound.play("buy")
				Hud.toast("+1 " .. L.item(got.item))
				leave()
			end
		end)
		return true
	end
	local note: any = nil
	if o.key == "YetiEvent" then
		local id = Eggs.fit("egg_yeti", zone)
		note = chances(b, id, Ui.EGG[id], L.item(id), data.luck, leave, inside(Eggs.of(id, zone), data.luck))
		local text = L.t("yeti_how", L.far(Balance.YETI_RIDE))
		note.Text, note.TextSize = text, 22
	else
		note = chances(b, o.key, C.violet, L.name(Products.products[o.key]), 1, leave, track(data))
		table.insert(timers, function()
			note.Text = L.time(((Workspace:GetAttribute("WindowEnds") :: number?) or 0) - Workspace:GetServerTimeNow())
		end)
	end
	local buy = Ui.button(b, L.t("buy"), UDim2.new(0, 482, 1, -4), UDim2.fromOffset(376, 86), C.yellow, function()
		if Hud.buy(o.key) then
			leave()
		end
	end, { anchor = V2(0, 1), px = 36, align = LEFT })
	buy.label.Position, buy.right.Position = UDim2.fromOffset(28, 0), UDim2.fromOffset(0, 0)
	Hud.price(o.key, buy.right)
	return true
end

function Windows.deal(i: number?)
	deal = if i then { i = i, at = State.data.nests[i].at } else nil
	Windows.rebuild()
end

function builders.nests(b: Frame, data: any)
	local chosen = deal and data.nests[deal.i]
	if chosen and chosen.at == deal.at and chosen.at > Workspace:GetServerTimeNow() then
		egg(b, data, chosen)
		return
	end
	deal = nil
	local cols = 3
	local tall = big or data.nestSlots <= 3
	local h = if big then H - 62 elseif tall then 376 else 200
	local hold = b
	if big and data.nestSlots > 3 then
		local list = Ui.scroll(b, UDim2.new(), UDim2.new(1, 0, 1, -40))
		list.Name = "List"
		local tall = 20 + math.ceil(data.nestSlots / cols) * (h + 16)
		Ui.long(list, tall)
		hold = Ui.box(list, UDim2.new(), UDim2.new(1, -14, 0, tall))
	end
	for i = 1, data.nestSlots do
		local x, y = (i - 1) % cols, math.floor((i - 1) / cols)
		local nest = data.nests[i]
		local card = Ui.panel(hold, UDim2.new((x + 0.5) / cols, 0, 0, 20 + y * (h + 16)), UDim2.new(1 / cols, -14, 0, h), if nest then Ui.EGG[nest.egg] else C.slate, MID, "card")
		if not nest then
			Ui.sticker(card, "nest", UDim2.new(0.5, 0, 0, h * 0.33), UDim2.fromOffset(h * 0.62, h * 0.62)).ImageTransparency = 0.45
			Ui.text(card, L.t("empty_nest"), UDim2.new(0, 22, 0.62, 0), UDim2.new(1, -44, 0.3, 0), 20, { wrap = true })
			continue
		end
		Ui.rays(card, if tall then UDim2.fromScale(0.5, 0.36) else UDim2.fromScale(0.27, 0.36), 0.2)
		local size = if big then 210 elseif tall then 276 else 160
		local view = Ui.sticker(card, nest.egg, if tall then UDim2.new(0.5, 0, 0, if big then 86 else 112) else UDim2.fromOffset(78, 48), UDim2.fromOffset(size, size))
		local name = L.name(Eggs.eggs[nest.egg])
		if tall then
			Ui.text(card, name, UDim2.fromOffset(14, h - 126), UDim2.new(1, -28, 0, 40), Ui.fitpx(name, 240, 31, true))
		else
			Ui.text(card, name, UDim2.fromOffset(150, 20), UDim2.new(1, -164, 0, 52), Ui.fitpx(name, 116, 22), { wrap = true, align = LEFT, top = true })
		end
		local ready = Ui.tag(card, L.t("ready"), if tall then UDim2.new(1, -8, 0, 20) else UDim2.fromOffset(150, 78), if tall then 21 else 18, C.red, if tall then V2(1, 0.5) else V2(0, 0), -4)
		local canPay = Env.player:GetAttribute("PaidRandomAllowed") ~= false and Hud.sold("SkipHatch")
		local open = Ui.button(card, L.t("hatch"), UDim2.new(0.5, 0, 1, -20), UDim2.new(1, -30, 0, 56), C.green, function()
			local got = ask("Nest.Open", i)
			if got then
				Hatch.show(got)
			end
		end, { anchor = V2(0.5, 1), px = 28 })
		local clock = Ui.panel(card, UDim2.new(0, 15, 1, -20), if canPay then UDim2.fromOffset(92, 56) else UDim2.new(1, -30, 0, 56), Ui.INK, V2(0, 1), "plank")
		local time = Ui.text(clock, "", UDim2.new(), UDim2.new(1, 0, 1, -6), 24, { plain = true })
		local skip = Ui.button(card, L.t("hatch_now"), UDim2.new(1, -15, 1, -20), UDim2.new(1, -128, 0, 56), C.yellow, function()
			Windows.deal(i)
		end, { anchor = V2(1, 1), px = 21, align = LEFT })
		Hud.price("SkipHatch", skip.right)
		table.insert(timers, function()
			local left = nest.at - Workspace:GetServerTimeNow()
			local done = left <= 0
			time.Text = if done then "" else L.time(left)
			open.frame.Visible, ready.Visible = done, done
			skip.frame.Visible, clock.Visible = not done and canPay, not done
			view.Rotation = if done then math.sin(os.clock() * 14) * 7 else -4
		end)
	end
	if data.nestSlots <= 3 and Hud.sold("Nests") then
		local more = Ui.button(b, L.name(Products.passes.Nests), UDim2.new(1, -7, 1, -2), UDim2.fromOffset(300, 54), C.yellow, function()
			Hud.buy("Nests")
		end, { anchor = V2(1, 1), px = 22, align = LEFT })
		Hud.price("Nests", more.right)
	end
	-- Через сколько яиц редкий, эпический и легендарный выйдут наверняка.
	local x = 8
	local line = Ui.text(b, L.t("sure_by"), UDim2.new(0, x, 1, -34), UDim2.fromOffset(400, 32), 21, { align = LEFT })
	x += Ui.wide(line.Text, line.TextSize) + 16
	for i = #Balance.PITY, 1, -1 do
		local p = Balance.PITY[i]
		local text = L.t("sure_in", L.name(PetData.RARITY[p.rarity]), math.max(1, p.every - (data.pity[i] or 0)))
		Ui.text(b, text, UDim2.new(0, x, 1, -34), UDim2.fromOffset(400, 32), 21, { align = LEFT, color = Ui.RANK[p.rarity]:Lerp(Ui.WHITE, 0.55) })
		x += Ui.wide(text, 21) + 18
	end
	if not tall then
		Ui.text(b, L.t("luck", L.num(data.luck)), UDim2.new(1, -8, 1, -34), UDim2.fromOffset(300, 32), 21, { align = RIGHT, anchor = V2(1, 0), color = C.yellow })
	end
end

---------------------------------------------------------------------------
-- Мастерская
---------------------------------------------------------------------------
-- Кнопка с ценой в монетах: зелёная, когда хватает.
-- Зелья: сколько есть, что делает, сколько ещё действует. Пустую бутылку берут у торговца.
function builders.potions(b: Frame, data: any)
	local tall = H - (if big then 62 else 78)
	local size = math.min(250, (tall - 150) * 1.16)
	for i, key in { "speed", "coins", "luck" } do
		local id = "potion_" .. key
		local count = data.items[id] or 0
		local on = (data.boosts[key] or 0) > Workspace:GetServerTimeNow()
		local f = card(b, UDim2.new((i - 1) / 3, 5, 0, 12), UDim2.new(1 / 3, -12, 0, tall), if on or count > 0 then tint(id) else C.slate, UDim2.new(0.5, 0, 0, size * 0.46))
		f.Name = id
		local view = Ui.sticker(f, id, UDim2.new(0.5, 0, 0, size * 0.46), UDim2.fromOffset(size, size))
		view.ImageTransparency = if on or count > 0 then 0 else 0.5
		Ui.tag(f, "×" .. count, UDim2.new(1, -8, 0, 12), 28, Ui.INK, V2(1, 0), 5)
		local clock = Ui.tag(f, "00:00", UDim2.fromOffset(6, 12), 25, C.yellow, nil, -4)
		local time = clock:FindFirstChildOfClass("TextLabel") :: TextLabel
		Ui.text(f, L.t(id), UDim2.new(0, 10, 1, -146), UDim2.new(1, -20, 0, 34), Ui.fitpx(L.t(id), W / 3 - 40, 30, true))
		Ui.text(f, L.t("st_" .. id), UDim2.new(0, 10, 1, -112), UDim2.new(1, -20, 0, 28), Ui.fitpx(L.t("st_" .. id), W / 3 - 40, 21, true), { color = C.yellow })
		if count > 0 then
			Ui.button(f, L.t("use"), UDim2.new(0.5, 0, 1, -18), UDim2.new(1, -30, 0, 60), C.green, function()
				if ask("Potion.Use", id) then
					Sound.play("buy")
				end
			end, { anchor = V2(0.5, 1), px = 30 })
		else
			Ui.button(f, L.t("trade"), UDim2.new(0.5, 0, 1, -18), UDim2.new(1, -30, 0, 60), C.blue, function()
				Windows.open("trade")
			end, { anchor = V2(0.5, 1), px = 26 })
		end
		table.insert(timers, function()
			local left = (data.boosts[key] or 0) - Workspace:GetServerTimeNow()
			clock.Visible = left > 0
			time.Text = if left > 0 then L.time(left) else ""
			if on and left <= 0 then
				task.defer(Windows.rebuild) -- кончилось при открытом окне
				on = false
			end
			view.Rotation = if left > 0 then math.sin(os.clock() * 3) * 5 else 0
		end)
	end
	Ui.text(b, L.t("potion_stop"), UDim2.new(0, 8, 1, if big then -42 else -48), UDim2.new(1, -400, 0, 36), Ui.fitpx(L.t("potion_stop"), W - 410, 23, true), { align = LEFT })
	if Hud.sold("Potions") then
		local more = Ui.button(b, L.t("w_Potions"), UDim2.new(1, -7, 1, -2), UDim2.fromOffset(380, 54), C.yellow, function()
			Hud.buy("Potions")
		end, { anchor = V2(1, 1), px = 21, align = LEFT })
		Hud.price("Potions", more.right)
	end
end

-- Окно «Прокачка»: слева картинка, справа ряд блоков, купил и закрасился следующий. Порядок строк и цвета.
local STEPS: { { any } } = { { "tread", C.violet }, { "runners", C.orange }, { "sled", C.gold }, { "magnet", C.red }, { "nitro", C.leaf } }
-- Сколько блоков закрашено и сколько всего.
local function steps(data: any, id: string): (number, number)
	if id == "tread" then
		return data.tread, #Balance.treadmills
	elseif id == "sled" then
		local all = 0
		for _, sled in Balance.sledList do
			all = math.max(all, sled.tier)
		end
		return Balance.bestSled(data.sleds).tier, all
	end
	return data.up[id] or 0, Balance.upgrades[id].max
end
Windows.now = os.clock -- проверки подставляют своё время
local grown: { [string]: number } = {} -- когда строка выросла: окно за это время могло перестроиться, отклик продолжается
-- Куплено: сани (или что там на строке) приседают, рвутся вперёд носом вверх и откатываются на место, строка вздрагивает, новое число вырастает.
local function rejoice(f: GuiObject, pic: GuiObject, value: TextLabel, since: number)
	local rest, size = pic.Position, Ui.scale(pic)
	local big, was = Ui.scale(value), value.TextColor3
	f.ZIndex, pic.ZIndex, value.ZIndex = 3, 4, 4
	table.insert(timers, function()
		local t = Windows.now() - since
		if t > 1.5 then
			pic.Position, pic.Rotation, size.Scale, f.Rotation, big.Scale, value.TextColor3 = rest, -4, 1, 0, 1, was
			return
		end
		local crouch = math.sin(math.clamp(t / 0.16, 0, 1) * math.pi)
		local u = math.max(0, t - 0.13)
		local rush = if u < 0.16 then 1 - (1 - u / 0.16) ^ 3 else math.exp(-5 * (u - 0.16)) * math.cos((u - 0.16) * 13)
		if t < 0.13 then
			rush = 0
		end
		pic.Position = rest + UDim2.fromOffset(-9 * crouch + 30 * rush, 5 * crouch - 7 * math.abs(rush))
		pic.Rotation = -4 + 5 * crouch - 15 * rush
		size.Scale = 1 - 0.1 * crouch + 0.32 * math.max(0, rush)
		f.Rotation = if u > 0 then 1.1 * math.exp(-5.5 * u) * math.sin(u * 30) else 0
		local k = math.clamp(u / 0.12, 0, 1)
		big.Scale = 1 + 0.45 * k * math.exp(-3.6 * math.max(0, u - 0.12)) * (1 + 0.25 * math.sin(u * 20))
		value.TextColor3 = was:Lerp(C.yellow, k * (1 - math.clamp((t - 0.9) / 0.5, 0, 1)))
	end)
end
local filled: { [string]: number } = {} -- сколько было закрашено в прошлый раз: новый блок впрыгивает
function builders.upgrades(b: Frame, data: any)
	-- Все пять строк видны сразу. На телефоне строка ниже, поэтому имя и числа стоят слева от блоков, а не над ними.
	local gap = if big then 5 else 8
	local high = math.min(88, (H - gap * (#STEPS - 1)) / #STEPS)
	local pos, size = UDim2.new(1, -88, 1, if big then -14 else -15), UDim2.fromOffset(146, if big then 52 else 56)
	local left, px, words = 118, 25, if big then 244 else 0
	local at = left + words
	local room = W - at - size.X.Offset - 38
	local first = if big then words - 12 else room * 0.58 -- ширина имени
	local by: { [string]: any } = {}
	for _, stat in Advice.all(data) do
		by[stat.id] = stat
	end
	for i, step in STEPS do
		local id, stat = step[1] :: string, by[step[1]]
		local have, all = steps(data, id)
		local f = card(b, UDim2.fromOffset(0, (i - 1) * (high + gap)), UDim2.fromOffset(W, high), step[2], UDim2.fromOffset(52, 40))
		f.Name = "Stat_" .. id
		local pic = Ui.sticker(f, stat.pic, UDim2.fromOffset(56, high / 2 - 6), UDim2.fromOffset(high * 1.18, high * 1.18))
		pic.Rotation = -4
		local value: TextLabel
		Ui.text(f, stat.name, UDim2.fromOffset(left, if big then 3 else 6), UDim2.fromOffset(first, px * 1.3), Ui.fitpx(stat.name, first, px, true), { align = LEFT })
		if big then
			value = Ui.change(f, stat.now, stat.next, left, 30, first, px - 2)
		else
			value = Ui.change(f, stat.now, stat.next, left + room * 0.61, 6, room * 0.39, px - 1)
		end
		local space = if all > 12 then 5 else 7
		local w = (room - (all - 1) * space) / all
		for k = 1, all do
			local next = k == have + 1
			local block = Ui.new("Frame", { Name = if k <= have then "Full" else "Block", BackgroundColor3 = if k <= have then C.yellow elseif next then Ui.WHITE else Ui.INK, BackgroundTransparency = if k <= have then 0 elseif next then 0.45 else 0.62, Position = UDim2.fromOffset(at + (k - 0.5) * w + (k - 1) * space, if big then high / 2 - 3 else high - 31), Size = UDim2.fromOffset(w, if big then 36 else 27), AnchorPoint = MIDDLE, BorderSizePixel = 0 }, f)
			Ui.new("UICorner", { CornerRadius = UDim.new(0, 5) }, block)
			if next and stat.can then
				table.insert(timers, function()
					block.BackgroundTransparency = 0.4 + math.sin(os.clock() * 5) * 0.25 -- хватает монет: зовёт
				end)
			elseif k == have and k == (filled[id] or k) + 1 then
				block.ZIndex, block.BackgroundColor3 = 3, Ui.WHITE
				local s = Ui.scale(block, 2)
				Ui.tween(s, 0.45, { Scale = 1 }, Enum.EasingStyle.Back)
				Ui.tween(block, 0.45, { BackgroundColor3 = C.yellow })
			end
		end
		if have == (filled[id] or have) + 1 then
			grown[id] = Windows.now()
		end
		if Windows.now() - (grown[id] or -9) < 1.5 then
			rejoice(f, pic, value, grown[id])
		end
		filled[id] = have
		if stat.max then
			tile(f, L.t("max"), pos, size, 22)
			continue
		end
		local function act()
			if not stat.ask then
				Windows.open(stat.window)
			elseif ask(table.unpack(stat.ask :: { any })) then
				Sound.play("buy")
				Hud.bought = id
				if id == "sled" then
					Hud.prize(L.t("sled_new"), stat.pic, stat.name)
				end
			end
		end
		if stat.cost then
			local b = pay(f, stat.cost, data.coins, pos, size, px + 1, act)
			if Hud.lead == id then
				Hud.leadButton = b.frame
			end
		else
			Ui.button(f, stat.verb :: string, pos, size, C.blue, act, { anchor = V2(0.5, 1), px = Ui.fitpx(stat.verb :: string, size.X.Offset - 24, px, true) })
		end
	end
end

---------------------------------------------------------------------------
-- Магазин
---------------------------------------------------------------------------
local WARES = {
	SpeedX2 = C.blue, CoinsX2 = C.orange, PackLeader = C.red, Vip = C.violet, Nests = C.leaf, Magnet = C.red, Drakkar = C.blue, Lucky = C.leaf,
	TrainHour = C.blue, CoinsS = C.orange, CoinsM = C.orange, CoinsL = C.orange, Potions = C.leaf, TrackReroll = C.violet, YetiEvent = Ui.EGG.egg_yeti,
}
-- Что продаётся, что уже куплено и кнопка с ценой. Саму ленту раскладывает Market.
function builders.shop(b: Frame, data: any)
	-- Список доходит до самого края окна: карточку режет рамка, а не пустое место посреди тела.
	local deep = if big then 12 else 18
	local list = Ui.scroll(b, UDim2.new(), UDim2.new(1, 0, 1, deep))
	list.Name = "List"
	local all: { Row }, stages: { any }, living: { ImageLabel } = {}, {}, {}
	local allowed = Env.player:GetAttribute("PaidRandomAllowed") ~= false
	local ctx: any = { list = list, stages = stages, inner = W - 20, packs = {}, parts = {} } -- 20: полоса прокрутки и воздух перед ней
	function ctx.row(y: number, h: number, make: () -> ())
		table.insert(all, { y = y, h = h, make = make })
	end
	function ctx.alive(o: ImageLabel)
		table.insert(living, o)
	end
	local waves: { (number) -> () } = {}
	function ctx.wave(run: (number) -> ()) -- вызывается каждый кадр, пока окно открыто
		table.insert(waves, run)
	end
	function ctx.card(pos: UDim2, size: UDim2, item: any): ImageLabel
		local f = card(list, pos, size, if item.owned then C.slate else WARES[item.key], UDim2.fromScale(0.25, 0.45))
		if item.owned then
			tick(f, UDim2.new(1, -24, 0, 24), 40)
		end
		return f
	end
	function ctx.buy(f: Instance, item: any, pos: UDim2, size: UDim2, px: number)
		local made = Ui.button(f, "", pos, size, if item.owned then Ui.INK elseif item.def.id == 0 then C.off else C.yellow, function()
			if not item.owned then
				if item.def.paidRandom then
					Windows.gamble(item.key)
				else
					Hud.buy(item.key)
				end
			end
		end, { px = px })
		if item.owned then
			made.label.Text = L.t("owned")
		else
			Hud.price(item.key, made.label)
		end
	end
	for _, pack in Packs.list do
		if Hud.sold(pack.key) and not Goods.bought(data, pack.key) then
			table.insert(ctx.packs, pack)
		end
	end
	local function collect(title: string, source: any)
		local rows: { any } = {}
		for key, def in source do
			if WARES[key] and Hud.sold(key) and not def.hidden and (allowed or not (def.paidModifier or def.paidRandom)) then
				table.insert(rows, { key = key, def = def, name = L.name(def), what = L.t("w_" .. key), gain = Goods.gain(data, key), owned = Goods.bought(data, key) })
			end
		end
		-- Купленное уходит в конец.
		table.sort(rows, function(x: any, y: any): boolean
			return if x.owned ~= y.owned then y.owned else x.def.order < y.def.order
		end)
		if #rows > 0 then
			table.insert(ctx.parts, { title = title, rows = rows })
		end
	end
	collect(L.t("passes"), Products.passes)
	collect(L.t("boosts"), Products.products)
	Market.fill(ctx, data)
	lazy(list, H + deep, all)
	-- Звери на афишах живут, наклейки товаров покачиваются.
	local was = os.clock()
	table.insert(timers, function()
		local now = os.clock()
		for _, stage in stages do
			stage:update(math.min(0.1, now - was))
		end
		for i, o in living do
			o.Rotation = -3 + math.sin(now * 1.7 + i * 1.9) * 4
		end
		for _, run in waves do
			run(now)
		end
		was = now
	end)
end

---------------------------------------------------------------------------
-- Дела, посылки, календарь
---------------------------------------------------------------------------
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

-- Точки снизу карточки: сколько уже взято. Вместо последней точки главный приз.
local function dots(f: Instance, y: number, n: number, got: number, prize: string)
	local gap = if big then 23 else 21
	local x = -((n - 1) * gap + 24) / 2
	for i = 1, n - 1 do
		Ui.panel(f, UDim2.new(0.5, x + (i - 1) * gap, 0, y), UDim2.fromOffset(17, 18), if i <= got then C.yellow else Ui.INK, V2(0, 0.5), "chip")
	end
	Ui.sticker(f, prize, UDim2.new(0.5, x + (n - 1) * gap + 14, 0, y), UDim2.fromOffset(46, 46))
end

-- Одно окно на всё, что можно забрать сегодня: награда дня, посылка, три задания. Показано только то, что сейчас.
function builders.m_today(b: Frame, data: any)
	local tall = H - (if big then 44 else 50)
	local y, size, foot = if big then 112 else 158, if big then 138 else 200, if big then 210 else 300
	local function gift(x: number, color: Color3, name: string): ImageLabel
		local f = card(b, UDim2.new(x, 5, 0, 8), UDim2.new(0.25, -12, 0, tall), color, UDim2.new(0.5, 0, 0, y))
		Ui.text(f, name, UDim2.fromOffset(10, 8), UDim2.new(1, -20, 0, 36), Ui.fitpx(name, W / 4 - 40, 27, true))
		return f
	end
	local function claim(f: Instance, act: () -> ()): Ui.Button
		return Ui.button(f, L.t("claim"), UDim2.new(0.5, 0, 1, -14), UDim2.new(1, -28, 0, if big then 60 else 66), C.green, act, { anchor = V2(0.5, 1), px = 29 })
	end

	-- Награда дня.
	local days = Config.Daily.track
	local f = gift(0, C.orange, L.t("t_daily"))
	if dailyStatus then
		local can, day = dailyStatus.canClaim == true, dailyStatus.rewardIndex
		local at = if can then day else day % #days + 1
		local prize = days[at]
		local rows = if prize.rewards then prize.rewards else { prize }
		for k, r in rows do
			local px = if #rows > 1 then size * 0.72 else size
			local x = if #rows > 1 then k * 0.46 - 0.19 else 0.5
			Ui.sticker(f, r.item, UDim2.new(x, 0, 0, y), UDim2.fromOffset(px, px)).ImageTransparency = if can then 0 else 0.35
			if r.count > 1 then
				Ui.tag(f, "×" .. r.count, UDim2.new(x, size * (if #rows > 1 then -0.06 else 0.2), 0, y + size * 0.2), 27, Ui.INK, nil, -5)
			end
		end
		local last = days[#days]
		dots(f, foot, #days, if can then day - 1 elseif at == 1 then 0 else day, (if last.rewards then last.rewards[1] else last).item)
		if can then
			claim(f, function()
				if ask("Daily.Claim") then
					Sound.play("win")
					Windows.loadDaily()
					refresh()
				end
			end)
		else
			tile(f, L.t("tomorrow"), UDim2.new(0.5, 0, 1, -14), UDim2.new(1, -28, 0, if big then 58 else 64), 27)
		end
	end

	-- Посылка за время в игре: следующая по очереди.
	local list = Balance.gifts
	local function kind(g: any): string
		return if g.kind == "egg" then Eggs.forZone(Zones.indexAt((Env.player:GetAttribute("Best") :: number?) or 0)) else g.kind
	end
	local now = 1
	while now <= #list and giftGot(now) do
		now += 1
	end
	f = gift(0.25, C.blue, L.t("t_gift"))
	local g = list[math.min(now, #list)]
	local id = kind(g)
	local view = Ui.sticker(f, if id == "coins" then "coin" else id, UDim2.new(0.5, 0, 0, y), UDim2.fromOffset(size * (if id == "coins" then 0.84 else 1), size * (if id == "coins" then 0.84 else 1)))
	dots(f, foot, #list, now - 1, kind(list[#list]))
	if now > #list then
		view.ImageTransparency = 0.45
		tick(f, UDim2.new(0.5, 0, 0, y), 84)
		tile(f, L.t("claimed"), UDim2.new(0.5, 0, 1, -14), UDim2.new(1, -28, 0, if big then 58 else 64), 27)
	else
		if id == "coins" then
			-- Столько же насчитает сервер (Gift.Claim).
			Ui.tag(f, "+" .. L.num(math.floor(math.max(150, Balance.distanceCoins(data.best) * g.amount) * data.coinMult)), UDim2.new(0.5, 0, 0, y + size * 0.27), 27, Ui.INK, V2(0.5, 0), -3)
		elseif g.amount > 1 then
			Ui.tag(f, "×" .. g.amount, UDim2.new(0.5, size * 0.2, 0, y + size * 0.2), 27, Ui.INK, nil, -5)
		end
		local get = claim(f, function()
			if not giftGot(now) and ask("Gift.Claim", now) then
				giftDone[now] = true
				Sound.play("win")
				refresh()
			end
		end)
		get.frame.Name = "Gift"
		table.insert(timers, function()
			local since = Workspace:GetServerTimeNow() - ((Env.player:GetAttribute("Joined") :: number?) or Workspace:GetServerTimeNow())
			local ready = since >= g.at
			get.label.Text = if ready then L.t("claim") else L.time(g.at - since)
			get.set(if ready then C.green else Ui.INK)
			view.Rotation = if ready then math.sin(os.clock() * 12) * 6 else -4
		end)
	end

	-- Задания.
	local step = (tall + 10) / 3
	for i, q in data.quests do
		local def = QuestPool.byId[q.id]
		local item = Eggs.fit(def.reward.item, Zones.indexAt(data.best))
		local h = step - 10
		local row = card(b, UDim2.new(0.5, 5, 0, 8 + (i - 1) * step), UDim2.new(0.5, -10, 0, h), if q.claimed then C.slate else tint(item), UDim2.new(0, 62, 0.5, -3))
		local pic = Ui.sticker(row, item, UDim2.new(0, 62, 0.5, -3), UDim2.fromOffset(h * 1.02, h * 1.02))
		if def.reward.count > 1 then
			Ui.tag(row, "×" .. def.reward.count, UDim2.new(0, 74, 0.5, 6), 25, Ui.INK, nil, -5)
		end
		local done = q.have >= q.goal or q.claimed
		local text = Ui.text(row, L.name(def), UDim2.fromOffset(126, if done then 0 else 8), UDim2.new(1, if done then -306 else -146, if done then 1 else 0, if done then -6 else h * 0.46), 26, { align = LEFT, wrap = true })
		text.TextSize = if Ui.wide(text.Text, 26) > (W / 2 - 156) * (if done then 1.1 else 1.7) then 22 else 26
		if q.claimed then
			pic.ImageTransparency = 0.45
			tick(row, UDim2.new(1, -92, 0.5, -3), 54)
		elseif done then
			Ui.button(row, L.t("claim"), UDim2.new(1, -14, 0.5, -3), UDim2.fromOffset(156, 62), C.green, function()
				if ask("Quest.Claim", i) then
					Sound.play("win")
				end
			end, { anchor = V2(1, 0.5), px = Ui.fitpx(L.t("claim"), 130, 28, true) })
		else
			local bed, fill = Ui.bar(row, UDim2.new(0, 126, 1, -18), UDim2.new(1, -146, 0, if big then 34 else 40), C.yellow, V2(0, 1))
			fill.Size = UDim2.fromScale(math.clamp(q.have / q.goal, 0.03, 1), 1)
			Ui.text(bed, L.t("of", L.num(q.have), L.num(q.goal)), UDim2.new(), UDim2.fromScale(1, 1), 24)
		end
	end
	local left = Ui.text(b, "", UDim2.new(0.5, 5, 1, -30), UDim2.new(0.5, -10, 0, 30), 22)
	table.insert(timers, function()
		left.Text = L.t("quests_new", L.time(86400 - Workspace:GetServerTimeNow() % 86400))
	end)
end

---------------------------------------------------------------------------
-- Сани, торговец, следы
---------------------------------------------------------------------------
-- Что дают сани: знак и число в ряд по центру. full: столбиком и словами, вместо картинки.
local function sledStats(f: Instance, sled: Balance.Sled, y: number, full: boolean)
	local rows: { { string } } = {}
	for _, s in { { "bolt", "+%d%%", sled.speed * 100, "speed" }, { "shield", "%d", sled.shields, "s_shields" }, { "egg_snow", "%d", sled.basket, "s_basket" }, { "coin", "+%d%%", sled.coins * 100, "coins" } } :: { { any } } do
		if s[3] > 0 then
			table.insert(rows, { s[1], string.format(s[2], math.round(s[3])), s[4] })
		end
	end
	local function icon(name: string, x: UDim, top: number)
		local at = UDim2.new(x.Scale, x.Offset, 0, top + 14)
		if name == "egg_snow" or name == "coin" then
			Ui.sticker(f, name, at, UDim2.fromOffset(34, 34))
		else
			Ui.pic(f, name, at, UDim2.fromOffset(28, 28), nil, MIDDLE)
		end
	end
	if full then
		for i, s in rows do
			local top = 32 + (i - 1) * 38
			icon(s[1], UDim.new(0, 34), top)
			Ui.text(f, L.t(s[3]), UDim2.fromOffset(58, top), UDim2.new(1, -78, 0, 28), 23, { align = LEFT })
			Ui.text(f, s[2], UDim2.fromOffset(58, top), UDim2.new(1, -78, 0, 28), 25, { align = RIGHT, color = C.yellow })
		end
		return
	end
	local wide = -7
	for _, s in rows do
		wide += 37 + Ui.wide(s[2], 21)
	end
	local x = -wide / 2
	for _, s in rows do
		icon(s[1], UDim.new(0.5, x + 14), y)
		Ui.text(f, s[2], UDim2.new(0.5, x + 30, 0, y), UDim2.fromOffset(80, 28), 21, { align = LEFT })
		x += 37 + Ui.wide(s[2], 21)
	end
end

function Windows.tell(id: string?)
	told = id
	Windows.rebuild()
end

function builders.garage(b: Frame, data: any)
	local best = Balance.bestSled(data.sleds)
	local list = Ui.scroll(b, UDim2.new(), UDim2.fromScale(1, 1))
	list.Name = "List"
	local cell = V2(if big then (W - 12 - 28) / 3 else 278, 306)
	local reached = Zones.indexAt(data.best)
	local function owned(sled: Balance.Sled): boolean
		return data.sleds[sled.id] == true or (sled.pass ~= nil and Env.player:GetAttribute("Pass_" .. sled.pass) == true)
	end
	local sleds: { Balance.Sled } = {}
	for _, sled in Balance.sledList do
		if not sled.pass or owned(sled) or Hud.sold(sled.pass) then
			table.insert(sleds, sled)
		end
	end
	grid(list, W, H, cell, 14, #sleds, function(i: number, place: UDim2)
		local sled = sleds[i]
		local has = owned(sled)
		-- Надетые жёлтые с галкой, свои с галкой, далёкие тёмные под замком.
		local worn = data.sled == sled.id
		local far = not has and sled.zone > reached
		local world = if sled.tier == 0 then C.violet else worldColor(sled.zone)
		-- Нажали на карточку: вместо картинки слова, что значит каждый знак.
		local words = told == sled.id and sled.tier > 0
		local f = Ui.button(list, "", place, UDim2.fromOffset(cell.X, cell.Y), if words then C.slate elseif worn then C.yellow elseif far then world:Lerp(Ui.INK, 0.45) else world, function()
			Windows.tell(if words then nil else sled.id)
		end, { pic = "card", quiet = true }).frame
		f.LayoutOrder = i
		Ui.rays(f, UDim2.fromScale(0.5, 0.33), 0.2)
		local view = Ui.sticker(f, sled.id, UDim2.new(0.5, 0, 0, 84), UDim2.fromOffset(200, 200))
		view.ImageTransparency, view.Visible = if far then 0.35 else 0, not words
		if words then
			sledStats(f, sled, 0, true)
		elseif far then
			Ui.pic(f, "lock", UDim2.new(0.5, 0, 0, 92), UDim2.fromOffset(76, 76), nil, MIDDLE)
		elseif has then
			tick(f, UDim2.new(1, -20, 0, 20), 36)
		end
		if sled == best then
			Ui.tag(f, L.t("strongest"), UDim2.fromOffset(-4, 6), 21, C.red, nil, -4)
		end
		local name = L.name(sled)
		Ui.text(f, name, UDim2.fromOffset(12, 169), UDim2.new(1, -24, 0, 34), Ui.fitpx(name, 244, 27, true))
		if sled.tier == 0 then
			Ui.text(f, L.t("s_look"), UDim2.fromOffset(12, 202), UDim2.new(1, -24, 0, 28), 21, { color = Ui.DIM })
		elseif not words then
			sledStats(f, sled, 202, false)
		end
		local pos, size = UDim2.new(0.5, 0, 1, -17), UDim2.new(1, -30, 0, 54)
		if worn then
			tile(f, L.t("worn"), pos, size, 25)
		elseif has then
			Ui.button(f, L.t("wear"), pos, size, C.green, function()
				ask("Sled.Wear", sled.id)
			end, { anchor = V2(0.5, 1), px = 27 })
		elseif sled.pass then
			local buy = Ui.button(f, "", pos, size, C.yellow, function()
				Hud.buy(sled.pass :: string)
			end, { anchor = V2(0.5, 1), px = 27 })
			Hud.price(sled.pass, buy.label)
		elseif sled.album then
			tile(f, L.t("s_album"), pos, size, 21)
		elseif far then
			tile(f, L.t("garage_zone", L.t("z_" .. Zones.list[sled.zone].id)), pos, size, 21)
		else
			local fur = data.items.tuft or 0
			local function buy()
				if sled.tufts and fur < sled.tufts then
					Hud.toast(L.t("s_tufts", fur, sled.tufts))
				elseif ask("Sled.Buy", sled.id) then
					Sound.play("win")
					Hud.prize(L.t("sled_new"), sled.id, L.name(sled))
				end
			end
			if sled.cost then
				pay(f, sled.cost, data.coins, pos, size, 28, buy)
			else
				-- За шерсть йети: клок и сколько собрано.
				local fur2 = Ui.button(f, L.t("of", fur, sled.tufts), pos, size, if fur >= (sled.tufts :: number) then C.green else C.off, buy, { anchor = V2(0.5, 1), px = 27 })
				Ui.sticker(fur2.frame, "tuft", UDim2.fromOffset(34, 20), UDim2.fromOffset(76, 76))
			end
		end
	end)
end

-- Сколько осталось до новой трассы и нового товара: строка внизу окна.
local function untilNext(b: Frame, key: string)
	local label = Ui.text(b, "", UDim2.new(0, 8, 1, if big then -36 else -46), UDim2.new(1, -400, 0, 40), 24, { align = LEFT })
	table.insert(timers, function()
		label.Text = L.t(key, L.time(((Workspace:GetAttribute("WindowEnds") :: number?) or 0) - Workspace:GetServerTimeNow()))
	end)
end

function builders.trade(b: Frame, data: any)
	local tall, y = if big then H - 62 else 414, if big then 76 else 118
	local size = if big then 150 else 196
	for i, good in Merchant.goods((Workspace:GetAttribute("Window") :: number?) or 0) do
		local id, cost = Merchant.offer(good, data.best, data.rebirths)
		local left = good.stock - ((data.sold[i] :: number?) or 0)
		local f = card(b, UDim2.new((i - 1) / 5, 5, 0, 18), UDim2.new(1 / 5, -10, 0, tall), if left > 0 then tint(id) else C.slate)
		local view = Ui.sticker(f, id, UDim2.new(0.5, 0, 0, y), UDim2.fromOffset(size, size))
		local name = L.item(id)
		Ui.text(f, name, UDim2.fromOffset(12, if big then 148 else 246), UDim2.new(1, -24, 0, 66), Ui.fitpx(name, 134, 28), { wrap = true })
		if left > 0 then
			Ui.tag(f, "×" .. left, UDim2.new(1, -10, 0, if big then 104 else 190), 29, Ui.INK, V2(1, 0), 5)
			if Merchant.random(id) and Env.player:GetAttribute("PaidRandomAllowed") == false then
				tile(f, L.t("restricted"), UDim2.new(0.5, 0, 1, -19), UDim2.new(1, -28, 0, 60), 15).TextWrapped = true
				continue
			end
			pay(f, cost, data.coins, UDim2.new(0.5, 0, 1, -19), UDim2.new(1, -28, 0, 62), Ui.fitpx(L.num(cost), 80, 28, true), function()
				if Eggs.eggs[id] then
					Windows.gamble(id, i) -- сначала шансы
					return
				end
				local got = ask("Trade.Buy", i)
				if got then
					Sound.play("buy")
					Hud.toast("+1 " .. L.item(got.item))
				end
			end)
		else
			view.ImageTransparency = 0.45
			tick(f, UDim2.new(0.5, 0, 0, y), 84)
			tile(f, L.t("sold_out"), UDim2.new(0.5, 0, 1, -19), UDim2.new(1, -28, 0, 60), 21)
		end
	end
	untilNext(b, "trade_new")
end

-- Миры: где можно начать заезд, сколько «Скорости» нужно до закрытого и какой дикий зверь там сейчас.
function builders.tracks(b: Frame, data: any)
	local wild = Track.wildOf((Workspace:GetAttribute("TrackSeed") :: number?) or 1)
	local from = Zones.from(data.speed, data.best)
	-- На телефоне карточки крупные и листаются вбок: одним взглядом видно три мира. На большом экране все восемь разом.
	local hold, cols, tall = b, if big then #Zones.list else 4, if big then H - 84 else 204
	if big then
		local WIDE = 300
		local list = Ui.scroll(b, UDim2.new(), UDim2.new(1, 0, 1, -58))
		list.Name, list.ScrollingDirection, list.AutomaticCanvasSize, list.CanvasSize = "List", Enum.ScrollingDirection.X, Enum.AutomaticSize.None, UDim2.fromOffset(cols * WIDE + 8, 0)
		hold = Ui.box(list, UDim2.new(), UDim2.new(0, cols * WIDE + 8, 1, -14))
		home = if from > 2 then V2((from - 2) * WIDE, 0) else nil -- посередине самый дальний мир, куда уже можно поехать
	end
	for i, z in Zones.list do
		local x, y = (i - 1) % cols, (i - 1) // cols
		local open = i <= data.world
		local f = card(hold, UDim2.new(x / cols, 5, 0, 6 + y * (tall + 8)), UDim2.new(1 / cols, -10, 0, tall), if open then worldColor(i) else worldColor(i):Lerp(Ui.INK, 0.55))
		local low, art = 52, tall - 96 -- высота кнопки и место под картинку
		local size, px = if big then 190 else 128, if big then 124 else 88
		local view = Ui.sticker(f, "w_" .. z.id, if big then UDim2.new(0.38, 0, 0, art * 0.5) else UDim2.fromOffset(68, 54), UDim2.fromOffset(size, size))
		view.Rotation = -4
		view.ImageColor3 = if open then Color3.new(1, 1, 1) else Color3.new(0.3, 0.27, 0.42)
		local pet = PetData.pets[wild[i].pet]
		if pet then
			PetIcon.pet(f, wild[i].pet, "normal", UDim2.new(1, -px * 0.54, 0, if big then art * 0.72 else 58), UDim2.fromOffset(px, px), not Hud.knows(data, wild[i].pet))
			if table.find(data.wild, i) then
				tick(f, UDim2.new(1, -18, 0, 26), 30)
			end
		end
		local name = L.t("z_" .. z.id)
		Ui.text(f, name, UDim2.new(0, 8, 1, -low - 44), UDim2.new(1, -16, 0, 28), Ui.fitpx(name, if big then 260 else 190, if big then 28 else 24, true))
		if i > 1 then
			Ui.tag(f, L.t("world_coins", L.num(z.coin)), UDim2.new(1, 6, 0, -4), 18, C.yellow, V2(1, 0), 4)
		end
		if i <= from then
			Ui.button(f, L.t("world_go"), UDim2.new(0.5, 0, 1, -13), UDim2.new(1, -22, 0, low), C.green, function()
				Windows.close()
				if Hud.run_ then
					Hud.run_(i)
				end
			end, { anchor = V2(0.5, 1), px = 23 })
		else
			-- Скорости хватает, а сам ещё не доезжал: сначала проехать мир перед этим.
			local text, share = L.t("world_have", L.num(data.speed), L.num(z.need)), data.speed / z.need
			if share >= 1 then
				text, share = L.t("world_ride", L.far(data.best), L.far(z.start)), data.best / z.start
			end
			local _, fill = Ui.bar(f, UDim2.new(0.5, 0, 1, -low + 4), UDim2.new(1, -26, 0, 28), C.yellow, V2(0.5, 0))
			fill.Size = UDim2.fromScale(math.clamp(share, 0.02, 1), 1)
			Ui.text(f, text, UDim2.new(0, 8, 1, -low + 3), UDim2.new(1, -16, 0, 28), Ui.fitpx(text, 180, 18, true), { over = true })
		end
	end
	untilNext(b, "tracks_new")
	if Hud.sold("TrackReroll") and Env.player:GetAttribute("PaidRandomAllowed") ~= false then
		local again = Ui.button(b, L.name(Products.products.TrackReroll), UDim2.new(1, -5, 1, 2), UDim2.fromOffset(330, 58), C.yellow, function()
			Windows.gamble("TrackReroll")
		end, { anchor = V2(1, 1), px = 23, align = LEFT })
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
	-- Призы за число видов стоят на полосе.
	local total = PetData.FREE
	Ui.text(b, L.t("of", data.species, total), UDim2.fromOffset(6, 0), UDim2.fromOffset(200, 38), 34, { align = LEFT })
	Ui.text(b, L.t("index_bonus", have * 2), UDim2.fromOffset(6, 38), UDim2.fromOffset(240, 28), 21, { align = LEFT, color = C.yellow })
	local bar, fill = Ui.bar(b, UDim2.fromOffset(236, 26), UDim2.new(1, -290, 0, 24), C.yellow)
	fill.Size = UDim2.fromScale(math.clamp(data.species / total, 0.01, 1), 1)
	for _, prize in Journey.album do
		local at = UDim2.new(prize.at / total, 0, 0.5, 0)
		Ui.sticker(bar, prize.item, at, UDim2.fromOffset(84, 84))
		if data.species >= prize.at then
			tick(bar, at + UDim2.fromOffset(28, 22), 28)
		else
			Ui.tag(bar, tostring(prize.at), at + UDim2.fromOffset(28, 22), 21, Ui.INK, MIDDLE)
		end
	end
	local list = Ui.scroll(b, UDim2.fromOffset(0, 80), UDim2.new(1, 0, 1, -80))
	list.Name = "List"
	local cell = V2(if big then (W - 12 - 42) / 4 else 205, 238)
	local all = {} -- зверя из события видно, только когда он есть: остальным его уже не достать
	for _, id in PetData.order do
		if not PetData.pets[id].event or Hud.knows(data, id) then
			table.insert(all, id)
		end
	end
	grid(list, W, H - 80, cell, 14, #all, function(i: number, at: UDim2)
		local id = all[i]
		local pet = PetData.pets[id]
		local known = Hud.knows(data, id)
		local f = card(list, at, UDim2.fromOffset(cell.X, cell.Y), Ui.RANK[pet.rarity])
		f.LayoutOrder = i
		PetIcon.pet(f, id, if pet.event then "radiant" else "normal", UDim2.new(0.5, 0, 0, 90), UDim2.fromOffset(182, 182), not known)
		if data.index[`{id}:radiant`] ~= nil then
			Ui.tag(f, L.name(PetData.MUTATION.radiant), UDim2.fromOffset(-6, 0), 18, Color3.fromHex("6A56D6"), nil, -4)
		elseif pet.paid then -- в счёт альбома не идёт
			Ui.tag(f, L.t("index_shop"), UDim2.fromOffset(-6, 0), 18, C.orange, nil, -4)
		end
		if known then
			Ui.text(f, L.name(pet), UDim2.new(0, 8, 1, -72), UDim2.new(1, -16, 0, 30), Ui.fitpx(L.name(pet), 183, 23, true))
		else
			Ui.text(f, "?", UDim2.fromOffset(0, 54), UDim2.new(1, 0, 0, 80), 64)
		end
		-- Четыре окраса: обычный, ледяной, золотой, радужный.
		for k, m in if pet.event then {} else PetData.MUTATION_ORDER do
			local got = data.index[`{id}:{m}`] ~= nil
			Ui.pic(f, "slot", UDim2.new(0.5, (k - 2.5) * 32, 1, -29), UDim2.fromOffset(24, 24), if got then Color3.fromHex(PetData.MUTATION[m].color) else Ui.INK, MIDDLE)
		end
	end)
end

local boards: { [string]: any } = {}
local loadBoard: (string) -> ()
local hidden: { any } = {} -- кого админ убрал из топа. Список и кнопки видит только он
local cutting = 0 -- о ком переспросили
-- off: убрать или вернуть. Без id только список.
local function cut(id: number?, off: boolean?)
	local got = ask("Admin.Top", id or 0, off == true)
	if got then
		hidden, cutting = got, 0
		if id then
			table.clear(boards)
			task.spawn(loadBoard, board)
		end
		refresh()
	end
end
-- Таблицы листают быстрее, чем сервер разрешает спрашивать: спросить ещё раз, пока игрок на неё смотрит.
function loadBoard(key: string)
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
	for i, key in { "Best", "Week", "Rebirths", "Wins", "Donate" } do
		Ui.button(b, L.t(({ "top_best", "week", "rebirths", "duel_wins", "top_donate" })[i]), UDim2.new((i - 1) / 5, 4, 0, 0), UDim2.new(1 / 5, -8, 0, 58), if board == key then C.red else C.leaf, function()
			board = key
			Windows.rebuild()
			loadBoard(key)
		end, { px = 22 })
	end
	local list = Ui.scroll(b, UDim2.fromOffset(4, 66), UDim2.new(1, -4, 1, -66))
	list.Name = "List"
	local rows = boards[board] or {}
	local PLACE = { C.orange, C.blue, C.violet }
	local boss = Env.player:GetAttribute("Admin") == true
	-- Вопрос вместо строки: кого и что с ним будет.
	local function sure(f: ImageLabel, id: number, name: string, off: boolean)
		Ui.paint(f, C.red)
		local text = L.t(if off then "admin_top_off" else "admin_top_on", name)
		Ui.text(f, text, UDim2.fromOffset(24, 0), UDim2.new(1, -350, 1, -6), Ui.fitpx(text, W - 380, 26, true), { align = LEFT, raw = true })
		Ui.button(f, L.t("admin_no"), UDim2.new(1, -164, 0.5, -3), UDim2.fromOffset(140, 50), C.blue, function()
			cutting = 0
			Windows.rebuild()
		end, { anchor = V2(1, 0.5), px = 22 })
		Ui.button(f, L.t(if off then "admin_cut" else "admin_back"), UDim2.new(1, -14, 0.5, -3), UDim2.fromOffset(140, 50), C.ink, function()
			cut(id, off)
		end, { anchor = V2(1, 0.5), px = 22 }).frame.Name = "Sure"
	end
	local function doubtful(f: ImageLabel, id: number, off: boolean)
		Ui.button(f, L.t(if off then "admin_cut" else "admin_back"), UDim2.new(1, -14, 0.5, -3), UDim2.fromOffset(120, 48), C.slate, function()
			cutting = id
			Windows.rebuild()
		end, { anchor = V2(1, 0.5), px = 20 }).frame.Name = if off then "Cut" else "Return"
	end
	local function place(i: number, entry: any, y: number)
		local f = Ui.panel(list, UDim2.fromOffset(0, y), UDim2.new(1, 0, 0, if i <= 3 then 76 else 64), if entry.userId == Env.player.UserId then C.green else PLACE[i] or C.slate, nil, "plank")
		f.LayoutOrder = i
		if boss and cutting == entry.userId then
			return sure(f, entry.userId, entry.displayName, true)
		end
		local side = if boss and entry.userId ~= Env.player.UserId then 130 else 0 -- место под кнопку админа
		if side > 0 then
			doubtful(f, entry.userId, true)
		end
		local mid = UDim2.new(0, 48, 0.5, -3)
		if i <= 3 then
			Ui.panel(f, mid, UDim2.fromOffset(62, 66), C.yellow, MIDDLE, "octo")
		end
		Ui.text(f, tostring(entry.rank), mid - UDim2.fromOffset(0, 3), UDim2.fromOffset(70, 50), if i <= 3 then 34 else 28, { anchor = MIDDLE, color = if i <= 3 then Ui.INK else nil })
		Ui.new("ImageLabel", { BackgroundTransparency = 1, Image = `rbxthumb://type=AvatarHeadShot&id={entry.userId}&w=100&h=100`, Position = UDim2.new(0, 116, 0.5, -3), Size = UDim2.fromOffset(54, 54), AnchorPoint = MIDDLE }, f)
		Ui.text(f, entry.displayName, UDim2.fromOffset(154, 0), UDim2.new(1, -400 - side, 1, -6), 28, { align = LEFT, raw = true })
		if board == "Wins" then
			Ui.cup(f, UDim2.new(1, -44 - side, 0.5, -3), 40)
		end
		Ui.text(f, if board == "Donate" then utf8.char(0xE002) .. L.far(entry.value) elseif board == "Rebirths" or board == "Wins" then L.num(entry.value) else L.t("far", L.far(entry.value)), UDim2.new(1, (if board == "Wins" then -290 else -240) - side, 0, 0), UDim2.new(0, 216, 1, -6), 30, { align = RIGHT, color = C.yellow })
	end
	local all: { Row }, y = {}, 0
	for i, entry in rows do
		local h, at = if i <= 3 then 76 else 64, y
		table.insert(all, { y = at, h = h, make = function()
			place(i, entry, at)
		end })
		y += h + 8
	end
	y = if #rows == 0 then 120 else y
	for i, one in if boss then hidden else {} do
		local at = y
		table.insert(all, { y = at, h = 64, make = function()
			local f = Ui.panel(list, UDim2.fromOffset(0, at), UDim2.new(1, 0, 0, 64), C.off, nil, "plank")
			f.LayoutOrder = #rows + i
			if cutting == one.userId then
				return sure(f, one.userId, one.name, false)
			end
			local text = L.t("admin_top_hidden", one.name)
			Ui.text(f, text, UDim2.fromOffset(24, 0), UDim2.new(1, -180, 1, -6), Ui.fitpx(text, W - 220, 26, true), { align = LEFT, raw = true })
			doubtful(f, one.userId, false)
		end })
		y += 72
	end
	lazy(list, H - 66, all)
	if #rows == 0 then
		Ui.text(list, L.t(if not boards[board] then "busy" elseif board == "Donate" then "top_nobody" else "top_empty"), UDim2.new(), UDim2.new(1, 0, 0, 120), 28)
	end
end

function builders.rebirth(b: Frame, data: any)
	local need = Balance.rebirthNeed(data.rebirths)
	-- Что даёт: множитель был и станет.
	local top = card(b, UDim2.fromOffset(5, if big then 6 else 12), UDim2.new(1, -10, 0, if big then 146 else 176), C.violet, UDim2.fromScale(0.5, 0.5))
	Ui.sticker(top, "mill_3", UDim2.fromOffset(110, if big then 64 else 76), UDim2.fromOffset(if big then 170 else 206, if big then 170 else 206))
	Ui.sticker(top, "coin", UDim2.new(1, -96, 0, if big then 66 else 76), UDim2.fromOffset(if big then 136 else 160, if big then 136 else 160))
	Ui.text(top, L.t("rebirth_gain"), UDim2.fromOffset(200, if big then 6 else 14), UDim2.new(1, -400, 0, 34), 27)
	local was, will = "×" .. L.num(Balance.rebirthMult(data.rebirths)), "×" .. L.num(Balance.rebirthMult(data.rebirths + 1))
	local a, z = Ui.wide(was, 52), Ui.wide(will, 88)
	local x, y = -(a + z + 84) / 2, if big then 30 else 48
	Ui.text(top, was, UDim2.new(0.5, x, 0, y + 4), UDim2.fromOffset(a, 84), 52)
	Ui.pic(top, "arrow", UDim2.new(0.5, x + a + 18, 0, y + 22), UDim2.fromOffset(48, 48))
	Ui.text(top, will, UDim2.new(0.5, x + a + 84, 0, y), UDim2.fromOffset(z, 90), 88, { color = C.yellow })
	if Balance.teamSlots(data.rebirths + 1, false) > Balance.teamSlots(data.rebirths, false) then
		Ui.tag(top, L.t("rebirth_slot"), UDim2.new(0.5, 0, 1, 10), 23, C.pink, V2(0.5, 1), -1)
	end
	-- Что останется и что обнулится: картинками.
	local lead = data.pets[data.team[1]]
	for i, row in { { "rebirth_keep", C.leaf, { if lead then `{lead.s}.{lead.m}` else "frost_jerboa.normal", data.sled, `mill_{math.ceil(data.tread / 2)}`, "Magnet" } }, { "rebirth_lose", C.red, { "bolt", "coin" } } } :: { { any } } do
		local f = card(b, if i == 1 then UDim2.fromOffset(5, if big then 162 else 208) else UDim2.new(0.62, 7, 0, if big then 162 else 208), if i == 1 then UDim2.new(0.62, -12, 0, if big then 114 else 164) else UDim2.new(0.38, -12, 0, if big then 114 else 164), row[2], UDim2.fromScale(0.5, 0.6))
		Ui.text(f, L.t(row[1]), UDim2.fromOffset(if big then 14 else 20, if big then 34 else 10), UDim2.new(1, -40, 0, 34), if big then Ui.fitpx(L.t(row[1]), 118, 25, true) else 28, { align = LEFT })
		for k, id in row[3] do
			local at = if big then UDim2.new((k - 0.5) / #row[3], 124 * (1 - (k - 0.5) / #row[3]), 0, 52) else UDim2.new((k - 0.5) / #row[3], 0, 0, 100)
			local size = (if id == "coin" then 96 else 114) * (if big then 0.8 else 1)
			if id == "bolt" then
				Ui.pic(f, id, at, UDim2.fromOffset(if big then 74 else 100, if big then 74 else 100), nil, MIDDLE)
			else
				Ui.sticker(f, id, at, UDim2.fromOffset(size, size))
			end
		end
	end
	local have = Ui.text(b, "", UDim2.new(0, 8, 1, if big then -76 else -84), UDim2.new(1, -350, 0, 34), 25, { align = LEFT })
	local _, fill = Ui.bar(b, UDim2.new(0, 8, 1, if big then -40 else -46), UDim2.new(1, -350, 0, 32), C.yellow)
	-- Скорость растёт, пока окно открыто.
	local function speed(): number
		return (Env.player:GetAttribute("Speed") :: number?) or data.speed
	end
	local again = Ui.button(b, L.t("rebirth_do"), UDim2.new(1, -5, 1, 0), UDim2.fromOffset(310, if big then 74 else 84), C.off, function()
		if speed() < need then
			Hud.toast(L.t("rebirth_need", L.num(need)))
			return
		elseif data.best < Balance.REBIRTH_FROM then
			Hud.toast(L.t("rebirth_far"))
			return
		end
		if ask("Rebirth") then
			Windows.close()
			Reborn.show({ was = Balance.rebirthMult(data.rebirths), will = Balance.rebirthMult(data.rebirths + 1), slot = Balance.teamSlots(data.rebirths + 1, false) > Balance.teamSlots(data.rebirths, false) })
		end
	end, { anchor = V2(1, 1), px = Ui.fitpx(L.t("rebirth_do"), 260, 34, true) })
	table.insert(timers, function()
		local now = speed()
		fill.Size = UDim2.fromScale(math.clamp(now / need, 0.01, 1), 1)
		have.Text = if now >= need and data.best < Balance.REBIRTH_FROM then L.t("rebirth_far") else L.t("rebirth_have", L.num(now), L.num(need))
		again.set(if Balance.canRebirth(now, data.best, data.rebirths) then C.red else C.off)
	end)
end

function builders.settings(b: Frame, data: any)
	b = Windows.fold(b, 573)
	-- Музыка и звуки делят первую строку, гонкам вторая, снежкам третья.
	local COLOR, PICTURE = { C.violet, C.pink, C.orange, C.cyan, C.leaf, C.blue, C.slate }, { "note", "speaker", "globe", "chest", "frost_jerboa.normal", "cup", "snow_mitt" }
	local PLACE = { 1, 1, 4, 5, 6, 2, 3 }
	local step = if big then 95 else (H + 6) / 6 -- на большом экране листа нет: все шесть строк влезают в окно
	local high = if big then 60 else 54
	local function row(i: number, text: string): ImageLabel
		local f = Ui.panel(b, UDim2.new(if i == 2 then 0.5 else 0, 4, 0, 4 + (PLACE[i] - 1) * step), UDim2.new(if i <= 2 then 0.5 else 1, -8, 0, step - 9), COLOR[i], nil, "card")
		if PICTURE[i] == "cup" then
			Ui.cup(f, UDim2.new(0, 62, 0.5, -4), high + 6)
		elseif i <= 3 then
			Ui.pic(f, PICTURE[i], UDim2.new(0, 62, 0.5, -4), UDim2.fromOffset(high + 16, high + 16), nil, MIDDLE)
		else
			Ui.sticker(f, PICTURE[i], UDim2.new(0, 62, 0.5, -8), UDim2.fromOffset(step + 17, step + 17)).Rotation = -5
		end
		Ui.text(f, text, UDim2.fromOffset(124, 0), UDim2.new(0.5, 0, 1, -7), 34, { align = LEFT })
		return f
	end
	local function line(i: number, text: string, value: string, on: boolean, act: () -> ())
		Ui.button(row(i, text), value, UDim2.new(1, -20, 0.5, -3), UDim2.fromOffset(if i <= 2 then 130 else 200, high), if on then C.green else C.off, act, { anchor = V2(1, 0.5), px = 28 })
	end
	for i, key in { "music", "sound" } do
		local off = data.settings[key] == true
		line(i, L.t(key), L.t(if off then "off" else "on"), not off, function()
			ask("Setting", key, not off)
		end)
	end
	local shut = data.settings.duel_off == true
	line(6, L.t("duel_set"), L.t(if shut then "off" else "on"), not shut, function()
		ask("Setting", "duel_off", not shut)
	end)
	local calm = data.settings.snow_off == true
	line(7, L.t("snow_set"), L.t(if calm then "off" else "on"), not calm, function()
		ask("Setting", "snow_off", not calm)
	end)
	-- Язык меняется сразу. Второй это язык из меню Roblox: русский из наших строк, остальные переводит Roblox.
	local tongue = row(3, L.t("translate"))
	for i, name in { "English", L.other(L.locale) } do
		local on = L.foreign(data.settings) == (i == 2)
		local b = Ui.button(tongue, name, UDim2.new(1, if i == 2 then -20 else -230, 0.5, -3), UDim2.fromOffset(200, high), if on then C.green else C.off, function()
			if not on and ask("Setting", "en", i == 1) and ask("Setting", "ru", i == 2) then
				local now = State.data.settings -- свежие данные могли ещё не дойти
				now.en, now.ru = i == 1, i == 2
				Ui.speak(L.pick(now), L.turner())
				State.changed:Fire(State.data)
			end
		end, { anchor = V2(1, 0.5), px = 28 })
		b.label.AutoLocalize = false
	end
	local f = row(4, L.t("codes"))
	local slot = Ui.panel(f, UDim2.new(0, 270, 0.5, -3), UDim2.new(1, -510, 0, high - 2), Ui.WHITE, V2(0, 0.5), "plank")
	local box = Ui.new("TextBox", {
		BackgroundTransparency = 1, Position = UDim2.fromOffset(18, 0), Size = UDim2.new(1, -36, 1, -6), Text = typed, PlaceholderText = L.t("code_hint"), TextSize = 27, PlaceholderColor3 = C.off,
		FontFace = Ui.font(), TextColor3 = Ui.INK, ClearTextOnFocus = false, TextXAlignment = LEFT,
	}, slot)
	box:GetPropertyChangedSignal("Text"):Connect(function()
		typed = box.Text
	end)
	local how = row(5, L.t("how"))
	Ui.button(how, L.t("how_open"), UDim2.new(1, -20, 0.5, -3), UDim2.fromOffset(200, high), C.green, function()
		Windows.open("guide")
	end, { anchor = V2(1, 0.5), px = 28 })
	Ui.button(how, L.t("hints_again"), UDim2.new(1, -230, 0.5, -3), UDim2.fromOffset(270, high), C.blue, function()
		if ask("Teach.Again") then
			Teach.again()
			Hud.toast(L.t("hints_ok"))
		end
	end, { anchor = V2(1, 0.5), px = 28 })
	Ui.button(f, L.t("redeem"), UDim2.new(1, -20, 0.5, -3), UDim2.fromOffset(200, high), C.green, function()
		if ask("Codes.Redeem", box.Text) then
			Hud.toast(L.t("code_ok"))
			box.Text = ""
			Sound.play("win")
		end
	end, { anchor = V2(1, 0.5), px = 28 })
end

---------------------------------------------------------------------------
-- Лист окна
---------------------------------------------------------------------------
function Windows.close()
	current, Hud.window = nil, nil
	table.clear(timers)
	Hud.leadButton = nil
	if frame then
		frame:Destroy()
		frame, body, kept, panel, tired = nil, nil, nil, nil, nil
		Hud.quiet(false)
	end
end

function Windows.rebuild()
	if not current or not body or not State.data then
		return
	end
	local at: Vector2? = nil
	local list = body:FindFirstChild("List")
	-- Магазин перестраивается, только когда на карточках что-то изменилось: иначе звери на афишах вздрагивали бы от каждой монеты.
	if odds then
		goods = ""
	elseif current == "shop" then
		local data = State.data
		local key = { tostring(L.ru), L.num(data.rate), tostring(data.best), tostring(data.coinMult), tostring(data.slots), tostring(data.stats.magnet), HttpService:JSONEncode(data.purchases) }
		for id in Products.passes do
			table.insert(key, tostring(Goods.bought(data, id)))
		end
		local now = table.concat(key, "|")
		if list and now == goods then
			return
		end
		goods = now
	end
	if list and list:IsA("ScrollingFrame") then
		at = list.CanvasPosition
	end
	table.clear(timers)
	for _, o in body:GetChildren() do
		if not kept or o ~= kept.list then
			o:Destroy()
		end
	end
	panel, tired, home = nil, nil, nil
	Ui.least(if zoom ~= 1 then zoom else nil)
	if not gambled(body, State.data) then
		builders[current](body, State.data)
	end
	Ui.least()
	local fresh = body:FindFirstChild("List")
	local to = at or home
	if to and fresh and fresh:IsA("ScrollingFrame") then
		fresh.CanvasPosition = to
	end
	for _, run in timers do
		run()
	end
end

-- Рамка окна: шапка цвета своей кнопки меню, наклейка, крупное название. Соседние окна справа вкладками.
local TAB: { [string]: string } = {
	pets = "storm_wolf.normal", nests = "nest", index = "leaf_pangolin.normal", garage = "sled_husky", upgrades = "mill_2", rebirth = "tuft", tracks = "w_pine", trade = "stall", top = "podium",
	m_today = "treat", shop = "potion_luck", potions = "potion_speed",
}
-- Окно, которое строит другой модуль: шапка, крестик и правила те же.
local own: { [string]: any } = {
	potions = { color = C.violet, body = C.cyan, tabs = { "potions" } },
	tracks = { color = C.leaf, body = C.cyan, tabs = { "tracks" } }, -- его зовёт «Старт»
	top = { color = C.pink, body = C.violet, tabs = { "top" } }, -- его зовёт доска в лагере
}
-- size: небольшое окно своего размера, на телефоне увеличено до его высоты.
function Windows.add(name: string, pic: string, color: Color3, back: Color3, run: (Frame, any) -> (), size: Vector2?)
	TAB[name], own[name], builders[name] = pic, { color = color, body = back, tabs = { name }, size = size }, run
end

local PRICED = { upgrades = true, garage = true, trade = true }
local purse: TextLabel? = nil
local function showPurse()
	if purse and State.data then
		purse.Text = L.num((Env.player:GetAttribute("Coins") :: number?) or State.data.coins)
	end
end
local function build(name: string)
	purse = nil
	local sign: any = own[name]
	for _, row in Hud.SIGNS do
		if table.find(row.tabs, name) then
			sign = row
		end
	end
	-- На телефоне окно почти во всю высоту, под кнопками Roblox (Ui.room).
	local small: Vector2? = sign.size
	big = Ui.phone() and name ~= "admin" and not small
	local w, h, down = 930, 600, 0
	zoom = 1
	if big then
		w, h, zoom, down = Ui.room(name == "pets")
	elseif small then
		w, h, zoom = small.X, small.Y, math.min(1.6, Ui.fill(small.X, small.Y + 58))
	end
	if name == "pets" and not big then -- плитки зверей крупнее: окно шире, пока справа от кнопок лагеря есть место
		local view = Env.view()
		w = math.clamp(math.max(1180, view.X * 720 / view.Y) - 270, 930, 1000)
	end
	W, H = w - (if big then 44 else 56), h - (if big then 110 else 122)
	local f = Ui.sheet(layer, if big or small and Ui.phone() then UDim2.new(0.5, 0, 0.5, if small then 14 else down) else UDim2.new(0.5, if small then 0 elseif w > 930 then 104 else 88, 0.5, 26), UDim2.fromOffset(w, h), sign.color, sign.body, zoom)
	local px = if big then 108 else 144
	if TAB[name] then
		Ui.sticker(f, TAB[name], UDim2.fromOffset(if big then 58 else 70, if big then 38 else 24), UDim2.fromOffset(px, px)).Rotation = -6
	else
		Ui.pic(f, "gear", UDim2.fromOffset(if big then 58 else 68, 38), UDim2.fromOffset(px * 0.7, px * 0.7), nil, V2(0.5, 0.5))
	end
	-- Вкладки только у питомцев: у яиц и коллекции нет ни своей кнопки, ни своего места в лагере.
	local x, left = w - (if big then 84 else 74), if big then 112 else 146
	for i = if name == "pets" then #sign.tabs else 0, 1, -1 do
		local tab = sign.tabs[i]
		if tab ~= name then
			local text = L.t(tab)
			local w = Ui.wide(text, 22) + 34
			x -= w + 8
			local b = Ui.new("ImageButton", { Name = "Tab", BackgroundTransparency = 1, AutoButtonColor = false, Position = UDim2.fromOffset(x, 18), Size = UDim2.fromOffset(w, 44) }, f)
			Ui.pic(b, "flat", UDim2.new(), UDim2.fromScale(1, 1), sign.color:Lerp(Ui.INK, 0.3))
			Ui.text(b, text, UDim2.new(), UDim2.fromScale(1, 1), 22)
			if Hud.marks[tab] then
				Ui.badge(b, UDim2.new(1, -4, 0, 4), 15).Name = "Mark"
			end
			b.Activated:Connect(function()
				Sound.play("click")
				Windows.open(tab)
			end)
		end
	end
	local title = L.t(name)
	if big and PRICED[name] then
		-- Деньги на экране лагеря окно закрыло: они тут.
		x -= 158
		Ui.sticker(f, "coin", UDim2.fromOffset(x + 26, 38), UDim2.fromOffset(52, 52))
		purse = Ui.text(f, "", UDim2.fromOffset(x + 52, 14), UDim2.fromOffset(100, 48), 30, { align = LEFT })
		showPurse()
	end
	local size = Ui.fitpx(title, x - left - 14, if big then 48 else 54, true)
	Ui.title(f, title, UDim2.fromOffset(left, 38 - size / 2 + (if big then 0 else 2)), size)
	local close = Ui.button(f, "", if big then UDim2.new(1, -44, 0, 40) else UDim2.new(1, -14, 0, 14), UDim2.fromOffset(70, 75), C.yellow, Windows.close, { anchor = V2(0.5, 0.5), pic = "octo" })
	Ui.pic(close.frame, "cross", UDim2.new(0.5, 0, 0.5, -3), UDim2.fromOffset(34, 34), Ui.INK, V2(0.5, 0.5))
	close.frame.Name, close.frame.Rotation = "Close", 6
	body = Ui.box(f, if big then UDim2.fromOffset(22, 86) else UDim2.fromOffset(28, 92), UDim2.fromOffset(W, H))
	return f
end

-- stay: не закрывать, если окно уже открыто. Так его открывает круг на снегу.
-- Окно питомцев сразу на этом звере.
function Windows.pick(uid: string)
	selected = uid
	Windows.open("pets", true)
end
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
	doomed, deal, odds, told, picking, going, cutting = nil, nil, nil, nil, nil, false, 0
	Hud.closeResult()
	Windows.close()
	frame = build(name)
	current, Hud.window = name, name
	Hud.quiet(true)
	Windows.rebuild()
	if name == "m_today" then
		task.spawn(function()
			Windows.loadDaily()
			if current == "m_today" then
				refresh()
			end
		end)
	elseif name == "top" then
		task.spawn(loadBoard, board)
		if Env.player:GetAttribute("Admin") == true then
			task.spawn(cut, nil, nil)
		end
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
	showPurse()
	for _, run in timers do
		run()
	end
end

-- «Пока тебя не было».
function Windows.offline(info: any)
	Windows.close()
	local f = Ui.sheet(layer, UDim2.fromScale(0.5, 0.5), UDim2.fromOffset(580, 360), C.orange, C.blue, math.min(1.5, Ui.fill(580, 360)))
	frame = f
	Hud.quiet(true)
	Ui.sticker(f, "mill_2", UDim2.fromOffset(70, 40), UDim2.fromOffset(150, 150)).Rotation = -6
	Ui.title(f, L.t("offline"), UDim2.fromOffset(150, 16), Ui.fitpx(L.t("offline"), 400, 46, true))
	Ui.text(f, L.t("offline_info", L.time(info.seconds)), UDim2.fromOffset(30, 104), UDim2.new(1, -60, 0, 30), 22)
	Ui.text(f, L.t("offline_gain", L.num(info.speed)), UDim2.fromOffset(30, 140), UDim2.new(1, -60, 0, 80), 60, { color = C.yellow })
	Ui.button(f, L.t("great"), UDim2.new(0.5, 0, 1, -36), UDim2.fromOffset(280, 72), C.green, Windows.close, { anchor = V2(0.5, 1), px = 32 })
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
