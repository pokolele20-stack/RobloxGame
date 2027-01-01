-- Карточки нового и окно «Как играть»: guide, guide:ru, guide:phone. Шесть шагов новичка снимает novice.luau.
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
