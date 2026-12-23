-- Ответы игры поверх окон, итога и заезда: сообщение, доска награды и обе сразу. Слова в запросе: phone — 844×390, ru — по-русски.
local arg = "--ARG"
local L = mod("L10n")
local tail = (if string.find(arg, "phone") then "_phone" else "") .. (if string.find(arg, "ru") then "_ru" else "")
if string.find(arg, "phone") then env.view = Vector2.new(844, 390) end
if string.find(arg, "ru") then L.ru = true end
Hud.init() Windows.init() Camp.build()
local pets, t = team({ "snow_markhor:normal:200", "frost_jerboa:gold:60", "leaf_pangolin:normal:20" })
State.set(state({ speed = 8.4e3, rate = 52, coins = 310, pets = pets, team = t, best = 1230, tread = 2, quests = { { id = "runs5", goal = 5, have = 5, claimed = false } } }))
root.CFrame = State.campSpawn()
for _ = 1, 20 do frame(1 / 30, true) end
WS.CurrentCamera.CFrame = CFrame.lookAt(Vector3.new(-8, 14, 150), Vector3.new(-66, 5, 122))
local pops = gui.Pops:FindFirstChildOfClass("Frame")
local function clear() for _, o in pops:GetDescendants() do if o:IsA("ImageLabel") and o.Parent and o:FindFirstChildOfClass("TextLabel") then o:Destroy() end end end
Windows.open("garage") Hud.fail("Sled.Buy", "NotEnough") shot("an_buy" .. tail) clear()
Windows.open("settings") Hud.fail("Codes.Redeem", "Locked") shot("an_code" .. tail) clear()
Windows.open("quests") Hud.prize(L.t("step_done"), "treat", L.item("treat") .. " ×5") shot("an_prize" .. tail)
Hud.toast(L.t("not_enough")) shot("an_both" .. tail) clear()
Windows.close()
Hud.toast(L.t("track_new", if L.ru then "Метель" else "Blizzard", if L.ru then "тренировка вдвое быстрее" else "training pays double")) shot("an_camp" .. tail) clear()
Hud.result({ coins = 1240, eggs = { "egg_snow" }, distance = 1500, best = true, wild = {}, lost = 0 }, { d = 1500 })
Hud.prize(L.t("late_revive"), "potion_luck", L.item("potion_luck")) shot("an_result" .. tail) clear()
Hud.closeResult()
RunView.begin(false, 977, State.data.stats)
for _ = 1, 120 do frame(1 / 30) end
Hud.prize(L.t("step_done"), "coins", "+500") shot("an_ride" .. tail) clear()
Hud.zone(2) Hud.pop(L.t("wild_near"), true) shot("an_zone" .. tail)
return done()
