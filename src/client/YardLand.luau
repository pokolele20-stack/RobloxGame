--!strict
-- Земля двора: ровное поле с оградой трёх ступеней (новичок, обжитой, богатый), живые флажки, следы лап, которые заметает.
-- Поле и ограда каждой ступени одна модель (tools/sculpt/kit_court.py). Вещи ставит YardDecor.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shared = ReplicatedStorage:WaitForChild("Shared")
local Rules = require(Shared:WaitForChild("Yard"))
local Zones = require(Shared:WaitForChild("Zones"))
local Env = require(script.Parent.Env)
local Make = require(script.Parent.Make)
local Rig = require(script.Parent.Rig)

local Land = {}
local V3, CF = Vector3.new, CFrame.new
local min = math.min
local function c(hex: string): Color3
	return Color3.fromHex(hex)
end
local SNOW = c("C3D8F2") -- цвет утоптанного поля, чтобы сквозь него не мигала подложка

local function wall(size: Vector3, at: CFrame, parent: Instance)
	local p = Make.part(size, at, SNOW, parent)
	p.Transparency, p.CanCollide, p.CastShadow = 1, true, false
end

local LONG = Rules.TO
-- Твёрдых вещей у самой земли нет, их знает YardDecor.
function Land.solid(_: any): { { number } }
	return {}
end

function Land.build(y: any, worlds: number, stars: number)
	local f, base = y.folder, y.base
	local level = Rules.level(worlds, stars)
	y.level = level
	local function add(fn: () -> ())
		table.insert(y.todo, fn)
	end
	add(function()
		local ground = Make.part(V3(63, 0.83, LONG), base * CF(0, -0.035, LONG / 2), SNOW, f)
		ground.CanCollide = true
		for _, part in Rig.static(`lawn_{level}`, nil, base, nil, f):GetChildren() do
			if part:IsA("BasePart") then
				part.CastShadow = false
			end
		end
	end)
	add(function() -- забор: стоит чуть внутри, чтобы не взбирались на сугробы
		for side = -1, 1, 2 do
			wall(V3(2.4, 6, LONG - 14), base * CF(side * 30.4, 3, LONG / 2 + 7), f)
			wall(V3(1.6, 20, 1.6), base * CF(side * 30.3, 10, LONG - 1), f)
			wall(V3(23.5, 6, 2.4), base * CF(side * 19.75, 3, LONG - 1.2), f) -- посередине калитка на настил
		end
		local spray = Make.emitter(Make.anchor(base * CF(0, 1, 36), f), { color = Color3.new(1, 1, 1), color2 = c("DCEBFA"), size = 0.75, life = 0.7, speed = 17, gravity = 42, spread = 20, rate = 46 })
		spray.Enabled = false
		y.dig = spray
	end)
	add(function() -- по флажку на каждый открытый мир, по золотому шару на перерождение
		for i = 1, min(stars, 5) do
			Make.part(V3(1.5, 1.5, 1.5), base * CF(-30.3, 18.6 + i * 1.35, LONG - 1), c("FFC94A"), f, nil, Enum.PartType.Ball).CastShadow = false
		end
		for i = 1, worlds do
			local u = (i - 0.5) / worlds
			local at = base * CF(-30.3 + 60.6 * u, 17 - 16.8 * u * (1 - u), LONG - 1)
			local cloth = Make.part(V3(2.6, 3.2, 0.16), at, Zones.list[i].edge, f)
			cloth.CastShadow = false
			table.insert(y.flags, { part = cloth, at = at, seed = i * 1.7 })
		end
	end)
end

---------------------------------------------------------------------------
-- Следы. Один запас на все дворы: самый старый след уходит под новую лапу.
---------------------------------------------------------------------------
type Print = { part: BasePart, size: Vector3, age: number, step: number }
local HOLD, FADE = 9, 5 -- секунд лежит, секунд заметает
local MOUNT, LEAST = 30, 10 -- у верховых след трёх видов, а деталей на всех вместе MOUNT; каждому виду достаётся хотя бы LEAST
type Pool = { list: { Print }, next: number, id: string, many: number, k: number, share: boolean? }
local pools: { [string]: Pool } = {
	chief = { list = {}, next = 1, id = "print_paw", many = 22, k = 0.155 },
	imp = { list = {}, next = 1, id = "print_paw", many = 16, k = 0.085 },
	guard = { list = {}, next = 1, id = "print_claw", many = 12, k = 0.17 },
	paw = { list = {}, next = 1, id = "print_paw", many = MOUNT, k = 0.155, share = true }, -- верховые: поле track в файле вида (Mount)
	hoof = { list = {}, next = 1, id = "print_hoof", many = MOUNT, k = 0.085, share = true },
	claw = { list = {}, next = 1, id = "print_claw", many = MOUNT, k = 0.155, share = true },
}
-- Можно ли завести новый след или пора брать самый старый свой. Верховые делят запас: кому не хватило, тот забирает у того, у кого больше.
local function spare(pool: Pool): boolean
	local all, big = 0, pool
	for _, q in pools do
		if q == pool or q.share and pool.share then
			all += #q.list
			big = if #q.list > #big.list then q else big
		end
	end
	if all < pool.many then
		return true
	elseif big == pool then
		return false
	end
	big.next = if big.next > #big.list then 1 else big.next
	local old = big.list[big.next]
	if #pool.list >= LEAST and old.age < HOLD + FADE then -- своих хватает, а чужой ещё виден
		return false
	end
	table.remove(big.list, big.next)
	old.part:Destroy()
	return true
end
function Land.foot(at: CFrame, role: string, high: number)
	local pool = pools[role]
	if not pool or (Env.camera().CFrame.Position - at.Position).Magnitude > 85 then
		return
	end
	local one: Print
	if spare(pool) then
		local part = Rig.static(pool.id, nil, at, nil, nil):FindFirstChildWhichIsA("BasePart") :: BasePart
		part.CastShadow = false
		one = { part = part, size = part.Size, age = 0, step = 0 }
		table.insert(pool.list, pool.next, one)
	else
		pool.next = if pool.next > #pool.list then 1 else pool.next
		one = pool.list[pool.next]
	end
	pool.next += 1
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
