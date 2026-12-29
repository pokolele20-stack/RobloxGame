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
local Ways = require(script.Parent.PanWays)
local Man = require(script.Parent.SnowMan)
local Make = require(script.Parent.Make)
local Fx = require(script.Parent.Fx)
local Sound = require(script.Parent.Sound)

local Rock = { struck = nil :: ((Vector3, Ways.Way) -> ())? } -- struck: попала в морду
local V3, A = Vector3.new, CFrame.Angles
local sin, pi, clamp = math.sin, math.pi, math.clamp
local ease, gate = Kit.ease, Kit.gate

local TOUCH = V3(2.6, 11.9, 6.5) -- куда целится: где сковорода встретит глыбу, от саней по дороге
local W = Foe.SWING
local THROW = -Foe.FLY -- отпустил
local HOME = 0.54 -- летит обратно в морду

type Thing = { ammo: any, size: number, r: number } -- r: от середины до края
local thing: Thing? = nil
local shade: BasePart? = nil
local state = "" -- hand, fly, home, over, land, lie
local from: Vector3, speed: Vector3 = Vector3.zero, Vector3.zero -- откуда и с какой скоростью летит, от саней по дороге
local since = 0 -- сколько в этом состоянии
local at = Vector3.zero -- где она в мире
local spin = CFrame.identity
local lie: any = nil -- лежащая: { item, parts }
local clock = 0
local pan: { at: Vector3, n: Vector3 }? = nil -- дно сковороды в этом кадре: сквозь него глыба не проходит
local axis, rate = V3(1, 0, 0), 5
local was: Vector3? = nil -- где глыба была в прошлом кадре: за метеоритом тянется огонь

local function frame(s: Sim.State): CFrame
	return Path.frame(s.d, s.x, 0)
end
local function way(rig: Rig.Rig?): Ways.Way
	return Ways.list[if rig then rig.id else ""] or Ways.list.yeti_king
end
-- Место камеры, если хранителю нужно своё.
function Rock.shot(name: string, usual: Vector3): Vector3
	return (way(Guard.rig) :: any)[name] or usual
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
	pan = nil
	if lie then
		for _, p in lie.parts do
			Man.gone(p)
		end
		Ammo.gone(lie.model)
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

-- Метеорит: огонь назад, искры следом.
local function blaze(go: Vector3, dt: number)
	spin = CFrame.lookAt(Vector3.zero, go) * A(pi / 2, 0, 0) * A(0, clock * 5, 0)
	if math.floor(clock / 0.05) ~= math.floor((clock - dt) / 0.05) then
		Fx.burst(CFrame.new(at - go.Unit * 3), 3, { color = Color3.fromHex("FF8A2B"), color2 = Color3.fromHex("FFD84A"), size = 2.6, life = 0.4, speed = 8, glow = 1 })
	end
end

-- Где глыба летела бы, если бы никто её не трогал: от саней.
local function free(q: number, arc: number): Vector3
	local u = (q - THROW) / Foe.FLY
	local p = Kit.lob(from, TOUCH, q - THROW, Foe.FLY)
	-- Тяжёлая, но кинута сильно: дуга вчетверо площе обычной.
	return from:Lerp(TOUCH, u) + (p - from:Lerp(TOUCH, u)) * arc
end

function Rock.tick(c: any, dt: number, s: Sim.State, f: Foe.Foe?)
	clock += dt
	since += dt
	local rig = Guard.rig
	local how = way(rig)
	local base = frame(s)
	c.base = base
	if rig and state == "" and not c.did.rock and c.a >= how.dig then
		c.did.rock = true
		local size = how.size * rig.height / 30
		thing = { ammo = Ammo.make(how.id, size, how.trail or Color3.new(1, 1, 1):Lerp(how.dust[2], if how.glow then 0.8 else 0)), size = size, r = size * (how.r or 0.44) }
		if how.trail and thing and thing.ammo.trail then
			thing.ammo.trail.Lifetime = 0.3
		end
		turnTo("hand")
	end
	if state == "hand" and c.q >= THROW then
		from = base:PointToObjectSpace(at)
		turnTo("fly")
		axis = how.axis or V3(1, 0.2, -0.3).Unit
		rate = how.rate or 5
		Sound.play("bo_fly", 0.8, 0.9)
		Sound.voice((rig :: Rig.Rig).id, "effort", nil, 0.6)
		if thing and thing.ammo.trail then
			thing.ammo.trail.Enabled = true
		end
	end
	if state == "fly" then
		local w = c.w
		local p = free(c.q, how.arc or 0.25)
		if w and c.kind ~= "miss" then
			Rock.meet(c, p, base)
		elseif w and c.q > (if c.did.late then 0.02 else -0.05) then
			-- Чиркнула по краю сковороды или прошла над ней: летит дальше через сани.
			from, speed = p, V3((0 - p.X) * 1.6, if c.did.late then 38 else 24, -68)
			turnTo("over")
			if c.did.late then
				Sound.play("smash", 2.2, 0.6)
				Fx.burst(base * CFrame.new(p - V3(0, 2, 1)), 14, { color = how.dust[1], color2 = how.dust[2], size = 2, life = 0.5, speed = 26, smoke = true, gravity = 14 })
			end
		else
			if w then -- поторопился: глыба идёт выше, он крутится под ней
				p += V3(0, 3.2 * ease((c.q - c.p) / math.max(0.05, -0.05 - c.p)), 0)
			end
			at = base * p
		end
	end
	if state == "home" then
		if c.did.home then
			drop()
		end
	elseif state == "aside" then
		at = base * ((from :: Vector3) + (speed :: Vector3) * since + V3(0, -60 * since * since, 0))
		if since > 0.9 or at.Y < base.Position.Y + 1 then
			Fx.burst(CFrame.new(at), 24, { color = how.dust[1], color2 = how.dust[2], size = 4, life = 0.7, speed = 34, smoke = true, gravity = 14 })
			Man.chunks(at, 9, 30, 1.8, base.Position.Y, Rock.tint(how))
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
			-- Высоко через всю упряжку, падает уже перед ней. over: рост и длина зверей.
			local over, size = c.over or V3(0, 10, 30), if thing then thing.size else 0
			local m = clamp((over.Z + 5) / math.max(s.v * Foe.AHEAD, Foe.TEAM), 0.5, 0.85) -- здесь она пролетает мимо морд вожаков
			local function need(k: number): number
				return (over.Y * 1.5 + size / 2 + 4 - from.Y + (from.Y - 3) * k) / (4 * k * (1 - k))
			end
			local high = clamp(math.max(need(0.18), need(m)), 20, 60) -- 0.18: здесь под ней первый зверь
			at = home * (from:Lerp(V3(f.rock.x, 3, 0), u) + V3(0, 4 * high * u * (1 - u), 0))
			if u >= 1 then
				Rock.lay(c, f.rock, how, base)
			end
		elseif c.guest and f.t > Foe.END + Foe.DROP then
			Rock.lay(c, f.rock, how, base)
		end
	end
	if thing and state ~= "" and state ~= "hand" then
		local go = at - (was or at)
		if how.back and go.Magnitude > 0.1 then
			blaze(go, dt)
		elseif state == "home" and how.flat then
			c.flat = c.flat or spin
			spin = c.flat:Lerp(base.Rotation * A(0, pi / 2, 0) * A(0, 0, 9 * since), ease(since / 0.18))
		elseif not c.did.home then
			spin = CFrame.fromAxisAngle(axis, (if state == "home" then -9 else rate) * dt) * spin
		end
		put(1)
		local p = base:PointToObjectSpace(at)
		if state == "fly" or state == "land" then
			-- Падающая на полосу бросает тень туда, куда упадёт: каюру видно, что объезжать.
			local u = if state == "land" then since / Foe.DROP else (c.q - THROW) / Foe.FLY
			under(if state == "land" and f and f.rock then Path.frame(f.rock.d) * V3(f.rock.x, 3, 0) else at, thing.size * (0.5 + 0.7 * clamp(u, 0, 1)), 0.15 + 0.4 * clamp(u, 0, 1))
		elseif shade then
			under(at, thing.size * clamp(1.4 - p.Y / 40, 0.4, 1.2), 0.25)
		end
	end
	was = if thing then at else nil
	local l = lie
	if l then
		if s.taken[l.item.id] then
			Fx.burst(CFrame.new(l.at), 40, { color = how.dust[1], color2 = how.dust[2], size = 6, life = 0.8, speed = 48, smoke = true })
			Man.chunks(l.at, 14, 44, 2.6, l.at.Y - 2, Rock.tint(how))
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
-- Насколько глыба выступает в сторону dir от своей середины. У гранёной считаются сами грани, у круглой хватает радиуса.
local function reach(how: Ways.Way, dir: Vector3): number
	local th = thing :: Thing
	if not how.square then
		return th.r
	end
	local far = 0
	for _, p in th.ammo.parts do
		local cf: CFrame, half = spin * p.rest, p.size / 2
		far = math.max(far, cf.Position:Dot(dir) + math.abs(cf.RightVector:Dot(dir)) * half.X + math.abs(cf.UpVector:Dot(dir)) * half.Y + math.abs(cf.LookVector:Dot(dir)) * half.Z)
	end
	return far
end
-- Гранёная поворачивается к сковороде ближайшей гранью: касание плоскостью, а не углом.
local function square(n: Vector3, k: number)
	local best, dot = n, -1
	for _, v in { spin.RightVector, spin.UpVector, spin.LookVector } do
		local d = v:Dot(-n)
		if math.abs(d) > dot then
			best = if d < 0 then -v else v
			dot = math.abs(d)
		end
	end
	local axle = best:Cross(-n)
	if axle.Magnitude > 1e-3 then
		spin = CFrame.fromAxisAngle(axle.Unit, math.acos(clamp(dot, -1, 1)) * k) * spin
	end
end
-- Дно и глыба не заходят друг в друга.
local function apart(how: Ways.Way)
	local p = pan
	if p then
		local gap = (at - p.at):Dot(p.n) - reach(how, -p.n)
		if gap < 0 and ((at - p.at) - p.n * (at - p.at):Dot(p.n)).Magnitude < (thing :: Thing).size * 0.8 then
			at -= p.n * gap
		end
	end
end
-- После позы друга, когда сковорода уже на месте. face: середина дна, n: куда смотрит.
function Rock.touch(c: any, face: Vector3, n: Vector3, s: Sim.State)
	local th = thing
	pan = if c.w and c.kind ~= "miss" and c.w < W + 0.25 then { at = face, n = n } else nil
	if not th or state ~= "fly" or not c.w or c.kind == "miss" then
		return
	end
	local how = way(Guard.rig)
	if how.square then
		square(n, if c.w >= W then 1 else ease(c.w / W) * 0.6)
	end
	local base = frame(s)
	local on = base:PointToObjectSpace(face + n * reach(how, -n))
	local u = ease(c.w / W)
	at = base * (c.meet :: Vector3):Lerp(on, u * u)
	apart(how)
	put(1)
	if c.w > W then
		from = on
		if c.kind == "face" then
			turnTo("home")
			c.hurt = clock + HOME
			axis = V3(-1, 0.3, 0.4).Unit
		else
			speed = V3(if c.did.right then 34 else -30, 46, 20)
			turnTo("aside")
			axis = V3(0.2, -1, 0.4).Unit
		end
	end
end
-- Легла на полосу: сама глыба и куча под ней.
function Rock.lay(c: any, item: any, how: Ways.Way, base: CFrame)
	c.did.lie = true
	drop()
	local spot = Path.frame(item.d, item.x, 0)
	local parts, tint = {}, Rock.tint(how)
	for i, p in { { 0, 0.9, 0, 8.6, 3 }, { -4, 0.8, 1.2, 4.6, 2.6 }, { 3.8, 0.7, -1, 4.8, 2.4 } } do
		local part = Man.lump(p[4], CFrame.identity)
		part.Size = V3(p[4], p[5], p[4] * 0.92)
		part.CFrame = spot * CFrame.new(p[1], p[2], p[3]) * A(0, i * 1.7, 0)
		if tint then
			tint(part)
		end
		table.insert(parts, part)
	end
	local size = how.size * (if Guard.rig then Guard.rig.height / 30 else 1)
	local model = Ammo.make(how.id, size)
	Ammo.put(model, spot * CFrame.new(0, 1.2 + size * 0.36, 0) * A(0.32, 0.7, 0.26), 1)
	lie = { item = item, parts = parts, model = model, at = spot * V3(0, 3, 0) }
	if not c.guest then
		Fx.burst(spot * CFrame.new(0, 2, 0), 34, { color = how.dust[1], color2 = how.dust[2], size = 5, life = 0.8, speed = 40, smoke = true, gravity = 14 })
		Man.chunks(spot * V3(0, 2, 0), 10, 34, 2, spot.Position.Y, tint)
		Fx.shake(2)
		Sound.play("bo_fall", 0.8, 0.9)
	end
end
-- Чем красить комья: у йети они снежные как есть.
function Rock.tint(how: Ways.Way): ((BasePart) -> ())?
	return if how == Ways.list.yeti_king then nil else function(part: BasePart)
		Ammo.paint(part, how.dust[math.random(#how.dust)])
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
		local p, K = way(rig).up[2][2] :: Vector3, rig.height / 30
		return if way(rig).sky then head else Path.frame(Guard.d, Guard.x) * V3(p.X * K, p.Y * 0.4 * K, -p.Z * K)
	end
	return head
end

-- Получил в морду: голова назад в тот же кадр, за ней грудь и таз, передние разъехались, осел, трясёт головой, и только потом злится.
local function reel(rig: Rig.Rig, o: any, foot: any, how: Ways.Way, t: number)
	local anim: any = rig.anim
	local busy = 1 - ease((t - 1.9) / 0.3)
	anim.busy, anim.next = busy, anim.t + 0.6
	for _, name in { "head", "neck", "jaw", "look", "tilt", "ears" } do
		o[name] *= 1 - 0.9 * busy -- прежний оскал пропал
	end
	local function snap(at: number, hold: number, calm: number): number
		return ease((t - at + 0.06) / 0.075) * (1 - ease((t - at - hold) / calm))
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
	local now = (1.5 - 0.5 * ease(t / 0.12)) * (1 - ease((t - 0.08) / 0.24)) -- сначала с запасом: пружины добавят своё чуть позже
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

-- Тело хранителя до постановки: замах, руки, а после попадания реакция.
function Rock.guard(c: any, rig: Rig.Rig, o: any, foot: any)
	local how = way(rig)
	local anim: any = rig.anim
	anim.clasp, anim.extra = nil, {}
	c.carry = nil
	local t = if c.hurt then clock - c.hurt else -1
	if t > -1e-6 then
		if t < 2.4 then
			reel(rig, o, foot, how, t)
			if t > 1.42 and not c.did.mad then
				c.did.mad = true
				Sound.voice(rig.id, "roar")
			end
		else
			anim.busy, anim.extra = nil, nil
		end
		return
	end
	local a, q = c.a, c.q
	c.rig = rig
	how.body(c, o, q)
	local K = rig.height / 30
	local thrown = q > (how.split or -1.3)
	local p: Vector3 = if thrown then Film.track(how.throw, q) else Film.track(how.up, a)
	if not how.split then -- на бегу глыба качается вместе с ним
		p += V3(0.35 * sin(a * 8.7), 0.6 * sin(a * 11.3), 0) * ease((a - 1) / 0.3) * (1 - ease((q + 1.2) / 0.2))
	end
	local carry: Ways.Carry = { rig = rig, stand = Path.frame(Guard.d, Guard.x), K = K, a = a, q = q, p = p, spot = Vector3.zero, k = ease(a / 0.2) * (1 - ease((q + 0.42) / 0.4)), size = how.size * K }
	carry.spot = carry.stand * V3(p.X * K, p.Y * K, -p.Z * K)
	if carry.k > 0 then
		c.carry = carry
		if how.reach then
			how.reach(carry)
		end
	end
	c.grow = ease((a - how.dig) / (how.out - how.dig + 0.12))
end
-- Летит крутой дугой и падает на переносицу сверху: до последнего мига между ней и мордой просвет. Касание, брызги и рывок головы в одном кадре. После постановки хранителя, иначе отстала бы от морды на кадр.
local function home(c: any, rig: Rig.Rig, how: Ways.Way)
	local th = thing :: Thing
	local base: CFrame = c.base
	local nose = (rig:node(Ammo.of(rig.id).head) * CFrame.new(how.bridge * rig.height / 30)).Position + base.LookVector * th.r * 0.7
	local u = math.min(1, since / HOME)
	local a = base * from
	local flat = a:Lerp(nose, u)
	at = flat + (Kit.lob(a, nose, u * HOME, HOME) - flat) * 2
	apart(how)
	put(1)
	if c.hurt and clock - c.hurt > -1e-6 and not c.did.home then
		c.did.home = true
		put(0)
		if Rock.struck then
			Rock.struck(nose - base.LookVector * th.r * 0.6, how)
		end
	end
end
-- После постановки: шея, щупальце и хвост тянутся к глыбе, она садится в пасть или в лапу, из-под неё летит земля.
function Rock.inHand(c: any)
	local rig = Guard.rig
	if not rig then
		return
	end
	local how = way(rig)
	if state == "home" and thing then
		home(c, rig, how)
	end
	if how.brace and c.hurt then
		local t = clock - c.hurt
		how.brace(rig, Path.frame(Guard.d, Guard.x), rig.height / 30, ease((t + HOME) / 0.16) * (1 - ease((t - 0.1) / 0.3)))
	end
	local carry: Ways.Carry? = c.carry
	if not carry then
		return
	end
	carry.stand = Path.frame(Guard.d, Guard.x)
	local p = carry.p * carry.K
	carry.spot = carry.stand * V3(p.X, p.Y, -p.Z)
	local cf = how.hold(carry)
	if state ~= "hand" then
		return
	end
	local go = cf.Position - at
	at = cf.Position
	if how.back then
		blaze(if go.Magnitude > 0.1 then go else V3(0, -1, 0), c.dt)
	else
		spin = cf.Rotation
	end
	put(c.grow or 0.03)
	if how.sky then
		under(at, (thing :: Thing).size * 0.8 * ease((c.a - how.dig) / 0.6), 0.4)
	end
	if c.a < how.out + 0.05 and not how.sky then
		local n = math.floor(c.a / 0.05)
		if c.spray ~= n then
			c.spray = n
			local road = Path.frame(Path.START_Z - at.Z).Position.Y
			local low = at.Y < road + 12
			local spot = if low then V3(at.X, road + 1, at.Z) else at
			Fx.burst(CFrame.new(spot) * A(0.7, 0, 0), 9, { color = how.dust[1], color2 = how.dust[2], size = 4.5, life = 0.7, speed = 40, smoke = not how.glow, glow = if how.glow then 0.6 else nil, spread = 50, gravity = 20 })
			if low then
				Man.chunks(spot, 2, 30, 2, road, Rock.tint(how))
			end
		end
		if not c.did.dug then
			c.did.dug = true
			Sound.play("snow_kick", 0.6, 1)
			Fx.shake(1)
		end
	end
end

return Rock
