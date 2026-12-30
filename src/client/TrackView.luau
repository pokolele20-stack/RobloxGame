--!strict
-- Строит трассу кусками вокруг игрока: полотно, бордюры, обочины, декор, препятствия, монеты, яйца.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")
local Shared = ReplicatedStorage:WaitForChild("Shared")
local Strike = require(Shared:WaitForChild("Strike"))
local Track = require(Shared:WaitForChild("Track"))
local Zones = require(Shared:WaitForChild("Zones"))
local Balance = require(Shared:WaitForChild("Balance"))
local Eggs = require(Shared:WaitForChild("Eggs"))
local Sim = require(Shared:WaitForChild("Sim"))
local Leap = require(Shared:WaitForChild("Leap"))
local Hills = require(Shared:WaitForChild("Hills"))
local Fork = require(Shared:WaitForChild("Fork"))
local Assets = require(Shared:WaitForChild("Assets"))
local Rig = require(script.Parent.Rig)
local Make = require(script.Parent.Make)
local Path = require(script.Parent.Path)
local Env = require(script.Parent.Env)
local Fx = require(script.Parent.Fx)
local Alive = require(script.Parent.Alive)
local Trap = require(script.Parent.Trap)
local Ui = require(script.Parent.Ui)
local Gate = require(script.Parent.Gate)

local TV = { tow = false, keep = false, off = nil :: { [number]: boolean }? } -- keep: смотрит пассажир, пройденные предметы гаснут только у его камеры
local SEG = 20
local AHEAD, BEHIND = 5, 1
local HALF = Balance.TRACK_HALF
local ROLL = Leap.HURDLE.roller.top / 2 -- радиус катящегося

-- node: луч над яйцом, base: чья model, loan: сгустки гейзера. Остальные детали вещи (верёвка, струя, тень) ставит и двигает Alive, они лежат в extra.
type View = { item: Track.Item, node: any, rig: Rig.Rig?, model: Model?, base: Rig.Rig?, loan: { Rig.Rig }?, kind: string, faded: number?, extra: Folder?, at: CFrame?, kicked: number?, rope: { BasePart }?, rigs: { any }? } -- rigs: большое препятствие, его ведёт Trap
type Prop = { model: Model, d: number, x: number, wall: boolean }
type Span = { model: Instance, d: number, ramp: View?, home: Instance? }
-- props: деревья, камни и вал у дороги, spans: ворота, арки и трамплины на ней, holes: каких плит нет
type Chunk = { folder: Folder, items: { View }, props: { Prop }, lent: { Lent }, gates: { number }, spans: { Span }, rigs: { Rig.Rig }, holes: { { from: number, to: number, i: number } }, index: number, job: thread?, now: View? } -- rigs: арки и ориентиры, now: предмет, который сейчас собирают
local chunks: { [number]: Chunk } = {}
local ground = Instance.new("Folder")
ground.Name, ground.Parent = "Ground", Rig.root
local views: { [number]: View } = {}
local sled: Trap.Sled = { d = 0, x = 0, y = 0, v = 0, front = 0, keep = false, tow = false }
local seedNow: number, introNow = 0, false
local stopNow: number?, shutNow: number? = nil, nil -- где заезд кончается и какой мир за закрытыми воротами
local freshNow: { [number]: boolean } = {}
local goneNow: { [number]: boolean } = {}
TV.fresh = nil :: number? -- построены ворота, которые скоро распахнутся: их ведёт GateFilm

-- Дорога, вал и декор не создаются заново: кусок, оставшийся за спиной, отдаёт свои детали следующему. Создание и удаление сотен деталей
-- раз в секунду останавливало кадр на телефоне. Проеханное лежит на месте, пока не понадобится: сзади его не видно.
type Lent = { key: string, model: Model?, parts: { BasePart }, rest: { CFrame }, size: { Vector3 }, color: { Color3 }, clear: { number } }
local spare: { [string]: { Lent } } = {}
-- Сколько украшений на кусок в 200 studs. Препятствия, монеты и яйца везде одни: по ним сервер повторяет заезд.
-- trees: деревья и камни с каждой стороны из 9 мест, bits: мелочь, blots: пятна земли, hem: пятна у границы мира, ridge: гряда вдали с каждой стороны из 3.
local FULL = { trees = 6, bits = 9, blots = 12, hem = 100, ridge = 3 }
local PHONE = { trees = 3, bits = 3, blots = 4, hem = 36, ridge = 2 }
TV.small = UserInputService.TouchEnabled and not UserInputService.KeyboardEnabled -- телефон: украшений втрое меньше, у дороги, вала и мелочи теней нет
local DEEP = Vector3.new(0, 4000, 0) -- туда уходит запас
local moveParts, moveFrames = Rig.moveParts, Rig.moveFrames
local function put(part: BasePart, at: CFrame) -- встанет вместе со всеми в конце кадра (Rig.flush): по одной детали двигать вдвое дороже
	local i = #moveParts + 1
	moveParts[i], moveFrames[i] = part, at
end

local function borrow(chunk: Chunk, key: string): Lent?
	local list = spare[key]
	local got = list and table.remove(list, 1)
	if got then
		table.insert(chunk.lent, got)
	end
	return got
end

-- Плита дороги или обочины.
local function slab(chunk: Chunk, key: string, size: Vector3, at: CFrame, color: Color3): (Part, boolean)
	local got = borrow(chunk, key)
	if got then
		local part = got.parts[1] :: Part
		if part.Color ~= color then
			part.Color = color
		end
		if part.Size ~= size then
			part.Size = size
		end
		put(part, at)
		return part, false
	end
	local part = Make.part(size, at, color, ground)
	part.CastShadow = not TV.small
	table.insert(chunk.lent, { key = key, parts = { part :: BasePart }, rest = {}, size = {}, color = {}, clear = {} })
	return part, true
end

local loft = Instance.new("Folder") -- новое собирается вне мира и входит в него уже на своём месте

-- Предмет декора. long: вал тянется вдоль дороги. shade: бросает ли тень. lite: качается одна часть из нескольких, остальных нет (вал на дорожке соперника).
local function decor(chunk: Chunk, id: string, height: number?, at: CFrame, long: number?, shade: boolean, lite: boolean?): Model
	local key = if lite then id .. "~" else id
	local got = borrow(chunk, key)
	local fresh = not got
	if not got then
		local model = Rig.static(id, nil, CFrame.identity, nil, loft)
		Alive.keep(model)
		if lite then
			for _, part in model:GetChildren() do
				if string.match(part.Name, "^Sway[2-9]") then
					part:Destroy()
				end
			end
		end
		local new: Lent = { key = key, model = model, parts = {}, rest = {}, size = {}, color = {}, clear = {} }
		for i, part in model:GetChildren() do
			if part:IsA("BasePart") then
				table.insert(new.parts, part)
				table.insert(new.rest, part.CFrame)
				table.insert(new.size, part.Size)
				table.insert(new.color, part.Color)
				table.insert(new.clear, part.Transparency)
			end
		end
		table.insert(chunk.lent, new)
		got = new
	end
	local lent = got :: Lent
	local model = lent.model :: Model
	local k = if height then height / Rig.tall(id) else 1
	local stretch = Vector3.new(k, k, k * (long or 1))
	for i, part in lent.parts do
		local size, rest = lent.size[i] * stretch, lent.rest[i]
		if part.Size ~= size then
			part.Size = size
		end
		if part.Color ~= lent.color[i] then
			part.Color = lent.color[i] -- огонь в окнах мигал, запоминается исходный
		end
		if part.CastShadow ~= shade then
			part.CastShadow = shade
		end
		local place = at * CFrame.new(rest.Position * stretch) * rest.Rotation
		if fresh then
			part.CFrame = place
			continue
		end
		if part.Transparency ~= lent.clear[i] then
			part.Transparency = lent.clear[i] -- его валил хранитель, и он растаял
		end
		part.LocalTransparencyModifier = 0
		put(part, place)
	end
	model.WorldPivot = at
	if fresh then
		model.Parent = ground
	end
	return model
end

local function studs(part: BasePart, tint: Color3)
	if Assets.studs == "" then
		return
	end
	local t = Instance.new("Texture")
	t.Texture = Assets.studs
	t.Face = Enum.NormalId.Top
	t.StudsPerTileU, t.StudsPerTileV = 8, 8
	t.Transparency = 0.72
	t.Color3 = tint
	t.Parent = part
end
local function tint(part: Part, new: boolean, color: Color3)
	if new then
		studs(part, color)
	else
		local t = part:FindFirstChildOfClass("Texture")
		if t and t.Color3 ~= color then
			t.Color3 = color
		end
	end
end
TV.studs = studs

-- Кусок строится понемногу: за кадр не больше BUDGET секунд. Целиком за один кадр он тормозил картинку, и сани дёргались.
-- Расставленное сразу и встаёт (Rig.flush), чтобы сдвиг тоже входил в отмеренное время.
local BUDGET = 0.001
local EARLY = 60 -- на столько studs раньше начинается самый дальний кусок: строится он дольше, а появиться должен там же
local deadline = math.huge
local function breathe()
	if #moveParts > 24 then
		Rig.flush()
	end
	if os.clock() > deadline then
		coroutine.yield()
	end
end

local function zoneOf(from: number): Zones.Zone
	return Zones.list[Zones.indexAt(math.max(0, from + 60))]
end
-- Цвет дороги в этом месте: у границы миров кусок красится целиком.
TV.FAR = HALF + 670 -- середина дальней земли от дороги
function TV.farAt(index: number): number
	return -3.15 + 0.05 * index
end
function TV.ground(d: number): Color3
	return zoneOf(math.floor(d / Track.CHUNK) * Track.CHUNK).ground
end
-- Плавный оттенок земли вдоль пути: соседние плиты почти одного цвета, стык между ними не виден. salt: свой узор у дороги и у каждой обочины.
function TV.tone(color: Color3, d: number, salt: number): Color3
	local n = math.noise(d / 170, salt * 7.3) * 0.11
	return if n < 0 then color:Lerp(Color3.new(0, 0, 0), -n) else color:Lerp(Color3.new(1, 1, 1), n)
end
local LEVEL = 0.4 -- полотно почти одного цвета, ему хватает меньшей ступеньки, чем бортику: ступенька видна чертой
-- Плита дороги с бордюрами, i: которая в куске. Плитки лежат внахлёст: каждая вторая чуть ниже, а бортик ещё и чуть дальше от дороги, иначе стык мерцает.
local function plate(chunk: Chunk, i: number)
	local from = chunk.index * Track.CHUNK
	local z, even = zoneOf(from), i % 2 == 0
	local dip = if even then 0 else -0.05
	local color = TV.tone(z.ground, from + (i + 0.5) * SEG, 0)
	local at = Path.frame(from + (i + 0.5) * SEG)
	local road, new = slab(chunk, "road", Vector3.new(HALF * 2 + 2, 5, SEG + 1.4), at * CFrame.new(0, -2.5 + dip * LEVEL, 0), color)
	tint(road, new, color)
	-- Штрихи полос: по ним видно скорость.
	for lane = -1, 1, 2 do
		slab(chunk, "dash", Vector3.new(0.9, 0.2, 9), at * CFrame.new(lane * HALF / 3, 0, 0), z.ground:Lerp(z.edge, 0.35)).CastShadow = false
	end
	for side = -1, 1, 2 do
		slab(chunk, "curb", Vector3.new(3.4, 4.4, SEG + 1.2), at * CFrame.new(side * (HALF + 2.2 - dip), -0.8 + dip, 0), if even then z.edge else Color3.new(1, 1, 1))
	end
end

-- На дугах и развилках плиты вдвое короче: на них видно поворот, а не ломаную. side: дорога развилки, wide: на сколько она отошла от прежней.
local function bent(chunk: Chunk, i: number, side: number, wide: number?, three: boolean?)
	local from = chunk.index * Track.CHUNK + i * SEG
	local z = zoneOf(chunk.index * Track.CHUNK)
	for half = 0, 1 do
		local mid = from + (half + 0.5) * SEG / 2
		local a, b = Path.frame(mid - SEG / 4, 0, 0, nil, side), Path.frame(mid + SEG / 4, 0, 0, nil, side)
		local long = math.ceil((b.Position - a.Position).Magnitude * 4) / 4
		local dip = (if half == 0 then 0 else -0.05) - (if side > 0 then 0.075 elseif three and side == 0 then 0.15 else 0) -- дороги ещё лежат внахлёст
		local free = if three then HALF else 0 -- посередине есть ещё одна дорога: между крайней и ней место появляется позже
		local color = TV.tone(z.ground, mid, 0)
		local at = Path.frame(mid, 0, 0, nil, side)
		local road, new = slab(chunk, "road", Vector3.new(HALF * 2 + 2, 5, long + 2.6), at * CFrame.new(0, -2.5 + dip * LEVEL, 0), color)
		tint(road, new, color)
		for lane = -1, 1, 2 do
			local inner = wide and (lane ~= side or three and side == 0)
			if half == 0 and (not wide or wide > HALF + 2 + free or not inner and wide > 12) then
				slab(chunk, "dash", Vector3.new(0.9, 0.2, 9), at * CFrame.new(lane * HALF / 3, 0, 0), z.ground:Lerp(z.edge, 0.35)).CastShadow = false
			end
			if not inner or (wide :: number) > HALF + 2.5 + free then
				slab(chunk, "curb", Vector3.new(3.4, 4.4, long + 2.4), at * CFrame.new(lane * (HALF + 2.2 - dip * 0.4), -0.8 + dip * 0.4, 0), if i % 2 == 0 then z.edge else Color3.new(1, 1, 1))
			end
		end
	end
end

-- Крутой поворот, i: которая плита куска. Плиты вдвое короче и по наружному краю длиннее, чем по середине: иначе снаружи между ними дыры.
-- Снаружи изгиба вместо обычного вала наклонная бровка, по ней видно, куда поворот: на ней стрелки.
local BERM, RISE = 13, 0.52
local function swerve(chunk: Chunk, i: number)
	local from = chunk.index * Track.CHUNK + i * SEG
	local z = zoneOf(chunk.index * Track.CHUNK)
	local function long(a: number, b: number, x: number): (CFrame, number)
		local p, q = Path.frame(a, x).Position, Path.frame(b, x).Position
		return CFrame.lookAt((p + q) / 2, q), (q - p).Magnitude
	end
	for half = 0, 1 do
		breathe()
		local a = from + half * SEG / 2
		local mid, b = a + SEG / 4, a + SEG / 2
		local at = Path.frame(mid)
		local _, l = long(a, b, -HALF - 1)
		local _, r = long(a, b, HALF + 1)
		local color = TV.tone(z.ground, mid, 0)
		local layer = 0.022 * ((i * 2 + half) % 4) -- внутри изгиба внахлёст лежат сразу несколько плит
		local road, new = slab(chunk, "road", Vector3.new(HALF * 2 + 2, 5, math.max(l, r) + 2), at * CFrame.new(0, -2.5 - layer, 0), color)
		tint(road, new, color)
		local steep = Path.steep(mid)
		for lane = -1, 1, 2 do
			if half == 0 then
				slab(chunk, "dash", Vector3.new(0.9, 0.2, 9), at * CFrame.new(lane * HALF / 3, 0, 0), z.ground:Lerp(z.edge, 0.35)).CastShadow = false
			end
			local curb, size = long(a, b, lane * (HALF + 2.2))
			slab(chunk, "curb", Vector3.new(3.4, 4.4, size + 0.5), curb * CFrame.new(0, -0.8 - layer, 0), if half == 0 then z.edge else Color3.new(1, 1, 1))
		end
		local out = if steep > 0 then -1 else 1
		local up = math.clamp(math.abs(steep) * 2.4, 0, 1)
		up *= up * (3 - 2 * up)
		if up > 0.02 then
			local foot, size = long(a, b, out * (HALF + 3.6))
			local _, far = long(a, b, out * (HALF + 3.6 + BERM))
			local bank = foot * CFrame.new(0, 0.5 * up - 0.4, 0) * CFrame.Angles(0, 0, out * RISE * up)
			slab(chunk, "berm", Vector3.new(BERM, 7, far + 1), bank * CFrame.new(out * BERM / 2, -3.5 - layer, 0), z.ground:Lerp(Color3.new(1, 1, 1), 0.35 - 0.1 * half))
			if up > 0.75 and half == 0 then
				for bar = -1, 1, 2 do
					slab(chunk, "arrow", Vector3.new(1.5, 0.5, 6.4), bank * CFrame.new(out * (BERM * 0.46 + bar * 1.9), 0.05, (size - far) * 0) * CFrame.Angles(0, bar * 0.75, 0), z.edge:Lerp(Color3.new(0, 0, 0), 0.12)).CastShadow = false
				end
			end
		end
	end
end

-- Пятна земли вразброс: на дороге и на обочине своего тона, а у границы миров цвета соседнего мира, чем ближе к ней, тем гуще.
local SHAPES = { "blot_a", "blot_b", "blot_c", "blot_d" }
local BLEND = 130 -- на столько studs до ворот и после них земля смешана
local function blots(chunk: Chunk, from: number, free: (number, number) -> boolean)
	local rand = Track.rng(chunk.index * 97 + 23) -- свой ряд чисел: остальной декор стоит где стоял
	local here = zoneOf(from)
	local hem, other = nil, nil :: Zones.Zone?
	for i, zone in Zones.list do
		if i > 1 and math.abs(from + Track.CHUNK / 2 - zone.start) < Track.CHUNK / 2 + BLEND then
			hem, other = zone.start, if from < zone.start then zone else Zones.list[i - 1]
		end
	end
	local many = if TV.small then PHONE else FULL
	for i = 1, if hem then many.hem else many.blots do
		breathe()
		local d, road = from + rand() * Track.CHUNK, i % 2 == 0
		local side = if rand() < 0.5 then -1 else 1
		local x = side * (if road then rand() * (HALF - 9) else HALF + 15 + rand() * 62)
		local shape, turn, k = SHAPES[1 + math.floor(rand() * #SHAPES)], rand(), 0.75 + rand() * 0.6
		local dark, mix = rand() < 0.6, rand()
		local close = if hem then math.max(0, 1 - math.abs(d - hem) / BLEND) else 0
		local base = if other and mix < close * 0.85 then other else here
		if i > many.blots and base == here or not free(d, x) then
			continue
		end
		local color = if road then base.ground else base.side
		if base == here then
			color = color:Lerp(if dark then Color3.new(0, 0, 0) else Color3.new(1, 1, 1), 0.05 + 0.045 * turn)
		end
		-- Дорога гнётся, поэтому вдоль неё пятно не длиннее плиты.
		local model = decor(chunk, shape, nil, Path.frame(d, x, if road then 0 else -2.4) * CFrame.Angles(0, (if turn < 0.5 then 0 else math.pi) + (turn % 0.5 - 0.25) * 1.2, 0), k, false)
		for _, part in model:GetChildren() do
			if part:IsA("MeshPart") then
				part.TextureID = ""
				part.Color = color
			end
		end
	end
end

-- Стоит ли предмет на месте великана: сколько места ему нужно, видно по его файлу в giants.
local function near(spot: Strike.Spot, d: number, x: number): boolean
	local zone, pace = spot.zone, Balance.paceAt(spot.d)
	local side = if zone == 8 and spot.dice[1] < 0.5 then -1 else 1
	x *= side
	if x < HALF - 1 or x > HALF + 135 then
		return false
	end
	local back, front = 45, 79
	if zone == 3 then
		front += 150 -- краб стоит там, откуда бежит волна
	elseif zone == 5 or zone == 6 then
		front += pace * 0.55 -- осьминог и бегемот стоят тем дальше, чем быстрее сани
	elseif zone == 7 then
		front += math.clamp(pace * 0.8, 62, 300)
	elseif zone == 8 then
		front += 40
	end
	if zone >= 4 and zone <= 6 and x < HALF + 60 then
		back = 110
	end
	return d > spot.d - back and d < spot.d + front
end

-- Неподвижный предмет из запаса Alive.
local function stand(id: string, height: number?, at: CFrame): Rig.Rig
	local rig = Alive.lend(id, height)
	rig:place(at)
	rig.model.WorldPivot = at
	return rig
end

-- Соседей урока и место под горячее яйцо Sim убрал заранее, того и не строим.
local function pieces(index: number): { Track.Item }
	local all = if index >= 0 then Track.chunk(seedNow, index, introNow, stopNow) else {}
	local out = {}
	for _, item in all do
		if not goneNow[item.id] then
			table.insert(out, item)
		end
	end
	return out
end
local function build(index: number, chunk: Chunk)
	local small = TV.small
	local many = if small then PHONE else FULL
	local folder = chunk.folder
	local from = index * Track.CHUNK
	local z = zoneOf(from)
	local rand = Track.rng(index * 131 + 7)
	local items = pieces(index)
	local gaps: { { number } } = {}
	for _, list in { items, pieces(index - 1) } do -- длинный обрыв и плиты над лавой заходят из прошлого куска
		for _, item in list do
			if (item.kind == "gap" or item.model == "slab") and not goneNow[item.id] then
				table.insert(gaps, { item.d, item.d + (item.move :: number) })
			end
		end
	end
	local fork = if introNow then nil else Track.forkOver(seedNow, from, from + Track.CHUNK)
	local function apart(d: number): number
		return if fork then Fork.apart(fork, d) else 0
	end
	local three = if fork and fork.three then true else nil
	-- Крутой поворот: дорога разворачивается, и всё, что ставится далеко вбок от неё, могло бы лечь на неё же с другого конца.
	local sharp = if introNow then nil else Track.turnOver(seedNow, from, from + Track.CHUNK)
	local around = if introNow then nil else Track.turnOver(seedNow, from - 420, from + Track.CHUNK + 420)
	local function within(d: number): boolean
		return sharp ~= nil and d > sharp.from and d < sharp.to
	end
	-- Место предмета: в повороте вдаль от дороги меряем строго вбок, а не поперёк неё. nil: там уже дорога.
	local function spot(d: number, x: number, y: number, plain: boolean?, side: number?, r: number?): CFrame?
		local at = Path.frame(d, x, y, plain, side)
		if around then
			if r and within(d) then
				at = CFrame.new(Path.frame(d, 0, y).Position + Vector3.new(x, 0, 0))
			end
			if Path.off(at.Position) < HALF + 16 + (r or 0) then
				return nil
			end
		end
		return at
	end
	local hill = Hills.over(from, from + Track.CHUNK) -- её дорогу и тело строит HillView
	-- На месте великана нет ни деревьев, ни камней, ни флагов.
	local giants = if introNow then {} else Track.giantsOf(seedNow)
	local function room(d: number, x: number): boolean
		if hill and d > hill.a - 10 and d < hill.foot + 14 and math.abs(x) < HALF + 32 then
			return false
		end
		for _, spot in giants do
			if near(spot, d, x) then
				return false
			end
		end
		for _, item in items do
			if Trap.beside(item, d, x) then
				return false
			end
		end
		return true
	end
	for i = 0, Track.CHUNK / SEG - 1 do
		breathe()
		local mid = from + (i + 0.5) * SEG
		local at = Path.frame(mid, 0, 0, true)
		local hole = nil
		for _, g in gaps do
			hole = if mid > g[1] and mid < g[2] then g else hole
		end
		local dip = if i % 2 == 0 then 0 else -0.05
		local split = fork and mid + SEG / 2 > fork.from and mid - SEG / 2 < fork.to
		if within(mid) then
			swerve(chunk, i)
			continue
		end
		local turn = split or not introNow and (Track.bendAt(seedNow, mid - SEG / 2) or Track.bendAt(seedNow, mid + SEG / 2))
		if split then
			for side = -1, 1, 2 do
				bent(chunk, i, side, apart(mid), three)
			end
			if three then
				bent(chunk, i, 0, apart(mid), true)
			end
		elseif turn and not hole then
			bent(chunk, i, 0)
		elseif hole then
			table.insert(chunk.holes, { from = hole[1], to = hole[2], i = i })
		elseif not (hill and mid > hill.a and mid < hill.foot) then
			plate(chunk, i)
		end
		if turn then -- земля вбок не повёрнута: повёрнутые плиты разошлись бы с внешней стороны веером. Край прячется под дорогой
			local mean = if split then Path.frame(mid, 0, 0, nil, 0) else at
			local flat = CFrame.lookAt(mean.Position, mean.Position + Vector3.new(0, at.LookVector.Y, at.LookVector.Z))
			for side = -1, 1 do
				local wide = apart(mid)
				if side ~= 0 or wide > HALF then
					slab(chunk, "land", Vector3.new(150, 6, SEG + 3), flat * CFrame.new(side * (HALF + 64 + wide), -5.4 + dip * LEVEL - (if side == 0 then 0.05 else 0), 0), TV.tone(z.side:Lerp(z.ground, 0.06), mid, side)).CastShadow = false
				end
			end
			continue
		end
		for side = -1, 1, 2 do
			slab(chunk, "land", Vector3.new(150, 6, SEG + 3), at * CFrame.new(side * (HALF + 78), -5.4 + dip * LEVEL, 0), TV.tone(z.side:Lerp(z.ground, 0.06), mid, side)).CastShadow = false
		end
	end
	if sharp then -- земля поворота: полосы поперёк мира, широкие настолько, чтобы лечь под всю дорогу
		local a, b = math.max(from, sharp.from), math.min(from + Track.CHUNK, sharp.to)
		if b > a then
			local _, y, z0 = Path.curve(a)
			local _, _, z1 = Path.curve(b)
			local left: number, right: number = sharp.way[1].x, sharp.way[1].x
			for _, p in sharp.way do
				left = if p.x < left then p.x else left
				right = if p.x > right then p.x else right
			end
			local n = math.ceil((z1 - z0) / SEG)
			local long = (z1 - z0) / n
			for i = 0, n - 1 do
				breathe()
				slab(chunk, "land", Vector3.new(right - left + 360, 6, long + 3), CFrame.new((left + right) / 2, y - 5.43 - 0.03 * (i % 2), Path.START_Z - z0 - (i + 0.5) * long), TV.tone(z.side:Lerp(z.ground, 0.06), a + (b - a) * (i + 0.5) / n, 1)).CastShadow = false
			end
		end
	end
	blots(chunk, from, function(d: number, x: number): boolean
		if around and (within(d) or math.abs(x) > HALF and not spot(d, x, 0)) then
			return false
		end
		if hill and d > hill.a - 14 and d < hill.foot + 14 then
			return false
		end
		for _, g in gaps do
			if d > g[1] - 34 and d < g[2] + 16 then
				return false
			end
		end
		return apart(d) == 0
	end)
	-- Дальше обочины земля до самого горизонта: одна плита на кусок с каждой стороны. Тонкая: на холмах куски стоят ступенькой, и торец толстой плиты темнел полосой. Нахлёст закрывает повороты, на границе миров новый мир лежит поверх прежнего: из него не видно чужой земли.
	-- Первая плита мира начинается ровно у ворот: иначе её край вылезал углом на землю прежнего.
	local ahead = if from > 0 and zoneOf(from - Track.CHUNK) ~= z then 130 else 0
	-- Лежит по хорде дороги и ниже неё на всём протяжении, вбок не повёрнута: положенная по касательной поднималась над дорогой и накрывала её краем.
	local _, _, mid = Path.curve(from + Track.CHUNK / 2 + ahead, true, 0)
	local reach = Track.CHUNK / 2 + 130
	local over: { { number } } = {} -- x, y и место вдоль -Z там, где над плитой идёт дорога
	for d = math.max(0, from + ahead - if around then 420 else 130), from + ahead + (if around then 620 else 330), 20 do
		local x, y, along = Path.curve(d, true, 0)
		if math.abs(along - mid) <= reach + 10 then
			table.insert(over, { x, y, along })
		end
	end
	local first, last = over[1], over[#over]
	local slope = (last[2] - first[2]) / math.max(1, last[3] - first[3])
	local low = math.huge
	for _, o in over do
		low = if o[2] - slope * (o[3] - mid) < low then o[2] - slope * (o[3] - mid) else low
	end
	for side = -1, 1, 2 do
		local edge = math.huge -- край прячется под ближнюю землю везде, где дорога ни проходит
		for _, o in over do
			edge = if side * o[1] < edge then side * o[1] else edge
		end
		local at = Vector3.new(side * (edge + TV.FAR), low + TV.farAt(Zones.indexAt(math.max(0, from + 60))), Path.START_Z - mid)
		local far = slab(chunk, "far", Vector3.new(1100, 0.5, Track.CHUNK + 260), CFrame.lookAt(at, at + Vector3.new(0, slope, -1)), z.side:Lerp(z.ground, 0.06))
		far.CastShadow = false
	end
	-- Вал вдоль дороги, у пропасти его нет. На телефоне на прямой секция вдвое длиннее.
	local laid = 0
	for i = 0, Track.CHUNK / SEG - 1 do
		if i < laid then
			continue
		end
		local two = small and i % 2 == 0 and not fork
		for k = 0, 3 do
			local d = from + (i + k * 0.5) * SEG
			two = two and not within(d) and not (not introNow and Track.bendAt(seedNow, d)) and not (hill and d > hill.a - SEG and d < hill.foot + SEG)
		end
		local wide = if two then SEG * 2 else SEG
		laid = i + wide / SEG
		local mid = from + i * SEG + wide / 2
		breathe()
		if hill and mid > hill.a and mid < hill.foot then
			continue
		end
		if within(mid) then
			for side = -1, 1, 2 do
				local steep = Path.steep(mid)
				local outer = steep * side < 0
				-- Снаружи вал стоит на бровке и делится надвое: дорога под ним длиннее. Внутри хватает одной секции.
				local n = if outer then 2 else 1
				for k = 1, n do
					local a, b = mid + SEG * ((k - 1) / n - 0.5), mid + SEG * (k / n - 0.5)
					local up = if outer then math.clamp(math.abs(Path.steep((a + b) / 2)) * 2.4, 0, 1) else 0
					local x = side * (HALF + 9.5 + 6.5 * up)
					local p, q = Path.frame(a, x, -2.4 + 5.6 * up).Position, Path.frame(b, x, -2.4 + 5.6 * up).Position
					local wall = decor(chunk, z.id .. (if rand() < 0.5 then "_side" else "_side2"), nil, CFrame.lookAt((p + q) / 2, q) * CFrame.Angles(0, if side < 0 then 0 else math.pi, 0), ((q - p).Magnitude + 0.6) / 20.6, not small)
					table.insert(chunk.props, { model = wall, d = (a + b) / 2, x = x, wall = true })
				end
			end
			continue
		end
		for side = -1, 1, 2 do
			-- Секция лежит от стыка до стыка и тянется под их расстояние: поставленная по одной середине, на поворотах она расходилась с соседней на целый stud.
			-- На развилке у каждой дороги два своих вала, внутренний появляется, когда между дорогами есть земля.
			if three and apart(mid) > HALF * 2 + 21 then
				local x = side * (HALF + 9.5)
				local a, b = Path.frame(mid - wide / 2, x, -2.4, nil, 0).Position, Path.frame(mid + wide / 2, x, -2.4, nil, 0).Position
				decor(chunk, z.id .. "_side", nil, CFrame.lookAt((a + b) / 2, b) * CFrame.Angles(0, if x < 0 then 0 else math.pi, 0), ((b - a).Magnitude + 0.6) / 20.6, not small)
			end
			for _, x in if apart(mid) > (if three then HALF * 2 + 21 else HALF + 15) then { side * (HALF + 9.5), -side * (HALF + 9.5) } else { side * (HALF + 9.5) } do
				local a, b = Path.frame(mid - wide / 2, x, -2.4, nil, side).Position, Path.frame(mid + wide / 2, x, -2.4, nil, side).Position
				local at = CFrame.lookAt((a + b) / 2, b)
				local long = ((b - a).Magnitude + 0.6) / 20.6
				-- Два вида вперемешку, торцы у них одинаковые: с одним вал повторялся, как обои.
				local wall = decor(chunk, z.id .. (if rand() < 0.5 then "_side" else "_side2"), nil, at * CFrame.Angles(0, if x < 0 then 0 else math.pi, 0), long, not small)
				table.insert(chunk.props, { model = wall, d = mid, x = x + side * apart(mid), wall = true })
			end
		end
	end
	-- Декор: у дороги крупное и мелочь, вдали то же самое вдвое больше.
	local KINDS = { "a", "b", "a", "c", "b" }
	for i = 1, 9 do
		breathe()
		for side = -1, 1, 2 do
			local far = i % 3 == 0
			local d = from + (i - rand()) * Track.CHUNK / 9
			local x = side * (HALF + (if far then 66 + rand() * 50 else 20 + rand() * 26) + apart(d))
			local id = z.id .. "_" .. KINDS[1 + math.floor(rand() * #KINDS)]
			local at = spot(d, x, -2.6, true, 0, if far then 20 else 0)
			local yaw = rand() * 6.28
			local tall = Rig.tall(id) * (if far then 1.9 else 1) * (0.8 + rand() * 0.45)
			if (i * many.trees + index * 4 + side) % 9 >= many.trees or not at or not room(d, x) then -- пустые места раскиданы ровно, слева и справа разные
				continue
			end
			table.insert(chunk.props, { model = decor(chunk, id, tall, at * CFrame.Angles(0, yaw, 0), nil, not (small and far)), d = d, x = x, wall = false })
		end
	end
	for i = 1, many.bits do
		breathe()
		local side = if i % 2 == 0 then 1 else -1
		local id = z.id .. (if rand() < 0.5 then "_bit1" else "_bit2")
		local tall, d, x = Rig.tall(id) * (0.8 + rand() * 0.7), from + rand() * Track.CHUNK, side * (HALF + 15 + rand() * 40)
		x += side * apart(d)
		local turn = rand() * 6.28
		local at = spot(d, x, -2.5, true, 0)
		if not at or not room(d, x) then
			continue
		end
		table.insert(chunk.props, { model = decor(chunk, id, tall, at * CFrame.Angles(0, turn, 0), nil, not small), d = d, x = x, wall = false })
	end
	for _, id in { z.id .. "_heap", z.id .. "_wall", "fork_post", "fork_way", "fork_coin", "fork_no" } do
		Rig.warm(id)
	end
	if fork and not three then
		-- Указатель на носу острова: доска над каждой дорогой. Крест: проезда нет, монета: трудно, но богато.
		local nose = fork.at + fork.split * 0.5
		while apart(nose) < HALF + 13 do
			nose += 4
		end
		if nose >= from and nose < from + Track.CHUNK then
			local foot = Path.frame(nose, 0, -2.6, true, 0)
			decor(chunk, "fork_post", nil, foot, nil, true)
			for side = -1, 1, 2 do
				local id = if side == fork.open then "fork_way" elseif fork.kind == "shut" then "fork_no" else "fork_coin"
				decor(chunk, id, nil, foot * CFrame.new(side * 0.9, if side < 0 then 12.9 else 13.5, 0) * CFrame.Angles(0, if side > 0 then math.pi + 0.16 else -0.16, 0), nil, true)
			end
		end
		-- Сам нос: камень закрывает место, где сходятся бровки.
		local tip = fork.at
		while apart(tip) < HALF + 5 do
			tip += 2
		end
		if tip >= from and tip < from + Track.CHUNK then
			decor(chunk, z.id .. "_c", 9, Path.frame(tip, 0, -2.6, true, 0), nil, true)
		end
		-- Закрытую дорогу завалило до верха сразу за поворотом.
		local shut = fork.at + fork.split * 0.95
		if fork.kind == "shut" and shut >= from and shut < from + Track.CHUNK then
			decor(chunk, z.id .. "_wall", nil, Path.frame(shut, 0, -0.4, nil, -fork.open), nil, true)
		end
	end
	-- Между дорогами развилки: полоска той же земли с деревьями, посередине самые высокие.
	if fork then
		if three then -- островов два, по обе стороны средней дороги
			for i = 0, 7 do
				local d, side = from + (i + rand()) * Track.CHUNK / 8, if i % 2 == 0 then 1 else -1
				local a, b = HALF + 17, apart(d) - HALF - 17
				if b > a then
					decor(chunk, z.id .. "_" .. KINDS[1 + math.floor(rand() * #KINDS)], nil, Path.frame(d, side * (a + (b - a) * rand()), -2.6, true, 0) * CFrame.Angles(0, rand() * 6.28, 0), nil, not small)
				end
			end
		end
		for i = 0, if three then -1 else 8 do
			breathe()
			local d = from + (i + rand()) * Track.CHUNK / 9
			local room = apart(d) - HALF - 21 -- полширины земли между валами
			if room > 0 and d > fork.at + fork.split * 0.72 and not (small and i % 2 == 1) then
				local id = z.id .. "_" .. KINDS[1 + math.floor(rand() * #KINDS)]
				local x = (rand() * 2 - 1) * room
				table.insert(chunk.props, { model = decor(chunk, id, Rig.tall(id) * (0.7 + rand() * 0.4), Path.frame(d, x, -2.6, true, 0) * CFrame.Angles(0, rand() * 6.28, 0), nil, not small), d = d, x = x, wall = false })
			end
		end
	end
	-- Дальняя гряда: те же предметы мира, но огромные, за ними не видно края земли.
	for i = 1, many.ridge do
		for side = -1, 1, 2 do
			breathe()
			local peak = z.id == "snow" and i < 3
			local id = if peak then (if rand() < 0.5 then "mount_a" else "mount_b") else z.id .. "_" .. KINDS[1 + math.floor(rand() * #KINDS)]
			local tall = Rig.tall(id) * (if peak then 1 + rand() * 0.6 else 3.4 + rand() * 2.2)
			local at = spot(from + (i - rand()) * Track.CHUNK / many.ridge, side * (HALF + 270 + rand() * 170), -3.6, true, 0, 90)
			if not at then
				continue
			end
			decor(chunk, id, tall, at * CFrame.Angles(0, rand() * 6.28, 0), nil, false)
		end
	end
	-- Ориентир на горизонте: по одному на 600 studs, то слева, то справа.
	if index % 3 == 1 then
		local side = if index % 2 == 0 then 1 else -1
		local x = side * (HALF + 190 + rand() * 60)
		-- Рядом с великаном и сразу за воротами пусто: ориентир спорил бы с мордой и сливался с ней.
		local alone = true
		for _, spot in giants do
			alone = alone and (math.abs(spot.d + 60 - from - 100) > 260 or side ~= (if spot.zone == 8 and spot.dice[1] < 0.5 then -1 else 1))
		end
		for _, zone in Zones.list do
			alone = alone and (from + 100 < zone.start - 60 or from + 100 > zone.start + 420)
		end
		if alone and not around then
			local big = stand(z.id .. "_big", nil, Path.frame(from + 100, x, -8, true, 0) * CFrame.Angles(0, side * -0.5, 0))
			table.insert(chunk.rigs, big)
			Alive.add(big.model, from + 100, x)
		end
	end
	-- Ворота на границе мира.
	for zi, zone in Zones.list do
		if zi > 1 and zone.start >= from and zone.start < from + Track.CHUNK then
			local shut = zi == shutNow or freshNow[zi]
			local host = Gate.put(zi, shut == true)
			table.insert(chunk.gates, zi)
			table.insert(chunk.spans, { model = host.rig.model, d = zone.start, home = host.rig.model.Parent })
			if freshNow[zi] then
				TV.fresh = zi
			end
		end
	end
	-- Флаги рекордов: чужие обычные, свой золотой.
	if not introNow then
		for _, player in Env.players() do
			local best = (player:GetAttribute("Best") :: number?) or 0
			if best > 200 and best >= from and best < from + Track.CHUNK then
				local mine = player == Env.player
				for side = -1, 1, 2 do
					if not room(best, side * (HALF + 1.5)) then
						continue
					end
					local at = Path.frame(best, side * (HALF + 1.5), 1, nil, side)
					Alive.add(Rig.static(if mine then "flag_gold" else "flag", nil, at, nil, folder), best, side * (HALF + 1.5))
					local anchor = Make.anchor(at * CFrame.new(0, 14, 0), folder)
					local g = Ui.new("BillboardGui", { Size = UDim2.fromScale(16, 3.4), MaxDistance = 260, LightInfluence = 0 }, anchor)
					local label = Ui.text(g, player.DisplayName, UDim2.new(), UDim2.fromScale(1, 1), 24, { over = true, color = if mine then Ui.C.yellow else nil, raw = true })
					label.TextScaled = true
				end
			end
		end
	end

	for _, item in items do
		breathe()
		Path.hold = item.side
		local at = Path.frame(item.d, item.x, item.y)
		local view: View = { item = item, node = nil, kind = item.kind }
		local function model(id: string, height: number?, place: CFrame)
			local rig = stand(id, height, place)
			view.base, view.model = rig, rig.model
		end
		chunk.now = view
		if Trap.has(item) then
			Alive.dress(view, z, folder)
			Trap.build(view, z, breathe)
		elseif item.kind == "coin" then
			view.rig = Alive.lend("coin", 3.4)
		elseif item.kind == "egg" then
			local egg = Eggs.eggs[Eggs.forZone(item.zone)]
			view.rig = Alive.lend(egg.id)
			local beam = Make.part(Vector3.new(90, 3.4, 3.4), at * CFrame.new(0, 42, 0) * CFrame.Angles(0, 0, math.pi / 2), Color3.fromHex(egg.spot), folder, Enum.Material.Neon, Enum.PartType.Cylinder)
			beam.Transparency = 0.72
			beam.CastShadow = false
			view.node = beam
			Make.emitter(beam, { color = Color3.fromHex(egg.shell), size = 1.6, life = 1.4, speed = 3, rate = 14 })
		elseif item.kind == "block" then
			local id = z.id .. "_" .. (item.model :: string)
			if item.model == "heap" then
				model(id, nil, at * CFrame.new(0, -0.3, 0) * CFrame.Angles(0, if item.id % 2 == 0 then 0 else 0.03, 0))
			else
				model(id, math.min(Leap.HURDLE.block.top, Rig.tall(id)), at * CFrame.new(0, -0.3, 0) * CFrame.Angles(0, (item.id % 5 - 2) * 0.22, 0))
			end
		elseif item.kind == "roller" then
			view.rig = Alive.lend(z.id .. "_r", ROLL * 2)
		elseif item.kind == "swing" then
			view.rig = Alive.lend(z.id .. "_s")
			local arch = stand(z.id .. "_arch", nil, Path.frame(item.d, 0, -2.6))
			table.insert(chunk.rigs, arch)
			Alive.add(arch.model, item.d, 0)
			table.insert(chunk.spans, { model = arch.model, d = item.d, home = Rig.root })
		elseif item.kind == "drop" then
			view.rig = Alive.lend(z.id .. "_s")
		elseif item.kind == "pulse" then
			model(z.id .. "_s", nil, at * CFrame.new(0, -0.3, 0))
		elseif item.kind == "mud" or item.kind == "bounce" then
			model(z.id .. "_s", nil, at * CFrame.new(0, 0.05, 0) * CFrame.Angles(0, item.id % 6, 0))
		elseif item.kind == "boost" then
			model("boost", nil, at)
		elseif item.kind == "ramp" then
			model("ramp", nil, at * CFrame.new(0, -0.2, -9))
			table.insert(chunk.spans, { model = view.model :: Model, d = item.d, ramp = view, home = Rig.root })
		elseif item.kind == "gap" then
			local len = item.move :: number
			if not introNow then -- в первой погоне видно до самого дна (IntroFall)
				local pool = Make.part(Vector3.new(HALF * 2 + 8, 1, len + 14), Path.frame(item.d + len / 2, 0, -16), z.edge:Lerp(Color3.new(1, 1, 1), 0.25), folder, Enum.Material.Neon)
				pool.CastShadow = false
			end
		end
		if not view.rigs then
			Alive.dress(view, z, folder)
		end
		Path.hold = nil
		chunk.now = nil
		table.insert(chunk.items, view)
		views[item.id] = view
	end
	for _, p in chunk.props do
		Alive.add(p.model, p.d, p.x)
	end
	while deadline < math.huge and not Alive.grit(z.id) do -- на старте не до неё: готова будет с первым же дальним куском
		breathe()
	end
end

local function begin(index: number)
	local chunk: Chunk = { folder = Instance.new("Folder"), items = {}, props = {}, lent = {}, gates = {}, spans = {}, rigs = {}, holes = {}, index = index }
	chunk.folder.Name = "Chunk" .. index
	chunk.folder.Parent = Rig.root
	chunk.job = coroutine.create(function()
		build(index, chunk)
	end)
	chunks[index] = chunk
end

-- Продолжает стройку до till. Без него достраивает сразу: кусок уже близко.
local function work(chunk: Chunk, till: number?)
	deadline = till or math.huge
	local ok, err = coroutine.resume(chunk.job :: thread)
	if not ok then
		warn(err)
	end
	if coroutine.status(chunk.job :: thread) == "dead" then
		chunk.job = nil
	end
end

local function drop(view: View)
	if view.rig then
		Alive.back(view.rig)
		view.rig = nil
	end
	if view.model then
		Alive.release(view.model)
		view.model = nil
	end
	for _, rig in view.loan or {} do
		Alive.back(rig)
	end
	view.loan = nil
	if view.rigs then
		Trap.drop(view)
	end
end

-- Предметы ушедшего куска убираются в запас по нескольку за кадр.
local gone: { View } = {}
local function clean(till: number)
	while #gone > 0 and os.clock() < till do
		drop(table.remove(gone) :: View)
		Rig.flush()
	end
end

local function remove(chunk: Chunk)
	for _, view in chunk.items do
		table.insert(gone, view)
		views[view.item.id] = nil
	end
	if chunk.now then
		drop(chunk.now)
	end
	for _, rig in chunk.rigs do
		Alive.back(rig)
	end
	chunk.folder:Destroy()
	for _, zi in chunk.gates do
		if TV.fresh == zi then
			TV.fresh = nil
		end
		Gate.drop(zi)
	end
	TV.give(chunk.lent)
	chunks[chunk.index] = nil
end

-- Одолженное ждёт следующего куска.
function TV.give(lent: { Lent })
	for _, lent in lent do
		if lent.model and Alive.busy[lent.model] then
			Alive.halt(lent.model)
		end
		local list = spare[lent.key]
		if not list then
			list = {}
			spare[lent.key] = list
		end
		table.insert(list, lent)
	end
end
TV.slab, TV.decor, TV.tint, TV.stand = slab, decor, tint, stand -- теми же деталями строится гонка вдвоём (DuelTrack)

local function bury() -- запас уходит под землю
	for _, list in spare do
		for _, lent in list do
			for _, part in lent.parts do
				if part.Position.Y > -DEEP.Y / 2 then
					put(part, part.CFrame - DEEP)
				end
			end
		end
	end
end
-- again: сразу строится новая дорога, прячется только то, что ей не пригодилось.
function TV.clear(again: boolean?)
	for _, chunk in table.clone(chunks) do
		remove(chunk)
	end
	clean(math.huge)
	Alive.clear()
	if not again then
		bury()
	end
end

-- d: откуда едем, stop и shut: где кончается заезд и какой мир ещё закрыт, fresh: какие ворота распахнутся перед игроком впервые, gone: чего на трассе уже нет (s.taken).
function TV.start(seed: number, intro: boolean, d: number?, stop: number?, shut: number?, fresh: { [number]: boolean }?, gone: { [number]: boolean }?)
	Path.load(if intro then nil else seed)
	freshNow, goneNow = fresh or {}, gone or {}
	local here = math.floor((d or 0) / Track.CHUNK)
	if chunks[here] and seed == seedNow and intro == introNow and stop == stopNow then
		return -- построено ещё во время фильма
	end
	TV.clear(true)
	seedNow, introNow, stopNow, shutNow = seed, intro, stop, shut
	for i = math.max(0, here - 1), here + 1 do
		begin(i)
		work(chunks[i])
	end
	bury()
end

local function place(view: View): CFrame?
	return if view.rig then view.rig:node("Body") elseif view.model then view.model:GetPivot() elseif view.rigs and view.rigs[1] then view.rigs[1].rig:node("Body") else nil
end

-- Предмет собран или убран: вид исчезает, возвращается место для эффекта. home: летит в сани, а не пропадает на месте.
function TV.take(id: number, home: boolean?): CFrame?
	local view = views[id]
	if not view then
		return nil
	end
	local at = place(view)
	if view.rigs or view.kind == "bounce" and view.model then
		view.kicked = 0
	elseif view.kind == "pulse" and not view.model or view.kind ~= "boost" and view.kind ~= "ramp" and view.kind ~= "mud" and view.kind ~= "pulse" then
		if home and view.rig then
			Alive.collect(view.rig, view.kind)
			view.rig = nil
		end
		drop(view)
		for _, extra: any in { view.node or false, view.extra or false } do
			if extra then
				extra:Destroy()
			end
		end
		view.node, view.extra = nil, nil
	end
	return at
end

-- Предмет разбит: летит собственными кусками. false: его уже нет.
function TV.smash(id: number, forward: Vector3, by: boolean?): boolean
	local view = views[id]
	local at = view and place(view)
	if not at then
		return false
	end
	if view.rigs then
		local hit = Trap.smash(view, forward, sled, by)
		if not hit then
			return false
		end
		at = hit
	elseif view.kind == "pulse" then
		Alive.chips(at, forward, 14) -- жерло остаётся, бьётся только край
	elseif view.item.model == "heap" then -- завал во всю дорогу: крошка летит по всей ширине
		for x = -2, 2 do
			Alive.chips(at * CFrame.new(x * 11, 2, 0), forward, 8)
		end
	elseif Alive.smash(view, forward) then
		view.rig, view.model = nil, nil -- куски теперь у Alive
	end
	Fx.puff(at)
	TV.take(id)
	return true
end

-- Хранитель бежит обочиной: ломает деревья и вал под собой. Отдаёт места сломанного, не чаще трёх за раз.
-- Без forward просто убирает: на сцене спасения они закрыли бы камеру.
-- thin: валит одно дерево на столько studs, остальное под ним исчезает: сплошная рубка вдвое удорожала кадр.
local felled = 0
function TV.sweep(from: number, to: number, x: number, half: number, forward: Vector3?, thin: number?): { CFrame }
	local out: { CFrame } = {}
	x += Path.shift((from + to) / 2)
	for _, chunk in chunks do
		for i = #chunk.props, 1, -1 do
			local p = chunk.props[i]
			if p.d > from and p.d < to and math.abs(p.x - x) < half + (if p.wall then 3 else 5) then
				local whole = not thin or not p.wall and math.abs(p.d - felled) > thin
				if whole and #out < 3 then
					table.insert(out, p.model.WorldPivot)
				end
				if forward and whole then
					felled = p.d
					Alive.fell(p.model, if p.x > x then 1 else -1, forward)
				else
					Alive.forget(p.model)
					Alive.release(p.model)
				end
				table.remove(chunk.props, i)
			end
		end
	end
	return out
end

-- Место под великана далеко впереди: декор исчезает без шума. Вал остаётся.
function TV.clearing(from: number, to: number, x: number, half: number)
	for _, chunk in chunks do
		for i = #chunk.props, 1, -1 do
			local p = chunk.props[i]
			if not p.wall and p.d > from and p.d < to and math.abs(p.x - x) < half then
				Alive.forget(p.model)
				Alive.release(p.model)
				table.remove(chunk.props, i)
			end
		end
	end
end

-- Светящиеся детали декора на этом отрезке: сцена гасит их и зажигает волной.
function TV.glows(from: number, to: number): { BasePart }
	local out = {}
	for _, chunk in chunks do
		for _, p in chunk.props do
			if p.d > from and p.d < to then
				for _, part in p.model:GetChildren() do
					if part:IsA("BasePart") and string.find(part.Name, "Glow") then
						table.insert(out, part)
					end
				end
			end
		end
	end
	return out
end

-- Ворота, арки и трамплины: на сцену спасения их нет. Бо выше перекладины, а столб или клин закрыл бы его от камеры.
function TV.span(from: number, to: number, shown: boolean)
	for _, chunk in chunks do
		for _, p in chunk.spans do
			if p.d > from and p.d < to then
				p.model.Parent = if shown then p.home or chunk.folder else nil
			end
		end
	end
end

-- Камера вышла за обочину: гриб или дерево между ней и санями тает заранее и не закрывает упряжку. d и x: где камера, sx: где сани поперёк трассы.
local veiled: { [Model]: number }, seen: { [Model]: boolean } = {}, {}
local function veil(model: Model, dim: number)
	for _, part in model:GetChildren() do
		if part:IsA("BasePart") then
			part.LocalTransparencyModifier = dim
		end
	end
	veiled[model] = if dim > 0 then dim else nil
end
function TV.veil(d: number, x: number, sx: number)
	table.clear(seen)
	local shift = Path.shift(d)
	if math.abs(x) > HALF - 4 then
		for _, chunk in chunks do
			if chunk.index * Track.CHUNK > d + 110 or (chunk.index + 1) * Track.CHUNK < d then
				continue
			end
			for _, p in chunk.props do
				local far = p.d - d
				if p.wall or (p.x - shift) * x < 0 or far < -12 or far > 105 or math.abs(p.x - shift - x - (sx - x) * math.clamp(far / 60, 0, 1)) > 22 then
					continue
				end
				local dim = math.floor(math.clamp((105 - far) / 35, 0, 1) * 9) / 10
				if dim > 0 then
					seen[p.model] = true
					if veiled[p.model] ~= dim then
						veil(p.model, dim)
					end
				end
			end
		end
	end
	for model in veiled do
		if not seen[model] then
			veil(model, 0)
		end
	end
end

-- Закрывает пропасти плитами, а трамплины перед ними убирает насовсем: на том же отрезке их больше нет и в Sim (S.ROOM.road).
function TV.fill(from: number, to: number)
	for _, chunk in chunks do
		for i = #chunk.holes, 1, -1 do
			local h = chunk.holes[i]
			if h.to > from and h.from - Sim.RAMP < to then
				plate(chunk, h.i)
				table.remove(chunk.holes, i)
			end
		end
		for _, view in chunk.items do
			if view.kind == "gap" and view.rigs and view.item.d > from and view.item.d - Sim.RAMP < to then
				Trap.drop(view) -- края обрыва и камни
			end
		end
		for i = #chunk.spans, 1, -1 do
			local p = chunk.spans[i]
			if p.ramp and p.d > from and p.d < to then
				drop(p.ramp)
				table.remove(chunk.spans, i)
			end
		end
	end
end

-- От топота хранителя впереди падает высокое дерево: те, что он ломает сам, уже за спиной камеры. Отдаёт место, если нашлось какое.
function TV.quake(d: number, side: number, forward: Vector3): CFrame?
	local best, home, index = 30, nil :: Chunk?, 0
	local apartNow = math.abs(Path.shift(d))
	for _, chunk in chunks do
		for i, p in chunk.props do
			local far = math.abs(p.d - d)
			if far < best and not p.wall and p.x * side > 0 and math.abs(p.x) < HALF + 48 + apartNow then
				local size = p.model:GetExtentsSize()
				if size.Y > 14 and size.Y > 0.96 * math.max(size.X, size.Z) then -- арки и валуны падать не умеют
					best, home, index = far, chunk, i
				end
			end
		end
	end
	if not home then
		return nil
	end
	local model = home.props[index].model
	table.remove(home.props, index)
	Alive.fell(model, side, forward, true)
	return model.WorldPivot
end

-- Убирает препятствия вокруг саней: на время сцены они закрывают хранителя. Сами сани их уже не видят: тот же отрезок расчистил Sim.
-- Монеты и яйца только не рисуются: проедет их и всё равно получит. coins: оставить их на виду. only: убрать лишь то, чего и в заезде больше нет.
function TV.open(from: number, to: number, coins: boolean?, only: { [number]: boolean }?)
	for _, chunk in chunks do
		for _, view in chunk.items do
			if view.item.d > from and view.item.d < to and view.kind ~= "ramp" and view.kind ~= "gap" and not (coins and (view.kind == "coin" or view.kind == "egg")) and (not only or only[view.item.id]) then
				if view.rigs or view.kind == "pulse" or view.kind == "bounce" or view.kind == "mud" or view.kind == "boost" then
					drop(view)
				end
				TV.take(view.item.id)
				if view.item.model == "slab" then
					TV.fill(view.item.d, view.item.d + (view.item.move :: number)) -- плит нет, под санями снова дорога
				end
			end
		end
	end
end

-- s: заезд, у него записано, когда проснулось каждое препятствие и где сани.
function TV.update(d: number, t: number, dt: number, s: Sim.State?, front: number?)
	sled.d, sled.x, sled.y, sled.v = d, if s then s.x else 0, if s then s.y else 0, if s then s.v else 0
	sled.front, sled.keep, sled.tow = front or 0, TV.keep == true, TV.tow
	Alive.road(d, dt)
	local here = math.floor(d / Track.CHUNK)
	local last = math.floor((d + EARLY) / Track.CHUNK) + AHEAD
	Rig.flush()
	local began = os.clock()
	for index, chunk in chunks do
		if index < here - BEHIND or index > last then
			remove(chunk)
			break
		end
	end
	for i = math.max(0, here), last do
		if not chunks[i] then
			begin(i)
		end
		if chunks[i].job then
			work(chunks[i], if i <= here + 1 then nil else began + BUDGET * (last + 1 - i)) -- чем сильнее отстала стройка, тем больше ей времени
			if i > here + 1 then
				break
			end
		end
	end
	clean(began + BUDGET)
	-- Декор пройденного мира больше не нужен: уходит по одному предмету за кадр.
	local near, coming = Zones.list[Zones.indexAt(math.max(0, d - 300))].id, Zones.list[Zones.indexAt(d + 1200)].id
	for key, list in spare do
		local lent = list[1]
		if lent and lent.model and not string.find(key, "mount") and string.sub(key, 1, #near) ~= near and string.sub(key, 1, #coming) ~= coming then
			(table.remove(list, 1) :: any).model:Destroy()
			break
		end
	end
	for _, chunk in chunks do
		if chunk.index * Track.CHUNK < d + 620 then
			for _, view in chunk.items do
				if view.rigs then
					view.item.cue = if s then s.cue[view.item.id] else nil
					Trap.item(view, t, dt, sled)
					continue
				end
				Path.hold = view.item.side
				Alive.item(view, d, t, dt)
				Path.hold = nil
				-- Проеханное за несколько кадров становится прозрачным и не закрывает сани от камеры.
				local past = Trap.past(view.item.d - d, TV.keep, TV.tow)
				if past ~= (view.faded or 0) then
					view.faded = past
					for _, part in view.rope or {} do -- верёвка проходит у самой камеры, гаснет вся
						part.LocalTransparencyModifier = past
					end
					local shown = if view.rig then view.rig.model else view.model
					if shown and view.kind ~= "ramp" then
						for _, part in shown:GetDescendants() do
							if part:IsA("BasePart") then
								part.LocalTransparencyModifier = 0.8 * past
							end
						end
					end
				end
			end
		end
	end
end

return TV
