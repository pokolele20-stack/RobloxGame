--!strict
-- Лента заезда: что нажато в каждом кадре. Клиент едет по собственной записи, сервер проигрывает её и получает тот же заезд.
-- Кадр занимает 4 байта: длительность (u16, доли TICK), руль (i8), метки (u8). В конце куска место саней у клиента, только для сверки.
local Sim = require(script.Parent.Sim)

local Tape = {}
local TICK = 1 / 524288 -- степень двойки: сумма длительностей считается без ошибки
local LONGEST = 52429 -- 0,1 с: кадр длиннее клиент сам режет
local JUMP, NITRO, REVIVE, GIFT, HELP, DUCK, OFF = 1, 2, 4, 8, 16, 64, 128 -- HELP занимает два бита: куда попал пассажир, от 1 до 3
local LEAP, QUIT = OFF, OFF + HELP -- с саней спрыгнул: друг на хранителя, каюр в сугроб
local SWAP = OFF + HELP * 2 -- смена мест: что именно, записано на месте руля
local WIDE = OFF + HELP * 3 -- остальные вести от друга: help записан на месте руля вместе с ним, help * 3 + руль + 1
local EVERY = 1 -- раз в сколько секунд кусок уходит на сервер
Tape.QUICK = 0.12 -- а когда по ленте едет пассажир
Tape.MOST = 512 -- кадров в куске: с запасом на 360 к/с

export type Reel = { b: buffer, n: number, part: number, age: number }

function Tape.new(): Reel
	return { b = buffer.create(Tape.MOST * 4), n = 0, part = 1, age = 0 }
end

-- Кадр из ленты: длительность и нажатия. Длительность nil: такого настоящая игра не пишет.
function Tape.read(b: buffer, i: number): (number?, Sim.Input)
	local long, marks = buffer.readu16(b, i * 4), buffer.readu8(b, i * 4 + 3)
	local who = bit32.band(marks, OFF + HELP * 3)
	local side = buffer.readi8(b, i * 4 + 2)
	local wide, swap = who == WIDE, who == SWAP
	local input: Sim.Input = {
		steer = if wide then side % 3 - 1 elseif swap then 0 else side / 127,
		jump = bit32.btest(marks, JUMP), nitro = bit32.btest(marks, NITRO),
		revive = bit32.btest(marks, REVIVE), gift = bit32.btest(marks, GIFT),
		duck = bit32.btest(marks, DUCK),
		help = if wide then side // 3 elseif who == LEAP then 4 elseif who > 0 and who < OFF then who // HELP else nil,
		quit = who == QUIT, swap = if swap then side else nil,
	}
	return if long < 1 or long > LONGEST or who > QUIT and not wide and not swap or wide and (side < 5 * 3 or side > 14 * 3 + 2) then nil else long * TICK, input
end

-- Записывает кадр и отдаёт его уже округлённым. real: сколько он длился по часам, dt: сколько прошло в игре.
function Tape.write(reel: Reel, real: number, dt: number, input: Sim.Input): (number, Sim.Input)
	local at = reel.n * 4
	buffer.writeu16(reel.b, at, math.clamp(math.round(dt / TICK), 1, LONGEST))
	local help = input.help or 0
	local wide = help > 4 and not input.quit and not input.swap
	buffer.writei8(reel.b, at + 2, input.swap or if wide then help * 3 + math.round(math.clamp(input.steer, -1, 1)) + 1 else math.round(math.clamp(input.steer, -1, 1) * 127))
	buffer.writeu8(reel.b, at + 3, (if input.jump then JUMP else 0) + (if input.nitro then NITRO else 0) + (if input.revive then REVIVE else 0) + (if input.gift then GIFT else 0) + (if input.swap then SWAP elseif input.quit then QUIT elseif wide then WIDE elseif help == 4 then LEAP else help * HELP) + (if input.duck then DUCK else 0))
	reel.n += 1
	reel.age += real
	local short, eaten = Tape.read(reel.b, reel.n - 1)
	return short :: number, eaten
end

function Tape.full(reel: Reel, quick: boolean?): boolean
	return reel.n == Tape.MOST or reel.n > 0 and reel.age >= (if quick then Tape.QUICK else EVERY)
end

-- Отдаёт записанное и начинает новый кусок: номер и сам кусок.
function Tape.cut(reel: Reel, s: Sim.State): (number, buffer)
	local size = reel.n * 4
	local out = buffer.create(size + 8)
	buffer.copy(out, 0, reel.b, 0, size)
	buffer.writef32(out, size, s.d)
	buffer.writef32(out, size + 4, s.x)
	reel.n, reel.age = 0, 0
	reel.part += 1
	return reel.part - 1, out
end

-- Один кадр заезда, общий для клиента и сервера. Шаг физики не длиннее 1/60 с и укладывается в кадр целиком:
-- на любой частоте экрана сани едут ровно. Возвращает число шагов.
function Tape.ride(s: Sim.State, dt: number, input: Sim.Input, react: ((Sim.State, { Sim.Event }) -> ())?): number
	local n = math.max(1, math.ceil(dt * 60 - 0.01))
	for _ = 1, n do
		local events = Sim.step(s, dt / n, input)
		input.steer, input.duck, input.jump, input.nitro, input.revive, input.gift, input.help, input.quit, input.swap = 0, false, false, false, false, false, nil, false, nil
		if react then
			react(s, events)
		end
	end
	return n
end

-- Первые count кадров куска.
function Tape.clip(b: buffer, count: number): buffer
	local out = buffer.create(count * 4 + 8)
	buffer.copy(out, 0, b, 0, count * 4)
	return out
end

-- Сколько кадров в куске и где в его конце были сани у клиента.
function Tape.frames(b: buffer): number
	return buffer.len(b) / 4 - 2
end
function Tape.place(b: buffer): (number, number)
	return buffer.readf32(b, buffer.len(b) - 8), buffer.readf32(b, buffer.len(b) - 4)
end

-- Проверка куска, пришедшего по сети.
function Tape.valid(b: any): boolean
	return type(b) == "buffer" and buffer.len(b) % 4 == 0 and buffer.len(b) >= 8 and buffer.len(b) <= Tape.MOST * 4 + 8
end

return Tape
