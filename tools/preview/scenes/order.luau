-- Порядок первых минут без картинок, на настоящем коде Main: новичок держит клавишу до конца урока, персонаж гибнет в начале игры, в заезде и по дороге домой,
-- сосед выходит, сервер не отвечает, вылупление останавливает игрока. Пишет числа в журнал, ошибка роняет сцену. order:left — объезжает слева, order:fail — сервер не ответил на первый заезд, order:old — вернувшийся игрок.
WS:SetAttribute("Window", 9) -- снаружи ночь: полная луна
WS:SetAttribute("YetiEvent", os.time() + 600)
local function body()
	local m = Instance.new("Model") m.Name = "Me"
	local r = Instance.new("Part") r.Name = "HumanoidRootPart" r.Size = Vector3.new(2, 2, 1) r.Anchored = false r.Position = Vector3.new(0, 4, 120) r.Parent = m
	local h = Instance.new("Part") h.Name = "Head" h.Size = Vector3.new(1.2, 1.2, 1.2) h.Position = Vector3.new(0, 5.6, 120) h.Parent = m
	local w = Instance.new("WeldConstraint", h) w.Part0, w.Part1 = r, h
	Instance.new("Humanoid", m) m.PrimaryPart = r m.Parent = WS
	return m
end
local function reborn(gap)
	me.Character:Destroy() me.Character = nil
	if gap then gap() end
	me.Character = body() born:Fire(me.Character)
end
me.Character = body()
me.HasAppearanceLoaded = function() return true end
local guest = person("Сосед", { Plot = 2, Team = "storm_wolf:normal:3", Nests = "", NestSlots = 3, Tread = 1, Sled = "sled_start" }, nil)
env.players = { me, guest }
local veteran = string.find("--ARG", "old") ~= nil
local fresh = state(if veteran then { intro = true, runs = 5, hatched = 3 } else { intro = false, runs = 0, hatched = 0 })
answers["State.Get"] = fresh
local works = not string.find("--ARG", "fail")
answers["Run.Start"] = function() return if works then { ok = true, data = { intro = not State.data.intro, seed = if State.data.intro then 76 else 1, stats = State.data.stats, done = {} } } else { ok = false, code = "NetworkError" } end
answers["Daily.Status"] = { canClaim = true, rewardIndex = 1, nextStreak = 1 }
answers["Run.Finish"] = function() return { ok = true, data = { intro = true, coins = 100, eggs = { "egg_snow" }, distance = 0, best = false } } end
local Sim = require(Shared.Sim)
local s, crashes = nil, 0
do
	local old, go = Sim.new, Sim.step
	Sim.new = function(...) s = old(...) return s end
	Sim.step = function(...) local e = go(...) for _, x in e do if x.kind == "crash" then crashes += 1 end end return e end
end
do
--MAIN
end
local Intro, Controls, Lessons, TrackView = mod("Intro"), mod("Controls"), mod("Lessons"), mod("TrackView")
local input = { steer = 0, jump = false, nitro = false }
Controls.read = function() local i = input input = { steer = i.steer, jump = false, nitro = false } return i end
local slowest = 0
local function step(sec, live)
	for _ = 1, math.max(1, math.floor(sec * 30 + 0.5)) do
		local t = os.clock() _G.Step(1 / 30) slowest = math.max(slowest, os.clock() - t)
		if live then task.wait(1 / 30) end
	end
end
local function hum() return me.Character:FindFirstChildOfClass("Humanoid") end
local function hrp() return me.Character.HumanoidRootPart end
local function scarf() local n = 0 for _, p in WS:GetDescendants() do if p:IsA("BasePart") and math.abs(p.Size.X - 1.05) < 0.01 and math.abs(p.Size.Y - 0.14) < 0.01 then n += 1 end end return n end
if veteran then -- начало уже видел: сразу лагерь
	step(2, true)
	assert(not Intro.active and not RunView.active and not WS.Live:FindFirstChild("Den") and not hrp().Anchored and gui.Camp:FindFirstChildWhichIsA("Frame").Visible, "старому игроку показали начало")
	print("старый игрок: сразу лагерь")
	return "[]"
end
assert(Intro.active, "начало игры не пошло")
if not works then -- Сервер не ответил: лагерь, камера за игроком, трасса убрана.
	step(1) Intro.skip()
	while Intro.active do step(1 / 30) end task.wait(0.1) step(0.1)
	local left = 0 for _, f in WS.Live:GetChildren() do if string.find(f.Name, "^Chunk") or f.Name == "Den" then left += 1 end end
	assert(not RunView.active and left == 0 and WS.CurrentCamera.CameraType == Enum.CameraType.Custom and gui.Camp:FindFirstChildWhichIsA("Frame").Visible, `после отказа сервера не лагерь: {left}`)
	print("отказ сервера: лагерь на месте")
	return "[]"
end
-- 1. Гибель посреди начала: секунду персонажа нет, потом он новый. Сосед тем временем вышел.
step(5) assert(WS.Live:FindFirstChild("Plot_Сосед", true), "площадки соседа нет")
env.players = { me } reborn(function() step(1) end) step(1)
assert(hrp().Position.Y < -50, "новый персонаж виден в начале игры")
assert(not WS.Live:FindFirstChild("Plot_Сосед", true), "сосед вышел, а площадка осталась")
env.players = { me, guest } step(1) assert(Intro.active and WS.Live:FindFirstChild("Plot_Сосед", true), "второй игрок вошёл во время начала, а площадки нет")
env.players = { me } step(1)
Intro.jump(6) step(2.3) slowest = 0 step(0.5) local calm = slowest slowest = 0
if string.find("--ARG", "skip") then Intro.skip() end
while Intro.active do step(1 / 30) end
print(`кадр в конце начала {math.floor(calm * 1000)} мс, кадр стыка {math.floor(slowest * 1000)} мс, свет {math.floor(Lighting.ClockTime * 10) / 10}, небо {Lighting.Air.Decay:ToHex()}`)
assert(RunView.active and hum().Sit and hum().WalkSpeed == 0 and not hrp().Anchored, `после начала не сел в сани: заезд {RunView.active}, сидит {hum().Sit}, шаг {hum().WalkSpeed}, закреплён {hrp().Anchored}`)
-- 2. Новичок держит одну клавишу, пока висит доска, и отпускает: в обе стороны без удара.
local side = if string.find("--ARG", "left") then -1 else 1
while s.d < 480 do
	step(1 / 30)
	input.steer = if Lessons.busy() then side else 0
end
print(`урок «объезжай», сторона {side}: ударов {crashes}, x {math.floor(s.x)}`)
assert(crashes == 0 and math.abs(s.x) > 4, "послушался урока и врезался")
-- 3. Гибель в заезде: новый персонаж снова сидит.
reborn(function() step(0.3) end) step(0.1)
assert(hum().Sit and hum().WalkSpeed == 0, "возродился в заезде и не сел")
assert(hrp().Position.Z < -300, "возродился и не едет")
-- 4. Пропасть, падение, дом. Гибель по дороге домой: стоит у своей площадки, яйцо в гнезде.
local Fall = mod("IntroFall")
s.d = Fall.FROM - 3 step(1) assert(RunView.active, "погоня оборвалась у пропасти")
step(4) reborn(function() step(0.5, true) end) step(0.2)
assert(hrp().Position.Y < -50, "возродился в пропасти и виден")
for _ = 1, 900 do if not RunView.active then break end step(1 / 30) if _ % 30 == 0 then task.wait() end end
task.wait(0.4)
assert(not RunView.active and (hrp().Position - State.campSpawn().Position).Magnitude < 40, "после приезда не у своей площадки")
assert(not hrp().Anchored and hum().WalkSpeed > 0 and not hum().Sit, "после приезда не ходит")
do -- табличка над двором: свой лагерь
	local named = false
	for _, t in WS.Live:FindFirstChild("Plot_" .. me.Name, true):GetDescendants() do if t:IsA("TextLabel") and t.Text == mod("L10n").t("camp_yours") then named = true end end
	assert(named, "над двором нет таблички")
end
step(0.2) print(`шарф после приезда: {scarf()} звеньев`) assert(scarf() == 14, "шапка и шарф не остались на игроке")
State.data.intro = true
-- 5. Вылупление: персонаж стоит, заезд из него не начинается, потом отпущен.
local scene -- сцена закрывается только нажатием: тест жмёт, как игрок
do local Hatch = mod("Hatch") local begin = Hatch.begin Hatch.begin = function(r) scene = begin(r) return scene end end
local function finish() for _ = 1, 60 do if not World.indoors then break end scene:tap() task.wait(0.5) end task.wait(2.5) end -- и последние искры догорели
task.spawn(mod("Hatch").show, { s = "frost_jerboa", m = "normal", x = 0, new = true })
task.wait(0.2) assert(World.indoors and hrp().Anchored, "во время вылупления персонаж ходит")
Hud.run_() assert(not RunView.active, "заезд начался из вылупления")
finish()
assert(not World.indoors and not hrp().Anchored, "после вылупления персонаж не отпущен")
-- 6. Гибель в лагере.
reborn() task.wait(0.4) assert((hrp().Position - State.campSpawn().Position).Magnitude < 6, "возродился не у своей площадки")
-- Сосед едет по трассе и выходит: от его упряжки ничего не остаётся.
guest.Character = body() guest.Character.HumanoidRootPart.CFrame = CFrame.new(0, 6, -900) guest.attrs.Running = true
for _ = 1, 60 do local n = #WS.Live:GetDescendants() step(0.3) if #WS.Live:GetDescendants() == n then break end end -- места лагеря достраиваются в фоне
step(0.2) local alone = #WS.Live:GetDescendants()
env.players = { me, guest } step(0.5) local both = #WS.Live:GetDescendants()
env.players = { me } step(0.5) print(`деталей без соседа {alone}, с ним {both}, после выхода {#WS.Live:GetDescendants()}`)
assert(both > alone and #WS.Live:GetDescendants() <= alone, "после выхода соседа остался мусор")
-- 7. Из лагеря в заезд с неубранным итогом: лист уходит. Яйцо, открытое в затемнение, ждёт возвращения.
local function sheets() local n = 0 for _, f in gui.Over:GetDescendants() do if f:IsA("ImageLabel") and f.Active then n += 1 end end return n end
for _ = 1, 2 do Hud.result({ coins = 1, eggs = {}, distance = 500, best = false, wild = {}, lost = 0 }, s) end
assert(sheets() == 1, "листы итога копятся")
task.spawn(Hud.run_) task.wait(0.1)
task.spawn(mod("Hatch").show, { s = "frost_jerboa", m = "normal", x = 0, new = true })
for _ = 1, 60 do step(1 / 30, true) assert(not World.indoors, "вылупление началось посреди заезда") end
assert(RunView.active and sheets() == 0, "лист итога остался в новом заезде")
assert(scarf() == 0, `в новом заезде шарф не снят: {scarf()}`)
RunView.stop() task.wait(0.5) assert(World.indoors, "яйцо из очереди не показано после заезда")
finish()
print("порядок верный")
return "[]"
