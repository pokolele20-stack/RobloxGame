--!strict
-- Собирает модель из ReplicatedStorage.Models в скелет из жёстких узлов и двигает её кодом.
-- Все части всех моделей за кадр двигает один BulkMoveTo (Rig.flush).
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Models = ReplicatedStorage:WaitForChild("Models")

type Node = { name: string, parent: number?, offset: CFrame, parts: { BasePart }, rel: { CFrame }, rot: CFrame, world: CFrame }
export type Rig = {
	id: string, model: Model, nodes: { Node }, index: { [string]: number }, scale: number, height: number, size: Vector3,
	has: (Rig, string) -> boolean,
	set: (Rig, string, number, number?, number?) -> (),
	place: (Rig, CFrame) -> (),
	node: (Rig, string) -> CFrame,
	part: (Rig, string) -> BasePart?,
	destroy: (Rig) -> (),
	anim: any, tint: any,
	direct: boolean?, -- модель внутри ViewportFrame: BulkMoveTo её не двигает
}

local Rig = {}
Rig.__index = Rig

local moveParts: { BasePart } = {}
local moveFrames: { CFrame } = {}

local ROOT = Workspace:FindFirstChild("Live") or Instance.new("Folder")
ROOT.Name = "Live"
ROOT.Parent = Workspace
Rig.root = ROOT

function Rig.exists(id: string): boolean
	return Models:FindFirstChild(id) ~= nil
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

-- height: нужный рост в studs (по вертикали модели). nil — исходный размер.
function Rig.new(id: string, height: number?, colors: { [string]: string }?, mutation: string?): Rig
	local source = Models:FindFirstChild(id)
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

function Rig.place(self: Rig, root: CFrame)
	for _, node in self.nodes do
		local base = if node.parent then self.nodes[node.parent].world else root
		local world = base * node.offset * node.rot
		node.world = world
		for i, part in node.parts do
			if self.direct then
				part.CFrame = world * node.rel[i]
			else
				table.insert(moveParts, part)
				table.insert(moveFrames, world * node.rel[i])
			end
		end
	end
	if #self.tint > 0 then
		local t = os.clock() * 0.25
		for i, part in self.tint do
			part.Color = Color3.fromHSV((t + i * 0.07) % 1, 0.62, 1)
		end
	end
end

function Rig.node(self: Rig, name: string): CFrame
	local i = self.index[name]
	return if i then self.nodes[i].world else self.nodes[1].world
end

function Rig.part(self: Rig, name: string): BasePart?
	local i = self.index[name]
	return if i then self.nodes[i].parts[1] else self.nodes[1].parts[1]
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
	model.Parent = parent or ROOT
	return model
end

return Rig
