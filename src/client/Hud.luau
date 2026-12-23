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
local Sim = require(Shared:WaitForChild("Sim"))
local PetData = require(Shared:WaitForChild("PetData"))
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

local Hud = {
	open = nil :: ((string, boolean?) -> ())?, -- открыть окно по имени, ставит Windows
	run_ = nil :: (() -> ())?, -- начать заезд, ставит Main
	train_ = nil :: ((string) -> ())?, -- тренировать зверя, ставит Main
	training = false, -- идёт тренировка: заезд, окна и круги лагеря ждут
	-- Стрелки указателя. Внутри окна это вкладки.
	SIGNS = {
		{ id = "m_pets", tabs = { "pets", "nests", "index" } },
		{ id = "m_sled", tabs = { "garage", "upgrades", "rebirth" } },
		{ id = "m_trail", tabs = { "tracks", "trade", "top" } },
		{ id = "m_today", tabs = { "quests", "gifts", "daily" } },
		{ id = "shop", tabs = { "shop" } },
		{ id = "settings", tabs = { "settings" } },
	},
	marks = {} :: { [string]: boolean }, -- где игрока что-то ждёт
	hint = "", -- подсказка в лагере, её выбирает CampView
}
local C, V2 = Ui.C, Vector2.new
local LEFT, RIGHT = Enum.TextXAlignment.Left, Enum.TextXAlignment.Right
local camp: Frame, ride: Frame, over: Frame, pops: Frame, popsTop: Frame, cover: Frame, flash: Frame
local refs: { [string]: any } = {}
local shownSpeed, shownCoins = 0, 0
local danger: { Frame } = {}
local lines: { { f: Frame, a: number, r: number, v: number } } = {}
local mobile = UserInputService.TouchEnabled and not UserInputService.KeyboardEnabled

---------------------------------------------------------------------------
-- Лагерь
---------------------------------------------------------------------------
local function buildSignpost(parent: Instance)
	local post = Ui.box(parent, UDim2.fromOffset(16, 124), UDim2.fromOffset(230, 640))
	Ui.scale(post, if mobile then 1.16 else 1) -- больше нельзя: нижняя стрелка уходит под край телефона
	Ui.new("Frame", { BackgroundColor3 = Ui.C.timber, Position = UDim2.fromOffset(38, -8), Size = UDim2.fromOffset(17, 900), BorderSizePixel = 0 }, post)
	Ui.new("Frame", { BackgroundColor3 = Ui.C.timber:Lerp(Ui.INK, 0.45), Position = UDim2.fromOffset(49, -8), Size = UDim2.fromOffset(6, 900), BorderSizePixel = 0 }, post)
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
	local LOOK = { { C.red, 186, -1.6 }, { C.blue, 172, 1.2 }, { C.green, 180, -0.8 }, { C.gold, 176, 1.6 }, { C.red, 164, -1.2 }, { C.timber, 158, 0.8 } }
	for i, sign in Hud.SIGNS do
		local look = LOOK[i]
		local b = Ui.button(post, L.t(sign.id), UDim2.fromOffset(4 + i % 2 * 6, (i - 1) * 68), UDim2.fromOffset(look[2] :: number, 58), look[1] :: Color3, function()
			if Hud.open then
				-- Открываем ту вкладку, где что-то ждёт.
				local tab = sign.tabs[1]
				for _, name in sign.tabs do
					if Hud.marks[name] then
						tab = name
						break
					end
				end
				Hud.open(tab)
			end
		end, { pic = "arrow", px = 29, align = LEFT })
		b.label.Position = UDim2.fromOffset(24, 0)
		b.frame.Rotation = look[3] :: number
		local mark = Ui.pic(b.frame, "slot", UDim2.new(1, -52, 0, 12), UDim2.fromOffset(27, 27), Ui.CREAM)
		Ui.text(mark, "", UDim2.new(), UDim2.fromScale(1, 1), 19)
		mark.Visible = false
		refs["sign" .. i] = mark
	end
end

-- Записка: светлый кусок фанеры.
local function note(parent: Instance, pos: UDim2, size: UDim2, anchor: Vector2, onClick: () -> ()): Ui.Button
	return Ui.button(parent, "", pos, size, C.pale, onClick, { pic = "card", anchor = anchor })
end

local function buildCamp()
	local safe
	camp, safe = Ui.screen("Camp", 1)
	refs.speed = Ui.text(safe, "0", UDim2.fromOffset(22, -4), UDim2.fromOffset(260, 46), 46, { align = LEFT, over = true })
	refs.rate = Ui.text(safe, "", UDim2.fromOffset(24, 38), UDim2.fromOffset(280, 24), 19, { align = LEFT, over = true })
	Ui.pic(safe, "coin", UDim2.fromOffset(20, 66), UDim2.fromOffset(38, 38))
	refs.coins = Ui.text(safe, "0", UDim2.fromOffset(64, 64), UDim2.fromOffset(200, 42), 34, { align = LEFT, over = true })
	refs.mult = Ui.text(safe, "", UDim2.fromOffset(64, 74), UDim2.fromOffset(80, 26), 19, { align = LEFT, over = true })
	buildSignpost(safe)

	local bottom = Ui.box(camp, UDim2.new(0.5, 0, 1, -22), UDim2.fromOffset(900, 100), V2(0.5, 1))
	refs.bottom = bottom
	refs.go = Ui.button(bottom, L.t("go"), UDim2.new(0.5, 0, 1, 0), UDim2.fromOffset(312, 90), C.red, function()
		if Hud.run_ then
			Hud.run_()
		end
	end, { anchor = V2(0.5, 1), px = 48 })
	refs.best = Ui.text(bottom, "", UDim2.new(0.5, 0, 1, -98), UDim2.fromOffset(420, 26), 22, { anchor = V2(0.5, 1), over = true })
	-- Что делать новичку: на доске, иначе строка терялась на ногах персонажа.
	refs.hintBoard = Ui.pic(bottom, "slot", UDim2.new(0.5, 0, 1, -128), UDim2.fromOffset(0, 48), C.timber, V2(0.5, 1))
	refs.hint = Ui.text(refs.hintBoard, "", UDim2.new(), UDim2.new(1, 0, 1, -2), 26, { color = Ui.CREAM })
	-- Ближайший дикий зверь трассы: ради него и едем.
	local beast = note(bottom, UDim2.new(0.5, -172, 1, -2), UDim2.fromOffset(256, 84), V2(1, 1), function()
		if Hud.open then
			Hud.open("tracks")
		end
	end)
	refs.beast = beast
	refs.beastName = Ui.text(beast.frame, "", UDim2.fromOffset(98, 14), UDim2.new(1, -106, 0, 28), 22, { align = LEFT })
	refs.beastFar = Ui.text(beast.frame, "", UDim2.fromOffset(98, 42), UDim2.new(1, -106, 0, 26), 19, { align = LEFT, color = Ui.DIM })
	-- Начать заново: сколько осталось, а когда готово, доска золотая.
	local reb = note(bottom, UDim2.new(0.5, 172, 1, -2), UDim2.fromOffset(236, 84), V2(0, 1), function()
		if Hud.open then
			Hud.open("rebirth")
		end
	end)
	refs.rebirth = reb
	refs.rebirthText = Ui.text(reb.frame, L.t("rebirth"), UDim2.fromOffset(18, 12), UDim2.new(1, -36, 0, 28), 22, { align = LEFT })
	refs.rebirthNeed = Ui.text(reb.frame, "", UDim2.fromOffset(18, 36), UDim2.new(1, -36, 0, 22), 17, { align = LEFT, color = Ui.DIM })
	refs.rebirthBar, refs.rebirthFill = Ui.bar(reb.frame, UDim2.new(0, 18, 1, -20), UDim2.new(1, -36, 0, 7), C.gold)

	refs.sky = Ui.text(safe, "", UDim2.new(0.5, 0, 0, -2), UDim2.fromOffset(600, 28), 23, { anchor = V2(0.5, 0), over = true })
	refs.event = Ui.text(safe, "", UDim2.new(0.5, 0, 0, 26), UDim2.fromOffset(700, 26), 19, { anchor = V2(0.5, 0), over = true })
	-- Путь каюра: одна цель, всегда на экране.
	local step = note(safe, UDim2.new(1, -20, 0, -4), UDim2.fromOffset(312, 96), V2(1, 0), function()
		Hud.follow()
	end)
	refs.step = step
	refs.stepText = Ui.text(step.frame, "", UDim2.fromOffset(98, 14), UDim2.new(1, -110, 0, 44), 21, { align = LEFT, wrap = true })
	refs.stepBar, refs.stepFill = Ui.bar(step.frame, UDim2.new(0, 98, 1, -24), UDim2.new(1, -196, 0, 8), C.red)
	refs.stepHave = Ui.text(step.frame, "", UDim2.new(1, -92, 1, -32), UDim2.fromOffset(76, 24), 17, { align = RIGHT, color = Ui.DIM })
	refs.boosts = Ui.text(safe, "", UDim2.new(1, -24, 0, 104), UDim2.fromOffset(300, 110), 20, { anchor = V2(1, 0), align = RIGHT, over = true, top = true })
	-- Стартовый набор: волк стоит сам, под ним ценник.
	local starter = Ui.button(camp, "", UDim2.new(1, -22, 0.56, 0), UDim2.fromOffset(196, 214), C.pale, function()
		Hud.buy("StarterPack")
	end, { pic = "card", anchor = V2(1, 0.5) })
	starter.frame.ImageTransparency = 1
	PetIcon.pet(starter.frame, "storm_wolf", "normal", UDim2.fromScale(0.5, 0.4), UDim2.fromOffset(200, 200))
	local price = Ui.pic(starter.frame, "chip", UDim2.new(0.5, 0, 1, 0), UDim2.fromOffset(190, 46), C.gold, V2(0.5, 1))
	Ui.text(price, L.name(Products.products.StarterPack), UDim2.fromOffset(14, 0), UDim2.new(1, -28, 1, -4), 22, { align = LEFT, color = Ui.CREAM })
	refs.starterPrice = Ui.text(price, "", UDim2.fromOffset(14, 0), UDim2.new(1, -28, 1, -4), 22, { align = RIGHT, color = Ui.CREAM })
	refs.starter = starter
end

---------------------------------------------------------------------------
-- Приборы заезда
---------------------------------------------------------------------------
local CHASE = 400 -- длина тропы погони
local function buildRide()
	local safe
	ride, safe = Ui.screen("Ride", 1)
	refs.dist = Ui.text(safe, "0", UDim2.fromOffset(22, -6), UDim2.fromOffset(420, 62), 60, { align = LEFT, over = true })
	refs.ahead = Ui.text(safe, "", UDim2.fromOffset(25, 54), UDim2.fromOffset(420, 26), 20, { align = LEFT, over = true })
	-- Погоня: сани слева, хранитель подбирается к ним справа.
	local chase = Ui.box(safe, UDim2.new(0.5, 0, 0, -8), UDim2.fromOffset(CHASE, 90), V2(0.5, 0))
	refs.chase = chase
	for i = 0, 10 do
		Ui.new("Frame", { BackgroundColor3 = Ui.CREAM, Position = UDim2.new(i / 10, 0, 0, 52 - (if i % 5 == 0 then 12 else 7)), Size = UDim2.fromOffset(3, if i % 5 == 0 then 12 else 7), AnchorPoint = V2(0.5, 0), BorderSizePixel = 0 }, chase)
	end
	refs.chaseLine = Ui.new("Frame", { BackgroundColor3 = Ui.CREAM, Position = UDim2.fromOffset(0, 52), Size = UDim2.fromOffset(CHASE, 5), BorderSizePixel = 0 }, chase)
	refs.chaseText = Ui.text(chase, "", UDim2.fromOffset(0, 60), UDim2.new(1, 0, 0, 26), 21, { over = true })
	-- Добыча.
	Ui.pic(safe, "coin", UDim2.new(1, -58, 0, 2), UDim2.fromOffset(38, 38))
	refs.runCoins = Ui.text(safe, "0", UDim2.new(1, -66, 0, 0), UDim2.fromOffset(240, 42), 36, { anchor = V2(1, 0), align = RIGHT, over = true })
	Ui.pic(safe, "egg", UDim2.new(1, -58, 0, 46), UDim2.fromOffset(38, 38))
	refs.runEggs = Ui.text(safe, "", UDim2.new(1, -66, 0, 44), UDim2.fromOffset(240, 40), 27, { anchor = V2(1, 0), align = RIGHT, over = true })
	refs.combo = Ui.text(safe, "", UDim2.new(1, -24, 0, 92), UDim2.fromOffset(300, 44), 40, { anchor = V2(1, 0), align = RIGHT, over = true })
	refs.comboScale = Ui.scale(refs.combo)
	refs.comboCoins = Ui.text(safe, "", UDim2.new(1, -24, 0, 134), UDim2.fromOffset(300, 24), 20, { anchor = V2(1, 0), align = RIGHT, over = true })
	refs.powers = Ui.text(safe, "", UDim2.fromOffset(25, 86), UDim2.fromOffset(320, 80), 20, { align = LEFT, over = true, top = true })
	-- Свист и прыжок.
	local nitro = Ui.button(ride, L.t("mush"), UDim2.new(1, -28, 1, -26), UDim2.fromOffset(148, 148), C.timber, function()
		Controls.nitro = true
	end, { anchor = V2(1, 1), px = 38, pic = "octo" })
	local back, energy = Ui.bar(nitro.frame, UDim2.new(0.5, 0, 0.66, 0), UDim2.fromOffset(78, 8), C.gold, V2(0.5, 0.5))
	back.BackgroundColor3 = Ui.INK
	refs.nitro, refs.energy, refs.energyBack = nitro, energy, back
	local jump = Ui.button(ride, L.t("jump"), UDim2.new(1, -190, 1, -26), UDim2.fromOffset(108, 108), C.blue, function()
		Controls.jump = true
	end, { anchor = V2(1, 1), px = 27, pic = "octo" })
	refs.jump = jump
	if not mobile then
		Ui.text(nitro.frame, "Shift", UDim2.fromScale(0, 0.13), UDim2.new(1, 0, 0, 22), 17, { color = Ui.CREAM })
		Ui.text(jump.frame, "Space", UDim2.fromScale(0, 0.12), UDim2.new(1, 0, 0, 18), 14, { color = Ui.CREAM })
	end
	refs.rideHint = Ui.text(ride, "", UDim2.new(0.5, 0, 1, -44), UDim2.fromOffset(760, 40), 28, { anchor = V2(0.5, 1), over = true })
	-- Края темнеют красным, когда хранитель рядом.
	for i, spec in { { UDim2.fromScale(0, 0), UDim2.fromScale(1, 0.2), 90 }, { UDim2.fromScale(0, 0.72), UDim2.fromScale(1, 0.28), -90 }, { UDim2.fromScale(0, 0), UDim2.fromScale(0.16, 1), 0 }, { UDim2.fromScale(0.84, 0), UDim2.fromScale(0.16, 1), 180 } } do
		local f = Ui.new("Frame", { BackgroundColor3 = Color3.fromHex("B3121F"), BackgroundTransparency = 1, Position = spec[1], Size = spec[2], BorderSizePixel = 0, ZIndex = 0 }, ride)
		Ui.new("UIGradient", { Transparency = NumberSequence.new(0, 1), Rotation = spec[3] }, f)
		danger[i] = f
	end
	-- Полосы скорости от центра к краям.
	for i = 1, 14 do
		local f = Ui.new("Frame", { BackgroundColor3 = Ui.WHITE, BackgroundTransparency = 1, AnchorPoint = V2(0.5, 0.5), Size = UDim2.fromOffset(120, 3), BorderSizePixel = 0, ZIndex = 0 }, ride)
		table.insert(lines, { f = f, a = i / 14 * math.pi * 2 + math.random() * 0.3, r = math.random(), v = 0.8 + math.random() * 0.8 })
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

-- Пока открыто окно, на экране остаются только указатель и деньги.
local quiet = false
function Hud.quiet(on: boolean): boolean
	local was = quiet
	quiet = on
	for _, key in { "bottom", "sky", "event", "boosts" } do
		refs[key].Visible = not on
	end
	refs.step.frame.Visible = not on and refs.stepFill:GetAttribute("On") == true
	refs.starter.frame.Visible = not on and refs.starterPrice:GetAttribute("On") == true
	return was
end

local function showMarks()
	for i, sign in Hud.SIGNS do
		local n = 0
		for _, tab in sign.tabs do
			n += if Hud.marks[tab] then 1 else 0
		end
		local mark = refs["sign" .. i]
		mark.Visible = n > 0;
		(mark:FindFirstChildOfClass("TextLabel") :: TextLabel).Text = tostring(n)
	end
end

function Hud.dot(name: string, on: boolean)
	if Hud.marks[name] ~= on then
		Hud.marks[name] = on
		showMarks()
	end
end

-- Отметки «здесь что-то ждёт» и цифры лагеря.
function Hud.refresh(data: any)
	local need = Balance.rebirthNeed(data.rebirths)
	local ready = data.speed >= need
	refs.rebirthFill.Size = UDim2.fromScale(math.clamp(math.log10(1 + data.speed) / math.log10(1 + need), 0.04, 1), 1)
	refs.rebirthBar.Visible = not ready
	refs.rebirthNeed.Text = if ready then L.t("rebirth_ready") else L.t("rebirth_at", L.num(need))
	refs.rebirth.set(if ready then C.gold else C.pale)
	refs.rebirth.frame.Visible = data.runs >= 3 or data.rebirths > 0 -- в первые минуты «начать заново» только сбивает
	refs.rebirthText.TextColor3 = if ready then Ui.CREAM else Ui.INK
	refs.rebirthNeed.TextColor3 = if ready then Ui.CREAM else Ui.DIM
	Hud.dot("rebirth", ready)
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
	refs.starterPrice:SetAttribute("On", Hud.sold("StarterPack") and (data.purchases.StarterPack or 0) == 0 and data.runs >= 3)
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
		local prize = Ui.box(refs.step.frame, UDim2.fromOffset(6, 6), UDim2.fromOffset(88, 84))
		prize.Name = "Prize"
		PetIcon.item(prize, step.item or "coins", UDim2.fromScale(0.5, 0.5), if step.item then 88 else 66)
		refs.stepText.Text = stepText(step)
	end
	refs.stepFill.Size = UDim2.fromScale(math.clamp(data.journey.Have / step.goal, 0.03, 1), 1)
	-- То же число, что в словах цели, без сокращения. Полоска занимает место, которое оно оставило.
	refs.stepHave.Text = L.t("of", L.far(data.journey.Have), L.far(step.goal))
	refs.stepBar.Size = UDim2.new(1, -124 - Ui.wide(refs.stepHave.Text, refs.stepHave.TextSize), 0, 8)
end

-- Нажатие на цель ведёт туда, где она выполняется.
local WHERE = { hatch = "nests", sled = "garage", tread = "upgrades", up = "upgrades", level = "pets", fuse = "pets", rebirth = "rebirth", index = "index", trade = "trade", drill = "pets" }
function Hud.follow()
	local step = State.data and Journey.steps[State.data.journey.Step]
	if not step then
		return
	end
	local window = WHERE[step.kind]
	if window and Hud.open then
		Hud.open(window)
	elseif not window and Hud.run_ then
		Hud.run_()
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

local shownBeast = ""
local function showBeast(data: any)
	local w = Hud.nextWild(data)
	local known = w ~= nil and Hud.knows(data, w.pet)
	local key = if w then `{w.pet}:{known}` else "none"
	if key == shownBeast then
		return
	end
	shownBeast = key
	local old = refs.beast.frame:FindFirstChildOfClass("ViewportFrame")
	if old then
		old:Destroy()
	end
	if w then
		PetIcon.pet(refs.beast.frame, w.pet, "normal", UDim2.new(0, 50, 0.48, 0), UDim2.fromOffset(98, 98), not known)
		local pet = PetData.pets[w.pet]
		refs.beastName.Text = if known then L.name(pet) else L.t("some_" .. pet.rarity)
		refs.beastFar.Text = L.t("beast_far", L.far(w.d))
	else
		refs.beastName.Text, refs.beastFar.Text = L.t("all_caught"), ""
	end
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
	refs.coins.Text = L.num(shownCoins)
	tickAt -= dt
	if tickAt > 0 then
		return
	end
	tickAt = 0.25
	refs.mult.Position = UDim2.fromOffset(74 + Ui.wide(refs.coins.Text, 34), 74)
	refs.rate.Text = L.t("rate", L.num((Env.player:GetAttribute("Rate") :: number?) or data.rate))
	local now = Workspace:GetServerTimeNow()
	local ready = false
	for _, nest in data.nests do
		ready = ready or nest.at <= now
	end
	Hud.dot("nests", ready)
	showBeast(data)
	local weather = Weather.of((Workspace:GetAttribute("Window") :: number?) or 0)
	local novice = data.runs < 3 -- погода трассы и часы йети пока ни о чём не говорят
	refs.sky.Text = if novice then "" else `{L.name(weather)}: {if L.ru then weather.dru else weather.den}. {L.time(((Workspace:GetAttribute("WindowEnds") :: number?) or now) - now)}`
	refs.hint.Text = if Hud.hint ~= "" then L.t(Hud.hint) else ""
	refs.hintBoard.Visible = Hud.hint ~= ""
	refs.hintBoard.Size = UDim2.fromOffset(Ui.wide(refs.hint.Text, 26) + 48, 48)
	refs.rate.TextColor3 = if Env.player:GetAttribute("Training") then Color3.fromHex("FFC94A") else Ui.CREAM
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
	local event = (Workspace:GetAttribute("YetiEvent") :: number?) or 0
	local on = event > now
	local period = (Workspace:GetAttribute("YetiPeriod") :: number?) or 1200
	refs.event.Text = if on then `{L.t("event_on")}. {L.time(event - now)}` elseif novice then "" else L.t("event_in", L.time(period - now % period))
	refs.event.TextSize = if on then 26 else 19
end

---------------------------------------------------------------------------
-- Заезд
---------------------------------------------------------------------------
local wasReady, hintUntil, chaser = false, 0, 0
local glow = 0 -- сила красных краёв сейчас
local hushed = false
local skipLine: TextLabel? = nil
function Hud.runStart(s: any, intro: boolean)
	hushed = false
	camp.Visible = false
	ride.Visible = true
	local old = refs.chase:FindFirstChild("Sled")
	if old then
		old:Destroy()
	end
	if State.data then
		local view = PetIcon.thing(refs.chase, State.data.sled, UDim2.fromOffset(-14, 26), UDim2.fromOffset(74, 74))
		view.Name = "Sled"
	end
	chaser, glow = 0, 0
	wasReady = false
	refs.nitro.set(C.timber)
	-- Кнопки выезжают снизу: на стыке фильма и погони экран не меняется за один кадр.
	for button, x in { [refs.nitro.frame] = -28, [refs.jump.frame] = -190 } do
		button.Position = UDim2.new(1, x, 1, 160)
		Ui.tween(button, 0.4, { Position = UDim2.new(1, x, 1, -26) }, Enum.EasingStyle.Quad)
	end
	Hud.combo(0)
	refs.rideHint.Text = ""
end

-- Слой поверх заезда и кнопки, на которые показывает обучение.
function Hud.top(): Frame
	return popsTop
end
function Hud.press(id: string, size: number)
	(if id == "jump" then refs.jump else refs.nitro).scale.Scale = size
end

function Hud.runEnd()
	ride.Visible = false
	camp.Visible = true
end

-- Приборы заезда: на время сцены спасения их нет.
-- calm: только кнопки. Тропа погони легла бы на морду Бо, пока камера ещё на нём.
function Hud.riding(on: boolean, calm: boolean?)
	ride.Visible = on
	hushed = calm == true
end
-- Сцену можно пропустить касанием: мелкая строка внизу, иначе об этом не узнать.
function Hud.skip(on: boolean)
	if on and not skipLine then
		skipLine = Ui.text(pops, L.t("skip"), UDim2.new(0.5, 0, 1, -22), UDim2.fromOffset(400, 28), 22, { anchor = V2(0.5, 1), over = true })
	elseif not on and skipLine then
		skipLine:Destroy()
		skipLine = nil
	end
end

function Hud.coin()
	refs.runCoins.TextSize = 42
end

-- Серия близких проездов: растёт число и множитель монет.
function Hud.combo(n: number)
	refs.combo.Text = if n > 1 then L.t("combo", n) elseif n == 1 then L.t("close") else ""
	refs.comboCoins.Text = if n > 1 then L.t("combo_coins", L.num(Balance.comboMult(n))) else ""
	refs.combo.TextSize = if n > 1 then math.min(58, 38 + n) else 26
	refs.comboScale.Scale = if n > 0 then 1.25 else 1
end

function Hud.run(s: any, dt: number)
	refs.comboScale.Scale += (1 - refs.comboScale.Scale) * math.min(1, dt * 9)
	local powers = {}
	if s.shields > 0 then
		table.insert(powers, L.count("s_shields", s.shields))
	end
	if s.magnet > 0 then
		table.insert(powers, L.t("magnet_left", math.ceil(s.magnet)))
	end
	refs.powers.Text = table.concat(powers, "\n")
	refs.dist.Text = L.t("far", L.far(s.d))
	local nextZone = Zones.list[s.zone + 1]
	refs.ahead.Text = if nextZone then L.t("ahead", L.t("z_" .. nextZone.id), L.far(nextZone.start - s.d)) else L.t("z_" .. Zones.list[s.zone].id)
	local mult = if State.data then State.data.coinMult else 1
	refs.runCoins.Text = L.num(math.floor((s.coins * (1 + s.stats.coins) + Balance.distanceCoins(s.d)) * mult)) -- как в Runs: иначе итог не сойдётся с табло
	refs.runCoins.TextSize += (36 - refs.runCoins.TextSize) * math.min(1, dt * 10)
	refs.runEggs.Text = L.t("of", math.min(#s.eggs, s.stats.basket), s.stats.basket) .. (if #s.eggs > s.stats.basket then ` +{#s.eggs - s.stats.basket}` else "")
	-- Поймали: кнопки уже ни к чему, а тропа погони легла бы на морду хранителя.
	refs.chase.Visible = not s.intro and not s.caught and not hushed
	refs.nitro.frame.Visible, refs.jump.frame.Visible = not s.caught, not s.caught
	-- Погоня.
	if chaser ~= s.zone then
		chaser = s.zone
		local old = refs.chase:FindFirstChild("Guard")
		if old then
			old:Destroy()
		end
		local view = PetIcon.pet(refs.chase, Zones.list[s.zone].guard, "normal", UDim2.new(), UDim2.fromOffset(88, 88))
		view.Name = "Guard"
		refs.guard = view
	end
	local near = math.clamp(1 - s.lead / 75, 0, 1)
	local x = 40 + math.clamp(s.lead / Balance.LEAD_MAX, 0, 1) * (CHASE - 40)
	refs.guard.Position = UDim2.fromOffset(x, 24 - math.abs(math.sin(s.t * (9 + near * 5))) * (4 + near * 6))
	local color = Ui.CREAM:Lerp(Color3.fromHex("FF6A4D"), math.clamp(near * 1.6, 0, 1))
	refs.chaseLine.BackgroundColor3 = color
	refs.chaseText.TextColor3 = color
	refs.chaseText.Text = if s.held > 0 then L.t("held", math.ceil(s.held)) else L.t("behind", math.max(0, math.floor(s.lead)))
	local pulse = if s.caught then 0 else near * (0.28 + 0.14 * math.sin(s.t * (6 + near * 10)))
	glow += (pulse - glow) * (1 - math.exp(-dt * 8))
	for _, f in danger do
		f.BackgroundTransparency = 1 - glow
	end
	refs.energy.Size = UDim2.fromScale(math.clamp(s.energy, 0, 1), 1)
	local ready = s.energy >= Sim.MIN_ENERGY and s.nitro <= 0
	if ready ~= wasReady then
		wasReady = ready
		refs.nitro.set(if ready then C.red else C.timber)
		if ready and State.data and State.data.runs > 1 and State.data.runs < 6 then
			refs.rideHint.Text = L.t("hint_nitro")
			hintUntil = s.t + 4
		end
	end
	refs.nitro.scale.Scale = if s.energy >= 1 then 1 + 0.05 * math.sin(s.t * 9) elseif ready then 1 else 0.92
	if s.t > hintUntil then
		refs.rideHint.Text = ""
	end
	-- Полосы скорости.
	local power = if s.nitro > 0 then 1 elseif s.boost > 0 then 0.6 else math.clamp((s.v - 110) / 160, 0, 0.35)
	for _, line in lines do
		line.r += dt * line.v * 2.4
		if line.r > 1 then
			line.r -= 1
		end
		local r = 0.28 + line.r * 0.5
		line.f.Position = UDim2.fromScale(0.5 + math.cos(line.a) * r, 0.5 + math.sin(line.a) * r)
		line.f.Rotation = math.deg(line.a)
		line.f.Size = UDim2.fromOffset(60 + 160 * line.r, 3)
		line.f.BackgroundTransparency = 1 - power * 0.75 * line.r
	end
end

-- Надпись над санями: одна за раз, новая сменяет старую. small — короткая и мельче.
local shown: TextLabel? = nil
local function clearPop()
	if shown then
		shown:Destroy()
		shown = nil
	end
end
function Hud.pop(text: string, small: boolean?)
	clearPop()
	local label = Ui.text(pops, text, UDim2.fromScale(0.5, 0.36), UDim2.fromOffset(1100, 70), if small then 32 else 48, { anchor = V2(0.5, 0.5), over = true })
	shown = label
	local scale = Ui.scale(label, if Env.test then 1 else 0.7)
	Ui.tween(scale, 0.18, { Scale = 1 })
	task.delay(if small then 0.7 else 1.2, function()
		if shown ~= label then
			return
		end
		Ui.tween(label, 0.25, { TextTransparency = 1 }, Enum.EasingStyle.Quad)
		Ui.tween(label:FindFirstChildOfClass("UIStroke") :: UIStroke, 0.25, { Transparency = 1 }, Enum.EasingStyle.Quad)
		task.wait(0.27)
		if shown == label then
			clearPop()
		end
	end)
end

-- Доска на верёвках: спускается сверху, висит и уезжает обратно. free: над ней пусто, иначе верёвки легли бы поверх чужих надписей.
local function hang(f: GuiObject, rest: number, hold: number, free: boolean)
	for _, x in if free then { 0.12, 0.88 } else {} do
		Ui.pic(f, "rope", UDim2.new(x, 0, 0, 8), UDim2.fromOffset(12, 480), Color3.fromHex("C9A878"), V2(0.5, 1)).ZIndex = 0
	end
	f.Position = UDim2.new(0.5, 0, 0, if Env.test then rest else -200)
	if Env.test then
		return
	end
	Ui.tween(f, 0.4, { Position = UDim2.new(0.5, 0, 0, rest) })
	task.wait(hold)
	Ui.tween(f, 0.3, { Position = UDim2.new(0.5, 0, 0, -200) }, Enum.EasingStyle.Back, Enum.EasingDirection.In)
	task.wait(0.32)
	f:Destroy()
end

-- Ответы игры висят вверху экрана. В заезде там тропа погони, а под ней урок или вывеска мира: ответ встаёт под ними.
-- Возвращает, докуда занято.
local function taken(): number
	local chase = ride.Visible and refs.chase.Visible
	local board = popsTop:FindFirstChildWhichIsA("ImageLabel") ~= nil
	return (if chase or board then popsTop.Position.Y.Offset else 0) + (if chase then 84 else 0) + (if board then 92 else 0)
end
-- Урок или вывеска, пока ответ ещё висит, встаёт под ним. y: её обычное место.
function Hud.under(y: number): number
	for _, f in pops:GetChildren() do
		y = math.max(y, ((f:GetAttribute("Low") :: number?) or 0) + 6 - popsTop.Position.Y.Offset)
	end
	return y
end

-- Новый мир: его имя на доске.
local sign: ImageLabel? = nil
function Hud.zone(index: number)
	clearPop()
	if sign then
		sign:Destroy()
	end
	local name = L.t("z_" .. Zones.list[index].id)
	local f = Ui.pic(popsTop, "plank", UDim2.new(), UDim2.fromOffset(Ui.wide(name, 46) + 110, 84), C.timber, V2(0.5, 0))
	sign = f
	Ui.text(f, name, UDim2.new(), UDim2.new(1, 0, 1, -6), 46, { color = Ui.CREAM })
	local rest = Hud.under(96)
	task.spawn(hang, f, rest, 1.7, rest == 96)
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
	act()
	Ui.tween(cover, 0.35, { BackgroundTransparency = 1 }, Enum.EasingStyle.Quad)
end

-- Ответы игры висят в полосе над окном и листом итога: кнопок там нет, закрывать нечего.
local prize: ImageLabel? = nil -- доска награды, пока висит
-- Короткое сообщение, одно на экране. Новое сменяет старое и заметно подпрыгивает, даже если слова те же.
-- news: новость не сбивает ответ на нажатие, а ждёт, пока он уйдёт. Из нескольких остаётся последняя.
local toast: ImageLabel? = nil
local later: string? = nil
-- Место сообщения: под доской награды, если она висит.
local function spot(f: ImageLabel): UDim2
	local y = taken()
	y += if prize and prize.Parent then 76 elseif y > 0 then 0 else 20
	f:SetAttribute("Low", y + 38)
	return UDim2.new(0.5, 0, 0, y)
end
function Hud.toast(text: string, news: boolean?)
	if toast and news then
		later = text
		return
	end
	if toast then
		toast:Destroy()
	end
	local f = Ui.pic(pops, "slot", UDim2.new(), UDim2.fromOffset(Ui.wide(text, 22) + 40, 38), C.timber, V2(0.5, 0))
	toast = f
	f.Position = spot(f)
	Ui.text(f, text, UDim2.new(), UDim2.fromScale(1, 1), 22, { color = Ui.CREAM })
	Ui.tween(Ui.scale(f, if Env.test then 1 else 0.7), 0.18, { Scale = 1 })
	task.delay(3, function()
		if toast == f then
			f:Destroy()
			toast = nil
			if later then
				local next = later
				later = nil
				Hud.toast(next)
			end
		end
	end)
end

-- Награда на доске: картинка предмета, за что, что получено. Идут по очереди, и чем дальше очередь, тем короче висит каждая.
local prizes: { { string } } = {}
local prizing = false
function Hud.prize(title: string, item: string, text: string)
	table.insert(prizes, { title, item, text })
	if prizing then
		return
	end
	prizing = true
	while #prizes > 0 do
		-- В сцене вылупления и на тренировке остальные экраны выключены: доска подождёт конца.
		while World.indoors or not (Env.gui :: any).Pops.Enabled do
			task.wait(0.3)
		end
		local row = table.remove(prizes, 1) :: { string }
		local f = Ui.panel(pops, UDim2.new(), UDim2.fromOffset(math.max(300, math.max(Ui.wide(row[1], 21), Ui.wide(row[3], 28)) + 124), 72), C.pale, V2(0.5, 0))
		prize = f
		PetIcon.item(f, row[2], UDim2.new(0, 50, 0.5, 0), if row[2] == "coins" then 54 else 78)
		Ui.text(f, row[1], UDim2.fromOffset(98, 9), UDim2.new(1, -116, 0, 24), 20, { align = LEFT, color = Ui.DIM })
		Ui.text(f, row[3], UDim2.fromOffset(98, 30), UDim2.new(1, -116, 0, 34), 28, { align = LEFT })
		if not Env.test then
			Sound.play("win")
		end
		local rest = taken() + 2
		f:SetAttribute("Low", rest + 72)
		-- Сообщение пришло раньше доски: уступает ей место.
		local note = toast
		if note then
			Ui.tween(note, 0.2, { Position = spot(note) })
		end
		hang(f, rest, if #prizes > 0 then 0.9 else 2.3, rest == 2)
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
	SoldOut = "sold_out", NotEnough = "not_enough", EquipFull = "full", BagFull = "bag_full", Restricted = "restricted", Unavailable = "not_sold", AlreadyOwned = "owned", LimitReached = "owned",
	TooEarly = "too_early", NotComplete = "too_early", Locked = "too_early", AlreadyClaimed = "taken", Empty = "nest_empty", LastPet = "last_pet", Max = "max", NotOwned = "gone", Late = "too_late",
	Tired = "drill_tired", ["Drill.Start:Max"] = "drill_max",
	TooFast = "busy", Busy = "busy", NotReady = "busy", NetworkError = "no_link",
	["Codes.Redeem:NotFound"] = "code_bad", ["Codes.Redeem:Invalid"] = "code_bad", ["Codes.Redeem:AlreadyRedeemed"] = "code_used", ["Codes.Redeem:Locked"] = "code_wait",
	["Run.FreeRevive:Unavailable"] = "taken", ["Pets.Fuse:NotEnough"] = "fuse_why", ["Pets.FuseAll:NotEnough"] = "fuse_why", ["Pets.Feed:NotEnough"] = "none_left", ["Potion.Use:NotEnough"] = "none_left", ["Rebirth:NotEnough"] = "slow",
}
function Hud.fail(name: string, code: string)
	Hud.toast(L.t(ERR[`{name}:{code}`] or ERR[code] or "failed"))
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
	if sign then
		sign:Destroy()
	end
	local f = Ui.box(over, UDim2.new(0.5, 0, 1, -26), UDim2.fromOffset(700, 176), V2(0.5, 1))
	reviveFrame = f
	Ui.text(f, L.t("caught", L.name(PetData.pets[Zones.list[s.zone].guard])), UDim2.fromOffset(0, 0), UDim2.new(1, 0, 0, 52), 44, { over = true })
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
		go.set(if busy then C.timber else C.red)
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
	go = Ui.button(f, L.t("call"), UDim2.new(1, 0, 1, -18), UDim2.fromOffset(440, 88), C.red, function()
		if call == "open" or call == "prompt" then
			call, since, slow = "ask", 0, false
			task.spawn(ask)
		end
	end, { anchor = V2(1, 1), px = 34, align = LEFT })
	go.label.Position, go.label.Size = UDim2.fromOffset(118, 0), UDim2.new(1, -142, 1, 0)
	go.right.Position, go.right.Size = go.label.Position, go.label.Size
	local plate = Ui.pic(go.frame, "octo", UDim2.new(0, 46, 0.5, -10), UDim2.fromOffset(128, 128), C.gold, V2(0.5, 0.5))
	Ui.pic(plate, "bo", UDim2.fromScale(0.5, 0.47), UDim2.fromScale(0.86, 0.86), nil, V2(0.5, 0.5))
	price()
	Ui.button(f, L.t("give_up"), UDim2.new(0, 0, 1, -24), UDim2.fromOffset(188, 64), C.timber, function()
		quit = true
	end, { px = 23, anchor = V2(0, 1) })
	local back, fill = Ui.bar(f, UDim2.new(1, -4, 1, 0), UDim2.fromOffset(318, 7), Ui.CREAM, V2(1, 1))
	back.BackgroundColor3 = Ui.INK
	back.BackgroundTransparency = 0.5
	fill.Size = UDim2.fromScale(1, 1)
	if Env.test then
		return
	end
	local was = call
	while not quit and reviveFrame == f do
		local dt = task.wait()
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

-- Итог заезда: запись в путевом журнале.
function Hud.result(result: any, s: any)
	Hud.closeRevive()
	Hud.closeResult()
	clearPop()
	if owed then
		owed = false
		task.delay(0.4, Hud.toast, L.t("call_late"), false) -- поверх листа, а не под ним
	end
	if not result then
		Hud.toast(L.t("failed"))
		return
	end
	Hud.quiet(true)
	local intro = result.intro
	local far = if intro then s.d else result.distance
	local W, H = 660, if intro then 420 else 500
	local f = Ui.sheet(over, UDim2.fromScale(0.5, 0.53), UDim2.fromOffset(W, H))
	sheet = f
	local dist = Ui.text(f, L.t("far", L.far(far)), UDim2.fromOffset(44, 34), UDim2.fromOffset(420, 84), 80, { align = LEFT })
	if result.best or intro then
		Ui.tag(f, L.t(if intro then "saved" else "record"), UDim2.new(1, -40, 0, 58), 25, C.red, V2(1, 0)).Rotation = 3
	end
	local function line(y: number, text: string)
		Ui.new("Frame", { BackgroundColor3 = C.track, Position = UDim2.fromOffset(44, y), Size = UDim2.new(1, -88, 0, 2), BorderSizePixel = 0 }, f)
		Ui.text(f, text, UDim2.fromOffset(44, y + 10), UDim2.fromOffset(300, 36), 25, { align = LEFT, color = Ui.DIM })
	end
	line(130, L.t("coins"))
	local coins = Ui.text(f, "+" .. L.num(result.coins), UDim2.new(1, -92, 0, 140), UDim2.fromOffset(300, 36), 34, { anchor = V2(1, 0), align = RIGHT })
	Ui.pic(f, "coin", UDim2.new(1, -44, 0, 158), UDim2.fromOffset(40, 40), nil, V2(1, 0.5))
	-- Добыча: пойманные звери и яйца в один ряд.
	local wild = result.wild or {}
	local total = #wild + #result.eggs
	if not intro then
		line(190, L.t("haul"))
		if total == 0 then
			Ui.text(f, L.t("haul_none"), UDim2.new(1, -44, 0, 200), UDim2.fromOffset(320, 36), 25, { anchor = V2(1, 0), align = RIGHT })
		end
		if (result.lost or 0) > 0 then
			Ui.text(f, L.t("eggs_lost", result.lost), UDim2.fromOffset(44, 238), UDim2.fromOffset(210, 54), 17, { align = LEFT, wrap = true, top = true, color = Ui.DIM })
		end
	end
	local gap = math.min(104, 330 / math.max(1, total))
	for i = 1, total do
		local beast = wild[i]
		local card = Ui.panel(f, UDim2.new(1, -44 - (total - i) * gap, 0, 200), UDim2.fromOffset(gap - 8, 100), if beast then Ui.RANK[PetData.pets[beast.s].rarity] else C.card, V2(1, 0))
		if beast then
			PetIcon.pet(card, beast.s, beast.m, UDim2.fromScale(0.5, 0.48), UDim2.fromOffset(108, 108))
		else
			PetIcon.item(card, result.eggs[i - #wild], UDim2.fromScale(0.5, 0.5), 92)
		end
	end
	-- Чего не хватило: самая близкая причина поехать ещё раз.
	if not intro and State.data then
		local best = math.max(State.data.best, result.distance)
		local nextZone = Zones.list[Zones.indexAt(best) + 1]
		local w = Hud.nextWild(State.data)
		local text = if w and w.d > result.distance and w.d - result.distance < 1500
			then L.t("goal_wild", L.far(w.d - result.distance), L.t("some_" .. PetData.pets[w.pet].rarity .. "_low"))
			elseif not result.best and best - result.distance < 1500 then L.t("goal_record", L.far(best - result.distance + 1))
			elseif nextZone then L.t("goal_zone", L.far(nextZone.start - result.distance), L.t("z_" .. nextZone.id))
			else ""
		Ui.new("Frame", { BackgroundColor3 = C.track, Position = UDim2.fromOffset(44, 314), Size = UDim2.new(1, -88, 0, 2), BorderSizePixel = 0 }, f)
		Ui.text(f, text, UDim2.fromOffset(44, 324), UDim2.new(1, -88, 0, 36), 26, { align = LEFT })
	end
	-- Ушедшего зверя можно вернуть «Лассо».
	if result.lost_pet and Products.products.Lasso.id ~= 0 then
		local pet = PetData.pets[result.lost_pet]
		local side = Ui.panel(f, UDim2.new(1, 12, 0.5, 0), UDim2.fromOffset(224, 290), C.pale, V2(0, 0.5))
		side.Active = true -- как и лист: щелчок мимо кнопки не уходит в гнездо за карточкой
		PetIcon.pet(side, result.lost_pet, "normal", UDim2.new(0.5, 0, 0, 100), UDim2.fromOffset(200, 200))
		Ui.text(side, L.t("lasso_info", L.name(pet)), UDim2.fromOffset(12, 180), UDim2.new(1, -24, 0, 46), 19, { wrap = true })
		local take = Ui.button(side, L.t("lasso"), UDim2.new(0.5, 0, 1, -12), UDim2.fromOffset(196, 50), C.green, function()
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
	if intro then
		Ui.new("Frame", { BackgroundColor3 = C.track, Position = UDim2.fromOffset(44, 190), Size = UDim2.new(1, -88, 0, 2), BorderSizePixel = 0 }, f)
		Ui.text(f, L.t("intro_end"), UDim2.fromOffset(44, 206), UDim2.new(1, -210, 0, 96), 25, { align = LEFT, wrap = true, top = true })
		Ui.button(f, L.t("intro_go"), UDim2.new(1, -40, 1, -34), UDim2.fromOffset(300, 78), C.red, Hud.closeResult, { anchor = V2(1, 1), px = 34 })
	else
		Ui.button(f, L.t("again"), UDim2.new(1, -40, 1, -34), UDim2.fromOffset(300, 82), C.red, function()
			Hud.closeResult()
			if Hud.run_ then
				Hud.run_()
			end
		end, { anchor = V2(1, 1), px = 38 })
		Ui.button(f, L.t("camp"), UDim2.new(0, 40, 1, -36), UDim2.fromOffset(170, 66), C.timber, Hud.closeResult, { anchor = V2(0, 1), px = 26 })
	end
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
