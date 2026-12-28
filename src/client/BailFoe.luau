--!strict
-- Что делает хранитель, пока каюр спрыгивает (Bail). hit: бьёт по пустому сиденью, время от удара. fin: навис над каюром в валу, время от мига, когда тот обернулся.
-- Удары взяты у PairHit, здесь то, что отличается: за сиденьем никого нет, а рядом летит каюр, поэтому после касания лапа уходит вверх, а не вбок.
-- Пути в осях дороги от сиденья или от головы каюра: x в сторону ухода, y вверх, z назад.
local Rig = require(script.Parent.Rig)
local Film = require(script.Parent.PairFilm)
local Kit = require(script.Parent.DiveKit)
local Hit = require(script.Parent.PairHit)

local Foe = {}
local V3, A = Vector3.new, CFrame.Angles
local clamp = math.clamp
local ease, track = Kit.ease, Film.track

type Keys = { { any } }
type Tip = { at: Vector3, path: Keys, k: Keys, turn: Keys?, yaw: Keys?, fist: Keys?, limb: (string | number)?, chain: { string }?, neck: { string }?, head: string?, point: Vector3 }
type Act = { body: { [string]: Keys }, bones: { [string]: Keys }?, solid: Keys?, tips: { Tip } }
-- gap: на сколько он позади сиденья, aside: насколько в стороне от него. back, over: то же от каюра в конце (иначе как у сиденья), tall: камера в конце шире и выше. cap: что стало со снежной шапкой, at: когда. from: какие кости открывают рот.
export type Foe = { gap: number, aside: number, back: number?, over: number?, tall: number?, away: number?, hit: Act, fin: Act, cap: string, at: number, shake: number? }

-- Берёт удар PairHit, меняя путь ударной точки.
local function like(id: string, path: { Keys }?, at: Vector3?): Act
	local way = Hit.WAY[id]
	local tips: { Tip } = {}
	for i, tip in way.tips do
		local copy = table.clone(tip) :: any
		copy.path, copy.at = if path and path[i] then path[i] else tip.path, at or tip.at
		tips[i] = copy
	end
	return { body = way.body, bones = way.bones, tips = tips }
end
local LEAN: { [string]: Keys } = { -- навис
	pitch = { { -0.5, 0 }, { -0.14, -0.12 }, { 0.55, -0.12 } },
	lift = { { -0.5, 0 }, { -0.14, -0.04 }, { 0.55, -0.04 } },
}

local FOE: { [string]: Foe } = {}
-- Йети: кулаком сверху, потом рявкает так, что шапку сдувает.
FOE.yeti_king = {
	gap = 16, aside = -15.5, back = 21, over = -5, tall = 0.6, away = 0.4, cap = "blow", at = 0, shake = 0.05,
	hit = {
		body = {
			chestY = { { -0.7, 0 }, { -0.28, 0.4 }, { -0.1, 0.4 }, { 0.03, -0.45 }, { 0.2, -0.4 }, { 0.5, 0 } },
			pitch = { { -0.6, 0 }, { -0.25, 0.06 }, { 0.02, -0.16 }, { 0.2, -0.14 }, { 0.5, 0 } },
			roll = { { -0.6, 0 }, { -0.25, 0.08 }, { 0.02, -0.1 }, { 0.5, 0 } },
			jaw = { { -0.12, 0 }, { 0.02, -0.55 }, { 0.2, -0.5 }, { 0.5, 0 } },
		},
		tips = { {
			at = V3(0, 0, 0), limb = 1, point = V3(0, -2.2, -3.1),
			path = { { -0.62, V3(-10, 17, 9) }, { -0.34, V3(-11, 24, 9) }, { -0.18, V3(-9, 23, 7) }, { -0.09, V3(-5, 16, 4) }, { -0.03, V3(-1.5, 7, 1) }, { 0, V3(0, 2.4, 0) }, { 0.05, V3(0.2, 1.9, 0) }, { 0.11, V3(-0.5, 4.6, 0.5) }, { 0.26, V3(-4, 14, 3) }, { 0.55, V3(-9, 10, 8) } },
			turn = { { -0.6, 0 }, { -0.25, 0.7 }, { -0.05, -0.6 }, { 0, -1.2 }, { 0.1, -1.1 }, { 0.3, -0.4 }, { 0.55, 0 } },
			yaw = { { -0.3, 0 }, { 0, -0.9 } }, fist = { { -0.5, 0 }, { -0.3, 0.85 } },
			k = { { -0.62, 0 }, { -0.35, 1 }, { 0.25, 1 }, { 0.6, 0 } },
		} },
	},
	fin = {
		body = {
			pitch = { { -0.47, 0 }, { -0.16, -0.18 }, { -0.04, -0.12 }, { 0.07, -0.28 } },
			neck = { { -0.47, 0 }, { -0.16, -0.28 }, { -0.04, 0 }, { 0.07, -0.1 } },
			head = { { -0.47, 0 }, { -0.16, -0.1 }, { -0.04, 0.1 }, { 0.07, 0.45 } },
			lift = { { -0.47, 0 }, { -0.12, -0.05 } }, jaw = { { -0.02, 0 }, { 0.07, -0.95 } }, ears = { { 0, 0 }, { 0.07, -0.6 } },
		},
		tips = {},
	},
}
-- Леший: щелбан по пустому сиденью, потом набирает воздуха в три приёма и чихает листьями.
FOE.forest_leshy = {
	gap = 17.5, aside = -1.5, back = 27, over = -5, tall = 1, cap = "blow", at = 0.06,
	hit = like("forest_leshy"),
	fin = {
		body = {
			pitch = { { -0.5, 0 }, { -0.36, -0.12 }, { -0.28, -0.02 }, { -0.2, -0.08 }, { -0.04, 0.12 }, { 0.07, -0.34 }, { 0.2, -0.28 }, { 0.5, -0.12 } },
			neck = { { -0.5, 0 }, { -0.36, -0.2 }, { -0.28, 0.12 }, { -0.2, 0 }, { -0.04, 0.45 }, { 0.07, -0.5 }, { 0.22, -0.4 }, { 0.5, -0.2 } },
			head = { { -0.5, 0 }, { -0.28, 0.15 }, { -0.2, 0 }, { -0.04, 0.35 }, { 0.07, -0.35 }, { 0.22, -0.1 }, { 0.5, 0 } },
			jaw = { { -0.4, 0 }, { -0.28, -0.25 }, { -0.2, -0.1 }, { -0.04, -0.45 }, { 0.06, -0.9 }, { 0.2, -0.3 }, { 0.5, -0.1 } },
			tilt = { { 0.12, 0 }, { 0.2, 0.2 }, { 0.3, -0.18 }, { 0.4, 0.12 }, { 0.5, 0 } }, -- трясёт головой
		},
		tips = {},
	},
}
-- Диметродон: клюёт носом сиденье и подбрасывает задок, потом тычет каюра носом поглубже в снег.
FOE.crystal_dimetrodon = {
	gap = 21.5, aside = -1, tall = 0.8, away = 0.5, cap = "press", at = 0.1,
	hit = like("crystal_dimetrodon", { { { -0.75, V3(0, 14, 5) }, { -0.42, V3(-1, 17.5, 6) }, { -0.2, V3(-0.6, 11, 3.6) }, { -0.07, V3(0, 4, 1.4) }, { 0, V3(0, 1, 0) }, { 0.05, V3(0, 0.7, 0) }, { 0.14, V3(-0.6, 8, 1) }, { 0.26, V3(-1, 15, 3) }, { 0.45, V3(0, 16, 5) }, { 0.9, V3(0, 14, 8) } } }),
	fin = {
		body = LEAN,
		tips = { {
			at = V3(0, 0, 0), neck = { "Neck" }, head = "Head", chain = { "Neck", "Head" }, point = V3(0, -1.6, -2.95),
			path = { { -0.5, V3(0, 12, 6) }, { -0.22, V3(-0.5, 3.6, 1.4) }, { -0.12, V3(0.3, 2.6, 0.9) }, { -0.03, V3(-0.3, 4.4, 1.5) }, { 0.1, V3(0, 1, 0) }, { 0.24, V3(0, -0.8, 0) }, { 0.32, V3(0, -0.6, 0) }, { 0.44, V3(-2.6, 1.9, 0.6) }, { 0.52, V3(-2.9, 1.3, 0.4) }, { 0.6, V3(-2.6, 1.8, 0.6) } },
			turn = { { -0.5, -0.3 }, { -0.1, -0.7 }, { 0.1, -1 }, { 0.6, -1 } },
			k = { { -0.5, 0 }, { -0.25, 1 } },
		} },
	},
}
-- Аммит: цапнула пустое сиденье и мотнула сани, потом обнюхала каюра и откусила с него шапку.
FOE.dune_ammit = {
	gap = 19.5, aside = -1, tall = 0.8, away = 0.55, cap = "eat", at = 0.07,
	hit = like("dune_ammit", { { { -0.75, V3(0, 15, 8) }, { -0.36, V3(-0.8, 16, 12) }, { -0.16, V3(-0.4, 7, 5) }, { 0, V3(0, 0.6, 0) }, { 0.06, V3(0.5, 0.4, 0) }, { 0.12, V3(-0.6, 0.9, 0) }, { 0.18, V3(0.3, 1.4, 0) }, { 0.3, V3(-0.6, 9, 3) }, { 0.6, V3(0, 14, 6) }, { 0.95, V3(0, 13, 7) } } }),
	fin = {
		body = LEAN,
		bones = { Jaw = { { -0.35, 0 }, { -0.25, -0.15 }, { -0.18, 0 }, { -0.1, -0.15 }, { 0, -0.8 }, { 0.07, 0.02 }, { 0.2, 0 }, { 0.27, -0.3 }, { 0.34, 0 }, { 0.41, -0.3 }, { 0.48, 0 } } },
		tips = { {
			at = V3(0, 0, 0), chain = { "Neck", "Head" }, point = V3(0, -0.65, -2.5),
			path = { { -0.5, V3(0, 12, 6) }, { -0.24, V3(-0.6, 3.4, 1.4) }, { -0.14, V3(0.5, 2.8, 1) }, { -0.02, V3(0, 5, 1.6) }, { 0.07, V3(0, 1.5, 0.2) }, { 0.13, V3(0, 1.4, 0.3) }, { 0.28, V3(-3.2, 4, 0.6) }, { 0.38, V3(-3, 3.4, 0.4) }, { 0.48, V3(-3.3, 4, 0.7) }, { 0.6, V3(-3, 3.5, 0.5) } },
			k = { { -0.5, 0 }, { -0.26, 1 } },
		} },
	},
}
-- Кракен: хлыст щупальцем сверху, потом кладёт каюру на голову крем и прихлопывает.
-- Бьёт дальним щупальцем: ближнее закрыло бы каюра.
FOE.candy_kraken = {
	gap = 22, aside = -1, cap = "cream", at = 0.1,
	hit = like("candy_kraken", { { { -0.85, V3(-8, 20, 14) }, { -0.45, V3(-6, 26, 14) }, { -0.24, V3(-3, 25, 11) }, { -0.09, V3(0, 11, 4) }, { 0, V3(0, 0.4, 0) }, { 0.06, V3(-0.3, 0.2, 0) }, { 0.16, V3(-3, 9, 3) }, { 0.32, V3(-6, 20, 8) }, { 0.9, V3(-12, 24, 14) } } }, V3(0, 0, 0)),
	fin = {
		body = {
			pitch = { { -0.5, 0 }, { -0.1, -0.05 }, { 0.5, -0.05 } }, jaw = { { 0.05, 0 }, { 0.16, -0.55 }, { 0.5, -0.45 } },
			tilt = { { -0.3, 0 }, { 0, 0.2 }, { 0.2, -0.2 }, { 0.5, 0.15 } },
		},
		tips = { {
			at = V3(0, 0, 0), chain = { "TentBR", "TentBR2", "TentBR3" }, point = V3(0.6, 2.2, -0.2),
			path = { { -0.5, V3(12, 20, 12) }, { -0.2, V3(3, 10, 4) }, { -0.04, V3(0.4, 6.5, 0.6) }, { 0.1, V3(0, 1.5, 0) }, { 0.24, V3(0, -0.2, 0) }, { 0.32, V3(0.3, 3.4, 0.4) }, { 0.4, V3(0, 1.6, 0) }, { 0.5, V3(0.6, 4.6, 0.8) }, { 0.6, V3(1, 5.4, 1) } },
			k = { { -0.5, 0 }, { -0.22, 1 } },
		} },
	},
}
-- Дракон: пинок, потом набрал воздуха дохнуть огнём, а вышел один дым: каюр в саже.
FOE.inferno_dragon = {
	gap = 16.5, aside = -1.5, back = 23, over = -3, tall = 1, away = 0.12, cap = "soot", at = 0.04,
	hit = like("inferno_dragon", { { { -0.75, V3(-2, -1, 8) }, { -0.4, V3(-1.5, 3.5, 13) }, { -0.2, V3(-1.2, 4.6, 14) }, { -0.08, V3(-0.5, 2.8, 6) }, { 0, V3(0, 1.2, 0.4) }, { 0.06, V3(0, 2.6, -0.6) }, { 0.16, V3(-0.6, 9, -0.6) }, { 0.32, V3(-1, 9.5, 2) }, { 0.6, V3(-1.6, 2.5, 6) }, { 0.8, V3(-2.2, -1, 8) } } }),
	fin = {
		body = {
			pitch = { { -0.5, 0 }, { -0.3, -0.08 }, { -0.05, 0.08 }, { 0.05, -0.16 }, { 0.3, -0.12 }, { 0.5, -0.1 } },
			neck = { { -0.5, 0 }, { -0.3, -0.3 }, { -0.05, 0.25 }, { 0.05, -0.35 }, { 0.3, -0.3 }, { 0.5, -0.25 } },
			head = { { -0.5, 0 }, { -0.05, 0.2 }, { 0.05, -0.1 }, { 0.5, -0.1 } },
			jaw = { { -0.3, 0 }, { -0.05, -0.3 }, { 0.04, -0.9 }, { 0.2, -0.8 }, { 0.28, -0.1 }, { 0.36, -0.35 }, { 0.44, -0.05 } }, -- икнул
			chest = { { -0.4, 0 }, { -0.05, 0.2 }, { 0.06, -0.15 }, { 0.5, 0 } },
			tilt = { { 0.2, 0 }, { 0.34, 0.3 }, { 0.5, 0.3 } }, spread = { { -0.4, 0 }, { -0.05, 0.8 }, { 0.1, 0.2 }, { 0.5, 0.2 } },
		},
		tips = { {
			at = V3(0, 0, 0), neck = { "Neck", "Neck2" }, head = "Head", point = V3(0, -0.7, -3),
			path = { { -0.5, V3(-2, 16, 12) }, { -0.3, V3(-2, 9, 8) }, { -0.05, V3(-2.4, 12, 11) }, { 0.05, V3(-1, 4.4, 5) }, { 0.2, V3(-1.2, 5, 5.6) }, { 0.3, V3(-1.2, 5.6, 6) }, { 0.36, V3(-1.2, 4.9, 5.6) }, { 0.6, V3(-1.5, 5.8, 6.4) } },
			k = { { -0.5, 0 }, { -0.3, 0.8 }, { -0.05, 1 } },
		} },
	},
}
-- Гидра: две головы клацнули мимо, средняя боднула сиденье. Потом крайние кидаются на каюра с двух сторон и бьются лбами.
FOE.toxic_hydra = {
	gap = 18, aside = -6, back = 22, over = -1, tall = 1, away = 0.4, cap = "bonk", at = 0.08,
	hit = like("toxic_hydra", { { { -1, V3(10, 20, 12) }, { -0.2, V3(11, 23, 14) }, { 0.6, V3(10, 21, 10) } }, nil :: any, { { -0.6, V3(0, 18, 9) }, { -0.3, V3(0, 19, 13) }, { -0.12, V3(0, 9, 6) }, { 0, V3(0, 0, 0) }, { 0.05, V3(0, -0.3, 0) }, { 0.16, V3(-0.4, 6, 0.6) }, { 0.45, V3(0, 17, 4) }, { 0.9, V3(0, 22, 8) } } }),
	fin = {
		body = LEAN,
		bones = {
			JawBL = { { -0.4, 0 }, { -0.15, -0.8 }, { 0.05, -0.6 }, { 0.09, 0 }, { 0.2, -0.5 }, { 0.5, -0.3 } },
			JawBR = { { -0.4, 0 }, { -0.12, -0.8 }, { 0.05, -0.6 }, { 0.09, 0 }, { 0.22, -0.5 }, { 0.5, -0.3 } },
			JawA = { { 0.06, 0 }, { 0.16, -0.7 }, { 0.5, -0.5 } },
		},
		tips = {
			{ at = V3(0, 2.4, 0), neck = { "NeckBR", "NeckBR2" }, head = "HeadBR", point = V3(0, -0.6, -2.9), path = { { -0.5, V3(10, 12, 7) }, { -0.2, V3(9, 6, 3) }, { -0.05, V3(7.5, 4, 1.6) }, { 0.08, V3(1, 0, 0.2) }, { 0.2, V3(5, 3, 2.4) }, { 0.32, V3(3.6, 4.6, 3) }, { 0.44, V3(5.4, 3.6, 3) }, { 0.6, V3(4.6, 4.4, 3) } }, k = { { -0.5, 0 }, { -0.22, 1 } } },
			{ at = V3(0, 2.4, 0), neck = { "NeckBL", "NeckBL2" }, head = "HeadBL", point = V3(0, -0.6, -2.9), path = { { -0.5, V3(-10, 12, 7) }, { -0.2, V3(-9, 6, 3) }, { -0.05, V3(-7.5, 4, 1.6) }, { 0.08, V3(-1, 0, 0.2) }, { 0.2, V3(-5, 3, 2.4) }, { 0.32, V3(-6, 4.6, 3) }, { 0.44, V3(-4.4, 3.4, 3) }, { 0.6, V3(-5, 4.4, 3) } }, k = { { -0.5, 0 }, { -0.22, 1 } } },
		},
	},
}
-- Тараска: шлёпает лапой по сиденью, потом бережно вдавливает каюра в сугроб.
FOE.void_tarasque = {
	gap = 29.5, aside = -7, back = 27, over = -4, tall = 1, away = 0.6, cap = "press", at = 0.12,
	hit = like("void_tarasque", { { { -0.85, V3(-10, -1, 8) }, { -0.45, V3(-9, 9, 9) }, { -0.22, V3(-7, 13, 7) }, { -0.09, V3(-3, 7, 3) }, { 0, V3(0, 1, 0) }, { 0.05, V3(0.2, 0.7, 0) }, { 0.16, V3(-2, 6, 1) }, { 0.38, V3(-5, 8, 3) }, { 0.65, V3(-7, 2.5, 6) }, { 0.9, V3(-10, -1, 8) } } }, V3(0, 0, 0)),
	fin = {
		body = {
			pitch = { { -0.5, 0 }, { -0.1, 0.03 }, { 0.2, -0.03 }, { 0.5, 0 } }, roll = { { -0.5, 0 }, { -0.1, -0.05 }, { 0.5, -0.03 } },
			neck = { { -0.5, 0 }, { -0.1, -0.2 }, { 0.5, -0.25 } }, head = { { -0.5, 0 }, { -0.15, 0.4 }, { 0.12, 0.3 }, { 0.5, 0.4 } }, tilt = { { -0.3, 0 }, { 0, 0.3 }, { 0.3, 0.3 }, { 0.42, -0.2 }, { 0.6, -0.2 } },
		},
		tips = { {
			at = V3(0, 0, 0), limb = "LegFR", point = V3(-0.9, -0.5, -2.9),
			path = { { -0.5, V3(4, 1, 8) }, { -0.2, V3(4, 8, 2.5) }, { -0.04, V3(1, 6.5, 0.4) }, { 0.12, V3(0, 1.2, 0) }, { 0.26, V3(0, -0.4, 0) }, { 0.32, V3(0, -0.2, 0) }, { 0.42, V3(2.6, 4.6, 1) }, { 0.6, V3(3, 4, 1) } },
			turn = { { -0.4, 0 }, { -0.1, 0.4 }, { 0.12, -0.1 }, { 0.46, 0.3 } },
			k = { { -0.5, 0 }, { -0.24, 1 } },
		} },
	},
}

FOE.candy_kraken.hit.tips[1].chain, FOE.candy_kraken.hit.tips[1].point = { "TentBL", "TentBL2", "TentBL3" }, V3(-0.6, 2.2, -0.2)
-- Ближняя голова гидры в удар не лезет: держится сзади и сверху.
FOE.toxic_hydra.hit.tips[1].at, FOE.toxic_hydra.hit.tips[1].k = Vector3.zero, { { -1, 0 }, { -0.6, 1 }, { 0.45, 1 }, { 0.85, 0 } }

function Foe.of(id: string): Foe
	return FOE[id] or FOE.yeti_king
end

local MIRROR = { roll = true, yaw = true, shift = true, chestY = true, look = true, tilt = true }
local function swap(name: string, m: number): string -- имя той же кости с другой стороны
	if m > 0 then
		return name
	end
	local a, b, c = string.match(name, "^(.-)([LR])(%d*)$")
	return if a then `{a}{if b == "L" then "R" else "L"}{c}` else name
end
local function goal(tip: Tip, q: number, m: number, at: CFrame): Vector3
	local v: Vector3 = tip.at + track(tip.path, q)
	return at * V3(v.X * m, v.Y, v.Z)
end
-- Поза: тело, рты, лапы. at: сиденье или голова каюра в осях дороги, m: в какую сторону тот ушёл. k: у чужого хранителя меньше.
function Foe.pose(rig: Rig.Rig, act: Act, q: number, m: number, at: CFrame, o: any)
	local a = rig.anim :: any
	for name, keys in act.body do
		o[name] += track(keys, q) * (if MIRROR[name] then m else 1)
	end
	local extra: { [string]: any }, clasp: { [any]: any } = {}, {}
	for name, keys in act.bones or {} do
		local at: any = track(keys, q)
		local v = if typeof(at) == "Vector3" then at else V3(at, 0, 0)
		extra[swap(name, m)] = { v.X, v.Y * m, v.Z * m, if act.solid then track(act.solid :: Keys, q) else nil } :: any -- solid: насколько поза кости вытесняет её пружину
	end
	for _, tip in act.tips do
		local k = track(tip.k, q)
		if tip.limb and k > 0.001 then
			local turn = at.Rotation * A(0, if tip.yaw then track(tip.yaw, q) * m else 0, 0) * A(if tip.turn then track(tip.turn, q) else 0, 0, 0)
			local p = tip.point
			clasp[if type(tip.limb) == "number" then tip.limb * m else swap(tip.limb, m)] =
				{ at = CFrame.new(goal(tip, q, m, at) - turn * (V3(p.X * m, p.Y, p.Z) * rig.scale)) * turn, k = clamp(k, 0, 1), fist = if tip.fist then track(tip.fist, q) else 0, free = true }
		end
	end
	a.extra, a.clasp = extra, clasp
end
-- После того, как встали кости: шеи и щупальца тянутся к своей точке.
function Foe.limbs(rig: Rig.Rig, act: Act, q: number, m: number, at: CFrame)
	for _, tip in act.tips do
		local k = clamp(track(tip.k, q), 0, 1)
		local p = tip.point
		if k > 0.001 and not tip.limb then
			local to, point = goal(tip, q, m, at), V3(p.X * m, p.Y, p.Z) * rig.scale
			if tip.neck and tip.head then
				local neck = {}
				for i, name in tip.neck do
					neck[i] = swap(name, m)
				end
				local head = swap(tip.head, m)
				local ahead = if tip.turn then at.Rotation * (A(track(tip.turn, q), 0, 0) * V3(0, 0, -1)) else at.Position - rig:node(head).Position
				Kit.bite({ rig = rig } :: any, neck, head, point, to, ahead.Unit, k)
			elseif tip.chain then
				local chain = {}
				for i, name in tip.chain do
					chain[i] = swap(name, m)
				end
				Kit.chain(rig, chain, point, to, k)
			end
		end
	end
end
-- Где сейчас ударная точка, для замера: сколько ей не хватило до цели.
function Foe.miss(rig: Rig.Rig, act: Act, q: number, m: number, at: CFrame): number
	local tip = act.tips[#act.tips]
	if not tip then
		return 0
	end
	local p = tip.point
	local name = if tip.head then swap(tip.head, m) elseif tip.chain then swap(tip.chain[#tip.chain], m) else nil
	return if name then (rig:node(name) * (V3(p.X * m, p.Y, p.Z) * rig.scale) - goal(tip, q, m, at)).Magnitude else 0
end

return Foe
