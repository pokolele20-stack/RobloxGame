--!strict
-- Барабаны у костра: четыре разных места, общий такт от часов сервера. Партию считают обе стороны экрана одинаково, договариваться не нужно: сел в любой миг и попал в ритм.
-- Фраза 32 доли, 16 секунд. 0–20 игра, 20–22 дробь, 22–24 все замерли с поднятыми руками, 24 общий удар, дальше отвечает огонёк в костре.
-- Доля, стороны и сила каждого удара лежат в score, по ним тело бьёт, шкура прогибается и звучит звук.
local Drums = {}
local V3, CF, A = Vector3.new, CFrame.new, CFrame.Angles
local clamp, floor, sin, cos, exp, pi = math.clamp, math.floor, math.sin, math.cos, math.exp, math.pi
Drums.FIRE = V3(0, 0, 222)
Drums.R = 10.5
Drums.SEATS = 4
Drums.REACH = 13
Drums.BEAT = 0.5
Drums.PHRASE = 32
Drums.ROLL, Drums.HUSH, Drums.SLAM, Drums.AGAIN = 20, 22, 24, 28
Drums.TAKE = 0.45 -- вспрыгнул, сел
Drums.GRIP, Drums.LIFT = 0.42, 0.5 -- наклонился и взялся за ручки, поднял
-- 1 батут, 2 большой с колотушками, 3 пара под ладони, 4 крышки. Подковой: со стороны дороги к костру открыто, оттуда же смотрит камера.
Drums.ANGLES = { -0.56, 0.56, -1.72, 1.72 }
function Drums.seat(i: number): CFrame -- ноль под ногами, -Z к костру
	return CF(Drums.FIRE) * A(0, Drums.ANGLES[i], 0) * CF(0, 0, Drums.R)
end
function Drums.walk(far: number): number
	return clamp(far / 5, 0.5, 2.4)
end

export type Hit = { at: number, side: number, power: number } -- side: -1 левая, 1 правая, 0 обе
local BAR: { { { number } } } = {
	{ { 0, 0, 1 }, { 2, 0, 1 } },
	{ { 0, 1, 1 }, { 1, -1, 0.7 }, { 1.5, 1, 0.6 }, { 2, -1, 0.9 }, { 3, 0, 1 } },
	{ { 0, 1, 0.9 }, { 0.5, -1, 0.5 }, { 0.75, 1, 0.5 }, { 1, -1, 0.8 }, { 1.5, 1, 0.6 }, { 2, -1, 0.9 }, { 2.5, 1, 0.5 }, { 2.75, -1, 0.5 }, { 3, 1, 0.8 }, { 3.5, -1, 0.6 } },
	{ { 1, 0, 0.9 }, { 2.5, 0, 0.55 }, { 3, 0, 1 } },
}
-- Дробь: у батута три прыжка всё выше, у остальных чаще и громче
local ROLL: { { { number } } } = {
	{ { 20, 0, 1 }, { 21, 0, 1 }, { 22, 0, 1 } },
	{ { 20, 1, 0.6 }, { 20.25, -1, 0.6 }, { 20.5, 1, 0.7 }, { 20.75, -1, 0.7 }, { 21, 1, 0.8 }, { 21.25, -1, 0.8 }, { 21.5, 1, 0.9 }, { 21.75, -1, 0.9 }, { 22, 0, 1 } },
	{ { 20, 1, 0.6 }, { 20.25, -1, 0.6 }, { 20.5, 1, 0.7 }, { 20.75, -1, 0.7 }, { 21, 1, 0.8 }, { 21.25, -1, 0.8 }, { 21.5, 1, 0.9 }, { 21.75, -1, 0.9 }, { 22, 0, 1 } },
	{ { 20, 0, 0.7 }, { 20.5, 0, 0.7 }, { 21, 0, 0.8 }, { 21.5, 0, 0.9 }, { 22, 0, 1 } },
}
-- Развязка фразы: "leap" огонёк взлетел и рассыпался салютом, "out" погас, тишина, бьют ещё раз и он вспыхнул.
function Drums.ending(phrase: number): string
	return if (phrase * 7 + 3) % 11 < 4 then "out" else "leap"
end
local scores: { [string]: { Hit } } = {}
function Drums.score(i: number, ending: string): { Hit }
	local key = i .. ending
	local ready = scores[key]
	if ready then
		return ready
	end
	local list: { Hit } = {}
	do
		local function put(at: number, h: { number })
			table.insert(list, { at = at, side = h[2], power = h[3] })
		end
		for bar = 0, 4 do
			for _, h in BAR[i] do
				put(bar * 4 + h[1], h)
			end
		end
		for _, h in ROLL[i] do
			put(h[1], h)
		end
		put(Drums.SLAM, { 0, 0, 2 })
		if ending == "out" then
			put(Drums.AGAIN, { 0, 0, 2 })
		end
		scores[key] = list
	end
	return list
end
-- Доля внутри фразы и номер фразы.
function Drums.beat(now: number): (number, number)
	local b = now / Drums.BEAT
	local p = floor(b / Drums.PHRASE)
	return b - p * Drums.PHRASE, p
end
-- Соседние удары этой стороны: прошлый, следующий и их сила. Через границу фразы тоже.
function Drums.near(i: number, b: number, phrase: number, side: number): (Hit, Hit)
	local list = Drums.score(i, Drums.ending(phrase))
	local last: Hit?, next_: Hit? = nil, nil
	for _, h in list do
		if h.side == 0 or side == 0 or h.side == side then
			if h.at <= b then
				last = h
			elseif not next_ then
				next_ = h
			end
		end
	end
	local function edge(p: number, from: boolean): Hit
		local other = Drums.score(i, Drums.ending(p))
		local best: Hit = other[1]
		for _, h in other do
			if h.side == 0 or side == 0 or h.side == side then
				best = h
				if from then
					break
				end
			end
		end
		local by = if from then Drums.PHRASE else -Drums.PHRASE
		return { at = best.at + by, side = best.side, power = best.power }
	end
	return last or edge(phrase - 1, false), next_ or edge(phrase + 1, true)
end
-- Прогиб шкуры через e секунд после удара: вниз, отскок, дрожь.
Drums.PRESS = 0.24 -- столько ноги едут вместе со шкурой батута
function Drums.dent(e: number): number
	if e < 0 then
		return 0
	elseif e < Drums.PRESS then
		return sin(pi * e / Drums.PRESS)
	end
	return -0.35 * exp(-5 * (e - Drums.PRESS)) * sin((e - Drums.PRESS) * 26)
end
-- Кому огонёк подражает: по кругу, по два такта на каждого из играющих.
function Drums.turn(b: number, phrase: number, seats: { number }): number
	if #seats == 0 then
		return 0
	end
	return seats[(phrase * 3 + floor(b / 8)) % #seats + 1]
end
Drums.TOP = { 2.0, 0, 0, 0 } -- батут выше земли на столько
local _ = cos
return Drums
