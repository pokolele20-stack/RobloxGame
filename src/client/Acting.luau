--!strict
-- Игра телом для сцен: поза по ключам, готовые движения и свои ноги. Beast накладывает это поверх покоя, когда у зверя есть anim.act.
-- Стопа стоит в мире там, где её поставили, и только переступает: скользить она не может ни на шаге, ни в развороте, ни на посадке.
-- Как пользоваться, написано в docs/hatch.md.
local Acting = {}

local YardGait = require(script.Parent.YardGait)
local clamp, sin, cos, pi, max, min, abs, exp = math.clamp, math.sin, math.cos, math.pi, math.max, math.min, math.abs, math.exp
local V3, CF = Vector3.new, CFrame.new
local TAU = pi * 2

-- Каналы позы. Доли роста: lift вверх, slide назад, shift вправо. Углы: pitch нос вверх, roll, chest, chestY, neck, head, look влево, tilt, jaw (минус открыта), ears (минус прижаты), tail вверх,
-- whip хвост вбок, curl змеиная спина вбок, beat крыло вверх, fold крыло сложено, arms руки и щупальца вперёд, reach щупальца в стороны, spread раскрыто.
-- hinge: вокруг чего наклон, -1 таз, 1 плечи. flash свечение, shut глаза закрыты. FL FR BL BR (F и B парой): лапа поднята { вверх, назад, наклон } в длинах ноги.
export type Pose = { [string]: any }
export type Key = { any } -- { секунда, поза }
type Leg = { on: boolean, p: Vector3, yaw: number, from: Vector3, off: Vector3, age: number, u: number?, time: number, lift: number, wait: number, who: number?, high: number, tilt: number, since: number?, wasUp: number, wasTilt: number, far: number, back: number?, gone: number?, spent: boolean?, stood: number?, fell: number?, high0: number?, wasX: number?, wasZ: number?, ahead: number?, behind: number?, toe0: number? }
type Move = { name: string, at: number, time: number, k: number, dir: number }
export type State = {
	base: CFrame, t: number, keys: { Key }, moves: { Move }, legs: { [string]: Leg }, aside: { [string]: number }, twist: { [string]: number }, pos: Vector3?, vel: Vector3,
	still: number, extra: { [string]: { number } }, move: { [string]: CFrame }, tuck: { [string]: CFrame }, -- extra: свои углы любой кости после пружин, move: сдвиг кости целиком (корона), оба ставит сцена; tuck: насколько столбовая нога ушла под мех, считает Beast
	sag: number?, soft: boolean?, -- двор: ходьба, бег и прыжок сменяются на ходу, лапа переходит из одного в другое без щелчка
	free: boolean?, crawl: number, s: string?, cycle: YardGait.Plan?, mix: { number }?, off: { [string]: number }, toe: number?, whip: number, curl: number, reach: number, drag: boolean, lead: Vector3?,
	onFoot: ((string, Vector3, number) -> ())?, -- лапа встала: имя, место на помосте, сила
	since: number?, mark: any, -- с какой секунды t считаны ключи (0, если не сказано) и на котором остановились
	zone: Vector3?, clear: Vector3?, bare: number, -- zone: круг (Y: квадрат радиуса), вне которого под костями снег (Play.Scene), clear то же от тела, bare: высота снега там
	peak: number?, crest: number?, -- выше peak опоры нет нигде (Play.Scene), crest то же от ног зверя
	ground: ((x: number, z: number) -> number)?, -- высота опоры в точке помоста, когда он не ровный: верх вещи. Лапа встаёт на неё, брюхо и хвост в неё не уходят
	under: { [string]: number }, over: ((x: number, z: number) -> number)?, -- то же от уровня тела, под каждой лапой и в точке зверя, считает pose
	keep: any, -- прошлый довод касаний (Reach.Keep)
	face: { any }?, -- нижние точки морды: { кость, место }
	muzzle: { any }?, -- они же вне сцены вещи: зверь двора, засмотревшись вниз, не роет снег бивнями и челюстью
	curled: { string }?, -- эти кости сцена свернула сама, до снега их не гнуть
	lie: number?, -- 0..1: лежит или сидит, телу можно ниже, чем складываются ноги
	slope: number?, tipped: number?, -- slope: склон под лапами (нос вверх плюс), ставит сцена; tipped: ступни уже легли по нему
	duck: number?, -- на сколько выше целится морда, чтобы бивни и челюсть не ушли в снег
	snow: number?, -- высота снега от уровня зверя
	aims: { any }?, -- куда тянутся нос, хобот, щупальце (Reach.Aim), ставит сцена
	fade: { p: { [string]: number }, free: { [any]: { number } }, k: number }?, mine: { [string]: number }?, held: { [any]: { number } }?, -- поза и поднятые лапы последнего кадра; fade: остаток оборванной сцены
	grip: { [string]: { any } }?, -- лапу ведёт сцена: { место в осях base, наклон стопы, доля }. Отпустила: лапа встаёт на своё место
	close: number?, -- лапы в кучку: во сколько раз стойка короче обычной (1 и nil: как всегда)
	shut: { [string]: { turn: Vector3, live: number, depth: number } }?, wide: number?, fling: number?, open: { number }?, dug: number?, -- крылья прижаты: углы костей в покое, сколько в них остаётся своего движения и какой это сустав; на сколько их сейчас можно раскрыть (0 в стойке и на ходу), просьба сцены раскрыть; open: как раскрыты плечо, локоть и конец
	raw: { [string]: Vector3 }?, -- кости, которые сцена гнёт сама: имя, прибавка углов x y z. Для того, чего нет в каналах: клешни, хребет дракона, хохолок
}

function Acting.new(base: CFrame): State
	return { base = base, t = 0, keys = {}, moves = {}, legs = {}, aside = {}, twist = {}, vel = Vector3.zero, still = 9, extra = {}, move = {}, tuck = {}, crawl = 0, off = {}, whip = 0, curl = 0, reach = 0, drag = false, under = {}, bare = 0 }
end

-- Помост под зверем сдвинули (полотно дорожки): всё, что помнится в его осях, едет вместе с ним.
function Acting.shift(a: State, by: Vector3)
	for _, s in a.legs do
		s.p += by
		s.from += by
	end
	if a.pos then
		a.pos += by
	end
end

local asin = math.asin
local SINK = 0.03 -- ровный ход: таз ниже стойки на столько ростов, и нога достаёт дальше
local SAG = 0.06 -- на сколько ростов тело приседает на ходу, чтобы стопа доставала
local function ease(u: number): number
	u = clamp(u, 0, 1)
	return u * u * (3 - 2 * u)
end
-- Холм: подъём от a до b, стоит, спад от c до d.
local function hill(u: number, a: number, b: number, c: number, d: number): number
	return ease((u - a) / (b - a)) * (1 - ease((u - c) / (d - c)))
end

---------------------------------------------------------------------------
-- Готовые движения. u от 0 до 1, k сила, dir сторона (1 вправо от зверя, -1 влево). p: каналы, к которым прибавлять. leg: доля ноги в росте.
-- hit: на какой доле удар о землю, по ней сцена ставит пыль и звук (e:act возвращает эту секунду).
---------------------------------------------------------------------------
type Lib = { hit: number?, run: (p: { [string]: number }, u: number, k: number, dir: number, leg: number, foot: (string, number, number, number) -> (), rate: number) -> () }
local MOVE: { [string]: Lib } = {
	-- Сжался и замер: морда вниз, взгляд вперёд, хвост и загривок вверх.
	crouch = { run = function(p, u, k, _, leg)
		local on = hill(u, 0, 0.3, 0.72, 1) * k
		p.lift -= 0.42 * leg * on
		p.pitch -= 0.05 * on
		p.slide += 0.03 * on
		p.neck -= 0.34 * on
		p.head += 0.26 * on
		p.ears -= 0.55 * on
		p.tail += 0.3 * on
		p.fold += 0.25 * on
	end },
	-- Замах перед броском: тело ушло назад и вниз, грудь у земли, зад выше. Обрывается резко, дальше прыжок или удар.
	gather = { run = function(p, u, k, _, leg)
		local on = ease(u / 0.7) * (1 - ease((u - 0.88) / 0.12)) * k
		p.lift -= 0.34 * leg * on
		p.slide += 0.11 * on
		p.pitch -= 0.13 * on
		p.neck -= 0.12 * on
		p.head += 0.22 * on
		p.ears -= 0.7 * on
		p.tail += 0.45 * on
		p.beat += 0.55 * on
		p.arms -= 0.3 * on
	end },
	-- Крик вперёд, в лицо зрителю: вдох с откатом, бросок шеи, дрожь, встряхнул мордой.
	roar = { hit = 0.3, run = function(p, u, k, dir, leg)
		local draw, cry = hill(u, 0, 0.2, 0.22, 0.31) * k, hill(u, 0.22, 0.31, 0.74, 0.92) * k
		local shake = sin(u * 210) * cry
		p.slide += 0.08 * draw - 0.09 * cry
		p.lift -= 0.1 * leg * draw + 0.2 * leg * cry
		p.pitch += 0.09 * draw - 0.05 * cry
		p.chest += 0.1 * draw + 0.03 * cry
		p.neck += 0.36 * draw - 0.14 * cry
		p.head += -0.22 * draw + 0.24 * cry + 0.025 * shake
		p.jaw += 0.05 * draw - 1.05 * cry - 0.03 * shake
		p.look += (0.16 * sin(u * 15) * cry + 0.32 * hill(u, 0.84, 0.88, 0.94, 1) * sin(u * 95)) * dir
		p.tilt += 0.3 * hill(u, 0.84, 0.88, 0.94, 1) * sin(u * 95 + 0.8) * dir
		p.ears -= 0.9 * cry
		p.tail += 0.3 * cry
		p.spread += cry
		p.beat += 0.5 * draw + 0.35 * cry
		p.arms += 1.1 * cry - 0.2 * draw
		p.reach += 0.8 * cry - 0.4 * draw
		p.flash += cry
	end },
	-- Вой в небо: опустил голову, набрал воздуха и медленно вытянулся вверх, горло дрожит.
	howl = { hit = 0.34, run = function(p, u, k, dir, leg)
		local draw, cry = hill(u, 0, 0.2, 0.2, 0.4) * k, hill(u, 0.2, 0.44, 0.8, 1) * k
		p.neck += -0.42 * draw + 0.62 * cry
		p.head += -0.12 * draw + 0.5 * cry + 0.018 * sin(u * 120) * cry
		p.jaw -= 0.62 * hill(u, 0.26, 0.36, 0.78, 0.9) * k
		p.chest += -0.05 * draw + 0.12 * cry
		p.pitch += -0.05 * draw + 0.1 * cry
		p.hinge -= cry
		p.lift -= 0.16 * leg * draw
		p.look += 0.12 * sin(u * 8) * cry * dir
		p.ears -= 0.75 * cry
		p.tail += -0.1 * draw + 0.28 * cry
		p.spread += cry
		p.beat += 0.55 * cry
		p.arms += 0.7 * cry
		p.reach += 0.6 * cry
		p.flash += cry
	end },
	-- Встал на дыбы, молотит передними, рухнул на них всем весом.
	rear = { hit = 0.79, run = function(p, u, k, dir, leg, foot)
		local load, up, slam = hill(u, 0, 0.16, 0.16, 0.3) * k, hill(u, 0.16, 0.4, 0.66, 0.79) * k, hill(u, 0.74, 0.8, 0.82, 1) * k
		p.hinge -= min(1, 2 * up)
		p.lift -= 0.3 * leg * load + 0.08 * leg * up + 0.4 * leg * slam
		p.slide += 0.05 * load
		p.pitch += -0.1 * load + 0.62 * up - 0.09 * slam
		p.neck += -0.15 * load - 0.12 * up - 0.18 * slam
		p.head += 0.1 * load - 0.16 * up + 0.12 * slam
		p.jaw -= 0.7 * up + 0.3 * slam
		p.ears -= 0.5 * up
		p.tail -= 0.35 * up - 0.5 * slam
		p.spread += up
		p.beat += 0.8 * up - 0.9 * slam
		p.arms += 1.3 * up - 0.6 * slam
		p.reach += up
		if up > 0.02 then
			foot("FL", up * (0.55 + 0.2 * sin(u * 26)), up * (-0.2 - 0.25 * cos(u * 26)), -0.8 * up)
			foot("FR", up * (0.55 - 0.2 * sin(u * 26)), up * (-0.2 + 0.25 * cos(u * 26)), -0.8 * up)
		end
		p.look += 0.1 * sin(u * 12) * up * dir
	end },
	-- Занёс лапу и припечатал.
	stomp = { hit = 0.58, run = function(p, u, k, dir, leg, foot)
		local up, slam = hill(u, 0, 0.4, 0.48, 0.58) * k, hill(u, 0.54, 0.6, 0.62, 1) * k
		p.shift -= 0.035 * up * dir
		p.roll += 0.05 * (up - slam) * dir
		p.pitch += 0.09 * up - 0.06 * slam
		p.lift += 0.03 * leg * up - 0.22 * leg * slam
		p.neck += 0.14 * up - 0.2 * slam
		p.head -= 0.1 * up - 0.14 * slam
		p.beat += 0.4 * up - 0.4 * slam
		p.arms += 0.8 * up - 0.4 * slam
		if up > 0.02 then
			foot(if dir < 0 then "FL" else "FR", 0.62 * up, -0.22 * up, -0.7 * up)
		end
	end },
	-- Отряхнулся: волна от носа к хвосту.
	shake = { run = function(p, u, k, dir, _, _, rate)
		local head, body, tail = hill(u, 0, 0.12, 0.45, 0.62) * k, hill(u, 0.16, 0.3, 0.62, 0.8) * k, hill(u, 0.35, 0.5, 0.8, 1) * k
		local w = u * rate * dir
		p.tilt += 0.6 * head * sin(w)
		p.look += 0.3 * head * sin(w + 0.8)
		p.neck -= 0.22 * head
		p.chestY += 0.16 * body * sin(w - 0.7)
		p.roll += 0.12 * body * sin(w - 1.3)
		p.lift -= 0.025 * body
		p.whip += 0.75 * tail * sin(w - 2.2)
		p.curl += 0.4 * body * sin(w - 1.6)
		p.ears += 0.3 * head * sin(w * 1.1)
		p.beat += 0.18 * body * sin(w - 1)
		p.shut += head
	end },
	-- Крылья: собрал, распахнул, ударил вниз. Ветер на ударе.
	flare = { hit = 0.56, run = function(p, u, k, _, leg)
		local pack, open, beat = hill(u, 0, 0.2, 0.22, 0.4) * k, hill(u, 0.22, 0.42, 0.82, 1) * k, hill(u, 0.44, 0.56, 0.58, 0.76) * k
		p.fold += 0.55 * pack
		p.lift += -0.3 * leg * pack + 0.05 * leg * open + 0.03 * beat
		p.beat += -0.25 * pack + 0.75 * open - 1.35 * beat
		p.spread += open
		p.chest += -0.07 * pack + 0.12 * open
		p.pitch += -0.07 * pack + 0.1 * open
		p.neck += -0.28 * pack + 0.2 * open
		p.head += 0.16 * pack - 0.05 * open
		p.jaw -= 0.35 * open
		p.tail += 0.2 * pack - 0.15 * open
		p.arms += 0.9 * open - 0.3 * pack
		p.reach += open - 0.5 * pack
	end },
	-- Хлестнул хвостом: в сторону с замахом.
	whip = { hit = 0.45, run = function(p, u, k, dir)
		local back, go = hill(u, 0, 0.25, 0.27, 0.42) * k, hill(u, 0.3, 0.46, 0.5, 1) * k
		p.whip += (1.15 * go - 0.6 * back) * dir
		p.tail += 0.2 * back - 0.12 * go
		p.curl += (0.3 * go - 0.2 * back) * dir
		p.chestY += (0.07 * go - 0.04 * back) * dir
		p.look -= 0.12 * go * dir
	end },
	-- Взгляд в сторону: сначала глаза и уши, потом голова, за ней грудь.
	look = { run = function(p, u, k, dir)
		p.look -= 0.7 * hill(u, 0, 0.16, 0.82, 1) * k * dir
		p.chestY -= 0.12 * hill(u, 0.08, 0.3, 0.78, 1) * k * dir
		p.tilt -= 0.1 * hill(u, 0.05, 0.2, 0.8, 1) * k * dir
		p.ears += 0.25 * hill(u, 0, 0.1, 0.7, 1) * k
	end },
	-- Наклонил голову набок: любопытно.
	tilt = { run = function(p, u, k, dir)
		local on = hill(u, 0, 0.18, 0.8, 1) * k
		p.tilt += 0.42 * on * dir
		p.look += 0.1 * on * dir
		p.neck += 0.05 * on
		p.ears += 0.3 * on
	end },
	-- Поклон: вес назад, шея дугой вниз, выпрямился.
	bow = { run = function(p, u, k, _, leg)
		local on = hill(u, 0, 0.35, 0.6, 1) * k
		p.lift -= 0.22 * leg * on
		p.slide += 0.05 * on
		p.pitch -= 0.14 * on
		p.hinge -= on
		p.neck -= 0.42 * on
		p.head -= 0.14 * on
		p.tail -= 0.1 * on
		p.beat += 0.3 * on
		p.shut += hill(u, 0.3, 0.36, 0.55, 0.62)
	end },
	-- Чихнул: три вдоха всё выше и резкий кивок всем телом.
	sneeze = { hit = 0.62, run = function(p, u, k, _, leg)
		local draw = (0.35 * hill(u, 0, 0.12, 0.14, 0.2) + 0.65 * hill(u, 0.18, 0.3, 0.32, 0.38) + hill(u, 0.36, 0.5, 0.55, 0.61)) * k
		local go = hill(u, 0.56, 0.63, 0.66, 0.9) * k
		p.head += 0.32 * draw - 0.5 * go
		p.neck += 0.2 * draw - 0.35 * go
		p.pitch += 0.05 * draw - 0.12 * go
		p.lift += 0.03 * draw - 0.28 * leg * go
		p.jaw -= 0.3 * draw + 0.25 * go
		p.ears += 0.3 * draw - 0.9 * go
		p.tail += 0.4 * go
		p.shut += hill(u, 0.3, 0.4, 0.75, 0.85)
	end },
	-- Осел под тяжестью и выпрямился с отдачей: посадка того, кто не прыгал, а упал или прилетел.
	land = { hit = 0.02, run = function(p, u, k, _, leg)
		local sink, back = hill(u, 0, 0.16, 0.22, 0.6) * k, hill(u, 0.45, 0.65, 0.7, 1) * k
		p.lift += -0.5 * leg * sink - 0.05 * sink + 0.04 * leg * back
		p.pitch -= 0.08 * sink
		p.neck -= 0.32 * sink - 0.08 * back
		p.head += 0.16 * sink
		p.tail += 0.5 * sink
		p.beat += 0.7 * sink - 0.3 * back
		p.ears -= 0.4 * sink
		p.jaw -= 0.2 * sink
		p.arms -= 0.3 * sink
		p.reach += 0.5 * sink
	end },
	-- Свернулся клубком: так зверь сидит в яйце. k 1 и держать сколько надо; отпускает за последнюю четверть.
	curl = { run = function(p, u, k, dir, leg)
		local on = (1 - ease((u - 0.75) / 0.25)) * k
		p.lift -= 0.62 * leg * on
		p.neck -= 0.55 * on
		p.head -= 0.2 * on
		p.look += 0.5 * on * dir
		p.whip += 0.5 * on * dir
		p.curl += 0.7 * on * dir
		p.tail -= 0.1 * on
		p.fold += 0.7 * on
		p.beat -= 0.35 * on
		p.reach -= 0.9 * on
		p.arms -= 0.3 * on
		p.ears -= 0.5 * on
	end },
}
Acting.MOVE = MOVE

-- Добавить движение. Возвращает секунду удара (или начала, если удара нет).
function Acting.add(a: State, name: string, at: number, time: number, k: number?, dir: number?): number
	assert(MOVE[name], name)
	table.insert(a.moves, { name = name, at = at, time = time, k = k or 1, dir = dir or 1 })
	return at + (MOVE[name].hit or 0) * time
end

---------------------------------------------------------------------------
-- Ключи позы: чего в ключе нет, то ноль. Между ключами гладко и без перелёта, перелёт дают пружины.
---------------------------------------------------------------------------
local FEET = { FL = { true, -1 }, FR = { true, 1 }, BL = { false, -1 }, BR = { false, 1 }, F = { true, 0 }, B = { false, 0 } } :: { [string]: { any } }
local function glide(keys: { Key }, i: number, u: number, w: number, read: (Key) -> number): number
	local a, b = keys[i], keys[i + 1]
	local va, vb = read(a), read(b)
	local function slope(k: number): number
		local p, q, r = keys[k - 1], keys[k], keys[k + 1]
		if not p or not r then
			return 0
		end
		local v = read(q)
		local one, two = (v - read(p)) / (q[1] - p[1]), (read(r) - v) / (r[1] - q[1])
		return if one * two <= 0 then 0 else 2 * one * two / (one + two)
	end
	local ma, mb = slope(i) * w, slope(i + 1) * w
	local u2, u3 = u * u, u * u * u
	return (2 * u3 - 3 * u2 + 1) * va + (u3 - 2 * u2 + u) * ma + (3 * u2 - 2 * u3) * vb + (u3 - u2) * mb
end
Acting.glide = glide

-- То же для одного канала по имени (часть его: up, back или tilt лапы) без замыканий: в кадре таких десятки.
local function value(key: Key, name: string, part: number): number
	local v: any = key[2][name]
	return if not v then 0 elseif part > 0 then v[part] or 0 else v
end
local function slant(keys: { Key }, k: number, name: string, part: number): number
	local p, q, r = keys[k - 1], keys[k], keys[k + 1]
	if not p or not r then
		return 0
	end
	local v = value(q, name, part)
	local one, two = (v - value(p, name, part)) / (q[1] - p[1]), (value(r, name, part) - v) / (r[1] - q[1])
	return if one * two <= 0 then 0 else 2 * one * two / (one + two)
end
local function channel(keys: { Key }, i: number, u: number, w: number, name: string, part: number): number
	local va = value(keys[i], name, part)
	if w <= 0 then
		return va
	end
	local vb = value(keys[i + 1], name, part)
	local ma, mb = slant(keys, i, name, part) * w, slant(keys, i + 1, name, part) * w
	local u2 = u * u
	local u3 = u2 * u
	return (2 * u3 - 3 * u2 + 1) * va + (u3 - 2 * u2 + u) * ma + (3 * u2 - 2 * u3) * vb + (u3 - u2) * mb
end

local function read(a: State, p: { [string]: number }, foot: (string, number, number, number) -> ())
	local keys, t = a.keys, a.t - (a.since or 0)
	local n = #keys
	if n == 0 or t < keys[1][1] then
		return
	end
	local mark: any = a.mark -- с прошлого кадра ключ тот же или следующий
	local i = if mark and mark.keys == keys and mark.i <= n and keys[mark.i][1] <= t then mark.i else 1
	while i < n and keys[i + 1][1] <= t do
		i += 1
	end
	if mark then
		mark.keys, mark.i = keys, i
	else
		a.mark = { keys = keys, i = i }
	end
	local now, next = keys[i], keys[min(n, i + 1)]
	local w = next[1] - now[1]
	local u = if w > 0 then (t - now[1]) / w else 0
	local function put(name: string)
		if FEET[name] then
			local up = channel(keys, i, u, w, name, 1)
			if up > 0.015 then
				foot(name, up, channel(keys, i, u, w, name, 2), channel(keys, i, u, w, name, 3))
			end
		else
			p[name] = (p[name] or 0) + channel(keys, i, u, w, name, 0)
		end
	end
	for name in now[2] do
		put(name)
	end
	for name in next[2] do
		if now[2][name] == nil then
			put(name)
		end
	end
end

---------------------------------------------------------------------------
-- Путь по помосту. Место: { секунда, x, z, как = ... }, первое место там, где зверь появляется.
-- how: чем он сюда пришёл. walk шагом (по умолчанию), run бегом, leap прыжком высоты high, slide юзом на упёртых лапах, fly по воздуху.
-- yaw: куда смотрит, придя (0 на зрителя, плюс влево от зверя); без него смотрит по ходу. y: высота над помостом. sink и set: сколько длятся присед и посадка.
---------------------------------------------------------------------------
export type Stop = { [any]: any }
export type Place = { at: CFrame, mood: string, speed: number, tau: number?, up: number, drag: boolean, flat: number?, mid: Vector3? } -- mid: вокруг какой точки тела он сейчас крутит бочку (Craft.roll); flat: 1 прыгает козликом, все четыре разом (Jump.STOT), 0 броском
function Acting.path(stops: { Stop }): (number) -> Place
	local yaw = 0
	for i, s in stops do
		local was = stops[i - 1]
		s.y = s.y or 0
		if s.yaw then
			yaw = s.yaw
		elseif was then
			local x, z = s[2] - was[2], s[3] - was[3]
			if x * x + z * z > 0.25 then
				yaw = math.atan2(-x, -z)
			end
		end
		s.face = if was then was.face + (yaw - was.face + pi) % TAU - pi else yaw
	end
	local function face(k: any): number
		return k.face
	end
	return function(t: number): Place
		local n, i = #stops, 1
		while i < n and stops[i + 1][1] <= t do
			i += 1
		end
		local a, b, c = stops[i], stops[i + 1], stops[i + 2]
		local out: Place = { at = CFrame.identity, mood = "idle", speed = 0, tau = nil, up = 0, drag = false }
		local pos, turn = V3(a[2], a.y, a[3]), a.face
		if b and t >= a[1] then
			local w = b[1] - a[1]
			local u = (t - a[1]) / w
			local how = b.how or "walk"
			local far = V3(b[2] - a[2], 0, b[3] - a[3]).Magnitude
			turn = if #stops > 2 then glide(stops, i, u, w, face) else a.face + (b.face - a.face) * ease(u)
			if how == "leap" then
				pos = pos:Lerp(V3(b[2], b.y, b[3]), u)
				out.up = 4 * (b.high or 4) * u * (1 - u)
				pos += V3(0, out.up, 0)
				out.tau = u
			elseif how == "slide" then
				local p = stops[i - 1]
				local r = 0 -- какая доля разгона уже есть: с хода едет сразу, а стоял, так трогается за 0,12 с
				if p and a.how ~= "slide" and far > 0.01 then
					local one, two = ((a[2] - p[2]) * (b[2] - a[2]) + (a[3] - p[3]) * (b[3] - a[3])) / far / (a[1] - p[1]), far / w
					r = if one <= 0 then 0 elseif a.how == "leap" then min(1, one / two / 2) else one / (one + two)
				end
				local soft = min(0.35, 0.12 / w) * (1 - r)
				local most = 2 / (1 + soft * r)
				local v = if u < soft then most * u * (r + (1 - r) * u / soft / 2) else 1 - most * (1 - u) ^ 2 / (1 - soft) / 2
				pos = pos:Lerp(V3(b[2], b.y, b[3]), v)
				turn = a.face + (b.face - a.face) * ease(v)
				out.drag = u < 0.96
			else
				local function along(k: number): (Key) -> number
					return function(s: any): number
						return if k == 1 then s.y else s[k]
					end
				end
				-- Скорость на стыке не рвётся: разгон в начале пути, торможение в конце.
				pos = V3(glide(stops, i, u, w, along(2)), glide(stops, i, u, w, along(1)), glide(stops, i, u, w, along(3)))
				if how == "run" then
					out.mood = "run"
				elseif how == "fly" then
					out.mood = "idle"
				end
				out.speed = far / w
			end
		end
		-- Присед перед прыжком и посадка после него.
		if not out.tau and c and c.how == "leap" and b[1] - t < (c.sink or 0.22) then
			out.tau = (t - b[1]) / (c.sink or 0.22)
		elseif not out.tau and a.how == "leap" and t - a[1] < (a.set or 0.4) then
			out.tau = 1 + (t - a[1]) / (a.set or 0.4)
		end
		local leap: any = if not out.tau then nil elseif out.tau < 0 then c elseif out.tau < 1 then b else a
		if leap and leap.flat then -- flat: { толчок, посадка }
			local one, two = leap.flat[1], leap.flat[2]
			out.flat = one + (two - one) * ease(((out.tau :: number) - 0.25) / 0.45)
		end
		out.at = CF(pos) * CFrame.Angles(0, turn, 0)
		return out
	end
end

-- Кадр сцены: место с пути становится местом зверя. Возвращает место, настроение и скорость для Animator.step.
function Acting.follow(a: State, anim: any, p: Place): (CFrame, string, number)
	anim.act, anim.tau, anim.up, anim.floor, anim.vault, anim.flat = a, p.tau, p.up, 0, false, p.flat
	a.drag = p.drag
	return p.at, p.mood, p.speed
end

---------------------------------------------------------------------------
-- Поза и ноги кадра. o, foot и rest это таблицы Beast.
---------------------------------------------------------------------------
local ADD = { "lift", "pitch", "roll", "slide", "shift", "chest", "chestY", "neck", "head", "look", "tilt", "jaw", "ears", "tail", "spread", "beat", "fold", "arms", "flash" }
local NONE: { [string]: number } = { hinge = 0, whip = 0, curl = 0, reach = 0, shut = 0 }
for _, name in ADD do
	NONE[name] = 0
end

-- Двор, ровный ход: круг шага на этот кадр. Порядок ног, частота и доля опоры из YardGait, здесь ещё место: на сколько эта нога достаёт вперёд и назад.
-- Назад дальше: пятка поднялась, стопа катится через носок, нога распрямляется и толкает.
local SURE = { gallop = true, trot = true, walk = true, biped = true, ape = true, hop = true } :: { [string]: boolean }
function Acting.gait(a: State, rig: any, b: any, fast: boolean, speed: number, dt: number): YardGait.Plan?
	local anim, legs, h = rig.anim, b.legs :: { any }, rig.height
	local natural = rig.gait or "gallop"
	local was = a.cycle
	a.cycle = nil
	local low = if was then 1 else 1.5
	if speed < low or a.drag or anim.tau and anim.tau >= 0 or a.close and a.close < 0.97 or b.many or not fast and abs(anim.turn or 0) > (if was then 2.4 else 1.8) then
		return nil
	elseif fast and not SURE[natural] and not YardGait.feet(a.s or "") then -- летит или ползёт
		return nil
	end
	local reach, len, n = 1e9, 0, 0
	for _, l in legs do
		if l.down and l.l1 then
			local s = a.legs[l.name]
			local full, sink = (l.l1 + l.l2) * 0.97, SINK * h
			local tall = l.h.Y - l.a.Y - sink
			local ahead = clamp(max(0, full * full - tall * tall) ^ 0.5 * (if l.bones[3] == "" then 0.86 else 1), 0.12 * l.len, (if fast then 0.5 else 0.42) * l.len)
			local behind = ahead
			if l.bones[3] ~= "" then -- на носке щиколотка выше и впереди носка
				local r = min(if fast then 0.95 else 0.8, l.steep)
				local up = l.h.Y - sink - l.a.Y * cos(r) - l.toe * sin(r)
				behind = clamp(max(0, full * full - up * up) ^ 0.5 + l.a.Y * sin(r) + l.toe * (1 - cos(r)), ahead, (if fast then 0.85 else 0.65) * l.len)
			end
			reach, len, n = min(reach, (ahead + behind) * 0.95), max(len, l.len), n + 1
			if s then
				s.ahead, s.behind = ahead, behind
			end
		end
	end
	if n < 2 then
		return nil
	end
	local plan = YardGait.plan(a.s or "", if SURE[natural] then natural elseif fast then "biped" else "walk", fast, speed, len, h, reach)
	local mix = a.mix -- шаг в бег и обратно: частота, опора и вынос переходят за 0,18 с, а не за кадр
	if was and was.run ~= plan.run then
		mix = { was.rate, was.duty, was.high, 0 }
		a.mix = mix
	elseif not was then
		mix, a.mix = nil, nil
	end
	if mix then
		mix[4] += dt / 0.18
		local k = ease(mix[4])
		plan.rate, plan.duty, plan.high = mix[1] + (plan.rate - mix[1]) * k, mix[2] + (plan.duty - mix[2]) * k, mix[3] + (plan.high - mix[3]) * k
		plan.S = clamp(speed * plan.duty / plan.rate, 0.3 * len, reach)
		if mix[4] >= 1 then
			a.mix = nil
		end
	end
	a.cycle = plan
	if plan.body == "hop" then
		local spare = 1e9
		for _, l in legs do
			if l.down then
				spare = min(spare, (l.l1 + l.l2) * 0.95 - (l.h.Y - l.a.Y))
			end
		end
		YardGait.spring(plan, speed, h, max(0, spare))
	end
	for _, l in legs do -- с шага на бег порядок ног меняется плавно
		if l.down then
			local to = plan.off[l.name] or 0
			local from = a.off[l.name]
			if was and from then
				local d = (to - from + 0.5) % 1 - 0.5
				a.off[l.name] = (from + clamp(d, -0.7 * dt, 0.7 * dt)) % 1
			else
				a.off[l.name] = to
			end
		end
	end
	if not was then -- с места: первой идёт задняя, что дальше отстала
		local first, most = nil :: any, -1e9
		for _, l in legs do
			local one = l.down and a.legs[l.name]
			if one and one.on and not l.front then
				local z = (one.wasZ or 0) + l.a.Z - l.h.Z
				if z > most then
					first, most = l, z
				end
			end
		end
		if first then
			anim.phase = (a.off[first.name] + plan.duty - 0.02) % 1
		end
	end
	return plan
end

-- Возвращает ось наклона тела.
function Acting.pose(a: State, dt: number, at: CFrame, o: any, foot: { [string]: { number } }, rest: { [string]: number }, legs: { any }, rig: any, b: any, fast: boolean, tau: number?, jump: number, hinge: Vector3, stride: (any) -> boolean): Vector3
	local anim, h = rig.anim, rig.height
	local p = table.clone(NONE)
	local free: { [any]: { number } } = {}
	local function lift(name: string, up: number, back: number, tilt: number)
		local side = FEET[name]
		for _, l in legs do
			if l.down and (l.front == side[1] or #legs == 2) and (side[2] == 0 or side[2] == l.side) then
				free[l] = { up, back, tilt }
			end
		end
	end
	local leg = if legs[1] and b.jump ~= "soar" then legs[1].len / h else 0.12
	for _, m in a.moves do
		local u = (a.t - m.at) / m.time
		if u > 0 and u < 1 then
			MOVE[m.name].run(p, u, m.k, m.dir, leg, lift, if a.soft then min(58, m.time * clamp(46 - 1.2 * h, 26, 42)) else 58) -- двор: чем больше зверь, тем реже трясётся; чаще семи раз в секунду телефон не покажет, а зарябит
		end
	end
	read(a, p, lift)
	a.mine, a.held = p, free
	local fade = a.fade
	if fade and fade.k > 0 then -- сцену оборвали: её поза гаснет, а не пропадает за кадр
		for name, v in fade.p do
			p[name] = (p[name] or 0) + v * fade.k
		end
		for l, v in fade.free do
			if not free[l] and v[1] * fade.k > 0.03 then
				free[l] = { v[1] * fade.k, v[2] * fade.k, v[3] * fade.k }
			end
		end
	end
	for _, name in ADD do
		o[name] += p[name]
	end
	o.blink = o.blink or p.shut > 0.5
	o.spread = min(o.spread, 1)
	a.whip, a.curl, a.reach = p.whip, p.curl, p.reach
	a.tipped = if a.slope or a.tipped then (a.tipped or 0) + ((a.slope or 0) - (a.tipped or 0)) * (1 - exp(-dt * 24)) else nil

	-- Где зверь стоит на помосте и как движется.
	local here = a.base:ToObjectSpace(at)
	local pos, look = here.Position, here.LookVector
	local yaw = math.atan2(-look.X, -look.Z)
	local flat = CF(pos.X, 0, pos.Z) * CFrame.Angles(0, yaw, 0)
	local vel = Vector3.zero
	if a.pos and dt > 0 then
		vel = (V3(pos.X, 0, pos.Z) - a.pos) / dt
		if vel.Magnitude > 250 then
			vel = Vector3.zero
			table.clear(a.legs)
		end
	end
	a.pos = V3(pos.X, 0, pos.Z)
	a.vel = a.vel:Lerp(vel, 1 - exp(-dt * 16))
	local speed = a.vel.Magnitude
	a.crawl += flat:VectorToObjectSpace(vel).Z * dt / -max(0.5, h * 0.3)
	table.clear(a.under)
	local ground, level = a.ground, pos.Y - (if tau and tau > 0 and tau < 1 then anim.up or 0 else 0)
	a.snow = if ground then -level else 0
	local zone = a.zone
	local function over(p: Vector3): number
		if zone and (p.X - zone.X) ^ 2 + (p.Z - zone.Z) ^ 2 > zone.Y then
			return 0 - level
		end
		return if ground then ground(p.X, p.Z) - level else 0
	end
	a.crest = if ground and a.peak then a.peak - level else nil
	a.over = if ground then function(x: number, z: number): number
		return over(flat * V3(x, 0, z))
	end else nil
	if ground and zone then
		local c = flat:PointToObjectSpace(V3(zone.X, 0, zone.Z))
		a.clear, a.bare = V3(c.X, zone.Y, c.Z), 0 - level
	else
		a.clear = nil
	end
	a.still = if speed > 0.4 or abs(anim.turn or 0) > 0.15 then 0 else a.still + dt

	-- Наклон идёт вокруг середины между лапами, hinge сдвигает ось к тазу или к плечам.
	local ends, count = { 0, 0 }, { 0, 0 }
	for _, l in legs do
		if l.down then
			local k = if l.front then 1 else 2
			ends[k] += l.h.Z
			count[k] += 1
		end
	end
	if count[2] > 0 and jump < 1 then
		local back = ends[2] / count[2]
		local front = if count[1] > 0 then ends[1] / count[1] else back
		local axis = V3(0, legs[1].h.Y * 0.9, (front + back) / 2 + (front - back) / 2 * clamp(p.hinge, -1, 1))
		hinge = axis:Lerp(hinge, jump)
	end

	-- Где тело окажется через s секунд: туда и ставится лапа.
	local rate = clamp(anim.turn or 0, -5, 5)
	local function later(s: number): CFrame
		return CFrame.Angles(0, yaw + rate * s, 0) + (a.vel * s + flat.Position)
	end
	local close = a.close or 1
	local middle = if count[1] > 0 and count[2] > 0 then (ends[1] / count[1] + ends[2] / count[2]) / 2 else 0
	local grip = a.grip
	local cycle = if tau and tau >= 0 then nil else a.cycle -- перед прыжком с разбега бежит до самого толчка
	local function turn(l: any): number -- где лапа в своём круге: до duty стоит, дальше выносится
		return ((anim.phase :: number) - (a.off[l.name] or 0)) % 1
	end
	local air, busy = 0, false
	local want: { { any } } = {}
	local soon: CFrame? = nil -- где тело будет через миг, одно на все лапы
	for _, l in legs do
		if not l.down then
			continue
		end
		local key = foot[l.name]
		local s: Leg = a.legs[l.name]
		local home = V3(l.a.X * close, 0, middle + (l.a.Z - middle) * close)
		if not s then
			s = { on = true, p = flat * home, yaw = yaw, from = Vector3.zero, off = Vector3.zero, age = 9, time = 0.3, lift = 0, wait = 0, u = nil, high = 0, tilt = 0, wasUp = 0, wasTilt = 0, far = 1e9 } :: Leg
			a.legs[l.name] = s
		end
		-- Дальше этого от таза стопа не достаёт, даже если присесть: у столбовой ноги шаг короче.
		local far = if a.soft and l.l1 then max(0.25 * l.len, max(0, ((l.l1 + l.l2) * 0.97) ^ 2 - (l.h.Y - l.a.Y - (if l.bones[3] == "" then 0 else SAG * h)) ^ 2) ^ 0.5) else 1e9
		s.far = far
		local function spot(): Vector3
			return flat * V3(home.X, 0, clamp(home.Z + key[2] * l.len * close, l.h.Z - far, l.h.Z + far))
		end
		local function plant(at: Vector3, power: number)
			s.on, s.p, s.yaw, s.u, s.wait = true, at, yaw, nil, 0
			if a.onFoot then
				a.onFoot(l.name, at, power)
			end
		end
		local function own(): Vector3 -- где лапу держит сама поза, ноги при этом бывают сдвинуты под тело
			return V3(l.a.X * close, 0, key[2] * close * l.len + l.a.Z + (middle - l.a.Z) * (1 - close))
		end
		local function release()
			if s.on then
				local q = flat:PointToObjectSpace(s.p)
				s.on, s.u, s.age, s.off = false, nil, 0, if a.soft then V3(q.X, 0, q.Z) - own() else V3(q.X - l.a.X, 0, q.Z - l.a.Z - key[2] * l.len)
			elseif s.u then -- шаг на полпути: дальше лапу ведёт сцена, с того же места
				s.u, s.age, s.off = nil, 0, V3((a.aside[l.name] or 0), 0, s.back or 0)
				if a.soft then
					s.off += V3(l.a.X, 0, l.a.Z) - own()
				end
			end
		end
		if a.soft and tau and tau > 0.6 then -- после посадки зверь стоит, а не бежит дальше: ноги садятся под тело, иначе до опоры не достают, встают мимо вещи и путаются в развороте
			local calm = if b.jump == "hop" then 0.7 elseif close < 0.97 or not l.front then 0.9 else 0.9 - 0.4 * clamp((V3(a.vel.X, 0, a.vel.Z).Magnitude - 2) / (2.5 * h ^ 0.5), 0, 1)
			key[2] *= 1 - calm * ease((tau - 0.6) / 0.34)
		end
		local up = free[l] or (if grip and grip[l.name] then { 0, 0, 0 } else nil) or (if a.free and key[1] > 0.02 then key else nil) -- жест от себя: лапу поднимает он
		if a.soft and not a.face and s.on and not s.fell and (s.stood or 0) > 0.12 * l.len and (s.stood or 0) - (if ground then over(s.p) else 0) > 0.12 * l.len and jump < 0.02 then -- сцену оборвали, а лапа стояла на вещи: сходит с неё, а не падает за кадр
			s.fell, s.high0 = 0, s.stood
		end
		local fell = s.fell
		if fell then
			fell += dt / 0.25
			s.fell = if fell < 1 and not a.face then fell else nil
			a.under[l.name] = (s.high0 or 0) * (1 - ease(fell))
		end
		if up then
			key[1], key[2], key[3] = up[1], up[2], up[3]
			release()
		elseif s.fell then
			key[1], key[2], key[3] = 0.03 * hill(fell :: number, 0, 0.3, 0.6, 1), 0, 0
			release()
		elseif tau and jump > 0.02 and ((rest[l.name] or 1) < 0.5 or tau > 0.08 and tau < 0.5) then
			release()
		elseif tau and tau > 0 and tau < 2 and jump > 0.02 then
			if not s.on and not s.u and tau > 0.97 then
				plant(spot(), if l.front or #legs == 2 then 1.4 else 1)
			end
		elseif cycle and (s.u or s.on) then
			-- Ровный ход: лапу ведёт круг шага, ниже.
		elseif fast and a.soft and s.u then
			-- Шаг, начатый до бега, доводится до снега: лапа не падает с полпути.
		elseif fast and not cycle then
			if not stride(l) then
				s.spent = false
				release()
			elseif s.on and flat:PointToObjectSpace(s.p).Z - l.h.Z > far then -- отстала дальше, чем достаёт: поднимается раньше
				s.spent = true
				release()
			elseif not s.on and not s.spent then
				plant(spot(), 0.8)
			end
		elseif not s.on and not s.u then
			-- Лапу держала поза, прыжок или бег: ставится на своё место.
			local left = if a.soft then exp(-s.age * 14) else 1
			s.toe0 = 0
			s.u, s.yaw, s.from, s.time, s.lift = if a.soft then 0 else 0.35, yaw, flat * (if a.soft then (if s.wasZ then V3(l.a.X + (s.wasX or 0), 0, l.a.Z + s.wasZ) else own() + s.off * left) else V3(l.a.X + s.off.X, 0, l.a.Z + key[2] * l.len + s.off.Z)), 0.26, 0.1
		end
		if a.drag and s.on then
			s.p += vel * dt -- юз: лапы упёрты и едут вместе с телом, снег из-под них кидает сцена
			if a.slope then -- едет по языку: ноги сходятся, как велено, и заворачивают вместе с телом
				local to = spot()
				s.p, s.yaw = s.p:Lerp(V3(to.X, s.p.Y, to.Z), 1 - exp(-dt * 16)), yaw
			end
		end
		if s.u then
			air += 1
			busy = busy or s.u < 0.4
		elseif s.on and (cycle or not fast) and not (tau and jump > 0.02 and not (a.soft and not a.face and tau > 1.3 and abs((yaw - s.yaw + pi) % TAU - pi) > 0.5)) and not a.drag then -- сел и сразу разворачивается: завёрнутая лапа переступает, не дожидаясь конца просадки
			if cycle then
				s.wait += dt
				local q = turn(l)
				local back = flat:PointToObjectSpace(s.p).Z - l.h.Z
				if q >= cycle.duty and q < cycle.duty + 0.7 * (1 - cycle.duty) and s.wait > 0.06 or back > (s.behind or 1e9) * 1.04 and s.wait > 0.06 then
					s.u, s.on, s.from, s.lift, s.toe0 = 0, false, s.p, cycle.high, (l :: any).lean or 0
					s.wasTilt, s.wasUp = s.toe0 :: number, max(0, -l.toe * sin(s.toe0 :: number)) / l.len
					s.time = max(0.09, if q >= cycle.duty then (1 - q) / cycle.rate else (1 - cycle.duty) / cycle.rate)
					air += 1
				end
				continue
			end
			soon = soon or later(0.12)
			local ahead = (soon :: CFrame) * home
			-- Считается только отставание: лапа, вынесенная вперёд по ходу, на месте.
			local drift, late = ahead - flat * home, V3(ahead.X - s.p.X, 0, ahead.Z - s.p.Z)
			local v = drift.Magnitude / 0.12
			if v > 0.4 then
				local way = drift.Unit
				local along = late:Dot(way)
				late = way * max(0, along) + (late - way * along) * 0.5
			end
			local gone = late.Magnitude / l.len + (if v > 0.4 then 0.2 else 0.6) * abs((yaw - s.yaw + pi) % TAU - pi)
			-- Лапа, ушедшая под живот и за середину, мешает сильнее всего.
			local stands = flat:PointToObjectSpace(s.p)
			local cross = max(0, abs(l.a.X) * 0.4 - stands.X * l.side) / l.len
			gone += if a.still > 0.12 then 0 else cross * 1.5
			gone += max(0, stands.Z - l.h.Z - s.far * 0.8) / l.len * 2
			if a.soft then -- завёрнутая дальше других шагает первой
				gone += 3 * max(0, abs((yaw - s.yaw + pi) % TAU - pi) - (if l.bones[3] == "" and not a.face then 0.12 else 0.3)) -- у столба с ногой крутится и край подошвы, он шагает раньше
			end
			s.wait += dt
			if gone > (if a.still > 0.12 or a.soft and speed > 1 then 0.09 else 0.2) then
				table.insert(want, { l, gone * min(1, s.wait * 8) })
			end
			s.gone = gone
		end
	end
	local heavy = clamp(h / 8, 0.7, 2)
	if #want > 1 then
		table.sort(want, function(x: { any }, y: { any }): boolean
			return (x[2] :: number) > (y[2] :: number)
		end)
	end
	local many = count[1] + count[2] > 4 -- шестиногий шагает по одной лапе с каждой стороны
	local pair = if count[1] > 0 and count[2] > 0 then 2 else 1
	local function brisk(l: any): number -- за сколько лапа успевает шагнуть при такой скорости и таком развороте
		return max(0.09, min((if many then 0.27 else 0.42) * l.len / max(0.01, speed + abs(rate) * l.a.Magnitude), (if many then 0.2 else 0.32) / max(0.01, abs(rate))))
	end
	-- Шестиногий ходит тройками: передняя и задняя с одной стороны, средняя с другой. Четвероногий по диагонали.
	local function group(l: any): number
		local mid = if many and not l.front and string.find(l.name, "M", 4, true) then 1 else 0
		return ((if l.side > 0 then 1 else 0) + (if l.front or not many then (if l.front then 0 else 1) else mid)) % 2
	end
	local function start(l: any)
		local s = a.legs[l.name]
		s.u, s.on, s.from, s.time, s.lift = 0, false, s.p, min(0.3 * heavy ^ 0.35, brisk(l)), if speed > 0.4 then 0.2 + min(0.16, speed / l.len * 0.05) else 0.13
		air += 1
		busy = true
	end
	for _, one in want do
		local l = one[1]
		-- Вместе в воздухе только своя тройка или диагональ. Другие ждут, но не когда их уже тянет.
		local own = group(l)
		local clash = if many then false else air >= pair or (busy and one[2] < 0.32)
		-- Первый шаг делается сразу, как тело пошло. Нога, которая вот-вот не достанет, своей очереди не ждёт.
		if a.soft and a.still <= 0.12 and air > 0 and one[2] < 0.2 then
			clash = true
		end
		local late = a.soft and air < pair + (if many then 1 else 0) and flat:PointToObjectSpace(a.legs[l.name].p + a.vel * -0.1)
		local urgent = late and (abs(late.Z - l.h.Z) > 0.75 * a.legs[l.name].far or abs((yaw - a.legs[l.name].yaw + pi) % TAU - pi) > 0.45) -- и та, которую разворот вот-вот сдвинет
		for _, m in legs do
			local s = a.legs[m.name]
			if m ~= l and m.down and s and s.u then
				clash = clash or (if many then group(m) ~= own else m.front == l.front or (m.side == l.side and one[2] < 0.42))
				clash = clash or a.soft == true and #legs > 2 and group(m) == own and s.u > 0.25 -- опоздал к своей паре: ждёт, пока сядет, иначе вторая пара не дождётся очереди
			end
		end
		if a.legs[l.name].on and (urgent or not clash) then
			start(l)
			if #legs > 2 then
				for _, m in legs do -- вторая из пары уходит вместе с первой, а не вдогонку
					local s = a.legs[m.name]
					if m.down and s and s.on and not (grip and grip[m.name]) and group(m) == own and (s.gone or 0) > 0.08 and (many or air < pair) and not (a.soft and s.wait < 0.1) then
						start(m)
					end
				end
			end
		end
	end

	table.clear(a.aside)
	table.clear(a.twist)
	local deep, room = 0, 1e9 -- на сколько присесть, чтобы стоящие лапы доставали до снега
	for _, l in legs do
		if not l.down then
			continue
		end
		local s: Leg, key = a.legs[l.name], foot[l.name]
		if s.u then
			s.time = if cycle then s.time else min(s.time, brisk(l)) -- пошёл быстрее, чем когда поднял лапу: доносит её скорее
			local u = min(1, s.u + dt / s.time)
			local left = (1 - u) * s.time
			local home = V3(l.a.X * close, 0, middle + (l.a.Z - middle) * close)
			local goal = later(left) * home
			local lead = later(left + s.time * 0.95) * home - goal
			local most = min(0.46 * l.len, s.far)
			if lead.Magnitude > most then
				lead = lead.Unit * most
			end
			if cycle and a.vel.Magnitude > 0.1 then -- на ходу лапа работает под своим бедром: касается впереди него, отрывается позади
				goal = later(left) * V3(home.X, 0, l.h.Z)
				local touch = clamp(cycle.S * (if l.front then 0.5 elseif l.bones[3] == "" then 0.48 elseif cycle.body == "hop" then 0.27 elseif cycle.run then 0.32 else 0.42), cycle.S - (s.behind or 1e9), s.ahead or 1e9)
				lead = a.vel.Unit * touch
			end
			goal += lead
			if a.soft and not a.face and l.l1 and l.bones[3] ~= "" and u > 0.5 and not cycle then -- ступит далеко: приседает к касанию, а не падает на лапу за кадр после него
				local q, full = later(left):PointToObjectSpace(goal), (l.l1 + l.l2) * 0.97
				deep = max(deep, (l.h.Y - l.a.Y - max(0, full * full - (q.X - l.h.X) ^ 2 - (q.Z - l.h.Z) ^ 2) ^ 0.5) * ease((u - 0.5) / 0.5))
			end
			local q = flat:PointToObjectSpace(s.from:Lerp(goal, if cycle then 0.35 * u + 0.65 * ease(u) else ease(u))) -- в ровном ходу лапа несётся почти ровно: без пика посередине суставы не рвёт
			if ground then -- на ступень лапа поднимается сразу, со ступени опускается в конце
				local low, high = over(s.from), over(goal)
				a.under[l.name] = low + (high - low) * ease(if high > low then u / 0.55 else (u - 0.45) / 0.55)
			end
			local hop = sin(pi * u ^ 0.8)
			s.back = q.Z - l.a.Z
			key[1], key[2], key[3] = s.lift * hop, s.back / l.len, if speed > 0.4 then -0.7 * sin(pi * min(1, u / 0.6)) * (if u < 0.6 then 1 else 0) + 0.22 * sin(pi * clamp((u - 0.55) / 0.45, 0, 1)) else -0.3 * hop
			if cycle then -- оторвался носком, сложил ногу, пронёс под телом, раскрыл её к касанию
				-- key[3] здесь наклон самой стопы: Beast берёт его как есть.
				local most = if l.bones[3] == "" then 0 else min((if l.front then 0.55 elseif cycle.run then 0.9 else 0.7) * (1 - 0.62 * l.high), l.steep, asin(clamp((l.room - 0.1 * l.len) / max(0.01, l.toe), 0.1, 0.9)))
				if cycle.body == "hop" then
					most = min(0.75, l.steep)
				elseif cycle.body == "bird" then
					most = 0.6 -- у птицы этот сустав сгибается только вперёд: цевка не отстаёт от голени дальше её прямой
				end
				local toe0 = s.toe0 or 0
				local open = if cycle.body == "bird" then 0.16 else 0 -- птица ступает с пятки: цевка откинута назад, потом тело перекатывается через неё
				local peak = if cycle.body == "bird" then 0.42 else 0.35
				local tilt = if u < peak then toe0 + (-most - toe0) * ease(u / peak) else open + (-most - open) * (1 - ease((u - peak) / (1 - peak)))
				key[3] = tilt
				if cycle.body == "hop" then -- в полёте лапы висят под телом и чуть подобраны
					key[1] = (max(0, (YardGait.hop(cycle, cycle.duty + (1 - cycle.duty) * u)) - cycle.tall) * 0.75 + 0.06 * l.len * sin(pi * u) + max(0, l.toe * sin(-tilt))) / l.len
				elseif cycle.body == "bird" then -- над снегом ногу поднимают сложенные бедро и голень
					key[1] = 0.13 * sin(pi * u) + max(0, l.toe * sin(-tilt)) / l.len
				else
				key[1] = s.lift * (if l.bones[3] == "" then 1.5 * sin(pi * u ^ 0.7) else sin(pi * u ^ 0.85)) * (if l.front then (if cycle.run then 0.95 else 0.8) else 1 - 0.4 * l.high) + max(0, l.toe * sin(-tilt)) / l.len
				end
			end
			a.aside[l.name] = q.X - l.a.X
			a.twist[l.name] = clamp((s.yaw - yaw + pi) % TAU - pi, -0.9, 0.9) * (1 - ease(u)) -- ступня доворачивается за шаг, а не за кадр
			-- Вес уходит на стоящие лапы, таз и плечи покачиваются.
			local side = hill(u, 0, 0.4, 0.6, 1)
			o.shift -= 0.016 * l.side * side
			o.roll += 0.022 * l.side * side
			o.neck += 0.03 * side * (if l.front then 1 else -1)
			o.head -= 0.02 * side * (if l.front then 1 else -1)
			s.u = u
			if u >= 1 then
				s.on, s.p, s.yaw, s.u, s.wait = true, V3(goal.X, 0, goal.Z), yaw, nil, 0
				anim.hit -= (0.35 + 0.3 * heavy) * (if speed > 0.4 then 1 else 0.4)
				if a.onFoot then
					a.onFoot(l.name, s.p, if speed > 0.4 then 0.6 else 0.25)
				end
			end
		elseif s.on then
			local q = flat:PointToObjectSpace(s.p)
			local back = (q.Z - l.a.Z) / l.len
			if ground then
				a.under[l.name] = over(s.p)
			end
			key[1], key[2], key[3] = 0, back, if a.soft and l.bones[3] == "" then 0 else -clamp((back - 0.3) * 1.5, 0, 0.85) -- отставшая лапа поднимается на носок
			if cycle and l.bones[3] ~= "" then
				local done = turn(l) / cycle.duty
				key[3] = if cycle.body == "bird" then 0.16 * (1 - ease(done / 0.45)) - 0.38 * ease((done - 0.3) / 0.7) else -(if cycle.body == "hop" then 0.3 else 0.2 - 0.1 * l.high) * ease((turn(l) / cycle.duty - 0.55) / 0.45) -- сам сустав поднимет пятку ещё, если ноге не хватает длины (Beast)
			end
			a.aside[l.name] = q.X - l.a.X
			a.twist[l.name] = clamp((s.yaw - yaw + pi) % TAU - pi, -0.9, 0.9)
			if rest[l.name] then
				rest[l.name] = 1
			end
		else
			s.age += dt
			local k = exp(-s.age * 14)
			key[2] = key[2] * close + ((middle - l.a.Z) * (1 - close) + s.off.Z * k) / l.len
			a.aside[l.name] = l.a.X * (close - 1) + s.off.X * k
			local hold = if grip then grip[l.name] else nil
			if hold then -- лапу держит сцена: где велено, там и она
				local q, w = flat:PointToObjectSpace(V3(hold[1].X, 0, hold[1].Z)), hold[3]
				key[1] += (max(0, hold[1].Y - level) / l.len - key[1]) * w
				key[2] += ((q.Z - l.a.Z) / l.len - key[2]) * w
				key[3] += (hold[2] - key[3]) * w
				a.aside[l.name] += (q.X - l.a.X - a.aside[l.name]) * w
				s.off, s.age = V3(a.aside[l.name], 0, key[2] * l.len), 0
			end
		end
		if a.soft then
			-- Лапу повёл другой (шаг, бег, прыжок): высота и наклон стопы переходят, а не щёлкают.
			local who = if s.u then 1 elseif s.on then 2 else 3
			if s.who and s.who ~= who then
				s.high, s.tilt, s.since = s.wasUp - key[1], s.wasTilt - key[3], 0
			end
			s.who = who
			if s.since then
				s.since += dt
				local k = exp(-s.since * 14)
				key[1], key[3] = max(0, key[1] + (if s.on then 0 else s.high * k)), key[3] + s.tilt * k
			end
			s.wasUp, s.wasTilt = key[1], key[3]
			s.wasX, s.wasZ = a.aside[l.name] or 0, key[2] * l.len -- где лапа была на самом деле: с этого места и шагнёт
			s.stood = if s.on then a.under[l.name] or 0 else nil
			if s.on and l.l1 and l.bones[3] ~= "" then -- без щиколотки присед гнёт колено, и ступня встаёт на ребро
				local far = V3(l.a.X + (a.aside[l.name] or 0) - l.h.X, 0, l.a.Z + key[2] * l.len - l.h.Z).Magnitude
				local full = (l.l1 + l.l2) * 0.97
				if not cycle then
					deep = max(deep, l.h.Y - l.a.Y - max(0, full * full - far * far) ^ 0.5)
				end
				local wide, fold = l.a.X - l.h.X, abs(l.l1 - l.l2) + 0.05
				room = min(room, l.h.Y - l.a.Y - max(0, fold * fold - far * far + wide * wide) ^ 0.5 - 0.04 * h) -- а подогнутая под тело короче не сложится: присед ниже сдвинул бы её с места
			end
		end
	end
	if a.soft then
		deep = if cycle and cycle.body ~= "hop" then max(deep, SINK * h) else deep -- на ходу таз чуть ниже и держит высоту
		a.sag = (a.sag or 0) + (min(deep, max(0, room), SAG * h) - (a.sag or 0)) * (1 - exp(-dt * 26))
		o.lift -= a.sag / h
	end
	return hinge
end

-- То, чего нет в общей позе: хвост вбок, спина дугой, щупальца в стороны. До пружин, поэтому всё это само отстаёт и хлещет.
function Acting.bones(a: State, kind: { [string]: { any } }, pose: { [string]: Vector3 })
	local function add(name: string, x: number, y: number, z: number)
		pose[name] = (pose[name] or Vector3.zero) + V3(x, y, z)
	end
	if a.whip ~= 0 then
		for _, x in kind.Tail do
			add(x.name, 0, a.whip * (0.45 + 0.12 * x.depth), 0)
		end
	end
	if a.curl ~= 0 then
		for _, x in kind.Spine do
			add(x.name, 0, a.curl * 0.4, 0)
		end
	end
	if a.reach ~= 0 then
		for _, x in kind.Tent do
			local axis = x.dir:Cross(V3(x.dir.X * 0.6, 1, x.dir.Z * 0.6))
			if axis.Magnitude > 0.01 then
				axis = axis.Unit * a.reach * 0.45 / (1 + 0.4 * x.depth)
				add(x.name, axis.X, axis.Y, axis.Z)
			end
		end
		for _, x in kind.Fin do
			add(x.name, 0, 0, x.side * 0.4 * a.reach / (1 + 0.5 * x.depth))
		end
	end
	if a.raw then
		for name, v in a.raw do
			add(name, v.X, v.Y, v.Z)
		end
	end
end

return Acting
