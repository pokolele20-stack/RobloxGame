-- Путь новичка на настоящем коде Main: path:1 — начало игры и первые секунды погони, path:2 — уроки до пропасти, path:3 — падение йети, приезд, лагерь, гнездо, вылупление, дорожка, path:4 — второй заезд и поимка.
-- Слова в запросе: phone — телефон 844×390, tablet — планшет 1024×768, ru — по-русски, night — полная луна снаружи.
local arg = "--ARG"
local part = tonumber(string.match(arg, "%d")) or 1
local tail = if string.find(arg, "phone") then "_phone" elseif string.find(arg, "tablet") then "_tablet" else ""
env.view = if tail == "_phone" then Vector2.new(844, 390) elseif tail == "_tablet" then Vector2.new(1024, 768) else env.view
WS:SetAttribute("Window", if string.find(arg, "night") then 9 else 8)
-- Живой персонаж: сидит, стоит, бежит. На сервере анимаций нет, поэтому шарниры ставятся здесь.
local look = Instance.new("HumanoidDescription")
look.HeadColor, look.LeftArmColor, look.RightArmColor = Color3.fromHex("FFD8A8"), Color3.fromHex("FFD8A8"), Color3.fromHex("FFD8A8")
look.TorsoColor, look.LeftLegColor, look.RightLegColor = Color3.fromHex("E8542F"), Color3.fromHex("2B2B4A"), Color3.fromHex("2B2B4A")
local real = game:GetService("Players"):CreateHumanoidModelFromDescription(look, Enum.HumanoidRigType.R15)
char.Parent = nil
real.Parent = WS
local hrp = real.HumanoidRootPart
hrp.Anchored = true
me.Character = real
me.HasAppearanceLoaded = function() return true end
local joints = {}
for _, m in real:GetDescendants() do if m:IsA("Motor6D") then joints[m.Name] = { m, m.C0 } end end
local function bend(name, x) local j = joints[name] if j then local at = CFrame.new(j[2].Position) j[1].C0 = at * CFrame.Angles(x, 0, 0) * at:Inverse() * j[2] end end
local function pose(how)
	local leg = ({ sit = { 1.5, 1.5, -1.5, -1.5, 0.9, 0.9 }, stand = { 0, 0, 0, 0, 0.1, 0.1 }, run = { 0.8, -0.6, -0.5, -1.1, -0.8, 0.9 } })[how]
	for i, name in { "LeftHip", "RightHip", "LeftKnee", "RightKnee", "LeftShoulder", "RightShoulder" } do bend(name, leg[i]) end
end
local HIP = real.Humanoid.HipHeight + hrp.Size.Y / 2
local plain = shot
local n = 0
local function snapshot(name, what)
	n += 1
	if what == "gui" then signs:ClearAllChildren() else drawSigns() end
	local half = string.match(arg, "half(%d)") -- ответ облака не больше 4 МБ: half1, half2, half3 по шесть кадров
	if half and math.ceil(n / 6) ~= tonumber(half) then return end
	plain(`p{part}{tail}_{string.format("%02d", n)}_{name}`, what)
end
local Sim = require(Shared.Sim)
local s
do local old = Sim.new Sim.new = function(...) s = old(...) return s end end
local settings = {}
if string.find(arg, "ru") then settings.ru = true end
if part > 2 then for _, k in { "steer", "jump", "mush" } do settings["l_" .. k] = true end end
local new = { intro = false, runs = 0, hatched = 0, settings = settings }
local fresh = state(new)
answers["State.Get"] = fresh
answers["Run.Start"] = function() return { ok = true, data = { intro = not State.data.intro, seed = if State.data.intro then 5 else 1, stats = State.data.stats, done = {} } } end
answers["Daily.Status"] = { canClaim = true, rewardIndex = 1, nextStreak = 1 }
answers["Run.Finish"] = function(d) return { ok = true, data = if not State.data.intro then { intro = true, coins = 100, eggs = { "egg_snow" }, distance = 0, best = false, wild = {} } else { coins = 84, eggs = {}, distance = math.floor(d), best = true, wild = {}, lost = 0 } } end
do
--MAIN
end
local Controls = mod("Controls")
if tail ~= "" then Controls.device = function() return "touch" end end -- на телефоне и планшете кнопки, а не клавиши
local Intro, Lessons = mod("Intro"), mod("Lessons")
local press = {}
local auto = true
-- Обычный новичок: рулит в проезд, на урок отвечает не сразу.
Controls.read = function()
	local p = press press = {}
	if not auto or not s then return { steer = p.steer or 0, jump = p.jump or false, nitro = p.nitro or false } end
	-- Ближний к саням проезд между камнями впереди.
	local target, near = 0, math.huge
	for x = -19, 19 do
		local free = true
		for i = math.floor(s.d / 200), math.floor((s.d + 110) / 200) do for _, it in Sim.chunk(s, i) do
			if it.d > s.d - 4 and it.d < s.d + 100 and it.kind == "block" and math.abs(it.x - x) < it.r + 2.6 then free = false end
		end end
		if free and math.abs(x - s.x) < near then target, near = x, math.abs(x - s.x) end
	end
	return { steer = p.steer or Sim.toward(s, target), jump = p.jump or false, nitro = p.nitro or false }
end
local function step(sec, live) for _ = 1, math.max(1, math.floor(sec * 30 + 0.5)) do _G.Step(1 / 30) if live then task.wait(1 / 30) end end end
local function past() local I = mod("Intro") I.skip() I.skip() while I.active do step(1 / 30) task.wait() end step(1.4) end -- два пропуска: сразу в погоню
if part == 1 then
	pose("sit")
	local at = 0
	for _, want in { 0.3, 2.2, 3.9, 5.5, 9, 13, 19, 23, 25, 27.8, 30, 32, 34.6, 37.6, 39, 41, 43.4, 45 } do while at < want do step(0.5) task.wait() at += 0.5 end snapshot("film" .. math.floor(want * 100)) end
elseif part == 2 then
	pose("sit")
	past()
	-- Урок: доска висит, игрок думает полсекунды, потом нажимает.
	local busy = false
	for i = 1, 2400 do
		_G.Step(1 / 30)
		if i == 90 then task.wait(1.7) end -- надпись «Поехали» гаснет по настоящим часам
		if s.d > 200 and Lessons.busy() ~= busy then
			busy = not busy
			if busy then
				auto = false step(0.5) snapshot("lesson" .. math.floor(s.d))
				if s.d < 800 then press.jump = true step(0.5) snapshot("hop") else press.nitro = true step(0.35) snapshot("mush") end
				auto = s.d < 600 or s.d > 990
			elseif s.d < 600 then step(0.6) snapshot("after") end
		end
		if s.d > 990 then auto = true end
		if s.d > 1130 and n < 8 then snapshot("rage") end
		if s.d > 1500 and n < 9 then snapshot("ramp") end
		if s.d > mod("IntroFall").FROM - 5 then break end
	end
else
	pose("sit")
	if part == 3 then
		past() auto = true
		s.d = mod("IntroFall").FROM - 5
		for i = 1, 900 do if not RunView.active then break end _G.Step(1 / 30) if i % 30 == 0 and i > 90 and i < 240 or i % 90 == 0 then snapshot("fall") task.wait() end end
		assert(not RunView.active, "первая погоня не кончилась")
		-- Сервер прислал новое состояние вместе с итогом.
		local few, two = team({ "frost_jerboa:normal:0", "leaf_pangolin:normal:0" })
		local now = os.time()
		local o = { intro = true, speed = 60, rate = 1, coins = 100, runs = 1, hatched = 0, pets = few, team = two, index = {}, nests = { { egg = "egg_snow", at = now - 1 } }, settings = settings }
		State.set(state(o)) pose("stand")
		hrp.CFrame = State.campSpawn() * CFrame.new(0, HIP - 4 + 0.35, 0)
		step(0.7, true) snapshot("camp")
		local Plots = require(Shared.Plots)
		-- Камера Roblox: 12,5 студа за спиной, чуть выше.
		local function follow(yaw, pitch, zoom)
			local cam = WS.CurrentCamera
			local face = CFrame.new(hrp.Position + Vector3.new(0, 1.5, 0)) * CFrame.Angles(0, yaw, 0) * CFrame.Angles(pitch or -0.3, 0, 0)
			cam.CFrame = face * CFrame.new(0, 0, zoom or 12.5)
		end
		local plot = Plots.frame(1)
		local _, turn = plot:ToOrientation() turn += math.pi
		local nest = plot * CFrame.new(-7, 0, -26)
		hrp.CFrame = CFrame.new((nest * CFrame.new(2, 0, -9)).Position + Vector3.new(0, HIP + 0.8, 0)) * CFrame.Angles(0, turn, 0)
		pose("run") step(0.3) follow(turn) snapshot("nest")
		-- Вылупление настоящим показом: игрок стучит.
		local e = mod("Hatch").begin({ s = "snow_markhor", m = "normal", x = 0, egg = "egg_snow", new = true })
		World.indoors = true
		local off = {}
		for _, g in gui:GetChildren() do if g:IsA("ScreenGui") and g.Enabled and g.Name ~= "Hatch" then g.Enabled = false table.insert(off, g) end end
		local function show(sec) for _ = 1, math.max(1, math.floor(sec * 30 + 0.5)) do e:step(1 / 30) _G.Step(1 / 30) end end
		show(0.5) e:step(1 / 30) snapshot("egg", "3dgui") e:tap() show(0.2) e:tap() show(0.15) e:step(1 / 30) snapshot("crack")
		for _ = 1, 4 do e:tap() show(0.35) end -- последний, шестой удар раскалывает
		show(0.5) show(e.time * 0.45 - e.t) e:step(1 / 30) snapshot("born") show(e.time * 0.8 - e.t) e:step(1 / 30) snapshot("born") show(e.time + 1 - e.t) e:step(1 / 30) snapshot("name")
		e:destroy() World.indoors = false for _, g in off do g.Enabled = true end
		WS.CurrentCamera.FieldOfView = 70
		few, two = team({ "snow_markhor:normal:0", "frost_jerboa:normal:0", "leaf_pangolin:normal:0" })
		o.pets, o.team, o.hatched, o.nests, o.rate, o.journey, o.coins = few, two, 1, {}, 5, { Step = 2, Have = 0 }, 160
		State.set(state(o))
		pose("stand") step(0.4) follow(turn) snapshot("next")
		hrp.CFrame = (Plots.mill(1) * CFrame.new(3, HIP, 0)) pose("run")
		step(0.4) me.attrs.Training, me.attrs.Rate = true, 10 step(1.2, true) follow(0.35, -0.28) snapshot("mill")
		settings.mill = true o.settings = settings State.set(state(o)) me.attrs.Training = false
		real.Humanoid:Move(Vector3.new(1, 0, 0)) step(0.1)
		hrp.CFrame = Plots.mill(1) * CFrame.new(12, HIP - 0.4, -12) step(0.4) follow(-0.5) snapshot("gate")
	else
		-- Второй заход: фильма нет, сразу лагерь.
		past() RunView.stop()
		local few, two = team({ "snow_markhor:normal:300", "frost_jerboa:normal:60", "leaf_pangolin:normal:60" })
		State.set(state({ intro = true, speed = 240, rate = 10, coins = 160, runs = 1, hatched = 1, pets = few, team = two, settings = settings }))
		WS:SetAttribute("Window", 8)
		_G.Step(1 / 30) pose("sit") auto = true
		task.spawn(Hud.run_)
		for _ = 1, 20 do _G.Step(1 / 30) task.wait(1 / 30) end
		assert(RunView.active and not Intro.active, "второй заезд начался не так")
		snapshot("start") step(0.9) snapshot("start") step(2) snapshot("ride") step(3) snapshot("ride")
		s.lead, s.ghost = 26, 0 step(1.2) snapshot("near")
		for _ = 1, 60 do if not s.caught then s.lead = 0.001 s.slow = 0.8 _G.Step(1 / 30) end end
		for i = 1, 5 do for _ = 1, 12 do _G.Step(1 / 30) task.wait(1 / 40) end snapshot("caught") end
		for _ = 1, 60 do _G.Step(1 / 30) task.wait(1 / 30) end
		snapshot("result")
	end
end
return done()
