-- Окна и лагерь в новом виде. ui: лагерь и гнёзда, ui:<окно> одно окно, ui:<окно>:ru по-русски, ui:<окно>:phone на экране телефона, ui:<окно>:low список внизу. ui:egg шансы перед покупкой, ui:sled слова на карточке саней, ui:drop отметить и отпустить оптом, ui:dropsure кто уйдёт, ui:goal спросить перед заездом.
-- :snow ещё не доезжал до леса, :low список внизу.
-- Нажатие по надписи или имени кнопки: сцена ведёт окно так же, как палец.
local acts = {} do local Ui = mod("Ui") local real = Ui.button Ui.button = function(p, text, pos, size, color, act, o) local b = real(p, text, pos, size, color, act, o) table.insert(acts, { b, act }) return b end end
local function click(name) for i = #acts, 1, -1 do local b = acts[i][1] if b.frame:IsDescendantOf(gui) and (b.label.Text == name or b.frame.Name == name or b.frame.LayoutOrder == name) then acts[i][2]() return end end error("нет кнопки " .. tostring(name)) end
local arg = string.split("--ARG", ":")
local what, ru, small = arg[1], table.find(arg, "ru") ~= nil, table.find(arg, "phone") ~= nil
local L = mod("L10n") L.ru = ru
if small then env.view = Vector2.new(844, 390) end
if table.find(arg, "pad") then env.view = Vector2.new(1024, 768) end
if table.find(arg, "se") then small, env.view = true, Vector2.new(667, 375) end -- самый узкий телефон
Hud.init() Windows.init() Camp.build()
local now = os.time()
local pets, t = team({ "frost_mammoth:normal:3000:celestial", "crystal_dragon:gold:1200:eternal", "sun_lion:normal:600:apocalyptic", "moss_shoebill:ice:300:mythic", "prism_mantis:normal:80:shadow", "frost_jerboa:rainbow:40:lucky", "leaf_pangolin:normal:40:cosmic", "candy_baku:normal:20:haunted", "crystal_nautilus:normal:20", "storm_wolf:normal:400" })
if string.sub(what, 1, 4) == "drop" then for i = 1, 60 do pets["z" .. i] = { s = PetData.order[i * i % 19 + 1], m = if i % 9 == 0 then "gold" elseif i % 5 == 0 then "ice" else "normal", x = i * 3 } end end
if table.find(arg, "packs") then pets, t = team({ "shatter_bull:normal:18000", "hoop_cobra:normal:4100", "shatter_bull:normal:18000:eternal", "frost_mammoth:normal:3000" }) end -- звери наборов; cardN последним словом: открыть карточку N
if table.find(arg, "new") then pets, t = team({ "frost_jerboa:normal:3", "snow_markhor:normal:0" }) t = { t[1] } end -- новичок: один в команде, один в запасе
local nests = {}
for i, e in { "egg_snow", "egg_desert", "egg_candy", "egg_crystal", "egg_lava", "egg_space" } do table.insert(nests, { egg = e, at = now + ({ -5, 123, -5, 460, 852, -5 })[i] }) end
local full = what ~= "nests3"
WS:SetAttribute("YetiEvent", 0) WS:SetAttribute("YetiPeriod", 1200)
State.set(state({ speed = 8.01e7, rate = 5200, coins = 75000, coinMult = 6.2, pets = pets, team = t, slots = if table.find(arg, "new") then 3 else 5, best = if table.find(arg, "snow") then 4200 else 12480, tread = 4, rebirths = 2, hatched = 60, runs = 30, luck = 1.5, nestSlots = if full then 6 else 3,
	nests = if full then nests else { nests[1], nests[4] }, sleds = { sled_start = true, sled_husky = true, sled_moss = true }, sled = "sled_husky", up = { magnet = 3 }, index = { ["frost_jerboa:normal"] = true, ["storm_wolf:normal"] = true, ["sun_lion:gold"] = true, ["snow_markhor:normal"] = true },
	items = { egg_snow = 3, egg_crystal = 1, potion_speed = 2, potion_luck = 1, treat = 14, tuft = 6 }, journey = { Step = 8, Have = 1757 }, pity = { 3, 5, 26 },
	gifts = { 1 }, settings = { g_done = true }, sold = { [2] = 3 }, wild = { 1 }, quests = { { id = "runs5", goal = 5, have = 5, claimed = false }, { id = "hatch6", goal = 6, have = 4, claimed = false }, { id = "hatch15", goal = 15, have = 15, claimed = true } } }))
answers["Daily.Status"] = { canClaim = true, rewardIndex = 3, nextStreak = 3 }
answers["Leaderboard.Get"] = {}
for i, n in { "NordicFox", "Pavel_2014", "sledqueen", "Игрок", "Mika", "Tundra88", "Olaf" } do table.insert(answers["Leaderboard.Get"], { rank = i, userId = if i == 4 then 1 else i + 9, displayName = n, value = 41250 - i * 2310 }) end
local Products = require(Shared.Products)
Hud.price = function(key, label) label.Text = utf8.char(0xE002) .. (Products.passes[key] or Products.products[key]).price end -- цены магазина в облаке не спросить
-- Соседи по серверу для списка справа.
local C = Ui.C
me.FindFirstChild = me.FindFirstChild or function() return nil end
for i, n in { "NordicFox", "Pavel_2014", "sledqueen", "Tundra88", "Olaf", "Mika_the_Fox99" } do
	local at = { Speed = 10 ^ (i + 2.3), Best = ({ 900, 3400, 7200, 11800, 16000, 26000 })[i], Admin = i == 5 or nil }
	table.insert(env.players, setmetatable({ DisplayName = n, Name = n, UserId = i + 20, GetAttribute = function(_, k) return at[k] end }, { __index = me }))
end
me.attrs.Speed, me.attrs.Best = 8.01e7, 12480
root.CFrame = State.campSpawn()
for _ = 1, 30 do frame(1 / 30, true) end
WS.CurrentCamera.CFrame = CFrame.lookAt(Vector3.new(0, 16, 178), Vector3.new(-66, 5, 138))
for _, k in { "a", "b", "c" } do if table.find(arg, "look" .. k) then Windows.look = k end end
local EXTRA = { oddsyeti = { "shop", function() Windows.gamble("YetiEvent") end }, oddstrack = { "tracks", function() Windows.gamble("TrackReroll") end }, oddsegg = { "trade", function() Windows.gamble("egg", 1) end }, egg = { "nests", function() Windows.deal(4) end }, sled = { "garage", function() Windows.tell("sled_husky") end },
	drop = { "pets", function() click("Bulk") click(L.name(PetData.RARITY[2])) end }, dropsure = { "pets", function() click("Bulk") click(L.name(PetData.RARITY[2])) click(10) click(14) click("Drop") end } }
local tail = (string.match("--ARG", "look%a") or "") .. (if ru then "_ru" else "") .. (if small then (if table.find(arg, "se") then "_se" else "_phone") else "") .. (if table.find(arg, "low") then "_low" elseif table.find(arg, "pad") then "_pad" elseif table.find(arg, "packs") then "_" .. arg[#arg] elseif table.find(arg, "new") then "_" .. arg[#arg] else "")
State.data.boosts.speed = os.time() + 740 Hud.campUpdate(1 / 30)
if what == "goal" then Hud.follow() shot("ui_goal" .. tail) return done() end
if string.match(what, "^lay%d") then 
	local R = Hud.refs local camp = R.go.frame.Parent.Parent
	Hud.mate = function() return "out" end Hud.friends() Hud.campUpdate(1 / 30)
	local W, H = 1558, 720
	local function put(o, x, y, a) o.Parent = camp o.AnchorPoint = a or Vector2.new(0.5, 0.5) o.Position = UDim2.fromOffset(x, y) o.Visible = true end
	-- Квадрат: наклейка сверху, слово снизу.
	local function sq(o, x, y, k)
		put(o, x, y) o.Rotation = 0 o.Size = UDim2.fromOffset(k, k)
		local best for _, ch in o:GetChildren() do if ch:IsA("ImageLabel") and ch.Size.X.Offset == 52 then ch.Visible = false end end
		for _, d in o:GetDescendants() do
			if d:IsA("ImageLabel") and (d.Size.X.Offset == 92 or d.Size.X.Offset == 62) and d.Size.X.Offset == d.Size.Y.Offset then d.AnchorPoint = Vector2.new(0.5, 0.5) d.Position = UDim2.new(0.5, 0, 0.5, -k * 0.16) d.Size = UDim2.fromOffset(k * 0.92, k * 0.92) best = d end
			if d:IsA("TextLabel") and #d.Text > 2 then d.TextXAlignment = Enum.TextXAlignment.Center d.Position = UDim2.new(0, 3, 1, -k * 0.38) d.Size = UDim2.new(1, -6, 0, k * 0.3) d.TextSize = Ui.fitpx(d.Text, k - 14, 23, true) d.ZIndex = 5 if d.Parent ~= o then d.Parent.ZIndex = 4 end end
		end
		if o == R.button_m_rebirth then R.rebirthBar.Visible = false end
	end
	local ids = { "m_pets", "m_up", "m_rebirth", "m_today", "shop", "settings" }
	local function sign(i, x, y, k) sq(R["button_" .. ids[i]], x, y, k) end
	local function word(text, x, y, w, h, color, pic, px) local b = Ui.button(camp, "", UDim2.fromOffset(x, y), UDim2.fromOffset(w, h), color, function() end, { anchor = Vector2.new(0.5, 0.5) })
		if pic then Ui.sticker(b.frame, pic, UDim2.new(0.5, 0, 0.5, -h * 0.16), UDim2.fromOffset(h * 0.92, h * 0.92)) end
		Ui.text(b.frame, text, if pic then UDim2.new(0, 3, 1, -h * 0.38) else UDim2.fromOffset(6, 0), if pic then UDim2.new(1, -6, 0, h * 0.3) else UDim2.new(1, -12, 1, -6), Ui.fitpx(text, w - 14, px or 23, true)).ZIndex = 5 return b.frame end
	-- Прыжок Roblox: на снимке его рисуем сами.
	local jump = Ui.new("Frame", { BackgroundColor3 = Color3.fromHex("2B3040"), BackgroundTransparency = 0.35, BorderSizePixel = 0, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromOffset(1430, 605), Size = UDim2.fromOffset(118, 118) }, camp)
	Ui.new("UICorner", { CornerRadius = UDim.new(0.5, 0) }, jump)
	Ui.pic(jump, "arrow", UDim2.fromScale(0.5, 0.5), UDim2.fromOffset(56, 56), nil, Vector2.new(0.5, 0.5)).Rotation = -90
	local lay = tonumber(string.sub(what, 4))
	R.menu.frame.Visible = false R.starter.frame.Visible = false R.build.frame.Visible = false R.friend.frame.Visible = false R.boosts.Visible = false
	if R.tip then R.tip.Visible = false end R.hintBoard.Visible = false R.best.Visible = false
	local pot = R.potions.frame
	local FR, BU = "Друг", "Строить"
	local function pack(x, y, k) return word("Набор", x, y, k, k, C.orange, "sun_lion.normal") end
	local function potion(x, y, k) pot.Visible = false local f = word("Зелья", x, y, k, k, C.violet, "potion_speed") Ui.tag(f, "2", UDim2.new(1, 6, 0, -8), 20, C.red, Vector2.new(1, 0), 5) end
	local function fold() R.whoList.Visible = false if R.whoInvite then R.whoInvite.Visible = false end R.who.frame.Visible = false end
	if lay == 1 then
		for i = 1, 6 do sign(i, 72 + (i - 1) % 2 * 112, 292 + (i - 1) // 2 * 112, 102) end
		word(FR, 779 - 214, 642, 102, 102, C.blue, "sled_husky") word(BU, 779 - 326, 642, 102, 102, C.violet, "crate_1")
		potion(779 + 214, 642, 102) pack(779 + 326, 642, 102)
	elseif lay == 2 then
		for i = 1, 3 do sign(i, 779 - 150 - 62 - (3 - i) * 112, 645, 102) end
		word(BU, 779 + 212, 645, 102, 102, C.violet, "crate_1") word(FR, 779 + 324, 645, 102, 102, C.blue, "sled_husky") sign(4, 779 + 436, 645, 102)
		sign(5, 62, 290, 92) potion(166, 290, 92) sign(6, 62, 392, 92) pack(166, 392, 92)
	elseif lay == 3 or lay == 6 then
		local m = word("Меню", 88, 300, 132, 132, C.red, "storm_wolf.normal", 30) Ui.badge(m, UDim2.new(1, -8, 0, 6), 24)
		word(FR, 779 - 214, 642, 102, 102, C.blue, "sled_husky") potion(779 + 214, 642, 102)
		for i = 1, 6 do R["button_" .. ids[i]].Visible = false end
		if lay == 6 then
			fold()
			Ui.new("Frame", { BackgroundColor3 = Ui.INK, BackgroundTransparency = 0.35, BorderSizePixel = 0, Size = UDim2.fromScale(1, 1) }, camp)
			local f = Ui.sheet(camp, UDim2.fromOffset(779, 380), UDim2.fromOffset(960, 560), C.red, C.cyan) f.ZIndex = 20
			Ui.title(f, "Меню", UDim2.fromOffset(40, 10), 48)
			local K, Y = 200, 200
			local names = { { 1 }, { 2 }, { BU, C.violet, "crate_1" }, { 3 }, { 4 }, { 5 }, { "Набор", C.orange, "sun_lion.normal" }, { 6 } }
			for i, n in names do
				local x, y = 135 + (i - 1) % 4 * 230, 205 + (i - 1) // 4 * 226
				local o if type(n[1]) == "number" then o = R["button_" .. ids[n[1]]] sq(o, x, y, K) else o = word(n[1], x, y, K, K, n[2], n[3], 34) end
				o.Parent = f
				for _, d in o:GetDescendants() do if d:IsA("TextLabel") and #d.Text > 2 then d.TextSize = Ui.fitpx(d.Text, K - 20, 34, true) end end
			end
		end
	elseif lay == 4 then
		fold()
		for i = 1, 6 do sign(i, 1262 + (i - 1) % 3 * 112, 150 + (i - 1) // 3 * 112, 102) end
		word("Игроки 7", 1374, 60, 326, 44, C.violet, nil, 22) R.step.frame.Visible = false R.stepSmall.frame.Visible = false
		R.go.frame.Parent = camp R.go.frame.Position = UDim2.fromOffset(1322, 508) R.go.frame.AnchorPoint = Vector2.new(0.5, 1)
		R.go.frame.Position = UDim2.fromOffset(1190, 654)
		word(FR, 1430, 480, 102, 102, C.blue, "sled_husky") word(BU, 1318, 480, 102, 102, C.violet, "crate_1") potion(1206, 480, 102) pack(1094, 480, 102)
	elseif lay == 5 then
		fold()
		for i = 1, 5 do sign(i, 700 + (i - 1) * 112, 62, 102) end
		word(BU, 1260, 62, 102, 102, C.violet, "crate_1") word("Игроки 7", 1379, 62, 112, 102, C.slate, nil, 22) sign(6, 1498, 62, 92)
		R.step.frame.Visible = false R.stepSmall.frame.Visible = false R.sky.Visible = false R.event.Visible = false
		word(FR, 779 - 214, 642, 102, 102, C.blue, "sled_husky") potion(779 + 214, 642, 102) pack(779 + 326, 642, 102)
	end
shot("ui_" .. what .. tail) return done() end
if what == "" or what == "camp" or what == "0" then shot("ui_camp" .. tail) return done() end
for _, w in if what == "all" then { "pets", "nests", "index", "garage", "upgrades", "rebirth", "tracks", "trade", "top", "quests", "gifts", "daily", "shop", "potions", "settings", "egg", "sled" } else { if what == "nests3" then "nests" else what } do
	Windows.open(if EXTRA[w] then EXTRA[w][1] else w)
	if EXTRA[w] then EXTRA[w][2]() end
	for _, one in arg do if string.match(one, "^card%d$") then click(tonumber(string.sub(one, 5))) end end
	for _ = 1, 3 do frame(1 / 30, true) end
	local list = table.find(arg, "low") and env.gui:FindFirstChild("List", true)
	if list then
		-- Прокрутки в снимке нет: поднимаем сами карточки.
		local grid, up = list:FindFirstChildWhichIsA("UIGridLayout"), 0
		for _, f in list:GetChildren() do if f:IsA("GuiObject") then up += 1 end end
		for _, f in list:GetChildren() do if f:IsA("GuiObject") and grid and f.LayoutOrder <= up - 6 then f.Visible = false end end
	end
	-- Полоса прокрутки в снимке: видимая высота списка. at240: пролистано на 240.
	local lane, at = env.gui:FindFirstChild("List", true), string.match("--ARG", "at(%d+)")
	if lane and lane:IsA("ScrollingFrame") and lane.Size.Y.Scale == 1 and lane.Parent.Size.Y.Offset > 0 then lane:SetAttribute("High", lane.Parent.Size.Y.Offset + lane.Size.Y.Offset) lane:SetAttribute("At", tonumber(at or 0)) end
	shot("ui_" .. (if what == "nests3" then what else w) .. tail, if what == "all" then "gui" else nil)
	Windows.close()
end
return done()
