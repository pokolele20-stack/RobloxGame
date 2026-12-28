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

-- Плоскость снега: x, z и поворот в градусах. balloon: середина корзины, ткань лежит за ней на скате.
Bluff.AT = {
	balloon = { 22, 12, 0 }, stove = { 0, 19, 0 }, wheel = { -21.5, 6, 0 }, home = { -28, 28, 14 }, kettle = { -9.5, -10.5, -90 }, scope = { -33, -12, 8 }, horn = { -15.5, 27, 160 }, stand = { 31, -10, 0 },
	yard = { 0, 0, 0 }, -- сюда падает мешок, когда на новую ступень ящиков не хватило: прежняя постройка стоит
} :: { [string]: { number } }
Bluff.SIZE = { stove_3 = 0.75, home_2 = 0.8, kettle_2 = 0.75 } :: { [string]: number } -- размер против вылепленного
-- На каком расстоянии от середины постройки работает её кнопка и где у неё встают (в осях постройки).
Bluff.REACH = { balloon = 26, wheel = 21, kettle = 11, scope = 12, horn = 10, home = 15 } :: { [string]: number }
Bluff.STAND = { balloon = V3(-8.5, 0, -12.5), kettle = V3(0, 0, -4.6), scope = V3(0, 0, -5), horn = V3(0, 0, -4), home = V3(0, 0, -8) } :: { [string]: Vector3 }
Bluff.CURIO = { 9.5, -12.9, 1.9 } -- находки в ряд по кромке: первая, z и шаг

function Bluff.frame(plot: number): CFrame
	return Plots.frame(plot) * CF(0, Bluff.HIGH, Bluff.Z)
end
function Bluff.at(plot: number, id: string): CFrame
	local p, m = Bluff.AT[id], -Plots.side(plot)
	return Bluff.frame(plot) * CF(p[1] * m, 0.12, p[2]) * A(0, math.rad(p[3]) * m, 0)
end
function Bluff.spot(plot: number, id: string): Vector3 -- где встаёт игрок
	local s = Bluff.STAND[id]
	return Bluff.at(plot, id) * V3(s.X * -Plots.side(plot), s.Y, s.Z)
end

-- Карусель: место i на ступени stage, пока она не повернулась. ORDER: первые двое садятся друг против друга.
local ORDER = { { 0, 1 }, { 0, 2, 1, 3 }, { 0, 3, 1, 4, 2, 5 } }
local WAY = { -1, -1, 1 } -- санки первых ступеней смотрят по часовой, резные звери против
local RING, TOP = { 8.1, 7.7, 8.9 }, { 2.45, 2.55, 7.0 } -- середина места и верх сиденья
Bluff.RIM = { 11.6, 11.6, 14.6 } -- где встают перед прыжком в седло
function Bluff.seat(stage: number, i: number): CFrame
	local k = ORDER[stage][i]
	local a = 2 * math.pi * k / Trek.SEATS[stage] + (if stage == 1 then math.pi else if stage == 2 then math.pi / 4 else math.pi / 6)
	local at = V3(-RING[stage] * math.cos(a), TOP[stage] + (if stage == 3 then 0.9 * (k % 2) else 0), RING[stage] * math.sin(a))
	local way = V3(math.sin(a), 0, math.cos(a)) * WAY[stage]
	return CFrame.lookAt(at, at + way) * CF(0, 0, if stage == 3 then 1.05 else 0) -- верхом сидят позади шеста
end
-- Насколько подскочил резной зверь на этом повороте. k: номер детали с нуля.
function Bluff.bob(k: number, turn: number): number
	return 0.5 * math.sin(3 * turn + k * 2.1)
end
-- Поворот самой постройки и место, повёрнутое вместе с ней.
function Bluff.yaw(stage: number, turn: number): number
	return WAY[stage] * turn
end
function Bluff.ride(stage: number, i: number, turn: number): CFrame
	return A(0, WAY[stage] * turn, 0) * CF(0, if stage == 3 then Bluff.bob(ORDER[3][i], turn) else 0, 0) * Bluff.seat(stage, i)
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
Bluff.SEND, Bluff.HOME = 8.4, 6.9 -- сколько хозяин смотрит, как шар улетает и как садится

return Bluff
