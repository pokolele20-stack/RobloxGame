--!strict
-- Как люди в санях отвечают на дорогу: каюр валится в поворот, друга за его спиной кидает наружу, а от двух рывков подряд он вылетает за борт и висит на одной руке.
local Double = require(script.Parent.Double)
local DuelRider = require(script.Parent.DuelRider)
local Film = require(script.Parent.PairFilm)
local Move = require(script.Parent.SnowMove)
local Path = require(script.Parent.Path)
local Man = require(script.Parent.SnowMan)
local Fx = require(script.Parent.Fx)
local Skid = require(script.Parent.Skid)
local Sound = require(script.Parent.Sound)
local Env = require(script.Parent.Env)
local AskEgg = require(script.Parent.AskEgg)

local Sway = {}
local V3, A = Vector3.new, CFrame.Angles
local sin, cos, exp, pi, clamp, abs = math.sin, math.cos, math.exp, math.pi, math.clamp, math.abs

local function ease(u: number): number
	u = clamp(u, 0, 1)
	return u * u * (3 - 2 * u)
end

---------------------------------------------------------------------------
-- Качка
---------------------------------------------------------------------------
-- a: крен тела, плюс влево по ходу саней. Рывок саней вбок толкает маятник, дальше он качается сам.
export type Body = { a: number, v: number, was: number, late: Skid.Chase } -- late: боковая сила крутого поворота, как её чувствует тело, на 0,13 с позже саней
function Sway.body(): Body
	return { a = 0, v = 0, was = 0, late = { x = 0, v = 0 } }
end
-- push: насколько тело отстаёт от саней, минус значит само валится в поворот. rate и calm: частота и затухание.
-- hold: куда тело тянет всё время, пока сани идут крутой поворот.
function Sway.step(b: Body, dt: number, vx: number, push: number, rate: number, calm: number, hold: number?): number
	local to = hold or 0
	b.v += clamp(vx - b.was, -90, 90) * push
	b.was = vx
	local n = math.max(1, math.ceil(dt * 120))
	local h = dt / n
	for _ = 1, n do
		b.v += (-rate * rate * (b.a - to) - 2 * calm * rate * b.v) * h
		b.a += b.v * h
	end
	return b.a
end

---------------------------------------------------------------------------
-- Каюр
---------------------------------------------------------------------------
-- pose: готовая поза из сцены. hug: 0..1 пойманы. cheer: радуется. calm: сани докатываются. back: насколько он тянет руку назад к другу, side: с какой стороны тот висит. peek: насколько оглянулся, не отпуская вожжей.
export type Mood = { pose: { [string]: number }?, hug: number, cheer: boolean?, calm: boolean?, back: number?, side: number?, at: CFrame?, peek: number?, low: boolean? } -- low: над санями пролетает великан

-- Насколько седока оторвало от сиденья на обрыве, а после удара вдавило. u: фаза полёта (Hills.tau).
function Sway.float(u: number?): number
	if not u or u <= 0 then
		return 0
	elseif u < 1 then
		return 1.9 * sin(pi * clamp(u, 0, 1) ^ 0.8)
	end
	return -0.55 * sin(pi * clamp((u - 1) / 0.8, 0, 1))
end
type Sled = { v: number, vx: number, y: number, vy: number, slow: number, nitro: number, boost: number, duck: number }
function Sway.driver(r: DuelRider.Rider, b: Body, dt: number, s: Sled, party: any, m: Mood)
	local slide = Skid.chase(b.late, if m.pose or m.hug > 0.1 then 0 else party.slide or 0, 15, dt)
	local a = Sway.step(b, dt, s.vx, -0.016, 11, 0.7, -0.24 * slide)
	local p: { [string]: number }
	local wave, low = 0, 0
	local back = m.back or 0
	local f: { number } = party.fit.rider
	local near = if m.pose or s.y > 0.8 then 0 elseif party.drop then clamp(1 - 1.2 * Sway.float(party.drop), 0, 1) else 1 -- в воздухе борта не мешают
	if m.pose then
		p = m.pose
	elseif m.hug > 0.1 then
		p = { lean = 0.75, arm = 2.3, fold = 1.1, splay = -0.1, neck = -0.4 }
	elseif m.calm then
		p = { lean = 0.02 }
	elseif m.low then -- великан над санями: втянул голову, вожжи не бросил
		p = { lean = 0.8, arm = 1.75, fold = 0.75, splay = 0.05, neck = -0.45, hip = 1.7, knee = 1.8 }
		low = 0.35
	elseif (party.prize or party.load) and (party.prize or party.load) > -0.34 and (party.prize or party.load) < 2.6 then
		-- Сундук (AskView), prize: секунды от удара в корму. Вжал голову, когда тот прошёл над ним; тряхнуло; оглянулся на золото и бьёт кулаком воздух.
		local u: number = party.prize or party.load -- load: ящик новичка (Cargo)
		if u < 0.02 then
			p = { lean = 0.85, arm = 1.6, fold = 0.8, neck = -0.4, hip = 1.7, knee = 1.8 }
			low = 0.3
		elseif u < 0.32 then
			p = { lean = -0.2, arm = 1.5, fold = 0.6, splay = 0.35, neck = 0.25 }
		elseif u < 1.3 then
			p = { lean = 0, arm = 0.75, fold = 0.75, splay = 0.2, turn = 1.3, twist = 0.65, neck = -0.1 }
		else
			local beat = (u - 1.3) / 0.42
			local up = if beat < 3 then sin(pi * clamp((beat % 1) / 0.75, 0, 1)) else 0
			p = { lean = 0.06 - 0.1 * up, arm = 1.35 + 0.4 * up, skew = -0.35 - 1.0 * up, fold = 0.9 - 0.85 * up, splay = 0.2, neck = 0.1 + 0.2 * up, turn = 0.25 * (1 - up), knee = 1.4 - 0.7 * up }
			low = -0.9 * up -- привстаёт с лавки, иначе за другом его не видно
		end
	elseif s.duck > 0 then
		p = { lean = 1.25, arm = 1.9, fold = 0.35, neck = 0.55, hip = 1.75, knee = 1.9 }
		low = 0.5
	elseif s.slow > 0.45 then
		p = { lean = 0.5 * sin(r.t * 9), arm = 1.5 + 0.5 * sin(r.t * 14), splay = 0.35, neck = -0.2 }
	elseif party.drop and party.drop > -0.5 and party.drop < 1.9 then
		-- Обрыв: упёрся перед краем, в воздухе повис над сиденьем на вожжах и болтает ногами, внизу его вдавило в сани.
		local u = party.drop
		local w = r.t * 13
		if u < 0 then
			p = { lean = -0.28, arm = 1.25, fold = 0.75, neck = 0.25, hip = 1.45 }
		elseif u < 0.8 then
			local up = clamp(Sway.float(u) - 0.5, 0, 1) -- сначала оторвался от лавки, потом болтает ногами
			p = { lean = -0.4, arm = 2.45 + 0.25 * sin(w * 1.3), fold = 0.15, splay = 0.45 + 0.12 * sin(w), hip = 1.5 - (0.75 - 0.35 * sin(w)) * up, knee = 1.4 - (0.2 + 0.3 * sin(w)) * up, neck = -0.1, turn = 0.15 * sin(w * 0.5) }
		elseif u < 1 then
			p = { lean = 0.1, arm = 1.6, fold = 0.5, splay = 0.2, hip = 1.45, knee = 1.0, neck = 0.1 }
		else
			p = { lean = 0.95, arm = 1.3, fold = 0.9, splay = 0.25, hip = 1.75, knee = 1.8, neck = -0.35 }
		end
		low = -Sway.float(u) * 1.25
	elseif party.yay > 0.3 and party.yay < 1.5 then
		p, wave = { arm = 2.7, splay = 0.3, neck = 0.2, lean = -0.12 }, 0.35 -- съехали: вожжи над головой
	elseif party.heave then
		-- Малинник (AskWood): звери тянут вбок, он откинулся в другую сторону и держит вожжи у груди. side: куда тянут, after: секунды после рывка.
		local g: any = party.heave
		local w: number, u: number? = g.side, g.after
		if u and u < 0.16 then -- рванул
			p = { lean = -0.42, arm = 0.85, fold = 1.25, splay = 0.3, neck = 0.1, hip = 1.35, knee = 0.95, skew = -0.55 * w, turn = 0.35 * w, twist = 0.45 * w }
		elseif u then
			p = { lean = 0.16, arm = 1.3, fold = 0.5, splay = 0.12, neck = 0.05, turn = -0.2 * w }
		elseif g.pull > 0 then
			local pump = 0.5 + 0.5 * sin(r.t * 12)
			p = { lean = -0.22 - 0.12 * pump, arm = 1.3 - 0.2 * pump, fold = 0.45 + 0.45 * pump, splay = 0.12, hip = 1.4, knee = 1.05, skew = -0.3 * w, turn = -0.55 * w, twist = 0.12 * w, neck = 0.05 }
		else -- заметил, куда они смотрят
			p = { lean = 0.02, arm = 1.15, fold = 0.45, turn = -0.7 * w, neck = 0.05 }
		end
	elseif math.max(party.climb, party.wade or 0) > 0.05 then -- wade: сани вязнут в пуху (AskView)
		-- В гору: лёг вперёд и погоняет вожжами в такт рывкам.
		local k, tug = math.max(party.climb, party.wade or 0), sin(r.t * 11)
		p = { lean = 0.1 + 0.5 * k + 0.08 * tug, arm = 1.1 + 0.5 * k + 0.25 * tug, fold = 0.35 + 0.25 * k - 0.2 * tug, neck = 0.4 * k, hip = 1.45 + 0.15 * k, twist = 0.08 * sin(r.t * 5.5) }
	elseif s.y > 0.8 then
		-- Взлетел: толчок вжал его в сани, у верхней точки он оторвался от лавки, вожжи над головой, на спуске подбирается к посадке.
		local down, free = clamp(-s.vy / 40, 0, 1), clamp(1 - (s.vy / 50) ^ 2, 0, 1)
		p = { arm = 1.7 + 0.95 * free - 0.4 * down, splay = 0.2 + 0.35 * free, lean = 0.35 * (1 - free) - 0.25 * free + 0.25 * down, hip = 1.55 - 0.75 * free, knee = 1.45 - 0.85 * free, neck = 0.1 - 0.3 * down }
		low = -0.95 * free
	elseif party.down and party.down < 0.16 then
		p = { lean = 0.7, arm = 1.15, fold = 0.8, splay = 0.2, hip = 1.7, knee = 1.75, neck = -0.3 } -- сел: вдавило в сани
		low = 0.35
	elseif m.cheer then
		p, wave = { arm = 2.6, splay = 0.25, neck = 0.15, lean = -0.05 }, 0.3
	elseif s.nitro > 0 or s.boost > 0 then
		p = { lean = 0.5, arm = 1.5, fold = 0.1, neck = 0.35 }
	else
		-- Вожжи: рука со стороны поворота тянет к себе, другая отпускает, взгляд уходит туда же раньше тела.
		local k = clamp(s.vx / 60 + 0.7 * slide, -1, 1)
		p = { lean = 0.1 + 0.16 * math.abs(k), turn = -0.65 * k, twist = -0.25 * k, skew = 0.5 * k, fold = 0.35 + 0.35 * math.abs(k), neck = 0.03 * sin(r.t * 2.3), arm = 1.1 + 0.04 * sin(r.t * 7) }
	end
	if abs(slide) > 0.05 and s.y < 0.8 and s.slow <= 0.45 then
		-- Крутой поворот: клонится внутрь, ближняя вожжа подтянута к груди, дальняя рука отпущена вперёд.
		local k, w = clamp(abs(slide), 0, 1), if slide > 0 then 1 else -1
		local arm, fold, turn, twist, skew = (p.arm or 1.1) :: number, (p.fold or 0.35) :: number, (p.turn or 0) :: number, (p.twist or 0) :: number, (p.skew or 0) :: number
		p.arm, p.fold = arm + 0.08 * k, fold + 0.25 * k
		p.splay = (p.splay or 0.05) + 0.12 * k
		p.turn, p.twist = turn * (1 - k) - 0.5 * w * k, twist * (1 - k) - 0.2 * w * k
		p.skew = skew * (1 - k) + 0.6 * w * k
		p.lean = ((p.lean or 0.1) :: number) + 0.1 * k
	end
	if back > 0 and not m.pose then
		-- Оглянулся и тянет другу руку.
		local way = -(m.side or 1)
		p.turn = 1.35 * way * back
		p.twist = 0.7 * way * back
		p.skew = (p.skew or 0) + 0.9 * way * back
		p.splay = 0.05 + 0.75 * back
		p.lean = -0.1
	end
	if near > 0 then
		for i, name in { "hip", "knee", "arm", "fold", "splay" } do
			p[name] = (p[name] or DuelRider.SIT[name]) + near * f[i + 2]
		end
	end
	local peek = m.peek or 0
	if peek > 0 and not m.pose then
		-- Плечи развёрнуты к другу, вожжи у пояса: лицо открыто.
		local way = -(m.side or 1)
		p.turn = 1.2 * way * peek
		p.twist = 0.8 * way * peek
		p.skew = (p.skew or 0) * (1 - peek)
		local arm, fold = (p.arm or 1.1) :: number, (p.fold or 0.35) :: number
		local low = if wave > 0 then 0 else peek -- радуется: руки остаются над головой
		p.arm, p.fold = arm + (0.3 - arm) * low, fold + (0.95 - fold) * low
		p.splay = 0.05 + (if wave > 0 then 0.75 else 0.2) * peek
		p.neck = -0.12 * peek
	end
	-- Счастливое яйцо (AskEgg): одна рука тянется за борт, хватает его и поднимает, другая держит вожжи.
	local grab, tilt, slip = party.grab, 0, 0
	r.one = nil
	if grab and grab.u > -0.75 and grab.u < AskEgg.LAND + 0.4 and not m.pose and m.hug < 0.1 then
		local arm, w, look, neck, lean, stand = AskEgg.driver(grab.u, grab.side)
		r.one = { side = if grab.side < 0 then 1 else 2, w = w, arm = arm }
		p.turn = ((p.turn or 0) :: number) * (1 - w) - look * grab.side * w
		p.twist = ((p.twist or 0) :: number) * (1 - w) - 0.35 * look * grab.side * w
		p.neck = -neck * w
		tilt = -lean * grab.side
		slip = 1.3 * w * grab.side -- съехал по лавке к борту
		low -= stand
	end
	local heave: any = party.heave
	party.heft = (party.heft or 0) + ((if heave and not m.pose then heave.side * (if heave.after then 1.3 * clamp(1 - heave.after / 0.4, 0, 1) else heave.pull) else 0) - (party.heft or 0)) * (1 - exp(-dt * 12))
	tilt += 0.26 * party.heft -- всем телом в другую сторону
	-- Поймали: сцена хранителя ведёт каюра от общего места, посадка своих саней плавно уходит.
	party.own = if m.at then (party.own or 1) * exp(-14 * dt) else 1
	local own: number = party.own
	local roll = clamp(a, -0.5, 0.5) - 0.16 * back * (m.side or 1) + tilt
	DuelRider.sit(r, dt, party:seatFrame() * (m.at or CFrame.identity) * CFrame.new(0.2 * clamp(slide, -1, 1) * own + slip, own * f[1] - 0.4 - low, own * f[2] - 1.5 - 0.4 * m.hug) * A(0, 0, roll), p, wave)
	if grab then
		grab.hand(r.d.model, dt)
	end
end

-- Сам игрок в санях не виден: вместо него дублёр, которого можно согнуть как угодно. Соседи видят настоящего.
-- Вместе с ним и метки над головой: их несёт дублёр, иначе на экране было бы по две.
function Sway.hide(k: number, who: Model?)
	local char = who or Env.player.Character
	for _, o in if char then char:GetDescendants() else {} do
		if o:IsA("BasePart") or o:IsA("Decal") then
			o.LocalTransparencyModifier = k
		elseif o:IsA("BillboardGui") then
			o.Enabled = k == 0
		elseif who and o:IsA("Humanoid") then
			o.DisplayDistanceType = if k == 0 then Enum.HumanoidDisplayDistanceType.Viewer else Enum.HumanoidDisplayDistanceType.None
		end
	end
end

-- Только имя и метки над головой.
function Sway.bare(char: Model)
	for _, o in char:GetDescendants() do
		if o:IsA("BillboardGui") then
			o.Enabled = false
		elseif o:IsA("Humanoid") then
			o.DisplayDistanceType = Enum.HumanoidDisplayDistanceType.None
		end
	end
end

---------------------------------------------------------------------------
-- За бортом
---------------------------------------------------------------------------
-- side: -1 слева от саней, 1 справа. kicked: сколько раз уже чиркнул ногами по снегу.
export type Slip = { t: number, side: number, kicked: number, said: number, from: CFrame? }
local OUT, PULL, IN, DONE = 0.2, 1.05, 1.5, 1.85 -- вылетел, полез обратно, перевалился через борт, пришёл в себя
local SKIPS = { 0.24, 0.5, 0.74, 0.96 } -- когда ноги бьют по снегу
Sway.DONE = DONE

function Sway.slip(side: number): Slip
	Sound.play("oops")
	return { t = 0, side = side, kicked = 0, said = 0, from = nil }
end
-- Насколько он сейчас за бортом: 0..1.
function Sway.out(p: Slip?): number
	return if p then ease(p.t / OUT) * (1 - ease((p.t - PULL) / (IN - PULL))) else 0
end

-- Летит за санями, как флаг: рука на борту, ноги сзади и сбоку, бьются по снегу.
local function hang(p: Slip): (Film.Flat, CFrame)
	local t, m = p.t, p.side
	local w = t * 17
	local jolt = 0 -- удар ног о снег подбрасывает всё тело
	for _, at in SKIPS do
		if t > at then
			jolt += exp(-(t - at) * 7) * sin((t - at) * 15)
		end
	end
	local pull = ease((t - PULL + 0.3) / 0.3) -- подтягивается
	local loose = 1 - 0.55 * pull
	-- Одна рука держится за борт, вторая машет. Он сидит спиной вперёд, но за борт его разворачивает лицом к саням.
	local free = 1.5 + 1.0 * sin(w * 0.62)
	local grip, other = 3.0 - 0.5 * pull, free * (1 - pull) + 2.7 * pull
	local left = m > 0 -- держится той рукой, что ближе к борту
	local pose = Film.flat({
		hip = { 0.15 + 0.75 * loose * sin(w) + 0.5 * pull, 0.15 - 0.75 * loose * sin(w) + 0.5 * pull }, knee = { 0.75 + 0.55 * sin(w + 1.1), 0.75 - 0.55 * sin(w + 1.1) },
		arm = if left then { grip, other } else { other, grip }, folds = if left then { 0.08 + 0.9 * pull, 0.5 } else { 0.5, 0.08 + 0.9 * pull }, wide = if left then { 0.1, 1.1 * loose } else { 1.1 * loose, 0.1 },
		lean = -0.2 + 0.15 * sin(w * 0.5), neck = 0.55, turn = 0.35 * sin(w * 0.4),
	})
	-- Тело вытянуто от борта вбок и назад и слегка мотается. Вниз лицом: снег летит прямо в него.
	local flap = 0.16 * sin(t * 8.5) * loose
	local up = V3(-m * (0.62 - 0.2 * pull + flap), 0.24 + 0.3 * pull - 0.2 * jolt, -0.78).Unit
	local look = V3(-m * 0.35, -0.95, -0.25)
	local right = look:Cross(up).Unit
	local rel = CFrame.fromMatrix(Vector3.zero, right, up, right:Cross(up).Unit) * A(0, 0.35 * sin(t * 6.3) * loose, 0)
	return pose, CFrame.new(0, 0.55 * jolt, 0) * rel
end

-- Ставит друга, пока он за бортом. sit: его обычная поза, seat: где он сидит (корень тела). Возвращает false, когда всё кончилось.
function Sway.pal(p: Slip, d: Double.Double, dt: number, party: any, sit: Film.Flat, seat: CFrame): boolean
	p.t += dt
	local t, m = p.t, p.side
	if t >= DONE then
		return false
	end
	local frame: CFrame = party.frame
	local wide = party.sled.size.X / 2
	local rail = frame * V3(m * wide * 0.92, party.hind.Y * 0.62, party.hind.Z + 0.2)
	local flop, rel = hang(p)
	local go, home = ease(t / OUT), ease((t - PULL) / (IN - PULL))
	-- После возвращения мотает головой и держится обеими руками.
	local dizzy = ease((t - IN + 0.1) / 0.15) * (1 - ease((t - DONE + 0.22) / 0.22))
	local calm = table.clone(sit)
	calm[5] += (0.45 - calm[5]) * dizzy
	calm[6] += (0.45 - calm[6]) * dizzy
	calm[9] += (0.5 - calm[9]) * dizzy
	calm[10] += (0.5 - calm[10]) * dizzy
	calm[13] += 0.7 * sin(t * 24) * dizzy
	calm[12] += 0.25 * dizzy
	local out = go * (1 - home)
	Film.put(d, Film.mix(calm, flop, out), nil, frame.Rotation * rel)
	-- Ладонь остаётся на борту, тело висит на ней.
	local hand = Move.hand(d.model, if m > 0 then "Left" else "Right") or d.root.Position
	local over = CFrame.new(rail - hand + d.root.Position) * d.root.CFrame.Rotation
	local at = seat:Lerp(over, out)
	-- Через борт перелетает дугой: и наружу, и обратно, а не сквозь него.
	at += Vector3.yAxis * (1.6 * sin(pi * clamp(t / OUT, 0, 1)) + 2.3 * sin(pi * clamp((t - PULL) / (IN - PULL), 0, 1)))
	-- Плюхнулся на место.
	at += Vector3.yAxis * (-0.5 * exp(-9 * math.max(0, t - IN)) * sin(16 * math.max(0, t - IN)))
	d.root.CFrame = at
	local skip = SKIPS[p.kicked + 1]
	if skip and t > skip then
		p.kicked += 1
		local feet = (at * CFrame.new(0, -2.8, 0)).Position
		local floor = Path.frame(Path.near(feet)).Position.Y
		Man.puff(V3(feet.X, floor + 0.4, feet.Z), 1.3)
		Fx.burst(CFrame.new(feet.X, floor + 0.4, feet.Z), 10, { color = Color3.new(1, 1, 1), size = 2, life = 0.45, speed = 22, smoke = true })
		Sound.play("land", 1.35 + 0.1 * p.kicked, 0.5)
	end
	if p.said == 0 and t > IN - 0.04 then
		p.said = 1
		Sound.play("snow_shake", 1.1, 0.7)
	end
	return true
end

return Sway
