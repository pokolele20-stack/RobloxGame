--!nonstrict
-- Мелочь сцен у вещей: еда, бублик, капли, язык, брызги. Живёт, пока идёт сцена, и убирается вместе с ней. Места в осях сцены (Kit), высота от снега.
--   local b = Bits.new(k)
--   b:put("ball", 0.9, "7A4A2B", function(t) return место, размер end)     nil: предмета сейчас нет
--   b:fly(from, to, a, z, up, t)              где предмет, брошенный в a и пойманный в z; to может ехать
--   b:jet(с, по, from, to, up)                струя: капли одной дугой
--   b:burst(секунда, место, сколько, вид)     брызги один раз. Виды: water snow steam spark leaf food heart
--   b:light(ширина, цвет, f)                  мягкое пятно света на снегу
--   b:bite(), b:tip("nose")                   где сейчас пасть и любая точка зверя
local Workspace = game:GetService("Workspace")
local Art = require(script.Parent.Parent.Art)
local Carry = require(script.Parent.Parent.Carry)
local Fx = require(script.Parent.Parent.Fx)
local Make = require(script.Parent.Parent.Make)
local Rig = require(script.Parent.Parent.Rig)
local YardDecor = require(script.Parent.Parent.YardDecor)
local Points = require(script.Parent.Points)

local CF, V3, A = CFrame.new, Vector3.new, CFrame.Angles
local pi, max, min, floor, sqrt, sin, cos, exp = math.pi, math.max, math.min, math.floor, math.sqrt, math.sin, math.cos, math.exp
local function ease(u: number): number
	u = math.clamp(u, 0, 1)
	return u * u * (3 - 2 * u)
end
local NEAR = 110 -- дальше мелочи не видно, её и нет

local Bits = {}
Bits.__index = Bits
export type Where = Vector3 | ((t: number) -> Vector3)

local function hex(s: string): Color3
	return Color3.fromHex(s)
end
local LOOK: { [string]: any } = {
	water = { color = hex("74C8FA"), color2 = hex("D8F2FF"), size = 0.75, life = 0.7, speed = 15, spread = 60, gravity = 46, tex = Art.glow, glow = 0.25 },
	snow = { color = hex("FFFFFF"), color2 = hex("DCEBFA"), size = 0.9, life = 0.9, speed = 9, spread = 90, gravity = 30, smoke = true },
	steam = { color = hex("FFFFFF"), color2 = hex("EAF4FF"), size = 1.1, life = 0.8, speed = 7, spread = 25, gravity = -6, smoke = true },
	spark = { color = hex("FFD25A"), color2 = hex("FF7A2B"), size = 0.55, life = 0.8, speed = 14, spread = 45, gravity = 12, glow = 1 },
	leaf = { color = hex("8BD24A"), color2 = hex("5FA83A"), size = 0.6, life = 1.3, speed = 9, spread = 80, gravity = 12 },
	food = { color = hex("F2A24A"), color2 = hex("FFD08A"), size = 0.6, life = 0.6, speed = 13, spread = 45, gravity = 48, tex = Art.glow, glow = 0.1 },
	heart = { color = hex("FF7FB0"), color2 = hex("FFD1E4"), size = 0.9, life = 1.1, speed = 6, spread = 60, gravity = -4 },
	berry = { color = hex("E0344E"), color2 = hex("FF8FA0"), size = 0.55, life = 0.6, speed = 11, spread = 70, gravity = 44, tex = Art.glow, glow = 0.1 },
}

local TONGUE = "FF7D9C"
function Bits.new(k: any): any
	local self = setmetatable({ k = k, world = k.info.pet.act.base * k.info.spot, list = {}, shots = {}, was = -1, tick = 0, now = nil :: number? }, Bits)
	k.bits = self
	k.each = function(t: number)
		self:step(t)
	end
	k.leave = function()
		self:clear()
	end
	return self
end

local function at(w: Where, t: number): Vector3
	return if type(w) == "function" then (w :: any)(t) else w :: any
end
Bits.at = at
-- Один ответ на кадр: сколько бы деталей ни спросили f(t) за шаг, считается она раз.
function Bits:once(f: (number) -> ...any): (number) -> ...any
	local when, one, two, three = -1, nil :: any, nil :: any, nil :: any
	return function(t: number): ...any
		if t ~= self.now then
			return f(t)
		elseif when ~= self.tick then
			one, two, three = f(t)
			when = self.tick
		end
		return one, two, three
	end
end
-- Откуда бьёт струя, если это зависит только от секунды: каждый кусок помнит место, где вылетел.
local steady: { [any]: boolean } = setmetatable({}, { __mode = "k" }) :: any
function Bits.steady(f: (number) -> Vector3): (number) -> Vector3
	steady[f] = true
	return f
end
-- Точка зверя в осях сцены, как она стоит в этот кадр.
function Bits:tip(point: string): Vector3
	local p = (Points[self.k.s] or {})[point]
	return if p then self:bone(p[1], V3(p[2], p[3], p[4])) else self.world:PointToObjectSpace(self.k.info.pet.at * self.k:tip(point))
end
function Bits:bone(name: string, v: Vector3?): Vector3
	local k = self.k
	return self.world:PointToObjectSpace(k.rig:node(name) * ((v or Vector3.zero) * k.rig.scale))
end
-- Кость целиком: место и поворот в осях сцены.
function Bits:frame(name: string): CFrame
	return (self.world :: CFrame):ToObjectSpace(self.k.rig:node(name))
end
-- Пасть.
function Bits:bite(): Vector3
	local c = Carry[self.k.s]
	return if c then self:bone(c.head, V3(0, c.bite[1], c.bite[2])) else self:tip("nose")
end

-- Корень языка: внутри пасти, на треть пути от губ к петле челюсти. Начнись он у самых губ, у остромордых язык висит в воздухе.
function Bits:maw(): Vector3
	local bite = self:bite()
	return if self.k.rig.index.Jaw then bite:Lerp(self:bone("Jaw", V3(0, 0, 0)), 0.32) else bite
end
-- Вещь накренилась: верх ушёл в сторону dir (оси сцены) вокруг края низа, до которого edge. Ответ для k:toy.
function Bits.tilt(k: any, dir: Vector3, angle: number, edge: number): CFrame
	local d = (k.thing:VectorToObjectSpace(dir) * V3(1, 0, 1)).Unit
	local p = d * edge
	return CF(p) * CFrame.fromAxisAngle(Vector3.yAxis:Cross(d), angle) * CF(-p)
end
-- Точка вещи (её оси), когда узел согнут на bend, в осях сцены.
function Bits.on(k: any, bend: CFrame, p: Vector3): Vector3
	return k.thing * (bend * p)
end
-- Жуёт: челюсть, кивки.
function Bits.chew(k: any, a: number, n: number, amp: number?)
	local d = 0.24 + 0.006 * k.h
	for i = 0, n - 1 do
		local t = a + i * d
		k:pose(t, t + d * 0.35, t + d * 0.4, t + d * 0.95, { jaw = -0.28 * (amp or 1), head = 0.07, neck = -0.03, tail = 0.08 })
		k:cue(t + d * 0.5, "chomp", 0.6)
	end
	return a + n * d
end

-- Виды предметов: { форма, размер, место, цвет }.
local function ring(color: string, n: number, thin: boolean?): { any }
	local list = {}
	for i = 1, n do
		local a = 2 * pi * i / n
		table.insert(list, { "box", if thin then V3(0.22, 0.24, 0.42) else V3(0.34, 0.36, 0.52), A(0, a, 0) * CF(if thin then 0.385 else 0.36, 0, 0), if i % 2 == 0 then color else "D98B35" })
	end
	return list
end
local KINDS: { [string]: (string) -> { any } } = {
	ball = function(c) return { { "ball", Vector3.one, CFrame.identity, c } } end,
	bagel = function(c) return ring(c, 8) end,
	hoop = function(c) return ring(c, 8, true) end, -- бублик потоньше: дырка в полразмера, налезает на палец
	berry = function(c) return { { "ball", Vector3.one, CFrame.identity, c }, { "box", V3(0.42, 0.16, 0.42), CF(0, 0.5, 0), "4FA33A" } } end,
	bone = function(c) return { { "box", V3(1, 0.26, 0.26), CFrame.identity, c }, { "ball", V3(0.42, 0.42, 0.42), CF(0.5, 0.14, 0), c }, { "ball", V3(0.42, 0.42, 0.42), CF(0.5, -0.14, 0), c }, { "ball", V3(0.42, 0.42, 0.42), CF(-0.5, 0.14, 0), c }, { "ball", V3(0.42, 0.42, 0.42), CF(-0.5, -0.14, 0), c } } end,
	fish = function(c) -- голова к +X, сбоку ромбом, хвост вилкой, глаз насквозь: виден с обоих боков
		local dark = string.format("%02X%02X%02X", tonumber(string.sub(c, 1, 2), 16) * 0.72, tonumber(string.sub(c, 3, 4), 16) * 0.72, tonumber(string.sub(c, 5, 6), 16) * 0.72)
		return {
			{ "box", V3(0.46, 0.46, 0.3), CF(0.06, 0, 0) * A(0, 0, pi / 4), c },
			{ "ball", V3(0.44, 0.44, 0.44), CF(0.2, 0, 0), c },
			{ "box", V3(0.3, 0.2, 0.2), CF(-0.3, 0, 0), c },
			{ "box", V3(0.36, 0.15, 0.12), CF(-0.5, 0.11, 0) * A(0, 0, -0.75), dark },
			{ "box", V3(0.36, 0.15, 0.12), CF(-0.5, -0.11, 0) * A(0, 0, 0.75), dark },
			{ "box", V3(0.26, 0.14, 0.1), CF(-0.02, 0.33, 0) * A(0, 0, 0.35), dark },
			{ "tube", V3(0.44, 0.17, 0.17), CF(0.2, 0.04, 0) * A(0, pi / 2, 0), "FFFFFF" },
			{ "tube", V3(0.47, 0.09, 0.09), CF(0.22, 0.04, 0) * A(0, pi / 2, 0), "20242C" },
		}
	end,
	box = function(c) return { { "box", Vector3.one, CFrame.identity, c } } end,
	disc = function(c) -- восьмиугольник: сплющенный шар Roblox не рисует
		local list = {}
		for i = 0, 3 do
			table.insert(list, { "box", V3(0.924, 1, 0.383), A(0, i * pi / 4, 0), c })
		end
		return list
	end,
}
KINDS.round = function(c) -- круг: size { поперёк, высота, поперёк }
	return { { "tube", Vector3.one, A(0, 0, pi / 2), c } }
end
type Item = { kind: string, size: any, color: string, f: (number) -> (any, any), parts: { any }?, clear: number?, neon: boolean?, copy: { any }?, dim: Vector3 }
function Bits:put(kind: string, size: any, color: string, f: (number) -> (any, any), clear: number?, neon: boolean?): Item
	local item: Item = { kind = kind, size = size, color = color, f = f, clear = clear, neon = neon, parts = nil, dim = if type(size) == "vector" then size else V3(size, size, size) }
	table.insert(self.list, item)
	return item
end
-- Мягкое пятно света на снегу: круги друг в друге, к середине гуще. f(t): где, во сколько раз шире и как ярко (0..1). Места нет: света нет.
function Bits:light(wide: number, color: string, f: (number) -> (Vector3?, number?, number?))
	f = self:once(f :: any) :: any
	for i, part in { 1, 0.84, 0.68, 0.5, 0.32 } do
		self:put("round", V3(wide, 0.04, wide), color, function(t: number): (any, any)
			local p, w, power = f(t)
			if not p or i > 2 + 3 * (power or 0.5) + 0.01 then
				return nil, nil
			end
			local v = part * (w or 1)
			return p + V3(0, 0.05 + 0.025 * i, 0), V3(v, 1, v)
		end, 0.84)
	end
end
-- Ещё одна такая же часть вещи: сетка та же. f(t): как согнута и растянута, счёт как у k:toy, вокруг оси своего узла.
function Bits:twin(node: string, name: string, f: (number) -> (CFrame?, Vector3?))
	local info = self.k.info
	local yard = YardDecor.all[info.yard.player]
	for _, it in if yard then yard.items else {} do
		if it.t.id == info.thing.id and it.t.cx == info.thing.cx and it.t.cz == info.thing.cz and it.model then
			local at = it.tree[node]
			for _, piece in it.pieces do
				if piece.node == node and string.match(piece.part.Name, "__(.+)$") == name then
					local item = self:put("copy", 1, "FFFFFF", f)
					item.copy = { piece, if at then at.pivot else Vector3.zero, self.k.thing }
				end
			end
			return
		end
	end
end
-- Палка между двумя точками: нитка, прутик. Язык не палка: круглые звенья дугой, к концу тоньше, чуть играет.
function Bits:rod(wide: number, color: string, f: (number) -> (Vector3?, Vector3?), links: number?)
	if color == TONGUE then
		local n = links or 5
		local a: Vector3?, b: Vector3? = nil, nil
		for i = 1, n do
			self:put("round", 1, color, function(t: number): (any, any)
				if i == 1 then -- точки одни на все звенья, спрашиваем раз за кадр
					a, b = f(t)
					self.end_ = b
				end
				if not a or not b or (b - a).Magnitude < 0.05 then
					return nil, nil
				end
				local way = b - a
				local far, flat = way.Magnitude, way.Unit
				local right = flat:Cross(Vector3.yAxis)
				right = if right.Magnitude > 0.05 then right.Unit else V3(1, 0, 0)
				local up = right:Cross(flat)
				local function point(v: number): Vector3
					return (a :: Vector3) + way * v + (up * 0.2 * sin(pi * v) + right * 0.07 * sin(2 * pi * v - t * 13) * v * (1 - v) * 4) * far
				end
				local p, q = point((i - 1) / n), point(i / n)
				if i == 1 and (a - self:bite()).Magnitude < 0.3 then
					p = self:maw()
				end
				local w = wide * (1.25 - 0.5 * i / n)
				return CFrame.lookAt((p + q) / 2, q) * A(-pi / 2, 0, 0), V3(w, (q - p).Magnitude * 1.15 + 0.2 * w, w)
			end)
		end
		return
	end
	self:put("box", 1, color, function(t: number): (any, any)
		local a, b = f(t)
		if not a or not b or (b - a).Magnitude < 0.05 then
			return nil, nil
		end
		return CFrame.lookAt((a + b) / 2, b), V3(wide, wide, (b - a).Magnitude)
	end)
end
-- Живой язык: вылетел из пасти с a по hit дугой, кончиком обвил добычу where(t) шириной r (ring: бублик, обвил за край сквозь дырку) и к z втянул её в пасть. Круглые звенья, к концу тоньше, у добычи кольцо.
function Bits:tongue(a: number, hit: number, z: number, wide: number, where: (number) -> Vector3, r: number, ring: boolean?)
	local k = self.k
	local n, coil = 7, 6
	local side, off, rad = k.dir, if ring then 0.36 * r else 0, (if ring then 0.32 else 0.54) * r
	local function point(t: number, v: number): Vector3 -- v 0..1 вдоль языка, 1..2 вокруг добычи
		local from, to = self:bite(), where(t)
		local out = ease((t - a) / (hit - a))
		local tip = from:Lerp(to, out)
		local way = tip - from
		local far = way.Magnitude
		local flat = if far > 0.01 then way.Unit else V3(0, 0, -1)
		local right = flat:Cross(Vector3.yAxis)
		right = if right.Magnitude > 0.05 then right.Unit else V3(1, 0, 0)
		local up = right:Cross(flat)
		local wrap = ease((t - hit + 0.02) / 0.12)
		if v > 1 then
			local w = (v - 1) * 1.7 * pi * wrap
			return tip + (flat * -cos(w) + up * sin(w)) * rad - flat * off * wrap + right * side * 0.3 * rad * (v - 1) * wrap
		end
		local bow = 0.24 * far * (if t < hit then 1 else 1 - 0.5 * ease((t - hit) / (z - hit)))
		local wave = 0.09 * far * sin(2 * pi * v - (t - a) * 24) * v * exp(-5 * max(0, t - hit))
		return from:Lerp(tip - flat * (off + rad) * wrap, v) + up * (bow * sin(pi * v)) + right * (side * 0.14 * far * sin(pi * v) + wave)
	end
	for i = 1, n + coil do
		local u0, u1 = if i <= n then (i - 1) / n else 1 + (i - n - 1) / coil, if i <= n then i / n else 1 + (i - n) / coil
		self:put("round", 1, TONGUE, function(t: number): (any, any)
			if t < a or t > z or i > n and t < hit then
				return nil, nil
			end
			local p, q = point(t, u0), point(t, u1)
			if i == 1 then
				p = self:maw()
			end
			if i == n then
				self.end_ = if t < hit then q else where(t)
			end
			local long = (q - p).Magnitude
			if long < 0.03 then
				return nil, nil
			end
			local w = wide * (if i <= n then 1.25 - 0.45 * u1 else 0.8 - 0.12 * (u1 - 1))
			return CFrame.lookAt((p + q) / 2, q) * A(-pi / 2, 0, 0), V3(w, long * 1.2 + 0.25 * w, w)
		end)
	end
end
-- Дуга броска. Цель может двигаться: предмет прилетает туда, где она в этот миг.
function Bits:fly(from: Where, to: Where, a: number, z: number, up: number, t: number): Vector3
	local u = math.clamp((t - a) / (z - a), 0, 1)
	return at(from, a):Lerp(at(to, t), u) + V3(0, 4 * up * u * (1 - u), 0)
end
-- Струя: гибкая нить из бегущих круглых кусков, у выхода толстая, к концу тонкая, к концу рвётся на капли, на снегу всплеск. from и to спрашивают в миг, когда кусок вылетел; едет цель, едет и струя.
function Bits:jet(a: number, z: number, from: Where, to: Where, up: number, size: number?, color: string?, many: number?)
	local n, d = many or 12, 0.55 * (size or 0.75)
	local fall = sqrt(max(0.4, 8 * up / 60))
	local keeps = steady[from] == true
	for i = 1, n do
		local born, mouth = nil :: number?, Vector3.zero
		self:put("round", 1, color or if i % 4 == 0 then "C4ECFF" elseif i % 4 == 2 then "74C6F7" else "8FD6FC", function(t: number): (any, any)
			local u = (t - a) / fall - i / n
			local e = a + (floor(u) + i / n) * fall
			if u < 0 or e > z then
				return nil, nil
			end
			u %= 1
			if not keeps or born ~= e then
				born, mouth = e, at(from, e)
			end
			local p, q = mouth, at(to, e)
			local v = min(1, u + 1.6 / n) -- куски заходят друг на друга, просветов нет
			if u < 1 / n and e + fall / n <= z then
				u = 0 -- хвост куска не отрывается от носика, пока не вылетел следующий
			end
			local one, two = p:Lerp(q, u) + V3(0, 4 * up * u * (1 - u), 0), p:Lerp(q, v) + V3(0, 4 * up * v * (1 - v), 0)
			if (two - one).Magnitude < 0.05 then
				return nil, nil
			end
			local side = (q - p):Cross(Vector3.yAxis)
			if side.Magnitude > 0.05 then -- вода виляет, чем дальше от носика, тем сильнее
				one += side.Unit * 0.5 * d * u * sin(7 * u - 11 * t)
				two += side.Unit * 0.5 * d * v * sin(7 * v - 11 * t)
			end
			local rip = ease((u - 0.62) / 0.3) -- к концу рвётся на капли
			two = one:Lerp(two, 1 - 0.55 * rip)
			local w = d * (1.62 - 1.05 * u) * (1 + (0.12 + 0.2 * rip) * sin(i * 2.4))
			return CFrame.lookAt((one + two) / 2, two) * A(-pi / 2, 0, 0), V3(w, (two - one).Magnitude, w)
		end, 0, true) -- без прозрачности: внахлёст прозрачные куски рисуют полосы
	end
	for t = a + fall, z + fall - 0.05, 0.36 do
		self:burst(t, function(now: number): Vector3
			local p = at(to, now)
			return if p.Y < 0.6 then V3(p.X, 0.15, p.Z) else p
		end, 2, "water", { speed = 9, spread = 140, size = 0.6 + 0.3 * d })
	end
	return a + fall, z + fall
end
-- Столб воды снизу вверх: круглые кольца бегут кверху, внизу шире, наверху шапка пены. f(t): низ и верх; нет их, нет столба.
function Bits:column(wide: number, f: (number) -> (Vector3?, Vector3?))
	local n = 5
	local a: Vector3?, b: Vector3? = nil, nil
	for i = 1, n do
		self:put("round", 1, if i == n then "E2F6FF" elseif i % 2 == 0 then "8FD6FC" else "74C6F7", function(t: number): (any, any)
			if i == 1 then
				a, b = f(t)
			end
			if not a or not b or (b - a).Magnitude < 0.1 then
				return nil, nil
			end
			local far = b - a
			local u = (i - 0.5) / n
			local lean = V3(sin(9 * t - 5 * u), 0, cos(8 * t - 5 * u)) * 0.12 * wide * u
			local w = wide * (1.3 - 0.5 * u + (if i == n then 0.7 else 0)) * (1 + 0.13 * sin(2.4 * i - 21 * t))
			return a + far * u + lean, V3(w, far.Magnitude / n * 1.2, w)
		end, 0, true)
	end
end
-- Облизывается: язык обошёл морду дугой с a по z.
function Bits:lick(a: number, z: number, dir: number?)
	local k = self.k
	local s, w = dir or k.dir, 0.045 * k.h
	self:rod(w, TONGUE, function(t: number): (Vector3?, Vector3?)
		if t < a or t > z then
			return nil, nil
		end
		local u = (t - a) / (z - a)
		local out = 0.13 * k.h * min(1, 5 * u, 5 * (1 - u))
		local bite = self:bite()
		local swing = 1.5 * math.cos(u * pi) * s
		return bite, bite + V3(math.sin(swing) * out, (0.75 * math.cos(swing) - 0.15) * out, -0.45 * out)
	end, 3)
	k:pose(a, a + 0.12, z - 0.1, z + 0.1, { jaw = -0.25, shut = 0.6, ears = 0.3 })
end
function Bits:burst(t: number, where: any, many: number, look: string?, more: { [string]: any }?)
	local o = LOOK[look or "water"]
	if more then
		o = table.clone(o)
		for name, v in more do
			o[name] = v
		end
	end
	table.insert(self.shots, { t, where, many, o })
end
-- Брызги всё время с a по z, каждые gap секунд.
function Bits:spray(a: number, z: number, gap: number, where: any, many: number, look: string?, more: { [string]: any }?)
	for t = a, z, gap do
		self:burst(t, where, many, look, more)
	end
end

local function whole(d: any, size: Vector3): Vector3
	return if d[1] == "tube" then V3(size.Y, size.X, size.Z) * d[2] else d[2] * size
end
function Bits:step(t: number)
	local world: CFrame = self.world
	self.end_ = nil
	self.tick += 1
	self.now = t
	local far = (Workspace.CurrentCamera :: Camera).CFrame.Position - world.Position
	local see = far.Magnitude < NEAR
	for _, item in self.list do
		local p, k = nil, nil
		if see then
			p, k = item.f(t)
		end
		if p == nil then
			if item.parts then
				for _, q in item.parts do
					q.part:Destroy()
				end
				item.parts = nil
			end
			continue
		end
		if item.parts and p == item.p and k == item.k then -- стоит как стояла: деталь не трогает
			continue
		end
		item.p, item.k = p, k
		local base = if type(p) == "vector" then world * CF(p) else world * p
		local size: any = if k == nil then item.dim else item.dim * k
		if item.copy then -- место части, как у YardDecor
			local piece, pivot: Vector3, thing: CFrame = item.copy[1], item.copy[2], item.copy[3]
			if not item.parts then
				local part = piece.part:Clone()
				part:SetAttribute("Whole", piece.size)
				part.Parent = Rig.root
				item.parts = { { part = part, was = Vector3.zero } }
			end
			local r = CF(pivot) * p * CF((piece.rel.Position - pivot) * k) * piece.rel.Rotation
			local wide = piece.size * V3((r.RightVector * k).Magnitude, (r.UpVector * k).Magnitude, (r.LookVector * k).Magnitude)
			local q = (item.parts :: any)[1]
			if (q.was - wide).Magnitude > 0.02 then
				q.part.Size, q.was = wide, wide
			end
			table.insert(Rig.moveParts, q.part)
			table.insert(Rig.moveFrames, world * thing * r)
			continue
		end
		if not item.parts then
			item.parts = {}
			for _, d in KINDS[item.kind](item.color) do
				local part = Make.part(whole(d, size), base, hex(d[4]), Rig.root, if item.neon then Enum.Material.Neon else nil, if d[1] == "ball" then Enum.PartType.Ball elseif d[1] == "tube" then Enum.PartType.Cylinder else nil)
				part.CastShadow, part.Transparency = item.clear == nil and not item.neon, item.clear or 0
				local rel: CFrame = d[3]
				table.insert(item.parts, { part = part, d = d, was = size, at = if rel.Position == Vector3.zero then nil else rel.Position, turn = if rel == CFrame.identity then nil else rel.Rotation })
			end
		end
		for _, q in item.parts do
			if (q.was - size).Magnitude > 0.02 then
				q.part.Size, q.was = whole(q.d, size), size
			end
			local place = if q.at then base * CF(q.at * size) else base
			table.insert(Rig.moveParts, q.part)
			table.insert(Rig.moveFrames, if q.turn then place * q.turn else place)
		end
	end
	self.now = nil
	self.k.info.pet.lick = if self.end_ then world * self.end_ else nil -- кончик языка: прибор считает его касанием
	for _, s in self.shots do
		if see and s[1] > self.was and s[1] <= t and t - s[1] < 0.3 then
			local p = s[2]
			p = if type(p) == "function" then p(t) else p
			Fx.burst(world * (if typeof(p) == "Vector3" then CF(p) else p), s[3], s[4])
		end
	end
	self.was = t
end
function Bits:clear()
	self.k.info.pet.lick = nil
	for _, item in self.list do
		for _, q in item.parts or {} do
			q.part:Destroy()
		end
		item.parts = nil
	end
end

return Bits
