--!strict
-- Живые сцены окна «Вдвоём»: кусок трассы, сани, хранитель и двое игроков внутри ViewportFrame. Движение записано в настоящем
-- заезде (DuoTape, собирает tools/ui/duotape.py) и проигрывается по костям с переходом между кадрами, поэтому идёт так же ровно, как игра.
-- Мир стоит, едут звери и камера. За круг проезжается целое число одинаковых кусков дороги, поэтому возврата в начало не видно.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shared = ReplicatedStorage:WaitForChild("Shared")
local Models = ReplicatedStorage:WaitForChild("Models")
local Palettes = require(Shared:WaitForChild("Palettes")) :: { [string]: string }
local Zones = require(Shared:WaitForChild("Zones"))
local Make = require(script.Parent.Make)
local Rig = require(script.Parent.Rig)
local Tape = require(script.Parent.DuoTape)

local Film = {}
Film.__index = Film
local V3, CF, A = Vector3.new, CFrame.new, CFrame.Angles
local hex = Color3.fromHex
local HALF = 27 -- половина дороги
local FPS = 30
local AWAY = CF(0, -900, 0)
local WAVE = 9 -- кадров

-- world: какой мир. art: модели сцены сверх декора мира. bits: на сколько одинаковых кусков делится путь круга. from, to: где есть дорога, studs вперёд и назад от саней.
-- cam: ключи камеры { доля круга, глаз x y z, куда смотрит x y z, угол }, оси саней: x вправо, y вверх, z назад.
type Set = { world: number, art: { string }, bits: number, from: number, to: number, wave: boolean?, ash: boolean?, cam: { { number } } }
Film.SETS = {
	invite = { world = 1, art = { "yeti_king", "sled_husky", "snowball", "start_gate" }, bits = 1, wave = true, from = 120, to = 170, cam = { { 0, -15.5, 9.5, -9, 0, 9.6, 14, 60 }, { 0.7, -13, 9, -9, 2, 9.4, 18, 54 } } },
	bat = { world = 2, art = { "forest_leshy", "sled_moss", "snowball", "mate_pan", "mate_stump", "mate_dent" }, bits = 2, from = 20, to = 210, cam = { { 0, -12, 9, -9.5, 4, 9.9, 22, 53 } } },
	swap = { world = 3, art = { "crystal_dimetrodon", "sled_crystal", "snowball", "mate_pan", "hill_crystal_up", "hill_crystal_pit", "hill_crystal_land", "hill_crystal_seg" }, bits = 1, wave = true, from = 130, to = 130, cam = { { 0, 14, 9, -11, -1, 8, 7, 54 }, { 0.5, 14, 9, -11, -1, 8, 7, 54 }, { 0.72, 14.4, 9.6, -11.6, -1, 5.2, 7, 61 }, { 0.93, 14, 9, -11, -1, 8, 7, 54 } } },
	save = { world = 6, art = { "inferno_dragon", "sled_husky", "snowball", "mate_pan" }, bits = 1, wave = true, ash = true, from = 120, to = 170, cam = { { 0, -19, 20, -34, 3, 18, -2, 56 }, { 0.3, -14, 34, -18, 3, 33, 6, 45 }, { 0.94, -11, 35, -15, 3, 33, 6, 43 } } },
	throw = { world = 1, art = { "yeti_king", "sled_husky", "snowball" }, bits = 2, from = 20, to = 210, cam = { { 0, -12, 9, -9.5, 4, 9.9, 22, 53 }, { 0.62, -12.8, 9.6, -7.5, 6, 10.6, 28, 50 } } },
} :: { [string]: Set }

---------------------------------------------------------------------------
-- Плёнка: ключи по кадрам, между ними поворот и место переходят плавно
---------------------------------------------------------------------------
type Line = { at: { number }, cf: { CFrame }, i: number }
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
	function r.s(): string
		local n = r.u8()
		at += n
		return buffer.readstring(b, at - n, n)
	end
	function r.v(): Vector3
		at += 6
		return V3(buffer.readi16(b, at - 6), buffer.readi16(b, at - 4), buffer.readi16(b, at - 2))
	end
	local function line(make: (Vector3) -> CFrame): Line
		local frames, cf = {}, {}
		for i = 1, r.u8() do
			frames[i] = r.u8()
		end
		for i = 1, #frames do
			cf[i] = make(r.v())
		end
		return { at = frames, cf = cf, i = 1 }
	end
	function r.turn(): Line
		return line(function(v)
			v /= 32767
			return CF(0, 0, 0, v.X, v.Y, v.Z, math.sqrt(math.max(0, 1 - v:Dot(v))))
		end)
	end
	function r.move(): Line
		return line(function(v)
			return CF(v / 128)
		end)
	end
	return r
end
-- Значение дорожки в кадре t. Идём почти всегда вперёд, поэтому место в списке помним.
local function vec(t: { number }): Vector3
	return V3(t[1], t[2], t[3])
end
local function at(l: Line, t: number): CFrame
	local frames, i = l.at, l.i
	local n = #frames
	if n == 1 then
		return l.cf[1]
	end
	if frames[i] > t then
		i = 1
	end
	while i < n - 1 and frames[i + 1] <= t do
		i += 1
	end
	l.i = i
	return l.cf[i]:Lerp(l.cf[i + 1], math.clamp((t - frames[i]) / (frames[i + 1] - frames[i]), 0, 1))
end

---------------------------------------------------------------------------
-- Люди: пятнадцать деталей R15, шапка и шарф. Друг синий в красной шапке, каюр розовый в зелёной
---------------------------------------------------------------------------
local LOOKS = {
	{ coat = hex("1D74D8"), legs = hex("2B2B4A"), skin = hex("F5CD30"), hat = hex("E53935"), brim = hex("FFFFFF"), scarf = hex("FFC928") },
	{ coat = hex("E0489D"), legs = hex("3A2B5A"), skin = hex("FFD8A8"), hat = hex("17B8A6"), brim = hex("FFE082"), scarf = hex("FFFFFF") },
}
local WEAR: { any } = { -- к голове или груди, сдвиг, размер, цвет
	{ 3, V3(0, 0.55, 0), V3(1.34, 0.36, 1.34), "brim" }, { 3, V3(0, 0.86, 0), V3(1.2, 0.42, 1.2), "hat" }, { 3, V3(0, 1.18, 0), V3(0.88, 0.3, 0.88), "hat" }, { 3, V3(0, 1.5, 0), V3(0.5, 0.5, 0.5), "brim" },
	{ 2, V3(0, 0.92, 0), V3(1.46, 0.45, 1.32), "scarf" }, { 2, V3(0.42, 0.36, -0.56), V3(0.42, 1.15, 0.2), "scarf" },
}
type Man = { parts: { BasePart }, rel: { { CFrame } }, wear: { { any } }, root: { Line }, limbs: { Line }, look: number }
local function man(home: Instance, look: number, r: any): Man
	local c = LOOKS[look] :: any
	local self: any = { parts = {}, rel = {}, wear = {}, limbs = {}, look = look, root = { r.move(), r.turn() } }
	for i, row in Tape.body do
		local name = row[1]
		local leg = string.find(name, "Leg") or string.find(name, "Foot")
		local p = Make.part(vec(row[5]), AWAY, if name == "Head" then c.skin elseif leg then c.legs else c.coat, home)
		if name == "Head" then
			local face = Instance.new("Decal")
			face.Texture, face.Face, face.Parent = "rbxasset://textures/face.png", Enum.NormalId.Front, p
		end
		self.parts[i], self.rel[i] = p, { CF(vec(row[3])), CF(-vec(row[4])) }
		if i > 1 then
			self.limbs[i] = r.turn()
		end
	end
	for _, w in WEAR do
		table.insert(self.wear, { Make.part(w[3], AWAY, c[w[4]], home), w[1], CF(w[2]) })
	end
	return self
end
local function pose(m: Man, t: number, base: CFrame)
	local now: { CFrame } = {}
	for i, row in Tape.body do
		local cf = if i == 1 then base * at(m.root[1], t) * at(m.root[2], t) else now[row[2]] * m.rel[i][1] * at(m.limbs[i], t) * m.rel[i][2]
		now[i] = cf
		m.parts[i].CFrame = cf
	end
	for _, w in m.wear do
		w[1].CFrame = now[w[2]] * w[3]
	end
end

---------------------------------------------------------------------------
-- Кусок трассы: один и тот же каждые bit studs
---------------------------------------------------------------------------
-- Предмет мира без мелочи: в карточке её не видно, а каждая деталь стоит отдельной отрисовки. most: сколько самых крупных деталей оставить.
local function prop(id: string, tall: number?, at: CFrame, home: Instance, most: number)
	local model = Rig.static(id, tall, at, nil, home)
	local parts = model:GetChildren() :: { any }
	local function big(p: any): number
		return p.Size.X * p.Size.Y * p.Size.Z * (if string.find(p.Name, "^Body") or string.find(p.Name, "^Look") then 100 else 1)
	end
	table.sort(parts, function(a, b)
		return big(a) > big(b)
	end)
	local kept = {}
	for _, p in parts do -- светящаяся накладка лежит на своей детали и место не занимает
		local name = string.match(p.Name, "^(%w-)__") or p.Name
		if not kept[name] and most > 0 then
			kept[name] = true
			most -= 1
		end
		if not kept[name] or string.find(p.Name, "__Glow") and p.Size.Magnitude < 5 then
			p:Destroy()
		end
	end
end
local KINDS = { "a", "b", "a", "c", "b" }
local function road(home: Instance, z: Zones.Zone, bit: number, from: number, to: number, run: number, rest: () -> ())
	local long = run + from + to
	local mid = CF(0, 0, (to - from - run) / 2)
	local shore = z.side:Lerp(z.ground, 0.06)
	local deep = math.min(2000, long + 1600) -- земля до горизонта, иначе за концом дороги видно небо
	Make.part(V3(HALF * 2, 6, deep), mid * CF(0, -3, 0), z.ground, home)
	for side = -1, 1, 2 do
		Make.part(V3(2000, 6, deep), mid * CF(side * (HALF + 999), -5.4, 0), shore, home)
		Make.part(V3(1.6, 1.3, long), mid * CF(side * (HALF + 0.3), 0.1, 0), hex("FFFFFF"), home)
	end
	local walls, curbs = math.round(bit / 21), math.round(bit / 32)
	for k = -math.ceil((run + from) / bit), math.ceil(to / bit) do
		local dice = Random.new(7 + #z.id) -- у каждого куска одно и то же
		-- Кусок длинный, поэтому лишнее за краями дороги не ставится.
		local function put(id: string, tall: number?, x: number, y: number, d: number, turn: number, most: number)
			local at0 = k * bit + d
			if at0 < to and at0 > -run - from then
				prop(id, tall, CF(x, y, at0) * A(0, turn, 0), home, most)
			end
		end
		for side = -1, 1, 2 do
			rest()
			for i = 0, curbs - 1 do
				local at0 = k * bit + (i + 0.5) * bit / curbs
				if at0 < to and at0 > -run - from then
					Make.part(V3(1.75, 1.45, bit / curbs / 2), CF(side * (HALF + 0.3), 0.1, at0), z.edge, home)
				end
			end
			for i = 0, walls - 1 do
				put(z.id .. (if (i % 2 == 0) == (side > 0) then "_side" else "_side2"), nil, side * (HALF + 9.5), -2.4, (i + 0.5) * bit / walls, if side < 0 then 0 else math.pi, 2)
			end
			local count = math.round(bit / 19)
			for i = 1, count do
				local far = i % 3 == 0
				local id = z.id .. "_" .. KINDS[dice:NextInteger(1, if far then 3 else #KINDS)] -- вдали только большое
				put(id, Rig.tall(id) * (if far then 1.9 else 1) * dice:NextNumber(0.8, 1.2), side * (HALF + (if far then dice:NextNumber(48, 80) else dice:NextNumber(20, 36))), -2.6, (i - dice:NextNumber(0.2, 0.8)) * bit / count, dice:NextNumber(0, 6.28), if far then 3 else 5)
			end
		end
		for _ = 1, math.round(bit / 14) do -- светлые заплатки: по ним видна скорость
			local at0 = k * bit + dice:NextNumber(0, bit)
			local size = V3(dice:NextNumber(3, 8), 0.1, dice:NextNumber(5, 9))
			local x = dice:NextNumber(-20, 20)
			if at0 < to and at0 > -run - from then
				Make.part(size, CF(x, 0.02, at0), z.ground:Lerp(hex("FFFFFF"), 0.45), home)
			end
		end
	end
end

---------------------------------------------------------------------------
-- Сцена
---------------------------------------------------------------------------
-- Деталь из набора по имени «модель/часть». Приставка t: без раскраски, своим цветом.
local function piece(name: string, size: Vector3, color: Color3, home: Instance): BasePart
	local plain, id, part = string.match(name, "^(t?:?)([^/:]+)/(.+)$")
	local model = id and Rig.known(id) and Rig.static(id, nil, AWAY)
	local found = model and model:FindFirstChild(part :: string) :: BasePart?
	if model then
		for _, p in model:GetChildren() do
			if p ~= found then
				p:Destroy()
			end
		end
		model.Parent = home
	end
	local p = found or Make.part(size, AWAY, color, home)
	p.Size, p.Color = size, color
	if plain == "t:" and p:IsA("MeshPart") then
		p.TextureID = ""
	end
	return p
end
-- Что должно быть скачано, чтобы сцена вышла сразу резкой: модели и их раскраска.
function Film.art(name: string): { Instance }
	local set = Film.SETS[name]
	local id = Zones.list[set.world].id
	local names = table.clone(set.art)
	for _, tail in { "_a", "_b", "_c", "_side", "_side2" } do
		table.insert(names, id .. tail)
	end
	for _, extra in if set.world == 1 then { "mount_a", "mount_b" } else { id .. "_big" } do
		table.insert(names, extra)
	end
	local list: { Instance } = {}
	for _, one in names do
		local model = Models:FindFirstChild(one)
		if model then
			table.insert(list, model)
		end
		local skin = Palettes[one .. ":normal"]
		if skin then
			local d = Instance.new("Decal")
			d.Texture = skin
			table.insert(list, d)
		end
	end
	return list
end

-- breathe зовётся между тяжёлыми шагами: сцена строится, пока игрок едет.
function Film.new(name: string, view: ViewportFrame, breathe: (() -> ())?): any
	local rest = breathe or function() end
	local set = Film.SETS[name]
	local z = Zones.list[set.world]
	local r = reader(open(Tape.films[name], rest))
	rest()
	local self: any = setmetatable({ name = name, set = set, view = view, beasts = {}, men = {}, loose = {}, on = {}, disc = {} }, Film)
	local world = Instance.new("Model")
	self.long, self.run, self.way = r.f(), r.f(), r.move()
	for _ = 1, r.u8() do
		local id, look, scale = r.s(), r.s(), r.f()
		local rig = Rig.new(id, nil, nil, nil, look)
		rig.direct = true
		rig:resize(scale / rig.scale)
		rig.model.Parent = world
		local b = { rig = rig, move = r.move(), turn = r.turn(), bones = {} }
		for i = 1, r.u8() do
			if i % 12 == 0 then
				rest()
			end
			local bone, line = r.s(), r.turn()
			local at0 = rig.index[bone]
			local node = at0 and rig.nodes[at0].bone
			if node then
				if #line.at == 1 then
					node.Transform = line.cf[1] -- почти не двигается: ставится один раз
				else
					table.insert(b.bones, { node, line })
				end
			end
		end
		b.disc = Make.part(V3(0.12, rig.size.Z * 0.8, rig.size.X * 0.7), AWAY, z.ground:Lerp(z.edge, 0.45), world, nil, Enum.PartType.Cylinder)
		b.disc.Transparency = 0.5
		table.insert(self.beasts, b)
		rest()
	end
	for _ = 1, r.u8() do
		table.insert(self.men, man(world, r.u8(), r))
	end
	rest()
	-- Сани: все детали держатся за корпус.
	local id, deep = r.s(), r.f() -- deep: длина корпуса в заезде
	local own = Rig.static(id, nil, CFrame.identity, nil, world)
	local scale = deep / (own:FindFirstChild("Body__Skin") :: BasePart).Size.Z
	own:Destroy()
	local sled = Rig.static(id, Rig.tall(id) * scale, CFrame.identity, nil, world)
	local body = sled:FindFirstChild("Body__Skin") :: BasePart
	self.sled = { move = r.move(), turn = r.turn(), parts = {}, rel = {} }
	for _, p in sled:GetChildren() do
		if p:IsA("BasePart") then
			table.insert(self.sled.parts, p :: any)
			table.insert(self.sled.rel, body.CFrame:ToObjectSpace(p.CFrame) :: any)
		end
	end
	for i = 1, r.u16() do
		local kind = r.s()
		local color = Color3.fromRGB(r.u8(), r.u8(), r.u8())
		local size = V3(r.f(), r.f(), r.f())
		local from, to = r.u8(), r.u8()
		local part = piece(kind, size, color, world)
		self.loose[i] = { part = part, size = size, from = from, to = to, move = r.move(), turn = r.turn(), grow = r.move() }
		if i % 8 == 0 then
			rest()
		end
	end
	for _ = 1, r.u8() do
		local kind = r.s()
		local color = Color3.fromRGB(r.u8(), r.u8(), r.u8())
		local p = piece(kind, V3(r.f(), r.f(), r.f()), color, world)
		p.CFrame = CF(r.f(), r.f(), r.f(), r.f(), r.f(), r.f(), r.f())
	end
	rest()
	-- Снежная волна закрывает камеру на стыке круга: в этот миг сцена начинается заново.
	self.wave = {}
	if set.wave then
		for i = 0, 19 do
			local x, y = i % 5 - 2, i // 5 - 1.5
			local size = V3(3.3, 3.1, 2.4) * (1 + 0.16 * math.sin(i * 2.4))
			local tone = (i * 7 % 5) / 4
			local color = if set.ash then hex("4A3236"):Lerp(hex("8C5A4C"), tone) else z.ground:Lerp(hex("FFFFFF"), 0.35 + 0.3 * tone) -- в лаве летит пепел
			local part = piece("t:snowball/Body__Skin", size, color, world)
			table.insert(self.wave, { part, V3(x * 1.62 + 0.3 * math.sin(i * 1.7), y * 1.35 + 0.25 * math.cos(i * 2.3), -4 - i * 3 % 4 * 0.3), i })
		end
	end
	self.bit = if set.wave then 128 else self.run / set.bits
	-- Даль: горы, вулканы и большие деревья, тоже одни и те же каждые bit studs.
	local dice, high = Random.new(5), if set.world == 1 then 105 else 80
	local where = {}
	for i = 1, math.round(self.bit / 45) do
		where[i] = { if i % 2 == 0 then 1 else -1, dice:NextNumber(150, 290), (i - dice:NextNumber(0.3, 0.7)) * 45, dice:NextNumber(0.8, 1.2), dice:NextNumber(0, 6) }
	end
	for k = -math.ceil(self.run / self.bit) - 1, math.ceil(560 / self.bit) do
		rest()
		for i, f in where do
			local big = if set.world ~= 1 then z.id .. "_big" elseif i % 3 == 0 then "mount_b" else "mount_a"
			prop(big, high * f[4], CF(f[1] * f[2], -6, k * self.bit + f[3]) * A(0, f[5], 0), world, 3)
		end
	end
	road(world, z, self.bit, set.from, set.to, self.run, rest)
	rest()
	local camera = Instance.new("Camera")
	camera.Parent = view
	view.CurrentCamera, self.camera = camera, camera
	view.Ambient, view.LightColor, view.LightDirection = z.fog:Lerp(Color3.fromRGB(205, 200, 200), 0.75), Color3.new(1, 1, 1), V3(0.6, -1, -0.35)
	view.BackgroundColor3, view.BackgroundTransparency = z.sky, 0
	world.Parent = view
	self.world = world
	self:step(0)
	return self
end

-- Камера: плавный ход по ключам, круг замкнут.
local function lens(keys: { { number } }, u: number): (Vector3, Vector3, number)
	local n = #keys
	local i = n
	for k = 1, n do
		if keys[k][1] <= u then
			i = k
		end
	end
	local a, b = keys[i], keys[i % n + 1]
	local span = (b[1] - a[1]) % 1
	local k = if span > 0 then math.clamp(((u - a[1]) % 1) / span, 0, 1) else 0
	k = k * k * (3 - 2 * k)
	local function mix(j: number): Vector3
		return V3(a[j], a[j + 1], a[j + 2]):Lerp(V3(b[j], b[j + 1], b[j + 2]), k)
	end
	return mix(2), mix(5), a[8] + (b[8] - a[8]) * k
end

-- Сцена на секунде clock от начала показа.
function Film.step(self: any, clock: number)
	local t = clock * FPS % self.long
	local way = at(self.way, t).Position * 4
	local base = CF(0, 0, way.Z)
	for _, b in self.beasts do
		local root = base * at(b.move, t) * at(b.turn, t)
		b.rig.skin.CFrame = root
		b.disc.CFrame = CF(root.X, 0.1, root.Z) * A(0, 0, math.pi / 2)
		for _, row in b.bones do
			row[1].Transform = at(row[2], t)
		end
	end
	for _, m in self.men do
		pose(m, t, base)
	end
	local body = base * at(self.sled.move, t) * at(self.sled.turn, t)
	for i, p in self.sled.parts do
		p.CFrame = body * self.sled.rel[i]
	end
	for i, l in self.loose do
		if t >= l.from and t <= l.to then
			local q = t - l.from
			l.part.Size = l.size * math.max(0.02, at(l.grow, q).X / 8)
			l.part.CFrame = base * at(l.move, q) * at(l.turn, q)
			self.on[i] = true
		elseif self.on[i] then
			self.on[i] = nil
			l.part.CFrame = AWAY
		end
	end
	local eye, look, fov = lens(self.set.cam, t / self.long)
	local lens0 = CF(way) * CFrame.lookAt(eye, look)
	self.camera.CFrame, self.camera.FieldOfView = lens0, fov
	-- Волна налетает снизу слева за WAVE кадров до конца, в начале круга улетает вправо вверх.
	local left = self.long - t
	local again = clock * FPS >= self.long -- окно открылось: первый показ начинается чистым кадром, без волны
	local wide = math.tan(math.rad(fov / 2)) / math.tan(math.rad(25))
	for _, w in self.wave do
		local lag = w[3] % 5 * 0.09 + w[3] // 5 * 0.05
		local u = if left < WAVE then math.clamp((WAVE - left) / WAVE * 1.5 - lag, 0, 1) - 1 elseif t < WAVE and again then math.clamp(t / WAVE * 1.5 - lag, 0, 1) else 1
		if u >= 1 or u <= -1 then
			w[1].CFrame = AWAY
		else
			local ease = math.sign(u) * math.abs(u) ^ 1.25 -- круче нельзя: экран закрыт целиком не дольше 4 кадров из 30, иначе похоже на поломку
			w[1].CFrame = lens0 * CF((w[2] + V3(9, 5.5, 0) * ease) * V3(wide, wide, 1)) * A(w[3], w[3] * 2 + u * 2, u)
		end
	end
end

function Film.destroy(self: any)
	self.world:Destroy()
	self.camera:Destroy()
end

return Film
