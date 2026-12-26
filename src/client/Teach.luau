--!strict
-- Обучение препятствиям. На дороге стрелки верного проезда, прыжок нарисован дугой, в углу наклейка: клавиша и пара слов.
-- Время не замедляется и руля никто не отбирает. Что и когда показать, решает Sim (s.lesson), как проехать знает Lesson. Правила и числа: docs/teach.md
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shared = ReplicatedStorage:WaitForChild("Shared")
local Balance = require(Shared:WaitForChild("Balance"))
local Hills = require(Shared:WaitForChild("Hills"))
local Lesson = require(Shared:WaitForChild("Lesson"))
local Pieces = require(Shared:WaitForChild("Pieces"))
local Sim = require(Shared:WaitForChild("Sim"))
local Track = require(Shared:WaitForChild("Track"))
local Net = require(ReplicatedStorage:WaitForChild("LihFolk"):WaitForChild("Net"))
local Controls = require(script.Parent.Controls)
local Env = require(script.Parent.Env)
local Hud = require(script.Parent.Hud)
local L = require(script.Parent.L10n)
local Make = require(script.Parent.Make)
local Path = require(script.Parent.Path)
local Rig = require(script.Parent.Rig)
local Sound = require(script.Parent.Sound)
local State = require(script.Parent.State)
local Ui = require(script.Parent.Ui)

local Teach = {}
local LANE = Balance.LANE
local C, V2, V3, A = Ui.C, Vector2.new, Vector3.new, CFrame.Angles
local clamp, exp, sin, abs = math.clamp, math.exp, math.sin, math.abs

-- Дорожка -------------------------------------------------------------------
local LIME, SPOT = Color3.fromHex("B8FF3D"), C.yellow
local EVERY, MOST = 15, 22 -- шаг стрелок по дороге и сколько их всего
local NEAR = 13 -- ближе к саням стрелок нет: там упряжка
local TURN = 0.32 -- столько секунд сани переходят на полосу
local BAR, RIM = V3(5.2, 0.3, 2.3), V3(0.9, -0.12, 0.9) -- половина стрелки и на сколько подложка шире
local HOP, FALL = 44, 105 -- прыжок саней из Sim

type Mark = { BasePart } -- две половины и их чернильная подложка: стрелка видна на дороге любого цвета
local folder: Folder? = nil
local marks: { Mark } = {}
local spots: { BasePart } = {} -- поперечины: здесь прыгать или пригибаться
local guide: Lesson.Guide? = nil
local items: { Track.Item } = {}
local lesson: Lesson.Lesson? = nil
local drawn = 0 -- на сколько дорожка уже нарисована, 0..1
local clock = 0

local function clear()
	if folder then
		folder:Destroy()
	end
	folder, guide, lesson, drawn = nil, nil, nil, 0
	table.clear(marks)
	table.clear(spots)
	items = {}
end

local function flat(size: Vector3, color: Color3): BasePart
	local p = Make.part(size, CFrame.new(0, -500, 0), color, folder :: Folder)
	p.CastShadow = false
	return p
end
local function build()
	folder = Instance.new("Folder");
	(folder :: Folder).Name = "Teach";
	(folder :: Folder).Parent = Rig.root
	for i = 1, MOST do
		marks[i] = { flat(BAR, LIME), flat(BAR, LIME), flat(BAR, Ui.INK), flat(BAR, Ui.INK) }
	end
	for i = 1, 3 do
		spots[i] = flat(V3(14, 0.25, 2.2), SPOT)
	end
end

-- Где по дорожке окажутся сани, когда доедут до d: полоса, высота, пригнулись ли.
local function spot(s: Sim.State, steps: { Lesson.Step }, d: number): (number, number, boolean)
	local v = math.max(s.v, 30)
	local x, y, low = s.x, 0, false
	local function slide(from: number, to: number)
		local u = clamp((d - from) / (v * TURN), 0, 1)
		x += (to - x) * u * u * (3 - 2 * u)
	end
	slide(s.d, s.lane * LANE)
	for _, one in steps do
		if one.d > d then
			break
		end
		if one.lane then
			if one.act == "warp" then
				x = one.lane * LANE
			else
				slide(one.d, one.lane * LANE)
			end
		end
		local up, down = HOP, FALL
		if one.act == "bounce" then
			up = 60
		elseif one.act == "ramp" then
			up = clamp(3500 / v, 56, 84)
		elseif one.act == "float" and one.item then
			down = Pieces.LOW
			up = down * clamp((one.item.move :: number + 34) / v, 1.2, 4) / 2
		elseif one.act == "duck" then
			low = d - one.d < v * 0.7
			continue
		elseif one.act ~= "jump" then
			continue
		end
		local t = (d - one.d) / v
		y = math.max(y, up * t - down * t * t / 2)
	end
	for _, item in items do
		if item.kind == "cap" then
			y = math.max(y, Pieces.deck(item, d, x))
		end
	end
	return x, y, low
end

local function hide(p: BasePart)
	p.CFrame = CFrame.new(0, -500, 0)
end
local function draw(real: number, s: Sim.State, l: any, steps: { Lesson.Step })
	local v = math.max(s.v, 30)
	drawn = math.min(1, drawn + real / 0.55)
	-- Конец: чуть за последним препятствием. Великан и рулёжка показывают только ближайшее.
	local last = steps[#steps]
	local to = math.min(if l.to > 0 then l.to + 12 else (if last then last.d else s.d) + v * 1.1, s.d + v * 3)
	local hill = if l.id == "hill" then Hills.at(l.from + 1) else nil
	local first = math.ceil((s.d + NEAR) / EVERY)
	local limit = s.d + NEAR + (to - s.d - NEAR) * (1 - (1 - drawn) ^ 2)
	for i, m in marks do
		local d = (first + (i - 1) - (first - 1) % MOST) * EVERY -- стрелка держится своего места на дороге
		if d < first * EVERY then
			d += MOST * EVERY
		end
		if d > limit or d > to or #steps == 0 and l.id ~= "hill" or hill and d > hill.lip and d < hill.land then
			for _, p in m do
				hide(p)
			end
			continue
		end
		local x, y, low = spot(s, steps, d)
		local bx, by = spot(s, steps, d + 2)
		local at = Path.frame(d, x, y + 0.3) * A(math.atan2(by - y, 2), -math.atan2(bx - x, 2), 0)
		-- По стрелкам вперёд бежит волна: видно, куда ехать.
		local wave = math.max(0, sin(d * 0.055 - clock * 9)) ^ 3
		local grow = clamp((limit - d) / 14, 0, 1) * clamp((d - s.d - NEAR) / 10, 0, 1) * (1 + 0.16 * wave)
		local color = (if low then SPOT else LIME):Lerp(Ui.WHITE, 0.75 * wave)
		for n, p in m do
			local k = if n % 2 == 1 then -1 else 1
			p.Size = (if n > 2 then BAR + RIM else BAR) * math.max(grow, 0.02)
			p.CFrame = at * CFrame.new(k * 1.7 * grow, if n > 2 then -0.14 else 0, 0) * A(0, -k * 0.86, 0)
			if n < 3 then
				p.Color = color
			end
		end
	end
	local n = 0
	for _, one in steps do
		if (one.act == "jump" or one.act == "duck") and one.d < limit and one.d > s.d + 4 and n < #spots then
			n += 1
			local x, y = spot(s, steps, one.d - 0.1)
			local near = clamp(1 - (one.d - s.d) / (v * 0.5), 0, 1)
			spots[n].Size = V3(13 + 3 * near, 0.25, 2.2 + near)
			spots[n].CFrame = Path.frame(one.d, x, y + 0.2)
		end
	end
	for i = n + 1, #spots do
		hide(spots[i])
	end
end

-- Наклейка ------------------------------------------------------------------
-- act: steer, left, right, jump, duck, boost, throw
type Card = { frame: any, grow: UIScale, text: TextLabel, key: any?, cap: TextLabel?, way: GuiObject?, finger: GuiObject?, pic: string?, act: string, device: string, line: string, wide: number, right: boolean, x: number, out: boolean }
local sheet: Frame = nil :: any
local card: Card? = nil
local over: { text: string, pic: string?, left: number }? = nil -- итог урока: стоит на наклейке ещё секунду
local H = 88
local KEY: { [string]: { [string]: string } } = {
	keys = { left = "A", right = "D", steer = "A D", jump = "Space", duck = "S", boost = "Shift", throw = "Click" },
	pad = { left = "L", right = "L", steer = "L", jump = "A", duck = "B", boost = "X", throw = "R2" },
	touch = {},
}
local WAY: { [string]: number } = { left = 180, right = 0, jump = -90, duck = 90 } -- куда смотрит стрелка

local function drop()
	if card then
		if card.act == "jump" then
			Hud.press("jump", 1)
		end
		card.frame:Destroy()
		card = nil
	end
end
local function make(act: string, line: string, right: boolean, pic: string?)
	local device = Controls.device()
	local old = card
	if old and old.act == act and old.line == line and old.pic == pic and old.device == device and old.right == right then
		old.out = false
		return
	end
	-- Сменилось только действие: наклейка остаётся на месте, меняется клавиша.
	local x = if old then old.x else 0
	drop()
	local cap = KEY[device][act]
	local swipe = device == "touch" and (WAY[act] or act == "steer")
	local left = if cap then math.max(58, Ui.wide(cap, 26) + 34) else 62
	local arrow = WAY[act] ~= nil and not swipe
	local px = 28
	local wide = 22 + left + (if arrow then 40 else 0) + 12 + Ui.wide(line, px) + 30
	local f = Ui.panel(sheet, UDim2.new(), UDim2.fromOffset(wide, H), Ui.C.yellow, V2(if right then 1 else 0, 1), "plank")
	f.Name = "Teach"
	local c: Card = { frame = f, grow = Ui.scale(f, 1), text = nil :: any, pic = pic, act = act, device = device, line = line, wide = wide, right = right, x = x, out = false }
	if cap then
		c.key = Ui.panel(f, UDim2.fromOffset(22, 12), UDim2.fromOffset(left, 56), Ui.WHITE, nil, "plank")
		c.cap = Ui.text(c.key, cap, UDim2.new(), UDim2.new(1, 0, 1, -6), 26, { color = Ui.INK, raw = true })
	elseif swipe then
		-- Плашка со стрелкой едет туда, куда вести пальцем.
		c.finger = Ui.panel(f, UDim2.fromOffset(53, 40), UDim2.fromOffset(52, 54), Ui.WHITE, V2(0.5, 0.5), "octo")
		c.way = Ui.pic(c.finger, "arrow", UDim2.new(0.5, 0, 0.5, -2), UDim2.fromOffset(38, 38), Ui.INK, V2(0.5, 0.5));
		(c.way :: GuiObject).Rotation = WAY[act] or 0
	elseif act == "throw" then
		c.key = Ui.sticker(f, "snow_mitt", UDim2.fromOffset(53, 40), UDim2.fromOffset(74, 74))
	else -- нажимать нечего: галочка, а у прощённого удара щит
		Ui.pic(f, pic or "check", UDim2.fromOffset(53, 40), UDim2.fromOffset(50, 50), if pic then nil else C.leaf, V2(0.5, 0.5))
	end
	if arrow then
		c.way = Ui.pic(f, "arrow", UDim2.fromOffset(22 + left + 24, 40), UDim2.fromOffset(34, 34), Ui.INK, V2(0.5, 0.5));
		(c.way :: GuiObject).Rotation = WAY[act]
	end
	c.text = Ui.text(f, line, UDim2.fromOffset(22 + left + (if arrow then 40 else 0) + 12, 0), UDim2.new(0, Ui.wide(line, px) + 20, 1, -8), px, { color = Ui.INK, align = Enum.TextXAlignment.Left })
	card = c
end
-- far: сколько секунд до нажатия.
local function move(real: number, far: number)
	local c = card
	if not c then
		return
	end
	c.x = if Env.test then (if c.out then 0 else 1) else c.x + ((if c.out then 0 else 1) - c.x) * (1 - exp(-real * (if c.out then 16 else 11)))
	local off = 22 - (1 - c.x) * (c.wide + 60)
	c.frame.Position = if c.right then UDim2.new(1, -8 - off, 1, -212) else UDim2.new(0, off, 1, -24)
	if c.out and c.x < 0.03 then
		drop()
		return
	end
	-- Пора: клавиша уходит вниз. До этого она легко дышит, чтобы её заметили.
	local now = far < 0.16
	local dip = if now then 1 else 0.35 * math.max(0, sin(clock * 6))
	if c.key and c.cap then
		(c.key :: GuiObject).Position = UDim2.fromOffset(22, 11 + 6 * dip)
	elseif c.key then
		(c.key :: GuiObject).Rotation = -8 * sin(clock * 5)
	end
	if c.finger then
		local u = clock * 1.5 % 1
		local go = clamp(u / 0.55, 0, 1)
		local reach = (go * go * (3 - 2 * go) - 0.5) * 24
		if c.act == "steer" then
			reach = 12 * sin(clock * 5);
			(c.way :: GuiObject).Rotation = if math.cos(clock * 5) > 0 then 0 else 180
		end
		local a = math.rad(WAY[c.act] or 0)
		local finger = c.finger :: any
		finger.Position = UDim2.fromOffset(53 + math.cos(a) * reach, 40 + sin(a) * reach)
		local fade = if c.act == "steer" then 0 else clamp((u - 0.7) / 0.2, 0, 1)
		finger.ImageTransparency, finger.Fill.ImageTransparency, (c.way :: any).ImageTransparency = fade, fade, fade
	end
	c.grow.Scale = 1 + (if now then 0.05 else 0)
end

-- Подсказки без правил --------------------------------------------------------
type Tip = { act: string, text: string?, mark: BasePart? }
local tip: { id: string, o: Tip, at: number }? = nil -- просили в этом кадре
local shown: { [string]: number } = {} -- сколько секунд подсказка уже висела
local known: { [string]: boolean } = {}
local pointer: BillboardGui? = nil
local ENOUGH = 14 -- столько секунд на экране, и хватит

-- Показать, что делать с новой вещью. Звать каждый кадр, пока она перед игроком: перестали звать, наклейка уезжает. mark: деталь, над которой встанет стрелка.
-- id из Lesson.TIPS, строка t_<id> в L10n. Возвращает, надо ли ещё учить.
function Teach.tip(id: string, o: Tip): boolean
	if known[id] or State.data and State.data.settings["t_" .. id] then
		return false
	end
	if not tip or tip.id == id or clock - tip.at > 0.2 then
		tip = { id = id, o = o, at = clock }
	end
	return true
end
-- Игрок сделал это сам: больше не показывать.
function Teach.done(id: string)
	if known[id] or State.data and State.data.settings["t_" .. id] then
		return
	end
	known[id] = true
	if (shown[id] or 0) > 0 then
		over = { text = L.t("t_done"), left = 0.9 }
	end
	if not Env.test then
		task.spawn(Net.Request, "Setting", "t_" .. id, true)
	end
end
-- «Показать подсказки снова» из настроек. Уроки препятствий возвращает сервер.
function Teach.again()
	table.clear(known)
	table.clear(shown)
end

local function point(at: BasePart?)
	if pointer and (not at or pointer.Parent ~= at) then
		pointer:Destroy()
		pointer = nil
	end
	if at and not pointer then
		local g = Ui.new("BillboardGui", { Size = UDim2.fromScale(5, 5), AlwaysOnTop = true, LightInfluence = 0 }, at)
		Ui.panel(g, UDim2.new(), UDim2.fromScale(1, 1), C.yellow, nil, "octo")
		Ui.pic(g, "arrow", UDim2.fromScale(0.5, 0.46), UDim2.fromScale(0.62, 0.62), Ui.INK, V2(0.5, 0.5)).Rotation = 180
		pointer = g
	end
	if pointer and at then
		pointer.StudsOffsetWorldSpace = V3(0, at.Size.Y / 2 + 4 + 0.7 * sin(clock * 6), 0)
	end
end

-- Кадр ------------------------------------------------------------------------
-- on: сани едут, камера за ними. guest: пассажир, про дорогу ему не показывают ничего.
function Teach.update(real: number, s: Sim.State, on: boolean, guest: boolean)
	clock += real
	if not sheet then
		sheet = Ui.screen("Teach", 2)
	end
	local act, line, far = nil :: string?, "", 9
	local l = if on and not guest then s.lesson else nil
	if l then
		if lesson ~= l then
			clear()
			build()
			lesson = l
		end
		items = if l.id == "giant" then {} else Lesson.items(l, function(index)
			return Sim.chunk(s, index)
		end)
		local now = Lesson.guide(l, items, s, guide)
		guide = now
		draw(real, s, l, now.steps)
		local lane = s.lane
		act = if l.id == "ramp" or l.id == "hill" or l.id == "float" then "steer" else "none"
		for _, one in now.steps do
			if one.act == "jump" or one.act == "duck" or one.lane and not one.act and one.lane ~= lane then
				act = if one.act then one.act elseif one.lane :: number > lane then "right" else "left"
				far = (one.d - s.d) / math.max(s.v, 30)
				break
			end
			lane = one.lane or lane
		end
		line = L.t("l_" .. (if s.giant and s.giant.shape == "wave" then "jump" else l.id))
		if s.vine > 0 then
			act, line, far = "steer", L.t("l_loose"), 9
		elseif s.air and act ~= "steer" then
			far = 9
		end
		if act == "jump" then
			Hud.press("jump", 1 + (if far < 0.16 then 0.16 else 0.07 * abs(sin(clock * 6))))
		end
	elseif folder then
		clear()
	end
	local wish = tip
	if wish and clock - wish.at > 0.1 or not on then
		wish, tip = nil, nil
	end
	point(if wish and not l then wish.o.mark else nil)
	if not act and wish then
		act, line = wish.o.act, wish.o.text or L.t("t_" .. wish.id)
		local n = (shown[wish.id] or 0) + real
		shown[wish.id] = n
		if n > ENOUGH then
			Teach.done(wish.id)
		end
	end
	if over then
		over.left -= real
		if over.left <= 0 or not on then
			over = nil
		end
	end
	-- Каюру в пустой левый угол. Пассажиру справа над рукавицей: слева у него каюр и кнопка «Спрыгнуть».
	local done = over
	if done then
		make("none", done.text, guest, done.pic)
	elseif act then
		make(act, line, guest)
	elseif card then
		card.out = true
	end
	move(real, far)
end

-- Событие заезда, которое касается урока.
function Teach.event(e: Sim.Event)
	if e.kind == "soft" or e.kind == "giant_soft" then
		over = { text = L.t("l_free"), pic = "shield", left = 1.7 }
	elseif e.kind == "learned" and e.value == 1 then
		over = { text = L.t("t_done"), left = 0.9 }
		Sound.play("near", 1.3)
	end
end

function Teach.reset()
	clear()
	drop()
	point(nil)
	over, tip = nil, nil
end

return Teach
