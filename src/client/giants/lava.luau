--!strict
-- Магмовый бегемот, мир лавы. Спит в лавовом озере: видны глаза, уши, ноздри и дымящая сопка на спине. Встаёт, отряхивается, зевает во всю пасть, замечает сани
-- и прыгает бомбочкой обратно в озеро. Брызги летят дугами и ложатся на дорогу кляксами: каждая капля падает ровно в свой круг и в свой миг.
-- Потом он ныряет и показывается в другом озере, впереди саней слева, чтобы увидеть, чем кончилось.
local Fx = require(script.Parent.Parent.Fx)
local Giants = require(script.Parent.Parent.Giants)
local Path = require(script.Parent.Parent.Path)
local Sound = require(script.Parent.Parent.Sound)

type G = Giants.Giant
local add, puff, over, step = Giants.add, Giants.puff, Giants.over, Giants.step
local FIRE, STEAM = { "FFE45C", "FF7A1E" }, { "FFE9D6", "8A6470" }
local UP = Vector3.yAxis
local NAMES = { "A", "B", "C", "D", "E" }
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
	-- Вылетел: вытянут вверх, лапы болтаются.
	leap = { Root = { 32, 0, 0, 0, 25 }, Body = { 0, 0, 0, 0, 0, 1.3 }, Chest = { 7 }, Hip = { 9 }, Head = { 16 }, Gaze = { 0 }, LidL = { 8 }, BrowL = { 0, 0, -10, 0, 0.22 }, Jaw = { -26 }, EarL = { 0, 0, 44 }, BellyC = { 0, 0, 0, 0, -0.55 }, FlankL = { 0, 0, 0, 0.35, -0.25 }, LegFL1 = { -24, 0, -12 }, LegFL2 = { -20 }, LegBL1 = { -34, 0, -8 }, LegBL2 = { -24 } },
	-- Завис бомбочкой: поджал лапы, надул щёки, зажмурился.
	ball = { Root = { 6, 0, 0, 0, 63 }, Body = { 0, 0, 0, 0, 0, 1.3 }, Chest = { -9 }, Hip = { 12 }, Head = { -10 }, Gaze = { 0 }, LidL = { -114 }, BrowL = { 0, 0, 22, 0, -0.3 }, Jaw = { 4 }, CheekL = { 0, 0, 0, -0.62, 0.05 }, EarL = { 0, 0, -26 }, FlankL = { 0, 0, 0, -0.35, 0.1 }, BellyC = { 0, 0, 0, 0, 0.1 }, LegFL1 = { 58, 0, -14 }, LegFL2 = { -74 }, LegBL1 = { 54, 0, -14 }, LegBL2 = { -66 } },
	plunge = { Root = { -4, 0, 0, 0, -51 }, Body = { 0, 0, 0, 0, 0, 1.3 }, Chest = { -9 }, Hip = { 12 }, Head = { -10 }, Gaze = { 0 }, LidL = { -114 }, BrowL = { 0, 0, 22, 0, -0.3 }, CheekL = { 0, 0, 0, -0.62, 0.05 }, EarL = { 0, 0, -50 }, FlankL = { 0, 0, 0, -0.6, 0.3 }, BellyC = { 0, 0, 0, 0, 0.5 }, LegFL1 = { 58, 0, -14 }, LegFL2 = { -74 }, LegBL1 = { 54, 0, -14 }, LegBL2 = { -66 } },
	-- Всплыл по глаза и подглядывает.
	peek = over(SLEEP, { Root = { 0, 0, 0, 0, -29 }, Gaze = { 1 }, LidL = { 8 }, BrowL = { 0, 0, -6, 0, 0.22 }, EarL = { 0, 0, -10 } }),
	-- Промахнулся: морда вытянулась, челюсть отвисла.
	gape = over(STAND, { Root = { 0, 0, 0, 0, -10 }, Head = { 2, 0, 12 }, Gaze = { 1 }, LidL = { 14 }, BrowL = { 0, 0, -16, 0, 0.22 }, Jaw = { -34 }, EarL = { 0, 0, 50 } }),
	-- Надулся и уходит под лаву, пуская пузыри.
	sulk = over(STAND, { Root = { -4, 0, 0, 0, -23 }, Head = { -10, 0, -6 }, Gaze = { 0.6 }, LidL = { -62 }, BrowL = { 0, 0, 20, 0, -0.28 }, Jaw = { 3 }, CheekL = { 0, 0, 0, -0.5 }, EarL = { 0, 0, 62 } }),
	-- Попал: хохочет, запрокинув голову.
	laugh = over(STAND, { Root = { 7, 0, 0, 0, -6 }, Chest = { 5 }, Head = { 18 }, Gaze = { 0.4 }, LidL = { -86 }, BrowL = { 0, 0, -14, 0, 0.22 }, Jaw = { -44 }, CheekL = { 0, 0, 0, -0.1, 0.35 }, EarL = { 0, 0, -14 } }),
}

-- Капля летит от озера к своему кругу. Чем дальше её миг, тем выше дуга.
local function drops(g: G, k: number)
	local t = g.t
	local hide = CFrame.new(g.home.Position - UP * 60)
	for n, name in NAMES do
		local blow = g.live and g.live.blows[n]
		local late = (n - 1) * 0.19
		local drop, pud = hide, hide
		local spots = g.data.spots
		if blow then
			spots[n] = Path.frame((blow.a + blow.b) / 2, blow.x, 0)
		end
		local spot: CFrame? = spots[n]
		if spot and t > SPLASH and t < late + 0.05 then
			-- Вылетают веером с разных мест кольца, а не пучком.
			local a = g.data.lake + CFrame.Angles(0, (n - 3) * 0.62, 0):VectorToWorldSpace((spot.Position - g.data.lake) * Vector3.new(1, 0, 1)).Unit * 27 + UP * 3
			local b = spot.Position + UP * 2.5
			local far = late - SPLASH
			local u = (t - SPLASH) / far
			local tall = 13 + 27 * far + (n % 2) * 5
			local at = a:Lerp(b, math.min(u, 1)) + UP * (4 * tall * u * (1 - u))
			local v = (b - a) / far + UP * (4 * tall * (1 - 2 * u) / far)
			local side = v:Cross(UP)
			-- Хвост тянется за каплей, сама она крутится вокруг полёта.
			drop = CFrame.lookAt(at, at + side, -v) * CFrame.Angles(0, t * 5 + n * 2, 0)
			if u > 1 then
				drop -= UP * ((u - 1) * far * 130)
			end
		end
		if spot and t >= late then
			local x = t - late
			-- Шлёпнулась, вздулась, остыла и впиталась.
			local high = step(x, 0, 0.05) * (1 + 0.5 * math.exp(-x * 9) * math.cos(x * 26)) - step(x, 0.62, 1.25) * 1.3
			pud = spot * CFrame.new(0, high * 2.1 - 1.9, 0) * CFrame.Angles(0, n * 2.3, 0)
			if x < 0.5 then
				pud *= CFrame.new(0, 0.12 * math.sin(x * 40) * math.exp(-x * 5), 0)
			end
		end
		g.fixed["Drop" .. name], g.fixed["Pud" .. name] = drop, pud
	end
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
	-- Дышит: спина ходит вверх и вниз, бока раздаются, ноздри шевелятся, сопка пыхает на выдохе.
	local calm = if t < -4.3 then 1 else 0.6
	local rate = if t < -4.3 then 1.9 else 3
	local breath = math.sin(clock * rate)
	local flying = g.track == "main" and t > -1.35 and t < SPLASH
	if not flying then
		add(g, "Root", 0, 0, 0, 0, breath * 1.3 * calm)
		add(g, "FlankL", 0, 0, 0, -0.1 * breath)
		add(g, "FlankR", 0, 0, 0, 0.1 * breath)
		add(g, "NoseL", 0, 0, 0, -0.07 * breath)
		add(g, "NoseR", 0, 0, 0, 0.07 * breath)
		if breath > 0.86 then
			puff(g, "cone", g.rig:node("Cone") * CFrame.new(0, 1.9 * k, 0), 0.14)
		end
	end
	-- Уши стряхивают искры сами по себе.
	local flick = math.max(0, math.sin(clock * 1.7)) ^ 12 * math.sin(clock * 34) * 26
	add(g, "EarL", 0, 0, flick)
	add(g, "EarR", 0, 0, -flick * 0.6)
	add(g, "Tail", math.sin(clock * 3.3) * 8, math.sin(clock * 5.1) * 26)
	if g.track == "main" then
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
	local high = if x > 0 and x < 0.75 then (math.sin(math.min(x / 0.75, 1) ^ 0.62 * math.pi) * 8.2 * power - 5.4) else -7
	for _, side in { { "WaveL", -1 }, { "WaveR", 1 } } do
		local out = math.clamp(x / 0.75, 0, 1)
		g.fixed[side[1] :: string] = lake * CFrame.new((side[2] :: number) * out * 1.5 * k, math.min(high, 0.7) * k, 0) * CFrame.Angles(0, 0, -(side[2] :: number) * out * 0.42)
	end
	drops(g, k)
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
	main = {
		{ at = -4.95, pose = "sleep" }, { at = -4.75, pose = "stir" }, { at = -4.48, pose = "stir" }, { at = -4.22, pose = "sink" }, { at = -3.84, pose = "rise", ease = "rise" }, { at = -3.56, pose = "settle" },
		{ at = -3.3, pose = "stand", ease = "back" }, { at = -2.95, pose = "stand" }, { at = -2.62, pose = "yawn" }, { at = -2.28, pose = "yawn" }, { at = -2.12, pose = "notice", ease = "fall" }, { at = -1.96, pose = "notice" },
		{ at = -1.78, pose = "grin" }, { at = -1.66, pose = "grin" }, { at = -1.5, pose = "squat" }, { at = -1.38, pose = "squat" }, { at = -1.2, pose = "leap", ease = "line" }, { at = -0.94, pose = "ball", ease = "rise" }, { at = -0.84, pose = "ball" },
		{ at = -0.56, pose = "plunge", ease = "fall" }, { at = -0.12, pose = "plunge" }, { at = 0.14, pose = "peek", ease = "back" }, { at = 0.7, pose = "peek" }, { at = 0.98, pose = "plunge" },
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
		g.data.spots = {}
		g.data.lake = g.home.Position
		for _, name in { "splatA", "splatB" } do
			Giants.cloud(g, name, Vector3.new(9, 2, 9), { tex = "ember", colors = FIRE, size = 3.4, rate = 70, life = 0.6, speed = 30, up = -60, spin = 90, glow = 1 })
		end
		Giants.cloud(g, "burst", Vector3.new(44, 6, 44), { tex = "ember", colors = FIRE, size = 5, rate = 90, life = 1, speed = 60, up = -90, spin = 90, glow = 1 })
		Giants.cloud(g, "steam", Vector3.new(50, 5, 50), { tex = "smoke", colors = STEAM, size = 17, rate = 45, life = 1.2, speed = 20, up = 12, spin = 40, alpha = 0.35, grow = 1.6 })
		Giants.cloud(g, "shed", Vector3.new(34, 24, 34), { tex = "ember", colors = FIRE, size = 2.4, rate = 60, life = 0.7, speed = 36, up = -60, spin = 90, glow = 1 })
		Giants.cloud(g, "cone", Vector3.new(4, 2, 4), { tex = "smoke", colors = STEAM, size = 7, rate = 14, life = 1.5, speed = 12, up = 14, spin = 30, alpha = 0.3, grow = 1.9 })
		Giants.cloud(g, "bubble", Vector3.new(12, 1, 6), { tex = "bubble", colors = FIRE, size = 4, rate = 18, life = 0.8, speed = 5, up = 8, alpha = 0.1, grow = 1.3 })
		Giants.cloud(g, "hit", Vector3.new(14, 3, 22), { tex = "ember", colors = FIRE, size = 4, rate = 70, life = 0.7, speed = 24, up = -40, spin = 90, glow = 1 })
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
			Sound.play("wild", 0.55, 0.7)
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
			Sound.play("roar", 0.62, 0.9)
		end },
		{ at = -2.13, act = function()
			Sound.play("step", 0.9, 1.2)
		end },
		{ at = -1.36, act = function(g: G)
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
			Sound.play(if g.hit then "roar" else "wild", if g.hit then 1 else 0.6, 0.8)
		end },
		{ at = 3.05, act = function(g: G)
			if not g.hit then
				Sound.play("feed", 0.5, 0.7)
			end
		end },
	},
}
return look
