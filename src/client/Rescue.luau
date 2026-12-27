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
local Ways = require(script.Parent.BoWays)
local Fall = require(script.Parent.Fall)
local Drift = require(script.Parent.Drift)

local Rescue = {
	rate = 1, -- во сколько раз время движения медленнее настоящего
}
export type Options = { s: Sim.State, party: any, zone: number, skid: number, skip: boolean }

local V = Vector3.new
local PUSH = 6.6 -- кадр толчка, на него приходится первая доля музыки заезда
local LEAP, HIT, THAW, CUT = 2.26, 3.05, 3.135, Act.CUT -- прыжок, удар, конец стоп-кадра, склейка к саням
-- Звуки стоят на долях музыки: до толчка ровно четыре такта, такт 1,579 с. Что звучит между прыжком и вставанием, знает приём.
local CUES: { { any } } = {
	{ 0.284, "bo_far" }, { 0.679, "bo_far" }, { 1.074, "bo_gallop" }, { 1.468, "bo_gallop" }, { 1.863, "bo_gallop" },
	{ CUT, "bo_hum" }, { 5.82, "bo_breath" }, { PUSH, "bo_push" },
}
local WARM: { [number]: number } = { [6] = 3, [7] = 4, [8] = 4 } -- яркость тёплого света на лице Бо у саней по мирам
local LAST = 6.1 -- пропуск переводит сюда: толчок виден всегда
local NEAR = 42 -- длиннее этого упряжка на время сцены подбирается: Бо перелетает её одним прыжком
local FAST = 130 -- быстрее этого он над ней не летит, лучше меньше замедления

-- Общие планы; между скачкой и противостоянием камеры ставит приём. Все стоят со стороны плюса: упряжка бежит вправо, хранитель слева.
local OPEN: { Ways.Shot } = {
	{ till = 0.8, eye = { { 0, 16, 5.5, 16 }, { 0.8, 14, 6, 14.5 } }, aim = { { 0, 0, 11.5, -1 }, { 0.679, 0, 12.4, -1 }, { 0.8, 0, 12.5, 0.4 } }, fov = { { 0, 52 }, { 0.8, 50 } } },
	{ till = 2.2, eye = { { 0.8, 23, 27, -36 }, { 2.2, 22, 25, -34 } }, aim = { { 0.8, 0, 12, 150 }, { 1.5, 0, 12, 110 }, { 2.2, -1, 20, 72 } }, fov = { { 0.8, 22 }, { 1.5, 23 }, { 2.2, 27 } } },
}
local CLOSE: { Ways.Shot } = {
	-- Из-за спины хранителя: он поднимается у края кадра, а Бо рявкает прямо на него и на камеру.
	{ till = CUT, back = true, eye = { { 4.7, 34, 9, -44 }, { CUT, 33, 9, -41 } }, aim = { { 4.7, 6, 20, 48 }, { CUT, 6, 20, 48 } }, fov = { { 4.7, 44 }, { CUT, 42 } } },
	{ till = LAST, eye = { { CUT, -13, 7, 9 }, { 6.1, -12, 7.4, 7.5 } }, aim = { { CUT, 7, 19, -9 }, { 6.1, 6, 18, -9 } }, fov = { { CUT, 62 }, { 6.1, 58 } } },
	{ till = 99, eye = { { 6.1, -37, 12, 5 }, { 6.6, -38, 14, 2 } }, aim = { { 6.1, 4, 17, -11 }, { 6.6, 3, 16, -8 }, { 7.1, 3, 17, -9 } }, fov = { { 6.1, 58 }, { 6.6, 60 } } },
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
local m, m2 = 1, 1 -- зеркало сцены: до склейки у саней и после
local way: Ways.Way = Ways.slap
local shots: { Ways.Shot } = {}
local cues: { { any } } = CUES
local perch = CFrame.identity -- место снегиря на носу саней
local trail: Vector3? = nil -- докуда дошла борозда
local rows: { { ahead: number, lane: number, near: number, by: number } } = {} -- места зверей: обычное и подобранное
local shift = 0 -- насколько ладонь качнула сани
local crest = 0 -- рост самого рослого зверя с той стороны, где стоит камера

local function place(x: number, y: number, z: number): CFrame
	return Path.frame(base + z, side0 + x, y)
end

-- Время движения отстаёт от настоящего: медленно в перелёте, стоит на ударе. slow: во сколько раз замедлен перелёт.
-- Камера, музыка и звук идут по настоящему, поэтому удар всегда на своей доле.
local rates: { { number } } = {}
local function timing(slow: number)
	local a, b = way.slow[1], way.slow[2]
	rates = { { 0, 1 }, { a - 0.1, 1 }, { a, slow }, { b, slow }, { b + 0.07, 1 }, { HIT + 0.034, 1 }, { HIT + 0.035, 0.03 }, { THAW, 0.03 }, { THAW + 0.02, 0.7 }, { 3.5, 1 }, { 99, 1 } }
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

function Rescue.warm(zone: number)
	if not bo then
		local w = Bo.new(48)
		w.stage = true
		whole, bo = w, Act.new(w.rig)
		w.rig:place(CFrame.new(0, -400, 0))
		Bo.step(w, 0.01)
		snow = Drift.new(Rig.root, Zones.list[zone].ground)
	end
end

-- Тёплый свет Бо: сначала впереди на дороге, потом у саней на его лице.
local function lamp(at: CFrame, bright: number)
	local g = glow
	if not g then
		g = Make.anchor(CFrame.identity, Rig.root)
		glow = g;
		(g :: Part).Name = "BoLamp" -- по имени его находит запись клипа
		local light = Instance.new("PointLight")
		light.Color, light.Range, light.Shadows = Color3.fromHex("FFB45A"), 60, false
		light.Parent = g
	end
	(g :: Part).CFrame = at;
	((g :: Part):FindFirstChildOfClass("PointLight") :: PointLight).Brightness = bright
end

-- Пока игрок решает: впереди тёплый свет, на каждый далёкий шаг снег у саней подпрыгивает.
function Rescue.tease(dt: number, time: number)
	local rig = Guard.rig
	if not rig then
		return
	end
	local d = Path.START_Z - rig:node("Body").Position.Z
	local beat = time % 1.6
	lamp(Path.frame(d + 60, 0, 14), math.min(1, time / 2) * (3 + 2 * math.exp(-beat * 5)))
	if beat < dt then
		Sound.play("bo_far", 1)
		Fx.shake(0.5)
		Fx.burst(Path.frame(d + 16, 0, 0.5), 10, { color = Color3.new(1, 1, 1), size = 3, life = 0.6, speed = 12, smoke = true })
	end
end

-- Упряжка подбирается: ряды ближе, а длинная встаёт в две колонны.
local function gather(party: any): number
	table.clear(rows)
	crest = 0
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
		if r.by * m > -2 then
			crest = math.max(crest, p.rig.height)
		end
		table.insert(rows, r)
	end
	return if two then math.max(ends[1], ends[2]) else math.min(long, NEAR)
end
-- Крылья зверь держит сложенными: раскрытые закрыли бы камере перелёт Бо.
local function tuck(o: any): number?
	o.spread -= 5
	return nil
end
-- close 1: подобраны, 0: по местам. away: на сколько отойти вперёд. Сани ладонь качает, а звери стоят где стояли.
local function line(party: any, close: number, away: number)
	for i, p in party.pets do
		local r = rows[i]
		if r then
			p.rig.anim.tweak = if close > 0 and t < 2.9 then tuck else nil
			p.ahead, p.lane = r.ahead + (r.near - r.ahead) * close + away - shift, r.lane + (r.by - r.lane) * close
		end
	end
end

-- Где у саней нос: доля длины и высоты корпуса, на которой плоско. Сани разные, сетка у каждых своя.
local NOSE: { [string]: { number } } = {
	sled_husky = { -0.28, 0.185 }, sled_start = { -0.245, 0.255 }, sled_moss = { -0.36, 0.28 }, sled_crystal = { -0.35, 0.26 }, sled_sun = { -0.35, 0.39 }, sled_candy = { -0.3, 0.17 },
	sled_lava = { -0.34, 0.3 }, sled_shroom = { -0.38, 0.15 }, sled_comet = { -0.32, 0.35 }, sled_yeti = { -0.26, 0.23 }, sled_aurora = { -0.32, 0.48 }, sled_drakkar = { -0.3, 0.37 },
}
local function nose(party: any): CFrame
	local rig = party.sled
	local spec, body = NOSE[rig.id], rig.model:FindFirstChild("Body__Skin", true)
	local at = CFrame.new(0, 6.5, -4.5)
	if spec and body then
		at = party.frame:Inverse() * CFrame.new((body.CFrame * CFrame.new(0, spec[2] * body.Size.Y, spec[1] * body.Size.Z)).Position)
		at = CFrame.new(at.Position)
	end
	return at * CFrame.Angles(0, math.pi, 0) -- лицом к игроку
end

function Rescue.play(o: Options)
	Rescue.warm(o.zone)
	now, t, skipped, shift = o, 0, false, 0
	base, side0 = o.s.d + o.skid, o.s.x
	far = base + 260
	local rig = Guard.rig
	way = Ways[if rig then Fall.kind(rig).way else "slap"]
	-- Камера стоит над дорогой, а не в лесу: с той стороны, где до обочины дальше. Хранитель держит сани другой.
	m = Guard.side
	local from = gather(o.party) + 20
	local turned = if way.flip then -m else m
	m2 = if side0 > 8 then -1 else 1 -- у саней лицо к солнцу, пока Бо помещается на дороге
	timing(math.clamp(((from - Act.HIT) / FAST - 0.235) / 0.485, 0.3, 1))
	local spot = Vector3.zero
	if rig then
		guard = Fall.new(rig, place, clock, turned, way.free)
		local at = place(0, 0, 0):PointToObjectSpace(Fall.touch(rig, turned))
		spot = V(at.X * turned, at.Y, -at.Z)
	end
	local stand = if rig then Fall.kind(rig).stand else "stomp"
	Act.plan(bo :: Act.Act, { at = place, clock = clock, m = turned, m2 = m2, from = from, run = 106, spot = spot, hit = place(0, 17, -5).Position, turn = CFrame.identity, way = if rig then Fall.kind(rig).way else "slap", stand = stand, mend = if rig then Fall.kind(rig).mend else "tilt" })
	shots, cues = {}, {}
	for _, list in { OPEN, way.shots, CLOSE } do
		table.move(list, 1, #list, #shots + 1, shots)
	end
	for _, list: { { any } } in { CUES, way.cues } do
		table.move(list, 1, #list, #cues + 1, cues)
	end
	if stand ~= "hush" then
		table.insert(cues, { 4.95, "bo_growl" })
	end
	trail = nil
	perch = nose(o.party)
	-- Камера стоит за бордюром: деревья и вал там убраны. Последний план с другой стороны.
	TrackView.sweep(base + way.bars, base + 40, side0 + 50 * m, 34)
	TrackView.sweep(base - 60, base + 40, side0 - 38 * m2, 24)
	TrackView.span(base - 170, base + 300, false)
	TrackView.open(base - 170, base) -- проеханное стояло бы прозрачной плитой перед камерой за спиной хранителя: поимка чистит только 80 назад
	TrackView.fill(base - Sim.ROOM.road[1], base + Sim.ROOM.road[2])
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

-- Можно ли сейчас пропустить касанием: строка об этом внизу экрана.
function Rescue.canSkip(): boolean
	return tap ~= nil and not skipped and t > 1.5 and t < LAST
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
		guard.rig.anim.tweak, guard.rig.anim.ease = nil, nil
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
local BOARD, LEAVE = PUSH + 0.75, PUSH + 3.75 -- сел, взлетел
local function ride(w: Bo.Bo, party: any)
	local bird: any = w.birds[1]
	if t < PUSH then
		bird.guest = nil
		return
	end
	local sit = party.frame * perch
	if not bird.guest then
		bird.start = bird.rig:node("Body") * CFrame.new(-bird.rig.nodes[1].home)
	end
	local u = math.clamp((t - PUSH) / (BOARD - PUSH), 0, 1)
	local away = math.max(0, t - LEAVE)
	-- Сел: присел на 0,8 stud за 0,08 с и выпрямился. Перед взлётом приседает снова.
	local dip = math.max(ease((t - BOARD) / 0.08) * (1 - ease((t - BOARD - 0.08) / 0.3)), ease((t - LEAVE + 0.12) / 0.1) * (1 - ease(away / 0.1)))
	party.pitch = if away > 0 then 0 else -0.035 * dip -- нос саней клюёт под птицей на 2°
	u = u * u * (3 - 2 * u)
	local to = bird.start:Lerp(sit, u) + V(0, 7 * math.sin(math.pi * u) - 0.8 * dip, 0)
	bird.guest = to * CFrame.new(-6 * away, 26 * away * away + 5 * away, 34 * away * away) * CFrame.Angles(-0.3 * dip, 0, 0)
	bird.spread = math.max(math.clamp((1 - u) * 6, 0, 1), math.clamp(away * 8, 0, 1))
	bird.next = w.t + 9
	local s = t - BOARD
	bird.want = if s < 0.35 then 0 elseif s < 0.62 then 0.7 elseif s < 0.95 then 0 elseif s < 1.2 then -0.6 else 0 -- два взгляда на игрока и обратно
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
			Drift.print(f, at, s[5])
			if power > 0 then
				Drift.ring(f, at, 6, 8, math.floor(1 + power * 2))
				Drift.throw(f, at.Position + V(0, 1, 0), at.LookVector * 14 + V(0, 20, 0) * power, 34, math.floor(5 * power), 1.7, at.Position.Y)
				Fx.shake(power * math.clamp(1.6 - s[3] / 110, 0.35, 1.7))
				for _, name in { "SnowL", "SnowR" } do
					local top = bone(b, name) * CFrame.new(0, 5, 0)
					Drift.puff(f, "dust", top, 5)
					Drift.throw(f, top.Position, V(0, 9, 0) - at.LookVector * 6, 22, math.ceil(2 * power), 1.2, at.Position.Y, true)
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
		-- Кольцо повёрнуто к камере и стоит за телами: удар на его фоне виден, а не закрыт им. От удара о дорогу оно расходится по дороге.
		local at = b.stage and CFrame.lookAt(b.stage.hit, b.stage.hit + place(0, 0, 0).LookVector) * CFrame.new(-9 * m, 0, 0) or CFrame.identity
		if way.flat then
			at = place(way.flat.X * m, 1.5, way.flat.Z) * CFrame.Angles(0, 0, math.pi / 2)
		end
		if not way.quiet then
			for i = 1, 22 do
				Drift.puff(f, "wave", at * CFrame.Angles(i / 22 * math.pi * 2, 0, 0) * CFrame.new(0, 11, 0), 2)
			end
			Drift.throw(f, b.stage and b.stage.hit or Vector3.zero, -place(0, 0, 0).LookVector * 55 + V(0, 14, 0), 90, 16, 1.2, place(0, 0, -20).Position.Y)
		end
		for _, name in { "SnowL", "SnowR" } do
			local top = bone(b, name) * CFrame.new(0, 4, 0)
			Drift.puff(f, "dust", top, 22)
			Drift.throw(f, top.Position, V(0, 12, 0), 40, 6, 1.5, place(0, 0, 0).Position.Y, true)
		end
		shed(f, 10)
		Fx.shake(7)
	end
	if g and g.on then
		local where = CFrame.new(g.at.X, 0, g.at.Z) * place(0, 0, 0).Rotation
		where += V(0, place(0, 0.1, Path.START_Z - g.at.Z - base).Position.Y, 0)
		local first, last = g.lands[1], g.lands[#g.lands]
		for i, second in g.lands do
			if hits(second) then
				local power = if i == 1 then 1 else 0.7
				Drift.ring(f, where, g.rig.height * 0.35, 12, math.floor(4 * power))
				Drift.throw(f, where.Position, -where.LookVector * 40 + V(0, 34, 0), 60, math.floor(20 * power), 1.3, where.Position.Y)
				Fx.smash(where, -where.LookVector * 40)
				Fx.shake(3.4 * power)
				trail = where.Position
			end
		end
		if t > first and t < 4.8 and trail then
			if t < first + 0.11 or t > last - 0.03 then
				Drift.puff(f, "puff", where * CFrame.new((math.random() - 0.5) * 8, 1, -8), 2)
				if (trail - where.Position).Magnitude > 3 then
					Drift.groove(f, trail, where.Position, g.rig.height * 0.32)
					trail = where.Position
				end
			else
				trail = where.Position
			end
		end
	end
	if t > 5.8 and t < 6.0 then
		Drift.puff(f, "breath", bone(b, "Jaw") * CFrame.new(0, -1, -7) * CFrame.Angles(-math.pi / 2 - 0.3, 0, 0), 1)
	end
end

local function film(dt: number)
	local shot = shots[#shots]
	for _, s in shots do
		if t < s.till then
			shot = s
			break
		end
	end
	local side = if t < CUT then m else m2
	local x, y, z = Puppet.at(shot.eye, t)
	local ax, ay, az = Puppet.at(shot.aim, t)
	if t < 0.8 and guard then
		local k = Fall.kind(guard.rig).near or 1
		x, z, ay = x * k, z * k, ay + 12 * (k - 1)
		if Guard.halt then -- сани стоят у него в лапах: видны целиком, с полозьями
			x, z, ay = x * 1.25, z * 1.25, ay - 4
		end
	end
	if shot.back and guard and #guard.path > 0 then
		local rest = guard.path[#guard.path][4]
		z, az = z + rest, az + rest
		x += math.min(8, 4 * math.max(0, guard.rig.height - 36)) -- на событии йети хранитель крупнее и закрыл бы Бо
	end
	if t > 0.8 and t < 2.2 then
		if guard then
			local by = Fall.kind(guard.rig).eye or V(1.4 * math.max(0, guard.rig.height - 30), 0, 0) -- мимо хвостов и крыльев рослых
			x, y, z = x + by.X, y + by.Y, z + by.Z
			x += if Guard.halt then 11 else 0 -- держит обеими руками и стоит прямо за санями, а не с их дальнего края
		end
		ax += 0.75 * side * (Puppet.at((bo :: Act.Act).tracks.hips, clock(t))) -- к плечевому удару Бо заходит дугой
	end
	if t >= 2.2 and t < 2.73 then -- перелёт снят снизу из-за упряжки: над рослыми зверями камера выше и ближе к обочине
		local k = math.clamp((crest - 8) / 10, 0, 1)
		x, y, ay = x + 10 * k, y + 9 * k, ay + 2 * k
	end
	for _, beat in { 1.074, 1.863 } do -- ладони бьют в дорогу: камера приседает вместе с ней
		local u = (t - beat) / 0.2
		if u > 0 and u < 1 then
			y -= 0.6 * (1 - u) * math.min(1, u * 6)
		end
	end
	local cam = Env.camera()
	cam.CameraType = Enum.CameraType.Scriptable -- персонаж погиб и родился посреди сцены: Roblox вернул бы камеру игроку
	cam.CFrame = CFrame.lookAt(place(x * side, y, z).Position, place(ax * side, ay, az).Position) * Fx.shakeOffset(dt)
	-- Рослого хранителя показывает план пошире.
	local tall = if guard and t > HIT and t < CUT then guard.rig.height else 26
	local wide = if guard and tall > 26 then Fall.kind(guard.rig).wide or 1 + math.clamp((tall - 26) / 10, 0, 1.6) * 0.16 else 1
	cam.FieldOfView = (Puppet.at(shot.fov, t)) * (1 + (wide - 1) * ease((t - HIT) / 0.6))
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
	if not pushed then
		Sound.follow(t)
	end
	for _, cue in cues do
		if was < cue[1] and t >= cue[1] then
			Sound.play(cue[2], cue[3] or 1)
		end
	end
	local a0, a = clock(was), clock(t)
	local da = a - a0
	Rescue.rate = da / dt

	-- Хранитель держит сани, пока Бо его не оторвёт, потом летит сам.
	local g = guard
	if g then
		if t < g.free then
			Fall.pose(g, t)
			Guard.catch(da, 9, s, base, party)
			g.at = g.rig:node("Chest").Position
			local bend = Fall.kind(g.rig).bend
			if bend then
				bend(g.rig, t, g.m, place(0, 0, 0).Position.Y)
			end
		else
			Fall.step(g, t, a, da, Guard.at)
		end
		if t < math.max(THAW, g.off) then
			local stage = b.stage :: Act.Stage
			stage.hit, stage.turn = Fall.touch(g.rig, g.m), g.turn
		elseif t > 3.45 and g.kind.again then
			(b.stage :: Act.Stage).hit = g.rig:node(g.kind.again).Position
		end
	end
	for _, cut in { 0.8, CUT } do -- до позы: иначе первый кадр плана согнул бы локти по-старому
		if was < cut and t >= cut then
			Puppet.rest(b.doll)
		end
	end
	b.doll.loose = 1 + ease((t - LEAP - 0.2) / 0.25) * (1 - ease((t - HIT - 0.35) / 0.3)) -- в замедлении борода и мех отстают вдвое сильнее: видно, как он летит
	Act.step(b, a, da)
	local w = whole :: Bo.Bo
	w.stern, w.happy = b.stern, b.happy
	w.fly = t > HIT - 0.28 and t < CUT
	ride(w, party)
	Bo.step(w, da)
	if was < 4.7 and t >= 4.7 then
		Drift.hush(f)
	end

	-- Всё, что стоит у Бо на дороге, разлетается.
	local z = Path.START_Z - bone(b, "Chest").Position.Z - base
	if t < LEAP + 0.2 and base + z < far then
		for index = math.floor((base + z - 12) / Track.CHUNK), math.floor(far / Track.CHUNK) do
			for _, item in Sim.chunk(s, index) do
				local there = if item.d > base + z - 12 and item.d <= far and item.kind ~= "coin" and item.kind ~= "egg" then TrackView.take(item.id) else nil
				if there then
					Fx.smash(there, V(0, 0, 90))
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
		TrackView.span(base + 12, math.huge, true) -- камера сейчас смотрит вбок: возвращение не видно. Что позади, вернётся, когда сцена уйдёт
	end

	-- Сани: подпрыгивают на шагах, на ударе нос падает и качается, ладонь поправляет и откатывает перед толчком.
	local hop = 0
	for _, beat in { { 0.284, 1.2 }, { 0.679, 1.6 }, { 1.074, 0.5 }, { 1.468, 0.4 }, { 1.863, 0.6 } } do
		if t > beat[1] then
			hop = math.max(hop, beat[2] * math.sin(math.pi * math.min(1, (t - beat[1]) / 0.2)))
		end
	end
	local free = math.max(0, t - way.free)
	party.pitch = (if free == 0 then 0.2 else 0.2 * math.exp(-free * 7) * math.cos(free * 17)) + (if t > 5.8 and t < 6.1 then 0.03 * math.sin((t - 5.8) / 0.3 * math.pi) else 0)
	party.pitch *= 1 - ease((t - 6.1) / 0.3)
	party.cower = 1 - ease((t - 3.5) / 0.9)
	shift = if t < 6.46 then -3.2 * ease((t - 6.22) / 0.22) else -3.2 * (1 - math.clamp((t - 6.46) / 0.14, 0, 1) ^ 2)
	if t >= PUSH then
		shift = 0
	end
	-- На плане с лицом камера стоит среди упряжки: звери отходят, чтобы хвост не закрыл Бо.
	line(party, if t >= 0.8 and t < 6.1 then 1 else 0, if t >= CUT and t < 6.1 then 16 else 0)
	party:setFire(false)
	party:update(da, base + shift, s.x, hop, 0, 0, "idle")
	if t >= CUT then -- в тёмных мирах лицо у саней без него не читается
		lamp(place(-8 * m2, 13, 4), (WARM[o.zone] or 0) * (1 - ease((t - 6.3) / 0.3)))
	end
	film(dt)
	return t >= PUSH
end

return Rescue
