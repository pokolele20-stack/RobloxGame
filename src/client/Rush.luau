--!strict
-- Мишень на хранителе и его бросок на сани. Мишень видит только тот, кто кидает: она перескакивает с места на место.
-- Бросок: вскинулся, рычит, нагоняет. Выбили три мишени: спотыкается и катится, у каждого по-своему. Не выбили: бьёт по саням. Правила в Shared.Foe.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shared = ReplicatedStorage:WaitForChild("Shared")
local Foe = require(Shared:WaitForChild("Foe"))
local Sim = require(Shared:WaitForChild("Sim"))
local Rig = require(script.Parent.Rig)
local Guard = require(script.Parent.Guard)
local Path = require(script.Parent.Path)
local Kit = require(script.Parent.DiveKit)
local Make = require(script.Parent.Make)
local Man = require(script.Parent.SnowMan)
local TrackView = require(script.Parent.TrackView)
local Fx = require(script.Parent.Fx)
local Sound = require(script.Parent.Sound)
local Ui = require(script.Parent.Ui)

local Rush = {}
local C, V2, V3, A = Ui.C, Vector2.new, Vector3.new, CFrame.Angles
local sin, cos, pi, abs, max, min, clamp, exp = math.sin, math.cos, math.pi, math.abs, math.max, math.min, math.clamp, math.exp
local ease, gate = Kit.ease, Kit.gate

-- Как валится. axis: через голову (x), бочонком (z) или волчком на брюхе (y), turns: сколько оборотов, time: за сколько, high: подлёт в долях роста, low: на сколько долей роста потом ложится, lie: сколько едет на брюхе.
-- rear: насколько вскидывается перед броском, front, back: куда откидывает лапы, пока лежит.
type Way = { axis: string, turns: number, time: number, high: number, low: number, lie: number, rear: number, live: ((any, number, number) -> ())? }
local WAY: { [string]: Way } = {
	yeti_king = { axis = "x", turns = 1, time = 0.95, high = 0.1, low = 0.36, lie = 0.85, rear = 0.3, live = function(add, w, t)
		add("Cape*", -0.9 * w, 0, 0.4 * w)
	end },
	forest_leshy = { axis = "z", turns = 1, time = 1.05, high = 0.08, low = 0.32, lie = 0.8, rear = 0.2, live = function(add, w, t)
		add("Crown*", 0.35 * w * sin(t * 15), 0, 0)
		add("Beard", 0.5 * w * sin(t * 11))
	end },
	crystal_dimetrodon = { axis = "y", turns = 2, time = 1.3, high = 0.05, low = 0.38, lie = 0.6, rear = 0.34, live = function(add, w, t)
		add("Tail", 0, 0.7 * w * sin(t * 9))
		add("Tail2", 0, 0.7 * w * sin(t * 9 - 0.8))
	end },
	dune_ammit = { axis = "z", turns = 2, time = 1.2, high = 0.08, low = 0.36, lie = 0.7, rear = 0.3, live = function(add, w, t)
		add("Tail", 0.4 * w, 0.4 * w * sin(t * 10))
	end },
	candy_kraken = { axis = "y", turns = 3, time = 1.6, high = 0.1, low = 0.24, lie = 0.6, rear = 0.22, live = function(add, w, t)
		for i, name in { "TentA*", "TentB*", "TentC*", "TentD*" } do
			add(name, 0.25 * w * sin(t * 14 + i * 1.6), 0, 0.55 * w)
		end
	end },
	inferno_dragon = { axis = "x", turns = 1, time = 1.05, high = 0.16, low = 0.34, lie = 0.8, rear = 0.32, live = function(add, w, t)
		add("Wing*1", 0.25 * w * sin(t * 13), 0, 0.5 * w * cos(t * 13))
		add("Wing*2", 0, 0, -0.5 * w * cos(t * 13 - 0.9))
	end },
	toxic_hydra = { axis = "y", turns = 2, time = 1.35, high = 0.06, low = 0.34, lie = 0.95, rear = 0.3, live = function(add, w, t)
		-- Головы тянут в разные стороны и сталкиваются.
		add("NeckA", 0.4 * w * sin(t * 9))
		add("NeckBL", 0.35 * w * sin(t * 12), 0.6 * w * sin(t * 8))
		add("NeckBR", 0.35 * w * sin(t * 10 + 2), 0.6 * w * sin(t * 7 + 1))
	end },
	void_tarasque = { axis = "x", turns = 2, time = 1.25, high = 0.05, low = 0.36, lie = 0.65, rear = 0.34, live = function(add, w, t)
		add("Neck", -0.8 * w)
		add("Tail", -0.6 * w)
	end },
}
local TRIP = 0.16 -- споткнулся: ещё на ногах
local DROP = 110 -- тянет вниз: studs за секунду в квадрате, пополам
local UP = 0.45 -- и столько встаёт

-- Куда садится мишень: первое, что у этого хранителя есть.
local SPOTS = { { "Head", "HeadA" }, { "ArmL2", "WingL1", "LegFL1", "TentAL" }, { "" }, { "ArmR2", "WingR1", "LegFR1", "TentAR" } }
local STAY, HURRY, GAP = 2.6, 1.7, 0.3 -- сколько сидит на месте, сколько на броске и пауза перед новым

local spot, stay, wait, pop = 1, STAY, 0, 0
local plate: BillboardGui?, disk: Frame, count: TextLabel? = nil, nil :: any, nil
local shown = -1
local clock = 0
type Live = { id: number, t: number, from: number, mine: number, did: { [string]: boolean } }
type Fall = { q: number, d: number, v: number, way: Way, rig: Rig.Rig, sign: number, did: { [string]: boolean }, puff: number, air: number, own: ((number, Sim.State, number) -> any)?, long: number, high: number, wide: number }
type Blow = { t: number, dir: number, party: any, did: boolean }
local live: Live? = nil
local fall: Fall? = nil
local ended = 0 -- какой бросок уже решён
local blow: Blow? = nil

-- Встал: лапы и путь снова ведёт погоня.
function Rush.up()
	local f = fall
	fall, Guard.roll = nil, false
	if f then
		local a = f.rig.anim :: any
		a.extra, a.limbs = nil, nil
		if Guard.act == f.own then
			Guard.act = nil
		end
	end
end
function Rush.clear()
	if live or blow then
		Guard.near = nil
	end
	live, blow, ended = nil, nil, 0
	Rush.up()
	if plate then
		(plate.Parent :: Instance):Destroy()
		plate, count, shown = nil, nil, -1
	end
end
function Rush.on(): boolean
	return live ~= nil or fall ~= nil or blow ~= nil
end
-- Рывок в миг, когда он спотыкается: время тянется четверть секунды.
function Rush.slow(): number
	local f = fall
	return if f then 1 - 0.55 * gate(f.q, 0.05, 0.42, 0.08, 0.2) else 1
end

---------------------------------------------------------------------------
-- Мишень
---------------------------------------------------------------------------
Rush.HEAD = 1 -- номер мишени на голове
-- Место мишени номер i на этом звере. По номеру её находят и друг, и каюр.
function Rush.place(rig: Rig.Rig, heart: Vector3, i: number): (Vector3, string)
	for _, name in SPOTS[i] do
		if name ~= "" and rig:has(name) then
			return rig:node(name).Position, name
		end
	end
	return heart, "Body"
end
-- Где сейчас мишень, какого она размера, к чему приклеена и её номер. nil: её не видно.
function Rush.mark(rig: Rig.Rig, heart: Vector3): (Vector3?, number, string, number)
	if wait > 0 or fall or blow or live and live.t > Foe.STOP then
		return nil, 0, "", 0
	end
	local at, name = Rush.place(rig, heart, spot)
	return at, rig.height * 0.13, name, spot
end
-- Попал: мишень лопается и садится в другое место.
function Rush.struck(): boolean
	wait, pop, stay = GAP, 1, if live then HURRY else STAY
	local was = spot
	repeat
		spot = math.random(#SPOTS)
	until spot ~= was
	local l = live
	if l then
		l.mine += 1
		return l.mine >= Foe.MARKS
	end
	return false
end
local function build()
	local spike = Make.part(V3(0.2, 0.2, 0.2), CFrame.identity, Ui.WHITE, Rig.root)
	spike.Transparency, spike.CastShadow = 1, false
	local g = Ui.new("BillboardGui", { Name = "Mark", AlwaysOnTop = true, LightInfluence = 0 }, spike) :: BillboardGui
	local size = 1
	for i, color in { Ui.INK, C.red, Ui.WHITE, C.red } do
		local f = Ui.new("Frame", { AnchorPoint = V2(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromScale(size, size), BackgroundColor3 = color, BorderSizePixel = 0 }, if i == 1 then g else disk) :: Frame
		Ui.new("UICorner", { CornerRadius = UDim.new(0.5, 0) }, f)
		if i == 1 then
			disk = f
		end
		size = if i == 1 then 0.9 elseif i == 2 then 0.62 else 0.34
	end
	plate = g
	return g
end
-- Рисует мишень тому, кто кидает. show: можно кидать в хранителя, need: сколько ещё мишеней до награды.
function Rush.draw(dt: number, rig: Rig.Rig?, heart: Vector3, show: boolean, need: number)
	pop = max(0, pop - dt / 0.2)
	if wait > 0 then
		wait -= dt
	else
		stay -= dt
		if stay <= 0 then
			spot, stay = (spot + math.random(#SPOTS - 1) - 1) % #SPOTS + 1, if live then HURRY else STAY
			pop = 0
		end
	end
	local at, r = nil :: Vector3?, 0
	if rig and show then
		at, r = Rush.mark(rig, heart)
	end
	local g = plate or build()
	g.Enabled = at ~= nil
	if not at then
		return
	end
	local size = 2 * r * (1 + 0.1 * sin(clock * 9)) * (0.4 + 0.6 * ease(((if live then HURRY else STAY) - stay) / 0.16))
	g.Size = UDim2.fromScale(size, size)
	;(g.Parent :: BasePart).Position = at
	local left = if live then max(0, Foe.MARKS - live.mine) else need
	if left ~= shown then
		shown = left
		if count then
			count:Destroy()
			count = nil
		end
		if left > 0 then
			count = Ui.new("TextLabel", { BackgroundTransparency = 1, Text = tostring(left), TextColor3 = Ui.WHITE, TextScaled = true, FontFace = Ui.font(), AnchorPoint = V2(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.48), Size = UDim2.fromScale(0.62, 0.62) }, disk) :: TextLabel
			Ui.new("UIStroke", { Thickness = 3, Color = Ui.INK }, count)
		end
	end
end

---------------------------------------------------------------------------
-- Кувырок
---------------------------------------------------------------------------
-- Насколько поднять середину, чтобы повёрнутое тело только касалось дороги. a: угол, half: полудлина, over, under: сколько тела выше и ниже середины. Тело здесь овал.
local function rest(a: number, half: number, over: number, under: number): number
	local tall, off = (over + under) / 2, (over - under) / 2
	return math.sqrt((tall * cos(a)) ^ 2 + (half * sin(a)) ^ 2) - off * cos(a) - under
end
-- Доля пройденного оборота: влетает быстро, докатывается медленнее.
local function rolled(u: number): number
	u = clamp(u, 0, 1)
	return u * (1.55 - 0.1 * u - 0.45 * u * u)
end
local function once(f: Fall, name: string, at: number): boolean
	if f.did[name] or f.q < at then
		return false
	end
	f.did[name] = true
	return true
end
local function dust(f: Fall, count: number, size: number, speed: number)
	local tint = TrackView.ground(f.d)
	Fx.burst(Path.frame(f.d + f.long * 0.4, Guard.x, 1), count, { color = tint:Lerp(Color3.new(1, 1, 1), 0.7), color2 = tint, size = size, life = 0.8, speed = speed, smoke = true, gravity = 18 })
end
local function step(dt: number, s: Sim.State, lead: number): any
	local f = fall :: Fall
	local way = f.way
	f.q += dt
	local q = f.q
	local u = (q - TRIP) / way.time
	local lying = TRIP + way.time
	local done = lying + way.lie + UP
	-- Ход: катится почти с прежней скоростью, на брюхе тормозит, встал и догоняет.
	if q < lying + way.lie then
		local want = s.v * (if q < lying then 0.8 else 0.8 - 0.32 * ease((q - lying) / way.lie))
		f.v += (want - f.v) * (1 - exp(-dt * 9))
	else
		local own, pull = s.d - f.d - 4, 3
		f.v += ((lead - own) * -pull * pull - 2 * pull * (f.v - s.v)) * dt * ease((q - lying - way.lie) / 0.5)
		f.v = clamp(f.v, 0.45 * s.v, 1.9 * s.v)
	end
	f.d += f.v * dt
	if q > done and abs(s.d - f.d - 4 - lead) < 2 or q > done + 3 then
		Rush.up()
		return { d = f.d }
	end
	local up, turn, mood = nil :: number?, nil :: CFrame?, nil :: string?
	if q < 0 then
		local t = q + math.sqrt(f.air / DROP)
		mood, up = "air", max(0, f.air - DROP * t * t)
	elseif u >= 0 and q < lying + way.lie then
		mood, up = "air", 0
		local a = way.turns * 2 * pi * rolled(u)
		local mid = f.high * 0.42
		if way.axis == "y" then
			turn = A(0, a * f.sign, 0)
		elseif u < 1 then
			local half = if way.axis == "x" then f.long else f.wide
			up = rest(a, half, f.high * 0.8 - mid, mid)
			turn = if way.axis == "x" then A(-a, 0, 0) else A(0, 0, a * f.sign)
		end
		up = (up :: number) + way.high * f.high * 4 * clamp(u, 0, 1) * (1 - clamp(u, 0, 1))
	elseif q < TRIP and f.air > 0 then -- упал из прыжка и уже на дороге: дуга этого прыжка его больше не поднимает
		up = 0
	end
	-- Удары о дорогу: лёг, ещё раз на каждом обороте, и дальше борозда.
	if once(f, "trip", 0) then
		dust(f, 16, 5, 26)
		if f.air > 6 then
			Fx.shake(4)
			Sound.play("smash", 0.45, 1)
		end
		Sound.play("step", 0.5, 1)
	end
	for i = 1, math.ceil(way.turns * 2) do
		if once(f, "hit" .. i, TRIP + way.time * (i - 0.45) / (way.turns * 2)) then
			local loud = clamp(1.3 - Guard.lead / 130, 0.35, 1) * (if i == 1 then 1 else 0.7)
			dust(f, 26, 8, 40)
			Man.chunks(Path.frame(f.d, Guard.x, 2).Position, 8, 34, 2.4, Path.frame(f.d).Position.Y, function(p: BasePart)
				(p :: MeshPart).TextureID, p.Color = "", TrackView.ground(f.d)
			end)
			Fx.shake(4 * loud)
			Sound.play("smash", 0.45 + 0.08 * i, loud)
		end
	end
	if q > lying and q < lying + way.lie then
		f.puff -= dt
		if f.puff < 0 then
			f.puff = 0.09
			dust(f, 7, 6, 24)
		end
	end
	return { d = f.d, up = up, flat = 0, turn = turn, mid = f.high * 0.42, mood = mood }
end

local function start(rig: Rig.Rig, s: Sim.State)
	local size = rig.size
	Guard.near, live = nil, nil
	if Guard.act then
		return -- хранитель занят другой сценой
	end
	local d = s.d - Guard.lead - 4
	local air = max(0, Guard.high) -- сбили в прыжке через арку: сначала падает
	fall = { q = -math.sqrt(air / DROP), d = d, v = s.v, way = WAY[rig.id] or WAY.yeti_king, rig = rig, sign = if math.random() < 0.5 then -1 else 1, did = {}, puff = 0, air = air, own = step, long = size.Z * 0.42, high = rig.height, wide = size.X * 0.36 }
	Guard.act, Guard.roll = step, true
	Sound.voice(rig.id, "pain", nil, 1.2)
end

-- Поза поверх общей. Зовётся из anim.tweak.
function Rush.pose(rig: Rig.Rig, o: any, foot: { [string]: { number } })
	local anim = rig.anim :: any
	local f, l, b = fall, live, blow
	if f and f.rig == rig then
		local q, way = f.q, f.way
		local lying = TRIP + way.time
		local up = lying + way.lie
		anim.next = anim.t + 0.6
		local trip = ease(q / TRIP) * (1 - ease((q - TRIP) / 0.1))
		local roll = ease((q - TRIP) / 0.1) * (1 - ease((q - lying + 0.12) / 0.2))
		local lie = ease((q - lying + 0.12) / 0.16) * (1 - ease((q - up) / 0.3))
		if way.axis == "y" then -- крутится уже на брюхе
			lie, roll = max(lie, roll), 0
		end
		local dizzy = gate(q, up - 0.2, up + UP + 0.75, 0.2, 0.4)
		local w = max(trip, roll, lie)
		for _, name in { "pitch", "roll", "slide", "shift", "chest", "chestY", "neck", "head", "look", "tilt", "beat" } do
			o[name] *= 1 - 0.85 * w
		end
		o.pitch += -0.42 * trip + 0.03 * lie * sin(q * 21)
		o.lift += -0.1 * trip - way.low * lie
		o.chest += 0.35 * trip - 0.4 * roll + 0.1 * lie
		o.neck += 0.3 * trip - 0.55 * roll + 0.25 * lie
		o.head += -0.2 * trip - 0.5 * roll + 0.15 * lie
		o.jaw += (-0.9 - o.jaw) * max(trip, lie) + (-0.2 - o.jaw) * roll
		o.ears -= 0.8 * w
		o.tail += 0.5 * roll + 0.3 * lie * sin(q * 13)
		-- Поднялся: мотает головой, глаза в разные стороны.
		o.look += 0.6 * dizzy * sin(q * 15)
		o.tilt += 0.35 * dizzy * sin(q * 15 + 0.9)
		o.roll += 0.12 * dizzy * sin(q * 7)
		o.pitch -= 0.1 * dizzy
		roll = max(roll, ease(-q / 0.1))
		local flying = q < 0 or q > TRIP and q < up
		if flying then
			anim.meltMood, anim.meltFast = "air", false
		elseif anim.mood == "air" then
			anim.hit += 3.2
		end
		anim.limbs = true
		local extra: { [string]: { number } } = {}
		anim.extra = extra
		local function add(name: string, x: number, y: number?, z: number?)
			for side = -1, 1, 2 do
				local own = string.gsub(name, "%*", if side < 0 then "L" else "R")
				local mirror = if own == name then 1 else side
				if rig.index[own] then
					local was = extra[own] or { 0, 0, 0 }
					extra[own] = { was[1] + x, was[2] + (y or 0) * mirror, was[3] + (z or 0) * mirror }
				end
				if own == name then
					break
				end
			end
		end
		for name, at in foot do
			if flying then
				at[1], at[2], at[3] = 0.08 * (1 - lie), 0, 0
			end
			-- В кувырке лапы болтаются, на брюхе раскинуты: передние вперёд, задние назад.
			local front = string.sub(name, 1, 1) == "A" or string.sub(name, 4, 4) == "F"
			local side = if string.sub(name, -1) == "L" then -1 else 1
			local phase = q * 17 + (if front then 0 else 2) + side
			add(name .. "1", (if front then 0.9 else -0.7) * lie + 0.6 * roll * sin(phase), 0, side * (0.75 * lie + 0.35 * roll))
			add(name .. "2", (if front then -0.3 else 0.5) * lie + (if front then -1 else 1) * 0.5 * roll * (1 + cos(phase)))
		end
		if way.live then
			way.live(add, max(roll, 0.7 * lie), q)
		end
		return
	end
	if l and rig == Guard.rig then
		local rear = ease(l.t / 0.35) * (1 - ease((l.t - Foe.TELL + 0.25) / 0.3)) -- вскинулся и рычит
		local wind = ease((l.t - Foe.STOP) / 0.45) -- занёс лапу над санями
		local run = ease((l.t - Foe.TELL) / 0.4) * (1 - wind)
		local high = (WAY[rig.id] or WAY.yeti_king).rear
		o.pitch += high * rear + 0.7 * high * wind - 0.07 * run
		o.chest += 0.2 * rear + 0.25 * wind
		o.neck += 0.2 * rear - 0.12 * run + 0.2 * wind
		o.head -= 0.25 * rear - 0.1 * run
		o.look += 0.3 * rear * sin(l.t * 24)
		o.jaw += (-1.05 - o.jaw) * max(rear, 0.7 * run, wind)
		o.ears -= 0.8 * max(run, wind)
		o.slide += 0.05 * run * sin(l.t * 9)
	end
	if b and rig == Guard.rig then
		-- Бьёт: наваливается всем телом, морда вниз, потом отдёргивается.
		local hit = ease(b.t / 0.13) * (1 - ease((b.t - 0.3) / 0.45))
		local back = gate(b.t, 0.4, 1, 0.15, 0.4)
		o.pitch += -0.38 * hit + 0.1 * back
		o.lift -= 0.08 * hit
		o.slide -= 0.06 * hit
		o.chest -= 0.3 * hit
		o.chestY += 0.5 * hit * b.dir
		o.neck -= 0.25 * hit
		o.look += 0.35 * hit * b.dir
		o.jaw += (-1.05 - o.jaw) * hit
	end
end

---------------------------------------------------------------------------
-- Ход сцены
---------------------------------------------------------------------------
-- Каждый кадр до хранителя. Время броска идёт за правилами: у каюра и у друга своё.
function Rush.tick(dt: number, s: Sim.State)
	clock += dt
	local rig = Guard.rig
	if not rig or s.caught then
		Rush.clear()
		return
	end
	if fall and Guard.act ~= fall.own then
		Rush.up() -- началась другая сцена
	end
	local f: Foe.Foe? = s.foe
	if f and f.rush and not f.over and f.id ~= ended then
		local l = live
		if not l or l.id ~= f.id then
			Rush.up()
			l = { id = f.id, t = f.t, from = Guard.lead, mine = 0, did = {} }
			live = l
			wait, stay = 0, HURRY
			Sound.voice(rig.id, "roar", nil, 1.1)
			Fx.shake(2)
		end
		local on = l :: Live
		on.t = f.t
		-- Нагоняет рывками: лапами достаёт до саней к STOP.
		local u = clamp((on.t - Foe.TELL) / (Foe.STOP - Foe.TELL), 0, 1)
		local close = 15 + 1.25 * max(0, Guard.reach() - 14)
		local far = max(close, min(on.from, 62))
		Guard.near = far + (close - far) * (0.65 * u + 0.35 * ease(u)) + 2.5 * sin(u * 5 * pi) * (1 - u)
		for i = 1, 3 do
			if not on.did["roar" .. i] and on.t > Foe.TELL + i * 1.25 then
				on.did["roar" .. i] = true
				Sound.voice(rig.id, "effort")
			end
		end
	elseif live and not (f and f.rush) then
		live, Guard.near = nil, nil
	end
	local b = blow
	if b then
		b.t += dt
		if not b.did and b.t >= 0.11 then
			b.did = true
			Fx.shake(5)
			Sound.play("smash", 0.6, 1)
			Sound.play("crash", 0.8, 0.8)
			Fx.burst(Path.frame(s.d - 5, s.x, s.y + 3), 26, { color = TrackView.ground(s.d):Lerp(Color3.new(1, 1, 1), 0.7), color2 = TrackView.ground(s.d), size = 5, life = 0.8, speed = 34, smoke = true, gravity = 20 })
			if b.party then
				b.party:bump(b.dir, 0.55)
			end
		end
		local close = 15 + 1.25 * max(0, Guard.reach() - 14)
		local bow = ease(b.t / 0.13) * (1 - ease((b.t - 0.3) / 0.45)) -- кланяется в ударе: корпус чуть позади, чтобы морда встала перед другом, а не в нём
		Guard.near = if b.t < 0.7 then close + 0.5 * rig.height * bow else nil
		if b.t > 1.4 then
			blow = nil
		end
	end
end
-- Событие правил: выбили (win) или не выбили.
function Rush.over(win: boolean, s: Sim.State, party: any)
	local rig = Guard.rig
	if not rig then
		return
	end
	local id = if s.foe then s.foe.id else 0
	if id == ended and id > 0 then
		return -- друг свою третью мишень уже видел
	end
	ended = id
	if win then
		start(rig, s)
	else
		live = nil
		blow = { t = 0, dir = if s.x > Guard.x then 1 else -1, party = party, did = false }
		Sound.voice(rig.id, "effort", nil, 1.2)
	end
end
-- Сцена, при которой в хранителя кидать нечего.
function Rush.busy(): boolean
	return fall ~= nil or blow ~= nil
end
function Rush.left(): number?
	return if live then max(0, Foe.MARKS - live.mine) else nil
end
-- Для замеров: сколько прошло кувырка.
function Rush.clock(): number?
	return if fall then fall.q else nil
end
return Rush
