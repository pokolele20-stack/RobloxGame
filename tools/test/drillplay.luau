-- Тренировка целиком: настоящий клиентский Drill.luau играет против настоящих обработчиков сервера. Запуск: bash tools/test/drillplay.sh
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
Hud.init() Windows.init() Camp.build()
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

-- Игрок-робот. how: что делать каждый кадр; возвращается, когда Drill.start отпустил. at: куда бьёт палец.
local function play(uid, how)
	local over, t0 = false, os.clock()
	task.spawn(function() Drill.start(uid) over = true end)
	local tap = 0
	while not over and os.clock() - t0 < 60 do
		task.wait()
		World.update(1 / 60) Rig.flush()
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
	check(name .. ": сцены убраны", made == killed and math.abs(sum() - before) <= 2, `{made}/{killed}, деталей {before} -> {sum()}`)
end
local function row(i) return data.Pets[ids[i]] end

-- Первая партия в полную длину, со всеми табличками, на телефоне. Палец всё время стучит справа: там, где держат телефон,
-- и там, где раньше висела платная табличка. Покупка открыться не должна ни разу. Заодно цена кадра.
local cost = { scene = 0, hud = 0, n = 0 }
local wide = env.view
env.view, data.Settings.l_drill = Vector2.new(844, 390), true
mod("Ui").fit()
rested()
local full: any = { catch = true, at = { Vector2.new(720, 230), Vector2.new(770, 250) } }
full.each = function(h)
	local a, b = scene.step, h.step
	scene.step = function(...) local t = os.clock() a(...) cost.scene += os.clock() - t cost.n += 1 end
	h.step = function(...) local t = os.clock() b(...) cost.hud += os.clock() - t end
	return true
end
local over, took = play(ids[1], full)
env.view = wide
mod("Ui").fit()
check("частые рывки справа покупку не открывают", full.offered and prompts == 0 and not full.mixed, `висела {full.offered}, окон {prompts}, на клавише D {full.mixed}`)
local r = rounds[1]
check("полная партия: итог показан", over and r ~= nil, took)
if r then
	check("полная партия: таблички подняли счёт выше ровной тяги", r.meters > Rules.RATE * Rules.TIME + 10 and row(1).b == r.meters, r.meters)
	check("полная партия: экран и сервер насчитали одно", row(1).x == r.x and math.floor(hud.meters + 0.01) == r.meters, `{r.x} опыта, на экране {hud.meters}`)
	check("полная партия: флаг и лакомство один раз", r.flag == true)
end
table.insert(log, string.format("     цена кадра: сцена %.2f мс, экран %.2f мс", cost.scene / cost.n * 1000, cost.hud / cost.n * 1000))
clean("полная партия")
-- Дальше короткие, чтобы уложиться в пять минут облачной задачи.
Rules.TIME, Rules.HELP = 8, { { key = "Pull50", mult = 50, at = 2.5, stay = 2 }, { key = "Pull100", mult = 100, at = 5.2, stay = 2 } }
rested() rounds = {}
local chain: any = { catch = true, next = true }
play(ids[1], chain)
local after = data.Pets[chain.after or ""] -- трасса могла смениться посреди партии, тогда первым отдохнул тот же зверь
check("цепочка: следующий зверь сыграл сразу", #rounds == 2 and after and after.x == rounds[2].x and after.b >= rounds[2].meters, rounds[2] and rounds[2].meters)
clean("цепочка")

rested() rounds = {}
data.Settings.l_drill = nil
P.changed(player) task.wait(0.2)
local first: any = {}
play(ids[1], first)
data.Settings.l_drill = true
check("на первой тренировке помощь не предлагают", not first.offered and #rounds == 1)
r = rounds[1]
check("без табличек: одни рывки", r and r.meters <= Rules.RATE * Rules.TIME + 1 and r.meters > Rules.RATE * Rules.TIME * 0.6, r and r.meters)
clean("без табличек")

rested() rounds = {} buy = "yes"
local x = row(1).x
play(ids[1], { help = true })
r = rounds[1]
check("покупка принята: опыт пришёл, метры нет", prompts == 2 and r and r.x - x > 150 * Rules.xp(PetData.level(x)) and r.meters <= Rules.RATE * Rules.TIME + 1, r and `{r.x - x} опыта, {r.meters} м`)
clean("покупка")

rested() rounds = {} buy = "no" x = row(1).x
play(ids[1], { help = true })
r = rounds[1]
check("покупка отклонена: время пошло дальше", r and r.meters > Rules.RATE * Rules.TIME * 0.5, r and r.meters)
clean("отказ")

rested() rounds = {} buy = "silent"
play(ids[1], { help = true })
check("окно закрыто без ответа: палец вернул игру", rounds[1] ~= nil, rounds[1] and rounds[1].meters)
clean("без ответа")

rested() rounds = {} buy = "refused"
play(ids[1], { help = true })
check("сервер не продал: тренировка доиграна", rounds[1] ~= nil, rounds[1] and rounds[1].meters)
clean("не продал")

rested() rounds = {} buy = nil
local cut = 0
play(ids[2], { catch = true, each = function(h)
	if h.meters < 8 then return false end
	down = "NetworkError" task.delay(1.6, function() down = nil end) cut += 1 return true
end })
r = rounds[1]
check("связь пропала на 1,6 с: метры сошлись", cut == 1 and r and r.meters == math.max(r.meters, 0) and r.x == row(2).x and r.meters > 20, r and r.meters)
clean("обрыв")

rested() rounds = {}
local gone, spent = play(ids[2], { catch = true, each = function(h) if h.meters < 8 then return false end down = "NetworkError" return true end })
down = nil
check("связи нет совсем: вернулись в лагерь", gone and spent < 30, spent)
clean("нет связи")

rested() rounds = {}
play(ids[3], { each = function(h) if h.meters < 6 then return false end call("Drill.Stop") return true end })
check("сервер закончил раньше: итог по его счёту", rounds[1] ~= nil and rounds[1].meters == row(3).b and rounds[1].best == 0, rounds[1] and rounds[1].meters)
clean("Late")

rested() rounds = {}
play(ids[3], { each = function(h) if h.meters < 9 then return false end h.choice = "quit" return true end })
task.wait(0.4)
check("вышел посреди тяги: метры засчитаны", rounds[1] == nil and row(3).b and row(3).b >= 8 and call("Drill.Stop").data.meters == row(3).b, row(3).b)
clean("выход")

rested()
play(ids[3], { each = function(h) if h.meters < 4 then return false end me.Character = char return true end })
me.Character = real
clean("смерть")

rounds = {}
play(ids[3], {})
check("уставший: отказ словами, тренировки нет", rounds[1] == nil and made == killed)
clean("уставший")
table.insert(log, fails == 0 and "ВСЁ ХОРОШО" or "ПЛОХО: " .. fails)
return table.concat(log, "\n")
