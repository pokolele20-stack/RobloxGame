--!strict
-- Смена мест на горке: как второй сам перелезает на козлы, если друг вышел, и как прыжку удивляется каждый хранитель. Сами прыжки в SwapMoves. Показывает Swap.
-- Место: вбок, вверх и доля пути от козел (0) до задка (1). Поворот: кувырок вперёд, вокруг себя (0 лицом вперёд, pi назад, плюс через левое плечо), набок.
local Rig = require(script.Parent.Rig)
local Film = require(script.Parent.PairFilm)
local Kit = require(script.Parent.DiveKit)

local Ways = {}
local V3, A = Vector3.new, CFrame.Angles
local sin, pi = math.sin, math.pi
local flat, ease, gate = Film.flat, Kit.ease, Kit.gate

---------------------------------------------------------------------------
-- Позы
---------------------------------------------------------------------------
local FRONT = flat({ hip = { 1.5, 1.5 }, knee = { 1.4, 1.4 }, arm = { 1.1, 1.1 }, fold = 0.35, splay = 0.05, lean = 0.05 })
local BACK = flat({ hip = { 1.45, 1.35 }, knee = { 1.2, 1.05 }, arm = { 0.8, 1.25 }, folds = { 0.7, 1.35 }, wide = { 0.2, 0.3 }, twist = -0.12 })
Ways.FRONT, Ways.BACK = FRONT, BACK
local RISE = flat({ hip = { 0.75, 0.35 }, knee = { 1.05, 0.7 }, arm = { 0.9, 0.5 }, folds = { 0.5, 0.6 }, wide = { 0.8, 0.9 }, lean = 0.3, neck = 0.1 })
local TUCK = flat({ hip = { 1.9, 1.7 }, knee = { 2.0, 1.85 }, arm = { 1.5, 1.4 }, folds = { 0.7, 0.8 }, wide = { 0.5, 0.5 }, lean = 0.6, neck = 0.1 })
local OPEN = flat({ hip = { 1.25, 0.95 }, knee = { 0.7, 0.55 }, arm = { 1.7, 1.9 }, folds = { 0.25, 0.25 }, wide = { 1.1, 1.15 }, lean = 0.15, neck = -0.1 })
local HAUL = flat({ hip = { 1.85, 1.75 }, knee = { 1.7, 1.55 }, arm = { 1.15, 1.25 }, folds = { 1.0, 0.8 }, wide = { 0.3, 0.3 }, lean = 0.7, neck = 0.05 }) -- сел с поводьями и упёрся
local JOLT = flat({ hip = { 1.3, 1.45 }, knee = { 0.8, 1.0 }, arm = { 1.7, 1.5 }, folds = { 0.35, 0.35 }, wide = { 0.65, 0.65 }, lean = -0.15, neck = 0.2 })

-- { q, вбок, вверх, доля, кувырок, вокруг себя, набок, поза }
type Key = { any }
-- Сам перелезает на козлы: второй вышел. Рука на спинке, перешагнул, сел.
Ways.CLIMB = {
	{ 0, 0, 0, 1, 0, pi, 0, BACK }, { 0.32, 0.3, 1.7, 0.8, 0.35, 1.45 * pi, 0, RISE }, { 0.68, 0, 1.9, 0.32, 0.35, 1.95 * pi, 0, TUCK }, { 1.0, 0, 0.75, 0, 0, 2 * pi, 0, OPEN },
	{ 1.22, 0, -0.35, 0, 0.2, 2 * pi, 0, HAUL }, { 1.62, 0, 0.42, 0, -0.12, 2 * pi, 0.05, JOLT }, { 1.95, 0, -0.08, 0, 0.04, 2 * pi, 0, FRONT }, { 2.5, 0, 0, 0, 0, 2 * pi, 0, FRONT },
} :: { Key }

local function pick(keys: { Key }, i: number, q: number): number
	local one = {} :: { { any } }
	for j, k in keys do
		one[j] = { k[1], k[i] :: any }
	end
	return Film.track(one, q)
end
-- Поза и середина тела в санях. a: где она сидя на козлах, b: на задке.
function Ways.at(keys: { Key }, q: number, a: Vector3, b: Vector3): (Film.Flat, CFrame)
	local p = a:Lerp(b, pick(keys, 4, q)) + V3(pick(keys, 2, q), pick(keys, 3, q), 0)
	local list = {} :: { { any } }
	for j, k in keys do
		list[j] = { k[1], k[8] :: any }
	end
	return Film.poses(list, q), CFrame.new(p) * A(0, pick(keys, 6, q), 0) * A(-pick(keys, 5, q), 0, pick(keys, 7, q))
end

---------------------------------------------------------------------------
-- Хранитель это видит
---------------------------------------------------------------------------
Ways.WOW = 1.7 -- секунд
-- on: насколько он удивлён, t: секунд с начала, add: поправка к отдельной кости.
type Wow = (o: any, t: number, on: number, rig: Rig.Rig, add: (string, number, number?, number?) -> ()) -> ()
local WOW: { [string]: Wow } = {
	-- Хватается за голову.
	yeti_king = function(o, t, on, rig)
		o.jaw -= 0.8 * on
		o.head += 0.15 * on
		o.look += 0.28 * on * sin(t * 7)
		rig.anim.clasp = rig.anim.clasp or {}
		for side = -1, 1, 2 do
			local at = Kit.nose(rig) * CFrame.new(V3(side * 3.6, 2.4, 4.2) * rig.scale) * A(0.9, 0, side * 0.5);
			(rig.anim.clasp :: any)[side] = { at = at, k = on, fist = 0.2 }
		end
	end,
	-- Склоняет голову набок до упора, как сова, и обратно на другую сторону.
	forest_leshy = function(o, t, on)
		local side = 1 - 2 * ease((t - 0.75) / 0.2)
		o.tilt += 0.75 * on * side
		o.head += 0.12 * on
		o.jaw -= 0.35 * on
	end,
	-- Глянул, отвернулся, сообразил и рывком обратно.
	crystal_dimetrodon = function(o, t, on)
		local off = gate(t, 0.3, 0.72, 0.14, 0.07)
		o.look += 0.85 * off
		o.head -= 0.12 * off
		local back = gate(t, 0.76, 1.45, 0.06, 0.25)
		o.neck += 0.4 * back
		o.jaw -= 0.95 * back
		o.tail += 0.5 * back
	end,
	-- Уши торчком, челюсть отвисла и болтается.
	dune_ammit = function(o, t, on)
		o.ears += 1.1 * on
		o.head += 0.22 * on
		o.jaw -= (0.95 + 0.12 * sin(t * 19)) * on
		o.tail += 0.6 * on * sin(t * 9)
	end,
	-- Аплодирует двумя большими щупальцами.
	candy_kraken = function(o, t, on, _, add)
		local clap = 0.5 + 0.5 * sin(t * 15)
		for side = -1, 1, 2 do
			local name = "TentB" .. (if side > 0 then "R" else "L")
			add(name, -1.0 * on, (0.35 + 0.5 * clap) * side * on, -0.3 * side * on)
			add(name .. "2", 0.7 * on, -0.4 * side * on, 0.9 * side * on)
		end
		o.jaw -= 0.4 * on
		o.lift += 0.03 * on * sin(t * 15)
	end,
	-- Отдёрнул голову на длинной шее назад и захлопал крыльями невпопад.
	inferno_dragon = function(o, t, on)
		local jerk = gate(t, 0.12, 1.2, 0.09, 0.4)
		o.neck += 0.55 * jerk
		o.head -= 0.4 * jerk
		o.jaw -= 0.6 * jerk
		o.beat += 0.45 * on * sin(t * 23)
		o.look += 0.12 * jerk * sin(t * 31)
	end,
	-- Головы переглядываются: ты это видела.
	toxic_hydra = function(o, t, on, _, add)
		local turn = sin(t * 5.2)
		add("HeadBL", 0.1 * on, -0.75 * on, 0.2 * on * turn)
		add("HeadBR", 0.1 * on, 0.75 * on, 0.2 * on * turn)
		add("HeadA", 0.15 * on, 0.6 * on * turn)
		add("JawA", -0.7 * on)
		add("JawBL", -0.45 * on)
		add("JawBR", -0.45 * on)
	end,
	-- Втянул голову в панцирь, потом медленно высунул.
	void_tarasque = function(o, t, on)
		local hide = gate(t, 0.1, 0.62, 0.1, 0.5)
		o.neck -= 0.5 * hide
		o.head += 0.55 * hide
		o.slide += 0.05 * hide
		local out = gate(t, 0.95, 1.5, 0.25, 0.2)
		o.neck += 0.25 * out
		o.jaw -= 0.7 * out
		o.tilt += 0.35 * out
	end,
}
-- t: секунд с начала.
function Ways.wow(rig: Rig.Rig, o: any, t: number, k: number)
	local f = WOW[rig.id]
	if not f or t <= 0 or t >= Ways.WOW or k <= 0 then
		return
	end
	local on = gate(t, 0, Ways.WOW - 0.35, 0.14, 0.35) * k
	for _, name in { "head", "neck", "jaw", "look", "tilt" } do
		o[name] *= 1 - 0.75 * on
	end
	f(o, t, on, rig, function(name: string, x: number, y: number?, z: number?)
		local extra = rig.anim.extra
		if not extra then
			extra = {}
			rig.anim.extra = extra
		end
		extra[name] = { x, y or 0, z or 0 }
	end)
end

return Ways
