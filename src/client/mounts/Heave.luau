--!strict
-- Сугроб, из которого выходит вызванный зверь: снег вспучивается тремя толчками, трескается на глыбы, и бугор лопается. Глыбы купола разлетаются, кольцо внизу остаётся вокруг ног, пока он не встанет, потом всё тает.
-- Здесь же комья, которые зверь вынес на спине и стряхивает. Время считается само: бугор живёт и после того, как игрок уже полез наверх.
local Fx = require(script.Parent.Parent.Fx)
local Kit = require(script.Parent.Kit)
local Make = require(script.Parent.Parent.Make)
local V3, CF, A = Vector3.new, CFrame.new, CFrame.Angles
local sin, cos, pi, max, min, sqrt = math.sin, math.cos, math.pi, math.max, math.min, math.sqrt
local ease, hill = Kit.ease, Kit.hill
local TAU, G = pi * 2, 75

local Heave = {}
local CLOUD: Make.Burst = { color = Color3.new(1, 1, 1), color2 = Color3.fromHex("CFE4F7"), size = 3.2, life = 0.8, speed = 15, smoke = true, spread = 60, gravity = 16 }
local CHUNK: Make.Burst = { color = Color3.new(1, 1, 1), color2 = Color3.fromHex("BBD6F0"), size = 0.9, life = 0.85, speed = 30, spread = 45, gravity = 75 }
local SEEP: Make.Burst = { color = Color3.new(1, 1, 1), color2 = Color3.fromHex("DDF1FF"), size = 0.45, life = 0.5, speed = 9, spread = 24, gravity = 50 }
local DEEP = Color3.fromHex("9DC2E6") -- снег в глубине трещин

-- Глыбы: угол вокруг, насколько высоко по куполу (0 низ, 1 макушка), размер.
local SLAB: { { a: number, up: number, big: number, rim: boolean, half: boolean? } } = {} -- half: вторая половина глыбы, видна только в полёте
for n = 0, 8 do
	table.insert(SLAB, { a = (n + 0.3 * (n % 2)) / 9 * TAU, up = 0.12 + 0.06 * (n % 3), big = 1 + 0.16 * ((n * 7) % 3 - 1), rim = true })
end
for n = 0, 4 do
	table.insert(SLAB, { a = (n + 0.35) / 5 * TAU, up = 0.6 + 0.07 * (n % 2), big = 1.06 - 0.12 * (n % 2), rim = false })
end
table.insert(SLAB, { a = 0.4, up = 1, big = 1.05, rim = false })
for n = 0, 5 do
	table.insert(SLAB, { a = (n + 0.8) / 6 * TAU, up = 0.42 + 0.2 * (n % 3), big = 1, rim = false, half = true })
end

-- size: ширина, высота и длина бугра. grow: сколько секунд растёт, потом лопается. hold: сколько кольцо ещё лежит.
function Heave.start(one: any, at: CFrame, size: Vector3, grow: number, hold: number?)
	one.heave = { at = at, size = size, grow = grow, hold = hold or 0.75, t = 0, beat = 0 }
end
-- Комья на спине. list: кость, место от неё в мерках модели, размер в studs, сколько секунд от начала прихода держится.
function Heave.coat(one: any, list: { { bone: string, at: Vector3, big: number, off: number } })
	one.coat = { t = 0, list = list }
end

local function slabs(one: any, h: any, tools: any)
	local t, size: Vector3 = h.t, h.size
	local age = t - h.grow
	local u = min(1, t / h.grow)
	-- Три толчка, каждый выше прежнего: снизу давят.
	local w = 0.3 * ease(u / 0.24) + 0.3 * ease((u - 0.34) / 0.2) + 0.4 * ease((u - 0.66) / 0.3)
	local jolt = hill(u, 0, 0.05, 0.1, 0.3) + hill(u, 0.34, 0.39, 0.44, 0.62) + 1.3 * hill(u, 0.66, 0.72, 1, 1.1)
	local R = V3(size.X / 2, size.Y, size.Z / 2)
	if age < 0.06 then
		local k = 1 - ease(age / 0.06)
		tools.lump(one, "heave0", V3(size.X * 0.82 * (0.4 + 0.6 * w), max(0.1, size.Y * 1.5 * w * k), size.Z * 0.82 * (0.4 + 0.6 * w)), h.at, DEEP)
	else
		tools.bare(one, "heave0")
	end
	local done = true
	for i, q in SLAB do
		local key = `heave{i}`
		local e = q.up * pi / 2
		local out = V3(sin(q.a) * cos(e), sin(e), cos(q.a) * cos(e))
		local crack = (0.05 + 0.13 * w * w) * (1 + 0.5 * sin(i * 5.1)) -- щели расходятся, пока он растёт
		local wide = (if q.rim then 0.52 else 0.66) * (size.X + size.Z) / 2 * q.big * (0.45 + 0.55 * w)
		local spin = A(0, i * 1.7, 0)
		local shake = V3(sin(t * 47 + i), sin(t * 53 + 2 * i), sin(t * 41 + 3 * i)) * 0.07 * jolt
		local near = V3(out.X * R.X * (0.35 + 0.65 * w + crack), out.Y * R.Y * w * (1 + crack) - 0.16 * wide * (1 - 0.6 * w), out.Z * R.Z * (0.35 + 0.65 * w + crack))
		local lean = CFrame.fromAxisAngle(V3(out.Z, 0, -out.X).Unit, (1 - q.up) * 1.05 * w + 0.5 * crack * sin(i * 3.3)) -- лежит по склону
		local thick = wide * (0.34 + 0.08 * sin(i * 2.3))
		local p, turn, show = near + shake, lean * spin, 1
		if age > 0 then
			if q.rim then -- кольцо раздвинуло и задрало
				local push = 1 - (1 - min(1, age / 0.2)) ^ 3
				p += V3(out.X, 0, out.Z).Unit * 0.14 * size.X * push + V3(0, 0.05 * size.Y * hill(age, 0, 0.1, 0.12, 0.3), 0)
				turn = CFrame.fromAxisAngle(V3(out.Z, 0, -out.X).Unit, -0.4 * push) * turn
				show = 1 - ease((age - h.hold - 0.03 * i) / 0.55)
			else
				local v = V3(out.X * (13 + 0.8 * size.X) * (0.8 + 0.3 * (i % 3)), 10 + 4 * q.up + 3.5 * (i % 3) + 0.5 * size.Y, out.Z * (8 + 0.4 * size.Z) * (0.8 + 0.3 * (i % 2)))
				if q.up == 1 then -- макушка улетает вбок, не на игрока
					v = V3(0.7 * size.X + 6, v.Y, 4)
				end
				local low = 0.22 * thick
				local fall = (v.Y + sqrt(v.Y * v.Y + 2 * G * max(0, p.Y - low))) / G
				local x = min(age, fall)
				p += v * V3(1, 0, 1) * (x + 0.06 * (1 - math.exp(-max(0, age - fall) / 0.08))) + V3(0, v.Y * x - G * x * x / 2, 0)
				turn = CFrame.fromAxisAngle(V3(out.Z + 0.2, 0.3, -out.X).Unit, 6.5 * x * (0.8 + 0.2 * (i % 3))) * turn
				show = 1 - ease((age - fall - 0.15 - 0.04 * (i % 4)) / 0.5)
				if age >= fall and h.fell ~= nil and not h.fell[i] then
					h.fell[i] = true
					Fx.burst(h.at * CF(p.X, 0.3, p.Z), 4, SEEP)
				end
			end
		end
		if q.half and age <= 0 then
			done = false
		elseif show > 0.02 then
			done = false
			local small = if age <= 0 then 1 elseif q.rim then 0.84 elseif q.half then 0.44 else 0.56 -- глыба раскололась
			tools.lump(one, key, V3(wide, thick, wide * (0.8 + 0.1 * (i % 3))) * (0.3 + 0.7 * show) * small, h.at * CF(p - V3(0, thick * 0.6 * (1 - show), 0)) * turn)
		else
			tools.bare(one, key)
		end
	end
	if done and age > 0 then
		one.heave = nil
	end
end
local function coat(one: any, c: any, tools: any)
	local b = one.body
	local left = false
	for i, q in c.list do
		local key = `coat{i}`
		local age = c.t - q.off
		if age < 0 then
			left = true
			q.now = b.base * Kit.bone(b, q.bone) * CF(q.at * b.s)
			tools.lump(one, key, V3(1, 0.5, 1.1) * q.big, q.now * A(0.2 * sin(i * 3), i * 1.3, 0.2 * sin(i * 5)))
		elseif age < 1.1 then -- соскользнул и упал
			left = true
			local side = if q.at.X < 0 then -1 else 1
			local from: CFrame = q.now
			local v = b.base:VectorToWorldSpace(V3(side * (5 + 1.5 * (i % 3)), 5, 1.5 * sin(i * 2)))
			local drop = from.Y - b.base.Y
			local fall = (v.Y + sqrt(v.Y * v.Y + 2 * G * max(0.1, drop))) / G
			local x = min(age, fall)
			local melt = 1 - ease((age - fall) / 0.35)
			if melt > 0.02 then
				tools.lump(one, key, V3(1, 0.5 + 0.2 * (1 - melt), 1.1) * q.big * melt, CF(from.Position + v * V3(1, 0, 1) * x + V3(0, v.Y * x - G * x * x / 2, 0)) * from.Rotation * A(5 * x, i * 1.3, 4 * x * side))
			else
				tools.bare(one, key)
			end
		else
			tools.bare(one, key)
		end
	end
	if not left then
		one.coat = nil
	end
end
-- Раз в кадр, после того как зверь поставлен: комья лежат на его спине этого же кадра.
function Heave.step(one: any, dt: number, tools: any)
	local h = one.heave
	if h then
		h.t += dt
		local u = h.t / h.grow
		for n, at in { 0.02, 0.36, 0.68 } do
			if u >= at and h.beat == n - 1 then
				h.beat = n
				for a = 0, 4 do
					Fx.burst(h.at * A(0, (a + 0.3 * n) / 5 * TAU, 0) * CF(0, 0.4 + 0.25 * h.size.Y * (n - 1), -0.3 * h.size.X) * A(-0.5, 0, 0), 2 + n, SEEP)
				end
				tools.hear(h.at.Position, "bo_push", 1.05 - 0.14 * n, 0.3 + 0.18 * n)
			end
		end
		if u >= 1 and h.beat == 3 then
			h.beat, h.fell = 4, {}
			local k = h.size.X / 9
			for _, x in { -0.22, 0.22 } do
				Fx.burst(h.at * CF(x * h.size.X, 0.35 * h.size.Y, 0), math.ceil(10 * k), CLOUD)
				Fx.burst(h.at * CF(x * h.size.X, 0.4 * h.size.Y, 0) * A(0, 0, -1.6 * x), math.ceil(13 * k), CHUNK)
			end
			tools.hear(h.at.Position, "snow_out", 0.7 - 0.1 * min(1, k - 1), 0.9)
		end
		slabs(one, h, tools)
	end
	local c = one.coat
	if c then
		c.t += dt
		coat(one, c, tools)
	end
end

return Heave
