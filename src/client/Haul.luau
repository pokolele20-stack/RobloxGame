--!strict
-- Тяга груза: поза зверя в упряжи и его шаги. Beast накладывает её, когда у зверя есть anim.haul.
-- Рывок: присел и отдался назад, упёрся, бросил грудь в ремень. Рывки складываются: предыдущий ещё гаснет, а новый
-- уже начался, поэтому частые нажатия сливаются в одну тягу.
-- Стопа стоит там, где встала, пока тело не уйдёт далеко, и только тогда переносится вперёд: по снегу никто не скользит.
local Haul = {}

-- rest и work: где лапа стоит в покое и в тяге (в длинах ноги, плюс это позади), max: дальше не достаёт, high: как высоко её можно поднять.
export type Foot = { len: number, rest: number, work: number, max: number, high: number, bias: number, tilt: number, group: number, p: number?, from: number, to: number, u: number?, time: number, rel: number, up: number, roll: number }
export type State = {
	s: number, v: number, -- где тело по дороге и как быстро едет
	work: number, -- 0 стоит, 1 тянет не переставая
	pulls: { { t: number, k: number } }, feet: { [string]: Foot }, list: { Foot },
	pound: number?, -- удар о землю, доля от 0 до 1
	shove: boolean?, -- толкает груз руками на бегу
	crawl: number?, -- фаза шага многоногих
	hold: number, -- насколько поза сдвинута, чтобы стоящая лапа доставала до земли
	onStep: ((string, number) -> ())?,
}
type Key = { number }

local clamp, sin, cos, pi, max, min, abs, exp = math.clamp, math.sin, math.cos, math.pi, math.max, math.min, math.abs, math.exp

local function ease(u: number): number
	u = clamp(u, 0, 1)
	return u * u * (3 - 2 * u)
end

-- Секунда рывка: присед (в длинах ноги), сдвиг тела вперёд со знаком минус, наклон, грудь, шея, голова, хвост, пасть, взмах.
local PULL: { Key } = {
	{ 0, 0, 0, 0, 0, 0, 0, 0, 0, 0 },
	{ 0.11, -0.34, 0.13, 0.09, 0.06, 0.26, 0.04, -0.25, -0.1, 0.9 },
	{ 0.24, -0.2, -0.15, -0.19, -0.13, -0.26, 0.18, 0.5, -0.6, -1 },
	{ 0.42, -0.08, -0.07, -0.08, -0.06, -0.12, 0.08, 0.24, -0.25, -0.35 },
	{ 0.85, 0, 0, 0, 0, 0, 0, 0, 0, 0 },
}
-- Удар о землю, от которого меняется мир. Последнее число: насколько подняты передние.
local POUND: { Key } = {
	{ 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0 },
	{ 0.24, -0.2, 0.05, -0.05, -0.04, -0.12, 0.05, 0.1, -0.1, 0.4, 0 },
	{ 0.52, 0.03, 0.03, 0.4, 0.1, 0.12, -0.08, -0.3, -0.35, 1, 1 },
	{ 0.66, 0.04, 0.02, 0.45, 0.1, 0.16, -0.12, -0.35, -0.6, 1.1, 1 },
	{ 0.76, -0.3, -0.05, -0.14, -0.12, -0.2, 0.1, 0.6, -0.75, -1.1, 0 },
	{ 0.86, -0.24, -0.03, -0.08, -0.1, -0.24, 0.12, 0.3, -0.4, -0.6, 0 },
	{ 1, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0 },
}
Haul.HIT = 0.76 -- на этой доле удара лапы касаются земли

-- Гладкая кривая через ключи, столбец i.
local function curve(keys: { Key }, t: number, i: number): number
	local n = #keys
	if t <= keys[1][1] then
		return keys[1][i]
	elseif t >= keys[n][1] then
		return keys[n][i]
	end
	local k = 1
	while keys[k + 1][1] < t do
		k += 1
	end
	local a, b = keys[k], keys[k + 1]
	local before, after = keys[max(1, k - 1)], keys[min(n, k + 2)]
	local w = b[1] - a[1]
	local ma = (b[i] - before[i]) / (b[1] - before[1]) * w
	local mb = (after[i] - a[i]) / (after[1] - a[1]) * w
	local u = (t - a[1]) / w
	local u2, u3 = u * u, u * u * u
	return (2 * u3 - 3 * u2 + 1) * a[i] + (u3 - 2 * u2 + u) * ma + (3 * u2 - 2 * u3) * b[i] + (u3 - u2) * mb
end

function Haul.new(s: number): State
	return { s = s, v = 0, work = 0, hold = 0, pulls = {}, feet = {}, list = {} }
end

function Haul.pull(h: State, k: number)
	table.insert(h.pulls, { t = 0, k = k })
end

-- Насколько сейчас натянута верёвка от рывков: 0 провисла, 1 струна.
function Haul.tight(h: State): number
	local out = 0.35 + 0.4 * h.work
	for _, p in h.pulls do
		out += if p.t < 0.13 then -0.6 * sin(p.t / 0.13 * pi / 2) else 1.2 * (1 - ease((p.t - 0.35) / 0.45))
	end
	return clamp(out, 0, 1)
end

-- Шаги. Ноги ходят двумя группами, вторая ждёт, пока первая встанет. Нога, которая вот-вот вытянется в струну, шагает раньше.
function Haul.walk(feet: { Foot }, s: number, v: number, work: number, dt: number, onStep: ((Foot) -> ())?)
	local need, air = { -9, -9 }, { false, false }
	for _, f in feet do
		f.p = f.p or s - f.rest * f.len
		if f.u then
			air[f.group] = true
		else
			local rel = (s - f.p :: number) / f.len
			f.bias = min(f.rest + (f.work - f.rest) * work, f.max - 0.2)
			need[f.group] = max(need[f.group], rel - f.bias - 0.24, rel - f.max + 0.06)
		end
	end
	for _, f in feet do
		local mine, other = need[f.group], 3 - f.group
		if not f.u then
			local off = (s - f.p :: number) / f.len - f.bias
			local go = mine > 0 and off > -0.05 and not air[f.group] and mine >= need[other] and (not air[other] or mine > 0.2)
			if go or (v < 0.5 and abs(off) > 0.17 and not air[1] and not air[2]) then
				f.u, f.from, f.tilt = 0, f.p :: number, f.roll
				f.time = clamp(0.2 * (f.len / 4) ^ 0.35, 0.14, 0.32)
				if v > 0.5 then
					f.time = max(0.09, min(f.time, 0.5 * f.len / v))
				end
				f.to = s + v * f.time - (f.bias - (if go then 0.2 else 0)) * f.len
			end
		end
		local u = f.u
		if u then
			u += dt / f.time
			if u >= 1 then
				f.p, f.u = f.to, nil
				if onStep then
					onStep(f)
				end
			else
				f.u = u
				f.rel = (s - f.from - (f.to - f.from) * ease(u)) / f.len
				f.up = f.high * sin(pi * u ^ 0.8)
				local swing = sin(pi * min(1, u * 1.15))
				f.roll = (if u < 0.43 then f.tilt * (1 - swing) else 0) - 0.65 * swing
			end
		end
		if not f.u then
			f.rel = (s - f.p :: number) / f.len
			f.up = 0
			f.roll = -0.7 * ease((f.rel - f.bias - 0.1) / 0.4) -- пятка отрывается, когда нога далеко позади
		end
	end
end

-- Дополняет общую позу кадра. Отдаёт точку, вокруг которой наклоняется тело, и гребок для плавников и щупалец.
function Haul.pose(h: State, dt: number, o: any, foot: { [string]: { number } }, rest: { [string]: number }, legs: { any }, rig: any): (Vector3, number)
	local tall = rig.height
	if h.shove then
		-- Йети толкает: руки на грузе, дальше шагает и упирается как двуногий.
		local own = {}
		for _, l in legs do
			if l.front then
				foot[l.name] = { 1.05, -0.95, 0.2 }
				rest[l.name] = 0
			else
				table.insert(own, l)
			end
		end
		legs = own
	end
	local down, front, back, hips = 0, Vector3.zero, Vector3.zero, 0
	local bow, squat = 1e9, 1e9 -- на сколько могут просесть передние и задние
	local stand = 0 -- высота таза над щиколоткой
	for _, l in legs do
		if l.down then
			down += 1
			local fold = min(0.33 * (l.h.Y - l.a.Y), 0.4 * (l.h.Y - l.a.Y - abs(l.l1 - l.l2)))
			if l.front then
				front += Vector3.new(0, l.h.Y, l.h.Z)
				bow = min(bow, fold)
			else
				back += Vector3.new(0, l.h.Y, l.h.Z)
				hips += 1
				squat, stand = min(squat, fold), l.h.Y - l.a.Y
			end
		end
	end
	local swim = rig.gait == "fly"
	local four, two = down >= 4 and not swim, down > 0 and down < 4 and not swim
	local len = if (four or two) and legs[1] then legs[1].len / tall else 0.22 -- присед считается от длины ноги
	local w = h.work
	-- Упёрся: корпус ниже, тело впереди лап, голова опущена.
	local sum = { 0, 0, 0, 0, 0, 0, 0, 0, 0, 0 }
	for i = #h.pulls, 1, -1 do
		local p = h.pulls[i]
		p.t += dt
		if p.t > 0.85 then
			table.remove(h.pulls, i)
		else
			local k = p.k * (1 - 0.35 * w)
			for c = 2, 10 do
				sum[c] += curve(PULL, p.t, c) * k
			end
		end
	end
	local fore = 0
	if h.pound then
		for c = 2, 10 do
			sum[c] += curve(POUND, h.pound, c)
		end
		fore = clamp(curve(POUND, h.pound, 11), 0, 1)
	end
	local lean = if four then -0.07 elseif two then -0.17 * clamp(rig.size.Y / rig.size.Z, 0.8, 1.8) else -0.1
	local bend = if two then 1.5 else 1
	if two and h.pound then
		sum[4] *= 0.35 -- двуногий не встаёт на дыбы, а топает
	end
	if swim then
		-- Плывущий ложится брюхом на снег: ниже земли его не пустит проверка в Beast.
		o.lift = -0.2
		sum[2] = if h.pound then sum[2] * 0.4 + 1.9 * fore else 0
		o.beat *= 1 - 0.7 * w
	end
	if two then -- двуногий толкает вытянутыми ногами: таз впереди стоп, присед мелкий
		sum[2] *= if h.pound then 1 else 0.5
		sum[3] *= 1.5 * min(1, 3 * stand / tall) -- у приземистого колено перекидывалось бы через стопу
	end
	o.lift += (sum[2] - (if two then 0.05 else 0.12) * w) * len
	o.slide += sum[3] - 0.03 * w
	o.pitch += (sum[4] + lean * w) * bend
	o.chest += sum[5]
	-- Рык в упряжи идёт вперёд: в небо морда пряталась бы за гривой от низкой камеры.
	local cry = (o.flash or 0) * w
	o.neck += sum[6] - (if two then 0 else 0.16) * w - 0.3 * cry
	o.head += sum[7] + 0.1 * w - 0.4 * cry
	o.tail += (sum[8] + 0.12 * w) * (if swim then 1.5 else 1)
	o.jaw += sum[9] - 0.12 * w
	o.ears -= 0.4 * w + 0.35 * max(0, -sum[9])
	o.spread += min(1, abs(sum[10]) + 0.3 * w)
	o.beat += sum[10] * 0.9
	o.look *= 1 - 0.8 * w
	o.arms += 0.5 * w + 1.2 * fore

	-- Шаги.
	if down > 0 and not swim then
		if #h.list == 0 then
			for _, l in legs do
				if l.down then
					local right, hind = l.side > 0, not l.front
					local middle = string.sub(l.name, 4, 4) == "M"
					local reach = (0.97 * (l.l1 + l.l2)) ^ 2 - (l.h.Y - l.a.Y) ^ 2
					local f: Foot = {
						high = clamp(0.4 * (l.h.Y - l.a.Y - abs(l.l1 - l.l2)) / l.len, 0.06, 0.34),
						len = l.len, rest = 0, bias = 0, tilt = 0, max = max(0.2, (max(0, reach) ^ 0.5 - l.a.Z + l.h.Z) / l.len), work = if two then 0.42 elseif hind then 0.24 else 0.08,
						group = if two then (if right then 1 else 2) else (if right ~= (hind and not middle) then 1 else 2), -- по диагонали
						from = 0, to = 0, time = 0.2, rel = 0, up = 0, roll = 0,
					}
					h.feet[l.name] = f
					table.insert(h.list, f)
				end
			end
		end
		for _, l in legs do
			local f = h.feet[l.name]
			if f and f.len ~= l.len then
				f.len = l.len -- зверь подрос
			end
		end
		Haul.walk(h.list, h.s, h.v, w, dt, function(f: Foot)
			local hook = h.onStep
			if hook then
				for name, own in h.feet do
					if own == f then
						hook(name, f.len)
					end
				end
			end
		end)
		for name, f in h.feet do
			foot[name] = { f.up, f.rel, f.roll }
		end
		if fore > 0 then
			for _, l in legs do
				if four and l.front then
					foot[l.name] = { 0.42 * fore, -0.2 * fore, -0.8 * fore }
					rest[l.name] = 1 - fore
				elseif two and rig.gait == "hop" then
					rest[l.name] = 1 - fore
				elseif two and l.side > 0 then
					foot[l.name] = { 0.6 * fore, -0.35 * fore, -0.2 * fore }
				end
			end
			if rig.gait == "hop" then
				o.lift += 0.45 * fore
			end
		end
	elseif swim then
		-- Лапы плывущего подгребают вместе с крыльями.
		for _, l in legs do
			foot[l.name] = { 0.3, (if l.front then -0.35 else 0.35) * sum[10] - 0.15, -0.5 }
		end
	end

	local hinge = Vector3.new(0, tall * 0.4, 0)
	if four and hips > 0 and down > hips then
		front, back = front / (down - hips), back / hips
		hinge = (front + back) / 2 + (back - front) / 2 * fore
		-- Передние складываются только до половины запаса: дальше колено выворачивает.
		local drop = -(o.lift * tall + o.pitch * (back.Z - front.Z) / 2)
		local k = min(1, max(0, bow) / max(0.01, drop))
		o.lift *= k
		o.pitch *= k
	elseif two and hips > 0 then
		hinge = back / hips
		o.lift = max(o.lift, -max(0, squat) / tall)
	end
	-- Стоящая лапа не отрывается и не едет за телом: у четвероногого таз не выше, чем достают задние ноги,
	-- двуногий бросает тело вперёд и назад, только пока хватает ноги.
	if (four or two) and fore == 0 then
		local pitch: number, near: number, far: number = o.pitch, -1e9, 1e9
		for _, l in legs do
			local f = h.feet[l.name]
			if f and not l.front then
				local long = ((if two then 0.985 else 0.998) * (l.l1 + l.l2)) ^ 2
				local ankle = (if l.bones[3] ~= "" then l.a.Y * cos(f.roll) - l.toe * sin(f.roll) else l.a.Y) + f.up * l.len
				local tail = l.a.Z + f.rel * l.len - l.h.Z -- насколько стопа позади таза
				local high = l.h.Y + o.lift * tall + (rig.anim.raise or 0) - ankle
				if two then
					local span = max(0, long - high * high) ^ 0.5
					near, far = max(near, tail - span), min(far, tail + span)
				elseif l.h.Z > hinge.Z then
					local behind = tail - o.slide * tall
					pitch = max(pitch, (high - max(0, long - behind * behind) ^ 0.5) / (l.h.Z - hinge.Z))
				end
			end
		end
		-- Поправка входит за пару кадров, а отпускает медленнее: лапа поднялась, а таз не подпрыгнул.
		local want = 0
		if two then
			want = clamp(o.slide * tall, min(near :: number, far :: number), max(near :: number, far :: number)) / tall - o.slide
		else
			want = max(0, min(0, pitch) - o.pitch)
		end
		h.hold += (want - h.hold) * (1 - exp(-dt * (if abs(want) > abs(h.hold) then 40 else 9)))
		if two then
			o.slide += h.hold
		else
			o.pitch += h.hold
		end
	end
	return hinge, sum[10]
end

return Haul
