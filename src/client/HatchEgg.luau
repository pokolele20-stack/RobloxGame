--!strict
-- Яйцо в сцене вылупления: удары, трещины, пробоины, зверь внутри, пауза, взрыв скорлупы и чаша. Описание: docs/hatch.md.
-- Яйцо с первого кадра стоит из настоящих кусков скорлупы (модели shell_*, режет tools/sculpt/shells.py): удар снимает куски, а в конце разлетаются те же самые, подмены нет.
local ContentProvider = game:GetService("ContentProvider")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local PetData = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("PetData"))
local Rig = require(script.Parent.Rig)
local Fx = require(script.Parent.Fx)
local Sound = require(script.Parent.Sound)
local Art = require(script.Parent.Art)
local Shells = require(script.Parent.Shells)
local Eye = require(script.Parent.HatchEye)
local HatchWorld = require(script.Parent.HatchWorld)

local Egg = {}
local MODELS: any = ReplicatedStorage:WaitForChild("Models")
local V3, CF, A, rnd = Vector3.new, CFrame.new, CFrame.Angles, math.random
local clamp, sin, cos, pi, exp, max, min, abs = math.clamp, math.sin, math.cos, math.pi, math.exp, math.max, math.min, math.abs
local WHITE, BLACK = Color3.new(1, 1, 1), Color3.new()
local HIDE = CF(0, -500, 0)
local TALL = 7 -- рост яйца на сцене вместе с украшением
local BASE = 0.7 -- дно яйца над помостом: оно лежит в гнезде
local EYE = 0.3 -- с какой стороны стоит камера у яйца (HatchCam)
local MID = 2.3 -- середина скорлупы в мерках лепки

-- Что происходит на каждом ударе и до какой степени разбита скорлупа (Shells.levels), по числу нужных ударов.
-- tap пробный стук, chip отлетел кусок, light из дыры бьёт свет, answer зверь толкает изнутри, breath зверь дышит и раздувает скорлупу, rock яйцо шатается и сдвигает гнездо, last трещины по всему яйцу и тишина.
local PLAN: { [number]: { { any } } } = {
	[3] = { { 1, "tap" }, { 3, "chip" }, { 6, "last" } },
	[4] = { { 1, "tap" }, { 2, "chip" }, { 5, "rock" }, { 6, "last" } },
	[5] = { { 1, "tap" }, { 2, "chip" }, { 4, "answer" }, { 5, "rock" }, { 6, "last" } },
	[6] = { { 1, "tap" }, { 2, "chip" }, { 3, "light" }, { 4, "answer" }, { 5, "rock" }, { 6, "last" } },
	[7] = { { 1, "tap" }, { 2, "chip" }, { 3, "light" }, { 4, "answer" }, { 4, "breath" }, { 5, "rock" }, { 6, "last" } },
}

-- Из чего яйцо: crumb цвета крошки, glow светится ли она, dust цвет пыли, tex и spark чем сыплет, swing и squash во сколько раз мягче качается и мнётся, fall тяжесть, inner цвет нутра,
-- eye: насколько глаз ближе к дыре (у шишки его закрывает чешуя соседей),
-- cools: во что остывает светящийся слой под камнями, пока яйцо бьют (от удара он снова раскаляется),
-- hit и chip звуки удара и скола { имя, высота, громкость }, drip чем сыплет сверху при каждом ударе.
type Stuff = { crumb: { string }, glow: boolean?, dust: string, tex: string, spark: { string }, swing: number, squash: number, fall: number, inner: string, hit: { { any } }, chip: { { any } }, drip: boolean?, cools: string?, eye: number? }
local STUFF: { [string]: Stuff } = {
	egg_snow = { crumb = { "FFFFFF", "CBE4FF", "7CCBFF" }, dust = "FFFFFF", tex = "flake", spark = { "FFFFFF", "9FE8FF" }, swing = 1, squash = 0.8, fall = 1, inner = "17356E", hit = { { "crack", 1.25, 0.9 }, { "step", 1.3, 0.8 } }, chip = { { "smash", 1.7, 0.6 }, { "coin", 0.62, 0.25 } }, drip = true },
	egg_pine = { crumb = { "7A4A2C", "C07F3E", "63C23F" }, dust = "E7D3A6", tex = "leaf", spark = { "BDEB55", "FFC23A" }, swing = 1.25, squash = 1, fall = 0.9, inner = "5A2C10", eye = 0.38, hit = { { "land", 1.9, 0.8 }, { "crack", 0.85, 0.7 } }, chip = { { "crash", 1.5, 0.5 }, { "crack", 0.7, 1 } }, drip = true },
	egg_crystal = { crumb = { "8F63F2", "F58CFF", "C9B0FF" }, glow = true, dust = "E3CCFF", tex = "shard", spark = { "FFFFFF", "FF9DF2" }, swing = 0.7, squash = 0.35, fall = 1.1, inner = "2A1266", hit = { { "coin", 0.55, 0.45 }, { "crack", 1.5, 0.8 } }, chip = { { "smash", 1.9, 0.8 }, { "coin", 0.8, 0.4 } } },
	egg_desert = { crumb = { "FFC53A", "E28A1C", "EBC36E" }, dust = "FFD79A", tex = "glow", spark = { "FFE9A8", "FF9D4D" }, swing = 0.85, squash = 0.5, fall = 1.15, inner = "4A2410", hit = { { "land", 1.5, 0.8 }, { "click", 0.6, 1 } }, chip = { { "smash", 1.15, 0.7 }, { "land", 1.2, 0.6 } }, drip = true },
	egg_candy = { crumb = { "FF6DB4", "25BDB4", "FFC53A", "F03F58" }, dust = "FFE3F2", tex = "sprinkle", spark = { "FFF1D2", "FF6FB5" }, swing = 1.15, squash = 1.35, fall = 0.9, inner = "5E1030", hit = { { "crack", 1.6, 0.9 }, { "jump", 1.7, 0.25 } }, chip = { { "smash", 1.6, 0.55 }, { "crack", 1.1, 1 } } },
	egg_lava = { crumb = { "3B2A44", "66496A", "FF7A2A" }, glow = true, dust = "4A3038", tex = "ember", spark = { "FFF0A0", "FF5A1F" }, swing = 0.75, squash = 0.5, fall = 1.2, inner = "7A1E08", cools = "F0440C", hit = { { "land", 0.95, 0.9 }, { "crack", 0.65, 0.9 } }, chip = { { "crash", 1.1, 0.6 }, { "boost", 1.7, 0.25 } } },
	egg_shroom = { crumb = { "25BDB4", "C9B0FF", "FFF1D2" }, dust = "BFF5E6", tex = "bubble", spark = { "9DFFE6", "36F2C0" }, swing = 1.3, squash = 1.8, fall = 0.75, inner = "0C3440", hit = { { "feed", 0.8, 0.6 }, { "land", 1.6, 0.6 } }, chip = { { "feed", 0.55, 0.9 }, { "smash", 1.35, 0.4 } }, drip = true },
	egg_space = { crumb = { "4C3DBE", "FFC53A", "FF86F2" }, glow = true, dust = "B9A2FF", tex = "star", spark = { "FFFFFF", "FF9DF2" }, swing = 1.1, squash = 0.4, fall = 0.45, inner = "1A1050", hit = { { "coin", 0.38, 0.6 }, { "land", 1.3, 0.5 } }, chip = { { "coin", 0.5, 0.6 }, { "smash", 1.45, 0.6 } } },
	egg_yeti = { crumb = { "F6FBFF", "CBE4FF", "2B3C94" }, dust = "FFFFFF", tex = "flake", spark = { "FFFFFF", "84F6F6" }, swing = 1.1, squash = 1.3, fall = 1, inner = "14285E", hit = { { "land", 1.35, 0.8 }, { "crack", 1.05, 0.7 } }, chip = { { "smash", 1.4, 0.6 }, { "roar", 1.9, 0.12 } }, drip = true },
}

local function soft(u: number): number
	u = clamp(u, 0, 1)
	return u * u * (3 - 2 * u)
end
local function hex(c: string): Color3
	return Color3.fromHex(c)
end
local function play(list: { { any } }, pitch: number, loud: number)
	for _, s in list do
		Sound.play(s[1], s[2] * pitch * (0.96 + rnd() * 0.08), s[3] * loud)
	end
end

---------------------------------------------------------------------------
-- Сборка
---------------------------------------------------------------------------
-- Куски качаются заранее: Loading берёт их последними, а сцена просит ещё раз своё яйцо.
local asked: { [string]: boolean } = {}
function Egg.fetch(egg: string)
	local id = "shell_" .. string.sub(egg, 5)
	local source = MODELS:FindFirstChild(id)
	if source and not asked[id] then
		asked[id] = true
		task.spawn(function()
			pcall(function()
				ContentProvider:PreloadAsync({ source, MODELS:FindFirstChild("hatch_eye") })
			end)
		end)
	end
end

function Egg.new(e: any)
	Egg.fetch(e.r.egg)
	local id = "shell_" .. string.sub(e.r.egg, 5)
	local source = MODELS:WaitForChild(id)
	local plan = Shells[e.r.egg]
	local way = e.r.way or rnd(1, #plan.ways)
	local k = TALL / (source:GetAttribute("Size") :: Vector3).Y
	local stuff = STUFF[e.r.egg]
	local color = hex("FFD27A")
	local n: any = {
		k = k, way = plan.ways[way], stuff = stuff, level = 0, pieces = {}, index = {}, webs = {}, chunks = {}, embers = {}, bursts = {}, holes = {}, cues = {}, mid = V3(0, MID * k, 0),
		lean = Vector3.zero, leanV = Vector3.zero, squash = 0, squashV = 0, hop = 0, hopV = 0, lid = 0, lidV = 0, slide = Vector3.zero, slideTo = Vector3.zero, crook = 0, crookTo = 0,
		hits = 0, wait = 0.35, roll = 0, rollV = 0, rollTo = 0, slit = 0, main = hex(e.egg.shell), spot = hex(e.egg.spot), inner = hex(stuff.inner), heat = 0, flare = 0, color = color, tilt = 0, lying = 0, damp = 1, sized = 9, yaw = 0, yawV = 0, yawTo = 0,
	}
	n.turn = -n.way.turn - EYE
	-- Первый удар может прийти раньше первого кадра.
	n.at, n.grow, n.clock = CF(0, BASE, 0) * A(0, n.turn, 0), Vector3.one, 0
	local low: { [string]: boolean } = {}
	for _, name in plan.low do
		low[name] = true
	end
	local model = Instance.new("Model")
	model.Name = id
	for _, p in source:GetChildren() do
		local node: string?, slot: string? = string.match(p.Name, "^(%w-)__(%w+)")
		if not p:IsA("BasePart") or not node then
			continue
		end
		local web, level = string.match(node, "^V(%d)L(%d)$")
		if web and tonumber(web) ~= way then
			continue
		end
		local q = p:Clone()
		local at = p.Position * k
		q.Size *= k
		if web then
			-- Трещины ждут своего удара вне мира.
			q.CastShadow = false
			q.Material = if slot == "Dark" then Enum.Material.SmoothPlastic else Enum.Material.Neon
			q.Color = if slot == "Dark" then n.main:Lerp(BLACK, 0.84) else WHITE
			local l = tonumber(level) :: number
			n.webs[l] = n.webs[l] or {}
			table.insert(n.webs[l], { part = q, at = at, size = q.Size, slot = slot })
			continue
		end
		if node == "Core" then
			q.CastShadow, q.Material, q.Color = false, Enum.Material.SmoothPlastic, n.inner
			n.core = { part = q, at = at, size = q.Size }
			q.Parent = model
			continue
		end
		local piece = n.index[node]
		if not piece then
			piece = { id = node, parts = {}, low = low[node] == true, mid = at, x = 0, v = 0, big = 0 }
			n.index[node] = piece
			table.insert(n.pieces, piece)
		end
		if slot == "Skin" or #piece.parts == 0 then
			piece.mid, piece.big = at, q.Size.Magnitude
			-- Высокий кусок в чаше закрыл бы зверя.
			piece.low = piece.low and p.Position.Y + p.Size.Y / 2 < 3.7
		end
		q.CastShadow = slot == "Skin"
		table.insert(piece.parts, { part = q, at = at, size = q.Size })
		if stuff.cools and slot ~= "Skin" then
			table.insert(n.embers, { part = q, color = q.Color })
		end
		q.Parent = model
	end
	for _, piece in n.pieces do
		local out = piece.mid - n.mid
		piece.out = if piece.id == "Ring" or piece.id == "Cap" then V3(0, 1, 0) else out.Unit
		piece.side = V3(rnd() - 0.5, rnd() - 0.5, rnd() - 0.5).Unit
	end
	for _, piece in n.pieces do
		piece.now = n.at * CF(piece.mid)
	end
	model.Parent = e.props
	n.model = model
	n.home = e.stage
	e.n, e.shell = n, nil
	e.nest = e:prop("nest", 3, CF())
	e.light = e:glow(V3(0, BASE + 2.6, 0), WHITE, 22, 0)
	n.orb = e:orb("glow", color, 0.1)
	n.halo = n.orb:FindFirstChildWhichIsA("ImageLabel", true)
	n.rays = {}
	for i = 1, 2 do
		n.rays[i] = HatchWorld.shaft(e, color, e.props)
	end
	n.eye = Eye.new(e, 0.7, stuff.eye)
	n.arm = Eye.arm(e, 0.95)
	n.arm.hold = 0.6
	-- Зверь до раскрытия спрятан, а размер уже тот, с которым он вырвется из скорлупы.
	local size = e.rig.size
	e.cub = min(5 / size.Y, 4 / size.X, 4.6 / size.Z, 6.2 / e.tall)
	local nose = 0.5
	local ground = e.rig.ground and e.rig.ground.low
	for _, p in ground and (ground.Head or ground.Head1) or {} do
		nose = max(nose, -p[3] * e.rig.scale * e.cub)
	end
	local more = clamp(1.2 / nose, 1, 1.2)
	e.cub *= if more > 1.02 then more else 1
	e:scale(e.cub)
	e.rig:place(HIDE)
end

---------------------------------------------------------------------------
-- Куски: летят, стукаются о помост, ложатся плашмя, потом тают
---------------------------------------------------------------------------
local function chunk(e: any, piece: any, v: Vector3, spin: number, life: number)
	local n = e.n
	piece.gone = true
	local mid = piece.now.Position
	local out = n.at:VectorToWorldSpace(piece.out)
	local at = CFrame.lookAt(mid, mid - out, V3(0.01, 1, 0.02))
	local parts = {}
	local thin = 0.4
	for i, p in piece.parts do
		parts[i] = { p.part, at:ToObjectSpace(piece.now * CF((p.at - piece.mid) * n.grow)) }
		p.part.CastShadow = false
	end
	local cap = piece.id == "Cap" or piece.id == "Ring"
	if cap then
		thin = 0.7
	end
	local one = { parts = parts, at = at, v = v, spin = V3(rnd() * 2 - 1, rnd() * 2 - 1, (rnd() * 2 - 1) * 0.7).Unit * spin, t = 0, life = life, rest = 0, thin = thin, cap = cap, fall = 62 * n.stuff.fall ^ 0.5 }
	table.insert(n.chunks, one)
	if piece.id == "Cap" then
		n.cap = one -- появления сами решают, в какую сторону улетит макушка: e.n.cap.v
	end
end
local function tumble(e: any, dt: number)
	local n = e.n
	for i = #n.chunks, 1, -1 do
		local s = n.chunks[i]
		s.t += dt
		if s.t > s.life + 0.5 then
			for _, one in s.parts do
				one[1]:Destroy()
			end
			table.remove(n.chunks, i)
			continue
		end
		if s.rest < 1 then
			s.v -= V3(0, s.fall * dt, 0)
			local p = e:veer(s.at.Position + s.v * dt, dt)
			local turn = s.at.Rotation
			local inside = p.X * p.X + p.Z * p.Z < e.R * e.R
			local floor = if inside then s.thin else s.thin - 0.72
			if p.Y < floor + 0.2 and s.v.Y < 0 and not s.lay then
				-- Стукнулся: отскок слабее, вращение гаснет, кусок укладывается плашмя.
				if s.v.Y < -7 then
					s.v = V3(s.v.X * 0.55, -s.v.Y * 0.34, s.v.Z * 0.55)
					s.spin *= 0.5
					p = V3(p.X, floor + 0.2, p.Z)
					if not s.said then
						s.said = true
						Sound.play("step", 1.3 + rnd() * 0.5, 0.35)
					end
				else
					s.lay = true
				end
			end
			if s.lay then
				if not inside then
					s.life = min(s.life, s.t + 0.5) -- укатился за помост: тает, под ним не висит
				elseif p.X * p.X + p.Z * p.Z < (0.5 * e.R) ^ 2 then
					s.life = min(s.life, s.t + 1.2) -- середина помоста зверю, до конца лежат только крайние куски
				end
				s.rest = min(1, s.rest + dt * 6)
				s.v = V3(s.v.X, 0, s.v.Z) * exp(-dt * 9)
				local up = turn.LookVector
				local flat = if s.cap then turn else CFrame.lookAt(Vector3.zero, if up.Y > 0 then V3(0.08, 1, 0.05) else V3(-0.05, -1, 0.08), turn.UpVector)
				s.at = CF(p.X, p.Y + (floor - p.Y) * s.rest, p.Z) * turn:Lerp(flat, min(1, s.rest * 0.6))
				if s.rest >= 1 then
					s.at = CF(p.X, floor, p.Z) * flat
				end
			else
				s.at = CF(p) * A(s.spin.X * dt, s.spin.Y * dt, s.spin.Z * dt) * turn
			end
		elseif s.t < s.life then
			continue -- лежит
		end
		local sink = if s.t > s.life then (s.t - s.life) * 4 else 0
		local at = e.stage * CF(0, -sink, 0) * s.at
		for _, one in s.parts do
			table.insert(Rig.moveParts, one[1])
			table.insert(Rig.moveFrames, at * one[2])
		end
	end
end

---------------------------------------------------------------------------
-- Удар
---------------------------------------------------------------------------
local function tone(e: any, u: number): Color3
	local rank = clamp(math.ceil(u * e.pet.rarity), 1, 5)
	if rank == 1 then
		return hex("FFD27A") -- серый цвет обычных не светится, у них тёплая лампа
	end
	return if u >= 1 and e.rise then e.tint else hex(PetData.RARITY[rank].color)
end
-- Реплика через sec секунд. Следующий удар все оставшиеся доигрывает разом: торопливый палец ничего не ломает.
local function later(n: any, sec: number, fn: (boolean) -> ())
	table.insert(n.cues, { at = n.clock + sec, fn = fn })
end
local function flush(n: any)
	local list = n.cues
	n.cues = {}
	for _, c in list do
		c.fn(true)
	end
end
-- Вспышек разом не больше восьми: если стучать очень быстро, лишние пропускаются.
local BURSTS = 8
local function burst(e: any, at: Vector3, count: number, o: any)
	local live = e.n.bursts
	local now = e.n.clock
	for i = #live, 1, -1 do
		if live[i] < now then
			table.remove(live, i)
		end
	end
	if #live >= BURSTS then
		return
	end
	table.insert(live, now + o.life + 0.3)
	Fx.burst(e.stage * CF(at), count, o)
end
-- Крошка здешней скорлупы из точки at в сторону out.
local function crumbs(e: any, at: Vector3, out: Vector3, count: number, speed: number, size: number)
	local n = e.n
	local s: Stuff = n.stuff
	for i = 1, count do
		local z = size * (0.6 + rnd() * 0.9)
		local last = i % #s.crumb + 1
		e:toss(e:shard(V3(z, z * 1.6, z * 0.8), CF(at) * A(rnd() * 6, rnd() * 6, 0), hex(s.crumb[last]), s.glow == true and last == #s.crumb), ((out + V3(rnd() - 0.5, rnd() * 0.9, rnd() - 0.5) * 1.3).Unit * speed * (0.5 + rnd() * 0.8)))
	end
	burst(e, at, count + 4, { color = hex(s.spark[1]), color2 = hex(s.spark[2]), size = 0.7 + size, life = 0.6, speed = speed * 0.9, gravity = 26 * s.fall, tex = Art[s.tex], glow = if s.glow then 1 else 0.3 })
end
local function spot(n: any, level: any): (Vector3, Vector3)
	return n.at * (level.at * n.k * n.grow), n.at:VectorToWorldSpace(level.out)
end
-- Кусок отлетает от места удара. push: его вытолкнули изнутри.
local function lose(e: any, name: string, push: number)
	local n = e.n
	local piece = n.index[name]
	if not piece or piece.gone then
		return
	end
	local out = n.at:VectorToWorldSpace(piece.out)
	local side = if abs(out.X) > 0.12 then math.sign(out.X) elseif rnd() < 0.5 then -1 else 1
	-- Почти не летит к зрителю, а уходит вбок: иначе кусок закрывает полэкрана или падает перед самой дырой.
	local v = V3(out.X * 13 + side * ((if out.Z < 0 then 9 else 3) + rnd() * 5), 9 + rnd() * 6 + out.Y * 6, if out.Z < 0 then out.Z * 3.5 else out.Z * 14) * push
	chunk(e, piece, v, 6 + rnd() * 5, 2.2 + rnd())
end
-- Скорлупа разбита до степени level: куски отлетают, трещины бегут дальше.
local function crack(e: any, level: number, push: number)
	local n = e.n
	if level <= n.level then
		return
	end
	for i = n.level + 1, level do
		local l = n.way.levels[i]
		for _, name in l.drop do
			lose(e, name, push)
		end
		if #l.drop > 0 then
			local at, out = spot(n, l)
			crumbs(e, at, out, 7, 15 * push, 0.26)
		end
		if #l.drop > 0 and i >= level - 1 then
			local at, out = spot(n, l)
			burst(e, at + out * 0.4, 7, { color = hex(n.stuff.dust), size = 1.5, life = 0.7, speed = 8, smoke = true, drag = 3, tex = Art.smoke })
			table.insert(n.holes, l)
			play(n.stuff.chip, 1, 0.8 + 0.2 * push)
		end
	end
	for _, w in n.web or {} do
		w.part:Destroy()
	end
	n.level, n.web, n.born = level, n.webs[level] or {}, n.clock
	n.sized = 9
	for _, w in n.web do
		if w.slot ~= "Far" then
			w.part.Parent = n.model
		end
	end
end

-- Яйцо поворачивается так, чтобы дыра смотрела почти на зрителя: зверь внутри возится и крутит скорлупу.
local function face(n: any, l: any)
	local out = A(0, n.turn, 0) * l.out
	local off = (math.atan2(out.X, -out.Z) - EYE + pi) % (2 * pi) - pi
	n.yawTo = clamp(off - clamp(off, -0.08, 0.08), -0.95, 0.95)
end

-- Толчок всему яйцу: into куда заваливается, k сила.
local function shove(n: any, into: Vector3, k: number)
	n.leanV += V3(into.X, 0, into.Z).Unit * 4.4 * k * n.stuff.swing
end
local function squeeze(n: any, k: number)
	n.squashV -= 4.4 * k * n.stuff.squash
end
local function dustRing(e: any, count: number, size: number, speed: number)
	burst(e, V3(0, 0.7, 0) + e.n.slide, count, { color = hex(e.n.stuff.dust), size = size, life = 0.65, speed = speed, smoke = true, drag = 2, tex = Art.smoke })
end
local function knockIn(e: any, piece: any, k: number)
	local n = e.n
	piece.v += 5.5 * k
	n.heat = max(n.heat, 0.5 + 0.4 * k)
	n.lidV += 4 * k
	Sound.play("land", 0.95, 0.35 + 0.35 * k)
	Fx.shake(0.18 + 0.3 * k)
end

type Act = (e: any, n: any, at: Vector3, out: Vector3, level: number) -> ()
local ACT: { [string]: Act } = {}

-- Пробный: стук, яйцо подпрыгнуло, накренилось и прислушалось.
function ACT.tap(e, n, at, out, level)
	crack(e, level, 1)
	crumbs(e, at, out, 4, 10, 0.16)
	shove(n, -out, 0.75)
	squeeze(n, 0.7)
	n.hopV = 12
	later(n, 0.34, function(late)
		if not late then
			n.tilt, n.listen = (if out.X > 0 then 1 else -1) * 0.13, 0.7
			Sound.play("click", 0.7, 0.4)
		end
	end)
	Fx.shake(0.22)
end
-- Отлетел кусок: яйцо швырнуло в другую сторону, пыль, в темноте кто-то открыл глаз.
function ACT.chip(e, n, at, out, level)
	crack(e, level, 1)
	shove(n, -out, 1.35)
	squeeze(n, 1.1)
	n.hopV = max(n.hopV, 4)
	n.flare = 0.7
	dustRing(e, 6, 2, 9)
	Fx.shake(0.6)
	n.eyeAt = 0.3
	later(n, 0.4, function()
		face(n, n.way.levels[2])
		n.eye.want = 1
	end)
end
-- Дыра шире, и из неё бьёт свет: мир темнеет, лучи расходятся, яйцо привстало.
function ACT.light(e, n, at, out, level)
	crack(e, level, 1.1)
	shove(n, -out, 0.8)
	squeeze(n, 1)
	e.world.want = 0.26
	n.flare = 2.2
	n.hopV = max(n.hopV, 9)
	n.eye.shut = 0.5
	burst(e, at, 14, { color = n.color:Lerp(WHITE, 0.6), color2 = n.color, size = 1.5, life = 0.9, speed = 20, tex = Art.star, glow = 1 })
	dustRing(e, 7, 2.2, 11)
	Sound.play("zone", 2.1, 0.3)
	Fx.shake(0.55)
	for _, piece in n.pieces do
		if not piece.gone and piece.id ~= "Ring" then
			piece.v += rnd() * 2.2
		end
	end
	later(n, 0.6, function()
		n.eye.want = 1
	end)
end
-- Зверь отвечает: стукнул изнутри раз, другой, и лапа вышибла кусок сама.
local function kickOut(e: any, n: any, level: number, wait: number)
	local l = n.way.levels[4]
	local piece = n.index[l.drop[1] or ""]
	if n.level >= 4 or not piece then
		crack(e, level, 1.2)
		return
	end
	face(n, l)
	local function strike()
		n.arm.hole, n.arm.t, n.arm.spin = l, 0, rnd() * 0.6 - 0.3
		crack(e, max(4, min(level, 4)), 1.35)
		local _, out = spot(n, l)
		shove(n, out, 1.1)
		n.hopV = max(n.hopV, 6)
		n.lidV += 7
		n.flare = 1.2
		Fx.shake(0.8)
		Sound.play("land", 0.75, 0.8)
	end
	later(n, wait, function(late)
		if not late then
			knockIn(e, piece, 0.7)
		end
	end)
	later(n, wait + 0.17, function(late)
		if not late then
			knockIn(e, piece, 1)
		end
	end)
	later(n, wait + 0.42, strike)
end
function ACT.answer(e, n, at, out, level)
	crumbs(e, at, out, 5, 11, 0.18)
	shove(n, -out, 0.6)
	squeeze(n, 0.7)
	Fx.shake(0.3)
	n.eye.want = 0 -- отошёл для замаха
	kickOut(e, n, level, 0.14)
	later(n, 1.15, function()
		face(n, n.way.levels[2])
		n.eye.want, n.eye.wide = 1, 1.25
	end)
end
-- Дышит: скорлупа раздувается и опадает, из всех дыр валит пар, макушка подскакивает.
function ACT.breath(e, n, at, out, level)
	crack(e, level, 1)
	crumbs(e, at, out, 6, 12, 0.2)
	shove(n, -out, 0.7)
	squeeze(n, 1.2)
	e.world.want = 0.22
	n.flare = 1
	n.eye.wide = 0.5
	later(n, 0.2, function(late)
		if late then
			return
		end
		n.puff = 0.7
		n.lidV += 9
		n.squashV += 4 * n.stuff.squash
		for _, piece in n.pieces do
			if not piece.gone and piece.id ~= "Ring" then
				piece.v += 2 + rnd() * 2.5
			end
		end
		for _, l in n.holes do
			local p, o = spot(n, l)
			burst(e, p + o, 5, { color = n.color:Lerp(WHITE, 0.7), size = 1.3, life = 0.8, speed = 11, smoke = true, drag = 2, tex = Art.smoke, glow = 0.6 })
		end
		Sound.voice(e.rig.id, "puff", nil, 0.7)
		Fx.shake(0.7)
	end)
end
-- Предпоследний: яйцо ходит ходуном, на краю размаха отрываются куски, гнездо едет и остаётся стоять криво.
function ACT.rock(e, n, at, out, level)
	crumbs(e, at, out, 6, 13, 0.22)
	local side = if out.X > 0 then -1 else 1
	n.damp = 0.28
	shove(n, V3(side, 0, 0.15), 2.5)
	squeeze(n, 1.2)
	n.slideTo, n.crookTo = V3(side * 0.75, 0, 0.1), side * 0.075
	e.world.want = 0.24
	n.flare = 0.9
	n.eye.wide = 1.35
	Eye.blink(n.eye, 0.16)
	dustRing(e, 9, 2.4, 13)
	Fx.shake(0.75)
	Sound.play("land", 0.8, 0.8)
	if n.level < 4 then
		n.eye.want = 0
		kickOut(e, n, 4, 0.1)
	end
	local wait = if n.level < 4 then 0.72 else 0.27
	later(n, wait, function()
		crack(e, level, 1.2)
		shove(n, V3(-side, 0, 0), 0.9)
		n.flare = 1.3
		n.lidV += 8
		dustRing(e, 5, 2, 12)
		Fx.shake(0.7)
	end)
	later(n, wait + 0.5, function(late)
		face(n, n.way.levels[2])
		n.eye.want = 1
		if not late then
			n.slideTo, n.damp = n.slideTo * 0.6, 0.8
			Sound.play("step", 0.8, 0.6)
			dustRing(e, 4, 1.8, 9)
		end
	end)
end
-- Последний: трещины разбежались по всему яйцу. Дальше тишина (brace).
function ACT.last(e, n, at, out, level)
	crack(e, level, 1.2)
	crumbs(e, at, out, 9, 17, 0.26)
	shove(n, -out, 0.9)
	squeeze(n, 1.8)
	n.damp, n.slideTo, n.crookTo = 1, Vector3.zero, 0
	n.flare = 1.4
	n.eye.shut, n.eye.want = 9, 0
	e.freeze = 0.1 -- кадр замер на самом ударе
	Fx.shake(1.2)
end

function Egg.knock(e: any)
	local n = e.n
	flush(n)
	e.hits += 1
	n.hits, e.idle = e.hits, 0
	local u = e.hits / e.need
	local step = PLAN[e.need][e.hits]
	local level, what = step[1], step[2]
	n.color = tone(e, u)
	n.heat = 1
	n.damp = 1
	n.tilt, n.listen = 0, 0
	n.wait = 1.1
	Eye.blink(n.eye, 0.17)
	n.eye.wide = 1
	local l = n.way.levels[if what == "answer" or what == "breath" then max(1, n.level) else level]
	local at, out = spot(n, l)
	play(n.stuff.hit, 1.12 - 0.3 * u, 0.7 + 0.4 * u)
	-- Со шляпы, снежной шапки и веток сыплет от каждого удара.
	if n.stuff.drip and what ~= "last" then
		local top = n.at * V3(0, 5 * n.k, 0)
		burst(e, top, 5 + e.hits, { color = hex(n.stuff.spark[1]), color2 = hex(n.stuff.dust), size = 0.8, life = 1, speed = 7, gravity = 22 * n.stuff.fall, tex = Art[n.stuff.tex], glow = 0.3 })
	end
	n.ringV = (n.ringV or 0) + 5 * u
	e.kick = 0.45 + 0.55 * u
	-- Чем ближе к концу, тем сильнее дёргается кадр. После последнего он так и стоит с наклоном, пока яйцо не раскроется.
	local tip = if out.X > 0 then 1 else -1
	n.rollV += tip * (0.15 + 0.75 * u * u)
	n.rollTo = if what == "last" then tip * 0.06 else 0;
	(ACT[what] :: Act)(e, n, at, out, level)
end

---------------------------------------------------------------------------
-- Тишина перед взрывом
---------------------------------------------------------------------------
function Egg.tension(e: any): number
	return if e.pet.rarity >= 4 or e.rise then (if e.pet.rarity == 5 then 1.4 else 1.15) else 0.42
end
function Egg.brace(e: any)
	local n = e.n
	flush(n)
	e.phase, e.t = "brace", 0
	e.span = Egg.tension(e)
	e.world.want = if e.span > 1 then 0.16 else 0.3
	n.beats = if e.span > 1 then { 0.08, 0.34, 0.56, if e.span > 1.3 then 0.8 else nil } else {}
end
local function bracing(e: any, dt: number)
	local n = e.n
	e.t += dt
	local left = e.span - e.t
	-- У редких зверь бьётся внутри: куски вздуваются то тут, то там, всё сильнее. Потом всё гаснет и сжимается, и взрыв.
	if n.beats[1] and e.t >= n.beats[1] then
		local at = table.remove(n.beats, 1) / e.span
		local side = if #n.beats % 2 == 0 then 1 else -1
		for _, piece in n.pieces do
			if not piece.gone and piece.id ~= "Ring" and piece.out.X * side > -0.2 then
				piece.v += (2 + 5 * rnd()) * (0.7 + at)
			end
		end
		n.heat, n.flare = 1, 0.7 + at
		n.lidV += 9 + 7 * at
		n.squashV += 2
		shove(n, V3(side, 0, 0), 0.6 + 0.5 * at)
		Sound.play("land", 0.8, 0.7)
		Sound.play("crack", 0.7 + 0.3 * at, 0.8)
		Fx.shake(0.4 + 0.6 * at)
	end
	n.tight = soft((0.32 - left) / 0.2)
	n.swell = soft((0.06 - left) / 0.06)
end

---------------------------------------------------------------------------
-- Раскрытие
---------------------------------------------------------------------------
-- Куски, для которых pick, разлетаются от середины яйца.
local function scatter(e: any, v: number, life: number, pick: (any) -> boolean)
	local n = e.n
	local count = 0
	for _, piece in n.pieces do
		if piece.gone or not pick(piece) then
			continue
		end
		count += 1
		if piece.id == "Cap" then
			local side = if rnd() < 0.5 then -1 else 1
			chunk(e, piece, V3(side * (15 + rnd() * 5), 34, 10), 7, life + 1.2)
		elseif piece.id == "Ring" then
			chunk(e, piece, V3((if rnd() < 0.5 then -1 else 1) * (24 + rnd() * 6), 20, 24), 5, life) -- вбок и за спину: иначе висит перед зверем
		else
			local out = n.at:VectorToWorldSpace(piece.out)
			local flat = V3(out.X, 0, out.Z)
			local go = (if flat.Magnitude > 0.01 then flat.Unit else V3(1, 0, 0)) * (0.55 + 0.45 * flat.Magnitude) + V3(0, 0.32 + 0.35 * rnd() + 0.35 * max(0, out.Y), 0)
			-- Прямо в объектив не летит: такие куски уходят в стороны.
			if go.Z < -0.3 then
				go = V3(go.X + (if go.X < 0 then -0.5 else 0.5), go.Y + 0.1, go.Z * 0.45)
			end
			chunk(e, piece, go * v * (0.7 + rnd() * 0.6), 8 + rnd() * 8, if rnd() < 0.2 then 1e9 else life + rnd() * 0.7)
		end
	end
	return count
end
-- Нутро, трещины, лучи и глаз кончились.
local function empty(e: any)
	local n = e.n
	for _, w in n.web or {} do
		w.part:Destroy()
	end
	n.web = {}
	for _, list in n.webs do
		for _, w in list do
			w.part:Destroy()
		end
	end
	n.webs = {}
	if n.core then
		n.core.part:Destroy()
		n.core = nil
	end
	if n.orb then
		n.orb:Destroy()
		n.orb = nil
	end
	for _, r in n.rays do
		r.top:Destroy()
		r.foot:Destroy()
	end
	n.rays = {}
	if n.eye then
		n.eye.model:Destroy()
		n.arm.model:Destroy()
		n.eye, n.arm = nil, nil
	end
end
local function boom(e: any, big: boolean)
	local n = e.n
	local s: Stuff = n.stuff
	local mid = V3(0, BASE, 0) + n.mid
	burst(e, mid, if big then 34 else 18, { color = hex(s.spark[1]):Lerp(e.tint, 0.3), color2 = hex(s.spark[2]):Lerp(e.tint, 0.4), size = 1.5, life = 0.9, speed = 34, gravity = 26 * s.fall, tex = Art[s.tex], glow = 0.9 })
	burst(e, V3(0, 1, 0), 12, { color = hex(s.dust), size = 4, life = 0.8, speed = 20, smoke = true, drag = 1.5, tex = Art.smoke })
	for i = 1, if big then 16 else 8 do
		local a = i * 2.4
		local z = 0.2 + rnd() * 0.32
		local out = V3(sin(a), 0.5 + rnd() * 0.9, cos(a) * 0.8)
		local last = i % #s.crumb + 1
		e:toss(e:shard(V3(z, z * 1.6, z * 0.8), CF(mid + out * 1.4) * A(rnd() * 6, rnd() * 6, 0), hex(s.crumb[last]), s.glow == true and last == #s.crumb), out * (14 + rnd() * 14))
	end
end
-- bowl: нижние куски остаются чашей, пока появление не разобьёт её само (e:shatter).
function Egg.open(e: any, bowl: boolean?)
	local n = e.n
	flush(n)
	empty(e)
	if bowl then
		scatter(e, 24, 1.7, function(p)
			return not p.low
		end)
		n.bowl = true
		n.squashV -= 5
		for _, p in n.pieces do
			p.x, p.v = 0, 0
		end
	else
		scatter(e, 27, 1.7, function()
			return true
		end)
		if e.nest then
			e.nest:Destroy()
			e.nest = nil
		end
	end
	boom(e, not bowl)
	Sound.play("hatch")
	play(n.stuff.chip, 0.8, 1.3)
	Sound.play("smash", 0.9, 0.7)
	Fx.shake(if bowl then 1.1 else 1.8)
	n.after = 1
end
-- Чаша разлетается: зверь оттолкнулся от неё.
function Egg.shatter(e: any)
	local n = e.n
	if not n or not n.bowl then
		return
	end
	n.bowl = false
	scatter(e, 20, 1.6, function()
		return true
	end)
	boom(e, false)
	if e.nest then
		e.nest:Destroy()
		e.nest = nil
	end
	n.after = max(n.after or 0, 0.6)
	play(n.stuff.chip, 1, 1.1)
end

---------------------------------------------------------------------------
-- Кадр
---------------------------------------------------------------------------
-- Место пробоины в мире, -Z наружу.
local function hole(e: any, n: any, l: any, lift: number?): CFrame
	local at, out = spot(n, l)
	return e.stage * CFrame.lookAt(at + out * (lift or 0), at + out * 2)
end

local function life(e: any, n: any, dt: number)
	-- Между ударами яйцо живое: прислушалось, вздрогнуло, подпрыгнуло от толчка изнутри. Чем больше разбито, тем чаще.
	n.wait -= dt
	if e.hits == 0 then
		-- Игрок ещё не стучал: раз в секунду зверь толкается сам, то слева, то справа. Яйцо качнулось, гнездо скрипнуло, щели разошлись, и в них свет.
		if n.wait < 0 then
			n.wait = 1
			n.nudge = -(n.nudge or 1)
			local side = n.nudge
			shove(n, V3(side, 0, -0.15), 0.8)
			n.hopV = 7
			n.squashV += 1.6 * n.stuff.squash
			n.slit, n.heat = 1, 0.8
			n.lidV += 5
			for _, p in n.pieces do
				if p.id ~= "Ring" and p.id ~= "Cap" and n.at:VectorToWorldSpace(p.out).X * side > 0.35 then
					p.v += 3 + 2 * rnd()
				end
			end
			Sound.play("land", 1.7, 0.3)
			Sound.play("click", 0.45 + 0.1 * rnd(), 0.35)
		end
		return
	end
	if n.wait < 0 and #n.cues == 0 then
		local what = rnd(1, 3)
		local k = 0.5 + 0.5 * e.hits / e.need
		if what == 1 then
			shove(n, V3(if rnd() < 0.5 then -1 else 1, 0, (rnd() - 0.5) * 0.6), 0.5 * k)
		elseif what == 2 then
			n.hopV = 7 * k
			n.squashV += 2.2 * k * n.stuff.squash
			-- Толкнул изнутри наугад: один кусок приподнялся, из щелей мигнул свет.
			local p = n.pieces[rnd(1, #n.pieces)]
			if not p.gone and p.id ~= "Ring" and n.level > 0 then
				p.v += 3.5 * k
			end
			n.lidV += 5 * k
			n.heat = max(n.heat, 0.5)
			Sound.play("land", 1.9, 0.25)
		else
			n.tilt, n.listen = (if rnd() < 0.5 then -1 else 1) * 0.12, 0.55
		end
		n.wait = 0.8 + rnd() * 0.8
	end
end

function Egg.step(e: any, dt: number)
	local n = e.n
	if not n then
		return
	end
	n.clock += dt
	for i = #n.cues, 1, -1 do
		local c = n.cues[i]
		if n.clock >= c.at then
			table.remove(n.cues, i)
			c.fn(false)
		end
	end
	if e.phase == "brace" then
		bracing(e, dt)
	elseif e.phase == "egg" then
		life(e, n, dt)
	end
	n.heat *= exp(-dt * 3)
	n.flare *= exp(-dt * 2.4)
	n.slit *= exp(-dt * 5)
	-- Наклон кадра: от удара дёрнулся и вернулся, от последнего остаётся до самого раскрытия.
	n.rollV += ((n.rollTo - n.roll) * 150 - n.rollV * 13) * dt
	n.roll += n.rollV * dt
	n.listen = (n.listen or 0) - dt
	if n.listen < 0 then
		n.tilt = 0
	end
	-- Пружины: наклон, сжатие, подскок, макушка, сдвиг гнезда.
	local ease = 1 - exp(-dt * 9)
	n.lying += (n.tilt - n.lying) * ease
	n.yawV += ((n.yawTo - n.yaw) * 90 - n.yawV * 14) * dt
	n.yaw += n.yawV * dt
	n.crook += (n.crookTo - n.crook) * (1 - exp(-dt * 6))
	n.slide = n.slide:Lerp(n.slideTo, 1 - exp(-dt * 7))
	local stuff: Stuff = n.stuff
	for _ = 1, 2 do
		local h = dt / 2
		n.leanV += (-n.lean * 170 / stuff.swing - n.leanV * 6.5 * n.damp) * h
		n.lean += n.leanV * h
		n.squashV += (-n.squash * 420 / max(0.6, stuff.squash) - n.squashV * 11) * h
		n.squash = clamp(n.squash + n.squashV * h, -0.2, 0.18)
		n.hopV -= 60 * stuff.fall * h
		n.hop += n.hopV * h
		if n.hop < 0 then
			if n.hopV < -3 then
				n.squashV -= 0.35 * -n.hopV * stuff.squash
				if n.hopV < -5 and e.phase == "egg" then
					Sound.play("land", 1.7, 0.2)
				end
			end
			n.hop, n.hopV = 0, 0
		end
		n.lidV += (-n.lid * 260 - n.lidV * 12) * h
		n.lid = clamp(n.lid + n.lidV * h, 0, 0.9)
		if n.puff then
			n.puff -= h
		end
	end
	if n.lean.Magnitude > 0.42 then
		n.lean = n.lean.Unit * 0.42
	end
	local u = if e.need then clamp(e.hits / e.need, 0, 1) else 1
	local tight, swell = n.tight or 0, n.swell or 0
	local shake = if e.phase == "brace" then (0.015 + 0.05 * e.t / e.span) * (1 - tight) else 0
	-- Качается на круглом дне: наклон вокруг точки у пола и лёгкий сдвиг туда же. Удар вбок, поэтому поворот яйца стоит после наклона.
	local lean = n.lean + V3(n.lying + n.crook, 0, 0)
	local at = CF(n.slide) * CF(lean.X * 1.3 + sin(e.clock * 61) * shake, BASE + n.hop * 0.5, lean.Z * 1.3 + sin(e.clock * 53) * shake) * A(lean.Z, 0, -lean.X) * A(0, n.turn + n.yaw, 0)
	n.at = at
	-- Гнездо едет вместе с яйцом и чуть кренится под его тяжестью.
	local sag = n.slide + n.lean * 0.2
	if e.nest and (sag - (n.nestAt or Vector3.zero)).Magnitude > 0.004 then
		n.nestAt = sag
		e.nest:PivotTo(e.stage * CF(n.slide) * A(n.lean.Z * 0.2, n.slide.X * 0.25, -n.slide.X * 0.05 - n.lean.X * 0.2))
	end
	local s = n.squash - 0.08 * tight + 0.06 * swell
	local kx, ky = 1 - s * 0.55 + swell * 0.05, 1 + s
	local grow = V3(kx, ky, kx)
	n.grow = grow
	local world = e.stage * at
	local parts, frames = Rig.moveParts, Rig.moveFrames
	local sized = abs(s + swell - n.sized) > 0.005
	if sized then
		n.sized = s + swell
	end
	-- Куски: каждый пружинит наружу сам по себе; перед взрывом все разом расходятся, и из щелей бьёт свет.
	local part = 0.05 * u * (1 - tight) + 0.16 * swell
	n.spin = (n.spin or 0) + ((n.ringV or 0) + 0.3) * dt
	n.ringV = (n.ringV or 0) * exp(-dt * 1.6)
	for _, p in n.pieces do
		if p.gone then
			continue
		end
		local base: CFrame
		if p.id == "Ring" then
			-- Кольцо космического яйца плывёт вокруг, от удара разгоняется, а качается вдвое слабее самого яйца.
			local tip = A(0, -n.turn - n.yaw, 0) * n.lean * -0.5
			base = CF(p.mid * grow) * A(tip.Z, 0, -tip.X) * CFrame.fromAxisAngle(V3(0.332, 0.912, -0.242), n.spin)
		else
			if p.x ~= 0 or p.v ~= 0 then
				p.v += (-p.x * 420 - p.v * 13) * dt
				p.x = clamp(p.x + p.v * dt, -0.03, 0.42)
				if abs(p.x) < 0.002 and abs(p.v) < 0.05 then
					p.x, p.v = 0, 0
				end
			end
			local push = p.x + (if e.phase == "brace" then part else 0)
			base = CF(p.mid * grow + p.out * push)
			if p.id == "Cap" and n.lid > 0.004 then
				base = CF(p.mid * grow + V3(0, n.lid * 0.5, 0)) * A(n.lid * 0.14, 0, n.lid * 0.1)
			elseif push > 0.004 then
				base *= CFrame.fromAxisAngle(p.side, push * 0.35)
			end
		end
		p.now = at * base
		local place = world * base
		for _, q in p.parts do
			if sized then
				q.part.Size = q.size * grow
			end
			table.insert(parts, q.part)
			table.insert(frames, place * CF((q.at - p.mid) * grow))
		end
	end
	if n.core then
		if sized then
			n.core.part.Size = n.core.size * grow
		end
		table.insert(parts, n.core.part)
		table.insert(frames, world * CF(n.core.at * grow))
	end
	-- Свет. Нутро тлеет, от удара вспыхивает; у пробоины трещины почти белые, дальше цвета редкости.
	local color: Color3 = n.color
	local breath = 0.5 + 0.5 * sin(e.clock * (3 + 4 * u))
	local hot = (0.25 + 0.25 * u + 0.2 * breath) * (1 - 0.9 * tight) + 0.55 * n.heat + 0.3 * n.flare + 2 * swell
	if n.web then
		local age = n.clock - (n.born or 0)
		if age > 0.07 and not n.webFull then
			n.webFull = true
			for _, w in n.web do
				w.part.Parent = n.model
			end
		elseif age <= 0.07 then
			n.webFull = false
		end
		local out = 1 + (if e.phase == "brace" then part / 2.3 else 0)
		for _, w in n.web do
			if sized or out ~= (n.webOut or 1) then
				w.part.Size = w.size * grow * out
			end
			if w.slot == "Hot" then
				w.part.Color = color:Lerp(WHITE, clamp(0.3 + 0.5 * hot, 0, 1)):Lerp(BLACK, clamp(0.25 - hot, 0, 1))
			elseif w.slot == "Far" then
				w.part.Color = color:Lerp(BLACK, clamp(0.55 - 0.7 * hot, 0, 1)):Lerp(WHITE, clamp(hot - 1, 0, 0.8))
			end
			table.insert(parts, w.part)
			table.insert(frames, world * CF((n.mid + (w.at - n.mid) * out) * grow))
		end
		n.webOut = out
	end
	if n.core then
		n.core.part.Color = n.inner:Lerp(BLACK, 0.35):Lerp(color, clamp(0.02 + 0.13 * hot + 0.7 * n.slit, 0, 0.85)):Lerp(WHITE, clamp(hot - 1.4, 0, 0.7))
		local open = #n.holes
		local size = (2.2 + 0.7 * open) * (0.85 + 0.15 * breath) * (1 - 0.7 * tight) + 1.6 * n.flare + 3 * swell
		-- Глаз заслоняет свет собой: пятно за ним гаснет, а не режет его пополам.
		n.shade = (n.shade or 0) + ((if n.eye.near > 0.3 then 1 else 0) - (n.shade or 0)) * (1 - exp(-dt * 16))
		e:puff(n.orb, max(0.05, if open > 0 or e.phase == "brace" then size * (1 - n.shade) else 0))
		e:put(n.orb, CF(at * (n.mid * grow)))
		n.halo.ImageColor3 = color:Lerp(WHITE, clamp(0.25 + 0.3 * hot, 0, 0.9))
		-- Лучи из двух главных дыр: видны на вспышках, между ударами едва.
		local first = 0
		for i, r in n.rays do
			local l = n.holes[if i == 1 then min(2, open) else open]
			local k = if l and not (i == 2 and open < 3) then clamp(0.7 * n.flare + 0.08 * u + 1.2 * swell, 0, 0.92) * (1 - tight) else 0
			if k > 0.02 then
				local p, o = spot(n, l)
				r.top.CFrame, r.foot.CFrame = e.stage * CF(p - o * 0.9), e.stage * CF(p + (o + V3(0, 0.25, 0)) * (5 + 2 * n.flare))
				r.beam.Width0, r.beam.Width1 = l.r * 2, l.r * 7
				r.beam.Color = ColorSequence.new(color:Lerp(WHITE, 0.45))
				r.beam.Transparency = NumberSequence.new(1 - k, 1)
				first = 1
			elseif r.k ~= 0 then
				r.beam.Transparency = NumberSequence.new(1)
			end
			r.k = k
		end
		n.lit = first
	end
	if #n.embers > 0 and n.core then
		local cold = clamp(e.hits * 0.4, 0, 0.8) * clamp(1.1 - 0.7 * n.heat - 0.3 * n.flare - swell, 0, 1)
		if abs(cold - (n.cold or 0)) > 0.02 then
			n.cold = cold
			for _, m in n.embers do
				m.part.Color = m.color:Lerp(hex(stuff.cools or "FFFFFF"), cold)
			end
		end
	end
	n.after = (n.after or 0) * exp(-dt * 4)
	e.light.Color = color
	e.light.Brightness = if n.core then (0.2 + 0.5 * u) * (0.7 + 0.3 * breath) * (1 - 0.8 * tight) + 0.8 * n.heat + 0.8 * n.flare + 2 * swell else 2.5 * n.after
	if n.eye and (e.phase == "egg" or e.phase == "brace") then
		local l = n.holes[1]
		if l then
			Eye.step(n.eye, dt, hole(e, n, l), color, if n.core then n.core.part.Color else n.inner)
		end
		if n.arm.hole then
			Eye.reach(n.arm, dt, hole(e, n, n.arm.hole))
		end
	end
	tumble(e, dt)
end

return Egg
