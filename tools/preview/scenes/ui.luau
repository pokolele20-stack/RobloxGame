-- Окна и лагерь в новом виде. ui: лагерь и гнёзда, ui:<окно> одно окно, ui:<окно>:ru по-русски, ui:<окно>:phone на экране телефона, ui:<окно>:low список внизу. ui:egg шансы перед покупкой, ui:sled слова на карточке саней.
local arg = string.split("--ARG", ":")
local what, ru, small = arg[1], table.find(arg, "ru") ~= nil, table.find(arg, "phone") ~= nil
mod("L10n").ru = ru
if small then env.view = Vector2.new(844, 390) end
if table.find(arg, "pad") then env.view = Vector2.new(1024, 768) end
if table.find(arg, "se") then small, env.view = true, Vector2.new(667, 375) end -- самый узкий телефон
Hud.init() Windows.init() Camp.build()
local now = os.time()
local pets, t = team({ "frost_mammoth:normal:3000:celestial", "crystal_dragon:gold:1200:eternal", "sun_lion:normal:600:apocalyptic", "moss_shoebill:ice:300:mythic", "prism_mantis:normal:80:shadow", "frost_jerboa:rainbow:40:lucky", "leaf_pangolin:normal:40:cosmic", "candy_baku:normal:20:haunted", "crystal_nautilus:normal:20", "storm_wolf:normal:400" })
local nests = {}
for i, e in { "egg_snow", "egg_desert", "egg_candy", "egg_crystal", "egg_lava", "egg_space" } do table.insert(nests, { egg = e, at = now + ({ -5, 123, -5, 460, 852, -5 })[i] }) end
local full = what ~= "nests3"
WS:SetAttribute("YetiEvent", 0) WS:SetAttribute("YetiPeriod", 1200)
State.set(state({ speed = 8.01e7, rate = 5200, coins = 75000, coinMult = 6.2, pets = pets, team = t, slots = 5, best = 12480, tread = 4, rebirths = 2, hatched = 60, runs = 30, luck = 1.5, nestSlots = if full then 6 else 3,
	nests = if full then nests else { nests[1], nests[4] }, sleds = { sled_start = true, sled_husky = true, sled_moss = true }, sled = "sled_husky", up = { magnet = 3 }, index = { ["frost_jerboa:normal"] = true, ["storm_wolf:normal"] = true, ["sun_lion:gold"] = true, ["snow_markhor:normal"] = true },
	items = { egg_snow = 3, egg_crystal = 1, potion_speed = 2, potion_luck = 1, treat = 14, tuft = 6 }, journey = { Step = 8, Have = 1757 }, pity = { 3, 5, 26 },
	gifts = { 1 }, settings = { g_done = true }, sold = { [2] = 3 }, wild = { 1 }, quests = { { id = "runs5", goal = 5, have = 5, claimed = false }, { id = "hatch6", goal = 6, have = 4, claimed = false }, { id = "hatch15", goal = 15, have = 15, claimed = true } } }))
answers["Daily.Status"] = { canClaim = true, rewardIndex = 3, nextStreak = 3 }
answers["Leaderboard.Get"] = {}
for i, n in { "NordicFox", "Pavel_2014", "sledqueen", "Игрок", "Mika", "Tundra88", "Olaf" } do table.insert(answers["Leaderboard.Get"], { rank = i, userId = if i == 4 then 1 else i + 9, displayName = n, value = 41250 - i * 2310 }) end
local Products = require(Shared.Products)
Hud.price = function(key, label) label.Text = utf8.char(0xE002) .. (Products.passes[key] or Products.products[key]).price end -- цены магазина в облаке не спросить
-- Соседи по серверу для списка справа.
for i, n in { "NordicFox", "Pavel_2014", "sledqueen", "Tundra88", "Olaf", "Mika_the_Fox99" } do
	local at = { Speed = 10 ^ (i + 2.3), Best = ({ 900, 3400, 7200, 11800, 16000, 26000 })[i], Admin = i == 5 or nil }
	table.insert(env.players, setmetatable({ DisplayName = n, Name = n, UserId = i + 20, GetAttribute = function(_, k) return at[k] end }, { __index = me }))
end
me.attrs.Speed, me.attrs.Best = 8.01e7, 12480
root.CFrame = State.campSpawn()
for _ = 1, 30 do frame(1 / 30, true) end
WS.CurrentCamera.CFrame = CFrame.lookAt(Vector3.new(-8, 14, 150), Vector3.new(-66, 5, 122))
local EXTRA = { egg = { "nests", function() Windows.deal(4) end }, sled = { "garage", function() Windows.tell("sled_husky") end } }
local tail = (if ru then "_ru" else "") .. (if small then (if table.find(arg, "se") then "_se" else "_phone") else "") .. (if table.find(arg, "low") then "_low" elseif table.find(arg, "pad") then "_pad" else "")
State.data.boosts.speed = os.time() + 740 Hud.campUpdate(1 / 30)
if what == "" or what == "camp" or what == "0" then shot("ui_camp" .. tail) return done() end
for _, w in if what == "all" then { "pets", "nests", "index", "garage", "upgrades", "rebirth", "tracks", "trade", "top", "quests", "gifts", "daily", "shop", "potions", "settings", "egg", "sled" } else { if what == "nests3" then "nests" else what } do
	Windows.open(if EXTRA[w] then EXTRA[w][1] else w)
	if EXTRA[w] then EXTRA[w][2]() end
	for _ = 1, 3 do frame(1 / 30, true) end
	local list = table.find(arg, "low") and env.gui:FindFirstChild("List", true)
	if list then
		-- Прокрутки в снимке нет: поднимаем сами карточки.
		local grid, up = list:FindFirstChildWhichIsA("UIGridLayout"), 0
		for _, f in list:GetChildren() do if f:IsA("GuiObject") then up += 1 end end
		for _, f in list:GetChildren() do if f:IsA("GuiObject") and grid and f.LayoutOrder <= up - 6 then f.Visible = false end end
	end
	shot("ui_" .. (if what == "nests3" then what else w) .. tail, if what == "all" then "gui" else nil)
	Windows.close()
end
return done()
