--!strict
-- Игрок принимает яйцо у моржа-почтальона: подошёл, протянул руки, просел под тяжестью, попятился, устоял, подбросил его на руках. Считается от секунды дела.
-- Яйцо от передачи и до сумки стоит относительно его ног: PostMan.egg.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Rules = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Post"))
local Stance = require(script.Parent.Stance)
local Steps = require(script.Parent.Steps)

local Man = {}
local V3, CF, A = Vector3.new, CFrame.new, CFrame.Angles
local sin, clamp, max, pi = math.sin, math.clamp, math.max, math.pi
local of, ease = Stance.of, Stance.ease
local SPOT, WALK = Rules.SPOT, Rules.WALK
Man.SMALL = 0.8 -- во сколько раз яйцо мельче, чем было в ластах
Man.WIDE = 1.74 -- его радиус в руках, studs
Man.LET = 3.2 -- морж отпустил
Man.BAG, Man.OUT = 6.5, 7.05 -- яйцо пошло вверх, ушло в сумку
local HOLD = V3(0, 2.6, -2.3) -- где морж ставит его в руки
Man.HOLD = HOLD
-- Морж опускает яйцо на вытянутые руки, гость притягивает его к себе: иначе большое яйцо прошло бы ему сквозь лицо.
function Man.near(t: number): Vector3
	return HOLD - V3(0, 0, 0.95) * (1 - ease((t - 2.4) / (Man.LET - 2.4)))
end

local function hill(t: number, a: number, b: number, c: number, d: number): number
	return ease((t - a) / (b - a)) * (1 - ease((t - c) / (d - c)))
end
-- Шаг назад под тяжестью: сперва правая, потом левая, таз едет между ними.
local BACK, R0, R1, L0, L1 = 1.25, 3.46, 3.78, 3.9, 4.22
local function back(t: number): number
	return BACK * (0.62 * ease((t - R0) / 0.36) + 0.38 * ease((t - L0 + 0.08) / 0.42))
end
-- Насколько просел: рывок вниз, отскок, дрожь в коленях, потом привык.
local DROP = { { 3.18, 0 }, { 3.38, 1.08 }, { 3.58, 0.72 }, { 3.8, 0.92 }, { 4.15, 0.66 }, { 4.7, 0.5 }, { 5.5, 0.5 }, { 5.74, 0.82 }, { 5.92, 0.28 }, { 6.12, 0.66 }, { 6.36, 0.5 }, { 6.6, 0.72 }, { 6.95, 0.02 }, { 7.6, 0 } }

function Man.at(t: number): CFrame -- земля под телом после того, как дошёл
	return SPOT * CF(0, 0, back(t))
end
-- Середина широкого места яйца и во сколько раз оно мельче. Раньше LET его держит морж.
function Man.egg(at: CFrame, t: number, k: number): (CFrame, number)
	local down = (Stance.at(DROP, t) :: number) * k
	local near = ease((t - 3.3) / 0.5) -- прижал к себе
	local sway = 0.16 * sin((t - 3.3) * 5.2) * hill(t, 3.3, 3.6, 4.1, 4.8)
	local toss = 0.55 * hill(t, 5.78, 5.94, 5.98, 6.14)
	local up = ease((t - Man.BAG) / (Man.OUT - Man.BAG))
	local y = HOLD.Y - 0.72 * down + toss + 4.4 * up
	local tilt = 0.1 * hill(t, 3.25, 3.45, 3.7, 4.2)
	return at * CF(sway, y, HOLD.Z + 0.22 * near - 0.25 * up) * A(-tilt, pi + 5 * up * up, 0.5 * sway), 1 - 0.97 * ease((t - Man.BAG - 0.12) / (Man.OUT - Man.BAG - 0.12))
end

export type Out = { at: CFrame, s: Stance.Spec, o: any, name: string, soft: number? }
-- face: куда смотреть на моржа, egg: яйцо, пока его несёт морж.
function Man.take(start: CFrame, t: number, k: number, face: Vector3, egg: CFrame): Out
	if t < WALK then
		local far = ((SPOT.Position - start.Position) * V3(1, 0, 1)).Magnitude
		local w = Steps.go(start, SPOT, clamp((t - 0.04) / (WALK - 0.14), 0, 1), k, max(1.7, far / 7) * k, 0.62, 0.48 * k, 0.35)
		local s = of({ hip = V3(0.07 * w.sway, -0.16 + 0.12 * w.bob, 0), lean = V3(0.16, 0, 0.04 * w.sway), back = V3(0.08, 0.2 * w.sway, 0), lh = V3(0.42, -1.6, 0.8 * w.sway), rh = V3(0.42, -1.6, -0.8 * w.sway), lf = w.lf, rf = w.rf, lt = w.lt, rt = w.rt })
		return { at = w.at, s = s, o = { gaze = if t > 0.8 then face else nil }, name = "walk", soft = 0.15 }
	end
	local at = Man.at(t)
	local slid = back(t) -- стопы на земле стоят, тело едет: в осях тела они уходят вперёд
	local rz, lz = (BACK + 0.42) * ease((t - R0) / (R1 - R0)) - slid, (BACK - 0.22) * ease((t - L0) / (L1 - L0)) - slid
	local down = Stance.at(DROP, t) :: number
	local reach = hill(t, 1.55, 2.3, 3.1, 3.3)
	local load = ease((t - Man.LET) / 0.16) * (1 - ease((t - 6.55) / 0.3))
	local shake = load * (0.5 + 0.5 * hill(t, 3.3, 3.5, 4.3, 5)) * sin(t * 31) * 0.03 -- колени дрожат
	local free = ease((t - 6.55) / 0.4) * (1 - ease((t - 7.15) / 0.4)) -- отпустил вверх, руки за ним
	local wide = 0.5 + 0.34 * ease((t - R0) / 0.4) * (1 - ease((t - 7.05) / 0.4))
	local close = 1 - ease((t - 7.05) / 0.45)
	local s: any = of({
		hip = V3(0.1 * sin((t - 3.4) * 5.2) * hill(t, 3.4, 3.7, 4.1, 4.8), 0.06 * reach - down + shake, 0.26 * load),
		lean = V3(0.14 * reach + 0.2 * hill(t, 3.2, 3.36, 3.44, 3.75) - 0.2 * ease((t - 3.6) / 0.5) * load, 0, 0.05 * sin((t - 3.4) * 5.2) * hill(t, 3.4, 3.7, 4.1, 4.8)),
		back = V3(0.12 * reach + 0.06 * hill(t, 3.2, 3.38, 3.5, 3.9) - 0.12 * ease((t - 3.7) / 0.5) * load - 0.12 * free, 0, 0),
		look = V3(0, 0.15 * reach, 0),
		lf = V3(wide, 0.36 * sin(pi * clamp((t - L0) / (L1 - L0), 0, 1)), lz * close / k), rf = V3(wide, 0.36 * sin(pi * clamp((t - R0) / (R1 - R0), 0, 1)), rz * close / k),
		lt = V3(0.32 * (wide - 0.5) / 0.34, 0.12 * reach, 0), rt = V3(0.32 * (wide - 0.5) / 0.34, 0.12 * reach, 0),
		lh = V3(0.3, -1.95, 0):Lerp(V3(0.5, 0.1, -1.5), reach):Lerp(V3(0.75, 1.5, -0.7), free), rh = V3(0.3, -1.95, 0):Lerp(V3(0.5, 0.1, -1.5), reach):Lerp(V3(0.75, 1.5, -0.7), free),
	})
	local ball = if t < Man.LET then egg else Man.egg(at, t, k)
	local grip = ease((t - 2.45) / 0.45) * (1 - ease((t - 6.62) / 0.2))
	local o: any = { gaze = if t < 3 then ball.Position:Lerp(face, hill(t, 1.5, 1.6, 1.9, 2.3)) elseif t < 4.55 then ball.Position elseif t < 5.7 then face else ball.Position + V3(0, 1, 0) }
	if grip > 0 then
		local mid = ball.Position
		local low = 0.62 -- ладони под боками: снизу держат
		for side, x in { lh = -1, rh = 1 } :: { [string]: number } do
			local n = at:VectorToWorldSpace(V3(x * 0.86, -0.36, 0.42).Unit)
			o[side] = { at = mid + n * Man.WIDE - V3(0, low * 0.3, 0), n = n, w = grip }
		end
	end
	return { at = at, s = s, o = o, name = "take", soft = 0.2 }
end

return Man
