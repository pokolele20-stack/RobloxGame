--!strict
-- Воздушный шар-голова йети: отправление, полёт над лагерем с мешком, возвращение и новая постройка. Замысел в docs/trek.md.
-- Всё считается от секунды сервера (атрибуты Fly и Down), поэтому соседи видят то же самое, а опоздавший застаёт шар там, где он есть.
-- Точки сцен в осях шара: ноль под корзиной, -Z к дороге. Участки по сторонам дороги зеркальны, x умножается на m.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shared = ReplicatedStorage:WaitForChild("Shared")
local Rules = require(Shared:WaitForChild("Bluff"))
local Plots = require(Shared:WaitForChild("Plots"))
local Trek = require(Shared:WaitForChild("Trek"))
local Acting = require(script.Parent.Acting)
local Animator = require(script.Parent.Animator)
local BalloonRig = require(script.Parent.BalloonRig)
local Env = require(script.Parent.Env)
local Fx = require(script.Parent.Fx)
local L = require(script.Parent.L10n)
local Make = require(script.Parent.Make)
local Puppet = require(script.Parent.Puppet)
local Rig = require(script.Parent.Rig)
local Sound = require(script.Parent.Sound)
local Ui = require(script.Parent.Ui)
local Unload = require(script.Parent.Unload)

local Balloon = {}
local V3, CF, A = Vector3.new, CFrame.new, CFrame.Angles
local sin, cos, pi, abs, max, min, exp, clamp = math.sin, math.cos, math.pi, math.abs, math.max, math.min, math.exp, math.clamp
local WHITE, SNOW, FAR = Color3.new(1, 1, 1), Color3.fromHex("D5E6FA"), CF(0, -400, 0)
local FLAT = V3(1, 0, 1)

local function ease(u: number): number
	u = clamp(u, 0, 1)
	return u * u * (3 - 2 * u)
end
local function hill(t: number, a: number, b: number, c: number, d: number): number
	return ease((t - a) / (b - a)) * (1 - ease((t - c) / (d - c)))
end
local function osc(t: number, t0: number, amp: number, w: number, d: number): number -- затухающее качание после удара
	local u = t - t0
	return if u < 0 then 0 else amp * exp(-d * u) * sin(w * u)
end
local function spring(t: number, t0: number, w: number, d: number): number -- от нуля к единице с перелётом
	local u = t - t0
	return if u <= 0 then 0 else 1 - exp(-d * u) * cos(w * u)
end
local function toss(t: number, t0: number, up: number, long: number): number -- подбросило и упал
	local u = (t - t0) / long
	return if u > 0 and u < 1 then up * 4 * u * (1 - u) else 0
end
local function key(track: { any }, t: number): number
	return (Puppet.at(track, t))
end
local function key3(track: { any }, t: number): Vector3
	return V3(Puppet.at(track, t))
end

---------------------------------------------------------------------------
-- Предмет набора по узлам: каждому узлу перенос и растяжение вокруг своей точки
---------------------------------------------------------------------------
type Bit = { part: BasePart, node: string, at: CFrame, size: Vector3, was: Vector3 }
type Toy = { model: Model, bits: { Bit }, pivot: { [string]: Vector3 }, high: number, nodes: { string }, gone: boolean }
local ONE, NIL = V3(1, 1, 1), V3()
local function toy(id: string, k: number, parent: Instance): Toy
	local model = Rig.static(id, nil, CF(), nil, parent)
	local out: Toy = { model = model, bits = {}, pivot = {}, high = (model:GetAttribute("Size") :: Vector3).Y * k, nodes = {}, gone = false }
	for name, value in model:GetAttributes() do
		if string.sub(name, 1, 2) == "P_" then
			out.pivot[string.sub(name, 3)] = (value :: any) * k
		end
	end
	for _, p in model:GetChildren() do
		if p:IsA("BasePart") then
			local node = string.match(p.Name, "^(%w-)__") or "Body"
			p.Size *= k
			table.insert(out.bits, { part = p, node = node, at = CF(p.Position * k) * p.CFrame.Rotation, size = p.Size, was = p.Size })
			if not table.find(out.nodes, node) then
				table.insert(out.nodes, node)
			end
		end
	end
	return out
end
-- T: перенос узла, Z: его размер. Узел меньше сотой прячется.
local function set(o: Toy, at: CFrame, T: { [string]: CFrame }, Z: { [string]: Vector3 })
	for _, b in o.bits do
		local z = Z[b.node] or Z.Body or ONE
		local to = FAR
		if z.Y > 0.01 then
			local size = b.size * z
			if (size - b.was).Magnitude > 0.004 * size.Magnitude then
				b.part.Size, b.was = size, size
			end
			local pv = o.pivot[b.node] or NIL
			local move = T[b.node]
			to = at * CF(pv) * (if move then move * CF((b.at.Position - pv) * z) else CF((b.at.Position - pv) * z)) * b.at.Rotation
		end
		table.insert(Rig.moveParts, b.part)
		table.insert(Rig.moveFrames, to)
	end
end
-- Весь предмет одним куском: растёт и сжимается от земли.
local function whole(o: Toy, at: CFrame, z: Vector3)
	local T, Z = {}, {}
	for _, n in o.nodes do
		local pv = o.pivot[n] or NIL
		T[n], Z[n] = CF(pv * z - pv), z
	end
	set(o, at, T, Z)
end
local function fade(o: Toy, clear: number)
	for _, b in o.bits do
		b.part.Transparency = clear
	end
end

---------------------------------------------------------------------------
-- Где что происходит
---------------------------------------------------------------------------
local SNAP, HEAVY, OFF = 2.86, 5.12, 6.2 -- отправление: глаза распахнулись, сел самый тяжёлый, оторвался
local PEGS = { [0] = 5.98, [1] = 6.2, [2] = 6.1, [3] = 5.86 }
local SAIL = 10.8 -- дальше шар в небе
local HOVER = 25 -- на этой высоте висит корзина
local LETGO, HIT, OPEN = 2.35, 2.77, 3.37 -- возвращение: отпустил мешок, мешок упал, раскрылся
local SHOWN = 7.2 -- новая постройка стоит настоящая
local TOUCH = 9.35 -- корзина на снегу
local ROPE = 3.2
Balloon.SHOWN, Balloon.HIT = SHOWN, HIT

-- Куда шар опускается, чтобы звери прыгнули на постройку, и откуда её снимает камера (от постройки; вторая пара для прыжков зверей).
local DOWN = { stove = { 22, 12 }, home = { -9, 10 }, wheel = { 9, -6 }, kettle = { 10, -2 }, horn = { -5, 6 }, scope = { -14, -15 }, stand = { 13, -2 }, yard = { 22, 12 } } :: { [string]: { number } }
local EYE = { stove = { 18, -39, 11, -40 }, home = { 24, -36, 8, -40 }, wheel = { -2, -42 }, kettle = { -6, -38 }, horn = { 12.5, -39 }, scope = { 15, -36 }, stand = { -14, -36 }, yard = { 1, -25, 6, -36 } } :: { [string]: { number } }
-- Куда лезут звери, от самого лёгкого: x, y, z от постройки. Последнее место для самого тяжёлого, оно на снегу.
local ROOST = {
	stove_1 = { { 0, 11, 0.2 }, { 9, 0, -3 }, { -9, 0, -2 }, { 5, 0, -10 } },
	stove_2 = { { 0, 13.9, -3.9 }, { 0, 15.4, 7 }, { 0, 9.1, 1.6 }, { 13.5, 0, -9 } },
	stove_3 = { { 0, 15.5, -3 }, { 0, 17.2, 7.5 }, { 0, 8.3, 0.8 }, { 14, 0, -11 } },
	home_2 = { { 0, 15.4, 1.6 }, { 8.5, 0, -4 }, { -7.5, 0, -7 }, { 3.5, 0, -12.5 } },
	wheel_1 = { { 0, 12.2, 0 }, { 11.5, 0, -3 }, { -4, 0, -10.5 }, { 6, 0, -10.5 } },
	wheel_2 = { { 0, 18.2, 0 }, { 0, 9.6, -6.2 }, { 12.5, 0, -4 }, { 5, 0, -13 } },
	wheel_3 = { { 0, 17, -7 }, { 6, 16.9, -5.5 }, { 17, 0, -4 }, { 8, 0, -16 } },
	kettle_2 = { { 7, 0, -1 }, { 6.5, 0, 6 }, { -3, 0, 8.5 }, { 3, 0, 11 } },
	horn_2 = { { -1, 11.6, 0.4 }, { 8, 0, -2 }, { -6, 0, -9 }, { 5, 0, -10 } },
	scope_2 = { { 0, 10.9, -0.6 }, { 8, 0, 1 }, { 7, 0, 8 }, { 1, 0, 10 } },
	yard = { { 17.4, 0, 3.6 }, { -5.4, 0, -3.6 }, { 8.6, 0, 1 }, { 1.6, 0, 1.5 } }, -- кому ящика не досталось
	stand = { { -8.5, 0, -1 }, { -8, 0, 5.5 }, { -2, 0, 9.5 }, { -11, 0, 10 } },
} :: { [string]: { { number } } }
local FIND = { "res_ice", "res_log", "res_crystal", "res_brick", "res_candy", "res_coal", "res_shroom", "res_star" }
Balloon.FIND = FIND

function Balloon.size(name: string): number
	return Rules.SIZE[name] or 1
end

export type Host = {
	player: Player, plot: number, own: boolean, folder: Folder, step: number, stones: number, busy: boolean, -- step и stones: что на уступе стоит сейчас, busy: ещё строится
	name: (id: string, stage: number) -> string, -- модель ступени
	lower: (id: string, y: number) -> (), -- вдавить стоящее в снег
	hear: (Vector3, string, number?, number?, number?) -> (),
}
type Rider = { rig: Rig.Rig, act: any, high: number, bulk: number, fly: boolean, seat: { number }, land: number, go: ((number) -> any)?, off: number, home: number, perch: Vector3?, gone: boolean }
export type Air = {
	host: Host, at: CFrame, m: number, head: BalloonRig.Head, fly: string, down: string, sky: Trek.Sky?, land: Trek.Land?, mode: string, t: number, riders: { Rider }, crew: string, done: { [string]: boolean },
	sack: Toy?, look: string, size: number, now: number, rope: BasePart?, swing: Vector3, speed: Vector3, last: Vector3?, knot: number,
	shade: BasePart?, flakes: { any }, frozen: boolean, blink: number,
	ghost: Toy?, ghostName: string, ghostBorn: number, bar: { gui: BillboardGui, fill: Frame, text: TextLabel, spot: BasePart, name: TextLabel }?, clock: { gui: BillboardGui, text: TextLabel, spot: BasePart }?,
	built: Toy?, builtName: string, find: Toy?, findName: string, crates: { Toy }, old: { Toy }, plan: Unload.Plan?, firm: { BasePart }, -- crates: лежат на снегу, old: прошлые, plan: кто что несёт
}

local function frame(o: Air, id: string): CFrame -- постройка в осях шара
	return (o.at:ToObjectSpace(Rules.at(o.host.plot, id)))
end
local function near(o: Air, id: string): Vector3
	local d, b = DOWN[id], Rules.AT.balloon
	return V3((d[1] - b[1]) * o.m, 0, d[2] - b[2])
end
local function puff(o: Air, x: number, y: number, z: number, n: number, size: number, speed: number, spread: number?)
	local at = o.at * CF(x, y, z)
	Fx.burst(at, n, { color = WHITE, color2 = SNOW, size = size, life = 0.8, speed = speed, smoke = true, spread = spread or 80 })
end
local function ring(o: Air, x: number, z: number, r: number, count: number, n: number, size: number, speed: number, spread: number?)
	for i = 1, count do
		local a = i * 2 * pi / count
		puff(o, x + sin(a) * r, 0.3, z + cos(a) * r * 0.85, n, size, speed, spread)
	end
end
local function shake(o: Air, power: number)
	local far = (o.at.Position - Env.camera().CFrame.Position).Magnitude
	if far < 130 then
		Fx.shake(power * clamp(1.4 - far / 130, 0.2, 1))
	end
end
-- Один раз на своей секунде. Опоздавший старые удары не слышит.
local function once(o: Air, name: string, at: number): boolean
	if o.t >= at and not o.done[name] then
		o.done[name] = true
		return o.t < at + 0.35
	end
	return false
end

---------------------------------------------------------------------------
-- Звери
---------------------------------------------------------------------------
local SEATS = { { -5.2, -2.4, -0.2 }, { 5.0, -0.2, 0.2 }, { 1.8, 0.8, 0.1 }, { -2.0, 0.6, -0.12 } }
local LANDS = { 4.12, 4.42, 4.66, HEAVY }
local function drop(o: Air)
	for _, r in o.riders do
		if not r.gone then
			r.rig:destroy()
		end
	end
	table.clear(o.riders)
	o.crew = ""
end
local function crew(o: Air, who: { Trek.Rider }): string
	local text = ""
	for _, w in who do
		text ..= `{w.s}.{w.m}.{w.g or ""}|`
	end
	return text
end
-- Самый лёгкий первый, самый тяжёлый прыгает последним.
local function board(o: Air, who: { Trek.Rider })
	local text = crew(o, who)
	if o.crew == text and (#who == 0 or o.riders[1]) then
		return
	end
	drop(o)
	o.crew = text
	for _, w in who do
		if Rig.exists(w.s) then
			local core = Rig.core(w.s)
			local bulk = core.X * core.Y * core.Z
			local rig = Rig.new(w.s, Rig.heightFor(w.s, clamp(2.6 + 0.55 * bulk ^ (1 / 3), 3.6, 7.2), 7), nil, w.m, w.s)
			table.insert(o.riders, { rig = rig, act = Acting.new(o.at), high = rig.height, bulk = bulk, fly = rig.gait == "fly" or rig.gait == "bird", seat = SEATS[1], land = 0, go = nil, off = 0, home = 0, perch = nil, gone = false })
		end
	end
	table.sort(o.riders, function(a: Rider, b: Rider)
		return a.bulk < b.bulk
	end)
	local n = #o.riders
	for i, r in o.riders do
		local k = if i == n then 4 else i
		r.seat, r.land = SEATS[k], LANDS[k]
	end
end
local function seat(o: Air, r: Rider): CFrame
	local s = o.head.s
	return o.head.at * s.fly * s.basket * CF(r.seat[1] * o.m, 2, r.seat[2]) * A(0, r.seat[3] * o.m, 0)
end
local function mirror(o: Air, stops: { any }): { any }
	for _, p in stops do
		p[2] *= o.m
		p.yaw = if p.yaw then p.yaw * o.m else nil
		p.how = p[4]
	end
	return stops
end
-- По лестнице наверх к шару и в корзину, каждый по-своему.
local SPOT = { { -11, -5 }, { -18.5, -6 }, { -15.6, 3 }, { -23.5, 4.5 } }
local TIGHT = { { -11, -5 }, { -18.5, -6 }, { -15, -9.5 }, { -17, -15 } } -- печка уже стоит, во дворе могут лежать ящики: ждут правее
local function boarding(o: Air, r: Rider, i: number)
	local k = if i == #o.riders then 4 else i
	local tight = o.host.step > 0 or o.crates[1] ~= nil
	local spot, t0, x = (if tight then TIGHT else SPOT)[k], 0.05 + 0.16 * (4 - k), -22 + (if tight then { 5.6, 2.8, 1.6, 0.4 } else { 3, -3.2, 0.4, -0.8 })[k]
	local stops: { any } = {
		{ 0, x, -39, y = -9, yaw = pi }, { t0, x, -39, y = -9, yaw = pi }, { t0 + 0.32, x, -33.6, "run", y = -9, yaw = pi }, { t0 + 1.05, x, -20.2, "run", yaw = pi }, { t0 + 1.95, spot[1], spot[2], "run", yaw = -1.9 }, { 2.7, spot[1], spot[2], yaw = -1.7 },
	}
	local s = r.seat
	local how = if r.fly then "fly" else "leap"
	if k == 1 then
		for _, p in { { SNAP + 0.05, -11, -5, yaw = -2.2 }, { 3.2, -12, -6.4, "leap", high = 1.4, yaw = -2.6, sink = 0.05, set = 0.1 }, { 3.32, -12, -6.4, yaw = -2.2 }, { 3.62, -9.4, -5.4, "leap", high = 1.3, yaw = -1.9, sink = 0.08, set = 0.06 }, { 3.7, -9.4, -5.4, yaw = -1.9 } } do
			table.insert(stops, p)
		end
	else
		local wait, from = ({ 0, 3.35, 3.55, 3.7 })[k], (if tight then { { 0, 0 }, { -12.4, -4.6 }, { -10, -0.4 }, { -10.6, -3 } } else { { 0, 0 }, { -12.4, -4.6 }, { -10.6, 1.2 }, { -12.8, 3.6 } })[k]
		table.insert(stops, { wait, spot[1], spot[2], yaw = -1.6 })
		table.insert(stops, { r.land - (if k == 4 then 0.62 else 0.6), from[1], from[2], "run", yaw = -1.5 })
	end
	if r.fly then
		local was = stops[#stops]
		table.insert(stops, { r.land - 0.24, (was[2] + s[1]) / 2, (was[3] + s[2]) / 2, "fly", y = 8.4, yaw = -0.9 })
	end
	table.insert(stops, { r.land, s[1], s[2], how, high = if k == 4 then 7.6 else 6.6, yaw = s[3], y = 2, sink = if k == 4 then 0.16 else 0.1, set = 0.25 })
	table.insert(stops, { 20, s[1], s[2], yaw = s[3], y = 2 })
	r.go = Acting.path(mirror(o, stops))
	r.act.onFoot = function(_: string, q: Vector3, _: number)
		local v = r.act.vel.Magnitude
		if v > 6 and o.t < r.land and q.Y > -0.5 then
			puff(o, q.X, 0.3, q.Z, 3, 0.55, 4 + v * 0.25, 60)
		end
	end
end
local OFFS = { 4.93, 4.65, 4.78, 5.1 } -- кто когда спрыгивает
local function yard(o: Air): CFrame -- уступ в мире
	return Rules.frame(o.host.plot) * CF(0, 0.12, 0)
end
local function mirrored(o: Air, p: Vector3): Vector3
	return V3(p.X * o.m, p.Y, p.Z)
end
local function who(r: Rider, i: number, n: number): Unload.Who
	return { id = r.rig.id, scale = r.rig.scale, fly = r.fly, land = OFFS[if i == n then 4 else i] + 0.68 }
end
-- Из корзины на новую постройку, потом вниз по лестнице домой.
local function leaving(o: Air, r: Rider, i: number, name: string, P: CFrame, flight: (number) -> CFrame)
	local n = #o.riders
	local k = if i == n then 4 else i
	r.off = OFFS[k]
	local list = ROOST[name] or ROOST.stand
	local q = list[k]
	local job = if o.plan then o.plan.jobs[i] else nil
	local to = if job then o.at:PointToObjectSpace(yard(o) * mirrored(o, Unload.perch(job))) else P * V3(q[1] * o.m, q[2], q[3])
	local from = flight(r.off) * V3(r.seat[1] * o.m, 2, r.seat[2])
	r.land = r.off + clamp((to - from).Magnitude / 38, 0.5, 0.68)
	r.perch = to
	local m = o.m
	local turn = if job then job.yaw elseif k == 4 then -0.15 else -0.3
	local stops: { any } = {
		{ 0, from.X * m, from.Z, y = from.Y, yaw = r.seat[3] }, { r.off, from.X * m, from.Z, y = from.Y, yaw = r.seat[3] },
		{ r.land, to.X * m, to.Z, if r.fly then "fly" else "leap", high = if to.Y > 1 then 3.2 else 2.4, y = to.Y, yaw = turn, sink = 0.14, set = 0.25 },
	}
	if job then -- ящик ждёт перед мордой: понёс, поставил и домой
		local b = Rules.AT.balloon
		for _, p in job.stops do
			p[2] -= b[1]
			p[3] -= b[2]
			table.insert(stops, p)
		end
		r.home = job.home
		r.go = Acting.path(mirror(o, stops))
		r.act = Acting.new(o.at)
		r.act.keys = Unload.pose(job, m) :: any
		r.rig.anim.act = nil
		if job.grab - r.land > 1.3 then
			Acting.add(r.act, ({ "shake", "flare", "roar", "stomp" })[k], r.land + 0.3, min(1, job.grab - r.land - 0.4), 0.8, if k % 2 == 0 then -1 else 1)
		end
		Acting.add(r.act, "land", r.land, 0.5, 0.6)
		return
	end
	-- Домой: слез, добежал до лестницы и сбежал во двор.
	local out = if o.plan then max(7.3, o.plan.last + 0.4) + 0.3 * (n - i) else 7.3 + 0.3 * (n - i) -- без ящика: радуется, пока другие носят
	local x = -22 + ({ 2.6, -2.8, 0.6, -0.6 })[k]
	local foot = V3(to.X * m, 0, to.Z)
	table.insert(stops, { out, foot.X, foot.Z, y = to.Y, yaw = turn })
	if to.Y > 1 then
		local way = V3(x, 0, -14) - foot
		foot += way.Unit * min(12, way.Magnitude * 0.6)
		out += 0.6
		table.insert(stops, { out, foot.X, foot.Z, "leap", high = 2.5, y = 0, sink = 0.14, set = 0.15 })
	end
	if o.plan and foot.X > -8 then -- стоял за игроком: обходит его со двора
		local round = V3(-11, 0, -6)
		out += (round - foot).Magnitude / 16
		foot = round
		table.insert(stops, { out, foot.X, foot.Z, "run" })
	end
	local far = (V3(x, 0, -20.2) - foot).Magnitude
	out += max(0.3, far / 23)
	table.insert(stops, { out, x, -20.2, "run", yaw = 0 })
	table.insert(stops, { out + 0.75, x, -33.6, "run", y = -9, yaw = 0 })
	table.insert(stops, { out + 1.2, x, -43, "run", y = -9, yaw = 0 })
	r.home = min(out + 1.2, 14.9)
	r.go = Acting.path(mirror(o, stops))
	r.act = Acting.new(o.at)
	r.rig.anim.act = nil
	if o.plan then
		for j = 1, 4 do
			local at = r.land + 0.6 + 1.25 * j
			if at + 1 < out - 0.7 then
				Acting.add(r.act, ({ "look", "tilt", "roar", "shake" })[(j + k) % 4 + 1], at, 1, 0.8, if j % 2 == 0 then -1 else 1)
			end
		end
	end
	-- Радуется каждый по-своему.
	Acting.add(r.act, ({ "shake", "flare", "roar", "stomp" })[k], r.land + 0.32, ({ 0.9, 1, 1.1, 1 })[k], 0.8, if k % 2 == 0 then -1 else 1)
end
local function act(o: Air, r: Rider, t: number, dt: number): CFrame -- шаг зверя по его пути, возвращает место в мире
	r.act.t = t
	local at, mood, speed = Acting.follow(r.act, r.rig.anim, (r.go :: any)(t))
	at = o.at * at
	Animator.step(r.rig, dt, at, mood :: any, speed)
	return at
end

---------------------------------------------------------------------------
-- Мешок на верёвке
---------------------------------------------------------------------------
local TOP = 11.34 -- верх узла в мерках лепки
local function sackSize(fill: number): number
	return 0.42 + 0.93 * clamp(fill, 0, 1) ^ 0.6
end
local function sack(o: Air, w: number): Toy
	local name = Trek.LOOK[w] or "haul_snow"
	local old = o.sack
	if old and o.look == name then
		return old
	end
	if old then
		old.model:Destroy()
	end
	local new = toy(name, 1, o.host.folder)
	o.sack, o.look = new, name
	if not o.rope then
		o.rope = Make.part(V3(0.36, 1, 0.36), FAR, Color3.fromHex("F0D9A4"), o.host.folder)
	end
	return new
end
local function cord(o: Air, a: Vector3, b: Vector3)
	local rope = o.rope
	if rope then
		local d = (a - b).Magnitude
		if abs(rope.Size.Y - d) > 0.02 then
			rope.Size = V3(0.36, max(0.1, d), 0.36)
		end
		table.insert(Rig.moveParts, rope)
		table.insert(Rig.moveFrames, CFrame.lookAt((a + b) / 2, a, V3(1, 0, 0)) * A(pi / 2, 0, 0))
	end
end
local function noSack(o: Air)
	if o.sack then
		o.sack.model:Destroy()
		o.sack = nil
	end
	if o.rope then
		o.rope:Destroy()
		o.rope = nil
	end
end
local function hook(o: Air): Vector3
	local s = o.head.s
	return o.head.at * s.fly * s.basket * V3(0, 0.2, 0)
end
-- Отстаёт от шара и раскачивается.
local function pendulum(o: Air, dt: number, stir: number)
	local at = o.at:PointToObjectSpace(hook(o))
	local v = if o.last and dt > 0 then (at - o.last) / dt else V3()
	o.last = at
	local acc = if dt > 0 then (v - o.speed) / dt else V3()
	o.speed = v
	if acc.Magnitude > 400 then
		acc = V3()
	end
	local s = o.swing
	local sv = (o :: any).sv or V3()
	sv += (V3(-acc.X, 0, -acc.Z) * stir - s * 9 - sv * 0.8) * min(dt, 0.05)
	s += sv * min(dt, 0.05);
	(o :: any).sv = sv
	o.swing = V3(clamp(s.X, -0.55, 0.55), 0, clamp(s.Z, -0.55, 0.55))
end
local function hangs(o: Air, g: number): CFrame -- место висящего мешка в мире
	return CF(hook(o)) * o.at.Rotation * A(-o.swing.Z, 0, o.swing.X) * CF(0, -ROPE - TOP * g, 0)
end

---------------------------------------------------------------------------
-- Призрак следующей постройки и полоса ящиков: видит только хозяин
---------------------------------------------------------------------------
local function noGhost(o: Air)
	if o.ghost then
		o.ghost.model:Destroy()
	end
	o.ghost, o.ghostName = nil, ""
end
local function ghost(o: Air, step: number, have: number, deep: number?): (Trek.Step, CFrame) -- что строится и где
	local next = Trek.next(step)
	local at = Rules.at(o.host.plot, next.id)
	local name = o.host.name(next.id, next.stage)
	if next.stage > 1 and not deep then -- прежняя ступень стоит на этом месте сама, второй поверх неё не надо
		noGhost(o)
		return next, at
	end
	if o.ghostName ~= name then
		noGhost(o)
		o.ghost, o.ghostName, o.ghostBorn = toy(name, Balloon.size(name), o.host.folder), name, o.now
		for _, b in (o.ghost :: Toy).bits do
			b.part.CastShadow = false
		end
		o.knot = -1
	end
	local g = o.ghost :: Toy
	local clear = deep or 0.7 - 0.45 * have / next.cost
	if o.knot ~= clear and (abs(o.knot - clear) > 0.02 or not deep) then
		o.knot = clear
		fade(g, clear)
	end
	return next, at
end
local LOW = 3.6 -- полоса висит перед постройкой на уровне глаз: выше её закрыл бы верх экрана
local GOLD, NIGHT = Color3.fromHex("FFC53A"), Color3.fromHex("26305A")
-- Издалека табличка крупнее: на телефоне её читают с другого края уступа.
local function grown(at: Vector3): number
	return clamp((at - Env.camera().CFrame.Position).Magnitude / 24, 1, 2.6)
end
local function bar(o: Air, id: string, at: Vector3, have: number, cost: number, on: boolean, k: number?)
	local b = o.bar
	if not b then
		local spot = Make.anchor(CF(at), o.host.folder)
		local gui = Ui.new("BillboardGui", { Name = "Boxes", Size = UDim2.fromScale(12, 5.4), LightInfluence = 0, MaxDistance = 260, StudsOffset = V3(0, 0, 9) }, spot) :: BillboardGui
		local plate = Ui.panel(gui, UDim2.fromScale(0.5, 0.5), UDim2.fromScale(0.94, 0.92), NIGHT, Vector2.new(0.5, 0.5), "world")
		local name = Ui.text(plate, "", UDim2.fromScale(0.06, 0.07), UDim2.fromScale(0.88, 0.32), 40) -- что строится
		name.TextScaled = true
		Ui.sticker(plate, "crate_1", UDim2.fromScale(0.18, 0.64), UDim2.fromScale(0.3, 0.6), Vector2.new(0.5, 0.5))
		local text = Ui.text(plate, "", UDim2.fromScale(0.35, 0.39), UDim2.fromScale(0.58, 0.28), 40, { color = GOLD })
		text.TextScaled = true
		local bed = Ui.new("Frame", { BackgroundColor3 = Color3.fromHex("4A5688"), Position = UDim2.fromScale(0.35, 0.68), Size = UDim2.fromScale(0.58, 0.14), BorderSizePixel = 0 }, plate)
		Ui.new("UICorner", { CornerRadius = UDim.new(0.3, 0) }, bed)
		local fill = Ui.new("Frame", { BackgroundColor3 = GOLD, Size = UDim2.fromScale(0, 1), BorderSizePixel = 0 }, bed) :: Frame
		Ui.new("UICorner", { CornerRadius = UDim.new(0.3, 0) }, fill)
		b = { gui = gui, fill = fill, text = text, spot = spot, name = name }
		o.bar = b :: any
	end
	local one = b :: any
	one.gui.Enabled = on
	if on then
		local text = `{math.floor(have + 0.001)}/{cost}`
		if one.text.Text ~= text then
			one.text.Text = text
			one.name.Text = L.t("build_" .. id)
		end
		one.fill.Size = UDim2.fromScale(clamp(have / cost, 0, 1), 1)
		local z = (k or 1) * grown(at)
		one.gui.Size = UDim2.fromScale(12 * z, 5.4 * z)
		table.insert(Rig.moveParts, one.spot)
		table.insert(Rig.moveFrames, CF(at))
	end
end
-- Табличка у шара: на снегу зовёт за ящиками, в небе считает до первого и до полного мешка. have: сколько уже набралось, nil на снегу.
local function clock(o: Air, at: Vector3?, left: number, have: number?)
	local c = o.clock
	if not at then
		if c then
			c.gui.Enabled = false
		end
		return
	end
	if not c then
		local spot = Make.anchor(CF(at), o.host.folder)
		local gui = Ui.new("BillboardGui", { Name = "Clock", Size = UDim2.fromScale(15, 3.8), LightInfluence = 0, MaxDistance = 300, StudsOffset = V3(0, 0, 8) }, spot) :: BillboardGui
		local plate = Ui.panel(gui, UDim2.fromScale(0.5, 0.5), UDim2.fromScale(0.96, 0.92), NIGHT, Vector2.new(0.5, 0.5), "world")
		local text = Ui.text(plate, "", UDim2.fromScale(0.23, 0.16), UDim2.fromScale(0.71, 0.56), 40)
		text.TextScaled = true
		Ui.sticker(plate, "crate_1", UDim2.fromScale(0.13, 0.46), UDim2.fromScale(0.2, 0.84), Vector2.new(0.5, 0.5))
		c = { gui = gui, text = text, spot = spot }
		o.clock = c :: any
	end
	local one = c :: any
	one.gui.Enabled = true
	local text = if not have then L.t("sky_rest") elseif left <= 0 then L.t("sky_full") elseif have < 1 then L.t("sky_first", L.time(left)) else L.t("sky_have", have, L.time(left))
	if one.text.Text ~= text then
		one.text.Text = text
	end
	local z = grown(at)
	one.gui.Size = UDim2.fromScale(15 * z, 3.8 * z)
	table.insert(Rig.moveParts, one.spot)
	table.insert(Rig.moveFrames, CF(at))
end
-- Обычный показ: призрак вырастает из снега и ждёт.
local function plan(o: Air, step: number, have: number)
	local next, at = ghost(o, step, have)
	local g = o.ghost
	if g then
		local u = o.now - o.ghostBorn
		if u < 1.2 or not g.gone then
			g.gone = u >= 1.2 -- вырос и стоит
			local k = if u >= 1.2 then 1 else spring(u, 0, 11, 6)
			whole(g, at, V3(0.5 + 0.5 * min(1, k), max(0.02, k), 0.5 + 0.5 * min(1, k)))
		end
	end
	bar(o, next.id, at.Position + V3(0, LOW + (grown(at.Position) - 1) * 2, 0), have, next.cost, true)
end

---------------------------------------------------------------------------
-- Тень и находка
---------------------------------------------------------------------------
local function shade(o: Air, x: number, z: number, r: number, dark: number)
	local p = o.shade
	if not p then
		p = Make.part(V3(0.06, 2, 2), FAR, Color3.fromHex("2F4A86"), o.host.folder, nil, Enum.PartType.Cylinder)
		o.shade = p
	end
	local one = p :: BasePart
	if abs(one.Size.Y - 2 * r) > 0.1 then
		one.Size = V3(0.06, 2 * r, 2 * r)
	end
	one.Transparency = 1 - dark
	-- Круг не свешивается с кромки уступа.
	local b = Rules.AT.balloon
	table.insert(Rig.moveParts, one)
	table.insert(Rig.moveFrames, if dark < 0.02 then FAR else o.at * CF(clamp(x, (-35 + r - b[1] * o.m), (35 - r - b[1] * o.m)), 0.16, clamp(z, -14.2 + r - b[2], 29 - r - b[2])) * A(0, 0, pi / 2))
end
local function noCrates(list: { Toy })
	for _, c in list do
		c.model:Destroy()
	end
	table.clear(list)
end
-- Мешок лопнул, ящики раскатились: каждому зверю свой, лишние столбиком. Дальше их несут звери.
local function crates(o: Air, plan: Unload.Plan, t: number)
	if t < OPEN - 0.05 then
		return
	end
	local base = yard(o)
	local n = 0
	local function one(at: CFrame, still: boolean, k: number)
		n += 1
		local c = o.crates[n]
		if not c then
			c = toy("crate_1", 1, o.host.folder)
			o.crates[n] = c
		end
		if not (still and c.gone) then
			c.gone = still -- лежит: больше не двигаем
			whole(c, at, V3(1 - k * 0.5, 1 + k, 1 - k * 0.5))
		end
	end
	local out = ease((t - OPEN) / 0.4)
	for i, r in o.riders do
		local job = plan.jobs[i]
		if job then
			local k = osc(t, OPEN + 0.05 * i, 0.16, 15, 5) + osc(t, job.set, -0.13, 18, 7)
			local at
			if t < job.grab or r.gone or not r.rig.root then
				local lie = if t < job.grab then job.from else job.to
				at = base * CF(mirrored(o, lie * (if t < OPEN + 0.4 then 0.55 + 0.45 * out else 1))) * A(0, (if t < job.grab then job.yaw else job.turn) * o.m, 0)
			else
				at = Unload.crate(job, who(r, i, #o.riders), r.rig, base, o.m, r.rig.root, t)
			end
			one(at, t > job.set + 0.8, k)
		end
	end
	for i, at in plan.heap do
		local k = osc(t, OPEN + 0.06 * i, 0.16, 15, 5)
		local p = at.Position
		one(base * CF(mirrored(o, p)) * A(0, (select(2, at:ToOrientation())) * o.m, 0), t > OPEN + 1.6, k)
	end
end
local function noFind(o: Air)
	if o.find then
		o.find.model:Destroy()
	end
	o.find, o.findName = nil, ""
end

---------------------------------------------------------------------------
-- Отправление
---------------------------------------------------------------------------
local AIR = { { 0, 0 }, { 0.42, 0 }, { 1.12, 0.46 }, { 1.4, 0.42 }, { 1.5, 0.42 }, { 2.4, 1 }, { 8, 1 } }
local PITCH: { any } = { { 0, 1 }, { 0.42, 1 }, { 1.1, 0.66 }, { 1.4, 0.73 }, { 1.52, 0.73 }, { 2.35, 0.29 }, { SNAP - 0.08, 0.36 }, { SNAP + 0.22, -0.11, snap = true }, { SNAP + 0.46, 0.055 }, { SNAP + 0.74, -0.017 }, { SNAP + 1, 0 }, { 9, 0 } }
local PUFF: { any } = { { 0, 0 }, { 0.45, 0 }, { 1.1, 0.75 }, { 1.4, 0.7 }, { 1.55, 0.6 }, { 2.4, 1.15 }, { SNAP - 0.05, 1.35 }, { SNAP + 0.12, -0.05, snap = true }, { 8, 0 } }
local ROUND = { { 0, 0 }, { 0.12, 0 }, { 0.4, 1 }, { 1.1, 1 }, { 1.22, 0 }, { 1.42, 0 }, { 1.54, 1 }, { 2.38, 1 }, { 2.5, 0 }, { 8, 0 } }
local SHUT: { any } = { { 0, 1 }, { 0.12, 1 }, { 0.4, 0 }, { 1.1, 0 }, { 1.22, 1 }, { 1.42, 1 }, { 1.54, 0 }, { 2.38, 0 }, { 2.5, 1 }, { SNAP - 0.02, 1 }, { SNAP + 0.12, 0, snap = true }, { 8, 0 } }
local LID: { any } = { { 0, 1 }, { 2.35, 1 }, { 2.52, 2 }, { SNAP, 2 }, { SNAP + 0.1, -1, snap = true }, { SNAP + 0.6, -0.6 }, { 3.9, 0.12 }, { HEAVY - 0.1, 0.1 }, { HEAVY + 0.08, -0.9, snap = true }, { 5.7, 0.15 }, { 8, 0.1 } }
local BROW: { any } = { { 0, 0 }, { 2.4, -0.2 }, { SNAP, -0.4 }, { SNAP + 0.12, 1.5, snap = true }, { 3.9, 0.5 }, { HEAVY, 0.4 }, { HEAVY + 0.1, 1.4 }, { 5.8, 0.2 }, { OFF, 0.8 }, { 8, 0.6 } }
local LOOKX = { { 0, 0 }, { 3.5, 0 }, { 3.85, -0.42 }, { 5.4, -0.45 }, { 5.9, 0 }, { 6.6, 0.12 }, { 7, -0.35 }, { 8, -0.4 } }
local LOOKY = { { 0, 0 }, { 3.5, 0 }, { 3.85, 0.25 }, { 4.6, 0.05 }, { 5, 0.2 }, { 5.9, 0 }, { 6.6, 0 }, { 7, 0.1 }, { 8, 0 } }

local function rises(t: number): CFrame -- полёт корзины после отрыва, на HOVER успокаивается
	local u = max(0, t - OFF)
	local y
	if u < 1.55 then
		y = 3.1 * u * u + 3.6 * u * ease(u / 0.4)
	else
		local y0, v0 = 3.1 * 1.55 * 1.55 + 3.6 * 1.55, 6.2 * 1.55 + 3.6
		y = HOVER - (HOVER - y0) * exp(-v0 / (HOVER - y0) * (u - 1.55))
	end
	local calm = exp(-0.8 * max(0, u - 1.4))
	return CF(1.2 * sin(u * 1.3) * min(1, u) * calm, y, 2 * (1 - exp(-0.5 * u))) * A(0, -0.42 * ease((u - 0.25) / 1.3) * (1 - ease((u - 2.4) / 2.1)), 0.05 * sin(u * 2.4) * min(1, u * 2) * calm)
end
local function sends(o: Air, t: number, dt: number)
	local s, m = o.head.s, o.m
	s.air, s.pitch, s.puff, s.o, s.shut, s.lid, s.brow = key(AIR, t), key(PITCH, t), key(PUFF, t), key(ROUND, t), key(SHUT, t), key(LID, t), key(BROW, t)
	s.look = V3(key(LOOKX, t), key(LOOKY, t) * m, 0)
	s.roll = 0.018 * hill(t, 2.45, 2.6, SNAP - 0.02, SNAP) * sin(t * 70) + (osc(t, SNAP + 0.1, 0.05, 6, 1.6) + osc(t, HEAVY, 0.1, 6.2, 1.5)) * m
	s.nod = osc(t, HEAVY, 0.05, 7, 1.8)
	s.ripple = 1.5 * (hill(t, 0.1, 0.35, 1, 1.25) + 0.7 * hill(t, 1.5, 1.7, 2.1, 2.4))
	s.squash = osc(t, SNAP + 0.2, 0.07, 11, 3.2) + osc(t, HEAVY, 0.055, 10, 2.8) - 0.05 * hill(t, 5.7, 6.1, OFF, OFF + 0.35)
	s.horn = if t < SNAP then 0.12 * ease(t / 2.4) else 1 - exp(-7 * (t - SNAP)) * cos(15 * (t - SNAP)) * 0.88
	s.hornz = osc(t, HEAVY, 0.1, 13, 3) + osc(t, OFF + 0.1, 0.09, 11, 2.5)
	s.slack, s.rise = 1 - ease((t - 1.6) / 1.35), 3.9 * ease((t - HEAVY + 0.02) / 0.4)
	-- Корзина: шар её чуть поднял, каждый гость её качает.
	local up = 0.75 * ease((t - SNAP - 0.15) / 0.4) + 0.2 * ease((t - 5.5) / 0.35) + osc(t, SNAP + 0.3, 0.25, 12, 4)
	local tiltZ, tiltX = 0, 0
	for i, r in o.riders do
		if i < #o.riders then
			up -= 0.13 * ease((t - r.land + 0.02) / 0.1)
			up += osc(t, r.land, -0.24, 14, 5)
			tiltZ += osc(t, r.land, -0.012 * r.seat[1], 11, 4)
			tiltX += osc(t, r.land, 0.03, 9, 4)
		end
	end
	up += -0.55 * ease((t - HEAVY + 0.01) / 0.07) + 0.75 * ease((t - 5.5) / 0.35)
	tiltZ += osc(t, HEAVY, -0.5, 8.2, 2.7)
	tiltX += osc(t, HEAVY, -0.14, 9, 3) + osc(t, OFF, 0.05, 6, 1.5)
	s.basket = CF(0, max(up, -0.35) + 5.2 * abs(sin(tiltZ)), 0) * A(tiltX, 0, tiltZ * m)
	s.swing = V3(tiltX * 1.5 + osc(t, OFF, 0.2, 7, 1.4), 0, osc(t, HEAVY, 0.8, 7, 2) * m)
	s.pull = 0.15 + 0.85 * ease((t - 5.45) / 0.35)
	s.fly = rises(t)
	table.clear(s.whip)
	local K = s.fly * s.basket
	for j = 0, 3 do
		local v = t - PEGS[j]
		local at, a = o.head.pegs[j], pi / 4 + j * pi / 2
		if v <= 0 then
			local w = hill(t, 5.55, 5.8, PEGS[j] - 0.01, PEGS[j])
			s.peg[j] = CF(at) * A(0.12 * w * sin(t * 60 + j), 0, 0.12 * w * cos(t * 55 + j))
		else
			local hang = K * V3(-sin(a) * 7.9, 4.6, -cos(a) * 6.1) + V3(sin(v * 5 + j) * 2.2 * exp(-v * 0.8), -8.5, cos(v * 4.4 + j) * 1.8 * exp(-v * 0.8))
			local hop = at + V3(sin(a) * 3.5 * v, 15 * v - 16 * v * v, 0)
			s.peg[j] = CF(hop:Lerp(hang, ease(v / 0.75))) * A(-v * 9 * exp(-v * 1.6), j, 0.4 * sin(v * 6) * exp(-v * 0.5))
			s.whip[j] = V3(sin(a + 1) * 1.5, 1.6, 1) * exp(-v * 4) * sin(v * 18)
		end
	end
	o.head.pose(t)
	-- Звери: пришли, смотрят, прыгают в корзину.
	local n = #o.riders
	local heavy = o.riders[n]
	for i, r in o.riders do
		if not r.go then
			boarding(o, r, i)
		end
		local g = nil
		if t < r.land - 0.7 and t > 1.7 then
			g = { at = o.at * V3(0, if t < 2.6 then 3 else 20, if t < 2.6 then 18 else -8), k = 0.9 }
		end
		(r.rig.anim :: any).gaze = g
		local at = act(o, r, t, dt)
		if t >= r.land then
			at = seat(o, r)
			local small = i == 1 and n >= 3 and heavy.high > r.high * 1.5
			if i < n and not (small and t > HEAVY) then
				at *= CF(0, toss(t, HEAVY + 0.02, clamp(9 / r.high, 0.9, 2.4), 0.5), 0)
			elseif i < n then -- малыша подбросило, и он сел тяжёлому на голову
				local crown = heavy.rig:node("Head").Position + V3(0, 0.3 * heavy.high, 0)
				local top = CF(crown) * at.Rotation
				local u = (t - HEAVY - 0.02) / 0.84
				if u >= 1 then
					at = top * CF(0, 0.6 * exp(-9 * (u - 1)) * abs(sin(12 * (u - 1))), 0)
				else
					at = at:Lerp(top, u) * CF(0, 5.2 * 4 * u * (1 - u), 0) * CF(0, 0.45 * r.high, 0) * A(-2 * pi * ease(u), 0, 0) * CF(0, -0.45 * r.high, 0)
				end
			end
			r.rig:place(at)
		end
		if once(o, "in" .. i, r.land) then
			if i == n then
				shake(o, 0.8)
				ring(o, 0, 0, 7.5, 12, 5, 1.5, 15, 60)
				o.host.hear(at.Position, "land", 0.75, 1)
				o.host.hear(at.Position, "creak", 0.8, 0.8)
			else
				puff(o, r.seat[1] * m, 0.2, -6, 4, 0.8, 7)
				o.host.hear(at.Position, "boing", 1.3 - 0.12 * i, 0.4)
			end
		end
	end
	if once(o, "suck", 0.3) or once(o, "suck2", 1.5) then
		o.host.hear(o.head.mouth(), "balloon.breath", 0.8, 0.9)
	end
	if once(o, "snap", SNAP + 0.04) then
		shake(o, 0.45)
		o.host.hear(o.head.mouth(), "boing", 0.6, 1)
		o.host.hear(o.head.mouth(), "balloon.hum", 1.25, 0.7, 200)
		for x = -12, 12, 4 do
			puff(o, x, 0.4, 4 + 3 * sin(x * 2), 6, 1.3, 12, 75)
		end
	end
	for j = 0, 3 do
		if once(o, "peg" .. j, PEGS[j]) then
			local q = o.head.pegs[j]
			puff(o, q.X, 0.3, q.Z, 10, 1.1, 14, 50)
			o.host.hear(o.at * q, "snap", 0.9 + 0.08 * j, 0.6)
		end
	end
	if once(o, "off", OFF) then
		shake(o, 0.35)
		ring(o, 0, 0, 6, 8, 5, 1.2, 9, 70)
		o.host.hear(o.at.Position, "bo_fly", 0.8, 0.8)
	end
	-- Вдох: снег тянется в рот. Только рядом.
	if t < 2.6 and (o.host.own or (o.at.Position - Env.camera().CFrame.Position).Magnitude < 90) then
		if not o.flakes[1] then
			local rng = Random.new(5)
			for i = 1, 64 do
				local a, r = rng:NextNumber(0, 2 * pi), rng:NextNumber(9, 19)
				local p = Make.part(V3(0.4, 0.4, 0.4), FAR, if i % 3 == 0 then SNOW else WHITE, o.host.folder, nil, Enum.PartType.Ball)
				p.CastShadow = false
				o.flakes[i] = { part = p, from = V3(cos(a) * r * 1.1, rng:NextNumber(0.2, 5.5), sin(a) * r * 0.8), at = if i <= 26 then rng:NextNumber(0.35, 0.85) else rng:NextNumber(1.5, 2.1), long = rng:NextNumber(0.28, 0.44), k = rng:NextNumber(0.5, 1.15) }
			end
		end
		local mouth = o.head.mouth()
		for _, f in o.flakes do
			local u = (t - f.at) / f.long
			local to = FAR
			if u > 0 and u < 1 then
				local from = V3(mouth.X + f.from.X, o.at.Position.Y + f.from.Y, mouth.Z + f.from.Z)
				to = CF(from:Lerp(mouth, u * u) + V3(0, 3 * sin(pi * u * u) * (0.4 + f.k), 0))
				f.part.Size = ONE * (f.k * 1.1 * (1 - 0.6 * u * u) * min(1, u * 6))
			end
			table.insert(Rig.moveParts, f.part)
			table.insert(Rig.moveFrames, to)
		end
	elseif o.flakes[1] then
		for _, f in o.flakes do
			f.part:Destroy()
		end
		table.clear(o.flakes)
	end
	shade(o, s.fly.X, s.fly.Z, 10, 0.3 * ease((t - OFF) / 2))
end

---------------------------------------------------------------------------
-- В небе: шар висит и покачивается, мешок растёт
---------------------------------------------------------------------------
local function sways(now: number): CFrame
	return CF(1.1 * sin(now * 0.31), 0.7 * sin(now * 0.53) + 0.3 * sin(now * 1.1), 0.8 * sin(now * 0.23 + 1)) * A(0.012 * sin(now * 0.47), 0.09 * sin(now * 0.19), 0.02 * sin(now * 0.37))
end
local function sails(o: Air, t: number, now: number, dt: number)
	local sky = o.sky :: Trek.Sky
	if not o.frozen then
		o.frozen = true
		o.head.place(o.at)
		for _ = 1, 2 do
			sends(o, SAIL, 0)
		end
	end
	local k = ease((t - SAIL) / 3)
	o.head.place(o.at * CF():Lerp(sways(now), k))
	for _, r in o.riders do
		if (o :: any).perched and (o :: any).perched[r] then
			r.rig:place(o.head.at * (o :: any).perched[r])
		end
	end
	-- Смотрит по сторонам, на хозяина под шаром и моргает.
	local s = o.head.s
	local c = (now * 0.37 + o.host.plot * 0.61) % 6
	local wink = hill(c, 2, 2.05, 2.07, 2.16) + hill(c, 2.26, 2.31, 2.33, 2.42)
	local me = o.head.at:PointToObjectSpace(Env.camera().CFrame.Position)
	local side = clamp(math.atan2(me.X, -me.Z), -1.2, 1.2)
	local look = V3(-0.42, -0.42 * side + 0.12 * sin(now * 0.6), 0):Lerp(V3(-0.1, 0.4 * sin(now * 0.4), 0), ease((sin(now * 0.27) - 0.2) * 3))
	o.head.face(max(0.1, wink), look)
	s.look, s.lid = look, 0.1
	local fill = Trek.fill(sky.from, sky.quick, now)
	local g = sackSize(fill) * ease((t - 9) / 1.4)
	local bag = sack(o, sky.w)
	pendulum(o, dt, 0.02)
	o.swing += V3(0.0022 * sin(now * 1.3), 0, 0.0016 * sin(now * 0.9)) * min(1, dt * 60)
	if g > 0.05 then
		o.size = g
		local at = hangs(o, g)
		local swell = 1 + 0.012 * sin(now * 2.1) -- дышит
		whole(bag, at, V3(g * swell, g, g * swell))
		cord(o, hook(o), at * V3(0, (TOP + 0.1) * g, 0))
		if o.host.own then
			-- Пока пусто, часы ведут счёт до первого ящика, потом до полного мешка.
			local have = Trek.load(sky.from, sky.quick, now)
			clock(o, at * V3(0, 5.2 * g, 0), sky.from + (if have < 1 then Trek.when(1, sky.quick) else Trek.when(Trek.FULL, sky.quick)) - now, have)
		end
	end
	shade(o, o.head.at.Position.X - o.at.Position.X, 0, 10, 0.3)
end

---------------------------------------------------------------------------
-- Возвращение
---------------------------------------------------------------------------
local LID2: { any } = { { 0, 0.1 }, { 0.28, 0.1 }, { 0.44, -1 }, { 0.85, -0.5 }, { 1.2, 0.3 }, { LETGO - 0.4, 0.35 }, { LETGO - 0.1, 0 }, { HIT - 0.05, 0.1 }, { HIT + 0.08, -0.8, snap = true }, { 3.25, 0 }, { OPEN + 0.05, 0 }, { OPEN + 0.25, -1 }, { 4.9, 0.1 }, { 6.0, 0.1 }, { 6.1, 1 }, { 6.22, 0.1 }, { 9.7, 0.15 }, { 10.6, 0.7 }, { 11.4, 1 }, { 20, 1 } }
local BROW2: { any } = { { 0, 0.4 }, { 0.28, 0.4 }, { 0.46, 1.6 }, { 1.1, 0.2 }, { 1.7, -0.2 }, { HIT, 0.4 }, { HIT + 0.1, 1.4 }, { 3.25, 0.5 }, { OPEN + 0.2, 1.3 }, { 5, 0.6 }, { 9.6, 0.4 }, { 11, 0 }, { 20, 0 } }
local PUFF2 = { { 0, 0 }, { 0.6, 0 }, { 1.0, 1.1 }, { 1.7, 1.0 }, { LETGO - 0.1, 0 }, { 9.4, 0 }, { 9.7, 0.9 }, { 10.2, 0.4 }, { 11.2, 0 }, { 20, 0 } }
local ROUND2 = { { 0, 0 }, { 0.8, 0 }, { 1.05, 1 }, { LETGO - 0.4, 1 }, { LETGO - 0.12, 0 }, { 9.45, 0 }, { 9.75, 1 }, { 11.6, 1 }, { 12.2, 0 }, { 20, 0 } }
local SHUT2 = { { 0, 0 }, { 11.6, 0 }, { 12.2, 1 }, { 20, 1 } }
local AIR2 = { { 0, 1 }, { 9.7, 1 }, { 10.7, 0.72 }, { 12.6, 0 }, { 20, 0 } }
local PITCH2 = { { 0, 0 }, { 10, 0 }, { 10.5, -0.05 }, { 12.2, 0.94 }, { 12.5, 1.03 }, { 12.8, 1 }, { 20, 1 } }
local LOOKX2 = { { 0, -0.42 }, { 0.9, -0.45 }, { 1.6, -0.55 }, { 4.6, -0.55 }, { 5.2, -0.3 }, { 7.5, -0.3 }, { 9, 0 }, { 20, 0 } }

-- Мешок не падает на стоящую постройку, если новую ступень из него не построить.
local function beside(land: Trek.Land): boolean
	return land.have + land.n < Trek.next(land.step).cost
end
local WORDS = { "Body", "F0", "F1", "F2", "F3", "F4", "F5", "G0", "G1", "G2", "G3", "G4", "G5", "K" }
-- Постройка раскладывается: тело пружиной вверх, остальные узлы за ним по очереди снизу вверх, голова последней.
local LATE = { Wing1 = 0.3, Wing2 = 0.39, Nest1 = 0.5, Nest2 = 0.6, Tail = 0.5, Pipe = 0.62, Head = 0.78 } :: { [string]: number }
local function unfold(o: Air, g: Toy, at: CFrame, t: number)
	local T, Z = {}, {}
	local thump, last = 0, 0
	for i, r in o.riders do
		local hard = if i == #o.riders then 1.5 else 0.8
		if r.off > 0 then
			thump += osc(t, r.land, -0.035 * hard, 16, 6)
			last = max(last, r.land)
		end
	end
	-- Последний сел: постройка осела и встряхнулась.
	thump += osc(t, last + 0.28, 0.045, 13, 5)
	local b, wide = max(0, spring(t, OPEN + 0.04, 13, 5.5)), 0.55 + 0.45 * min(1.1, spring(t, OPEN, 11, 7)) - thump * 0.6
	local body = if t < OPEN + 0.04 then NIL else V3(wide, max(0.05, b) + thump, wide)
	Z.Body = body
	local twist = A(0, 0.5 * (1 - spring(t, OPEN + 0.04, 9, 5)) * o.m, 0)
	T.Body = twist
	local small = not g.pivot.Wing1 -- у первой ступени крыльев нет: голова растёт вместе с телом, на ней труба
	for i, n in g.nodes do
		if n ~= "Body" then
			local pv = g.pivot[n] or NIL
			local t0 = OPEN + (if small and n == "Head" then 0.08 elseif small and n == "Pipe" then 0.62 else LATE[n] or 0.25 + 0.09 * i)
			local u = spring(t, t0, 13, 5.5)
			local lift = CF(pv * body - pv)
			if t < t0 then
				Z[n] = NIL
			elseif string.sub(n, 1, 4) == "Wing" then
				local way = if pv.X > 0 then 1 else -1
				Z[n] = ONE * min(1, u * 3 + 0.001)
				T[n] = lift * A(0, way * 0.45 * osc(t, OPEN + 0.55, 1, 15, 3.5), -way * 1.5 * (1 - u))
			elseif n == "Tail" then
				Z[n], T[n] = V3(max(0.08, u), min(1, 0.5 + u * 0.5), 1), lift * A(1.35 * (1 - u), 0, 0)
			elseif n == "Head" then
				Z[n] = ONE * clamp(u, 0.1, 1.15)
				T[n] = lift * CF(0, -3.2 * (1 - min(1.2, u)), 0) * A(0.5 * (1 - u) - 0.3 * hill(t, last + 0.25, last + 0.4, last + 0.5, last + 0.75), 0.35 * osc(t, 4.75, 1, 5, 1.6), 0)
			else
				Z[n], T[n] = V3(1, max(0.05, u), 1), lift
			end
		end
	end
	set(g, at, T :: any, Z :: any)
	if last > 0 and once(o, "cluck", last + 0.3) then
		o.host.hear(at.Position, "peep", 0.55, 0.8)
		Fx.burst(at * CF(0, g.high, g.high * 0.35), 10, { color = WHITE, color2 = Color3.fromHex("D6E4F6"), size = 2, life = 1.4, speed = 9, smoke = true, spread = 18, gravity = -2 })
	end
end
local function homes(o: Air, t: number, now: number, dt: number)
	local land = o.land :: Trek.Land
	local s, m = o.head.s, o.m
	local next = Trek.next(land.step)
	local have = land.have + land.n
	local new, stone = have >= next.cost and Trek.ORDER[land.step + 1] ~= nil, Trek.ORDER[land.step + 1] == nil and have >= next.cost
	-- На ступень не хватило: мешок падает на свободный снег, а ящики к стройке разносят звери.
	local short = beside(land)
	local place = if short then "yard" else next.id
	local stand = place == "stand"
	if short and not o.plan and #o.riders > 0 then
		local list = {}
		for i, q in o.riders do
			list[i] = who(q, i, #o.riders)
		end
		o.plan = Unload.plan(next.id, next.stage, land.n, list)
	end
	local plan = o.plan
	if t > 1.3 and o.old[1] then -- прошлые ящики ушли в стройку, пока все смотрят вверх
		noCrates(o.old)
	end
	local name = o.host.name(next.id, next.stage)
	local at = Rules.at(o.host.plot, place)
	local P = frame(o, place)
	local p, d = P.Position, near(o, place)
	local g = o.size
	-- Путь: заметил хозяина, поднялся с мешком, переплыл к месту стройки, отпустил, опустился рядом, высадил, вернулся к себе и сдулся.
	local far = (p * FLAT).Magnitude
	local peak = 37 + clamp(far / 20, 0, 2)
	local FX, FZ, FY = (o :: any).fx, (o :: any).fz, (o :: any).fy
	if not FX then
		FX = { { 0, 0 }, { 0.5, 0 }, { 1.95, p.X }, { OPEN + 0.08, p.X }, { 4.6, d.X }, { 6.8, d.X }, { TOUCH - 0.25, 0 }, { 20, 0 } }
		FZ = { { 0, 2 }, { 0.5, 2 }, { 1.95, p.Z }, { OPEN + 0.08, p.Z }, { 4.6, d.Z }, { 6.8, d.Z }, { TOUCH - 0.25, 0 }, { 20, 0 } }
		FY = { { 0, HOVER }, { 0.42, HOVER - 1.4 }, { 1.05, 32 }, { 1.7, peak }, { LETGO - 0.12, 32.6 }, { LETGO, 33.4 }, { HIT - 0.1, 36.5 }, { OPEN - 0.2, 30 }, { OPEN - 0.04, 30 }, { OPEN + 0.12, 33 }, { 3.85, 31.5 }, { 4.65, 8.6 }, { 5, 7.4 }, { 5.5, 8 }, { 6.8, 7.6 }, { 7.9, 10 }, { TOUCH, 0, snap = true }, { TOUCH + 0.16, 0.7 }, { TOUCH + 0.34, 0 }, { 20, 0 } };
		(o :: any).fx, (o :: any).fz, (o :: any).fy = FX, FZ, FY
	end
	local function flight(q: number): CFrame
		return CF(key(FX, q), key(FY, q), key(FZ, q))
	end
	local v = (flight(t + 0.05).Position - flight(t - 0.05).Position) / 0.1
	o.head.at = o.at
	o.head.place(o.at * CF():Lerp(sways(now), 1 - ease(t / 0.9)))
	s.air, s.pitch, s.puff, s.o, s.shut, s.lid, s.brow = key(AIR2, t), key(PITCH2, t), key(PUFF2, t), key(ROUND2, t), key(SHUT2, t), key(LID2, t), key(BROW2, t)
	s.horn, s.ripple = 1 - ease((t - 10) / 1.6), 0.7 * hill(t, 10.2, 10.6, 11.6, 12.4)
	s.slack, s.rise = ease((t - 10) / 2), 3.9 - 2.2 * ease(t / 1.2) - 1.7 * ease((t - 9) / 0.8)
	s.fly = flight(t) * A(clamp(v.Z * 0.004, -0.14, 0.14), 0, clamp(-v.X * 0.006, -0.18, 0.18))
	s.basket = A(osc(t, OPEN, 0.05, 8, 2) + osc(t, TOUCH, 0.06, 11, 3), 0, osc(t, LETGO, 0.05, 9, 2) + 0.03 * sin(t * 2.1) * (1 - ease((t - 8) / 1)) + osc(t, TOUCH, 0.08 * m, 10, 3))
	local me = o.head.at:PointToObjectSpace(o.at * V3(-8.5 * m, 0, -12.5))
	s.look = V3(key(LOOKX2, t), key({ { 0, clamp(-0.5 * me.X / 25, -0.4, 0.4) }, { 0.9, 0.12 * m }, { 1.4, -0.3 * m }, { 3.8, 0 }, { 4.8, clamp((d.X - p.X) * 0.02, -0.45, 0.45) }, { 7, 0 }, { 20, 0 } }, t), 0)
	s.squash = osc(t, LETGO, -0.05, 9, 2.5) + osc(t, 4.65, 0.04, 8, 2) + osc(t, TOUCH, 0.06, 10, 3)
	s.hornz = osc(t, LETGO, 0.1, 12, 2.5) + osc(t, 4.6, 0.08, 11, 2.5) + osc(t, TOUCH, 0.09, 11, 2.5)
	s.roll, s.nod = -clamp(v.X * 0.003, -0.08, 0.08) + osc(t, 4.6, 0.05, 5, 1.5), 0
	s.swing = V3(clamp(-v.Z * 0.012, -0.5, 0.5), 0, clamp(v.X * 0.012, -0.5, 0.5))
	-- Растяжки болтаются под корзиной, на земле ложатся туда, где были вбиты.
	local lay = ease((t - TOUCH + 0.75) / 0.8)
	s.pull = 0.15 + 0.85 * (1 - lay)
	table.clear(s.whip)
	local K = s.fly * s.basket
	for j = 0, 3 do
		local a = pi / 4 + j * pi / 2
		local w = ease(t / 0.8)
		local hang = K * V3(-sin(a) * 7.9, 4.6, -cos(a) * 6.1) + V3(w * (sin(t * 2.6 + j) * 1.1 - v.X * 0.05), -8.5 + w, w * (cos(t * 2.2 + j) * 0.9 - v.Z * 0.05))
		hang = V3(hang.X, max(hang.Y, 0), hang.Z)
		s.peg[j] = CF(hang:Lerp(o.head.pegs[j], lay)) * A(0, j * (1 - lay), 0)
	end
	o.head.pose(t)

	-- Мешок летит под шаром, падает на призрак, внутри что-то рвётся наружу, лопается по швам.
	if t < OPEN + 1.4 then
		local bag = sack(o, land.w)
		pendulum(o, dt, 0.016)
		local to: CFrame
		if t < LETGO then
			to = hangs(o, g);
			(o :: any).from = to
		else
			local from: CFrame = (o :: any).from or hangs(o, g)
			local u = clamp((t - LETGO) / (HIT - LETGO), 0, 1)
			local way = at.Position - from.Position
			to = if u < 1 then CF(from.Position + way * V3(ease(u), u * u, ease(u))) * from.Rotation:Lerp(at.Rotation, u) else at
		end
		local q = if t < HIT then -0.06 * ease((t - LETGO) / 0.3) else 0.34 * exp(-5.5 * (t - HIT)) * cos(17 * (t - HIT))
		local stir = hill(t, 3.1, 3.2, OPEN - 0.02, OPEN) * 0.09 * sin(t * 46)
		local z = V3(1 + 0.5 * q + stir, 1 - q - stir * 0.6, 1 + 0.5 * q - stir) * g
		local T, Z = {}, {}
		for _, n in WORDS do
			local pv = bag.pivot[n] or NIL
			T[n], Z[n] = CF(pv * z - pv), z
		end
		local gone = ease((t - OPEN - 0.5) / 0.55)
		if t >= OPEN then
			local u, u2 = spring(t, OPEN, 9, 5), spring(t, OPEN + 0.05, 8, 5)
			local spot = Rules.AT[place]
			local limp = ease((t - OPEN - 0.28) / 0.35) -- лопнувшая ткань съёживается и ложится вокруг
			for i = 0, 5 do
				local a = i * pi / 3
				local axis = V3(cos(a), 0, -sin(a)) -- касательная к краю
				local f, h = `F{i}`, `G{i}`
				-- За кромку уступа ткань не свешивается.
				local way = o.at:VectorToObjectSpace(at:VectorToWorldSpace((bag.pivot[f] * FLAT).Unit))
				local room = min(if way.Z < -0.2 then (spot[2] + 14) / -way.Z else 99, if way.X * o.m * spot[1] > 0 and abs(way.X) > 0.2 then (35 - abs(spot[1])) / abs(way.X) else 99)
				local short = clamp(room / (9 * g), 0.25, 1)
				local lay = 1 + (short - 1) * ease((t - OPEN) / 0.2)
				local pf, pg = bag.pivot[f] * g, bag.pivot[h] * g
				local turn = CFrame.fromAxisAngle(axis, -0.74 * clamp(u * (0.95 + 0.08 * sin(i * 2)), 0, 1.12))
				T[f], Z[f] = CF(pf - bag.pivot[f]) * turn, V3(1, (1 - 0.3 * limp) * lay, 1) * g
				T[h], Z[h] = CF(-bag.pivot[h]) * CF(pf) * turn * CF((pg - pf) * V3(1, (1 - 0.3 * limp) * lay, 1)) * CFrame.fromAxisAngle(axis, -1.97 * u2), V3(1, (1 - 0.62 * limp) * lay, 1) * g
			end
			if gone >= 1 then
				for _, n in WORDS do
					Z[n] = if n == "K" then Z[n] else NIL
				end
			end
		end
		-- Узел уходит вверх вместе с верёвкой: она его и развязала.
		local h = hook(o)
		local knot = to * V3(0, (TOP + 0.1) * z.Y, 0)
		if t >= OPEN then
			local from = at * V3(0, TOP * g, 0)
			knot = from:Lerp(h - V3(0, ROPE + 2, 0), ease((t - OPEN) / 0.35))
			local pv = bag.pivot.K or NIL
			T.K = CF(to:PointToObjectSpace(knot) - pv - V3(0, (TOP - pv.Y) * g, 0))
			Z.K = ONE * g * (1 - ease((t - OPEN - 1) / 0.3))
			to *= CF(0, -3.2 * gone, 0)
			T.K = CF(0, 3.2 * gone, 0) * T.K
		end
		set(bag, to, T, Z)
		if t < OPEN + 1.3 then
			cord(o, h, knot)
		end
		-- Диковинка высунулась из мешка ещё в небе, а когда он лопнул, скатилась на снег.
		if land.curio then
			local id = FIND[tonumber(string.sub(land.curio, 1, 1)) or 1]
			if o.findName ~= id then
				noFind(o)
				o.find, o.findName = toy(id, 1.7, o.host.folder), id
			end
			local f = o.find :: Toy
			local peep = max(0, spring(t, 0.55, 12, 5))
			local held = to * CF(1.5 * m * g, (7.2 + 1.9 * peep) * g, -2 * g) * A(-0.3, 0.4, -0.4 * m)
			if t < OPEN then
				whole(f, held, ONE * clamp(peep, 0.02, 1.1))
			else
				local from: CFrame = (o :: any).slip or held
				local rest = at.Position + at.LookVector * 11 * (if stand then -1 else 1) + o.at.RightVector * 7 * m
				rest = V3(rest.X, o.at.Position.Y + 0.05, rest.Z)
				local u = clamp((t - OPEN) / 0.62, 0, 1)
				local hop = toss(t, OPEN + 0.62, 0.6, 0.26)
				local pos = V3(from.Position.X + (rest.X - from.Position.X) * u, from.Position.Y - (from.Position.Y - rest.Y) * u * u + hop, from.Position.Z + (rest.Z - from.Position.Z) * u)
				whole(f, CF(pos) * from.Rotation:Lerp(o.at.Rotation * A(0, 2.4, 0), ease(u)), ONE)
				if once(o, "find", OPEN + 0.62) then
					o.host.hear(rest, "balloon.laugh", 1, 0.7)
				end
			end
			if t < OPEN then
				(o :: any).slip = held
			end
		end
	else
		noSack(o)
	end

	-- Призрак под мешком вминается в снег, стоящая постройка тоже: она вырастет заново, больше прежней.
	local own = o.host.own
	local over = if t < LETGO then 1 elseif t >= HIT then 0 else clamp((1 - ((t - LETGO) / (HIT - LETGO)) ^ 2) * 1.9, 0, 1)
	local full = min(have, next.cost)
	if t < HIT then
		if own and not short then
			ghost(o, land.step, land.have)
			if o.ghost then
				whole(o.ghost :: Toy, at, V3(1 + 0.35 * (1 - over), max(over, 0.02), 1 + 0.35 * (1 - over)))
			end
		end
		if over < 1 and not short then
			o.host.lower(next.id, -30 * (1 - over))
		end
	elseif new and not stand then
		noGhost(o)
		if o.host.step <= land.step then
			o.host.lower(next.id, -200)
		end
		if o.host.step <= land.step or o.host.busy then
			if o.builtName ~= name then
				o.built, o.builtName = toy(name, Balloon.size(name), o.host.folder), name
			end
			unfold(o, o.built :: Toy, at, t)
		elseif o.built then
			o.built.model:Destroy()
			o.built, o.builtName = nil, ""
		end
	elseif new or stone then -- памятник целиком: постамент, фигура и камни выныривают из снега
		noGhost(o)
		if t < OPEN + 2.5 or not o.done.up then
			o.done.up = t >= OPEN + 2.5
			o.host.lower("stand", if t < OPEN + 0.04 then -30 elseif o.done.up then 0 else -22 * abs(1 - spring(t, OPEN + 0.04, 11, 9)))
		end
	elseif short and next.stage > 1 then -- прежняя постройка вздрогнула от удара
		if not o.done.up then
			o.done.up = t >= HIT + 1.2
			o.host.lower(next.id, if o.done.up then 0 else -0.9 * abs(osc(t, HIT + 0.06, 1, 13, 4)))
		end
	end
	if short then
		if plan then
			crates(o, plan, t)
		end
		if own then
			-- Счёт: лишние уже у стройки, остальные прибавляются по одному, когда зверь поставил свой.
			local site = Rules.at(o.host.plot, next.id)
			local count, last = land.have, -9
			if plan then
				count += min(#plan.heap, max(0, math.floor((t - OPEN) / 0.07)))
				for _, job in plan.order do
					if t >= job.set then
						count, last = count + 1, max(last, job.set)
					end
				end
			end
			local beat = hill(t, last - 0.01, last + 0.07, last + 0.22, last + 0.65)
			-- Силуэт на каждом ящике густеет. Поверх прежней ступени он виден, только пока носят.
			local thick = 0.7 - 0.45 * count / next.cost
			if next.stage == 1 then
				ghost(o, land.step, count, thick - (thick - 0.12) * beat)
			elseif plan and t > plan.first - 0.9 and t < plan.last + 0.9 then
				ghost(o, land.step, count, 1 - 0.24 * hill(t, plan.first - 0.9, plan.first - 0.5, plan.last + 0.4, plan.last + 0.9) - 0.5 * beat)
			else
				noGhost(o)
			end
			if o.ghost then
				local k = 1.012 + 0.03 * beat
				whole(o.ghost :: Toy, site, V3(k, k + 0.03 * osc(t, last, 1, 16, 5), k))
			end
			-- Полоса сначала над ящиками, потом у стройки.
			local move = t > 4.4
			local pop = if move then min(1.1, spring(t, 4.4, 12, 6)) else 1 + osc(t, HIT, 0.18, 16, 5) - ease((t - 4.2) / 0.2)
			local high = if t < OPEN then 13 * g + 2 elseif plan and #plan.heap > 4 then 8.6 else 6.2
			bar(o, next.id, if move then site.Position + V3(0, LOW, 0) else at.Position + V3(0, high, 0), count, next.cost, pop > 0.05, pop + (if last > 0 then osc(t, last, 0.22, 16, 6) else 0))
			clock(o, nil, 0)
		end
	elseif own then
		local pour = ease((t - HIT - 0.02) / 0.42)
		local count = land.have + (full - land.have) * pour
		local pop = 1 + osc(t, HIT, 0.18, 16, 5)
		local high = if t > HIT and t < OPEN then 13 * g + 2 else LOW
		bar(o, next.id, at.Position + V3(0, high, 0), count, next.cost, t < OPEN + (if new or stone then 0.1 else 9), pop)
		clock(o, nil, 0)
	end
	if plan then
		for i, job in plan.order do
			if once(o, "set" .. i, job.set) then
				local p = yard(o) * mirrored(o, job.to)
				local q = o.at:PointToObjectSpace(p)
				puff(o, q.X, 0.3, q.Z, 9, 1, 8, 75)
				o.host.hear(p, "tok", 0.9 + 0.08 * i, 1)
				o.host.hear(p, "snow_hit", 1.2, 0.35)
			end
		end
	end

	-- Звери: в корзине, потом прыгают на новую постройку.
	for i, r in o.riders do
		if not r.gone then
			if not r.perch then
				leaving(o, r, i, if short or stand then place elseif ROOST[name] then name else "stand", P, flight)
				if not new and not short and ROOST[name] and r.perch and (r.perch :: Vector3).Y > 1 then -- на призрак не залезть
					local q = ({ { -9, 0, -6 }, { 8, 0, -7 }, { -3, 0, -11 }, { 5, 0, -10 } })[i]
					local list = ROOST[name]
					ROOST[name] = { q, q, q, q } :: any
					leaving(o, r, i, name, P, flight)
					ROOST[name] = list
				end
			end
			if t >= r.home then
				r.gone = true
				r.rig:destroy()
			else
				(r.rig.anim :: any).gaze = if t > 3.4 and t < r.off then { at = at * V3(0, 6, 0), k = 0.8 } else nil
				act(o, r, t, dt)
				if t < r.off then
					r.rig:place(seat(o, r) * CF(0, toss(t, 0.95, 0.5, 0.35), 0))
				end
			end
			if once(o, "hop" .. i, r.land) then
				local q = r.perch or NIL
				local hard = i == #o.riders
				puff(o, q.X, q.Y + 0.3, q.Z, if hard then 14 else 6, if hard then 1.3 else 0.8, if hard then 12 else 7)
				o.host.hear(o.at * q, "land", if hard then 0.8 else 1.5, if hard then 0.8 else 0.35)
				if hard then
					shake(o, 0.4)
				end
			end
		end
	end
	local calm = ease((t - LETGO + 0.4) / 0.9)
	shade(o, flight(t).X, flight(t).Z, 10 + 3 * ease(t / 1.4), 0.3 + 0.38 * ease(t / 1) * (1 - calm) - 0.3 * ease((t - 8.6) / 0.8))
	-- Удары.
	if once(o, "hey", 0.34) then
		o.host.hear(o.head.mouth(), "balloon.hum", 1.5, 0.6, 200)
	end
	if once(o, "hit", HIT) then
		shake(o, 1)
		ring(o, p.X, p.Z, 7 * g + 1, 14, 6, 1.7, 17, 45)
		o.host.hear(at.Position, "land", 0.6, 1, 160)
		o.host.hear(at.Position, "snow_hit", 0.7, 1)
	end
	if once(o, "open", OPEN) then
		shake(o, 0.45)
		ring(o, p.X, p.Z, 7, 10, 4, 1.2, 12, 60)
		o.host.hear(at.Position, "snap", 0.7, 1)
		o.host.hear(at.Position, "boing", 0.75, 0.9)
		if new or stone then
			o.host.hear(at.Position, "win", 1, 0.5)
		end
	end
	if once(o, "touch", TOUCH) then
		ring(o, 0, 0, 7, 8, 5, 1.3, 9, 70)
		o.host.hear(o.at.Position, "land", 0.9, 0.7)
	end
	if once(o, "sigh", 9.8) then
		o.host.hear(o.head.mouth(), "balloon.breath", 0.65, 0.8)
	end
end

---------------------------------------------------------------------------
-- Каждый кадр. far: насколько далеко, 0 если не в кадре
---------------------------------------------------------------------------
function Balloon.new(host: Host): Air
	local at = Rules.at(host.plot, "balloon")
	at = CF(0, -0.07, 0) * at
	return {
		host = host, at = at, m = -Plots.side(host.plot), head = BalloonRig.new(at), fly = "", down = "", sky = nil, land = nil, mode = "", t = 0, riders = {}, crew = "", done = {},
		sack = nil, look = "", size = 1.35, now = 0, rope = nil, swing = V3(), speed = V3(), last = nil, knot = -1, shade = nil, flakes = {}, frozen = false, blink = 0,
		ghost = nil, ghostName = "", ghostBorn = 0, bar = nil, clock = nil, built = nil, builtName = "", find = nil, findName = "", crates = {}, old = {}, plan = nil, firm = {},
	}
end
-- Пока шар на снегу, корзина и ткань твёрдые: в корзину не залезть, по ткани ходят сверху. Кто стоял на их месте, того выставляет наружу.
local FIRM = { { 0, 0, 8.4, 13 }, { 0, 22.5, 14, 1.5 }, { 0, 22.5, 11, 2.9 } } -- x, z, радиус, высота
local function firm(o: Air, on: boolean)
	if on == (o.firm[1] ~= nil) then
		return
	end
	for _, p in o.firm do
		p:Destroy()
	end
	table.clear(o.firm)
	if not on then
		return
	end
	local char = Env.player.Character
	local root = char and char:FindFirstChild("HumanoidRootPart") :: BasePart?
	local me = root and o.at:PointToObjectSpace(root.Position)
	for i, f in FIRM do
		local p = Make.part(V3(f[4], 2 * f[3], 2 * f[3]), o.at * CF(f[1], f[4] / 2, f[2]) * A(0, 0, pi / 2), WHITE, o.host.folder, nil, Enum.PartType.Cylinder)
		p.Transparency, p.CastShadow, p.CanCollide, p.Name = 1, false, true, "Firm"
		o.firm[i] = p
		if char and root and me and me.Y > -2 and me.Y < f[4] + 2 and (V3(me.X - f[1], 0, me.Z - f[2])).Magnitude < f[3] + 1.5 then
			local to = if i == 1 then V3(0, 4, -f[3] - 3) else V3(me.X, f[4] + 3.5, me.Z)
			char:PivotTo(CF(o.at * to) * root.CFrame.Rotation)
			me = to
		end
	end
end
local function enter(o: Air, mode: string)
	local was = o.mode
	o.mode, o.frozen = mode, false
	table.clear(o.done)
	if mode == "home" then -- ящики прошлого раза ещё лежат
		noCrates(o.old)
		o.old, o.crates, o.plan = o.crates, {}, nil
	end
	o.last, o.speed = nil, V3()
	for _, r in o.riders do
		r.go, r.perch = nil, nil
	end
	if mode == "send" then
		o.swing = V3()
		noFind(o)
	elseif mode == "sky" then
		o.frozen = was == "send"
		if was ~= "send" then
			noFind(o)
		end
	elseif mode == "home" then
		if was ~= "sky" then
			o.size = sackSize((o.land :: Trek.Land).n / Trek.FULL)
		end;
		(o :: any).slip, (o :: any).from = nil, nil;
		(o :: any).fx = nil
	elseif mode == "rest" then
		drop(o)
		noSack(o)
		o.head.place(o.at)
		local clean = BalloonRig.rest()
		for k, v in clean :: any do
			(o.head.s :: any)[k] = v
		end
		o.head.pose(0)
		if o.shade then
			shade(o, 0, 0, 10, 0)
		end
	end
end
function Balloon.step(o: Air, dt: number, now: number, far: number)
	local player = o.host.player
	o.now = now
	local fly, down = (player:GetAttribute("Fly") :: string?) or "", (player:GetAttribute("Down") :: string?) or ""
	if fly ~= o.fly then
		o.fly, o.sky = fly, Trek.readFly(fly)
	end
	if down ~= o.down then
		o.down, o.land = down, Trek.readDown(down)
	end
	if o.crates[1] and o.mode ~= "home" and (Env.camera().CFrame.Position - o.at.Position).Magnitude > 190 then
		noCrates(o.crates) -- лежат, пока игрок рядом
	end
	local sky, land = o.sky, o.land
	local mode: string, t: number = "rest", 0
	if sky then
		t = max(0, now - sky.from)
		mode = if t < SAIL then "send" else "sky"
	elseif land and now - land.at < Trek.LAND then
		mode = "home"
		t = max(0, now - land.at)
	end
	o.t = t
	firm(o, mode == "rest")
	if mode ~= o.mode then
		enter(o, mode)
	elseif far == 0 and mode ~= "home" and not (mode == "send" and o.host.own) then
		return -- за спиной: догонит, когда на него посмотрят
	end
	if mode == "send" or mode == "sky" then
		local who = (sky :: Trek.Sky).who
		if o.host.own or far > 0 and far < 170 then
			board(o, who)
		elseif far > 230 then
			drop(o)
		end
		if mode == "send" then
			o.head.at = o.at
			sends(o, t, dt)
			if o.host.own then
				plan(o, o.host.step, select(2, Trek.read(player:GetAttribute("Camp") :: string?)))
			end;
			(o :: any).perched = {}
			for _, r in o.riders do
				(o :: any).perched[r] = o.at:ToObjectSpace(r.rig.root or seat(o, r))
			end
		else
			if not (o :: any).perched then
				(o :: any).perched = {}
			end
			for _, r in o.riders do
				if not (o :: any).perched[r] then
					o.frozen = false
				end
			end
			if not o.frozen and #o.riders > 0 then -- пришёл посреди полёта: рассадить тех, кто в корзине
				o.head.place(o.at)
				for _ = 1, 3 do
					sends(o, SAIL, 1 / 30)
				end
				o.frozen = true
				for _, r in o.riders do
					(o :: any).perched[r] = o.at:ToObjectSpace(r.rig.root or seat(o, r))
				end
			end
			sails(o, t, now, dt)
			if o.host.own then
				plan(o, o.host.step, select(2, Trek.read(player:GetAttribute("Camp") :: string?)))
			end
		end
	elseif mode == "home" then
		if t < 6.5 then
			board(o, (land :: Trek.Land).who)
		end
		homes(o, t, now, dt)
		if t > SHOWN + 0.6 and o.host.own and o.host.step > (land :: Trek.Land).step then
			plan(o, o.host.step, select(2, Trek.read(player:GetAttribute("Camp") :: string?)))
		end
	elseif o.host.own then
		if o.built then
			o.built.model:Destroy()
			o.built, o.builtName = nil, ""
		end
		clock(o, (o.at * CF(0, 7.6, 0)).Position, 0)
		plan(o, o.host.step, select(2, Trek.read(player:GetAttribute("Camp") :: string?)))
	elseif o.built then
		o.built.model:Destroy()
		o.built, o.builtName = nil, ""
	end
end
function Balloon.destroy(o: Air)
	firm(o, false)
	drop(o)
	o.head.destroy()
end
-- Что сейчас с шаром хозяина: "rest" лежит, "sky" висит, иначе занят.
function Balloon.state(o: Air, now: number): string
	if o.mode == "sky" or o.mode == "send" and o.t >= Trek.SEND then
		return "sky"
	end
	return o.mode
end

-- Набрался ли в мешке первый ящик: раньше звать незачем.
function Balloon.loaded(o: Air): boolean
	local sky = o.sky
	return sky ~= nil and Trek.load(sky.from, sky.quick, o.now) >= 1
end
-- Куда смотреть хозяину, пока носят ящики: на того, чья сейчас очередь.
function Balloon.busy(o: Air, t: number): Vector3?
	local plan = o.plan
	for _, job in if plan then plan.order else {} do
		if t < job.set + 0.35 then
			local p = job.from:Lerp(job.to, ease((t - job.go) / (job.set - job.go)))
			return yard(o) * V3(p.X * o.m, 2, p.Z)
		end
	end
	return nil
end

---------------------------------------------------------------------------
-- Камера хозяина. Числа в осях шара
---------------------------------------------------------------------------
local function lens(o: Air, keys: { any }, t: number): (CFrame, number)
	local E, T, F = {}, {}, {}
	for i, k in keys do
		E[i] = { k[1], k[2].X * o.m, k[2].Y, k[2].Z }
		T[i] = { k[1], k[3].X * o.m, k[3].Y, k[3].Z }
		F[i] = { k[1], k[4] }
	end
	return CFrame.lookAt(o.at * key3(E, t), o.at * key3(T, t)), key(F, t)
end
local AWAY = {
	{ 0, V3(-5, 25, -12), V3(0, 0, 14.5), 56 }, { 1.2, V3(-5, 26.5, -15), V3(0, 5, 15), 57 }, { 1.5, V3(-5, 26.5, -16), V3(0, 5.5, 15), 57 }, { 2.35, V3(-6, 26, -28), V3(0, 14.5, 7), 58 }, { SNAP, V3(-7, 23, -34), V3(0, 17, 5), 58 }, { SNAP + 0.3, V3(-8, 16, -40), V3(0, 21.5, 1), 58 },
	{ 3.6, V3(-8.8, 13, -43), V3(-1, 18.6, 1), 60 }, { 4.2, V3(-9, 11.8, -43.5), V3(-1.8, 17.4, 1), 62 }, { HEAVY, V3(-9, 11, -42.5), V3(-1.8, 17, 1), 62 }, { 5.6, V3(-9.4, 10.4, -42), V3(-1.6, 17.2, 1), 62 }, { 6.25, V3(-10.4, 8.8, -40), V3(-2.4, 17.4, 1), 65 }, { 7, V3(-11.4, 7.6, -38.6), V3(-4, 20.5, 1), 72 }, { 7.9, V3(-11.8, 7, -38.4), V3(-4.6, 25.5, 1), 76 }, { 9, V3(-12, 7, -38.6), V3(-4.6, 28, 1), 77 },
}
function Balloon.view(o: Air, kind: string, t: number): (CFrame?, number)
	if kind == "send" then
		if t > Rules.SEND - 0.1 then
			return nil, 70
		end
		return lens(o, AWAY, t)
	end
	local land = o.land
	if not land or t > Rules.HOME - 0.1 then
		return nil, 70
	end
	local short, next = beside(land), Trek.next(land.step)
	local id = if short then "yard" else next.id
	local p: Vector3, d: Vector3 = frame(o, id).Position, near(o, id)
	p = V3(p.X * o.m, 0, p.Z)
	d = V3(d.X * o.m, 0, d.Z)
	local e = V3(EYE[id][1], 0, EYE[id][2])
	local last = if EYE[id][3] then V3(EYE[id][3], 0, EYE[id][4]) else e
	local far = e.Unit * 64
	local both: Vector3 = p:Lerp(d, 0.46)
	local dist = 38 + 0.55 * (p - d).Magnitude
	local east = next.id == "stand"
	local b = Rules.AT.balloon
	local function bluff(x: number, y: number, z: number): Vector3
		return V3(x - b[1], y, z - b[2])
	end
	local mid = Unload.middle(next.id, next.stage)
	local west = bluff(clamp(mid.X * 0.5, -10, 0) + 1.5, 2.5, 3 + 0.25 * max(0, mid.Z - 9))
	if short then
		-- Поверх кромки во двор: сверху видно, кто какой ящик несёт. Последняя точка уже за спиной игрока, у памятника выше: там звери идут перед ним. Поэтому вернуть камеру недалеко и на пути ничего нет.
		local eye, aim = if east then bluff(4.5, 17, -14) else bluff(17, 13, -21), if east then bluff(17, 2, -1.5) else west
		return lens(o, {
			{ 0, V3(-13, 8, -60), V3(-1, 32, 0), 62 }, { 0.5, V3(-13, 8, -60), V3(-1, 32.5, 0), 62 }, { 1.7, p + far + V3(0, 6.5, 0), p + V3(0, 33, 0), 64 }, { LETGO, p + far * 0.98 + V3(0, 6, 0), p + V3(0, 28, 0), 63 },
			{ HIT + 0.05, p + e + V3(0, 6.6, 0), p + V3(0, 10.5, 0), 62 }, { OPEN, p + e * 0.92 + V3(0, 7.6, 0), p + V3(0, 9, 0), 60 }, { 4.15, p + e * 0.92 + V3(0, 8, 0), p + V3(0, 10, 0), 60 },
			{ 4.85, both + last.Unit * (dist - 6) + V3(0, 12.5, 0), both + V3(0, 14, 0), 68 }, { 5.3, both + last.Unit * (dist - 9) + V3(0, 15, 0), both + V3(0, 11, 0), 68 }, { 6.35, eye, aim, 66 }, { 8, eye, aim, 66 },
		}, t)
	end
	local wide = both + last.Unit * (dist + 3) + V3(0, 8.4, 0)
	local tail: { any } = { { 5.6, wide, both + V3(0, 17.6, 0), 69 }, { 8, both + last.Unit * (dist + 3.6) + V3(0, 8.2, 0), both + V3(0, 17.8, 0), 69 } }
	if east or next.id == "wheel" or next.id == "kettle" or next.id == "scope" then
		-- Отсюда прямая дорога назад к игроку шла бы сквозь зверей двора и столб лестницы: камера сама перелетает над ними и садится под корзину.
		local eye, aim = if east then bluff(12, 5.8, -20) else bluff(15, 5.8, -20), if east then bluff(19, 6, -1) else bluff(5, 6.2, 4)
		tail = { tail[1], { 6.2, wide:Lerp(eye, 0.45) * FLAT + V3(0, 14, 0), (both + V3(0, 17.6, 0)):Lerp(aim, 0.5), 68 }, { 6.8, eye, aim, 66 }, { 8, eye, aim, 66 } }
	end
	local keys: { any } = {
		{ 0, V3(-13, 8, -60), V3(-1, 32, 0), 62 }, { 0.5, V3(-13, 8, -60), V3(-1, 32.5, 0), 62 }, { 1.7, p + far + V3(0, 6.5, 0), p + V3(0, 33, 0), 64 }, { LETGO, p + far * 0.98 + V3(0, 6, 0), p + V3(0, 28, 0), 63 },
		{ HIT + 0.05, p + e + V3(0, 6.6, 0), p + V3(0, 10.5, 0), 62 }, { OPEN, p + e * 0.92 + V3(0, 7.6, 0), p + V3(0, 9, 0), 60 }, { 4.15, p + e * 0.92 + V3(0, 8, 0), p + V3(0, 10, 0), 60 },
		{ 4.85, both + last.Unit * dist + V3(0, 8.2, 0), both + V3(0, 16.5, 0), 68 },
	}
	for _, k in tail do
		table.insert(keys, k)
	end
	return lens(o, keys, t)
end
return Balloon
