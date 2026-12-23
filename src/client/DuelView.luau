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
local DuelTrack = require(script.Parent.DuelTrack)
local Env = require(script.Parent.Env)
local Fx = require(script.Parent.Fx)
local Ghost = require(script.Parent.DuelGhost)
local Guard = require(script.Parent.Guard)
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
	i: number, party: any, rider: DuelRider.Rider?, guard: any, gone: number, held: number, skid: number, swing: number, flight: boolean, hit: number, coast: number, bones: number, mood: Animator.Mood, look: number, wave: number,
}
local phase: Phase = "off"
local info: Info = nil :: any
local me: Side, him: Side = nil :: any, nil :: any
local sim: Sim.State = nil :: any
local ghost: Ghost.Ghost = nil :: any
local tape = Tape.new()
local clock = 0 -- сколько идёт гонка, до старта отрицательное
local goAt: number? = nil
local ran = false -- старт дан
local counted = 4
local mine: { { t: number, d: number } } = {} -- мой путь за последние секунды: с соперником сравнивается место в одну и ту же секунду
local gap = 0
local tall, away = 0, 0
type Spot = { d: number, x: number, y: number }
local eye: Spot?, aim: Spot? = nil, nil
local fov = 70
local watching = false -- пойман первым и смотрю гонку соперника
local outcome: any = nil -- итог с сервера
local quiet = 0 -- сколько секунд сервер должен был ответить и молчит
local settled = 0 -- сколько прошло с итога
local plate: BasePart? = nil
local lines: Folder? = nil
local LEAD, STOP = Rules.LEAD_IN, 2.05 -- выезд к линии длится STOP секунд
local BEHIND = 95 -- откуда выезжают
local TURN = 3.55 -- когда камера уходит за сани
local GUARD = 2.35 -- когда в кадр прыгают хранители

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

local function side(i: number, team: { Party.Member }, who: Model?, world: number, guard: any): Side
	DuelTrack.on(i)
	local party: any = Party.new(team, Rules.SLED)
	party.loud = i == 1
	DuelTrack.on()
	return { i = i, party = party, rider = DuelRider.new(who), guard = guard, gone = -1, held = 0, skid = 0, swing = 1, flight = false, hit = 0, coast = 0, bones = 0, mood = "idle", look = 0, wave = 0 }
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
	me = side(1, Party.parse(Env.player:GetAttribute("Team") :: string?), nil, new.world, Guard)
	him = side(2, Party.parse(new.team), charOf(new.id) or Env.player.Character, new.his, second())
	local top = 0
	for _, p in me.party.pets do
		top = math.max(top, p.rig.height)
	end
	local big, long = math.clamp((top - 7) / 7, 0, 1), math.clamp((me.party.length - 40) / 110, 0, 1)
	tall, away = 12 * big + 11 * long, 8 * big + 11 * long
	line(math.max(me.party.length, him.party.length) + 6)
	-- Имя над санями соперника.
	local anchor = Make.anchor(CFrame.identity, Rig.root)
	local g = Ui.new("BillboardGui", { Name = "Rival", Size = UDim2.fromScale(17, 3.6), LightInfluence = 0, MaxDistance = 420 }, anchor)
	Ui.text(g, new.name, UDim2.new(), UDim2.fromScale(1, 1), 40, { over = true, raw = true, color = Ui.C.yellow }).TextScaled = true
	plate = anchor
	tape, clock, goAt, ran, counted, gap, outcome, settled = Tape.new(), -LEAD, nil, false, 4, 0, nil, 0
	eye, aim, watching, quiet = nil, nil, false, 0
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
	DV.active, RunView.active = true, true
	if not rematch then
		Hud.show(false)
	end
	Hud.fade(function()
		build(new)
		Net.Send("Duel.Ready")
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
	if phase ~= "off" then
		Hud.fade(DV.stop)
	end
end

local function dust(s: Side, count: number)
	Fx.burst(s.party.frame, count, { color = Color3.new(1, 1, 1), size = 3, life = 0.5, speed = 24, smoke = true })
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
		elseif e.kind == "near" and own then
			Sound.play("near", 1 + math.min(1, (e.value or 1) * 0.06))
		elseif (e.kind == "rage" or e.kind == "shield_up") and item then
			DuelTrack.take(s.i, item.id, own)
			play(if e.kind == "rage" then "nitro" else "egg")
			if own then
				Hud.pop(L.t(e.kind), e.kind ~= "rage")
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
				play("roar", 1.2)
				if own then
					Hud.flash("FF3D4F")
				end
			elseif e.kind == "shield" and own then
				Hud.pop(L.t("shield"), true)
			end
		elseif e.kind == "boost" or e.kind == "nitro" then
			play(e.kind)
			shake(if e.kind == "nitro" then 2.5 else 1)
		elseif e.kind == "ramp" or e.kind == "jump" then
			s.flight = e.kind == "ramp"
			play("jump", if s.flight then 0.8 else nil)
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
			play("roar", 1.15)
			if own then
				eye, aim = nil, nil
				Sound.ride(nil)
				Sound.bend(0.55)
			elseif me.gone < 0 then
				-- Он уже далеко сзади, в кадре поимки не видно: говорю словами и дальним рёвом.
				Hud.pop(L.t("duel_out", info.name), true)
				Sound.play("roar", 0.9, 0.3)
			end
		elseif e.kind == "finish" then
			s.gone = 0
			s.flight = false
			play("win")
			if own then
				Hud.pop(L.t("duel_time"))
				for k = -1, 1, 2 do
					Fx.burst(Path.frame(DuelTrack.BASE + state.d + 45, k * 20, 8), 40, { color = Color3.fromHex("FFE04A"), color2 = Color3.fromHex("FF6BF2"), size = 2.6, life = 1.2, speed = 60, gravity = 40 })
				end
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
	if s.gone >= 0 and state and state.caught then
		p = if s.gone > Guard.STRIKE then { lean = 0.75, arm = 2.3, fold = 1.1, splay = -0.1, neck = -0.4 } else { lean = -0.15, arm = 1.5, turn = 1.2 * s.swing, neck = 0.1 }
	elseif s.wave > 0 then
		p = { arm = 2.7, splay = 0.25, neck = 0.15, lean = -0.1 }
	elseif s.hit > 0 then
		p = { lean = 0.55 * math.sin(s.hit * 9), arm = 1.5 + 0.5 * math.sin(s.hit * 14), splay = 0.35, neck = -0.2 }
	elseif y > 0.8 then
		p = { arm = 1.9, splay = 0.3, lean = -0.18, hip = 1.2, knee = 1.0 }
	elseif rushing then
		p = { lean = 0.5, arm = 1.5, fold = 0.1, neck = 0.35 }
	else
		p = { lean = 0.08, turn = math.clamp(-vx / 70, -0.5, 0.5) }
	end
	p.turn = (p.turn or 0) + s.look
	DuelRider.sit(r, dt, s.party:seatFrame() * CFrame.Angles(0, 0, math.clamp(-vx / 260, -0.22, 0.22)), p, if s.wave > 0 then 0.35 else 0)
end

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
		anim.act = if c < LEAD then function(o: any)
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
		local slide = 1 - (1 - math.min(1, t / (Guard.STRIKE + 0.15))) ^ 2
		local hit = math.clamp((t - Guard.STRIKE) / 0.12, 0, 1)
		party.pitch = 0.2 * hit + 0.02 * hit * math.sin(t * 31) * math.max(0.25, 1 - (t - Guard.STRIKE) / 3)
		party.cower += (hit - party.cower) * (1 - math.exp(-dt * 6))
		party:setFire(false)
		party:update(dt, d + s.skid * slide, x, 0, v * (1 - slide), 0, if hit > 0 then "idle" else "panic", nil, nil, nil)
		s.guard.catch(dt, t, state, d + s.skid * slide, party.frame, party.sled.size.Y * 0.34, party.seat.Z + 1.6)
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
	local pos: Spot = { d = -31 - away - danger * 22 - pair * 13 / wide, x = x * (0.62 + danger * 0.3) + other * pair * 15, y = 25 + tall + danger * 5 + pair * 6 + y * 0.35 }
	pos.x = s.guard.keepOff(pos.d, pos.x)
	local look: Spot = { d = 46 - tall * 0.3, x = x * 0.5 + other * pair * 23, y = 1 + y * 0.6 }
	local want = 61 + math.clamp((v - 60) / 140, 0, 1) * 7 + danger * 10 + (if state.nitro > 0 then 9 elseif state.boost > 0 then 5 else 0)
	local rate = 14
	if s.gone >= 0 and state.caught then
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
		-- Выезд снят спереди: обе упряжки в кадре, за ними пустая дорога, откуда прыгнут хранители. Потом дугой за свои сани.
		local c = clock + LEAD
		local e = smooth((c - TURN) / 1.25)
		local long = math.max(me.party.length, him.party.length)
		local mid = DuelTrack.GAP / 2
		-- Камера почти стоит у линии: упряжки подъезжают к ней, а не висят перед ней.
		local reach = long + 42 / wide - d * 0.7
		local front: Spot = { d = reach - 6 * smooth(c / 3), x = mid - 22 + 12 * smooth(c / 3.4), y = 9 }
		local a = { d = long * 0.1, x = mid, y = 7 + 7 * smooth((c - GUARD) / 0.8) }
		-- По дуге слева от своей упряжки, над обочиной: зверей не задевает.
		local bend = math.sin(e * math.pi)
		pos = { d = front.d + (pos.d - front.d) * e, x = front.x + (pos.x - front.x) * e - 52 * bend, y = front.y + (pos.y - front.y) * e + 22 * bend }
		look = { d = a.d + (look.d - a.d) * e, x = a.x + (look.x - a.x) * e, y = a.y + (look.y - a.y) * e }
		want = 58 + (want - 58) * e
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

-- Пойман или ушло время: сани докатываются, смотрю на второго.
local function spectate()
	watching = true
	Hud.riding(false)
	DuelHud.waiting(info.name, function()
		Net.Request("Duel.Leave")
		DV.leave()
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

function DV.update(dt: number)
	if phase == "off" then
		return
	end
	park(true)
	-- Связь пропала, и сервер молчит: в лагерь, а не ждать вечно.
	quiet = if goAt and clock < Rules.TIME + Rules.GRACE + 6 or phase == "podium" then 0 else quiet + dt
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
		clock += dt
		local real = DV.now() - goAt
		clock += if math.abs(real - clock) > 1 then real - clock else (real - clock) * math.min(1, dt * 2)
	end
	local c = clock + LEAD
	if clock < 0 then
		-- До старта.
		local d, v = lineUp(c, 0)
		local hd, hv = lineUp(c, 0.22) -- чуть позже меня: не строем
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
					Sound.play("roar", 1.05)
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
		if plate then
			plate.CFrame = him.party.frame * CFrame.new(0, 9, 0)
		end
		Controls.read()
		return
	end
	if not ran then
		ran = true
		phase = "ride"
		ready(me, 99)
		ready(him, 99)
		Controls.read()
		Hud.riding(true)
		DuelHud.start(info.id, (Env.player :: any).UserId)
		DuelHud.count(L.t("duel_go"), true)
		Sound.play("nitro")
		Fx.shake(1.8)
		dust(me, 24)
		dust(him, 24)
	end

	local s = sim
	if me.gone < 0 then
		if outcome and not s.done then
			-- Сервер подвёл итог раньше: телефон был свёрнут или соперник ушёл.
			me.gone = 0
			s.done = true
		else
			local input = Controls.read() :: Sim.Input
			local step
			step, input = Tape.write(tape, dt, dt, input)
			Tape.ride(s, step, input, function(state, events)
				react(me, state, events)
			end)
			if tape.age >= Rules.PIECE or tape.n >= Tape.MOST or s.caught or s.done then
				Net.Send("Duel.Tape", Tape.cut(tape, s))
			end
		end
		table.insert(mine, { t = clock, d = s.d })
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
	if not g.ended then
		Ghost.step(g, dt, clock, function(state, events)
			react(him, state, events)
		end)
	else
		if him.gone < 0 then
			him.gone = 0
		end
		him.gone += dt
		if g.s.done then
			g.v *= math.exp(-dt * 0.9)
			g.d += g.v * dt
			g.vx, g.y = g.vx * math.exp(-dt * 6), g.y * math.exp(-dt * 7)
			him.wave = 1
		end
	end
	local d = s.d + me.coast
	local delta = g.d + Ghost.FORE - d
	gap = if g.ended then s.d - g.s.d elseif me.gone >= 0 then s.d - (g.d + (if clock < 2.6 then Ghost.FORE else 0)) else past(clock - g.delay) - g.d - (if clock < 2.6 then (past(clock - g.delay) - g.d) * (1 - smooth(clock / 2.6)) else 0)
	-- Когда рядом, каюры поглядывают друг на друга.
	local near = math.clamp(1 - math.abs(delta) / 50, 0, 1)
	me.look = if (clock % 7) < 0.9 and near > 0.3 then -0.8 else 0
	him.look = if ((clock + 3) % 6) < 1 and near > 0.3 then 0.85 else 0

	DuelTrack.update(dt, { d = d, t = s.t }, { d = g.d, t = g.play }, if watching then g.d + Ghost.FORE else d)
	-- При поимке время тянется, как в обычном заезде. Гонку соперника это не задерживает.
	local slow = if me.gone >= 0 and s.caught and me.gone < Guard.STRIKE + 0.2 then 0.45 else 1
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
	DuelHud.run(dt, gap, Rules.TIME - clock, s.shields > 0, s.caught, g.s.caught)

	-- Пойман раньше второго: досматриваю его гонку.
	if s.caught and me.gone > 2.3 and not watching and not g.ended and not outcome then
		watching = true
		task.spawn(Hud.fade, function()
			if phase == "ride" then
				eye, aim = nil, nil
				spectate()
			else
				watching = false
			end
		end)
	end
	if outcome and phase == "ride" then
		settled += dt
		-- Дать доиграть его ленте и моей сцене.
		local mineDone = me.gone > (if s.caught then 2.2 else 1.2)
		local hisDone = outcome.left or g.ended and him.gone > (if g.s.caught then 1.6 else 0.8)
		if mineDone and (hisDone or settled > 3) then
			task.spawn(podium)
		end
	end
end

return DV
