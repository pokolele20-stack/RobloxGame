--!strict
-- Въезд в новый мир. Первый раз: камера отрывается от саней, показывает чудо мира и хранителя, который замечает игрока, и одним движением возвращается за сани.
-- Потом: короткий взгляд на хранителя, сани и управление не трогает. Общее здесь, сцена каждого мира в arrives/. План и числа в docs/arrive.md.
-- Правил не меняет: замедление пишется в ленту как любое другое, дорога в это время пустая (Track.quiet, Sim.room).
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ContentProvider = game:GetService("ContentProvider")
local Shared = ReplicatedStorage:WaitForChild("Shared")
local Sim = require(Shared:WaitForChild("Sim"))
local Zones = require(Shared:WaitForChild("Zones"))
local Palettes = require(Shared:WaitForChild("Palettes")) :: { [string]: string }
local Rig = require(script.Parent.Rig)
local Animator = require(script.Parent.Animator)
local Guard = require(script.Parent.Guard)
local Trace = require(script.Parent.Trace)
local TrackView = require(script.Parent.TrackView)
local Alive = require(script.Parent.Alive)
local Path = require(script.Parent.Path)
local Fx = require(script.Parent.Fx)
local Make = require(script.Parent.Make)

local V3 = Vector3.new
local clamp, exp, pi = math.clamp, math.exp, math.pi

-- Ключ камеры: когда, где стоит (d, x, y), куда смотрит (d, x, y), угол обзора. d от места начала сцены, x к стороне чуда.
export type Key = { number }
export type Scene = any
-- Что описывает сцена мира.
export type Sheet = {
	big: string, spot: { number }, -- чудо мира и где оно: d, x, y, поворот
	props: { any }?, -- что ещё стоит у дороги ради сцены: модель, d, x, y, поворот, рост
	perch: { number }, -- где сидит хранитель: d, x
	keys: { Key },
	time: number, -- когда камера снова за санями
	wake: number, -- когда он просыпается и смотрит на сани
	back: number, -- когда начинает возвращаться
	leap: number, -- когда хранитель прыгает на дорогу
	fly: number,
	least: number?, -- до какой доли скорости можно замедлить сани, обычно 0.14
	ahead: boolean?, -- целит туда, где сани будут, а не где они сейчас: иначе при почти стоящих санях он снижается к самым воротам
	brake: number?, -- за сколько секунд сани замедляются, обычно 0.4
	roll: ((t: number) -> number)?, -- крен камеры
	turn: ((c: any, u: number) -> CFrame)?, -- доворот зверя в прыжке
	arc: number?, -- на сколько прыжок выше прямой
	travel: number, -- сколько проезжают сани за сцену: место одно и то же при любой скорости
	pose: (c: any, t: number, dt: number) -> (), -- хранитель до прыжка
	air: ((c: any, u: number, at: CFrame) -> ())?, -- поверх прыжка: u от 0 до 1
	clear: ((c: any) -> ())?, -- сцена кончилась или прервана: убрать своё
	free: ((c: any) -> ())?, -- прыгнул: вернуть то, что меняла поза
	land: ((c: any) -> ())?,
	touch: ((c: any, t: number, was: number, s: Sim.State, sled: CFrame) -> ())?, -- каждый кадр сцены: разовые события и свет
}

local Arrive = {
	on = false :: boolean, -- сцена идёт, хранителя ведёт она
	full = false :: boolean, -- пролёт целиком, а не короткий взгляд
	t = 0, rig = nil :: Rig.Rig?,
	OFF = false :: boolean, -- прежний выход, для сравнения
}
local SCENES: { [number]: Scene } = {}
for index, z in Zones.list do
	local file = script.Parent.arrives:FindFirstChild(z.id)
	if file then
		SCENES[index] = (require :: any)(file)
	end
end

Arrive.FROM = 36 -- на сколько сани отъехали от ворот: камера уже прошла под аркой
local AHEAD = 640 -- за сколько до ворот всё расставлено: издалека, в дымке
local SLEW, LEAPT = 10.2, 15 -- быстрее стольких радиан в секунду сустав хранителя не ходит: у дороги и в прыжке с посадкой
local LAG = 54 -- на сколько позади саней хранитель приземляется
local c: any = nil -- нынешняя сцена
local weight, twist = 0, nil :: number?

-- Земля нового мира позади ворот, далеко от дороги: камера смотрит вбок, и земля прежнего мира не должна торчать за сценой. Плита одна, собрана при запуске игры.
local rug = Make.part(V3(1100, 4, 520), CFrame.new(0, -500, 0), Color3.new(1, 1, 1), nil :: any)
rug.CastShadow = false
local function cover()
	local z = Zones.list[c.index]
	rug.Color = z.side:Lerp(z.ground, 0.06)
	rug.CFrame = Path.frame(c.origin - Arrive.FROM - 260, c.side * TrackView.FAR, TrackView.farAt(c.index) - 0.02, true)
	rug.Parent = Rig.root
end

local function smooth(u: number): number
	u = clamp(u, 0, 1)
	return u * u * u * (u * (6 * u - 15) + 10)
end
Arrive.smooth = smooth

-- Предел скорости суставов. nil снимает его.
local function slew(rig: any, most: number?)
	if not most or not rig.anim.slew then
		for _, node in rig.nodes do
			node.slew = nil -- отсчёт от нынешней позы, а не от давней
		end
	end
	rig.anim.slew = most
end
-- Хранитель на дороге, камера уже за санями: теперь можно и тряхнуть. Не рывком, а за десятую секунды.
local function settle(dt: number)
	local a = c.after + dt
	c.after = a
	if Arrive.full or c.thud then
		c.thud = c.thud or 3
		if a > 0.07 and a < 0.24 then
			Fx.shake(c.thud * clamp((a - 0.07) / 0.15, 0, 1))
		end
	end
	if a > 0.7 and c.rig then
		slew(c.rig, nil)
		c.rig = nil
	end
end

-- Хранитель до пробуждения в чужом окрасе: пень, кристалл, статуя (tools/sculpt/palette.py, GUISE). on = false возвращает свой.
local worn: { [any]: { skin: MeshPart, own: string, look: any } } = {}
function Arrive.guise(rig: any, on: boolean)
	local was = worn[rig]
	if on and not was then
		local id = Palettes[rig.id .. ":guise"]
		local skin = rig.model:FindFirstChild("Skin", true)
		if id and skin then
			worn[rig] = { skin = skin, own = skin.TextureID, look = rig.model:GetAttribute("Look") }
			skin.TextureID = id
			rig.model:SetAttribute("Look", rig.id .. ":guise")
		end
	elseif was and not on then
		was.skin.TextureID = was.own
		rig.model:SetAttribute("Look", was.look)
		worn[rig] = nil
	end
end

function Arrive.has(index: number): boolean
	return SCENES[index] ~= nil and not Arrive.OFF
end

function Arrive.stop()
	rug.Parent = nil
	if c and c.rig and c.rig.anim then
		slew(c.rig, nil)
	end
	for rig in worn do
		Arrive.guise(rig, false)
	end
	if c and c.scene.clear then
		(c.scene.clear :: any)(c)
	end
	for _, prop in if c then c.props else {} do
		Alive.forget(prop.model)
		Alive.back(prop)
	end
	if c and c.big then
		Alive.forget(c.big.model)
		Alive.back(c.big)
	end
	c, Arrive.on, Arrive.full, Arrive.rig, Arrive.t, weight, twist = nil, false, false, nil, 0, 0, nil
end

-- Расставляет чудо и спящего хранителя, пока ворота далеко. best: рекорд хозяина саней.
local function set(s: Sim.State, index: number, best: number)
	local scene = SCENES[index]
	local start = Zones.list[index].start
	local at = start + Arrive.FROM
	c = { scene = scene, index = index, origin = at, side = 1, first = best < start, t = 0, tau = 0, seed = s.seed % 7 }
	local spot, perch = scene.spot, scene.perch
	-- Между камерой и сценой пусто. Мелочь у самой дороги остаётся.
	TrackView.clearing(at + 40, at + perch[1] + 34, c.side * 66, 40)
	TrackView.clearing(at + spot[1] - 50, at + spot[1] + 50, c.side * spot[2], 60)
	c.big = TrackView.stand(scene.big, nil, Path.frame(at + spot[1], c.side * spot[2], spot[3], true) * CFrame.Angles(0, c.side * spot[4], 0))
	Alive.add(c.big.model, at + spot[1], c.side * spot[2])
	c.d, c.x = at + perch[1], c.side * perch[2]
	c.guise = Arrive.guise
	c.props = {}
	local guise = Palettes[Zones.list[index].guard .. ":guise"]
	if guise then
		task.spawn(pcall, function()
			ContentProvider:PreloadAsync({ guise :: any })
		end)
	end
end
-- Предметы сцены встают по count за кадр: разом их до тридцати, а сани уже едут.
local function furnish(count: number)
	local at, list = c.origin, c.scene.props or {}
	for i = #c.props + 1, math.min(#list, #c.props + count) do
		local p = list[i]
		TrackView.clearing(at + p[2] - 24, at + p[2] + 24, c.side * p[3], 28)
		local prop = TrackView.stand(p[1], p[6], Path.frame(at + p[2], c.side * p[3], p[4], true) * CFrame.Angles(0, c.side * p[5], 0))
		Alive.add(prop.model, at + p[2], c.side * p[3])
		table.insert(c.props, prop)
	end
end

-- Каждый кадр, пока сани едут. next: мир за ближайшими воротами. Хранитель ждёт у дороги на глазах, сам он уже собран (Guard.next).
-- Отдаёт номер мира, если ворота берёт на себя эта сцена.
function Arrive.prepare(s: Sim.State, dt: number, best: number): number?
	if c then
		if s.d > c.origin + 900 or c.index > s.zone + 1 then
			Arrive.stop()
		elseif c.done then
			settle(dt)
		elseif #c.props < #(c.scene.props or {}) then
			furnish(2)
		elseif not Arrive.on then
			local rig = Guard.next(c.index)
			if rig then
				if rig.model.Parent == nil then
					rig.model.Parent = Rig.root
				end
				if s.d > c.origin - 420 then
					c.rig = rig
					c.scene.pose(c, 0, dt)
				elseif c.rig ~= rig then
					c.rig = rig
					c.scene.pose(c, 0, 1 / 30)
				end
			end
		end
		return if c and not c.done and c.rig then c.index else nil
	end
	local index = s.zone + 1
	local z = Zones.list[index]
	if z and Arrive.has(index) and not s.race and not s.intro and not (s.stop and z.start > s.stop) and s.d > z.start - AHEAD and s.d < z.start - 60 then
		set(s, index, best)
	end
	return nil
end

-- Сани проехали ворота. free: ничего важнее сейчас не идёт. Отдаёт true, когда сцена взяла хранителя себе.
function Arrive.begin(s: Sim.State, index: number, big: number, free: boolean): boolean
	if not c or c.index ~= index then
		return false
	end
	furnish(99)
	local rig = c.rig
	Guard.spawn(index, big, LAG)
	Guard.side = c.side
	Guard.join(LAG, s.x + c.side * Guard.ASIDE, c.side)
	c.rig = Guard.rig
	if c.rig ~= rig then
		c.scene.pose(c, 0, 1 / 30)
	end
	slew(c.rig, SLEW)
	Arrive.on, Arrive.full, Arrive.rig, Arrive.t = true, free and c.first, c.rig, 0
	c.free, c.camera, c.rate, c.gone, c.from = free, Arrive.full, 1, 0, s.d
	weight, twist = 0, nil
	return true
end

function Arrive.canSkip(): boolean
	return Arrive.on and Arrive.full and not c.skip and Arrive.t > 0.5 and Arrive.t < c.scene.back
end
function Arrive.skip()
	c.skip = Arrive.t
	c.tau = math.max(c.tau, c.scene.leap)
end

-- Во сколько раз замедлить сани. Сцена любой длины проходит одно и то же место дороги: быстрые сани замедляются сильнее.
-- guest: сани везёт лента каюра, замедленная им же. Пропуск друга меняет только его камеру, лента быстрее не придёт.
function Arrive.rate(s: Sim.State, real: number, guest: boolean?): number
	if not Arrive.on or not Arrive.full then
		return 1
	end
	local t, scene = Arrive.t, c.scene
	local v = math.max(s.v, 30)
	local IN, OUT = scene.brake or 0.4, 0.6
	local want = 1
	if (guest or not c.skip) and t < scene.time then
		local left = scene.travel - (s.d - c.from)
		if t < scene.time - OUT then
			c.low = clamp((left - v * OUT * 0.5) / (v * (scene.time - OUT - t + OUT * 0.5)), scene.least or 0.14, 0.75)
			want = 1 + (c.low - 1) * smooth(t / IN)
		else
			want = c.low + (1 - c.low) * smooth((t - scene.time + OUT) / OUT)
		end
	end
	c.rate += clamp(want - c.rate, -real * 4, real * 3)
	return c.rate
end

-- Хранитель до приземления. real: настоящее время, Guard.chase в эти кадры не зовётся.
function Arrive.update(real: number, s: Sim.State, party: any)
	local scene = c.scene
	Arrive.t += real
	local was = c.tau
	if Arrive.full or was >= scene.leap then
		c.tau += real
	else -- короткий взгляд: всё, что он делает, привязано к саням, прыгает он им вслед
		c.tau = math.max(was, scene.leap + (s.d - c.d - 6) / math.max(s.v, 30))
	end
	local t = c.tau
	local rig = c.rig
	rig.anim.gaze = { at = party.frame * V3(0, 4, 0), k = if t > scene.wake then 0.95 * clamp((t - scene.wake) / 0.15, 0, 1) else 0 }
	if scene.touch then
		(scene.touch :: any)(c, t, was, s, party.frame)
	end
	local ex = s.x + c.side * Guard.ASIDE
	Guard.x, Guard.lead, Guard.d = ex, LAG, s.d - LAG - 4
	if t < scene.leap then
		scene.pose(c, t, real)
		return
	end
	local u = (t - scene.leap) / scene.fly
	if u < 1 then
		-- Прыжок в осях дороги: сначала со своего места, к концу уже со скоростью саней.
		if not c.jump then
			rig.anim.slew = LEAPT
			c.jump = { d = c.d, x = c.x, yaw = c.yaw or 0, up = c.up or -2.6 }
			rig.anim.clasp, rig.anim.extra, rig.anim.crouch, rig.anim.tweak = nil, nil, 0, nil
			if scene.free then
				(scene.free :: any)(c)
			end
		end
		local j = c.jump
		local e = u * u * (3 - 2 * u)
		local ahead = if scene.ahead then (1 - u) * math.max(0, scene.travel - (s.d - c.from)) else 0
		local d, x = j.d + (s.d + ahead - LAG - 4 - j.d) * e, j.x + (ex - j.x) * (0.35 * u + 0.65 * e)
		local up = j.up * (1 - u) - 0.2 * u + 4 * (scene.arc or 26) * u * (1 - u)
		rig.anim.vault, rig.anim.floor, rig.anim.tau, rig.anim.up, rig.anim.fall = false, 0, u, math.max(0, up), nil
		rig.anim.road, rig.anim.sunk = x, 0.2 - (j.up + 0.2) * (1 - u) -- отталкивается ещё от обочины, она ниже дороги
		local at = Path.frame(d, x, up) * CFrame.Angles(0, j.yaw * (1 - smooth(u / 0.85)), 0)
		if scene.turn then
			at *= (scene.turn :: any)(c, u)
		end
		if scene.air then
			(scene.air :: any)(c, u, at)
		end
		Animator.step(rig, real, at, "air", 0)
		return
	end
	rig.anim.tau = nil
	Guard.join(LAG, ex, c.side, s.v)
	Guard.roar(0.9)
	Trace.stamp(Guard.rig)
	if scene.land then
		(scene.land :: any)(c)
	end
	Arrive.on, c.done, c.after = false, true, 0
end

-- Сплайн по ключам: скорость в ключе по соседям, поэтому камера в них не останавливается и не дёргается.
local function along(keys: { Key }, t: number, i0: number): (number, number, number, number)
	local n = 1
	while n < #keys - 1 and t > keys[n + 1][1] do
		n += 1
	end
	local a, b = keys[n], keys[n + 1]
	local h = b[1] - a[1]
	local u = clamp((t - a[1]) / h, 0, 1)
	local out = {}
	for k = i0, math.min(8, i0 + 3) do
		local function slope(i: number): number
			local p, q = keys[math.max(1, i - 1)], keys[math.min(#keys, i + 1)]
			return if q[1] > p[1] then (q[k] - p[k]) / (q[1] - p[1]) else 0
		end
		local m0, m1 = slope(n) * h, slope(n + 1) * h
		local u2, u3 = u * u, u * u * u
		table.insert(out, (2 * u3 - 3 * u2 + 1) * a[k] + (u3 - 2 * u2 + u) * m0 + (3 * u2 - 2 * u3) * b[k] + (u3 - u2) * m1)
	end
	return out[1], out[2], out[3], out[4]
end

-- Хранитель в прыжке уходит вверх: камера поднимает взгляд за его головой, пока он не пролетит над ней.
local HEADROOM = 0.38 -- выше этой доли полукадра голова не поднимается: над ней ещё корона и рога
local function lift(at: CFrame, lens: number, t: number): number
	local want = 0
	local dt = clamp(t - (c.seen or t), 0, 0.1)
	c.seen = t
	if t > c.scene.leap and Arrive.on then
		local head = at:PointToObjectSpace(c.rig:node("Head").Position)
		local near = clamp((-head.Z - 16) / 24, 0, 1)
		want = near * clamp(math.atan2(head.Y, math.max(-head.Z, 1)) - math.rad(lens / 2) * HEADROOM, 0, 0.5)
	end
	-- Пружина без перелёта: взгляд и трогается, и возвращается мягко.
	local w = 13
	local gap = want - (c.nod or 0)
	c.nodV = (c.nodV or 0) + (w * w * gap - 2 * w * (c.nodV or 0)) * dt
	c.nod = (c.nod or 0) + c.nodV * dt
	return c.nod
end

-- Камера игрока, поверх неё сцена. mine: где камера была бы без сцены, к ней всё и возвращается. slow: смотрит назад (пассажир), поворот дольше.
function Arrive.view(mine: CFrame, fov: number, slow: boolean?): (CFrame, number)
	if not c or not c.free or not c.camera and not Arrive.on then
		return mine, fov
	end
	local scene, t = c.scene, Arrive.t
	if not Arrive.full then
		return mine, fov
	end
	if c.done then
		return mine, fov
	end
	if not slow and rug.Parent == nil then
		cover() -- пассажир смотрит на прежний мир, ему она ни к чему
	end
	local into = if slow then 1 else 0.85
	weight = smooth(t / into) * (1 - smooth((t - scene.back) / (scene.time - scene.back)))
	if c.skip then
		weight = math.min(weight, 1 - smooth((t - c.skip) / 0.5))
	end
	if weight <= 0 then
		return mine, fov
	end
	local keys = scene.keys
	local d, x, y = along(keys, t, 2)
	-- Каюр под конец поднимает глаза на дорогу. Пассажиру вперёд не надо: он провожает хранителя взглядом до самой дороги позади саней.
	local ld, lx, ly, lens = along(keys, if slow then math.min(t, scene.back) else t, 5)
	local eye = Path.frame(c.origin + d, c.side * x, y).Position
	local aim = Path.frame(c.origin + ld, c.side * lx, ly).Position - eye
	local look = mine.LookVector
	-- Поворот по углам, а не по прямой: пассажир смотрит назад, и прямая прошла бы через него.
	local yaw0, yaw1 = math.atan2(-look.X, -look.Z), math.atan2(-aim.X, -aim.Z)
	local turn = (yaw1 - yaw0 + pi) % (2 * pi) - pi
	if twist then
		turn += math.round((twist - turn) / (2 * pi)) * 2 * pi
	elseif math.abs(turn) > 2 and turn * c.side < 0 then
		turn += c.side * 2 * pi -- пассажир оборачивается через сторону чуда, а не через пустое поле
	end
	twist = turn
	local p0, p1 = math.asin(clamp(look.Y, -1, 1)), math.atan2(aim.Y, V3(aim.X, 0, aim.Z).Magnitude)
	local at = CFrame.new(mine.Position:Lerp(eye, weight)) * CFrame.Angles(0, yaw0 + turn * weight, 0) * CFrame.Angles(p0 + (p1 - p0) * weight, 0, 0)
	at *= CFrame.Angles(0, 0, math.asin(clamp(mine.RightVector.Y, -1, 1)) * (1 - weight))
	lens = fov + (lens - fov) * weight
	at *= CFrame.Angles(lift(at, lens, t) * weight, 0, 0)
	return if scene.roll then at * CFrame.Angles(0, 0, scene.roll(t)) else at, lens
end

-- Короткий взгляд: на сколько камера каюра доворачивает к хранителю (d и x точки, куда она смотрит). Меньше секунды, сани остаются в кадре.
function Arrive.glance(s: Sim.State, look: any)
	if not Arrive.on or Arrive.full or not c.free then
		return
	end
	local a = c.scene.leap
	local k = 0.42 * smooth((c.tau - a + 0.62) / 0.35) * (1 - smooth((c.tau - a - 0.02) / 0.35))
	if k > 0 then
		look.d += (math.max(26, c.d - s.d) - look.d) * k
		look.x += (c.x * 0.8 - look.x) * k
		look.y += 9 * k
	end
end

-- Пока камера не за санями: приборы ей не мешают, урок и сцены друга ждут.
function Arrive.away(): boolean
	return Arrive.on and Arrive.full and weight > 0.35
end

return Arrive
