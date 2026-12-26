--!strict
-- Глыба: как хранитель её добывает и кидает, как она летит, во что попадает и где ложится. Время сцены (a, q, w) ведёт Pan.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shared = ReplicatedStorage:WaitForChild("Shared")
local Foe = require(Shared:WaitForChild("Foe"))
local Sim = require(Shared:WaitForChild("Sim"))
local Rig = require(script.Parent.Rig)
local Guard = require(script.Parent.Guard)
local Path = require(script.Parent.Path)
local Film = require(script.Parent.PairFilm)
local Kit = require(script.Parent.DiveKit)
local Ammo = require(script.Parent.Ammo)
local Man = require(script.Parent.SnowMan)
local Make = require(script.Parent.Make)
local Fx = require(script.Parent.Fx)
local Sound = require(script.Parent.Sound)

local Rock = { struck = nil :: ((Vector3) -> ())? } -- struck: попала в морду
local V3, A = Vector3.new, CFrame.Angles
local sin, pi, clamp = math.sin, math.pi, math.clamp
local ease, gate = Kit.ease, Kit.gate

local TOUCH = V3(2.6, 11.9, 6.5) -- куда целится: где сковорода встретит глыбу, от саней по дороге
local W = Foe.SWING
local THROW = -Foe.FLY -- отпустил
local HOME = 0.5 -- летит обратно в морду

-- hand: какой рукой (-1 левая), size: поперечник глыбы в мерках хранителя ростом 30.
-- path: где глыба, от места хранителя: x вправо, y вверх, z вперёд к саням. До THROW ключи по a (сколько прошло), после броска по q.
type Way = { id: string, size: number, dig: number, out: number, up: { { any } }, throw: { { any } }, palm: { { any } }, swing: { { any } }, body: (any, any, number) -> (),
	bridge: Vector3, whip: { [string]: number }, hurt: (any, any, number, any) -> () } -- bridge: переносица от кости головы. whip: на сколько кости головы и шеи откидываются в кадр удара. hurt: чем заканчивает, получив в морду (t с касания)
local WAYS: { [string]: Way } = {}
-- Йети: на бегу пропахивает лапой снег, вырывает ком и поднимает над головой.
WAYS.yeti_king = {
	id = "ob_ammo_ice", size = 6.2, dig = 0.42, out = 0.68,
	up = {
		{ 0, V3(-13, 13, 8) }, { 0.24, V3(-17, 18, 3) }, { 0.45, V3(-16, 2.5, 13) }, { 0.62, V3(-16.5, 1.5, 6) }, { 0.78, V3(-19, 9, 1) }, { 0.98, V3(-16, 27, 3) }, { 1.16, V3(-10, 40, 0) }, { 1.4, V3(-9.5, 38.5, -1) },
	},
	palm = { { 0, V3(0, -0.6, 0.8) }, { 0.45, V3(0.2, -0.2, 1) }, { 0.62, V3(0.4, 0.5, 0.8) }, { 0.98, V3(0.3, 0.8, 0.5) }, { 1.2, V3(0.1, 1, 0.15) } },
	throw = { { -1.3, V3(-9.5, 38.5, -1) }, { -1.02, V3(-11, 35.5, -9) }, { THROW, V3(-7, 33, 11) }, { -0.68, V3(1, 16, 17) }, { -0.4, V3(6, 9, 9) }, { -0.05, V3(-9, 14, 7) } },
	swing = { { -1.3, V3(0.1, 1, 0.15) }, { -1.02, V3(0, 0.9, -0.1) }, { THROW, V3(0, 0.25, 1) }, { -0.68, V3(0.2, -0.9, 0.5) }, { -0.4, V3(0.4, -0.6, -0.5) } },
	body = function(c: any, o: any, q: number)
		local a = c.a
		-- Косится на обочину, валится на левый бок и пашет, выдёргивает всем корпусом.
		local see = gate(a, 0.02, 0.34, 0.14, 0.2)
		local dig = gate(a, 0.22, 0.62, 0.22, 0.26)
		local up = gate(a, 0.62, 1.2, 0.3, 0.4)
		o.look -= 0.5 * see
		o.tilt -= 0.2 * see
		o.lift -= 0.11 * dig
		o.roll -= 0.26 * dig
		o.pitch -= 0.1 * dig
		o.chestY += 0.34 * dig
		o.jaw -= 0.35 * dig
		o.pitch += 0.12 * up
		o.chest += 0.12 * up
		o.chestY -= 0.2 * up
		o.head += 0.12 * up
		-- Несёт над головой: ревёт и потряхивает.
		local carry = ease((a - 1) / 0.3) * (1 - ease((q - THROW + 0.28) / 0.2))
		o.jaw += (-0.95 - o.jaw) * carry
		o.neck += 0.12 * carry
		o.look += 0.1 * sin(a * 9) * carry
		o.roll += 0.04 * sin(a * 7) * carry
		o.ears -= 0.5 * carry
		-- Бросок: прогнулся назад, скрутился и выстрелил корпусом.
		local wind = ease((q - THROW + 0.42) / 0.28) * (1 - ease((q - THROW + 0.1) / 0.14))
		local out = gate(q, THROW - 0.1, THROW + 0.34, 0.16, 0.45)
		o.pitch += 0.24 * wind - 0.27 * out
		o.chest += 0.16 * wind - 0.16 * out
		o.chestY += 0.5 * wind - 0.55 * out
		o.lift -= 0.05 * wind + 0.03 * out
		o.neck -= 0.12 * out
		o.jaw -= 0.3 * out
		o.roll += 0.08 * out
	end,
	bridge = V3(0, 0.6, -7.4),
	whip = { Head = 0.65, Neck = 0.35, Chest = 0.12 },
	-- Сел на задние, утёрся лапой и заорал.
	hurt = function(rig: Rig.Rig, o: any, t: number, foot: any)
		local wipe = gate(t, 0.72, 1.32, 0.18, 0.22)
		local sweep = sin((t - 0.8) * 12)
		o.head -= 0.2 * wipe
		o.tilt -= 0.22 * wipe
		o.look += 0.16 * wipe * sweep
		local K = rig.height / 30
		local nose = rig:node("Head") * CFrame.new(V3(-1 - 2.8 * sweep, 0.4 + 1.2 * math.cos((t - 0.8) * 12), -9.4) * K)
		if wipe > 0.001 then
			rig.anim.clasp = rig.anim.clasp or {}
			rig.anim.clasp[-1] = { at = nose * A(1.2, 0, 0), k = wipe, fist = 0.7 }
		end
	end,
}

type Thing = { ammo: any, size: number }
local thing: Thing? = nil
local shade: BasePart? = nil
local state = "" -- hand, fly, home, over, land, lie
local from: Vector3, speed: Vector3 = Vector3.zero, Vector3.zero -- откуда и с какой скоростью летит, от саней по дороге
local since = 0 -- сколько в этом состоянии
local at = Vector3.zero -- где она в мире
local spin = CFrame.identity
local lie: any = nil -- лежащая: { item, parts }
local clock = 0
local axis = V3(1, 0, 0)

local function frame(s: Sim.State): CFrame
	return Path.frame(s.d, s.x, 0)
end
local function way(rig: Rig.Rig?): Way
	return WAYS[if rig then rig.id else ""] or WAYS.yeti_king
end
local function drop()
	if thing then
		Ammo.gone(thing.ammo)
		thing = nil
	end
	if shade then
		shade:Destroy()
		shade = nil
	end
	state = ""
end
function Rock.clear()
	drop()
	if lie then
		for _, p in lie.parts do
			Man.gone(p)
		end
		lie = nil
	end
end
function Rock.busy(): boolean
	return state ~= "" or lie ~= nil
end
local function turnTo(next: string)
	state, since = next, 0
end

local function put(k: number)
	local th = thing
	if th then
		Ammo.put(th.ammo, CFrame.new(at) * spin, k)
	end
end
-- Тень под летящей глыбой: чем ближе удар, тем больше и темнее.
local function under(p: Vector3, size: number, dark: number)
	local part = shade
	if not part then
		part = Make.part(V3(0.12, 1, 1), CFrame.identity, Color3.fromHex("0B0620"), Rig.root, Enum.Material.SmoothPlastic, Enum.PartType.Cylinder)
		part.CastShadow = false
		shade = part
	end
	local road = Path.frame(Path.START_Z - p.Z)
	local x = road:PointToObjectSpace(p).X;
	(part :: BasePart).Size = V3(0.12, size, size);
	(part :: BasePart).CFrame = road * CFrame.new(x, 0.32, 0) * A(0, 0, pi / 2);
	(part :: BasePart).Transparency = 1 - dark
end

-- Где глыба летела бы, если бы никто её не трогал: от саней.
local function free(q: number): Vector3
	local u = (q - THROW) / Foe.FLY
	local p = Kit.lob(from, TOUCH, q - THROW, Foe.FLY)
	-- Тяжёлая, но кинута сильно: дуга вчетверо площе обычной.
	return from:Lerp(TOUCH, u) + (p - from:Lerp(TOUCH, u)) * 0.25
end

function Rock.tick(c: any, dt: number, s: Sim.State, f: Foe.Foe?)
	clock += dt
	since += dt
	local rig = Guard.rig
	local how = way(rig)
	local base = frame(s)
	if rig and state == "" and not c.did.rock and c.a >= how.dig then
		c.did.rock = true
		thing = { ammo = Ammo.make(how.id, how.size * rig.height / 30, Color3.new(1, 1, 1)), size = how.size * rig.height / 30 }
		spin = A(1, 2, 0)
		turnTo("hand")
	end
	if state == "hand" and c.q >= THROW then
		from = base:PointToObjectSpace(at)
		turnTo("fly")
		axis = V3(1, 0.2, -0.3).Unit
		Sound.play("bo_fly", 0.8, 0.9)
		Sound.play("roar", 1.2, 0.6)
		if thing and thing.ammo.trail then
			thing.ammo.trail.Enabled = true
		end
	end
	if state == "fly" then
		local w = c.w
		local p = free(c.q)
		if w and c.kind ~= "miss" then
			Rock.meet(c, p, base)
		elseif w and c.q > (if c.did.late then 0.02 else -0.05) then
			-- Чиркнула по краю сковороды или прошла над ней: летит дальше через сани.
			from, speed = p, V3((0 - p.X) * 1.6, if c.did.late then 38 else 24, -68)
			turnTo("over")
			if c.did.late then
				Sound.play("smash", 2.2, 0.6)
				Fx.burst(base * CFrame.new(p - V3(0, 2, 1)), 14, { color = Color3.new(1, 1, 1), size = 2, life = 0.5, speed = 26, smoke = true, gravity = 14 })
			end
		else
			if w then -- поторопился: глыба идёт выше, он крутится под ней
				p += V3(0, 3.2 * ease((c.q - c.p) / math.max(0.05, -0.05 - c.p)), 0)
			end
			at = base * p
		end
	end
	if state == "home" and rig then
		local u = math.min(1, since / HOME)
		-- Касается переносицы боком, а не серединой.
		local head = rig:node(Ammo.of(rig.id).head)
		local nose = head * (how.bridge * rig.height / 30) + base.LookVector * (if thing then thing.size * 0.1 else 0)
		at = base * from
		local p = Kit.lob(at, nose, u * HOME, HOME)
		at = at:Lerp(nose, u) + (p - at:Lerp(nose, u)) * 0.8
		if u >= 1 then
			c.hurt = clock
			if Rock.struck then
				Rock.struck(at - base.LookVector * (if thing then thing.size * 0.1 else 0))
			end
			drop()
		end
	elseif state == "aside" then
		at = base * ((from :: Vector3) + (speed :: Vector3) * since + V3(0, -60 * since * since, 0))
		if since > 0.9 or at.Y < base.Position.Y + 1 then
			Fx.burst(CFrame.new(at), 24, { color = Color3.new(1, 1, 1), size = 4, life = 0.7, speed = 34, smoke = true, gravity = 14 })
			Man.chunks(at, 9, 30, 1.8, base.Position.Y)
			Sound.play("snow_hit", 0.55, 0.8)
			drop()
		end
	elseif state == "over" then
		local rock = if f then f.rock else nil
		if rock and not c.guest then
			turnTo("land")
			from = Path.frame(rock.d):PointToObjectSpace(at)
		else
			at = base * ((from :: Vector3) + (speed :: Vector3) * since + V3(0, -45 * since * since, 0))
			if c.guest and since > 0.7 then
				drop()
			end
		end
	end
	if c.q > 0.2 and f and f.rock and not lie and not c.did.lie then
		-- Легла на полосу. У друга она падает, когда правила решат, а он её уже не видит.
		if state == "land" then
			local u = math.min(1, since / Foe.DROP)
			local home = Path.frame(f.rock.d)
			at = home * Kit.lob(from, V3(f.rock.x, 3, 0), u * Foe.DROP, Foe.DROP)
			if u >= 1 then
				Rock.lay(c, f.rock, how, base)
			end
		elseif c.guest and f.t > Foe.END + Foe.DROP then
			Rock.lay(c, f.rock, how, base)
		end
	end
	if thing and state ~= "" and state ~= "hand" then
		local rate = if state == "home" then -9 elseif state == "over" or state == "land" then 7 else 5
		spin = CFrame.fromAxisAngle(axis, rate * dt) * spin
		put(1)
		local p = base:PointToObjectSpace(at)
		if state == "fly" or state == "land" then
			local u = if state == "land" then since / Foe.DROP else (c.q - THROW) / Foe.FLY
			under(at, thing.size * (0.5 + 0.7 * clamp(u, 0, 1)), 0.15 + 0.4 * clamp(u, 0, 1))
		elseif shade then
			under(at, thing.size * clamp(1.4 - p.Y / 40, 0.4, 1.2), 0.25)
		end
	end
	local l = lie
	if l then
		if s.taken[l.item.id] then
			Fx.burst(CFrame.new(l.at), 40, { color = Color3.new(1, 1, 1), size = 6, life = 0.8, speed = 48, smoke = true })
			Man.chunks(l.at, 14, 44, 2.6, l.at.Y - 2)
			Rock.clear()
		elseif s.d > l.item.d + 60 then
			Rock.clear()
		end
	end
end

-- Сковорода и глыба встречаются: в миг касания поверхность лежит на дне.
function Rock.meet(c: any, p: Vector3, base: CFrame)
	c.meet = p
	at = base * p
end
-- После позы друга, когда сковорода уже на месте. face: середина дна, n: куда смотрит.
function Rock.touch(c: any, face: Vector3, n: Vector3, s: Sim.State)
	local th = thing
	if not th or state ~= "fly" or not c.w or c.kind == "miss" then
		return
	end
	local base = frame(s)
	local on = base:PointToObjectSpace(face + n * th.size * 0.44)
	local u = ease(c.w / W)
	at = base * (c.meet :: Vector3):Lerp(on, u * u)
	put(1)
	if c.w > W then
		from = on
		if c.kind == "face" then
			turnTo("home")
			axis = V3(-1, 0.3, 0.4).Unit
		else
			speed = V3(if c.did.right then 34 else -30, 46, 20)
			turnTo("aside")
			axis = V3(0.2, -1, 0.4).Unit
		end
	end
end
function Rock.lay(c: any, item: any, how: Way, base: CFrame)
	c.did.lie = true
	drop()
	local spot = Path.frame(item.d, item.x, 0)
	local parts = {}
	for i, p in { { 0, 3.2, 0, 8.6, 7 }, { -4.2, 1, 1.2, 5.4, 3.4 }, { 4, 0.9, -1, 5.6, 3.2 }, { 0.6, 0.7, 3.6, 6, 2.6 } } do
		local part = Man.lump(p[4], CFrame.identity)
		part.Size = V3(p[4], p[5], p[4] * 0.92)
		part.CFrame = spot * CFrame.new(p[1], p[2], p[3]) * A(0, i * 1.7, 0)
		table.insert(parts, part)
	end
	lie = { item = item, parts = parts, at = spot * V3(0, 3, 0) }
	if not c.guest then
		Fx.burst(spot * CFrame.new(0, 2, 0), 34, { color = Color3.new(1, 1, 1), size = 5, life = 0.8, speed = 40, smoke = true, gravity = 14 })
		Man.chunks(spot * V3(0, 2, 0), 10, 34, 2, spot.Position.Y)
		Fx.shake(2)
		Sound.play("bo_fall", 0.8, 0.9)
	end
end

function Rock.where(): (Vector3, string, number)
	return at, state, if thing then thing.size else 0
end
-- Куда смотреть: на глыбу, а пока её нет или уже нет, на лапу и на морду.
function Rock.look(c: any): Vector3
	local rig = Guard.rig
	if state == "hand" or state == "fly" or state == "aside" then
		return at
	elseif not rig then
		return at
	end
	local head = Kit.nose(rig).Position
	if state == "home" then
		return at:Lerp(head, ease(since / HOME) * 0.7)
	elseif c.a < 0.5 and not c.w then
		return Path.frame(Guard.d, Guard.x) * V3(-14, 8, -6)
	end
	return head
end

-- Получил в морду: голова назад в тот же кадр, за ней грудь и таз, передние разъехались, осел, трясёт головой, и только потом злится.
local function reel(rig: Rig.Rig, o: any, foot: any, how: Way, t: number)
	local anim: any = rig.anim
	local busy = 1 - ease((t - 1.9) / 0.3)
	anim.busy, anim.next = busy, anim.t + 0.6
	for _, name in { "head", "neck", "jaw", "look", "tilt", "ears" } do
		o[name] *= 1 - 0.9 * busy -- прежний оскал пропал
	end
	local function snap(at: number, hold: number, calm: number): number
		return ease((t - at + 0.034) / 0.075) * (1 - ease((t - at - hold) / calm))
	end
	local head, chest, back, legs, sink = snap(0, 0.2, 0.34), snap(0.05, 0.22, 0.36), snap(0.09, 0.2, 0.4), snap(0.08, 0.42, 0.36), snap(0.24, 0.3, 0.45)
	o.head += 0.8 * head - 0.4 * sink
	o.neck += 0.6 * head - 0.3 * sink
	o.tilt += 0.28 * head
	o.jaw -= 0.7 * snap(0.05, 0.3, 0.3)
	o.ears -= 0.9 * snap(0.04, 0.9, 0.4)
	o.chest += 0.34 * chest - 0.12 * sink
	o.chestY += 0.22 * chest
	o.pitch += 0.17 * back - 0.13 * sink
	o.slide += 0.13 * back + 0.06 * sink
	o.lift -= 0.1 * sink
	o.roll += 0.1 * sink * sin(t * 9)
	o.tail += 0.5 * back
	for _, l in anim.b.legs do
		local f = foot[l.name]
		if f and l.front then
			f[2] += 0.32 * legs
			f[3] += 0.42 * legs -- вбок от себя
		end
	end
	local shake = gate(t, 0.62, 1.2, 0.12, 0.2)
	o.look += 0.5 * shake * sin((t - 0.62) * 26)
	o.tilt += 0.3 * shake * sin((t - 0.62) * 26 + 0.9)
	-- Кости ведут пружины, и на них голова отстала бы от удара на шесть кадров: первый рывок идёт мимо пружин.
	local now = ease((t + 0.034) / 0.07) * (1 - ease((t - 0.08) / 0.2))
	anim.extra = {}
	for name, k in how.whip do
		anim.extra[name] = { k * now, 0, 0 }
	end
	how.hurt(rig, o, t, foot)
	local mad = gate(t, 1.42, 2.1, 0.16, 0.4)
	o.head += 0.2 * mad
	o.neck -= 0.12 * mad
	o.chest += 0.08 * mad
	o.look += 0.06 * mad * sin(t * 34)
	o.jaw -= 1.05 * mad
end

-- Рука и корпус хранителя. Лапа ведёт глыбу, глыба лежит в ладони.
function Rock.guard(c: any, rig: Rig.Rig, o: any, foot: any)
	local how = way(rig)
	if c.hurt then
		local t = clock - c.hurt
		if t < 2.4 then
			rig.anim.clasp = nil
			reel(rig, o, foot, how, t)
			if t > 1.42 and not c.did.mad then
				c.did.mad = true
				Sound.play("roar", 0.95, 1)
			end
		elseif rig.anim.busy then
			rig.anim.busy, rig.anim.clasp, rig.anim.extra = nil, nil, nil
		end
		return
	end
	local K = rig.height / 30
	local stand = Path.frame(Guard.d, Guard.x)
	local a, q = c.a, c.q
	how.body(c, o, q)
	local hold = ease(a / 0.2) * (1 - ease((q + 0.42) / 0.4))
	if hold <= 0 then
		if rig.anim.clasp then
			rig.anim.clasp[-1] = nil
		end
		return
	end
	local thrown = q > -1.3
	local p: Vector3 = if thrown then Film.track(how.throw, q) else Film.track(how.up, a)
	local n: Vector3 = (if thrown then Film.track(how.swing, q) else Film.track(how.palm, a)).Unit
	-- На бегу глыба качается вместе с ним.
	p += V3(0.35 * sin(a * 8.7), 0.6 * sin(a * 11.3), 0) * ease((a - 1) / 0.3) * (1 - ease((q + 1.2) / 0.2))
	local spot = stand * V3(p.X * K, p.Y * K, -p.Z * K)
	-- Пальцы: продолжение руки от плеча, ладонь (n) под глыбой.
	local arm = stand:VectorToObjectSpace(spot - rig:node("ArmL1").Position).Unit
	local fingers = V3(arm.X, arm.Y, -arm.Z)
	if math.abs(fingers:Dot(n)) > 0.9 then
		fingers += V3(-0.5, 0, 0)
	end
	local turn = Kit.hand({ stand = stand } :: any, fingers, n)
	local r = how.size * K * 0.5
	local wrist = CFrame.new(spot) * turn * CFrame.new(0, r + 0.9 * K, 2.6 * K)
	rig.anim.clasp = rig.anim.clasp or {}
	rig.anim.clasp[-1] = { at = wrist, free = true, k = hold, fist = if q < THROW and a > how.out - 0.1 then 0.3 else 0.12 }
	c.grow = ease((a - how.dig) / (how.out - how.dig + 0.12))
end
-- После хранителя: глыба встаёт в лапу, снег летит из-под неё.
function Rock.inHand(c: any)
	local rig = Guard.rig
	if state ~= "hand" or not rig or not thing then
		return
	end
	local K = rig.height / 30
	local r = (thing :: Thing).size * 0.5
	local hand = rig:node("ArmL3")
	at = (hand * CFrame.new(0, -(r + 0.9 * K), -2.6 * K)).Position
	spin = hand.Rotation * A(0.6, 0.4, 0)
	put(c.grow or 0.03)
	local how = way(rig)
	if c.a < how.out + 0.05 then
		local n = math.floor(c.a / 0.05)
		if c.spray ~= n then
			c.spray = n
			local road = Path.frame(Path.START_Z - at.Z).Position.Y
			local spot = V3(at.X, road + 1, at.Z)
			Fx.burst(CFrame.new(spot) * A(0.7, 0, 0), 9, { color = Color3.new(1, 1, 1), size = 4.5, life = 0.7, speed = 40, smoke = true, spread = 50, gravity = 20 })
			Man.chunks(spot, 2, 30, 2, road)
		end
		if not c.did.dug then
			c.did.dug = true
			Sound.play("snow_kick", 0.6, 1)
			Fx.shake(1)
		end
	end
end

return Rock
