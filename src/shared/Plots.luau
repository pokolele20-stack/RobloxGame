--!strict
-- Где стоят участки игроков: гнёзда у дороги, за ними двор, за двором настил с одной общей дорожкой. Сбоку от двора прямой проход от дороги к настилу.
-- Клиент по этим числам рисует, сервер ставит игрока.
-- Внутри участка -Z смотрит на дорогу, ширина 74, бордюр дороги в z -41. Проход всегда со стороны площади.
local Plots = {}
local CF = CFrame.new
Plots.WIDE = 74 -- шаг участков вдоль дороги
Plots.AISLE = 31.5 -- середина прохода, ширина 11
Plots.FRONT, Plots.BACK, Plots.END = -33, 100, 135 -- начало двора, начало настила и его дальний край
Plots.LONG = Plots.BACK - Plots.FRONT -- глубина двора, она же Yard.TO

-- -1 слева от дороги, 1 справа.
function Plots.side(plot: number): number
	return if plot % 2 == 1 then -1 else 1
end

-- Два ряда по четыре участка вдоль дороги. Правый ряд сдвинут к площади: за ним пещера.
function Plots.frame(plot: number): CFrame
	local side = Plots.side(plot)
	return CF(side * 66, 0, (if side < 0 then 133 else 140.5) - math.floor((plot - 1) / 2) * Plots.WIDE) * CFrame.Angles(0, side * math.pi / 2, 0)
end

-- Двор: середина его края у дороги, 63 на 133 (Shared/Yard).
function Plots.yard(plot: number): CFrame
	return Plots.frame(plot) * CF(Plots.side(plot) * 5.5, 0, Plots.FRONT)
end

-- Середина настила, 72 на 35.
function Plots.deck(plot: number): CFrame
	return Plots.frame(plot) * CF(0, 0, (Plots.BACK + Plots.END) / 2)
end

-- Гнёзда в ряд у самой дороги, первое рядом с проходом: новичок появляется в шаге от него.
function Plots.nest(plot: number, i: number): CFrame
	return Plots.frame(plot) * CF(-Plots.side(plot) * (32.5 - i * 10.5), 0.8, -37)
end

-- На дороге перед проходом, лицом к своему участку.
function Plots.spawn(plot: number): CFrame
	return Plots.frame(plot) * CF(-Plots.side(plot) * Plots.AISLE, 4, -48) * CFrame.Angles(0, math.pi, 0)
end

return Plots
