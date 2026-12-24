-- Вторая копия ролика: добрый великан Бо отбивает сани у короля йети. ARG: сцена (catch, land, hit, pat), у каждой свой дубль boland.jsonl и т. д.
-- Обе куклы ведутся ключами прямо здесь, модули игры дают только модели, пружины (Puppet), лицо и рябину (Bo), снег (Drift), упряжку (Party).
-- Мерки сцены: x вправо, y вверх, z вперёд по трассе от саней. Поворот 0 смотрит вперёд по трассе, 180 назад, плюс это влево.
-- Упор лапы пишется словом plant: пока она стоит, место одно и то же, поэтому лапа не едет. Дуга переноса между упорами ставится сама.
setup(HERO, "sled_husky")
RunView.begin(false, 1, State.data.stats)
roll(2.6)
hold.lead, hold.v = 60, 20
local BASE = 1560
place(1, BASE)
wipe(BASE - 420, BASE + 420)
TV.fill(BASE - 420, BASE + 420) -- ни пропастей, ни трамплинов
bare()
local V, rad, sin, cos, pi, exp, clamp = Vector3.new, math.rad, math.sin, math.cos, math.pi, math.exp, math.clamp
local Puppet, BoT, DriftT = mod("Puppet"), mod("Bo"), mod("Drift")
local HERE = mod("Path")
s.d, s.x, s.y, s.v = BASE, 0, 0, 0
local function at(x, y, z) return HERE.frame(BASE + z, x, y) end
local function ease(u) u = clamp(u, 0, 1) return u * u * (3 - 2 * u) end
local function E(p, y, r) return CFrame.fromEulerAnglesYXZ(-rad(p), rad(y), rad(r)) end
if GuardT.rig then GuardT.rig:destroy() GuardT.rig = nil end
local rnd = Random.new(7)

---------- кукла
local FORE, UP = V(0, 0, -1), V(0, 1, 0)
local FIST = { V(0, -1, 0), V(0, 0, -1) } -- кулак короля как вылеплен: костяшки в снегу
local function actor(rig, soft, o)
	local A = { rig = rig, doll = Puppet.new(rig, soft, { "ArmL", "ArmR", "LegL", "LegR" }), o = o, limbs = { ArmL = {}, ArmR = {}, LegL = {}, LegR = {} }, plants = { ArmL = {}, ArmR = {}, LegL = {}, LegR = {} },
		tr = { hips = {}, turn = {}, chest = {}, head = {}, jaw = {}, curl = { { 0, 0, 0 } }, shake = { { 0, 0 } }, stern = { { 0, 1 } }, happy = { { 0, 0 } }, lid = { { 0, 0 } }, eye = { { 0, 0 } } } }
	function A.key(name, list) for _, k in list do table.insert(A.tr[name], k) end table.sort(A.tr[name], function(a, b) return a[1] < b[1] end) end
	-- Точка кисти или стопы. where: "g" сцена, "b" от таза, "c" от груди, функция от времени: своя опора. x наружу, z вперёд.
	function A.limb(name, side, t, where, x, y, z, aim, snap)
		local flip = V(side, 1, 1)
		local k = { t, where, if where == "b" or where == "c" then V(x * side, y, -z) else V(x, y, z), aim[1] * flip, aim[2] * flip, snap = snap }
		table.insert(A.limbs[name .. (if side > 0 then "R" else "L")], k)
		return k
	end
	-- Упор с t0 до t1 в точке x, z. aim: направления в осях тела на миг касания. off: как отрывается.
	function A.plant(name, side, t0, t1, x, z, aim, lift, out)
		aim = aim or (if name == "Arm" then o.flat else { FORE, UP })
		if out then local c = CFrame.Angles(0, rad(-out), 0) aim = { c * aim[1], c * aim[2] } end
		local list = A.plants[name .. (if side > 0 then "R" else "L")]
		local a = A.limb(name, side, t0, "g", x, 0, z, aim, true)
		local b = A.limb(name, side, t1, "g", x, 0, z, aim)
		a.yawAt, b.yawAt = t0, t0
		local was = list[#list]
		if was and lift ~= false then -- перенос дугой: пятка вверх, стопа свисает, приходит плашмя
			local gap = t0 - was.t1
			lift = lift or math.min(7, 2 + (V(x, 0, z) - V(was.x, 0, was.z)).Magnitude * 0.18)
			local toe = if name == "Leg" then { V(0, -0.55, -0.83), V(0, 0.83, -0.55) } else (o.hang or aim)
			local m = A.limb(name, side, was.t1 + gap * 0.42, "g", was.x + (x - was.x) * 0.4, lift, was.z + (z - was.z) * 0.4, toe)
			m.yawAt = was.t1 + gap * 0.42
			local n = A.limb(name, side, was.t1 + gap * 0.8, "g", was.x + (x - was.x) * 0.9, lift * 0.62, was.z + (z - was.z) * 0.9, aim)
			n.yawAt = t0
		end
		table.insert(list, { t0 = t0, t1 = t1, x = x, z = z })
	end
	function A.done() for _, l in A.limbs do table.sort(l, function(a, b) return a[1] < b[1] end) end end
	return A
end
local slip = {} -- самый большой отрыв лапы от своего упора за сцену
local function grip(A, name, t, heading, chest)
	local keys, tip = A.limbs[name], A.o.tip[string.sub(name, 1, 3)]
	local function flat(k)
		if not k then return nil end
		if k.world then return k.world end
		local base
		if k[2] == "g" then
			local _, yaw = Puppet.at(A.tr.turn, k.yawAt or k[1])
			base = at(k[3].X, k[3].Y, k[3].Z) * CFrame.Angles(0, rad(yaw), 0)
		elseif k[2] == "b" then base = heading * CFrame.new(k[3]) elseif k[2] == "c" then base = chest * CFrame.new(k[3]) else base = k[2](t) * CFrame.new(k[3]) end
		local p, a, b = base.Position, base:VectorToWorldSpace(k[4]), base:VectorToWorldSpace(k[5])
		local out = { k[1], p.X, p.Y, p.Z, a.X, a.Y, a.Z, b.X, b.Y, b.Z, snap = k.snap }
		if k[2] == "g" then k.world = out end
		return out
	end
	local n = #keys
	if n == 1 then keys[2] = table.clone(keys[1]) keys[2][1] += 0.01 n = 2 end
	local i = if t <= keys[1][1] then 1 elseif t >= keys[n][1] then n - 1 else Puppet.find(keys, t)
	local a, b, c, d = flat(keys[i - 1]), flat(keys[i]), flat(keys[i + 1]), flat(keys[i + 2])
	t = clamp(t, keys[1][1], keys[n][1])
	local v = {}
	for k = 2, 10 do v[k] = Puppet.curve(t, a, b, c, d, k) end
	local toe = V(v[5], v[6], v[7]).Unit
	local p = V(v[2], v[3], v[4])
	local z = (at(0, 0, 0):PointToObjectSpace(p)).Z
	local road = at(0, 0, -z).Position.Y
	p += V(0, math.max(0, road - p.Y - math.min(0, toe.Y) * tip), 0)
	return toe, V(v[8], v[9], v[10]).Unit, p
end
local function act(A, t, dt)
	local d, tr, o, P = A.doll, A.tr, A.o, Puppet.at
	local pitch, yaw, roll = P(tr.turn, t)
	local x, y, z = P(tr.hips, t)
	local k = P(tr.shake, t) -- дрожь: быстрая, всем телом, у каждой части своя фаза
	local function q(f, ph) return sin(t * f + ph) * k end
	local heading = at(x + 0.16 * q(83, 1), y + 0.1 * q(97, 0), z) * CFrame.Angles(0, rad(yaw), 0)
	local flatly = at(x, y, z)
	Puppet.start(d, heading * E(pitch + 0.8 * q(71, 2), 0, roll + 1.6 * q(89, 0)), dt)
	local cp, cy, cr = P(tr.chest, t)
	local chest = Puppet.put(d, "Chest", E(cp + 1.0 * q(79, 4), cy + 1.8 * q(91, 1), cr))
	local hp, hy, hr = P(tr.head, t)
	local look0 = chest.Rotation:Inverse() * flatly.Rotation * E(hp + 1.6 * q(88, 3), hy + 2.4 * q(101, 5), hr + 2 * q(93, 0))
	local look = if A.tuck then look0:Lerp(E(18, 0, 0), A.tuck(t)) else look0
	local neck = CFrame.identity:Lerp(look, o.neck)
	Puppet.put(d, "Neck", neck)
	Puppet.put(d, "Head", neck:Inverse() * look)
	for name, side in { L = -1, R = 1 } do
		local toe, palm, p = grip(A, "Arm" .. name, t, heading, chest)
		local goal = Puppet.palm(toe, palm) + p
		local pole = (A.pole and A.pole(name, t)) or V(0.75 * side, -0.4, 0.6)
		Puppet.reach(d, "Arm" .. name, goal * CFrame.new(-o.hand * V(side, 1, 1)), chest:VectorToWorldSpace(pole), o.shrug)
		local where = "Arm" .. name
		local far = ((d.at[where .. "3"] * (o.hand * V(side, 1, 1))) - p).Magnitude
		for _, h in A.plants[where] do if t > h.t0 and t < h.t1 and far > (slip[A.rig.id .. where] or { 0.25 })[1] then slip[A.rig.id .. where] = { far, t } end end
		toe, palm, p = grip(A, "Leg" .. name, t, heading, chest)
		where = "Leg" .. name
		goal = Puppet.palm(-palm, toe) + p
		Puppet.reach(d, where, goal * CFrame.new(-o.foot * V(side, 1, 1)), heading:VectorToWorldSpace(V(0.4 * side, 0, -1)), 0)
		far = ((d.at[where .. "3"] * (o.foot * V(side, 1, 1))) - p).Magnitude
		for _, h in A.plants[where] do if t > h.t0 and t < h.t1 and far > (slip[A.rig.id .. where] or { 0.25 })[1] then slip[A.rig.id .. where] = { far, t } end end
	end
	Puppet.put(d, "Jaw", E(P(tr.jaw, t) + 1.2 * q(110, 0), 0, 0))
end

---------- король
local brute = Rig.new("yeti_king", Rig.heightFor("yeti_king", 30), nil, "normal", "yeti_king")
local K = brute.scale -- 1.89: корона добавляет к росту 30 ещё двенадцать
local king = actor(brute, {
	Beard = { V(0, -4, -1), 1.9, 0.28, 26, 0.35 }, CapeL = { V(-0.3, -4, 2), 1.8, 0.3, 24, 0.3 }, CapeR = { V(0.3, -4, 2), 1.8, 0.3, 24, 0.3 },
}, { flat = FIST, neck = 0.45, hand = V(-0.35, -2.48, -1.2) * K, foot = V(0.1, -1.3, -2.6) * K, tip = { Arm = 0, Leg = 1.3 * K }, shrug = 3 })

---------- Бо
local FLAT, OPEN = { V(0, 0, -1), V(0, -1, 0) }, { V(0.75, 0.65, -0.1), V(0, 0.1, -1) }
local COCK, SLAP, ACROSS = { V(0.35, 0.9, 0.35), V(0, 0.35, -1) }, { V(0.45, 0.85, -0.1), V(-0.4, -0.3, -0.85) }, { V(-0.8, -0.1, -0.6), V(-0.45, -0.3, 0.85) }
local HANG, SWING, LEAD, REACH = { V(0.1, -1, -0.15), V(-0.5, 0, -0.8) }, { V(-0.45, -0.85, 0.15), V(0, -0.15, 1) }, { V(0.3, -0.3, -1), V(0, -1, 0.3) }, { V(0, 0.25, -1), V(0, -1, -0.25) }
local WAVE, TRAIL, FOLD = { V(0.15, 1, 0), V(0, 0, -1) }, { V(0, -1, 0.35), V(0, -0.35, 1) }, { V(-0.8, 0.5, -0.3), V(-0.3, 0, 1) }
local TALL = 60 -- в игре 48: в ролике он крупнее, чтобы король рядом с ним был мал
local B = TALL / 48
local whole = BoT.new(TALL) whole.stage = true
local bo = actor(whole.rig, {
	Beard = { V(0, -1.9, 0.6), 1.5, 0.3, 26, 0.4 }, Mane = { V(0, -2.6, 1.6), 1.7, 0.35, 14, 0.25 }, Belly = { V(0, -1, -3.2), 2.1, 0.26, 7, 0.16 }, CapeL = { V(-0.6, -4, 0.8), 1.5, 0.32, 18, 0.28 }, CapeR = { V(0.6, -4, 0.8), 1.5, 0.32, 18, 0.28 },
}, { flat = FLAT, neck = 0.42, hand = V(0.6, -6, -4.1) * B, foot = V(1.3, -3.1, -4.5) * B, tip = { Arm = 6.3 * B, Leg = 4.7 * B }, shrug = 3.5 * B, hang = TRAIL })
local function face(A, t)
	local d, P, tr = A.doll, Puppet.at, A.tr
	whole.stern, whole.happy = P(tr.stern, t), P(tr.happy, t)
	local lid, eye = P(tr.lid, t), P(tr.eye, t)
	local right, left = P(tr.curl, t)
	for name, side in { L = -1, R = 1 } do
		Puppet.put(d, "Lid" .. name, CFrame.Angles(-rad(lid), 0, 0)) Puppet.put(d, "Low" .. name, CFrame.Angles(rad(lid * 0.8), 0, 0)) Puppet.put(d, "Eye" .. name, CFrame.Angles(0, rad(eye), 0))
		local curl, palm = if side > 0 then right else left, d.at["Arm" .. name .. "3"]
		local spot = palm * (A.o.hand * V(side, 1, 1))
		local high = spot.Y - at(0, 0, -at(0, 0, 0):PointToObjectSpace(spot).Z).Position.Y
		local flat = clamp((-palm.LookVector.Y - 0.25) / 0.35, 0, 1) * clamp((10 - high) / 4, 0, 1) -- на земле ладонь плоская
		Puppet.put(d, "Fingers" .. name, CFrame.Angles(rad(curl + (-30 - curl) * flat), 0, 0))
		Puppet.put(d, "Fingers" .. name .. "2", CFrame.Angles(rad(curl * 1.2 + (-20 - curl * 1.2) * flat), 0, 0))
		Puppet.put(d, "Thumb" .. name, CFrame.Angles(rad(curl * 0.5 + (-38 - curl * 0.5) * flat), 0, 0))
	end
end

---------- снег
local drift = DriftT.new(Rig.root, Zones.list[1].ground)
local function ring(x, z, r, n, each) DriftT.ring(drift, at(x, 0.1, z), r, n, each) end
local function lumps(x, y, z, v, wide, n, size) DriftT.throw(drift, at(x, y, z).Position, v, wide, n, size, at(0, 0, z).Position.Y) end
local function puff(kind, x, y, z, n) DriftT.puff(drift, kind, at(x, y, z), n) end
local function thud(power) -- далёкий шаг: снег вокруг саней подпрыгивает
	for i = 1, 14 do
		local x, z = rnd:NextNumber(-22, 22), rnd:NextNumber(-30, 26)
		puff("dust", x, 0.2, z, 5)
		lumps(x, 0.1, z, V(0, 13 * power + rnd:NextNumber(0, 6), 0), 5, 2, 0.7)
	end
end

---------- сцена
local S = { len = 1, hop = {}, pitch = nil, cower = 1, away = 0, ev = {}, seen = true }
local function shed(n) for _, b in { "BunchA", "BunchB", "BunchC" } do DriftT.puff(drift, "leaf", whole.tree:node(b), n) DriftT.puff(drift, "berry", whole.tree:node(b), math.ceil(n / 2)) end end
local function dandruff(n, lump) for _, b in { "SnowL", "SnowR" } do local c = whole.rig:node(b) * CFrame.new(0, 5, 0) DriftT.puff(drift, "dust", c, n) if lump then DriftT.throw(drift, c.Position, V(0, 9, 0), 30, lump, 1.5, at(0, 0, 0).Position.Y, true) end end end
WS.CurrentCamera.CFrame = CFrame.lookAt(at(-60, 30, 0).Position, at(0, 10, 0).Position)
local KEEP = {}
for _, p in crew.pets do KEEP[p] = p.ahead end
local SCENE = {}
-- Поимка и озноб: удар лап, пасть над игроком, два далёких шага, тень, взгляд вверх, «показалось», взгляд снова.
local RAISED, CLAW = { V(0.25, 0.9, -0.3), V(0, 0.3, -1) }, { V(0, -0.95, -0.3), V(0, 0.3, -0.95) }
function SCENE.catch()
	S.len, S.cower = 3.5, 1
	king.key("hips", { { 0, 0, 27, -38 }, { 0.12, 0, 21, -32 }, { 0.24, 0, 12, -28.5 }, { 0.32, 0, 9.6, -28.5 }, { 0.5, 0, 10.4, -27 }, { 0.66, 0, 9.4, -25.4 }, { 1.2, 0, 8, -23.2 }, { 1.25, 0, 8, -23.2 }, { 1.31, 0, 8.7, -23.3 }, { 1.4, 0, 8.1, -23.2 }, { 1.64, 0, 8.1, -23.2 }, { 1.7, 0, 9.1, -23.5 }, { 1.82, 0, 8.3, -23.4 }, { 2.0, 0, 8.3, -23.4 }, { 2.4, 0, 9.2, -24 }, { 2.62, 0, 9, -23.9 }, { 2.84, 0, 9, -23.9 }, { 2.96, 0, 10.4, -26.2 }, { 3.1, 0, 9.8, -25.8 }, { 3.5, 0, 9.8, -25.8 } })
	king.key("turn", { { 0, -18, 0, 0 }, { 0.12, 0, 0, 0 }, { 0.25, 14, 0, 0 }, { 0.36, 8, 0, 0 }, { 0.52, 5, 0, 0 }, { 1.2, 9, 0, 2 }, { 2.0, 9, 0, 2 }, { 2.4, 3, 0, 0 }, { 2.62, 3, 0, 0 }, { 2.84, 3, 0, 0 }, { 2.97, -8, 0, 0 }, { 3.12, -5, 0, 0 } })
	king.key("chest", { { 0, -22, 0, 0 }, { 0.14, -8, 0, 0 }, { 0.27, 8, 0, 0 }, { 0.42, -2, 0, 0 }, { 0.62, 5, 0, 0 }, { 1.2, 9, 0, 0 }, { 2.02, 8, 0, 0 }, { 2.42, -4, 0, 0 }, { 2.63, 0, 0, 0 }, { 2.84, 0, 0, 0 }, { 2.98, -14, 0, 0 }, { 3.14, -10, 0, 0 } })
	king.key("head", { { 0, 4, 0, 0 }, { 0.2, 4, 0, 0 }, { 0.32, 4, 0, 0 }, { 0.48, -4, 0, 0 }, { 0.68, 14, 0, 3 }, { 1.2, 30, 0, 5 }, { 1.25, 30, 0, 5 }, { 1.3, 24, 0, 4 }, { 1.64, 24, 0, 4 }, { 1.69, 16, 0, 2 }, { 1.98, 15, 0, 1 }, { 2.16, 2, 0, 0 }, { 2.24, 0, 0, 0 }, { 2.42, -24, 0, 0 }, { 2.5, -25, 0, 0 }, { 2.63, 3, -12, 6 }, { 2.82, 4, -14, 8 }, { 2.94, -30, 0, 0 }, { 3.04, -24, 0, 0 }, { 3.5, -26, 0, 0 } })
	king.key("jaw", { { 0, 24 }, { 0.2, 28 }, { 0.34, 12 }, { 0.56, 40 }, { 1.2, 36 }, { 1.64, 34 }, { 1.72, 28 }, { 2.0, 24 }, { 2.42, 15 }, { 2.6, 10 }, { 2.84, 12 }, { 2.92, 22 }, { 2.985, -14 }, { 3.03, -9 }, { 3.06, -13 }, { 3.2, -12 }, { 3.26, -3 }, { 3.33, -14 }, { 3.5, -12 } })
	king.key("shake", { { 2.95, 0 }, { 3.02, 0.9 }, { 3.5, 0.9 } })
	for side = -1, 1, 2 do
		king.limb("Arm", side, 0, "c", 12, 17, 2, RAISED)
		king.limb("Arm", side, 0.12, "c", 12, 15, 9, RAISED)
		king.limb("Leg", side, 0, "b", 6, -11, -8, { V(0, -0.6, -0.8), V(0, 0.8, -0.6) })
		king.limb("Leg", side, 0.14, "b", 6, -11, 1, { FORE, UP })
		king.plant("Leg", side, 0.24, 3.6, 6.6 * side, -25 + side, nil, nil, 12 * side)
	end
	king.plant("Arm", -1, 0.24, 2.86, -10.5, -10)
	king.plant("Arm", -1, 3.0, 3.6, -10.5, -14)
	local sled = function() return crew.frame end
	king.limb("Arm", 1, 0.25, sled, 1.6, 4.4, 4.6, FIST, true)
	king.limb("Arm", 1, 2.86, sled, 1.6, 4.4, 4.6, FIST)
	king.limb("Arm", 1, 2.95, "g", 9, 12, -8, CLAW)
	king.limb("Arm", 1, 3.06, "g", 9.5, 10.5, -12, CLAW)
	king.limb("Arm", 1, 3.6, "g", 9.5, 10.5, -12, CLAW)
	-- Бо в это время летит высоко впереди, вне кадра: тень от него настоящая.
	bo.key("hips", { { 0, 26, 62, 250 }, { 1.15, 26, 62, 250 }, { 1.95, 26, 62, 96 }, { 2.5, 25, 61, 84 }, { 3.6, 24, 60, 80 } })
	bo.key("turn", { { 0, 10, 180, 0 } }) bo.key("chest", { { 0, 0, 0, 0 } }) bo.key("head", { { 0, 20, 180, 0 } }) bo.key("jaw", { { 0, 10 } })
	for side = -1, 1, 2 do
		bo.limb("Arm", side, 0, "c", 32, 18, 0, OPEN)
		bo.limb("Leg", side, 0, "b", 10, -13, -2, { V(0, -0.5, -0.86), V(0, 0.86, -0.5) })
	end
	S.pitch = { { 0, 0 }, { 0.24, 0 }, { 0.3, 0.12 }, { 0.38, 0.05 }, { 0.5, 0.08 }, { 2.88, 0.08 }, { 2.95, -0.03 }, { 3.05, 0.02 }, { 3.15, 0 } }
	S.hop = { { 0.25, 0.8, 0.2 }, { 1.25, 1.0, 0.18 }, { 1.64, 1.5, 0.2 } }
	S.ev = { { 0.25, function() ring(0, -16, 12, 16, 3) lumps(-10, 1, -10, V(0, 26, 0), 50, 14, 1.8) lumps(8, 1, -18, V(0, 24, 0), 46, 10, 1.6) end }, { 1.25, function() thud(0.8) end }, { 1.64, function() thud(1.25) end } }
	return S
end
-- Приземление: Бо падает из солнца, встаёт над санями, король отлетает от волны, рёв.
function SCENE.land()
	S.len, S.cower = 2.2, 1
	local L = 0.5
	local hips = {}
	for i = 0, 8 do local u = i / 8 local k = { L * u, 44 * (1 - u), 84 * (1 - u) ^ 1.15 + 15.5 * u, 62 * (1 - u) + 8 * u } -- летит прямо из солнца
		table.insert(hips, k) end
	bo.key("hips", hips)
	bo.key("hips", { { L + 0.1, 0, 9.4, 5.5 }, { L + 0.2, 0, 9.2, 4.5 }, { L + 0.42, 0, 15.8, 5.5 }, { L + 0.55, 0, 15.2, 1.5 }, { L + 1.7, 0, 14.6, -0.5 } })
	bo.key("turn", { { 0, -14, 180, 0 }, { L - 0.12, 0, 180, 0 }, { L, 24, 180, 0 }, { L + 0.12, 46, 180, 0 }, { L + 0.22, 44, 180, 0 }, { L + 0.4, 4, 180, 0 }, { L + 0.56, 20, 180, 0 }, { L + 1.7, 24, 180, 0 } })
	bo.key("chest", { { 0, -14, 0, 0 }, { L, 6, 0, 0 }, { L + 0.14, 22, 0, 0 }, { L + 0.25, 18, 0, 0 }, { L + 0.42, -18, 0, 0 }, { L + 0.58, 14, 0, 0 }, { L + 1.7, 12, 0, 0 } })
	bo.key("head", { { 0, 34, 180, 0 }, { L, 22, 180, 0 }, { L + 0.16, 30, 180, 0 }, { L + 0.42, -24, 180, 0 }, { L + 0.58, 4, 166, 0 }, { L + 0.7, -4, 152, -6 }, { L + 0.84, 2, 166, 5 }, { L + 0.98, -4, 152, -6 }, { L + 1.12, 2, 164, 4 }, { L + 1.7, 2, 164, 0 } })
	bo.key("jaw", { { 0, 18 }, { L + 0.1, 4 }, { L + 0.4, 10 }, { L + 0.58, 34 }, { L + 0.72, 30 }, { L + 0.86, 34 }, { L + 1.3, 32 }, { L + 1.7, 18 } })
	bo.key("shake", { { 0, 0 }, { L + 0.56, 0 }, { L + 0.62, 0.5 }, { L + 1.4, 0.5 } })
	for side = -1, 1, 2 do -- у Бо право это минус x
		bo.limb("Leg", side, 0, "b", 9, -12, -7, { V(0, -0.7, -0.7), V(0, 0.7, -0.7) })
		bo.limb("Leg", side, L - 0.12, "b", 12, -13, 3, { V(0, 0.2, -1), V(0, 1, 0.2) })
		bo.plant("Leg", side, L, 3, -13.5 * side, 1.5, nil, nil, 16 * side)
		bo.limb("Arm", side, 0, "c", 27, 15, -3, OPEN)
		bo.limb("Arm", side, L - 0.14, "c", 26, 17, 4, OPEN)
		bo.plant("Arm", side, L + 0.06, L + 0.24, -21 * side, -13)
		bo.limb("Arm", side, L + 0.42, "c", 27, 6, 0, HANG)
		bo.limb("Arm", side, L + 0.6, "c", 28, 10, 8, OPEN)
		bo.limb("Arm", side, L + 1.7, "c", 28, 8, 9, OPEN)
	end
	king.key("hips", { { 0, 0, 9.8, -28 }, { 0.3, 0, 7.6, -29 }, { L - 0.1, 0, 8.6, -31 }, { L + 0.08, 0, 16, -44 }, { L + 0.26, 0, 8, -55 }, { L + 0.4, 0, 7.4, -57 }, { L + 0.6, 7, 7.6, -57.6 }, { L + 1.4, 12, 7, -65 }, { L + 1.7, 12, 7.2, -66 } })
	king.key("turn", { { 0, -6, 0, 0 }, { 0.36, 4, 0, 0 }, { L + 0.03, 6, 0, 0 }, { L + 0.16, -22, 0, 0 }, { L + 0.34, 6, 0, 0 }, { L + 0.5, 12, 0, 0 }, { L + 0.66, 8, 0, 0 }, { L + 1.5, 11, 0, 0 } })
	king.key("chest", { { 0, -10, 0, 0 }, { L, -4, 0, 0 }, { L + 0.18, -14, 0, 0 }, { L + 0.36, 14, 0, 0 }, { L + 0.52, 12, 0, 0 }, { L + 0.68, 6, 8, 0 }, { L + 1.5, 9, 10, 0 } })
	king.key("head", { { 0, -28, 0, 0 }, { 0.36, -18, 0, 0 }, { L, -6, 0, 0 }, { L + 0.2, 6, 0, 0 }, { L + 0.4, 20, 0, 0 }, { L + 0.52, 8, 0, 0 }, { L + 0.7, -8, 26, 8 }, { L + 1.5, -4, 34, 12 } })
	king.key("jaw", { { 0, -2 }, { L, 2 }, { L + 0.16, 24 }, { L + 0.4, 6 }, { L + 0.7, 16 }, { L + 1.5, 10 } })
	king.key("shake", { { 0, 0.7 }, { L + 0.02, 0.2 }, { L + 0.6, 0.2 }, { L + 0.75, 1 }, { L + 1.6, 1 } })
	for side = -1, 1, 2 do
		king.plant("Leg", side, -1, L - 0.09, 6.6 * side, -29 + side, nil, nil, 12 * side)
		king.limb("Leg", side, L + 0.08, "b", 7, -11, 6, { V(0, 0.3, -1), V(0, 1, 0.3) })
		king.limb("Leg", side, L + 0.25, "g", 7.5 * side, 0, -53, { FORE, UP }, true)
		king.limb("Leg", side, L + 0.6, "g", 5 + 7.5 * side, 0, -55, { FORE, UP })
		king.limb("Leg", side, L + 1.45, "g", 11 + 7.5 * side, 0, -63, { FORE, UP })
		king.limb("Leg", side, L + 1.7, "g", 12 + 7.5 * side, 0, -64, { FORE, UP })
		king.plant("Arm", side, -1, L - 0.1, 10.5 * side, -15)
		king.limb("Arm", side, L + 0.06, "c", 14, 8, 9, RAISED)
		king.limb("Arm", side, L + 0.27, "g", 11 * side, 0, -43, FIST, true)
		king.limb("Arm", side, L + 0.5, "g", 11 * side, 0, -45, FIST)
		king.limb("Arm", side, L + 0.74, "c", if side > 0 then 6 else 11, 4, 16, { V(-0.5, 0.8, -0.2), V(0, 0.2, 1) })
		king.limb("Arm", side, L + 1.7, "c", if side > 0 then 6 else 11, 3, 15, { V(-0.5, 0.8, -0.2), V(0, 0.2, 1) })
	end
	S.fly = 0
	S.pitch = { { 0, 0 }, { L, 0 }, { L + 0.06, -0.1 }, { L + 0.16, 0.08 }, { L + 0.3, -0.03 }, { L + 0.45, 0 } }
	S.hop = { { L, 3.2, 0.3 }, { L + 0.3, 0.8, 0.18 } }
	S.ev = {
		{ L, function() ring(0, 2, 16, 26, 4) ring(0, 2, 26, 22, 3) for side = -1, 1, 2 do lumps(13 * side, 1, 0, V(16 * side, 42, 0), 70, 13, 2.4) end dandruff(26, 5) shed(8) end },
		{ L + 0.06, function() for side = -1, 1, 2 do ring(21 * side, -13, 5, 10, 3) lumps(21 * side, 1, -13, V(10 * side, 30, -14), 50, 7, 1.8) end end },
		{ L + 0.27, function() ring(0, -48, 9, 12, 2) end },
	}
	S.each = function(t)
		if t > L + 0.56 and t < L + 1.35 then -- рёв гонит по дороге снег
			for _ = 1, 3 do local x = rnd:NextNumber(-13, 13) DriftT.puff(drift, "puff", at(x, rnd:NextNumber(0.5, 5), -16) * CFrame.Angles(0, pi, 0) * CFrame.Angles(-pi / 2, 0, 0), 1) end
			for side = -1, 1, 2 do puff("puff", 7.5 * side, 0.4, king.rig:node("LegL3").Position.Z * 0 - 40 - 9 * (t - L - 0.56) / 0.8, 1) end
		end
	end
	return S
end
-- Удар: шаг вперёд, замах всем корпусом, ладонь, король кувырком; садится, видит Бо, дрожит, буксует, удирает.
function SCENE.hit()
	S.len, S.cower, S.fly = 3.2, 1, 0
	local H, R = 0.6, 0.69 -- касание и миг, когда король отлетает
	bo.key("hips", { { 0, 0, 14.5, 0 }, { 0.14, -3, 13, 1 }, { 0.36, -5, 14.4, -4 }, { 0.5, -6, 13, -4 }, { H, -3, 13.4, -9 }, { R, -1, 13.4, -13 }, { 0.86, 4, 13, -19 }, { 1.12, 3, 14.6, -28 }, { 1.45, 3, 15, -46 }, { 1.8, 8, 17, -56 }, { 1.97, 9, 12.6, -60 }, { 2.14, 9, 14, -60 }, { 2.45, 4, 16.6, -78 }, { 2.62, 2, 12.6, -82 }, { 2.8, 2, 14.6, -82 }, { 3.2, 2, 14.8, -82 } })
	bo.key("turn", { { 0, 30, 180, 0 }, { 0.16, 20, 176, 3 }, { 0.36, 12, 160, 5 }, { 0.5, 14, 156, 6 }, { H, 24, 176, -4 }, { R, 28, 182, -5 }, { 0.92, 28, 198, -6 }, { 1.2, 20, 190, 0 }, { 1.8, 10, 178, 2 }, { 1.98, 32, 180, 0 }, { 2.4, 12, 180, 0 }, { 2.62, 32, 180, 0 }, { 2.85, 24, 180, 0 }, { 3.2, 20, 180, 0 } })
	bo.key("chest", { { 0, 8, 0, 0 }, { 0.18, 2, -14, 0 }, { 0.4, -8, -34, 0 }, { 0.5, -6, -38, 0 }, { H, 12, -4, 0 }, { R, 14, 6, 0 }, { 0.92, 14, 32, 0 }, { 1.25, 6, 8, 0 }, { 1.8, -8, 0, 0 }, { 2.0, 16, 0, 0 }, { 2.25, 6, 0, 0 }, { 3.2, 6, 0, 0 } })
	bo.key("head", { { 0, 12, 180, 0 }, { 0.36, 12, 176, 4 }, { H, 16, 180, -4 }, { 0.92, 8, 184, 0 }, { 1.4, 4, 180, 0 }, { 2.0, 16, 180, 0 }, { 3.2, 6, 180, 0 } })
	bo.key("jaw", { { 0, 6 }, { 0.36, 10 }, { 0.5, 4 }, { H, 26 }, { 0.9, 16 }, { 1.2, 4 }, { 1.9, 8 }, { 2.02, 32 }, { 2.7, 26 }, { 3.0, 4 } })
	bo.plant("Leg", 1, -1, 0.5, -13.5, 1.5, nil, nil, 16)
	bo.plant("Leg", -1, -1, 0.1, 13.5, 1.5, nil, nil, -16)
	bo.plant("Leg", -1, 0.36, 1.2, 13, -20, nil, 6, -10)
	bo.plant("Leg", 1, 1.06, 2.2, -6, -54, nil, 8, 10)
	bo.plant("Leg", 1, 2.6, 9, -14, -96, nil, 13, 10)
	bo.plant("Leg", -1, 1.95, 9, 22, -70, nil, 15, -10)
	-- правая: замах назад, ладонь по дуге, провожает короля, уходит накрест
	bo.limb("Arm", 1, 0, "c", 28, 6, 6, HANG) bo.limb("Arm", 1, 0.2, "c", 32, 14, -4, COCK) bo.limb("Arm", 1, 0.4, "c", 31, 23, -9, COCK) bo.limb("Arm", 1, 0.5, "c", 30, 25, -11, COCK)
	bo.limb("Arm", 1, 0.555, "c", 33, 12, 8, SLAP)
	bo.limb("Arm", 1, H, "g", -14, 20, -46, SLAP) bo.limb("Arm", 1, R, "g", -8, 20, -51, SLAP)
	bo.limb("Arm", 1, 0.82, "c", 8, 4, 29, ACROSS) bo.limb("Arm", 1, 1.0, "c", -10, 6, 22, ACROSS) bo.limb("Arm", 1, 1.35, "c", 24, -10, 8, HANG)
	bo.limb("Arm", 1, 1.8, "c", 27, 9, -4, OPEN) bo.limb("Arm", 1, 2.02, "c", 26, -8, 12, OPEN) bo.limb("Arm", 1, 3.2, "c", 26, -6, 10, OPEN)
	bo.limb("Arm", -1, 0, "c", 28, 6, 6, HANG) bo.limb("Arm", -1, 0.4, "c", 25, -2, 15, LEAD) bo.limb("Arm", -1, H, "c", 28, -4, -6, HANG) bo.limb("Arm", -1, 0.95, "c", 28, -2, -12, HANG) bo.limb("Arm", -1, 1.4, "c", 25, -12, 6, HANG)
	bo.limb("Arm", -1, 1.8, "c", 27, 9, -4, OPEN) bo.limb("Arm", -1, 2.02, "c", 26, -8, 12, OPEN) bo.limb("Arm", -1, 3.2, "c", 26, -6, 10, OPEN)
	-- король
	local stop = -108
	king.key("hips", { { 0, 0, 8.6, -57 }, { 0.4, 0, 7.6, -60 }, { H, 0, 8, -61 }, { R, 1.4, 9.5, -64.5 }, { 0.78, 2.6, 17.5, -71 }, { 0.96, 4.5, 26.5, -84 }, { 1.12, 6, 22, -93 }, { 1.24, 6.8, 11, -102 }, { 1.34, 7, 8.4, -106 }, { 1.52, 7, 9.2, stop }, { 1.6, 7, 9, stop }, { 1.97, 7, 9, stop }, { 2.06, 7, 15, stop - 1 }, { 2.18, 6, 12, stop - 2 }, { 2.26, 6, 8.6, stop - 2 }, { 2.36, 6, 9.8, stop - 2.4 }, { 2.46, 6, 8.8, stop - 3 }, { 2.56, 6, 9.4, stop - 5 }, { 2.7, 5, 11, stop - 15 }, { 2.9, 3, 10, stop - 36 }, { 3.2, 0, 11, stop - 70 } })
	king.key("turn", { { 0, -6, 0, 0 }, { 0.4, -14, 4, 0 }, { H, -10, 4, 0 }, { R, -24, -10, -10 }, { 0.8, -100, -8, -10 }, { 0.96, -205, -4, -6 }, { 1.12, -310, 0, 0 }, { 1.24, -388, 16, 0 }, { 1.36, -400, 26, 4 }, { 1.52, -396, 28, 0 }, { 1.97, -396, 28, 0 }, { 2.06, -372, 70, 0 }, { 2.18, -356, 150, 0 }, { 2.28, -352, 184, 0 }, { 2.5, -350, 178, 0 }, { 2.7, -368, 180, 0 }, { 2.82, -350, 180, 0 }, { 2.98, -370, 180, 0 }, { 3.2, -352, 180, 0 } })
	king.key("chest", { { 0, -8, 0, 0 }, { 0.4, -14, 0, 0 }, { H, -6, 0, 0 }, { R, 20, 22, 0 }, { 0.9, 34, 8, 0 }, { 1.12, 34, 0, 0 }, { 1.26, 6, 0, 0 }, { 1.36, 26, 0, 0 }, { 1.54, 10, 0, 0 }, { 1.66, -6, 0, 0 }, { 1.97, -10, 0, 0 }, { 2.1, 0, 20, 0 }, { 2.28, 6, 0, 0 }, { 2.6, 4, 0, 0 }, { 2.72, -10, 0, 0 }, { 2.86, 12, 0, 0 }, { 3.0, -10, 0, 0 }, { 3.2, 8, 0, 0 } })
	king.key("jaw", { { 0, 8 }, { 0.4, 14 }, { H, 6 }, { R, 30 }, { 1.2, 26 }, { 1.34, 4 }, { 1.6, 8 }, { 1.68, 26 }, { 1.95, 20 }, { 2.05, 34 }, { 2.6, 28 }, { 3.2, 30 } })
	-- голова держит взгляд сама, кроме полёта, где её крутит вместе с телом (o.tuck ниже)
	king.key("head", { { 0, -12, 14, 8 }, { 0.4, -22, 8, 6 }, { H, -16, 26, 6 }, { R, 0, 40, -20 }, { 1.26, 10, 0, 0 }, { 1.36, 26, 0, 6 }, { 1.44, 14, -24, 0 }, { 1.52, 14, 22, 0 }, { 1.6, 6, -6, 0 }, { 1.67, -14, 24, 0 }, { 1.97, -12, 26, 0 }, { 2.08, -14, 20, 0 }, { 2.2, -4, 70, 0 }, { 2.3, 4, 116, 0 }, { 2.44, 2, 112, 0 }, { 2.54, 4, 176, 0 }, { 2.66, 4, 176, 0 }, { 2.78, -2, 116, 0 }, { 3.0, -2, 112, 0 }, { 3.12, 4, 170, 0 } })
	king.tuck = function(t) return ease((t - H) / 0.12) * (1 - ease((t - 1.12) / 0.14)) end
	king.key("shake", { { 0, 0.8 }, { H - 0.02, 1 }, { H + 0.02, 2.2 }, { R, 1.6 }, { 0.8, 0 }, { 1.62, 0 }, { 1.72, 2 }, { 2.0, 2.2 }, { 2.1, 0.4 }, { 3.2, 0.4 } })
	for side = -1, 1, 2 do
		king.plant("Leg", side, -1, H + 0.03, 7.5 * side, -59, nil, nil, 10 * side)
		king.limb("Leg", side, 0.8, "b", 9, -9, 4, { V(0.2, 0, -1), V(0, 1, 0) })
		king.limb("Leg", side, 0.98, "b", 11, -9, -5, { V(0.2, -0.5, -1), V(0, 1, -0.5) })
		king.limb("Leg", side, 1.14, "b", 9, -8, 5, { V(0.2, 0, -1), V(0, 1, 0) })
		-- сидит: ноги вперёд, пятки в снег
		king.limb("Leg", side, 1.27, "g", 7 + 9 * side, 1, stop + 16, { V(0.25, 0.8, -0.6), V(0, 0.6, 0.8) }, true)
		king.limb("Leg", side, 1.42, "g", 7 + 9 * side, 1, stop + 13, { V(0.25, 0.8, -0.6), V(0, 0.6, 0.8) }, true)
		king.limb("Leg", side, 1.97, "g", 7 + 9 * side, 1, stop + 12, { V(0.25, 0.8, -0.6), V(0, 0.6, 0.8) })
		king.limb("Arm", side, 0, "c", if side > 0 then 6 else 8, 7, 13, { V(-0.5, 0.8, -0.2), V(0, 0.2, 1) })
		king.limb("Arm", side, 0.4, "c", if side > 0 then 5 else 7, 10, 13, { V(-0.5, 0.8, -0.2), V(0, 0.2, 1) })
		king.limb("Arm", side, H, "c", 7, 9, 12, { V(-0.5, 0.8, -0.2), V(0, 0.2, 1) })
		king.limb("Arm", side, 0.8, "c", 20, 6, 4, RAISED)
		king.limb("Arm", side, 0.98, "c", 19, 8, 6, RAISED)
		king.limb("Arm", side, 1.14, "c", 17, 0, 8, RAISED)
		king.limb("Arm", side, 1.27, "g", 7 + 14 * side, 0, stop + 5, FIST, true)
		king.limb("Arm", side, 1.5, "g", 7 + 15 * side, 0, stop + 2, FIST)
		king.limb("Arm", side, 1.62, "g", 7 + 15 * side, 0, stop + 2, FIST)
		-- прикрывается: лапы к морде
		king.limb("Arm", side, 1.74, "c", 9, 4, 15, { V(-0.5, 0.8, -0.2), V(0, 0.2, 1) })
		king.limb("Arm", side, 1.97, "c", 8.5, 5, 15, { V(-0.5, 0.8, -0.2), V(0, 0.2, 1) })
		king.limb("Arm", side, 2.08, "c", 17, 4, 4, RAISED)
	end
	-- буксует: лапы молотят по кругу на месте; потом скачками
	local bodyAt = function(t) return Puppet.at(king.tr.hips, t) end
	for i, w in { { "LegL", 0 }, { "LegR", 0.5 }, { "ArmL", 0.25 }, { "ArmR", 0.75 } } do
		local name, side = string.sub(w[1], 1, 3), if string.sub(w[1], 4) == "R" then 1 else -1
		local leg = name == "Leg"
		local lap = 0.15
		for n = 0, 11 do
			local t = 2.2 + n * lap / 4
			if t > 2.6 then break end
			local a = (n / 4 + w[2]) * 2 * pi
			king.limb(name, side, t, "b", if leg then 7.5 else 11, -8.6 + 4.5 * math.max(0, sin(a)), (if leg then -1 else 14) + 7 * cos(a), if leg then { FORE, UP } else FIST)
		end
		local cyc = 0.3
		for n = 0, 2 do
			local t0 = 2.68 + n * cyc + (if leg then 0 else cyc * 0.5) + (if side > 0 then 0.03 else 0)
			local mx, _, mz = bodyAt(t0 + 0.05)
			king.plant(name, side, t0, t0 + 0.09, mx - (if leg then 7 else 9.5) * side, mz - (if leg then 0 else 15), nil, 7)
		end
	end
	S.hop = { { 1.96, 1.2, 0.2 } }
	S.sled = nil
	S.ev = {
		{ 0.37, function() ring(13, -20, 9, 12, 2) lumps(13, 1, -20, V(0, 26, -10), 40, 7, 1.5) end },
		{ H, function() for _ = 1, 9 do puff("dust", rnd:NextNumber(-20, -4), rnd:NextNumber(12, 28), rnd:NextNumber(-54, -44), 4) end lumps(-10, 19, -49, V(6, 26, -52), 60, 14, 1.8) dandruff(16, 3) shed(5) end },
		{ 1.25, function() ring(7, -103, 10, 16, 3) lumps(7, 1, -103, V(0, 34, -36), 60, 16, 2.2) end },
		{ 1.13, function() ring(-6, -56, 9, 12, 2) end },
		{ 2.61, function() ring(-14, -96, 13, 20, 4) lumps(-14, 1, -94, V(0, 40, -24), 60, 14, 2.2) dandruff(14, 3) end },
		{ 1.96, function() ring(22, -70, 13, 20, 4) lumps(22, 1, -68, V(0, 40, -24), 60, 16, 2.2) dandruff(18, 4) shed(6) end },
	}
	S.each = function(t)
		if t > 1.25 and t < 1.5 then local _, _, z = bodyAt(t) for side = -1, 1, 2 do lumps(7 + 9 * side, 1, z + 3, V(22 * side, 24, -20), 24, 1, 1.8) puff("dust", 7 + 8 * side, 1, z + 4, 4) end end
		if t > 2.2 and t < 2.85 then local x, _, z = bodyAt(t) for side = -1, 1, 2 do lumps(x + 7 * side, 1, z + 5, V(rnd:NextNumber(-10, 10), 26, 58), 20, 1, 1.5) puff("dust", x + 8 * side, 1, z + 6, 5) puff("puff", x + 8 * side, 1, z + 8, 1) end end
	end
	return S
end
-- Прощание: Бо присел у саней, две мягкие похлопушки, сани рвут с места, король вдали.
function SCENE.pat()
	S.len, S.cower, S.fly = 2.2, 0, 9
	local X, Z = 25, -7
	bo.key("hips", { { 0, X, 9, Z }, { 0.3, X, 8.4, Z }, { 0.42, X, 9, Z }, { 0.56, X, 8.4, Z }, { 0.8, X, 9.4, Z }, { 1.1, X, 10.4, Z }, { 2.2, X, 10.2, Z } })
	bo.key("turn", { { 0, 22, 44, 0 }, { 0.3, 25, 44, 0 }, { 0.42, 23, 44, 0 }, { 0.56, 25, 44, 0 }, { 0.9, 12, 30, 0 }, { 1.2, 6, 18, 0 }, { 2.2, 6, 14, 0 } })
	bo.key("chest", { { 0, 8, 8, 0 }, { 0.3, 11, 10, 0 }, { 0.42, 9, 9, 0 }, { 0.56, 11, 10, 0 }, { 0.9, 2, 0, 0 }, { 1.2, -4, 0, 0 }, { 2.2, -3, 0, 0 } })
	bo.key("head", { { 0, 34, 52, 6 }, { 0.42, 32, 50, 8 }, { 0.8, 28, 44, 8 }, { 1.1, 14, 18, 6 }, { 1.4, 10, 8, 8 }, { 2.2, 10, 4, 8 } })
	bo.key("jaw", { { 0, 4 }, { 0.8, 8 }, { 1.2, 16 }, { 2.2, 14 } })
	bo.tr.stern, bo.tr.happy = { { 0, 0 } }, { { 0, 0.6 }, { 0.5, 1 } }
	bo.key("lid", { { 0, 6 }, { 0.3, 14 }, { 0.8, 6 } })
	bo.tr.curl = { { 0, -6, -8 } }
	bo.plant("Leg", -1, -1, 9, X - 15, Z + 13 - 24, nil, nil, 30)
	bo.plant("Leg", 1, -1, 9, X + 9, Z + 16, nil, nil, -10)
	-- левая ладонь на санях
	for _, k in { { 0, 15 }, { 0.16, 17 }, { 0.3, 9.4 }, { 0.34, 9.4 }, { 0.44, 14 }, { 0.56, 9.4 }, { 0.61, 9.4 } } do bo.limb("Arm", -1, k[1], "g", 2, k[2], -3, FLAT) end
	bo.limb("Arm", -1, 0.8, "g", 8, 22, 2, REACH) bo.limb("Arm", -1, 1.02, "c", 22, 18, 10, WAVE)
	for i, x in { 26, 18, 26, 18, 25, 20 } do bo.limb("Arm", -1, 1.02 + i * 0.17, "c", x, 20, 10, WAVE) end
	bo.plant("Arm", 1, -1, 9, X + 22, Z + 20)
	king.key("hips", { { 0, -12, 10, -170 }, { 2.2, -14, 10, -350 } })
	king.key("turn", { { 0, 8, 180, 0 } }) king.key("chest", { { 0, 0, 0, 0 } }) king.key("jaw", { { 0, 26 } })
	king.key("head", { { 0, 0, 178, 0 }, { 0.5, 0, 178, 0 }, { 0.62, -4, 70, 0 }, { 0.9, -4, 70, 0 }, { 1.05, 0, 178, 0 } })
	king.tr.turn, king.tr.chest = {}, {}
	for i = 0, 16 do local t = i * 0.15 table.insert(king.tr.turn, { t, if i % 2 == 0 then -12 else 14, 180, 0 }) table.insert(king.tr.chest, { t, if i % 2 == 0 then -10 else 12, 0, 0 }) end
	for _, w in { { "Leg", -1, 0 }, { "Leg", 1, 0.03 }, { "Arm", -1, 0.15 }, { "Arm", 1, 0.18 } } do
		for n = -1, 8 do
			local t0 = n * 0.3 + w[3]
			local mx, _, mz = Puppet.at(king.tr.hips, t0 + 0.05)
			king.plant(w[1], w[2], t0, t0 + 0.09, mx - (if w[1] == "Leg" then 7 else 9.5) * w[2], mz - (if w[1] == "Leg" then 0 else 15), nil, 7)
		end
	end
	S.sled = { { 0, 0 }, { 0.72, 0 }, { 0.8, -0.8 }, { 0.95, 6 }, { 1.2, 32 }, { 1.6, 84 }, { 2.2, 164 } }
	S.pitch = { { 0, 0 }, { 0.3, 0 }, { 0.34, 0.06 }, { 0.44, -0.02 }, { 0.56, 0 }, { 0.6, 0.06 }, { 0.7, 0 }, { 0.86, 0.12 }, { 1.1, 0.02 } }
	S.hop = { { 0.36, 0.7, 0.16 }, { 0.62, 0.7, 0.16 } }
	S.ev = { { 0.3, function() puff("dust", 0, 9, -3, 8) end }, { 0.56, function() puff("dust", 0, 9, -3, 8) end }, { 0.82, function() ring(0, -2, 6, 10, 2) lumps(0, 1, -4, V(0, 24, -40), 40, 10, 1.4) end } }
	S.each = function(t) local x, _, z = Puppet.at(king.tr.hips, t) puff("puff", x, 1, z + 8, 1) puff("dust", x, 1, z + 8, 4) end
	return S
end
--SCENES
-- Проигрывает сцену: pre секунд до нуля без записи, пружины успевают встать.
local function play(o)
	king.done() bo.done()
	local dt, pre = 1 / HZ, 0.35
	local n0, n1 = -math.floor(pre * HZ), math.floor(o.len * HZ + 0.5)
	for i = n0, n1 do
		local t = i * dt
		tapeClock += dt
		for _, e in o.ev do if t >= e[1] and t - dt < e[1] and i > 0 then e[2](t) end end
		if o.each then o.each(t, dt) end
		act(king, t, dt) Puppet.finish(king.doll, dt)
		act(bo, t, dt) face(bo, t) Puppet.finish(bo.doll, dt)
		whole.fly = o.fly ~= nil and t > o.fly
		BoT.step(whole, dt)
		local hop = 0
		for _, h in o.hop do if t > h[1] then hop = math.max(hop, h[2] * sin(pi * math.min(1, (t - h[1]) / (h[3] or 0.2)))) end end
		crew.pitch, crew.cower = if o.pitch then Puppet.at(o.pitch, t) else 0, o.cower
		local go = if o.sled then Puppet.at(o.sled, t) else 0
		for p, a in KEEP do p.ahead = a + o.away end
		crew:setFire(false)
		crew:update(dt, BASE + go, 0, hop, if o.sled and i > n0 then (go - (S.was or go)) / dt else 0, 0, if o.sled and go > 0.5 then "run" else "idle")
		S.was = go
		root.CFrame = crew:seatFrame() * CFrame.new(0, 1.6, 0) * (if o.rider then o.rider(t) else CFrame.identity)
		DriftT.step(drift, dt, 1)
		FxRec.update(dt)
		Rig.flush()
		if i >= 0 then snap() end
		if i % 20 == 0 then task.wait() end
	end
	for name, w in slip do print(string.format("отрыв %s %.2f на %.2f", name, w[1], w[2])) end
	print(string.format("K %.3f, упряжка %.1f", K, crew.length))
end
play((SCENE[ARG] or SCENE.catch)())
return tapeOut()
