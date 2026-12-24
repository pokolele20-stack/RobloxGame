-- Набросок вариантов: где лежат зелья. potions:phone[:ru]. После выбора лишнее убрать.
local arg = string.split("--ARG", ":")
local ru, small = table.find(arg, "ru") ~= nil, table.find(arg, "phone") ~= nil
mod("L10n").ru = ru
if small then env.view = Vector2.new(844, 390) end
Hud.init() Windows.init() Camp.build()
local pets, t = team({ "frost_mammoth:normal:3000", "crystal_dragon:gold:1200", "sun_lion:normal:600", "storm_wolf:normal:400" })
WS:SetAttribute("YetiEvent", 0) WS:SetAttribute("YetiPeriod", 1200)
State.set(state({ speed = 8.01e5, rate = 5200, coins = 75000, pets = pets, team = t, slots = 4, best = 12480, tread = 4, hatched = 60, runs = 30, journey = { Step = 8, Have = 1757 }, items = { potion_speed = 3, potion_coins = 1, potion_luck = 0 } }))
root.CFrame = State.campSpawn()
for _ = 1, 30 do frame(1 / 30, true) end
WS.CurrentCamera.CFrame = CFrame.lookAt(Vector3.new(-8, 14, 150), Vector3.new(-66, 5, 122))
local C, V2, L = Ui.C, Vector2.new, mod("L10n")
local function say(en, r) return if ru then r else en end
local layer = Ui.screen("Potions", 30)
local tail = (if ru then "_ru" else "") .. (if small then "_phone" else "")
local POTIONS = {
	{ "potion_speed", C.blue, 3, say("Speed grows ×2", "Скорость растёт ×2") }, { "potion_coins", C.orange, 1, say("Coins ×2", "Монеты ×2") }, { "potion_luck", C.green, 0, say("Luck ×2", "Удача ×2") },
}
local function wipe() for _, o in layer:GetChildren() do if o:IsA("GuiObject") then o:Destroy() end end end
local function put(f) f(layer) for _ = 1, 3 do frame(1 / 30, true) end end

-- Полка: три бутылки на экране, действующая с таймером и полосой.
local function shelf(on)
	for i, row in POTIONS do
		local f = Ui.panel(layer, UDim2.new(1, -20 - (3 - i) * 116, 0, 330), UDim2.fromOffset(108, 122), if row[3] > 0 or (on and i == 1) then row[2] else C.slate, V2(1, 0), "card")
		local pic = Ui.sticker(f, row[1], UDim2.new(0.5, 0, 0, 42), UDim2.fromOffset(122, 122))
		pic.ImageTransparency = if row[3] > 0 or (on and i == 1) then 0 else 0.5
		if on and i == 1 then
			local _, fill = Ui.bar(f, UDim2.new(0, 10, 1, -34), UDim2.new(1, -20, 0, 20), C.yellow)
			fill.Size = UDim2.fromScale(0.82, 1)
			Ui.text(f, "12:20", UDim2.new(0, 0, 1, -36), UDim2.new(1, 0, 0, 24), 21)
		elseif row[3] > 0 then
			Ui.text(f, say("Drink", "Выпить"), UDim2.new(0, 4, 1, -38), UDim2.new(1, -8, 0, 26), Ui.fitpx(say("Drink", "Выпить"), 94, 25, true))
		end
		if row[3] > 0 then
			Ui.tag(f, "×" .. row[3], UDim2.new(1, 6, 0, -10), 21, Ui.INK, V2(1, 0), 5)
		end
	end
end
put(function() shelf(true) end)
shot("potions_1shelf" .. tail)

-- Сумка: одна кнопка с числом, в окне три большие карточки.
wipe()
put(function()
	local f = Ui.panel(layer, UDim2.new(1, -20, 0, 330), UDim2.fromOffset(152, 112), C.violet, V2(1, 0), "card")
	Ui.sticker(f, "potion_coins", UDim2.fromOffset(50, 42), UDim2.fromOffset(88, 88)).Rotation = -14
	Ui.sticker(f, "potion_speed", UDim2.fromOffset(92, 40), UDim2.fromOffset(100, 100)).Rotation = 8
	Ui.text(f, say("Potions", "Зелья"), UDim2.new(0, 4, 1, -40), UDim2.new(1, -8, 0, 28), 25)
	Ui.tag(f, "4", UDim2.new(1, 8, 0, -12), 22, C.red, V2(1, 0), 5)
end)
shot("potions_2bag" .. tail)
wipe()
put(function()
	local k = Ui.fill(930, 470)
	local f = Ui.sheet(layer, UDim2.fromScale(0.5, 0.5), UDim2.fromOffset(930, 460), C.violet, C.cyan, k)
	Ui.sticker(f, "potion_speed", UDim2.fromOffset(70, 26), UDim2.fromOffset(130, 130)).Rotation = -6
	Ui.title(f, say("Potions", "Зелья"), UDim2.fromOffset(146, 13), 52)
	for i, row in POTIONS do
		local c = Ui.panel(f, UDim2.fromOffset(28 + (i - 1) * 294, 98), UDim2.fromOffset(284, 296), if row[3] > 0 then row[2] else C.slate, nil, "card")
		Ui.rays(c, UDim2.new(0.5, 0, 0, 90), 0.25)
		Ui.sticker(c, row[1], UDim2.new(0.5, 0, 0, 84), UDim2.fromOffset(190, 190)).ImageTransparency = if row[3] > 0 then 0 else 0.5
		Ui.tag(c, "×" .. row[3], UDim2.new(1, -14, 0, 12), 30, Ui.INK, V2(1, 0), 5)
		Ui.text(c, L.t(row[1]), UDim2.fromOffset(10, 160), UDim2.new(1, -20, 0, 34), Ui.fitpx(L.t(row[1]), 250, 29, true))
		Ui.text(c, row[4], UDim2.fromOffset(10, 192), UDim2.new(1, -20, 0, 28), Ui.fitpx(row[4], 250, 22, true), { color = C.yellow })
		if row[3] > 0 then
			Ui.button(c, if i == 1 then "12:20" else say("Drink", "Выпить"), UDim2.new(0.5, 0, 1, -18), UDim2.new(1, -30, 0, 58), if i == 1 then C.ink else C.green, function() end, { anchor = V2(0.5, 1), px = 30 })
		end
	end
	Ui.text(f, say("The timer stops when you leave", "Выйдешь из игры, и время встанет"), UDim2.new(0, 20, 1, -58), UDim2.new(1, -40, 0, 32), 25)
end)
shot("potions_2window" .. tail)

-- Карточка при получении: выпить сразу или оставить. Оставленное ложится на полку.
wipe()
put(function()
	shelf(false)
	local f = Ui.panel(layer, UDim2.new(0.5, 30, 0.5, -10), UDim2.fromOffset(560, 250), C.blue, V2(0.5, 0.5))
	Ui.rays(f, UDim2.fromOffset(120, 116), 0.3)
	Ui.sticker(f, "potion_speed", UDim2.fromOffset(116, 108), UDim2.fromOffset(270, 270)).Rotation = -8
	Ui.title(f, L.t("potion_speed"), UDim2.fromOffset(236, 20), Ui.fitpx(L.t("potion_speed"), 300, 40, true))
	Ui.text(f, say("Speed grows ×2 for 15 min", "Скорость растёт ×2, 15 минут"), UDim2.fromOffset(238, 72), UDim2.fromOffset(300, 60), 24, { align = Enum.TextXAlignment.Left, wrap = true })
	Ui.button(f, say("Drink", "Выпить"), UDim2.new(0, 236, 1, -22), UDim2.fromOffset(150, 78), C.green, function() end, { anchor = V2(0, 1), px = 30 })
	Ui.button(f, say("Keep", "Оставить"), UDim2.new(0, 394, 1, -22), UDim2.fromOffset(148, 78), C.slate, function() end, { anchor = V2(0, 1), px = 26 })
	-- бутылка летит к своему месту
	for i, at in { { 0.80, 0.47, 44 }, { 0.835, 0.49, 60 } } do
		Ui.sticker(layer, "potion_speed", UDim2.fromScale(at[1], at[2]), UDim2.fromOffset(at[3], at[3])).ImageTransparency = 0.55 - i * 0.2
	end
end)
shot("potions_3card" .. tail)
return done()
