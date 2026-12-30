--!nonstrict
-- Патефон-улитка: тронул раковину, труба расправилась, пошла музыка. У каждого тела свой танец и свой выход посередине, улитка подпрыгивает в такт, рожки качаются. Выросший поёт с трубой дуэтом.
local Bow = require(script.Parent.Bow)
local Kit = require(script.Parent.Kit)
local Acts = require(script.Parent.Acts)
local Touch = require(script.Parent.Touch)
local CF, V3, A = CFrame.new, Vector3.new, CFrame.Angles
local pi, min, max, sin, cos, abs, clamp, exp, floor = math.pi, math.min, math.max, math.sin, math.cos, math.abs, math.clamp, math.exp, math.floor
local ease, hill = Kit.ease, Kit.hill
local PIPE = V3(0, 4.9, 1.3)

local function player(k: any, beat: number): any
	local o: any = { c = k:at(0, 0, 0), body = Acts.thing(k, "Body"), beat = beat, on = 99, off = 999, sing = {} }
	-- Где в такте: целая часть номер удара, дробная сколько от него прошло. force: играет ли вообще.
	local function phase(t: number): (number, number)
		if t < o.on then
			return 0, 0
		end
		local last = min(t, o.off)
		local p = (last - o.on) / beat
		if t > o.off then -- завод кончился: такт замедляется
			local u = min(1, (t - o.off) / 0.9)
			p += (0.9 / beat) * (u - u * u / 2)
		end
		if o.stuck and t > o.stuck[1] and t < o.stuck[2] then -- пластинку заело
			p = floor((o.stuck[1] - o.on) / beat) + ((t - o.stuck[1]) / (beat / 3)) % 1 * 0.4
		end
		return p, if t > o.off then 1 - ease((t - o.off) / 0.9) else ease((t - o.on) / 0.25)
	end
	table.insert(o.body.layers, function(t: number): (CFrame, Vector3)
		local p, f = phase(t)
		if f <= 0 then
			return CFrame.identity, V3(1, 1, 1)
		end
		local u = p % 1
		local s = (hill(u, -0.02, 0.06, 0.1, 0.42) - 0.75 * hill(u, 0.35, 0.62, 0.7, 1)) * f -- присела на ударе, вытянулась, качнулась в другую сторону
		return A(0, 0, 0.085 * sin(pi * p) * f), V3(1 + 0.12 * s, 1 - 0.2 * s, 1 + 0.12 * s)
	end)
	k:toy("Pipe", function(t: number): (CFrame, Vector3?)
		local p, f = phase(t)
		local s = exp(-4.5 * (p % 1)) * f
		local wake = if t > o.on then 0.5 * exp(-5 * (t - o.on)) * sin(19 * (t - o.on)) else 0 -- расправилась
		local droop = if t > o.off then 0.32 * ease((t - o.off) / 0.8) * (1 - ease((t - o.off - 1) / 0.6)) else 0
		local a, big = 0, 0
		for _, q in o.sing do
			local h = hill(t, q[1], q[1] + 0.18, q[2] - 0.15, q[2])
			a += h
			big += h * (0.8 + 0.2 * sin(26 * t))
		end
		return A(-0.12 * s + droop - 0.22 * a, 0, -0.15 * sin(pi * p) * f), V3(1 + 0.12 * s + 0.4 * wake + 0.22 * big, 1 + 0.1 * s - 0.4 * wake + 0.1 * big, 1 + 0.12 * s + 0.4 * wake + 0.22 * big)
	end)
	for i = 1, 2 do
		k:toy("Stalk" .. i, function(t: number): (CFrame, Vector3?)
			local p, f = phase(t)
			local up = if t > o.on then 0.4 * exp(-6 * (t - o.on)) * sin(22 * (t - o.on)) else 0
			local own = if i == 1 then 1 else -1
			return A(0.22 * cos(pi * p) * f + up, 0, 0.26 * sin(pi * p + own * 0.5) * f), V3(1, 1 + 0.12 * exp(-5 * (p % 1)) * f + up, 1)
		end)
	end
	local horn = k:at(PIPE.X, PIPE.Y + 1.6, PIPE.Z - 2.4)
	-- Музыка с on до off; ноты вылетают из трубы на каждый второй удар.
	function o.play(on: number, off: number)
		o.on, o.off = on, off
		Touch.sound(k, on, "snail", 0.48 / beat, 0.8, function(): number -- запись в 125 ударов в минуту, у каждого зверя свой темп
			return o.off
		end)
		local n = floor((off - on) / beat)
		for i = 0, n do
			local t = on + beat * i
			if i % 2 == 0 then
				Touch.burst(k, t + 0.04, horn, "note", if i % 4 == 0 then 3 else 2, 1)
			end
		end
	end
	function o.blow(t: number, count: number, size: number)
		Touch.burst(k, t, horn, "note", count, size)
	end
	-- Ближайший удар не раньше t.
	function o.next(t: number): number
		return o.on + math.ceil((t - o.on) / beat - 0.02) * beat
	end
	return o
end

-- Тронул раковину чем привык. Возвращает секунду касания.
local function start(k: any, o: any, t: number): number
	if k.big and k.s == "yeti_king" then -- до раковины кулаком идти дольше, чем танцевать: топнул с места, улитку подбросило, и она заиграла
		local s = k:last()
		k:look(t, "thing", 0.8)
		k:pose(t, t + 0.25, t + 0.4, t + 0.55, { neck = 0.1, tilt = 0.2 * k.dir, ears = 0.4 })
		local down = k:leap(t + 0.4, s[2], s[3], 0, 1.4, 0)
		k:cue(down, "thud", 1)
		k:snow(down, V3(s[2], 0.1, s[3] + k.foot.mid), 3, 1)
		o.body.hop(down, 1.4)
		return down
	end
	local z = Acts.edge(k, 2)
	local y = clamp(0.42 * k.h, 1.6, if k.big then 4.8 else 3)
	return (Acts.strike(k, t, V3(o.c.X, y, z - 0.35), 0, 3.6, if k.big then 0.55 else 0.45, if k.s == "spirit_stag" then "paw" else nil)) -- оленю нагнуться лбом: рога уходят в снег, он стучит копытом
end

-- Выход посередине танца: у каждого тела свой. Возвращает, когда снова стоит лицом к улитке.
local function solo(k: any, o: any, t: number, short: boolean?): number
	local s, kind, d, beat = k:last(), k.kind, k.dir, o.beat
	local x, z, h = s[2], s[3], k.h
	if k.air then -- бочка через крыло
		local time = 0.95 + 0.01 * h
		k:wait(t)
		k:glide(t + time * 0.5, x, s.y + max(1.2 + 0.4 * h, 0.9 * k:tip("nose").Y), z, 0)
		k:glide(t + time, x, s.y, z, 0)
		k:raw(function(now: number, out: { [string]: Vector3 })
			if now > t and now < t + time then
				out.Body = V3(0, 0, Acts.lap(d * ease((now - t) / time)))
			end
		end)
		k:pose(t, t + 0.15, t + time - 0.15, t + time + 0.1, { spread = -0.3, fold = 0.5, tail = 0.4 })
		k:cue(t + 0.1, "gust", 0.4)
		return t + time
	elseif kind == "hoof" then -- свечка: перебирает копытами в такт
		local down = t + 2 * beat + 0.2
		k:rear(t, t + 0.4, down, 0.42)
		k:pose(t + 0.35, t + 0.5, down - 0.3, down - 0.1, { neck = 0.16, tail = 0.7, ears = 0.5 })
		k:cue(down, "thud", 0.5)
		o.body.hop(down, 0.35)
		return down + 0.15
	elseif kind == "heavy" or k.s == "yeti_king" then -- два тяжёлых притопа, улитку подбрасывает
		for i = 1, 2 do
			local keep = k.body.sink
			k.body.sink = 0.16
			local down = k:leap(t, x, z, 0, 0.35 + 0.02 * h, 0)
			k.body.sink = keep
			k:cue(down, "thud", 0.9)
			k:snow(down, V3(x, 0.1, z) + V3(0, 0, k.foot.mid), 2, 0.6)
			k:pose(down - 0.05, down + 0.08, down + 0.14, down + 0.4, { roll = 0.08 * (if i == 1 then d else -d), neck = -0.12, ears = 0.6 })
			o.body.hop(down, 0.5 + 0.3 * i)
			t = o.next(down + 0.2)
		end
		return t
	elseif not short and (kind == "paw" or kind == "low") and Kit.free(k.info, x, z, pi) then -- прыжком задом к улитке, виляет хвостом в такт, прыжком обратно
		local up = 0.9 + 0.05 * h
		local mid = V3(x, 0, z + k.foot.mid)
		local there = k:leap(t, x, mid.Z + k.foot.mid + Acts.room(k, x, z, 0, 0.8 + 0.45 * h), 0, up, pi * d)
		local wag = there + 0.05
		local out = wag + 3 * beat
		k:pose(there, there + 0.1, out - 0.15, out, { pitch = -0.1, lift = -0.04, tail = 0.8, look = 0.5 * d, neck = 0.14 })
		k:curve(wag, out, "shift", function(now: number): number
			return 0.05 * sin(2 * pi * (now - wag) / beat) * hill(now, wag, wag + 0.1, out - 0.1, out)
		end)
		k:curve(wag, out, "whip", function(now: number): number
			return 0.9 * sin(2 * pi * (now - wag) / beat - 0.8) * hill(now, wag, wag + 0.1, out - 0.1, out)
		end)
		return k:leap(out - 0.1, x, z, 0, up, 2 * pi * d)
	end
	-- Остальные: прыжок с полным оборотом.
	local up = if kind == "hop" then 3.2 elseif kind == "bird" then 1.8 + 0.05 * h else 1.4 + 0.04 * h
	local down = k:leap(t, x, z, 0, up, 2 * pi * d)
	k:pose(down - Acts.time(up), down - 0.7 * Acts.time(up), down - 0.15, down + 0.05, { arms = 1.2, spread = 1, ears = 0.8, tail = 0.6, curl = 0.6 * d, neck = 0.14 })
	k:cue(down, "thud", 0.4)
	o.body.hop(down, 0.4)
	return down
end

-- Танец куплетами: прыжок боком в одну сторону и в другую, потом два притопа. Парящий ходит перед трубой восьмёркой.
local function boogie(k: any, o: any, a: number, b: number): number
	local beat, s = o.beat, k:last()
	local x, z, yaw = s[2], s[3], s.yaw
	if k.air then
		local wide = clamp(0.5 + 0.13 * k.h, 1, 2.6)
		while wide > 0.6 and not (Acts.open(k, V3(x - wide, 0, z), V3(x + wide, 0, z), 0)) do
			wide -= 0.4
		end
		local n, t = floor((b - a) / beat + 0.05), a
		k:wait(a)
		for i = 1, n do
			local side = if i % 2 == 1 then k.dir else -k.dir
			local last = i == n
			k:glide(t + beat, if last then x else x + wide * side, s.y + (if last then 0 else 0.25 + 0.03 * k.h), z, if last then 0 else -0.22 * side)
			k:pose(t, t + beat * 0.5, t + beat * 0.55, t + beat * 1.3, { roll = -0.34 * side, tail = 0.6 * (if i % 2 == 0 then 1 else -0.4), look = 0.25 * side, beat = 0.7, spread = 0.4, tilt = 0.25 * side, neck = 0.1 })
			t += beat
		end
		return t
	end
	if k.big or k.kind == "hop" or k.s == "shroom_armadillo" then
		return Acts.dance(k, a, b, beat, function(hit: number)
			o.body.hop(hit, if k.big then 0.6 else 0.15)
			if k.big then -- притопнул: снег из-под лапы, улитка подскочила
				k:cue(hit, "thud", 0.7)
				k:snow(hit, V3(x, 0.1, z + k.foot.front), 1.4, 0.4)
			end
		end, if k.big then 2.3 else 1.4)
	end
	local t = a
	while t + beat <= b + 0.02 do
		for i = 1, 2 do
			if b - t < beat * (3 - i) - 0.02 then
				break
			end
			local keep = k.body.sink
			k.body.sink = 0.1
			local down = k:leap(t, x, z, 0, min(1.5, 0.7 * Kit.G * (beat - 0.16) ^ 2 / 8), yaw + (if i == 1 then 0.6 * k.dir else 0))
			k.body.sink = keep
			k:cue(down, "thud", 0.35)
			local side = if i == 1 then k.dir else -k.dir
			k:pose(t, t + 0.12, down - 0.05, down + 0.12, { tail = 0.8, whip = 0.8 * side, ears = 0.7, arms = 1.1, spread = 0.9, tilt = 0.32 * side, neck = 0.16, curl = 0.5 * side })
			t = max(down + 0.03, t + beat)
		end
		t = Acts.dance(k, t, min(b + 0.02, t + 2 * beat + 0.02), beat, nil, if k.kind == "hoof" then 1.7 else 2.3)
	end
	return t
end

local function party(k: any): any?
	local h = k.h
	local beat = 0.42 + 0.006 * h
	local o = player(k, beat)
	local t = k:notice(true)
	local hit = start(k, o, t)
	local off = o.on
	o.on = hit
	-- Труба расправилась у самой морды.
	local shy = k.temper == "shy" or k.temper == "sleepy"
	local down
	if shy or k.kind == "hop" then
		down = Acts.startle(k, hit + 0.12, 0.7)
	else
		k:pose(hit + 0.1, hit + 0.22, hit + 0.4, hit + 0.6, { neck = 0.24, ears = 0.9, tilt = 0.28 * k.dir, flash = 0.4 })
		local s = k:last()
		local back = Acts.room(k, s[2], s[3], 0, 0.8 + 0.1 * h)
		down = if k.big then hit + 0.3 else Acts.walk(k, hit + 0.35, s[2], s[3] + back, 1, 0.8, 0) -- выросший притопывает сразу
	end
	k:look(hit + 0.1, "", 0)
	local quick = (k.hurry or 0) > 0.5
	local at = k:last()
	local home = (if k.air then max(0, V3(at[2], 0, at[3]).Magnitude - (if k.s == "crystal_dragon" then 3 else 5)) / (k.body.speed * 0.6) else V3(at[2], 0, at[3]).Magnitude / (k.body.speed * 0.48)) * (if k.s == "yeti_king" then 1.35 else 1) -- шагом на место; йети стоит вполоборота, ему дальше
	off = max(hit + beat * (if home > 1 then 3 else 6), k.long - 0.65 - max(0.4, home))
	o.play(hit, off)
	local a = o.next(down + 0.05)
	local mid = o.next(a + (off - a) * (if quick then 0.25 else 0.4))
	local b = boogie(k, o, a, mid + 0.02)
	if k.joke then -- заело: дёргается на одном шаге вместе с трубой, топнул, и пошло дальше
		o.stuck = { b, b + beat * 2 }
		for i = 0, 5 do
			local q = b + beat / 3 * i
			k:pose(q, q + 0.05, q + 0.06, q + beat / 3, { tilt = 0.3 * k.dir, roll = 0.06, lift = -0.03, ears = 0.6 })
			k:cue(q, "peck", 0.3)
		end
		b += beat * 2
	end
	if k.big then -- дуэт: труба тянется к нему, он поёт, ноты в лицо сдувают шерсть
		local s = b + 0.05
		local e = s + clamp(off - s, 0.75, 1.35) -- домой далеко: поёт короче
		table.insert(o.sing, { s, e })
		k:pose(s - 0.15, s + 0.02, s + 0.06, s + 0.18, { neck = -0.12, lift = -0.03, ears = -0.3 })
		k:pose(s + 0.05, s + 0.3, e - 0.25, e, { neck = 0.42, head = 0.22, jaw = -0.8, shut = 1, ears = -0.5, pitch = 0.05, chest = 0.1, tail = 0.4 })
		k:curve(s + 0.2, e, "head", function(now: number): number
			return 0.05 * sin(24 * now) * hill(now, s + 0.2, s + 0.4, e - 0.2, e)
		end)
		k:cue(s + 0.12, "howl", 1)
		for i = 0, 3 do
			o.blow(s + 0.2 + 0.28 * i, 5, 1.3)
		end
		o.body.press(s + 0.1, e - 0.1, 0.1, 0.12)
		b = o.next(e)
	elseif off - b > (if quick then 1.2 else 0.6) then -- домой далеко, а времени в обрез: без сольного прыжка
		b = o.next(solo(k, o, b, off - b < 2.3))
	end
	local e = if off - b > beat * 1.5 then boogie(k, o, b, off + 0.02) else b
	off = max(off, e)
	o.off = off
	-- Последний удар: замерли красиво, улитка подпрыгнула. Труба сникла, он наклонил голову: ещё?
	k:pose(off - 0.12, off + 0.03, off + 0.3, off + 0.5, { neck = 0.32, arms = 1.2, spread = 1, tail = 0.8, ears = 0.8, jaw = -0.45, chest = 0.08, beat = 0.6 })
	o.body.hop(off, 0.7)
	o.blow(off + 0.05, 8, 1.2)
	k:pose(off + 0.5, off + 0.72, off + 0.9, off + 1.1, { tilt = 0.34 * k.dir, neck = -0.06, ears = 0.5 })
	k:look(off + 0.45, "thing", 1)
	k:finish(off + 0.7)
	return Bow.done(k)
end

-- Долгопят боится и не может устоять: на цыпочках, музыка, прыжок на пять, замер. Ухо в такт. Второе. Пальцы. Танцует весь, а лицо испуганное. Кончилось: опять замер.
local function scared(k: any): any?
	local h, d = k.h, k.dir
	local beat = 0.44
	local o = player(k, beat)
	local t = k:notice(true)
	local s = k:last()
	k:curve(t, t + 0.9, "lift", function(now: number): number -- крадётся: вверх на пальцы, вниз
		return 0.05 * sin(12 * (now - t)) * hill(now, t, t + 0.15, t + 0.75, t + 0.9)
	end)
	k:pose(t, t + 0.2, t + 0.9, t + 1.1, { arms = 0.5, ears = -0.5, neck = -0.12, tail = 0.4 })
	local hit = start(k, o, t)
	local at = k:last()
	local down = k:leap(hit + 0.06, at[2], at[3] + Acts.room(k, at[2], at[3], 0, 1.6), 0, 5, 0)
	local air = Acts.time(5)
	k:cue(down - air, "yip", 1)
	k:pose(down - air - 0.05, down - air + 0.05, down - 0.2, down, { arms = 1.3, ears = 1, flash = 1, jaw = -0.6, neck = 0.2, tail = 0.9 })
	local stop = min(k.long, 7.3 - (k.lead or 0.8)) - 1.1
	o.play(hit, stop)
	o.next(down)
	k:cue(down, "thud", 0.5)
	k:look(down, "", 0)
	-- Лицо испуганное до самого конца.
	k:pose(down - 0.05, down + 0.1, stop + 0.6, stop + 0.9, { flash = 0.5, neck = 0.06 })
	local ear = o.next(down + 0.1)
	local dance = ear + 2 * beat
	k:pose(down, down + 0.12, dance - 0.2, dance, { lift = -0.06, arms = -0.2, tail = -0.2 })
	k:raw(function(now: number, out: { [string]: Vector3 }) -- сперва одно ухо, потом оба
		if now > ear and now < dance + 0.2 then
			local p = (now - ear) / beat
			local tick = exp(-5 * (p % 1)) * 0.7
			out["Ear" .. (if d > 0 then "R" else "L")] = V3(tick, 0, 0)
			if p >= 1 then
				out["Ear" .. (if d > 0 then "L" else "R")] = V3(tick, 0, 0)
			end
		end
	end)
	k:curve(ear + beat, dance, "arms", function(now: number): number -- пальцы
		return 0.35 * abs(sin(pi * (now - ear) / beat)) * hill(now, ear + beat, ear + beat + 0.1, dance - 0.1, dance)
	end)
	k:curve(down + 0.1, dance, "whip", function(now: number): number -- дрожит кончик хвоста
		return 0.18 * sin(17 * now)
	end)
	local b = Acts.dance(k, dance, max(dance + 2 * beat, stop - 0.75) + 0.02, beat, nil, 1.4)
	o.off = max(stop, solo(k, o, b)) -- волчок напоследок, и замер
	-- Пластинка кончилась. Замер, скосил глаза на хозяина.
	k:pose(o.off - 0.05, o.off + 0.08, o.off + 0.6, o.off + 0.9, { lift = -0.05, arms = -0.2, ears = 0.8, tail = -0.2 })
	k:look(o.off + 0.35, "owner", 0.8)
	k:finish(o.off + 0.6)
	_ = s
	return Bow.done(k)
end

return {
	snail = Bow.hurry(function(k: any): any
		Acts.call(k, V3(0, 6.6, 0), "note", 2, function(s: number, node: string): (CFrame?, Vector3?) -- рожки повело на гостя
			return if string.sub(node, 1, 5) == "Stalk" then A(0.3 * s, 0, 0.25 * s) else nil, nil
		end)
		return if k.fan then scared(k) else party(k)
	end),
}
