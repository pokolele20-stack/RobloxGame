-- Окно набора и магазин. Через двоеточие: shop, ru, phone, se, pad, pc, low (новичок, стартовый набор), at240 (пролистать), t40 (кадр на 4.0 с),
-- dome: набор трицератопса, в магазине он рядом с остальными,
-- full (команда и так сильнее), имя пропуска (куплен), pet=вид (поставить в набор другого зверя: проверить высоких и длинных).
-- film=0-60: кадры с 0 по 60, 20 в секунду, для ролика. low:full: стартовый набор у сильной команды.
local text = "--ARG"
local arg = string.split(text, ":")
local function has(k) return table.find(arg, k) ~= nil end
local L = mod("L10n") L.ru = has("ru")
env.view = if has("phone") then Vector2.new(844, 390) elseif has("se") then Vector2.new(667, 375) elseif has("pad") then Vector2.new(1024, 768) elseif has("pc") then Vector2.new(1920, 1080) else Vector2.new(1280, 720)
Hud.init() Windows.init() Camp.build()
local Offer, Packs = mod("Offer"), require(Shared.Packs)
Offer.init()
local Products = require(Shared.Products)
Hud.price = function(key, label) label.Text = utf8.char(0xE002) .. (Products.passes[key] or Products.products[key]).price end -- цены магазина в облаке не спросить
local new = has("low")
if has("dome") and Products.products.DomePack.id == 0 then Products.products.DomePack.id = 1 end
workspace:SetAttribute("LeftDomePack", if has("late") then 0 else 17)
local pack = Packs.byKey[if new then "StarterPack" elseif has("dome") then "DomePack" else "PhoenixPack"]
local other = string.match(text, "pet=([%w_]+)")
if other then pack.pet, pack.en, pack.ru = other, PetData.pets[other].en, PetData.pets[other].ru end
local pets, t = team(if new and not has("full") then { "snow_markhor:normal:400", "frost_jerboa:normal:300", "leaf_pangolin:normal:60" } elseif has("full") then { "astral_leviathan:gold:90000", "astral_leviathan:gold:90000", "astral_leviathan:gold:90000" } else { "frost_mammoth:normal:3000", "crystal_dragon:normal:1200", "moss_shoebill:normal:600" })
local tread = if new then 1 else 4
local pull = {} for _, uid in t do table.insert(pull, pets[uid]) end
WS:SetAttribute("YetiEvent", 0) WS:SetAttribute("YetiPeriod", 1200)
State.set(state({ speed = if new then 9200 else 8.01e5, rate = Balance.trainRate(Balance.teamPower(pull), tread, 0), tread = tread, coins = 7500, pets = pets, team = t, best = if new then 9480 else 21480, runs = 3, hatched = 9, sleds = { sled_start = true, sled_husky = true }, sled = "sled_husky", journey = { Step = 8, Have = 1757 } }))
for _, key in arg do if Products.passes[key] then me.attrs["Pass_" .. key] = true end end
root.CFrame = State.campSpawn()
for _ = 1, 30 do frame(1 / 30, true) end
WS.CurrentCamera.CFrame = CFrame.lookAt(Vector3.new(-8, 14, 150), Vector3.new(-66, 5, 122))
Hud.campUpdate(1 / 30)
local name = "offer_" .. string.gsub(string.gsub(text, ":", "_"), "[=-]", "")
if has("shop") then
	Windows.open("shop")
	local at = tonumber(string.match(text, "at(%d+)") or 0)
	for _ = 1, 3 do frame(1 / 30, true) Windows.update() end
	local lane = env.gui:FindFirstChild("List", true)
	lane:SetAttribute("High", lane.Parent.Size.Y.Offset + lane.Size.Y.Offset) lane:SetAttribute("At", at)
	if at > 0 then for _ = 1, 60 do Windows.update() end end
	shot(name)
	return done()
end
Offer.show(pack)
local ask, on = string.match(text, "ask(%d)=(%d+)") -- ask3=20: на 2.0 с нажали третью способность
local from, to = string.match(text, "film=(%d+)-(%d+)")
local every = tonumber(string.match(text, "every(%d+)") or 1) -- every3: каждый третий кадр ролика, для раскадровки
if from then
	for i = 0, tonumber(to) do
		if i >= tonumber(from) and i % every == 0 then shot(string.format("film_%04d", i), "gui") end
		if ask and i == tonumber(on) * 2 then Offer.ask(tonumber(ask)) end
		for _ = 1, 3 do Offer.update(1 / 60) end
	end
	return done()
end
local when = tonumber(string.match(text, ":t(%d+)") or 27) / 10
for i = 1, when * 30 do
	if ask and i == tonumber(on) * 3 then Offer.ask(tonumber(ask)) end
	Offer.update(1 / 30)
end
shot(name)
return done()
