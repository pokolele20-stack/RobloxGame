--!strict
-- Тренировка вдвоём: связывает сцену, экран и сервер. Числа считаются здесь теми же правилами, что на сервере, и появляются сразу,
-- раз в секунду сервер подтверждает их и поправляет. Чем бы всё ни кончилось, игрок возвращается в лагерь с камерой и кнопками.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")
local MarketplaceService = game:GetService("MarketplaceService")
local Shared = ReplicatedStorage:WaitForChild("Shared")
local PetData = require(Shared:WaitForChild("PetData"))
local Rules = require(Shared:WaitForChild("Drill"))
local Products = require(Shared:WaitForChild("Products"))
local Net = require(ReplicatedStorage:WaitForChild("LihFolk"):WaitForChild("Net"))
local Env = require(script.Parent.Env)
local State = require(script.Parent.State)
local Hud = require(script.Parent.Hud)
local Sound = require(script.Parent.Sound)
local L = require(script.Parent.L10n)
local DrillScene = require(script.Parent.DrillScene)
local DrillHud = require(script.Parent.DrillHud)
local Yard = require(script.Parent.Yard)
local YardMill = require(script.Parent.YardMill)

local Drill = { beat = function(): number -- следующий кадр. Съёмка подставляет своё время
	return task.wait()
end }
local PULL = { [Enum.KeyCode.Space] = true, [Enum.KeyCode.Return] = true, [Enum.KeyCode.ButtonA] = true }
local SIDE = {
	[Enum.KeyCode.A] = -1, [Enum.KeyCode.Left] = -1, [Enum.KeyCode.ButtonL1] = -1,
	[Enum.KeyCode.D] = 1, [Enum.KeyCode.Right] = 1, [Enum.KeyCode.ButtonR1] = 1,
} :: { [Enum.KeyCode]: number }
local PAY = { [Enum.KeyCode.E] = true, [Enum.KeyCode.ButtonY] = true } -- помощь за Robux: отдельная клавиша, нарисована на самой табличке
local BACK = { [Enum.KeyCode.ButtonB] = true, [Enum.KeyCode.Backspace] = true }
local CALM = 0.7 -- столько секунд без нажатий, и следующее уже не очередной рывок по инерции

-- Идущая тренировка. t: секунда тяги. want: нажато раньше времени, играется следующим.
local now: any = nil

---------------------------------------------------------------------------
-- Связь с сервером
---------------------------------------------------------------------------
-- Отчёты уходят по одному. Не дошёл, пробуем ещё; связи нет совсем, тренировка заканчивается.
local function send(d: any)
	if d.sending then
		return
	end
	d.sending = true
	local fails = 0
	while d.queue[1] and not d.lost do
		local e = d.queue[1]
		local r = Net.Request("Drill.Pull", e.pulls, e.board)
		if r.ok then
			table.remove(d.queue, 1)
			fails = 0
			d.sure = r.data
			-- Поправка: насколько сервер насчитал больше или меньше, чем ждали к этому отчёту.
			d.have.x += r.data.x - e.x
			d.have.meters += r.data.meters - e.meters
		else
			fails += 1
			if r.code == "Late" or fails == 5 then
				d.lost = r.code
			else
				task.wait(0.6)
			end
		end
	end
	d.sending = false
end

-- Отчёт: сколько раз потянул с прошлого раза и какую табличку поймал. extra: чего на счету ещё нет, табличка в полёте.
local function report(d: any, board: number, extra: any?)
	if d.pulls == 0 and board == 0 then
		return
	end
	local more = extra or { x = 0, meters = 0 }
	table.insert(d.queue, { pulls = d.pulls, board = board, x = d.have.x + more.x, meters = d.have.meters + more.meters })
	d.pulls, d.since = 0, 0
	task.spawn(send, d)
end

---------------------------------------------------------------------------
-- Рывки
---------------------------------------------------------------------------
local function worth(d: any, mult: number): any
	return { x = mult * Rules.xp(PetData.level(d.have.x)), meters = mult }
end

local function pull(d: any, mult: number, gain: any)
	d.scene:pull(mult)
	d.have.x += gain.x
	d.have.meters += gain.meters
	d.hud:gain(gain.x, mult, d.scene:crown())
end

-- Нажато нарочно, а не в серии рывков. Каждое нажатие начинает отсчёт заново.
local function calm(d: any): boolean
	local out = d.clock - d.tapAt > CALM
	d.tapAt = d.clock
	return out
end

-- Окно покупки: всё замирает, недошедшие отчёты уходят, чтобы опыт за покупку лёг поверх них.
local function buy(d: any, b: any)
	d.buying, d.offer, d.bought, d.asked = b.help, b, false, nil
	d.scene:pause(true)
	report(d, 0)
	task.spawn(function()
		if Hud.buy(b.help) then
			d.asked = d.clock
		else
			(Env.gui :: any).Pops.Enabled = true -- там надпись, почему не вышло
			d.closed = b.help -- и вторую табличку не предлагаем
			d.buying = nil
		end
	end)
end

local function catch(d: any, b: any)
	local gain = worth(d, b.mult)
	d.flying = true
	d.streak = if b.index == d.last + 1 then d.streak + 1 else 1
	d.last = b.index
	report(d, b.index, gain)
	-- Чем длиннее серия, тем выше нота.
	Sound.play("coin", 0.9 * 2 ^ (math.min(d.streak - 1, 6) * 2 / 12), 1.5)
	d.hud:catch(b, function()
		d.hit = { mult = b.mult, gain = gain }
	end)
	if d.teach then
		d.teach = false
		d.hud:hint(nil)
		State.data.settings.l_drill = true
		task.spawn(Net.Request, "Setting", "l_drill", true)
	end
end

local function press(d: any)
	if d.buying then
		-- Окно закрылось, а Roblox об этом не сообщил: палец доходит до игры, только когда окна уже нет. Первые секунды оно ещё открывается.
		if d.asked and not d.bought and d.clock - d.asked > 6 then
			d.buying = nil
		end
	elseif d.phase == "pull" then
		d.want = true
	elseif d.phase == "intro" and d.clock > 0.5 and not d.teach then
		d.scene:skip()
	end
end

local function key(d: any, code: Enum.KeyCode)
	if d.buying then
		-- Остальные клавиши идут в окно покупки. На геймпаде пальца нет, поэтому за него отвечает B.
		if code == Enum.KeyCode.ButtonB then
			press(d)
		end
	elseif d.phase == "result" then
		if PULL[code] then
			-- Кто всё ещё жмёт рывок, следующую тренировку не начинает.
			if calm(d) and os.clock() - d.shown > 1 then
				d.hud.choice = if d.hud.nextUid then "next" else "camp"
			end
		elseif BACK[code] then
			d.hud.choice = "camp"
		end
	elseif PULL[code] then
		calm(d)
		press(d)
	elseif BACK[code] then
		d.hud:leave()
	elseif d.phase == "pull" then
		local b = if PAY[code] then d.hud.paid elseif SIDE[code] then d.hud:beside(SIDE[code]) else nil
		if b and not b.help then
			catch(d, b)
		elseif b and b.state == "hang" and b.age >= 1 and calm(d) then
			buy(d, b)
		end
	end
end

---------------------------------------------------------------------------
-- Ход
---------------------------------------------------------------------------
local function schedule(d: any)
	local row = d.boards[d.next]
	if row and d.t >= row.at then
		-- Пропустил прошлую: лесенка с начала.
		d.hud:board(row, d.next, Rules.mult(if d.last == d.next - 1 then d.streak else 0))
		d.next += 1
		if d.teach and d.tapped > 0 then
			d.hud:hint("sign")
		end
	end
	local help = if Hud.learning then nil else Rules.HELP[d.nextHelp] -- новичку за Robux ничего не предлагаем
	if help and d.t >= help.at then
		d.nextHelp += 1
		-- На первой тренировке учатся тянуть, а почти взрослому зверю помощь пропала бы впустую.
		if Hud.sold(help.key) and not d.closed and not d.first and Rules.room(d.have, help.mult) then
			d.hud:offer(help)
		end
	end
end

-- Помощь куплена: сервер уже начислил опыт.
local function assist(d: any)
	local help = d.gift
	-- Зверь подрастёт на экране, когда помощь прибежит, а не когда пришли деньги.
	d.gift, d.buying, d.busy = nil, nil, true
	d.scene:pause(false)
	local gain = Rules.helpXp(PetData.level(d.have.x), help.mult)
	local function go()
		d.hud:help(gain, help.mult)
		d.have.x = if #d.queue == 0 and d.pulls == 0 then help.x else d.have.x + gain
		d.scene:help(help.mult)
		d.helped = true
	end
	if d.offer then
		d.hud:catch(d.offer, go)
		d.offer = nil
	else
		go()
	end
end

local function step(d: any, dt: number)
	local scene, hud = d.scene, d.hud
	d.clock += dt
	if d.gift and d.phase == "pull" and not d.busy then
		assist(d)
	elseif d.offer and not d.buying then
		-- Отказался: табличка падает, время идёт дальше.
		scene:pause(false)
		hud:drop(d.offer)
		d.offer = nil
	elseif d.buying and d.bought and os.clock() - d.bought > 8 then
		d.buying = nil -- оплачено, а сервер ещё не ответил: помощь придёт позже
	end
	scene:step(dt)
	if d.helped and scene.ready then
		d.busy, d.helped = false, false
		hud:help()
	end
	if d.phase == "intro" and scene.ready then
		d.phase = "pull"
		if d.teach then
			hud:hint("tap")
		end
	end
	local live = d.phase == "pull" and scene.ready and not d.buying and not d.busy
	if live then
		d.t = math.min(Rules.TIME, d.t + dt)
		d.since += dt
		schedule(d)
		if scene.free then
			if d.hit then
				pull(d, d.hit.mult, d.hit.gain)
				d.hit, d.flying = nil, false
			elseif d.want and not d.flying then
				d.want = false
				d.pulls += 1
				d.tapped += 1
				pull(d, 1, worth(d, 1))
				if d.teach and d.tapped == 3 and hud.hinted == "tap" then
					hud:hint(nil)
				end
			end
		end
		if d.since >= 1 then
			d.since = 0
			report(d, 0)
		end
		if (d.t >= Rules.TIME or d.lost) and not d.flying then
			d.phase, d.over = "end", os.clock()
			hud:clear()
			scene:finish()
			report(d, 0)
			task.spawn(function()
				while d.queue[1] and not d.lost do
					task.wait()
				end
				d.answer = Net.Request("Drill.Stop")
			end)
		end
	end
	local level = PetData.level(d.have.x)
	if level > hud.level and not d.busy then
		hud:grow(level)
		scene:grow(level)
	end
	hud:set(d.have)
	scene:meters(hud.meters)
	hud:step(if d.buying then 0 else dt, d.t, live, scene:spot())
	if d.phase == "end" and scene.done and (d.answer or os.clock() - d.over > 12) then
		local r = d.answer or { code = "NetworkError" }
		if r.ok or r.code == "Late" then
			d.phase, d.shown = "result", os.clock();
			(Env.gui :: any).Pops.Enabled = true
			local meters = math.floor(d.sure.meters)
			-- Late: сервер эту тренировку уже не помнит, лакомства не обещаем.
			hud:result(if r.ok then r.data else { meters = meters, best = d.info.best, flag = false, x = d.sure.x })
			Sound.play(if hud.meters > d.info.best then "win" else "buy")
		else
			Hud.fail("Drill.Stop", r.code)
			hud.choice = "quit"
		end
	end
end

local function begin(info: any, chain: boolean): any
	local d: any = {
		info = info, phase = "intro", clock = 0, tapAt = 0, t = 0, since = 0, want = false, tapped = 0, pulls = 0, streak = 0, last = 0, next = 1, nextHelp = 1,
		have = { x = info.x, meters = 0 }, sure = { x = info.x, meters = 0 }, queue = {}, boards = Rules.boards(info.seed),
		teach = not State.data.settings.l_drill, first = not State.data.settings.l_drill,
	}
	(Env.gui :: any).Pops.Enabled = false -- чужие новости посреди тяги мешают
	d.scene = DrillScene.begin({ s = info.s, m = info.m, g = info.g, x = info.x, best = info.best, chain = chain })
	d.hud = DrillHud.begin(info)
	d.hud.back.InputBegan:Connect(function(input: InputObject)
		if input.UserInputState ~= Enum.UserInputState.Begin or input.UserInputType ~= Enum.UserInputType.Touch and input.UserInputType ~= Enum.UserInputType.MouseButton1 then
			return
		end
		Drill.touch(Vector2.new(input.Position.X, input.Position.Y) - d.hud.back.AbsolutePosition)
	end)
	now = d
	return d
end

-- Палец или мышь. at: точка от левого верхнего угла экрана.
function Drill.touch(at: Vector2)
	local d = now
	if not d then
		return
	end
	local b = if d.phase == "pull" and not d.buying then d.hud:under(at) else nil
	local meant = calm(d)
	if b and not b.help then
		catch(d, b)
	elseif b and (meant or d.hud:aimed(b, at)) and b.age >= 0.6 then
		buy(d, b)
	else
		press(d)
	end
end

-- Зверь прибегает из двора на дорожку, хозяин подходит к пульту. Вернёт ответ сервера. Тяга начнётся не позже чем через LAST секунд.
local GLIDE, READY, LAST, FAR = 0.5, 0.45, 2.45, 55 -- GLIDE: наезд камеры, READY: столько бежит на полотне на глазах, FAR: дальше камера не летит, а переключается в темноте
local function call(uid: string, root: BasePart, hum: Humanoid): any
	local unit = YardMill.get(Env.player)
	local pet = State.data.pets[uid]
	local going = unit and pet and Yard.train(uid)
	if not unit or not going then
		return Hud.ask("Drill.Start", uid)
	end
	local info: any, answered = nil, false
	task.spawn(function()
		info = Hud.ask("Drill.Start", uid)
		answered = true
	end)
	local cam = Env.camera()
	local shot, fov = YardMill.shot(unit, pet.s, PetData.bulk(pet.s, PetData.level(pet.x)), Env.view())
	local from, was, kind = cam.CFrame, cam.FieldOfView, cam.CameraType
	local coach = YardMill.coach(unit)
	local near = (root.Position - unit.at.Position).Magnitude < FAR
	local alone = Yard.runner() -- на дорожке разминается другой: сменятся в темноте
	cam.CameraType = Enum.CameraType.Scriptable
	local t, dark = 0, false
	local function cut()
		dark = true
		Hud.fade(function()
			Yard.clear()
			if near then
				root.CFrame = CFrame.lookAt(coach, Vector3.new(unit.at.X, coach.Y, unit.at.Z))
			end
			from, t = shot, math.max(t, GLIDE)
		end)
	end
	if not near or alone then
		task.spawn(cut)
	end
	while t < LAST do
		local dt = math.min(Drill.beat(), 0.1)
		t += dt
		if answered and not info or hum.Health <= 0 or not root.Parent then
			break
		end
		if not dark or from == shot then
			local u = math.clamp(t / GLIDE, 0, 1)
			u = u * u * (3 - 2 * u)
			cam.CFrame, cam.FieldOfView = from:Lerp(shot, u), was + (fov - was) * u
		end
		if near and not dark then -- отходит к пульту
			local way = (coach - root.Position) * Vector3.new(1, 0, 1)
			if way.Magnitude > 1.5 then
				hum:MoveTo(coach)
			else
				root.Anchored = true
				root.CFrame = CFrame.lookAt(root.Position, Vector3.new(unit.at.X, root.Position.Y, unit.at.Z))
			end
		end
		if info and Yard.warm() > READY then
			break
		end
	end
	while not answered do
		Drill.beat()
	end
	if info then -- после тренировки камера вернётся сюда: хозяин у пульта видит, как зверь спрыгивает
		Hud.fade(function()
			hum:MoveTo(root.Position)
			if near then
				root.CFrame = CFrame.lookAt(coach, Vector3.new(unit.at.X, coach.Y, unit.at.Z))
				local back = (coach - unit.at.Position) * Vector3.new(1, 0, 1)
				local head = coach + Vector3.new(0, 1.5, 0)
				from = CFrame.lookAt(head + back.Unit * 11 + Vector3.new(0, 5, 0), head - back.Unit * 4)
			end
			cam.CFrame = from
		end)
		cam.CameraType, cam.FieldOfView = kind, was
	else
		Yard.trained(nil)
		root.Anchored = false
		cam.CameraType, cam.FieldOfView, cam.CFrame = kind, was, from
	end
	return info
end

-- Тренировать зверя uid. Возвращается, когда игрок снова в лагере.
function Drill.start(uid: string)
	local char = Env.player.Character
	local hum = char and char:FindFirstChildOfClass("Humanoid")
	local root = char and char:FindFirstChild("HumanoidRootPart") :: BasePart?
	if Hud.training or not hum or not root then
		return
	end
	Hud.training = true
	-- Остальной интерфейс прячется вместе с кнопками Roblox для ходьбы, персонаж не уходит, пока игрок жмёт A и D.
	local was = Hud.quiet(true)
	local hidden: { ScreenGui } = {}
	for _, gui in Env.gui:GetChildren() do
		if gui:IsA("ScreenGui") and gui.Enabled and gui.Name ~= "Drill" and gui.Name ~= "Cover" then
			gui.Enabled = false
			table.insert(hidden, gui)
		end
	end
	local function back()
		root.Anchored = false -- не прежнее значение: игрока могло держать место лагеря, а оно уже кончилось
		for _, gui in hidden do
			gui.Enabled = true
		end
		Hud.quiet(was)
		Hud.training = false
	end
	Hud.coming = true -- лагерь ещё живёт: зверь бежит на дорожку
	local fine, info = pcall(call, uid, root, hum)
	Hud.coming = false
	if not fine or not info then
		back()
		if not fine then
			error(info, 0)
		end
		return
	end
	root.Anchored = true
	local keys = UserInputService.InputBegan:Connect(function(input: InputObject)
		if now and not UserInputService:GetFocusedTextBox() then
			key(now, input.KeyCode)
		end
	end)
	local bought = MarketplaceService.PromptProductPurchaseFinished:Connect(function(userId: number, productId: number, yes: boolean)
		Drill.paid(userId, productId, yes)
	end)
	local ok, err = pcall(function()
		local d = begin(info, false)
		while true do
			local dt = math.min(Drill.beat(), 0.1)
			if Env.player.Character ~= char or hum.Health <= 0 then
				break
			end
			step(d, dt)
			local choice = d.hud.choice
			d.hud.choice = nil
			if choice == "next" and not d.asking then
				d.asking = true
				task.spawn(function()
					d.following = Hud.ask("Drill.Start", d.hud.nextUid)
					d.asking = false
				end)
			elseif choice and choice ~= "next" then
				d.leaving = true
			end
			if d.leaving and not d.asking then
				if d.following then -- передумал, пока сервер отвечал: следующий зверь не устал
					task.spawn(Net.Request, "Drill.Stop")
				end
				break
			end
			if d.following then
				-- Новая сцена строится до того, как убрана прошлая: иначе между ними мелькнул бы лагерь.
				local old = d
				d = begin(old.following, true)
				old.scene:destroy()
				old.hud:destroy()
			end
		end
	end)
	if not ok then
		warn(err)
	end
	-- Ушёл посреди тяги: метры и рекорд всё равно засчитываются.
	if now and now.phase ~= "result" and not now.answer then
		local d = now
		d.phase = "end"
		report(d, 0)
		task.spawn(function()
			while d.queue[1] and not d.lost do
				task.wait()
			end
			Net.Request("Drill.Stop")
		end)
	end
	Hud.fade(function()
		local last: string? = now and now.info.uid
		if now then
			local scene, hud = now.scene, now.hud
			now = nil
			pcall(scene.destroy, scene)
			hud:destroy()
		end
		keys:Disconnect()
		bought:Disconnect()
		Yard.trained(last) -- стоит на дорожке, где его оставили: спрыгнет и побежит домой уже на глазах
		back()
	end)
end

-- Окно покупки закрылось.
function Drill.paid(userId: number, productId: number, yes: boolean)
	local d = now
	if d and d.buying and userId == Env.player.UserId and productId == Products.products[d.buying].id then
		if yes then
			d.bought = os.clock()
		else
			d.buying = nil
		end
	end
end

Net.On("Drill.Help", function(info: any)
	local d = now
	if d and info.uid == d.info.uid and (d.phase == "intro" or d.phase == "pull") then
		d.gift = info
	else
		-- Оплата дошла после конца, или зверь уже взрослый и помощь ушла другому: вырос без сцены.
		while not (Env.gui :: any).Pops.Enabled do
			task.wait(0.3)
		end
		Hud.toast(L.t("drill_late", L.name(PetData.pets[info.s]), PetData.level(info.x)))
	end
end)

return Drill
