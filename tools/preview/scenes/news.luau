-- Окно «Что нового» у игравшего до обновления: news:<секунда>[:<секунда>…][:ru][:phone][:pad].
local arg = string.split("--ARG", ":")
local ru = table.find(arg, "ru") ~= nil
mod("L10n").ru = ru
if table.find(arg, "phone") then env.view = Vector2.new(844, 390) elseif table.find(arg, "pad") then env.view = Vector2.new(1024, 768) end
local News = mod("News")
local list = {} for _, a in arg do if tonumber(a) then table.insert(list, tonumber(a)) end end
mod("Yard").plan = function() return nil end -- у подставных игроков двора нет
Hud.init() Windows.init() Camp.build()
News.init()
local pets, t = team({ "frost_mammoth:normal:3000", "crystal_dragon:gold:1200", "sun_lion:normal:600" })
WS:SetAttribute("YetiEvent", 0) WS:SetAttribute("YetiPeriod", 1200)
State.set(state({ speed = 8.01e5, rate = 520, coins = 7500, pets = pets, team = t, best = 3480, hatched = 9, runs = 12, did = {}, settings = { g_done = true, duo = true }, journey = { Step = 8, Have = 1757 } }))
root.CFrame = State.campSpawn()
for _ = 1, 30 do frame(1 / 30, true) end
WS.CurrentCamera.CFrame = CFrame.lookAt(Vector3.new(0, 16, 178), Vector3.new(-66, 5, 138))
News.update(0)
assert(News.due(), "зашёл снова и не ездил: показать")
State.data.did.ride = 1 assert(not News.due(), "уже ездил: не показывать") State.data.did.ride = nil
WS:SetAttribute("YetiEvent", WS:GetServerTimeNow() + 99) for _ = 1, 40 do assert(not News.tick(), "вышло во время события") task.wait(0.25) end WS:SetAttribute("YetiEvent", 0)
local World, now, was = mod("World"), 0, os.clock()
while not News.tick() do assert(os.clock() - was < 60, "окно не вышло") task.wait(0.1) end
for _, at in list do
	while now < at do News.step(1 / 30) World.update(1 / 30) now += 1 / 30 end
	shot("news" .. (if ru then "_ru" else "") .. (if table.find(arg, "phone") then "_phone" elseif table.find(arg, "pad") then "_pad" else "") .. string.format("_%02d", at * 10))
end
News.close()
for _ = 1, 8 do if News.open() then News.step(1 / 30) end end
assert(not News.open() and State.data.settings.n_ride == true and not News.tick(), "второй раз не выходит")
return done()
