-- Двор целиком: план сервера (Walk), сцены (Play) и тела сразу у нескольких зверей среди тесно стоящих вещей. Зовёт main.luau:
--   yard <двор 1..8> run [секунд]                          : кто в кого вошёл, застрял, скакнул, вышел за забор. Строки через |
--   yard <двор> two [секунд]                               : два зрителя с разной частотой кадров и третий, что входит посреди сцен
--   yard <двор> pat [секунд]                               : то же, что run, и хозяин гладит зверей посреди сцен, по строке на каждую ласку; film с pat последним словом снимает его
--   yard <двор> film <с> <шаг> <x> <z> <размах> <угол> [кадров] [высота] : лента; вид вместо x: камера едет за зверем
return function(lib: any)
	local W, arg = lib.W, lib.arg
	local V3, CF = Vector3.new, CFrame.new
	local Walk, Decor, Rules, Data = W.shared("Walk"), W.shared("Decor"), W.shared("Yard"), W.shared("PetData")
	Walk.trip = W.server("Trips")
	local FLOOR, HZ, EACH = Rules.FLOOR, 60, 5
	local START = 1000

	-- Жильцы в росте двора: вожак, сторож и непоседа, гости по одному в росте с дорожки. Больше игра не пускает.
	local YARDS = {
		{ seed = 11, many = 22, live = { "astral_leviathan", "void_tarasque", "toxic_angler" }, visit = { "inferno_dragon", "toxic_hydra" } },
		{ seed = 22, many = 20, live = { "crystal_dragon", "yeti_king", "star_anomalocaris" }, visit = { "toxic_hydra", "inferno_dragon" } },
		{ seed = 33, many = 25, live = { "storm_wolf", "frost_mammoth", "frost_jerboa" }, visit = { "night_panther", "sun_lion", "phoenix" } },
		{ seed = 44, many = 25, live = { "snow_markhor", "moss_shoebill", "leaf_pangolin" }, visit = { "candy_baku", "spirit_stag", "ember_tarsier" } },
		{ seed = 55, many = 24, live = { "celestial_qilin", "crystal_dimetrodon", "ember_tarsier" }, visit = { "candy_kraken", "night_panther", "nebula_quetzal" } },
		{ seed = 66, many = 23, live = { "phoenix", "grove_tortoise", "moon_moth" }, visit = { "prism_mantis", "dune_ammit", "star_anomalocaris" } },
		{ seed = 77, many = 24, live = { "sun_lion", "nebula_quetzal", "crystal_nautilus" }, visit = { "magma_therizino", "candy_kraken", "dune_secretary" } },
		{ seed = 88, many = 21, live = { "frost_narwhal", "dune_ammit", "lava_babirusa" }, visit = { "toxic_angler", "sand_moloch", "shroom_armadillo" } },
		-- 9, 10, 11 как поставил бы человек: вещи не впритык. how: 1 вдоль забора, 2 уголками по смыслу, 3 россыпью; gap клеток между вещами
		{ seed = 91, many = 22, how = 1, gap = 2, live = { "storm_wolf", "frost_mammoth", "frost_jerboa" }, visit = { "night_panther", "sun_lion", "phoenix" } },
		{ seed = 92, many = 20, how = 2, gap = 2, live = { "astral_leviathan", "void_tarasque", "toxic_angler" }, visit = { "inferno_dragon", "toxic_hydra" } },
		{ seed = 93, many = 14, how = 3, gap = 3, live = { "celestial_qilin", "crystal_dimetrodon", "ember_tarsier" }, visit = { "candy_kraken", "night_panther", "nebula_quetzal" } },
		{ seed = 94, many = 22, live = { "storm_wolf", "walrus_pup", "frost_jerboa" }, visit = { "sun_lion", "spirit_stag" } },
		{ seed = 95, many = 18, live = { "shatter_bull", "prism_ceratops", "hoop_cobra" }, visit = { "sun_lion", "spirit_stag" } },
		{ seed = 96, many = 0, live = { "shatter_bull" }, visit = {} },
		{ seed = 97, many = 0, live = { "prism_ceratops" }, visit = {} },
		{ seed = 98, many = 0, live = { "hoop_cobra" }, visit = {} },
	}
	local WAYS = { storm_wolf = "Wolf", moss_shoebill = "Bird", frost_jerboa = "Jerboa", snow_markhor = "Markhor", frost_narwhal = "Narwhal", frost_mammoth = "Mammoth", leaf_pangolin = "Pangolin", grove_tortoise = "Tortoise", spirit_stag = "Stag", lava_babirusa = "Babirusa", candy_baku = "Baku", sun_lion = "Lion", ember_tarsier = "Tarsier", night_panther = "Panther", dune_ammit = "Ammit", celestial_qilin = "Qilin", yeti_king = "Yeti", sand_moloch = "Moloch", crystal_dimetrodon = "Dimetrodon", void_tarasque = "Tarasque", magma_therizino = "Therizino", dune_secretary = "Secretary", shroom_armadillo = "Armadillo", phoenix = "Phoenix", nebula_quetzal = "Quetzal", inferno_dragon = "Inferno", toxic_hydra = "Hydra", toxic_angler = "Angler", moon_moth = "Moth", crystal_nautilus = "Nautilus", prism_mantis = "Mantis", candy_glaucus = "Glaucus", candy_hippocampus = "Seahorse", candy_kraken = "Kraken", crystal_dragon = "Dragon", astral_leviathan = "Leviathan", star_anomalocaris = "Star", walrus_pup = "Walrus" } -- как в Yard.luau
	local ROLES = { "chief", "guard", "imp" }
	local number_ = tonumber(arg[2]) or 1 -- reach: вид
	local conf = YARDS[number_]
	local what = arg[3] or "run"

	-- Ребёнок лепит вещи кучками впритык: три кучки, каждая следующая встаёт на ближайшее свободное место у своей.
	local function layout(seed: number, many: number)
		local r, list, bag, at = Walk.rng(seed), {}, table.clone(Decor.order), {}
		for i = #bag, 2, -1 do local j = 1 + math.floor(r() * i) bag[i], bag[j] = bag[j], bag[i] end
		if conf.how then
			local zone, zones = {}, 0
			for _, id in bag do
				if #list >= many then break end
				local it, best, least = Decor.items[id], nil, math.huge
				if conf.how == 2 and not zone[it.group] then zone[it.group] = zones zones += 1 end
				for turn = 0, 1 do for cx = 0, 17 do for cz = 1, 24 do
					local t = { id = id, cx = cx, cz = cz, r = turn }
					local w, d = Decor.size(id, turn)
					if cx + w > 18 or cz + d > 25 or cz + d > 22 and cx + w > 6 and cx < 12 then continue end -- у площадки гостя пусто
					local ok = true
					for _, o in list do
						local ow, od = Decor.size(o.id, o.r)
						if cx < o.cx + ow + conf.gap and o.cx < cx + w + conf.gap and cz < o.cz + od + conf.gap and o.cz < cz + d + conf.gap then ok = false break end
					end
					if not ok then continue end
					local x, z, far = cx + w / 2, cz + d / 2, 0
					if conf.how == 1 then far = math.min(x - w / 2, 18 - x - w / 2) * 3 + r() * 6
					elseif conf.how == 2 then local n = zone[it.group] far = math.abs(x - (if n % 2 == 0 then 4 else 14)) + math.abs(z - (4 + n // 2 * 5.5)) + r() * 2
					else far = r() end
					if far < least then best, least = t, far end
				end end end
				if best then table.insert(list, best) end
			end
			return list
		end
		for i = 1, 3 do at[i] = { x = (i - 2) * 17 + r() * 8 - 4, z = 26 + r() * 44 } end
		for i = 1, many do
			local c, id = at[i % 3 + 1], bag[(i - 1) % #bag + 1]
			local t = Decor.near(list, Decor.snap(id, math.floor(r() * 4), c.x + r() * 10 - 5, c.z + r() * 10 - 5))
			if t then table.insert(list, t) end
		end
		return list
	end
	local list = layout(conf.seed, conf.many)
	local decor = Decor.pack(list)
	list = Decor.unpack(decor) -- вещь, вставшую на дорожку, игра не примет
	local boxesOf = {}

	-- Сервер: как Paths.luau, только без дележа кадра.
	local function server(now: number)
		local S = Walk.new(Decor.unpack(decor), conf.seed * 7 + 1 + (if what == "plan" then lib.num(5, 0) else 0) * 977, now)
		local order = {}
		for i, s in conf.live do table.insert(order, { role = ROLES[i], s = s, m = "normal" }) end
		Walk.queue(S, order)
		local gone = {}
		for _, one in order do if not Walk.add(S, one) then table.insert(gone, one.s) end end
		local o = { S = S, text = "", turn = 0, visitAt = now + 6, crowd = gone, guests = {}, retry = now + 6 }
		local told = {}
		local function publish(t)
			for _, a in S.pets do for _, l in a.legs do -- хотел уйти и не мог: сколько ждал
				if l.stuck and l.a - l.stuck > 5 and not told[l] then told[l] = true print(string.format("застрял|%d|%s %s||%.1f|5|%.1f||||||%.1f %.1f", number_, a.s, a.role, l.a - l.stuck, l.stuck - START, l.x[1], l.z[1])) end
			end end
			Walk.trim(S, t) o.text = Walk.write(S.pets, t)
		end
		function o.tick(t: number)
			local first = false
			if t > o.retry then -- кому-то стало тесно и он ушёл: селят снова, как Paths
				o.retry = t + 6
				for _, one in order do
					local here = false
					for _, a in S.pets do here = here or a.role == one.role and not (a.away and a.acts[#a.acts].a < t - 3) end
					if not here and not S.crowded[one.role] then
						Walk.again(S, t)
						local ok = Walk.add(S, one)
						S.crowded[one.role] = not ok
						print(string.format("# %.0f с: %s ушёл, стало тесно, снова %s", t - START, one.s, if ok then "поселился" else "не помещается"))
						first = first or ok
						break
					end
				end
			end
			if false and #conf.visit > 0 and t > o.visitAt then -- гостей с дорожки больше нет
				local s = conf.visit[o.turn % #conf.visit + 1]
				local pet = Data.pets[s]
				local k = math.min(pet.size * Data.grown(({ 40, 100, 10 })[o.turn % 3 + 1]), 24) / ((6 + (pet.size - 6) * 0.55) * Data.grown(10))
				o.turn += 1
				if Walk.guest(S, { s = s, m = "normal", g = "" }, o.turn, k, t) then
					first = true
					o.visitAt = t + 38
					table.insert(o.guests, string.format("%s x%.2f @%.0f", s, k, t - START))
				else o.visitAt = t + 4 end
			end
			local least = math.huge
			for _, a in S.pets do least = if a.away then least else math.min(least, a.next) end
			if not first and least >= t + 25 then return end
			for pass = if first then 1 else 2, 2 do
				local goal = t + (if pass == 1 then 8 else 50)
				S.t = math.max(S.t, t + (if pass == 1 then 0.4 else 0.6))
				while Walk.step(S, goal) do S.t = math.max(S.t, t + 0.6) end
				publish(t)
			end
		end
		o.tick(now)
		return o
	end

	-- Экран одного игрока: свой набор модулей, своя случайность.
	local function viewer(w: any, seed: number, now: number)
		local Life, Rig, Dec, Party, Play, Visit = w.mod("YardLife"), w.mod("Rig"), w.mod("YardDecor"), w.mod("Party"), w.mod("Play"), nil :: any -- гостей с дорожки во дворе больше нет
		local build = Play.act -- какая вышла сцена (1 полная, 2 тесная, 3 простая) и сколько мс её строили
		Play.act = function(info)
			local was, since = table.clone(Play.count), lab.cpu()
			local scene = build(info)
			local kind = if Play.count[1] > was[1] then 1 elseif Play.count[2] > was[2] then 2 elseif Play.count[3] > was[3] then 3 else 0
			local plan = "?" -- что про неё думал план
			for _, a in (_G :: any).SRV and _G.SRV.S.pets or {} do for _, act in a.acts do if a.role == info.pet.role and math.abs(act.a - info.from) < 0.1 then plan = if act.whole then "влезает" else "мимо" end end end
			if kind > 0 then print(string.format("сцена|%d|%s %s|%s|%s|%d|%.1f|%.1f|%.2f %.2f", number_, info.pet.s, info.pet.role, info.thing.id, if info.fan then "любимая" else "", kind, (lab.cpu() - since) * 1000, info.from - START, info.spot.X, info.spot.Z) .. "|" .. plan) end
			return scene
		end
		local Cuddle, cuddles = w.mod("Cuddle"), setmetatable({}, { __index = function(_, k) return w.mod("cuddles/" .. k) end })
		local Wk = w.shared("Walk")
		local PD = w.shared("PetData")
		w.seed = seed
		w.player._a.Decor = decor
		local v: any = { w = w, Life = Life, Dec = Dec, Rig = Rig, cues = {}, pets = {}, clock = { t = now, rate = 1, held = false, flag = "", stop = nil } }
		local function fresh()
			table.clear(Dec.all)
			v.text, v.todo, v.out, v.team = nil, {}, nil, {}
			v.y = { base = CF(), plot = 1, player = w.player, pets = {}, by = {}, list = w.shared("Decor").unpack(decor), F = nil, L = nil, tracks = {}, clock = v.clock,
				cue = function(name, pet, power) table.insert(v.cues, { t = v.clock.t, name = name, role = pet.role, k = power or 1 }) end }
		end
		fresh()
		local function part(pet) Life.over(pet) local y = v.y table.remove(y.pets, table.find(y.pets, pet)) if y.by[pet.role] == pet then y.by[pet.role] = nil end pet.rig:destroy() end
		function v.set(text: string)
			if v.text == text then return end
			local y = v.y
			v.text, y.tracks = text, Wk.read(text)
			local stay, taken = {}, {}
			for _, track in y.tracks do
				if taken[track.role] then continue end
				taken[track.role] = true
				local pet = y.by[track.role]
				if pet and pet.s == track.s then Life.plan(pet, track) stay[pet] = true
				elseif track.role ~= "visit" then
					table.insert(v.todo, function()
						if not table.find(y.tracks, track) then return end
						if y.by[track.role] then part(y.by[track.role]) end
						local new = Life.new(y, track)
						table.insert(y.pets, new) y.by[track.role] = new
					end)
				end
			end
			for i = #y.pets, 1, -1 do
				local pet = y.pets[i]
				local next = stay[pet] or pet.role == "visit"
				for _, track in y.tracks do next = next or track.role == pet.role end
				if not next then part(pet) end
			end
		end
		function v.step(dt: number, t: number)
			local y = v.y
			if typeof(t) == "table" then for _, z in { "t", "rate", "held", "flag", "stop" } do v.clock[z] = (t :: any)[z] end t = t.t else v.clock.t = t end
			local job = table.remove(v.todo, 1)
			if job then job() end
			for i = #y.pets, 1, -1 do
				local pet = y.pets[i]
				if pet.role ~= "visit" and pet.c > -1e8 and not pet.busy and not Wk.here(pet.track, t) and t >= pet.track.from then part(pet) end
			end
			local track
			for _, k in y.tracks do track = if k.role == "visit" then k else track end
			if v.out and Visit.over(v.out) then
				local out = v.out
				Visit.back(out) table.remove(y.pets, table.find(y.pets, out.pet)) y.by.visit, v.out = nil, nil
				out.rig:destroy() table.clear(v.team)
			elseif Visit and track and not v.out and Visit.due(track, t) then
				local rig = Party.petRig(track.s, "normal", (6 + (PD.pets[track.s].size - 6) * 0.55) * PD.grown(10) * track.k)
				w.mod("Beast").ready(rig) -- на дорожке он уже бегал: скелет размечен
				local p = { rig = rig, at = CF((track.n % 3 - 1) * 10, 2.6, 116), row = track.n, out = nil } -- стоял на дорожке за калиткой
				v.team = { p }
				v.out = Visit.go(y, p, v.team, track)
				table.insert(y.pets, v.out.pet) y.by.visit = v.out.pet
			end
			Play.work(dt, 1)
			local q = v.touch
			local see = if q and not q.freed then (q.base * CF(0, 4.5, -12)).Position else nil
			for _, pet in y.pets do Life.step(y, pet, dt, v.clock, see or V3(3, FLOOR + 4.5, 6), if see and q.pet == pet then (if q.n == 0 then "glad" else "me") else "watch") end
			if q and q.scene then
				Cuddle.step(q.scene, dt)
				q.pet.at = Cuddle.last(q.scene)
				if q.scene.done then Life.give(q.pet, Cuddle.last(q.scene)) q.scene, q.over = nil, true end
			end
			Rig.flush()
			Dec.update(dt, true)
		end
		-- Ласка как в игре: Yard.pet и Yard.update экрана, stop из Game/Yard сервера. Игрока нет, видно одного зверя.
		v.mark, v.touch, v.count, v.nextPat = "0", nil, {}, now + 10
		function v.time(raw: number) return Rules.clock(v.mark, raw) end
		function v.pat(raw: number)
			local y, q = v.y, v.touch
			if not q then
				if raw < v.nextPat then return end
				local best, less
				for role, pet in y.by do
					local a = pet.doing and pet.doing.act
					local u = a and (pet.c - a.a) / (a.b - a.a)
					if role ~= "visit" and a and a.cx >= 0 and u > 0.2 and u < 0.75 and not pet.drop and (raw > v.nextPat + 14 or pet.doing.scene.path) and (not less or (v.count[role] or 0) < less) then best, less = pet, v.count[role] or 0 end
				end
				if not best then return end
				local pet, clock = best, v.time(raw)
				v.count[pet.role] = less + 1
				local stop = Wk.calm(y.tracks, clock.t + 0.5)
				for _, l in pet.track.legs do if l.a < stop and l.b > stop and l.b < stop + 1.6 then stop = Wk.calm(y.tracks, l.b + 0.05) end end
				v.pats = (v.pats or 0) + 1
				local n = if v.pats % 3 == 0 then 0 else 1 + v.pats % 3 -- каждая третья тесная, без сцены
				local here, yaw = Life.spot(pet, stop)
				local lo, hi = Life.swing(y, pet, here.X, here.Z, yaw)
				local turn = math.clamp(lo + (hi - lo) * Walk.rng(conf.seed * 100 + v.pats)(), -2.4, 2.4)
				if n > 0 then -- сцену игра предлагает, только если ей есть место (Yard.fits экрана); нет ни в одну сторону: тесная
					local way = cuddles[WAYS[pet.s] .. "Short"][n - 1]
					local room = table.clone(way.room or {})
					for i, k in if way.room then {} else way.man.at do if i % 2 == 1 then table.insert(room, V3(k[2], 1.5, k[4])) end end
					table.insert(room, V3(way.spot.X, 1.5, way.spot.Y)) -- и сам гость: зверь может сидеть у него на плече
					for i, k in if way.room then {} else way.body do if i % 2 == 1 and math.abs(k[2]) + math.abs(k[4]) > 0.5 then table.insert(room, V3(k[2], pet.track.body.w, k[4])) end end
					local function deep(by: number): number
						local at, worst = CF(here.X, 0, here.Z) * CFrame.Angles(0, yaw + by, 0), -9
						for _, r in room do
							local p = at * V3(r.X, 0, r.Z)
							for _, o in Life.field(y).boxes do if o.h > 0.4 then worst = math.max(worst, 0.4 + r.Y - V3(math.max(0, math.abs(p.X - o.x) - o.hx), 0, math.max(0, math.abs(p.Z - o.z) - o.hz)).Magnitude) end end
							for _, o in y.pets do
								local c, w = Life.spot(o, stop)
								for _, q in if o == pet then {} else o.track.body.discs do worst = math.max(worst, 0.4 + q[2] + r.Y - V3(c.X + math.sin(w) * q[1] - p.X, 0, c.Z + math.cos(w) * q[1] - p.Z).Magnitude) end
							end
							worst = math.max(worst, math.abs(p.X) + r.Y - Rules.HALF, 3 + r.Y - p.Z, p.Z + r.Y - Rules.TO + 3)
						end
						return worst
					end
					local ok = nil
					for i = 0, 40 do
						local by = turn + (if i % 2 == 0 then 1 else -1) * ((i + 1) // 2) * 0.15
						if by >= lo and by <= hi and deep(by) < 0.7 then ok = by break end
					end
					if ok then turn = ok else n = 0 end
				end
				q = { pet = pet, n = n, from = raw, stop = stop, base = CF(here.X, FLOOR, here.Z) * CFrame.Angles(0, yaw + turn, 0), act = pet.doing.act.act, sec = pet.c - pet.doing.act.a, long = pet.doing.act.b - pet.doing.act.a }
				q.till = raw + (stop - clock.t) + (if n == 0 then 0 else Rules.TURN) + Rules.time(pet.s, n) + 0.4
				Life.call(pet)
				v.touch, v.mark = q, Rules.hold(v.mark, stop, "")
				return
			end
			if q.n > 0 and not q.scene and not q.over and Life.left(q.pet) == 0 then
				Life.take(q.pet)
				q.taken = raw
				q.scene = Cuddle.new(cuddles[WAYS[q.pet.s] .. "Short"][q.n - 1], q.pet.rig, q.base, nil, nil, false)
			end
			if not q.freed and raw >= q.till then q.freed = raw v.mark = Rules.hold(v.mark, q.stop, "o") end
			if q.freed and not q.gone and raw >= q.freed + Rules.BACK then q.gone = raw v.mark = Rules.go(q.stop, raw) end
			if q.gone and raw > q.gone + 7 then v.touch, v.nextPat = nil, raw + 3 end
		end
		function v.phase(pet): string
			local q = v.touch
			if not q then return "" end
			local own = if q.pet == pet then "гладят" else "рядом"
			return if q.gone then own .. ":догоняет" elseif q.freed then own .. ":домой" elseif q.pet == pet and pet.busy then own .. ":сцена" else own .. ":стоп"
		end
		function v.again() for i = #v.y.pets, 1, -1 do part(v.y.pets[i]) end fresh() end -- вышел и вошёл заново
		return v
	end

	local meshOf, SOFTS, SOFT = lib.meshOf, lib.SOFTS, lib.SOFT
	local function skin(pet, slot)
		local m = meshOf(pet.s)
		local nodes, index, at = pet.rig.nodes, pet.rig.index, table.create(#m.bones)
		for i, b in m.bones do at[i] = nodes[index[b]].world end
		lab.body(slot, m.id, pet.rig.scale, at)
		return m
	end
	local SLOT = { chief = 1, guard = 2, imp = 3, more = 4, visit = 5, fifth = 6 }
	local function key(t) return t.id end
	-- Чем занят: дело по плану или ход.
	local function state(pet, c)
		local act = Walk.doing(pet.track, c)
		if pet.extra and pet.extra(c) then return "прыжок с дорожки", nil end
		if act and act.act == "gone" then return "уходит", nil end
		if act and pet.doing then return act.act, act end
		local x, _, z, _, tau, leg = Walk.place(pet.track, c)
		if leg then return (if leg.how == "leap" then "прыгает" else "идёт"), act end
		return if act then act.act .. "?" else "стоит", act
	end
	local function own(pet, t, c) -- его ли это вещь сейчас: дело у неё идёт, вот-вот начнётся или только что кончилось
		for _, a in pet.track.acts do if a.cx == t.cx and a.cz == t.cz and c > a.a - 0.6 and c < a.b + 1.2 then return true end end
		return false
	end

	local LONG = tonumber(arg[4] or "") or 300
	print(string.format("# двор %d: %d вещей: %s", number_, #list, decor))

	local patting = what == "pat" or arg[#arg] == "pat"
	if arg[3] == "why" then for _, s in conf.live do for _, l in Walk.why(Walk.new(Decor.unpack(decor), 1, 0), s, 1) do print(l) end end return end
	if what == "price" then -- цена Walk.able: поле двора, одна вещь на шестерых, все вещи на шестерых. Зверь выросший там, где задан рост
		local six = { "storm_wolf", "frost_mammoth", "astral_leviathan", "phoenix", "crystal_dimetrodon", "ember_tarsier" }
		local field, one, all, worst, whole = 0, 0, 0, 0, 0
		local tries, pieces, last = 20, {}, lab.cpu()
		Walk.rest = function() local now = lab.cpu() table.insert(pieces, now - last) last = lab.cpu() end -- между отдачами кадра: меньше куска не бывает
		for _ = 1, tries do
			local t0 = lab.cpu() last = t0
			local F = Walk.field(Walk.boxes(list))
			field += lab.cpu() - t0
			local sum = 0
			for _, t in list do
				local t1 = lab.cpu() last = t1
				for _, s in six do Walk.able(F, s, 1, t) end
				local d = lab.cpu() - t1
				sum += d worst = math.max(worst, d)
			end
			all += sum one += sum / #list
		end
		print(string.format("цена|двор %d|вещей %d|поле %.2f мс|одна вещь на 6 зверей %.2f, худшая %.2f|все вещи на 6 зверей %.2f|кусок между отдачами: 99 из 100 до %.2f, худший %.2f", number_, #list, field / tries * 1000, one / tries * 1000, worst * 1000, all / tries * 1000, (function() table.sort(pieces) return pieces[math.ceil(#pieces * 0.99)] * 1000 end)(), pieces[#pieces] * 1000))
		return
	end
	if what == "able" then -- кому какая вещь по росту, и хватит ли сдвинуть тесную на 1..3 клетки, не отняв место у других
		local function look(things) -- вещь -> лучшая оценка среди жильцов
			local F, out, by = Walk.field(Walk.boxes(things)), {}, {}
			for i, t in things do
				out[i] = 0
				for _, s in conf.live do
					local a = Walk.able(F, s, 1, t)
					out[i] = math.max(out[i], a) by[s] = (by[s] or 0) + (if a > 0 then 1 else 0)
				end
			end
			return out, by
		end
		local function sum(q) local n = 0 for _, v in q do n += if v > 0 then 1 else 0 end return n end
		local base, by = look(list)
		local now, cured, steps = table.clone(list), 0, {}
		local best = sum(base)
		for i, t in list do
			if base[i] == 0 then
				local done = false
				for far = 1, 3 do
					for dx = -far, far do
						for dz = -far, far do
							local try = { id = t.id, cx = t.cx + dx, cz = t.cz + dz, r = t.r }
							if not done and math.max(math.abs(dx), math.abs(dz)) == far and Decor.free(now, try, i) then
								local was = now[i] now[i] = try
								local n = sum((look(now)))
								if n > best then best, done = n, true cured += 1 table.insert(steps, t.id .. far) else now[i] = was end
							end
						end
					end
				end
			end
		end
		local text = "" for _, s in conf.live do text ..= string.format(" %s %d", s, by[s] or 0) end
		print(string.format("можно|двор %d|вещей %d|кому-то по росту %d|сдвинули %d: %s|стало %d|каждому:%s", number_, #list, sum(base), cured, table.concat(steps, " "), best, text))
		return
	end
	if what == "plan" then -- только план: дела в минуту, к каким вещам никто не пришёл, сколько ждали, цена
		local srv0, spent = server(START), 0
		local BY = {}
		-- Куски между отдачами кадра, по часам процессора: чьё место кода самое долгое
		local pieces, slow, last0, was0 = {}, {}, lab.cpu(), "начало"
		Walk.rest = function()
			local now = lab.cpu()
			local here = string.gsub(string.match(debug.traceback("", 2), "[^\n]+\n[^\n]*") or "", "%s+", " ")
			table.insert(pieces, now - last0)
			local key = was0 .. " -> " .. here
			slow[key] = math.max(slow[key] or 0, now - last0)
			was0, last0 = here, lab.cpu()
		end
		local acts, went, many, idle, alive, rims = {}, {}, 0, {}, {}, {}
		for f = 1, LONG * 10 do
			local c = START + f / 10
			local t0 = os.clock()
			last0, was0 = lab.cpu(), "начало"
			srv0.tick(c)
			spent += os.clock() - t0
			for _, a in srv0.S.pets do
				if not Walk.here(a, c) then continue end
				local act = Walk.doing(a, c)
				alive[a.role] = (alive[a.role] or 0) + 0.1
				if act and act.cx >= 0 then
					local key = a.role .. act.a
					if not acts[key] then acts[key] = true many += 1 BY[a.role] = (BY[a.role] or 0) + 1 went[`{act.cx},{act.cz}`] = (went[`{act.cx},{act.cz}`] or 0) + 1 end
				end
				local ax, az, aw, _, _, leg = Walk.place(a, c)
				local out = Walk.beyond(a, c)
				if out > 1.3 and math.abs(az) < 94 then local q = if leg then (if leg.how == "leap" then "прыжок" else "ход") else "стоя" rims[q] = rims[q] or { 0, 0 } rims[q][1] += 0.1 if out > rims[q][2] then rims[q] = { rims[q][1], out, string.format("%s %.1f %.1f с %.1f", a.s, ax, az, c - START) } end end
				if act and (act.cx >= 0 or act.act ~= "look") or leg then idle[a] = idle[a] or {} if idle[a].since and c - idle[a].since > 5 then print(string.format("стоял|%s %s|%.1f с|с %.1f", a.s, a.role, c - idle[a].since, idle[a].since - START)) end idle[a].since = nil
				else idle[a] = idle[a] or {} idle[a].since = idle[a].since or c end
			end
		end
		if arg[6] == "куски" then
			table.sort(pieces)
			local names = {}
			for k in slow do table.insert(names, k) end
			table.sort(names, function(p, q) return slow[p] > slow[q] end)
			local over = 0
			for _, v in pieces do over += if v > 0.002 then 1 else 0 end
			print(string.format("куски|двор %d|%d штук, 99 из 100 до %.2f мс, дольше 2 мс %d, худший %.2f", number_, #pieces, pieces[math.ceil(#pieces * 0.99)] * 1000, over, pieces[#pieces] * 1000))
			for i = 1, math.min(8, #names) do print(string.format("  %.2f мс %s", slow[names[i]] * 1000, names[i])) end
		end
		local none, F = {}, srv0.S.F -- не пришли: ! негде встать никому из жильцов, ~ встать есть где, а сцена не влезает, + всё влезает
		for _, t in list do
			if not went[`{t.cx},{t.cz}`] then
				local best = 0
				for _, s in conf.live do best = math.max(best, (Walk.able(F, s, 1, t))) end
				table.insert(none, t.id .. (if best == 0 then "!" elseif best == 1 then "~" else "+"))
			end
		end
		for q, v in rims do print(string.format("забор|двор %d|%s|%.1f с|дальше всего %.1f|%s", number_, q, v[1], v[2], v[3])) end -- размах по плану дальше 1,3 за забором
		local stat = {}
		for k, n in srv0.S.stat do table.insert(stat, k .. " " .. n) end table.sort(stat)
		local life = {} for k, n in alive do table.insert(life, string.format("%s %.0f", k, n)) end
		print(string.format("план|двор %d|дел в минуту %.1f (%s)|никто не пришёл к %d из %d: %s|план %.0f мс|%s|во дворе с: %s", number_, many * 60 / LONG, (function() local q = {} for r, n in BY do table.insert(q, r .. " " .. n) end table.sort(q) return table.concat(q, " ") end)(), #none, #list, table.concat(none, " "), spent * 1000, table.concat(stat, ", "), table.concat(life, ", ")))
		return
	end
	if what == "reach" then -- размах на ходу, в прыжке и на месте: каждый вид один в пустом дворе
		decor, list = "", {}
		for s in Walk.SIZE do
			if arg[2] ~= "all" and not string.find(s, arg[2], 1, true) then continue end
			conf.live, conf.visit = { s }, {}
			local m, kind = meshOf(s), {}
			for i, b in m.bones do kind[i] = if SOFTS(m)[i] then 3 elseif string.find(b, "^Wing") or string.find(b, "^Fin") or string.find(b, "^Fluke") or string.find(b, "^Float") then 2 else 1 end
			for _, how in { "walk", "leap", "stand" } do
				local srv, v = server(START), viewer(W, 7, START)
				for f = 1, LONG * HZ do
					local c = START + f / HZ
					if f % 6 == 0 then srv.tick(c) end
					v.set(srv.text) v.step(1 / HZ, c)
					local pet = v.y.pets[1]
					if not pet or f % 4 ~= 0 or f < 60 then continue end
					local x, z, w, _, tau, leg = Walk.place(pet.track, pet.c)
					local eats = false for _, q in pet.track.acts do eats = eats or q.act == "bowl" and pet.c > q.a and pet.c < q.b + 0.5 end -- у миски подшагивает: это не стойка
					if eats then continue end
					if how == (if leg and leg.how == "leap" or tau then "leap" elseif leg then "walk" else "stand") then skin(pet, 1) lab.span(1, V3(x, 0, z), w, kind) end
				end
				print(string.format("размах|%s|%s|мелкий|%s", s, how, lab.span()))
				for _, pet in v.y.pets do v.Life.over(pet) pet.rig:destroy() end
			end
		end
		return
	end
	if what == "run" or what == "film" or what == "pat" then
		W.seed = 7
		local srv = server(START) _G.SRV = srv
		local v = viewer(W, 7 + conf.seed, START)
		if #srv.crowd > 0 then print("# не поместились: " .. table.concat(srv.crowd, " ")) end
		local open: { [string]: any } = {}
		local function hit(kind, who, other, depth, norm, c, bone, bone2, st, st2)
			local k = kind .. who.role .. other
			local e = open[k]
			if not e or c - e.last > 0.4 then
				if e then e.flush() end
				e = { from = c, depth = 0, long = 0 }
				e.flush = function()
					print(string.format("%s|%d|%s %s|%s|%.2f|%.2f|%.1f|%.1f|%s|%s|%s|%s|%.1f %.1f", kind, number_, who.s, who.role, other, e.depth, e.norm, e.at - START, e.last - e.from, e.bone, e.bone2, e.st, e.st2, e.x, e.z))
				end
				open[k] = e
			end
			e.last = c
			if depth > e.depth then e.depth, e.norm, e.at, e.bone, e.bone2, e.st, e.st2, e.x, e.z = depth, norm, c, bone, bone2, st, st2, who.at.Position.X, who.at.Position.Z end
		end
		local mem: { [any]: any } = {}
		local tally = {}
		-- лента
		local film = what == "film"
		local os_bones = lib.bones -- углы костей вместо кадров: bones=Head,Neck
		local t0, gap, fx, fz, span, deg, shots, up = lib.num(4, 10), lib.num(5, 0.2), lib.num(6, 0), lib.num(7, 50), lib.num(8, 24), lib.num(9, 30), lib.num(10, 8), lib.num(11, 0.55)
		local TW, TH, COL, taken, tags = 420, 320, 4, 0, {}
		if film then LONG = t0 + gap * shots + 0.1 lab.sheet(TW * COL, TH * math.ceil(shots / COL)) end
		local slots, many = {}, 0
		for i, t in v.y.list do slots[i] = 1000 + 20 * i end

		for f = 1, LONG * HZ do
			local c = START + f / HZ
			if patting then v.pat(c) end
			local now = v.time(c)
			if f % 6 == 0 then srv.tick(now.t) end
			v.set(srv.text)
			v.step(1 / HZ, now)
			if film then
				lib.fall(1 / HZ)
				if c - START < t0 + taken * gap - 1e-4 or taken >= shots then continue end
			end
			local solid = f % EACH == 0 or film
			local pets = v.y.pets
			for _, pet in pets do
				local slot = SLOT[pet.role]
				local m = skin(pet, slot)
				local q = mem[pet]
				if not q then q = { since = c, spot = pet.at.Position } mem[pet] = q end
				local st, act = state(pet, pet.c)
				local touch, phase = v.touch, v.phase(pet)
				if phase ~= "" then st ..= "[" .. phase .. "]" end
				tally[pet.s] = tally[pet.s] or { all = 0, act = 0, acts = {} }
				tally[pet.s].all += 1 / HZ
				if act and act.cx >= 0 then tally[pet.s].act += 1 / HZ tally[pet.s].acts[act.act .. act.a] = true end
				if film then continue end
				-- Скачки: точка шкуры и сам зверь.
				local h = pet.rig.height
				local shift, vert = lab.moved(slot)
				local p = pet.at.Position
				local air = pet.rig.anim.tau ~= nil or pet.drop ~= nil or st == "прыжок с дорожки"
				local h1, h2 = q.h1, q.h2
				if h1 and h2 and q.frames > 4 and h2.d > 0.4 * h or h1 and h2 and q.frames > 4 and h2.d > 0.16 * h and h2.d > 2 * math.max(h1.d, shift) then hit("скачок точки", pet, "", h2.d, 0.16 * h, h2.t, h2.b, "", h1.st .. ">" .. st, "") end
				q.h1, q.h2 = h2, { d = shift, t = c, b = m.bones[vert] or "", st = st }
				if q.p then
					local vel = (p - q.p) * HZ
					if q.v and q.frames > 6 then
						local dv = (vel - q.v).Magnitude
						local norm = if air or q.air then 40 else 6
						local swap = false -- дело только что началось или кончилось
						for _, a in pet.track.acts do swap = swap or a.cx >= 0 and (math.abs(pet.c - a.a) < 0.6 or math.abs(pet.c - a.b) < 0.6) end
						if dv > norm then hit(if st == "прыжок с дорожки" or q.st == "прыжок с дорожки" then "рывок гостя" elseif swap then "рывок на смене" elseif act and act.cx >= 0 then "рывок в сцене" else "рывок в ходьбе", pet, "", dv, norm, c, "", "", (q.st or "") .. ">" .. st, string.format("ушёл на %.2f", (p - q.p).Magnitude)) end
					end
					q.v = vel
				end
				if touch and pet.role ~= "visit" then -- по каждой ласке: скачок места, отставание от плана
					touch.by = touch.by or {}
					local z = touch.by[pet.role] or { s = pet.s, own = touch.pet == pet, hop = 0, hopAt = "", lag = 0, late = nil, body = 0, thing = 0 }
					touch.by[pet.role] = z
					local d = if q.p then (p - q.p).Magnitude else 0
					if z.d1 and z.d2 and z.d2 > 0.25 and z.d2 > 2 * math.max(z.d1, d) and z.d2 - math.max(z.d1, d) > z.hop then z.hop, z.hopAt = z.d2 - math.max(z.d1, d), z.st or "" end
					z.d1, z.d2, z.st = z.d2, d, st
					local x, y2 = Walk.place(pet.track, now.t)
					local path = pet.doing and pet.doing.scene.path and not pet.hold and not pet.drop
					local far = ((p - V3(x, 0, y2)) * V3(1, 0, 1)).Magnitude
					if touch.gone and not path then
						if far > z.lag then z.lag = far end
						if far > 0.5 then z.late = c - touch.gone end
						z.sec = math.max(z.sec or 0, math.abs(now.t - pet.c))
						if pet.hold then z.out = c - touch.gone end
					end
				end
				if touch and touch.gone and c > touch.gone + 6.9 and not touch.told and pet == pets[#pets] then
					touch.told = true
					for role, z in touch.by do print(string.format("ласка|%d|%.1f|%s %s|%s|%s %.1f из %.1f, ласка %d|скачок %.2f %s|отстал на %.2f|догнал через %s|секунд плана %.2f|шёл домой после пуска %s|в соседа %.2f|в вещь %.2f", number_, touch.from - START, z.s, role, if z.own then "ГЛАДЯТ" else "рядом", touch.act, touch.sec, touch.long, touch.n, z.hop, z.hopAt, z.lag, if z.late then string.format("%.2f", z.late) else "0", z.sec or 0, if z.out then string.format("%.2f", z.out) else "0", z.body, z.thing)) end
				end
				if now.held then q.since, q.rootAt = c, c end
				q.p, q.air, q.st, q.frames = p, air, st, (q.frames or 0) + 1
				-- Стоит без дела.
				local idle = not (act and act.act ~= "look") and st ~= "прыжок с дорожки"
				if not idle or ((p - q.spot) * V3(1, 0, 1)).Magnitude > 0.6 then
					if idle and c - q.since > 5 then print(string.format("стоял|%d|%s %s||%.1f|5|%.1f||||||%.1f %.1f", number_, pet.s, pet.role, c - q.since, q.since - START, q.spot.X, q.spot.Z)) elseif not idle and q.idle and c - q.since > 5 then print(string.format("стоял|%d|%s %s||%.1f|5|%.1f||||||%.1f %.1f", number_, pet.s, pet.role, c - q.since, q.since - START, q.spot.X, q.spot.Z)) end
					q.since, q.spot = c, p
				end
				q.idle = idle
				if not q.root or ((p - q.root) * V3(1, 0, 1)).Magnitude > 2 then
					if q.root and c - q.rootAt > 30 then print(string.format("не сходил с места|%d|%s %s||%.1f|30|%.1f||||||%.1f %.1f", number_, pet.s, pet.role, c - q.rootAt, q.rootAt - START, q.root.X, q.root.Z)) end
					q.root, q.rootAt = p, c
				end
				if not solid then continue end
				local soft = SOFTS(m)
				if st ~= "прыжок с дорожки" and st ~= "уходит" then
					for side = -1, 1, 2 do
						local d, b = lab.wall(slot, V3(if side < 0 then -60 else 29.2, -9, 14), V3(if side < 0 then -29.2 else 60, 6, 133), V3(side, 0, 0), soft)
						if d and d - 29.2 > 0.3 then hit("в заборе", pet, if side < 0 then "левый" else "правый", d - 29.2, 0.3, c, m.bones[b], "", st, "") end
						local e, g = lab.wall(slot, V3(if side < 0 then -60 else 31.5, -9, -9), V3(if side < 0 then -31.5 else 60, 60, 120), V3(side, 0, 0), soft)
						if e then hit("за двором", pet, if side < 0 then "слева" else "справа", e - 31.5, 0.3, c, m.bones[g], "", st, "") end
					end
					local d, b = lab.wall(slot, V3(-60, -9, 95.6), V3(-8, 6, 120), V3(0, 0, 1), soft)
					local d2, b2 = lab.wall(slot, V3(8, -9, 95.6), V3(60, 6, 120), V3(0, 0, 1), soft)
					if d2 and (not d or d2 > d) then d, b = d2, b2 end
					if d and d - 95.6 > 0.3 then hit("в заборе", pet, "дальний", d - 95.6, 0.3, c, m.bones[b], "", st, "") end
					local e, g = lab.wall(slot, V3(-60, -9, -60), V3(60, 60, 0), V3(0, 0, -1), soft)
					if e then hit("за двором", pet, "дорога", e, 0.3, c, m.bones[g], "", st, "") end
				end
			end
			if film and os_bones then
				for _, pet in pets do if pet.s == arg[6] then local row = {} for _, n in string.split(os_bones, ",") do local r = pet.at:ToObjectSpace(pet.rig:node(n)) local x, y, z = r.Rotation:ToEulerAnglesYXZ() table.insert(row, string.format("%s %.0f %.0f %.0f", n, math.deg(x), math.deg(y), math.deg(z))) end local _, _, _, _, _, leg = Walk.place(pet.track, pet.c) print(string.format("%.2f %s %.1f %.1f ", c - START, if leg then leg.how else state(pet, pet.c), pet.at.Position.X, pet.at.Position.Z) .. table.concat(row, " | ")) end end -- lab_bones
				taken += 1
				if taken >= shots then return end
				continue
			end
			if film then
				local y = v.y
				local mid = V3(fx, FLOOR + 3.5, fz)
				for _, pet in pets do if pet.s == arg[6] then mid = V3(pet.at.Position.X, FLOOR + 0.42 * pet.rig.height, pet.at.Position.Z) end end -- вид вместо x: камера едет за ним
				local w = math.rad(deg)
				local cam = CFrame.lookAt(mid + V3(math.sin(w), up, math.cos(w)).Unit * span * 1.55, mid)
				W.camera.CFrame = cam
				for _, pet in pets do lab.draw(SLOT[pet.role]) end
				local n, close, near = 0, "drum", 1e9
				for i, item in v.Dec.all[W.player].items do
					local far = (Decor.at(item.t).Position - mid).Magnitude
					if far < near then near, close = far, item.t.id end
					for j, p in item.pieces do lab.rigid(slots[i] + j, meshOf("decor_" .. item.t.id .. "." .. p.part.Name).id, p.part.CFrame, p.part.Size / p.size) lab.draw(slots[i] + j) end
				end
				lib.trinkets(close)
				lab.shoot(TW * (taken % COL), TH * (taken // COL), TW, TH, cam, 38, FLOOR, mid)
				local note = ""
				for _, pet in pets do if pet.s == arg[6] then local _, _, _, _, _, leg = Walk.place(pet.track, pet.c) note = string.format(" %s %.1f %.1f", if leg then leg.how else state(pet, pet.c), pet.at.Position.X, pet.at.Position.Z) end end
				table.insert(tags, string.format("%.2f", c - START) .. note)
				taken += 1
				continue
			end
			if not solid then continue end
			local box = {}
			for i, pet in pets do local lo, hi = lab.box(SLOT[pet.role]) box[i] = { lo = lo, hi = hi } end
			for i, item in v.Dec.all[W.player].items do
				local t = item.t
				if Decor.items[t.id].kind == "flat" or (SOFT[t.id] or 0) > 50 then continue end
				local put = {}
				for a, pet in pets do
					local b = box[a]
					local worst, at, bone = 0, nil, nil
					local mine
					for j, p in item.pieces do
						local r, o = p.part.Size.Magnitude / 2, p.part.CFrame.Position
						if o.X + r < b.lo.X or o.X - r > b.hi.X or o.Y + r < b.lo.Y or o.Y - r > b.hi.Y or o.Z + r < b.lo.Z or o.Z - r > b.hi.Z then continue end
						if mine == nil then mine = own(pet, t, pet.c) end
						if mine then break end
						if not put[j] then put[j] = true lab.rigid(slots[i] + j, meshOf("decor_" .. t.id .. "." .. p.part.Name).id, p.part.CFrame, p.part.Size / p.size) end
						local d, q, g = lab.gap(SLOT[pet.role], slots[i] + j, 0, SOFTS(meshOf(pet.s)))
						if -d > worst then worst, at, bone = -d, p.part.Name, g end
					end
					local norm = SOFT[t.id] or 0.3
					local z = v.touch and v.touch.by and v.touch.by[pet.role]
					if z and worst > norm then z.thing = math.max(z.thing, worst) end
					if worst > norm then
						local busy = ""
						for _, o in pets do if o ~= pet and own(o, t, o.c) then busy = "с ней " .. o.s end end
						hit("в чужой вещи", pet, string.format("%s %d,%d", t.id, t.cx, t.cz), worst, norm, c, meshOf(pet.s).bones[bone], at, (state(pet, pet.c)) .. " " .. v.phase(pet), busy)
					end
				end
			end
			for a = 1, #pets do for b = a + 1, #pets do
				local p, q = box[a], box[b]
				if p.lo.X > q.hi.X or q.lo.X > p.hi.X or p.lo.Y > q.hi.Y or q.lo.Y > p.hi.Y or p.lo.Z > q.hi.Z or q.lo.Z > p.hi.Z then continue end
				local A, B = pets[a], pets[b]
				local ma, mb = meshOf(A.s), meshOf(B.s)
				local d, _, x, y = lab.clash(SLOT[A.role], SLOT[B.role], SOFTS(ma), SOFTS(mb))
				for _, pet in { A, B } do local z = v.touch and v.touch.by and v.touch.by[pet.role] if z and d and d > 0.3 then z.body = math.max(z.body, d) end end
				if d and d > 0.3 then hit("зверь в звере", A, B.s .. " " .. B.role, d, 0.3, c, ma.bones[x], mb.bones[y], (state(A, A.c)) .. " " .. v.phase(A), (state(B, B.c)) .. " " .. v.phase(B)) end
			end end
		end
		if film then
			lab.save("out/lab/strip.ppm")
			lab.write("out/lab/strip.txt", `{TW} {TH} {COL}\ndvor {number_}\n` .. table.concat(tags, "\n"))
			return
		end
		for _, e in open do e.flush() end
		print("# гости: " .. table.concat(srv.guests, ", "))
		for s, q in tally do local n = 0 for _ in q.acts do n += 1 end print(string.format("итог|%d|%s|%.0f с во дворе|%.0f с у вещей|дел %d", number_, s, q.all, q.act, n)) end
	elseif what == "two" then
		local srv = server(START) _G.SRV = srv
		local function world() return lab.load(lab.read("tools/lab/world.luau"), "=world")() end
		local A, B, C = viewer(W, 7, START), viewer(world(), 991, START), viewer(world(), 5503, START)
		local r = Walk.rng(conf.seed + 3)
		local late: { any } = {}
		local worst = { place = {}, act = {} }
		local n, same, joined, joinAt = 0, 0, nil, START + 15
		local texts = {} -- план доходит не сразу: до первого за 0,1 с, до второго за 0,3 с
		local shown = ""
		local since = {} -- с какой секунды у двоих разные дела
		local inside = nil
		local function busyWith(pet) return if pet and pet.doing then pet.doing.act.act .. string.format("%.1f", pet.doing.act.a) else "" end
		for f = 1, LONG * HZ do
			local c = START + f / HZ
			if f % 6 == 0 then srv.tick(c) end
			if srv.text ~= shown then shown = srv.text table.insert(texts, { c, shown }) end
			for _, q in texts do
				if c >= q[1] + 0.1 then A.set(q[2]) end
				if c >= q[1] + 0.3 and not q.b then q.b = true B.set(q[2]) end
			end
			while texts[2] and c >= texts[2][1] + 0.3 do table.remove(texts, 1) end
			A.step(1 / HZ, c)
			if f % 2 == 0 then B.step(2 / HZ, c + (r() - 0.5) * 0.04) end -- 30 кадров, часы дрожат
			if f % 6 == 0 then
				for role, a in A.y.by do
					local b = B.y.by[role]
					if not b or b.s ~= a.s then continue end
					n += 1
					local d = (a.at.Position - b.at.Position).Magnitude
					if not worst.place[role] or d > worst.place[role].d then worst.place[role] = { d = d, t = c, s = a.s, st = (state(a, a.c)) } end
					if busyWith(a) ~= busyWith(b) then
						since[role] = since[role] or { t = c, s = a.s, st = (state(a, a.c)), a = busyWith(a), b = busyWith(b) }
					elseif since[role] then
						local q = since[role] since[role] = nil
						local long = c - q.t
						if long > 0.15 then print(string.format("разные дела|%d|%s %s|%.2f с|в %.1f|%s / %s", number_, q.s, role, long, q.t - START, q.a, q.b)) end
						if not worst.act[role] or long > worst.act[role] then worst.act[role] = long end
					end
				end
			end
			-- Третий входит, когда у кого-то сцена в разгаре.
			if not inside and c > joinAt then
				for role, a in A.y.by do
					local act = a.doing and a.doing.act
					if act and act.cx >= 0 and c - act.a > 1.5 and act.b - c > 2.5 then
						C.again()
						inside = { t = c, who = role, act = act.act, got = {}, hop = {} }
						break
					end
				end
			end
			if inside then
				if C.text ~= A.text then C.set(A.text) end
				C.step(1 / HZ, c)
				local all = true
				for role, a in A.y.by do
					local b = C.y.by[role]
					if inside.got[role] then
						local q = inside.got[role]
						if b and b.s == a.s then
							local m, by, u, ua = 0, "", 0, 0
							for i, node in b.rig.nodes do -- кости двух экранов; скачок вошедшего сверх того, что у первого в этот же миг
								local p, z = node.world.Position, a.rig.nodes[i]
								local e = (p - z.world.Position).Magnitude
								if e > m then m, by = e, node.name end
								if q.was and q.was[i] then
									u = math.max(u, (p - q.was[i]).Magnitude) ua = math.max(ua, (z.world.Position - q.wasA[i]).Magnitude)
								end
							end
							q.was, q.wasA = {}, {}
							for i, node in b.rig.nodes do q.was[i], q.wasA[i] = node.world.Position, a.rig.nodes[i].world.Position end
							local hop = u - math.max(ua, q.u or 0) -- вдвое быстрее прошлого кадра и быстрее соседа
							if q.u and hop > q.hop then q.hop, q.hopAt = hop, c - inside.t end
							q.u = u
							local close = (a.at.Position - b.at.Position).Magnitude
							if close > 0.3 then q.far = c end
							if busyWith(a) ~= busyWith(b) then q.other = c end
							if c - inside.t > 1 and m > (q.m or 0) then q.m, q.by, q.mAt = m, by, c - inside.t end
							q.h = a.rig.height
						end
					elseif b and b.s == a.s and b.c > -1e8 then inside.got[role] = { seen = c, hop = 0, far = c, other = c, s = a.s, start = busyWith(a), role = role } end
				end
				if c > inside.t + 4 then
					for role, q in inside.got do
						print(string.format("вошёл|%d|%s %s|%.1f|%s|появился через %.2f|место %.2f|дело %.2f|после секунды кость %s в стороне на %.2f в +%.2f|прыжок %.2f из %.1f в +%.2f", number_, q.s, role, inside.t - START, if q.start == "" then "ходит" else q.start, q.seen - inside.t, q.far - inside.t, q.other - inside.t, q.by or "", q.m or 0, q.mAt or 0, q.hop, q.h or 0, q.hopAt or 0))
					end
					inside, joinAt = nil, c + 8
				end
			end
		end
		for role, q in worst.place do print(string.format("место у двоих|%d|%s %s|%.2f|в %.1f|%s", number_, q.s, role, q.d, q.t - START, q.st)) end
		-- Одни и те же звуки сцен в одно время.
		local lost, most, all = 0, 0, 0
		for i, x in { A, B } do
			local o = if i == 1 then B else A
			for _, q in x.cues do
				all += 1
				local best = 9
				for _, p in o.cues do if p.name == q.name and p.role == q.role then best = math.min(best, math.abs(p.t - q.t)) end end
				if best > 0.25 then lost += 1 print(string.format("звук без пары|%d|%s %s|%.1f|экран %d", number_, q.role, q.name, q.t - START, i)) else most = math.max(most, best) end
			end
		end
		print(string.format("итог|%d|сверок %d|звуков %d, без пары %d, расходятся не больше чем на %.2f с", number_, n, all, lost, most))
	end
end
