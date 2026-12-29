--!strict
-- Следы на дороге: две колеи от полозьев, отпечатки лап упряжки и хранителя, вмятины на посадке. Лепка kit_trace_<мир>, краски мира.
-- Все детали заведены до старта и живут между заездами: по ходу только переставляются, старые идут в дело снова. В новом мире деталь при первом же следе меняет сетку.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")
local Workspace = game:GetService("Workspace")
local Hills = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Hills"))
local Balance = require(ReplicatedStorage.Shared.Balance)
local Track = require(ReplicatedStorage.Shared.Track)
local Zones = require(ReplicatedStorage.Shared.Zones)
local Rig = require(script.Parent.Rig)
local Make = require(script.Parent.Make)
local Path = require(script.Parent.Path)
local Beast = require(script.Parent.Beast)
local Spots = require(script.Parent.Spots)
local Soil = require(script.Parent.Soil)
local Models = ReplicatedStorage:WaitForChild("Models")

local V3 = Vector3.new
local AWAY = CFrame.new(0, -4000, 0)
local small = UserInputService.TouchEnabled and not UserInputService.KeyboardEnabled
local LONG = 4 -- длина куска колеи в лепке
local PACE = 0.075 -- сколько секунд пути в одном куске: на быстрых санях куски длиннее, а не чаще
local LIFE = if small then 1 else 2.3 -- сколько живёт след
local MELT = 0.9 -- за сколько он пропадает совсем
local SLIP, CALM = 0.3, 0.2 -- с какого угла между полозом и ходом саней снег сгребает валом и при каком перестаёт
local NEAR = 0.45 -- выше над дорогой колеи нет
local GAP = 0.3 -- на гребне задок полозьев приподнят: выше этого колея рвётся, в разрыве пыль
local HEEL = 0.5 -- сани легли на один полоз: нижний ещё режет дорогу, хотя задок чуть приподнят
local TIP = 1.5 -- длина схода на нет: на концах колея сужается и дно поднимается к дороге
local HOT = { { 0, Color3.fromHex("FF8A2B") }, { 0.35, Color3.fromHex("E8501E") }, { 0.8, Color3.fromHex("A3261F") }, { 1.25, Color3.fromHex("4A1F22") } } :: { { any } } -- жар в колее лавового мира: секунда после полоза и цвет
local TOUCH = 0.1 -- подошва легла
local HIGH = 0.6 -- выше над дорогой след уже не печатается: тяжёлые и прыгуны до плит не достают, их стопа в самом низу ещё на 0,2–0,5 над дорогой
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
local SHAPES = { "rut", "skid", "grow", "taper", "tip", "dent", "paw", "hoof", "claw", "pad", "tent", "foot", "fist" }

-- Запас деталей одного назначения, по кругу. at: место следа без поправки на лепку, size: как растянут, id: какая на детали сетка.
type Pool = { parts: { BasePart }, id: { string }, at: { CFrame }, k: { Vector3 }, now: { Vector3 }, zone: { number }, t: { number }, head: number, tail: number, glow: { Part }?, heat: { number }, life: number? }
type Print = { p: Pool, i: number, at: Vector3, wide: number }
type Foot = { rig: any, leg: any, wait: number, best: number, at: Vector3?, look: Vector3 }
-- w и bank: каким полоз начал живой кусок (0 узко, 1 с валом) и с какой стороны вал.
-- fresh: первый кусок, перед ним лежит сход. old: последние куски, way: где полоз прошёл на самом деле, на один стык больше.
type Back = { p: Pool, k: number, i: number, a: Vector3, b: Vector3, bank: number, moved: boolean }
type Side = { x: number, n: number, on: boolean, from: Vector3, last: Vector3?, w: number, bank: number, fresh: boolean, tip: number?, old: { Back }, way: { Vector3 }, wiped: Vector3? }

local Trace = { on = false, edge = math.huge } -- on: в этом заезде следы печатаются, edge: дальше дороги нет (пропасть первой погони)
local pools: { [string]: Pool } = {}
local LIVE: { [string]: Pool } = {} -- из них живые куски под полозьями
local folder: Folder? = nil
local clock, turn = 0, 0
local long = LONG
local sides: { Side } = {}
local due: { Foot } = {} -- кто коснулся дороги: место снимается, когда поза уже посчитана
local recent: { [any]: { Print } } = {}
local high = 0 -- сколько сани в воздухе
local world = 1
local laid: { [number]: number } = {} -- когда в этом мире печатали последний раз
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
-- Имена сеток собираются один раз: в кадре строки не склеиваются.
local names: { [string]: { string } } = {}
local function named(zone: number, shape: string): string
	local list = names[shape]
	if not list then
		list = {}
		for i = 1, #Zones.list do
			list[i] = `tr{i}_{shape}`
		end
		names[shape] = list
	end
	return list[zone]
end
local function pool(key: string, id: string, count: number, hot: boolean?): Pool
	local p: Pool = pools[key]
	if not p then
		p = { life = nil :: number?, glow = nil :: { Part }?, parts = {}, id = {}, at = {}, k = {}, now = {}, zone = {}, t = {}, heat = {}, head = 0, tail = 1 }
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
			if hot then
				local strip = Instance.new("Part")
				strip.Name, strip.Size, strip.CFrame = "Hot", V3(0.6, 0.05, LONG), AWAY
				strip.Anchored, strip.CanCollide, strip.CanQuery, strip.CanTouch, strip.CastShadow = true, false, false, false, false
				strip.Material, strip.Parent = Enum.Material.SmoothPlastic, folder
				p.glow = p.glow or {};
				(p.glow :: { Part })[i] = strip
			end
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
	dress(p, k, named(zone, shape))
	laid[zone] = clock
	p.at[k], p.t[k], p.zone[k] = AWAY, clock, zone
	return k
end
-- Дно колеи в лаве: тонкая полоса без свечения, цвет меняется с возрастом. down: насколько след уже просел.
local FLOOR = 0.03
local function glow(p: Pool, k: number, zone: number, age: number, down: number)
	local strip = p.glow and p.glow[k]
	if not strip then
		return
	end
	local last = #HOT
	local live = zone == 6 and p.at[k] ~= AWAY and age < 1.5
	if not live then
		if p.heat[k] then
			p.heat[k] = nil
			put(strip, AWAY)
		end
		return
	end
	local i = 1
	while i < last and age >= HOT[i + 1][1] do
		i += 1
	end
	local a, b = HOT[i], HOT[math.min(last, i + 1)]
	local step = math.floor(age * 16)
	if p.heat[k] ~= step then
		p.heat[k] = step
		strip.Color = if i == last then a[2] else (a[2] :: Color3):Lerp(b[2], (age - a[1]) / (b[1] - a[1]))
	end
	local long = LONG * p.k[k].Z + 0.1
	if math.abs(strip.Size.Z - long) > 0.05 then
		strip.Size = V3(0.6 * p.k[k].X, 0.05, long)
	end
	put(strip, p.at[k] * CFrame.new(0, FLOOR * p.k[k].Y - down, 0))
end
local function lay(p: Pool, k: number, at: CFrame, scale: Vector3)
	p.at[k], p.k[k], p.t[k] = at, scale, clock
	size(p, k, scale)
	put(p.parts[k], at * CFrame.new(source(p.id[k]).mid * scale))
end

-- Верх плиты под точкой. На горке плиты лежат по хорде, над обрывом дороги нет.
local STEP = 10
local function road(d: number): number -- высота дороги, как у Path.frame, но без поворота
	local _, y = Track.curve(d + Path.fore, Path.flat)
	return y
end
local function floor(at: Vector3): number?
	local d = Path.START_Z - at.Z - Path.fore
	if d > Trace.edge then
		return nil
	end
	local h = if Path.flat then nil else Hills.at(d)
	if h and d > h.a and d < h.foot then
		if d > h.lip and d < h.land then
			return nil
		end
		local a = if d >= h.land then h.land else h.a
		local i, u = math.modf((d - a) / STEP)
		local low = road(a + i * STEP)
		return low + (road(a + (i + 1) * STEP) - low) * u
	end
	return road(d)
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
		table.insert(due, { rig = rig, leg = leg, wait = if deep then 0.14 else 0.1, best = 9, look = Vector3.zAxis })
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
			foot.best, foot.at, foot.look = up, ground, bone.LookVector
			if up > TOUCH * big and foot.wait > 0 then
				return false
			end
		end
	elseif foot.wait > 0 then
		return false
	end
	local p0 = foot.at
	if not p0 or foot.best > (if rig.anim.hunter then 0.22 * big else HIGH) then
		return true
	end
	if (if Path.fore == 0 and Path.lane == 0 then Path.off(Path.START_Z - p0.Z, p0.X) else math.abs(p0.X - Path.frame(Path.START_Z - p0.Z - Path.fore).Position.X)) > Balance.TRACK_HALF - 1 then
		return true -- бордюр и обочина
	end
	local ahead = p0 + V3(foot.look.X, 0, foot.look.Z).Unit
	local place = CFrame.lookAt(p0, onto(ahead) or ahead)
	local shape = kind(rig, foot.leg)
	local p = pools[if rig.anim.hunter then (if foot.leg.arm then "arm" else "guard") else "pet_" .. shape]
	if not p then
		return true
	end
	local zone = zoneAt(p0)
	if shape == "tent" then -- по дороге шлёпает не кончик, а весь изгиб щупальца
		s = { s[1], s[2], s[3], 0.09 * rig.height / rig.scale, 0.2 * rig.height / rig.scale }
	end
	local scale = sized(rig, s, named(zone, shape))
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
local function groove(p: Pool, k: number, a: Vector3, b: Vector3, bank: number, wide: Vector3?)
	local dir = b - a
	if dir.Magnitude > 0.05 then
		lay(p, k, CFrame.lookAt((a + b) / 2, b) * (if bank < 0 then TURN else CFrame.identity), (wide or Vector3.one) * V3(1, 1, dir.Magnitude / LONG))
	end
end
-- Сход на нет от точки a в сторону dir. Над обрывом дороги нет, там он короче или его нет вовсе. k: переложить уже лежащий.
local function tip(a: Vector3, dir: Vector3, k: number?, wide: Vector3?): number?
	local flat = V3(dir.X, 0, dir.Z)
	if flat.Magnitude < 0.01 then
		return k
	end
	for _, len in { TIP, TIP / 2 } do
		local b = onto(a + flat.Unit * len)
		if b and math.abs(b.Y - a.Y) < len then
			local p = pools[if wide then "brink" else "tip"]
			local n = k or take(p, "tip", zoneAt(a))
			lay(p, n, CFrame.lookAt((a + b) / 2, b), (wide or Vector3.one) * V3(1, 1, (b - a).Magnitude / TIP))
			return n
		end
	end
	return k
end
-- Сани уходят в сторону рывком, поэтому след полоза ломаный. Стыки последних кусков ложатся по дуге: каждый стоит в середине пути
-- на ARC вокруг себя. У самого полоза дуга вырождается в точку, стык отходит плавно, пока полоз удаляется.
local ARC = 4
local function bend(side: Side, at: Vector3): Vector3
	local way, old = side.way, side.old
	local n = #way
	way[n + 1] = at
	local ahead = 0
	for j = n, 2, -1 do
		ahead += (way[j + 1] - way[j]).Magnitude
		if ahead > ARC + LONG then
			break
		end
		local behind = 0
		for i = j, 2, -1 do
			behind += (way[i] - way[i - 1]).Magnitude
		end
		local h = math.min(ARC, ahead, behind)
		local sum = Vector3.zero
		for go = -1, 1, 2 do
			local left, i = h, j
			while left > 0.01 and way[i + go] do
				local len = (way[i + go] - way[i]).Magnitude
				if len > 0 then
					local cut = math.min(len, left)
					sum += (way[i]:Lerp(way[i + go], cut / len / 2) - way[j]) * cut
					left -= cut
				end
				i += go
			end
		end
		local spot = way[j] + V3(sum.X, 0, sum.Z) / math.max(0.01, 2 * h)
		local o, nextOne = old[j - 1], old[j]
		if (spot - o.b).Magnitude > 0.02 then
			o.b, o.moved = spot, true
			if nextOne then
				nextOne.a, nextOne.moved = spot, true
			end
		end
	end
	way[n + 1] = nil
	for _, o in old do
		if o.moved then
			o.moved = false
			if o.i >= o.p.tail and o.p.at[o.k] ~= AWAY then
				local t = o.p.t[o.k]
				groove(o.p, o.k, o.a, o.b, o.bank)
				o.p.t[o.k] = t
			end
		end
	end
	return if n > 1 then old[n - 1].b else side.from
end
-- Сани едут позже зверей: колея стирает отпечаток, на который легла.
local function wipe(a: Vector3, b: Vector3)
	local dir = b - a
	local len = dir.Magnitude
	if len < 0.01 then
		return
	end
	dir /= len
	for key, p in pools do
		if p.tail <= p.head and string.sub(key, 1, 4) == "pet_" then
			for i = p.tail, p.head do
				local k = (i - 1) % #p.parts + 1
				local at = p.at[k]
				if at ~= AWAY then
					local s = p.k[k] * source(p.id[k]).base
					local off = at.Position - a
					local go = off:Dot(dir)
					if go > -s.Z / 2 and go < len + s.Z / 2 and (off - dir * go).Magnitude < 0.6 + 0.4 * s.X then
						p.at[k] = AWAY
						put(p.parts[k], AWAY)
					end
				end
			end
		end
	end
end
-- Живой кусок под полозом: у каждой стороны свой, всегда сходится к полозу узким концом.
local function live(side: Side, a: Vector3, b: Vector3)
	local shape = form(side.w, 0, side.bank)
	for name, p in LIVE do
		if name == shape then
			local zone = zoneAt(b)
			dress(p, side.n, named(zone, name))
			groove(p, side.n, a, b, if side.w == 1 then side.bank else 1)
			glow(p, side.n, zone, 0, 0)
		elseif p.at[side.n] ~= AWAY then
			p.at[side.n] = AWAY
			put(p.parts[side.n], AWAY)
			glow(p, side.n, 0, 0, 0)
		end
	end
end
local function settle(side: Side, b: Vector3, w: number, bank: number)
	local shape = form(side.w, w, bank)
	local p = pools[shape]
	local a = bend(side, b)
	local k = take(p, shape, zoneAt(b))
	local turn = if side.w + w > 0 then bank else 1
	groove(p, k, a, b, turn)
	table.insert(side.old, { p = p, k = k, i = p.head, a = a, b = b, bank = turn, moved = false })
	table.insert(side.way, b)
	if #side.old > 6 then
		table.remove(side.old, 1)
		table.remove(side.way, 1)
	end
	side.from, side.w, side.bank, side.fresh = b, w, bank, false
end
-- Полоз оторвался: живой кусок остаётся лежать, впереди него сход на нет.
local function lift(side: Side)
	if side.on then
		local o = side.old[#side.old]
		if side.last and (side.last - side.from).Magnitude > 0.5 then
			settle(side, side.last, 0, side.bank)
			tip(side.from, side.from - side.old[#side.old].a)
		elseif o then
			tip(o.b, o.b - o.a)
		end
		for _, p in LIVE do
			p.at[side.n] = AWAY
			put(p.parts[side.n], AWAY)
			glow(p, side.n, 0, 0, 0)
		end
	end
	side.on, side.last, side.tip, side.wiped = false, nil, nil, nil
	table.clear(side.old)
	table.clear(side.way)
end
local quick = false -- кадров много: полозья по очереди, каждый через кадр
local function runner(side: Side, at: Vector3, slip: number)
	if side.last and (at - side.last :: Vector3).Magnitude > 40 then
		side.last = nil
		lift(side) -- сани переставили
	end
	local last = side.last
	side.last = at
	if not side.on or not last then
		side.on, side.from, side.w, side.bank, side.fresh = true, at, 0, 1, true
		table.insert(side.way, at)
		last = at
	end
	-- Раз в 4 стада и сразу на длину саней вперёд: под ними этого не видно.
	side.wiped = side.wiped or last
	if (at - side.wiped :: Vector3).Magnitude > 4 then
		wipe(side.wiped :: Vector3, at + (at - side.wiped :: Vector3).Unit * 5)
		side.wiped = at
	end
	local lead = if quick then (at - last :: Vector3) / 2 else Vector3.zero -- до следующего раза конец не выглянет из-под полоза
	-- Полоз прошёл кусок целиком: он остаётся лежать, следующий начинается с этого стыка. В заносе куски вдвое короче.
	local bank = if slip < 0 then -1 else 1
	local wide = math.abs(slip) > (if side.w == 1 then CALM else SLIP) and (side.w == 0 or bank == side.bank)
	local step = if wide or side.w == 1 or math.abs(slip) > 0.12 then long / 2 else long
	if side.fresh then
		side.tip = tip(side.from, side.from - at, side.tip) -- колея начинается не обрубком: сход смотрит назад
	end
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
	live(side, bend(side, at), at + lead)
end

-- Как след стареет. Сперва то, что видно с саней: первые полсекунды после шага (a от 0 до 1), потом пропадает совсем (u от 0 до 1).
-- Отдаёт ширину, высоту, длину, насколько ушёл вниз и наклон. Колея в длину не тянется: стыки разошлись бы.
local function ease(u: number): number
	return u * u * (3 - 2 * u)
end
local AGE: { { long: number, now: (a: number, t: number) -> (number, number, number), off: (u: number) -> (number, number, number, number), sink: number? } } = {
	{ long = 0, now = function() return 1, 1, 0 end, off = function(u) return 1, 1, 1.1 * u * u, 0 end }, -- снег: след тонет
	{ long = 0.5, now = function(a) return 1 + 0.08 * a, 1 - 0.4 * ease(a), 0 end, off = function(u) return 1 + 0.3 * u, 1 - 0.5 * u, 0.7 * u * u, 0.5 * u end }, -- мох приподнимается, хвою сметает вбок
	{ long = 0.45, now = function(a) -- осколки оседают внутрь толчками
		local j = math.floor(a * 3)
		local e = (j + ease(math.min(1, (a * 3 - j) * 2.2))) / 3
		return 1 - 0.14 * e, 1 - 0.4 * e, 0
	end, off = function(u) return 0.86 - 0.3 * u, 0.6 * (1 - u) + 0.02, 0.05 * u, 0 end },
	{ long = 0.55, now = function(a) return 1 + 0.16 * a, 1 - 0.4 * a, 0 end, off = function(u) return 1.16 + 0.14 * u, 0.6 * (1 - u) + 0.02, 0.04 * u, 0 end }, -- песок стекает в лунку
	{ long = 0.6, now = function(a) return 1 - 0.3 * ease(a), 1 + 0.15 * ease(a), 0 end, off = function(u) return 0.7 - 0.55 * u, 1.15 - 0.9 * u, 0.1 * u, 0 end }, -- глазурь смыкается
	{ long = 1.4, now = function(a) return 1, 1, 0.075 * ease(math.clamp((a - 0.65) / 0.35, 0, 1)) end, off = function(u) return 1, 1, 0.7 * u * u, 0.12 * u end, sink = 0.075 }, -- жар гаснет: дно уходит под корку, потом проседают плитки
	{ long = 0.55, now = function(a, t) return 1 - 0.1 * math.exp(-5 * t) * math.cos(24 * t), 1 + 0.55 * math.exp(-5 * t) * math.sin(24 * t) - 0.3 * a, 0 end, off = function(u) return 1 + 0.2 * u, 0.7 * (1 - u) + 0.03, 0.05 * u, 0 end }, -- слизь пружинит и растекается
	{ long = 0.6, now = function(a) return 1 + 0.3 * a, 1 - 0.3 * a, 0 end, off = function(u) return 1.3 + 0.7 * u, 0.7 * (1 - u) + 0.02, 0.05 * u, 0 end }, -- круги расходятся
}
local function older(p: Pool, k: number, age: number, flat: boolean, from: Vector3, look: Vector3)
	local zone = p.zone[k]
	local way = AGE[zone]
	local u = (age - (p.life or LIFE)) / MELT
	if p.glow and (zone == 6 or p.heat[k]) then
		glow(p, k, zone, age, 0.075 * ease(math.clamp((age - 1.1) / 0.4, 0, 1)))
	end
	if u <= 0 and (age > way.long + 0.12 or way.long == 0) or p.at[k] == AWAY or (p.at[k].Position - from):Dot(look) <= 0 then
		return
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
	put(p.parts[k], p.at[k] * CFrame.new(0, -down * (if zone == 1 or u > 0 and roll ~= 0 then s.base.Y * scale.Y else 1) - (if u > 0 then way.sink or 0 else 0), 0) * CFrame.Angles(0, 0, roll) * CFrame.new(s.mid * scale))
end
-- Стареют двое концов очереди: самые старые уходят, самые свежие меняются. Середина лежит как есть и времени не тратит.
local function melt(p: Pool, flat: boolean, fresh: number, from: Vector3, look: Vector3)
	local count, life = #p.parts, p.life or LIFE
	while p.tail <= p.head do
		local k = (p.tail - 1) % count + 1
		local age = clock - p.t[k]
		if p.at[k] ~= AWAY and (age < life or age < life + MELT and (p.at[k].Position - from):Dot(look) > 0) then
			break
		end
		put(p.parts[k], AWAY)
		glow(p, k, 0, 0, 0)
		p.tail += 1
	end
	local i = p.tail
	while i <= p.head do
		local k = (i - 1) % count + 1
		local age = clock - p.t[k]
		if age <= life then
			break
		end
		older(p, k, age, flat, from, look)
		i += 1
	end
	for n = p.head, i, -1 do
		local k = (n - 1) % count + 1
		local age = clock - p.t[k]
		if age > fresh then
			break
		end
		older(p, k, age, flat, from, look)
	end
end

local FLAT = { rut = true, skid = true, grow = true, taper = true, tip = true, body = true, brink = true }
local function age()
	-- Сколько свежий след ещё меняется: у границы рядом лежат следы двух миров.
	local fresh = 0
	for z, at in laid do
		if clock - at < LIFE then
			fresh = math.max(fresh, AGE[z].long)
		end
	end
	local eye = (Workspace.CurrentCamera :: Camera).CFrame
	local from, look = eye.Position, eye.LookVector
	for key, p in pools do
		if p.tail <= p.head and LIVE[string.sub(key, 6)] ~= p then -- пустые не трогаем
			melt(p, FLAT[key] == true, fresh + 0.2, from, look)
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
		Soil.paint(powder, zone, 1.2)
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
		powder = Make.emitter(dust :: BasePart, { color = Color3.new(1, 1, 1), size = 1.6, life = 0.5, speed = 6, spread = 60, smoke = true, gravity = 14 })
	end
	Trace.on = true
	preload(zone)
	enter(zone)
	long = LONG * math.clamp(v * PACE / LONG, 1, 2.8)
	local rows = math.ceil((LIFE + MELT) / math.max(PACE, LONG / math.max(v, 53))) * 2 + 4
	local w = `tr{zone}_`
	pool("rut", w .. "rut", rows, true)
	pool("skid", w .. "skid", if small then 10 else 30, true)
	pool("tip", w .. "tip", if small then 6 else 12)
	for _, name in { "grow", "taper" } do
		pool(name, w .. name, if small then 4 else 8, true)
	end
	for _, name in { "rut", "grow", "taper" } do
		local p = pool("live_" .. name, w .. name, 2, true)
		LIVE[name] = p
		p.at = { AWAY, AWAY }
	end
	pool("dent", w .. "dent", 2)
	pool("body", w .. "rut", 8, true).life = 3
	pool("brink", w .. "tip", 1).life = 3
	pool("bowl", w .. "pad", 1).life = 3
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
		sides[i] = { x = (i * 2 - 3) * at[1], n = i, on = false, from = Vector3.zero, w = 0, bank = 1, fresh = true, old = {}, way = {} }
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
	local tilt = frame.RightVector.Y
	quick = dt < 1 / 45
	for i, side in sides do
		local at = frame * V3(side.x, 0, rear)
		local ground = onto(at)
		local up = if ground then at.Y - ground.Y else 9
		local gap = if tilt * side.x < -0.12 then HEEL else GAP
		if ground and up < (if jump then NEAR else 2) then
			air = false
		end
		if not ground or up > (if jump then NEAR else gap) then
			-- Гребень: полоз приподнят, но не взлетел. Колея рвётся, в разрыве снежная пыль.
			if side.on and ground and not jump then
				local d, e = dust :: BasePart, powder :: ParticleEmitter
				d.CFrame = CFrame.new(ground + V3(0, 0.4, 0))
				e:Emit(5)
			end
			lift(side)
			continue
		end
		if quick and side.on and (turn + i) % 2 == 0 and math.abs(frame.RightVector:Dot(at - side.last :: Vector3)) < 0.1 then
			continue
		end
		local slip = 0
		-- Колея лежит на дороге, но за приподнятым полозом тянется: у края есть юбка вниз (лепка), щели не видно.
		local on = ground + V3(0, math.clamp(up - 0.06, 0, gap - 0.08), 0)
		if side.last then
			local go = frame:VectorToObjectSpace(on - side.last :: Vector3)
			slip = if go.Magnitude > 0.1 then math.atan2(go.X, -go.Z) else 0
		end
		runner(side, on, slip)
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
	-- При шестидесяти кадрах отпечатки и старение по очереди, каждый через кадр.
	if not quick or turn % 2 == 0 then
		for i = #due, 1, -1 do
			local foot = due[i]
			if print(foot) then
				due[i] = due[#due]
				due[#due] = nil
			else
				foot.wait -= if quick then 2 * dt else dt
			end
		end
	end
	if not quick or turn % 2 == 1 then
		age()
	end
end
-- Борозда от тела (Bail): та же колея, только шире. Растёт за телом кусками.
local WIDE = V3(2.1, 1.7, 1)
local plow: { k: number, from: Vector3, lip: number? }? = nil
function Trace.plow(at: Vector3, first: boolean)
	local b = onto(at)
	if not Trace.on or not b then
		return
	end
	local p = pools.body
	local now = plow
	if first or not now then
		plow = { k = take(p, "rut", zoneAt(b)), from = b }
		return
	end
	if not now.lip and (b - now.from).Magnitude > 0.5 then
		now.lip = tip(now.from, now.from - b, nil, WIDE)
	end
	groove(p, now.k, now.from, b, 1, WIDE)
	if (b - now.from).Magnitude > long then
		plow = { k = take(p, "rut", zoneAt(b)), from = b, lip = now.lip }
	end
end
-- Где тело остановилось: круглая яма с краем. k: насколько выросла.
function Trace.bowl(at: Vector3, look: Vector3, k: number)
	local b = onto(at)
	if Trace.on and b then
		local p = pools.bowl
		if p.head == 0 then
			take(p, "pad", zoneAt(b))
		end
		lay(p, 1, CFrame.lookAt(b, onto(b + look) or b + look), V3(3, 1.8, 3) * k)
	end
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
	Trace.on, Trace.edge = false, math.huge
	table.clear(due)
	table.clear(recent)
	table.clear(laid)
	plow = nil
	for _, p in pools do
		for _, part in p.parts do
			part.CFrame = AWAY
		end
		for k in p.heat do
			(p.glow :: { Part })[k].CFrame = AWAY
		end
		table.clear(p.heat)
		p.head, p.tail = 0, 1
		table.clear(p.at)
	end
end

return Trace
