--!strict
-- Общее для всех появлений (src/client/acts): ход времени, цвета, повороты. Как ставить появление, написано в docs/hatch.md.
local V3, CF, sin, cos = Vector3.new, CFrame.new, math.sin, math.cos

local Kit = {}

export type Move = (t: number, dt: number) -> ...any
export type Act = { time: number, cam: { { any } }, far: number?, hero: number?, play: (e: any) -> Move }

function Kit.c(hex: string): Color3
	return Color3.fromHex(hex)
end
function Kit.ramp(t: number, a: number, b: number): number
	return math.clamp((t - a) / (b - a), 0, 1)
end
function Kit.soft(t: number, a: number, b: number): number
	local u = Kit.ramp(t, a, b)
	return u * u * (3 - 2 * u)
end
-- С перелётом: вырос чуть выше и вернулся.
function Kit.pop(t: number, a: number, b: number): number
	local u = Kit.ramp(t, a, b) - 1
	return if u <= -1 then 0 else 1 + 2.7 * u ^ 3 + 1.7 * u ^ 2
end
function Kit.arc(t: number, a: number, b: number): number
	local u = Kit.ramp(t, a, b)
	return 4 * u * (1 - u)
end
-- Поворот вокруг середины тела на высоте mid, а не вокруг ступней.
function Kit.about(at: Vector3, turn: CFrame, mid: number): CFrame
	return CF(at + V3(0, mid, 0)) * turn * CF(0, -mid, 0)
end
function Kit.polar(a: number, r: number, y: number?): Vector3
	return V3(sin(a) * r, y or 0, cos(a) * r)
end

return Kit
