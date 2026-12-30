-- Окно «Вдвоём» после заезда: duo, duo:ru, duo:phone, duo:<секунда от выхода>, duo:film:<0..2> по 50 кадров. Сцены раскадровкой: duofilm.
local arg = string.split("--ARG", ":")
local ru, small = table.find(arg, "ru") ~= nil, table.find(arg, "phone") ~= nil
mod("L10n").ru = ru
if small then env.view = Vector2.new(844, 390) elseif table.find(arg, "pad") then env.view = Vector2.new(1024, 768) end
local at = 0.3 for _, a in arg do at = tonumber(a) or at end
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
if table.find(arg, "film") then local from = math.floor(at) * 50 Duo.step(from / 15) for i = from, from + 49 do if i > from then Duo.step(1 / 15) end shot(string.format("duofilm_%03d", i), "gui") end return done() end -- всё окно в движении
Duo.step(at)
shot("duo" .. (if ru then "_ru" else "") .. (if small then "_phone" else "") .. string.format("_%02d", at * 10))
Duo.close()
assert(not Hud.duo(), "второй раз не выходит")
return done()
