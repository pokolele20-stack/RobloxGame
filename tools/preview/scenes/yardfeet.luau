-- Замер ходьбы питомцев двора, без картинок (docs/build/check.md, строки 1-4, 7, 8, 15): num yardfeet <с какого вида>_<по какой>. 60 кадров в секунду, 50 секунд, три двора по кругу.
local a0, a1 = string.match("--ARG", "(%d+)_(%d+)")
local V3, CF, FLAT = Vector3.new, CFrame.new, Vector3.new(1, 0, 1)
local Life, Rules, Walk, Decor, Tops, Party = mod("YardLife"), require(Shared.Yard), require(Shared.Walk), require(Shared.Decor), mod("Tops"), mod("Party")
local names = {} for s in Rules.ROLE do table.insert(names, s) end table.sort(names)
local HZ, LONG = 60, tonumber(string.match("--ARG", "_t(%d+)") or "") or 50
local big = string.find("--ARG", "big") ~= nil -- выросший гость из упряжки вместо жильца
local WHEN = tonumber(string.match("--ARG", "_w(%d+)") or "") if WHEN then WHEN /= 10 end
local total = { 0, 0, 0, 0, 0 }
local HIGH, DEEP = {}, {} -- лапокадров: опорная выше 0,3 и любая ниже снега на 0,2
local WHY = string.find("--ARG", "_why") ~= nil
local base = CF(0, 0, 0)
local out, sum = {}, {}
for n = tonumber(a0), math.min(tonumber(a1), #names) do
	local s = names[n]
	local L = Decor.pack(Decor.START[n % 3 + 1])
	local who = { attrs = { Decor = L }, GetAttribute = function(o, k) return o.attrs[k] end }
	local S = Walk.new(Decor.unpack(L), n * 7, 0)
	local role = Rules.ROLE[s]
	if big then Walk.guest(S, { s = s, m = "normal" }, 1, 1.9, 0) else Walk.add(S, { role = role, s = s, m = "normal" }) end
	for _, o in { "storm_wolf", "moss_shoebill", "frost_jerboa" } do if Rules.ROLE[o] ~= role or big then Walk.add(S, { role = Rules.ROLE[o], s = o, m = "normal" }) end end
	while Walk.step(S, LONG + 12) do end
	local text = Walk.write(S.pets, 0)
	local cues = 0
	local yard = { base = base, plot = 1, player = who, pets = {}, by = {}, cue = function() cues += 1 end, L = nil, list = {}, F = nil, tracks = Walk.read(text) }
	local pet
	for _, k in yard.tracks do
		if k.s == s and (not big or k.role == "visit") then
			if big then pet = Life.wrap(yard, Party.petRig(s, "normal", Party.reach({ s = s, m = "normal", level = 10 }, 6, 0.55) * 1.9, nil, nil), k) else pet = Life.new(yard, k) end
			table.insert(yard.pets, pet)
		end
	end
	if not pet then table.insert(out, `{s}: не поместился`) continue end
	local rig, act = pet.rig, pet.act
	local low = rig.ground and rig.ground.low or {}
	local pts = {}
	for _, node in rig.nodes do if low[node.name] then local q = {} for _, p in low[node.name] do table.insert(q, V3(p[1], p[2], p[3]) * rig.scale) end pts[node] = q end end
	local feet = {} for _, l in rig.anim.b and rig.anim.b.legs or {} do if l.down then for _, node in rig.nodes do if node.name == l.bones[3] or l.bones[3] == "" and node.name == l.bones[2] then feet[l.name] = node end end end end
	local w = { slip = 0, slipAt = 0, slips = 0, rolls = 0, up = 0, upAt = 0, sunk = 0, sunkAt = 0, air = 0, airAt = 0, joint = 0, jointAt = 0, jname = "", dead = 0, deadAt = 0, step = 0, stepAt = 0, turn = 0, turnAt = 0, hit = 0, hitAt = 0, hname = "", hits = 0, run = 0, lean = 0, leanAt = 0 }
	local last, stood, still, airy, vel, spin, frames, bumps, wasV = {}, {}, 0, 0, nil, nil, 0, 0, nil
	local start = math.max(0.5, pet.track.from + 0.3)
	local list = Decor.unpack(L)
	for f = 0, (LONG - start) * HZ do
		local t = start + f / HZ
		Life.step(yard, pet, 1 / HZ, { t = t, rate = 1, held = false, flag = "", stop = nil }, V3(0, 5, -6), "watch")
		table.clear(Rig.moveParts) table.clear(Rig.moveFrames)
		if f < 30 then for _, node in rig.nodes do last[node] = node.world end wasV = pet.at continue end
		frames += 1
		local x, z, yaw, y, tau = Walk.place(pet.track, pet.c)
		local flying = tau ~= nil
		if pet.runs then w.run += 1 / HZ end
		-- Опорные лапы: самая низкая точка стопы, её сдвиг и высота.
		local planted, any = 0, false
		for name, node in feet do
			any = true
			local leg = act.legs[name]
			local q = pts[node]
			if not q then continue end
			local lowest, which = math.huge, nil
			for i, p in q do local h = (node.world * p).Y if h < lowest then lowest, which = h, i end end
			local h = lowest - Rules.FLOOR
			if h < 0.15 then planted += 1 end
			if not flying and -h > 0.2 then DEEP[s] = (DEEP[s] or 0) + 1 end
			if not flying and -h > w.sunk then w.sunk, w.sunkAt = -h, t end
			if leg and leg.on and not flying then
				if h > 0.3 then HIGH[s] = (HIGH[s] or 0) + 1 end if h > w.up then w.up, w.upAt = h, t end
				local far = ((node.world * q[which] - last[node] * q[which]) * FLAT).Magnitude
				-- Стопа перекатывается: стоит либо точка касания, либо щиколотка. Юз только когда едут обе.
				local l for _, x in rig.anim.b.legs do if x.name == name then l = x end end
				local joint = if l.bones[3] == "" then l.a - node.home else V3()
				if stood[name] and h < 0.2 and far > 0.12 then w.rolls += 1 end
				far = math.min(far, ((node.world * joint - last[node] * joint) * FLAT).Magnitude)
				if stood[name] and h < 0.2 then if far > w.slip then w.slip, w.slipAt = far, t end if far > 0.12 then w.slips += 1 if WHY then
				local l for _, x in rig.anim.b.legs do if x.name == name then l = x end end
				local mid = node.world.Position - pet.at.Position
				local was = last[node].Position
				local foot = pet.at:PointToObjectSpace(node.world * (l.a - node.home))
				local goal = pet.at:PointToObjectSpace(act.base * leg.p)
				local hip = pet.at:PointToObjectSpace(last[node] and (function() for _, x in rig.nodes do if x.name == l.bones[1] then return x.world.Position end end end)())
				table.insert(out, string.format("    щиколотка %.2f %.2f %.2f цель %.2f %.2f, дома %.2f %.2f, таз %.2f %.2f %.2f, наклон %.2f", foot.X, foot.Y, foot.Z, goal.X, goal.Z, l.a.X, l.a.Z, hip.X, hip.Y, hip.Z, select(1, node.world:ToOrientation())))
				table.insert(out, string.format("  юз %.2f @%.2f %s v %.1f w %.2f | цель x %.2f z %.2f, стопа сдвиг %.2f поворот %.2f | aside %.2f twist %.2f sag %.2f l1 %.2f l2 %.2f h %.2f a %.2f кость3 %s | точка %d y %.2f", far, t, name, act.vel.Magnitude, rig.anim.turn or 0, leg.p.X, leg.p.Z, ((node.world.Position - was) * FLAT).Magnitude, select(2, last[node]:ToObjectSpace(node.world):ToAxisAngle()), act.aside[name] or 0, act.twist[name] or 0, act.sag or 0, l.l1, l.l2, l.h.Y, l.a.Y, l.bones[3], which, h)) end end end
				stood[name] = true
			else stood[name] = nil end
		end
		if WHEN and math.abs(t - WHEN) < 0.5 and f % 2 == 0 then -- _w297: подробно вокруг секунды 29,7
			local _, _, _, _, _, leg = Walk.place(pet.track, pet.c)
			local row = {}
			for name, node in feet do local l, q, lowest = act.legs[name], pts[node], math.huge for _, p in q or {} do lowest = math.min(lowest, (node.world * p).Y - Rules.FLOOR) end table.insert(row, string.format("%s %s%.2f", string.sub(name, 4), if l and l.on then "*" else if l and l.u then "~" else " ", lowest)) end
			table.sort(row)
			local names = {} for _, m in act.moves do table.insert(names, m.name) end
			local deep, who = 0, "" for node, q in pts do for _, p in q do local h = (node.world * p).Y - Rules.FLOOR if h < deep then deep, who = h, node.name end end end table.insert(names, string.format("ниже всех %s %.2f", who, deep))
			table.insert(out, string.format("%.2f поднят %.2f %-5s v %.1f w %.2f tau %s %s | %s | %s", t, rig.anim.raise or 0, if pet.runs then "бег" else "шаг", act.vel.Magnitude, rig.anim.turn or 0, if tau then string.format("%.2f", tau) else "-", if leg then leg.how else "стоит", table.concat(row, " "), table.concat(names, ",")))
		end
		airy = if any and planted == 0 and not flying then airy + 1 else 0
		if airy / HZ > w.air then w.air, w.airAt = airy / HZ, t end
		-- Суставы, статуя.
		local most = 0
		for _, node in rig.nodes do
			local now, was = node.world, last[node]
			local up = node.parent and (rig.index and rig.nodes[node.parent] or node.parent)
			if type(up) == "table" and last[up] and was then
				local a, b = last[up]:ToObjectSpace(was).Rotation, up.world:ToObjectSpace(now).Rotation
				local _, r = a:ToObjectSpace(b):ToAxisAngle()
				r *= HZ
				if r > w.joint then w.joint, w.jointAt, w.jname = r, t, node.name end
			end
			if was then most = math.max(most, (now.Position - was.Position).Magnitude) end
		end
		still = if most < 0.0015 then still + 1 else 0
		if still / HZ > w.dead then w.dead, w.deadAt = still / HZ, t end
		-- Корпус: рывок скорости и поворота за кадр.
		local v = (pet.at.Position - wasV.Position) * HZ
		local _, r = wasV:ToObjectSpace(pet.at):ToAxisAngle()
		if vel then
			local j = ((v - vel) * FLAT).Magnitude
			if j > w.step then w.step, w.stepAt = j, t end
			if math.abs(r * HZ - spin) > w.turn then w.turn, w.turnAt = math.abs(r * HZ - spin), t end
		end
		vel, spin, wasV = v, r * HZ, pet.at
		-- Кости внутри вещей: точка под верхом вещи глубже 0,3 со всех сторон.
		if f % 6 == 0 then
			for node, q in pts do
				for i = 1, #q, 2 do
					local p = node.world * q[i]
					for _, th in list do
						local it = Decor.items[th.id]
						local c = Decor.at(th)
						if it.kind == "flat" or th.id == "arch" or (c.Position - p).Magnitude > 16 then continue end
						local o = c:PointToObjectSpace(p)
						local deep = math.huge
						for _, d in { V3(), V3(0.3, 0, 0), V3(-0.3, 0, 0), V3(0, 0, 0.3), V3(0, 0, -0.3) } do deep = math.min(deep, Tops.at(th.id, o.X + d.X, o.Z + d.Z) - o.Y) end
						if deep > 0.3 and o.Y > 0 then w.hits += 1 if deep > w.hit then w.hit, w.hitAt, w.hname = deep, t, node.name .. "/" .. th.id end end
					end
				end
			end
		end
		for _, node in rig.nodes do last[node] = node.world end
		if f % 240 == 0 then task.wait() end
	end
	table.insert(out, string.format("%-19s рост %4.1f бег %4.1fс | юз %.2f@%.1f (%d, касание %d) над %.2f@%.1f под %.2f@%.1f без опоры %.2fс@%.1f | сустав %.0f@%.1f %s | замер %.2f@%.1f | рывок v %.1f@%.1f w %.1f@%.1f | в вещи %.1f@%.1f %s (%d)", s, rig.height, w.run, w.slip, w.slipAt, w.slips, w.rolls, w.up, w.upAt, w.sunk, w.sunkAt, w.air, w.airAt, w.joint, w.jointAt, w.jname, w.dead, w.deadAt, w.step, w.stepAt, w.turn, w.turnAt, w.hit, w.hitAt, w.hname, w.hits))
	total[1] += w.slips total[2] += w.slip total[3] += w.up total[4] += w.sunk total[5] += w.air
	Life.over(pet) rig:destroy()
end
for s, c in HIGH do print(string.format("счёт %-20s висит %d тонет %d", s, c, DEEP[s] or 0)) end for s, c in DEEP do if not HIGH[s] then print(string.format("счёт %-20s висит 0 тонет %d", s, c)) end end
table.insert(out, string.format("ВСЕГО за %d с: кадров с юзом %d, юз %.1f, над %.1f, под %.1f, без опоры %.1f", LONG, unpack(total)))
print(table.concat(out, "\n")) return "[]"
