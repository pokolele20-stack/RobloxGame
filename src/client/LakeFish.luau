--!strict
-- Рыбалка у лунки: сел, закинул, задремал, клюнуло, тянет. Дальше рыбёшка скачет по рукам, из валенка плюются или вылезает хозяйка озера и целует.
-- Всё считается от секунды сервера: у всех одно и то же. Здесь поза рыбака (pose) и вещи у лунки (step).
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Rules = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Lake"))
local Fx = require(script.Parent.Fx)
local Make = require(script.Parent.Make)
local Rig = require(script.Parent.Rig)
local Stance = require(script.Parent.Stance)

local Fish = {}
local V3, CF, A = Vector3.new, CFrame.new, CFrame.Angles
local sin, cos, pi, abs, max, min, exp = math.sin, math.cos, math.pi, math.abs, math.max, math.min, math.exp
local clamp = math.clamp
local at, of, mix, ease = Stance.at, Stance.of, Stance.mix, Stance.ease
type Spec = Stance.Spec
local moveParts, moveFrames = Rig.moveParts, Rig.moveFrames
local HIGH = 1.15 -- верх подушки
local GONE = CF(0, -60, 0)
local WATER = V3(0, -0.2, -7.4) -- середина лунки от чурбака
Fish.REST = CF(2.1, 0.75, 0.4) * A(0, -2.35, 0) * A(1.05, 0, 0) -- удочка воткнута в снег концом назад: поплавок не висит перед лицом рыбака

local function hex(s: string): Color3
	return Color3.fromHex(s)
end
local DROPS: Make.Burst = { color = hex("BFEBFF"), color2 = hex("FFFFFF"), size = 0.7, life = 0.7, speed = 17, spread = 36, gravity = 70 }
local function splash(p: Vector3, k: number)
	local o = table.clone(DROPS)
	o.size, o.speed, o.life = 0.45 + 0.5 * k, 9 + 15 * k, 0.45 + 0.5 * k
	Fx.burst(CF(p), math.ceil(8 + 18 * k), o)
	Fx.burst(CF(p), math.ceil(2 + 6 * k), { color = hex("E6F7FF"), size = 1 + 2 * k, life = 0.5 + 0.4 * k, speed = 5 + 9 * k, spread = 60, smoke = true, gravity = 18 })
end
Fish.splash = splash

---------------------------------------------------------------------------
-- Вещи у одного чурбака
---------------------------------------------------------------------------
type Node = { [string]: BasePart }
-- Что стоит в воздухе в этом кадре: если рыбак спрыгнул посреди дела, оно падает отсюда, а не пропадает.
type Left = { hold: CFrame, float: CFrame, fish: CFrame?, boot: CFrame?, boss: CFrame?, wet: boolean? }
export type Line = { seat: CFrame, rod: Rig.Rig, float: BasePart, a: Attachment, b: Attachment, line: Beam, fish: Rig.Rig?, boot: Rig.Rig?, done: { [string]: number }, tip: CFrame, hold: CFrame, thing: CFrame?, k: number, busy: boolean, now: Left, left: Left?, back: number }
function Fish.new(i: number, folder: Instance): Line
	local seat = Rules.seat(i)
	local rod = Rig.new("lake_rod")
	local float = Rig.static("lake_float", nil, seat, nil, folder)
	local part = float:FindFirstChildWhichIsA("BasePart") :: BasePart
	local tip = Make.anchor(seat, folder)
	local a, b = Instance.new("Attachment"), Instance.new("Attachment")
	a.Parent, b.Parent = tip, part
	b.Position = V3(0, 0.55, 0)
	local line = Instance.new("Beam")
	line.Attachment0, line.Attachment1, line.Width0, line.Width1, line.FaceCamera, line.Segments = a, b, 0.05, 0.05, true, 8
	line.Color, line.Transparency, line.LightInfluence = ColorSequence.new(hex("F4FAFF")), NumberSequence.new(0.15), 1
	line.Parent = tip
	local l: Line = { seat = seat, rod = rod, float = part, a = a, b = b, line = line, fish = nil, boot = nil, done = {}, tip = seat, hold = Fish.REST, thing = nil, k = 1, busy = true, now = { hold = Fish.REST, float = CF(0, 1, 0) }, left = nil, back = 0 }
	Fish.idle(l, 1)
	return l
end
local function tipOf(l: Line, bend: number): CFrame
	return l.hold * CF(0, 0.12, -2.6) * A(-bend, 0, 0) * CF(0, 0.64, -3)
end
local function rod(l: Line, bend: number)
	Rig.set(l.rod, "Tip", -bend)
	Rig.place(l.rod, l.seat * l.hold)
	table.insert(moveParts, l.a.Parent :: BasePart)
	table.insert(moveFrames, l.seat * tipOf(l, bend))
end
-- Путь удилища: рукоять и наклон. Ключи: секунда, место, { вверх, влево }.
local CAST = { { 1.05, Fish.REST }, { 1.4, CF(0.75, 2.05, -1.1) * A(0.75, 0.1, 0) }, { 1.75, CF(0.6, 2.7, -0.5) * A(1.6, 0, 0) }, { 2.05, CF(0.7, 3.4, 0.35) * A(2.5, -0.15, 0) }, { 2.16, CF(0.7, 3.45, 0.4) * A(2.6, -0.15, 0) }, { 2.4, CF(0.35, 2.75, -1.55) * A(0.25, 0, 0) }, { 2.62, CF(0.3, 2.2, -1.5) * A(-0.05, 0, 0) }, { 3.1, CF(0.35, 1.85, -1.15) * A(0.42, 0.04, 0) } }
local function frames(keys: { any }, t: number): CFrame
	if t <= keys[1][1] then
		return keys[1][2]
	end
	for i = 1, #keys - 1 do
		if t < keys[i + 1][1] then
			return keys[i][2]:Lerp(keys[i + 1][2], ease((t - keys[i][1]) / (keys[i + 1][1] - keys[i][1])))
		end
	end
	return keys[#keys][2]
end
local HOLD = CAST[#CAST][2] :: CFrame
-- Дремлет к концу ожидания: голова клюёт, удочка опускается.
local function doze(t: number, wait: number): number
	return ease((t - Rules.CAST - 0.5) / max(0.6, wait - 0.8)) * (if wait > 1.6 then 1 else 0.4)
end
-- Рывки рыбы: резкие, с отдачей.
local function tug(t: number): number
	local u = (t * 2.7) % 1
	return if u < 0.18 then ease(u / 0.18) else 1 - ease((u - 0.18) / 0.7)
end
local LANDED = { 0.95, 1.2, 0 } -- когда улов в руках

-- Где улов: в осях чурбака, k: рост рыбака. nil: ещё в воде.
local LAP = V3(0, 2.55, -1.55)
local function arc(from: Vector3, to: Vector3, u: number, high: number): Vector3
	return from:Lerp(to, u) + V3(0, 4 * high * u * (1 - u), 0)
end
local function hops(t: number): (Vector3, number) -- рыбёшка скачет из ладони в ладонь. Второе: в чьих ладонях, -1..1
	local n = min(4, math.floor(t / 0.46))
	local u = clamp((t - n * 0.46) / 0.46, 0, 1)
	local side = if n % 2 == 0 then 1 else -1
	local a, b = side * 0.62, if n >= 4 then side * 0.62 else -side * 0.62
	local fly = clamp((u - 0.22) / 0.62, 0, 1)
	return V3(a + (b - a) * fly, 1.25 * 4 * fly * (1 - fly) * (if n >= 4 then 0 else 1), -0.1 * sin(t * 9)), if fly < 0.5 then a / 0.62 else b / 0.62
end
local SPIT = 3.35
local function catch(kind: number, t: number, k: number): CFrame?
	local water = WATER / k
	if kind == 1 then
		if t < 0.95 then
			local u = t / 0.95
			return CF(arc(water, LAP, u, 4.2)) * A(-t * 11, t * 4, 0)
		elseif t < 3.25 then
			local p, side = hops(t - 0.95)
			return CF(LAP + p) * A(0.5 * sin(t * 23), side * 1.4 + 0.5 * sin(t * 31), pi / 2 * side + 0.7 * sin(t * 19))
		elseif t < 4.15 then -- встала на хвост и отшлёпала по щекам
			local s = sin((t - 3.35) * 14)
			return CF(LAP + V3(0.05 * s, 0.75, -0.35)) * A(pi / 2 - 0.2, 0, 0) * A(0, 0, 1.25 * s * ease((t - 3.25) / 0.15))
		elseif t < 4.95 then
			local u = (t - 4.15) / 0.8
			return CF(arc(LAP + V3(0, 0.75, -0.35), water, u, 3.2)) * A(pi / 2 - 4.4 * u, 0, 6 * u)
		end
		return nil
	elseif kind == 2 then
		if t < 0.5 then
			return CF(water + V3(0, -0.4 + 1.6 * ease(t / 0.5) + 0.12 * sin(t * 60), 0)) * A(0.5, 0.4, 0)
		elseif t < 1.2 then
			local u = (t - 0.5) / 0.7
			return CF(arc(water + V3(0, 1.2, 0), LAP + V3(0, -0.3, -0.15), u, 2.4)) * A(0.5 - 5.8 * u + (if u > 0.99 then 0 else 0), 0.4 + (pi - 0.4) * u, 0)
		elseif t < 5.35 then
			-- Заглянул внутрь, отшатнулся, снова заглянул.
			local p = at({ { 1.2, V3(0, 2.25, -1.7) }, { 1.35, V3(0, 2.05, -1.55) }, { 1.75, V3(0, 2.35, -1.75), hold = true }, { 2.25, V3(0, 3.05, -1.5) }, { 2.9, V3(0, 3.15, -1.42) }, { 3.3, V3(0, 3.1, -1.5) }, { 3.45, V3(0, 2.85, -1.85) }, { 4.3, V3(0, 2.6, -1.95) }, { 4.9, V3(0, 2.4, -1.7) }, { 5.1, V3(0, 2.7, -1.4) }, { 5.35, V3(0, 4.7, -0.4) } }, t)
			local tip = at({ { 1.2, 0 }, { 1.75, 0.1 }, { 2.25, 0.85 }, { 3.3, 0.95 }, { 3.6, 0.7 }, { 4.9, 0.1 }, { 5.35, -0.7 } } :: { any }, t)
			return CF(p) * A(tip, pi, 0) * A(0.05 * sin(t * 21), 0, 0.12 * sin(t * 3))
		elseif t < 6.15 then
			local u = clamp((t - 5.45) / 0.7, 0, 1)
			return CF(arc(V3(0, 4.6, -0.9), water, u, 1.6)) * A(-0.7 - 6 * u, pi, 2 * u)
		end
		return nil
	end
	return nil
end
-- Рыбёшка в валенке: высунулась и плюнула.
local function guest(t: number, boot: CFrame): CFrame?
	local up = ease((t - 2.55) / 0.16) * (1 - ease((t - 4.55) / 0.2))
	if up <= 0.01 then
		return nil
	end
	local puff = ease((t - 3) / 0.3) * (1 - ease((t - SPIT) / 0.1))
	return boot * CF(0, 2.3 + 1.35 * up, 0.62) * A(pi / 2 - 0.65 + 0.35 * puff, pi, 0) * A(0, 0, 0.12 * sin(t * 17))
end

---------------------------------------------------------------------------
-- Хозяйка озера
---------------------------------------------------------------------------
local BIG = 0.6
Fish.RISE, Fish.KISS, Fish.DIVE = 1.75, 3.95, 5.15
-- Положение рыбины в осях чурбака: ось тела, нос смотрит вверх, потом наклоняется к рыбаку.
local function queen(t: number): (CFrame?, any)
	if t < Fish.RISE - 0.05 or t > Fish.DIVE + 1.1 then
		return nil, nil
	end
	local y = at({ { 1.7, -8 }, { 1.95, 1.6 }, { 2.15, 3.2 }, { 2.45, 2 }, { 2.7, 1.75 }, { 3.1, 1.95 }, { 3.5, 2.8 }, { 3.76, 4 }, { 3.92, 3.75 }, { 4.38, 3.75 }, { 4.54, 4.1 }, { 4.8, 2.4 }, { 5.15, 2 }, { 5.35, 3.4 }, { 5.75, 0 }, { 6.2, -9 } } :: { any }, t)
	local lean = at({ { 1.7, 0 }, { 2.15, 0.05 }, { 2.7, 0.7 }, { 3.3, 0.82 }, { 3.62, 0.55 }, { 3.92, 1.54 }, { 4.2, 1.44 }, { 4.44, 1.36 }, { 4.74, 0.6 }, { 5.15, 0.55 }, { 5.4, 0 }, { 5.8, -0.7 } } :: { any }, t)
	local z = at({ { 1.7, 0 }, { 2.7, -0.4 }, { 3.62, -0.5 }, { 3.92, 1.9 }, { 4.38, 1.9 }, { 4.56, -0.1 }, { 5.4, 0 } } :: { any }, t)
	local roll = at({ { 1.7, 2.6 }, { 2.3, 0 }, { 2.9, 0.14 }, { 3.4, -0.14 }, { 3.9, 0 }, { 4.6, 0 }, { 4.9, 0.22 }, { 5.15, 0 }, { 5.75, -pi } } :: { any }, t)
	local blink = at({ { 2.6, 0 }, { 2.95, 0 }, { 3.08, 1 }, { 3.2, 0 }, { 3.7, 0 }, { 3.92, 1.05 }, { 4.35, 1.05 }, { 4.55, 0 } } :: { any }, t)
	local wink = if t > 4.7 and t < 5.1 then sin((t - 4.7) / 0.4 * pi) else 0
	local jaw = at({ { 1.7, 0.75 }, { 2.2, 0.7 }, { 2.6, 0.08 }, { 3.5, 0.05 }, { 3.75, 0.3 }, { 3.95, -0.05 }, { 4.35, -0.05 }, { 4.42, 0.5 }, { 4.7, 0.1 }, { 5.2, 0.5 } } :: { any }, t)
	-- Губы вытягиваются уточкой, на чмоке замирают, потом шлёпают назад.
	local pout = at({ { 3.3, 0 }, { 3.55, 0.3 }, { 3.8, 1 }, { 4.38, 1 }, { 4.46, 0.25 }, { 4.6, 0 } } :: { any }, t)
	local near = ease((t - 3.62) / 0.3) * (1 - ease((t - 4.38) / 0.16))
	local tuck = ease((t - 3.5) / 0.3) * (1 - ease((t - 4.5) / 0.16)) -- нижняя губа прячется, пока морда у самого лица
	-- Модель носом в -Z. Нос вверх, живот к рыбаку, потом наклон к нему.
	return CF(WATER + V3(0, y, z)) * A(lean, pi, 0) * A(pi / 2, 0, 0) * A(0, 0, roll), { jaw = jaw, lidL = max(blink, wink), lidR = blink, wave = sin(t * 7), t = t, pout = pout, near = near, tuck = tuck }
end
-- Щека, в которую целует: та, что ближе к лунке. side: 1 у левого чурбака, -1 у правого.
function Fish.cheek(half: Vector3, side: number): CFrame
	return CF(-side * half.X, 0.24 * half.Y, -0.2 * half.Z) * A(0, side * pi / 2, 0)
end
local PRESS = 0.23 -- губы круглые и под углом: кончик не доходит до щеки, а край её касается
local boss: Rig.Rig? = nil
local bossOwner: Line? = nil
function Fish.prepare() -- модель рыбины рождается заранее, а не в кадре, где вылетает
	if not boss then
		local r = Rig.new("lake_big", Rig.tall("lake_big") * BIG)
		Rig.place(r, GONE)
		boss = r
	end
end

local TIP = V3(0, (2.44 - 4.2) * BIG, -7.82 * BIG) -- кончик губ от оси тела
local function show(l: Line, t: number, cheek: Vector3?)
	local p, face = queen(t)
	if p and cheek and face.near > 0 then -- губы ложатся ровно на щёку, какого бы роста ни был рыбак
		p += (cheek + V3(0, 0.7, -0.7) * PRESS - p * TIP) * face.near
	end
	if p and (bossOwner == nil or bossOwner == l) then
		Fish.prepare()
		local r: Rig.Rig = boss :: any
		bossOwner = l
		Rig.shift(r, "Jaw", CF(0, 0.3 * face.tuck, 1.9 * face.tuck) * A(-face.jaw, 0, 0)) -- вся губа ушла в поцелуй
		Rig.set(r, "LidL", -1.15 * face.lidL + 0.12)
		Rig.set(r, "LidR", -1.15 * face.lidR + 0.12)
		Rig.set(r, "FinL", 0, 0.35 * face.wave, 0.35 + 0.3 * face.wave)
		Rig.set(r, "FinR", 0, -0.35 * face.wave, -0.35 - 0.3 * face.wave)
		Rig.set(r, "Tail", 0, 0.4 * face.wave + 0.3 * face.near * sin(face.t * 24), 0) -- на чмоке бьёт хвостом
		Rig.shift(r, "Pout", CF(0, 0, 2.7 * (1 - face.pout)))
		Rig.set(r, "Hat", 0.1 * sin(face.t * 9) * exp(-max(0, face.t - 2.1)), 0, 0.08 * face.wave)
		l.now.boss = p * CF(0, -4.2 * BIG, 0)
		Rig.place(r, l.seat * (l.now.boss :: CFrame))
	elseif bossOwner == l then
		bossOwner = nil
		if boss then
			Rig.place(boss, GONE)
		end
	end
end
-- Рыбака нет. Спрыгнул посреди дела: удочка дугой ложится на место, улов падает в воду, рыбина ныряет.
local BACK = 0.5
function Fish.idle(l: Line, dt: number)
	if l.busy then
		l.busy, l.thing, l.left, l.back = false, nil, l.now, 0
		table.clear(l.done)
		l.line.CurveSize0, l.line.CurveSize1 = 0, 0
	end
	local from = l.left
	if not from then
		return
	end
	l.back = min(1, l.back + dt / BACK)
	local w = l.back
	local soft = ease(w)
	local far = min(1, (from.hold.Position - Fish.REST.Position).Magnitude / 1.5)
	l.hold = from.hold:Lerp(Fish.REST, soft) + V3(0, 0.7 * far * sin(pi * w), 0)
	rod(l, 0.3 * far * sin(w * 9) * (1 - w))
	table.insert(moveParts, l.float)
	table.insert(moveFrames, l.seat * from.float:Lerp(CF(tipOf(l, 0) * V3(0, -1.1, 0)), soft))
	local fell = from.fish ~= nil or from.boot ~= nil or from.boss ~= nil
	for _, one in { { l.fish or false, from.fish or false }, { l.boot or false, from.boot or false } } :: { { any } } do
		local r, cf = one[1], one[2]
		if r and cf then
			local p = cf.Position:Lerp(WATER + V3(0, -2.5, 0), w) + V3(0, 5 * w * (1 - w), 0)
			Rig.place(r, if w < 1 then l.seat * CF(p) * cf.Rotation * A(2.4 * w, 0, 1.2 * w) else GONE)
		end
	end
	if from.boss and boss and bossOwner == l then
		Rig.place(boss, if w < 1 then l.seat * CF(0, 1.6 * sin(pi * min(1, w * 1.6)) * (1 - w) - 10 * w * w, 0) * from.boss else GONE)
	end
	if fell and w > 0.62 and not from.wet then
		from.wet = true
		splash(l.seat * WATER, if from.boss then 1 else 0.4)
	end
	if w >= 1 then
		l.left = nil
		if bossOwner == l then
			bossOwner = nil
			if boss then
				Rig.place(boss, GONE)
			end
		end
	end
end
---------------------------------------------------------------------------
-- Вещи в этом кадре. hear: звук у лунки.
---------------------------------------------------------------------------
local function once(l: Line, name: string, at0: number, t: number, f: () -> ())
	if t >= at0 and t < at0 + 0.4 and not l.done[name] then
		l.done[name] = t
		f()
	end
end
function Fish.step(l: Line, m: Rules.Mark, t: number, k: number, hear: (string, number, number) -> (), head: CFrame?, half: Vector3?)
	l.busy, l.k, l.left = true, k, nil
	local now: Left = { hold = l.hold, float = CFrame.identity }
	l.now = now
	local kind, wait = m.a % 10, m.b
	local bite = Rules.CAST + wait
	local out = bite + Rules.PULL
	local u = t - out -- секунда развязки
	local cheek = if head and half then l.seat:PointToObjectSpace((head * Fish.cheek(half, if m.a >= 20 then -1 else 1)).Position) else nil
	local side = if m.a >= 20 then 1 else -1
	local spot = WATER + V3(side * 0.9, 0.35, 1.1)
	-- Удочка
	local nod, bend = 0, 0
	local hold = frames(CAST, t)
	if t > Rules.CAST and t < bite then
		nod = doze(t, wait)
		hold = HOLD * CF(0, -0.25 * nod, 0) * A(-0.3 * nod + 0.03 * sin(t * 2), 0, 0)
	elseif t >= bite and u < 0 then
		local s, w = tug(t - bite), t - bite
		local lift = ease((w - 0.35) / 0.5)
		hold = (HOLD * CF(0, -0.35, -0.45) * A(-0.55, 0, 0)):Lerp(CF(0.3, 2.55, -1.0) * A(0.95, 0.1 * sin(w * 7), 0), lift) * CF(0, 0, -0.35 * s) * A(-0.3 * s, 0, 0)
		bend = 0.5 + 0.55 * s
	elseif u >= 0 then
		if kind == 3 then -- её тянет в лунку вместе с рыбаком, потом леска обвисла
			local s = tug(t * 0.9)
			local pull = 1 - ease((u - 1.05) / 0.2)
			hold = (CF(0.3, 1.9, -3.6) * A(0.1, 0, 0) * A(-0.35 * s * pull, 0, 0)):Lerp(CF(0.3, 2.5, -1.2) * A(0.9, 0, 0), 1 - ease(u / 0.35))
			bend = (0.7 + 0.4 * s) * pull
			local drop = ease((u - 1.9) / 0.35)
			hold = hold:Lerp(Fish.REST, drop)
		else
			hold = frames({ { 0, CF(0.3, 2.55, -1.0) * A(0.95, 0, 0) }, { 0.18, CF(0.55, 3.1, -0.2) * A(1.9, 0, 0) }, { 0.42, CF(0.95, 2.7, -0.3) * A(1.7, -0.2, 0) }, { 0.72, Fish.REST } }, u)
			bend = 0.6 * exp(-u * 9)
		end
	end
	l.hold = CF(hold.Position * V3(1, k, k)) * hold.Rotation
	if t < 1.05 then
		l.hold = Fish.REST
	end
	bend += 0.35 * (if t > 2.1 and t < 2.7 then sin((t - 2.1) / 0.6 * 2 * pi) else 0)
	rod(l, bend)
	now.hold = l.hold
	-- Поплавок и леска
	local tip = tipOf(l, bend).Position
	local p: Vector3
	local slack = 0
	if t < 2.28 then
		p = tip + V3(0, -1.1, 0.5 * sin(t * 6) * ease((t - 1.05) / 0.4))
	elseif t < 2.98 then
		local w = (t - 2.28) / 0.7
		p = arc(V3(0.6, 5.2, 0.5), spot, w, 2.6)
		slack = 0.5
	elseif u < 0 then
		local under = if t >= bite then 0.75 + 0.35 * tug(t - bite) else 0
		local tease = max(0, sin((t - Rules.CAST) * 4.2)) ^ 6 * 0.22
		p = spot + V3(0.12 * sin(t * 1.3), 0.06 * sin(t * 2.6) - under - tease, 0.1 * cos(t * 1.1))
		slack = if t >= bite then 0 else 0.7
	elseif kind == 3 and u < 1.9 then
		p = WATER + V3(0, -0.6, 0.6)
		slack = 1.2 * ease((u - 1.05) / 0.25)
	else
		p = tip + V3(0.25 * sin(t * 5) * exp(-u * 0.5), -1.1, 0)
	end
	table.insert(moveParts, l.float)
	now.float = CF(p) * A(0.1 * sin(t * 2.2), 0, 0.12 * sin(t * 1.7))
	table.insert(moveFrames, l.seat * now.float)
	l.line.CurveSize0, l.line.CurveSize1 = slack * 2, slack
	-- Улов
	local thing = if u >= 0 then catch(kind, u, k) else nil
	if thing then
		thing = CF(thing.Position * k) * thing.Rotation
	end
	l.thing = thing
	local little: CFrame? = if kind == 1 then thing elseif kind == 2 and thing then (guest(u, thing)) else nil
	if little or l.fish then
		local r = l.fish or Rig.new("lake_fish")
		l.fish = r
		Rig.place(r, if little then l.seat * little else GONE)
		now.fish = little
	end
	if kind == 2 and u > -1 then
		local r = l.boot or Rig.new("lake_boot")
		l.boot = r
		Rig.place(r, if thing then l.seat * thing else GONE)
		now.boot = thing
	end
	if kind == 3 then
		show(l, u, cheek)
	end
	-- Плеск и голос
	local W = l.seat * WATER + V3(0, 0.6, 0)
	once(l, "whip", 2.12, t, function()
		hear("bo_fly", 2, 0.25)
	end)
	once(l, "plop", 2.98, t, function()
		splash(l.seat * spot, 0.15)
		hear("drip", 1, 0.5)
	end)
	once(l, "bite", bite, t, function()
		splash(l.seat * spot, 0.3)
		hear("splat", 1.6, 0.35)
	end)
	if u < 0 and t > bite then
		for i = 1, 3 do
			once(l, "tug" .. i, bite + i * 0.37, t, function()
				splash(l.seat * spot, 0.2)
				hear("creak", 1.3 + 0.1 * i, 0.3)
			end)
		end
	end
	if kind < 3 then
		once(l, "pop", out + (if kind == 1 then 0 else 0.5), t, function()
			splash(W, 0.55)
			hear("splat", 1.1, 0.5)
			hear("boing", 1.3, 0.3)
		end)
		once(l, "back", out + (if kind == 1 then 4.95 else 6.15), t, function()
			splash(W, 0.45)
			hear("splat", 1.3, 0.5)
		end)
	end
	if kind == 1 then
		for i = 0, 3 do
			once(l, "hop" .. i, out + 0.98 + 0.46 * i, t, function()
				hear("snow_hit", 1.7 + 0.1 * i, 0.25)
				splash(l.seat * ((LAP + V3(0, 0.2, 0)) * k), 0.05)
			end)
		end
		for i = 0, 2 do
			once(l, "slap" .. i, out + 3.46 + 0.224 * i, t, function()
				hear("snow_hit", 1.35, 0.6)
				splash(l.seat * (V3(0, 4.1, -1.2) * k), 0.1)
			end)
		end
	elseif kind == 2 then
		once(l, "spit", out + SPIT, t, function()
			hear("splat", 1.7, 0.5)
		end)
		if u > SPIT and u < SPIT + 0.75 and little then
			local from = l.seat * little * CF(0, 0, -1.2)
			local n = math.floor((u - SPIT) / 0.05)
			once(l, "jet" .. n, out + SPIT + n * 0.05, t, function()
				Fx.burst(from * A(-pi / 2 - 0.15, 0, 0), 4, { color = hex("9FE0FF"), color2 = hex("FFFFFF"), size = 0.42, life = 0.35, speed = 15, spread = 7, gravity = 22 })
				splash(l.seat * (V3(0, 4.3, -0.9) * k), 0.08)
			end)
		end
	else
		once(l, "hush", out + 1.05, t, function()
			hear("boing", 0.6, 0.35)
		end)
		once(l, "rumble", out + 1.35, t, function()
			hear("bo_growl", 1.3, 0.4)
			splash(W, 0.3)
		end)
		once(l, "rise", out + Fish.RISE, t, function()
			splash(W, 1.6)
			splash(W + V3(0, 1, 0), 1.2)
			Fx.burst(CF(W), 14, { color = hex("BDEBFF"), color2 = hex("FFFFFF"), size = 1.1, life = 1, speed = 26, spread = 70, gravity = 80 })
			hear("splat", 0.55, 0.9)
			hear("ice", 0.7, 0.6)
		end)
		once(l, "kiss", out + Fish.KISS, t, function()
			hear("chomp", 1.4, 0.4)
		end)
		for i = 0, 2 do -- с брюха льёт, пока висит над краем
			once(l, "pour" .. i, out + 3.85 + i * 0.17, t, function()
				splash(W, 0.35)
			end)
		end
		once(l, "smack", out + 4.38, t, function()
			hear("boing", 1.9, 0.6)
			Fx.burst(CF(l.seat * ((cheek or V3(0, 3, -1)) + V3(0, 0.5, 0))), 9, { color = hex("FF7FB0"), color2 = hex("FFD1E4"), size = 0.9, life = 1.1, speed = 6, spread = 80, gravity = -4 })
		end)
		once(l, "dive", out + 5.75, t, function()
			splash(W, 1.8)
			splash(W + V3(0, 1, 0), 1.4)
			hear("splat", 0.5, 1)
		end)
		once(l, "seat", out + 6.55, t, function()
			hear("land", 1.2, 0.5)
			Fx.burst(l.seat * CF(0, 1.2, 0), 9, { color = Color3.new(1, 1, 1), size = 1, life = 0.5, speed = 9, smoke = true, spread = 80 })
		end)
		for i = 0, 5 do
			once(l, "spout" .. i, out + 7.5 + i * 0.07, t, function()
				Fx.burst(l.seat * CF(V3(0, 4.35, -0.9) * k) * A(-0.75, 0, 0), 4, { color = hex("9FE0FF"), color2 = hex("FFFFFF"), size = 0.4, life = 0.6, speed = 15, spread = 8, gravity = 42 })
				if i == 0 then
					hear("splat", 1.8, 0.4)
				end
			end)
		end
	end
end

---------------------------------------------------------------------------
-- Рыбак. Возвращает место, позу, кисти и куда смотрит (в мире).
---------------------------------------------------------------------------
local function sitting(k: number, stand: number): Spec
	local hip = (HIGH + 1.12 * k - stand) / k
	return of({ hip = V3(0, hip, 0.1), lean = V3(-0.04, 0, 0), back = V3(0.1, 0, 0), look = V3(0, -0.25, 0), lh = V3(0.35, -1.35, -0.9), rh = V3(0.35, -1.35, -0.9), lf = V3(0.55, 0, -1.35), rf = V3(0.6, 0, -1.6), lt = V3(0.12, 0, 0), rt = V3(0.12, 0, 0) })
end
local STEP = of({ hip = V3(0, -0.25, 0), lean = V3(0.15, 0, 0), lh = V3(1.2, -1.2, -0.3), rh = V3(1.2, -1.2, -0.3) })
local TURN = 1.35 -- отпрыгнув от рыбины, садится лицом к зрителю, щекой к ней
Fish.SIDE = CF(2.75, 0, -0.1) -- встал рядом с чурбаком
function Fish.long(m: Rules.Mark): number
	return Rules.fishing(m.a % 10, m.b)
end
function Fish.pose(l: Line, m: Rules.Mark, t: number, k: number, stand: number, start: CFrame): (CFrame, Spec, any)
	local kind, wait = m.a % 10, m.b
	local side = if m.a >= 20 then -1 else 1 -- где зритель: он видит рыбака сбоку
	local bite = Rules.CAST + wait
	local out, long = bite + Rules.PULL, Fish.long(m)
	local u = t - out
	local sit = sitting(k, stand)
	local S = l.seat
	local o: any = { quick = true, sunk = true } -- ноги бывают ниже льда: он сидит у лунки
	local at0 = S
	local s: any = table.clone(sit)
	local function key(field: string, dx: number, dy: number, dz: number)
		s[field] = s[field] + V3(dx, dy, dz)
	end
	-- Подъехал сбоку, шагнул спиной к чурбаку, сел.
	if t < 1.05 then
		local side = S * Fish.SIDE
		if t < 0.5 then
			local w = ease(t / 0.5)
			at0 = start:Lerp(side, w)
			s = mix(STEP, STEP, 1)
		else
			local w = ease((t - 0.5) / 0.42)
			at0 = side:Lerp(S, w)
			s = table.clone(mix(STEP, sit, ease((t - 0.62) / 0.36)))
			local hop = sin(pi * clamp((t - 0.5) / 0.42, 0, 1))
			s.hip += V3(0, 0.75 * hop, 0)
			s.lf += V3(0, 0.9 * hop, 0)
			s.rf += V3(0, 1.1 * hop, 0)
		end
	end
	key("back", 0.025 * sin(t * 4.3), 0, 0.02 * sin(t * 2.7)) -- дышит
	-- Руки на удочке
	local hold = l.hold
	local grip = 0
	if t > 0.95 and u < 0 then
		grip = ease((t - 1.0) / 0.25)
	elseif u >= 0 then
		grip = if kind == 3 then 1 - ease((u - 1.8) / 0.2) else 1 - ease((u - 0.62) / 0.2)
	end
	local function on(x: number, y: number, z: number): Vector3
		return S * (hold * V3(x, y, z))
	end
	local both = ease((t - 1.35) / 0.25) * (if u < 0 then 1 elseif kind == 3 then grip else 1 - ease(u / 0.2))
	if grip > 0 then
		o.rh = { at = on(0, 0.02, 0.35), n = (S * hold).UpVector * -1, w = grip }
		o.lh = { at = on(0, 0.02, -0.55), n = (S * hold).UpVector * -1, w = both }
	end
	local float = S * (WATER + V3(0, 0.3, 1))
	o.gaze = float
	if t < 1 then
		o.gaze = S * V3(1, 1.5, -6)
	elseif t < 1.35 then
		o.gaze = S * hold.Position
	elseif t < Rules.CAST then
		-- Замах через плечо и хлёст всем телом
		local back = at({ { 1.4, 0 }, { 2.05, 1 }, { 2.16, 1 }, { 2.42, -1 }, { 3.1, 0 } } :: { any }, t)
		key("lean", -0.14 * back, 0, 0)
		key("back", -0.3 * back, -0.35 * max(0, back), 0)
		key("hip", 0, 0.05 * abs(back), -0.12 * back)
		key("rf", 0, 0.45 * max(0, back), -0.15 * max(0, back))
	elseif t < bite then
		local nod = doze(t, wait)
		local breath = sin(t * 2.1)
		local jolt = if wait > 1.6 then 0 else 0
		key("back", 0.16 * nod + 0.03 * breath + jolt, 0, 0.05 * nod)
		key("look", 0.12 * nod, -0.55 * nod - 0.12 * nod * sin(t * 2.1), 0.3 * nod)
		key("lf", 0, 0, 0.12 * sin(t * 1.2))
		o.gaze = if nod > 0.35 then nil else float
	elseif u < 0 then
		local w = t - bite
		local s1 = tug(w)
		local wake = exp(-w * 5)
		local lift = ease((w - 0.3) / 0.5)
		key("hip", 0, 0.16 * wake, -0.3 * s1 * lift + 0.12 * lift)
		key("lean", 0.4 * wake - 0.5 * lift + 0.24 * s1, 0, 0.05 * sin(w * 9))
		key("back", -0.12 * lift, 0.1 * sin(w * 7), 0)
		key("lf", 0.1, 0.5 * max(0, wake - 0.3), -0.2 * lift)
		key("rf", 0.1, 0.9 * max(0, wake - 0.3), -0.15 * lift)
		s.lt, s.rt = V3(0.12, -0.25 * lift, 0), V3(0.12, -0.25 * lift, 0)
	elseif kind == 1 then
		local thing = l.thing
		local lift = exp(-u * 4)
		key("lean", -0.3 * lift, 0, 0)
		if thing and u < 4.2 then
			local p = S * thing.Position
			o.gaze = p
			if u > 0.62 and u < 3.3 then
				local _, side = hops(max(0, u - 0.95))
				local wob = V3(0, 0.08 * sin(u * 23), 0)
				local mid = S * ((LAP + V3(0, -0.28, 0)) * k)
				local w = ease((u - 0.55) / 0.3)
				local function palm(x: number): Vector3 -- та ладонь, на которой рыба, под самым брюхом, другая ждёт
					local near = max(0, side * x)
					local q = S * (V3(LAP.X + x * 0.62, LAP.Y - 0.42, LAP.Z) * k)
					return q:Lerp(p + V3(0, -0.4 * k, 0), if u > 0.95 and (p - q).Magnitude < 0.9 then near else 0) + wob
				end
				o.lh, o.rh = { at = palm(-1), n = V3(0, 1, 0), w = w }, { at = palm(1), n = V3(0, 1, 0), w = max(w, 0) }
				if grip > 0 then
					o.rh = { at = on(0, 0.02, 0.35), w = grip }
				end
				key("back", 0.12 * sin(u * 13), 0.22 * side, 0)
				key("hip", 0.08 * side, 0.05 * abs(sin(u * 7)), 0)
				key("lf", 0, 0.2 * max(0, sin(u * 13)), 0)
				key("rf", 0, 0.2 * max(0, -sin(u * 13)), 0)
				_ = mid
			elseif u >= 3.3 then -- пощёчины: голова мотается за хвостом
				local w = 1 - ease((u - 4.1) / 0.1)
				local q = sin((u - 3.35) * 14 - 0.5) * w
				o.gaze = nil
				s.look = V3(0.75 * q, 0.05, 0.25 * q)
				key("back", -0.08, 0.2 * q, -0.08 * q)
				o.lh, o.rh = { at = p + S:VectorToWorldSpace(V3(-0.4, -0.35, 0.1)) * k, w = w }, { at = p + S:VectorToWorldSpace(V3(0.4, -0.35, 0.1)) * k, w = w }
			end
		elseif u < 5.05 then
			o.gaze = S * WATER
			key("back", 0.15, 0, 0)
			s.lh, s.rh = V3(0.7, -0.4, -1.5), V3(0.7, -0.4, -1.5)
		else -- вытер лицо рукавом, развёл руками
			local w = ease((u - 5.05) / 0.2) * (1 - ease((u - 5.6) / 0.15))
			s.rh = s.rh:Lerp(V3(-0.75 + 0.35 * sin((u - 5.05) * 15), 0.75, -1.0), w)
			local shrug = ease((u - 5.55) / 0.2)
			s.lh = s.lh:Lerp(V3(1.3, -0.55, -0.9), shrug)
			s.rh = s.rh:Lerp(V3(1.3, -0.55, -0.9), shrug)
			s.look = V3(0, 0.1, 0.3 * shrug)
			o.gaze = nil
		end
	elseif kind == 2 then
		local thing = l.thing
		if u < 0.5 then
			key("lean", -0.42, 0, 0.05 * sin(u * 50))
			key("hip", 0, 0, -0.15)
		end
		if thing and u >= 0.5 then
			o.gaze = S * (thing * CF(0, 2.2, 0.6)).Position
			if u > 0.72 and u < 5.4 then
				local w = ease((u - 0.75) / 0.4)
				-- Ладони по бокам голенища
				o.lh = { at = S * (thing * V3(1.0 * k, 1.5, 0.6)), n = (S * thing).RightVector, w = w }
				o.rh = { at = S * (thing * V3(-1.0 * k, 1.5, 0.6)), n = -(S * thing).RightVector, w = w }
			end
			if u > 1.15 and u < 1.6 then -- прилетело в живот
				local q = exp(-(u - 1.15) * 7)
				key("lean", -0.45 * q, 0, 0)
				key("lf", 0, 0.9 * q, -0.3 * q)
				key("rf", 0, 1.1 * q, -0.3 * q)
			elseif u > 1.9 and u < 3.3 then
				local w = ease((u - 1.95) / 0.4)
				key("back", 0.14 * w, 0, 0)
				s.look = V3(0, -0.4, 0.28 * w * sin((u - 2) * 2.2))
				local jump = exp(-max(0, u - 2.6) * 6) * (if u > 2.6 then 1 else 0) -- вздрогнул: из валенка смотрят
				key("hip", 0, 0.2 * jump, 0.05 * jump)
				key("lean", -0.12 * jump, 0, 0)
			elseif u >= 3.3 and u < 4.35 then
				local w = ease((u - SPIT - 0.04) / 0.08) * (1 - ease((u - 4.15) / 0.2))
				key("lean", -0.28 * w, 0, 0)
				o.gaze = nil
				s.look = V3(0.28 * sin(u * 31) * w, 0.35 * w, 0.2 * sin(u * 23) * w)
				key("lf", 0, 0.35 * w, 0)
			elseif u >= 4.35 and u < 5 then -- отряхнул голову, как пёс
				o.gaze = nil
				s.look = V3(0.8 * sin(u * 27), -0.1, 0.2 * sin(u * 27 + 1))
			elseif u >= 5 and u < 5.7 then
				local w = ease((u - 5) / 0.35)
				key("lean", -0.3 * w + 0.75 * ease((u - 5.35) / 0.16), 0, 0)
			end
		end
		if u >= 5.4 and u < 6.2 then
			s.lh, s.rh = V3(0.5, 0.35, -1.75), V3(0.5, 0.35, -1.75)
			key("lean", 0.3, 0, 0)
			o.gaze = S * WATER
		elseif u >= 6.2 then -- надулся: руки на груди, отвернулся
			local w = ease((u - 6.2) / 0.25)
			s.lh, s.rh = s.lh:Lerp(V3(-0.62, -0.95, -0.82), w), s.rh:Lerp(V3(-0.62, -0.75, -0.95), w)
			s.look = V3(0.75 * w, 0.3 * w, 0)
			o.gaze = nil
			key("lean", -0.1 * w, 0, 0)
		end
	else
		-- Тащит с чурбака: упёрся ногами в край лунки и едет.
		local drag = ease((u - 0.1) / 0.75) * (1 - ease((u - 5.72) / 0.3))
		at0 = S * CF(0, 0, -1.35 * drag)
		local s1 = tug(t * 0.9)
		if u < 1.05 then
			s.hip = s.hip:Lerp(V3(0, -1.05, 0.75), drag) + V3(0, 0, -0.2 * s1)
			s.lean = V3(-0.55 + 0.18 * s1, 0, 0.06 * sin(u * 17))
			s.back = V3(-0.05, 0.1 * sin(u * 9), 0)
			s.lf, s.rf = V3(0.6, 0, -1.35 + 0.35 * drag), V3(0.65, 0, -1.6 + 0.6 * drag)
			s.lt, s.rt = V3(0.1, -0.3, 0), V3(0.1, -0.3, 0)
		elseif u < Fish.RISE then -- тихо. Вытянул шею к воде
			local w = ease((u - 1.05) / 0.2)
			local peek = ease((u - 1.25) / 0.3)
			s.hip = V3(0, -1.05 + 0.35 * peek, 0.75 - 0.35 * peek)
			s.lean = V3(-0.55 + 0.35 * w + 0.75 * peek, 0, 0)
			s.lf, s.rf = V3(0.6, 0, -1.0), V3(0.65, 0, -1.0 + 0.5 * peek)
			o.gaze = S * WATER
		elseif u < 5.72 then
			-- Отшатнулся боком и сел на лёд лицом к зрителю: ноги в стороне, рука упёрлась сзади. Она рассматривает, он не дышит.
			local w = ease((u - Fish.RISE) / 0.42)
			local jump = sin(pi * clamp((u - Fish.RISE) / 0.42, 0, 1))
			local near = ease((u - 3.55) / 0.3) * (1 - ease((u - 4.46) / 0.12)) -- целует: вжался и застыл
			local free = ease((u - 4.44) / 0.14) * (1 - ease((u - 5.25) / 0.4)) -- чмокнула: голову отбросило
			local fling = exp(-max(0, u - 4.44) * 5) * ease((u - 4.44) / 0.1)
			local shake = 0.03 * sin(u * 41) * (1 - free) * (if u > 2.4 then 1 else 0)
			local touch = ease((u - 4.85) / 0.2) * (1 - ease((u - 5.4) / 0.2)) -- потрогал щёку
			at0 = S * CF(0, 0, -1.35 * drag - 0.25 * w) * A(0, -side * TURN * w, 0)
			s.hip = V3(0.25 * free + shake, -0.7 - 1.05 * w + 0.95 * jump, 0.4 - 0.1 * w)
			s.lean = V3(-0.16 * w, 0, 0.26 * w + 0.1 * near + 0.2 * fling)
			s.back = V3(0.04 * w, 0, 0.08 * w + 0.22 * near + 0.24 * fling)
			s.lf, s.rf = V3(0.35, 0.6 * jump, -1.15 - 0.6 * w), V3(0.7, 0.9 * jump, -0.95 - 0.5 * w)
			s.lt, s.rt = V3(0.1, -0.3 * w, 0), V3(0.3, -0.3 * w, 0)
			s.rh = s.rh:Lerp(V3(1.5, 1.0, -0.6), jump):Lerp(V3(1.35, -1.25, 0.45), w * (1 - jump))
			s.lh = s.lh:Lerp(V3(1.4, 1.1, -0.7), jump):Lerp(V3(0.25, -0.75, -1.5), w * (1 - jump))
			s.lh = s.lh:Lerp(V3(-0.55, -1.1, -1.0) + V3(0.06 * sin(u * 37), 0.06 * cos(u * 31), 0), ease((u - 3.55) / 0.3) * (1 - ease((u - 4.62) / 0.2)))
			s.lh = s.lh:Lerp(V3(-0.15, 0.55, -0.75), touch)
			s.look = V3(-0.75 * free * (1 - 0.5 * touch), 0.12 + 0.1 * near, 0.4 * near + 0.42 * fling + 0.2 * free)
			local face = queen(u)
			local away = max(near, free, ease((u - 3.35) / 0.2) * (if u < 4.4 then 1 else 0))
			o.gaze = if away > 0.5 or not face then nil else S * (face * CF(0, 1.4, -2)).Position
			if side < 0 then
				s = Stance.flip(s)
			end
		else
			-- Волна подбросила и посадила обратно на чурбак
			local w = clamp((u - 5.72) / 0.83, 0, 1)
			local fly = 4 * w * (1 - w)
			at0 = S * CF(0, 0, -1.6 * (1 - ease(w))) * A(0, -side * TURN * (1 - ease(w)), 0)
			s.hip = V3(0, -1.75, 0.3):Lerp(sit.hip, ease(w)) + V3(0, 3.4 * fly, 0)
			s.lean = V3(-0.2 * (1 - w) - 0.35 * fly, 0, 0.3 * side * (1 - ease(w * 3)) + 0.3 * sin(w * pi * 2))
			local wild = fly > 0.03 and 1 or 0
			if w < 1 then
				s.lh, s.rh = V3(1.3, 1.2 * cos(u * 21), -1.1 * sin(u * 21)), V3(1.3, 1.2 * cos(u * 21 + 2), -1.1 * sin(u * 21 + 2))
				s.lf = V3(0.8, 3.0 * fly + 0.5 * wild * sin(u * 19), -1.5 + 0.4 * fly)
				s.rf = V3(0.8, 3.4 * fly - 0.5 * wild * sin(u * 19), -1.6 + 0.2 * fly)
				o.gaze = nil
			else
				local q = u - 6.55
				local thud = exp(-q * 6)
				key("hip", 0, -0.12 * thud * cos(q * 20), 0)
				local dizzy = 1 - ease((q - 0.5) / 0.35)
				s.look = V3(0.35 * sin(q * 9) * dizzy, 0.1 - 0.15 * thud, 0.35 * cos(q * 9) * dizzy)
				key("back", 0, 0, 0.08 * sin(q * 9) * dizzy)
				o.gaze = nil
				-- Набрал щёки и пустил фонтанчик, вытер губы, помахал лунке
				local spout = ease((q - 0.7) / 0.2) * (1 - ease((q - 1.42) / 0.12))
				s.look += V3(0, 0.55 * spout, 0)
				key("lean", -0.12 * spout, 0, 0)
				local wipe = ease((q - 1.4) / 0.18) * (1 - ease((q - 1.95) / 0.15))
				s.rh = s.rh:Lerp(V3(-0.75 + 0.3 * sin(q * 15), 0.7, -1.0), wipe)
			end
		end
	end
	if t > long - 0.75 then -- встал и отшагнул вбок. Последним, чтобы сцена улова не перебила
		local w = clamp((t - long + 0.75) / 0.75, 0, 1)
		at0 = at0:Lerp(S * Fish.SIDE, ease((w - 0.2) / 0.7))
		s = table.clone(mix(s, STEP, ease(w / 0.5)))
		local hop = sin(pi * clamp((w - 0.2) / 0.7, 0, 1))
		s.hip += V3(0, 0.35 * hop, 0)
		s.lf += V3(0, 0.5 * hop, 0)
		s.rf += V3(0, 0.8 * hop, 0)
	end
	o.at = nil
	return at0, s, o
end
-- Спрыгнул с чурбака посреди дела: w от нуля до единицы.
function Fish.off(w: number): Spec
	local hop = sin(pi * clamp(w, 0, 1))
	local s = table.clone(mix(STEP, STEP, 1))
	s.hip += V3(0, 0.95 * hop, 0)
	s.lean += V3(-0.25 * hop, 0, 0)
	s.lh += V3(0.35 * hop, 1.1 * hop, 0)
	s.rh += V3(0.35 * hop, 1.1 * hop, 0)
	s.lf += V3(0, 1.0 * hop, -0.3 * hop)
	s.rf += V3(0, 1.25 * hop, 0.2 * hop)
	return s
end

-- Камера рыбака: сбоку, к развязке ближе. Глаз, куда смотрит, угол (в осях чурбака).
-- Когда на щеке остаётся след и на какой: 1 левый чурбак, -1 правый.
function Fish.printed(m: Rules.Mark, t: number): number?
	return if m.a % 10 == 3 and t > Rules.CAST + m.b + Rules.PULL + 4.38 then (if m.a >= 20 then -1 else 1) else nil
end
function Fish.camera(m: Rules.Mark, t: number): (Vector3, Vector3, number)
	local kind = m.a % 10
	local out = Rules.CAST + m.b + Rules.PULL
	local side = if m.a >= 20 then -1 else 1
	local function v(x: number, y: number, z: number): Vector3
		return V3(x * side, y, z)
	end
	local eye = at({ { 0, v(9, 6.5, 4.5) }, { 2.4, v(9.5, 5.2, -2) }, { out - 1.4, v(7.2, 4.2, -4.6) }, { out, v(7.4, 4.0, -5) } }, t)
	local see = at({ { 0, V3(0, 2.2, -1.5) }, { 2.4, V3(0, 2, -3.2) }, { out - 1.4, V3(0, 2.2, -2.4) }, { out, V3(0, 2.4, -2.6) } }, t)
	local fov = 58
	if t > out then
		local u = t - out
		local long = Rules.CATCH[kind]
		local E, L
		if kind == 3 then
			E = { { 0, v(7.4, 4.0, -5) }, { 1.4, v(8.2, 3.2, -6.6) }, { 2.3, v(12.5, 3.4, -3.2) }, { 3.4, v(9.6, 4.6, -1.9) }, { 4, v(8.6, 4.9, -1.6) }, { 4.45, v(8.1, 4.8, -1.5) }, { 5.1, v(9.5, 4.4, -3) }, { 5.9, v(12.5, 5.6, -5.6) }, { 6.9, v(6.6, 4.4, -7.2) }, { long, v(8, 5.4, -4) } }
			L = { { 0, V3(0, 2.4, -2.6) }, { 1.4, V3(0, 1.8, -3.6) }, { 2.3, V3(0, 4.6, -4.4) }, { 3.4, V3(0, 4.1, -3.4) }, { 4, V3(0, 3.7, -2.7) }, { 4.45, V3(0, 3.6, -2.4) }, { 5.1, V3(0, 4, -3.6) }, { 5.9, V3(0, 4.6, -2.4) }, { 6.9, V3(0, 3.2, -0.4) }, { long, V3(0, 2.6, -0.8) } }
		else
			E = { { 0, v(7.4, 4.0, -5) }, { 0.9, v(6.4, 4.2, -6.4) }, { 2.6, v(4.6, 4.3, -6.4) }, { 4.2, v(4.4, 4.2, -6.2) }, { 5.2, v(6.4, 4.6, -5.6) }, { long, v(8, 5.2, -4) } }
			L = { { 0, V3(0, 2.4, -2.6) }, { 0.9, V3(0, 3, -1.6) }, { 2.6, V3(0, 3.2, -0.9) }, { 4.2, V3(0, 3.2, -0.9) }, { 5.2, V3(0, 2.6, -2.4) }, { long, V3(0, 2.6, -0.8) } }
		end
		eye, see = at(E, u), at(L, u)
		fov = if kind == 3 then 60 else 54
	end
	return eye, see, fov
end

return Fish
