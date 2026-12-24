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
local TrackView = require(script.Parent.TrackView)
local Alive = require(script.Parent.Alive)
local Path = require(script.Parent.Path)
local Make = require(script.Parent.Make)
local Leap = require(Shared:WaitForChild("Leap"))
local Fx = require(script.Parent.Fx)
local Sound = require(script.Parent.Sound)

local Guard = {
	rig = nil :: Rig.Rig?,
	side = 1, -- с какой стороны от саней бежит
	x = 0,
	lead = 0, -- отставание на экране: догоняет настоящее плавно
	span = 30, -- размер для камеры
	ASIDE = 30, -- на сколько сбоку от саней бежит, когда догоняет: по своей ширине с крыльями
	half = 20, -- половина этой ширины
	ENTER = 1.5, -- сколько длится выход
	calm = false, -- идёт урок: хранитель держится дальше и не закрывает дорогу
	rest = false, -- сцена у закрытых ворот: порычал и ждёт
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
local sway, swayV = 0, 0 -- на какой он стороне сейчас: от -1 до 1, между ними переходит дугой
local wish = 0 -- сколько секунд подряд сани держатся на его стороне

-- Выход: откуда прыгает относительно места приземления. back назад, y вверх (минус: из-под земли), arc высота дуги.
local ENTER: { [string]: { back: number, y: number, arc: number, lead: number? } } = {
	yeti_king = { back = 125, y = 0, arc = 66 }, -- перемахивает через ворота с рогами и садится перед ними
	storm_wolf = { back = 130, y = 0, arc = 40 },
	crystal_dimetrodon = { back = 6, y = -34, arc = 26 }, -- пробивает дорогу снизу
	dune_ammit = { back = 14, y = -36, arc = 34 },
	candy_kraken = { back = 0, y = -46, arc = 16 },
	inferno_dragon = { back = 130, y = 120, arc = -20, lead = 28 }, -- пикирует
	toxic_hydra = { back = 0, y = -48, arc = 14 },
	void_tarasque = { back = 4, y = 105, arc = 0 }, -- падает с неба, впереди него по дороге растёт тень
}

local GATE = { top = 58, half = 16 } -- ворота миров с запасом: высота и половина глубины
local START = { d = -62, top = 60, half = 15 } -- ворота лагеря
local ARCH = { top = 59, half = 12.5 } -- арка маятника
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
local pace = 0 -- с какой скоростью бежит на самом деле

-- На сколько сани отъедут от ворот мира, прежде чем хранитель прыгнет: приземляется он уже за воротами. Сани в это время едут в замедлении 0,45.
-- На сколько от своего места он вытянут вперёд: ближе к саням встать нельзя.
function Guard.reach(): number
	return if Guard.rig then Guard.rig.size.Z * 0.5 else 0
end

function Guard.wait(v: number, index: number): number
	-- Кто выходит из-под земли, пробивает дорогу позади саней: им нужно отъехать на две его длины.
	return math.max(if ENTER[Zones.list[index].guard].y < 0 then 98 else 0, LEAD + 4 + 88 - v * 0.45 * Guard.ENTER * 0.6)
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

function Guard.clear()
	noShade()
	if Guard.rig then
		Guard.rig:destroy()
		Guard.rig = nil
	end
end

-- Новый хранитель начинает выход. big: рост во время события йети. open: ворот на дороге нет (гонка вдвоём).
function Guard.spawn(index: number, big: number, lead: number?, open: boolean?)
	Guard.clear()
	local z = Zones.list[index]
	local rig = Rig.new(z.guard, Rig.heightFor(z.guard, z.guardSize * big), nil, if big > 1 then "gold" else "normal", z.guard)
	rig.anim.onStep = function(at: Vector3, heavy: number)
		if Guard.lead < 75 then
			local near = 1 - Guard.lead / 80
			Fx.shake(0.35 * near)
			Sound.play("step", 0.5, 1.6 * near) -- топот погони: чем ближе, тем громче
			Fx.burst(CFrame.new(at), 5, { color = Color3.new(1, 1, 1), size = 6, life = 0.6, speed = 18, smoke = true })
			if heavy > 3 then
				Fx.shake(1.6 * near)
			end
		end
	end
	Guard.rig = rig
	Guard.span = math.max(rig.height, rig.size.Z * 0.7, 20)
	Guard.half = (rig.full or rig.size).X * 0.57 -- на бегу хвост и крылья ходят шире, чем в покое
	Guard.ASIDE = math.max(30, Guard.half + 9)
	enter, landed, roar = 0, false, 0
	Guard.x, cleared = 0, 0
	vx, sway, swayV, wish = 0, 0, 0, 0
	fix = Vector3.zero
	hop = Leap.new()
	gate = if open then { d = math.huge, top = 0, half = 0 } elseif index == 1 then START else { d = z.start, top = GATE.top, half = GATE.half }
	lastD, pace = nil, 0
	if lead then
		Guard.lead = math.clamp(lead, 10, (ENTER[z.guard] or ENTER.storm_wolf).lead or LEAD)
	end
end

function Guard.roar(seconds: number)
	roar = seconds
end

-- Хранитель не обегает препятствия, а сносит их, и деревья у обочины тоже.
local function trample(s: Sim.State, a: number, b: number, forward: Vector3)
	for index = math.max(0, math.floor(a / Track.CHUNK)), math.floor(math.max(0, b) / Track.CHUNK) do
		for _, item in Sim.chunk(s, index) do
			if item.d > a and item.d <= b and (item.kind == "block" or item.kind == "drop") and math.abs(item.x - Guard.x) < math.min(Guard.half, 20) then
				if TrackView.smash(item.id, forward * s.v * 0.6) then
					Sound.play("smash", 0.7, 0.6)
				end
			end
		end
	end
	for i, at in TrackView.sweep(a, b, Guard.x, Guard.half * 0.7, forward * s.v) do
		Fx.smash(at * CFrame.new(0, 4, 0), forward * s.v * 0.5)
		if i == 1 then
			Sound.play("smash", 0.4, 0.8)
		end
	end
end

local function impact(at: CFrame, power: number, dust: number?)
	Fx.smash(at, Vector3.zero)
	Fx.burst(at, dust or 34, { color = Color3.new(1, 1, 1), size = 9, life = 0.9, speed = 46, smoke = true })
	Fx.shake(power)
end

-- Погоня. dt игровое время, start: сани ещё только трогаются.
-- hold: дальше этого места он не бежит. Это ворота следующего мира: свой он не покидает.
function Guard.chase(dt: number, s: Sim.State, start: boolean, hold: number?)
	local rig = Guard.rig
	if not rig then
		return
	end
	enter += dt
	roar -= dt
	local lead = if start then 24 else math.max(s.lead, 10)
	if Guard.calm then
		lead = math.max(lead, 85)
	end
	-- В первой погоне йети не ловит: морда и лапа у края кадра. Ближе он закрывал бы новичку дорогу, дальше его не видно.
	if s.intro then
		lead = math.max(lead, 28)
	end
	-- Пока идёт выход, хранитель держится на виду, потом занимает своё место.
	if enter < Guard.ENTER + 0.5 then
		lead = math.min(lead, (ENTER[rig.id] or ENTER.storm_wolf).lead or LEAD)
	end
	-- Отстаёт не быстрее, чем уезжают сани: назад по дороге он не скользит.
	Guard.lead = if start then lead else math.min(Guard.lead + (lead - Guard.lead) * (1 - math.exp(-dt * 4)), Guard.lead + s.v * dt)
	-- Сторону меняет только далеко за камерой и когда сани прижали его надолго, а не от каждого поворота.
	wish = if s.x * Guard.side > 8 and Guard.lead > 64 then wish + dt else 0
	if wish > 1.2 then
		Guard.side, wish = -Guard.side, 0
	end
	local pull = 2.4 -- переход между сторонами занимает около двух секунд
	swayV += ((if enter < Guard.ENTER then 0 else Guard.side) - sway) * pull * pull * dt - 2 * pull * swayV * dt
	sway += swayV * dt
	local aside = sway * (Guard.ASIDE + (if s.intro then 6 else 0)) * math.clamp((95 - Guard.lead) / 40, 0, 1)
	pull = 2.8 + 1.8 * math.clamp((45 - Guard.lead) / 20, 0, 1) -- вплотную следит за санями внимательнее, издали не повторяет каждый поворот
	vx += (s.x + aside - Guard.x) * pull * pull * dt - 2 * pull * vx * dt
	Guard.x += vx * dt
	local d = s.d - Guard.lead - 4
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
	if not start and not Guard.rest and quake < 0 and enter > Guard.ENTER and Guard.lead < 60 then
		-- Падает секунду, поэтому начинает далеко впереди: ложится, когда сани рядом. И с другого края: свой он закрывает собой.
		local at = TrackView.quake(s.d + 25 + s.v * 0.7, -Guard.side, Path.frame(s.d).LookVector)
		if at then
			quake = 1 + math.random() * 0.5
			Fx.burst(at * CFrame.new(0, 2, 0), 10, { color = Color3.new(1, 1, 1), size = 5, life = 0.7, speed = 16, smoke = true })
			Sound.play("smash", 0.5, 0.5)
		end
	end
	Alive.push(d + 14, Guard.x, 58, 1.7) -- деревья отшатываются от него

	-- Арки над дорогой он перепрыгивает.
	if enter > Guard.ENTER * 0.6 and not hop.to then
		local arches = {}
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
	Leap.pose(rig.anim, hop, up)
	-- Обочина ниже дороги: тело опускается, когда на ней уже половина лап, а высоту каждой лапы считает Beast.
	local sunk = 2.4 * math.clamp((math.abs(Guard.x) - Balance.TRACK_HALF - 2) / 6, 0, 1)
	rig.anim.road, rig.anim.sunk = Guard.x, sunk + 0.2
	up -= sunk
	-- Лапы идут с той скоростью, с какой он движется: пока стоит, на месте не бежит.
	local speed = if start then 0 else math.clamp(pace, 0, s.v * 1.5) * 1.1
	local u = enter / (Guard.ENTER * 0.6)
	if u < 1 then
		-- Выход: дуга от своего места до дороги, над воротами.
		local e = ENTER[rig.id] or ENTER.storm_wolf
		local power = if start then 2 else 1.6
		if enter - dt <= 0 then
			over.land = d + (if start then 0 else s.v * 0.45 * Guard.ENTER * 0.6)
			over.even = e.y <= 0 and not start -- на ходу летит ровно, как сани под ним
			clear(e, over.land, (gate :: any).half + rig.size.Z * 0.42, if over.even then 1 else power)
			-- Из-под земли встаёт за санями и гонится прыжком: под упряжкой и перед ней дорогу не пробивает.
			if over.even and e.y < 0 then
				over.back = math.max(e.back, over.land - (s.d - 18 - (rig.full or rig.size).Z * 0.5))
			end
			if e.y > 0 then
				local wide = math.max(rig.size.X, rig.size.Z)
				shade = Make.part(Vector3.new(0.12, wide, wide), CFrame.new(0, -400, 0), Color3.fromHex("0B0620"), Rig.root, nil, Enum.PartType.Cylinder);
				(shade :: BasePart).CastShadow = false
				Fx.shake(1.6)
			end
		end
		local way = if e.y > 0 then u * u else 1 - (1 - u) ^ power
		local along = if over.even then u else way
		-- Место приземления выбрано сразу и за санями не едет.
		d = over.land - over.back * (1 - along)
		Guard.lead = math.max(10, s.d - 4 - over.land)
		up = e.y * (1 - way) + over.arc * 4 * u * (1 - u)
		Guard.up = math.max(0, up)
		if shade then
			-- Тень густеет и собирается под ним: место удара видно раньше самого хранителя.
			local wide = math.max(rig.size.X, rig.size.Z) * (0.35 + 0.65 * u)
			shade.Size, shade.CFrame = Vector3.new(0.12, wide, wide), Path.frame(over.land, Guard.x, 0.3) * CFrame.Angles(0, 0, math.pi / 2)
			shade.Transparency = 0.9 - 0.5 * u
		end
		mood = "air"
		rig.anim.tau, rig.anim.up = if e.y > 0 then nil else u, up -- прыгает так же, как звери; сверху падает иначе
		if e.y < 0 and not landed and up > -14 then
			landed = true
			impact(Path.frame(d, Guard.x, 1), 2.4)
		end
	else
		if enter - dt < Guard.ENTER * 0.6 then
			Guard.up = 0
			noShade()
			impact(Path.frame(d, Guard.x, 1), 4)
			Sound.play("smash", 0.6)
			Sound.play("roar")
			rig.anim.hit = -9
			roar = 1.1
		end
		if roar > 0 then
			mood = "roar"
		else
			-- Близко: машет лапой. Отстал: просто бежит. Между порогами зазор, чтобы не дёргался туда-обратно.
			still = if speed < 10 and up <= 0.5 then still + dt else 0
			mood = if still > 0 then (if Guard.rest and still > 1.1 then "idle" else "roar") elseif s.lead < 34 or (mood == "grab" and s.lead < 42) then "grab" else "run"
		end
	end
	rig.anim.crouch = 0
	rig.anim.side = Guard.side
	Guard.d = d
	-- Вбок идёт, повернувшись туда, а не скользит боком.
	Animator.step(rig, dt, Path.frame(d, Guard.x, up - 0.2) * CFrame.Angles(0, -math.atan(math.clamp(vx / math.max(speed, 60), -0.4, 0.4)), 0), mood, speed)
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

-- Бросок начался: запоминает, откуда прыгать. side: какой лапой прижмёт сани, она со стороны камеры.
function Guard.pounce(side: number)
	Guard.side = side
	from, fromX = Guard.lead + 4, Guard.x
	fix = Vector3.zero
	landed = false
	roar = 0
end

-- Бросок и поимка. t: время с начала, sled: где сани, deck: высота, на которую ляжет лапа, free: где кончается спина игрока.
function Guard.catch(dt: number, t: number, s: Sim.State, d: number, sled: CFrame, deck: number, free: number)
	local rig = Guard.rig
	if not rig then
		return
	end
	local anim = rig.anim
	local reach = rig.size.Z * 0.5 + 4
	local ready, strike = 0.3, Guard.STRIKE
	local u = math.clamp((t - ready) / (strike - ready), 0, 1)
	Guard.x = fromX + (s.x - fromX) * u * u * (3 - 2 * u) -- к саням его несёт прыжок, по земле вбок не едет
	vx, sway, swayV = 0, 0, 0
	local back = from + (reach - from) * u
	local up = 0.34 * rig.height * 4 * u * (1 - u)
	Guard.lead = back
	anim.side = Guard.side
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
		if paw then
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
