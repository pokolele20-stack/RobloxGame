--!strict
-- Экран: показатели и кнопки в лагере, приборы заезда, окно спасения, итог заезда.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")
local UserInputService = game:GetService("UserInputService")
local MarketplaceService = game:GetService("MarketplaceService")
local Shared = ReplicatedStorage:WaitForChild("Shared")
local Balance = require(Shared:WaitForChild("Balance"))
local Zones = require(Shared:WaitForChild("Zones"))
local Products = require(Shared:WaitForChild("Products"))
local Net = require(ReplicatedStorage:WaitForChild("LihFolk"):WaitForChild("Net"))
local Env = require(script.Parent.Env)
local Ui = require(script.Parent.Ui)
local L = require(script.Parent.L10n)
local State = require(script.Parent.State)
local Sound = require(script.Parent.Sound)
local Controls = require(script.Parent.Controls)
local PetIcon = require(script.Parent.PetIcon)

local Hud = {
	open = nil :: ((string) -> ())?, -- открыть окно по имени, ставит Windows
	run_ = nil :: (() -> ())?, -- начать заезд, ставит Main
	giveUp = nil :: (() -> ())?,
}
local C = Ui.C
local camp: Frame, ride: Frame, over: Frame, pops: Frame, cover: Frame, flash: Frame
local refs: { [string]: any } = {}
local shownSpeed, shownCoins = 0, 0
local danger: { Frame } = {}
local lines: { { f: Frame, a: number, r: number, v: number } } = {}
local mobile = UserInputService.TouchEnabled and not UserInputService.KeyboardEnabled
local V2 = Vector2.new

local function pill(parent: Instance, y: number, icon: string, pair: { string }): (TextLabel, TextLabel, Frame)
	local f = Ui.panel(parent, UDim2.fromOffset(30, y), UDim2.fromOffset(236, 50), pair, { radius = 25 })
	Ui.icon(f, icon, UDim2.new(0, 12, 0.5, 0), UDim2.fromOffset(64, 64))
	local value = Ui.text(f, "0", UDim2.fromOffset(50, 0), UDim2.new(1, -58, 1, 0), 30, { align = Enum.TextXAlignment.Left })
	local small = Ui.text(f, "", UDim2.fromOffset(50, 0), UDim2.new(1, -66, 1, 0), 18, { align = Enum.TextXAlignment.Right })
	return value, small, f
end

local MENU = {
	{ "pets", "paw", "pink" }, { "nests", "egg", "gold" }, { "upgrades", "bolt", "blue" }, { "shop", "gem", "lime" },
	{ "quests", "scroll", "purple" }, { "gifts", "chest", "red" }, { "daily", "check", "gold" }, { "index", "trophy", "blue" },
	{ "top", "crown", "purple" }, { "settings", "gear", "grey" },
}

local function buildCamp()
	camp = Ui.screen("Camp", 1)
	refs.speed, refs.rate = pill(camp, 20, "bolt", C.blue)
	refs.coins, refs.mult = pill(camp, 82, "coin", C.gold)
	-- Кнопки меню: две колонки слева, на телефоне они же, только крупнее.
	local size = 84
	for i, row in MENU do
		local col, line = (i - 1) % 2, math.floor((i - 1) / 2)
		local b = Ui.button(camp, "", UDim2.fromOffset(30 + col * (size + 14), 156 + line * (size + 14)), UDim2.fromOffset(size, size), C[row[3]], function()
			if Hud.open then
				Hud.open(row[1])
			end
		end, { radius = 20 })
		Ui.icon(b.frame, row[2], UDim2.new(0.5, 0, 0.4, 0), UDim2.fromOffset(58, 58))
		Ui.text(b.frame, L.t(row[1]), UDim2.new(0, -6, 1, -30), UDim2.new(1, 12, 0, 24), 17)
		local dot = Ui.panel(b.frame, UDim2.new(1, 4, 0, -4), UDim2.fromOffset(28, 28), C.red, { radius = 14, stroke = 3, anchor = V2(1, 0) })
		Ui.text(dot, "!", UDim2.new(), UDim2.fromScale(1, 1), 20)
		dot.Visible = false
		refs["dot_" .. row[1]] = dot
	end
	-- Большая кнопка заезда и полоса перерождения.
	local go = Ui.button(camp, L.t("go"), UDim2.new(0.5, 0, 1, -28), UDim2.fromOffset(320, 96), C.lime, function()
		if Hud.run_ then
			Hud.run_()
		end
	end, { anchor = V2(0.5, 1), px = 54, radius = 26 })
	refs.go = go
	local reb = Ui.button(camp, L.t("rebirth"), UDim2.new(0.5, 190, 1, -34), UDim2.fromOffset(212, 76), C.purple, function()
		if Hud.open then
			Hud.open("rebirth")
		end
	end, { anchor = V2(0, 1), px = 24, radius = 20 })
	reb.label.Size = UDim2.new(1, 0, 0.62, 0)
	local _, fill = Ui.bar(reb.frame, UDim2.new(0.5, 0, 1, -14), UDim2.new(1, -28, 0, 14), C.gold, V2(0.5, 1))
	refs.rebirthFill, refs.rebirth = fill, reb
	refs.best = Ui.text(camp, "", UDim2.new(0.5, 0, 1, -132), UDim2.fromOffset(420, 30), 24, { anchor = V2(0.5, 1), color = Color3.fromHex("FFF3B0") })
	refs.hint = Ui.text(camp, "", UDim2.new(0.5, 0, 1, -170), UDim2.fromOffset(700, 34), 28, { anchor = V2(0.5, 1), color = Color3.fromHex("B8FF3D") })
	-- Событие йети и усиления.
	refs.event = Ui.text(camp, "", UDim2.new(0.5, 0, 0, 18), UDim2.fromOffset(760, 34), 24, { anchor = V2(0.5, 0) })
	refs.boosts = Ui.text(camp, "", UDim2.new(1, -24, 0, 70), UDim2.fromOffset(300, 110), 22, { anchor = V2(1, 0), align = Enum.TextXAlignment.Right })
	refs.boosts.TextYAlignment = Enum.TextYAlignment.Top
	-- Стартовый набор: пока не куплен.
	local starter = Ui.button(camp, "", UDim2.new(1, -30, 0.5, 0), UDim2.fromOffset(170, 176), C.gold, function()
		Hud.buy("StarterPack")
	end, { anchor = V2(1, 0.5), radius = 24 })
	PetIcon.pet(starter.frame, "thunder_wolf", "normal", UDim2.fromScale(0.5, 0.42), UDim2.fromOffset(160, 160))
	Ui.text(starter.frame, L.name(Products.products.StarterPack), UDim2.new(0, -8, 1, -62), UDim2.new(1, 16, 0, 28), 19)
	refs.starterPrice = Ui.text(starter.frame, "", UDim2.new(0, 0, 1, -36), UDim2.new(1, 0, 0, 26), 22, { color = Color3.fromHex("B8FF3D") })
	refs.starter = starter
end

local BAR = 620
local function zoneX(d: number): number
	-- Полоса показывает 8 зон равными кусками, внутри зоны движение линейное.
	local i = Zones.indexAt(d)
	local from = Zones.list[i].start
	local to = if Zones.list[i + 1] then Zones.list[i + 1].start else from + 6000
	return (i - 1 + math.clamp((d - from) / (to - from), 0, 1)) / #Zones.list
end

local function buildRide()
	ride = Ui.screen("Ride", 1)
	refs.dist = Ui.text(ride, "0", UDim2.new(0.5, 0, 0, 52), UDim2.fromOffset(500, 64), 60, { anchor = V2(0.5, 0) })
	local back = Ui.panel(ride, UDim2.new(0.5, 0, 0, 22), UDim2.fromOffset(BAR, 22), C.navy, { anchor = V2(0.5, 0), radius = 11, stroke = 3 })
	for i, z in Zones.list do
		local f = Ui.new("Frame", { BackgroundColor3 = z.edge, Position = UDim2.new((i - 1) / 8, if i == 1 then 0 else 2, 0, 0), Size = UDim2.new(1 / 8, -2, 1, 0), BorderSizePixel = 0 }, back)
		Ui.corner(f, 9)
	end
	refs.bestMark = Ui.icon(back, "crown", UDim2.new(0, 0, 0, -8), UDim2.fromOffset(34, 34))
	refs.me = Ui.icon(back, "paw", UDim2.new(0, 0, 0.5, 0), UDim2.fromOffset(46, 46))
	-- Расстояние до йети.
	local y = Ui.panel(ride, UDim2.new(0.5, 0, 0, 126), UDim2.fromOffset(300, 40), C.navy, { anchor = V2(0.5, 0), radius = 20 })
	refs.yetiBox = y
	local bar, fill = Ui.bar(y, UDim2.new(0.5, 0, 0.5, 0), UDim2.new(1, -14, 0, 24), C.lime, V2(0.5, 0.5))
	refs.yetiFill = fill
	refs.yetiGrad = fill:FindFirstChildOfClass("UIGradient")
	refs.yetiText = Ui.text(bar, "", UDim2.new(), UDim2.fromScale(1, 1), 21)
	-- Монеты и яйца.
	refs.runCoins = pill(ride, 20, "coin", C.gold)
	refs.runEggs = pill(ride, 82, "egg", C.pink)
	-- Нитро и прыжок.
	local nitro = Ui.button(ride, "N₂O", UDim2.new(1, -34, 1, -34), UDim2.fromOffset(150, 150), C.grey, function()
		Controls.nitro = true
	end, { anchor = V2(1, 1), px = 38, radius = 75 })
	local _, energy = Ui.bar(nitro.frame, UDim2.new(0.5, 0, 0.78, 0), UDim2.fromOffset(96, 18), C.pink, V2(0.5, 0.5))
	nitro.label.Size = UDim2.fromScale(1, 0.8)
	if not mobile then
		Ui.text(nitro.frame, "SHIFT", UDim2.new(0, 0, 0, 14), UDim2.new(1, 0, 0, 20), 16)
	end
	refs.nitro, refs.energy = nitro, energy
	local jump = Ui.button(ride, "▲", UDim2.new(1, -200, 1, -34), UDim2.fromOffset(104, 104), C.blue, function()
		Controls.jump = true
	end, { anchor = V2(1, 1), px = 44, radius = 52 })
	refs.jump = jump
	if not mobile then
		jump.label.Text = "SPACE"
		jump.label.TextSize = 20
	end
	refs.rideHint = Ui.text(ride, "", UDim2.new(0.5, 0, 1, -60), UDim2.fromOffset(760, 40), 30, { anchor = V2(0.5, 1), color = Color3.fromHex("FFF3B0") })
	-- Красные края, когда йети рядом.
	for i, spec in { { UDim2.fromScale(0, 0), UDim2.fromScale(1, 0.2), 90 }, { UDim2.fromScale(0, 0.72), UDim2.fromScale(1, 0.28), -90 }, { UDim2.fromScale(0, 0), UDim2.fromScale(0.16, 1), 0 }, { UDim2.fromScale(0.84, 0), UDim2.fromScale(0.16, 1), 180 } } do
		local f = Ui.new("Frame", { BackgroundColor3 = Color3.fromHex("FF1F3D"), BackgroundTransparency = 1, Position = spec[1], Size = spec[2], BorderSizePixel = 0, ZIndex = 0 }, ride)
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
	pops = Ui.screen("Pops", 3)
	over = Ui.screen("Over", 6)
	local gui = Ui.new("ScreenGui", { Name = "Cover", ResetOnSpawn = false, IgnoreGuiInset = true, DisplayOrder = 50 }, Env.gui)
	cover = Ui.new("Frame", { BackgroundColor3 = Ui.INK, BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1), BorderSizePixel = 0 }, gui)
	flash = Ui.new("Frame", { BackgroundColor3 = Ui.WHITE, BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1), BorderSizePixel = 0 }, gui)
	ride.Visible = false
	State.changed:Connect(Hud.refresh)
end

-- Счётчики «!» и цифры лагеря.
function Hud.refresh(data: any)
	refs.rebirthFill.Size = UDim2.fromScale(math.clamp(math.log10(1 + data.speed) / math.log10(1 + Balance.rebirthNeed(data.rebirths)), 0.06, 1), 1)
	refs.best.Text = `{L.t("best")}: {L.num(data.best)} {L.t("m")}`
	refs.mult.Text = if data.coinMult > 1.01 then "×" .. L.num(data.coinMult) else ""
	refs.starter.frame.Visible = (data.purchases.StarterPack or 0) == 0 and data.runs >= 3
	refs.dot_upgrades.Visible = (Balance.treadmills[data.tread + 1] ~= nil and data.coins >= Balance.treadmills[data.tread + 1].cost)
	for _, id in Balance.UPGRADE_ORDER do
		local level = data.up[id] or 0
		if level < Balance.upgrades[id].max and data.coins >= Balance.upgradeCost(id, level) then
			refs.dot_upgrades.Visible = true
		end
	end
	local questReady = false
	for _, q in data.quests do
		questReady = questReady or (q.have >= q.goal and not q.claimed)
	end
	refs.dot_quests.Visible = questReady
	refs.dot_pets.Visible = #data.team < data.slots and (function()
		local n = 0
		for _ in data.pets do
			n += 1
		end
		return n > #data.team
	end)()
end

function Hud.dot(name: string, on: boolean)
	refs["dot_" .. name].Visible = on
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
	refs.rate.Text = "+" .. L.num((Env.player:GetAttribute("Rate") :: number?) or data.rate) .. L.t("sec")
	refs.go.scale.Scale = 1 + 0.03 * math.sin(os.clock() * 4)
	tickAt -= dt
	if tickAt > 0 then
		return
	end
	tickAt = 0.25
	local now = Workspace:GetServerTimeNow()
	local ready = false
	for _, nest in data.nests do
		ready = ready or nest.at <= now
	end
	refs.dot_nests.Visible = ready
	refs.hint.Text = if ready and data.hatched < 3 then L.t("hint_nest") else ""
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
	refs.event.Text = if on then `{L.t("event_on")}  {L.time(event - now)}` else L.t("event_in", L.time(period - now % period))
	refs.event.TextColor3 = if on then Color3.fromHex("FF8A7A") else Ui.WHITE
	refs.event.TextSize = if on then 28 else 20
end

---------------------------------------------------------------------------
-- Заезд
---------------------------------------------------------------------------
local wasReady, hintUntil = false, 0
function Hud.runStart(s: any, intro: boolean)
	camp.Visible = false
	ride.Visible = true
	refs.yetiBox.Visible = not intro
	refs.bestMark.Visible = not intro
	refs.bestMark.Position = UDim2.new(zoneX((State.data and State.data.best) or 0), 0, 0, -10)
	wasReady = false
	hintUntil = s.t + 7
	refs.rideHint.Text = if intro or not State.data or State.data.runs < 4 then L.t("hint_steer") else ""
end

function Hud.runEnd()
	ride.Visible = false
	camp.Visible = true
end

function Hud.coin()
	refs.runCoins.TextSize = 38
end

function Hud.run(s: any, dt: number)
	refs.dist.Text = L.num(s.d) .. " " .. L.t("m")
	refs.me.Position = UDim2.new(zoneX(s.d), 0, 0.5, 0)
	local mult = if State.data then State.data.coinMult else 1
	refs.runCoins.Text = L.num((s.coins + Balance.distanceCoins(s.d)) * mult)
	refs.runCoins.TextSize += (30 - refs.runCoins.TextSize) * math.min(1, dt * 10)
	refs.runEggs.Text = `{math.min(#s.eggs, s.stats.basket)} / {s.stats.basket}` .. (if #s.eggs > s.stats.basket then ` +{#s.eggs - s.stats.basket}` else "")
	local near = math.clamp(1 - s.lead / 75, 0, 1)
	refs.yetiFill.Size = UDim2.fromScale(math.clamp(s.lead / Balance.LEAD_MAX, 0.05, 1), 1)
	local pair = if near > 0.55 then C.red elseif near > 0.2 then C.gold else C.lime
	refs.yetiGrad.Color = ColorSequence.new(Color3.fromHex(pair[1]), Color3.fromHex(pair[2]))
	refs.yetiText.Text = `{L.t("yeti")}: {math.max(0, math.floor(s.lead))} {L.t("m")}`
	local pulse = near * (0.55 + 0.25 * math.sin(s.t * (6 + near * 10)))
	for _, f in danger do
		f.BackgroundTransparency = 1 - pulse
	end
	refs.energy.Size = UDim2.fromScale(math.clamp(s.energy, 0, 1), 1)
	local ready = s.energy >= 1
	if ready ~= wasReady then
		wasReady = ready
		refs.nitro.set(if ready then C.pink else C.grey)
		if ready and (not State.data or State.data.runs < 6) then
			refs.rideHint.Text = L.t("hint_nitro")
			hintUntil = s.t + 4
		end
	end
	refs.nitro.scale.Scale = if ready then 1 + 0.06 * math.sin(s.t * 9) else 1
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

-- Всплывающая надпись над санями.
local popIndex = 0
local lastBig: TextLabel?
function Hud.pop(text: string, hex: string, big: boolean?)
	popIndex += 1
	local side = if big then 0 else (if popIndex % 2 == 0 then 1 else -1) * (150 + math.random() * 90)
	local label = Ui.text(pops, text, UDim2.new(0.5, side, if big then 0.31 else 0.5, 0), UDim2.fromOffset(1150, 90), if big then 60 else 40, { anchor = V2(0.5, 0.5), color = Color3.fromHex(hex) })
	if big then
		if lastBig then
			lastBig:Destroy()
		end
		lastBig = label
	end
	label.Rotation = (math.random() - 0.5) * 10
	local scale = Ui.scale(label, if Env.test then 1 else 0.3)
	Ui.tween(scale, 0.22, { Scale = 1 })
	task.delay(if big then 0.8 else 0.4, function()
		Ui.tween(label, 0.3, { Position = label.Position - UDim2.fromOffset(0, 70), TextTransparency = 1 }, Enum.EasingStyle.Quad)
		local stroke = label:FindFirstChildOfClass("UIStroke")
		if stroke then
			Ui.tween(stroke, 0.3, { Transparency = 1 }, Enum.EasingStyle.Quad)
		end
		task.wait(0.32)
		label:Destroy()
	end)
end

function Hud.zone(index: number)
	Hud.flash("FFFFFF")
	Hud.pop(`{L.t("zone")} {index}: {L.t("z_" .. Zones.list[index].id)}`, Zones.list[index].edge:Lerp(Ui.WHITE, 0.45):ToHex(), true)
end

function Hud.flash(hex: string)
	flash.BackgroundColor3 = Color3.fromHex(hex)
	flash.BackgroundTransparency = 0.45
	Ui.tween(flash, 0.35, { BackgroundTransparency = 1 }, Enum.EasingStyle.Quad)
end

-- Затемнение, действие в темноте, проявление.
function Hud.fade(act: () -> ())
	Ui.tween(cover, 0.22, { BackgroundTransparency = 0 }, Enum.EasingStyle.Quad)
	task.wait(0.25)
	act()
	Ui.tween(cover, 0.35, { BackgroundTransparency = 1 }, Enum.EasingStyle.Quad)
end

-- Короткое сообщение внизу.
function Hud.toast(text: string, hex: string?)
	local label = Ui.text(pops, text, UDim2.new(0.5, 0, 0, 170), UDim2.fromOffset(900, 44), 30, { anchor = V2(0.5, 0.5), color = Color3.fromHex(hex or "FFFFFF") })
	local scale = Ui.scale(label, if Env.test then 1 else 0.4)
	Ui.tween(scale, 0.25, { Scale = 1 })
	task.delay(2.6, label.Destroy, label)
end

---------------------------------------------------------------------------
-- Цены и покупки за Robux
---------------------------------------------------------------------------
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
	label.Text = "…"
	task.spawn(function()
		local ok, info = pcall(function()
			return MarketplaceService:GetProductInfoAsync(def.id, if pass then Enum.InfoType.GamePass else Enum.InfoType.Product)
		end)
		if ok and info and info.PriceInRobux then
			prices[key] = utf8.char(0xE002) .. tostring(info.PriceInRobux)
			label.Text = prices[key]
		end
	end)
end

function Hud.buy(key: string): boolean
	local r = Net.Request(if Products.passes[key] then "Shop.PromptPass" else "Shop.PromptProduct", key)
	if not r.ok then
		Hud.toast(L.t(if r.code == "Restricted" then "restricted" elseif r.code == "Unavailable" then "soon" elseif r.code == "AlreadyOwned" or r.code == "LimitReached" then "owned" else "failed"), "FFD93D")
	end
	return r.ok
end

---------------------------------------------------------------------------
-- Спасение и итог
---------------------------------------------------------------------------
local reviveFrame: Frame? = nil
function Hud.closeRevive()
	refs.nitro.frame.Visible, refs.jump.frame.Visible = true, true
	if reviveFrame then
		reviveFrame:Destroy()
		reviveFrame = nil
	end
end

-- Возвращает true, если покупка открыта и заезд ждёт ответа.
function Hud.askRevive(s: any): boolean
	Hud.closeRevive()
	refs.nitro.frame.Visible, refs.jump.frame.Visible = false, false
	local f = Ui.panel(over, UDim2.fromScale(0.5, 0.66), UDim2.fromOffset(560, 250), C.navy, { anchor = V2(0.5, 0.5), radius = 28, stroke = 6 })
	reviveFrame = f
	Ui.text(f, L.t("caught"), UDim2.new(0.5, 0, 0, -34), UDim2.fromOffset(700, 60), 52, { anchor = V2(0.5, 0), color = Color3.fromHex("FF8A7A") })
	Ui.text(f, `{L.num(s.d)} {L.t("m")}`, UDim2.fromOffset(0, 34), UDim2.new(1, 0, 0, 44), 38)
	local _, fill = Ui.bar(f, UDim2.new(0.5, 0, 0, 86), UDim2.new(1, -60, 0, 18), C.red, V2(0.5, 0))
	fill.Size = UDim2.fromScale(1, 1)
	local free = State.data and State.data.freeRevive
	local choice: string? = nil
	local go = Ui.button(f, L.t("escape"), UDim2.new(0.5, 0, 0, 118), UDim2.fromOffset(380, 72), C.lime, function()
		choice = "go"
	end, { anchor = V2(0.5, 0), px = 36, radius = 22 })
	go.label.Size = UDim2.fromScale(0.62, 1)
	local price = Ui.text(go.frame, L.t("free"), UDim2.fromScale(0.6, 0), UDim2.fromScale(0.38, 0.92), if free then 22 else 30, { color = Color3.fromHex("FFF3B0") })
	if not free then
		Hud.price("Revive", price)
	end
	local quit = Ui.button(f, L.t("give_up"), UDim2.new(0.5, 0, 1, -14), UDim2.fromOffset(180, 40), C.grey, function()
		choice = "quit"
	end, { anchor = V2(0.5, 1), px = 20, radius = 14 })
	if Env.test then
		return false
	end
	local scale = Ui.scale(f, 0.4)
	Ui.tween(scale, 0.3, { Scale = 1 })
	local t = 6
	while t > 0 and not choice and reviveFrame == f do
		t -= task.wait()
		fill.Size = UDim2.fromScale(math.max(0, t / 6), 1)
		go.scale.Scale = 1 + 0.04 * math.sin(t * 9)
	end
	if reviveFrame ~= f then
		return true
	end
	if choice == "go" then
		quit.frame.Visible = false
		if free then
			local r = Net.Request("Run.FreeRevive")
			if r.ok then
				return true
			end
		end
		if Hud.buy("Revive") then
			return true
		end
		task.wait(1)
	end
	Hud.closeRevive()
	return false
end

function Hud.result(result: any, s: any)
	Hud.closeRevive()
	if not result then
		Hud.toast(L.t("failed"), "FF8A7A")
		return
	end
	local intro = result.intro
	local f = Ui.panel(over, UDim2.fromScale(0.5, 0.48), UDim2.fromOffset(620, 430), C.navy, { anchor = V2(0.5, 0.5), radius = 30, stroke = 6 })
	local rays = Ui.icon(f, "rays", UDim2.fromScale(0.5, 0.35), UDim2.fromOffset(900, 900))
	rays.ImageTransparency = 0.82
	rays.ZIndex = 0
	local title = if intro then L.t("saved") elseif result.best then L.t("record") else L.t("result")
	Ui.text(f, title, UDim2.new(0.5, 0, 0, -36), UDim2.fromOffset(760, 70), 58, { anchor = V2(0.5, 0), color = Color3.fromHex(if result.best or intro then "FFE04A" else "FFFFFF") })
	local dist = Ui.text(f, `{L.num(if intro then s.d else result.distance)} {L.t("m")}`, UDim2.fromOffset(0, 44), UDim2.new(1, 0, 0, 80), 72)
	local coinBox = Ui.box(f, UDim2.new(0.5, 0, 0, 132), UDim2.fromOffset(320, 60), V2(0.5, 0))
	Ui.icon(coinBox, "coin", UDim2.new(0, 60, 0.5, 0), UDim2.fromOffset(66, 66))
	local coins = Ui.text(coinBox, "+" .. L.num(result.coins), UDim2.fromOffset(104, 0), UDim2.new(1, -104, 1, 0), 44, { align = Enum.TextXAlignment.Left, color = Color3.fromHex("FFE75C") })
	for i, egg in result.eggs do
		local x = (i - (#result.eggs + 1) / 2) * 112
		local card = Ui.panel(f, UDim2.new(0.5, x, 0, 204), UDim2.fromOffset(100, 104), C.purple, { anchor = V2(0.5, 0), radius = 20 })
		PetIcon.egg(card, egg, UDim2.fromScale(0.5, 0.5), UDim2.fromOffset(96, 96))
	end
	if (result.lost or 0) > 0 then
		Ui.text(f, L.t("eggs_lost", result.lost), UDim2.new(0, 0, 0, 312), UDim2.new(1, 0, 0, 24), 20, { color = Color3.fromHex("FFB8E4") })
	end
	local function close()
		f:Destroy()
	end
	if intro then
		Ui.text(f, L.t("intro_end"), UDim2.new(0, 20, 1, -127), UDim2.new(1, -40, 0, 34), 23, { color = Color3.fromHex("FFF3B0") })
		Ui.button(f, L.t("great"), UDim2.new(0.5, 0, 1, -20), UDim2.fromOffset(300, 74), C.lime, close, { anchor = V2(0.5, 1), px = 36 })
	else
		Ui.button(f, L.t("again"), UDim2.new(0.5, 78, 1, -20), UDim2.fromOffset(330, 74), C.lime, function()
			close()
			if Hud.run_ then
				Hud.run_()
			end
		end, { anchor = V2(0.5, 1), px = 34 })
		Ui.button(f, L.t("camp"), UDim2.new(0.5, -98, 1, -24), UDim2.fromOffset(180, 62), C.blue, close, { anchor = V2(1, 1), px = 24 }).frame.Position = UDim2.new(0.5, -102, 1, -24)
	end
	if Env.test then
		return
	end
	local scale = Ui.scale(f, 0.3)
	Ui.tween(scale, 0.35, { Scale = 1 })
	Sound.play(if result.best then "win" else "buy")
	task.spawn(function()
		-- Цифры набегают, лучи крутятся.
		local t = 0
		while f.Parent do
			t += task.wait()
			rays.Rotation = t * 20
			local e = math.min(1, t / 0.9)
			coins.Text = "+" .. L.num(result.coins * e)
			dist.Text = `{L.num((if intro then s.d else result.distance) * e)} {L.t("m")}`
		end
	end)
end

function Hud.show(on: boolean)
	camp.Visible = on
end

return Hud
