--!strict
-- Строит трассу кусками вокруг игрока: полотно, бордюры, обочины, декор, препятствия, монеты, яйца.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shared = ReplicatedStorage:WaitForChild("Shared")
local Track = require(Shared:WaitForChild("Track"))
local Zones = require(Shared:WaitForChild("Zones"))
local Balance = require(Shared:WaitForChild("Balance"))
local Eggs = require(Shared:WaitForChild("Eggs"))
local Sim = require(Shared:WaitForChild("Sim"))
local Assets = require(Shared:WaitForChild("Assets"))
local Rig = require(script.Parent.Rig)
local Make = require(script.Parent.Make)
local Path = require(script.Parent.Path)

local TV = {}
local SEG = 20
local AHEAD, BEHIND = 5, 1
local HALF = Balance.TRACK_HALF

type View = { item: Track.Item, node: any, rig: Rig.Rig?, model: Model?, kind: string, x: number?, faded: boolean? }
type Chunk = { folder: Folder, items: { View }, index: number }
local chunks: { [number]: Chunk } = {}
local views: { [number]: View } = {}
local seedNow: number, introNow = 0, false

-- Высота моделей в studs. Чего нет в списке, ставится в исходном размере.
local HEIGHT: { [string]: number } = { rock_big = 11, rock = 6 }
local MODEL: { [string]: string } = { rock_big = "rock" }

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

local function build(index: number): Chunk
	local folder = Instance.new("Folder")
	folder.Name = "Chunk" .. index
	local from = index * Track.CHUNK
	local z = Zones.list[Zones.indexAt(math.max(0, from + 60))]
	local rand = Track.rng(index * 131 + 7)
	local items = if index >= 0 then Track.chunk(seedNow, index, introNow) else {}
	local gaps = {}
	for _, item in items do
		if item.kind == "gap" then
			table.insert(gaps, { item.d, item.d + (item.move :: number) })
		end
	end
	local dark = z.ground:Lerp(Color3.new(0, 0, 0), 0.055)
	for i = 0, Track.CHUNK / SEG - 1 do
		local mid = from + (i + 0.5) * SEG
		local at = Path.frame(mid)
		local hole = false
		for _, g in gaps do
			hole = hole or (mid > g[1] and mid < g[2])
		end
		local even = i % 2 == 0
		if not hole then
			local road = Make.part(Vector3.new(HALF * 2 + 2, 5, SEG + 1.4), at * CFrame.new(0, -2.5, 0), if even then z.ground else dark, folder)
			studs(road, if even then z.ground else dark)
			for side = -1, 1, 2 do
				Make.part(Vector3.new(3.4, 3.6, SEG + 1.2), at * CFrame.new(side * (HALF + 2.2), -0.4, 0), if even then z.edge else Color3.new(1, 1, 1), folder)
			end
		end
		for side = -1, 1, 2 do
			Make.part(Vector3.new(150, 6, SEG + 3), at * CFrame.new(side * (HALF + 78), -5.4, 0), if even then z.side else z.side:Lerp(z.ground, 0.12), folder).CastShadow = false
		end
	end
	-- Декор: ближний ряд плотный, дальний крупнее.
	for i = 1, 9 do
		for side = -1, 1, 2 do
			if rand() < 0.86 then
				local id = z.scenery[1 + math.floor(rand() * #z.scenery)]
				local far = i % 3 == 0
				local x = side * (HALF + (if far then 62 + rand() * 45 else 13 + rand() * 26))
				local d = from + (i - rand()) * Track.CHUNK / 9
				local grow = (if far then 1.9 else 1) * (0.85 + rand() * 0.45)
				local model = MODEL[id] or id
				local source = (ReplicatedStorage:WaitForChild("Models")):FindFirstChild(model)
				local base = HEIGHT[id] or (if source then (source:GetAttribute("Size") :: Vector3).Y else 8)
				Rig.static(model, base * grow, Path.frame(d, x, -2.6) * CFrame.Angles(0, rand() * 6.28, 0), nil, folder)
			end
		end
	end
	-- Ворота на границе зоны.
	for zi, zone in Zones.list do
		if zi > 1 and zone.start >= from and zone.start < from + Track.CHUNK then
			Rig.static("gate_arch", 34, Path.frame(zone.start, 0, -1), { Main = zone.edge:ToHex(), Second = zone.side:ToHex() }, folder)
		end
	end

	local chunk: Chunk = { folder = folder, items = {}, index = index }
	for _, item in items do
		local at = Path.frame(item.d, item.x, item.y)
		local view: View = { item = item, node = nil, kind = item.kind }
		if item.kind == "coin" then
			view.rig = Rig.new("coin", 3.4)
		elseif item.kind == "egg" then
			local egg = Eggs.eggs[Eggs.forZone(item.zone)]
			view.rig = Rig.new("egg", 6, { Main = egg.shell, Accent = egg.spot })
			local beam = Make.part(Vector3.new(90, 3.4, 3.4), at * CFrame.new(0, 42, 0) * CFrame.Angles(0, 0, math.pi / 2), Color3.fromHex(egg.spot), folder, Enum.Material.Neon, Enum.PartType.Cylinder)
			beam.Transparency = 0.72
			beam.CastShadow = false
			view.node = beam
			Make.emitter(beam, { color = Color3.fromHex(egg.shell), size = 1.6, life = 1.4, speed = 3, rate = 14 })
		elseif item.kind == "block" then
			local id = item.model :: string
			view.model = Rig.static(MODEL[id] or id, HEIGHT[id], at * CFrame.new(0, -0.4, 0) * CFrame.Angles(0, (item.id % 7) * 0.9, 0), nil, folder)
		elseif item.kind == "roller" then
			view.rig = Rig.new(MODEL[item.model :: string] or item.model :: string, 10)
			view.x = 0
		elseif item.kind == "boost" then
			local pad = Make.part(Vector3.new(12, 0.6, 16), at * CFrame.new(0, 0.2, 0), Color3.fromHex("1B4DFF"), folder)
			view.node = pad
			for k = -1, 1 do
				for side = -1, 1, 2 do
					Make.part(Vector3.new(6.4, 0.5, 1.7), at * CFrame.new(side * 2.4, 0.5, k * 4.6 + 1) * CFrame.Angles(0, -side * 0.7, 0), Color3.fromHex("5CFFF2"), pad, Enum.Material.Neon)
				end
			end
		elseif item.kind == "ramp" then
			-- Клин поднимается по ходу движения.
			local ramp = Make.wedge(Vector3.new(HALF * 2, 6, 18), at * CFrame.new(0, 2.8, -6) * CFrame.Angles(0, math.pi, 0), z.edge, folder)
			for k = -2, 2 do
				Make.wedge(Vector3.new(4, 6.3, 18.2), ramp.CFrame * CFrame.new(k * 10.5, 0, 0), Color3.new(1, 1, 1), folder)
			end
		elseif item.kind == "gap" then
			local len = item.move :: number
			local pool = Make.part(Vector3.new(HALF * 2 + 8, 1, len + 14), Path.frame(item.d + len / 2, 0, -16), z.edge:Lerp(Color3.new(1, 1, 1), 0.25), folder, Enum.Material.Neon)
			pool.CastShadow = false
		end
		table.insert(chunk.items, view)
		views[item.id] = view
	end
	folder.Parent = Rig.root
	return chunk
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
	TV.clear()
	seedNow, introNow = seed, intro
	for i = -1, AHEAD - 1 do
		chunks[i] = build(i)
	end
end

-- Предмет собран или разбит: вид исчезает, возвращается место для эффекта.
function TV.take(id: number): CFrame?
	local view = views[id]
	if not view then
		return nil
	end
	local at = if view.rig then view.rig:node("Body") elseif view.model then view.model:GetPivot() elseif view.node then view.node.CFrame else nil
	if view.kind == "coin" or view.kind == "egg" or view.kind == "block" or view.kind == "roller" then
		drop(view)
		if view.kind == "egg" and view.node then
			view.node:Destroy()
		end
	end
	return at
end

function TV.update(d: number, t: number)
	local here = math.floor(d / Track.CHUNK)
	for index, chunk in chunks do
		if index < here - BEHIND or index > here + AHEAD then
			remove(chunk)
			break
		end
	end
	-- Не больше одного нового куска за кадр.
	for i = here, here + AHEAD do
		if not chunks[i] then
			chunks[i] = build(i)
			break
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
				if rig then
					if view.kind == "coin" then
						rig:place(Path.frame(item.d, item.x, item.y + 0.4 * math.sin(t * 3 + item.d)) * CFrame.Angles(0, t * 3.4 + item.d * 0.05, 0))
					elseif view.kind == "egg" then
						rig:place(Path.frame(item.d, item.x, item.y + 1 + math.sin(t * 2.4)) * CFrame.Angles(0.12 * math.sin(t * 5), t * 1.8, 0))
					else
						local x = Sim.itemX(item, t)
						rig:place(Path.frame(item.d, x, 4.6) * CFrame.Angles(0, 0, -x / 5) * CFrame.new(0, -5, 0))
					end
				end
			end
		end
	end
end

return TV
