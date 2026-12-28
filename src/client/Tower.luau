--!strict
-- Вышка в лагере: постройка, гусь на канате, колокол, камера, звук, кнопки у лестницы и у края. Позы в TowerMan, числа в Shared/Tower.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Rules = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Tower"))
local Env = require(script.Parent.Env)
local Fx = require(script.Parent.Fx)
local Make = require(script.Parent.Make)
local Man = require(script.Parent.TowerMan)
local Place = require(script.Parent.Place)
local Rig = require(script.Parent.Rig)
local Sound = require(script.Parent.Sound)
local Stance = require(script.Parent.Stance)

local Tower = {}
local V3, CF, A = Vector3.new, CFrame.new, CFrame.Angles
local clamp, max, min, sin, exp = math.clamp, math.max, math.min, math.sin, math.exp
local ease = Stance.ease
local Y = Rules.AT
local WHITE, SNOW, GOLD = Color3.new(1, 1, 1), Color3.fromHex("EAF4FF"), Color3.fromHex("FFD93D")
local AWAY = CF(0, -500, 0)

local folder: Folder
local goose: Rig.Rig? = nil
local gong: Rig.Rig? = nil
local caps: { Part } = {}
local prints: { { m: Model, till: number } } = {} -- человечки в снегу от тех, кто отпустил руки
local printed = 0
local trip = { at = -100, n = 1, roll = 0 } -- последняя гирлянда: по ней летит гусь и качается колокол
local ready = 1 -- гусь ждёт у края
local BACK = 6.5 -- столько он возвращается

local function hear(at: Vector3, name: string, pitch: number?, loud: number?, far: number?)
	local w = 1 - clamp(((at - Env.camera().CFrame.Position).Magnitude - 50) / (far or 90), 0, 1)
	if w > 0.02 then
		Sound.play(name, pitch, (loud or 1) * w)
	end
end
local function puff(at: CFrame, n: number, size: number, speed: number, spread: number?)
	Fx.burst(at, n, { color = WHITE, color2 = SNOW, size = size, life = 0.8, speed = speed, smoke = true, spread = spread or 60, gravity = 14 })
end
local function lumps(at: CFrame, n: number, speed: number)
	Fx.burst(at, n, { color = WHITE, color2 = Color3.fromHex("CFE6FF"), size = 0.9, life = 1, speed = speed, spread = 55, gravity = 60 })
end

---------------------------------------------------------------------------
-- Постройка
---------------------------------------------------------------------------
local function block(size: Vector3, at: CFrame)
	local p = Make.part(size, Y * at, WHITE, folder)
	p.Transparency, p.CastShadow, p.CanCollide, p.CanQuery, p.CanTouch, p.Name = 1, false, true, true, false, "Firm"
end
local END = Rules.LONG + 7.5
local function solid()
	local H, T = Rules.HALF, Rules.TOP
	block(V3(H * 2, 1.2, H * 2), CF(0, T - 0.6, 0))
	for x = -1, 1, 2 do
		block(V3(0.5, 3.4, H * 2 - 1), CF(x * 5.9, T + 1.7, 0))
		block(V3(4.2, 3.4, 0.5), CF(x * 4, T + 1.7, 5.9))
		for z = -1, 1, 2 do
			block(V3(1.5, T, 1.5), CF(x * 7.25, T / 2, z * 7.25) * A(-z * 0.104, 0, x * 0.104))
		end
		block(V3(1.2, 15, 1.2), CF(x * 8.2, 7.5, -(END - 6.2)))
		block(V3(1.7, 18, 1.7), CF(x * 6.8, 9, -END))
	end
	block(V3(4, T - 1, 0.6), CF(0, T / 2 - 0.5, Rules.LADDER))
	-- Копна: ступенями, взойти можно
	block(V3(24, 1.5, 19), CF(0, 0.75, -(END + 21)))
	block(V3(17, 1.4, 11), CF(0, 2.2, -(END + 22.5)))
	block(V3(10, 1.2, 5), CF(0, 3.5, -(END + 24)))
end
local function build(parent: Folder, todo: { () -> () })
	folder = parent
	table.insert(todo, solid)
	for _, id in { "tower_body", "tower_rope" } do
		table.insert(todo, function()
			Rig.static(id, Rig.tall(id), Y, nil, folder)
		end)
	end
	table.insert(todo, function()
		Rig.static("tower_end", Rig.tall("tower_end"), Y * CF(0, 0, -END), nil, folder)
	end)
	table.insert(todo, function()
		for i = 1, 3 do
			local m = Rig.static("tower_print", Rig.tall("tower_print"), CF(), nil, folder)
			m.WorldPivot = CF()
			m:PivotTo(AWAY)
			prints[i] = { m = m, till = 0 }
		end
	end)
	table.insert(todo, function()
		gong = Rig.new("tower_bell", Rig.tall("tower_bell"))
		gong:place(Rules.AT * Man.gong(99))
	end)
	table.insert(todo, function()
		goose = Rig.new("tower_cart", Rig.tall("tower_cart"))
		goose:place(AWAY)
	end)
end

---------------------------------------------------------------------------
-- Игроки
---------------------------------------------------------------------------
local PLAIN: Man.Body = { k = 1, stand = 2, arm = 1 }
local function body(one: Place.One): Man.Body
	return { k = one.doll.k, stand = one.doll.d.stand, arm = one.doll.arm }
end
-- Кто с кем в одной гирлянде. Ушедшего заменяет обычный рост.
local function crew(m: Place.Mark, n: number): { Man.Body }
	local list = {}
	for i = 1, n do
		list[i] = PLAIN
	end
	for _, one in Place.all do
		local o = one.mark
		if o and o.place == "tower" and o.kind == m.kind and o.at == m.at and o.a % 10 == n then
			list[clamp(o.a // 10, 1, n)] = body(one)
		end
	end
	return list
end
local function train(m: Place.Mark): (number, number)
	local n = clamp(m.a % 10, 1, Rules.MEN)
	return n, clamp(m.a // 10, 1, n)
end
local function mine(one: Place.One): boolean
	return one.player == Env.player
end
local function front(i: number): number -- рост того, кто стоит впереди
	for _, one in Place.all do
		local o = one.mark
		if o and o.place == "tower" and o.kind == "hang" and o.a == i - 1 then
			return one.doll.k
		end
	end
	return 1
end
local function noise(one: Place.One, m: Place.Mark, t: number, dt: number, out: Man.Out)
	local once = Place.once
	local at = out.at
	if m.kind == "climb" then
		local walk = m.a / 100
		local u, fear = Man.up(m.b, t - walk)
		local step = math.floor(u * (Rules.TOP - 1) / Rules.RUNG)
		if t > walk and step ~= one.gap.step then
			one.gap.step = step
			hear(at.Position, "creak", 1.5 + 0.12 * (step % 3), 0.28)
			if step % 3 == 0 then
				Fx.burst(at * CF(0, 0.6, -0.8), 2, { color = WHITE, color2 = SNOW, size = 0.7, life = 0.7, speed = 3, smoke = true, spread = 40, gravity = 26 })
			end
		end
		if fear > 0.5 and once(one, "gulp", t, t) then
			hear(at.Position, "oops", 1.15, 0.6)
		elseif once(one, "top", (Rules.climb(m.b, walk)) - 0.25, t) then
			hear(at.Position, "land", 1.2, 0.5)
		end
		return
	elseif m.kind == "hang" then
		if m.a == 1 and ready > 0.9 and once(one, "bar", max(Rules.WALK, -m.b) + 0.3, t) then
			hear(at.Position, "timber", 1.5, 0.35)
		end
		return
	end
	local n, i = train(m)
	if m.kind == "drop" then
		local _, land, air = Man.fall(n, i, m.b, crew(m, n))
		if once(one, "let", 0, t) then
			hear(at.Position, "oops", 0.95, 0.8)
		elseif once(one, "flat", air, t) then
			local p = Y * CF(land)
			local mark = prints[printed % #prints + 1]
			printed += 1
			if mark then
				mark.till = Place.now() + 14
				mark.m:PivotTo(p)
			end
			hear(p.Position, "snow_hit", 0.8, 1)
			puff(p, 16, 2.6, 19, 80)
			lumps(p, 12, 26)
			if mine(one) then
				Fx.shake(0.6)
			end
		elseif once(one, "up", air + 2.3, t) then
			hear(at.Position, "snow_shake", 1.1, 0.7)
		end
		return
	end
	local stop, hit = Rules.stop(n), Rules.hit(n)
	if i == 1 then
		if once(one, "go", Rules.JUMP, t) then
			hear(at.Position, "bo_fly", 1.1, 0.9)
			hear(at.Position, "ride", 1.2, 0.6)
			puff(Y * CF(0, Rules.TOP, -6), 8, 1.4, 9)
		elseif once(one, "stop", stop, t) then
			hear(at.Position, "timber", 0.9, 0.9)
		elseif once(one, "hit", hit, t) then
			-- Слышит весь лагерь
			local b = Y * CF(Rules.BELL)
			Sound.play("bong", 0.6, 1)
			hear(b.Position, "bong", 0.9, 1, 260)
			Fx.burst(b * CF(0, 1, 2.8), 16, { color = GOLD, color2 = WHITE, size = 1.3, life = 0.9, speed = 26, spread = 90, gravity = 16 })
			puff(Y * CF(0, 18.5, -END), 12, 2.2, 8, 90)
			if mine(one) then
				Fx.shake(0.9)
			end
		end
		local e = t - hit
		if Rules.ending(m.b) == "flip" then
			if once(one, "land", hit + 0.92, t) then
				hear(at.Position, "land", 1, 0.8)
				puff(at, 9, 1.7, 13)
			elseif once(one, "yes", hit + 2.95, t) then
				hear(at.Position, "win", 1.1, 0.5)
				Fx.burst(at * CF(0, 6, 0), 10, { color = GOLD, color2 = WHITE, size = 1.1, life = 0.8, speed = 14, spread = 90, gravity = 18 })
			end
		else
			if once(one, "peel", hit + 1.15, t) then
				hear(at.Position, "vine", 0.8, 0.6)
			elseif once(one, "sit", hit + 1.85, t) then
				hear(at.Position, "land", 0.9, 0.8)
				puff(at, 10, 1.8, 13)
			end
			if e > 1.9 and e < 2.8 then
				one.gap.star = ((one.gap.star :: number?) or 0) + dt
				if one.gap.star > 0.16 then
					one.gap.star = 0
					local head = one.doll.man.head :: CFrame?
					if head then
						Fx.burst(CF(head.Position + V3(1.5 * sin(e * 7), 1.5, 1.5 * math.cos(e * 7))), 1, { color = GOLD, color2 = WHITE, size = 0.8, life = 0.6, speed = 2, spread = 40, gravity = 0 })
					end
				end
			end
		end
	else
		local slip = stop + Rules.SLIP
		if once(one, "yank", Rules.JUMP + Rules.YANK * (i - 1), t) then
			hear(at.Position, "oops", 1.1 + 0.15 * i, 0.7)
		elseif once(one, "dig", slip + 0.62, t) then
			hear(at.Position, "snow_hit", 0.8, 1)
			puff(at * CF(0, 1, 0), 16, 2.8, 20, 80)
			lumps(at * CF(0, 1, 0), 14, 30)
			if mine(one) then
				Fx.shake(0.7)
			end
		elseif once(one, "pull", slip + 1.67, t) then
			hear(at.Position, "snow_out", 1.1, 0.8)
			puff(at * CF(0, 1, 0), 10, 1.9, 15)
		elseif once(one, "shake", slip + 2.4, t) then
			hear(at.Position, "snow_shake", 1.05, 0.8)
			lumps(at * CF(0, 4, 0), 10, 16)
		end
	end
	-- Ветер в ушах, искры из-под колёс
	if t > Rules.JUMP and t < stop then
		local d, v = Rules.gone(n, t)
		if i == 1 then
			one.gap.spark = ((one.gap.spark :: number?) or 0) + dt * v * 0.22
			if one.gap.spark > 1 then
				one.gap.spark = 0
				Fx.burst(Y * CF(0, Rules.rope(d) + 0.5, -d + 1) * A(1.3, 0, 0), 1, { color = GOLD, color2 = Color3.fromHex("FF9F2E"), size = 0.55, life = 0.35, speed = 14, spread = 40, gravity = 30 })
			end
		end
		if mine(one) then
			local wind = math.floor(t / 0.5)
			if wind ~= one.gap.wind then
				one.gap.wind = wind
				hear(at.Position, "snow_kick", 0.7 + v * 0.012, 0.3)
			end
		end
		-- Нижнего волочит по снегу
		if i == n and n > 1 and Y:PointToObjectSpace(at.Position).Y < 0.7 then
			one.gap.wake = ((one.gap.wake :: number?) or 0) + dt * 22
			if one.gap.wake > 1 then
				one.gap.wake = 0
				Fx.burst(CF(at.Position) * Y.Rotation * CF(0, 0.4, 0) * A(0.9, 0, 0), 2, { color = WHITE, color2 = SNOW, size = 1.8, life = 0.7, speed = 15, smoke = true, spread = 50, gravity = 22 })
			end
		end
	end
end
local function pose(one: Place.One, m: Place.Mark, t: number, dt: number): (CFrame, Stance.Spec, any, string, number?)
	local out: Man.Out
	if m.kind == "climb" then
		out = Man.climb(m.b, max(m.a / 100, 0.1), t, one.start, body(one))
	elseif m.kind == "hang" then
		local i = clamp(m.a, 1, Rules.MEN)
		local from, walk = Rules.waits(m.b)
		out = Man.wait(i, from, walk, t, one.start, body(one), front(i), ready)
	else
		local n, i = train(m)
		local all = crew(m, n)
		if m.kind == "drop" then
			out = Man.drop(n, i, m.b, t, all)
		else
			out = Man.zip(n, i, max(t, 0), m.b, all, ready)
			if m.at > trip.at then
				trip = { at = m.at, n = n, roll = m.b }
			end
		end
	end
	noise(one, m, t, dt, out)
	one.gap.out = out
	return out.at, out.s, out.o, out.name, out.soft
end

-- Гусь: ждёт у края и чистит перья, в пути машет изо всех сил, обратно летит налегке.
local spun = 0
local function fly(rig: Rig.Rig, now: number, dt: number)
	local t = now - trip.at
	local stop = Rules.stop(trip.n)
	local d, v, turn, flap, high = Rules.FROM, 0, 0, 0.12 * sin(now % 600 * 1.7), 0
	local nod, tilt = 0.12 * sin(now % 600 * 2.3), 0
	ready = 1
	if t < stop + 2.4 then
		d, v = Rules.gone(trip.n, max(t, 0))
		flap = 0.25 + 0.55 * sin(t * (8 + v * 0.4)) * ease(v / 14)
		nod = -0.35 * ease(v / 30)
		if t > stop then -- тележка в упоре, гуся тряхнуло
			local e = t - stop
			nod, flap = 1.1 * exp(-3 * e) * math.cos(13 * e), 0.9 * exp(-1.6 * e) + 0.1
			tilt = -0.5 * exp(-5 * e) * math.cos(14 * e)
		end
	elseif t < stop + 2.4 + BACK then
		local u = ease((t - stop - 2.4) / BACK)
		d = Rules.LONG + (Rules.FROM - Rules.LONG) * u
		v = -60 * u * (1 - u) * 4
		turn = math.pi * ease((t - stop - 2.4) / 0.5) * (1 - ease((t - stop - 1.9 - BACK) / 0.5))
		flap = 0.3 + 0.7 * sin(t * 15)
		ready = 0
	end
	local slope = (Rules.rope(d + 1) - Rules.rope(d - 1)) / 2
	spun += v * dt
	rig:set("WingL", 0, 0, flap)
	rig:set("WingR", 0, 0, -flap)
	rig:set("Head", nod, 0, 0)
	-- Ручка висит отвесно за ладонями первого
	local swing = 0
	if t > Rules.JUMP and t < stop + Rules.KICK then
		local fwd = Rules.swing(trip.n, 1, t)
		swing = fwd * 0.35
	end
	rig:set("Bar", swing, 0, 0)
	rig:place(Y * CF(0, Rules.rope(d) + high, -d) * A(math.atan(slope) + tilt, turn, 0))
end
local rested = true
local function toll(rig: Rig.Rig, now: number)
	local e = now - trip.at - Rules.hit(trip.n)
	if e < 0 or e > 14 then
		if not rested then
			rested = true
			rig:set("Clap", 0)
			rig:place(Y * CF(0, Rules.BELLTOP, Rules.BELL.Z))
		end
		return
	end
	rested = false
	rig:set("Clap", -0.8 * Rules.ring(e - 0.18))
	rig:place(Y * Man.gong(e))
end
local rang = 0
local first = true
local function step(dt: number, now: number)
	if goose then
		fly(goose, now, dt)
	end
	for _, m in prints do -- заметает: след уходит под снег
		if m.till > 0 and now > m.till then
			m.till = 0
			m.m:PivotTo(AWAY)
		end
	end
	if gong then
		if first then
			first, rested = false, false
		end
		toll(gong, now)
		-- Ещё два отзвука, всё тише
		local e = now - trip.at - Rules.hit(trip.n)
		local k = if e > 0 then math.floor(e / 1.26) else 0
		if k ~= rang then
			rang = k
			if k > 0 and k < 5 then
				hear((Y * CF(Rules.BELL)).Position, "bong", 0.62, 0.55 / k, 200)
			end
		end
	end
end
local function after(_: number, _: number)
	local cap = 0
	for _, one in Place.all do
		local m = one.mark
		local out = one.gap.out :: Man.Out?
		local head = one.doll.man.head
		if m and m.place == "tower" and out and out.snow and out.snow > 0 and head then
			cap += 1
			local p = caps[cap]
			if not p then
				p = Make.part(V3(1, 1, 1), AWAY, WHITE, folder, nil, Enum.PartType.Ball)
				p.CastShadow = false
				caps[cap] = p
			end
			p.Size = V3(1.3, 0.8, 1.3) * one.doll.k
			p.CFrame = head * CF(0, 0.55 * one.doll.k, 0) * A(0.2, 0, 0.12)
		end
	end
	for i = cap + 1, #caps do
		caps[i].CFrame = AWAY
	end
end
local function offer(p: Vector3): Place.Offer?
	local l = Y:PointToObjectSpace(p)
	if l.Y < 8 then
		local d = (l - V3(0, 3, Rules.LADDER + 2)).Magnitude
		if d > Rules.REACH - 3 then
			return nil
		end
		return { key = "tower:up", at = Y * Rules.FOOT, high = 5, long = 1, icon = "tower_climb", say = "tower_up", use = "climb", a = 0 }
	elseif l.Y > Rules.TOP and math.abs(l.X) < 8 and math.abs(l.Z) < 9 then
		local n = 0
		for _, one in Place.all do
			local m = one.mark
			if m and m.place == "tower" and m.kind == "hang" then
				n = max(n, m.a)
			end
		end
		if n >= Rules.MEN then
			return nil
		end
		return { key = "tower:" .. n, at = Y * Rules.spot(n + 1), high = 4.6, long = 1, icon = "tower_cart", say = if n > 0 then "tower_join" else "tower_go", use = "hang", a = 0 }
	end
	return nil
end

---------------------------------------------------------------------------
-- Камера
---------------------------------------------------------------------------
local function view(one: Place.One, m: Place.Mark, t: number): (CFrame?, number)
	local at: Vector3, to: Vector3, fov = V3(5.4, Rules.TOP + 5, -14.5), V3(-0.3, Rules.TOP + 3.3, -3), 56
	if m.kind == "climb" then
		local walk = m.a / 100
		local e = t - walk
		local u, fear = Man.up(m.b, e)
		local y = u * (Rules.TOP - 1)
		local over = ease((t - (Rules.climb(m.b, walk)) + Rules.OVER) / Rules.OVER)
		-- Глянул вниз: и мы глядим сверху, как далеко снег
		local from = V3(8.5, max(3, y + 1.2), Rules.LADDER + 11):Lerp(V3(1.7, y + 9.5, Rules.LADDER + 3.4), fear):Lerp(V3(5.5, Rules.TOP + 6.5, Rules.LADDER + 7), over)
		local see = V3(0, y + 4.4, Rules.LADDER):Lerp(V3(0.2, y - 6, Rules.LADDER + 1.6), fear):Lerp(V3(0, Rules.TOP + 3, 1), over)
		return CFrame.lookAt(Y * from, Y * see), 58 + 14 * fear
	end
	if m.kind == "hang" then
		return CFrame.lookAt(Y * (at :: Vector3), Y * (to :: Vector3)), fov
	end
	local n, i = train(m)
	if m.kind == "drop" then
		local _, land, air = Man.fall(n, i, m.b, crew(m, n))
		local man = Y:PointToObjectSpace(one.shown.Position)
		local w = ease((t - air * 0.5) / 0.8)
		at = V3(man.X + 15, max(land.Y + 5, man.Y + 1), man.Z - 6):Lerp(land + V3(8, 5.5, -9), w)
		return CFrame.lookAt(Y * at, Y * (man + V3(0, 2.4, 0)):Lerp(land + V3(0, 1.6, 0), w)), 58
	end
	local all = crew(m, n)
	local d = Rules.gone(n, t)
	local hand, rot = Man.link(n, 1, min(t, Rules.stop(n)), all)
	local size = 4.4 + 4 * (n - 1) -- высота гирлянды
	local mid = hand + rot:VectorToWorldSpace(V3(0, -size * 0.5, 0))
	-- Летим рядом, чуть впереди: видно и лица, и лагерь за ними
	local w = ease((t - Rules.JUMP + 0.25) / 1.25)
	local by = mid + V3(12.5 + 2.6 * (n - 1), 1.2, -7.5 + 3 * sin(t * 0.5))
	at, to, fov = at:Lerp(by, w), to:Lerp(mid + V3(0, 0.4, 0), w), fov + 8 * w
	-- Колокол встречаем сбоку
	local q = ease((d - (Rules.LONG - 44)) / 40)
	at, to, fov = at:Lerp(V3(13.5, 7.4, -(Rules.LONG - 7.5)), q), to:Lerp(V3(0, 9.2, -(Rules.LONG + 2.5)):Lerp(mid, 0.45), q), fov + (56 - fov) * q
	local e = t - Rules.hit(n)
	if e > 0 then
		local x = ease((e - 0.55) / 0.9)
		if i > 1 then
			local out = ease((e - 1.6) / 1)
			local land = Rules.LANDS[i]
			at = at:Lerp(V3(land.X + (if i == 2 then -13 else 13), 7.5, land.Z + 9), x):Lerp(Rules.OUTS[i] + V3(if i == 2 then -9 else 9, 5, 10), out)
			to = to:Lerp(V3(land.X, 3.2, land.Z - 3), x):Lerp(Rules.OUTS[i] + V3(0, 2.4, 0), out)
		elseif Rules.ending(m.b) == "flip" then
			at, to = at:Lerp(V3(6, 5.2, -(Rules.LONG + 0.5)), x), to:Lerp(V3(0, 3.8, -(Rules.LONG - 10.5)), x)
		end
	end
	if i == 1 and Rules.ending(m.b) == "splat" and e > -0.4 then
		-- Лепёшка: камера в самих воротах, сбоку от каната. Видны весь колокол, прилипший и друзья в копне за колоколом
		local x = ease((e + 0.4) / 0.65)
		at, to, fov = (at :: Vector3):Lerp(V3(6, 5.4, -(Rules.LONG + 0.2)), x), (to :: Vector3):Lerp(V3(0.4, 7.4, -(Rules.LONG + 9.5)), x), fov + 12 * x
		-- Сполз: взгляд опускается вместе с ним, потом камера обходит к лицу
		x = ease((e - 1.3) / 0.5)
		to, fov = (to :: Vector3):Lerp(V3(0, 2.7, -(Rules.LONG + 1.6)), x), fov - 6 * x
		x = ease((e - 1.85) / 1)
		at, fov = (at :: Vector3):Lerp(V3(5.4, 4.2, -(Rules.LONG + 6.4)), x), fov - 6 * x
	end
	return CFrame.lookAt(Y * (at :: Vector3), Y * (to :: Vector3)), fov
end
local function jump(_: Place.One, m: Place.Mark, t: number): string?
	if m.kind == "climb" or m.kind == "hang" then
		return "out"
	elseif m.kind == "zip" then
		local n = train(m)
		if t < Rules.JUMP * 0.45 or t > Rules.hit(n) + Rules.FREE then
			return "out"
		elseif t > Rules.JUMP + 0.65 and t < Rules.stop(n) - 0.6 then
			return "drop"
		end
	end
	return "stay"
end
local function roam(m: Place.Mark, t: number): boolean
	if m.kind == "hang" then
		return true
	elseif m.kind == "zip" then
		return t > Rules.hit((train(m))) + Rules.LAND - 0.7
	end
	return false
end
local function leave(_: Place.One, m: Place.Mark): CFrame?
	if m.kind == "climb" then
		if Place.now() - m.at > (Rules.climb(m.b, m.a / 100)) - 0.6 then
			return Y * Rules.HOME
		end
	elseif m.kind == "hang" then
		return Y * Rules.spot(m.a) * CF(0, 0, 1)
	end
	return nil
end
function Tower.init()
	Place.add("tower", { at = (Y * CF(0, 0, -Rules.LONG / 2)).Position, far = 330, idle = (Y * CF(0, Rules.TOP, 0)).Position, build = build, pose = pose, view = view, jump = jump, roam = roam, leave = leave, offer = offer, step = step, after = after })
end
return Tower
