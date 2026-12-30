-- Обучение: guide, guide:ru, guide:phone. Каждый шаг в лагере, карточки нового и окно «Как играть».
local arg = string.split("--ARG", ":")
local ru, small = table.find(arg, "ru") ~= nil, table.find(arg, "phone") ~= nil
mod("L10n").ru = ru
if small then env.view = Vector2.new(844, 390) end
State.set(state({ best = 0 }))
Hud.init() Windows.init() Camp.build()
local Guide = mod("Guide")
Guide.init()
WS:SetAttribute("YetiEvent", 0) WS:SetAttribute("YetiPeriod", 1200)
local tail = (if ru then "_ru" else "") .. (if small then "_phone" else "")
local pets, t = team({ "frost_jerboa:normal:10", "snow_markhor:normal" })
local settings = {}
local function at(name, o, from, to)
	local s = { speed = 900, rate = 3, coins = 320, pets = pets, team = t, slots = 3, hatched = 1, runs = 1, best = 0, settings = settings, journey = { Step = 1, Have = 0 }, nests = { { egg = "egg_snow", at = os.time() - 5 }, { egg = "egg_snow", at = os.time() + 90 } } }
	for k, v in o do s[k] = v end
	State.set(state(s))
	for _ = 1, 20 do frame(1 / 30, true) end
	WS.CurrentCamera.CFrame = CFrame.lookAt(from or Vector3.new(0, 16, 178), to or Vector3.new(-66, 5, 138))
	shot("guide_" .. name .. tail)
end
root.CFrame = State.campSpawn()
at("1nest", { hatched = 0 })
at("3drill", {})
for _, pet in pets do pet.t = 9 end
at("4team", {})
settings.g_team = true
at("5ride", {}, Vector3.new(0, 12, 60), Vector3.new(0, 12, -40))
settings.g_sled = true settings.g_trail = nil
at("7trail", { runs = 2 })
settings.g_done = nil
State.set(state({ best = 0, settings = {}, runs = 1, hatched = 1, pets = pets, team = t }))
Guide.ask()
for _ = 1, 3 do frame(1 / 30, true) end
shot("guide_ask" .. tail, "gui")
Windows.close()
settings.g_done = true
State.set(state({ best = 3400, settings = settings, runs = 9, hatched = 9, pets = pets, team = t }))
Windows.open("guide")
for _ = 1, 3 do frame(1 / 30, true) end
shot("guide_how" .. tail, "gui")
Windows.close()
for _, id in { "g_fuse", "g_rebirth", "g_world", "g_start", "g_trade" } do
	Guide.news(id)
	shot("guide_" .. id .. tail, "gui")
end
return done()
