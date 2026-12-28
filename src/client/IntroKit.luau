--!strict
-- Начало игры: общие инструменты сцен (Intro*). Позы здесь чистые функции времени: ни пружин, ни памяти между кадрами.
-- Поэтому сцену можно остановить на любом мгновении и пустить назад, а частота экрана ничего не меняет.
local Env = require(script.Parent.Env)
local Rig = require(script.Parent.Rig)
local Make = require(script.Parent.Make)
local Double = require(script.Parent.Double)
local Film = require(script.Parent.PairFilm)
local Dive = require(script.Parent.DiveKit)

local Kit = {}
local V3, CF, A = Vector3.new, CFrame.new, CFrame.Angles
local sin, cos, pi, clamp, sqrt, max = math.sin, math.cos, math.pi, math.clamp, math.sqrt, math.max

function Kit.ease(u: number): number
	u = clamp(u, 0, 1)
	return u * u * (3 - 2 * u)
end

---------------------------------------------------------------------------
-- Ключи: каждая часть позы это своя дорожка, без остановки в ключах
---------------------------------------------------------------------------
-- Поза это словарь: число, Vector3, CFrame или список чисел. Ключ: { секунда, поза }. Чего в позе нет, то дорожка пропускает.
export type Pose = { [string]: any }
export type Key = { any }
local function turn(look: Vector3, up: Vector3): CFrame
	local z = -look.Unit
	local x = up:Cross(z).Unit
	return CFrame.fromMatrix(Vector3.zero, x, z:Cross(x), z)
end
-- Дорожка готовится один раз: числа ключей и скорости в них. Наклон гаснет там, где число поворачивает: поза не перелетает через ключ.
type Track = { kind: string, at: { number }, rows: { { number } }, tilt: { { number } } }
local function numbers(v: any): { number }
	local kind = typeof(v)
	if kind == "CFrame" then
		local p, l, u = v.Position, v.LookVector, v.UpVector
		return { p.X, p.Y, p.Z, l.X, l.Y, l.Z, u.X, u.Y, u.Z }
	elseif kind == "Vector3" then
		return { v.X, v.Y, v.Z }
	end
	return if kind == "table" then v else { v }
end
local function split(list: { Key }): { [string]: Track }
	local out: { [string]: Track } = {}
	for _, key in list do
		for name, value in key[2] :: Pose do
			local track = out[name] or { kind = typeof(value), at = {}, rows = {}, tilt = {} }
			out[name] = track
			table.insert(track.at, key[1])
			table.insert(track.rows, numbers(value))
		end
	end
	for _, track in out do
		local at, rows = track.at, track.rows
		for i, row in rows do
			local tilt = table.create(#row, 0)
			if i > 1 and i < #rows then
				for j, v in row do
					local before, after = (v - rows[i - 1][j]) / (at[i] - at[i - 1]), (rows[i + 1][j] - v) / (at[i + 1] - at[i])
					if before * after > 0 then
						local mean = (rows[i + 1][j] - rows[i - 1][j]) / (at[i + 1] - at[i - 1])
						tilt[j] = math.sign(mean) * math.min(math.abs(mean), 3 * math.abs(before), 3 * math.abs(after))
					end
				end
			end
			track.tilt[i] = tilt
		end
	end
	return out
end
local cache: { [any]: any } = setmetatable({}, { __mode = "k" }) :: any
local function value(track: Track, t: number): any
	local at, n = track.at, #track.at
	local i = 1
	while i < n - 1 and t >= at[i + 1] do
		i += 1
	end
	local j = math.min(i + 1, n)
	local h = max(at[j] - at[i], 1e-6)
	local u = clamp((t - at[i]) / h, 0, 1)
	local u2, u3 = u * u, u * u * u
	local a, b, c, d = 2 * u3 - 3 * u2 + 1, 3 * u2 - 2 * u3, (u3 - 2 * u2 + u) * h, (u3 - u2) * h
	local x, y, vx, vy = track.rows[i], track.rows[j], track.tilt[i], track.tilt[j]
	local function get(k: number): number
		return x[k] * a + y[k] * b + vx[k] * c + vy[k] * d
	end
	if track.kind == "CFrame" then
		return CF(get(1), get(2), get(3)) * turn(V3(get(4), get(5), get(6)), V3(get(7), get(8), get(9)))
	elseif track.kind == "Vector3" then
		return V3(get(1), get(2), get(3))
	elseif track.kind == "table" then
		local out = table.create(#x)
		for k = 1, #x do
			out[k] = get(k)
		end
		return out
	end
	return get(1)
end
-- lag: на сколько секунд часть отстаёт от остальных (корпус, грудь, плечо, кисть, пальцы).
function Kit.pose(list: { Key }, t: number, lag: { [string]: number }?): Pose
	local tracks = cache[list]
	if not tracks then
		tracks = split(list)
		cache[list] = tracks
	end
	local out: Pose = {}
	for name, track in tracks do
		out[name] = value(track, t - (lag and lag[name] or 0))
	end
	return out
end
-- Поза поверх позы.
function Kit.with(a: Pose, b: Pose): Pose
	local out = table.clone(a)
	for name, value in b do
		out[name] = value
	end
	return out
end

-- Между двумя позами: чего нет в одной, берётся из другой.
function Kit.blend(a: Pose, b: Pose, u: number): Pose
	if u <= 0 then
		return a
	elseif u >= 1 then
		return b
	end
	local out = table.clone(a)
	for name, y in b do
		local x = a[name]
		if x == nil then
			out[name] = y
		elseif typeof(y) == "CFrame" then
			out[name] = x:Lerp(y, u)
		elseif typeof(y) == "table" then
			local list = {}
			for i, v in y do
				list[i] = x[i] + (v - x[i]) * u
			end
			out[name] = list
		else
			out[name] = x + (y - x) * u
		end
	end
	return out
end
-- Часы сцены: { секунда на экране, секунда истории, скорость истории }. Скорость задана в каждом ключе, поэтому на стыках она не рвётся.
function Kit.clock(keys: { { number } }, t: number): number
	local n = #keys
	if t <= keys[1][1] then
		return keys[1][2]
	elseif t >= keys[n][1] then
		return keys[n][2]
	end
	local i = 1
	while t >= keys[i + 1][1] do
		i += 1
	end
	local a, b = keys[i], keys[i + 1]
	local h = b[1] - a[1]
	local u = (t - a[1]) / h
	local u2, u3 = u * u, u * u * u
	return a[2] * (2 * u3 - 3 * u2 + 1) + a[3] * (u3 - 2 * u2 + u) * h + b[2] * (3 * u2 - 2 * u3) + b[3] * (u3 - u2) * h
end
Kit.track = Film.track

---------------------------------------------------------------------------
-- Йети
---------------------------------------------------------------------------
-- p: где таз (от точки на земле, где он стоял бы спокойно), r: как повёрнуто тело, chest, neck, head: углы; jaw: пасть, 1 до груди.
-- HL, HR, FL, FR: кисти и стопы в осях места. eL, eR: куда смотрит локоть. gL, gR: пальцы от мизинца внутрь и большой, 0 кулак, 1 раскрыты.
-- lid: веки { левое, правое }, 1 закрыто. brow: брови, больше нуля хмурится. beard, cape, tail: довески. Все длины в мерках лепки, рост 23,7.
local SIDES: { [string]: number } = { L = -1, R = 1 }
local FAN: { [string]: number } = { A = -0.18, B = -0.05, C = 0.07, D = 0.22 }
local function frame(y: Vector3, x: Vector3): CFrame
	x = (x - y * x:Dot(y)).Unit
	return CFrame.fromMatrix(Vector3.zero, x, y, x:Cross(y))
end
local function rot(v: Vector3): CFrame
	return CFrame.fromEulerAnglesYXZ(v.X, v.Y, v.Z)
end
Kit.WRIST = V3(0, -1.1, -1.5) -- от запястья до середины раскрытой ладони
-- Кисть: ладонь серединой в at, глядит в palm, пальцы в way.
function Kit.palm(at: Vector3, palm: Vector3, way: Vector3): CFrame
	local y = -palm.Unit
	local z = -(way - y * way:Dot(y)).Unit
	local r = CFrame.fromMatrix(Vector3.zero, y:Cross(z), y, z)
	return r + (at - r * Kit.WRIST)
end
function Kit.yeti(rig: Rig.Rig, stand: CFrame, p: Pose)
	local nodes, index, K = rig.nodes :: any, rig.index, rig.scale
	local function set(name: string, r: CFrame)
		local i = index[name]
		if i then
			nodes[i].rot = r
		end
	end
	local function home(name: string): Vector3
		return nodes[index[name]].home / K
	end
	local zero = Vector3.zero
	local body = rot(p.r or zero)
	-- Таз стоит в home(Body) + p: корень зверя сдвигается под него.
	local pelvis = home("Body")
	local root = stand * CF(((p.p or zero) + pelvis - body * pelvis) * K) * body
	for _, node in nodes :: { any } do
		node.rot = CFrame.identity
	end
	set("Chest", rot(p.chest or zero))
	set("Neck", rot(p.neck or zero))
	set("Head", rot(p.head or zero))
	set("Jaw", A(-(p.jaw or 0.12), 0, 0))
	set("Beard", rot(p.beard or zero))
	for side, s in SIDES do
		local cape: Vector3 = p.cape or zero
		set("Cape" .. side, rot(V3(cape.X, cape.Y * s, cape.Z * s)))
		local lid, brow = p.lid or { 0, 0 }, p.brow or { 0, 0 }
		local i = if s < 0 then 1 else 2
		set("Lid" .. side, A(-1.66 * lid[i], 0, 0))
		set("Brow" .. side, A(-0.25 * brow[i], 0, -0.45 * brow[i] * s))
	end
	-- Руки и ноги: место кисти и стопы дано, локоть и колено находятся.
	local trunk = root * CF(pelvis * K)
	local chest = trunk * CF((home("Chest") - pelvis) * K) * rot(p.chest or zero)
	for side, s in SIDES do
		for _, limb in { "Arm", "Leg" } do
			local want: CFrame? = p[(if limb == "Arm" then "H" else "F") .. side]
			if want then
				local a, b, c = home(limb .. side .. "1"), home(limb .. side .. "2"), home(limb .. side .. "3")
				local base = if limb == "Arm" then chest * CF((a - home("Chest")) * K) else trunk * CF((a - pelvis) * K)
				local goal = base:Inverse() * (stand * CF(want.Position * K) * want.Rotation)
				local v1, v2 = (b - a) * K, (c - b) * K
				local l1, l2 = v1.Magnitude, v2.Magnitude
				-- У самого вытяжения конечность садится мягко, иначе колено щёлкает.
				local far, full = math.max(goal.Position.Magnitude, math.abs(l1 - l2) + 0.3), (l1 + l2) * 0.997
				if far > full * 0.95 then
					far = full * (1 - 0.05 * math.exp(-(far / full - 0.95) / 0.05))
				end
				local dir = goal.Position.Unit
				local rest = (c - a).Unit
				local bend = (b - a) - rest * (b - a):Dot(rest)
				local pole: Vector3 = p[(if limb == "Arm" then "e" else "k") .. side] or (if limb == "Arm" then V3(s, 0.25, 0.6) else V3(s * 0.35, 0.1, -1))
				pole = base.Rotation:Inverse() * (stand.Rotation * pole)
				pole = (pole - dir * pole:Dot(dir)).Unit
				local x = clamp((l1 * l1 + far * far - l2 * l2) / (2 * l1 * far), -1, 1)
				local knee = dir * (l1 * x) + pole * (l1 * sqrt(1 - x * x))
				local n0, n = rest:Cross(bend), dir:Cross(pole)
				local r1 = frame(knee.Unit, n) * frame(v1.Unit, n0):Inverse()
				local r2 = frame((dir * far - knee).Unit, n) * frame(v2.Unit, n0):Inverse()
				set(limb .. side .. "1", r1:Orthonormalize())
				set(limb .. side .. "2", (r1:Inverse() * r2):Orthonormalize())
				set(limb .. side .. "3", (r2:Inverse() * goal.Rotation):Orthonormalize())
			end
		end
		local g = p["g" .. side]
		if g then
			for i, name in { "A", "B", "C", "D" } do
				set("Fingers" .. name .. side, A(0, -FAN[name] * s * clamp(g[i], 0, 1.2), 0) * A(1.1 * g[i], 0, 0))
				set("Fingers" .. name .. side .. "2", A(0.87 * math.min(g[i], 1.1), 0, 0)) -- больше 1.1: палец отогнут назад, торчит
			end
			set("FingersT" .. side, A(0, 0, 1.05 * s * g[5]))
			set("FingersT" .. side .. "2", A(0, 0, 0.35 * s * g[5]))
		end
	end
	rig:place(root)
end
-- Точка на кости йети, в мерках лепки.
function Kit.on(rig: Rig.Rig, bone: string, at: Vector3): CFrame
	return rig:node(bone) * CF(at * rig.scale)
end
function Kit.mid(rig: Rig.Rig, side: string): CFrame -- середина ладони
	return rig:node("Arm" .. side .. "3") * CF(Kit.WRIST * rig.scale)
end

---------------------------------------------------------------------------
-- Игрок
---------------------------------------------------------------------------
-- pose: шестнадцать чисел PairFilm.flat. holds: LH, RH, LF, RF точки, которые держат кисти и стопы: Vector3 или { at, up }.
Kit.dt = 1 / 60
local TURN = 19 -- быстрее сустав не крутится, радиан в секунду
local last: any = nil
function Kit.hero(d: Double.Double, pose: any, root: CFrame, holds: { [string]: any }?): CFrame
	Film.put(d, pose, nil, root)
	local scene: any = { pal = d, dt = 1, stiff = true, easy = true, mark = {} }
	for limb, at in holds or {} :: any do
		local spot = if typeof(at) == "table" then at else { at }
		Dive.hold(scene, limb, limb, spot[1], { up = spot[2], pole = spot[3], k = spot[4], free = spot[5] })
	end
	root = Dive.limbs(scene, root)
	-- Локоть или колено за кадр не проворачивается: где решение перескочило, сустав докручивается за несколько кадров.
	local old = last
	last = { d = d, root = root, rots = {} }
	local go = old and old.d == d and (old.root.Position - root.Position).Magnitude < 8
	for name, j in d.joints do
		if j.live then
			continue
		end
		local now: CFrame = j.motor.C0
		local was: CFrame? = go and old.rots[name] or nil
		if was then
			local _, turn = (was:Inverse() * now.Rotation):ToAxisAngle()
			if math.abs(turn) > TURN * Kit.dt then
				now = CF(now.Position) * was:Lerp(now.Rotation, TURN * Kit.dt / math.abs(turn))
				j.motor.C0 = now
			end
		end
		last.rots[name] = now.Rotation
	end
	return root
end
Kit.flat = Film.flat
Kit.mix = Film.mix

-- Шапка и шарф надеты на дублёра на время начала.
export type Dress = { hat: Rig.Rig, cloth: { BasePart }, tail: { BasePart } }
local RED, CREAM = Color3.fromHex("E8414F"), Color3.fromHex("F6FBFF")
function Kit.dress(folder: Instance): Dress
	local cloth: { BasePart }, tail: { BasePart } = {}, {}
	for i = 1, 8 do -- виток вокруг шеи
		cloth[i] = Make.part(V3(0.56, 0.42, 0.3), CFrame.identity, RED, folder)
	end
	for i = 1, 14 do
		tail[i] = Make.part(V3(0.62, 0.1, 0.5), CFrame.identity, if i % 4 == 0 then CREAM else RED, folder)
	end
	return { hat = Rig.new("intro_hat", 1.45), cloth = cloth, tail = tail }
end
local function move(part: BasePart, at: CFrame) -- одной отправкой со всеми зверями кадра
	table.insert(Rig.moveParts, part)
	table.insert(Rig.moveFrames, at)
end
-- tip: где конец шарфа, sag: куда он прогибается посередине. hat: где шапка, без него на голове.
function Kit.wear(w: Dress, d: Double.Double, tip: Vector3, sag: Vector3, hat: CFrame?, wave: number?, face: Vector3?) -- face: куда лента повёрнута плашмя
	local head = (d.model:FindFirstChild("Head") or d.root) :: BasePart
	local at = head.CFrame
	w.hat:place(hat or at * CF(0, head.Size.Y * 0.3, 0.04) * A(0.12, 0, 0.06))
	local neck = at * CF(0, -head.Size.Y / 2 - 0.3, 0)
	for i, part in w.cloth do
		local a = i / #w.cloth * 2 * pi
		move(part, neck * A(0.06, a, 0) * CF(0, 0, 0.62))
	end
	local from = (neck * CF(0.28, 0, 0.62)).Position
	local n = #w.tail
	local function spot(u: number): Vector3
		local side = (tip - from):Cross(Vector3.yAxis)
		side = if side.Magnitude > 0.01 then side.Unit else Vector3.xAxis
		return from:Lerp(tip, u) + sag * (4 * u * (1 - u)) + side * ((wave or 0) * u * sin(u * 9))
	end
	for i, part in w.tail do
		local a, b = spot((i - 1) / n), spot(i / n)
		local long = max(0.05, (b - a).Magnitude)
		if math.abs(part.Size.Z - long * 1.12) > 0.02 then -- новый размер дорог: на сотую не меняю
			part.Size = V3(1.05, 0.14, long * 1.12)
		end
		local up = face or Vector3.yAxis
		move(part, CFrame.lookAt(a:Lerp(b, 0.5), b, if math.abs((b - a).Unit:Dot(up.Unit)) > 0.95 then Vector3.xAxis else up))
	end
end

function Kit.fade(w: Dress, k: number)
	if w.cloth[1].LocalTransparencyModifier == k then
		return
	end
	local all: { any } = w.hat.model:GetDescendants()
	table.move(w.cloth, 1, #w.cloth, #all + 1, all)
	table.move(w.tail, 1, #w.tail, #all + 1, all)
	for _, part in all do
		if part:IsA("BasePart") then
			part.LocalTransparencyModifier = k
		end
	end
end
function Kit.undress(w: Dress)
	w.hat:destroy()
	for _, list in { w.cloth, w.tail } do
		for _, part in list do
			part:Destroy()
		end
	end
end

---------------------------------------------------------------------------
-- Камера
---------------------------------------------------------------------------
-- hand: живая рука, мелко и без повторов; тоже от времени.
function Kit.camera(at: Vector3, look: Vector3, fov: number, t: number, hand: number?, roll: number?)
	local cam = Env.camera()
	cam.CameraType = Enum.CameraType.Scriptable
	cam.FieldOfView = fov
	local h = hand or 0
	local function n(row: number): number
		return math.noise(t * 0.6, row * 9.1, 4.7) * h
	end
	cam.CFrame = CFrame.lookAt(at + V3(n(1), n(2), n(3)) * 0.3, look) * A(n(4) * 0.01, n(5) * 0.01, (roll or 0) + n(6) * 0.008)
end

return Kit
