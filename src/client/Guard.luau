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
	STRIKE = 0.95, -- через сколько после броска лапа падает на сани
	up = 0, -- высота прыжка на старте: камера поднимает взгляд следом
}
local mood: Animator.Mood = "run"
local roar = 0 -- сколько ещё рычать
local enter = math.huge -- время с начала выхода
local landed = false
local cleared = 0 -- докуда дорога уже расчищена
local quake = 0 -- через сколько от топота упадёт следующее дерево
local hop = Leap.new()
local fix = Vector3.zero -- сдвиг тела, при котором лапа лежит на санях
local from = 0

-- Выход: откуда прыгает относительно места приземления. back назад, y вверх (минус: из-под земли), arc высота дуги.
local ENTER: { [string]: { back: number, y: number, arc: number } } = {
	yeti_king = { back = 106, y = 0, arc = 66 }, -- перемахивает через ворота с рогами и садится уже перед ними
	storm_wolf = { back = 120, y = 0, arc = 40 },
	crystal_dimetrodon = { back = 6, y = -34, arc = 26 }, -- пробивает дорогу снизу
	dune_ammit = { back = 14, y = -36, arc = 34 },
	candy_kraken = { back = 0, y = -46, arc = 16 },
	inferno_dragon = { back = 130, y = 120, arc = -20 }, -- пикирует
	toxic_hydra = { back = 0, y = -48, arc = 14 },
	void_tarasque = { back = 4, y = 150, arc = 0 }, -- падает с неба
}

function Guard.clear()
	if Guard.rig then
		Guard.rig:destroy()
		Guard.rig = nil
	end
end

-- Новый хранитель начинает выход. big: рост во время события йети.
function Guard.spawn(index: number, big: number)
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
	fix = Vector3.zero
	hop = Leap.new()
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
function Guard.chase(dt: number, s: Sim.State, start: boolean)
	local rig = Guard.rig
	if not rig then
		return
	end
	enter += dt
	roar -= dt
	local lead = if start then 30 else math.max(s.lead, 10)
	if Guard.calm then
		lead = math.max(lead, 85)
	end
	-- В первой погоне йети не ловит: морда и лапа у края кадра. Ближе он закрывал бы новичку дорогу, дальше его не видно.
	if s.intro then
		lead = math.max(lead, 28)
	end
	-- Пока идёт выход, хранитель держится на виду, потом занимает своё место.
	if enter < Guard.ENTER + 0.5 then
		lead = math.min(lead, 50)
	end
	-- Отстаёт не быстрее, чем уезжают сани: назад по дороге он не скользит.
	Guard.lead = if start then lead else math.min(Guard.lead + (lead - Guard.lead) * (1 - math.exp(-dt * 4)), Guard.lead + s.v * dt)
	-- Сторону меняет только далеко за камерой, чтобы не пробежать перед ней.
	if math.abs(s.x) > 6 and Guard.lead > 64 then
		Guard.side = -math.sign(s.x)
	end
	local aside = if enter < Guard.ENTER then 0 else Guard.side * (Guard.ASIDE + (if s.intro then 6 else 0)) * math.clamp((95 - Guard.lead) / 40, 0, 1)
	Guard.x += (s.x + aside - Guard.x) * (1 - math.exp(-dt * (if math.abs(aside) > 1 then 5 else 3)))
	local d = s.d - Guard.lead - 4
	if not start and Guard.lead < 70 then
		trample(s, cleared, d + 8, Path.frame(d).LookVector)
	end
	cleared = math.max(cleared, d + 8)
	quake -= dt
	if not start and quake < 0 and enter > Guard.ENTER and Guard.lead < 60 then
		-- Падает секунду, поэтому начинает далеко впереди: ложится, когда сани рядом. И с другого края: свой он закрывает собой.
		local at = TrackView.quake(s.d + 25 + s.v * 0.7, -Guard.side, Path.frame(s.d).LookVector)
		if at then
			quake = 1 + math.random() * 0.5
			Fx.burst(at * CFrame.new(0, 2, 0), 10, { color = Color3.new(1, 1, 1), size = 5, life = 0.7, speed = 16, smoke = true })
			Sound.play("smash", 0.5, 0.5)
		end
	end
	Alive.push(d + 14, Guard.x, 58, 1.7) -- деревья отшатываются от него

	local up = Leap.at(hop, s, d, Guard.x)
	Leap.pose(rig.anim, hop, up)
	-- Обочина ниже дороги: тело опускается, когда на ней уже половина лап, а высоту каждой лапы считает Beast.
	local sunk = 2.4 * math.clamp((math.abs(Guard.x) - Balance.TRACK_HALF - 2) / 6, 0, 1)
	rig.anim.road, rig.anim.sunk = Guard.x, sunk + 0.2
	up -= sunk
	local speed = if start then 60 else s.v * 1.1
	local u = enter / (Guard.ENTER * 0.6)
	if u < 1 then
		-- Выход: дуга от своего места до дороги.
		local e = ENTER[rig.id] or ENTER.storm_wolf
		local way = if e.y > 0 then u * u else 1 - (1 - u) ^ (if start then 2.6 else 1.6) -- от ворот до саней мало места: йети проходит их на самом верху дуги
		d -= e.back * (1 - way)
		up = e.y * (1 - way) + e.arc * 4 * u * (1 - u)
		Guard.up = if start then up else 0
		-- Опускаясь, йети задевает спиной голову лося и сбивает с неё снег и щепки.
		if start and u >= 0.86 and (enter - dt) / (Guard.ENTER * 0.6) < 0.86 then
			for x = -8, 8, 8 do
				Fx.smash(Path.frame(-50, x, 42), Vector3.new(0, 0, -30))
			end
			Fx.burst(Path.frame(-52, 0, 46), 40, { color = Color3.new(1, 1, 1), size = 9, life = 0.7, speed = 34, smoke = true })
			Sound.play("smash", 0.9, 0.7)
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
			mood = if s.lead < 34 or (mood == "grab" and s.lead < 42) then "grab" else "run"
		end
	end
	rig.anim.crouch = 0
	rig.anim.side = Guard.side
	Animator.step(rig, dt, Path.frame(d, Guard.x, up - 0.2), mood, speed)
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
	from = Guard.lead + 4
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
	Guard.x += (s.x - Guard.x) * (1 - math.exp(-dt * 9))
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
	Animator.step(rig, dt, Path.frame(d - back, Guard.x, up - 0.2) + fix, mood, if t < ready then s.v else 0)
end

return Guard
