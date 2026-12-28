-- Предложение и магазин на выбор: looks <вид A|B|C>, дальше через двоеточие: shop, ru, phone, se, pad, pc, low (новичок), at240 (пролистать).
local arg = string.split("--ARG", ":")
local function has(k) return table.find(arg, k) ~= nil end
local L = mod("L10n") L.ru = has("ru")
env.view = if has("phone") then Vector2.new(844, 390) elseif has("se") then Vector2.new(667, 375) elseif has("pad") then Vector2.new(1024, 768) elseif has("pc") then Vector2.new(1920, 1080) else Vector2.new(1280, 720)
Hud.init() Windows.init() Camp.build()
local Offer = mod("Offer")
Offer.init()
Offer.look, Windows.look = arg[1], arg[1]
local Products = require(Shared.Products)
Hud.price = function(key, label) label.Text = utf8.char(0xE002) .. (Products.passes[key] or Products.products[key]).price end -- цены магазина в облаке не спросить
local new = has("low")
local pets, t = team(if new then { "snow_markhor:normal:400", "frost_jerboa:normal:300", "leaf_pangolin:normal:60" } else { "frost_mammoth:normal:3000", "crystal_dragon:normal:1200", "moss_shoebill:normal:600" })
local tread = if new then 1 else 4
local pull = {} for _, uid in t do table.insert(pull, pets[uid]) end
WS:SetAttribute("YetiEvent", 0) WS:SetAttribute("YetiPeriod", 1200)
State.set(state({ speed = if new then 4200 else 8.01e5, rate = Balance.trainRate(Balance.teamPower(pull), tread, 0), tread = tread, coins = 7500, pets = pets, team = t, best = if new then 3480 else 21480, runs = 3, hatched = 9, sleds = { sled_start = true, sled_husky = true }, sled = "sled_husky", journey = { Step = 8, Have = 1757 } }))
for _, key in arg do if Products.passes[key] then me.attrs["Pass_" .. key] = true end end
root.CFrame = State.campSpawn()
for _ = 1, 30 do frame(1 / 30, true) end
WS.CurrentCamera.CFrame = CFrame.lookAt(Vector3.new(-8, 14, 150), Vector3.new(-66, 5, 122))
Hud.campUpdate(1 / 30)
local name = "look_" .. string.gsub("--ARG", ":", "_")
if has("shop") then
	Windows.open("shop")
	local at = tonumber(string.match("--ARG", "at(%d+)") or 0)
	for _ = 1, 3 do frame(1 / 30, true) Windows.update() end
	local lane = env.gui:FindFirstChild("List", true)
	local side = lane.ScrollingDirection == Enum.ScrollingDirection.X
	lane:SetAttribute("High", if side then lane.Parent.Size.X.Offset else lane.Parent.Size.Y.Offset + lane.Size.Y.Offset) lane:SetAttribute("At", at)
	if at > 0 then for _ = 1, 60 do Windows.update() end end
else
	Offer.show(require(Shared.Packs).byKey[if new then "StarterPack" else "PhoenixPack"])
	for _ = 1, if arg[1] == "A" then 90 else 80 do Offer.update(1 / 30) end
end
shot(name)
return done()
