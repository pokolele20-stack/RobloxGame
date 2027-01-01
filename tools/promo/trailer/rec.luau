-- Запись движения для ролика: каждый кадр хранится как разница с прошлым и сжимается. Дописывается после tools/preview/head.luau.
local Enc = game:GetService("EncodingService")
local FPS = 30
local SOLID = false -- true: проеханное не прозрачнеет, в ролике камера бывает и сзади, и сбоку
local function clear(p) return if SOLID then p.Transparency else math.max(p.Transparency, p.LocalTransparencyModifier) end
local tape, partId, partWas, nextId, emId, bursts = {}, {}, {}, 0, {}, {}
-- Главный цвет облака: у трёх ключей первый только мигает (уголёк в пепле).
local function tint(c) local k = c.Keypoints return k[if #k > 2 then 2 else 1].Value end
local FxRec, MakeRec, SoundRec = mod("Fx"), mod("Make"), mod("Sound")
do
	-- Разовые всплески записываются отдельно: Emit в облаке частиц не создаёт.
	local old = MakeRec.emitter
	MakeRec.emitter = function(parent, o)
		if o.rate then return old(parent, o) end
		return { Emit = function(e, count)
			o = table.clone(o) -- перекрашен после создания (Soil, Frost)
			if e.Color then local k = e.Color.Keypoints o.color, o.color2 = tint(e.Color), k[#k].Value end
			if e.Size then o.size = e.Size.Keypoints[1].Value end
			if e.Texture then o.smoke = string.find(e.Texture, "smoke") ~= nil end
			if e.LightEmission then o.glow = e.LightEmission end
			local at, up = parent.Position, parent.CFrame.UpVector -- up: куда бьёт струя
			table.insert(bursts, { r3(at.X), r3(at.Y), r3(at.Z), count, o.color:ToHex(), (o.color2 or o.color):ToHex(), r3(o.size), r3(o.life), r3(o.speed), o.spread or 180, o.gravity or 0, o.drag or 0, o.glow or (if o.smoke then 0.1 else 0.8), if o.smoke then 1 else 0, r3(up.X), r3(up.Y), r3(up.Z), if o.tex and not o.smoke and not string.find(o.tex, "sparkles") then 1 else nil })
		end }
	end
end
-- Звуки игры записываются с кадром, их сводит make.py: удар в ролике там же, где он в игре.
local heard = {}
SoundRec.play = function(name, pitch, loud) table.insert(heard, { name, r3(pitch or 1), r3(loud or 1) }) end
SoundRec.ride = function() end
-- Вспышка экрана из игры: цвет пишется в кадр, накладывает make.py.
local blink
mod("Hud").flash = function(hex) blink = hex end
-- Осколки, тряска и батут живут по часам записи, а не облака: иначе их скорость зависит от того, как долго пишется кадр.
local tapeClock = 0
for _, fn in { FxRec.update, FxRec.smash, FxRec.shakeOffset, SoundRec.step, mod("TrackView").take, mod("TrackView").update } do
	setfenv(fn, setmetatable({ os = setmetatable({ clock = function() return tapeClock end }, { __index = os }) }, { __index = getfenv(fn) }))
end
do
	local old = frame
	frame = function(dt, camp) tapeClock += dt old(dt, camp) FxRec.update(dt) end
end
-- Вместо фигуры из head.luau настоящее тело R15, в санях оно сидит.
local real
do
	local look = Instance.new("HumanoidDescription")
	for part, hex in { Head = "F5CD30", LeftArm = "F5CD30", RightArm = "F5CD30", Torso = "1D74D8", LeftLeg = "8FC63D", RightLeg = "8FC63D" } do look[part .. "Color"] = Color3.fromHex(hex) end
	real = game:GetService("Players"):CreateHumanoidModelFromDescription(look, Enum.HumanoidRigType.R15)
	char.Parent = nil
	real.Name = "Me" real.Parent = WS
	root = real.HumanoidRootPart root.Anchored = true root.Transparency = 1
	me.Character = real
end
local function sit()
	for _, o in real:GetDescendants() do
		if not o:IsA("AnimationConstraint") then continue end
		local at, a = CFrame.new(o.Attachment0.CFrame.Position), if string.find(o.Name, "Hip") then 1.5 elseif string.find(o.Name, "Knee") then -1.4 elseif string.find(o.Name, "Shoulder") then 1.2 elseif string.find(o.Name, "Elbow") then 0.3 else 0
		local m = Instance.new("Motor6D")
		m.C0, m.C1, m.Part0, m.Part1 = at * CFrame.Angles(a, 0, 0) * at:Inverse() * o.Attachment0.CFrame, o.Attachment1.CFrame, o.Attachment0.Parent, o.Attachment1.Parent
		m.Parent = o.Parent
		o:Destroy()
	end
	for _, p in real:GetDescendants() do if p:IsA("BasePart") then p.Anchored = p == root end end
end
local function emitters(f)
	for _, e in WS:GetDescendants() do
		if e:IsA("ParticleEmitter") and e.Enabled and e.Rate > 0 and e.Parent:IsA("BasePart") and not ((World.indoors or _G.Soft or _G.Warm and e.Parent.Name == "warm") and string.find(e.Texture, "rbxassetid")) then
			local id = emId[e]
			local p = e.Parent
			if not id then
				nextId += 1 id = nextId emId[e] = id
				local k = e.Size.Keypoints
				local tr = e.Transparency.Keypoints
				f.ed[#f.ed + 1] = { id, tint(e.Color):ToHex(), e.Color.Keypoints[#e.Color.Keypoints].Value:ToHex(), r3(k[1].Value), r3(k[#k].Value), r3(tr[1].Value), e.Lifetime.Min, e.Lifetime.Max, e.Speed.Min, e.Speed.Max, e.SpreadAngle.X, r3(e.Acceleration.X), r3(e.Acceleration.Y), r3(e.Acceleration.Z), e.Drag, e.LightEmission, if string.find(e.Texture, "smoke") then 1 else 0 }
			end
			local c, up = p.Position, p.CFrame.UpVector
			f.em[#f.em + 1] = { id, r3(c.X), r3(c.Y), r3(c.Z), r3(p.Size.X), r3(p.Size.Y), r3(p.Size.Z), e.Rate, r3(up.X), r3(up.Y), r3(up.Z) }
		end
	end
end
local function snap(what)
	local cam = WS.CurrentCamera
	local c = { cam.CFrame:GetComponents() }
	for i = 1, 3 do c[i] = r3(c[i]) end for i = 4, 12 do c[i] = math.floor(c[i] * 1e4 + 0.5) / 1e4 end
	local f = { c = c, v = r3(cam.FieldOfView), f = Lighting.Air.Color:ToHex(), s = Lighting.Air.Decay:ToHex(), k = r3(Lighting.ClockTime), ad = {}, mv = {}, rm = {}, ed = {}, em = {}, b = bursts, a = heard, w = blink, d = FPS, r = r3(mod("Rescue").rate or 1) }
	bursts, heard, blink = {}, {}, nil
	local lamp = WS:FindFirstChild("BoLamp", true) or WS:FindFirstChild("ChaseLamp", true) or WS:FindFirstChild("ArriveLamp", true) -- свет сцены спасения и погони, другие огни не пишутся
	if lamp then local p, l = lamp.Position, lamp:FindFirstChildOfClass("PointLight") f.l = { r3(p.X), r3(p.Y), r3(p.Z), r3(l.Brightness), l.Range, l.Color:ToHex() } end
	local back = WS:FindFirstChild("ArriveRim", true)
	if back then local p, l = back.Position, back:FindFirstChildOfClass("PointLight") f.l2 = { r3(p.X), r3(p.Y), r3(p.Z), r3(l.Brightness), l.Range, l.Color:ToHex() } end
	if #tape == 0 then f.b, f.a = {}, {} end -- накопилось до съёмки
	if _G.Mark then _G.Mark(f, partId) end -- пометки для замера вида (check)
	local seen = {}
	-- Сцена вылупления: нарисованный мир, лучи и мягкие частицы. Номер частицам нужен, чтобы облако не мигало от кадра к кадру.
	if (World.hush or 0) > 0 then f.dim = r3(World.hush) end
	if World.indoors or _G.Soft or _G.Warm then -- _G.Soft: мягкие частицы и лучи записать и под открытым небом (сияния), _G.Warm: только у деталей warm (отсвет огня)
		f.x, f.dim = {}, if World.indoors then r3(World.gloom) else 0
		local all = WS:GetDescendants()
		if not World.indoors then all = {} for _, core in mod("Rig").root:GetChildren() do if core.Name == "Aura" or core.Name == "warm" then for _, p in core:GetDescendants() do table.insert(all, p) end end end end
		for _, p in all do
			local n = #f.x
			if dumpArt(p, f.x) and #f.x > n and p:IsA("ParticleEmitter") then
				if not emId[p] then nextId += 1 emId[p] = nextId end
				f.x[#f.x][4].id = emId[p]
			end
		end
	end
	for _, p in WS:GetDescendants() do
		if p:IsA("Model") and p:GetAttribute("Skin") then
			if p.PrimaryPart and p.PrimaryPart.LocalTransparencyModifier >= 1 then continue end -- зверя сцена спрятала
			local one = {}
			dumpParts({ GetDescendants = function() return { p } end }, one)
			local row = one[1]
			if not row then continue end -- вышел за край записи
			local id = partId[p]
			if id and partWas[p].look ~= row[4] then f.rm[#f.rm + 1] = id id = nil end -- сменил окрас (Arrive.guise)
			partWas[p] = { look = row[4] }
			if not id then nextId += 1 id = nextId partId[p] = id f.ad[#f.ad + 1] = { id, row[1], 0, row[3], row[4], row[5], row[6], row[7] } end
			seen[p] = true
			local flat = {}
			for name, w in row[2] do flat[name] = w end
			f.mv[#f.mv + 1] = { id, flat, row[7], r3(row[3]) } -- row[7]: какие части светятся, глаза закрываются и открываются
		elseif p:IsA("BasePart") and p.ClassName ~= "Terrain" and p.Transparency < 1 and (p.Position - cam.CFrame.Position).Magnitude < (_G.Near or 1300) then
			local up = p:FindFirstAncestorWhichIsA("Model")
			if up and up:GetAttribute("Skin") then continue end
			-- Долго стоявшее на месте при записи сияний проверяю раз в 15 кадров: иначе облаку не хватает времени.
			local old = partWas[p]
			if _G.Soft and old and (old.same or 0) > 3 and (#tape + (partId[p] or 0)) % 15 ~= 0 then seen[p] = true continue end
			local x = { p.CFrame:GetComponents() }
			for i = 1, 3 do x[i] = r3(x[i]) end for i = 4, 12 do x[i] = math.floor(x[i] * 1000 + 0.5) / 1000 end
			local kind = (p.Name == "SnowHead" or p.Name == "Head" and p.Parent:FindFirstChildOfClass("Humanoid")) and "h" or p:IsA("MeshPart") and (((string.sub(p.Parent.Name, 1, 5) == "blot_" or string.sub(p.Parent.Name, 1, 5) == "dome_" or _G.Tint and (p.Parent.Name == "snowball" or p.Parent.Name == "ask2_leaf")) and p.TextureID == "" and "t:" or "m:") .. p.Parent.Name .. "/" .. p.Name) or p:IsA("WedgePart") and "w" or p:IsA("CornerWedgePart") and "k" or (p:IsA("Part") and p.Shape == Enum.PartType.Cylinder) and "c" or (p:FindFirstChildOfClass("SpecialMesh") or p:IsA("Part") and p.Shape == Enum.PartType.Ball) and "o" or "b"
			local look = `{p.Size.X:: any}{p.Size.Y}{p.Size.Z}{p.Color:ToHex()}{r3(clear(p))}`
			local id = partId[p]
			local pos = table.concat(x, ",")
			seen[p] = true
			if not id or partWas[p].look ~= look then
				if not id then nextId += 1 id = nextId partId[p] = id end
				f.ad[#f.ad + 1] = { id, kind, x, { r3(p.Size.X), r3(p.Size.Y), r3(p.Size.Z) }, p.Color:ToHex(), r3(clear(p)), p.Material == Enum.Material.Neon and 1 or 0 }
				partWas[p] = { look = look, pos = pos }
			elseif partWas[p].pos ~= pos then
				partWas[p].pos, partWas[p].same = pos, 0
				f.mv[#f.mv + 1] = { id, x }
			else partWas[p].same = (partWas[p].same or 0) + 1 end
		end
	end
	for p, id in partId do if not seen[p] then f.rm[#f.rm + 1] = id partId[p] = nil partWas[p] = nil end end
	emitters(f)
	table.insert(tape, H:JSONEncode(f))
end
local function cut(name) table.insert(tape, H:JSONEncode({ cut = name })) end
local function tapeOut()
	local z = Enc:CompressBuffer(buffer.fromstring(table.concat(tape, "\n")), Enum.CompressionAlgorithm.Zstd, 12)
	return buffer.tostring(Enc:Base64Encode(z))
end
-- Автопилот для клипов: ведёт сани в проезды и к диким зверям, как живой игрок. Руль в игре теперь кнопка (раз нажал, перескочил на полосу): доля вместо нажатия дёргала сани каждый кадр.
local Sim, Zones = require(Shared.Sim), require(Shared.Zones)
local Controls = mod("Controls")
local s
do local old = Sim.new Sim.new = function(...) s = old(...) return s end end
local press = {}
local SEEN = { l_steer = true, l_jump = true, l_mush = true, l_roller = true, l_swing = true, l_pulse = true, l_drop = true, l_mud = true, l_bounce = true, l_ramp = true, l_egg = true, l_power = true, l_wild = true }
Controls.read = function()
	local target, best = 0, nil
	for i = math.max(0, math.floor(s.d / 200)), math.floor((s.d + 170) / 200) do for _, it in Sim.chunk(s, i) do
		if it.d > s.d + 4 and it.d < s.d + 130 and (it.kind == "block" or it.kind == "roller" or it.kind == "swing" or it.kind == "drop" or it.kind == "pulse") and not s.taken[it.id] and (not best or it.d < best.d) then best = it end
	end end
	if s.wild then target = s.wild.x elseif best then
		local bs = -1e9
		for x = -20, 20, 2 do local clear = 99
			for _, it in Sim.chunk(s, math.floor(best.d / 200)) do if it.kind ~= "coin" and math.abs(it.d - best.d) < 8 and it.kind ~= "egg" and it.kind ~= "ramp" and it.kind ~= "gap" and it.kind ~= "boost" then clear = math.min(clear, math.abs(Sim.itemX(it, s.t + (it.d - s.d) / s.v) - x) - it.r) end end
			local sc = math.min(clear, 7) * 12 - math.abs(x - s.x) - math.abs(x) * 0.1 if sc > bs then bs, target = sc, x end end
	end
	local p = press press = {}
	return { steer = p.steer or Sim.toward(s, target), jump = p.jump or false, nitro = p.nitro or false }
end
local function setup(list, sled, speed)
	sit()
	Hud.init() Windows.init()
	local pets, t = team(list)
	State.set(state({ speed = speed or 9000, pets = pets, team = t, best = 0, runs = 9, sleds = { sled_start = true, [sled] = true }, sled = sled, settings = SEEN }))
end
local function roll(sec, record) for _ = 1, math.floor(sec * FPS + 0.5) do frame(1 / FPS, false) if record then snap() end end end
-- Ракурс для ролика: точка и взгляд в координатах трассы относительно саней.
local Track3 = mod("Path")
local function look(d, x, y, d2, x2, y2, fov)
	local cam = WS.CurrentCamera
	cam.CFrame = CFrame.lookAt(Track3.frame(s.d + d, x, y).Position, Track3.frame(s.d + d2, x2, y2).Position) * FxRec.shakeOffset(0)
	cam.FieldOfView = fov
end
-- Монеты, яйца и заряды пролетают сквозь объектив: там, где снимаем вплотную, их с дороги убираем.
local TV = mod("TrackView")
local function bare()
	for i = math.max(0, s.d // 200), (s.d + 500) // 200 do for _, it in Sim.chunk(s, i) do
		if it.kind == "coin" or it.kind == "egg" or it.kind == "power" or it.kind == "rage" then TV.take(it.id) end
	end end
end
-- Дорога чистая и на вид, и для саней: в игре это делают порознь TrackView и Sim.
local function wipe(from, to)
	TV.open(from, to)
	for i = math.max(0, from // 200), to // 200 do for _, it in Sim.chunk(s, i) do
		if it.d > from and it.d < to and it.kind ~= "coin" and it.kind ~= "egg" and it.kind ~= "ramp" and it.kind ~= "gap" then s.taken[it.id] = true end
	end end
end
-- Пометки для замера вида (check.js): где хранитель и дорога.
local GuardM = mod("Guard")
_G.Mark = function(f, ids)
	if not s then return end
	f.g = GuardM.rig and ids[GuardM.rig.model] or 0
	f.q, f.y = {}, r3(Track3.frame(s.d, 0, 0).Y)
	for _, d in { 30, 50, 75, 105, 140 } do for x = -16, 16, 8 do local p = Track3.frame(s.d + d, x, 1).Position f.q[#f.q + 1] = { r3(p.X), r3(p.Y), r3(p.Z) } end end
	-- высота дороги под каждым зверем: по расстоянию вдоль трассы
	f.h = {} for i = -12, 34 do local p = Track3.frame(s.d + i * 8, 0, 0).Position f.h[#f.h + 1] = { r3(p.Z), r3(p.Y), r3(p.X) } end
	f.n = { r3(s.d), r3(s.x), r3(s.lead) }
	local at = Track3.frame(s.d - GuardM.lead - 4, GuardM.x, 0).Position
	f.o = { r3(at.X), r3(at.Y), r3(at.Z), r3(GuardM.x - s.x) } -- где тело хранителя
end
