--!strict
-- Подсечка (docs/third.md): хранитель кидается на третьего, ватрушка проносит верёвку под его лапой, и он с разбегу падает мордой в снег. Счёт в Snare, здесь хранитель, снег и камера третьего.
-- Сцена одна на трёх экранах: по сети приходит только, попал ли он.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shared = ReplicatedStorage:WaitForChild("Shared")
local Sim = require(Shared:WaitForChild("Sim"))
local Env = require(script.Parent.Env)
local Fx = require(script.Parent.Fx)
local Guard = require(script.Parent.Guard)
local Kit = require(script.Parent.DiveKit)
local Path = require(script.Parent.Path)
local Rig = require(script.Parent.Rig)
local Skid = require(script.Parent.Skid)
local Snare = require(script.Parent.Snare)
local Man = require(script.Parent.SnowMan)
local Sound = require(script.Parent.Sound)
local Trace = require(script.Parent.Trace)
local TrackView = require(script.Parent.TrackView)
local Trap = require(script.Parent.Trap)

local Trip = { mine = false }
local V3, CF, A = Vector3.new, CFrame.new, CFrame.Angles
local sin, max, min, clamp = math.sin, math.max, math.min, math.clamp
local ease, gate = Kit.ease, Kit.gate
local HIT, FACE, LIE, RISE = Snare.HIT, Snare.FACE, Snare.LIE, Snare.RISE
local LEAP = 0.45 -- отсюда он уже в прыжке

-- Кто умеет падать. arm: где лапа от середины тела в миг зацепа, high: на сколько подлетает, wrist: высота запястья над снегом, up: куда занёс лапу, snout: снег набирается сюда (от кости головы).
type Way = { arm: Snare.Arm, high: number, wrist: number, up: Vector3, head: string, caps: { Vector3 } }
local WAY: { [string]: Way } = {
	yeti_king = { arm = { x = 15, z = 21 }, high = 4.5, wrist = 3, up = V3(9, 17, -13), head = "Head", caps = { V3(0, 1.2, -4.6), V3(-1.9, 2.6, -3.6), V3(1.8, 2.9, -3.4), V3(0.3, 4.2, -2.4) } },
}

type Scene = { s: Snare.Snare, rig: Rig.Rig, way: Way, own: (number, Sim.State, number) -> any, did: { [string]: boolean }, puff: number, caps: { { part: BasePart, at: Vector3, size: Vector3 } }, home: boolean }
local now: Scene? = nil
local lens: { { part: BasePart, x: number, y: number, r: number, turn: CFrame } } = {} -- снег на стекле третьего
local wet = 9
local aside, watch, swing, seen = 1, { x = 0, v = 0 }, { x = 0, v = 0 }, false -- камера третьего: с какого бока, насколько перешла
local calm = 0 -- после прыжка друга хранитель отлетает: камера не разворачивается к нему сразу
local held = { d = 0, x = 0, y = 0 } -- где была морда в прошлый миг
local leap, face = { x = 0, v = 0 }, false -- друг прыгнул на хранителя: камера третьего спереди (face) или осталась за санями

function Trip.can(): boolean
	local rig = Guard.rig
	return rig ~= nil and WAY[rig.id] ~= nil and Guard.act == nil and now == nil
end
function Trip.on(): boolean
	return now ~= nil
end
-- Счёт ватрушки, пока она в сцене.
function Trip.tube(): Snare.Snare?
	local n = now
	return if n and not n.home and n.s.t < HIT + (if n.s.hit then 0.5 else 0.25) then n.s else nil
end
local function up() -- лапы и путь снова ведёт погоня
	local n = now
	now = nil
	if n then
		local a = n.rig.anim :: any
		a.extra, a.limbs, a.clasp = nil, nil, nil
		if Guard.act == n.own then
			Guard.act = nil
		end
		Guard.prey = nil
		for _, c in n.caps do
			Man.gone(c.part)
		end
	end
end
function Trip.clear()
	up()
	for _, l in lens do
		Man.gone(l.part)
	end
	table.clear(lens)
	watch.x, watch.v, swing.x, swing.v, seen = 0, 0, 0, 0, false
end
-- Третий вышел посреди сцены: хранитель доигрывает один.
function Trip.leave()
	Trap.eye.k = 0
	if now then
		(now :: Scene).home = true
	end
end
-- Сервер ответил: попал или нет. После касания уже поздно менять.
function Trip.judge(hit: boolean)
	local n = now
	if n and n.s.t < HIT - 0.2 then
		n.s.hit = hit
	end
end

local function floor(n: Scene, s: Sim.State, x: number, z: number): Vector3
	return Path.frame(s.d - z, x, 0).Position
end
local function dust(at: Vector3, count: number, size: number, speed: number)
	local tint = TrackView.ground(Path.near(at))
	Fx.burst(CF(at + V3(0, 1, 0)), count, { color = tint:Lerp(Color3.new(1, 1, 1), 0.7), color2 = tint, size = size, life = 0.8, speed = speed, smoke = true, gravity = 18 })
end
-- Снег летит в камеру третьего: облепил нижний угол и сполз.
local function splash()
	wet = 0
	for i = 1, 9 do
		local part = Man.lump(1, CF(0, -300, 0))
		part.Size *= 0.4 + 0.5 * math.random()
		table.insert(lens, { part = part, x = -1.12 + 0.17 * i + 0.06 * math.random(), y = -1.02 + 0.3 * math.abs(i / 5 - 1) ^ 2 + 0.12 * math.random(), r = 0.6 + 0.8 * math.random(), turn = A(math.random() * 6, math.random() * 6, 0) })
	end
end
local function glass(dt: number)
	wet += dt
	if #lens == 0 then
		return
	end
	local cam = Env.camera()
	local h = 3 * math.tan(math.rad(cam.FieldOfView / 2))
	local w = h * Env.view().X / max(1, Env.view().Y)
	for i = #lens, 1, -1 do
		local l = lens[i]
		local slide = max(0, wet - 0.1) * l.r
		if slide > 0.75 then
			Man.gone(l.part)
			table.remove(lens, i)
		else
			local come = ease(wet / 0.06)
			l.part.CFrame = cam.CFrame * CF(l.x * w, (l.y - 0.5 * (1 - come) - 2.2 * slide * slide) * h, -3) * l.turn
		end
	end
end

-- Насколько рука занята верёвкой: занесена, упала на неё, держится, отпустила.
local function grip(n: Scene): number
	return ease((n.s.t - HIT + 0.5) / 0.22) * (1 - ease((n.s.t - (n.s.slip or 99)) / 0.14))
end
-- Где сейчас запястье.
local function paw(n: Scene, s: Sim.State): Vector3
	local q, w, side = n.s.t - HIT, n.way, n.s.side
	local high = Path.frame(s.d - n.s.gz, n.s.gx, 0) * V3(-w.up.X * side, w.up.Y, w.up.Z)
	local x, z = n.s.px, n.s.pz
	if not n.s.held then
		x, z = Snare.spot(n.s)
	end
	local low = floor(n, s, x, z) + V3(0, w.wrist, 0)
	return high:Lerp(low, clamp((q + 0.15) / 0.15, 0, 1) ^ 2)
end
local function once(n: Scene, name: string, at: number): boolean
	if n.did[name] or n.s.t - HIT < at then
		return false
	end
	n.did[name] = true
	return true
end

local function step(dt: number, s: Sim.State, lead: number): any
	local n = now :: Scene
	local w = n.s
	Snare.step(w, dt, s.x, s.vx, s.v)
	local q = w.t - HIT
	local a = n.rig.anim :: any
	a.next = a.t + 0.6
	local mood, high = "run", 0
	if w.hit then
		local u = clamp((w.t - LEAP) / (HIT - LEAP), 0, 1)
		high = 4 * n.way.high * u * (1 - u)
		if u > 0 and q < RISE + 0.16 then
			mood = "air"
		end
	else -- верёвка идёт под ним
		local u = clamp((q + 0.3) / 0.62, 0, 1)
		high = 4 * 7.5 * u * (1 - u)
		if u > 0 and u < 1 then
			mood = "air"
		end
	end
	if once(n, "cross", if w.hit then 0.62 else 0.3) then -- перелетел на другой бок саней и там остаётся: ватрушка теперь с этого
		local x = Guard.x
		Guard.cross(w.side, s.x)
		Guard.x = x
	end
	-- Смотрит на третьего, потом на верёвку: увидел, а лапу уже не остановить.
	local x, z = Snare.spot(w)
	Guard.prey = if q > -0.17 and q < 0.1 then floor(n, s, x, z) + V3(0, 1.5, 0) else floor(n, s, w.x, w.z) + V3(0, 4, 0)
	if w.hit then
		local at, k = paw(n, s), grip(n)
		local side = -w.side
		a.clasp = if k > 0.001 and q < 0.6 then { [side] = { at = CF(at) * Path.frame(s.d - w.gz).Rotation * A(-0.5 * clamp(1 - (q + 0.15) / 0.15, 0, 1), 0, 0), k = k, fist = 0.9 * k, free = true } } else nil
		local snout = floor(n, s, w.gx, w.gz - 13)
		if once(n, "see", -0.17) then
			Sound.voice(n.rig.id, "pain", nil, 1)
		end
		if once(n, "tight", 0) then
			Sound.play("jump", 0.6, 1)
			dust(floor(n, s, w.px, w.pz), 8, 3, 18)
		end
		if once(n, "face", FACE) then
			local loud = clamp(1.3 - Guard.lead / 130, 0.35, 1)
			dust(snout, 34, 9, 44)
			Man.chunks(snout + V3(0, 1.5, 0), 10, 40, 3, snout.Y, function(p: BasePart)
				(p :: MeshPart).TextureID, p.Color = "", TrackView.ground(s.d)
			end)
			Fx.shake(4.5 * loud)
			Sound.play("smash", 0.5, loud)
			if Trip.mine then
				splash()
			end
			for i, spot in n.way.caps do
				local part = Man.lump(5.4 - 0.7 * i, CF(0, -300, 0))
				table.insert(n.caps, { part = part, at = spot, size = part.Size })
			end
		end
		-- Борозда: пропахал мордой и грудью.
		if q > FACE and q < LIE + 0.1 then
			Trace.plow(floor(n, s, w.gx - 2.2, w.gz - 11), not n.did.plow)
			n.did.plow = true
			n.puff -= dt
			if n.puff < 0 then
				n.puff = 0.07
				dust(snout, 7, 6, 24)
			end
		end
		if once(n, "angry", RISE - 0.1) then
			Sound.voice(n.rig.id, "roar", nil, 1)
		end
		if once(n, "shake", RISE + 0.22) then -- мотнул головой: шапка слетела
			local head = n.rig:node(n.way.head)
			Man.chunks((head * CF(0, 3, -4)).Position, 6, 22, 2.1, snout.Y)
			for _, c in n.caps do
				Man.gone(c.part)
			end
			table.clear(n.caps)
		end
	else
		a.clasp = nil
		if once(n, "over", 0.32) then
			dust(floor(n, s, w.gx, w.gz - 6), 14, 5, 26)
			Fx.shake(1.5)
			Sound.voice(n.rig.id, "effort", nil, 1)
		end
	end
	if q > (if w.hit then LIE else Snare.HOP) and Snare.back(w, dt, lead + 4, s.v) and q > Snare.DONE or q > 6 then
		up()
		return { d = s.d - w.gz, x = w.gx }
	end
	return { d = s.d - w.gz, x = w.gx, up = if mood == "air" then high else nil, flat = 0, mood = mood }
end

-- w: счёт с ватрушкой на её месте, mine: это экран третьего.
function Trip.begin(w: Snare.Snare, mine: boolean)
	local rig = Guard.rig :: Rig.Rig
	Trip.mine = mine
	w.arm = WAY[rig.id].arm
	now = { s = w, rig = rig, way = WAY[rig.id], own = step, did = {}, puff = 0, caps = {}, home = false }
	Guard.act = step
	Sound.voice(rig.id, "effort", nil, 1.1)
end
-- Камера третьего, пока хранитель рядом: спереди сбоку и ниже, видно ватрушку, сани и лапы хранителя. В подсечке уходит туда, куда вылетит ватрушка: верёвка и пойманная лапа к ней ближе всего.
-- muzzle: морда хранителя, пока на нём друг.
function Trip.view(dt: number, s: Sim.State, ride: boolean, pos: any, look: any, fov: number, muzzle: Vector3?): number
	calm = if muzzle then 2.5 else calm - dt
	if not muzzle then
		face = watch.x > 0.5
	end
	seen = ride and s.y < 20 and (if muzzle then face else now ~= nil or Guard.rig ~= nil and (seen or calm <= 0) and Guard.lead < (if seen then 70 else 58))
	if seen and watch.x < 0.05 then
		aside = Guard.side
	end
	local k = Skid.chase(watch, if seen then 1 else 0, 5, dt)
	local q = Skid.chase(swing, if now then 1 else 0, 6, dt)
	Trap.eye.k = k
	if k < 0.002 then
		return fov
	end
	pos.d += (13 - 2.5 * q - pos.d) * k
	Trap.eye.d = pos.d
	pos.x += (clamp(0.7 * s.x + (8 + 13 * q) * aside, -33, 33) - pos.x) * k
	pos.y += (12.5 + 2 * q - pos.y) * k
	look.d += (-20 + 2 * q - look.d) * k
	look.x += (0.7 * s.x - 2 * aside - look.x) * k
	look.y += (6 + q - look.y) * k
	-- Переезжает вперёд и назад дугой сбоку: над санями объектив упирался бы в снег.
	local arc = 4 * k * (1 - k)
	pos.x += (clamp(s.x + 30 * aside, -31, 31) - pos.x) * arc
	look.x += (s.x - look.x) * arc
	-- Поднял голову из снега: объектив подъезжает к его морде, ватрушка остаётся сбоку.
	local n = now
	-- Друг на хранителе: камера над упряжкой, смотрит назад. В кадре ватрушка, сани и морда с другом, упряжка остаётся под объективом.
	local j = Skid.chase(leap, if muzzle then 1 else 0, 6, dt)
	if muzzle then
		held = { d = Path.near(muzzle) - s.d, x = muzzle.X, y = muzzle.Y }
	end
	if j > 0.002 then
		pos.d += (24 - pos.d) * j
		pos.x += (s.x - pos.x) * j
		pos.y += (27 - pos.y) * j
		look.d += (0.3 * held.d - 5 - look.d) * j
		look.x += (0.38 * held.x + 0.62 * s.x - look.x) * j
		look.y += (0.2 * held.y - look.y) * j
	end
	local mad = if n and n.s.hit then gate(n.s.t - HIT, FACE + 0.15, 1.2, 0.45, 0.35) * k else 0
	look.x += 0.3 * (Guard.x - look.x) * mad
	look.d -= 12 * mad
	return fov + (71 - 14 * mad + 6 * j - fov) * k
end
-- Камера каюра: хранитель прыгает там, где она висит. Она поднимается вперёд, над сани, и дорога открыта всё время.
function Trip.lift(dt: number, s: Sim.State, pos: any, look: any, fov: number): number
	local n = now
	local k = Skid.chase(swing, if n and not n.home and n.s.t < HIT + (if n.s.hit then 0.85 else 0.6) then 1 else 0, 11, dt)
	if k < 0.002 then
		return fov
	end
	pos.d += (-3 - pos.d) * k
	pos.x += (0.8 * s.x - pos.x) * k
	pos.y += (48 + s.y * 0.2 - pos.y) * k
	look.d += (20 - look.d) * k
	look.x += (0.8 * s.x - look.x) * k
	look.y += (s.y * 0.35 - look.y) * k
	return fov + (82 - fov) * k
end
-- Каждый кадр после камеры: снег на его морде и на стекле.
function Trip.tick(dt: number)
	local n = now
	if n and (Guard.act ~= n.own or Guard.rig ~= n.rig or Guard.halt) then
		up() -- началась другая сцена
		n = nil
	end
	if n then
		local head = n.rig:node(n.way.head)
		for i, c in n.caps do
			c.part.CFrame = head * CF(c.at * n.rig.scale) * A(i, i * 2, 0)
		end
	end
	glass(dt)
end

-- Поза поверх общей. Зовётся из anim.tweak.
local CALM = { "pitch", "roll", "slide", "shift", "chest", "chestY", "neck", "head", "look", "tilt", "beat" }
function Trip.pose(rig: Rig.Rig, o: any, foot: { [string]: { number } })
	local n = now
	if not n or n.rig ~= rig then
		return
	end
	local anim, w = rig.anim :: any, n.s
	local q, t = w.t - HIT, w.t
	local extra: { [string]: { number } } = {}
	anim.extra, anim.limbs = extra, true
	local function add(name: string, side: number, x: number, y: number?, z: number?)
		name ..= if side < 0 then "L" else "R"
		local was = extra[name] or { 0, 0, 0 }
		extra[name] = { was[1] + x, was[2] + (y or 0) * side, was[3] + (z or 0) * side }
	end
	local function both(name: string, x: number, y: number?, z: number?)
		add(name, -1, x, y, z)
		add(name, 1, x, y, z)
	end
	local function calm(k: number)
		for _, name in CALM do
			o[name] *= 1 - 0.85 * k
		end
	end
	local see = gate(q, -0.17, 0.12, 0.07, 0.12) -- увидел верёвку
	local jump = ease((t - LEAP + 0.1) / 0.2)
	both("Brow", 0, 0, -0.35 * see)
	o.ears += 0.6 * see
	if not w.hit then
		local over = ease((q + 0.3) / 0.12) * (1 - ease((q - 0.28) / 0.14))
		calm(0.7 * over)
		o.pitch += 0.16 * over - 0.2 * ease((q - 0.1) / 0.2) * over
		o.neck -= 0.35 * over -- смотрит вниз, под себя
		o.head -= 0.3 * over
		for _, at in foot do
			at[1] += (0.3 - at[1]) * over
			at[2] *= 1 - over
			at[3] *= 1 - over
		end
		-- Перепрыгнул и косится: не вышло.
		local smug = gate(q, 0.45, 1.3, 0.2, 0.3)
		o.look += 0.3 * smug * -w.side
		o.jaw -= 0.3 * smug
		return
	end
	local fall = clamp(q / FACE, 0, 1) ^ 1.7 -- валится всё быстрее
	local rise = ease((q - RISE + 0.2) / 0.36)
	local down = fall * (1 - rise)
	local flop = down * ease((q - FACE - 0.1) / 0.2) -- зад догнал и шлёпнулся: теперь лежит плашмя
	local plant = down - flop
	local mad = gate(q, LIE + 0.02, 1.9, 0.16, 0.5) -- поднял голову и злится
	local dug = ease((q - FACE + 0.05) / 0.05) * (1 - ease((q - LIE) / 0.18)) -- морда в снегу
	local bump = gate(q, FACE + 0.02, FACE + 0.2, 0.05, 0.12) -- ткнулся: тело сжалось и отдало
	jump *= 1 - rise -- подался вперёд ещё в прыжке, дальше только падает
	calm(jump)
	jump *= 1 - fall
	o.pitch += -0.3 * jump - 0.78 * plant - 0.3 * flop + 0.16 * mad * down
	o.lift += 0.02 * jump + 0.03 * plant - 0.29 * flop - 0.03 * bump
	o.slide -= 0.04 * bump
	o.chest += -0.12 * jump - 0.12 * plant + 0.3 * mad * down
	o.roll += 0.14 * -w.side * plant
	o.chestY += 0.2 * -w.side * jump -- плечо пойманной лапы впереди
	o.neck += 0.22 * jump + 0.1 * plant - 0.42 * dug * flop + 0.4 * mad
	o.head += 0.1 * jump + 0.1 * plant - 0.3 * dug * flop + 0.25 * mad
	o.jaw += (-0.95 - o.jaw) * max(jump * (1 - see), 0.9 * plant * (1 - dug)) + (-0.1 - o.jaw) * dug * (1 - mad) + (-0.8 - o.jaw) * mad * (0.7 + 0.3 * sin(q * 31))
	o.ears -= 0.7 * down + 0.2 * mad
	o.look += 0.5 * gate(q, RISE + 0.1, RISE + 0.42, 0.06, 0.12) * sin((q - RISE) * 32) -- отряхнулся
	both("Brow", 0, 0, 0.3 * mad)
	-- Свободная рука ищет опору: вперёд, упёрлась и подвернулась. Задние остались в воздухе и догоняют.
	local seek = gate(q, 0.02, FACE + 0.06, 0.1, 0.16)
	local free = 1 - grip(n) -- пока рука на верёвке, её ведёт верёвка
	local function limb(root: string, side: number, x1: number, z1: number, x2: number)
		local s = if side < 0 then "L" else "R"
		extra[root .. s .. "1"] = { x1, 0, z1 * side }
		extra[root .. s .. "2"] = { x2, 0, 0 }
	end
	limb("Arm", w.side, 0.4 * jump + 0.9 * seek + 0.3 * plant + 0.95 * flop, 0.35 * seek + 0.35 * flop, -0.3 * seek)
	limb("Arm", -w.side, free * (-0.4 * plant + 0.5 * flop), free * 0.55 * flop, 0.2 * free * plant)
	local kick = 0.22 * sin(q * 21) * (plant + 0.6 * flop * (1 - mad))
	for side = -1, 1, 2 do
		limb("Leg", side, -0.45 * jump - 0.7 * plant - 1.1 * flop + kick * side, 0.15 * plant + 0.3 * flop, 0.6 * plant + 0.5 * flop)
	end
	both("Cape", -0.4 * plant - 0.3 * jump)
	if t > LEAP and q < RISE + 0.16 then
		anim.meltMood, anim.meltFast = "air", false
		for _, at in foot do
			at[1], at[2], at[3] = 0.06, 0, 0
		end
	end
end
return Trip
