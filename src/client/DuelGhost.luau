--!strict
-- Соперник на моём экране: его настоящая лента, проигранная той же физикой с небольшой задержкой.
-- Куски приходят неровно, поэтому между «когда пришло» и «когда показано» лежит запас. Кончился запас: сани катятся вперёд сами и ждут,
-- пришло сразу много: догоняют чуть быстрее обычного. Рывков и прыжков через экран нет при любой сети.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shared = ReplicatedStorage:WaitForChild("Shared")
local Rules = require(Shared:WaitForChild("Duel"))
local Sim = require(Shared:WaitForChild("Sim"))
local Tape = require(Shared:WaitForChild("Tape"))

local Ghost = {}
Ghost.DELAY = 0.36 -- запас: кусок пишется 0,12 с, ещё столько же и немного сверху уходит на дорогу
Ghost.FORE = Ghost.DELAY * Rules.STATS.cruise * 1.15 -- столько в среднем, с небольшой серией, он за это время проезжает: на столько его дорожка сдвинута вперёд
local BLEND = 2.6 -- столько от старта он едет по общему для всех разгону: до первых препятствий руль на скорость не влияет

type Spot = { t: number, d: number, x: number, y: number, v: number, vx: number }
export type Ghost = {
	s: Sim.State, was: Spot, now: Spot, parts: { [number]: buffer }, part: number, frame: number, buf: number, play: number, delay: number, dry: number,
	d: number, v: number, x: number, y: number, vx: number, -- что рисовать, d в координатах его дорожки
	ended: boolean, free: { number },
}

local function spot(s: Sim.State, t: number): Spot
	return { t = t, d = s.d, x = s.x, y = s.y, v = s.v, vx = s.vx }
end

function Ghost.new(seed: number, world: number): Ghost
	local s = Rules.new(seed, world)
	local free, run = {}, Rules.new(seed, world)
	for i = 1, BLEND * 60 + 60 do
		Sim.step(run, 1 / 60, { steer = 0, jump = false, nitro = false } :: Sim.Input)
		free[i] = run.d
	end
	return { s = s, was = spot(s, 0), now = spot(s, 0), parts = {}, part = 1, frame = 0, buf = 0, play = 0, delay = Ghost.DELAY, dry = 0, d = -Ghost.FORE, v = 0, x = 0, y = 0, vx = 0, ended = false, free = free }
end

function Ghost.push(g: Ghost, part: number, b: buffer)
	if g.parts[part] or part < g.part or part > g.part + 100 then
		return -- повтор или номер, до которого ещё ехать и ехать: в запас не идёт
	end
	g.parts[part] = b
	for i = 0, Tape.frames(b) - 1 do
		g.buf += Tape.read(b, i) or 0
	end
end

-- На сколько метров я впереди: число на полосе. mine: где я сейчас, past: где был в ту же секунду, что и он на экране, his: где он нарисован.
-- Пока он рядом, верим глазам: полоса говорит ровно то, что видно. Дальше NEAR плавно переходит к честному сравнению по времени:
-- дорожка сдвинута на постоянный путь, а на рывке он за ту же задержку проезжает больше.
local NEAR = 60
function Ghost.lead(mine: number, past: number, his: number): number
	local seen, fair = mine - his - Ghost.FORE, past - his
	local k = math.clamp(math.abs(seen) / NEAR - 1, 0, 1)
	return seen + (fair - seen) * k * k * (3 - 2 * k)
end

-- Следующий кадр ленты или nil, если она ещё не пришла.
local function nextFrame(g: Ghost): (number?, Sim.Input?)
	local b = g.parts[g.part]
	while b and g.frame >= Tape.frames(b) do
		g.parts[g.part] = nil
		g.part, g.frame = g.part + 1, 0
		b = g.parts[g.part]
	end
	if not b then
		return nil, nil
	end
	g.frame += 1
	return Tape.read(b, g.frame - 1)
end

-- clock: сколько идёт гонка по общим часам.
function Ghost.step(g: Ghost, dt: number, clock: number, react: (Sim.State, { Sim.Event }) -> ())
	local s = g.s
	local want = clock - g.delay
	if want > g.buf + 1e-3 and not g.ended then
		g.delay += want - g.buf -- запаса не хватило: дальше держимся дальше
		want = g.buf
	elseif g.delay > Ghost.DELAY then
		g.delay -= dt * 0.06
	end
	local rate = math.clamp(1 + (want - g.play - dt) * 2.5, 0.4, 1.6)
	local before = g.play
	g.play = if want <= 0 then 0 else math.clamp(g.play + dt * rate, g.play, math.max(g.play, math.min(g.buf, want + 0.05)))
	g.dry = if g.play - before < dt * 0.3 and clock > g.delay then g.dry + dt else 0
	while g.now.t < g.play and not g.ended do
		local long, input = nextFrame(g)
		if not long or not input then
			break
		end
		g.was = g.now
		Tape.ride(s, long, input, react)
		g.now = spot(s, g.was.t + long)
		g.ended = s.caught or s.done
	end
	local a, b = g.was, g.now
	local f = if b.t > a.t then math.clamp((g.play - a.t) / (b.t - a.t), 0, 1) else 1
	g.x, g.y, g.vx = a.x + (b.x - a.x) * f, math.max(0, a.y + (b.y - a.y) * f), a.vx + (b.vx - a.vx) * f
	if g.ended then
		return -- дальше его ведёт сцена
	end
	local goal, speed = a.d + (b.d - a.d) * f, a.v + (b.v - a.v) * f
	if clock < BLEND then
		local k = math.max(0, clock) / BLEND
		k = k * k * (3 - 2 * k)
		local at = math.max(0, clock) * 60
		local i = math.floor(at)
		local lo, hi = g.free[i] or 0, g.free[i + 1] or 0
		goal, speed = (lo + (hi - lo) * (at - i) - Ghost.FORE) * (1 - k) + goal * k, (hi - lo) * 60 * (1 - k) + speed * k
	end
	-- Едет со скоростью ленты и плавно сходится с ней. Без ленты катится дальше и постепенно встаёт.
	local gain = if g.dry > 0.05 then 1.4 else 6
	local roll = speed * math.exp(-g.dry * 0.9)
	local fast = roll + (goal - g.d - roll * dt) * gain -- сходится к месту, где он будет в конце этого шага
	local grip = 900 * dt
	g.v = math.max(0, g.v + math.clamp(fast - g.v, -grip, grip))
	g.d += g.v * dt
end

return Ghost
