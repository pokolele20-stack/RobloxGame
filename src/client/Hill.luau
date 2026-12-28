--!strict
-- Горка в лагере: постройка, ватрушки, камера, звук, снег из-под бортов, кнопка у следующей свободной ватрушки. Позы в HillMan, форма и поезд в Shared/Hill.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Rules = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Hill"))
local Env = require(script.Parent.Env)
local Fx = require(script.Parent.Fx)
local Make = require(script.Parent.Make)
local Man = require(script.Parent.HillMan)
local Place = require(script.Parent.Place)
local Rig = require(script.Parent.Rig)
local Sound = require(script.Parent.Sound)
local Stance = require(script.Parent.Stance)

local Hill = {}
local V3, CF, A = Vector3.new, CFrame.new, CFrame.Angles
local clamp, max, min, sin = math.clamp, math.max, math.min, math.sin
local ease = Stance.ease
local Y = Rules.AT
local WHITE, SNOW = Color3.new(1, 1, 1), Color3.fromHex("EAF4FF")
local AWAY = CF(0, -500, 0)

local folder: Folder
type Ring = { parts: { { part: BasePart, rest: CFrame, size: Vector3 } }, busy: boolean, out: boolean }
local rings: { { Ring } } = { {}, {}, {}, {}, {} } -- по цвету места
local caps: { Part } = {}
local STACK, ONTOP = V3(11.5, Rules.TOP + 4.85, Rules.BACK - 6.5), 0.4 -- верх стопки запасных (kit_hill.py), сколько там полежала
local spare = 0 -- какое место ждёт следующего
local spareIn = 0
local built = false

local function hear(at: Vector3, name: string, pitch: number?, loud: number?)
	local w = 1 - clamp(((at - Env.camera().CFrame.Position).Magnitude - 50) / 90, 0, 1)
	if w > 0.02 then
		Sound.play(name, pitch, (loud or 1) * w)
	end
end
local function puff(at: CFrame, n: number, size: number, speed: number, spread: number?)
	Fx.burst(at, n, { color = WHITE, color2 = SNOW, size = size, life = 0.8, speed = speed, smoke = true, spread = spread or 60, gravity = 14 })
end
local function lumps(at: CFrame, n: number, speed: number) -- комья летят выше пыли
	Fx.burst(at, n, { color = WHITE, color2 = Color3.fromHex("CFE6FF"), size = 0.9, life = 1, speed = speed, spread = 55, gravity = 60 })
end

---------------------------------------------------------------------------
-- Постройка
---------------------------------------------------------------------------
local function block(size: Vector3, at: CFrame)
	local p = Make.part(size, Y * at, WHITE, folder)
	p.Transparency, p.CastShadow, p.CanCollide, p.CanQuery, p.CanTouch, p.Name = 1, false, true, true, false, "Firm"
end
local function solid()
	local H = Rules.HALF
	block(V3(H * 2, 6, Rules.BACK + 0.3), CF(0, Rules.TOP - 3, Rules.BACK / 2))
	block(V3(H * 2, Rules.TOP - 5, 1.5), CF(0, Rules.TOP / 2 - 2.5, Rules.BACK - 0.75))
	-- Склон плитами по форме, под каждой стенка по бокам
	local STEP = 6.2
	for i = 0, 10 do
		local a, b = i * STEP, min((i + 1) * STEP, Rules.FOOT)
		local ya, yb = Rules.ground(a), Rules.ground(b)
		local p, q = V3(0, ya, -a), V3(0, yb, -b)
		local long = (q - p).Magnitude
		block(V3(H * 2, 3, long + 0.35), CFrame.lookAt((p + q) / 2, q) * CF(0, -1.5, 0))
		local low = min(ya, yb) - 2.4
		if low > 1 then
			for s = -1, 1, 2 do
				block(V3(1.5, low, b - a), CF(s * (H - 0.75), low / 2, -(a + b) / 2))
			end
		end
	end
	-- Щели в пол-шага за вершиной и у края соседнего уступа: туда не провалиться
	block(V3(5, 22, 4), Y:Inverse() * CF(303, 11, 201.5))
	block(V3(13, 9, 4), Y:Inverse() * CF(257, 4.5, 179))
	-- Трамплин
	local y0, y1 = Rules.height(72), Rules.height(Rules.LIP)
	local a, b = V3(0, y0, -73), V3(0, y1, -Rules.LIP)
	block(V3(10.6, 2, (b - a).Magnitude), CFrame.lookAt((a + b) / 2, b) * CF(0, -1.05, 0))
	block(V3(10.6, y1 - 0.4, 3), CF(0, (y1 - 0.4) / 2, -Rules.LIP + 1.5))
	-- Сугроб: ступенями, взойти можно, провалиться нельзя
	local D = Rules.DRIFT
	block(V3(38, 1.8, 24), CF(D + V3(0, 0.9, -1)))
	block(V3(27, 1.8, 16), CF(D + V3(0, 2.7, -3)))
	block(V3(17, 1.4, 10), CF(D + V3(0, 4.3, -4.5)))
end
local function ring(i: number): Ring
	local id = "hill_tube" .. i
	local m = Rig.static(id, Rig.tall(id), CF(), nil, folder)
	local r: Ring = { parts = {}, busy = false, out = false }
	for _, p in m:GetChildren() do
		if p:IsA("BasePart") then
			p.CanCollide, p.CanQuery, p.CanTouch = false, false, false
			table.insert(r.parts, { part = p, rest = p.CFrame, size = p.Size })
			p.CFrame = AWAY
		end
	end
	return r
end
local function put(r: Ring, t: Man.Tube)
	local at = Y * t.at
	local k = V3(t.wide, t.high, t.wide)
	for _, p in r.parts do
		if t.wide ~= 1 or t.high ~= 1 or p.part.Size ~= p.size then
			p.part.Size = p.size * k
		end
		table.insert(Rig.moveParts, p.part)
		table.insert(Rig.moveFrames, at * CF(p.rest.Position * k) * p.rest.Rotation)
	end
end
local function build(parent: Folder, todo: { () -> () })
	folder = parent
	table.insert(todo, solid)
	for _, id in { "hill_body", "hill_gate" } do
		table.insert(todo, function()
			Rig.static(id, Rig.tall(id), Y, nil, folder)
		end)
	end
	table.insert(todo, function()
		Rig.static("hill_drift", Rig.tall("hill_drift"), Y * CF(Rules.DRIFT), nil, folder)
	end)
	for i = 1, Rules.SEATS do
		table.insert(todo, function()
			rings[i][1] = ring(i)
			built = i == Rules.SEATS
		end)
	end
end
local function take(i: number): Ring
	for _, r in rings[i] do
		if not r.busy then
			r.busy = true
			return r
		end
	end
	local r = ring(i)
	r.busy = true
	table.insert(rings[i], r)
	return r
end

---------------------------------------------------------------------------
-- Игроки
---------------------------------------------------------------------------
local function train(m: Place.Mark): (number, number)
	return clamp(m.a % 10, 1, Rules.SEATS), clamp(m.a // 10, 1, clamp(m.a % 10, 1, Rules.SEATS))
end
local function mine(one: Place.One): boolean
	return one.player == Env.player
end
local function noise(one: Place.One, m: Place.Mark, t: number, dt: number, out: Man.Out)
	local once = Place.once
	local at = out.at
	if m.kind == "sit" then
		local from, long = Rules.seated(m.b)
		if from == 0 and once(one, "plop", long + Rules.PLOP, t) then
			hear(at.Position, "boing", 1.1, 0.5)
			hear(at.Position, "land", 1.4, 0.5)
			puff(Y * Rules.seat(m.a), 6, 1.2, 9)
		end
		return
	elseif m.kind == "spill" then
		if once(one, "off", 0, t) then
			hear(at.Position, "oops", 1.2, 0.8)
		elseif once(one, "one", 0.5, t) or once(one, "two", 0.95, t) then
			hear(at.Position, "snow_hit", 0.9, 0.7)
			puff(at * CF(0, 1, 0), 9, 1.8, 14, 90)
		elseif once(one, "get", 2.3, t) then
			hear(at.Position, "snow_shake", 1.1, 0.7)
		end
		return
	end
	local n, i = train(m)
	local jump, hit = Rules.jump(n, i), Rules.hit(n, i)
	local e = t - hit
	if t < hit then
		if i == 1 and (once(one, "r1", 0.2, t) or once(one, "r2", 0.55, t)) then
			hear(at.Position, "creak", 1.3, 0.5)
		elseif i == n and once(one, "go", 0.85, t) then
			hear(at.Position, "snow_throw", 0.9, 0.9)
			hear(at.Position, "oops", 1.35, 0.4)
		elseif i == n and n > 1 and once(one, "dive", 1.7, t) then
			hear(at.Position, "land", 1.3, 0.6)
		elseif once(one, "lip", jump.at, t) then
			hear(at.Position, "boing", 0.75 + 0.06 * i, 0.9)
			hear(at.Position, "bo_fly", 1.3, 0.8)
			puff(at, 10, 1.6, 16)
		end
		local d = -(Y:PointToObjectSpace(at.Position)).Z
		for _, k in { 27, 45 } do
			if t < jump.at and d > k + 7 and once(one, "bump" .. k, t, t) then
				hear(at.Position, "land", 1.2, 0.5)
				puff(Y * CF(Rules.bend(d), Rules.height(d), -d), 6, 1.4, 11)
			end
		end
		-- Снег из-под бортов: на вираже больше
		local _, v = Rules.gone(n, t)
		if t > Rules.PUSH and t < jump.at and v > 12 then
			one.gap.spray = ((one.gap.spray :: number?) or 0) + dt * (6 + v * 0.6)
			if one.gap.spray > 1 then
				one.gap.spray = 0
				local side = if sin(d / Rules.FOOT * 6.28) > 0 then 1 else -1
				local tube = Y * (Rules.tube(n, i, t))
				Fx.burst(tube * CF(side * 2, 0.4, 0.8) * A(0.5, 0, -side * 0.7), 2, { color = WHITE, color2 = SNOW, size = 1.7, life = 0.6, speed = 15, smoke = true, spread = 24, gravity = 18 })
			end
			if mine(one) then
				local wind = math.floor(t / 0.42)
				if once(one, "wind" .. wind, wind * 0.42, t) then
					hear(at.Position, "snow_kick", 0.7 + v * 0.02, 0.3)
				end
			end
		end
		return
	end
	local kind, hoop = Rules.ending(m.b)
	local spot = Y * CF(Rules.SPOTS[i])
	if once(one, "hit", hit, t) then
		hear(spot.Position, "snow_hit", 0.7, 1)
		hear(spot.Position, "snow_man", 0.8, 0.8)
		puff(spot, 18, 3, 22, 70)
		lumps(spot, 16, 34)
		if mine(one) then
			Fx.shake(0.7)
		end
	elseif kind == "tada" then
		if once(one, "ok", hit + 1.95, t) then
			hear(at.Position, "win", 1.1, 0.5)
			Fx.burst(at * CF(0, 6, 0), 10, { color = Color3.fromHex("FFD93D"), color2 = WHITE, size = 1.1, life = 0.8, speed = 14, spread = 90, gravity = 18 })
		end
	elseif once(one, "ring", hit + Man.HOOP, t) then
		if hoop then
			hear(spot.Position, "bong", if kind == "legs" then 1.3 else 1.1, 0.8)
			hear(spot.Position, "boing", 1.4, 0.5)
			Fx.burst(spot * CF(0, 2, 0), 9, { color = Color3.fromHex("FFD93D"), color2 = WHITE, size = 1, life = 0.7, speed = 12, spread = 90, gravity = 10 })
		else
			hear(spot.Position, "land", 1.1, 0.5)
		end
	elseif once(one, "pop", hit + Man.POP, t) then
		hear(spot.Position, "snow_out", 1, 0.9)
		puff(spot, 14, 2.2, 20, 60)
		lumps(spot, 12, 28)
	elseif once(one, "sat", hit + Man.SAT, t) then
		hear(at.Position, "boing", 1, 0.5)
		puff(at, 7, 1.5, 11)
	elseif once(one, "shake", hit + Man.SAT + 0.3, t) then
		hear(at.Position, "snow_shake", 1, 0.8)
		lumps(at * CF(0, 4.4, 0), 10, 16)
	elseif once(one, "slide", hit + Man.SLIDE, t) then
		hear(at.Position, "snow_throw", 0.8, 0.7)
	elseif once(one, "down", hit + Man.DOWN + 0.02, t) then
		puff(at, 8, 1.6, 12)
		hear(at.Position, "land", 1.2, 0.5)
	elseif hoop and once(one, "flat", hit + Rules.REST - 0.6, t) then
		hear(at.Position, "steam", 1.5, 0.35)
	end
	local _ = e
end
local function pose(one: Place.One, m: Place.Mark, t: number, dt: number): (CFrame, Stance.Spec, any, string, number?)
	local b: Man.Body = { k = one.doll.k, stand = one.doll.d.stand }
	local out: Man.Out
	if m.kind == "sit" then
		local from, long = Rules.seated(m.b)
		out = Man.sit(clamp(m.a, 1, Rules.SEATS), from, t, long, one.start, b)
	else
		local n, i = train(m)
		out = if m.kind == "spill" then Man.spill(n, i, m.b, t, b) else Man.ride(n, i, max(t, 0), m.b, b)
	end
	noise(one, m, t, dt, out)
	one.gap.out = out
	return out.at, out.s, out.o, out.name, out.soft
end
local function after(dt: number, now: number)
	for _, list in rings do
		for _, r in list do
			r.busy = false
		end
	end
	local waiting = 0
	local clear = true -- поезд ушёл с площадки
	local cap = 0
	for _, one in Place.all do
		local m = one.mark
		if m and m.place == "hill" then
			local t = now - m.at
			if m.kind == "sit" then
				local i = clamp(m.a, 1, Rules.SEATS)
				waiting = max(waiting, i)
				local from, long = Rules.seated(m.b)
				put(take(i), Man.parked(i, from, t, if from > 0 then 0.5 else long + Rules.PLOP))
			else
				local n, i = train(m)
				clear = clear and Rules.gone(n, max(t, 0)) - Rules.gone(n, 0) > Rules.GAP * n + 1
				if m.kind == "spill" then -- пустая едет дальше сама
					local at, kind = Rules.tube(n, i, t + m.b)
					if kind ~= "stuck" then
						put(take(i), { at = at, wide = 1, high = 1 })
					end
				else
					local roll = m.b
					local tube = Man.tube(n, i, max(t, 0), roll)
					if tube.high > 0.05 then
						put(take(i), tube)
					end
				end
			end
			local out = one.gap.out :: Man.Out?
			local head = one.doll.man.head
			if out and out.snow and head then
				cap += 1
				local p = caps[cap]
				if not p then
					p = Make.part(V3(1, 1, 1), AWAY, WHITE, folder, nil, Enum.PartType.Ball)
					p.CastShadow = false
					caps[cap] = p
				end
				p.Size = V3(1.5, 1.0, 1.5) * one.doll.k
				p.CFrame = head * CF(0, 0.55 * one.doll.k, 0) * A(0.2, 0, 0.12)
			end
		end
	end
	for i = cap + 1, #caps do
		caps[i].CFrame = AWAY
	end
	-- Следующая лежит на самом верху стопки. Поезд ушёл: спрыгивает к своему месту поверх остальных
	if built and waiting < Rules.SEATS then
		local i = waiting + 1
		local r = take(i)
		if i ~= spare then
			spare, spareIn = i, 0
		end
		spareIn = if clear then spareIn + dt else min(spareIn + dt, ONTOP)
		local pop = clamp(spareIn / 0.22, 0, 1)
		local w = spareIn - ONTOP
		local crouch = Man.bell(w, 0, 0.14, 0.18, 0.26) -- присела и прыгнула
		local u = clamp((w - 0.2) / 0.62, 0, 1)
		local home = Rules.seat(i)
		local at = CF(STACK:Lerp(home.Position, u) + V3(0, 4 * 3 * u * (1 - u), 0)) * A(0.5 * sin(2 * math.pi * u), 2 * math.pi * (1 - ease(u)), 0)
		local q = max(0, w - 0.82)
		local hop = 0.16 * max(0, sin(now % 60 * 2.1)) ^ 6 -- изредка подпрыгивает: зовёт
		local squash = 0.28 * math.exp(-7 * q) * math.cos(16 * q) * (if u >= 1 then 1 else 0) + 0.3 * crouch
		local big = pop + 0.25 * sin(math.pi * pop)
		put(r, { at = at * CF(0, if u >= 1 then hop * 2 else 0, 0), wide = big * (1 + squash * 0.4), high = big * (1 - squash) })
	else
		spare = 0
	end
	for _, list in rings do
		for _, r in list do
			if not r.busy and not r.out then
				r.out = true
				put(r, { at = CF(0, -500, 0), wide = 1, high = 1 })
			elseif r.busy then
				r.out = false
			end
		end
	end
end
local function offer(p: Vector3): Place.Offer?
	if (p - Y * V3(0, Rules.TOP, 8)).Magnitude > 30 or p.Y < Rules.TOP - 3 then
		return nil
	end
	local n = 0
	for _, one in Place.all do
		local m = one.mark
		if m and m.place == "hill" and m.kind == "sit" then
			n = max(n, m.a)
		end
	end
	if n >= Rules.SEATS then
		return nil
	end
	local at = Y * Rules.seat(n + 1)
	if (at.Position + V3(0, 3, 0) - p).Magnitude > Rules.REACH - 2 then
		return nil
	end
	return { key = "hill:" .. n, at = at, high = 3.2, long = 2, icon = "hill_tube1", say = if n > 0 then "hill_join" else "hill_go", use = "sit", a = 0 }
end

---------------------------------------------------------------------------
-- Камера: лица наверху, погоня за спиной, а прыжок встречаем внизу, лицом к летящим
---------------------------------------------------------------------------
local FRONT = V3(13, 9.5, -160)
local function view(one: Place.One, m: Place.Mark, t: number): (CFrame?, number)
	local top, see = V3(-7, Rules.TOP + 3.6, -9.5), V3(0.8, Rules.TOP + 1.7, 4)
	local at: Vector3, to: Vector3, fov = top, see, 56
	if m.kind ~= "sit" then
		local n, i = train(m)
		local time = if m.kind == "spill" then m.b + t else max(t, 0)
		local tube, kind = Rules.tube(n, i, time)
		local p = tube.Position
		-- Едем перед поездом спиной вперёд: видны все лица разом, и до самого сугроба камера не разворачивается
		local head = Rules.tube(n, 1, min(time, Rules.jump(n, 1).at - 0.05)).Position
		local d = min(-head.Z, Rules.LIP - 12) + 10.5
		local chase = V3(-5.6, Rules.height(min(d, Rules.FOOT)) + 5 + 0.06 * max(0, d - 50), -d)
		local ahead = p:Lerp(head, if n > 1 and i > 1 then 0.35 else 0) + V3(0, 1.5, 0)
		local w = ease((time - Rules.PUSH + 0.75) / 1.1)
		at, to, fov = at:Lerp(chase, w), to:Lerp(ahead, w), 56 + 14 * w
		if m.kind == "spill" then
			-- Спрыгнул: камера бросает поезд и провожает его кубарем до снега
			local man = Y:PointToObjectSpace(one.shown.Position)
			local q = ease(t / 0.6)
			at, to, fov = at:Lerp(man + V3(-7.5, 6, -11), q), to:Lerp(man + V3(0, 1.8, 0), q), fov + (54 - fov) * q
		else
			local jump = Rules.jump(n, i)
			local q = ease((time - jump.at + 0.7) / 0.9)
			local spot = Rules.SPOTS[i]
			local hit = Rules.hit(n, i)
			local close = ease((time - hit - 0.1) / 1.1)
			local out = ease((time - hit - Man.SLIDE) / 0.9)
			local eye: Vector3 = FRONT:Lerp(V3(spot.X * 0.8 + 6, 8.4, -149.5), close):Lerp(V3(Rules.OUT[i].X * 0.8 + 8, 8, -168), out)
			local look: Vector3 = (if kind == "stuck" then spot + V3(0, 1.6, 0) else p + V3(0, 1, 0)):Lerp(Rules.OUT[i] + V3(0, 3, 0), out)
			if Rules.ending(m.b) == "tada" then -- едет стоя и сходит сам: камера с ним
				local man = Y:PointToObjectSpace(one.shown.Position)
				eye = eye:Lerp(man + V3(6.5, 4.6, -13), close)
				look = look:Lerp(man + V3(0, 2.6, 0), close)
			end
			at, to = at:Lerp(eye :: Vector3, q) + V3(0, 6 * sin(math.pi * q) ^ 2, 0), to:Lerp(look :: Vector3, q)
			fov += (clamp(math.deg(2 * math.atan((8.5 + 1.5 * out) / (look - at).Magnitude)), 15, 48) - fov) * min(1, q * 2.2) -- далеко: длинный объектив, люди в кадре всегда крупно
		end
	end
	return CFrame.lookAt(Y * (at :: Vector3), Y * (to :: Vector3)), fov
end
local function jump(_: Place.One, m: Place.Mark, t: number): string?
	if m.kind == "sit" then
		return "out"
	elseif m.kind == "ride" then
		local n, i = train(m)
		if t < Rules.PUSH or t > Rules.hit(n, i) + Rules.SIT then
			return "out"
		elseif t < Rules.jump(n, i).at - 0.35 then
			return "spill"
		end
	end
	return "stay"
end
local function roam(m: Place.Mark, t: number): boolean
	if m.kind == "sit" then
		return true
	elseif m.kind == "ride" then
		local n, i = train(m)
		return t > Rules.hit(n, i) + (if Rules.ending(m.b) == "tada" then 2.4 else Man.DOWN + 0.6)
	end
	return false
end
local function leave(_: Place.One, m: Place.Mark): CFrame?
	return if m.kind == "sit" then Y * Rules.seat(m.a) * CF(3.4, 0, 0) else nil
end
function Hill.init()
	Place.add("hill", { at = (Y * CF(0, 0, -60)).Position, far = 300, idle = (Y * CF(0, Rules.TOP, 0)).Position, build = build, pose = pose, view = view, jump = jump, roam = roam, leave = leave, offer = offer, after = after })
end
return Hill
