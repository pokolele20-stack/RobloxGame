-- Админ: admin, admin:ru, admin:phone. Список игроков, вещи, переспрос, плашка о входе и метка над головой.
local arg = string.split("--ARG", ":")
local ru, small = table.find(arg, "ru") ~= nil, table.find(arg, "phone") ~= nil
mod("L10n").ru = ru
if small then env.view = Vector2.new(844, 390) end
Hud.init() Windows.init() Camp.build()
local pets, t = team({ "frost_mammoth:normal:3000", "crystal_dragon:gold:1200", "sun_lion:normal:600", "storm_wolf:normal:400" })
WS:SetAttribute("YetiEvent", 0) WS:SetAttribute("YetiPeriod", 1200)
State.set(state({ speed = 8.01e7, rate = 5200, coins = 75000, pets = pets, team = t, slots = 4, best = 12480, tread = 4, rebirths = 2, hatched = 60, runs = 30, journey = { Step = 8, Have = 1757 } }))
me.attrs.Admin = true
me.GetAttributeChangedSignal = function() return born.Event end
root.CFrame = State.campSpawn()
local Panel = mod("AdminPanel")
Panel.init()
for _ = 1, 30 do frame(1 / 30, true) end
WS.CurrentCamera.CFrame = CFrame.lookAt(Vector3.new(0, 16, 178), Vector3.new(-66, 5, 138))
local tail = (if ru then "_ru" else "") .. (if small then "_phone" else "")
me.attrs.Tag = "FF62B0Best sledder"
Panel.wear(me.Character) Panel.badge(me)
shot("admin_join" .. tail)
Hud.top():FindFirstChild("AdminPlate"):Destroy()
local guest = {}
for i, name in { "SnowyPaws", "Vanya_2014", "xXFrostKingXx", "Mila" } do
	guest[i] = setmetatable({ DisplayName = name, Name = name, UserId = i + 10 }, { __index = me })
	table.insert(env.players, guest[i])
end
local function look(name)
	for _ = 1, 3 do frame(1 / 30, true) end
	shot("admin_" .. name .. tail, "gui")
end
-- Что у игрока есть: сервер ответил бы то же.
local mine, crew = team({ "storm_wolf:normal:2400", "crystal_dragon:gold:1200:mythic", "sun_lion:rainbow:600", "frost_mammoth:normal:3000", "void_tarasque:radiant:100", "night_panther:ice:900:lucky", "moon_moth:normal:50", "frost_jerboa:normal:0", "phoenix:gold:0" })
crew[5] = nil
local bal = require(RS.Shared.Balance)
local mates = {} for i, uid in crew do mates[i] = mine[uid] end
local who = { pets = mine, team = crew, slots = 4, rate = bal.trainRate(bal.teamPower(mates), 4, 3), index = {}, speed = 4.2e7, coins = 81200, rebirths = 3, off = false }
answers.Admin = function(what) return { ok = true, data = if what == "look" then who elseif what == "copies" then { { at = 1767100000, best = 12480, rebirths = 3, pets = 9 }, { at = 1766400000, best = 8020, rebirths = 1, pets = 5 } } else nil } end
answers["Admin.Top"] = { { userId = 31, name = "Speedy_9000" } }
Panel.open() look("list")
Panel.open(guest[2], "pets") look("pets")
Panel.open(guest[2], "items") look("items")
Panel.open(guest[2], "stats") look("stats")
Panel.open(guest[2], "tags") look("tags")
-- Полка «Отнять»: действия настоящих кнопок, нажатие в облаке не послать.
local L, acts = mod("L10n"), {}
local real = Ui.button
Ui.button = function(parent, text, pos, size, color, act, o)
	local made = real(parent, text, pos, size, color, act, o)
	table.insert(acts, { frame = made.frame, text = text, act = act })
	return made
end
local function tap(what, n)
	local at = 0
	for _, one in table.clone(acts) do
		if one.frame:IsDescendantOf(game) and (one.text == what or one.frame.Name == what) then
			at += 1
			if at == (n or 1) then one.act() return end
		end
	end
	print("нет кнопки", what, n)
end
local function card(uid)
	local pet = mine[uid]
	local name = L.name(require(RS.Shared.PetData).pets[pet.s])
	for _, one in table.clone(acts) do
		if one.text == "" and one.frame:IsDescendantOf(game) then
			for _, l in one.frame:GetDescendants() do if l:IsA("TextLabel") and l.Text == name then one.act() return end end
		end
	end
	print("нет карточки", name)
end
Panel.open(guest[2], "pets") tap("Tier", 5) tap("Coat", 3) look("tier")
Panel.open(guest[2], "take") look("take")
card("u1") card("u4") look("marked")
tap("Take") look("takeask")
tap(L.t("admin_no")) tap("Reset", 5) look("resetask")
tap(L.t("admin_no")) tap("Reset", 4) look("partask")
tap(L.t("admin_no")) tap(L.t("admin_undo")) look("copies")
tap("Copy", 1) look("undoask")
tap(L.t("admin_no")) tap(L.t("back")) tap(L.t("admin_top")) look("topask")
Panel.open(guest[2], "pets", true) look("ban")
answers["Leaderboard.Get"] = {}
for i, n in { "NordicFox", "Pavel_2014", "sledqueen", "Игрок" } do table.insert(answers["Leaderboard.Get"], { rank = i, userId = if i == 4 then 1 else i + 40, displayName = n, value = 41250 - i * 2310 }) end
Windows.open("top") look("top")
tap("Cut", 2) look("topcut")
-- Сам админ: пройти игру новичком
Panel.open(me, "pets") look("me") tap(L.t("admin_novice")) look("novice")
return done()
