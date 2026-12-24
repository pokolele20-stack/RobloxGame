--!strict
-- Поза зверя в сцене: упёрся, ткнулся, сел, качает головой, смотрит в сторону. Beast накладывает её поверх покоя, когда у зверя есть anim.pose.
-- Каждый слой это доля от 0 до 1, доли плавно идут к желаемым, поэтому позы перетекают без рывка.
local Act = {}

export type Act = {
	brace: number, sit: number, no: number, look: number, bump: number, bow: number, -- сколько каждой позы сейчас
	want: { brace: number, sit: number, no: number, look: number, bow: number },
	t: number, seed: number, clear: () -> (),
}

local sin, exp, max = math.sin, math.exp, math.max
-- С какой скоростью входит в позу: упирается сразу, садится с весом.
local RATE = { brace = 16, sit = 5.5, no = 9, look = 6, bow = 7 }

function Act.new(anim: any): Act
	local a: Act
	a = {
		brace = 0, sit = 0, no = 0, look = 0, bump = 0, bow = 0, t = 0, seed = math.random() * 6,
		want = { brace = 0, sit = 0, no = 0, look = 0, bow = 0 },
		clear = function()
			anim.pose = nil
		end,
	}
	anim.pose = a
	return a
end

-- Ткнулся носом: шея складывается, корпус догоняет, потом отдаёт назад.
function Act.hit(a: Act)
	a.bump = 1
end

-- o: слои позы Beast, foot: стопы (подъём, вынос назад, наклон в длинах ноги). Возвращает точку, вокруг которой наклоняется корпус.
function Act.pose(a: Act, dt: number, o: any, foot: { [string]: { number } }, legs: { any }, rig: any, hinge: Vector3): Vector3
	a.t += dt
	local w = a.want
	for name, rate in RATE :: { [string]: number } do
		local now = (a :: any)[name]
		;(a :: any)[name] = now + ((w :: any)[name] - now) * (1 - exp(-dt * rate))
	end
	a.bump *= exp(-dt * 7)
	local anim, h = rig.anim, rig.height
	anim.next = anim.t + 1 -- обычные жесты покоя молчат, пока идёт сцена
	anim.want = nil
	local t, float = a.t + a.seed, rig.gait == "fly" or rig.gait == "bird"
	local front, count = Vector3.zero, 0
	for _, l in legs do
		if l.front then
			front += Vector3.new(0, l.h.Y, l.h.Z)
			count += 1
		end
	end
	local four = count > 0 and #legs > count
	-- Упёрся: зад вниз, передние выставлены вперёд, голова отброшена, уши прижаты. Дрожит, пока скользит.
	local b = a.brace
	if b > 0.01 then
		o.lift -= (if float then -0.05 else 0.07) * b
		o.pitch += (if four then 0.24 elseif float then 0.32 else 0.2) * b
		o.slide += 0.1 * b
		o.neck, o.head = o.neck + 0.12 * b, o.head - 0.16 * b
		o.jaw -= 0.42 * b
		o.ears -= 0.6 * b
		o.tail -= 0.3 * b
		o.beat += 0.7 * b * sin(t * 17)
		o.spread += b
		o.arms += 0.8 * b
		o.roll += 0.03 * b * sin(t * 31)
		for _, l in legs do
			local f = foot[l.name]
			f[1] *= 1 - b
			f[2] += ((if l.front then -0.42 else -0.3) + 0.03 * sin(t * 27 + l.side) - f[2]) * b
			f[3] += (0.32 - f[3]) * b
		end
	end
	-- Удар носом о створки.
	local k = a.bump
	if k > 0.01 then
		o.slide -= 0.1 * k
		o.neck += 0.5 * k
		o.head -= 0.5 * k
		o.chest -= 0.12 * k
		o.pitch -= 0.1 * k
		o.jaw -= 0.1 * k
		o.ears += 0.7 * k
		o.tail += 0.5 * k
		o.blink = k > 0.35
	end
	-- Сел: у четвероногого зад опускается вокруг передних бёдер, остальные приседают ниже.
	local s = a.sit
	if s > 0.01 then
		local breath = sin(t * 1.9)
		if four then
			hinge = hinge:Lerp(front / count, s)
			o.pitch += 0.46 * s
			o.lift -= 0.02 * s
			o.neck -= 0.12 * s
			o.chest += 0.06 * s
			o.tail += 0.35 * s
			for _, l in legs do
				local f = foot[l.name]
				if not l.front then
					f[2] += (-0.34 - f[2]) * s
					f[3] *= 1 - s
				end
			end
		elseif #legs > 0 and not float then
			o.lift -= 0.34 * (legs[1].len / h) * s
			o.neck -= 0.05 * s
		elseif float then
			o.lift += (0.03 + 0.02 * breath - o.lift) * s
		end
		o.neck += 0.03 * breath * s
	end
	-- Качает головой: нет так нет. Голова идёт впереди, уши и крен догоняют.
	local n = a.no
	if n > 0.01 then
		o.look += 0.55 * n * sin(t * 11)
		o.tilt += 0.22 * n * sin(t * 11 - 0.9)
		o.ears -= 0.35 * n * (0.6 + 0.4 * sin(t * 11 - 1.4))
		o.neck -= 0.1 * n
		o.blink = o.blink or n > 0.6 and sin(t * 5.5) > 0.2
	end
	-- Оглянулся: сначала глаза и голова, за ними грудь.
	local l = a.look
	if math.abs(l) > 0.01 then
		o.look += 1.35 * l
		o.chestY += 0.38 * l
		o.tilt -= 0.16 * l + 0.05 * sin(t * 1.3) * math.abs(l)
		o.neck += 0.12 * math.abs(l)
		o.ears += 0.2 * math.abs(l)
	end
	local c = a.bow
	if c > 0.01 then
		o.pitch -= 0.2 * c
		o.neck -= 0.3 * c
	end
	return hinge
end

-- Сцена кончилась: всё возвращается в покой, потом слой снимается.
function Act.rest(a: Act)
	a.want = { brace = 0, sit = 0, no = 0, look = 0, bow = 0 }
end

function Act.busy(a: Act): boolean
	return max(a.brace, a.sit, a.no, math.abs(a.look), a.bump, a.bow) > 0.02
end

return Act
