--!strict
-- Общее для всех появлений (src/client/acts): ход времени, цвета, повороты. Как ставить появление, написано в docs/hatch.md.
local V3, CF, sin, cos = Vector3.new, CFrame.new, math.sin, math.cos

local Kit = {}

export type Move = (t: number, dt: number) -> ...any
-- Новый вид: shots (камера ключами, HatchCam) и hero таблицей; bowl: нижняя скорлупа остаётся чашей. Старый: cam числами и hero числом.
export type Act = { time: number, cam: { { any } }?, shots: { { [string]: any } }?, far: number?, hero: any, bowl: boolean?, play: (e: any) -> Move }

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
-- Холм: ноль до a, единица от b до d, ноль после f.
function Kit.hump(t: number, a: number, b: number, d: number, f: number): number
	return Kit.soft(t, a, b) * (1 - Kit.soft(t, d, f))
end
-- Молнии заранее: по одной на каждое место. Возвращает удар(номер, секунда).
function Kit.bolts(e: any, spots: { Vector3 }, high: number, color: Color3): (number, number) -> ()
	local all = {}
	for i, foot in spots do
		local parts, p, wide = {}, foot, high * 0.008
		for k = 1, 11 do
			local q = foot + V3((if (k + i) % 2 == 0 then 1 else -1) * high * (0.008 + 0.05 * math.random()), high * k / 11, (math.random() - 0.5) * high * 0.05)
			local mid = CFrame.lookAt((p + q) / 2, q)
			table.insert(parts, { e:box(V3(wide, wide, (q - p).Magnitude + wide), CF(0, -500, 0), color:Lerp(Color3.new(1, 1, 1), 0.75), true), mid })
			if k == 4 or k == 7 then
				local side = p + V3((if k == 4 then 1 else -1) * high * (0.07 + 0.05 * math.random()), -high * 0.09, 0)
				table.insert(parts, { e:box(V3(wide * 0.5, wide * 0.5, (side - p).Magnitude), CF(0, -500, 0), color, true), CFrame.lookAt((p + side) / 2, side) })
			end
			p = q
			wide *= 1.05
		end
		all[i] = parts
	end
	return function(i: number, at: number)
		local on = false
		e:live(function(t: number)
			local u = t - at
			local show = u >= 0 and u < 0.26 and not (u > 0.07 and u < 0.11) -- мигнула дважды, как настоящая
			if show ~= on then
				on = show
				for _, one in all[i] do
					e:put(one[1], if show then one[2] else CF(0, -500, 0))
				end
			end
		end)
	end
end
function Kit.polar(a: number, r: number, y: number?): Vector3
	return V3(sin(a) * r, y or 0, cos(a) * r)
end

return Kit
