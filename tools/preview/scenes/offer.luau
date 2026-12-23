-- Предложение зверя: offer, offer:ru, offer:phone.
local arg = string.split("--ARG", ":")
local ru, small = table.find(arg, "ru") ~= nil, table.find(arg, "phone") ~= nil
mod("L10n").ru = ru
if small then env.view = Vector2.new(844, 390) end
Hud.init() Windows.init() Camp.build()
local Offer = mod("Offer")
Offer.init()
local tail = (if ru then "_ru" else "") .. (if small then "_phone" else "")
local pets, t = team({ "frost_mammoth:normal:3000", "crystal_dragon:gold:1200", "sun_lion:normal:600" })
WS:SetAttribute("YetiEvent", 0) WS:SetAttribute("YetiPeriod", 1200)
local function data(o) for k, v in { speed = 8.01e5, rate = 520, coins = 7500, pets = pets, team = t, best = 3480, runs = 3, hatched = 9, journey = { Step = 8, Have = 1757 } } do o[k] = o[k] or v end State.set(state(o)) end
data({ runs = 2 })
root.CFrame = State.campSpawn()
for _ = 1, 30 do frame(1 / 30, true) end
WS.CurrentCamera.CFrame = CFrame.lookAt(Vector3.new(-8, 14, 150), Vector3.new(-66, 5, 122))
Offer.update(1 / 30)
assert(not Offer.tick(), "до заезда предлагать нельзя")
data({ runs = 3 }) assert(Offer.tick(), "после третьего заезда должно выйти")
for _ = 1, 10 do Offer.update(1 / 30) end
task.wait(2) -- цена приходит от Roblox
shot("offer_phoenix" .. tail)
Offer.close()
data({ runs = 4 }) assert(not Offer.tick(), "второй раз сразу нельзя")
data({ purchases = { PhoenixPack = 1 } })
Offer.show(Offer.pick(State.data))
for _ = 1, 10 do Offer.update(1 / 30) end
task.wait(2) -- цена приходит от Roblox
shot("offer_wolf" .. tail)
Offer.close()
data({ purchases = { PhoenixPack = 1, StarterPack = 1 } }) assert(Offer.pick(State.data) == nil, "купленное не предлагаем")
return done()
