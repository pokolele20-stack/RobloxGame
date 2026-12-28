-- Замысел «Одеяло» (docs/together.md): последние лоскуты прилетают, вчетвером набрасывают, король йети зевает, валится и засыпает. Только для выбора, в игре этого нет.
-- SCENE=quilt strip.sh film_cam. Одеяло временное: плоские бруски, посчитанные по поверхности.
local Kit, Y3, Double, Rules, Fx = mod("IntroKit"), mod("DozeYeti"), mod("Double"), require(Shared.Doze), mod("Fx")
local Y, K, palm, pi = Rules.AT, Rules.K, Kit.palm, math.pi
local sin, cos, abs, exp, clamp = math.sin, math.cos, math.abs, math.exp, math.clamp
local ease = Kit.ease
local FALL = 6.2 -- сел на снег: главный миг
base = Y
VIEW = { cam = { V3(-34, 17, -70), V3(0, 9, -22), 50 }, side = { V3(52, 12, -40), V3(0, 10, -14), 52 } }
WS:SetAttribute("YetiEvent", now + 999)
stand(real, CF(0, -300, 0))
local t = -1.6

---------------------------------------------------------------------------
-- Король: ключи поз, мерки лепки
---------------------------------------------------------------------------
local OPEN, FIST, SOFT = { 0.1, 0.1, 0.1, 0.1, 0.1 }, { 0.95, 0.95, 0.95, 0.95, 0.9 }, { 0.4, 0.45, 0.45, 0.4, 0.5 }
local FL, FR = CF(-4.4, 1.3, 3.6) * A(0, 0.25, 0), CF(4.4, 1.3, 3.6) * A(0, -0.25, 0)
local SIT = Y3.SIT
local up, back = V3(0, 1, 0), V3(0, 0, 1)
local function grip(x, y, z) return palm(V3(x, y, z), V3(-x * 0.06, 0, 1), V3(-x * 0.1, 1, 0.1)) end
local function pose(o) local p = { p = V3(), r = V3(), chest = V3(), neck = V3(), head = V3(), jaw = 0.15, FL = FL, FR = FR, knee = 0.4, lid = { 0.3, 0.3 }, brow = { -0.5, -0.5 }, beard = V3(), cape = V3(), gL = SOFT, gR = SOFT, eL = V3(-1, -0.1, 0.3), eR = V3(1, -0.1, 0.3), HL = palm(V3(-6.6, 1.2, -6.4), V3(0, -1, 0), V3(0.2, 0, -1)), HR = palm(V3(6.6, 1.2, -6.4), V3(0, -1, 0), V3(-0.2, 0, -1)) } for k, v in o do p[k] = v end return p end
local function seat(o) local p = { FL = SIT.FL, FR = SIT.FR, knee = SIT.knee, p = SIT.p, r = SIT.r, chest = SIT.chest, neck = V3(-0.3, 0, 0), head = V3(-0.2, 0, 0) } for k, v in o do p[k] = v end return pose(p) end
local RUB = pose({ HR = palm(V3(2.6, 10.6, -10.6), V3(-0.3, 0.1, 1), V3(-0.8, 0.6, 0)), gR = FIST, neck = V3(-0.15, 0, 0.1), head = V3(-0.1, 0.1, 0.16), lid = { 0.55, 1 }, jaw = 0.35 })
local KEYS = {
	{ -2, RUB }, { 1.5, RUB },
	{ 2.0, pose({ neck = V3(0.05, 0, 0), head = V3(0.05, 0, -0.1), lid = { 0, 0 }, brow = { 0.6, 0.6 }, jaw = 0.1 }) },
	{ 2.7, pose({ p = V3(0, -0.7, 0.4), chest = V3(-0.1, 0, 0), neck = V3(0.1, 0, 0), HL = palm(V3(-5.4, 4.5, -9), V3(0.3, 0.3, -1), V3(-0.2, 1, 0)), HR = palm(V3(5.4, 4.5, -9), V3(-0.3, 0.3, -1), V3(0.2, 1, 0)), gL = OPEN, gR = OPEN, lid = { 0, 0 }, brow = { 0.9, 0.9 }, jaw = 0.45 }) },
	{ 3.25, pose({ p = V3(0, 0.7, -0.3), chest = V3(0.2, 0, 0), neck = V3(0.4, 0, 0), head = V3(0.25, 0, 0), HL = palm(V3(-5.6, 13, -10), V3(0.2, 0, -1), V3(0, 1, 0)), HR = palm(V3(5.6, 13, -10), V3(-0.2, 0, -1), V3(0, 1, 0)), gL = OPEN, gR = OPEN, lid = { 0, 0 }, brow = { 1, 1 }, jaw = 0.6 }) },
	{ 3.62, pose({ p = V3(0, -0.9, 0.2), chest = V3(-0.12, 0, 0), HL = grip(-4.4, 9.6, -10.4), HR = grip(4.4, 9.6, -10.4), gL = FIST, gR = FIST, lid = { 0.1, 0.1 }, brow = { 0.6, 0.6 }, jaw = 0.2 }) },
	{ 4.2, pose({ p = V3(0.3, 0, 0), chest = V3(0, 0, 0.06), neck = V3(-0.05, 0.1, 0.2), head = V3(-0.1, 0.1, 0.3), HL = grip(-2.4, 9.3, -10.6), HR = grip(2.8, 9.8, -10.4), gL = FIST, gR = FIST, lid = { 0.8, 0.8 }, brow = { -0.7, -0.7 }, jaw = 0.12 }) },
	{ 4.95, pose({ p = V3(0, 0.6, 0.5), r = V3(0.08, 0, 0), chest = V3(0.24, 0, 0), neck = V3(0.45, 0, 0), head = V3(0.4, 0, 0), HL = grip(-3.4, 9.4, -9.8), HR = grip(3.4, 9.4, -9.8), gL = FIST, gR = FIST, lid = { 1, 1 }, brow = { 0.9, 0.9 }, jaw = 1.05, beard = V3(0.4, 0, 0) }) },
	{ 5.3, pose({ p = V3(0, 0.5, 0.5), r = V3(0.08, 0, 0), chest = V3(0.22, 0, 0), neck = V3(0.42, 0, 0), head = V3(0.36, 0, 0.05), HL = grip(-3.4, 9.2, -9.8), HR = grip(3.4, 9.2, -9.8), gL = FIST, gR = FIST, lid = { 1, 1 }, brow = { 0.7, 0.7 }, jaw = 0.9, beard = V3(0.4, 0, 0) }) },
	{ 5.68, pose({ p = V3(0, -0.4, -0.8), r = V3(-0.1, 0, 0.05), chest = V3(-0.1, 0, 0), neck = V3(-0.35, 0, 0.1), head = V3(-0.4, 0, 0.1), HL = grip(-3.2, 7.2, -10.2), HR = grip(3.2, 7.2, -10.2), gL = FIST, gR = FIST, lid = { 1, 1 }, brow = { -0.5, -0.5 }, jaw = 0.1 }) },
	{ 5.95, pose({ p = V3(0, 0.2, 1.4), r = V3(0.22, 0, -0.04), chest = V3(0.12, 0, 0), neck = V3(0.1, 0, 0), head = V3(0.25, 0, 0), FL = CF(-4.6, 1.5, 1.4) * A(0.3, 0.2, 0), FR = CF(4.6, 2.2, -0.4) * A(0.6, -0.2, 0), HL = grip(-3.6, 9, -9), HR = grip(3.6, 9, -9), gL = FIST, gR = FIST, lid = { 0.7, 0.7 }, brow = { 0.3, 0.3 }, jaw = 0.3, knee = 1 }) },
	{ FALL, seat({ p = V3(0, -6, 2.4), r = V3(0.6, 0, 0), chest = V3(-0.25, 0, 0), neck = V3(-0.55, 0, 0), head = V3(-0.5, 0, 0), FL = CF(-5.4, 4.6, -7) * A(1.7, 0.42, 0), FR = CF(5.4, 4.9, -7) * A(1.7, -0.42, 0), HL = grip(-4, 6, -8.4), HR = grip(4, 6, -8.4), gL = FIST, gR = FIST, lid = { 1, 1 }, jaw = 0.75, brow = { 0.6, 0.6 }, beard = V3(-0.6, 0, 0) }) },
	{ FALL + 0.24, seat({ p = V3(0, -4, 2.2), r = V3(0.8, 0, 0), chest = V3(0.1, 0, 0), neck = V3(-0.1, 0, 0), head = V3(0.1, 0, 0), HL = grip(-3.6, 8, -8), HR = grip(3.6, 8, -8), gL = FIST, gR = FIST, lid = { 0.75, 0.75 }, jaw = 0.4, brow = { 0.5, 0.5 }, beard = V3(0.5, 0, 0) }) },
	{ FALL + 0.55, seat({ p = V3(0, -5.3, 2.2), HL = grip(-3.4, 5.4, -8.2), HR = grip(3.4, 5.4, -8.2), gL = FIST, gR = FIST, lid = { 0.8, 0.8 }, jaw = 0.15 }) },
	{ 7.3, seat({ neck = V3(-0.3, 0, -0.06), head = V3(-0.25, 0, -0.1), HL = grip(-4.8, 3.6, -8.6), HR = grip(4.8, 3.6, -8.6), gL = FIST, gR = FIST, lid = { 0.85, 0.85 }, jaw = 0.12 }) },
	{ 7.75, seat({ p = V3(0, -4.8, 2.2), chest = V3(0, 0, 0), neck = V3(-0.35, 0, 0.05), head = V3(-0.3, 0, 0.08), HL = grip(-5.4, 5.9, -8.8), HR = grip(5.4, 5.9, -8.8), gL = FIST, gR = FIST, lid = { 0.95, 0.95 }, brow = { -0.8, -0.8 }, jaw = 0.05 }) },
	{ 8.5, seat({ neck = V3(-0.46, 0, 0.06), head = V3(-0.4, 0.06, 0.12), HL = grip(-5.4, 4.6, -8.8), HR = grip(5.4, 4.6, -8.8), gL = FIST, gR = FIST, lid = { 1, 1 }, brow = { -0.8, -0.8 }, jaw = 0.1 }) },
	{ 20, seat({ neck = V3(-0.46, 0, 0.06), head = V3(-0.4, 0.06, 0.12), HL = grip(-5.4, 4.6, -8.8), HR = grip(5.4, 4.6, -8.8), gL = FIST, gR = FIST, lid = { 1, 1 }, brow = { -0.8, -0.8 }, jaw = 0.1 }) },
}
local put
local LAG = { chest = 0.04, neck = 0.08, head = 0.11, jaw = 0.03, beard = 0.14, cape = 0.16, lid = 0.02 }
local function king()
	local p = Kit.pose(KEYS, t, LAG)
	local rub = 1 - ease((t - 1.4) / 0.4)
	p.HR += V3(0.45 * sin(t * 15), 0.3 * cos(t * 15), 0) * rub
	p.head += V3(0, 0, 0.05 * sin(t * 15)) * rub
	p.p += V3(0.35 * sin(t * 3.4), 0.16 * abs(sin(t * 3.4)), 0) * rub
	local sway = ease((t - 3.8) / 0.4) * (1 - ease((t - 4.7) / 0.3)) -- млеет, прижав одеяло
	p.p += V3(0.5 * sin(t * 4.6), 0, 0) * sway
	p.neck += V3(0, 0, 0.1 * sin(t * 4.6)) * sway
	local sleep = ease((t - 8.3) / 0.8)
	local b = sin(t * 2 * pi / Y3.BREATH)
	p.p += V3(0, 0.22 * b, 0) * sleep
	p.head += V3(0.05 * b, 0, 0) * sleep
	p.HL += V3(0, 0.25 * b, 0) * sleep
	p.HR += V3(0, 0.25 * b, 0) * sleep
	for i, side in { "L", "R" } do -- пальцы ног шевелятся, торчат из-под одеяла
		local w = ease((t - 7.7) / 0.3) * (1 - ease((t - 9) / 0.5))
		p["F" .. side] = p["F" .. side] * A(0.2 * sin(t * 12 + i * 2) * w, 0, 0.14 * sin(t * 9 + i) * w)
	end
	put(Camp.yeti, Y, p)
end
-- Короля здесь ведёт только сцена: и когда он не спит (Animator), и во сне (DozeYeti).
put = Y3.put
Y3.put = function() king() end
do local Animator = mod("Animator") local old = Animator.step Animator.step = function(rig, ...) if rig == Camp.yeti then king() return end return old(rig, ...) end end

---------------------------------------------------------------------------
-- Одеяло: поверхность от места лоскута a (поперёк, -1..1) и b (от верхнего края, 0..1). Длины в studs, оси места
---------------------------------------------------------------------------
local W, L, NX, NZ = 15, 26, 8, 6
local function along(path, s) -- ломаная по длине
	for i = 1, #path - 1 do local d = (path[i + 1] - path[i]).Magnitude if s <= d or i == #path - 1 then return path[i]:Lerp(path[i + 1], s / d) end s -= d end
	return path[#path]
end
local function flat(a, b) return V3(a * W, 0.35, -25 - b * L) end
local function hands() local o = Y:Inverse() local l, r = o * Camp.yeti:node("ArmL3").Position, o * Camp.yeti:node("ArmR3").Position return l, r end
local function hang(a, b)
	local l, r = hands()
	local top = l:Lerp(r, clamp(a * 0.5 + 0.5, 0.1, 0.9)) + V3(0, 1.5 - 2.4 * (1 - a * a) - 2.6 * math.max(0, abs(a) - 0.55), -1.9)
	local s, h = b * L, math.max(top.Y - 0.35, 1)
	local wide = a * W * (0.42 + 0.42 * ease(b * 1.3))
	local x = top.X * (1 - ease(b * 2.4)) + wide * ease(b * 2.4)
	local fold = 0.7 * sin(a * 9) * (0.4 + b)
	if s < h then return V3(x, top.Y - s, top.Z - 0.1 * s + fold) end
	return V3(x, 0.35, top.Z - 0.1 * h - (s - h) + fold * 0.3)
end
local PATH = { V3(0, 10.2, -15.2), V3(0, 8.4, -15.8), V3(0, 8.7, -17.4), V3(0, 8.2, -19.8), V3(0, 0.4, -21.6), V3(0, 0.35, -60) }
local function drape(a, b)
	local slide = 4 * (1 - ease((t - 7.35) / 0.4)) -- сначала по грудь, потом до носа
	local p = along(PATH, b * L * 0.97 + slide)
	local side = ease((abs(a) - 0.62) / 0.36)
	local lump = 0.5 * exp(-((a * W - 8.4) ^ 2 + (p.Z + 18) ^ 2) / 14) + 0.5 * exp(-((a * W + 8.4) ^ 2 + (p.Z + 18) ^ 2) / 14)
	local breath = 0.4 * sin(t * 2 * pi / Y3.BREATH - 0.4) * ease((t - 8.3) / 0.8) * (1 - side) * (1 - ease(b * 1.6))
	return V3(a * W * (0.97 - 0.02 * side), math.max(0.35, (p.Y + 1.6 * lump + breath - 0.5 * (1 - lump) * cos(a * 6) * (if p.Y > 1 then 1 else 0)) * (1 - side)), p.Z)
end
local GRAB, HEAVE, GO, CATCH = 1.9, 2.55, 2.85, 3.62
local function surface(a, b)
	local p = flat(a, b)
	-- Подняли за края: середина провисает; потом рывок вверх, и ткань встаёт куполом.
	local lift = ease((t - GRAB) / 0.3)
	local dip = ease((t - 2.3) / 0.2) * (1 - ease((t - HEAVE) / 0.16))
	local rise = ease((t - HEAVE) / 0.3)
	local edge = math.max(abs(a), abs(b * 2 - 1)) ^ 2
	local h = lift * (0.5 + 2.4 * edge) - 1.3 * dip * edge + rise * (3.6 + 6.5 * (1 - edge))
	p += V3(-a * 1.2 * lift, h, 0)
	if t > GO then
		local late = (1 - b) * 0.0 + b * 0.22 -- верхний край впереди, хвост отстаёт
		local u = clamp((t - GO - late) / (CATCH - GO), 0, 1)
		local q = hang(a, b)
		local w = ease(u) * 0.6 + u * 0.4
		p = p:Lerp(q, w) + V3(0, 9 * sin(pi * u) * (1 - 0.4 * b) + 1.1 * sin(b * 7 - t * 14) * sin(pi * u), 0)
	end
	if t > FALL - 0.1 then
		local late = 0.04 + 0.28 * b + 0.12 * abs(a)
		local u = clamp((t - FALL - late) / 0.42, 0, 1)
		p = p:Lerp(drape(a, b), ease(u)) + V3(0, 3.4 * sin(pi * u) * (0.4 + 0.6 * b), 0) -- от удара подлетает и опускается
	end
	return V3(p.X, math.max(p.Y, 0.35), p.Z)
end
local HUES = { "FF4D5E", "35A2FF", "FFE23D", "3FDC5A", "FF62B0", "8A4DFF", "FF9A1F", "2EC4F0" }
local FACES = { { "F5CD30", "1D74D8" }, { "FFD8A8", "E05A3A" }, { "C68642", "2B2B4A" }, { "FFD8A8", "F2D06B" } }
local folder = Instance.new("Folder") folder.Name = "Quilt" folder.Parent = Rig.root
local function part(size, hex) local p = Instance.new("Part") p.Anchored, p.Size, p.Color, p.Material, p.Parent = true, size, Color3.fromHex(hex), Enum.Material.SmoothPlastic, folder return p end
local patches = {}
for i = 1, NX do for j = 1, NZ do
	local w, l = W * 2 / NX, L / NZ
	local one = { a = -1 + (i - 0.5) * 2 / NX, b = (j - 0.5) / NZ, bits = {} }
	table.insert(one.bits, { part(V3(w + 0.1, 0.4, l + 0.1), "FFFFFF"), CF() })
	table.insert(one.bits, { part(V3(w * 0.86, 0.5, l * 0.86), HUES[(i * 3 + j * 5) % #HUES + 1]), CF() })
	if (i + j * 2) % 3 == 0 then -- лицо того, кто принёс
		local f = FACES[(i + j) % #FACES + 1]
		table.insert(one.bits, { part(V3(1.9, 0.62, 1.9), f[1]), CF(0, 0, 0.2) })
		table.insert(one.bits, { part(V3(2.1, 0.66, 0.7), f[2]), CF(0, 0, -0.85) })
		for k = -1, 1, 2 do table.insert(one.bits, { part(V3(0.28, 0.7, 0.42), "1F1B4B"), CF(0.42 * k, 0, 0.3) }) end
	end
	if i == 3 and j == 4 then one.from, one.at = V3(-60, 26, -90), 0.55 elseif i == 6 and j == 3 then one.from, one.at = V3(55, 30, -95), 1.05 end
	table.insert(patches, one)
end end
local function cloth()
	for n, one in patches do
		local e = 0.02
		local c = surface(one.a, one.b)
		local du, dv = surface(one.a + e, one.b) - surface(one.a - e, one.b), surface(one.a, one.b + e) - surface(one.a, one.b - e)
		local x, z = du.Unit, dv.Unit
		local y = -x:Cross(z)
		if y.Magnitude < 0.1 then y = up end
		y = y.Unit
		if y.Y < 0 and y.Z > 0 then y = -y end
		local at = CFrame.fromMatrix(c + y * 0.03 * (n % 3), x, y, x:Cross(y))
		if one.from then
			local u = clamp((t - one.at + 0.75) / 0.75, 0, 1) -- прилетает кувырком, шлёпается и пружинит
			local v = t - one.at
			at = (at.Rotation * A(8 * (1 - u), 0, 5 * (1 - u))) + (one.from:Lerp(at.Position, u) + V3(0, 14 * sin(pi * u) + (if v > 0 then 1.2 * exp(-v * 7) * abs(sin(v * 16)) else 0), 0))
			if u >= 1 and not one.done then one.done = true Fx.burst(Y * CF(c) * CF(0, 1, 0), 10, { color = Color3.new(1, 1, 1), size = 1.6, life = 0.4, speed = 18 }) end
		end
		for _, b in one.bits do b[1].CFrame = Y * at * b[2] end
	end
end

---------------------------------------------------------------------------
-- Четверо: держат за края, подбрасывают, от удара подлетают
---------------------------------------------------------------------------
local LOOKS = { { "F5CD30", "1D74D8", "2B2B4A" }, { "FFD8A8", "E05A3A", "3A3F63" }, { "C68642", "3FA35A", "2B2B4A" }, { "FFD8A8", "8A4DFF", "5A3A2E" } }
local crew = {}
for i, c in LOOKS do
	local m = human({ Head = c[1], LeftArm = c[2], RightArm = c[2], Torso = c[2], LeftLeg = c[3], RightLeg = c[3] }, false)
	m.Parent = WS
	local d = Double.cast(m) m.Parent = nil
	d.soft = 1
	local s, b = if i % 2 == 1 then -1 else 1, if i <= 2 then 0.22 else 0.86
	crew[i] = { d = d, s = s, b = b, home = V3(s * (W + 2.2), 0, -25 - b * L), seed = i * 1.7 }
end
local function people()
	for i, one in crew do
		local d, s = one.d, one.s
		local at, face = one.home, V3(-s, 0, 0.25)
		local p = { hip = { 0, 0 }, knee = { 0, 0 }, arm = { 0.1, 0.1 }, fold = 0.25, lean = 0, neck = 0.1, splay = 0.12, hop = 0, fall = 0, turn = 0 }
		local function add(w, q) for k, v in q do if type(v) == "table" then p[k] = { p[k][1] + (v[1] - p[k][1]) * w, p[k][2] + (v[2] - p[k][2]) * w } else p[k] += (v - p[k]) * w end end end
		-- Ждут, подпрыгивают, когда лоскут встал на место.
		for _, w in { 0.55, 1.05 } do local v = t - w - 0.03 * i if v > 0 and v < 0.45 then add(sin(pi * v / 0.45), { arm = { 2.7, 2.7 }, hop = 1.1 }) end end
		add(ease((t - GRAB + 0.15) / 0.3), { hip = { 0.9, 0.9 }, knee = { 1.3, 1.3 }, arm = { 1.1, 1.1 }, lean = 0.5, fold = 0.2 })
		add(ease((t - GRAB - 0.1) / 0.25), { hip = { 0.35, 0.35 }, knee = { 0.6, 0.6 }, arm = { 1.0, 1.0 }, lean = 0.15 })
		add(ease((t - 2.3) / 0.2), { hip = { 1.1, 1.1 }, knee = { 1.7, 1.7 }, arm = { 0.7, 0.7 }, lean = 0.45 })
		local up_ = ease((t - HEAVE - 0.012 * i) / 0.18)
		add(up_, { hip = { -0.1, 0.1 }, knee = { 0.1, 0.1 }, arm = { 3.0, 3.0 }, fold = 0.1, lean = -0.2, neck = 0.5, tip = nil })
		p.hop += 1.7 * sin(pi * clamp((t - HEAVE - 0.1) / 0.5, 0, 1))
		add(ease((t - 3.4 - 0.05 * i) / 0.4), { hip = { 0, 0 }, knee = { 0, 0 }, arm = { 0.2, 0.2 }, fold = 0.9, lean = -0.05, neck = 0.45 })
		-- Смотрят на короля; когда он качнулся, пятятся.
		local w = ease((t - 3.1) / 0.5)
		face = face:Lerp((V3(0, 0, -8) - at).Unit, w)
		local flee = ease((t - 5.6 - 0.06 * i) / 0.5)
		at += V3(s * 1, 0, if i <= 2 then -9 else 1.5) * flee
		add(sin(pi * clamp((t - 5.6 - 0.06 * i) / 0.6, 0, 1)), { hip = { 0.6, -0.4 }, knee = { 0.8, 0.3 }, arm = { 1.6, 1.2 }, lean = -0.25 })
		-- Удар: земля подбрасывает всех, ближних раньше и выше.
		local far = at.Magnitude
		local v = t - FALL - (far - 25) / 110
		local tall, long = 7.6 - far * 0.06, 0.8
		if v > 0 and v < long then
			local u = v / long
			p.hop += tall * 4 * u * (1 - u)
			add(ease(u * 6) * (1 - ease((u - 0.85) / 0.15)), { arm = { 2.6 + 0.4 * sin(v * 26 + i), 2.5 + 0.4 * cos(v * 24 + i) }, hip = { 0.7 * sin(v * 15 + i), -0.7 * sin(v * 15 + i) }, knee = { 0.9, 0.9 }, splay = 0.6, fall = 0.25 * sin(u * pi) * (if i % 2 == 0 then 1 else -1), neck = 0.3 })
			at += V3(s * 1.5, 0, 0) * u
		elseif v >= long then
			at += V3(s * 1.5, 0, 0)
			local q = v - long
			local squat = exp(-q * 6) * cos(q * 11)
			add(clamp(squat, 0, 1), { hip = { 1.2, 1.2 }, knee = { 1.9, 1.9 }, arm = { 0.9, 0.9 }, lean = 0.45 })
			-- Уснул: на цыпочках подходят поближе, руки у груди.
			local near = ease((t - 8 - 0.12 * i) / 1.3)
			at = at:Lerp(V3(s * (if i <= 2 then 17.5 else 13), 0, if i <= 2 then -24 else -31), near)
			local walk = sin(pi * clamp((t - 8 - 0.12 * i) / 1.3, 0, 1))
			local st = sin((t + i) * 11)
			add(walk, { hip = { 0.5 * st, -0.5 * st }, knee = { 0.35 + 0.45 * math.max(0, st), 0.35 + 0.45 * math.max(0, -st) }, arm = { 1.2, 1.2 }, fold = 1.3, lean = 0.2 })
			add(ease((t - 9.5) / 0.4), { arm = { 1.35, 1.35 }, fold = 1.75, splay = -0.1, neck = 0.35 + 0.05 * sin(t * 2 + i) })
			face = (V3(0, 0, -8) - at).Unit
		end
		Double.mode(d, "stand", 1 / 30)
		Double.act(d, Y * CFrame.lookAt(at, at + V3(face.X, 0, face.Z)), p)
	end
end

---------------------------------------------------------------------------
-- Камера и миги
---------------------------------------------------------------------------
local CAM = {
	{ -2, { e = V3(-21, 14, -66), l = V3(0, 10, -24), f = 58 } }, { 0, { e = V3(-20, 13.5, -65), l = V3(0, 10, -24), f = 58 } }, { 2.3, { e = V3(-16, 9, -64), l = V3(0, 11, -24), f = 58 } },
	{ 3.5, { e = V3(-13, 9, -62), l = V3(0, 16, -16), f = 58 } }, { 4.9, { e = V3(-8, 12, -52), l = V3(0, 16, -10), f = 54 } }, { 5.7, { e = V3(-13, 12, -64), l = V3(0, 12, -14), f = 58 } },
	{ 6.6, { e = V3(-12, 11, -63), l = V3(0, 9.5, -16), f = 58 } }, { 7.7, { e = V3(-9, 15, -54), l = V3(0, 10, -14), f = 52 } }, { 9, { e = V3(-5, 16, -50), l = V3(0, 10.5, -14), f = 52 } }, { 20, { e = V3(6, 17, -52), l = V3(0, 10.5, -14), f = 52 } },
}
local thud = false
table.insert(tickers, function(dt)
	t += dt
	local c = Kit.pose(CAM, t)
	local k = if t > FALL then exp(-(t - FALL) * 5) else 0
	VIEW.cam[1], VIEW.cam[2], VIEW.cam[3] = c.e + V3(1.4 * sin(t * 61), 1.8 * cos(t * 73), 0) * k, c.l + V3(1.2 * cos(t * 57), 1.6 * sin(t * 67), 0) * k, c.f
	if t >= FALL and not thud then
		thud = true
		for n = 0, 13 do local a = n / 14 * 2 * pi Fx.burst(Y * CF(15 * sin(a), 1.2, -4 - 13 * cos(a)), 7, { color = Color3.new(1, 1, 1), size = 6, life = 0.9, speed = 30, smoke = true }) end
		for n = -2, 2 do Fx.burst(Y * CF(n * 8, 1, -20), 12, { color = Color3.fromHex("DDF1FF"), size = 1.4, life = 0.8, speed = 48 }) end
	end
	if t > 8.4 and WS:GetAttribute("YetiEvent") > now then WS:SetAttribute("YetiEvent", 0) end
end)
do local old = Place.pose Place.pose = function(dt) old(dt) king() Rig.flush() cloth() people() end end
warmup() clearFar(Y.Position, 90)
t = -0.2 thud = false
for _, one in patches do one.done = false end
for _, m in Rig.root:GetDescendants() do if m:IsA("BasePart") and string.find(m.Parent.Name, "doze_") and not string.find(m.Parent.Name, "cap") and not string.find(m.Parent.Name, "hat") then m.Transparency = 1 end end
run(11)
return tapeOut()
