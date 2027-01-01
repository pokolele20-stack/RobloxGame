-- Звери двора у вещей без Roblox. Как звать: tools/lab/run.sh.
-- check ... auto 60 pat: только ласка, девять раз за дело; лапа, проехавшая больше 0,3, это отказ
-- check ... auto 60 cut: ещё и обрыв в пяти случайных мигах (три раза дело пропало, два раза гладят) и опоздавший зритель
--   check <вещь|all> <зверь|all> [small|grown|both] [стороны через запятую 0..7] : нарушения docs/build/check.md, худшие сверху
--   strip <вещь> <зверь> [small|grown] [сторона] [зерно] [с] [по] [шаг] [камера]   : лента кадров в out/lab/strip.ppm и подписи рядом
--   trace <вещь> <зверь> [small|grown] [сторона] [зерно]                          : числа по кадрам
local W = lab.load(lab.read("tools/lab/world.luau"), "=world")()
local V3, CF = Vector3.new, CFrame.new
local Life, Rig, Dec, Party = W.mod("YardLife"), W.mod("Rig"), W.mod("YardDecor"), W.mod("Party")
local Play = W.mod("Play")
local Walk, Decor, Rules = W.shared("Walk"), W.shared("Decor"), W.shared("Yard")
local FLOOR, HZ = Rules.FLOOR, if arg[1] == "reach" then 30 else 60
local GROWN = 1.9
local SOFT = { nest = 1.4, puff = 1.6, drift = 99, leaves = 99, pond = 99, snowball = 0.6, bush = 1.2, fir = 1.2, pup = 0.6 } -- на сколько сюда можно уйти: солома, зефир, снег, вода
local mode, WHAT, WHO, SIZE = arg[1] or "check", arg[2] or "drum", arg[3] or "all", arg[4] or "both"

local function thingAt(id) return { id = id, cx = 7, cz = 9, r = 0 } end
-- Место зверя у вещи: как у плана (Walk.choices): мордой к вещи с одной из восьми сторон, на ровной посередине.
local function stance(t, body, side)
	local at, it = Decor.at(t).Position, Decor.items[t.id]
	if it.kind == "flat" then
		local x, z = Walk.spot(Walk.cell(at.X, at.Z))
		return x, z, side * math.pi / 4
	end
	local boxes = Walk.boxes({ t })
	local o = boxes[side % #boxes + 1]
	local a = (side % 4 + (if side < 4 then 0 else 0.5)) * math.pi / 2
	if Decor.items[t.id].front then a = Walk.sides(t, side % 4)[side // 4 + 1] end
	local ux, uz = math.sin(a), math.cos(a)
	local e = math.min(if math.abs(ux) > 1e-6 then o.hx / math.abs(ux) else 1e9, if math.abs(uz) > 1e-6 then o.hz / math.abs(uz) else 1e9)
	local d = e + body.nose + 0.35
	return o.x + ux * d, o.z + uz * d, a, o.x, o.z
end
local mesh = {}
local function meshOf(name) local m = mesh[name] if not m then local id, bones = lab.mesh("out/lab/" .. name .. ".mesh") m = { id = id, name = name, bones = bones, at = {} } for i, b in bones do m.at[b] = i end mesh[name] = m end return m end

-- Один прогон. eye(t, pet, items, c) зовётся каждый кадр.
local HOW: any = {} -- long=4.2: дело ровно столько секунд
local function run(id, s, big, side, seed, eye, opt)
	opt = opt or {}
	W.seed = 7 + seed * 131
	table.clear(Rig.moveParts) table.clear(Rig.moveFrames) table.clear(W.sparks)
	local list = { thingAt(id) }
	for _, t in opt.full or {} do table.insert(list, t) end
	local who = W.player
	who._a.Decor = Decor.pack(list)
	Dec.all = Dec.all table.clear(Dec.all)
	local k = if big then GROWN else 1
	local body = Walk.body(s, k)
	local x, z, w, px, pz = stance(list[1], body, side)
	local mid = Decor.at(list[1]).Position
	local fan = Decor.items[id].fan == s
	local long = if HOW and HOW.long then HOW.long elseif fan then 8.6 + (seed % 3) * 0.8 else math.max(Decor.items[id].long or 0, 5.4 + (seed % 4) * 0.6)
	local a = 100 + seed * 0.35
	local act = { act = Walk.act(id), a = a, b = a + long, cx = list[1].cx, cz = list[1].cz, x = px or mid.X, z = pz or mid.Z }
	local track = { role = if big then "visit" else Rules.ROLE[s], s = s, m = "normal", g = "", n = 1, k = k, body = body, legs = {}, acts = { act }, x = x, z = z, w = w, from = 0 }
	TIGHT = { track = track, thing = list[1] }
	local yard = { base = CF(), plot = 1, player = who, pets = {}, by = {}, cue = function(name, _, power) if eye and opt.cue then opt.cue(name, power) end end, list = list, F = nil, L = nil, tracks = { track } }
	for i = 1, if opt.full then 2 else 0 do -- в полном дворе ещё двое, у ограды
		table.insert(yard.tracks, { role = "near" .. i, s = "night_panther", m = "normal", g = "", n = 1, k = 1, body = Walk.body("night_panther", 1), legs = {}, acts = {}, x = (2 * i - 3) * 24, z = 80, w = 0, from = 0 })
	end
	if opt.near then -- сосед стоит за вещью, боком к ней: near= от середины вещи до его середины
		local away = (mid - V3(x, 0, z)) * V3(1, 0, 1)
		local p = mid + away.Unit * opt.near
		table.insert(yard.tracks, { role = "near", s = "night_panther", m = "normal", g = "", n = 1, k = 1, body = Walk.body("night_panther", 1), legs = {}, acts = {}, x = p.X, z = p.Z, w = math.atan2(away.X, away.Z) + math.pi / 2, from = 0 })
	end
	Dec.update(1 / HZ, true) Dec.update(1 / HZ, true)
	local pet
	if big then
		pet = Life.wrap(yard, Party.petRig(s, "normal", Party.reach({ s = s, m = "normal", level = 10 }, 6, 0.55) * GROWN), track)
	else
		pet = Life.new(yard, track)
	end
	yard.pets = { pet }
	if opt.rest then for i, p in Dec.all[who].items[1].pieces do opt.rest[i] = { p.part.CFrame, p.part.Size } end end
	local clock = { t = a - 1, rate = 1, held = false, flag = "", stop = nil }
	local owner = CF(mid) * V3(9, 4.5, 16)
	local start = a + (opt.late or -1)
	local off, held = 0, 0
	local ghost
	for f = 0, (long + 2.2 - (opt.late or -1)) * HZ do
		clock.t = start + (f - off) / HZ
		if opt.cut and clock.t - a >= opt.cut then
			if not opt.pat then track.acts = {} -- вещь взяли или план переписали
			elseif held < 1.6 * HZ then -- гладят: часы двора встали, зверь повернулся, потом отпустили
				held += 1 off += 1
				clock.stop, clock.held, clock.rate = clock.t, true, 0
			else clock.stop, clock.held, clock.rate = nil, false, 1 opt.pat = nil track.acts = { act } end
		end
		if opt.each then opt.each(clock, pet, who, f) end
		if opt.sudden and not opt.cut0 then -- план переписали, и дело позвали в тот же кадр
			if clock.t - a < opt.sudden then track.acts = {} else track.acts = { act } opt.cut0 = true end
		end
		if opt.gone and clock.t - a >= opt.gone then -- вещь забрали
			opt.gone, opt.took = nil, true
			track.acts = {}
			table.clear(yard.list)
			who._a.Decor = Decor.pack(yard.list)
		end
		if opt.come and clock.t - a >= opt.come then owner = pet.at * V3(3, 4, -6) end -- хозяин встал перед мордой
		if Play.work and not opt.slow then Play.work(1 / HZ, if opt.slice then nil else 1) end -- slow: телефон не успевает ничего построить
		Life.step(yard, pet, 1 / HZ, clock, owner, if clock.held then "me" else "watch")
		Rig.flush()
		Dec.update(1 / HZ, true)
		local item = Dec.all[who] and Dec.all[who].items[1]
		if item then ghost = item else for _, p in ghost.pieces do p.part.CFrame = CF(0, -500, 0) end end -- вещи уже нет: меряем только зверя
		if eye(clock.t - a, pet, item or ghost, long, body, yard) == false then break end
	end
	Life.over(pet)
	pet.rig:destroy()
end
W.run = run

local function pose(pet) -- сетка зверя в мире
	local m = meshOf(pet.s)
	local nodes, index, list = pet.rig.nodes, pet.rig.index, table.create(#m.bones)
	for i, b in m.bones do list[i] = nodes[index[b]].world end
	lab.body(1, m.id, pet.rig.scale, list)
	return m
end
local function pieces(item, id) -- части вещи местами 11, 12, ...
	local out = {}
	for i, p in item.pieces do
		local name = "decor_" .. id .. "." .. p.part.Name
		lab.rigid(10 + i, meshOf(name).id, p.part.CFrame, p.part.Size / p.size)
		out[i] = p.part.Name
	end
	return out
end

-- Мелочь сцен (play/Bits) и брызги: только на лентах.
local solid = {}
local function code(c) return string.format("%02X%02X%02X", math.clamp(c.R, 0, 1) * 255, math.clamp(c.G, 0, 1) * 255, math.clamp(c.B, 0, 1) * 255) end
local function cube(hex, glow, round)
	if glow then hex = hex .. "g" end
	if round then -- шар: вязаный бугор трубы
		if not solid[hex .. "o"] then
			local v, f, N, M = {}, {}, 20, 10
			for j = 0, M do for i = 0, N - 1 do local a, b = 2 * math.pi * i / N, math.pi * j / M table.insert(v, string.pack("<fff", 0.5 * math.sin(b) * math.cos(a), 0.5 * math.cos(b), 0.5 * math.sin(b) * math.sin(a))) end end
			for j = 0, M - 1 do for i = 0, N - 1 do local a, b, c, d = j * N + i, j * N + (i + 1) % N, (j + 1) * N + i, (j + 1) * N + (i + 1) % N for _, q in { a, b, c, b, d, c } do table.insert(f, string.pack("<i4", q)) end end end
			local n = tonumber(string.sub(hex, 1, 6), 16) :: number
			local out = { string.pack("<i4i4i4", #v, #f // 3, 0), table.concat(v) }
			for _ = 1, #v do table.insert(out, string.pack("<i4i4i4i4", 0, 0, 0, 0)) end
			for _ = 1, #v do table.insert(out, string.pack("<ffff", 1, 0, 0, 0)) end
			table.insert(out, table.concat(f))
			for _ = 1, #f do table.insert(out, string.pack("<BBBB", n // 65536, n // 256 % 256, n % 256, if glow then 1 else 0)) end
			lab.write("out/lab/_ball_" .. hex .. ".mesh", table.concat(out))
			solid[hex .. "o"] = lab.mesh("out/lab/_ball_" .. hex .. ".mesh")
		end
		return solid[hex .. "o"]
	end
	if not solid[hex] then
		local v, out = {}, { string.pack("<i4i4i4", 8, 12, 0) }
		for i = 0, 7 do table.insert(out, string.pack("<fff", (i % 2) - 0.5, (i // 2 % 2) - 0.5, (i // 4) - 0.5)) end
		for _ = 1, 8 do table.insert(out, string.pack("<i4i4i4i4", 0, 0, 0, 0)) end
		for _ = 1, 8 do table.insert(out, string.pack("<ffff", 1, 0, 0, 0)) end
		for _, i in { 0, 2, 1, 1, 2, 3, 4, 5, 6, 5, 7, 6, 0, 1, 4, 1, 5, 4, 2, 6, 3, 3, 6, 7, 0, 4, 2, 2, 4, 6, 1, 3, 5, 3, 7, 5 } do table.insert(out, string.pack("<i4", i)) end
		local n = tonumber(string.sub(hex, 1, 6), 16) :: number
		for _ = 1, 36 do table.insert(out, string.pack("<BBBB", n // 65536, n // 256 % 256, n % 256, if glow then 1 else 0)) end
		lab.write("out/lab/_cube_" .. hex .. ".mesh", table.concat(out))
		solid[hex] = lab.mesh("out/lab/_cube_" .. hex .. ".mesh")
	end
	return solid[hex]
end
local round = {}
local function tube(hex, glow: boolean?) -- круг вдоль оси X, как цилиндр Roblox
	local key = hex .. if glow then "n" else ""
	if not round[key] then
		local N, out = 28, {}
		table.insert(out, string.pack("<i4i4i4", 2 * N + 2, 4 * N, 0))
		for i = 0, N - 1 do local a = 2 * math.pi * i / N for _, x in { 0.5, -0.5 } do table.insert(out, string.pack("<fff", x, 0.5 * math.cos(a), 0.5 * math.sin(a))) end end
		for _, x in { 0.5, -0.5 } do table.insert(out, string.pack("<fff", x, 0, 0)) end
		for _ = 1, 2 * N + 2 do table.insert(out, string.pack("<i4i4i4i4", 0, 0, 0, 0)) end
		for _ = 1, 2 * N + 2 do table.insert(out, string.pack("<ffff", 1, 0, 0, 0)) end
		for i = 0, N - 1 do
			local a, b = 2 * i, 2 * ((i + 1) % N)
			for _, q in { 2 * N, a, b, 2 * N + 1, b + 1, a + 1, a, a + 1, b, b, a + 1, b + 1 } do table.insert(out, string.pack("<i4", q)) end
		end
		local n = tonumber(hex, 16) :: number
		for _ = 1, 12 * N do table.insert(out, string.pack("<BBBB", n // 65536, n // 256 % 256, n % 256, if glow then 1 else 0)) end
		lab.write("out/lab/_tube_" .. key .. ".mesh", table.concat(out))
		round[key] = lab.mesh("out/lab/_tube_" .. key .. ".mesh")
	end
	return round[key]
end
local function trinkets()
	local n = 0
	for _, p in Rig.root:GetChildren() do
		if p.ClassName == "MeshPart" and p:GetAttribute("Whole") then -- двойник части вещи (Bits:twin)
			n += 1 lab.rigid(100 + n, meshOf("decor_" .. WHAT .. "." .. p.Name).id, p.CFrame, p.Size / p:GetAttribute("Whole")) lab.draw(100 + n)
			continue
		elseif p.ClassName == "Part" and string.find(tostring(p.Shape), "Cylinder") then -- прозрачных сеток у листа нет: цвет смешан со снегом, круги друг в друге гуще
			local many = 1
			for _, q in Rig.root:GetChildren() do if q ~= p and string.find(tostring(q.Shape), "Cylinder") and q.Size.Y > p.Size.Y and (q.CFrame.Position - p.CFrame.Position).Magnitude < 1 then many += 1 end end
			local a, c, w = 1 - (p.Transparency or 0) ^ many, p.Color, { R = 0.89, G = 0.922, B = 0.98 }
			n += 1 lab.rigid(100 + n, tube(code({ R = w.R + (c.R - w.R) * a, G = w.G + (c.G - w.G) * a, B = w.B + (c.B - w.B) * a }), string.find(tostring(p.Material), "Neon") ~= nil), p.CFrame, p.Size) lab.draw(100 + n)
			continue
		end
		if p.ClassName == "Part" and p.Size and p.Size.Magnitude > 0.01 and (p.Transparency or 0) < 0.9 then
			if p:FindFirstChildOfClass("SpecialMesh") then n += 1 lab.rigid(100 + n, cube(code(p.Color), string.find(tostring(p.Material), "Neon") ~= nil, true), p.CFrame, p.Size) lab.draw(100 + n) elseif p.Shape then lab.dot(p.CFrame.Position, p.Size.X / 2, code(p.Color), 1 - (p.Transparency or 0)) else n += 1 lab.rigid(100 + n, cube(code(p.Color), string.find(tostring(p.Material), "Neon") ~= nil), p.CFrame, p.Size) lab.draw(100 + n) end
		end
	end
	for i, q in W.sparks do if q.tex and n < 90 then -- лист: пластинка, а не точка
			n += 1 local s = q.size * (1 - 0.8 * q.age / q.life)
			lab.rigid(100 + n, cube(code(q.color)), CF(q.p) * CFrame.Angles(i + 3 * q.age, 2 * i + 2 * q.age, i * 1.7), V3(0.75 * s, 0.04, 0.45 * s)) lab.draw(100 + n)
		else lab.dot(q.p, if q.smoke then q.size * (0.5 + 0.5 * q.age / q.life) else 0.35 * q.size * (1 - 0.7 * q.age / q.life), code(q.color), (if q.smoke then 0.45 else 0.95) * (1 - (q.age / q.life) ^ 2)) end end
end
local function fall(dt)
	for i = #W.sparks, 1, -1 do local q = W.sparks[i] q.age += dt if q.age > q.life then table.remove(W.sparks, i) else q.v = (q.v - V3(0, q.g * dt, 0)) * math.exp(-(q.drag or 0) * dt) q.p += q.v * dt end end
end

-- Усы, удочка, хвост, хобот, грива, щупальца: мягкие, ложатся на снег и уходят в него. Лапы, тело, голова: твёрдые, норма прежняя.
local LIST = { "Whisk", "Rod", "Tail", "Mane", "Beard", "Feel", "Tent", "Trunk", "Hair", "Fringe" }
function SOFTY(name) for _, q in LIST do if string.sub(name, 1, #q) == q then return true end end return false end
local FUR = { yeti_king = { ArmL2 = true, ArmR2 = true, LegL1 = true, LegR1 = true } } -- у него с локтя и с бедра свисает шерсть до самого снега: сами кости на половине роста
function SOFTS(m) if not m.soft then m.soft = {} for i, b in m.bones do m.soft[i] = SOFTY(b) or (FUR[m.name] or {})[b] == true end end return m.soft end
-- Морда (голова и челюсть) у огня: расстояние до пламени, как оно нарисовано в этот миг, вместе с двойниками (Bits:twin), кость, насколько вошла внутрь. Вещь и зверь уже поставлены (pose, pieces).
local HOT = { fire = "Flame__", stove = "GlowFire", lantern = "Lamp__Glow" }
local function heat(item, m, id, most)
	if not m.face then m.face = {} for i, b in m.bones do if string.find(b, "^Head") or string.find(b, "^Jaw") then table.insert(m.face, i) end end end
	local hot, n = {}, 0
	for i, p in item.pieces do if string.find(p.part.Name, HOT[id], 1, true) then table.insert(hot, 10 + i) end end
	for _, p in Rig.root:GetChildren() do
		if p.ClassName == "MeshPart" and p:GetAttribute("Whole") and string.find(p.Name, HOT[id], 1, true) then
			n += 1 lab.rigid(100 + n, meshOf("decor_" .. id .. "." .. p.Name).id, p.CFrame, p.Size / p:GetAttribute("Whole")) table.insert(hot, 100 + n)
		end
	end
	local d, who, deep = most, "", 0
	for _, h in hot do
		local g, b = lab.close(1, h, m.face, d)
		if b > 0 then d, who = g, m.bones[b] end
		if g == 0 then for _, i in m.face do deep = math.max(deep, -lab.gap(1, h, i)) end end
	end
	return d, who, deep
end
local function measure(id, s, big, side, seed, opt)
	opt = opt or {}
	opt.rest = {}
	local from = opt.cut or opt.gone or opt.late or opt.sudden
	local mark = if opt.sudden and not opt.cut and not opt.gone then "14 внезапно: " elseif opt.gone then "9 убрали: " elseif opt.cut then (if opt.pat then "9 гладят: " else "9 обрыв: ") else "14 опоздал: "
	local bad = {}
	local petted, note = opt.pat, nil
	function note(row, value, norm, t, what) -- худшее по каждой строке
		if from then
			if t < from or string.sub(row, 1, 1) == "5" or (opt.gone or opt.took) and string.find(row, "вещь") then return end
			if petted and row == "3 лапа уехала" and value > 0.3 then note("ОТКАЗ лапа едет", value * 1000, 0.3, t, what) end -- игрок гладит чаще всего: скользящая лапа на виду
			row = mark .. row what = string.format("%s (в %.2f)", what, from)
		end
		local k = value / norm
		if k > 1 and (not bad[row] or bad[row].k < k) then bad[row] = { k = k, v = value, t = t, what = what } end
	end
	local soft = SOFT[id] or 0.3
	local was, last, feet, still = {}, nil, {}, 0
	local rest, moved, air, stats = opt.rest, {}, nil, { high = 0, touch = 99, act = false, moved = 0 }
	local legs, fly
	local slip, reachs, hand = {}, {}, -9 -- hand: когда зверь последний раз касался вещи
	local spring, wave, where = false, {}, {} -- spring: вещь ещё доживает толчок; wave: её скорость за последние полсекунды
	local hang, base, lean0 = 0, 0, 0
	local hop: { any } = {}
	local tail = { quiet = 0, at = 0, spots = {} :: { any }, done = false } -- хвост дела: сколько голова и корпус почти стоят после последнего события (звук, касание, вещь шевельнулась)
	local rise = opt.rise or {}
	local fr = 0
	run(id, s, big, side, seed, function(t, pet, item, long, body)
		fr += 1
		local rig, h = pet.rig, pet.rig.height
		local m = pose(pet)
		local names = pieces(item, id)
		local n = #names
		if (id == "fire" or id == "stove") and t >= 0 and fr % 3 == 0 then -- морда ближе 1 stud к огню: дети прочтут «суёт голову в огонь»
			local d, who = heat(item, m, id, 1)
			local row, k = (if from then mark else "") .. "ОТКАЗ морда ближе 1 к огню", 100 * (2 - d)
			if d < 1 and not (from and t < from) and (not bad[row] or bad[row].k < k) then bad[row] = { k = k, v = 1000 * d, t = t, what = who .. (if from then string.format(" (в %.2f)", from) else "") } end
		end
		if id == "lantern" and t >= 0 and fr % 3 == 0 then -- огонь за стеклом: морде можно коснуться, внутрь нельзя
			local _, _, into = heat(item, m, id, 1)
			if into > 0 then note("ОТКАЗ морда внутри стекла", 1000 * into, 700, t, "") end
		end
		if id == "tunnel" then -- внутри трубы: что торчит сквозь вязку и бугор
			local ribs = {}
			for _, p in Rig.root:GetChildren() do if p.ClassName == "Part" and p:FindFirstChildOfClass("SpecialMesh") then table.insert(ribs, p) end end
			if ribs[1] then
				m.count = m.count or string.unpack("<i4", lab.read("out/lab/" .. s .. ".mesh"))
				local base = ribs[1].CFrame
				local up = base.Position.Y - FLOOR
				local most, where = 0, ""
				for i = 1, m.count do
					local q = base:PointToObjectSpace(lab.vertex(1, i))
					local x, y, z = q.X, q.Y + up, q.Z - 5.4
					if math.abs(z) < 5.4 and y > 0.4 and y < 8.5 and math.abs(x) < 5 and (x / 2.6) ^ 2 + ((y - 2.66) / 2.4) ^ 2 > 1 then
						local out = 9
						for _, p in ribs do
							local w = p.CFrame:PointToObjectSpace(lab.vertex(1, i)) / p.Size * 2
							out = math.min(out, (w.Magnitude - 1) * p.Size.Y / 2)
						end
						out = math.min(out, math.sqrt(x * x + (y - 2.66) ^ 2) - 2.4)
						if out > most then most, where = out, string.format("%.1f %.1f %.1f", x, y, z) end
					end
				end
				if most > 0 then note("4 торчит из вязки", most, 0.1, t, where) end
			end
		end
		if not legs then
			legs = {}
			fly = Walk.SIZE[s][6] == 0
			for _, l in if fly then {} else rig.anim.b.legs do -- парящий лап не ставит
				if l.down then
					local set, foot = {}, if l.bones[3] ~= "" then l.bones[3] else l.bones[2]
					for _, node in rig.nodes do
						local up = if SOFTY(node.name) or string.sub(node.name, 1, 4) == "Horn" then nil else node -- облачка у копыт цилиня не копыто
						while up do if up.name == foot then if m.at[node.name] then table.insert(set, m.at[node.name]) end break end up = up.parent and rig.nodes[up.parent] end
					end
					table.insert(legs, { l = l, set = set })
				end
			end
		end
		if pet.doing and pet.doing.scene.ended then note("13 сцена длиннее дела", pet.doing.scene.ended / long, 1.001, 0, "") note("13 стоит после сцены", long - pet.doing.scene.ended, 0.7, pet.doing.scene.ended, "") end
		stats.scene = pet.doing and pet.doing.scene.path ~= nil or stats.scene
		local at, act = pet.at, pet.act
		local tau = rig.anim.tau
		local flying = tau ~= nil and tau > 0 and tau < 1
		stats.high = math.max(stats.high, at.Position.Y - FLOOR)
		for _, q in { at.Position, rig:node("Body").Position } do -- NaN сравнения проходят молча: ловится только сам с собой
			if q ~= q or q.X ~= q.X or q.Y ~= q.Y or q.Z ~= q.Z then note("ОТКАЗ поза сломана (NaN)", 99000, 2, t, "") end
		end
		-- Лапы: зазор, юз, под снегом.
		local on, all, box = 0, 99, nil
		for _, q in legs do
			local p, vert
			for _, b in q.set do local o, _, v = lab.low(1, b) if o and (not p or o.Y < p.Y) then p, vert = o, v end end
			if not p then continue end
			local gap = p.Y - FLOOR
			for i = 1, n do gap = math.min(gap, lab.near(p, 10 + i)) end
			if gap > 1.15 then -- дальше прибор расстояний не видит: меряет отвесно до верха вещи или снега
				local top = FLOOR
				for i = 1, n do top = math.max(top, lab.top(10 + i, p) or FLOOR) end
				gap = math.max(1.2, p.Y - top)
			end
			local hang = gap
			if gap > 0.15 then -- стоит на краю или переезжает его: нижняя точка стопы свисла с вещи, а держит середина или пятка
				for _, b in q.set do for i = 1, n do gap = math.min(gap, math.max(0, (lab.gap(1, 10 + i, b)))) end end
			end
			if t < -0.5 and not from and s == "celestial_qilin" then rise[q.l.name] = math.min(rise[q.l.name] or 9, gap) end -- цилинь и в покое стоит на облачках
			gap -= rise[q.l.name] or 0
			all = math.min(all, gap)
			local g = act.legs[q.l.name]
			local planted = g and g.on and not flying and (rig.anim.b.rest[q.l.name] or 1) > 0.9 -- садится: задние ещё в воздухе, хотя место им уже назначено
			if planted then
				on += 1
				box = if box then { math.min(box[1], p.X), math.max(box[2], p.X), math.min(box[3], p.Z), math.max(box[4], p.Z) } else { p.X, p.X, p.Z, p.Z }
				if q.since and t - q.since > 0.12 then
					note("2 лапа от опоры", gap, 0.15, t, q.l.name)
					if hang > gap + 0.01 then note("2 носок свис", hang, if big then 0.8 else 0.6, t, q.l.name) end -- сама стопа на опоре, а край висит
					if q.vert then
						local d = (lab.vertex(1, q.vert) - q.p) * V3(1, 0, 1)
						if petted then -- сколько проехала с тех пор, как встала
							local firm = (rig.nodes[rig.index[if q.l.bones[3] ~= "" then q.l.bones[3] else q.l.bones[2]]].world * q.own - q.p) * V3(1, 0, 1)
							if firm.Magnitude < d.Magnitude then d = firm end -- стопа на месте, а кожу у пятки тянет голень: это не юз
							if act.drag then q.ice = t end -- ехал по льду горки: тормозит не с кадра
							local ice = q.ice and t - q.ice < 0.35
							q.slid = if ice then V3(0, 0, 0) else (q.slid or V3(0, 0, 0)) + (if gap < 0.1 and pet.hold then d else V3(0, 0, 0))
							if not ice then note("3 лапа уехала", q.slid.Magnitude, 0.12, t, q.l.name) end
						end
						if not act.drag then note("3 лапа едет", ((lab.vertex(1, q.vert) - q.p) * V3(1, 0, 1)).Magnitude, 0.12, t, q.l.name) end
					end
				end
				if id == "drum" and p.Y > FLOOR + 0.8 then gap = lab.near(p, 10 + table.find(names, "Top__Skin")) end
				note("15 лапа под опорой", -gap, math.max(0.3, if p.Y > FLOOR + 0.2 then soft else 0.3), t, q.l.name)
				q.since = q.since or t
			else
				if box or not tau then -- лапа лежит на вещи: тоже держит
					if gap < 0.3 then box = if box then { math.min(box[1], p.X), math.max(box[2], p.X), math.min(box[3], p.Z), math.max(box[4], p.Z) } else { p.X, p.X, p.Z, p.Z } end
				end
				q.since, q.slid = nil, nil
				if act.grip and act.grip[q.l.name] and gap < 0.15 then box = if box then { math.min(box[1], p.X), math.max(box[2], p.X), math.min(box[3], p.Z), math.max(box[4], p.Z) } else { p.X, p.X, p.Z, p.Z } end -- лапа, которой он упёрся в вещь, тоже держит
			end
			q.p, q.vert = p, vert
			if petted then q.own = rig.nodes[rig.index[if q.l.bones[3] ~= "" then q.l.bones[3] else q.l.bones[2]]].world:PointToObjectSpace(p) end
		end
		if #legs >= 2 and not tau and not fly and (box or fr % 3 == 0) then
			local mass = lab.mass(1) -- не кость Body: у йети она в тазу, и он висел носом вперёд, а прибор молчал
			local seat = lab.hard(1, SOFTS(m)) -- хвост под ней не заслоняет, что зверь сидит
			if seat and seat.Y - FLOOR < 0.5 then -- сел или лёг: держит и то, чем лежит
				box = if box then { math.min(box[1], seat.X), math.max(box[2], seat.X), math.min(box[3], seat.Z), math.max(box[4], seat.Z) } else { seat.X, seat.X, seat.Z, seat.Z }
			end
			if (act.lie or 0) > 0.4 then
				local a, b, c, d = lab.base(1, SOFTS(m), FLOOR, n)
				if a then box = if box then { math.min(box[1], a), math.max(box[2], b), math.min(box[3], c), math.max(box[4], d) } else { a, b, c, d } end
			end
			if box then
				local over = math.max(box[1] - mass.X, mass.X - box[2], box[3] - mass.Z, mass.Z - box[4])
				if t < -0.5 then lean0 = math.max(lean0, over) end -- кто и в покое держит вес впереди лап
				over -= math.max(0, lean0)
				note("3 тело мимо опоры", over, (0.3 * legs[1].l.len + 0.4) * (if last and last.v and last.v.Magnitude > 2 then 2 else 1), t, "") -- на ходу тело падает вперёд на следующую лапу
			end
		end
		-- Полёт: парабола одна и та же. Лапы оторвались без прыжка: висит.
		if not fly then
			if flying and not act.hung then -- hung: держится зубами за вещь и качается с ней; что зубы на месте, меряет строка 6
				air = air or { a = t, y = {} }
				table.insert(air.y, at.Position.Y)
			elseif air then
				local y, N = air.y, #air.y
				local g, k = 0, 0
				for i = 2, N - 1 do g += y[i + 1] - 2 * y[i] + y[i - 1] k += 1 end
				g /= math.max(1, k)
				for i = 2, N - 1 do note("1 не парабола", math.abs(y[i + 1] - 2 * y[i] + y[i - 1] - g) * HZ * HZ, 12, air.a + i / HZ, `ускорение {math.round(g * HZ * HZ)}`) end
				if N > 6 then note("1 висит", 85 / math.max(1, -g * HZ * HZ), 1.6, air.a, `ускорение {math.round(g * HZ * HZ)}`) end
				air = nil
			end
			local lies = false -- лежит на вещи пузом или сидит на ней: не висит
			if all > 0.3 and not flying and #legs > 0 then
				for i = 1, n do lies = lies or (lab.gap(1, 10 + i)) < 0.12 end
				local seat = lab.hard(1, SOFTS(m))
				lies = lies or seat ~= nil and seat.Y - FLOOR < 0.12
			end
			hang = if all > 0.3 and not flying and not act.hung and #legs > 0 and not lies then hang + 1 / HZ else 0
			note("1 висит без прыжка", hang, 0.12, t, "")
		end
		-- Тело в вещи и в снегу.
		if fr % 3 == 0 then
			for i = 1, n do
				local d, p, b = lab.gap(1, 10 + i)
				if id == "drum" and d < 0 and p.Y > FLOOR + 0.8 and names[i] ~= "Top__Skin" and ((p - Decor.at(item.t).Position) * V3(1, 0, 1)).Magnitude < 4.1 then d = 0 end -- под шкурой пусто
				stats.touch = math.min(stats.touch, d)
				local worn = pet.doing and pet.doing.scene.worn -- сцена надела эту часть на зверя: шапка на голове, коробка на морде
				if worn and worn[string.gsub(names[i], "__.*", "")] and t > (worn.a or 0) and t < (worn.b or 99) + 1.7 then d = 0 end
				local cup = if id == "bowl" and b then item.pieces[i].part.CFrame:PointToObjectSpace(p) else nil -- место в самой миске, она качается
				local soup = cup and cup.Y > -1.4 and math.sqrt(cup.X ^ 2 + cup.Z ^ 2) < 2.35 and not string.find(m.bones[b :: any], "Leg") -- еда внутри стенок и над дном: морду и хобот в неё макают, лапу нет. Стенка и дно считаются как у любой вещи
				if soup then d = math.min(0, d + 0.9) end
				if d < 0.3 and t > 0 then hand = t end
				note(if t < 0 or t > long then "0 насквозь вне дела" else "4 насквозь", -d, soft, t, if b then m.bones[b] .. " в " .. string.gsub(names[i], "__.*", "") else "")
			end
			local low, b = lab.low(1)
			if low then
				local name, deep = m.bones[b], FLOOR - low.Y
				if t < 0 then base = math.max(base, deep) end -- и в покое стелется по снегу
				if SOFTS(m)[b] then note("4 мягкое в снегу", deep - math.max(0, base), 0.35 + 0.06 * h, t, name) local at, own = lab.hard(1, SOFTS(m)) deep, name = if at then FLOOR - at.Y else 0, if own then m.bones[own] else "" end
				note("4 под снегом", deep, 0.35, t, name)
			end
		end
		-- Касание: точка тела хоть раз пришла туда, куда тянулась.
		if not from and t > 0 and t < long then
			local now = {}
			for _, q in (pet.act and pet.act.aims) or {} do
				if q.k > 0.9 then
					local miss = (rig:node(q.bone) * q.tip - q.at).Magnitude
					now[q.bone] = math.min(reachs[q.bone] or 99, miss)
				end
			end
			for bone, v in reachs do if not now[bone] then note("6 не дотянулся", v, 0.45, t, bone) end end
			reachs = now
		end
		-- Вещь тронулась: её касаются или коснулись только что (0,5 с), рядом чихнули, дунули или великан топнул рядом (стук от 1,4 и до вещи от лапы не дальше 6 или 0,75 его роста), либо она на пружине и её ход только стихает.
		if pet.lick then -- язык сцены вещью мерить нечем: он не кость. Кончик у части вещи считается касанием
			for _, p in item.pieces do
				local q, half = p.part.CFrame:PointToObjectSpace(pet.lick), p.part.Size / 2
				if math.max(math.abs(q.X) - half.X, math.abs(q.Y) - half.Y, math.abs(q.Z) - half.Z) < 0.6 then hand = t end
			end
		end
		local speed, push = 0, t - hand < 0.5
		for i, p in item.pieces do
			local cf = p.part.CFrame
			if where[i] then speed = math.max(speed, (cf.Position - where[i].Position).Magnitude * HZ + (cf.LookVector - where[i].LookVector).Magnitude * HZ) end
			where[i] = cf
		end
		local near = 99 -- от вещи до ближайшей лапы, у безногого до пуза
		if fly or #legs == 0 then for i = 1, n do near = math.min(near, (lab.gap(1, 10 + i))) end end
		for _, l in legs do
			local p = rig:node(l.l.bones[#l.l.bones]).Position
			for _, q in item.pieces do
				local e, half = q.part.CFrame:PointToObjectSpace(p), q.part.Size / 2
				near = math.min(near, Vector3.new(math.max(0, math.abs(e.X) - half.X), math.max(0, math.abs(e.Y) - half.Y), math.max(0, math.abs(e.Z) - half.Z)).Magnitude)
			end
		end
		for _, q in pet.doing and pet.doing.scene.cues or {} do
			if (q[2] == "sneeze" or q[2] == "gust" or q[2] == "howl" or q[2] == "roar" or q[2] == "thud" and (q[3] or 1) >= 1.4 and near < math.max(6, 0.75 * h)) and t - q[1] > -0.05 and t - q[1] < 0.5 then push = true end
		end
		local most = 0
		for _, v in wave do most = math.max(most, v) end
		spring = push or spring and most > 0.05 and speed <= most * 1.05
		table.insert(wave, speed) if #wave > 0.5 * HZ then table.remove(wave, 1) end
		for i, p in item.pieces do
			local r = rest[i] or { p.part.CFrame, p.part.Size }
			rest[i] = r
			local off = r[1]:Inverse() * p.part.CFrame
			local _, turn = off:ToAxisAngle()
			local d = off.Position.Magnitude + math.abs(turn) * r[2].Magnitude / 3 + (p.part.Size - r[2]).Magnitude / 2
			stats.moved = math.max(stats.moved, d)
			if d > 0.06 and not moved[i] then
				local gap = 99
				for j = 1, n do gap = math.min(gap, (lab.gap(1, 10 + j))) end -- бочка мнётся под шкурой: касания любой части хватает
				if gap <= 0.3 then hand = t end
				local why = spring
				if not why then note("5 вещь тронулась сама", gap, 0.3, t, names[i]) end
				moved[i] = t
			elseif d > 0.01 then moved[i] = moved[i] and t elseif moved[i] and t - moved[i] > 0.3 then moved[i] = nil end
		end
		-- Суставы, рывки, замирание.
		for i, node in rig.nodes do
			local rot = node.rot
			if was[i] then
				local _, turn = (was[i]:Inverse() * rot):ToAxisAngle()
				note("7 сустав", math.abs(turn) * HZ, 32, t, node.name)
			end
			was[i] = rot
		end
		local p = at.Position
		if last then
			local v = (p - last.p) * HZ
			if last.v then note("7 рывок тела", (v - last.v).Magnitude, if tau then 40 else 6, t, "") end
			if last.v and from and math.abs(v.Y - last.v.Y) > 40 and math.abs(v.Y) > 40 then note("ОТКАЗ тело прыгнуло", math.abs(v.Y - last.v.Y) * 1000, 40, t, "") end -- оборвали дело, а корпус за кадр улетел вверх или вниз: прыжок и посадка медленнее
			last.v, last.p = v, p
		else last = { p = p } end
		local shift, vert = lab.moved(1)
		-- Скачок: один кадр вдвое больше обоих соседних. Быстрый удар разгоняется и гаснет за несколько кадров, его пределы держит «сустав»; больше 0,4 роста за кадр плохо всегда.
		local h1, h2 = hop[1], hop[2]
		if h2 and fr > 5 then
			if h2.d > 0.4 * h or h2.d > 2 * math.max(h1.d, shift) then note("7 точка скакнула", h2.d, 0.16 * h, h2.t, h2.b) end
		end
		hop[1], hop[2] = h2, { d = shift, t = t, b = if vert then m.bones[vert] or "" else "" }
		if shift < 0.0006 * h and t < long + 1.2 then still += 1 / HZ note("8 замер", still, 0.15, t, "") else still = 0 end
		if not from and t > 0 and not tail.done then
			local event, fast = speed > 1.5, 0
			for _, q in pet.doing and pet.doing.scene.cues or {} do event = event or math.abs(t - q[1]) < 0.6 / HZ end
			for _, q in (pet.act and pet.act.aims) or {} do event = event or q.k > 0.9 end
			for i, name in { "Body", "Head", "HeadA" } do
				local z = rig.index[name] and rig:node(name).Position
				if z then fast = math.max(fast, if tail.spots[i] then (z - tail.spots[i]).Magnitude * HZ else 99) tail.spots[i] = z end
			end
			if event then tail.quiet, tail.at = 0, t elseif fast < 0.12 * h then tail.quiet += 1 / HZ end
			if t >= long then tail.done = true note("13 хвост стоит", tail.quiet, 0.8, tail.at, "") end
		end
		if t > long + (if opt.cut then 1.9 else 0.05) then -- жёсткий отказ: дело кончилось, а он дальше двух studs от своего места в плане
			local z = pet.track
			local far = ((p - V3(z.x, p.Y, z.z))).Magnitude
			if far > 2 then note("ОТКАЗ далеко от плана", far * 1000, 2, t, "") end
		end
		if t > long + 1.9 then
			local z = pet.track
			note("9 не вернулся", ((p - V3(z.x, FLOOR, z.z))).Magnitude, 0.3, t, "")
			for i, r in rest do note("9 вещь не в покое", (item.pieces[i].part.CFrame.Position - r[1].Position).Magnitude + (item.pieces[i].part.Size - r[2]).Magnitude, 0.02, t, names[i]) end
		end
	end, opt)
	stats.rise = rise
	return bad, stats
end

local species = {}
for s in Walk.SIZE do table.insert(species, s) end
table.sort(species)
local function pick(list, what) if what == "all" then return list end local out = {} for _, q in string.split(what, ",") do for _, x in list do if x == q or string.find(x, q, 1, true) and not table.find(list, q) then table.insert(out, x) end end end return out end
-- trace, bone, strip: последним словом можно дописать cut=0.87 (вещь пропала), pat=1.06 (гладят), late=1.4 (опоздал)
for i = #arg, 1, -1 do
	local k, v = string.match(arg[i], "^(%a+)=([%w.,_]+)$")
	if k then
		table.remove(arg, i)
		if k == "plain" then HOW.plain = v continue end
		if k == "bones" then HOW.bones = v continue end
		if k == "near" or k == "seed" or k == "sudden" or k == "gone" or k == "come" or k == "long" or k == "step" or k == "shut" or k == "fence" then HOW[k] = tonumber(v) continue end
		HOW[if k == "late" then "late" else "cut"] = tonumber(v)
		HOW.pat = k == "pat" or nil
	end
end
-- Вещь у прибора всегда в одной клетке, и длинный ход оттуда бывает за забором. План ставит зверя туда, где сцена влезает, поэтому здесь меряется полный ход.
-- shut=1: та же сцена тесной, как её строит Play.act, когда полная кого-то задевает. fence=1: выбор как в игре, забор считается.
if not HOW.near and not HOW.fence and mode ~= "reach" and mode ~= "yard" then
	W.mod("play/Kit").safe = function() return true end
end
if HOW.shut then
	local build = Play.act
	Play.act = function(info)
		info.shut, info.seed = true, Play.KNOWN[info.pet.kind] or 671
		return build(info)
	end
end
local shown = 0
local function real(t) -- при глажке часы двора стоят: время по кадрам
	shown += 1
	return if HOW.cut then shown / HZ - 1 else t
end
local function num(i, d) return tonumber(arg[i] or "") or d end

if mode == "check" then
	local SEED = HOW.seed -- seed=0: всем одно зерно (0, 4, 8 самые короткие дела), иначе по кругу 0..4
	local rows, n, made = {}, 0, {}
	local t0 = os.clock()
	local sides = if arg[5] then string.split(arg[5], ",") else { "auto" }
	for _, id in pick(Decor.order, WHAT) do
		for i, s in pick(species, WHO) do
			for _, big in if SIZE == "small" then { false } elseif SIZE == "grown" then { true } else { false, true } do
				for _, side in sides do
					local d = if side == "auto" then (i + (if big then 3 else 0)) % 8 else tonumber(side) :: number
					n += 1
					local ok, bad, stats
					if arg[7] == "pat" and s ~= "celestial_qilin" then ok, bad, stats = true, {}, { scene = true } else ok, bad, stats = pcall(measure, id, s, big, d, (SEED or i % 5), if HOW.gone then { gone = HOW.gone } else nil) end
					if arg[7] == "late" and ok then -- опоздавший зритель по сетке: входит каждые step секунд
						bad = {}
						for at = 0.3, 5.2, HOW.step or 0.2 do
							local ok2, more = pcall(measure, id, s, big, d, (SEED or i % 5), { late = at, rise = stats.rise })
							if not ok2 then table.insert(rows, { k = 999, text = `999.0x  ОТКАЗ ошибка {id} {s} {more}` }) else
								for row, b in more do if not bad[row] or bad[row].k < b.k then bad[row] = b end end
							end
						end
					end
					if not ok then
						table.insert(rows, { k = 999, text = `999.0x  ОТКАЗ ошибка {id} {s} {if big then "вырос" else ""} ст{d} з{(SEED or i % 5)}: {bad}` })
						continue
					end
					if arg[7] == "pat" then bad = {} end -- цилиня прогнали и так: узнать, как высоко он стоит на облачках
					if arg[7] == "pat" then -- одна ласка: через каждые 0,55 с дела (step=2: через один)
						for j = (HOW.step or 1) - 1, 8, HOW.step or 1 do
							local ok2, more = pcall(measure, id, s, big, d, (SEED or i % 5), { cut = 0.45 + 0.55 * j + 0.013 * (i % 9), pat = true, rise = stats.rise })
							if not ok2 then table.insert(rows, { k = 999, text = `999.0x  ОТКАЗ ошибка {id} {s} {if big then "вырос" else ""} ст{d}, гладят: {more}` }) else
								for row, b in more do if not bad[row] or bad[row].k < b.k then bad[row] = b end end
							end
						end
					end
					if arg[7] == "cut" and ok then -- обрыв в пять случайных мигов (два раза гладят) и опоздавший
						for j = 1, 6 do
							local at = 0.4 + ((i * 7919 + j * 104729 + (if big then 31 else 0)) % 997 / 997) * 4.4
							local ok2, more = pcall(measure, id, s, big, d, (SEED or i % 5), if j == 6 then { late = at, rise = stats.rise } else { cut = at, pat = j > 3, rise = stats.rise })
							if not ok2 then table.insert(rows, { k = 999, text = `999.0x  ОТКАЗ ошибка {id} {s} {if big then "вырос" else ""} ст{d} з{(SEED or i % 5)}, обрыв или опоздал: {more}` }) else
								for row, b in more do if not bad[row] or bad[row].k < b.k then bad[row] = b end end
							end
						end
					end
					if arg[7] == "seam" and ok then -- дело позвали раньше, чем сцена достроена, и в этот миг что-то случилось
						for j, how in { { sudden = 0, slice = true }, { sudden = 0, slow = true }, { sudden = 0, slice = true, cut = 0.05 }, { sudden = 0, slice = true, cut = 0.05, pat = true }, { sudden = 0, slice = true, gone = 0.05 }, { sudden = 0, slice = true, come = 0.05 }, { sudden = -0.5, slice = true, gone = -0.1 }, { sudden = 0, slow = true, cut = 0.8 } } do
							local own = table.clone(how) :: any
							own.rise = stats.rise
							local ok2, more, got = pcall(measure, id, s, big, d, (SEED or i % 5), own)
							local case = ({ "рано", "не успел", "отменили", "погладили", "вещь убрали", "хозяин подошёл", "убрали до дела", "не успел и отменили" })[j]
							if not ok2 then table.insert(rows, { k = 999, text = `999.0x  ОТКАЗ ошибка стыка ({case}) {id} {s} {if big then "вырос" else ""} ст{d}: {more}` }) else
								for row, b in more do
									local usual = bad[row] or bad[string.gsub(row, "^%d+ [^:]+: ", "")] -- то же, что и без стыка, не печатает
									if b.k > 1.5 * (if usual then usual.k else 0) and b.k > 1.5 then table.insert(rows, { k = b.k, text = string.format("%5.1fx  %-28s стык: %-20s %-9s %-20s %-5s ст%d  %.2f на %.2f с  %s", b.k, row, case, id, s, if big then "вырос" else "", d, if string.find(row, "ОТКАЗ") then b.v / 1000 else b.v, b.t, b.what) }) end
								end
							end
						end
					end
					if stats.scene then made[id] = (made[id] or 0) + 1 end
					for row, b in bad do
						table.insert(rows, { k = b.k, text = string.format("%5.1fx  %-34s %-9s %-20s %-5s ст%d з%d  %.2f на %.2f с  %s", b.k, row, id, s, if big then "вырос" else "", d, (SEED or i % 5), if string.find(row, "ОТКАЗ") then b.v / 1000 else b.v, b.t, b.what) })
					end
				end
			end
		end
	end
	for _, line in OOPS or {} do table.insert(rows, { k = 999, text = `999.0x  ОТКАЗ сцена не собралась: {line}` }) end
	table.sort(rows, function(a, b) return a.k > b.k end)
	local count = {}
	for i, r in rows do if i <= num(6, 60) then print(r.text) end local key = string.match(r.text, "x  (.-)  ") or "ОШИБКА" count[key] = (count[key] or 0) + 1 end
	local parts = {} for k, v in count do table.insert(parts, `{k}: {v}`) end table.sort(parts)
	print(string.format("прогонов %d, нарушений %d, %.0f с | %s", n, #rows, os.clock() - t0, table.concat(parts, "; ")))
	for id, k in made do print("со сценой", id, k) end
elseif mode == "bits" then -- не отрываются ли детали сетки: bits вещь зверь размер стороны [строк] [порог] [seed=N]. В покое деталь отстоит от ближайшей соседней на столько-то, в сцене не больше чем на 0,25 (выросший 0,5) дальше
	local rows, n, over, left = {}, 0, 0, "" -- left: худшая в норме
	local close = 0
	for _, s in pick(species, WHO) do
		for _, big in if SIZE == "small" then { false } elseif SIZE == "grown" then { true } else { false, true } do
			local rest, m, worst = nil, nil, {}
			for _, id in pick(Decor.order, WHAT) do
				for _, side in string.split(arg[5] or "0,2", ",") do
					n += 1
					local frame = 0
					local ok, err = pcall(run, id, s, big, tonumber(side), HOW.seed or 0, function(t, pet)
						frame += 1
						if t < 0 or frame % 6 ~= 0 then return end
						if not rest then
							m = meshOf(s)
							local list = {}
							for i, b in m.bones do list[i] = CF(pet.rig.nodes[pet.rig.index[b]].home) end
							lab.body(1, m.id, pet.rig.scale, list)
							rest = lab.bits(1)
						end
						pose(pet)
						for i, d in lab.bits(1) do
							local more = d - rest[i]
							if not worst[i] or more > worst[i].more then worst[i] = { more = more, d = d, t = t, id = id, side = side } end
						end
					end)
					if not ok then table.insert(rows, { k = 999, text = `ОТКАЗ {id} {s} ст{side}: {err}` }) end
				end
			end
			local most = num(7, if big then 0.5 else 0.25)
			for i, q in worst do
				if q.more <= most and q.more / most > close then close = q.more / most left = string.format("%s %s %s %.2f, %s %.2f с", s, if big then "вырос" else "мелкий", (lab.bit(m.id, i)), q.more, q.id, q.t) end
				if q.more > most then
					over += 1
					local bone, many, c, z = lab.bit(m.id, i)
					table.insert(rows, { k = q.more / most, text = string.format("%5.1fx  %-20s %-5s %-8s отошла на %.2f (покой %.2f, сцена %.2f)  %-7s ст%s %.2f с  место %.2f %.2f %.2f  размер %.2f %.2f %.2f  вершин %d  №%d", q.more / most, s, if big then "вырос" else "", bone, q.more, rest[i], q.d, q.id, q.side, q.t, c.X, c.Y, c.Z, z.X, z.Y, z.Z, many, i) })
				end
			end
		end
	end
	table.sort(rows, function(a, b) return a.k > b.k end)
	for i, r in rows do if i <= num(6, 60) then print(r.text) end end
	print(string.format("прогонов %d, деталей отошло %d, отказов %d; ближе всех к норме: %s", n, over, #rows - over, left))
elseif mode == "skin" then -- поверхность вещей по высотам с шестнадцати сторон -> src/client/play/Skins.luau
	local out = { "--!nonstrict", "-- Где у вещи поверхность: шестнадцать сторон (угол от +z вещи к +x через 22,5 градуса), в строке расстояния от оси на высотах 0,25 0,75 1,25... в десятых долях, 0: пусто. Пишет tools/lab/run.sh skin вещь,вещь; читает Acts.", "return {" }
	for _, id in string.split(WHAT, ",") do
		local done = false
		run(id, "storm_wolf", false, 0, 0, function(_, _, item)
			if done then return false end
			done = true
			local n, at, rows = #pieces(item, id), Decor.at(item.t), {}
			for j = 0, 15 do
				local a, row = j * math.pi / 8, {}
				local d, side = V3(math.sin(a), 0, math.cos(a)), V3(math.cos(a), 0, -math.sin(a))
				for y = 0.25, Decor.items[id].h + 0.5, 0.5 do
					local far = 0
					for _, x in { -0.4, 0, 0.4 } do
						local r = 9
						while r > far do
							local p = at * (d * r + side * x + V3(0, y, 0)) p = V3(p.X, FLOOR + y, p.Z)
							local gap = 99
							for i = 1, n do gap = math.min(gap, lab.near(p, 10 + i)) end
							if gap < 0.04 then far = math.max(far, r) break end
							r -= math.max(0.03, gap)
						end
					end
					table.insert(row, math.round(far * 10))
				end
				table.insert(rows, '"' .. table.concat(row, " ") .. '"')
			end
			table.insert(out, `\t{id} = \{ {table.concat(rows, ", ")} \},`)
			return false
		end)
	end
	table.insert(out, "} :: { [string]: { string } }\n")
	lab.write("src/client/play/Skins.luau", table.concat(out, "\n"))
elseif mode == "hover" then -- позы парящих в покое: src/client/play/Hover.luau
	local out = { "--!nonstrict", "-- Где точки парящего, когда он висит в покое: от места зверя, в мерах модели (умножить на rig.scale). low: нижняя твёрдая точка. Пишет tools/lab/run.sh hover.", "return {" }
	for _, s in species do
		if Walk.SIZE[s][6] ~= 0 then continue end
		local sum, n, low = {}, 0, 1e9
		run("drum", s, false, 0, 0, function(t, pet)
			if t < -0.8 then return end
			if t > -0.02 then return false end
			local m, k = pose(pet), pet.rig.scale
			n += 1
			for name, p in W.mod("play/Points")[s] do sum[name] = (sum[name] or V3(0, 0, 0)) + pet.at:PointToObjectSpace(pet.rig:node(p[1]) * (V3(p[2], p[3], p[4]) * k)) / k end
			local at = lab.hard(1, SOFTS(m))
			low = math.min(low, (at.Y - FLOOR) / k)
			return
		end)
		local list = {}
		for name, v in sum do table.insert(list, string.format("%s = { %.2f, %.2f, %.2f }", name, v.X / n, v.Y / n, v.Z / n)) end
		table.sort(list)
		table.insert(out, `\t{s} = \{ low = \{ 0, {string.format("%.2f", low)}, 0 }, {table.concat(list, ", ")} },`)
	end
	table.insert(out, "} :: { [string]: { [string]: { number } } }\n")
	lab.write("src/client/play/Hover.luau", table.concat(out, "\n"))
elseif mode == "bone" then
	local names = string.split(arg[7], ",") local a0, b0 = num(8,0), num(9,9)
	run(WHAT, pick(species, WHO)[1], SIZE == "grown", num(5, 0), num(6, 0), function(t, pet, item)
		t = real(t)
		if t < a0 or t > b0 then return end
		local out = string.format("%.3f x%.2f z%.2f w%.2f y%.2f tau %s", t, pet.at.X, pet.at.Z, math.atan2(-pet.at.LookVector.X, -pet.at.LookVector.Z), pet.at.Position.Y - FLOOR, tostring(pet.rig.anim.tau and math.floor(pet.rig.anim.tau*100)/100))
		pose(pet)
		for _, q in names do local n = pet.rig:node(q) local r0 for _, z in pet.rig.nodes do if z.name == q then r0 = z.rot end end local x,y,z = r0:ToOrientation() local p = pet.at:PointToObjectSpace(n.Position) local w = n.Position out ..= string.format(" | %s rot %.2f %.2f %.2f at %.2f %.2f %.2f h %.2f", q, x, y, z, p.X, p.Y, p.Z, w.Y-FLOOR) end
		print(out)
	end, table.clone(HOW))
elseif mode == "cost" then -- цена на этой машине, мс процессора в полном дворе: сборка сцены целиком, худший кадр около начала, кадр в покое и кадр сцены. cost вещь зверь размер [сторона] [rows]
	local full = {}
	for i, q in { "pup", "lantern", "bush", "cactus", "post", "fir", "puffer", "fence", "fence", "tile", "box", "snowball", "hoop", "fountain", "bench", "shower" } do
		local t = Decor.near(full, { id = q, cx = if i % 2 == 0 then 0 else 17, cz = (i * 5) % 28, r = 0 })
		if t and (t.cx < 3 or t.cx > 13 or t.cz > 19) then table.insert(full, t) end
	end
	local act, built = Play.act, 0
	-- сборка: сумма кусков, а не время от начала до конца
	local finish = Play.finish
	Play.finish = function(...) local t0 = lab.cpu() local out = finish(...) built += lab.cpu() - t0 return out end
	local step = Life.step
	local spent = 0
	Life.step = function(...) local t0 = lab.cpu() step(...) spent = lab.cpu() - t0 end
	local work, slice, long1 = Play.work, 0, 0
	Play.work = function(...) local t0 = lab.cpu() work(...) slice = lab.cpu() - t0 built += slice long1 = math.max(long1, slice) end
	local phase, prof, stack = 0, {}, {} -- arg[7] == "prof": на что ушло время, по функциям модулей (без вложенных)
	local gaps, last, from = {}, 0, "" -- arg[7] == "gaps": между какими местами стройка дольше всего не отдаёт кадр
	if arg[7] == "gaps" then
		local Kit = W.mod("play/Kit")
		local rest = Kit.breathe
		local function place() local s = "" for i = 3, 9 do local f, l, n = debug.info(i, "sln") if not f then break end if l and l > 0 then s ..= string.format("%s:%d ", string.match(f, "[%w_]+$") or f, l) end end return s end
		local function mark(to) local ms = 1000 * (lab.cpu() - last) if ms > 0.4 then local key = string.match(from, "^%S*") .. " -> " .. string.match(to, "^%S*") local q = gaps[key] or { 0, 0 } gaps[key] = { math.max(q[1], ms), q[2] + 1, if ms > q[1] then from .. "\n      " .. to else q[3] } end end
		local inside = false
		Kit.breathe = function() if not inside then return rest() end local here = place() mark(here) rest() from, last = here, lab.cpu() end
		Walk.rest = Kit.breathe
		local act = Play.act
		Play.act = function(info) inside, from, last = true, "начало", lab.cpu() local out = act(info) mark("конец") inside = false return out end
	end
	if arg[7] == "prof" then
		local function wrap(set, name)
			for key, f in set do
				if type(f) == "function" and key ~= "__index" then
					local q = { name = name .. "." .. key, n = { [0] = 0, 0, 0 }, own = { [0] = 0, 0, 0 } }
					table.insert(prof, q)
					set[key] = function(...)
						local t0, mine = lab.cpu(), { 0 }
						table.insert(stack, mine)
						local r = table.pack(f(...))
						table.remove(stack)
						local time = lab.cpu() - t0
						q.n[phase] += 1 q.own[phase] += time - mine[1]
						if stack[#stack] then stack[#stack][1] += time end
						return table.unpack(r, 1, r.n)
					end
				end
			end
		end
		for _, name in { "Kit", "Bow", "Touch", "Acts", "Lanes", "Lie", "Bits", "Ways", "Craft", "Doll", "Ride" } do wrap(W.mod("play/" .. name), name) end
		wrap(W.mod("play/Kit").K, "K") wrap(W.mod("Reach"), "Reach") wrap(Walk, "Walk") wrap(W.mod("Tops"), "Tops") wrap(W.mod("Acting"), "Acting") wrap(W.mod("Rig"), "Rig") wrap(W.mod("Animator"), "Animator") wrap(W.mod("Beast"), "Beast") wrap(W.mod("YardDecor"), "YardDecor") wrap(W.mod("play/Hull"), "Hull")
	end
	local all, rows = { calm = 0, nc = 0, play = 0, np = 0, worst = 0 }, {}
	for _, id in pick(Decor.order, WHAT) do
		local own = { slice = 0, whose = "", worst = 0, who = "", built = 0, calm = 0, nc = 0, play = 0, np = 0 }
		for i, s in pick(species, WHO) do
			for _, big in if SIZE == "small" then { false } elseif SIZE == "grown" then { true } else { false, true } do
				built, long1 = 0, 0
				local n, worst, at = 0, 0, 0
				run(id, s, big, num(5, i % 4), i % 5, function(t, pet, _, long)
					n += 1
					local ms = 1000 * (spent + slice)
					if n > 20 and ms > worst and t < 1 then worst, at = ms, t end
					phase = if t > -3 and t < -1 then 1 elseif t > 1 and t < long - 0.5 and pet.doing then 2 else 0
					if lab.phase then lab.phase(phase) end
					if t > -3 and t < -1 then own.calm += ms own.nc += 1 elseif t > 1 and t < long - 0.5 and pet.doing then own.play += ms own.np += 1 end
					if t > long then return false end
				end, { late = -4.5, full = full, slice = 0.001 })
				if 1000 * long1 > own.slice then own.slice, own.whose = 1000 * long1, string.format("%s %s", s, if big then "вырос" else "") end
				own.built = math.max(own.built, 1000 * built)
				if worst > own.worst then own.worst, own.who = worst, string.format("%s %s на %.2f с", s, if big then "вырос" else "", at) end
				if arg[6] == "rows" then print(string.format("%-9s %-20s %-5s сборка %6.2f худший кадр %6.2f на %.2f", id, s, if big then "вырос" else "", 1000 * built, worst, at)) end
			end
		end
		print(string.format("%-9s кусок %5.2f %-24s сборка %6.2f  худший кадр %6.2f  покой %.3f  сцена %.3f  %s", id, own.slice, own.whose, own.built, own.worst, own.calm / math.max(1, own.nc), own.play / math.max(1, own.np), own.who))
		for k, v in { "calm", "nc", "play", "np" } do all[v] += own[v] end
		all.worst = math.max(all.worst, own.worst)
	end
	local list = {} for key, q in gaps do table.insert(list, { key, q[1], q[2], q[3] }) end table.sort(list, function(a, b) return a[2] > b[2] end)
	for i = 1, math.min(#list, 14) do print(string.format("  %.2f мс, раз %d: %s", list[i][2], list[i][3], list[i][4])) end
	table.sort(prof, function(a, b) return a.own[2] > b.own[2] end)
	for i = 1, math.min(#prof, 26) do local q = prof[i] print(string.format("мкс на кадр: покой %6.1f сцена %6.1f  вызовов %5.1f %5.1f  сборка %6.2f мс  %s", 1e6 * q.own[1] / math.max(1, all.nc), 1e6 * q.own[2] / math.max(1, all.np), q.n[1] / math.max(1, all.nc), q.n[2] / math.max(1, all.np), 1000 * q.own[0], q.name)) end
	print(string.format("все: худший кадр %.2f  покой %.3f  сцена %.3f", all.worst, all.calm / math.max(1, all.nc), all.play / math.max(1, all.np)))
elseif mode == "beats" then -- ритм сцены: первое событие (звук или вещь тронулась), самая длинная пауза, последнее. beats вещь зверь размер [сторона]
	for _, id in pick(Decor.order, WHAT) do
		for i, s in pick(species, WHO) do
			for _, big in if SIZE == "small" then { false } elseif SIZE == "grown" then { true } else { false, true } do
				local marks, heard, was, over = {}, 0, {}, 0
				run(id, s, big, num(5, 0), i % 5, function(t, pet, item, long)
					over = long
					if t < 0 or t > long then return end
					local hit = false
					for _, q in pet.doing and pet.doing.scene.cues or {} do
						if t >= q[1] and t - q[1] < 1.01 / HZ and q[2] ~= "gust" then hit = true end
					end
					for j, p in item.pieces do
						local cf = p.part.CFrame
						if was[j] and (cf.Position - was[j].Position).Magnitude + (cf.LookVector - was[j].LookVector).Magnitude * p.part.Size.Magnitude / 4 > 1.2 / HZ then hit = true end
						was[j] = cf
					end
					if hit then table.insert(marks, t) end
				end, {})
				local first, last, gap, at = marks[1] or 99, marks[#marks] or 0, 0, 0
				for j = 2, #marks do if marks[j] - marks[j - 1] > gap then gap, at = marks[j] - marks[j - 1], marks[j - 1] end end
				print(string.format("%s %-20s %-5s ст%d з%d  начало %.2f  пауза %.2f с %.2f  последнее %.2f из %.2f%s", id, s, if big then "вырос" else "", num(5, 0), i % 5, first, gap, at, last, over, if first > 1 or gap > 1.5 then "  <" else ""))
			end
		end
	end
elseif mode == "same" then -- отпечаток всего движения без округления (кости, узлы вещи, мелочь): до и после правки скорости строки обязаны совпасть. same вещь зверь размер сторона зерно
	for _, id in pick(Decor.order, WHAT) do
		for i, s in pick(species, WHO) do
			for _, big in if SIZE == "small" then { false } elseif SIZE == "grown" then { true } else { false, true } do
				local sum, n = 0, 0
				local function add(cf, size)
					for _, v in { cf:GetComponents() } do local a, b = string.unpack("<I4I4", string.pack("<d", v + 0)) sum = bit32.bxor(bit32.lrotate(sum, 5), a, bit32.lrotate(b, 13)) n += 1 end
					if size then add(CFrame.new(size)) end
				end
				run(id, s, big, num(5, i % 4), num(6, i % 5), function(_, pet, item)
					for _, q in pet.rig.nodes do add(q.world) end
					for _, q in item.pieces do add(q.part.CFrame, q.part.Size) end
					local own = {} for _, q in item.pieces do own[q.part] = true end
					for _, q in W.mod("Rig").root:GetChildren() do if q:IsA("BasePart") and not own[q] then add(q.CFrame, q.Size) end end
				end, table.clone(HOW))
				print(string.format("%s %s %s %08x %d", id, s, if big then "вырос" else "мелкий", sum, n))
			end
		end
	end
elseif mode == "trace" then
	run(WHAT, pick(species, WHO)[1], SIZE == "grown", num(5, 0), num(6, 0), function(t, pet, item)
		t = real(t)
		local a = pet.rig.anim
		local m = pose(pet) pieces(item, WHAT)
		local d, p, b = lab.gap(1, 11)
		local feet = {}
		for _, l in a.b.legs do local g = pet.act.legs[l.name] if g then local set = m.at[if l.bones[3] ~= "" then l.bones[3] else l.bones[2]] local o = lab.low(1, set) table.insert(feet, (if g.on then "*" elseif g.u then "~" else ".") .. string.format("%.2f", o.Y - FLOOR)) end end
		print(string.format("%.3f  y %.2f tau %s up %.2f %s | до вещи %.2f %s | вещь y %.2f s %.2f", t, pet.at.Position.Y - FLOOR, if a.tau then string.format("%.2f", a.tau) else "-", a.up or 0, table.concat(feet, " "), d, if b then m.bones[b] else "", item.pieces[1].part.Position.Y, item.pieces[1].part.Size.Y) .. string.format(" dip %.2f push %.2f lift %.2f", a.dip or 0, a.push or 0, 0) .. (if a.raise and a.raise > 0.02 then " raise " .. string.format("%.2f", a.raise) .. (function() local s = "" local base = pet.at.Position.Y for _, g in a.b.low do local n = pet.rig.index[g.name] local w = pet.rig.nodes[n].world local low = 99 local at = pet.act.base:PointToObjectSpace(w.Position) local up = if pet.act.ground then pet.act.ground(at.X, at.Z) else 0 for _, q in g.q do low = math.min(low, (w * q).Y - FLOOR - up) end if low < 0.05 then s ..= " " .. g.name .. string.format("%.2f", low) .. (if g.bend then "b" else "") end end return s end)() else ""))
	end, table.clone(HOW))
elseif mode == "leap" then -- оборвали дело, а корпус за кадр прыгнул: leap вещи звери размер стороны [step=0.1] [seed=N]. Обрывы подряд по всему делу, половина как «погладили»; без сеток, поэтому быстро. Прыжок и посадка скорость корпуса так не меняют
	local many, worst, bad = 0, { 0, "" }, 0
	for _, id in pick(Decor.order, WHAT) do
		for i, s in pick(species, WHO) do
			for _, big in if SIZE == "small" then { false } elseif SIZE == "grown" then { true } else { false, true } do
				for _, side in string.split(arg[5] or "0", ",") do
					local top, long, n = { 0, 0, false }, 5, 0
					while 0.3 + n * (HOW.step or 0.1) < long do
						local cut = 0.3 + n * (HOW.step or 0.1)
						n += 1 many += 1
						local pat, y, v = n % 2 == 0, nil, nil
						run(id, s, big, tonumber(side), HOW.seed or i % 5, function(t, pet, _, over)
							long = over
							local now = pet.at.Position.Y
							local go = if y then (now - y) * HZ else nil
							if v and t >= cut and math.abs(go - v) > top[1] and math.abs(go) > 40 then top = { math.abs(go - v), cut, pat } end
							y, v = now, go
							if t > cut + 0.6 then return false end
						end, { late = cut - 0.4, cut = cut, pat = pat or nil })
					end
					if top[1] > worst[1] then worst = { top[1], id .. " " .. s } end
					if top[1] > 40 then bad += 1 print(string.format("ОТКАЗ тело прыгнуло %s %s%s ст%s: скорость за кадр %.0f, оборвано в %.2f%s", id, s, if big then " вырос" else "", side, top[1], top[2], if top[3] then " (гладят)" else "")) end
				end
			end
		end
	end
	print(string.format("обрывов %d, отказов %d, худший %.0f %s", many, bad, worst[1], worst[2]))
elseif mode == "feet" then -- походка: feet вещь зверь размер сторона зерно с по [pat=N]. Скорость, поворот корпуса рад/с и по лапам: стоит (*) или какая доля шага; сколько проехала нижняя точка стопы вперёд и вбок (в осях тела) и её высота, сколько ступня должна довернуть
	local prev, seen = nil, {}
	run(WHAT, pick(species, WHO)[1], SIZE == "grown", num(5, 0), num(6, 0), function(t, pet)
		t = real(t)
		local a = pet.rig.anim
		local m = pose(pet)
		local z = pet.at.LookVector
		local yaw = math.atan2(-z.X, -z.Z)
		local rate = if prev then ((yaw - prev + math.pi) % (2 * math.pi) - math.pi) * HZ else 0
		prev = yaw
		local go = if a.feetAt then ((pet.at.Position - a.feetAt) * V3(1, 0, 1)).Magnitude * HZ else 0
		a.feetAt = pet.at.Position
		if t < num(7, -1) or t > num(8, 9) then return end
		local out = {}
		for _, l in a.b.legs do
			local s = pet.act.legs[l.name]
			if not l.down or not s then continue end
			local o = lab.low(1, m.at[if l.bones[3] ~= "" then l.bones[3] else l.bones[2]])
			local w = pet.rig.nodes[pet.rig.index[if l.bones[3] ~= "" then l.bones[3] else l.bones[2]]].world
			local q = if s.on then seen[l.name] or { v = w:PointToObjectSpace(o), p = o } else nil
			seen[l.name] = q
			local d = if q then pet.at:VectorToObjectSpace(w * q.v - q.p) else Vector3.zero
			table.insert(out, string.format("%s%s %5.2f %5.2f h %.2f tw %.2f", string.gsub(l.name, "Leg", ""), if s.on then "*  " else string.format("%.1f", s.u or -1), d.Z, d.X, o.Y - FLOOR, pet.act.twist[l.name] or 0))
		end
		print(string.format("%.3f v %.1f w %.2f %s", t, go, rate, table.concat(out, " | ")))
	end, table.clone(HOW))
elseif mode == "count" then -- сколько брызг и деталей живёт разом в худший миг: count вещь звери размер [сторона] [зерно]
	for _, id in pick(Decor.order, WHAT) do
		local top = { 0, 0 } local who = { "", "" }
		for i, s in pick(species, WHO) do
			for _, big in if SIZE == "small" then { false } elseif SIZE == "grown" then { true } else { false, true } do
				run(id, s, big, num(5, 0), num(6, i % 5), function(t)
					fall(1 / HZ)
					for j, n in { #W.sparks, #Rig.root:GetChildren() } do if n > top[j] then top[j], who[j] = n, string.format("%s%s@%.1f", s, if big then "+" else "", t) end end
				end, table.clone(HOW))
			end
		end
		print(string.format("%-9s брызг %4d %-28s деталей %4d %s", id, top[1], who[1], top[2], who[2]))
	end
elseif mode == "still" then -- застыл после дела: за секунду голова и корпус ни разу не сдвинулись дальше доли роста. still вещь звери размер сторона зерно с_какой [порог]
	for _, s in pick(species, WHO) do
		for _, big in if SIZE == "small" then { false } elseif SIZE == "grown" then { true } else { false, true } do
			local list, tall, over, last = {}, 1, 0, 0
			run(WHAT, s, big, num(5, 0), num(6, 0), function(t, pet, item, long)
				over = long
				if not (pet.doing and pet.doing.scene) or t < 0 then return end
				for _, q in pet.doing.scene.cues or {} do if q[2] == "thud" and q[1] < t and last == 0 then last = q[1] end end
				local r = {}
				for _, name in { "Head", "HeadA", "Body", "Chest" } do
					local i = pet.rig.index[name]
					if i then local w = pet.rig.nodes[i].world local d = 0.25 * pet.rig.height table.insert(r, (w * CFrame.new(0, 0, -d)).Position) table.insert(r, (w * CFrame.new(d, 0, 0)).Position) table.insert(r, w.Position) end
				end
				tall = pet.rig.height
				table.insert(list, { t, r })
			end, table.clone(HOW))
			local best, from, to = 0, 0, 0
			local lim = num(8, 0.11)
			for i = 1, #list do
				if list[i][1] < num(7, 0) then continue end
				local j = i
				while j < #list do
					local move = 0
					for q, v in list[j + 1][2] do move = math.max(move, (v - list[i][2][q]).Magnitude) end
					if move > lim * tall then break end
					j += 1
				end
				if list[j][1] - list[i][1] > best then best, from, to = list[j][1] - list[i][1], list[i][1], list[j][1] end
			end
			print(string.format("%.2f  %s %s%s  с %.2f по %.2f  удар %.2f из %.2f", best, WHAT, s, if big then " вырос" else "", from, to, last, over))
		end
	end
elseif mode == "gap" then -- до вещи от ближайшей кости, меньше нуля внутри: gap вещь зверь размер сторона зерно с по
	local m
	run(WHAT, pick(species, WHO)[1], SIZE == "grown", num(5, 0), num(6, 0), function(t, pet, item)
		if t < num(7, 0) or t > num(8, 9) then return end
		m = pose(pet) pieces(item, WHAT)
		local best, bone, y, at = 99, "", 0, item.pieces[1].part.CFrame.Position
		for i = 1, #item.pieces do
			local d, p, b = lab.gap(1, 10 + i)
			if d < best then best, bone, y = d, b and m.bones[b] or "", p and p.Y - FLOOR or 0 end
		end
		print(string.format("%.3f  %.2f %s на %.1f  вещь y %.2f z %.2f", t, best, bone, y, at.Y - FLOOR, at.Z))
	end, table.clone(HOW))
elseif mode == "heat" then -- как близко морда (голова и челюсть) к огню: heat вещь звери размер стороны [порог 1] [rows: по кадрам]. 0: внутри, 4: дальше не меряет; сколько секунд ближе порога и когда ближе всего
	local far = num(6, 1)
	for _, s in pick(species, WHO) do
		for _, big in if SIZE == "small" then { false } elseif SIZE == "grown" then { true } else { false, true } do
			for _, side in string.split(arg[5] or "0,1,2,3", ",") do
				local best, when, long, name, frame, deep = 4, 0, 0, "", 0, 0
				local m
				run(WHAT, s, big, tonumber(side), HOW.seed or 0, function(t, pet, item, over)
					frame += 1
					if t < 0 or t > over or frame % 3 > 0 then return end
					m = pose(pet) pieces(item, WHAT)
					local d, who, into = heat(item, m, WHAT, 4)
					deep = math.max(deep, into)
					if d < far then long += 3 / HZ end
					if arg[7] == "rows" and frame % 9 == 0 then print(string.format("   %.2f  %.2f %s  зверь z %.1f", t, d, who, (pet.at.Position - item.pieces[1].part.Position).Magnitude)) end
					if d < best then best, when, name = d, t, who end
				end, table.clone(HOW))
				print(string.format("%5.2f  %s %s%s ст%s  на %.2f с  ближе порога %.2f с  %s%s", best, WHAT, s, if big then "+" else "", side, when, long, name, if deep > 0 then string.format("  внутри на %.2f", deep) else ""))
			end
		end
	end
elseif mode == "where" then -- место зверя и место плана: where вещь зверь размер сторона зерно [вошёл в секунду]
	local late = tonumber(arg[7] or "")
	run(WHAT, pick(species, WHO)[1], SIZE == "grown", num(5, 0), num(6, 0), function(t, pet, _, long)
		local p, z = pet.at.Position, pet.track
		if math.floor(t * HZ + 0.5) % 6 == 0 then print(string.format("%.2f из %.2f  зверь %.1f %.1f %.1f  план %.1f %.1f  далеко %.2f  %s", t, long, p.X, p.Y - FLOOR, p.Z, z.x, z.z, ((p - V3(z.x, p.Y, z.z))).Magnitude, (if pet.doing then "дело" else "-") .. (if pet.drop then " обрыв" else ""))) end
	end, { late = late })
elseif mode == "reach" then -- размах зверя в сцене каждой вещи: края тела, крыльев и мягкого от места, где он стоит. reach <вещь> <зверь> [small|grown|both] [стороны] [tight|pose]
	-- tight: вокруг вещи и зверя нет ни клетки свободной, сцена берёт свой самый тесный вариант. Клетки: всё, кроме следа вещи и зверя.
	local tight = arg[6] == "tight"
	if tight then
		local boxes = Walk.boxes
		Walk.boxes = function(list)
			local k = TIGHT
			local out = boxes(list)
			if not k then return out end
			for _, t in list do if t.cx == 7 and t.cz == 9 then return out end end
			local it, own = Decor.at(k.thing).Position, { Decor.size(k.thing.id, 0) }
			table.clear(out)
			for cz = 0, 27 do
				local from
				for cx = 0, 18 do
					local x, z = (cx + 0.5) * 3.5 - 31.5, (cz + 0.5) * 3.5
					local free = cx == 18 or math.abs(x - it.X) < own[1] * 1.75 and math.abs(z - it.Z) < own[2] * 1.75
					for _, d in k.track.body.discs do
						local px, pz = k.track.x + math.sin(k.track.w) * d[1], k.track.z + math.cos(k.track.w) * d[1]
						free = free or math.max(0, math.abs(px - x) - 1.75) ^ 2 + math.max(0, math.abs(pz - z) - 1.75) ^ 2 < (d[2] + 0.3) ^ 2
					end
					if not free then from = from or cx elseif from then
						table.insert(out, { x = (from + cx) * 1.75 - 31.5, z = z, hx = (cx - from) * 1.75, hz = 1.75, h = 20, i = 0 })
						from = nil
					end
				end
			end
			return out
		end
	end
	for _, s in pick(species, WHO) do
		for _, id in pick(Decor.order, WHAT) do
			for _, big in if SIZE == "small" or Walk.body(s, GROWN).mass > 11 then (if SIZE == "grown" then {} else { false }) elseif SIZE == "grown" then { true } else { false, true } do -- гости тяжелее не бывают
				local m, kind = meshOf(s), {}
				for i, b in m.bones do kind[i] = if SOFTS(m)[i] then 3 elseif string.find(b, "^Wing") or string.find(b, "^Fin") or string.find(b, "^Fluke") or string.find(b, "^Float") then 2 else 1 end
				for _, side in string.split(arg[5] or "0,5", ",") do
					side = tonumber(side)
					local n = 0
					local ok, why = pcall(run, id, s, big, side, side % 5, function(t, pet, item, long)
						n += 1
						if n % 3 ~= 0 or t < -0.4 or t > long + 1 then return end
						pose(pet)
						local k = pet.track
						if arg[6] == "pose" then -- от самого зверя, где бы он в сцене ни был
							local look = pet.at.LookVector
							lab.span(1, pet.at.Position, math.atan2(-look.X, -look.Z), kind)
						else
							lab.span(1, V3(k.x, FLOOR, k.z), k.w, kind)
						end
					end, {})
					if not ok then print("# сбой", s, id, why) end
				end
				print(string.format("размах|%s|%s|%s|%s", s, id, (if big then "вырос" else "мелкий") .. (if tight then "+тесно" elseif arg[6] == "pose" then "+поза" else ""), lab.span()))
			end
		end
	end
elseif mode == "plain" then -- вещь занята или сцене негде: простая сцена YardLife. Глубже всего под снегом голова и остальное твёрдое тело, каждый кусок дня каждого вида: plain <вещь> <звери> <размер> [сколько секунд через запятую] [норма] [rows]
	Play.act = function() return nil end
	local kinds = Walk.act
	for _, s in pick(species, WHO) do
		for _, big in if SIZE == "small" then { false } elseif SIZE == "grown" then { true } else { false, true } do
			local seen, worst, m, sets = {}, { head = { 0, "покой" }, body = { 0, "покой" } }, nil, nil
			local rest = { head = 9, body = 9 }
			local norm = num(6, 0.3)
			for _, long in string.split(arg[5] or "3,5.4,7.2,9.5", ",") do
				HOW.long = tonumber(long)
				for _, what in if HOW.long < 3.4 then { "push" } elseif long == "7.2" then { "meet", "eat", "lie", "warm", "sniff", "listen", "scratch", "sit", "push" } else { "eat", "lie", "warm", "sniff", "listen", "scratch", "sit", "push" } do
					Walk.act = function() return what end
					for seed = 0, 23 do
						local key, top
						run(WHAT, s, big, 0, seed, function(t, pet)
							if t < 0 and not sets then
								m = meshOf(s)
								sets = { head = {}, body = {} }
								for i, b in m.bones do
									local up, on = pet.rig.nodes[pet.rig.index[b]], false
									while up do on = on or up.name == "Head" or string.find(up.name, "^Head%u$") ~= nil up = up.parent and pet.rig.nodes[up.parent] end
									sets.head[i], sets.body[i] = SOFTS(m)[i] or not on, SOFTS(m)[i] or on -- кого не считать
								end
							end
							if t < 0 then return end
							local scene = pet.doing and pet.doing.scene
							if not key and scene then
								key = long .. " " .. (if what == "meet" then what elseif scene.day then string.format("%.1f", scene.day.at) else scene.moves[1].name .. scene.moves[1].dir)
								if seen[key] then return false end
								seen[key] = true
								top = { head = { 0, 0 }, body = { 0, 0 } }
							end
							if not key then return end
							pose(pet)
							for part, set in sets do
								local o, b = lab.hard(1, set)
								if not o then continue end
								local deep = FLOOR - o.Y
								rest[part] = math.min(rest[part], -deep)
								if deep > top[part][1] then top[part] = { deep, t, b and m.bones[b] or "" } end
							end
							return
						end)
						for part, q in top or {} do
							if arg[7] == "rows" and q[1] > norm then print(string.format("  %s %s %s кусок %s: %.2f на %.2f %s", s, if big then "вырос" else "мелкий", part, key, q[1], q[2], q[3])) end
							if q[1] > worst[part][1] then worst[part] = { q[1], string.format("%s с, кусок %s, на %.2f с", long, key, q[2]) .. " " .. q[3] } end
						end
					end
				end
			end
			local many = 0 for _ in seen do many += 1 end
			print(string.format("%s %-20s %-6s кусков %2d  голова %.2f (%s)  тело %.2f (%s)", if worst.head[1] > norm then "ОТКАЗ" else "ладно", s, if big then "вырос" else "мелкий", many, worst.head[1], worst.head[2], worst.body[1], worst.body[2]))
		end
	end
	Walk.act = kinds
elseif mode == "trip" then -- куда зверь уходит от своего места за сцену в пустом дворе: ломаная из поз для плана (tools/lab/trip.py). trip <вещь> <зверь> [стороны|all] [shut]
	W.mod("play/Kit").safe = function() return true end -- нужен полный ход, забор здесь ни при чём
	local build = Play.act -- shut: тесная сцена, ей места вокруг нет совсем
	W.mod("play/Kit").breathe = function() end -- строит в один присест: по часам на занятой машине сцена не успевает
	local GOT
	Play.act = function(info) info.shut = arg[5] == "shut" local scene = build(info) GOT = scene ~= nil return scene end
	for _, s in pick(species, WHO) do
		for _, id in pick(Decor.order, WHAT) do
			local all = {}
			for _, side in string.split(if arg[4] and arg[4] ~= "all" then arg[4] elseif Decor.items[id].front then "0,1,2,3,4" else "0,1,4,5", ",") do
				local row = ""
				if Decor.items[id].front then side = if side == "0" then 0 elseif side == "1" then 4 elseif side == "2" then 8 elseif side == "3" then 12 else 16 end -- пять поворотов у вещи с лицом
				local _, _, w = stance(thingAt(id), Walk.body(s, 1), tonumber(side))
				row = string.format("%d:", math.floor(w / (math.pi / 4) + 0.5) % 8)
				local ok, why = pcall(run, id, s, false, tonumber(side), 0, function(t, pet, item, long)
					if t < 0 then return end
					local scene = pet.doing and pet.doing.scene
					if t > 0.3 and not GOT then row ..= "нет" return false end
					if not scene then return if t > 0.4 then false else nil end
					if not scene.path then return false end
					local at = {}
					for q = 0, long, 0.1 do
						local c = scene.path(q).at
						local look = c.LookVector
						table.insert(at, { c.X, c.Z, math.atan2(-look.X, -look.Z), c.Y })
					end
					local function thin(i, j) -- ломаная: ни одна поза не дальше 0,6 от неё
						local a, b, far, k = at[i], at[j], 0, nil
						for m = i + 1, j - 1 do
							local u, d = (m - i) / (j - i), 0
							local dx, dz = b[1] - a[1], b[2] - a[2]
							local n = dx * dx + dz * dz
							if n > 0.01 then u = math.clamp(((at[m][1] - a[1]) * dx + (at[m][2] - a[2]) * dz) / n, 0, 1) end
							for c = 1, 4 do
								local e = if c == 3 then Walk.wrap(at[m][3] - a[3] - Walk.wrap(b[3] - a[3]) * u) * 4 else (at[m][c] - a[c] - (b[c] - a[c]) * u) * (if c == 4 then 0.4 else 1)
								d += e * e
							end
							if d > far then far, k = d, m end
						end
						if k and far > 0.36 then thin(i, k) row ..= string.format("%.1f %.1f %.2f %.1f;", table.unpack(at[k])) thin(k, j) end
					end
					thin(1, #at)
					return false
				end, { late = -0.04 })
				if not ok then print("# сбой", s, id, why) end
				table.insert(all, row)
			end
			print(string.format("ход%s|%s|%s|%s", if arg[5] == "shut" then "-" else "", s, id, table.concat(all, "|")))
		end
	end
elseif mode == "jerk" then -- рывки тела по кадрам (плавный быстрый виток, где ускорение растёт понемногу, не рывок): скорость до и после (вбок, вверх, вперёд от зверя), фаза прыжка, что в этот миг прозвучало. jerk вещи звери размер стороны порог
	for _, id in pick(Decor.order, WHAT) do for _, s in pick(species, WHO) do for _, big in if SIZE == "both" then { false, true } else { SIZE == "grown" } do for _, side in string.split(arg[5] or "1", ",") do
		local least = num(6, 9)
		local p0, v0, tau0, said, waiting, dv0 = nil, nil, nil, {}, {}, 0
		run(id, s, big, tonumber(side), HOW.seed or 0, function(t, pet)
			local p, tau = pet.at.Position, pet.rig.anim.tau
			if p0 then
				local v = (p - p0) * HZ
				local dv = if v0 then (v - v0).Magnitude else 0
				if v0 and dv > (if tau then 40 else least) and dv > 1.7 * dv0 then
					local a, b = pet.at:VectorToObjectSpace(v0), pet.at:VectorToObjectSpace(v)
					table.insert(waiting, { t, string.format("%s %s%s ст%s %.2f с рывок %.1f | было %.1f %.1f %.1f стало %.1f %.1f %.1f | tau %s>%s", id, s, if big then " вырос" else "", side, t, (v - v0).Magnitude, a.X, a.Y, -a.Z, b.X, b.Y, -b.Z, if tau0 then string.format("%.2f", tau0) else "-", if tau then string.format("%.2f", tau) else "-") })
				end
				v0, dv0 = v, dv
			end
			p0, tau0 = p, tau
			said[#said + 1] = { t, "" }
		end, { cue = function(name) if #said > 0 then said[#said][2] ..= name .. " " end end })
		for _, q in waiting do
			local near = ""
			for _, c in said do if math.abs(c[1] - q[1]) < 0.06 then near ..= c[2] end end
			print(q[2] .. " | " .. near)
		end
	end end end end
elseif mode == "yard" then -- двор целиком: tools/lab/yard.luau
	lab.load(lab.read("tools/lab/yard.luau"), "=yard")()({ W = W, arg = arg, num = num, meshOf = meshOf, SOFTS = SOFTS, SOFT = SOFT, fall = fall, trinkets = function(id) WHAT = id trinkets() end, bones = HOW.bones })
elseif mode == "strip" then
	local s = pick(species, WHO)[1]
	local from, to, step, view = num(7, 0), num(8, 99), num(9, 0.1), arg[10] or "side"
	local TW, TH, COL = num(11, 300), num(12, 220), num(13, 6)
	local shots, tags = {}, {}
	local L = nil
	if HOW.plain then -- plain=sniff long=5.4: лента простой сцены, зерно выбирает кусок дня
		Play.act = function() return nil end
		Walk.act = function() return HOW.plain end
	end
	run(WHAT, s, SIZE == "grown", num(5, 0), num(6, 0), function(t, _, _, long) L = long return false end)
	local many = math.floor((math.min(to, L + 0.4) - from) / step + 1e-6) + 1
	lab.sheet(TW * math.min(COL, many), TH * math.ceil(many / COL))
	local i, cue, cam, mid = 0, "", nil, nil
	run(WHAT, s, SIZE == "grown", num(5, 0), num(6, 0), function(t, pet, item, long, body)
		fall(1 / HZ)
		t = real(t)
		if t < from + i * step - 1e-3 or i >= many then return if i >= many then false else nil end
		pose(pet)
		if not cam then
			local thing = Decor.at(item.t).Position
			local it, me = Decor.items[WHAT], pet.at.Position
			mid = (thing + me) / 2 + V3(0, math.max(body.tall, it.h) * 0.42, 0)
			local span = math.max((thing - me).Magnitude + math.max(body.back, body.w) + math.max(it.w, it.d) * 1.75, math.max(body.tall, it.h) * 1.5, 9)
			local look = (thing - me) * V3(1, 0, 1)
			look = if look.Magnitude > 0.5 then look.Unit else pet.at.LookVector
			local side = look:Cross(V3(0, 1, 0))
			local dir = if view == "front" then look * 0.9 + side * 0.35 elseif view == "back" then -look * 0.9 + side * 0.3 elseif view == "top" then side * 0.2 + V3(0, 2.2, 0) else side * 0.95 - look * 0.2
			dir += V3(0, 0.42, 0)
			local deg = tonumber(string.match(view, "^a(%-?%d+)$")) -- a50: камера от лица вещи на 50 градусов вправо, смотрит на вещь
			if deg then
				local w = math.rad(deg)
				dir = Decor.at(item.t).Rotation * V3(math.sin(w), 0.5, -math.cos(w))
				mid = thing + V3(0, math.max(body.tall, it.h) * 0.4, 0)
				span = math.max(math.max(it.w, it.d) * 3.5 + body.nose + body.back, it.h * 1.6)
			end
			local gate = tonumber(string.match(view, "^g(%-?%d+)$")) -- g0: хозяин смотрит от калитки, g30: на 30 градусов правее
			if gate then
				local w = math.rad(gate)
				dir = V3(math.sin(w), 0.45, math.cos(w))
				mid = thing:Lerp(me, 0.4) * V3(1, 0, 1) + V3(0, math.max(body.tall, it.h) * 0.45, 0)
				span = math.max(math.max(it.w, it.d) * 2.5 + body.nose + body.back, it.h * 1.6)
			end
			mid += V3(0, num(15, 0), 0) -- камера выше: кто прыгает, не срезан
			cam = CFrame.lookAt(mid + dir.Unit * span * 1.55 * num(14, 1.25), mid)
		end
		local ride = tonumber(string.match(view, "^f(%-?%d+)$")) -- f75: то же, но камера едет вместе со зверем, он на полкадра
		if ride then
			local w = math.rad(ride)
			mid = (pet.at * CFrame.new(0, body.tall * 0.42, 0)).Position
			cam = CFrame.lookAt(mid + (Decor.at(item.t).Rotation * V3(math.sin(w), 0.36, -math.cos(w))).Unit * math.max(body.tall, body.nose + body.back) * 1.55 * num(14, 1.25), mid)
		end
		W.camera.CFrame = cam -- что повёрнуто к камере, на ленте повёрнуто к её камере
		lab.draw(1)
		for j = 1, #pieces(item, WHAT) do lab.draw(10 + j) end
		trinkets()
		lab.shoot(TW * (i % COL), TH * (i // COL), TW, TH, cam, 38, FLOOR, mid)
		table.insert(tags, string.format("%.2f%s", t, cue)) cue = ""
		i += 1
	end, { cue = function(name) cue ..= " " .. name end, cut = HOW.cut, pat = HOW.pat, late = HOW.late, near = HOW.near })
	lab.save("out/lab/strip.ppm")
	lab.write("out/lab/strip.txt", `{TW} {TH} {COL}\n{WHAT} {s} {SIZE} сторона {num(5, 0)} зерно {num(6, 0)}\n` .. table.concat(tags, "\n"))
end
