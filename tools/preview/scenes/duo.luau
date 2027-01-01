-- Окно «Вдвоём» после заезда: duo:<секунда>[:<секунда>…][:ru][:phone][:pad], каждая секунда отдельной картинкой. Моменты раскадровкой: duofilm.
local arg = string.split("--ARG", ":")
local ru, small = table.find(arg, "ru") ~= nil, table.find(arg, "phone") ~= nil
mod("L10n").ru = ru
if small then env.view = Vector2.new(844, 390) elseif table.find(arg, "pad") then env.view = Vector2.new(1024, 768) end
local list = {} for _, a in arg do if tonumber(a) then table.insert(list, tonumber(a)) end end
mod("Yard").plan = function() return nil end -- у подставных игроков двора нет
Hud.init() Windows.init() Camp.build()
local Duo = mod("Duo")
Duo.init()
Hud.invite = function() end
local pets, t = team({ "frost_mammoth:normal:3000", "crystal_dragon:gold:1200", "sun_lion:normal:600" })
WS:SetAttribute("YetiEvent", 0) WS:SetAttribute("YetiPeriod", 1200)
local function data(o) for k, v in { speed = 8.01e5, rate = 520, coins = 7500, pets = pets, team = t, best = 3480, hatched = 9, settings = { g_done = true }, journey = { Step = 8, Have = 1757 } } do o[k] = o[k] or v end State.set(state(o)) end
data({ runs = 0 }) assert(not Hud.duo(), "до первого заезда рано")
root.CFrame = State.campSpawn()
for _ = 1, 30 do frame(1 / 30, true) end
WS.CurrentCamera.CFrame = CFrame.lookAt(Vector3.new(0, 16, 178), Vector3.new(-66, 5, 138))
data({ runs = 1 }) assert(Hud.duo(), "после первого должно выйти")
local World, now = mod("World"), 0
for _, at in list do
	while now < at do Duo.step(1 / 30) World.update(1 / 30) now += 1 / 30 end
	shot("duo" .. (if ru then "_ru" else "") .. (if small then "_phone" elseif table.find(arg, "pad") then "_pad" else "") .. string.format("_%02d", at * 10))
end
Duo.close()
assert(not Hud.duo(), "второй раз не выходит")
return done()
