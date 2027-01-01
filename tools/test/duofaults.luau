-- Как ломают окно «С другом веселее»: поворот телефона, смерть посреди момента, медленный телефон, частые нажатия, друг вышел, второй показ. Запуск: duofaults.sh
local log, fails = {}, 0
local function check(name, cond, extra)
	if not cond then fails += 1 end
	table.insert(log, (cond and "ok   " or "FAIL ") .. name .. (extra ~= nil and (" | " .. tostring(extra)) or ""))
end
Hud.init() Windows.init() Camp.build()
local Duo, World, Film = mod("Duo"), mod("World"), mod("DuoFilm")
Duo.init()
Hud.invite = function() end
local cam = WS.CurrentCamera
local gui = env.gui:FindFirstChild("Duo")
local function at(name) return gui:FindFirstChild(name, true) end
local function run(sec, hz) for _ = 1, math.floor(sec * hz + 0.5) do Duo.step(1 / hz) end task.wait() end
local function current() for i = 1, 5 do local m = at("Moment" .. i) if m and m.Rail.Visible then return i end end return 0 end
local function scenes() local n = 0 for _, x in WS:GetChildren() do if x.Name == "DuoFilm" then n += 1 end end return n end
local function inside() -- все кнопки целиком в экране и не друг на друге; в точках окна
	local frame = at("Duo").Parent
	local W, H = env.view.X * frame.Size.X.Scale, env.view.Y * frame.Size.Y.Scale
	local edge, bad = 0, {}
	for _, name in { "Moment1", "Moment2", "Moment3", "Moment4", "Moment5", "Call" } do
		local b = at(name)
		local left, top = b.Position.X.Offset - b.Size.X.Offset / 2, b.Position.Y.Offset - b.Size.Y.Offset / 2
		if left < edge or top < 0 or left + b.Size.X.Offset > W or top + b.Size.Y.Offset > H then table.insert(bad, string.format("%s слева %.0f, было занято до %.0f, экран %.0f", name, left, edge, W)) end
		edge = left + b.Size.X.Offset
	end
	return #bad == 0, table.concat(bad, "; ")
end

-- 1. Окно открылось, в мире стоит только тот момент, что на экране.
Duo.show(nil)
run(1.2, 60)
check("идёт первый момент", current() == 1 and scenes() == 1, scenes())
check("крестика ещё нет", not at("Close").Visible)
-- 2. Экран другого размера посреди момента (игра только лёжа, но окно тянут, а на раскладном телефоне открывают): кнопки в экране, момент продолжается.
local was = env.view
for _, size in { Vector2.new(667, 375), Vector2.new(844, 390), Vector2.new(1024, 768), was } do
	env.view = size
	mod("Ui").fit()
	run(0.1, 60)
	local ok, why = inside()
	check("экран " .. tostring(size) .. ": кнопки на месте", ok, why)
	check("экран " .. tostring(size) .. ": момент тот же", current() == 1)
end
-- 3. Персонаж погиб и появился: Roblox вернул камеру ему, следующий же кадр она снова у момента.
cam.CameraType, cam.CFrame = Enum.CameraType.Custom, CFrame.new(0, 10, 0)
run(1 / 60, 60)
check("появился заново: камера у момента", cam.CameraType == Enum.CameraType.Scriptable and cam.CFrame.X > 10000)
-- 4. Все картинки подряд быстрее, чем открывается экран.
run(5, 60)
check("крестик после первого момента", at("Close").Visible)
for i = 1, 20 do Duo.pick(i % 5 + 1) run(1 / 30, 30) end
run(0.6, 30)
check("частые нажатия: один момент, экран открыт", current() > 0 and scenes() == 1 and at("Veil").BackgroundTransparency > 0.99, current() .. " " .. at("Veil").BackgroundTransparency)
-- 5. По кругу два раза: моменты идут по порядку.
local order, last = {}, 0
for _ = 1, 50 * 10 do
	Duo.step(1 / 10) -- и это 10 кадров в секунду
	if current() ~= last then last = current() table.insert(order, last) end
	if #order % 3 == 0 then task.wait() end
end
local fine = #order >= 9
for i = 2, #order do if order[i] ~= order[i - 1] % 5 + 1 then fine = false end end
check("10 кадров в секунду: моменты по порядку", fine, table.concat(order, " "))
-- 6. Друг вышел, пока окно открыто: кнопка зовёт нового, а не пустоту.
local asked = 0
Hud.invite = function() asked += 1 end
Duo.ask()
run(0.5, 60)
check("друга уже нет: зовём нового, окно закрылось", asked == 1 and not at("Duo"))
check("после окна всё убрано", scenes() == 0 and not mod("Env").stage and World.stage == nil and cam.CameraType == Enum.CameraType.Custom and cam.FieldOfView == 70)
-- 7. Второй показ.
Duo.show(nil, true)
run(0.8, 60)
check("второй показ: идёт, закрыть можно сразу", current() == 1 and at("Close").Visible and scenes() == 1)
Duo.close()
check("второй показ закрыт", not at("Duo") and scenes() == 0)
-- 8. Ход не зависит от частоты кадров, и нигде нет рывка: скачок скорости камеры и каждой детали за кадр при 60 к/с.
for _, name in Film.NAMES do
	task.wait()
	local film = Film.new(name, WS, CFrame.new(20000, 0, 20000))
	film:show(true)
	local a, b = film:step(1.37) for _ = 1, 3 do film:step(0.2) end local c = film:step(1.37)
	check(name .. ": кадр зависит только от времени", (a.Position - c.Position).Magnitude < 1e-3)
	local p, v, worst, when = nil, nil, 0, 0
	for i = 0, math.floor(film.long * 60) do
		local eye = film:step(i / 60)
		local look = eye.Position + eye.LookVector * 20
		if p then local now = (look - p) * 60 if v then local d = (now - v).Magnitude if d > worst then worst, when = d, i end end v = now end
		p = look
	end
	check(name .. ": камера без рывка", worst < 6, string.format("%.1f studs/с на кадре %d", worst, when))
	film:destroy()
end
print(table.concat(log, "\n") .. "\nошибок " .. fails .. " из " .. #log)
return "x"
