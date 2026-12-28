--!strict
-- Гонка вдвоём на экране: выезд к линии, отсчёт, езда рядом, поимка, ожидание второго, награждение.
-- Мои сани едут по моей физике сразу, соперник по своей ленте с задержкой (DuelGhost). Чтобы рядом он был там, где едет на самом деле,
-- вся его дорожка с препятствиями сдвинута вперёд на путь за эту задержку: он прыгает точно над своими камнями, а сравнивать на глаз честно.
-- Настоящие персонажи ждут под лагерем, в санях сидят дублёры: сброс персонажа гонку не ломает, а другим игрокам на трассе никто не мешает.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")
local Shared = ReplicatedStorage:WaitForChild("Shared")
local Balance = require(Shared:WaitForChild("Balance"))
local Rules = require(Shared:WaitForChild("Duel"))
local Sim = require(Shared:WaitForChild("Sim"))
local Tape = require(Shared:WaitForChild("Tape"))
local Weather = require(Shared:WaitForChild("Weather"))
local Zones = require(Shared:WaitForChild("Zones"))
local Net = require(ReplicatedStorage:WaitForChild("LihFolk"):WaitForChild("Net"))
local Alive = require(script.Parent.Alive)
local Animator = require(script.Parent.Animator)
local Camp = require(script.Parent.CampView)
local Controls = require(script.Parent.Controls)
local DuelEnd = require(script.Parent.DuelEnd)
local DuelHud = require(script.Parent.DuelHud)
local DuelRider = require(script.Parent.DuelRider)
local Sway = require(script.Parent.Sway)
local DuelTrack = require(script.Parent.DuelTrack)
local Env = require(script.Parent.Env)
local Fx = require(script.Parent.Fx)
local Ghost = require(script.Parent.DuelGhost)
local Guard = require(script.Parent.Guard)
local Halt = require(script.Parent.Halt)
local Hud = require(script.Parent.Hud)
local L = require(script.Parent.L10n)
local Lessons = require(script.Parent.Lessons)
local Make = require(script.Parent.Make)
local Party = require(script.Parent.Party)
local Path = require(script.Parent.Path)
local Rig = require(script.Parent.Rig)
local RunView = require(script.Parent.RunView)
local Sound = require(script.Parent.Sound)
local State = require(script.Parent.State)
local Ui = require(script.Parent.Ui)
local World = require(script.Parent.World)

export type Info = { seed: number, world: number, his: number, id: number, name: string, team: string? }

local DV = {
	active = false,
	show = nil :: ((any, any) -> ())?, -- показать лист итога
	-- Общие часы: время сервера. Проверки подставляют своё.
	now = function(): number
		return Workspace:GetServerTimeNow()
	end,
}

-- Второй хранитель: тот же модуль ещё раз, со своими переменными.
local twin: any = nil
local function second(): any
	if not twin then
		local copy = script.Parent.Guard:Clone()
		copy.Name, copy.Parent = "GuardHis", script.Parent
		twin = (require :: any)(copy)
	end
	return twin
end

type Phase = "off" | "build" | "ride" | "over" | "podium"
-- Гонщик на экране. held: сколько секунд как пойман, skid: сколько сани ещё проедут, cam: с какой стороны от саней камера в поимке.
type Side = {
	i: number, party: any, rider: DuelRider.Rider?, lurch: Sway.Body, guard: any, gone: number, held: number, skid: number, swing: number, flight: boolean, hit: number, coast: number, bones: number, mood: Animator.Mood, look: number, wave: number,
}
local phase: Phase = "off"
local info: Info = nil :: any
local me: Side, him: Side = nil :: any, nil :: any
local sim: Sim.State = nil :: any
local ghost: Ghost.Ghost = nil :: any
local tape = Tape.new()
local clock = 0 -- сколько идёт гонка, до старта отрицательное
local goAt: number? = nil
local try, dropped = 0, 0 -- номер гонки и последняя, от которой отказались: пока экран темнел, соперник мог выйти
local ran = false -- старт дан
local counted = 4
local mine: { { t: number, d: number } } = {} -- мой путь за последние секунды: с соперником сравнивается место в одну и ту же секунду
local gap = 0
type Spot = { d: number, x: number, y: number }
local eye: Spot?, aim: Spot? = nil, nil
local fov = 70
local watching = false -- пойман первым и смотрю гонку соперника
local turning = false -- экран темнеет: камера вот-вот перейдёт к нему
local replay = 0 -- поимка соперника крупно перед пьедесталом: 0 не было, 1 экран темнеет, 2 идёт
local outcome: any = nil -- итог с сервера
local quiet = 0 -- сколько секунд сервер должен был ответить и молчит
local settled = 0 -- сколько прошло с итога
local plate: BasePart? = nil
local lines: Folder? = nil
local LEAD, STOP = Rules.LEAD_IN, 2.05 -- выезд к линии длится STOP секунд
local BEHIND = 95 -- откуда выезжают
local TURN = 3.55 -- когда камера уходит за сани
local GUARD = 2.35 -- когда в кадр прыгают хранители

local small = Ui.phone()

local function root(): BasePart?
	local char = Env.player.Character
	return char and char:FindFirstChild("HumanoidRootPart") :: BasePart?
end
-- Персонаж стоит под своей площадкой, пока идёт гонка. Родился заново посреди гонки: снова туда.
local parked: BasePart? = nil
local function park(on: boolean)
	local r = root()
	if on and r and r ~= parked then
		parked = r
		r.Anchored = true
		r.CFrame = State.campSpawn() * CFrame.new(0, -60, 0)
	elseif not on then
		parked = nil
		if r then
			r.CFrame = State.campSpawn()
			r.AssemblyLinearVelocity = Vector3.zero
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

-- Сани и звери у обоих одни и те же, разнится только цвет стороны.
local KIT = { { paint = "35C8FF", reach = 6.8 }, { paint = "FF8A2B", reach = 6.8 } } -- рост такой, что под балкой они пробегают, а дорогу не закрывают
local function side(i: number, who: Model?, guard: any): Side
	DuelTrack.on(i)
	local party: any = Party.new(Party.parse(Rules.TEAM), Rules.SLED, KIT[i])
	party.loud = i == 1
	DuelTrack.on()
	return { i = i, party = party, rider = DuelRider.new(who), lurch = Sway.body(), guard = guard, gone = -1, held = 0, skid = 0, swing = 1, flight = false, hit = 0, coast = 0, bones = 0, mood = "idle", look = 0, wave = 0 }
end

-- Клетчатая линия через обе дорожки и стойки с флагами по краям.
local function line(d: number)
	local folder = Instance.new("Folder")
	folder.Parent = Rig.root
	lines = folder
	for i = 1, 2 do
		DuelTrack.on(i)
		local fore = if i == 2 then Ghost.FORE else 0
		for row = 0, 1 do
			for k = 0, 8 do
				Make.part(Vector3.new(6, 0.24, 3), Path.frame(d - fore + row * 3, -24 + k * 6, 0.02), if (k + row) % 2 == 0 then Ui.WHITE else Ui.INK, folder).CastShadow = false
			end
		end
		local out = if i == 1 then -1 else 1
		local flag = Rig.static(if i == 1 then "flag_gold" else "flag", nil, Path.frame(d - fore, out * 29.5, 1), nil, folder)
		Alive.add(flag, d + DuelTrack.BASE, out * 29.5 + (i - 1) * DuelTrack.GAP)
	end
	DuelTrack.on()
end

local function sweep()
	for _, s in { me, him } :: { any } do
		if s then
			s.party:destroy()
			if s.rider then
				DuelRider.destroy(s.rider)
			end
			s.guard.clear()
		end
	end
	me, him = nil :: any, nil :: any
	for _, o in { plate, lines } :: { any } do
		if o then
			o:Destroy()
		end
	end
	plate, lines = nil, nil
	Guard.lead = Balance.LEAD_MAX
	DuelTrack.guards(false)
	Alive.home = nil
end

-- Темнота уже на экране: строим дорожки и упряжки.
local function build(new: Info)
	DuelEnd.clear()
	sweep()
	info = new
	DuelTrack.start(new.seed, new.world, new.his, Ghost.FORE)
	DuelTrack.guards(true)
	sim = Rules.new(new.seed, new.world)
	ghost = Ghost.new(new.seed, new.his)
	me = side(1, nil, Guard)
	him = side(2, charOf(new.id) or Env.player.Character, second())
	line(math.max(me.party.length, him.party.length) + 6)
	-- Имя над санями соперника.
	local anchor = Make.anchor(CFrame.identity, Rig.root)
	local g = Ui.new("BillboardGui", { Name = "Rival", Size = UDim2.fromScale(17, 3.6), LightInfluence = 0, MaxDistance = 420 }, anchor)
	Ui.text(g, new.name, UDim2.new(), UDim2.fromScale(1, 1), 40, { over = true, raw = true, color = Ui.C.yellow }).TextScaled = true
	plate = anchor
	g.Enabled = false -- на выезде его имя держит DuelHud
	tape, clock, goAt, ran, counted, gap, outcome, settled = Tape.new(), -LEAD, nil, false, 4, 0, nil, 0
	eye, aim, watching, quiet = nil, nil, false, 0
	turning, replay = false, 0
	table.clear(mine)
	fov = 62
	phase = "build"
	park(true)
	Camp.far(false)
	World.zone(new.world)
	World.weather("clear") -- у обоих одинаково и в темноте метели соперника не видно
	Lessons.reset()
	Hud.runStart(sim :: any, false, true)
	Hud.riding(false)
	DuelHud.stop()
	DuelHud.closeResult()
	Sound.music("run")
end

-- Сервер свёл двоих. Запасает кадр в темноте, потом говорит серверу, что готов.
function DV.begin(new: Info)
	local rematch = phase == "podium"
	try += 1
	local my = try
	DV.active, RunView.active = true, true
	if not rematch then
		Hud.show(false)
	end
	Hud.fade(function()
		if dropped >= my then
			DV.stop()
		elseif my == try then
			build(new)
			Net.Send("Duel.Ready")
		end
	end)
end
function DV.go(at: number)
	goAt = at
end
function DV.push(part: number, b: buffer)
	if ghost and phase ~= "off" then
		Ghost.push(ghost, part, b)
	end
end
function DV.finish(result: any)
	outcome, settled = result, 0
end

-- Обратно в лагерь.
function DV.stop()
	if phase == "off" and not DV.active then
		return
	end
	phase = "off"
	DuelEnd.clear()
	sweep()
	DuelTrack.clear()
	DuelHud.stop()
	DuelHud.closeResult()
	World.weather(Weather.of((Workspace:GetAttribute("Window") :: number?) or 0).id)
	World.zone(1)
	Hud.runEnd()
	Sound.ride(nil)
	Sound.music("camp")
	park(false)
	DV.active, RunView.active = false, false -- камеру и дальние части лагеря вернёт Main
end
-- Гонка сорвалась или игрок уходит.
function DV.leave()
	if not DV.active then
		return
	end
	dropped = try
	if phase ~= "off" then
		Hud.fade(function()
			if dropped == try then
				DV.stop()
			end
		end)
	end
end

local function dust(s: Side, count: number)
	Fx.burst(s.party.frame, count, { color = Color3.new(1, 1, 1), size = 3, life = 0.5, speed = 24, smoke = true })
end

local function confetti(d: number)
	for k = -1, 1, 2 do
		Fx.burst(Path.frame(DuelTrack.BASE + d + 45, k * 20, 8), 40, { color = Color3.fromHex("FFE04A"), color2 = Color3.fromHex("FF6BF2"), size = 2.6, life = 1.2, speed = 60, gravity = 40 })
	end
end

-- Что случилось с санями: у меня со звуком и тряской, у соперника только видно.
local function react(s: Side, state: Sim.State, events: { Sim.Event })
	local own = s.i == 1
	local forward = s.party.frame.LookVector * state.v
	local function play(name: string, pitch: number?)
		if own then
			Sound.play(name, pitch)
		else
			Sound.play(name, pitch, 0.35 * math.clamp(1 - math.abs(gap) / 160, 0, 1))
		end
	end
	local function shake(power: number)
		if own then
			Fx.shake(power)
		end
	end
	for _, e in events do
		local item = e.item
		if e.kind == "coin" and item and own then
			local at = DuelTrack.take(s.i, item.id, true)
			if at then
				Fx.coin(at)
			end
			Sound.play("coin", 1.4 + math.min(0.6, (state.coinCount % 12) * 0.05))
		elseif e.kind == "sharp" then
			-- Увернулся в последний миг: искры с той стороны, где прошло препятствие.
			if own then
				Sound.play("near", 1 + math.min(1, (e.value or 1) * 0.025))
			end
			Fx.burst(s.party.frame * CFrame.new(0, 1.5, 0), 7, { color = Color3.fromHex("FFE04A"), color2 = Color3.new(1, 1, 1), size = 0.9, life = 0.35, speed = 34, spread = 80, gravity = 60 })
		elseif e.kind == "duck" then
			play("lane", 0.7)
		elseif (e.kind == "rage" or e.kind == "shield_up") and item then
			DuelTrack.take(s.i, item.id, own)
			play(if e.kind == "rage" then "nitro" else "egg")
			if own then
				shake(if e.kind == "rage" then 3 else 0)
			end
		elseif (e.kind == "smash" or e.kind == "crash" or e.kind == "shield") and item then
			DuelTrack.on(s.i)
			DuelTrack.smash(s.i, item.id, forward)
			DuelTrack.on()
			play(if e.kind == "smash" then "smash" else "crash")
			shake(if e.kind == "crash" then 4.5 else 2)
			if e.kind == "crash" then
				s.hit = 0.9
				s.guard.roar(0.9)
				play(s.guard.rig.id .. ".pain")
				if own then
					Hud.flash("FF3D4F")
				end
			end
		elseif e.kind == "boost" or e.kind == "nitro" then
			play(e.kind)
			shake(if e.kind == "nitro" then 2.5 else 1)
		elseif e.kind == "ramp" or e.kind == "jump" then
			s.flight = e.kind == "ramp"
			play("jump", if s.flight then 0.8 else nil)
		elseif e.kind == "lane" then
			play("lane")
		elseif e.kind == "land" then
			s.flight = false
			play("land")
			dust(s, 14)
			shake(1)
		elseif e.kind == "caught" then
			s.gone, s.skid = 0, Sim.skid(state)
			s.swing = if math.abs(state.x) > 4 then -math.sign(state.x) else (if own then -1 else 1)
			s.guard.pounce(s.swing)
			DuelTrack.open(s.i, state.d - Sim.ROOM.caught[1], state.d + Sim.ROOM.caught[2])
			play(s.guard.rig.id .. ".win")
			if own then
				eye, aim = nil, nil
				Sound.ride(nil)
				Sound.bend(0.55)
			elseif me.gone < 0 then
				Sound.voice(s.guard.rig.id, "win", nil, 0.4) -- он далеко сзади: саму поимку показывает его лицо на полосе
			end
		elseif e.kind == "finish" then
			s.gone = 0
			s.flight = false
			play("win")
			if own then
				Hud.pop(L.t("duel_time"))
				confetti(state.d)
			end
		end
	end
end

local function smooth(u: number): number
	u = math.clamp(u, 0, 1)
	return u * u * (3 - 2 * u)
end

-- Поза каюра по тому, что с санями. look: куда смотрит, плюс налево.
local function seat(s: Side, dt: number, state: Sim.State?, vx: number, y: number, rushing: boolean)
	local r = s.rider
	if not r then
		return
	end
	local p: { [string]: number }
	local low = 0
	if s.gone >= 0 and state and state.caught then
		p = Halt.driver(s.guard.halt) or if s.gone > Guard.STRIKE then { lean = 0.75, arm = 2.3, fold = 1.1, splay = -0.1, neck = -0.4 } else { lean = -0.15, arm = 1.5, turn = 1.2 * s.swing, neck = 0.1 }
	elseif s.wave > 0 then
		p = { arm = 2.7, splay = 0.25, neck = 0.15, lean = -0.1 }
	elseif s.hit > 0 then
		p = { lean = 0.55 * math.sin(s.hit * 9), arm = 1.5 + 0.5 * math.sin(s.hit * 14), splay = 0.35, neck = -0.2 }
	elseif y > 0.8 then
		p = { arm = 1.9, splay = 0.3, lean = -0.18, hip = 1.2, knee = 1.0 }
	elseif state and state.duck > 0 then
		p, low = { lean = 1.25, arm = 1.9, fold = 0.35, neck = 0.55, hip = 1.75, knee = 1.9 }, 0.5 -- прижался к саням, как в обычном заезде
	elseif rushing then
		p = { lean = 0.5, arm = 1.5, fold = 0.1, neck = 0.35 }
	else
		local k = math.clamp(vx / 60, -1, 1)
		p = { lean = 0.1 + 0.16 * math.abs(k), turn = -0.65 * k, twist = -0.25 * k, skew = 0.5 * k, fold = 0.35 + 0.35 * math.abs(k) }
	end
	p.turn = (p.turn or 0) + s.look
	DuelRider.sit(r, dt, s.party:seatFrame() * (Halt.seat(s.guard.halt) or CFrame.identity) * CFrame.new(0, -low, 0) * CFrame.Angles(0, 0, math.clamp(Sway.step(s.lurch, dt, vx, -0.016, 11, 0.5), -0.5, 0.5)), p, if s.wave > 0 then 0.35 else 0)
end

local LATE = 0.22 -- соперник выезжает чуть позже меня: не строем
-- Выезд, переглядки и отсчёт: c секунд от начала выезда. Возвращает, где сани, и их скорость.
local function lineUp(c: number, late: number): (number, number)
	local u = math.clamp((c - late) / (STOP - 0.1), 0, 1)
	return -BEHIND * (1 - u) ^ 2, 2 * BEHIND * (1 - u) / (STOP - 0.1)
end
local function ready(s: Side, c: number)
	local other = if s.i == 1 then -1 else 1 -- соперник справа от меня и слева от него
	local gaze = smooth((c - STOP + 0.35) / 0.3) * (1 - smooth((c - 3.35) / 0.3))
	s.look = 0.95 * other * gaze
	for k, p in s.party.pets do
		local anim = p.rig.anim
		anim.tweak = if c < LEAD then function(o: any)
			o.look += 0.85 * other * gaze * (if k == 1 then 1 else 0.75)
			o.ears -= 0.3 * gaze
		end else nil
		-- Роют снег: вожак сразу, остальные вразнобой, второй раз на счёт «два».
		if anim.t then
			for n, at in { STOP + 0.45 + k * 0.17, 4.35 + k * 0.13 } do
				if c > at and c < at + 0.4 and p.dug ~= n then
					p.dug = n
					anim.want, anim.next, anim.dir = if #anim.b.legs >= 4 then "paw" else "snap", anim.t, if (k + n) % 2 == 0 then 1 else -1
				end
			end
			if anim.want == "paw" and c > STOP and anim.t % 0.24 < 0.03 then
				Fx.burst(p.rig:node("Body") * CFrame.new(0, -p.rig.height * 0.42, -p.rig.size.Z * 0.3), 3, { color = Color3.new(1, 1, 1), size = 1.2, life = 0.5, speed = 9, spread = 60, smoke = true })
			end
		end
	end
end

-- Рисует одну упряжку с хранителем. d в координатах дорожки, v её скорость.
local function draw(s: Side, dt: number, state: Sim.State, d: number, x: number, y: number, v: number, vx: number, far: number)
	DuelTrack.on(s.i)
	local party = s.party
	s.hit = math.max(0, s.hit - dt)
	local rushing = state.nitro > 0 or state.boost > 0.2
	if s.gone >= 0 and state.caught then
		-- Как в обычном заезде: хранитель летит, лапа ложится на задок, нос саней задирается.
		local t = s.gone
		if s.guard.halt then
			s.guard.catch(dt, t, state, s.guard.halt:ride(dt * s.guard.halt:rate(t), t, nil, d, x, v, s.skid, party), party)
		else
			local slide = 1 - (1 - math.min(1, t / (Guard.STRIKE + 0.15))) ^ 2
			local hit = math.clamp((t - Guard.STRIKE) / 0.12, 0, 1)
			party.pitch = 0.2 * hit + 0.02 * hit * math.sin(t * 31) * math.max(0.25, 1 - (t - Guard.STRIKE) / 3)
			party.cower += (hit - party.cower) * (1 - math.exp(-dt * 6))
			party:setFire(false)
			party:update(dt, d + s.skid * slide, x, 0, v * (1 - slide), 0, if hit > 0 then "idle" else "panic", nil, nil, nil)
			s.guard.catch(dt, t, state, d + s.skid * slide, party)
		end
	else
		party:setFire(rushing and s.gone < 0)
		party.cower *= math.exp(-dt * 9)
		s.mood = if v < 4 then "idle" elseif state.slow > 0.45 then "trip" elseif state.lead < 42 and s.gone < 0 then "panic" else "run"
		-- Чужая упряжка считает позы через кадр, вдали ещё реже: сдвигается она всё равно каждый кадр.
		s.bones += dt
		local every = if s.i == 1 then 0 elseif far < 80 then 0.024 else 0.05
		local due = s.bones >= every
		local clock0 = state.t
		if s.i == 2 and s.gone < 0 then
			state.t = ghost.play
		end
		party:update(dt, d, x, y, v, vx, s.mood, state, s.flight, if due then s.bones else 0)
		state.t = clock0
		if due then
			s.bones = 0
		end
		if s.guard.rig then
			local far0 = state.lead
			if s.gone >= 0 then
				state.lead = 200
			end
			s.guard.side = if s.i == 1 then -1 else 1 -- бежит по внешней обочине, между дорожками он закрыл бы соперника
			local d0, v0 = state.d, state.v
			state.d, state.v = d, v
			if clock < 0 then
				-- Приземляется сразу за санями, а когда камера зашла за них и его не видит, отходит с её места.
				local back = clock + LEAD > TURN + 0.5
				state.lead, state.v = if back then 100 else 62, if back then 60 else 0
			end
			if s.i == 1 or state.lead < 110 or clock < 0.5 then
				s.guard.chase(dt, state, false, nil) -- на старте встаёт за камерой: ближе он закрыл бы дорогу
			end
			state.d, state.v, state.lead = d0, v0, far0
		end
	end
	seat(s, dt, state, vx, y, rushing and s.gone < 0)
	DuelTrack.on()
end

-- Место на дороге для камеры: моя дорожка, x вправо до самой чужой.
local function put(cam: Camera, dt: number, d: number, pos: Spot, look: Spot, want: number, rate: number, roll: number)
	local function follow(now: Spot?, to: Spot): Spot
		if not now then
			return to
		end
		local k = 1 - math.exp(-dt * rate)
		return { d = now.d + (to.d - now.d) * k, x = now.x + (to.x - now.x) * k, y = now.y + (to.y - now.y) * k }
	end
	local cut = eye == nil
	local p, l = follow(eye, pos), follow(aim, look)
	eye, aim = p, l
	fov += (want - fov) * (if cut then 1 else 1 - math.exp(-dt * 5))
	local base = DuelTrack.BASE + d
	cam.CameraType = Enum.CameraType.Scriptable
	cam.FieldOfView = fov
	cam.CFrame = CFrame.lookAt(Path.frame(base + p.d, p.x, p.y).Position, Path.frame(base + l.d, l.x, l.y).Position) * CFrame.Angles(0, 0, roll) * Fx.shakeOffset(dt)
end

-- s: за кем смотрим, state и d: его сани, delta: на сколько второй впереди.
local function camera(dt: number, s: Side, state: Sim.State, d: number, x: number, y: number, v: number, vx: number, delta: number)
	local cam = Env.camera()
	local lane = (s.i - 1) * DuelTrack.GAP
	local other = if s.i == 1 then 1 else -1
	local view = Env.view()
	local wide = math.clamp(view.X / view.Y / 1.78, 0.75, 1.25) -- узкому экрану второго видно хуже
	local danger = if s.gone >= 0 then 0 else math.clamp((58 - s.guard.lead) / 50, 0, 1)
	-- Рядом едут вровень: камера отходит и сдвигается к соседу, чтобы были видны обе упряжки.
	local pair = math.clamp(1 - math.max(0, delta - 60, -delta - 5) / 90, 0, 1) * (if s.i == 1 and him.gone < 0 then 1 else 0.6)
	local pos: Spot = { d = -31 - danger * 22 - pair * 13 / wide, x = x * (0.62 + danger * 0.3) + other * pair * 15, y = 25 + danger * 5 + pair * 6 + y * 0.35 }
	pos.x = s.guard.keepOff(pos.d, pos.x)
	local look: Spot = { d = 46, x = x * 0.5 + other * pair * 23, y = 1 + y * 0.6 }
	if s.i == 1 and him.gone < 0 then
		-- Он отстаёт: камера отходит назад и поворачивается к нему, чтобы его вожак оставался в кадре. Отстал совсем: смотрим на свою дорогу, его место показывает метка.
		local back = -delta
		local trail = smooth((back - 6) / 60) * (1 - smooth((back - 95) / 50))
		pos.d -= trail * 32 / wide
		pos.x += trail * 6
		pos.y += trail * 7
		look.d -= trail * 30
		look.x += trail * 32
	end
	if small then
		look.x += pair * 5 -- на телефоне внизу справа кнопки: его сани должны быть выше и левее их
		look.d -= pair * 9
	end
	local want = 61 + math.clamp((v - 60) / 140, 0, 1) * 7 + danger * 10 + (if state.nitro > 0 then 9 elseif state.boost > 0 then 5 else 0)
	local rate = 14
	if s.gone >= 0 and state.caught and s.guard.halt then
		if s.held == 0 then
			s.held = 1
			eye, aim = nil, nil
		end
		pos, look, want = s.guard.halt:camera(s.gone, x)
		rate = 60
	elseif s.gone >= 0 and state.caught then
		local span, t = s.guard.span, s.gone
		local far = math.min(Balance.TRACK_HALF + 11 + math.abs(x), span * 1.3 + 8)
		if t > Guard.STRIKE + 0.12 then
			local push = 1 - 0.14 * math.min(1, (t - Guard.STRIKE) / 5)
			pos = { d = s.skid + far * 0.62 * push, x = x + s.swing * far * 0.84 * push, y = 3.5 + span * 0.1 }
			look = { d = s.skid - span * 0.2, x = x, y = span * 0.42 }
			if s.held == 0 then
				s.held = 1
				eye, aim = nil, nil
			end
			want = math.clamp(math.deg(2 * math.atan(span * 0.64 / far)), 50, 88)
		else
			pos = { d = far * 0.2 + s.skid * 0.5, x = x + s.swing * far, y = 6 }
			look = { d = -span * 0.3 + s.skid * 0.5, x = x, y = span * 0.46 }
			want = math.clamp(math.deg(2 * math.atan(span * 0.74 / far)), 50, 88)
		end
		rate = 9
	elseif clock < 0 then
		-- Выезд снят вплотную спереди: сначала моя упряжка, быстрый перевод на его, потом обе у линии, куда прыгают хранители. Оттуда дугой за свои сани.
		local c = clock + LEAD
		local mine, his = me.party, him.party
		local hd = lineUp(c, LATE)
		-- a: откуда и куда смотрит камера перед упряжкой. Самый высокий зверь занимает около трети кадра.
		local function close(at: number, party: any, x: number, sign: number): (Spot, Spot)
			local high = 6
			for _, p in party.pets do
				high = math.max(high, p.rig.height)
			end
			local far = math.clamp(high * 2.7, 22, 46) / math.sqrt(wide)
			return { d = at + party.length + far, x = x + sign * (far * 0.42), y = 3.4 + high * 0.22 }, { d = at + party.length * 0.55, x = x + sign * 2, y = high * 0.46 }
		end
		local p1, l1 = close(d, mine, 0, 1)
		local p2, l2 = close(hd, his, DuelTrack.GAP, -1)
		local long = math.max(mine.length, his.length)
		local mid = DuelTrack.GAP / 2
		local p3: Spot = { d = long + 40 / wide, x = mid - 8, y = 11 }
		local l3: Spot = { d = long * 0.2, x = mid - 1, y = 9 }
		-- Звери сбоку от середины: свои справа в кадре, чужие слева, поэтому перевод идёт одним движением.
		local pan, wideShot, e = smooth((c - 1.05) / 0.38), smooth((c - GUARD + 0.1) / 0.55), smooth((c - TURN) / 1.25)
		local hill = math.sin(pan * math.pi) * 9 -- над валом между дорожками
		local bend = math.sin(e * math.pi)
		local function mix(one: Spot, two: Spot, k: number): Spot
			return { d = one.d + (two.d - one.d) * k, x = one.x + (two.x - one.x) * k, y = one.y + (two.y - one.y) * k }
		end
		local from: Spot, to: Spot = mix(mix(p1, p2, pan), p3, wideShot), mix(mix(l1, l2, pan), l3, wideShot)
		-- pos и look считаются от саней, а кадры выезда от линии.
		local eyeAt, aimAt = mix(from, { d = pos.d + d, x = pos.x, y = pos.y }, e), mix(to, { d = look.d + d, x = look.x, y = look.y }, e)
		-- По дуге слева от своей упряжки, над обочиной: зверей не задевает.
		pos = { d = eyeAt.d - d, x = eyeAt.x - 52 * bend, y = eyeAt.y + hill * (1 - wideShot) + 22 * bend }
		look = { d = aimAt.d - d, x = aimAt.x, y = aimAt.y }
		want = 50 + (want - 50) * e + 8 * wideShot * (1 - e)
		rate = 60
	end
	pos.x += lane
	look.x += lane
	put(cam, dt, d + (if s.i == 2 then Ghost.FORE else 0), pos, look, want, rate, if s.gone < 0 and clock > 0 then -vx / 1500 else 0)
end

-- Где я был t секунд назад по общим часам: по прошлым кадрам.
local function past(t: number): number
	for i = #mine, 2, -1 do
		local a, b = mine[i - 1], mine[i]
		if a.t <= t then
			local f = if b.t > a.t then math.clamp((t - a.t) / (b.t - a.t), 0, 1) else 1
			return a.d + (b.d - a.d) * f
		end
	end
	return if mine[1] then mine[1].d else 0
end

-- Экран уже тёмный: камера переходит к сопернику, дорога вокруг него построена. Экран открывается на следующем кадре.
local function turnTo()
	watching, turning = true, false
	eye, aim = nil, nil
	Hud.riding(false)
	DuelTrack.fill(ghost.d + Ghost.FORE)
end
-- Пойман первым: смотрю на второго.
local function spectate()
	turning = true
	Hud.fade(function()
		if phase ~= "ride" or outcome then
			turning = false
			return
		end
		turnTo()
		DuelHud.waiting(info.name, function()
			Net.Request("Duel.Leave")
			DV.leave()
		end)
		task.wait()
	end)
end
-- Соперника поймали далеко за спиной: перед пьедесталом та же поимка крупно, с середины прыжка.
local function again()
	replay = 1
	DuelHud.stop()
	Hud.fade(function()
		if phase ~= "ride" then
			return
		end
		Hud.hush()
		turnTo()
		local g = him.guard
		if not g.rig then
			DuelTrack.on(2)
			g.spawn(info.his, 1, nil, true)
			DuelTrack.on()
		end
		g.lead, g.x = 46, ghost.x + him.swing * 14
		g.pounce(him.swing)
		him.gone, him.held, him.party.cower = if g.halt then 0 else 0.3, 0, 0
		DuelTrack.open(2, ghost.d - Sim.ROOM.caught[1], ghost.d + Sim.ROOM.caught[2])
		replay = 2
		task.wait()
	end)
end

local function podium()
	phase = "podium"
	Hud.riding(false)
	DuelHud.stop()
	local r = outcome
	Hud.fade(function()
		if phase ~= "podium" then
			return
		end
		Hud.hush()
		local who = charOf(info.id) or Env.player.Character
		local hisTeam, myTeam = Party.parse(info.team), Party.parse(Env.player:GetAttribute("Team") :: string?)
		sweep()
		local sides = { { who = nil :: Model?, team = myTeam }, { who = who, team = hisTeam } }
		if r.left then
			table.remove(sides, 2)
		end
		DuelEnd.start(sides :: any, if r.result == "lost" then info.his else info.world, if r.result == "won" then 1 elseif r.result == "lost" then 2 else 0)
	end)
	task.wait(if Env.test then 0 else 2.6)
	local show = DV.show
	if phase == "podium" and show then
		show(r, { id = info.id, name = info.name })
	end
end

-- real: сколько прошло на самом деле. Телефон замирает на полсекунды, а часы гонки идут: сани проезжают всё это время.
function DV.update(real: number)
	if phase == "off" then
		return
	end
	local dt = math.min(real, 0.1) -- шаг для поз и камеры
	park(true)
	-- Связь пропала, и сервер молчит: в лагерь, а не ждать вечно.
	quiet = if goAt and clock < Rules.TIME + Rules.GRACE + 6 or phase == "podium" then 0 else quiet + real
	if quiet > 25 or goAt and quiet > 2 then
		quiet = -1e9
		task.spawn(DV.leave)
	end
	if phase == "podium" then
		if me == nil then
			DuelEnd.update(dt)
			return
		end
	end
	-- Общие часы. Свой ход плавный, к серверу подтягивается понемногу.
	if goAt then
		clock += real
		local off = DV.now() - goAt - clock
		clock += if math.abs(off) > 1 then off else off * math.min(1, dt * 2)
	end
	local c = clock + LEAD
	if clock < 0 then
		-- До старта.
		local d, v = lineUp(c, 0)
		local hd, hv = lineUp(c, LATE)
		ready(me, c)
		ready(him, c)
		for _, s in { me, him } do
			if c > GUARD and not s.guard.rig then
				DuelTrack.on(s.i)
				s.guard.spawn(if s.i == 1 then info.world else info.his, 1, nil, true)
				s.guard.side = if s.i == 1 then -1 else 1
				local step = s.guard.rig.anim.onStep
				s.guard.rig.anim.onStep = if s.i == 1 then step else nil -- тряска и топот только от своего
				DuelTrack.on()
				if s.i == 1 then
					Sound.voice(s.guard.rig.id, "roar")
				end
			end
		end
		-- Прижались к снегу, когда хранители приземлились, и приподнялись к старту.
		local fright = if c > GUARD + 0.9 and c < 5.2 then 0.3 else 0
		me.party.cower += (fright - me.party.cower) * (1 - math.exp(-dt * 8)) + me.party.cower * 9 * dt
		him.party.cower += (fright - him.party.cower) * (1 - math.exp(-dt * 8)) + him.party.cower * 9 * dt
		DuelTrack.update(dt, { d = d, t = 0 }, { d = hd - Ghost.FORE, t = 0 })
		draw(me, dt, sim, d, 0, 0, v, 0, 0)
		draw(him, dt, ghost.s, hd - Ghost.FORE, 0, 0, hv, 0, 60)
		Sound.ride(math.max(v, 20), false)
		if v > 8 and c > STOP * 0.45 and c < STOP then
			dust(me, 1)
			dust(him, 1)
		end
		camera(dt, me, sim, d, 0, 0, v, 0, 0)
		local left = math.ceil(-clock)
		if left <= Rules.COUNT and left < counted and c > TURN - 0.2 then
			counted = left
			DuelHud.count(tostring(left))
			Sound.play("near", 0.8 + 0.12 * (3 - left))
			Fx.shake(0.5)
		end
		DuelHud.name(if c > 1.15 and c < TURN - 0.1 then info.name else nil)
		Controls.read()
		return
	end
	if not ran then
		ran = true
		phase = "ride"
		ready(me, 99)
		ready(him, 99)
		DuelHud.name(nil)
		if plate then
			(plate:FindFirstChildOfClass("BillboardGui") :: BillboardGui).Enabled = true
		end
		Controls.read()
		Hud.riding(true)
		DuelHud.start(info.id, (Env.player :: any).UserId, info.world, info.his)
		DuelHud.count(L.t("duel_go"), true)
		Sound.play("nitro")
		Fx.shake(1.8)
		dust(me, 24)
		dust(him, 24)
	end

	local s = sim
	if me.gone < 0 then
		if outcome and not s.done then
			-- Сервер подвёл итог раньше: соперник пойман и остался позади, вышел, или телефон был свёрнут.
			me.gone = 0
			s.done = true
			Hud.riding(false) -- жать больше нечего
			if outcome.result == "won" then
				Hud.pop(L.t("duel_won"))
				Sound.play("win")
				confetti(s.d)
			end
		else
			local input = Controls.read() :: Sim.Input
			for _, piece in Rules.pieces(real, clock - s.t) do
				local step, eaten = Tape.write(tape, piece, piece, input)
				Tape.ride(s, step, eaten, function(state, events)
					react(me, state, events)
				end)
				if tape.age >= Rules.PIECE or tape.n >= Tape.MOST or s.caught or s.done then
					Net.Send("Duel.Tape", Tape.cut(tape, s))
				end
				if s.caught or s.done then
					break
				end
				input = { steer = 0, jump = false, nitro = false } :: Sim.Input -- нажатое до замирания на всё время не растягивается
			end
		end
		table.insert(mine, { t = s.t, d = s.d })
		if #mine > 400 then
			table.remove(mine, 1)
		end
	else
		me.gone += dt
	end
	if s.done and me.gone >= 0 then
		-- Время вышло: сани докатываются, каюр машет рукой.
		me.coast += s.v * dt
		s.v *= math.exp(-dt * 0.9)
		s.vx, s.y = s.vx * math.exp(-dt * 6), s.y * math.exp(-dt * 7)
		me.wave = 1
	end
	-- Соперник.
	local g = ghost
	if outcome and not g.ended and settled > (if watching or turning then 0.6 else 1.5) then
		-- Гонка решена раньше минуты, и лента его больше не придёт: он тоже докатывается.
		g.ended, g.s.done = true, true
		DuelHud.waiting()
		if watching and outcome.result == "lost" then
			Hud.pop(L.t("duel_his", info.name))
			Sound.play("win", nil, 0.6)
		end
	end
	if not g.ended then
		-- Долгий кадр режется: пружина соперника короткого шага ждёт.
		local n = math.clamp(math.ceil(real * 30), 1, 30)
		for i = 1, n do
			if not g.ended then
				Ghost.step(g, real / n, clock - real * (1 - i / n), function(state, events)
					react(him, state, events)
				end)
			end
		end
	else
		if him.gone < 0 then
			him.gone = 0
		end
		him.gone += dt
		if g.s.done then
			g.v *= math.exp(-dt * 0.9)
			g.d += g.v * dt
			g.vx, g.y = g.vx * math.exp(-dt * 6), g.y * math.exp(-dt * 7)
			him.wave = if outcome and outcome.left then 0 else 1
		end
	end
	local d = s.d + me.coast
	local delta = g.d + Ghost.FORE - d
	-- Итог подведён: на полосе те же метры, что будут на листе.
	gap = if outcome then outcome.mine - outcome.his elseif g.ended then s.d - g.s.d else Ghost.lead(s.d, if me.gone >= 0 then s.d else past(g.play), g.d)
	-- Он пойман, а я ещё еду: сколько осталось до победы.
	local left = if g.s.caught and me.gone < 0 and not outcome then Rules.goal(g.s.d) - s.d else nil
	if left and Rules.goal(g.s.d) <= s.d then
		left = nil -- уже выиграно: сервер вот-вот остановит гонку
	end
	-- Когда рядом, каюры поглядывают друг на друга.
	local near = math.clamp(1 - math.abs(delta) / 50, 0, 1)
	me.look = if (clock % 7) < 0.9 and near > 0.3 then -0.8 else 0
	him.look = if ((clock + 3) % 6) < 1 and near > 0.3 then 0.85 else 0

	DuelTrack.update(dt, { d = d, t = s.t }, { d = g.d, t = g.play }, if watching then g.d + Ghost.FORE else nil)
	if replay == 2 then
		him.gone -= dt * 0.25 -- повтор чуть медленнее: прыжок и удар лапы видно
	end
	-- При поимке время тянется, как в обычном заезде. Гонку соперника это не задерживает.
	local slow = if me.gone >= 0 and s.caught and not me.guard.halt and me.gone < Guard.STRIKE + 0.2 then 0.45 else 1
	if slow < 1 then
		me.gone = math.max(0, me.gone - dt * (1 - slow)) -- ниже нуля значит «ещё едет»
	end
	-- Кто далеко за камерой или за горизонтом, того не считаем.
	local ahead = if watching then -delta else delta
	local seen = ahead > -120 - him.party.length and ahead < 800
	if seen or not watching then
		draw(me, dt * slow, s, d, s.x, s.y, s.v, s.vx, 0)
	end
	if seen or watching then
		draw(him, dt, g.s, g.d, g.x, g.y, g.v, g.vx, math.abs(delta))
	end
	Alive.home = me.party.frame
	if plate then
		plate.CFrame = him.party.frame * CFrame.new(0, 7.5 + him.party.sled.size.Y * 0.5, 0)
	end
	if watching then
		camera(dt, him, g.s, g.d, g.x, g.y, g.v, g.vx, -delta)
		Sound.ride(g.v, g.y > 0.4)
	else
		camera(dt, me, s, d, s.x, s.y, s.v, s.vx, delta)
		if not s.caught then
			Sound.ride(s.v, s.y > 0.4)
		end
	end
	if not watching and phase == "ride" then
		Hud.run(s, dt, false)
	end
	DuelHud.run(dt, gap, left, Rules.TIME - clock, if me.gone < 0 and clock > 0.9 then { streak = s.combo, speed = s.v, sharp = s.nearCount, hits = s.crashes } else nil, s.caught, g.s.caught)
	-- Отстал так, что в кадре его нет: метка у правого края. Чем ближе, тем выше.
	local lost = -delta
	if phase == "ride" and not watching and me.gone < 0 and him.gone < 0 and lost > 30 then
		local at = Env.camera().CFrame:PointToObjectSpace((him.party.frame * CFrame.new(0, 4, -him.party.length * 0.8)).Position)
		local view = Env.view()
		local half = math.tan(math.rad(Env.camera().FieldOfView / 2)) * view.X / view.Y
		DuelHud.mark(dt, at.Z > -1 or at.X / -at.Z > half * 0.97, 1 - math.clamp((lost - 60) / 260, 0, 1))
	else
		DuelHud.mark(dt, false, 0)
	end

	-- Пойман раньше второго: досматриваю его гонку.
	if s.caught and me.gone > 2.3 and not watching and not turning and not g.ended and not outcome then
		task.spawn(spectate)
	end
	if outcome and phase == "ride" then
		settled += dt
		-- Дать доиграть его ленте и моей сцене.
		local mineDone = me.gone > (if s.caught then 2.2 elseif outcome.result == "won" then 1.9 else 1.2)
		local hisDone = outcome.left or g.ended and him.gone > (if g.s.caught then 1.6 elseif watching then 1.7 else 0.8)
		if replay == 2 then
			if him.gone > Guard.STRIKE + 0.85 then
				task.spawn(podium)
			end
		elseif replay == 0 and not turning and mineDone and (hisDone or settled > 4) then
			task.spawn(if outcome.result == "won" and g.s.caught and not outcome.left then again else podium)
		end
	end
end

-- На сколько метров я впереди по полосе: для проверок и записи.
function DV.lead(): number
	return gap
end

return DV
