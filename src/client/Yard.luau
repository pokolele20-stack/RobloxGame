--!strict
-- Двор у дороги (сам двор строит YardLand, вещи YardDecor). Живут в нём питомцы не из упряжки (YardLife), их можно погладить (Cuddle). Куда идут, говорит план сервера (Shared/Walk).
-- Строится по одной вещи за кадр. Далёкое и невидимое не считается.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")
local Shared = ReplicatedStorage:WaitForChild("Shared")
local Mounts = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Mounts"))
local Rules = require(Shared:WaitForChild("Yard"))
local Decor = require(Shared:WaitForChild("Decor"))
local Walk = require(Shared:WaitForChild("Walk"))
local PetData = require(Shared:WaitForChild("PetData"))
local Zones = require(Shared:WaitForChild("Zones"))
local Net = require(ReplicatedStorage:WaitForChild("LihFolk"):WaitForChild("Net"))
local Bodies = require(script.Parent.Bodies)
local Turn = require(script.Parent.Turn)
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
local Play = require(script.Parent.Play)
local Rig = require(script.Parent.Rig)
local Kerb = require(Shared:WaitForChild("Kerb"))
local Sound = require(script.Parent.Sound)
local State = require(script.Parent.State)
local Ui = require(script.Parent.Ui)
local Ask = require(script.Parent.YardAsk)
local Door = require(script.Parent.YardDoor)
local Mill = require(script.Parent.YardMill)
local Stall = require(script.Parent.YardSled)
local Wide = require(script.Parent.YardWide)

local Yard = {
	way = nil :: Cuddle.Way?,
	brief = false, -- обучение: первое поглаживание короткое, полная сцена останется на потом
	saddle = false, -- обучение, шаг верхом: и у ждущего зверя большая кнопка «Верхом»
	ride = nil :: ((string) -> ())?, -- сесть верхом на своего питомца, ставит Mount
}
local V3, CF, A = Vector3.new, CFrame.new, CFrame.Angles
local sin, cos, pi, abs, max, min = math.sin, math.cos, math.pi, math.abs, math.max, math.min
local ease = Life.ease
local moveParts, moveFrames = Rig.moveParts, Rig.moveFrames
local folder = Instance.new("Folder")
folder.Name = "Yards"

type Scene = { cuddle: Cuddle.Scene, pet: Life.Pet, char: Model, parts: { any }, mine: boolean, double: Double.Double?, live: Double.Double?, soft: number } -- double: пока игрок в сцене. live: с позы живого персонажа дублёр начинает, soft: сколько уже перетекает
type Item = {
	base: CFrame, plot: number, player: any, folder: Folder, fresh: boolean, key: string, text: string?, tracks: { Walk.Track }, L: string?, list: { Decor.Thing }, F: Walk.Field?, pets: { Life.Pet }, by: { [string]: Life.Pet }, out: { [string]: Life.Pet }, stall: Stall.Stall?, mine: boolean, todo: { () -> () }, cue: (string, Life.Pet, number) -> (), foot: ((CFrame, string, number) -> ())?,
	flags: { { part: BasePart, at: CFrame, seed: number } }, dig: ParticleEmitter?, digOff: number,
	owed: number, over: boolean?, sleep: boolean, scene: Scene?, glad: boolean, stop: { mark: string, was: string?, till: number }?, clock: Rules.Clock, turn: Vector3?, prompt: ProximityPrompt?, handle: Part?, near: string?, asks: string?, hello: boolean, guest: number?, calm: number, toy: number?, press: (() -> ())?, rush: any, -- guest: кто из других сейчас гладит
	deck: any, run: Life.Pet?, off: Life.Pet?, call: { role: string, t: number, cut: boolean }?, age: number, -- общая дорожка: где стоит, кто на ней или бежит к ней, кого позвал хозяин. off: только что сошёл
}
local yards: { [any]: Item } = {}
Yard.all = yards
function Yard.now(): number -- съёмка подставляет своё время
	return Workspace:GetServerTimeNow()
end
function Yard.plan(player: any): string? -- и свой план
	local box = player:FindFirstChild("Walk") :: StringValue?
	return if box then box.Value else nil
end

-- Моё поглаживание: сначала зверь поворачивается ко мне, потом идёт сцена.
-- calm: стоял ли с начала: клавишу мог нажать на ходу.
local mine: { yard: Item, pet: Life.Pet, t: number, late: number, base: CFrame, way: Cuddle.Way, n: number, calm: boolean, wide: Wide.Shot?, ride: number, long: number, push: number, hid: boolean, fov: number, close: boolean, out: number?, scene: Scene?, last: CFrame?, speed: number?, there: boolean, path: { Vector3 }, still: number, at: Vector3, again: boolean }? = nil -- speed: скорость, пока его ведут к месту, there: дошёл, path: дорога вокруг вещей, still: сколько жмёт и не идёт
-- Сцены вида: первая полная, для первой встречи, дальше короткие.
local cuddles: any = script.Parent.cuddles
local unread: { any } = cuddles:GetChildren() -- сцены поглаживания читаются по одной за кадр: разом с появлением кнопки это рывок в 8–10 мс
local WAYS: { [string]: string } = { storm_wolf = "Wolf", moss_shoebill = "Bird", frost_jerboa = "Jerboa", snow_markhor = "Markhor", frost_narwhal = "Narwhal", frost_mammoth = "Mammoth",
	leaf_pangolin = "Pangolin", grove_tortoise = "Tortoise", spirit_stag = "Stag", lava_babirusa = "Babirusa", candy_baku = "Baku",
	sun_lion = "Lion", ember_tarsier = "Tarsier", night_panther = "Panther",
	dune_ammit = "Ammit", celestial_qilin = "Qilin", yeti_king = "Yeti",
	sand_moloch = "Moloch", crystal_dimetrodon = "Dimetrodon", void_tarasque = "Tarasque", magma_therizino = "Therizino", dune_secretary = "Secretary",
	shroom_armadillo = "Armadillo", phoenix = "Phoenix", nebula_quetzal = "Quetzal", inferno_dragon = "Inferno", toxic_hydra = "Hydra", toxic_angler = "Angler", moon_moth = "Moth", crystal_nautilus = "Nautilus", prism_mantis = "Mantis", candy_glaucus = "Glaucus", candy_hippocampus = "Seahorse", candy_kraken = "Kraken", crystal_dragon = "Dragon", astral_leviathan = "Leviathan", star_anomalocaris = "Star", walrus_pup = "Walrus",
}
local function wayOf(s: string, n: number, k: number): Cuddle.Way -- k: во сколько раз зверь крупнее мерок
	local name = WAYS[s]
	if not name or n == Rules.CLOSE then -- своих сцен нет (звери за Robux) или тесно: радуется на месте, читать нечего
		return {} :: any
	end
	-- 0 радуется на месте, 1 полная, 2 и дальше короткие, 8 угощение, 9 мяч.
	local way: Cuddle.Way = if n == 1 then (require :: any)(cuddles[name]) elseif n >= Rules.TREAT then (require :: any)(cuddles[name .. (if n == Rules.BALL then "Ball" else "Treat")]) else (require :: any)(cuddles[name .. "Short"])[n - 1]
	local fit = (require :: any)(cuddles.Fit)[name]
	way.fit = if fit and fit[n] and fit[n][1] then fit[n] else nil
	return Cuddle.sized(way, k)
end
local played: { [string]: number } = {}
local function pick(s: string): number
	if #Rules.TIME[s] == 0 then
		return Rules.CLOSE -- своих сцен у вида ещё нет: радуется на месте
	end
	local data = State.data
	if not Yard.brief and not (data and data.met and data.met[s]) then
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

-- Снег с ёлок двора: сыплется стеной и осыпается у ствола.
local function shed(y: Item, power: number)
	for i, t in y.list do
		if t.id == "fir" then
			task.delay(0.12 * (i % 6), function()
				local at, high = (y.base * Decor.at(t)).Position, Decor.items.fir.h
				Fx.burst(CF(at + V3(0, high * 0.62, 0)), math.floor(14 * power), { color = Color3.new(1, 1, 1), color2 = c("DCEBFA"), size = 1, life = 1.1, speed = 7, gravity = 34, spread = 120 })
				Fx.burst(CF(at + V3(0, high * 0.35, 0)), math.floor(8 * power), { color = Color3.new(1, 1, 1), size = 2, life = 1.2, speed = 5, gravity = 12, smoke = true })
			end)
		end
	end
end

local function cue(y: Item, name: string, pet: Life.Pet, k: number)
	local at = pet.at
	if (Env.camera().CFrame.Position - at.Position).Magnitude > 130 then
		return
	end
	local thing = pet.doing and pet.doing.thing
	Sound.thing(pet, if thing then thing.id else nil, name, at.Position, math.clamp(1.25 - pet.rig.height * 0.03, 0.8, 1.2), 0.6 * math.min(k, 1.3)) -- мелкий звучит выше
	if name == "thud" then
		puff(at, k)
	elseif name == "skid" then
		for i = 0, 2 do
			task.delay(i * 0.14, function()
				puff(pet.at * CF(0, 0.3, -pet.rig.height * 0.25), 1.2)
			end)
		end
	elseif name == "howl" then
		shed(y, 1.2)
		say(pet, "big", 0.6)
	elseif name == "yip" then -- непоседа отвечает вожаку коротко
		say(pet, "call", 0.4)
	elseif name == "roar" then
		say(pet, "big", 0.5)
	elseif name == "gust" then
		for i = 1, 6 do
			puff(at * A(0, i * pi / 3, 0) * CF(0, 0.3, -3.5 - k), 0.6 * k)
		end
	elseif name == "peck" then
		puff(at * CF(0, 0.2, -pet.rig.height * 0.6), 0.4)
	elseif name == "sneeze" then
		say(pet, "puff", 0.6)
		puff(at * CF(0, 1.4, -2.5), 0.4)
	elseif name == "spout" or name == "toss" then -- нарвал пускает фонтан, мамонт сыплет снег себе на спину
		local up = name == "spout"
		local head = pet.rig:node(if up then "Head" else "Trunk4").Position + V3(0, if up then 1.5 else 0, 0)
		Fx.burst(CF(head) * A(if up then 0 else 0.5, 0, 0), if up then 16 else 12, { color = Color3.fromHex("FFFFFF"), color2 = Color3.fromHex("DFF1FF"), size = 1.3, life = 1, speed = if up then 22 else 13, smoke = true, gravity = 26, spread = 24 })
	elseif name == "trumpet" then
		shed(y, 1)
		say(pet, "big", 0.6)
	elseif name == "leaves" then -- с кроны и с веера сыплются листья и лепестки
		Fx.burst(at * CF(0, pet.rig.height * 0.9, 0) * A(pi, 0, 0), math.ceil(9 * k), { color = Color3.fromHex("8BD24A"), color2 = Color3.fromHex(if pet.s == "leaf_pangolin" then "E6C24D" else "FFB7D9"), size = 0.6, life = 1.9, speed = 4, gravity = 6, spread = 80 })
	elseif name == "dig" and y.dig then
		(y.dig.Parent :: BasePart).CFrame = at * CF(0, 0.5, 1.2) * A(0.9, 0, 0)
		y.dig.Enabled, y.digOff = true, k
	end
end

-- Убегает в заезд: для двора его уже нет, на экране ещё бежит.
local function depart(y: Item, pet: Life.Pet, wait: number)
	Door.leave(y, pet, wait, Yard.now())
	y.out[pet.role] = pet
	if y.by[pet.role] == pet then
		y.by[pet.role] = nil :: any
	end
end
-- Вся упряжка: дорога каждому ищется в своём кадре. Отказали раньше, чем сорвался последний: остальные никуда не бегут (y.rush).
local function rush(y: Item, list: { Life.Pet })
	local key = {}
	y.rush = key
	for i, pet in list do
		task.delay((i - 1) * 0.045, function()
			if y.rush == key and yards[y.player] == y and y.by[pet.role] == pet and not pet.busy and not pet.extra then
				depart(y, pet, 0.05)
			end
			if i == #list and y.rush == key then
				y.rush = nil
			end
		end)
	end
end
local function part(y: Item, pet: Life.Pet) -- жилец ушёл из двора
	Life.over(pet)
	if y.out[pet.role] == pet then
		y.out[pet.role] = nil :: any
	end
	table.remove(y.pets, table.find(y.pets, pet))
	if y.by[pet.role] == pet then
		y.by[pet.role] = nil :: any
	end
	pet.rig:destroy()
end
local function drop(y: Item)
	while y.pets[1] do
		part(y, y.pets[1])
	end
	y.by, y.out = {}, {}
	if y.stall then
		Stall.destroy(y.stall)
		y.stall = nil
	end
end
-- Кого показывать: у себя всех, у соседа троих: сперва кто уже на виду (из упряжки тоже), потом первых по списку. Кадр телефона держится на этом.
local function shown(y: Item): { Walk.Track }
	if y.player == Env.player then
		return y.tracks
	end
	local by: { [string]: Walk.Track }, out: { Walk.Track } = {}, {}
	for _, k in y.tracks do
		by[k.role] = by[k.role] or k
	end
	local home = Rules.home(y.player:GetAttribute("Home") :: string?)
	for turn = 1, 3 do -- из упряжки; те, кто во дворе; остальные
		for _, one in home do
			local track, pet = by[one.role], y.by[one.role]
			if track and (#out < Rules.SEEN or turn == 2 and not y.sleep) and turn == (if not pet then 3 elseif pet.parked then 1 else 2) then
				table.insert(out, track)
			end
		end
	end
	y.over = #out > Rules.SEEN -- лишний на глазах не пропадёт: уберём, когда двора не видно
	return out
end
-- Новый план: тем, кто есть, новые пути, новых построить, лишних убрать. Сцену не рвёт.
local function settle(y: Item)
	local stay: { [any]: boolean } = {}
	local taken: { [string]: boolean } = {}
	local list = shown(y)
	for _, track in list do
		if taken[track.role] then
			continue -- у роли один путь: второй перебросил бы зверя через двор
		end
		taken[track.role] = true
		local pet = y.by[track.role]
		local out = y.out[track.role]
		if out then
			if y.player == Env.player then -- я нажал «Старт», а двор ещё не знает
				out.track = track
				continue
			end
			part(y, out)
		end
		local spot = if pet and pet.parked then Stall.spot(y.stall, track.role) else nil
		if pet and spot and pet.s == track.s and pet.m == track.m and pet.g == track.g then -- из упряжки домой
			pet.due = track -- побежит, когда до него дойдёт очередь (stable). Вырос за заезд: прибежит прежним, вырастет уже дома
			stay[pet] = true
		elseif pet and pet.jog then -- ещё на дорожке: сойдёт, когда полотно встанет
			pet.due = track
			stay[pet] = true
		elseif pet and pet.s == track.s and pet.m == track.m and pet.g == track.g and (pet.size == track.k or pet.parked) then
			Life.plan(pet, track)
			stay[pet] = true
		elseif Rig.exists(track.s) then
			table.insert(y.todo, function()
				if not table.find(y.tracks, track) then
					return -- пока ждал очереди, пришёл новый план
				end
				if y.by[track.role] then
					part(y, y.by[track.role])
				end
				if y.out[track.role] then
					return
				end
				local new = Life.new(y :: any, track)
				table.insert(y.pets, new)
				y.by[track.role] = new
				if track.from > Rules.clock(y.player:GetAttribute("Yard") :: string?, Yard.now()).t then
					Door.enter(y, new, track)
				end
				y.fresh = true
			end)
		end
	end
	local away, off = y.player:GetAttribute("Running") == true, {} :: { Life.Pet } -- уехал: упряжка бежит к саням
	for i = #y.pets, 1, -1 do
		local pet = y.pets[i]
		local next: any = stay[pet] -- или на его место уже строят другого
		for _, track in list do
			next = next or track.role == pet.role
		end
		next = next or not away and y.player:GetAttribute("Jog") == pet.role and pet.c > -1e8 -- сейчас побежит на дорожку
		if not next and not pet.gone and not pet.parked and not pet.jog then
			if away and pet.c > -1e8 and not pet.busy and not pet.extra then
				table.insert(off, pet)
			else
				part(y, pet)
			end
		end
	end
	if #off > 0 and not y.rush then
		rush(y, off)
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
local UGLY = { V3(-30.3, 1.2, Rules.TO - 1), V3(30.3, 1.2, Rules.TO - 1), V3(-29.5, 1, 3), V3(29.5, 1, 3) }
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
	local back = see + way * 12
	return cost + max(0, abs(back.X) - 29.5, back.Z - Rules.TO + 2) * 0.7 + max(0, -8 - back.Z) * 0.3
end

-- Что стоит рядом с местом: круги по клеткам x, радиус, z и высота каждого. Ниже чем low не нужны.
local function near(y: Item, here: Vector3, low: number): ({ Vector3 }, { number })
	local list: { Vector3 }, up: { number } = {}, {}
	for _, o in Life.field(y :: any).boxes do
		if o.h > low and abs(o.x - here.X) < 34 and abs(o.z - here.Z) < 34 then
			local r = min(o.hx, o.hz)
			local nx, nz = max(1, math.round(o.hx / r)), max(1, math.round(o.hz / r))
			for i = 1, nx do
				for j = 1, nz do
					table.insert(list, V3(o.x + (2 * i - 1 - nx) * o.hx / nx, r, o.z + (2 * j - 1 - nz) * o.hz / nz))
					table.insert(up, o.h)
				end
			end
		end
	end
	return list, up
end
-- Что закрывает вид: x, полширины, z; вторым списком высота.
local function high(y: Item, pet: Life.Pet, here: Vector3): ({ Vector3 }, { number })
	local tall, up = near(y, here, 2.4)
	for i, h in up do
		up[i] = h + 0.5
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
	local tall = high(y, pet, here)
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

local TIGHT, INTO = 0.7, 0.3 -- на столько круг сцены может зайти на гостей и забор, в вещь и соседа
-- Чего сцена не задевает (x, радиус, z): walls камерой, firm: сами вещи, люди и соседи, где они замрут на секунде stop.
local HALF, OVER = Rules.HALF - 4, Rules.TO - 4
-- Третьим сами вещи прямоугольниками: круги не достают до углов.
local function around(y: Item, pet: Life.Pet, here: Vector3, stop: number): ({ Vector3 }, { Vector3 }, { Walk.Box })
	local walls = near(y, here, 2.4)
	local firm = near(y, here, 0.4)
	for _, other in y.pets do
		if other ~= pet then
			local at, yaw = Life.spot(other, stop)
			table.insert(walls, V3(at.X, other.rig.height * 0.42, at.Z))
			for _, c in other.track.body.discs do -- длинный зверь не круг
				table.insert(firm, V3(at.X + sin(yaw) * c[1], c[2] + TIGHT - INTO, at.Z + cos(yaw) * c[1]))
			end
		end
	end
	for _, p in Env.players() do
		local who = p ~= Env.player and p.Character and p.Character:FindFirstChild("HumanoidRootPart") :: BasePart?
		if who then
			local at = y.base:PointToObjectSpace(who.Position)
			table.insert(walls, V3(at.X, 2.5, at.Z))
			table.insert(firm, V3(at.X, 1.5, at.Z))
		end
	end
	local boxes = {}
	for _, o in Life.field(y :: any).boxes do
		if o.h > 0.4 and abs(o.x - here.X) < 34 and abs(o.z - here.Z) < 34 then
			table.insert(boxes, o)
		end
	end
	return walls, firm, boxes
end
-- Где сцене нужно пусто (x, радиус, z в её осях): свои места, а без них путь гостя и сдвиги зверя.
local function needs(pet: Life.Pet, way: Cuddle.Way): { Vector3 }
	local list = if way.room then table.clone(way.room) else {}
	if not way.room then
		for i, k in way.man.at :: any do
			if i % 2 == 1 then
				table.insert(list, V3(k[2], 1.5, k[4]))
			end
		end
		for i, k in way.body :: any do
			if i % 2 == 1 and abs(k[2]) + abs(k[4]) > 0.5 then
				table.insert(list, V3(k[2], pet.track.body.w, k[4]))
			end
		end
	end
	table.insert(list, V3(way.spot.X, 1.5, way.spot.Y))
	return list
end
-- Глубже всего сцена, повёрнутая так, заходит в вещь, зверя или забор.
local function deep(room: { Vector3 }, here: Vector3, turn: number, firm: { Vector3 }, boxes: { Walk.Box }): number
	local worst = -9
	for _, r in room do
		local p = here + turned(turn, V3(r.X, 0, r.Z))
		for _, w in firm do
			worst = max(worst, w.Y + r.Y - V3(p.X - w.X, 0, p.Z - w.Z).Magnitude)
		end
		for _, o in boxes do
			worst = max(worst, TIGHT - INTO + r.Y - V3(max(0, abs(p.X - o.x) - o.hx), 0, max(0, abs(p.Z - o.z) - o.hz)).Magnitude)
		end
		worst = max(worst, abs(p.X) + r.Y - Rules.HALF, 3 + r.Y - p.Z, p.Z + r.Y - Rules.TO + 3)
		if worst >= TIGHT then -- дальше считать незачем
			break
		end
	end
	return worst
end
-- Помещается ли сцена, повёрнутая так: зверь может повернуться (lo, hi от его yaw), и вокруг пусто.
local function can(room: { Vector3 }, here: Vector3, turn: number, firm: { Vector3 }, boxes: { Walk.Box }, yaw: number, lo: number, hi: number): boolean
	local by = Walk.wrap(turn - yaw)
	return (by >= lo and by <= hi or by - 2 * pi >= lo or by + 2 * pi <= hi) and deep(room, here, turn, firm, boxes) < TIGHT
end
-- Есть ли сцене место здесь и сейчас.
local function fits(y: Item, pet: Life.Pet, way: Cuddle.Way, stop: number?): boolean
	local at = stop or y.clock.t
	local here, yaw = Life.spot(pet, at)
	local _, firm, boxes = around(y, pet, here, at)
	local lo, hi = Life.swing(y :: any, pet, here.X, here.Z, yaw)
	local room = needs(pet, way)
	for i = 0, 62 do
		if can(room, here, i * pi / 31, firm, boxes, yaw, lo, hi) then
			return true
		end
	end
	return false
end
Yard.fits = fits -- для проверок

-- Дорога гостя по двору: вокруг вещей, зверей и гнёзд. Напрямик он упирался в скамейку и бежал на месте.
type Road = { F: Walk.Field, land: Walk.Field, me: Vector3, flood: Walk.Flood }
local BODY, LONG = 1.5, 42 -- столько от середины игрока до вещей; длиннее дорогу не затеваем
local feel = RaycastParams.new()
feel.RespectCanCollide, feel.CollisionGroup = true, "Players"
local function roads(y: Item, pet: Life.Pet, from: Vector3, stop: number): Road?
	local land = Life.field(y :: any)
	local boxes = table.clone(land.boxes)
	for _, one in y.pets do
		if Walk.here(one.track, stop) then
			local at, yaw = Life.spot(one, stop)
			for _, c in one.track.body.discs do
				local r = c[2] * (if one == pet then 0.6 else 0.85)
				table.insert(boxes, { x = at.X + sin(yaw) * c[1], z = at.Z + cos(yaw) * c[1], hx = r, hz = r, h = 2, t = nil, i = 0 })
			end
		end
	end
	local F = Walk.field(boxes)
	local me = y.base:PointToObjectSpace(from) * V3(1, 0, 1)
	local first = Walk.cell(me.X, me.Z)
	local x, z = Walk.spot(first)
	if F.D[first] < BODY or (V3(x, 0, z) - me).Magnitude > 2 then -- стоит у самой вещи, за гнёздами или за оградой: сперва на ближайшее место, куда пройти прямо
		local list: { { k: number, far: number, at: Vector3 } } = {}
		for k, d in F.D do
			if d >= BODY then
				x, z = Walk.spot(k)
				local far = (V3(x, 0, z) - me).Magnitude
				if far < 14 then
					table.insert(list, { k = k, far = far, at = V3(x, 0, z) })
				end
			end
		end
		table.sort(list, function(a: any, b: any): boolean
			return a.far < b.far
		end)
		feel.FilterDescendantsInstances = { Env.player.Character :: Instance }
		first = 0
		for i = 1, min(40, #list) do
			if not Workspace:Spherecast(from, 1, y.base:VectorToWorldSpace(list[i].at - me), feel) then
				first = list[i].k
				break
			end
		end
		if first == 0 then
			return nil
		end
	end
	return { F = F, land = land, me = me, flood = Walk.flood(F, first, BODY) }
end
-- Ближайшая к цели точка, куда дорога есть, и сколько до цели идти.
local function reach(road: Road, goal: Vector3): (number?, number)
	local best, most = nil :: number?, LONG
	for i = -2, 2 do
		for j = -2, 2 do
			local k = Walk.cell(goal.X + i * 1.75, goal.Z + j * 1.75)
			local x, z = Walk.spot(k)
			local far = road.flood.cost[k] * 0.175 + 1.5 * (V3(x, 0, z) - goal).Magnitude
			if far < most and Walk.clear(road.land, x, z, goal.X, goal.Z, 0.9) then
				best, most = k, far
			end
		end
	end
	return best, most
end
local function path(y: Item, road: Road, to: number): { Vector3 }
	local list = {}
	local points = Walk.trace(road.F, road.flood, to, BODY)
	for i, p in points do
		local next = points[2]
		if i > 1 or not next or not Walk.clear(road.F, road.me.X, road.me.Z, next[1], next[2], BODY - 0.3) then -- первая точка лишняя, если следующую видно
			table.insert(list, y.base * V3(p[1], 0, p[2]))
		end
	end
	return list
end

-- Куда повернуть сцену: игрок остаётся со своей стороны, камера и его путь не задевают ни построек, ни соседей, фон за головами чистый.
-- stop: на какой секунде двор замрёт. nil: места нет.
local function choose(y: Item, pet: Life.Pet, way: Cuddle.Way, me: Vector3, stop: number, road: Road): (CFrame?, Cuddle.Way, number)
	local here, yaw = Life.spot(pet, stop)
	local p = y.base:PointToObjectSpace(me) * V3(1, 0, 1)
	local to = p - here
	local spot = V3(way.spot.X, 0, way.spot.Y)
	local first = math.atan2(-to.X, -to.Z) - math.atan2(-spot.X, -spot.Z)
	local walls, firm, boxes = around(y, pet, here, stop)
	local lo, hi = Life.swing(y :: any, pet, here.X, here.Z, yaw)
	local room, long = needs(pet, way), way.room ~= nil
	local best, most, last = first, math.huge, 0
	for i = 0, 62 do
		local turn = first + (if i % 2 == 0 then 1 else -1) * ((i + 1) // 2) * 0.1
		if not can(room, here, turn, firm, boxes, yaw, lo, hi) then
			continue
		end
		local door = Cuddle.door(way, turned(-turn, to))
		local k, studs = reach(road, here + turned(turn, door))
		if not k then
			continue
		end
		local cost = studs * 0.8 + abs(turn - first) * (if way.long > 6 then 4 else 12) -- короткую встречу не растягивают обходом вокруг зверя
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
		for _, r in if long then room else {} do
			local q = here + turned(turn, V3(r.X, 0, r.Z))
			for _, w in firm do
				cost += 12 * max(0, 1.2 * w.Y + r.Y - V3(q.X - w.X, 0, q.Z - w.Z).Magnitude)
			end
			cost += 6 * (max(0, abs(q.X) + r.Y - HALF) + max(0, 4 + r.Y - q.Z) + max(0, q.Z + r.Y - OVER))
		end
		if cost < most then
			best, most, last = turn, cost, k
		end
	end
	if most == math.huge then
		return nil, way, 0
	end
	return y.base * CF(here.X, Rules.FLOOR, here.Z) * A(0, best, 0), if long then closer(y, pet, way, here, best) else way, last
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
		local land = Life.field(y :: any)
		if Walk.exact(land, spot.X, spot.Z) < 1.1 then -- сцена кончилась впритык к вещи: встаёт рядом с ней
			local near = 4
			for k, room in land.D do
				local x, z = Walk.spot(k)
				local far = V3(x - spot.X, 0, z - spot.Z).Magnitude
				if room >= 1.2 and far < near then
					near, at = far, at - at.Position + y.base * V3(x, 0, z)
				end
			end
			spot = y.base:PointToObjectSpace(at.Position)
		end
		local foot = y.base * V3(spot.X, Rules.FLOOR + d.stand + 0.05, spot.Z)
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
local function clockOf(y: Item): Rules.Clock
	local mark = y.player:GetAttribute("Yard") :: string?
	local s = y.stop
	if s and (mark ~= s.was or os.clock() > s.till) then
		y.stop, s = nil, nil
	end
	return Rules.clock(if s then s.mark else mark, Yard.now()) -- уже гладим, а отметка с сервера ещё в пути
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
	local tops, up = high(y, pet, here.Position)
	for i, w in tops do
		local at = here:PointToObjectSpace(V3(w.X, 0, w.Z))
		table.insert(block, { at.X, w.Y, at.Z, up[i] })
	end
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
		return backdrop(y, e, to, fov) + 6 * (max(0, abs(e.X) - 26) + max(0, 4 - e.Z) + max(0, e.Z - Rules.TO + 6))
	end)
end

-- В тесноте: зверь радуется там, где стоит, гость свободен.
local function glad(y: Item, pet: Life.Pet, eye: Vector3)
	y.near, y.hello, y.turn, y.glad = pet.role, false, eye, true
	Life.call(pet)
	say(pet, "soft", 0.6)
	for i = 0, 2 do
		task.delay(0.5 + i * 0.5, function()
			if y.turn then
				Fx.burst(CF(pet.at.Position + V3(0, pet.rig.height * 0.8, 0)), 4, { color = c("FF8FC4"), color2 = c("FFD1E6"), size = 0.7, life = 1, speed = 4, gravity = -4, spread = 70, glow = 0.6 })
			end
		end)
	end
end

-- Моя рука: зверь поворачивается ко мне, камера уже поехала. n: какая сцена, без него выбирается сама.
function Yard.pet(player: any, role: string, n: number?)
	local y = yards[player]
	local pet = y and y.by[role]
	local char = Env.player.Character
	local root = char and char:FindFirstChild("HumanoidRootPart") :: BasePart?
	local clock = if y then clockOf(y) else nil
	if mine or not y or not pet or not clock or not root or y.scene or clock.held and clock.flag ~= "h" then
		return
	end
	-- Двор замирает через полсекунды, а если зверь вот-вот дойдёт, то когда дойдёт. В прыжке никого не останавливают.
	local stop = clock.stop or Walk.calm(y.tracks, clock.t + 0.5)
	for _, l in pet.track.legs do
		if not clock.stop and l.a < stop and l.b > stop and l.b < stop + 1.6 then
			stop = Walk.calm(y.tracks, l.b + 0.05)
		end
	end
	local which = n or pick(pet.s)
	local road = roads(y, pet, root.Position, stop)
	local way: Cuddle.Way, base: CFrame?, last = wayOf(pet.s, which, pet.track.k), nil, 0
	for i = 0, if n then 0 else #Rules.TIME[pet.s] - (if which == 1 then 1 else 2) do -- не влезла эта сцена, влезет другая короткая
		local try = if i == 0 then which else (which - 2 + i) % (#Rules.TIME[pet.s] - 1) + 2
		if not road then
			break
		end
		local fit
		fit, way, last = choose(y, pet, wayOf(pet.s, try, pet.track.k), root.Position, stop, road)
		if fit then
			base, which = fit, try
			break
		end
	end
	if n and not base then -- мячу или угощению тут тесно: двор не трогаем, offerToy сам выберет другую сцену
		return
	end
	local here, yaw = Life.spot(pet, stop)
	local was = player:GetAttribute("Yard") :: string?
	y.stop = { mark = Rules.hold(was, stop, ""), was = was, till = os.clock() + LATE + 1 }
	Sound.play("near", 1.5, 0.3)
	if not base then
		mine = { yard = y, pet = pet, t = 0, late = LATE + 1.3, base = y.base * CF(here), way = way, n = Rules.CLOSE, close = true, calm = false, fov = 70, out = nil, scene = nil, last = nil, speed = nil, there = false, wide = nil, ride = 0, long = RIDE, push = 0, hid = false, path = {}, still = 0, at = root.Position, again = false }
		glad(y, pet, root.Position + V3(0, 1.5, 0))
		Net.Send("Yard.Pet", player.UserId, role, Rules.CLOSE, here.X, here.Z, yaw, stop)
		return
	end
	Life.call(pet)
	Yard.way = way
	y.turn, y.glad = (base * CF(0, 0, -12)).Position, false
	local cam = Env.camera()
	local hid = which == 1 or which >= Rules.TREAT or Yard.brief
	mine = { yard = y, pet = pet, t = 0, late = max(LATE + 1.3, stop - clock.t + Rules.TURN + 0.6), base = base, way = way, n = which, close = false, calm = false, fov = cam.FieldOfView, out = nil, scene = nil, last = nil, speed = nil, there = false, wide = if which >= Rules.TREAT then wide(y, pet, way, base, root.Position) else nil, ride = 0, long = RIDE, push = 0, hid = hid, path = path(y, road :: Road, last), still = 0, at = root.Position, again = false }
	y.near, y.hello = role, false
	if hid then
		Hud.show(false) -- короткая сцена кнопок не прячет, только в обучении
	end
	cam.CameraType = Enum.CameraType.Scriptable
	board(y, false)
	local _, face = y.base:ToObjectSpace(base):ToEulerAnglesYXZ()
	Net.Send("Yard.Pet", player.UserId, role, which, here.X, here.Z, face, stop)
end

-- Игрок сам идёт к месту, обходя зверя по кругу, и встаёт к нему лицом.
local function approach(m: any, root: BasePart, hum: Humanoid, dt: number)
	if not m.speed then
		m.speed, hum.AutoRotate = hum.WalkSpeed, false
	end
	local walked = ((root.Position - m.at) * V3(1, 0, 1)).Magnitude
	m.still = if not m.there and walked < 2 * dt and m.t > 0.25 then m.still + dt else 0 -- жмёт, а не идёт
	m.at = root.Position
	while m.path[1] do -- по дороге вокруг вещей, у самого места дальше сам
		local to = (m.path[1] - root.Position) * V3(1, 0, 1)
		if to.Magnitude > 0.8 then
			local _, now = root.CFrame:ToEulerAnglesYXZ()
			local v = to.Unit * 22
			Lake.move({ hum = hum, root = root }, v.X, v.Z, now + ((math.atan2(-v.X, -v.Z) - now + pi) % (2 * pi) - pi) * (1 - math.exp(-12 * dt)))
			return
		end
		table.remove(m.path, 1)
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
	if not m or m.close then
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
				if p.Z > 2 and p.Z < Rules.TO - 4 and abs(p.X) < 27 then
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
	if m.close then -- радуется на месте: ни камеры, ни кнопок не отбирали
		if m.t > Rules.time(m.pet.s, Rules.CLOSE) :: number then
			m.yard.turn, m.yard.glad, mine = nil, false, nil
		end
		return
	end
	local go = Yard.steer()
	m.calm = m.calm or not go
	if go and (m.calm or m.t > 0.35) or not root or not m.hid and not Hud.free() then
		let(m, true)
	elseif not m.scene then
		local hum = (char :: Model):FindFirstChildOfClass("Humanoid")
		if m.t > m.late or not hum then -- двор ещё доигрывал шаг: ждём от остановки
			let(m, true)
			return
		end
		approach(m, root :: BasePart, hum, dt)
		if m.still > 0.35 then -- что-то встало на дороге: один раз ищет другую, нет её, зверь радуется где стоит, а игрок свободен
			local road = if m.again then nil else roads(m.yard, m.pet, (root :: BasePart).Position, m.yard.clock.stop or m.yard.clock.t)
			local goal = Cuddle.door(m.way, m.base:PointToObjectSpace((root :: BasePart).Position) * V3(1, 0, 1))
			local last = if road then reach(road, m.yard.base:PointToObjectSpace(m.base * goal)) else nil
			if road and last then
				m.path, m.still, m.again = path(m.yard, road, last), 0, true
			else
				local y, pet = m.yard, m.pet
				let(m, true)
				glad(y, pet, (root :: BasePart).Position + V3(0, 1.5, 0))
				if Hud.learning then -- новичка шаг обучения не держит
					Net.Send("First.Pet")
				end
				task.delay(Rules.time(pet.s, Rules.CLOSE) :: number, function()
					if y.glad and not mine then
						y.turn, y.glad = nil, false
					end
				end)
				return
			end
		end
		local left = Life.left(m.pet)
		if left and (left == 0 or m.wide and m.there) and m.t > 0.35 and m.there and not m.yard.scene then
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
	if m and m.close then
		m.yard.turn, m.yard.glad, mine = nil, false, nil
	elseif m then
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
	if info.n == Rules.CLOSE then
		local head = guest.Character:FindFirstChild("Head") :: BasePart?
		glad(y, pet, if head then head.Position else pet.at * V3(0, 3, -9))
		task.delay(Rules.time(pet.s, 0) :: number, function()
			if y.glad then
				y.turn, y.glad = nil, false
			end
		end)
		return
	end
	y.turn, y.glad = nil, false
	local base = y.base * CF(info.x, Rules.FLOOR, info.z) * A(0, info.yaw, 0)
	y.turn, y.near = (base * CF(0, 0, -12)).Position, info.role
	Life.call(pet)
	y.guest = info.by
	local till = os.clock() + LATE + 1.6 -- двор мог ещё доигрывать шаг
	local way = wayOf(pet.s, info.n, pet.track.k)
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
-- Есть ли сцене место у этого зверя. Проверяется три раза в секунду; пропало место, кнопки нет, а вернётся она, только когда место есть уже секунду.
local rooms: { [string]: { at: number, ok: boolean, since: number } } = {}
local function room(y: Item, pet: Life.Pet, n: number, dt: number): boolean
	local key = `{y.player.UserId}{pet.s}{n}`
	local now = os.clock()
	local one = rooms[key]
	if not one or now - one.at > 0.33 then
		local way = wayOf(pet.s, n, pet.track.k)
		local ok = fits(y, pet, way)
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
-- Зверь встал между камерой и игроком, закрыл собой весь экран: почти гаснет, пока не отойдёт.
local veils: { [Life.Pet]: number } = setmetatable({}, { __mode = "k" }) :: any
local function clear(pet: Life.Pet, eye: Vector3, head: Vector3?, dt: number)
	local now: number, want: number = veils[pet] or 0, 0
	if head then
		local size = pet.rig.size / 2
		local box = V3(size.X * 0.8, size.Y, size.Z) -- от самой камеры до головы игрока, не считая последнего шага
		local a, b = pet.at:PointToObjectSpace(eye) - V3(0, size.Y, 0), pet.at:PointToObjectSpace(head) - V3(0, size.Y, 0)
		local way = b - a
		b -= way.Unit * min(2, way.Magnitude / 2)
		way = b - a
		local one: number, two: number = 0, 1
		for _, k in { "X", "Y", "Z" } do
			local p, d, h = (a :: any)[k], (way :: any)[k], (box :: any)[k]
			if abs(d) < 1e-4 then
				if abs(p) > h then
					one = 2
				end
			else
				local t1, t2 = (-h - p) / d, (h - p) / d
				one, two = max(one, min(t1, t2)), min(two, max(t1, t2))
			end
		end
		want = if (two :: any) >= one then 0.86 else 0
	end
	if now ~= want then
		now += math.clamp(want - now, -dt * 5, dt * 5)
		if now > 0 then
			veils[pet] = now
		else
			veils[pet] = nil
		end
		for _, part in pet.rig.model:GetDescendants() do
			if part:IsA("BasePart") then
				part.LocalTransparencyModifier = now
			end
		end
	end
end
-- На нём сейчас едут: во дворе его нет.
local function saddled(player: Player, pet: Life.Pet): boolean
	local ride = Mounts.away[player]
	return ride ~= nil and pet.role == ride.role
end
-- Какой это питомец у меня.
local function uidOf(pet: Life.Pet): string?
	local data = State.data
	for uid in if data then data.pets else {} do
		if Rules.name(uid) == pet.role then
			return uid
		end
	end
	return nil
end
-- Сидит перед хозяином и ждёт ласки.
local function waits(pet: Life.Pet): boolean
	local act = if pet.hold then nil else Walk.doing(pet.track, pet.c)
	return act ~= nil and act.act == "wait"
end
-- Миска и мяч у входа. Кнопка у них своя: зверь прибегает на неё сам, садится перед хозяином и берёт угощение или мяч.
type Toy = { n: number, spot: Vector3, say: string, busy: boolean }
local TOYS: { Toy } = { { n = Rules.TREAT, spot = Rules.BOWL, say = "yard_treat", busy = false }, { n = Rules.BALL, spot = Rules.TOY, say = "yard_toss", busy = false } }
local function toys(y: Item)
	local f = y.folder
	Rig.static("decor_bowl", 1.5, y.base * CF(Rules.BOWL + V3(0, Rules.FLOOR, 0)), nil, f)
	Rig.static("decor_ball", 2.2, y.base * CF(Rules.TOY + V3(0, Rules.FLOOR, 0)), nil, f)
end
-- Кто прибежит: ближний из тех, кто это умеет.
local function eager(y: Item, toy: Toy): Life.Pet?
	local best, who = math.huge, nil :: Life.Pet?
	for _, pet in y.pets do
		if Rules.time(pet.s, toy.n) and not pet.extra and not saddled(y.player, pet) and pet.c > -1e8 then
			local far = ((y.base:PointToObjectSpace(pet.at.Position) - toy.spot) * V3(1, 0, 1)).Magnitude - (if waits(pet) then 20 else 0)
			if far < best then
				best, who = far, pet
			end
		end
	end
	return who
end
local function offerToy(y: Item, toy: Toy, pet: Life.Pet)
	local uid = uidOf(pet)
	if toy.busy or not uid then
		return
	end
	toy.busy = true
	Sound.play("near", 1.5, 0.3)
	local role = pet.role
	task.spawn(function()
		if waits(pet) or Yard.beckon(uid) then
			local till = os.clock() + 14
			while y.by[role] and os.clock() < till and not waits(y.by[role]) do
				task.wait()
			end
			pet = y.by[role] or pet -- вырос на бегу: это уже новое тело
			local root = Env.player.Character and Env.player.Character:FindFirstChild("HumanoidRootPart") :: BasePart?
			if root and y.by[pet.role] == pet and waits(pet) and Hud.free() and ((root.Position - pet.at.Position) * V3(1, 0, 1)).Magnitude < Rules.REACH + 10 then
				Yard.pet(y.player, pet.role, toy.n)
				if not mine then -- сцене тут тесно: хотя бы приласкать
					Yard.pet(y.player, pet.role)
				end
			end
		end
		toy.busy = false
	end)
end
local PET: { Ask.More } = { { id = "pet", pic = "", act = function()
	local now = asking
	if now and now.near then
		Yard.pet(now.player, now.near)
	end
end } }
-- Чей черёд: ближний к игроку и к взгляду. Выбранного держится с запасом и меняет не чаще раза в полсекунды: кнопка не скачет между двумя.
local KEEP, CALM = 5, 0.5
local function offer(y: Item, me: Vector3?, held: boolean, dt: number)
	local best, who: any = math.huge, nil
	local cam = Env.camera().CFrame
	local ahead = (cam.LookVector * V3(1, 0, 1)).Unit
	y.calm += dt
	if me and (not held or y.hello) and not mine and Hud.free() and Env.player:GetAttribute("Running") ~= true and not Mounts.away[Env.player] then
		for _, pet in y.pets do
			local gap = (pet.at.Position - me) * V3(1, 0, 1)
			local far = gap.Magnitude - max(0, Bodies.trunk(pet.rig).far + 1.5 - Rules.REACH) -- к самым длинным ближе не подойти
			local his = pet.role == y.asks
			if far > Rules.REACH + (if his then 4 else 0) or saddled(y.player, pet) or pet.extra or pet.owed >= 0.5 and not his then -- owed: он за спиной у камеры, и где он сейчас, экран не знает
				continue
			end
			local way = (pet.at.Position - cam.Position) * V3(1, 0, 1)
			far += 5 * (1 - ahead:Dot(if way.Magnitude > 0.1 then way.Unit else ahead)) - (if his then KEEP else 0) - (if waits(pet) then 6 else 0)
			if far < best then
				best, who = far, pet
			end
		end
	end
	local last = y.asks and y.by[y.asks]
	if who and last and who ~= last and y.calm < CALM and not saddled(y.player, last) and ((last.at.Position - (me :: Vector3)) * V3(1, 0, 1)).Magnitude < Rules.REACH + 6 and table.find(y.pets, last) then
		who = last
	elseif who ~= last then
		y.calm = 0
	end
	y.asks = if who then who.role else nil
	-- Рука у миски или у мяча: их кнопка, если рядом никто не ждёт ласки.
	local toy, comes: Life.Pet? = nil :: Toy?, nil
	if me and y.player == Env.player and not Yard.brief and not mine and not held and Hud.free() and not Mounts.away[Env.player] and not (who and waits(who)) then
		for _, one in TOYS do
			local far = ((y.base:PointToObjectSpace(me) - one.spot) * V3(1, 0, 1)).Magnitude - (if y.toy == one.n then 1.5 else 0)
			local him = if who then (((who :: Life.Pet).at.Position - me) * V3(1, 0, 1)).Magnitude else math.huge
			if far < Rules.HAND and far < him and not one.busy then -- зверь ближе вещи: кнопка его
				local pet = eager(y, one)
				if pet then
					toy, comes = one, pet
				end
			end
		end
	end
	y.toy = if toy then toy.n else nil
	if toy and comes then
		who = comes
	end
	local uid = if who and not toy and y.player == Env.player and Mounts.KIND[who.s] and (not waits(who) or Yard.saddle) and Yard.ride then uidOf(who) else nil
	if who and not y.prompt then
		y.handle = Make.anchor(who.at, y.folder)
		local prompt = Ui.new("ProximityPrompt", { ActionText = "", ObjectText = "", MaxActivationDistance = Rules.REACH + 8, RequiresLineOfSight = false, Enabled = false, Style = Enum.ProximityPromptStyle.Custom, KeyboardKeyCode = Enum.KeyCode.E, GamepadKeyCode = Enum.KeyCode.ButtonX }, y.handle) :: ProximityPrompt
		prompt.Triggered:Connect(function()
			if y.press then
				y.press()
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
			table.insert(moveFrames, if toy then y.base * CF(toy.spot + V3(0, 1.5, 0)) else CF(who.at.Position + V3(0, who.rig.height * 0.42, 0)))
		end
	end
	if who and me then
		asking, asked = y, true
		if toy then
			y.press = function()
				offerToy(y, toy :: Toy, who)
			end
			Ask.show(if toy.n == Rules.TREAT then Mill.FOOD[who.s] or "treat" else "yard_ball", y.base * CF(toy.spot), 2, 1.2, me, dt, y.press, toy.say)
			return
		end
		y.press = if uid
			then function()
				if Yard.ride then
					Yard.ride(uid)
				end
			end
			else function()
				Yard.pet(y.player, who.role)
			end
		PET[1].pic = who.s .. ".normal"
		Ask.show(if uid then "ride" else who.s, who.at, who.rig.height, who.rig.size.Z / 2, me, dt, y.press, if uid then "mount_on" else nil, if uid then PET else nil)
	end
end

local sent = false -- «отпускай» уже ушло на сервер
-- every: раз в сколько кадров считать то, что стоит там-то (CampView). busy: на этом кадре уже что-то строили.
-- Упряжка у двора: пришла с заезда, стоит, отпущена, сани уехали.
local function stable(y: Item, inCamp: boolean, dt: number, every: (Vector3, number, number) -> number)
	local roster = (y.player:GetAttribute("Parked") :: string?) or ""
	local s = y.stall
	if not s then
		if roster ~= "" and inCamp and y.player:GetAttribute("Running") ~= true and (y.mine or every((y.base * CF(0, 4, -24)).Position, 40, 200) > 0) and not y.scene then
			for role, pet in y.out do
				part(y, pet)
			end
			y.stall = Stall.new(y, roster)
			for _, pet in y.pets do
				if pet.parked and pet.c < -1e8 then
					pet.shift = Rules.clock(y.player:GetAttribute("Yard") :: string?, Yard.now()).t - Yard.now()
				end
			end
			sent = if y.mine then false else sent
		end
		return
	end
	local clock = Rules.clock(y.player:GetAttribute("Yard") :: string?, Yard.now()).t
	local seen = inCamp and every(Stall.at(y, s), 34, math.huge) > 0
	local away = y.player:GetAttribute("Running") == true
	if away and seen and not y.mine and not s.go then -- снова в путь прямо из упряжки, на своих санях
		Stall.go(s, clock)
	end
	if not inCamp or away and not y.mine and not seen or s.go and s.done then
		for i = #y.pets, 1, -1 do
			if y.pets[i].parked then
				part(y, y.pets[i])
				y.text = nil -- кто дома, тех поселить заново
			end
		end
	end
	for _, pet in y.pets do
		if pet.parked and not pet.shift then
			pet.shift = clock - Yard.now()
		end
	end
	Stall.step(y, s, dt, clock, not y.mine or roster == "" or Hud.free()) -- свои подъезжают, когда итог закрыт: раньше их за ним не видно
	if y.mine and not sent and s.age > Stall.TIME - 0.5 and roster ~= "" then -- ответ сервера придёт, как раз когда сани встанут
		sent = true
		Net.Send("Yard.Free")
	end
	for _, spot in s.spots do -- дорога каждому ищется в своём кадре, когда его отпускают
		local pet = spot.pet
		local track = pet and pet.parked and y.by[spot.role] == pet and pet.due
		if pet and track and spot.free and clock >= spot.free - 0.05 then
			pet.parked, pet.shift, pet.due, pet.track, pet.c, pet.owed = nil, nil, nil, track, clock, 0
			if track.n == Walk.DOOR.road then
				Door.enter(y, pet, track, spot, max(clock, spot.free + Stall.SHAKE))
			else -- живёт здесь давно: добегает до своего места
				Door.back(y, pet, clock)
			end
			break
		end
	end
	local leaving = away or s.go ~= nil
	if roster == "" and s.c and not s.freed and not leaving then
		s.freed = true
		Stall.free(s, clock)
	end
	if roster == "" and not leaving then
		s.age = max(s.age, 100)
		if s.age > 103.5 and s.over == 0 then -- место во дворе нашлось не всем: остальные увозят сани
			Stall.go(s, clock)
		end
	end
	if not inCamp or s.over > 4 and not seen or s.done then
		Stall.destroy(s)
		y.stall = nil
	end
end
-- Общая дорожка: кого назвал сервер (атрибут Jog), тот бежит на неё из двора, а отпущенный сходит и бежит домой.
-- Свою тренировку начинает сам экран (Yard.train), ответа сервера не ждёт.
local function guest(y: Item, role: string): Life.Pet? -- его во дворе не видно: строится отдельно
	for _, one in Rules.home(y.player:GetAttribute("Home") :: string?) do
		if one.role == role and Rig.exists(one.s) then
			local pet = Life.new(y :: any, { role = role, s = one.s, m = one.m, g = one.g or "", n = 0, k = one.k or 1, body = Walk.body(one.s, one.k), legs = {}, acts = {}, x = y.deck.x, z = y.deck.z, w = 0, from = 0 } :: any)
			table.insert(y.pets, pet)
			y.by[role] = pet
			y.fresh = true
			return pet
		end
	end
	return nil
end
local LATE_HOME = 14 -- столько ждёт на вставшем полотне, пока сервер найдёт ему место
local function jogging(y: Item, inCamp: boolean, dt: number, every: (Vector3, number, number) -> number)
	local unit = Mill.get(y.player)
	y.deck = unit and unit.deck
	local pet: Life.Pet? = y.run
	if pet and (not table.find(y.pets, pet) or not pet.jog) then
		pet, y.run = nil, nil
	end
	if not unit or not inCamp then
		if pet and not inCamp and not y.mine then
			part(y, pet)
			y.run = nil
		end
		return
	end
	local role = y.player:GetAttribute("Jog") :: string?
	local call = y.call
	if call then -- хозяин нажал у дорожки: сервер ответит, а зверь уже бежит
		call.t += dt
		role = call.role
	end
	local now = Rules.clock(y.player:GetAttribute("Yard") :: string?, Yard.now()).t
	if pet and pet.jog.mill ~= y.deck then -- дорожку перестроили под ним
		part(y, pet)
		pet, y.run = nil, nil
	end
	if pet and pet.role == role then
		if call and not call.cut and call.t > 0.45 then -- далеко: остаток дороги бежит с места, которого камера не видит
			local jog: any = pet.jog
			local long = jog.on - pet.c - jog.cut - max(0.2, 1.7 - call.t)
			local size = pet.rig.height
			while long > 0.1 and not call.cut and every(pet.at.Position, size, math.huge) == 0 do
				local p = y.base * CF(0, Rules.FLOOR, 0) * ((pet.extra :: any)(pet.c + long).at - (pet.belt :: any)(pet.c + long))
				local hid = true -- нос, середина и хвост за краем кадра: ближе к нему поставить можно, на виду появиться нельзя
				for _, d in { -pet.track.body.nose, -pet.track.body.nose / 2, 0, pet.track.body.back } do
					hid = hid and every((p * CF(0, size * 0.45, d)).Position, pet.track.body.w * 0.7 + 1, math.huge) == 0
				end
				if hid then
					jog.cut += long
					call.cut = true
					table.clear(pet.act.legs)
					pet.act.pos, pet.last = nil, nil
				end
				long -= 0.1
			end
			call.cut = call.cut or long <= 0.1
		end
	elseif pet then -- отпускают
		local stop = Door.halt(pet)
		if pet.c >= stop then
			local track = pet.due
			for _, t in if track then {} else y.tracks do
				track = if t.role == pet.role then t else track
			end
			if track then
				y.run, pet.due, y.off = nil, nil, pet
				Door.off(y, pet, track, max(now, pet.c))
			elseif pet.c > stop + LATE_HOME and every(pet.at.Position, pet.rig.height, math.huge) == 0 then
				part(y, pet)
				y.run = nil
			end
		end
	elseif role and not y.scene then
		local mate = y.by[role]
		if mate and not mate.gone and not mate.parked and not mate.busy and not mate.hold and not saddled(y.player, mate) and mate.c > -1e8 and not mate.extra then
			Door.jog(y, mate, Yard.now(), now, call ~= nil)
			y.run = mate
		elseif not mate and not y.todo[1] or mate and call then
			local seen = every(unit.at.Position, 16 * unit.deck.k, math.huge) > 0
			if call then -- гулял где-то ещё: вбегает из-за кадра
				if call.t > 0.45 then
					if mate then
						part(y, mate)
					end
					local new = guest(y, role)
					if new then
						local climb = Kerb.climb(unit.deck, new.track.body)
						new.at = new.act.base * CF(climb[1][1], Kerb.ROAD, climb[1][2]) * A(0, pi, 0)
						Door.jog(y, new, Yard.now(), now, true)
						y.run = new
					end
				end
			elseif not seen or y.age < 2 or y.mine then
				local new = guest(y, role)
				if new then
					Door.jog(y, new, Yard.now(), now, false, true)
					y.run = new
				end
			end
		end
	end
	local on: Life.Pet? = y.run
	if on or unit.rod then
		Mill.step(unit, on, dt)
	end
	if on and unit.rod then
		on.see = unit.rod.bait.root and (unit.rod.bait.root :: CFrame).Position
	elseif pet then
		(pet :: Life.Pet).see = nil
	end
end
-- Бежит ли кто-то на его дорожке или к ней.
function Yard.jogs(player: any): boolean
	local y = yards[player]
	local off: Life.Pet? = y and y.off
	return y ~= nil and (y.run ~= nil or off ~= nil and table.find(y.pets, off) ~= nil and y.base:PointToObjectSpace(off.at.Position).Z > Rules.TO)
end
-- Хозяин зовёт зверя на дорожку. nil: дорожки ещё нет.
function Yard.train(uid: string): any
	local y = yards[Env.player]
	if not y or not Mill.get(Env.player) or y.scene then
		return nil
	end
	y.call = { role = Rules.name(uid), t = 0, cut = false }
	return y.call
end
-- На дорожке или по пути к ней уже другой зверь: тогда сменяются в темноте.
function Yard.runner(): boolean
	local y = yards[Env.player]
	local pet = y and y.run
	return pet ~= nil and y.call ~= nil and pet.role ~= y.call.role
end
function Yard.clear()
	local y = yards[Env.player]
	if y and Yard.runner() then
		part(y, y.run :: Life.Pet)
		y.run = nil
	end
end
-- Сколько секунд он уже бежит по полотну. Меньше нуля: ещё в пути.
function Yard.warm(): number
	local y = yards[Env.player]
	local pet = y and y.run
	return if pet and y.call and pet.role == y.call.role then pet.c + pet.jog.cut - pet.jog.on else -9
end
-- Тренировка кончилась (экран тёмный): зверь на полотне, где его оставили. back: сервер отказал, бежит домой.
function Yard.trained(uid: string?)
	local y = yards[Env.player]
	if not y then
		return
	end
	y.call = nil
	if uid and y.deck then
		local role = Rules.name(uid)
		for i = #y.pets, 1, -1 do
			local pet = y.pets[i]
			if pet.jog or pet.role == role then
				part(y, pet)
			end
		end
		local new = guest(y, role)
		if new then
			y.run = new
			Door.jog(y, new, Yard.now(), Rules.clock(Env.player:GetAttribute("Yard") :: string?, Yard.now()).t, false, true)
		end
	end
end
-- «Старт» нажат: упряжка срывается с места, не дожидаясь сервера. false: не поехали, все по местам.
function Yard.dash(on: boolean)
	local y = yards[Env.player]
	if not y or y.scene then
		return
	elseif not on then
		y.rush = nil
		for role, pet in y.out do
			y.out[role], y.by[role] = nil :: any, pet
			Door.back(y, pet, Rules.clock(y.player:GetAttribute("Yard") :: string?, Yard.now()).t)
		end
		return
	end
	local list: { Life.Pet } = {}
	local data, eye = State.data, Env.camera().CFrame.Position
	for _, uid in if data then data.team else {} do
		local pet = y.by[Rules.name(uid)]
		if pet and pet.c > -1e8 and not pet.busy and not pet.extra and not saddled(Env.player, pet) then
			table.insert(list, pet)
		end
	end
	table.sort(list, function(a: Life.Pet, b: Life.Pet): boolean
		return (a.at.Position - eye).Magnitude < (b.at.Position - eye).Magnitude
	end)
	rush(y, list)
end
-- Упряжка только что вернулась и ещё стоит в постромках.
function Yard.parked(): boolean
	local y = yards[Env.player]
	return y ~= nil and y.stall ~= nil and y.stall.over == 0
end
-- Куда ставить игрока после заезда, если его упряжка ждёт у двора.
function Yard.stand(): CFrame?
	local plot = Env.player:GetAttribute("Plot") :: number?
	return if plot and ((Env.player:GetAttribute("Parked") :: string?) or "") ~= "" then Stall.stand(plot) else nil
end

function Yard.update(player: any, base: CFrame, dt: number, inCamp: boolean, frames: number, every: (Vector3, number, number) -> number, busy: boolean): boolean
	local plot = (player:GetAttribute("Plot") :: number?) or 1
	local y: any = yards[player]
	if y then
		if y.sleep and not y.stall and (frames + plot) % 4 ~= 0 and not y.scene and not (mine and mine.yard == y) then -- в кадре его нет: проверять каждый кадр незачем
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
			base = base, plot = plot, player = player, folder = f, key = key, text = nil, tracks = {}, L = nil, list = {}, F = nil, pets = {}, by = {}, out = {}, stall = nil, mine = player == Env.player, todo = {}, cue = nil :: any, foot = nil, flags = {}, dig = nil, digOff = 0,
			owed = 0, fresh = false, look = true, sleep = false, scene = nil, stop = nil, clock = nil :: any, glad = false, turn = nil, prompt = nil, handle = nil, near = nil, asks = nil :: string?, hello = false, guest = nil, calm = 0, age = 0, deck = nil, run = nil, off = nil, call = nil, toy = nil :: number?, press = nil :: (() -> ())?,
		}
		y.cue = function(name: string, pet: Life.Pet, k: number)
			cue(y, name, pet, k)
		end
		y.foot = Land.foot
		yards[player] = y
		Land.build(y, worlds, stars)
		if player == Env.player then
			toys(y)
		end
	end
	y.look = false
	y.age += dt
	local text = Yard.plan(player)
	if (y.text ~= text or y.over and y.sleep) and not y.scene and inCamp then
		y.text, y.tracks = text, Walk.read(text)
		settle(y)
	end
	if y.todo[1] and not busy then
		busy = true
		(table.remove(y.todo, 1) :: () -> ())()
	end
	jogging(y, inCamp, dt, every)
	stable(y, inCamp, dt, every)
	local clock = clockOf(y)
	local held = clock.held
	y.clock = clock
	for i = #y.pets, 1, -1 do -- кому стало тесно, тот ушёл через ограду
		local pet = y.pets[i]
		if pet.gone then
			if not inCamp or pet.c > (pet.till or 0) or pet.age > 1 and every(pet.at.Position, pet.rig.height * 2, math.huge) == 0 and (y.mine or pet.c > (pet.till or 0) - 4) then
				part(y, pet)
				y.text = nil -- в плане он дома: вернусь, и он на месте
			end
		elseif pet.c > -1e8 and not pet.busy and not pet.extra and not Walk.here(pet.track, clock.t) and clock.t >= pet.track.from then
			part(y, pet)
		end
	end
	for _, pet in y.pets do
		if inCamp and pet.c > -1e8 and pet.owed < 0.5 and not saddled(player, pet) then -- где зверь за спиной у камеры, экран не знает
			Bodies.put(pet.rig, pet.at)
		end
	end
	local middle = (base * CF(0, 4, Rules.TO / 2 - 2)).Position
	local rare = if y.scene or mine and mine.yard == y then 1 elseif inCamp then max(every(middle, Rules.TO / 2 + 8, 200), if y.run and y.deck then every((base * CF(y.deck.x, 6, y.deck.z)).Position, 30, 200) else 0) else 0 -- реже каждого кадра только двор, где зверь размером с ноготь
	if player == Env.player then
		rare = min(rare, 1) -- своих видно всегда плавно
	end
	if y.fresh then -- только что поселился: встать на место надо, даже если двора не видно, иначе он стоял бы в начале координат, посреди дороги
		rare, y.fresh = 1, false
	end
	y.owed = min(y.owed + dt, 0.3)
	y.sleep = rare == 0 and not y.scene and not y.todo[1]
	if rare == 0 or (frames + plot) % rare ~= 0 then
		return busy
	end
	dt = y.owed
	y.owed = 0
	local lone = if inCamp and not y.scene and #y.pets > 0 then y.pets[math.random(#y.pets)] else nil
	if lone and lone.c > -1e8 and math.random() < dt * 0.15 then
		say(lone, if math.random() < 0.7 then "call" else "soft", 0.4)
	end
	local char = player.Character
	local boss = char and char:FindFirstChild("HumanoidRootPart") :: BasePart?
	y.hello = clock.flag == "h"
	local eye: Vector3? = if boss then boss.Position + V3(0, 1.5, 0) else nil
	local s = y.scene
	if s then
		eye = s.cuddle.wait and s.cuddle.see or (s.cuddle.base * CF(0, 4, -5)).Position
	elseif y.turn and mine and mine.yard == y and not mine.close then
		local root = Env.player.Character and Env.player.Character:FindFirstChild("HumanoidRootPart") :: BasePart?
		eye = if root then root.Position + V3(0, 1.5, 0) else eye
	end
	local eyes = Env.camera().CFrame.Position
	for i, pet in y.pets do
		if saddled(player, pet) then
			pet.owed += dt
			pet.rig:place(CF(0, -500, 0))
			continue
		end
		local far = (pet.at.Position - eyes).Magnitude
		local seen = every(pet.at.Position, pet.rig.height, math.huge) > 0
		local skin = (pet.rig :: any).skin :: BasePart?
		if skin and skin.CastShadow ~= (far < 95) then
			skin.CastShadow = far < 95
		end
		if far < 30 or veils[pet] then
			local char = Env.player.Character
			local head = char and char:FindFirstChild("Head") :: BasePart?
			clear(pet, eyes, if head and far < 30 and not mine and Env.camera().CameraType == Enum.CameraType.Custom then head.Position else nil, dt)
		end
		-- Сцена и тот, кого зовут, без очереди. Кому рано, у того тело всё равно едет плавно.
		local late = seen and not s and not y.turn and not pet.hold and not Turn.due(pet.owed + dt, far, held or pet.act.vel.Magnitude < 0.5)
		local clock: Rules.Clock = if pet.shift then { t = Yard.now() + pet.shift :: number, rate = 1, held = false, flag = "", stop = nil } else clock -- в упряжке и по дороге к ней двор ему не указ
		if pet.c > -1e8 and pet.owed <= 0.5 and seen and late then
			pet.owed += dt
			Life.glide(pet, clock)
		elseif s or seen or y.turn or pet.extra or pet.c < -1e8 or pet.owed > 3 then -- кого не видно, тот живёт только по часам
			if pet.owed > 0.4 then
				table.clear(pet.act.legs)
			end
			local me = y.near == pet.role and y.turn ~= nil
			pet.lite = far > 42
			local since = os.clock()
			Life.step(y :: any, pet, dt + pet.owed, clock, if me and (y.glad or not pet.hold) then y.turn else eye, if me then (if y.glad then "glad" else "me") elseif y.hello then "hello" else "watch")
			Turn.done(since)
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
		local me = Env.player.Character and Env.player.Character:FindFirstChild("HumanoidRootPart") :: BasePart?
		offer(y, if me and not unread[1] then me.Position else nil, held, dt) -- пока сцены не прочитаны, кнопки нет: первые полторы секунды
	end
	return busy
end
-- Где мой питомец сейчас стоит и какого он роста. nil: во дворе его не видно (под седлом, в заезде, ещё не пришёл).
function Yard.spot(uid: string): (CFrame?, number)
	local y = yards[Env.player]
	local pet = y and y.by[Rules.name(uid)]
	if not pet or pet.c < -1e8 or saddled(Env.player, pet) then
		return nil, 0
	end
	return pet.at, pet.rig.height
end
-- Зовёт своего питомца: он бежит к игроку, садится перед ним и ждёт ласки Rules.WAIT секунд. Отвечает сервер, поэтому ждёт до четырёх секунд. true: побежал.
function Yard.beckon(uid: string): boolean
	if not Yard.spot(uid) then
		return false
	end
	local y = yards[Env.player]
	local look = y.base:VectorToObjectSpace(Env.camera().CFrame.LookVector) -- зверь садится перед камерой: после сцены игрок может стоять к ней спиной
	local got = Net.Request("Yard.Beckon", uid, math.atan2(look.X, look.Z))
	return got.ok == true and got.data == true
end
function Yard.tick(dt: number)
	if asking and not asked then
		asking = nil
		Ask.hide()
	end
	asked = false
	local one = table.remove(unread)
	if one then
		(require :: any)(one)
	end
	Play.work(dt) -- сцены у вещей строятся заранее, не дольше миллисекунды за кадр на весь лагерь
	Land.step(dt)
	melt(dt)
	Props.step(dt)
	handle(dt)
	lens(dt)
end

return Yard
