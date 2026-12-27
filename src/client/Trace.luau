--!strict
-- Следы на дороге: две колеи от полозьев, отпечатки лап упряжки и хранителя, вмятины на посадке. Лепка kit_trace_<мир>, краски мира.
-- Все детали заведены до старта и живут между заездами: по ходу только переставляются, старые идут в дело снова.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")
local Workspace = game:GetService("Workspace")
local Hills = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Hills"))
local Balance = require(ReplicatedStorage.Shared.Balance)
local Rig = require(script.Parent.Rig)
local Path = require(script.Parent.Path)
local Beast = require(script.Parent.Beast)
local Models = ReplicatedStorage:WaitForChild("Models")

local V3 = Vector3.new
local AWAY = CFrame.new(0, -4000, 0)
local small = UserInputService.TouchEnabled and not UserInputService.KeyboardEnabled
local LONG = 4 -- длина куска колеи в лепке
local PACE = 0.075 -- сколько секунд пути в одном куске: на быстрых санях куски длиннее, а не чаще
local LIFE = if small then 1.1 else 2.6 -- сколько живёт след
local MELT = 0.6 -- за сколько его заметает
local SLIP = 0.3 -- с какого угла между полозом и ходом саней снег сгребает валом
local NEAR = 0.45 -- выше над дорогой след не печатается
local TOUCH = 0.13 -- подошва легла: ждать этого можно пару кадров

-- Где полозья касаются дороги: сколько вбок от середины саней и задний край. Измерено по сеткам, studs.
local RUN: { [string]: { number } } = {
	sled_start = { 1.83, 4.04 }, sled_husky = { 2.2, 4.07 }, sled_moss = { 2.18, 3.71 }, sled_crystal = { 2.2, 3.73 }, sled_sun = { 2.12, 4.27 }, sled_candy = { 2.4, 4 },
	sled_lava = { 2.28, 3.86 }, sled_shroom = { 2.24, 4.06 }, sled_comet = { 2.08, 4.02 }, sled_yeti = { 2.02, 4.67 }, sled_aurora = { 1.96, 3.69 }, sled_drakkar = { 1.84, 3.75 },
}
-- Кто чем ступает, остальные лапой.
local FOOT: { [string]: string } = {
	snow_markhor = "hoof", spirit_stag = "hoof", lava_babirusa = "hoof", celestial_qilin = "hoof",
	dune_secretary = "claw", moss_shoebill = "claw", magma_therizino = "claw", inferno_dragon = "claw", nebula_quetzal = "claw", phoenix = "claw", sand_moloch = "claw", crystal_dimetrodon = "claw",
	yeti_king = "yeti",
}
-- Дно отпечатка в лепке: по нему он тянется под ступню.
local FLOOR = { paw = V3(1.24, 0, 1.45), hoof = V3(1.2, 0, 1.6), claw = V3(1.5, 0, 1.75), yeti = V3(1, 0, 1.75), fist = V3(1.4, 0, 0.8) }

type Pool = { parts: { BasePart }, base: Vector3, mid: Vector3, at: { CFrame }, t: { number }, head: number, tail: number }
type Side = { x: number, seg: { pool: Pool, i: number }?, from: Vector3, back: Vector3, last: Vector3?, fresh: boolean }
type Foot = { rig: any, leg: any, deep: boolean, wait: number }

local Trace = { on = false } -- on: в этом мире следы печатаются
local ready = false
local pools: { [string]: Pool } = {}
local folder: Folder? = nil
local clock = 0
local long = LONG
local sides: { Side } = {}
local due: { Foot } = {} -- кто коснулся дороги в этом кадре: место снимается, когда поза уже посчитана
local soles: { [string]: { mid: Vector3, x: number, z: number } } = {}
local high = 0 -- сколько сани в воздухе

local function put(part: BasePart, at: CFrame)
	local i = #Rig.moveParts + 1
	Rig.moveParts[i], Rig.moveFrames[i] = part, at
end

-- Запас одинаковых деталей. scale: растянуть против лепки.
local function pool(key: string, id: string, count: number, scale: Vector3): Pool
	local p = pools[key]
	if not p then
		local source = (Models:FindFirstChild(id) :: any):FindFirstChildWhichIsA("BasePart") :: BasePart
		p = { parts = {}, base = source.Size, mid = source.Position, at = {}, t = {}, head = 0, tail = 1 }
		pools[key] = p
		Rig.warm(id)
	end
	if #p.parts < count then
		local model = Rig.static(id, nil, AWAY, nil, folder)
		local one = model:FindFirstChildWhichIsA("BasePart") :: BasePart
		one.CastShadow = false
		for i = #p.parts + 1, count do
			local part = if i == count then one else one:Clone()
			part.CFrame, part.Parent = AWAY, model
			p.parts[i] = part
		end
	end
	local size = p.base * scale
	for _, part in p.parts do
		if (part.Size - size).Magnitude > 0.01 then
			part.Size = size
		end
	end
	return p
end
-- Берёт деталь: самая старая уходит из своего следа.
local function take(p: Pool): number
	p.head += 1
	if p.head - p.tail >= #p.parts then
		p.tail += 1
	end
	local k = (p.head - 1) % #p.parts + 1
	p.at[k], p.t[k] = AWAY, clock
	return p.head
end
local function lay(p: Pool, i: number, at: CFrame)
	local k = (i - 1) % #p.parts + 1
	p.at[k], p.t[k] = at, clock
	put(p.parts[k], at)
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

-- Ступня: середина и размах подошвы в своей кости. Точки измерены по сетке зверя (Ground).
local function sole(rig: any, leg: any): (any, CFrame)
	local bone = if leg.bones[3] ~= "" then leg.bones[3] else leg.bones[2]
	local key = `{rig.id}{bone}{math.floor(rig.scale * 100)}`
	local s = soles[key]
	if not s then
		local points = rig.ground and rig.ground.low[bone]
		local low = -0.4
		local lo = V3(-0.5, 0, -0.8)
		local hi = V3(0.5, 0, 0.8)
		if points then
			low = 1e9
			lo = V3(1e9, 0, 1e9)
			hi = V3(-1e9, 0, -1e9)
			for _, p in points do
				low = math.min(low, p[2])
			end
			for _, p in points do
				if p[2] < low + 0.35 then
					local v = V3(p[1], 0, p[3])
					lo = lo:Min(v)
					hi = hi:Max(v)
				end
			end
		end
		local size = (hi - lo) * rig.scale
		s = { mid = ((lo + hi) / 2 + V3(0, low, 0)) * rig.scale, x = math.max(0.5, size.X), z = math.max(0.5, size.Z) }
		soles[key] = s
	end
	return s, rig:node(bone)
end
local function kind(rig: any, leg: any): string
	return if leg.arm then "fist" else FOOT[rig.id] or "paw"
end
-- Отпечаток чуть больше ступни. Мелочь у всех одного роста, у хранителя вал выше.
local function sized(rig: any, leg: any): (string, string, Vector3)
	local s = sole(rig, leg)
	local name = kind(rig, leg)
	local f = (FLOOR :: any)[name] :: Vector3
	local k = math.clamp((if rig.anim.hunter then 1.3 else 0.95) * math.max(s.x / f.X, s.z / f.Z), 0.7, 9)
	return name, `{name}{math.floor(k * 10 + 0.5)}`, V3(k, math.max(1, k * 0.55), k)
end

local function legs(rig: any): { any }
	return (rig.anim.b or Beast.ready(rig)).legs
end

-- Нога встала на дорогу. deep: упал с высоты, печатаются все ноги сразу.
function Trace.step(rig: any, leg: any, deep: boolean?)
	if Trace.on and leg then
		table.insert(due, { rig = rig, leg = leg, deep = deep == true, wait = if deep then 0.12 else 0.06 })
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

local function print(foot: Foot): boolean
	local s, bone = sole(foot.rig, foot.leg)
	local at = bone * s.mid
	local ground = onto(at)
	if not ground or at.Y - ground.Y > (if foot.wait > 0 then TOUCH else NEAR) * math.max(1, foot.rig.height / 10) then
		return false
	elseif math.abs(ground.X - Path.frame(Path.START_Z - ground.Z - Path.fore).Position.X) > Balance.TRACK_HALF - 1 then
		return true -- бордюр и обочина
	end
	local _, key, scale = sized(foot.rig, foot.leg)
	local p = pools[key]
	if p then
		local look = bone.LookVector
		local ahead = ground + V3(look.X, 0, look.Z).Unit
		lay(p, take(p), CFrame.lookAt(ground, onto(ahead) or ahead) * CFrame.new(p.mid * scale))
	end
	return true
end

-- Кусок колеи: переднее кольцо под полозом, заднее на прошлом стыке.
local function groove(p: Pool, i: number, a: Vector3, b: Vector3, bend: number)
	local dir = b - a
	if dir.Magnitude < 0.05 then
		return
	end
	local turn = if bend < 0 then CFrame.Angles(0, math.pi, 0) else CFrame.identity -- вал лежит слева, вправо кусок разворачивается
	lay(p, i, CFrame.lookAt(b - dir.Unit * long / 2, b) * turn * CFrame.new(p.mid.X, p.mid.Y, 0))
end
local function runner(side: Side, at: Vector3, slip: number, look: Vector3)
	local last: any = side.last
	side.last = at
	if last and (at - last).Magnitude > 40 then
		side.seg, last = nil, nil -- сани переставили
	end
	if not side.seg or not last then
		local p = pools.rut
		side.seg, side.from, side.back, side.fresh = { pool = p, i = take(p) }, at, at, true
		groove(p, p.head, at - look * long - V3(0, 0.5, 0), at, 0)
		return
	end
	local seg = side.seg :: any
	-- Полоз прошёл кусок целиком: он остаётся лежать, следующий начинается с этого стыка.
	for _ = 1, 8 do
		local far = at - side.from
		if far.Magnitude < long then
			break
		end
		local path, rel = at - last, last - side.from
		local a, b, c = path:Dot(path), rel:Dot(path), rel:Dot(rel) - long * long
		local u = if a > 1e-6 then math.clamp((-b + math.sqrt(math.max(0, b * b - a * c))) / a, 0, 1) else 1
		local knot = last + path * u
		groove(seg.pool, seg.i, side.from, knot, slip)
		side.back, side.from, side.fresh = side.from, knot, false
		local p = if math.abs(slip) > SLIP then pools.skid else pools.rut
		seg = { pool = p, i = take(p) }
		side.seg = seg
	end
	-- Живой кусок целиком лежит на пройденном пути: хвост заходит на прошлый кусок. Первый после прыжка хвостом уходит в снег.
	local far = (at - side.from).Magnitude
	local rest = math.max(0, long - far)
	local tail = if side.fresh then side.from - (at - side.from) * (rest / math.max(far, 0.3)) - V3(0, 0.5 * rest / long, 0) else side.from + (side.back - side.from).Unit * rest
	if far > 0.05 then
		groove(seg.pool, seg.i, tail, at, slip)
	end
end

-- Старое заметает снегом: тонет в дороге, если камера на него смотрит, иначе убирается сразу.
local function melt(p: Pool)
	local eye = (Workspace.CurrentCamera :: Camera).CFrame
	while p.tail <= p.head do
		local k = (p.tail - 1) % #p.parts + 1
		local age = clock - (p.t[k] or 0)
		if age < LIFE or age < LIFE + MELT and (p.at[k].Position - eye.Position):Dot(eye.LookVector) > 0 then
			break
		end
		put(p.parts[k], AWAY)
		p.tail += 1
	end
	for i = p.tail, p.head do
		local k = (i - 1) % #p.parts + 1
		local u = (clock - p.t[k] - LIFE) / MELT
		if u <= 0 then
			break
		end
		put(p.parts[k], p.at[k] * CFrame.new(0, -1.1 * p.parts[k].Size.Y * u * u, 0))
	end
end

-- Перед стартом: весь запас под этих зверей и этот ход.
function Trace.begin(party: any, guard: any, zone: number, v: number)
	Trace.clear()
	ready = zone == 1 -- остальные миры ждут своей лепки
	Trace.on = ready
	if not ready then
		return
	end
	if not folder then
		local box = Instance.new("Folder")
		box.Name, box.Parent = "Trace", Rig.root
		folder = box
	end
	long = LONG * math.clamp(v * PACE / LONG, 1, 2.8)
	local stretch = V3(1, 1, long / LONG)
	local rows = math.ceil((LIFE + MELT) / math.max(PACE, LONG / math.max(v, 53))) * 2 + 4
	pool("rut", "ts_rut", rows, stretch)
	pool("skid", "ts_skid", if small then 10 else 24, stretch)
	pool("dent", "ts_dent", 2, Vector3.one)
	-- Сколько следов оставит каждый зверь, пока первый не заметёт.
	local want: { [string]: { id: string, n: number, k: Vector3 } } = {}
	local function add(rig: any, each: number)
		for _, leg in legs(rig) do
			if leg.down then
				local name, key, k = sized(rig, leg)
				want[key] = want[key] or { id = "ts_" .. name, n = 0, k = k }
				want[key].n += each
			end
		end
	end
	for _, p in party.pets do
		add(p.rig, if small then 4 else 9)
	end
	if guard then
		add(guard, if small then 3 else 5)
	end
	for key, w in want do
		pool(key, w.id, math.min(w.n, if small then 24 else 48), w.k)
	end
	local at = RUN[party.sled.id] or RUN.sled_start
	sides = {}
	for x = -1, 1, 2 do
		sides[#sides + 1] = { x = x * at[1], from = Vector3.zero, back = Vector3.zero, fresh = true }
	end
	high = 0
end

-- Каждый кадр, когда сани и звери уже стоят на своих местах.
-- jump: сани оторвались от дороги. На гребне склона задок полозьев тоже приподнят, но колея там не рвётся.
function Trace.update(dt: number, party: any, zone: number, jump: boolean)
	if not ready then
		return
	end
	Trace.on = zone == 1
	clock += dt
	local frame: CFrame = party.frame
	local rear = (RUN[party.sled.id] or RUN.sled_start)[2]
	local air = true
	for _, side in sides do
		local at = frame * V3(side.x, 0, rear)
		local ground = onto(at)
		if Trace.on and ground and (not jump or at.Y - ground.Y < NEAR) then
			air = false
		end
	end
	if air then
		high += dt
	elseif high > 0.2 and high < 5 then
		local at = frame * V3(0, 0, 0.8)
		local ground, nose = onto(at), onto(frame * V3(0, 0, -3))
		if ground and nose then
			local p = pools.dent
			lay(p, take(p), CFrame.lookAt(ground, nose) * CFrame.new(p.mid))
		end
	end
	for _, side in sides do
		if air then
			side.seg, side.last = nil, nil
			continue
		end
		local ground = onto(frame * V3(side.x, 0, rear))
		if ground then
			local slip = 0
			if side.last then
				local go = frame:VectorToObjectSpace(ground - side.last)
				slip = if go.Magnitude > 0.1 then math.atan2(go.X, -go.Z) else 0
			end
			runner(side, ground, slip, frame.LookVector)
		end
	end
	if not air then
		high = 0
	end
	for i = #due, 1, -1 do
		local foot = due[i]
		if print(foot) or foot.wait <= 0 then
			due[i] = due[#due]
			due[#due] = nil
		else
			foot.wait -= dt
		end
	end
	for _, p in pools do
		melt(p)
	end
end

function Trace.clear()
	Trace.on, ready = false, false
	table.clear(due)
	for _, p in pools do
		for i = p.tail, p.head do
			p.parts[(i - 1) % #p.parts + 1].CFrame = AWAY
		end
		p.head, p.tail = 0, 1
		table.clear(p.at)
		table.clear(p.t)
	end
end

return Trace
