--!strict
-- Барабаны у костра: шкуры, колотушки, крышки, огонёк, зайцы в норах, звук и камера. Позы в DrumsMan, партия в Shared/Drums.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shared = ReplicatedStorage:WaitForChild("Shared")
local Rules = require(Shared:WaitForChild("Drums"))
local SoundMap = require(Shared:WaitForChild("SoundMap"))
local Camp = require(script.Parent.CampView)
local Env = require(script.Parent.Env)
local Fx = require(script.Parent.Fx)
local Make = require(script.Parent.Make)
local Man = require(script.Parent.DrumsMan)
local Place = require(script.Parent.Place)
local Rig = require(script.Parent.Rig)
local Sound = require(script.Parent.Sound)
local Stance = require(script.Parent.Stance)

local Drums = {}
local V3, CF, A = Vector3.new, CFrame.new, CFrame.Angles
local clamp, max, min, sin, exp, pi, abs = math.clamp, math.max, math.min, math.sin, math.exp, math.pi, math.abs
local ease, bell = Stance.ease, Man.bell
local HOT, WARM, WHITE, SNOW = Color3.fromHex("FF7A1F"), Color3.fromHex("FFD75A"), Color3.new(1, 1, 1), Color3.fromHex("EAF4FF")
local AWAY = CF(0, -500, 0)
local FIRE = CF(Rules.FIRE)

local folder: Folder
type Skin = { part: BasePart, size: Vector3, rel: CFrame, rim: CFrame, r: number, deep: number, seat: number, side: number }
local skins: { Skin } = {}
type Tool = { model: Model, rest: CFrame, seat: number, side: number, off: Vector3?, last: CFrame?, fly: number }
local tools: { Tool } = {}
local flame: Rig.Rig? = nil
local eyes: { [string]: { BasePart } } = { Shut = {}, Open = {} }
local light: PointLight? = nil
local hares: { Rig.Rig } = {}
local fires: { { part: BasePart, tall: boolean } }? = nil -- языки лагерного костра
local heat, aim, size, shut = 0, pi, 1, false
local old = { b = 0, phrase = -1 }
local gone, hid = false, false
local sparks = 0

local VOICE: { { any } } = { { "drum_boom", "land", 0.55 }, { "drum_tall", "land", 0.8 }, { "drum_palm", "step", 1.3 }, { "drum_lid", "bong", 1.9 } }
local function hear(at: Vector3, name: string, pitch: number?, loud: number?, far: number?)
	local w = 1 - clamp(((at - Env.camera().CFrame.Position).Magnitude - 34) / (far or 80), 0, 1)
	if w > 0.02 then
		Sound.play(name, pitch, (loud or 1) * w)
	end
end
local function puff(at: CFrame, n: number, big: number, speed: number, spread: number?)
	Fx.burst(at, n, { color = WHITE, color2 = SNOW, size = big, life = 0.7, speed = speed, smoke = true, spread = spread or 60, gravity = 14 })
end
local function ember(at: CFrame, n: number, speed: number, big: number?, life: number?)
	Fx.burst(at, n, { color = WARM, color2 = HOT, size = big or 0.8, life = life or 0.9, speed = speed, spread = 70, gravity = 9 })
end

---------------------------------------------------------------------------
-- Постройка
---------------------------------------------------------------------------
local function thing(id: string, k: number?): Model
	local m = Rig.static(id, Rig.tall(id) * (k or 1), CF(), nil, folder)
	m.WorldPivot = CF()
	return m
end
local function skin(seat: number, side: number, rim: CFrame, r: number, deep: number)
	local m = thing("drum_skin")
	local part = m:FindFirstChildWhichIsA("BasePart", true) :: BasePart
	part.CanCollide, part.CanQuery, part.CastShadow = false, false, false
	table.insert(skins, { part = part, size = part.Size, rel = part.CFrame, rim = Rules.seat(seat) * rim, r = r, deep = deep, seat = seat, side = side })
end
local function block(sizes: Vector3, at: CFrame, shape: Enum.PartType?)
	local p = Make.part(sizes, at, WHITE, folder, nil, shape)
	p.Transparency, p.CastShadow, p.CanCollide, p.CanQuery, p.CanTouch, p.Name = 1, false, true, true, false, "Firm"
end
local FACE = Man.FACE * CF(0, 2.35, 0)
local HARE = { -1.14, 0, 1.14 }
local function build(parent: Folder, todo: { () -> () })
	folder = parent
	for i, id in { "drum_jump", "drum_tall", "drum_bongo", "drum_rack" } do
		table.insert(todo, function()
			Rig.static(id, Rig.tall(id), Rules.seat(i), nil, folder)
		end)
	end
	table.insert(todo, function()
		skin(1, 0, CF(0, Rules.TOP[1] + 0.02, 0), 2.7, 0.55)
		skin(2, 0, FACE, 1.66, 0.42)
		skin(3, -1, CF(-0.86, 2.2, -1.75), 0.93, 0.28)
		skin(3, 1, CF(0.86, 2.3, -1.75), 0.75, 0.24)
	end)
	table.insert(todo, function()
		for _, side in { -1, 1 } do
			local s = Rules.seat(2)
			table.insert(tools, { model = thing("drum_mallet"), rest = s * Man.rest(2, side), seat = 2, side = side, fly = 0 })
			table.insert(tools, { model = thing("drum_lid", 0.62), rest = Rules.seat(4) * Man.rest(4, side), seat = 4, side = side, fly = 0 })
		end
		for _, t in tools do
			t.model:PivotTo(t.rest)
			for _, p in t.model:GetDescendants() do
				if p:IsA("BasePart") then
					p.CanCollide, p.CanQuery = false, false
				end
			end
		end
	end)
	table.insert(todo, function()
		Rig.static("drum_burrows", Rig.tall("drum_burrows"), FIRE, nil, folder)
		for i = 1, #HARE do
			hares[i] = Rig.new("drum_hare", Rig.tall("drum_hare"))
			hares[i]:place(AWAY)
		end
	end)
	table.insert(todo, function()
		local rig = Rig.new("drum_flame", Rig.tall("drum_flame"))
		for _, p in rig.model:GetDescendants() do
			if p:IsA("BasePart") then
				p.CastShadow = false
				local which = string.match(p.Name, "^(%a+)__") or p.Name
				if eyes[which] then
					table.insert(eyes[which], p)
				end
			end
		end
		local l = Instance.new("PointLight")
		l.Color, l.Range, l.Brightness, l.Shadows = Color3.fromHex("FFA24D"), 30, 0, false
		l.Parent = rig.model:FindFirstChildWhichIsA("BasePart", true)
		light = l
		rig:place(AWAY)
		flame = rig
	end)
	table.insert(todo, function()
		local s = Rules.seat(1)
		block(V3(2, 5.7, 5.7), s * CF(0, 1, 0) * A(0, 0, pi / 2), Enum.PartType.Cylinder)
		block(V3(4, 3.4, 3.6), Rules.seat(2) * CF(0, 1.7, -4.2))
		block(V3(2.2, 1.5, 2.2), Rules.seat(3) * CF(0, 0.75, 0.15))
		block(V3(3.4, 2.2, 1.9), Rules.seat(3) * CF(0, 1.1, -1.75))
		block(V3(3.6, 3, 1.2), Rules.seat(4) * CF(0, 1.5, -2.6))
	end)
end

---------------------------------------------------------------------------
-- Кто играет
---------------------------------------------------------------------------
local who: { [number]: Place.One } = {}
local seats: { number } = {} -- занятые места по порядку, кто уже взялся
local function crew()
	table.clear(who)
	table.clear(seats)
	for _, one in Place.all do
		local m = one.mark
		if m and m.place == "drums" and m.a >= 1 and m.a <= Rules.SEATS then
			who[m.a] = one
		end
	end
	local now = Place.now()
	for i = 1, Rules.SEATS do
		local one = who[i]
		local m = one and one.mark
		if m and now - m.at > m.b + (if i == 2 or i == 4 then Rules.GRIP + 0.8 * Rules.LIFT else 0.6 * Rules.TAKE) then
			table.insert(seats, i)
		end
	end
end
local function pose(one: Place.One, m: Place.Mark, t: number, _: number): (CFrame, Stance.Spec, any, string, number?)
	local i = clamp(m.a, 1, Rules.SEATS)
	local out = Man.play(i, m.at + t, t, m.b, one.start, { k = one.doll.k, stand = one.doll.d.stand, arm = one.doll.arm })
	if t > m.b + 1 and Man.mood(Rules.beat(m.at + t)).after > 0.3 and Rules.beat(m.at + t) > Rules.SLAM then
		out.o.gaze = (FIRE * CF(0, 6 + size * 3, 0)).Position -- все глядят на огонёк
	end
	one.gap.out = out
	return out.at, out.s, out.o, out.name, out.soft
end

---------------------------------------------------------------------------
-- Удары: прошли долю, значит звук и искры. Прыжок часов больше полсекунды молчит.
---------------------------------------------------------------------------
local function strike(i: number, h: Rules.Hit, phrase: number)
	local v = VOICE[i]
	local at = Rules.seat(i)
	local own = SoundMap[v[1]] ~= nil
	local pitch = (if own then 1 else v[3] :: number) * (if h.side < 0 then 0.94 else 1.03) * (if i == 4 and h.power < 0.7 then 1.12 else 1)
	hear(at.Position, (if own then v[1] else v[2]) :: string, pitch, min(1, 0.45 + 0.45 * h.power))
	local big = h.power > 1.5
	if i == 1 then
		Fx.burst(at * CF(0, 2.2, 0), if big then 12 else 5, { color = WHITE, color2 = SNOW, size = if big then 1.4 else 0.8, life = 0.6, speed = if big then 16 else 9, spread = 85, gravity = 30 })
	elseif i == 2 then
		Fx.burst(at * FACE, if big then 10 else 3, { color = WHITE, color2 = Color3.fromHex("CFE6FF"), size = if big then 0.9 else 0.5, life = 0.5, speed = 11, spread = 75, gravity = 34 })
	elseif i == 4 and h.power > 0.8 then
		local one = who[i]
		local p = one and Stance.hand(one.doll, "R")
		if p then
			Fx.burst(CF(p.Position), if big then 12 else 4, { color = WARM, color2 = WHITE, size = 0.7, life = 0.45, speed = 15, spread = 180, gravity = 6 })
		end
	end
	if h.power > 0.85 then -- костёр вздрагивает искрами на сильную долю
		ember(FIRE * CF(0, 3.4, 0), if big then 0 else 3, 13)
	end
	local _ = phrase
end
local function inside(): boolean
	local me = Place.all[Env.player]
	return me ~= nil and me.mark ~= nil and me.mark.place == "drums"
end
local function beats(b: number, phrase: number)
	local from, was = old.b, old.phrase
	old.b, old.phrase = b, phrase
	local wrap = phrase == was + 1
	if #seats == 0 or was < 0 or (not wrap and phrase ~= was) or (if wrap then b + Rules.PHRASE - from else b - from) > 1 then
		return
	end
	if wrap then
		from = -0.001
	end
	local ending = Rules.ending(phrase)
	for _, i in seats do
		for _, h in Rules.score(i, ending) do
			if h.at > from and h.at <= b then
				strike(i, h, phrase)
			end
		end
	end
	local n = #seats
	local top = FIRE * CF(0, 5, 0)
	local function on(at: number): boolean
		return at > from and at <= b
	end
	if on(Rules.SLAM) or ending == "out" and on(Rules.AGAIN) then
		-- Общий удар: снег кольцом от костра
		for k = 1, 8 do
			local a = k * pi / 4
			Fx.burst(FIRE * A(0, a, 0) * CF(0, 0.6, -4.6) * A(-1.25, 0, 0), 2 + n, { color = WHITE, color2 = SNOW, size = 2.2, life = 0.8, speed = 14 + 4 * n, smoke = true, spread = 24, gravity = 4 })
		end
		if inside() then
			Fx.shake(0.45 + 0.12 * n)
		end
		if ending == "leap" or on(Rules.AGAIN) then
			ember(top, 10 + 5 * n, 26, 1.2)
			hear(top.Position, "fire", 1.1, 0.9)
		else
			hear(top.Position, "sneeze", 1.5, 0.8)
		end
	end
	if ending == "leap" then
		if on(25.9) then -- салют на самом верху
			local up = FIRE * CF(0, 11 + 2.5 * n, 0)
			hear(up.Position, "win", 1.15, 0.45)
			Fx.burst(up, 14 + 7 * n, { color = Color3.fromHex("FFE36B"), color2 = Color3.fromHex("FF5E8A"), size = 1.3, life = 1.3, speed = 22 + 3 * n, spread = 180, gravity = 16 })
			if n >= 3 then
				Fx.burst(up, 10 * n, { color = Color3.fromHex("7CF0C4"), color2 = Color3.fromHex("5EB4FF"), size = 1.6, life = 1.6, speed = 34, spread = 180, gravity = 14 })
			end
		elseif on(29.3) then
			ember(top, 10, 15, 1.1)
			hear(top.Position, "fire", 1.5, 0.5)
		end
	elseif on(25.1) then -- погас
		hear(top.Position, "steam", 1.1, 0.7)
		Fx.burst(FIRE * CF(0, 2.6, 0), 14, { color = Color3.fromHex("8E97AD"), color2 = Color3.fromHex("5C6480"), size = 2.6, life = 1.6, speed = 7, smoke = true, spread = 30, gravity = -5 })
	elseif on(26.6) then
		hear(top.Position, "peep", 0.9, 0.5)
	end
end

---------------------------------------------------------------------------
-- Каждый кадр
---------------------------------------------------------------------------
local function campfire()
	local list = {}
	for _, m in workspace:GetDescendants() do
		if m.Name == "campfire" and m:IsA("Model") and (m.WorldPivot.Position - Rules.FIRE).Magnitude < 8 then
			for _, p in m:GetDescendants() do
				if p:IsA("BasePart") and string.find(p.Name, "Glow") then
					table.insert(list, { part = p, tall = string.find(p.Name, "^FlameR") ~= nil })
				end
			end
		end
	end
	if #list > 0 then
		fires = list
	end
end
local function blow(tall: boolean, all: boolean) -- высокие языки уходят в огонька; погас: уходят все
	local list = fires
	if tall == hid and all == gone or not list then
		return
	end
	hid, gone = tall, all
	for _, f in list do
		f.part.LocalTransparencyModifier = if all or tall and f.tall then 1 else 0
	end
end
local searched = false
local still = 0 -- никого: огонёк ушёл, вещи легли на места, дальше считать нечего
local function step(dt: number, now: number)
	crew()
	still = if #seats > 0 then 0 else still + dt
	if still > 4 then
		return
	end
	local b, phrase = Rules.beat(now)
	local n = #seats
	beats(b, phrase)
	-- Шкуры
	for _, s in skins do
		local deep = 0.05
		if table.find(seats, s.seat) then
			local last = Rules.near(s.seat, b, phrase, s.side)
			local d = Rules.dent((b - last.at) * Rules.BEAT)
			deep += s.deep * min(1.2, 0.55 + 0.3 * last.power) * max(d, -0.08)
		end
		deep = max(0.03, deep)
		local k = V3(s.r, deep, s.r)
		s.part.Size = s.size * k
		s.part.CFrame = s.rim * CF(s.rel.Position * k) * s.rel.Rotation
	end
	-- Огонёк
	heat += ((if n > 0 then 1 else 0) - heat) * (1 - exp(-dt * 2.6))
	Camp.drums = heat > 0.02
	if heat > 0.3 and not searched then
		searched = true
		campfire()
	end
	local rig = flame
	if rig then
		local mood = Man.mood(b, phrase)
		local turn = if b < 20 then Rules.turn(b, phrase, seats) else 0
		local to = if turn > 0 then Man.yawTo(turn) else 0 -- в развязке лицом к дороге и камере
		-- К зрителю спиной не встаёт: доворачивается к барабанщику, пока видно лицо
		local eye = FIRE:PointToObjectSpace(Env.camera().CFrame.Position)
		local front = math.atan2(-eye.X, -eye.Z)
		to = front + clamp((to - front + pi) % (2 * pi) - pi, -0.75, 0.75)
		aim += ((to - aim + pi) % (2 * pi) - pi) * (1 - exp(-dt * 5))
		local s = Man.spark(b, phrase, n, turn, heat, aim)
		if heat < 0.02 then
			rig:place(AWAY)
			blow(false, false)
		else
			local want = (0.72 + 0.11 * n) * s.size
			if abs(want - size) > 0.03 then
				local was = size
				size = want
				rig:resize(max(0.05, want) / max(0.05, was))
			end
			rig:set("Head", s.nod)
			rig:set("ArmL", 0, 0, s.armL)
			rig:set("ArmR", 0, 0, -s.armR)
			rig:set("Curl", 0.1, 0, s.curl)
			rig:set("Tail", 0.3 * s.tail, 0, s.tail)
			local mid = 2.4 * size
			rig:place(if s.gone then AWAY else FIRE * CF(0, 1.9 * heat + s.high + mid, 0) * A(0, s.yaw, 0) * A(s.pitch, 0, s.roll) * CF(0, -mid, 0))
			local blink = s.happy or (now % 3.1) < 0.12
			if blink ~= shut or eyes.Shut[1] and eyes.Shut[1].LocalTransparencyModifier == eyes.Open[1].LocalTransparencyModifier then
				shut = blink
				for _, p in eyes.Shut do
					p.LocalTransparencyModifier = if blink then 0 else 1
				end
				for _, p in eyes.Open do
					p.LocalTransparencyModifier = if blink then 1 else 0
				end
			end
			blow(heat > 0.35, s.gone)
			-- След из искр, пока летает
			if s.high > 3.5 and not s.gone then
				sparks += dt * 26
				if sparks > 1 then
					sparks = 0
					ember(FIRE * CF(0, 1 + s.high, 0), 1, 4, 0.9)
				end
			end
		end
		if light then
			light.Brightness = if s.gone then 0 else heat * (0.55 + 0.6 * exp(-7 * (b % 1) * Rules.BEAT) + 0.8 * mood.slam) * (0.7 + 0.1 * n)
		end
	end
	-- Зайцы: чем больше играют, тем больше их в норах. Выглядывают на слабую долю, в тишине торчат одни уши.
	for i, hare in hares do
		if heat < 0.05 or i > max(1, n) then
			hare:place(AWAY)
			continue
		end
		local a = HARE[i]
		local x = (b + 0.5 + 0.13 * i) % 1
		local jump = 0.45 + 0.75 * abs(sin(pi * x))
		local hush = Man.mood(b, phrase).hush
		local e = (b - (if Rules.ending(phrase) == "out" then Rules.AGAIN else Rules.SLAM)) * Rules.BEAT
		local fly = if e > 0 and e < 1.3 then 4 * (e / 1.3) * (1 - e / 1.3) else 0
		local dark = if Rules.ending(phrase) == "out" then bell(b, 25, 25.5, 27.8, 28) else 0
		local y = -2.1 + 2.0 * jump * (1 - 0.8 * max(hush, dark)) + 4.2 * fly
		local lag = 0.3 * sin((b + 0.5) * pi - 0.8)
		hare:set("EarL", 0.15 * lag, 0, -0.35 * abs(lag) - 0.4 * dark)
		hare:set("EarR", 0.15 * lag, 0, 0.35 * abs(lag) + 0.4 * dark)
		hare:place(FIRE * A(0, a, 0) * CF(0, y * heat - 2.6 * (1 - heat), 15.6) * A(-2 * pi * ease(if fly > 0 then e / 1.2 else 0), 0.35 * sin(b * pi / 2 + i), 0.16 * sin(b * pi)))
	end
end
-- Колотушки и крышки: лежат, пока кисть не взялась за ручку, дальше едут с кистью. Ушёл: бросает их через голову обратно на место.
local TOSS = 0.62
local function after(dt: number, now: number)
	if still > 4 then
		return
	end
	local b, phrase = Rules.beat(now)
	for _, t in tools do
		local one, rest = who[t.seat], t.rest
		local m = one and one.mark
		local e = if m then now - m.at - m.b - Rules.GRIP else -1
		local hand = if one and e >= 0 then Stance.hand(one.doll, if t.side < 0 then "L" else "R") else nil
		local at = rest
		if one and hand then
			local p = hand.Position
			local seat = Rules.seat(t.seat)
			local to: CFrame
			if t.seat == 2 then
				local arm = Man.arm(2, b, phrase, t.side)
				local hit = seat * (Man.TALL + V3(0.62 * t.side, 0, 0))
				local up = clamp(arm.up * arm.high, 0, 1)
				local back = seat:VectorToWorldSpace(V3(-0.25 * t.side, 0.75, 0.75)).Unit
				local dir = (hit - p).Unit:Lerp(back, ease(up * 1.15))
				to = CFrame.lookAt(p, p + dir)
			else
				local other = Stance.hand(one.doll, if t.side < 0 then "R" else "L")
				local q = if other then other.Position else p + V3(1, 0, 0)
				to = if (q - p).Magnitude > 0.05 then CFrame.lookAt(p, q) else hand
			end
			t.off = t.off or rest.Position - p
			local w = ease(e / Rules.LIFT)
			at = CF(p + (t.off :: Vector3) * (1 - w)) * rest.Rotation:Lerp(to.Rotation, w)
			t.last, t.fly = at, 0
		elseif t.last then
			t.fly += dt
			t.off = nil
			local u, from = t.fly / TOSS, t.last :: CFrame
			if u < 1 then
				at = CF(from.Position:Lerp(rest.Position, u) + V3(0, 7 * u * (1 - u), 0)) * from.Rotation:Lerp(rest.Rotation, ease(u)) * A(-2 * pi * u, 0, 0)
			else
				if t.fly - dt < TOSS then
					hear(rest.Position, if t.seat == 2 then "knock" else "glass", 1.1 + 0.1 * t.side, 0.35)
				end
				local s = t.fly - TOSS -- лёг и покачался
				at = rest * CF(0, 0.12 * exp(-7 * s) * abs(sin(16 * s)), 0) * A(0.22 * exp(-6 * s) * sin(19 * s), 0, 0)
				if s > 0.8 then
					t.last = nil
				end
			end
		end
		t.model:PivotTo(at)
	end
end
local function offer(p: Vector3): Place.Offer?
	local best, far = 0, 7.5
	for i = 1, Rules.SEATS do
		local d = ((Rules.seat(i).Position - p) * V3(1, 0.4, 1)).Magnitude
		if not who[i] and d < far then
			best, far = i, d
		end
	end
	if best == 0 then
		return nil
	end
	return { key = "drums:" .. best, at = Rules.seat(best), high = 5, long = 1, icon = ({ "drum_jump", "drum_tall", "drum_bongo", "drum_lid" })[best], say = if best == 1 then "drums_jump" else "drums_go", use = "play", a = best }
end
-- Камера сбоку: игрок и огонёк лицом друг к другу, остальные за ними. К общему удару отходит к дороге, чтобы видеть всех.
local function view(one: Place.One, m: Place.Mark, t: number): (CFrame?, number)
	local i = clamp(m.a, 1, Rules.SEATS)
	local b, phrase = Rules.beat(m.at + t)
	local mood = Man.mood(b, phrase)
	local n = #seats
	local side = if Rules.ANGLES[i] > 0 then 1 else -1
	local seat = CF(0, 0, 0) * A(0, Rules.ANGLES[i], 0) * CF(0, 0, Rules.R)
	local out = 1 + 0.07 * max(0, n - 1)
	local at = seat * V3(side * (8.8 + 0.5 * sin(t * 0.31)) * out, 4.8 + 0.25 * n, -5.9 * out)
	local to = seat * V3(0, 3.6, -4.7)
	if i == 1 then -- прыгун взлетает высоко: отходим и глядим выше
		at, to = at + V3(side * 1.4, 0.6, -0.6), to + V3(0, 1.5, 0)
	end
	local all = if n > 1 and t > m.b + 2 then bell(b, 19.5, 21.8, 29, 31) else 0
	at = at:Lerp(V3(side * 7, 5.8, -10 - n), all) -- сбоку от костра: свой барабан не прячется за огоньком
	to = to:Lerp(V3(0, 4, 1), all)
	local lift = if mood.out then bell(b, 28, 28.8, 30, 31.5) else bell(b, 24, 25, 27, 29.5) -- провожает огонька вверх
	at += (at * V3(1, 0, 1)).Unit * 5 * lift - V3(0, 2.8 * lift, 0)
	to = to:Lerp(V3(0, 7.8 + n, 0) + to * V3(0.4, 0, 0.4), 0.8 * lift)
	local _ = one
	return CFrame.lookAt(FIRE * at, FIRE * to), 60 + 2 * all + 4 * lift - 4 * mood.hush
end
local function leave(_: Place.One, m: Place.Mark): CFrame?
	return if m.a == 3 then Rules.seat(3) * CF(0, 0, 2.1) else nil
end
function Drums.init()
	Place.add("drums", { at = Rules.FIRE, far = 110, build = build, pose = pose, view = view, leave = leave, offer = offer, step = step, after = after })
end
return Drums
