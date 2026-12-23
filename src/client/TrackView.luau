--!strict
-- Строит трассу кусками вокруг игрока: полотно, бордюры, обочины, декор, препятствия, монеты, яйца.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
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
local Ui = require(script.Parent.Ui)

local TV = {}
local SEG = 20
local AHEAD, BEHIND = 5, 1
local HALF = Balance.TRACK_HALF
local ROLL = Leap.HURDLE.roller.top / 2 -- радиус катящегося

type View = { item: Track.Item, node: any, rig: Rig.Rig?, model: Model?, kind: string, faded: boolean?, jet: ParticleEmitter?, beam: BasePart?, landed: boolean?, kick: number? }
type Prop = { model: Model, d: number, x: number, wall: boolean }
type Chunk = { folder: Folder, items: { View }, props: { Prop }, spans: { { model: Model, d: number, ramp: boolean? } }, holes: { { from: number, to: number, i: number } }, index: number, job: thread? } -- props: деревья, камни и вал у дороги, spans: ворота и арки над ней, holes: каких плит нет
local chunks: { [number]: Chunk } = {}
local views: { [number]: View } = {}
local seedNow: number, introNow = 0, false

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
TV.studs = studs

-- Подарок на дороге: светящийся шар со знаком.
local ORB = { rage = { "FF5C3D", "rush" }, shield = { "4FA8FF", "shield" }, magnet = { "FFD93D", "magnet" } }
function TV.orb(at: CFrame, what: string, parent: Instance): BasePart
	local look = ORB[what]
	local color = Color3.fromHex(look[1])
	local ball = Make.part(Vector3.one * 7, at * CFrame.new(0, 2.5, 0), color, parent, Enum.Material.Glass, Enum.PartType.Ball)
	ball.Transparency = 0.35
	ball.CastShadow = false
	local core = Make.part(Vector3.one * 4.4, ball.CFrame, color, ball, Enum.Material.Neon, Enum.PartType.Ball)
	core.Transparency = 0.2
	Make.emitter(ball, { color = color, color2 = Color3.new(1, 1, 1), size = 1.8, life = 0.9, speed = 9, rate = 22 })
	local g = Ui.new("BillboardGui", { Size = UDim2.fromScale(5.4, 5.4), LightInfluence = 0, MaxDistance = 500 }, ball)
	Ui.pic(g, look[2], UDim2.fromScale(0.5, 0.5), UDim2.fromScale(0.8, 0.8), nil, Vector2.new(0.5, 0.5))
	return ball
end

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
-- Плита дороги с бордюрами, i: которая в куске. Плитки лежат внахлёст: каждая вторая чуть ниже, иначе стык мерцает.
local function plate(from: number, i: number, folder: Folder)
	local z, even = zoneOf(from), i % 2 == 0
	local dip = if even then 0 else -0.05
	local tint = if even then z.ground else z.ground:Lerp(Color3.new(0, 0, 0), 0.055)
	local at = Path.frame(from + (i + 0.5) * SEG)
	studs(Make.part(Vector3.new(HALF * 2 + 2, 5, SEG + 1.4), at * CFrame.new(0, -2.5 + dip, 0), tint, folder), tint)
	-- Штрихи полос: по ним видно скорость.
	for lane = -1, 1, 2 do
		Make.part(Vector3.new(0.9, 0.2, 9), at * CFrame.new(lane * HALF / 3, 0, 0), z.ground:Lerp(z.edge, 0.35), folder).CastShadow = false
	end
	for side = -1, 1, 2 do
		Make.part(Vector3.new(3.4, 4.4, SEG + 1.2), at * CFrame.new(side * (HALF + 2.2), -0.8 + dip, 0), if even then z.edge else Color3.new(1, 1, 1), folder)
	end
end

local function build(index: number, chunk: Chunk)
	local folder = chunk.folder
	local from = index * Track.CHUNK
	local z = zoneOf(from)
	local rand = Track.rng(index * 131 + 7)
	local items = if index >= 0 then Track.chunk(seedNow, index, introNow) else {}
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
			plate(from, i, folder)
		end
		for side = -1, 1, 2 do
			Make.part(Vector3.new(150, 6, SEG + 3), at * CFrame.new(side * (HALF + 78), -5.4 + dip, 0), if even then z.side else z.side:Lerp(z.ground, 0.12), folder).CastShadow = false
		end
	end
	-- Вал вдоль дороги, у пропасти его нет.
	for i = 0, Track.CHUNK / SEG - 1 do
		local mid = from + (i + 0.5) * SEG
		breathe()
		for side = -1, 1, 2 do
			local wall = Rig.static(z.id .. "_side", nil, Path.frame(mid, side * (HALF + 9.5), -2.4) * CFrame.Angles(0, if side < 0 then 0 else math.pi, 0), nil, folder)
			table.insert(chunk.props, { model = wall, d = mid, x = side * (HALF + 9.5), wall = true })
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
			table.insert(chunk.props, { model = Rig.static(id, Rig.tall(id) * (if far then 1.9 else 1) * (0.8 + rand() * 0.45), at, nil, folder), d = d, x = x, wall = false })
		end
	end
	for i = 1, 14 do
		breathe()
		local side = if i % 2 == 0 then 1 else -1
		local id = z.id .. (if rand() < 0.5 then "_bit1" else "_bit2")
		local tall, d, x = Rig.tall(id) * (0.8 + rand() * 0.7), from + rand() * Track.CHUNK, side * (HALF + 15 + rand() * 40)
		table.insert(chunk.props, { model = Rig.static(id, tall, Path.frame(d, x, -2.5) * CFrame.Angles(0, rand() * 6.28, 0), nil, folder), d = d, x = x, wall = false })
	end
	-- Ориентир на горизонте: по одному на 600 studs, то слева, то справа.
	if index % 3 == 1 then
		local side = if index % 2 == 0 then 1 else -1
		Rig.static(z.id .. "_big", nil, Path.frame(from + 100, side * (HALF + 190 + rand() * 60), -8) * CFrame.Angles(0, side * -0.5, 0), nil, folder)
	end
	-- Ворота на границе мира.
	for zi, zone in Zones.list do
		if zi > 1 and zone.start >= from and zone.start < from + Track.CHUNK then
			table.insert(chunk.spans, { model = Rig.static(zone.id .. "_gate", nil, Path.frame(zone.start, 0, -1), nil, folder), d = zone.start })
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
					Rig.static(if mine then "flag_gold" else "flag", nil, at, nil, folder)
					local anchor = Make.anchor(at * CFrame.new(0, 14, 0), folder)
					local g = Ui.new("BillboardGui", { Size = UDim2.fromScale(16, 3.4), MaxDistance = 260, LightInfluence = 0 }, anchor)
					local label = Ui.text(g, player.DisplayName, UDim2.new(), UDim2.fromScale(1, 1), 24, { over = true, color = if mine then Color3.fromHex("FFC94A") else nil })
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
			view.beam = Make.part(Vector3.new(0.5, 0.5, 1), at, Color3.fromHex("5A3020"), folder)
			table.insert(chunk.spans, { model = Rig.static(z.id .. "_arch", nil, Path.frame(item.d, 0, -2.6), nil, folder), d = item.d })
		elseif item.kind == "drop" then
			view.rig = Rig.new(z.id .. "_s")
			-- Метка: сюда упадёт.
			local mark = Make.part(Vector3.new(0.4, 13, 13), at * CFrame.new(0, 0.3, 0) * CFrame.Angles(0, 0, math.pi / 2), Color3.fromHex("FF3D4F"), folder, Enum.Material.Neon, Enum.PartType.Cylinder)
			mark.CastShadow = false
			view.beam = mark
		elseif item.kind == "pulse" then
			view.model = Rig.static(z.id .. "_s", nil, at * CFrame.new(0, -0.3, 0), nil, folder)
			-- Струя: тонкий светящийся столб внутри облака брызг.
			local jet = Make.part(Vector3.new(24, 2.6, 2.6), at * CFrame.new(0, 12, 0) * CFrame.Angles(0, 0, math.pi / 2), z.edge, folder, Enum.Material.Neon, Enum.PartType.Cylinder)
			jet.CastShadow = false
			view.beam = jet
			view.jet = Make.emitter(Make.anchor(at * CFrame.new(0, 3, 0), folder), { color = z.edge:Lerp(Color3.new(1, 1, 1), 0.4), color2 = z.edge, size = 6, life = 0.6, speed = 46, spread = 8, rate = 110, glow = 1 })
		elseif item.kind == "mud" or item.kind == "bounce" then
			view.model = Rig.static(z.id .. "_s", nil, at * CFrame.new(0, 0.05, 0) * CFrame.Angles(0, item.id % 6, 0), nil, folder)
		elseif item.kind == "power" or item.kind == "rage" then
			view.node = TV.orb(at, if item.kind == "rage" then "rage" else item.model :: string, folder)
		elseif item.kind == "boost" then
			view.model = Rig.static("boost", nil, at, nil, folder)
		elseif item.kind == "ramp" then
			-- Клин поднимается по ходу движения.
			local whole = Instance.new("Model") -- на сцену спасения уходит вместе с воротами и арками
			local ramp = Make.wedge(Vector3.new(HALF * 2, 6, 18), at * CFrame.new(0, 2.8, -9) * CFrame.Angles(0, math.pi, 0), z.edge, whole)
			for k = -2, 2 do
				Make.wedge(Vector3.new(4, 6.3, 18.2), ramp.CFrame * CFrame.new(k * 10.5, 0, 0), Color3.new(1, 1, 1), whole)
			end
			whole.Parent = folder
			table.insert(chunk.spans, { model = whole, d = item.d, ramp = true })
		elseif item.kind == "gap" then
			local len = item.move :: number
			local pool = Make.part(Vector3.new(HALF * 2 + 8, 1, len + 14), Path.frame(item.d + len / 2, 0, -16), z.edge:Lerp(Color3.new(1, 1, 1), 0.25), folder, Enum.Material.Neon)
			pool.CastShadow = false
		end
		table.insert(chunk.items, view)
		views[item.id] = view
	end
end

local function begin(index: number)
	local chunk: Chunk = { folder = Instance.new("Folder"), items = {}, props = {}, spans = {}, holes = {}, index = index }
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
	chunks[chunk.index] = nil
end

function TV.clear()
	for _, chunk in table.clone(chunks) do
		remove(chunk)
	end
end

function TV.start(seed: number, intro: boolean)
	if chunks[0] and seed == seedNow and intro == introNow then
		return -- построено ещё во время фильма
	end
	TV.clear()
	seedNow, introNow = seed, intro
	for i = 0, 1 do
		begin(i)
		work(chunks[i], true)
	end
end

-- Предмет собран или разбит: вид исчезает, возвращается место для эффекта.
function TV.take(id: number): CFrame?
	local view = views[id]
	if not view then
		return nil
	end
	local at = if view.rig then view.rig:node("Body") elseif view.model then view.model:GetPivot() elseif view.node then view.node.CFrame else nil
	if view.kind == "bounce" then
		view.kick = os.clock()
	elseif view.kind == "pulse" and not view.model and view.beam then
		view.beam:Destroy()
		view.beam, view.jet = nil, nil
	elseif view.kind ~= "boost" and view.kind ~= "ramp" and view.kind ~= "mud" and view.kind ~= "pulse" then
		drop(view)
		for _, extra in { view.node, view.beam } do
			extra:Destroy()
		end
		view.node, view.beam = nil, nil
	end
	return at
end

-- Хранитель бежит обочиной: ломает деревья и вал под собой. Отдаёт места сломанного, не чаще трёх за раз.
function TV.sweep(from: number, to: number, x: number, half: number): { CFrame }
	local out: { CFrame } = {}
	for _, chunk in chunks do
		for i = #chunk.props, 1, -1 do
			local p = chunk.props[i]
			if p.d > from and p.d < to and math.abs(p.x - x) < half + (if p.wall then 3 else 5) then
				if #out < 3 then
					table.insert(out, p.model.WorldPivot)
				end
				p.model:Destroy()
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
				plate(chunk.index * Track.CHUNK, h.i, chunk.folder)
				table.remove(chunk.holes, i)
			end
		end
		for i = #chunk.spans, 1, -1 do
			local p = chunk.spans[i]
			if p.ramp and p.d > from and p.d < to then
				p.model:Destroy()
				table.remove(chunk.spans, i)
			end
		end
	end
end

-- Убирает препятствия вокруг саней: на время сцены они закрывают хранителя. Сами сани их уже не видят: тот же отрезок расчистил Sim.
-- Монеты и яйца только не рисуются: проедет их и всё равно получит. coins: оставить их на виду.
function TV.open(from: number, to: number, coins: boolean?)
	for _, chunk in chunks do
		for _, view in chunk.items do
			if view.item.d > from and view.item.d < to and view.kind ~= "ramp" and view.kind ~= "gap" and not (coins and (view.kind == "coin" or view.kind == "egg")) then
				if view.jet then
					view.jet.Enabled = false
				end
				if view.kind == "pulse" or view.kind == "bounce" or view.kind == "mud" or view.kind == "boost" then
					drop(view)
				end
				TV.take(view.item.id)
			end
		end
	end
end

function TV.update(d: number, t: number)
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
	for _, chunk in chunks do
		if chunk.index * Track.CHUNK < d + 620 then
			for _, view in chunk.items do
				local rig, item = view.rig, view.item
				-- Проеханное становится прозрачным и не закрывает сани от камеры.
				if not view.faded and item.d < d - 7 then
					view.faded = true
					local shown = if rig then rig.model else view.model
					if shown then
						for _, part in shown:GetDescendants() do
							if part:IsA("BasePart") then
								part.LocalTransparencyModifier = 0.8
							end
						end
					end
				end
				if view.kind == "pulse" and view.jet and view.beam then
					local on = Sim.pulseOn(item, t)
					local soon = not on and Sim.pulseOn(item, t + 0.45)
					view.jet.Enabled = on or soon
					view.jet.Rate = if on then 110 else 16
					view.beam.Transparency = if on then 0.4 + 0.15 * math.sin(t * 40) else 1
				elseif rig then
					if view.kind == "coin" then
						rig:place(Path.frame(item.d, item.x, item.y + 0.4 * math.sin(t * 3 + item.d)) * CFrame.Angles(0, t * 3.4 + item.d * 0.05, 0))
					elseif view.kind == "egg" then
						rig:place(Path.frame(item.d, item.x, item.y + 1 + math.sin(t * 2.4)) * CFrame.Angles(0.12 * math.sin(t * 5), t * 1.8, 0))
					elseif view.kind == "drop" then
						-- Падает, когда до саней остаётся секунда пути.
						local high = math.max(0, (item.d - d - 85) * 1.6)
						rig:place(Path.frame(item.d, item.x, math.min(high, 260) - 0.3))
						local mark = view.beam
						if mark then
							mark.Transparency = if high > 0 then 0.35 + 0.3 * math.sin(t * 16) else 1
						end
						if high <= 0 and not view.landed then
							view.landed = true
							local at = Path.frame(item.d, item.x, 1)
							Fx.burst(at, 22, { color = Color3.new(1, 1, 1), size = 6, life = 0.7, speed = 34, smoke = true })
							Fx.shake(1.6)
						end
					elseif view.kind == "swing" then
						-- Маятник на верёвке: висит на ветке над дорогой.
						local top = Path.frame(item.d, 0, 40)
						local x = Sim.itemX(item, t)
						local at = Path.frame(item.d, x, 40 - math.sqrt(math.max(1, 34 * 34 - x * x)))
						rig:place(at * CFrame.Angles(0, 0, x / 34))
						if view.beam then
							local hook = (at * CFrame.new(0, 6, 0)).Position
							view.beam.Size = Vector3.new(0.5, 0.5, (top.Position - hook).Magnitude)
							view.beam.CFrame = CFrame.lookAt((top.Position + hook) / 2, top.Position)
						end
					else
						local x = Sim.itemX(item, t)
						rig:place(Path.frame(item.d, x, ROLL - 0.2) * CFrame.Angles(0, 0, -x / ROLL) * CFrame.new(0, -ROLL, 0))
					end
				elseif view.kick and view.model then
					-- Батут пружинит.
					local u = os.clock() - view.kick
					view.model:PivotTo(Path.frame(item.d, item.x, -1.6 * math.exp(-u * 5) * math.cos(u * 22)) * CFrame.Angles(0, item.id % 6, 0))
				end
			end
		end
	end
end

return TV
