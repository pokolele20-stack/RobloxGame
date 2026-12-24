-- Перерождение целиком. Слова через запятую: phone — телефон 844×390, ru — по-русски, slot — место в команде, skip — нажали «Пропустить», old — тело R6, solo — без зверей, world4 — мир, team2 — другая команда, 1.2 — только эти секунды.
-- reborn:flow — нажатие «Начать заново» в окне (flow,phone: на телефоне), сцена через Reborn.show: после неё камера, свет и интерфейс как были, в том числе при ошибке внутри и если персонаж умер.
-- Раскадровка с частицами и вспышками, 30 кадров в секунду: shoot.sh reborn:strip,... → out/preview/reborn_strip_....jpg
local Fx = mod("Fx")
local arg = "--ARG"
local strip = string.find(arg, "strip") ~= nil
if not strip then
	local look = Instance.new("HumanoidDescription")
	for part, hex in { Head = "F5CD30", LeftArm = "F5CD30", RightArm = "F5CD30", Torso = "1D74D8", LeftLeg = "8FC63D", RightLeg = "8FC63D" } do look[part .. "Color"] = Color3.fromHex(hex) end
	local real = game:GetService("Players"):CreateHumanoidModelFromDescription(look, if string.find(arg, "old") then Enum.HumanoidRigType.R6 else Enum.HumanoidRigType.R15)
	char.Parent = nil
	real.Parent = WS
	real.HumanoidRootPart.Anchored = true
	me.Character = real
end
if string.find(arg, "ru") then mod("L10n").ru = true end
if string.find(arg, "phone") then env.view = Vector2.new(844, 390) end
if not strip then Hud.init() Windows.init() end
-- Мелкий, самый крупный, летающий, хищник и двуногий.
local TEAMS = {
	{ "frost_jerboa:normal:100", "void_tarasque:normal:4000", "moon_moth:normal:500", "storm_wolf:gold:900", "leaf_pangolin:normal:50" },
	{ "inferno_dragon:normal:9000", "yeti_king:normal:9000", "phoenix:normal:9000", "frost_mammoth:normal:9000", "toxic_hydra:normal:9000" },
	{ "ember_tarsier:normal:0" },
}
local pets, t = team(if string.find(arg, "solo") then {} else TEAMS[tonumber(string.match(arg, "team(%d)")) or 1])
State.set(state({ speed = 40000, pets = pets, team = t, runs = 20, best = Zones.list[tonumber(string.match(arg, "world(%d)")) or 2].start + 10, settings = { g_done = true } }))
local Reborn, Hatch = mod("Reborn"), mod("Hatch")
local lot = { was = 1, will = 1.3, slot = string.find(arg, "slot") ~= nil }
if string.find(arg, "flow") then
	local cam, light = WS.CurrentCamera, game:GetService("Lighting")
	-- «Начать заново» в настоящем окне: сцену начинает её же обработчик.
	local button, go = Ui.button, nil
	Ui.button = function(...) if select(2, ...) == mod("L10n").t("rebirth_do") then go = select(6, ...) end return button(...) end
	answers.Rebirth = {}
	local shown
	local play = Reborn.show
	Reborn.show = function(o) shown = o play(o) end
	local function click()
		me.attrs.Speed = 40000
		Windows.open("rebirth") task.wait(0.3)
		shot(if string.find(arg, "phone") then "reborn_window_phone" else "reborn_window") -- само окно, откуда нажимают
		go()
		assert(shown.was == 1 and shown.will > 1, "множители не те")
		assert(shown.slot == (Balance.teamSlots(1, false) > Balance.teamSlots(0, false)), "место в команде не то")
	end
	local function check(name, act, start)
		for _, g in gui:GetChildren() do if g:IsA("ScreenGui") then g.Enabled = g.Name ~= "Pops" end end
		cam.CameraType, cam.FieldOfView, cam.CFrame = Enum.CameraType.Custom, 70, CFrame.new(1, 2, 3)
		World.indoors = false World.update(1 / 30)
		local before = { light.ClockTime, light.Brightness, light.Ambient, light.Air.Density }
		local over, t = false, os.clock()
		task.spawn(function() (start or function() Reborn.show(lot) end)() over = true end)
		task.wait(if start then 2 else 1) World.update(1 / 30)
		act()
		while not over and os.clock() - t < 30 do task.wait(0.1) Rig.flush() Hatch.tap() end
		World.update(1 / 30)
		assert(over and not World.indoors, name .. ": сцена не кончилась")
		assert(cam.CameraType == Enum.CameraType.Custom and cam.FieldOfView == 70 and cam.CFrame == CFrame.new(1, 2, 3), name .. ": камера не вернулась")
		assert(gui.Camp.Enabled and gui.Over.Enabled and not gui.Pops.Enabled, name .. ": интерфейс не вернулся")
		assert(light.ClockTime == before[1] and light.Brightness == before[2] and light.Ambient == before[3] and light.Air.Density == before[4], name .. ": свет не вернулся")
		assert(not Rig.root:FindFirstChild("Hatch") and not Rig.root:FindFirstChild("Double") and #gui.Hatch:GetDescendants() < 4, name .. ": сцена не убрана")
		if me.Character then assert(me.Character.HumanoidRootPart.Anchored, name .. ": персонаж не вернулся") end
		print(name, "верно", math.floor((os.clock() - t) * 10) / 10, "с")
	end
	check("целиком", function()
		assert(World.indoors and light.Air.Density == 0 and not gui.Camp.Enabled and cam.CameraType == Enum.CameraType.Scriptable, "сцена не началась")
	end, click)
	local real = me.Character
	check("персонаж умер", function() real.Parent = nil me.Character = nil end)
	check("персонажа нет с начала", function() end)
	real.Parent = WS me.Character = real
	local good = Hatch.Show.drift
	check("ошибка внутри", function() Hatch.Show.drift = function() error("проверка") end end)
	check("ошибка при постройке", function() end)
	Hatch.Show.drift = good
	shot("reborn_flow", "gui") return done()
end
World.indoors = true
for _, g in gui:GetChildren() do if g:IsA("ScreenGui") then g.Enabled = false end end
-- Детали мира (HatchWorld) в счёт своих не входят.
local HW = mod("HatchWorld")
local function parts(f) local n = 0 for _, p in f:GetDescendants() do if p:IsA("BasePart") then n += 1 end end return n end
local make, world, peak = HW.new, 0, 0
HW.new = function(e, id, f) local n = parts(f) local w = make(e, id, f) world = parts(f) - n return w end
local e = Reborn.begin(lot)
HW.new = make
local function step(dt)
	if strip then tapeClock += dt FxRec.update(dt) else Fx.update(dt) end
	e:step(dt) mod("Aura").update(dt) World.update(dt) Rig.flush()
	if string.find(arg, "skip") and e.t > 1 then e:hurry() end
	peak = math.max(peak, parts(e.folder) - world)
end
if strip then
	cut("go")
	for i = 1, 9 * FPS do step(1 / FPS) snap() if i % 30 == 0 then task.wait() end end
	print("пик своих деталей, без мира", peak, "мира", world)
	return tapeOut()
end
local times = {}
for n in string.gmatch(string.gsub(arg, "%a+%d*", ""), "[%d%.]+") do table.insert(times, tonumber(n)) end
if #times == 0 then times = { 0.05, 0.86, 1.5, 2.4, 3.2, 3.45, 3.75, 4.25, 4.9, 5.6, 6.3, 8.6 } end
local tail = string.gsub(arg, "[%d%.,]+", "")
for _, want in times do
	while e.t < want - 1e-4 do step(1 / 30) end
	shot(string.format("reborn%s_%03d", if tail == "" then "" else "_" .. tail, want * 100))
end
print("пик своих деталей, без мира", peak, "мира", world)
return done()
