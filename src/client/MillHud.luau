--!strict
-- Экран игры на дорожке: счётчик «Скорости», куда летят лапки, множитель серии сбоку, кнопка «Стоп» и подсказка первого раза.
-- Время и счёт ведёт Mill.luau, здесь только то, что видно.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shared = ReplicatedStorage:WaitForChild("Shared")
local Zones = require(Shared:WaitForChild("Zones"))
local Rules = require(Shared:WaitForChild("Mill"))
local Env = require(script.Parent.Env)
local Ui = require(script.Parent.Ui)
local L = require(script.Parent.L10n)
local Sound = require(script.Parent.Sound)
local Controls = require(script.Parent.Controls)

local C, V2 = Ui.C, Vector2.new
local LEFT = Enum.TextXAlignment.Left
local HEAT = { [1] = Ui.WHITE, [1.5] = C.green, [2] = C.yellow, [3] = C.pink } :: { [number]: Color3 } -- те же цвета, что у полос ленты
local BIG = 60 -- размер числа «Скорости»
local WIDE = 300 -- полоса до следующего мира
-- Что нарисовано на клавишах: левый ряд, правый, прыжок.
local CAPS = { keys = { "A", "D", "Space" }, pad = { "LB", "RB", "A" } } :: { [string]: { string } }

local H = {}
H.__index = H

local screen: { Frame }? = nil
local function near(rate: number, dt: number): number
	return 1 - math.exp(-rate * dt)
end

-- speed: с каким числом пришёл.
function H.begin(speed: number): any
	local layer, safe
	if screen then
		layer, safe = screen[1], screen[2]
	else
		layer, safe = Ui.screen("Mill", 2)
		screen = { layer, safe }
	end
	safe.ZIndex = 3
	local view = Env.view()
	local s = (layer:FindFirstChildOfClass("UIScale") :: UIScale).Scale
	local large = if s < 0.7 then 1.25 else 1 -- на телефоне крупнее
	local e: any = setmetatable({ shown = speed, target = speed, bump = 0, sum = 0, sumAge = 9, mult = 1, fill = 0, pulse = 0, clock = 0, large = large, choice = nil }, H)
	e.root = Ui.box(layer, UDim2.new(), UDim2.fromScale(1, 1))
	e.safe = Ui.box(safe, UDim2.new(), UDim2.fromScale(1, 1))
	-- Палец и мышь ловит весь экран, кнопка «Стоп» лежит выше.
	e.back = Ui.new("TextButton", { Name = "Field", BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1), Text = "", AutoButtonColor = false, Selectable = false }, e.root) :: TextButton

	-- Слева сверху «Скорость» и сколько её нужно до следующего мира: ради этого и бегут.
	local score = Ui.box(e.safe, UDim2.fromOffset(16, -6), UDim2.fromOffset(460, 120))
	Ui.scale(score, large)
	e.bolt = Ui.pic(score, "bolt", UDim2.fromOffset(32, 34), UDim2.fromOffset(64, 64), nil, V2(0.5, 0.5))
	e.speed = Ui.text(score, L.num(speed), UDim2.fromOffset(70, 34), UDim2.fromOffset(380, 68), BIG, { align = LEFT, over = true, anchor = V2(0, 0.5) })
	e.speedScale = Ui.scale(e.speed)
	e.plus = Ui.text(score, "", UDim2.fromOffset(70, 34), UDim2.fromOffset(260, 44), 34, { align = LEFT, over = true, color = C.yellow, anchor = V2(0, 0.5) })
	e.goal, e.goalFill = Ui.bar(score, UDim2.fromOffset(6, 72), UDim2.fromOffset(WIDE, 28), C.green)
	e.goalText = Ui.text(e.goal, "", UDim2.fromOffset(6, 0), UDim2.new(1, -12, 1, 0), 19, { over = true })
	-- Центр молнии в долях экрана: туда летят лапки.
	e.aim = V2((16 + 32 * large) * s / view.X, (safe.Position.Y.Offset - 6 + 34 * large) * s / view.Y)

	-- Справа множитель серии и сколько осталось до следующей ступени.
	local side = Ui.box(e.safe, UDim2.new(1, -22, 0.4, 0), UDim2.fromOffset(230, 190), V2(1, 0.5))
	Ui.scale(side, large)
	e.side = side
	e.times = Ui.text(side, "×1", UDim2.fromScale(0.5, 0.42), UDim2.fromOffset(230, 140), 94, { over = true, anchor = V2(0.5, 0.5) })
	e.timesScale = Ui.scale(e.times)
	e.streakBar, e.streakFill = Ui.bar(side, UDim2.new(0.5, 0, 0, 142), UDim2.fromOffset(170, 20), C.green, V2(0.5, 0))
	Ui.new("UIStroke", { Thickness = 3, Color = Ui.WHITE, ApplyStrokeMode = Enum.ApplyStrokeMode.Border }, e.streakBar)

	local function stop()
		e.choice = "stop"
	end
	local quit = Ui.button(e.safe, L.t("stop"), UDim2.new(1, -20, 0, -2), UDim2.fromOffset(132 * large, 56 * large), C.slate, stop, { anchor = V2(1, 0), px = 26 * large })
	quit.frame.Name = "Stop"
	if Controls.device() == "pad" then
		Ui.tag(quit.frame, "B", UDim2.fromScale(0, 0), 19, Ui.WHITE, V2(0.5, 0.4))
	end
	e:set(speed, 0)
	e:streak(0)
	return e
end

---------------------------------------------------------------------------
-- Числа
---------------------------------------------------------------------------
-- Долетело до счётчика: число подпрыгивает, рядом копится прибавка.
function H.arrive(e: any, gain: number, gold: boolean)
	e.bump = math.min(1, e.bump + (if gold then 1 else 0.45))
	e.sum = if e.sumAge > 0.9 then gain else e.sum + gain
	e.sumAge = 0
	e.plus.Text = "+" .. L.num(math.max(1, e.sum))
end

-- Серия: число, цвет и полоса до следующей ступени.
function H.streak(e: any, n: number)
	local mult = Rules.mult(n)
	local from, to = 0, nil :: number?
	for _, step in Rules.LADDER do
		if n >= step[1] then
			from = step[1]
		elseif not to then
			to = step[1]
		end
	end
	e.fill = if to then (n - from) / (to - from) else 1
	if mult ~= e.mult then
		e.pulse = if mult > e.mult then 1 else -1
		e.mult = mult
		e.times.Text = "×" .. L.num(mult)
	end
	local color = HEAT[mult] or Ui.WHITE
	e.times.TextColor3 = color
	e.streakFill.BackgroundColor3 = if to then HEAT[Rules.mult(to)] or color else color
end

local function hint(e: any, name: string?)
	if e.hinted == name then
		return
	end
	e.hinted = name
	if e.note then
		e.note:Destroy()
		e.note = nil
	end
	if not name then
		return
	end
	-- Клавиши нарисованы там, куда бежать: слева, справа, посередине. На телефоне вместо них стрелки.
	local caps = CAPS[Controls.device()]
	local box = Ui.box(e.root, UDim2.fromScale(0.5, 1), UDim2.fromOffset(700, 200), V2(0.5, 1))
	Ui.scale(box, e.large)
	e.note = box
	e.keys = {}
	local text = L.t(if name == "side" then (if caps then "mill_side" else "mill_side_touch") else (if caps then "mill_jump" else "mill_jump_touch"))
	local plank = Ui.panel(box, UDim2.new(0.5, 0, 1, -22), UDim2.fromOffset(Ui.wide(text, 28) + 52, 58), C.yellow, V2(0.5, 1))
	Ui.text(plank, text, UDim2.new(), UDim2.new(1, 0, 1, -6), 28, { color = Ui.INK })
	local jump = Ui.wide(text, 28) / 2 + 26 -- клавиша прыжка стоит слева от слов: над ними она закрыла бы ноги
	for i, x in (if name == "side" then { -1, 1 } else { 0 }) :: { number } do
		local cap = if caps then caps[if x == 0 then 3 elseif x < 0 then 1 else 2] else nil
		local w = if cap then math.max(82, Ui.wide(cap, 32) + 44) else 82
		local f = Ui.panel(box, UDim2.new(0.5, 0, 1, 0), UDim2.fromOffset(w, 82), Ui.WHITE, V2(0.5, 0.5), "card")
		if cap then
			Ui.text(f, cap, UDim2.new(), UDim2.new(1, 0, 1, -7), 32, { color = Ui.INK })
		else
			Ui.pic(f, "arrow", UDim2.new(0.5, 0, 0.5, -3), UDim2.fromOffset(46, 46), C.blue, V2(0.5, 0.5)).Rotation = if x == 0 then -90 elseif x < 0 then 180 else 0
		end
		e.keys[i] = { f = f, x = x, at = if x == 0 then V2(-jump - w / 2 - 6, -52) else V2(x * 190, -140) }
	end
end
H.hint = hint

-- Карточка сверху посередине: новый мир за спиной и новый темп, открытый мир.
function H.card(e: any, text: string, sub: string, zone: any)
	if e.board then
		e.board:Destroy()
	end
	local f = Ui.panel(e.safe, UDim2.new(0.5, 0, 0, -160), UDim2.fromOffset(math.max(Ui.wide(text, 36), Ui.wide(sub, 22)) + 150, 84), Ui.EGG["egg_" .. zone.id] or C.blue, V2(0.5, 0))
	f.Name = "World"
	Ui.sticker(f, "w_" .. zone.id, UDim2.fromOffset(58, 38), UDim2.fromOffset(120, 120)).Rotation = -6
	Ui.text(f, text, UDim2.fromOffset(118, 6), UDim2.new(1, -130, 0, 42), 36, { align = LEFT })
	Ui.text(f, sub, UDim2.fromOffset(118, 46), UDim2.new(1, -130, 0, 26), 22, { align = LEFT, color = C.yellow })
	e.board = f
	Ui.tween(f, 0.35, { Position = UDim2.new(0.5, 0, 0, 0) })
	task.delay(2.2, function()
		if f.Parent then
			Ui.tween(f, 0.25, { Position = UDim2.new(0.5, 0, 0, -200) }, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
			task.wait(0.3)
			f:Destroy()
		end
	end)
end

-- value: сколько «Скорости» должно быть на счётчике.
function H.set(e: any, value: number, world: number)
	e.target = math.max(e.target, value)
	local zone = Zones.list[world + 1]
	e.goal.Visible = zone ~= nil and world > 0
	e.zone = zone
end

function H.step(e: any, dt: number)
	e.clock += dt
	e.shown += (e.target - e.shown) * near(9, dt)
	if e.target - e.shown < 0.6 then
		e.shown = e.target
	end
	e.speed.Text = L.num(e.shown)
	e.bump = math.max(0, e.bump - dt * 4)
	local up = e.bump * e.bump
	e.speedScale.Scale = 1 + 0.16 * up
	e.speed.TextColor3 = Ui.WHITE:Lerp(C.yellow, e.bump)
	e.bolt.Size, e.bolt.Rotation = UDim2.fromOffset(64 + 16 * up, 64 + 16 * up), -10 * up
	e.sumAge += dt
	local fade = math.clamp((e.sumAge - 0.7) / 0.3, 0, 1)
	e.plus.Visible = fade < 1
	e.plus.TextTransparency = fade;
	(e.plus:FindFirstChildOfClass("UIStroke") :: UIStroke).Transparency = fade
	e.plus.Position = UDim2.fromOffset(70 + Ui.wide(e.speed.Text, BIG) * e.speedScale.Scale + 14, 34 - 10 * fade)
	if e.zone then
		e.goalFill.Size = UDim2.fromScale(math.clamp(e.shown / e.zone.need, 0.02, 1), 1)
		e.goalText.Text = `{L.t("z_" .. e.zone.id)}  {L.t("world_have", L.num(e.shown), L.num(e.zone.need))}`
		e.goalText.TextSize = Ui.fitpx(e.goalText.Text, WIDE - 16, 19, true)
	end
	-- Ступень вверх: число раздувается и садится; споткнулся: сжимается и дрожит.
	e.pulse *= math.exp(-dt * 6)
	local rest = 0.72 + 0.14 * (e.mult - 1)
	e.timesScale.Scale = rest + (if e.pulse > 0 then 0.9 * e.pulse else 0.3 * e.pulse)
	e.times.Rotation = -5 + (if e.pulse < 0 then 14 * e.pulse * math.sin(e.clock * 46) else 10 * e.pulse)
	local size = e.streakFill.Size.X.Scale
	e.streakFill.Size = UDim2.fromScale(size + (e.fill - size) * near(16, dt), 1)
	if e.keys and e.note then
		for _, k in e.keys do
			local beat = math.abs(math.sin(e.clock * 4))
			k.f.Position = UDim2.new(0.5, k.at.X + k.x * 12 * beat, 1, k.at.Y - (if k.x == 0 then 14 * beat else 0))
		end
	end
end

function H.destroy(e: any)
	e.root:Destroy()
	e.safe:Destroy()
end

return H
