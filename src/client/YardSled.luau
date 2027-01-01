--!strict
-- Вернулись с заезда: сани докатываются до двора хозяина, упряжка стоит в постромках, пока он смотрит итог. Потом вожжи отпускают одного за другим:
-- верёвка падает в снег, зверь отряхивается и бежит домой (YardDoor.enter). Это те же звери, что живут во дворе, поэтому тела по дороге не меняются.
-- Кто стоит в упряжке, говорит сервер: атрибут "Parked" у хозяина, роли через запятую (Paths.park). Пустой: отпускай.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shared = ReplicatedStorage:WaitForChild("Shared")
local Plots = require(Shared:WaitForChild("Plots"))
local Rules = require(Shared:WaitForChild("Yard"))
local Walk = require(Shared:WaitForChild("Walk"))
local Fx = require(script.Parent.Fx)
local Life = require(script.Parent.YardLife)
local Make = require(script.Parent.Make)
local Party = require(script.Parent.Party)
local Rig = require(script.Parent.Rig)
local Sound = require(script.Parent.Sound)

local Sled = {}
local V3, CF, A = Vector3.new, CFrame.new, CFrame.Angles
local LINE, ROAD = -25, Rules.FLOOR - 0.45 -- где на дороге стоит упряжка (z двора) и высота дороги
local ROLL, TIME = 13, 1.1 -- столько сани докатываются и за сколько секунд
local WIDE = 9 -- шире этого зверь стоит один
local DROP = 55 -- верёвка падает

type Spot = { role: string, x: number, z: number, yaw: number, lane: number, row: number, pet: Life.Pet?, rope: Part, free: number?, e: Vector3, v: Vector3 } -- free: секунда двора, когда его отпустили. e: конец верёвки
export type Stall = {
	roster: string, dir: number, x: number, yaw: number, rig: any, tow: { number }, spots: { Spot }, lines: { Part }, block: Part, c: number?, age: number, over: number, rolled: boolean,
}

-- Куда уехала бы упряжка ещё: с хода сбавляет до нуля ровно на своём месте.
local function roll(s: Stall, c: number): (number, number)
	local left = math.clamp(((s.c or c) :: number + TIME - c) / TIME, 0, 1)
	return -ROLL * left * left, 2 * ROLL * left / TIME
end
-- Место игрока после заезда: на дороге за упряжкой, лицом к двору.
function Sled.stand(plot: number): CFrame
	local side = Plots.side(plot)
	return Plots.yard(plot) * CFrame.lookAt(V3(-side * 6, 4, LINE - 12), V3(-side * 2, 4, 0))
end

function Sled.new(y: any, roster: string): Stall?
	local home: { [string]: Rules.One } = {}
	for _, one in Rules.home(y.player:GetAttribute("Home") :: string?) do
		home[one.role] = one
	end
	local dir = Plots.side(y.plot)
	local kind = (y.player:GetAttribute("Sled") :: string?) or "sled_start"
	local rig: any = Rig.new(kind, Rig.tall(kind) * Party.SLED)
	local yaw = -dir * math.pi / 2
	local s: Stall = { roster = roster, dir = dir, x = -dir * 24, yaw = yaw, rig = rig, tow = Party.TOW[kind] or { 1.6, 3 }, spots = {}, lines = {}, block = nil :: any, c = nil, age = 0, over = 0, rolled = false }
	local red, rope = Color3.fromHex("D93A4C"), Color3.fromHex("FF4D5E")
	local folder: Instance = y.folder
	local function thread(thick: number, color: Color3): Part
		local p: Part = Make.part(V3(thick, thick, 1), CF(0, -500, 0), color, folder)
		p.CastShadow = false
		return p
	end
	-- Ряды как в заезде: крупные по одному, остальные парами, порядок дал сервер. Стоя места им нужно меньше.
	local list: { { role: string, body: Walk.Body } } = {}
	for role in string.gmatch(roster, "%w+") do
		if home[role] and Rig.exists(home[role].s) then
			table.insert(list, { role = role, body = Walk.body(home[role].s) })
		end
	end
	local ahead: number, row, i = rig.size.Z / 2 + 2.5, 0, 1
	while list[i] do
		local a: any, b: any = list[i], list[i + 1]
		local pair = b ~= nil and a.body.w * 2 < WIDE and b.body.w * 2 < WIDE
		row += 1
		local front: number = math.max(a.body.nose, if pair then b.body.nose else 0) :: any
		local back: number = math.max(a.body.tail, if pair then b.body.tail else 0) :: any
		for k, one in if pair then { a, b } else { a } do
			local lane = if pair then (if k == 1 then dir else -dir) * (one.body.w + 1.1) else 0
			local at = ahead + back
			table.insert(s.spots, { role = one.role, x = s.x + dir * at, z = LINE + dir * lane, yaw = yaw, lane = lane, row = row, pet = nil, rope = thread(0.28, rope), free = nil, e = Vector3.zero, v = Vector3.zero })
		end
		s.lines[row] = thread(0.36, red)
		ahead += back + front + 1
		i += if pair then 2 else 1
	end
	if #s.spots == 0 then
		rig:destroy()
		return nil
	end
	s.block = Make.part(rig.size, y.base * CF(s.x, ROAD + rig.size.Y / 2, LINE) * A(0, yaw, 0), red, folder)
	s.block.Transparency, s.block.CanCollide, s.block.CanQuery = 1, true, false
	for n, spot in s.spots do
		local one = home[spot.role]
		local track: Walk.Track = { role = spot.role, s = one.s, m = one.m, g = one.g or "", n = 0, k = 1, body = Walk.body(one.s), legs = {}, acts = {}, x = spot.x, z = spot.z, w = yaw, from = -math.huge }
		local function build()
			if y.stall ~= s or y.by[spot.role] then
				return
			end
			local pet = Life.new(y, track)
			spot.pet, pet.parked = pet, true
			pet.extra = function(c: number): any
				local back, v = roll(s, c)
				return { at = CF(spot.x + dir * back, -0.45, spot.z) * A(0, yaw, 0), mood = if v > 7 then "run" else "idle", speed = v, tau = nil, up = 0, drag = false }
			end
			pet.look = 0.75
			-- В постромках не стоят столбом: кто отряхнётся, кто подаст голос, кто оглянется на хозяина.
			pet.show = {}
			local acts = { { "shake", 0.9, 1 }, { "yard_wag", 2.2, 1 }, { "tilt", 1.3, 1 }, { "howl", 1.7, 0.5 }, { "look", 1.4, 1 } }
			for k = 0, 9 do
				local act = acts[(n * 2 + k * 3) % #acts + 1]
				table.insert(pet.show :: any, { name = act[1], off = TIME + 0.4 + (n * 0.37) % 1.1 + k * 2.7, time = act[2], k = act[3], dir = if (n + k) % 2 == 0 then 1 else -1 })
			end
			table.insert(y.pets, pet)
			y.by[spot.role] = pet
			y.fresh = true
		end
		if y.mine then -- своих ставит разом, пока экран тёмный
			y.stall = s
			build()
		else
			table.insert(y.todo, build)
		end
	end
	return s
end
function Sled.spot(s: Stall?, role: string): Spot?
	for _, spot in if s then s.spots else {} do
		if spot.role == role then
			return spot
		end
	end
	return nil
end

-- Верёвки и сани. c: секунда двора.
function Sled.step(y: any, s: Stall, dt: number, c: number)
	if not s.c then
		s.c = c
	end
	s.age += dt
	local back, v = roll(s, c)
	local at = y.base * CF(s.x + s.dir * back, ROAD + 0.1, LINE) * A(0, s.yaw, 0) * A(-0.03 * math.sin(math.min(1, v / 12) * math.pi), 0, 0)
	if v > 0 or not s.rolled then
		s.rig:place(at)
		if v > 5 and math.random() < dt * 24 then
			Fx.burst(at * CF(0, 0.3, s.rig.size.Z * 0.4), 2, { color = Color3.new(1, 1, 1), size = 1, life = 0.5, speed = 6, spread = 50, smoke = true, gravity = 8 })
		end
	end
	s.rolled = v <= 0
	local from = (at * CF(0, s.tow[1], -s.rig.size.Z / 2 + s.tow[2])).Position
	local floor = (y.base * CF(0, ROAD + 0.16, 0)).Y
	local i, tied = 1, 0
	for _, spot in s.spots do
		local pet = spot.pet
		local held = pet and not (spot.free and c >= spot.free) and pet.c > -1e8 and y.by[spot.role] == pet
		if held then
			spot.e, spot.v = Party.chest((pet :: Life.Pet).rig).Position, Vector3.zero
			tied += 1
		elseif spot.e == Vector3.zero then
			spot.e = (y.base * CF(spot.x + s.dir * 2, ROAD + 0.16, spot.z)).Position
		else
			if spot.v == Vector3.zero and spot.e.Y > floor + 0.5 then -- отпустили: петля соскальзывает с груди
				spot.v = y.base:VectorToWorldSpace(V3(s.dir * 3, 5, 0))
				if y.mine then
					Sound.play("lane", 1.5, 0.35)
				end
			end
			spot.v -= Vector3.yAxis * DROP * dt
			local p = spot.e + spot.v * dt
			if p.Y < floor then
				p = V3(p.X, floor, p.Z)
				spot.v = V3(spot.v.X * 0.3, if spot.v.Y < -8 then -spot.v.Y * 0.22 else -0.01, spot.v.Z * 0.3)
			end
			spot.e = p
		end
	end
	for row, line in s.lines do
		local a, b = s.spots[i], s.spots[i + 1]
		local pair = b ~= nil and b.row == row
		local knot = a.e
		if pair then
			local mid = (a.e + b.e) / 2
			knot = mid + (from - mid).Unit * math.min((from - mid).Magnitude * 0.6, (a.e - b.e).Magnitude * 0.55)
			knot = V3(knot.X, math.max(knot.Y - 0.5 * math.abs(a.e.Y - b.e.Y), floor), knot.Z)
			Party.tie(a.rope, knot, a.e, 0.26)
			Party.tie(b.rope, knot, b.e, 0.26)
		end
		a.rope.Transparency = if pair then 0 else 1
		Party.tie(line, from, knot, 0.36)
		from = knot
		i += if pair then 2 else 1
	end
	s.over = if tied == 0 then s.over + dt else 0
end
function Sled.destroy(s: Stall)
	s.rig:destroy()
	s.block:Destroy()
	for _, line in s.lines do
		line:Destroy()
	end
	for _, spot in s.spots do
		spot.rope:Destroy()
	end
end
-- Где сани: видно ли их ещё, решает двор.
function Sled.at(y: any, s: Stall): Vector3
	return (y.base * CF(s.x + s.dir * 12, 2, LINE)).Position
end
return Sled
