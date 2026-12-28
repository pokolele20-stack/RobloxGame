--!strict
-- Хранитель в смене мест: добегает до обрыва, видит стойку на руках и бросается вдогонку. У каждого из восьми свой способ, по телу.
-- Время g: 0 сани сорвались с края, секунды игры. Путь считается один раз, на старте: падает с тем же ускорением, что и сани, поэтому каюр и друг видят одно.
-- Поза по фазе T: -1..0 сжался у края, 0..1 летит, 1..2 приземлился и побежал.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shared = ReplicatedStorage:WaitForChild("Shared")
local Hills = require(Shared:WaitForChild("Hills"))
local Sim = require(Shared:WaitForChild("Sim"))
local Rig = require(script.Parent.Rig)
local Guard = require(script.Parent.Guard)
local Path = require(script.Parent.Path)
local Acting = require(script.Parent.Acting)
local Alive = require(script.Parent.Alive)
local Kit = require(script.Parent.DiveKit)
local Man = require(script.Parent.SnowMan)
local TrackView = require(script.Parent.TrackView)
local Fx = require(script.Parent.Fx)
local Sound = require(script.Parent.Sound)
local Make = require(script.Parent.Make)

local Chase = { rate = 1 } -- rate: насколько сейчас замедлена сцена
local V3, A = Vector3.new, CFrame.Angles
local sin, cos, pi, clamp, max, min, sqrt = math.sin, math.cos, math.pi, math.clamp, math.max, math.min, math.sqrt
local ease, gate = Kit.ease, Kit.gate

-- Кость со звёздочкой значит обе стороны: углы вокруг y и z у левой с обратным знаком. x больше нуля: вперёд и вверх, z: наружу.
-- F, M, B лапы передние, средние, задние: { вынос вперёд, в сторону, сгиб }. Счёт от стойки, у края и после касания они сами стоят на дороге.
type Pose = { [string]: any }
type Key = { any } -- { T, поза }. Чего в ключе нет, то идёт от прошлого ключа, где оно есть, к следующему; на краях ноль.
type Live = { o: any, extra: { [string]: { number } }, move: { [string]: CFrame }, T: number, swim: number, add: (string, number, number?, number?) -> (), paddle: (string, number, number, number) -> () }
type Way = {
	load: number, vy: number, land: number, -- сколько сжимается, с какой скоростью вверх отрывается, сколько приходит в себя
	heavy: number, -- сила удара о дорогу
	keys: { Key },
	turn: ((number) -> CFrame)?, mid: number?, -- поворот всего тела и на какой доле роста его ось
	live: ((Live) -> ())?,
	wings: boolean?, -- выходит из пике на крыльях
	ride: number?, -- до какой фазы ещё едет без лап
	lamp: Color3?, -- в тёмном мире свет сверху и спереди: видно морду и край тела
}
local WAY: { [string]: Way } = {
	-- Сгрёб край кулаками, выстрелил всем телом, гребёт лапами по воздуху и бьёт в дорогу двумя кулаками сверху.
	yeti_king = {
		load = 0.17, vy = 9, land = 0.62, heavy = 1.25,
		keys = {
			{ -0.55, { lift = -0.17, pitch = -0.2, chest = -0.12, neck = 0.1, head = 0.16, slide = 0.06, jaw = -0.25 } },
			{ -0.08, { lift = -0.21, pitch = -0.12, chest = -0.14, neck = 0.16, slide = 0.09, ["Cape*"] = { -0.2, 0, 0 } } },
			{ 0.06, { lift = 0.04, pitch = 0.5, chest = 0.2, neck = 0.1, head = -0.1, slide = 0, jaw = -0.95, ["Cape*"] = { -0.75, 0, 0.25 }, F = { 1.9, 0.25, 0.2 }, B = { -1, 0.1, 0.1 } } },
			{ 0.16, { pitch = 0.25, chest = 0.05, jaw = -1.05, F = { 1.3, 0.3, 0.4 }, B = { -0.3, 0.1, 0.5 } } },
			{ 0.34, { pitch = 0.02, chest = -0.1, neck = 0, ["Cape*"] = { -1.1, 0, 0.3 }, F = { 1.2, 0.3, 0.5 }, B = { 0.1, 0.15, 0.6 } } },
			{ 0.62, { pitch = -0.12, chest = -0.05, jaw = -0.8, F = { 1.4, 0.3, 0.5 }, B = { 0.2, 0.1, 0.5 } } },
			{ 0.8, { lift = 0.02, pitch = 0.3, chest = 0.25, neck = -0.1, head = 0, ["Cape*"] = { -1.2, 0, 0.35 }, F = { 2.6, 0.15, 0.7 }, B = { 0.5, 0.1, 0.3 } } },
			{ 0.98, { lift = 0, pitch = 0, chest = -0.02, F = { 0.5, 0.05, 0 }, B = { 0.35, 0, 0 } } },
			{ 1.16, { lift = -0.27, pitch = -0.3, chest = -0.26, neck = 0.26, head = 0.24, jaw = -0.9, F = { 0, 0, 0 }, B = { 0, 0, 0 } } },
			{ 1.34, { lift = -0.3, pitch = -0.2, chest = -0.18, neck = 0.1, jaw = -0.6, ["Cape*"] = { 0.35, 0, 0 } } },
			{ 1.66, { lift = 0.04, pitch = 0.07, chest = 0.08, neck = -0.06, ["Cape*"] = { -0.15, 0, 0 } } },
		},
		live = function(c)
			local on = gate(c.T, 0.08, 0.76, 0.08, 0.12)
			local w = c.swim
			c.paddle("Arm", w, 0.95 * on, 0.45 * on)
			c.paddle("Leg", w + pi, 0.5 * on, 0.3 * on)
			c.o.roll += 0.14 * sin(w + 0.6) * on
			c.o.chestY += 0.26 * sin(w) * on
			c.o.look -= 0.12 * sin(w) * on
			c.add("Beard", 0.4 * gate(c.T, 0.1, 0.9, 0.2, 0.1) + 0.12 * sin(w * 2) * on)
		end,
	},
	-- Кленовая крылатка: вывернулся, руки в стороны, один оборот вокруг ствола, листва по ветру, и ввинчивается корнями в дорогу.
	forest_leshy = {
		load = 0.17, vy = 10, land = 0.7, heavy = 1.1, mid = 0.3,
		keys = {
			{ -0.6, { lift = -0.12, chestY = 0.55, yaw = 0.25, pitch = -0.08, tilt = -0.2, ["Arm*1"] = { -0.3, -0.4, -0.2 }, ["Arm*2"] = { 0.3, -0.5, 0 } } },
			{ -0.08, { lift = -0.17, chestY = 0.8, yaw = 0.4, pitch = -0.12, ["Arm*1"] = { -0.4, -0.6, -0.3 } } },
			{ 0.08, { lift = 0.05, chestY = -0.35, yaw = 0, pitch = 0.2, jaw = -0.7, ["Arm*1"] = { 0.3, 0.1, 0.55 }, ["Arm*2"] = { -0.35, 0.3, 0.1 }, ["Crown*"] = { 0.35, 0, 0 }, F = { 0.5, 0.2, 0 }, B = { -0.6, 0.2, 0 } } },
			{ 0.3, { chestY = -0.55, pitch = 0.05, tilt = 0.25, ["Arm*1"] = { 0, 0.35, 0.95 }, ["Arm*2"] = { -0.55, 0.55, 0.2 }, ["Moss*"] = { 0, 0, 1.1 }, ["CrownB*"] = { 0, 0, 0.7 }, ["CrownC*"] = { -0.3, 0, 0.6 }, Hive = { 0, 0, 0.9 }, Beard = { 0.2, 0, 0.5 }, Beard2 = { 0.1, 0, 0.6 }, F = { 0.3, 0.5, -0.2 }, B = { -0.3, 0.5, -0.2 } } },
			{ 0.7, { chestY = -0.3, tilt = 0.1, ["Arm*1"] = { 0.2, 0.2, 1.05 }, ["Arm*2"] = { -0.45, 0.4, 0.15 }, ["Moss*"] = { 0, 0, 1.2 }, ["CrownB*"] = { 0, 0, 0.8 }, ["CrownC*"] = { -0.3, 0, 0.7 }, CrownA = { -0.5, 0, 0 }, F = { -0.1, 0.45, 0 }, B = { 0.1, 0.45, 0 } } },
			{ 0.92, { lift = 0.04, chestY = 0.35, ["Arm*1"] = { 0.5, 0, 0.7 }, F = { 0.4, 0.3, 0 }, B = { 0.2, 0.3, 0 } } },
			{ 1.08, { lift = -0.16, chestY = 0.6, yaw = -0.35, pitch = -0.1, jaw = -0.8, ["Arm*1"] = { -0.4, 0.2, -0.35 }, ["Arm*2"] = { 0.5, 0, 0 }, ["CrownB*"] = { 0.6, 0, -0.35 }, ["CrownC*"] = { 0.6, 0, -0.3 }, CrownA = { 0.7, 0, 0 }, ["Moss*"] = { 0.3, 0, -0.4 }, Hive = { 0.6, 0, -0.5 }, Beard = { -0.4, 0, 0 }, F = { 0, 0, 0 }, B = { 0, 0, 0 } } },
			{ 1.3, { lift = -0.2, chestY = 0.25, yaw = -0.15, pitch = -0.14 } },
			{ 1.6, { lift = 0.03, chestY = -0.2, yaw = 0.06, ["CrownB*"] = { -0.25, 0, 0.12 }, CrownA = { -0.3, 0, 0 } } },
		},
		turn = function(T)
			return A(0, -2 * pi * min(1, T), 0)
		end,
		live = function(c)
			local on = gate(c.T, 0.12, 0.9, 0.12, 0.08)
			c.paddle("LegF", c.swim * 0.7, 0.3 * on, 0.15 * on)
			c.paddle("LegB", c.swim * 0.7 + 1.6, 0.3 * on, 0.15 * on)
			c.o.roll += 0.14 * sin(c.T * 8) * on
			c.add("Fingers*", 0.3 * sin(c.T * 26) * on)
			c.add("CrownB*", 0.16 * sin(c.T * 38) * on)
			c.add("CrownC*", 0.16 * sin(c.T * 38 + 1) * on)
		end,
	},
	-- Распластался белкой-летягой, шлёпнулся на брюхо и катится на нём, пока лапы не догонят.
	crystal_dimetrodon = {
		load = 0.15, vy = 12, land = 0.85, heavy = 0.95, ride = 1.42,
		keys = {
			{ -0.55, { lift = -0.12, pitch = 0.1, slide = 0.09, neck = -0.2, head = 0.2, tail = 0.5, chest = -0.1 } },
			{ -0.08, { lift = -0.15, pitch = 0.02, slide = 0.12, neck = -0.1, tail = 0.7 } },
			{ 0.08, { pitch = 0.45, chest = 0.12, neck = 0.2, head = -0.2, slide = 0, jaw = -0.6, tail = -0.5, F = { 1.1, 0.1, 0 }, B = { -1.1, 0.1, 0 } } },
			{ 0.26, { pitch = 0.12, neck = 0.1, jaw = -0.9, tail = 0.1, ["Sail*"] = { 0, 0, 0 }, F = { 0.5, 1, -0.2 }, B = { -0.5, 0.9, -0.2 } } },
			{ 0.6, { pitch = -0.02, neck = 0.25, head = 0.1, jaw = -1, tail = 0.35, F = { 0.4, 1.15, -0.1 }, B = { -0.4, 1.05, -0.1 } } },
			{ 0.9, { pitch = 0.1, chest = 0.12, neck = 0.45, head = 0.1, tail = 0.6, F = { 0.6, 0.95, 0 }, B = { -0.7, 0.85, 0 } } },
			{ 1.02, { lift = -0.27, pitch = 0.02, chest = -0.12, neck = 0.05, head = -0.15, jaw = -0.5, tail = -0.35, F = { 0.7, 0.9, 0 }, B = { -0.8, 0.8, 0 } } },
			{ 1.2, { lift = -0.23, pitch = 0.08, chest = 0.12, neck = 0.4, head = 0.1, jaw = -1, tail = 0.5, F = { 0.9, 0.7, 0 }, B = { -0.9, 0.7, 0 } } },
			{ 1.48, { lift = -0.26, pitch = -0.02, neck = 0.2, tail = 0.2, F = { 0, 0, 0 }, B = { 0, 0, 0 } } },
			{ 1.72, { lift = -0.05, pitch = 0.05, neck = 0, tail = 0 } },
		},
		live = function(c)
			local on = gate(c.T, 0.15, 0.95, 0.1, 0.05)
			c.o.roll += 0.2 * sin(c.T * 9) * on
			c.o.chestY += 0.12 * sin(c.T * 9 + 1) * on
			c.add("Tail", 0, 0.35 * sin(c.T * 14) * on)
			c.add("Tail2", 0, 0.4 * sin(c.T * 14 - 0.8) * on)
			c.add("Tail3", 0, 0.5 * sin(c.T * 14 - 1.6) * on)
			for i, name in { "SailA", "SailB", "SailC" } do
				c.add(name, 0, 0, 0.13 * sin(c.T * 30 - i) * on)
			end
			local ride = gate(c.T, 1.05, 1.5, 0.06, 0.15)
			c.o.look += 0.22 * sin(c.T * 26) * ride
			c.o.roll += 0.07 * sin(c.T * 26 + 1) * ride
		end,
	},
	-- Сорвался с края боком, раскинул лапы, кувыркнулся спиной вниз и вывернулся по-кошачьи: сначала перед, потом зад, хвост крутится навстречу.
	dune_ammit = {
		load = 0.15, vy = 11, land = 0.6, heavy = 1.15, mid = 0.45,
		keys = {
			{ -0.6, { lift = -0.05, roll = -0.12, pitch = -0.1, neck = 0.1, look = 0.3, ears = 1, ["Mane*"] = { 0, 0, 0.3 } } },
			{ -0.1, { lift = -0.14, roll = 0.18, pitch = -0.2, neck = 0.3, look = -0.2, jaw = -0.9 } },
			{ 0.1, { pitch = 0.1, chest = 0.1, neck = 0.3, jaw = -1.1, look = 0, roll = 0, chestZ = 0, F = { 1, 0.1, 0 }, B = { -1.1, 0.1, 0 } } },
			{ 0.3, { chest = 0.1, neck = 0.3, chestZ = -0.75, jaw = -1.1, ["Mane*"] = { 0, 0, 0.6 }, F = { 0.7, 0.75, -0.1 }, B = { -0.6, 0.7, 0 } } },
			{ 0.5, { chest = 0.12, chestZ = -0.95, neck = 0.35, jaw = -1, F = { 0.6, 0.95, 0 }, B = { -0.7, 0.85, 0 } } },
			{ 0.74, { chest = 0.05, chestZ = 0.1, neck = 0.25, jaw = -0.9, F = { 1, 0.5, 0.1 }, B = { -0.2, 0.4, 0.2 } } },
			{ 0.92, { pitch = -0.12, neck = 0.25, tail = 0.6, F = { 0.5, 0.05, 0 }, B = { 0.5, 0.05, 0 } } },
			{ 1.08, { lift = -0.2, pitch = -0.12, chest = -0.2, neck = 0.35, head = 0.1, jaw = -0.8, tail = 0.8, ears = -0.8, F = { 0, 0, 0 }, B = { 0, 0, 0 } } },
			{ 1.3, { lift = -0.24, pitch = -0.04, neck = 0.1, tail = 0.2, ["Mane*"] = { 0.3, 0, 0.5 } } },
			{ 1.62, { lift = 0.03, pitch = 0.04, neck = -0.05 } },
		},
		turn = function(T) -- зад докручивает позже груди (chestZ), в сумме полный оборот
			return A(0, 0, 2 * pi * (0.45 * ease(T / 0.4) + 0.55 * ease((T - 0.32) / 0.48)))
		end,
		live = function(c)
			local on = gate(c.T, 0.08, 0.8, 0.08, 0.1)
			c.paddle("LegF", c.swim, 0.25 * on, 0.15 * on)
			c.paddle("LegB", c.swim + 2, 0.25 * on, 0.15 * on)
			for i, name in { "Tail", "Tail2", "Tail3" } do
				c.add(name, 0.55 * cos(c.T * 14 - i * 0.6) * on, -0.75 * sin(c.T * 14 - i * 0.6) * on)
			end
			c.add("Crown", 0.25 * sin(c.T * 24) * on)
		end,
	},
	-- Рогатка: упёрлась задними щупальцами в край, вытянулась за обрыв, щёлк, летит кальмаром, раскрывается зонтом и шлёпается желе.
	candy_kraken = {
		load = 0.2, vy = 14, land = 0.8, heavy = 0.9, mid = 0.35,
		keys = {
			{ -0.66, { lift = -0.12, pitch = 0.2, slide = 0.16, arms = 0.2, Mantle = { 0.3, 0, 0 }, ["TentB*"] = { 0, 0.4, -0.5 } } },
			{ -0.42, { lift = -0.17, pitch = 0.28, slide = 0.24, Mantle = { 0.45, 0, 0 }, ["TentB*"] = { 0, 0.6, -0.8 }, ["TentB*2"] = { 0, 0, 0.6 }, jaw = -0.2 } },
			{ 0.06, { lift = 0, pitch = -0.5, slide = -0.1, jaw = -0.9, Mantle = { -0.35, 0, 0 }, ["TentA*"] = { -1.1, 0, 0 }, ["TentB*"] = { -0.7, -0.7, -0.6 }, ["TentB*2"] = { -0.3, -0.5, 0 }, ["TentC*"] = { -0.3, -0.9, 0.2 }, ["TentC*2"] = { 0, -0.4, 0 }, ["TentD*"] = { 0.5, 0, 0 } } },
			{ 0.32, { pitch = -0.75, slide = 0, Mantle = { -0.2, 0, 0 }, ["TentA*"] = { -1.7, 0, 0 }, ["TentB*"] = { -1.0, -1.0, -0.9 }, ["TentC*"] = { -0.4, -1.2, 0.1 }, ["TentD*"] = { 0.7, 0, 0 }, ["TentD*2"] = { 0.3, 0, 0 } } },
			{ 0.58, { pitch = -0.1, jaw = -0.5, Mantle = { 0.25, 0, 0 }, ["TentA*"] = { 0.5, 0, 0.4 }, ["TentA*2"] = { 0.4, 0, 0 }, ["TentB*"] = { 0, 0, 0.5 }, ["TentB*2"] = { 0, 0, -0.5 }, ["TentC*"] = { 0, 0, 0.7 }, ["TentD*"] = { -0.7, 0, 0 }, ["TentD*2"] = { -0.4, 0, 0 } } },
			{ 0.9, { pitch = 0.1, Mantle = { 0.15, 0, 0 }, ["TentA*"] = { 0.7, 0, 0.5 }, ["TentB*"] = { 0, 0, 0.6 }, ["TentC*"] = { 0, 0, 0.8 }, ["TentD*"] = { -0.9, 0, 0 } } },
			{ 1.05, { lift = -0.13, pitch = -0.1, jaw = -0.9, Mantle = { -0.4, 0, 0 }, ["TentA*"] = { 0.1, 0, 0.1 }, ["TentB*"] = { 0.2, 0, -0.9 }, ["TentB*2"] = { 0.4, 0, -0.5 }, ["TentC*"] = { 0, 0, 0.1 }, ["TentD*"] = { 0, 0, 0 } } },
			{ 1.26, { lift = 0.1, pitch = 0.12, Mantle = { 0.35, 0, 0 }, ["TentB*"] = { -0.2, 0, 0.35 }, ["TentB*2"] = { 0, 0, 0.2 } } },
			{ 1.5, { lift = -0.06, pitch = -0.05, Mantle = { -0.2, 0, 0 }, ["TentB*"] = { 0, 0, -0.2 } } },
			{ 1.74, { lift = 0.02, Mantle = { 0.1, 0, 0 } } },
		},
		live = function(c)
			local on = gate(c.T, 0.1, 0.95, 0.12, 0.05)
			for i, name in { "TentA*2", "TentA*3", "TentC*2", "TentC*3", "TentD*2", "TentD*3", "TentB*3" } do
				c.add(name, 0.3 * sin(c.T * 17 - i * 0.9) * on, 0, 0.3 * cos(c.T * 17 - i * 0.9) * on)
			end
			c.o.roll += 0.5 * sin(c.T * 2 * pi) * gate(c.T, 0.05, 0.75, 0.2, 0.2)
			c.o.yaw += 0.25 * sin(c.T * 9) * on
			c.add("Fin*1", 0, 0, 0.6 * sin(c.T * 24) * on)
			c.add("Crown", 0.22 * sin(c.T * 20) * on)
		end,
	},
	-- Клюнул с края головой вниз со сложенными крыльями, у самой дороги распахнул их и вышел из пике над снегом.
	inferno_dragon = {
		load = 0.16, vy = 5, land = 0.75, heavy = 0.8, wings = true, mid = 0.35,
		keys = {
			{ -0.6, { lift = -0.08, pitch = 0.08, neck = 0.35, head = -0.3, slide = 0.06, beat = 1.1, spread = 1 } },
			{ -0.1, { lift = -0.14, pitch = -0.25, neck = -0.1, head = 0.1, slide = 0.04, beat = 1.3, spread = 1, tail = 0.5 } },
			{ 0.08, { pitch = -0.35, neck = -0.35, head = 0.05, slide = -0.05, beat = -0.6, spread = 0.4, jaw = -0.4, tail = 0.3, B = { -0.8, 0.05, 0.2 } } },
			{ 0.22, { neck = -0.55, head = -0.1, beat = 0.1, spread = 0, fold = 0, jaw = 0, tail = 0.1, B = { -1.2, 0.05, 0.3 } } },
			{ 0.55, { neck = -0.5, tail = 0, B = { -1.2, 0.05, 0.4 } } },
			{ 0.68, { pitch = 0.1, neck = 0.1, head = -0.1, beat = 0.9, spread = 1, jaw = -1, tail = -0.4, B = { 0.4, 0.1, 0.5 } } },
			{ 0.82, { pitch = 0.35, neck = 0.15, beat = 0.55, B = { 0.7, 0.1, 0.1 } } },
			{ 0.95, { pitch = 0.3, beat = -0.9, tail = 0.2, B = { 0.4, 0, 0 } } },
			{ 1.1, { lift = -0.12, pitch = -0.05, neck = -0.2, head = 0.15, beat = -0.6, spread = 1, jaw = -0.6, B = { 0, 0, 0 } } },
			{ 1.32, { lift = -0.12, pitch = -0.08, neck = 0.1, beat = 0.9, spread = 1 } },
			{ 1.62, { lift = 0.02, neck = 0, beat = -0.3, spread = 0.5 } },
		},
		turn = function(T)
			return A(-1.5 * gate(T, 0, 0.62, 0.3, 0.26), 0, 0)
		end,
		live = function(c)
			local dive = gate(c.T, 0.2, 0.62, 0.1, 0.08)
			c.o.roll += 0.3 * sin(c.T * 10) * dive
			-- Крылья прижаты к бокам и мелко дрожат на ветру. Четвёртое число: поза вместо прежней, а не поверх.
			local shut = gate(c.T, 0.1, 0.6, 0.14, 0.09)
			for i, y in { 1.35, 1.1, 0.6 } do
				local z = if i == 1 then -0.12 else 0.06 * sin(c.T * 60 - i)
				c.extra["WingL" .. i], c.extra["WingR" .. i] = { 0.05, y, -z, shut }, { 0.05, -y, z, shut }
			end
			c.move.WingL1, c.move.WingR1 = A(shut, 0, 0), A(shut, 0, 0) -- вдоль спины к хвосту
			for i, name in { "Tail", "Tail2", "Tail3", "Tail4" } do
				c.extra[name] = { (if i == 1 then 0.5 else 0.3) + 0.12 * sin(c.T * 18 - i), 0.2 * sin(c.T * 13 - i), 0, shut } -- хвост стрелой позади
			end
		end,
	},
	-- Три шеи тянут каждая в свою сторону, потом договариваются: приземляется на три подбородка, шеи пружинят, тело догоняет.
	toxic_hydra = {
		load = 0.17, vy = 11, land = 0.8, heavy = 1.1, ride = 1.2, lamp = Color3.fromHex("D8FFE0"),
		keys = {
			{ -0.55, { lift = -0.12, pitch = 0.12, slide = 0.08, ["NeckB*"] = { 0.4, -0.3, 0 }, NeckA = { 0.35, 0, 0 }, NeckA2 = { 0.3, 0, 0 }, tail = 0.4 } },
			{ -0.08, { lift = -0.18, pitch = 0.05, slide = 0.11, ["NeckB*"] = { 0.7, -0.4, 0 }, NeckA = { 0.5, 0, 0 }, tail = 0.6 } },
			{ 0.08, { lift = 0.03, pitch = 0.45, slide = -0.02, NeckA = { -0.7, 0, 0 }, NeckA2 = { -0.6, 0, 0 }, HeadA = { 0.3, 0, 0 }, JawA = { -0.8, 0, 0 }, ["NeckB*"] = { -0.8, 0.2, 0 }, ["NeckB*2"] = { -0.4, 0, 0 }, ["JawB*"] = { -0.7, 0, 0 }, tail = -0.4, F = { 1, 0.1, 0 }, B = { -1.1, 0.1, 0 } } },
			{ 0.32, { pitch = 0.15, NeckA = { 0.2, 0, 0 }, NeckA2 = { 0.1, 0, 0 }, HeadA = { 0, 0, 0 }, ["NeckB*"] = { -0.1, -0.4, -0.85 }, ["NeckB*2"] = { 0, -0.2, -0.4 }, ["HeadB*"] = { 0, 0.4, 0.8 }, tail = 0.2, F = { 0.6, 0.7, 0.2 }, B = { -0.4, 0.6, 0.2 } } },
			{ 0.66, { pitch = 0, NeckA = { 0.4, 0, 0 }, ["NeckB*"] = { 0, -0.3, -0.95 }, ["HeadB*"] = { 0, 0.3, 0.85 }, F = { 0.4, 0.8, 0.2 }, B = { -0.2, 0.7, 0.3 } } },
			{ 0.9, { pitch = -0.32, NeckA = { -0.75, 0, 0 }, NeckA2 = { -0.6, 0, 0 }, HeadA = { 0.9, 0, 0 }, JawA = { 0, 0, 0 }, ["NeckB*"] = { -0.7, 0.1, 0.1 }, ["NeckB*2"] = { -0.7, 0, 0 }, ["HeadB*"] = { 0.9, 0, 0 }, ["JawB*"] = { 0, 0, 0 }, tail = 0.8, F = { -0.4, 0.3, 0.9 }, B = { -0.2, 0.3, 0.8 } } },
			{ 1.02, { lift = 0.1, pitch = -0.42, NeckA = { -0.85, 0, 0 }, NeckA2 = { -0.5, 0, 0 }, HeadA = { 1.0, 0, 0 }, ["NeckB*"] = { -0.85, 0.2, 0 }, ["NeckB*2"] = { -0.55, 0, 0 }, ["HeadB*"] = { 1.0, 0, 0 }, F = { -0.4, 0.3, 0.9 }, B = { -0.2, 0.3, 0.8 } } },
			{ 1.18, { lift = -0.12, pitch = -0.3, NeckA = { -0.2, 0, 0 }, NeckA2 = { -1.1, 0, 0 }, HeadA = { 1.1, 0, 0 }, ["NeckB*"] = { -0.2, 0.5, 0 }, ["NeckB*2"] = { -1.1, 0, 0 }, ["HeadB*"] = { 1.1, 0, 0 }, tail = 0.9, F = { 0.3, 0.1, 0.2 }, B = { 0.2, 0.1, 0.2 } } },
			{ 1.4, { lift = -0.16, pitch = 0.04, NeckA = { 0.45, 0, 0 }, NeckA2 = { 0.3, 0, 0 }, HeadA = { -0.2, 0, 0 }, JawA = { -0.9, 0, 0 }, ["NeckB*"] = { 0.35, -0.3, 0 }, ["NeckB*2"] = { 0.3, 0, 0 }, ["HeadB*"] = { -0.2, 0, 0 }, ["JawB*"] = { -0.8, 0, 0 }, tail = 0, F = { 0, 0, 0 }, B = { 0, 0, 0 } } },
			{ 1.7, { lift = 0.03, pitch = 0.02, NeckA = { -0.08, 0, 0 } } },
		},
		live = function(c)
			local on = gate(c.T, 0.14, 0.8, 0.1, 0.1)
			local w = c.T * 15
			-- Каждая голова смотрит в свою сторону и спорит с остальными.
			c.add("NeckA", 0.2 * sin(w) * on, 0.35 * sin(w * 0.7) * on)
			c.add("HeadA", 0.3 * cos(w) * on, 0.4 * sin(w * 0.7 + 0.8) * on)
			c.add("NeckBL", 0.35 * sin(w + 2.1) * on)
			c.add("NeckBR", 0.35 * sin(w + 4.2) * on)
			c.add("HeadBL", 0.35 * cos(w + 2.1) * on)
			c.add("HeadBR", 0.35 * cos(w + 4.2) * on)
			for i, name in { "TailA", "TailBL", "TailBR" } do
				c.add(name, 0.5 * sin(w + i * 2.1) * on, 0.5 * cos(w + i * 2.1) * on)
				c.add(name .. "2", 0.3 * sin(w - 0.8 + i * 2.1) * on, 0.3 * cos(w - 0.8 + i * 2.1) * on)
			end
			c.paddle("LegF", c.swim * 0.9, 0.4 * on, 0.25 * on)
			c.paddle("LegB", c.swim * 0.9 + 2, 0.4 * on, 0.25 * on)
		end,
	},
	-- Бросился мордой вперёд, на шести лапах враспор, у вершины сжался в ядро, один оборот через голову и раскрылся перед самой дорогой.
	void_tarasque = {
		load = 0.18, vy = 9, land = 0.7, heavy = 1.4, mid = 0.48, lamp = Color3.fromHex("D9C8FF"),
		keys = {
			{ -0.6, { lift = -0.12, pitch = -0.08, neck = -0.2, head = 0.3, ears = -0.8 } },
			{ -0.06, { lift = -0.2, pitch = -0.16, slide = 0.05, neck = -0.3, head = 0.2, ["Ear*"] = { 0.6, 0, 0 }, tail = 0.5 } },
			{ 0.08, { lift = 0.02, slide = 0, pitch = 0.3, neck = 0.25, head = 0.1, jaw = -1.1, chest = 0.15, tail = -0.3, ["Mane*"] = { -0.3, 0, 0.5 }, F = { 1.3, 0.35, 0 }, M = { 0.1, 0.6, 0 }, B = { -1, 0.3, 0 } } },
			{ 0.18, { pitch = 0.1, neck = 0.3, jaw = -1.2, chest = 0.1, Tail = { 0.3, 0, 0 }, Tail2 = { 0.2, 0, 0 }, ["Mane*"] = { -0.3, 0, 0.6 }, F = { 1.1, 0.7, -0.1 }, M = { 0, 0.9, 0 }, B = { -0.7, 0.6, 0 } } },
			{ 0.3, { pitch = 0, neck = -1.1, head = -0.8, jaw = -0.1, chest = -0.5, Tail = { -0.9, 0, 0 }, Tail2 = { -0.8, 0, 0 }, Tail3 = { -0.7, 0, 0 }, Tail4 = { -0.5, 0, 0 }, ["Mane*"] = { 0.3, 0, -0.3 }, F = { 1.2, 0, 1.3 }, M = { 0.2, -0.2, 1.3 }, B = { 0.9, 0, 1.6 } } },
			{ 0.37, { neck = -1.1, head = -0.8, chest = -0.5, Tail = { -0.8, 0, 0 }, F = { 1.2, 0, 1.2 }, M = { 0.2, -0.1, 1.2 }, B = { 0.9, 0, 1.4 } } },
			{ 0.52, { pitch = -0.3, neck = 0.4, head = 0.1, jaw = -1.2, chest = -0.1, Tail = { 0.4, 0, 0 }, Tail2 = { 0.3, 0, 0 }, Tail3 = { 0, 0, 0 }, Tail4 = { 0, 0, 0 }, ["Mane*"] = { -0.4, 0, 0.7 }, F = { 1.3, 0.5, 0 }, M = { 0.2, 0.7, 0 }, B = { 0.2, 0.4, 0.2 } } },
			{ 0.76, { pitch = -0.22, neck = 0.25, jaw = -0.7, chest = 0.1, F = { 1.45, 0.25, 0 }, M = { 0.3, 0.45, 0 }, B = { 0, 0.3, 0 }, ["Mane*"] = { -0.1, 0, 0.3 } } },
			{ 0.98, { lift = 0, pitch = 0, F = { 0.5, 0.15, 0 }, M = { 0.1, 0.2, 0 }, B = { 0.4, 0.1, 0 } } },
			{ 1.14, { lift = -0.24, pitch = -0.1, chest = -0.12, neck = 0.3, head = 0.15, jaw = -1.1, tail = 0.7, ["Mane*"] = { 0.4, 0, -0.2 }, F = { 0, 0, 0 }, M = { 0, 0, 0 }, B = { 0, 0, 0 } } },
			{ 1.34, { lift = -0.2, neck = 0.2, jaw = -0.8, ["Mane*"] = { -0.2, 0, 0.5 } } },
			{ 1.66, { lift = 0.03, pitch = 0.04, neck = 0 } },
		},
		turn = function(T)
			return A(-2 * pi * ease((T - 0.17) / 0.4), 0, 0)
		end,
		live = function(c)
			c.add("Sun", 0, 0, 5 * clamp(c.T, 0, 1.6))
			local tuck = gate(c.T, 0.2, 0.5, 0.12, 0.15) -- морда к животу, пасть закрыта
			c.move.Neck, c.move.Head = A(-1.2 * tuck, 0, 0), A(-1.35 * tuck, 0, 0)
			c.extra.Jaw = { 0, 0, 0, tuck }
			local on = gate(c.T, 0.06, 0.22, 0.05, 0.08) + 0.7 * gate(c.T, 0.56, 1, 0.1, 0.1)
			for i, limb in { "LegF", "LegM", "LegB" } do
				c.paddle(limb, c.swim + i * 2.1, 0.3 * on, 0.2 * on)
			end
		end,
	},
}

---------------------------------------------------------------------------
-- Дорожки поз: по одной на величину
---------------------------------------------------------------------------
type Track = { { number } }
local TRACKS: { [string]: { [string]: Track } } = {}
local LIMBS = { F = true, M = true, B = true }
local function tracks(id: string): { [string]: Track }
	local done = TRACKS[id]
	if done then
		return done
	end
	local out: { [string]: Track } = {}
	local function put(name: string, t: number, v: number)
		local list = out[name]
		if not list then
			list = { { if LIMBS[string.split(name, "/")[1]] then 0 else -1, 0 } } -- лапы до отрыва стоят
			out[name] = list
		end
		table.insert(list, { t, v })
	end
	for _, key in WAY[id].keys do
		for name, v in key[2] do
			if type(v) == "table" then
				for i = 1, 3 do
					put((if LIMBS[name] then name else "+" .. name) .. "/" .. i, key[1], v[i])
				end
			else
				put(name, key[1], v)
			end
		end
	end
	for _, list in out do
		table.insert(list, { 2, 0 })
	end
	TRACKS[id] = out
	return out
end
local function value(k: any): number
	return k[2]
end
local function read(list: Track, t: number): number
	local n = #list
	if t <= list[1][1] or t >= list[n][1] then
		return 0
	end
	local i = 1
	while list[i + 1][1] <= t do
		i += 1
	end
	local w = list[i + 1][1] - list[i][1]
	return Acting.glide(list :: any, i, (t - list[i][1]) / w, w, value)
end

---------------------------------------------------------------------------
-- Путь
---------------------------------------------------------------------------
type Arc = { at: number, y: number, v: number, g: number }
type State = {
	way: Way, rig: Rig.Rig, hill: Hills.Hill, party: any, g: number, T: number,
	from: number, d0: number, speed: number, rim: number, come: number, -- откуда и куда добегает: место саней и своё, ход саней в полёте, g прихода
	go: number, hit: number, along: number, arcs: { Arc }, -- оторвался, коснулся, ход вперёд
	d: number, v: number, up: number?, air: boolean, long: { [string]: number }, lead: number, behind: number, pull: number, did: { [string]: boolean }, lamp: Part?,
}
local now: State? = nil
local EDGE = 0.3 -- к этому мигу он у края
local GO = 0.78 -- и отсюда прыгает
local PUSH = 0.07 -- столько длится толчок: лапы ещё на краю, тело уже набирает ход
local SLEW = 9.6 -- радиан в секунду экрана: суставы не щёлкают
local SWIM = 44 -- гребки: пока время в кадре тянется, они чаще, и на экране лапы не стоят

local function once(st: State, name: string, g: number): boolean
	if st.did[name] or st.g < g then
		return false
	end
	st.did[name] = true
	return true
end
local function ground(d: number): number
	return Path.frame(d, Guard.x).Position.Y
end
local function height(st: State, g: number): number
	local arc = st.arcs[1]
	for _, a in st.arcs do
		if g >= a.at then
			arc = a
		end
	end
	local t = g - arc.at
	return arc.y + arc.v * t - arc.g * t * t / 2
end

local function step(dt: number, s: Sim.State, lead: number): any
	local st = now :: State
	local way, hill = st.way, st.hill
	if s.d <= hill.land then
		st.g = (s.d - hill.lip) / st.speed
	else
		st.g = max(st.g, Hills.FLY) + dt
	end
	local g = st.g
	local was = st.d
	local up, flat, air = nil :: number?, 0, false
	if g < st.come then
		-- Бежит быстрее саней и тормозит у самого края.
		local x = clamp((s.d - st.from) / (hill.lip + st.come * st.speed - st.from), 0, 1)
		local far = hill.lip + st.come * st.speed - st.from
		local x2, x3 = x * x, x * x * x
		st.d = (2 * x3 - 3 * x2 + 1) * st.d0 + (x3 - 2 * x2 + x) * far + (3 * x2 - 2 * x3) * (st.rim - 0.012 * st.speed) + (x3 - x2) * far * 0.12
		st.T = -2
	elseif g < st.go then
		st.d = st.rim - 0.012 * st.speed * math.exp(-(g - st.come) / 0.1) -- юзом на последние полметра
		st.T = (g - st.go) / way.load
	elseif g < st.hit then
		-- Ход вперёд чуть подправляется: сани после касания едут не ровно, а сесть надо на своём месте за ними.
		if g < st.hit - 0.05 then
			local need = (s.d + s.v * (st.hit - max(g, Hills.FLY)) + st.speed * max(0, Hills.FLY - g) - 4 - st.lead - st.d) / (st.hit - g)
			st.along += clamp(need - st.along, -0.25 * st.speed, 0.25 * st.speed) * (1 - math.exp(-dt * 3))
		end
		st.d = if st.did.off then st.d + st.along * dt else st.rim + st.along * (g - st.go + PUSH / 2)
		up = height(st, g) - ground(st.d)
		air = true
		st.T = (g - st.go) / (st.hit - st.go)
		flat = ease((g - st.go) / 0.12) * (1 - ease((g - st.hit + 0.18) / 0.18))
	else
		-- На дороге: с того же хода плавно встаёт на своё место в погоне.
		st.T = 1 + (g - st.hit) / way.land
		air = st.T < (way.ride or 1)
		up = if air then 0 else nil
		lead = max(lead, st.behind * (1 - ease((g - st.hit - 1) / 1.2)))
		local own = s.d - st.d - 4
		local pull = 3.4
		st.v += ((lead - own) * -pull * pull - 2 * pull * (st.v - s.v)) * dt * ease((g - st.hit) / 0.3)
		st.d += max(st.v, 0.25 * s.v) * dt
		if st.T >= 2 and math.abs(lead - own) < 2 or g > st.hit + 3 then
			Chase.stop()
		end
	end
	st.air, st.up = air, up
	if st.lamp and now then
		local h = st.rig.height
		local heart = Chase.heart(st.rig, 0.4)
		st.lamp.Position = heart + ((workspace.CurrentCamera :: Camera).CFrame.Position - heart).Unit * h * 0.7 + Vector3.yAxis * h * 0.55
		;(st.lamp:FindFirstChildOfClass("PointLight") :: PointLight).Brightness = 6 * ease((g - st.come) / 0.3) * (1 - ease((st.T - 1.3) / 0.6))
	end
	if g < st.hit then
		st.v = if air then st.along else (st.d - was) / max(dt, 1e-3)
	end
	Chase.marks(st)
	local turn = if way.turn and st.T > 0 and st.T < 1.9 then way.turn(st.T) else nil
	return { d = st.d, up = up, flat = flat, mood = if air then "air" elseif g >= st.come and g < st.go then "idle" else nil, turn = turn, mid = (way.mid or 0.4) * st.rig.height }
end

-- Что видно и слышно вокруг: край крошится, дорога принимает удар.
function Chase.marks(st: State)
	local way, hill = st.way, st.hill
	local function at(d: number, x: number, y: number?): CFrame
		return Path.frame(d, Guard.x + x, y or 0)
	end
	local wide = st.rig.size.X * 0.32
	local tint = TrackView.ground(hill.lip - 10)
	local white = tint:Lerp(Color3.new(1, 1, 1), 0.7)
	local function dirt(p: BasePart)
		(p :: MeshPart).TextureID, p.Color = "", tint
	end
	local function crumble(count: number, power: number)
		local rim = at(hill.lip - 1, 0, 0.5)
		for side = -1, 1, 2 do
			Man.chunks((rim * CFrame.new(side * wide, 0, 0)).Position, count, power, 2.6, rim.Position.Y - hill.high, dirt)
		end
		Alive.chips(rim, rim.LookVector * 60, count)
	end
	if once(st, "skid", st.come - 0.1) then
		for side = -1, 1, 2 do
			Fx.burst(at(hill.lip - 6, side * wide, 0.6), 12, { color = white, color2 = tint, size = 5, life = 0.7, speed = 26, smoke = true, gravity = 20 })
		end
		Sound.play("snow_hit", 0.55, 0.8)
	end
	if once(st, "load", st.go - way.load * 0.75) then
		crumble(4, 10)
		Sound.play("smash", 0.8, 0.35)
	end
	if once(st, "go", st.go) then
		crumble(8, 24)
		Fx.burst(at(hill.lip - 2, 0, 1), 26, { color = white, color2 = tint, size = 7, life = 0.8, speed = 34, smoke = true, gravity = 16 })
		Sound.voice((Guard.rig :: Rig.Rig).id, "effort", nil, 0.7)
	end
	if way.wings and once(st, "open", st.arcs[#st.arcs].at) then
		Sound.play("near", 0.45, 1)
	end
	local function slam(power: number)
		local loud = clamp(1.25 - Guard.lead / 130, 0.3, 1) * power
		local hit = at(st.d + 0.1 * st.along, 0, 0.6) -- он летит вперёд, и снег из-под него тоже
		-- Снег веером: низкое кольцо вперёд и в стороны, следом столб.
		for i = -1, 1 do
			local a = i
			Fx.burst(hit * CFrame.new(sin(a) * wide * 1.3, 0.5, -cos(a) * wide * 1.3) * A(-0.45 * cos(a), 0, 0.5 * sin(a)), 17, { color = white, color2 = tint, size = 7 + 2 * power, life = 0.95, speed = 60 * power, spread = 34, smoke = true, gravity = 46 })
		end
		Fx.burst(hit, 16, { color = white, color2 = tint, size = 9, life = 1, speed = 30, smoke = true, gravity = 10 })
		for side = -1, 1, 2 do
			Man.chunks((hit * CFrame.new(side * wide, 1, 0)).Position, 6, 34 * power, 2.2, hit.Position.Y, dirt)
		end
		Alive.chips(hit, hit.LookVector * 70, 12)
		Alive.push(st.d, Guard.x, 90, 2.6)
		Fx.shake(5.2 * loud)
		Sound.play("smash", 0.42, loud)
		Sound.play("step", 0.4, loud)
	end
	if once(st, "hit", st.hit) then
		slam(way.heavy)
		-- Волна доходит до саней: подбросило сани, ездоков и упряжку.
		if st.party then
			st.party:bump(if Guard.x > 0 then -1 else 1, 0.42 * way.heavy * clamp(1.3 - Guard.lead / 120, 0.35, 1))
		end
	end
	if st.g > st.hit and st.g < st.hit + 0.35 and not st.did["trail" .. math.floor((st.g - st.hit) / 0.12)] then
		st.did["trail" .. math.floor((st.g - st.hit) / 0.12)] = true
		for side = -1, 1, 2 do
			Fx.burst(at(st.d + 0.05 * st.v, side * wide, 0.6) * A(0.5, 0, -0.4 * side), 13, { color = white, color2 = tint, size = 7, life = 0.7, speed = 36, spread = 18, smoke = true, gravity = 34 })
		end
	end
end

-- Сцена началась: rig хранителя, party наши сани. rein: поводья возьмёт этот игрок. Его камера встанет за санями, и хранитель первую секунду держится за ней целиком: иначе в кадре торчит бок без морды.
function Chase.start(hill: Hills.Hill, s: Sim.State, party: any, rein: boolean)
	local rig = Guard.rig
	local way = rig and WAY[rig.id]
	if not rig or not way then
		return
	end
	local speed = (hill.land - hill.lip) / Hills.FLY
	local pull = 2 * hill.drop / Hills.FLY ^ 2
	local rim = hill.lip - rig.size.Z * 0.4
	local d0 = s.d - Guard.lead - 4
	-- Издалека к своему мигу не успеть: бежит не быстрее двух ходов саней и приходит позже.
	local come = max(EDGE, (rim - d0) / (1.9 * speed) - (hill.lip - s.d) / speed)
	local go = max(GO, come + way.load + 0.06)
	local lead = 46 + max(0, Guard.reach() - 14)
	local behind = 0
	if rein then
		behind = 40 + 0.75 * max(rig.size.Z, (rig.full or rig.size).Z)
		lead = max(lead, behind)
	end
	local hit, arcs = go + 1.4, {} :: { Arc }
	local v = way.vy
	local top = ground(rim) + v * PUSH / 2
	for _ = 1, 8 do
		local d1 = hill.land + 0.93 * speed * (hit - Hills.FLY) - 4 - lead
		local deep = top - ground(max(d1, hill.land - 10))
		if way.wings then
			-- Пике под своим весом, потом крылья тормозят вдвое сильнее, чем тянет вниз.
			local brake = 2.2
			local t1 = (v + sqrt(v * v + 2 * (deep * pull - v * v / (2 * brake)) * brake / (1 + brake))) / pull
			local v1 = pull * t1 - v
			arcs = { { at = go, y = top, v = v, g = pull }, { at = go + t1, y = top + v * t1 - pull * t1 * t1 / 2, v = -v1, g = -pull * brake } }
			hit = go + t1 + v1 / (pull * brake)
		else
			arcs = { { at = go, y = top, v = v, g = pull } }
			hit = go + (v + sqrt(v * v + 2 * pull * deep)) / pull
		end
	end
	local d1 = hill.land + 0.93 * speed * (hit - Hills.FLY) - 4 - lead
	local along = (d1 - rim) / (hit - go + PUSH / 2)
	now = { way = way, rig = rig, hill = hill, party = party, g = -2, T = -2, from = s.d, d0 = d0, speed = speed, rim = rim, come = come, go = go, hit = hit, along = along, arcs = arcs, d = d0, v = s.v, air = false, long = {}, lead = lead, behind = behind, pull = pull, did = {} }
	for _, l in if rig.anim.b then rig.anim.b.legs else {} do
		(now :: State).long[l.name] = l.len
	end
	if way.lamp then
		local lamp = Make.part(V3(1, 1, 1), CFrame.new(0, 0, 0), way.lamp, Rig.root)
		lamp.Name, lamp.Transparency, lamp.CastShadow = "ChaseLamp", 1, false
		local light = Instance.new("PointLight")
		light.Color, light.Range, light.Brightness, light.Parent = way.lamp, 60, 0, lamp
		;(now :: State).lamp = lamp
	end
	Guard.act = step
end
function Chase.stop()
	local st = now
	now = nil
	Guard.act = nil
	if st then
		if st.lamp then
			st.lamp:Destroy()
		end
		local anim = st.rig.anim :: any
		anim.move, anim.extra, anim.limbs, anim.strike, anim.ease, anim.slew = nil, nil, nil, nil, nil, nil
		for _, node: any in st.rig.nodes do
			node.slew = nil
		end
	end
end
-- Когда удивляться и когда уже поздно.
function Chase.window(): (number, number)
	local st = now
	return if st then st.come + 0.03 else 0, if st then st.go - st.way.load else 0
end
function Chase.on(): boolean
	return now ~= nil
end
-- Середина тела и верх головы, как бы оно ни кувыркалось: для камеры и взглядов.
function Chase.heart(rig: Rig.Rig, k: number): Vector3
	return rig:node("Body").Position + Vector3.yAxis * rig.height * k
end
-- Для замера: фаза и время.
function Chase.clock(): (number?, number?, number?, number?, number?, boolean?)
	local st = now
	if not st then
		return nil, nil, nil, nil, nil, nil
	end
	return st.T, st.g, st.d, st.pull, ground(st.d) + (st.up or 0), st.air and (#st.arcs == 1 or st.g < st.arcs[2].at)
end

-- Поза поверх настроения. Зовётся из anim.tweak.
function Chase.pose(rig: Rig.Rig, o: any, foot: { [string]: { number } })
	local st = now
	if not st or rig ~= st.rig then
		return
	end
	local anim = rig.anim :: any
	anim.next = anim.t + 0.6 -- сам ничего не затевает
	anim.strike = if st.g >= st.come and st.g < st.go then true else nil -- у края лапы стоят
	anim.ease, anim.slew = 12, SLEW / Chase.rate
	local T = st.T
	if T <= -1 or T >= 2 then
		return
	end
	local list = tracks(rig.id)
	local w = ease((T + 1) / 0.4) * (1 - ease((T - 1.45) / 0.5))
	for _, name in { "lift", "pitch", "roll", "slide", "shift", "chest", "chestY", "chestZ", "neck", "head", "look", "tilt", "jaw", "ears", "tail", "spread", "beat", "fold", "arms", "yaw" } do
		o[name] *= 1 - w * (if T > 1 then 0.7 else 1)
	end
	-- Толчок: лапы держат край, тело уже идёт вперёд и вверх. С отрывом этот ход забирает путь.
	local h = rig.height
	local push = st.g - st.go + PUSH
	if push > 0 and T < 0 then
		o.slide -= st.along * push * push / (2 * PUSH) / h
		o.lift += st.way.vy * push * push / (2 * PUSH) / h
	elseif T >= 0 and not st.did.off then
		st.did.off = true -- дальше путь идёт шагами
		local last = anim.last
		if last["*side"] then
			last["*side"] += Vector3.new(st.along * PUSH / 2 / h, 0, 0)
			last["*body"] -= Vector3.new(st.way.vy * PUSH / 2 / h, 0, 0)
		end
	end
	-- Смену движения целиком ведут ключи: своя просадка и своё перетекание позы у зверя выключены.
	if st.air then
		anim.meltMood, anim.meltFast = "air", false
	elseif anim.mood == "air" then
		anim.hit += 3.2 + 0.8 * clamp(h / 8, 0.7, 2)
	end
	local extra: { [string]: { number } } = anim.extra or {}
	anim.extra = extra
	local move: { [string]: CFrame } = {}
	anim.move = move
	local function add(name: string, x: number, y: number?, z: number?)
		for side = -1, 1, 2 do
			local own = string.gsub(name, "%*", if side < 0 then "L" else "R")
			local mirror = if own == name then 1 else side
			if rig.index[own] then
				local was = extra[own] or { 0, 0, 0 }
				extra[own] = { was[1] + x, was[2] + (y or 0) * mirror, was[3] + (z or 0) * mirror }
			end
			if own == name then
				break
			end
		end
	end
	-- Гребок: левая и правая навстречу друг другу.
	local function paddle(limb: string, phase: number, swing: number, fold: number)
		for side = -1, 1, 2 do
			local own = limb .. (if side < 0 then "L" else "R")
			add(own .. "1", side * swing * sin(phase))
			add(own .. "2", -side * fold * cos(phase) * (if string.sub(limb, 1, 1) == "A" or limb == "LegF" then -1 else 1))
		end
	end
	anim.limbs = true
	local air = if st.air then ease(T / 0.05) else 0
	local gone, rise = st.along * (st.g - st.go + PUSH / 2) / h, st.way.vy * (st.g - st.go + PUSH / 2) / h
	for name, f in foot do
		if st.air then -- отрываясь, лапы ещё тянутся к краю
			local long = h / (st.long[name] or h)
			f[1], f[2], f[3] = 0.08 * air - rise * long * (1 - air), gone * long * (1 - air), 0
		end
		local kind = if string.sub(name, 1, 1) == "A" then "F" else string.sub(name, 4, 4)
		kind = if LIMBS[kind] then kind else "B"
		local x, y, z = list[kind .. "/1"], list[kind .. "/2"], list[kind .. "/3"]
		if x and T > 0 then
			local side = if string.sub(name, -1) == "L" then -1 else 1
			add(name .. "1", read(x, T), 0, read(y, T) * side)
			add(name .. "2", read(z, T) * (if kind == "B" then -1 else 1))
		end
	end
	for name, track in list do
		local head = string.sub(name, 1, 1)
		if head == "+" then
			local i = tonumber(string.sub(name, -1)) :: number
			local v = read(track, T)
			add(string.sub(name, 2, -3), if i == 1 then v else 0, if i == 2 then v else 0, if i == 3 then v else 0)
		elseif not LIMBS[head] or #name ~= 3 then
			o[name] += read(track, T)
		end
	end
	if st.way.live then
		st.way.live({ o = o, T = T, paddle = paddle, swim = SWIM * min(T, 0.3) + SWIM * 0.4 * max(T - 0.3, 0), add = add, extra = extra, move = move })
	end
end
Chase.WAY = WAY

return Chase
