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
local WIDE = 360 -- полоса до следующего мира
-- Что нарисовано на клавишах: левый ряд, правый, прыжок.
local CAPS = { keys = { "A", "D", "Space" }, pad = { "LB", "RB", "A" } } :: { [string]: { string } }

local H = {}
H.__index = H

local screen: { Frame }? = nil
local function near(rate: number, dt: number): number
	return 1 - math.exp(-rate * dt)
end

-- speed: с каким числом пришёл, record: лучшая серия за всё время.
function H.begin(speed: number, record: number): any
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
	local large = if Ui.phone() then 1.25 else 1 -- на телефоне крупнее
	local e: any = setmetatable({ shown = speed, target = speed, bump = 0, sum = 0, sumAge = 9, mult = 1, record = record, lostAt = -9, fill = 0, pulse = 0, clock = 0, large = large, choice = nil, press = nil :: any }, H)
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
	e.goal, e.goalFill = Ui.bar(score, UDim2.fromOffset(6, 72), UDim2.fromOffset(WIDE, 32), C.green)
	e.goalText = Ui.text(e.goal, "", UDim2.fromOffset(6, 0), UDim2.new(1, -12, 1, 0), 22, { over = true })
	-- Центр молнии в долях экрана: туда летят лапки.
	e.aim = V2((16 + 32 * large) * s / view.X, (safe.Position.Y.Offset - 6 + 34 * large) * s / view.Y)

	-- Справа множитель, полоса до следующей ступени, серия и рекорд. Тёмная плашка: число читается и на снегу, и на звере. Пока серии нет, нет и плашки.
	local side = Ui.panel(e.safe, UDim2.new(1, -20, 0.36, 0), UDim2.fromOffset(196, 186), Ui.INK, V2(1, 0.5), "card")
	e.side, e.sideScale = side, Ui.scale(side, large)
	side.Visible = false
	e.times = Ui.text(side, "×1", UDim2.new(0.5, 0, 0, 56), UDim2.fromOffset(230, 110), 88, { over = true, anchor = V2(0.5, 0.5) })
	e.timesScale = Ui.scale(e.times)
	e.streakBar, e.streakFill = Ui.bar(side, UDim2.new(0.5, 0, 0, 104), UDim2.fromOffset(156, 18), C.green, V2(0.5, 0))
	Ui.new("UIStroke", { Thickness = 3, Color = Ui.WHITE, ApplyStrokeMode = Enum.ApplyStrokeMode.Border }, e.streakBar)
	e.count = Ui.text(side, "", UDim2.fromOffset(8, 124), UDim2.new(1, -16, 0, 30), 24)
	e.most = Ui.text(side, "", UDim2.fromOffset(8, 150), UDim2.new(1, -16, 0, 24), 18)

	local function stop()
		e.choice = "stop"
	end
	local quit = Ui.button(e.safe, L.t("stop"), UDim2.new(1, -20, 0, -2), UDim2.fromOffset(132 * large, 56 * large), C.slate, stop, { anchor = V2(1, 0), px = 26 * large })
	quit.frame.Name = "Stop"
	if Controls.device() == "pad" then
		Ui.tag(quit.frame, "B", UDim2.fromScale(0, 0), 19, Ui.WHITE, V2(0.5, 0.4))
	end
	-- На телефоне те же стрелки, что в заезде.
	if Controls.device() == "touch" or Env.test and Ui.phone() then
		for _, pad in { { -1, 0, 184, 180 }, { 1, 0, 360, 0 }, { 0, 1, -26, -90 } } do
			local b = Ui.button(e.root, "", UDim2.new(pad[2], pad[3], 1, -24), UDim2.fromOffset(158, 158), C.blue, function()
				e.press(pad[1])
			end, { anchor = V2(1, 1), pic = "octo", press = true })
			b.frame.Name = "Pad"
			Ui.pic(b.frame, "arrow", UDim2.fromScale(0.5, 0.46), UDim2.fromScale(0.58, 0.58), nil, V2(0.5, 0.5)).Rotation = pad[4]
		end
	end
	e:set(speed, 0)
	e:streak(0, 0)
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
	e.plus.Text = "+" .. L.num(if e.sum < 1000 then math.max(1, math.floor(e.sum + 0.5)) else e.sum) -- без дробей: читают на бегу
end

-- Серия: число, цвет и полоса до следующей ступени. best: лучшая в этой игре.
function H.streak(e: any, n: number, best: number)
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
	if n == 0 and e.n and e.n > 0 then
		e.lostAt = e.clock
	end
	e.n = n
	local most = math.max(e.record, best)
	e.count.Text = L.t("mill_streak", n)
	e.most.Text = L.t("mill_record", most)
	e.most.TextColor3 = if n > 0 and n == most then C.yellow else Ui.DIM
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
	-- catch: только слова. left, right: стрелка с той стороны, куда бежать, на ней клавиша. jump: клавиша прыжка, на телефоне стрелка вверх.
	local caps = CAPS[Controls.device()]
	local box = Ui.box(e.root, UDim2.fromScale(0.5, 1), UDim2.fromOffset(700, 200), V2(0.5, 1))
	Ui.scale(box, e.large)
	e.note = box
	e.key = nil
	local text = L.t("mill_" .. name)
	local plank = Ui.panel(box, UDim2.new(0.5, 0, 1, -22), UDim2.fromOffset(Ui.wide(text, 28) + 52, 58), C.yellow, V2(0.5, 1))
	Ui.text(plank, text, UDim2.new(), UDim2.new(1, 0, 1, -6), 28, { color = Ui.INK })
	local jump = Ui.wide(text, 28) / 2 + 26 -- клавиша прыжка стоит слева от слов: над ними она закрыла бы ноги
	if name == "catch" then
		return
	end
	local x = if name == "left" then -1 elseif name == "right" then 1 else 0
	local cap = if caps then caps[if x == 0 then 3 elseif x < 0 then 1 else 2] else nil
	local w = if cap and x == 0 then math.max(82, Ui.wide(cap, 32) + 44) else 88
	local f = Ui.panel(box, UDim2.new(0.5, 0, 1, 0), UDim2.fromOffset(w, 88), Ui.WHITE, V2(0.5, 0.5), "card")
	if cap and x == 0 then
		Ui.text(f, cap, UDim2.new(), UDim2.new(1, 0, 1, -7), 32, { color = Ui.INK })
	else
		Ui.pic(f, "arrow", UDim2.new(0.5, 0, 0.5, -3), UDim2.fromOffset(52, 52), C.blue, V2(0.5, 0.5)).Rotation = if x == 0 then -90 elseif x < 0 then 180 else 0
		if cap then
			Ui.tag(f, cap, UDim2.fromScale(0.5, 0), 26, C.yellow, V2(0.5, 0.6))
		end
	end
	e.key = { f = f, x = x, at = if x == 0 then V2(-jump - w / 2 - 6, -52) else V2(x * 200, -150) }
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
		e.goalText.Text = L.t("world_next", L.t("z_" .. e.zone.id), L.num(e.shown), L.num(e.zone.need))
		e.goalText.TextSize = Ui.fitpx(e.goalText.Text, WIDE - 16, 22, true)
	end
	-- Ступень вверх: число раздувается и садится; споткнулся: сжимается и дрожит.
	e.pulse *= math.exp(-dt * 6)
	local rest = 0.72 + 0.14 * (e.mult - 1)
	e.timesScale.Scale = rest + (if e.pulse > 0 then 0.9 * e.pulse else 0.3 * e.pulse)
	e.times.Rotation = -5 + (if e.pulse < 0 then 14 * e.pulse * math.sin(e.clock * 46) else 10 * e.pulse)
	local size = e.streakFill.Size.X.Scale
	e.streakFill.Size = UDim2.fromScale(size + (e.fill - size) * near(16, dt), 1)
	-- Плашка серии выскакивает с первой лапкой, а после удара висит ещё полсекунды: видно, что пропало.
	local show = e.n > 0 or e.clock - e.lostAt < 0.6
	e.pop = if show then (e.pop or 0) + (1 - (e.pop or 0)) * near(14, dt) else math.max(0, (e.pop or 0) - dt * 6)
	e.side.Visible, e.sideScale.Scale = e.pop > 0.02, e.large * math.max(0.02, e.pop)
	local k = e.key
	if k and e.note then
		local beat = math.abs(math.sin(e.clock * 4))
		k.f.Position = UDim2.new(0.5, k.at.X + k.x * 16 * beat, 1, k.at.Y - (if k.x == 0 then 14 * beat else 0))
	end
end

function H.destroy(e: any)
	e.root:Destroy()
	e.safe:Destroy()
end

return H
