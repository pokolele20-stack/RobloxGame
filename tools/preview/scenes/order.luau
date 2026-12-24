-- Порядок первых минут без картинок, на настоящем коде Main: новичок держит клавишу до конца урока, персонаж гибнет в фильме, в заезде и на итоге,
-- сосед выходит, сервер не отвечает, вылупление останавливает игрока. Пишет числа в журнал, ошибка роняет сцену. order:left — объезжает слева.
WS:SetAttribute("Window", 9) -- снаружи ночь: полная луна
WS:SetAttribute("YetiEvent", os.time() + 600)
local function body()
	local m = Instance.new("Model") m.Name = "Me"
	local r = Instance.new("Part") r.Name = "HumanoidRootPart" r.Size = Vector3.new(2, 2, 1) r.Anchored = false r.Position = Vector3.new(0, 4, 120) r.Parent = m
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
local fresh = state({ intro = false, runs = 0, hatched = 0 })
answers["State.Get"] = fresh
local works = true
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
local BEGIN
do
	local film = mod("Film") local play = film.play
	film.play = function(ask, go) BEGIN = go play(ask, go) end
end
do
--MAIN
end
local Film, Controls, Lessons, TrackView = mod("Film"), mod("Controls"), mod("Lessons"), mod("TrackView")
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
-- 1. Гибель посреди фильма: секунду персонажа нет, потом он новый. Сосед тем временем вышел.
assert(Film.active, "фильм не начался")
print("свет в фильме", Lighting.ClockTime)
step(5) assert(WS.Live:FindFirstChild("Plot_Сосед", true), "площадки соседа нет")
env.players = { me } reborn(function() step(1) end) step(1)
assert(hrp().Position.Y < -50, "новый персонаж виден в фильме")
assert(not WS.Live:FindFirstChild("Plot_Сосед", true), "сосед вышел, а площадка осталась")
step(6.2) slowest = 0 step(0.5) local calm = slowest slowest = 0
while Film.active do step(1 / 30) end
print(`кадр в конце фильма {math.floor(calm * 1000)} мс, кадр стыка {math.floor(slowest * 1000)} мс, свет {math.floor(Lighting.ClockTime * 10) / 10}, небо {Lighting.Air.Decay:ToHex()}`)
assert(RunView.active and hum().Sit and hum().WalkSpeed == 0 and not hrp().Anchored, "после фильма не сел в сани")
-- 2. Новичок держит одну клавишу, пока висит доска, и отпускает: в обе стороны без удара.
local side = if string.find("--ARG", "left") then -1 else 1
while s.d < 420 do
	step(1 / 30)
	input.steer = if Lessons.busy() then side else 0
end
print(`урок «объезжай», сторона {side}: ударов {crashes}, x {math.floor(s.x)}`)
assert(crashes == 0, "послушался урока и врезался")
-- 3. Гибель в заезде: новый персонаж снова сидит.
reborn(function() step(0.3) end) step(0.1)
assert(hum().Sit and hum().WalkSpeed == 0, "возродился в заезде и не сел")
assert(hrp().Position.Z < -300, "возродился и не едет")
-- 4. Победа: хранитель отстаёт, а не прижимает сани. Гибель на итоге: стоит у своей площадки.
local Guard = mod("Guard")
s.d = 1940 while not s.done do step(1 / 30) end
local back = Guard.lead step(0.4)
assert(RunView.active and Guard.lead > back and not Guard.rig.anim.pin, "победа в первой погоне выглядит поимкой")
reborn(function() step(0.5, true) for _ = 1, 60 do if not RunView.active then break end step(1 / 30, true) end end)
task.wait(0.4)
assert(not RunView.active and (hrp().Position - State.campSpawn().Position).Magnitude < 6, "после гибели на итоге не у своей площадки")
State.data.intro = true
-- 5. Вылупление: персонаж стоит, заезд из него не начинается, потом отпущен.
Hud.closeResult()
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
RunView.stop() task.wait(0.5) assert(World.indoors, "яйцо из очереди не показано после заезда")
finish()
-- 8. Сервер не ответил после фильма: лагерь, камера за игроком, трасса убрана.
works = false State.data.intro = false
Film.play(function() return answers["Run.Start"]() end, BEGIN) Film.skip()
while Film.active do step(1 / 30) end step(0.1)
local left = 0 for _, f in WS.Live:GetChildren() do if string.find(f.Name, "^Chunk") or f.Name == "Film" then left += 1 end end
assert(not RunView.active and left == 0 and WS.CurrentCamera.CameraType == Enum.CameraType.Custom and gui.Camp:FindFirstChildWhichIsA("Frame").Visible, `после отказа сервера не лагерь: {left}`)
print("порядок верный")
return "[]"
