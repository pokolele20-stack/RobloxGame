--!strict
-- Хранитель мира: выход на трассу, погоня, бросок и поимка. У каждого свой выход.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shared = ReplicatedStorage:WaitForChild("Shared")
local Sim = require(Shared:WaitForChild("Sim"))
local Balance = require(Shared:WaitForChild("Balance"))
local Track = require(Shared:WaitForChild("Track"))
local Zones = require(Shared:WaitForChild("Zones"))
local Rig = require(script.Parent.Rig)
local Animator = require(script.Parent.Animator)
local Beast = require(script.Parent.Beast)
local TrackView = require(script.Parent.TrackView)
local Alive = require(script.Parent.Alive)
local Path = require(script.Parent.Path)
local Make = require(script.Parent.Make)
local Hills = require(Shared:WaitForChild("Hills"))
local Leap = require(Shared:WaitForChild("Leap"))
local Fx = require(script.Parent.Fx)
local Sound = require(script.Parent.Sound)
local Pit = require(script.Parent.Pit)
local Art = require(script.Parent.Art)
local Halt = require(script.Parent.Halt)
local Trace = require(script.Parent.Trace)
local Soil = require(script.Parent.Soil)

local Guard = {
	rig = nil :: Rig.Rig?,
	side = 1, -- с какой стороны от саней бежит
	x = 0,
	lead = 0, -- отставание на экране: догоняет настоящее плавно
	span = 30, -- размер для камеры
	ASIDE = 30, -- на сколько сбоку от саней бежит, когда догоняет: по своей ширине с крыльями
	half = 20, -- половина этой ширины
	ENTER = 1.5, -- сколько длится выход
	fly = 0.9, -- сколько он в воздухе
	tall = 0, -- откуда выходит по высоте: с неба больше нуля, из-под земли меньше
	pre = 0, -- сколько перед выходом вспухает дорога: только у тех, кто живёт под землёй
	still = false, -- у обочины идёт сценка: деревьев на дорогу он в это время не валит
	calm = false, -- идёт урок: хранитель держится дальше и не закрывает дорогу
	stand = nil :: number?, -- сцена с другом: на таком расстоянии за санями он стоит до старта
	act = nil :: ((number, Sim.State, number) -> any)?, -- сцена ведёт его сама: место, высота, поворот (SwapGuard)
	prey = nil :: Vector3?, -- сцена с другом: стоит, смотрит сюда и сам ничего не затевает, позу ведёт PairHit
	high = 0, -- насколько он сейчас над дорогой в прыжке
	roll = false, -- катится кувырком: сносит и арки
	flank = 0, -- 0..1: сцена ведёт его сбоку вровень с санями, за краем дороги
	room = 14, -- и на столько дальше края
	turn = 0, -- и на сколько он там повёрнут к саням
	drag = 0, -- на сколько он дальше от саней, чем по правилам: сцена двигает только картинку (Fling)
	near = nil :: number?, -- кидает глыбу: на экране держится на таком расстоянии от саней (Pan)
	center = false, -- за ним смотрит пассажир: бежит прямо за санями
	prey = nil :: Vector3?, -- каюр спрыгнул: смотрит на него, а не на сани
	rest = false, -- сцена у закрытых ворот: порычал и ждёт
	halt = nil :: any, -- останавливает сани своим приёмом
	STRIKE = 0.95, -- через сколько после броска лапа падает на сани
	d = 0, -- где на дороге стоит
	up = 0, -- высота прыжка при выходе: камера поднимает взгляд следом
	at = CFrame.identity, -- где стоит, пока держит сани: отсюда его сбивает Бо
}
local mood: Animator.Mood = "run"
local roar = 0 -- сколько ещё рычать
local enter = math.huge -- время с начала выхода
local landed = false
local still = 0 -- сколько секунд стоит на месте
local cleared = 0 -- докуда дорога уже расчищена
local quake = 0 -- через сколько от топота упадёт следующее дерево
local hop = Leap.new()
local fix = Vector3.zero -- сдвиг тела, при котором лапа лежит на санях
local from, fromX = 0, 0
local vx = 0 -- скорость поперёк дороги: зверь такого роста разгоняется вбок и тормозит, а не прыгает к цели
local wasOff = 2 -- фаза прыжка с горки в прошлом кадре
local held, slip = nil :: number?, 0 -- высота тела в конце падения и сколько до своей ему осталось
local sway, swayV = 0, 0 -- на какой он стороне сейчас: от -1 до 1, между ними переходит дугой
local crossing = false
local wish = 0 -- сколько секунд подряд сани держатся на его стороне

-- Выход: откуда прыгает относительно места приземления. back назад, y вверх (минус: из-под земли), arc высота дуги.
-- climb: какую часть выхода он лезет на арку с той стороны, from: с какой доли прыжка поза начинается, когда он с неё падает.
local ENTER: { [string]: { back: number, y: number, arc: number, lead: number?, fly: number?, from: number?, climb: number? } } = {
	yeti_king = { back = 125, y = 0, arc = 66 }, -- перемахивает через ворота с рогами и садится перед ними
	forest_leshy = { back = 130, y = 0, arc = 40, fly = 1.05, from = 0.45, climb = 0.52 }, -- перелезает через ворота мира, как паук: сначала над аркой рога и глаза, потом весь он, и валится на дорогу
	crystal_dimetrodon = { back = 6, y = -34, arc = 17, fly = 0.8 }, -- пробивает дорогу снизу
	dune_ammit = { back = 14, y = -36, arc = 20, fly = 0.8 },
	candy_kraken = { back = 0, y = -46, arc = 4, fly = 0.56 },
	inferno_dragon = { back = 130, y = 120, arc = -20, lead = 28 }, -- пикирует
	toxic_hydra = { back = 0, y = -48, arc = 12, fly = 0.8 },
	void_tarasque = { back = 22, y = 30, arc = 0, fly = 0.45 }, -- падает с неба, впереди него по дороге растёт тень
}

local GATE = { top = 58, half = 16 } -- ворота миров с запасом: высота и половина глубины
local START = { d = -62, top = 60, half = 15 } -- ворота лагеря
local ARCH = { top = 59, half = 12.5 } -- арка маятника
local ARCHES: { any } = {} -- арки впереди, одна таблица на все кадры
local FLY = 0.9
local LEAD = 50 -- на каком расстоянии от саней приземляется
local gate: { d: number, top: number, half: number }? = nil -- ворота, через которые он сейчас прыгает
local over = { back = 0, arc = 0, land = 0, even = false }
local lastD: number? = nil
local shade: BasePart? = nil -- тень того, кто падает сверху
local function noShade()
	if shade then
		shade:Destroy()
		shade = nil
	end
end
local INK = Color3.fromHex("0B0620")
local pace = 0 -- с какой скоростью бежит на самом деле

-- Кто хватает рукой, а не лапой. В мерках модели: где кисть относительно корпуса, когда рука вытянута, сколько от запястья до низа ладони и до кончиков согнутых пальцев.
local HAND: { [string]: { x: number, z: number, drop: number, long: number } } = {
	forest_leshy = { x = 5.4, z = 9.8, drop = 1.7, long = 4.6 },
}

local SWELL = 0.4 -- сколько вспухает дорога, прежде чем лопнуть
local pit: Pit.Pit? = nil -- воронка, из которой он вышел: остаётся лежать на дороге
local begun = false
local off = true -- уже оттолкнулся от арки
local hole = 0 -- где она на трассе
-- Дальше не едет, но и в дорогу не уходит. Рост из-под земли: быстрый вылет, верх чуть раньше середины, вниз с разгоном.
local TOP = 0.46
local function rise(u: number, from: number, top: number): number
	return if u < TOP then top - (top - from) * ((TOP - u) / TOP) ^ 2 else top * (1 - ((u - TOP) / (1 - TOP)) ^ 2)
end

-- На сколько сани отъедут от ворот мира, прежде чем хранитель прыгнет: приземляется он уже за воротами. Сани в это время едут в замедлении 0,45.
-- На сколько от своего места он вытянут вперёд: ближе к саням встать нельзя.
function Guard.reach(): number
	return if Guard.rig then Guard.rig.size.Z * 0.5 else 0
end

function Guard.wait(v: number, index: number): number
	-- Кто выходит из-под земли, пробивает дорогу позади саней: им нужно отъехать на две его длины.
	local e = ENTER[Zones.list[index].guard]
	local y = e.y
	if e.from then
		return LEAD + 4 + 66 - v * 0.45 * (e.fly or FLY)
	end
	return math.max(if y < 0 then 98 elseif y > 0 then v * Guard.OMEN else 0, LEAD + 4 + 88 - v * 0.45 * (e.fly or FLY))
end

-- Высота дуги, при которой тело проходит над воротами. r: сколько ещё до места приземления.
local function clear(e: any, d: number, half: number, power: number)
	local g = gate :: any
	local gap = d - g.d
	over.back = if e.y == 0 then math.max(e.back, gap + half + (if over.even then 46 else 20)) else e.back -- с разбега дуга ниже, и он не вылетает за верх кадра
	over.arc = e.arc
	if e.y < 0 then
		return -- выходит из-под земли уже за воротами
	end
	for k = -2, 2 do
		local r = math.clamp((gap + half * k / 2) / over.back, 0, 1)
		local u = if e.y > 0 then math.sqrt(1 - r) else 1 - r ^ (1 / power)
		if r > 0.01 and r < 0.99 then
			over.arc = math.max(over.arc, math.min(130, (g.top - e.y * r) / (4 * u * (1 - u))))
		end
	end
end

-- Следующий хранитель собран заранее и ждёт вне сцены: в кадре его выхода остаётся только поставить его на дорогу.
local ahead: { index: number, big: number, rig: Rig.Rig }? = nil
local growth = 1 -- рост нынешнего
local function build(index: number, big: number): Rig.Rig
	local z = Zones.list[index]
	local rig = Rig.new(z.guard, Rig.heightFor(z.guard, z.guardSize * big), nil, if big > 1 then "gold" else "normal", z.guard)
	rig.anim.hunter = true -- бежит как хранитель: лапы стоят в мире (Hunt)
	return rig
end
local function prepare(s: Sim.State)
	local wild = Track.wildOf(s.seed)[s.wildNext]
	if wild then
		Rig.warm(wild.pet)
	end
	local z = Zones.list[s.zone + 1]
	if ahead or not z or s.race or s.stop and z.start > s.stop or z.start - s.d > 1400 then
		return
	end
	Rig.warm(z.guard, if growth > 1 then "gold" else nil)
	if z.start - s.d < 700 then
		local rig = build(s.zone + 1, growth)
		Beast.ready(rig)
		rig.model.Parent = nil
		ahead = { index = s.zone + 1, big = growth, rig = rig }
	end
end

local function wide(rig: Rig.Rig): number
	return math.max(rig.size.X, rig.size.Z)
end
-- Мягкая тень на дороге: размытый круг и плотная середина. dark: от 0 до 1.
local function shadow(at: CFrame, size: number, dark: number)
	if not shade then
		local p = Make.part(Vector3.new(1, 1, 0.1), CFrame.new(0, -400, 0), INK, Rig.root)
		p.CastShadow, p.Transparency = false, 1
		local g = Instance.new("SurfaceGui")
		g.Name, g.Face, g.LightInfluence, g.SizingMode, g.CanvasSize = "Art", Enum.NormalId.Front, 0, Enum.SurfaceGuiSizingMode.FixedSize, Vector2.new(256, 256)
		for i, k in { 1, 0.66 } do
			local image = Instance.new("ImageLabel")
			image.Name, image.Image, image.ImageColor3, image.BackgroundTransparency = tostring(i), Art.glow, INK, 1
			image.Position, image.Size = UDim2.fromScale((1 - k) / 2, (1 - k) / 2), UDim2.fromScale(k, k)
			image.Parent = g
		end
		g.Parent = p
		shade = p
	end
	local p = shade :: BasePart
	p.Size, p.CFrame = Vector3.new(size * 1.7, size * 1.7, 0.1), at * CFrame.Angles(math.pi / 2, 0, 0)
	for _, image in (p :: any).Art:GetChildren() do
		image.ImageTransparency = 1 - dark
	end
end

-- Кто падает с неба, проносится над упряжкой ещё до своего выхода: тень бежит по дороге навстречу и накрывает сани. u: от 0 до 1.
Guard.OMEN = 0.6
function Guard.omen(index: number, s: Sim.State, u: number): boolean
	if ENTER[Zones.list[index].guard].y <= 0 then
		return false
	end
	shadow(Path.frame(s.d + 120 - 125 * u, s.x * 0.5, 0.35), 20 + 30 * u, 0.35 + 0.45 * u)
	Fx.shake(0.8 * u)
	return true
end

local function release()
	if Guard.halt then
		Guard.halt:destroy()
		Guard.halt = nil
	end
end

function Guard.clear()
	release()
	noShade()
	Guard.act = nil
	if pit then
		pit:destroy()
		pit = nil
	end
	if Guard.rig then
		Guard.rig:destroy()
		Guard.rig = nil
	end
	if ahead then
		ahead.rig:destroy()
		ahead = nil
	end
end

-- Новый хранитель начинает выход. big: рост во время события йети. open: ворот на дороге нет (гонка вдвоём).
function Guard.spawn(index: number, big: number, lead: number?, open: boolean?)
	local waits = if ahead and ahead.index == index and ahead.big == big then ahead.rig else nil
	if waits then
		ahead = nil
	end
	Guard.clear()
	local z = Zones.list[index]
	local rig = waits or build(index, big)
	rig.model.Parent = Rig.root
	growth = big
	rig.anim.onStep = function(at: Vector3, heavy: number, leg: any)
		Trace.step(rig, leg)
		if Guard.lead < 75 then
			local near = 1 - Guard.lead / 80
			Fx.shake(0.35 * near)
			Sound.voice(rig.id, "step", nil, 1.1 * near) -- топот погони: чем ближе, тем громче
			-- Клубы в стороны из-под лапы и над дорогой: из одной точки на полу они сливались в белый шар, наполовину утопленный в неё.
			local turn = CFrame.new(at) * CFrame.Angles(0, at.Z, 0)
			for i = 0, 4 do
				Fx.burst(turn * CFrame.Angles(0, i * 1.257, 0) * CFrame.new(3.4, 2, 0) * CFrame.Angles(0, 0, -1), 1, { color = Soil.color(Path.near(at) - Path.fore), size = 3.4, life = 0.6, speed = 16, smoke = true })
			end
			if heavy > 3 then
				Fx.shake(1.6 * near)
			end
			if not leg then -- удар мимо саней: комья и пыль летят вперёд вместе с погоней, иначе они в тот же миг остались бы позади
				local away = Path.frame(Path.near(at) - Path.fore).LookVector
				local run = math.max(pace, 20) -- после пересадки счёт скорости на кадр бывает ниже нуля
				Alive.chips(CFrame.new(at), (away + Vector3.new(0.45 * math.sign(-Guard.side), 0, 0)).Unit * run * 2.4, 22) -- комья и к саням: он держится сбоку от них
				local snow = Soil.color(Path.near(at) - Path.fore):Lerp(Color3.fromHex("5C7396"), 0.22) -- чуть темнее дороги, иначе облака на ней не видно
				local jet = CFrame.lookAt(at, at + away) * CFrame.new(0, 1.5, 0)
				Fx.burst(jet * CFrame.Angles(-1, 0, 0), 11, { color = snow, color2 = Color3.new(1, 1, 1), size = 4, life = 0.6, speed = run * 1.1, spread = 30, smoke = true })
				Fx.burst(jet * CFrame.Angles(-0.6, 0, 0), 9, { color = snow, color2 = Color3.new(1, 1, 1), size = 2.6, life = 0.6, speed = run, spread = 45, smoke = true })
			end
		end
	end
	Guard.rig = rig
	Guard.span = math.max(rig.height, rig.size.Z * 0.7, 20)
	Guard.half = (rig.full or rig.size).X * 0.57 -- на бегу хвост и крылья ходят шире, чем в покое
	Guard.ASIDE = math.max(30, Guard.half + 9)
	begun, landed, roar = false, false, 0
	Guard.pre = if (ENTER[z.guard] or ENTER.forest_leshy).y < 0 then SWELL else 0
	enter = -Guard.pre
	Guard.tall = if open then 0 else (ENTER[z.guard] or ENTER.forest_leshy).y
	Guard.fly = if open or index == 1 then FLY else (ENTER[z.guard] or ENTER.forest_leshy).fly or FLY
	Guard.x, cleared = 0, 0
	vx, sway, swayV, wish, crossing = 0, 0, 0, 0, false
	fix = Vector3.zero
	hop = Leap.new()
	held, slip = nil, 0
	gate = if open then { d = math.huge, top = 0, half = 0 } elseif index == 1 then START else { d = z.start, top = GATE.top, half = GATE.half }
	lastD, pace = nil, 0
	if lead then
		Guard.lead = math.clamp(lead, 10, (ENTER[z.guard] or ENTER.forest_leshy).lead or LEAD)
	end
end

-- Уже бежит: его привела сюда сцена. x: где он поперёк дороги, side: с какой стороны от саней держится.
-- run: приземлился сбоку от саней и бежит с этой скоростью (Arrive).
function Guard.join(lead: number, x: number, side: number, run: number?)
	enter, begun, landed = 99, true, true
	Guard.lead, Guard.x, Guard.side, sway = lead, x, side, if run and not Guard.center then side else 0
	pace, vx, swayV = run or 0, 0, 0
end
-- Следующий хранитель, уже собранный: до своего выхода он может ждать у дороги.
function Guard.next(index: number): Rig.Rig?
	return if ahead and ahead.index == index then ahead.rig else nil
end

function Guard.roar(seconds: number)
	roar = seconds
end

-- Хранитель не обегает препятствия, а сносит их, и деревья у обочины тоже.
local BREAKS = { block = true, drop = true, ball = true, fall = true, log = true, bar = true, crack = true, column = true, wheel = true, vine = true, portal = true }
local function trample(s: Sim.State, a: number, b: number, forward: Vector3)
	for index = math.max(0, math.floor(a / Track.CHUNK)), math.floor(math.max(0, b) / Track.CHUNK) do
		for _, item in Sim.chunk(s, index) do
			if item.d > a and item.d <= b and (BREAKS[item.kind] or Guard.roll and item.kind == "swing") and math.abs(item.x - Guard.x) < math.min(Guard.half, 20) + (if item.r > 12 then item.r else 0) then
				if TrackView.smash(item.id, forward * s.v * 0.6, true) then
					Sound.play("smash", 0.7, 0.6)
				end
			end
		end
	end
	for i, at in TrackView.sweep(a, b, Guard.x, Guard.half * 0.7, forward * s.v, if Guard.drag ~= 0 then 90 else nil) do
		Fx.smash(at * CFrame.new(0, 4, 0), forward * s.v * 0.5)
		if i == 1 then
			Sound.play("smash", 0.4, 0.8)
		end
	end
end

local function impact(at: CFrame, power: number, dust: number?)
	Trace.stamp(Guard.rig)
	Fx.smash(at, Vector3.zero)
	Fx.burst(at, dust or 34, { color = Soil.color(Path.near(at.Position) - Path.fore), size = 9, life = 0.9, speed = 46, smoke = true })
	Fx.shake(power)
end

-- Погоня. dt игровое время, start: сани ещё только трогаются.
-- hold: дальше этого места он не бежит. Это ворота следующего мира: свой он не покидает.
function Guard.chase(dt: number, s: Sim.State, start: boolean, hold: number?)
	local rig = Guard.rig
	if not rig then
		return
	end
	release()
	prepare(s)
	enter += dt
	roar -= dt
	rig.anim.plain = nil
	if pit then
		pit:step(dt)
		if s.d > hole + 600 then -- дороги под ней уже нет
			pit:destroy()
			pit = nil
		end
	end
	-- Ближе всего морда у середины саней, у длинного тоже: иначе он бежал бы наполовину впереди них и прыгал назад.
	local lead = if start then Guard.stand or 24 else math.max(s.lead, 10 + math.max(0, Guard.reach() - 14))
	if Guard.calm then
		lead = math.max(lead, 85)
	end
	-- Над обрывом камера каюра висит за санями: хранитель летит дальше за ней, а не через неё.
	local hill = if start or s.race or Guard.center then nil else Hills.at(s.d)
	if hill and s.d > hill.crest and s.d < hill.foot then
		lead = math.max(lead, 66)
	end
	-- Пассажир смотрит ему в морду: длинный держится дальше на столько, на сколько вытянут, иначе морда не влезает в кадр. У самой поимки разницы нет.
	if Guard.center and not start then
		lead += 1.3 * math.max(0, Guard.reach() - 14) * math.clamp((lead - 10) / 16, 0, 1)
	end
	-- В первой погоне йети не ловит: морда и лапа у края кадра. Ближе он закрывал бы новичку дорогу, дальше его не видно.
	if s.intro then
		lead = math.max(lead, 28)
	end
	if Guard.near then
		lead = Guard.near
	end
	-- Переходит на другую сторону: длинный держится за камерой, а не идёт сквозь неё, даже если сани в этот миг споткнулись.
	crossing = crossing and sway * Guard.side < 0.75
	if crossing then
		lead = math.max(lead, rig.size.Z * 0.5 + 44)
	end
	if Guard.drag ~= 0 then -- сцена (Fling) держит его ближе или дальше, потом он сам возвращается на место
		lead = math.max(if Guard.flank > 0 then -20 else 16, lead + Guard.drag)
		Guard.drag -= math.clamp(Guard.drag, -10 * dt, 10 * dt)
	end
	-- Пока идёт выход, хранитель держится на виду, потом занимает своё место.
	if enter < Guard.ENTER + 0.5 then
		lead = math.min(lead, if start and Guard.stand then lead else (ENTER[rig.id] or ENTER.forest_leshy).lead or LEAD)
		if not start then
			lead = math.max(lead, Guard.reach() + 16) -- выходит на середину дороги: сани не должны оказаться под ним
		end
	end
	-- Отстаёт не быстрее, чем уезжают сани: назад по дороге он не скользит. После посадки с выхода тормозит треть секунды, а не встаёт в один кадр.
	local brake = if start or enter < Guard.fly then 1 else math.clamp((enter - Guard.fly) / 0.35, 0, 1)
	Guard.lead = if start then lead else math.min(Guard.lead + (lead - Guard.lead) * (1 - math.exp(-dt * (if Guard.flank > 0 then 12 else 4))), Guard.lead + s.v * dt * brake)
	-- Сторону меняет только далеко за камерой и когда сани прижали его надолго, а не от каждого поворота.
	wish = if s.x * Guard.side > 8 and Guard.lead > 64 then wish + dt else 0
	if wish > 1.2 then
		Guard.side, wish, crossing = -Guard.side, 0, true
	end
	local pull = 2.4 -- переход между сторонами занимает около двух секунд
	swayV += ((if enter < Guard.ENTER or start and Guard.stand or Guard.center then 0 else Guard.side) - sway) * pull * pull * dt - 2 * pull * swayV * dt
	sway += swayV * dt
	local aside = sway * (Guard.ASIDE + (if s.intro then 6 else 0)) * math.clamp((95 - Guard.lead) / 40, 0, 1)
	pull = 2.8 + 1.8 * math.clamp((45 - Guard.lead) / 20, 0, 1) -- вплотную следит за санями внимательнее, издали не повторяет каждый поворот
	if Guard.flank > 0 then
		aside = Guard.side * math.max(Guard.ASIDE, Balance.TRACK_HALF + Guard.room - s.x * Guard.side) -- на полосы не заходит
	end
	vx += (s.x + aside - Guard.x) * pull * pull * dt - 2 * pull * vx * dt
	Guard.x += vx * dt
	local d = s.d - Guard.lead - 4
	local own = if Guard.act and not start and enter > Guard.fly then Guard.act(dt, s, lead) else nil
	if own then
		d = own.d
		Guard.lead = s.d - d - 4
		if own.x then
			vx = if dt > 0 then (own.x - Guard.x) / dt else 0
			Guard.x = own.x
		end
	end
	if hold then
		-- Тормозит плавно и рычит вслед.
		local last = lastD or hold
		d = math.max(last, math.min(d, last + math.max(0, hold - last) * (1 - math.exp(-dt * 5))))
		Guard.lead = s.d - d - 4
	end
	if lastD and dt > 0 then
		pace += ((d - lastD) / dt - pace) * (1 - math.exp(-dt * 12))
	end
	lastD = d
	if not start and Guard.lead < 70 then
		trample(s, cleared, d + 8, Path.frame(d).LookVector)
	end
	cleared = math.max(cleared, d + 8)
	quake -= dt
	if not start and not Guard.rest and not Guard.still and quake < 0 and enter > Guard.ENTER and Guard.lead < 60 then
		-- Падает секунду, поэтому начинает далеко впереди: ложится, когда сани рядом. И с другого края: свой он закрывает собой.
		local at = TrackView.quake(s.d + 25 + s.v * 0.7, -Guard.side, Path.frame(s.d).LookVector)
		if at then
			quake = 1 + math.random() * 0.5
			Fx.burst(at * CFrame.new(0, 2, 0), 10, { color = Soil.color(s.d), size = 5, life = 0.7, speed = 16, smoke = true })
			Sound.play("smash", 0.5, 0.5)
		end
	end
	Alive.push(d + 14, Guard.x, 58, 1.7) -- деревья отшатываются от него

	-- Арки над дорогой он перепрыгивает.
	if enter > Guard.fly and not hop.to then
		local arches = ARCHES
		table.clear(arches)
		for index = math.max(0, math.floor(d / Track.CHUNK)), math.floor((d + s.v * 1.6 + 120) / Track.CHUNK) do
			for _, item in Sim.chunk(s, index) do
				if item.kind == "swing" and item.d > d + 6 then
					table.insert(arches, { at = item.d, pad = ARCH.half + rig.size.Z * 0.42, need = ARCH.top })
				end
			end
		end
		table.sort(arches, function(p: any, q: any)
			return p.at < q.at
		end)
		Leap.over(hop, d, s.v, arches)
	end
	local flying = hop.to ~= nil and d > hop.from
	local high = hop.tall > 40
	local up = Leap.at(hop, s, d, Guard.x)
	if flying and high and not hop.to then
		impact(Path.frame(d, Guard.x, 1), 2.6 * math.clamp(1 - Guard.lead / 110, 0.2, 1))
		Sound.play("smash", 0.5, math.clamp(1 - Guard.lead / 110, 0.2, 1))
	end
	if held then -- поднялся после падения посреди чужой дуги: догоняет её, а не оказывается на ней
		slip, held = held - up, nil
	end
	slip *= math.exp(-6 * dt)
	up += slip
	Guard.high = up
	Leap.pose(rig.anim, hop, up)
	-- С горки прыгает следом за санями, выше и тяжелее их.
	local off = if start or s.race or own then nil else Hills.tau(d)
	rig.anim.fall, rig.anim.climb = off ~= nil, if start or s.race then 0 else Hills.climb(d)
	if off then
		local k = math.clamp(off, 0, 1)
		rig.anim.tau, rig.anim.up, rig.anim.vault, rig.anim.floor = off, 60 * k * (1 - k), false, 0
		up += 44 * k * (1 - k)
		if off >= 1 and wasOff < 1 then
			local loud = math.clamp(1 - Guard.lead / 130, 0.25, 1)
			impact(Path.frame(d, Guard.x, 1), 4 * loud)
			Sound.play("smash", 0.5, loud)
		end
	end
	wasOff = off or 2
	if own and own.up then
		up, rig.anim.tau = own.up, nil
	end
	-- Обочина ниже дороги: тело опускается, когда на ней уже половина лап, а высоту каждой лапы считает Beast.
	local sunk = 2.4 * math.clamp((math.abs(Guard.x) - Balance.TRACK_HALF - 2) / 6, 0, 1)
	rig.anim.road, rig.anim.sunk = Guard.x, sunk + 0.2
	up -= sunk
	-- Лапы идут с той скоростью, с какой он движется: пока стоит, на месте не бежит.
	local speed = if start then 0 else math.clamp(pace, 0, s.v * 1.5) * 1.1
	local u = enter / Guard.fly
	local breach = 0
	local scale = 0 -- ещё лезет на ворота: от 1 до 0
	if u < 1 then
		-- Выход: дуга от своего места до дороги, над воротами.
		local e = ENTER[rig.id] or ENTER.forest_leshy
		local power = if start then 2 else 1.6
		if not begun then
			begun = true
			if not start then
				d = math.min(d, s.d - lead - 4) -- ещё не показался: встаёт сразу на своё место
			end
			over.land = d + (if start then 0 else s.v * 0.45 * (Guard.pre + Guard.fly))
			over.even = e.y <= 0 and not start -- на ходу летит ровно, как сани под ним
			clear(e, over.land, (gate :: any).half + rig.size.Z * 0.42, if over.even then 1 else power)
			-- Из-под земли встаёт за санями и гонится прыжком: под упряжкой и перед ней дорогу не пробивает.
			if e.y < 0 then
				-- Воронка по размаху тела, но не шире дороги. Приземляется уже за её краем.
				local r = math.clamp((rig.full or rig.size).X * 0.45, 15, 24)
				over.back = math.max(r * 1.3 + rig.size.Z * 0.5, over.land - (s.d - 18 - (rig.full or rig.size).Z * 0.5))
				hole = over.land - over.back
				if pit then
					pit:destroy()
				end
				pit = Pit.new(Path.frame(hole, 0, 0), r, TrackView.ground(hole))
				Sound.play("near", 0.4, 1)
			end
			if e.from and not start and (gate :: any).d < math.huge then
				-- Оттолкнулся от арки: дальше только падает, всё быстрее.
				over.back = over.land - (gate :: any).d - 6
				over.arc = GATE.top - 27
				off = false
			end
			if e.y > 0 then
				Fx.shake(1.6)
			end
		end
		local out = math.max(u, 0)
		local way = if e.y > 0 then u * (0.45 + 0.55 * u) else 1 - (1 - out) ^ power
		local along = if e.y < 0 then math.clamp((u - 0.2) / 0.8, 0, 1) ^ 1.25 elseif over.even then u else way
		-- Место приземления выбрано сразу и за санями не едет.
		d = over.land - over.back * (1 - along)
		Guard.lead = math.max(10, s.d - 4 - over.land)
		up = if e.y < 0 then rise(out, e.y, e.arc) else e.y * (1 - way) + over.arc * 4 * u * (1 - u)
		if e.from and not start and (gate :: any).d < math.huge then
			local climb = e.climb or 0
			local v = math.clamp((u - climb) / (1 - climb), 0, 1)
			out = e.from + (1 - e.from) * v
			up = over.arc * (1 - (0.3 + 0.7 * v) ^ 2) / 0.91
			d = over.land - over.back * (1 - v)
			scale = if climb > 0 then math.clamp(1 - u / climb, 0, 1) else 0
			-- Руки держатся за перекладину, пока он не перевалился через неё.
			local hold = 1 - math.clamp(v / 0.45, 0, 1)
			local hands: { [number]: any } = {}
			for side = -1, 1, 2 do
				hands[side] = { at = Path.frame((gate :: any).d - 2, 11 * side, over.arc + 4), k = hold * hold * (3 - 2 * hold), fist = 0.8 }
			end
			rig.anim.clasp = if hold > 0 then hands else nil
			if scale == 0 and not off then
				off = true
				rig.anim.extra = nil
				local top = Path.frame((gate :: any).d, 0, GATE.top - 8)
				Fx.burst(top, 26, { color = TrackView.ground(over.land), size = 4, life = 1, speed = 30, smoke = true })
				Alive.chips(top, Vector3.zero, 10)
				Sound.voice(rig.id, "step", nil, 1.4)
			end
			if scale > 0 then
				-- Лезет с той стороны рывками: перехват, подтянулся, ещё перехват.
				local k = 1 - scale
				-- Лапы карабкаются накрест: одна пара упирается, другая тянется выше.
				local legs: { [string]: any } = {}
				for i, name in { "FL", "BR", "FR", "BL" } do
					local side = if string.sub(name, 2) == "L" then -1 else 1
					local a = (k * 2 + (if i > 2 then 0.5 else 0)) * 2 * math.pi
					local soft = math.min(1, k * 6, scale * 5)
					legs[`Leg{name}1`] = { 0, 0.3 * side * math.sin(a) * soft, 0.5 * side * math.max(0, math.cos(a)) * soft }
					legs[`Leg{name}2`] = { 0, 0, -0.35 * side * math.max(0, math.cos(a)) * soft }
				end
				rig.anim.extra = legs
				k -= 0.07 * math.sin(k * 4 * math.pi)
				d -= 17 * (1 - k)
				up -= 30 * (1 - k)
			end
		end
		Guard.up = math.max(0, up)
		if e.y > 0 then
			-- Тень густеет и собирается под ним: место удара видно раньше самого хранителя.
			shadow(Path.frame(over.land, Guard.x, 0.35), wide(rig) * (0.7 + 0.45 * u), 0.7 + 0.25 * u)
		end
		mood = "air"
		rig.anim.tau, rig.anim.up = if e.y > 0 then nil else out, up -- прыгает так же, как звери; сверху падает иначе
		if pit then
			if u < 0 then
				-- Толчками снизу: каждый сильнее прошлого.
				local k = 1 + u * Guard.fly / SWELL
				pit:swell((0.25 + 0.75 * k) * (0.88 + 0.12 * math.sin(k * 26)))
				Fx.shake(1.5 * k)
				up = e.y - 30 -- под ровной дорогой его ещё нет
			elseif not landed then
				landed = true
				pit:burst()
				Fx.shake(4)
				Sound.play("smash", 0.5)
				Sound.play("crash", 0.6, 0.8)
			end
			-- Длинное тело выходит столбом, мордой вверх, и только над дорогой ложится вперёд.
			breach = (if rig.size.Z > rig.size.X * 1.15 then 1.15 else 0.12) * (1 - math.clamp((u - 0.12) / 0.5, 0, 1)) ^ 1.5
		end
	else
		if enter - dt < Guard.fly then
			Guard.up = 0
			noShade()
			impact(Path.frame(d, Guard.x, 1), 4)
			Sound.play("smash", 0.6)
			Sound.voice(rig.id, "roar")
			rig.anim.hit = -9
			roar = 1.1
		end
		if Guard.prey then
			mood = if speed > (if mood == "run" then 5 else 9) then "run" else "idle" -- сцена везёт его к цели: идёт лапами, а не едет стоя
		elseif roar > 0 then
			mood = "roar"
		else
			-- Близко: машет лапой. Отстал: просто бежит. Между порогами зазор, чтобы не дёргался туда-обратно.
			still = if speed < 10 and up <= 0.5 then still + dt else 0
			mood = if still > 0 then (if Guard.rest and still > 1.1 then "idle" else "roar") elseif s.lead < 34 or (mood == "grab" and s.lead < 42) then "grab" else "run"
		end
	end
	if u >= 1 and not own then
		rig.anim.clasp = nil
	end
	mood = if own and own.mood then own.mood else mood
	rig.anim.crouch = 0
	rig.anim.side = Guard.side
	Guard.d = d
	-- Сбоку от саней корпус тоже немного повёрнут к ним: бежит на них, а не мимо.
	local face = if u < 1 then 0 else math.clamp(0.35 * math.atan2(s.x - Guard.x, Guard.lead + 8), -0.22, 0.22) * math.clamp((enter - Guard.fly) / 0.6, 0, 1)
	-- Вбок идёт, повернувшись туда, а не скользит боком.
	local at = Path.frame(d, Guard.x, up - 0.2) * CFrame.Angles(0, -math.atan(math.clamp(vx / math.max(speed, 60), -0.4, 0.4)) - face + Guard.turn * Guard.side, 0)
	if own and own.up then
		at = at.Rotation + (Path.frame(d, Guard.x, -0.2).Position + Vector3.yAxis * up) -- отвесно, а не по наклону дороги
		at = at:Lerp(CFrame.lookAlong(at.Position, Vector3.new(at.LookVector.X, 0, at.LookVector.Z)), own.flat)
	end
	if breach > 0 then
		at *= CFrame.new(0, rig.height * 0.5, 0) * CFrame.Angles(breach, 0, 0) * CFrame.new(0, -rig.height * 0.5, 0)
	end
	-- Смотрит на того, кого ловит: на каюра, а когда камера у пассажира, на пассажира. Пока чихает и стирает снежок, не до него.
	rig.anim.gaze = { at = Guard.prey or Path.frame(s.d + (if Guard.center then -5 else 0), s.x, s.y + 6).Position, k = (if u < 0 then 0 else 0.95) * (1 - 0.7 * (rig.anim.busy or 0)) }
	Animator.step(rig, dt, at, mood, speed)
	held = if own then own.up else nil
	if own and own.turn then -- кувырок поверх позы: сама она считается стоя
		local mid = at * CFrame.new(0, own.mid, 0)
		rig:place(mid * own.turn * mid:ToObjectSpace(rig.root :: CFrame))
	end
end

-- Камера не подходит к телу хранителя: рядом с ним уходит вбок. d и x камеры относительно саней и трассы.
function Guard.keepOff(d: number, x: number): number
	local rig = Guard.rig
	if not rig then
		return x
	end
	local past = math.abs(d + Guard.lead + 4) - rig.size.Z * 0.5
	local near = math.clamp((26 - past) / 16, 0, 1)
	local free = Guard.x - Guard.side * (Guard.half + 9)
	return if (x - free) * Guard.side > 0 then x + (free - x) * near else x
end

-- Пока его нет в кадре, переходит на другой бок саней.
function Guard.cross(side: number, x: number)
	Guard.side, sway, swayV, vx = side, side, 0, 0
	Guard.x = x + side * Guard.ASIDE
end

-- Бросок начался: запоминает, откуда прыгать. side: какой лапой прижмёт сани, она со стороны камеры.
function Guard.pounce(side: number)
	Guard.side = side
	from, fromX = Guard.lead + 4, Guard.x
	fix = Vector3.zero
	landed = false
	roar = 0
	noShade()
	release()
	Guard.halt = if Halt.has(Guard.rig) then Halt.new(Guard.rig, side) else nil
end

-- Бросок и поимка. t: время с начала, d: где сани, two: сзади сидит друг.
function Guard.catch(dt: number, t: number, s: Sim.State, d: number, party: any, two: boolean?)
	-- sled: где сани, deck: высота, на которую ляжет лапа, free: где кончается спина игрока.
	local sled: CFrame, deck: number, free: number = party.frame, party.sled.size.Y * 0.34, party.seat.Z + (if two then 3.4 else 1.6)
	local rig = Guard.rig
	if not rig then
		return
	end
	if pit then
		pit:step(dt)
	end
	if Guard.halt then
		if pit and s.d > hole + 70 then -- камера ушла вбок: воронка далеко позади, а деталей в ней сотня
			pit:destroy()
			pit = nil
		end
		Guard.x, vx, sway, swayV, mood = s.x, 0, 0, 0, "pin"
		Guard.at = Guard.halt:hold(dt, t, d, s.x, party)
		Guard.lead = d - (Path.near(Guard.at.Position))
		return
	end
	local anim = rig.anim
	local reach = rig.size.Z * 0.5 + 4
	local ready, strike = 0.3, Guard.STRIKE
	local u = math.clamp((t - ready) / (strike - ready), 0, 1)
	Guard.x = fromX + (s.x - fromX) * u * u * (3 - 2 * u) -- к саням его несёт прыжок, по земле вбок не едет
	vx, sway, swayV = 0, 0, 0
	-- Присел, и сани на эти 0,3 с уходят вперёд: прыгает на них сзади.
	local w = math.clamp(t / ready, 0, 1)
	local far = from + math.max(0, reach + 14 - from) * w * w
	local back = far + (reach - far) * u
	local up = 0.34 * rig.height * 4 * u * (1 - u)
	Guard.lead = back
	anim.side = Guard.side
	anim.gaze = nil -- морду ведёт сама поимка
	-- Рука тянется к саням ещё в прыжке, ложится на задок сразу за спиной игрока и сжимается.
	local hand = HAND[rig.id]
	local grasp = if hand then sled * CFrame.new(0, deck + hand.drop * rig.scale, free + hand.long * rig.scale) else CFrame.identity
	local function ease(w: number): number
		w = math.clamp(w, 0, 1)
		return w * w * (3 - 2 * w)
	end
	anim.clasp = if hand then { [Guard.side] = { at = grasp, k = ease((t - strike + 0.3) / 0.3), fist = ease((t - strike - 0.04) / 0.16) } } else nil
	anim.vault, anim.floor, anim.up = false, 0, up
	anim.tau = if u >= 1 then nil elseif t < ready then t / ready - 1 else u
	if t < ready then
		mood = "run"
	elseif u < 1 then
		mood = "air"
	else
		if not landed then
			landed = true
			impact(sled * CFrame.new(0, 0, 9), 6, 12) -- снега немного и позади: игрока и лапу должно быть видно
			anim.hit = -7
			anim.pin = nil
		end
		mood = "pin"
		-- Тело сдвигается так, чтобы лапа легла точно на задок саней.
		local paw = nil
		for _, leg in anim.b.legs do
			if (leg.front or #anim.b.legs == 2) and leg.side == Guard.side then
				paw = leg
			end
		end
		if hand then
			-- Корпус встаёт там, откуда рука дотягивается до задка саней вытянутой вперёд, а кисть своё место держит сама.
			local off = grasp.Position - (Path.frame(d - back, Guard.x, 0) * CFrame.new(Guard.side * hand.x * rig.scale, 0, -hand.z * rig.scale)).Position
			fix += (Vector3.new(off.X, 0, off.Z) - fix) * (1 - math.exp(-dt * 9))
			fix = if fix.Magnitude > 24 then fix.Unit * 24 else fix
		elseif paw then
			anim.pin = deck / paw.len
			-- Пальцы ложатся на задок сразу за спиной игрока, а не на него. У рук длина кисти в Ground не измерена.
			local toe = if paw.toe > 0 then paw.toe else rig.height * 0.22
			local off = (sled * CFrame.new(0, 0, free + toe)).Position - rig:node(paw.bones[3]).Position
			fix += Vector3.new(off.X, 0, off.Z) * (1 - math.exp(-dt * 9))
			fix = if fix.Magnitude > 24 then fix.Unit * 24 else fix
		end
	end
	anim.road, anim.sunk = Guard.x + fix.X, 0.2
	Guard.at = Path.frame(d - back, Guard.x, up - 0.2) + fix
	Animator.step(rig, dt, Guard.at, mood, if t < ready then s.v else 0)
end

return Guard
