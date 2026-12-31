--!strict
-- Событие «Сияющее яйцо» в лагере: морж-почтальон у выхода с дороги, доска с остатком, вручение и небольшое окно. Правила в shared/Post, движения моржа в Postman, игрока в PostGuest.
-- Пока событие выключено, ничего не строится. Строится после входа, по вещи за кадр (Place).
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")
local Shared = ReplicatedStorage:WaitForChild("Shared")
local Net = require(ReplicatedStorage:WaitForChild("LihFolk"):WaitForChild("Net"))
local Eggs = require(Shared:WaitForChild("Eggs"))
local Rules = require(Shared:WaitForChild("Post"))
local Zones = require(Shared:WaitForChild("Zones"))
local Camp = require(script.Parent.CampView)
local Env = require(script.Parent.Env)
local Fx = require(script.Parent.Fx)
local Hud = require(script.Parent.Hud)
local L = require(script.Parent.L10n)
local LuckyEgg = require(script.Parent.LuckyEgg)
local Lumps = require(script.Parent.SnowMan)
local Make = require(script.Parent.Make)
local Man = require(script.Parent.PostGuest)
local PetIcon = require(script.Parent.PetIcon)
local Place = require(script.Parent.Place)
local Postman = require(script.Parent.Postman)
local Rig = require(script.Parent.Rig)
local Sound = require(script.Parent.Sound)
local Stance = require(script.Parent.Stance)
local State = require(script.Parent.State)
local Ui = require(script.Parent.Ui)
local Windows = require(script.Parent.Windows)

local View = {}
local V2, V3, CF, A = Vector2.new, Vector3.new, CFrame.new, CFrame.Angles
local sin, min, clamp, random = math.sin, math.min, math.clamp, math.random
local C = Ui.C
local ease = Stance.ease
local AT = Rules.AT
local HIGH, WIDE = 21, 1.75 -- высота моржа, во сколько раз помост больше вылепленного
local TOP = 1.1 * WIDE
local FLOOR = AT * CF(0, TOP, 0)
local RING = (AT * CF(0, 0, -21)).Position
local AWAY = CF(0, -500, 0)
local WHITE, SNOW = Color3.new(1, 1, 1), Color3.fromHex("EAF4FF")
local SEEN, HELLO, MEMORY = 62, 27, 40 -- с какого расстояния замечает, здоровается, забывает

local walrus: Postman.Postman? = nil
local floor: Rig.Rig? = nil
local mound: { { part: BasePart, at: CFrame } } = {}
local light: PointLight? = nil
local spark: ParticleEmitter? = nil
local board: { left: TextLabel }? = nil
local tag: BillboardGui? = nil
local tagText: TextLabel
local eggs: { [string]: { rig: Rig.Rig, k: number, mid: number, one: number, lucky: any } } = {} -- k: нынешний размер, mid: высота широкого места, one: размер, при котором оно как у сияющего
local awake, met, idle, joys = false, {} :: { [Player]: boolean }, 5, 0
local eye = { who = nil :: Player?, till = 0 }
local giving: number? = nil -- секунда сервера, с которой идёт вручение
local fetch = false -- за следующим яйцом
local film = nil :: Vector3? -- отсюда на него смотрит камера «Ивент начался» (PostNote)
local hail = false

local function left(): number?
	return Workspace:GetAttribute("PostLeft") :: number?
end
local function near(at: Vector3, full: number): number
	return 1 - clamp(((at - Env.camera().CFrame.Position).Magnitude - 40) / full, 0, 1)
end
local function hear(name: string, pitch: number?, loud: number?)
	local w = near(FLOOR.Position, 70)
	if w > 0.02 then
		Sound.play(name, pitch, (loud or 1) * w)
	end
end
local function say(event: string, loud: number?)
	Sound.voice("post_walrus", event, FLOOR * V3(0, 14, -5), loud, 110)
end
local function puff(at: Vector3, n: number, size: number, speed: number)
	Fx.burst(CF(at), n, { color = WHITE, color2 = SNOW, size = size, life = 0.8, speed = speed, smoke = true, spread = 80, gravity = 6 })
end
local function shine(at: Vector3, n: number)
	Fx.burst(CF(at), n, { color = Color3.fromHex("FF9BEF"), color2 = Color3.fromHex("9BF6FF"), size = 1.1, life = 0.9, speed = 9, spread = 180, drag = 2 })
end

---------------------------------------------------------------------------
-- Стройка
---------------------------------------------------------------------------
local function egg(id: string): any
	local e = eggs[id]
	if not e then
		local tall = Rig.tall(id)
		local lucky = Eggs.eggs[id].luck > 1 -- на своих ногах: сидит в ластах и шевелит носками
		local one = Rig.tall(Rules.EGG) / (if lucky then Rig.tall(Eggs.eggs[id].base) else tall) -- все одной высоты
		local rig = Rig.new(id, tall)
		rig.model.Parent = Rig.root
		e = { rig = rig, k = 1, mid = Postman.MID / one, one = one, lucky = if lucky then LuckyEgg.seat(rig) else nil }
		eggs[id] = e
	end
	return e
end
-- at: середина широкого места, k: во сколько раз яйцо больше вылепленного сияющего.
local function show(id: string, at: CFrame?, k: number, dt: number)
	for name, e in eggs do
		if name ~= id then
			e.rig:place(AWAY)
		end
	end
	local e = egg(id)
	if not at or k < 0.02 then
		e.rig:place(AWAY)
		return
	end
	local want = k * e.one
	if math.abs(want / e.k - 1) > 0.004 then
		Rig.resize(e.rig, want / e.k)
		e.k = want
	end
	if e.lucky then
		e.lucky:step(min(dt, 0.1), CFrame.identity)
		e.lucky:apply(e.rig)
	end
	e.rig:place(at * CF(0, -e.mid * want, 0))
end
local function solid(size: Vector3, at: CFrame, folder: Instance, round: boolean?)
	local p = Make.part(size, at, WHITE, folder)
	if round then
		p.Shape = Enum.PartType.Cylinder
		p.CFrame = at * A(0, 0, math.pi / 2)
	end
	p.Transparency, p.CanCollide, p.CastShadow = 1, true, false
end
local function sign(folder: Folder)
	local k = 1.3
	local at = AT * CF(17, 0, -1.5) * A(0, 0.3, 0)
	Rig.static("post_board", Rig.tall("post_board") * k, at, nil, folder)
	solid(V3(10.2, 11, 1.4), at * CF(0, 5.5, 0), folder)
	local plate = Make.part(V3(6.2 * k, 3.7 * k, 0.1), at * CF(0, 5.4 * k, -0.46 * k), WHITE, folder)
	plate.Transparency, plate.CastShadow = 1, false
	local g = Ui.new("SurfaceGui", { Face = Enum.NormalId.Front, PixelsPerStud = 50, LightInfluence = 0.15, SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud, MaxDistance = 240 }, plate)
	local b = Ui.box(g, UDim2.new(), UDim2.fromScale(1, 1))
	Ui.sticker(b, Rules.EGG, UDim2.fromScale(0.2, 0.5), UDim2.fromScale(0.36, 0.6))
	Ui.text(b, L.t("post_board"), UDim2.fromScale(0.38, 0.06), UDim2.fromScale(0.58, 0.24), 48)
	board = { left = Ui.text(b, "", UDim2.fromScale(0.38, 0.27), UDim2.fromScale(0.58, 0.46), 118, { color = C.yellow, plain = true }) }
	Ui.text(b, L.t("post_of", Rules.EGGS), UDim2.fromScale(0.38, 0.71), UDim2.fromScale(0.58, 0.22), 44)
end
local function build(folder: Folder, todo: { () -> () })
	local function add(f: () -> ())
		table.insert(todo, f)
	end
	add(function()
		local f = Rig.new("post_floor", Rig.tall("post_floor") * WIDE)
		f.model.Parent = folder
		f:place(AT)
		floor = f
		solid(V3(26, 26, 26), AT * CF(0, 13, 0.5), folder, true)
	end)
	add(function()
		sign(folder)
	end)
	add(function()
		local at = AT * CF(-13.5, 0, 6.5) * A(0, -0.9, 0)
		Rig.static("post_parcels", Rig.tall("post_parcels") * 1.25, at, nil, folder)
		solid(V3(11, 6, 6), at * CF(0, 3, 0), folder)
	end)
	add(function()
		-- Сугроб, под которым он спит: из него торчит фуражка.
		for _, r in { { 0, 4.2, 0.5, 15, 13, 15 }, { -4.6, 2.6, -1.5, 9, 8, 10 }, { 4.8, 2.4, -1.2, 9.5, 8, 10 }, { 0.5, 2.6, -6.4, 9, 7.5, 9 }, { 0.6, 9.2, -3.6, 7.5, 5.5, 7.5 } } do
			local at = FLOOR * CF(r[1], r[2], r[3])
			local p = Make.part(V3(r[4], r[5], r[6]), at, SNOW, folder, nil)
			local ball = Instance.new("SpecialMesh")
			ball.MeshType = Enum.MeshType.Sphere
			ball.Parent = p
			table.insert(mound, { part = p :: BasePart, at = at })
		end
	end)
	add(function()
		local p = Postman.new(HIGH)
		p.rig.model.Parent = folder
		Postman.play(p, "rise")
		Postman.step(p, 1 / 60, FLOOR)
		p.u = 0
		walrus = p
	end)
	add(function()
		egg(Rules.EGG)
		local a = Make.anchor(FLOOR * CF(0, 7, -10), folder)
		a.Name = "Glow"
		light = Ui.new("PointLight", { Color = Color3.fromHex("E2D2FF"), Range = 18, Brightness = 0.8, Shadows = false, Enabled = false }, a)
		spark = Make.emitter(a, { color = Color3.fromHex("FFB4F4"), color2 = Color3.fromHex("9BF6FF"), size = 0.55, life = 1.6, speed = 2.4, rate = 5, spread = 180, gravity = -1.2 })
		;(spark :: ParticleEmitter).Enabled = false
		tag = (Ui.new :: any)("BillboardGui", { Size = UDim2.fromScale(7, 2.6), LightInfluence = 0, MaxDistance = 140, Enabled = false }, a)
		tagText = Ui.text(tag :: any, "", UDim2.new(), UDim2.fromScale(1, 1), 24, { over = true, color = C.yellow })
		tagText.TextScaled = true
	end)
end

---------------------------------------------------------------------------
-- Гость
---------------------------------------------------------------------------
local function pose(one: Place.One, m: Place.Mark, t: number, _: number): (CFrame, Stance.Spec, any, string, number?)
	local p = walrus
	local face = FLOOR * V3(0, 15.5, -7.5)
	local held = Rules.SPOT * CF(Man.HOLD) * A(0, math.pi, 0)
	local out = Man.take(one.start, t, one.doll.k, face, if p and t > 1.6 and giving then p.egg else held)
	one.gap.k = one.doll.k
	if Place.once(one, "load", Man.LET + 0.17, t) then
		puff(out.at.Position + V3(0, 0.4, 0), 14, 1.7, 13)
		hear("land", 0.7, 0.9)
		if one.player == Env.player then
			Fx.shake(0.35)
		end
	elseif Place.once(one, "back", 3.8, t) or Place.once(one, "back2", 4.24, t) then
		hear("step", 0.9, 0.5)
		puff(out.at.Position + V3(0, 0.3, 0), 5, 1, 6)
	elseif Place.once(one, "toss", 5.8, t) or Place.once(one, "throw", Man.TOSS - 0.1, t) then
		hear("jump", 1.1, 0.4)
	elseif Place.once(one, "catch", Man.CATCH, t) then
		hear("land", 1.7, 0.4)
	elseif Place.once(one, "number", 4.6, t) then
		if m.a > 0 then
			hear("win", 1, 0.6)
		end
	elseif Place.once(one, "bag", Man.OUT - 0.06, t) then
		shine((out.at * CF(0.4, 3.3, 0.9)).Position, 14)
		hear("buy", 1, 0.8)
		if one.player == Env.player then
			Hud.toast(if m.a > 0 then L.t("post_mine", m.a) else L.t("post_late_mine"), nil, if m.a > 0 then C.violet else C.blue)
		end
	end
	return out.at, out.s, out.o, out.name, out.soft
end
-- В кадре всегда трое: морда моржа с фуражкой, яйцо и гость.
local POS = { { 0, V3(24, 8, -41) }, { 2.3, V3(24, 6.5, -39) }, { 3.3, V3(22, 5, -37) }, { 4.3, V3(23, 5, -40) }, { 5.2, V3(25, 4.6, -44) }, { 6.4, V3(16, 5, -43) }, { 7.6, V3(14, 5.6, -46) }, { 8.7, V3(14, 6, -47) } }
local SEE = { { 0, V3(0, 11.5, -6) }, { 2.3, V3(0, 9.4, -13) }, { 3.3, V3(0, 9, -14) }, { 4.3, V3(0, 10, -12) }, { 5.2, V3(0, 12.6, -8) }, { 6.4, V3(0, 6.6, -17) }, { 7.6, V3(0, 9, -14) }, { 8.7, V3(0, 9.6, -13) } }
-- Соседи не стоят между камерой и гостем: у него на экране их на время сцены нет.
local hid: { [BasePart]: boolean } = {}
local names: { [Humanoid]: Enum.HumanoidDisplayDistanceType } = {}
local hiding = false
local function alone(on: boolean)
	if on then
		for _, player in Env.players() do
			local char = player ~= Env.player and player.Character
			if char then
				for _, o in char:GetDescendants() do
					if o:IsA("BasePart") then
						hid[o] = true
						o.LocalTransparencyModifier = 1
					elseif o:IsA("Humanoid") and not names[o] then
						names[o] = o.DisplayDistanceType
						o.DisplayDistanceType = Enum.HumanoidDisplayDistanceType.None
					end
				end
			end
		end
	elseif hiding then
		for part in hid do
			part.LocalTransparencyModifier = 0
		end
		for hum, was in names do
			hum.DisplayDistanceType = was
		end
		table.clear(hid)
		table.clear(names)
	end
	hiding = on
end
local function view(_: Place.One, _: Place.Mark, t: number): (CFrame?, number)
	return CFrame.lookAt(AT * (Stance.at(POS, t) :: Vector3), AT * (Stance.at(SEE, t) :: Vector3)), 50
end

---------------------------------------------------------------------------
-- Морж
---------------------------------------------------------------------------
local function guest(): Place.One?
	for _, one in Place.all do
		if one.mark and one.mark.place == "post" then
			return one
		end
	end
	return nil
end
-- На кого смотрит: чаще на ближнего, иногда на того, кто бежит мимо.
local function gaze(p: Postman.Postman, now: number)
	if film then
		p.look = film
		if hail and Postman.free(p) then
			hail = false
			Postman.play(p, "greet")
			idle = 5
		end
		return math.huge
	end
	local best, far = nil :: Player?, SEEN
	local others: { Player } = {}
	local places: { [Player]: Vector3 } = {}
	for _, player in Env.players() do
		local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart") :: BasePart?
		if root then
			local d = (root.Position - FLOOR.Position).Magnitude
			places[player] = root.Position
			if d > MEMORY then
				met[player] = nil
			end
			if d < SEEN then
				table.insert(others, player)
				if d < far then
					best, far = player, d
				end
			end
		end
	end
	if now > eye.till or eye.who and not places[eye.who] then
		eye.till = now + 2.2 + random() * 2.6
		eye.who = if #others > 1 and random() < 0.35 then others[random(#others)] elseif random() < 0.15 then nil else best
	end
	if best and far < HELLO and not met[best] and Postman.free(p) and awake then
		met[best] = true
		eye.who, eye.till = best, now + 4
		if joys == 0 then
			Postman.play(p, "greet")
			idle = 5
		end
	end
	local at = eye.who and places[eye.who]
	p.look = if at then at + V3(0, 1.4, 0) else FLOOR * V3(18 * sin(now * 0.21), 8, -40)
	return best and far or math.huge
end
local SAID: { [string]: () -> () } = {
	slap = function() hear("step", 0.75, 0.45) end,
	breath = function() say("puff", 0.5) end,
	blow = function()
		hear("bo_breath", 1.25, 0.5)
		local p = walrus :: Postman.Postman
		Fx.burst(p.egg * CF(0, 2.6, 1.8) * A(-math.pi / 2, 0, 0), 9, { color = WHITE, color2 = SNOW, size = 0.8, life = 0.7, speed = 5, smoke = true, spread = 24 })
	end,
	rub = function() hear("snow_shake", 1.7, 0.22) end,
	shine = function()
		hear("glass", 1.5, 0.25)
		shine((walrus :: Postman.Postman).egg.Position, 8)
	end,
	hum = function() say("soft", 0.7) end,
	hello = function() say("call", 0.9) end,
	joy = function() say("big", 1) end,
	push = function() hear("creak", 1.2, 0.3) end,
	thump = function()
		hear("bo_fall", 1.25, 0.5)
		puff((AT * CF(0, 1, -9)).Position, 10, 1.6, 12)
	end,
	bye = function() say("soft", 0.6) end,
	low = function() hear("creak", 0.9, 0.35) end,
	salute = function() hear("click", 0.8, 0.5) end,
	smile = function() say("call", 0.7) end,
	flap = function() hear("click", 0.7, 0.35) end,
	rummage = function() hear("snow_shake", 1.2, 0.3) end,
	flapdown = function() hear("click", 0.6, 0.35) end,
	stir = function() say("puff", 0.7) end,
	rise = function()
		for i, m in mound do
			puff(m.at.Position, 12, 3, 20)
			Lumps.chunks(m.at.Position, if i == 1 then 10 else 4, 24, 1.5, TOP)
			m.part:Destroy()
		end
		table.clear(mound)
		hear("snow_out", 0.8, 1)
		hear("bo_fall", 1.1, 0.4)
	end,
	shed = function()
		puff(FLOOR * V3(0, 16, -5), 12, 1.6, 18)
		hear("snow_shake", 0.9, 0.5)
	end,
}
local shown = -1
local function step(dt: number, now: number)
	local p, base = walrus, floor
	if not p or not base or not spark then
		return
	end
	local count = left()
	if board and count and count ~= shown then
		shown = count
		board.left.Text = tostring(count)
	end
	local who = guest()
	local m = who and who.mark
	if m and giving ~= m.at then -- начали отдавать, у всех с одной секунды
		giving, awake = m.at, true
		Postman.play(p, "give")
		p.u = clamp(now - m.at, 0, Postman.GIVE.done)
		p.holds = true
		if mound[1] then
			SAID.rise()
		end
	end
	if m then
		p.give = FLOOR:PointToObjectSpace(Rules.SPOT * Man.near(now - m.at)) / p.k
	end
	Camp.dim("post", m ~= nil)
	if film or m and who and who.player == Env.player then
		alone(true)
	elseif hiding then
		alone(false)
	end
	if giving and not m then
		giving, fetch = nil, true
	end
	if not awake then
		-- Ждёт под снегом, пока его не увидят.
		local away = (Env.camera().CFrame.Position - FLOOR.Position).Magnitude
		if film or Hud.free() and away < (if View.due() then 50 else 105) or Env.test and not View.due() then
			awake = true
		else
			show(Rules.EGG, p.egg, Postman.EGG * p.k, dt)
			return
		end
	end
	local far = gaze(p, now)
	if m then
		p.look = Rules.SPOT * V3(0, 4.4, 0)
	elseif fetch and Postman.free(p) then
		fetch = false
		Postman.play(p, "fetch")
	elseif joys > 0 and Postman.free(p) and far < 90 then
		joys = 0
		Postman.play(p, "joy")
		idle = 6
	elseif p.act == nil then
		idle -= dt
		if idle < 0 then
			idle = 4 + random() * 5
			local dice = random()
			if dice < 0.5 then
				p.side = -p.side
			end
			Postman.play(p, if dice < 0.5 then "shift" elseif dice < 0.8 then "blow" else "hug")
		end
	end
	local data = State.data and State.data.post
	p.cheer += ((if data and data.full and data.got == 0 then 1 else 0) - p.cheer) * min(1, dt * 3)
	Postman.step(p, dt, FLOOR)
	if #mound > 0 and p.act == "rise" and p.u < 1.02 then -- сугроб ворочается
		local w = ease(p.u / 0.4) * 0.5
		for i, r in mound do
			r.part.CFrame = r.at * CF(sin(p.u * 19 + i) * 0.35 * w, math.abs(sin(p.u * 9 + i)) * 0.5 * w, 0)
		end
	end
	base:place(AT + V3(0, p.sink, 0))
	for _, name in p.said do
		local run = SAID[name]
		if run then
			run()
		end
	end
end
-- Яйцо ставится после тел: у гостя оно едет за его ногами.
local function after(dt: number, now: number)
	local p, lamp, dots = walrus, light, spark
	if not p or not lamp or not dots then
		return
	end
	local who = guest()
	local m = who and who.mark
	local id = if m and m.a > 0 or not m and left() ~= 0 then Rules.EGG elseif m then Eggs.lucky(clamp(m.b, 1, #Zones.list)) else Rules.late(if State.data then State.data.best else 0)
	local at: CFrame?, k = p.egg, Postman.EGG * p.k * p.grown
	local t = if m then now - m.at else 0
	if who and m and t >= Postman.GIVE.low then
		local small = 1 + (Man.SMALL - 1) * ease((t - Postman.GIVE.low) / (Man.LET - Postman.GIVE.low))
		k *= small
		if t >= Man.LET then
			local own: CFrame, w = Man.egg(who.shown, t, who.gap.k or 1)
			at, k = own, Postman.EGG * p.k * Man.SMALL * w
			p.holds = false
			if t > Man.OUT then
				at = nil
			end
		end
	elseif not m and not p.holds then
		if p.act == "fetch" then
			if p.u > 2.6 then
				p.holds = true
			end
		else
			at = nil
		end
	end
	show(id, at, k, dt)
	local glow = at or CF(0, -500, 0)
	local a = dots.Parent :: BasePart
	a.CFrame = CF(glow.Position)
	lamp.Enabled, dots.Enabled = at ~= nil and awake, at ~= nil and awake and id == Rules.EGG
	local on = m ~= nil and m.a > 0 and t > 4.55 and t < 6.6 and who ~= nil
	if tag then
		tag.Enabled = on
		if on and m then
			tagText.Text = L.t("post_no", m.a)
			local w = ease((t - 4.55) / 0.3)
			tag.Size = UDim2.fromScale(7 * w, 2.6 * w)
			tag.StudsOffsetWorldSpace = ((who :: Place.One).shown * CF(0, 8.4, -1)).Position - glow.Position
			if not at then
				a.CFrame = (who :: Place.One).shown * CF(0, 8.4, -1)
				tag.StudsOffsetWorldSpace = Vector3.zero
			end
		end
	end
end

---------------------------------------------------------------------------
-- Окно
---------------------------------------------------------------------------
local asking = false
local function take()
	if asking then
		return
	end
	asking = true
	local r = Net.Request("Post.Take")
	asking = false
	if r.ok then
		Windows.close()
	else
		local key = "post_" .. r.code
		Hud.toast(L.t(if L.t(key) ~= key then key else "post_Later"), nil, C.red)
	end
end
local PETS = Eggs.eggs[Rules.EGG]
local function window(b: Frame, data: any)
	local post = data.post
	if not post then
		return
	end
	local W = b.Size.X.Offset
	local gap, many = 12, Rules.FRIENDS
	local wide, high = (W - gap * (many - 1)) / many, 176
	for i = 1, many do
		local one = post.list[i]
		local n = if one then one.n else 0
		local color = if n >= Rules.RIDES then C.green elseif one then C.blue else C.slate
		local f = Ui.panel(b, UDim2.fromOffset((i - 1) * (wide + gap), 0), UDim2.fromOffset(wide, high), color, nil, "card")
		f.Name = "Friend" .. i
		local round = Ui.panel(f, UDim2.new(0.5, 0, 0, 12), UDim2.fromOffset(96, 96), if one then Ui.WHITE else C.ink, V2(0.5, 0), "chip")
		if one then
			local pic = Ui.new("ImageLabel", { BackgroundColor3 = C.slate, BorderSizePixel = 0, Image = `rbxthumb://type=AvatarHeadShot&id={one.id}&w=150&h=150`, AnchorPoint = V2(0.5, 0.5), Position = UDim2.new(0.5, 0, 0.5, -2), Size = UDim2.fromOffset(82, 82) }, round)
			Ui.new("UICorner", { CornerRadius = UDim.new(0, 14) }, pic)
		else
			Ui.text(round, "+", UDim2.new(), UDim2.new(1, 0, 1, -8), 58)
		end
		for k = 1, Rules.RIDES do
			local on = k <= n
			local dot = Ui.panel(f, UDim2.new(0.5, (k - 2) * 37, 1, -36), UDim2.fromOffset(33, 36), if on then C.yellow else C.ink, V2(0.5, 0.5), "chip")
			if on then
				Ui.pic(dot, "check", UDim2.new(0.5, 0, 0.5, -2), UDim2.fromOffset(21, 21), Ui.INK, V2(0.5, 0.5))
			end
		end
	end
	local count = left() or Rules.EGGS
	local none = count <= 0
	local what = if post.got == 1 then L.t("post_mine", post.no)
		elseif post.got == 2 then L.t("post_late_mine")
		elseif post.full then L.t(if post.no < 0 then "post_full_late" else "post_full")
		elseif #post.list < many then L.t("post_how", many)
		else L.t("post_ride_all")
	local line = Ui.text(b, what, UDim2.fromOffset(0, high + 8), UDim2.new(1, 0, 0, 40), Ui.fitpx(what, W - 10, 28, true))
	line.Name = "What"
	-- Что внутри: до получения, со всеми шансами.
	local y = high + 58
	local side = 268
	local inside = Ui.panel(b, UDim2.fromOffset(0, y), UDim2.new(1, -side - 14, 1, -y), C.violet, nil, "card")
	inside.Name = "Inside"
	local list = PETS.tiers
	local all = 0
	for _, row in list do
		all += row.weight
	end
	for i, row in list do
		local x = (i - 0.5) / #list
		PetIcon.pet(inside, row.items[1].id, PETS.coat or "normal", UDim2.new(x, 0, 0.5, -16), UDim2.fromOffset(112, 112))
		Ui.text(inside, L.dec(row.weight / all * 100, 1) .. "%", UDim2.new(x - 0.5 / #list, 0, 1, -40), UDim2.new(1 / #list, 0, 0, 30), 25)
	end
	local col = Ui.box(b, UDim2.new(1, -side, 0, y), UDim2.new(0, side, 1, -y))
	local stock = if none then L.t("post_none") else L.t("post_left", count, Rules.EGGS)
	Ui.text(col, stock, UDim2.new(), UDim2.new(1, 0, 0, 28), Ui.fitpx(stock, side, 23, true), { color = C.yellow })
	local after_ = L.t(if none then "post_none_now" else "post_then")
	Ui.text(col, after_, UDim2.fromOffset(0, 27), UDim2.new(1, 0, 0, 24), Ui.fitpx(after_, side, 18, true))
	local text, color, act = L.t("post_call"), C.green, function()
		Windows.close()
		if Hud.friend_ then
			(Hud.friend_ :: any)()
		end
	end
	if post.got > 0 then
		text, color, act = L.t("nests"), C.blue, function()
			Windows.open("nests")
		end
	elseif post.full then
		text, color, act = L.t("post_take"), C.yellow, take
	end
	Ui.button(col, text, UDim2.new(0.5, 0, 1, -4), UDim2.fromOffset(side, 72), color, act, { anchor = V2(0.5, 1), px = Ui.fitpx(text, side - 36, 30, true) }).frame.Name = "Act"
end
View.window, View.left, View.live = window, left, false
function View.due(): boolean -- ставит PostNote: окно «Ивент начался» этому игроку ещё покажут
	return false
end

-- Отметка пришла в заезде: показать, когда вернётся в лагерь. Морж порадуется, когда увидит.
local notes: { any } = {}
local telling = false
local function tell()
	if telling then
		return
	end
	telling = true
	while notes[1] do
		while not Hud.free() do
			task.wait(0.4)
		end
		local info = table.remove(notes, 1)
		local text, color = "", C.blue
		if info.why then
			text = L.t("post_why_" .. info.why, info.name)
		else
			joys += 1
			color = C.violet
			text = if info.full then L.t("post_done") elseif info.n >= Rules.RIDES then L.t("post_friend", info.name) else L.t("post_ride", info.name, info.n, Rules.RIDES)
		end
		Hud.toast(text, nil, color, true)
		task.wait(3.1)
	end
	telling = false
end

-- Дорога к моржу: у правого ряда он за спиной. Зажигает кнопка «К моржу» (PostNote). Гаснет, когда дошёл, открыл окно или поехал.
local lead: { on: boolean, done: boolean, t: number } = { on = false, done = false, t = 0 }
local function road(from: Vector3): (Vector3?, string?)
	if lead.done or not lead.on then
		return nil, nil
	end
	if ((from - RING) * V3(1, 0, 1)).Magnitude < 24 or Hud.window == "post" or os.clock() - lead.t > 90 then
		lead.done = true
		return nil, nil
	end
	return RING + V3(0, 9, 0), "hint_post"
end

-- «К моржу»: стрелки ведут к нему.
function View.go()
	lead.on, lead.done, lead.t = true, false, os.clock()
end
-- Камера показывает моржа крупно: он глядит в неё и здоровается, чужих рядом не видно. true: он ещё спит и сейчас вылезет.
function View.film(at: Vector3?): boolean
	film, hail = at, at ~= nil
	return at ~= nil and not awake
end

function View.init()
	if not Rules.ON and Workspace:GetAttribute("Post") ~= true then -- второе для проверок
		return
	end
	View.live = true
	Windows.add("post", Rules.EGG, C.violet, C.blue, window, V2(792, 524))
	Camp.ring("post", RING, "B06CFF")
	Camp.lead = road
	Env.player:GetAttributeChangedSignal("Running"):Connect(function()
		lead.done = lead.done or lead.on
	end)
	Place.add("post", { at = AT.Position, far = 230, idle = FLOOR * V3(0, 10, -6), build = build, pose = pose, view = view, jump = function()
		return "stay"
	end, roam = function()
		return false
	end, step = step, after = after, quit = function()
		alone(false)
		Camp.dim("post", false)
	end, swift = 0.9, keen = true })
	Net.On("Post.Mark", function(info: any)
		table.insert(notes, info)
		task.spawn(tell)
	end)
end
-- Для проверок и съёмки.
View.see = function(): (Postman.Postman?, { [string]: any })
	return walrus, eggs
end
return View
