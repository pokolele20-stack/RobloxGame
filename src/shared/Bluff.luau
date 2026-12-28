--!strict
-- Уступ за настилом участка: где стоят постройки, где у них встают игроки, как крутится карусель. Клиент по этим числам рисует, сервер проверяет.
-- Оси уступа: ноль на снегу наверху, -Z к дороге, стоят постройки зеркально по сторонам дороги, как и двор.
local Plots = require(script.Parent.Plots)
local Trek = require(script.Parent.Trek)
local Bluff = {}
local V3, CF, A = Vector3.new, CFrame.new, CFrame.Angles
Bluff.HIGH = 9
Bluff.Z = 158 -- середина уступа от середины участка
Bluff.WIDE, Bluff.EDGE, Bluff.BACK, Bluff.FOOT = 72, -15, 30, 45 -- кромка, конец ровного места, подножие ската к горам
Bluff.STAIRS = { low = -21.5, high = -8.4, wide = 14 }

-- Плоскость снега: x, z и поворот в градусах. stand стоит во дворе.
Bluff.AT = {
	stove = { 21, 6, 0 }, wheel = { -22.5, 9, 0 }, trail = { 9.5, 19, 180 }, home = { 2.5, 28, 14 }, kettle = { -2.6, 4.5, 0 }, scope = { -33, -10, 8 }, horn = { 14, 27, 160 }, stand = { 18.5, -130, 0 },
} :: { [string]: { number } }
-- На каком расстоянии от середины постройки работает её кнопка и где у неё встают (в осях постройки).
Bluff.REACH = { wheel = 21, kettle = 11, scope = 12, horn = 10, trail = 13, home = 15 } :: { [string]: number }
Bluff.STAND = { kettle = V3(0, 0, -5.4), scope = V3(0, 0, -5), horn = V3(0, 0, -4), trail = V3(0, 0, -5), home = V3(0, 0, -8) } :: { [string]: Vector3 }

function Bluff.frame(plot: number): CFrame
	return Plots.frame(plot) * CF(0, Bluff.HIGH, Bluff.Z)
end
function Bluff.at(plot: number, id: string): CFrame
	local p, m = Bluff.AT[id], -Plots.side(plot)
	return Bluff.frame(plot) * CF(p[1] * m, if id == "stand" then 0.45 - Bluff.HIGH else 0.12, p[2]) * A(0, math.rad(p[3]) * m, 0)
end

-- Карусель: место i на ступени stage, пока она не повернулась. Нечётные и чётные идут через одно, чтобы двое сели друг против друга.
local ORDER = { { 1, 2 }, { 1, 3, 2, 4 }, { 1, 4, 2, 5, 3, 6 } }
function Bluff.seat(stage: number, i: number): CFrame
	local n = Trek.SEATS[stage]
	local k = ORDER[stage][i] - 1
	local a = 2 * math.pi * k / n + (if stage == 1 then math.pi / 2 elseif stage == 2 then math.pi / 4 else math.pi / 6)
	local r, y = if stage == 1 then 8.1 elseif stage == 2 then 8.4 else 8.9, if stage == 1 then 1.9 elseif stage == 2 then 2.4 else 6.2 + 0.9 * (k % 2)
	return A(0, a, 0) * CF(0, y, -r) * A(0, -math.pi / 2, 0) -- лицом по ходу
end
-- Ход карусели строкой у хозяина: с какой секунды, какой был угол, с какой скорости и на какую переходит.
export type Spin = { at: number, turn: number, from: number, to: number }
Bluff.SPEED, Bluff.EASE = 0.95, 3
function Bluff.turn(s: Spin, now: number): (number, number) -- угол и скорость
	local t = math.max(0, now - s.at)
	local u = math.min(t / Bluff.EASE, 1)
	local gone = s.from * t + (s.to - s.from) * (Bluff.EASE * (u ^ 3 - u ^ 4 / 2) + math.max(0, t - Bluff.EASE))
	return (s.turn + gone) % (2 * math.pi), s.from + (s.to - s.from) * u * u * (3 - 2 * u)
end
function Bluff.writeSpin(s: Spin): string
	return string.format("%.3f:%.4f:%.3f:%.3f", s.at, s.turn, s.from, s.to)
end
function Bluff.readSpin(text: string?): Spin
	local a, b, c, d = string.match(text or "", "^([%d%.]+):([%d%.]+):([%d%.]+):([%d%.]+)$")
	return { at = tonumber(a) or 0, turn = tonumber(b) or 0, from = tonumber(c) or 0, to = tonumber(d) or 0 }
end
-- Число места в одной строке занятия: участок и место.
function Bluff.pack(plot: number, seat: number): number
	return (plot - 1) * 6 + seat
end
function Bluff.unpack(a: number): (number, number)
	return (a - 1) // 6 + 1, (a - 1) % 6 + 1
end
Bluff.WALK, Bluff.HOP = 5, 0.55 -- шаг к месту, прыжок в седло
Bluff.EAT, Bluff.BLOW, Bluff.ATE = 3.2, 3.4, 600 -- съел миску, протрубил, сколько держится суп

return Bluff
