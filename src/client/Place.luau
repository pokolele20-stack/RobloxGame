--!strict
-- Места лагеря на экране: кто чем занят, тело игрока, кнопка у вещи, камера сцены, выход. Одно на все места (Doze и другие), само место даёт позу, вид и вещи.
-- Занятие пишет сервер строкой "Place" у игрока (Shared/Places). Свой персонаж на это время закреплён и стоит там, где его поза, чужих двигает только поза.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")
local Workspace = game:GetService("Workspace")
local Marks = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Places"))
local Net = require(ReplicatedStorage:WaitForChild("LihFolk"):WaitForChild("Net"))
local Ask = require(script.Parent.YardAsk)
local Double = require(script.Parent.Double)
local Env = require(script.Parent.Env)
local Fx = require(script.Parent.Fx)
local Hud = require(script.Parent.Hud)
local Lake = require(script.Parent.Lake)
local Make = require(script.Parent.Make)
local Rig = require(script.Parent.Rig)
local Snow = require(script.Parent.Snow)
local Stance = require(script.Parent.Stance)
local State = require(script.Parent.State)
local Ui = require(script.Parent.Ui)
local Walk = require(script.Parent.Walk)

local Place = {}
local V3, CF, A = Vector3.new, CFrame.new, CFrame.Angles
local clamp, exp = math.clamp, math.exp
local ease = Stance.ease
local SEE = 220 -- дальше игроки без наших поз
export type Mark = Marks.Mark
export type One = {
	player: Player, char: Model, root: BasePart, hum: Humanoid, doll: Stance.Doll, joints: { any }, text: string?, mark: Mark?, was: Mark?, since: number, start: CFrame, shown: CFrame, w: number,
	hits: { [string]: boolean }, gap: { [string]: any }, face: BasePart?,
	left: Vector3?, -- дело кончилось: где корень тела был в прошлом кадре, пока он не доехал по сети. nil: доехал
}
export type Offer = { key: string, at: CFrame, high: number, long: number, icon: string, say: string, use: string, a: number, press: (() -> ())? } -- press: дело не в месте, а в окне или запросе
export type Def = {
	at: Vector3, far: number, -- дальше far место не считается
	build: (Folder, { () -> () }) -> (), -- кладёт в список постройку по вещи за кадр
	pose: (One, Mark, number, number) -> (CFrame, Stance.Spec, any, string, number?), -- земля под телом, поза, держится ли за что, имя позы и за сколько она перетекает
	view: ((One, Mark, number) -> (CFrame?, number))?, -- своя камера, nil: камера игры
	leave: ((One, Mark) -> CFrame?)?, -- куда поставить, когда дело кончилось. nil: где был
	jump: ((One, Mark, number) -> string?)?, -- прыжок: "out" уходит, "stay" ничего, иначе это дело для сервера
	roam: ((Mark, number) -> boolean)?, -- уходит ли от стика
	offer: ((Vector3) -> Offer?)?,
	idle: Vector3?, -- где шевелится, когда никого нет: от этого места считается, как часто его двигать
	again: ((One, Mark, number) -> Offer?)?, -- кнопка для того, кто уже в деле
	step: ((number, number) -> ())?, -- каждый шаг, пока место близко: до тел
	after: ((number, number) -> ())?, -- и после тел
	quit: (() -> ())?,
	keen: boolean?, -- крупная фигура на виду: живёт вдвое чаще прочих мест, пока на неё смотрят
	swift: number?, -- за сколько секунд камера игры становится камерой сцены, обычно 1,2
}
local defs: { [string]: Def } = {}
local all: { [Player]: One } = {}
Place.all, Place.defs = all, defs
local folder = Instance.new("Folder")
folder.Name = "Places"
local cam: { from: CFrame, fov: number, zoom: number, t: number, out: number? }? = nil
local jumped, asked, moved = false, 0, 0

-- Съёмка и проверки подставляют своё.
function Place.now(): number
	return Workspace:GetServerTimeNow()
end
Place.input = function(): Vector3
	return Lake.input()
end
Place.hear = Lake.hear
function Place.add(name: string, def: Def)
	defs[name] = def
end
-- Звук и снег по секунде дела: один раз.
function Place.once(one: One, name: string, at: number, t: number): boolean
	if t >= at and not one.hits[name] then
		one.hits[name] = true
		return t < at + 0.4
	end
	return false
end

local function meet(player: Player, char: Model): One?
	local d = Double.of(char)
	local hum = char:FindFirstChildOfClass("Humanoid")
	if not d or not hum or not (d.joints.Root or d.joints.RootJoint) then
		return nil
	end
	local joints = {}
	for _, j in d.joints :: any do
		table.insert(joints, j.motor)
	end
	local root = d.root
	local _, yaw = root.CFrame:ToEulerAnglesYXZ()
	local at = CF(root.Position - V3(0, d.stand, 0)) * A(0, yaw, 0)
	local one: One = { player = player, char = char, root = root, hum = hum, doll = Stance.doll(d), joints = joints, text = nil, mark = nil, was = nil, since = 0, start = at, shown = at, w = 0, hits = {}, gap = {}, face = char:FindFirstChild("Head") :: BasePart? }
	all[player] = one
	return one
end
local function part(one: One)
	all[one.player] = nil
	Walk.off[one.player] = nil
end
local function view(on: boolean, one: One?)
	local c = Env.camera()
	if on and one and (not cam or cam.out) then
		if not cam then
			c.CameraType = Enum.CameraType.Scriptable
		end
		cam = { from = c.CFrame, fov = c.FieldOfView, zoom = clamp((c.CFrame.Position - one.root.Position - V3(0, 1.5, 0)).Magnitude, 8, 24), t = 0, out = nil }
		Hud.show(false)
	elseif not on and cam and not cam.out then
		cam.from, cam.fov, cam.out = c.CFrame, c.FieldOfView, 0
		Hud.show(true)
	end
end
local function place(one: One, at: CFrame) -- at: земля под ногами. Камера игры догоняет плавно
	local root = one.root
	local to = CF(at.Position + V3(0, one.doll.d.stand, 0)) * at.Rotation
	local gap = root.Position - to.Position
	root.CFrame = to
	if not cam and gap.Magnitude > 0.8 then
		one.hum.CameraOffset = to:VectorToObjectSpace(gap) + one.hum.CameraOffset
	end
end
local function flat(at: CFrame): CFrame
	local look = at.LookVector * V3(1, 0, 1)
	return if look.Magnitude > 0.05 then CFrame.lookAt(at.Position, at.Position + look) else CF(at.Position)
end

-- Сменилось дело.
local function change(one: One, m: Mark?)
	local was = one.mark
	one.was, one.mark = was or one.was, m
	one.start, one.since = one.shown, 0
	one.left = if m or one.player == Env.player then nil else one.root.Position
	table.clear(one.hits)
	if not (was and m and was.place == m.place) then
		table.clear(one.gap)
	end
	if one.player ~= Env.player then
		return
	end
	if m and not was then
		one.root.Anchored = true
		one.root.AssemblyLinearVelocity = Vector3.zero
		moved = Place.now()
	elseif was and not m then
		local def = defs[was.place]
		local out = def.leave and def.leave(one, was)
		local at = flat(out or one.shown)
		place(one, at)
		one.shown = at
		one.root.Anchored = false
		one.root.AssemblyLinearVelocity = Vector3.zero
		view(false)
		asked = Place.now() + 1
	end
end
local function read(one: One)
	local text = one.player:GetAttribute("Place") :: string?
	if text ~= one.text then
		one.text = text
		local m = Marks.read(text)
		change(one, if m and defs[m.place] then m else nil)
	end
end
-- Ушёл сам: на своём экране сразу, сервер узнаёт следом.
local function go(one: One)
	Net.Send("Place.Leave")
	one.text = one.player:GetAttribute("Place") :: string?
	change(one, nil)
end
-- Началось другое дело (заезд, тренировка, дуэль). left: сервер ещё не стёр эту запись, второй раз по ней не садимся.
local left: string? = nil
function Place.quit()
	local one = all[Env.player]
	if one then
		if one.mark then
			local def = defs[one.mark.place]
			if def and def.quit then
				def.quit()
			end
			left = one.text
			Net.Send("Place.Leave")
			one.root.Anchored = false
		end
		one.hum.CameraOffset = Vector3.zero
		part(one)
	end
	if cam then
		if not cam.out then
			Hud.show(true)
		end
		cam = nil
		Env.camera().CameraType, Env.camera().FieldOfView = Enum.CameraType.Custom, 70
	end
end

---------------------------------------------------------------------------
-- Тела. После походки и анимаций Roblox, до бросков снега.
---------------------------------------------------------------------------
local function pose(one: One, dt: number)
	local m = one.mark
	local doll = one.doll
	one.since += dt
	-- Корень друга ещё не доехал по сети: у всех, кроме него самого, он стоит там, где дело началось, и едет оттуда в два-три кадра. Тело ждёт его там, где кончило.
	local left = one.left
	if left then
		local step = (one.root.Position - left).Magnitude
		local moved = one.gap.moved or step > 2
		one.gap.moved = moved
		local wait = one.since < 2 and ((one.root.Position - one.shown.Position) * V3(1, 0, 1)).Magnitude > 7 and (not moved or step > 2)
		one.left = if wait then one.root.Position else nil
	end
	local late = one.left ~= nil
	one.w = clamp(one.w + (if m or late then dt * 4.5 else -dt * 3.6), 0, 1)
	local at: CFrame, spec: Stance.Spec, o: any, name: string, soft: number? = CF(), Stance.REST, nil, "", nil
	if m then
		at, spec, o, name, soft = defs[m.place].pose(one, m, Place.now() - m.at, dt)
		one.shown = at
		if one.player == Env.player and one.root.Anchored then
			place(one, at)
		end
	else -- дело кончилось: последняя поза перетекает в походку
		local root = one.root
		local _, yaw = root.CFrame:ToEulerAnglesYXZ()
		at = if late then one.shown else CF(root.Position - V3(0, doll.d.stand, 0)) * A(0, yaw, 0)
		one.shown = at
		spec, o, name = doll.spec or Stance.REST, {}, "out"
	end
	o.from = one.root.CFrame + (if one.root.Anchored then Vector3.zero else one.root.AssemblyLinearVelocity * dt)
	local w = ease(one.w)
	local before: { CFrame } = {}
	if w < 1 then
		for i, motor in one.joints do
			before[i] = motor.Transform
		end
	end
	Stance.put(doll, at, Stance.turnTo(doll, name, spec, dt, soft), dt, o)
	if w < 1 then
		for i, motor in one.joints do
			motor.Transform = before[i]:Lerp(motor.Transform, w)
		end
	end
end
local close: { [string]: boolean } = {}
-- Пустое место живёт реже: рядом каждый кадр, издалека двадцать раз в секунду, за спиной совсем редко. Занятое и ещё не успокоившееся считается всегда.
local HOT = 16
local beats: { [string]: { hot: number, wait: number, owed: number, run: boolean } } = {}
local function due(name: string, def: Def, eye: CFrame, dt: number): boolean
	local r = beats[name]
	if not r then
		r = { hot = 1, wait = 0, owed = 0, run = true }
		beats[name] = r
	end
	r.hot -= dt
	r.wait -= 1
	r.owed += dt
	local way = (def.idle or def.at) - eye.Position
	local far = way.Magnitude
	r.run = r.wait <= 0 or far < 24 and way:Dot(eye.LookVector) > 0
	if r.run then
		local behind = far > 25 and way:Dot(eye.LookVector) < -0.2 * far
		r.wait = if r.hot > 0 then (if behind and far > 60 then 3 else 1) elseif behind then 9 elseif far < 24 then 1 elseif far < 60 then 2 elseif far < 100 then 3 else 6
		if def.keen and not behind then
			r.wait = (r.wait + 1) // 2
		end
	end
	return r.run
end
function Place.pose(dt: number)
	local eye = Env.camera().CFrame
	local now = Place.now()
	for _, one in all do
		local r = one.mark and beats[one.mark.place]
		if r then
			r.hot = HOT
			if one.player == Env.player then
				r.wait = 0
			end
		end
	end
	for name, def in defs do
		if close[name] and due(name, def, eye, dt) and def.step then
			Env.safe(def.step, beats[name].owed, now)
		end
	end
	for player, one in all do
		if one.char.Parent and (one.mark or one.w > 0) then
			local way = one.shown.Position - eye.Position
			-- Уехал далеко от начала: без позы его тело повисло бы там, где он садился.
			if player == Env.player or (one.root.Position - one.shown.Position).Magnitude > 8 or way.Magnitude < SEE and (way.Magnitude < 20 or way:Dot(eye.LookVector) > 0) then
				Env.safe(pose, one, dt)
			end
		end
	end
	for name, def in defs do
		local r = beats[name]
		if close[name] and r and r.run then
			if def.after then
				Env.safe(def.after, r.owed, now)
			end
			r.owed = 0
		end
	end
end

---------------------------------------------------------------------------
-- Кнопка у вещи
---------------------------------------------------------------------------
local offer: Offer? = nil
local seen, showing = 0, false
local prompt: ProximityPrompt? = nil
local handle: Part? = nil
local function press()
	local o = offer
	if o then
		asked = Place.now() + 0.8
		if o.press then
			o.press()
			return
		end
		Net.Send("Place.Use", string.match(o.key, "^%w+") :: string, o.use, o.a)
	end
end
Place.press = press
local function invite(dt: number)
	local char = Env.player.Character
	local root = char and char:FindFirstChild("HumanoidRootPart") :: BasePart?
	local one = all[Env.player]
	local best: Offer? = nil
	if root and not (one and one.mark) and not cam and Hud.free() and Place.now() > asked and Env.player:GetAttribute("Running") ~= true and not Lake.all[Env.player] then
		for name, def in defs do
			if close[name] and def.offer then
				best = best or def.offer(root.Position)
			end
		end
	end
	local m = one and one.mark
	if one and m and Place.now() > asked then
		local again = defs[m.place].again
		best = again and again(one, m, Place.now() - m.at)
	end
	seen = if best and offer and best.key == offer.key then seen + dt else 0
	offer = best
	if best and not prompt then
		handle = Make.anchor(best.at, folder)
		local p = Ui.new("ProximityPrompt", { ActionText = "", ObjectText = "", MaxActivationDistance = 40, RequiresLineOfSight = false, Enabled = false, Style = Enum.ProximityPromptStyle.Custom, KeyboardKeyCode = Enum.KeyCode.E, GamepadKeyCode = Enum.KeyCode.ButtonX }, handle) :: ProximityPrompt
		p.Triggered:Connect(press)
		prompt = p
	end
	local on = best ~= nil and seen > 0.2
	if prompt then
		prompt.Enabled = on
	end
	if on and best and root then
		table.insert(Rig.moveParts, handle :: Part)
		table.insert(Rig.moveFrames, best.at + V3(0, 2.5, 0))
		showing = true
		Ask.show(best.icon, best.at, best.high, best.long, root.Position, dt, press, best.say)
	elseif showing then
		showing = false
		Ask.hide()
	end
end

---------------------------------------------------------------------------
-- Камера сцены
---------------------------------------------------------------------------
local function lens(dt: number)
	local c, one = Env.camera(), all[Env.player]
	local m = one and one.mark
	if one and m then
		local def = defs[m.place]
		local at: CFrame?, fov = nil, 70
		if def.view then
			at, fov = def.view(one, m, Place.now() - m.at)
		end
		if at and (not cam or cam.out) then
			view(true, one)
		elseif not at and cam and not cam.out then
			view(false)
		end
		local v = cam
		if at and v then
			v.t += dt
			local w = ease(v.t / (def.swift or 1.2))
			c.CFrame, c.FieldOfView = v.from:Lerp(at, w) * Fx.shakeOffset(dt), v.fov + (fov - v.fov) * w
			return
		end
	end
	local v = cam
	if v then
		if not v.out then
			view(false)
		end
		local out = (v.out or 0) + dt
		v.out = out
		local w = ease(out / 0.5)
		local char = Env.player.Character
		local root = char and char:FindFirstChild("HumanoidRootPart") :: BasePart?
		if root then
			local focus = root.Position + V3(0, 1.5, 0)
			local look = v.from.LookVector
			look = (V3(look.X, clamp(look.Y, -0.6, -0.12), look.Z)).Unit
			c.CFrame, c.FieldOfView = v.from:Lerp(CFrame.lookAt(focus - look * v.zoom, focus), w), v.fov + (70 - v.fov) * w
		end
		if w >= 1 or not root then
			cam = nil
			c.CameraType, c.FieldOfView = Enum.CameraType.Custom, 70
		end
	end
	if one and one.hum.CameraOffset.Magnitude > 0.001 then
		one.hum.CameraOffset *= exp(-dt * 5.5)
	end
end

---------------------------------------------------------------------------
-- Каждый кадр
---------------------------------------------------------------------------
local todo: { () -> () } = {}
local begun = false
Place.ready = false
local function begin()
	if not begun then
		begun = true
		folder.Parent = Rig.root
		for _, def in defs do
			def.build(folder, todo)
		end
	end
end
function Place.raise(rest: () -> ()) -- как Lake.raise
	begin()
	while todo[1] do
		(table.remove(todo, 1) :: () -> ())()
		rest()
	end
	Place.ready = true
end
local function drive()
	local jump = jumped
	jumped = false
	local one = all[Env.player]
	local m = one and one.mark
	if not one or not m then
		return
	end
	local def, t = defs[m.place], Place.now() - m.at
	local what = if jump then (if def.jump then def.jump(one, m, t) else "out") elseif Place.input().Magnitude > 0.6 and Place.now() - moved > 0.9 and (if def.roam then def.roam(m, t) else true) then "out" else nil
	if what == "out" then
		go(one)
	elseif what and what ~= "stay" then
		Net.Send("Place.Use", m.place, what, 0)
	end
end
function Place.update(dt: number)
	local camp = Hud.home() or cam ~= nil or Env.stage or Env.test
	if not Place.ready then
		if camp and State.data and State.data.intro then
			begin()
			if todo[1] then
				(table.remove(todo, 1) :: () -> ())()
			else
				Place.ready = true
			end
		end
		return
	end
	if not camp then
		if next(all) then
			Place.quit()
			for _, one in all do
				part(one)
			end
		end
		table.clear(close)
		return
	end
	local eye = Env.camera().CFrame.Position
	for name, def in defs do
		close[name] = (eye - def.at).Magnitude < def.far
	end
	for _, player in Env.players() do
		local char = player.Character
		local one = all[player]
		if one and (one.char ~= char or not one.root.Parent) then
			if player == Env.player then
				Place.quit()
			end
			part(one)
			one = nil :: any
		end
		local text = player:GetAttribute("Place") :: string?
		if player == Env.player and text ~= left then
			left = nil
		end
		if not char or not one and (not text or player == Env.player and text == left) then
			continue
		end
		local it = one or meet(player, char)
		if it then
			read(it)
			Walk.off[player] = if it.mark and it.w >= 1 then true else nil
			if not it.mark and it.w <= 0 then
				part(it)
			end
		end
	end
	for player, one in all do
		if not player.Parent then
			part(one)
		end
	end
	drive()
	invite(dt)
	lens(dt)
end
function Place.jump()
	jumped = true
end
function Place.init()
	local under = Snow.under
	Snow.under = function(dt: number)
		if under then
			Env.safe(under, dt)
		end
		Place.pose(dt)
	end
	if not Env.test then
		UserInputService.JumpRequest:Connect(Place.jump)
	end
end
return Place
