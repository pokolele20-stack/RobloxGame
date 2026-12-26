--!strict
-- Две дорожки гонки вдвоём: моя слева, соперника справа, между ними вал двух миров спина к спине.
-- Каждая дорожка целиком лежит в своих координатах: side 1 моя, 2 его. Чужая сдвинута на GAP вправо и на fore вперёд (почему, написано в DuelView).
-- Детали берутся из запаса TrackView, поэтому после гонки они достаются обычному заезду.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")
local Shared = ReplicatedStorage:WaitForChild("Shared")
local Balance = require(Shared:WaitForChild("Balance"))
local Leap = require(Shared:WaitForChild("Leap"))
local Rules = require(Shared:WaitForChild("Duel"))
local Track = require(Shared:WaitForChild("Track"))
local Zones = require(Shared:WaitForChild("Zones"))
local Alive = require(script.Parent.Alive)
local Fx = require(script.Parent.Fx)
local Make = require(script.Parent.Make)
local Path = require(script.Parent.Path)
local Rig = require(script.Parent.Rig)
local TrackView = require(script.Parent.TrackView)
local Trap = require(script.Parent.Trap)

local DT = {}
DT.GAP = 80 -- между осями дорожек
DT.BASE = 1600 -- гонка идёт поодаль от лагеря: его из-за спины не видно
local SEG, HALF, CHUNK = 20, Balance.TRACK_HALF, Track.CHUNK
local AHEAD = { 5, 5 } -- сколько кусков впереди построено
local BUDGET = 0.001
local small = UserInputService.TouchEnabled and not UserInputService.KeyboardEnabled

type Prop = { model: Model, d: number, x: number, wall: boolean }
type Chunk = { folder: Folder, items: { any }, props: { Prop }, lent: { any }, index: number, job: thread?, hold: boolean?, rigs: { Rig.Rig } }
type Lane = { side: number, zone: Zones.Zone, x: number, fore: number, chunks: { [number]: Chunk }, views: { [number]: any }, outer: { number }, plain: boolean }
local lanes: { Lane } = {}
local seed = 0
local deadline = math.huge
local NEAR = 2 -- чужие препятствия ставятся за столько кусков: дальше их всё равно не разглядеть

-- Всё, что ставится через Path.frame, ложится на эту дорожку. Без номера: обычные координаты трассы.
function DT.on(side: number?)
	local lane = side and lanes[side]
	Path.fore, Path.lane = if lane then DT.BASE + lane.fore else 0, if lane then lane.x else 0
end

local function breathe()
	if #Rig.moveParts > 24 then
		Rig.flush() -- сдвиг тоже входит в отмеренное время
	end
	if os.clock() > deadline then
		coroutine.yield()
	end
end

-- Длина плиты на повороте: дальний от оси край дорожки проходит больше.
local function reach(a: number, b: number, x: number): number
	return math.max((Path.frame(a, x - 34).Position - Path.frame(b, x - 34).Position).Magnitude, (Path.frame(a, x + 34).Position - Path.frame(b, x + 34).Position).Magnitude)
end

local function build(lane: Lane, chunk: Chunk)
	local HALF = if lane.plain then HALF + 18 else HALF -- у пьедестала площадь: звери обоих не лезут на бортик
	local z, from = lane.zone, chunk.index * CHUNK
	local rand = Track.rng(chunk.index * 131 + 7 + lane.side * 977)
	local items = if lane.plain then {} else Rules.chunk(seed, chunk.index)
	local pit: { number }? = nil
	for _, item in items do
		if item.kind == "gap" then
			pit = { item.d, item.d + (item.move :: number) }
		end
	end
	local function slab(key: string, size: Vector3, at: CFrame, color: Color3): (Part, boolean)
		local part, new = TrackView.slab(chunk, "duel_" .. key, size, at, color)
		if part.Size ~= size then
			part.Size = size
		end
		return part, new
	end
	-- Чужая дорожка складывается из плит вдвое длиннее: рядом две дороги, а деталей почти как у одной. У провала плиты обычные, по его краям.
	local long1 = if lane.side == 2 and not pit then SEG * 2 else SEG
	for i = 0, CHUNK / long1 - 1 do
		breathe()
		local a = from + i * long1
		local mid, even = a + long1 / 2, i % 2 == 0
		local dip = if even then 0 else -0.05
		local at, long = Path.frame(mid), reach(a, a + long1, 0)
		if not (pit and mid > pit[1] and mid < pit[2]) then
			local color = if even then z.ground else z.ground:Lerp(Color3.new(0, 0, 0), 0.055)
			local road, new = slab("road", Vector3.new(HALF * 2 + 2, 5, long + 1.4), at * CFrame.new(0, -2.5 + dip, 0), color)
			TrackView.tint(road, new, color)
			for k = -1, 1, 2 do
				slab("curb", Vector3.new(3.4, 4.4, long + 1.2), at * CFrame.new(k * (HALF + 2.2 - dip), -0.8 + dip, 0), if even then z.edge else Color3.new(1, 1, 1))
				if lane.side == 1 then -- по штрихам видно свою скорость
					slab("dash", Vector3.new(0.9, 0.2, 9), at * CFrame.new(k * HALF / 3, 0, 0), z.ground:Lerp(z.edge, 0.35)).CastShadow = false
				end
			end
		end
	end
	-- Земля за обочиной и под валом посередине.
	for i = 0, CHUNK / SEG / 2 - 1 do
		local a = from + i * SEG * 2
		local even = i % 2 == 0
		local at, long, color = Path.frame(a + SEG, 0, if even then -5.4 else -5.45), reach(a, a + SEG * 2, 0), if even then z.side else z.side:Lerp(z.ground, 0.12)
		for _, k in lane.outer do
			slab("land", Vector3.new(150, 6, long + 6), at * CFrame.new(k * (HALF + 78), 0, 0), color).CastShadow = false
		end
		if #lane.outer == 1 then
			slab("mid", Vector3.new((DT.GAP - HALF * 2) / 2 + 0.2, 6, long + 1.6), at * CFrame.new(-lane.outer[1] * (HALF + (DT.GAP - HALF * 2) / 4), 0, 0), color).CastShadow = false
		end
	end
	for _, k in lane.outer do
		slab("far", Vector3.new(1100, 4, CHUNK + 260), Path.frame(from + CHUNK / 2, k * (HALF + 670), -4.55), z.side:Lerp(z.ground, 0.06)).CastShadow = false
	end
	local rare = lane.side == 2 -- у соперника украшений и теней меньше: он дальше от глаз
	-- Вал: снаружи свой, посередине у каждого мира своя половина, лицом к своей дорожке.
	for i = 0, CHUNK / SEG - 1 do
		breathe()
		local d = from + i * SEG
		for k = -1, 1, 2 do
			local outer = table.find(lane.outer, k) ~= nil
			local x = k * (HALF + (if outer then 9.5 else (DT.GAP - HALF * 2) / 4 + 1.2))
			local a, b = Path.frame(d, x, -2.4).Position, Path.frame(d + SEG, x, -2.4).Position
			local wall = TrackView.decor(chunk, z.id .. (if rand() < 0.5 then "_side" else "_side2"), nil, CFrame.lookAt((a + b) / 2, b) * CFrame.Angles(0, if k < 0 then 0 else math.pi, 0), ((b - a).Magnitude + 0.6) / 20.6, not small and not rare, rare)
			if outer then
				table.insert(chunk.props, { model = wall, d = d + SEG / 2, x = x, wall = true })
			end
		end
	end
	-- Декор только снаружи: крупное у дороги и вдвое больше вдали, мелочь, гряда на горизонте.
	local trees = if rare then 5 else 8
	local KINDS = { "a", "b", "a", "c", "b" }
	local function kind(): string
		return z.id .. "_" .. KINDS[1 + math.floor(rand() * #KINDS)]
	end
	for _, k in lane.outer do
		for i = 1, trees do
			breathe()
			local far = i % 3 == 0
			local id, d, x = kind(), from + (i - rand()) * CHUNK / trees, k * (HALF + (if far then 66 + rand() * 50 else 20 + rand() * 26))
			table.insert(chunk.props, { model = TrackView.decor(chunk, id, Rig.tall(id) * (if far then 1.9 else 1) * (0.8 + rand() * 0.45), Path.frame(d, x, -2.6) * CFrame.Angles(0, rand() * 6.28, 0), nil, not (far and (small or rare))), d = d, x = x, wall = false })
		end
		for _ = 1, if rare then 2 else 5 do
			breathe()
			local id, d, x = z.id .. (if rand() < 0.5 then "_bit1" else "_bit2"), from + rand() * CHUNK, k * (HALF + 15 + rand() * 40)
			table.insert(chunk.props, { model = TrackView.decor(chunk, id, Rig.tall(id) * (0.8 + rand() * 0.7), Path.frame(d, x, -2.5) * CFrame.Angles(0, rand() * 6.28, 0), nil, not small and not rare), d = d, x = x, wall = false })
		end
		for i = 1, if rare then 2 else 3 do
			breathe()
			local peak = z.id == "snow" and i < 3
			local id = if peak then (if rand() < 0.5 then "mount_a" else "mount_b") else kind()
			TrackView.decor(chunk, id, Rig.tall(id) * (if peak then 1 + rand() * 0.6 else 3.4 + rand() * 2.2), Path.frame(from + (i - rand()) * CHUNK / 3, k * (HALF + 270 + rand() * 170), -3.6) * CFrame.Angles(0, rand() * 6.28, 0), nil, false)
		end
		if chunk.index % 3 == 1 then
			local x = k * (HALF + 190 + rand() * 60)
			local big = TrackView.stand(z.id .. "_big", nil, Path.frame(from + 100, x, -8) * CFrame.Angles(0, k * -0.5, 0))
			table.insert(chunk.rigs, big)
			Alive.add(big.model, from + 100 + Path.fore, x + Path.lane)
		end
	end
	if rare and chunk.index > NEAR then
		chunk.hold = true
		coroutine.yield()
	end
	for _, item in items do
		if item.kind == "coin" and rare then
			continue -- его монеты нужны только ему
		end
		breathe()
		local at = Path.frame(item.d, item.x, item.y)
		local view: any = { item = item, kind = item.kind }
		if item.kind == "coin" then
			view.rig = Alive.lend("coin", 3.4)
		elseif item.kind == "block" then
			local id = z.id .. "_" .. (item.model :: string)
			view.model = TrackView.stand(id, math.min(Leap.HURDLE.block.top, Rig.tall(id)), at * CFrame.new(0, -0.3, 0) * CFrame.Angles(0, (item.id % 5 - 2) * 0.22, 0)).model
		elseif item.kind == "roller" then
			view.rig = Alive.lend(z.id .. "_r", Leap.HURDLE.roller.top)
		elseif item.kind == "bar" then
			view.model = TrackView.stand((Trap.BEAM :: any)[z.id], nil, at * CFrame.Angles(0, if item.id % 2 == 0 then math.pi else 0, 0)).model
		elseif item.kind == "boost" then
			view.model = TrackView.stand("boost", nil, at).model
		elseif item.kind == "ramp" then
			view.model = TrackView.stand("ramp", nil, at * CFrame.new(0, -0.2, -9)).model
		elseif item.kind == "gap" then
			local len = item.move :: number
			Make.part(Vector3.new(HALF * 2 + 8, 1, len + 14), Path.frame(item.d + len / 2, 0, -16), z.edge:Lerp(Color3.new(1, 1, 1), 0.25), chunk.folder, Enum.Material.Neon).CastShadow = false
		end
		Alive.dress(view, z, chunk.folder)
		table.insert(chunk.items, view)
		lane.views[item.id] = view
	end
	for _, p in chunk.props do
		Alive.add(p.model, p.d + Path.fore, p.x + Path.lane)
	end
end

local function begin(lane: Lane, index: number)
	local chunk: Chunk = { folder = Instance.new("Folder"), items = {}, props = {}, lent = {}, index = index, rigs = {} }
	chunk.folder.Parent = Rig.root
	chunk.job = coroutine.create(function()
		build(lane, chunk)
	end)
	lane.chunks[index] = chunk
end

-- time: сколько секунд строить, без него до конца.
local function work(lane: Lane, chunk: Chunk, time: number?)
	deadline = if time then os.clock() + time else math.huge
	DT.on(lane.side)
	local ok, err = coroutine.resume(chunk.job :: thread)
	DT.on()
	if not ok then
		warn(err)
	end
	if coroutine.status(chunk.job :: thread) == "dead" then
		chunk.job = nil
	end
end

local function drop(view: any)
	if view.rig then
		Alive.back(view.rig)
	end
	if view.model then
		Alive.release(view.model)
	end
	view.rig, view.model = nil, nil
end

local function remove(lane: Lane, chunk: Chunk)
	for _, view in chunk.items do
		drop(view)
		lane.views[view.item.id] = nil
	end
	for _, rig in chunk.rigs do
		Alive.back(rig)
	end
	chunk.folder:Destroy()
	TrackView.give(chunk.lent)
	lane.chunks[chunk.index] = nil
end

function DT.clear()
	for _, lane in lanes do
		for _, chunk in table.clone(lane.chunks) do
			remove(lane, chunk)
		end
	end
	lanes = {}
	Alive.duel, Path.flat = nil, false
	TrackView.clear() -- прячет запас
end

-- mine и his: миры дорожек. fore: насколько вперёд сдвинута дорожка соперника.
function DT.start(race: number, mine: number, his: number, fore: number)
	DT.clear()
	seed = race
	Alive.duel, Path.flat = { mine = mine, his = his, gap = DT.GAP }, true
	for side, world in { mine, his } do
		lanes[side] = { side = side, zone = Zones.list[world], x = (side - 1) * DT.GAP, fore = if side == 2 then fore else 0, chunks = {}, views = {}, outer = { if side == 1 then -1 else 1 }, plain = false }
		-- Камера на старте смотрит назад: дорога там уходит вдаль.
		for index = -3, 1 do
			begin(lanes[side], index)
			work(lanes[side], lanes[side].chunks[index])
		end
	end
end

-- Пустая поляна мира для награждения: одна дорожка, украшена с обеих сторон.
function DT.stage(world: number)
	DT.clear()
	Alive.duel, Path.flat = { mine = world, his = world, gap = DT.GAP }, true
	lanes[1] = { side = 1, zone = Zones.list[world], x = 0, fore = 0, chunks = {}, views = {}, outer = { -1, 1 }, plain = true }
	for index = -1, 2 do
		begin(lanes[1], index)
		work(lanes[1], lanes[1].chunks[index])
	end
end

local function place(view: any): CFrame?
	return if view.rig then view.rig:node("Body") elseif view.model then view.model:GetPivot() else nil
end

-- Предмет собран: вид исчезает, возвращается его место.
function DT.take(side: number, id: number, home: boolean?): CFrame?
	local view = lanes[side] and lanes[side].views[id]
	local at = view and place(view)
	if not at then
		return nil
	end
	if view.kind ~= "boost" and view.kind ~= "ramp" then
		if home and view.rig then
			Alive.collect(view.rig, view.kind)
			view.rig = nil
		end
		drop(view)
		if view.extra then
			view.extra:Destroy()
			view.extra = nil
		end
	end
	return at
end

function DT.smash(side: number, id: number, forward: Vector3): boolean
	local view = lanes[side] and lanes[side].views[id]
	local at = view and place(view)
	if not at then
		return false
	end
	if Alive.smash(view, forward) then
		view.rig, view.model = nil, nil
	end
	Fx.puff(at)
	drop(view)
	if view.extra then
		view.extra:Destroy()
		view.extra = nil
	end
	return true
end

-- Поимка: вокруг саней чисто, хранителя видно целиком.
function DT.open(side: number, from: number, to: number)
	for id, view in lanes[side].views do
		if view.item.d > from and view.item.d < to and view.kind ~= "ramp" and view.kind ~= "gap" then
			if view.kind == "boost" then
				drop(view)
			end
			DT.take(side, id)
		end
	end
end

-- Хранители ломают обочину и препятствия через TrackView: на время гонки эти вызовы идут сюда, дорожка берётся по Path.lane.
local real = { smash = TrackView.smash, sweep = TrackView.sweep, quake = TrackView.quake }
local function current(): Lane
	return lanes[if Path.lane > 0 then 2 else 1]
end
function DT.guards(on: boolean)
	if not on then
		TrackView.smash, TrackView.sweep, TrackView.quake = real.smash, real.sweep, real.quake
		return
	end
	TrackView.smash = function(id: number, forward: Vector3): boolean
		return DT.smash(current().side, id, forward)
	end
	TrackView.sweep = function(from: number, to: number, x: number, half: number, forward: Vector3?): { CFrame }
		local out: { CFrame } = {}
		for _, chunk in current().chunks do
			for i = #chunk.props, 1, -1 do
				local p = chunk.props[i]
				if p.d > from and p.d < to and math.abs(p.x - x) < half + (if p.wall then 3 else 5) then
					if #out < 3 then
						table.insert(out, p.model.WorldPivot)
					end
					Alive.fell(p.model, if p.x > x then 1 else -1, forward or Vector3.zAxis)
					table.remove(chunk.props, i)
				end
			end
		end
		return out
	end
	TrackView.quake = function(): CFrame?
		return nil
	end
end

-- eye: где камера в координатах этой дорожки. Строится то, что видно ей: отстал соперник или пойман, его мир рядом со мной не кончается.
local function moving(lane: Lane, d: number, t: number, dt: number, eye: number, all: boolean)
	local here = math.floor(eye / CHUNK)
	local last = math.floor((eye + 60) / CHUNK) + AHEAD[lane.side] -- самый дальний начинается чуть раньше: строится он понемногу
	for index, chunk in lane.chunks do
		if index < here - 1 and eye > 60 or index > last then
			remove(lane, chunk)
			break
		end
	end
	for i = here, last do
		if not lane.chunks[i] then
			begin(lane, i)
		end
		local chunk = lane.chunks[i]
		if chunk.hold and (i <= here + NEAR or all) then -- смотрю его гонку: препятствия нужны все
			chunk.hold = nil
		end
		if chunk.job and not chunk.hold then
			work(lane, chunk, if i <= here + 1 then nil else BUDGET * (last + 1 - i))
			if i > here + 1 then
				break
			end
		end
	end
	DT.on(lane.side)
	for _, chunk in lane.chunks do
		if chunk.index * CHUNK < eye + 620 then
			for _, view in chunk.items do
				Alive.item(view, d, t, dt)
				local past = math.clamp((d - 7 - view.item.d) / 12, 0, 1)
				if past > 0 and not view.faded then
					view.faded = past == 1
					local shown = if view.rig then view.rig.model else view.model
					if shown and view.kind ~= "ramp" and lane.side == 1 then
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
	DT.on()
end

-- Камера сейчас прыгнет на eye: пока экран тёмный, обе дорожки вокруг этого места строятся целиком.
function DT.fill(eye: number)
	for _, lane in lanes do
		local here = math.floor((eye - lane.fore) / CHUNK)
		for index, chunk in table.clone(lane.chunks) do
			if index < here - 1 or index > here + AHEAD[lane.side] then
				remove(lane, chunk)
			end
		end
		for i = here - 1, here + AHEAD[lane.side] do
			if not lane.chunks[i] then
				begin(lane, i)
			end
			while lane.chunks[i].job do
				lane.chunks[i].hold = nil
				work(lane, lane.chunks[i])
			end
		end
	end
end

-- a и b: где по дорожке едут сани и сколько идёт гонка у каждого. Своя дорожка достраивается первой.
-- eye: за какими санями камера, в координатах моей дорожки.
function DT.update(dt: number, a: { d: number, t: number }, b: { d: number, t: number }?, eye: number?)
	local at = eye or a.d
	Alive.road(DT.BASE + at, dt)
	moving(lanes[1], a.d, a.t, dt, at, true)
	if b and lanes[2] then
		moving(lanes[2], b.d, b.t, dt, at - lanes[2].fore, eye ~= nil)
	end
end

return DT
