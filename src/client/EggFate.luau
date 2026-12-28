--!strict
-- Друг не поймал горячее яйцо, и оно докатилось до хранителя. У каждого из восьми свой короткий ответ.
-- Позу правит PairView через Fate.pose, яйцо и кости, которым нужна точная точка, ведёт Fate.step после шага хранителя.
local Art = require(script.Parent.Art)
local Born = require(script.Parent.EggBorn)
local Fx = require(script.Parent.Fx)
local Guard = require(script.Parent.Guard)
local Kit = require(script.Parent.DiveKit)
local Path = require(script.Parent.Path)
local Rig = require(script.Parent.Rig)
local Shell = require(script.Parent.EggShell)
local Sound = require(script.Parent.Sound)

local Fate = {}
local V3, A = Vector3.new, CFrame.Angles
local sin, cos, pi, clamp, max, min, abs = math.sin, math.cos, math.pi, math.clamp, math.max, math.min, math.abs
local ease, gate, kick = Kit.ease, Kit.gate, Kit.kick
local WHITE, WARM, HOT = Color3.new(1, 1, 1), Color3.fromHex("FFE08A"), Color3.fromHex("FF7A1F")

-- p, v: где яйцо и как летело, dir: какой рукой или головой берёт, K: во сколько раз хранитель больше 30 studs.
type Now = { rig: Rig.Rig, shell: Shell.Shell, t: number, p: Vector3, v: Vector3, turn: CFrame, dir: number, K: number, did: { [string]: boolean }, way: any, at: Vector3, spin: CFrame, s: number, big: number, lamp: Part?, lump: Part?, beam: Part?, hands: { [any]: any }?, was: Vector3, hop: Vector3, bits: { BasePart }?, nest: Model?, fan: Vector3?, wind: Vector3? }
local now: Now? = nil

local function once(f: Now, name: string, at: number): boolean
	if f.t >= at and not f.did[name] then
		f.did[name] = true
		return true
	end
	return false
end
local function puff(at: Vector3, f: Now, count: number, size: number, speed: number)
	Fx.burst(CFrame.new(at), count, { color = WHITE, color2 = Color3.fromHex("FFE9D2"), size = size * f.K, life = 0.7, speed = speed, smoke = true, gravity = -8 })
end
local function sparks(at: Vector3, f: Now, count: number, speed: number)
	Fx.burst(CFrame.new(at), count, { color = WARM, color2 = HOT, size = 1.1 * f.K, life = 0.7, speed = speed, glow = 1, gravity = 45, tex = Art.ember })
end
-- Пасть: чуть ниже носа и глубже.
local function mouth(f: Now): Vector3
	return (Kit.nose(f.rig) * CFrame.new(0, -1 * f.K, 0.9 * f.K)).Position
end
-- Яйцо ещё катится, а его уже берут: свой ход гаснет, цель забирает к себе.
local function come(f: Now, goal: Vector3, span: number, high: number): Vector3
	local u = clamp(f.t / span, 0, 1)
	local free = f.p + f.v * f.t
	local floor = Path.frame(Path.START_Z - free.Z, 0).Position.Y + Shell.R
	free = V3(free.X, max(free.Y, floor), free.Z)
	return free:Lerp(goal, ease(u)) + V3(0, high * sin(pi * u), 0)
end
local function put(f: Now, p: Vector3, turn: CFrame?)
	f.at = p
	f.spin = turn or f.spin
	Shell.put(f.shell, CFrame.new(p) * f.spin, 0, f.big)
end
-- Горячее, что осталось от яйца: светящийся ком в горле, шлепок на лапе или на дороге. grow: размер по осям.
local function glow(f: Now, at: CFrame, grow: Vector3)
	local p: Part = f.lump :: any
	if not p then
		p = Instance.new("Part")
		p.Shape, p.Material, p.Color = Enum.PartType.Ball, Enum.Material.Neon, HOT
		p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch, p.CastShadow = true, false, false, false, false
		local mesh = Instance.new("SpecialMesh")
		mesh.MeshType, mesh.Parent = Enum.MeshType.Sphere, p
		p.Parent = Rig.root
		f.lump = p
	end
	local k = 1 + 0.07 * sin(f.t * 26)
	p.Size, p.CFrame = grow * k * f.K, at
	p.Color = HOT:Lerp(WARM, 0.35 + 0.35 * sin(f.t * 17))
	local n = "glow" .. math.floor(f.t * 14)
	if not f.did[n] then
		f.did[n] = true
		Fx.burst(at, 2, { color = WARM, color2 = HOT, size = 0.8 * f.K, life = 0.6, speed = 10, gravity = -10, glow = 1, tex = Art.ember })
	end
end
-- Куски одной картинки: языки огня, чешуя. n: сколько, make: какой i-й. Заводятся разом, убираются вместе со сценой.
local MODELS = game:GetService("ReplicatedStorage"):WaitForChild("Models")
local TONGUE = { "Flame1__Glow", "Flame2__Glow", "Flame3__GlowRed" }
local function bits(f: Now, n: number, make: (number) -> BasePart): { BasePart }
	if f.bits then
		return f.bits
	end
	local all: { BasePart } = {}
	local into = Instance.new("Model")
	into.Name = "lava_a"
	for i = 1, n do
		local p = make(i)
		p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch, p.CastShadow = true, false, false, false, false
		p.Parent = into
		table.insert(all, p)
	end
	into.Parent = Rig.root
	f.bits, f.nest = all, into
	return all
end
-- Горло раздувается волной: ком идёт внутри, чешуя над ним приподнимается, расходится и светлеет, и свет виден только в швах между чешуйками.
-- way: ось шеи от глотки до груди, out: каким боком к камере, far: сколько ком прошёл по ней, k: насколько раздуто.
local ROWS, WIDE = 9, 6
local SKIN, WARMED, LIT = { Color3.fromHex("1F9C70"), Color3.fromHex("23A878"), Color3.fromHex("167A5E") }, Color3.fromHex("7FD04A"), Color3.fromHex("FFC24A")
local function throat(f: Now, way: { Vector3 }, out: Vector3, far: number, k: number)
	local K = f.K
	local gap = 1.18 * K -- между рядами: ромбы ложатся вразбежку, как черепица
	local all = bits(f, ROWS * WIDE * 2, function(i: number): BasePart
		local p = Instance.new("Part")
		p.Material = if i % 2 == 0 then Enum.Material.Neon else Enum.Material.SmoothPlastic
		return p
	end)
	local function axis(s: number): (Vector3, Vector3)
		local one = way[2] - way[1]
		if s < one.Magnitude then
			return way[1] + one.Unit * s, one.Unit
		end
		return way[2] + (way[3] - way[2]).Unit * (s - one.Magnitude), (way[3] - way[2]).Unit
	end
	local beat = 0.5 + 0.5 * sin(f.t * 17)
	local first = math.floor(far / gap) - ROWS // 2
	for r = first, first + ROWS - 1 do
		-- Чешуйка сидит на своём месте шеи, а ряды переезжают вперёд вслед за комом.
		local row = r % ROWS
		local at, along = axis(r * gap)
		local side = (out - along * out:Dot(along)).Unit
		local d = (r * gap - far) / K
		local swell, lit = math.exp(-(d / 3.9) ^ 2) * k, math.exp(-(d / 1.9) ^ 2) * k
		local slope = -2 * d / 3.9 ^ 2 * 3 * swell
		for c = 0, WIDE - 1 do
			local col = c - (WIDE - 1) / 2 + (if r % 2 == 0 then 0.25 else -0.25)
			local round = cos(col * 0.42) -- к краям шеи вздутие сходит на нет
			local dir = CFrame.fromAxisAngle(along, col * 0.5) * side
			local up = (dir - along * slope * round * 0.8).Unit
			local wide = up:Cross(along).Unit
			local seat = CFrame.fromMatrix(at + dir * (2.4 + 3 * swell * (0.45 + 0.55 * round)) * K, wide, up:Cross(wide), up) * A(0, 0, pi / 4)
			local scale, glowing = all[(row * WIDE + c) * 2 + 1], all[(row * WIDE + c) * 2 + 2]
			local size = (1.3 + 0.06 * ((r * 3 + c * 5) % 3)) * K
			scale.Size = V3(size, size, 0.34 * K)
			scale.CFrame = seat * A(-0.13, 0.13, 0) -- нижний угол приподнят
			local hot = clamp(lit * (0.86 + 0.14 * beat) * (0.2 + 0.85 * math.exp(-(col / 1.35) ^ 2)), 0, 1) -- светло в середине кома, к краям кожа темнеет
			local own = SKIN[(r * 2 + c * 3) % #SKIN + 1]
			scale.Color = if hot < 0.55 then own:Lerp(WARMED, hot / 0.55) else WARMED:Lerp(LIT, (hot - 0.55) / 0.45)
			-- Тонкая чешуя прямо над комом просвечивает сама.
			scale.Material = if hot > 0.8 then Enum.Material.Neon else Enum.Material.SmoothPlastic
			scale.Transparency = if swell < 0.12 then 1 else 0
			glowing.Size = V3(2, 2, 0.2) * K
			glowing.CFrame = seat * CFrame.new(0, 0, -0.34 * K)
			glowing.Color = HOT:Lerp(WARM, clamp(hot * 1.2 - 0.2, 0, 1))
			glowing.Transparency = if hot < 0.34 then 1 else 0
		end
	end
end
-- Лапа горит: языки огня стоят между пальцами и вокруг них. at: где пальцы (ось X вдоль них), k: насколько разгорелось.
local function blaze(f: Now, at: CFrame, wide: number, k: number)
	local K = f.K
	local all = bits(f, 16, function(i: number): BasePart
		local from = MODELS:FindFirstChild("lava_a")
		local tongue = from and from:FindFirstChild(TONGUE[i % #TONGUE + 1])
		local p: BasePart = if tongue then tongue:Clone() :: any else Instance.new("WedgePart")
		p.Material = Enum.Material.Neon
		return p
	end)
	-- Лапа трясётся, а пламя за ней не поспевает и ложится против хода.
	local drag = (f.wind or Vector3.zero):Lerp((f.fan or at.Position) - at.Position, 0.35)
	f.fan, f.wind = at.Position, drag
	local eye = workspace.CurrentCamera.CFrame.Position
	for i, p in all do
		local core = i > 9 -- внутренние светлее, ниже и ближе к камере
		local n = if core then i - 10 else i - 1
		local x = if core then (n / 6 * 2 - 1) * 0.86 else n / 8 * 2 - 1
		local lick = 0.5 + 0.5 * sin(f.t * (15 + 3 * (i % 4)) + i * 2.3)
		local tall = (if core then 3 else 5.6) * (1 - 0.35 * x * x) * (0.72 + 0.5 * lick) * k
		local foot = at * V3(x * wide, 0, (if i % 2 == 0 then 0.9 else -0.7) * K) + (eye - at.Position).Unit * (if core then 2.6 else 1.7) * K
		local up = (V3(0.16 * sin(f.t * 9 + i), 1, 0.12 * cos(f.t * 11 + i * 1.7)) + at.RightVector * x * 0.35 + drag * (0.55 / K)).Unit
		local right = (eye - foot):Cross(up).Unit * (if i % 2 == 0 then 1 else -1)
		p.Size = V3(if core then 1.35 else 2.3, max(0.1, tall), if core then 0.9 else 1.3) * K * V3(k, 1, k) + V3(0.05, 0.05, 0.05)
		p.CFrame = CFrame.fromMatrix(foot + up * tall * 0.42 * K, right, up)
		p.Color = if core then WARM:Lerp(WHITE, 0.3 * lick) else HOT:Lerp(Color3.fromHex("FF3B14"), 0.7 * (1 - lick))
		p.Transparency = if k < 0.03 then 1 else 0
	end
	local n = "ember" .. math.floor(f.t * 14)
	if k > 0.2 and not f.did[n] then
		f.did[n] = true
		Fx.burst(at, 2, { color = WARM, color2 = HOT, size = 0.8 * K, life = 0.6, speed = 10, gravity = -10, glow = 1, tex = Art.ember })
	end
end
-- Второй луч звезды.
local function ray(f: Now, at: CFrame?, grow: Vector3)
	if at and f.lump and not f.beam then
		f.beam = f.lump:Clone()
		local beam: Part = f.beam :: any
		beam.Parent = Rig.root
	end
	local beam = f.beam
	if beam and at then
		beam.Size, beam.CFrame, beam.Color = grow * f.K, at, WARM
	elseif beam then
		beam:Destroy()
		f.beam = nil
	end
end
local function gulp(f: Now, loud: number?)
	Shell.hide(f.shell)
	Sound.play("chomp", 0.65, loud or 1)
end
-- Хватает пастью в миг at: разинул, клюнул, захлопнул и запрокинул голову.
local function snap(o: any, t: number, at: number, k: number)
	local wind = gate(t, at - 0.42, at - 0.12, 0.2, 0.12)
	local dip = gate(t, at - 0.2, at + 0.05, 0.18, 0.22)
	o.neck += (0.16 * wind - 0.42 * dip) * k
	o.head += (0.2 * wind - 0.22 * dip) * k
	o.pitch -= 0.13 * dip * k
	o.jaw += (-0.95 - o.jaw) * gate(t, at - 0.4, at - 0.03, 0.22, 0.06) * k
	local back = gate(t, at + 0.14, at + 0.62, 0.2, 0.25)
	o.neck += 0.35 * back * k
	o.head += 0.5 * back * k
	o.jaw += 0.3 * gate(t, at, at + 0.6, 0.05) * k
	o.pitch += 0.06 * back * k
end
local function clasp(f: Now, side: number, at: CFrame, k: number, fist: number)
	f.hands = if k > 0.01 then { [side] = { at = at, k = k, fist = fist, free = true } } else nil
end
local function extra(f: Now, name: string, x: number, y: number?, z: number?)
	f.rig.anim.extra = f.rig.anim.extra or {}
	f.rig.anim.extra[name] = { x, y or 0, z or 0 }
end
-- Ладонь под яйцом: пальцы к саням, тыльная сторона вниз.
local function under(f: Now): CFrame
	return CFrame.new(f.at - V3(0, Shell.R * 0.7 * f.big, 0)) * (f.rig.root :: CFrame).Rotation * A(1.1, 0, 0)
end

-- Кулак огромный: яйцо стоит сверху, как на подставке, иначе пальцы закрывают его от камеры.
local function tray(f: Now): CFrame
	return CFrame.new(f.at - V3(0, Shell.H * 0.9 * f.big + 4 * f.K, 0) - (f.rig.root :: CFrame).LookVector * 3.5 * f.K) * (f.rig.root :: CFrame).Rotation * A(1.1, 0, 0)
end

-- Кадр сцены по секундам: где камера в осях хранителя (вбок к той стороне, где яйцо, вверх, к саням), сколько studs в высоту помещается и что в середине.
-- Всё в долях роста, 1 это 30 studs. mid: 0 морда, 1 яйцо или то, что от него осталось. Лицо одно в кадре не дольше 0,7 с.
type Kind = { time: number, near: number, big: number?, shots: { { any } }, pose: (Now, any, any) -> (), step: (Now, number) -> () }
local KIND: { [string]: Kind } = {}

-- Йети: подхватил лапой, оглядел, обжёгся, перекинул из лапы в лапу и укачивает на животе, как младенца. Яйцо торчит из шерсти до конца.
KIND.yeti_king = {
	time = 3.3, near = 17,
	shots = { { 0, V3(9, 10, -52), 27, 0.6 }, { 0.6, V3(9, 17, -50), 25, 0.6 }, { 1.2, V3(6, 18, -50), 27, 0.6 }, { 2.1, V3(5, 18, -48), 24, 0.65 }, { 3.2, V3(4, 17, -51), 27, 0.55 } },
	pose = function(f: Now, o: any, foot: any)
		local t, d = f.t, f.dir
		local low = gate(t, 0, 0.4, 0.25, 0.3)
		o.pitch -= 0.2 * low
		o.chest -= 0.12 * low
		o.look += 0.3 * d * low
		local peek = gate(t, 0.6, 1.02, 0.2)
		o.head -= 0.42 * peek
		o.look += 0.16 * d * peek
		o.tilt += 0.24 * d * peek
		-- Перекидывает: корпус и голова ходят за яйцом, рот открыт.
		local hot = gate(t, 1.06, 1.95, 0.1, 0.12)
		local way = sin(pi * (t - 1.1) / 0.28 + pi / 2) * d
		o.roll += 0.07 * hot * way
		o.chestY += 0.14 * hot * way
		o.look += 0.22 * hot * way
		o.head -= 0.2 * hot
		o.jaw -= 0.75 * hot
		o.ears -= 0.6 * hot
		-- Укачивает.
		local rock, s = ease((t - 2.05) / 0.35), sin((t - 2.05) * 5.2)
		o.roll += 0.11 * rock * s
		o.chestY += 0.1 * rock * sin((t - 1.95) * 5.2)
		o.tilt += (0.16 * d + 0.1 * sin((t - 2.2) * 5.2)) * rock
		o.head -= 0.46 * rock
		o.chest -= 0.1 * rock
		o.lift += 0.012 * rock * abs(s)
		o.jaw -= 0.22 * rock
	end,
	step = function(f: Now, dt: number)
		local t, rig, K, d = f.t, f.rig, f.K, f.dir
		local chest = rig:node("Chest")
		local see = chest * V3(5.5 * d * K, 2.6 * K, -21.5 * K)
		local belly = chest * V3(0.4 * d * K, 0.6 * K, -22.5 * K)
		local function palm(side: number): Vector3
			return chest * V3(7 * side * K, 2 * K, -21 * K)
		end
		if t < 1.06 then
			put(f, come(f, see, 0.62, 0), f.spin * A(0, dt * 2.6, 0))
			if once(f, "take", 0.4) then
				Sound.play("bo_push", 1.1, 0.7)
				puff(f.at, f, 6, 1.2, 14)
			end
			clasp(f, d, tray(f), gate(t, 0.02, 9, 0.26), 0.8)
		elseif t < 1.96 then
			-- Горячо: три переброса по 0,28 с, в ладони яйцо проседает.
			local n = min(2, math.floor((t - 1.1) / 0.28))
			local u = clamp((t - 1.1 - 0.28 * n) / 0.28, 0, 1)
			local from = if t < 1.1 then see elseif n == 0 then see else palm(if n % 2 == 1 then -d else d)
			local to = palm(if n % 2 == 0 then -d else d)
			local p = from:Lerp(to, u) + V3(0, 4 * 5.5 * K * u * (1 - u), 0)
			put(f, if t < 1.1 then see - V3(0, 0.4 * K * sin(pi * (t - 1.06) / 0.04), 0) else p, f.spin * A(0, 0, 0.22 * (if n % 2 == 0 then d else -d)))
			local grips = {}
			for _, side in { -1, 1 } do
				local mine = palm(side)
				local near = 1 - clamp((f.at - mine).Magnitude / (4.5 * K), 0, 1)
				local at = mine:Lerp(f.at, ease(near)) - V3(0, Shell.H * 0.9 * f.big + (4 + 0.9 * (1 - near)) * K, 0) - (rig.root :: CFrame).LookVector * 3.5 * K
				grips[side] = { at = CFrame.new(at) * (rig.root :: CFrame).Rotation * A(1.1, 0, 0), k = if side == d then 1 else ease((t - 1.06) / 0.14), fist = 0.8, free = true }
			end
			f.hands = grips
			for i = 0, 2 do
				if once(f, "hot" .. i, 1.12 + 0.28 * i) then
					Sound.play("steam", 1.2 + 0.1 * i, 0.55)
					puff(f.at, f, 5, 1.1, 12)
				end
			end
		else
			local u = ease((t - 1.94) / 0.24)
			local rock = sin((t - 2.05) * 5.2) * ease((t - 2.05) / 0.35)
			local p = palm(-d):Lerp(belly, u) + V3(0, 1.6 * K * sin(pi * u), 0) + (rig.root :: CFrame).RightVector * 0.7 * K * rock
			put(f, p, (rig.root :: CFrame).Rotation * A(0.15, 0, 0.3 * rock))
			local grips = {}
			for _, side in { -1, 1 } do
				local at = f.at + (rig.root :: CFrame):VectorToWorldSpace(V3(4.2 * side * K, -Shell.H * 0.8 * f.big - 4.6 * K, 3.6 * K))
				grips[side] = { at = CFrame.new(at) * (rig.root :: CFrame).Rotation * A(1.1, 0, 0.35 * side), k = 1 - ease((t - 3.0) / 0.3), fist = 0.8, free = true }
			end
			f.hands = grips
			if once(f, "hug", 2.14) then
				Sound.play("snow_hit", 0.75, 0.6)
				puff(belly, f, 8, 1.3, 10)
			end
			for i = 0, 1 do
				if once(f, "purr" .. i, 2.4 + 0.5 * i) then
					Sound.play("snow_shake", 0.7, 0.35)
				end
			end
		end
	end,
}
-- Леший: кладёт в крону, как в гнездо. Едет дальше с яйцом на голове.
KIND.forest_leshy = {
	time = 4.6, near = 17,
	shots = { { 0, V3(9, 13, -50), 27, 0.6 }, { 0.75, V3(9, 22, -48), 26, 0.6 }, { 1.4, V3(7, 30, -46), 24, 0.7 }, { 3, V3(6, 30, -48), 27, 0.6 } },
	pose = function(f: Now, o: any, foot: any)
		local t = f.t
		local low = gate(t, 0, 0.4, 0.25, 0.3)
		o.pitch -= 0.18 * low
		o.look += 0.3 * f.dir * low
		local bow = gate(t, 0.75, 1.35, 0.25)
		o.head -= 0.35 * bow
		o.tilt -= 0.2 * f.dir * bow
		local proud = gate(t, 1.6, 3.6, 0.3)
		o.head += 0.16 * proud
		o.tilt += 0.1 * proud * sin(t * 4)
	end,
	step = function(f: Now, dt: number)
		local t, rig = f.t, f.rig
		local nest = rig:node("Head") * V3(0, 11.6 * f.K, -3.4 * f.K)
		local over = rig:node("Head") * V3(6 * f.dir * f.K, 11.5 * f.K, -8 * f.K)
		local p = come(f, over, 0.7, 0):Lerp(nest + V3(0, 1.8 * f.K, 0), ease((t - 0.75) / 0.4)):Lerp(nest, ease((t - 1.2) / 0.18))
		put(f, p, if t < 1.3 then f.spin * A(0, dt * 2, 0) else rig:node("Head").Rotation)
		clasp(f, f.dir, under(f) - (rig.root :: CFrame).LookVector * 2.6 * f.K - V3(0, 1.6 * f.K, 0), gate(t, 0.02, 1.35, 0.26, 0.35), 0.4)
		if once(f, "take", 0.4) then
			Sound.play("timber", 1.5, 0.5)
		end
		if once(f, "nest", 1.38) then
			Sound.play("vine", 1.1, 0.8)
			Fx.burst(CFrame.new(nest), 12, { color = Color3.fromHex("7CC95A"), color2 = Color3.fromHex("C9E86A"), size = 1.6 * f.K, life = 1.1, speed = 16, gravity = 16, tex = Art.leaf })
		end
	end,
}
-- Диметродон: проглотил целиком и обжёгся. Часто дышит паром.
KIND.crystal_dimetrodon = {
	time = 2.4, near = 15,
	shots = { { 0, V3(20, 13, -52), 24, 0.6 }, { 0.5, V3(26, 15, -46), 25, 0.4 }, { 1.2, V3(30, 15, -40), 30, 0.55 }, { 2.3, V3(26, 14, -46), 34, 0.4 } },
	pose = function(f: Now, o: any, foot: any)
		local t = f.t
		snap(o, t, 0.42, 1)
		local hot = gate(t, 1.25, 2.3, 0.1, 0.25)
		o.jaw -= (0.45 + 0.3 * sin((t - 1.25) * 24)) * hot
		o.head += 0.12 * hot
		o.look += 0.35 * hot * sin((t - 1.25) * 12)
		o.tail += 0.5 * hot
	end,
	step = function(f: Now, dt: number)
		if f.t < 0.44 then
			put(f, come(f, mouth(f), 0.44, 1), f.spin * A(-0.2, 0, 0))
		elseif once(f, "gulp", 0.44) then
			gulp(f)
		end
		-- Проглоченное видно: горячий ком светится сквозь горло и сползает в брюхо.
		if f.t > 0.5 then
			local rig = f.rig
			local a, b, c = rig:node("Head").Position, rig:node("Neck").Position, rig:node("Chest").Position
			local u = ease((f.t - 0.6) / 1.1) * 2
			f.at = if u < 1 then a:Lerp(b, u) else b:Lerp(c, u - 1)
			local side = (rig.root :: CFrame):VectorToWorldSpace(V3(2.2 * f.dir, -0.35, -0.9).Unit) -- со стороны камеры
			local k = ease((f.t - 0.5) / 0.14) * (1 - ease((f.t - 1.3) / 0.3)) -- ушёл в грудь
			throat(f, { a, b, c }, side, if u < 1 then (b - a).Magnitude * u else (b - a).Magnitude + (c - b).Magnitude * (u - 1), k)
		end
		for i = 0, 4 do
			if once(f, "pant" .. i, 1.3 + 0.22 * i) then
				puff(Kit.nose(f.rig).Position, f, 6, 1.6, 22)
				if i == 0 then
					Sound.play("steam", 1.1, 0.8)
				end
			end
		end
	end,
}
-- Аммит: разгрыз, скорлупа во все стороны. Облизывается.
KIND.dune_ammit = {
	big = 1.5,
	time = 1.7, near = 15,
	shots = { { 0, V3(14, 13, -50), 24, 0.6 }, { 0.5, V3(16, 16, -47), 22, 0.5 }, { 1, V3(15, 16, -49), 29, 0.3 }, { 2, V3(11, 15, -52), 36, 0.2 } },
	pose = function(f: Now, o: any, foot: any)
		local t = f.t
		snap(o, t, 0.42, 1)
		local chew = gate(t, 0.62, 1.5, 0.08, 0.15)
		o.jaw -= (0.3 + 0.38 * sin((t - 0.62) * 21)) * chew
		o.tilt += 0.22 * chew * sin((t - 0.62) * 10) * f.dir
		o.look += 0.18 * chew * sin((t - 0.62) * 7)
		o.head += 0.2 * gate(t, 1.55, 2, 0.15)
		o.tail += 0.5 * gate(t, 0.6, 2, 0.2)
	end,
	step = function(f: Now, dt: number)
		if f.t < 0.72 then
			put(f, if f.t < 0.42 then come(f, mouth(f), 0.42, 1) else mouth(f))
			if once(f, "bite", 0.42) then
				Sound.play("chomp", 0.8, 0.8)
			end
		elseif once(f, "crunch", 0.72) then
			local ahead = (f.rig.root :: CFrame).LookVector
			Shell.burst(f.shell, ahead * f.s, 1.7)
			sparks(f.at, f, 20, 30)
			Sound.play("crack", 0.7, 1)
			Sound.play("chomp", 0.6, 0.9)
		end
		for i = 0, 2 do
			if once(f, "chew" .. i, 0.95 + 0.27 * i) then
				Sound.play("chomp", 0.75 + 0.07 * i, 0.6)
				sparks(mouth(f), f, 5, 14)
			end
		end
	end,
}
-- Кракен: одно щупальце подкинуло, другое размахнулось и отбило в небо, как мяч. Яйцо уходит вверх, становится точкой и вспыхивает звездой.
local BAT = 1.12
KIND.candy_kraken = {
	time = 2.6, near = 18,
	shots = { { 0, V3(10, 11, -52), 30, 0.65 }, { 0.5, V3(9, 15, -54), 33, 0.55 }, { 1.1, V3(4, 12, -55), 34, 0.5 }, { 1.62, V3(-2, 9, -56), 50, 0.4 }, { 1.98, V3(-3, 9, -56), 50, 0.38 }, { 2.6, V3(1, 11, -54), 38, 0.04 } },
	pose = function(f: Now, o: any, foot: any)
		local t, d = f.t, f.dir
		local wind, hit = gate(t, 0.62, BAT - 0.1, 0.3, 0.1), kick(t, BAT - 0.03, 3.2)
		o.look += 0.35 * d * gate(t, 0.05, 0.55, 0.2) - 0.2 * d * wind
		o.chestY += (0.34 * wind - 0.42 * hit) * -d
		o.roll += (0.12 * wind - 0.18 * hit) * -d
		o.pitch += 0.08 * wind - 0.1 * hit
		o.lift += 0.03 * wind - 0.035 * hit
		-- Проводил взглядом до звезды и доволен.
		local up = gate(t, BAT + 0.08, 2.25, 0.2, 0.3)
		o.head += 0.42 * up
		o.neck += 0.2 * up
		o.jaw -= 0.7 * up
		local glad = gate(t, 2.1, 2.9, 0.15, 0.2)
		o.tilt += 0.16 * glad * sin((t - 2.1) * 15)
		o.lift += 0.045 * glad * abs(sin((t - 2.1) * 9))
	end,
	step = function(f: Now, dt: number)
		local t, rig, K, d = f.t, f.rig, f.K, f.dir
		local root, head = rig.root :: CFrame, rig:node("Head")
		local spot = head * V3(7 * d * K, -1 * K, -15 * K)
		local plate = head * V3(-4 * d * K, 1 * K, -17 * K) -- здесь его встречает удар
		if t < 0.5 then
			put(f, come(f, spot, 0.5, 0), f.spin * A(dt * 3, 0, 0))
			if once(f, "take", 0.32) then
				Sound.play("splat", 1.1, 0.7)
			end
		elseif t < BAT then
			local u = (t - 0.5) / (BAT - 0.5)
			put(f, spot:Lerp(plate, u) + V3(0, 4 * 7.5 * K * u * (1 - u), 0), f.spin * A(dt * 9, 0, 0))
			if once(f, "toss", 0.5) then
				Sound.play("bo_push", 1.3, 0.6)
			end
		else
			-- Полёт в осях хранителя: он бежит, и яйцо не должно отстать от кадра.
			local u = t - BAT
			local far = root:PointToObjectSpace(plate) + V3(38 * d, 36, 62) * K * (1 - math.exp(-2.6 * u)) * 1.15
			if once(f, "whack", BAT) then
				Sound.play("bo_hit", 1.2, 1)
				Sound.play("whoosh", 0.9, 0.9)
				sparks(plate, f, 16, f.s * 0.5)
				Fx.shake(1.2)
			end
			if u < 0.72 then
				f.big *= 1 + 0.6 * ease(u / 0.5) -- улетает, но точкой не становится
				put(f, root * far, f.spin * A(dt * 26, dt * 9, 0))
			else
				if once(f, "star", BAT + 0.72) then
					Shell.hide(f.shell)
					Sound.play("sparkle", 1.2, 0.8)
				end
				f.at = root * far
				local pop = gate(u, 0.72, 0.98, 0.07, 0.2)
				if pop > 0.01 then
					local turn = CFrame.new(f.at) * CFrame.lookAt(Vector3.zero, workspace.CurrentCamera.CFrame.LookVector).Rotation * A(0, 0, u * 2)
					glow(f, turn, V3(16, 1.8, 1) * pop)
					ray(f, turn * A(0, 0, pi / 2), V3(16, 1.8, 1) * pop)
				elseif f.lump then
					f.lump:Destroy()
					f.lump = nil
					ray(f, nil, V3(0, 0, 0))
				end
			end
		end
		local s, b = if d > 0 then "R" else "L", if d > 0 then "L" else "R"
		if rig:has("TentBR3") then
			local tip = V3(0, -4.4, 0) * rig.scale
			local k = gate(t, 0.02, 0.62, 0.24, 0.3)
			local lift_ = ease((t - 0.44) / 0.12)
			Kit.chain(rig, { "TentB" .. s, "TentB" .. s .. "2", "TentB" .. s .. "3" }, tip, (if t < 0.5 then f.at else spot) - V3(0, Shell.H * f.big, 0) + V3(0, 5 * K * lift_, 0), k)
			-- Бита: отвела назад и вверх, прошла через яйцо и унеслась за другое плечо.
			local back = head * V3(-17 * d * K, 9 * K, -1 * K)
			local over = head * V3(9 * d * K, 13 * K, -9 * K)
			local u = clamp((t - BAT + 0.13) / 0.13, 0, 1)
			local v = ease((t - BAT) / 0.22)
			local to = if t < BAT then back:Lerp(plate, u * u) + root.LookVector * 5 * K * sin(pi * u) else plate:Lerp(over, v) + root.LookVector * 3 * K * sin(pi * v)
			Kit.chain(rig, { "TentB" .. b, "TentB" .. b .. "2", "TentB" .. b .. "3" }, tip, to, gate(t, 0.45, 1.5, 0.32, 0.5))
		end
	end,
}
-- Дракон: подбросил носом, поймал и довольно пыхнул огнём.
KIND.inferno_dragon = {
	time = 2.9, near = 17,
	shots = { { 0, V3(12, 24, -46), 25, 0.75 }, { 0.42, V3(13, 27, -42), 25, 0.75 }, { 1.05, V3(12, 28, -38), 17, 0.5 }, { 1.7, V3(11, 27, -39), 19, 0.45 }, { 2.9, V3(8, 25, -44), 27, 0.3 } },
	pose = function(f: Now, o: any, foot: any)
		local t = f.t
		local dip = gate(t, 0, 0.3, 0.2, 0.1)
		o.neck -= 0.42 * dip
		o.head -= 0.2 * dip
		o.pitch -= 0.1 * dip
		local toss = kick(t, 0.38, 4)
		o.neck += 0.55 * toss
		o.head += 0.5 * toss
		snap(o, t, 1.02, 0.8)
		local burp = kick(t, 1.95, 3.5)
		o.jaw -= 1.1 * burp
		o.head += 0.3 * burp
		o.neck -= 0.2 * burp
		o.beat += 0.5 * burp
	end,
	step = function(f: Now, dt: number)
		local t = f.t
		local nose = Kit.nose(f.rig)
		if t < 0.4 then
			put(f, come(f, nose.Position + (f.rig.root :: CFrame).LookVector * 2 * f.K + V3(0, 1.4 * f.K, 0), 0.4, 0))
		elseif t < 1.02 then
			if once(f, "toss", 0.4) then
				Sound.play("bo_push", 1.3, 0.7)
			end
			local u = (t - 0.4) / 0.62
			put(f, mouth(f) + (f.rig.root :: CFrame).LookVector * 2 * f.K * (1 - u) + V3(0, 4 * 5 * f.K * u * (1 - u) + 2.4 * f.K * (1 - u), 0), f.spin * A(0.28, 0, 0))
		elseif once(f, "gulp", 1.02) then
			gulp(f)
		end
		if t > 1.08 and t < 1.95 then
			-- Ком вниз по шее и обратно вверх, с огнём.
			local rig = f.rig
			local neck, chest = rig:node("Neck2").Position, rig:node("Neck").Position
			local u = 1.6 * gate(t, 1.1, 1.62, 0.36, 0.3)
			f.at = if u < 1 then rig:node("Head").Position:Lerp(neck, u) else neck:Lerp(chest, u - 1)
			f.at += (rig.root :: CFrame).LookVector * 2.2 * f.K
			glow(f, CFrame.new(f.at), V3(3.8, 4.4, 3.8) * gate(t, 1.08, 1.95, 0.1, 0.1))
		elseif t >= 1.95 then
			f.at = nose.Position
			if f.lump then
				f.lump:Destroy()
				f.lump = nil
			end
		end
		for i = 0, 5 do
			if once(f, "fire" .. i, 1.97 + 0.05 * i) then
				if i == 0 then
					Sound.play("fire", 1.1, 0.9)
				end
				Fx.burst(nose * A(-pi / 2 + 0.25, 0, 0), 12, { color = WARM, color2 = HOT, size = 3.4 * f.K, life = 0.45, speed = f.s + 45, spread = 12, glow = 1, tex = Art.glow })
				puff(nose.Position, f, 2, 2, 20)
			end
		end
	end,
}
-- Гидра: одна голова поймала, вторая вцепилась с другого бока, тянут каждая к себе, средняя вырвала и подкинула. Бросились все три, стукнулись лбами, а яйцо упало и разбилось.
local PULL, YANK, BONK, FALL = 0.82, 1.5, 2.2, 2.62
KIND.toxic_hydra = {
	big = 1.3,
	time = 3.4, near = 17,
	shots = { { 0, V3(7, 13, -50), 24, 0.6 }, { 0.8, V3(3, 14, -46), 19, 0.65 }, { 1.45, V3(2, 14, -46), 20, 0.65 }, { 1.85, V3(3, 13, -48), 28, 0.5 }, { 2.25, V3(4, 10, -48), 25, 0.6 }, { 2.65, V3(5, 8, -46), 23, 0.75 }, { 3.4, V3(5, 9, -49), 30, 0.5 } },
	pose = function(f: Now, o: any, foot: any)
		local t, d = f.t, f.dir
		local first, second = if d > 0 then "BR" else "BL", if d > 0 then "BL" else "BR"
		local tug = gate(t, PULL, YANK, 0.12, 0.1)
		local saw = sin((t - PULL) * 17)
		local up = gate(t, YANK + 0.08, BONK, 0.18, 0.12) -- все смотрят, как оно летит
		local hit = kick(t, BONK, 5)
		local down = ease((t - FALL + 0.12) / 0.2) -- и все смотрят, что осталось
		for i, name in { first, second, "A" } do
			local at = if i == 1 then 0.42 elseif i == 2 then PULL else YANK
			local side = if name == "BL" then -1 elseif name == "BR" then 1 else 0
			local wind, dip = gate(t, at - 0.34, at - 0.1, 0.2, 0.1), gate(t, at - 0.14, at + 0.05, 0.12, 0.2)
			local lunge, windup = gate(t, BONK - 0.12, BONK + 0.02, 0.1, 0.2), gate(t, BONK - 0.4, BONK - 0.12, 0.16, 0.08)
			local proud = if i == 1 then gate(t, 0.5, PULL, 0.12, 0.1) else 0
			local neck = 0.2 * wind - 0.32 * dip + 0.24 * proud + 0.3 * up + 0.12 * windup - 0.34 * lunge - 0.3 * down
			local head = 0.2 * wind - 0.2 * dip + 0.2 * proud + 0.42 * up + 0.2 * windup - 0.1 * lunge - 0.36 * down
			local yaw, roll, jaw = 0, 0, -0.95 * gate(t, at - 0.34, at - 0.03, 0.2, 0.06) - 0.7 * windup - 0.5 * up
			if side ~= 0 then
				-- Боковые сходятся носами на яйце и рвут его каждая к себе.
				local own = if i == 1 then 1 else -1
				yaw = side * (0.42 * tug + 0.5 * lunge) - 0.2 * saw * tug * d
				roll = 0.3 * own * saw * tug
				neck += 0.1 * own * saw * tug
				-- Потом косятся друг на друга и шипят.
				local blame = gate(t, FALL + 0.32, 3.3, 0.14, 0.2)
				yaw += 0.55 * side * blame
				head += 0.3 * blame
				jaw -= 0.5 * blame * abs(sin(t * 13 + i))
			else
				neck += 0.3 * tug -- средняя примеряется сверху
				yaw = 0.22 * tug * saw
				jaw -= 0.3 * tug
			end
			-- Отлетели друг от друга.
			roll -= 0.5 * side * hit
			yaw -= 0.5 * side * hit
			head += 0.4 * hit
			extra(f, "Neck" .. name, neck, yaw * 0.6, roll * 0.5)
			extra(f, "Head" .. name, head, yaw * 0.7, roll + 0.12 * down * sin(t * 9 + i * 2))
			extra(f, "Jaw" .. name, jaw, 0, 0)
		end
		o.roll += 0.05 * tug * saw * d
		o.chestY += 0.1 * tug * sin((t - PULL) * 17 - 0.6) * d
		o.pitch -= 0.08 * down - 0.1 * hit
		o.lift -= 0.02 * hit
	end,
	step = function(f: Now, dt: number)
		local t, rig, K, d = f.t, f.rig, f.K, f.dir
		local function teeth(name: string, k: number): Vector3
			return (rig:node(name) * CFrame.new(V3(0, -0.8, -3.1) * rig.scale * k)).Position
		end
		local home = rig.root :: CFrame
		local one, two = teeth(if d > 0 then "HeadBR" else "HeadBL", 0.95), teeth(if d > 0 then "HeadBL" else "HeadBR", 0.95)
		local top = teeth("HeadA", 1)
		local tug = one:Lerp(two, 0.5 + 0.2 * sin((t - PULL) * 17) * ease((t - PULL) / 0.2))
		if t < 0.42 then
			put(f, come(f, one, 0.42, 1), f.spin * A(-0.2, 0, 0))
		elseif t < YANK then
			put(f, one:Lerp(tug, ease((t - PULL + 0.06) / 0.16)):Lerp(top, ease((t - YANK + 0.1) / 0.1)), f.spin * A(0, 0, 0.12 * sin(t * 17)))
			for i, at in { 0.43, PULL, 1.05, 1.27 } do
				if once(f, "bite" .. i, at) then
					Sound.play("chomp", 1.05 - 0.08 * i, 0.8)
					sparks(f.at, f, 5, 14)
				end
			end
		elseif t < FALL then
			-- Подкинула выше голов. Над лбами оно подпрыгивает ещё раз и падает вперёд, на дорогу.
			if once(f, "yank", YANK) then
				Sound.play("bo_push", 1.3, 0.8)
				f.p, f.v = home:PointToObjectSpace(f.at), Vector3.zero
			end
			local bump = (one + two + top) / 3 + V3(0, 1.8 * K, 0)
			local rel = home:PointToObjectSpace(bump)
			local floor = Path.frame(Path.START_Z - (home * V3(0, 0, -15 * K)).Z, 0).Position.Y + Shell.R * f.big * 0.6
			local land = V3(1.5 * d * K, home:PointToObjectSpace(V3(home.X, floor, home.Z)).Y, -15 * K)
			local p
			if t < BONK then
				local u = (t - YANK) / (BONK - YANK)
				p = f.p:Lerp(rel, u) + V3(0, 4 * 7.5 * K * u * (1 - u), 0)
			else
				if f.v == Vector3.zero then
					f.v = rel
				end
				local u = (t - BONK) / (FALL - BONK)
				p = f.v:Lerp(land, u) + V3(0, 4 * 2.2 * K * u * (1 - u), 0)
			end
			put(f, home * p, f.spin * A(0.24, 0, 0.1))
			if once(f, "bonk", BONK) then
				Sound.play("snow_hit", 0.7, 1)
				Sound.play("hic", 1.1, 0.6)
				Fx.shake(1.2)
				Fx.burst(CFrame.new(bump), 12, { color = Color3.fromHex("FFE04A"), color2 = WHITE, size = 1.6 * K, life = 0.8, speed = 22, gravity = 20, tex = Art.star })
			end
		elseif once(f, "smash", FALL) then
			Shell.burst(f.shell, home.LookVector * f.s * 0.62, 1.8)
			sparks(f.at, f, 22, 34)
			puff(f.at, f, 12, 1.8, 24)
			Sound.play("crack", 0.6, 1)
			Sound.play("splat", 0.9, 0.9)
			Fx.shake(1.4)
		end
		if t >= FALL then
			f.at = home * V3(1.5 * d * K, (home:PointToObjectSpace(Path.frame(Path.START_Z - home.Z, 0).Position)).Y + 1, -14 * K)
			glow(f, CFrame.new(f.at - V3(0, 0.8, 0)), V3(7.5, 0.9, 6) * ease((t - FALL) / 0.12) * (1 - ease((t - FALL - 0.5) / 0.3)))
		end
		if once(f, "hiss", FALL + 0.5) then
			Sound.play("steam", 0.9, 0.7)
		end
	end,
}
-- Тараск: наступил. Лапе горячо, трясёт ею.
KIND.void_tarasque = {
	big = 1.3,
	time = 2.4, near = 13,
	shots = { { 0, V3(12, 6, -50), 22, 0.9 }, { 0.42, V3(13, 6.5, -49), 28, 0.7 }, { 0.8, V3(14, 9, -50), 33, 0.45 }, { 1.4, V3(13, 10, -51), 34, 0.42 }, { 2.3, V3(9, 11, -54), 36, 0.4 } },
	pose = function(f: Now, o: any, foot: any)
		local t, d = f.t, f.dir
		local up, down, shake = gate(t, 0, 0.32, 0.24, 0.08), kick(t, 0.42, 5), gate(t, 0.86, 2.1, 0.16, 0.3)
		-- Корпус уходит на другую сторону, пока лапа в воздухе.
		o.roll += (0.08 * up + 0.07 * shake) * d
		o.pitch += 0.1 * up - 0.17 * down + 0.05 * shake
		o.chestY -= 0.12 * up * d
		o.lift -= 0.05 * down
		o.head -= 0.4 * gate(t, 0.05, 0.72, 0.2, 0.14)
		o.look += 0.3 * d * gate(t, 0.05, 0.72, 0.2)
		-- Ой, горячо: уши назад, пасть настежь, смотрит на лапу и дует.
		o.ears -= 0.6 * gate(t, 0.6, 2, 0.1, 0.3)
		o.look += 0.42 * d * shake
		o.tilt += (0.16 * d + 0.05 * sin(t * 31)) * shake
		o.head -= 0.22 * shake
		o.jaw -= 0.55 * gate(t, 0.7, 1.25, 0.08) + 0.3 * gate(t, 1.3, 2, 0.1)
	end,
	step = function(f: Now, dt: number)
		local t, d, K, rig = f.t, f.dir, f.K, f.rig
		local home = rig.root :: CFrame
		local name = if d > 0 then "LegFR" else "LegFL"
		local paw = rig:node(name .. "3").Position
		local function spot(x: number, y: number, z: number): Vector3 -- высота от дороги
			local p = home * V3(x * d * K, 0, z * K)
			return V3(p.X, Path.frame(Path.START_Z - p.Z, 0).Position.Y + y * K, p.Z)
		end
		local rel = home:PointToObjectSpace(paw)
		if not f.did.from then
			f.did.from = true
			f.turn = CFrame.new(rel)
		end
		-- Занёс, впечатал, подержал, отдёрнул и трясёт у морды.
		local q = 0.35 * sin(t * 34)
		local goal = Born.track({
			{ 0, home * f.turn.Position }, { 0.24, spot(8.5, 13, -13) }, { 0.32, spot(8, 12.5, -15) }, { 0.42, spot(7.5, 2.2, -16) }, { 0.66, spot(7.5, 2, -16) },
			{ 0.9, spot(9, 9.5, -16) }, { 2, spot(9, 9, -16.5) }, { 2.3, spot(7, 3, -13) },
		}, t) + V3(0.9 * q * K, 0.7 * cos(t * 29) * K, 0) * gate(t, 0.86, 1.95, 0.12, 0.2)
		local tip = 0.7 * gate(t, 0.04, 0.34, 0.2, 0.08) + 1.0 * gate(t, 0.74, 2.05, 0.18, 0.25)
		f.hands = { [name] = { at = CFrame.new(goal) * home.Rotation * A(tip + 0.3 * q, 0, 0), k = gate(t, 0, 2.4, 0.12, 0.25), fist = 0, free = true } }
		if t < 0.42 then
			put(f, come(f, spot(7.5, 0, -18) + V3(0, Shell.R * f.big, 0), 0.36, 0), f.spin * A(-0.2, 0, 0))
		elseif once(f, "stamp", 0.42) then
			local ahead = home.LookVector * f.s * 0.62
			Shell.burst(f.shell, ahead, 2)
			sparks(f.at, f, 30, 44)
			puff(f.at, f, 16, 2.2, 30)
			Fx.burst(CFrame.new(f.at), 10, { color = WARM, color2 = HOT, size = 2.6 * K, life = 0.6, speed = 34, gravity = 60, glow = 1, tex = Art.glow })
			Sound.play("smash", 0.8, 0.9)
			Fx.shake(1.8)
		end
		if t > 0.42 then
			-- Раскалённое прилипло к подошве: между пальцами пляшет огонь, пока он трясёт лапой. Под конец гаснет.
			f.at = paw
			local sole = CFrame.new(paw) * home.Rotation * A(tip, 0, 0)
			blaze(f, sole * CFrame.new(0, 0.3 * K, -5.2 * K), 3.6 * K, ease((t - 0.42) / 0.1) * (1 - ease((t - 1.75) / 0.3)))
		end
		for i = 0, 4 do
			if once(f, "smoke" .. i, 0.95 + 0.2 * i) then
				puff(paw, f, 4, 1.3, 11)
			end
		end
		if once(f, "ow", 0.86) then
			Sound.play("steam", 1.2, 0.7)
			puff(paw, f, 8, 1.4, 12)
		end
		if once(f, "off", 1.8) then
			sparks(paw, f, 18, 26)
		end
	end,
}

function Fate.busy(): boolean
	return now ~= nil
end
-- Кадр, пока он отвечает: куда смотреть, сколько studs в высоту, сколько секунд идёт сцена, откуда смотреть и сколько её смотрят.
function Fate.focus(): (Vector3?, number, number, Vector3, number)
	local f = now
	if not f then
		return nil, 0, 0, Vector3.zero, 0
	end
	local keys, t = f.way.shots, f.t
	local i = 1
	while i < #keys - 1 and t > keys[i + 1][1] do
		i += 1
	end
	local a, b = keys[i], keys[i + 1]
	local u = ease((t - a[1]) / (b[1] - a[1]))
	local eye: Vector3, tall, mid = a[2]:Lerp(b[2], u), a[3] + (b[3] - a[3]) * u, a[4] + (b[4] - a[4]) * u
	local K = f.K
	local at = (Kit.nose(f.rig).Position - V3(0, 1.5 * K, 0)):Lerp(f.at, mid)
	return at, tall * K, t, Path.frame(Guard.d, Guard.x) * V3(eye.X * f.dir * K, eye.Y * K, eye.Z * K), min(f.way.time, 3.4)
end
-- Хранитель, который бежит следом: середина и рост. Для кадра, где он видит, что яйцо увели.
function Fate.watch(): (Vector3?, number)
	local rig = Guard.rig
	if not rig or not rig.root then
		return nil, 0
	end
	return rig.root.Position + V3(0, rig.height * 0.5, 0), rig.height
end
-- За сколько до середины хранителя он начинает: за миг хвата яйцо как раз доезжает до него.
function Fate.reach(rig: Rig.Rig): number
	local kind = KIND[rig.id] or KIND.dune_ammit
	return kind.near * rig.height / 30 + 24
end
function Fate.start(rig: Rig.Rig, shell: Shell.Shell, at: Vector3, turn: CFrame, v: Vector3)
	Fate.clear()
	local home = rig.root or CFrame.identity
	-- Морда против солнца чёрная: свой тёплый свет спереди, пока идёт сцена.
	local lamp = Instance.new("Part")
	lamp.Size, lamp.Transparency, lamp.Anchored, lamp.CanCollide, lamp.CanQuery, lamp.CanTouch = V3(0.2, 0.2, 0.2), 1, true, false, false, false
	local light = Instance.new("PointLight")
	light.Color, light.Range, light.Brightness, light.Shadows, light.Parent = WARM, 42, 0, false, lamp
	lamp.Parent = workspace
	now = { rig = rig, shell = shell, t = 0, p = at, v = v, turn = turn, dir = if home:PointToObjectSpace(at).X >= 0 then 1 else -1, K = rig.height / 30, did = {}, way = KIND[rig.id] or KIND.dune_ammit, at = at, spin = turn, s = v.Magnitude * 1.6, big = 1, lamp = lamp, was = home.Position, hop = Vector3.zero }
end
-- Пока яйцо в санях, хранитель его видит: удивился, что увели, следит за полётом с открытой пастью, злится на ловлю.
-- Нрав: насколько вскидывает голову, как быстро мотает ею, клонит вбок, работает хвостом и грудью.
local MOOD: { [string]: { number } } = {
	yeti_king = { 0.8, 11, 0.12, 0, 0.12 }, forest_leshy = { 0.6, 6, 0.3, 0, 0.05 }, crystal_dimetrodon = { 0.9, 14, 0.1, 0.6, 0 }, dune_ammit = { 1, 12, 0.18, 0.5, 0 },
	candy_kraken = { 0.7, 8, 0.26, 0, 0 }, inferno_dragon = { 1.1, 10, 0.12, 0.4, 0 }, toxic_hydra = { 0.8, 13, 0.2, 0.4, 0 }, void_tarasque = { 0.6, 9, 0.14, 0.7, 0 },
}
local seen: { mode: string, t: number, at: Vector3, left: number }? = nil
function Fate.see(mode: string, t: number, at: Vector3, left: number)
	seen = { mode = mode, t = t, at = at, left = left }
	-- Кракен тянет к яйцу щупальце. Кости встают на точку после его собственного шага.
	local rig = Guard.rig
	if mode == "air" and not now and rig and rig.id == "candy_kraken" and rig:has("TentBR3") then
		local K = rig.height / 30
		local s = if workspace.CurrentCamera.CFrame:PointToObjectSpace(at).X >= 0 then "L" else "R"
		local side = if s == "R" then 1 else -1
		local to = rig:node("Head") * V3(9 * side * K, (5 + 2.5 * sin(t * 6)) * K, (-13 - 2 * sin(t * 6 + 1)) * K)
		Kit.chain(rig, { "TentB" .. s, "TentB" .. s .. "2", "TentB" .. s .. "3" }, V3(0, -4.4, 0) * rig.scale, to, 0.85 * gate(t, 0.15, 1.5, 0.35, 0.25))
	end
end
-- Безрукие тоже пытаются достать яйцо, каждый по-своему. t: сколько оно в воздухе.
local TRY: { [string]: (Rig.Rig, any, any, number) -> () } = {
	crystal_dimetrodon = function(_, o, _, t) -- клацает раз, второй раз подпрыгивает выше
		snap(o, t, 0.62, 0.7)
		snap(o, t, 1.32, 1)
		o.lift += 0.06 * gate(t, 1.1, 1.3, 0.15, 0.15)
		o.tail += 0.6 * sin(t * 11) * ease(t / 0.3)
	end,
	dune_ammit = function(_, o, foot, t) -- встал на дыбы и гребёт лапами
		local rear = gate(t, 0.3, 1.35, 0.3, 0.22)
		o.pitch += 0.26 * rear
		o.lift += 0.05 * rear
		o.head -= 0.12 * rear
		for i, name in { "LegFL", "LegFR" } do
			local leg = foot[name]
			if leg then
				local paw = sin(t * 12 + i * pi)
				leg[1] += (0.95 + 0.4 * paw - leg[1]) * rear
				leg[2] += (-0.55 + 0.35 * paw - leg[2]) * rear
			end
		end
	end,
	void_tarasque = function(_, o, foot, t) -- привстал и грохнул обеими лапами: вдруг выпадет
		local up, down = gate(t, 0.25, 0.85, 0.35, 0.09), kick(t, 0.92, 4)
		o.pitch += 0.2 * up - 0.14 * down
		o.lift -= 0.04 * down
		o.ears -= 0.5 * up
		for _, name in { "LegFL", "LegFR" } do
			local leg = foot[name]
			if leg then
				leg[1] += (0.7 - leg[1]) * up
				leg[2] += (-0.45 - leg[2]) * up
			end
		end
	end,
	inferno_dragon = function(_, o, _, t) -- бьёт крыльями и вытягивает шею
		local high = gate(t, 0.2, 1.2, 0.3, 0.2)
		o.beat += 0.8 * high
		o.lift += 0.07 * high
		o.neck += 0.3 * high
		snap(o, t, 1.3, 0.9)
	end,
	toxic_hydra = function(rig, o, _, t) -- головы бросаются по очереди и мешают друг другу
		rig.anim.extra = rig.anim.extra or {}
		for i, name in { "BL", "BR", "A" } do
			local at = 0.5 + 0.36 * (i - 1)
			local wind, dart = gate(t, at - 0.3, at - 0.08, 0.18, 0.1), gate(t, at - 0.1, at + 0.12, 0.1, 0.22)
			local side = if name == "BL" then -1 elseif name == "BR" then 1 else 0
			rig.anim.extra["Neck" .. name] = { 0.42 * wind - 0.5 * dart, -0.3 * side * dart, 0 }
			rig.anim.extra["Head" .. name] = { 0.3 * wind + 0.2 * dart, 0, 0.3 * side * dart }
			rig.anim.extra["Jaw" .. name] = { -0.85 * gate(t, at - 0.28, at + 0.08, 0.18, 0.05), 0, 0 }
		end
	end,
}
-- Друг сел с яйцом, и хранитель снова во весь кадр: сцена на полторы секунды, у каждого своя.
-- steal: яйцо увели с дороги. foiled: друг поймал его, когда оно уже почти досталось хранителю.
type Act = (Rig.Rig, any, any, number) -> ()
local function add(rig: Rig.Rig, name: string, x: number, y: number?, z: number?)
	if rig:has(name) then
		rig.anim.extra = rig.anim.extra or {}
		rig.anim.extra[name] = { x, y or 0, z or 0 }
	end
end
-- Лапы: место в осях тела, кулак, вес. Хранитель бежит, поэтому берём стойку корпуса, а не груди.
local function paws(rig: Rig.Rig, l: Vector3, rr: Vector3, k: number, fist: number)
	local K = rig.height / 30
	local body = (rig.root :: CFrame).Rotation + rig:node("Chest").Position
	rig.anim.clasp = if k > 0.01 then {
		[-1] = { at = CFrame.new(body * (l * K)) * body.Rotation * A(0.6, 0, 0), free = true, k = k, fist = fist },
		[1] = { at = CFrame.new(body * (rr * K)) * body.Rotation * A(0.6, 0, 0), free = true, k = k, fist = fist },
	} else nil
end
local function step(foot: any, name: string, k: number, up: number, out: number)
	local leg = foot[name]
	if leg then
		leg[1] += (up - leg[1]) * k
		leg[2] += (out - leg[2]) * k
	end
end
local ACT: { [string]: { steal: Act, foiled: Act } } = {
	yeti_king = {
		steal = function(rig, o, _, t) -- схватился за голову и раскачивается: ограбили
			local on = gate(t, 0.12, 1.15, 0.26, 0.35)
			local rock = sin(t * 9)
			paws(rig, V3(-9.5 + rock, 14.5, -8), V3(9.5 + rock, 14.5, -8), 0.95 * on, 0.1)
			o.jaw -= 0.8 * on
			o.head += 0.24 * on
			o.tilt += 0.2 * on * rock
			o.roll += 0.06 * on * sin(t * 9 - 0.5)
			o.ears -= 0.7 * on
		end,
		foiled = function(rig, o, _, t) -- бьёт себя в грудь то левым, то правым, и ревёт в небо
			local on = gate(t, 0.1, 1.2, 0.22, 0.35)
			local b = sin(t * 19)
			paws(rig, V3(-5, 1.5, -10.5 - 5 * max(0, b)), V3(5, 1.5, -10.5 - 5 * max(0, -b)), 0.95 * on, 1)
			o.chest += 0.22 * on
			o.chestY += 0.16 * on * b
			o.neck += 0.3 * on
			o.head += 0.35 * on
			o.jaw -= 0.95 * on
			o.lift += 0.02 * on * abs(b)
		end,
	},
	forest_leshy = {
		steal = function(rig, o, _, t) -- ладонь козырьком, другая чешет крону: где гнездо?
			local on = gate(t, 0.12, 1.2, 0.26, 0.35)
			local pat = sin(t * 15)
			paws(rig, V3(-10, 14.5 + 1.6 * pat, -9), V3(4.5, 11.5, -14.5), 0.95 * on, 0.1)
			o.pitch -= 0.08 * on
			o.neck += 0.14 * on
			o.look += 0.45 * on * sin((t - 0.2) * 5.5)
			o.tilt += 0.12 * on * sin((t - 0.35) * 5.5)
			o.jaw -= 0.4 * on
		end,
		foiled = function(rig, o, _, t) -- закрыл лицо ладонью и медленно качает головой, вторая рука повисла
			local on = gate(t, 0.1, 1.3, 0.3, 0.4)
			paws(rig, V3(-1.5, 9.5, -11.5), V3(13, -7, -4), 0.95 * on, 0.05)
			o.neck -= 0.25 * on
			o.head -= 0.35 * on
			o.look += 0.24 * on * sin(t * 7)
			o.chest -= 0.1 * on
			o.lift -= 0.03 * on
		end,
	},
	crystal_dimetrodon = {
		steal = function(rig, o, foot, t) -- встал на задние, парус дыбом, по нему бежит дрожь
			local on = gate(t, 0.06, 1.1, 0.22, 0.4)
			for i, name in { "SailA", "SailB", "SailC" } do
				add(rig, name, 0.4 * on, 0, 0.24 * on * sin(t * 24 - i))
			end
			for i, name in { "LegFL", "LegFR" } do
				step(foot, name, on, 0.85 + 0.25 * sin(t * 13 + i * 2.4), -0.4)
			end
			o.pitch += 0.34 * on
			o.lift += 0.06 * on
			o.head -= 0.12 * on
			o.jaw -= 0.85 * on
			o.roll += 0.1 * on * sin(t * 8)
			o.tail += 0.9 * on * sin(t * 13)
		end,
		foiled = function(rig, o, _, t) -- клацает вслед раз, другой, третий, и каждый раз мимо
			for i = 0, 2 do
				local at = 0.3 + 0.38 * i
				local cut, dir = gate(t, at - 0.12, at + 0.02, 0.1, 0.16), if i % 2 == 0 then 1 else -1
				o.look += 0.7 * dir * cut
				o.chestY += 0.2 * dir * cut
				o.tilt += 0.3 * dir * cut
				o.neck -= 0.3 * cut
				o.lift += 0.05 * cut
				o.jaw -= 0.9 * gate(t, at - 0.2, at - 0.02, 0.12, 0.05)
			end
			for i, name in { "SailA", "SailB", "SailC" } do
				add(rig, name, -0.25 * gate(t, 0.1, 1.2, 0.2, 0.3), 0, 0.07 * sin(t * 12 - i))
			end
		end,
	},
	dune_ammit = {
		steal = function(rig, o, foot, t) -- вскинулся столбиком, как сурок, лапы поджал, вертит головой: где оно?
			local on = gate(t, 0.1, 1.2, 0.26, 0.35)
			for i, name in { "LegFL", "LegFR" } do
				step(foot, name, on, 0.95 + 0.08 * sin(t * 9 + i * 2), 0.1)
			end
			o.pitch += 0.4 * on
			o.lift += 0.05 * on
			o.ears += 0.8 * on
			o.head -= 0.24 * on
			o.look += 0.85 * on * sin((t - 0.2) * 7)
			o.tilt += 0.2 * on * cos((t - 0.2) * 7)
			o.jaw -= 0.15 * on
		end,
		foiled = function(rig, o, foot, t) -- топчется, как капризный пёс, и воет, запрокинув морду
			local on, howl = gate(t, 0.05, 0.75, 0.12, 0.2), gate(t, 0.7, 1.35, 0.22, 0.35)
			for i, name in { "LegFL", "LegFR" } do
				step(foot, name, on, 0.55 * max(0, sin(t * 21 + i * pi)), -0.2)
			end
			o.pitch -= 0.1 * on - 0.16 * howl
			o.head += -0.3 * on + 0.55 * howl
			o.neck += 0.5 * howl
			o.jaw -= 0.3 * on + 0.75 * howl
			o.ears -= 0.9 * max(on, howl)
			o.tail += 0.8 * on * sin(t * 18)
		end,
	},
	candy_kraken = {
		steal = function(rig, o, _, t) -- щупальца встали дугой над головой
			local on = gate(t, 0.1, 1.1, 0.28, 0.4)
			for i, name in { "TentBL", "TentBR" } do
				local s = i * 2 - 3
				add(rig, name, 0.9 * on, 0, 0.5 * s * on)
				add(rig, name .. "2", 0.6 * on, 0, 0.25 * sin(t * 13 + i) * on)
				add(rig, name .. "3", 0.7 * on, 0, 0.3 * sin(t * 13 - 0.6 + i) * on)
			end
			o.lift += 0.06 * on
			o.jaw -= 0.8 * on
			o.head += 0.2 * on
		end,
		foiled = function(rig, o, _, t) -- лупит щупальцами по дороге: левым, правым, обоими
			for i, name in { "TentBL", "TentBR" } do
				local raise, slam = 0, 0
				for _, at in { 0.24 + 0.3 * i, 1.2 } do
					raise += gate(t, at - 0.24, at - 0.07, 0.17, 0.06)
					slam += gate(t, at - 0.05, at + 0.05, 0.05, 0.2)
				end
				add(rig, name, 1.1 * raise - 0.5 * slam, 0, 0)
				add(rig, name .. "2", 0.7 * raise - 0.3 * slam, 0, 0)
				add(rig, name .. "3", 0.8 * raise - 0.5 * slam, 0, 0)
				o.lift += 0.04 * slam
				o.tilt += 0.12 * slam * (i * 2 - 3)
			end
			o.head -= 0.2 * gate(t, 0.1, 1.2, 0.2, 0.3)
			o.jaw -= 0.5 * gate(t, 0.1, 1.3, 0.2, 0.3)
		end,
	},
	inferno_dragon = {
		steal = function(_, o, _, t) -- распахнул крылья на всю дорогу и повис на них
			local on = gate(t, 0.08, 0.95, 0.2, 0.4)
			o.beat += (0.75 + 0.12 * sin(t * 26) - o.beat) * on
			o.lift += 0.12 * on
			o.pitch += 0.2 * on
			o.neck += 0.35 * on
			o.head -= 0.12 * on
			o.jaw -= 0.5 * on
			o.tail += 0.4 * on * sin(t * 7)
		end,
		foiled = function(_, o, _, t) -- втянул воздух и выдохнул столб огня в небо
			local draw, fire = gate(t, 0.05, 0.42, 0.3, 0.12), gate(t, 0.5, 1.2, 0.09, 0.35)
			o.neck += -0.3 * draw + 0.7 * fire
			o.head += -0.15 * draw + 0.6 * fire
			o.chest += 0.24 * draw - 0.12 * fire
			o.jaw -= 0.95 * fire
			o.pitch += 0.1 * fire
			o.beat -= 0.5 * fire
		end,
	},
	toxic_hydra = {
		steal = function(rig, o, _, t) -- боковые головы уставились на среднюю: это ты проспала
			local on = gate(t, 0.12, 1.3, 0.2, 0.3)
			for i, name in { "BL", "BR" } do
				local s = i * 2 - 3
				add(rig, "Neck" .. name, 0.3 * on, -0.3 * s * on, 0.24 * s * on)
				add(rig, "Head" .. name, -0.1 * on + 0.1 * on * sin(t * 17 + i), 0.95 * s * on, 0.25 * s * on)
				add(rig, "Jaw" .. name, -0.5 * on * max(0, sin(t * 17 + i * 2)), 0, 0)
			end
			local shy = gate(t, 0.45, 1.3, 0.25, 0.3)
			add(rig, "NeckA", -0.75 * shy, 0, 0.08 * shy * sin(t * 9))
			add(rig, "HeadA", -0.5 * shy, 0.3 * shy * sin(t * 9), 0)
			o.lift -= 0.03 * shy
		end,
		foiled = function(rig, o, _, t) -- перессорились: средняя цапнула левую, правая орёт на обеих
			local bite, yell = gate(t, 0.35, 0.62, 0.14, 0.25), gate(t, 0.5, 1.3, 0.2, 0.35)
			add(rig, "NeckA", 0.1 * bite, 0.6 * bite, 0.35 * bite)
			add(rig, "HeadA", -0.25 * bite, 0.8 * bite, 0.3 * bite)
			add(rig, "JawA", -0.9 * gate(t, 0.15, 0.4, 0.15, 0.05), 0, 0)
			add(rig, "NeckBL", 0.4 * bite, -0.6 * bite, 0.4 * bite)
			add(rig, "HeadBL", 0.5 * bite, 0, 0.3 * sin(t * 26) * bite)
			add(rig, "NeckBR", 0.6 * yell, 0.1 * yell, -0.2 * yell)
			add(rig, "HeadBR", 0.1 * yell, 0.7 * yell, 0.14 * yell * sin(t * 24))
			add(rig, "JawBR", -0.8 * yell, 0, 0)
			o.roll += 0.06 * bite
		end,
	},
	void_tarasque = {
		steal = function(rig, o, foot, t) -- медленно, всей тушей, встал на дыбы, завис и рухнул на дорогу
			local up, down = gate(t, 0.1, 0.78, 0.5, 0.12), kick(t, 0.9, 5)
			for i, name in { "LegFL", "LegFR" } do
				step(foot, name, up, 0.8 + 0.1 * sin(t * 7 + i * 2), -0.5)
			end
			o.pitch += 0.36 * up - 0.16 * down
			o.lift += 0.05 * up - 0.05 * down
			o.head -= 0.1 * up
			o.neck -= 0.14 * down
			o.ears -= 0.6 * up
			o.jaw -= 0.4 * up + 0.8 * gate(t, 0.95, 1.3, 0.1, 0.3)
			for i, name in { "Tail", "Tail2", "Tail3" } do
				add(rig, name, 0.34 * gate(t, 0.2 + 0.07 * i, 1.1, 0.35, 0.4), 0, 0)
			end
		end,
		foiled = function(rig, o, foot, t) -- топает по очереди, каждый раз сильнее, земля подпрыгивает
			for i, name in { "LegFL", "LegFR", "LegFL" } do
				local at = 0.32 + 0.4 * (i - 1)
				local up, down = gate(t, at - 0.26, at - 0.07, 0.2, 0.07), kick(t, at, 7)
				step(foot, name, up, 0.5 + 0.12 * i, -0.35)
				o.pitch += (0.05 + 0.02 * i) * up - (0.08 + 0.03 * i) * down
				o.roll += (if i % 2 == 1 then 0.08 else -0.08) * up
				o.lift -= 0.02 * i * down
			end
			o.jaw -= 0.6 * gate(t, 0.9, 1.3, 0.2, 0.3)
			o.head -= 0.2 * gate(t, 0.1, 1, 0.2, 0.3)
		end,
	},
}
-- Что при этом слышно и летит: время, звук, высота и громкость, куда дым или искры.
local BEATS: { [string]: { steal: { any }, foiled: { any } } } = {
	yeti_king = { steal = { { 0.15, "yeti_king.effort", 1, 0.5 } }, foiled = { { 0.25, "land", 0.8, 0.5 }, { 0.42, "land", 0.85, 0.5 }, { 0.58, "land", 0.8, 0.5 }, { 0.75, "land", 0.85, 0.5 } } },
	forest_leshy = { steal = { { 0.35, "lane", 0.7, 0.5 }, { 0.75, "lane", 0.75, 0.5 } }, foiled = { { 0.3, "snow_hit", 0.6, 0.4 } } },
	crystal_dimetrodon = { steal = { { 0.1, "steam", 1.5, 0.3 } }, foiled = { { 0.3, "chomp", 1.2, 0.6 }, { 0.68, "chomp", 1.25, 0.6 }, { 1.06, "chomp", 1.3, 0.6 } } },
	dune_ammit = { steal = { { 0.2, "near", 0.7, 0.3 } }, foiled = { { 0.75, "dune_ammit.pain", 1, 0.6 } } },
	candy_kraken = { steal = { { 0.2, "land", 0.9, 0.4 } }, foiled = { { 0.54, "smash", 0.9, 0.5, "TentBL3" }, { 0.84, "smash", 0.95, 0.5, "TentBR3" }, { 1.2, "smash", 0.8, 0.7, "TentBL3" } } },
	inferno_dragon = { steal = { { 0.1, "snow_throw", 0.5, 0.7 } }, foiled = { { 0.5, "steam", 0.6, 0.9, "fire" }, { 0.62, "", 1, 0, "fire" }, { 0.74, "", 1, 0, "fire" }, { 0.86, "", 1, 0, "fire" }, { 0.98, "", 1, 0, "fire" } } },
	toxic_hydra = { steal = { { 0.25, "toxic_hydra.effort", 1, 0.5 } }, foiled = { { 0.4, "chomp", 1, 0.7 }, { 0.6, "toxic_hydra.pain", 1, 0.6 } } },
	void_tarasque = { steal = { { 0.2, "steam", 0.7, 0.3 }, { 0.9, "smash", 0.7, 0.75, "LegFL3" }, { 0.9, "", 1, 0, "LegFR3" } }, foiled = { { 0.32, "smash", 0.8, 0.4, "LegFL3" }, { 0.72, "smash", 0.75, 0.55, "LegFR3" }, { 1.12, "smash", 0.7, 0.75, "LegFL3" } } },
}
local last, acting, heard = "", false, 0
local WAIT = 0.3
local function act(rig: Rig.Rig, o: any, foot: any, e: any)
	if e.mode ~= "hold" then
		last, heard = e.mode, 0
	end
	local kind = if last == "grab" then "steal" else "foiled"
	if e.mode ~= "hold" or e.t > 1.95 or not ACT[rig.id] or last ~= "grab" and last ~= "catch" then
		if acting then
			acting, rig.anim.extra, rig.anim.clasp = false, nil, nil
		end
		return
	end
	acting, rig.anim.extra = true, nil;
	(ACT[rig.id] :: any)[kind](rig, o, foot, e.t - WAIT) -- пока сюда поворачивается камера
	local K = rig.height / 30
	for i, b in (BEATS[rig.id] :: any)[kind] do
		if i > heard and e.t - WAIT >= b[1] then
			heard = i
			if b[2] ~= "" then
				Sound.play(b[2], b[3], b[4])
			end
			if b[5] == "fire" then
				local nose = Kit.nose(rig)
				Fx.burst(nose, 12, { color = WARM, color2 = HOT, size = 3.4 * K, life = 0.55, speed = 60 * K, spread = 12, glow = 1, tex = Art.ember })
				Fx.burst(nose, 5, { color = WHITE, color2 = Color3.fromHex("8A7F78"), size = 3 * K, life = 0.8, speed = 34 * K, spread = 16, smoke = true, gravity = -10 })
			elseif b[5] and rig:has(b[5]) then
				local at = rig:node(b[5]).Position
				local floor = Path.frame(Path.START_Z - at.Z, 0).Position.Y
				Fx.burst(CFrame.new(at.X, floor + 0.5, at.Z), 14, { color = WHITE, color2 = Color3.fromHex("FFE9D2"), size = 2.4 * K, life = 0.6, speed = 30 * K, smoke = true, gravity = -6 })
				Fx.shake(0.5)
			end
		end
	end
end
local tried = false
-- У кого есть руки, тот тянется за яйцом лапой, а когда его поймали, сжимает пустой кулак.
local ARMED = { yeti_king = true, forest_leshy = true }
local reaching, paw = false, 1
local function grope(rig: Rig.Rig, e: any)
	local k = if e.mode == "air" then ease((e.t - 0.12) / 0.45) elseif e.mode == "catch" then 1 - ease((e.t - 0.1) / 0.45) else 0
	if not ARMED[rig.id] or k <= 0 then
		if reaching then
			reaching, rig.anim.clasp = false, nil
		end
		return
	end
	local K = rig.height / 30
	-- Оси корпуса, а не груди: на бегу грудь наклонена, и «вверх» у неё смотрит в дорогу.
	local body = (rig.root :: CFrame).Rotation + rig:node("Chest").Position
	local p = body:PointToObjectSpace(e.at)
	if not reaching then
		-- Лапой, которую в кадре не закрывает друг. Меряем от груди хранителя, а не от середины кадра: яйцо стартует почти посередине, и при 60 к/с тянулась другая лапа.
		paw = if workspace.CurrentCamera.CFrame.RightVector:Dot(e.at - rig:node("Chest").Position) >= 0 then -1 else 1
	end
	local side = paw
	-- Не прямая рука: ладонь идёт за яйцом, сколько хватает, и хватает воздух.
	local to = V3(14 * side * K, clamp(p.Y, 11 * K, 16 * K) + 0.9 * K * sin(e.t * 9), -17 * K - 1.6 * K * sin(e.t * 7)) -- плечо в (10, 7, -7), вся рука 24
	local fist = if e.mode == "catch" then ease(e.t / 0.1) else 0.15 + 0.2 * sin(e.t * 8)
	reaching = true
	rig.anim.clasp = { [side] = { at = CFrame.new(body * to) * body.Rotation * A(0.6, 0, 0), free = true, k = 0.92 * k, fist = fist } }
end
local function mind(rig: Rig.Rig, o: any, foot: any)
	local e = seen
	local home = rig.root
	if not e or not home then
		return
	end
	local m = MOOD[rig.id] or MOOD.dune_ammit
	local p = home:PointToObjectSpace(e.at)
	local side = clamp(math.atan2(-p.X, -p.Z), -0.6, 0.6)
	local t = e.t
	grope(rig, e)
	act(rig, o, foot, e)
	local try = TRY[rig.id]
	if try and e.mode == "air" then
		tried = true
		try(rig, o, foot, t)
	elseif tried then
		tried, rig.anim.extra = false, nil
	end
	if e.mode == "grab" then
		-- Отпрянул, потом рывком вперёд.
		local back, lunge = gate(t, 0.18, 0.55, 0.16, 0.2), gate(t, 0.6, 1.3, 0.14, 0.35)
		o.neck += (0.22 * back - 0.16 * lunge) * m[1]
		o.head += (0.3 * back - 0.12 * lunge) * m[1]
		o.jaw -= 0.35 * back + 0.75 * lunge
		o.look += side * 0.6 * max(back, lunge)
		o.tilt += m[3] * back
		o.tail += m[4] * lunge
		o.chest += m[5] * back
		o.pitch -= 0.05 * lunge
	elseif e.mode == "air" then
		-- Глаза и нос за яйцом, пасть открывается по мере того, как оно падает.
		local on = ease(t / 0.25)
		local up = clamp(math.atan2(p.Y - rig.height * 0.6, math.abs(p.Z)), -0.3, 0.5)
		o.look += side * on
		o.head += (up + 0.12) * on * m[1]
		o.pitch -= 0.06 * on -- подался за ним всем телом
		o.neck += (0.1 + 0.14 * gate(t, 0.3, 1.2, 0.3, 0.3)) * on
		o.jaw -= (0.25 + 0.55 * clamp(1 - e.left / 0.9, 0, 1)) * on
		o.tilt += m[3] * on * sin(t * 5)
	elseif e.mode == "catch" then
		-- Не вышло: клацнул впустую, замотал головой, рявкнул.
		local snapAt, no, roar = gate(t, 0, 0.12, 0.05, 0.1), gate(t, 0.2, 0.85, 0.12, 0.2), gate(t, 0.85, 1.4, 0.15, 0.4)
		o.jaw += 0.5 * snapAt - 0.7 * roar
		o.head += (-0.24 * no + 0.2 * roar) * m[1]
		o.look += 0.3 * no * sin((t - 0.2) * m[2])
		o.tilt += m[3] * no * sin((t - 0.26) * m[2])
		o.tail += m[4] * max(no, roar) * sin(t * m[2])
		o.chest += m[5] * roar
	end
end
function Fate.pose(rig: Rig.Rig, o: any, foot: any)
	local f = now
	if not f then
		mind(rig, o, foot)
	end
	if f and f.rig == rig then
		-- Рык и замах гаснут: он занят яйцом.
		local busy = gate(f.t, 0, f.way.time - 0.35, 0.15, 0.3)
		rig.anim.busy = busy
		for _, name in { "head", "neck", "jaw", "look", "tilt" } do
			o[name] *= 1 - 0.85 * busy
		end
		f.way.pose(f, o, foot)
		-- Лапы и руки. Guard каждый шаг стирает clasp, поэтому ставим здесь. Точки посчитаны в прошлом шаге, хранитель с тех пор уехал вперёд.
		if f.hands then
			local out = {}
			for key, h in f.hands do
				out[key] = { at = h.at + f.hop, k = h.k, fist = h.fist, free = true }
			end
			rig.anim.clasp = out
		end
	end
end
-- Кончилось: вернёт true.
function Fate.step(dt: number): boolean
	local f = now
	if not f then
		return true
	elseif not f.rig.model.Parent then
		Fate.clear()
		return true
	end
	f.t += dt
	f.big = 1 + (f.way.big or 1.9) * ease(f.t / 0.55) -- яйцо улетает от камеры к великану и на экране почти не уменьшается, иначе с телефона его не видно
	local at = (f.rig.root :: CFrame).Position
	f.hop, f.was, f.hands = at - f.was, at, nil
	f.way.step(f, dt)
	if f.lamp then
		f.lamp.CFrame = Kit.nose(f.rig) * CFrame.new(5 * f.dir * f.K, 7 * f.K, -11 * f.K);
		(f.lamp:FindFirstChildOfClass("PointLight") :: PointLight).Brightness = 1.6 * gate(f.t, 0, f.way.time - 0.3, 0.3, 0.3)
	end
	if f.t >= f.way.time then
		Fate.clear()
		return true
	end
	return false
end
function Fate.clear()
	seen = nil
	local f = now
	if f then
		now = nil
		if f.lamp then
			f.lamp:Destroy()
		end
		if f.beam then
			f.beam:Destroy()
			f.beam = nil
		end
		if f.lump then
			f.lump:Destroy()
		end
		if f.nest then
			f.nest:Destroy()
		end
		f.rig.anim.extra, f.rig.anim.busy, f.rig.anim.clasp = nil, nil, nil
	end
end

return Fate
