--!strict
-- Экран тренировки: таблички на верёвках, метры и уровень, первая подсказка, лист с итогом.
-- Время и счёт ведёт Drill.luau, здесь только то, что видно и по чему попал палец.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local GuiService = game:GetService("GuiService")
local Workspace = game:GetService("Workspace")
local Shared = ReplicatedStorage:WaitForChild("Shared")
local PetData = require(Shared:WaitForChild("PetData"))
local Rules = require(Shared:WaitForChild("Drill"))
local Products = require(Shared:WaitForChild("Products"))
local Env = require(script.Parent.Env)
local Ui = require(script.Parent.Ui)
local L = require(script.Parent.L10n)
local Hud = require(script.Parent.Hud)
local Sound = require(script.Parent.Sound)
local PetIcon = require(script.Parent.PetIcon)
local State = require(script.Parent.State)
local Controls = require(script.Parent.Controls)

local C, V2 = Ui.C, Vector2.new
local LEFT, RIGHT = Enum.TextXAlignment.Left, Enum.TextXAlignment.Right
local FAR = 64 -- размер числа метров
local FINGER = 96 -- меньшая сторона цели в пикселях экрана
-- Табличка по ступеням лесенки: чем больше множитель, тем горячее цвет и крупнее число.
local STEP = { { C.cyan, 50 }, { C.blue, 56 }, { C.leaf, 60 }, { C.orange, 66 }, { C.pink, 72 }, { C.violet, 80 }, { C.red, 90 } } :: { { any } }

-- Что нарисовано на клавишах: рывок, левая и правая табличка, помощь за Robux.
local CAPS = { keys = { tap = "Space", [-1] = "A", [1] = "D", pay = "E" }, pad = { tap = "A", [-1] = "LB", [1] = "RB", pay = "Y" } } :: { [string]: { [any]: string } }

type Rope = { f: Frame, side: number, cut: number? } -- cut: сколько секунд назад порвалась
export type Board = {
	f: ImageLabel, color: Color3, w: number, h: number, big: number, ropes: { Rope }, side: number, row: number, age: number, stay: number, old: number, phase: number,
	at: Vector2, tilt: number, turn: number, v: Vector2, state: "hang" | "fall" | "fly", fly: number, from: Vector2, size: UIScale,
	mult: number, index: number, help: string?, hit: (() -> ())?,
}

local H = {}
H.__index = H

local function soft(u: number): number
	u = math.clamp(u, 0, 1)
	return u * u * (3 - 2 * u)
end

local screen: { Frame }? = nil
-- Экран в точках доски и масштаб точки.
local function view(): (number, number, number)
	local v = Env.view()
	local s = ((screen :: { Frame })[1]:FindFirstChildOfClass("UIScale") :: UIScale).Scale
	return v.X / s, v.Y / s, s
end
-- На телефоне доски и числа крупнее.
local function large(): number
	local _, _, s = view()
	return if s < 0.7 then 1.25 else 1
end

function H.begin(info: any): any
	local layer, safe
	if screen then
		layer, safe = screen[1], screen[2]
	else
		layer, safe = Ui.screen("Drill", 2)
		screen = { layer, safe }
	end
	local e: any = setmetatable({
		info = info, boards = {}, chips = {}, pops = {}, popped = 0, t = 0, meters = 0, shown = -1, level = PetData.level(info.x), bar = 0, bump = 0,
	}, H)
	e.root = Ui.box(layer, UDim2.new(), UDim2.fromScale(1, 1))
	e.safe = Ui.box(safe, UDim2.new(), UDim2.fromScale(1, 1))
	-- Сверху только полоса времени: там голова зверя.
	local back, fill = Ui.bar(e.safe, UDim2.new(0.5, 0, 0, 4), UDim2.fromOffset(340, 18), C.yellow, V2(0.5, 0))
	Ui.new("UIStroke", { Thickness = 3, Color = Ui.WHITE, ApplyStrokeMode = Enum.ApplyStrokeMode.Border }, back)
	fill.AnchorPoint, fill.Position = V2(0.5, 0), UDim2.fromScale(0.5, 0)
	e.time = fill
	-- Крест стоит в полосе Roblox у правого края, где кончается вырез экрана: там его не заденут, когда бьют по табличкам.
	-- Сначала он раскрывается в «В лагерь», уводит второе нажатие.
	safe.ZIndex = 2
	local asked, k = -9, if large() > 1 then 1.6 else 1 -- на телефоне крест под палец
	local quit: Ui.Button, cross: ImageLabel
	e.leave = function()
		if not e.safe.Visible then
			return
		end
		if os.clock() - asked < 3 then
			e.choice = "quit"
			return
		end
		asked = os.clock()
		quit.label.Text, cross.Visible = L.t("camp"), false
		quit.frame.Size = UDim2.fromOffset(150 * k, 46 * k)
		task.delay(3, function()
			quit.label.Text, cross.Visible = "", true
			quit.frame.Size = UDim2.fromOffset(54 * k, 46 * k)
		end)
	end
	quit = Ui.button(e.safe, "", UDim2.new(), UDim2.fromOffset(54 * k, 46 * k), C.slate, e.leave, { anchor = V2(1, 0.5), px = 23 * k })
	e.quit = quit.frame
	cross = Ui.pic(quit.frame, "cross", UDim2.new(0.5, 0, 0.5, -2), UDim2.fromOffset(24 * k, 24 * k), nil, V2(0.5, 0.5))
	-- Снизу посередине: метры с ближайшей целью, рядом зверь и сколько ему до следующего уровня.
	local foot = Ui.box(e.root, UDim2.new(0.5, 0, 1, -18), UDim2.fromOffset(640, 92), V2(0.5, 1))
	e.gauge = foot
	Ui.scale(foot, large())
	e.far = Ui.text(foot, "", UDim2.new(), UDim2.fromOffset(280, 66), FAR, { align = LEFT, over = true })
	e.sub = Ui.text(foot, "", UDim2.fromOffset(2, 62), UDim2.fromOffset(330, 34), 30, { align = LEFT, over = true })
	e.treat = Ui.sticker(foot, "treat", UDim2.fromOffset(-46, 62), UDim2.fromOffset(84, 84))
	e.treat.Rotation = -8
	e.lvBar = select(2, Ui.bar(foot, UDim2.new(1, 0, 0, 52), UDim2.fromOffset(270, 24), C.yellow, V2(1, 0)))
	Ui.new("UIStroke", { Thickness = 3, Color = Ui.WHITE, ApplyStrokeMode = Enum.ApplyStrokeMode.Border }, e.lvBar.Parent.Parent)
	PetIcon.pet(foot, info.s, info.m, UDim2.fromOffset(332, 34), UDim2.fromOffset(136, 136))
	e.lv = Ui.text(foot, "", UDim2.fromOffset(398, 6), UDim2.fromOffset(240, 40), 34, { align = LEFT, over = true })
	e.lvScale = Ui.scale(e.lv)
	-- Одна кнопка на весь экран, выше табличек: она сама решает, попал палец в доску или мимо.
	e.back = Ui.new("TextButton", { BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1), Text = "", AutoButtonColor = false, ZIndex = 4 }, e.root) :: TextButton
	for i = 1, 6 do
		local label = Ui.text(e.root, "", UDim2.new(), UDim2.fromOffset(400, 90), 30, { anchor = V2(0.5, 0.5), over = true })
		label.Visible, label.ZIndex = false, 4 -- щепки летят под числом
		e.pops[i] = { f = label, stroke = label:FindFirstChildOfClass("UIStroke"), t = 9, at = V2(), big = 1, px = 60, beat = 0, sum = 0, count = 0 }
	end
	-- Цены спрашиваем заранее: к одиннадцатой секунде они уже известны.
	for _, help in Rules.HELP do
		if Hud.sold(help.key) then
			Hud.price(help.key, Ui.new("TextLabel", { Visible = false }, e.root))
		end
	end
	e:set({ x = info.x, meters = 0 })
	foot.Visible, e.safe.Visible = false, false -- приборы выезжают, когда можно тянуть
	return e
end

---------------------------------------------------------------------------
-- Таблички
---------------------------------------------------------------------------
-- Где висит доска: у края, но не под пальцами у самой кромки и не под вырезом экрана.
local function home(e: any, b: Board): Vector2
	local w, h = view()
	local top = e.safe.Parent.Position.Y.Offset + 98
	if b.help then -- платная выше и ближе к середине: под большим пальцем и на месте бесплатных её нет
		return V2(w * 0.74, top + 6)
	end
	return V2(w / 2 + b.side * (w / 2 - (if large() > 1 then 235 else 130)), top + (b.row - 1) / 2 * (h - 132 - top))
end

local function hang(e: any, side: number, row: number, stay: number, mult: number, look: { any }, wide: number, tall: number): Board
	local f = Ui.panel(e.root, UDim2.fromOffset(-900, -900), UDim2.fromOffset(wide, tall), look[1], V2(0.5, 0.5), "card")
	f.ZIndex = 2
	local big = large()
	local b: Board = {
		f = f, color = look[1], w = wide * big, h = tall * big, big = big, ropes = {}, side = side, row = row, age = 0, stay = stay, old = 0, phase = math.random() * 6, at = V2(), tilt = 0, turn = 0, v = V2(),
		state = "hang", fly = 0, from = V2(), size = Ui.scale(f, big), mult = mult, index = 0,
	}
	for i, k in { -1, 1 } do
		local rope = Ui.new("Frame", { BackgroundColor3 = Ui.WHITE, BorderSizePixel = 0, AnchorPoint = V2(0.5, 0.5) }, e.root)
		Ui.new("UIStroke", { Thickness = 3, Color = Ui.INK, ApplyStrokeMode = Enum.ApplyStrokeMode.Border }, rope)
		b.ropes[i] = { f = rope, side = k }
	end
	table.insert(e.boards, b)
	return b
end

function H.board(e: any, row: Rules.Board, index: number, mult: number)
	local step = table.find(Rules.LADDER, mult) or 1
	local look = STEP[step]
	local px = look[2] :: number
	local text = "×" .. L.num(mult)
	local b = hang(e, row.side, row.row, row.stay, mult, look, math.max(160, Ui.wide(text, px) + 60), px + 52)
	b.index = index
	Ui.text(b.f, text, UDim2.new(), UDim2.new(1, 0, 1, -7), px)
	Sound.play("step", 1.5, 0.5)
end

-- Помощь за Robux: жёлтая, сверху, наклейка, число и цена. На клавиатуре и геймпаде у неё своя клавиша.
function H.offer(e: any, help: any)
	local b = hang(e, 1, 2, help.stay, help.mult, { C.yellow }, 250, 144)
	b.help, e.paid = help.key, b
	Ui.sticker(b.f, help.key, UDim2.fromOffset(52, 62), UDim2.fromOffset(150, 150)).Rotation = -6
	local text = "×" .. L.num(help.mult)
	Ui.text(b.f, text, UDim2.fromOffset(104, 10), UDim2.new(1, -114, 0, 76), Ui.fitpx(text, 132, 68, true), { color = C.red })
	local price = Ui.text(b.f, "", UDim2.fromOffset(104, 86), UDim2.new(1, -114, 0, 38), 32, { color = Ui.INK })
	Hud.price(help.key, price)
	if price.Text == "" then -- Roblox молчит с начала тренировки: пока обычная цена
		price.Text = utf8.char(0xE002) .. Products.products[help.key].price
	end
	local cap = CAPS[Controls.device()]
	if cap then
		Ui.text(Ui.panel(b.f, UDim2.new(1, -36, 0, -18), UDim2.fromOffset(54, 54), Ui.WHITE), cap.pay, UDim2.new(), UDim2.new(1, 0, 1, -5), 28, { color = Ui.INK })
	end
	Sound.play("step", 1.1, 0.8)
end

-- Доска под пальцем. at: точка нажатия в координатах кнопки back.
function H.under(e: any, at: Vector2): Board?
	local _, _, s = view()
	local p = at / s
	for i = #e.boards, 1, -1 do
		local b = e.boards[i] :: Board
		local half = if b.help then V2(b.w, b.h) / 2 else V2(math.max(b.w / 2 + 14, FINGER / 2 / s), math.max(b.h / 2 + 14, FINGER / 2 / s))
		if b.state == "hang" and math.abs(p.X - b.at.X) < half.X and math.abs(p.Y - b.at.Y) < half.Y then
			return b
		end
	end
	return nil
end

-- Палец попал в жёлтую середину с ценой: на телефоне между рывками пауз не бывает, это и есть покупка.
function H.aimed(_e: any, b: Board, at: Vector2): boolean
	local _, _, s = view()
	local p = at / s - b.at
	return math.abs(p.X) < b.w * 0.42 and math.abs(p.Y) < b.h * 0.42
end

-- Доска с этой стороны: для клавиш. Платной тут нет, у неё своя.
function H.beside(e: any, side: number): Board?
	for _, b in e.boards do
		if b.side == side and b.state == "hang" and not b.help then
			return b
		end
	end
	return nil
end

local function cut(b: Board, rope: Rope)
	if not rope.cut then
		rope.cut = 0
		Sound.play("crack", 1.7 + math.random() * 0.2, if b.help then 0.6 else 0.35)
	end
end

-- Поймана: срывается и летит к зверю, при ударе зовёт hit.
function H.catch(_e: any, b: Board, hit: () -> ())
	for _, rope in b.ropes do
		cut(b, rope)
	end
	b.state, b.fly, b.from, b.hit = "fly", 0, b.at, hit
	b.f.ZIndex = 3
end

-- Больше не нужна: верёвки рвутся, доска падает.
function H.drop(_e: any, b: Board)
	for _, rope in b.ropes do
		cut(b, rope)
	end
	b.state = "fall"
	b.v, b.turn = V2(b.side * (40 + math.random() * 60), -80), (if b.tilt > 0 then 1 else -1) * (90 + math.random() * 120)
end

-- Время вышло: всё, что ещё висит, падает.
function H.clear(e: any)
	for _, b in e.boards do
		if b.state == "hang" then
			H.drop(e, b)
		end
	end
end

local function chips(e: any, at: Vector2, color: Color3, mult: number)
	for _ = 1, math.min(12, 5 + mult) do
		local size = 10 + math.random() * 16
		local f = Ui.pic(e.root, "slot", UDim2.fromOffset(at.X, at.Y), UDim2.fromOffset(size * 1.6, size), color, V2(0.5, 0.5))
		f.ZIndex = 3
		local a = math.random() * math.pi * 2
		table.insert(e.chips, { f = f, at = at, v = V2(math.cos(a), math.sin(a) - 0.6) * (260 + math.random() * 380), turn = math.random() * 900 - 450, t = 0 })
	end
end

-- Один шаг доски. live: время тренировки идёт, доска может сорваться. true, если её больше нет.
local function swing(e: any, b: Board, dt: number, live: boolean, spot: Vector2): boolean
	local _, h = view()
	b.old += dt
	if b.state == "hang" then
		if live then
			b.age += dt
		end
		local to = home(e, b)
		-- Падает на верёвках, они пружинят. Дальше качается: длинная верёвка медленнее короткой.
		local fall = 0.2
		local y = if b.old < fall then to.Y * (b.old / fall) ^ 2 - b.h * (1 - b.old / fall) else to.Y + 34 * math.exp(-(b.old - fall) * 6) * math.sin((b.old - fall) * 19)
		local beat = b.phase + b.old * 3.4 * math.sqrt(320 / to.Y)
		local x = to.X + math.sin(beat) * 15
		-- Верёвки рвутся по одной: сначала дальняя от зверя, и доска повисает на углу. Так видно, что времени мало.
		local left = b.stay - b.age
		if left < b.stay * 0.4 then
			cut(b, b.ropes[if b.side < 0 then 1 else 2])
		end
		if b.ropes[1].cut or b.ropes[2].cut then
			local k = -b.side
			b.turn += ((-k * 24 - b.tilt) * 95 - b.turn * 5) * dt
			b.tilt += b.turn * dt
			-- Угол, за который держит верёвка, стоит на месте, доска поворачивается вокруг него.
			local a, r = math.rad(b.tilt), V2(k * b.w * 0.34, -b.h / 2 + 8)
			b.at = V2(x + r.X, y + r.Y) - V2(r.X * math.cos(a) - r.Y * math.sin(a), r.X * math.sin(a) + r.Y * math.cos(a))
		else
			b.tilt = math.cos(beat - 0.5) * 2.6
			b.at = V2(x, y)
		end
		if left <= 0 then
			H.drop(e, b)
		end
	elseif b.state == "fall" then
		b.v += V2(0, 2300 * dt)
		b.at += b.v * dt
		b.tilt += b.turn * dt
	else
		-- Полёт: мгновение замирает под пальцем, потом бьёт в зверя по дуге.
		b.fly += dt
		local u = math.clamp((b.fly - 0.05) / 0.21, 0, 1) ^ 1.5
		local mid = (b.from + spot) / 2 - V2(0, 150)
		b.at = b.from * (1 - u) ^ 2 + mid * 2 * u * (1 - u) + spot * u ^ 2
		b.tilt += dt * 700 * -b.side
		b.size.Scale = b.big * (if b.fly < 0.05 then 1 + b.fly * 3 else 1.15 - 0.6 * u)
	end
	b.f.Position = UDim2.fromOffset(b.at.X, b.at.Y)
	b.f.Rotation = b.tilt
	for _, rope in b.ropes do
		-- Целая верёвка идёт от верха экрана до доски, порванная взлетает.
		local up = 1
		if rope.cut then
			rope.cut += dt
			up = 1 - soft((rope.cut :: number) / 0.34)
			rope.f.Visible = up > 0
		else
			local a, r = math.rad(b.tilt), V2(rope.side * b.w * 0.34, -b.h / 2 + 8)
			local low = b.at + V2(r.X * math.cos(a) - r.Y * math.sin(a), r.X * math.sin(a) + r.Y * math.cos(a))
			local top = V2(home(e, b).X + rope.side * b.w * 0.34, -30)
			local way = low - top
			rope.f.Size = UDim2.fromOffset(6, way.Magnitude)
			rope.f.Position = UDim2.fromOffset((low.X + top.X) / 2, (low.Y + top.Y) / 2)
			rope.f.Rotation = -math.deg(math.atan2(way.X, way.Y))
			rope.f:SetAttribute("Long", way.Magnitude)
		end
		if up < 1 then
			local long = (rope.f:GetAttribute("Long") :: number?) or 100
			rope.f.Size = UDim2.fromOffset(6, long * up)
			rope.f.Position = UDim2.fromOffset(rope.f.Position.X.Offset + math.sin((rope.cut :: number) * 50) * 2, -30 + long * up / 2)
		end
	end
	local hit = b.state == "fly" and b.fly >= 0.26
	if hit then
		chips(e, b.at, b.color, b.mult)
		if b.hit then
			b.hit()
		end
	end
	if hit or b.at.Y > h + 200 then
		b.f:Destroy()
		for _, rope in b.ropes do
			rope.f:Destroy()
		end
		return true
	end
	return false
end

---------------------------------------------------------------------------
-- Приборы
---------------------------------------------------------------------------
-- Метры и опыт сейчас. Число на экране назад не ходит, даже если сервер насчитал чуть меньше.
function H.set(e: any, have: any)
	e.meters, e.have = math.max(e.meters, have.meters), have.x
	local x = have.x
	local h = e.helping
	if h then
		x = h.from + h.xp * soft((h.t - 0.7) / 2.6)
	end
	local from, to = PetData.levelXp(e.level), PetData.levelXp(e.level + 1)
	e.goal = if e.level >= PetData.MAX_LEVEL then 1 else math.clamp((x - from) / (to - from), 0, 1)
end

-- Число от рывка взлетает в небо над головой зверя. Частые рывки складываются в одно растущее, у таблички своё, крупное и золотое.
function H.gain(e: any, xp: number, mult: number, crown: Vector2)
	local _, _, s = view()
	local sign = mult > 1
	local p = e.tally
	if sign or not p or p.t > 0.75 then
		e.popped = e.popped % #e.pops + 1
		p = e.pops[e.popped]
		p.sum, p.count = 0, 0
		e.tally = if sign then e.tally else p
		if sign and e.tally == p then
			e.tally = nil
		end
	end
	p.sum += xp
	p.count += 1
	p.t, p.beat, p.big, p.at = 0, 1, mult, V2(crown.X / s + (if sign then 10 else -190), math.max(e.safe.Parent.Position.Y.Offset + 74, crown.Y / s - (if sign then 40 else 10)))
	p.f.Text = "+" .. L.num(math.floor(p.sum + 0.5))
	p.px = (if sign then math.min(120, 80 + mult * 8) else 60 + math.min(20, p.count * 2)) * large()
	p.f.TextColor3 = if sign then C.yellow else Ui.WHITE
end

-- Помощь за Robux: пока она тянет, таблички убраны, а вместо метров бежит опыт. Без xp всё возвращается.
function H.help(e: any, xp: number?, mult: number?)
	e.helping = if xp then { xp = xp, t = 0, from = e.have, text = "×" .. L.num(mult :: number) } else nil
	for _, b in e.boards do
		if b.state == "hang" then
			b.f.Visible, b.old = xp == nil, 0 -- повиснет заново, с того же места и с тем же запасом времени
			for _, rope in b.ropes do
				rope.f.Visible = xp == nil and not rope.cut
			end
		end
	end
	e.shown = -1
	if xp then
		e.sub.Text, e.far.TextColor3 = "", C.yellow
	else
		e.far.TextColor3 = Ui.WHITE
	end
end

function H.grow(e: any, level: number)
	e.level, e.bar, e.bump = level, 0, 1
end

-- t: секунда тренировки. live: время идёт. spot: где грудь зверя на экране.
function H.step(e: any, dt: number, t: number, live: boolean, spot: Vector2)
	e.t += dt
	local _, _, s = view()
	if live and not e.on and not e.sheet then
		e.on = true
		e.gauge.Visible, e.safe.Visible = true, true
		if not Env.test then
			e.gauge.Position = UDim2.new(0.5, 0, 1, 120)
			Ui.tween(e.gauge, 0.35, { Position = UDim2.new(0.5, 0, 1, -18) })
		end
	end
	-- Окно сменило размер или Roblox подвинул свои кнопки: крест остаётся в углу.
	local bar = GuiService.TopbarInset
	local right = if bar.Width > 0 then bar.Max.X / s else (view())
	e.quit.Position = UDim2.fromOffset(right - 18, -e.safe.Parent.Position.Y.Offset / 2)
	for i = #e.boards, 1, -1 do
		if not (e.helping and e.boards[i].state == "hang") and swing(e, e.boards[i], dt, live, spot / s) then
			table.remove(e.boards, i)
		end
	end
	for i = #e.chips, 1, -1 do
		local c = e.chips[i]
		c.t += dt
		c.v += V2(0, 1700 * dt)
		c.at += c.v * dt
		c.f.Position, c.f.Rotation = UDim2.fromOffset(c.at.X, c.at.Y), c.f.Rotation + c.turn * dt
		if c.t > 0.7 then
			c.f:Destroy()
			table.remove(e.chips, i)
		end
	end
	for _, p in e.pops do
		p.t += dt
		local life = if p.big > 1 then 1.3 else 1
		p.f.Visible = p.t < life
		if p.f.Visible then
			local u = p.t / life
			p.beat *= math.exp(-dt * 9)
			p.f.TextSize = p.px * (1 + 0.28 * p.beat)
			p.f.Position = UDim2.fromOffset(p.at.X, p.at.Y - soft(u) * 30)
			p.f.TextTransparency = soft((u - 0.6) / 0.4)
			p.stroke.Transparency = 0.35 + 0.65 * soft((u - 0.6) / 0.4)
		end
	end
	local far = math.floor(e.meters)
	local h = e.helping
	if h then
		h.t += dt
		e.far.Text = if h.t < 0.8 then h.text else "+" .. L.num(math.floor(h.xp * soft((h.t - 0.7) / 2.6) + 0.5))
		e.far.TextSize = FAR + 20
	elseif far ~= e.shown then
		-- Метры бегут, на рывке число чуть крупнее.
		e.far.Text = L.t("far", L.far(far))
		e.far.TextSize = if e.shown >= 0 then FAR + 8 else FAR
		e.shown = far
		local best = e.info.best
		-- Пока не взят флаг, цель это лакомство за него, потом свой рекорд. Про лакомство напоминаем в начале и у самого флага.
		e.sub.Text = if best < Rules.FLAG then (if far >= Rules.FLAG then L.t("drill_got") elseif far < 15 or far >= Rules.FLAG - 20 then L.t("drill_flag", Rules.FLAG) else "") elseif far <= best then L.t("best_far", L.far(best)) else L.t("record")
		e.treat.Visible = best < Rules.FLAG and e.sub.Text ~= ""
		e.sub.TextColor3 = if far > math.max(best, Rules.FLAG - 1) then C.yellow else Ui.WHITE
	end
	if not h then
		e.far.TextSize += (FAR - e.far.TextSize) * math.min(1, dt * 12)
	end
	local left = math.max(0, Rules.TIME - t)
	e.time.Size = UDim2.fromScale(left / Rules.TIME, 1)
	e.time.BackgroundColor3 = if left < 5 then C.red else C.yellow
	e.bar += (e.goal - e.bar) * (1 - math.exp(-dt * 10))
	e.lvBar.Size = UDim2.fromScale(e.bar, 1)
	e.bump = math.max(0, e.bump - dt * 1.4)
	e.lvScale.Scale = 1 + 0.5 * soft(e.bump * 1.6) * math.abs(math.cos(e.bump * 9))
	e.lv.TextColor3 = if e.bump > 0 then C.yellow else Ui.WHITE
	e.lv.Text = L.t("age", e.level)
	H.teach(e)
	-- Итог на экране: цифры набегают, время до отдыха идёт.
	if e.sheet then
		e.count(dt)
		e.due -= dt
		if e.due <= 0 then
			e.due = 0.5
			e:rest()
		end
	end
end

---------------------------------------------------------------------------
-- Первая подсказка
---------------------------------------------------------------------------
-- Варежка с поднятым пальцем нажимает: на экран, потом на табличку.
local function mitten(parent: Instance): Frame
	local f = Ui.box(parent, UDim2.new(), UDim2.fromOffset(72, 100), V2(0.42, 0))
	f.ZIndex = 5
	-- Палец, кулак, большой палец, манжета. Тёмный слой снизу обводит всю руку сразу.
	for layer, grow in { 7, 0 } do
		for _, p in { { "slot", 30, 26, 19, 52, 0, C.red }, { "slot", 11, 57, 19, 38, -48, C.red }, { "flat", 38, 58, 54, 44, 0, C.red }, { "slot", 39, 86, 46, 22, 0, Ui.WHITE } } :: { { any } } do
			local o = Ui.pic(f, p[1], UDim2.fromOffset(p[2], p[3]), UDim2.fromOffset(p[4] + grow, p[5] + grow), if layer == 1 then Ui.INK else p[7], V2(0.5, 0.5))
			o.Rotation, o.ZIndex = p[6], layer
		end
	end
	return f
end
H.mitten = mitten

-- what: "tap", "sign" или nil, когда игрок уже понял.
function H.hint(e: any, what: string?)
	if e.hinted == what then
		return
	end
	e.hinted = what
	if e.card then
		e.card:Destroy()
		e.hand:Destroy()
		e.card = nil
	end
	if not what then
		return
	end
	local text = L.t(if what == "tap" then "drill_tap" else "drill_sign")
	local how = Controls.device()
	local px = 30
	-- Справа внизу, у большого пальца: сверху доска закрывала уши зверя, посередине внизу его лапы.
	local f = Ui.panel(e.root, UDim2.new(1, -70, 1, -120 * large()), UDim2.fromOffset(0, 84), C.yellow, V2(1, 1))
	f.ZIndex = 5
	local x = 26
	if how ~= "touch" then
		local cap = Ui.panel(f, UDim2.fromOffset(20, 11), UDim2.fromOffset(if what == "tap" then math.max(56, Ui.wide(CAPS[how].tap, 26) + 34) else 62, 54), Ui.WHITE)
		e.cap = Ui.text(cap, CAPS[how].tap, UDim2.new(), UDim2.new(1, 0, 1, -5), 26, { color = Ui.INK })
		x = cap.Size.X.Offset + 36
	end
	f.Size = UDim2.fromOffset(x + Ui.wide(text, px) + 30, 84)
	Ui.scale(f, large())
	Ui.text(f, text, UDim2.fromOffset(x, 0), UDim2.new(1, -x, 1, -8), px, { color = Ui.INK, align = LEFT })
	e.card, e.hand = f, mitten(e.root)
end

function H.teach(e: any)
	if not e.card then
		return
	end
	local w, h = view()
	local at = V2(w - 70 - e.card.Size.X.Offset * large() / 2, h - 120 * large() - 84 * large() - 116)
	if e.hinted == "sign" then
		local b = H.beside(e, -1) or H.beside(e, 1)
		e.hand.Visible = b ~= nil
		if b then
			at = b.at + V2(-b.side * 26, b.h / 2 - 12)
			-- Доска с подсказкой висит с другой стороны: низкую табличку она бы закрыла.
			local left = b.side > 0
			e.card.AnchorPoint = V2(if left then 0 else 1, 1)
			e.card.Position = UDim2.new(if left then 0 else 1, if left then 70 else -70, 1, -120 * large())
			if e.cap then
				e.cap.Text = CAPS[Controls.device()] and CAPS[Controls.device()][b.side] or ""
			end
		end
	end
	local press = math.max(0, math.sin(e.t * 9)) -- палец опускается на доску и отходит
	-- Под низкой табличкой рука ушла бы за край экрана.
	e.hand.Position = UDim2.fromOffset(at.X, math.min(at.Y, h - 124) + 22 - press * 22)
end

---------------------------------------------------------------------------
-- Итог
---------------------------------------------------------------------------
-- r: ответ сервера Drill.Stop. e.choice станет "next" или "camp".
function H.result(e: any, r: any)
	e:hint(nil)
	e.back.Visible, e.safe.Visible, e.gauge.Visible = false, false, false
	local f = Ui.sheet(e.root, UDim2.fromScale(0.3, 0.54), UDim2.fromOffset(660, 470), C.leaf, C.cyan) -- слева: справа стоят те, кто дотянул
	f.ZIndex = 6
	e.sheet = f
	PetIcon.pet(f, e.info.s, e.info.m, UDim2.fromOffset(78, 40), UDim2.fromOffset(190, 190)).Rotation = -6
	local far = Ui.text(f, L.t("far", L.far(r.meters)), UDim2.fromOffset(170, 2), UDim2.fromOffset(400, 72), 62, { align = LEFT })
	if r.best > 0 and r.meters > r.best then
		Ui.tag(f, L.t("record"), UDim2.new(1, -22, 0, 36), 26, C.yellow, V2(1, 0.5), 4)
	end
	-- Уровень до и после, полоса доезжает до нового места.
	local was, now = PetData.level(e.info.x), PetData.level(r.x)
	local x = 172
	Ui.text(f, L.t("age", was), UDim2.fromOffset(x, 98), UDim2.fromOffset(260, 56), 38, { align = LEFT })
	if now > was then
		x += Ui.wide(L.t("age", was), 38) + 16
		Ui.pic(f, "arrow", UDim2.fromOffset(x + 20, 126), UDim2.fromOffset(42, 42), nil, V2(0.5, 0.5))
		Ui.text(f, tostring(now), UDim2.fromOffset(x + 54, 94), UDim2.fromOffset(120, 64), 60, { align = LEFT, color = C.yellow })
	end
	local back, fill = Ui.bar(f, UDim2.fromOffset(34, 168), UDim2.fromOffset(592, 28), C.yellow)
	Ui.new("UIStroke", { Thickness = 3, Color = Ui.WHITE, ApplyStrokeMode = Enum.ApplyStrokeMode.Border }, back)
	local function share(x: number): number
		local lv = PetData.level(x)
		local from, to = PetData.levelXp(lv), PetData.levelXp(lv + 1)
		return lv + (if lv >= PetData.MAX_LEVEL then 0 else (x - from) / (to - from))
	end
	local a, z = share(e.info.x), share(r.x)
	-- Лакомство за флаг или чего не хватило.
	local best = math.max(r.best, r.meters)
	local text = if r.flag then L.t("drill_first", Rules.FLAG) elseif best < Rules.FLAG then L.t("drill_short", L.far(Rules.FLAG - r.meters)) elseif r.meters < best then L.t("goal_record", L.far(best - r.meters + 1)) else L.t("best_far", L.far(best))
	local card = Ui.panel(f, UDim2.fromOffset(28, 222), UDim2.fromOffset(604, 104), if r.flag then C.pink else C.blue)
	Ui.sticker(card, if r.flag then "treat" else "flag_gold", UDim2.fromOffset(66, 44), UDim2.fromOffset(136, 136)).Rotation = -6
	Ui.text(card, text, UDim2.fromOffset(134, if r.flag then 10 else 0), UDim2.new(1, -150, if r.flag then 0 else 1, if r.flag then 38 else -7), Ui.fitpx(text, 440, 31, true), { align = LEFT })
	if r.flag then
		Ui.text(card, "+1 " .. L.t("treat"), UDim2.fromOffset(134, 46), UDim2.new(1, -150, 0, 42), 36, { align = LEFT, color = C.yellow })
	end
	local solo = Hud.learning -- в обучении одна дорога: обратно в лагерь
	Ui.button(f, L.t("camp"), if solo then UDim2.new(0.5, 0, 1, -34) else UDim2.new(0, 28, 1, -36), if solo then UDim2.fromOffset(404, 88) else UDim2.fromOffset(180, 74), if solo then C.green else C.slate, function()
		e.choice = "camp"
	end, { anchor = V2(if solo then 0.5 else 0, 1), px = if solo then 36 else 27 })
	e.foot = Ui.box(f, UDim2.new(1, -28, 1, -34), UDim2.fromOffset(404, 88), V2(1, 1))
	e:rest()
	local t = 0
	e.count = function(dt: number)
		t = math.min(1, t + dt / 0.9)
		local u = 1 - (1 - t) ^ 3
		far.Text = L.t("far", L.far(r.meters * u))
		local at = a + (z - a) * u
		fill.Size = UDim2.fromScale(if at >= PetData.MAX_LEVEL then 1 else at % 1, 1)
	end
	e.count(0)
	e.due = 0
end

-- Кто следующий: первый отдохнувший зверь упряжки. Если таких нет, сколько ждать.
function H.rest(e: any)
	if Hud.learning then
		return
	end
	local data = State.data
	local window = (Workspace:GetAttribute("Window") :: number?) or 0
	local uid: string?, young = nil, false
	for _, id in data.team do
		local pet = data.pets[id]
		if pet and not Rules.grown(pet) then
			young = true
			uid = uid or (if Rules.rested(pet, window) then id else nil)
		end
	end
	if e.nextUid ~= uid or not e.footed then
		e.footed, e.nextUid = true, uid
		e.foot:ClearAllChildren()
		if uid then
			local pet = data.pets[uid]
			local name = L.name(PetData.pets[pet.s])
			local b = Ui.button(e.foot, "", UDim2.fromScale(1, 1), UDim2.fromOffset(404, 88), C.green, function()
				e.choice = "next"
			end, { anchor = V2(1, 1) })
			PetIcon.pet(b.frame, pet.s, pet.m, UDim2.fromOffset(60, 34), UDim2.fromOffset(136, 136))
			local face = b.label.Parent :: Instance
			Ui.text(face, L.t("drill_next"), UDim2.fromOffset(124, 8), UDim2.new(1, -140, 0, 28), 22, { align = LEFT })
			Ui.text(face, name, UDim2.fromOffset(124, 34), UDim2.new(1, -140, 0, 40), Ui.fitpx(name, 258, 34, true), { align = LEFT })
			e.wait = nil
		else
			e.wait = Ui.text(e.foot, "", UDim2.new(), UDim2.fromScale(1, 1), 26, { align = RIGHT, wrap = true })
		end
	end
	if e.wait then
		e.wait.Text = if young then L.t("drill_wait", L.time(((Workspace:GetAttribute("WindowEnds") :: number?) or 0) - Workspace:GetServerTimeNow())) else L.t("drill_grown_all")
	end
end

function H.destroy(e: any)
	e.root:Destroy()
	e.safe:Destroy()
end

return H
