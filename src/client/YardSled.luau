--!strict
-- Вернулись с заезда: сани подъезжают ко двору хозяина, когда он закрыл итог, и встают. Тут же вожжи отпускают одного за другим, с головы:
-- верёвка падает в снег, зверь отряхивается и бежит домой (YardDoor.enter). Кто ждёт, тянется, фыркает, оглядывается. Это те же звери, что живут во дворе, поэтому тела по дороге не меняются.
-- Кто стоит в упряжке, говорит сервер: атрибут "Parked" у хозяина, роли через запятую (Paths.park). Пустой: отпускай.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shared = ReplicatedStorage:WaitForChild("Shared")
local Kerb = require(Shared:WaitForChild("Kerb"))
local Plots = require(Shared:WaitForChild("Plots"))
local Rules = require(Shared:WaitForChild("Yard"))
local Walk = require(Shared:WaitForChild("Walk"))
local Fx = require(script.Parent.Fx)
local Life = require(script.Parent.YardLife)
local Make = require(script.Parent.Make)
local Party = require(script.Parent.Party)
local Rig = require(script.Parent.Rig)
local Sound = require(script.Parent.Sound)
local Heave = require(script.Parent.mounts.Heave)

local Sled = {}
local V3, CF, A = Vector3.new, CFrame.new, CFrame.Angles
local LINE, ROAD = Kerb.LINE, Rules.FLOOR + Kerb.ROAD -- где на дороге стоит упряжка (z двора) и высота дороги
local ROLL, TIME = 30, 1.9 -- столько сани докатываются и за сколько секунд
local FAST, GAIN = 28, 13 -- уезжают вместе с санями: до какой скорости и как быстро её набирают
local BEND, OVER = 8, 40 -- на ходу забирают к середине дороги: на столько и на таком пути
local EMPTY, GROW, SINK = 2.6, 1.1, 0.9 -- постромки пустые: через столько сани заносит снегом и за сколько секунд
local DROP = 55 -- верёвка падает
local SHAKE = Kerb.FIRST - 0.05 -- отряхивается
Sled.TIME, Sled.SHAKE = TIME, SHAKE

type Spot = { role: string, x: number, z: number, yaw: number, lane: number, row: number, pet: Life.Pet?, rope: Part, free: number?, e: Vector3, v: Vector3, loose: number, body: Walk.Body, puff: number } -- free: секунда двора, когда его отпустили. e: конец верёвки, loose: лежит ли она. puff: до какой секунды он уже пыхтел и ронял снег
export type Stall = {
	roster: string, dir: number, x: number, yaw: number, rig: any, tow: { number }, spots: { Spot }, lines: { Part }, block: Part, c: number?, go: number?, front: number, drift: any?, done: boolean?, age: number, over: number, rolled: boolean, freed: boolean?, at: (string) -> Spot?, rest: { [Part]: { Part } }, slack: { number },
}

-- Куда уехала бы упряжка ещё: с хода сбавляет до нуля ровно на своём месте. Пока хозяин читает итог (s.c пусто), ждёт поодаль.
local function roll(s: Stall, c: number): (number, number)
	if s.go then -- хозяин снова уехал: сани уходят вместе с упряжкой
		local t, full = math.max(0, c - s.go - 0.2), FAST / GAIN
		return GAIN * math.min(t, full) ^ 2 / 2 + FAST * math.max(0, t - full), math.min(FAST, GAIN * t)
	elseif not s.c then
		return -ROLL, 0
	end
	local left = math.clamp((s.c + TIME - c) / TIME, 0, 1)
	return -ROLL * left * left, 2 * ROLL * left / TIME
end
-- Все идут по одной дуге, каждый сворачивает там же, где передний. x: место в упряжке. Возвращает сдвиг вбок и поворот.
local function bend(s: Stall, x: number, back: number): (number, number)
	if not s.go then
		return 0, s.yaw
	end
	local u = math.clamp(((x - s.front) * s.dir + back) / OVER, 0, 1)
	return -BEND * u * u * (3 - 2 * u), math.atan2(-s.dir, 6 * BEND * u * (1 - u) / OVER)
end
-- Место игрока после заезда: на дороге за упряжкой, лицом к двору.
function Sled.stand(plot: number): CFrame
	local side = Plots.side(plot)
	return Plots.yard(plot) * CFrame.lookAt(V3(-side * 6, 4.35, LINE - 12), V3(-side * 2, 4, 0))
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
	local s: Stall = { roster = roster, dir = dir, x = -dir * 24, yaw = yaw, rig = rig, tow = Party.TOW[kind] or { 1.6, 3 }, spots = {}, lines = {}, block = nil :: any, c = nil, go = nil, front = -dir * 24, drift = nil, done = nil, age = 0, over = 0, rolled = false, rest = {}, slack = {}, at = nil :: any }
	s.at = function(role: string): Spot?
		return Sled.spot(s, role)
	end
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
		if home[role] and Rig.exists(home[role].s) and (y.mine or #list < Rules.SEEN) then -- у соседа столько, сколько потом видно во дворе
			table.insert(list, { role = role, body = Walk.body(home[role].s, home[role].k) })
		end
	end
	local ahead: number = rig.size.Z / 2 + 2.5
	for row, pair in Kerb.rows(list) do
		local a, b = pair[1], pair[2]
		local front: number = math.max(a.body.nose, if b then b.body.nose else 0)
		local back: number = math.max(a.body.tail, if b then b.body.tail else 0)
		for k, one in pair do
			local lane = if b then (if k == 1 then dir else -dir) * (one.body.w + 1.1) else 0
			local at = ahead + back
			table.insert(s.spots, { role = one.role, x = s.x + dir * at, z = LINE + dir * lane, yaw = yaw, lane = lane, row = row, pet = nil, rope = thread(0.28, rope), free = nil, e = Vector3.zero, v = Vector3.zero, loose = 0, body = one.body, puff = -math.huge })
		end
		s.lines[row], s.slack[row] = thread(0.36, red), 0
		s.front = s.x + dir * (ahead + back)
		ahead += back + front + 1
	end
	if #s.spots == 0 then
		rig:destroy()
		return nil
	end
	s.block = Make.part(rig.size, y.base * CF(s.x, ROAD + rig.size.Y / 2, LINE) * A(0, yaw, 0), red, folder)
	s.block.Transparency, s.block.CanCollide, s.block.CanQuery = 1, true, false
	for n, spot in s.spots do
		local one = home[spot.role]
		local track: Walk.Track = { role = spot.role, s = one.s, m = one.m, g = one.g or "", n = 0, k = one.k or 1, body = Walk.body(one.s, one.k), legs = {}, acts = {}, x = spot.x, z = spot.z, w = yaw, from = -math.huge }
		local function build()
			if y.stall ~= s or y.by[spot.role] then
				return
			end
			local pet = Life.new(y, track)
			spot.pet, pet.parked = pet, true
			pet.extra = function(c: number): any
				local back, v = roll(s, c)
				local side, turn = bend(s, spot.x, back)
				return { at = CF(spot.x + dir * back, Kerb.ROAD, spot.z + side) * A(0, turn, 0), mood = if v > 7 then "run" else "idle", speed = v, tau = nil, up = 0, drag = false }
			end
			pet.look = 0.75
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
-- Сани встали. В постромках не стоят столбом, у каждого своё: крупный фыркает и бьёт копытом, хищник тянется, птица чистит перо, мелкий вертит головой.
local WAIT: { [string]: { { any } } } = {
	big = { { "yard_snort", 0.9, 1.1 }, { "look", 1.1, 1 }, { "stomp", 1.1, 0.8 }, { "yard_wag", 1.4, 1 } },
	paw = { { "yard_stretch", 1.5, 1.1 }, { "look", 1, 1 }, { "yard_snort", 0.8, 1 }, { "yard_wag", 1.4, 1 } },
	bird = { { "yard_preen", 1.3, 1 }, { "look", 1, 1 }, { "yard_snort", 0.8, 0.9 }, { "tilt", 1, 1 } },
	small = { { "look", 0.9, 1.1 }, { "yard_stretch", 1.2, 1 }, { "tilt", 0.9, 1.2 }, { "yard_snort", 0.7, 1.2 } },
}
local function pass(s: Stall)
	local stop = (s.c :: number) + TIME
	for n, spot in s.spots do
		local pet = spot.pet
		if pet and pet.parked then
			local gait = pet.rig.gait
			local kind = if gait == "bird" or gait == "biped" and pet.kind ~= "guard" then "bird" elseif spot.body.tall > 9 or spot.body.mass > 7 then "big" elseif spot.body.tall < 6.5 then "small" else "paw"
			local acts, off = WAIT[kind], -0.12 + (n * 0.17) % 0.5
			pet.since, pet.show = stop, {}
			for k = 0, 11 do
				local act = acts[(n + k) % #acts + 1]
				table.insert(pet.show :: any, { name = act[1], off = off, time = act[2], k = act[3], dir = if (n + k) % 2 == 0 then 1 else -1 })
				off += act[2] + 0.15 + (n * 0.31 + k * 0.23) % 0.6
			end
		end
	end
end
-- Уезжают все, кто ещё в постромках, и сани с ними.
function Sled.go(s: Stall, c: number)
	s.go = c
	s.block.CanCollide = false
	for _, spot in s.spots do
		local pet = spot.pet
		if pet and pet.parked then
			spot.free, pet.show, pet.due = nil, nil, nil
		end
	end
end
-- Пустые сани заносит снегом: сугроб вырос, накрыл их, осел вместе с ними, и дорога чистая.
local function drift(s: Stall, at: CFrame, dt: number)
	local size = s.rig.size
	local one = s.drift
	if not one then
		one = { props = {}, sunk = 0 }
		s.drift = one
		s.block.CanCollide = false
		Heave.start(one, at, V3(size.X * 1.3, size.Y, size.Z * 1.08), GROW, 0.3)
	end
	local tools = {
		lump = function(_, key: string, big: Vector3, spot: CFrame, color: Color3?)
			local p: any = one.props[key]
			if not p then
				p = Rig.static("snowball", nil, spot, nil, Rig.root):FindFirstChildWhichIsA("BasePart", true)
				if color then
					p.TextureID, p.Color = "", color
				end
				one.props[key] = p
			end
			p.Size, p.CFrame = big, spot
		end,
		bare = function(_, key: string)
			local p = one.props[key]
			if p then
				(if p.Parent:IsA("Model") then p.Parent else p):Destroy()
				one.props[key] = nil
			end
		end,
		hear = function(_, name: string, pitch: number?, loud: number)
			local far = (workspace.CurrentCamera.CFrame.Position - at.Position).Magnitude
			if far < 80 then
				Sound.play(name, pitch, 0.6 * loud * (1 - far / 80))
			end
		end,
	}
	local h = one.heave
	local left = math.max(0, GROW * 0.999 - h.t)
	if left < dt then
		one.sunk += dt - left
	end
	local k = math.min(1, one.sunk / SINK)
	h.at = at * CF(0, -size.Y * 1.75 * k * k * (3 - 2 * k), 0)
	Heave.step(one, math.min(dt, left), tools)
	local u = if one.sunk > 0 then 1 else h.t / h.grow
	for _, p in s.lines do
		p.Transparency = math.max(p.Transparency, u)
	end
	for _, spot in s.spots do
		spot.rope.Transparency = math.max(spot.rope.Transparency, u)
	end
	for _, more in s.rest do
		more[1].Transparency, more[2].Transparency = math.max(more[1].Transparency, u), math.max(more[2].Transparency, u)
	end
	if u >= 1 then
		s.rig:place(CF(0, -500, 0))
	end
	s.done = k >= 1
end
-- Отпускай: с головы упряжки, одного за другим.
function Sled.free(s: Stall, c: number)
	local list = {}
	for _, spot in s.spots do
		table.insert(list, { role = spot.role, body = spot.body })
	end
	local from = math.max(c, (s.c or c) :: number + TIME + 0.2)
	for n, role in Kerb.order(list) do
		local spot = Sled.spot(s, role) :: Spot
		local free: number = from + 0.05 + Kerb.NEXT * (n - 1)
		spot.free = free
		local pet = spot.pet
		if pet and pet.parked then
			local show = {}
			for _, m in pet.show or {} do -- что начал, доделает, но новое уже не начнёт
				if pet.since and pet.since + m.off < free - 0.3 then
					table.insert(show, { name = m.name, off = pet.since + m.off - free, time = math.min(m.time, free - pet.since - m.off + 0.1), k = m.k, dir = m.dir })
				end
			end
			table.insert(show, { name = "yard_rattle", off = 0, time = SHAKE + 0.2, k = 1, dir = if n % 2 == 0 then 1 else -1 })
			pet.show, pet.since = show :: any, free
		end
	end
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
-- go: хозяин закрыл итог, можно подъезжать.
function Sled.step(y: any, s: Stall, dt: number, c: number, go: boolean)
	if not s.c and go then
		s.c = c
		pass(s)
	end
	s.age += if s.c then dt else 0
	local back, v = roll(s, c)
	local side, turn = bend(s, s.x, back)
	local at = y.base * CF(s.x + s.dir * back, ROAD + 0.1, LINE + side) * A(0, turn, 0) * A(-0.03 * math.sin(math.min(1, v / 12) * math.pi), 0, 0)
	if v > 0 or not s.rolled then
		s.rig:place(at)
		if v > 5 and math.random() < dt * 24 then
			Fx.burst(at * CF(0, 0.3, s.rig.size.Z * 0.4), 2, { color = Color3.new(1, 1, 1), size = 1, life = 0.5, speed = 6, spread = 50, smoke = true, gravity = 8 })
		end
	end
	s.rolled = (s.c ~= nil or s.go ~= nil) and v <= 0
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
	-- Общая верёвка держится на самом дальнем из тех, кто ещё в постромках. Дальше него она оседает в снег.
	local taut: { boolean }, far = {}, false
	for k = #s.spots, 1, -1 do
		local spot = s.spots[k]
		local pet = spot.pet
		local held = pet ~= nil and not (spot.free and c >= spot.free) and y.by[spot.role] == pet
		far = far or held
		taut[spot.row] = far
		spot.loose = math.clamp(spot.loose + (if held then -1 else 1) * dt / 0.3, 0, 1)
	end
	for row, line in s.lines do
		local a, b = s.spots[i], s.spots[i + 1]
		local pair = b ~= nil and b.row == row
		s.slack[row] = math.clamp(s.slack[row] + (if taut[row] then -1 else 1) * dt / 0.3, 0, 1)
		local slack = s.slack[row] * s.slack[row] * (3 - 2 * s.slack[row])
		local knot = a.e
		if pair then
			local mid = (a.e + b.e) / 2
			knot = mid + (from - mid).Unit * math.min((from - mid).Magnitude * 0.6, (a.e - b.e).Magnitude * 0.55)
			local low = math.min(a.loose, b.loose)
			local hang = if taut[row + 1] then floor + 1.2 else floor -- вперёд ещё натянуто: узел висит на общей
			knot = V3(knot.X, math.max(knot.Y + (hang - knot.Y) * low, floor), knot.Z)
			Party.lay(s.rest, a.rope, knot, a.e, floor, a.loose, 0.26)
			Party.lay(s.rest, b.rope, knot, b.e, floor, b.loose, 0.26)
		end
		a.rope.Transparency = if pair then 0 else 1
		Party.lay(s.rest, line, from, knot, floor, slack, 0.36)
		from = knot
		i += if pair then 2 else 1
	end
	-- Отряхивается: снег с шерсти летит в стороны. Фыркнул: пар из носа.
	for _, spot in s.spots do
		local pet = spot.pet
		if pet and pet.show and pet.since and pet.c > -1e8 then
			for _, m in pet.show do
				local at = pet.since + m.off
				if m.name == "yard_rattle" and c > at + 0.1 and c < at + 0.5 and c - spot.puff > 0.07 then
					spot.puff = c
					local mid = pet.rig:node("Body").Position
					Fx.burst(CF(mid) * A(0, c * 9, 0), 5, { color = Color3.new(1, 1, 1), color2 = Color3.fromHex("DFF1FF"), size = 0.34 + 0.03 * spot.body.tall, life = 0.6, speed = 9 + spot.body.tall, spread = 85, gravity = 34 })
				elseif m.name == "yard_snort" and c > at + 0.4 * m.time and spot.puff < at + 0.4 * m.time and c < at + m.time then
					spot.puff = c
					y.cue("sneeze", pet, 1)
				end
			end
		end
	end
	s.over = if tied == 0 then s.over + dt else 0
	if s.go then
		s.done = back > 170
	elseif s.over > EMPTY then
		drift(s, at, dt)
	end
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
	for _, p in if s.drift then s.drift.props else {} do
		(if p.Parent and p.Parent:IsA("Model") then p.Parent else p):Destroy()
	end
	for _, more in s.rest do
		more[1]:Destroy()
		more[2]:Destroy()
	end
end
-- Где сани: видно ли их ещё, решает двор.
function Sled.at(y: any, s: Stall): Vector3
	return (y.base * CF(s.x + s.dir * 12, 2, LINE)).Position
end
return Sled
