--!strict
-- Сам двор: три ступени (новичок, обжитой, богатый), живые флажки и вертушка, следы лап, которые заметает.
-- Земля, ограда и вещи каждой ступени запечены в одну модель (tools/sculpt/kit_yard.py), здесь добавлены опоры, огонь и дым.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shared = ReplicatedStorage:WaitForChild("Shared")
local Rules = require(Shared:WaitForChild("Yard"))
local Zones = require(Shared:WaitForChild("Zones"))
local Alive = require(script.Parent.Alive)
local Env = require(script.Parent.Env)
local Make = require(script.Parent.Make)
local Rig = require(script.Parent.Rig)

local Land = {}
local V3, CF, A = Vector3.new, CFrame.new, CFrame.Angles
local pi, min = math.pi, math.min
local function c(hex: string): Color3
	return Color3.fromHex(hex)
end
local WOOD, SNOW = c("5B4030"), c("D9E8F8")

local function block(size: Vector3, at: CFrame, parent: Instance, round: boolean?)
	local p = Make.part(if round then V3(size.Y, size.X, size.Z) else size, if round then at * A(0, 0, pi / 2) else at, WOOD, parent, nil, if round then Enum.PartType.Cylinder else nil)
	p.Transparency, p.CanCollide, p.CastShadow = 1, true, false
end

-- Опоры вещей: x, z, ширина, высота, глубина, поворот. Без глубины круглая.
local SOLID: { { { number } } } = {
	{ { 27, 22.5, 5, 4, 5 }, { 27, 41, 2.2, 1.7 }, { -27, 64, 4, 4 }, { -28.5, 38.5, 8, 2, 3.6, 90 } },
	{ { -26.5, 56, 9.6, 1.5 }, { 27.5, 49, 4, 6 }, { 27, 22.5, 5, 4, 5 }, { 26.8, 31, 2.2, 1.7 }, { 27.6, 41, 2.2, 1.7 }, { 29.6, 35.5, 2, 5, 8 }, { -28.3, 66.5, 4, 5 }, { 22.5, 45.5, 6.4, 1.6, 1.8 }, { -28.5, 38.5, 10, 2.4, 4.4, 90 }, { -29.8, 22, 1.2, 8 }, { -30.5, 49.5, 1.4, 10 } },
	{ { -26.5, 56, 9.6, 1.5 }, { 14, 7.5, 9, 6 }, { 26, 62, 8, 1.4 }, { 27.5, 49, 4, 6 }, { 27, 22.5, 5, 4, 5 }, { 26.8, 31, 2.2, 1.7 }, { 27.6, 41, 2.2, 1.7 }, { 29.6, 35.5, 2, 5, 8 }, { -28.3, 66.5, 4, 5 }, { 22.5, 45.5, 6.4, 1.6, 1.8 }, { -28.5, 38.5, 10, 2.4, 4.4, 90 }, { -29.8, 22, 1.2, 8 }, { -30.5, 49.5, 1.4, 12 }, { 30.5, 54.5, 1.4, 12 } },
}
-- Ёлки: x, z, рост, какая.
local PINES: { { { any } } } = {
	{ { 27.5, 59, 0.62, "snow_c" }, { 28.5, 31, 0.5, "snow_a" }, { -28, 53, 0.5, "snow_a" }, { -28, 91.5, 0.6, "snow_a" } },
	{ { 27.5, 60, 0.62, "snow_c" }, { -28.5, 28.5, 0.5, "snow_a" }, { 28, 95, 0.5, "snow_a" } },
	{ { -28.5, 28.5, 0.5, "snow_a" }, { 28, 95, 0.5, "snow_a" } },
}

function Land.solid(y: any): { { number } }
	return SOLID[y.level]
end

function Land.build(y: any, worlds: number, stars: number)
	local f, base = y.folder, y.base
	local level = Rules.level(worlds, stars)
	y.level = level
	local small = level == 1
	local function add(fn: () -> ())
		table.insert(y.todo, fn)
	end
	add(function()
		local ground = Make.part(V3(63, 0.83, 98), base * CF(0, -0.035, 49), SNOW, f)
		ground.CanCollide = true
		Make.support(`court_{level}`, base, 1, f)
		for _, part in Rig.static(`court_{level}`, nil, base, nil, f):GetChildren() do
			if part:IsA("BasePart") and (string.sub(part.Name, 1, 4) == "Body" or string.find(part.Name, "Glow")) then
				part.CastShadow = false
			end
		end
	end)
	add(function() -- логово
		local k = if small then 0.62 else 1
		local at = base * CF(if small then -20 else -19.3, Rules.FLOOR, if small then 78 else 83)
		block(V3(20, 13, 17) * k, at * CF(0, 6.5 * k, 2 * k), f)
		block(V3(12, 7, 7) * k, at * CF(0, 3.5 * k, -8.5 * k), f)
		Make.emitter(Make.anchor(at * CF(5 * k, 15 * k, 6 * k), f), { color = c("E9EEF5"), color2 = c("C9D3E0"), size = 1.8 * k, life = 4, speed = 4, spread = 9, rate = 3, smoke = true, gravity = -1.2 })
	end)
	add(function() -- горка: гладкий склон из тонких кругов, ступень 0,35, взбегаешь не прыгая
		local hill = Rules.HILL
		for i = 1, 8 do
			local h = i * hill.h / 8
			local r = hill.flat
			while Rules.high(hill.x + r + 0.1, hill.z) - Rules.FLOOR > h - 0.17 do
				r += 0.1
			end
			block(V3(r * 2, h, r * 2), base * CF(hill.x, Rules.FLOOR + h / 2, hill.z), f, true)
		end
	end)
	add(function() -- огонь
		local at = base * CF(22.5, Rules.FLOOR, 36)
		Rig.static("campfire", if small then 5 else 6.4, at, nil, f)
		block(V3(6, 8, 6), at * CF(0, 4, 0), f, true)
		Make.emitter(Make.anchor(at * CF(0, 2.6, 0), f), { color = c("FFB347"), color2 = c("FF5A1F"), size = 1, life = 1.3, speed = 7, spread = 22, rate = 9, gravity = -4 })
	end)
	add(function()
		for _, s in SOLID[level] do
			block(V3(s[3], s[4], s[5] or s[3]), base * CF(s[1], Rules.FLOOR + s[4] / 2, s[2]) * A(0, math.rad(s[6] or 0), 0), f, s[5] == nil)
		end
		y.ball = Rig.static("yard_ball", nil, base, nil, f):FindFirstChildWhichIsA("BasePart")
		local spray = Make.emitter(Make.anchor(base * CF(0, 1, 36), f), { color = Color3.new(1, 1, 1), color2 = c("DCEBFA"), size = 0.75, life = 0.7, speed = 17, gravity = 42, spread = 20, rate = 46 })
		spray.Enabled = false
		y.dig = spray
	end)
	add(function() -- забор: стоит чуть внутри, чтобы не взбирались на сугробы
		for side = -1, 1, 2 do
			block(V3(2.4, 6, 84), base * CF(side * 30.4, 3, 56), f)
			block(V3(1.6, 20, 1.6), base * CF(side * 30.3, 10, 97), f)
			block(V3(23.5, 6, 2.4), base * CF(side * 19.75, 3, 96.8), f) -- посередине калитка на настил
			local lamp = base * CF(side * 29.5, Rules.FLOOR, 3) * A(0, side * pi / 2, 0)
			Rig.static("lantern", 9, lamp, nil, f)
			Make.support("lantern", lamp, 9 / Rig.tall("lantern"), f)
			block(V3(1.6, 9, 1.6), base * CF(side * 29.5, 4.5, 3), f, true)
		end
	end)
	for i, p in PINES[level] do
		add(function()
			local at = base * CF(p[1], Rules.FLOOR - 0.2, p[2]) * A(0, i * 2.1, 0)
			local high = Rig.tall(p[4]) * p[3]
			Alive.add(Rig.static(p[4], high, at, nil, f))
			block(V3(3, high, 3), at * CF(0, high / 2, 0), f, true)
			y.pines[i] = { at = at.Position, high = high }
		end)
	end
	add(function() -- по флажку на каждый открытый мир, по золотому шару на перерождение
		for i = 1, min(stars, 5) do
			Make.part(V3(1.5, 1.5, 1.5), base * CF(-30.3, 18.6 + i * 1.35, 97), c("FFC94A"), f, nil, Enum.PartType.Ball).CastShadow = false
		end
		for i = 1, worlds do
			local u = (i - 0.5) / worlds
			local at = base * CF(-30.3 + 60.6 * u, 17 - 16.8 * u * (1 - u), 97)
			local cloth = Make.part(V3(2.6, 3.2, 0.16), at, Zones.list[i].edge, f)
			cloth.CastShadow = false
			table.insert(y.flags, { part = cloth, at = at, seed = i * 1.7 })
		end
		if not small then
			local wheel = Rig.static("yard_wheel", nil, base, nil, f):FindFirstChildWhichIsA("BasePart") :: BasePart
			y.wheel = { part = wheel, at = base * CF(-29.8, 8.2, 21.1) * A(0, -0.5, 0), turn = 0, speed = 0 }
		end
	end)
end

---------------------------------------------------------------------------
-- Следы. Один запас на все дворы: самый старый след уходит под новую лапу.
---------------------------------------------------------------------------
type Print = { part: BasePart, size: Vector3, age: number, step: number }
local HOLD, FADE = 9, 5 -- секунд лежит, секунд заметает
local pools: { [string]: { list: { Print }, next: number, id: string, many: number, k: number } } = {
	chief = { list = {}, next = 1, id = "print_paw", many = 22, k = 0.155 },
	imp = { list = {}, next = 1, id = "print_paw", many = 16, k = 0.085 },
	guard = { list = {}, next = 1, id = "print_claw", many = 12, k = 0.17 },
}
function Land.foot(at: CFrame, role: string, high: number)
	local pool = pools[role]
	if not pool or (Env.camera().CFrame.Position - at.Position).Magnitude > 85 then
		return
	end
	local one = pool.list[pool.next]
	if not one then
		local part = Rig.static(pool.id, nil, at, nil, nil):FindFirstChildWhichIsA("BasePart") :: BasePart
		part.CastShadow = false
		one = { part = part, size = part.Size, age = 0, step = 0 }
		pool.list[pool.next] = one
	end
	pool.next = pool.next % pool.many + 1
	local k = high * pool.k
	one.age, one.step = 0, 0
	one.part.Size = one.size * V3(k, 1, k)
	one.part.CFrame = at * CF(0, 0.035, 0)
	one.part.Transparency = 0.15
end
function Land.step(dt: number)
	for _, pool in pools do
		for _, one in pool.list do
			if one.age < HOLD + FADE then
				one.age += dt
				local step = math.floor(math.clamp((one.age - HOLD) / FADE, 0, 1) * 8) -- восемь ступенек хватает, лишних правок свойств нет
				if step ~= one.step then
					one.step = step
					one.part.Transparency = 0.15 + 0.85 * step / 8
				end
			end
		end
	end
end

return Land
