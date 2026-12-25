--!strict
-- Как друг попадает в сани: ждал за ними, сзади спрыгнул хранитель, друг бежит на месте, получает пинка, летит кувырком и втыкается в задок ногами вверх.
-- Всё здесь зависит только от времени, поэтому каюр и пассажир видят одно и то же. Места в осях саней: x вправо, y вверх, z назад.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shared = ReplicatedStorage:WaitForChild("Shared")
local Rig = require(script.Parent.Rig)
local Guard = require(script.Parent.Guard)
local Double = require(script.Parent.Double)
local Path = require(script.Parent.Path)
local Man = require(script.Parent.SnowMan)
local Move = require(script.Parent.SnowMove)
local Fx = require(script.Parent.Fx)
local Sound = require(script.Parent.Sound)
local Sim = require(Shared:WaitForChild("Sim"))

local Film = {}
local V3, A = Vector3.new, CFrame.Angles
local sin, exp, pi, clamp = math.sin, math.exp, math.pi, math.clamp

local RUN = 1.2 -- от приземления хранителя до пинка
local FLY = 0.95 -- полёт
local STOP = 0.07 -- на ударе всё замирает на два-четыре кадра: так он чувствуется
local PLACE = V3(-2, 0, 17) -- где друг ждёт
local HIT = 16.4 -- где его достаёт пинок
Film.SIT = 1.5 -- через столько после падения он уже сидит

local function ease(u: number): number
	u = clamp(u, 0, 1)
	return u * u * (3 - 2 * u)
end

---------------------------------------------------------------------------
-- Поза числами: так две можно смешать
---------------------------------------------------------------------------
-- hip, knee, arm, folds, wide по два числа (левая, правая), затем lean, neck, turn, twist, fall, hop.
export type Flat = { number }
function Film.flat(p: any): Flat
	local fold, wide = p.folds or { p.fold or 0, p.fold or 0 }, p.wide or { p.splay or 0.1, p.splay or 0.1 }
	return { p.hip[1], p.hip[2], p.knee[1], p.knee[2], p.arm[1], p.arm[2], fold[1], fold[2], wide[1], wide[2], p.lean or 0, p.neck or 0, p.turn or 0, p.twist or 0, p.fall or 0, p.hop or 0 }
end
function Film.mix(a: Flat, b: Flat, u: number): Flat
	local out = {}
	for i = 1, 16 do
		out[i] = a[i] + (b[i] - a[i]) * u
	end
	return out
end
-- root: где середина тела. Без него тело стоит стопами в at.
function Film.put(d: Double.Double, f: Flat, at: CFrame?, root: CFrame?)
	d.soft = 1
	Double.act(d, at or CFrame.identity, { hip = { f[1], f[2] }, knee = { f[3], f[4] }, arm = { f[5], f[6] }, fold = 0.3, folds = { f[7], f[8] }, wide = { f[9], f[10] }, lean = f[11], neck = f[12], turn = f[13], twist = f[14], fall = f[15], hop = f[16] })
	if root then
		d.root.CFrame = root
	end
end

---------------------------------------------------------------------------
-- Друг
---------------------------------------------------------------------------
export type Film = { t: number, land: number, kick: number, down: number, over: number, home: CFrame, seat: Vector3, stride: number, spray: number, said: { [string]: boolean } }

function Film.new(s: Sim.State, party: any): Film
	local land = Guard.fly + Guard.pre
	local kick = land + RUN
	local down = kick + FLY
	-- Хранитель встаёт так, чтобы ногой достать до места пинка.
	local rig = Guard.rig :: Rig.Rig
	local crawls = not rig:has("LegR") and not rig:has("LegFR") -- кракен: щупальца длиннее его самого
	Guard.stand = HIT + Guard.reach() * (if rig.gait == "biped" then 1.25 elseif crawls then 2.6 else 0.95) - 4
	return { t = 0, land = land, kick = kick, down = down, over = down + 0.15, home = Path.frame(s.d, s.x, 0), seat = party.seat, stride = 0, spray = 0, said = {} }
end

local function wait(t: number): Flat
	local wave = 0.42 * sin(t * 13)
	return Film.flat({ hip = { 0.04, -0.04 }, knee = { 0.06, 0.06 }, arm = { 0.12, 2.75 }, folds = { 0.25, 0.3 + 0.25 * wave }, wide = { 0.14, 0.32 + wave }, lean = 0.02 + 0.02 * sin(t * 3), neck = 0.12, hop = 0.12 * math.abs(sin(t * 6.5)) })
end
local JOLT = Film.flat({ hip = { 0.75, 0.35 }, knee = { 1.2, 0.8 }, arm = { 1.5, 1.7 }, folds = { 0.35, 0.35 }, wide = { 1.25, 1.25 }, lean = -0.12, neck = 0.1, turn = 1.25, twist = 0.35 })

-- На земле: ждёт, подскакивает, перебирает ногами на месте.
local function ground(f: Film, t: number): (Flat, CFrame)
	local q = t - f.land
	local pose = wait(t)
	local z = PLACE.Z
	if q > 0 then
		local jolt = Film.mix(pose, JOLT, ease(q / 0.09))
		jolt[16] = 1.5 * sin(pi * clamp(q / 0.34, 0, 1))
		pose = jolt
	end
	local r = q - 0.32
	if r > 0 then
		-- Снег скользит: сначала едет назад, потом едва трогается.
		local k = ease(r / 0.14)
		local run = Film.flat(Double.run(f.stride))
		local back = ease((r - 0.18) / 0.12) * (1 - ease((r - 0.52) / 0.14)) -- оглядывается
		run[13], run[14] = 1.2 * back, run[14] + 0.3 * back
		run[5], run[6] = run[5] * 1.15, run[6] * 1.15
		run[15] = 0.34 - 0.2 * back
		run[16] *= 0.7
		pose = Film.mix(pose, run, k)
		z += 1.1 * sin(pi * clamp(r / 0.75, 0, 1)) - (PLACE.Z - HIT) * ease(r / 0.88)
	end
	return pose, f.home * CFrame.new(PLACE.X, 0, z)
end

local STRUCK = Film.flat({ hip = { -0.9, -0.55 }, knee = { 0.9, 1.3 }, arm = { -0.7, -0.5 }, folds = { 0.3, 0.3 }, wide = { 1.0, 1.1 }, lean = -0.55, neck = 0.7 })
local TURNS = 3 * pi + 0.3 -- полтора кувырка вперёд: конец пути вниз головой
-- В полёте.
local function air(f: Film, t: number, from: CFrame): (Flat, CFrame)
	local u = clamp((t - f.kick) / FLY, 0, 1)
	local w = t * 21
	local flail = Film.flat({ hip = { 0.5 + 0.8 * sin(w), 0.4 - 0.8 * sin(w) }, knee = { 0.8 + 0.5 * sin(w + 1), 0.8 - 0.5 * sin(w + 1) }, arm = { 1.7 + 0.9 * sin(w * 0.9), 1.7 - 0.9 * sin(w * 0.9) }, folds = { 0.35, 0.35 }, wide = { 0.95, 0.95 }, lean = 0.15 + 0.2 * sin(w * 0.6), neck = 0.25 })
	local pose = Film.mix(STRUCK, flail, ease((u - 0.1) / 0.18))
	local a, b = from.Position, f.home * V3(0, f.seat.Y + 3.6, f.seat.Z + 2.6)
	local at = a:Lerp(b, u) + V3(0, 4 * 13.5 * u * (1 - u), 0)
	local spin = TURNS * (1 - (1 - u) ^ 1.22)
	return pose, CFrame.new(at) * f.home.Rotation * A(0, 0.5 * sin(pi * u), 0.28 * sin(pi * u)) * A(-spin, 0, 0)
end

-- Где пассажир сидит: на задке, лицом назад.
function Film.back(seat: CFrame): CFrame
	return seat * CFrame.new(0, 3, 3) * A(0, pi, 0)
end
-- Воткнулся: q секунд после падения, sit: поза, в которую он сядет.
local function stuck(q: number, seat: CFrame, sit: Flat): (Flat, CFrame)
	local w, calm = q * 19, 1 - 0.5 * ease(q / 0.8)
	local flop = exp(-7 * q)
	local kicks = Film.flat({
		hip = { 0.15 + 0.85 * calm * sin(w) + 1.1 * flop, 0.15 - 0.85 * calm * sin(w) + 1.1 * flop }, knee = { 0.8 + 0.6 * sin(w + 0.9), 0.8 - 0.6 * sin(w + 0.9) },
		arm = { 2.0 + 0.4 * sin(w * 0.5), 2.0 - 0.4 * sin(w * 0.5) }, folds = { 0.9, 0.9 }, wide = { 0.95, 0.95 }, lean = 0.25 * flop + 0.08 * sin(w * 0.5), neck = -0.3,
	})
	local e = ease((q - 0.82) / (Film.SIT - 0.82))
	local settle = -0.75 * exp(-9 * q) * math.cos(17 * q) + 0.25 * exp(-9 * math.max(0, q - Film.SIT + 0.12)) * sin(14 * math.max(0, q - Film.SIT + 0.12))
	local at = seat * CFrame.new(0.9 * sin(pi * e), 3.6 - 0.6 * e - 1.0 * sin(pi * e) + settle, 2.6 + 0.4 * e)
	return Film.mix(kicks, sit, ease((q - 0.95) / (Film.SIT - 0.95))), at * A(0, pi, 0) * A(0, 0, pi * (1 - e) + 0.1 * sin(w * 0.5) * (1 - e) * calm) * A(-0.3 * (1 - e), 0, 0)
end

-- Ставит друга. sit: его поза в санях. Возвращает false, когда он уже сидит сам.
function Film.pal(f: Film, d: Double.Double, party: any, sit: Flat): boolean
	local t = f.t
	if t < f.kick then
		local pose, at = ground(f, t)
		Film.put(d, pose, at)
	elseif t < f.down then
		local pose, at = ground(f, f.kick)
		Film.put(d, pose, at)
		local now, root = air(f, t, d.root.CFrame)
		Film.put(d, now, nil, root)
	elseif t < f.down + Film.SIT then
		local pose, root = stuck(t - f.down, party:seatFrame(), sit)
		Film.put(d, pose, nil, root)
	else
		return false
	end
	return true
end

---------------------------------------------------------------------------
-- Хранитель
---------------------------------------------------------------------------
-- Пинок поверх его позы: замах, удар, нога провожает. Двуногий бьёт ногой, остальные лапой и мордой снизу вверх.
function Film.kick(f: Film, o: any, foot: { [string]: { number } })
	local q = f.t - f.kick
	local wind = ease((q + 0.62) / 0.36) * (1 - ease((q + 0.17) / 0.17))
	local hit = ease((q + 0.17) / 0.17) * (1 - ease((q - 0.2) / 0.55))
	local see = ease((q + 0.95) / 0.2) * (1 - ease((q - 0.9) / 0.4)) -- смотрит на добычу, потом вслед
	if see <= 0 then
		return
	end
	-- Рёв и вздыбленные руки гаснут: он нагнул голову к добыче, потом провожает её взглядом.
	for _, k in { "pitch", "neck", "head", "arms", "look", "lift" } do
		o[k] *= 1 - 0.85 * see
	end
	local after = ease((q - 0.05) / 0.3) * (1 - ease((q - 0.95) / 0.4))
	o.neck += -0.42 * see * (1 - after) + 0.12 * after
	o.head += -0.12 * see * (1 - after) + 0.1 * after
	o.jaw += (-0.12 - 0.5 * hit - o.jaw) * see
	o.ears -= 0.4 * see
	local rig = Guard.rig :: Rig.Rig
	local best = foot.LegR or foot.LegFR
	if rig.gait == "biped" and best then
		best[1] += 0.2 * wind + 0.62 * hit
		best[2] += 0.75 * wind - 1.15 * hit
		best[3] += -0.7 * wind + 0.75 * hit
		o.pitch += -0.16 * wind + 0.2 * hit
		o.arms += 0.25 * wind + 0.45 * hit
		o.roll += 0.07 * (wind + hit)
		o.chestY += 0.3 * wind - 0.35 * hit
		o.lift -= 0.03 * wind
	else
		if best then
			best[1] += 0.45 * wind + 0.5 * hit
			best[2] += 0.45 * wind - 0.95 * hit
			best[3] += -0.5 * wind + 0.6 * hit
		end
		local reach = if best then 1 else 2 -- ног нет: бьёт всем телом
		o.slide += (0.1 * wind - 0.16 * hit) * reach
		o.pitch += -0.13 * wind + 0.2 * hit
		o.lift -= 0.05 * wind
		o.neck += -0.12 * wind + 0.35 * hit
		o.head += -0.1 * wind + 0.45 * hit
		o.arms += -0.6 * wind + 0.9 * hit
	end
end

---------------------------------------------------------------------------
-- Камера
---------------------------------------------------------------------------
-- Один непрерывный пролёт: от саней к другу, вслед за ним по дуге и обратно к саням. Возвращает кадр и угол обзора.
function Film.view(f: Film): (CFrame, number)
	local land, kick, down = f.land, f.kick, f.down
	local eye = { { 0, -15, 6.6, -8 }, { land - 0.1, -12.6, 4.2, 1.5 }, { kick - 0.25, -14.6, 3.2, 7 }, { kick + 0.12, -15, 3.6, 6.4 }, { kick + 0.55, -14.4, 7.6, 0 }, { down + 0.1, -11.6, 7.4, -4.2 }, { down + 0.6, -10.6, 7.2, -4.8 } }
	local look = { { 0, -1, 5.5, 13 }, { land - 0.35, -1.4, 11, 24 }, { land + 0.25, -1.6, 8.4, 24 }, { kick - 0.1, -0.6, 7.6, 20.5 }, { kick + 0.2, -0.8, 11, 16.5 }, { kick + 0.5, -0.4, 13.5, 11.5 }, { down, 0, 6.4, 4 }, { down + 0.6, 0, 5.6, 3.5 } }
	local lens = { { 0, 60, 0, 0 }, { land, 72, 0, 0 }, { kick, 74, 0, 0 }, { kick + 0.5, 70, 0, 0 }, { down + 0.15, 58, 0, 0 } }
	local function on(keys: { { number } }): Vector3
		return f.home * V3(Move.at(keys, f.t, 2), Move.at(keys, f.t, 3), Move.at(keys, f.t, 4))
	end
	return CFrame.lookAt(on(eye), on(look)), Move.at(lens, f.t, 2)
end

---------------------------------------------------------------------------
-- Время
---------------------------------------------------------------------------
local function once(f: Film, name: string, at: number): boolean
	if f.said[name] or f.t < at then
		return false
	end
	f.said[name] = true
	return true
end
-- Возвращает, сколько прошло в сцене: на ударе она замирает.
function Film.step(f: Film, dt: number, party: any): number
	local was = f.t
	local raw = was + dt
	if was < f.kick and raw >= f.kick then
		raw = f.kick
	elseif was == f.kick and f.said.kick and not f.said.free then
		f.spray += dt
		if f.spray < STOP then
			raw = f.kick
		else
			f.said.free = true
		end
	end
	f.t = raw
	local q = raw - f.land - 0.32
	if q > 0 and raw < f.kick then
		f.stride += (raw - was) * (2.4 + 2.6 * ease(q / 0.3))
		f.spray += raw - was
		if f.spray > 0.11 then
			f.spray = 0
			local _, at = ground(f, raw)
			Man.chunks(at * V3(0, 0.3, 0.8), 3, 12, 0.6, at.Position.Y)
			Man.puff(at * V3(0, 0.4, 0.8), 0.7)
			Sound.play("step", 1.8, 0.35)
		end
	end
	if once(f, "land", f.land) then
		local at = f.home * PLACE
		Man.puff(at + V3(0, 0.5, 0), 1.2)
	end
	if once(f, "wind", f.kick - 0.5) then
		Sound.play("roar", 1.35, 0.5)
	end
	if once(f, "kick", f.kick) then
		f.spray = 0
		local at = f.home * V3(PLACE.X, 2.4, HIT + 1)
		Fx.burst(CFrame.new(at), 26, { color = Color3.new(1, 1, 1), size = 3.4, life = 0.6, speed = 44, smoke = true })
		Man.chunks(at, 10, 34, 1.1, f.home.Position.Y)
		Fx.shake(5)
		Sound.play("snow_kick", 0.75, 1.4)
		Sound.play("crash", 1.3, 0.6)
	end
	if once(f, "whoosh", f.kick + 0.16) then
		Sound.play("near", 0.8)
	end
	if once(f, "down", f.down) then
		local at = party:seatFrame() * V3(0, 1, 2.6)
		Man.puff(at, 1.9)
		Man.chunks(at, 9, 24, 1, f.home.Position.Y)
		Fx.shake(3)
		Sound.play("snow_hit", 0.7, 1.4)
		Sound.play("land", 0.8)
	end
	-- Звери прижались: сзади хранитель. Рвут с места вместе с санями.
	party.cower += ((if raw > f.land and raw < f.over then 0.35 else 0) - party.cower) * (1 - exp(-dt * 9))
	-- Сани проседают под ним и качаются.
	local down = raw - f.down
	if down >= 0 and down < 1.1 then
		party.pitch = 0.2 * exp(-5 * down) * sin(12 * down + 0.5) * (1 - ease((down - 0.8) / 0.3))
	elseif down >= 1.1 and not f.said.calm then
		f.said.calm = true
		party.pitch = 0
	end
	return raw - was
end

-- Куда смотрит каюр: на друга, на удар, потом на дорогу.
function Film.driver(f: Film): { [string]: number }
	local t = f.t
	if t < f.land then
		return { turn = 0.7 }
	elseif t < f.kick then
		return { turn = 1.25, lean = -0.05, arm = 1.3 }
	elseif t < f.down then
		return { turn = 1.1, neck = 0.45, lean = -0.12, arm = 1.7, splay = 0.2 }
	end
	return { lean = 0.55, turn = 0.4, arm = 1.4, neck = -0.2 }
end

return Film
