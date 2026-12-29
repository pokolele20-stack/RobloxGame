--!strict
-- Землерой-медведь, второй удар: ворота. Просыпается как в первый раз, ныряет, ход бежит под дорогу, полотно вспухает, и он вылетает прямо на пути саней,
-- лапы вверх. Падает на две лапы в закрытые ряды. Открыт средний ряд: стоит на руках над упряжкой, зад в небе, морда провожает сани у себя под брюхом,
-- потом толкается и пропускает камеру под собой. Открыт крайний: сидит по пояс в яме на закрытых рядах и свешивает морду над проездом.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Strike = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Strike"))
local Fx = require(script.Parent.Parent.Fx)
local Giants = require(script.Parent.Parent.Giants)
local Path = require(script.Parent.Parent.Path)
local Sound = require(script.Parent.Parent.Sound)
local TrackView = require(script.Parent.Parent.TrackView)
local one = require(script.Parent:WaitForChild("pine")) :: any

type G = Giants.Giant
local add, puff, step, over = Giants.add, Giants.puff, Giants.step, Giants.over
local PAWS = 15 -- на столько дальше места удара встают лапы
local RUN = { -1.02, -0.6 } -- когда ход бежит под дорогу
local BURST = -0.54
local SOLE = 6.4 -- запястье над землёй, когда кисть стоит

-- ---------- позы ----------
local HANG: Giants.Pose = {
	Root = { 0, 0, 0, 0, 25 }, Gaze = { 0.5 }, Body = { 6 }, Chest = { 10 }, Neck = { -4 }, Head = { -18 }, Jaw = { -34 }, LidL = { 8 }, BrowL = { 0, 0, -12, 0, 0.25 }, EarL = { 20 },
	ArmL1 = { 128, 0, -46 }, ArmL2 = { 14, 0, -6 }, ArmL3 = { -46 }, ClawL = { 20 }, LegL1 = { -30, 0, -24 }, LegL2 = { -20 }, LegL3 = { -40 }, Tail = { 10 },
}
-- Упор на две лапы: туловище лежит над дорогой, задние лапы в воздухе.
local PLANT: Giants.Pose = {
	Root = { 0, 0, 0, 0, 20 }, Gaze = { 0.4 }, PlantL = { 1 }, Body = { -58 }, Chest = { -6 }, Neck = { 30 }, Head = { 26 }, Jaw = { -30 }, LidL = { 6 }, BrowL = { 0, 0, 14, 0, -0.1 }, EarL = { -30 },
	ArmL1 = { 66, 0, -6 }, ArmL2 = { 4 }, LegL1 = { 40, 0, -34 }, LegL2 = { -30 }, LegL3 = { -30 }, Tail = { 24 }, CheekL = { 0, 0, 0, -0.1, -0.25 }, BellyC = { 0, 0, 0, 0, 0.1, 0.1 },
}
-- Стойка на руках.
local STANDING: Giants.Pose = {
	Root = { 0, 0, 0, 0, 35 }, Gaze = { 0 }, PlantL = { 1 }, Body = { -160 }, Chest = { -10 }, Neck = { -4 }, Head = { -6 }, Jaw = { -16 }, LidL = { -4 }, EarL = { 20 }, Hat = { 8 },
	ArmL1 = { 170, 0, -10 }, LegL1 = { 10, 0, -40 }, LegL2 = { -20 }, LegL3 = { -20 }, Tail = { 20 },
}
local SIT = -3 -- по пояс в яме

local poses: { [string]: Giants.Pose } = table.clone(one.poses)
for name, pose in {
	hang = HANG,
	apex = over(HANG, { Root = { 0, 0, 0, 0, 29 }, Body = { -4 }, Chest = { 12 }, ArmL1 = { 146, 0, -34 }, ArmL3 = { -58 }, EarL = { -10 }, Head = { -24 } }),
	plant = PLANT,
	squash = over(PLANT, { Root = { 0, 0, 0, 0, 17.5 }, Body = { -64 }, Neck = { 22 }, Head = { 18 }, LidL = { -60 } }),
	-- Сани под ним: тянется на лапах вверх, зад взлетает, глаза вниз.
	bow = over(PLANT, { Root = { 0, 0, 0, 0, 22 }, Body = { -70 }, Chest = { -8 }, Neck = { 34 }, Head = { 20 }, Jaw = { -14 }, LidL = { 10 }, BrowL = { 0, 0, -14, 0, 0.3 }, LegL1 = { 20, 0, -40 }, ArmL1 = { 76, 0, -6 }, EarL = { 30 } }),
	-- Оттолкнулся: летит вверх, лапы поджимает.
	vault = over(PLANT, { Root = { 0, 0, 0, 0, 74 }, PlantL = { 0 }, Gaze = { 0 }, Body = { -70 }, Chest = { 0 }, Neck = { 10 }, Head = { 20 }, ArmL1 = { 30, 0, -40 }, ArmL2 = { 30 }, ArmL3 = { -30 }, LegL1 = { -10, 0, -30 } }),
	-- Сидит в яме на закрытых рядах.
	lift = over(HANG, { Root = { 0, 0, 0, 0, 7 } }),
	poise = over(HANG, { Root = { 0, 0, 0, 0, 10 }, Body = { 2 }, Chest = { 14 }, ArmL1 = { 146, 0, -34 }, ArmL3 = { -58 }, Head = { -24 } }),
	sit = { Root = { 0, 0, 0, 0, SIT }, Gaze = { 1 }, PlantL = { 1 }, Body = { 2 }, Chest = { -6 }, Neck = { 6 }, Head = { 10 }, Jaw = { -30 }, LidL = { 6 }, BrowL = { 0, 0, 14, 0, -0.1 }, EarL = { -20 }, ArmL1 = { 14, 0, 8 } },
	sag = { Root = { 0, 0, 0, 0, SIT - 3 }, Gaze = { 0.8 }, PlantL = { 1 }, Body = { -4 }, Chest = { -10 }, Neck = { 0 }, Head = { 4 }, Jaw = { -10 }, LidL = { -60 }, EarL = { -30 }, ArmL1 = { 16, 0, 8 }, CheekL = { 0, 0, 0, -0.1, -0.25 } },
	-- Впереди, промахнулся: выскочил вверх ногами, спиной к саням, и смотрит на них у себя из-под брюха.
	flip = STANDING,
	gasp = over(STANDING, { Root = { 0, 0, 0, 0, 38 }, Neck = { 6 }, Head = { 10 }, Jaw = { -44 }, LidL = { 12 }, BrowL = { 0, 0, -14, 0, 0.34 }, EarL = { -40 }, LegL1 = { 30, 0, -56 }, LegL2 = { -10 } }),
	tilt = over(STANDING, { Root = { 0, 0, 14, 0, 34 }, Body = { -150, 0, 10 }, Jaw = { -30 }, LidL = { 12 }, LegL1 = { -20, 0, -60 }, LegR1 = { 40, 0, 20 } }),
	flop = over(STANDING, { Root = { 0, 0, 40, 6, -30 }, PlantL = { 0 }, Body = { -110, 0, 30 }, LidL = { -78 }, ArmL1 = { 100, 0, -50 } }),
	-- Попал: бьёт по земле обеими лапами по очереди.
	roar = over(one.kin.bust, { Root = { 0, 0, 0, 0, -6 }, Body = { 14 }, Chest = { 12 }, Neck = { 10 }, Head = { 6 }, Hat = { 12 }, Jaw = { -40 }, LidL = { -58 }, BrowL = { 0, 0, -14, 0, 0.25 }, CheekL = { 0, 0, 0, -0.15, 0.2 }, ArmL1 = { 44, 0, -10 }, ArmL2 = { 30 }, ArmL3 = { -30 } }),
} :: { [string]: Giants.Pose } do
	poses[name] = pose
end

-- До принюхивания всё как в первый раз, дальше быстрее: на прыжок в нору времени меньше.
local function track(list: { Giants.Key }): { Giants.Key }
	local out: { Giants.Key } = {}
	for _, key in one.main do
		if key.at < -1.8 then
			table.insert(out, key)
		end
	end
	for _, key in {
		{ at = -1.7, pose = "notice" }, { at = -1.4, pose = "leap" }, { at = -1.27, pose = "plunge", ease = "line" }, { at = -1.15, pose = "kick", ease = "rise" }, { at = -1.0, pose = "kick" },
		{ at = -0.9, pose = "gulp", ease = "fall" }, { at = -0.88, pose = "under" }, { at = BURST - 0.05, pose = "under" },
	} :: { Giants.Key } do
		table.insert(out, key)
	end
	return table.move(list, 1, #list, #out + 1, out)
end
local OVER = track({ { at = -0.36, pose = "hang", ease = "rise" }, { at = -0.2, pose = "apex" }, { at = 0, pose = "plant", ease = "fall" }, { at = 0.07, pose = "squash", ease = "rise" }, { at = 0.24, pose = "plant", ease = "back" } })
local BESIDE = track({ { at = -0.36, pose = "lift", ease = "rise" }, { at = -0.2, pose = "poise" }, { at = 0, pose = "sit", ease = "fall" }, { at = 0.07, pose = "sag", ease = "rise" }, { at = 0.26, pose = "sit", ease = "back" } })

-- Поза поверх нынешней с весом w.
local function mix(g: G, name: string, w: number)
	if w > 0 then
		local to, now = g.dense[name], g.now
		for i = 1, #now do
			now[i] += (to[i] - now[i]) * w
		end
	end
end

-- Где медведь: 0 у себя, 1 на дороге, 4 на обочине впереди.
local function stage(g: G): number
	return if g.track == "hit" or g.track == "miss" then 4 elseif g.track == "pass" or g.t < -0.86 or not g.live and not g.data.stage then 0 else 1
end

local function frame(g: G, dt: number)
	local t, data = g.t, g.data
	local clock = (data.clock or 0) + dt
	data.clock = clock
	local base = g.spot.d + g.look.d
	local paws, back, mid = data.paws, data.back, data.mid
	local ahead = paws - g.ride.d -- сколько саням до лап
	local now = stage(g)
	if now ~= data.stage then
		data.stage = now
		g.was, g.speed = Vector3.zero, Vector3.zero
		if now == 4 then
			data.far = g.ride.d + g.ride.v * math.clamp(1.75 - (g.ride.v - 100) * 0.002, 1.05, 1.75) + 14
			TrackView.sweep(data.far - 34, data.far + 34, 62, 34, Vector3.new(-20, 0, 0))
		end
	end
	if now == 1 and data.free == 0 then
		-- Дальше его ведут сани: под брюхом он провожает их взглядом, а перед камерой толкается вверх.
		mix(g, "bow", step(-ahead, -8, 24))
		mix(g, "vault", step(math.max(data.cam or 0, g.ride.d - 58) - paws, -36, -8))
	end
	local breath = math.sin(clock * 2.4)
	add(g, "BellyC", 0, 0, 0, 0, 0.04 * breath, -0.1 * breath)
	add(g, "Chest", 0.8 * breath)
	add(g, "Head", -0.7 * math.sin(clock * 2.4 - 0.7))
	if now == 0 then
		if g.track == "main" then
			one.kin.life(g, t + 0.36 * step(t, -1.85, -1.4), clock)
		end
	elseif now == 1 then
		add(g, "Root", 0, 60, 0, mid - g.look.x, 0, back - base)
		if data.free == 0 then
			local kick = math.sin(clock * 15) -- болтает задними лапами, держит равновесие
			add(g, "LegL1", 20 * kick)
			add(g, "LegR1", -20 * kick)
			add(g, "Body", 0, 2 * kick, 2 * kick)
		else
			-- Свешивается над открытым рядом, а перед камерой отшатывается.
			local lean = math.sign(data.free) * step(t, 0.06, 0.26) * (1 - 1.5 * step(-ahead, 16, 46))
			add(g, "Body", 0, 0, 7 * lean)
			add(g, "Chest", 0, 0, 14 * lean)
			add(g, "Neck", 0, 0, 14 * lean)
			add(g, "Head", 0, 0, 8 * lean)
		end
	else
		local miss = g.track == "miss" -- в стойке на руках он спиной к саням
		add(g, "Root", 0, if miss then -150 else 24, 0, 60 - g.look.x, 0, data.far - base)
		if miss and g.since < 2.2 then
			local a = math.sin(g.since * 14)
			add(g, "LegL1", 22 * a)
			add(g, "LegR1", -22 * a)
			add(g, "Root", 0, 0, 3 * math.sin(g.since * 7))
		elseif not miss and g.since > 0.6 and g.since < 2.3 then
			-- Барабанит по земле лапами по очереди.
			local a = math.sin(g.since * 19)
			add(g, "PlantL", -math.max(0, a))
			add(g, "PlantR", -math.max(0, -a))
			add(g, "Chest", 0, 0, 5 * a)
			add(g, "Jaw", 9 * math.sin(g.since * 25))
			add(g, "Head", 5 * math.sin(g.since * 25))
		end
	end

	-- Лапы: каждая в своём закрытом ряду.
	for i, x in data.rows do
		if now == 1 then
			g.foot[i] = Path.frame(paws, x, SOLE).Position
		elseif now == 4 and g.track == "miss" then
			g.foot[i] = (Path.frame(data.far, 60, SOLE + 1) * CFrame.Angles(0, math.rad(-30), 0) * CFrame.new(if i == 1 then -17 else 17, 0, 0)).Position
		end
	end

	-- Земля: ход, бугры в закрытых рядах и там, где он вылетит, потом воронки вокруг лап.
	local hidden = CFrame.new(g.home.Position - Vector3.new(0, 60, 0))
	for _, name in { "HumpA", "HumpB", "HumpC", "HumpD", "MoundA", "MoundB", "MoundC", "RimA", "RimB", "RimC" } do
		g.fixed[name] = hidden
	end
	local rise = math.clamp((t + 3.5) / 0.2, 0, 1)
	g.fixed.Mound = if now == 4
		then Path.frame(data.far, 60, -9.4 + 7.4 * math.clamp((g.since - 0.12) / 0.16, 0, 1) - 6 * math.clamp((g.since - 2.4) / 0.6, 0, 1))
		else g.home * CFrame.new(0, 1.6 * rise - math.clamp((t + 3.2) / 0.3, 0, 1), 0)
	if g.track == "main" and g.live and t > RUN[1] and t < RUN[2] + 0.16 then
		one.kin.hump(g, 1, RUN, clock)
	end
	if g.live and now ~= 0 or t > -1 and g.track == "main" and g.live then
		for i, letter in { "A", "B" } do
			local x = data.rows[i]
			if t < 0 then
				local grow = step(t, -0.85, -0.45)
				g.fixed["Mound" .. letter] = Path.frame(paws, x, -7.4 + 4.6 * grow - 8 * one.kin.under(g, x, paws, 10) + math.sin(clock * 41 + i * 2) * 0.5 * grow)
			else
				g.fixed["Rim" .. letter] = Path.frame(paws, x + 2 * math.sign(x - mid), -8 + 5 * math.min(1, t / 0.06) - 4 * step(t, 2, 3))
			end
		end
		if t < BURST then
			local grow = step(t, -0.74, BURST)
			g.fixed.MoundC = Path.frame(back, mid, -7.4 + 8 * grow * grow)
		elseif data.free ~= 0 then
			g.fixed.RimC = Path.frame(back, mid, -8 + 8 * math.min(1, (t - BURST) / 0.08) - 7 * step(t, 2, 3))
		end
	end

	-- Кто едет в закрытый ряд, того вал выталкивает в открытый: лапа не падает на упряжку.
	local low, high = -99, 99
	if now == 1 and ahead > -50 then
		local power = 40 * (1 - step(t, -0.4, -0.08) * math.clamp((60 - ahead) / 10, 0, 1) * math.clamp((50 + ahead) / 10, 0, 1))
		local room = if data.free == 0 then 5 else 0
		low, high = if data.free < 0 then -99 else data.free - room - power, if data.free > 0 then 99 else data.free + room + power
	end
	Giants.squeeze(g, dt, low, high)

	if now == 4 and g.since > 0.14 and not data.up then
		data.up = true
		puff(g, "burst", Path.frame(data.far, 60, 0), 0.2)
		puff(g, "clods", Path.frame(data.far, 60, 3), 0.15)
		Sound.play("smash", 0.6, 0.7)
	end
end

local cues: { any } = {}
for _, cue in one.cues do
	if cue.at < -1.7 then
		table.insert(cues, cue)
	end
end
for _, cue in {
	{ at = -1.25, act = function(g: G)
		puff(g, "burst", g.home * CFrame.new(0, 2, 0), 0.3)
		puff(g, "clods", g.home * CFrame.new(0, 4, 0), 0.3)
		Sound.play("land", 0.5, 1.2)
		Fx.shake(1.5)
	end },
	{ at = -0.84, act = function(g: G)
		TrackView.sweep(g.data.back - 24, g.data.back + 16, 34, 8, Vector3.new(-20, 0, 0)) -- ход проходит под бортиком: вал падает
		Sound.play("step", 0.5, 1.6)
	end },
	{ at = BURST, act = function(g: G)
		local at = Path.frame(g.data.back, g.data.mid, 1)
		puff(g, "burst", at, 0.12)
		puff(g, "clods", at, 0.2)
		Fx.smash(at * CFrame.new(0, 4, 0), Vector3.zero)
		Fx.shake(2.5)
		Sound.play("smash", 0.6, 1.2)
		Sound.voice("giant_mole", "roar", nil, 0.8)
	end },
	{ at = -0.01, act = function(g: G)
		for i, x in g.data.rows do
			puff(g, if i == 1 then "pop" else "slam", Path.frame(g.data.paws, x, 1), 0.14)
			Fx.smash(Path.frame(g.data.paws, x, 2), Vector3.zero)
		end
		Giants.shake(g.data.paws, 0, 60, 1)
		Sound.play("crash", 0.8, 1)
		Sound.play("land", 0.6, 1.2)
		Fx.shake(5)
	end },
} :: { any } do
	table.insert(cues, cue)
end

local look: Giants.Look = {
	id = one.id, height = one.height, x = one.x, d = one.d, yaw = one.yaw, reach = 0, sole = one.sole,
	poses = poses, main = OVER, pass = one.pass, soft = one.soft, feet = one.feet, gaze = one.gaze, gone = one.gone, frame = frame, cues = cues,
	-- Впереди он покажется, когда камера его миновала.
	turn = function(g: G): number
		return if g.ride.d > g.data.back + (if g.data.free == 0 then 40 else 66) then -1 else 2.2
	end,
	miss = {
		{ at = 0, pose = "gone" }, { at = 0.14, pose = "gone" }, { at = 0.42, pose = "flip", ease = "back" }, { at = 0.72, pose = "flip" }, { at = 0.88, pose = "gasp", ease = "back" }, { at = 1.4, pose = "gasp" },
		{ at = 1.75, pose = "tilt" }, { at = 2.15, pose = "flop", ease = "fall" }, { at = 2.3, pose = "gone", ease = "fall" },
	},
	hit = {
		{ at = 0, pose = "gone" }, { at = 0.14, pose = "gone" }, { at = 0.4, pose = "out", ease = "rise" }, { at = 0.64, pose = "roar", ease = "back" }, { at = 2.2, pose = "roar" },
		{ at = 2.5, pose = "sink" }, { at = 2.9, pose = "gone", ease = "fall" },
	},
	build = function(g: G)
		one.build(g)
		Giants.cloud(g, "slam", Vector3.new(15, 3, 15), { tex = "smoke", colors = { "B07A54", "7A4A34" }, size = 9, rate = 120, life = 0.7, speed = 24, up = -20, spin = 60, alpha = 0.12, grow = 1.4 })
		-- Открытый ряд тот, где Strike ничего не держит.
		local free, data = 0, g.data
		for _, blow in Strike.new(g.spot, g.pace).blows do
			free -= blow.x
		end
		data.free, data.mid = free, -free * 0.8
		data.paws, data.back = g.spot.d + PAWS, g.spot.d + PAWS + (if free == 0 then 19 else 12)
		-- Он лицом к саням: левая лапа у него справа по дороге.
		data.rows = if free == 0 then { 19, -19 } elseif free > 0 then { -3, -21 } else { 21, 3 }
		data.spots = { { x = data.mid, d = data.back } } -- сюда бежит ход
		if free ~= 0 then
			g.look = table.clone(g.look)
			g.look.main = BESIDE
		end
	end,
	camera = function(g: G, pos: any, look: any)
		local data = g.data
		data.cam = g.ride.d + pos.d
		-- Проходит между лапами, под подбородком: заранее опускается и держится над упряжкой.
		local far = data.back + 14 - g.ride.d - pos.d
		local near = step(-far, -170, -105) * (1 - step(-far, 0, 40)) * step(g.t, -0.5, 0)
		pos.x += (data.free * 0.95 - pos.x) * near
		look.x += (data.free * 0.9 - look.x) * near * 0.6
		pos.y += (19 - pos.y) * near
		look.y += 8 * near
	end,
}
return look
