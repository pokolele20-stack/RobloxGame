--!strict
-- Погода на телах: снег, иней, золотая пыль или конфетти ложатся на шапку и плечи каюра и друга, на спинку саней и на спины зверей. Толчок всё сбрасывает, зверь на ровной дороге отряхивается сам.
-- В метель каюр закрывает лицо рукой, друг сжимается за спинкой, звери прижимают уши. Только вид: ничего не отправляет и на заезд не влияет. Лепка fr* в kit_trace_snow.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")
local Workspace = game:GetService("Workspace")
local Hills = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Hills"))
local Rig = require(script.Parent.Rig)
local Make = require(script.Parent.Make)
local Path = require(script.Parent.Path)
local Sound = require(script.Parent.Sound)
local World = require(script.Parent.World)
local Double = require(script.Parent.Double)
local Spots = require(script.Parent.Spots)
local Models = ReplicatedStorage:WaitForChild("Models")

local V3, A = Vector3.new, CFrame.Angles
local AWAY = CFrame.new(0, -4000, 0)
local small = UserInputService.TouchEnabled and not UserInputService.KeyboardEnabled
-- За сколько секунд наметает полную шапку: в снежном мире сыплет из-под лап, в метель и под особой погодой быстрее.
local FILL, STORM = 24, 5
local GRAVITY = 92
local SHAKE = 0.95 -- сколько зверь отряхивается
local CALM = 1.1 -- сколько дорога должна быть ровной, чтобы он за это взялся
local SLIDE = 0.4 -- остатки после сброса съезжают к краю и пропадают
local WHAT: { [string]: string } = { blizzard = "s", goldrain = "g", fullmoon = "i", aurora = "i", parade = "c" }
local HOT = { [4] = true, [6] = true } -- снег тает: капли и пар

-- Полка саней, на которую ложится снег: место, ширина и глубина. Измерено по сеткам, studs.
local LEDGE: { [string]: { number } } = {
	sled_start = { 0.05, 4.74, 3.5, 3.1, 1.15 }, sled_husky = { 0, 6.18, 2.68, 3.3, 1.3 }, sled_moss = { -0.1, 5.16, 3.73, 1.6, 0.8 }, sled_crystal = { 0, 6.3, 5.53, 3, 0.8 }, sled_sun = { -0.1, 6.24, 3.43, 1.6, 1.05 }, sled_candy = { 0, 6.8, 2.98, 2.2, 1.3 },
	sled_lava = { -0.1, 5.42, 2.83, 1.6, 0.8 }, sled_shroom = { -0.1, 6.8, 3.43, 2.8, 1.3 }, sled_comet = { 0, 8.9, 6.28, 1.6, 0.8 }, sled_yeti = { 0, 8.4, 3.13, 2.2, 0.8 }, sled_aurora = { 0, 4.42, 4.18, 2.2, 0.8 }, sled_drakkar = { 0, 7.5, 5.98, 2.2, 0.8 },
}

-- Один сугроб. g: сколько намело, own: быстрее или медленнее соседей, seen: при каком g его ставили последний раз, off: сколько ему осталось съезжать, way: куда.
type Pile = { part: MeshPart, src: { part: MeshPart, size: Vector3, mid: Vector3 }, place: string, kind: string, scale: Vector3, g: number, own: number, seen: number, max: number, weld: Weld?, at: CFrame, pose: CFrame, pet: any?, bone: string?, late: number, off: number, way: Vector3, away: boolean? }
type Bit = { part: BasePart, at: Vector3, v: Vector3, spin: Vector3, turn: CFrame, t: number }

local Frost = { on = false }
local piles: { Pile } = {}
local bits: { Bit } = {}
local spare: { BasePart } = {}
local folder: Folder? = nil
local dust: BasePart? = nil
local powder: any, glitter: any, paper: any, drop: any, steam: any, breath: any = nil, nil, nil, nil, nil, nil
local quiet = 0 -- сколько секунд дорога ровная
local wasAir, wasSlow = false, false
local flown = 0
local nod = 9 -- сколько прошло с посадки: каюр мотает головой
local shaker: { pet: any, t: number, hit: number }? = nil
local rest = 0 -- сколько ещё никто не отряхивается
local tick, turn = 0, 0 -- капли, пар и дыхание по очереди
local gale, squall, still = 0, 0, 0 -- поза метели у людей и у зверей, сколько секунд ей ничто не мешает

local function put(part: BasePart, at: CFrame)
	local i = #Rig.moveParts + 1
	Rig.moveParts[i], Rig.moveFrames[i] = part, at
end
local function ease(u: number): number
	u = math.clamp(u, 0, 1)
	return u * u * (3 - 2 * u)
end

local sources: { [string]: { part: MeshPart, size: Vector3, mid: Vector3 } } = {}
local function source(kind: string, place: string): { part: MeshPart, size: Vector3, mid: Vector3 }
	local id = `fr{kind}_{place}`
	local s = sources[id]
	if not s then
		local part = (Models:FindFirstChild(id) :: any):FindFirstChildWhichIsA("MeshPart") :: MeshPart
		s = { part = part, size = part.Size, mid = part.Position }
		sources[id] = s
	end
	return s
end
local function piece(id: string, parent: Instance): MeshPart
	local part = Rig.static(id, nil, AWAY, nil, parent):FindFirstChildWhichIsA("MeshPart") :: MeshPart
	part.CastShadow = false
	return part
end

-- Размер от того, сколько намело: сперва горка, потом пухлая шапка со свесом. Плоской корки не бывает.
local function grown(p: Pile): Vector3
	local g = if p.off > 0 then p.g * (p.off / SLIDE) else p.g
	local wide = 0.3 + 0.7 * ease(g * 1.15)
	return p.scale * V3(wide, 0.35 + 0.65 * g ^ 0.8, wide)
end
local function sit(p: Pile): CFrame
	local k = grown(p)
	local slide = if p.off > 0 then 1 - p.off / SLIDE else 0
	return p.at * CFrame.new(p.way * slide * slide) * CFrame.new(p.src.mid * k - V3(0, 0.12 * (1 - p.g) * p.scale.Y + 0.5 * slide * slide, 0))
end
local function refresh(p: Pile, force: boolean?)
	if force or p.off > 0 or math.abs(p.g - p.seen) > 0.03 then
		p.seen = p.g
		p.part.Size = p.src.size * grown(p)
		p.part.Transparency = if p.g < 0.04 then 1 else 0
		p.pose = sit(p)
		if p.weld then
			(p.weld :: Weld).C0 = p.pose
		end
	end
end
-- Сменилась погода: на том же месте копится другое.
local function dress(p: Pile, kind: string)
	p.kind = kind
	p.src = source(kind, p.place)
	p.part:ApplyMesh(p.src.part)
	p.part.TextureID = p.src.part.TextureID
	local model = p.part.Parent :: Model
	model.Name = `fr{kind}_{p.place}`
	refresh(p, true)
end
local function heap(place: string, parent: Instance, scale: Vector3, at: CFrame, own: number, late: number): Pile
	local kind = WHAT[World.sky()] or "s"
	local p: Pile = { part = piece(`fr{kind}_{place}`, parent), place = place, kind = kind, src = source(kind, place), scale = scale, g = 0, own = own, seen = -1, max = 1, at = at, pose = at, late = late, off = 0, way = Vector3.zero }
	table.insert(piles, p)
	return p
end

-- Снег на человеке приварен к голове и груди: дальше его носит само тело. Верх шапки меряется лучами по той, что надета.
function Frost.wear(d: any)
	local model: Model? = d and d.model
	if not Frost.on or not model or model:FindFirstChild("Frost") then
		return
	end
	local head, chest = model:FindFirstChild("Head") :: BasePart?, (model:FindFirstChild("UpperTorso") or model:FindFirstChild("Torso")) :: BasePart?
	if not head or not chest then
		return
	end
	local box = Instance.new("Folder")
	box.Name, box.Parent = "Frost", model
	local function pile(place: string, on: BasePart, at: CFrame, scale: Vector3, own: number, late: number)
		local p = heap(place, box, scale, at, own, late)
		p.part.Anchored, p.part.Massless = false, true
		local weld = Instance.new("Weld")
		weld.Part0, weld.Part1, weld.Parent = on, p.part, p.part
		p.weld = weld
		refresh(p, true)
	end
	-- Что на голове: сама голова и всё, что держится на ней.
	local worn: { BasePart } = { head }
	for _, o in model:GetChildren() do
		local handle = o:IsA("Accessory") and o:FindFirstChild("Handle") :: BasePart?
		if handle and head.CFrame:PointToObjectSpace(handle.Position).Y > -0.2 and handle.Transparency < 1 then
			table.insert(worn, handle)
		end
	end
	local was = {}
	for i, o in worn do
		was[i], o.CanQuery = o.CanQuery, true
	end
	local look = RaycastParams.new()
	look.FilterType, look.FilterDescendantsInstances = Enum.RaycastFilterType.Include, worn :: any
	local function top(x: number, z: number): number
		local hit = Workspace:Raycast(head.CFrame * V3(x, 6, z), head.CFrame.UpVector * -7, look)
		return if hit then head.CFrame:PointToObjectSpace(hit.Position).Y else -9
	end
	local peak = top(0, 0)
	-- До какого радиуса верх ещё ровный: на широкой шапке снега больше, на пучке волос комок.
	local radius = 0.45
	for _, r in { 0.55, 0.75, 0.95 } do
		local flat = 0
		for i = 0, 7 do
			if math.abs(top(r * math.cos(i * math.pi / 4), r * math.sin(i * math.pi / 4)) - peak) < 0.4 then
				flat += 1
			end
		end
		if flat < 6 then
			break
		end
		radius = r
	end
	for i, o in worn do
		o.CanQuery = was[i]
	end
	peak = if peak < -5 then head.Size.Y / 2 else peak
	local k = radius * 1.12
	pile("hat", head, CFrame.new(0, peak - 0.04, 0), V3(k, 0.55 + 0.45 * k, k), 1, 0.16)
	-- Плечи: у самой шеи, где рука их не закрывает.
	local wide, up = chest.Size.X / 2, chest.Size.Y / 2
	for side = -1, 1, 2 do
		pile("shoulder", chest, CFrame.new(side * wide * 0.63, up - 0.03, 0.04) * A(0, if side > 0 then 0 else math.pi, side * -0.1), V3(1.12 * wide, 1, math.clamp(chest.Size.Z, 0.8, 1.15)), 0.85 + 0.1 * side, 0.02)
	end
end

function Frost.begin(party: any, zone: number)
	Frost.clear()
	Frost.on = true
	if not folder then
		local box = Instance.new("Folder")
		box.Name, box.Parent = "Frost", Rig.root
		folder = box
		for i = 1, if small then 12 else 26 do
			spare[i] = piece("fr_ball", box)
		end
		for _, kind in { "s", "g", "i", "c" } do
			for _, place in { "hat", "shoulder", "ledge", "back", "crown" } do
				Rig.warm(`fr{kind}_{place}`)
			end
		end
		local at = Make.anchor(AWAY, box)
		dust = at
		powder = Make.emitter(at, { color = Color3.new(1, 1, 1), size = 1.1, life = 0.55, speed = 9, spread = 70, smoke = true, gravity = 14 })
		glitter = Make.emitter(at, { color = Color3.fromHex("FFD24A"), size = 0.5, life = 0.8, speed = 11, spread = 90, gravity = 22, glow = 0.4 })
		paper = Make.emitter(at, { color = Color3.fromHex("FF5A6E"), color2 = Color3.fromHex("4FC3F7"), size = 0.45, life = 1, speed = 12, spread = 90, gravity = 18, glow = 0 })
		drop = Make.emitter(at, { color = Color3.fromHex("BFE6FF"), size = 0.32, life = 0.5, speed = 2, spread = 40, gravity = 70, glow = 0.1 })
		steam = Make.emitter(at, { color = Color3.new(1, 1, 1), size = 0.8, life = 0.7, speed = 4, spread = 30, smoke = true, gravity = -14 })
		breath = Make.emitter(at, { color = Color3.new(1, 1, 1), size = 0.55, life = 0.6, speed = 1, spread = 8, smoke = true, gravity = -3, drag = 1.5 })
		breath.EmissionDirection = Enum.NormalId.Front
	end
	local box = folder :: Folder
	for i, p in party.pets do
		local spot = Spots[p.rig.id]
		for n, q in if spot then spot.back else {} do
			if q and not (small and n == 2) then
				local k = p.rig.scale
				local r = q[6] * k / (if n == 3 then 0.7 else 0.8)
				-- Пятно выгнуто поперёк спины, поэтому поворот только на пол-оборота.
				local pile = heap(if n == 3 then "crown" else "back", box, V3(r, r * q[7], r), CFrame.new(V3(q[2], q[3], q[4]) * k) * A(-q[5], if n == 2 then math.pi else 0, 0), 0.72 + 0.1 * ((i * 3 + n) % 5), 0.03 + 0.05 * p.row + 0.03 * n)
				pile.pet, pile.bone = p, q[1]
				refresh(pile, true)
			end
		end
	end
	local ledge = LEDGE[party.sled.id]
	if ledge then
		refresh(heap("ledge", box, V3(ledge[4] / 3.76, 0.95, ledge[5] / 1.43), CFrame.new(ledge[1], ledge[2], ledge[3]), 1.1, 0.05), true)
	end
	quiet, rest, nod, flown, wasAir, wasSlow, shaker = 0, 2, 9, 0, false, false, nil
	gale, squall, still, tick = 0, 0, 0, 0
end

local function fly(at: Vector3, v: Vector3, size: number)
	local part = table.remove(spare)
	if not part then
		return
	end
	part.Size = V3(1, 0.92, 0.95) * size
	table.insert(bits, { part = part, at = at, v = v, spin = V3(math.random() - 0.5, math.random() - 0.5, math.random() - 0.5) * 16, turn = A(math.random() * 6, math.random() * 6, 0), t = 0 })
end

-- Сугроб срывается: комья летят из него, остаток съезжает к краю и пропадает. push: куда бросило, v: ход саней, part: какая доля сорвалась.
local function shed(p: Pile, push: Vector3, v: Vector3, part: number)
	if p.g < 0.12 or p.off > 0 then
		return
	end
	local at = p.part.CFrame.Position
	local big = math.max(p.part.Size.X, p.part.Size.Z)
	local d = dust :: BasePart
	d.CFrame = CFrame.new(at)
	if p.kind == "s" then
		local n = math.clamp(math.floor(2 + big * 1.6), 2, if small then 3 else 5)
		for i = 1, n do
			local a = i * 2.4 + p.own * 9
			fly(at + V3(math.cos(a), 0.3, math.sin(a)) * big * 0.25, v * 0.86 + push + V3(math.cos(a) * 5, 5 + 3 * math.random(), math.sin(a) * 3), (0.15 + 0.1 * big) * (0.7 + 0.6 * math.random()))
		end
		powder:Emit(math.floor(3 + 5 * p.g * math.min(big, 1.6)))
	elseif p.kind == "c" then
		paper:Emit(math.floor(4 + 8 * p.g))
	else
		glitter.Color = ColorSequence.new(Color3.fromHex(if p.kind == "g" then "FFD24A" else "DDF4FF"))
		glitter:Emit(math.floor(4 + 8 * p.g))
	end
	if part >= 1 then
		local side = p.part.CFrame:VectorToObjectSpace(push)
		side = V3(side.X, 0, side.Z)
		p.way = (if side.Magnitude > 1 then side.Unit else V3(math.cos(p.own * 40), 0, math.sin(p.own * 40))) * big * 0.45
		p.g, p.off = math.min(p.g, 0.45), SLIDE
	else
		p.g *= 1 - part
	end
	refresh(p, true)
end

-- Толчок: сбрасывает снег со всех, каждый чуть позже предыдущего. only: только у одного зверя.
type Drop = { p: Pile, t: number, push: Vector3 }
local drops: { Drop } = {}
function Frost.jolt(push: Vector3)
	for _, p in piles do
		if p.g > 0.12 and p.off <= 0 then
			table.insert(drops, { p = p, t = p.late, push = push })
		end
	end
	nod = 0
end

-- Упал с саней: с него слетает всё, и больше на нём не копится, снег теперь даёт сцена.
function Frost.strip(model: Model, push: Vector3, v: Vector3)
	for _, p in piles do
		if p.weld and p.part:IsDescendantOf(model) then
			shed(p, push, v, 1)
			p.max = 0
		end
	end
end

-- Зверь отряхивается: волна от головы к хвосту, лапы бегут дальше, как бежали.
local function shiver(k: number, t: number, extra: any)
	for i, name in { "Head", "Neck", "Chest", "Body", "Tail" } do
		local w = math.sin(t * 27 - i * 0.85) * k
		local r = extra[name] or { 0, 0, 0 }
		r[1], r[2], r[3] = 0, 0.06 * w * (if i <= 2 then 1 else 0), ((0.26 :: number) - 0.045 * i) * w
		extra[name] = r
	end
	return extra
end

-- Зовётся после поз, перед Rig.flush. y: высота прыжка.
local riders: { any } = {}
-- calm: идёт простой заезд, никакой сцены.
function Frost.update(dt: number, s: any, party: any, driver: any?, friend: any?, calm: boolean)
	if not Frost.on then
		return
	end
	table.clear(riders)
	if driver then
		table.insert(riders, driver)
	end
	if friend then
		table.insert(riders, friend)
	end
	for _, d in riders do
		Frost.wear(d)
	end
	local frame: CFrame = party.frame
	local v = frame.LookVector * s.v
	-- Что случилось с санями в этом кадре.
	local fly1 = Hills.flying(s.d) and not Path.flat
	local air = s.y > 0.4 or fly1
	flown = if air then flown + dt else flown
	if wasAir and not air and flown > 0.15 then
		Frost.jolt(V3(0, 7, 0))
		flown = 0
	end
	local slow = s.slow > 0.45
	local jolt = party.jolt
	if slow and not wasSlow or jolt and jolt.t <= dt * 1.01 then
		Frost.jolt(frame.RightVector * (if jolt then jolt.side * 9 else 0) + frame.LookVector * 10 + V3(0, 6, 0))
	end
	wasAir, wasSlow = air, slow
	for i = #drops, 1, -1 do
		local d = drops[i]
		d.t -= dt
		if d.t <= 0 then
			shed(d.p, d.push, v, 1)
			drops[i] = drops[#drops]
			drops[#drops] = nil
		end
	end

	-- Каюр мотает головой после посадки, остатки слетают с шапки.
	nod += dt
	if nod < 0.75 then
		local w = math.sin(math.max(0, nod - 0.1) * 28) * 0.27 * ease((nod - 0.1) / 0.12) * (1 - ease((nod - 0.45) / 0.3))
		for _, d in riders do
			local j = d and d.joints and d.joints.Neck
			if j and not j.live then
				local at = CFrame.new(j.base.Position)
				j.motor.C0 = at * A(0, w, 0.25 * w) * at:Inverse() * j.motor.C0
			end
		end
	end

	-- Ровная дорога: отряхивается тот, на ком больше всего намело.
	quiet = if not calm or air or slow or jolt or math.abs(s.vx) > 6 or party.climb > 0 or party.drop then 0 else quiet + dt
	rest -= dt
	if not shaker and quiet > CALM and rest < 0 then
		local best: Pile? = nil
		for _, p in piles do
			if p.pet and p.g > 0.75 and (not best or p.g > (best :: Pile).g) then
				best = p
			end
		end
		if best then
			shaker = { pet = (best :: Pile).pet, t = 0, hit = 0 }
		end
	end
	if shaker then
		local now = shaker :: any
		now.t += dt
		local anim = now.pet.rig.anim
		local k = ease(now.t / 0.16) * (1 - ease((now.t - SHAKE + 0.35) / 0.35))
		if now.t >= SHAKE then
			anim.extra, shaker, rest = nil, nil, 1.6
		else
			anim.extra = shiver(k, now.t, anim.extra or {})
			-- Первый взмах сбрасывает верх, второй остальное.
			if now.hit < 2 and now.t > 0.2 + 0.17 * now.hit then
				now.hit += 1
				local side = if now.hit == 1 then 1 else -1
				for _, p in piles do
					if p.pet == now.pet then
						shed(p, frame.RightVector * side * 13 + V3(0, 5, 0), v, if now.hit == 1 then 0.55 else 1)
					end
				end
				if now.hit == 1 then
					Sound.play("snow_shake", 0.85, 0.35)
				end
			end
		end
	end

	-- Намело ещё. Что ложится, решает погода; в снежном мире сыплет из-под лап и без неё.
	local sky = World.sky()
	local kind = WHAT[sky] or (if s.zone == 1 then "s" else nil)
	local hot = HOT[s.zone] == true
	local grow = if air or s.caught then 0 else dt / (if WHAT[sky] then STORM else FILL) * math.clamp(s.v / 40, 0.3, 1.2)
	local top = if hot and kind == "s" then 0.55 else 1 -- в жару снег тает почти так же быстро, как падает
	for i = #piles, 1, -1 do
		local p = piles[i]
		if p.weld and not p.part:IsDescendantOf(Workspace) then
			table.remove(piles, i) -- дублёр ушёл вместе со снегом
			continue
		end
		if p.off > 0 then
			p.off -= dt
			if p.off <= 0 then
				p.g, p.off = 0, 0
				refresh(p, true)
			end
		elseif kind ~= p.kind then
			p.g = math.max(0, p.g - dt / (if hot then 1.6 else 3))
			if p.g == 0 and kind then
				dress(p, kind)
			end
		else
			p.g = math.min(p.max * top, p.g + grow * p.own * (1.25 - 0.6 * p.g))
		end
		if not p.pet and not p.weld then
			p.max = if friend then 0 else 1 -- на полке сидит друг
			p.g = math.min(p.g, p.max)
		end
		refresh(p)
		if p.weld then
			continue
		end
		if p.g >= 0.04 then
			put(p.part, if p.pet then p.pet.rig:node(p.bone :: string) * p.pose else frame * p.pose)
			p.away = false
		elseif not p.away then
			put(p.part, AWAY)
			p.away = true
		end
	end

	-- Капли и пар в жару, блеск инея под сиянием, пар изо рта на морозе: по одному за раз.
	tick -= dt
	if tick <= 0 then
		tick = if small then 0.32 else 0.16
		turn += 1
		local d = dust :: BasePart
		local p = if #piles > 0 then piles[turn % #piles + 1] else nil
		if p and p.g > 0.1 and p.off <= 0 then
			if hot and p.kind == "s" then
				d.CFrame = p.part.CFrame * CFrame.new((turn % 3 - 1) * p.part.Size.X * 0.4, -p.part.Size.Y * 0.4, 0)
				drop:Emit(1)
				if turn % 2 == 0 then
					steam:Emit(1)
				end
			elseif sky == "aurora" then
				d.CFrame = p.part.CFrame
				glitter.Color = ColorSequence.new(Color3.fromHSV(0.42 + 0.35 * (0.5 + 0.5 * math.sin(s.t * 0.4)), 0.45, 1))
				glitter:Emit(1)
			end
		end
		if turn % 3 == 0 and not hot and (sky == "blizzard" or sky == "fullmoon" or sky == "aurora" or s.zone == 1) then
			local who = math.floor(turn / 3) % (#party.pets + #riders) + 1
			local rider = riders[who - #party.pets]
			local head = rider and rider.model:FindFirstChild("Head") :: BasePart?
			if head then
				d.CFrame = head.CFrame * CFrame.new(0, -0.25, -0.8)
			elseif party.pets[who] then
				local rig = party.pets[who].rig
				d.CFrame = CFrame.lookAlong(rig:node("Head") * V3(0, -0.02 * rig.height, -0.2 * rig.size.Z), frame.LookVector)
			end
			breath.Speed = NumberRange.new(s.v * 0.8, s.v * 0.95) -- летит вперёд чуть медленнее саней
			breath:Emit(2)
		end
	end

	-- Поза метели уступает всему остальному: повороту, прыжку, тычку, сцене. Каюр и друг ждут ровной дороги, звери только земли под ногами.
	local storm = sky == "blizzard"
	local rough = air or slow or jolt ~= nil or party.climb > 0.05 or party.drop ~= nil or party.cower > 0.05 or not calm
	local busy = rough or math.abs(s.vx) > 14 or s.nitro > 0 or s.boost > 0 or s.duck > 0 or party.yay < 1.8 or nod < 0.9
	still = if busy then 0 else still + dt
	gale = math.clamp(gale + (if storm and still > 0.6 then dt / 0.8 else -dt / 0.45), 0, 1)
	squall = math.clamp(squall + (if storm and not rough then dt / 0.6 else -dt / 0.4), 0, 1)
	for _, p in party.pets do
		p.rig.anim.squall = ease(squall)
	end
	if gale > 0 then
		local w = ease(gale)
		local beat = 0.06 * math.sin(s.t * 9) + 0.03 * math.sin(s.t * 17) -- ветер треплет
		if driver then
			Double.mix(driver, "RightShoulder", 2.2 + beat, 0.29, -0.84, w)
			Double.mix(driver, "RightElbow", 0.49 - beat, 0, 0, w)
			Double.mix(driver, "Waist", -0.4 - 0.4 * beat, 0.12, 0, w * 0.85)
			Double.mix(driver, "Neck", -0.16 + beat, 0.1, 0, w)
		end
		if friend then
			for side = -1, 1, 2 do
				local name = if side < 0 then "Left" else "Right"
				-- Левой закрывается, в правой снежок: она опущена на колени.
				Double.mix(friend, name .. "Shoulder", if side < 0 then 1.25 + beat else 0.55 - beat, 0, -0.5 * side, w)
				Double.mix(friend, name .. "Elbow", if side < 0 then 1.95 else 0.8, 0, 0, w)
			end
			Double.mix(friend, "Waist", -0.62 - beat, 0, 0, w)
			Double.mix(friend, "Neck", -0.4 + beat, 0, 0, w)
		end
	end

	-- Комья: летят, отстают от саней и рассыпаются о дорогу.
	for i = #bits, 1, -1 do
		local b = bits[i]
		b.t += dt
		b.v = (b.v - V3(0, GRAVITY * dt, 0)) * math.exp(-0.9 * dt)
		b.at += b.v * dt
		local ground = if b.v.Y < 0 then Path.frame(Path.START_Z - b.at.Z - Path.fore).Position.Y else -math.huge -- вверх летит: до дороги далеко
		if b.at.Y < ground + 0.1 or b.t > 1.6 then
			if b.t <= 1.6 then
				(dust :: BasePart).CFrame = CFrame.new(b.at.X, ground + 0.3, b.at.Z)
				powder:Emit(2)
			end
			put(b.part, AWAY)
			table.insert(spare, b.part)
			bits[i] = bits[#bits]
			bits[#bits] = nil
		else
			b.turn = b.turn * A(b.spin.X * dt, b.spin.Y * dt, b.spin.Z * dt)
			put(b.part, CFrame.new(b.at) * b.turn)
		end
	end
end

function Frost.clear()
	Frost.on = false
	if shaker then
		(shaker :: any).pet.rig.anim.extra = nil
		shaker = nil
	end
	table.clear(drops)
	for _, p in piles do
		if p.pet then
			p.pet.rig.anim.squall = nil
		end
		if p.weld then
			local box = p.part:FindFirstAncestor("Frost")
			if box then
				box:Destroy()
			end
		else
			(p.part.Parent :: Instance):Destroy()
		end
	end
	table.clear(piles)
	for _, b in bits do
		b.part.CFrame = AWAY
		table.insert(spare, b.part)
	end
	table.clear(bits)
end

return Frost
