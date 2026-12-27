--!strict
-- Следы на дороге: две колеи от полозьев, отпечатки лап упряжки и хранителя, вмятины на посадке. Лепка kit_trace_<мир>, краски мира.
-- Все детали заведены до старта и живут между заездами: по ходу только переставляются, старые идут в дело снова. В новом мире деталь при первом же следе меняет сетку.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")
local Workspace = game:GetService("Workspace")
local Hills = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Hills"))
local Balance = require(ReplicatedStorage.Shared.Balance)
local Zones = require(ReplicatedStorage.Shared.Zones)
local Rig = require(script.Parent.Rig)
local Make = require(script.Parent.Make)
local Path = require(script.Parent.Path)
local Beast = require(script.Parent.Beast)
local Spots = require(script.Parent.Spots)
local Models = ReplicatedStorage:WaitForChild("Models")

local V3 = Vector3.new
local AWAY = CFrame.new(0, -4000, 0)
local small = UserInputService.TouchEnabled and not UserInputService.KeyboardEnabled
local LONG = 4 -- длина куска колеи в лепке
local PACE = 0.075 -- сколько секунд пути в одном куске: на быстрых санях куски длиннее, а не чаще
local LIFE = if small then 1.1 else 2.6 -- сколько живёт след
local MELT = 0.6 -- за сколько он пропадает совсем
local SLIP, CALM = 0.3, 0.2 -- с какого угла между полозом и ходом саней снег сгребает валом и при каком перестаёт
local NEAR = 0.45 -- выше над дорогой колеи нет
local GAP = 0.3 -- на гребне задок полозьев приподнят: выше этого колея рвётся, в разрыве пыль
local TOUCH = 0.1 -- подошва легла
local HIGH = 0.22 -- выше над дорогой след уже не печатается
local OVER = 1.13 -- во сколько раз отпечаток больше ступни

-- Где полозья касаются дороги: сколько вбок от середины саней и задний край. Измерено по сеткам, studs.
local RUN: { [string]: { number } } = {
	sled_start = { 1.83, 4.04 }, sled_husky = { 2.2, 4.07 }, sled_moss = { 2.18, 3.71 }, sled_crystal = { 2.2, 3.73 }, sled_sun = { 2.12, 4.27 }, sled_candy = { 2.4, 4 },
	sled_lava = { 2.28, 3.86 }, sled_shroom = { 2.24, 4.06 }, sled_comet = { 2.08, 4.02 }, sled_yeti = { 2.02, 4.67 }, sled_aurora = { 1.96, 3.69 }, sled_drakkar = { 1.84, 3.75 },
}
-- Кто чем ступает, остальные лапой.
local FOOT: { [string]: string } = {
	snow_markhor = "hoof", spirit_stag = "hoof", lava_babirusa = "hoof", celestial_qilin = "hoof",
	dune_secretary = "claw", moss_shoebill = "claw", magma_therizino = "claw", inferno_dragon = "claw", nebula_quetzal = "claw", phoenix = "claw", leaf_pangolin = "claw", prism_mantis = "claw", crystal_dragon = "claw",
	frost_mammoth = "pad", grove_tortoise = "pad", candy_baku = "pad", toxic_hydra = "pad", void_tarasque = "pad",
	candy_kraken = "tent", yeti_king = "foot", forest_leshy = "foot",
}
local SHAPES = { "rut", "skid", "grow", "taper", "dent", "paw", "hoof", "claw", "pad", "tent", "foot", "fist" }
local DUST = { "FFFFFF", "6BBF4E", "E9DDFF", "FFE3A6", "FFD9EE", "4A3838", "8FD66A", "8E86D8" } -- пыль мира: рваное место на гребне

-- Запас деталей одного назначения, по кругу. at: место следа без поправки на лепку, size: как растянут, id: какая на детали сетка.
type Pool = { parts: { BasePart }, id: { string }, at: { CFrame }, k: { Vector3 }, now: { Vector3 }, zone: { number }, t: { number }, head: number, tail: number }
type Print = { p: Pool, i: number, at: Vector3, wide: number }
type Foot = { rig: any, leg: any, wait: number, best: number, at: CFrame? }
-- w и bank: каким полоз начал живой кусок (0 узко, 1 с валом) и с какой стороны вал.
type Side = { x: number, n: number, on: boolean, from: Vector3, last: Vector3?, w: number, bank: number, fresh: boolean }

local Trace = { on = false } -- on: в этом заезде следы печатаются
local pools: { [string]: Pool } = {}
local folder: Folder? = nil
local clock, turn = 0, 0
local long = LONG
local sides: { Side } = {}
local due: { Foot } = {} -- кто коснулся дороги: место снимается, когда поза уже посчитана
local recent: { [any]: { Print } } = {}
local high = 0 -- сколько сани в воздухе
local world = 1
local dust: BasePart? = nil
local powder: ParticleEmitter? = nil

local function put(part: BasePart, at: CFrame)
	local i = #Rig.moveParts + 1
	Rig.moveParts[i], Rig.moveFrames[i] = part, at
end

-- Образец каждой сетки: размер, середина и ящик, где лежат такие детали.
type Src = { part: MeshPart, base: Vector3, mid: Vector3, box: Model }
local sources: { [string]: Src } = {}
local function source(id: string): Src
	local s = sources[id]
	if not s then
		local part = (Models:FindFirstChild(id) :: any):FindFirstChildWhichIsA("MeshPart") :: MeshPart
		local box = Instance.new("Model")
		box.Name, box.Parent = id, folder
		s = { part = part, base = part.Size, mid = part.Position, box = box }
		sources[id] = s
	end
	return s
end
local function pool(key: string, id: string, count: number): Pool
	local p = pools[key]
	if not p then
		p = { parts = {}, id = {}, at = {}, k = {}, now = {}, zone = {}, t = {}, head = 0, tail = 1 }
		pools[key] = p
	end
	if #p.parts < count then
		local s = source(id)
		local model = Rig.static(id, nil, AWAY, nil, folder)
		local one = model:FindFirstChildWhichIsA("BasePart") :: BasePart
		one.CastShadow = false
		for i = #p.parts + 1, count do
			local part = one:Clone()
			part.CFrame, part.Parent = AWAY, s.box
			p.parts[i], p.id[i], p.now[i] = part, id, Vector3.one
		end
		model:Destroy()
	end
	return p
end
local function size(p: Pool, k: number, scale: Vector3)
	local d = scale - p.now[k]
	if math.abs(d.X) > 0.03 or math.abs(d.Y) > 0.03 or math.abs(d.Z) > 0.01 then
		p.now[k] = scale
		p.parts[k].Size = source(p.id[k]).base * scale
	end
end
-- Сетка другого мира или другой ступни.
local function dress(p: Pool, k: number, id: string)
	if p.id[k] ~= id then
		local s = source(id)
		local part = p.parts[k] :: MeshPart
		part:ApplyMesh(s.part)
		part.TextureID = s.part.TextureID
		part.Parent = s.box
		p.id[k], p.now[k] = id, Vector3.zero
	end
end
-- Берёт деталь: самая старая уходит из своего следа.
local function take(p: Pool, shape: string, zone: number): number
	p.head += 1
	if p.head - p.tail >= #p.parts then
		p.tail += 1
	end
	local k = (p.head - 1) % #p.parts + 1
	dress(p, k, `tr{zone}_{shape}`)
	p.at[k], p.t[k], p.zone[k] = AWAY, clock, zone
	return k
end
local function lay(p: Pool, k: number, at: CFrame, scale: Vector3)
	p.at[k], p.k[k], p.t[k] = at, scale, clock
	size(p, k, scale)
	put(p.parts[k], at * CFrame.new(source(p.id[k]).mid * scale))
end

-- Верх плиты под точкой. На горке плиты лежат по хорде, над обрывом дороги нет.
local STEP = 10
local function floor(at: Vector3): number?
	local d = Path.START_Z - at.Z - Path.fore
	local h = if Path.flat then nil else Hills.at(d)
	if h and d > h.a and d < h.foot then
		if d > h.lip and d < h.land then
			return nil
		end
		local a = if d >= h.land then h.land else h.a
		local i, u = math.modf((d - a) / STEP)
		local low = Path.frame(a + i * STEP).Position.Y
		return low + (Path.frame(a + (i + 1) * STEP).Position.Y - low) * u
	end
	return Path.frame(d).Position.Y
end
local function onto(at: Vector3): Vector3?
	local y = floor(at)
	return y and V3(at.X, y, at.Z)
end

-- Мир под точкой: упряжка входит в него раньше саней, хранитель позже.
local function zoneAt(at: Vector3): number
	return math.clamp(Zones.indexAt(Path.START_Z - at.Z - Path.fore), math.max(1, world - 1), math.min(#Zones.list, world + 1))
end

-- Подошва: середина, ширина и длина. Измерено по сетке зверя (Spots).
local function sole(rig: any, leg: any): ({ number }, CFrame)
	local bone = if leg.bones[3] ~= "" then leg.bones[3] else leg.bones[2]
	local spot = Spots[rig.id]
	return spot and spot.feet[bone] or { 0, -0.4, 0, 1, 1.6 }, rig:node(bone)
end
local function kind(rig: any, leg: any): string
	return if leg.arm then "fist" else FOOT[rig.id] or "paw"
end
-- Отпечаток чуть больше ступни и почти её пропорций. Вал у мелочи той же толщины, у хранителя выше.
local function sized(rig: any, s: { number }, id: string): Vector3
	local base = source(id).base
	local x, z = math.max(0.5, s[4] * rig.scale) * OVER / base.X, math.max(0.5, s[5] * rig.scale) * OVER / base.Z
	z = math.clamp(z, x * 0.8, x * 1.3)
	return V3(x, math.max(0.75, x * 0.55), z)
end

local function legs(rig: any): { any }
	return (rig.anim.b or Beast.ready(rig)).legs
end

-- Нога встала на дорогу. deep: упал с высоты, печатаются все ноги сразу.
function Trace.step(rig: any, leg: any, deep: boolean?)
	if Trace.on and leg then
		table.insert(due, { rig = rig, leg = leg, wait = if deep then 0.14 else 0.1, best = 9 })
	end
end
function Trace.stamp(rig: any)
	if not Trace.on or not rig then
		return
	end
	for _, leg in legs(rig) do
		if leg.down then
			Trace.step(rig, leg, true)
		end
	end
end

-- Ждёт самой низкой точки подошвы. true: след лёг или уже не ляжет.
local function print(foot: Foot): boolean
	local rig = foot.rig
	local s, bone = sole(rig, foot.leg)
	local at = bone * (V3(s[1], s[2], s[3]) * rig.scale)
	local ground = onto(at)
	local big = math.max(1, rig.height / 10)
	if ground then
		local up = at.Y - ground.Y
		if up < foot.best then
			local look = bone.LookVector
			local ahead = ground + V3(look.X, 0, look.Z).Unit
			foot.best, foot.at = up, CFrame.lookAt(ground, onto(ahead) or ahead)
			if up > TOUCH * big and foot.wait > 0 then
				return false
			end
		end
	elseif foot.wait > 0 then
		return false
	end
	local place = foot.at
	if not place or foot.best > HIGH * big then
		return true
	end
	local p0 = place.Position
	if math.abs(p0.X - Path.frame(Path.START_Z - p0.Z - Path.fore).Position.X) > Balance.TRACK_HALF - 1 then
		return true -- бордюр и обочина
	end
	local shape = kind(rig, foot.leg)
	local p = pools[if rig.anim.hunter then (if foot.leg.arm then "arm" else "guard") else "pet_" .. shape]
	if not p then
		return true
	end
	local zone = zoneAt(p0)
	if shape == "tent" then -- по дороге шлёпает не кончик, а весь изгиб щупальца
		s = { s[1], s[2], s[3], 0.09 * rig.height / rig.scale, 0.2 * rig.height / rig.scale }
	end
	local scale = sized(rig, s, `tr{zone}_{shape}`)
	-- Свой свежий след под новым убирается: два рядом слипались в кашу.
	local mine = recent[rig]
	if not mine then
		mine = {}
		recent[rig] = mine
	end
	local wide = math.max(s[4], s[5]) * rig.scale
	for i = #mine, 1, -1 do
		local o = mine[i]
		local gone = o.i <= o.p.head - #o.p.parts or o.i < o.p.tail
		if not gone and (o.at - p0).Magnitude < 0.8 * (wide + o.wide) / 2 then
			local k = (o.i - 1) % #o.p.parts + 1
			o.p.at[k], gone = AWAY, true
			put(o.p.parts[k], AWAY)
		end
		if gone then
			table.remove(mine, i)
		end
	end
	lay(p, take(p, shape, zone), place, scale)
	table.insert(mine, { p = p, i = p.head, at = p0, wide = wide })
	return true
end

-- Кусок колеи от a до b. grow: полоз расходится от узкого к валу, taper: обратно. Вал в лепке слева, вправо кусок разворачивается, и два перехода меняются местами.
local TURN = CFrame.Angles(0, math.pi, 0)
local function form(w0: number, w1: number, bank: number): string
	return if w0 == w1 then (if w0 == 0 then "rut" else "skid") elseif (w1 > w0) == (bank > 0) then "grow" else "taper"
end
local function groove(p: Pool, k: number, a: Vector3, b: Vector3, bank: number)
	local dir = b - a
	if dir.Magnitude > 0.05 then
		lay(p, k, CFrame.lookAt((a + b) / 2, b) * (if bank < 0 then TURN else CFrame.identity), V3(1, 1, dir.Magnitude / LONG))
	end
end
-- Живой кусок под полозом: у каждой стороны свой, всегда сходится к полозу узким концом.
local function live(side: Side, a: Vector3, b: Vector3)
	local shape = form(side.w, 0, side.bank)
	for _, name in { "rut", "grow", "taper" } do
		local p = pools["live_" .. name]
		if name == shape then
			dress(p, side.n, `tr{zoneAt(b)}_{name}`)
			groove(p, side.n, a, b, if side.w == 1 then side.bank else 1)
		elseif p.at[side.n] ~= AWAY then
			p.at[side.n] = AWAY
			put(p.parts[side.n], AWAY)
		end
	end
end
local function settle(side: Side, b: Vector3, w: number, bank: number)
	local shape = form(side.w, w, bank)
	local p = pools[shape]
	local a = side.from
	groove(p, take(p, shape, zoneAt(b)), if side.fresh then a - V3(0, 0.5, 0) else a, b, if side.w + w > 0 then bank else 1)
	side.from, side.w, side.bank, side.fresh = b, w, bank, false
end
-- Полоз оторвался: живой кусок остаётся лежать как есть.
local function lift(side: Side)
	if side.on then
		if side.last and (side.last - side.from).Magnitude > 0.5 then
			settle(side, side.last - V3(0, 0.5, 0), 0, side.bank) -- концом уходит в дорогу, а не обрубком
		end
		for _, name in { "rut", "grow", "taper" } do
			local p = pools["live_" .. name]
			p.at[side.n] = AWAY
			put(p.parts[side.n], AWAY)
		end
	end
	side.on, side.last = false, nil
end
local function runner(side: Side, at: Vector3, slip: number, look: Vector3)
	if side.last and (at - side.last :: Vector3).Magnitude > 40 then
		side.last = nil
		lift(side) -- сани переставили
	end
	local last = side.last
	side.last = at
	if not side.on or not last then
		-- Первый кусок хвостом уходит в дорогу: колея начинается не обрубком.
		side.on, side.from, side.w, side.bank, side.fresh = true, at - look * long * 0.6, 0, 1, true
		last = at
	end
	-- Полоз прошёл кусок целиком: он остаётся лежать, следующий начинается с этого стыка. В заносе куски вдвое короче.
	local bank = if slip < 0 then -1 else 1
	local wide = math.abs(slip) > (if side.w == 1 then CALM else SLIP) and (side.w == 0 or bank == side.bank)
	local step = if wide or side.w == 1 or math.abs(slip) > 0.12 then long / 2 else long
	for _ = 1, 8 do
		local far = at - side.from
		if far.Magnitude < step then
			break
		end
		local path, rel = at - last :: Vector3, last :: Vector3 - side.from
		local a, b, c = path:Dot(path), rel:Dot(path), rel:Dot(rel) - step * step
		local u = if a > 1e-6 then math.clamp((-b + math.sqrt(math.max(0, b * b - a * c))) / a, 0, 1) else 1
		settle(side, last :: Vector3 + path * u, if wide then 1 else 0, if side.w == 1 then side.bank else bank)
	end
	live(side, if side.fresh then side.from - V3(0, 0.5, 0) else side.from, at)
end

-- Как след стареет. Сперва то, что видно с саней: первые полсекунды после шага (a от 0 до 1), потом пропадает совсем (u от 0 до 1).
-- Отдаёт ширину, высоту, длину, насколько ушёл вниз и наклон. Колея в длину не тянется: стыки разошлись бы.
local function ease(u: number): number
	return u * u * (3 - 2 * u)
end
local AGE: { { long: number, now: (a: number, t: number) -> (number, number, number), off: (u: number) -> (number, number, number, number) } } = {
	{ long = 0, now = function() return 1, 1, 0 end, off = function(u) return 1, 1, 1.1 * u * u, 0 end }, -- снег: след тонет
	{ long = 0.5, now = function(a) return 1 + 0.08 * a, 1 - 0.4 * ease(a), 0 end, off = function(u) return 1 + 0.3 * u, 1 - 0.5 * u, 0.7 * u * u, 0.5 * u end }, -- мох приподнимается, хвою сметает вбок
	{ long = 0.45, now = function(a) -- осколки оседают внутрь толчками
		local j = math.floor(a * 3)
		local e = (j + ease(math.min(1, (a * 3 - j) * 2.2))) / 3
		return 1 - 0.14 * e, 1 - 0.62 * e, 0
	end, off = function(u) return 0.86 - 0.3 * u, 0.38 * (1 - u) + 0.03, 0.05 * u, 0 end },
	{ long = 0.55, now = function(a) return 1 + 0.16 * a, 1 - 0.6 * a, 0 end, off = function(u) return 1.16 + 0.14 * u, 0.4 * (1 - u) + 0.02, 0.04 * u, 0 end }, -- песок стекает в лунку
	{ long = 0.6, now = function(a) return 1 - 0.3 * ease(a), 1 + 0.15 * ease(a), 0 end, off = function(u) return 0.7 - 0.55 * u, 1.15 - 0.9 * u, 0.1 * u, 0 end }, -- глазурь смыкается
	{ long = 0.6, now = function(a) return 1, 1, 0.075 * ease(a) end, off = function(u) return 1, 1, 0.075 + 0.6 * u * u, 0.12 * u end }, -- жар гаснет: дно уходит под корку, потом проседают плитки
	{ long = 0.55, now = function(a, t) return 1 - 0.1 * math.exp(-5 * t) * math.cos(24 * t), 1 + 0.55 * math.exp(-5 * t) * math.sin(24 * t) - 0.3 * a, 0 end, off = function(u) return 1 + 0.2 * u, 0.7 * (1 - u) + 0.03, 0.05 * u, 0 end }, -- слизь пружинит и растекается
	{ long = 0.6, now = function(a) return 1 + 0.4 * a, 1 - 0.5 * a, 0 end, off = function(u) return 1.4 + 0.6 * u, 0.5 * (1 - u) + 0.02, 0.05 * u, 0 end }, -- круги расходятся
}
local function melt(p: Pool, flat: boolean)
	local eye = (Workspace.CurrentCamera :: Camera).CFrame
	local function seen(k: number): boolean
		return (p.at[k].Position - eye.Position):Dot(eye.LookVector) > 0
	end
	while p.tail <= p.head do
		local k = (p.tail - 1) % #p.parts + 1
		local age = clock - p.t[k]
		if p.at[k] ~= AWAY and (age < LIFE or age < LIFE + MELT and seen(k)) then
			break
		end
		put(p.parts[k], AWAY)
		p.tail += 1
	end
	for i = p.tail, p.head do
		local k = (i - 1) % #p.parts + 1
		local way, age = AGE[p.zone[k]], clock - p.t[k]
		local u = (age - LIFE) / MELT
		if u <= 0 and (age > way.long + 0.12 or way.long == 0 or (i + turn) % 2 == 0) or p.at[k] == AWAY or not seen(k) then
			continue
		end
		local x, y, down, roll = 1, 1, 0, 0
		if u > 0 then
			x, y, down, roll = way.off(math.min(1, u))
		else
			x, y, down = way.now(math.clamp((age - 0.08) / way.long, 0, 1), age)
		end
		local scale = p.k[k] * V3(x, y, if flat then 1 else x)
		size(p, k, scale)
		local s = source(p.id[k])
		put(p.parts[k], p.at[k] * CFrame.new(0, -down * (if p.zone[k] == 1 or u > 0 and roll ~= 0 then s.base.Y * scale.Y else 1), 0) * CFrame.Angles(0, 0, roll) * CFrame.new(s.mid * scale))
	end
end

local function age()
	for key, p in pools do
		if not string.find(key, "live_", 1, true) then
			melt(p, key == "rut" or key == "skid" or key == "grow" or key == "taper")
		end
	end
end

local function preload(zone: number)
	for _, shape in SHAPES do
		Rig.warm(`tr{zone}_{shape}`)
	end
end
-- Сани въехали в другой мир: пыль его цвета, сетки следующего уже грузятся.
local function enter(zone: number)
	world = zone
	if powder then
		powder.Color = ColorSequence.new(Color3.fromHex(DUST[zone]))
	end
	preload(math.min(#Zones.list, zone + 1))
end

-- Перед стартом: весь запас под этих зверей и этот ход.
function Trace.begin(party: any, guard: any, zone: number, v: number)
	Trace.clear()
	if not folder then
		local box = Instance.new("Folder")
		box.Name, box.Parent = "Trace", Rig.root
		folder = box
		dust = Make.anchor(AWAY, box)
		powder = Make.emitter(dust :: BasePart, { color = Color3.new(1, 1, 1), size = 1.6, life = 0.5, speed = 6, spread = 60, smoke = true, gravity = 10 })
	end
	Trace.on = true
	preload(zone)
	enter(zone)
	long = LONG * math.clamp(v * PACE / LONG, 1, 2.8)
	local rows = math.ceil((LIFE + MELT) / math.max(PACE, LONG / math.max(v, 53))) * 2 + 4
	local w = `tr{zone}_`
	pool("rut", w .. "rut", rows)
	pool("skid", w .. "skid", if small then 10 else 30)
	for _, name in { "grow", "taper" } do
		pool(name, w .. name, if small then 4 else 8)
	end
	for _, name in { "rut", "grow", "taper" } do
		local p = pool("live_" .. name, w .. name, 2)
		p.at = { AWAY, AWAY }
	end
	pool("dent", w .. "dent", 2)
	-- Сколько следов оставит упряжка, пока первый не пропал: летающие не считаются.
	local want: { [string]: number } = {}
	for _, p in party.pets do
		for _, leg in legs(p.rig) do
			if leg.down then
				local shape = kind(p.rig, leg)
				want[shape] = (want[shape] or 0) + if small then 4 else 9
			end
		end
	end
	for shape, n in want do
		pool("pet_" .. shape, w .. shape, math.min(n, if small then 24 else 54))
	end
	if guard then
		pool("guard", w .. (FOOT[guard.id] or "paw"), if small then 8 else 22)
		pool("arm", w .. "fist", if small then 5 else 10)
	end
	local at = RUN[party.sled.id] or RUN.sled_start
	sides = {}
	for i = 1, 2 do
		sides[i] = { x = (i * 2 - 3) * at[1], n = i, on = false, from = Vector3.zero, w = 0, bank = 1, fresh = true }
	end
	high = 0
end

-- Каждый кадр, когда сани и звери уже стоят на своих местах.
-- jump: сани оторвались от дороги.
function Trace.update(dt: number, party: any, zone: number, jump: boolean)
	if not Trace.on then
		return
	end
	if zone ~= world then
		enter(zone)
	end
	clock += dt
	turn += 1
	local frame: CFrame = party.frame
	local rear = (RUN[party.sled.id] or RUN.sled_start)[2]
	local air = true
	for i, side in sides do
		local at = frame * V3(side.x, 0, rear)
		local ground = onto(at)
		local up = if ground then at.Y - ground.Y else 9
		if ground and up < (if jump then NEAR else 2) then
			air = false
		end
		if not ground or up > (if jump then NEAR else GAP) then
			-- Гребень: полоз приподнят, но не взлетел. Колея рвётся, в разрыве снежная пыль.
			if side.on and ground and not jump then
				local d, e = dust :: BasePart, powder :: ParticleEmitter
				d.CFrame = CFrame.new(ground + V3(0, 0.4, 0))
				e:Emit(5)
			end
			lift(side)
			continue
		end
		local slip = 0
		-- Колея лежит на дороге, но за приподнятым полозом тянется: у края есть юбка вниз (лепка), щели не видно.
		local on = ground + V3(0, math.clamp(up - 0.06, 0, 0.22), 0)
		if side.last then
			local go = frame:VectorToObjectSpace(on - side.last :: Vector3)
			slip = if go.Magnitude > 0.1 then math.atan2(go.X, -go.Z) else 0
		end
		runner(side, on, slip, frame.LookVector)
	end
	if air then
		high += dt
	else
		if high > 0.2 and high < 5 then
			local at = frame * V3(0, 0, 0.8)
			local ground, nose, tail = onto(at), onto(frame * V3(0, 0, -3)), onto(frame * V3(0, 0, 4.6))
			if ground and nose and tail and math.abs((nose.Y + tail.Y) / 2 - ground.Y) < 0.15 then -- на изломе склона вмятина повисла бы
				local p = pools.dent
				lay(p, take(p, "dent", zoneAt(ground)), CFrame.lookAt(ground, nose), Vector3.one)
			end
		end
		high = 0
	end
	for i = #due, 1, -1 do
		local foot = due[i]
		if print(foot) then
			due[i] = due[#due]
			due[#due] = nil
		else
			foot.wait -= dt
		end
	end
	age()
end
-- Сани ведёт сцена: новых следов нет, старые пропадают как обычно.
function Trace.fade(dt: number)
	if not Trace.on then
		return
	end
	clock += dt
	turn += 1
	table.clear(due)
	for _, side in sides do
		lift(side)
	end
	age()
end

function Trace.clear()
	Trace.on = false
	table.clear(due)
	table.clear(recent)
	for _, p in pools do
		for _, part in p.parts do
			part.CFrame = AWAY
		end
		p.head, p.tail = 0, 1
		table.clear(p.at)
	end
end

return Trace
