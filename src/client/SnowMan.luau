--!strict
-- Снеговик вместо игрока: вырастает из снега, качается, машет руками, катится от пинка и рассыпается.
-- Голова настоящая: копия головы игрока с его лицом. Ведро и морковка садятся на неё.
local Fx = require(script.Parent.Fx)
local Rig = require(script.Parent.Rig)

local Man = {}
Man.__index = Man
local V3, A = Vector3.new, CFrame.Angles
local sin, cos, pi, exp, min, max, clamp = math.sin, math.cos, math.pi, math.exp, math.min, math.max, math.clamp
local WHITE, SHADE = Color3.fromHex("F6FAFF"), Color3.fromHex("C2DCF8")
local NECK = 4.3 -- высота шеи у модели
local TURNS = 2 -- оборотов за один пинок
Man.ROLL = 1.3 -- сколько катится, с: Rules.ROLL_TIME

export type Man = typeof(setmetatable({} :: {
	rig: Rig.Rig, head: BasePart?, headAt: number, k: number, t: number, base: CFrame,
	tilt: Vector2, speed: Vector2, -- наклон и его скорость: пружина
	roll: number?, way: Vector3, struggle: number, mash: number,
}, Man))

local function back(u: number): number -- с перелётом в конце
	u = clamp(u, 0, 1) - 1
	return 1 + 2.3 * u * u * u + 1.3 * u * u
end

-- Комок остаётся в своей модели: убирают его вместе с ней (gone).
-- id: другой ком, size тогда во сколько раз он больше своей модели.
local function lump(size: number, at: CFrame, id: string?): BasePart
	local part = Rig.static(id or "snowball", if id then nil else size, at, nil, Rig.root):FindFirstChildWhichIsA("BasePart", true) :: BasePart
	if id then
		part.Size *= size
	end
	part.CastShadow = false
	return part
end
local function gone(part: BasePart)
	if part.Parent and part.Parent ~= Rig.root then
		(part.Parent :: Instance):Destroy()
	end
end
Man.gone, Man.lump = gone, lump

-- Куски снега: летят, один раз отскакивают и тают.
type Bit = { part: BasePart, at: Vector3, v: Vector3, spin: Vector3, rot: CFrame, floor: number, t: number, life: number, size: Vector3, rel: CFrame, pull: number }
local bits: { Bit } = {}
local function toss(part: BasePart, at: Vector3, v: Vector3, floor: number, life: number, pull: number?)
	table.insert(bits, { part = part, at = at, v = v, spin = V3(math.random() - 0.5, math.random() - 0.5, math.random() - 0.5) * 16, rot = part.CFrame.Rotation, floor = floor, t = 0, life = life, size = part.Size, rel = CFrame.identity, pull = pull or 90 })
end
function Man.chunks(at: Vector3, count: number, power: number, size: number, floor: number, tint: ((BasePart) -> ())?, pull: number?, ids: { string }?)
	for i = 1, count do
		local a = (i + math.random() * 0.7) / count * 2 * pi
		local part = lump(size * (0.5 + math.random() * 0.7), CFrame.new(at) * A(math.random() * 6, math.random() * 6, 0), ids and ids[1 + i % #ids])
		if tint then
			tint(part)
		end
		local out = V3(cos(a), 0, sin(a))
		toss(part, at + out * 0.6, out * power * (0.5 + math.random() * 0.6) + V3(0, power * (0.7 + math.random() * 0.6), 0), floor, 0.8 + math.random() * 0.5, pull)
	end
end
function Man.update(dt: number)
	for i = #bits, 1, -1 do
		local b = bits[i]
		b.t += dt
		b.v -= V3(0, b.pull * dt, 0)
		b.at += b.v * dt
		local low = b.floor + b.size.Y * 0.32
		if b.at.Y < low then
			b.at = V3(b.at.X, low, b.at.Z)
			b.v = V3(b.v.X * 0.45, if b.v.Y < -14 then -b.v.Y * 0.32 else 0, b.v.Z * 0.45)
			b.spin *= 0.4
		end
		b.rot = A(b.spin.X * dt, b.spin.Y * dt, b.spin.Z * dt) * b.rot
		local left = clamp((b.life - b.t) / 0.28, 0, 1)
		if left <= 0 or not b.part.Parent then
			gone(b.part)
			table.remove(bits, i)
		else
			b.part.Size = b.size * max(left, 0.02)
			b.part.CFrame = CFrame.new(b.at) * b.rot
		end
	end
end
-- Снежное облачко с крошкой.
function Man.puff(at: Vector3, big: number)
	Fx.burst(CFrame.new(at), 8 + math.floor(6 * big), { color = WHITE, color2 = SHADE, size = 1.5 * big, life = 0.55, speed = 12 + 8 * big, smoke = true, gravity = 14 })
end

-- feet: место под ногами, лицом туда же, куда смотрел игрок.
function Man.new(char: Model, feet: CFrame): Man
	local source = char:FindFirstChild("Head") :: BasePart?
	local k, head = 1, nil :: BasePart?
	if source then
		k = clamp((feet:PointToObjectSpace(source.Position).Y - source.Size.Y * 0.42) / NECK, 0.7, 1.5)
		local was = source.Archivable
		source.Archivable = true
		local copy = source:Clone()
		source.Archivable = was
		for _, o in copy:GetDescendants() do
			if o:IsA("JointInstance") or o:IsA("Constraint") or o:IsA("WeldConstraint") or o:IsA("Attachment") or o:IsA("BillboardGui") or o:IsA("Sound") or o:IsA("BasePart") then
				o:Destroy()
			end
		end
		copy.Anchored, copy.CanCollide, copy.CanQuery, copy.CanTouch = true, false, false, false
		copy.LocalTransparencyModifier = 0
		copy.Name = "SnowHead"
		copy.Parent = Rig.root
		head = copy
	end
	local self = setmetatable({
		rig = Rig.new("snowman", Rig.tall("snowman") * k), head = head, headAt = 0, k = k, t = 0, base = feet,
		tilt = Vector2.zero, speed = Vector2.new(2.6, 1.4), roll = nil, way = V3(0, 0, -1), struggle = 0, mash = 0,
	}, Man) :: any
	self.headAt = NECK * k + (if head then head.Size.Y * 0.42 else 0)
	Man.puff(feet.Position + V3(0, 1, 0), 1.6)
	Man.chunks(feet.Position + V3(0, 0.6, 0), 7, 22, 1.1, feet.Position.Y)
	return self
end

-- Нажал прыжок: снеговик дёргается всем телом.
function Man.shake(self: Man)
	self.mash += 1
	self.struggle = 1
	self.speed += Vector2.new((math.random() - 0.5) * 3, if self.mash % 2 == 0 then 5.5 else -5.5)
	Man.puff(self.base * V3(0, 2.4 * self.k, 0), 0.6)
	Man.chunks(self.base * V3(0, 3 * self.k, 0), 2, 15, 0.6, self.base.Position.Y)
end
function Man.kick(self: Man, way: Vector3)
	self.roll, self.way = 0, way
	Man.puff(self.base * V3(0, 1.8, 0) - way * 1.6, 1)
	Man.chunks(self.base * V3(0, 1.6, 0) - way * 1.2, 5, 20, 0.8, self.base.Position.Y)
end
-- Как далеко он уже укатился, доля пути. Скорость гаснет ровно к концу.
function Man.done(t: number): number
	local u = clamp(t / Man.ROLL, 0, 1)
	return 1 - (1 - u) * (1 - u)
end

-- feet: где сейчас стоит игрок. Поворот остаётся тем, каким был.
function Man.step(self: Man, dt: number, feet: Vector3)
	self.t += dt
	local t, k = self.t, self.k
	self.base = self.base.Rotation + feet
	self.struggle *= exp(-dt * 3.5)
	-- Наклон живёт на пружине: толчки складываются и затухают сами.
	local n = max(1, math.ceil(dt / 0.012))
	for _ = 1, n do
		self.speed += (-self.tilt * 190 - self.speed * 8) * (dt / n)
		self.tilt += self.speed * (dt / n)
	end
	-- Раз в пару секунд игрок внутри сам пробует пошевелиться.
	local stir = max(self.struggle, 0.55 * max(0, sin(t * 2.4 - 1.2)) ^ 6)
	local lean = self.tilt + Vector2.new(0.035 * sin(t * 2.1) + 0.07 * stir * sin(t * 26), 0.05 * sin(t * 1.7 + 1) + 0.12 * stir * sin(t * 31))
	local up = -4.6 * k * (1 - back(t / 0.3))
	local spin = CFrame.identity
	local lift = 0
	local u = 0
	if self.roll then
		local now = self.roll + dt
		self.roll = now
		u = clamp(now / Man.ROLL, 0, 1)
		-- Кувырок вокруг середины тела. Лежащий длиннее стоячего, поэтому он приподнят ровно настолько, чтобы не уйти в снег.
		local axis = self.base:VectorToObjectSpace(V3(0, 1, 0):Cross(self.way))
		local angle = TURNS * 2 * pi * Man.done(now)
		local mid = V3(0, 2.6 * k, 0)
		local turn = CFrame.fromAxisAngle(axis.Unit, angle)
		local function low(y: number, r: number): number
			return (mid + turn * (V3(0, y, 0) - mid)).Y - r
		end
		lift = max(0, -min(low(2.1 * k, 2.1 * k), low(self.headAt + 0.9 * k, 1.15 * k)))
		-- Подскоки всё ниже.
		lift += 2.4 * math.abs(sin(pi * 2.5 * Man.done(now))) * (1 - u) ^ 1.3
		spin = CFrame.new(mid) * turn * CFrame.new(-mid)
		if u >= 1 then
			self.roll = nil
			local side = self.base:VectorToObjectSpace(self.way)
			self.speed += Vector2.new(side.Z, -side.X) * 4.2 -- встал и ещё качается по ходу
			Man.puff(feet + V3(0, 0.5, 0), 1)
		end
	end
	local at = self.base * CFrame.new(0, up + lift, 0) * spin * A(lean.X, 0, lean.Y)
	local rig = self.rig
	-- Руки: в покое чуть машут, а когда вырывается или катится, молотят вразнобой.
	local wild = max(stir, sin(pi * u))
	local slow, fast = 0.24 * sin(t * 3.1), 0.75 * sin(t * 27)
	rig:set("ArmL", 0.5 * wild * cos(t * 23), 0, 0.12 + slow * (1 - wild) + fast * wild)
	rig:set("ArmR", 0.5 * wild * sin(t * 25), 0, -0.12 + 0.24 * sin(t * 2.7 + 1) * (1 - wild) + 0.75 * sin(t * 29 + 1) * wild)
	-- Голова озирается с запаздыванием, при рывках трясётся.
	local look = A(0.06 * sin(t * 1.3) + 0.1 * wild * sin(t * 21), 0.38 * sin(t * 1.15) * (1 - wild) + 0.35 * wild * sin(t * 24), -lean.Y * 0.6)
	local neck = CFrame.new(0, self.headAt - (if self.head then self.head.Size.Y * 0.42 else 0), 0) * look
	local top, face = 0.5, 0.6
	if self.head then
		top, face = self.head.Size.Y * 0.5, self.head.Size.Z * 0.5
		self.head.CFrame = at * neck * CFrame.new(0, self.head.Size.Y * 0.42, 0)
	end
	-- Узлы модели считаются от своих точек: ведро от 5.1, морковка от нуля.
	local center = top / 0.5 * 0.42
	rig:shift("Nose", neck * CFrame.new(0, center - 0.06, -face * 0.92))
	rig:shift("Cap", CFrame.new(0, -5.1 * k, 0) * neck * CFrame.new(0, center + top * 0.86, 0) * A(-0.1 + 0.05 * sin(t * 1.3 - 0.5) + self.speed.X * 0.012, 0, 0.13 + self.speed.Y * 0.016))
	rig:place(at)
end

-- Рассыпался. Ведро улетает вверх, крутится и падает рядом.
function Man.burst(self: Man)
	local rig, base = self.rig, self.base
	local mid = base * V3(0, 2.6 * self.k, 0)
	Man.puff(mid, 1.8)
	Man.puff(base * V3(0, 1, 0), 1.4)
	Man.chunks(mid, 9, 26, 1.7, base.Position.Y)
	Man.chunks(base * V3(0, 4 * self.k, 0), 5, 19, 0.9, base.Position.Y)
	for _, name in { "Cap", "Nose" } do
		for _, part in rig.model:GetDescendants() do
			if part:IsA("BasePart") and string.match(part.Name, "^(%w-)__") == name then
				local box = Instance.new("Model")
				box.Name = rig.model.Name
				box.Parent = Rig.root
				part.Parent = box
				toss(part, part.Position, V3((math.random() - 0.5) * 16, if name == "Cap" then 42 else 24, (math.random() - 0.5) * 16), base.Position.Y, if name == "Cap" then 1.7 else 1.1)
			end
		end
	end
	Man.destroy(self)
end
function Man.destroy(self: Man)
	self.rig:destroy()
	if self.head then
		self.head:Destroy()
	end
end

-- Отметина: лепёшка снега на теле держится несколько секунд и отваливается.
local stuck: { { part: BasePart, on: BasePart, rel: CFrame, t: number, size: Vector3 } } = {}
function Man.stick(char: Model, from: Vector3, count: number, id: string?)
	local on: { BasePart } = {}
	for _, name in { "UpperTorso", "Head", "LowerTorso", "Torso", "RightUpperArm", "LeftUpperArm" } do
		local p = char:FindFirstChild(name) :: BasePart?
		if p then
			table.insert(on, p)
		end
	end
	for _ = 1, if #on > 0 then count else 0 do
		local body = on[math.random(#on)]
		local dir = body.CFrame:VectorToObjectSpace((from - body.Position).Unit)
		local s = body.Size / 2
		-- Точка на поверхности со стороны удара.
		local far = min(s.X / max(math.abs(dir.X), 0.01), s.Y / max(math.abs(dir.Y), 0.01), s.Z / max(math.abs(dir.Z), 0.01))
		local spot = dir * far
		spot = V3(clamp(spot.X + (math.random() - 0.5) * s.X, -s.X, s.X), clamp(spot.Y + (math.random() - 0.5) * s.Y, -s.Y, s.Y), clamp(spot.Z + (math.random() - 0.5) * s.Z, -s.Z, s.Z))
		local part = lump(0.75 + math.random() * 0.45, CFrame.identity, id)
		local size = part.Size * V3(1, 1, 0.5)
		table.insert(stuck, { part = part, on = body, rel = CFrame.lookAt(spot, spot + dir) * A(0, 0, math.random() * 6), t = 0, size = size })
	end
	while #stuck > 24 do
		gone(stuck[1].part)
		table.remove(stuck, 1)
	end
end
function Man.stuck(dt: number)
	for i = #stuck, 1, -1 do
		local s = stuck[i]
		s.t += dt
		if not s.on.Parent or s.t > 5.5 or s.on.LocalTransparencyModifier >= 1 then
			gone(s.part)
			table.remove(stuck, i)
		else
			local grow = min(1, s.t / 0.07)
			local melt = clamp((5.5 - s.t) / 0.9, 0, 1)
			s.part.Size = s.size * max(0.02, grow * melt)
			s.part.CFrame = s.on.CFrame * s.rel + V3(0, -(1 - melt) * 0.5, 0)
		end
	end
end

-- Снежок в полёте и в руке.
function Man.ball(size: number): BasePart
	local part = lump(size, CFrame.identity)
	part.CastShadow = true
	local a, b = Instance.new("Attachment"), Instance.new("Attachment")
	a.Position, b.Position = V3(0, size * 0.36, 0), V3(0, -size * 0.36, 0)
	a.Parent, b.Parent = part, part
	local trail = Instance.new("Trail")
	trail.Attachment0, trail.Attachment1 = a, b
	trail.Color = ColorSequence.new(Color3.new(1, 1, 1))
	trail.Transparency = NumberSequence.new(0.35, 1)
	trail.WidthScale = NumberSequence.new(1, 0.1)
	trail.Lifetime, trail.FaceCamera, trail.Enabled = 0.16, true, false
	trail.Parent = part
	return part
end

return Man
