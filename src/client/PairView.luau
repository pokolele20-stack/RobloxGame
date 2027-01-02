--!strict
-- Сани на двоих на экране. Каюр едет как обычно, у него за спиной сидит друг. Пассажир видит тот же заезд из-за плеча, смотрит на хранителя и кидается снежками.
-- Как друг попадает в сани, считает PairFilm, заезд каюра у пассажира проигрывает PairTape. Правила в Shared.Pair.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")
local Workspace = game:GetService("Workspace")
local Shared = ReplicatedStorage:WaitForChild("Shared")
local Rules = require(Shared:WaitForChild("Pair"))
local Sim = require(Shared:WaitForChild("Sim"))
local Tow = require(Shared:WaitForChild("Tow"))
local Zones = require(Shared:WaitForChild("Zones"))
local Net = require(ReplicatedStorage:WaitForChild("LihFolk"):WaitForChild("Net"))
local Env = require(script.Parent.Env)
local Rig = require(script.Parent.Rig)
local Guard = require(script.Parent.Guard)
local Giants = require(script.Parent.Giants)
local Halt = require(script.Parent.Halt)
local Face = require(script.Parent.Face)
local Double = require(script.Parent.Double)
local Dive = require(script.Parent.Dive)
local Hop = require(script.Parent.Hop)
local DuelRider = require(script.Parent.DuelRider)
local Film = require(script.Parent.PairFilm)
local Kit = require(script.Parent.DiveKit)
local Pan = require(script.Parent.Pan)
local PanRock = require(script.Parent.PanRock)
local Rush = require(script.Parent.Rush)
local Hit = require(script.Parent.PairHit)
local PairTape = require(script.Parent.PairTape)
local Swap = require(script.Parent.Swap)
local Tube = require(script.Parent.Tube)
local TowStart = require(script.Parent.TowStart)
local Trip = require(script.Parent.Trip)
local Man = require(script.Parent.SnowMan)
local Move = require(script.Parent.SnowMove)
local Sway = require(script.Parent.Sway)
local Skid = require(script.Parent.Skid)
local Teach = require(script.Parent.Teach)
local Path = require(script.Parent.Path)
local Controls = require(script.Parent.Controls)
local TrackView = require(script.Parent.TrackView)
local State = require(script.Parent.State)
local AskEgg = require(script.Parent.AskEgg)
local Ammo = require(script.Parent.Ammo)
local Egg = require(script.Parent.EggRide)
local Fate = require(script.Parent.EggFate)
local Fx = require(script.Parent.Fx)
local Sound = require(script.Parent.Sound)
local Hud = require(script.Parent.Hud)
local Ui = require(script.Parent.Ui)
local L = require(script.Parent.L10n)

local C, V2, V3, A = Ui.C, Vector2.new, Vector3.new, CFrame.Angles
local sin, exp, pi, clamp = math.sin, math.exp, math.pi, math.clamp

-- tail: я третий, на ватрушке (Tube): вижу всё, как каюр (drive тоже стоит), но ленту пишет он. drive: за рулём я. mine: заезд мой, на горке руль может быть и у друга. loan: хозяин вышел, доезжаю на его санях. reel: лента каюра.
local PairView = { active = false, drive = false, tail = false, mine = false, loan = false, reel = PairTape.new(), quit = nil :: (() -> ())?, driver = nil :: Double.Double? }
export type Info = { run: any, drive: boolean, id: number, name: string, team: string?, sled: string?, egg: any, tow: { id: number, name: string }?, rear: number?, pal: string? } -- tow: третий. rear и pal приходят ему самому: кто сидит в санях сзади

type Prey = { rig: Rig.Rig }
type Shot = { thing: Ammo.Thing, spec: Ammo.Spec, from: Vector3, off: Vector3, wild: boolean, kind: number, t: number, time: number, spin: Vector3, v: Vector3?, last: Vector3, spot: Vector3?, mark: number? } -- spot: куда целился, от места хранителя на дороге. mark: в какую мишень
type Splat = { part: BasePart, rig: Rig.Rig, node: string, rel: CFrame, size: Vector3, t: number, life: number }
type Bit = { part: BasePart, rig: Rig.Rig, at: Vector3, v: Vector3, t: number, life: number, size: number, cloud: boolean, form: Vector3? } -- form: плоская щепка, а не комок
type Hurt = { kind: number, t: number, dir: number }

local info: Info? = nil
local film: Film.Film? = nil
local started = 0 -- время сервера, с которого идёт сцена. 0: ещё ждём
local waited = 0
local pal: Double.Double?, mate: DuelRider.Rider? = nil, nil -- пассажир и каюр
local cues: { number } = {} -- попадания, которые ещё не вошли в ленту каюра
local shots: { Shot }, splats: { Splat } = {}, {}
local bits: { Bit } = {}
local hurts: { [any]: { Hurt } } = {}
local toss: { t: number, x: number, y: number, kind: number, off: Vector3, wild: boolean, gone: boolean, mark: number? }? = nil
local ready = 0 -- через сколько можно кидать
local score = 0 -- сколько из попаданий мои: за них платят другу
local landed, streak = 0, 0 -- сколько раз попали в хранителя и сколько мишеней подряд: третья сбивает
local ball: Ammo.Thing?, held2: Ammo.Spec? = nil, nil -- что в руке
local spec = Ammo.of(nil) -- чем кидаются в этом мире
local full = 0 -- насколько он слеплен
local shiver, cheer = -1, 0
local facing, turnV = 0, 0 -- куда повёрнут пассажир: 0 назад, pi вперёд
local at: { number }, speed: { number } = {}, {} -- поза на пружинах
local yLag = 0
local tossed = 1.3 -- насколько кочка подбрасывает его над санями
local lurch, sway = Sway.body(), Sway.body() -- качка каюра и пассажира
local slip: Sway.Slip? = nil -- пассажир за бортом
local clock = 0
local dodge = 0 -- 0..1: сани пойманы, пассажир сжался у спины каюра
local hot = false -- друга ведёт EggRide

local function ease(u: number): number
	u = clamp(u, 0, 1)
	return u * u * (3 - 2 * u)
end

---------------------------------------------------------------------------
-- Настоящие персонажи
---------------------------------------------------------------------------
-- Каюра и пассажира рисуют дублёры. Свой персонаж каюра сидит в санях для соседей, а у себя не виден; персонаж пассажира ждёт под площадкой.
local parked: BasePart? = nil
local function body(): BasePart?
	local char = Env.player.Character
	return char and char:FindFirstChild("HumanoidRootPart") :: BasePart?
end
local function park(on: boolean)
	local r = body()
	if on and r and r ~= parked then
		parked = r
		r.Anchored = true
		r.CFrame = State.campSpawn() * CFrame.new(0, -60, 0)
	elseif not on and parked then
		parked = nil
		if r then
			r.Anchored = false
		end
	end
end
local function charOf(id: number): Model?
	for _, player in Env.players() do
		if player.UserId == id then
			return player.Character
		end
	end
	return nil
end

---------------------------------------------------------------------------
-- Экран пассажира
---------------------------------------------------------------------------
local sheet: Frame, safe: Frame = nil :: any, nil :: any
local ring: Frame, inner: Frame, dot: Frame, mark: UIStroke
local throwing: Ui.Button, off: Ui.Button
local lasso: Ui.Button, charge: Frame, gauge: GuiObject, rope: GuiObject -- подсечка: кнопка третьего и сколько на неё накоплено
local mitt: ImageLabel, bat: ImageLabel, shown = nil :: any, nil :: any, "snow_mitt" -- что нарисовано на кнопке броска
local waiting: TextLabel? = nil
local leap: Ui.Button? = nil -- кнопка «прыгнуть»
local offered = 0 -- когда она появилась
local chance: TextLabel? = nil -- сколько попаданий до неё осталось
local chanceAt = -1
local aim: Vector2? = nil -- куда целится, в точках экрана
local held = false
local finger: InputObject? = nil -- палец, который ведёт прицел
local over = 0 -- что под прицелом
local pulse = 0

local function round(parent: Instance, size: number, thick: number, color: Color3): (Frame, UIStroke)
	local f = Ui.new("Frame", { AnchorPoint = V2(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(size, size), BackgroundTransparency = 1, BorderSizePixel = 0 }, parent) :: Frame
	Ui.new("UICorner", { CornerRadius = UDim.new(1, 0) }, f)
	local line = Ui.new("UIStroke", { Thickness = thick, Color = color, ApplyStrokeMode = Enum.ApplyStrokeMode.Border }, f) :: UIStroke
	return f, line
end
local function build()
	sheet, safe = Ui.screen("Pair", 2)
	sheet.Visible = false
	ring = Ui.box(sheet, UDim2.new(), UDim2.fromOffset(120, 120), V2(0.5, 0.5))
	round(ring, 78, 10, Ui.INK)
	inner, mark = round(ring, 78, 5, Ui.WHITE)
	dot = round(ring, 12, 3, Ui.INK)
	dot.BackgroundTransparency, dot.BackgroundColor3 = 0, Ui.WHITE
	throwing = Ui.button(sheet, "", UDim2.new(1, -30, 1, -30), UDim2.fromOffset(168, 168), C.cyan, function()
		PairView.throw()
	end, { anchor = V2(1, 1) })
	throwing.frame.Name = "Throw"
	mitt = Ui.sticker(throwing.frame, "snow_mitt", UDim2.fromScale(0.5, 0.46), UDim2.fromOffset(150, 150))
	-- Глыба летит: на той же кнопке сковорода. Бьёт по касанию, а не когда палец убран.
	bat = Ui.sticker(throwing.frame, "s_pan", UDim2.fromScale(0.5, 0.5), UDim2.fromOffset(146, 146))
	bat.Visible = false
	throwing.frame.MouseButton1Down:Connect(function()
		if Pan.on() then
			PairView.throw()
		else
			held = true
		end
	end)
	throwing.frame.MouseButton1Up:Connect(function()
		held = false
	end)
	-- Подсечка: кнопка третьего. Пока копится заряд, она маленькая и с полоской, можно подсечь: в полный рост.
	lasso = Ui.button(sheet, "", UDim2.new(1, -30, 1, -30), UDim2.fromOffset(168, 168), C.orange, PairView.trip, { anchor = V2(1, 1), press = true })
	lasso.frame.Name = "Trip"
	lasso.frame.Visible = false -- пассажиру она закрывала бы бросок: показывает её только третий (third)
	rope = Ui.sticker(lasso.frame, "Lasso", UDim2.fromScale(0.5, 0.46), UDim2.fromOffset(138, 138))
	gauge, charge = Ui.bar(lasso.frame, UDim2.new(0.5, 0, 1, -26), UDim2.fromOffset(120, 18), C.yellow, V2(0.5, 1))
	gauge.ZIndex = 5
	off = Ui.sure(safe, L.t("pair_off"), L.t("jump_sure"), UDim2.new(0, 22, 1, -26), UDim2.fromOffset(150, 58), function()
		if PairView.quit then
			PairView.quit()
		end
	end, { anchor = V2(0, 1), px = 24, press = true })
	off.frame.Name = "HopOff"
end
-- Кнопка друга: рукавица, а с горячим яйцом само яйцо.
local function face()
	local want = Egg.busy() and Egg.zone() or "snow_mitt"
	if want ~= shown then
		shown = want
		mitt:Destroy()
		mitt = Ui.sticker(throwing.frame, want, UDim2.fromScale(0.5, 0.46), UDim2.fromOffset(150, 150))
	end
end
local function say(text: string?)
	if waiting then
		waiting:Destroy()
		waiting = nil
	end
	if text then
		waiting = Ui.text(sheet, text, UDim2.new(0.5, 0, 1, -40), UDim2.fromOffset(700, 40), Ui.fitpx(text, 680, 30, true), { anchor = V2(0.5, 1), over = true, raw = true })
	end
end
-- Строка внизу: сколько ещё попасть, чтобы суметь спасти друга.
local function hope(left: number, word: string?)
	if left == chanceAt then
		return
	end
	chanceAt = left
	if chance then
		chance:Destroy()
		chance = nil
	end
	if left >= 0 then
		local text = if left > 0 then L.t(word or "dive_need", left) else L.t("dive_ready")
		chance = Ui.text(sheet, text, UDim2.new(0.5, 0, 1, -36), UDim2.fromOffset(640, 34), Ui.fitpx(text, 620, 25, true), { anchor = V2(0.5, 1), over = true, raw = true, color = if left > 0 then nil else C.yellow })
	end
end

-- Поймали, а друг накидал достаточно: он может прыгнуть на хранителя. Каюр видит, что шанс есть, у друга кнопка.
function PairView.can(s: Sim.State): boolean
	return PairView.active and pal ~= nil and not Hop.on() and not Guard.act and s.dazed >= Rules.NEED
end
function PairView.offer(on: boolean)
	if leap then
		leap.frame:Destroy()
		leap = nil
	end
	say(nil)
	local who = info
	if PairView.drive then
		sheet.Visible = on
		if on and who then
			say(L.t("dive_can", PairView.who()))
		end
	elseif on then
		offered = os.clock()
		local b = Ui.button(sheet, L.t("dive_go"), UDim2.new(0.5, 0, 1, -34), UDim2.fromOffset(420, 108), C.green, PairView.leap, { anchor = V2(0.5, 1), px = 44 })
		b.frame.Name = "Jump"
		leap = b
	end
end
function PairView.leap()
	if leap then
		leap.frame:Destroy()
		leap = nil
		Sound.play("near", 1.2)
		Net.Send("Pair.Jump")
	end
end
-- Пассажир смотрит на пойманные сани и ждёт, что решит каюр.
function PairView.wait(on: boolean)
	local who = info
	if who and not PairView.mine then
		sheet.Visible = on or not PairView.drive
		say(if on then L.t("duel_watch", who.name) else nil)
	end
end

---------------------------------------------------------------------------
-- Прицел
---------------------------------------------------------------------------
-- Луч и вытянутый шар: где вошёл. half: половины шара в его осях.
local function pierce(eye: Vector3, dir: Vector3, box: CFrame, half: Vector3): Vector3?
	local e, d = box:PointToObjectSpace(eye) / half, box:VectorToObjectSpace(dir) / half
	local a, b, c = d:Dot(d), e:Dot(d), e:Dot(e) - 1
	local root = b * b - a * c
	if root < 0 then
		return nil
	end
	local t = (-b - math.sqrt(root)) / a
	return if t > 0 then eye + dir * t else nil
end
-- Середина груди: узел тела у многих сидит низко, между ног.
local function heart(rig: Rig.Rig): CFrame
	local b = rig:node("Body")
	return CFrame.new(b.Position:Lerp(rig:node(if rig:has("Head") then "Head" else "HeadA").Position, 0.4)) * b.Rotation
end
-- Головы у хранителя бывает три.
local HEADS = { "Head", "HeadA", "HeadBL", "HeadBR" }
-- Что на луче: 0 мимо, 1 тело, 2 мишень. Где вошёл и номер мишени.
local function trace(rig: Rig.Rig, eye: Vector3, dir: Vector3, soft: number): (number, Vector3?, number?)
	local core = heart(rig)
	local mark, r, _, i = Rush.mark(rig, core.Position)
	local hit = mark and pierce(eye, dir, CFrame.new(mark), Vector3.one * r * soft)
	if hit then
		return 2, hit, i
	end
	local grow = soft * (1 + math.max(0, (core.Position - eye).Magnitude - 70) / 160) -- вдали круг щедрее: зверь там мельче прицела
	for _, name in HEADS do
		if rig:has(name) then
			hit = pierce(eye, dir, CFrame.new(rig:node(name).Position), Vector3.one * rig.height * 0.16 * grow)
			if hit then
				return 1, hit, nil
			end
		end
	end
	hit = pierce(eye, dir, CFrame.new(core.Position) * core.Rotation, V3(math.min(rig.size.X, rig.height * 1.1) * 0.46, rig.height * 0.5, math.min(rig.size.Z * 0.42, rig.height * 0.32)) * grow)
	return if hit then 1 else 0, hit, nil
end
local function soft(): number
	return if Controls.device() == "keys" then 1 else 1.3 -- пальцем и стиком целиться труднее
end
-- Во что попал бы бросок в эту точку экрана прямо сейчас: 0 мимо, 1 тело, 2 мишень, 3 дикий зверь. И место удара от середины зверя.
local function pick(p: Vector2, prey: Prey?): (number, Vector3, boolean, number?)
	local cam, view = Env.camera(), Env.view()
	local f = view.Y / 2 / math.tan(math.rad(cam.FieldOfView / 2))
	local eye = cam.CFrame.Position
	local dir = cam.CFrame:VectorToWorldSpace(V3(p.X - view.X / 2, view.Y / 2 - p.Y, -f)).Unit
	local rig = if prey then prey.rig else Guard.rig
	if not rig then
		return 0, dir * 60, prey ~= nil, nil
	end
	local core = heart(rig)
	if prey then
		local hit = pierce(eye, dir, core, rig.size * 0.62 * soft())
		if hit then
			return 3, hit - core.Position, true, nil
		end
	else
		local kind, hit, mark = trace(rig, eye, dir, soft())
		if hit then
			return kind, hit - core.Position, false, mark
		end
	end
	-- Мимо: снежок пролетит на той же глубине.
	local t = (core.Position - eye):Dot(cam.CFrame.LookVector) / math.max(0.2, dir:Dot(cam.CFrame.LookVector))
	return 0, eye + dir * math.max(20, t) - core.Position, prey ~= nil, nil
end

---------------------------------------------------------------------------
-- Бросок
---------------------------------------------------------------------------
local prey: Prey? = nil -- дикий зверь впереди
local function target(wild: boolean): Rig.Rig?
	local p = prey
	return if not wild then Guard.rig elseif p then p.rig else nil
end
-- auto: кнопку держат с прошлого броска. Горячее яйцо так не поймать, нужно новое нажатие.
function PairView.throw(auto: boolean?)
	local f = film
	if Pan.on() then -- в сцене с глыбой та же кнопка бьёт сковородой
		local kind = if PairView.drive then nil else Pan.press()
		if kind then
			Teach.done("pan")
			Net.Send("Pair.Bat", kind)
		end
		return
	elseif Egg.busy() and not (PairView.active and not PairView.drive and not auto and not Egg.press()) then
		return
	elseif not PairView.active or PairView.drive or not pal or ready > 0 or toss or slip or Hop.on() or Swap.busy() or dodge > 0.1 or f and f.t < f.down + Film.SIT - 0.1 or started == 0 then
		return
	end
	local view = Env.view()
	local rig = target(prey ~= nil)
	if not aim or prey and Controls.device() ~= "keys" then -- в дикого зверя пальцем не прицелиться: летит в середину
		local cam = Env.camera()
		local p = cam.CFrame:PointToObjectSpace(if rig then heart(rig).Position else cam.CFrame * V3(0, 0, -60))
		local k = view.Y / 2 / math.tan(math.rad(cam.FieldOfView / 2)) / math.max(1, -p.Z)
		aim = V2(clamp(view.X / 2 + p.X * k, 0, view.X), clamp(view.Y / 2 - p.Y * k, 0, view.Y))
	end
	ready, shiver, pulse = Rules.COOL, -1, 1
	toss = { t = 0, x = 0, y = 0, kind = -1, off = Vector3.zero, wild = prey ~= nil, gone = false }
	Sound.play("snow_throw", 1, 0.8)
end
-- Навёл прицел в эту точку экрана.
function PairView.point(p: Vector2)
	aim = p
end
-- На экране каюра: пассажир замахнулся.
function PairView.thrown(kind: number, x: number, y: number)
	if PairView.active and PairView.drive and pal then
		local wild = kind >= 3
		local rig = target(wild)
		if rig then
			local side = Path.frame(if wild then 0 else Guard.d).RightVector
			-- В мишень: x её номер. Место каюр берёт на своём звере, иначе голова и грудь не различаются.
			local mark = if kind == 2 then clamp(math.round(x), 1, 4) else nil
			local core = heart(rig).Position
			local off = if mark then Rush.place(rig, core, mark) - core else side * x * rig.height + V3(0, y * rig.height, 0)
			toss = { t = 0, x = x, y = y, kind = if kind == 4 then 0 else kind, off = off, wild = wild, gone = false, mark = mark }
			Sound.play("snow_throw", 1, 0.5)
		end
	end
end
function PairView.help(kind: number)
	table.insert(cues, kind)
end
-- Следующее попадание для ленты каюра: по одному на кадр.
function PairView.cue(): number?
	return if #cues > 0 then table.remove(cues, 1) else nil
end

local function release(t: any, hand: Vector3)
	t.gone = true
	local rig = target(t.wild)
	local thing = Ammo.make(spec.id, spec.size, spec.second)
	Ammo.put(thing, CFrame.new(hand), 1)
	full = 0
	if not PairView.drive then
		local kind, spot, wild, mark = pick(aim or Env.view() / 2, prey)
		t.kind, t.off, t.wild, t.mark = kind, spot, wild, mark
		rig = target(wild)
		if rig then
			local side = Path.frame(Guard.d).RightVector
			if mark then
				Net.Send("Pair.Throw", kind, mark, 0)
			else
				Net.Send("Pair.Throw", if wild then (if kind == 3 then 3 else 4) else kind, clamp(spot:Dot(side) / rig.height, -4, 4), clamp(spot.Y / rig.height, -4, 4))
			end
		end
	end
	local to = if rig then heart(rig).Position + t.off else hand + t.off
	local trail = thing.trail
	if trail then
		trail.Enabled = true
	end
	-- В хранителя летит туда, где он был в миг броска: сам не доворачивает.
	local aimed = if rig and not t.wild and not PairView.drive then Path.frame(Guard.d):PointToObjectSpace(to) else nil
	table.insert(shots, { spot = aimed, thing = thing, spec = spec, from = hand, off = t.off, wild = t.wild, kind = t.kind, mark = t.mark, t = 0, time = if t.wild then Rules.flight((to - hand).Magnitude) else Rules.toss((to - hand).Magnitude), spin = V3(math.random() * 14, math.random() * 14, 0), v = nil, last = hand })
end

---------------------------------------------------------------------------
-- Как достаётся зверю
---------------------------------------------------------------------------
local STAGGER = 1.25
local function sum(list: { Hurt }, o: any, foot: { [string]: { number } })
	for _, h in list do
		local t = h.t
		if h.kind == 5 then
			-- Сбит с шага: клюёт носом, заваливается, мотает головой и догоняет сам себя.
			local e = ease(t / 0.09) * (1 - ease((t - 0.75) / 0.5))
			o.pitch -= 0.3 * e * (0.75 + 0.25 * sin(t * 11))
			o.lift -= 0.07 * e
			o.slide += 0.16 * e
			o.roll += 0.2 * e * sin(t * 8.5) * h.dir
			o.neck += 0.25 * e * sin(t * 12)
			o.look += 0.55 * sin(t * 17) * ease((t - 0.25) / 0.15) * (1 - ease((t - 0.95) / 0.3))
			o.jaw += (-0.75 - o.jaw) * e
			o.ears -= 0.8 * e
		else
			local jerk = exp(-4 * t) * sin(math.min(pi, 11 * t)) * (if h.kind == 1 then 0.8 else 1)
			o.head += 0.75 * jerk
			o.neck += 0.5 * jerk
			o.look += 0.5 * jerk * h.dir
			o.tilt += 0.45 * jerk * h.dir
			o.chest += 0.22 * jerk
			o.chestY += 0.4 * jerk * h.dir
			o.pitch += 0.09 * jerk
			o.jaw -= 0.45 * jerk
			o.ears -= 0.7 * jerk
			if h.kind == 2 then
				-- В морду: трясёт головой, снег слетает.
				local shake = ease((t - 0.26) / 0.1) * (1 - ease((t - 0.62) / 0.24))
				o.look += 0.42 * shake * sin((t - 0.26) * 30)
				o.tilt += 0.2 * shake * sin((t - 0.26) * 30 + 0.8)
			end
		end
	end
end
-- Поправка к позе висит на звере всегда и сама ничего не меняет, пока он не получил.
local function hook(rig: Rig.Rig?, kicks: boolean)
	if rig and not rig.anim.tweak then
		local list: { Hurt } = {}
		hurts[rig] = list
		rig.anim.tweak = function(o: any, foot: any): number?
			if kicks and film then
				Hit.body(film, o)
			end
			sum(list, o, foot)
			Hop.pose(rig, o)
			Swap.pose(rig, o, foot)
			Pan.guard(rig, o, foot)
			Rush.pose(rig, o, foot)
			Trip.pose(rig, o, foot)
			Ammo.pose(rig, o, foot)
			Fate.pose(rig, o, foot)
			return nil
		end
	end
end
local function wound(rig: Rig.Rig, kind: number, dir: number)
	local list = hurts[rig]
	if list then
		if #list > 2 then
			table.remove(list, 1)
		end
		table.insert(list, { kind = kind, t = 0, dir = dir })
	end
end

-- Лепёшка снега на шкуре: держится, пока её не стряхнут.
local function splat(look: Ammo.Spec, rig: Rig.Rig, node: string, spot: Vector3, out: Vector3, size: number, life: number)
	local on = rig:node(node)
	for i = 1, 3 do
		local part = Man.lump(size * (0.7 + math.random() * 0.6), CFrame.identity)
		Ammo.paint(part, if i == 2 then look.second else look.main)
		local side = out:Cross(Vector3.yAxis)
		local p = spot + (if side.Magnitude > 0.1 then side.Unit else Vector3.xAxis) * (math.random() - 0.5) * size * 1.4 + V3(0, (math.random() - 0.5) * size * 1.2, 0)
		table.insert(splats, { part = part, rig = rig, node = node, rel = on:ToObjectSpace(CFrame.lookAt(p, p + out) * A(0, 0, math.random() * 6)), size = part.Size * V3(1, 1, 0.45), t = 0, life = life + i * 0.12 })
	end
	while #splats > 21 do
		Man.gone(splats[1].part)
		table.remove(splats, 1)
	end
end

-- Брызги летят вместе со зверем: он бежит быстрее снега, и всё, что осталось висеть над дорогой, он прошёл бы насквозь.
local function splash(look: Ammo.Spec, rig: Rig.Rig, p: Vector3, out: Vector3, k: number, count: number)
	local core = heart(rig).Position
	local side = out:Cross(Vector3.yAxis).Unit
	local up = side:Cross(out).Unit
	for i = 1, count + 5 do
		local cloud = i <= 5
		local a = i * 2.4 + math.random()
		local ring = side * math.cos(a) + up * sin(a)
		local size = k * (if cloud then 2.6 + math.random() * 1.6 else 0.5 + math.random() * 0.6)
		local part = Man.lump(size, CFrame.new(p))
		Ammo.paint(part, if i % 3 == 0 then look.second else look.main)
		part.Size = Vector3.one * 0.05
		table.insert(bits, {
			part = part, rig = rig, at = p - core + ring * k * (if cloud then 0.9 else 0.4), t = 0, size = size, cloud = cloud,
			v = if cloud then (ring * 7 + out * 3 + V3(0, 3, 0)) * k else (ring * (9 + math.random() * 9) + out * (6 + math.random() * 8) + V3(0, 9, 0)) * k,
			life = if cloud then 0.36 + math.random() * 0.14 else 0.6 + math.random() * 0.3,
		})
	end
	while #bits > 90 do
		Man.gone(bits[1].part)
		table.remove(bits, 1)
	end
end

-- Щепки и осколки от глыбы: мелкие, много, гаснут за 0,4 с.
local function shards(list: { any }, rig: Rig.Rig, p: Vector3, out: Vector3, k: number)
	local core = heart(rig).Position
	local side = out:Cross(Vector3.yAxis).Unit
	local up = side:Cross(out).Unit
	for i = 1, 72 do
		local chip = list[i % #list + 1]
		local a = i * 2.4 + math.random()
		local ring = side * math.cos(a) + up * sin(a)
		local part = Instance.new(if chip.glow then "WedgePart" else "Part") :: BasePart
		part.Anchored, part.CanCollide, part.CanTouch, part.CanQuery, part.CastShadow = true, false, false, false, false
		part.Material, part.Color = if chip.glow then Enum.Material.Neon else Enum.Material.SmoothPlastic, chip.color
		part.Size = Vector3.one * 0.05
		local own = Instance.new("Model") -- Man.gone убирает кусок вместе с его моделью
		own.Parent, part.Parent = Rig.root, own
		table.insert(bits, {
			part = part, rig = rig, at = p - core + ring * k * (0.5 + 1.5 * math.random()), t = 0, size = k * (0.6 + 0.8 * math.random()), cloud = false, form = chip.size,
			v = (ring * (18 + 36 * math.random()) + out * (5 + 14 * math.random()) + V3(0, 8, 0)) * k,
			life = 0.22 + 0.17 * math.random(),
		})
	end
end

-- Третья мишень подряд: сбился с шага.
local function reel(rig: Rig.Rig, dir: number)
	streak, cheer = 0, 1
	wound(rig, 5, dir)
	local floor = Path.frame(Guard.d, Guard.x, 1)
	Sound.voice(rig.id, "roar", nil, 0.9)
	Fx.shake(2)
	Fx.burst(floor, 24, { color = Color3.new(1, 1, 1), size = 7, life = 0.8, speed = 34, smoke = true })
end
-- То же от правил: каюр узнаёт о нём из ленты, друг увидел раньше.
function PairView.tripped(s: Sim.State)
	if PairView.active and PairView.drive and Guard.rig and not s.foe then
		reel(Guard.rig, 1)
	end
end
-- Бросок хранителя кончился.
function PairView.rushed(win: boolean, s: Sim.State, party: any)
	if not PairView.active then
		return
	end
	Rush.over(win, s, party)
	if win then
		cheer = 1.6
	else
		PairView.swerve(if s.x > Guard.x then 1 else -1)
	end
end
local ride: Sim.State? = nil -- заезд этого кадра
local third: (string) -> ()
local function strike(s: Shot, rig: Rig.Rig, p: Vector3)
	local out = (s.from - p).Unit
	local head = s.kind == 2
	local onHead = head and (s.wild or s.mark == Rush.HEAD)
	-- Вдали удар крупнее: снег должен быть виден поверх шкуры в полроста сарая.
	local near = 1 + clamp((s.from - p).Magnitude / 45, 0, 2)
	splash(s.spec, rig, p + out, out, (if head then 1.05 else 0.9) * near * clamp(rig.height / 24, 0.3, 1), if head then 11 else 8)
	local dir = if s.off:Dot(Path.frame(Guard.d).RightVector) > 0 then 1 else -1
	local soft = if Guard.lead > 60 then 0.7 else 1
	Sound.play(s.spec.sound, s.spec.pitch * (if head then 1 else 1.15), soft)
	if head then
		Sound.voice(rig.id, "pain", nil, 0.8)
	end
	wound(rig, if head and not onHead then 1 else s.kind, dir)
	if onHead then
		Ammo.hit(rig, dir)
	end
	splat(s.spec, rig, if head and onHead then s.spec.head else "Body", p, out, math.max(1.3, rig.height * 0.1), if head then 1.1 else 2.6)
	if not s.wild then
		landed += 1
		score += if PairView.drive then 0 else 1
		streak = if head then streak + 1 else 0
		if head and not PairView.drive then
			local won = Rush.struck()
			if won and ride then
				PairView.rushed(true, ride, nil)
			elseif streak >= Sim.DAZE and not Rush.left() then
				reel(rig, dir)
			end
		end
	end
	pulse = 1
end

local function fly(dt: number)
	for i = #shots, 1, -1 do
		local s = shots[i]
		s.t += dt
		local rig = target(s.wild)
		local p: Vector3
		local u = s.t / s.time
		local v0 = s.v
		if v0 then
			-- Промах: летит дальше и падает в снег.
			v0 -= V3(0, 70 * dt, 0)
			s.v = v0
			p = s.last + v0 * dt
			local floor = Path.frame(Path.near(p)).Position.Y
			if p.Y < floor + 0.4 or s.t > s.time + 1.5 then
				Fx.burst(CFrame.new(p.X, floor + 0.5, p.Z), 15, { color = s.spec.main, color2 = s.spec.second, size = 1.8, life = 0.55, speed = 18, smoke = true, gravity = 14 })
				Ammo.gone(s.thing)
				table.remove(shots, i)
				continue
			end
		elseif not rig then
			Ammo.gone(s.thing) -- зверь уже пойман или ушёл
			table.remove(shots, i)
			continue
		else
			local to = if s.spot then Path.frame(Guard.d) * s.spot elseif s.kind == 2 and s.wild then (rig:node(s.spec.head) * CFrame.new(s.spec.nose * rig.scale)).Position elseif s.mark then (Rush.place(rig, heart(rig).Position, s.mark)) else heart(rig).Position + s.off
			local v = math.min(1, u)
			p = s.from:Lerp(to, v) + V3(0, 4 * (1 + s.time * 3) * v * (1 - v), 0)
			if u >= 1 then
				if s.spot then -- долетел: что там сейчас, в то и попал
					local way = to - s.from
					local kind, hit, mark = trace(rig, s.from, way.Unit, soft())
					local deep = hit and (hit - s.from).Magnitude - way.Magnitude
					s.kind = if deep and math.abs(deep) < 0.5 * rig.height then kind else 0
					s.mark = mark
					if hit and s.kind > 0 then
						p, s.off = hit, hit - heart(rig).Position
					end
				end
				if s.kind == 0 then
					local go = (p - s.last) / math.max(dt, 1 / 240)
					s.v = if go.Magnitude > 220 then go.Unit * 220 else go
				else
					strike(s, rig, p)
					if not PairView.drive then
						Net.Send("Pair.Hit", s.kind)
					end
					Ammo.gone(s.thing)
					table.remove(shots, i)
					continue
				end
			end
		end
		s.last = p
		Ammo.put(s.thing, CFrame.new(p) * A(s.spin.X * s.t, s.spin.Y * s.t, 0), 1)
	end
	for i = #bits, 1, -1 do
		local b = bits[i]
		b.t += dt
		local u = b.t / b.life
		if u >= 1 or not b.rig.model.Parent then
			Man.gone(b.part)
			table.remove(bits, i)
			continue
		end
		if b.cloud then
			b.v *= math.exp(-dt * 5)
			b.part.Size = Vector3.one * b.size * (0.45 + 0.55 * ease(u * 2.4))
			b.part.Transparency = 0.1 + 0.9 * ease((u - 0.25) / 0.75)
		else
			b.v -= V3(0, 62 * dt, 0)
			b.part.Size = (b.form or Vector3.one) * b.size * (1 - 0.8 * ease((u - 0.6) / 0.4))
		end
		b.at += b.v * dt
		b.part.CFrame = CFrame.new(heart(b.rig).Position + b.at) * A(b.t * 9 + i, b.t * 7, 0)
	end
	for i = #splats, 1, -1 do
		local s = splats[i]
		s.t += dt
		if s.t > s.life or not s.rig.model.Parent then
			Man.gone(s.part)
			table.remove(splats, i)
		else
			s.part.Size = s.size * math.max(0.05, ease(s.t / 0.07))
			s.part.CFrame = s.rig:node(s.node) * s.rel
		end
	end
	for rig, list in hurts do
		if not rig.model.Parent then
			hurts[rig] = nil
			continue
		end
		for i = #list, 1, -1 do
			list[i].t += dt
			if list[i].t > STAGGER then
				table.remove(list, i)
			end
		end
	end
end

---------------------------------------------------------------------------
-- Позы в санях
---------------------------------------------------------------------------
-- Поправка посадки друга у этих саней (Seats). Позы с горячим яйцом сняты без неё: пока он встаёт к яйцу, она уходит.
local function fit(party: any): { number }
	local k, out = 1 - Egg.sunk(), {}
	for i, v in party.fit.pal do
		out[i] = v * k
	end
	return out
end
-- f: она же.
local function fitted(f: { number }, pose: Film.Flat): Film.Flat
	for i = 1, 2 do
		pose[i] += f[3]
		pose[i + 2] += f[4]
		pose[i + 4] += f[5]
		pose[i + 6] += f[6]
		pose[i + 8] += f[7]
	end
	return pose
end
local function rest(party: any): Film.Flat
	return fitted(fit(party), Film.flat({ hip = { 1.45, 1.35 }, knee = { 1.2, 1.05 }, arm = { 0.8 + 0.06 * sin(clock * 2.9), 1.25 + 0.06 * sin(clock * 2.3 + 2) }, folds = { 0.7 + 0.08 * sin(clock * 2.3), 1.35 }, wide = { 0.2, 0.3 }, lean = 0.05 * sin(clock * 2.1), neck = 0.07 * sin(clock * 2.1 + 1), twist = -0.12 + 0.05 * sin(clock * 1.7) }))
end
local function want(s: Sim.State, party: any): Film.Flat
	local drop: number? = party.drop
	local p = rest(party)
	local f = fit(party)
	if Hop.empty() then
		-- Каюр спрыгнул, сани несут дальше: машет руками и ногами.
		return Kit.flail(clock, 0.8)
	elseif Guard.halt then
		Guard.halt.pair = true
		return Film.flat(Halt.pal(Guard.halt, clock))
	elseif dodge > 0.1 then
		-- Поймали: сжался у спины каюра, руки над головой.
		local shake = 0.05 * sin(clock * 34)
		return Film.flat({ hip = { 1.9, 1.8 }, knee = { 2.1, 2.0 }, arm = { 2.35 + shake, 2.35 - shake }, folds = { 1.5, 1.5 }, wide = { -0.25, -0.25 }, lean = 0.75, neck = -0.4 })
	elseif s.duck > 0 then
		-- Пригнулся вместе с каюром: голова в колени, левая на затылке, правая прячет снаряд у бедра.
		return Film.flat({ hip = { 2.0, 1.9 }, knee = { 2.1, 2.0 }, arm = { 2.25, 0.35 }, folds = { 2.2, 1.0 }, wide = { 0.35, 0.45 }, lean = 1.55, neck = -0.35 })
	elseif Giants.near(0.45) then
		-- Великан бросился над санями: вжал голову в плечи и накрыл её руками.
		local shake = 0.05 * sin(clock * 34)
		return Film.flat({ hip = { 1.9, 1.8 }, knee = { 2.1, 2.0 }, arm = { 2.3 + shake, 2.3 - shake }, folds = { 1.55, 1.55 }, wide = { -0.2, -0.2 }, lean = 0.85, neck = -0.5 })
	elseif party.grab and party.grab.u > 0.1 and party.grab.u < AskEgg.GONE then
		-- Каюр поймал счастливое яйцо и перекидывает его назад (AskEgg): оглянулся, протянул руки, поймал и обнял.
		local u: number = party.grab.u
		if u < AskEgg.THROW - 0.35 then
			local w = 0.12 * sin(clock * 13)
			return fitted(f, Film.flat({ hip = { 1.45, 1.35 }, knee = { 1.2, 1.05 }, arm = { 1.0 + w, 1.0 - w }, folds = { 1.3, 1.3 }, wide = { 0.35, 0.35 }, lean = 0.05, neck = 0.25, turn = 1.0 * party.grab.side, twist = 0.35 * party.grab.side }))
		elseif u < AskEgg.LAND then
			return fitted(f, Film.flat({ hip = { 1.45, 1.35 }, knee = { 1.2, 1.05 }, arm = { 2.5, 2.5 }, folds = { 0.25, 0.25 }, wide = { 0.35, 0.35 }, lean = -0.05, neck = 0.4 }))
		end
		local pat = 0.18 * sin(clock * 11) * clamp((u - AskEgg.LAND - 0.5) / 0.3, 0, 1)
		return fitted(f, Film.flat({ hip = { 1.45, 1.35 }, knee = { 0.9, 0.8 }, arm = { 1.35, 1.35 + pat }, folds = { 0.75, 0.6 }, wide = { 0.55, 0.55 }, lean = 0.12, neck = 0.1, turn = 0.25 * sin(clock * 2.3) }))
	elseif party.prize and party.prize > -0.24 and party.prize < 2.6 then
		-- Сундук падает у него перед носом (AskView). Накрыл голову, на ударе вздрогнул всем телом, потом загребает золото и подбрасывает над собой.
		local u: number = party.prize
		if u < 0.34 then
			local jolt = 0.12 * sin(clock * 40) * clamp(1 - math.abs(u) / 0.3, 0, 1)
			return Film.flat({ hip = { 1.95, 1.85 }, knee = { 2.0, 1.9 }, arm = { 2.3 + jolt, 2.3 - jolt }, folds = { 1.6, 1.6 }, wide = { -0.15, -0.15 }, lean = 1.05, neck = -0.45 })
		elseif u < 0.62 then -- выглянул из-под рук
			return Film.flat({ hip = { 1.5, 1.4 }, knee = { 1.2, 1.05 }, arm = { 1.9, 2.1 }, folds = { 1.5, 1.6 }, wide = { 0.5, 0.5 }, lean = 0.25, neck = 0.15, turn = 0.2 })
		end
		local q = (u - 0.62) % 0.95
		if u < 0.62 + 2 * 0.95 and q < 0.36 then -- руки в горку
			return fitted(f, Film.flat({ hip = { 1.5, 1.4 }, knee = { 1.2, 1.05 }, arm = { 0.75, 0.85 }, folds = { 0.35, 0.3 }, wide = { 0.3, 0.3 }, lean = 0.6, neck = -0.1 }))
		elseif u < 0.62 + 2 * 0.95 and q < 0.8 then -- вверх, голова за монетами
			return Film.flat({ hip = { 1.4, 1.3 }, knee = { 1.0, 0.85 }, arm = { 2.55, 2.75 }, folds = { 0.15, 0.2 }, wide = { 0.7, 0.6 }, lean = -0.22, neck = 0.4 })
		end
	elseif party.nibble and party.nibble.t < 1.9 or party.nibble and party.nibble.hic and party.nibble.hic < 0.75 then
		-- Малинник (AskWood): ягода летит к нему. Протянул руки, поймал, съел. В самом конце икнул и прикрыл рот.
		local n: any = party.nibble
		local hic: number? = n.hic
		if hic and hic < 0.22 then
			return fitted(f, Film.flat({ hip = { 1.6, 1.5 }, knee = { 1.0, 0.85 }, arm = { 0.6, 0.7 }, folds = { 0.6, 0.6 }, wide = { 0.8, 0.8 }, lean = -0.16, neck = 0.4 }))
		elseif hic then
			return fitted(f, Film.flat({ hip = { 1.45, 1.35 }, knee = { 1.2, 1.05 }, arm = { 0.75, 2.05 }, folds = { 0.8, 2.15 }, wide = { 0.3, -0.25 }, lean = 0.16, neck = -0.1 }))
		elseif n.t < 0.02 then
			local w = 0.1 * sin(clock * 15)
			return fitted(f, Film.flat({ hip = { 1.45, 1.35 }, knee = { 1.2, 1.05 }, arm = { 2.2 + w, 2.3 - w }, folds = { 0.35, 0.35 }, wide = { 0.35, 0.35 }, lean = -0.1, neck = 0.4, turn = 0.35 * n.side }))
		elseif n.t < 0.5 then
			return fitted(f, Film.flat({ hip = { 1.45, 1.35 }, knee = { 1.2, 1.05 }, arm = { 1.45, 1.5 }, folds = { 1.2, 1.2 }, wide = { -0.1, -0.1 }, lean = 0.12, neck = -0.15 }))
		elseif n.t < 1.15 then
			local w = 0.12 * sin(clock * 22)
			return fitted(f, Film.flat({ hip = { 1.45, 1.35 }, knee = { 1.2, 1.05 }, arm = { 1.75, 1.8 }, folds = { 2.05 + w, 2.1 - w }, wide = { -0.2, -0.2 }, lean = 0.1, neck = 0.05 + w }))
		end
		return fitted(f, Film.flat({ hip = { 1.45, 1.35 }, knee = { 1.0, 0.85 }, arm = { 1.0, 2.6 }, folds = { 0.5, 0.35 }, wide = { 0.4, 0.45 }, lean = -0.08, neck = 0.2 }))
	elseif party.heave and not party.heave.after and party.heave.pull > 0.3 then
		-- Сани тащит боком: упёрся ногами и держится за задний борт, смотрит на кусты.
		local tug = 0.1 * sin(clock * 12)
		return fitted(f, Film.flat({ hip = { 1.35 + tug, 1.25 + tug }, knee = { 0.8, 0.7 }, arm = { -0.45 - f[5], -0.35 - f[5] }, folds = { 0.35 - f[6], 0.35 - f[6] }, wide = { 0.4, 0.4 }, lean = -0.15 + f[8] + tug, neck = 0.1, turn = 0.6 * party.heave.side }))
	elseif s.slow > 0.45 then
		-- Врезались: мотает, держится за воздух.
		local w = clock * 14
		return Film.flat({ hip = { 1.5 + 0.3 * sin(w), 1.4 - 0.3 * sin(w) }, knee = { 0.9, 0.9 }, arm = { 1.6 + 0.6 * sin(w), 1.6 - 0.6 * sin(w) }, folds = { 0.4, 0.4 }, wide = { 0.9, 0.9 }, lean = 0.35 * sin(w * 0.7), neck = -0.2 })
	elseif drop and drop > -0.5 and drop < 1.9 then
		-- Обрыв. Сидит спиной вперёд и края не видел: вцепился, потом его поднимает над санями, ноги выше головы, внизу складывает пополам.
		local w = clock * 14
		if drop < 0.04 then
			return fitted(f, Film.flat({ hip = { 1.3, 1.2 }, knee = { 0.82, 0.72 }, arm = { -0.45 - f[5], -0.35 - f[5] }, folds = { 0.3 - f[6], 0.3 - f[6] }, wide = { 0.4, 0.4 }, lean = -0.3 + f[8], neck = 0.3 }))
		elseif drop < 0.82 then
			return Film.flat({ hip = { 1.9 + 0.35 * sin(w), 1.75 - 0.35 * sin(w) }, knee = { 0.45 + 0.35 * sin(w + 1), 0.45 - 0.35 * sin(w + 1) }, arm = { 2.5 + 0.4 * sin(w * 1.2), 2.5 - 0.4 * sin(w * 1.2) }, folds = { 0.3, 0.3 }, wide = { 0.75, 0.75 }, lean = 0.12, neck = 0.2, turn = 0.3 * sin(w * 0.4) })
		elseif drop < 1 then
			return Film.flat({ hip = { 1.7, 1.6 }, knee = { 0.9, 0.8 }, arm = { 1.2, 1.3 }, folds = { 0.6, 0.6 }, wide = { 0.7, 0.7 }, lean = 0.1, neck = 0.1 })
		end
		return fitted(f, Film.flat({ hip = { 1.95, 1.85 }, knee = { 1.5, 1.4 }, arm = { 0.9, 1.1 }, folds = { 1.1, 1.0 }, wide = { 0.5, 0.5 }, lean = 0.95, neck = -0.4 }))
	elseif party.climb > 0.05 then
		-- В гору его тянет вниз с саней: упёрся ногами и держится за борт сзади.
		local tug = 0.12 * sin(clock * 11) * party.climb
		return fitted(f, Film.flat({ hip = { 1.3 + 0.5 * tug, 1.2 + 0.5 * tug }, knee = { 0.77, 0.67 }, arm = { -0.5 - f[5], -0.4 - f[5] }, folds = { 0.35 - f[6], 0.35 - f[6] }, wide = { 0.35, 0.35 }, lean = -0.21 + f[8] + tug, neck = -0.15 }))
	elseif s.y > 0.8 then
		return Film.flat({ hip = { 1.7, 1.55 }, knee = { 0.6, 0.5 }, arm = { 2.3, 2.45 }, folds = { 0.25, 0.25 }, wide = { 0.65, 0.65 }, lean = -0.15, neck = 0.2 })
	elseif cheer > 0 or party.yay > 0.35 and party.yay < 1.6 then
		local up = 0.3 * sin(clock * 15)
		return Film.flat({ hip = { 1.45, 1.35 }, knee = { 1.2, 1.05 }, arm = { 2.7 + up, 2.7 - up }, folds = { 0.35, 0.35 }, wide = { 0.35, 0.35 }, lean = -0.12, neck = 0.2 })
	elseif s.nitro > 0 then
		p[5], p[7], p[9], p[11], p[12] = 0.4, 0.2, 0.55, 0.3, -0.12
	end
	return p
end

local function pose(dt: number, s: Sim.State, party: any, phase: string)
	local d = pal
	if not d then
		return
	end
	local h = math.min(dt, 1 / 30)
	local goal = want(s, party)
	for i, g in goal do
		local a, v = at[i] or g, speed[i] or 0
		v += ((g - a) * 13 * 13 - v * 13 * 1.35) * h
		speed[i], at[i] = v, a + v * h
	end
	local own: number = 1 - (party.own or 1) -- ловит хранитель: см. Sway.driver
	local seat = party:hindFrame() * CFrame.new(0, -own * party.fit.pal[1], -own * party.fit.pal[2])
	local f = film
	if f and Film.pal(f, d, party, at) then
		yLag, facing, turnV = seat.Position.Y, 0, 0
		return
	end
	-- Разворот к дикому зверю и обратно, с подскоком.
	local to = if prey and phase == "ride" and dodge < 0.1 and not Egg.busy() then pi else 0
	turnV += ((to - facing) * 81 - turnV * 15) * h
	facing += turnV * h
	local hop = 0.7 * sin(facing) ^ 2
	-- На кочках и в прыжке тело отстаёт от саней.
	yLag += (seat.Position.Y - yLag) * (1 - exp(-dt * 16))
	tossed += clamp(Egg.loose() - tossed, -dt * 7, dt * 7)
	local loose = clamp(0.4 * (yLag - seat.Position.Y), -0.05, tossed) -- вниз не проваливается: под ним сиденье
	-- Рывок саней кидает его наружу, потом он качается обратно: чем сильнее, тем шире руки.
	-- Крутой поворот: его мягко клонит наружу, он держится за сиденье двумя руками. На перегибе переваливается на другую сторону.
	local slide = Skid.chase(sway.late, if dodge < 0.1 and phase == "ride" and not Hop.empty() then party.slide or 0 else 0, 14, dt)
	local grip = ease(math.abs(party.turning.x) * (if dodge < 0.1 and phase == "ride" then 1 else 0))
	local roll = clamp(Sway.step(sway, dt, s.vx, 0.03 * (1 - 0.6 * grip), 8.5, 0.26 + 0.4 * grip, -0.19 * slide), -0.75, 0.75)
	local back = seat * A(0, pi, 0) * CFrame.new(0, -0.9 * dodge, 1.8 * dodge)
	local root = CFrame.new(back.Position) * seat.Rotation * CFrame.new(-0.3 * clamp(slide, -1, 1), loose + hop + 0.06 * math.abs(slide) + Sway.float(party.drop) * 0.9, 0) * A(0, pi + facing, 0) * A(0, 0, roll * math.cos(facing))
	local now = table.clone(at)
	if dodge < 0.1 and phase == "ride" then
		-- Рука с той стороны, куда падает, ищет опору в воздухе, другая вцепилась в сани. Голова остаётся ровно.
		local k = clamp(roll * math.cos(facing) / 0.38, -1, 1)
		local far, near = if k > 0 then 1 else 0, if k > 0 then 0 else 1 -- сидит спиной вперёд: влево по ходу валится на правую руку
		local e = ease(math.abs(k)) * (1 - grip)
		now[5 + far] += (2.1 - now[5 + far]) * 0.8 * e
		now[9 + far] += (1.3 - now[9 + far]) * e
		now[7 + far] += (0.25 - now[7 + far]) * e
		now[5 + near] += (0.35 - now[5 + near]) * e
		now[9 + near] += (0.45 - now[9 + near]) * e
		now[1 + far] += 0.35 * e
		now[3 + far] -= 0.5 * e
		now[14] += 0.25 * k * (1 - grip)
		if grip > 0.001 and s.duck <= 0 and s.y < 0.8 then
			-- Обе руки на сиденье за спиной, плечи отстают от таза, голова держится ровнее тела и смотрит туда, где ватрушка.
			local f = fit(party)
			for i, value in { [5] = -0.42 - f[5], [6] = -0.36 - f[5], [7] = 0.32 - f[6], [8] = 0.32 - f[6], [9] = 0.38, [10] = 0.38 } do
				now[i] += (value - now[i]) * grip
			end
			now[11] += -0.08 * grip
			now[13] += 0.35 * slide * grip
			now[14] += 0.12 * slide * grip
		end
	end
	local out = slip
	if out then
		if Sway.pal(out, d, dt, party, now, root) then
			return
		end
		slip, sway.a, sway.v = nil, 0, 0
	end
	-- Горячее яйцо: руки и тело ведёт EggRide. Отпустил: дальше с той же позы.
	Egg.crew(mate)
	Egg.sit(dt, s, party, root)
	if (phase == "ride" and dodge < 0.1 or Egg.clings()) and Egg.pal(d, dt, s, party, now, root) then
		toss, shiver, hot = nil, -1, true
		return
	elseif hot then
		hot = false
		at, speed = Egg.last() or at, {}
		now = table.clone(at)
	end
	if not PairView.drive and aim and not prey then
		-- Корпус и голова идут за прицелом.
		local view = Env.view()
		local x = clamp((aim.X / view.X - 0.5) * 2, -1, 1)
		now[14] -= 0.3 * x
		now[13] -= 0.75 * x
		now[12] += 0.35 * clamp((0.55 - aim.Y / view.Y) * 2, -0.5, 1)
	end
	if not d.knees then -- прямая рука R6 рядом с метлой, а не в ней
		now[6] += 0.3
		root *= CFrame.new(-0.15, 0, 0)
	end
	if Pan.pose(d, dt, now, root, party, s) then
		toss = nil
		return
	end
	Film.put(d, now, nil, root)
	local t = toss
	if t then
		t.t += dt
		if not Move.pose(d, "toss", t.t, 0) then
			toss = nil
		end
	elseif shiver >= 0 then
		shiver += dt
		if not Move.pose(d, "shiver", shiver, 0) then
			shiver = -1
		end
	end
end

-- Каюр: рулит, оглядывается, пригибается на рывке.
local function steer(dt: number, s: Sim.State, party: any, phase: string)
	local r = mate
	if r and not Hop.empty() then
		local egg, way = Egg.glance()
		local out = math.max(Sway.out(slip), Hop.glance())
		Sway.driver(r, lurch, dt, s, party, { pose = if film and film.t < film.over then Film.driver(film) else Halt.driver(Guard.halt) or Pan.driver(), at = Halt.seat(Guard.halt), hug = dodge, cheer = cheer > 0 or Egg.joy(), calm = phase == "gate", low = Giants.near(0.45), back = out, peek = if out > 0 then 0 else egg, side = if slip then slip.side elseif egg > 0 then way else 1 })
	end
end
-- Сани рванули два раза подряд: друга выбросило за борт. side: с какой стороны.
function PairView.swerve(side: number)
	if PairView.active and pal and not film and not Hop.on() and not Pan.on() and not Swap.on() and dodge < 0.1 then
		slip = Sway.slip(side)
		toss = nil
		Fx.shake(if PairView.drive then 1.2 else 2.6)
	end
end

-- Снежок в руке: лепится за остаток паузы.
local function hold(dt: number)
	local d = pal
	local up = d ~= nil and not slip and not Egg.busy() and not Hop.on() and not Pan.on() and not Swap.busy() and not (film and film.t < film.down + Film.SIT) and dodge < 0.1
	local t = toss
	if t and not t.gone and d and t.t >= Rules.WIND then
		local hand = Move.hand(d.model)
		if hand then
			release(t, hand)
		else
			t.gone = true
		end
	end
	full = if not up then 0 elseif t and t.t < 0.42 then (if t.gone then 0 else full) else math.min(1, full + dt / 0.16)
	if full > 0 and d then
		if ball and held2 ~= spec then
			Ammo.gone(ball) -- въехали в другой мир
			ball = nil
		end
		local b = ball or Ammo.make(spec.id, spec.size)
		ball, held2 = b, spec
		local hand = Move.hand(d.model)
		if hand then
			Ammo.put(b, CFrame.new(hand) * d.root.CFrame.Rotation, ease(full))
		end
	elseif ball then
		Ammo.gone(ball)
		ball = nil
	end
end
-- Рука сдвинулась после общей позы (метель): снежок остаётся в ней.
function PairView.carry()
	local hand = ball and pal and Move.hand(pal.model)
	if hand then
		Ammo.put(ball :: Ammo.Thing, CFrame.new(hand) * (pal :: Double.Double).root.CFrame.Rotation, ease(full))
	end
end

---------------------------------------------------------------------------
-- Камера пассажира
---------------------------------------------------------------------------
local eyeX, eyeY = 0, 0 -- место саней, сглаженное
local yaw, yawV, tilt, tiltV = 0, 0, 0, 0 -- куда смотрит: 0 назад, pi вперёд
local lens = 72
local join: { t: number, span: number, from: CFrame, fov: number, lens: number, v: Vector3? }? = nil
local fresh = true
local function near(a: number): number
	return (a + pi) % (2 * pi) - pi
end
-- Камера пришла из сцены: дальше плавно садится на своё место. base: где сейчас сани.
function PairView.join(span: number, base: CFrame)
	local cam = Env.camera()
	join = { t = 0, span = span, from = base:ToObjectSpace(cam.CFrame), fov = cam.FieldOfView, lens = cam.FieldOfView }
	fresh = true
end
-- То же после смены мест: камера не останавливается на стыке, а сани на скате клюют носом без неё.
function PairView.glide(span: number, s: Sim.State)
	local eye = Swap.eye
	if eye then
		join = { t = 0, span = span, from = eye.at, fov = Env.camera().FieldOfView, lens = eye.lens, v = eye.v }
		fresh = true
	else
		PairView.join(span, Path.frame(s.d, s.x, 0))
	end
end
local function shoulder(dt: number, s: Sim.State, party: any): (CFrame, number)
	local seat = party.hind
	local follow = if fresh then 1 else 1 - exp(-dt * 8)
	party.soft = 0.25
	eyeX += (s.x - eyeX) * follow
	eyeY += (s.y - eyeY) * (if fresh then 1 else 1 - exp(-dt * 14))
	local base = Path.frame(s.d, eyeX, eyeY)
	-- За бортом камеру утягивает следом: она съезжает к снегу и кренится, но зверя держит в кадре.
	local drop = Sway.out(slip)
	local gone = drop * (if slip then slip.side else 0)
	local pivot = base * V3(2.6 * gone, seat.Y - 1.8 * drop, seat.Z)
	local rig = target(prey ~= nil)
	-- Смотрит на зверя. Вдали объектив длиннее, иначе в него не прицелиться.
	local subject = if rig then heart(rig).Position else base * V3(0, 9, 60)
	local e = (1 - math.cos(yaw)) / 2
	local eye = pivot + base:VectorToWorldSpace(A(0, yaw, 0) * V3(-4.2, 5.4 + 4.6 * e, -(9.5 + 5.5 * e) * 0.727 / math.tan(math.rad(math.min(lens, 72)) / 2)))
	local far = (subject - eye).Magnitude
	local rel = base:VectorToObjectSpace(subject - eye)
	local close = clamp((60 - far) / 40, 0, 1)
	local wantYaw = math.atan2(rel.X, rel.Z) * (if prey then 1 else 0.8) + (if prey then 0 else 0.07 * (1 - close))
	local wantTilt = math.atan2(rel.Y, V2(rel.X, rel.Z).Magnitude) * (if prey or Guard.act then 1 else 0.72 + 0.26 * close) + (if prey then -0.06 else 0.03)
	if prey then
		wantYaw %= 2 * pi -- вперёд всегда через один и тот же бок
	end
	if fresh then
		yaw, tilt, yawV, tiltV = if prey then wantYaw else near(wantYaw), wantTilt, 0, 0
	end
	local h = math.min(dt, 1 / 30)
	yawV += ((wantYaw - yaw) * 49 - yawV * 14) * h
	yaw += yawV * h
	tiltV += ((wantTilt - tilt) * 49 - tiltV * 14) * h
	tilt += tiltV * h
	local zoom = if prey then 60 else clamp(math.deg(2 * math.atan((if rig then rig.height else 30) * 1.15 / math.max(far, 1))), 56, 72)
	if s.nitro > 0 then
		zoom += 8
	end
	lens += (zoom - lens) * (if fresh then 1 else 1 - exp(-dt * 4))
	fresh = false
	local dir = base:VectorToWorldSpace(A(0, yaw, 0) * A(-tilt, 0, 0) * V3(0, 0, 1))
	return CFrame.lookAt(eye, eye + dir) * A(0, 0, s.vx / 1500 + 0.2 * gone + 0.03 * drop * sin(clock * 13)), lens
end

-- Пролёт от сцены к месту: камера обходит сани по дуге и не выпускает их из кадра. Пока друг барахтается, начало едет вместе с ними.
local function arc(dt: number, s: Sim.State, party: any, view: CFrame, fov: number): (CFrame, number)
	local j = join
	if not j then
		return view * CFrame.identity:Lerp(Fx.shakeOffset(dt), 0.4), fov -- он целится: тряска мешает
	end
	j.t += dt
	local k = ease(j.t / j.span)
	local v = j.v
	local base = if v then Swap.level(Path.frame(s.d, s.x, s.y)) else Path.frame(s.d, s.x, 0)
	if film then
		local now, lensNow = Film.view(film)
		j.from, j.fov = film.home:ToObjectSpace(now), lensNow
	end
	local from, to = j.from, base:ToObjectSpace(view)
	if v then
		from += v * ((1 - exp(-4 * j.t)) / 4)
	end
	local mid = V3(0, 0, 3)
	local a, b = from.Position - mid, to.Position - mid
	local ra, rb = V2(a.X, a.Z).Magnitude, V2(b.X, b.Z).Magnitude
	local wa = math.atan2(a.X, a.Z)
	local turn = wa + near(math.atan2(b.X, b.Z) - wa) * k
	local r = ra + (rb - ra) * k
	local eye = mid + V3(sin(turn) * r, a.Y + (b.Y - a.Y) * k, math.cos(turn) * r)
	-- Сани несутся вниз по скату, а позади них дорога выше: под неё камера не проваливается.
	local spot = base * eye
	local floor = Path.frame(Path.near(spot)).Position.Y + 3
	eye += base:VectorToObjectSpace(V3(0, math.max(0, floor - spot.Y), 0))
	local sled = (V3(0, 6, 3) - eye).Unit
	local look = from.LookVector
	if v and Swap.eye and not PairView.drive then
		look, j.fov = Swap.frame(base * eye, party.frame * Swap.eye.aim, j.lens, 1) -- хранитель после касания остаётся в кадре
		look = base:VectorToObjectSpace(look)
	end
	look = if v then look:Lerp(to.LookVector, k) else from.LookVector:Lerp(sled, ease(2 * k)):Lerp(to.LookVector, ease(2 * k - 1))
	if j.t >= j.span then
		join = nil
	end
	return base * CFrame.lookAt(eye, eye + look) * Fx.shakeOffset(dt), j.fov + (fov - j.fov) * k
end

-- Кадр заезда вдвоём. Ничего не возвращает там, где работает обычная камера: у каюра в пути и в сценах поимки и спасения.
function PairView.view(dt: number, s: Sim.State, party: any, phase: string): (CFrame?, number)
	if not PairView.active then
		return nil, 0
	end
	local f = film
	if TowStart.on then -- своя сцена и своя камера (PairView.back)
		return nil, 0
	elseif f and phase == "start" then
		local view, fov = Film.view(f)
		return view * Fx.shakeOffset(dt), fov
	elseif PairView.drive or phase ~= "ride" then
		return nil, 0
	end
	local at, lensNow = shoulder(dt, s, party)
	at, lensNow = Pan.view(dt, at, lensNow, s, party)
	local eye, lens = arc(dt, s, party, Egg.view(dt, s, party, at, lensNow))
	return Tube.show(dt, eye, party.frame), lens
end
-- Каюр: обычная камера заезда, к которой подводит тот же пролёт.
function PairView.back(dt: number, s: Sim.State, party: any, view: CFrame, fov: number): (CFrame, number)
	if TowStart.on then
		join = nil
		return TowStart.view(dt, view, fov)
	elseif join and PairView.drive then
		return arc(dt, s, party, view, fov)
	elseif PairView.drive then
		view, fov = Pan.back(dt, view, fov, s)
		return Egg.view(dt, s, party, view, fov)
	end
	return view, fov
end

---------------------------------------------------------------------------
-- Начало и конец
---------------------------------------------------------------------------
function PairView.begin(new: Info, s: Sim.State, party: any)
	PairView.finish()
	local tail = new.rear ~= nil
	local drive = new.drive or tail
	info, PairView.active, PairView.drive, PairView.tail, PairView.mine, PairView.loan = new, true, drive, tail, new.drive, false
	Hud.aft, score = not new.drive, 0
	PairView.reel = PairTape.new()
	streak = 0
	started, waited, landed, ready, full, shiver, cheer, dodge, clock = 0, 0, 0, 0, 0, -1, 0, 0, 0
	slip, lurch, sway = nil, Sway.body(), Sway.body()
	at, speed, yLag, facing, turnV, prey, aim, held, over = {}, {}, 0, 0, 0, nil, nil, false, 0
	film = Film.new(s, party)
	TrackView.open(s.d - 80, s.d + 2) -- монеты за санями лезли бы в объектив
	hook(Guard.rig, true)
	for _, z in Zones.list do
		Rig.warm(Ammo.of(z.guard).id) -- снаряды всех миров грузятся, пока идёт сцена посадки
	end
	pal = Double.cast(if new.drive then charOf(new.id) elseif new.rear then charOf(new.rear) else nil)
	mate = DuelRider.new(if new.drive then nil else charOf(new.id))
	Pan.begin((party.sled :: Rig.Rig).id)
	Guard.center = not drive
	TrackView.keep = not drive
	if new.tow then
		Tube.begin(charOf(new.tow.id), tail, s, film)
		TrackView.tow = true
	end
	yaw, join, fresh, hot = 0, nil, true, false
	if new.egg then
		Egg.begin(new.egg, drive, s, party, if tail then 3 elseif new.drive then 1 else 2)
	end
	sheet.Visible = not drive
	ring.Visible, throwing.frame.Visible, off.frame.Visible, lasso.frame.Visible = false, false, false, false
	if not new.drive then
		park(true)
		local most = Zones.list[Zones.indexAt(if State.data then State.data.best else 0)].coin
		local mult = if State.data then State.data.coinMult else 1
		-- Табло пассажира: его доля, как её посчитает сервер.
		Hud.share = function(far: number): number
			return Sim.road(s, far, most) * Rules.share(if tail then Tube.count // Tow.SHARE else score) * mult
		end
	end
end
function PairView.finish()
	if not PairView.active then
		return
	end
	PairView.active = false
	Swap.clear()
	Hud.aft = false
	local rear = if info then info.rear else nil
	for _, id in { PairView.id() or 0, rear or 0 } do
		local char = charOf(id)
		if char then
			Sway.hide(0, char)
		end
	end
	Tube.finish()
	if pal then
		Double.destroy(pal)
	end
	if mate then
		DuelRider.destroy(mate)
	end
	pal, mate, film, toss, join, prey, info, slip = nil, nil, nil, nil, nil, nil, nil, nil
	for _, s in shots do
		Ammo.gone(s.thing)
	end
	for _, s in splats do
		Man.gone(s.part)
	end
	for _, b in bits do
		Man.gone(b.part)
	end
	if ball then
		Ammo.gone(ball)
		ball = nil
	end
	Egg.finish()
	table.clear(shots)
	table.clear(splats)
	table.clear(bits)
	table.clear(hurts)
	Ammo.clear()
	Pan.finish()
	Rush.clear()
	Trip.clear()
	table.clear(cues)
	PairView.offer(false)
	hope(-1)
	sheet.Visible = false
	Hud.share = nil
	Hit.over()
	Guard.stand, Guard.center, TrackView.keep, TrackView.tow, PairView.tail = nil, false, false, false, false
	UserInputService.MouseIconEnabled = true
	Sway.hide(0)
	park(false)
end
-- Горячее яйцо: события правил и ход времени в его сценах.
function PairView.egg(kind: string, value: any, s: Sim.State, party: any)
	if PairView.active then
		Egg.event(kind, value, s, party)
	end
end
function PairView.slow(): number
	return if PairView.active then Egg.slow() else 1
end
-- Никакой сцены на санях: можно прятаться от метели.
function PairView.still(): boolean
	return not PairView.active or film == nil and slip == nil and toss == nil and prey == nil and cheer <= 0 and dodge < 0.05 and not Swap.busy() and not Egg.busy() and not Pan.on() and not Hop.on() and not Dive.on()
end
function PairView.friend(): Double.Double?
	return pal
end
-- Руль перешёл: кто сидел спереди, тот теперь сзади. Дублёры те же, позы их уже ведёт сцена (Swap).
function PairView.turn()
	local front, back = mate, pal
	mate, pal = if back then DuelRider.of(back) else nil, if front then front.d else nil
	PairView.drive = not PairView.drive
	Egg.turn(PairView.drive)
	at, speed, yLag, facing, turnV, toss, slip, aim, held = {}, {}, 0, 0, 0, nil, nil, nil, false
	lurch, sway, ready, full, fresh = Sway.body(), Sway.body(), 0.4, 0, true
	table.clear(cues)
	local aft = not PairView.drive
	Hud.aft, Guard.center, TrackView.keep = aft, aft, aft
	sheet.Visible = aft
	ring.Visible, throwing.frame.Visible, off.frame.Visible, lasso.frame.Visible = false, false, false, false
	hope(-1)
	if not aft then
		park(false)
		UserInputService.MouseIconEnabled = true
	end
end
-- Сцена кончилась: пружины поз продолжают с того, на чём она остановилась.
function PairView.settle(front: Film.Flat, back: Film.Flat?)
	if back then
		at, speed = table.clone(back), {}
	end
	local r = mate
	if r then
		local f = front
		r.at = { hip = (f[1] + f[2]) / 2, knee = (f[3] + f[4]) / 2, arm = (f[5] + f[6]) / 2, fold = (f[7] + f[8]) / 2, splay = (f[9] + f[10]) / 2, lean = f[11], neck = f[12], turn = f[13], tip = 0, twist = f[14], skew = (f[5] - f[6]) / 2 }
	end
end
-- Пассажир вышел: на его месте облачко, каюр едет дальше один.
function PairView.drop()
	local d = pal
	if d then
		if not Dive.on() and not Hop.on() then
			Man.puff(d.root.Position, 2)
		end
		Double.destroy(d)
		pal = nil
		full = 0
		Pan.finish()
		if not Hop.empty() then -- каюр сам спрыгивает: его сцену уход друга не обрывает
			Hop.clear()
		end
		if film then
			film.t = math.max(film.t, film.over)
		end
	end
end
-- Второй вышел. Рулил он: на козлах облачко, оставшийся сейчас возьмёт поводья сам.
function PairView.gone()
	local r = mate
	if PairView.drive or not r then
		PairView.drop()
		return
	end
	Man.puff(r.d.root.Position, 2)
	DuelRider.destroy(r)
	mate = nil
end
-- Пассажир прыгает на хранителя сам. Каюр в это время едет: ему и строка, и хранитель, который отстанет в миг удара.
function PairView.hop(s: Sim.State, party: any): boolean
	local d = pal
	if not d or Dive.on() or Hop.on() then
		return false
	end
	toss, slip = nil, nil
	Hop.play({
		kind = "leap", who = d, pose = if #at > 0 then table.clone(at) else rest(party), s = s, party = party, watch = not PairView.drive,
		hit = function()
			if Guard.rig then
				wound(Guard.rig, 5, 1)
			end
			if PairView.drive then
				PairView.help(4)
			end
		end,
	})
	return true
end
function PairView.mate(): DuelRider.Rider?
	return mate
end
-- Есть ли пассажир.
function PairView.riding(): boolean
	return PairView.active and pal ~= nil
end
-- Смотрит ли кто-то ещё этот заезд: тогда лента уходит мелкими кусками.
function PairView.shared(): boolean
	return PairView.riding() or PairView.active and Tube.on()
end
-- Поводья в чужих руках: этот экран только показывает заезд.
function PairView.watching(): boolean
	return PairView.active and (not PairView.drive or PairView.tail)
end
function PairView.go(when: number)
	started = when
	say(nil)
end
function PairView.who(): string
	return if info then info.pal or info.name else ""
end
function PairView.id(): number?
	return if info then info.id else nil
end
function PairView.began(): boolean
	return started > 0
end

-- Сцена до старта. Возвращает, сколько в ней прошло и кончилась ли она.
function PairView.film(dt: number, party: any): (number, boolean)
	local f = film :: Film.Film
	if started == 0 then
		waited += dt
		if waited > 1.5 and not waiting and info then
			sheet.Visible = true
			say(L.t("duel_watch", info.name))
		end
		return 0, false
	end
	sheet.Visible = not PairView.drive
	if f.t == 0 and not Env.test then
		local late = Workspace:GetServerTimeNow() - started
		if late < 0 then
			return 0, false
		end
		dt = math.min(late, 0.1)
	end
	local went = Film.step(f, dt, party)
	return went, f.t >= f.over
end

-- Третий тянет верёвку под лапы хранителя. Ватрушка пошла сразу, а попал ли он, решает сервер по тому, что было на этом экране.
local cooled = 0
function PairView.trip()
	local s = ride
	if PairView.tail and Egg.press() then
		return -- пока он везёт яйцо, кнопка про него
	elseif not s or not PairView.tail or not lasso.frame.Visible or Tube.charge < Tow.NEED or clock < cooled or Guard.lead > Tow.SEEN or not Tow.open(s) or not Tube.trip(Tow.catches(s.lead)) then
		return
	end
	cooled = clock + Tow.COOL
	Teach.done("trip")
	Net.Send("Tow.Trip", s.d)
end
-- Исход от сервера. charge: сколько заряда осталось, это знает только третий.
function PairView.tripping(hit: boolean, left: number?)
	if left then
		Tube.charge = left
	end
	if PairView.tail then
		Trip.judge(hit)
	else
		Tube.trip(hit)
	end
end
-- Экран третьего: сколько монет осталось до рывка, кнопка подсечки и кнопка «сойти».
local shape = { x = 0, v = 0 }
local yolk: GuiObject?, hatching: string? = nil, nil
function third(dt: number, phase: string)
	local free = phase == "ride" and film == nil and not Dive.on() and not Hop.on()
	sheet.Visible = free or waiting ~= nil
	off.frame.Visible = free
	hope(if free then Tow.PUSH - Tube.count % Tow.PUSH else -1, "tow_need")
	local egg = free and Egg.mine()
	if egg then
		-- подсказка сейчас про яйцо
	elseif free and Tube.count < 3 then
		Teach.tip("tow", { act = "steer" })
	elseif free then
		Teach.done("tow")
	end
	local s = ride
	local armed = free and not egg and s ~= nil and Trip.can() and clock > cooled and Tube.charge >= Tow.NEED and Guard.lead < Tow.SEEN and Tow.open(s)
	lasso.frame.Visible = free and (Tube.charge > 0 or armed or egg)
	gauge.Visible, rope.Visible = not egg, not egg
	local zone = if egg then Egg.zone() else nil
	if zone ~= hatching then -- кнопка та же, а на ней яйцо
		hatching = zone
		if yolk then
			yolk:Destroy()
		end
		yolk = if zone then Ui.sticker(lasso.frame, zone, UDim2.fromScale(0.5, 0.46), UDim2.fromOffset(150, 150)) else nil
	end
	charge.Size = UDim2.fromScale(math.min(1, Tube.charge / Tow.NEED), 1)
	lasso.scale.Scale = (0.5 + 0.5 * Skid.chase(shape, if armed or egg then 1 else 0, 14, dt)) * (if armed then 1 + 0.05 * sin(clock * 9) else 1) + 0.14 * Egg.hot()
	if armed then
		Teach.tip("trip", { act = "throw", pic = "Lasso" })
	end
end
-- Каждый кадр, когда сани и хранитель уже стоят на своих местах. calm: других сцен нет, местами меняться можно.
local shaken = 0
local carried = false -- третий занят яйцом, и лицо у него своё
-- Лица обоих: каждая сцена сама знает, что сейчас чувствует её герой, вне сцен решает расстояние до хранителя.
local function moods(dt: number, phase: string)
	local grabbed = phase == "caught" or phase == "waiting"
	shaken = if grabbed then 0.9 else math.max(0, shaken - dt) -- вырвались: лица отпускает не сразу
	local near = Guard.rig ~= nil and Guard.lead < 34 and phase == "ride"
	local flash = near and clock % 2.6 < 0.7 -- оглянулся глазами
	local f = film
	local talk = if grabbed and Guard.halt then Halt.talk(Guard.halt) else nil
	if pal then
		local mood, x, y = Hop.mood(), 0, 0
		if not mood then
			mood, x, y = Egg.mood()
		end
		mood = mood or Pan.mood()
		if not mood and f then
			mood = if f.t < f.land - 0.25 then "grin" elseif f.t < f.kick - 0.55 then "scream" elseif f.t < f.kick then "effort" elseif f.t < f.down then "scream" elseif f.t < f.down + 0.35 then "oof" else "dizzy"
		end
		if not mood then
			mood = if Swap.flying() then "cheer" elseif Swap.on() then "effort" elseif talk then (if talk < 0.3 then "worry" elseif talk < 0.95 then "shock" else "firm") elseif grabbed or Giants.near(1.1) then "scared" elseif near or shaken > 0 then "worry" else "grin"
		end
		Face.set(pal, mood :: string, x, y)
	end
	local man = Tube.rider()
	if man then
		local mood, x, y = Egg.mood(true)
		if mood or carried then
			Face.set(man, mood or "grin", x, y)
		end
		carried = mood ~= nil
	end
	local front = if mate then mate.d elseif PairView.drive then PairView.driver else nil -- за вожжами друг или я сам
	if front then
		local mood = if grabbed then (if talk then "worry" else "scared")
			elseif Swap.flying() then "cheer"
			elseif Swap.on() then "effort"
			elseif f and f.t > f.land and f.t < f.down then "scared"
			elseif flash or Giants.near(1.1) then "scared"
			elseif near then "firm"
			elseif shaken > 0 then "worry"
			elseif Egg.joy() then "cheer"
			else "grin"
		local side = if Guard.halt then Guard.halt.m or 1 else 1
		-- Йети держит сани: каюр косится на друга, потом на морду.
		Face.set(front, mood, if flash then 0.9 elseif talk and talk < 0.95 then 0.95 * side else 0, if talk and talk >= 0.95 then 0.6 else 0)
	end
	Face.update(dt)
end

function PairView.step(dt: number, s: Sim.State, party: any, phase: string, wild: Prey?, calm: boolean?)
	if not PairView.active then
		return
	end
	clock += dt
	ride = s
	ready, cheer = math.max(0, ready - dt), math.max(0, cheer - dt)
	prey = wild
	if Guard.rig then
		spec = Ammo.of(Guard.rig.id)
	end
	if mate and pal and phase == "ride" then
		Swap.ready(mate.d, pal, s, party)
	end
	if s.swap and not Swap.on() and phase == "ride" and Swap.due(s) then
		local a, b = mate, pal
		if a and b and not Hop.on() then
			toss, slip = nil, nil
			Swap.play({ front = a, back = b, s = s, party = party, lead = PairView.drive, sit = if #at > 0 then table.clone(at) else rest(party) })
		end
	end
	hook(Guard.rig, false)
	hook(if wild then wild.rig else nil, false)
	local f = film
	if f and phase ~= "start" then
		Film.step(f, dt, party)
		if f.t > f.down + Film.SIT then
			film, shiver = nil, 0
			Sound.play("snow_shake", 1, 0.7)
		end
	end
	local grabbed = phase == "caught" or phase == "waiting" or phase == "saved"
	dodge += ((if grabbed and not Egg.clings() then 1 else 0) - dodge) * (1 - exp(-dt * 9))
	if PairView.drive and not PairView.tail then
		Sway.hide(1)
	else
		park(true)
		Sway.hide(1, charOf((info :: Info).id)) -- настоящий каюр едет рядом с опозданием, а на санях его дублёр
		if PairView.tail then
			Sway.hide(1)
			local char = charOf((info :: any).rear)
			if char then
				Sway.hide(1, char)
			end
		end
	end
	Tube.step(dt * Egg.slow(), s, party, phase, Hop.on(), if film and film.t > film.kick and film.pal then film.pal.Position elseif film and film.t > film.land and Guard.rig then Guard.rig:node("Head").Position elseif pal then pal.root.Position else nil)
	if phase == "start" then
		Hit.limbs(film)
	elseif Guard.prey and not Hop.on() then
		Hit.over()
	end
	Egg.step(dt, s, party, phase == "ride" and not Hop.on())
	Egg.third(dt, s, party, phase == "ride")
	local front, back = Swap.update(dt, s, party)
	if front then
		PairView.settle(front, back)
	end
	if not Swap.on() then
		steer(dt, s, party, phase)
	end
	Pan.after()
	if not Swap.on() and not Dive.on() and (not Hop.on() or Hop.empty()) then -- в прыжке на хранителя друга ведёт сцена
		pose(dt, s, party, phase)
	else
		Pan.rest(party)
	end
	Swap.melt(dt, party)
	hold(dt)
	fly(dt)
	Ammo.update(dt, phase ~= "ride")
	Swap.ask(dt, s, party, phase == "ride" and calm == true and not Egg.busy() and film == nil and pal ~= nil and mate ~= nil and not Hop.on() and not Dive.on() and not Tube.on(), PairView.drive, mate and mate.d, PairView.who())
	if PairView.tail then
		third(dt, phase)
	end
	moods(dt, phase)
	if PairView.drive then
		return
	end
	-- Прицел и кнопки.
	local free = phase == "ride" and film == nil and not Hop.on() and not Pan.on() and not Swap.busy()
	if Guard.rig then
		Rush.draw(dt, Guard.rig, heart(Guard.rig).Position, free and prey == nil and not Egg.busy() and Guard.lead < 150, Sim.DAZE - streak)
	end
	local strike = phase == "ride" and film == nil and Pan.ready()
	hope(if free then math.max(0, Rules.NEED - s.dazed) else -1)
	if phase == "ride" and film == nil and Pan.waits() then
		Teach.tip("pan", { act = "throw", pic = "s_pan" })
	end
	throwing.frame.Visible, ring.Visible = free or strike, free and not Egg.busy()
	face()
	mitt.Visible, bat.Visible = not strike, strike
	off.frame.Visible = film == nil and not Dive.on() and not Hop.on() and not Pan.on() and not Swap.on()
	local device = Controls.device()
	UserInputService.MouseIconEnabled = not (free and device == "keys")
	if not free then
		return
	end
	if landed < 3 then -- новый пассажир: зачем он здесь
		Teach.tip("mark", { act = "throw" })
	else
		Teach.done("mark")
	end
	local view = Env.view()
	if device == "keys" and not Env.test then
		aim = UserInputService:GetMouseLocation()
	end
	local p = aim or view / 2
	aim = p
	if held then
		PairView.throw(true)
	end
	local kind = pick(p, prey)
	over = kind
	pulse = math.max(0, pulse - dt * 4)
	ring.Position = UDim2.fromScale(p.X / view.X, p.Y / view.Y)
	local size = (if kind == 0 then 78 elseif kind == 2 then 58 else 66) + 26 * pulse + 20 * ready / Rules.COOL
	inner.Size = inner.Size:Lerp(UDim2.fromOffset(size, size), 1 - exp(-dt * 22));
	(ring:GetChildren()[1] :: Frame).Size = inner.Size
	mark.Color = if kind == 0 then Ui.WHITE elseif kind == 2 then C.red else C.yellow
	dot.BackgroundColor3 = mark.Color
	throwing.scale.Scale = 1 - 0.12 * ready / Rules.COOL + 0.14 * Egg.hot()
end

-- Глыба вернулась хранителю в морду: летит в брызги, а его шатает.
PanRock.struck = function(p: Vector3, how: any)
	local rig = Guard.rig
	if not rig or not PairView.active then
		return
	end
	local k = rig.height / 30
	local out = Path.frame(Guard.d, Guard.x).LookVector
	if how.bits then
		shards(how.bits, rig, p + out * 3 * k + V3(0, 1.5 * k, 0), out, k)
	else
		local look: any = table.clone(Ammo.of(rig.id) :: any)
		look.main, look.second = how.dust[1], how.dust[2]
		splash(look, rig, p + out + V3(0, 3.6 * k, 0), out, 0.42 * k, 18) -- повыше глаз: видно, как его перекосило
		splat(look, rig, look.head, p + V3(0, 1.8 * k, 0), out, 0.45 * k, 0.3)
		Man.chunks(p, 16, 56, 2.4, Path.frame(Guard.d).Position.Y, PanRock.tint(how))
	end
	Fx.shake(if PairView.drive then 1.5 else 3)
	Sound.play("snow_hit", 0.5, 1)
	Sound.play("oops", 0.6, 1)
end

local THROW = { [Enum.KeyCode.Space] = true, [Enum.KeyCode.E] = true, [Enum.KeyCode.ButtonA] = true, [Enum.KeyCode.ButtonR2] = true }
function PairView.init()
	build()
	Swap.init()
	UserInputService.InputBegan:Connect(function(input: InputObject, used: boolean)
		if not PairView.active then
			return
		elseif PairView.tail and THROW[input.KeyCode] and not UserInputService:GetFocusedTextBox() then
			PairView.trip()
			return
		elseif PairView.drive then
			return
		elseif input.UserInputType == Enum.UserInputType.MouseButton1 and not used or THROW[input.KeyCode] and not UserInputService:GetFocusedTextBox() then
			if leap and input.UserInputType ~= Enum.UserInputType.MouseButton1 then
				if os.clock() - offered > 0.5 then -- кто колотил по пробелу, кидая снежки, не прыгнет случайно
					PairView.leap()
				end
				return
			end
			held = true
			PairView.throw()
		elseif input.UserInputType == Enum.UserInputType.Touch and not used then
			-- Координаты пальца считаются без верхней полосы Roblox, экран с ней.
			local inset = game:GetService("GuiService"):GetGuiInset()
			PairView.point(V2(input.Position.X, input.Position.Y + inset.Y))
			finger, held = input, true
			PairView.throw()
		end
	end)
	UserInputService.InputEnded:Connect(function(input: InputObject)
		if input.UserInputType == Enum.UserInputType.MouseButton1 or THROW[input.KeyCode] or input == finger then
			held = false
		end
		if input == finger then
			finger = nil
		end
	end)
	UserInputService.InputChanged:Connect(function(input: InputObject)
		if input == finger then -- палец ведёт прицел
			PairView.point(V2(input.Position.X, input.Position.Y + game:GetService("GuiService"):GetGuiInset().Y))
		end
		if input.KeyCode == Enum.KeyCode.Thumbstick2 and PairView.active and not PairView.drive then
			local view, p = Env.view(), aim or Env.view() / 2
			local v = input.Position
			if v.Magnitude > 0.15 then
				aim = V2(clamp(p.X + v.X * view.Y * 0.03, 0, view.X), clamp(p.Y - v.Y * view.Y * 0.03, 0, view.Y))
			end
		end
	end)
	Net.On("Pair.Tape", function(part: number, b: buffer)
		PairTape.push(PairView.reel, part, b)
	end)
	Net.On("Tow.At", Tube.aim)
	-- Третий сошёл: сани едут дальше без ватрушки.
	Net.On("Tow.Off", function()
		if Tube.on() then
			if PairView.began() and info and info.tow then
				Hud.toast(L.t("pair_left", info.tow.name), nil, nil, true)
			end
			if ride then
				Egg.alone(ride, PairView.began())
			end
			Tube.finish(PairView.began())
			TrackView.tow = false
		end
	end)
	Net.On("Tow.Tripped", PairView.tripping)
	Net.On("Pair.Thrown", PairView.thrown)
	Net.On("Pair.Help", PairView.help)
	Egg.init()
end

return PairView
