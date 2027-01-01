--!strict
-- Момент для окна «Вдвоём»: кусок настоящего заезда, снятый целиком (tapes/Duo…, собирает tools/ui/duotape.py), идёт живыми моделями в самом мире,
-- далеко от лагеря: тот же свет, тени и снег, что в игре. Дорога, сани, звери и люди стоят по записи, между кадрами кубическая кривая,
-- поэтому на 30 и на 144 кадрах ход одинаково ровный. Камера тоже из записи, сглаженная.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")
local Shared = ReplicatedStorage:WaitForChild("Shared")
local Models = ReplicatedStorage:WaitForChild("Models")
local Palettes = require(Shared:WaitForChild("Palettes")) :: { [string]: string }
local Zones = require(Shared:WaitForChild("Zones"))
local Fx = require(script.Parent.Fx)
local Make = require(script.Parent.Make)
local Rig = require(script.Parent.Rig)

local Film = {}
Film.__index = Film
local V3, CF = Vector3.new, CFrame.new
local FPS = 30
local HIDE = CF(0, -300, 0) -- под землёй сцены: гора высотой 166, на -70 её вершина торчала из дороги белым клином
Film.NAMES = { "invite", "throw", "bat", "swap", "save" }
Film.FILES = { invite = "DuoInvite", throw = "DuoThrow", bat = "DuoBat", swap = "DuoSwap", save = "DuoSave" } :: { [string]: string }

---------------------------------------------------------------------------
-- Плёнка
---------------------------------------------------------------------------
-- Дорожка: кадры, значения и касательные. У поворота четвёртое число лежит отдельно.
type Line = { at: { number }, v: { Vector3 }, m: { Vector3 }, w: { number }?, n: { number }?, i: number }
local code = {}
for i = 1, 64 do
	code[string.byte("ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789+/", i)] = i - 1
end
local function open(text: string, rest: () -> ()): buffer
	local n = #text // 4
	local out = buffer.create(n * 3 + 3)
	for i = 0, n - 1 do
		local a, b, c, d = string.byte(text, i * 4 + 1, i * 4 + 4)
		local v = code[a] * 262144 + code[b] * 4096 + (code[c] or 0) * 64 + (code[d] or 0)
		buffer.writeu8(out, i * 3, v // 65536)
		buffer.writeu8(out, i * 3 + 1, v // 256 % 256)
		buffer.writeu8(out, i * 3 + 2, v % 256)
		if i % 1000 == 999 then
			rest()
		end
	end
	return out
end
local function slopes(t: { number }, v: { any }): { any }
	local m, n = {}, #v
	for i = 1, n do
		local a, b = math.max(1, i - 1), math.min(n, i + 1)
		m[i] = if a == b then v[i] * 0 else (v[b] - v[a]) / (t[b] - t[a])
	end
	return m
end
local function reader(b: buffer)
	local at = 0
	local r = {}
	function r.u8(): number
		at += 1
		return buffer.readu8(b, at - 1)
	end
	function r.u16(): number
		at += 2
		return buffer.readu16(b, at - 2)
	end
	function r.f(): number
		at += 4
		return buffer.readf32(b, at - 4)
	end
	function r.v(): Vector3
		return V3(r.f(), r.f(), r.f())
	end
	function r.s(): string
		local n = r.u8()
		at += n
		return buffer.readstring(b, at - n, n)
	end
	function r.color(): Color3
		return Color3.fromRGB(r.u8(), r.u8(), r.u8())
	end
	function r.short(): Vector3
		at += 6
		return V3(buffer.readi16(b, at - 6), buffer.readi16(b, at - 4), buffer.readi16(b, at - 2))
	end
	local function frames(): { number }
		local t = {}
		for i = 1, r.u8() do
			t[i] = r.u8()
		end
		return t
	end
	function r.turn(): Line
		local t, v, w = frames(), {}, {}
		for i = 1, #t do
			local q = r.short() / 32767
			local k = math.sqrt(math.max(0, 1 - q:Dot(q)))
			if i > 1 and q:Dot(v[i - 1]) + k * w[i - 1] < 0 then
				q, k = -q, -k -- соседние кадры на одной полусфере
			end
			v[i], w[i] = q, k
		end
		return { at = t, v = v, m = slopes(t, v), w = w, n = slopes(t, w), i = 1 }
	end
	function r.move(unit: number?): Line
		local t, v = frames(), {}
		for i = 1, #t do
			v[i] = r.short() / (unit or 128)
		end
		return { at = t, v = v, m = slopes(t, v), i = 1 }
	end
	return r
end
-- Доли соседних ключей в кадре t. Идём почти всегда вперёд, поэтому место в списке помним.
local function part(l: Line, t: number): (number, number, number, number, number)
	local at, i = l.at, l.i
	if at[i] > t then
		i = 1
	end
	while i < #at - 1 and at[i + 1] <= t do
		i += 1
	end
	l.i = i
	local h = at[i + 1] - at[i]
	local u = math.clamp((t - at[i]) / h, 0, 1)
	local u2, u3 = u * u, u * u * u
	return i, 2 * u3 - 3 * u2 + 1, (u3 - 2 * u2 + u) * h, 3 * u2 - 2 * u3, (u3 - u2) * h
end
local function spot(l: Line, t: number): Vector3
	local v, m = l.v, l.m
	if #v == 1 then
		return v[1]
	end
	local i, a, b, c, d = part(l, t)
	return v[i] * a + m[i] * b + v[i + 1] * c + m[i + 1] * d
end
local function turn(l: Line, t: number): CFrame
	local v, m, w, n = l.v, l.m, l.w :: { number }, l.n :: { number }
	if #v == 1 then
		local q = v[1]
		return CF(0, 0, 0, q.X, q.Y, q.Z, w[1])
	end
	local i, a, b, c, d = part(l, t)
	local q = v[i] * a + m[i] * b + v[i + 1] * c + m[i + 1] * d
	local k = w[i] * a + n[i] * b + w[i + 1] * c + n[i + 1] * d
	local long = math.sqrt(q:Dot(q) + k * k)
	return CF(0, 0, 0, q.X / long, q.Y / long, q.Z / long, k / long)
end

---------------------------------------------------------------------------
-- Сборка
---------------------------------------------------------------------------
-- Родитель каждой детали человека, по порядку записи: таз, грудь, голова, руки, ноги.
local UP = { 0, 1, 2, 2, 4, 5, 2, 7, 8, 1, 10, 11, 1, 13, 14 }
local SHAPES = { b = Enum.PartType.Block, c = Enum.PartType.Cylinder, o = Enum.PartType.Ball, w = Enum.PartType.Wedge, k = Enum.PartType.CornerWedge } :: { [string]: Enum.PartType }

local function file(name: string): string
	return require(script.Parent:WaitForChild("tapes"):WaitForChild(Film.FILES[name])) :: any
end
-- Деталь сцены: из набора («m:модель/часть», t: своим цветом без раскраски) или простая форма.
-- Возвращает и модель, в которой детали лежать.
local function piece(bank: { [string]: Model }, world: Model, kind: string, size: Vector3, color: Color3): (BasePart, Instance)
	local mark, id, name = string.match(kind, "^([mt]):([^/]+)/(.+)$")
	if id and Rig.known(id) then
		bank[id] = bank[id] or Rig.static(id, nil, HIDE)
		local found = bank[id]:FindFirstChild(name :: string)
		if found then
			local p = found:Clone() :: any
			p.Size, p.Color = size, color
			if mark == "t" and p:IsA("MeshPart") then
				p.TextureID = ""
			end
			local group = world:FindFirstChild(id)
			if not group then
				group = Instance.new("Model");
				(group :: Instance).Name, (group :: Instance).Parent = id, world
			end
			return p, group :: Instance
		end
	end
	return Make.part(size, HIDE, color, nil :: any, nil, SHAPES[kind] or Enum.PartType.Block), world
end

-- Что должно быть скачано, чтобы момент вышел сразу резким: модели и их раскраска.
function Film.art(name: string): { Instance }
	local r = reader(open(file(name), function() end))
	local seen, list: { Instance } = {}, {}
	for _, id in Film.models(r) do
		local model = Models:FindFirstChild(id)
		if not seen[id] then
			seen[id] = true
			if model then
				table.insert(list, model)
			end
			local skin = Palettes[id .. ":normal"]
			if skin then
				local d = Instance.new("Decal")
				d.Texture = skin
				table.insert(list, d)
			end
		end
	end
	return list
end
-- Список моделей лежит в начале плёнки.
function Film.models(r: any): { string }
	local list = {}
	for i = 1, r.u16() do
		list[i] = r.s()
	end
	return list
end

-- home: куда класть, place: где в мире стоит сцена. breathe зовётся между тяжёлыми шагами: момент строится, пока игрок занят другим.
function Film.new(name: string, home: Instance, place: CFrame, breathe: (() -> ())?): any
	local rest = breathe or function() end
	local r = reader(open(file(name), rest))
	rest()
	Film.models(r)
	local self: any = setmetatable({ name = name, place = place, beasts = {}, men = {}, live = {}, puffs = {}, sorts = {}, next = 1, parts = {}, spots = {} }, Film)
	local world = Instance.new("Model")
	world.Name = "DuoFilm"
	local bank: { [string]: Model } = {}
	self.last, self.run, self.world = r.f(), r.f(), r.f()
	self.long = self.last / FPS
	self.way, self.eye, self.turn, self.fov = r.move(), r.move(), r.turn(), r.move()
	for _ = 1, r.u8() do
		local id, look, scale, from, to = r.s(), r.s(), r.f(), r.u8(), r.u8()
		local rig = Rig.new(id, nil, nil, nil, look)
		rig.direct = true
		rig:resize(scale / rig.scale)
		rig.model.Parent = world
		local b = { rig = rig, from = from, to = to, on = true, move = r.move(), turn = r.turn(), bones = {} }
		for i = 1, r.u8() do
			if i % 12 == 0 then
				rest()
			end
			local bone, line = r.s(), r.turn()
			local at0 = rig.index[bone]
			local node = at0 and rig.nodes[at0].bone
			if node then
				node.Transform = turn(line, 0)
				if #line.at > 1 then
					table.insert(b.bones, { node, line })
				end
			end
		end
		table.insert(self.beasts, b)
		rest()
	end
	for _ = 1, r.u8() do
		local m: any = { parts = {}, a = {}, b = {}, limbs = {} }
		for i = 1, #UP do
			local size, a, b = r.v(), r.v(), r.v()
			local p = Make.part(size, HIDE, r.color(), world)
			if i == 3 then
				p.Name = "SnowHead" -- круглая голова с лицом, как у игроков
				local mesh = Instance.new("SpecialMesh")
				mesh.MeshType, mesh.Scale, mesh.Parent = Enum.MeshType.Head, Vector3.one * 1.05, p
				local face = Instance.new("Decal")
				face.Texture, face.Face, face.Parent = "rbxasset://textures/face.png", Enum.NormalId.Front, p
			end
			m.parts[i], m.a[i], m.b[i] = p, CF(a), CF(-b)
		end
		m.move, m.turn = r.move(), r.turn()
		for i = 2, #UP do
			m.limbs[i] = r.turn()
		end
		table.insert(self.men, m)
		rest()
	end
	self.sled = { move = r.move(), turn = r.turn() }
	local names = {}
	for i = 1, r.u16() do
		names[i] = r.s()
	end
	local function one(): (BasePart, Vector3, number, Instance)
		local kind, color, alpha = names[r.u16() + 1], r.color(), r.u8() / 255
		local size = r.v()
		local p, group = piece(bank, world, kind, size, color)
		if p.Transparency < 1 then
			p.Transparency = alpha
		end
		p.CastShadow = size.Magnitude > 1.2 and alpha < 0.5
		return p, size, alpha, group
	end
	for i = 1, r.u16() do
		local p, _, _, group = one()
		local at, q = r.v(), r.short() / 32767
		p.CFrame = place * CF(at.X, at.Y, at.Z, q.X, q.Y, q.Z, math.sqrt(math.max(0, 1 - q:Dot(q))))
		p.Parent = group
		if i % 6 == 0 then
			rest()
		end
	end
	for i = 1, r.u16() do
		local p, size, alpha, group = one()
		local l: any = { part = p, size = size, alpha = alpha, at = r.u8(), from = r.u8(), to = r.u8(), base = CF(r.v()) }
		local flags = r.u8() -- что меняется: место, поворот, размер, видимость
		if flags % 2 == 1 then
			l.move = r.move(64)
		end
		if flags // 2 % 2 == 1 then
			l.turn = r.turn()
		else
			local q = r.short() / 32767
			l.base *= CF(0, 0, 0, q.X, q.Y, q.Z, math.sqrt(math.max(0, 1 - q:Dot(q))))
		end
		l.grow = if flags // 4 % 2 == 1 then r.move(16000) else nil
		l.fade = if flags // 8 % 2 == 1 then r.move(16000) else nil
		l.still = not l.move and not l.turn
		p.CFrame, p.Parent = place * HIDE, group
		table.insert(self.live, l)
		if i % 6 == 0 then
			rest()
		end
	end
	for i = 1, r.u8() do
		local count, a, b = r.u8(), r.color(), r.color()
		local o: any = { color = a, color2 = b, size = r.f(), life = r.f(), speed = r.f(), spread = r.f(), gravity = r.f(), drag = r.f(), glow = r.f(), smoke = r.f() > 0.5 }
		local up = r.v()
		self.sorts[i] = { count, o, CFrame.lookAlong(Vector3.zero, if math.abs(up.Y) > 0.99 then V3(0, 0, -1) else up:Cross(V3(0, 1, 0)).Unit, up) }
	end
	for i = 1, r.u16() do
		self.puffs[i] = { r.u8(), r.u8() + 1, r.v() }
	end
	self.sounds, self.nextSound = {}, 1
	for i = 1, r.u16() do
		self.sounds[i] = { r.u8(), r.s(), r.f(), r.f() }
	end
	for _, model in bank do
		model:Destroy()
	end
	self.model, self.home = world, home
	self:step(0)
	return self
end

-- Ставит момент в мир и убирает: рисуется только тот, что на экране.
function Film.show(self: any, on: boolean)
	self.model.Parent = if on then self.home else nil
end

-- Свет места: тот же, что в заезде по этому миру.
function Film.light(self: any): any
	local z = Zones.list[self.world]
	return { clock = z.clock, sky = z.sky, fog = z.fog, density = if z.clock > 18.5 or z.clock < 5 then 0.2 else 0.27 }
end

-- Момент на секунде clock. Возвращает камеру и угол.
function Film.step(self: any, clock: number): (CFrame, number)
	local t = math.clamp(clock * FPS, 0, self.last)
	local place: CFrame = self.place
	local way = place * CF(spot(self.way, t) * 4)
	for _, b in self.beasts do
		if t < b.from or t > b.to then -- его ещё или уже нет
			if b.on then
				b.on, b.rig.skin.CFrame = false, place * HIDE
			end
			continue
		end
		b.on = true
		b.rig.skin.CFrame = way * CF(spot(b.move, t)) * turn(b.turn, t)
		for _, row in b.bones do
			row[1].Transform = turn(row[2], t)
		end
	end
	local parts, spots = self.parts, self.spots
	table.clear(parts)
	table.clear(spots)
	local hang: { CFrame } = { way, way * CF(spot(self.sled.move, t)) * turn(self.sled.turn, t) }
	for _, m in self.men do
		local first = #hang
		for i, up in UP do
			local cf = if up == 0 then way * CF(spot(m.move, t)) * turn(m.turn, t) else hang[first + up] * m.a[i] * turn(m.limbs[i], t) * m.b[i]
			hang[first + i] = cf
			table.insert(parts, m.parts[i])
			table.insert(spots, cf)
		end
	end
	for _, l in self.live do
		local on = t >= l.from and t <= l.to
		if on then
			if not (l.on and l.still and l.at == 0) then
				local q = t - l.from
				local rel: CFrame = l.base
				if l.move then
					rel += spot(l.move, q)
				end
				if l.turn then
					rel *= turn(l.turn, q)
				end
				table.insert(parts, l.part)
				table.insert(spots, (if l.at == 0 then place else hang[l.at]) * rel)
				if l.grow then
					l.part.Size = (l.size * spot(l.grow, q)):Max(V3(0.02, 0.02, 0.02))
				end
			end
			if l.fade then
				l.part.Transparency = 1 - (1 - l.alpha) * math.clamp(spot(l.fade, t - l.from).X, 0, 1)
			end
		elseif l.on then
			table.insert(parts, l.part)
			table.insert(spots, place * HIDE)
		end
		l.on = on
	end
	Workspace:BulkMoveTo(parts, spots, Enum.BulkMoveMode.FireCFrameChanged)
	return way * CF(spot(self.eye, t)) * turn(self.turn, t), spot(self.fov, t).X
end

-- Брызги и снег за время от прошлого вызова. rewind: момент начат заново.
function Film.spray(self: any, clock: number, rewind: boolean?)
	local t = clock * FPS
	if rewind then
		self.next, self.nextSound = 1, 1
	end
	while self.puffs[self.next] and self.puffs[self.next][1] <= t do
		local p = self.puffs[self.next]
		self.next += 1
		if t - p[1] < 4 then
			local s = self.sorts[p[2]]
			Fx.burst(self.place * CF(spot(self.way, p[1]) * 4) * CF(p[3]) * s[3], s[1], s[2])
		end
	end
end

-- Звуки за то же время: имя, высота, громкость.
function Film.heard(self: any, clock: number): { any }
	local list = {}
	while self.sounds[self.nextSound] and self.sounds[self.nextSound][1] <= clock * FPS do
		local one = self.sounds[self.nextSound]
		self.nextSound += 1
		if #list < 2 then
			table.insert(list, { one[2], one[3], one[4] })
		end
	end
	return list
end

function Film.destroy(self: any)
	self.model:Destroy()
end

return Film
