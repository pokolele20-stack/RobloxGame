--!strict
-- Приборы и карточки гонки вдвоём: вызов, выбор мира, полоса с двумя лицами, отсчёт, итог.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shared = ReplicatedStorage:WaitForChild("Shared")
local Rules = require(Shared:WaitForChild("Duel"))
local Zones = require(Shared:WaitForChild("Zones"))
local Eggs = require(Shared:WaitForChild("Eggs"))
local Env = require(script.Parent.Env)
local L = require(script.Parent.L10n)
local Sound = require(script.Parent.Sound)
local State = require(script.Parent.State)
local Ui = require(script.Parent.Ui)

local DH = {}
local C, V2 = Ui.C, Vector2.new
local LEFT = Enum.TextXAlignment.Left
local MINUS = utf8.char(0x2212)

function DH.face(parent: Instance, id: number, pos: UDim2, size: number, color: Color3?): Frame
	local ring = Ui.new("Frame", { BackgroundColor3 = color or Ui.WHITE, AnchorPoint = V2(0.5, 0.5), Position = pos, Size = UDim2.fromOffset(size, size), BorderSizePixel = 0 }, parent)
	Ui.new("UICorner", { CornerRadius = UDim.new(0.5, 0) }, ring)
	local pic = Ui.new("ImageLabel", { BackgroundColor3 = C.slate, BorderSizePixel = 0, Image = `rbxthumb://type=AvatarHeadShot&id={id}&w=150&h=150`, AnchorPoint = V2(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.new(1, -8, 1, -8) }, ring)
	Ui.new("UICorner", { CornerRadius = UDim.new(0.5, 0) }, pic)
	return ring
end

-- Телефон: карточки крупнее, чтобы попасть пальцем.
local function grow(f: GuiObject): number
	local k = if Ui.phone() then 1.4 else 1
	Ui.scale(f, k)
	return k
end

-- Ряд открытых миров: мир своей дорожки или куда едут общие сани (ride). Закрытых тут нет: выбирать не из чего, а место они занимают.
local lane: number?, trip: number? = nil, nil
-- Самый дальний мир. В гонку: куда уже доезжал сам. В общих санях ещё и «Скорость», как в обычном заезде.
function DH.most(ride: boolean?): number
	local data = State.data
	return if not data then 1 elseif ride then Zones.from(data.speed, data.best) else Zones.indexAt(data.best)
end
function DH.world(ride: boolean?): number
	local most = DH.most(ride)
	return math.clamp((if ride then trip else lane) or most, 1, most)
end
-- only: мир уже назван первому другу, второй едет туда же.
function DH.worlds(parent: Instance, pos: UDim2, wide: number, ride: boolean?, only: number?): Frame
	local first, open = only or 1, only or DH.most(ride)
	local chosen = only or DH.world(ride)
	local step = math.min(64, wide / (open - first + 1))
	local row = Ui.box(parent, pos, UDim2.fromOffset(wide, 88), V2(0.5, 0))
	row.Name = "Worlds"
	local cells: { Ui.Button } = {}
	local name = Ui.text(row, "", UDim2.new(0.5, 0, 0, 60), UDim2.new(1, 0, 0, 26), 20, { anchor = V2(0.5, 0) })
	local function paint()
		for i, b in cells do
			b.set(if i == chosen then C.yellow else C.slate)
		end
		name.Text = L.t(if ride then "to_world" else "duel_lane", L.t("z_" .. Zones.list[chosen].id))
		name.TextSize = Ui.fitpx(name.Text, wide, 20, true)
	end
	for i = first, open do
		local size = math.min(step, 60)
		cells[i] = Ui.button(row, "", UDim2.new(0.5, (i - (first + open) / 2) * step, 0, 0), UDim2.fromOffset(step - 2, 58), C.slate, function()
			chosen = i
			if ride then
				trip = i
			else
				lane = i
			end
			paint()
		end, { anchor = V2(0.5, 0), pic = "chip", quiet = true })
		cells[i].frame.Name = "World" .. i
		Ui.sticker(cells[i].frame, "w_" .. Zones.list[i].id, UDim2.new(0.5, 0, 0.5, -3), UDim2.fromOffset(size - 6, size - 6))
	end
	paint()
	return row
end

local top: Frame, layer: Frame -- поверх лагеря и гонки
local calls: Frame -- вызовы и ответы на них: лист итога (6) их не закрывает
function DH.init()
	layer, top = Ui.screen("Duel", 3)
	calls = select(2, Ui.screen("Call", 8))
end

-- Условия равны: одна строка под выбором мира, на вызове и на выезде.
local function fair(parent: Instance, at: UDim2, wide: number, px: number, over: boolean?): TextLabel
	local text = L.t("duel_fair")
	return Ui.text(parent, text, at, UDim2.fromOffset(wide, px + 8), Ui.fitpx(text, wide - 4, px, true), { anchor = V2(0.5, 0), over = over })
end

local invite: ImageLabel? = nil -- вызов
local strip: ImageLabel? = nil -- полоска о друге
DH.off = nil :: (() -> ())? -- на зов ответили отказом: его больше никто не ждёт. Ставит Together
function DH.closeStrip()
	if strip then
		strip:Destroy()
		strip = nil
	end
end
function DH.closeInvite()
	if invite then
		invite:Destroy()
		invite = nil
	end
end
-- Вызов пришёл. Карточка сверху, 15 секунд на ответ.
-- wait: второму в те же сани времени меньше.
function DH.invite(info: { id: number, name: string, world: number, wait: number?, wins: number?, ride: boolean?, gift: boolean? }, answer: (yes: boolean) -> ())
	DH.closeInvite()
	DH.closeStrip()
	local f = Ui.panel(calls, UDim2.new(0.5, 0, 0, 2), UDim2.fromOffset(640, if info.ride then (if info.gift then 248 else 204) else 290), C.blue, V2(0.5, 0), "card")
	f.Name, f.Active = "Invite", true
	invite = f
	local k = grow(f)
	Ui.rays(f, UDim2.fromOffset(78, 74), 0.2)
	DH.face(f, info.id, UDim2.fromOffset(78, 74), 108, C.yellow)
	Ui.text(f, info.name, UDim2.fromOffset(148, 14), UDim2.fromOffset(330, 42), Ui.fitpx(info.name, 330, 36, true), { align = LEFT, raw = true })
	Ui.text(f, L.t(if info.ride then "pair_wants" else "duel_wants"), UDim2.fromOffset(148, 56), UDim2.fromOffset(330, 30), 25, { align = LEFT })
	-- Его мир подписан: рядом ряд моих.
	Ui.sticker(f, "w_" .. Zones.list[info.world].id, UDim2.new(1, -88, 0, 50), UDim2.fromOffset(104, 104)).Rotation = 5
	local where = L.t(if info.ride then "z_" .. Zones.list[info.world].id else "duel_their") -- в чужие сани: куда едем
	Ui.text(f, where, UDim2.new(1, -88, 0, 98), UDim2.fromOffset(170, 26), Ui.fitpx(where, 160, 20, true), { anchor = V2(0.5, 0) })
	if info.ride and info.gift then
		Ui.sticker(f, Eggs.forZone(1), UDim2.fromOffset(78, 156), UDim2.fromOffset(62, 62)).Rotation = -8
		Ui.text(f, L.t("to_gift"), UDim2.fromOffset(148, 124), UDim2.fromOffset(470, 32), Ui.fitpx(L.t("to_gift"), 460, 22, true), { align = LEFT, color = C.yellow })
	end
	local _, fill = Ui.bar(f, UDim2.fromOffset(148, 98), UDim2.fromOffset(330, 16), C.yellow)
	if not info.ride then -- в чужих санях мир выбирает хозяин
		DH.worlds(f, UDim2.new(0, 230, 0, 144), 428)
		fair(f, UDim2.fromOffset(230, 234), 420, 21)
	end
	local function done(yes: boolean)
		DH.closeInvite()
		answer(yes)
	end
	Ui.button(f, L.t(if info.ride then "pair_yes" else "duel_yes"), if info.ride then UDim2.new(0, 330, 1, -16) else UDim2.new(1, -18, 1, -74), UDim2.fromOffset(if info.ride then 182 else 172, 62), C.green, function()
		done(true)
	end, { anchor = V2(1, 1), px = 28 }).frame.Name = "Yes"
	Ui.button(f, L.t("duel_no"), if info.ride then UDim2.new(0, 478, 1, -16) else UDim2.new(1, -18, 1, -16), UDim2.fromOffset(if info.ride then 136 else 172, if info.ride then 62 else 52), C.slate, function()
		done(false)
	end, { anchor = V2(1, 1), px = 22 }).frame.Name = "No"
	Sound.play("zone", 1.2)
	if Env.test then
		fill.Size = UDim2.fromScale(0.7, 1)
		return
	end
	local rest = f.Position
	f.Position = UDim2.new(0.5, 0, 0, -330 * k)
	Ui.tween(f, 0.4, { Position = rest })
	local wait = info.wait or Rules.ANSWER
	fill.Size = UDim2.fromScale(math.clamp(wait / Rules.ANSWER, 0, 1), 1)
	Ui.tween(fill, wait, { Size = UDim2.fromScale(0, 1) }, Enum.EasingStyle.Linear)
	task.delay(wait, function()
		if invite == f then
			DH.closeInvite()
		end
	end)
end

local card: ImageLabel? = nil -- открытая карточка: игрок, выбор попутчика, лист пассажира
local ask: Ui.Button? = nil
local lift: Ui.Button? = nil -- вторая кнопка: позвать в свои сани
local lanes: Frame?, hold: Frame? = nil, nil -- ряд миров, а пока ждём ответа, вместо него строка и полоса
local called = "" -- кого зовём
function DH.closeCard()
	if card then
		card:Destroy()
		card, ask, lift, lanes, hold = nil, nil, nil, nil, nil
	end
end

export type Mate = { id: number, name: string, busy: boolean, pal: boolean }
-- Полоска о друге на месте вызова: лицо, имя и что с ним. wait: столько ждём ответа, stop: передумал, more: позвать ещё одного. also: зовём сразу двоих. world: куда зовём.
function DH.strip(id: number, name: string, word: string, wait: number?, stop: (() -> ())?, more: (() -> ())?, also: Mate?, world: number?)
	local cut = if more then 80 else 0 -- со второй кнопкой строка короче: справа на экране задания
	DH.closeStrip()
	local f = Ui.panel(calls, UDim2.new(0.5, 0, 0, 2), UDim2.fromOffset((if stop then 560 else 480) + (if more then 104 else 0) - cut, 118), C.blue, V2(0.5, 0), "card")
	f.Name, f.Active = "Strip", true
	strip = f
	local k = grow(f)
	if also then
		DH.face(f, also.id, UDim2.fromOffset(82, 66), 64, C.yellow)
		DH.face(f, id, UDim2.fromOffset(44, 44), 64, C.yellow)
		name = `{name}, {also.name}`
	else
		DH.face(f, id, UDim2.fromOffset(62, 54), 88, C.yellow)
	end
	Ui.text(f, name, UDim2.fromOffset(120, 12), UDim2.fromOffset(340 - (if stop then 20 else 0) - cut, 38), Ui.fitpx(name, 310 - cut, 31, true), { align = LEFT, raw = true })
	if world then
		Ui.sticker(f, "w_" .. Zones.list[world].id, UDim2.fromOffset(26, 88), UDim2.fromOffset(54, 54)).Name = "Where" .. world
	end
	Ui.text(f, L.t(word), UDim2.fromOffset(120, 48), UDim2.fromOffset(330 - cut, 28), Ui.fitpx(L.t(word), 322 - cut, 23, true), { align = LEFT })
	local rest = f.Position
	if not Env.test then
		f.Position = UDim2.new(0.5, 0, 0, -140 * k)
		Ui.tween(f, 0.3, { Position = rest })
	end
	if wait then
		local _, fill = Ui.bar(f, UDim2.fromOffset(120, 82), UDim2.fromOffset(300 - cut, 14), C.yellow)
		fill.Size = UDim2.fromScale(if Env.test then 0.7 else math.clamp(wait / Rules.ANSWER, 0, 1), 1)
		if not Env.test then
			Ui.tween(fill, wait, { Size = UDim2.fromScale(0, 1) }, Enum.EasingStyle.Linear)
		end
	end
	if more then
		Ui.button(f, L.t("to_more"), UDim2.new(1, -138, 0.5, -3), UDim2.fromOffset(92, 60), C.green, more, { anchor = V2(1, 0.5), px = 26 }).frame.Name = "More"
	end
	if stop then
		Ui.button(f, L.t("duel_stop"), UDim2.new(1, -16, 0.5, -3), UDim2.fromOffset(112, 60), C.slate, stop, { anchor = V2(1, 0.5), px = 20 }).frame.Name = "Stop"
	end
	task.delay(if wait then wait + 2 else 6, function()
		if strip == f then
			DH.closeStrip()
		end
	end)
end

-- Кого взять в сани: лица тех, кто на сервере, друзья первыми, и дверь к друзьям в Roblox. how: показать, чем вдвоём лучше.
-- Нажатие отмечает, most: сколько можно отметить; зовут всех отмеченных разом, иначе первый успел бы согласиться и уехать.
-- mark: кто отмечен сразу, only: мир уже назван первому.
function DH.pick(list: { Mate }, most: number, choose: (picked: { number }) -> (), out: (() -> ())?, close: () -> (), how: (() -> ())?, mark: number?, only: number?)
	DH.closeCard()
	local cells = #list + (if out then 1 else 0)
	local cols = if cells <= 4 then math.max(cells, 2) elseif cells <= 6 then 3 else 4
	local rows = math.ceil(cells / cols)
	local f = Ui.panel(layer, UDim2.fromScale(0.5, 0.5), UDim2.fromOffset(math.max(if DH.most(true) > 6 and not only then 600 else 440, cols * 138 + 40), 272 + rows * 158), C.violet, V2(0.5, 0.5), "card")
	card = f
	f.Name, f.Active = "Pick", true
	Ui.scale(f, if Ui.phone() then math.min(1.4, 640 / f.Size.Y.Offset) else 1) -- два ряда с кнопкой в полный рост на телефон не влезли бы
	Ui.rays(f, UDim2.fromScale(0.5, 0.5), 0.14)
	Ui.text(f, L.t("to_who"), UDim2.new(0.5, 0, 0, 14), UDim2.new(1, -120, 0, 46), Ui.fitpx(L.t("to_who"), 320, 32, true), { anchor = V2(0.5, 0) })
	local function cell(i: number, color: Color3, name: string, act: () -> ()): Ui.Button
		local row = (i - 1) // cols
		local width = math.min(cols, cells - row * cols)
		local b = Ui.button(f, "", UDim2.new(0.5, ((i - 1) % cols - (width - 1) / 2) * 138, 0, 72 + row * 158), UDim2.fromOffset(130, 148), color, act, { anchor = V2(0.5, 0), pic = "card" })
		b.frame.Name = name
		return b
	end
	-- Куда едем: под лицами, над кнопкой.
	DH.worlds(f, UDim2.new(0.5, 0, 0, 82 + rows * 158), f.Size.X.Offset - 48, true, only)
	local picked: { number } = if mark then { mark } else {}
	local marks: { () -> () } = {}
	local go: Ui.Button
	local function show()
		for _, mark in marks do
			mark()
		end
		go.set(if #picked > 0 then C.green else C.off)
		go.label.Text = L.t(if #picked > 1 then "to_both" elseif #picked == 0 and most > 1 and #list > 1 then "to_two" else "to_call")
	end
	go = Ui.button(f, "", UDim2.new(0.5, 0, 1, -20), UDim2.fromOffset(330, 66), C.off, function()
		if #picked > 0 then
			choose(picked)
		end
	end, { anchor = V2(0.5, 1), px = 28 })
	go.frame.Name = "Go"
	for i, mate in list do
		local face = cell(i, C.slate, "Mate" .. i, function()
			local at = table.find(picked, i)
			if at then
				table.remove(picked, at)
			else
				if #picked == most then
					table.remove(picked, 1)
				end
				table.insert(picked, i)
			end
			show()
		end)
		local b = face.frame
		local tick = Ui.panel(b, UDim2.new(1, -10, 0, 10), UDim2.fromOffset(44, 46), C.green, V2(0.5, 0.5), "octo")
		Ui.pic(tick, "check", UDim2.new(0.5, 0, 0.5, -2), UDim2.fromOffset(26, 26), nil, V2(0.5, 0.5))
		tick.Name, tick.ZIndex = "Tick", 3
		table.insert(marks, function()
			local on = table.find(picked, i) ~= nil
			tick.Visible = on
			face.set(if on then C.orange elseif mate.pal then C.green else C.slate)
		end)
		DH.face(b, mate.id, UDim2.new(0.5, 0, 0, 52), 80, if mate.pal then C.yellow else nil)
		Ui.text(b, mate.name, UDim2.new(0, 8, 0, 94), UDim2.new(1, -16, 0, 26), Ui.fitpx(mate.name, 108, 20, true), { raw = true })
		if mate.busy then
			Ui.tag(b, L.t("to_run"), UDim2.new(0.5, 0, 0, 10), 15, C.orange, V2(0.5, 0.5), -3)
		end
	end
	show()
	if out then
		local b = cell(cells, C.blue, "Out", out).frame
		Ui.text(b, "+", UDim2.new(0.5, 0, 0, 8), UDim2.fromOffset(100, 84), 76, { anchor = V2(0.5, 0) })
		Ui.text(b, L.t("to_out"), UDim2.new(0, 8, 0, 94), UDim2.new(1, -16, 0, 26), Ui.fitpx(L.t("to_out"), 108, 20, true))
	end
	if how then
		local b = Ui.button(f, "", UDim2.fromOffset(38, 38), UDim2.fromOffset(52, 54), C.cyan, how, { anchor = V2(0.5, 0.5), pic = "octo" })
		b.frame.Name = "How"
		Ui.text(b.frame, "?", UDim2.fromOffset(0, 0), UDim2.new(1, 0, 1, -5), 32)
	end
	local x = Ui.button(f, "", UDim2.new(1, -8, 0, 8), UDim2.fromOffset(52, 54), C.red, close, { anchor = V2(0.5, 0.5), pic = "octo", quiet = true })
	x.frame.Name = "Close"
	Ui.pic(x.frame, "cross", UDim2.new(0.5, 0, 0.5, -2), UDim2.fromOffset(22, 22), nil, V2(0.5, 0.5))
end

-- Открыта карточка игрока или вызов: новости и предложения подождут.
function DH.open(): boolean
	return card ~= nil or invite ~= nil or strip ~= nil
end
-- state: ask можно звать, wait ждём ответа, load спрашиваем сервер, иначе код отказа. left: сколько секунд ещё ждать.
function DH.cardState(state: string, left: number?)
	local b = ask
	if lanes then
		lanes.Visible = state ~= "wait"
	end
	if hold and (state ~= "wait" or left) then
		hold:Destroy()
		hold = nil
	end
	if card and state == "wait" and not hold then
		local box = Ui.box(card, UDim2.new(0.5, 0, 0, 156), UDim2.fromOffset(400, 80), V2(0.5, 0))
		hold = box
		local text = L.t("duel_watch", called)
		Ui.text(box, text, UDim2.new(), UDim2.new(1, 0, 0, 40), Ui.fitpx(text, 390, 30, true), { raw = true })
		local _, fill = Ui.bar(box, UDim2.fromOffset(0, 48), UDim2.fromOffset(400, 18), C.yellow)
		local rest = left or Rules.ANSWER
		fill.Size = UDim2.fromScale(if Env.test then 0.7 else rest / Rules.ANSWER, 1)
		if not Env.test then
			Ui.tween(fill, rest, { Size = UDim2.fromScale(0, 1) }, Enum.EasingStyle.Linear)
		end
	end
	if b then
		local free = state == "ask" or state == "wait"
		b.label.Text = if state == "ask" then L.t("duel_ask") elseif state == "wait" then L.t("duel_stop") elseif state == "load" then "" else L.t("duel_" .. state)
		b.label.TextSize = Ui.fitpx(b.label.Text, 330, if state == "ask" then 34 else 26, true)
		b.set(if state == "ask" then C.green elseif state == "wait" then C.orange else C.off)
		b.frame.Active = free
		b.frame.Position = UDim2.new(0.5, 0, 1, if state == "ask" then -104 else -66) -- одна кнопка стоит посередине места двух
	end
	if lift then
		lift.frame.Visible = state == "ask"
	end
end
-- Карточка игрока: выбрать мир и позвать. why: почему сейчас нельзя.
function DH.card(player: Player, id: number, act: (ride: boolean) -> (), close: () -> ())
	DH.closeCard()
	local f = Ui.panel(layer, UDim2.fromScale(0.5, 0.52), UDim2.fromOffset(460, 456), C.violet, V2(0.5, 0.5), "card")
	card = f
	f.Name, f.Active = "Player", true
	grow(f)
	Ui.rays(f, UDim2.fromOffset(90, 84), 0.2)
	DH.face(f, id, UDim2.fromOffset(84, 78), 116, C.yellow)
	local name = player.DisplayName
	called = name
	Ui.text(f, name, UDim2.fromOffset(158, 22), UDim2.fromOffset(250, 42), Ui.fitpx(name, 250, 36, true), { align = LEFT, raw = true })
	Ui.cup(f, UDim2.fromOffset(178, 94), 40)
	Ui.text(f, tostring((player:GetAttribute("Wins") :: number?) or 0), UDim2.fromOffset(206, 76), UDim2.fromOffset(200, 36), 28, { align = LEFT })
	lanes = DH.worlds(f, UDim2.new(0.5, 0, 0, 150), 436)
	fair(f, UDim2.fromOffset(230, 238), 424, 21)
	ask = Ui.button(f, "", UDim2.new(0.5, 0, 1, -104), UDim2.fromOffset(400, 74), C.off, function()
		act(false)
	end, { anchor = V2(0.5, 1), px = 34 })
	ask.frame.Name = "Ask"
	lift = Ui.button(f, L.t("pair_ask"), UDim2.new(0.5, 0, 1, -22), UDim2.fromOffset(400, 74), C.cyan, function()
		act(true)
	end, { anchor = V2(0.5, 1), px = 32 })
	lift.frame.Name = "Ride"
	lift.frame.Visible = false
	local x = Ui.button(f, "", UDim2.new(1, -8, 0, 8), UDim2.fromOffset(52, 54), C.red, close, { anchor = V2(0.5, 0.5), pic = "octo", quiet = true })
	x.frame.Name = "Close"
	Ui.pic(x.frame, "cross", UDim2.new(0.5, 0, 0.5, -2), UDim2.fromOffset(22, 22), nil, V2(0.5, 0.5))
end

-- Пассажир вернулся: сколько проехали, сколько попал и что получил.
function DH.rode(r: { name: string, id: number, distance: number, hits: number, heads: number, coins: number, saved: boolean?, grabs: number? })
	DH.closeCard()
	local f = Ui.panel(layer, UDim2.fromScale(0.5, 0.5), UDim2.fromOffset(500, 376), C.violet, V2(0.5, 0.5), "card")
	card = f
	f.Name, f.Active = "Rode", true
	grow(f)
	Ui.rays(f, UDim2.fromOffset(88, 80), 0.2)
	DH.face(f, r.id, UDim2.fromOffset(84, 76), 110, C.yellow)
	local title = L.t(if r.saved then "dive_done" else "pair_done", r.name)
	Ui.text(f, title, UDim2.fromOffset(152, 24), UDim2.fromOffset(320, 42), Ui.fitpx(title, 320, 32, true), { align = LEFT, raw = true })
	Ui.text(f, L.t("far", L.far(r.distance)), UDim2.fromOffset(152, 68), UDim2.fromOffset(320, 44), 38, { align = LEFT, color = C.yellow })
	local hits = if r.grabs then L.t("tow_got", r.grabs) else L.t("pair_hits", r.hits, r.heads)
	Ui.text(f, hits, UDim2.new(0.5, 0, 0, 146), UDim2.fromOffset(460, 36), Ui.fitpx(hits, 450, 26, true), { anchor = V2(0.5, 0) })
	local coins = "+" .. L.num(r.coins)
	Ui.sticker(f, "coin", UDim2.new(0.5, -Ui.wide(coins, 48) / 2 - 12, 0, 222), UDim2.fromOffset(62, 62))
	Ui.text(f, coins, UDim2.new(0.5, 26, 0, 194), UDim2.fromOffset(400, 60), 48, { anchor = V2(0.5, 0) })
	Ui.button(f, L.t("pair_ok"), UDim2.new(0.5, 0, 1, -22), UDim2.fromOffset(260, 74), C.green, DH.closeCard, { anchor = V2(0.5, 1), px = 34 }).frame.Name = "Ok"
end

-- Подсказка у списка игроков: их можно позвать на гонку. Показывается один раз. y: высота строки, на которую указать.
local tip: Frame? = nil
function DH.closeHint()
	if tip then
		tip:Destroy()
		tip = nil
	end
end
function DH.hint(y: number)
	DH.closeHint()
	local box = Ui.box(top, UDim2.new(1, -324, 0, y), UDim2.fromOffset(330, 104), V2(1, 0.5))
	tip = box
	local k = grow(box)
	local f = Ui.panel(box, UDim2.new(), UDim2.fromOffset(276, 104), C.green, nil, "card")
	Ui.text(f, L.t("duel_hint"), UDim2.fromOffset(16, 6), UDim2.new(1, -32, 1, -20), 23, { wrap = true })
	local arrow = Ui.pic(box, "arrow", UDim2.new(1, -28, 0.5, -3), UDim2.fromOffset(52, 52), C.yellow, V2(0.5, 0.5))
	if not Env.test then
		local scale = box:FindFirstChildOfClass("UIScale") :: UIScale
		scale.Scale = 0.6 * k
		Ui.tween(scale, 0.3, { Scale = k })
		task.spawn(function()
			local t = 0
			while tip == box and t < 9 do
				t += task.wait()
				arrow.Position = UDim2.new(1, -28 + 7 * math.sin(t * 6), 0.5, -3)
			end
			if tip == box then
				DH.closeHint()
			end
		end)
	end
end

-- Имя соперника крупно, пока на выезде показывают его упряжку.
local title: Frame? = nil
local titled: string? = nil
function DH.name(name: string?)
	if name == titled then
		return
	end
	titled = name
	local old = title
	if old then
		title = nil
		Ui.tween(old, 0.2, { Position = UDim2.new(0.5, 0, 1, 120) }, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
		task.delay(if Env.test then 0 else 0.25, function()
			old:Destroy()
		end)
	end
	if name then
		local rest = UDim2.new(0.5, 0, 1, -96)
		local box = Ui.box(layer, UDim2.new(0.5, 0, 1, 120), UDim2.fromOffset(900, 100), V2(0.5, 0.5))
		title = box
		box.Rotation = -2
		Ui.text(box, name, UDim2.new(), UDim2.fromScale(1, 1), Ui.fitpx(name, 860, 78, true), { over = true, raw = true, color = C.yellow })
		fair(box, UDim2.new(0.5, 0, 0, 94), 860, 28, true)
		Ui.tween(box, 0.35, { Position = rest })
	end
end

-- Лапа хранителя из чернил и цвета его мира: пальцами вниз, как шлёпает сверху.
local function paw(parent: Instance, color: Color3): Frame
	local box = Ui.box(parent, UDim2.fromScale(0.5, 0.5), UDim2.fromOffset(92, 92), V2(0.5, 0.5))
	local function round(x: number, y: number, w: number, h: number, c: Color3, z: number, turn: number?)
		local f = Ui.new("Frame", { BackgroundColor3 = c, BorderSizePixel = 0, AnchorPoint = V2(0.5, 0.5), Position = UDim2.fromScale(x, y), Size = UDim2.fromOffset(w, h), ZIndex = z, Rotation = turn or 0 }, box)
		Ui.new("UICorner", { CornerRadius = UDim.new(0.5, 0) }, f)
	end
	local dark = color:Lerp(Ui.INK, 0.35)
	round(0.5, 0.06, 50, 76, Ui.INK, 6) -- рука уходит вверх
	round(0.5, 0.06, 40, 68, color, 8)
	round(0.5, 0.42, 82, 66, Ui.INK, 6)
	round(0.5, 0.42, 72, 56, color, 8)
	for i, toe in { { 0.17, 0.7, 18 }, { 0.39, 0.84, 6 }, { 0.61, 0.84, -6 }, { 0.83, 0.7, -18 } } do
		round(toe[1], toe[2] + 0.17, 13, 24, Ui.INK, 6, toe[3]) -- коготь
		round(toe[1], toe[2] + 0.16, 7, 18, Ui.WHITE, 7, toe[3])
		round(toe[1], toe[2], 30, 34, Ui.INK, 6, toe[3])
		round(toe[1], toe[2], 21, 25, color, 9, toe[3])
		round(toe[1], toe[2] + 0.02, 11, 13, dark, 10, toe[3])
	end
	round(0.5, 0.46, 36, 26, dark, 9)
	return box
end

-- Полоса гонки: лица по краям, посередине время, заливка тянется к тому, кто впереди.
local WIDE, SPAN = 420, 160 -- длина полосы и отрыв, при котором она полна
local bar: any = nil
function DH.start(his: number, mine: number, world: number, hisWorld: number)
	DH.stop()
	local box = Ui.box(top, UDim2.new(0.5, 0, 0, -8), UDim2.fromOffset(WIDE + 120, 146), V2(0.5, 0))
	Ui.panel(box, UDim2.fromOffset(60, 14), UDim2.fromOffset(WIDE, 40), Ui.INK)
	local bed = Ui.box(box, UDim2.fromOffset(68, 22), UDim2.fromOffset(WIDE - 16, 19))
	local fill = Ui.new("Frame", { BorderSizePixel = 0, BackgroundColor3 = C.green, Position = UDim2.fromScale(0.5, 0), Size = UDim2.fromScale(0, 1) }, bed)
	Ui.new("UICorner", { CornerRadius = UDim.new(0, 4) }, fill)
	bar = {
		box = box, fill = fill, me = DH.face(box, mine, UDim2.fromOffset(44, 38), 76, C.yellow), him = DH.face(box, his, UDim2.fromOffset(WIDE + 76, 38), 76, Ui.WHITE),
		time = Ui.text(box, "", UDim2.new(0.5, 0, 0, 14), UDim2.fromOffset(120, 34), 27, { anchor = V2(0.5, 0), over = true }),
		gap = Ui.text(box, "", UDim2.new(0.5, 0, 0, 54), UDim2.fromOffset(300, 44), 40, { anchor = V2(0.5, 0), over = true }),
		show = 0, side = 0, last = 0,
		marks = {},
	}
	for key, w in { me = world, him = hisWorld } :: { [string]: number } do
		bar.marks[key] = { t = -1, size = 76, home = bar[key].Position, color = Ui.EGG["egg_" .. Zones.list[w].id] }
	end
	-- Метка отставшего: его лицо у правого края и стрелка назад.
	local far = Ui.box(layer, UDim2.new(1, -62, 0.5, 0), UDim2.fromOffset(84, 118), V2(0.5, 0.5))
	far.Name, far.Visible = "Behind", false
	DH.face(far, his, UDim2.fromOffset(42, 42), 80, Ui.WHITE)
	local arrow = Ui.pic(far, "arrow", UDim2.fromOffset(42, 100), UDim2.fromOffset(38, 38), C.yellow, V2(0.5, 0.5))
	arrow.Rotation = 90
	bar.far, bar.farArrow, bar.farScale, bar.farY = far, arrow, Ui.scale(far, 0.01), 0.56
	-- Под моим лицом моя езда: серия и скорость. Под отрывом она закрыла бы даль дороги.
	local row = Ui.panel(box, UDim2.fromOffset(44, 84), UDim2.fromOffset(134, 62), Ui.INK, V2(0.5, 0))
	bar.row = row
	bar.streak = Ui.text(row, "", UDim2.fromScale(0.5, 0.27), UDim2.fromOffset(124, 28), 21, { anchor = V2(0.5, 0.5) })
	bar.speed = Ui.text(row, "", UDim2.fromScale(0.5, 0.66), UDim2.fromOffset(124, 28), 21, { anchor = V2(0.5, 0.5) })
	bar.pulse, bar.beatOf, bar.ouch, bar.sharp, bar.hits = Ui.scale(bar.streak, 1), 0, 0, 0, 0
end
-- Поимка на полосе: лапа падает на лицо, лицо сплющивается, дрожит и сереет. Рядом слово, если поймали его.
local SLAP = 0.2
local function slap(b: any, key: string, dt: number, word: boolean)
	local m = b.marks[key]
	local face = b[key]
	if m.t < 0 then
		m.t = 0
		m.paw = paw(b.box, m.color)
		m.paw.ZIndex = 4
		m.scale = Ui.scale(m.paw, 1)
		if word then
			m.word = Ui.text(b.box, L.t("duel_caught"), m.home + UDim2.fromOffset(0, 64), UDim2.fromOffset(200, 40), 34, { anchor = V2(0.5, 0.5), over = true, color = C.red:Lerp(Ui.WHITE, 0.25) })
			m.word.Rotation, m.word.Visible = -4, false
			m.wordScale = Ui.scale(m.word, 1)
		end
	end
	local was = m.t
	m.t += dt
	local t = m.t
	if m.paw then
		local down = math.clamp(t / SLAP, 0, 1)
		local up = math.clamp((t - 1) / 0.25, 0, 1)
		m.paw.Position = m.home + UDim2.fromOffset(4, -26 - 150 * (1 - down * down) - 170 * up * up)
		m.scale.Scale = 1.15 + 0.5 * (1 - down)
		m.paw.Rotation = -8 + (if t > SLAP then 5 * math.sin(t * 17) * math.max(0, 1 - (t - SLAP) * 1.6) else 0)
		if up >= 1 then
			m.paw:Destroy()
			m.paw = nil
		end
	end
	if was < SLAP and t >= SLAP then
		Sound.play("crash", 1.1, if word then 0.7 else 0.4)
		local pic = face:FindFirstChildOfClass("ImageLabel") :: ImageLabel
		pic.ImageColor3, pic.BackgroundColor3 = Color3.fromHex("7A7F96"), Color3.fromHex("5A6078")
		face.BackgroundColor3 = Color3.fromHex("A9AFC2")
	end
	-- Сплющилось и выпрямилось с дрожью.
	local since = t - SLAP
	local squash = if since < 0 then 0 else math.exp(-since * 5) * math.cos(since * 24)
	face.Size = UDim2.fromOffset(m.size * (1 + 0.3 * squash), m.size * (1 - 0.35 * squash))
	face.Position = m.home + UDim2.fromOffset(if since > 0 then math.sin(since * 60) * 6 * math.exp(-since * 4) else 0, if since > 0 then 7 * math.exp(-since * 6) else 0)
	if m.word then
		local a = math.clamp(since / 0.16, 0, 1)
		m.word.Visible = since > 0 and since < 1.75
		m.wordScale.Scale = if since < 1.55 then a * (1 + 0.45 * math.sin(a * math.pi)) else math.max(0.01, 1 - (since - 1.55) / 0.2)
	end
	if t > 1.1 and not face:FindFirstChild("Out") then
		local x = Ui.pic(face, "cross", UDim2.fromScale(0.5, 0.5), UDim2.fromScale(0.5, 0.5), C.red, V2(0.5, 0.5))
		x.Name = "Out"
		Ui.tween(Ui.scale(x, if Env.test then 1 else 0.1), 0.25, { Scale = 1 })
	end
end

-- gap: на сколько я впереди, goal: сколько мне ехать до победы над пойманным, left: сколько секунд осталось. ride: моя езда, пока еду. mine и his: кто уже пойман.
function DH.run(dt: number, gap: number, goal: number?, left: number, ride: { streak: number, speed: number, sharp: number, hits: number }?, mine: boolean, his: boolean)
	local b = bar
	if not b then
		return
	end
	-- В езде число идёт за санями без запаздывания, а скачок (итог подвёл сервер) показывается плавно.
	b.slow = if math.abs(gap - b.last) > 6 then 0.5 else math.max(0, (b.slow or 0) - dt)
	b.last = gap
	b.show += (gap - b.show) * (1 - math.exp(-dt * (if b.slow > 0 then 8 else 40)))
	local far = b.show
	local k = math.clamp(far / SPAN, -1, 1)
	b.fill.Size = UDim2.fromScale(math.abs(k) / 2, 1)
	b.fill.AnchorPoint = V2(if k > 0 then 1 else 0, 0)
	-- Кто впереди, меняется не от дрожания около нуля.
	b.side = if math.abs(far) > 1.5 then math.sign(far) else b.side
	b.fill.BackgroundColor3 = if b.side >= 0 then C.green else C.red
	local whole = math.floor(math.abs(far) + 0.5)
	local even = whole == 0 or b.side == 0
	b.gap.Text = if goal then L.t("duel_left", math.floor(goal + 0.5)) elseif even then L.t("duel_even") else (if far > 0 then "+" else MINUS) .. L.t("far", whole)
	b.gap.TextColor3 = if goal then C.yellow elseif even then Ui.WHITE elseif b.side > 0 then C.green:Lerp(Ui.WHITE, 0.25) else C.red:Lerp(Ui.WHITE, 0.3)
	b.time.Text = string.format("%d:%02d", math.max(0, math.ceil(left)) // 60, math.max(0, math.ceil(left)) % 60)
	b.row.Visible = ride ~= nil
	if ride then
		-- Ряд в последний миг: серия подпрыгивает жёлтым. Удар: серия и скорость краснеют и вздрагивают.
		if ride.sharp > b.sharp then
			b.beatOf = 1
		end
		if ride.hits > b.hits then
			b.ouch, b.beatOf = 1, 0
		end
		b.sharp, b.hits = ride.sharp, ride.hits
		b.beatOf, b.ouch = math.max(0, b.beatOf - dt * 4), math.max(0, b.ouch - dt / 1.1)
		local full = ride.streak >= Rules.FULL
		local red, calm = C.red:Lerp(Ui.WHITE, 0.3), if full then C.yellow else Ui.WHITE
		b.streak.Text, b.speed.Text = L.t("duel_streak", ride.streak), L.t("duel_speed", math.floor(ride.speed + 0.5))
		b.streak.TextColor3 = calm:Lerp(C.yellow, b.beatOf):Lerp(red, math.min(1, b.ouch * 2))
		b.speed.TextColor3 = calm:Lerp(red, math.min(1, b.ouch * 2))
		b.pulse.Scale = 1 + 0.22 * b.beatOf
		b.row.Position = UDim2.fromOffset(44 + 7 * math.sin(b.ouch * 40) * b.ouch, 84)
	end
	for key, side in { me = 1, him = -1 } :: { [string]: number } do
		-- Лидер чуть крупнее.
		local m = b.marks[key]
		m.size += ((if b.side == side then 82 else 70) - m.size) * (1 - math.exp(-dt * 8))
		if (key == "me" and mine) or (key == "him" and his) then
			slap(b, key, dt, key == "him")
		else
			b[key].Size = UDim2.fromOffset(m.size, m.size)
		end
	end
end

-- Соперник отстал и в кадр не попадает. near: 1 вот-вот догонит, 0 далеко.
function DH.mark(dt: number, on: boolean, near: number)
	local b = bar
	if not b then
		return
	end
	local want = if on then 1 else 0
	local now = b.farScale.Scale
	now += (want - now) * (1 - math.exp(-dt * 12))
	b.farScale.Scale = math.max(0.01, now)
	b.far.Visible = now > 0.05
	b.farY += ((0.6 - 0.27 * near) - b.farY) * (1 - math.exp(-dt * 6))
	b.far.Position = UDim2.new(1, -62, b.farY, 0)
	b.beat = (b.beat or 0) + dt * (4 + 6 * near) -- чем он ближе, тем чаще кивает стрелка
	b.farArrow.Position = UDim2.fromOffset(42, 100 + 4 * math.sin(b.beat))
end

local count: TextLabel? = nil
function DH.count(text: string?, last: boolean?)
	if count then
		count:Destroy()
		count = nil
	end
	if not text then
		return
	end
	local t = Ui.text(layer, text, UDim2.fromScale(0.5, 0.36), UDim2.fromOffset(700, 200), if last then 130 else 170, { anchor = V2(0.5, 0.5), over = true, color = if last then C.yellow else nil })
	count = t
	local scale = Ui.scale(t, if Env.test then 1 else 1.7)
	Ui.tween(scale, 0.22, { Scale = 1 }, Enum.EasingStyle.Back)
	task.delay(if last then 0.7 else 0.78, function()
		if count == t then
			Ui.tween(scale, 0.16, { Scale = 0.01 }, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
		end
	end)
end

-- Пойман или доехал первым: строка, чего ждём, и кнопка в лагерь.
local wait: Frame? = nil
function DH.waiting(name: string?, act: (() -> ())?)
	if wait then
		wait:Destroy()
		wait = nil
	end
	if not name then
		return
	end
	local f = Ui.box(layer, UDim2.new(0.5, 0, 1, -22), UDim2.fromOffset(560, 100), V2(0.5, 1))
	wait = f
	Ui.text(f, L.t("duel_watch", name), UDim2.new(), UDim2.new(1, 0, 0, 34), Ui.fitpx(L.t("duel_watch", name), 540, 26, true), { over = true, raw = true })
	Ui.button(f, L.t("give_up"), UDim2.new(0.5, 0, 1, 0), UDim2.fromOffset(200, 54), C.slate, act :: () -> (), { anchor = V2(0.5, 1), px = 24 }).frame.Name = "Leave"
end

function DH.stop()
	DH.count()
	DH.name(nil)
	DH.waiting()
	if bar then
		bar.box:Destroy()
		bar.far:Destroy()
		bar = nil
	end
end

-- Итог: слева, справа на экране пьедестал.
local sheet: ImageLabel? = nil
local again: Ui.Button? = nil
function DH.closeResult()
	if sheet then
		sheet:Destroy()
		sheet, again = nil, nil
	end
end
function DH.result(r: any, his: { id: number, name: string }, rematch: () -> (), home: () -> ())
	DH.closeResult()
	local won, draw = r.result == "won", r.result == "draw"
	local f = Ui.sheet(layer, UDim2.new(0, 292, 0.5, 10), UDim2.fromOffset(540, if r.worst then 580 else 546), if won then C.orange elseif draw then C.blue else C.slate, C.violet)
	sheet = f
	f.Name = "Result"
	Ui.title(f, L.t(if won then "duel_won" elseif draw then "duel_draw" else "duel_lost"), UDim2.new(0.5, 0, 0, 38), 46, V2(0.5, 0.5))
	-- Двое рядом, как ехали: я слева.
	for i, row in { { id = (Env.player :: any).UserId, far = r.mine, run = r.ran, name = Env.player.DisplayName, best = r.mine > r.his }, { id = his.id, far = r.his, run = r.hisRan, name = his.name, best = r.his > r.mine } } do
		local best = if r.left then i == 1 else row.best
		local p = Ui.panel(f, UDim2.fromOffset(if i == 1 then 26 else 278, 96), UDim2.fromOffset(236, 192), if best then C.gold else C.slate, nil, "card")
		DH.face(p, row.id, UDim2.new(0.5, 0, 0, 54), 86, if i == 1 then C.yellow else Ui.WHITE)
		if best then
			Ui.cup(p, UDim2.new(0.5, 66, 0, 36), 56, true).Rotation = 10
		end
		Ui.text(p, row.name, UDim2.fromOffset(10, 93), UDim2.new(1, -20, 0, 26), Ui.fitpx(row.name, 210, 24, true), { raw = true })
		Ui.text(p, if r.left and i == 2 then L.t("duel_gone") else L.t("far", L.far(row.far)), UDim2.fromOffset(6, 116), UDim2.new(1, -12, 0, 38), if r.left and i == 2 then 24 else 34)
		if row.run then
			local text = L.t("duel_hits", row.run.hits, row.run.top)
			Ui.text(p, text, UDim2.fromOffset(6, 152), UDim2.new(1, -12, 0, 24), Ui.fitpx(text, 214, 20, true))
		end
	end
	if r.worst then -- на чём терял время и что с этим делать
		local text = L.t("duel_worst_" .. r.worst)
		Ui.text(f, text, UDim2.fromOffset(26, 296), UDim2.new(1, -52, 0, 28), Ui.fitpx(text, 480, 22, true))
	end
	local prize = Ui.panel(f, UDim2.fromOffset(26, if r.worst then 332 else 300), UDim2.new(1, -52, 0, 92), if r.coins > 0 then C.leaf else C.blue, nil, "plank")
	if r.coins > 0 then
		Ui.sticker(prize, "coin", UDim2.fromOffset(56, 40), UDim2.fromOffset(92, 92)).Rotation = -6
		Ui.text(prize, "+" .. L.num(r.coins), UDim2.fromOffset(108, 0), UDim2.new(0, if r.cup then 146 else 360, 1, -6), 42, { align = LEFT })
		if r.cup then
			Ui.cup(prize, UDim2.new(1, -190, 0.5, -3), 68)
			Ui.text(prize, "+1", UDim2.new(1, -154, 0, 0), UDim2.new(0, 60, 1, -6), 42, { align = LEFT })
			Ui.text(prize, L.t("duel_total", r.wins), UDim2.new(1, -96, 0, 0), UDim2.new(0, 92, 1, -6), Ui.fitpx(L.t("duel_total", r.wins), 84, 24, true))
		end
	else
		local text = L.t(if r.real == false then "duel_none" else "duel_unpaid")
		Ui.text(prize, text, UDim2.fromOffset(20, 0), UDim2.new(1, -40, 1, -6), 24, { wrap = true })
	end
	Ui.button(f, L.t("camp"), UDim2.new(0, 26, 1, -34), UDim2.fromOffset(160, 74), C.slate, home, { anchor = V2(0, 1), px = 26 }).frame.Name = "Home"
	again = Ui.button(f, "", UDim2.new(1, -26, 1, -34), UDim2.fromOffset(312, 84), C.green, rematch, { anchor = V2(1, 1), px = 34 });
	(again :: Ui.Button).frame.Name = "Again"
	DH.again(if r.left then "gone" else "ask")
	if not Env.test then
		local rest = f.Position
		f.Position = UDim2.new(0, -320, 0.5, 10)
		Ui.tween(f, 0.45, { Position = rest })
	end
end
-- Кнопка реванша: ask можно звать, wait ждём его, call он уже хочет, gone его нет.
function DH.again(state: string)
	local b = again
	if b then
		local text = L.t("duel_again_" .. state)
		b.label.Text, b.label.TextSize = text, Ui.fitpx(text, 270, 34, true)
		b.set(if state == "gone" then C.off elseif state == "wait" then C.orange else C.green)
		if state == "call" and not Env.test then
			b.scale.Scale = 1.12
			Ui.tween(b.scale, 0.5, { Scale = 1 }, Enum.EasingStyle.Elastic)
			Sound.play("zone", 1.2)
		end
	end
end

return DH
