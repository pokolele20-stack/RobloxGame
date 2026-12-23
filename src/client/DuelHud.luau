--!strict
-- Приборы и карточки гонки вдвоём: вызов, выбор мира, полоса с двумя лицами, отсчёт, итог.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shared = ReplicatedStorage:WaitForChild("Shared")
local Rules = require(Shared:WaitForChild("Duel"))
local Zones = require(Shared:WaitForChild("Zones"))
local Env = require(script.Parent.Env)
local Hud = require(script.Parent.Hud)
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

-- Кубок наклейкой: белый кант, под ним золото. size: высота.
function DH.cup(parent: Instance, pos: UDim2, size: number): Frame
	local box = Ui.box(parent, pos, UDim2.fromOffset(size, size), V2(0.5, 0.5))
	local function piece(x: number, y: number, w: number, h: number, round: number, color: Color3, grow: number, z: number)
		local f = Ui.new("Frame", { BackgroundColor3 = color, BorderSizePixel = 0, AnchorPoint = V2(0.5, 0.5), Position = UDim2.fromScale(x, y), Size = UDim2.new(w, grow, h, grow), ZIndex = z }, box)
		Ui.new("UICorner", { CornerRadius = UDim.new(round, 0) }, f)
	end
	for z, row in { { Ui.WHITE, math.max(6, size * 0.12) }, { C.gold, 0 } } :: { { any } } do
		for side = -1, 1, 2 do -- ручки: кольца, середину закрывает чаша
			piece(0.5 + side * 0.27, 0.27, 0.36, 0.32, 0.5, row[1], row[2], z)
		end
		piece(0.5, 0.29, 0.54, 0.42, 0.3, row[1], row[2], z + 2)
		piece(0.5, 0.17, 0.54, 0.2, 0.12, row[1], row[2], z + 2)
		piece(0.5, 0.6, 0.13, 0.32, 0.2, row[1], row[2], z + 2)
		piece(0.5, 0.83, 0.46, 0.15, 0.25, row[1], row[2], z + 2)
	end
	for side = -1, 1, 2 do
		piece(0.5 + side * 0.32, 0.27, 0.14, 0.15, 0.5, Ui.WHITE, 0, 2)
	end
	piece(0.36, 0.25, 0.08, 0.2, 0.5, C.yellow, 0, 5)
	return box
end

-- Ряд открытых миров: мир своей дорожки. Возвращает, какой выбран сейчас.
local chosen: number? = nil
function DH.worlds(parent: Instance, pos: UDim2, wide: number): Frame
	local open = if State.data then State.data.world or 1 else 1
	chosen = math.clamp(chosen or open, 1, open)
	local n = #Zones.list
	local step = math.min(58, wide / n)
	local row = Ui.box(parent, pos, UDim2.fromOffset(step * n, 60), V2(0.5, 0))
	row.Name = "Worlds"
	local cells: { Ui.Button } = {}
	local name = Ui.text(parent, "", pos + UDim2.fromOffset(0, 58), UDim2.fromOffset(wide, 26), 20, { anchor = V2(0.5, 0) })
	local function paint()
		for i, b in cells do
			b.set(if i == chosen then C.yellow else C.slate)
		end
		name.Text = L.t("duel_lane", L.t("z_" .. Zones.list[chosen :: number].id))
	end
	for i, zone in Zones.list do
		local shut = i > open
		cells[i] = Ui.button(row, "", UDim2.fromOffset((i - 0.5) * step, 0), UDim2.fromOffset(step - 4, 56), C.slate, function()
			if not shut then
				chosen = i
				paint()
			end
		end, { anchor = V2(0.5, 0), pic = "chip", quiet = true })
		cells[i].frame.Name = "World" .. i
		local pic = Ui.sticker(cells[i].frame, "w_" .. zone.id, UDim2.new(0.5, 0, 0.5, -3), UDim2.fromOffset(step - 6, step - 6))
		if shut then
			pic.ImageColor3, pic.ImageTransparency = Ui.INK, 0.55
			Ui.pic(cells[i].frame, "lock", UDim2.new(0.5, 0, 0.5, -3), UDim2.fromOffset(20, 20), nil, V2(0.5, 0.5))
		end
	end
	paint()
	return row
end
function DH.world(): number
	return chosen or (if State.data then State.data.world else 1) or 1
end

local top: Frame, layer: Frame -- поверх лагеря и гонки
function DH.init()
	layer, top = Ui.screen("Duel", 3)
end

-- Вызов пришёл. Карточка сверху, 15 секунд на ответ.
local invite: ImageLabel? = nil
function DH.closeInvite()
	if invite then
		invite:Destroy()
		invite = nil
	end
end
function DH.invite(info: { id: number, name: string, world: number, wins: number? }, answer: (yes: boolean) -> ())
	DH.closeInvite()
	local f = Ui.panel(top, UDim2.new(0.5, 0, 0, 2), UDim2.fromOffset(620, 238), C.blue, V2(0.5, 0), "card")
	f.Name, f.Active = "Invite", true
	invite = f
	Ui.rays(f, UDim2.fromOffset(78, 74), 0.2)
	DH.face(f, info.id, UDim2.fromOffset(78, 70), 104, C.yellow)
	Ui.text(f, info.name, UDim2.fromOffset(146, 14), UDim2.fromOffset(350, 40), Ui.fitpx(info.name, 350, 34, true), { align = LEFT, raw = true })
	Ui.text(f, L.t("duel_wants"), UDim2.fromOffset(146, 52), UDim2.fromOffset(350, 30), 24, { align = LEFT })
	Ui.sticker(f, "w_" .. Zones.list[info.world].id, UDim2.new(1, -66, 0, 58), UDim2.fromOffset(104, 104)).Rotation = 5
	local _, fill = Ui.bar(f, UDim2.fromOffset(146, 90), UDim2.fromOffset(350, 14), C.yellow)
	DH.worlds(f, UDim2.new(0.5, -96, 0, 130), 392)
	local function done(yes: boolean)
		DH.closeInvite()
		answer(yes)
	end
	Ui.button(f, L.t("duel_yes"), UDim2.new(1, -18, 1, -62), UDim2.fromOffset(180, 60), C.green, function()
		done(true)
	end, { anchor = V2(1, 1), px = 26 }).frame.Name = "Yes"
	Ui.button(f, L.t("duel_no"), UDim2.new(1, -18, 1, -16), UDim2.fromOffset(180, 42), C.slate, function()
		done(false)
	end, { anchor = V2(1, 1), px = 20 }).frame.Name = "No"
	Sound.play("zone", 1.2)
	if Env.test then
		fill.Size = UDim2.fromScale(0.7, 1)
		return
	end
	local rest = f.Position
	f.Position = UDim2.new(0.5, 0, 0, -330)
	Ui.tween(f, 0.4, { Position = rest })
	Ui.tween(fill, Rules.ANSWER, { Size = UDim2.new() }, Enum.EasingStyle.Linear)
	fill.Size = UDim2.fromScale(1, 1)
	task.delay(Rules.ANSWER, function()
		if invite == f then
			DH.closeInvite()
		end
	end)
end

-- Карточка игрока: выбрать мир и позвать. why: почему сейчас нельзя.
local card: ImageLabel? = nil
local ask: Ui.Button? = nil
function DH.closeCard()
	if card then
		card:Destroy()
		card, ask = nil, nil
	end
end
function DH.cardFor(): boolean
	return card ~= nil
end
-- state: "ask" можно звать, "wait" ждём ответа, иначе слово причины.
function DH.cardState(state: string, name: string)
	local b = ask
	if b then
		local free = state == "ask" or state == "wait"
		b.label.Text = if state == "ask" then L.t("duel_ask") elseif state == "wait" then L.t("duel_stop") else L.t("duel_" .. state)
		b.label.TextSize = Ui.fitpx(b.label.Text, 330, if state == "ask" then 34 else 26, true)
		b.set(if state == "ask" then C.green elseif state == "wait" then C.orange else C.off)
		b.frame.Active = free
	end
end
function DH.card(player: Player, id: number, act: () -> ())
	DH.closeCard()
	local f = Ui.panel(layer, UDim2.fromScale(0.5, 0.52), UDim2.fromOffset(460, 372), C.violet, V2(0.5, 0.5), "card")
	card = f
	f.Name, f.Active = "Player", true
	Ui.rays(f, UDim2.fromOffset(90, 84), 0.2)
	DH.face(f, id, UDim2.fromOffset(84, 78), 116, C.yellow)
	local name = player.DisplayName
	Ui.text(f, name, UDim2.fromOffset(158, 22), UDim2.fromOffset(250, 42), Ui.fitpx(name, 250, 36, true), { align = LEFT, raw = true })
	DH.cup(f, UDim2.fromOffset(178, 94), 40)
	Ui.text(f, tostring((player:GetAttribute("Wins") :: number?) or 0), UDim2.fromOffset(206, 76), UDim2.fromOffset(200, 36), 28, { align = LEFT })
	Ui.text(f, L.t("duel_pick"), UDim2.new(0, 0, 0, 144), UDim2.new(1, 0, 0, 28), 22)
	DH.worlds(f, UDim2.new(0.5, 0, 0, 178), 420)
	ask = Ui.button(f, "", UDim2.new(0.5, 0, 1, -22), UDim2.fromOffset(400, 74), C.off, act, { anchor = V2(0.5, 1), px = 34 })
	ask.frame.Name = "Ask"
	local x = Ui.button(f, "", UDim2.new(1, -8, 0, 8), UDim2.fromOffset(52, 54), C.red, DH.closeCard, { anchor = V2(0.5, 0.5), pic = "octo", quiet = true })
	x.frame.Name = "Close"
	Ui.pic(x.frame, "cross", UDim2.new(0.5, 0, 0.5, -2), UDim2.fromOffset(22, 22), nil, V2(0.5, 0.5))
end

-- Полоса гонки: лица по краям, посередине время, заливка тянется к тому, кто впереди.
local WIDE, SPAN = 420, 160 -- длина полосы и отрыв, при котором она полна
local bar: any = nil
function DH.start(his: number, mine: number)
	DH.stop()
	local box = Ui.box(top, UDim2.new(0.5, 0, 0, -8), UDim2.fromOffset(WIDE + 120, 100), V2(0.5, 0))
	Ui.panel(box, UDim2.fromOffset(60, 14), UDim2.fromOffset(WIDE, 40), Ui.INK)
	local bed = Ui.box(box, UDim2.fromOffset(68, 22), UDim2.fromOffset(WIDE - 16, 19))
	local fill = Ui.new("Frame", { BorderSizePixel = 0, BackgroundColor3 = C.green, Position = UDim2.fromScale(0.5, 0), Size = UDim2.fromScale(0, 1) }, bed)
	Ui.new("UICorner", { CornerRadius = UDim.new(0, 4) }, fill)
	bar = {
		box = box, fill = fill, me = DH.face(box, mine, UDim2.fromOffset(44, 38), 76, C.yellow), him = DH.face(box, his, UDim2.fromOffset(WIDE + 76, 38), 76, Ui.WHITE),
		time = Ui.text(box, "", UDim2.new(0.5, 0, 0, 14), UDim2.fromOffset(120, 34), 27, { anchor = V2(0.5, 0), over = true }),
		gap = Ui.text(box, "", UDim2.new(0.5, 0, 0, 54), UDim2.fromOffset(300, 44), 40, { anchor = V2(0.5, 0), over = true }),
		shield = Ui.pic(box, "shield", UDim2.fromOffset(20, 72), UDim2.fromOffset(38, 38), nil, V2(0.5, 0.5)), show = 0, side = 0,
	}
	bar.shield.Visible = false
end
-- gap: на сколько я впереди, left: сколько секунд осталось. mine и his: кто уже пойман.
function DH.run(dt: number, gap: number, left: number, shield: boolean, mine: boolean, his: boolean)
	local b = bar
	if not b then
		return
	end
	b.show += (gap - b.show) * (1 - math.exp(-dt * 7))
	local far = b.show
	local k = math.clamp(far / SPAN, -1, 1)
	b.fill.Size = UDim2.fromScale(math.abs(k) / 2, 1)
	b.fill.AnchorPoint = V2(if k > 0 then 1 else 0, 0)
	-- Кто впереди, меняется не от дрожания около нуля.
	b.side = if math.abs(far) > 1.5 then math.sign(far) else b.side
	b.fill.BackgroundColor3 = if b.side >= 0 then C.green else C.red
	local whole = math.floor(math.abs(far) + 0.5)
	b.gap.Text = if whole == 0 then L.t("duel_even") else (if far > 0 then "+" else MINUS) .. L.t("far", whole)
	b.gap.TextColor3 = if whole == 0 then Ui.WHITE elseif b.side > 0 then C.green:Lerp(Ui.WHITE, 0.25) else C.red:Lerp(Ui.WHITE, 0.3)
	b.time.Text = string.format("%d:%02d", math.max(0, math.ceil(left)) // 60, math.max(0, math.ceil(left)) % 60)
	b.shield.Visible = shield
	for face, out in { [b.me] = mine, [b.him] = his } do
		local pic = face:FindFirstChildOfClass("ImageLabel") :: ImageLabel
		pic.ImageColor3 = if out then Color3.fromHex("7A7F96") else Ui.WHITE
		if out and not face:FindFirstChild("Out") then
			Ui.pic(face, "cross", UDim2.fromScale(0.5, 0.5), UDim2.fromScale(0.5, 0.5), C.red, V2(0.5, 0.5)).Name = "Out"
		end
	end
	-- Лидер чуть крупнее.
	for face, side in { [b.me] = 1, [b.him] = -1 } do
		local size = face.Size.X.Offset + ((if b.side == side then 82 else 70) - face.Size.X.Offset) * (1 - math.exp(-dt * 8))
		face.Size = UDim2.fromOffset(size, size)
	end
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
function DH.waiting(name: string?, act: () -> ())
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
	Ui.button(f, L.t("give_up"), UDim2.new(0.5, 0, 1, 0), UDim2.fromOffset(200, 54), C.slate, act, { anchor = V2(0.5, 1), px = 24 }).frame.Name = "Leave"
end

function DH.stop()
	DH.count()
	DH.waiting(nil, function() end)
	if bar then
		bar.box:Destroy()
		bar = nil
	end
end
function DH.hideBar()
	if bar then
		bar.box.Visible = false
	end
end

-- Итог: справа, слева на экране пьедестал.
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
	local f = Ui.sheet(layer, UDim2.new(1, -292, 0.5, 10), UDim2.fromOffset(540, 520), if won then C.orange elseif draw then C.blue else C.slate, C.violet)
	sheet = f
	f.Name = "Result"
	Ui.title(f, L.t(if won then "duel_won" elseif draw then "duel_draw" else "duel_lost"), UDim2.new(0.5, 0, 0, 38), 46, V2(0.5, 0.5))
	-- Двое рядом, как ехали: я слева.
	for i, row in { { id = (Env.player :: any).UserId, far = r.mine, name = Env.player.DisplayName, best = r.mine > r.his }, { id = his.id, far = r.his, name = his.name, best = r.his > r.mine } } do
		local best = if r.left then i == 1 else row.best
		local p = Ui.panel(f, UDim2.fromOffset(if i == 1 then 26 else 278, 96), UDim2.fromOffset(236, 166), if best then C.gold else C.slate, nil, "card")
		DH.face(p, row.id, UDim2.new(0.5, 0, 0, 54), 86, if i == 1 then C.yellow else Ui.WHITE)
		if best then
			DH.cup(p, UDim2.new(0.5, 62, 0, 34), 56).Rotation = 10
		end
		Ui.text(p, row.name, UDim2.fromOffset(10, 98), UDim2.new(1, -20, 0, 22), Ui.fitpx(row.name, 210, 18, true), { raw = true })
		Ui.text(p, if r.left and i == 2 then L.t("duel_gone") else L.t("far", L.far(row.far)), UDim2.fromOffset(6, 116), UDim2.new(1, -12, 0, 38), if r.left and i == 2 then 24 else 34)
	end
	local prize = Ui.panel(f, UDim2.fromOffset(26, 276), UDim2.new(1, -52, 0, 92), if r.coins > 0 then C.leaf else C.blue, nil, "plank")
	if r.coins > 0 then
		Ui.sticker(prize, "coin", UDim2.fromOffset(56, 40), UDim2.fromOffset(92, 92)).Rotation = -6
		Ui.text(prize, "+" .. L.num(r.coins), UDim2.fromOffset(108, 0), UDim2.new(0, if r.cup then 170 else 360, 1, -6), 42, { align = LEFT })
		if r.cup then
			DH.cup(prize, UDim2.new(1, -166, 0.5, -3), 68)
			Ui.text(prize, "+1", UDim2.new(1, -126, 0, 0), UDim2.new(0, 60, 1, -6), 42, { align = LEFT })
			Ui.text(prize, L.t("duel_total", r.wins), UDim2.new(1, -70, 0, 0), UDim2.new(0, 62, 1, -6), 20)
		end
	else
		local text = L.t(if r.real == false then "duel_none" else "duel_unpaid")
		Ui.text(prize, text, UDim2.fromOffset(20, 0), UDim2.new(1, -40, 1, -6), 24, { wrap = true })
	end
	Ui.button(f, L.t("camp"), UDim2.new(0, 26, 1, -34), UDim2.fromOffset(160, 74), C.slate, home, { anchor = V2(0, 1), px = 26 }).frame.Name = "Home"
	again = Ui.button(f, "", UDim2.new(1, -26, 1, -34), UDim2.fromOffset(312, 84), C.green, rematch, { anchor = V2(1, 1), px = 34 });
	(again :: Ui.Button).frame.Name = "Again"
	DH.again(if r.left then "gone" else "ask", his.name)
	if not Env.test then
		local rest = f.Position
		f.Position = UDim2.new(1, 320, 0.5, 10)
		Ui.tween(f, 0.45, { Position = rest })
	end
end
-- Кнопка реванша: ask можно звать, wait ждём его, call он уже хочет, gone его нет.
function DH.again(state: string, name: string)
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

function DH.show(on: boolean)
	Hud.show(on)
end

return DH
