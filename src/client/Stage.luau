--!strict
-- Сцена зверя для витрины: кусочек его мира, солнце за спиной, тень и искры внутри одного ViewportFrame.
-- hero: стоит на камне и раз в несколько секунд показывает себя. pull: тянет сани по бегущей дороге. face: по грудь, лицом к игроку.
-- ViewportFrame не рисует теней и частиц: тень это плоский круг, искры это настоящие осколки.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shared = ReplicatedStorage:WaitForChild("Shared")
local Zones = require(Shared:WaitForChild("Zones"))
local Packs = require(Shared:WaitForChild("Packs"))
local Ui = require(script.Parent.Ui)
local Rig = require(script.Parent.Rig)
local Party = require(script.Parent.Party)
local Animator = require(script.Parent.Animator)
local Harness = require(script.Parent.Harness)
local Make = require(script.Parent.Make)

local Stage = {}
Stage.__index = Stage
local V3, CF, A = Vector3.new, CFrame.new, CFrame.Angles
local hex = Color3.fromHex
local TALL = 10 -- рост зверя в сцене
local SHOW, PAUSE = 1.9, 5 -- сколько длится показ и через сколько он повторяется
local LOOP = 130 -- длина куска дороги, который ходит по кругу

export type Shot = "hero" | "pull" | "face"
-- at: где по ширине кадра стоит зверь (0..1), aspect: ширина кадра к высоте, near: во сколько раз ближе камера.
export type Opt = { shot: Shot, at: number?, aspect: number, near: number?, sled: string?, bare: boolean?, sink: number? }

local function disc(parent: Instance, at: CFrame, r: number, high: number, color: Color3, flat: boolean?): Part
	return Make.part(V3(high, r * 2, r * 2), at * A(0, 0, math.pi / 2), color, parent, if flat then Enum.Material.Neon else nil, Enum.PartType.Cylinder)
end

function Stage.new(parent: Instance, pos: UDim2, size: UDim2, pack: Packs.Pack, o: Opt): any
	local world = Zones.list[pack.world].id
	local view = Ui.new("ViewportFrame", {
		Name = "Stage", BackgroundColor3 = hex(pack.sky), BackgroundTransparency = if o.bare then 1 else 0, BorderSizePixel = 0, Position = pos, Size = size,
		Ambient = Color3.fromRGB(205, 200, 200), LightColor = Color3.new(1, 1, 1), LightDirection = V3(0.6, -1, 0.7),
	}, parent)
	local self: any = setmetatable({ view = view, pack = pack, shot = o.shot, t = 0, sparks = {}, belt = {}, was = 0 }, Stage)
	local box = Instance.new("Model")
	box.Name = "Set"
	box.Parent = view
	local rig = Party.petRig(pack.pet, "normal", TALL)
	rig.direct = true -- внутри ViewportFrame общая очередь перестановок не нужна
	rig.model.Parent = view
	self.rig = rig
	local h = rig.height
	local ground = hex(pack.ground)
	local function prop(name: string, tall: number, at: Vector3, yaw: number): Model?
		return if Rig.known(name) then Rig.static(name, tall, CF(at) * A(0, yaw, 0), nil, box) else nil
	end
	local cam = Instance.new("Camera")
	cam.FieldOfView = 26
	local aim, eye = Vector3.zero, Vector3.zAxis
	if o.shot == "pull" then
		-- Дорога идёт вдоль -Z. Камера сбоку и чуть спереди, предметы мира едут навстречу.
		self.pace = 46
		Make.part(V3(260, 2, 400), CF(0, -1.02, 0), ground, box)
		Make.part(V3(15, 0.1, 400), CF(0, 0, 0), ground:Lerp(Color3.new(1, 1, 1), 0.22), box)
		for i = 0, 1 do
			for k, row in { { "side", 9, 16, 0, 1.2 }, { "a", 20, 27, 30, 0.6 }, { "b", 17, 24, 62, 2.4 }, { "o1", 7, 17, 92, 0 }, { "c", 15, 30, 112, 3 }, { "big", 34, 58, 48, 1 } } :: { { any } } do
				local m = prop(`{world}_{row[1]}`, row[2], V3(row[3], 0, 0), row[5])
				if m then
					table.insert(self.belt, { m = m, z = row[4] + i * LOOP, home = m:GetPivot() })
				end
				if k > 1 and k % 2 == 0 then
					local s = prop(`{world}_bit1`, 2.4, V3(-11, 0, 0), k)
					if s then
						table.insert(self.belt, { m = s, z = row[4] + 20 + i * LOOP, home = s:GetPivot() })
					end
				end
			end
			for k = 0, 9 do -- красно-белый бортик: по нему видно скорость
				local bar = Make.part(V3(1, 0.8, LOOP / 10), CF(8, 0.3, 0), if k % 2 == 0 then Ui.C.red else Ui.WHITE, box)
				table.insert(self.belt, { m = bar, z = k * LOOP / 10 + i * LOOP, home = bar.CFrame })
			end
		end
		local sled = Rig.new(o.sled or pack.sled, 6.4)
		sled.direct = true
		sled.model.Parent = view
		self.sled = sled
		local _, tail = Party.ends(rig, pack.pet)
		self.front = CF(0, 0, -(tail + sled.size.Z / 2 + 1))
		self.ropes = {}
		for side = -1, 1, 2 do
			self.ropes[side] = Make.part(V3(0.32, 0.32, 1), CF(), Ui.C.red, box)
		end
		self.shade = disc(view, CF(0, 0.12, self.front.Z), h * 0.42, 0.06, Ui.INK)
		self.shade.Transparency = 0.6
		aim, eye = V3(0, h * 0.5, self.front.Z * 0.56), V3(-0.93, 0.17, -0.36)
	else
		-- Камень под лапами, земля до горизонта, солнце за спиной, крупные предметы мира по бокам.
		if not o.bare then
			disc(box, CF(0, -3, 0), 170, 3, ground)
			disc(box, CF(0, -1.4, 0), h * 1.25, 1.6, ground:Lerp(Color3.new(1, 1, 1), 0.12))
			local far = CFrame.lookAt(V3(34, h * 1.05, 62), V3(0, h * 0.7, 0))
			Make.part(V3(0.4, 37, 37), far * A(0, math.pi / 2, 0), hex(pack.sun), box, Enum.Material.Neon, Enum.PartType.Cylinder)
			for _, row in { { "a", 15, 24, 20, 2 }, { "b", 11, 19, 6, 4 }, { "o1", 6, 15, 12, 2.4 }, { "c", 15, 40, 30, 1 }, { "big", 34, 72, 50, 2.6 }, { "b", 15, 28, 48, 1 }, { "bit1", 2.4, 9, -4, 1 } } :: { { any } } do
				prop(`{world}_{row[1]}`, row[2], V3(row[3], if math.abs(row[3]) < 12 and row[4] < 9 then -0.6 else -1.6, row[4]), row[5])
			end
		end
		self.shade = disc(view, CF(0, -0.52, 0), h * 0.4, 0.1, Ui.INK)
		self.shade.Transparency = if o.bare then 1 else 0.62
		if o.shot == "face" then
			aim, eye = V3(0, h * 0.56, 0), V3(-0.34, 0.05, -1)
		else
			aim, eye = V3(0, h * 0.56, 0), V3(-0.5, 0.05, -0.87)
		end
	end
	-- Искры его мира: осколки, которые медленно поднимаются.
	for i = 1, if o.bare then 0 else 14 do
		local s = Make.shard(V3(0.34, 0.5, 0.34) * (0.7 + i % 4 * 0.25), CF(), if i % 3 == 0 then Ui.WHITE else hex(pack.sun), view, true)
		self.sparks[i] = { p = s, x = math.sin(i * 2.4) * 12 + (if o.shot == "hero" then 9 else 0), z = math.cos(i * 1.7) * 7 - 3, y = i / 14, v = 0.05 + i % 5 * 0.012 }
	end
	local dir = (eye :: any).Unit
	local far = (if o.shot == "pull" then 36 elseif o.shot == "face" then 32 else 33) / (o.near or 1)
	local base = CFrame.lookAt(aim + dir * far, aim)
	local wide = 2 * far * math.tan(math.rad(cam.FieldOfView / 2)) * o.aspect
	cam.CFrame = base * CF((0.5 - (o.at or 0.5)) * wide, (o.sink or 0) * h, 0)
	cam.Parent = view
	view.CurrentCamera = cam
	self.lens = cam.CFrame
	for _ = 1, 24 do
		self:update(1 / 30)
	end
	self.t = 0
	return self
end

-- Показать себя сейчас: на открытии окна и по нажатию.
function Stage.show(self: any)
	self.t = 0
	self.was = 0
end

function Stage.update(self: any, dt: number)
	self.t += dt
	local t, rig = self.t, self.rig
	if self.shot == "pull" then
		self.road = ((self.road or 0) + dt * self.pace) % LOOP
		Animator.step(rig, dt, self.front, "run", self.pace)
		local bob = math.sin(t * 11) * 0.12
		self.sled:place(CF(0, 0.1 + bob, 0) * A(math.sin(t * 7) * 0.012, 0, math.sin(t * 3) * 0.02))
		for _, o in self.belt do
			local z = (o.z + self.road) % (LOOP * 2) - LOOP * 1.2
			local at = CF(0, 0, z) * o.home
			if o.m:IsA("Model") then
				o.m:PivotTo(at)
			else
				o.m.CFrame = at
			end
		end
		local ring = Harness[rig.id]
		local chest = rig:node(if ring then ring[1] else "Body")
		for side, rope in self.ropes do
			local a, b = (chest * CF(side * rig.size.X * 0.1, 0, 0)).Position, V3(side * 1.4, 1.3 + bob, -self.sled.size.Z / 2 + 0.6)
			rope.Size = V3(0.32, 0.32, (b - a).Magnitude)
			rope.CFrame = CFrame.lookAt((a + b) / 2, b)
		end
	else
		local beat = t % PAUSE
		local on = beat < SHOW
		Animator.step(rig, dt, CF(0, -0.45, 0) * A(0, math.sin(t * 0.7) * 0.14, 0), if on then "joy" else "idle", 0)
		-- Камера чуть подаётся вперёд на показе и мягко возвращается.
		local push = if on then math.sin(beat / SHOW * math.pi) ^ 2 else 0
		;(self.view.CurrentCamera :: Camera).CFrame = self.lens * CF(0, 0, -push * 1.6)
	end
	for _, s in self.sparks do
		s.y = (s.y + s.v * dt) % 1
		local x = if self.shot == "pull" then s.x * 0.8 else s.x
		s.p.CFrame = CF(x + math.sin(t + s.z) * 0.8, s.y * 17, s.z) * A(t * s.v * 20, t, 0)
		s.p.Transparency = if s.y > 0.85 then (s.y - 0.85) / 0.15 else 0
	end
end

function Stage.destroy(self: any)
	self.rig:destroy()
	if self.sled then
		self.sled:destroy()
	end
	self.view:Destroy()
end

return Stage
