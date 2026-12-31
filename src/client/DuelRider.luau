--!strict
-- Каюр гонки вдвоём: дублёр игрока, который сидит в санях, оглядывается, пригибается на рывке и радуется на пьедестале.
-- Каждая черта позы идёт к своей цели пружиной, поэтому переходы без щелчков.
local Double = require(script.Parent.Double)

local Rider = {}
local KEYS = { "hip", "knee", "arm", "fold", "splay", "lean", "neck", "turn", "tip", "twist", "skew" }
export type Rider = { d: Double.Double, at: { [string]: number }, v: { [string]: number }, t: number, one: { side: number, w: number, arm: { number } }? } -- one: одна рука занята своим: 1 левая, 2 правая, насколько, сколько вперёд, вбок и в локте

-- Чем занят: числа позы. Сидя ноги вперёд, руки на поручне.
local SIT: { [string]: number } = { hip = 1.5, knee = 1.4, arm = 1.1, fold = 0.35, splay = 0.05, lean = 0.05, neck = 0, turn = 0, tip = 0, twist = 0, skew = 0 } -- skew: левая рука вперёд, правая назад
local STAND = { hip = 0, knee = 0, arm = 0.08, fold = 0.15, splay = 0.1, lean = 0, neck = 0, turn = 0, tip = 0, twist = 0, skew = 0 }

function Rider.new(who: Model?): Rider?
	local d = Double.cast(who)
	return if d then { d = d, at = table.clone(SIT), v = {}, t = math.random() * 9 } else nil
end
-- Готовый дублёр садится за руль.
function Rider.of(d: Double.Double): Rider
	return { d = d, at = table.clone(SIT), v = {}, t = math.random() * 9 }
end
function Rider.destroy(r: Rider)
	Double.destroy(r.d)
end

local function move(r: Rider, dt: number, base: { [string]: number }, want: { [string]: number }, stiff: number)
	r.t += dt
	local w = stiff
	for _, key in KEYS do
		local goal = want[key] or base[key]
		local v = r.v[key] or 0
		v += ((goal - r.at[key]) * w * w - v * w * 1.5) * math.min(dt, 1 / 30)
		r.v[key] = v
		r.at[key] += v * math.min(dt, 1 / 30)
	end
end
local function pose(r: Rider, wave: number, hop: number): Double.Pose
	local a, one = r.at, r.one
	local out: Double.Pose = { hip = { a.hip, a.hip }, knee = { a.knee, a.knee }, arm = { a.arm + wave + a.skew, a.arm - wave - a.skew }, fold = a.fold, splay = a.splay, lean = a.lean, neck = a.neck, turn = a.turn, tip = a.tip, twist = a.twist, hop = hop }
	if one and one.w > 0 then
		local i, w = one.side, one.w
		local wide, folds = { a.splay, a.splay }, { a.fold, a.fold }
		out.arm[i] += (one.arm[1] - out.arm[i]) * w
		wide[i] += (one.arm[2] - wide[i]) * w
		folds[i] += (one.arm[3] - folds[i]) * w
		out.wide, out.folds = wide, folds
	end
	return out
end

-- В санях. seat: место сиденья. want: что отличается от обычной посадки, wave: размах рук.
function Rider.sit(r: Rider, dt: number, seat: CFrame, want: { [string]: number }, wave: number?)
	move(r, dt, SIT, want, 11)
	local d = r.d
	Double.mode(d, "sit", dt)
	local p = pose(r, (wave or 0) * math.sin(r.t * 13), 0)
	local reach = if d.knees then (math.cos(p.hip[1]) + math.cos(p.hip[1] - p.knee[1])) / 2 else math.cos(p.hip[1])
	Double.act(d, seat * CFrame.new(0, 1.6 - d.stand + d.leg * (1 - reach), 0), p)
end

-- На ногах, at: земля под стопами. hop: на сколько оторвался.
function Rider.stand(r: Rider, dt: number, at: CFrame, want: { [string]: number }, wave: number?, hop: number?)
	move(r, dt, STAND, want, 12)
	Double.mode(r.d, "stand", dt)
	Double.act(r.d, at, pose(r, (wave or 0) * math.sin(r.t * 11), hop or 0))
end

Rider.SIT = SIT

return Rider
