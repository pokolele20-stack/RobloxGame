--!strict
-- Снег на телах: оседает на шапке и плечах каюра и друга, на спинке саней и холках зверей. Толчок его сбрасывает, зверь на ровной дороге отряхивается сам.
-- Только вид: ничего не отправляет и на заезд не влияет. Лепка kit_trace_<мир>.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")
local Workspace = game:GetService("Workspace")
local Hills = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Hills"))
local Rig = require(script.Parent.Rig)
local Make = require(script.Parent.Make)
local Path = require(script.Parent.Path)
local Sound = require(script.Parent.Sound)
local World = require(script.Parent.World)
local Harness: { [string]: { any } } = require(script.Parent.Harness)
local Models = ReplicatedStorage:WaitForChild("Models")

local V3, A = Vector3.new, CFrame.Angles
local AWAY = CFrame.new(0, -4000, 0)
local small = UserInputService.TouchEnabled and not UserInputService.KeyboardEnabled
-- За сколько секунд наметает полную шапку: сыплет из-под лап, в метель быстрее.
local FILL, STORM = 24, 5
local GRAVITY = 92
local SHAKE = 0.95 -- сколько зверь отряхивается
local CALM = 1.1 -- сколько дорога должна быть ровной, чтобы он за это взялся

-- Полка саней, на которую ложится снег: место, ширина и глубина. Измерено по сеткам, studs.
local LEDGE: { [string]: { number } } = { sled_start = { 0.05, 4.74, 3.5, 3.1, 1.15 } }

-- Один сугроб. g: сколько намело, own: быстрее или медленнее соседей, seen: при каком g его размер ставили последний раз.
type Pile = { part: BasePart, size: Vector3, g: number, own: number, seen: number, max: number, weld: Weld?, at: CFrame, pet: any?, bone: string?, late: number, body: any? }
type Bit = { part: BasePart, at: Vector3, v: Vector3, spin: Vector3, turn: CFrame, t: number }

local Frost = { on = false }
local piles: { Pile } = {}
local bits: { Bit } = {}
local spare: { BasePart } = {}
local folder: Folder? = nil
local dust: BasePart? = nil
local powder: any = nil
local quiet = 0 -- сколько секунд дорога ровная
local wasAir, wasSlow = false, false
local flown = 0
local nod = 9 -- сколько прошло с посадки: каюр мотает головой
local shaker: { pet: any, t: number, hit: number }? = nil
local rest = 0 -- сколько ещё никто не отряхивается

local function put(part: BasePart, at: CFrame)
	local i = #Rig.moveParts + 1
	Rig.moveParts[i], Rig.moveFrames[i] = part, at
end
local function ease(u: number): number
	u = math.clamp(u, 0, 1)
	return u * u * (3 - 2 * u)
end

local function piece(id: string, parent: Instance): (BasePart, Vector3)
	local model = Rig.static(id, nil, AWAY, nil, parent)
	local part = model:FindFirstChildWhichIsA("BasePart") :: BasePart
	part.CastShadow = false
	return part, part.Size
end

-- Размер от того, сколько намело: сперва плоская корка, потом пухлая шапка со свесом.
local function shape(p: Pile): Vector3
	local g = p.g
	local wide = 0.45 + 0.55 * ease(g * 1.25)
	return V3(p.size.X * wide, p.size.Y * (0.08 + 0.92 * g ^ 0.8), p.size.Z * wide)
end
-- Кусок лежит низом на теле. До первой корки спрятан внутри.
local function sit(p: Pile): CFrame
	return p.at * CFrame.new(0, shape(p).Y * 0.42 - (if p.g < 0.05 then 0.35 else 0), 0)
end
local function refresh(p: Pile, force: boolean?)
	if force or math.abs(p.g - p.seen) > 0.03 then
		p.seen = p.g
		p.part.Size = shape(p)
		if p.weld then
			(p.weld :: Weld).C0 = sit(p)
		end
	end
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
	local function pile(id: string, on: BasePart, at: CFrame, scale: Vector3, own: number, late: number)
		local part, size = piece(id, box)
		part.Anchored, part.Massless = false, true
		local weld = Instance.new("Weld")
		weld.Part0, weld.Part1, weld.Parent = on, part, part
		local p: Pile = { part = part, size = size * scale, g = 0, own = own, seen = -1, max = 1, weld = weld, at = at, late = late, body = d }
		refresh(p, true)
		table.insert(piles, p)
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
	pile("ts_hat", head, CFrame.new(0, peak - 0.06, 0), V3(k, 0.55 + 0.45 * k, k), 1, 0.16)
	local wide, up = chest.Size.X / 2, chest.Size.Y / 2
	for side = -1, 1, 2 do
		pile("ts_shoulder", chest, CFrame.new(side * wide * 0.98, up - 0.05, 0.05) * A(0, if side > 0 then 0 else math.pi, side * -0.12), V3(1, 0.95, math.min(1, chest.Size.Z)), 0.85 + 0.1 * side, 0.02)
	end
end

function Frost.begin(party: any, zone: number)
	Frost.clear()
	Frost.on = zone == 1 -- остальные миры ждут своей лепки
	if not Frost.on then
		return
	end
	if not folder then
		local box = Instance.new("Folder")
		box.Name, box.Parent = "Frost", Rig.root
		folder = box
		for i = 1, if small then 10 else 18 do
			spare[i] = piece(if i % 3 == 0 then "ts_chunk" else "ts_crumb", box)
		end
		dust = Make.anchor(AWAY, box)
		powder = Make.emitter(dust :: BasePart, { color = Color3.new(1, 1, 1), size = 1.1, life = 0.55, speed = 9, spread = 70, smoke = true, gravity = 14 })
	end
	local function pile(id: string, scale: Vector3, at: CFrame, own: number, late: number, pet: any?, bone: string?)
		local part, size = piece(id, folder :: Folder)
		local p: Pile = { part = part, size = size * scale, g = 0, own = own, seen = -1, max = 1, at = at, late = late, pet = pet, bone = bone }
		refresh(p, true)
		table.insert(piles, p)
	end
	for i, p in party.pets do
		local ring = Harness[p.rig.id]
		if ring then
			-- Холка: верхняя точка обхвата груди, поперёк на полспины. Обхват идёт поверх шерсти, поэтому сугроб утоплен: край не висит.
			local k = p.rig.scale
			local peak = V3(ring[2][1], ring[2][2], ring[2][3]) * k
			local left, right = V3(ring[4][1], ring[4][2], ring[4][3]) * k, V3(ring[12][1], ring[12][2], ring[12][3]) * k
			local up = (peak - (left + right) / 2).Unit
			local x = (left - right).Unit
			local wide = math.clamp((left - right).Magnitude * 0.35, 0.3, 1.8)
			pile("ts_wither", V3(wide, wide * 0.85, wide), CFrame.fromMatrix(peak - up * 0.34 * wide, x, up, x:Cross(up)), 0.8 + 0.13 * (i % 4), 0.03 + 0.05 * p.row, p, ring[1])
		end
	end
	local ledge = LEDGE[party.sled.id]
	if ledge then
		pile("ts_ledge", V3(ledge[4] / 3.76, 0.95, ledge[5] / 1.43), CFrame.new(ledge[1], ledge[2], ledge[3]), 1.1, 0.05)
	end
	quiet, rest, nod, flown, wasAir, wasSlow, shaker = 0, 2, 9, 0, false, false, nil
end

local function fly(at: Vector3, v: Vector3, size: number)
	local part = table.remove(spare)
	if not part then
		return
	end
	part.Size = part.Size.Unit * size * 1.7
	table.insert(bits, { part = part, at = at, v = v, spin = V3(math.random() - 0.5, math.random() - 0.5, math.random() - 0.5) * 22, turn = A(math.random() * 6, math.random() * 6, 0), t = 0 })
end

-- Сугроб срывается: комья летят из него, на теле остаётся корка. push: куда бросило, v: ход саней.
local function shed(p: Pile, push: Vector3, v: Vector3)
	if p.g < 0.12 then
		return
	end
	local at = (p.part :: BasePart).CFrame.Position
	local big = math.max(p.size.X, p.size.Z) * p.g
	local n = math.clamp(math.floor(1 + big * 1.2), 1, 3)
	for i = 1, n do
		local a = i * 2.4 + p.own * 9
		fly(at + V3(math.cos(a), 0.25, math.sin(a)) * big * 0.2, v * 0.86 + push + V3(math.cos(a) * 5, 5 + 3 * math.random(), math.sin(a) * 3), 0.26 + 0.2 * big * (0.6 + 0.5 * math.random()))
	end
	local d = dust :: BasePart
	d.CFrame = CFrame.new(at)
	powder:Emit(math.floor(3 + 5 * p.g * math.min(big, 1.6)))
	p.g *= 0.07
	refresh(p, true)
end

-- Толчок: сбрасывает снег со всех, каждый чуть позже предыдущего. only: только у одного зверя.
type Drop = { p: Pile, t: number, push: Vector3 }
local drops: { Drop } = {}
function Frost.jolt(push: Vector3)
	for _, p in piles do
		if p.g > 0.12 then
			table.insert(drops, { p = p, t = p.late, push = push })
		end
	end
	nod = 0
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
function Frost.update(dt: number, s: any, party: any, driver: any?, friend: any?)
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
			shed(d.p, d.push, v)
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
	quiet = if air or slow or jolt or math.abs(s.vx) > 6 or party.climb > 0 or party.drop then 0 else quiet + dt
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
			for _, p in piles do
				if p.pet == now.pet and now.hit < 2 and now.t > 0.2 + 0.17 * now.hit then
					now.hit += 1
					local side = if now.hit == 1 then 1 else -1
					local left = p.g
					shed(p, frame.RightVector * side * 13 + V3(0, 5, 0), v)
					p.g = if now.hit == 1 then left * 0.4 else 0.04 -- первый взмах сбрасывает верх, второй остальное
					refresh(p, true)
					if now.hit == 1 then
						Sound.play("snow_shake", 0.85, 0.35)
					end
				end
			end
		end
	end

	-- Намело ещё.
	local grow = if air then 0 else dt / (if World.sky() == "blizzard" then STORM else FILL) * math.clamp(s.v / 40, 0.3, 1.2)
	local melt = if s.zone == 1 then 0 else dt / 3 -- в другом мире снег с тел сходит
	for i = #piles, 1, -1 do
		local p = piles[i]
		if p.weld and not p.part:IsDescendantOf(Workspace) then
			table.remove(piles, i) -- дублёр ушёл вместе со снегом
			continue
		end
		p.g = if melt > 0 then math.max(0, p.g - melt) else math.min(p.max, p.g + grow * p.own * (1.25 - 0.6 * p.g))
		refresh(p)
		if p.pet then
			put(p.part, p.pet.rig:node(p.bone :: string) * sit(p))
		elseif not p.weld then
			p.max = if friend then 0 else 1 -- на полке сидит друг
			p.g = math.min(p.g, p.max)
			put(p.part, frame * sit(p))
		end
	end

	-- Комья: летят, отстают от саней и рассыпаются о дорогу.
	for i = #bits, 1, -1 do
		local b = bits[i]
		b.t += dt
		b.v = (b.v - V3(0, GRAVITY * dt, 0)) * math.exp(-0.9 * dt)
		b.at += b.v * dt
		local ground = Path.frame(Path.START_Z - b.at.Z - Path.fore).Position.Y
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
