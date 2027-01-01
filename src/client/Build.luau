--!strict
-- Стройка во дворе: вид сверху по клеткам. Полка слева, вещь ставят нажатием или тащат пальцем, вокруг выбранной четыре кнопки.
-- Каждая вещь даёт бонус (Decor.bonus): он на карточке, общий на трёх плашках сверху, новый прилетает туда от вещи. Впервые здесь короткое обучение (guide).
-- Экран меняет двор сразу, запросы идут следом по одному; отказ сервера возвращает двор к его ответу.
-- Любой выход (крест, заезд, смерть, поворот телефона) отпускает управление и камеру в restore.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local GuiService = game:GetService("GuiService")
local UserInputService = game:GetService("UserInputService")
local Shared = ReplicatedStorage:WaitForChild("Shared")
local Decor = require(Shared.Decor)
local Plots = require(Shared.Plots)
local Walk = require(Shared.Walk)
local Yards = require(Shared.Yard)
local Zones = require(Shared.Zones)
local Net = require(ReplicatedStorage:WaitForChild("LihFolk").Net)
local Camp = require(script.Parent.CampView)
local Controls = require(script.Parent.Controls)
local Env = require(script.Parent.Env)
local Fx = require(script.Parent.Fx)
local Hud = require(script.Parent.Hud)
local L = require(script.Parent.L10n)
local Make = require(script.Parent.Make)
local Rig = require(script.Parent.Rig)
local Sound = require(script.Parent.Sound)
local State = require(script.Parent.State)
local Stickers = require(script.Parent.Stickers)
local Ui = require(script.Parent.Ui)
local World = require(script.Parent.World)
local YardDecor = require(script.Parent.YardDecor)
local Kit = require(script.Parent.play.Kit)

local CF, V2, V3 = CFrame.new, Vector2.new, Vector3.new
local C = Ui.C
local CELL, FLOOR = Decor.CELL, 0.45
local LONG = Yards.TO
local RISE = 0.7 -- подъём и спуск камеры, секунд
local STEPS = 20
local LOOK, FOV = V3(35, -80, 0).Unit, 48 -- камера над дальним от дорожек краем: дорога слева, под полкой
local TAN = math.tan(math.rad(FOV / 2))

type Thing = Decor.Thing
local Build = {
	come = nil :: ((Thing) -> ())?, -- камера опустилась: ближайший зверь бежит к новой вещи (ставят звери двора)
}

---------------------------------------------------------------------------
-- Двор и сервер
---------------------------------------------------------------------------
local list: { Thing } = {}
local own: { [string]: number }? = nil -- сколько чего куплено; nil: сервер ещё не ответил
local box, rev = 0, nil :: number?
local queue: { { q: any, L: string } } = {} -- правки, которых сервер ещё не подтвердил, и каким после них станет двор
local sending, led, ledTill = false, false, 0 -- led: двор на экране ведём мы, а не атрибут
local s: any = nil -- открытая стройка
local told = false -- про одинаковые вещи уже сказано
local POP, HANG, FLY = 0.42, 0.95, 0.42 -- прибавка: когда вещь уже на снегу; сколько видно на месте; сколько летит
local out: any = nil -- камера опускается
local screen: Frame, layer: Frame -- экран с общим масштабом и всё, что на нём
local refresh: () -> (), pick: (number?) -> (), turned: () -> (), layout: () -> (), sorted: () -> { string }

local function show()
	led = true
	YardDecor.mine(list)
end
-- Сервер решил иначе: двор мягко возвращается к его ответу.
local function adopt(d: any)
	queue = {}
	rev, own, box = d.rev, d.own, d.box
	list = Decor.unpack(d.L)
	if s then
		s.steps, s.news = {}, nil
		pick(nil)
	end
	show()
	refresh()
end
local function pump()
	if sending then
		return
	end
	sending = true
	task.spawn(function()
		while #queue > 0 do
			local row = queue[1]
			if rev then
				row.q.rev = rev
				local r = Net.Request("Yard.Edit", row.q)
				local d = r.data
				if queue[1] ~= row then
					continue
				elseif d and d.L == row.L then -- принято; или ответ потерялся, и повтор пришёл уже к готовому
					table.remove(queue, 1)
					rev = d.rev
					if #queue == 0 then
						own, box = d.own, d.box
						if row.q.op == "gift" and s then
							s.ids = sorted() -- подарок лёг на полку первым
							layout()
						end
						refresh()
					end
				elseif r.code == "TooFast" or r.code == "Busy" or r.code == "NetworkError" or r.code == "NotReady" then
					task.wait(if r.code == "TooFast" then 0.25 else 0.6)
				elseif d then
					if not r.ok then
						Hud.fail("Yard.Edit", r.code)
					end
					adopt(d)
				else
					Hud.fail("Yard.Edit", r.code)
					queue = {}
					rev = nil
				end
			else
				local r = Net.Request("Yard.Edit", { op = "load", rev = -1 })
				if r.data then
					rev = r.data.rev
				else
					task.wait(0.6)
				end
			end
		end
		sending = false
	end)
end
-- Правка: сначала на экране, потом на сервере. back: это сам шаг назад.
local function change(q: any, new: { Thing }, back: boolean?)
	if s and not back then
		table.insert(s.steps, Decor.pack(list))
		if #s.steps > STEPS then
			table.remove(s.steps, 1)
		end
	end
	list = new
	local row, last = { q = q, L = Decor.pack(new) }, queue[#queue]
	if last and #queue > 1 and q.op == "move" and last.q.op == "move" and last.q.i == q.i then
		queue[#queue] = row -- ту же вещь сдвинули ещё раз, пока прошлое не ушло
	else
		table.insert(queue, row)
	end
	show()
	pump()
	refresh()
end

local function spare(id: string): number -- сколько лежит на полке
	return if own then math.max(0, (own[id] or 0) - Decor.count(list, id)) else 0
end
local function world(): number
	local data = State.data
	return math.max(data and data.world or 1, Zones.indexAt(data and data.best or 0))
end
-- Почему эту вещь сейчас не поставить.
local function why(id: string): string?
	local it = Decor.items[id]
	if #list >= Decor.MAX then
		return "Full"
	elseif Decor.count(list, id) >= Decor.many(id) then
		return "Many"
	elseif spare(id) > 0 then
		return nil
	end
	return if it.world > world() then "Closed" elseif box < it.cost then "NotEnough" else nil
end
local function refuse(id: string, code: string)
	Sound.play("oops", 1.2, 0.5)
	local card = s and s.cards[id]
	if card then
		card.b.scale.Scale = 0.86
		Ui.tween(card.b.scale, 0.35, { Scale = 1 })
	end
	if code == "Closed" then
		Hud.toast(L.t("build_closed", L.t("z_" .. Zones.list[Decor.items[id].world].id)))
	else
		if code == "NotEnough" and s then
			s.purse.Rotation = 9
			Ui.tween(s.purse, 0.45, { Rotation = 0 }, Enum.EasingStyle.Elastic)
		end
		Hud.fail("Yard.Edit", code)
	end
end
-- Сколько процентов добавит ещё одна такая: одинаковые дают всё меньше, а у вида есть потолок.
local function more(id: string): number
	local new = table.clone(list)
	table.insert(new, { id = id, cx = 0, cz = 0, r = 0 })
	local kind = Decor.KIND[Decor.items[id].group]
	return Decor.bonus(new)[kind] - Decor.bonus(list)[kind]
end
-- Поставить: с полки или за ящики. Правда, если встала.
local function place(id: string, want: Thing): boolean
	local code = if own then why(id) else "Busy"
	local t = if code then nil else Decor.near(list, want)
	if not own or not t then
		refuse(id, code or "NoPlace")
		return false
	end
	local op = "put"
	if spare(id) == 0 then
		op = "buy"
		own[id] = (own[id] or 0) + 1
		box -= Decor.items[id].cost
	end
	local new, plus = table.clone(list), more(id)
	table.insert(new, t)
	s.news = t
	s.turns[id] = t.r
	change({ op = op, id = id, cx = t.cx, cz = t.cz, r = t.r }, new)
	if plus > 0 then
		for _, f in s.flights do -- прошлая прибавка уступает место: летит сразу
			f.t = math.max(f.t, POP + HANG)
		end
		table.insert(s.flights, { t = 0, at = t, n = plus, kind = Decor.KIND[Decor.items[id].group] })
	end
	if not told and Decor.count(new, id) == 2 then -- правило одинаковых словами, раз за игру
		s.note = 3.5
	end
	pick(#new)
	return true
end
local function shift(i: number, t: Thing)
	local was = list[i]
	if t.cx ~= was.cx or t.cz ~= was.cz or t.r ~= was.r then
		local new = table.clone(list)
		new[i] = t
		s.turns[t.id] = t.r
		if s.news == was then
			s.news = t
		end
		if s.lesson then
			s.lesson.moved = true
		end
		change({ op = "move", i = i, cx = t.cx, cz = t.cz, r = t.r }, new)
	end
	pick(i)
end
local function take(i: number)
	YardDecor.voice(list[i].id, 0.4)
	Sound.play("snow_hit", 1.2, 0.6)
	if s.news == list[i] then
		s.news = nil
	end
	local new = table.clone(list)
	table.remove(new, i)
	change({ op = "take", i = i }, new)
	pick(nil)
end
-- Расстановка целиком: шаг назад и «Как было».
local function load(old: string, back: boolean)
	local new = Decor.owned(Decor.unpack(old), own or {})
	Sound.play("rewind", 1.3, 0.5)
	s.news = nil
	pick(nil)
	change({ op = "load", L = Decor.pack(new) }, new, back)
end

---------------------------------------------------------------------------
-- Камера и точки экрана. Всё в пикселях экрана, y от самого верха
---------------------------------------------------------------------------
-- Где стоит камера, чтобы двор влез справа от полки. На узком экране клетка не мельче 18 точек, остальное пролистывается.
local function aim(): (number, number, number)
	local view = Env.view()
	local K = view.Y / 2 / TAN
	local free = view.X - s.left - 14
	local D = math.min(12.6 + (LONG + 5) * K / free, K / (18 / CELL)) / s.zoom
	local x0 = 0
	for _ = 1, 6 do -- верх и низ двора одинаково далеко от краёв экрана
		local function high(x: number): number
			local ahead = D + (x - x0) * LOOK.X
			return (x - x0) * -LOOK.Y * K / ahead
		end
		local top, low = high(33), high(-32.5)
		x0 += (top + low) / 2 / K * D
		if s.zoom == 1 and top - low > view.Y - 14 then
			D *= (top - low) / (view.Y - 14)
		end
	end
	local side = math.max(0, LONG / 2 + 2.5 - free / 2 / K * (D - 12.6))
	local deep = math.max(0, 32 * (1 - 1 / s.zoom))
	s.fz, s.fx = math.clamp(s.fz, LONG / 2 - side, LONG / 2 + side), math.clamp(s.fx, -deep, deep)
	return x0 + s.fx, s.fz - s.left / 2 / K * D, D
end
local function frame(x: number, z: number, D: number): CFrame
	local at = V3(x, FLOOR, z)
	return s.base * CFrame.lookAt(at - LOOK * D, at)
end
-- Точка двора на экране.
local function spot(p: Vector3): Vector2
	local view = Env.view()
	local q = s.cam:PointToObjectSpace(s.base * p)
	local k = view.Y / 2 / TAN / math.max(1, -q.Z)
	return V2(view.X / 2 + q.X * k, view.Y / 2 - q.Y * k)
end
-- Луч из точки экрана в системе двора.
local function ray(p: Vector2): (Vector3, Vector3)
	local view = Env.view()
	local k = TAN / (view.Y / 2)
	local cam = s.base:ToObjectSpace(s.cam)
	return cam.Position, cam:VectorToWorldSpace(V3((p.X - view.X / 2) * k, (view.Y / 2 - p.Y) * k, -1))
end
local function ground(p: Vector2): Vector3
	local from, dir = ray(p)
	return from + dir * ((FLOOR - from.Y) / math.min(dir.Y, -0.01))
end
local function middle(): Vector3
	local view = Env.view()
	return ground(V2((s.left + view.X) / 2, view.Y / 2))
end
-- На какой вещи палец: ближайшая коробка на пути луча. Мелкой добавлен запас.
local function thingAt(p: Vector2): number?
	local from, dir = ray(p)
	local best: number, who: any = math.huge, nil
	for i, t in list do
		local w, d = Decor.size(t.id, t.r)
		local mid, h = Decor.at(t).Position, Decor.items[t.id].h
		local half = V3(w * CELL / 2 + (if w == 1 then 0.6 else 0), h / 2, d * CELL / 2 + (if d == 1 then 0.6 else 0))
		local near: number, far: number = -math.huge, math.huge
		for _, axis in { "X", "Y", "Z" } do
			local v = (dir :: any)[axis]
			local o = (mid :: any)[axis] + (if axis == "Y" then h / 2 else 0) - (from :: any)[axis]
			v = if math.abs(v) < 1e-6 then 1e-6 else v
			local a, b = (o - (half :: any)[axis]) / v, (o + (half :: any)[axis]) / v
			near = math.max(near, math.min(a, b))
			far = math.min(far, math.max(a, b))
		end
		if near <= far and near < best then
			best, who = near, i
		end
	end
	return who
end

---------------------------------------------------------------------------
-- Клетки на снегу
---------------------------------------------------------------------------
local GREEN, RED, ORANGE = Color3.fromHex("35D15E"), Color3.fromHex("FF4D5E"), Color3.fromHex("FF9A1F")
-- Белые линии вырастают от дороги вглубь двора.
local function grid(e: number)
	local thick = if Ui.phone() then 0.24 else 0.18
	for i, line in s.lines do
		local along = i <= Decor.W + 1
		local n = if along then i - 1 else i - Decor.W - 2
		local k = math.clamp(e * 1.5 - (if along then math.abs(n - 9) / 9 else n / Decor.L) * 0.5, 0, 1)
		k = 1 - (1 - k) ^ 3
		local at = if along then V3(-31.5 + n * CELL, FLOOR + 0.06, LONG / 2 * k) else V3(0, FLOOR + 0.06, n * CELL)
		line.Size = if along then V3(thick, 0.04, LONG * k) else V3(63 * k, 0.04, thick)
		line.CFrame = s.base * CF(at)
		line.Transparency = 1 - 0.75 * k
	end
end
local function mark(marks: { { t: Thing, color: Color3 } })
	local n = 0
	for _, m in marks do
		local w, d = Decor.size(m.t.id, m.t.r)
		local flat = Decor.items[m.t.id].kind == "flat"
		for x = m.t.cx, m.t.cx + w - 1 do
			for z = m.t.cz, m.t.cz + d - 1 do
				n += 1
				local p = s.cells[n]
				if not p then
					p = Make.part(V3(CELL - 0.3, 0.05, CELL - 0.3), CFrame.identity, GREEN, s.folder)
					p.CastShadow = false
					s.cells[n] = p
				end
				p.Color, p.Transparency = if m.color == GREEN and s.shut then ORANGE else m.color, if flat then 0.45 else 0.2
				p.CFrame = s.base * CF((x + 0.5) * CELL - 31.5, FLOOR + (if flat then 0.24 else 0.1), (z + 0.5) * CELL)
			end
		end
	end
	for i = n + 1, #s.cells do
		s.cells[i].Transparency = 1
	end
end

---------------------------------------------------------------------------
-- Площадка: где у вещи встанет зверь. Зелёная: место есть хотя бы одному жильцу двора, оранжевая вокруг вещи: тесно всем
---------------------------------------------------------------------------
local SLICE = 0.00028 -- секунд счёта за кадр: последний кусочек перебирает ещё до 0,2 мс
local CLOSE = 9 * CELL -- дальше этого новая вещь чужой подход не закроет: самый длинный жилец короче
type Pad = { color: Color3, x: number, z: number, yaw: number, w: number, d: number }

local function lay(pads: { Pad })
	s.laid = pads
	for i, q in pads do
		local p = s.pads[i]
		if not p then
			p = Make.part(V3(1, 0.04, 1), CFrame.identity, GREEN, s.folder)
			p.Name, p.CastShadow = "Pad", false
			s.pads[i] = p
		end
		p.Size, p.Color, p.Transparency = V3(q.w, 0.04, q.d), q.color, 0.35
		p.CFrame = s.base * CF(q.x, FLOOR + 0.09 - 0.012 * i, q.z) * CFrame.Angles(0, q.yaw, 0)
	end
	for i = #pads + 1, #s.pads do
		s.pads[i].Transparency = 1
	end
end
-- Какие вещи качаются.
local function rock(items: { YardDecor.Item })
	for _, it in s.rocking do
		if not table.find(items, it) then
			YardDecor.tight(it, false)
		end
	end
	for _, it in items do
		YardDecor.tight(it, true)
	end
	s.rocking = items
end
local function blank()
	s.survey, s.about, s.shut = nil, nil, false
	lay({})
	rock({})
end
-- Место у вещи t для первого из жильцов, кому его хватает.
local function berth(F: any, t: Thing): Pad?
	for _, one in s.home do
		local n, at = Walk.able(F, one.s, 1, t)
		if n > 0 and at then
			local size = Walk.SIZE[one.s]
			local front, back = size[1], size[2]
			local mid = (back - front) / 2 -- корпус вокруг точки зверя не посередине
			return { color = GREEN, x = at.x + math.sin(at.yaw) * mid, z = at.z + math.cos(at.yaw) * mid, yaw = at.yaw, w = size[4] * 2, d = front + back }
		end
	end
	return nil
end
local function tight(t: Thing): Pad
	local w, d = Decor.size(t.id, t.r)
	local at = Decor.at(t).Position
	return { color = ORANGE, x = at.X, z = at.Z, yaw = 0, w = (w + 1.6) * CELL, d = (d + 1.6) * CELL }
end
-- Подсказка словами одна за всю игру.
local function hint()
	local data = State.data
	if data and data.settings and not data.settings.tight_hint then
		data.settings.tight_hint = true
		Hud.toast(L.t("build_tight"))
		task.spawn(Hud.ask, "Setting", "tight_hint", true)
	end
end
-- Посмотреть, встанет ли кто у вещи t. i: она уже стоит в list, иначе ещё в руке; тогда соседей не считаем.
-- Старая площадка лежит, пока не готова новая.
local function survey(t: Thing, i: number?, from: number?)
	if #s.home == 0 then
		return
	end
	local others = table.clone(list)
	local skip = i or from
	if skip then
		table.remove(others, skip)
	end
	local now = table.clone(others)
	table.insert(now, t)
	local about = (if i then "+" else "-") .. Decor.pack({ t }) .. Decor.pack(others)
	if s.about == about then
		return
	end
	s.about = about
	s.survey = coroutine.create(function()
		local F = Walk.land(now, Decor.shut)
		local own = berth(F, t)
		local pads, shut = { own or tight(t) }, {}
		if i then
			local at, was: any = Decor.at(t).Position, nil
			for _, o in others do
				if (Decor.at(o).Position - at).Magnitude < CLOSE and not berth(F, o) then
					was = was or Walk.land(others, Decor.shut)
					if berth(was, o) then -- без новой вещи место было
						table.insert(pads, tight(o))
						table.insert(shut, o)
					end
				end
			end
		end
		Kit.breathe()
		lay(pads)
		s.shut = own == nil -- клетки под самой вещью того же цвета, что и площадка
		for _, p in s.cells do
			if p.Color ~= RED then
				p.Color = if own then GREEN else ORANGE
			end
		end
		Kit.breathe()
		local items: { YardDecor.Item } = {}
		if not own then
			local it = if i then YardDecor.item(i) else s.hand and s.hand.item
			if it then
				table.insert(items, it)
			end
		end
		for _, o in shut do
			local n = table.find(list, o)
			local it = if n then YardDecor.item(n) else nil
			if it then
				table.insert(items, it)
			end
		end
		rock(items)
		if i and (not own or #shut > 0) then
			hint()
		end
	end)
end

---------------------------------------------------------------------------
-- Рисунки кнопок: ломаная в квадрате 100 на 100, чернильная обводка под белым
---------------------------------------------------------------------------
local arc = {}
for i = 0, 11 do
	local a = math.rad(5 + i * 25.5)
	arc[i + 1] = { 50 + math.cos(a) * 32, 54 + math.sin(a) * 32 }
end
local GLYPH: { [string]: { { { number } } } } = {
	turn = { arc, { { 52, 8 }, { 72, 24 }, { 54, 42 } } },
	bin = { { { 16, 28 }, { 84, 28 } }, { { 38, 28 }, { 38, 14 }, { 62, 14 }, { 62, 28 } }, { { 26, 28 }, { 32, 86 }, { 68, 86 }, { 74, 28 } }, { { 43, 46 }, { 43, 68 } }, { { 57, 46 }, { 57, 68 } } },
	two = { { { 16, 36 }, { 60, 36 }, { 60, 84 }, { 16, 84 }, { 16, 36 } }, { { 38, 18 }, { 82, 18 }, { 82, 66 }, { 74, 66 } } },
	check = { { { 18, 54 }, { 40, 76 }, { 82, 28 } } },
	cross = { { { 24, 24 }, { 76, 76 } }, { { 76, 24 }, { 24, 76 } } },
	back = { { { 36, 20 }, { 16, 40 }, { 36, 60 } }, { { 16, 40 }, { 62, 40 }, { 80, 50 }, { 80, 70 }, { 66, 82 }, { 44, 82 } } },
}
local function glyph(parent: Instance, name: string, size: number, dark: boolean?)
	local f = Ui.box(parent, UDim2.new(0.5, 0, 0.5, 0), UDim2.fromOffset(size, size), V2(0.5, 0.5))
	for pass = if dark then 2 else 1, 2 do
		local wide = size * (if pass == 1 then 0.27 else 0.13)
		for _, line in GLYPH[name] do
			for i = 2, #line do
				local a, b = V2(line[i - 1][1], line[i - 1][2]) * size / 100, V2(line[i][1], line[i][2]) * size / 100
				local way = b - a
				local bar = Ui.new("Frame", { BackgroundColor3 = if pass == 1 or dark then Ui.INK else Ui.WHITE, BorderSizePixel = 0, AnchorPoint = V2(0.5, 0.5), Position = UDim2.fromOffset((a.X + b.X) / 2, (a.Y + b.Y) / 2), Size = UDim2.fromOffset(way.Magnitude + wide, wide), Rotation = math.deg(math.atan2(way.Y, way.X)), ZIndex = pass }, f)
				Ui.new("UICorner", { CornerRadius = UDim.new(0.5, 0) }, bar)
			end
		end
	end
end

---------------------------------------------------------------------------
-- Полка и кнопки
---------------------------------------------------------------------------
local function picture(parent: Instance, id: string, pos: UDim2, size: number): GuiObject
	local name = "decor_" .. id
	if Stickers.at[name] then
		return Ui.sticker(parent, name, pos, UDim2.fromOffset(size, size))
	end
	local model = YardDecor.model(id)
	return Ui.model(parent, { model = model, nodes = {}, size = model:GetAttribute("Size") }, pos, UDim2.fromOffset(size, size))
end
-- Размеры на экране телефона и большом.
local function sizes(): (number, number, number)
	if Ui.phone() then
		return 78, 60, 54
	end
	return 92, 66, 60
end
local function centre(): Thing
	local id = s.asked
	local m = if s.cell then Decor.at({ id = "tile", cx = s.cell.X, cz = s.cell.Y, r = 0 }).Position else middle()
	return Decor.snap(id, s.turns[id] or 1, m.X, m.Z)
end
-- Знак бонуса: молния, монета или четырёхлистник.
local function sign(parent: Instance, kind: string, pos: UDim2, size: number): GuiObject
	if kind == "speed" then
		return Ui.pic(parent, "bolt", pos, UDim2.fromOffset(size, size), nil, V2(0.5, 0.5))
	elseif kind == "coins" then
		return Ui.sticker(parent, "coin", pos, UDim2.fromOffset(size * 1.15, size * 1.15))
	end
	local leaf = Ui.box(parent, pos, UDim2.fromOffset(size, size), V2(0.5, 0.5))
	for pass = 1, 2 do
		local wide = size * (if pass == 1 then 0.54 else 0.38)
		for i = 0, 4 do
			local x, y = if i == 4 then 0.5 else 0.5 + (i % 2 - 0.5) * 0.44, if i == 4 then 0.5 else 0.5 + (i // 2 - 0.5) * 0.44
			local f = Ui.new("Frame", { BackgroundColor3 = if pass == 1 then Ui.WHITE else C.green, BorderSizePixel = 0, AnchorPoint = V2(0.5, 0.5), Position = UDim2.fromScale(x, y), Size = UDim2.fromOffset(wide, wide), ZIndex = pass }, leaf)
			Ui.new("UICorner", { CornerRadius = UDim.new(0.42, 0) }, f)
		end
	end
	return leaf
end
local TINT: { [string]: Color3 } = { speed = C.blue, coins = C.orange, luck = C.leaf } -- цвет карточки говорит, какой у вещи бонус
-- Нажали картинку: вещь сама встаёт ближе к середине экрана.
local function tapped(id: string)
	if not s or os.clock() - s.swallow < 0.15 then
		return
	end
	s.hand, s.asked = nil, id
	if place(id, centre()) then
		GuiService.SelectedObject = nil
	end
end
local function card(id: string, i: number)
	local it, k = Decor.items[id], s.k
	local size = s.card * k
	local shut = it.world > world() and spare(id) == 0
	local pos = UDim2.fromOffset((8 + (i - 1) % 2 * (s.card + 8)) * k, (s.top + (i - 1) // 2 * (s.card + 14)) * k)
	local b = Ui.button(s.shelf, "", pos, UDim2.fromOffset(size, size * 1.07), if shut then C.off else TINT[Decor.KIND[it.group]], function()
		tapped(id)
	end, { pic = "octo", quiet = true })
	b.frame.Name = id
	local pic = picture(b.frame, id, UDim2.fromScale(0.52, 0.51), size * 0.94);
	(pic :: any).ImageColor3 = if shut then Ui.INK else Ui.WHITE
	pic.ZIndex = 2
	-- В углу мордочка того, кто любит вещь больше всех; у закрытой мир, где она откроется.
	local chip = Ui.panel(b.frame, UDim2.new(0, -5 * k, 1, 4 * k), UDim2.fromOffset(38 * k, 38 * k), Ui.WHITE, V2(0, 1), "chip")
	chip.ZIndex = 3
	Ui.sticker(chip, if shut then "w_" .. Zones.list[it.world].id else it.fan .. ".normal", UDim2.fromScale(0.5, 0.42), UDim2.fromOffset(40 * k, 40 * k))
	local price = Ui.panel(b.frame, UDim2.new(1, 3 * k, 1, 2 * k), UDim2.fromOffset(42 * k, 26 * k), Ui.INK, V2(1, 1), "chip")
	price.ZIndex = 3
	local crate = Ui.sticker(price, "crate_1", UDim2.new(0, 13 * k, 0.5, -3 * k), UDim2.fromOffset(27 * k, 27 * k))
	local word = Ui.text(price, "", UDim2.fromOffset(24 * k, 0), UDim2.new(1, -27 * k, 1, -5), 15 * k)
	-- Сверху бонус: крупно от следующей такой, мельче от той, что после неё: одинаковые дают вдвое меньше.
	local gives = Ui.panel(b.frame, UDim2.new(0.5, 0, 0, -5 * k), UDim2.fromOffset(size + 4 * k, 25 * k), Ui.INK, V2(0.5, 0), "chip")
	gives.Name, gives.ZIndex = "Gives", 3
	sign(gives, Decor.KIND[it.group], UDim2.new(0, 14 * k, 0.5, -2 * k), 18 * k)
	local plus = Ui.text(gives, "", UDim2.fromOffset(27 * k, 0), UDim2.new(1, -27 * k, 1, -4), 15 * k, { align = Enum.TextXAlignment.Left })
	local rest = Ui.text(gives, "", UDim2.new(), UDim2.new(1, -7 * k, 1, -3), 12 * k, { align = Enum.TextXAlignment.Right, color = Ui.DIM, plain = true })
	s.cards[id] = { b = b, price = price, crate = crate, word = word, shut = shut, plus = plus, rest = rest }
end
-- Цены, числа на полке, бонусы, кошелёк и кнопки назад.
function refresh()
	if not s then
		return
	end
	s.goal = Decor.bonus(list)
	for i = #s.flights, 1, -1 do -- вещь убрали раньше, чем число долетело
		if not table.find(list, s.flights[i].at) and s.flights[i].at ~= s.news then
			if s.flights[i].box then
				s.flights[i].box:Destroy()
			end
			table.remove(s.flights, i)
		end
	end
	if s.pick and list[s.pick] then
		s.again.Text = "+" .. more(list[s.pick].id) .. "%"
	end
	for id, c in s.cards do
		local n = spare(id)
		c.price.Visible = n > 0 or not c.shut
		c.crate.Visible = n == 0
		c.word.Text = if n > 0 then "×" .. n else tostring(Decor.items[id].cost)
		c.word.Position, c.word.Size = UDim2.fromOffset(if n > 0 then 0 else 24 * s.k, 0), UDim2.new(1, if n > 0 then 0 else -27 * s.k, 1, -5)
		c.word.TextColor3 = if n > 0 then Ui.INK elseif box < Decor.items[id].cost then C.red else Ui.WHITE;
		(c.word:FindFirstChildOfClass("UIStroke") :: UIStroke).Enabled = n == 0
		Ui.paint(c.price, if n > 0 then C.yellow else Ui.INK)
		local at, plus = Decor.count(list, id), more(id)
		c.plus.Text = "+" .. plus .. "%"
		c.plus.TextColor3 = if plus > 0 then Ui.WHITE else C.off
		local next = Decor.gives(id, at + 2)
		c.rest.Text = if plus > 0 and next > 0 then "+" .. next else ""
	end
	s.purseText.Text = tostring(box)
	s.back.frame.Visible = #s.steps > 0
	s.reset.frame.Visible = #s.steps > 0 and Decor.pack(list) ~= s.start
end

-- Порядок на полке: лежит без дела, новое в этом мире, любимое своими зверями, доступное, закрытое.
function sorted(): { string }
	local data, now, mine = State.data, world(), {}
	for _, uid in data and data.team or {} do
		mine[data.pets[uid] and data.pets[uid].s or ""] = true
	end
	local rank: { [string]: number } = {}
	for _, id in Decor.order do
		local it = Decor.items[id]
		rank[id] = if spare(id) > 0 then 0 elseif it.world > now then 4 + it.world elseif it.world == now and now > 1 and Decor.count(list, id) == 0 then 1 elseif mine[it.fan] then 2 else 3
	end
	local ids = table.clone(Decor.order)
	table.sort(ids, function(a, b)
		return if rank[a] ~= rank[b] then rank[a] < rank[b] else Decor.items[a].n < Decor.items[b].n
	end)
	return ids
end

-- Выбрана вещь i: зелёные клетки и четыре кнопки вокруг.
function pick(i: number?)
	if not s then
		return
	end
	if i ~= s.pick or not i then
		s.pivot = nil
	end
	local fresh = i ~= nil and i ~= s.pick
	s.pick = i
	if i then
		s.again.Text = "+" .. more(list[i].id) .. "%"
	end
	mark(if i then { { t = list[i], color = GREEN } } else {})
	if i then
		survey(list[i], i)
	else
		blank()
	end
	for _, b in s.ring do
		b.frame.Visible = i ~= nil
		if fresh and not Env.test then
			b.scale.Scale = 0.5
			Ui.tween(b.scale, 0.22, { Scale = 1 })
		end
	end
end
-- Готово с вещью. Оранжевые площадки остаются до следующего дела: под кнопками их было не видно.
local function leave()
	local left, items = {}, s.rocking
	for _, q in if s.pick then s.laid else {} do
		if q.color == ORANGE then
			table.insert(left, q)
		end
	end
	pick(nil)
	if #left > 0 then
		lay(left)
		rock(items)
	end
end
-- Повернуть выбранную или ту, что в руке.
function turned()
	local h = s.hand
	if h and h.item then
		h.r = (h.r + 1) % 4
		h.item.t = { id = h.id, cx = 0, cz = -99, r = h.r }
		h.want = nil
		Sound.play("snow_throw", 1.3, 0.4)
	elseif s.pick then
		local i, t = s.pick, list[s.pick]
		local p = s.pivot or Decor.at(t).Position -- середина помнится, иначе за круг вещь уползёт на клетку
		local new = Decor.near(list, Decor.snap(t.id, (t.r + 1) % 4, p.X, p.Z), i)
		Sound.play("snow_throw", 1.3, 0.5)
		if new then
			shift(i, new)
			s.pivot = p
		end
	end
end
-- Ещё такая же встаёт вплотную, в ту же сторону, что и прошлая: ряд забора продолжается.
local function another()
	local t = list[s.pick]
	local w = Decor.items[t.id].w
	for _, way in { s.way, -s.way } do
		local next = { id = t.id, r = t.r, cx = t.cx + (if t.r % 2 == 0 then w * way else 0), cz = t.cz + (if t.r % 2 == 1 then w * way else 0) }
		if Decor.free(list, next) then
			s.way = way
			place(t.id, next)
			return
		end
	end
	place(t.id, t)
end
local function undo()
	local old = table.remove(s.steps)
	if old then
		load(old, true)
	end
end

-- Круглая кнопка со знаком. key: клавиша на бирке, только у компьютера.
-- pad: буква геймпада на той же бирке.
local function round(name: string, color: Color3, size: number, key: string?, pad: string, act: () -> ()): Ui.Button
	local b = Ui.button(layer, "", UDim2.new(), UDim2.fromOffset(size * s.k, size * 1.07 * s.k), color, act, { pic = "octo", anchor = V2(0.5, 0.5), press = true })
	b.frame.Name = name
	glyph(b.label.Parent :: Frame, name, size * 0.52 * s.k, color == C.yellow)
	local device = Controls.device()
	if key and device == "keys" or device == "pad" then
		Ui.tag(b.frame, if device == "pad" then pad else key :: string, UDim2.new(1, -6, 0, 6), 17, Ui.WHITE, V2(0.5, 0.5)).ZIndex = 4
	end
	return b
end
local function put(o: GuiObject, x: number, y: number)
	o.Position = UDim2.fromOffset(x * s.k, y * s.k)
end

-- Три плашки сверху: сколько процентов даёт весь двор. Полоска под числом растёт до потолка.
local learn: () -> ()
local function meters(right: number, k: number)
	local w, h = if Ui.phone() then 80 else 92, if Ui.phone() then 38 else 42
	s.meter = {}
	for i, kind in Decor.KINDS do
		local f = Ui.panel(layer, UDim2.fromOffset((right - (3 - i) * (w + 6)) * k, 12 * k), UDim2.fromOffset(w * k, h * k), Ui.INK, V2(1, 0), "chip")
		f.Name = "Bonus_" .. kind
		sign(f, kind, UDim2.new(0, 17 * k, 0.5, -3 * k), 26 * k)
		local bar, fill = Ui.bar(f, UDim2.new(0, 32 * k, 1, -14 * k), UDim2.new(1, -40 * k, 0, 6 * k), TINT[kind])
		bar.BackgroundColor3 = C.slate
		s.meter[kind] = { f = f, scale = Ui.scale(f), fill = fill, word = Ui.text(f, "", UDim2.fromOffset(31 * k, 0), UDim2.new(1, -38 * k, 1, -13 * k), 17 * k), wait = 0 }
	end
	local ask = Ui.button(layer, "?", UDim2.fromOffset((right - 3 * (w + 6)) * k, 12 * k), UDim2.fromOffset(h * k, h * k), C.slate, learn, { anchor = V2(1, 0), px = 22 * k, pic = "chip" })
	ask.label.Position, ask.label.Size = UDim2.new(), UDim2.fromScale(1, 1)
	ask.frame.Name = "Learn"
end
-- Число на плашке догоняет счёт по одному проценту; то, что ещё летит, не считается.
local function count(dt: number)
	for kind, m in s.meter do
		local goal = s.goal[kind]
		for _, f in s.flights do
			goal -= if f.kind == kind then f.n else 0
		end
		goal = math.max(0, goal)
		m.wait -= dt
		if s.now[kind] ~= goal and m.wait <= 0 then
			s.now[kind] += math.sign(goal - s.now[kind])
			m.wait, m.text = 0.05, nil
		end
		local text = "+" .. s.now[kind] .. "%"
		if m.text ~= text then
			m.text, m.word.Text = text, text
			m.fill.Size = UDim2.fromScale(s.now[kind] / Decor.TOP, 1)
		end
		m.word.TextColor3 = if s.now[kind] < goal then C.yellow elseif s.now[kind] > goal then C.red else Ui.WHITE
	end
end
-- «+6%» выскакивает над вставшей вещью, висит и по дуге уходит в свою плашку.
local function fly(dt: number)
	for i = #s.flights, 1, -1 do
		local f = s.flights[i]
		f.t += dt
		local t, k = f.t - POP, s.k
		if t < 0 then
			continue
		elseif t >= HANG + FLY then
			f.box:Destroy()
			table.remove(s.flights, i)
			local m = s.meter[f.kind]
			m.scale.Scale = 1.28
			Ui.tween(m.scale, 0.5, { Scale = 1 }, Enum.EasingStyle.Elastic)
			Sound.play("coin", 1.1, 0.5)
			continue
		end
		if not f.box or not f.box.Parent then
			f.box = Ui.panel(layer, UDim2.new(), UDim2.fromOffset(98 * k, 44 * k), TINT[f.kind], V2(0.5, 0.5), "chip")
			f.box.Name, f.box.ZIndex = "Plus", 8
			sign(f.box, f.kind, UDim2.new(0, 22 * k, 0.5, -3 * k), 32 * k)
			Ui.text(f.box, "+" .. f.n .. "%", UDim2.fromOffset(38 * k, 0), UDim2.new(1, -44 * k, 1, -5), 24 * k)
			f.size = Ui.scale(f.box)
		end
		local it = Decor.items[f.at.id]
		local from = spot(Decor.at(f.at).Position + V3(0, math.min(it.h, 9), 0)) - V2(0, 34)
		from = V2(math.clamp(from.X, s.left + 56, s.view.X - 60), math.clamp(from.Y, 80, s.view.Y - 40))
		local at = s.meter[f.kind].f.Position
		local to = V2(at.X.Offset, at.Y.Offset) / k + V2(-40, 19)
		local e = math.clamp((t - HANG) / FLY, 0, 1)
		e = e * e * (3 - 2 * e)
		local rise = 1 - math.exp(-t * 9) * math.cos(t * 17) -- выскочила, перелетела свой рост и успокоилась
		local p = from:Lerp(to, e) - V2(0, math.sin(e * math.pi) * 30 + 10 * math.min(1, t / HANG))
		put(f.box, p.X, p.Y)
		f.size.Scale = math.max(0.01, rise * (1 - 0.45 * e))
	end
end

function layout()
	layer:ClearAllChildren()
	s.mitt = nil
	if s.lesson then
		s.lesson.board = nil
	end
	local view = Env.view()
	s.view, s.k = view, screen.Size.X.Scale -- k: сколько точек экрана 720 в одном пикселе
	s.card, s.round, s.side = sizes()
	s.top, s.left = 60, 8 + s.card * 2 + 8 + 10
	local k = s.k
	-- Первая строка ниже кнопок Roblox, дальше полка уезжает под них.
	local rows = math.ceil(#s.ids / 2)
	s.shelf = Ui.new("ScrollingFrame", { Name = "Shelf", Active = true, BackgroundTransparency = 1, BorderSizePixel = 0, Size = UDim2.fromOffset(s.left * k, view.Y * k), CanvasSize = UDim2.fromOffset(0, (s.top + rows * (s.card + 14) + 14) * k), ScrollBarThickness = 0, ScrollingDirection = Enum.ScrollingDirection.Y }, layer)
	s.cards, s.todo = {}, table.clone(s.ids)
	for i = 1, math.min(#s.ids, 12) do -- что видно сразу; остальные по две за кадр
		card(table.remove(s.todo, 1) :: string, i)
	end
	s.ring = {
		round("bin", C.red, s.round, "X", "X", function()
			take(s.pick)
		end),
		round("two", C.blue, s.round, "C", "Y", another),
		round("turn", C.violet, s.round, "R", "R1", turned),
		round("check", C.green, s.round, "E", "A", function()
			Sound.play("click")
			leave()
		end),
	}
	s.close = round("cross", C.yellow, s.side, nil, "B", function()
		Sound.play("click")
		Build.close()
	end)
	s.back = round("back", C.slate, s.side, nil, "L1", undo)
	local edge = view.X - 10 - s.side / 2
	put(s.close.frame, edge, 8 + s.side / 2)
	put(s.back.frame, edge, 16 + s.side * 1.55)
	local text = L.t("build_reset")
	s.reset = Ui.button(layer, text, UDim2.fromOffset((view.X - 10) * k, (24 + s.side * 2.15) * k), UDim2.fromOffset(98 * k, 46 * k), C.slate, function()
		load(s.start, false)
	end, { anchor = V2(1, 0), px = Ui.fitpx(text, 80 * k, 18 * k, true), pic = "chip" })
	s.reset.frame.Name = "Reset"
	s.purse = Ui.panel(layer, UDim2.fromOffset((view.X - 24 - s.side) * k, 14 * k), UDim2.fromOffset(78 * k, 34 * k), Ui.INK, V2(1, 0), "chip")
	Ui.sticker(s.purse, "crate_1", UDim2.new(0, 18 * k, 0.5, -3 * k), UDim2.fromOffset(38 * k, 38 * k))
	meters(view.X - 24 - s.side - 78 - 8, k)
	local badge = Ui.panel(s.ring[2].frame, UDim2.fromScale(0.5, 1), UDim2.fromOffset(46 * k, 23 * k), Ui.INK, V2(0.5, 0.62), "chip") -- сколько даст ещё одна такая же
	badge.ZIndex = 4
	s.again = Ui.text(badge, "", UDim2.new(), UDim2.new(1, 0, 1, -4), 14 * k)
	s.purseText = Ui.text(s.purse, "", UDim2.fromOffset(34 * k, 0), UDim2.new(1, -40 * k, 1, -5), 19 * k)
	pick(s.pick)
	refresh()
end

-- Четыре кнопки вокруг вещи. Крестом не влезли: строкой над ней или под ней, и всегда целиком на экране.
local function around()
	local view, t, r = Env.view(), list[s.pick], s.round
	local lo, hi: any = V2(1e6, 1e6), V2(-1e6, -1e6)
	local w, d = Decor.size(t.id, t.r)
	local mid, h = Decor.at(t).Position, math.min(Decor.items[t.id].h, 9)
	for i = 0, 7 do
		local p = spot(mid + V3((i % 2 - 0.5) * w * CELL, i // 4 * h, (i // 2 % 2 - 0.5) * d * CELL))
		lo, hi = lo:Min(p), hi:Max(p)
	end
	local c, gap = (lo + hi) / 2, r / 2 + 8
	local x0, x1, y0, y1 = s.left + r / 2 + 4, view.X - r / 2 - 8, r / 2 + 60, view.Y - r / 2 - (if s.lesson then 62 else 12) -- сверху плашки, снизу слова обучения
	local corner = V2(view.X - 112 - r / 2, 80 + s.side * 2.15 + r / 2) -- справа вверху свои кнопки
	local function fits(p: Vector2): boolean
		return p.X >= x0 and p.X <= x1 and p.Y >= y0 and p.Y <= y1 and not (p.X > corner.X and p.Y < corner.Y)
	end
	local wide, tall = math.max((hi.X - lo.X) / 2 + gap, r * 0.95), math.max((hi.Y - lo.Y) / 2 + gap, r * 0.95)
	local at = { c - V2(wide, 0), c - V2(0, tall), c + V2(wide, 0), c + V2(0, tall) }
	local ok = true
	for _, p in at do
		ok = ok and fits(p)
	end
	if not ok then
		local step = r + 6
		for _, y in { lo.Y - gap, hi.Y + gap, math.clamp(lo.Y - gap, y0, y1) } do
			local right = if y < corner.Y then corner.X else x1
			local x = math.clamp(c.X, x0 + step * 1.5, right - step * 1.5)
			for i = 1, 4 do
				at[i] = V2(x + (i - 2.5) * step, y)
			end
			if y >= y0 and y <= y1 then
				break
			end
		end
	end
	for i, b in s.ring do
		put(b.frame, at[i].X, at[i].Y)
	end
end

---------------------------------------------------------------------------
-- Палец и мышь
---------------------------------------------------------------------------
local function cardAt(p: Vector2): string?
	for id, c in s.cards do
		local at, size = c.b.frame.AbsolutePosition - s.shelf.AbsolutePosition, c.b.frame.AbsoluteSize -- полка стоит в самом углу экрана
		if p.X >= at.X and p.Y >= at.Y and p.X <= at.X + size.X and p.Y <= at.Y + size.Y then
			return id
		end
	end
	return nil
end
local function free()
	s.shelf.ScrollingEnabled = true
	s.hand = nil
end
-- Вещь под пальцем: чуть выше него, клетки показывают, куда она встанет.
local function carry()
	local h = s.hand
	local p = h.at + h.off - V2(0, if h.touch then 34 * h.up else 0)
	local g = ground(p)
	h.item.hold = V3(math.clamp(g.X, -45, 45), 0, math.clamp(g.Z, -40, 115))
	if h.at.X < s.left then
		if h.want then
			mark({})
			blank()
		end
		h.want, h.t = nil, nil
		return
	end
	local want = Decor.snap(h.id, h.r, g.X, g.Z)
	local was = h.want
	if was and was.cx == want.cx and was.cz == want.cz and was.r == want.r then
		return
	end
	local ok = Decor.free(list, want, h.i)
	h.want, h.t = want, if ok then want else Decor.near(list, want, h.i)
	local marks = {}
	if h.t then
		table.insert(marks, { t = h.t, color = GREEN })
	end
	if not ok then
		table.insert(marks, 1, { t = want, color = RED })
	end
	mark(marks)
	if h.t then
		survey(h.t, nil, h.i)
	else
		blank()
	end
	if was then
		Sound.play("tok", if ok then 1.7 else 1.1, 0.12)
	end
end
local function lifted()
	for _, b in s.ring do
		b.frame.Visible = false
	end
	s.pick, s.pivot = nil, nil
	s.shelf.ScrollingEnabled = false
	YardDecor.voice(s.hand.id, 0.5)
	carry()
end

-- key: палец или мышь. used: нажатие уже забрала кнопка.
function Build.press(key: any, p: Vector2, touch: boolean, used: boolean)
	if not s or s.t < 0.5 then
		return
	end
	s.idle = 0
	local h = s.hand
	if h and (h.key == key or h.touch and h.key.UserInputState == Enum.UserInputState.End) then -- прошлое касание кончилось, а знака не пришло
		Build.release(h.key)
		h = s.hand
	end
	if h then
		if h.kind == "snow" and touch and h.key ~= key then -- второй палец: щипок
			h.two, h.apart, h.zoom, h.moved = { key = key, at = p }, math.max(20, (h.at - p).Magnitude), s.zoom, true
		end
		return -- вещь в руке: второй палец ничего не решает
	end
	local new: any = { key = key, start = p, at = p, touch = touch, off = V2(), up = 0 }
	if p.X < s.left then
		local id = cardAt(p)
		if id then
			new.kind, new.id = "card", id
			s.hand = new
			s.cards[id].b.scale.Scale = 0.93
			YardDecor.voice(id, 0.35)
		end
		return
	elseif used then
		return
	end
	local i = thingAt(p)
	new.kind, new.i = if i then "thing" else "snow", i
	if i then
		new.id, new.r = list[i].id, list[i].r
		local it = YardDecor.item(i)
		if it then
			YardDecor.poke(it)
		end
		YardDecor.voice(new.id, 0.3)
	end
	s.hand = new
end
function Build.drag(key: any, p: Vector2)
	local h = s and s.hand
	if not h then
		return
	elseif h.two and h.two.key == key then
		h.two.at = p
	elseif h.key ~= key then
		return
	end
	local was = h.at
	if h.key == key then
		h.at = p
	end
	if h.two then
		s.zoom = math.clamp(h.zoom * (h.at - h.two.at).Magnitude / h.apart, 1, 1.8)
		return
	end
	local way = p - h.start
	if not h.moved then
		if way.Magnitude < (if h.touch then 14 else 5) then
			return
		elseif h.kind == "card" then
			Ui.tween(s.cards[h.id].b.scale, 0.2, { Scale = 1 })
			if h.touch and math.abs(way.Y) > math.abs(way.X) then
				s.hand = nil -- листает полку
				return
			end
			local code = if own then why(h.id) else "Busy"
			if code then
				refuse(h.id, code)
				s.hand, s.swallow = nil, os.clock()
				return
			end
			h.r = s.turns[h.id] or 1
			h.item = YardDecor.lift(h.id, h.r, ground(p))
		elseif h.kind == "thing" then
			h.item = YardDecor.item(h.i)
			h.off = spot(Decor.at(list[h.i]).Position) - h.start
			if h.item then
				YardDecor.grab(h.item)
			end
		end
		h.moved = true
		if h.kind ~= "snow" then
			if h.item then
				lifted()
			else
				s.hand = nil
			end
			return
		end
	end
	if h.kind == "snow" then -- двор едет за пальцем
		local d = ground(was) - ground(p)
		s.fz += d.Z
		s.fx += d.X
	else
		carry()
	end
end
-- Палец подняли или касание потерялось: вещь падает на свой след.
function Build.release(key: any)
	local h = s and s.hand
	if not h then
		return
	elseif h.two and (h.two.key == key or h.key == key) then
		if h.key == key then
			h.key, h.at = h.two.key, h.two.at
		end
		h.start, h.two = h.at, nil
		return
	elseif h.key ~= key then
		return
	end
	free()
	if h.kind == "card" then
		Ui.tween(s.cards[h.id].b.scale, 0.2, { Scale = 1 })
		if h.item then
			s.swallow = os.clock()
			h.item.hold = nil
			if h.t and place(h.id, h.t) then
				if s.lesson then
					s.lesson.moved = true
				end
			else
				YardDecor.toss(h.item)
				Sound.play("snow_hit", 1.3, 0.4)
				pick(nil)
			end
		end
	elseif h.kind == "thing" then
		if not h.item then
			pick(h.i)
		else
			h.item.hold = nil
			if h.at.X < s.left then
				take(h.i) -- обратно на полку
			else
				h.item.t = list[h.i]
				shift(h.i, h.t or list[h.i])
			end
		end
	elseif not h.moved then
		local g = ground(h.at)
		if s.pick and math.abs(g.X) < 31.5 and g.Z > 0 and g.Z < LONG then -- ткнули в другую клетку: вещь переезжает
			local t = list[s.pick]
			local to = Decor.near(list, Decor.snap(t.id, t.r, g.X, g.Z), s.pick)
			if to then
				YardDecor.voice(t.id, 0.4)
				shift(s.pick, to)
			end
		else
			leave()
		end
	end
end

-- Крестик геймпада и стрелки: ходит вещь, а без неё рамка по клеткам. Влево с края: на полку.
local function walk(dx: number, dz: number)
	if s.pick then
		local t = list[s.pick]
		for n = 1, Decor.L do
			local to = { id = t.id, cx = t.cx + dx * n, cz = t.cz + dz * n, r = t.r }
			if Decor.free(list, to, s.pick) then
				shift(s.pick, to)
				s.pivot = nil
				return
			end
		end
		return
	end
	local c = s.cell or V2(9, 13)
	if s.cell and c.Y + dz < 0 then
		s.cell = nil
		mark({})
		GuiService.SelectedObject = s.cards[s.ids[1]].b.frame
		return
	end
	s.cell = V2(math.clamp(c.X + dx, 0, Decor.W - 1), math.clamp(c.Y + dz, 0, Decor.L - 1))
	mark({ { t = { id = "tile", cx = s.cell.X, cz = s.cell.Y, r = 0 }, color = C.yellow } })
	Sound.play("tok", 1.7, 0.12)
end
local KEYS: { [Enum.KeyCode]: () -> () } = {
	[Enum.KeyCode.C] = function()
		if s.pick then
			another()
		end
	end,
	[Enum.KeyCode.E] = function()
		leave()
	end,
	[Enum.KeyCode.Delete] = function()
		if s.pick then
			take(s.pick)
		end
	end,
	[Enum.KeyCode.Escape] = function()
		if s.pick then
			pick(nil)
		else
			Build.close()
		end
	end,
	[Enum.KeyCode.Z] = function()
		if UserInputService:IsKeyDown(Enum.KeyCode.LeftControl) or UserInputService:IsKeyDown(Enum.KeyCode.RightControl) or UserInputService:IsKeyDown(Enum.KeyCode.LeftMeta) then
			undo()
		end
	end,
	[Enum.KeyCode.ButtonL1] = undo,
	[Enum.KeyCode.ButtonA] = function()
		local at = s.cell and spot(Decor.at({ id = "tile", cx = s.cell.X, cz = s.cell.Y, r = 0 }).Position)
		pick(if s.pick or not at then nil else thingAt(at))
	end,
	[Enum.KeyCode.R] = function()
		turned()
	end,
	[Enum.KeyCode.Up] = function()
		walk(1, 0)
	end,
	[Enum.KeyCode.Down] = function()
		walk(-1, 0)
	end,
	[Enum.KeyCode.Left] = function()
		walk(0, -1)
	end,
	[Enum.KeyCode.Right] = function()
		walk(0, 1)
	end,
}
for pad, key: string in { X = "Delete", Backspace = "Delete", Return = "E", ButtonX = "Delete", ButtonY = "C", ButtonB = "Escape", ButtonR1 = "R", DPadUp = "Up", DPadDown = "Down", DPadLeft = "Left", DPadRight = "Right" } :: { [string]: string } do
	KEYS[(Enum.KeyCode :: any)[pad]] = KEYS[(Enum.KeyCode :: any)[key]]
end
function Build.cell(): Vector2 -- рамка геймпада, для проверки
	return s.cell or V2()
end
function Build.key(code: Enum.KeyCode)
	local act = KEYS[code]
	if not s or s.t < 0.5 or not act or s.hand and code ~= Enum.KeyCode.R then
		return
	end
	s.idle = 0
	if GuiService.SelectedObject and Controls.device() == "pad" then -- на полке крестик водит сам Roblox
		if code == Enum.KeyCode.ButtonB then
			GuiService.SelectedObject = nil
			walk(0, 0)
		end
		return
	end
	act()
end

---------------------------------------------------------------------------
-- Обучение: выбрал вещь, поставил, нажал галочку, закрыл. Шаг меняет только сам игрок: рукавица тащит вещь с полки, стрелка показывает, на что нажать.
-- Первый раз само, пока двор не тронут; дальше по кнопке «?». Ушёл раньше, чем поставил вещь: в следующий раз начнётся снова.
---------------------------------------------------------------------------
local function fresh(): boolean
	return Decor.novice(list, own or {}, true)
end
-- «Тренировка +6%»
local function gain(t: Thing): string
	local kind = Decor.KIND[Decor.items[t.id].group]
	return `{L.t("bonus_" .. kind)} +{Decor.gives(t.id, math.max(1, Decor.count(list, t.id)))}%`
end
-- Больше само не покажется.
local function learned()
	local data = State.data
	if data and data.settings and not data.settings.build_done then
		data.settings.build_done = true
		task.spawn(Hud.ask, "Setting", "build_done", true)
	end
end
local function quiet() -- обучение закончено или пропущено
	for _, o in { s.mitt, s.lesson.board, s.lesson.skip } :: { any } do
		o:Destroy()
	end
	s.lesson, s.mitt = nil, nil
end
function learn()
	if not s or s.t < 1 then
		return
	end
	if s.lesson then
		quiet()
	end
	s.news = nil
	pick(nil)
	s.lesson, s.idle = { t = 0, again = true }, 9
end
-- Какой сейчас шаг: видно по самому двору, поэтому «назад» и «убрать» ничего не ломают.
local function stage(l: any): string
	if l.empty then
		l.seen = l.seen or s.pick ~= nil
		if not l.seen then
			return "tap"
		end
	elseif not s.news then
		return "take"
	end
	return if not s.pick then "exit" elseif l.moved then "tick" else "move"
end
-- Что брать и куда ставить. Нет ни ящиков, ни вещей на полке: новичку дарит сервер, остальные учатся на том, что уже стоит.
local function prepare(l: any): boolean
	if not own or #queue > 0 then
		return false
	end
	if not l.again and not fresh() then
		s.lesson = nil
		return false
	end
	for _, id in s.ids do
		if not l.id and not why(id) then
			l.id = id
		end
	end
	if not l.id and not l.again and not l.asked then
		l.asked = true
		table.insert(queue, { q = { op = "gift" }, L = Decor.pack(list) })
		pump()
		return false
	end
	l.empty = l.id == nil
	if l.empty and #list == 0 then
		s.lesson, Hud.taught = nil, true -- учиться не на чем: шаг обучения дальше не держит
		Hud.toast(L.t("build_box"))
		return false
	end
	l.ready = true
	return true
end
-- Слова снизу и «Пропустить».
local function say(l: any, text: string)
	if l.board and l.text == text then
		return
	end
	if not l.board then
		local word = L.t("skip")
		local wide = math.min(130, Ui.wide(word, 17) + 34)
		l.skip = Ui.button(layer, word, UDim2.fromOffset((s.view.X - 10) * s.k, (s.view.Y - 10) * s.k), UDim2.fromOffset(wide * s.k, 42 * s.k), C.slate, function()
			learned()
			Hud.taught = true
			quiet()
			mark({})
			pick(s.pick)
		end, { anchor = V2(1, 1), px = Ui.fitpx(word, (wide - 26) * s.k, 17 * s.k, true), pic = "chip" }).frame
		l.skip.Name, l.wide = "Skip", wide
		l.board = Ui.panel(layer, UDim2.new(), UDim2.new(), C.yellow, V2(0.5, 1), "chip")
		l.board.Name, l.size = "Lesson", Ui.scale(l.board)
		l.word = Ui.text(l.board, "", UDim2.new(), UDim2.new(1, 0, 1, -5), 22 * s.k, { color = Ui.INK })
	end
	l.text, l.word.Text = text, text
	local room = s.view.X - s.left - l.wide - 34
	local px = Ui.fitpx(text, (room - 34) * s.k, 22 * s.k, true)
	l.word.TextSize = px
	l.board.Size = UDim2.fromOffset(Ui.wide(text, px) + 34 * s.k, 46 * s.k)
	put(l.board, s.left + 8 + room / 2, s.view.Y - 8)
	l.size.Scale = 0.8
	Ui.tween(l.size, 0.3, { Scale = 1 })
end
local function centreOf(o: GuiObject): Vector2 -- середина кнопки в пикселях
	local a = o.AnchorPoint
	return V2(o.Position.X.Offset + o.Size.X.Offset * (0.5 - a.X), o.Position.Y.Offset + o.Size.Y.Offset * (0.5 - a.Y)) / s.k
end
-- Слова внизу экрана: наверху они закрыли бы плашку, куда как раз летит число.
local function remind(dt: number)
	if s.lesson then -- там слова обучения, эти подождут
		return
	end
	told = true
	s.note -= dt
	local f = layer:FindFirstChild("Note")
	if s.note <= 0 then
		s.note = nil
		if f then
			f:Destroy()
		end
	elseif not f then
		local text, room = L.t("build_half"), s.view.X - s.left - 20
		local px = Ui.fitpx(text, (room - 34) * s.k, 20 * s.k, true)
		local board = Ui.panel(layer, UDim2.new(), UDim2.fromOffset(Ui.wide(text, px) + 34 * s.k, 44 * s.k), C.yellow, V2(0.5, 1), "chip")
		board.Name = "Note"
		Ui.text(board, text, UDim2.new(), UDim2.new(1, 0, 1, -5), px, { color = Ui.INK })
		put(board, s.left + 8 + room / 2, s.view.Y - 8)
		local size = Ui.scale(board)
		size.Scale = 0.8
		Ui.tween(size, 0.3, { Scale = 1 })
	end
end
local function guide(dt: number)
	if s.note then
		remind(dt)
	end
	local l = s.lesson
	if not l then
		return
	end
	l.t += dt
	s.idle += dt
	if l.t < 0.6 or not l.ready and not prepare(l) then
		return
	end
	local now = stage(l)
	if now ~= l.now then
		if now ~= "take" and now ~= "tap" and not l.again then
			learned()
		end
		if now == "take" or now == "tap" then
			l.moved = false
		end
		if now == "take" and Controls.device() == "pad" then
			GuiService.SelectedObject = s.cards[l.id].b.frame
		end
		l.now, l.t = now, 0.6
		if s.mitt then
			s.mitt:Destroy()
			s.mitt = nil
		end
		l.to = nil
	end
	local thing = if s.pick then list[s.pick] else nil
	say(l, if now == "tick" then L.t("bl_tick", gain(thing :: Thing)) else L.t("bl_" .. (if now == "take" and s.hand and s.hand.id then "move" else now)))
	-- Рукавица и стрелка. Пока игрок сам водит пальцем, её нет.
	local t = l.t - 0.6
	if s.hand or s.idle < 0.7 then
		if s.mitt then
			s.mitt.Visible = false
		end
		l.t = 0.6
		if l.lit then
			l.lit = false
			if not s.pick and not (s.hand and s.hand.item) then
				mark({})
			end
		end
		return
	end
	local haul = now == "take" and Controls.device() ~= "pad"
	if not s.mitt then
		s.mitt = Ui.box(layer, UDim2.new(), UDim2.fromOffset(90 * s.k, 90 * s.k), V2(0.5, 0.5))
		s.mitt.Name, s.mitt.ZIndex = "Mitt", 9
		if haul then
			l.pic = picture(s.mitt, l.id, UDim2.fromScale(0.36, 0.3), 74 * s.k)
			l.mitt = Ui.sticker(s.mitt, "snow_mitt", UDim2.fromScale(0.6, 0.66), UDim2.fromScale(0.9, 0.9))
			l.mitt.ZIndex, l.grip = 3, Ui.scale(s.mitt)
		else
			for i = 0, 8 do -- стрелка с чернильным кантом
				local a = i * math.pi / 4
				local o = if i == 8 then V2() else V2(math.cos(a), math.sin(a)) * 4 * s.k
				Ui.pic(s.mitt, "arrow", UDim2.new(0.5, o.X, 0.5, o.Y), UDim2.fromOffset(60 * s.k, 60 * s.k), if i == 8 then C.yellow else Ui.INK, V2(0.5, 0.5)).ZIndex = if i == 8 then 2 else 1
			end
		end
	end
	s.mitt.Visible = true
	if haul then
		if not l.to then
			local m = middle()
			l.to = Decor.near(list, Decor.snap(l.id, 1, m.X, m.Z))
			l.to = l.to or { id = l.id, cx = 8, cz = 12, r = 0 }
		end
		-- 0,4 с подошла, 0,2 сжала, 1,1 везёт по дуге, 0,3 отпустила, 0,5 пауза.
		t %= 2.5
		local from, to = centreOf(s.cards[l.id].b.frame) - V2(0, s.shelf.CanvasPosition.Y / s.k), spot(Decor.at(l.to).Position)
		local e = math.clamp((t - 0.6) / 1.1, 0, 1)
		e = e * e * (3 - 2 * e)
		local p = from:Lerp(to, e) - V2(0, math.sin(e * math.pi) * 46)
		put(s.mitt, p.X + math.max(0, 0.4 - t) * 60, p.Y + math.max(0, 0.4 - t) * 90)
		local shut = math.clamp((t - 0.4) / 0.2, 0, 1) - math.clamp((t - 1.7) / 0.15, 0, 1)
		l.grip.Scale = 1.1 - 0.16 * shut
		l.mitt.ImageTransparency = 0.15 + 0.85 * (math.clamp(1 - t / 0.25, 0, 1) + math.clamp((t - 1.9) / 0.2, 0, 1))
		l.pic.Visible = t > 0.45 and t < 1.75
		local lit = t > 0.9 and t < 2 and not s.pick
		if lit ~= l.lit then
			l.lit = lit
			if not s.pick then
				mark(if lit then { { t = l.to, color = GREEN } } else {})
			end
		end
		return
	end
	local to: Vector2, turn, gap = nil :: any, -45, s.round * 0.3 -- стрелка снизу слева, чтобы не закрыть кнопку
	if now == "take" then
		to, turn, gap = centreOf(s.cards[l.id].b.frame) - V2(0, s.shelf.CanvasPosition.Y / s.k), 180, s.card * 0.4
	elseif now == "tap" then
		to = spot(Decor.at(list[1]).Position)
	elseif now == "move" then
		if not l.to then -- в сторону от вещи, туда, где видно
			local q: Thing = thing :: Thing
			local p = Decor.at(q).Position
			l.to = Decor.near(list, Decor.snap(q.id, q.r, p.X + (if p.X > 0 then -14 else 14), p.Z + 14), s.pick) or q
			mark({ { t = q, color = GREEN }, { t = l.to, color = C.yellow } })
		end
		to, gap = spot(Decor.at(l.to).Position), 0
	else
		to = centreOf(if now == "tick" then s.ring[4].frame else s.close.frame)
	end
	-- Тычет в цель: разгон, короткий удар, отскок.
	local u = t % 0.9 / 0.9
	local back = if u < 0.35 then 1 - (u / 0.35) ^ 2 else math.sin((u - 0.35) / 0.65 * math.pi / 2)
	local way = math.rad(turn)
	local at = to - V2(math.cos(way), math.sin(way)) * (gap + 32 + 13 * back)
	put(s.mitt, at.X, at.Y)
	s.mitt.Rotation = turn
end

---------------------------------------------------------------------------
-- Вход и выход
---------------------------------------------------------------------------
local function body(): BasePart?
	local char = Env.player.Character
	return char and char:FindFirstChild("HumanoidRootPart") :: BasePart?
end
local controls: any = nil
local function steer(on: boolean) -- ноги и стик: пока строят, персонаж стоит
	local scripts = Env.player:FindFirstChild("PlayerScripts")
	local module = scripts and scripts:FindFirstChild("PlayerModule")
	if not controls and module then
		controls = (require :: any)(module):GetControls()
	end
	if controls then
		if on then
			controls:Enable()
		else
			controls:Disable()
		end
	end
	GuiService.TouchControlsEnabled = on
end
Build.steer = steer
Build.stays = nil :: (() -> ())? -- что стройка не прерывает: зверь под игроком стоит и ждёт

function Build.open()
	local plot, root = Env.player:GetAttribute("Plot") :: number?, body()
	if s or not plot or not root or not Hud.free() or Hud.training or World.indoors or Env.player:GetAttribute("Running") == true then
		return
	end
	out = nil
	Camp.leave(Build.stays)
	local base = Plots.yard(plot)
	if ((base * CF(0, 0, LONG / 2)).Position - root.Position).Magnitude > LONG / 2 + 51 then
		root.CFrame = State.campSpawn() -- строить позвали издалека: сразу у своего двора
		Env.camera().CFrame = CFrame.lookAt((root.CFrame * CF(0, 6, 13)).Position, root.Position)
	end
	if not led then
		list = Decor.unpack(Env.player:GetAttribute("Decor"))
		box = (Env.player:GetAttribute("Box") :: number?) or 0
	end
	local cam = Env.camera()
	local folder = Instance.new("Folder")
	folder.Name, folder.Parent = "Build", Rig.root
	s = {
		base = base, t = 0, from = cam.CFrame, fov = cam.FieldOfView, back = nil, zoomed = math.clamp((cam.CFrame.Position - cam.Focus.Position).Magnitude, 8, 40),
		zoom = 1, fz = LONG / 2, fx = 0, char = Env.player.Character, folder = folder, lines = {}, cells = {}, pads = {}, laid = {}, shut = false, rocking = {}, flights = {}, meter = {}, goal = Decor.bonus(list), now = Decor.bonus(list), idle = 9, home = Yards.home(Env.player:GetAttribute("Home") :: string?),
		steps = {}, turns = {}, way = 1, swallow = 0, start = Decor.pack(list), ids = {}, wide = Env.view().X >= Env.view().Y,
	}
	for i = 1, Decor.W + Decor.L + 2 do
		s.lines[i] = Make.part(V3(0.1, 0.04, 0.1), CFrame.identity, Ui.WHITE, folder)
		s.lines[i].CastShadow = false
	end
	grid(0)
	s.ids = sorted()
	local data = State.data
	s.lesson = if Hud.teach then { t = 0, again = not fresh() } elseif data and data.settings and not data.settings.build_done and fresh() then { t = 0 } else nil -- teach: шаг обучения игре
	layer.Visible, Env.build = true, true
	layout()
	Hud.hush()
	Hud.show(false)
	steer(false)
	Sound.play("snow_throw", 0.8, 0.5)
	-- Что куплено и сколько ящиков, знает сервер.
	local mine = s
	task.spawn(function()
		while s == mine and #queue == 0 do
			local r = Net.Request("Yard.Edit", { op = "load", rev = -1 })
			if s ~= mine or #queue > 0 then
				return
			elseif r.data then
				rev, own, box = r.data.rev, r.data.own, r.data.box
				if #s.steps == 0 and r.data.L ~= Decor.pack(list) then
					list, s.start = Decor.unpack(r.data.L), r.data.L
					s.now = Decor.bonus(list)
					show()
				end
				if #s.steps == 0 and not s.hand then -- что лежит на полке, стало известно только теперь
					local ids = sorted()
					if table.concat(ids, " ") ~= table.concat(s.ids, " ") then
						s.ids = ids
						layout()
					end
				end
				refresh()
				return
			end
			task.wait(0.5)
		end
	end)
end

-- Одна дорога наружу на все случаи: управление, экран лагеря, вещь из руки.
local function restore()
	local was = s
	rock({})
	local h = was.hand
	if h and h.item then
		h.item.hold = nil
		if h.kind == "card" then
			YardDecor.toss(h.item)
		else
			h.item.t = list[h.i]
		end
	end
	s = nil
	was.folder:Destroy()
	layer.Visible, Env.build = false, false
	layer:ClearAllChildren()
	GuiService.SelectedObject = nil
	steer(true)
	Hud.show(true)
	ledTill = os.clock() + 4
end
local function camera()
	local cam = Env.camera()
	cam.CameraType, cam.FieldOfView = Enum.CameraType.Custom, 70
end
-- Заезд, вызов друга, смерть: всё сразу, без спуска камеры.
function Build.quit()
	if s then
		restore()
		camera()
	elseif out then
		out = nil
		camera()
	end
end
-- Крест: камера опускается за спину и смотрит на новую вещь.
function Build.close()
	if not s then
		return
	end
	Hud.taught = Hud.taught or s.news ~= nil
	local news, base, from, zoomed, look, taught = s.news, s.base, s.cam, s.zoomed, s.from.LookVector, s.lesson ~= nil
	restore()
	out = { t = 0, from = from, zoom = zoomed, look = look, at = if news then (base * Decor.at(news)).Position + V3(0, Decor.items[news.id].h * 0.35, 0) else nil }
	if news and Build.come then
		Build.come(news)
	end
	if news and taught then -- последнее слово обучения уже в лагере, пока зверь бежит к вещи
		Hud.toast(L.t("bl_end", gain(news)))
	end
end
local function descend(dt: number)
	local root, cam = body(), Env.camera()
	out.t += dt
	local e = math.min(1, out.t / RISE)
	if not root or e >= 1 then
		out = nil
		camera()
		return
	end
	local focus = root.Position + V3(0, 1.5, 0)
	local way = (if out.at then out.at - focus else out.look) * V3(1, 0, 1)
	way = if way.Magnitude > 1 then way.Unit else V3(0, 0, -1)
	local to = CFrame.lookAt(focus + (V3(0, 0.36, 0) - way).Unit * out.zoom, focus)
	e = 1 - (1 - e) ^ 3
	cam.CameraType = Enum.CameraType.Scriptable
	cam.CFrame, cam.FieldOfView = out.from:Lerp(to, e), FOV + (70 - FOV) * e
end

function Build.update(dt: number)
	Decor.shut = Yards.crate(Env.player:GetAttribute("Crate"))
	if led and not s and #queue == 0 and (Env.player:GetAttribute("Decor") == Decor.pack(list) or os.clock() > ledTill) then
		led = false
		YardDecor.mine(nil)
	end
	if out then
		descend(dt)
	end
	if not s then
		return
	end
	local char, view = Env.player.Character, Env.view()
	local hum = char and char:FindFirstChildOfClass("Humanoid")
	if char ~= s.char or not hum or hum.Health <= 0 or Hud.home() or Hud.training or World.indoors or (view.X >= view.Y) ~= s.wide then
		Build.quit()
		return
	elseif view ~= s.view then
		Ui.fit()
		layout()
	end
	for _ = 1, math.min(2, #s.todo) do
		card(table.remove(s.todo, 1) :: string, #s.ids - #s.todo)
		if #s.todo == 0 then
			refresh()
		end
	end
	-- Камера: взлёт, потом мягко догоняет место, до которого пролистали.
	s.t = math.min(1, s.t + dt / RISE)
	local h = s.hand
	if h and h.item then
		h.up += (1 - h.up) * (1 - math.exp(-dt * 14))
		local edge = if h.at.X > view.X - 36 then 1 elseif h.at.X >= s.left and h.at.X < s.left + 26 then -1 else 0
		s.fz += edge * 34 * dt
		carry()
	end
	local x, z, D = aim()
	local k = if s.x and s.t >= 1 then 1 - math.exp(-dt * 16) else 1
	s.x, s.z, s.D = (s.x or x) + (x - (s.x or x)) * k, (s.z or z) + (z - (s.z or z)) * k, (s.D or D) + (D - (s.D or D)) * k
	local cam, to = Env.camera(), frame(s.x, s.z, s.D)
	local e = s.t * s.t * s.t * (s.t * (s.t * 6 - 15) + 10)
	s.cam = to
	cam.CameraType = Enum.CameraType.Scriptable
	cam.CFrame = s.from:Lerp(to, e) * Fx.shakeOffset(dt)
	cam.FieldOfView = s.fov + (FOV - s.fov) * e
	if s.drawn ~= 1 then
		s.drawn = math.clamp(s.t * 1.6 - 0.6, 0, 1)
		grid(s.drawn)
	end
	fly(dt)
	count(dt)
	guide(dt)
	if s.survey then
		Kit.slice(s.survey, os.clock() + SLICE)
		if s.survey and coroutine.status(s.survey) == "dead" then
			s.survey = nil
		end
	end
	if s.pick then
		around()
	end
end

function Build.init()
	screen = Ui.screen("Build", 2)
	layer = Ui.box(screen, UDim2.new(), UDim2.fromScale(1, 1))
	layer.Visible = false
	Hud.build_ = Build.open
	local function at(input: InputObject): Vector2
		return V2(input.Position.X, input.Position.Y) + (GuiService:GetGuiInset())
	end
	local Kind = Enum.UserInputType
	UserInputService.InputBegan:Connect(function(input: InputObject, used: boolean)
		if not s then
			return
		elseif input.UserInputType == Kind.Touch then
			Build.press(input, at(input), true, used)
		elseif input.UserInputType == Kind.MouseButton1 then
			Build.press("mouse", at(input), false, used)
		elseif KEYS[input.KeyCode] and not UserInputService:GetFocusedTextBox() then
			Build.key(input.KeyCode)
		end
	end)
	UserInputService.InputChanged:Connect(function(input: InputObject, used: boolean)
		if not s then
			return
		elseif input.UserInputType == Kind.Touch then
			Build.drag(input, at(input))
		elseif input.UserInputType == Kind.MouseMovement then
			Build.drag("mouse", at(input))
		elseif input.UserInputType == Kind.MouseWheel and at(input).X >= s.left then
			if s.pick or s.hand then
				turned()
			else
				s.zoom = math.clamp(s.zoom * (if input.Position.Z > 0 then 1.12 else 1 / 1.12), 1, 1.8)
			end
		end
	end)
	UserInputService.InputEnded:Connect(function(input: InputObject)
		if input.UserInputType == Kind.Touch then
			Build.release(input)
		elseif input.UserInputType == Kind.MouseButton1 then
			Build.release("mouse")
		end
	end)
	UserInputService.WindowFocusReleased:Connect(function()
		if s and s.hand then
			Build.release(s.hand.key)
		end
	end)
end

return Build
