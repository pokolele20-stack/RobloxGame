-- Окна и лагерь в новом виде. ui: лагерь и гнёзда, ui:<окно> одно окно, ui:<окно>:ru по-русски, ui:<окно>:phone на экране телефона, ui:<окно>:low список внизу. ui:egg шансы перед покупкой, ui:sled слова на карточке саней, ui:drop отметить и отпустить оптом, ui:dropsure кто уйдёт, ui:goal спросить перед заездом.
-- :snow ещё не доезжал до леса, :low список внизу.
-- Нажатие по надписи или имени кнопки: сцена ведёт окно так же, как палец.
if string.find("--ARG", "index:.*glow") then local o = require(Shared.PetData).order for i = 1, #o // 2 do o[i], o[#o + 1 - i] = o[#o + 1 - i], o[i] end end -- список вверх ногами: новые звери первыми
local acts = {} do local Ui = mod("Ui") local real = Ui.button Ui.button = function(p, text, pos, size, color, act, o) local b = real(p, text, pos, size, color, act, o) table.insert(acts, { b, act }) return b end end
local function click(name) for i = #acts, 1, -1 do local b = acts[i][1] if b.frame:IsDescendantOf(gui) and (b.label.Text == name or b.frame.Name == name or b.frame.LayoutOrder == name) then acts[i][2]() return end end error("нет кнопки " .. tostring(name)) end
local arg = string.split("--ARG", ":")
local what, ru, small = arg[1], table.find(arg, "ru") ~= nil, table.find(arg, "phone") ~= nil
local L = mod("L10n") L.ru = ru
if small then env.view = Vector2.new(844, 390) end
if table.find(arg, "pad") then env.view = Vector2.new(1024, 768) end
if table.find(arg, "se") then small, env.view = true, Vector2.new(667, 375) end -- самый узкий телефон
if string.sub("--ARG", 1, 4) == "post" or string.sub("--ARG", 1, 5) == "evwin" then WS:SetAttribute("Post", true) WS:SetAttribute("PostLeft", if table.find(arg, "late") then 0 else 83) end
Hud.init() Windows.init() if WS:GetAttribute("Post") then mod("PostView").init() end Camp.build()
local now = os.time()
local pets, t = team({ "frost_mammoth:normal:3000:celestial", "crystal_dragon:gold:1200:eternal", "sun_lion:normal:600:apocalyptic", "moss_shoebill:ice:300:mythic", "prism_mantis:normal:80:shadow", "frost_jerboa:rainbow:40:lucky", "leaf_pangolin:normal:40:cosmic", "candy_baku:normal:20:haunted", "crystal_nautilus:normal:20", "storm_wolf:normal:400" })
if string.sub(what, 1, 4) == "drop" then for i = 1, 60 do pets["z" .. i] = { s = PetData.order[i * i % 19 + 1], m = if i % 9 == 0 then "gold" elseif i % 5 == 0 then "ice" else "normal", x = i * 3 } end end
if table.find(arg, "packs") then pets, t = team({ "prism_ceratops:normal:18000", "shatter_bull:normal:18000", "hoop_cobra:normal:4100", "shatter_bull:normal:18000:eternal", "frost_mammoth:normal:3000" }) end -- звери наборов; cardN последним словом: открыть карточку N
local glow = table.find(arg, "glow") if glow then table.insert(arg, #arg, "packs") pets, t = team({ "walrus_pup:radiant:0", "void_tarasque:radiant:0", "celestial_qilin:radiant:0", "yeti_king:radiant:0", "frost_mammoth:normal:3000" }) end -- звери сияющего яйца, карточка так же: glow:card1
if table.find(arg, "new") then pets, t = team({ "frost_jerboa:normal:3", "snow_markhor:normal:0" }) t = { t[1] } end -- новичок: один в команде, один в запасе
local nests = {}
for i, e in { "egg_snow", if table.find(arg, "glow") then "egg_radiant" else "egg_desert", "egg_candy", "egg_crystal", "egg_lava", "egg_space" } do table.insert(nests, { egg = e, at = now + ({ -5, 123, -5, 460, 852, -5 })[i] }) end
local full = what ~= "nests3"
WS:SetAttribute("YetiEvent", 0) WS:SetAttribute("YetiPeriod", 1200)
State.set(state({ speed = 8.01e7, rate = 5200, coins = 75000, coinMult = 6.2, pets = pets, team = t, slots = if table.find(arg, "new") then 3 else 5, best = if table.find(arg, "snow") then 4200 else 12480, tread = 4, rebirths = 2, hatched = 60, runs = 30, luck = 1.5, nestSlots = if full then 6 else 3,
	nests = if full then nests else { nests[1], nests[4] }, sleds = { sled_start = true, sled_husky = true, sled_moss = true }, sled = "sled_husky", up = { magnet = 3 }, index = { ["walrus_pup:radiant"] = glow and true or nil, ["yeti_king:radiant"] = glow and true or nil, ["frost_jerboa:normal"] = true, ["storm_wolf:normal"] = true, ["sun_lion:gold"] = true, ["snow_markhor:normal"] = true },
	items = { egg_snow = 3, egg_crystal = 1, potion_speed = 2, potion_luck = 1, treat = 14, tuft = 6 }, journey = { Step = 8, Have = 1757 }, pity = { 3, 5, 26 },
	gifts = if table.find(arg, "got") then { 1, 2, 3, 4, 5, 6, 7, 8 } else { 1 }, settings = { g_done = true }, sold = { [2] = 3 }, wild = { 1 }, quests = { { id = "runs5", goal = 5, have = 5, claimed = false }, { id = "hatch6", goal = 6, have = 4, claimed = false }, { id = "hatch15", goal = 15, have = 15, claimed = true } } }))
answers["Daily.Status"] = if table.find(arg, "got") then { canClaim = false, rewardIndex = 6, nextStreak = 6 } else { canClaim = true, rewardIndex = 3, nextStreak = 3 }
answers["Leaderboard.Get"] = {}
for i, n in { "NordicFox", "Pavel_2014", "sledqueen", "Игрок", "Mika", "Tundra88", "Olaf" } do table.insert(answers["Leaderboard.Get"], { rank = i, userId = if i == 4 then 1 else i + 9, displayName = n, value = 41250 - i * 2310 }) end
local Products = require(Shared.Products)
if Products.products.DomePack.id == 0 and not table.find(arg, "nodome") then Products.products.DomePack.id = 1 end -- товара ещё нет: в кадре он как в продаже
Hud.price = function(key, label) label.Text = utf8.char(0xE002) .. (Products.passes[key] or Products.products[key]).price end -- цены магазина в облаке не спросить
-- Соседи по серверу для списка справа.
if what == "post" then -- few начало, full собрал, late кончились, got получил
	local n = if table.find(arg, "few") then { 2, 0 } elseif table.find(arg, "full") or table.find(arg, "got") or table.find(arg, "late") then { 3, 3, 3, 3, 3 } else { 3, 3, 2, 1 }
	local list = {} for i, k in n do if k > 0 then table.insert(list, { id = 100 + i, n = k }) end end
	State.data.post = { list = list, full = #n == 5, got = if table.find(arg, "got") then 1 else 0, no = if table.find(arg, "got") then 17 elseif table.find(arg, "late") then -1 else 0 }
end
me.FindFirstChild = me.FindFirstChild or function() return nil end
for i, n in { "NordicFox", "Pavel_2014", "sledqueen", "Tundra88", "Olaf", "Mika_the_Fox99" } do
	local at = { Speed = 10 ^ (i + 2.3), Best = ({ 900, 3400, 7200, 11800, 16000, 26000 })[i], Admin = i == 5 or nil }
	table.insert(env.players, setmetatable({ DisplayName = n, Name = n, UserId = i + 20, GetAttribute = function(_, k) return at[k] end }, { __index = me }))
end
me.attrs.Speed, me.attrs.Best = 8.01e7, 12480
if what == "postlead" then me.attrs.Plot = tonumber(string.match("--ARG", "plot(%d)")) or 2 State.data.post = { list = {}, full = false, got = 0, no = 0, way = true } end
root.CFrame = State.campSpawn()
for _ = 1, 30 do frame(1 / 30, true) end
WS.CurrentCamera.CFrame = CFrame.lookAt(Vector3.new(0, 16, 178), Vector3.new(-66, 5, 138))
local EXTRA = { oddsyeti = { "shop", function() Windows.gamble("YetiEvent") end }, oddstrack = { "tracks", function() Windows.gamble("TrackReroll") end }, oddsegg = { "trade", function() Windows.gamble("egg", 1) end }, egg = { "nests", function() Windows.deal(4) end }, sled = { "garage", function() Windows.tell("sled_husky") end },
	drop = { "pets", function() click("Bulk") click(L.name(PetData.RARITY[2])) end }, dropsure = { "pets", function() click("Bulk") click(L.name(PetData.RARITY[2])) click(10) click(14) click("Drop") end } }
local tail = (if ru then "_ru" else "") .. (if small then (if table.find(arg, "se") then "_se" else "_phone") else "") .. (if table.find(arg, "low") then "_low" elseif table.find(arg, "got") then "_got" elseif table.find(arg, "pad") then "_pad" elseif table.find(arg, "packs") then "_" .. arg[#arg] elseif table.find(arg, "new") or table.find(arg, "late") or table.find(arg, "full") or table.find(arg, "few") then "_" .. arg[#arg] else "")
if table.find(arg, "mate") then Hud.mate = function() return "one", env.players[2] end end Hud.friends() State.data.boosts.speed = os.time() + 740 Hud.campUpdate(1 / 30)
if what == "postlead" then -- стрелки до моржа из своего участка: у ворот, с настила, на полпути и у круга, где они гаснут
	local cam, Post, P = WS.CurrentCamera, require(Shared.Post), mod("Place")
	local function look(at, name)
		root.CFrame = at
		for _ = 1, 20 do frame(1 / 30, true) end
		cam.CFrame, cam.FieldOfView = CFrame.lookAt((at * CFrame.new(0, 11, 17)).Position, (at * CFrame.new(0, 1, -14)).Position), 70
		for _ = 1, 40 do frame(1 / 30, true) P.update(1 / 30) P.pose(1 / 30) mod("SnowMan").update(1 / 30) end
		Rig.flush() drawSigns() shot("ui_postlead_" .. name .. tail) signs:ClearAllChildren()
		print(name, "стрелка", Camp.leading, Hud.hint)
	end
	local goal, here = (Post.AT * CFrame.new(0, 0, -21)).Position, State.campSpawn()
	look(CFrame.lookAt(here.Position, Vector3.new(0, here.Y, 173)), "spawn")
	look(require(Shared.Plots).deck(me.attrs.Plot) * CFrame.new(6, 3, 0), "deck")
	look(CFrame.lookAt(Vector3.new(-8, 3, 168), goal * Vector3.new(1, 0, 1) + Vector3.new(0, 3, 0)), "plaza")
	look(CFrame.lookAt(goal + Vector3.new(10, 3, -3), goal + Vector3.new(0, 3, 0)), "ring")
	return done()
end
if what == "postcamp" then -- морж глазами игрока: у места появления и у круга
	local P, cam = mod("Place"), WS.CurrentCamera
	local function look(a, b, name) cam.CFrame, cam.FieldOfView = CFrame.lookAt(a, b), 70 for _ = 1, 150 do frame(1 / 30, true) P.update(1 / 30) P.pose(1 / 30) mod("SnowMan").update(1 / 30) end Rig.flush() drawSigns() shot("ui_postcamp_" .. name .. tail) signs:ClearAllChildren() end
	local spawn = State.campSpawn()
	print("место появления", spawn)
	look((spawn * CFrame.new(0, 7, 12)).Position, (spawn * CFrame.new(0, 2, -10)).Position, "spawn")
	local X = require(Shared.Post).AT
	root.CFrame = X * CFrame.new(3, 0, -34)
	look(X * Vector3.new(4, 7, -47), X * Vector3.new(3, 8.5, 0), "near")
	return done()
end
if what == "evwin" then -- три примера окна события: scene живой кадр, letter письмо, card карточка
	local Ui, P, cam, C, V2 = mod("Ui"), mod("Place"), WS.CurrentCamera, mod("Ui").C, Vector2.new
	local X = require(Shared.Post).AT
	local function tr(en, r) return if ru then r else en end
	local function live(a, b, fov) cam.CFrame, cam.FieldOfView = CFrame.lookAt(a, b), fov for _ = 1, 110 do frame(1 / 30, true) P.update(1 / 30) P.pose(1 / 30) mod("SnowMan").update(1 / 30) end Rig.flush() end
	local L_, MID = Enum.TextXAlignment.Left, V2(0.5, 0.5)
	local function walrus(parent, pos, size)
		local PM = mod("Postman") local p = PM.new(10) for _ = 1, 30 do PM.step(p, 1 / 30, CFrame.identity) end
		return Ui.model(parent, p.rig, pos, size, MID)
	end
	local function cross(parent, pos) local b = Ui.button(parent, "", pos, UDim2.fromOffset(68, 70), C.yellow, function() end, { anchor = MID, pic = "chip" }) Ui.pic(b.frame, "cross", UDim2.new(0.5, 0, 0.5, -3), UDim2.fromOffset(32, 32), Ui.INK, MID) end
	local pick = arg[2]
	local hudOff = function() for _, n in { "Camp", "Pops", "Ride" } do local g = gui:FindFirstChild(n, true) if g then g.Enabled = false end end end
	local layer = Ui.screen("Show", 9) Ui.fit()
	local view = env.view
	local W, H = view.X * layer.Size.X.Scale, view.Y * layer.Size.Y.Scale
	print("экран", W, H)
	local pets = { "yeti_king.radiant", "celestial_qilin.radiant", "void_tarasque.radiant", "walrus_pup.radiant" }
	if pick == "scene" then
		hudOff()
		root.CFrame = X * CFrame.new(-22, 3, -42)
		live(X * Vector3.new(-27, 5, -35), X * Vector3.new(-10.5, 9, 0), 37)
		for _, d in WS:GetDescendants() do
			if d:IsA("SurfaceGui") and d.PixelsPerStud == 50 and (d.Parent :: any).Position and ((d.Parent :: any).Position - X.Position).Magnitude < 40 then d:Destroy() end
		end
		local x = W * 0.56
		local w = math.min(600, W - x - 40)
		local y = H / 2 - 270
		Ui.tag(layer, tr("EVENT IS ON", "ИВЕНТ НАЧАЛСЯ"), UDim2.fromOffset(x, y), 34, C.yellow, nil, -3)
		local big = tr("Radiant egg", "Сияющее яйцо")
		Ui.title(layer, big, UDim2.fromOffset(x, y + 74), Ui.fitpx(big, w, 90, true))
		local one = Ui.panel(layer, UDim2.fromOffset(x, y + 178), UDim2.fromOffset(w, 150), C.violet, nil, "card")
		for i, n in pets do Ui.sticker(one, n, UDim2.new((i - 0.5) / 4, 0, 0.5, -6), UDim2.fromOffset(150, 150)) end
		local how = tr("Ride 3 times with each of 5 friends", "Съезди по 3 раза с 5 друзьями")
		Ui.text(layer, how, UDim2.fromOffset(x, y + 344), UDim2.fromOffset(w, 44), Ui.fitpx(how, w, 36, true), { align = L_, over = true })
		local left = tr("83 of 100 eggs left", "Осталось яиц: 83 из 100")
		Ui.text(layer, left, UDim2.fromOffset(x, y + 390), UDim2.fromOffset(w, 40), Ui.fitpx(left, w, 32, true), { align = L_, color = C.yellow, over = true })
		Ui.button(layer, tr("Go to the walrus", "К моржу"), UDim2.fromOffset(x, y + 446), UDim2.fromOffset(w, 92), C.green, function() end, { px = 42 })
		cross(layer, UDim2.fromOffset(W - 62, 60))
	else
		local spawn = State.campSpawn()
		live((spawn * CFrame.new(0, 7, 12)).Position, (spawn * CFrame.new(0, 2, -10)).Position, 70)
		if pick == "letter" then
			local shade = Ui.new("Frame", { BackgroundColor3 = Ui.INK, BackgroundTransparency = 0.45, BorderSizePixel = 0, Size = UDim2.fromScale(1, 1) }, layer)
			local hub = Ui.box(layer, UDim2.fromScale(0.5, 0.5), UDim2.fromOffset(900, 560), MID) Ui.scale(hub, math.min(1.1, (H - 40) / 640))
			local back = Ui.panel(hub, UDim2.new(0.5, 0, 0.5, 40), UDim2.fromOffset(900, 470), C.red, MID, "card") back.Rotation = -4
			local paper = Ui.panel(hub, UDim2.new(0.5, 0, 0.5, 0), UDim2.fromOffset(820, 520), Color3.fromRGB(255, 244, 217), MID, "card")
			for i = 0, 17 do for _, top in { true, false } do -- полосы почтового конверта
				Ui.new("Frame", { BackgroundColor3 = if i % 2 == 0 then C.red else C.blue, BorderSizePixel = 0, Position = UDim2.new(0, 30 + i * 43, if top then 0 else 1, if top then 16 else -36), Size = UDim2.fromOffset(30, 12) }, paper)
			end end
			local ink = { color = Ui.INK, align = L_ }
			local head = tr("A letter from the walrus", "Письмо от моржа")
			Ui.text(paper, head, UDim2.fromOffset(290, 48), UDim2.fromOffset(330, 60), Ui.fitpx(head, 330, 46, true), ink)
			local body = tr("Bring 5 friends and ride 3 times with each. I will give you a radiant egg.", "Приведи 5 друзей и съезди с каждым 3 раза. Отдам тебе сияющее яйцо.")
			Ui.text(paper, body, UDim2.fromOffset(290, 112), UDim2.fromOffset(340, 170), 32, { color = Ui.INK, align = L_, wrap = true, top = true })
			local stamp = Ui.panel(paper, UDim2.new(1, -112, 0, 138), UDim2.fromOffset(144, 164), C.violet, MID, "card") stamp.Rotation = 6
			Ui.sticker(stamp, "egg_radiant", UDim2.new(0.5, 0, 0.5, -6), UDim2.fromOffset(150, 150))
			for i, n in pets do Ui.sticker(paper, n, UDim2.fromOffset(340 + (i - 1) * 118, 330), UDim2.fromOffset(128, 128)) end
			Ui.tag(paper, tr("83 of 100 left", "Осталось 83 из 100"), UDim2.new(1, -118, 0, 246), 20, C.yellow, MID, 3)
			Ui.button(paper, tr("Go to the walrus", "К моржу"), UDim2.new(0, 290, 1, -48), UDim2.fromOffset(490, 80), C.green, function() end, { px = 38, anchor = V2(0, 1) })
			walrus(hub, UDim2.new(0, 130, 0.5, 20), UDim2.fromOffset(470, 560))
			Ui.tag(hub, tr("EVENT IS ON", "ИВЕНТ НАЧАЛСЯ"), UDim2.new(0, 170, 0, -6), 34, C.yellow, MID, -7)
			cross(hub, UDim2.new(1, -40, 0, 18))
		else
			local k = if small then 1 else 1
			local card = Ui.panel(layer, UDim2.new(0.5, 0, 0, if small then 196 else 210), UDim2.fromOffset(620, 176), C.violet, MID, "card")
			Ui.rays(card, UDim2.fromScale(0.2, 0.5), 0.2)
			walrus(card, UDim2.new(0, 84, 0.5, -34), UDim2.fromOffset(280, 290))
			local big = tr("Radiant egg", "Сияющее яйцо")
			Ui.title(card, big, UDim2.fromOffset(184, 26), Ui.fitpx(big, 300, 42, true))
			local how = tr("5 friends, 3 rides with each", "5 друзей, 3 поездки с каждым")
			Ui.text(card, how, UDim2.fromOffset(184, 74), UDim2.fromOffset(300, 30), Ui.fitpx(how, 300, 24, true), { align = L_ })
			Ui.button(card, tr("Show me", "Покажи"), UDim2.fromOffset(184, 108), UDim2.fromOffset(180, 54), C.green, function() end, { px = 26 })
			Ui.text(card, tr("83 of 100", "83 из 100"), UDim2.fromOffset(374, 114), UDim2.fromOffset(120, 36), 24, { color = C.yellow, align = L_ })
			Ui.sticker(card, "egg_radiant", UDim2.new(1, -66, 0.5, -10), UDim2.fromOffset(170, 170))
			Ui.tag(card, tr("EVENT IS ON", "ИВЕНТ НАЧАЛСЯ"), UDim2.fromOffset(250, 0), 24, C.yellow, MID, -4)
			cross(card, UDim2.new(1, -8, 0, 6))
		end
	end
	Rig.flush() drawSigns() shot("evwin_" .. pick .. tail) signs:ClearAllChildren()
	return done()
end
if what == "goal" then Hud.follow() shot("ui_goal" .. tail) return done() end
if what == "" or what == "camp" or what == "0" then shot("ui_camp" .. tail) return done() end
for _, w in if what == "all" then { "pets", "nests", "index", "garage", "upgrades", "rebirth", "tracks", "trade", "top", "m_today", "shop", "potions", "settings", "egg", "sled" } else { if what == "nests3" then "nests" else what } do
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
