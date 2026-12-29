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
local hue = LIME -- в джунглях дорога сама зелёная, там стрелки белые
local EVERY, MOST = 22, 20 -- шаг стрелок по дороге и сколько их всего
local snout = 24 -- ближе к саням стрелок нет: там упряжка, ряд начинается перед мордами
local TURN = 0.32 -- столько секунд сани переходят на полосу
local BAR, RIM = V3(9, 0.3, 4.2), V3(1.4, -0.12, 1.4) -- половина стрелки и на сколько подложка шире
local HOP, FALL = Sim.LEAP, Sim.FALL

-- Движение считается от возраста или точной пружиной: при 24 и 60 кадрах в секунду оно одно и то же.
type Spring = { x: number, v: number }
local function spring(n: Spring, to: number, w: number, z: number, dt: number): number
	local d, wd = n.x - to, w * math.sqrt(1 - z * z)
	local e, c, s = exp(-z * w * dt), math.cos(wd * dt), sin(wd * dt)
	n.x, n.v = to + e * (d * c + (n.v + z * w * d) / wd * s), e * (n.v * c - (w * w * d + z * w * n.v) / wd * s)
	return n.x
end
local function pop(t: number): number -- 0 .. перелёт .. 1
	return if t <= 0 then 0 else 1 - exp(-11 * t) * (math.cos(17 * t) + 0.65 * sin(17 * t))
end
local function soft(u: number): number
	u = clamp(u, 0, 1)
	return u * u * (3 - 2 * u)
end
-- Показ нажатия по кругу: чуть вверх, резко вниз, короткая задержка, отдача.
local function tap(t: number): number
	t %= 1.15
	if t < 0.16 then
		return -0.25 * soft(t / 0.16)
	elseif t < 0.22 then
		return -0.25 + 1.25 * ((t - 0.16) / 0.06) ^ 2
	end
	return if t < 0.3 then 1 else exp(-9 * (t - 0.3)) * math.cos(20 * (t - 0.3))
end

type Mark = { parts: { BasePart }, d: number, x: Spring, y: Spring, born: number?, dead: number?, low: number, top: number, pitch: number, yaw: number } -- две половины и чернильная подложка: стрелка видна на дороге любого цвета
type Spot = { part: BasePart, d: number, x: number, y: number, born: number?, dead: number? }
local folder: Folder? = nil
local marks: { Mark } = {}
local spots: { Spot } = {} -- поперечины: здесь прыгать или пригибаться
local guide: Lesson.Guide? = nil
local items: { Track.Item } = {}
local lesson: Lesson.Lesson? = nil
local drawn = 0 -- на сколько дорожка уже нарисована, 0..1
local clock = 0
local rest = 0 -- урок кончился: сколько секунд стрелки ещё убегают

local function clear()
	if folder then
		folder:Destroy()
	end
	folder, guide, lesson, drawn, rest = nil, nil, nil, 0, 0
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
		marks[i] = { parts = { flat(BAR, LIME), flat(BAR, LIME), flat(BAR, Ui.INK), flat(BAR, Ui.INK) }, d = -1, x = { x = 0, v = 0 }, y = { x = 0, v = 0 }, low = 0, top = 0, pitch = 0, yaw = 0 }
	end
	for i = 1, 3 do
		spots[i] = { part = flat(V3(14, 0.25, 2.2), SPOT), d = 0, x = 0, y = 0 }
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
			up, down = 60, 105
		elseif one.act == "ramp" then
			up, down = clamp(3500 / v, 56, 84), 105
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
-- Стрелка: выпархивает с дороги, половины раскрываются одна за другой; у саней её втаптывает упряжка; ненужная складывается и подскакивает.
local function pose(m: Mark, near: number)
	local wave = (clock * 1.43 - m.d * 0.00875) % 1 -- по дорожке вперёд бежит свет: резкий край, долгий хвост
	local light = if wave < 0.07 then wave / 0.07 else exp(-6 * (wave - 0.07))
	local tilt = clamp(m.x.v * 0.012, -0.5, 0.5)
	for n, p in m.parts do
		local k = if n % 2 == 1 then -1 else 1
		local lag = if k == 1 then 0.045 else 0
		local t = clock - (m.born or clock) - lag
		local size, open, up = pop(t), pop(t - 0.03), 2.4 * sin(math.pi * clamp(t / 0.3, 0, 1)) * (1 - clamp(t / 0.3, 0, 1) * 0.4)
		if m.dead then
			local u = clamp((clock - m.dead - lag) / 0.26, 0, 1)
			size *= 1 + 0.5 * u - 1.5 * u * u
			open -= 0.9 * u * u
			up += 3.4 * u * (1.25 - u)
		end
		local step = soft((near + k * 1.5) / 13) -- под лапами
		size *= step
		if size < 0.02 then
			hide(p)
			continue
		end
		local lift = up + 0.35 * light - 0.35 * (1 - step) - (if n > 2 then 0.14 else 0)
		p.Size = (if n > 2 then BAR + RIM else BAR) * V3(size, 1, size * (1 + 0.14 * light))
		p.CFrame = Path.frame(m.d, m.x.x, m.y.x + 0.3) * A(m.pitch + 0.9 * (1 - open), m.yaw, -tilt) * CFrame.new(k * 2.4 * size, lift, 0) * A(0, -k * (1.5 - 0.48 * open), k * 0.5 * (1 - open))
		if n < 3 then
			p.Color = hue:Lerp(SPOT, m.low):Lerp(Ui.WHITE, 0.75 * light)
		end
	end
	if m.dead and clock - m.dead > 0.4 then
		m.born, m.dead = nil, nil
	end
end
local function bar(o: Spot, near: number)
	if not o.born then
		hide(o.part)
		return
	end
	local t = clock - o.born
	local wide, deep, up = pop(t), pop(t - 0.04), 1.6 * sin(math.pi * clamp(t / 0.28, 0, 1))
	if o.dead then -- нажал: полоса проминается, расходится и гаснет
		local u = clamp((clock - o.dead) / 0.3, 0, 1)
		wide *= 1 + 0.35 * (1 - (1 - u) ^ 3)
		deep *= (1 - u) ^ 2
		if u >= 1 then
			o.born, o.dead = nil, nil
		end
	end
	o.part.Size = V3(math.max(0.05, (13 + 3 * near) * wide), 0.25, math.max(0.05, (2.2 + near) * deep))
	o.part.CFrame = Path.frame(o.d, o.x, o.y + 0.2 + up)
	o.part.Color = SPOT:Lerp(Ui.WHITE, if o.dead then 0.5 else 0.5 * near * near)
end
local function draw(real: number, s: Sim.State, l: any, steps: { Lesson.Step })
	hue = if s.zone == 2 then Ui.WHITE else LIME
	local v = math.max(s.v, 30)
	drawn = math.min(1, drawn + real / 0.55)
	-- Конец: за последним препятствием, чтобы ряд не кончился раньше урока. Великан и рулёжка показывают только ближайшее.
	local last = steps[#steps]
	local to = math.min(if l.to > 0 then l.to + 14 + snout + EVERY else (if last then last.d else s.d) + v * 1.1, s.d + v * 3)
	local hill = if l.id == "hill" then Hills.at(l.from + 1) else nil
	local first = math.ceil((s.d + snout) / EVERY)
	local limit = s.d + snout + (to - s.d - snout) * (1 - (1 - drawn) ^ 2)
	for i, m in marks do
		local d = (first + (i - 1) - (first - 1) % MOST) * EVERY -- стрелка держится своего места на дороге
		if d < first * EVERY then
			d += MOST * EVERY
		end
		if d ~= m.d then
			m.d, m.born, m.dead = d, nil, nil
		end
		local want = d < limit and d < to and not (hill and d > hill.lip and d < hill.land)
		if want then
			local x, y, low = spot(s, steps, d)
			local ax, ay = spot(s, steps, d - 3)
			local bx, by = spot(s, steps, d + 3)
			-- Вниз почти не клонится: иначе с дороги видна чернильная изнанка.
			local pitch, yaw = clamp(math.atan2(by - ay, 6), -0.08, 0.7), -math.atan2(bx - ax, 6)
			if m.born and not m.dead and s.air and d < s.d + v and m.top > y then -- уже летим: дуга прыжка стоит, пока сани её не пройдут
				y, pitch = m.top, m.pitch
			end
			m.top = y
			if not m.born or m.dead then
				m.born, m.dead = clock, nil
				m.x, m.y, m.low, m.pitch, m.yaw = { x = x, v = 0 }, { x = y, v = 0 }, if low then 1 else 0, pitch, yaw
			end
			-- Свернул по-своему: стрелки переезжают на новый путь, а не перескакивают.
			spring(m.x, x, 20, 0.75, real)
			spring(m.y, y, 20, 0.75, real)
			local k = 1 - exp(-16 * real)
			m.low += ((if low then 1 else 0) - m.low) * k
			m.pitch += (pitch - m.pitch) * k
			m.yaw += (yaw - m.yaw) * k
		elseif m.born and not m.dead then
			m.dead = clock
		end
		if m.born then
			pose(m, d - s.d - snout)
		else
			for _, p in m.parts do
				hide(p)
			end
		end
	end
	local held: { [Spot]: boolean } = {}
	for _, one in steps do
		if (one.act == "jump" or one.act == "duck") and one.d < limit then
			local best: Spot? = nil
			for _, o in spots do
				if not held[o] and not o.dead and (o.born and abs(o.d - one.d) < 30 or not o.born and not best) then
					best = o
				end
			end
			if best then
				local x, y = spot(s, steps, one.d - 0.1)
				if not best.born then
					best.born, best.d, best.x, best.y = clock, one.d, x, y
				end
				local k = 1 - exp(-16 * real)
				best.d += (one.d - best.d) * k
				best.x += (x - best.x) * k
				best.y += (y - best.y) * k
				held[best] = true
			end
		end
	end
	for _, o in spots do
		if o.born and not o.dead and not held[o] then
			o.dead = clock
		end
		bar(o, clamp(1 - (o.d - s.d) / (v * 0.5), 0, 1))
	end
end
-- Урок кончился: оставшиеся стрелки убегают вперёд, ближние первыми.
local function leave(real: number, s: Sim.State)
	if rest == 0 then
		for _, m in marks do
			if m.born and not m.dead then
				m.dead = clock + clamp((m.d - s.d) * 0.0012, 0, 0.35)
			end
		end
		for _, o in spots do
			o.dead = if o.born then o.dead or clock else nil
		end
	end
	rest += real
	if rest > 0.8 then
		clear()
		return
	end
	for _, m in marks do
		if m.born then
			pose(m, m.d - s.d - snout)
		else
			for _, p in m.parts do
				hide(p)
			end
		end
	end
	for _, o in spots do
		bar(o, 0)
	end
end

-- Наклейка ------------------------------------------------------------------
-- act: steer, left, right, jump, duck, boost, throw
-- Плита, картинка и слова едут порознь: плита ведёт, остальное догоняет.
type Want = { act: string, line: string, pic: string?, device: string }
type Card = { frame: any, grow: UIScale, now: Want, next: Want?, turn: number, age: number, icon: any, face: UIScale, text: any, key: any?, way: GuiObject?, finger: any?, left: number, wide: Spring, to: number, right: boolean, x: Spring, late: Spring, tail: Spring, dip: Spring, go: Spring, held: number, kick: Spring, out: boolean, went: boolean, first: boolean }
local sheet: Frame = nil :: any
local card: Card? = nil
local over: { text: string, pic: string?, left: number }? = nil -- итог урока: стоит на наклейке ещё секунду
local push: Spring = { x = 0, v = 0 } -- кнопка прыжка на экране качается вместе с наклейкой
local function tall(): number -- на телефоне плита выше: слова там крупнее
	return if Ui.phone() then 100 else 88
end
local KEY: { [string]: { [string]: string } } = {
	keys = { left = "A", right = "D", steer = "A D", jump = "Space", duck = "S", boost = "Shift", throw = "Click" },
	pad = { left = "L", right = "L", steer = "L", jump = "A", duck = "B", boost = "X", throw = "R2" },
	touch = {},
}
local WAY: { [string]: number } = { left = 180, right = 0, jump = -90, duck = 90 } -- куда смотрит стрелка

-- Слова говорят то же, что клавиша. У препятствия из двух дел они меняются вместе с ней.
local OWN = { fall = true, wheel = true } -- тут свои слова про прыжок
local asked = false -- в этом уроке уже просили что-то нажать
local function words(id: string, act: string): string
	asked = asked or act ~= "hold"
	if act == "duck" or act == "hold" and asked then
		return "l_" .. act
	elseif act == "jump" then
		return if OWN[id] then "l_" .. id else "l_jump"
	end
	return if OWN[id] or id == "duck" or id == "roots" or id == "beam" then "l_move" else "l_" .. id
end
-- Где следующее препятствие.
local SAFE = { coin = true, egg = true, power = true, boost = true, rage = true, gap = true, bounce = true, crack = true, cap = true }
local function danger(s: Sim.State): number
	for index = s.d // Track.CHUNK, s.d // Track.CHUNK + 1 do
		local best = math.huge
		for _, item in Sim.chunk(s, index) do
			if item.d > s.d and not SAFE[item.kind] and not s.taken[item.id] then
				best = math.min(best, item.d)
			end
		end
		if best < math.huge then
			return best
		end
	end
	return math.huge
end

local function drop()
	if card then
		card.frame:Destroy()
		card = nil
	end
end
-- Картинка и слова на плиту.
local function fill(c: Card, w: Want)
	if c.icon then
		c.icon:Destroy()
		c.text:Destroy()
	end
	c.now, c.next, c.turn, c.age = w, nil, 0, 0
	c.key, c.way, c.finger = nil, nil, nil
	local act = w.act
	local cap = KEY[w.device][act]
	local swipe = w.device == "touch" and (WAY[act] or act == "steer")
	local arrow = WAY[act] ~= nil and not swipe
	local key = if cap then math.max(58, Ui.wide(cap, 26) + 34) else 62
	local px = if Ui.phone() then 32 else 28
	c.left = key + (if arrow then 40 else 0)
	c.to = 22 + c.left + 12 + Ui.wide(w.line, px) + 30
	c.icon = Ui.new("Frame", { BackgroundTransparency = 1, AnchorPoint = V2(0.5, 0.5), Size = UDim2.fromOffset(c.left, 60) }, c.frame)
	c.face = Ui.scale(c.icon, 0.01)
	local mid = UDim2.fromOffset(31, 30)
	if cap then
		c.key = Ui.panel(c.icon, UDim2.fromOffset(key / 2, 30), UDim2.fromOffset(key, 56), Ui.WHITE, V2(0.5, 0.5), "plank")
		Ui.text(c.key, cap, UDim2.new(), UDim2.new(1, 0, 1, -6), 26, { color = Ui.INK, raw = true })
	elseif swipe then
		-- Плашка со стрелкой едет туда, куда вести пальцем.
		c.finger = Ui.panel(c.icon, mid, UDim2.fromOffset(52, 54), Ui.WHITE, V2(0.5, 0.5), "octo")
		c.way = Ui.pic(c.finger, "arrow", UDim2.new(0.5, 0, 0.5, -2), UDim2.fromOffset(38, 38), Ui.INK, V2(0.5, 0.5));
		(c.way :: GuiObject).Rotation = WAY[act] or 0
	elseif act == "throw" then
		c.key = Ui.sticker(c.icon, w.pic or "snow_mitt", mid, UDim2.fromOffset(74, 74))
	else -- нажимать нечего: галочка, а у прощённого удара щит
		local pic = w.pic or (if act == "hold" then "rush" else "check")
		Ui.pic(c.icon, pic, mid, UDim2.fromOffset(50, 50), if pic == "check" then C.leaf elseif pic == "rush" then Ui.INK else nil, V2(0.5, 0.5))
	end
	if arrow then
		c.way = Ui.pic(c.icon, "arrow", UDim2.fromOffset(key + 24, 30), UDim2.fromOffset(34, 34), Ui.INK, V2(0.5, 0.5));
		(c.way :: GuiObject).Rotation = WAY[act]
	end
	c.text = Ui.text(c.frame, w.line, UDim2.new(), UDim2.new(0, Ui.wide(w.line, px) + 20, 1, -8), px, { color = Ui.INK, align = Enum.TextXAlignment.Left })
	c.text.TextTransparency = 1
end
local function make(act: string, line: string, right: boolean, pic: string?)
	local w: Want = { act = act, line = line, pic = pic, device = Controls.device() }
	local c = card
	if c and c.right ~= right then
		drop()
		c = nil
	end
	if not c then
		local f = Ui.panel(sheet, UDim2.new(), UDim2.fromOffset(200, tall()), Ui.C.yellow, V2(if right then 1 else 0, 1), "plank")
		f.Name = "Teach"
		local function still(x: number): Spring
			return { x = x, v = 0 }
		end
		local new: Card = { frame = f, grow = Ui.scale(f, 1), now = w, turn = 0, age = 0, icon = nil, face = nil :: any, text = nil, left = 0, wide = still(0), to = 0, right = right, x = still(0), late = still(0), tail = still(0), dip = still(0), go = still(0), held = 0, kick = still(0), out = false, went = false, first = true }
		fill(new, w)
		new.wide.x = new.to
		card = new
		return
	end
	c.out, c.went = false, false
	local was = c.next or c.now
	if was.act ~= act or was.line ~= line or was.pic ~= pic or was.device ~= w.device then
		c.next = w
	end
end
-- far: сколько секунд до нажатия.
local function move(real: number, far: number)
	local c = card
	local act = if c and not c.out then c.now.act else nil
	local held = if c then c.held else 0
	local now = far < 0.16 and held < 0.7 -- пора; не нажал, клавиша снова зовёт
	local beat = tap(clock)
	local size = spring(push, if act == "jump" then (if now then 1.6 else 0.8 * beat) else 0, 34, 0.55, real)
	if abs(size) > 0.002 or act == "jump" then
		Hud.press("jump", 1 + 0.1 * size)
	end
	if not c then
		return
	end
	-- Приезжает с перелётом. Уходит, качнувшись сперва внутрь.
	if c.out then
		if not c.went then
			c.went = true
			c.x.v = 1.3
		end
		c.x.x += c.x.v * real - 13 * real * real
		c.x.v -= 26 * real
		if c.x.x < 0 then
			drop()
			return
		end
	else
		spring(c.x, 1, 13, 0.68, real)
	end
	c.age += real
	c.held = if far < 0.36 then c.held + real else 0
	local wide = spring(c.wide, c.to, 22, 0.72, real)
	local side = if c.right then -1 else 1
	local far2 = wide + 60
	local off = 22 - (1 - c.x.x) * far2
	-- Содержимое отстаёт от плиты и докатывается.
	local pull = clamp(-c.x.v * far2 * 0.02, -16, 16) * side
	local late = spring(c.late, pull, 26, 0.5, real)
	local tail = spring(c.tail, late, 24, 0.5, real)
	local kick = spring(c.kick, 0, 24, 0.38, real)
	c.frame.Size = UDim2.fromOffset(wide, tall())
	c.frame.Position = if c.right then UDim2.new(1, -8 - off, 1, -212) else UDim2.new(0, off, 1, -24)
	c.frame.Rotation = clamp(-c.x.v * 0.9, -5, 5) * side + 1.5 * kick
	c.grow.Scale = 1 + 0.06 * kick
	-- Смена: прежнее сжимается, новое выскакивает.
	local shut = 1
	if c.next and not c.out then
		c.turn += real
		shut = 1 - 1.4 * (c.turn / 0.06) ^ 2 + 0.4 * c.turn / 0.06
		if c.turn >= 0.06 then
			fill(c, c.next)
			c.first, c.age = false, 0.045
			c.kick.v += 9
			shut = 1
		end
	end
	local age = c.age - (if c.first then 0.1 else 0)
	local grown = pop(age)
	c.face.Scale = math.max(0.01, grown * shut)
	c.icon.Position = UDim2.fromOffset(22 + c.left / 2 + late, tall() / 2 - 4)
	c.icon.Rotation = -24 * (1 - grown) + late * 0.4 + (if c.key or c.finger then 0 else -7 * beat) -- галочка кивает
	local said = soft((age - 0.03) / 0.1) * math.max(shut, 0) * soft((wide / c.to - 0.86) / 0.1) -- слова не раньше, чем плита под них выросла
	c.text.Position = UDim2.fromOffset(22 + c.left + 12 + tail + 18 * (1 - pop(age - 0.03)), 0)
	c.text.TextTransparency = 1 - said
	-- Пора: клавиша уходит вниз и держится. До этого показывает нажатие.
	act = c.now.act
	local dip = spring(c.dip, if now then 1.15 else beat, 60, 0.6, real)
	if c.key and act == "throw" then
		c.key.Rotation = -14 * beat
		c.key.Position = UDim2.fromOffset(31 + 5 * beat, 30 - 6 * beat)
	elseif c.key then
		local turn = act == "steer" or act == "left" or act == "right"
		c.key.Position = UDim2.new(0, c.key.Size.X.Offset / 2, 0, 29 + 6 * dip)
		c.key.Rotation = if turn then 3 * dip * (if act == "left" then -1 else 1) else 0
	end
	if c.way and not c.finger then
		local a = math.rad(WAY[act])
		local go = 6 * math.max(0, dip)
		c.way.Position = UDim2.fromOffset(c.left - 16 + math.cos(a) * go, 30 + sin(a) * go)
	end
	if c.finger and c.way then
		local u = math.max(0, age - 0.12) * 0.87 % 1 -- взмах начинается, когда плашка встала
		if act == "steer" then
			-- Влево и вправо по дуге, на краю пауза: стрелка успевает повернуться.
			local half = u * 2 % 1
			local dir = if u < 0.5 then 1 else -1
			local go = soft((half - 0.3) / 0.45)
			local reach = dir * (go * 2 - 1) * 13 - dir * 3 * sin(math.pi * clamp((half - 0.12) / 0.2, 0, 1))
			c.finger.Position = UDim2.fromOffset(31 + reach, 30 - 5 * (1 - (reach / 16) ^ 2))
			c.finger.Rotation = dir * 9 * sin(math.pi * go)
			c.way.Rotation = (if dir == 1 then 180 else 0) + 180 * soft(half / 0.26)
		else
			-- Замах назад, резкий взмах, плашка тает на лету и выскакивает снова. Пора: взмах сразу, и плашка ждёт на краю.
			local back, go = soft(u / 0.24), clamp((u - 0.24) / 0.3, 0, 1)
			local reach, fade = -9 * back + 30 * (1 - (1 - go) ^ 3), soft((u - 0.5) / 0.12)
			if c.held > 0 and c.held < 0.7 then
				reach, fade = 21, 0
			elseif u > 0.64 then
				reach, fade = 0, 1 - soft((u - 0.64) / 0.1)
			end
			if fade > 0.98 then
				c.go = { x = 0, v = 0 }
			end
			reach = spring(c.go, reach, 55, 0.75, real) * (if act == "jump" or act == "duck" then 1 else 0.4) -- вбок места на плите меньше
			local a = math.rad(WAY[act])
			local was = c.finger.ImageTransparency
			fade = was + (fade - was) * (1 - exp(-45 * real))
			c.finger.Position = UDim2.fromOffset(31 + math.cos(a) * reach, 30 + sin(a) * reach)
			c.finger.ImageTransparency, c.finger.Fill.ImageTransparency, (c.way :: any).ImageTransparency = fade, fade, fade
		end
	end
end

-- Подсказки без правил --------------------------------------------------------
type Tip = { act: string, text: string?, pic: string?, mark: BasePart? }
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
		over = { text = L.t("t_done"), left = 0.7 }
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

local since, gone = 0, nil :: number? -- когда стрелка над вещью встала и когда пора уходить
local function point(at: BasePart?)
	local g = pointer
	if g and at and g.Parent ~= at then
		g:Destroy()
		g = nil
	end
	if at and not g then
		g = Ui.new("BillboardGui", { Size = UDim2.fromScale(0, 0), AlwaysOnTop = true, LightInfluence = 0 }, at) :: BillboardGui
		Ui.panel(g, UDim2.new(), UDim2.fromScale(1, 1), C.yellow, nil, "octo")
		Ui.pic(g, "arrow", UDim2.fromScale(0.5, 0.46), UDim2.fromScale(0.62, 0.62), Ui.INK, V2(0.5, 0.5)).Rotation = 90
		since = clock
	end
	pointer = g
	if not g then
		return
	end
	gone = if at then nil else gone or clock
	local over2 = g.Parent :: BasePart?
	local out = if gone then clamp((clock - gone) / 0.2, 0, 1) else 0
	if out >= 1 or not over2 then
		g:Destroy()
		pointer, gone = nil, nil
		return
	end
	-- Скачет как мячик: вверх по броску, у земли сплющивается.
	local u = (clock - since) % 0.62 / 0.62
	local flat2 = exp(-14 * u) + exp(-14 * (1 - u))
	local size = 5 * pop(clock - since) * (1 + 0.6 * out - 1.6 * out * out)
	g.Size = UDim2.fromScale(size * (1 + 0.14 * flat2), size * (1 - 0.16 * flat2))
	g.StudsOffsetWorldSpace = V3(0, (over2 :: BasePart).Size.Y / 2 + 3.6 + 6 * u * (1 - u) - 0.4 * flat2, 0)
end

-- Кадр ------------------------------------------------------------------------
-- front: где морды вожаков. on: сани едут, камера за ними. guest: пассажир, про дорогу ему не показывают ничего.
function Teach.update(real: number, s: Sim.State, on: boolean, guest: boolean, front: number?)
	clock += real
	snout = (front or 22) + 3
	if not sheet then
		sheet = Ui.screen("Teach", 2)
	end
	local act, line, far = nil :: string?, "", 9
	local l = if on and not guest then s.lesson else nil
	if l then
		if lesson ~= l or rest > 0 then
			clear()
			build()
			lesson, asked = l, false
		end
		items = if l.id == "giant" then {} else Lesson.items(l, function(index)
			return Sim.chunk(s, index)
		end)
		local now = Lesson.guide(l, items, s, guide)
		guide = now
		draw(real, s, l, now.steps)
		local lane = s.lane
		act = if l.id == "ramp" or l.id == "hill" or l.id == "float" then "steer" else "hold"
		for _, one in now.steps do
			if one.act == "jump" or one.act == "duck" or one.lane and not one.act and one.lane ~= lane then
				act = if one.act then one.act elseif one.lane :: number > lane then "right" else "left"
				far = (one.d - s.d) / math.max(s.v, 30)
				break
			end
			lane = one.lane or lane
		end
		line = L.t(words(l.id, act))
		if s.vine > 0 then
			act, line, far = "steer", L.t("l_loose"), 9
		elseif s.air and act ~= "steer" then
			far = 9
		end
	elseif folder then
		if on then
			leave(real, s)
		else
			clear()
		end
	end
	local wish, pic = tip, nil :: string?
	if wish and clock - wish.at > 0.1 or not on then
		wish, tip = nil, nil
	end
	point(if wish and not l then wish.o.mark else nil)
	if not act and wish then
		act, line, pic = wish.o.act, wish.o.text or L.t("t_" .. wish.id), wish.o.pic
		local n = (shown[wish.id] or 0) + real
		shown[wish.id] = n
		if n > ENOUGH then
			Teach.done(wish.id)
		end
	end
	if over then
		over.left -= real
		if over.left > 0.05 and s.d + s.v * (over.left + 0.45) > danger(s) then
			over.left = 0.05 -- впереди следующее препятствие: наклейка уезжает раньше
		end
		if over.left <= 0 or not on then
			over = nil
		end
	end
	-- Каюру в пустой левый угол. Пассажиру справа над рукавицей: слева у него каюр и кнопка «Спрыгнуть».
	local done = over
	if done then
		make("none", done.text, guest, done.pic)
	elseif act then
		make(act, line, guest, pic)
	elseif card then
		card.out = true
	end
	move(real, far)
end

-- Событие заезда, которое касается урока.
function Teach.event(e: Sim.Event)
	if e.kind == "soft" or e.kind == "giant_soft" then
		over = { text = L.t("l_free"), pic = "shield", left = 1.4 }
	elseif e.kind == "learned" and e.value == 1 then
		over = { text = L.t("t_done"), left = 0.7 }
		Sound.play("near", 1.3)
	end
end

function Teach.reset()
	clear()
	drop()
	if pointer then
		pointer:Destroy()
		pointer = nil
	end
	push = { x = 0, v = 0 }
	Hud.press("jump", 1)
	over, tip = nil, nil
end

return Teach
