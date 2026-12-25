-- Погоня хранителя на месте: дописывается в tools/anim/film.py. Рост и скорость как в игре, дорога стоит, тело едет.
local core = D.core or D.size
local high = SIZE * core[2] / math.max(core[2], core[3] * 0.6, core[1] * 0.75)
local rig = makeRig(D, high)
local K = rig.scale
rig.full, rig.size = Vector3.new(table.unpack(D.size)) * K, Vector3.new(table.unpack(core)) * K
rig.anim.hunter = HUNT
local T, z, x = 0, 0, 0
local LINE = { { "idle", 0.5 }, { "run", if SCENE == "gait" then 9 else 3.2 } }
local slide, steps, worst, deep, float, stretch, jerk, jwho, spin, swho = 0, 0, 0, 0, 0, 0, 0, "", 0, ""
local past, was, prev, extend = {}, {}, {}, {}
local head, under = { 1e9, -1e9 }, 0
for _, part in LINE do
	local mood, len = part[1], part[2]
	local from = T
	while T < from + len do
		local dt = 1 / 60
		local v = if mood == "run" then SPEED * math.min(1, (T - from) / 0.8 + 0.2) else 0
		z -= v * dt
		-- Как в Guard: место на дороге чуть ниже нуля, вбок уходит с доворотом корпуса.
		local vx = if mood == "run" and SCENE == "gait" and T - from > 5 then 14 * math.sin((T - from - 5) * 2) else 0
		x += vx * dt
		local at = CFrame.new(x, -0.2, z) * CFrame.Angles(0, -math.atan(vx / math.max(v, 60)), 0)
		rig.anim.road, rig.anim.sunk = 0, 0.2
		Beast.step(rig, dt, at, mood, v * 1.1)
		T += dt
		local b = rig.anim.b
		if SCENE == "gait" and mood == "run" and T - from > 1.2 then
			for _, l in b.legs do
				if not l.down then continue end
				local node = rig.nodes[rig.index[if l.bones[3] ~= "" then l.bones[3] else l.bones[2]]]
				local hunt = b.hunt
				local on = if hunt then hunt.steps[l.name].on else (rig.anim.phase - l.off) % 1 < (b.gait and b.gait.duty or 0)
				local points = rig.ground.low[node.name] or {}
				local low, tip = 1e9, nil
				for i, q in points do
					local p = node.world * (V(q[1], q[2], q[3]) * K)
					if p.Y < low then low, tip = p.Y, i end
				end
				local old = past[l.name]
				under = math.min(under, if tip then low else 0)
				if on and tip then
					deep = math.min(deep, low)
					if old and old.on then
						-- Точка, на которой лапа стоит: на сколько она уехала по дороге за кадр.
						local q = points[tip]
						local a, c = old.world * (V(q[1], q[2], q[3]) * K), node.world * (V(q[1], q[2], q[3]) * K)
						old.sum += Vector2.new(c.X - a.X, c.Z - a.Z).Magnitude
						old.lift = math.max(old.lift, low)
						past[l.name] = { on = true, world = node.world, sum = old.sum, lift = old.lift, n = old.n + 1 }
						if old.n >= 2 then float = math.max(float, low) end
					else
						past[l.name] = { on = true, world = node.world, sum = 0, lift = 0, n = 0 }
					end
				else
					if old and old.on and old.n > 1 then slide += old.sum steps += 1 worst = math.max(worst, old.sum) end
					past[l.name] = { on = false }
				end
				local hip = rig.nodes[rig.index[l.bones[1]]].world.Position
				local knee = rig.nodes[rig.index[l.bones[2]]].world.Position
				local ankle = node.world.Position
				stretch = math.max(stretch, (hip - ankle).Magnitude / ((hip - knee).Magnitude + (knee - ankle).Magnitude))
			end
			for _, n in rig.nodes do
				-- Поворот кости за кадр и его перемена: рывок виден как скачок.
				local r = n.rot
				local o = prev[n.name]
				if o then
					local _, a = (o.rot:Inverse() * r):ToAxisAngle()
					a = math.deg(math.abs(a))
					if o.a then
						if math.abs(a - o.a) > jerk then jerk, jwho = math.abs(a - o.a), n.name end
						if a > spin then spin, swho = a, n.name end
					end
					prev[n.name] = { rot = r, a = a }
				else
					prev[n.name] = { rot = r }
				end
			end
			local h = rig.nodes[rig.index.Head or rig.index.HeadA].world.Position.Y / rig.height
			head[1], head[2] = math.min(head[1], h), math.max(head[2], h)
		end
		if SCENE == "hunt" and mood == "run" and T - from > 1.4 then
			local row = {}
			for _, n in rig.nodes do
				local w = {}
				for i = 1, 12 do w[i] = string.format("%.3f", if i == 3 then (n.world[3] - z) / K elseif i < 3 then n.world[i] / K else n.world[i]) end
				table.insert(row, table.concat(w, ","))
			end
			print("run|0|" .. table.concat(row, ";") .. "||" .. string.format("%.3f|%.4f", -z / K, rig.anim.phase))
		end
	end
end
if SCENE == "gait" then
	print(string.format("%-20s v %3d  шаг едет %5.2f, худший %5.2f (%d шагов) | ниже дороги: стоя %5.2f | в переносе %5.2f | выше стоя %5.2f | разгиб %.3f | рывок %4.1f гр (%s) | поворот %4.1f (%s) | голова %.2f", D.id, SPEED, slide / math.max(1, steps), worst, steps, deep, under, float, stretch, jerk, jwho, spin, swho, head[2] - head[1]))
end
