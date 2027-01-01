-- Походка зверя во дворе сбоку, каждый кадр: шаг, бег, прыжок. SCENE=yardgait strip.sh gait_<зверь>_<go|walk|run|leap|all>[_a<уровень>]. Путь прямой, тело ведёт настоящий YardLife.
-- Вместе с записью считает по правилу «Живое тело»: пятка над тазом, опора не едет, лапа не уходит из-под тела. num тоже годится.
local arg = "--ARG"
local mode = string.match(arg, "_(walk)") or string.match(arg, "_(run)") or string.match(arg, "_(leap)") or string.match(arg, "_(go)") or "all"
local s = string.gsub(string.gsub(arg, "^gait_", ""), "_" .. mode .. ".*$", "")
local V3, CF, FLAT = Vector3.new, CFrame.new, Vector3.new(1, 0, 1)
local Life, Rules, Walk, Acting = mod("YardLife"), require(Shared.Yard), require(Shared.Walk), mod("Acting")
env.view = Vector2.new(640, 480)
char:Destroy() for _, o in WS:GetChildren() do if o:IsA("BasePart") and o.ClassName ~= "Terrain" then o:Destroy() end end
for _, o in Rig.root:GetChildren() do o:Destroy() end
for _, g in gui:GetChildren() do if g:IsA("ScreenGui") then g.Enabled = false end end
local function slab(size, at, hex) local p = Instance.new("Part") p.Size, p.CFrame, p.Anchored, p.Color = size, at, true, Color3.fromHex(hex) p.Parent = WS end
local HZ = 30
local REC = type(snap) == "function" -- без записи только числа: num yardgait gait_<зверь>_all
local me_ = { attrs = {}, GetAttribute = function(o, k) return o.attrs[k] end }
local S = Walk.new({}, 3, 0)
Walk.add(S, { role = "x", s = s, m = "normal" }, { 0, 50, 0 })
local yard = { base = CF(), plot = 1, player = me_, pets = {}, by = {}, cue = function() end, L = nil, list = {}, F = nil, tracks = Walk.read(Walk.write(S.pets, 0)) }
local track = yard.tracks[1]
local pet = Life.new(yard, track)
table.insert(yard.pets, pet)
local body = track.body
local slow, fast = body.speed, math.max(body.run, 9)
local high = math.max(4, body.tall * 0.35)
-- Путь: стоит, идёт, бежит, прыгает, садится и стоит.
local t0, w1, r1, l1 = 1, 4.5, 4.5, 0.8
local z1 = -slow * w1 local z2 = z1 - fast * r1 local z3 = z2 - math.max(fast * l1, body.R * 2)
local stops = {
	{ 0, 0, 0, yaw = 0 }, { t0, 0, 0, yaw = 0 }, { t0 + w1, 0, z1, yaw = 0 }, { t0 + w1 + r1, 0, z2, how = "run", yaw = 0 },
	{ t0 + w1 + r1 + l1, 0, z3, how = "leap", high = high, yaw = 0, sink = body.sink, set = body.set }, { 99, 0, z3, yaw = 0 },
}
local way = Acting.path(stops)
pet.extra = function(t) local o = way(t) return { at = o.at, mood = o.mood, speed = 0, tau = o.tau, up = o.up, drag = false } end
slab(V3(60, 1, 400), CF(0, Rules.FLOOR - 0.5, -120), "DCE8F2")
for i = 0, 130 do slab(V3(60, 0.04, 0.25), CF(0, Rules.FLOOR, 20 - i * 2), if i % 5 == 0 then "7C93B5" else "B8C8DC") end
local cam = WS.CurrentCamera
local size = math.max(pet.rig.height, pet.rig.size.Z) * (if mode == "leap" then 1.25 else 1)
local function lens()
	local p = pet.at.Position
	local o = V3(0, Rules.FLOOR + pet.rig.height * 0.42 + (if mode == "leap" then high * 0.4 else 0), p.Z)
	cam.CameraType, cam.FieldOfView = Enum.CameraType.Scriptable, 24
	if pet.s == "crystal_dragon" and mode ~= "stand" then -- вытянутый он втрое длиннее: кадр по всему телу
		o += V3(0, -1, 8)
		cam.CFrame = CFrame.lookAt(o + V3(size * 4, size * 0.9, size * 0.6), o)
		return
	end
	cam.CFrame = CFrame.lookAt(o + V3(size * 3.4, size * 0.25, 0), o)
end
local nodes = {} for _, n in pet.rig.nodes do nodes[n.name] = n end
local from = if mode == "go" then t0 - 0.1 elseif mode == "run" then t0 + w1 + 1.4 elseif mode == "leap" then t0 + w1 + r1 - 0.3 else t0 + 1.6
local till = if mode == "go" then from + 1.3 elseif mode == "walk" then from + 1.3 elseif mode == "run" then from + 0.9 elseif mode == "leap" then from + l1 + (if s == "crystal_dragon" then 1.6 else 0.75) else t0 + w1 + r1 + l1 + 1
-- Мерки по ногам за ровный шаг и ровный бег: где лапа касается и где отрывается относительно бедра (в длинах ноги, плюс вперёд), сколько стоит, насколько прямая на толчке, едет ли опора, поднимается ли пятка выше бедра.
local stat, BYRUN = {}, nil
local JERK = { was = {} }
local low = pet.rig.ground and pet.rig.ground.low or {}
for f = 1, math.ceil(till * HZ) do
	local t = f / HZ
	for k = 1, 2 do
		Life.step(yard, pet, 0.5 / HZ, { t = t - (2 - k) * 0.5 / HZ, rate = 1, held = false, flag = "", stop = nil }, nil, "watch")
		local part = if t > t0 + 1.5 and t < t0 + w1 - 0.3 then "шаг" elseif t > t0 + w1 + 1 and t < t0 + w1 + r1 - 0.4 then "бег" else nil
		BYRUN = pet.act.cycle or BYRUN
		for _, l in if part then (pet.rig.anim.b and pet.rig.anim.b.legs or {}) else {} do
			local hip, foot = nodes[l.bones[1]], nodes[if l.bones[3] ~= "" then l.bones[3] else l.bones[2]]
			if not l.down or not hip or not foot then continue end
			local o = stat[part .. l.name]
			if not o then o = { part = part, l = l, touch = {}, off = {}, n = 0, on = 0, over = -99, straight = {}, slip = 0, high = 0 } stat[part .. l.name] = o end
			local joint = foot.world * (l.a - foot.home)
			local h = math.huge for _, q in low[foot.name] or {} do h = math.min(h, (foot.world * (V3(q[1], q[2], q[3]) * pet.rig.scale)).Y) end
			local tip = nil for i, q in low[foot.name] or {} do local w = foot.world * (V3(q[1], q[2], q[3]) * pet.rig.scale) if o.tips and o.tips[i] and w.Y < Rules.FLOOR + 0.06 then local d = ((w - o.tips[i]) * FLAT).Magnitude tip = math.min(tip or 1e9, d) end o.tips = o.tips or {} o.tips[i] = w end
			h = (if h == math.huge then joint.Y else h) - Rules.FLOOR
			local z = (hip.world.Position.Z - joint.Z) / l.len
			if string.find(arg, "_why") and k == 1 and (l.name == "LegBL" or l.name == "LegBR" or s == "walrus_pup" and l.name == "LegFL") and (t > 3 and t < 4 or t > 8 and t < 8.7) then local g = pet.act.legs[l.name] print(string.format("%.3f %s z %.2f h %.2f | %s u %.2f цель %.2f далеко %.2f прогиб %.2f круг %.2f | наклон %.2f таз %.2f щиколотка %.2f прямизна %.2f тело %.2f дип %.2f", t + k / 60, l.name, z, h, if g.on then "стоит" else "-", g.u or 0, (hip.world.Position.Z - g.p.Z) / l.len, g.far / l.len, pet.act.sag or 0, pet.rig.anim.phase or -1, l.lean or 0, hip.world.Position.Y - Rules.FLOOR, joint.Y - Rules.FLOOR, (joint - hip.world.Position).Magnitude / (l.l1 + l.l2), pet.rig.anim.b.body and pet.rig.anim.b.body.X or 0, pet.rig.anim.dip or 0)) end
			local g = pet.act.legs[l.name]
			local on = h < 0.02 * l.len + 0.05
			local firm = if g and pet.act.cycle then g.on and o.firm0 else on -- едет ли именно та лапа, что должна стоять
			o.firm0 = g and g.on
			o.n += 1 o.on += if on then 1 else 0
			o.high = math.max(o.high, h / l.len)
			o.over = math.max(o.over, (joint.Y - hip.world.Position.Y) / l.len)
			if on and not o.was and o.z then table.insert(o.touch, z) end
			if not on and o.was then table.insert(o.off, o.z) table.insert(o.straight, o.reach) end
			if string.find(arg, "_slip") and firm and on and o.was and math.min(tip or 1e9, math.abs(joint.Z - o.jz)) > 0.15 then print(string.format("  едет %.3f %s %s %.2f | бедро-стопа %.2f цель %.2f комната %.2f наклон %.2f высота %.2f дип %.2f поднят %.2f прямизна %.2f", t + k / 60, part, l.name, math.min(tip or 1e9, math.abs(joint.Z - o.jz)), z, (hip.world.Position.Z - g.p.Z) / l.len, l.room / l.len, l.lean or 0, h, pet.rig.anim.dip or 0, pet.rig.anim.raise or 0, (joint - hip.world.Position).Magnitude / (l.l1 + l.l2))) end
			-- Ни одна точка стопы не у снега: это зазор, а не скольжение. Считается отдельно, чтобы одно не пряталось за другим.
			if firm and on and o.was and not tip and h > 0.06 then o.gap = math.max(o.gap or 0, h) o.gaps = (o.gaps or 0) + 1 elseif firm and on and o.was then o.slip = math.max(o.slip, math.min(tip or 1e9, math.abs(joint.Z - o.jz))) o.slips = (o.slips or 0) + (if math.min(tip or 1e9, math.abs(joint.Z - o.jz)) > 0.08 then 1 else 0) end
			o.was, o.z, o.jz, o.reach = on, z, joint.Z, (joint - hip.world.Position).Magnitude / math.max(0.01, l.l1 and l.l1 + l.l2 or l.len)
		end
	end
	-- Рывок: на сколько поворачивается сустав ноги за кадр при 30 в секунду.
	do
		local part = if t > t0 + 1.5 and t < t0 + w1 - 0.3 then "шаг" elseif t > t0 + w1 + 1 and t < t0 + w1 + r1 - 0.4 then "бег" else "переход"
		for _, l in pet.rig.anim.b and pet.rig.anim.b.legs or {} do
			for _, name in l.bones do
				local n = nodes[name]
				if n and l.down then
					if JERK.was[name] then
						local d = JERK.was[name]:Inverse() * n.rot
						local angle = math.deg(math.acos(math.clamp((d.XVector.X + d.YVector.Y + d.ZVector.Z - 1) / 2, -1, 1)))
						local g = pet.act.legs[l.name]
						if string.find(arg, "_jerk") and angle > 24 and t > 3 then print(string.format("  рывок+ %.2f %s %s %.0f | %s u %.2f | углы %.2f %.2f %.2f", t, part, name, angle, if g and g.on then "стоит" else "-", g and g.u or 0, nodes[l.bones[1]].rot.LookVector.Y, n.rot.LookVector.Y, l.lean or 0)) end
						if angle > 50 then JERK.many = (JERK.many or 0) + 1 end JERK.all = (JERK.all or 0) + 1
						if angle > (JERK[part] or { 0 })[1] then JERK[part] = { angle, name, t } end
					end
					JERK.was[name] = n.rot
				end
			end
		end
	end
	lens() Rig.flush()
	if t >= from and REC then snap() end
end
local function mid(list) local a = 0 for _, v in list do a += v end return if #list > 0 then a / #list else 0 / 0 end
for _, l in pet.rig.anim.b.legs do local g, c = pet.act.legs[l.name], BYRUN if l.down and g and c then print(string.format("    %s len %.2f l1+l2 %.2f высота %.2f носок %.2f щиколотка %.2f high %.2f вперёд %.2f назад %.2f | S %.2f комната %.2f частота %.2f опора %.2f", l.name, l.len, l.l1 + l.l2, l.h.Y - l.a.Y, l.toe, l.a.Y, l.high, (g.ahead or 0) / l.len, (g.behind or 0) / l.len, c.S / l.len, l.room / l.len, c.rate, c.duty)) end end
print(string.format("%s: рост %.1f шаг %.1f бег %.1f прыжок %.1f", s, pet.rig.height, slow, fast, high))
for _, part in { "шаг", "бег", "переход" } do local j = JERK[part] if j then print(string.format("  рывок %s %.0f° за кадр: %s в %.2f с", part, j[1], j[2], j[3])) end end
print(string.format("  рывков больше 50°: %.1f на тысячу", (JERK.many or 0) / JERK.all * 1000))
local keys = {} for k in stat do table.insert(keys, k) end table.sort(keys)
for _, k in keys do
	local o = stat[k]
	print(string.format("  %s %-5s касание %5.2f отрыв %5.2f опора %3.0f%% прямизна %.2f юз %.2f (%d) пятка/бедро %5.2f подъём %.2f кругов %d | стойка %.2f | зазор %.2f (%d)", o.part, o.l.name, mid(o.touch), mid(o.off), o.on / o.n * 100, mid(o.straight), o.slip, o.slips or 0, o.over, o.high, #o.off, (o.l.h.Z - o.l.a.Z) / o.l.len, o.gap or 0, o.gaps or 0))
end
if REC then return tapeOut() end
return "[]"
