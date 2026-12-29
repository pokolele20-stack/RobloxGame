--!strict
-- Магмовый бегемот, мир лавы. Спит в лавовом озере: видны глаза, уши, ноздри и дымящая сопка на спине. Встаёт, отряхивается, зевает во всю пасть, замечает сани
-- и прыгает бомбочкой обратно в озеро. Брызги это живая жижа (Goo): комки летят дугами, тянутся, дрожат и шлёпаются на дорогу кляксами, каждый ровно в свой круг и в свой миг.
-- Потом он ныряет и показывается в другом озере, впереди саней слева, чтобы увидеть, чем кончилось.
local Fx = require(script.Parent.Parent.Fx)
local Giants = require(script.Parent.Parent.Giants)
local Goo = require(script.Parent.Parent.Goo)
local Path = require(script.Parent.Parent.Path)
local Sound = require(script.Parent.Parent.Sound)

type G = Giants.Giant
local add, puff, over, step = Giants.add, Giants.puff, Giants.over, Giants.step
local FIRE, STEAM = { "FF9A3A", "FF8A24" }, { "FFE9D6", "8A6470" }
local UP = Vector3.yAxis
local SPLASH = -0.62 -- миг, когда он падает в озеро

-- Root: { наклон, поворот, завал, вбок, вверх, вдоль } в studs. Дно озера неглубокое: стоит он по колено.
local SLEEP: Giants.Pose = {
	Root = { 0, 0, 0, 0, -31 }, Body = { 0, 0, 0, 0, 0, 1.3 }, Head = { 5 }, Gaze = { 0 }, LidL = { -114 }, BrowL = { 0, 0, -4, 0, -0.25 }, EarL = { 0, 0, 34 }, Jaw = { 0 },
}
local STAND: Giants.Pose = { Root = { 0, 0, 0, 0, -8 }, Body = { 0, 0, 0, 0, 0, 1.3 }, Gaze = { 1 }, LidL = { -16 }, Jaw = { -2 } }
local poses: { [string]: Giants.Pose } = {
	sleep = SLEEP,
	-- Глаз приоткрылся, ухо дёрнулось.
	stir = over(SLEEP, { LidL = { -114 }, LidR = { -40 }, BrowR = { 0, 0, 6, 0, 0.14 }, EarR = { 0, 0, 10 }, Root = { 0, 0, 0, 0, -29 } }),
	sink = over(SLEEP, { Root = { -6, 0, 0, 0, -40 }, LidR = { -114 }, EarL = { 0, 0, 40 } }),
	-- Вырастает из лавы: сначала спина и круп, морда последней.
	rise = over(STAND, { Root = { -7, 0, 0, 0, 6 }, Head = { -20 }, Gaze = { 0 }, LidL = { -114 }, BellyC = { 0, 0, 0, 0, -0.5 }, FlankL = { 0, 0, 0, 0.3, -0.2 }, EarL = { 0, 0, -20 }, Jaw = { 0 }, LegFL1 = { -8 }, LegBL1 = { 8 } }),
	settle = over(STAND, { Root = { 3, 0, 0, 0, -15 }, Head = { 10 }, Gaze = { 0 }, LidL = { -94 }, BellyC = { 0, 0, 0, 0, 0.35 }, FlankL = { 0, 0, 0, -0.5, 0.1 }, CheekL = { 0, 0, 0, -0.1, -0.25 }, LegFL1 = { 14, 0, -6 }, LegFL2 = { -14 }, LegBL1 = { -14, 0, -6 }, LegBL2 = { 14 } }),
	stand = STAND,
	-- Зевает: голова запрокинута, пасть настежь, глаза зажмурены.
	yawn = over(STAND, { Root = { 5, 0, 0, 0, -9 }, Chest = { 6 }, Head = { 30 }, Jaw = { -58 }, Gaze = { 0 }, LidL = { -114 }, BrowL = { 0, 0, -16, 0, 0.22 }, EarL = { 0, 0, 30 }, CheekL = { 0, 0, 0, 0.1, 0.25 }, NoseL = { 0, 0, 0, -0.12, 0.1 } }),
	-- Заметил: пасть захлопнулась, уши торчком, глаза круглые.
	notice = over(STAND, { Root = { 0, 0, 0, 0, -6 }, Head = { -3 }, Gaze = { 1 }, LidL = { 12 }, BrowL = { 0, 0, -8, 0, 0.22 }, EarL = { 0, 0, -16 }, Jaw = { 2 } }),
	-- Задумал: ухмылка, брови внутрь.
	grin = over(STAND, { Root = { -3, 0, 0, 0, -9 }, Head = { -9, 0, 8 }, Gaze = { 1 }, LidL = { -40 }, BrowL = { 0, 0, 18, 0, -0.2 }, Jaw = { -13 }, CheekL = { 0, 0, 0, -0.1, 0.25 }, EarL = { 0, 0, 12 } }),
	-- Присел: зад вверх, морда к лаве.
	squat = over(STAND, { Root = { -9, 0, 0, 0, -23 }, Chest = { -6 }, Hip = { -8, 0, 0, 0, 0.3 }, Head = { 4 }, Gaze = { 0.7 }, LidL = { -35 }, BrowL = { 0, 0, 24, 0, -0.3 }, Jaw = { 3 }, BellyC = { 0, 0, 0, 0, 0.4 }, FlankL = { 0, 0, 0, -0.75, 0 }, EarL = { 0, 0, 38 }, CheekL = { 0, 0, 0, -0.2 }, LegFL1 = { 20, 0, -8 }, LegFL2 = { -20 }, LegBL1 = { -16, 0, -8 }, LegBL2 = { 16 } }),
	-- Прыжок: высоту ведёт arc, здесь только тело. Оттолкнулся и вытянулся носом вверх.
	leap = { Root = { 36, 0, 0, 0, 0 }, Body = { 0, 0, 0, 0, 0, 1.3 }, Chest = { 10 }, Hip = { 12 }, Head = { 14 }, Gaze = { 0 }, LidL = { 8 }, BrowL = { 0, 0, -10, 0, 0.22 }, Jaw = { -26 }, EarL = { 0, 0, 52 }, BellyC = { 0, 0, 0, 0, 0.35 }, FlankL = { 0, 0, 0, 0.35, -0.25 }, LegFL1 = { -10, 0, -12 }, LegFL2 = { -26 }, LegBL1 = { -46, 0, -8 }, LegBL2 = { -20 } },
	-- Верх дуги: переламывается, лапы под пузо, щёки надулись, пузо догоняет.
	curl = { Root = { 6, 0, 0, 0, 0 }, Body = { 0, 0, 0, 0, 0, 1.3 }, Chest = { -20 }, Hip = { 24 }, Head = { -14 }, Gaze = { 0 }, LidL = { -40 }, BrowL = { 0, 0, 14, 0, -0.1 }, Jaw = { 3 }, CheekL = { 0, 0, 0, -0.55 }, EarL = { 0, 0, -6 }, FlankL = { 0, 0, 0, -0.1, 0 }, BellyC = { 0, 0, 0, 0, -0.4 }, LegFL1 = { 60, 0, -20 }, LegFL2 = { -78 }, LegBL1 = { 56, 0, -18 }, LegBL2 = { -70 } },
	-- Пошёл вниз мордой, зажмурился, уши треплет вверх.
	tip = { Root = { -30, 0, 0, 0, 0 }, Body = { 0, 0, 0, 0, 0, 1.3 }, Chest = { -18 }, Hip = { 26 }, Head = { -10 }, Gaze = { 0 }, LidL = { -114 }, BrowL = { 0, 0, 22, 0, -0.3 }, Jaw = { 4 }, CheekL = { 0, 0, 0, -0.62, 0.3 }, EarL = { 0, 0, -44 }, FlankL = { 0, 0, 0, -0.35, 0.3 }, BellyC = { 0, 0, 0, 0, -0.3 }, LegFL1 = { 66, 0, -20 }, LegFL2 = { -80 }, LegBL1 = { 60, 0, -20 }, LegBL2 = { -72 } },
	plunge = { Root = { -14, 0, 0, 0, -51 }, Body = { 0, 0, 0, 0, 0, 1.3 }, Chest = { -9 }, Hip = { 12 }, Head = { -10 }, Gaze = { 0 }, LidL = { -114 }, BrowL = { 0, 0, 22, 0, -0.3 }, CheekL = { 0, 0, 0, -0.62, 0.05 }, EarL = { 0, 0, -50 }, FlankL = { 0, 0, 0, -0.6, 0.3 }, BellyC = { 0, 0, 0, 0, 0.5 }, LegFL1 = { 58, 0, -14 }, LegFL2 = { -74 }, LegBL1 = { 54, 0, -14 }, LegBL2 = { -66 } },
	-- Всплыл по глаза и подглядывает.
	peek = over(SLEEP, { Root = { 0, 0, 0, 0, -29 }, Gaze = { 1 }, LidL = { 8 }, BrowL = { 0, 0, -6, 0, 0.22 }, EarL = { 0, 0, -10 } }),
	-- Промахнулся: морда вытянулась, челюсть отвисла.
	gape = over(STAND, { Root = { 0, 0, 0, 0, -10 }, Head = { 2, 0, 12 }, Gaze = { 1 }, LidL = { 14 }, BrowL = { 0, 0, -16, 0, 0.22 }, Jaw = { -34 }, EarL = { 0, 0, 50 } }),
	-- Надулся и уходит под лаву, пуская пузыри.
	sulk = over(STAND, { Root = { -4, 0, 0, 0, -23 }, Head = { -10, 0, -6 }, Gaze = { 0.6 }, LidL = { -62 }, BrowL = { 0, 0, 20, 0, -0.28 }, Jaw = { 3 }, CheekL = { 0, 0, 0, -0.5 }, EarL = { 0, 0, 62 } }),
	-- Попал: хохочет, запрокинув голову.
	laugh = over(STAND, { Root = { 7, 0, 0, 0, -6 }, Chest = { 5 }, Head = { 18 }, Gaze = { 0.4 }, LidL = { -86 }, BrowL = { 0, 0, -14, 0, 0.22 }, Jaw = { -44 }, CheekL = { 0, 0, 0, -0.1, 0.35 }, EarL = { 0, 0, -14 } }),
}

local BESIDE, REACH, INSIDE = 13.5, 6.4, 19.5 -- упряжка не ближе этого к середине кляксы; докуда достают языки; дальше от середины дороги клякса не ложится: языки легли бы на бортик
-- Комок летит от озера к своему кругу. Чем дальше его миг, тем выше дуга.
local function drops(g: G)
	local t = g.t
	local lake: Vector3 = g.data.lake
	local low, high = -99, 99
	for n, goo: Goo.Glob in g.data.goo do
		local blow = g.live and g.live.blows[n]
		local late = (n - 1) * 0.19
		local spots = g.data.spots
		if blow then
			-- Клякса шлёпается внутри своего круга, у дальнего от саней края. Кто остался в круге, того отодвигает волна жижи.
			local d, x = (blow.a + blow.b) / 2, blow.x
			local sx, ahead = g.ride.x + (g.data.shove or 0), d - g.ride.d
			local way = g.data.way[n]
			local lead = if n == 1 then 0.13 else 0.34 -- от следующих упряжка уходит заранее: звери бегут впереди саней
			if not way then
				local gap = sx - x
				way = if math.abs(gap) > 2 or math.abs(x) < 4 then (if gap >= 0 then 1 else -1) else -math.sign(x)
				if t > late - lead then
					g.data.way[n] = way
					if n == 1 or ahead < 70 then
						g.data.kick = way
					end
				end
			end
			if t < late + 0.02 then
				g.data.off[n] = math.clamp(x - way * (if ahead < 60 then 2.3 else 0), -INSIDE, INSIDE) - x
			end
			local put = x + g.data.off[n]
			local power = step(t, late - lead, late - (if n == 1 then 0 else 0.12)) * (1 - step(t, late + 0.3, late + 0.5)) * math.clamp((ahead + 18) / 8, 0, 1) * math.clamp((88 - ahead) / 10, 0, 1)
			local edge = put + way * (BESIDE - 45 * (1 - power))
			if way > 0 then
				low = math.max(low, edge)
			else
				high = math.min(high, edge)
			end
			spots[n] = Path.frame(d, put, 0)
		end
		local spot: CFrame? = spots[n]
		if not spot or t <= SPLASH then
			Goo.hide(goo)
		elseif t < late then
			-- Вылетают веером с разных мест кольца, а не пучком.
			local a = lake + CFrame.Angles(0, (n - 3) * 0.62, 0):VectorToWorldSpace((spot.Position - lake) * Vector3.new(1, 0, 1)).Unit * 27 + UP * 2
			local b = spot.Position + UP * goo.r * 0.85
			local far = late - SPLASH
			local tall = 13 + 27 * far + (n % 2) * 5
			local function path(at: number): Vector3
				local u = (at - SPLASH) / far
				return a:Lerp(b, u) + UP * (4 * tall * u * (1 - u))
			end
			Goo.fly(goo, path, t, SPLASH, late, a)
		else
			Goo.land(goo, spot * CFrame.Angles(0, n * 2.3, 0), t - late, REACH)
			-- Упряжка едет по луже: из-под лап и полозьев летят брызги.
			local sx = g.ride.x + (g.data.shove or 0)
			local at = Path.frame(g.ride.d, sx, 0):PointToObjectSpace(spot.Position)
			if t - late > 0.08 and t - late < 1.3 and math.abs(at.X) < 9 and at.Z < 10 and at.Z > -36 then
				puff(g, "wade", CFrame.new(spot.Position.X - at.X * 0.6, spot.Position.Y + 1.5, spot.Position.Z), 0.1)
				if not g.data.wet[n] then
					g.data.wet[n] = true
					Sound.play("land", 1.3, 0.6)
				end
			end
		end
	end
	Giants.squeeze(g, g.dt, low, high)
end

-- ---------- прыжок ----------
-- Высота идёт по настоящей дуге: сорвался, перевалился, рухнул. Вниз он летит дольше и быстрее, поэтому виден вес.
local JUMP, TOP, LAND = -1.4, -1.12, -0.56
local FROM, PEAK, DEEP = -23, 68, -51
local function arc(t: number): number
	if t < TOP then
		local u = (t - TOP) / (JUMP - TOP)
		return PEAK + (FROM - PEAK) * u * u
	end
	local u = (t - TOP) / (LAND - TOP)
	return PEAK + (DEEP - PEAK) * u ^ 1.6 -- чуть раньше настоящего: наверху не висит
end

local function alive(g: G, clock: number, flying: boolean)
	local t, k = g.t, g.rig.scale
	-- Дышит: спина ходит вверх и вниз, бока раздаются, ноздри шевелятся, сопка пыхает на выдохе.
	local calm = if t < -4.3 then 1 else 0.6
	local rate = if t < -4.3 then 1.9 else 3
	local breath = math.sin(clock * rate)
	if not flying then
		add(g, "Root", 0, 0, 0, 0, breath * 1.3 * calm)
		add(g, "FlankL", 0, 0, 0, -0.1 * breath)
		add(g, "FlankR", 0, 0, 0, 0.1 * breath)
		add(g, "NoseL", 0, 0, 0, -0.07 * breath)
		add(g, "NoseR", 0, 0, 0, 0.07 * breath)
		if breath > 0.86 then
			puff(g, "cone", g.rig:node("Body") * CFrame.new(0, 5.4 * k, 0.6 * k), 0.14)
		end
	end
	-- Уши стряхивают искры сами по себе.
	local flick = math.max(0, math.sin(clock * 1.7)) ^ 12 * math.sin(clock * 34) * 26
	add(g, "EarL", 0, 0, flick)
	add(g, "EarR", 0, 0, -flick * 0.6)
	add(g, "Tail", math.sin(clock * 3.3) * 8, math.sin(clock * 5.1) * 26)
end
local function shed(g: G, t: number)
	local k = g.rig.scale
	-- Отряхивается, как пёс: волна идёт от морды к хвосту.
	local shake = step(t, -3.5, -3.36) * (1 - step(t, -3.02, -2.82))
	if shake > 0 then
		local a = (t + 3.5) * 34
		add(g, "Head", 0, 0, math.sin(a) * 24 * shake)
		add(g, "Chest", 0, 0, math.sin(a - 0.8) * 9 * shake)
		add(g, "Hip", 0, 0, math.sin(a - 1.8) * 11 * shake)
		add(g, "CheekL", 0, 0, 0, math.sin(a - 0.7) * 0.4 * shake, math.cos(a - 0.7) * 0.3 * shake)
		add(g, "CheekR", 0, 0, 0, math.sin(a - 0.7) * 0.4 * shake, -math.cos(a - 0.7) * 0.3 * shake)
		add(g, "EarL", 0, 0, math.sin(a - 0.6) * 50 * shake)
		add(g, "EarR", 0, 0, math.sin(a - 0.6) * 50 * shake)
		puff(g, "shed", g.rig:node("Body") * CFrame.new(0, 1.5 * k, 0), 0.1)
	end
end
-- x: сколько секунд назад озеро всплеснуло, power: насколько высоко.
local function waves(g: G, clock: number, lake: CFrame, x: number, power: number)
	local k = g.rig.scale
	for i, late in { 0, 0.09, 0.04, 0.13 } do
		-- Языки растут вразнобой, загибаются наружу и опадают в озеро, у каждого меньше полусекунды.
		local u = math.clamp((x - late) / 0.44, 0, 1)
		local tall = if u > 0 and u < 1 then math.sin(u ^ 0.6 * math.pi) else 0
		local q = (i - 1) * math.pi / 2 + 0.3 + math.pi / 8
		local out = Vector3.new(-math.sin(q), 0, -math.cos(q))
		g.fixed["Wave" .. i] = lake * CFrame.new(out * (3.9 + 1.6 * u) * k + UP * (-6.4 + 6.9 * tall * power) * k) * CFrame.fromAxisAngle(UP:Cross(out), -0.15 + 0.85 * u * u)
	end
	-- Следом по озеру расходится кольцо.
	local ring = step(x, 0.02, 0.16) * (1 - step(x, 0.3, 0.75))
	g.fixed.Swell = lake * CFrame.new(0, (-1.5 + 1.6 * ring * power) * k, 0) * CFrame.Angles(math.sin(clock * 21) * 0.05, clock * 0.7, math.cos(clock * 17) * 0.05)
end

local function frame(g: G, dt: number)
	local t, data, k = g.t, g.data, g.rig.scale
	local clock = (data.clock or 0) + dt
	data.clock = clock
	local away = g.track == "hit" or g.track == "miss"
	if away and g.since > 0.02 and not data.moved then
		data.moved = true
		Giants.move(g, Giants.far(g, 3.45), -87, -124)
		Giants.crush(g, -80, 52, 95, g.at - 36)
	end
	local flying = g.track == "main" and t > JUMP and t < LAND
	alive(g, clock, flying)
	if g.track == "main" then
		shed(g, t)
		if t > -2.72 and t < -2.3 then -- язык и челюсть дрожат в конце зевка
			add(g, "Jaw", math.sin(clock * 38) * 1.6)
		end
		if t > -1.62 and t < -1.4 then -- примеривается: виляет задом
			add(g, "Hip", 0, math.sin(clock * 30) * 7, math.sin(clock * 30) * 6)
		end
	elseif g.track == "hit" and g.since > 0.85 and g.since < 2.9 then
		local ha = math.sin(g.since * 23)
		add(g, "Root", 1.5 * ha, 0, 0, 0, 1.8 * ha)
		add(g, "Head", 6 * ha)
		add(g, "Jaw", 10 * ha)
		add(g, "BellyC", 0, 0, 0, 0, -0.3 * ha)
	elseif g.track == "miss" and g.since > 2 then
		puff(g, "bubble", g.rig:node("Head") * CFrame.new(0, -1.2 * k, -6 * k), 0.1)
	end
	-- Озеро: стоит в мире. На новом месте поднимается вместе с ним.
	local lake = g.home * CFrame.new(0, 0, k)
	if data.moved then
		local u = g.since
		lake *= CFrame.new(0, -9 + 9 * step(u, 0.1, 0.4) + math.sin(clock * 44) * 0.4 * (1 - step(u, 0.35, 0.6)), 0)
	else
		data.lake = lake.Position
	end
	local slosh = if t > SPLASH and t < 1 then math.exp(-(t - SPLASH) * 3) else 0
	g.fixed.Lake = lake * CFrame.Angles(math.sin(clock * 9) * 0.03 * slosh, 0, math.cos(clock * 8) * 0.03 * slosh)
	-- Стена всплеска: вырастает кольцом, расходится и опадает. Встаёт он из озера: та же стена, пониже.
	local x, power = t - SPLASH, 1
	if t < -2 then
		x, power = t + 4.12, 0.55
	elseif data.moved then
		x, power = g.since - 0.58, 0.55
	end
	waves(g, clock, lake, x, power)
	drops(g)
	data.rim.OutlineTransparency = 1 - 0.85 * step(t, -1.4, -1.2) * (1 - step(t, -0.62, -0.5))
	if flying then
		g.now[g.slot.Root + 5] = arc(t)
		-- Лапы подбираются по очереди, бока и пузо отстают от рывка и колышутся.
		local a = step(t, -1.3, -1.1)
		for i, leg in { "LegFL1", "LegFR1", "LegBL1", "LegBR1" } do
			add(g, leg, math.sin((t + 1.3) * 17 + i * 1.7) * 11 * a)
		end
		local shake = math.sin((t - JUMP) * 27) * math.exp(-(t - JUMP) * 1.6)
		add(g, "FlankL", 0, 0, 0, -0.42 * shake, 0.2 * shake)
		add(g, "FlankR", 0, 0, 0, -0.42 * shake, -0.2 * shake)
		add(g, "BellyC", 0, 0, 0, 0, 0.45 * shake)
		add(g, "CheekL", 0, 0, 0, 0, 0.3 * shake)
		add(g, "CheekR", 0, 0, 0, 0, 0.3 * shake)
		add(g, "Root", 0, 0, math.sin((t - JUMP) * 6) * 5 * a)
	end
end

local function splat(n: number): (G) -> ()
	return function(g: G)
		local spot = g.data.spots[n]
		if spot then
			puff(g, if n % 2 == 1 then "splatA" else "splatB", spot * CFrame.new(0, 2, 0), 0.12)
			Fx.shake(1.7)
			Sound.play("land", 0.85 + n * 0.09, 1.3)
			if n == 1 then
				Sound.play("crash", 1.1, 0.5)
			end
		end
	end
end

local look: Giants.Look = {
	id = "giant_hippo", height = 46, x = 87, d = 18, ahead = { 0.22, 0, 1e4 }, yaw = 30, reach = 0, turn = 1.05,
	poses = poses,
	kin = { alive = alive, shed = shed, waves = waves }, -- для второго удара, lava2.luau
	main = {
		{ at = -4.95, pose = "sleep" }, { at = -4.75, pose = "stir" }, { at = -4.48, pose = "stir" }, { at = -4.22, pose = "sink" }, { at = -3.84, pose = "rise", ease = "rise" }, { at = -3.56, pose = "settle" },
		{ at = -3.3, pose = "stand", ease = "back" }, { at = -2.95, pose = "stand" }, { at = -2.62, pose = "yawn" }, { at = -2.28, pose = "yawn" }, { at = -2.12, pose = "notice", ease = "fall" }, { at = -1.96, pose = "notice" },
		{ at = -1.78, pose = "grin" }, { at = -1.66, pose = "grin" }, { at = -1.52, pose = "squat" }, { at = JUMP, pose = "squat" }, { at = -1.27, pose = "leap", ease = "rise" }, { at = -1.0, pose = "curl" }, { at = -0.76, pose = "tip" },
		{ at = LAND, pose = "plunge", ease = "line" }, { at = -0.12, pose = "plunge" }, { at = 0.14, pose = "peek", ease = "back" }, { at = 0.7, pose = "peek" }, { at = 0.98, pose = "plunge" },
	},
	miss = {
		{ at = 0, pose = "plunge" }, { at = 0.52, pose = "plunge" }, { at = 0.78, pose = "rise", ease = "rise" }, { at = 1.0, pose = "gape" }, { at = 1.7, pose = "gape" }, { at = 2.0, pose = "sulk" }, { at = 2.45, pose = "sulk" }, { at = 3.2, pose = "sleep" },
	},
	hit = { { at = 0, pose = "plunge" }, { at = 0.52, pose = "plunge" }, { at = 0.78, pose = "rise", ease = "rise" }, { at = 0.98, pose = "laugh" }, { at = 2.9, pose = "laugh" }, { at = 3.2, pose = "stand" }, { at = 3.9, pose = "sleep" } },
	pass = { { at = 0.5, pose = "stand" }, { at = 1.1, pose = "stand" }, { at = 2.0, pose = "sleep" } },
	soft = {
		BellyC = { 12, 0.12, 0.02 }, FlankL = { 13, 0.13, 0 }, FlankR = { 13, 0.13, 0 }, CheekL = { 15, 0.16, 0 }, CheekR = { 15, 0.16, 0 }, EarL = { 17, 0.2, 0.03 }, EarR = { 17, 0.2, 0.03 },
		Jaw = { 24, 0.34, 0 }, BrowL = { 22, 0.3, 0 }, BrowR = { 22, 0.3, 0 }, Tail = { 13, 0.2, 0.05 }, NoseL = { 18, 0.3, 0 }, NoseR = { 18, 0.3, 0 },
	},
	feet = {},
	gaze = { neck = "Chest", head = "Head", eyes = { "EyeL", "EyeR" }, lids = { "LidL", "LidR" }, up = 7, shut = -114 },
	build = function(g: G)
		g.data.spots, g.data.off, g.data.goo, g.data.way, g.data.wet = {}, { 0, 0, 0, 0, 0 }, {}, {}, {}
		for n, r in { 4.9, 4.2, 5.2, 4.5, 4.9 } do
			g.data.goo[n] = Goo.new(r, n, g.folder)
		end
		-- Светлый контур, пока он в воздухе: на тёмном небе лавового мира бегемота иначе не разглядеть.
		local rim = Instance.new("Highlight")
		rim.FillTransparency, rim.OutlineColor, rim.OutlineTransparency = 1, Color3.fromHex("FFE3B0"), 1
		rim.DepthMode = Enum.HighlightDepthMode.Occluded
		rim.Adornee, rim.Parent = g.rig.model, g.folder
		g.data.rim = rim
		g.data.lake = g.home.Position
		for _, name in { "splatA", "splatB" } do
			Giants.cloud(g, name, Vector3.new(9, 2, 9), { tex = "smoke", colors = FIRE, size = 3.4, rate = 70, life = 0.55, speed = 26, up = -70, alpha = 0.05, grow = 0.4 }) -- мягкие капли, не искры
		end
		Giants.cloud(g, "wade", Vector3.new(12, 1, 6), { tex = "smoke", colors = FIRE, size = 2.6, rate = 45, life = 0.45, speed = 20, up = -50, alpha = 0.05, grow = 0.4 })
		Giants.cloud(g, "burst", Vector3.new(44, 6, 44), { tex = "smoke", colors = FIRE, size = 5, rate = 90, life = 0.9, speed = 60, up = -90, alpha = 0.05, grow = 0.4 })
		Giants.cloud(g, "steam", Vector3.new(50, 5, 50), { tex = "smoke", colors = STEAM, size = 17, rate = 45, life = 1.2, speed = 20, up = 12, spin = 40, alpha = 0.35, grow = 1.6 })
		Giants.cloud(g, "shed", Vector3.new(34, 24, 34), { tex = "smoke", colors = FIRE, size = 2.6, rate = 60, life = 0.7, speed = 36, up = -60, alpha = 0.05, grow = 0.4 })
		Giants.cloud(g, "cone", Vector3.new(4, 2, 4), { tex = "smoke", colors = STEAM, size = 7, rate = 14, life = 1.5, speed = 12, up = 14, spin = 30, alpha = 0.3, grow = 1.9 })
		Giants.cloud(g, "bubble", Vector3.new(12, 1, 6), { tex = "bubble", colors = FIRE, size = 4, rate = 18, life = 0.8, speed = 5, up = 8, alpha = 0.1, grow = 1.3 })
		Giants.cloud(g, "hit", Vector3.new(14, 3, 22), { tex = "smoke", colors = FIRE, size = 3.6, rate = 60, life = 0.6, speed = 24, up = -50, alpha = 0.05, grow = 0.4 })
	end,
	frame = frame,
	camera = function(g: G, pos: any, look: any)
		-- Прыжок высокий: взгляд идёт за ним и к мигу удара возвращается на круги.
		local k = step(g.t, -1.4, -1.05) * (1 - step(g.t, -0.75, -0.3))
		pos.d -= 10 * k
		look.y += 7 * k
	end,
	cues = {
		{ at = -4.72, act = function()
			Sound.voice("giant_hippo", "effort", nil, 0.7)
		end },
		{ at = -4.12, act = function(g: G)
			puff(g, "steam", CFrame.new(g.home.Position), 0.35)
			puff(g, "burst", CFrame.new(g.home.Position), 0.12)
			Sound.play("land", 0.45, 1.6)
			Fx.shake(1)
		end },
		{ at = -3.58, act = function()
			Sound.play("step", 0.45, 1.6)
			Fx.shake(1.1)
		end },
		{ at = -3.45, act = function()
			Sound.play("feed", 0.6, 0.9)
		end },
		{ at = -2.85, act = function()
			Sound.voice("giant_hippo", "roar", nil, 0.9)
		end },
		{ at = -2.13, act = function()
			Sound.play("step", 0.9, 1.2)
		end },
		{ at = JUMP + 0.02, act = function(g: G)
			puff(g, "shed", CFrame.new(g.home.Position + UP * 8), 0.25)
			puff(g, "steam", CFrame.new(g.home.Position), 0.2)
			Sound.play("jump", 0.4, 1.7)
			Fx.shake(1.6)
		end },
		{ at = SPLASH, act = function(g: G)
			puff(g, "burst", CFrame.new(g.home.Position + UP * 4), 0.3)
			puff(g, "steam", CFrame.new(g.home.Position + UP * 6), 0.5)
			Sound.play("smash", 0.42, 1.5)
			Sound.play("crash", 0.5, 1.3)
			Fx.shake(4.4)
		end },
		{ at = 0, act = splat(1) },
		{ at = 0.19, act = splat(2) },
		{ at = 0.38, act = splat(3) },
		{ at = 0.57, act = splat(4) },
		{ at = 0.76, act = splat(5) },
		{ at = 1.62, act = function(g: G)
			puff(g, "steam", CFrame.new(g.home.Position), 0.35)
			puff(g, "burst", CFrame.new(g.home.Position), 0.12)
			Sound.play("land", 0.5, 1.3)
		end },
		{ at = 2.0, act = function(g: G)
			Sound.voice("giant_hippo", if g.hit then "win" else "pain", nil, 0.8)
		end },
		{ at = 3.05, act = function(g: G)
			if not g.hit then
				Sound.play("feed", 0.5, 0.7)
			end
		end },
	},
}
return look
