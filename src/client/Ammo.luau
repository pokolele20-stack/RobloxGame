--!strict
-- Чем друг кидается в хранителя: в каждом мире своё. И что хранитель делает, когда получил этим в морду.
-- Позу правит PairView через Ammo.pose, предметы на звере и вокруг него ведёт Ammo.update.
local Fx = require(script.Parent.Fx)
local Man = require(script.Parent.SnowMan)
local Rig = require(script.Parent.Rig)
local Sound = require(script.Parent.Sound)

local Ammo = {}
local V3, A = Vector3.new, CFrame.Angles
local sin, cos, pi, exp, clamp, max, min = math.sin, math.cos, math.pi, math.exp, math.clamp, math.max, math.min
local hex = Color3.fromHex
local WHITE = Color3.new(1, 1, 1)

local function ease(u: number): number
	u = clamp(u, 0, 1)
	return u * u * (3 - 2 * u)
end
-- Поднимается с a за up секунд, держится и к b спадает за down.
local function gate(t: number, a: number, b: number, up: number, down: number?): number
	return ease((t - a) / up) * (1 - ease((t - b) / (down or up)))
end
-- Толчок в момент at: резко вверх, плавно обратно.
local function kick(t: number, at: number, fade: number): number
	return if t < at then 0 else (1 - exp(-(t - at) * 40)) * exp(-(t - at) * fade)
end

-- Комок красится в цвет мира: своя картинка снега цвет перекрывает.
local function paint(part: BasePart, color: Color3)
	(part :: MeshPart).TextureID = ""
	part.Color = color
end
Ammo.paint = paint

---------------------------------------------------------------------------
-- Предмет в руке, в полёте и на звере
---------------------------------------------------------------------------
export type Thing = { model: Instance, parts: { { part: BasePart, rest: CFrame, size: Vector3 } }, trail: Trail? }
function Ammo.make(id: string, size: number, streak: Color3?): Thing
	local model = Rig.static(id, size, CFrame.identity, nil, Rig.root)
	local box = V3(0, size / 2, 0)
	local out: Thing = { model = model, parts = {}, trail = nil }
	for _, part in model:GetChildren() do
		if part:IsA("BasePart") then
			-- У снежка опора в середине, у остальных снизу.
			local rest = part.CFrame
			if id ~= "snowball" then
				rest = CFrame.new(rest.Position - box) * rest.Rotation
			end
			part.CastShadow = false
			table.insert(out.parts, { part = part, rest = rest, size = part.Size })
		end
	end
	local first = out.parts[1]
	if streak and first then
		local a, b = Instance.new("Attachment"), Instance.new("Attachment")
		a.Position, b.Position = V3(0, size * 0.36, 0), V3(0, -size * 0.36, 0)
		a.Parent, b.Parent = first.part, first.part
		local trail = Instance.new("Trail")
		trail.Attachment0, trail.Attachment1 = a, b
		trail.Color = ColorSequence.new(streak)
		trail.Transparency = NumberSequence.new(0.35, 1)
		trail.WidthScale = NumberSequence.new(1, 0.1)
		trail.Lifetime, trail.FaceCamera, trail.Enabled = 0.16, true, false
		trail.Parent = first.part
		out.trail = trail
	end
	return out
end
function Ammo.put(thing: Thing, at: CFrame, k: number)
	k = max(k, 0.03)
	for _, p in thing.parts do
		p.part.Size = p.size * k
		p.part.CFrame = at * CFrame.new(p.rest.Position * k) * p.rest.Rotation
	end
end
function Ammo.gone(thing: Thing)
	thing.model:Destroy()
end

---------------------------------------------------------------------------
-- Кому чем и что будет
---------------------------------------------------------------------------
-- nose: от узла головы до носа, в мерках модели. main, second: цвет облачка и крошек.
type Hit = { rig: Rig.Rig, spec: any, t: number, dir: number, things: { Thing }, spots: { any }, did: { [string]: boolean } }
export type Spec = { id: string, size: number, main: Color3, second: Color3, sound: string, pitch: number, nose: Vector3, head: string, time: number, pose: (Hit, any, any) -> (), step: (Hit) -> () }

local function nose(h: Hit): CFrame
	return h.rig:node(h.spec.head) * CFrame.new(h.spec.nose * h.rig.scale)
end
local function once(h: Hit, name: string, at: number): boolean
	if h.t >= at and not h.did[name] then
		h.did[name] = true
		return true
	end
	return false
end
local function add(h: Hit, name: string, x: number, y: number?, z: number?)
	local extra = h.rig.anim.extra
	local was = extra[name] or { 0, 0, 0 }
	extra[name] = { was[1] + x, was[2] + (y or 0), was[3] + (z or 0) }
end
-- Рука или лапа тянется к точке на морде. k: насколько дотянулась.
local function reach(h: Hit, side: number, at: CFrame, k: number)
	if k > 0.01 then
		h.rig.anim.clasp = h.rig.anim.clasp or {}
		h.rig.anim.clasp[side] = { at = at, k = k, fist = 0.35 }
	end
end
local function puff(at: CFrame, h: Hit, count: number, size: number, speed: number, color: Color3?, narrow: number?)
	local k = h.rig.scale * h.rig.height / 30
	Fx.burst(at, count, { color = color or h.spec.main, color2 = h.spec.second, size = size * h.rig.height / 26, life = 0.7, speed = speed * max(1, k * 0.6), smoke = true, spread = narrow, gravity = -6 })
end
local function sparks(at: CFrame, h: Hit, count: number, size: number, speed: number)
	Fx.burst(at, count, { color = h.spec.main, color2 = h.spec.second, size = size * h.rig.height / 26, life = 0.7, speed = speed, glow = 1, gravity = 50 })
end
-- Предмет держится на голове, потом слетает: from в мерках модели от носа.
local function stuck(h: Hit, i: number, rel: CFrame, off: number, way: Vector3, k: number)
	local thing = h.things[i]
	if not thing then
		return
	end
	local face = nose(h)
	if h.t < off then
		local pop = 1 + 0.5 * exp(-h.t * 9) * cos(h.t * 34)
		local at = face * CFrame.new(rel.Position * h.rig.scale) * rel.Rotation
		h.spots[i] = at
		Ammo.put(thing, at, k * min(1, h.t / 0.05) * pop)
	else
		local at = h.spots[i]
		if at then
			local s = h.t - off
			-- Летит вместе со зверем: иначе он обогнал бы её за кадр.
			local base = face.Position:Lerp(at.Position, exp(-s * 2))
			local v = (h.rig.root or CFrame.identity):VectorToWorldSpace(way * h.rig.height)
			Ammo.put(thing, CFrame.new(base + v * s - V3(0, 1.6 * h.rig.height * s * s, 0)) * at.Rotation * A(s * 11, s * 7, 0), k * (1 - ease((s - 0.45) / 0.3)))
		end
	end
end

local KIND: { [string]: Spec } = {}
-- Йети: снег залепил глаза. Утирается кулаком и отряхивает морду.
KIND.yeti_king = {
	id = "snowball", size = 1.35, main = hex("F6FAFF"), second = hex("C2DCF8"), sound = "snow_hit", pitch = 0.8, nose = V3(0, 1.8, -4.8), head = "Head", time = 2,
	pose = function(h: Hit, o: any, foot: any)
		local t = h.t
		local wipe = gate(t, 0.28, 1.05, 0.2)
		local sweep = sin((t - 0.3) * 11)
		o.head -= 0.28 * wipe
		o.look += 0.22 * wipe * sweep * h.dir
		o.tilt += 0.16 * wipe * h.dir
		o.pitch += 0.1 * wipe
		reach(h, h.dir, nose(h) * CFrame.new(h.dir * (1.2 + 2.6 * sweep) * h.rig.scale, (0.6 + 1.2 * cos((t - 0.3) * 11)) * h.rig.scale, -1.6 * h.rig.scale) * A(1.2, 0, 0), wipe)
		local shake = gate(t, 1.15, 1.75, 0.12, 0.25)
		o.look += 0.5 * shake * sin((t - 1.15) * 27)
		o.tilt += 0.28 * shake * sin((t - 1.15) * 27 + 0.9)
		o.jaw -= 0.5 * gate(t, 1.6, 1.9, 0.1)
	end,
	step = function(h: Hit)
		for i = 1, 3 do
			if once(h, "wipe" .. i, 0.3 + 0.28 * i) then
				puff(nose(h), h, 6, 1.6, 14)
			end
		end
		if once(h, "off", 1.2) then
			puff(nose(h), h, 16, 2.2, 30)
			Sound.play("snow_shake", 0.7)
		end
	end,
}
-- Леший: улей на ветвях, вокруг морды пчёлы. Отмахивается обеими руками.
KIND.forest_leshy = {
	id = "ob_ammo_hive", size = 1.9, main = hex("FFC53D"), second = hex("9A5B22"), sound = "splat", pitch = 0.8, nose = V3(0, 3, -7.4), head = "Head", time = 2.9,
	pose = function(h: Hit, o: any, foot: any)
		local t = h.t
		local on = gate(t, 0.25, 2.35, 0.2, 0.4)
		local w = t * 9.5
		o.look += 0.5 * on * sin(t * 6.2 + 1)
		o.head += (0.12 + 0.16 * sin(t * 5.1)) * on
		o.tilt += 0.2 * on * sin(t * 7.3)
		o.chestY += 0.28 * on * sin(w)
		o.jaw -= 0.45 * on * (0.6 + 0.4 * sin(t * 13))
		for side = -1, 1, 2 do
			-- Руки бьют по очереди: одна у морды, другая на замахе.
			local u = sin(w + (if side > 0 then 0 else pi))
			reach(h, side, h.rig:node("Head") * CFrame.new(side * (8.5 - 5.5 * u) * h.rig.scale, (4 + 3.5 * cos(w * 0.5 + side)) * h.rig.scale, (-7.5 - 1.5 * u) * h.rig.scale) * A(1.3, 0, side * 0.5), on)
		end
	end,
	step = function(h: Hit)
		stuck(h, 1, CFrame.new(0, 3.6, 3) * A(0.3, 0.4 + 0.2 * sin(h.t * 17), 0.35 + 0.14 * sin(h.t * 21)), 2.2, V3(0.7 * h.dir, 0.9, 0.1), 2.4)
		if once(h, "bees", 0.12) then
			Sound.play("bees")
			for i = 1, 12 do
				local bee = Man.lump(0.9, CFrame.identity)
				paint(bee, if i % 3 == 0 then hex("4A2B14") else hex("FFD23D"))
				bee.Material = Enum.Material.Neon
				table.insert(h.things, { model = bee, parts = { { part = bee, rest = CFrame.identity, size = bee.Size * V3(0.8, 0.7, 1.3) } } })
			end
		end
		local home = h.rig:node("Head")
		local k = h.rig.scale
		for i = 2, #h.things do
			local a = h.t * (7 + i % 4) * (if i % 2 == 0 then 1 else -1) + i * 1.7
			local r = (6.5 + 2.2 * sin(h.t * 3 + i * 2.1)) * k * (0.3 + 0.7 * ease(h.t / 0.5)) * (1 + 5 * ease((h.t - 2.2) / 0.7))
			local p = V3(cos(a) * r, (3 + 3.6 * sin(h.t * 5 + i * 1.3)) * k, -3 * k + sin(a) * r * 0.9)
			local q = V3(cos(a + 0.2) * r, (3 + 3.6 * sin(h.t * 5.1 + i * 1.3)) * k, -3 * k + sin(a + 0.2) * r * 0.9)
			Ammo.put(h.things[i], home * CFrame.lookAt(p, q), min(1, h.t / 0.3) * (1 - ease((h.t - 2.5) / 0.35)) * h.rig.height / 30)
		end
	end,
}
-- Диметродон: блёстки набились в нос. Набирает воздух в три приёма и чихает.
KIND.crystal_dimetrodon = {
	id = "ob_ammo_geode", size = 1.8, main = hex("C08BFF"), second = hex("6FF2E4"), sound = "glass", pitch = 1.3, nose = V3(0, 0.6, -3.5), head = "Head", time = 2.2,
	pose = function(h: Hit, o: any, foot: any)
		local t = h.t
		local wind = 0
		for i = 0, 2 do
			wind += (0.24 + 0.06 * i) * ease((t - 0.35 - 0.27 * i) / 0.12)
		end
		wind *= 1 - ease((t - 1.18) / 0.07)
		o.head += 0.34 * wind
		o.neck += 0.28 * wind
		o.jaw -= 0.7 * wind
		o.pitch += 0.13 * wind
		o.slide += 0.08 * wind
		o.tail += 0.4 * wind
		local bang = kick(t, 1.2, 5)
		o.head -= 0.6 * bang
		o.neck -= 0.5 * bang
		o.pitch -= 0.16 * bang
		o.jaw -= 0.9 * bang
		o.slide += 0.14 * bang
		o.tail -= 0.6 * bang
		local after = gate(t, 1.55, 1.95, 0.1, 0.2)
		o.look += 0.4 * after * sin((t - 1.55) * 30)
	end,
	step = function(h: Hit)
		for i = 0, 5 do
			if once(h, "dust" .. i, 0.1 + 0.17 * i) then
				sparks(nose(h), h, 5, 0.7, 8)
			end
		end
		if once(h, "sneeze", 1.2) then
			Sound.voice(h.rig.id, "pain")
			local out = nose(h) * A(-0.25, 0, 0) * A(-pi / 2, 0, 0)
			puff(out, h, 22, 2.6, 58, WHITE, 24)
			Fx.burst(out, 40, { color = h.spec.main, color2 = h.spec.second, size = 1.1 * h.rig.height / 26, life = 0.9, speed = 90, spread = 28, glow = 1, gravity = 40 })
			Fx.shake(1.6)
		end
	end,
}
-- Аммит: колючка на носу. Замирает, косится на неё, взвывает и мотает головой, пока не слетит.
KIND.dune_ammit = {
	id = "ob_ammo_cactus", size = 1.9, main = hex("5CC46A"), second = hex("FF7FB0"), sound = "splat", pitch = 1.15, nose = V3(0, 0.9, -2.9), head = "Head", time = 2.2,
	pose = function(h: Hit, o: any, foot: any)
		local t = h.t
		local stare = gate(t, 0.22, 0.6, 0.1, 0.08)
		o.head -= 0.35 * stare
		o.jaw += 0.2 * stare
		local yelp = gate(t, 0.64, 1.5, 0.08, 0.25)
		o.head += 0.36 * yelp * (1 - 0.7 * ease((t - 0.85) / 0.2))
		o.neck += 0.12 * yelp
		o.jaw -= 0.95 * yelp
		o.tail += 0.7 * yelp
		local shake = gate(t, 0.85, 1.45, 0.1, 0.2)
		o.look += 0.75 * shake * sin((t - 0.85) * 21) * h.dir
		o.tilt += 0.45 * shake * sin((t - 0.85) * 21 + 0.8) * h.dir
		o.chestY += 0.22 * shake * sin((t - 0.85) * 21 - 0.7) * h.dir
	end,
	step = function(h: Hit)
		stuck(h, 1, CFrame.new(0, 0.25, 0.15) * A(-0.5 + 0.12 * sin(h.t * 30) * exp(-h.t * 3), 0, 0), 1.36, V3(0.75 * h.dir, 0.8, -0.35), 1.9)
		if once(h, "yelp", 0.64) then
			Sound.voice(h.rig.id, "pain", nil, 0.6)
			sparks(nose(h), h, 10, 0.8, 24)
		end
	end,
}
-- Кракен: торт в лицо. Собирает крем щупальцами и жуёт с удовольствием.
local WIPE = { -- правое щупальце у щеки, на носу, на другой щеке: повороты трёх звеньев, посчитаны по скелету
	{ { -0.75, 0.5, -0.64 }, { 0.75, -0.4, 1.48 }, { -0.36, -0.11, -1.32 } },
	{ { -1.02, 0.76, -0.6 }, { 1.04, -0.73, 1.36 }, { -0.24, -0.11, -0.62 } },
	{ { -1.02, 0.56, -0.1 }, { 0.89, -0.68, 1.09 }, { 0.15, -0.12, 0.04 } },
}
KIND.candy_kraken = {
	id = "ob_ammo_cake", size = 1.9, main = hex("FFF3E4"), second = hex("FF9EC9"), sound = "splat", pitch = 0.9, nose = V3(0, 0.6, -3.1), head = "Head", time = 2.8,
	pose = function(h: Hit, o: any, foot: any)
		local t = h.t
		-- Два больших щупальца по очереди проводят по морде: от щеки через нос к другой щеке.
		for i, side in { h.dir, -h.dir } do
			local from = 0.3 + 0.5 * (i - 1)
			local k = gate(t, from, from + 0.6, 0.22, 0.3)
			local p = 2 * ease((t - from - 0.16) / 0.42)
			local a, c = WIPE[1 + math.floor(min(p, 1.99))], WIPE[2 + math.floor(min(p, 1.99))]
			for n = 1, 3 do
				local q, r = a[n], c[n]
				local u = if p >= 2 then 1 else p % 1
				h.rig.anim.extra["TentB" .. (if side > 0 then "R" else "L") .. (if n > 1 then n else "")] = { q[1] + (r[1] - q[1]) * u, (q[2] + (r[2] - q[2]) * u) * side, (q[3] + (r[3] - q[3]) * u) * side, k }
			end
			o.look -= 0.2 * side * k
			o.tilt += 0.12 * side * k
		end
		-- Жуёт: четыре раза, потом довольно закрывает рот.
		local chew = gate(t, 0.95, 2.3, 0.12, 0.2)
		o.jaw -= (0.35 + 0.35 * sin((t - 0.95) * 15)) * chew
		o.tilt += 0.16 * chew * sin((t - 0.95) * 7.5)
		o.lift += 0.03 * chew * sin((t - 0.95) * 15)
		o.look += 0.12 * chew * sin((t - 0.95) * 5)
		o.head += 0.25 * gate(t, 2.15, 2.5, 0.15, 0.2)
	end,
	step = function(h: Hit)
		-- Каждое щупальце снимает по половине торта.
		stuck(h, 1, CFrame.new(0, 0.5 - 0.3 * ease(h.t / 1.2), -0.4) * A(-1.2, 0, 0.2), 1.18, V3(-0.3 * h.dir, 0.2, -0.1), 3.2 - 1.3 * ease((h.t - 0.5) / 0.3))
		for i = 0, 3 do
			if once(h, "chew" .. i, 1 + 0.35 * i) then
				puff(nose(h), h, 4, 0.9, 10, if i % 2 == 0 then h.spec.second else h.spec.main)
				Sound.play("chomp", 0.8 + 0.06 * i, 0.7)
			end
		end
	end,
}
-- Дракон: проглотил лёд. Глаза на лоб, три раза икает паром, потом шипит из ноздрей.
KIND.inferno_dragon = {
	id = "ob_ammo_ice", size = 1.8, main = hex("E9FAFF"), second = hex("9FE4FF"), sound = "ice", pitch = 1.1, nose = V3(0, -0.3, -3.6), head = "Head", time = 2.8,
	pose = function(h: Hit, o: any, foot: any)
		local t = h.t
		o.jaw += 0.4 * gate(t, 0.1, 0.42, 0.06)
		o.neck -= 0.14 * gate(t, 0.12, 0.45, 0.1)
		for i, at in { 0.5, 1.0, 1.5 } do
			local hic = kick(t, at, 6)
			o.head += 0.75 * hic
			o.neck += 0.42 * hic
			o.jaw -= 1.1 * hic
			o.lift += 0.08 * hic
			o.beat += 0.5 * hic
			o.pitch += 0.06 * hic
			o.look += 0.18 * hic * (if i % 2 == 0 then 1 else -1)
		end
		local hiss = gate(t, 1.95, 2.55, 0.12, 0.2)
		o.head -= 0.22 * hiss
		o.jaw += 0.15 * hiss
		o.look += 0.05 * hiss * sin(t * 50)
	end,
	step = function(h: Hit)
		stuck(h, 1, CFrame.new(0, -0.6, 0.6 + 1.6 * ease(h.t / 0.3)), 0.32, V3(0, 0, 0), 1.7 * (1 - ease((h.t - 0.1) / 0.2)))
		for i, at in { 0.5, 1.0, 1.5 } do
			if once(h, "hic" .. i, at) then
				Sound.voice(h.rig.id, "pain")
				puff(nose(h), h, 9, 2, 26, WHITE)
			end
		end
		for i = 0, 5 do
			if once(h, "hiss" .. i, 1.95 + 0.09 * i) then
				if i == 0 then
					Sound.play("steam", 0.8)
				end
				for side = -1, 1, 2 do
					puff(nose(h) * CFrame.new(side * h.rig.scale, 0, 0) * A(0, 0, -side * 1.35) * A(-0.5, 0, 0), h, 4, 2, 44, WHITE, 12)
				end
			end
		end
	end,
}
-- Гидра: споры. Головы чихают по очереди, каждая пугает соседку.
KIND.toxic_hydra = {
	id = "ob_ammo_shroom", size = 1.9, main = hex("7FF5D0"), second = hex("6FA8FF"), sound = "splat", pitch = 1, nose = V3(0, 0.6, -3.8), head = "HeadA", time = 2.7,
	pose = function(h: Hit, o: any, foot: any)
		for i, name in { "A", "BL", "BR" } do
			local bang = 0.75 + 0.45 * (i - 1)
			local t = h.t
			local wind = ease((t - bang + 0.42) / 0.36) * (1 - ease((t - bang) / 0.06))
			local out = kick(t, bang, 5.5)
			add(h, "Head" .. name, 0.55 * wind - 0.8 * out)
			add(h, "Neck" .. name .. "2", 0.4 * wind - 0.55 * out)
			add(h, "Neck" .. name, 0.25 * wind - 0.35 * out)
			add(h, "Jaw" .. name, -0.5 * wind - 0.8 * out)
			-- Соседние головы отшатываются.
			local side = if name == "BL" then -1 elseif name == "BR" then 1 else 0
			for k = 1, 3 do
				if k ~= i then
					add(h, "Neck" .. name, 0, 0, -0.22 * side * kick(t, 0.75 + 0.45 * (k - 1), 5))
				end
			end
		end
		o.pitch -= 0.05 * (kick(h.t, 0.75, 6) + kick(h.t, 1.2, 6) + kick(h.t, 1.65, 6))
		o.look += 0.3 * gate(h.t, 2, 2.4, 0.1, 0.25) * sin((h.t - 2) * 28)
	end,
	step = function(h: Hit)
		if once(h, "cloud", 0.02) then
			puff(nose(h), h, 20, 2.6, 20)
		end
		for i, name in { "HeadA", "HeadBL", "HeadBR" } do
			if once(h, name, 0.75 + 0.45 * (i - 1)) then
				Sound.voice(h.rig.id, "pain")
				local out = h.rig:node(name) * CFrame.new(h.spec.nose * h.rig.scale * (if i == 1 then 1 else 0.8)) * A(-pi / 2 - 0.2, 0, 0)
				puff(out, h, 14, 2.1, 50, nil, 24)
				sparks(out, h, 12, 0.7, 50)
			end
		end
	end,
}
-- Тараск: звезда кружит у морды, он водит за ней носом, как кот, и хватает.
KIND.void_tarasque = {
	id = "ob_ammo_star", size = 1.9, main = hex("FFD84A"), second = hex("FFF6C9"), sound = "coin", pitch = 0.7, nose = V3(0, -0.4, -5.6), head = "Head", time = 2.9,
	pose = function(h: Hit, o: any, foot: any)
		local t = h.t
		local a = (t - 0.2) * 6.4 * h.dir
		local on = gate(t, 0.25, 2.1, 0.25, 0.15)
		o.look += 0.6 * on * sin(a)
		o.head += (0.12 + 0.3 * cos(a)) * on
		o.tilt += 0.22 * on * sin(a + 0.6)
		o.neck += 0.12 * on
		o.ears += 0.7 * on
		local wind = gate(t, 2.02, 2.25, 0.14, 0.05)
		o.jaw -= 0.95 * wind
		o.head += 0.25 * wind
		o.slide += 0.05 * wind
		local bite = kick(t, 2.27, 6)
		o.head -= 0.3 * bite
		o.slide -= 0.12 * bite
		o.pitch -= 0.06 * bite
		o.jaw -= 0.25 * gate(t, 2.42, 2.8, 0.08) * (0.5 + 0.5 * sin((t - 2.42) * 24))
	end,
	step = function(h: Hit)
		local thing = h.things[1]
		local t, k = h.t, h.rig.scale
		if thing then
			local a = (t - 0.2) * 6.4 * h.dir
			local r = 5.4 * ease(t / 0.35) * (1 - ease((t - 2) / 0.24))
			local home = CFrame.new(h.rig:node("Body").Position) * (h.rig.root or CFrame.identity).Rotation * CFrame.new(0, 3.9 * k, -19.6 * k) -- перед мордой, но не на ней: иначе он гоняет её сам
			local at = home * CFrame.new(sin(-a) * r * k, cos(a) * r * 0.75 * k, 0) * A(0, t * 9, 0.3 * sin(t * 8))
			Ammo.put(thing, at, 2.3 * min(1, t / 0.06) * (1 - ease((t - 2.24) / 0.05)))
			h.spots[1] = at
			for i = 0, 13 do
				if once(h, "trace" .. i, 0.3 + 0.13 * i) then
					sparks(at, h, 4, 0.7, 7)
				end
			end
		end
		if once(h, "bite", 2.27) then
			Sound.play("chomp", 0.6)
			sparks(nose(h), h, 26, 1.1, 40)
			puff(nose(h), h, 10, 1.8, 22, h.spec.second)
		end
	end,
}
Ammo.KIND = KIND

-- Чем кидаются в этого хранителя. Неизвестному, в том числе дикому зверю, достаётся то же, что хранителю мира.
function Ammo.of(id: string?): Spec
	return KIND[id or ""] or KIND.yeti_king
end

---------------------------------------------------------------------------
-- Реакции
---------------------------------------------------------------------------
local hits: { [any]: Hit } = {}
local function drop(rig: any)
	local h = hits[rig]
	if h then
		hits[rig] = nil
		rig.anim.extra, rig.anim.busy = nil, nil
		for _, thing in h.things do
			Ammo.gone(thing)
		end
	end
end
-- Получил в морду. Пока занят прошлым броском, новый только встряхивает.
function Ammo.hit(rig: Rig.Rig, dir: number)
	local spec = KIND[rig.id]
	local was = hits[rig]
	if not spec or was and was.t < was.spec.time * 0.85 then
		return
	end
	drop(rig)
	hits[rig] = { rig = rig, spec = spec, t = 0, dir = dir, things = if spec.id == "snowball" then {} else { Ammo.make(spec.id, spec.size) }, spots = {}, did = {} }
end
-- Зовётся из поправки к позе: o общая поза, foot лапы.
function Ammo.pose(rig: Rig.Rig, o: any, foot: any)
	local h = hits[rig]
	if h then
		rig.anim.extra = {}
		-- Реакция важнее атаки: рык и замах головой гаснут, пока он занят мордой.
		local busy = gate(h.t, 0, h.spec.time - 0.3, 0.12, 0.3)
		local own = 1 - 0.8 * busy
		rig.anim.busy = busy
		for _, name in { "head", "neck", "jaw", "look", "tilt" } do
			o[name] *= own
		end
		h.spec.pose(h, o, foot)
	end
end
-- После того, как зверь встал на место. free: сцена поимки, реакции там не нужны.
function Ammo.update(dt: number, free: boolean)
	for rig, h in hits do
		h.t += dt
		if free or h.t > h.spec.time or not rig.model.Parent then
			drop(rig)
		else
			h.spec.step(h)
		end
	end
end
function Ammo.clear()
	for rig in hits do
		drop(rig)
	end
end

return Ammo
