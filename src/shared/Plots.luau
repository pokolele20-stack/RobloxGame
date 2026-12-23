--!strict
-- Где стоят площадки игроков и их беговые дорожки. Клиент по этим числам рисует, сервер проверяет, кто тренируется.
-- Внутри площадки -Z смотрит на дорогу, настил занимает x -35..35, z -32..40.
local Plots = {}
Plots.MILL = 0.8 -- размер дорожки игрока относительно модели
Plots.BELT = 2.2 * Plots.MILL -- высота полотна

-- -1 слева от дороги, 1 справа.
function Plots.side(plot: number): number
	return if plot % 2 == 1 then -1 else 1
end

-- Два ряда по четыре площадки вдоль дороги.
function Plots.frame(plot: number): CFrame
	local side = Plots.side(plot)
	return CFrame.new(side * 66, 0, 130 - math.floor((plot - 1) / 2) * 76) * CFrame.Angles(0, side * math.pi / 2, 0)
end

-- Дорожка игрока у дороги: бежит он к старту трассы.
function Plots.mill(plot: number): CFrame
	return CFrame.new((Plots.frame(plot) * CFrame.new(-Plots.side(plot) * 20, 0.8, -21)).Position)
end

function Plots.onMill(plot: number, at: Vector3): boolean
	local p = Plots.mill(plot):PointToObjectSpace(at)
	return math.abs(p.X) < 5 and math.abs(p.Z) < 8.5 and p.Y > 0 and p.Y < 14
end

return Plots
