-- Все пути кнопки «Позвать Бо» на настоящих Hud и RunView, вместо сервера подделка Net. Печатает «ok» или «FAIL» по каждому.
-- cat tools/preview/head.luau tools/test/call.luau > out/call.luau; RBX_VERSION=$(cat out/draft) bash tools/roblox/run_luau.sh out/call.luau
local Sim, Zones = require(Shared.Sim), require(Shared.Zones)
local Controls, Rescue, Products = mod("Controls"), mod("Rescue"), require(Shared.Products)
local log, s = {}, nil
local function check(name, ok, info) table.insert(log, (if ok then "ok   " else "FAIL ") .. name .. (if info ~= nil then "  " .. tostring(info) else "")) end
local old = Sim.new
Sim.new = function(...) s = old(...) return s end
-- Кнопки по надписи, сообщения и заголовки по порядку.
local press, said, results = {}, {}, 0
local button = Ui.button
Ui.button = function(parent, text, a, b, c, click, o) press[text] = click return button(parent, text, a, b, c, click, o) end
Hud.init() Windows.init() Camp.build()
Hud.toast = function(text) table.insert(said, text) end
Hud.result = function() results += 1 end
local sent = {}
for _, n in { "Run.FreeRevive", "Shop.PromptProduct", "Run.Finish" } do answers[n] = function(...) table.insert(sent, n) return { ok = true, data = {} } end end
Controls.read = function() return { steer = 0, jump = false, nitro = false } end
mod("Env").test = false
-- Кадры идут сами, как в игре.
local played = 0 -- время сцены: рывки облака в него не входят
task.spawn(function() while true do local dt = math.min(task.wait(), 0.1) played += dt frame(dt, false) end end)
local function open() return gui.Over:FindFirstChildWhichIsA("ImageButton", true) ~= nil end
local function till(sec, f) local t = os.clock() while os.clock() - t < sec do if f() then return os.clock() - t end task.wait() end return nil end
local function start(o)
	RunView.stop() table.clear(sent) table.clear(said) table.clear(press) results = 0
	State.set(state({ speed = 4000, runs = 9, freeRevive = o.free or false, calls = o.calls or 0 }))
	RunView.begin(false, 5, State.data.stats) -- без последнего открытого мира ворота открыты все
	task.wait(2.6)
	s.d = o.d or 500
end
local function catch()
	for _ = 1, 200 do if s.caught then break end s.ghost, s.held, s.lead, s.slow, s.boost, s.nitro = 0, 0, 0.0001, 0.8, 0, 0 task.wait() end
	return till(4, open)
end
local LL = mod("L10n") local call, quit = LL.t("call"), LL.t("give_up")
local function sentOnly(n) return table.concat(sent, ",") == n end

-- 1. Бесплатный зов: окно закрывается, сцена 6,6 с, управление и правила после толчка.
start({ free = true }) check("окно открылось", catch() ~= nil)
answers["Run.FreeRevive"] = function() table.insert(sent, "Run.FreeRevive") task.delay(0.15, RunView.revive) return { ok = true } end
press[call]()
check("бесплатно: Бо позван", till(1, function() return not open() end) ~= nil and sentOnly("Run.FreeRevive"), table.concat(sent, ","))
local ride = gui.Ride:FindFirstChildWhichIsA("Frame")
check("приборы спрятаны", not ride.Visible)
local d0, t0 = s.d, os.clock()
-- Камера вокруг толчка: насколько сдвинулась за кадр относительно саней.
local Path = mod("Path")
local worst, before, turned = 0, nil, 0
local skid = Sim.skid(s)
local from = played
till(9, function() before = WS.CurrentCamera.CFrame return s.revives == 1 end)
check("толчок через 6,6 с", math.abs(played - from - 6.6) < 0.12, played - from)
check("сани там же, где стояли", math.abs(s.d - d0 - skid) < 12, s.d - d0 - skid)
check("скорость рывковая, 3 с неуязвимы, держат 10 с", s.v > s.stats.cruise * 1.45 and s.ghost > 2.8 and s.held > 9.8 and s.nitro > 2.8, string.format("%.0f при крейсере %.0f", s.v, s.stats.cruise))
check("приборы вернулись", ride.Visible)
local rel = Path.frame(d0 + skid):ToObjectSpace(before)
till(0.7, function()
	local now = Path.frame(s.d):ToObjectSpace(WS.CurrentCamera.CFrame)
	worst = math.max(worst, (now.Position - rel.Position).Magnitude) rel = now
	return false
end)
check("камера без скачка", worst < 14, string.format("самый большой шаг за кадр %.1f studs", worst))
local settled = WS.CurrentCamera.CFrame
check("камера за санями", (Path.frame(s.d):ToObjectSpace(settled)).Position.Z > 20)
-- 2. Второе спасение в том же заезде: бесплатный потрачен, покупка, сцену можно пропустить.
State.data.freeRevive = false
answers["Shop.PromptProduct"] = function() table.insert(sent, "Shop.PromptProduct") return { ok = true } end
check("второе окно", catch() ~= nil) table.clear(sent)
press[call]() task.wait(0.3)
check("покупка открыта, окно ждёт", open() and sentOnly("Shop.PromptProduct"), table.concat(sent, ","))
task.wait(7) check("пока открыта покупка, время не идёт", open())
Hud.promptDone(true) task.wait(0.2) RunView.revive()
local again = till(9, function() return s.revives == 2 end)
check("второе спасение", again ~= nil, again)
-- 3. Граница мира сразу после спасения.
s.d = Zones.list[2].start - 40
check("новый мир", till(2, function() return s.zone == 2 end) ~= nil)
-- Новый хранитель выходит, когда сани отъедут от ворот.
local out = till(4, function() return mod("Guard").rig.id == Zones.list[2].guard end)
check("и в новом мире хранителя держат 10 с от толчка", s.held > 0 and s.held < 9.9 and out ~= nil, `{s.held} {out}`)
-- 4. Персонаж погиб и родился заново во время сцены.
check("третье окно", catch() ~= nil)
RunView.revive() task.wait(1)
char.Humanoid:Destroy() local fresh = Instance.new("Humanoid") fresh.Parent = char task.wait(0.3)
check("новый персонаж посажен", fresh.WalkSpeed == 0 and (root.Position - Path.frame(s.d + Sim.skid(s), s.x).Position).Magnitude < 12, (root.Position - Path.frame(s.d, s.x).Position).Magnitude)
till(9, function() return s.revives == 3 end)
-- 5. Бесплатный потрачен на другом устройстве: кнопка меняет цену и работает.
start({ free = true }) catch()
answers["Run.FreeRevive"] = function() table.insert(sent, "Run.FreeRevive") return { ok = false, code = "Unavailable" } end
press[call]() task.wait(0.3)
check("бесплатного нет: сказали словами, окно живо", open() and said[1] == LL.t("free_gone"), said[1])
press[call]() task.wait(0.3)
check("второе нажатие открывает покупку", sent[#sent] == "Shop.PromptProduct")
Hud.promptDone(false) task.wait(0.2)
check("покупку закрыли: окно снова ждёт", open() and results == 0)
local left = till(8, function() return not open() end)
check("время вышло: в лагерь", left ~= nil and left > 3.5 and left < 6.5 and till(2, function() return results == 1 end) ~= nil, left)
-- 6. Отказ сервера.
start({}) catch()
answers["Shop.PromptProduct"] = function() table.insert(sent, "Shop.PromptProduct") return { ok = false, code = "Late" } end
press[call]() task.wait(0.3) check("отказ: слова и живое окно", open() and said[1] == LL.t("too_late"), said[1])
press[quit]() check("сдался: в лагерь", till(2, function() return results == 1 end) ~= nil)
-- 7. Сервер молчит.
start({ calls = 1 }) catch()
answers["Run.FreeRevive"] = function() table.insert(sent, "Run.FreeRevive") task.wait(1e4) end
press[call]() task.wait(0.3) press[call]() task.wait(0.3)
check("второе нажатие не шлёт запрос ещё раз", #sent == 1)
check("ответа нет: через 8 с окно оживает", till(10, function() return said[1] == LL.t("no_link") end) ~= nil and open(), said[1])
press[quit]() check("и можно уйти", till(2, function() return results == 1 end) ~= nil)
-- 8. Сдался, пока ответ был в пути: сцена поверх лагеря не начинается.
start({ free = true }) catch()
answers["Run.FreeRevive"] = function() task.wait(0.6) return { ok = true } end
press[call]() task.wait(0.1) press[quit]() task.wait(0.1) RunView.revive()
check("поздний зов не трогает закрытый заезд", till(2, function() return results == 1 end) ~= nil and s.revives == 0)
RunView.revive(true) check("оплаченный зов остался: сказали", said[#said] == LL.t("call_kept"), said[#said])
-- 9. Оплачено, а Бо так и не пришёл.
start({}) catch()
answers["Shop.PromptProduct"] = function() return { ok = true } end
press[call]() task.wait(0.2) Hud.promptDone(true)
local lost = till(24, function() return results == 1 end)
check("ответ потерялся: через 20 с в лагерь", lost and lost > 18, lost)
-- 10. Платный зов на настоящем событии Roblox (если облако разрешает его подать).
local fired = pcall(function() game:GetService("MarketplaceService"):SignalPromptProductPurchaseFinished(1, Products.products.Revive.id, false) end)
table.insert(log, "событие покупки подать " .. (if fired then "удалось" else "нельзя, проверено вызовом Hud.promptDone"))
RunView.stop()
return table.concat(log, "\n")
