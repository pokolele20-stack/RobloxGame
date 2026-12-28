--!strict
-- Горячий источник: вода, рябь, пар, капибара с мандарином, бамбуковая качалка, брызги, столбы гейзера, камера. Позы купальщиков в SpringMan, числа в Shared/Spring.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")
local Rules = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Spring"))
local Art = require(script.Parent.Art)
local Env = require(script.Parent.Env)
local Fx = require(script.Parent.Fx)
local Make = require(script.Parent.Make)
local Man = require(script.Parent.SpringMan)
local Place = require(script.Parent.Place)
local Rig = require(script.Parent.Rig)
local Sound = require(script.Parent.Sound)
local Stance = require(script.Parent.Stance)

local Spring = {}
local V3, CF, A = Vector3.new, CFrame.new, CFrame.Angles
local clamp, max, min, sin, exp, pi, abs = math.clamp, math.max, math.min, math.sin, math.exp, math.pi, math.abs
local ease, bell = Stance.ease, Man.bell
local Y, W = Rules.AT, Rules.WATER
local WHITE, BLUE, FOAM = Color3.new(1, 1, 1), Color3.fromHex("6FDDEB"), Color3.fromHex("CFF6FA")
local AWAY = CF(0, -500, 0)

local folder: Folder
type Thing = { part: BasePart, size: Vector3, rel: CFrame }
local rings: { { it: Thing, at: Vector3, from: number, far: number, long: number } } = {}
local columns: { [number]: { shaft: Thing, run: Thing, top: Thing, boil: Thing } } = {}
local waves: { { it: Thing, spray: Thing, from: CFrame, to: Vector3, at: number } } = {}
local towels: { [Player]: Model } = {}
local spare: { Model } = {}
local capy: Rig.Rig? = nil
local orange: Model? = nil
local bamboo: Rig.Rig? = nil
local steam: { ParticleEmitter } = {}
local text: string? = nil
local state = Rules.read(nil)
local hits: { [string]: boolean } = {}
local ringed, waved, wide = 0, 0, true
local knocked = { at = -1e6, from = 1, turn = 0 } -- в капибару плеснули
local slapped: { [number]: { at: number, from: number } } = {} -- кому прилетело: место -> когда
local answer = -1e6 -- когда шлёпнула капибара

local function hear(at: Vector3, name: string, pitch: number?, loud: number?, far: number?)
	local w = 1 - clamp(((at - Env.camera().CFrame.Position).Magnitude - 34) / (far or 70), 0, 1)
	if w > 0.02 then
		Sound.play(name, pitch, (loud or 1) * w)
	end
end
local function mist(at: Vector3, n: number, size: number, speed: number, life: number?)
	Fx.burst(CF(at), n, { color = WHITE, color2 = FOAM, size = size, life = life or 1.4, speed = speed, smoke = true, spread = 50, gravity = -3 })
end
local function drops(at: CFrame, n: number, speed: number, spread: number?, size: number?)
	Fx.burst(at, n, { color = FOAM, color2 = BLUE, size = (size or 0.8) * 1.15, life = 0.9, speed = speed, spread = spread or 50, gravity = 46, tex = Art.glow, glow = 0.25 })
end
local function ripple(at: Vector3, far: number, long: number?)
	ringed = ringed % max(1, #rings) + 1
	local r = rings[ringed]
	if r then
		r.at, r.from, r.far, r.long = V3(at.X, W + 0.04, at.Z), Place.now(), far, long or 1.5
	end
end

---------------------------------------------------------------------------
-- Постройка
---------------------------------------------------------------------------
local function model(id: string, k: number?): Model
	local m = Rig.static(id, Rig.tall(id) * (k or 1), CF(), nil, folder)
	m.WorldPivot = CF()
	for _, p in m:GetDescendants() do
		if p:IsA("BasePart") then
			p.CanCollide, p.CanQuery, p.CastShadow = false, false, false
		end
	end
	return m
end
local function thing(id: string, see: number): Thing
	local m = model(id)
	local p = m:FindFirstChildWhichIsA("BasePart", true) :: BasePart
	p.Transparency = see
	local it = { part = p, size = p.Size, rel = p.CFrame }
	p.CFrame = AWAY
	return it
end
local function put(it: Thing, at: CFrame, k: Vector3)
	it.part.Size = it.size * k
	it.part.CFrame = at * CF(it.rel.Position * k) * it.rel.Rotation
end
local function block(size: Vector3, at: CFrame)
	local p = Make.part(size, Y * at, WHITE, folder)
	p.Transparency, p.CastShadow, p.CanCollide, p.CanQuery, p.CanTouch, p.Name = 1, false, true, true, false, "Firm"
end
local function build(parent: Folder, todo: { () -> () })
	folder = parent
	table.insert(todo, function()
		Rig.static("spring_pool", Rig.tall("spring_pool"), Y, nil, folder)
	end)
	table.insert(todo, function()
		local m = model("spring_water")
		m:PivotTo(Y * CF(0, W, 0))
		for _, p in m:GetDescendants() do
			if p:IsA("BasePart") then
				p.Transparency, p.Reflectance = 0.28, 0.08
			end
		end
	end)
	table.insert(todo, function()
		for i = 1, 14 do
			rings[i] = { it = thing("spring_ring", 0.15), at = V3(), from = -1e6, far = 1, long = 1 }
		end
	end)
	table.insert(todo, function()
		for i = 1, 4 do
			waves[i] = { it = thing("spring_wave", 0.16), spray = thing("spring_spray", 0.08), from = CF(), to = V3(), at = -1e6 }
		end
	end)
	table.insert(todo, function()
		local rig = Rig.new("spring_capy", Rig.tall("spring_capy"))
		-- Сразу на своё место: пока камера далеко, источник не шагает, и вещь без места стояла бы посреди дороги
		local at = Y * Rules.seat(0) * CF(0, Rules.FLOOR + 0.35, 0.6)
		rig:place(at)
		capy = rig
		local m = model("spring_orange")
		m:PivotTo(rig:node("Head") * CF(0, 1.12, -0.15))
		orange = m
		bamboo = Rig.new("spring_bamboo", Rig.tall("spring_bamboo"))
		if bamboo then
			bamboo:place(Y * CF(9.2, 0.9, 0.6) * A(0, pi / 2, 0))
		end
	end)
	table.insert(todo, function()
		-- Пар встаёт за спинами и у бортов: между камерой и лицами его нет
		for i, a in { -2.35, -0.3, 0.3, 2.35 } do
			local e = Make.emitter(Make.anchor(Y * CF(7.9 * sin(a), W + 0.4, 7.9 * math.cos(a)), folder), { color = WHITE, color2 = FOAM, size = 2.2, life = 2.6, speed = 2.6, spread = 16, rate = 1.3, smoke = true, gravity = -1 })
			e.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.25, 0.62), NumberSequenceKeypoint.new(1, 1) })
			steam[i] = e
		end
		-- Камни вокруг: на них можно встать, внутрь и наружу перепрыгнуть
		for i = 1, 14 do
			local a = (i - 0.5) * pi / 7
			if abs((a - pi + pi) % (2 * pi) - pi) > 0.25 then
				block(V3(4.7, 2.2, 1.6), A(0, a, 0) * CF(0, 1.1, Rules.POOL + 0.9))
				block(V3(5.6, 1.1, 2.6), A(0, a, 0) * CF(0, 0.55, Rules.POOL + 2.6))
			end
		end
		block(V3(4.6, 0.4, 3), CF(0, Rules.RIM - 0.2, -9.05))
		block(V3(4.6, 1.2, 1.8), CF(0, 0.6, -6.7)) -- ступенька под водой: из чаши можно выйти пешком
		block(V3(3.6, 0.4, 1), CF(0, 1.05, -11.2))
	end)
end

---------------------------------------------------------------------------
-- Купальщики
---------------------------------------------------------------------------
type Splash = { at: number, to: number, back: boolean }
local function splash(player: Player): Splash?
	local s = player:GetAttribute("Splash")
	if type(s) ~= "string" then
		return nil
	end
	local p = string.split(s, ":")
	return { at = tonumber(p[1]) or 0, to = tonumber(p[2]) or 0, back = p[3] == "1" }
end
local function head(i: number): Vector3 -- лицо сидящего, в осях источника
	return if i == 0 then Rules.seat(0) * V3(0, 2.9, -1) else Rules.seat(i) * V3(0, 4.0, 0.4)
end
local function aimAt(from: number, to: number): number
	local l = Rules.seat(from):PointToObjectSpace(head(to))
	return clamp(math.atan2(-l.X, -l.Z), -0.9, 0.9)
end
local function throw(from: Vector3, to: number, at: number)
	waved = waved % #waves + 1
	local w = waves[waved]
	local goal = head(to)
	w.from, w.to, w.at = CFrame.lookAt(from, V3(goal.X, from.Y, goal.Z)), goal, at
end
local function wash(to: number, from: number, at: number) -- долетело
	local p = Y * CF(head(to))
	hear(p.Position, "splat", 1.25, 0.8)
	drops(p, 14, 17, 90, 0.42)
	mist(p.Position, 3, 1.6, 4, 0.8)
	if to == 0 then
		knocked = { at = at, from = if from == 0 then 0 else (if Rules.ANGLES[from] > 0 then 1 else -1), turn = from }
	else
		slapped[to] = { at = at, from = if from == 0 then (if Rules.ANGLES[to] > 0 then -1 else 1) else (if Rules.ANGLES[from] > Rules.ANGLES[to] then 1 else -1) }
	end
end
local function inside(): Place.One?
	local me = Place.all[Env.player]
	return if me and me.mark and me.mark.place == "spring" then me else nil
end
local function noise(one: Place.One, m: Place.Mark, t: number, out: Man.Out)
	local once = Place.once
	local at = out.at
	local i = clamp(m.a, 1, Rules.SEATS)
	local pelvis = Y:PointToObjectSpace((at * CF(0, one.doll.d.stand, 0)).Position)
	if m.kind == "fly" then
		if once(one, "up", Rules.RUMBLE + 0.03, t) then
			hear(at.Position, "oops", 0.9 + 0.12 * i, 0.7)
		elseif once(one, "ah", Rules.OFF + 0.12, t) then
			hear(at.Position, "oops", 1.25 - 0.1 * i, 0.6)
		elseif once(one, "plop", Rules.DOWN, t) then
			local p = Y * CF(pelvis.X, W, pelvis.Z)
			hear(p.Position, "splat", 0.7, 1)
			hear(p.Position, "snow_hit", 1.2, 0.6)
			drops(p, 20, 34, 40, 1.2)
			mist(p.Position, 3, 1.8, 7, 0.8)
			ripple(pelvis, 5, 1.2)
			ripple(pelvis, 3, 1.6)
			if one.player == Env.player then
				Fx.shake(0.8)
			end
		elseif t > Rules.DOWN + 0.55 and t < Rules.DOWN + 0.95 then
			-- Струйка изо рта
			local face = one.doll.man.head
			if face then
				drops(face * CF(0, -0.1, -0.7) * A(-0.7, 0, 0), 1, 13, 5, 0.6)
			end
		end
		return
	end
	local walk = m.b
	if walk >= 0 and t < walk + Rules.ENTER + 0.2 then
		local e = t - walk
		if once(one, "hop", walk + Rules.HOP, t) then
			hear(at.Position, "land", 1.3, 0.5)
		elseif once(one, "dip", walk + Rules.HOP + 0.42, t) then
			hear(at.Position, "drip", 1.1, 0.8)
			local p = Y * V3(-0.4, W, -7.6)
			ripple(V3(-0.4, 0, -7.6), 1.6, 1)
			mist(p, 3, 1, 4, 0.7)
		elseif once(one, "ouch", walk + Rules.HOP + 0.56, t) then
			hear(at.Position, "oops", 1.4, 0.6)
			hear(at.Position, "steam", 1.6, 0.35)
		elseif once(one, "in", walk + Rules.HOP + Rules.TOE + 0.25, t) then
			hear(at.Position, "splat", 0.95, 0.7)
			drops(Y * CF(0, W, -6.9), 10, 16, 55)
			ripple(V3(0, 0, -6.8), 4)
		elseif once(one, "ahh", walk + Rules.ENTER, t) then
			hear(at.Position, "steam", 0.75, 0.5)
			mist((at * CF(0, 4.9, 0)).Position, 3, 0.9, 4, 1.1)
			ripple(pelvis, 3.4)
		end
		if e > Rules.HOP + Rules.TOE + Rules.IN then
			local step = math.floor(t / 0.24)
			if step ~= one.gap.step then
				one.gap.step = step
				ripple(pelvis, 2.4, 1.1)
				if step % 2 == 0 then
					hear(at.Position, "drip", 0.8, 0.3)
				end
			end
		end
		return
	end
	-- Сидит: рябь от дыхания, пар от макушки, пузыри, когда сполз
	local tick = math.floor((t + i * 0.7) / 2.1)
	if tick ~= one.gap.tick then
		one.gap.tick = tick
		ripple(pelvis, 2.3, 1.9)
		mist((at * CF(0, one.doll.d.stand + 3.4 * one.doll.k, 0.5)).Position, 1, 0.6, 2.2, 1.3)
	end
	if pelvis.Y < 0.75 then
		local pop = math.floor(t / 0.16)
		if pop ~= one.gap.pop then
			one.gap.pop = pop
			local p = Y * (V3(pelvis.X, W + 0.1, pelvis.Z) - V3(pelvis.X, 0, pelvis.Z).Unit * 1.1)
			Fx.burst(CF(p), 1, { color = WHITE, color2 = FOAM, size = 0.6, life = 0.4, speed = 3, spread = 40, gravity = 10, tex = Art.bubble, glow = 0.2 })
			if pop % 3 == 0 then
				hear(p, "drip", 1.5, 0.35)
			end
		end
	end
end
local function pose(one: Place.One, m: Place.Mark, t: number, _: number): (CFrame, Stance.Spec, any, string, number?)
	local i = clamp(m.a, 1, Rules.SEATS)
	local u = { k = one.doll.k, stand = one.doll.d.stand, arm = one.doll.arm }
	local out: Man.Out
	if m.kind == "fly" then
		out = Man.fly(i, m.b, max(t, 0), u)
	elseif m.b >= 0 and t < m.b + Rules.ENTER then
		out = Man.enter(i, m.b, t, one.start, u)
	else
		local now = m.at + t
		local s, h = splash(one.player), slapped[i]
		local p: Man.Play = { slap = if s then now - s.at else nil, aim = if s then aimAt(i, s.to) else 0, hit = if h then now - h.at else nil, from = if h then h.from else 1 }
		if p.slap and (p.slap < 0 or p.slap > 1.2) then
			p.slap = nil
		end
		out = Man.soak(i, if m.b < 0 then t + 5 else t - m.b - Rules.ENTER, u, p)
	end
	noise(one, m, t, out)
	one.gap.out = out
	return out.at, out.s, out.o, out.name, out.soft
end

---------------------------------------------------------------------------
-- Капибара: ничем не проймёшь
---------------------------------------------------------------------------
local function beast(now: number, dt: number)
	local rig = capy
	if not rig then
		return
	end
	local e = now - state.boom
	local flying = e >= 0 and e < Rules.FLY
	local lift = if flying then Rules.lift(0, e) else 0
	local breath = sin(now % 600 * 1.3)
	local y = Rules.FLOOR + 0.35 + 0.06 * breath + lift
	local yaw, nod, roll = 0.12 * sin(now % 600 * 0.23), 0.05 * breath, 0
	local ear = if (now % 4.7) < 0.35 then sin((now % 4.7) * 40) * 0.5 else 0
	-- Плеснули: вода стекает, через секунду медленно повернула голову к обидчику
	local k = now - knocked.at
	if k < 4 then
		nod += 0.12 * bell(k, -0.02, 0.05, 0.1, 0.4)
		local look = if knocked.turn > 0 then aimAt(0, knocked.turn) else 0
		yaw += (clamp(look, -0.8, 0.8) - yaw) * bell(k, 0.7, 1.5, 2.8, 3.6)
	end
	-- Ответила: одним шлепком лапы
	local a = now - answer
	local paw = 0
	if a > -0.35 and a < 0.8 then
		paw = bell(a, -0.35, -0.08, 0, 0.12) - 0.55 * bell(a, 0.02, 0.12, 0.3, 0.7)
	end
	if flying then
		if e < Rules.RUMBLE then
			y += 0.05 * sin(e * 60) * ease(e)
		elseif e < Rules.DOWN then
			-- Едет на столбе и смотрит вдаль, только медленно вертится
			yaw = 0
			roll = 0.05 * sin(e * 3)
			nod = if e > Rules.OFF then 0.25 * ease((e - Rules.OFF) / 0.2) else -0.1
		end
	end
	local spin = if flying then 2 * pi * ease((e - Rules.RUMBLE - 0.6) / (Rules.OFF - Rules.RUMBLE - 0.8)) else 0
	rig:set("Head", nod, yaw, 0.25 * roll)
	rig:set("EarL", 0, 0, ear)
	rig:set("EarR", 0, 0, -ear)
	rig:set("ArmL", if flying and lift > 1 then 0.5 + 0.2 * sin(e * 5) else 0.1 * breath)
	rig:set("ArmR", if flying and lift > 1 then 0.5 - 0.2 * sin(e * 5) else -0.1 * breath + 1.7 * paw)
	local seat = Rules.seat(0)
	rig:place(Y * seat * CF(0, y, 0.6) * A(0, spin, roll))
	-- Мандарин: в полёте подскакивает, а бывает, что падает не на ту голову
	local m = orange
	if m then
		local top = rig:node("Head") * CF(0, 1.12, -0.15)
		local hop = 0.35 * bell(k, 0, 0.12, 0.13, 0.35)
		local at = top * CF(0, hop, 0)
		local thief: Place.One? = nil
		if flying or e >= 0 and e < Rules.FLY + 6 then
			local list = {}
			for _, one in Place.all do
				local mark = one.mark
				if mark and mark.place == "spring" and (mark.kind == "fly" or mark.b < 0) then
					table.insert(list, one)
				end
			end
			if #list > 0 and state.roll < 0.6 then
				local goal = math.floor(state.roll * 997) % #list + 1
				table.sort(list, function(p: Place.One, q: Place.One)
					return (p.mark :: Place.Mark).a < (q.mark :: Place.Mark).a
				end)
				thief = list[goal]
			end
		end
		if e > Rules.OFF and e < Rules.DOWN + 1.4 or thief and e > Rules.OFF and e < Rules.FLY + 6 then
			local high = rig:node("Head").Position.Y
			local goal = top
			local crown = thief and thief.doll.man.head
			if thief and crown then
				goal = crown * CF(0, 0.62 * (thief :: Place.One).doll.k + 0.28, 0)
			end
			local u = clamp((e - Rules.OFF) / (Rules.DOWN + 0.85 - Rules.OFF), 0, 1)
			local from = Y * seat * V3(0, y + 3.4, -0.5)
			if u < 1 then
				local p = V3(from.X, (Y * seat * V3(0, Rules.high(0) + 4, 0)).Y, from.Z):Lerp(goal.Position, u) + V3(0, 4 * 3.5 * u * (1 - u), 0)
				at = CF(p) * A(e * 7, e * 3, 0)
			else
				-- Чужая голова: сидит на ней, пока капибара не посмотрит. Потом прыгает домой
				local home = clamp((e - Rules.FLY - 4.2) / 0.7, 0, 1)
				at = goal:Lerp(top, ease(home)) + V3(0, 4 * 2.4 * home * (1 - home), 0)
				if thief and e > Rules.FLY - 0.4 and e < Rules.FLY + 4.2 and thief.mark then
					rig:set("Head", nod, clamp(aimAt(0, thief.mark.a), -0.8, 0.8) * ease((e - Rules.FLY + 0.4) / 0.9), 0)
				end
			end
			local _ = high
		end
		m:PivotTo(at)
	end
	local _ = dt
end

---------------------------------------------------------------------------
-- Каждый кадр
---------------------------------------------------------------------------
local tocked = false
local function once(name: string, at: number, e: number): boolean
	local key = name .. state.boom
	if e >= at and not hits[key] then
		hits[key] = true
		return e < at + 0.5
	end
	return false
end
local ROWS = 7 -- рядов струй в spring_stream
local function stow(c: { shaft: Thing, run: Thing, top: Thing, boil: Thing })
	for _, it in { c.shaft, c.run, c.top, c.boil } do
		it.part.CFrame = AWAY
	end
end
local bubbles = 0
local function step(dt: number, now: number)
	local told = Workspace:GetAttribute("Spring") :: string?
	if told ~= text then
		text = told
		state = Rules.read(told)
		table.clear(hits)
	end
	local e = now - state.boom
	-- Брызги, которые начались на этом кадре
	for player, one in Place.all do
		local m = one.mark
		local s = if m and m.place == "spring" and m.kind == "sit" then splash(player) else nil
		if m and s and now - s.at >= Rules.SLAP and now - s.at < 1 and one.gap.threw ~= s.at then
			one.gap.threw = s.at
			local p = Rules.seat(m.a) * CF(0, 0, -2.2)
			throw(p.Position + V3(0, W, 0), s.to, s.at + Rules.SLAP)
			hear((Y * p).Position, "splat", 1.0, 0.7)
			drops(Y * p * CF(0, W, -0.6) * A(-0.75, aimAt(m.a, s.to), 0), 9, 26, 18, 0.26)
			ripple(p.Position, 3.6, 1.1)
		elseif m and s and now - s.at >= Rules.HIT and now - s.at < 1.4 and one.gap.landed ~= s.at then
			one.gap.landed = s.at
			wash(s.to, m.a, s.at + Rules.HIT)
			if s.back then
				answer = s.at + Rules.BACK + Rules.SLAP
				one.gap.due = answer
			end
		end
		if m and one.gap.due and now >= (one.gap.due :: number) then
			one.gap.due = nil
			local from = Rules.seat(0) * V3(0, W, -1.6)
			throw(from, m.a, now)
			hear(Y * from, "bo_hit", 1.4, 0.7)
			drops(Y * CF(from) * A(-0.6, 0, 0), 18, 28, 36, 0.5)
			ripple(from, 5, 1)
			one.gap.soaked = now + Rules.HIT - Rules.SLAP
		end
		if m and one.gap.soaked and now >= (one.gap.soaked :: number) then
			one.gap.soaked = nil
			wash(m.a, 0, now)
			if player == Env.player then
				Fx.shake(0.5)
			end
		end
	end
	-- Рябь
	for _, r in rings do
		local u = (now - r.from) / r.long
		if u >= 0 and u < 1 then
			local k = 0.35 + (r.far - 0.35) * (1 - (1 - u) ^ 2)
			r.it.part.Transparency = 0.2 + 0.8 * u
			put(r.it, Y * CF(r.at), V3(k, 1, k))
		elseif r.it.part.Position.Y > -400 then
			r.it.part.CFrame = AWAY
		end
	end
	for _, w in waves do
		local u = (now - w.at) / (Rules.HIT - Rules.SLAP)
		if u >= 0 and u < 1.3 then
			local function on(q: number): Vector3 -- встаёт из воды, лицо того, кто плеснул, не закрывает
				return w.from.Position:Lerp(w.to, q) + V3(0, 3.84 * q * (1 - q) - 1.5 * max(0, 1 - q) ^ 2, 0)
			end
			-- Язык носом по полёту: вытягивается, тает с хвоста и рассыпается на капли, до лица долетают уже они
			local at = Y * CFrame.lookAt(on(u), on(u + 0.04))
			local grow, thin = ease(u / 0.3), 1 - ease((u - 0.36) / 0.36)
			if thin > 0.02 then
				local fat = (0.12 + 0.8 * grow) * thin
				put(w.it, at * CF(0, -0.8 * fat, 0) * A(0, 0, 0.12 * sin(u * 9)), V3(fat, fat, 0.4 + 0.75 * grow - 0.25 * (1 - thin)))
			else
				w.it.part.CFrame = AWAY
			end
			if u > 0.2 then
				local wide, melt = 0.45 + 1.15 * ease((u - 0.2) / 1.0), 1 - ease((u - 0.95) / 0.35)
				put(w.spray, at * CF(0, -0.8 * wide, 0) * A(0, 0, u * 1.3), V3(wide, wide, 0.7 + 0.8 * u) * max(0.02, ease((u - 0.2) / 0.2) * melt))
			end
		elseif w.spray.part.Position.Y > -400 or w.it.part.Position.Y > -400 then
			w.it.part.CFrame, w.spray.part.CFrame = AWAY, AWAY
		end
	end
	-- Вода закипает: чем ближе, тем больше пузырей и пара
	local level = Rules.level(state, now)
	local boil = if e >= 0 and e < Rules.RUMBLE + 0.4 then 1 else ease((level - 0.45) / 0.5)
	bubbles += dt * boil * (if e >= 0 and e < Rules.RUMBLE then 34 else 11)
	if bubbles > 1 then
		bubbles = 0
		local a, r = math.random() * 2 * pi, 7.6 * math.sqrt(math.random())
		local p = V3(r * sin(a), 0, r * math.cos(a))
		drops(Y * CF(p.X, W, p.Z), 1, 6 + 8 * boil, 25, 0.4)
		if math.random() < 0.3 then
			ripple(p, 1.3, 0.7)
		end
	end
	for _, s in steam do
		local rate = 1.3 + 2.2 * boil
		if abs(s.Rate - rate) > 0.4 then
			s.Rate = rate
		end
	end
	-- Гейзер
	if e >= 0 and e < Rules.FLY then
		if once("rumble", 0.05, e) then
			hear(Y.Position, "bo_growl", 0.6, 0.8, 130)
		elseif once("blow", Rules.RUMBLE, e) then
			hear(Y.Position, "geyser", 1, 1, 170)
			hear(Y.Position, "steam", 0.8, 1, 170)
			mist((Y * CF(0, W, 6.5)).Position, 8, 3, 16, 0.9)
			for i = 1, 5 do
				ripple(V3(0, 0, 0), 2 + 1.4 * i, 0.7 + 0.15 * i)
			end
			if inside() then
				Fx.shake(1)
			end
		elseif once("dry", Rules.OFF, e) then
			hear(Y.Position, "peep", 0.7, 0.8, 120)
		elseif once("rain", Rules.DOWN - 0.1, e) then
			mist((Y * CF(0, W + 1, 7)).Position, 5, 3, 8, 1)
		end
		if e < Rules.RUMBLE and inside() then
			Fx.shake(0.12 + 0.2 * e / Rules.RUMBLE)
		end
	end
	local up: { [number]: boolean } = {}
	if e >= Rules.RUMBLE and e < Rules.DOWN then
		up[0] = true
		for _, one in Place.all do
			local m = one.mark
			if m and m.place == "spring" and m.kind == "fly" then
				up[clamp(m.a, 1, Rules.SEATS)] = true
			end
		end
	end
	for i = 0, Rules.SEATS do
		local c = columns[i]
		if up[i] then
			if not c then
				c = { shaft = thing("spring_column", 0.42), run = thing("spring_stream", 0.22), top = thing("spring_foam", 0.08), boil = thing("spring_boil", 0.12) }
				columns[i] = c
			end
			local _, h = Rules.lift(i, e)
			local seat = Rules.seat(i)
			if h > 0.3 then
				local fat = (if i == 0 then 1.45 else 1.05) * (1 + 0.08 * sin(e * 23 + i)) * (0.65 + 0.35 * ease((e - Rules.RUMBLE) / 0.3)) * (if e > Rules.OFF then max(0.25, h / Rules.high(i)) else 1)
				local tall = max(0.2, h - 0.6)
				local foot = Y * seat * CF(0, W - 0.3, 0.2)
				put(c.shaft, foot * A(0, 0.25 * sin(e * 2.3 + i), 0), V3(fat, tall, fat))
				-- Струи бегут вверх: сетка сдвигается на один ряд и начинает снова, верхний край прячет юбка пены
				put(c.run, foot * CF(0, (e * 6.5 + i * 0.37) % 1 * tall / ROWS, 0) * A(0, 0.25 * sin(e * 2.3 + i), 0), V3(fat, tall, fat))
				local puff = 1 + 0.07 * sin(e * 17 + i * 2)
				put(c.top, Y * seat * CF(0, W - 1.5 + h, 0.2) * A(0, 0.5 * sin(e * 1.7 + i), 0), V3(puff, 0.88 + 0.14 * sin(e * 14 + i), puff) * fat * 0.85)
				local boil_ = fat * (1 + 0.12 * sin(e * 21 + i))
				put(c.boil, Y * seat * CF(0, W - 0.1, 0.2) * A(0, e * 1.4 + i, 0), V3(boil_, 1 + 0.45 * sin(e * 26 + i * 2), boil_))
				-- Струи срываются с пены
				if math.random() < dt * 9 then
					drops(Y * seat * CF(0, W + h, 0) * A(0, math.random() * 6.3, 0) * A(1.2, 0, 0), 2, 12, 30, 0.45)
				end
			else
				stow(c)
			end
		elseif c and c.shaft.part.Position.Y > -400 then
			stow(c)
		end
	end
	-- Качалка: копит воду, клюёт, стучит
	local rig = bamboo
	if rig then
		local c = now % 6.4
		local tip = if c < 4.6 then -0.16 + 0.1 * (c / 4.6) elseif c < 5.0 then -0.06 + 0.75 * ease((c - 4.6) / 0.4) elseif c < 5.5 then 0.69 else 0.69 - 0.85 * min(1, (c - 5.5) / 0.22) ^ 2 + 0.1 * exp(-9 * max(0, c - 5.72)) * abs(sin(max(0, c - 5.72) * 22))
		rig:set("Pipe", -tip)
		rig:place(Y * CF(9.0, 0.9, 0.6) * A(0, pi / 2, 0))
		if c > 5.72 and not tocked then
			tocked = true
			hear((Y * CF(9, 3, 0)).Position, "tok", 1, 0.6, 40)
		elseif c < 5 then
			tocked = false
		end
		if c > 4.9 and c < 5.4 and math.random() < dt * 30 then
			drops(Y * CF(6.9, 2.6, 0.6) * A(pi, 0, 0), 1, 5, 15, 0.4)
		end
	end
	beast(now, dt)
end
local function after(_: number, _: number)
	local used: { [Player]: boolean } = {}
	for player, one in Place.all do
		local m = one.mark
		local out = one.gap.out :: Man.Out?
		local crown = one.doll.man.head
		if m and m.place == "spring" and out and out.towel > 0.5 and crown then
			local t = towels[player]
			if not t then
				t = table.remove(spare) or model("spring_towel")
				towels[player] = t :: Model
			end
			(t :: Model):PivotTo(crown * CF(0, 0.58 * one.doll.k, 0) * A(0, 0, 0.06))
			used[player] = true
		end
	end
	for player, t in towels do
		if not used[player] then
			t:PivotTo(AWAY)
			table.insert(spare, t)
			towels[player] = nil
		end
	end
end
local function free(): number
	local n = 0
	for _, one in Place.all do
		local m = one.mark
		if m and m.place == "spring" then
			n += 1
		end
	end
	return n
end
local function offer(p: Vector3): Place.Offer?
	local l = Y:PointToObjectSpace(p)
	if ((l - Rules.FOOT.Position) * V3(1, 0.3, 1)).Magnitude > 9 or free() >= Rules.SEATS then
		return nil
	end
	return { key = "spring:in", at = Y * Rules.FOOT, high = 5, long = 1, icon = "spring_towel", say = "spring_in", use = "sit", a = 0 }
end
-- Уже сидит: кнопка брызнуть над водой перед ним
local function again(one: Place.One, m: Place.Mark, t: number): Place.Offer?
	if m.kind ~= "sit" or m.b >= 0 and t < m.b + Rules.ENTER + 0.6 then
		return nil
	end
	local s = splash(one.player)
	if s and Place.now() - s.at < Rules.AGAIN + 0.1 then
		return nil
	end
	return { key = "spring:wet", at = Y * Rules.seat(m.a) * CF(0, W, -2.6), high = 1.6, long = 1, icon = "spring_wave", say = "spring_wet", use = "splash", a = 0 }
end
local function view(_: Place.One, m: Place.Mark, t: number): (CFrame?, number)
	local i = clamp(m.a, 1, Rules.SEATS)
	local side = if Rules.ANGLES[i] > 0 then 1 else -1
	local seat = Rules.seat(i)
	-- Купается: рядом лица хозяина и капибары, вода внизу кадра
	local face = seat * V3(0, 3.3, 0)
	local rest = V3(-side * 1.9 + 0.4 * sin(t * 0.21), 4.9, -3.0)
	local look = face:Lerp(head(0), 0.4) + V3(0, 0.2, 0)
	if m.kind == "fly" then
		-- Поднимается вместе со столбами перед самыми лицами, на падении смотрит вниз
		local lift = Rules.lift(0, t) * 0.78
		local k = ease((t - Rules.RUMBLE + 0.7) / 0.9) * (1 - ease((t - Rules.DOWN - 0.1) / 1.2))
		local back = V3(-side * 3, 6.6 + 0.62 * lift, -10.4)
		local mid = V3(0, 2.6 + 0.92 * lift, 5)
		return CFrame.lookAt(Y * rest:Lerp(back, k), Y * look:Lerp(mid, k)), 56 + 7 * k
	end
	-- Мосток: сбоку над водой, видно всего человека, ногу и рябь
	local e = t - m.b - Rules.HOP - Rules.TOE
	local w = if m.b < 0 then 1 else ease((e - 0.7) / 1.7)
	local at = V3(-side * 8.4, 5.6, -3.4)
	local to = V3(0, 4.3, -8.9)
	at = at:Lerp(rest, w)
	to = to:Lerp(look, w)
	return CFrame.lookAt(Y * at, Y * to), 56
end
function Spring.init()
	Place.add("spring", { at = Y.Position, far = 150, build = build, pose = pose, view = view, offer = offer, again = again, step = step, after = after })
end
local _, _ = wide, FOAM
return Spring
