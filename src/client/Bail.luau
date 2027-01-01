--!strict
-- Каюр спрыгивает с саней на ходу: оглянулся, бросил поводья, перебрался на борт и ушёл одним из трёх способов (BailWays). Хранитель бьёт по пустому сиденью (BailFoe).
-- Дальше земля мира (BailSoil): скользит, нагребает вал и выныривает из него, а хранитель уже над ним.
-- Сани ведёт заезд (RunView). Здесь каюр, поза и место хранителя, след на снегу и камера. Зовёт Hop.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")
local Shared = ReplicatedStorage:WaitForChild("Shared")
local Zones = require(Shared:WaitForChild("Zones"))
local Hills = require(Shared:WaitForChild("Hills"))
local Rig = require(script.Parent.Rig)
local TrackView = require(script.Parent.TrackView)
local Guard = require(script.Parent.Guard)
local Path = require(script.Parent.Path)
local Fx = require(script.Parent.Fx)
local Make = require(script.Parent.Make)
local Sound = require(script.Parent.Sound)
local Film = require(script.Parent.PairFilm)
local Man = require(script.Parent.SnowMan)
local Ammo = require(script.Parent.Ammo)
local Ways = require(script.Parent.BailWays)
local Foe = require(script.Parent.BailFoe)
local Soil = require(script.Parent.BailSoil)
local Trace = require(script.Parent.Trace)
local Frost = require(script.Parent.Frost)
local Rope = require(script.Parent.SwapRope)
local Kit = require(script.Parent.DiveKit)

local Bail = {}
local V3, A = Vector3.new, CFrame.Angles
local sin, exp, pi, clamp, max = math.sin, math.exp, math.pi, math.clamp, math.max
local ease, gate, track = Kit.ease, Kit.gate, Film.track

local G = 110
local FLING = 0.2 -- отпустил поводья
local PUSH = 0.8 -- толчок: ноги распрямляются
local OFF = 0.9 -- оторвался
local AIR = 0.46
local TOUCH = OFF + AIR
local SLIDE = 0.72 -- столько его тормозит снег
local STOP = TOUCH + SLIDE
local POP = STOP + 0.12 -- вынырнул
local ROAR = POP + 0.3
local OVER = POP + 0.82
local MISS = OFF + 0.13 -- кулак бьёт по пустому сиденью
local LEAST = 2.15 -- раньше нажатием не кончить: сервер ждёт после ленты Runs.SCENES.catch

---------------------------------------------------------------------------
-- Каналы позы запаздывают порознь: голова раньше тела, руки и локти позже.
---------------------------------------------------------------------------
local LATE = { 0, 0.03, 0.01, 0.04, 0.03, 0.05, 0.07, 0.08, 0.03, 0.05, -0.01, -0.05, -0.06, 0, 0, 0 }
local SIDE = 15 -- с такой скоростью уходит вбок, если есть куда
local way: Ways.Way = Ways.list[1]
local board, edge = Ways.board(""), Vector3.zero -- борт саней и его середина
local function lagged(t: number, side: number): Film.Flat
	local out = {}
	for i, row in way.rows do
		out[i] = track(row, t - LATE[i])
	end
	if side < 0 then
		for i = 1, 9, 2 do
			out[i], out[i + 1] = out[i + 1], out[i]
		end
		out[13], out[14] = -out[13], -out[14]
	end
	return out
end

---------------------------------------------------------------------------
-- Тело: где у него самая низкая точка. Детали отстают на кадр, поэтому считается по шарнирам.
---------------------------------------------------------------------------
type Piece = { motor: Motor6D, up: number, own: CFrame, half: Vector3 }
local body: { Piece } = {}
local function measure(d: any)
	table.clear(body)
	local index: { [Instance]: number } = { [d.root] = 0 }
	local list: { Motor6D } = {}
	for _, o in d.model:GetDescendants() do
		if o:IsA("Motor6D") and o.Part0 and o.Part1 then
			table.insert(list, o)
		end
	end
	for _ = 1, #list do
		for _, o in list do
			local up, part = index[o.Part0 :: any], o.Part1 :: BasePart
			if up and not index[part] then
				table.insert(body, { motor = o, up = up, own = o.C1:Inverse(), half = part.Size / 2 })
				index[part] = #body
			end
		end
	end
end
-- Насколько самая низкая точка выше дороги road, если середина тела в root.
local function low(root: CFrame, road: CFrame): number
	local at: { CFrame } = {}
	local up = road.UpVector
	local least = if #body > 0 then math.huge else (root.Position - road.Position):Dot(up) - 3 -- тело ещё не догрузилось
	for i, b in body do
		local c = (if b.up == 0 then root else at[b.up]) * b.motor.C0 * b.own
		at[i] = c
		local h = b.half
		least = math.min(least, (c.Position - road.Position):Dot(up) - math.abs(c.RightVector:Dot(up)) * h.X - math.abs(c.UpVector:Dot(up)) * h.Y - math.abs(c.LookVector:Dot(up)) * h.Z)
	end
	return least
end

---------------------------------------------------------------------------
-- Сцена
---------------------------------------------------------------------------
type Lump = { part: BasePart, at: Vector3, size: Vector3, turn: number, mid: Vector3 }
local on: any = nil -- Hop.Options, пока сцена идёт
local t, real = 0, 0
local side = 1 -- в какую сторону уходит
local did: { [string]: boolean } = {}
local rig: Rig.Rig = nil :: any
local close = false -- хранитель успевает ударить
local from: Vector3, first: { number } = Vector3.zero, {} -- где сидел и как
local fly = { side = 0, d = 0, x = 0, y = 0, up = 0, v = 0 } -- откуда оторвался и с какой скоростью
local high = 0 -- высота середины тела
local root = CFrame.identity
local scene: any = nil -- опоры для Kit.limbs
local reins: any = nil
local things: { Instance } = {} -- нити карамели
local bank: { Lump }, cap: { Lump } = {}, {}
local spray, dust, wing = 0, 0, 1
local zone = 1
local soil: Soil.Soil = Soil.list[1]
local foe: Foe.Foe = Foe.of("")
local soles: { Vector3? } = {} -- где стояли стопы, пока сидел
local strings: { { part: BasePart, at: Vector3 } } = {} -- нити карамели
local was: { any }? = nil -- хранитель: { d, x } на начало торможения
local base = 0 -- x, от которого стоит камера
local nose = Vector3.zero
local aim = Vector3.zero -- куда смотрит камера, относительно места каюра
local tap: RBXScriptConnection? = nil
local tweak: any = nil
local skipped, finished = false, false
local stiff = false -- R6: колени и локти не гнутся

local function once(name: string, at: number): boolean
	if did[name] or t < at then
		return false
	end
	did[name] = true
	return true
end
-- Лепка мира (tools/sculpt/heap_kit.py): heap куча, cap шапка, bit и chip комья. at: где низ модели, k: во сколько раз больше.
local function piece(list: { Lump }, shape: string, at: Vector3, k: number, turn: number?)
	local part = Man.lump(k, CFrame.identity, `hp{zone}_{shape}`)
	table.insert(list, { part = part, at = at, size = part.Size, turn = turn or math.random() * 6, mid = part.Position * k })
	part.Position = V3(0, -50, 0)
end
local function snow(at: Vector3, count: number, size: number, speed: number, spread: number, dir: Vector3)
	Soil.spray(zone, at, count, size, speed, spread, dir)
end
local function chunks(at: Vector3, count: number, power: number, size: number, floor: number)
	Man.chunks(at, count, power, size, floor, nil, soil.pull, { `hp{zone}_bit`, `hp{zone}_chip` })
end

local function ground(at: Vector3): number -- расстояние по дороге
	return Path.near(at)
end
-- Где он по дороге через w секунд после касания: тормозит ровно, как снег.
local function slid(w: number): number
	w = clamp(w, 0, SLIDE)
	return w - w * w / (2 * SLIDE)
end
local function place(at: number): (number, number)
	local a = clamp(at - OFF, 0, AIR)
	local w = a + slid(at - TOUCH)
	return fly.d + fly.v * w, fly.x + fly.side * side * w
end
local function turned(at: number): CFrame
	return A(0, -track(way.yaw, at) * side, 0) * A(-track(way.pitch, at), 0, 0) * A(0, 0, -track(way.roll, at) * side)
end

local function act(dt: number)
	local o = on
	local party, s = o.party, o.s
	local sled: CFrame = party.frame
	local pose = lagged(t, side)
	if t < 0.14 then
		pose = Film.mix(first, pose, ease(t / 0.14))
	end
	if t < 0.42 then -- ноги ещё сидят, пока верх оборачивается
		local k = ease((t - 0.16) / 0.24)
		for i = 1, 4 do
			pose[i] = first[i] + (pose[i] - first[i]) * k
		end
	end
	local wind = if foe.cap == "blow" then ease((t - ROAR - foe.at) / 0.08) else 0 -- рёв треплет его, как флаг
	pose[5] += 0.16 * sin(t * 31) * wind
	pose[6] += 0.2 * sin(t * 27 + 1) * wind
	pose[9] += 0.12 * sin(t * 24) * wind
	pose[12] += 0.1 * sin(t * 35) * wind
	pose[13] += 0.12 * sin(t * 22) * wind
	local function out(v: Vector3): Vector3
		return sled * V3(v.X * side, v.Y, v.Z)
	end
	local sole = V3(0, if stiff then 0.24 else 0, 0) -- широкая прямая нога стоит ребром, а не подошвой
	if t < OFF then
		-- Скорость на отрыве та же, с какой он полетит: ноги разгоняют его, а не подбрасывают.
		local keys: { { any } } = { { 0, from }, { 0.12, from }, { 0.24, from + V3(0.1, 0.35, 0) } }
		for _, k in way.run or {} do
			table.insert(keys, { k[1], k[2] + board.pad })
		end
		for _, k in way.out do
			table.insert(keys, { k[1], k[2] + edge })
		end
		local at: Vector3 = track(keys, t)
		if t > PUSH then
			local u = t - PUSH
			at += V3(fly.side, fly.up, 0) * u * u / (2 * (OFF - PUSH))
		end
		if stiff then
			at += V3(0, 0.3 * gate(t, 0.05, 0.6, 0.1, 0.12), 0) -- нога не гнётся: несёт её над настилом
		end
		root = CFrame.new(out(at)) * sled.Rotation * turned(t)
		Film.put(o.who, pose, nil, root)
		scene.dt = dt
		for i, foot in { "L", "R" } do
			local to = soles[i]
			if to and t < (if (i == 1) == (side > 0) then way.near or 0.33 else 0.2) then
				Kit.hold(scene, foot .. "F", "deck", sled * to, { up = sled.UpVector, soft = 0.12, free = true })
			end
		end
		for _, h in way.holds do
			local foot = string.sub(h[1], 2) == "F"
			if t >= h[3] and t < h[4] then
				local limb = (if (string.sub(h[1], 1, 1) == "n") == (side > 0) then "L" else "R") .. (if foot then "F" else "H")
				Kit.hold(scene, limb, h[2], out((board :: any)[h[2]] + (if foot then sole else Vector3.zero)), { up = if foot then sled.UpVector else nil, soft = h[5], lift = h[6], free = t < (if way.run then 0.3 else 0.45) })
			end
		end
		root = Kit.limbs(scene, root)
		o.who.root.CFrame = root
		-- Сани чувствуют вес.
		party.weigh = side * (0.95 * ease((t - 0.36) / 0.22) + 0.45 * gate(t, 0.62, PUSH, 0.12, 0.05)) * (1 - ease((t - PUSH) / 0.08))
	else
		party.weigh = 0
		if once("off", OFF) then
			-- Летит оттуда, где сани отпустили его на самом деле: они накренились и просели.
			local d = ground(root.Position)
			local at, rest = Path.frame(d, 0):PointToObjectSpace(root.Position), OFF - t + dt
			fly.d, fly.x, fly.y = d + fly.v * rest, at.X + fly.side * side * rest, at.Y + fly.up * rest
			party.dipV -= 9
			party.tiltV -= 5 * side
		end
		local d, x = place(t)
		local road = Path.frame(d, x)
		local at = road * turned(t)
		Film.put(o.who, pose, nil, at)
		local under = -low(at, road)
		local a = t - OFF
		local free = fly.y + fly.up * a - G / 2 * a * a
		-- Как только тело достало до снега, его несёт снег, а не дуга.
		local hide = 1.5 * ease((t - 2.63) / 0.12) - 0.62 * ease((t - 2.85) / 0.1) -- нырнул в вал и выглянул
		local sink = hide + 0.12 + 0.3 * ease((t - STOP + 0.1) / 0.2) * (1 - 0.4 * ease((t - POP) / 0.1)) + (if way.deep then track(way.deep, t) else 0)
		if not did.touch and (free > under - 0.1 and t < TOUCH + 0.08) then
			high = free
		else
			if not did.touch then
				did.touch = true
			end
			high += (under - sink - high) * (1 - exp(-dt * 70))
		end
		root = road * CFrame.new(0, high, 0) * at.Rotation
		o.who.root.CFrame = root
		scene.dt = dt
		Kit.limbs(scene, root)
	end
end

---------------------------------------------------------------------------
-- Поводья, снег
---------------------------------------------------------------------------
local function rope(dt: number)
	if not reins then
		return
	elseif t > 1.35 then
		reins:cut()
		reins = nil
		return
	end
	local o = on
	local sled: CFrame = o.party.frame
	local l, r = Kit.ends(o.who, "LH"), Kit.ends(o.who, "RH")
	local hand = if l and r then l:Lerp(r, 0.5) else root.Position
	local throw = once("throw", FLING) or close and once("whip", MISS + 0.02)
	reins:step(dt, CFrame.new(sled.Position) * Path.frame(o.s.d).Rotation, {
		from = sled * V3(1.5 * side, 3.4, -4.3), hand = hand, hold = if t < FLING then 1 else 0, air = if t < FLING then 0 else 0.6,
		toss = if throw then V3(9 * side, 30, -10) else nil, goal = hand, lure = 0,
		floor = function(at: Vector3): number
			return if math.abs(at.X) < 2.1 and at.Z > -4 and at.Z < 4.6 then 2.4 else 0.2
		end,
	}, 0.28)
end
-- Карамель липнет: за спиной тянутся нити, рвутся и цепляются снова.
local function threads(road: CFrame)
	if not soil.threads then
		return
	end
	for i = #strings + 1, if t < STOP then 4 else 0 do
		local part = Make.part(V3(0.3, 0.3, 1), CFrame.new(0, -50, 0), soil.threads, Rig.root)
		part.CastShadow = false
		table.insert(things, part)
		strings[i] = { part = part, at = road * V3(i % 2 - 0.5, 0.2, 0.4 * i) }
	end
	for i, s in strings do
		local a, b = s.at, root * V3((i % 2 - 0.5) * 1.4, 0, 0.3)
		local long = (b - a).Magnitude
		if long > 5 + 1.6 * i then
			if t < STOP - 0.08 then
				s.at = road * V3(i % 2 - 0.5, 0.2, 0.6)
			else
				s.part.Transparency = 1
			end
			continue
		end
		local thin = clamp(0.9 / (0.6 + long * 0.35), 0.1, 0.8)
		s.part.Size = V3(thin, thin, max(long, 0.1))
		s.part.CFrame = CFrame.lookAt((a + b) / 2 - V3(0, 0.03 * long, 0), b)
	end
end
-- Шапка сидит на голове, пока хранитель не займётся ею: сдует, вдавит, откусит, закоптит или польёт кремом.
local CREAM: { { any } } = { { 0.1, 0.75, 1.9, 0.9, "FFF6EA" }, { 0.05, 1.3, 1.4, 0.8, "FFC4E0" }, { 0, 1.8, 0.9, 0.8, "FFF6EA" }, { 0, 2.3, 0.5, 0.5, "F0344F" } }
local function clean()
	for _, c in cap do
		Man.gone(c.part)
	end
	table.clear(cap)
end
local function hat(road: CFrame)
	local kind, late = foe.cap, t - ROAR - foe.at
	local _, _, head = Kit.joints(on.who, root)
	local top = head * V3(0, 0.9, 0)
	if once("roar", ROAR + foe.at) then
		local mouth = Kit.nose(rig).Position
		local dir = (root.Position + V3(0, 2, 0) - mouth).Unit
		if kind == "blow" then
			local leshy = rig.id == "forest_leshy"
			snow(mouth, 14, 1.7, 60, 14, dir)
			snow(root.Position + V3(0, 1, 0), if leshy then 34 else 18, 1.4, 44, 22, dir)
			Sound.voice(rig.id, "roar", nil, 1.1)
			Fx.shake(1.5)
		elseif kind == "soot" then
			for i = 1, 3 do
				Fx.burst(CFrame.new(mouth:Lerp(top, i / 3), top) * A(-pi / 2, 0, 0), 9, { color = Color3.fromHex("3A3336"), color2 = Color3.fromHex("77696C"), size = 1.6 + 0.5 * i, life = 0.7, speed = 14, spread = 40, smoke = true, gravity = -10 })
			end
			Fx.burst(CFrame.new(mouth), 7, { color = Color3.fromHex("FFD45A"), color2 = Color3.fromHex("FF6A1F"), size = 0.7, life = 0.5, speed = 16 })
			for _, c in cap do
				Ammo.paint(c.part, Color3.fromHex("2E282B"))
			end
			for _, part in on.who.model:GetDescendants() do
				if part:IsA("BasePart") and (part.Name == "Head" or string.find(part.Name, "Hand")) then
					part.Color = part.Color:Lerp(Color3.fromHex("2A2427"), 0.72)
				end
			end
			Sound.voice(rig.id, "effort", nil, 1.2)
		else
			clean()
			Soil.puff(zone, top, 1.1)
			chunks(top, 7, 16, 0.8, road.Position.Y)
			if kind == "cream" then
				for _, c in CREAM do
					local part = Man.lump(1, CFrame.identity)
					Ammo.paint(part, Color3.fromHex(c[5]))
					table.insert(cap, { part = part, at = V3(c[1], c[2], 0), size = V3(c[3], c[4], c[3]), turn = 0, mid = Vector3.zero })
				end
				Sound.play("splat", 0.8, 1)
			elseif kind == "bonk" then
				Fx.burst(CFrame.new(top + V3(0, 2, 0)), 14, { color = Color3.fromHex("FFE25A"), color2 = Color3.new(1, 1, 1), size = 1.5, life = 0.7, speed = 20 })
				Sound.play("bo_hit", 1.1, 1)
				Fx.shake(1.6)
			else
				Sound.play("snow_hit", if kind == "eat" then 1.3 else 0.7, 1)
				Fx.shake(1)
			end
		end
	end
	for i, c in cap do
		c.part.Size = c.size * (if kind == "cream" and late > 0 then V3(1, 1 - 0.35 * gate(t, ROAR + foe.at + 0.02, ROAR + foe.at + 0.16, 0.06, 0.1), 1) else Vector3.one)
		local at = head * CFrame.new(c.at) * A(0, c.turn, 0)
		if kind == "blow" and late > 0.04 then
			local u = late - 0.04
			at = CFrame.new(road.Rotation * V3((-16 - 4 * i) * side, 17 - 22 * u, -7) * u) * at * A(-9 * u, 0, 4 * u)
		end
		c.part.CFrame = at * CFrame.new(c.mid)
	end
end
local function trail(dt: number)
	local o = on
	local sled: CFrame = o.party.frame
	if t > 0.36 and t < OFF then
		-- Полоз под ним режет снег глубже.
		spray += dt
		while spray > 0.05 do
			spray -= 0.05
			snow(sled * V3(2 * side, 0.2, -1.5), 4, 1.5, 22, 22, Path.frame(o.s.d).Rotation * V3(1 * side, 0.55, -0.9))
		end
	end
	if not did.touch then
		return
	end
	local d, x = place(t)
	local road = Path.frame(d, x)
	local w = t - TOUCH
	local left = 1 - clamp(w / SLIDE, 0, 1) -- доля скорости
	if once("land", 0) then
		Frost.strip(o.who.model, road.LookVector * 10 + V3(0, 14, 0), road.LookVector * fly.v * 0.6)
		Soil.puff(zone, road.Position + V3(0, 0.6, 0), 2)
		chunks(road * V3(0, 0.8, -1.5), 13, 27, 1, road.Position.Y)
		Man.stick(o.who.model, road * V3(0, -2, -3), 5, `hp{zone}_chip`)
		Sound.play("bo_fall", 1.45, 0.8)
		Sound.play("snow_kick", 0.9, 1.2)
		Fx.shake(1.3)
	end
	if w < SLIDE + 0.05 then
		Trace.plow(road.Position, once("plow", 0))
	end
	Trace.bowl(road * V3(0, 0, -0.4), road.LookVector, 0.35 + 0.65 * ease(w / SLIDE))
	dust += dt
	while dust > 0.035 do
		dust -= 0.035
		if left > 0.05 then
			wing = -wing
			snow(road * V3(wing * 0.8, 0.4, -1.2), 4, 1 + 1.2 * left, 12 + 26 * left, 24, road.Rotation * V3(wing * 1.1, 0.8, -0.8))
		end
	end
	for i, at in { 1.63, 1.86 } do
		if once("thud" .. i, at) then
			chunks(road * V3(0, 0.6, -0.8), 5, 18, 0.8, road.Position.Y)
			Soil.puff(zone, road * V3(0, 0.6, 0), 1.2)
			Sound.play("snow_kick", 1.1 - 0.12 * i, 1)
			Fx.shake(0.8)
		end
	end
	-- Вал: растёт перед ним, потом накрывает.
	local grow = clamp(w / SLIDE, 0, 1)
	local over = ease((t - STOP + 0.16) / 0.16) -- снег перехлёстывает через него
	local open = ease((t - POP) / 0.09)
	for i, b in bank do
		if i > 1 and t > POP + 0.12 then -- комья дальше лежат
			break
		end
		local k = clamp(grow * 1.35 - 0.05 * i, 0, 1)
		local top = b.at.Y > 1.8 -- эти ложатся сверху и разлетаются
		if top then
			k = over * (1 - open)
		end
		if k == 0 and b.part.Size.X < 0.1 then
			continue
		end
		if i == 1 then -- сама куча: растёт перед ним и садится, когда её бьют
			local wide = 0.4 + 0.6 * k
			local tall = k * (1 + 0.1 * gate(t, STOP - 0.1, STOP + 0.02, 0.08, 0.14) - 0.14 * ease((t - ROAR - foe.at) / 0.08) * (if foe.cap == "press" then 1 else 0))
			b.part.Size = b.size * V3(wide, max(tall, 0.02), wide)
			b.part.CFrame = road * CFrame.new(0, 0, -1.5 * (1 - k)) * A(0, b.turn, 0) * CFrame.new(b.mid * V3(wide, tall, wide))
			continue
		end
		local at = V3(b.at.X, b.at.Y * (if top then 1 else k), b.at.Z * (0.55 + 0.45 * k))
		local push = if top then V3(0, 1.5 * (1 - over), -2 * (1 - over)) else Vector3.zero
		b.part.Size = b.size * max(0.02, k)
		b.part.CFrame = road * CFrame.new(at + push) * A(-3 * slid(w) * (1 + 0.2 * (i % 3)) * (if top then 0 else 1), b.turn, 0)
	end
	if once("in", STOP - 0.05) then
		snow(road * V3(0, 1, -1.5), 16, 2.6, 26, 60, V3(0, 1, 0))
		Sound.play("snow_hit", 0.8, 1)
		Fx.shake(1)
	end
	if once("pop", POP) then
		Soil.puff(zone, road * V3(0, 1.6, 0), 1.4)
		chunks(road * V3(0, 2.4, 0), 10, 27, 1.1, road.Position.Y)
		Sound.play("snow_out", 1, 1)
		Fx.shake(0.8)
		piece(cap, "cap", V3(0.03, 0.42, 0.05), 0.86)
	end
	threads(road)
	hat(road)
end

---------------------------------------------------------------------------
-- Хранитель
---------------------------------------------------------------------------
-- Сцена ведёт его сама: сравнялся с санями, ударил по пустому месту, затормозил над каюром.
local function guard(_: number, s: any, _: number): any
	if not on or rig ~= Guard.rig or Hills.tau(Guard.d) then
		return nil
	end
	local start = was :: any
	if t < MISS + 0.14 then
		start.t = t
		local k = if close then ease(t / (MISS - 0.12)) else 0
		local x = start.x + (s.x + foe.aside * side - start.x) * k
		return { d = s.d - (start.gap + (foe.gap - on.party.seat.Z - start.gap) * k), x = if close then x else Guard.x }
	end
	if not start.d then
		start.d, start.x2, start.v = Guard.d, Guard.x, s.v -- отсчёт от прошлого кадра: иначе он на кадр застывал
	end
	-- Встаёт за ним на расстоянии морды.
	local d, x = place(STOP)
	local T = ROAR - 0.06 - start.t
	local u = clamp((t - start.t) / T, 0, 1)
	local goal = max(start.d, d - (foe.back or foe.gap))
	local v = math.min(start.v * T, 3 * (goal - start.d))
	local u2, u3 = u * u, u * u * u
	return { d = start.d + (goal - start.d) * (3 * u2 - 2 * u3) + v * (u3 - 2 * u2 + u), x = start.x2 + (x + (foe.over or foe.aside) * side - start.x2) * ease(u), mood = if u > 0.93 then "idle" else nil }
end
-- Сиденье и голова каюра в осях дороги.
local function seat(): CFrame
	local party = on.party
	return CFrame.new(party.frame * V3(0, party.seat.Y + 0.4, party.seat.Z)) * Path.frame(on.s.d).Rotation
end
local function crown(): CFrame
	local d, x = place(STOP)
	return Path.frame(d, x, 3.6)
end
function Bail.pose(who: Rig.Rig, o: any)
	if not on or who ~= rig then
		return
	end
	local a = rig.anim :: any
	a.next = a.t + 0.6 -- сам ничего не затевает
	if close and t < ROAR - 0.5 then
		Foe.pose(rig, foe.hit, t - MISS, side, seat(), o)
		return
	end
	local r = t - ROAR
	Foe.pose(rig, foe.fin, r, side, crown(), o)
	if foe.shake then
		local blow = ease(r / 0.07)
		o.look += foe.shake * sin(t * 46) * blow
		o.tilt += foe.shake * 0.8 * sin(t * 39) * blow
	end
end
-- Замер: сколько ударной точке не хватило до цели.
function Bail.miss(): number
	if not on then
		return 0
	end
	return if t < ROAR - 0.5 then Foe.miss(rig, foe.hit, t - MISS, side, seat()) else Foe.miss(rig, foe.fin, t - ROAR, side, crown())
end

---------------------------------------------------------------------------
-- Камера
---------------------------------------------------------------------------
-- Относительно каюра по дороге и саней поперёк: x наружу, y над дорогой, z вперёд.
local EYE = { { 0, V3(10.5, 2.7, 9.5) }, { 0.45, V3(10, 2.1, 8.5) }, { 0.7, V3(10.2, 5, 10) }, { 0.95, V3(10.6, 8.6, 11) }, { 1.13, V3(11.2, 8.8, 11.2) }, { 1.42, V3(14.2, 6.6, 12) }, { 1.75, V3(15.5, 6, 12) }, { 2.05, V3(12.3, 5.9, 12) }, { 2.4, V3(11, 3.7, 11.6) }, { 3.02, V3(11, 2.9, 10) } }
local LENS = { { 0, 62 }, { 0.8, 60 }, { 1.0, 56 }, { 1.3, 58 }, { 2, 60 }, { 2.96, 57 } }
local function focus(): number
	return if t < OFF then on.s.d + 1.3 * ease(t / OFF) else place(t)
end
-- Взгляд идёт за ним с запаздыванием: сам он дёргается, камера нет.
local function watch(dt: number)
	local look = root.Position
	-- Хранитель в кадре вместе с ним, но не вместо него.
	local far = V3(nose.X, math.min(nose.Y, look.Y + 14), nose.Z)
	look = look:Lerp(far, (if close then 0.3 else 0.12) * (1 - ease((t - 0.5) / 0.4)) + (0.2 + 0.1 * (foe.tall or 0)) * ease((t - STOP + 0.1) / 0.4)) + V3(0, 0.6 + 4 * (foe.away or 0) * ease((t - STOP) / 0.4), 0)
	-- Главный миг: он и пустое сиденье в одном кадре.
	look = look:Lerp(on.party.frame * V3(0, 3.5, 0), 0.5 * gate(t, 0.6, MISS + 0.16, 0.25, 0.25))
	local want = Path.frame(focus(), base):PointToObjectSpace(look)
	aim = if t < 0.05 then want else aim:Lerp(want, 1 - exp(-dt * 13))
end
function Bail.view(): (CFrame, number)
	local d = focus()
	local e: Vector3 = track(EYE, t)
	e *= V3(1, 0.5, 1) * (foe.away or 0) * ease((t - STOP) / 0.4) + Vector3.one
	e += (if way.run then V3(1.5, 2.6, -5) * gate(t, 0.3, 0.85, 0.3, 0.3) else Vector3.zero) -- бег виден сбоку, не через голову саней
	local eye = Path.frame(d + e.Z, base + (e.X - (SIDE - fly.side) * 0.85 * ease((t - PUSH) / 0.9)) * side, e.Y).Position
	return CFrame.lookAt(eye, Path.frame(d, base) * aim), track(LENS, t) + 7 * (foe.tall or 0) * ease((t - STOP) / 0.4)
end

---------------------------------------------------------------------------
-- Начало, кадр и конец
---------------------------------------------------------------------------
-- Главный миг: лапа идёт по пустому месту, а он уже в воздухе.
function Bail.rate(): number
	return if on then 1 - (if close then 0.76 else 0.5) * gate(t, MISS - 0.07, MISS + 0.07, 0.04, 0.05) else 1
end
-- Время сцены без замедления, для замера.
function Bail.clock(): number
	return t
end
-- o: Hop.Options, off: в какую сторону уходит.
-- n: счёт прыжков каюра, у него и у друга один и тот же.
function Bail.play(o: any, off: number, n: number)
	Bail.clear()
	on, side, t, real = o, off, 0, 0
	skipped, finished = false, false
	table.clear(did)
	rig = Guard.rig :: Rig.Rig
	local s, party = o.s, o.party
	way, foe = Ways.list[n % #Ways.list + 1], Foe.of(rig.id)
	board = Ways.board(party.sled.id)
	edge = (board.front + board.rear) / 2
	local sat: CFrame = party.frame:ToObjectSpace(o.who.root.CFrame)
	from, first = V3(sat.X * side, sat.Y, sat.Z), o.pose
	root = o.who.root.CFrame
	measure(o.who)
	stiff = o.who.model:FindFirstChild("Torso") ~= nil
	Film.put(o.who, first, nil, root)
	for i, foot in { "LF", "RF" } do
		local at = Kit.ends(o.who, foot)
		soles[i] = if at then party.frame:PointToObjectSpace(at) else nil
	end
	scene = { pal = o.who, dt = 0, mark = { turns = 4 }, stiff = true, easy = true, did = {} }
	base = s.x
	fly.v = s.v
	local gap = s.d - Guard.d
	close = gap < 45 and Guard.x * side < s.x * side
	was = { gap = gap, x = Guard.x }
	nose = Kit.nose(rig).Position
	-- Где оторвётся и с какой высоты: последняя точка на санях плюс половина разгона.
	local last: Vector3 = way.out[#way.out][2] + edge
	fly.side = clamp((24.5 - s.x * side - last.X) / (AIR + SLIDE / 2 + (OFF - PUSH) / 2), 4, SIDE) -- лежать остаётся на дороге
	fly.d, fly.x = s.d + s.v * OFF - last.Z, s.x + (last.X + fly.side * (OFF - PUSH) / 2) * side
	Film.put(o.who, lagged(TOUCH, side), nil, turned(TOUCH))
	local down = -low(turned(TOUCH), CFrame.identity)
	-- last.Y + up * 0.05 + up * AIR - G/2 * AIR² = down
	fly.up = (down - last.Y + G / 2 * AIR * AIR) / (AIR + (OFF - PUSH) / 2)
	fly.y = last.Y + fly.up * (OFF - PUSH) / 2
	zone = Zones.indexAt(s.d)
	soil = Soil.list[zone]
	-- Вершина кучи всегда с дальней от камеры стороны. Дальше комья: одни катятся перед ним, другие (выше 1.8) накрывают.
	piece(bank, "heap", Vector3.zero, 1.28, if side > 0 then 0.1 else 2.3)
	for _, b: any in {
		{ "bit", 0.7, 0.35, -3.5, 1 }, { "chip", -1.5, 0.3, -3.2, 0.8 }, { "chip", 2.3, 0.3, -2.7, 1.1 }, { "bit", -2.7, 0.25, -1.9, 0.6 },
		{ "bit", 0.2, 2, -0.9, 2.7 }, { "chip", -0.8, 1.9, 0.4, 2.3 }, { "bit", 1, 1.9, 0.3, 1.9 },
	} do
		piece(bank, b[1], V3(b[2], b[3], b[4]), b[5])
	end
	reins = Rope.new(1)
	for _, part in reins.parts do
		part.Color = Color3.fromHex("A8263C") -- из той же кожи, что постромки
	end
	local d = place(STOP)
	TrackView.open(s.d - 60, s.d + 3.2 * s.v + 160)
	TrackView.fill(s.d - 60, s.d + 3.2 * s.v + 160)
	TrackView.sweep(s.d - 40, d + 40, side * 42, 20)
	Guard.act = guard
	if not rig.anim.tweak then -- в заезде без друга поправку к позе никто не вешает (PairView)
		tweak = function(q: any)
			Bail.pose(rig, q)
		end
		rig.anim.tweak = tweak
	end
	if o.watch then
		tap = UserInputService.InputBegan:Connect(function(input: InputObject)
			local kind = input.UserInputType
			if did.touch and (kind == Enum.UserInputType.Touch or kind == Enum.UserInputType.MouseButton1 or input.KeyCode == Enum.KeyCode.Space or input.KeyCode == Enum.KeyCode.ButtonA) then
				skipped = true
			end
		end)
	end
end

-- Каждый кадр, когда сани и хранитель уже на местах. Один раз отдаёт true: сцена кончилась.
function Bail.update(dt: number): boolean
	if not on then
		return false
	end
	real += dt
	dt *= Bail.rate()
	t += dt
	if once("look", 0.02) then
		Sound.play("near", 0.8, 0.8)
	end
	if once("fling", FLING) then
		Sound.play("snow_throw", 0.8, 0.9)
	end
	if once("jump", OFF - 0.04) then
		Sound.play("jump", 0.8)
		Sound.play("bo_fly", 1.3, 0.8)
	end
	if close and once("swish", MISS - 0.12) then
		Sound.play("bo_fly", 0.6, 1.1)
	end
	if close and once("miss", MISS) then
		-- Сани просели под кулаком, потом подпрыгнули; снег с настила веером, вожжи подбросило.
		local party = on.party
		local chair = seat().Position
		party.dipV -= 20
		party.noseV += 0.8
		chunks(chair, 18, 34, 1.5, Path.frame(on.s.d, on.s.x).Position.Y)
		snow(chair, 18, 2.6, 44, 70, V3(0, 1, 0))
		snow(party.frame * V3(0, 0.4, 0), 14, 2.4, 40, 88, V3(0, 1, 0))
		Sound.play(if rig.id == "candy_kraken" then "splat" else "crash", 0.8, 1)
		Fx.shake(2.4)
	end
	if close and once("spring", MISS + 0.05) then
		on.party.dipV += 20
		on.party:bump(side, 0.45)
	end
	if rig == Guard.rig then
		if t < ROAR - 0.5 then
			if close then
				Foe.limbs(rig, foe.hit, t - MISS, side, seat())
			end
		else
			Foe.limbs(rig, foe.fin, t - ROAR, side, crown())
		end
	end
	act(dt)
	rope(dt)
	trail(dt)
	if rig == Guard.rig then
		nose = nose:Lerp(Kit.nose(rig).Position, 1 - exp(-dt * (if t < STOP then 14 else 4)))
	end
	watch(dt)
	Guard.prey = root.Position + V3(0, 1, 0)
	if not finished and (t >= OVER or skipped and real >= LEAST) then
		finished = true
		return true
	end
	return false
end

function Bail.clear()
	if not on then
		return
	end
	on.party.weigh = 0
	on = nil
	Guard.act, Guard.prey = nil, nil
	if rig and rig.anim then
		rig.anim.clasp, rig.anim.extra = nil, nil
		if rig.anim.tweak == tweak then
			rig.anim.tweak = nil
		end
	end
	tweak = nil
	if tap then
		tap:Disconnect()
		tap = nil
	end
	if reins then
		reins:cut()
		reins = nil
	end
	for _, list in { bank, cap } do
		for _, b in list do
			Man.gone(b.part)
		end
		table.clear(list)
	end
	for _, part in things do
		Man.gone(part :: BasePart)
		part:Destroy()
	end
	table.clear(things)
	table.clear(strings)
end

return Bail
