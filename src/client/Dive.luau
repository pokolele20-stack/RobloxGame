--!strict
-- Друг спасает каюра: встаёт в санях, прыгает на хранителя, дерётся, и тот зашвыривает его далеко назад. Каюр едет дальше один.
-- Здесь время, прыжок, облако с криком, полёт и камера; чем хранители отличаются, записано в DiveWays.
-- Порядок как у Rescue: play начинает, update ведёт хранителя, сани и камеру и один раз отдаёт true. У каюра это кадр толчка, у друга конец сцены.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shared = ReplicatedStorage:WaitForChild("Shared")
local Sim = require(Shared:WaitForChild("Sim"))
local Env = require(script.Parent.Env)
local Rig = require(script.Parent.Rig)
local TrackView = require(script.Parent.TrackView)
local Guard = require(script.Parent.Guard)
local Animator = require(script.Parent.Animator)
local Path = require(script.Parent.Path)
local Fx = require(script.Parent.Fx)
local Sound = require(script.Parent.Sound)
local Double = require(script.Parent.Double)
local Film = require(script.Parent.PairFilm)
local Puppet = require(script.Parent.Puppet)
local Man = require(script.Parent.SnowMan)
local Ui = require(script.Parent.Ui)
local L = require(script.Parent.L10n)
local Kit = require(script.Parent.DiveKit)
local Ways = require(script.Parent.DiveWays)

local Dive = {}
export type Options = { s: Sim.State, party: any, zone: number, skid: number, pal: Double.Double, drive: boolean }

local V3, A = Vector3.new, CFrame.Angles
local sin, exp, pi, clamp = math.sin, math.exp, math.pi, math.clamp
local ease, mix = Kit.ease, Kit.mix

local CROUCH, LEAP, HIT = 0.62, 1.0, 1.95 -- присел, оттолкнулся, удар
local AWAY = 13 -- на столько хранитель отходит от саней перед ударом
local STOP = 0.075 -- на ударе и на броске всё замирает
local FAR, FLY = 175, 1.9 -- как далеко назад его швыряют и сколько он летит
local PUSH = 2.2 -- через столько после броска сани рвут вперёд: он уже лежит в сугробе
local LIE = 2.6 -- столько друг видит себя в сугробе

local now: Options? = nil
local c: Kit.Scene = nil :: any
local home = CFrame.identity -- где он держал сани
local halt = 0 -- сколько ещё стоит стоп-кадр
local from = CFrame.identity -- откуда друг оттолкнулся, потом откуда его швырнули
local lift: Film.Flat = Kit.UP
local cloud: { gui: ScreenGui, scale: UIScale, spin: Frame }? = nil
local tweak: any = nil -- поправка к позе, которая висела на хранителе до сцены
local land = CFrame.identity
local puffs = 0

---------------------------------------------------------------------------
-- Облако
---------------------------------------------------------------------------
local LUMPS = { { 0, 0, 150 }, { -118, 20, 120 }, { 118, 16, 126 }, { -64, -48, 122 }, { 60, -52, 126 }, { -54, 56, 116 }, { 64, 56, 112 }, { 168, 34, 70 }, { -168, 6, 78 } }
local TAIL = { { 196, 92, 42 }, { 232, 124, 25 } } -- два пузырька к тому, кто кричит
local function speak(text: string)
	local gui = Instance.new("ScreenGui")
	gui.Name, gui.IgnoreGuiInset, gui.DisplayOrder, gui.ResetOnSpawn, gui.ZIndexBehavior = "Shout", true, 6, false, Enum.ZIndexBehavior.Sibling
	gui.Parent = Env.gui
	local v = Env.view()
	local k = math.min(v.X / 1280, v.Y / 720)
	local spin = Ui.box(gui, UDim2.fromScale(0.235, 0.3), UDim2.fromOffset(420, 300), Vector2.new(0.5, 0.5))
	local scale = Instance.new("UIScale")
	scale.Scale = 0
	scale.Parent = spin
	scale:SetAttribute("K", k)
	for pass = 1, 2 do
		for i, b in { LUMPS, TAIL } do
			for _, p in b :: any do
				local d = p[3] + (if pass == 1 then (if i == 1 then 16 else 12) else 0)
				local f = Ui.new("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromOffset(210 + p[1], 150 + p[2]), Size = UDim2.fromOffset(d, d), BackgroundColor3 = if pass == 1 then Ui.INK else Ui.WHITE, BorderSizePixel = 0, ZIndex = pass }, spin)
				Ui.new("UICorner", { CornerRadius = UDim.new(1, 0) }, f)
			end
		end
	end
	local lines = string.split(text, "|")
	for i, line in lines do
		local label = Ui.text(spin, line, UDim2.fromOffset(20, 150 + (i - 1 - #lines / 2) * 64), UDim2.fromOffset(380, 64), Ui.fitpx(line, 320, 64, true), { over = true, raw = true, color = Ui.C.red })
		label.ZIndex = 3
	end
	cloud = { gui = gui, scale = scale, spin = spin }
end
local function hush()
	if cloud then
		cloud.gui:Destroy()
		cloud = nil
	end
end
-- Выскакивает с перелётом, дрожит, на ударе лопается.
local function breathe(t: number)
	local o = cloud
	if not o then
		return
	end
	local u = t - LEAP - 0.12
	local out = clamp((t - HIT) / 0.12, 0, 1)
	if out >= 1 then
		hush()
		return
	end
	local pop = if u < 0 then 0 else 1 - exp(-13 * u) * math.cos(21 * u)
	local shake = 0.025 * sin(t * 70)
	o.scale.Scale = math.max(0, (pop + shake) * (1 - out) * (o.scale:GetAttribute("K") :: number))
	o.spin.Rotation = -7 + 3 * sin(t * 47) * math.min(1, u * 4)
end

---------------------------------------------------------------------------
-- Начало и конец
---------------------------------------------------------------------------
function Dive.on(): boolean
	return now ~= nil
end
-- Когда друга швырнули, в секундах сцены.
local function thrown(): number
	return HIT + c.way.throw
end

function Dive.play(o: Options)
	local rig = Guard.rig
	if not rig then
		return
	end
	now = o
	local base, side = o.s.d + o.skid, o.s.x
	local function place(x: number, y: number, z: number): CFrame
		return Path.frame(base + z, side + x, y)
	end
	local back = o.party:hindFrame()
	from = back * A(0, pi, 0) * CFrame.new(0, 1.1, 0)
	c = {
		t = 0, q = -HIT, dt = 0, rig = rig, K = rig.height / 30, base = place(0, 0, 0), stand = Guard.at, face = Kit.nose(rig), eye = Kit.nose(rig),
		pal = o.pal, at = from, way = Ways.of(rig.id), did = {}, mark = {}, place = place,
	}
	home = Guard.at
	halt, puffs = 0, 0
	lift = Kit.UP
	tweak = rig.anim.tweak
	rig.anim.tweak = function(p: any, foot: any): number?
		c.way.body(c, p, foot)
		return nil
	end
	rig.anim.gaze = nil
	land = place(9, 0, -FAR)
	speak(L.t("dive_" .. rig.id))
	TrackView.sweep(base - 70, base + 45, side - 46, 34)
	TrackView.open(base - FAR - 40, base + 30)
	TrackView.fill(base - Sim.ROOM.road[1], base + Sim.ROOM.road[2])
end

function Dive.clear()
	if not now then
		return
	end
	local a = c.rig.anim
	a.tweak, a.extra, a.clasp, a.gaze = tweak, nil, nil, nil
	Ways.run(c, "clean")
	hush()
	now = nil
end

---------------------------------------------------------------------------
-- Друг
---------------------------------------------------------------------------
-- До удара: поднимается, приседает, летит на морду.
local function rise(o: Options, t: number): (Film.Flat, CFrame)
	local seat = o.party:hindFrame() * A(0, pi, 0)
	local stand = seat * CFrame.new(0, 1.15, 0.1)
	if t < LEAP then
		-- Сначала поднимает голову, потом встаёт, расправляет плечи и только тогда приседает.
		local up, down = ease((t - 0.08) / 0.3), ease((t - CROUCH + 0.12) / 0.2)
		local go = clamp((t - LEAP + 0.1) / 0.1, 0, 1) ^ 2
		local pose = mix(mix(mix(Kit.CROUCH, Kit.UP, up), Kit.CROUCH, down), Kit.PUSH, go)
		local low = (1 - up) + down * (1 - go)
		return pose, stand * CFrame.new(0, -1.35 * low + 0.5 * go, 0.35 * low - 0.4 * go) * A(-0.22 * go, 0, 0)
	end
	local u = clamp((t - LEAP) / (HIT - LEAP), 0, 1)
	local p0, p1 = from.Position, (c.way.land(c) :: CFrame).Position
	local far = p1 - p0
	local high = math.max(4, 0.16 * far.Magnitude + 3)
	local at = p0 + V3(far.X, 0, far.Z) * u + V3(0, far.Y * u + 4 * high * u * (1 - u) * (1 - 0.25 * u), 0)
	-- Дуга спины держится почти весь полёт, кулаки падают в последнюю пятую.
	local pose = if u < 0.3 then mix(Kit.PUSH, Kit.ARCH, ease(u / 0.3)) else mix(Kit.ARCH, Kit.SLAM, ease((u - 0.8) / 0.2))
	local aim = CFrame.lookAt(at, V3(p1.X, at.Y, p1.Z))
	return pose, aim * A(-0.35 + 0.5 * ease(u / 0.6) - 0.75 * ease((u - 0.75) / 0.25), 0, 0.12 * sin(pi * u))
end

-- Его швырнули: тело крутится, машет руками, далеко позади втыкается в дорогу.
local function flight(q: number): CFrame
	local u = q / FLY
	local a, b = from.Position, land.Position + V3(0, 2.2, 0)
	local p = a:Lerp(b, u) + V3(0, 4 * 34 * u * (1 - u), 0)
	local way = CFrame.lookAt(V3(0, 0, 0), V3(b.X - a.X, 0, b.Z - a.Z))
	local k = ease(q / 0.12)
	return CFrame.new(p) * from.Rotation:Lerp(way, k) * A(-9.5 * u - 0.6 * k, 0.6 * sin(5 * u), 0.5 * sin(7 * u) * k)
end
local function lying(q: number): (Film.Flat, CFrame)
	-- Торчит ногами вверх, ноги бьются и устают.
	local tired = 1 - ease((q - 0.9) / 0.9)
	local w = q * 17
	local flop = exp(-7 * q)
	local pose = Film.flat({
		hip = { 0.2 + 0.8 * tired * sin(w) + 0.9 * flop + 0.5 * (1 - tired), 0.15 - 0.8 * tired * sin(w) + 0.9 * flop - 0.25 * (1 - tired) }, knee = { 0.8 + 0.55 * tired * sin(w + 0.9), 0.8 - 0.55 * tired * sin(w + 0.9) + 0.5 * (1 - tired) },
		arm = { 2, 2 }, folds = { 0.9, 0.9 }, wide = { 0.95, 0.95 }, lean = 0.2 * flop, neck = -0.3,
	})
	return pose, land * CFrame.new(0, 1.5 - 0.7 * exp(-9 * q) * math.cos(17 * q), 0) * A(0.1 * sin(w * 0.5) * tired, 0.6, pi)
end

---------------------------------------------------------------------------
-- Камера
---------------------------------------------------------------------------
-- Кадр задаётся от точки: sled сани, face морда хранителя, стоит на месте и только сглажена, stand лапы хранителя, pal тянет взгляд к другу.
local OPEN: { any } = {
	{ till = LEAP + 0.06, root = "sled", eye = { { 0, -13, 7, -9 }, { 0.4, -7.5, 5.8, -12.5 }, { LEAP, -6.2, 4.4, -12 } }, aim = { { 0, 0, 5.4, 0 }, { 0.4, 0, 6.6, -1 }, { LEAP, 0, 8, -2 } }, fov = { { 0, 62 }, { LEAP, 70 } } },
	{ till = HIT, root = "leap" },
}
local function camera(o: Options, dt: number)
	local t, q = c.t, c.q
	local cam = Env.camera()
	cam.CameraType = Enum.CameraType.Scriptable
	local done = thrown()
	local shot: any = nil
	local view = cam.CFrame
	for _, s in OPEN do
		if t < s.till then
			shot = s
			break
		end
	end
	if not shot then
		for _, s in c.way.shots do
			if q < s.till then
				shot = s
				break
			end
		end
	end
	if t >= done + 0.3 and not o.drive then
		-- Друг видит, как сани и хранитель становятся маленькими.
		local w = t - done
		if w < FLY then
			local p = c.at.Position
			local eye = p + (c.place(0, 0, -100).LookVector * -11) + V3(3, 2.5, 0)
			view = CFrame.lookAt(eye, p:Lerp(c.place(0, 8, 0).Position, 0.1))
			cam.FieldOfView = 74
		else
			local e = ease((w - FLY) / LIE)
			view = CFrame.lookAt((land * CFrame.new(-6.5 + e, 2.2, 10)).Position, (land * CFrame.new(1.5, 4.4, 0)).Position)
			cam.FieldOfView = 58
		end
	elseif t >= done + 0.02 or not shot then
		-- Над плечом хранителя: друг улетает вдаль, внизу кадра спина того, кто бросил. Наезд догоняет точку, где он упал.
		local w = t - done
		local eye = c.stand * (V3(-15 - 2 * w, 49 + 3 * ease(w / 0.7), -15) * c.K)
		view = CFrame.lookAt(eye, c.at.Position:Lerp(c.face.Position, 0.22 * (1 - ease(w / 0.9))) - V3(0, 3 * ease(w / 0.8), 0))
		cam.FieldOfView = 64 - 38 * ease((w - 0.25) / 1.3)
	elseif shot.root == "leap" then
		-- Сбоку, вдоль всего прыжка: сани слева, морда справа.
		local u = clamp((t - LEAP) / (HIT - LEAP), 0, 1)
		local mid = from.Position:Lerp(c.face.Position, 0.5)
		local wide = 11 + 0.85 * (from.Position - c.face.Position).Magnitude
		local side = c.place(0, 0, 0)
		view = CFrame.lookAt(mid - side.RightVector * wide * (1 - 0.12 * u) + V3(0, -2.5 - 1.5 * u, 0) + side.LookVector * 3, mid + V3(0, 1.5, 0):Lerp(V3(0, 0.5, 0), u))
		cam.FieldOfView = 58 - 6 * u
	else
		local time = if t < HIT then t else q
		local x, y, z = Puppet.at(shot.eye, time)
		local ax, ay, az = Puppet.at(shot.aim, time)
		local eye, aim: Vector3
		if shot.root == "sled" then
			eye, aim = c.place(x, y, z).Position, c.place(ax, ay, az).Position
		else
			local at = if shot.root == "stand" then c.stand else CFrame.new(c.eye.Position) * c.stand.Rotation
			eye, aim = at * V3(x * c.K, y * c.K, -z * c.K), at * V3(ax * c.K, ay * c.K, -az * c.K)
			eye = V3(eye.X, math.max(eye.Y, c.place(0, 2.5, 0).Position.Y), eye.Z)
		end
		if shot.pal then
			aim = aim:Lerp(c.at.Position, shot.pal)
		end
		view = CFrame.lookAt(eye, aim)
		cam.FieldOfView = (Puppet.at(shot.fov, time))
	end
	cam.CFrame = view * Fx.shakeOffset(dt)
end

---------------------------------------------------------------------------
-- Каждый кадр
---------------------------------------------------------------------------
local function rate(t: number): number
	-- В прыжке время почти стоит: друг и облако видны.
	local slow = ease((t - LEAP - 0.12) / 0.12) * (1 - ease((t - HIT + 0.2) / 0.12))
	return 1 - 0.6 * slow
end

function Dive.update(real: number): boolean
	local o = now
	if not o then
		return true
	end
	local dt = real * rate(c.t)
	if halt > 0 then
		halt -= real
		dt = real * 0.04
	end
	local was = c.t
	local done = thrown()
	c.t += dt
	c.dt = dt
	if was < HIT and c.t >= HIT then
		c.t, halt = HIT, STOP
	elseif was < done and c.t >= done then
		c.t, halt = done, STOP * 0.8
	end
	c.q = c.t - HIT
	local t, q, party, s = c.t, c.q, o.party, o.s
	local base = s.d + o.skid
	local tail = o.drive and was >= done + PUSH -- толчок уже был, сани ведёт заезд

	-- Хранитель: до удара держит сани, потом занят другом.
	local rig = c.rig
	local anim = rig.anim
	anim.extra = {}
	-- Отпустил сани, отошёл и встаёт во весь рост, чтобы ударить. Тут друг и прыгает.
	anim.clasp, anim.pin, anim.tau, anim.face = nil, nil, nil, nil
	anim.up, anim.sunk, anim.next = 0, 0.2, anim.t + 9
	local back = AWAY * c.K * ease(t / 0.75) + c.way.back * c.K * (ease((q - 0.02) / 0.4) + 0.35 * ease((q - c.way.throw) / 0.3))
	local road = Path.frame(Path.START_Z - home.Position.Z, 0, 0)
	c.stand = CFrame.new(home.Position) * road.Rotation * CFrame.new(0, 0, back)
	Ways.run(c, "hands")
	Animator.step(rig, dt, c.stand, "idle", 0)
	Ways.run(c, "limbs")
	local face = Kit.nose(rig)
	c.face = face
	c.eye = if t <= HIT then face else c.eye:Lerp(face, 1 - exp(-dt * 3.5))

	-- Друг.
	local pose, root: any = lift, c.at
	if t < HIT then
		pose, root = rise(o, t)
		if t < LEAP then
			from = root
		end
	elseif t < done then
		pose, root = c.way.pal(c)
		-- Первые кадры дотягиваются от того места, где он ударил.
		if not c.mark.hit then
			c.mark.hit = c.at
		end
		root = (c.mark.hit :: CFrame):Lerp(root, ease(q / 0.1))
		pose = mix(Kit.SLAM, pose, ease((q - 0.03) / 0.16))
		from, lift = root, pose
	elseif t < done + FLY then
		pose, root = mix(lift, Kit.flail(t, 1), ease((t - done) / 0.15)), flight(t - done)
	else
		pose, root = lying(t - done - FLY)
	end
	c.at = root
	Film.put(c.pal, pose, nil, root)

	-- Разовое: толчок ногами, крик, удар, бросок, падение.
	local once = Kit.once
	if once(c, "loom", 0.2 - HIT) then
		Sound.play("roar", 0.9)
	end
	if once(c, "up", 0.1 - HIT) then
		Sound.play("snow_out", 1.1, 0.8)
	end
	if once(c, "leap", LEAP - HIT) then
		Man.puff(from.Position - V3(0, 2.5, 0), 1.4)
		Fx.shake(1.6)
		Sound.play("jump", 0.75)
		Sound.play("bo_growl", 1.12, 1.3) -- его боевой клич
	end
	if once(c, "hit", 0) then
		Fx.burst(CFrame.new(root.Position), 34, { color = Color3.new(1, 1, 1), size = 3.2 * c.K, life = 0.6, speed = 46, smoke = true })
		Fx.shake(6)
		Sound.play("bo_hit", 1.1)
		anim.hit = (anim.hit or 0) + 7
	end
	if once(c, "throw", c.way.throw) then
		Fx.shake(3)
		Sound.play("bo_fly", 1.25)
		Sound.play("near", 0.7)
	end
	if t > done and t < done + FLY then
		puffs += dt
		if puffs > 0.07 then
			puffs = 0
			Man.puff(root.Position, 0.7)
		end
	end
	if once(c, "down", c.way.throw + FLY) then
		Man.puff(land.Position, 2.4)
		Man.chunks(land.Position, 12, 34, 1.3, land.Position.Y)
		Sound.play("bo_fall", 1.3, if o.drive then 0.35 else 1)
		if not o.drive then
			Fx.shake(5)
		end
	end
	c.way.step(c)
	breathe(t)
	if tail then
		return false
	end

	-- Сани: пока держат, нос задран; отпустили, он падает и качается. Звери поднимают головы.
	local free = math.max(0, t - 0.12)
	party.pitch = 0.2 * exp(-free * 6) * math.cos(free * 15) + 0.05 * exp(-9 * math.max(0, t - LEAP)) * ease((t - LEAP) / 0.05)
	party.cower = 1 - 0.8 * ease((q - 0.2) / 0.8)
	party:setFire(false)
	-- Друг из полёта видит, как сани уезжают: у него их ведёт сцена.
	local gone = math.max(0, t - done - PUSH)
	local v = math.min(130, 190 * gone)
	party:update(dt, base + (if gone < 0.7 then 95 * gone * gone else 46.5 + 130 * (gone - 0.7)), s.x, 0, v, 0, if gone > 0 then "run" else "idle")
	camera(o, real)
	return if o.drive then t >= done + PUSH else t >= done + FLY + LIE
end

return Dive
