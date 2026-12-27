--!strict
-- Двор за площадкой: логово, огонь, горка, кормушка, забор, флажки открытых миров. Живут в нём питомцы не из упряжки (YardLife), их можно погладить (Cuddle).
-- Строится по одной вещи за кадр. Далёкое и невидимое не считается.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")
local Shared = ReplicatedStorage:WaitForChild("Shared")
local Rules = require(Shared:WaitForChild("Yard"))
local PetData = require(Shared:WaitForChild("PetData"))
local Zones = require(Shared:WaitForChild("Zones"))
local Net = require(ReplicatedStorage:WaitForChild("LihFolk"):WaitForChild("Net"))
local Alive = require(script.Parent.Alive)
local Cuddle = require(script.Parent.Cuddle)
local Double = require(script.Parent.Double)
local Env = require(script.Parent.Env)
local Fx = require(script.Parent.Fx)
local Hud = require(script.Parent.Hud)
local L = require(script.Parent.L10n)
local Life = require(script.Parent.YardLife)
local Make = require(script.Parent.Make)
local Rig = require(script.Parent.Rig)
local Sound = require(script.Parent.Sound)
local State = require(script.Parent.State)
local Ui = require(script.Parent.Ui)

local Yard = {}
local V3, CF, A = Vector3.new, CFrame.new, CFrame.Angles
local sin, pi, abs, max, min = math.sin, math.pi, math.abs, math.max, math.min
local ease = Life.ease
local moveParts, moveFrames = Rig.moveParts, Rig.moveFrames
local folder = Instance.new("Folder")
folder.Name = "Yards"

type Scene = { cuddle: Cuddle.Scene, pet: Life.Pet, char: Model, parts: { any }, mine: boolean, double: Double.Double? } -- double: пока игрок в сцене
type Item = {
	base: CFrame, plot: number, player: any, folder: Folder, key: string, home: string, pets: { Life.Pet }, by: { [string]: Life.Pet }, todo: { () -> () }, cue: (string, Life.Pet, number) -> (),
	ball: BasePart?, roll: CFrame, spot: Vector3?, flags: { { part: BasePart, at: CFrame, seed: number } }, dig: ParticleEmitter?, pines: { { at: Vector3, high: number } }, digOff: number,
	owed: number, scene: Scene?, stop: { at: number, till: number }?, turn: Vector3?, prompt: ProximityPrompt?, handle: Part?, near: string?, mark: string?, hello: boolean, guest: number?, -- guest: кто из других сейчас гладит
}
local yards: { [any]: Item } = {}
Yard.all = yards
function Yard.now(): number -- съёмка подставляет своё время
	return Workspace:GetServerTimeNow()
end

-- Моё поглаживание: сначала зверь поворачивается ко мне, потом идёт сцена.
-- calm: стоял ли с начала: клавишу мог нажать на ходу.
local mine: { yard: Item, pet: Life.Pet, t: number, base: CFrame, way: Cuddle.Way, n: number, calm: boolean, fov: number, out: number?, scene: Scene?, last: CFrame? }? = nil
-- Сцены вида: первая полная, для первой встречи, дальше короткие.
local cuddles: any = script.Parent.cuddles
local WAYS: { [string]: string } = { chief = "Wolf", guard = "Bird", imp = "Jerboa" }
local function wayOf(role: string, n: number): Cuddle.Way
	local name = WAYS[role]
	return if n == 1 then (require :: any)(cuddles[name]) else (require :: any)(cuddles[name .. "Short"])[n - 1]
end
local played: { [string]: number } = {}
local function pick(role: string, s: string): number
	local data = State.data
	if not (data and data.met and data.met[s]) then
		return 1
	end
	local many = #Rules.TIME[role]
	local n = math.random(2, many)
	n = if n == played[role] then (if n < many then n + 1 else 2) else n
	played[role] = n
	return n
end
-- Игрок сам пошёл или прыгнул. Съёмка подставляет своё.
function Yard.steer(): boolean
	local char = Env.player.Character
	local hum = char and char:FindFirstChildOfClass("Humanoid")
	return hum ~= nil and (hum.MoveDirection.Magnitude > 0.1 or hum.Jump)
end

local function c(hex: string): Color3
	return Color3.fromHex(hex)
end
local WOOD, SNOW, PATH = c("5B4030"), c("E3EDF7"), c("CFDDEB")

local function block(size: Vector3, at: CFrame, parent: Instance, round: boolean?)
	local p = Make.part(if round then V3(size.Y, size.X, size.Z) else size, if round then at * A(0, 0, pi / 2) else at, WOOD, parent, nil, if round then Enum.PartType.Cylinder else nil)
	p.Transparency, p.CanCollide, p.CastShadow = 1, true, false
end
local function disk(at: CFrame, wide: number, color: Color3, parent: Instance)
	local p = Make.part(V3(0.3, wide, wide), at * A(0, 0, pi / 2), color, parent, nil, Enum.PartType.Cylinder)
	p.CastShadow = false
end

-- Звук во дворе слышен рядом.
local function hear(at: Vector3, name: string, pitch: number, loud: number)
	local far = (Env.camera().CFrame.Position - at).Magnitude
	if far < 75 then
		Sound.play(name, pitch, loud * (1 - far / 75))
	end
end
local PUFF: Make.Burst = { color = Color3.new(1, 1, 1), color2 = c("E3F0FF"), size = 1.1, life = 0.6, speed = 11, smoke = true, spread = 70, gravity = 14 }
local function puff(at: CFrame, k: number)
	local o = table.clone(PUFF)
	o.size, o.speed = 0.7 + 0.7 * k, 8 + 7 * k
	Fx.burst(at, math.floor(6 + 9 * k), o)
end

-- Снег с веток: сыплется стеной и осыпается у ствола.
local function shed(y: Item, power: number)
	for i, p in y.pines do
		task.delay(0.12 * i, function()
			Fx.burst(CF(p.at + V3(0, p.high * 0.62, 0)), math.floor(14 * power), { color = Color3.new(1, 1, 1), color2 = c("DCEBFA"), size = 1, life = 1.1, speed = 7, gravity = 34, spread = 120 })
			Fx.burst(CF(p.at + V3(0, p.high * 0.35, 0)), math.floor(8 * power), { color = Color3.new(1, 1, 1), size = 2, life = 1.2, speed = 5, gravity = 12, smoke = true })
		end)
	end
end

local function cue(y: Item, name: string, pet: Life.Pet, k: number)
	local at = pet.at
	if (Env.camera().CFrame.Position - at.Position).Magnitude > 130 then
		return
	end
	if name == "thud" then
		puff(at, k)
		hear(at.Position, "land", 1.3 - 0.4 * k, 0.4 * k)
	elseif name == "skid" then
		for i = 0, 2 do
			task.delay(i * 0.14, function()
				puff(pet.at * CF(0, 0.3, -pet.rig.height * 0.25), 1.2)
			end)
		end
		hear(at.Position, "snow_hit", 0.7, 0.7)
	elseif name == "howl" then
		shed(y, 1.2)
		hear(at.Position, "timber", 0.8, 0.3)
	elseif name == "gust" then
		hear(at.Position, "bo_fly", 1.3, 0.35 * k)
		for i = 1, 6 do
			puff(at * A(0, i * pi / 3, 0) * CF(0, 0.3, -3.5 - k), 0.6 * k)
		end
	elseif name == "peck" then
		puff(at * CF(0, 0.2, -pet.rig.height * 0.6), 0.4)
		hear(at.Position, "click", 0.7, 0.4)
	elseif name == "chomp" then
		hear(at.Position, "chomp", 1, 0.4)
	elseif name == "sneeze" then
		hear(at.Position, "sneeze", 1.5, 0.5)
		puff(at * CF(0, 1.4, -2.5), 0.4)
	elseif name == "dig" and y.dig then
		(y.dig.Parent :: BasePart).CFrame = at * CF(0, 0.5, 1.2) * A(0.9, 0, 0)
		y.dig.Enabled, y.digOff = true, k
		hear(at.Position, "snow_kick", 1.5, 0.35)
	end
end

---------------------------------------------------------------------------
-- Постройка
---------------------------------------------------------------------------
-- Куртина: гирлянда из флажков между столбами, по флажку на каждый открытый мир. Золотые звёзды: перерождения.
local function garland(y: Item, f: Instance, worlds: number, stars: number)
	local from, to, high = -34.5, 34.5, 17
	for side = -1, 1, 2 do
		block(V3(1.6, 20, 1.6), y.base * CF(side * 34.5, 10, 107), f)
		Make.part(V3(1.1, high + 1.5, 1.1), y.base * CF(side * 34.5, (high + 1.5) / 2, 107), WOOD, f)
	end
	for i = 1, min(stars, 5) do
		local ball = Make.part(V3(1.5, 1.5, 1.5), y.base * CF(-34.5, high + 0.6 + i * 1.35, 107), c("FFC94A"), f, nil, Enum.PartType.Ball)
		ball.CastShadow = false
	end
	local function rope(u: number): Vector3
		return V3(from + (to - from) * u, high - 4 * 4.2 * u * (1 - u), 107)
	end
	for i = 0, 7 do
		local a, b = y.base * rope(i / 8), y.base * rope((i + 1) / 8)
		Make.part(V3(0.18, 0.18, (b - a).Magnitude + 0.1), CFrame.lookAt((a + b) / 2, b), WOOD, f).CastShadow = false
	end
	for i = 1, worlds do
		local u = (i - 0.5) / worlds
		local at = y.base * CF(rope(u))
		local cloth = Make.part(V3(2.6, 3.2, 0.16), at, Zones.list[i].edge, f)
		cloth.CastShadow = false
		table.insert(y.flags, { part = cloth, at = at, seed = i * 1.7 })
	end
end

local function build(y: Item, worlds: number, stars: number)
	local f, base = y.folder, y.base
	local function add(fn: () -> ())
		table.insert(y.todo, fn)
	end
	local function thing(id: string): (Model, CFrame)
		local s = Rules.THINGS[id]
		local at = base * CF(s[1], Rules.FLOOR, s[2]) * A(0, s[3], 0)
		return Rig.static(id, nil, at, nil, f), at
	end
	add(function()
		local ground = Make.part(V3(72, 0.9, 68), base * CF(0, 0, 74), SNOW, f)
		ground.CanCollide = true
		disk(base * CF(-4, 0.4, 63), 39, PATH, f)
		disk(base * CF(-22, 0.38, 78), 15, PATH, f)
	end)
	add(function()
		local _, at = thing("yard_den")
		block(V3(20, 13, 17), at * CF(0, 6.5, 2), f)
		block(V3(12, 7, 7), at * CF(0, 3.5, -8.5), f)
		Make.emitter(Make.anchor(at * CF(5, 15, 6), f), { color = c("E9EEF5"), color2 = c("C9D3E0"), size = 1.8, life = 4, speed = 4, spread = 9, rate = 3, smoke = true, gravity = -1.2 })
	end)
	add(function()
		thing("yard_mound")
		local hill = Rules.HILL
		for i = 1, 8 do -- гладкий склон из тонких кругов: ступень 0,35, взбегаешь не прыгая
			local h = i * hill.h / 8
			local r = hill.flat
			while Rules.high(hill.x + r + 0.1, hill.z) - Rules.FLOOR > h - 0.17 do
				r += 0.1
			end
			block(V3(r * 2, h, r * 2), base * CF(hill.x, Rules.FLOOR + h / 2, hill.z), f, true)
		end
	end)
	add(function()
		local s = Rules.THINGS.campfire
		local at = base * CF(s[1], Rules.FLOOR, s[2])
		Rig.static("campfire", 6.4, at, nil, f)
		block(V3(6, 8, 6), at * CF(0, 4, 0), f, true)
		Make.emitter(Make.anchor(at * CF(0, 2.6, 0), f), { color = c("FFB347"), color2 = c("FF5A1F"), size = 1, life = 1.3, speed = 7, spread = 22, rate = 9, gravity = -4 })
	end)
	add(function()
		local _, at = thing("yard_bowl")
		block(V3(10, 2.4, 4.4), at * CF(0, 1.2, 0), f)
		if Rig.exists("yard_ball") then
			y.ball = Rig.static("yard_ball", nil, base, nil, f):FindFirstChildWhichIsA("BasePart")
		end
		local spray = Make.emitter(Make.anchor(base * CF(0, 1, 60), f), { color = Color3.new(1, 1, 1), color2 = c("DCEBFA"), size = 0.75, life = 0.7, speed = 17, gravity = 42, spread = 20, rate = 46 })
		spray.Enabled = false
		y.dig = spray
	end)
	for side = -1, 1, 2 do
		add(function()
			for i = 0, 6 do
				Rig.static("yard_rail", nil, base * CF(side * 35.6, 0, 43.8 + i * 9.7) * A(0, pi / 2, 0), nil, f)
			end
			block(V3(1.2, 5, 68), base * CF(side * 35.6, 2.5, 74), f)
			Rig.static("lantern", 9, base * CF(side * 32, Rules.FLOOR, 43) * A(0, if side > 0 then pi / 2 else -pi / 2, 0), nil, f)
		end)
	end
	add(function()
		for i = 0, 6 do
			Rig.static("yard_rail", nil, base * CF(-29.5 + i * 9.83, 0, 107.6), nil, f)
		end
		block(V3(72, 5, 1.2), base * CF(0, 2.5, 107.6), f)
	end)
	for i, p in { { 31, 77, 0.62, "snow_c" }, { 31.5, 45.5 + 8, 0.5, "snow_a" }, { -32, 78, 0.5, "snow_a" }, { 2, 102, 0.66, "snow_a" } } :: { { any } } do
		add(function()
			local at = base * CF(p[1], Rules.FLOOR - 0.2, p[2]) * A(0, i * 2.1, 0)
			local high = Rig.tall(p[4]) * p[3]
			Alive.add(Rig.static(p[4], high, at, nil, f))
			block(V3(3, high, 3), at * CF(0, high / 2, 0), f, true)
			y.pines[i] = { at = at.Position, high = high }
		end)
	end
	add(function()
		garland(y, f, worlds, stars)
	end)
end

local function drop(y: Item)
	for _, pet in y.pets do
		pet.rig:destroy()
	end
	y.pets, y.by = {}, {}
end
local function settle(y: Item)
	drop(y)
	for _, one in Rules.home(y.home) do
		if Rig.exists(one.s) then
			table.insert(y.todo, function()
				local pet = Life.new(y :: any, one)
				table.insert(y.pets, pet)
				y.by[one.role] = pet
			end)
		end
	end
end

---------------------------------------------------------------------------
-- Поглаживание
---------------------------------------------------------------------------
local function veil(s: Scene, on: number)
	for _, part in s.parts do
		part.LocalTransparencyModifier = on
	end
end
local function turned(yaw: number, v: Vector3): Vector3
	return A(0, yaw, 0) * v
end

-- Что попадёт за головы. Столбы и доска с именем режут кадр, логово, огонь и ёлки его украшают: x, полуширина, z.
local UGLY = { V3(-15, 1.6, 39), V3(15, 1.6, 39), V3(0, 20, 38), V3(-34.5, 1.2, 107), V3(34.5, 1.2, 107), V3(-32, 1, 43), V3(32, 1, 43) }
local NICE = { V3(-22, 10, 96), V3(23, 4, 60), V3(20, 8, 94) }
-- Насколько плох или хорош фон у взгляда: ближе двенадцати за головой столбам и забору не место.
local function backdrop(y: Item, eye: Vector3, see: Vector3, fov: number): number
	local way = ((see - eye) * V3(1, 0, 1)).Unit
	local far, wide, cost = ((see - eye) * V3(1, 0, 1)).Magnitude, math.tan(math.rad(fov / 2)) * 1.7, 0
	local function off(p: Vector3): (number, number) -- на сколько дальше голов и какая доля полукадра в стороне
		local v = V3(p.X - see.X, 0, p.Z - see.Z)
		local deep = v:Dot(way)
		return deep, max(0, abs(v:Cross(way).Y) - p.Y) / max(1, (far + deep) * wide)
	end
	for _, p in UGLY do
		local deep, side = off(p)
		if deep > -far * 0.8 then
			cost += 9 * max(0, 1 - side) * (if deep < 12 then 1 else max(0, 1 - (deep - 12) / 26))
		end
	end
	for _, p in NICE do
		local deep, side = off(p)
		if deep > 5 then
			cost -= 3 * max(0, 1 - side) * max(0, 1 - deep / 70)
		end
	end
	for _, p in y.pines do
		local at = y.base:PointToObjectSpace(p.at)
		local deep, side = off(V3(at.X, 2, at.Z))
		if deep > 5 then
			cost -= 1.5 * max(0, 1 - side)
		end
	end
	local back = see + way * 12
	return cost + max(0, abs(back.X) - 34, back.Z - 106, 42 - back.Z) * 0.7
end

-- Куда повернуть сцену: игрок остаётся со своей стороны, камера и его путь не задевают ни построек, ни соседей, фон за головами чистый.
local function choose(y: Item, pet: Life.Pet, way: Cuddle.Way, me: Vector3): CFrame
	local here = y.base:PointToObjectSpace(pet.at.Position)
	local to = (y.base:PointToObjectSpace(me) - here) * V3(1, 0, 1)
	local spot = way.spot * V3(1, 0, 1)
	local first = math.atan2(-to.X, -to.Z) - math.atan2(-spot.X, -spot.Z)
	local walls: { Vector3 } = { V3(-22, 14, 97), V3(20, 9, 94), V3(23, 4, 60), V3(-31, 5, 62) } -- x, радиус, z
	for _, p in y.pines do
		local at = y.base:PointToObjectSpace(p.at)
		table.insert(walls, V3(at.X, 4.5, at.Z))
	end
	for _, other in y.pets do
		if other ~= pet then
			local x, z = Rules.place(other.role, Rules.rest(other.role, other.c))
			table.insert(walls, V3(x, other.rig.height * 0.42, z))
		end
	end
	local ball = Life.ball(pet.c)
	table.insert(walls, V3(ball.X, 1.6, ball.Z))
	local best, most = first, math.huge
	for i = 0, 22 do
		local turn = first + (if i % 2 == 0 then 1 else -1) * ((i + 1) // 2) * 0.2
		local cost = abs(turn - first) * 2.5
		local function check(p: Vector3, room: number, k: number)
			for _, w in walls do
				local far = V3(p.X - w.X, 0, p.Z - w.Z).Magnitude
				cost += k * max(0, w.Y + room - far)
			end
		end
		for _, k in way.cam :: any do
			local eye, see = here + turned(turn, V3(k[2], 0, k[4])), here + turned(turn, V3(k[5], 0, k[7]))
			check(eye, 1.5, 3)
			check(eye:Lerp(see, 0.35), 0.5, 2)
			check(eye:Lerp(see, 0.7), 0.3, 1)
			cost += backdrop(y, eye, see, k[8]) / #(way.cam :: any) * 3
		end
		check(here + turned(turn, spot), 2, 3)
		if cost < most then
			best, most = turn, cost
		end
	end
	return y.base * CF(here.X, Rules.high(here.X, here.Z), here.Z) * A(0, best, 0)
end

local function start(y: Item, pet: Life.Pet, way: Cuddle.Way, base: CFrame, char: Model, own: boolean): Scene?
	local double = Double.cast(char)
	local root = char:FindFirstChild("HumanoidRootPart") :: BasePart?
	if not double or not root then
		return nil
	end
	local from = base:ToObjectSpace(root.CFrame)
	local parts = {}
	for _, o in char:GetDescendants() do
		if o:IsA("BasePart") or o:IsA("Decal") then
			table.insert(parts, o)
		end
	end
	Life.take(pet)
	local s: Scene = { cuddle = Cuddle.new(way, pet.rig, base, double, from), pet = pet, char = char, parts = parts, mine = own, double = double }
	y.scene = s
	return s
end
-- Дублёр не пропадает разом: за четверть секунды перетекает в живого персонажа, который уже идёт.
local MELT = 0.26
local ghosts: { { double: Double.Double, live: Double.Double?, parts: { any }, char: Model, u: number } } = {}
local function free(y: Item, s: Scene)
	local d = s.double
	if not d then
		return
	end
	s.double = nil
	local root = s.char:FindFirstChild("HumanoidRootPart") :: BasePart?
	if s.mine and root then
		local at = d.root.CFrame
		local spot = y.base:PointToObjectSpace(at.Position)
		local foot = y.base * V3(spot.X, Rules.high(spot.X, spot.Z) + d.stand + 0.05, spot.Z)
		root.CFrame = CFrame.lookAt(foot, foot + at.LookVector * V3(1, 0, 1))
	end
	table.insert(ghosts, { double = d, live = if s.char.Parent then Double.of(s.char) else nil, parts = s.parts, char = s.char, u = 0 })
end
local function melt(dt: number)
	for i = #ghosts, 1, -1 do
		local g = ghosts[i]
		local was = ease(g.u)
		g.u += dt / MELT
		if g.u >= 1 or not g.live or not g.char.Parent then
			Double.destroy(g.double)
			veil(g :: any, 0)
			table.remove(ghosts, i)
		else
			Double.melt(g.double, g.live, (ease(g.u) - was) / (1 - was))
			veil(g :: any, 1)
		end
	end
end
local function finish(y: Item)
	local s = y.scene
	if s then
		y.scene = nil
		free(y, s)
		Life.give(s.pet, Cuddle.last(s.cuddle))
	end
end
-- Игрок ушёл посреди сцены, зверь доигрывает своё без него.
local function leave(y: Item)
	local s = y.scene
	if s and s.double then
		free(y, s)
		Cuddle.leave(s.cuddle)
	end
end

local function clockOf(y: Item): (number, boolean)
	local clock, held = Rules.clock(y.plot, y.player:GetAttribute("Yard"), Yard.now())
	local s = y.stop
	if s and not held then
		if os.clock() < s.till then
			return s.at, true -- уже гладим, а отметка с сервера ещё в пути
		end
		y.stop = nil
	end
	return clock, held
end

-- Моя рука: зверь поворачивается ко мне, камера уже поехала. n: какая сцена, без него выбирается сама.
function Yard.pet(player: any, role: string, n: number?)
	local y = yards[player]
	local pet = y and y.by[role]
	local char = Env.player.Character
	local root = char and char:FindFirstChild("HumanoidRootPart") :: BasePart?
	if mine or not y or not pet or not root or y.scene then
		return
	end
	local which = n or pick(role, pet.s)
	local way = wayOf(role, which)
	local clock = clockOf(y)
	y.stop = { at = clock, till = os.clock() + 2.5 }
	local base = choose(y, pet, way, root.Position)
	y.turn = (base * CF(0, 0, -12)).Position
	local cam = Env.camera()
	mine = { yard = y, pet = pet, t = 0, base = base, way = way, n = which, calm = false, fov = cam.FieldOfView, out = nil, scene = nil, last = nil }
	y.near, y.hello = role, false
	if which == 1 then
		Hud.show(false) -- короткая сцена кнопок не прячет
	end
	cam.CameraType = Enum.CameraType.Scriptable
	Sound.play("near", 1.5, 0.3)
	local _, yaw = y.base:ToObjectSpace(base):ToEulerAnglesYXZ()
	local at = y.base:PointToObjectSpace(base.Position)
	Net.Send("Yard.Pet", player.UserId, role, which, at.X, at.Z, yaw)
end

local BACK = 0.35 -- за столько камера возвращается за спину
local function lens(dt: number)
	local m = mine
	if not m then
		return
	end
	local cam = Env.camera()
	local at, fov = Cuddle.camera(if m.scene then m.scene.cuddle else { way = m.way, base = m.base, t = 0 } :: any)
	local char = Env.player.Character
	local root = char and char:FindFirstChild("HumanoidRootPart") :: BasePart?
	if m.out then
		-- Обратно за спину игрока, откуда камеру примет игра.
		m.out += dt
		local u = ease(m.out / BACK)
		local last = m.last :: CFrame
		if root then
			local look = (last.LookVector * V3(1, 0, 1)).Unit
			local head = root.Position + V3(0, 1.5, 0)
			local home = CFrame.lookAt(head - look * 12 + V3(0, 4.5, 0), head)
			cam.CFrame, cam.FieldOfView = last:Lerp(home, u), fov + (m.fov - fov) * u
		end
		if u >= 1 or not root then
			cam.CameraType, cam.FieldOfView = Enum.CameraType.Custom, m.fov
			mine = nil
		end
		return
	end
	-- Пока игрок подходит, камера держит в кадре и его.
	local walker = if m.scene and m.scene.double then m.scene.double.root else root
	if walker then
		at = at:Lerp(CFrame.lookAt(at.Position, walker.Position + V3(0, 1, 0)), 0.45 * (1 - ease((m.t - 1) / 1.4)))
	end
	-- Склейка: облёт задевал хвосты, игрока и столбы помоста.
	cam.CFrame, cam.FieldOfView = at * Fx.shakeOffset(dt), fov
	m.last = cam.CFrame
end

-- Сцена кончилась или игрок пошёл: кнопки и камера снова его.
local function let(m: any, early: boolean)
	m.yard.turn, m.last, m.out = nil, m.last or Env.camera().CFrame, 0
	Hud.show(true)
	if early then
		leave(m.yard)
		Net.Send("Yard.Leave")
	end
end
local function handle(dt: number)
	local m = mine
	if not m or m.out then
		return
	end
	m.t += dt
	local char = Env.player.Character
	local root = char and char:FindFirstChild("HumanoidRootPart")
	local go = Yard.steer()
	m.calm = m.calm or not go
	if go and (m.calm or m.t > 0.35) or not root or m.n > 1 and not Hud.free() then
		let(m, true)
	elseif not m.scene then
		if m.t > 3 then
			let(m, true)
		elseif Life.ready(m.pet) and m.t > 0.35 then
			m.scene = start(m.yard, m.pet, m.way, m.base, char :: Model, true)
		end
	elseif not m.yard.scene then
		let(m, false)
	end
end
-- Начинается другое дело (заезд, тренировка): всё отпускается разом.
function Yard.quit()
	local m = mine
	if m then
		if not m.out then
			let(m, true)
		end
		local cam = Env.camera()
		cam.CameraType, cam.FieldOfView = Enum.CameraType.Custom, m.fov
		mine = nil
		melt(1)
	end
end

-- Кто-то другой гладит: сцена та же, без камеры.
local function seen(info: any)
	local owner: any, guest: any
	for _, p in Env.players() do
		if p.UserId == info.owner then
			owner = p
		end
		if p.UserId == info.by then
			guest = p
		end
	end
	if owner == Env.player and guest and guest ~= owner then
		Hud.toast(L.t("yard_petted", guest.DisplayName, L.name(PetData.pets[info.s])), nil, nil, true)
	end
	local y = owner and yards[owner]
	local pet = y and y.by[info.role]
	if not y or not pet or not guest or guest == Env.player or y.scene or not guest.Character then
		return
	end
	y.turn = nil
	local base = y.base * CF(info.x, Rules.high(info.x, info.z), info.z) * A(0, info.yaw, 0)
	y.turn, y.near = (base * CF(0, 0, -12)).Position, info.role
	y.guest = info.by
	local till = os.clock() + 2.5
	task.spawn(function()
		while not Life.ready(pet) and os.clock() < till do
			task.wait()
		end
		if yards[owner] == y and y.by[info.role] == pet and not y.scene and y.guest == info.by and guest.Character then
			start(y, pet, wayOf(info.role, info.n), base, guest.Character, false)
		end
	end)
end
-- Он ушёл раньше конца.
local function gone(info: any)
	for player, y in yards do
		if player.UserId == info.owner and y.guest == info.by then
			y.guest, y.turn = nil, nil
			leave(y)
		end
	end
end
function Yard.init()
	folder.Parent = Rig.root
	Net.On("Yard.Pet", seen)
	Net.On("Yard.Leave", gone)
end

function Yard.busy(): boolean
	return mine ~= nil
end

---------------------------------------------------------------------------
-- Кадр
---------------------------------------------------------------------------
local function clear(y: any)
	if mine and mine.yard == y then
		Yard.quit()
	end
	if y.scene and y.scene.double then
		free(y, y.scene)
	end
	drop(y)
	y.folder:Destroy()
end
function Yard.drop(player: any)
	if yards[player] then
		clear(yards[player])
		yards[player] = nil
	end
end

-- Кого позвать кнопкой: ближайший, кто сейчас стоит. Кнопка одна на весь двор и ездит за ним.
local function offer(y: Item, me: Vector3?, held: boolean)
	local best, who: any = Rules.REACH, nil
	if me and not held and not mine and Hud.free() and Env.player:GetAttribute("Running") ~= true then
		for _, pet in y.pets do
			local far = ((pet.at.Position - me) * V3(1, 0, 1)).Magnitude
			local rest = Rules.rest(pet.role, pet.c)
			if far < best and rest <= pet.c + 0.01 and not pet.hold then
				best, who = far, pet
			end
		end
	end
	if who and not y.prompt then
		y.handle = Make.anchor(who.at, y.folder)
		local prompt = Ui.new("ProximityPrompt", { ActionText = "", ObjectText = "", MaxActivationDistance = Rules.REACH + 8, RequiresLineOfSight = false, Enabled = false }, y.handle) :: ProximityPrompt
		prompt.Triggered:Connect(function()
			if y.near then
				Yard.pet(y.player, y.near)
			end
		end)
		y.prompt = prompt
	end
	local prompt = y.prompt
	if prompt then
		prompt.Enabled = who ~= nil
		if who then
			if y.near ~= who.role or prompt.ActionText == "" then
				y.near = who.role
				prompt.ActionText, prompt.ObjectText = L.t("yard_pet"), L.name(PetData.pets[who.s])
			end
			table.insert(moveParts, y.handle :: Part)
			table.insert(moveFrames, CF(who.at.Position + V3(0, who.rig.height * 0.42, 0)))
		end
	end
end

-- every: раз в сколько кадров считать то, что стоит там-то (CampView). busy: на этом кадре уже что-то строили.
function Yard.update(player: any, base: CFrame, dt: number, inCamp: boolean, frames: number, every: (Vector3, number, number) -> number, busy: boolean): boolean
	local plot = (player:GetAttribute("Plot") :: number?) or 1
	if not Rules.open(plot) then
		return false
	end
	local y: any = yards[player]
	local worlds, stars = Zones.indexAt((player:GetAttribute("Best") :: number?) or 0), (player:GetAttribute("Rebirths") :: number?) or 0
	local key = `{plot}|{worlds}|{stars}`
	if y and y.key ~= key and not y.scene and not (mine and mine.yard == y) then
		Yard.drop(player)
		y = nil
	end
	if not y then
		local f = Instance.new("Folder")
		f.Name, f.Parent = "Yard_" .. player.Name, folder
		y = {
			base = base, plot = plot, player = player, folder = f, key = key, home = "", pets = {}, by = {}, todo = {}, cue = nil :: any, ball = nil, roll = CFrame.identity, spot = nil, flags = {}, dig = nil, pines = {}, digOff = 0,
			owed = 0, scene = nil, stop = nil, turn = nil, prompt = nil, handle = nil, near = nil, mark = nil, hello = false, guest = nil,
		}
		y.cue = function(name: string, pet: Life.Pet, k: number)
			cue(y, name, pet, k)
		end
		yards[player] = y
		build(y, worlds, stars)
	end
	local home = (player:GetAttribute("Home") :: string?) or ""
	if y.home ~= home and not y.scene and not y.todo[1] then
		y.home = home
		settle(y)
	end
	if y.todo[1] and not busy then
		busy = true
		(table.remove(y.todo, 1) :: () -> ())()
	end
	local middle = (base * CF(0, 4, 72)).Position
	local rare = if y.scene or mine and mine.yard == y then 1 elseif inCamp then every(middle, 48, 55) else 0
	-- Чужой двор вдали: зверь в нём размером с ноготь.
	rare = if rare == 2 then 3 elseif rare == 3 then 6 else rare
	y.owed = min(y.owed + dt, 0.3)
	if rare == 0 or (frames + plot) % rare ~= 0 then
		return busy
	end
	dt = y.owed
	y.owed = 0
	local clock, held = clockOf(y)
	local char = player.Character
	local boss = char and char:FindFirstChild("HumanoidRootPart") :: BasePart?
	local mark = player:GetAttribute("Yard") :: string?
	if mark ~= y.mark then
		y.mark, y.hello = mark, mark ~= nil and string.sub(mark, -1) == "h"
	end
	local eye: Vector3? = if boss then boss.Position + V3(0, 1.5, 0) else nil
	local s = y.scene
	if s then
		eye = (s.cuddle.base * CF(0, 4, -5)).Position
	elseif y.turn and mine and mine.yard == y then
		local root = Env.player.Character and Env.player.Character:FindFirstChild("HumanoidRootPart") :: BasePart?
		eye = if root then root.Position + V3(0, 1.5, 0) else eye
	end
	for _, pet in y.pets do
		if s or every(pet.at.Position, pet.rig.height, math.huge) > 0 or held or pet.c < 0 or pet.owed > 0.5 then
			local me = y.near == pet.role and y.turn ~= nil
			Life.step(y :: any, pet, dt + pet.owed, clock, held, if me and not pet.hold then y.turn else eye, if me then "me" elseif y.hello then "hello" else "watch")
			pet.owed = 0
		else
			pet.owed += dt
		end
	end
	if s then
		if s.double then
			veil(s, 1)
		else -- ушёл: зверь провожает взглядом живого
			local head = s.char:FindFirstChild("Head") :: BasePart?
			s.cuddle.guest = if head then head.Position else s.cuddle.guest
		end
		Cuddle.step(s.cuddle, dt)
		if s.cuddle.done or not s.char.Parent then
			finish(y)
		end
	end
	-- Мяч катится ровно по своему пути.
	local ball = y.ball
	if ball then
		local at = base * (Life.ball(clock))
		local was = y.spot or at
		local way = (at - was) * V3(1, 0, 1)
		if way.Magnitude > 0.003 and way.Magnitude < 6 then
			y.roll = CFrame.fromAxisAngle(Vector3.yAxis:Cross(way.Unit), way.Magnitude / 1.5) * y.roll
		end
		if y.spot == nil or way.Magnitude > 0.003 then
			table.insert(moveParts, ball)
			table.insert(moveFrames, CF(at) * y.roll)
		end
		y.spot = at
	end
	if y.dig and y.dig.Enabled then
		y.digOff -= dt
		y.dig.Enabled = y.digOff > 0 and not held
	end
	if rare == 1 then
		local t = os.clock()
		for _, flag in y.flags do
			local gust = 0.5 + 0.5 * math.noise(t * 0.35 + flag.seed * 0.12, plot)
			table.insert(moveParts, flag.part)
			table.insert(moveFrames, flag.at * A(0.16 + 0.55 * gust + 0.12 * sin(t * 3.1 + flag.seed), 0.1 * sin(t * 2.3 + flag.seed * 2), 0) * CF(0, -1.7, 0))
		end
		local me = Env.player.Character and Env.player.Character:FindFirstChild("HumanoidRootPart") :: BasePart?
		offer(y, if me then me.Position else nil, held)
	end
	return busy
end
function Yard.tick(dt: number)
	melt(dt)
	handle(dt)
	lens(dt)
end

return Yard
