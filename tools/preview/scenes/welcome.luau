-- Подарок первым новичкам: доска награды. Слова в запросе: phone, ru.
local arg = "--ARG"
local L = mod("L10n")
local tail = (if string.find(arg, "phone") then "_phone" else "") .. (if string.find(arg, "ru") then "_ru" else "")
if string.find(arg, "phone") then env.view = Vector2.new(844, 390) end
if string.find(arg, "ru") then L.ru = true end
Hud.init() Windows.init() Camp.build()
local pets, t = team({ "frost_jerboa:normal:1", "snow_markhor:normal:1" })
State.set(state({ speed = 120, rate = 3, coins = 100, pets = pets, team = t, best = 0, tread = 1 }))
root.CFrame = State.campSpawn()
for _ = 1, 20 do frame(1 / 30, true) end
WS.CurrentCamera.CFrame = CFrame.lookAt(root.Position + Vector3.new(6, 4, 14), root.Position + Vector3.new(0, 2, 0))
Hud.prize(L.t("early_title"), "egg_space", L.t("early_gift")) shot("welcome" .. tail)
return done()
