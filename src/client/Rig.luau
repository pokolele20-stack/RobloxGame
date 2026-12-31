--!strict
-- Собирает модель из ReplicatedStorage.Models в скелет из жёстких узлов и двигает её кодом.
-- Все части всех моделей за кадр двигает один BulkMoveTo (Rig.flush).
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")
local ContentProvider = game:GetService("ContentProvider")

local Models = ReplicatedStorage:WaitForChild("Models")
local Ground = require(ReplicatedStorage.Shared.Ground)
local Palettes = require(ReplicatedStorage.Shared.Palettes) :: { [string]: string }

-- put: что записано в кость, last: поворот, из которого это посчитано.
type Node = { name: string, parent: number?, offset: CFrame, parts: { BasePart }, rel: { CFrame }, rot: CFrame, world: CFrame, bone: Bone?, base: CFrame?, back: CFrame?, put: CFrame?, last: CFrame?, home: Vector3?, own: any }
export type Rig = {
	id: string, model: Model, nodes: { Node }, index: { [string]: number }, scale: number, height: number, size: Vector3,
	has: (Rig, string) -> boolean,
	set: (Rig, string, number, number?, number?) -> (),
	shift: (Rig, string, CFrame) -> (),
	place: (Rig, CFrame) -> (),
	node: (Rig, string) -> CFrame,
	part: (Rig, string) -> BasePart?,
	resize: (Rig, number) -> (),
	destroy: (Rig) -> (),
	anim: any, tint: any, full: Vector3?, gait: string?, ground: any, skin: BasePart?, rest: CFrame?, -- skin: корень зверя со скелетом
	aurora: boolean?, -- сияющий окрас: свет переливается медленно
	direct: boolean?, -- модель внутри ViewportFrame: BulkMoveTo её не двигает
	at: CFrame?, pace: number?, -- точка на земле под зверем и скорость бега: за них держится сияние ступени (Aura)
	deck: { high: number, half: number, tail: number }?, -- зверь бежит на дорожке: высота полотна, половина ширины дорожки, сколько полотна за точкой зверя
	stood: CFrame?, -- куда кости поставлены последний раз
	root: CFrame?, -- где стоит: чужих зверей между пересчётами костей двигают целиком
}

local Rig = {}
Rig.__index = Rig

local moveParts: { BasePart } = {}
local moveFrames: { CFrame } = {}
Rig.moveParts, Rig.moveFrames = moveParts, moveFrames -- сюда же кладёт свои части Alive

local ROOT = Workspace:FindFirstChild("Live") or Instance.new("Folder")
ROOT.Name = "Live"
ROOT.Parent = Workspace
Rig.root = ROOT

function Rig.exists(id: string): boolean
	return Models:FindFirstChild(id) ~= nil
end

-- Сетка и краски грузятся заранее: первая встреча посреди заезда не роняет кадр.
local warmed: { [string]: boolean } = {}
function Rig.warm(id: string, mutation: string?)
	if warmed[id] then
		return
	end
	warmed[id] = true
	local source = Models:FindFirstChild(id)
	if source then
		task.spawn(pcall, function()
			ContentProvider:PreloadAsync({ source :: any, Palettes[id .. ":" .. (mutation or "normal")] })
		end)
	end
end

-- Рост зверя, при котором его наибольший размер (с поправкой на длину и ширину) равен reach: длинные и низкие не выходят великанами.
function Rig.heightFor(id: string, reach: number, wide: number?): number
	local source = Models:FindFirstChild(id)
	local full = source and source:GetAttribute("Size") :: Vector3?
	if not source or not full then
		return reach
	end
	local size = (source:GetAttribute("Core") :: Vector3?) or full
	local height = reach * size.Y / math.max(size.Y, size.Z * 0.6, size.X * 0.75)
	-- wide: сколько места по ширине, вместе с крыльями и рогами.
	return if wide then math.min(height, size.Y * wide / full.X) else height
end

-- Рост предмета, каким он вылеплен.
function Rig.tall(id: string): number
	local source = Models:FindFirstChild(id)
	return if source then (source:GetAttribute("Size") :: Vector3).Y else 8
end

-- Тело без крыльев и хвоста, каким оно вылеплено.
function Rig.core(id: string): Vector3
	local source = Models:FindFirstChild(id)
	return source and ((source:GetAttribute("Core") or source:GetAttribute("Size")) :: Vector3) or Vector3.one * 5
end

-- Запасная фигура, если модели ещё нет в сборке.
local function placeholder(id: string): Model
	local model = Instance.new("Model")
	model.Name = id
	local part = Instance.new("Part")
	part.Name = "Body__Main"
	part.Size = Vector3.new(4, 5, 4)
	part.CFrame = CFrame.new(0, 2.5, 0)
	part.Anchored, part.CanCollide, part.CanQuery, part.CanTouch = true, false, false, false
	part.Material = Enum.Material.SmoothPlastic
	part.TopSurface, part.BottomSurface = Enum.SurfaceType.Smooth, Enum.SurfaceType.Smooth
	part.Parent = model
	model:SetAttribute("Size", part.Size)
	model:SetAttribute("P_Body", Vector3.zero)
	return model
end

local function paint(part: BasePart, slot: string, colors: { [string]: string }?, mutation: string?)
	local hex = colors and colors[slot]
	if hex then
		part.Color = Color3.fromHex(hex)
	end
	if slot == "Eye" or slot == "White" or not mutation or mutation == "normal" then
		return
	end
	local _, _, v = part.Color:ToHSV()
	if mutation == "gold" then
		part.Color = Color3.fromHSV(0.125, if v > 0.92 then 0.35 else 0.85, math.max(0.55, v))
		part.Reflectance = 0.28
	elseif mutation == "ice" then
		part.Color = Color3.fromHSV(0.53, if v > 0.92 then 0.1 else 0.45, math.max(0.72, v))
		part.Reflectance = 0.2
		part.Transparency = 0.12
	elseif mutation == "rainbow" then
		part.Reflectance = 0.12
	end
end

local GLOW = { gold = "FFE27A", ice = "9FF4FF" }
-- Сияющий окрас: свет на звере медленно переливается, как небо. Глаза стоят на месте.
local SHEEN = { Color3.fromHex("8AFFDC"), Color3.fromHex("8FB8FF"), Color3.fromHex("FFA6EE"), Color3.fromHex("C79BFF") }
local function sheen(t: number): Color3
	local i = math.floor(t % #SHEEN)
	return SHEEN[i + 1]:Lerp(SHEEN[(i + 1) % #SHEEN + 1], t % 1)
end

-- Место кости в мире и её поворот нужны редко (голова, грудь, пара лап), поэтому считаются, только когда их спросят.
-- Место всегда то, каким было при последней постановке зверя, даже если кость с тех пор повернули.
local LAZY = { __index = function(node: any, key: string): any
	if key == "rot" then
		local rot = node.base * node.put * node.back
		node.rot, node.last = rot, rot
		return rot
	elseif key == "world" then
		local own = node.own
		local last = rawget(node, "last") or node.rot
		local world = (if node.parent then own.nodes[node.parent].world else own.stood) * node.offset * last
		node.world = world
		return world
	end
	return nil
end }

-- Поворот r (углы x, y, z) сразу в кость. Кости всех моделей лежат одинаково, поэтому оси переставляются без умножений.
local ZXY = Enum.RotationOrder.ZXY
function Rig.bend(node: any, r: Vector3, order: Enum.RotationOrder?)
	local put = CFrame.fromEulerAngles(r.X, r.Z, -r.Y, order or ZXY)
	node.put, node.rot, node.last = put, nil, nil
	node.bone.Transform = put
end

-- Веко большеглазого: k от 0 до 1. Глаз смотрит чуть вбок, и веко идёт вокруг его оси, а не вокруг оси головы.
Rig.LIDS = { walrus_pup = { 2.0, 0.35 } } :: { [string]: { number } } -- на сколько опускается, на сколько глаз повёрнут наружу
function Rig.lid(id: string, side: string, k: number): Vector3
	local way = Rig.LIDS[id]
	local out = if side == "L" then way[2] else -way[2]
	local x, y, z = (CFrame.Angles(0, out, 0) * CFrame.Angles(-way[1] * k, 0, 0) * CFrame.Angles(0, -out, 0)):ToEulerAnglesYXZ()
	return Vector3.new(x, y, z)
end

-- Зверь со скелетом: узлы это кости, цвет сетки берётся из палитры look:mutation.
local function skinned(source: Model, height: number?, colors: { [string]: string }?, mutation: string?, look: string?): Rig
	local model = source:Clone()
	local full = model:GetAttribute("Size") :: Vector3
	local size = (model:GetAttribute("Core") or full) :: Vector3 -- рост и место в упряжке по телу, крылья и хвосты сверх того
	local scale = if height then height / size.Y else 1
	model:ScaleTo(scale)
	local root = model.PrimaryPart :: BasePart
	local self: any = setmetatable({ id = source.Name, model = model, nodes = {}, index = {}, scale = scale, height = size.Y * scale, size = size * scale, full = full * scale, gait = model:GetAttribute("Gait"), ground = Ground[source.Name], anim = {}, tint = {}, skin = root, rest = root.CFrame }, Rig)
	local function walk(parent: Instance, at: number?)
		for _, bone in parent:GetChildren() do
			if bone:IsA("Bone") then
				local world = bone.WorldCFrame
				local base = if at then self.nodes[at].home else Vector3.zero
				table.insert(self.nodes, setmetatable({ name = bone.Name, parent = at, offset = CFrame.new(world.Position - base), home = world.Position, parts = {}, rel = {}, rot = CFrame.identity, world = CFrame.identity, bone = bone, base = world.Rotation, back = world.Rotation:Inverse(), own = self } :: any, LAZY))
				self.index[bone.Name] = #self.nodes
				walk(bone, #self.nodes)
			end
		end
	end
	walk(root)
	for _, part in model:GetDescendants() do
		if part:IsA("MeshPart") then
			if part.Name == "Skin" then
				local key = (look or source.Name) .. ":"
				part.TextureID = Palettes[key .. (mutation or "normal")] or Palettes[key .. "normal"] or ""
				table.insert(self.nodes[1].parts, 1, part)
				if mutation == "gold" or mutation == "ice" then
					part.Reflectance = 0.15
				end
			else
				local hex = GLOW[mutation or ""] or (colors and colors[part.Name])
				if hex then
					part.Color = Color3.fromHex(hex)
				end
				if mutation == "radiant" and part.Name == "GlowEye" then
					part.Color = Color3.fromHex("FFF6FF")
				elseif mutation == "rainbow" or mutation == "radiant" then
					self.aurora = mutation == "radiant"
					table.insert(self.tint, part)
				end
			end
		end
	end
	model:SetAttribute("Look", (look or source.Name) .. ":" .. (mutation or "normal"))
	model.Parent = ROOT
	return self
end

-- height: нужный рост в studs (по вертикали модели). nil — исходный размер. look: ключ палитры, у питомцев это их id.
function Rig.new(id: string, height: number?, colors: { [string]: string }?, mutation: string?, look: string?): Rig
	local source = Models:FindFirstChild(id)
	if source and source:GetAttribute("Skin") then
		return skinned(source :: Model, height, colors, mutation, look)
	end
	local model = if source then source:Clone() :: Model else placeholder(id)
	local size = model:GetAttribute("Size") :: Vector3
	local scale = if height then height / size.Y else 1
	local self: any = setmetatable({ id = id, model = model, nodes = {}, index = {}, scale = scale, height = size.Y * scale, size = size * scale, anim = {} }, Rig)

	local pivots: { [string]: Vector3 } = {}
	for name, value in model:GetAttributes() do
		if string.sub(name, 1, 2) == "P_" then
			pivots[string.sub(name, 3)] = value :: Vector3
		end
	end
	-- Родители раньше детей.
	local function add(name: string): number
		if self.index[name] then
			return self.index[name]
		end
		local parentName = model:GetAttribute("U_" .. name) :: string?
		local parent = if parentName and pivots[parentName] then add(parentName) else nil
		local base = if parent then pivots[parentName :: string] else Vector3.zero
		table.insert(self.nodes, { name = name, parent = parent, offset = CFrame.new((pivots[name] - base) * scale), parts = {}, rel = {}, rot = CFrame.identity, world = CFrame.identity })
		self.index[name] = #self.nodes
		return #self.nodes
	end
	for name in pivots do
		add(name)
	end
	self.tint = {}
	for _, part in model:GetChildren() do
		if part:IsA("BasePart") then
			local nodeName, slot = string.match(part.Name, "^(%w-)__(%w+)")
			local node = self.nodes[self.index[nodeName or "Body"] or 1]
			local rest = part.CFrame
			local pivot = pivots[node.name]
			table.insert(node.parts, part)
			table.insert(node.rel, CFrame.new((rest.Position - pivot) * scale) * rest.Rotation)
			part.Size *= scale
			paint(part, slot or "Main", colors, mutation)
			if mutation == "rainbow" and slot ~= "Eye" and slot ~= "White" then
				table.insert(self.tint, part)
			end
		end
	end
	model.Parent = ROOT
	return self
end

-- Меняет размер зверя со скелетом на ходу (k: во сколько раз против нынешнего). Мерки тела растут вместе с ним.
local function stretch(t: { [any]: any }, k: number, keys: { string })
	for _, key in keys do
		t[key] = t[key] and t[key] * k
	end
end
function Rig.resize(self: any, k: number)
	stretch(self, k, { "scale", "height", "size", "full" })
	if not self.rest then -- без скелета: ком, яйцо
		for _, node in self.nodes do
			node.offset = CFrame.new(node.offset.Position * k)
			for i, part in node.parts do
				part.Size *= k
				node.rel[i] = CFrame.new(node.rel[i].Position * k) * node.rel[i].Rotation
			end
		end
		return
	end
	self.model:ScaleTo(self.model:GetScale() * k)
	self.rest = CFrame.new(self.rest.Position * k) * self.rest.Rotation
	for _, node in self.nodes do
		local _ = node.world -- прежний размер: место считается до того, как кость отодвинется
	end
	for _, node in self.nodes do
		node.offset = CFrame.new(node.offset.Position * k)
		node.home *= k
	end
	local b = self.anim.b
	if b then
		for _, l in b.legs do
			stretch(l, k, { "h", "a", "toe", "heel", "room", "l1", "l2", "len", "up", "r1", "r2" })
		end
		for _, g in b.low do
			g.far *= k
			for i, p in g.q do
				g.q[i] = p * k
			end
		end
	end
end

function Rig.has(self: Rig, name: string): boolean
	return self.index[name] ~= nil
end

-- Поворот узла в радианах вокруг его точки: x наклон, y поворот, z завал.
function Rig.set(self: Rig, name: string, x: number, y: number?, z: number?)
	local i = self.index[name]
	if i then
		self.nodes[i].rot = CFrame.fromEulerAnglesYXZ(x, y or 0, z or 0)
	end
end

-- Сдвиг узла: полотно дорожки, качающийся предмет.
function Rig.shift(self: Rig, name: string, by: CFrame)
	local i = self.index[name]
	if i then
		self.nodes[i].rot = by
	end
end

function Rig.place(self: Rig, root: CFrame)
	self.root = root
	local skin = self.skin
	if skin then
		local at = root * (self.rest :: CFrame)
		if self.direct then
			skin.CFrame = at
		else
			table.insert(moveParts, skin)
			table.insert(moveFrames, at)
		end
	end
	if self.rest then
		-- У зверя со скелетом сетку двигают кости.
		self.stood = root
		for _, node in self.nodes :: { any } do
			local rot = rawget(node, "rot")
			if rot and node.last ~= rot then
				node.last = rot
				node.put = node.back * rot * node.base
				node.bone.Transform = node.put
			end
			node.world = nil
		end
	else
		for _, node in self.nodes do
			local world = (if node.parent then self.nodes[node.parent].world else root) * node.offset * node.rot
			node.world = world
			for i, rel in node.rel do
				if self.direct then
					node.parts[i].CFrame = world * rel
				else
					table.insert(moveParts, node.parts[i])
					table.insert(moveFrames, world * rel)
				end
			end
		end
	end
	if #self.tint > 0 then
		local t = os.clock() * 0.25
		for i, part in self.tint do
			part.Color = if self.aurora then sheen(t * 2.4 + i * 0.9) else Color3.fromHSV((t + i * 0.07) % 1, 0.62, 1)
		end
	end
end

function Rig.node(self: Rig, name: string): CFrame
	local i = self.index[name]
	return if i then self.nodes[i].world else self.nodes[1].world
end

function Rig.part(self: Rig, name: string): BasePart?
	local i = self.index[name]
	return i and self.nodes[i].parts[1] or self.nodes[1].parts[1]
end

function Rig.destroy(self: Rig)
	self.model:Destroy()
end

function Rig.flush()
	if #moveParts > 0 then
		Workspace:BulkMoveTo(moveParts, moveFrames, Enum.BulkMoveMode.FireCFrameChanged)
		table.clear(moveParts)
		table.clear(moveFrames)
	end
end

-- Неподвижная модель (декор, препятствие): без скелета, просто поставить.
function Rig.known(id: string): boolean
	return Models:FindFirstChild(id) ~= nil
end

function Rig.static(id: string, height: number?, at: CFrame, colors: { [string]: string }?, parent: Instance?): Model
	local source = Models:FindFirstChild(id)
	local model = if source then source:Clone() :: Model else placeholder(id)
	local size = model:GetAttribute("Size") :: Vector3
	local scale = if height then height / size.Y else 1
	for _, part in model:GetChildren() do
		if part:IsA("BasePart") then
			local _, slot = string.match(part.Name, "^(%w-)__(%w+)")
			paint(part, slot or "Main", colors, nil)
			local rest = part.CFrame
			part.Size *= scale
			part.CFrame = at * CFrame.new(rest.Position * scale) * rest.Rotation
		end
	end
	model.WorldPivot = at
	model.Parent = parent or ROOT
	return model
end

return Rig
