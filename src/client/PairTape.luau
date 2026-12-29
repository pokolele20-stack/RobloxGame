--!strict
-- Заезд каюра на экране пассажира: его лента, проигранная той же физикой чуть позже. Куски приходят неровно, поэтому между «пришло» и «показано» лежит запас.
-- Кадры ленты и кадры экрана не совпадают: физика стоит на последнем сыгранном кадре, а рисуются сани там, где они между кадрами. Так сани не дрожат.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shared = ReplicatedStorage:WaitForChild("Shared")
local Sim = require(Shared:WaitForChild("Sim"))
local Tape = require(Shared:WaitForChild("Tape"))

local PT = {}
PT.DELAY = 0.3 -- запас: кусок пишется 0,12 с, остальное дорога и её неровность

export type Reel = { parts: { [number]: buffer }, part: number, frame: number, buf: number, play: number, at: number, since: number, lag: number, real: { d: number, x: number, y: number }?, spare: number, ended: boolean } -- spare: остаток кадра, на котором перешли поводья

function PT.new(): Reel
	return { parts = {}, part = 1, frame = 0, buf = 0, play = 0, at = 0, since = 0, lag = 0, real = nil, spare = 0, ended = false }
end

function PT.push(r: Reel, part: number, b: buffer)
	if r.parts[part] or part < r.part or part > r.part + 250 then
		return
	end
	r.parts[part], r.since = b, 0
	-- Запас считается только по кускам, перед которыми нет дыры.
	local sum, i, from = r.at, r.part, r.frame
	while r.parts[i] do
		for k = from, Tape.frames(r.parts[i]) - 1 do
			sum += Tape.read(r.parts[i], k) or 0
		end
		i, from = i + 1, 0
	end
	r.buf = sum
end

-- Сколько секунд ленты ещё не показано.
function PT.left(r: Reel): number
	return r.buf - r.play
end

local function peek(r: Reel): (number?, Sim.Input?)
	local b = r.parts[r.part]
	while b and r.frame >= Tape.frames(b) do
		r.parts[r.part] = nil
		r.part, r.frame = r.part + 1, 0
		b = r.parts[r.part]
	end
	if not b then
		return nil, nil
	end
	return Tape.read(b, r.frame)
end

-- С какого куска продолжать ленту, когда всё пришедшее сыграно.
function PT.part(r: Reel): number
	peek(r)
	return r.part
end
-- Куски от part и дальше уже не в счёт: ленту с этого места пишет другой.
function PT.drop(r: Reel, part: number)
	for k in r.parts do
		if k >= part then
			r.parts[k] = nil
		end
	end
end
-- Смена мест. В полёте с горки никто не рулит, поэтому каюр на обрыве пишет в ленту весь полёт сразу, до касания земли: оба экрана показывают его как угодно медленно,
-- а друг, который дальше рулит, получил все кадры заранее. Возвращает номер куска и сам кусок.
function PT.flight(tape: Tape.Reel, s: Sim.State): (number, buffer)
	local far = Sim.copy(s)
	while far.swap and tape.n < Tape.MOST do
		local dt, input = Tape.write(tape, 0, 1 / 60, { steer = 0, jump = false, nitro = false })
		Tape.ride(far, dt, input)
	end
	return Tape.cut(tape, far)
end

-- Как быстро идёт сцена полёта на экране (SwapAct: от края до земли 1.3 секунды): tau доля полёта. Замедление плавно входит сразу за краем и отпускает у земли.
-- У прежнего каюра сильнее, иначе к земле ещё не пришли бы кадры нового. От хода саней не зависит.
function PT.pace(tau: number, old: boolean): number
	if tau <= 0 then
		return 0.75
	elseif tau >= 1 then
		return 0.85
	end
	local u, v = math.clamp(tau / 0.2, 0, 1), math.clamp((tau - 0.7) / 0.26, 0, 1)
	return (0.75 + 0.1 * tau) / (1 + (if old then 1.487 else 0.816) * u * u * (3 - 2 * u) * (1 - v * v * (3 - 2 * v)))
end
-- Во сколько раз замедлить показ ленты. long: длина полёта, v: ход саней, left: сколько кадров осталось. У прежнего каюра без них касание тянется.
function PT.tempo(tau: number, old: boolean, left: number, long: number, v: number): number
	return PT.pace(tau, old) * long / 1.3 / math.max(v, 20) * (if old then math.clamp(left / 0.3, 0.25, 1) else 1)
end

-- Сани стоят на последнем сыгранном кадре: с него ленту продолжает писать этот игрок.
function PT.rest(r: Reel, s: Sim.State)
	local real = r.real
	if real then
		s.d, s.x, s.y = real.d, real.x, real.y
		r.real = nil
	end
end

-- Сани встают на своё место между кадрами. Физика продолжит с настоящего.
local function draw(r: Reel, s: Sim.State)
	local over = r.play - r.at
	r.real = { d = s.d, x = s.x, y = s.y }
	if s.caught or s.done or s.quit or over <= 0 then
		return
	end
	s.d += s.v * over
	s.x += s.vx * over
	s.y = if s.air then math.max(0, s.y + s.vy * over) else s.y
end

-- dt: сколько прошло в игре, с замедлениями сцен: их экран пассажира ставит сам, там же, где и каюр. exact: ход ленты ведёт сцена, запас не выравнивать.
-- Руль перешёл к другому: на этом кадре показ останавливается, дальше решает RunView.
function PT.step(r: Reel, s: Sim.State, dt: number, react: (Sim.State, { Sim.Event }) -> (), exact: boolean?)
	PT.rest(r, s)
	local hands = s.hands
	-- Запас сглажен: куски приходят порциями, и ход саней не должен дышать вместе с ними. Мало: чуть медленнее, много: чуть быстрее.
	-- Давно ничего не пришло: каюр пойман или у ворот, остаток доигрывается обычным ходом.
	r.since += dt
	local left = r.buf - r.play
	r.lag += (left - r.lag) * (1 - math.exp(-dt * 1.6))
	local rate = 1 + math.clamp((r.lag - PT.DELAY) * 0.9, -0.25, 0.6)
	if r.since < 0.28 then
		rate *= math.min(1, left / 0.1) -- вот-вот кончится: сани плавно тормозят, а не встают столбом
	end
	if s.swap then
		rate = math.min(rate, 1) -- полёт пришёл целиком, это не запас: на гребне сани не должны из-за него разогнаться
	end
	local want = r.play + dt * (if exact then 1 else rate)
	r.play = math.min(r.buf, want)
	while not (s.done or s.quit or r.ended) do
		local long, input = peek(r)
		if not long or not input or r.at + long > r.play + 1e-6 then
			break
		elseif s.caught and not input.revive then
			r.frame += 1 -- лишний кадр после поимки ничего не меняет
			r.at += long
			continue
		end
		r.frame += 1
		r.at += long
		Tape.ride(s, long, input, react)
		if s.caught then
			r.play = math.max(r.play, r.at)
			break
		elseif s.hands ~= hands then
			r.spare = math.max(0, want - r.at) -- не пропадает: его доедет тот, кто взял поводья
			break
		end
	end
	draw(r, s)
end

return PT
