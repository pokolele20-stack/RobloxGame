--!strict
-- Строит трассу кусками вокруг игрока: полотно, бордюры, обочины, декор, препятствия, монеты, яйца.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")
local Shared = ReplicatedStorage:WaitForChild("Shared")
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
local Ui = require(script.Parent.Ui)
local L = require(script.Parent.L10n)

local TV = {}
local SEG = 20
local AHEAD, BEHIND = 5, 1
local HALF = Balance.TRACK_HALF
local ROLL = Leap.HURDLE.roller.top / 2 -- радиус катящегося

-- node: луч над яйцом. Остальные детали вещи (верёвка, струя, тень) ставит и двигает Alive, они лежат в extra.
type View = { item: Track.Item, node: any, rig: Rig.Rig?, model: Model?, kind: string, faded: boolean?, extra: Folder?, at: CFrame?, kicked: number?, rope: { BasePart }? }
type Prop = { model: Model, d: number, x: number, wall: boolean }
type Span = { model: Instance, d: number, ramp: View? }
-- props: деревья, камни и вал у дороги, spans: ворота, арки и трамплины на ней, holes: каких плит нет
type Chunk = { folder: Folder, items: { View }, props: { Prop }, lent: { Lent }, spans: { Span }, holes: { { from: number, to: number, i: number } }, index: number, job: thread? }
local chunks: { [number]: Chunk } = {}
local ground = Instance.new("Folder")
ground.Name, ground.Parent = "Ground", Rig.root
local views: { [number]: View } = {}
local seedNow: number, introNow = 0, false
local stopNow: number?, shutNow: number? = nil, nil -- где заезд кончается и какой мир за закрытыми воротами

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

-- Створки закрытых ворот: частокол цвета мира, посередине замок и «Скорость», с которой он откроется.
local function doors(zone: any, folder: Folder)
	local wood, pale = zone.edge:Lerp(Color3.new(0, 0, 0), 0.35), zone.edge:Lerp(Color3.new(1, 1, 1), 0.35)
	local wide = HALF * 2 + 6
	local n = 10
	for i = 1, n do
		local x, w = (i - (n + 1) / 2) * wide / n, wide / n
		local high = 21 + math.abs(i - (n + 1) / 2) * 0.9
		local at = Path.frame(zone.start, x, 0)
		local board = Make.part(Vector3.new(w - 0.3, high, 2.4), at * CFrame.new(0, high / 2 - 1, 0), if i % 2 == 0 then wood else wood:Lerp(Color3.new(1, 1, 1), 0.12), folder)
		studs(board, wood)
		for side = -1, 1, 2 do -- скат наверху доски
			local tip = Instance.new("WedgePart")
			tip.Anchored, tip.CanCollide, tip.Material, tip.Color = true, false, board.Material, pale
			tip.Size = Vector3.new(2.6, w * 0.5, w * 0.5)
			tip.CFrame = at * CFrame.new(side * w * 0.25, high - 1 + w * 0.25, 0) * CFrame.Angles(0, side * math.pi / 2, 0)
			tip.Parent = folder
		end
	end
	for _, y in { 5, 15.5 } do
		studs(Make.part(Vector3.new(wide, 2.2, 3.6), Path.frame(zone.start, 0, y), pale, folder), pale)
	end
	local anchor = Make.anchor(Path.frame(zone.start, 0, 17) * CFrame.new(0, 0, 5), folder)
	local g = Ui.new("BillboardGui", { Name = "Lock", Size = UDim2.fromScale(34, 17), LightInfluence = 0, AlwaysOnTop = true, MaxDistance = 900 }, anchor)
	Ui.sticker(g, "w_" .. zone.id, UDim2.fromScale(0.5, 0.26), UDim2.fromScale(0.3, 0.6))
	for i, text in { L.t("z_" .. zone.id), L.t("rebirth_need", L.num(zone.need)) } do
		Ui.text(g, text, UDim2.fromScale(0, 0.28 + i * 0.24), UDim2.fromScale(1, 0.23), 40, { over = true, color = if i == 2 then Ui.C.yellow else nil }).TextScaled = true
	end
end

local function build(index: number, chunk: Chunk)
	local folder = chunk.folder
	local from = index * Track.CHUNK
	local z = zoneOf(from)
	local rand = Track.rng(index * 131 + 7)
	local items = if index >= 0 then Track.chunk(seedNow, index, introNow, stopNow) else {}
	local gaps = {}
	for _, item in items do
		if item.kind == "gap" then
			table.insert(gaps, { item.d, item.d + (item.move :: number) })
		end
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
			table.insert(chunk.props, { model = decor(chunk, id, Rig.tall(id) * (if far then 1.9 else 1) * (0.8 + rand() * 0.45), at, nil, not (small and far)), d = d, x = x, wall = false })
		end
	end
	for i = 1, 14 do
		breathe()
		local side = if i % 2 == 0 then 1 else -1
		local id = z.id .. (if rand() < 0.5 then "_bit1" else "_bit2")
		local tall, d, x = Rig.tall(id) * (0.8 + rand() * 0.7), from + rand() * Track.CHUNK, side * (HALF + 15 + rand() * 40)
		table.insert(chunk.props, { model = decor(chunk, id, tall, Path.frame(d, x, -2.5) * CFrame.Angles(0, rand() * 6.28, 0), nil, not small), d = d, x = x, wall = false })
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
		Alive.add(Rig.static(z.id .. "_big", nil, Path.frame(from + 100, x, -8) * CFrame.Angles(0, side * -0.5, 0), nil, folder), from + 100, x)
	end
	-- Ворота на границе мира.
	for zi, zone in Zones.list do
		if zi > 1 and zone.start >= from and zone.start < from + Track.CHUNK then
			local arch = Rig.static(zone.id .. "_gate", nil, Path.frame(zone.start, 0, -1), nil, folder)
			Alive.add(arch, zone.start, 0)
			table.insert(chunk.spans, { model = arch, d = zone.start })
			if zi == shutNow then
				local shut = Instance.new("Folder")
				doors(zone, shut)
				shut.Parent = folder
				table.insert(chunk.spans, { model = shut, d = zone.start })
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
		if item.kind == "coin" then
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
		Alive.dress(view, z, folder)
		table.insert(chunk.items, view)
		views[item.id] = view
	end
	for _, p in chunk.props do
		Alive.add(p.model, p.d, p.x)
	end
end

local function begin(index: number)
	local chunk: Chunk = { folder = Instance.new("Folder"), items = {}, props = {}, lent = {}, spans = {}, holes = {}, index = index }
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
end

local function remove(chunk: Chunk)
	for _, view in chunk.items do
		drop(view)
		views[view.item.id] = nil
	end
	chunk.folder:Destroy()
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

-- d: откуда едем, stop и shut: где кончается заезд и какой мир ещё закрыт.
function TV.start(seed: number, intro: boolean, d: number?, stop: number?, shut: number?)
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
	return if view.rig then view.rig:node("Body") elseif view.model then view.model:GetPivot() else nil
end

-- Предмет собран или убран: вид исчезает, возвращается место для эффекта. home: летит в сани, а не пропадает на месте.
function TV.take(id: number, home: boolean?): CFrame?
	local view = views[id]
	if not view then
		return nil
	end
	local at = place(view)
	if view.kind == "bounce" and view.model then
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
function TV.smash(id: number, forward: Vector3): boolean
	local view = views[id]
	local at = view and place(view)
	if not at then
		return false
	end
	if view.kind == "pulse" then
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

-- Ворота, арки и трамплины: на сцену спасения их нет. Бо выше перекладины, а столб или клин закрыл бы его от камеры.
function TV.span(from: number, to: number, shown: boolean)
	for _, chunk in chunks do
		for _, p in chunk.spans do
			if p.d > from and p.d < to then
				p.model.Parent = if shown then chunk.folder else nil
			end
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
-- Монеты и яйца только не рисуются: проедет их и всё равно получит. coins: оставить их на виду.
function TV.open(from: number, to: number, coins: boolean?)
	for _, chunk in chunks do
		for _, view in chunk.items do
			if view.item.d > from and view.item.d < to and view.kind ~= "ramp" and view.kind ~= "gap" and not (coins and (view.kind == "coin" or view.kind == "egg")) then
				if view.kind == "pulse" or view.kind == "bounce" or view.kind == "mud" or view.kind == "boost" then
					drop(view)
				end
				TV.take(view.item.id)
			end
		end
	end
end

function TV.update(d: number, t: number, dt: number)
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
				Alive.item(view, d, t, dt)
				-- Проеханное за несколько кадров становится прозрачным и не закрывает сани от камеры.
				local past = math.clamp((d - 7 - view.item.d) / 12, 0, 1)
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
