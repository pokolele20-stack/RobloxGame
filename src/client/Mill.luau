--!strict
-- Игра на беговой дорожке: связывает сцену, экран, нажатия и сервер. Считает здесь теми же правилами, что на сервере (Shared.Mill),
-- и раз в полторы секунды отсылает, докуда доиграно и что нажато. Чем бы всё ни кончилось, игрок возвращается в лагерь.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")
local Shared = ReplicatedStorage:WaitForChild("Shared")
local Balance = require(Shared:WaitForChild("Balance"))
local Rules = require(Shared:WaitForChild("Mill"))
local Zones = require(Shared:WaitForChild("Zones"))
local Net = require(ReplicatedStorage:WaitForChild("LihFolk"):WaitForChild("Net"))
local Env = require(script.Parent.Env)
local State = require(script.Parent.State)
local Hud = require(script.Parent.Hud)
local Party = require(script.Parent.Party)
local Sound = require(script.Parent.Sound)
local L = require(script.Parent.L10n)
local MillScene = require(script.Parent.MillScene)
local MillHud = require(script.Parent.MillHud)

local Mill = {}
local K = Enum.KeyCode
local MOVE = {
	[K.A] = -1, [K.Left] = -1, [K.DPadLeft] = -1, [K.ButtonL1] = -1, [K.D] = 1, [K.Right] = 1, [K.DPadRight] = 1, [K.ButtonR1] = 1,
	[K.Space] = 0, [K.W] = 0, [K.Up] = 0, [K.DPadUp] = 0, [K.ButtonA] = 0,
} :: { [Enum.KeyCode]: number }
local QUIT = { [K.ButtonB] = true, [K.Backspace] = true }
local BACK = { [K.S] = true, [K.Down] = true, [K.DPadDown] = true } -- назад: держать, случайное касание не сводит с дорожки
local HOLD = 0.35
local EARLY = 0.18 -- нажато чуть раньше, чем можно: сыграет, как только станет можно
local SWIPE = 26 -- столько точек экрана провёл пальцем, и это смена ряда или прыжок

local now: any = nil

---------------------------------------------------------------------------
-- Связь с сервером
---------------------------------------------------------------------------
-- Посылки уходят по одной. Не дошла, пробуем ещё; связи нет совсем или сервер игру не признал: она заканчивается.
local function send(d: any)
	if d.sending then
		return
	end
	d.sending = true
	local fails = 0
	while d.queue[1] and not d.lost do
		local e = d.queue[1]
		local r = Net.Request("Mill.Play", e.b)
		if r.ok then
			table.remove(d.queue, 1)
			fails = 0
			-- Отсюда счётчик растёт дальше: что было у сервера и что с тех пор собрано.
			d.base, d.based, d.sure = r.data.speed, d.t, e.gain
		else
			fails += 1
			if r.code == "Late" or fails == 5 then
				d.lost = r.code
			else
				task.wait(0.5)
			end
		end
	end
	d.sending = false
end

local function report(d: any)
	table.insert(d.queue, { b = Rules.pack(d.ms, d.moves), gain = d.play.gain })
	d.moves, d.sentAt = {}, d.t
	task.spawn(send, d)
end

---------------------------------------------------------------------------
-- Нажатия
---------------------------------------------------------------------------
local function want(d: any, move: number)
	if #d.wants < 2 then
		table.insert(d.wants, { move = move, till = d.t + EARLY })
	end
end

-- Проверкам: нажать, как игрок. -1 и 1 ряд, 0 прыжок.
function Mill.press(move: number)
	if now then
		want(now, move)
	end
end
function Mill.playing(): any
	return now
end

local function listen(d: any): { RBXScriptConnection }
	local tilted, raised = false, false
	local finger: InputObject? = nil
	local from, moved, began = Vector2.zero, false, 0
	local function at(input: InputObject): Vector2
		return Vector2.new(input.Position.X, input.Position.Y)
	end
	return {
		UserInputService.InputBegan:Connect(function(input: InputObject)
			if UserInputService:GetFocusedTextBox() then
				return
			elseif MOVE[input.KeyCode] then
				want(d, MOVE[input.KeyCode])
			elseif QUIT[input.KeyCode] then
				d.hud.choice = "stop"
			elseif BACK[input.KeyCode] then
				d.held = d.clock
			end
		end),
		UserInputService.InputEnded:Connect(function(input: InputObject)
			if BACK[input.KeyCode] then
				d.held = nil
			elseif finger and (input == finger or input.UserInputType == Enum.UserInputType.MouseButton1 and finger.UserInputType == input.UserInputType) then
				finger = nil
				-- Не провёл, а нажал: по краям ряд, посередине прыжок.
				if not moved and d.clock - began < 0.4 then
					local x = at(input).X / math.max(1, Env.view().X)
					want(d, if x < 0.38 then -1 elseif x > 0.62 then 1 else 0)
				end
			end
		end),
		UserInputService.InputChanged:Connect(function(input: InputObject)
			if input.KeyCode == K.Thumbstick1 then
				-- Наклон стика это одно нажатие, пока его не отпустят.
				local x, y = input.Position.X, input.Position.Y
				if math.abs(x) > 0.6 and not tilted then
					tilted = true
					want(d, if x > 0 then 1 else -1)
				elseif math.abs(x) < 0.35 then
					tilted = false
				end
				if y > 0.7 and not raised then
					raised = true
					want(d, 0)
				elseif y < 0.4 then
					raised = false
				end
			elseif finger and (input == finger or input.UserInputType == Enum.UserInputType.MouseMovement and finger.UserInputType == Enum.UserInputType.MouseButton1) then
				local way = at(input) - from
				if math.max(math.abs(way.X), math.abs(way.Y)) > SWIPE then
					if math.abs(way.X) > math.abs(way.Y) then
						want(d, if way.X > 0 then 1 else -1)
					elseif way.Y < 0 then
						want(d, 0)
					end
					moved, from = true, at(input) -- палец можно не отрывать: следующий ряд от этой точки
				end
			end
		end),
		d.hud.back.InputBegan:Connect(function(input: InputObject)
			if input.UserInputType == Enum.UserInputType.Touch or input.UserInputType == Enum.UserInputType.MouseButton1 then
				finger, from, moved, began = input, at(input), false, d.clock
			end
		end),
	}
end

---------------------------------------------------------------------------
-- Ход
---------------------------------------------------------------------------
-- Первый раз: сначала ряд, перед первым комом прыжок. Подсказка уходит, когда игрок сделал сам.
local function teach(d: any)
	local play = d.play
	if d.teach == "side" and (play.turned > 0 or d.t > 12) then
		d.teach = "wait"
		d.hud:hint(nil)
	elseif d.teach == "side" and d.t > 1.2 then
		d.hud:hint("side")
	elseif d.teach == "wait" and d.t > 5 then
		for i = play.next, #play.items do
			local item = play.items[i]
			if item.at - d.t > 1.3 then
				break
			elseif item.kind == "snow" then
				d.teach = "jump"
				d.hud:hint("jump")
				break
			end
		end
	elseif d.teach == "jump" and play.jumped > 0 then
		d.teach = nil
		d.hud:hint(nil)
		State.data.settings.l_mill = true
		task.spawn(Net.Request, "Setting", "l_mill", true)
	end
end

local function step(d: any, dt: number)
	d.clock += dt
	d.t += dt
	-- Сервер получает время в целых миллисекундах, поэтому и здесь оно такое же.
	d.ms = math.floor(d.t * 1000)
	local t, out = d.ms / 1000, {} :: { any }
	local play = d.play
	while d.wants[1] do
		local w = d.wants[1]
		if #d.moves < Rules.MOST and Rules.move(play, t, w.move, out) then
			table.insert(d.moves, { d.ms, w.move })
			if w.move == 0 then
				d.scene:jump()
			else
				d.scene:turn(w.move)
			end
		elseif d.t < w.till and (w.move == 0 or Rules.can(play, t + EARLY, w.move)) then
			break -- подождёт
		end
		table.remove(d.wants, 1)
	end
	Rules.step(play, t, out)
	for _, event in out do
		if event.kind == "hit" then
			d.scene:hit(event)
		else
			d.flight += event.gain
			d.scene:take(event)
		end
		d.hud:streak(play.streak)
	end
	d.scene:step(dt, t, play)
	if d.teach then
		teach(d)
	end
	local rate = d.rate()
	d.hud:set(d.base + rate * (Balance.MILL_TRAIN * (d.t - d.based) + play.gain - d.sure - d.flight), State.data.world)
	d.hud:step(dt)
	-- Набрал на следующий мир прямо на дорожке.
	if State.data.world > d.world then
		d.world = State.data.world
		local zone = Zones.list[d.world]
		d.hud:card(L.t("z_" .. zone.id), L.t("mill_open"), zone)
		d.scene:cheer(3)
		Sound.play("win")
	end
	if d.t - d.sentAt >= Rules.EVERY or #d.moves >= Rules.MOST - 4 then
		report(d)
	end
end

-- Сколько «Скорости» в секунду даёт команда без множителя за бег.
local function rate(): number
	local p = Env.player
	return ((p:GetAttribute("Rate") :: number?) or 0) / (if p:GetAttribute("Training") then Balance.MILL_TRAIN else Balance.PASSIVE)
end

local function begin(seed: number): any
	local data = State.data
	local speed = (Env.player:GetAttribute("Speed") :: number?) or data.speed
	local worlds = {}
	for i = 1, math.max(1, data.world) do
		table.insert(worlds, i)
	end
	local d: any = {
		play = Rules.new(seed), t = 0, ms = 0, clock = 0, wants = {}, moves = {}, queue = {}, sentAt = 0, flight = 0, sure = 0, base = speed, based = 0, rate = rate, world = data.world,
		teach = if data.settings.l_mill then nil else "side",
	}
	d.hud = MillHud.begin(speed)
	d.scene = MillScene.begin({ tier = data.tread, worlds = worlds, team = Party.parse(Env.player:GetAttribute("Team") :: string?) })
	d.scene.aim = d.hud.aim
	d.scene.onArrive = function(fly: any)
		d.flight = math.max(0, d.flight - fly.gain)
		d.hud:arrive(fly.gain * rate(), fly.kind == "gold")
	end
	d.scene.onWorld = function(zone: any)
		if d.t > 5 then
			d.hud:card(L.t("z_" .. zone.id), L.t("mill_faster"), zone)
		end
	end
	return d
end

-- Возвращается, когда игрок снова в лагере.
function Mill.start()
	local char = Env.player.Character
	local hum = char and char:FindFirstChildOfClass("Humanoid")
	if Hud.training or not hum then
		return
	end
	Hud.training, Hud.milling = true, true
	local info = Hud.ask("Mill.Start")
	if not info then
		Hud.training, Hud.milling = false, false
		return
	end
	local was = false
	local hidden: { ScreenGui } = {}
	local links: { RBXScriptConnection } = {}
	Hud.fade(function()
		was = Hud.quiet(true)
		for _, gui in Env.gui:GetChildren() do
			if gui:IsA("ScreenGui") and gui.Enabled and gui.Name ~= "Mill" and gui.Name ~= "Cover" then
				gui.Enabled = false
				table.insert(hidden, gui)
			end
		end
		local ok, err = pcall(function()
			now = begin(info.seed)
			links = listen(now)
		end)
		if not ok then
			warn(err)
		end
	end)
	local ok, err = pcall(function()
		local d = now
		while d and not d.lost and not d.hud.choice do
			local dt = math.min(task.wait(), 0.1)
			if Env.player.Character ~= char or hum.Health <= 0 or d.held and d.clock - d.held > HOLD then
				break
			end
			step(d, dt)
		end
	end)
	if not ok then
		warn(err)
	end
	local d = now
	if d then
		-- Последнее собранное тоже засчитывается.
		report(d)
		task.spawn(function()
			while d.queue[1] and not d.lost do
				task.wait()
			end
			Net.Request("Mill.Stop")
		end)
	end
	Hud.fade(function()
		now = nil
		if d then
			pcall(d.scene.destroy, d.scene)
			d.hud:destroy()
		end
		for _, link in links do
			link:Disconnect()
		end
		for _, gui in hidden do
			gui.Enabled = true
		end
		Hud.quiet(was)
		Hud.training, Hud.milling = false, false
		if Hud.leaveMill then
			Hud.leaveMill()
		end
	end)
	if d and d.lost and d.lost ~= "Late" then
		Hud.fail("Mill.Play", d.lost)
	elseif d and d.play.gain > 0 then
		Hud.toast(L.t("mill_got", L.num(d.play.gain * rate())))
	end
end

return Mill
