--!strict
-- Спасение: Большой Бо отбивает сани у хранителя. Здесь время, камеры, упряжка и снег; позы Бо в Bo, хранитель в Fall.
-- warm готовит модели, play начинает, update ведёт хранителя, упряжку и камеру и один раз отдаёт true: это кадр толчка.
-- После толчка update зовут ещё немного: сцена за спиной доигрывает, а сани и камеру уже ведёт заезд. Кончается всё вызовом clear.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")
local Shared = ReplicatedStorage:WaitForChild("Shared")
local Sim = require(Shared:WaitForChild("Sim"))
local Track = require(Shared:WaitForChild("Track"))
local Zones = require(Shared:WaitForChild("Zones"))
local Env = require(script.Parent.Env)
local Rig = require(script.Parent.Rig)
local TrackView = require(script.Parent.TrackView)
local Guard = require(script.Parent.Guard)
local Path = require(script.Parent.Path)
local Make = require(script.Parent.Make)
local Fx = require(script.Parent.Fx)
local Sound = require(script.Parent.Sound)
local Puppet = require(script.Parent.Puppet)
local Bo = require(script.Parent.Bo)
local Act = require(script.Parent.BoRescue)
local Fall = require(script.Parent.Fall)
local Drift = require(script.Parent.Drift)

local Rescue = {
	rate = 1, -- во сколько раз время движения медленнее настоящего
}
export type Options = { s: Sim.State, party: any, zone: number, skid: number, skip: boolean }

local V = Vector3.new
local PUSH = 6.6 -- кадр толчка, на него приходится первая доля музыки заезда
local LEAP, HIT, FREE = 2.26, 3.05, 3.135 -- прыжок, удар, конец стоп-кадра
-- Звуки стоят на долях музыки: до толчка ровно четыре такта, такт 1,579 с.
local CUES: { { any } } = {
	{ 0.284, "bo_far" }, { 0.679, "bo_far" }, { 1.074, "bo_gallop" }, { 1.468, "bo_gallop" }, { 1.863, "bo_gallop" },
	{ LEAP, "bo_fly" }, { HIT, "bo_hit" }, { 3.837, "bo_fall" }, { 4.232, "bo_fall", 1.15 }, { 4.63, "bo_growl" }, { 5.42, "bo_hum" }, { 5.82, "bo_breath" }, { PUSH, "bo_push" },
}
local LAST = 6.1 -- пропуск переводит сюда: толчок виден всегда
local NEAR = 42 -- длиннее этого упряжка на время сцены подбирается: Бо перелетает её одним прыжком
local FAST = 130 -- быстрее этого он над ней не летит, лучше меньше замедления

-- Камеры: till конец плана, eye откуда, aim куда, в мерках сцены (вбок, вверх, вперёд от саней), fov угол. follow: aim считается от летящего хранителя.
type Shot = { till: number, eye: Puppet.Track, aim: Puppet.Track, fov: Puppet.Track, follow: number? }
local SHOTS: { Shot } = {
	{ till = 0.8, eye = { { 0, -16, 5.5, 16 }, { 0.8, -14, 6, 14.5 } }, aim = { { 0, 0, 11.5, -1 }, { 0.8, 0, 12.5, -1 } }, fov = { { 0, 52 }, { 0.8, 50 } } },
	{ till = 2.2, eye = { { 0.8, -23, 27, -36 }, { 2.2, -22, 25, -34 } }, aim = { { 0.8, 0, 12, 150 }, { 1.5, 0, 12, 110 }, { 2.2, 1, 17, 72 } }, fov = { { 0.8, 20 }, { 1.5, 26 }, { 2.2, 38 } } },
	{ till = 2.93, eye = { { 2.2, -12.5, 2.6, -6 }, { 2.93, -13.5, 2.4, -9 } }, aim = { { 2.2, 1, 15, 44 }, { 2.5, 2, 24, 36 }, { 2.93, 2, 36, 16 } }, fov = { { 2.2, 56 }, { 2.93, 66 } } },
	{ till = 3.4, eye = { { 2.93, -44, 11, -42 }, { 3.4, -46, 11, -46 } }, aim = { { 2.93, 0, 28, 6 }, { HIT, 0, 26, 2 }, { 3.4, 2, 20, -14 } }, fov = { { 2.93, 60 }, { HIT, 54 }, { 3.4, 62 } } },
	{ till = 4.5, eye = { { 3.4, -46, 12, -74 }, { 4.0, -46, 12, -104 }, { 4.5, -42, 13, -112 } }, aim = { { 3.4, 0, 17, 8 }, { 3.8, 0, 13, 8 }, { 4.5, 0, 9, 8 } }, fov = { { 3.4, 66 }, { 4.5, 56 } }, follow = 1 },
	{ till = 5.58, eye = { { 4.5, -25, 6, -129 }, { 5.58, -25, 6.5, -124 } }, aim = { { 4.5, 22, 19, -40 }, { 5.58, 19, 19, -40 } }, fov = { { 4.5, 46 }, { 5.58, 42 } } },
	{ till = 6.1, eye = { { 5.58, -13, 7, 9 }, { 6.1, -12, 7.4, 7.5 } }, aim = { { 5.58, 7, 19, -9 }, { 6.1, 6, 18, -9 } }, fov = { { 5.58, 62 }, { 6.1, 58 } } },
	{ till = 99, eye = { { 6.1, -37, 12, 5 }, { 6.6, -38, 14, 2 } }, aim = { { 6.1, 4, 17, -11 }, { 6.6, 3, 16, -8 } }, fov = { { 6.1, 58 }, { 6.6, 60 } } },
}

local now: Options? = nil
local t = 0
local whole: Bo.Bo? = nil -- великан с рябиной и снегирями
local bo: Act.Act? = nil -- его роль в сцене
local snow: Drift.Drift? = nil
local guard: Fall.Fall? = nil
local glow: Part? = nil
local tap: RBXScriptConnection? = nil
local skipped = false
local far = 0 -- докуда по дороге Бо уже расчистил
local base = 0 -- где на трассе стоят сани
local side0 = 0 -- и на сколько они сбоку
local rows: { { ahead: number, lane: number, near: number, by: number } } = {} -- места зверей: обычное и подобранное
local shift = 0 -- насколько ладонь качнула сани

local function place(x: number, y: number, z: number): CFrame
	return Path.frame(base + z, side0 + x, y)
end

-- Время движения отстаёт от настоящего: медленно в перелёте, стоит на ударе. slow: во сколько раз замедлен перелёт.
-- Камера, музыка и звук идут по настоящему, поэтому удар всегда на своей доле.
local rates: { { number } } = {}
local function timing(slow: number)
	rates = { { 0, 1 }, { 2.4, 1 }, { 2.5, slow }, { 2.84, slow }, { 2.95, 1 }, { HIT, 1 }, { HIT + 0.001, 0.03 }, { FREE, 0.03 }, { FREE + 0.02, 0.7 }, { 3.5, 1 }, { 99, 1 } }
end
timing(1)
local function clock(time: number): number
	local sum = 0
	for i = 1, #rates - 1 do
		local a, b = rates[i], rates[i + 1]
		if time <= a[1] then
			break
		end
		local e = math.min(time, b[1])
		sum += (2 * a[2] + (b[2] - a[2]) * (e - a[1]) / (b[1] - a[1])) / 2 * (e - a[1])
	end
	return sum
end

local function ease(u: number): number
	u = math.clamp(u, 0, 1)
	return u * u * (3 - 2 * u)
end

function Rescue.warm(_zone: number)
	if not bo then
		local w = Bo.new(48)
		whole, bo = w, Act.new(w.rig)
		w.rig:place(CFrame.new(0, -400, 0))
		Bo.step(w, 0.01)
		snow = Drift.new(Rig.root)
	end
end

-- Пока игрок решает: впереди тёплый свет, на каждый далёкий шаг снег у саней подпрыгивает.
function Rescue.tease(dt: number, time: number)
	local rig = Guard.rig
	if not rig then
		return
	end
	local d = Path.START_Z - rig:node("Body").Position.Z
	local g = glow
	if not g then
		g = Make.anchor(CFrame.identity, Rig.root)
		glow = g
		local light = Instance.new("PointLight")
		light.Color, light.Range, light.Shadows = Color3.fromHex("FFB45A"), 60, false
		light.Parent = g
	end
	local beat = time % 1.6;
	(g :: Part).CFrame = Path.frame(d + 60, 0, 14);
	((g :: Part):FindFirstChildOfClass("PointLight") :: PointLight).Brightness = math.min(1, time / 2) * (3 + 2 * math.exp(-beat * 5))
	if beat < dt then
		Sound.play("bo_far", 1)
		Fx.shake(0.5)
		Fx.burst(Path.frame(d + 16, 0, 0.5), 10, { color = Color3.new(1, 1, 1), size = 3, life = 0.6, speed = 12, smoke = true })
	end
end

-- Упряжка подбирается: ряды ближе, а длинная встаёт в две колонны.
local function gather(party: any): number
	table.clear(rows)
	local long = party.length
	local two = long * 0.78 > NEAR
	local ends = { 10, 10 }
	for _, p in party.pets do
		local r = { ahead = p.ahead, lane = p.lane, near = p.ahead * math.min(1, NEAR / long), by = p.lane }
		if two then
			local k = if ends[1] <= ends[2] then 1 else 2
			local size = math.max(p.rig.size.Z, 6) * 1.25
			r.near, r.by = ends[k] + size / 2, (if k == 1 then -9 else 9)
			ends[k] += size
		end
		table.insert(rows, r)
	end
	return if two then math.max(ends[1], ends[2]) else math.min(long, NEAR)
end
-- close 1: подобраны, 0: по местам. away: на сколько отойти вперёд. Сани ладонь качает, а звери стоят где стояли.
local function line(party: any, close: number, away: number)
	for i, p in party.pets do
		local r = rows[i]
		if r then
			p.ahead, p.lane = r.ahead + (r.near - r.ahead) * close + away - shift, r.lane + (r.by - r.lane) * close
		end
	end
end

function Rescue.play(o: Options)
	Rescue.warm(o.zone)
	now, t, skipped, shift = o, 0, false, 0
	base, side0 = o.s.d + o.skid, o.s.x
	far = base + 260
	local from = gather(o.party) + 20
	timing(math.clamp(((from - Act.HIT) / FAST - 0.275) / 0.445, 0.3, 1))
	local rig = Guard.rig
	if rig then
		guard = Fall.new(rig, place, clock)
	end
	Act.plan(bo :: Act.Act, { at = place, clock = clock, from = from, run = 106, hit = place(0, 17, -5).Position })
	-- Камера стоит за бордюром со стороны правой руки Бо: деревья и вал там убраны.
	TrackView.sweep(base - 170, base + 40, side0 - 42, 26)
	TrackView.span(base - 170, base + 300, false)
	if o.skip then
		tap = UserInputService.InputBegan:Connect(function(input: InputObject)
			local kind = input.UserInputType
			if kind == Enum.UserInputType.Touch or kind == Enum.UserInputType.MouseButton1 or input.KeyCode == Enum.KeyCode.Space or input.KeyCode == Enum.KeyCode.ButtonA then
				Rescue.skip()
			end
		end)
	end
end

-- К последним кадрам перед толчком: сам толчок и лицо Бо видны всегда.
function Rescue.skip()
	skipped = true
end

function Rescue.clear()
	if whole then
		Bo.destroy(whole)
	end
	if snow then
		Drift.destroy(snow)
	end
	if glow then
		glow:Destroy()
	end
	if tap then
		tap:Disconnect()
	end
	if guard then
		guard.rig.anim.act, guard.rig.anim.ease = nil, nil
	end
	if now then
		TrackView.span(-math.huge, math.huge, true)
	end
	now, whole, bo, snow, guard, glow, tap = nil, nil, nil, nil, nil, nil, nil
end

-- Кости Бо в мире: откуда сыплется снег и куда идёт пар.
local function bone(b: Act.Act, name: string): CFrame
	return b.doll.at[name] or b.doll.at[b.doll.root]
end

-- С рябины летят листья и ягоды.
local function shed(f: Drift.Drift, count: number)
	local tree = (whole :: Bo.Bo).tree
	for _, name in { "BunchA", "BunchB", "BunchC" } do
		Drift.puff(f, "leaf", tree:node(name), count)
		Drift.puff(f, "berry", tree:node(name), math.ceil(count / 2))
	end
end

-- Снегирь с рябины: на толчке слетает к саням, три секунды едет на носу, потом поднимается и отстаёт.
local SEAT = CFrame.new(0, 10, -5.6) * CFrame.Angles(0, math.pi, 0) -- на носу, лицом к игроку
local BOARD, LEAVE = PUSH + 0.75, PUSH + 3.75 -- сел, взлетел
local function ride(w: Bo.Bo, party: any)
	local bird: any = w.birds[1]
	if t < PUSH then
		bird.guest = nil
		return
	end
	local sit = party.frame * SEAT
	if not bird.guest then
		bird.start = bird.rig:node("Body") * CFrame.new(-bird.rig.nodes[1].home)
	end
	local u = math.clamp((t - PUSH) / (BOARD - PUSH), 0, 1)
	local away = math.max(0, t - LEAVE)
	local dip = math.exp(-math.max(0, t - BOARD) * 8) * (if t > BOARD then 1 else 0)
	u = u * u * (3 - 2 * u)
	local to = bird.start:Lerp(sit, u) + V(0, 7 * math.sin(math.pi * u) - 0.5 * dip, 0)
	bird.guest = to * CFrame.new(-6 * away, 26 * away * away + 5 * away, 34 * away * away) * CFrame.Angles(-0.3 * dip, 0, 0)
	bird.spread = math.max(math.clamp((1 - u) * 6, 0, 1), math.clamp(away * 8, 0, 1))
end

-- Удары по земле, снег с плеч, кольцо удара, борозда. was и t: настоящее время прошлого и этого кадра.
local function weather(b: Act.Act, f: Drift.Drift, was: number, a0: number, a1: number)
	local function hits(second: number): boolean
		return was < second and t >= second
	end
	for _, s in b.steps do
		local when = clock(s[1])
		if a0 < when and a1 >= when then
			local at = place(s[2], 0.1, s[3]) * CFrame.Angles(0, math.pi, 0)
			local power = s[4] :: number
			Drift.print(f, at, if s[5] then 9.5 else 10.5, if s[5] then 11 else 12)
			if power > 0 then
				Drift.ring(f, at, 6, 8, math.floor(1 + power * 2))
				Drift.throw(f, at.Position + V(0, 1, 0), at.LookVector * 14 + V(0, 20, 0) * power, 34, math.floor(5 * power), 1.7, at.Position.Y)
				Fx.shake(power * math.clamp(1.6 - s[3] / 110, 0.35, 1.7))
				for _, name in { "SnowL", "SnowR" } do
					local top = bone(b, name) * CFrame.new(0, 5, 0)
					Drift.puff(f, "dust", top, 5)
					Drift.throw(f, top.Position, V(0, 9, 0) - at.LookVector * 6, 22, math.ceil(2 * power), 1.2, at.Position.Y)
				end
				shed(f, math.ceil(3 * power))
			end
		end
	end
	-- Бо ещё не видно, а дорога у саней уже подпрыгивает.
	for i, second in { 0.284, 0.679 } do
		if hits(second) then
			for side = -1, 1, 2 do
				local at = place(9 * side, 0.2, 6)
				Drift.puff(f, "dust", at, 10)
				Drift.throw(f, at.Position, V(0, 11 + 5 * i, 0), 14, 6, 0.8, at.Position.Y)
			end
		end
	end
	local g = guard
	if hits(HIT) then
		-- Кольцо повёрнуто к камере и стоит за телами: удар на его фоне виден, а не закрыт им.
		local at = b.stage and CFrame.lookAt(b.stage.hit, b.stage.hit + place(0, 0, 0).LookVector) or CFrame.identity
		for i = 1, 22 do
			Drift.puff(f, "cloud", at * CFrame.new(9, 0, 0) * CFrame.Angles(i / 22 * math.pi * 2, 0, 0) * CFrame.new(0, 11, 0), 2)
		end
		Drift.throw(f, b.stage and b.stage.hit or Vector3.zero, -place(0, 0, 0).LookVector * 55 + V(0, 14, 0), 90, 16, 1.2, place(0, 0, -20).Position.Y)
		for _, name in { "SnowL", "SnowR" } do
			local top = bone(b, name) * CFrame.new(0, 4, 0)
			Drift.puff(f, "dust", top, 22)
			Drift.throw(f, top.Position, V(0, 12, 0), 40, 6, 1.5, place(0, 0, 0).Position.Y)
		end
		shed(f, 10)
		Fx.shake(7)
	end
	if g and g.on then
		for i, second in { Fall.LAND, Fall.AGAIN } do
			if hits(second) then
				local at = place(0, 0.1, Path.START_Z - g.at.Z - base)
				at = CFrame.new(g.at.X, at.Position.Y, g.at.Z) * at.Rotation
				Drift.ring(f, at, 9, 12, if i == 1 then 4 else 3)
				Drift.throw(f, at.Position, -at.LookVector * 40 + V(0, 34, 0), 60, if i == 1 then 20 else 14, 1.3, at.Position.Y)
				Fx.smash(at, Zones.list[(now :: Options).zone].edge, -at.LookVector * 40)
				Fx.shake(if i == 1 then 3.4 else 2.2)
			end
		end
		if t > Fall.LAND and t < Fall.STOP then
			local z = Path.START_Z - g.at.Z - base
			local at = place(0, 0.1, z)
			local on = t < 3.95 or t > Fall.AGAIN - 0.03
			if on then
				at = CFrame.new(g.at.X, at.Position.Y, g.at.Z) * at.Rotation
				Drift.puff(f, "puff", at * CFrame.new((math.random() - 0.5) * 8, 1, -8), 2)
				if not (f :: any).mark or ((f :: any).mark - at.Position).Magnitude > 5 then
					(f :: any).mark = at.Position
					Drift.print(f, at, 11, 9)
				end
			end
		end
	end
	if t > 5.8 and t < 6.0 then
		Drift.puff(f, "breath", bone(b, "Jaw") * CFrame.new(0, -1, -7) * CFrame.Angles(-math.pi / 2 - 0.3, 0, 0), 1)
	end
end

local function film(dt: number)
	local shot = SHOTS[#SHOTS]
	for _, s in SHOTS do
		if t < s.till then
			shot = s
			break
		end
	end
	local x, y, z = Puppet.at(shot.eye, t)
	local ax, ay, az = Puppet.at(shot.aim, t)
	local eye = place(x, y, z).Position
	local aim = place(ax, ay, az).Position
	if shot.follow and guard then
		aim = V(guard.at.X, aim.Y, guard.at.Z - az)
	end
	local cam = Env.camera()
	cam.CFrame = CFrame.lookAt(eye, aim) * Fx.shakeOffset(dt)
	cam.FieldOfView = (Puppet.at(shot.fov, t))
end

function Rescue.update(dt: number): boolean
	local o, b, f = now, bo, snow
	if not o or not b or not f then
		return true -- сцены нет: сани не должны застрять
	end
	local was = t
	t += dt
	if skipped and t > 1.5 and t < LAST then
		was, t = LAST - dt, LAST
		Puppet.rest(b.doll)
	end
	local s, party = o.s, o.party
	local pushed = was >= PUSH
	for _, cue in CUES do
		if was < cue[1] and t >= cue[1] then
			Sound.play(cue[2], cue[3] or 1)
		end
	end
	local a0, a = clock(was), clock(t)
	local da = a - a0
	Rescue.rate = da / dt

	-- Хранитель держит сани до конца стоп-кадра, потом летит сам.
	local g = guard
	if g then
		if t < FREE then
			Fall.pose(g, t)
			Guard.catch(da, 9, s, base, party.frame, party.sled.size.Y * 0.34, party.seat.Z + 1.6)
			g.at = g.rig:node("Chest").Position
			if t < HIT + dt then
				(b.stage :: Act.Stage).hit = Fall.touch(g.rig)
			end
		else
			if not g.on then
				Fall.launch(g, Guard.at)
			end
			Fall.step(g, t, a, da)
		end
	end
	Act.step(b, a, da)
	local w = whole :: Bo.Bo
	w.fly = t > HIT - 0.28 and t < 5.6
	ride(w, party)
	Bo.step(w, da)
	for _, cut in { 0.8, 5.58 } do
		if was < cut and t >= cut then
			Puppet.rest(b.doll)
		end
	end
	if was < 4.5 and t >= 4.5 then
		Drift.hush(f)
	end

	-- Всё, что стоит у Бо на дороге, разлетается.
	local z = Path.START_Z - bone(b, "Chest").Position.Z - base
	if t < LEAP + 0.2 and base + z < far then
		for index = math.floor((base + z - 12) / Track.CHUNK), math.floor(far / Track.CHUNK) do
			for _, item in Sim.chunk(s, index) do
				local there = if item.d > base + z - 12 and item.d <= far and item.kind ~= "coin" and item.kind ~= "egg" then TrackView.take(item.id) else nil
				if there then
					Fx.smash(there, Zones.list[item.zone].edge, V(0, 0, 90))
				end
			end
		end
		far = base + z - 12
	end
	weather(b, f, was, a0, a)
	Drift.step(f, da, Rescue.rate)
	if pushed then
		return false
	end
	if t >= PUSH then
		TrackView.span(-math.huge, math.huge, true) -- камера сейчас смотрит вбок: возвращение не видно
	end

	-- Сани: вздрагивают на далёких шагах, на ударе нос падает и качается, ладонь поправляет и откатывает перед толчком.
	local jolt = 0
	for _, second in { 0.284, 0.679, 1.074, 1.468, 1.863 } do
		if t > second then
			jolt = math.max(jolt, math.sin(math.pi * math.min(1, (t - second) / 0.16)))
		end
	end
	local free = math.max(0, t - FREE)
	party.pitch = (if t < FREE then 0.2 else 0.2 * math.exp(-free * 7) * math.cos(free * 17)) + (if t > 5.8 and t < 6.1 then 0.03 * math.sin((t - 5.8) / 0.3 * math.pi) else 0)
	party.pitch *= 1 - ease((t - 6.1) / 0.3)
	party.cower = 1 - ease((t - 3.5) / 0.9)
	shift = if t < 6.3 then 0 elseif t < 6.45 then -1.4 * ease((t - 6.3) / 0.15) else -1.4 * (1 - math.clamp((t - 6.45) / 0.15, 0, 1) ^ 2)
	if t >= PUSH then
		shift = 0
	end
	-- На плане с лицом камера стоит среди упряжки: звери отходят, чтобы хвост не закрыл Бо.
	line(party, if t >= 0.8 and t < 6.1 then 1 else 0, if t >= 5.58 and t < 6.1 then 16 else 0)
	party:setFire(false)
	party:update(da, base + shift, s.x, 0.3 * jolt, 0, 0, "idle")
	film(dt)
	return t >= PUSH
end

return Rescue
