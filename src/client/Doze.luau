--!strict
-- Спящий король йети в лагере: кто щекочет, что он делает, мишка, колпак, буквы сна, пузырь под носом, перья, камера. Кадр за кадром по строке сервера (Shared/Doze).
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")
local Rules = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Doze"))
local Animator = require(script.Parent.Animator)
local Camp = require(script.Parent.CampView)
local Env = require(script.Parent.Env)
local Fx = require(script.Parent.Fx)
local Make = require(script.Parent.Make)
local Man = require(script.Parent.DozeMan)
local Place = require(script.Parent.Place)
local Rig = require(script.Parent.Rig)
local Sound = require(script.Parent.Sound)
local Stance = require(script.Parent.Stance)
local Yeti = require(script.Parent.DozeYeti)
local Lumps = require(script.Parent.SnowMan)

local Doze = {}
local V3, CF, A = Vector3.new, CFrame.new, CFrame.Angles
local sin, pi, max, min, exp, clamp = math.sin, math.pi, math.max, math.min, math.exp, math.clamp
local ease = Stance.ease
local Y, K = Rules.AT, Rules.K
local WHITE, SNOW = Color3.new(1, 1, 1), Color3.fromHex("EAF4FF")
local AWAY = CF(0, -500, 0)

local text: string? = nil
local state = Rules.read(nil)
local folder: Folder
local bear: Rig.Rig? = nil
local cap: Rig.Rig? = nil
local pads: { Model }, plumes: { [number]: Model }, letters: { Model } = {}, {}, {}
local bubble: Part? = nil
local heaps: { [number]: Part } = {}
local laugh = 0
local tickled: { [string]: number } = { L = 0, R = 0 }
local swing = { v = Vector3.zero, p = Vector3.zero, was = Vector3.zero } -- хвост колпака отстаёт от головы
local done: { [string]: boolean } = {}
local kick, from_ = 0, 0 -- рывок того, кого держат
local owed, awake, soft = 0, false, 0
local old: { CFrame }, oldRoot: CFrame? = {}, nil
local popped, blow = 0, 0

local function hear(name: string, pitch: number?, loud: number?)
	local eye = Env.camera().CFrame.Position
	local w = 1 - clamp(((Y.Position - eye).Magnitude - 45) / 90, 0, 1)
	if w > 0.02 then
		Sound.play(name, pitch, (loud or 1) * w)
	end
end
local function once(name: string, at: number, u: number, act: () -> ())
	if u >= at and not done[name] then
		done[name] = true
		if u < at + 0.5 then
			act()
		end
	end
end
local function shake(power: number)
	local me = Place.all[Env.player]
	if me and me.mark and me.mark.place == "doze" then
		Fx.shake(power)
	end
end
local function puff(at: CFrame, n: number, size: number, speed: number, spread: number?)
	Fx.burst(at, n, { color = WHITE, color2 = SNOW, size = size, life = 0.8, speed = speed, smoke = true, spread = spread or 60, gravity = 6 })
end
-- Свод пещеры роняет снег: чем громче смех, тем чаще.
local function fall(n: number)
	for _ = 1, n do
		local at = Y * CF((math.random() - 0.5) * 34, 25 + math.random() * 4, -9 - math.random() * 5)
		Fx.burst(at, 5, { color = WHITE, color2 = SNOW, size = 1.3, life = 1.5, speed = 3, smoke = true, spread = 25, gravity = 30 })
	end
end

---------------------------------------------------------------------------
-- Постройка: по вещи за кадр, после входа
---------------------------------------------------------------------------
local function move(model: Model, at: CFrame)
	model:PivotTo(at)
end
local function thing(id: string, scale: number): Model
	local m = Rig.static(id, Rig.tall(id) * scale, CF(), nil, folder)
	for _, p in m:GetChildren() do
		if p:IsA("BasePart") then
			p.CanCollide, p.CanQuery, p.CastShadow = false, false, false
		end
	end
	m.WorldPivot = CF()
	move(m, AWAY)
	return m
end
local glare: Model? = nil
local glaring = false
local function plume(i: number): Model
	local m = plumes[i]
	if not m then
		m = thing("doze_feather", 1)
		plumes[i] = m
	end
	return m
end
local function build(parent: Folder, todo: { () -> () })
	folder = parent
	table.insert(todo, function()
		for i = 1, 2 do
			pads[i] = thing("doze_pad", K)
		end
	end)
	table.insert(todo, function()
		glare = thing("doze_eye", K * 1.15)
	end)
	table.insert(todo, function()
		cap = Rig.new("doze_cap", Rig.tall("doze_cap") * K * 0.86)
		cap:place(AWAY)
	end)
	table.insert(todo, function()
		bear = Rig.new("doze_bear", Rig.tall("doze_bear") * K * 0.86)
		bear:place(AWAY)
	end)
	table.insert(todo, function()
		for i = 1, 3 do
			letters[i] = thing("doze_z", 1)
		end
		local b = Make.part(V3(1, 1, 1), AWAY, Color3.fromHex("BFEBFF"), folder, Enum.Material.Glass, Enum.PartType.Ball)
		b.Transparency, b.CastShadow, b.Reflectance = 0.45, false, 0.15
		bubble = b
	end)
	table.insert(todo, function()
		for i = 1, Rules.SPOTS do
			plume(i)
		end
	end)
	table.insert(todo, function() -- следы от дороги: идут к пяткам
		Rig.static("doze_trail", Rig.tall("doze_trail"), Y * CF(1.5, 0, -50) * A(0, pi + 0.06, 0), nil, folder)
	end)
	table.insert(todo, function()
		Camp.doze = true
	end)
end
local function heap(i: number): Part
	local p = heaps[i]
	if not p then
		p = Make.part(V3(2.1, 1.5, 2.1), AWAY, WHITE, folder, nil, Enum.PartType.Ball)
		p.CastShadow = false
		heaps[i] = p
	end
	return p
end

---------------------------------------------------------------------------
-- Король
---------------------------------------------------------------------------
local function unit(at: CFrame): CFrame
	local o = Y:ToObjectSpace(at)
	return CF(o.Position / K) * o.Rotation
end
local function face(): Vector3
	return Y * (V3(0, 9.2, -5) * K)
end
local function sole(side: string): CFrame?
	local rig = Camp.yeti
	if not rig then
		return nil
	end
	-- Плоскость подошвы: смотрит на щекотуна, верх стопы вверх
	return rig:node("Leg" .. side .. "3") * A(-pi / 2, 0, 0) * CF(0, 0, -1.3 * K)
end
-- Хвост колпака на пружине: голова дёрнулась, помпон догоняет.
local function hat(dt: number, head: CFrame)
	local c = cap
	if not c then
		return
	end
	local at = head * CF(V3(0.35, 3.05, 0.35) * K) * A(-0.12, 0.35, -0.2)
	local tail = at * V3(0, 6, 3)
	local jerk = if swing.was == Vector3.zero then Vector3.zero else at:VectorToObjectSpace(tail - swing.was)
	swing.was = tail
	local n = max(1, math.ceil(dt * 90))
	for _ = 1, n do
		local h = dt / n
		swing.v += (-swing.p * 70 - swing.v * 5.5) * h - jerk * (3.2 / n)
		swing.p += swing.v * h
	end
	swing.p = V3(clamp(swing.p.X, -0.9, 0.9), clamp(swing.p.Y, -0.9, 0.9), clamp(swing.p.Z, -0.9, 0.9))
	local t = Place.now() % 600
	local x, z = swing.p.Z * 0.9 + swing.p.Y * 0.5 + 0.03 * sin(t * 1.6), -swing.p.X * 0.9 + 0.03 * sin(t * 1.1)
	Rig.shift(c, "Mid", A(x * 0.6, 0, z * 0.6))
	Rig.shift(c, "Tip", A(x, 0, z))
	c:place(at)
end
local function plush(u: number, now: number, wake: boolean)
	local b = bear
	if not b then
		return
	end
	local kind = state.kind
	local at: CFrame
	local limp = 0
	if wake then
		at = Yeti.LOST
	elseif kind == "hold" then
		at = Yeti.thrown(u, now)
		if u < Rules.GRAB and Rules.side(state.spot) == "L" then -- взял слева: всё зеркально, мишка летит вправо
			local t1 = Yeti.thrown(u, now)
			at = CF(-t1.X, t1.Y, t1.Z) * t1.Rotation
		end
		limp = 1 - clamp((u - 0.14) / 1.1, 0, 1)
	elseif kind == "laugh" then
		at = Yeti.bear(u - 2.7, now)
	elseif kind == "drop" then
		at = Yeti.bear(u - 1.85, now)
	else
		at = Yeti.nest(now, laugh)
	end
	if (kind == "laugh" or kind == "drop") and u < (if kind == "laugh" then 2.7 else 1.85) and Rules.side(state.spot) == "L" then
		at = Yeti.LOST
	end
	local w = sin(u * 16) * limp
	Rig.shift(b, "ArmL", A(0, 0, 0.5 * w))
	Rig.shift(b, "ArmR", A(0, 0, -0.5 * w))
	Rig.shift(b, "LegL", A(0.5 * w, 0, 0))
	Rig.shift(b, "LegR", A(-0.5 * w, 0, 0))
	Rig.shift(b, "Head", A(0.12 * sin(now % 600 * 1.65) + 0.25 * w, 0, 0.16))
	b:place(Y * CF(at.Position * K) * at.Rotation * CF(V3(0, -2.3, 0) * K * 0.86))
end
-- Пузырь под носом растёт на выдохе, лопается от первого смешка. Буквы сна плывут вверх.
local function dream(dt: number, now: number, head: CFrame, deep: boolean)
	local t = now % 600
	local b = bubble
	popped = max(0, popped - dt)
	local breath = 0.5 + 0.5 * sin(t * 2 * pi / Yeti.BREATH - 0.55)
	if b then
		local want = if deep and popped <= 0 then 0.35 + 1.75 * breath else 0
		if not deep and blow > 0.7 then
			popped = 1.2
			hear("drip", 1.5, 0.7)
			Fx.burst(b.CFrame, 8, { color = WHITE, color2 = Color3.fromHex("9FE0FF"), size = 0.5, life = 0.35, speed = 12, spread = 180 })
			blow = 0
		end
		blow = if want == 0 then blow * exp(-dt * 30) else blow + (want - blow) * (1 - exp(-dt * 6))
		local s = max(0.05, blow)
		b.Size = V3(s, s, s)
		b.CFrame = if blow < 0.08 then AWAY else head * CF(V3(0.42, 0.55, -2.7) * K) * CF(0, -s * 0.35, -s * 0.4)
	end
	for i, m in letters do
		local u = (t / (Yeti.BREATH * 1.5) + i / 3) % 1
		if deep and u > 0.06 then
			local at = head.Position + Y:VectorToWorldSpace(V3(4.5 + 5 * u + 1.3 * sin(u * 9 + i), 3 + 13 * u, -5 - 2 * u))
			local eye = Env.camera().CFrame.Position
			local size = (0.6 + 1.1 * u) * ease(u / 0.15) * (1 - ease((u - 0.82) / 0.18))
			m:ScaleTo(max(0.05, size))
			move(m, CFrame.lookAt(at, V3(eye.X, at.Y, eye.Z)) * A(0, 0, 0.3 * sin(u * 8 + i)))
		else
			move(m, AWAY)
		end
	end
end

-- Сила ветра от чиха: для снега и камеры
local function sounds(u: number, now: number)
	local kind = state.kind
	local t = now % 600
	if kind == "calm" or kind == "hold" then
		local cycle = math.floor(t / Yeti.BREATH - 0.3)
		if cycle % 2 == 0 and laugh < 0.12 and not (kind == "hold" and u < Rules.GRAB) then
			once("snore" .. cycle, 0, 0, function()
				hear("doze.snore", 1, 0.5)
			end)
		end
		-- Хихикает пачками, потом хохочет: звук в такт плечам
		local h = math.floor(t * 8.5 / (2 * pi) - 0.1)
		if laugh > 0.16 and h ~= math.floor((t - 1 / 60) * 8.5 / (2 * pi) - 0.4) and (h % 7 < 4 or laugh > 0.62) then
			once("ha" .. h, 0, 0, function()
				hear("doze.laugh", 1, 0.3 + 0.7 * laugh)
				if laugh > 0.55 then
					shake(0.12 * laugh)
				end
			end)
		end
		if laugh > 0.45 then
			local n = math.floor(t * (1 + 5 * laugh))
			once("fall" .. n, 0, 0, function()
				fall(1)
			end)
		end
		if laugh > 0.72 then -- лапа и пятки бьют по снегу
			local slap = math.floor((t * 8.5 * 0.375 + 0.4) / (2 * pi) + 0.02)
			once("slap" .. slap, 0, 0, function()
				hear("land", 0.7, 0.5)
				shake(0.3)
				puff(Y * CF(18.5, 0.5, -6), 7, 2.2, 14)
			end)
		end
	end
	if kind == "hold" then
		once("grab0", 0.12, u, function()
			hear("doze.sniff", 0.6, 0.6)
			hear("boing", 0.8, 0.3)
		end)
		once("bear", 0.89, u, function()
			hear("snow_hit", 0.9, 0.4)
		end)
		once("grab", 0.98, u, function()
			hear("land", 0.75, 0.9)
			hear("snow_man", 1, 0.6)
			shake(0.45)
			puff(Rules.spot(state.spot) * CF(0, 1, 0), 12, 2, 13)
		end)
		once("up", 1.15, u, function()
			hear("oops", 1.05, 0.5)
		end)
		once("nose", 1.85, u, function()
			hear("doze.sniff", 0.7, 0.8)
		end)
		once("hug", 2.6, u, function()
			hear("doze.breath", 0.7, 0.7)
			hear("doze.grunt", 1, 0.5)
			Fx.burst(Y * CF(0, 11, -12), 8, { color = Color3.fromHex("FF7FB0"), color2 = Color3.fromHex("FFD1E4"), size = 1.3, life = 1.3, speed = 6, spread = 70, gravity = -4 })
		end)
	elseif kind == "eye" then
		once("eye", 0.1, u, function()
			hear("creak", 0.7, 0.5)
		end)
		once("whistle", 0.75, u, function()
			hear("peep", 0.7, 0.35)
			Fx.burst(Rules.spot(1) * CF(0, 4.5, 0), 3, { color = Color3.fromHex("FFD93D"), size = 0.8, life = 1, speed = 4, spread = 40, gravity = -5 })
		end)
		once("hm", 1.95, u, function()
			hear("doze.breath", 0.8, 0.5)
		end)
	elseif kind == "kick" then
		once("snort", 0.02, u, function()
			hear("doze.grunt", 1, 0.9)
		end)
		once("boot", Rules.BOOT, u, function()
			hear("bo_hit", 1.05, 1.1)
			hear("boing", 0.7, 0.9)
			shake(0.9)
			fall(5)
			puff(Rules.spot(state.spot) * CF(0, 2.5, 0), 14, 1.8, 24, 40)
		end)
		once("fly", Rules.BOOT + 0.12, u, function()
			hear("oops", 1.1, 0.7)
		end)
		once("sigh", 1.25, u, function()
			hear("doze.breath", 0.75, 0.7)
		end)
	elseif kind == "sneeze" then
		once("aa", 0.1, u, function()
			hear("doze.sniff", 0.62, 0.9)
		end)
		once("aaa", 0.6, u, function()
			hear("doze.breath", 1.3, 0.9)
		end)
		once("choo", Rules.BLAST, u, function()
			hear("doze.sneeze", 1, 1.3)
			hear("bo_hit", 0.9, 0.7)
			shake(1.1)
			local mouth = Y * CF(V3(0, 7.8, -8) * K)
			Fx.burst(mouth * A(-0.12, 0, 0), 34, { color = WHITE, color2 = SNOW, size = 3.4, life = 0.9, speed = 78, smoke = true, spread = 17 })
			Fx.burst(mouth, 24, { color = Color3.fromHex("BDEBFF"), color2 = WHITE, size = 0.7, life = 0.8, speed = 90, spread = 22, gravity = 40 })
			for x = -2, 2 do
				puff(Y * CF(x * 7, 0.6, -20 - 3 * math.abs(x)) * A(-0.3, 0, 0), 9, 2.6, 26, 30)
			end
			fall(9)
		end)
		once("down", Rules.BLAST + Man.AIR, u, function()
			hear("land", 0.9, 0.8)
			hear("snow_man", 0.9, 0.5)
		end)
		once("rub", 2.25, u, function()
			hear("doze.sniff", 0.8, 0.5)
		end)
		once("smack", 3.35, u, function()
			hear("chomp", 0.6, 0.3)
		end)
	elseif kind == "laugh" then
		once("burst", Rules.TOSS, u, function()
			hear("doze.laugh", 1, 1)
			hear("boing", 0.8, 0.8)
			shake(0.6)
			fall(6)
			Fx.burst(Y * CF(0, 12, -14), 12, { color = Color3.fromHex("FFD93D"), color2 = WHITE, size = 1.2, life = 0.8, speed = 20, spread = 70, gravity = 20 })
		end)
		for i = 0, 6 do
			once("lol" .. i, Rules.TOSS + 0.25 + i * 0.24, u, function()
				hear("doze.laugh", 1, 1)
				fall(1)
			end)
		end
		once("tada", Man.LANDS, u, function()
			hear("land", 1.1, 0.8)
			puff(Rules.land(state.spot, Rules.NEAR), 14, 2, 15)
		end)
		once("ta", Man.LANDS + 0.55, u, function()
			hear("win", 1.15, 0.45)
		end)
	elseif kind == "drop" then
		once("yawn", 0.1, u, function()
			hear("doze.breath", 0.6, 0.7)
		end)
		once("slip", Rules.OPEN + 0.1, u, function()
			hear("snow_throw", 0.8, 0.6)
		end)
		once("sat", Rules.OPEN + 0.8, u, function()
			hear("land", 1.25, 0.6)
			puff(Y * CF(0, 0.5, -15), 9, 1.6, 10)
		end)
	end
end

local function read(now: number): { [string]: number }
	local new = Workspace:GetAttribute("Doze") :: string?
	if new ~= text then
		text = new
		local s = Rules.read(new)
		if s.kind ~= state.kind or s.at ~= state.at then
			table.clear(done)
		elseif s.kind == "hold" and s.level > Rules.level(state, s.from) + 0.05 then
			kick = 1 -- рванулся: видят все
			hear("snow_shake", 1.2, 0.4)
		end
		state = s
	end
	local n: { [string]: number } = { L = 0, R = 0 }
	for _, one in Place.all do
		local m = one.mark
		if m and m.place == "doze" and m.kind == "tickle" and now - m.at > max(m.b, Rules.WALK) then
			n[Rules.side(m.a)] += 1
		end
	end
	return n
end
-- Приоткрытый глаз горит и медленно ведёт зрачком от одного к другому. Открывается тот, что ближе к моей камере.
local function peeping(rig: Rig.Rig, u: number, open: boolean)
	local ball = glare
	if not ball then
		return
	end
	if not open or u < 0.08 or u > 2.2 then
		if glaring then
			glaring = false
			move(ball, AWAY)
		end
		return
	end
	glaring = true
	local at = rig:node("Head"):VectorToWorldSpace(V3(if Yeti.eye == 1 then -0.4 else 0.4, 0, -1).Unit * 1.5) + rig:node(if Yeti.eye == 1 then "LidL" else "LidR").Position -- глазница глубже, чем кость века
	local list: { Vector3 } = {}
	for _, one in Place.all do
		if one.mark and one.mark.place == "doze" then
			table.insert(list, one.shown.Position + V3(0, 3.5, 0))
		end
	end
	table.sort(list, function(a, b)
		return Y:PointToObjectSpace(a).X > Y:PointToObjectSpace(b).X
	end)
	if #list == 0 then
		list = { Y * V3(0, 3, -30) }
	end
	if #list == 1 then -- на одного: мимо, вернулся, уставился
		table.insert(list, 1, list[1] + Y:VectorToWorldSpace(V3(if Yeti.eye == 1 then 14 else -14, 0, -8)))
		table.insert(list, list[2])
	end
	local q = clamp((u - 0.45) / 1.25, 0, 1) * (#list - 1)
	local k = min(math.floor(q), #list - 2)
	local see = list[k + 1]:Lerp(list[k + 2], ease((q - k) * 1.5 - 0.25)) -- на каждом чуть задержится
	move(ball, CFrame.lookAt(at, see))
end
local function step(dt: number, now: number)
	local rig = Camp.yeti
	local n = read(now)
	if not rig or Camp.film then
		if owed ~= -1 then
			owed = -1
			if bear and cap then
				bear:place(AWAY)
				cap:place(AWAY)
			end
			for _, list in { pads, letters } do
				for _, m in list do
					move(m, AWAY)
				end
			end
			if bubble then
				bubble.CFrame = AWAY
			end
		end
		return
	end
	-- Издалека хватает двадцати кадров в секунду
	owed = max(0, owed) + dt
	if (Env.camera().CFrame.Position - Y.Position).Magnitude > 75 and owed < 0.045 then
		return
	end
	dt, owed = owed, 0
	local wake = ((Workspace:GetAttribute("YetiEvent") :: number?) or 0) > now
	if wake ~= awake then
		awake, soft = wake, 0.9
		old = {}
		for i, node in rig.nodes :: any do
			old[i] = node.rot
		end
		oldRoot = rig.root
		if wake then
			swing.was = Vector3.zero
		end
	end
	laugh = Rules.level(state, now)
	if state.kind == "sneeze" or state.kind == "kick" or state.kind == "laugh" or state.kind == "drop" then
		laugh = 0
	end
	kick *= exp(-dt * 1.9)
	for side, count in n do
		tickled[side] += (min(1, count * 0.75) - tickled[side]) * (1 - exp(-dt * 7))
	end
	local u = now - state.at
	if wake then
		Animator.step(rig, dt, Y, "roar", 0)
	else
		local from = nil
		if state.kind == "hold" then
			local at = unit(Rules.spot(state.spot))
			from = CF(at.X, 3 / K, at.Z) * at.Rotation
		end
		if state.kind == "eye" and u < 0.06 then
			Yeti.eye = if Y:PointToObjectSpace(Env.camera().CFrame.Position).X > 0 then 2 else 1
		end
		Yeti.put(rig, Y, Yeti.pose(state, { now = now, laugh = laugh, L = tickled.L, R = tickled.R }, from))
	end
	if soft > 0 and oldRoot then
		soft -= dt
		local w = 1 - ease(soft / 0.9)
		for i, node in rig.nodes :: any do
			node.rot = old[i]:Lerp(node.rot, w)
		end
		rig:place((oldRoot :: CFrame):Lerp(rig.root :: CFrame, w))
	end
	for i, side in { "L", "R" } do
		local pad = pads[i]
		if pad then
			move(pad, rig:node("Leg" .. side .. "3") * CF(0, -1.27 * K, 0.1))
		end
	end
	peeping(rig, u, not wake and state.kind == "eye")
	local head = rig:node("Head")
	hat(dt, head)
	plush(u, now, wake)
	dream(dt, now, head, not wake and laugh < 0.1 and (state.kind == "calm" or state.kind == "hold" and u > Rules.GRAB + 0.5))
	if not wake then
		sounds(u, now)
	end
end

---------------------------------------------------------------------------
-- Игроки
---------------------------------------------------------------------------
local shownPlume: { [number]: boolean } = {}
local function pose(one: Place.One, m: Place.Mark, t: number, dt: number): (CFrame, Stance.Spec, any, string, number?)
	local doll = one.doll
	local now = Place.now()
	local i = clamp(m.a, 1, Rules.SPOTS)
	local scene: Man.Scene = { now = now, laugh = laugh, sole = sole(Rules.side(i)), face = face(), eye = if state.kind == "eye" then now - state.at else nil, kick = kick }
	local out: Man.Out
	if m.kind == "tickle" then
		local long = max(m.b, Rules.WALK)
		out = Man.tickle(i, t, long, one.start, doll.k, doll.arm, scene)
		if Place.once(one, "pluck", long - Rules.PICK + 0.16, t) then
			hear("snow_hit", 1.7, 0.4)
			puff(Man.nest(i) * CF(0, 0.6, 0), 5, 0.6, 4, 50)
		end
	elseif m.kind == "blown" then
		out = Man.blown(i, t, doll.k, scene, one.start)
		if Place.once(one, "off", 1.82 + Rules.BLAST, t) then
			hear("snow_shake", 1, 0.8)
			puff(out.at * CF(0, 2.4, 0), 10, 1.2, 12, 180)
		elseif Place.once(one, "thump", Rules.BLAST + Man.AIR, t) then
			puff(out.at * CF(0, 0.5, 1), 14, 2.2, 15, 80)
		end
	elseif m.kind == "kicked" then
		out = Man.kicked(i, t, doll.k, doll.d.stand, scene, one.start)
		if Place.once(one, "plant", Rules.BOOT + Man.DIVE, t) then
			puff(out.at * CF(0, 0.5, 0), 20, 2.6, 22, 70)
			Lumps.chunks(out.at.Position + V3(0, 0.6, 0), 9, 20, 1.1, out.at.Y)
			hear("snow_man", 0.8, 0.9)
			shake(0.6)
		elseif Place.once(one, "pop", Rules.BOOT + 1.75, t) then
			puff(out.at * CF(0, 1, 0), 14, 1.8, 18, 100)
			Lumps.chunks(out.at.Position + V3(0, 1, 0), 7, 16, 0.8, out.at.Y)
			hear("snow_out", 1, 0.8)
		end
	elseif m.kind == "held" then
		out = Man.hug(i, t, t, doll.d.stand, scene)
	elseif m.kind == "flung" then
		out = Man.flung(i, t, doll.d.stand, scene)
	else
		out = Man.slid(i, t, doll.d.stand, doll.k, scene)
	end
	one.gap.out = out
	one.gap.i = i
	return out.at, out.s, out.o, out.name, out.soft
end
-- Перо и снег на голове встают после тел: кисть и голова уже на месте.
local lost: { [number]: number }, nested: { [number]: boolean } = {}, {}
local function after(_: number, now: number)
	local used: { [number]: boolean } = {}
	local white: { [number]: boolean } = {}
	for _, one in Place.all do
		local m, out = one.mark, one.gap.out :: Man.Out?
		if m and m.place == "doze" and out then
			local i = one.gap.i :: number
			if out.feather and (m.kind == "tickle" or shownPlume[i]) then -- чихнул раньше, чем дошли до корзины: пера в руке и не было
				local at: CFrame = out.feather
				if m.kind == "tickle" and state.kind == "eye" and at == CFrame.identity then -- за спиной, ниже плеч: кончик вниз и вбок
					local x = if i % 2 == 1 then -1 else 1
					at = one.shown * CF(-0.75 * x * one.doll.k, (2.75 + out.s.hip.Y) * one.doll.k, 0.72 * one.doll.k) * A(0, 0, -2.05 * x)
				elseif at == CFrame.identity or out.fist then -- просто в кулаке, кончиком вверх
					local side = if i % 2 == 1 then "L" else "R"
					local hand = Stance.hand(one.doll, side)
					local fist = if hand then CFrame.lookAt(hand.Position, hand.Position + one.shown.LookVector) * A(-0.35, 0, if side == "L" then 0.3 else -0.3) * CF(0, -0.3, 0) else AWAY
					at = if at == CFrame.identity then fist else at:Lerp(fist, out.fist :: number)
				end
				used[i] = true
				move(plume(i), at)
			end
			if out.snow and out.snow > 0 and one.doll.man.head then
				white[i] = true
				local p = heap(i)
				p.CFrame = (one.doll.man.head :: CFrame) * CF(0, 0.55 * one.doll.k, 0) * A(0.2, 0, 0.15)
				p.Size = V3(1.5, 1.05, 1.5) * one.doll.k * out.snow
			end
			if out.mound and out.mound > 0 then
				white[i] = true
				local p = heap(i)
				p.CFrame = CF(Rules.land(i, Rules.FAR - 4).Position)
				p.Size = V3(5.2, 1.7 * out.mound, 5.2)
			end
		end
	end
	for i, m in plumes do
		if not used[i] then
			-- Отпустил: перо пропало, а через пару секунд выросло из корзины снова
			local back = if lost[i] then ease((now - lost[i] - 2.5) / 0.5) else 1
			if shownPlume[i] then
				lost[i] = now
				move(m, AWAY)
			elseif back > 0 and not nested[i] then
				nested[i] = back >= 1
				move(m, Man.nest(i) * CF(0, -2.6 * (1 - back), 0))
			end
		else
			nested[i] = false
		end
	end
	for i, p in heaps do
		if not white[i] then
			p.CFrame = AWAY
		end
	end
	shownPlume = used
end
-- Чужие места: только свободные, ближайшее.
local function offer(p: Vector3): Place.Offer?
	local gap = (p - Y * V3(0, 3, -22)).Magnitude
	if gap > Rules.REACH + 6 or awake or state.kind ~= "calm" and state.kind ~= "hold" then
		return nil
	end
	local taken: { [number]: boolean } = {}
	for _, one in Place.all do
		if one.mark and one.mark.place == "doze" then
			taken[one.mark.a] = true
		end
	end
	local best, near = nil :: number?, Rules.REACH
	for i = 1, Rules.SPOTS do
		local d = (Rules.spot(i).Position + V3(0, 3, 0) - p).Magnitude
		d += (if i % 2 == 1 then 4 else 0) + (if i > 2 then 3 else 0) -- правую пятку предлагаю охотнее: оттуда камера видит лицо
		if not taken[i] and d < near then
			best, near = i, d
		end
	end
	if not best then
		return nil
	end
	local free = state.kind == "hold"
	return { key = "doze" .. (if free then "!" else ":") .. best, at = Rules.spot(best), high = 5, long = 2, icon = if free then "doze_bear" else "doze_feather", say = if free then "doze_free" else "doze_tickle", use = "tickle", a = best }
end
-- Камера: видно и морду, и пятки, и лицо щекотуна сбоку.
local function view(one: Place.One, m: Place.Mark, t: number): (CFrame?, number)
	local left = m.a % 2 == 1
	-- Из-за плеча щекотуна: подошва, перо и вся морда над ними.
	local x = if left then -1 else 1
	local at: Vector3, see: Vector3, fov = V3(22 * x, 5.2, -26), V3(4.5 * x, 7.4, -13), 54
	local man = Y:PointToObjectSpace(one.shown.Position)
	if m.kind == "tickle" then
		-- Пока бежит, взгляд держит его, а не пустую пятку
		local off = (man - Y:PointToObjectSpace(Rules.spot(m.a).Position)) * V3(1, 0, 1)
		see = (see :: Vector3):Lerp(V3(man.X, 4.2, man.Z), 0.6 * ease((off.Magnitude - 1) / 6))
	elseif m.kind == "kicked" then
		-- Замах: камера чуть подаётся вниз. Удар: летит на зрителя, камера пятится и провожает до сугроба
		local low, w = ease(t / 0.4), ease((t - Rules.BOOT) / 0.75)
		at = (at + V3(0, -1.8, 0) * low):Lerp(V3(9 * x, 5, -54), w)
		see = (see + V3(0, 0.8, 0) * low):Lerp(V3(man.X * 0.7, 3 + man.Y * 0.5, man.Z + 5), w)
	end
	if m.kind == "blown" then
		-- Летит: камера провожает и отъезжает
		local w = ease((t - Rules.BLAST) / 0.7)
		at, see = at:Lerp(V3(10 * x, 6, -56), w), (see :: Vector3):Lerp(V3(man.X * 0.6, 3 + man.Y * 0.6, man.Z + 4), w)
	elseif m.kind == "held" or m.kind == "flung" or m.kind == "slid" then
		if m.kind == "held" then -- замахнулся: камера уходит вперёд, лицом к лапе, иначе игрока в кулаке не видно, потом подъезжает к объятиям
			local back = ease((t - 0.2) / 0.75)
			at, see = at:Lerp(V3(2 * x, 6.5, -43), back), (see :: Vector3):Lerp(V3(3 * x, 7, -14), back)
		end
		local w = if m.kind == "held" then ease((t - 1.6) / 1.2) else 1
		local close, face_ = V3(4, 7.6, -33), V3(-0.8, 9.6, -8) -- на объятия камера смотрит спереди, лицом к лицу
		at, see, fov = at:Lerp(close, w), (see :: Vector3):Lerp(face_, w), fov + (40 - fov) * w
		if m.kind == "flung" then
			local f = ease((t - Rules.TOSS) / 0.9)
			at, see, fov = at:Lerp(V3(9 * x, 6, -50), f), see:Lerp(V3(man.X * 0.5, 4 + man.Y * 0.5, -21), f), 40 + 14 * f
		elseif m.kind == "slid" then
			local f = ease((t - Rules.OPEN) / 1.2)
			at, see, fov = at:Lerp(V3(17, 6, -37), f), see:Lerp(V3(man.X * 0.6, 4.6, man.Z * 0.6 - 4), f), 40 + 12 * f
		end
	end
	if m.kind == "tickle" and state.kind == "eye" then
		-- Приоткрыл глаз: камера ныряет вниз и вбок, сверху горит глаз, под ним замерли люди
		local w = Man.bell(Place.now() - state.at, 0.05, 0.75, 1.95, 2.5)
		at, see, fov = at:Lerp(V3(13 * x, 1.7, -30), w), (see :: Vector3):Lerp(V3(1.4 * x, 6.3, -13), w), fov + (62 - fov) * w
	end
	return CFrame.lookAt(Y * at, Y * (see :: Vector3)), fov
end
local function jump(_: Place.One, m: Place.Mark, _: number): string?
	if m.kind == "tickle" then
		return "out"
	elseif m.kind == "held" then
		kick = max(kick, 0.8)
		return "wriggle"
	end
	return "stay"
end
local function roam(m: Place.Mark, _: number): boolean
	return m.kind == "tickle"
end

function Doze.init()
	Place.add("doze", { at = Y.Position, far = 230, build = build, pose = pose, view = view, jump = jump, roam = roam, offer = offer, step = step, after = after })
end
Doze.state = function(): Rules.State
	return state
end
return Doze
