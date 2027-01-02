--!strict
-- Бег хранителей: у каждого из восьми свой характер. Beast зовёт это, когда у зверя есть anim.hunter; питомцев не касается.
-- Лапа, вставшая на дорогу, стоит в мире, а тело идёт над ней: скользить она не может ни на какой скорости.
-- Чем быстрее бег, тем короче лапа на земле и дольше полёт; длина опоры остаётся по росту зверя.
-- Нога сгибается в трёх измерениях: колено уходит туда, куда вылеплено, у лешего вверх и вбок, у йети вперёд.
local Hunt = {}

local sin, cos, pi, abs, min, max, clamp, exp, sqrt = math.sin, math.cos, math.pi, math.abs, math.min, math.max, math.clamp, math.exp, math.sqrt
local TAU = pi * 2
local V3, ZERO = Vector3.new, Vector3.zero

type Foot = { number }
type Step = { on: boolean, p: Vector3, yaw: number, y: number, z: number, x: number, tilt: number, from: { number }, fresh: boolean, w: number, off: number }
-- Как ходит пара: fore и back докуда ступает вперёд и назад от своего места (в длинах ноги), clear подъём, on наклон при посадке (больше нуля с пятки),
-- off наклон на толчке (с носка), curl как сильно поджата в переносе, out вынос вбок в переносе, wide насколько шире своего места ставит.
export type Pair = { fore: number, back: number, clear: number, on: number, off: number, curl: number, out: number, wide: number }
type Wave = (o: any, at: (number, number) -> number, k: number, f: number, a: any) -> ()
type Bones = { [string]: Vector3 }
export type Manner = {
	slow: number, fast: number, -- шагов в секунду на малом ходу и на скорости 200
	off: { [string]: number }, -- доля круга, на которой лапа касается дороги
	front: Pair, back: Pair,
	low: number, -- насколько пригнулся: доля обычной высоты таза над щиколоткой. Чем ниже, тем шире шаг
	level: number, -- насколько голова держит горизонт: 1 совсем не качается
	high: number?, -- докуда поднимается щиколотка: какая доля её обычного расстояния до бедра остаётся (0,28)
	free: number?, -- сколько высоты над дорогой прощается стопе, которая не дотянулась до своего поворота: меньше щёлкает щиколотка
	hit: number, -- насколько корпус проседает на касании
	pose: Wave, -- корпус
	bones: ((pose: Bones, at: (number, number) -> number, k: number, f: number, a: any) -> ())?, -- хвост, шеи, крылья поверх пружин
	limbs: { string }?, -- чем бежит, если ног нет
}

local function ease(u: number): number
	u = clamp(u, 0, 1)
	return u * u * (3 - 2 * u)
end
local function add(pose: Bones, name: string, x: number, y: number?, z: number?)
	pose[name] = (pose[name] or ZERO) + V3(x, y or 0, z or 0)
end
-- Меньше пружин, больше такта: на частом шаге пружина опаздывает на полкруга, и хвост с шеей живут отдельно от ног.
local function calm(pose: Bones, name: string, k: number)
	local r = pose[name]
	if r then
		pose[name] = r * k
	end
end

-- at(n, u): волна, n раз за круг, вершина на доле u. k: разгон от 0 до 1, f: доля полной скорости.
local MANNER: { [string]: Manner } = {
	-- Йети: галоп на кулаках. Задние толкают вместе, тело летит вытянутым, кулаки бьют в дорогу один за другим, зад подбирается между ними.
	yeti_king = {
		slow = 1.45, fast = 2.2, low = 0.9, level = 0.75, hit = 0.9,
		off = { LegL = 0, LegR = 0.09, ArmL = 0.45, ArmR = 0.57 },
		front = { fore = 0.56, back = 0.42, clear = 0.3, on = 0.15, off = -0.35, curl = -0.9, out = 0.14, wide = 0 },
		back = { fore = 1.05, back = 0.6, clear = 0.42, on = -0.1, off = -0.9, curl = -1, out = 0.12, wide = 0.12 },
		pose = function(o, at, k, f)
			o.pitch += (0.15 + 0.04 * f) * k * at(1, 0.2)
			o.lift += k * (-0.01 + (0.045 + 0.025 * f) * at(2, 0.36) + 0.012 * at(1, 0.4))
			o.slide += -0.055 * k * at(1, 0.34)
			o.chest += 0.14 * k * at(1, 0.33) - 0.05 * k
			o.roll += 0.05 * k * at(1, 0.52)
			o.chestY += 0.09 * k * at(1, 0.42)
			o.chestZ += -0.06 * k * at(1, 0.55)
			o.neck += 0.1 * k * at(1, 0.62)
			o.jaw -= 0.14 * k * max(0, at(1, 0.3))
		end,
		bones = function(pose, at, k)
			for side = -1, 1, 2 do
				add(pose, if side < 0 then "CapeL" else "CapeR", k * (-0.25 + 0.28 * at(1, 0.78)), 0, side * 0.1 * k * at(1, 0.3))
			end
			add(pose, "Beard", 0.22 * k * at(1, 0.75))
		end,
	},
	-- Леший: пень на четырёх корнях. Перебирает ими, как паук: колени ходят выше боков, ствол заваливается с угла на угол, крона догоняет.
	forest_leshy = {
		slow = 1.6, fast = 2.5, low = 0.92, level = 0.35, high = 0.12, free = 0.7, hit = 1,
		off = { LegFL = 0, LegBR = 0.11, LegFR = 0.5, LegBL = 0.61 },
		front = { fore = 0.85, back = 0.6, clear = 0.8, on = 0.35, off = -0.55, curl = -0.85, out = 0.2, wide = 0.05 },
		back = { fore = 0.6, back = 0.72, clear = 0.7, on = -0.2, off = -0.65, curl = -0.8, out = 0.2, wide = 0.05 },
		pose = function(o, at, k, f)
			o.pitch += k * (-0.19 - 0.08 * f + 0.06 * at(2, 0.2))
			o.lift += k * (-0.02 + (0.05 + 0.02 * f) * at(2, 0.4))
			o.roll += 0.14 * k * at(1, 0.16)
			o.yaw += 0.15 * k * at(1, 0.1)
			o.shift += -0.03 * k * at(1, 0.2)
			o.chestY += -0.2 * k * at(1, 0.14)
			o.chestZ += 0.09 * k * at(1, 0.26)
			o.neck += k * (0.14 + 0.07 * at(2, 0.42))
			o.tilt += 0.1 * k * at(1, 0.36)
			o.jaw -= 0.1 * k * at(2, 0.35)
		end,
		bones = function(pose, at, k, _, a)
			-- Руки загребают воздух навстречу добыче: одна тянется, пока другая замахивается.
			for side = -1, 1, 2 do
				local s = if side < 0 then "L" else "R"
				local u = if side < 0 then 0.5 else 0
				local reach, late = at(1, u + 0.12), at(1, u + 0.24)
				local free = 1 - clamp((a[s] or 0) * 2, 0, 1)
				add(pose, "Arm" .. s .. "1", k * free * (0.3 + 0.42 * reach), side * k * free * (0.28 + 0.24 * reach), side * k * free * (0.12 - 0.1 * reach))
				add(pose, "Arm" .. s .. "2", k * free * (0.18 - 0.4 * late), side * k * free * 0.12 * late)
				add(pose, "Arm" .. s .. "3", k * free * (0.3 * at(1, u + 0.36)))
				add(pose, "Fingers" .. s, k * (0.12 + 0.34 * at(1, u + 0.3)))
				add(pose, "Thumb" .. s, k * (0.05 + 0.2 * at(1, u + 0.3)))
				add(pose, "Crown" .. "B" .. s, k * 0.1 * at(2, 0.62), 0, k * (0.12 * at(1, 0.5) + side * 0.05 * at(2, 0.65)))
				add(pose, "Crown" .. "C" .. s, k * (0.1 + 0.1 * at(2, 0.66)), 0, k * 0.13 * at(1, 0.54))
				add(pose, "Moss" .. s, k * 0.24 * at(2, 0.7), 0, k * 0.12 * at(1, 0.5))
			end
			add(pose, "CrownA", k * (0.12 + 0.1 * at(2, 0.68)), 0, k * 0.14 * at(1, 0.56))
			add(pose, "Hive", k * 0.3 * at(2, 0.8), 0, k * 0.34 * at(1, 0.68))
			add(pose, "Beard", k * (-0.1 + 0.16 * at(2, 0.72)), 0, k * 0.2 * at(1, 0.55))
			add(pose, "Beard2", k * (-0.1 + 0.2 * at(2, 0.86)), 0, k * 0.26 * at(1, 0.68))
		end,
	},
	-- Диметродон: варан. Лапы врозь, таз и плечи вертятся навстречу друг другу, волна уходит в хвост, морда идёт ровно.
	crystal_dimetrodon = {
		slow = 1.6, fast = 2.6, low = 0.9, level = 0.9, hit = 0.7,
		off = { LegBL = 0, LegFR = 0.07, LegBR = 0.5, LegFL = 0.57 },
		front = { fore = 0.72, back = 0.55, clear = 0.4, on = 0.28, off = -0.75, curl = -1.1, out = 0.3, wide = 0.24 },
		back = { fore = 0.72, back = 0.7, clear = 0.36, on = -0.1, off = -0.85, curl = -0.9, out = 0.3, wide = 0.26 },
		pose = function(o, at, k, f)
			o.lift += k * (-0.055 + 0.022 * at(2, 0.4))
			o.pitch += k * (-0.02 + 0.035 * at(2, 0.22))
			o.yaw += -0.2 * k * at(1, 0.03)
			o.chestY += 0.38 * k * at(1, 0.05)
			o.roll += -0.1 * k * at(1, 0.14)
			o.chestZ += 0.12 * k * at(1, 0.16)
			o.shift += 0.035 * k * at(1, 0.14)
			o.neck += -0.12 * k
			o.jaw -= 0.08 * f * k * at(2, 0.3)
		end,
		bones = function(pose, at, k)
			for i, name in { "Tail", "Tail2", "Tail3" } do
				calm(pose, name, 0.5)
				add(pose, name, 0.05 * k * at(2, 0.3 + 0.12 * i), (0.16 + 0.12 * i) * k * at(1, 0.06 + 0.13 * i), 0)
			end
			for i, name in { "SailA", "SailB", "SailC" } do
				add(pose, name, 0, 0, 0.09 * k * at(1, 0.24 + 0.05 * i))
			end
		end,
	},
	-- Аммит: тяжёлый галоп. Приземляется на перед, приседает под своим весом, складывается пополам и выстреливает задом.
	dune_ammit = {
		slow = 1.5, fast = 2.6, low = 0.84, level = 0.8, free = 0.85, hit = 1.1,
		off = { LegBL = 0, LegBR = 0.1, LegFL = 0.46, LegFR = 0.58 },
		front = { fore = 0.8, back = 0.5, clear = 0.42, on = 0.25, off = -0.65, curl = -1.1, out = 0.04, wide = 0.06 },
		back = { fore = 0.75, back = 0.75, clear = 0.42, on = -0.05, off = -0.85, curl = -0.9, out = 0.06, wide = 0.14 },
		pose = function(o, at, k, f)
			o.pitch += (0.1 + 0.03 * f) * k * at(1, 0.24)
			o.lift += k * (-0.015 + (0.05 + 0.025 * f) * at(2, 0.37) + 0.02 * at(1, 0.38))
			o.slide += -0.06 * k * at(1, 0.34)
			o.chest += 0.22 * k * at(1, 0.33)
			o.roll += 0.04 * k * at(1, 0.55)
			o.chestY += 0.07 * k * at(1, 0.5)
			o.neck += k * (-0.06 + 0.12 * at(1, 0.66))
			o.jaw -= 0.16 * k * max(0, at(1, 0.34))
		end,
		bones = function(pose, at, k)
			for i, name in { "Tail", "Tail2", "Tail3" } do
				calm(pose, name, 0.5)
				add(pose, name, k * (0.04 + (0.16 + 0.05 * i) * at(1, 0.5 + 0.1 * i)), 0.1 * i * k * at(1, 0.2 + 0.12 * i))
			end
			for _, name in { "ManeL", "ManeR" } do
				add(pose, name, 0.16 * k * at(1, 0.78))
			end
		end,
	},
	-- Кракен: катится по дороге на щупальцах. Волна идёт сзади вперёд, пара за парой, тело переваливается через вставшую, поднятые щупальца хлещут вперёд.
	candy_kraken = {
		slow = 1.45, fast = 2.8, low = 1, level = 0.45, hit = 0.8,
		limbs = { "TentA", "TentC", "TentD" },
		off = { TentDL = 0, TentDR = 0.12, TentCL = 0.33, TentCR = 0.45, TentAL = 0.64, TentAR = 0.76 },
		front = { fore = 0.85, back = 0.7, clear = 0.75, on = 0, off = 0.35, curl = 1.25, out = 0.12, wide = 0 },
		back = { fore = 0.7, back = 0.8, clear = 0.65, on = 0, off = 0.35, curl = 1.25, out = 0.12, wide = 0 },
		pose = function(o, at, k, f)
			o.pitch += k * (-0.1 - 0.06 * f + 0.15 * at(1, 0.28))
			o.lift += k * (0.03 + 0.035 * at(1, 0.55) + 0.03 * at(2, 0.42))
			o.roll += 0.12 * k * at(1, 0.03)
			o.yaw += 0.08 * k * at(1, 0.2)
			o.slide += -0.05 * k * at(1, 0.4)
			o.neck, o.head = 0, 0.1 * k
			o.tilt += 0.06 * k * at(1, 0.2)
			o.jaw -= 0.14 * k * max(0, at(1, 0.5))
		end,
		bones = function(pose, at, k, _, a)
			-- Мантия мягкая: заваливается назад на рывке и догоняет.
			calm(pose, "Mantle", 0.4)
			add(pose, "Mantle", k * (0.14 + 0.15 * at(1, 0.5)), 0, 0.1 * k * at(1, 0.2))
			add(pose, "Crown", k * 0.1 * at(1, 0.62), 0, 0.12 * k * at(1, 0.32))
			for side = -1, 1, 2 do
				local s = if side < 0 then "L" else "R"
				local free = 1 - clamp(((a[s] or 0) + (a["slam" .. s] or 0)) * 1.5, 0, 1)
				local u = if side < 0 then 0.1 else 0.6
				local go = k * free
				for i, name in { "TentB" .. s, "TentB" .. s .. "2", "TentB" .. s .. "3" } do
					calm(pose, name, 0.35)
					add(pose, name, go * ((if i == 1 then -0.15 else 0) - (0.2 + 0.14 * i) * at(1, u + 0.13 * i)), 0, side * go * (0.1 + 0.12 * at(1, u + 0.3 + 0.12 * i)))
				end
				add(pose, "Fin" .. s .. "1", 0, 0, side * 0.4 * k * at(1, 0.72))
			end
		end,
	},
	-- Дракон: бежит на двух ногах, корпус лёг вперёд, хвост в противовес. Крылья помогают: на каждый круг один гребок, и он летит дольше шага.
	inferno_dragon = {
		slow = 1.4, fast = 2.5, low = 0.85, level = 0.85, hit = 1.1,
		off = { LegBL = 0, LegBR = 0.5 },
		front = { fore = 0.8, back = 0.6, clear = 0.5, on = 0, off = -0.9, curl = -1.2, out = 0, wide = 0 },
		back = { fore = 0.95, back = 0.85, clear = 0.5, on = 0.05, off = -0.85, curl = -0.9, out = 0.08, wide = -0.1 },
		pose = function(o, at, k, f)
			o.pitch += k * (-0.34 - 0.08 * f + 0.05 * at(2, 0.18))
			o.lift += k * (0.005 + (0.036 + 0.018 * f) * at(2, 0.4) + 0.012 * at(1, 0.7))
			o.roll += 0.07 * k * at(1, 0.12)
			o.shift += -0.022 * k * at(1, 0.14)
			o.yaw += -0.1 * k * at(1, 0.02)
			o.chestY += 0.16 * k * at(1, 0.04)
			o.chestZ += -0.05 * k * at(1, 0.14)
			o.neck += k * (0.04 + 0.05 * at(2, 0.44))
			o.jaw -= 0.1 * k * at(2, 0.3)
		end,
		bones = function(pose, at, k, f, a)
			-- Крылья: гребок вниз быстрый, вверх локоть сложен. Перепонка догоняет.
			for side = -1, 1, 2 do
				local s = if side < 0 then "L" else "R"
				local w = a.phase * TAU - 0.5
				local beat = sin(w + 0.45 * sin(w))
				local fold = max(0, cos(w - 0.35))
				local go = k * (0.75 + 0.25 * f)
				pose["Wing" .. s .. "1"] = V3(go * (0.06 - 0.14 * cos(w)), -side * go * (0.3 + 0.28 * fold), side * (go * (0.16 + 0.44 * beat) + 0.1 * (1 - k)))
				pose["Wing" .. s .. "2"] = V3(0, -side * go * (0.22 + 0.4 * fold), side * go * (0.05 + 0.24 * sin(w - 0.75)))
				pose["Wing" .. s .. "3"] = V3(0, -side * go * 0.24 * fold, side * go * 0.28 * sin(w - 1.4))
			end
			for i, name in { "Tail", "Tail2", "Tail3", "Tail4" } do
				calm(pose, name, 0.4)
				add(pose, name, k * ((if i == 1 then 0.42 elseif i == 2 then 0.2 else -0.05) + 0.07 * at(2, 0.4 + 0.09 * i)), k * (0.07 + 0.05 * i) * at(1, 0.06 + 0.1 * i))
			end
		end,
	},
	-- Гидра: топочет. Каждая передняя лапа вбивается в дорогу, тело переваливается, шеи хлещут каждая в свой черёд.
	toxic_hydra = {
		slow = 1.4, fast = 2.7, low = 0.8, level = 0.6, hit = 1.4,
		off = { LegBL = 0, LegFL = 0.2, LegBR = 0.5, LegFR = 0.7 },
		front = { fore = 0.8, back = 0.55, clear = 0.45, on = 0.25, off = -0.65, curl = -1, out = 0.12, wide = 0.12 },
		back = { fore = 0.7, back = 0.75, clear = 0.36, on = -0.05, off = -0.8, curl = -0.85, out = 0.12, wide = 0.12 },
		pose = function(o, at, k, f)
			o.pitch += k * (-0.04 + (0.055 + 0.02 * f) * at(2, 0.02))
			o.lift += k * (-0.01 + (0.042 + 0.015 * f) * at(2, 0.12))
			o.roll += 0.1 * k * at(1, 0.34)
			o.shift += -0.03 * k * at(1, 0.34)
			o.yaw += 0.08 * k * at(1, 0.05)
			o.chestY += -0.15 * k * at(1, 0.08)
			o.chestZ += -0.06 * k * at(1, 0.4)
		end,
		bones = function(pose, at, k)
			for i, name in { "A", "BL", "BR" } do
				local side = if i == 2 then -1 elseif i == 3 then 1 else 0
				local u = ({ 0.1, 0.44, 0.77 })[i]
				calm(pose, "Neck" .. name, 0.45)
				calm(pose, "Neck" .. name .. "2", 0.45)
				-- Бросок: шея отходит назад, выстреливает вперёд, голова запаздывает.
				local go, late = at(1, u), at(1, u + 0.13)
				add(pose, "Neck" .. name, k * (-0.16 - 0.24 * go), k * 0.1 * at(1, u + 0.25), side * 0.12 * k * at(1, u + 0.4))
				add(pose, "Neck" .. name .. "2", k * (-0.02 + 0.24 * late), k * 0.14 * at(1, u + 0.35), side * 0.1 * k * late)
				add(pose, "Head" .. name, k * (0.2 + 0.12 * at(1, u + 0.2)))
				add(pose, "Jaw" .. name, -0.3 * k * max(0, at(1, u + 0.02)))
			end
			for i, name in { "A", "BL", "BR" } do
				for d = 1, 3 do
					local bone = "Tail" .. name .. (if d > 1 then tostring(d) else "")
					calm(pose, bone, 0.5)
					add(pose, bone, 0.09 * k * at(2, 0.2 * i + 0.1 * d), (0.08 + 0.08 * d) * k * at(1, 0.28 * i + 0.12 * d))
				end
			end
		end,
	},
	-- Тараск: шесть лап, волна через три пары сзади вперёд. Панцирь тяжёлый: плывёт за волной и опаздывает.
	void_tarasque = {
		slow = 1.35, fast = 2.8, low = 0.76, level = 0.8, hit = 0.9,
		off = { LegBL = 0, LegBR = 0.1, LegML = 0.31, LegMR = 0.41, LegFL = 0.62, LegFR = 0.72 },
		front = { fore = 0.85, back = 0.62, clear = 0.46, on = 0.25, off = -0.55, curl = -0.95, out = 0.14, wide = 0.08 },
		back = { fore = 0.78, back = 0.72, clear = 0.42, on = 0.1, off = -0.65, curl = -0.9, out = 0.16, wide = 0.1 },
		pose = function(o, at, k, f)
			o.pitch += (0.085 + 0.02 * f) * k * at(1, 0.24)
			o.lift += k * ((0.034 + 0.01 * f) * at(1, 0.5) + 0.016 * at(2, 0.2))
			o.slide += -0.03 * k * at(1, 0.4)
			o.chest += 0.17 * k * at(1, 0.42)
			o.roll += 0.075 * k * at(1, 0.05) + 0.025 * k * at(3, 0.1)
			o.shift += -0.015 * k * at(1, 0.1)
			o.chestY += 0.06 * k * at(1, 0.6)
			o.neck += k * (-0.06 + 0.1 * at(1, 0.76))
			o.jaw -= 0.16 * k * max(0, at(1, 0.45))
		end,
		bones = function(pose, at, k)
			for i, name in { "Tail", "Tail2", "Tail3", "Tail4" } do
				calm(pose, name, 0.5)
				add(pose, name, k * (0.05 + 0.03 * i) * at(1, 0.6 + 0.1 * i), k * (0.05 + 0.05 * i) * at(1, 0.15 + 0.1 * i))
			end
			for side = -1, 1, 2 do
				add(pose, if side < 0 then "ManeL" else "ManeR", 0.14 * k * at(1, 0.8), 0, side * 0.08 * k * at(1, 0.3))
				add(pose, if side < 0 then "EarL" else "EarR", 0.2 * k * at(1, 0.9))
			end
		end,
	},
}

export type Hunter = {
	manner: Manner, steps: { [string]: Step }, aside: { [string]: number }, twist: { [string]: number }, fold: { [string]: number },
	tall: number, v: number, k: number, far: number, sag: number, firm: boolean?, lack: number, tight: number, crouch: number, beat: number, skew: number, -- sag: насколько корпус осел, чтобы стоящая лапа доставала до дороги (меньше нуля: приподнялся, чтобы она сложилась), lack и tight: сколько не хватает сейчас
	 pos: Vector3?, was: boolean, limbs: { [string]: boolean }, bones: { [string]: boolean },
}

---------------------------------------------------------------------------
-- Мерки ноги: в какой плоскости она согнута, когда зверь стоит.
---------------------------------------------------------------------------
local function frame(x: Vector3, n: Vector3): CFrame
	local z = (n - x * n:Dot(x)).Unit
	return CFrame.fromMatrix(Vector3.zero, x, z:Cross(x), z)
end
-- Кратчайший поворот от a к b, приложенный к v.
local function swing(a: Vector3, b: Vector3, v: Vector3): Vector3
	local c = a:Cross(b)
	local d = a:Dot(b)
	return v * d + c:Cross(v) + c * (c:Dot(v) / max(1e-3, 1 + d))
end
local function measure(l: any, k: Vector3)
	local v1, v2 = k - l.h, l.a - k
	local whole = l.a - l.h
	local way = whole.Unit
	local pole = v1 - way * v1:Dot(way)
	-- Почти прямая нога сама не скажет, куда ей гнуться: колено идёт вперёд или назад, как у всех зверей.
	pole = pole / v1.Magnitude + (V3(0, 0, -l.bend) - way * way.Z * -l.bend) * 0.12
	if l.tip then -- щупальце держит тело аркой, середина не ложится на дорогу
		pole = V3(0, 1, 0) - way * way.Y
	end
	pole = pole.Unit
	l.way, l.pole, l.r1, l.r2 = way, pole, v1.Magnitude, v2.Magnitude
	local n = way:Cross(pole)
	l.rest1, l.rest2 = frame(v1.Unit, n):Inverse(), frame(v2.Unit, n):Inverse()
end

-- legs: ноги, найденные Beast. Кракену их делают из щупалец.
function Hunt.new(rig: any, legs: { any }): Hunter?
	local manner = MANNER[rig.id]
	if not manner then
		return nil
	end
	local s: Hunter = { manner = manner, steps = {}, aside = {}, twist = {}, fold = {}, tall = rig.height, v = 0, k = 0, far = 0, sag = 0, lack = 0, tight = 0, crouch = 1e9, beat = 0, skew = 0, pos = nil, was = false, limbs = {}, bones = {} }
	local nodes = rig.nodes
	for _, root in manner.limbs or {} do
		for side = -1, 1, 2 do
			local name = root .. (if side < 0 then "L" else "R")
			local one, two, three = rig.index[name], rig.index[name .. "2"], rig.index[name .. "3"]
			local h, k, a = nodes[one].home, nodes[two].home, nodes[three].home
			table.insert(legs, {
				name = name, parent = nodes[one].parent, bones = { name, name .. "2", name .. "3" }, h = h, a = a, toe = 0, heel = 0, up = 0, half = 0, room = h.Y, steep = 1.6, tight = false,
				l1 = (k - h).Magnitude, l2 = (a - k).Magnitude, f1 = 0, f2 = 0, bend = 1, high = 0, len = ((k - h).Magnitude + (a - k).Magnitude) * 0.75, stilt = 0, side = side, off = 0, front = string.sub(root, 5, 5) == "A", down = true, arm = false, foot = { 0, 0, 0 }, step = ZERO,
				tip = V3(a.X - k.X, 0, a.Z - k.Z).Unit,
			})
			s.limbs[name] = true
		end
	end
	for _, l in legs do
		l.give = 1
		l.room = l.h.Y * 0.95 -- насколько сложится нога, решает solve
		l.down1 = (manner.high or 0.28) * (l.h.Y - l.a.Y)
		measure(l, nodes[rig.index[l.bones[2]]].home)
		if l.down then
			for _, name in l.bones do
				s.bones[name] = true
			end
			s.crouch = min(s.crouch, (1 - manner.low) * (l.h.Y - l.a.Y) / rig.height)
		end
		-- Докуда дотянется, не ложась животом на дорогу: коротконогий шагает короче, чем хотел бы.
		local g, full, off = if l.front then manner.front else manner.back, l.r1 + l.r2, l.a.Z - l.h.Z
		local wide = l.a.X - l.h.X + g.wide * l.len * l.side
		local down = if l.tip then l.h.Y - 0.03 * rig.height else (manner.low - 0.02) * (l.h.Y - l.a.Y)
		local flat = sqrt(max(0.1, (0.87 * full) ^ 2 - down * down))
		-- Щупальце, вытянутое вбок, встаёт ближе к телу, иначе повиснет.
		local span = if l.tip and abs(off) > 0.3 * full then 0.53 else 0.74
		l.inset = if abs(wide) > span * flat then (span * flat - abs(wide)) * l.side else 0
		wide += l.inset
		local far = sqrt(max(0.1, flat * flat - wide * wide))
		if l.tip and abs(off) > 0.3 * full then -- переднее щупальце работает перед телом, заднее за ним
			l.fore, l.back = if off > 0 then off - 0.12 * full else far + off, if off > 0 then far - off else -off - 0.12 * full
		else
			l.fore, l.back = clamp(far + off, 0.2 * l.len, g.fore * l.len), clamp(far - off, 0.2 * l.len, g.back * l.len)
		end
	end
	return s
end

local function pace(s: Hunter, v: number): number
	local m = s.manner
	return m.slow + (m.fast - m.slow) * clamp(v / 200, 0, 1) ^ 0.8
end
-- Кругов в секунду. Пока он едва тронулся, шагает реже.
function Hunt.rate(s: Hunter, speed: number): number
	return pace(s, if s.v > 0 then s.v else speed) * (0.55 + 0.45 * clamp(speed / 30, 0, 1))
end

local WAVE = 0
local function wave(n: number, peak: number): number
	return cos(n * (WAVE - TAU * peak))
end

---------------------------------------------------------------------------
-- Кадр бега: где тело, где каждая лапа.
---------------------------------------------------------------------------
function Hunt.run(s: Hunter, dt: number, at: CFrame, speed: number, before: number, rate: number, o: any, foot: { [string]: Foot }, legs: { any }, a: any, heavy: number)
	local m = s.manner
	-- Сколько тело прошло на самом деле. В пробном кадре оно стоит, а дорога едет под ним.
	local pos = at.Position
	local gone = if s.pos then at:VectorToObjectSpace(pos - s.pos) else Vector3.zero
	local real = V3(gone.X, 0, gone.Z).Magnitude
	if real > 30 then -- перенесли в другое место: лапы ставятся заново
		s.was, real = false, 0
	end
	if real < 1e-3 then
		s.far += speed * dt
		real = speed * dt
	end
	s.pos = pos
	local look = at.LookVector
	local flat = V3(look.X, 0, look.Z).Unit
	local yaw = math.atan2(-flat.X, -flat.Z)
	local here = CFrame.new(pos + flat * s.far) * CFrame.Angles(0, yaw, 0)
	if not s.was then
		s.v = speed
		table.clear(s.steps)
	end
	s.was = true
	if dt > 0 then
		s.v += (min(real / dt, speed * 1.6) - s.v) * (1 - exp(-dt * 10))
	end
	local v = max(s.v, 1)
	local cycle = v / rate -- сколько проходит за круг
	s.k += (clamp(v / 45, 0.25, 1) - s.k) * (1 - exp(-dt * 8))
	local p = a.phase

	for _, l in legs do
		if not l.down then
			continue
		end
		local g = if l.front then m.front else m.back
		local len = l.len
		-- На малом ходу шаг короче, лапа на земле не дольше 0,7 круга.
		local full = l.fore + l.back
		local go = min(1, 0.7 * cycle / full)
		local fore, back = l.fore * go, l.back * go
		local duty = (fore + back) / cycle
		local u = (p - (m.off[l.name] or 0)) % 1
		local q = s.steps[l.name]
		if not q then
			q = { on = false, p = Vector3.zero, yaw = yaw, y = 0, z = 0, x = 0, tilt = 0, from = { 0, 0, 0, 0 }, fresh = true, w = 1, off = duty }
			s.steps[l.name] = q
			if u < duty then
				q.on, q.p = true, here * V3(l.a.X, 0, l.a.Z - fore + u * cycle) -- там, где была бы, если бы бежал давно
			end
		end
		local spot = if q.on then here:PointToObjectSpace(q.p) else Vector3.zero
		-- Стояла и отстала дальше, чем тянется: отрывается раньше срока.
		if q.on and (u >= duty or spot.Z - l.a.Z > back + 0.35 * len) then
			q.on = false
			q.from = { q.y, q.z, q.tilt, q.x }
			q.off = min(u, duty)
		end
		if u < duty and not q.on and not q.fresh and (before - (m.off[l.name] or 0)) % 1 > u then
			q.on, q.yaw = true, yaw
			q.p = here * V3(l.a.X + q.x, 0, l.a.Z + q.z)
			spot = V3(l.a.X + q.x, 0, l.a.Z + q.z)
			a.hit -= 0.2 * m.hit * s.k -- удары частые: сильнее, и пружина не успевала бы распрямиться
			if type(a.onStep) == "function" then
				(a.onStep :: any)((at * CFrame.new(spot.X, 0.2, spot.Z)).Position, heavy, l)
			end
		end
		if q.on then
			local w = clamp(u / duty, 0, 1)
			q.y = 0
			q.z, q.x = spot.Z - l.a.Z, spot.X - l.a.X
			-- Шлёпнула и легла за первую пятую, дальше тело перекатывается через неё, пятка отходит, толчок с носка.
			-- Опора на скорости коротка: шлепок и толчок занимают не меньше трёх и пяти кадров, иначе стопа щёлкает.
			local long = duty / rate
			local slap, push = clamp(0.05 / long, 0.2, 0.55), clamp(1 - 0.085 / long, 0.1, 0.5)
			q.tilt = g.on * go * (1 - ease(w / slap)) + g.off * go * ease((w - push) / (1 - push)) ^ 1.2
		else
			-- Оторвалась раньше срока: перенос начинается с этого места, а не ждёт своей доли круга.
			local off = min(q.off, duty)
			local w = if u < off then 1 else clamp((u - off) / (1 - off), 0, 1)
			q.w = w
			local time = (1 - off) / rate
			local z0, z1 = q.from[2], -fore
			-- Уходит назад вместе с дорогой, выносится вперёд с запасом и перед посадкой уже едет навстречу ей.
			local m0, m1 = v * time * 0.22, v * time * 0.3
			local w2, w3 = w * w, w * w * w
			q.z = (2 * w3 - 3 * w2 + 1) * z0 + (w3 - 2 * w2 + w) * m0 + (3 * w2 - 2 * w3) * z1 + (w3 - w2) * m1
			local up = sin(pi * w ^ 0.82) ^ 1.25
			q.y = q.from[1] * (1 - ease(w / 0.4)) + g.clear * go * len * up
			-- Голень и стопа волочатся позади колена, потом выхлёстываются вперёд.
			local on = g.on * go
			q.tilt = if w < 0.32 then q.from[3] + (g.curl * go - q.from[3]) * ease(w / 0.32) elseif w < 0.86 then g.curl * go + ((on + 0.1 * go) - g.curl * go) * ease((w - 0.32) / 0.54) else on + 0.1 * go * (1 - ease((w - 0.86) / 0.14))
			q.x = q.from[4] + ((g.wide * len * l.side + l.inset) * go - q.from[4]) * ease(w) + g.out * go * len * l.side * sin(pi * w)
			q.fresh = false
		end
		local f = foot[l.name]
		f[1], f[2], f[3] = q.y / len, q.z / len, if s.limbs[l.name] then 0 else q.tilt
		s.aside[l.name] = q.x
		s.twist[l.name] = if q.on then clamp((q.yaw - yaw + pi) % TAU - pi, -0.6, 0.6) else (s.twist[l.name] or 0) * exp(-dt * 14)
		s.fold[l.name] = q.tilt
	end

	o.lift -= s.crouch * s.k
	WAVE = p * TAU
	m.pose(o, wave, s.k, clamp(v / 200, 0, 1), a)
end

-- Бег кончился: лапы отпущены.
function Hunt.rest(s: Hunter, dt: number)
	s.was = false
	s.pos = nil
	s.v *= exp(-dt * 6)
	s.k *= exp(-dt * 7)
	for name, x in s.aside do
		s.aside[name] = x * exp(-dt * 9)
		s.twist[name] = (s.twist[name] or 0) * exp(-dt * 9)
		s.fold[name] = (s.fold[name] or 0) * exp(-dt * 9)
	end
end

-- После пружин: хвост, шеи и крылья в такт шагу, голова гасит качку тела.
function Hunt.after(s: Hunter, dt: number, pose: Bones, kind: any, a: any, body: Vector3, chest: Vector3, yaw: number, nodes: any)
	local k = s.k
	-- На отрыве в прыжок Beast ставит фазу заново. Руки и крона не щёлкают следом, а догоняют её за полсекунды.
	local leap = (a.phase - s.beat - pace(s, s.v) * dt + 0.5) % 1 - 0.5
	s.skew *= exp(-dt * 6)
	if abs(leap) > 0.12 then
		s.skew = (s.skew - leap + 0.5) % 1 - 0.5
	end
	s.beat = a.phase
	if k < 0.01 then
		return
	end
	WAVE = (a.phase + s.skew) * TAU
	local m = s.manner
	if m.bones then
		m.bones(pose, wave, k, clamp(s.v / 200, 0, 1), a)
	end
	-- Средний наклон бега голова не выправляет, только качку вокруг него.
	local mean: Vector3 = a.mean or ZERO
	local now = V3(body.Y + chest.X, yaw + chest.Y, body.Z + chest.Z)
	mean += (now - mean) * 0.035
	a.mean = mean
	local off = (now - mean) * m.level * k
	for _, x in kind.Head do
		-- Верх шеи берёт меньшую часть, голова остальное. Beast уже гасит 0,55 наклона тела через пружину: она запаздывает, поэтому доля здесь меньше.
		local up = nodes[x.i].parent
		local neck = up and nodes[up].name
		local dx, dy, dz = off.X, off.Y, off.Z
		if neck and pose[neck] and string.sub(neck, 1, 4) == "Neck" then
			add(pose, neck, -0.35 * dx, -0.45 * dy, -0.3 * dz)
			add(pose, x.name, -0.3 * dx, -0.5 * dy, -0.3 * dz)
		else
			add(pose, x.name, -0.6 * dx, -0.8 * dy, -0.6 * dz)
		end
	end
end

-- Перед проходом по ногам и после него: true, если корпусу надо осесть и пройти ноги ещё раз.
function Hunt.sink(s: Hunter, dt: number, pass: number): boolean
	if pass > 1 then
		return false
	end
	if pass == 1 then
		-- Дотянуться важнее, чем сложиться: слишком близкую лапу solve ещё подожмёт. Лапа перед посадкой уже в счёте, поэтому тело оседает плавно.
		local room = (if s.firm then 0.3 else 0.1) * s.tall
		local want = clamp(max(s.sag + s.lack, min(s.sag, s.sag - s.tight)), -room, room)
		local more = (want - s.sag) * (if s.firm then 1 else 1 - exp(-dt * 24)) -- стоя до дороги достаёт всегда: корпус подскочил, лапы тянут его вниз
		s.sag += more
		s.lack, s.tight = -1e9, -1e9
		return abs(more) > 0.02
	end
	s.sag *= exp(-dt * 5)
	s.lack, s.tight = -1e9, -1e9
	return false
end

---------------------------------------------------------------------------
-- Нога сгибается к точке. base: кость, к которой она крепится, home: где эта кость стояла, aim: куда поставить щиколотку.
---------------------------------------------------------------------------
local function euler(c: CFrame): Vector3
	return V3(c:ToOrientation())
end
-- Возвращает повороты бедра и голени, то, как теперь стоит голень, и на сколько щиколотка осталась ниже, чем просили.
-- free: это рука, её можно поднять над плечом.
function Hunt.solve(s: Hunter?, l: any, base: CFrame, home: Vector3, aim: Vector3, free: boolean?, firm: boolean?, held: any, up: Vector3?): (Vector3, Vector3, CFrame, number)
	local d = base:PointToObjectSpace(aim) + home - l.h
	-- Щиколотка не проходит вплотную к бедру: рядом с ним нога крутилась бы волчком.
	local low, asked = -d.Y - l.down1, d.Y
	if low < 0.5 * l.down1 and not free then
		d = V3(d.X, -l.down1 - 0.5 * l.down1 * exp((low - 0.5 * l.down1) / (0.5 * l.down1)), d.Z)
	end
	local one, two = l.r1, l.r2
	local full = one + two
	local dist = max(d.Magnitude, 1e-3)
	local way = d / dist
	-- Стоящая лапа не достаёт до дороги: осядет корпус, а не лапа повиснет.
	local step = s and s.steps[l.name]
	if s and (s.firm or step and (step.on or step.w > 0.7)) then
		local flat, reach = d.X * d.X + d.Z * d.Z, 0.965 * full
		local near = max(l.down1 * (if s.firm then 1.1 else 1.5), sqrt(max(0, ((if s.firm then 0.42 else 0.62) * full) ^ 2 - flat)))
		s.lack = max(s.lack, -d.Y - sqrt(max(0.05 * full * full, reach * reach - flat)))
		s.tight = if s.firm or step and step.on then max(s.tight, near + d.Y) else s.tight -- тело опустилось ниже, чем складывается нога
	end
	-- У предела колено не щёлкает: последние проценты длины нога добирает плавно.
	local soft = full * (if firm then 0.985 else 0.9) -- firm: держит груз, конечность вытянута до конца
	if dist > soft then
		dist = soft + (full * 0.992 - soft) * (1 - exp((soft - dist) / (full * 0.992 - soft)))
	end
	-- Складывается не туже 32 градусов.
	local least = sqrt(one * one + two * two - 2 * one * two * 0.85)
	if dist < least * 1.1 then
		dist = least + 0.1 * least * exp((dist - least * 1.1) / (0.1 * least))
	end
	local pole = swing(l.way, way, l.pole)
	pole = (pole - way * pole:Dot(way)).Unit
	if up then -- локоть кверху: предплечье и манжета не под дорогой
		local high = base:VectorToObjectSpace(up)
		pole = (pole + high - way * high:Dot(way)).Unit
	end
	if held then
		-- Рука над головой: там локоть по правилу покоя крутится волчком. Он едет за прошлым кадром и возвращается к правилу постепенно.
		if held[5] then
			local was = swing(held[5], way, held[6])
			was = (was - way * was:Dot(way)).Unit
			local off = math.atan2(way:Dot(was:Cross(pole)), was:Dot(pole))
			local most = 0.06 + 0.3 * clamp((way:Dot(l.way) + 0.9) / 0.6, 0, 1)
			pole = CFrame.fromAxisAngle(way, clamp(off, -most, most)):VectorToWorldSpace(was)
		end
		held[5], held[6] = way, pole
	end
	local c = clamp((one * one + dist * dist - two * two) / (2 * one * dist), -1, 1)
	local knee = way * (one * c) + pole * (one * sqrt(1 - c * c))
	local n = way:Cross(pole)
	local r1 = frame(knee.Unit, n) * l.rest1
	local r2 = frame((way * dist - knee).Unit, n) * l.rest2
	return euler(r1), euler(r1:Inverse() * r2), base.Rotation * r2, max(0, asked - (way * dist).Y)
end
-- Насколько щиколотка выше дороги, когда стопа повёрнута на turn * tilt, и на сколько она отъехала, перекатываясь через нижнюю точку.
function Hunt.stand(l: any, turn: CFrame, tilt: CFrame): (number, Vector3)
	local best, spot = 1e9, V3(0, -l.a.Y, 0)
	local up = tilt:VectorToObjectSpace(Vector3.yAxis)
	if l.sole then
		for _, q in l.sole do
			local y = up:Dot(q)
			if y < best then
				best, spot = y, q
			end
		end
	else
		best = up:Dot(spot)
	end
	local d = turn * (spot - tilt * spot)
	return -best, V3(d.X, 0, d.Z)
end
-- Поворот: ось на угол. Около пол-оборота кратчайший путь перескакивает на другую сторону, поэтому берём тот, что ближе к прошлому кадру (was).
local function spin(r: CFrame, was: Vector3?): Vector3
	local axis, angle = r:ToAxisAngle()
	local v = axis * angle
	if was and angle ~= 0 then
		local other = axis * (angle - TAU * math.sign(angle))
		if (other - was).Magnitude < (v - was).Magnitude and other.Magnitude < 4.2 then
			return other
		end
	end
	return v
end
local function turn(v: Vector3): CFrame
	local angle = v.Magnitude
	return if angle < 1e-5 then CFrame.identity else CFrame.fromAxisAngle(v / angle, angle)
end
-- Стопа: want её поворот, shank голень. К пределу щиколотка подходит плавно и дальше 1,7 не выворачивается. Второе значение: встала ли, как просили.
-- held помнит повороты прошлого кадра у руки, которая держит: без него кисть у предела перекидывалась через сустав.
function Hunt.ankle(shank: CFrame, want: CFrame, held: any): (Vector3, boolean)
	local r = shank:Inverse() * want
	local v = spin(r, held and held[4])
	if held then
		held[4] = v
	end
	local angle = v.Magnitude
	local over = angle - 1.25
	if over > 0 then
		return euler(turn(v / angle * (1.25 + 0.45 * (1 - exp(-over / 0.45))))), false
	end
	return euler(r), true
end

-- Кость на пути от одной позы к другой. k: от 0 до 1, i: номер кости в held.
function Hunt.blend(from: Vector3, to: Vector3, k: number, held: any, i: number?): Vector3
	local a, b = CFrame.fromEulerAnglesYXZ(from.X, from.Y, from.Z), CFrame.fromEulerAnglesYXZ(to.X, to.Y, to.Z)
	if not held or not i then
		return euler(a:Lerp(b, k))
	end
	local v = spin(a:Inverse() * b, held[i])
	held[i] = v
	return euler(a * turn(v * k))
end
-- Как сжимаются пальцы, когда рука берёт: поворот на правой руке, на левой зеркально.
Hunt.GRIP = { Fingers = V3(-0.55, 0, 0), Thumb = V3(-0.35, -0.35, 0) } :: { [string]: Vector3 }
Hunt.MANNER = MANNER
return Hunt
