--!strict
-- Жизнь у обочины. Житель мира замечает погоню и отвечает на неё: завязка, действие, развязка, на хранителя иначе, чем на сани.
-- Здесь общее: когда и где идёт сценка, запас зверей, как зверь стоит на снегу. Сами сценки каждого мира в roadside/<мир>.luau, замыслы в docs/arrive.md.
-- Только вид: ни дороги, ни правил не касается. Вдвоём каждый экран ставит сценки сам: место то же с точностью до десятка studs, в ленту ничего не идёт.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shared = ReplicatedStorage:WaitForChild("Shared")
local Balance = require(Shared:WaitForChild("Balance"))
local Track = require(Shared:WaitForChild("Track"))
local Zones = require(Shared:WaitForChild("Zones"))
local Hills = require(Shared:WaitForChild("Hills"))
local Sim = require(Shared:WaitForChild("Sim"))
local Rig = require(script.Parent.Rig)
local Make = require(script.Parent.Make)
local Path = require(script.Parent.Path)
local Sound = require(script.Parent.Sound)
local Guard = require(script.Parent.Guard)
local Soil = require(script.Parent.Soil)
local TrackView = require(script.Parent.TrackView)
local Touch = require(script.Parent.roadside.Touch)

local V3 = Vector3.new
local clamp, exp, sin, cos, floor, huge = math.clamp, math.exp, math.sin, math.cos, math.floor, math.huge
local HALF = Balance.TRACK_HALF

local AHEAD = { 470, 680 } -- на каком расстоянии от саней встаёт сценка: там её скрывает дымка
local NEAR, PAST = 440, -130 -- между этими расстояниями двигается
local LEAD = 3.2 -- за столько секунд до встречи начинается самая длинная сценка
local CLOSE = 50 -- хранитель ближе этого к саням: он в кадре, и его боятся ещё до того, как сани проедут
local AGAIN = 40 -- одна и та же не чаще, секунд
local REST = { 7, 12 } -- тишина между сценками, секунд
local JOINT = 9.6 -- быстрее этого сустав не поворачивается, рад/с
local GROUND = -2.4 -- верх снега у дороги
local SOFT = { coin = true, egg = true, power = true, rage = true, boost = true } -- не препятствия и рулить от них не нужно
local ASIDE = { ball = true, fall = true } -- выезжает или падает на дорогу с обочины
local QUIET = { 2, 0.4 } -- за сколько секунд до места и сколько после него дорога пустая: главный миг примерно за 0,8 с, вокруг него по 1,2 с. Таких мест шесть на мир
local STAGE = 76 -- studs до места, когда шутка уже случилась: от 130 до 50 её видно крупно и не у края кадра. Тогда же жители пугаются хранителя, если он рядом
local ALONE = 95 -- хранитель дальше: его рук в кадре нет, сценка встаёт с любой стороны
local BEHIND = -420 -- пассажир смотрит назад и провожает сценку взглядом дольше

local Roadside = {
	OFF = false,
	quiet = false, -- друг прыгает на хранителя: обочина молчит
	only = nil :: string?, -- для просмотра: одна эта сценка
	scene = nil :: any,
}
export type Actor = {
	rig: Rig.Rig, id: string, k: number,
	d: number, x: number, yaw: number, pitch: number, roll: number,
	lift: number, -- высота нижней точки над снегом
	y: number?, -- высота корня вместо опоры на снег
	touch: { { any } }, now: { [string]: Vector3 }, want: { [string]: Vector3 }, free: { [string]: CFrame },
	bone: (Actor, string, number, number?, number?) -> (),
	move: (Actor, string, Vector3, number?, number?, number?) -> (),
	fly: (Actor, string, CFrame) -> (),
}
export type Skit = {
	id: string, cast: { string }, tall: number, -- кто играет и во сколько раз крупнее вылепленного
	each: { number }?, -- рост по одному, если разный: ежиха и ежата
	aside: number, -- на сколько дальше края дороги
	room: { number }, -- сколько места вдоль дороги до и после точки
	pace: number?, -- во столько раз живее идёт сценка: стоячую крупно видно чуть больше секунды
	late: number?, -- на сколько секунд позже обычного случается шутка: кто едет рядом с санями, шутит дальше по дороге
	broad: number?, -- на сколько в стороны от точки убирается убранство обочины
	set: (any) -> (), pose: (any, number) -> (),
}
local SKITS: { [number]: { Skit } } = {}

local cast: { [string]: Actor } = {} -- все, кто может понадобиться: собраны до старта, ждут под землёй
local queue: { () -> () }? = nil
local dust: { { part: Part, e: ParticleEmitter } } = {}
local turn = 0
local last: { [string]: number } = {} -- когда сценка была
local calm, probe, order = 0, 0, 0
local hazards: { [number]: { { number } } } = {} -- где вдоль дороги и с какой стороны: 0 посреди, катится или качается
local c: any = nil

-- Верх снега: плиты обочины через одну на 0,05 ниже.
local function ground(d: number): number
	return if floor(d / 20) % 2 == 0 then GROUND else GROUND - 0.05
end
function Roadside.at(d: number, x: number): CFrame
	return Path.frame(d, x, ground(d), true)
end

-- Зверь: кости идут к заданному повороту плавно и не быстрее JOINT.
local Actor = {}
Actor.__index = Actor
function Actor.bone(self: any, name: string, x: number, y: number?, z: number?)
	self.want[name] = V3(x, y or 0, z or 0)
end
-- Кость со сдвигом: зверь уходит в нору.
function Actor.move(self: any, name: string, by: Vector3, x: number?, y: number?, z: number?)
	self.free[name] = nil
	self.rig:shift(name, CFrame.new(by * self.k) * CFrame.fromEulerAnglesYXZ(x or 0, y or 0, z or 0))
end
-- Кость сама по себе: рыба в воздухе, снег со спины. at: где она в мире.
function Actor.fly(self: any, name: string, at: CFrame)
	self.free[name] = at
end
local function actor(id: string, k: number): Actor
	local rig = Rig.new(id, Rig.tall(id) * k)
	local a: any = setmetatable({ rig = rig, id = id, k = k, d = 0, x = 0, yaw = 0, pitch = 0, roll = 0, lift = 0, touch = {}, now = {}, want = {}, free = {} }, Actor)
	for bone, list in (Touch :: any)[id] or {} do
		local points = {}
		for i = 1, #list, 3 do
			table.insert(points, V3(list[i], list[i + 1], list[i + 2]) * k)
		end
		table.insert(a.touch, { bone, points })
	end
	return a
end
local function bury(a: Actor, i: number)
	a.rig:place(CFrame.new(i * 60, -900, 0))
end
local OWN = { rig = true, id = true, k = true, d = true, x = true, touch = true, now = true, want = true, free = true }
local function reset(a: any)
	for key in a do -- пометки прошлой сценки: иначе во второй раз зверь считал бы, что уже упал
		if not OWN[key] then
			a[key] = nil
		end
	end
	a.pitch, a.roll, a.lift, a.y, a.yaw = 0, 0, 0, nil, 0
	table.clear(a.now)
	table.clear(a.want)
	table.clear(a.free)
	for _, node in a.rig.nodes do
		node.rot = CFrame.identity
	end
end

local moveParts, moveFrames = Rig.moveParts, Rig.moveFrames
local function settle(a: Actor, dt: number)
	local rig = a.rig
	local k = 1 - exp(-dt * 20)
	for name, want in a.want do
		local now = a.now[name] or want
		local step = (want - now) * k
		local far = step.Magnitude
		if far > JOINT * dt then
			step *= JOINT * dt / far
		end
		if far > 1e-4 or not a.now[name] then
			now += step
			a.now[name] = now
			rig:set(name, now.X, now.Y, now.Z)
		end
	end
	local base = Roadside.at(a.d, a.x)
	local body = CFrame.fromEulerAnglesYXZ(a.pitch, a.yaw, a.roll)
	local up, home = base.UpVector, base.Position
	local rise = a.y
	if not rise then
		rig:place(base * body)
		local low = huge
		for _, t in a.touch do
			local bone = rig:node(t[1])
			for _, p in t[2] do
				low = math.min(low, up:Dot(bone * p - home))
			end
		end
		rise = a.lift - low
		table.remove(moveParts)
		table.remove(moveFrames)
	end
	local at = base * CFrame.new(0, rise :: number, 0) * body
	rig:place(at)
	if next(a.free) then
		-- Отвязанные кости: поворот считается от уже стоящего родителя.
		for name, spot in a.free do
			local node = rig.nodes[rig.index[name]] :: any
			node.rot = ((if node.parent then rig.nodes[node.parent].world else at) * node.offset):Inverse() * spot
		end
		table.remove(moveParts)
		table.remove(moveFrames)
		rig:place(at)
	end
end

-- Снежная пыль из запаса: в пути ничего не создаётся.
local function puff(at: CFrame, count: number, power: number?)
	turn = turn % #dust + 1
	local got = dust[turn]
	if got then
		got.part.CFrame = at
		got.e:Emit(math.ceil(count * (power or 1)))
	end
end
Roadside.puff = puff

-- Куда зверю повернуть голову, чтобы смотреть на точку дороги: поворот от его тела, влево больше нуля.
function Roadside.look(a: Actor, d: number, x: number, limit: number?): number
	local want = math.atan2(-(x - a.x), d - a.d) - a.yaw
	want = (want + math.pi) % (2 * math.pi) - math.pi
	local most = limit or 1.4
	return clamp(want, -most, most)
end

local function stop()
	if c then
		for i, a in c.cast do
			bury(a, i)
		end
	end
	c, Roadside.scene = nil, nil
end

-- Все сценки мира собираются, пока сани стоят на старте: по одному зверю за кадр.
local function gather(zone: number, last: number)
	local list = {}
	for index = zone, last do
		for _, skit in SKITS[index] or {} do
			local seen: { [string]: number } = {}
			for i, id in skit.cast do
				seen[id] = (seen[id] or 0) + 1
				local key = `{id}{seen[id]}`
				if not cast[key] and Rig.exists(id) then
					Rig.warm(id)
					table.insert(list, function()
						cast[key] = actor(id, if skit.each then skit.each[i] else skit.tall)
						bury(cast[key], #list)
					end)
				end
			end
		end
	end
	if #dust == 0 then
		for i = 1, 4 do
			table.insert(list, function()
				local part = Make.anchor(CFrame.new(0, -900, 0), Rig.root)
				table.insert(dust, { part = part, e = Make.emitter(part, { color = Color3.new(1, 1, 1), color2 = Color3.fromHex("CFE6FF"), size = 2.6, life = 0.7, speed = 20, smoke = true, spread = 70, gravity = 24 }) })
			end)
		end
	end
	queue = list
end

-- Препятствия куска дороги, раз на кусок.
local function hazardsOf(s: Sim.State, index: number): { { number } }
	local got = hazards[index]
	if not got then
		got = {}
		for _, item in Track.chunk(s.seed, index, false, s.stop) do
			if not SOFT[item.kind] then
				local side = if item.move or math.abs(item.x) < 5 or item.r > 14 then 0 else math.sign(item.x)
				table.insert(got, { item.d, side, if ASIDE[item.kind] then 1 else 0 })
				if item.move then
					table.insert(got, { item.d + item.move, 0, 0 })
				end
			end
		end
		hazards[index] = got
	end
	return got
end
-- Прямая без преград: ни препятствия, ни великана, ни горки, ни ворот, ни дикого зверя.
local function fits(s: Sim.State, skit: Skit, d: number): boolean
	local from, to = d - (QUIET[1] - (skit.late or 0)) * s.v, d + (QUIET[2] + (skit.late or 0)) * s.v
	local zone = Zones.indexAt(d)
	if s.stop and to > s.stop - 200 or Zones.indexAt(math.max(0, d - 260)) ~= zone or Zones.indexAt(d + 260) ~= zone or Hills.over(d - 220, d + 220) or Track.forkOver(s.seed, from - 60, to + 60) or Track.turnOver(s.seed, from - 60, to + 60) or Track.giantAt(Track.giantsOf(s.seed), from - 60, to + 60) then
		return false
	end
	for _, w in Track.wildOf(s.seed) do
		if w.pet ~= "" and to > w.d - 60 and from < w.d + Balance.paceAt(w.d) * 8 then
			return false
		end
	end
	local a, b, m = Path.curve(d - 70, true), Path.curve(d + 70, true), Path.curve(d, true)
	if math.abs(a + b - 2 * m) > 5 then
		return false
	end
	for i = floor(from / Track.CHUNK), floor(to / Track.CHUNK) do
		for _, at in hazardsOf(s, i) do
			if at[1] > from and at[1] < to then
				return false
			end
		end
	end
	return true
end

-- Рядом со зверем с его стороны дороги ничего не стоит: взгляд на него не спрячет преграду.
local function clear(s: Sim.State, skit: Skit, d: number, side: number): boolean
	local from, to = d - skit.room[1] - 40, d + skit.room[2] + 60
	for i = floor(from / Track.CHUNK), floor(to / Track.CHUNK) do
		for _, at in hazardsOf(s, i) do
			if at[1] > from and at[1] < to and (at[2] == 0 or at[2] == side) then
				return false
			end
		end
	end
	return true
end

-- Снежный ком и падающее дерево приходят на дорогу с обочины: рядом с ними сценке не место никогда, они прошли бы сквозь неё.
local function rolls(s: Sim.State, skit: Skit, d: number): boolean
	local from, to = d - skit.room[1] - 16, d + skit.room[2] + 16
	for i = floor(from / Track.CHUNK), floor(to / Track.CHUNK) do
		for _, at in hazardsOf(s, i) do
			if at[3] == 1 and at[1] > from and at[1] < to then
				return true
			end
		end
	end
	return false
end

-- Очередная сценка: по кругу, пропуская недавние.
local function pick(zone: number, now: number): Skit?
	local list = SKITS[zone]
	if not list then
		return nil
	end
	for i = 1, #list do
		local skit = list[(order + i - 1) % #list + 1]
		local ready = (not Roadside.only or skit.id == Roadside.only) and now - (last[skit.id] or -huge) > AGAIN
		local seen: { [string]: number } = {}
		for _, id in skit.cast do
			seen[id] = (seen[id] or 0) + 1
			ready = ready and cast[`{id}{seen[id]}`] ~= nil
		end
		if ready then
			order = (order + i) % #list
			return skit
		end
	end
	return nil
end
local waiting: Skit? = nil
local whose = 0 -- для какого мира выбрана
local spare: number? = nil -- место похуже, на случай если лучшего не найдётся
local function plan(s: Sim.State)
	local zone = Zones.indexAt(s.d + AHEAD[1])
	if whose ~= zone then
		whose, waiting, spare = zone, nil, nil -- выбранная для прежнего мира сюда не переходит
	end
	local skit = waiting or pick(zone, s.t)
	if not skit then
		return
	end
	waiting = skit
	probe = math.max(probe, s.d + AHEAD[1])
	if probe > s.d + AHEAD[2] and not spare then
		return
	end
	-- Хранитель бежит сбоку от саней: сценка с другой стороны, иначе он её закроет. Отстал: то слева, то справа.
	local side = if s.d - Guard.d > ALONE then (if order % 2 == 0 then -1 else 1) elseif Guard.side > 0 then -1 else 1
	local d: number? = nil
	local far = probe
	if far <= s.d + AHEAD[2] and Zones.indexAt(far) == zone then -- за воротами уже другой мир и другие жители
		probe += 12
		if fits(s, skit, far) and not rolls(s, skit, far) then
			if clear(s, skit, far, side) then
				d = far
			elseif not spare or spare < s.d + AHEAD[1] then
				spare = far
			end
		end
	end
	-- Место получше не нашлось, а это скоро станет поздно: берётся оно.
	if not d and spare and spare > s.d + AHEAD[1] and (spare < s.d + AHEAD[1] + 14 + s.v * 0.05 or Zones.indexAt(far) ~= zone) then
		d = spare
	end
	if not d then
		return
	end
	waiting, spare = nil, nil
	last[skit.id] = s.t
	c = { skit = skit, id = skit.id, d = d, side = side, x = side * (HALF + skit.aside), t = 0, q = -1, cast = {}, seed = floor(d) % 97 }
	local seen: { [string]: number } = {}
	for i, id in skit.cast do
		seen[id] = (seen[id] or 0) + 1
		c.cast[i] = cast[`{id}{seen[id]}`]
		reset(c.cast[i])
	end
	for _, one in dust do -- земля здесь своя: снег, хвоя, песок, пепел
		Soil.paint(one.e, zone, 2.6)
	end
	TrackView.clearing(c.d - skit.room[1], c.d + skit.room[2], c.x, skit.broad or 16)
	skit.set(c)
	for _, a in c.cast do
		a.t = 0
	end
	Roadside.scene = c
end

function Roadside.stop()
	stop()
	Guard.still = false
	table.clear(last)
	table.clear(hazards)
	queue, waiting, spare, calm, probe, order = nil, nil, nil, 0, 0, 0
end

-- Каждый кадр заезда. still: сани ещё на старте. busy: на дороге большое событие, новая сценка подождёт.
-- best: рекорд хозяина саней, жители собираются для всех миров до него и на один дальше.
-- back: экран пассажира, он смотрит назад.
function Roadside.update(dt: number, s: Sim.State, still: boolean, busy: boolean, best: number?, back: boolean?)
	if Roadside.OFF or s.race or s.intro then
		return
	end
	if still or queue then
		if not queue then
			gather(s.zone, math.max(s.zone + 1, Zones.indexAt(best or 0) + 1))
			calm, order = REST[1] * 0.5, s.seed % 7
		end
		local list = queue :: any
		local job: any = table.remove(list, 1)
		if job then
			(job :: () -> ())()
		elseif not still then
			queue = nil
		end
		return
	end
	if not c then
		calm -= dt
		if calm <= 0 and not busy then
			plan(s)
		end
	end
	if not c then
		return
	end
	c.near = c.d - s.d
	-- Пока сценка на виду, хранитель не валит деревья на дорогу: внимание было бы на них.
	Guard.still = c.near < 3.4 * math.max(s.v, 20) and c.near > -0.4 * s.v
	if c.near < (if back then BEHIND else PAST) then
		stop()
		calm = REST[1] + (REST[2] - REST[1]) * (s.seed // 7 % 10 / 9 + sin(s.d)) % 1
		return
	end
	if c.near > NEAR then
		if Roadside.quiet then
			stop() -- ещё не видна: встанет дальше, после прыжка
			return
		end
		if not c.shown then
			c.shown = true
			c.v, c.s, c.t, c.quick = s.v, s, 0, 1
			c.skit.pose(c, 0)
			for _, a in c.cast do
				settle(a, 0)
			end
		end
		return
	end
	if not c.swept then
		c.swept = true -- кусок дороги мог достроиться уже после расстановки
		TrackView.clearing(c.d - c.skit.room[1], c.d + c.skit.room[2], c.x, c.skit.broad or 16)
	end
	-- До завязки житель далеко и движется спокойно: ему хватает тридцати кадров в секунду. Всё уже за спиной: не считается вовсе.
	c.lag = (c.lag or 0) + dt
	if c.q < 0 and c.lag < 1 / 31 then
		return
	end
	if not back and c.near < -45 then
		local ahead = false
		for _, a in c.cast do
			ahead = ahead or a.d > s.d - 45
		end
		if not ahead then
			return
		end
	end
	dt = math.min(c.lag, 0.1)
	c.lag = 0
	-- Быстрым саням всё показывают живее, иначе завязка осталась бы в дымке.
	c.quick = clamp(math.max(s.v, 20) * LEAD / (NEAR - 50), 1, 2)
	c.quick *= c.skit.pace or 1
	c.v, c.s = math.max(s.v, 20) / c.quick, s
	c.hunted = s.d - Guard.d < CLOSE
	dt *= c.quick
	c.t += dt
	if c.q >= 0 then
		c.q += dt
	end
	if Roadside.quiet and (c.q < 0 or c.skit.id == "scope") then -- у норок завязки нет, они смотрят на расстояние
		c.s = setmetatable({ d = s.d - 1000 }, { __index = s }) -- жителям кажется, что сани далеко: сценка не начинается
	end
	c.skit.pose(c, dt)
	dt /= c.quick
	for _, a in c.cast do
		settle(a, dt)
	end
end

-- Помощники сценок.
function Roadside.ease(u: number): number
	u = clamp(u, 0, 1)
	return u * u * (3 - 2 * u)
end
-- Пружина: 0 -> 1 с перелётом.
function Roadside.spring(u: number, over: number?): number
	return if u <= 0 then 0 else 1 - exp(-u * 5) * cos(u * (over or 9))
end
-- Пора ли начинать: long секунд от завязки до конца шутки, к STAGE она должна закончиться. more: на сколько studs раньше.
function Roadside.due(long: number, more: number?): boolean
	return not Roadside.quiet and c.near < STAGE + (more or 0) + long * c.v
end
-- Пора ли бояться: хранитель у самого места или уже гонит сани сюда. d: где житель.
function Roadside.feared(d: number, more: number?): boolean
	if Roadside.quiet then
		return false
	end
	return d - Guard.d < 46 or c.hunted and d - c.s.d < STAGE + (more or 0)
end
-- Сколько studs от хранителя до места: меньше нуля, когда он уже пробежал.
function Roadside.chase(d: number): number
	return d - Guard.d
end
-- Звук тише с расстоянием.
function Roadside.sound(name: string, pitch: number, loud: number, near: number)
	if Roadside.quiet then
		return
	end
	Sound.play(name, pitch, loud * clamp(1.15 - math.abs(near) / 170, 0, 1))
end

function Roadside.mix(a: number, b: number, u: number): number
	return a + (b - a) * u
end
-- Поднялось от a к b, держится, опустилось от c к d.
function Roadside.hill(t: number, a: number, b: number, c_: number, d: number): number
	return Roadside.ease((t - a) / (b - a)) * (1 - Roadside.ease((t - c_) / (d - c_)))
end
-- Веки: 0 открыты, 1 закрыты. Моргание само по себе, у каждого в свой срок.
function Roadside.lids(a: any, u: number)
	a:bone("LidL", -2 * u)
	a:bone("LidR", -2 * u)
end
function Roadside.blink(t: number, i: number): number
	local u = (t + i * 0.83) % 2.7
	return if u < 0.24 then sin(u / 0.24 * math.pi) else 0
end
-- Один раз за сценку: дело с этим именем ещё не делалось.
function Roadside.once(a: any, name: string): boolean
	if a[name] then
		return false
	end
	a[name] = true
	return true
end

for index, z in Zones.list do
	local file = script.Parent.roadside:FindFirstChild(z.id)
	if file then
		SKITS[index] = (require :: any)(file)(Roadside)
	end
end

return Roadside
