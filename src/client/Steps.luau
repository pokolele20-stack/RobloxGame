--!strict
-- Дойти из точки в точку: стопы стоят на своих следах, тело идёт над ними. Нужно местам лагеря, где игрок подходит к вещи сам.
local Steps = {}
local V3, CF, A = Vector3.new, CFrame.new, CFrame.Angles
local clamp, sin, pi, max = math.clamp, math.sin, math.pi, math.max
local function ease(u: number): number
	u = clamp(u, 0, 1)
	return u * u * (3 - 2 * u)
end
local function yawOf(at: CFrame): number
	local _, yaw = at:ToEulerAnglesYXZ()
	return yaw
end
local function turn(a: number, b: number, w: number): number
	return a + ((b - a + pi) % (2 * pi) - pi) * w
end
export type Walk = { at: CFrame, lf: Vector3, rf: Vector3, lt: Vector3, rt: Vector3, q: number, n: number, sway: number, bob: number }
-- u: доля пути. k: мерка ног (Doll.k), stride: шаг в studs, lift: как высоко носит стопу, wide: стопа от середины, heel: на сколько поднята пятка. back: пятится, лицом не поворачивается. curve: доля пути по доле времени, если разгоняется. arc: на сколько путь выгнут посередине, чтобы обойти вещь.
function Steps.go(from: CFrame, to: CFrame, u: number, k: number, stride: number, lift: number, wide: number, heel: number, back: boolean?, curve: ((number) -> number)?, arc: Vector3?): Walk
	local a, b = from.Position, to.Position
	local way = (b - a) * V3(1, 0, 1)
	local long = way.Magnitude
	local y0, y1 = yawOf(from), yawOf(to)
	-- Дуга размечена по длине, а не по доле: иначе у концов шаги вышли бы в полтора раза длиннее, и нога не достаёт
	local real, marks = long, {}
	if arc then
		real = 0
		for i = 1, 16 do
			real += (way / 16 + arc * (sin(pi * i / 16) - sin(pi * (i - 1) / 16))).Magnitude
			marks[i] = real
		end
	end
	local function even(s: number): number
		local want, was = s * real, 0
		for i, m in marks do
			if want <= m then
				return (i - 1 + (want - was) / max(m - was, 1e-4)) / 16
			end
			was = m
		end
		return s
	end
	local n = clamp(math.round(real / stride), 1, if arc then 11 else 9) -- издалека шаг длиннее: ноги не успевают за слишком частыми
	local mid = if long > 2.2 and not back then yawOf(CFrame.lookAt(Vector3.zero, way)) else turn(y0, y1, 0.5)
	local slow = if arc then 1.9 else 1 -- по дуге разворачивается дольше: иначе стопа не поспевает за телом
	local first, last = math.min(0.45, 2 * slow / max(long, 0.1)), max(if arc then 0.5 else 0.6, 1 - 2.6 * slow / max(long, 0.1))
	local function on(s: number): CFrame -- точка пути, s 0…1
		s = even(s)
		local yaw = if back then turn(y0, y1, ease(s)) else turn(turn(y0, mid, ease(s / first)), y1, ease((s - last) / ((if arc then 0.88 else 1) - last)))
		local p = a:Lerp(b, if curve then curve(s) else s)
		return CF(if arc then p + arc * sin(pi * s) else p) * A(0, yaw, 0)
	end
	local q = clamp(u, 0, 1) * (n + 1)
	-- По дуге тело держится посередине между стопами: отставало на целый шаг, нога не доставала, и стопа вставала на носок, а потом шлёпалась
	local at = on(if arc then clamp((q - 0.5) / n, 0, 1) else clamp(q / (n + 1), 0, 1))
	local yaw = yawOf(at)
	local step = math.floor(math.min(q, n + 0.9999)) + 1
	local w = q - (step - 1)
	local feet: { any } = {}
	for i, x in { -1, 1 } do
		-- Нечётные шаги делает правая. Последний шаг приставной.
		local mine = (step % 2 == 1) == (i == 2)
		local done = if mine then step - 2 else step - 1
		local p0 = on(clamp(done / n, 0, 1)) * CF(wide * x, 0, 0)
		local up, print_, tip = 0, p0, 0
		if mine then
			local p1 = on(clamp(step / n, 0, 1)) * CF(wide * x, 0, 0)
			local late = if step == 1 then 0.1 else 0 -- с места стопа ещё прижата: первый шаг отрывается дольше
			local down = if arc then 0.86 else 1 -- шаги частые: стопа садится раньше, чем оторвётся другая
			local e = ease((w - 0.14 - late) / (0.72 * down - late)) -- сперва оторвать, потом нести, потом поставить
			print_ = p0:Lerp(p1, e)
			local air = math.min(w / down, 1)
			up = (1 - (2 * air - 1) ^ 4) * lift
			tip = 0.35 * sin(pi * air)
		end
		local l = at:PointToObjectSpace(print_.Position)
		local off = (yaw - yawOf(print_) + pi) % (2 * pi) - pi
		feet[i] = { V3(l.X * x, up, l.Z) / k, V3(clamp(off, -0.9, 0.9) * x, heel + tip, 0) }
	end
	return { at = at, lf = feet[1][1], rf = feet[2][1], lt = feet[1][2], rt = feet[2][2], q = q, n = n, sway = (if step % 2 == 1 then -1 else 1) * sin(pi * w), bob = sin(pi * w) }
end
return Steps
