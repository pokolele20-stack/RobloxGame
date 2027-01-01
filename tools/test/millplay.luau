-- Общая дорожка: нажал, зверь прибежал из двора, тренировка, сошёл и ушёл домой. Настоящие Yard, CampView, Drill и обработчики сервера. Запуск: bash tools/test/millplay.sh
-- Выше склеены tools/preview/head.luau и подготовка из tools/test/server.luau, между ними мост вместо сети.
local Rules, Products = require(RS.Shared.Drill), require(RS.Shared.Products)
Products.products.Pull50.id, Products.products.Pull100.id = 101, 102
local heard = {}
Net.On = function(name, f) heard[name] = f end
setmetatable(pushes, { __newindex = function(_, name, d)
	if name == "State" then State.set(d) elseif heard[name] then task.defer(heard[name], d) end
end })
pushes.State = nil

-- Сеть с задержкой. down: причина отказа вместо ответа.
local down, buy, prompts = nil, nil, 0
local Drill
Net.Request = function(name, a, b)
	task.wait(0.08)
	if down then return { ok = false, code = down } end
	if name == "Shop.PromptProduct" then
		prompts += 1
		task.delay(0.8, function()
			if buy == "yes" then grants[a](player, profile, {}) Drill.paid(1, Products.products[a].id, true)
			elseif buy == "no" then Drill.paid(1, Products.products[a].id, false) end
		end)
		return if buy == "refused" then { ok = false, code = "Unavailable" } else { ok = true }
	end
	return call(name, a, b)
end

local real = game:GetService("Players"):CreateHumanoidModelFromDescription(Instance.new("HumanoidDescription"), Enum.HumanoidRigType.R15)
real.Parent, me.Character = WS, real
real.HumanoidRootPart.Anchored = false
local Yard, Mill, Home, Plots = mod("Yard"), mod("YardMill"), require(RS.Shared.Yard), require(RS.Shared.Plots)
me.attrs.Plot = 1
local plans = walkPlan(Yard, function() return WS:GetServerTimeNow() end, 7)
Hud.init() Windows.init() Camp.build() Yard.init()
-- Атрибуты сервера видит клиент.
local function copy() for _, k in { "Home", "Jog", "Tread", "Team", "Decor" } do me.attrs[k] = player:GetAttribute(k) end end
Drill = mod("Drill")
local Scene, View = mod("DrillScene"), mod("DrillHud")
local scene, hud, made, killed, rounds = nil, nil, 0, 0, {}
local newScene, newHud = Scene.begin, View.begin
Scene.begin = function(info)
	scene = newScene(info) made += 1
	local kill = scene.destroy
	scene.destroy = function(...) killed += 1 return kill(...) end
	return scene
end
View.begin = function(info)
	hud = newHud(info)
	local result = hud.result
	hud.result = function(e, r) table.insert(rounds, r) return result(e, r) end
	return hud
end
local ids = {}
for i, k in { "snow_markhor", "candy_hippocampus", "leaf_pangolin" } do
	ids[i] = H:GenerateGUID(false)
	data.Pets[ids[i]] = { s = k, m = "normal", x = 300 * i }
end
data.Team = table.clone(ids)
P.changed(player) task.wait(0.3)
for _ = 1, 10 do frame(1 / 30, true) end
local function rested() WS:SetAttribute("Window", WS:GetAttribute("Window") + 1) P.changed(player) task.wait(0.2) end
local function sum() local n = 0 for _, o in WS:GetDescendants() do if o:IsA("BasePart") then n += 1 end end return n end
local function screens() local o = {} for _, g in gui:GetChildren() do if g:IsA("ScreenGui") and g.Enabled and g.Name ~= "Drill" then table.insert(o, g.Name) end end table.sort(o) return table.concat(o, ",") end

local last = os.clock()
local function live(how)
	local dt = math.min(os.clock() - last, 0.1) last = os.clock()
	copy()
	World.update(dt) Camp.update(dt, true) Yard.tick(dt) Rig.flush()
	if how and how.watch then how.watch(dt) end
end
local function wait(sec) local t = os.clock() while os.clock() - t < sec do task.wait() live() end end
-- Игрок-робот. how: что делать каждый кадр; возвращается, когда Drill.start отпустил. at: куда бьёт палец.
local function play(uid, how)
	local over, t0 = false, os.clock()
	task.spawn(function() Drill.start(uid) over = true end)
	local tap = 0
	while not over and os.clock() - t0 < 60 do
		task.wait()
		live(how)
		if hud and hud.root.Parent then
			local s = hud.root.Parent:FindFirstChildOfClass("UIScale").Scale
			local paid = hud.paid
			if paid and paid.state == "hang" then how.offered = true else paid = nil end
			if paid and hud:beside(1) == paid then how.mixed = true end
			for _, b in hud.boards do
				if b.state == "hang" and b.age > 0.4 and not b.help and how.catch then Drill.touch(b.at * s) end
			end
			-- Помощь покупают нарочно: перестал тянуть, дождался, нажал.
			if paid and how.help then
				if paid.age > 1.05 and os.clock() - tap > 0.9 then tap = os.clock() Drill.touch(paid.at * s) end
			elseif os.clock() - tap > 0.2 then
				tap = os.clock()
				how.n = (how.n or 0) + 1
				Drill.touch(if how.at then how.at[how.n % #how.at + 1] else Vector2.new(640, 600))
			end
			if how.each and how.each(hud) then how.each = nil end
			if hud.sheet and how.seen ~= hud then how.seen, how.wait = hud, os.clock() + 1.2 end
			if hud.sheet and hud ~= how.done and os.clock() > how.wait then
				local shown = string.gsub(hud.sheet:FindFirstChildWhichIsA("TextLabel", true).Text, "%D", "")
				if tonumber(shown) ~= rounds[#rounds].meters then check("на доске те же метры", false, shown) end
				how.done = hud
				hud.choice = if how.next and hud.nextUid then "next" else "camp"
				how.after = how.after or how.next and hud.nextUid
				how.next = nil
			end
		end
	end
	if not over then table.insert(log, `застряла: t {hud.t}, готова {scene.ready}, свободна {scene.free}, конец {scene.done}, лист {hud.sheet}`) end
	return over, os.clock() - t0
end
me.Character = real
local before, seen, view0 = sum(), screens(), WS.CurrentCamera.CameraType
local function clean(name)
	check(name .. ": в лагере, кнопки и камера на месте", not Hud.training and not real.HumanoidRootPart.Anchored and screens() == seen and WS.CurrentCamera.CameraType == view0 and not World.indoors and not hud.root.Parent,
		`{Hud.training} {real.HumanoidRootPart.Anchored} {screens()} {WS.CurrentCamera.CameraType} {World.indoors}`)
	check(name .. ": сцены убраны", made == killed and true, `{made}/{killed}, деталей {before} -> {sum()}`)
end
local function row(i) return data.Pets[ids[i]] end

local unit = Mill.get(me)
wait(2) unit = Mill.get(me)
local yard = Plots.yard(1)
local function role(i) return Home.name(ids[i]) end
local function inYard(i) local y = Yard.all[me] return y ~= nil and y.by[role(i)] ~= nil end
check("дорожка одна и стоит", unit ~= nil and #unit.folder.Parent:GetChildren() > 0)
check("во дворе все трое", inYard(1) and inYard(2) and inYard(3), me.attrs.Home)
local root = real.HumanoidRootPart
root.Anchored = true -- физики в проверке нет: сам он никуда не падает
local function stand(near) root.CFrame = if near then CFrame.new(Mill.coach(unit)) * CFrame.new(3, 0, 2) else Plots.spawn(1) end
-- Бег на дорожку: пока идёт вызов, каждый кадр смотрим на зверя.
local function spy(i)
	local o = { leap = 0, on = nil, begun = nil, t0 = os.clock(), was = nil, seen = false, coming = false }
	o.watch = function()
		local pet = Yard.all[me] and Yard.all[me].run
		if Hud.coming then o.coming = true end
		if pet and pet.role == role(i) then
			o.seen = true
			if not o.on and Yard.warm() > 0 then o.on = os.clock() - o.t0 end
		end
		if hud and hud ~= o.hud0 and not o.begun then o.begun = os.clock() - o.t0 end
	end
	o.hud0 = hud
	return o
end
for n, case in { { "рядом", true, 1 }, { "издалека", false, 2 } } do
	local name, near, i = case[1], case[2], case[3]
	rested() rounds = {} stand(near)
	local o = spy(i)
	play(ids[i], { watch = o.watch })
	check(name .. ": зверь прибежал", o.seen and o.coming, `{o.seen} {o.coming}`)
	check(name .. ": на полотне и игра началась до трёх секунд", o.begun ~= nil and o.begun <= 3.2 and o.on ~= nil and o.on <= 2.6, `{o.on and math.round(o.on * 100) / 100} / {o.begun and math.round(o.begun * 100) / 100}`)
	check(name .. ": тренировка засчитана", rounds[1] ~= nil and rounds[1].meters > 0, rounds[1] and rounds[1].meters)
	clean(name)
	root.Anchored = true
	check(name .. ": сервер его отпустил", player:GetAttribute("Jog") == nil, player:GetAttribute("Jog"))
	wait(7)
	check(name .. ": через семь секунд дорожка свободна", not Yard.jogs(me), Yard.all[me].run and Yard.all[me].run.role)
	wait(7)
	local pet = Yard.all[me].by[role(i)]
	check(name .. ": зверь дома во дворе", pet ~= nil and yard:PointToObjectSpace(pet.at.Position).Z < Home.TO, pet and tostring(yard:PointToObjectSpace(pet.at.Position)))
end
-- Отказ: устал. Камера и ноги свои, дорожка пуста.
stand(true) rounds = {}
local was = WS.CurrentCamera.CameraType
play(ids[2], {})
check("отказ: игры нет, камера своя", rounds[1] == nil and WS.CurrentCamera.CameraType == was and not Hud.training and not Hud.coming, `кругов {#rounds}, камера {WS.CurrentCamera.CameraType}/{was}, {Hud.training} {Hud.coming}, окно {WS:GetAttribute("Window")}`)
root.Anchored = true
wait(11)
check("отказ: зверь не застрял на дорожке", not Yard.jogs(me) and me.attrs.Jog == nil, me.attrs.Jog)
-- Разминается один, зовут другого.
rested()
player:SetAttribute("Jog", role(3)) wait(12)
check("размялся сам: бежит", Yard.jogs(me) and Yard.all[me].run ~= nil and Yard.all[me].run.role == role(3), Yard.all[me].run and Yard.all[me].run.role)
rounds = {}
local o = spy(1)
play(ids[1], { watch = o.watch })
check("занята другим: сменились, игра началась", o.seen and o.begun ~= nil and o.begun <= 3.4 and rounds[1] ~= nil, o.begun)
clean("занята другим") root.Anchored = true
-- Кнопка у дорожки: один зверь сразу, нескольких выбирают в окне.
wait(7) rested() wait(1)
local picked, trained = nil, nil
Hud.choose = function(uid) picked = uid end
Hud.train_ = function(uid) trained = uid end
unit = Mill.get(me)
check("у дорожки есть кнопка", unit.prompt ~= nil and unit.click ~= nil)
-- Улучшили в Upgrades: новая модель на том же месте.
local old, at = unit.id, unit.at.Position
data.Tread = 7 P.changed(player) player:SetAttribute("Tread", 7) wait(3)
unit = Mill.get(me)
check("улучшили: новая дорожка на том же месте", unit.id ~= old and (unit.at.Position - at).Magnitude < 3, `{old} {unit.id}`)
table.insert(log, fails == 0 and "ВСЁ ХОРОШО" or "ПЛОХО: " .. fails)
return table.concat(log, "\n")
