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

local TV = { keep = false } -- keep: пройденные предметы не гаснут, на них смотрит пассажир
local SEG = 20
local AHEAD, BEHIND = 5, 1
local HALF = Balance.TRACK_HALF
local ROLL = Leap.HURDLE.roller.top / 2 -- радиус катящегося

-- node: луч над яйцом. Остальные детали вещи (верёвка, струя, тень) ставит и двигает Alive, они лежат в extra.
type View = { item: Track.Item, node: any, rig: Rig.Rig?, model: Model?, kind: string, faded: boolean?, extra: Folder?, at: CFrame?, kicked: number?, rope: { BasePart }?, rigs: { any }? } -- rigs: большое препятствие, его ведёт Trap
type Prop = { model: Model, d: number, x: number, wall: boolean }
type Span = { model: Instance, d: number, ramp: View?, home: Instance? }
-- props: деревья, камни и вал у дороги, spans: ворота, арки и трамплины на ней, holes: каких плит нет
type Chunk = { folder: Folder, items: { View }, props: { Prop }, lent: { Lent }, gates: { number }, spans: { Span }, holes: { { from: number, to: number, i: number } }, index: number, job: thread? }
local chunks: { [number]: Chunk } = {}
local ground = Instance.new("Folder")
ground.Name, ground.Parent = "Ground", Rig.root
local views: { [number]: View } = {}
local sled: Trap.Sled = { d = 0, x = 0, y = 0, v = 0, front = 0, keep = false }
local seedNow: number, introNow = 0, false
local stopNow: number?, shutNow: number? = nil, nil -- где заезд кончается и какой мир за закрытыми воротами
local freshNow: { [number]: boolean } = {}
TV.fresh = nil :: number? -- построены ворота, которые скоро распахнутся: их ведёт GateFilm

-- Дорога, вал и декор не создаются заново: кусок, оставшийся за спиной, отдаёт свои детали следующему. Создание и удаление сотен деталей
-- раз в секунду останавливало кадр на телефоне. Проеханное лежит на месте, пока не понадобится: сзади его не видно.
type Lent = { key: string, model: Model?, parts: { BasePart }, rest: { CFrame }, size: { Vector3 }, color: { Color3 } }
local spare: { [string]: { Lent } } = {}
local small = UserInputService.TouchEnabled and not UserInputService.KeyboardEnabled -- телефон: мелочь и вал без теней
local AWAY = CFrame.new(0, -4000, 0)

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
		part.CFrame = at
		return part, false
	end
	local part = Make.part(size, at, color, ground)
	table.insert(chunk.lent, { key = key, parts = { part :: BasePart }, rest = {}, size = {}, color = {} })
	return part, true
end

-- Предмет декора. long: вал тянется вдоль дороги. shade: бросает ли тень. lite: качается одна часть из нескольких, остальных нет (вал на дорожке соперника).
local function decor(chunk: Chunk, id: string, height: number?, at: CFrame, long: number?, shade: boolean, lite: boolean?): Model
	local key = if lite then id .. "~" else id
	local got = borrow(chunk, key)
	if not got then
		local model = Rig.static(id, nil, CFrame.identity, nil, ground)
		if lite then
			for _, part in model:GetChildren() do
				if string.match(part.Name, "^Sway[2-9]") then
					part:Destroy()
				end
			end
		end
		local new: Lent = { key = key, model = model, parts = {}, rest = {}, size = {}, color = {} }
		for i, part in model:GetChildren() do
			if part:IsA("BasePart") then
				table.insert(new.parts, part)
				table.insert(new.rest, part.CFrame)
				table.insert(new.size, part.Size)
				table.insert(new.color, part.Color)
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
		part.CFrame = at * CFrame.new(rest.Position * stretch) * rest.Rotation
		local light = part:FindFirstChildOfClass("PointLight")
		if light then
			light:Destroy()
		end
	end
	model.WorldPivot = at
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
local BUDGET = 0.002
local deadline = math.huge
local function breathe()
	if os.clock() > deadline then
		coroutine.yield()
	end
end

local function zoneOf(from: number): Zones.Zone
	return Zones.list[Zones.indexAt(math.max(0, from + 60))]
end
-- Цвет дороги в этом месте: у границы миров кусок красится целиком.
function TV.ground(d: number): Color3
	return zoneOf(math.floor(d / Track.CHUNK) * Track.CHUNK).ground
end
-- Плита дороги с бордюрами, i: которая в куске. Плитки лежат внахлёст: каждая вторая чуть ниже, а бортик ещё и чуть дальше от дороги, иначе стык мерцает.
local function plate(chunk: Chunk, i: number)
	local from = chunk.index * Track.CHUNK
	local z, even = zoneOf(from), i % 2 == 0
	local dip = if even then 0 else -0.05
	local color = if even then z.ground else z.ground:Lerp(Color3.new(0, 0, 0), 0.055)
	local at = Path.frame(from + (i + 0.5) * SEG)
	local road, new = slab(chunk, "road", Vector3.new(HALF * 2 + 2, 5, SEG + 1.4), at * CFrame.new(0, -2.5 + dip, 0), color)
	tint(road, new, color)
	-- Штрихи полос: по ним видно скорость.
	for lane = -1, 1, 2 do
		slab(chunk, "dash", Vector3.new(0.9, 0.2, 9), at * CFrame.new(lane * HALF / 3, 0, 0), z.ground:Lerp(z.edge, 0.35)).CastShadow = false
	end
	for side = -1, 1, 2 do
		slab(chunk, "curb", Vector3.new(3.4, 4.4, SEG + 1.2), at * CFrame.new(side * (HALF + 2.2 - dip), -0.8 + dip, 0), if even then z.edge else Color3.new(1, 1, 1))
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

local function build(index: number, chunk: Chunk)
	local folder = chunk.folder
	local from = index * Track.CHUNK
	local z = zoneOf(from)
	local rand = Track.rng(index * 131 + 7)
	local items = if index >= 0 then Track.chunk(seedNow, index, introNow, stopNow) else {}
	local gaps = {}
	for _, list in { items, if index > 0 then Track.chunk(seedNow, index - 1, introNow, stopNow) else {} } do -- длинный обрыв и плиты над лавой заходят из прошлого куска
		for _, item in list do
			if item.kind == "gap" or item.model == "slab" then
				table.insert(gaps, { item.d, item.d + (item.move :: number) })
			end
		end
	end
	-- На месте великана нет ни деревьев, ни камней, ни флагов.
	local giants = if introNow then {} else Track.giantsOf(seedNow)
	local function room(d: number, x: number): boolean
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
		local at = Path.frame(mid)
		local hole = nil
		for _, g in gaps do
			hole = if mid > g[1] and mid < g[2] then g else hole
		end
		local even = i % 2 == 0
		local dip = if even then 0 else -0.05
		if hole then
			table.insert(chunk.holes, { from = hole[1], to = hole[2], i = i })
		else
			plate(chunk, i)
		end
		for side = -1, 1, 2 do
			slab(chunk, "land", Vector3.new(150, 6, SEG + 3), at * CFrame.new(side * (HALF + 78), -5.4 + dip, 0), if even then z.side else z.side:Lerp(z.ground, 0.12)).CastShadow = false
		end
	end
	-- Дальше обочины земля до самого горизонта: одна плита на кусок с каждой стороны. Нахлёст закрывает повороты, на границе миров плиты на разной высоте.
	for side = -1, 1, 2 do
		local far = slab(chunk, "far", Vector3.new(1100, 4, Track.CHUNK + 260), Path.frame(from + Track.CHUNK / 2, side * (HALF + 670), -4.55 - Zones.indexAt(math.max(0, from + 60)) % 2 * 0.1), z.side:Lerp(z.ground, 0.06))
		far.CastShadow = false
	end
	-- Вал вдоль дороги, у пропасти его нет.
	for i = 0, Track.CHUNK / SEG - 1 do
		local mid = from + (i + 0.5) * SEG
		breathe()
		for side = -1, 1, 2 do
			-- Секция лежит от стыка до стыка и тянется под их расстояние: поставленная по одной середине, на поворотах она расходилась с соседней на целый stud.
			local x = side * (HALF + 9.5)
			local a, b = Path.frame(mid - SEG / 2, x, -2.4).Position, Path.frame(mid + SEG / 2, x, -2.4).Position
			local at = CFrame.lookAt((a + b) / 2, b)
			local long = ((b - a).Magnitude + 0.6) / 20.6
			-- Два вида вперемешку, торцы у них одинаковые: с одним вал повторялся, как обои.
			local wall = decor(chunk, z.id .. (if rand() < 0.5 then "_side" else "_side2"), nil, at * CFrame.Angles(0, if side < 0 then 0 else math.pi, 0), long, not small)
			table.insert(chunk.props, { model = wall, d = mid, x = x, wall = true })
		end
	end
	-- Декор: у дороги крупное и мелочь, вдали то же самое вдвое больше.
	local KINDS = { "a", "b", "a", "c", "b" }
	for i = 1, 9 do
		breathe()
		for side = -1, 1, 2 do
			local far = i % 3 == 0
			local d = from + (i - rand()) * Track.CHUNK / 9
			local x = side * (HALF + (if far then 66 + rand() * 50 else 20 + rand() * 26))
			local id = z.id .. "_" .. KINDS[1 + math.floor(rand() * #KINDS)]
			local at = Path.frame(d, x, -2.6) * CFrame.Angles(0, rand() * 6.28, 0)
			local tall = Rig.tall(id) * (if far then 1.9 else 1) * (0.8 + rand() * 0.45)
			if not room(d, x) then
				continue
			end
			table.insert(chunk.props, { model = decor(chunk, id, tall, at, nil, not (small and far)), d = d, x = x, wall = false })
		end
	end
	for i = 1, 14 do
		breathe()
		local side = if i % 2 == 0 then 1 else -1
		local id = z.id .. (if rand() < 0.5 then "_bit1" else "_bit2")
		local tall, d, x = Rig.tall(id) * (0.8 + rand() * 0.7), from + rand() * Track.CHUNK, side * (HALF + 15 + rand() * 40)
		local turn = rand() * 6.28
		if not room(d, x) then
			continue
		end
		table.insert(chunk.props, { model = decor(chunk, id, tall, Path.frame(d, x, -2.5) * CFrame.Angles(0, turn, 0), nil, not small), d = d, x = x, wall = false })
	end
	-- Дальняя гряда: те же предметы мира, но огромные, за ними не видно края земли.
	for i = 1, 3 do
		for side = -1, 1, 2 do
			breathe()
			local peak = z.id == "snow" and i < 3
			local id = if peak then (if rand() < 0.5 then "mount_a" else "mount_b") else z.id .. "_" .. KINDS[1 + math.floor(rand() * #KINDS)]
			decor(chunk, id, Rig.tall(id) * (if peak then 1 + rand() * 0.6 else 3.4 + rand() * 2.2), Path.frame(from + (i - rand()) * Track.CHUNK / 3, side * (HALF + 270 + rand() * 170), -3.6) * CFrame.Angles(0, rand() * 6.28, 0), nil, false)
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
		if alone then
			Alive.add(Rig.static(z.id .. "_big", nil, Path.frame(from + 100, x, -8) * CFrame.Angles(0, side * -0.5, 0), nil, folder), from + 100, x)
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
					local at = Path.frame(best, side * (HALF + 1.5), 1)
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
		local at = Path.frame(item.d, item.x, item.y)
		local view: View = { item = item, node = nil, kind = item.kind }
		if Trap.has(item) then
			Alive.dress(view, z, folder)
			Trap.build(view, z)
		elseif item.kind == "coin" then
			view.rig = Rig.new("coin", 3.4)
		elseif item.kind == "egg" then
			local egg = Eggs.eggs[Eggs.forZone(item.zone)]
			view.rig = Rig.new(egg.id)
			local beam = Make.part(Vector3.new(90, 3.4, 3.4), at * CFrame.new(0, 42, 0) * CFrame.Angles(0, 0, math.pi / 2), Color3.fromHex(egg.spot), folder, Enum.Material.Neon, Enum.PartType.Cylinder)
			beam.Transparency = 0.72
			beam.CastShadow = false
			view.node = beam
			Make.emitter(beam, { color = Color3.fromHex(egg.shell), size = 1.6, life = 1.4, speed = 3, rate = 14 })
		elseif item.kind == "block" then
			local id = z.id .. "_" .. (item.model :: string)
			view.model = Rig.static(id, math.min(Leap.HURDLE.block.top, Rig.tall(id)), at * CFrame.new(0, -0.3, 0) * CFrame.Angles(0, (item.id % 5 - 2) * 0.22, 0), nil, folder)
		elseif item.kind == "roller" then
			view.rig = Rig.new(z.id .. "_r", ROLL * 2)
		elseif item.kind == "swing" then
			view.rig = Rig.new(z.id .. "_s")
			local arch = Rig.static(z.id .. "_arch", nil, Path.frame(item.d, 0, -2.6), nil, folder)
			Alive.add(arch, item.d, 0)
			table.insert(chunk.spans, { model = arch, d = item.d })
		elseif item.kind == "drop" then
			view.rig = Rig.new(z.id .. "_s")
		elseif item.kind == "pulse" then
			view.model = Rig.static(z.id .. "_s", nil, at * CFrame.new(0, -0.3, 0), nil, folder)
		elseif item.kind == "mud" or item.kind == "bounce" then
			view.model = Rig.static(z.id .. "_s", nil, at * CFrame.new(0, 0.05, 0) * CFrame.Angles(0, item.id % 6, 0), nil, folder)
		elseif item.kind == "boost" then
			view.model = Rig.static("boost", nil, at, nil, folder)
		elseif item.kind == "ramp" then
			view.model = Rig.static("ramp", nil, at * CFrame.new(0, -0.2, -9), nil, folder)
			table.insert(chunk.spans, { model = view.model :: Model, d = item.d, ramp = view })
		elseif item.kind == "gap" then
			local len = item.move :: number
			local pool = Make.part(Vector3.new(HALF * 2 + 8, 1, len + 14), Path.frame(item.d + len / 2, 0, -16), z.edge:Lerp(Color3.new(1, 1, 1), 0.25), folder, Enum.Material.Neon)
			pool.CastShadow = false
		end
		if not view.rigs then
			Alive.dress(view, z, folder)
		end
		table.insert(chunk.items, view)
		views[item.id] = view
	end
	for _, p in chunk.props do
		Alive.add(p.model, p.d, p.x)
	end
end

local function begin(index: number)
	local chunk: Chunk = { folder = Instance.new("Folder"), items = {}, props = {}, lent = {}, gates = {}, spans = {}, holes = {}, index = index }
	chunk.folder.Name = "Chunk" .. index
	chunk.folder.Parent = Rig.root
	chunk.job = coroutine.create(function()
		build(index, chunk)
	end)
	chunks[index] = chunk
end

-- Продолжает стройку. whole: достроить сразу, кусок уже близко.
local function work(chunk: Chunk, whole: boolean)
	deadline = if whole then math.huge else os.clock() + BUDGET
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
		view.rig:destroy()
		view.rig = nil
	end
	if view.model then
		view.model:Destroy()
		view.model = nil
	end
	if view.rigs then
		Trap.drop(view)
	end
end

local function remove(chunk: Chunk)
	for _, view in chunk.items do
		drop(view)
		views[view.item.id] = nil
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
		if not lent.model or lent.model.Parent == ground then -- сломанное хранителем рассыпалось, его уже нет
			local list = spare[lent.key]
			if not list then
				list = {}
				spare[lent.key] = list
			end
			table.insert(list, lent)
		end
	end
end
TV.slab, TV.decor, TV.tint = slab, decor, tint -- теми же деталями строится гонка вдвоём (DuelTrack)

function TV.clear()
	for _, chunk in table.clone(chunks) do
		remove(chunk)
	end
	Alive.clear()
	for _, list in spare do
		for _, lent in list do
			for _, part in lent.parts do
				part.CFrame = AWAY
			end
		end
	end
end

-- d: откуда едем, stop и shut: где кончается заезд и какой мир ещё закрыт, fresh: какие ворота распахнутся перед игроком впервые.
function TV.start(seed: number, intro: boolean, d: number?, stop: number?, shut: number?, fresh: { [number]: boolean }?)
	freshNow = fresh or {}
	local here = math.floor((d or 0) / Track.CHUNK)
	if chunks[here] and seed == seedNow and intro == introNow and stop == stopNow then
		return -- построено ещё во время фильма
	end
	TV.clear()
	seedNow, introNow, stopNow, shutNow = seed, intro, stop, shut
	for i = math.max(0, here - 1), here + 1 do
		begin(i)
		work(chunks[i], true)
	end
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
		for _, extra: any in { view.node, view.extra } do
			extra:Destroy()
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
	elseif Alive.smash(view, forward) then
		view.rig, view.model = nil, nil -- куски теперь у Alive
	end
	Fx.puff(at)
	TV.take(id)
	return true
end

-- Хранитель бежит обочиной: ломает деревья и вал под собой. Отдаёт места сломанного, не чаще трёх за раз.
-- Без forward просто убирает: на сцене спасения они закрыли бы камеру.
function TV.sweep(from: number, to: number, x: number, half: number, forward: Vector3?): { CFrame }
	local out: { CFrame } = {}
	for _, chunk in chunks do
		for i = #chunk.props, 1, -1 do
			local p = chunk.props[i]
			if p.d > from and p.d < to and math.abs(p.x - x) < half + (if p.wall then 3 else 5) then
				if #out < 3 then
					table.insert(out, p.model.WorldPivot)
				end
				if forward then
					Alive.fell(p.model, if p.x > x then 1 else -1, forward)
				else
					p.model:Destroy()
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
				p.model:PivotTo(AWAY)
				table.remove(chunk.props, i)
			end
		end
	end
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
	if math.abs(x) > HALF - 4 then
		for _, chunk in chunks do
			if chunk.index * Track.CHUNK > d + 110 or (chunk.index + 1) * Track.CHUNK < d then
				continue
			end
			for _, p in chunk.props do
				local far = p.d - d
				if p.wall or p.x * x < 0 or far < -12 or far > 105 or math.abs(p.x - x - (sx - x) * math.clamp(far / 60, 0, 1)) > 22 then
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
	for _, chunk in chunks do
		for i, p in chunk.props do
			local far = math.abs(p.d - d)
			if far < best and not p.wall and p.x * side > 0 and math.abs(p.x) < HALF + 48 then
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
	sled.front, sled.keep = front or 0, TV.keep == true
	Alive.road(d, dt)
	local here = math.floor(d / Track.CHUNK)
	for index, chunk in chunks do
		if index < here - BEHIND or index > here + AHEAD then
			remove(chunk)
			break
		end
	end
	for i = math.max(0, here), here + AHEAD do
		if not chunks[i] then
			begin(i)
		end
		if chunks[i].job then
			work(chunks[i], i <= here + 1)
			if i > here + 1 then
				break
			end
		end
	end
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
				Alive.item(view, d, t, dt)
				-- Проеханное за несколько кадров становится прозрачным и не закрывает сани от камеры.
				local past = if TV.keep then 0 else math.clamp((d - 7 - view.item.d) / 12, 0, 1)
				if past > 0 and not view.faded then
					view.faded = past == 1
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
