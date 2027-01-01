--!strict
-- Походка во дворе: в каком порядке, как часто и на сколько шагает каждый зверь. Ноги ставит Acting, тело качает Beast, оба идут по одному кругу.
-- Доля круга q: от 0 лапа стоит, с duty выносится. Под седлом у того же зверя свой файл в mounts, числа оттуда же: частота, доля опоры, порядок ног.
local Gait = {}
local min, max, clamp = math.min, math.max, math.clamp

type Order = { [string]: number }
local ORDER: { [string]: Order } = {
	walk = { LegBL = 0, LegFL = 0.25, LegBR = 0.5, LegFR = 0.75, LegML = 0.63, LegMR = 0.13, LegL = 0, LegR = 0.5 },
	amble = { LegBL = 0, LegFL = 0.14, LegBR = 0.5, LegFR = 0.64, LegML = 0.57, LegMR = 0.07, LegL = 0, LegR = 0.5 },
	trot = { LegFL = 0, LegBR = 0.03, LegFR = 0.5, LegBL = 0.53, LegML = 0.5, LegMR = 0, LegL = 0, LegR = 0.5 },
	gallop = { LegBL = 0, LegBR = 0.12, LegFL = 0.44, LegFR = 0.58, LegML = 0.7, LegMR = 0.82, LegL = 0, LegR = 0.5 },
	bird = { LegL = 0, LegR = 0.5 }, -- страус: касание с приседом, толчок, полёт, в выносе цевка сложена назад
	hop = { LegBL = 0, LegBR = 0.03, LegL = 0, LegR = 0.03 },
	ape = { ArmL = 0, ArmR = 0.5, LegL = 0.5, LegR = 0 }, -- вразвалку: рука и нога накрест
}
-- Тяжёлые не скачут: мамонт идёт иноходью, черепаха и тараска быстро шагают, кабан, тапир и ящеры рысят. Остальные по своему строению.
local RUN: { [string]: string } = {
	frost_mammoth = "amble", grove_tortoise = "walk", void_tarasque = "walk", toxic_hydra = "walk", lava_babirusa = "trot", candy_baku = "trot", dune_ammit = "trot", prism_ceratops = "trot", shatter_bull = "trot", yeti_king = "ape",
	moss_shoebill = "bird", dune_secretary = "bird", inferno_dragon = "biped",
}
-- Как под седлом: рост там, частота шага и бега от скорости, доля опоры.
type Seat = { h: number, walk: { number }, run: { number } }
local SEAT: { [string]: Seat } = {
	storm_wolf = { h = 8.2, walk = { 0.72, 0.075, 0.6 }, run = { 1.75, 0.021, 0.27 } },
	frost_mammoth = { h = 12.2, walk = { 0.55, 0.11, 0.62 }, run = { 0.95, 0.06, 0.42 } },
	prism_ceratops = { h = 9.1, walk = { 0.34, 0.084, 0.64 }, run = { 0.8, 0.0235, 0.41 } }, -- быстрее рыси во дворе не бежит: галоп у них с 27 и 23 studs/с
	shatter_bull = { h = 8.9, walk = { 0.42, 0.082, 0.64 }, run = { 1, 0.03, 0.43 } },
}
local PACE: { [string]: { number } } = { gallop = { 1.85, 0.021 }, trot = { 1.45, 0.055 }, biped = { 1.15, 0.05 }, bird = { 1.1, 0.035 }, walk = { 0.8, 0.075 }, amble = { 1.05, 0.06 }, ape = { 1, 0.05 }, hop = { 0.9, 0.03 } }
local BODY: { [string]: string } = { amble = "walk" } -- чьим бегом качается тело
local DUTY = { walk = 0.64, amble = 0.46, trot = 0.44, gallop = 0.34, biped = 0.42, bird = 0.28, hop = 0.42, ape = 0.5 } :: { [string]: number }

function Gait.feet(s: string): boolean -- летучий, который во дворе бегает ногами
	return RUN[s] ~= nil
end

export type Plan = { rate: number, duty: number, S: number, off: Order, body: string, high: number, run: boolean, up: number, give: number, tall: number } -- up, give, tall: прыгун: высота полёта, насколько приседает в опоре, на сколько нога разогнута к толчку

-- speed: скорость зверя, len: длина ноги, reach: сколько таз успевает проехать над стоящей лапой.
function Gait.plan(s: string, natural: string, fast: boolean, speed: number, len: number, height: number, reach: number): Plan
	local hop = natural == "hop"
	local kind = if hop then "hop" elseif fast then RUN[s] or natural elseif natural == "ape" then "ape" else "walk"
	local order = ORDER[kind] or ORDER.walk
	local seat = SEAT[s]
	local duty = if not fast and not hop then (if s == "dune_secretary" or s == "moss_shoebill" then 0.58 else 0.64) elseif kind == "walk" then 0.56 else DUTY[kind] or 0.5
	local S = len * 0.8
	if fast or hop then -- частота от скорости и роста, как у волка под седлом: крупный бежит реже (Фруд, по длине ноги)
		local g, k = PACE[kind] or PACE.trot, (len / 5.4) ^ 0.5
		S = speed * duty / ((g[1] + g[2] * speed / k) / k)
	end
	if seat then -- тот же шаг, что под седлом, только в росте двора
		local g = if fast then seat.run else seat.walk
		local k = (height / seat.h) ^ 0.5
		duty = g[3]
		S = speed * duty / ((g[1] + g[2] * speed / k) / k)
	end
	S = clamp(S, 0.3 * len, reach)
	return {
		rate = clamp(speed * duty / max(S, 0.1), 0.2, 3.4), duty = duty, S = S, off = order, body = BODY[kind] or kind, run = fast,
		up = 0, give = 0, tall = 0,
		high = if kind == "gallop" then 0.42 elseif kind == "trot" or kind == "biped" then 0.34 elseif kind == "bird" then 0.3 elseif fast then 0.24 else 0.2,
	}
end

-- Прыгун: сел на обе задние, присел, разогнулся и полетел по дуге. Высота из времени полёта, присед из того, чтобы скорость тела на отрыве не прыгала. spare: на сколько нога ещё может разогнуться.
function Gait.spring(plan: Plan, speed: number, height: number, spare: number)
	local T = (1 - plan.duty) / plan.rate
	plan.up = clamp(110 * T * T / 8 * clamp(0.45 + speed / 22, 0.5, 1), 0.04 * height, 0.24 * height)
	plan.give = 4 * plan.up * plan.duty / (math.pi * (1 - plan.duty))
	plan.tall = min(0.85 * spare, plan.give + 0.09 * height)
	plan.give = min(plan.give, plan.tall + 0.06 * height)
end
-- Доля круга p: высота тела и наклон.
function Gait.hop(plan: Plan, p: number): (number, number)
	local d = plan.duty
	if p < d then
		return plan.tall - plan.give * math.sin(math.pi * p / d), -0.1 * math.cos(math.pi * p / d)
	end
	local f = (p - d) / (1 - d)
	return plan.tall + 4 * plan.up * f * (1 - f), 0.1 * math.cos(math.pi * f)
end

-- Тело на бегу: таз ниже всего посреди опоры, к толчку поднимается вместе с разогнутой ногой. Общая поза (Beast) опускала его к самому отрыву, и нога складывалась вместо толчка.
function Gait.sway(body: string, w: number, o: any)
	local cos, sin = math.cos, math.sin
	if body == "gallop" then
		o.lift = 0.055 * (0.5 + 0.5 * cos(w - 5.95)) - 0.02
		o.pitch = 0.075 * cos(w - 1.35)
		o.chest = -0.14 * cos(w)
	elseif body == "trot" then
		o.lift = 0.035 * (0.5 - 0.5 * cos(2 * (w - 1.38))) - 0.012
		o.pitch = 0.015 * sin(2 * w)
	elseif body == "biped" then
		o.lift = 0.04 * (0.5 - 0.5 * cos(2 * (w - 1.32))) - 0.015
		o.roll = 0.03 * sin(w)
	elseif body == "bird" then -- ниже всего посреди опоры (w = 0.65), выше всего в полёте
		o.lift = 0.045 * (0.5 - 0.5 * cos(2 * (w - 0.65))) - 0.012
		o.pitch = -0.04 + 0.02 * cos(2 * (w - 0.65))
		o.roll = 0.025 * sin(w)
	elseif body == "ape" then
		o.lift = 0.025 * (0.5 - 0.5 * cos(2 * (w - 1.5))) - 0.01
		o.pitch = 0.04 * sin(w + 2.7)
		o.roll = 0.09 * sin(w)
	end
end
return Gait
