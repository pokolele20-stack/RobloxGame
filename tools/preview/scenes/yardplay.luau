-- Проверка договора Play.act, без картинок: num yardplay <вид>. Подставная сцена заводит зверя прыжком на барабан; её обрывают всеми способами на разных секундах.
-- Смотрим: stop ровно один раз, step не после stop, лапа на верху вещи, тело без скачка, после обрыва зверь на месте плана и на лапах.
local V3, CF = Vector3.new, CFrame.new
local Life, Rules, Walk, Decor, Play, Dec = mod("YardLife"), require(Shared.Yard), require(Shared.Walk), require(Shared.Decor), mod("Play"), mod("YardDecor")
local TRACE, TAT = nil, 0 local s, tr = string.match("--ARG", "^(%l+_%l+)_?(%d*)$") if tr ~= "" then TRACE, TAT = "взяли вещь", tonumber(tr) / 10 end
local BIG = nil
local out, HZ = {}, 60
local L = Decor.pack({ { id = "drum", cx = 7, cz = 9, r = 0 } })
local run, steps, stops, after, tops
Play.act = function(info)
	local p = (info.spot:Inverse() * CF(info.spot.X, 0, info.spot.Z)).Position
	local c = info.spot:PointToObjectSpace(Decor.at(info.thing).Position)
	local up = Play.top(info, c.X, c.Z)
	stops = 0 steps = 0 after = 0
	return {
		moves = {}, look = { { 0, "thing", 0.6 } },
		path = mod("Acting").path({ { 0, 0, 0, yaw = 0 }, { 0.8, 0, 0, yaw = 0 }, { 1.5, c.X, c.Z, y = up, how = "leap", high = 3, yaw = 0 }, { info.long - 1.4, c.X, c.Z, y = up, yaw = 0 }, { info.long - 0.7, 0, 0, y = 0, how = "leap", high = 2, yaw = 0 }, { info.long, 0, 0, yaw = 0 } }),
		ground = Play.ground(info),
		step = function() steps += 1 if stops > 0 then after += 1 end end,
		stop = function() stops += 1 end,
	}
end
local function try(name, at)
	local who = { attrs = {}, GetAttribute = function(o, k) return o.attrs[k] end }
	local S = Walk.new(Decor.unpack(L), 5, 0)
	Walk.add(S, { role = Rules.ROLE[s], s = s, m = "normal" })
	while Walk.step(S, 60) do end
	local list = Decor.unpack(L)
	local yard = { base = CF(), plot = 1, player = who, pets = {}, by = {}, cue = function() end, list = list, F = nil, L = nil, tracks = Walk.read(Walk.write(S.pets, 0)) }
	local item = { t = list[1], hold = nil, gone = nil }
	who.attrs.Decor = L
	Dec.all[who] = { items = { item } }
	local pet = Life.new(yard, yard.tracks[1])
	yard.pets = { pet }
	local act for _, a in pet.track.acts do if a.cx >= 0 and a.b - a.a > 3.2 and not act then act = a end end
	if not act then return `{name}: нет дела у барабана` end
	stops, steps, after = 0, 0, 0
	local low = rig and nil
	local rig = pet.rig
	low = rig.ground and rig.ground.low or {}
	local was, wasV, worst, jerk, gap, gapAt, joint, high = nil, nil, 0, 0, 0, '', 0, 0
	local who2 = '' local last, t0, cut, held, down = {}, act.a - 1, act.a + at, nil, nil
	local stoppedAt = nil
	local clock = { t = t0, rate = 1, held = false, flag = "", stop = nil }
	for f = 0, (act.b - act.a + 5) * HZ do
		local t = t0 + f / HZ
		if t >= cut and not held then
			held = true
			if name == "взяли вещь" then item.hold = true
			elseif name == "план без дела" then local k = table.clone(pet.track) k.acts = {} pet.track = k
			elseif name == "нет вещи" then Dec.all[who].items = {}
			elseif name == "на руки" then Life.take(pet) end
		end
		if name == "погладить" and held then
			clock.held, clock.flag, clock.stop = true, "h", cut
			clock.rate = 0 clock.t = cut
			if t > cut + 2 then clock.held, clock.stop, clock.flag, clock.rate = false, nil, "", 1 clock.t = cut + t - cut - 2 end
		else clock.t = t end
		Life.step(yard, pet, 1 / HZ, clock, V3(0, 5, -6), if clock.held then "me" else "watch")
		table.clear(Rig.moveParts) table.clear(Rig.moveFrames)
		if name == "на руки" and held then if f / HZ > at + 1.5 then break end continue end
		local p = pet.at.Position
		if TRACE and name == TRACE and at == TAT and t - act.a > at - 0.1 and t - act.a < at + 0.75 then
			local r = {} for _, l in rig.anim.b.legs do local g = pet.act.legs[l.name] if l.down and g then table.insert(r, string.sub(l.name, 4) .. (if g.on then "*" elseif g.u then "~" else " ") .. (function() for _, node in rig.nodes do if node.name == (if l.bones[3] ~= "" then l.bones[3] else l.bones[2]) and low[node.name] then local h = 99 for _, x in low[node.name] do h = math.min(h, (node.world * (V3(x[1], x[2], x[3]) * rig.scale)).Y) end return string.format("%.2f", h - Rules.FLOOR) end end return "" end)()) end end table.sort(r)
			table.insert(out, string.format("%.2f y %.2f tau %s up %.2f пол %s drop %s | %s", t - act.a, p.Y - Rules.FLOOR, tostring(rig.anim.tau and math.floor(rig.anim.tau * 100) / 100), rig.anim.up or 0, tostring(pet.act.ground ~= nil), pet.drop and string.format("%.2f/%.2f", pet.drop.t, pet.drop.time) or "-", table.concat(r, " ")))
		end
		high = math.max(high, p.Y - Rules.FLOOR)
		if was then
			local v = (p - was) * HZ
			if wasV and f > 20 then local j = (v - wasV).Magnitude if j > jerk then jerk = j worst = t - act.a end end
			wasV = v
		end
		was = p
		if held and stops > 0 and not stoppedAt then stoppedAt = t - cut end
		-- Опорная лапа и верх под ней.
		for _, l in rig.anim.b.legs do
			local leg = pet.act.legs[l.name]
			if l.down and leg and leg.on and f > 20 then
				for _, node in rig.nodes do
					if node.name == (if l.bones[3] ~= "" then l.bones[3] else l.bones[2]) and low[node.name] then
						local h, q = math.huge, nil
						for _, x in low[node.name] do local w = node.world * (V3(x[1], x[2], x[3]) * rig.scale) if w.Y < h then h, q = w.Y, w end end
						local base = if pet.act.ground then pet.act.ground(leg.p.X, leg.p.Z) else 0
						local g = math.abs(h - Rules.FLOOR - base)
						if rig.anim.tau and rig.anim.tau > 0 and rig.anim.tau < 1.15 then g = 0 end -- толчок и касание
						if g > gap then gap, gapAt = g, string.format('%.1f %s tau %s y %.2f пол %.2f', t - act.a, string.sub(l.name, 4), tostring(rig.anim.tau), pet.at.Position.Y - Rules.FLOOR, base) end
					end
				end
			end
		end
		for _, node in rig.nodes do
			local up = node.parent and rig.nodes[node.parent]
			if up and last[node] and last[up] and f > 20 then
				local _, r = last[up]:ToObjectSpace(last[node]).Rotation:ToObjectSpace(up.world:ToObjectSpace(node.world).Rotation):ToAxisAngle()
				if r * HZ > joint then joint, who2 = r * HZ, node.name .. string.format('@%.1f', t - act.a) end
			end
		end
		for _, node in rig.nodes do last[node] = node.world end
	end
	local home = Walk.place(pet.track, pet.c)
	local x, z = Walk.place(pet.track, pet.c)
	local far = ((pet.at.Position - V3(x, 0, z)) * V3(1, 0, 1)).Magnitude
	local r = string.format("%-15s @%.1f дело %.1fс | step %d, stop %d (после обрыва через %s), step после stop %d | выше всего %.1f | рывок скорости %.1f@%.1f | лапа от опоры %.2f@%s | сустав %.0f %s | до места плана %.2f, над снегом %.2f", name, at, act.b - act.a, steps, stops, if stoppedAt then string.format("%.3f", stoppedAt) else "-", after, high, jerk, worst, gap, gapAt .. '', joint, who2, far, pet.at.Position.Y - Rules.FLOOR)
	if name ~= "на руки" then Life.over(pet) end
	Dec.all[who] = nil
	return r .. ` | всего stop {stops}`
end
for _, one in { { "сам", 99 }, { "погладить", 0.5 }, { "погладить", 1.2 }, { "погладить", 2 }, { "взяли вещь", 1.2 }, { "взяли вещь", 2 }, { "нет вещи", 2 }, { "план без дела", 0.9 }, { "план без дела", 2.2 }, { "на руки", 1.9 } } do table.insert(out, try(one[1], one[2])) end
print(table.concat(out, "\n")) return "[]"
