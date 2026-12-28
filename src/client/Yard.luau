--!strict
-- Двор у дороги (сам двор строит YardLand). Живут в нём питомцы не из упряжки (YardLife), их можно погладить (Cuddle).
-- Строится по одной вещи за кадр. Далёкое и невидимое не считается.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")
local Shared = ReplicatedStorage:WaitForChild("Shared")
local Rules = require(Shared:WaitForChild("Yard"))
local Trek = require(Shared:WaitForChild("Trek"))
local PetData = require(Shared:WaitForChild("PetData"))
local Plots = require(Shared:WaitForChild("Plots"))
local Zones = require(Shared:WaitForChild("Zones"))
local Net = require(ReplicatedStorage:WaitForChild("LihFolk"):WaitForChild("Net"))
local Alive = require(script.Parent.Alive)
local Bodies = require(script.Parent.Bodies)
local Cuddle = require(script.Parent.Cuddle)
local Props = require(script.Parent.cuddles.Props)
local Double = require(script.Parent.Double)
local Env = require(script.Parent.Env)
local Fx = require(script.Parent.Fx)
local Hud = require(script.Parent.Hud)
local L = require(script.Parent.L10n)
local Lake = require(script.Parent.Lake)
local Land = require(script.Parent.YardLand)
local Life = require(script.Parent.YardLife)
local Make = require(script.Parent.Make)
local Rig = require(script.Parent.Rig)
local Sound = require(script.Parent.Sound)
local State = require(script.Parent.State)
local Ui = require(script.Parent.Ui)
local Ask = require(script.Parent.YardAsk)
local Visit = require(script.Parent.YardVisit)
local Wide = require(script.Parent.YardWide)

local Yard = { worked = -1, way = nil :: Cuddle.Way? } -- worked: в какой кадр зверь во дворе брал позу; way: последняя выбранная сцена с её камерой, для проверок
local V3, CF, A = Vector3.new, CFrame.new, CFrame.Angles
local sin, cos, pi, abs, max, min = math.sin, math.cos, math.pi, math.abs, math.max, math.min
local ease = Life.ease
local moveParts, moveFrames = Rig.moveParts, Rig.moveFrames
local folder = Instance.new("Folder")
folder.Name = "Yards"

type Scene = { cuddle: Cuddle.Scene, pet: Life.Pet, char: Model, parts: { any }, mine: boolean, double: Double.Double?, live: Double.Double?, soft: number } -- double: пока игрок в сцене. live: с позы живого персонажа дублёр начинает, soft: сколько уже перетекает
type Item = {
	base: CFrame, plot: number, player: any, folder: Folder, fresh: boolean, key: string, home: string, pets: { Life.Pet }, by: { [string]: Life.Pet }, todo: { () -> () }, cue: (string, Life.Pet, number) -> (), foot: ((CFrame, string, number) -> ())?,
	ball: BasePart?, roll: CFrame, spot: Vector3?, flags: { { part: BasePart, at: CFrame, seed: number } }, dig: ParticleEmitter?, wheel: { part: BasePart, at: CFrame, turn: number, speed: number }?, pines: { { at: Vector3, high: number } }, digOff: number,
	owed: number, scene: Scene?, stop: { at: number, till: number }?, turn: Vector3?, prompt: ProximityPrompt?, handle: Part?, near: string?, asks: string?, mark: string?, hello: boolean, guest: number?, out: Visit.Out?, -- guest: кто из других сейчас гладит
}
local yards: { [any]: Item } = {}
Yard.all = yards
function Yard.now(): number -- съёмка подставляет своё время
	return Workspace:GetServerTimeNow()
end

-- Моё поглаживание: сначала зверь поворачивается ко мне, потом идёт сцена.
-- calm: стоял ли с начала: клавишу мог нажать на ходу.
local mine: { yard: Item, pet: Life.Pet, t: number, base: CFrame, way: Cuddle.Way, n: number, calm: boolean, wide: Wide.Shot?, ride: number, long: number, push: number, fov: number, out: number?, scene: Scene?, last: CFrame?, speed: number?, there: boolean }? = nil -- speed: скорость, пока его ведут к месту, there: дошёл
-- Сцены вида: первая полная, для первой встречи, дальше короткие.
local cuddles: any = script.Parent.cuddles
local WAYS: { [string]: string } = { storm_wolf = "Wolf", moss_shoebill = "Bird", frost_jerboa = "Jerboa", snow_markhor = "Markhor", frost_narwhal = "Narwhal", frost_mammoth = "Mammoth",
	leaf_pangolin = "Pangolin", grove_tortoise = "Tortoise", spirit_stag = "Stag", lava_babirusa = "Babirusa", candy_baku = "Baku",
	sun_lion = "Lion", ember_tarsier = "Tarsier", night_panther = "Panther",
	dune_ammit = "Ammit", celestial_qilin = "Qilin", yeti_king = "Yeti",
	sand_moloch = "Moloch", crystal_dimetrodon = "Dimetrodon", void_tarasque = "Tarasque", magma_therizino = "Therizino", dune_secretary = "Secretary",
	shroom_armadillo = "Armadillo", phoenix = "Phoenix", nebula_quetzal = "Quetzal", inferno_dragon = "Inferno", toxic_hydra = "Hydra", toxic_angler = "Angler", moon_moth = "Moth", crystal_nautilus = "Nautilus", prism_mantis = "Mantis", candy_glaucus = "Glaucus", candy_hippocampus = "Seahorse", candy_kraken = "Kraken", crystal_dragon = "Dragon", astral_leviathan = "Leviathan", star_anomalocaris = "Star",
}
local function wayOf(s: string, n: number): Cuddle.Way
	local name = WAYS[s]
	-- 1 полная, 2 и дальше короткие, 8 угощение, 9 мяч.
	local way: Cuddle.Way = if n == 1 then (require :: any)(cuddles[name]) elseif n >= Rules.TREAT then (require :: any)(cuddles[name .. (if n == Rules.BALL then "Ball" else "Treat")]) else (require :: any)(cuddles[name .. "Short"])[n - 1]
	local fit = (require :: any)(cuddles.Fit)[name]
	way.fit = if fit and fit[n] and fit[n][1] then fit[n] else nil
	return way
end
local played: { [string]: number } = {}
local function pick(s: string): number
	local data = State.data
	if not (data and data.met and data.met[s]) then
		return 1
	end
	local many = #Rules.TIME[s]
	local n = math.random(2, many)
	n = if n == played[s] then (if n < many then n + 1 else 2) else n
	played[s] = n
	return n
end
-- Игрок сам пошёл или прыгнул. Съёмка подставляет своё.
function Yard.steer(): boolean
	local char = Env.player.Character
	local hum = char and char:FindFirstChildOfClass("Humanoid")
	return hum ~= nil and (Lake.input().Magnitude > 0.1 or hum.Jump)
end

local function c(hex: string): Color3
	return Color3.fromHex(hex)
end
-- Звук во дворе слышен рядом.
local function hear(at: Vector3, name: string, pitch: number, loud: number)
	local far = (Env.camera().CFrame.Position - at).Magnitude
	if far < 75 then
		Sound.play(name, pitch, loud * (1 - far / 75))
	end
end
-- Голос питомца: каждый раз в 20–60 с, во всём лагере не чаще раза в 6–10 с, поэтому хором они не кричат.
local quiet, calm = setmetatable({}, { __mode = "k" }) :: { [any]: number }, 0
local function say(pet: Life.Pet, event: string, loud: number)
	local now = os.clock()
	if now >= calm and now >= (quiet[pet] or 0) and (Env.camera().CFrame.Position - pet.at.Position).Magnitude < 70 then
		calm, quiet[pet] = now + 6 + 4 * math.random(), now + 20 + 40 * math.random()
		Sound.voice(pet.s, event, pet.at.Position, loud, 75)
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
		say(pet, "big", 0.6)
	elseif name == "yip" then -- непоседа отвечает вожаку коротко
		say(pet, "call", 0.4)
	elseif name == "roar" then
		say(pet, "big", 0.5)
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
		say(pet, "puff", 0.6)
		puff(at * CF(0, 1.4, -2.5), 0.4)
	elseif name == "spout" or name == "toss" then -- нарвал пускает фонтан, мамонт сыплет снег себе на спину
		local up = name == "spout"
		local head = pet.rig:node(if up then "Head" else "Trunk4").Position + V3(0, if up then 1.5 else 0, 0)
		Fx.burst(CF(head) * A(if up then 0 else 0.5, 0, 0), if up then 16 else 12, { color = Color3.fromHex("FFFFFF"), color2 = Color3.fromHex("DFF1FF"), size = 1.3, life = 1, speed = if up then 22 else 13, smoke = true, gravity = 26, spread = 24 })
		hear(head, if up then "steam" else "snow_kick", 1.2, 0.4)
	elseif name == "trumpet" then
		shed(y, 1)
		say(pet, "big", 0.6)
	elseif name == "leaves" then -- с кроны и с веера сыплются листья и лепестки
		Fx.burst(at * CF(0, pet.rig.height * 0.9, 0) * A(pi, 0, 0), math.ceil(9 * k), { color = Color3.fromHex("8BD24A"), color2 = Color3.fromHex(if pet.s == "leaf_pangolin" then "E6C24D" else "FFB7D9"), size = 0.6, life = 1.9, speed = 4, gravity = 6, spread = 80 })
	elseif name == "dig" and y.dig then
		(y.dig.Parent :: BasePart).CFrame = at * CF(0, 0.5, 1.2) * A(0.9, 0, 0)
		y.dig.Enabled, y.digOff = true, k
		hear(at.Position, "snow_kick", 1.5, 0.35)
	end
end

local function drop(y: Item)
	if y.out then
		Visit.back(y.out)
		y.out = nil
	end
	for _, pet in y.pets do
		if pet.role ~= "visit" then
			pet.rig:destroy()
		end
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
				y.fresh = true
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

-- Что попадёт за головы. Доску с именем на столбах сцена убирает из кадра сама (board), прочие столбы режут кадр, логово, огонь и ёлки его украшают: x, полуширина, z.
local UGLY = { V3(-30.3, 1.2, 97), V3(30.3, 1.2, 97), V3(-29.5, 1, 3), V3(29.5, 1, 3) }
local NICE = { V3(-19.3, 10, 83), V3(22.5, 4, 36), V3(19, 8, 82) }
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
		if deep < 0 and deep > -far and side < 1.1 then -- между камерой и сценой столбу не место вовсе
			cost += 12
		elseif deep >= 0 then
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
	return cost + max(0, abs(back.X) - 29.5, back.Z - 96) * 0.7 + max(0, -8 - back.Z) * 0.3
end

local HOOP = V3(-26.5, 3.6, 14.5) -- цирковой обруч: опоры у него нет, а в кадр лезет
-- Что закрывает вид: x, полширины, z; вторым списком высота.
local function high(y: Item, pet: Life.Pet): ({ Vector3 }, { number })
	local up: { number } = if (y :: any).level > 1 then { 5.5, 8 } else { 5.5 }
	local tall: { Vector3 } = if (y :: any).level > 1 then { V3(22.5, 3.4, 36), HOOP } else { V3(22.5, 3.4, 36) }
	for _, k in Land.solid(y) do
		if k[4] > 2.4 then
			table.insert(up, k[4] + 0.5)
			table.insert(tall, V3(k[1], min(k[3], k[5] or k[3]) / 2 + (if k[4] < 8 then 0.5 else 2.2), k[2])) -- на столбах висят обруч и вертушка
		end
	end
	for _, other in y.pets do
		if other ~= pet then
			local at = y.base:PointToObjectSpace(other.at.Position)
			table.insert(up, other.rig.height)
			table.insert(tall, V3(at.X, other.rig.height * 0.35, at.Z))
		end
	end
	return tall, up
end
-- Камера угощения и мяча: если между ней и сценой встаёт огонь, доска или сосед, она в этом месте едет ближе и шире.
local function closer(y: Item, pet: Life.Pet, way: Cuddle.Way, here: Vector3, turn: number): Cuddle.Way
	local tall = high(y, pet)
	local function room(k: { number }): number
		local eye, see = here + turned(turn, V3(k[2], 0, k[4])), here + turned(turn, V3(k[5], 0, k[7]))
		local dir, full, free = (eye - see).Unit, (eye - see).Magnitude, 1
		for _, w in tall do
			local to = V3(w.X - see.X, 0, w.Z - see.Z)
			local along, side = to:Dot(dir), to:Cross(dir).Magnitude
			if side < w.Y and to.Magnitude > w.Y and along > 0 then
				free = min(free, (along - math.sqrt(w.Y * w.Y - side * side) - 0.4) / full)
			elseif along > w.Y and full > along and side < w.Y + min(full - along, 6) * 0.5 then -- сбоку, но у самого объектива: закрыла бы полкадра
				free = min(free, max(0.72, along / full))
			end
		end
		return math.clamp(free, 0.4, 1)
	end
	local cam: any, list, frees = way.cam, {}, {}
	for i, k in cam do
		frees[i] = room(k)
		local to = cam[i + 1]
		for u = 0.25, if to then 0.75 else 0, 0.25 do
			local mid = {}
			for j = 1, 8 do
				mid[j] = k[j] + (to[j] - k[j]) * u
			end
			frees[i] = min(frees[i], room(mid))
		end
	end
	for i, k in cam do
		local f = min(frees[i], frees[i - 1] or 1)
		list[i] = { k[1], k[5] + (k[2] - k[5]) * f, k[6] + (k[3] - k[6]) * f, k[7] + (k[4] - k[7]) * f, k[5], k[6], k[7], min(74, k[8] / f ^ 0.7) }
	end
	local new = table.clone(way)
	new.cam = list
	return new
end

-- Чего сцена не задевает (x, радиус, z): walls камерой и гостем, bars дорогой с запасом, firm: сами вещи и тела, без запаса.
local HALF, OVER = Rules.HALF - 4, Rules.TO - 4
local function around(y: Item, pet: Life.Pet, near: boolean): ({ Vector3 }, { Vector3 }, { Vector3 })
	local bars: { Vector3 }, firm: { Vector3 } = {}, {}
	local walls: { Vector3 } = { V3(-19.3, 14, 84), V3(19, 9, 82), V3(22.5, 4, 36), V3(-28.5, 5, 38.5) } -- x, радиус, z
	for _, p in y.pines do
		local at = y.base:PointToObjectSpace(p.at)
		table.insert(walls, V3(at.X, 4.5, at.Z))
	end
	if near and (y :: any).level > 1 then
		table.insert(walls, HOOP)
	end
	for _, k in if near then Land.solid(y) else {} do
		if k[4] >= 8 then
			table.insert(walls, V3(k[1], 4, k[2]))
		end
	end
	for _, other in y.pets do
		if other ~= pet then
			local at = y.base:PointToObjectSpace(other.at.Position)
			if other.role ~= "visit" then
				local x, z = Rules.place(other.role, Rules.rest(other.role, other.c))
				at = V3(x + other.push.X, 0, z + other.push.Z)
			elseif other.c >= 0 then -- зверь из упряжки: где остановится, когда двор замрёт. За спиной у камеры его давно не двигали
				at = other.path(other.rest((other.c + other.owed) % Rules.LONG) % Rules.LONG).at.Position
			end
			table.insert(walls, V3(at.X, other.rig.height * 0.42, at.Z))
			table.insert(firm, V3(at.X, other.rig.height * 0.35, at.Z))
		end
	end
	local ball = Life.ball(pet.c)
	table.insert(walls, V3(ball.X, 1.6, ball.Z))
	-- Сцена с разбегом: по всей дороге ни вещей, ни людей, ни забора.
	if near then
		for _, k in Land.solid(y) do
			table.insert(firm, V3(k[1], max(k[3], k[5] or 0) * 0.5, k[2]))
			table.insert(bars, V3(k[1], max(k[3], k[5] or 0) * 0.6, k[2]))
		end
		for _, p in Env.players() do
			local who = p ~= Env.player and p.Character and p.Character:FindFirstChild("HumanoidRootPart") :: BasePart?
			if who then
				local at = y.base:PointToObjectSpace(who.Position)
				table.insert(bars, V3(at.X, 2.5, at.Z))
				table.insert(firm, V3(at.X, 1.5, at.Z))
			end
		end
		table.move(walls, 1, #walls, #bars + 1, bars)
	end
	return walls, bars, firm
end
-- Глубже всего сцена, повёрнутая так, заходит в чужую вещь, зверя или забор.
local function deep(way: Cuddle.Way, here: Vector3, turn: number, firm: { Vector3 }): number
	local worst = -9
	for _, r in way.room or { V3(0, 3, 0), V3(way.spot.X, 1.5, way.spot.Y) } do
		local p = here + turned(turn, V3(r.X, 0, r.Z))
		for _, w in firm do
			worst = max(worst, w.Y + r.Y - V3(p.X - w.X, 0, p.Z - w.Z).Magnitude)
		end
		worst = max(worst, abs(p.X) + r.Y - Rules.HALF, 3 + r.Y - p.Z, p.Z + r.Y - Rules.TO + 3)
	end
	return worst
end
-- Есть ли сцене место здесь и сейчас.
local TIGHT = 0.7
local function fits(y: Item, pet: Life.Pet, way: Cuddle.Way): boolean
	local _, here = Life.halt(pet)
	local _, _, firm = around(y, pet, true)
	for i = 0, 62 do
		if deep(way, here, i * pi / 31, firm) < TIGHT then
			return true
		end
	end
	return false
end
Yard.fits = fits -- для проверок

-- Куда повернуть сцену: игрок остаётся со своей стороны, камера и его путь не задевают ни построек, ни соседей, фон за головами чистый.
-- here: где зверь встанет, в осях двора.
local function choose(y: Item, pet: Life.Pet, way: Cuddle.Way, me: Vector3, here: Vector3, near: boolean): (CFrame, Cuddle.Way)
	local to = (y.base:PointToObjectSpace(me) - here) * V3(1, 0, 1)
	local spot = V3(way.spot.X, 0, way.spot.Y)
	local first = math.atan2(-to.X, -to.Z) - math.atan2(-spot.X, -spot.Z)
	local walls, bars, firm = around(y, pet, near)
	local room = way.room
	local best, most = first, math.huge
	for i = 0, if room then 62 else 22 do
		local turn = first + (if i % 2 == 0 then 1 else -1) * ((i + 1) // 2) * (if room then 0.1 else 0.2)
		local cost = abs(turn - first) * (if way.long > 6 then 4 else 12) -- короткую встречу не растягивают обходом вокруг зверя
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
			if way.far then -- камера бежит следом: огонь и соседи не должны встать между ней и сценой
				for u = 0, 0.85, 0.17 do
					check(eye:Lerp(see, u), 0.6, 5)
				end
			end
			cost += backdrop(y, eye, see, k[8]) / #(way.cam :: any) * (if way.long > 6 then 3 else 1.5)
		end
		check(here + turned(turn, spot), 2, 3)
		for _, r in room or {} do
			local p = here + turned(turn, V3(r.X, 0, r.Z))
			for _, w in bars do
				cost += 12 * max(0, w.Y + r.Y - V3(p.X - w.X, 0, p.Z - w.Z).Magnitude)
			end
			cost += 6 * (max(0, abs(p.X) + r.Y - HALF) + max(0, 4 + r.Y - p.Z) + max(0, p.Z + r.Y - OVER) + 8 * (Rules.high(p.X, p.Z) - Rules.FLOOR))
		end
		if near and cost < most then
			local into = deep(way, here, turn, firm)
			cost += 60 * max(0, into - TIGHT + 0.2) + (if into < TIGHT then 0 else 1000)
		end
		if cost < most then
			best, most = turn, cost
		end
	end
	local base = y.base * CF(here.X, Rules.high(here.X, here.Z), here.Z) * A(0, best, 0)
	return base, if near then closer(y, pet, way, here, best) else way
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
	local wait = not Life.ready(pet) -- гость на месте, а зверь ещё поворачивается: достаёт угощение, подкидывает мяч
	if not wait then
		Life.take(pet)
	end
	local s: Scene = { cuddle = Cuddle.new(way, pet.rig, base, double, from, wait), pet = pet, char = char, parts = parts, mine = own, double = double, live = Double.of(char), soft = 0 }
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
		Props.close(s.cuddle)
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

local RIDE = 1 -- к этой секунде сцены общий план перешёл в её камеру
local LATE = 3.2 -- дольше игрока к месту не ведём: дорогу что-то загородило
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

-- Доска с именем стоит над проходом у самого двора. Пока я глажу, её не видно.
Yard.boards = {} :: { [any]: Model }
local function board(y: Item, on: boolean)
	local model = Yard.boards[y.player]
	for _, o in if model then model:GetDescendants() else {} do
		if o:IsA("BasePart") then
			o.LocalTransparencyModifier = if on then 0 else 1
		elseif o:IsA("LayerCollector") then
			o.Enabled = on
		end
	end
end

local function aspect(): number
	local size = Env.camera().ViewportSize
	return math.clamp(size.X / max(1, size.Y), 1.2, 2.2)
end
-- Общий план, пока гость идёт.
local function wide(y: Item, pet: Life.Pet, way: Cuddle.Way, base: CFrame, me: Vector3): Wide.Shot
	local p = base:PointToObjectSpace(me) * V3(1, 0, 1)
	local goal = Cuddle.door(way, p)
	local a, turn = math.atan2(p.X, p.Z), 0
	turn = (math.atan2(goal.X, goal.Z) - a + pi) % (2 * pi) - pi
	local walk = {}
	for u = 0, 1, 0.2 do
		local far = p.Magnitude + (goal.Magnitude - p.Magnitude) * u
		table.insert(walk, V3(sin(a + turn * u), 0, cos(a + turn * u)) * far)
	end
	local r: number, tall: number = 0, pet.rig.height
	local wing = {}
	for _, node in pet.rig.nodes :: any do
		local bone = pet.rig:node(node.name).Position
		if node.parent and string.sub(node.name, 1, 4) == "Wing" then -- перья идут и дальше последней кости
			local root = pet.rig:node((pet.rig.nodes :: any)[node.parent].name).Position
			for k = 0.5, 1.5, 0.5 do
				local p = base:VectorToObjectSpace(root:Lerp(bone, k) - pet.at.Position)
				table.insert(wing, p)
			end
		end
		local at = bone - pet.at.Position
		r, tall = max(r, (at * V3(1, 0, 1)).Magnitude) :: number, max(tall, at.Y + 0.16 * pet.rig.height) :: number
	end
	r += 0.12 * pet.rig.height + ((base:PointToObjectSpace(pet.at.Position)) * V3(1, 0, 1)).Magnitude -- ещё тормозит до своего места
	local here = y.base:ToObjectSpace(base)
	local block = {}
	local tops, up = high(y, pet)
	for i, w in tops do
		local at = here:PointToObjectSpace(V3(w.X, 0, w.Z))
		table.insert(block, { at.X, w.Y, at.Z, up[i] })
	end
	local ball = here:PointToObjectSpace((Life.ball(pet.c)))
	table.insert(block, { ball.X, 1.9, ball.Z, 3.6 })
	-- Пока гость идёт, зверь тормозит у своего места и поворачивается к нему, крылья метут вместе с ним.
	local off = base:PointToObjectSpace(pet.at.Position)
	local wings, look = {}, base:VectorToObjectSpace(pet.at.LookVector)
	local spin = math.atan2(-look.X, -look.Z)
	local slow = (0.6 + 0.34 * abs(spin)) / max(0.3, (goal - p).Magnitude / 15) -- во сколько раз дольше он поворачивается, чем гость идёт
	for i = 1, if wing[1] then 6 else 0 do
		local list = {}
		for k, q in wing do
			list[k] = turned(-spin * (i - 1) / 5, q) + off * max(0, 1 - (i - 1) / 2)
		end
		local at = 1 + math.round((i - 1) * slow)
		for k = at - 1, at + 1 do -- гость может оказаться на шаг раньше или позже
			if k == at or k > 0 and k <= #walk then
				table.insert(wings, { at = walk[min(#walk, k)], list = list })
			end
		end
	end
	local next = base:PointToObjectSpace((Cuddle.camera({ way = way, base = base, t = RIDE } :: any)).Position)
	return Wide.pick(walk, r, tall, aspect(), next, wings, 0.13 * pet.rig.height, block, function(eye: Vector3, see: Vector3, fov: number): number
		local e, to = here * eye, here * see
		return backdrop(y, e, to, fov) + 6 * (max(0, abs(e.X) - 26) + max(0, 4 - e.Z) + max(0, e.Z - 92))
	end)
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
	local which = n or pick(pet.s)
	local way = wayOf(pet.s, which)
	local clock = clockOf(y)
	y.stop = { at = clock, till = os.clock() + LATE + 1 }
	local base: CFrame
	base, way = choose(y, pet, way, root.Position, Life.call(pet), which >= Rules.TREAT)
	Yard.way = way
	y.turn = (base * CF(0, 0, -12)).Position
	local cam = Env.camera()
	mine = { yard = y, pet = pet, t = 0, base = base, way = way, n = which, calm = false, fov = cam.FieldOfView, out = nil, scene = nil, last = nil, speed = nil, there = false, wide = if which >= Rules.TREAT then wide(y, pet, way, base, root.Position) else nil, ride = 0, long = RIDE, push = 0 }
	y.near, y.hello = role, false
	if which == 1 or which >= Rules.TREAT then
		Hud.show(false) -- короткая сцена кнопок не прячет
	end
	cam.CameraType = Enum.CameraType.Scriptable
	board(y, false)
	Sound.play("near", 1.5, 0.3)
	local _, yaw = y.base:ToObjectSpace(base):ToEulerAnglesYXZ()
	local at = y.base:PointToObjectSpace(base.Position)
	Net.Send("Yard.Pet", player.UserId, role, which, at.X, at.Z, yaw)
end

-- Игрок сам идёт к месту, обходя зверя по кругу, и встаёт к нему лицом.
local function approach(m: any, root: BasePart, hum: Humanoid, dt: number)
	if not m.speed then
		m.speed, hum.AutoRotate = hum.WalkSpeed, false
	end
	local p = m.base:PointToObjectSpace(root.Position) * V3(1, 0, 1)
	local goal, yaw = Cuddle.door(m.way, p)
	local r = max(1, p.Magnitude)
	local round = (math.atan2(goal.X, goal.Z) - math.atan2(p.X, p.Z) + pi) % (2 * pi) - pi
	local v = V3(p.Z, 0, -p.X) / r * round * max(r, goal.Magnitude) + p / r * (goal.Magnitude - r)
	local far = v.Magnitude
	m.there = m.there or far < 0.5
	v = if m.there then Vector3.zero else m.base:VectorToWorldSpace(v / far * math.clamp(far * 7, 6, 22))
	local _, now = root.CFrame:ToEulerAnglesYXZ()
	local _, face = m.base:ToEulerAnglesYXZ()
	face = if far > 1.5 and not m.there then math.atan2(-v.X, -v.Z) else face + yaw
	Lake.move({ hum = hum, root = root }, v.X, v.Z, now + ((face - now + pi) % (2 * pi) - pi) * (1 - math.exp(-12 * dt)))
end
local function halt(m: any)
	local char = Env.player.Character
	local hum = char and char:FindFirstChildOfClass("Humanoid")
	if m.speed and hum then
		hum.WalkSpeed, hum.AutoRotate = m.speed, true
		hum:Move(Vector3.zero, false)
	end
	m.speed = nil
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
			for i = 1, 16 do -- за спиной должен быть двор, а не ограда: иначе чуть в сторону
				local p = m.yard.base:PointToObjectSpace(home.Position)
				if p.Z > 2 and p.Z < 94 and abs(p.X) < 27 then
					break
				end
				local way = A(0, (if i % 2 == 0 then 1 else -1) * ((i + 1) // 2) * 0.35, 0) * look
				home = CFrame.lookAt(head - way * 12 + V3(0, 4.5, 0), head)
			end
			cam.CFrame, cam.FieldOfView = last:Lerp(home, u), fov + (m.fov - fov) * u
		end
		if u >= 1 or not root then
			cam.CameraType, cam.FieldOfView = Enum.CameraType.Custom, m.fov
			board(m.yard, true)
			mine = nil
		end
		return
	end
	-- Пока игрок подходит, камера держит в кадре и его.
	local walker = if m.scene and m.scene.double then m.scene.double.root else root
	if walker and not m.wide then
		at = at:Lerp(CFrame.lookAt(at.Position, walker.Position + V3(0, 1, 0)), 0.45 * (1 - ease((m.t - 1) / 1.4)))
	end
	local shot = m.wide
	if shot then
		local c = m.scene and m.scene.cuddle
		at, fov = Cuddle.camera(if c then c else { way = m.way, base = m.base, t = 0 } :: any)
		-- Чем дальше объезжать, тем раньше тронулась: пока гость ждёт, но уже стоит.
		local a, b = shot.eye, m.base:PointToObjectSpace(at.Position)
		local ride = RIDE + 0.6 * math.clamp((abs((math.atan2(a.X, a.Z) - math.atan2(b.X, b.Z) + pi) % (2 * pi) - pi) - 0.8) / 1.4, 0, 1)
		m.long = if m.ride == 0 then ride else m.long
		ride = m.long
		if c and (not c.wait or c.left < ride - RIDE) then
			m.ride += dt
		end
		local points = {}
		if m.ride < ride and root then
			local walker = if m.scene and m.scene.double then m.scene.double.root else root
			local right = Env.camera().CFrame.RightVector * 1.6
			points = { walker.Position + right + V3(0, 2.4, 0), walker.Position - right + V3(0, 2.4, 0), walker.Position + right - V3(0, 3, 0), walker.Position - right - V3(0, 3, 0) }
			for _, node in m.pet.rig.nodes :: any do
				table.insert(points, m.pet.rig:node(node.name).Position)
			end
		end
		if m.ride == 0 then
			Wide.hold(shot, m.base, points, aspect(), dt)
		end
		if m.ride < ride then
			at, fov = Wide.ride(m.base, shot, at, fov, ease(m.ride / ride))
		end
		-- Раскрыл крыло у самого объектива: камера отступает, потом возвращается.
		local near = 0
		for _, p in points do
			near = max(near, 6.9 + 0.08 * m.pet.rig.height - (p - at.Position).Magnitude)
		end
		m.push += (near - m.push) * (1 - math.exp(-dt * (if near > m.push then 14 else 2)))
		at *= CF(0, 0, m.push)
	end
	-- Склейка: облёт задевал хвосты, игрока и столбы помоста.
	cam.CFrame, cam.FieldOfView = at * Fx.shakeOffset(dt), fov
	m.last = cam.CFrame
end

-- Сцена кончилась или игрок пошёл: кнопки и камера снова его.
local function let(m: any, early: boolean)
	halt(m)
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
	if go and (m.calm or m.t > 0.35) or not root or m.n > 1 and m.n < Rules.TREAT and not Hud.free() then
		let(m, true)
	elseif not m.scene then
		local hum = (char :: Model):FindFirstChildOfClass("Humanoid")
		if m.t > LATE + 1.3 or not hum then
			let(m, true)
			return
		end
		approach(m, root :: BasePart, hum, dt)
		local left = Life.left(m.pet)
		if left and (left == 0 or m.wide and m.there) and m.t > 0.35 and (m.there or m.t > LATE) and not m.yard.scene then
			halt(m)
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
		board(m.yard, true)
		mine = nil
		melt(1)
	end
end

-- Кто-то другой гладит: сцена та же, без камеры.
local told: { [any]: number } = setmetatable({}, { __mode = "k" }) :: any -- подряд от одного гостя не пишем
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
	if owner == Env.player and guest and guest ~= owner and os.clock() > (told[guest] or 0) then
		told[guest] = os.clock() + 8
		Hud.toast(L.t(if info.n == Rules.BALL then "yard_played" elseif info.n == Rules.TREAT then "yard_fed" else "yard_petted", guest.DisplayName, L.name(PetData.pets[info.s])), nil, nil, true)
	end
	local y = owner and yards[owner]
	local pet = y and y.by[info.role]
	if not y or not pet or not guest or guest == Env.player or not guest.Character then
		return
	end
	if mine and mine.yard == y and not mine.out then -- нажали вдвоём, сервер взял его
		let(mine, true)
	end
	y.turn = nil
	local base = y.base * CF(info.x, Rules.high(info.x, info.z), info.z) * A(0, info.yaw, 0)
	y.turn, y.near = (base * CF(0, 0, -12)).Position, info.role
	Life.call(pet, V3(info.x, 0, info.z))
	y.guest = info.by
	local till = os.clock() + LATE
	local way = wayOf(pet.s, info.n)
	local function here(): boolean -- гость ещё идёт к месту своими ногами
		local char: any = (guest :: any).Character
		local root = char and char:FindFirstChild("HumanoidRootPart")
		local p = root and base:PointToObjectSpace(root.Position) * V3(1, 0, 1)
		return p == nil or ((Cuddle.door(way, p)) - p).Magnitude < 1.2
	end
	task.spawn(function()
		while (y.scene or not ((Life.ready(pet) or info.n >= Rules.TREAT and Life.left(pet) ~= nil) and here())) and os.clock() < till do
			task.wait()
		end
		if yards[owner] == y and y.by[info.role] == pet and not y.scene and y.guest == info.by and guest.Character then
			start(y, pet, way, base, guest.Character, false)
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
	Net.On("Yard.Petted", seen)
	Net.On("Yard.Left", gone)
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
	if y.scene then
		Props.close(y.scene.cuddle)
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
	Yard.boards[player] = if player.Parent then Yard.boards[player] else nil
end

-- Кого позвать кнопкой: ближайший, бежит он или стоит. Кнопка одна на весь двор и ездит за ним. Выбранного держится с запасом, чтобы не мигала.
local asking: Item?, asked = nil :: Item?, false
-- Маленькие кнопки вида: чем угощают и мяч.
local FOOD: { [string]: string } = { frost_jerboa = "treat_nut", snow_markhor = "treat_hay", leaf_pangolin = "treat_honey", storm_wolf = "treat_bone", phoenix = "treat_corn", night_panther = "treat_fish" }
local extra: { [string]: { Ask.More } } = {}
-- Сцена с разбегом идёт по ровному: пока зверь на горке или вот-вот туда прыгнет, её не предлагаем.
local function level(pet: Life.Pet): boolean
	for ahead = 0, 2, 0.5 do
		local x, z = Rules.place(pet.role, (pet.c + ahead) % Rules.LONG)
		if Rules.high(x, z) > Rules.FLOOR + 0.1 then
			return false
		end
	end
	return true
end
local MORE = { [Rules.TREAT] = "treat", [Rules.BALL] = "ball" }
-- Есть ли сцене место у этого зверя. Проверяется три раза в секунду; пропало место, кнопки нет, а вернётся она, только когда место есть уже секунду.
local rooms: { [string]: { at: number, ok: boolean, since: number } } = {}
local function room(y: Item, pet: Life.Pet, n: number, dt: number): boolean
	local key = `{y.player.UserId}{pet.s}{n}`
	local now = os.clock()
	local one = rooms[key]
	if not one or now - one.at > 0.33 then
		local way = wayOf(pet.s, n)
		local ok = (not way.far or level(pet)) and fits(y, pet, way)
		if not one or now - one.at > 1.5 then
			one = { at = now, ok = ok, since = now }
			rooms[key] = one
		end
		one.at = now
		if ok == one.ok then
			one.since = now
		elseif not ok or now - one.since > 1 then
			one.ok, one.since = ok, now
		end
	end
	return one.ok
end
local function offer(y: Item, me: Vector3?, clock: number, held: boolean, dt: number)
	local best, who: any = Rules.REACH, nil
	if me and (not held or y.hello) and not mine and Hud.free() and Env.player:GetAttribute("Running") ~= true then
		for _, pet in y.pets do
			local far = ((pet.at.Position - me) * V3(1, 0, 1)).Magnitude - max(0, Bodies.trunk(pet.rig).far + 1.5 - Rules.REACH) -- к самым длинным ближе не подойти
			far -= if pet.role == y.asks then 4 else 0
			if far < best and pet.role ~= "visit" and (pet.owed < 0.5 or pet.role == y.asks) then -- owed: он за спиной у камеры, и где он сейчас, экран не знает
				best, who = far, pet
			end
		end
	end
	y.asks = if who then who.role else nil
	if who and not y.prompt then
		y.handle = Make.anchor(who.at, y.folder)
		local prompt = Ui.new("ProximityPrompt", { ActionText = "", ObjectText = "", MaxActivationDistance = Rules.REACH + 8, RequiresLineOfSight = false, Enabled = false, Style = Enum.ProximityPromptStyle.Custom, KeyboardKeyCode = Enum.KeyCode.E, GamepadKeyCode = Enum.KeyCode.ButtonX }, y.handle) :: ProximityPrompt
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
			y.near = who.role
			table.insert(moveParts, y.handle :: Part)
			table.insert(moveFrames, CF(who.at.Position + V3(0, who.rig.height * 0.42, 0)))
		end
	end
	if who and me then
		asking, asked = y, true
		local of = who.s
		for n in MORE do
			of ..= if Rules.time(who.s, n) and room(y, who, n, dt) then n else "_"
		end
		local more = extra[of]
		if not more then
			more = {}
			for n, id in MORE do
				if string.find(of, tostring(n), 1, true) then
					table.insert(more, { id = id, pic = if id == "ball" then "yard_ball" else FOOD[who.s], act = function()
						local now = asking
						if now and now.near then
							Yard.pet(now.player, now.near, n)
						end
					end })
				end
			end
			table.sort(more, function(p: any, q: any)
				return p.id > q.id
			end)
			extra[of] = more
		end
		Ask.show(who.s, who.at, who.rig.height, who.rig.size.Z / 2, me, dt, function()
			Yard.pet(y.player, y.near :: string)
		end, nil, more)
	end
end

-- Зверь из упряжки на прогулке: пришла очередь, вернулся, или надо срочно на место (stay).
local function visit(y: Item, team: { any }, stay: boolean, clock: number, held: boolean)
	local out = y.out
	if out and (stay or not table.find(team, out.p) or Visit.over(out, if held then Visit.OUT else clock)) then
		Visit.back(out)
		table.remove(y.pets, table.find(y.pets, out.pet))
		y.by.visit, y.out = nil, nil
	elseif not out and not stay and not held and not y.scene and not y.todo[1] and #team > 0 and Visit.due(clock) then
		local p = team[Visit.turn(y.plot, Yard.now(), #team)]
		local new = p and Visit.go(y, p, team)
		if new then
			table.insert(y.pets, new.pet)
			y.by.visit, y.out = new.pet, new
		end
	end
end

local turnOf, spare, crowd, count, posed = 0, 1, 0, 0, 0 -- posed: сколько поз уже в этом кадре. Кадр, сколько дальних поз в нём ещё можно, сколько дальних было в прошлом и насчитано в этом
-- every: раз в сколько кадров считать то, что стоит там-то (CampView). busy: на этом кадре уже что-то строили.
function Yard.update(player: any, base: CFrame, dt: number, inCamp: boolean, frames: number, every: (Vector3, number, number) -> number, busy: boolean, team: { any }, stay: boolean): boolean
	local plot = (player:GetAttribute("Plot") :: number?) or 1
	local y: any = yards[player]
	if y then
		if y.sleep and (frames + plot) % 4 ~= 0 and not y.scene and not (mine and mine.yard == y) then -- в кадре его нет: проверять каждый кадр незачем
			y.owed = min(y.owed + dt, 0.3)
			return busy
		elseif (frames + plot) % 12 == 0 then -- владелец открыл мир или сменил зверей: видно и через долю секунды
			y.look = true
		end
	end
	local worlds, stars = 0, 0
	local key = if y then y.key else ""
	if not y or y.look then
		worlds, stars = Zones.indexAt((player:GetAttribute("Best") :: number?) or 0), (player:GetAttribute("Rebirths") :: number?) or 0
		key = `{plot}|{worlds}|{stars}`
	end
	if y and y.key ~= key and not y.scene and not (mine and mine.yard == y) then
		Yard.drop(player)
		y = nil
	end
	if not y then
		local f = Instance.new("Folder")
		f.Name, f.Parent = "Yard_" .. player.Name, folder
		y = {
			base = base, plot = plot, player = player, folder = f, key = key, home = "", pets = {}, by = {}, todo = {}, cue = nil :: any, foot = nil, ball = nil, roll = CFrame.identity, spot = nil, flags = {}, dig = nil, wheel = nil, pines = {}, digOff = 0,
			owed = 0, fresh = false, look = true, sleep = false, scene = nil, stop = nil, turn = nil, prompt = nil, handle = nil, near = nil, asks = nil :: string?, mark = nil, hello = false, guest = nil,
		}
		y.cue = function(name: string, pet: Life.Pet, k: number)
			cue(y, name, pet, k)
		end
		y.foot = Land.foot
		yards[player] = y
		Land.build(y, worlds, stars)
	end
	local home = if y.look then Trek.landed((player:GetAttribute("Home") :: string?) or "", player:GetAttribute("Down") :: string?, Yard.now()) else y.home
	y.look = false
	if y.home ~= home and not y.scene and not y.todo[1] then
		y.home = home
		settle(y)
	end
	if y.todo[1] and not busy then
		busy = true
		(table.remove(y.todo, 1) :: () -> ())()
	end
	local clock, held = clockOf(y)
	visit(y, team, stay or not inCamp, clock, held)
	for _, pet in y.pets do
		if inCamp and pet.c >= 0 and pet.owed < 0.5 then -- где зверь за спиной у камеры, экран не знает
			Bodies.put(pet.rig, pet.at)
		end
	end
	local middle = (base * CF(0, 4, 46)).Position
	local rare = if y.scene or mine and mine.yard == y then 1 elseif inCamp then every(middle, 58, 55) else 0
	-- Чужой двор вдали: зверь в нём размером с ноготь.
	rare = if rare == 2 then 3 elseif rare == 3 then 6 else rare
	if player == Env.player then
		rare = min(rare, 1) -- своих видно всегда плавно
	end
	if rare ~= 1 and y.out and every(y.out.pet.at.Position, 20, math.huge) > 0 then
		rare = 1 -- двора в кадре нет, а прыгуна видно
	end
	if y.fresh then -- только что поселился: встать на место надо, даже если двора не видно, иначе он стоял бы в начале координат, посреди дороги
		rare, y.fresh = 1, false
	end
	y.owed = min(y.owed + dt, 0.3)
	y.sleep = rare == 0 and not y.scene and not y.todo[1] and not y.out
	if rare == 0 or (frames + plot) % rare ~= 0 then
		return busy
	end
	dt = y.owed
	y.owed = 0
	local lone = if inCamp and not y.scene and #y.pets > 0 then y.pets[math.random(#y.pets)] else nil
	if lone and lone.c >= 0 and math.random() < dt * 0.15 then
		say(lone, if math.random() < 0.7 then "call" else "soft", 0.4)
	end
	local char = player.Character
	local boss = char and char:FindFirstChild("HumanoidRootPart") :: BasePart?
	local mark = player:GetAttribute("Yard") :: string?
	if mark ~= y.mark then
		y.mark, y.hello = mark, mark ~= nil and string.sub(mark, -1) == "h"
	end
	local eye: Vector3? = if boss then boss.Position + V3(0, 1.5, 0) else nil
	local s = y.scene
	if s then
		eye = s.cuddle.wait and s.cuddle.see or (s.cuddle.base * CF(0, 4, -5)).Position
	elseif y.turn and mine and mine.yard == y then
		local root = Env.player.Character and Env.player.Character:FindFirstChild("HumanoidRootPart") :: BasePart?
		eye = if root then root.Position + V3(0, 1.5, 0) else eye
	end
	local eyes = Env.camera().CFrame.Position
	for i, pet in y.pets do
		local far = (pet.at.Position - eyes).Magnitude
		-- Вблизи на бегу поза каждый кадр (второму бегущему через кадр, если он не вплотную), стоя и дальше через кадр, вдали ещё реже: тело при этом едет плавно.
		-- Дальних много: каждый шевелится чуть реже, но не реже раза в 0,15 с, и на кадр приходится одна поза, кто дольше ждал.
		local skip = if s or y.turn then 1 elseif far < 28 and (posed == 0 or far < 16) and not held and pet.act.vel.Magnitude > 0.5 then 1 elseif far < 42 then 2 elseif far < 60 then (if pet.act.vel.Magnitude > 0.5 then 2 elseif far < 48 then 3 else 4) else math.clamp(crowd * 1.5, if far < 80 then (if pet.act.vel.Magnitude > 0.5 then 4 else 6) else 8, 9)
		local seen = every(pet.at.Position, pet.rig.height, math.huge) > 0
		local skin = (pet.rig :: any).skin :: BasePart?
		if skin and skin.CastShadow ~= (far < 95) then
			skin.CastShadow = far < 95
		end
		if frames ~= turnOf then
			turnOf, spare, crowd, count, posed = frames, math.ceil(count / 9), count, 0, 0
		end
		if seen and far >= 60 then
			count += 1
		end
		local late = pet.owed + dt < (skip - 0.5) / 60 or far >= 60 and spare <= 0
		-- Двое разом не считаются, если второй может подождать кадр. Когда кадры редкие, ждать уже заметно.
		late = late or skip > 1 and posed > 0 and dt < 1 / 45 and pet.owed + dt < (if far < 42 then skip + 3.5 else 9) / 60
		if pet.c >= 0 and pet.owed <= 0.5 and seen and late then
			pet.owed += dt
			if far < 70 or (frames + i) % 2 == 0 then
				Life.glide(pet)
			end
		elseif s or seen or y.turn or pet.c < 0 or pet.owed > 4 then -- кого не видно, тот живёт только по часам
			if pet.owed > 0.4 then
				table.clear(pet.act.legs)
			end
			local me = y.near == pet.role and y.turn ~= nil
			pet.lite = far > 42
			posed += 1
			Yard.worked = frames
			if far >= 60 then
				spare -= 1
			end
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
		if s.cuddle.wait then
			local left = Life.left(s.pet)
			if left == 0 then
				Life.take(s.pet)
				Cuddle.take(s.cuddle)
			else
				s.cuddle.left = left or 1
			end
		end
		Cuddle.step(s.cuddle, dt)
		if s.double and s.live and s.soft < 1 then -- первые мгновения перетекает из позы живого
			s.soft += dt / MELT
			Double.melt(s.double, s.live, 1 - ease(s.soft))
		end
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
		for _, flag in if frames % 2 == 0 then y.flags else {} do
			local gust = 0.5 + 0.5 * math.noise(t * 0.35 + flag.seed * 0.12, plot)
			table.insert(moveParts, flag.part)
			table.insert(moveFrames, flag.at * A(0.16 + 0.55 * gust + 0.12 * sin(t * 3.1 + flag.seed), 0.1 * sin(t * 2.3 + flag.seed * 2), 0) * CF(0, -1.7, 0))
		end
		local wheel = y.wheel
		if wheel then -- ветер налетает порывами, вертушка разгоняется и долго не останавливается
			local gust = max(0, math.noise(t * 0.21, plot * 3.1) + 0.35) * 9
			wheel.speed += (gust - wheel.speed) * (1 - math.exp(-dt * (if gust > wheel.speed then 1.6 else 0.45)))
			wheel.turn = (wheel.turn + wheel.speed * dt) % (2 * pi)
			table.insert(moveParts, wheel.part)
			table.insert(moveFrames, wheel.at * A(0, 0.14 * sin(t * 0.7), wheel.turn))
		end
		local me = Env.player.Character and Env.player.Character:FindFirstChild("HumanoidRootPart") :: BasePart?
		offer(y, if me then me.Position else nil, clock, held, dt)
	end
	return busy
end
function Yard.tick(dt: number)
	if asking and not asked then
		asking = nil
		Ask.hide()
	end
	asked = false
	Land.step(dt)
	melt(dt)
	Props.step(dt)
	handle(dt)
	lens(dt)
end

return Yard
