--!strict
-- Крылья птиц под седлом: поза говорит, куда смотрит каждая кость крыла и куда от неё растут перья (в осях зверя, левое крыло), а повороты костей считаются здесь.
-- Крыло из трёх костей, поэтому вид крыла это шесть направлений: плечо и его перья, локоть и его перья, кисть и её перья.
local Kit = require(script.Parent.Kit)
local V3, A = Vector3.new, CFrame.Angles
local exp, sin, cos, clamp = math.exp, math.sin, math.cos, math.clamp

local Wings = {}
export type Wing = { Vector3 }

function Wings.mix(a: Wing, b: Wing, u: number): Wing
	local out = {}
	for i = 1, 6 do
		out[i] = a[i]:Lerp(b[i], u)
	end
	return out
end
local NAMES = {}
for _, letter in { "L", "R" } do
	NAMES[letter] = {}
	for i = 1, 6 do
		NAMES[letter][i] = `Wing{letter}{math.ceil(i / 2)}{if i % 2 == 1 then "lead" else "low"}`
	end
end
function Wings.put(o: Kit.Pose, side: number, w: Wing)
	for i, name in NAMES[if side < 0 then "L" else "R"] do
		o[name] = w[i]
	end
end
function Wings.both(o: Kit.Pose, w: Wing)
	Wings.put(o, -1, w)
	Wings.put(o, 1, w)
end
local function basis(lead: Vector3, low: Vector3): CFrame
	lead = lead.Unit
	local n = lead:Cross(low).Unit
	return CFrame.fromMatrix(Vector3.zero, lead, n:Cross(lead), n)
end

-- home: те же шесть направлений у модели в покое. lag: на сколько секунд опаздывает каждая кость, кончик позже плеча.
export type Plan = { back: { CFrame }, rest: Wing, lag: { number } }
function Wings.plan(home: Wing, rest: Wing, lag: { number }?): Plan
	local back = {}
	for i = 1, 3 do
		back[i] = basis(home[i * 2 - 1], home[i * 2]):Inverse()
	end
	return { back = back, rest = rest, lag = lag or { 0.012, 0.03, 0.055 } }
end
-- Крыло, опущенное ниже снега, ложится на него перьями, а не уходит вглубь. tall: высота сустава над снегом.
local function rest(b: any, bone: string, goal: CFrame, tall: number): CFrame
	local low = b.rig.ground and b.rig.ground.low[bone]
	if not low or tall > 9 * b.s then
		return goal
	end
	for _ = 1, 4 do
		local deep, arm = 0, Vector3.zero
		for _, q in low do
			local v = goal * (V3(q[1], q[2], q[3]) * b.s)
			if 0.12 - tall - v.Y > deep then
				deep, arm = 0.12 - tall - v.Y, v
			end
		end
		local flat = V3(arm.X, 0, arm.Z)
		if deep <= 0 or flat.Magnitude < 0.5 * b.s then
			break
		end
		goal = CFrame.fromAxisAngle(flat:Cross(Vector3.yAxis).Unit, math.min(0.5, deep / flat.Magnitude)) * goal
	end
	return goal
end
Wings.rest = rest
-- Зовётся из finish файла вида. wide: насколько сами крылья ещё повёрнуты вместе с грудью сверх pitch.
function Wings.solve(plan: Plan, o: any, b: any, dt: number)
	local chest = A((o.pitch or 0) - (o.arch or 0) / 2 + (o.chest or 0), 0, 0)
	b.wing = b.wing or {}
	for _, letter in { "L", "R" } do
		local w = b.wing[letter]
		if not w then
			w = {}
			b.wing[letter] = w
		end
		local at, tall = chest, 0
		for i, name in NAMES[letter] do
			local to = (o[name] or plan.rest[i]).Unit
			local now = if w[i] then w[i]:Lerp(to, 1 - exp(-dt / plan.lag[math.ceil(i / 2)])) else to
			w[i] = now
			if i % 2 == 0 then
				local k = i // 2
				local bone = `Wing{letter}{k}`
				local goal = basis(w[i - 1], now) * plan.back[k]
				if k == 1 then
					tall = Kit.bone(b, bone).Position.Y + (b.info.up or 0)
				end
				goal = rest(b, bone, goal, tall)
				local child = b.homes[`Wing{letter}{k + 1}`]
				if child then
					tall += (goal * (child - b.homes[bone])).Y
				end
				local r = at:Inverse() * goal
				at = goal
				local x, y, z = r:ToEulerAnglesXYZ()
				o[`Wing{letter}{k}`] = V3(x, if letter == "L" then y else -y, if letter == "L" then z else -z)
			end
		end
	end
end
-- Перо хвоста из двух костей: куда смотрит каждая в осях зверя. rise: вверх, out: наружу (радианы). one, two: направления у модели в покое, для левой стороны.
local function swing(back: CFrame, home: Vector3, to: Vector3): CFrame
	local goal = back:VectorToObjectSpace(to)
	local axis, c = home:Cross(goal), clamp(home:Dot(goal), -1, 1)
	return if axis.Magnitude < 1e-4 then CFrame.identity else CFrame.fromAxisAngle(axis.Unit, math.acos(c))
end
function Wings.way(rise: number, out: number): Vector3
	return V3(-sin(out) * cos(rise), sin(rise), cos(out) * cos(rise))
end
function Wings.feather(o: Kit.Pose, one: string, two: string, right: boolean, home: { Vector3 }, a: Vector3, b: Vector3)
	local at = A((o.pitch or 0) + (o.arch or 0) / 2, 0, 0)
	for i, name in { one, two } do
		local r = swing(at, home[i].Unit, (if i == 1 then a else b).Unit)
		at *= r
		local x, y, z = r:ToEulerAnglesXYZ()
		o[name] = V3(x, if right then -y else y, if right then -z else z)
	end
end
-- Взмах: 1 вверху, 0 ровно, -1 внизу.
function Wings.beat(up: Wing, flat: Wing, down: Wing, v: number): Wing
	return if v > 0 then Wings.mix(flat, up, v) else Wings.mix(flat, down, -v)
end
-- Разбег большой птицы: один взмах на круг, то есть на каждый второй толчок. 1 крыло вверху, -1 внизу; вниз 0,4 круга, вверх 0,6.
function Wings.stroke(p: number): number
	local q = p % 1
	return if q < 0.4 then cos(math.pi * q / 0.4) else -cos(math.pi * (q - 0.4) / 0.6)
end
-- Крыло в этом взмахе: плечо ведёт, локоть и кисть запаздывают (late, доли круга), вверх идёт сложенным (shut), вниз раскрытым (open). rest: как лежит на бегу.
function Wings.row(rest: Wing, up: Wing, flat: Wing, down: Wing, p: number, size: number, open: number, shut: number, late: { number }?): Wing
	local out = {}
	for i = 1, 6 do
		local q = (p - (late or { 0, 0.05, 0.1 })[math.ceil(i / 2)]) % 1
		local v = size * Wings.stroke(q)
		local fall = if q < 0.4 then math.sin(math.pi * q / 0.4) else -math.sin(math.pi * (q - 0.4) / 0.6)
		local u = shut + (open - shut) * (0.5 + 0.5 * fall)
		local to = if v > 0 then flat[i]:Lerp(up[i], v) else flat[i]:Lerp(down[i], -v)
		out[i] = rest[i]:Lerp(to, u)
	end
	return out
end
-- Высота тела на бегу с полётом: нога приняла, просела и вытолкнула, дальше обе в воздухе. Первая лапа касается на 0, вторая на 0,5; one и two: высота полёта после каждой.
function Wings.bound(p: number, duty: number, one: number, two: number): number
	local q = p % 1
	local high, before = one, two
	if q >= 0.5 then
		q, high, before = q - 0.5, two, one
	end
	local air = 0.5 - duty
	if q >= duty then
		local f = (q - duty) / air
		return 4 * high * f * (1 - f)
	end
	local u, k = q / duty, 4 * duty / air
	return k * (-before * (u * u * u - 2 * u * u + u) + high * (u * u * u - u * u))
end
-- Кость крыла в осях зверя. along: сколько studs от её начала к следующей.
function Wings.bone(b: any, side: number, i: number): CFrame
	return Kit.bone(b, `Wing{if side < 0 then "L" else "R"}{i}`)
end
return Wings
