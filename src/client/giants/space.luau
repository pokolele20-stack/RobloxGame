--!strict
-- Звёздный кит, космос. Влетает сбоку впереди упряжки, встаёт столбом, крутит пируэт и летит спиной вперёд рядом с санями.
-- Загибает хвост перед собой, набирает полное горло, замирает и шлёпает лопастью по половине дороги. Другая половина становится невесомой.
-- Он висит в воздухе, поэтому держится рядом при любой скорости и останавливается у своего места только к самому удару.
-- Позы написаны для правой стороны. Бьёт по левой половине: встаёт слева, всё зеркально.
local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local Strike = require(Shared:WaitForChild("Strike"))
local Alive = require(script.Parent.Parent.Alive)
local Fx = require(script.Parent.Parent.Fx)
local Giants = require(script.Parent.Parent.Giants)
local Path = require(script.Parent.Parent.Path)
local TrackView = require(script.Parent.Parent.TrackView)
local Sound = require(script.Parent.Parent.Sound)

type G = Giants.Giant
type Pose = Giants.Pose
local add, puff = Giants.add, Giants.puff

local function clone(base: Pose, more: Pose): Pose
	local out = table.clone(base)
	for name, v in more do
		out[name] = v
	end
	return out
end
local function smooth(t: number, a: number, b: number): number
	local u = math.clamp((t - a) / (b - a), 0, 1)
	return u * u * (3 - 2 * u)
end

-- Сидит в воздухе: тело столбом, морда вперёд и вниз, хвост загнут перед собой.
local SIT: Pose = {
	Body = { 88 }, Chest = { -6 }, Head = { -72 }, Tail1 = { 40 }, Tail2 = { 36 }, Tail3 = { 22 }, Tail4 = { 8 }, FlukeL1 = { 0, 0, 0 }, Gaze = { 1 }, LidL = { -10 }, FinL1 = { 0, 30, 16 }, FinL2 = { 0, 14, 12 }, FinL3 = { 0, 10, 10 },
}
local poses: { [string]: Pose } = {
	swim = { Body = { 0 }, Head = { -4 }, LidL = { -16 }, FinL1 = { 0, -6, 4 }, Gaze = { 0 } },
	-- Нос вверх, хвост тянется следом, ласты прижаты.
	climb = { Body = { 52 }, Chest = { 10 }, Head = { 8 }, Tail1 = { 8 }, Tail2 = { 4 }, Tail3 = { -8 }, Tail4 = { -12 }, FinL1 = { 0, 44, -14 }, FinL2 = { 0, 16, -8 }, FinL3 = { 0, 12, -6 }, LidL = { 8 }, Gaze = { 0 } },
	-- Пируэт: ласты врозь, глаза закрыты от удовольствия.
	spin = { Body = { 96 }, Chest = { 4 }, Head = { -22 }, Tail1 = { 24 }, Tail2 = { 24 }, Tail3 = { 22 }, Tail4 = { 20 }, FinL1 = { 0, -26, 6 }, FinL2 = { 0, -12, 4 }, FinL3 = { 0, -10, 0 }, LidL = { -78 }, FlukeL1 = { 14 }, Gaze = { 0 } },
	sit = clone(SIT, {}),
	-- Нашёл сани: голова набок, брови вверх.
	notice = clone(SIT, { Chest = { -10 }, Head = { -76, 0, 10 }, LidL = { 6 }, BrowL = { 0, 0, -8, 0, 0, 0.3 }, FinL1 = { 0, 20, 34 }, FinL2 = { 0, 20, 22 }, Tail4 = { 22 }, FlukeL1 = { -10 } }),
	-- Замах: горло мешком, хвост поднимается перед грудью, ласты уходят назад.
	wind = clone(SIT, {
		Body = { 97 }, Chest = { 4 }, Head = { -84 }, Pouch = { 0, 0, 0, 0, -1.0, -0.5 }, BellyC = { 0, 0, 0, 0, -0.35, 0 }, Tail1 = { 34 }, Tail2 = { 36 }, Tail3 = { 36 }, Tail4 = { 28 }, FlukeL1 = { 16 }, LidL = { 10 }, BrowL = { 0, 0, -10, 0, 0, 0.35 },
		FinL1 = { 0, -22, 26 }, FinL2 = { 0, -10, 18 }, FinL3 = { 0, -10, 12 },
	}),
	peak = clone(SIT, {
		Body = { 102 }, Chest = { 8 }, Head = { -90 }, Pouch = { 0, 0, 0, 0, -1.35, -0.7 }, BellyC = { 0, 0, 0, 0, -0.5, 0 }, Tail1 = { 36 }, Tail2 = { 40 }, Tail3 = { 42 }, Tail4 = { 36 }, FlukeL1 = { 26 }, LidL = { 14 }, BrowL = { 0, 0, -14, 0, 0, 0.45 },
		FinL1 = { 0, -32, 34 }, FinL2 = { 0, -14, 22 }, FinL3 = { 0, -12, 14 },
	}),
	-- Корень хвоста уже пошёл вниз, лопасть ещё наверху: хлыст.
	lash = clone(SIT, {
		Body = { 84 }, Chest = { -8 }, Head = { -72 }, Pouch = { 0, 0, 0, 0, -0.7, -0.3 }, Tail1 = { 36 }, Tail2 = { 34 }, Tail3 = { 44 }, Tail4 = { 48 }, FlukeL1 = { 40 }, LidL = { -50 }, BrowL = { 0, 0, 14, 0, 0, -0.1 }, FinL1 = { 0, 20, 10 }, FinL2 = { 0, 10, 4 },
	}),
	slap = clone(SIT, {
		Body = { 74 }, Chest = { -14 }, Head = { -50 }, Tail1 = { 62 }, Tail2 = { 28 }, Tail3 = { 8 }, Tail4 = { 2 }, FlukeL1 = { -16 }, FlukeL2 = { -12 }, LidL = { -72 }, BrowL = { 0, 0, 16, 0, 0, -0.15 }, FinL1 = { 0, 52, -22 }, FinL2 = { 0, 22, -16 }, FinL3 = { 0, 14, -12 },
	}),
	press = clone(SIT, {
		Body = { 72 }, Chest = { -16 }, Head = { -50 }, Tail1 = { 64 }, Tail2 = { 28 }, Tail3 = { 8 }, Tail4 = { 2 }, FlukeL1 = { 4 }, FlukeL2 = { 6 }, LidL = { -40 }, FinL1 = { 0, 66, -34 }, FinL2 = { 0, 26, -20 }, FinL3 = { 0, 16, -12 },
	}),
	-- Подкинул: хвост взлетает вслед за санями, глаза круглые.
	toss = clone(SIT, {
		Body = { 90 }, Chest = { 2 }, Head = { -70 }, Tail1 = { 34 }, Tail2 = { 40 }, Tail3 = { 44 }, Tail4 = { 40 }, FlukeL1 = { 30 }, Jaw = { -10 }, LidL = { 12 }, BrowL = { 0, 0, -14, 0, 0, 0.4 }, FinL1 = { 0, -10, 24 }, FinL2 = { 0, -4, 16 }, FinL3 = { 0, -6, 10 },
	}),
	-- Никого: разводит ластами, смотрит то на хвост, то вслед.
	puzzled = clone(SIT, { Head = { -74, 0, -14 }, Jaw = { -14 }, LidL = { 12 }, BrowL = { 0, 0, -14, 0, 0, 0.4 }, FinL1 = { 0, 6, 46 }, FinL2 = { 0, 6, 30 }, FinL3 = { 0, 4, 20 }, Tail4 = { 26 }, FlukeL1 = { -14 } }),
	-- Попал: смеётся всем животом, ласты к груди.
	laugh = clone(SIT, { Body = { 94 }, Head = { -64 }, Jaw = { -24 }, LidL = { -66 }, BrowL = { 0, 0, -12, 0, 0, 0.3 }, FinL1 = { 0, 64, -34 }, FinL2 = { 0, 34, -20 }, FinL3 = { 0, 20, -10 }, Tail1 = { 30 }, Tail2 = { 30 }, Tail3 = { 26 }, Tail4 = { 20 } }),
	flip = { Body = { 40 }, Head = { 10 }, Tail1 = { -10 }, Tail2 = { -12 }, Tail3 = { -12 }, FinL1 = { 0, 40, -20 }, LidL = { -20 }, Gaze = { 0 } },
}

-- ---------- где он ----------
local START = -4.9
local HOVER, HIGH = 6.2, 36 -- середина тела от корня в единицах лепки и её высота, когда он сидит у дороги
-- Вдоль дороги: влетает сбоку, впереди саней, и держится перед ними. Когда сани подъезжают к месту удара, он уже не отступает.
-- Место берётся от самих саней: разогнались или споткнулись, он летит с ними и не замирает.
local function along(g: G, t: number, v: number): number
	local keep = math.max(172, v * 0.6)
	local u = math.clamp((t - START) / 2.1, 0, 1)
	local a = g.s.d + 96 + (keep - 96) * u * u * (3 - 2 * u)
	local b = g.spot.d + g.look.d
	local soft = math.max(24, v * 0.15)
	return -soft * math.log(math.exp(math.clamp(-(a - b) / soft, -60, 60)) + 1) + b + (if a - b < -58 * soft then a - b + 60 * soft else 0)
end
-- Вбок: из-за края кадра со своей стороны, чуть заходит над дорогу. Второе число: куда при этом повёрнут нос, градусы к дороге.
local function aside(t: number): (number, number)
	local u = math.clamp((t - START) / 1.9, 0, 1)
	return 9 + 300 * (1 - u) ^ 2.2, 62 * (1 - u) ^ 1.1
end

local AWAY: { Giants.Key } = { { at = 1.75, pose = "flip" }, { at = 2.4, pose = "swim" }, { at = 6, pose = "swim" } }
-- sooner: насколько раньше разворачивается.
local function after(list: { Giants.Key }, sooner: number?): { Giants.Key }
	for _, key in AWAY do
		table.insert(list, { at = key.at - (sooner or 0), pose = key.pose })
	end
	return list
end

local LIFT = Color3.fromHex("9CFFEF")
local RAD = math.pi / 180
-- Куда он опустится, там пусто. Дорога впереди строится по кускам, поэтому место готовится дважды.
local function room(g: G)
	local at = g.spot.d + g.look.d
	TrackView.clearing(at - 62, at + 62, g.side * 66, 42)
end
local HIDE = Vector3.new(0, -300, 0)
local look: Giants.Look = {
	id = "giant_whale", height = 49, x = 62, d = 53, yaw = 40, reach = 0,
	far = 2600, wake = 4.9,
	side = function(spot: Strike.Spot): number
		return if spot.dice[1] < 0.5 then -1 else 1
	end,
	turn = function(g: G): number
		return if g.hit then 0.1 else 0.42 -- подкинул и сразу убирает хвост с дороги
	end,
	poses = poses,
	main = {
		{ at = START, pose = "swim" }, { at = -3.2, pose = "swim" }, { at = -2.6, pose = "climb" }, { at = -2.1, pose = "spin" }, { at = -1.9, pose = "spin" }, { at = -1.5, pose = "sit", ease = "rise" }, { at = -1.25, pose = "notice", ease = "back" }, { at = -1.08, pose = "notice" },
		{ at = -0.46, pose = "wind" }, { at = -0.3, pose = "peak", ease = "rise" }, { at = -0.13, pose = "peak" }, { at = -0.055, pose = "lash", ease = "fall" }, { at = 0, pose = "slap" }, { at = 0.16, pose = "press" }, { at = 0.34, pose = "press" }, { at = 0.55, pose = "press" }, { at = 0.8, pose = "sit" },
	},
	miss = after({ { at = 0.3, pose = "puzzled", ease = "back" }, { at = 1.2, pose = "puzzled" } }),
	hit = after({ { at = 0.2, pose = "toss", ease = "rise" }, { at = 0.5, pose = "laugh", ease = "back" }, { at = 0.7, pose = "laugh" } }, 0.8),
	pass = { { at = 0.4, pose = "notice", ease = "back" }, { at = 1.6, pose = "notice" }, { at = 2.3, pose = "flip" }, { at = 3, pose = "swim" }, { at = 8, pose = "swim" } },
	soft = {
		FinL2 = { 11, 0.3, 0.02 }, FinR2 = { 11, 0.3, 0.02 }, FinL3 = { 9, 0.26, 0.03 }, FinR3 = { 9, 0.26, 0.03 }, Pouch = { 17, 0.22, 0.01 }, BellyC = { 13, 0.2, 0.01 }, BrowL = { 22, 0.35 }, BrowR = { 22, 0.35 }, FlukeL2 = { 20, 0.3, 0.02 }, FlukeR2 = { 20, 0.3, 0.02 },
	},
	feet = {},
	gaze = { neck = "", head = "", -- тело стоит столбом: голову поворачивает frame вокруг отвеса
		 eyes = { "EyeL", "EyeR" }, lids = { "LidL", "LidR" }, up = 13 },
	build = function(g: G)
		Giants.cloud(g, "trail", Vector3.new(60, 16, 60), { tex = "star", colors = { "FFE066", "93F2E4", "FFFFFF" }, size = 3.4, rate = 46, life = 1.5, speed = 5, up = -5, spin = 90, glow = 1 })
		Giants.cloud(g, "burst", Vector3.new(26, 3, 34), { tex = "star", colors = { "FFFFFF", "FFE066", "E9B8FF" }, size = 4.4, rate = 130, life = 0.85, speed = 34, up = 38, spin = 200, glow = 1 })
		Giants.cloud(g, "dust", Vector3.new(30, 3, 38), { tex = "smoke", colors = { "E9B8FF", "8C6BE0" }, size = 13, rate = 60, life = 0.8, speed = 26, up = 12, spin = 60, alpha = 0.4, grow = 1.7 })
		Giants.cloud(g, "float", Vector3.new(28, 2, 60), { tex = "bubble", colors = { "C8FFF6", "FFFFFF" }, size = 3.2, rate = 40, life = 1.1, speed = 4, up = 26, glow = 1 })
		Giants.cloud(g, "hit", Vector3.new(14, 4, 18), { tex = "star", colors = { "FFFFFF", "E9B8FF" }, size = 4, rate = 80, life = 0.7, speed = 26, up = 14, spin = 160, glow = 1 })
	end,
	frame = function(g: G, dt: number)
		local d: any = g.data
		-- До удара часы идут от расстояния: сани разогнались, и время скачет. Здесь оно догоняет плавно.
		local t = (d.time or g.t - dt) + dt
		t = if g.t > -0.4 then g.t else t + (g.t - t) * (if g.t > -1 then 0.35 else 0.1)
		d.time = t
		local k, side = g.rig.scale, g.side
		local s = g.s
		local clock = (d.clock or 0) + dt
		d.clock = clock
		d.v = d.v or math.max(s.v, s.stats.cruise * 0.9)
		local i = g.slot.Root
		local o = g.now
		-- Полёт: над дорогой, вверх, в сторону, вниз на своё место.
		local at = along(g, t, d.v) - g.spot.d - g.look.d
		local out = smooth(t, -3.35, -2.0)
		local x, nose = aside(t)
		x += (g.look.x - 9) * out
		x -= 13 * smooth(t, -0.2, 0) * (1 - smooth(t, 0.14, 0.42))
		at += 70 * smooth(t, -3.3, -2.5) * (1 - smooth(t, -1.9, -1.1))
		local y = 64 + 7 * math.sin(math.pi * math.clamp((t + 3.2) / 1.9, 0, 1)) ^ 2 + (HIGH - 64) * smooth(t, -2.25, -1.4)
		local turn = -230 * smooth(t, -2.95, -1.55) + 360 + nose -- пируэт длинной стороной
		-- Замах уводит его назад, с ударом он подаётся вперёд.
		at += 34 * smooth(t, -1.2, -0.5) * (1 - smooth(t, -0.2, 0))
		-- Замах поднимает его, удар тянет вниз.
		y += 5 * smooth(t, -1.05, -0.3) * (1 - smooth(t, -0.12, 0)) - 3 * smooth(t, -0.12, 0) * (1 - smooth(t, 0.3, 0.7))
		local idle = 1 - smooth(t, -0.9, -0.4) * (1 - smooth(t, 0.4, 0.9))
		y += 2.2 * math.sin(clock * 1.9) * idle
		if g.track == "hit" then
			-- Подкинул и взмыл вместе с хвостом: снова летит спиной вперёд перед санями и смеётся сбоку, дорогу не заслоняет.
			local w = smooth(g.since, 0, 0.42)
			at += math.max(0, g.ride.d + 118 - g.spot.d - g.look.d - at) * w
			x += 28 * w
			y += 13 * w + 9 * math.sin(math.pi * math.clamp(g.since / 0.6, 0, 1))
		end
		local gone = if g.track == "main" then 0 else math.max(0, g.since - (if g.track == "pass" then 1.7 elseif g.track == "hit" then 0.5 else 1.35))
		if gone > 0 then
			-- Уходит: через спину и вверх, в сторону от дороги.
			local u = gone * gone
			y += 30 * u
			x += 26 * u
			at += 60 * u
			turn += 150 * smooth(gone, 0, 0.9)
		end
		o[i + 1], o[i + 3] = 0, 0
		o[i + 2] = side * (turn - 90 - g.look.yaw)
		o[i + 4], o[i + 5], o[i + 6] = side * (x - g.look.x), y - HOVER * k, at
		-- Голова поворачивается к саням вокруг отвеса, а не вокруг собственной шеи.
		local h, w = g.slot.Head, math.clamp(o[g.slot.Gaze + 1], 0, 1)
		if d.track ~= g.track and d.raw then
			-- Реакция начинается с позы, а не с уже повёрнутой головы.
			for n = 1, 3 do
				g.from[h + n], o[h + n] = d.raw[n], d.raw[n]
			end
		end
		d.track, d.raw = g.track, { o[h + 1], o[h + 2], o[h + 3] }
		if w > 0 then
			local a, b, c = (CFrame.Angles(0, 0, -g.yaw * 0.85 * w * RAD) * CFrame.Angles((o[h + 1] + g.pitch * 0.4 * w) * RAD, 0, 0) * CFrame.Angles(0, o[h + 2] * RAD, 0) * CFrame.Angles(0, 0, o[h + 3] * RAD)):ToEulerAnglesYXZ()
			o[h + 1], o[h + 2], o[h + 3] = a / RAD, b / RAD, c / RAD
		end
		-- Плывёт: волна от груди к лопасти, ласты гребут медленно.
		local swim = math.clamp((1 - smooth(t, -2.9, -2.2)) + (if gone > 0 then smooth(gone, 0.2, 0.7) else 0), 0, 1)
		if swim > 0 then
			local w = clock * 5.2
			add(g, "Chest", 3 * math.sin(w) * swim)
			add(g, "Body", -4 * math.sin(w - 0.5) * swim)
			for n, name in { "Tail1", "Tail2", "Tail3", "Tail4" } do
				add(g, name, (5 + 3.5 * n) * math.sin(w - 0.6 - n * 0.62) * swim)
			end
			for _, name in { "FlukeL1", "FlukeR1" } do
				add(g, name, 20 * math.sin(w - 3.8) * swim)
			end
			for n = 1, 3 do
				local a = (10 + 5 * n) * math.sin(w * 0.5 - n * 0.5) * swim
				add(g, "FinL" .. n, 0, 0, a)
				add(g, "FinR" .. n, 0, 0, -a)
			end
		end
		-- Крен в повороте.
		add(g, "Body", 0, 0, -16 * side * math.sin(math.pi * math.clamp((t + 3.3) / 1.3, 0, 1)))
		-- Висит: дышит горлом и животом, хвост покачивается, ласты подгребают.
		local calm = (1 - swim) * idle
		add(g, "Pouch", 0, 0, 0, 0, -0.12 * math.sin(clock * 2.4) * calm)
		add(g, "BellyC", 0, 0, 0, 0, -0.12 * math.sin(clock * 2.4 - 0.7) * calm)
		for n, name in { "Tail2", "Tail3", "Tail4" } do
			add(g, name, 4 * math.sin(clock * 2.1 - n * 0.7) * calm, 3 * math.sin(clock * 1.3 - n * 0.6) * calm)
		end
		for n = 1, 3 do
			local a = 7 * math.sin(clock * 2.6 - n * 0.6) * calm
			add(g, "FinL" .. n, 0, 0, a)
			add(g, "FinR" .. n, 0, 0, -a)
		end
		-- Замах: хвост раскачивается, волна идёт от корня к лопасти, тело ведёт в другую сторону.
		local swing = if g.track == "main" then smooth(t, -0.85, -0.6) * (1 - smooth(t, -0.16, -0.06)) else 0
		if swing > 0 then
			local w = t * 13
			add(g, "Body", 3.5 * math.sin(w) * swing, 0, 4 * math.sin(w * 0.5) * swing)
			add(g, "BellyC", 0, 0, 0, 0, -0.25 * math.sin(w - 0.6) * swing)
			for n, name in { "Tail1", "Tail2", "Tail3", "Tail4" } do
				add(g, name, (3 + 2.2 * n) * math.sin(w - 0.5 - n * 0.6) * swing, (2 + 2 * n) * math.sin(w * 0.5 - n * 0.5) * swing)
			end
			for n = 1, 3 do
				add(g, "FinL" .. n, 0, 0, 8 * math.sin(w - n * 0.6) * swing)
				add(g, "FinR" .. n, 0, 0, -8 * math.sin(w - n * 0.6) * swing)
			end
		end
		-- Держит замах: дрожь от горла до лопасти.
		if g.track == "main" and t > -0.34 and t < -0.08 then
			local a = math.clamp((t + 0.34) / 0.12, 0, 1) * math.clamp((-0.08 - t) / 0.06, 0, 1)
			add(g, "Tail4", 2.4 * math.sin(clock * 58) * a)
			add(g, "Pouch", 0, 0, 0, 0, 0.07 * math.sin(clock * 49) * a)
			add(g, "Head", 0.8 * math.sin(clock * 53) * a)
		end
		-- После удара лопасть дребезжит.
		if t > 0 and t < 0.45 then
			local a = math.exp(-t * 9) * math.sin(t * 60)
			add(g, "FlukeL1", 16 * a)
			add(g, "FlukeR1", 16 * a)
			add(g, "Tail4", 5 * a)
			add(g, "BellyC", 0, 0, 0, 0, 0.3 * a)
		end
		if g.track == "hit" and g.since < 1.4 then
			local ha = math.sin(g.since * 19) * smooth(g.since, 0.1, 0.3)
			add(g, "Body", 2.5 * ha)
			add(g, "Head", 5 * ha)
			add(g, "Jaw", 7 * ha)
			add(g, "BellyC", 0, 0, 0, 0, 0.3 * ha)
			add(g, "FinL1", 0, 9 * ha)
			add(g, "FinR1", 0, -9 * ha)
		elseif g.track == "miss" and g.since > 0.2 and g.since < 1.2 then
			add(g, "Head", 14 * smooth(g.since, 0.75, 0.95), side * 22 * math.sin((g.since - 0.2) * 5)) -- ищет, куда делись
		elseif g.track == "pass" and g.since < 1.7 then
			add(g, if side > 0 then "FinR2" else "FinL2", 0, 0, 26 * math.sin(g.since * 11))
		end
		-- Звёздная пыль от удара: два вала встают и расходятся.
		local live = g.live
		if live and not d.mid then
			local blow = live.blows[1]
			d.mid, d.wide = blow.x, blow.r
		end
		local u = t / 0.34 -- вал коротко вспухает и уходит в пыль: плоским серпом на дороге не лежит
		for n, name in { "WaveL", "WaveR" } do
			if d.mid and u > 0 and u < 1 then
				local rise = math.sin(math.pi * math.min(1, u * 1.12) ^ 0.6)
				local far = 16 * (1 - (1 - u) ^ 2)
				local total = side * (90 + g.look.yaw) * math.pi / 180
				local spot = Path.frame(g.spot.d + 19, d.mid, -9 + 9 * rise) * CFrame.Angles(0, total, 0)
				g.fixed[name] = spot * CFrame.new((if n == 1 then -1 else 1) * far, 0, 0)
			else
				g.fixed[name] = CFrame.new(g.root.Position + HIDE)
			end
		end
		if swim > 0.3 then
			puff(g, "trail", g.rig:node("Tail2"), 0.1)
		end
	end,
	mark = function(g: G, live: Strike.Live)
		for _, blow in live.blows do
			if blow.kind == "hit" then
				Giants.blow(g.zone, live, blow)
				continue
			end
			-- Невесомая половина: светлые дужки одна за другой всплывают с дороги.
			local wait = blow.at - live.t
			local on = math.clamp((Strike.WARN - wait) * 2, 0, 1) * math.clamp((blow.at + blow.hold - live.t) / 0.25, 0, 1)
			if on <= 0 then
				continue
			end
			local power = math.clamp(1 - wait / 0.5, 0.25, 1)
			local a, b = Strike.span(blow, live.t)
			local wide = blow.r - 2.5
			local clock = g.data.clock or 0
			for n = 1, 9 do
				local u = (clock * (0.5 + 0.6 * power) + n * 0.618) % 1
				local d = a + (n - 0.5) / 9 * (b - a)
				local clear = 1 - on * (0.75 - 0.6 * u) * math.clamp(u * 8, 0, 1)
				for w = -1, 1, 2 do
					Giants.bar(Vector3.new(wide * 0.62, 0.5, 1.7), Path.frame(d, blow.x + w * wide * 0.27, 0.5 + u * (4 + 15 * power)) * CFrame.Angles(0, 0, -w * 0.32), LIFT, clear)
				end
			end
			if wait < 0.4 and wait > -0.5 then
				puff(g, "float", Path.frame((a + b) / 2, blow.x, 1), 0.1)
			end
		end
	end,
	cues = {
		{ at = START + 0.5, act = function()
			Sound.voice("giant_whale", "effort", nil, 0.5)
			Sound.play("boost", 0.4, 0.8)
		end },
		{ at = -2.7, act = function(g: G)
			room(g)
			Sound.play("boost", 0.6, 0.8)
		end },
		{ at = -1.5, act = function(g: G)
			room(g)
			Sound.play("near", 0.8, 0.7)
			Alive.push(g.spot.d + g.look.d, g.side * 50, 90, 0.8)
		end },
		{ at = -1.02, act = function()
			Sound.play("boost", 0.36, 1.2)
		end },
		{ at = -0.12, act = function()
			Sound.play("jump", 0.45, 1.6)
		end },
		{ at = 0, act = function(g: G)
			Sound.play("crash", 0.62, 1.3)
			Sound.play("land", 0.4, 1.6)
			Sound.play("nitro", 1.5, 0.5)
			local at = Path.frame(g.spot.d + 19, g.data.mid or g.side * 14, 1)
			puff(g, "burst", at, 0.25)
			puff(g, "dust", at, 0.25)
			Alive.push(g.spot.d + 19, 0, 120, 1.4)
			Fx.shake(4)
		end },
		{ at = 2.1, act = function()
			Sound.voice("giant_whale", "win", nil, 0.35)
		end },
	},
}
look.kin = { along = along, aside = aside, room = room } -- второму удару: полёт рядом с санями и чистое место у дороги
return look
