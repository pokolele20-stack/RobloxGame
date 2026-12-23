--!strict
-- Появления: Грибной лес и космос. Приёмы и правила в docs/hatch.md.
local Kit = require(script.Parent.Parent.ActKit)
local V3, A, CF, rnd, sin, cos, pi, TAU, WHITE = Vector3.new, CFrame.Angles, CFrame.new, math.random, math.sin, math.cos, math.pi, math.pi * 2, Color3.new(1, 1, 1)
local c, ramp, soft, arc, hump = Kit.c, Kit.ramp, Kit.soft, Kit.arc, Kit.hump
type Move = Kit.Move

local E: { [string]: Kit.Act } = {}

-- Кукловод: то, чего нет в общей игре телом. bend[кость] поворот поверх позы (головы гидры живут порознь), spin кувырок всего тела.
-- hold[кость] от 0 до 1: своя поза кости гаснет, остаётся только bend (крылья в покое машут со случайного места, а раскрытию нужен точный миг).
-- Поза зверя пишется заново каждый кадр, поэтому добавка не копится: отдельно помнится, что стояло до неё.
type Puppet = { bend: { [string]: CFrame }, hold: { [string]: number }, spin: CFrame? }
local function puppet(e: any): Puppet
	local own: Puppet = { bend = {}, hold = {}, spin = nil }
	local place, was = e.rig.place, {}
	e.rig.place = function(rig: any, root: CFrame)
		for name, turn in own.bend do
			local node = rig.nodes[rig.index[name]]
			local last = was[name]
			local base = if last and last[2] == node.rot then last[1] else node.rot
			local hold = own.hold[name]
			node.rot = (if hold then base:Lerp(CF(), hold) else base) * turn
			was[name] = { base, node.rot }
		end
		place(rig, if own.spin then root * own.spin else root)
	end
	return own
end
-- Дикий и слитый зверь выходят не из яйца: чаши нет, он стоит на земле. Первые ключи съёмки до секунды till тогда другие.
local function bare(e: any, till: number, first: { { [string]: any } })
	local reel = table.clone(first)
	for _, s in e.act.shots do
		if s.t > till then
			table.insert(reel, s)
		end
	end
	e.act = table.clone(e.act)
	e.act.shots = reel
end
-- Осколки слева и спереди закрыли бы морду: летят назад, за зверя. Крышка яйца уходит в сторону side (минус: вправо по экрану).
local function aside(e: any, side: number)
	local egg = e.n
	if not egg then
		return
	end
	for _, s in egg.chunks do
		if s.v.Z < 5 and s.v.X * side < 5 then
			s.v = V3(s.v.X, s.v.Y * 0.8, math.abs(s.v.Z) + 6)
		end
	end
	if egg.cap then
		egg.cap.v = V3(side * 18, 34, 12)
	end
end
-- Пузыри и крупные светляки мира плавают только за спиной зверя: перед мордой пусто.
local function behind(e: any)
	for _, p in e.folder:GetDescendants() do
		if p:IsA("ParticleEmitter") and p.Enabled and p.Parent:IsA("BasePart") then
			local box: BasePart = p.Parent
			local at = e.stage:PointToObjectSpace(box.Position)
			local front = at.Z - box.Size.Z / 2
			local near = e.long * 0.3
			if front < near and box.Size.Z > near * 2 then
				local far = at.Z + box.Size.Z / 2 + near
				box.Size = V3(box.Size.X, box.Size.Y, far - near)
				box.CFrame = e.stage * CF(at.X, at.Y, (far + near) / 2)
				p:Clear()
			end
		end
	end
end
-- Кость зверя в координатах помоста.
local function bone(e: any, name: string): Vector3
	return (e.stage:Inverse() * e.rig:node(name)).Position
end

-- Шар из панцирных поясов: грибы прижаты, морда и лапы внутри. Скатился к зрителю, раскрылся рывком, отряхнулся, а голова ещё кружится. Потом разглядел, кто перед ним.
local SHELL: { [string]: { string } } = { -- пояса, их кромка, шляпка, пятно
	normal = { "C94672", "F58AA6", "FFC0C9", "8F2A58", "17A7A8", "D6FF6B" },
	gold = { "D89419", "EBB638", "F5CD59", "CA7F0F", "DC9A1D", "F8D569" },
	ice = { "73BFD5", "A1DCE9", "C1ECF4", "58ABC6", "7AC4D8", "CDF2F8" },
	rainbow = { "DF7360", "EF7CC1", "F790A7", "D3944F", "65A0E2", "FA97F7" },
}
local function armor(e: any, r: number): { { any } }
	local tone: { Color3 } = {}
	local look: { string } = SHELL[e.r.m] or SHELL.normal
	for i, hex in look do
		tone[i] = c(hex)
	end
	local parts: { { any } } = { { e:ball(V3(1, 1, 1) * r * 1.92, CF(0, -500, 0), tone[4]), CF() } }
	-- Щитки внахлёст, как черепица: пояса поперёк хода, по ним видно, что шар катится.
	for _, row in { { 0, 12, 0.76 }, { 0.68, 12, 0.66 }, { -0.68, 12, 0.66 }, { 1.24, 6, 0.6 }, { -1.24, 6, 0.6 } } do
		local yaw, n, wide = row[1], row[2], row[3]
		for i = 1, n do
			local tall = TAU / n * cos(yaw) * 1.2 + 0.06
			local color = if yaw == 0 then tone[1 + i % 2] elseif n == 12 then tone[2 - i % 2] else tone[3 - i % 2]
			table.insert(parts, { e:box(V3(wide, tall, 0.14) * r, CF(0, -500, 0), color), A((i + (if n == 6 then 0.5 else 0)) / n * TAU, 0, 0) * A(0, yaw, 0) * CF(0, 0, -r * 0.94) * A(0.13, 0, 0) })
		end
	end
	for side = -1, 1, 2 do
		table.insert(parts, { e:shard(V3(0.3, 0.42, 0.2) * r, CF(0, -500, 0), tone[1]), A(0.5, 0, 0) * A(0, side * 0.42, 0) * CF(0, 0.1 * r, -r * 1.12) * A(-0.5, 0, 0) }) -- прижатые уши
	end
	for _, cap in { { 3.4, 0.62, 0.72 }, { 2.7, -0.55, 0.6 }, { 4.2, 0.5, 0.5 }, { 5.6, -0.62, 0.7 } } do
		local at = A(cap[1], 0, 0) * A(0, cap[2], 0) * CF(0, 0, -r * 1.1)
		table.insert(parts, { e:ball(V3(cap[3], cap[3], 0.34) * r, CF(0, -500, 0), tone[5]), at })
		table.insert(parts, { e:ball(V3(0.2, 0.2, 0.1) * r, CF(0, -500, 0), tone[6]), at * CF(0.08 * r, 0.06 * r, -0.15 * r) })
	end
	return parts
end
E.shroom_armadillo = { time = 3, hero = { turn = 0.12, high = 0.3, look = 0.3, see = 1.5, side = 0.1 }, shots = {
	{ t = 0, turn = 0.1, high = 0.26, look = 0.24, see = 1.0, on = 0.9 },
	{ t = 0.5, turn = 0.1, high = 0.16, look = 0.24, see = 1.0, on = 0.85 },
	{ t = 1.08, turn = 0.05, high = 0.12, look = 0.32, see = 1.0, on = 1 },
	{ t = 1.45, turn = 0.05, high = 0.2, look = 0.36, see = 1.16, side = 0.08 },
	-- Морда крупно: приходит в себя и смотрит на зрителя.
	{ t = 1.95, turn = 0.02, high = 0.42, look = -0.02, see = 0.66, node = "Head", side = 0.06 },
	{ t = 2.45, turn = 0.06, high = 0.44, look = -0.01, see = 0.62, node = "Head", side = 0.06 },
}, play = function(e: any): Move
	local h, own = e.tall, puppet(e)
	local k = h / 5.97 -- одна единица лепки в studs
	local r = 1.65 * k
	local land, hop, stop, open = 0.3, 0.44, 1.04, 1.14 -- шар упал, подскочил, докатился, раскрылся
	local down, face = 1.3, 0.5
	local grow = e:path({ { 0, 0, 0, yaw = face }, { 9, 0, 0, yaw = face } }, -0.2, 0.3)
	local ball = armor(e, r)
	local shown = true
	local steps = e.body.onFoot
	e.body.onFoot = nil -- пока катится шар, спрятанный зверь не топает и не пылит
	-- Вылетел влево с обратной закруткой, зацепился за землю и покатился назад, к зрителю.
	local L, C = V3(h * 0.9, 0, h * 0.42), V3(h * 0.27, 0, h * 0.5)
	local long = h * 1.17
	-- Свёрнутая поза: { сдвиг в единицах лепки, наклон }. Она того же размера, что и шар, подмены не видно.
	local curl: { [string]: { any } } = {
		Chest = { V3(0, 0, 1.25), -1 }, Head = { V3(0, 0.3, 1), -1.6 }, Tail1 = { V3(0, 0.4, -0.9), 2.9 }, Tail2 = { V3(), 0.6 },
	}
	for _, side in { "L", "R" } do
		local x = if side == "L" then 1 else -1
		curl["LegF" .. side .. "1"], curl["LegF" .. side .. "2"], curl["LegF" .. side .. "3"] = { V3(0.45 * x, 0.9, 0.1), 0.1 }, { V3(), 0 }, { V3(), -1.6 }
		curl["LegB" .. side .. "1"], curl["LegB" .. side .. "2"], curl["LegB" .. side .. "3"] = { V3(0.35 * x, 0.9, -0.3), 0.9 }, { V3(), 0.2 }, { V3(), 0.8 }
	end
	e:pose({
		{ 0, { shut = 1 } }, { open, { shut = 1 } },
		{ open + 0.08, { chest = 0.25, head = 0.5, ears = 0.8, tail = 0.6, jaw = -0.6 } }, -- рывок: нос вверх, лапы врозь
		{ down, { lift = -0.08, chest = -0.05, head = -0.1, jaw = -0.15, ears = -0.5, shut = 1 } },
		{ down + 0.12, { shut = 1 } }, { 1.86, { shut = 1 } },
		{ 2.0, { look = -0.3, head = -0.12, ears = -0.2 } },
		{ 2.16, { look = -0.52, head = 0, ears = 0.8, tilt = 0.05 } }, -- увидел
		{ 2.5, { look = -0.52, head = -0.02, ears = 0.6, tilt = 0.24, jaw = -0.12 } },
		{ 2.8, { look = -0.5, head = 0.02, ears = 0.5, tilt = 0.1, jaw = -0.4, tail = 0.4 } }, -- и обрадовался
		{ 3.6, { look = -0.4, head = 0.02, ears = 0.4, jaw = -0.25, tail = 0.2 } }, { 4.4, { look = -0.2, ears = 0.3, jaw = -0.15 } }, { 5, {} },
	})
	e:act_("shake", down + 0.08, 0.6, 1)
	for i, at in { land, hop } do
		e:cue(at, function()
			local p = e.here
			e:puff_(V3(p.X, 0, p.Z), 7 - i * 2, 1.5, 11)
			e:spray(V3(p.X, 0, p.Z), V3(8, 0, 2), 4 - i, 0.6)
			e:boom(0.45 - i * 0.12, "step", 1.2 + i * 0.15)
		end)
	end
	for i = 1, 3 do
		e:cue(hop + i * 0.14, function()
			local p = e.here
			e:puff_(V3(p.X, 0, p.Z), 2, 1.1, 5) -- пыль из-под шара
		end)
	end
	e:cue(open, function()
		-- Грибы распрямились и пыхнули спорами.
		e:puff_(V3(0, h * 0.62, h * 0.05), 12, 1.6, 13, c("8CFFE8"))
		e:puff_(V3(0, 0, 0), 6, 1.6, 12)
		e:boom(0.3, "tame", 1.35)
	end)
	e:cue(down, function()
		e:slam(V3(0, 0, 0), 0.5, "land")
	end)
	e:cue(2.12, function()
		e:boom(0, "tame", 1.6)
	end)
	return function(t: number, dt: number): ...any
		local at, mood, speed = grow(t, dt)
		if t < stop + 0.04 then
			-- Место шара: дуга, подскок, качение по кривой, всё медленнее.
			local s = 1 - (1 - ramp(t, land, stop)) ^ 1.5
			local p, way
			if t < land then
				p, way = L * ramp(t, 0, land), C - L
			else
				p, way = L * (1 - s) ^ 2 + C * (2 * s * (1 - s)), (C - L) * (1 - s) - C * s
			end
			local y = r + (if t < land then h * 0.16 * (1 - t / land) + arc(t, 0, land) * h * 0.2 else arc(t, land, hop) * h * 0.045)
			local yaw = math.atan2(-way.X, -way.Z)
			local rock = 0.3 * sin(ramp(t, stop - 0.14, stop + 0.04) * pi)
			local spot = CF(p.X, y, p.Z) * A(0, yaw, 0) * A(-(long * s / r + math.min(0, t - land) * 11 + rock), 0, 0)
			for _, one in ball do
				e:put(one[1], spot * one[2])
			end
			own.spin = CF(0, -500, 0) -- сам зверь пока спрятан
			return CF(p.X, y - r, p.Z), "idle", 0
		end
		if shown then
			shown = false
			e.body.onFoot = steps
			for _, one in ball do
				one[1]:Destroy()
			end
		end
		own.spin = nil
		-- Присел шаром, выстрелил вверх и встал на лапы.
		local tight = 1 - soft(t, open, open + 0.1)
		for name, one in curl do
			own.hold[name] = tight
			own.bend[name] = CF():Lerp(CF(one[1] * k) * A(one[2], 0, 0), tight)
		end
		local daze = hump(t, down, down + 0.15, 1.75, 2.02)
		own.bend.Head *= A(0.2 * daze * cos(t * 15), 0.36 * daze * sin(t * 15), 0.26 * daze * cos(t * 15 + 1))
		local y = -k * (1 + 0.15 * hump(t, stop, open - 0.03, open, open + 0.05)) * (1 - soft(t, open, open + 0.09)) + arc(t, open + 0.02, down) * h * 0.13
		return at + V3(0, y, 0), mood, speed
	end
end }

-- Охотится на собственный фонарь: в полутьме светляк летит на огонёк, пасть раскрывается всё шире. Щёлк, проглотил, икнул светом.
E.toxic_angler = { time = 3.3, hero = { turn = 0.2, high = 0.3, look = 0.5, see = 1.4, side = -0.03 }, shots = {
	{ t = 0, turn = 0.05, high = 0.3, look = 0.45, see = 1.05, on = 0.8 },
	{ t = 0.6, turn = -0.1, high = 0.36, look = 0.5, see = 1.25, on = 0.8 },
	{ t = 1.4, turn = -0.5, high = 0.22, look = 0.46, see = 1.05, on = 0.8 }, -- камера обходит к самой пасти
	{ t = 1.75, turn = -0.2, high = 0.26, look = 0.5, see = 1.2, on = 0.8 },
	{ t = 2.4, turn = 0.1, high = 0.3, look = 0.56, see = 1.3 },
}, play = function(e: any): Move
	local h = e.tall
	local own = puppet(e)
	local bite, gulp, burp = 1.6, 1.92, 2.46
	local green, pale = c("A4FF38"), c("F2FFC4")
	e.world.want, e.world.light = 0.16, 0.16
	-- Пятится из осколков вглубь, висит и ждёт, бросок вперёд, инерция, разворот мордой к зрителю.
	local play = e:path({
		{ 0, 0, 0, y = 0, yaw = 1.1 },
		{ 0.5, h * 0.42, h * 0.3, how = "fly", y = h * 0.06, yaw = 1.25 },
		{ 1.42, h * 0.52, h * 0.34, how = "fly", y = h * 0.02, yaw = 1.2 },
		{ bite + 0.05, -h * 0.02, h * 0.1, how = "fly", y = h * 0.05, yaw = 1.2 },
		{ 2.0, -h * 0.12, 0, how = "fly", y = h * 0.02, yaw = 1 },
		{ burp - 0.1, -h * 0.05, 0, how = "fly", y = -h * 0.03, yaw = 0.7 },
		{ 3.1, 0, 0, how = "fly", y = 0, yaw = 0.5 },
		{ 9, 0, 0, how = "fly", yaw = 0.5 },
	}, 0, 0.5)
	e:pose({
		{ 0, { jaw = -0.2, pitch = -0.15 } }, { 0.45, { jaw = -0.12 } }, { 0.8, { jaw = -0.2, head = 0.05 } },
		{ 1.42, { jaw = -1.05, pitch = 0.2, head = 0.35, tail = 0.3, slide = 0.05 } }, -- замах: пасть настежь, хвост поджат
		{ bite - 0.06, { jaw = -1, pitch = 0.05, head = 0.3, slide = -0.06 } },
		{ bite + 0.02, { jaw = 0.2, pitch = -0.14, head = -0.2, slide = -0.1 } }, -- щёлк
		{ gulp, { jaw = 0.1, pitch = 0.22, lift = 0.04 } }, { gulp + 0.18, { jaw = 0.1, pitch = -0.1, lift = -0.05 } },
		{ burp - 0.14, { jaw = 0.05, pitch = 0.1, lift = 0.02 } }, { burp, { jaw = -0.6, pitch = 0.14, lift = 0.05, head = 0.15 } }, { burp + 0.2, { jaw = -0.12, pitch = -0.05 } },
		{ 3.1, { jaw = -0.1, look = 0.25 } }, { 4, { jaw = -0.25, look = 0.2 } }, { 5, {} },
	})
	local lamp, bug, belly = e:glow(V3(0, h, 0), pale, h * 1.1, 0), e:orb("glow", pale, 1), e:glow(V3(0, 0, 0), green, h * 0.9, 0)
	local tail = e:orb("glow", green, 1)
	e:gone(bug, bite + 0.04)
	e:gone(tail, bite + 0.04)
	e:cue(0.02, function()
		e:puff_(V3(0, 0, 0), 8, 2.6, 14)
	end)
	e:cue(0.5, function()
		e:boom(0, "near", 0.7)
	end)
	e:cue(bite + 0.05, function()
		e:boom(1.5, "crack", 0.7)
		e:gust(V3(h * 0.4, 0, 0), 0.8)
		e:puff_(V3(-h * 0.2, 0, 0), 7, 2.4, 16)
	end)
	e:cue(gulp + 0.1, function()
		e:boom(0.3, "feed", 0.75)
	end)
	e:cue(burp, function()
		e:boom(0.7, "feed", 0.55)
		e.world.want = 0.97
		local out = bone(e, "Jaw")
		e:puff_(out + V3(-h * 0.1, h * 0.02, -h * 0.12), 9, 2, 13, green)
		e:gust(out, 0.5)
	end)
	return function(t: number, dt: number): ...any
		local at, mood, speed = play(t, dt)
		-- Удочку держит перед самой пастью, на броске она отлетает назад.
		local fish = 1 - soft(t, bite - 0.12, bite + 0.05) * (1 - 0.12 * soft(t, 2.2, 3))
		local wide = 0.5 * hump(t, 0.9, 1.32, bite, bite + 0.25) + 0.3 * hump(t, bite, bite + 0.2, 2.4, 2.9) -- раскрытая пасть задирает удочку: возвращаем в кадр
		own.bend.Rod1 = A(-0.42 * fish - 0.1 - wide, 0, 0)
		own.bend.Rod2 = A(-0.5 * fish - 0.1 + 0.08 * sin(t * 5), 0, 0)
		local lure = bone(e, "Rod2") - V3(0, h * 0.07, 0)
		-- Светляк зигзагом сходится к фонарю и вьётся у самых зубов.
		if t < bite + 0.04 then
			local near = soft(t, 0.05, 1.15)
			local loop = h * (0.5 - 0.42 * near)
			local spot = (lure + V3(-h * 0.03, -h * 0.12, 0)):Lerp(V3(-h * 0.95, h * 0.75, -h * 0.1), 1 - near) + V3(cos(t * 7) * loop * 0.5, sin(t * 9.4) * loop * 0.4, sin(t * 7) * loop * 0.4)
			e:puff(bug, h * 0.13 * (1 + 0.2 * sin(t * 31)))
			e:puff(tail, h * 0.3)
			e:put(bug, CF(spot))
			e:put(tail, CF(spot))
		end
		lamp.Parent.CFrame = e.stage * CF(lure)
		lamp.Brightness = (1.6 + 0.4 * sin(t * 6)) * soft(t, 0.05, 0.5) * (1 - 0.7 * soft(t, burp, 3))
		belly.Parent.CFrame = e.stage * CF(bone(e, "Body") - V3(0, h * 0.05, h * 0.4))
		belly.Brightness = 3 * hump(t, bite + 0.05, gulp, burp, burp + 0.5)
		return at, mood, speed
	end
end }

-- Крадётся в темноте у самой земли, светятся одни глаза. Замерла, потопталась задом, как любая кошка, и прыгнула прямо к зрителю. Не рычит: щурится.
E.night_panther = { time = 3.9, hero = { turn = 0.38, high = 0.16, look = 0.38, see = 1.38 }, shots = {
	{ t = 0, turn = 0.1, high = 0.12, look = 0.24, see = 0.95, on = 0.7 },
	{ t = 0.6, turn = 0, high = 0.06, look = 0.3, see = 1.2, on = 0.8 },
	{ t = 1.6, turn = -0.1, high = 0.05, look = 0.3, see = 1.0, on = 0.9 },
	-- Морда крупно: замерла перед прыжком.
	{ t = 1.62, turn = 0.12, high = 0.2, look = -0.04, see = 0.72, node = "Head", fov = 32, cut = true },
	{ t = 2.26, turn = 0.02, high = 0.2, look = -0.02, see = 0.5, node = "Head", fov = 32 },
	-- Прыжок: камера внизу там, куда она летит.
	{ t = 2.28, turn = 0.16, high = 0.05, look = 0.45, see = 1.3, on = 0.2, cut = true },
	{ t = 2.84, turn = 0.24, high = 0.08, look = 0.46, see = 1.3, on = 1 },
	{ t = 3.3, turn = 0.34, high = 0.13, look = 0.5, see = 1.12 },
}, play = function(e: any): Move
	local h = e.tall
	local jump, land = 2.4, 2.84
	local far = h * 1.25
	local teal = c("7CFFD2")
	-- Первый рывок ещё виден: небо гаснет, только когда она уже отбежала.
	e.world.want, e.world.light = 0.34, 0.36
	aside(e, -1)
	e:cue(0.75, function()
		e.world.want = 0.1
	end)
	-- Выскользнула низом, обошла полукругом, замерла, прыжок.
	local play = e:path({
		{ 0, 0, 0, yaw = -1.5 },
		{ 0.5, h * 0.62, h * 0.5, how = "run", yaw = -2 },
		{ 0.95, h * 0.72, h * 1.0, yaw = -0.7 },
		{ 1.62, h * 0.12, far, yaw = 0.55 },
		{ jump, h * 0.05, far, yaw = 0.1 },
		{ land, 0, 0, how = "leap", high = h * 0.34, yaw = 0.15, sink = 0.2, set = 0.5 },
		{ 3.6, 0, 0, yaw = 0.42 },
		{ 9, 0, 0, yaw = 0.42 },
	}, 0, 0.5)
	-- Припала и так идёт: лопатки ходят, голова ниже загривка.
	e:act_("crouch", -0.3, 3.4, 1.1)
	e:act_("crouch", 1.6, 1, 0.5)
	local low = { neck = -0.12, tail = -0.35, ears = -0.2 }
	local keys = { { 0, { neck = -0.05, tail = -0.35, ears = -0.2, look = 0.35, flash = 1 } }, { 0.7, { neck = -0.08, tail = -0.35, ears = -0.2, look = 0.35, flash = 0.8 } }, { 1.1, low }, { 1.62, low } } :: { any }
	-- Топчется: таз из стороны в сторону, хвост хлещет следом.
	for i = 1, 5 do
		local side = if i % 2 == 0 then 1 else -1
		table.insert(keys, { 1.72 + i * 0.1, { roll = 0.07 * side, shift = 0.03 * side, whip = -0.7 * side, tail = 0.1, ears = 0.35, hinge = 1 } })
	end
	for _, one in {
		{ jump, { ears = -0.6, tail = 0.4 } },
		{ land + 0.12, { neck = -0.2, head = 0.15, ears = 0.2 } },
		{ 3.35, { neck = 0.1, look = -0.45, ears = 0.4, whip = 0.5 } },
		{ 3.62, { neck = 0.08, look = -0.62, tilt = 0.08, whip = -0.5, tail = 0.1 } },
		{ 4.2, { neck = 0.04, look = -0.62, tilt = 0.14, whip = 0.3, shut = 1 } }, -- медленно прищурилась
		{ 4.6, { look = -0.62, tilt = 0.14, whip = -0.4 } },
		{ 5.6, {} },
	} do
		table.insert(keys, one)
	end
	e:pose(keys)
	e:cue(0.02, function()
		e:puff_(V3(0, 0, 0), 6, 2.4, 12, c("5B4A9C"))
	end)
	e:cue(0.55, function()
		e:boom(0, "wild", 0.6)
	end)
	e:cue(1.8, function()
		e:boom(0, "tame", 0.55)
	end)
	e:cue(jump, function()
		e:puff_(V3(h * 0.05, 0, far + h * 0.3), 8, 2.6, 16)
		e:spray(V3(h * 0.05, 0, far + h * 0.3), V3(0, 0, 14), 5, 0.9)
		e:boom(0.4, "jump", 0.8)
		e.world.want = 0.45
	end)
	e:cue(land, function()
		e:slam(V3(0, 0, -h * 0.1), 0.85, "land")
		e.world.want = 0.97
	end)
	-- Подкрадывается бесшумно: до прыжка лапы не пылят и не стучат.
	local step, now = e.step_, 0
	function e.step_(self: any, at: Vector3, power: number)
		if now > jump then
			step(self, at, power)
		end
	end
	local eyes = e:glow(V3(0, 0, 0), teal, h * 0.7, 0)
	local rim = e:glow(V3(0, 0, 0), c("8FC4FF"), h * 1.3, 0) -- контровой свет: чёрная спина и голова отделены от тёмного леса
	return function(t: number, dt: number): ...any
		local at, mood, speed = play(t, dt)
		now = t
		eyes.Parent.CFrame = e.rig:node("Head") * CF(0, 0, -h * 0.2)
		eyes.Brightness = 1.6 * hump(t, 0, 0.12, jump, land)
		rim.Parent.CFrame = e.stage * CF(at.X + h * 0.15, h * 0.98, at.Z + h * 0.36)
		rim.Brightness = 5 * (1 - 0.7 * soft(t, 1.1, 1.6)) * (1 - soft(t, jump, land))
		return at, mood, speed
	end
end }

-- Три головы не ладят. Боковые выглядывают из скорлупы и цапаются, средняя поднимается между ними, и обе смолкают. Потом все трое рычат разом.
E.toxic_hydra = { time = 5.1, bowl = true, hero = { turn = 0.3, high = 0.1, look = 0.38, see = 1.42 }, shots = {
	{ t = 0, turn = 0.2, high = 0.4, look = 0.24, see = 0.44, on = 0 },
	{ t = 1.05, turn = 0.05, high = 0.36, look = 0.26, see = 0.37, on = 0 },
	{ t = 1.6, turn = 0.08, high = 0.16, look = 0.28, see = 0.44, on = 0 },
	-- Чаша лопнула: камера падает к лапам, гидра растёт над ней.
	{ t = 2.05, turn = 0.3, high = 0.05, look = 0.42, see = 1.3, on = 0.5 },
	{ t = 2.75, turn = 0.25, high = 0.05, look = 0.45, see = 1.25 },
	-- Перебранка крупно.
	{ t = 2.95, turn = -0.12, high = 0.5, look = 0.68, see = 0.8, cut = true },
	{ t = 3.85, turn = 0.05, high = 0.46, look = 0.68, see = 0.78 },
	{ t = 3.9, turn = 0.2, high = 0.05, look = 0.46, see = 1.12, cut = true },
	{ t = 4.5, turn = 0.26, high = 0.06, look = 0.46, see = 1.24 },
}, play = function(e: any): Move
	local h, own = e.tall, puppet(e)
	local acid = c("A4FF38")
	local out, slam = 1.66, 2.62
	local cry = 4.05
	e.world.want, e.world.light = 0.34, 0.34
	behind(e)
	local deep = if e.egg then 1.7 else 0
	if not e.egg then
		bare(e, 1.7, {
			{ t = 0, turn = 0.25, high = 0.08, look = 0.5, see = 1.3, on = 0 },
			{ t = 1.05, turn = 0.05, high = 0.08, look = 0.5, see = 1.24, on = 0 },
			{ t = 1.6, turn = 0.08, high = 0.05, look = 0.44, see = 1.16, on = 0.3 },
		})
	end
	local play = e:path({
		{ 0, 0, 0.8, y = if e.egg then deep - 1.6 else 0, yaw = 0 },
		{ 0.4, 0, 0.8, y = deep, yaw = 0 },
		{ out - 0.2, 0, 0.8, y = deep, yaw = 0 },
		{ out + 0.1, 0, 0, y = 0, yaw = 0.05 },
		{ 2.9, 0, 0, yaw = 0.15 },
		{ 3.7, 0, 0, yaw = 0.3 },
		{ 9, 0, 0, yaw = 0.3 },
	}, if e.egg then out - 0.04 else -0.1, if e.egg then 2.3 else 0.6)
	e:act_("rear", out - 0.1, (slam - out + 0.1) / 0.79, 0.75, 1)
	local rear = slam
	local roar = e:act_("roar", cry - 0.42, 1.45, 1, -1)
	e:pose({ { 0, {} }, { 4.7, {} }, { 5.3, { look = -0.2 } }, { 6.4, { look = -0.15 } }, { 7.4, {} } })
	-- Головы порознь: { секунда, шея вверх, шея вбок, голова вверх, голова вбок, пасть }. L левая от зверя, R правая, A средняя. Вбок плюс: к левому плечу.
	local nap = if e.egg then 1.7 else -0.55 -- средняя спит: в чаше закинута за край, на земле свесилась вперёд
	local plan: { [string]: { any } } = {
		A = { { 0, nap, 0, -0.6, 0, 0 }, { 1.05, nap, 0, -0.6, 0, 0 }, { 1.4, 0.25, 0, 0.15, 0, -0.2 }, { 1.62, 0.1, 0, -0.25, 0, -0.5 }, { 2.4, 0, 0, 0, 0, 0 }, { 2.85, 0, 0, -0.1, 0, 0 },
			{ 3.1, 0, 0.12, -0.15, 0.45, 0 }, { 3.36, 0, -0.12, -0.15, -0.45, 0 }, { 3.6, 0.12, 0, 0.05, 0, 0 }, { 3.95, 0, 0, 0, 0, 0 }, { 4.15, -0.1, -0.1, -0.35, -0.05, 0 }, { 4.75, -0.1, -0.1, -0.3, -0.05, 0 }, { 5.3, 0, 0, 0, 0, 0 } },
		L = { { 0, -0.7, 0.1, 0, 0, 0 }, { 0.22, 0.1, 0.15, 0.1, 0.3, 0 }, { 0.62, 0.1, -0.05, 0.05, -0.7, 0 }, { 0.8, 0.2, 0.2, 0.2, -0.6, -0.6 }, { 0.92, -0.05, -0.4, -0.1, -0.5, 0.1 }, { 1.12, 0.1, 0.1, 0, -0.5, -0.4 }, { 1.45, -0.25, 0.35, -0.3, 0.1, 0 }, { 2.4, 0, 0, 0, 0, 0 },
			{ 2.9, 0.15, 0.1, 0.1, -0.5, -0.5 }, { 3.02, 0, -0.32, -0.1, -0.55, -0.7 }, { 3.2, 0.1, 0, 0, -0.55, -0.3 }, { 3.32, 0, -0.34, -0.1, -0.5, -0.7 }, { 3.5, 0, 0.05, 0, -0.3, 0 }, { 3.66, -0.12, 0.12, -0.1, 0.1, 0 }, { 3.95, 0, 0.1, 0, 0, 0 }, { 4.15, 0.1, 0.1, -0.1, -0.5, 0 }, { 4.75, 0.1, 0.1, -0.1, -0.5, 0 }, { 5.3, 0, 0.05, 0, -0.3, 0 }, { 5.8, 0, 0.05, 0, -0.3, 0 } },
		R = { { 0, -0.9, 0, 0, 0, 0 }, { 0.4, -0.7, 0, 0, 0, 0 }, { 0.62, 0.1, 0, 0.1, 0.6, 0 }, { 0.92, 0.15, -0.35, 0.2, 0.6, -0.5 }, { 1.06, -0.05, 0.4, -0.1, 0.5, 0.1 }, { 1.22, 0.1, -0.1, 0, 0.5, -0.4 }, { 1.45, -0.25, -0.35, -0.3, -0.1, 0 }, { 2.4, 0, 0, 0, 0, 0 },
			{ 2.95, 0.1, 0, 0, 0.5, 0 }, { 3.08, 0.2, -0.25, 0.15, 0.6, -0.6 }, { 3.22, 0, 0.32, -0.1, 0.55, -0.7 }, { 3.4, 0.15, -0.2, 0.1, 0.55, -0.4 }, { 3.55, 0, 0, 0, 0.2, 0 }, { 3.66, -0.12, -0.12, -0.1, -0.1, 0 }, { 3.95, 0, -0.1, 0, 0, 0 }, { 4.15, -0.1, -0.35, 0, 0.3, 0 }, { 4.75, -0.1, -0.35, 0, 0.3, 0 }, { 5.3, 0, -0.2, 0, 0.1, 0 }, { 5.8, 0, -0.2, 0, 0.1, 0 } },
	}
	local BONES = { A = { "NeckA", "NeckA2", "HeadA", "JawA" }, L = { "NeckBL", "NeckBL2", "HeadBL", "JawBL" }, R = { "NeckBR", "NeckBR2", "HeadBR", "JawBR" } }
	for _, at in { 0.92, 1.06, 3.02, 3.22 } do
		e:cue(at, function()
			e:boom(0.2, "crack", 1.25 + rnd() * 0.3)
		end)
	end
	e:cue(0.22, function()
		e:boom(0, "tame", 0.8)
	end)
	e:cue(1.34, function()
		e:boom(0.5, "roar", 1.25)
	end)
	e:cue(out, function()
		e:shatter()
		e:boom(1.2, "smash", 0.7)
		e:puff_(V3(0, 0, 0), 12, 4, 20)
	end)
	e:cue(rear, function()
		e:slam(V3(0, 0, -h * 0.25), 1.35, "crash")
		e.world.want = 0.5
	end)
	e:cue(roar - 0.02, function()
		e:boom(2, "roar", 0.62)
		e:boom(0, "zone", 0.7)
		e:gust(V3(0, 0, h * 0.2), 1)
		e:flash(acid)
		e.world.want = 1
	end)
	-- Яд капает с зубов, пока рычат: зелёные брызги летят к зрителю.
	for i = 0, 5 do
		e:cue(roar + i * 0.09, function()
			local from = bone(e, ({ "HeadA", "HeadBL", "HeadBR" })[i % 3 + 1])
			e:puff_(from + V3(0, -h * 0.04, -h * 0.12), 3, 1.4, 22, acid)
		end)
	end
	local glow = e:glow(V3(0, h * 0.6, -h * 0.3), acid, h * 1.1, 0)
	return function(t: number, dt: number): ...any
		for id, keys in plan do
			local i = 1
			while i < #keys - 1 and keys[i + 1][1] <= t do
				i += 1
			end
			local a, b = keys[i], keys[i + 1]
			local u = soft(t, a[1], b[1])
			local v = {}
			for k = 2, 6 do
				v[k] = a[k] + (b[k] - a[k]) * u
			end
			local names = BONES[id]
			own.bend[names[1] ] = A(v[2] * 0.6, v[3] * 0.6, 0)
			own.bend[names[2] ] = A(v[2] * 0.6, v[3] * 0.6, 0)
			own.bend[names[3] ] = A(v[4], v[5], 0)
			own.bend[names[4] ] = A(v[6], 0, 0)
		end
		glow.Brightness = 0.7 * hump(t, 0.05, 0.3, 1.5, 1.9) + 2.6 * hump(t, roar - 0.1, roar + 0.05, roar + 0.7, roar + 1.3)
		return play(t, dt)
	end
end }

-- Вылезла с мятыми крыльями, дрожит, греется. Расправила, и на них четыре глаза-луны во весь экран. Вспорхнула неловко, как пушинка.
E.moon_moth = { time = 3.2, bowl = true, hero = { turn = 0.16, high = 0.4, look = 0.63, see = 1.68 }, shots = {
	{ t = 0, turn = 0.3, high = 0.62, look = 0.42, see = 0.82, on = 0 },
	{ t = 0.95, turn = 0.05, high = 0.44, look = 0.5, see = 0.66, on = 0 },
	{ t = 1.3, turn = 0, high = 0.42, look = 0.75, see = 1.42, on = 0 },
	{ t = 1.8, turn = -0.04, high = 0.42, look = 0.78, see = 1.42, on = 0 },
	{ t = 2.2, turn = 0.04, high = 0.36, look = 0.68, see = 1.74, on = 0.7 },
	{ t = 2.7, turn = 0.1, high = 0.36, look = 0.56, see = 1.55, on = 0.9 },
}, play = function(e: any): Move
	local h, own = e.tall, puppet(e)
	local open, fly = 1.14, 1.86
	local rim = if e.egg then 2.4 else 0.6
	if not e.egg then
		bare(e, 1.5, {
			{ t = 0, turn = 0.3, high = 0.4, look = 0.54, see = 1.35, on = 0 },
			{ t = 0.95, turn = 0.05, high = 0.36, look = 0.58, see = 1.25, on = 0 },
			{ t = 1.3, turn = 0, high = 0.36, look = 0.6, see = 1.42, on = 0 },
		})
	end
	local mint, moon = c("BFFFF0"), c("F6E9A8")
	local play = e:path({
		{ 0, 0, 0, y = if e.egg then rim - 3 else 0, yaw = 0.35 },
		{ 0.34, 0, 0, how = "fly", y = if e.egg then rim - 0.9 else 0, yaw = 0.25 },
		{ 0.56, 0, 0, how = "fly", y = rim - 0.2, yaw = 0.05 },
		{ 1.05, 0, 0, how = "fly", y = rim - 0.2, yaw = 0 },
		{ fly - 0.1, 0, 0, how = "fly", y = rim, yaw = 0 },
		{ fly + 0.02, 0, 0, how = "fly", y = rim - 0.5, yaw = 0 },
		-- Порхнула вбок, провалилась, поймала воздух, села на него.
		{ 2.18, h * 0.34, 0, how = "fly", y = h * 0.4, yaw = -0.45 },
		{ 2.5, -h * 0.26, 0, how = "fly", y = h * 0.14, yaw = 0.6 },
		{ 2.8, h * 0.06, 0, how = "fly", y = h * 0.2, yaw = 0.1 },
		{ 3.3, 0, 0, how = "fly", y = 0, yaw = 0.3 },
		{ 9, 0, 0, how = "fly", y = 0, yaw = 0.3 },
	}, if e.egg then open - 0.06 else -0.1, if e.egg then open + 0.3 else 0.6)
	e:pose({
		{ 0, { head = -0.3 } }, { 0.5, { head = 0.1 } }, { 0.72, { look = 0.4 } }, { 0.9, { look = -0.3 } },
		{ open - 0.06, { head = -0.35, pitch = -0.1 } }, -- собралась
		{ open + 0.16, { head = 0.15, pitch = 0.18 } }, -- распахнула
		{ open + 0.5, { head = 0.05, pitch = 0.12 } },
		{ fly - 0.05, { pitch = -0.05 } }, { fly + 0.1, { pitch = 0.1 } }, { fly + 0.26, {} },
		{ 3.2, {} }, { 3.6, { tilt = 0.25, look = 0.15 } }, { 4.4, { tilt = 0.2, look = 0.1 } }, { 5, {} },
	})
	-- Крылья: { секунда, вверх, сложены }.
	local plan = {
		{ 0, -0.5, 1.3 }, { 0.5, -0.45, 1.3 }, { 0.94, -0.45, 1.3 }, { open - 0.04, 0.3, 1.5 },
		{ open + 0.13, -0.28, -0.45 }, { open + 0.27, 0.12, -0.28 }, { open + 0.42, 0.02, -0.33 }, { fly - 0.2, 0.08, -0.3 }, -- хлоп и качнулись
		{ fly - 0.03, 0.72, 0 }, { fly + 0.12, -0.8, 0 }, { fly + 0.26, 0, 0 }, { 9, 0, 0 },
	}
	-- Пыльца на раскрытии сыплется с крыльев.
	e:cue(open + 0.08, function()
		e:boom(0.5, "egg", 1.35)
		e:boom(0, "zone", 1.6)
		e:gust(V3(0, 0, 0), 0.45)
		for side = -1, 1, 2 do
			e:puff_(V3(side * h * 0.5, rim + h * 0.5, 0.6), 7, 1, 7, if side < 0 then mint else moon)
		end
	end)
	for i = 0, 2 do
		e:cue(0.6 + i * 0.16, function()
			e:boom(0, "near", 1.7 + i * 0.12)
		end)
	end
	e:cue(fly, function()
		e:shatter()
		e:boom(0.4, "jump", 1.4)
		e:puff_(V3(0, 0, 0), 7, 2.2, 13)
	end)
	return function(t: number, dt: number): ...any
		local at, mood, speed = play(t, dt)
		-- Мятые: концы крыльев подвёрнуты, мелкая дрожь. В полёте частые взмахи, под конец редкие и ровные.
		local curl = 1 - soft(t, open, open + 0.2)
		local shiver = 0.13 * sin(t * 88) * hump(t, 0.55, 0.75, open - 0.1, open)
		local flap = 0.75 * sin((t - fly) * 27) * hump(t, fly + 0.1, fly + 0.2, 2.7, 3.3)
		local i = 1
		while i < #plan - 1 and plan[i + 1][1] <= t do
			i += 1
		end
		local u = soft(t, plan[i][1], plan[i + 1][1])
		local up, fold = plan[i][2] + (plan[i + 1][2] - plan[i][2]) * u, plan[i][3] + (plan[i + 1][3] - plan[i][3]) * u
		local mine = 1 - soft(t, 2.7, 3.4) -- дальше машет сама
		for side = -1, 1, 2 do
			local tail = if side < 0 then "L" else "R"
			for _, row in { "F", "H" } do
				local one = "Wing" .. row .. tail .. "1"
				own.hold[one] = mine
				own.bend[one] = A(0.12 * fold, -side * 0.75 * fold, side * (up - 0.12 * fold + shiver + flap * (if row == "F" then 1 else 0.7)))
			end
			local tip = "WingF" .. tail .. "2"
			own.hold[tip] = mine
			own.bend[tip] = A(0.08 * fold, -side * 0.5 * fold, side * (0.7 * up - 0.12 * fold)) * A(0, -side * 0.9 * curl, side * -0.8 * curl)
		end
		own.spin = CF(0, h * 0.4, 0) * A(0, 0, 0.3 * sin((t - fly) * 9) * hump(t, fly + 0.1, 2.2, 2.6, 3.1)) * CF(0, -h * 0.4, 0)
		return at, mood, speed
	end
end }

-- Креветка плавает задом наперёд: щелчок хвостом, и её уносит спиной вперёд. Остановилась, вытаращила глаза на стебельках и щупает экран хоботами.
E.star_anomalocaris = { time = 3.85, hero = { turn = 0.2, high = 0.5, look = 0.62, see = 1.62 }, shots = {
	{ t = 0, turn = 0.1, high = 0.4, look = 0.6, see = 1.7, on = 0.9 },
	{ t = 0.6, turn = 0, high = 0.5, look = 0.55, see = 1.7, on = 0.8 },
	{ t = 1.65, turn = -0.1, high = 0.6, look = 0.62, see = 1.65, on = 0.8 },
	{ t = 2.3, turn = 0, high = 0.72, look = 0.62, see = 1.5, on = 0.6 },
	{ t = 2.8, turn = 0.04, high = 0.74, look = 0.68, see = 1.42, on = 0.6 },
	{ t = 3.25, turn = 0.14, high = 0.6, look = 0.58, see = 1.6 },
}, play = function(e: any): Move
	local h, own = e.tall, puppet(e)
	aside(e, -1)
	local one, two = 0.02, 0.96 -- щелчки хвостом
	local touch = 2.61
	local play = e:path({
		{ 0, 0, 0, y = 0.4, yaw = 0.9 },
		{ 0.32, h * 0.85, h * 0.3, how = "fly", y = h * 0.42, yaw = 1.15 },
		{ two, h * 1, h * 0.4, how = "fly", y = h * 0.42, yaw = -0.7 },
		{ 1.35, h * 0.05, h * 1.15, how = "fly", y = h * 0.34, yaw = -0.95 },
		{ 1.7, -h * 0.3, h * 1.15, how = "fly", y = h * 0.24, yaw = -0.5 },
		{ 2.45, 0, 0, how = "fly", y = h * 0.02, yaw = 0 },
		{ 2.95, 0, -h * 0.1, how = "fly", y = -h * 0.02, yaw = 0 },
		{ 3.2, 0, h * 0.12, how = "fly", y = h * 0.06, yaw = 0.1 },
		{ 3.85, 0, 0, how = "fly", y = -h * 0.02, yaw = 0.5 },
		{ 9, 0, 0, how = "fly", y = -h * 0.02, yaw = 0.5 },
	}, 0, 0.5)
	for _, at in { one, two } do
		e:cue(at + 0.02, function()
			e:boom(0.6, "jump", 1.7)
			local p = e.here
			e:puff_(p + V3(0, h * 0.3, 0), 7, 1.7, 18, c("9FE4FF"))
			e:gust(p, 0.4)
		end)
	end
	for i, at in { touch, touch + 0.2, touch + 0.34 } do
		e:cue(at, function()
			e:boom(0.12, "click", 0.7 + i * 0.12)
		end)
	end
	e:cue(3.03, function()
		e:boom(0.2, "tame", 1.5)
	end)
	return function(t: number, dt: number): ...any
		local at, mood, speed = play(t, dt)
		-- Щелчок: хвост поджался под брюхо и распрямился, тело откинуло.
		local function flick(when: number): number
			return hump(t, when - 0.14, when - 0.01, when + 0.02, when + 0.3)
		end
		local snap = flick(one) + flick(two)
		local glide = hump(t, one, one + 0.12, 0.5, 0.8) + hump(t, two, two + 0.12, 1.5, 1.85)
		local feel = hump(t, 2, touch - 0.08, 2.97, 3.15)
		-- Разворот тяжёлый: голова уже повернула, хвост ещё идёт прежним ходом и догоняет по суставам.
		for i, name in { "Spine1", "Spine2", "Tail" } do
			local late = soft(t, 0.32, two) - soft(t - 0.07 * i, 0.32, two)
			own.bend[name] = A(-0.75 * snap - 0.28 * glide, 0.9 * late, 0)
		end
		for side = -1, 1, 2 do
			local tail = if side < 0 then "L" else "R"
			local tap = 0.16 * sin((t - touch) * 19 + side) * hump(t, touch - 0.1, touch, 2.85, 3)
			local straight = 0.55 * glide + 0.4 * feel
			own.bend["Arm" .. tail .. "1"] = A(0.35 * straight + tap, side * -0.35 * feel, 0)
			own.bend["Arm" .. tail .. "2"] = A(straight + tap, 0, 0)
			own.bend["Arm" .. tail .. "3"] = A(straight, 0, 0)
			-- Глаза на стебельках смотрят каждый в свою сторону, потом оба в экран.
			local own_ = hump(t, 1.45, 1.65, 2.25, 2.45) + 0.6 * hump(t, 3.2, 3.35, 3.65, 3.95)
			own.bend["Eye" .. tail] = A(0.5 * own_ * sin(t * 9 + side), side * (0.5 * own_ * sin(t * 6 + side * 1.4) + 0.95 * feel), 0)
		end
		local lie = -0.62 * glide - 0.04 * feel - 0.12
		own.spin = CF(0, h * 0.45, 0) * A(lie, 0, 0.35 * glide * sin(t * 8)) * CF(0, -h * 0.45, 0)
		return at, mood, speed
	end
end }

-- Взмыла из скорлупы тяжёлыми взмахами, прошла за помостом на вираже мордой к зрителю и садится как большая птица: крылья парусом, лапы вперёд, пробежка. Укрылась крыльями и выросла из них: шея до неба, крылья настежь.
E.nebula_quetzal = { time = 4.1, hero = { turn = 0.4, high = 0.08, look = 0.4, see = 1.4, side = 0.04 }, shots = {
	{ t = 0, turn = 0.1, high = 0.36, look = 0.56, see = 1.5, on = 1 },
	{ t = 0.45, turn = 0.05, high = 0.42, look = 0.44, see = 1.2, on = 0.96 },
	{ t = 1.3, turn = -0.05, high = 0.36, look = 0.42, see = 1.1, on = 0.94 },
	{ t = 2, turn = 0.05, high = 0.1, look = 0.47, see = 1.3, on = 0.9 },
	{ t = 2.55, turn = 0.2, high = 0.05, look = 0.5, see = 1.3 },
	-- Шея растёт вверх, камера ползёт за ней от лап к гребню.
	{ t = 3.1, turn = 0.3, high = 0.05, look = 0.52, see = 1.14 },
}, play = function(e: any): Move
	local h, own = e.tall, puppet(e)
	local low, down = 1.72, 2.12
	aside(e, -1)
	local play = e:path({
		{ 0, 0, 0, y = 0.4, yaw = -0.3 },
		{ 0.42, h * 0.32, h * 0.4, how = "fly", y = h * 0.18, yaw = -0.15 },
		{ 0.85, h * 0.5, h * 0.9, how = "fly", y = h * 0.26, yaw = 0.3 },
		{ 1.3, -h * 0.02, h * 1.0, how = "fly", y = h * 0.24, yaw = 0.7 },
		{ low, -h * 0.42, h * 0.72, how = "fly", y = h * 0.16, yaw = 0.35 },
		{ down, -h * 0.24, h * 0.32, how = "fly", y = 0, yaw = 0.05 },
		{ 2.62, 0, 0, yaw = 0.2 },
		{ 3.4, 0, 0, yaw = 0.43 },
		{ 9, 0, 0, yaw = 0.43 },
	}, 0, 0.5)
	local fly = { spread = 1, fold = -0.2, beat = -0.4, neck = 0.05, head = 0.3, tail = 0.3, B = { 0.35, 0.9, 0.6 } }
	e:pose({
		{ 0, { spread = 1, beat = 0.5, neck = -0.1, head = 0.2, B = { 0.3, 0.3, 0 } } }, { 0.3, fly }, { 1.4, fly },
		{ low + 0.1, { spread = 1, fold = -0.35, beat = -0.55, neck = 0.1, head = -0.2, tail = -0.4, jaw = -0.4, B = { 0.3, -0.6, 0.5 } } }, -- парус: лапы вперёд
		{ down - 0.04, { spread = 1, fold = -0.3, beat = -0.6, neck = -0.1, head = 0, tail = -0.3, B = { 0.1, -0.35, 0.3 } } },
		{ down + 0.1, { spread = 1, fold = -0.2, beat = -0.1, lift = -0.05, neck = -0.35, head = 0.3, tail = 0.3 } }, -- осела на лапы
		{ 2.62, { spread = 0.4, beat = 0.3, neck = -0.25, head = 0.1 } },
		{ 2.95, { fold = 0.2, beat = 0.55, neck = -0.6, head = -0.15, lift = -0.04, shut = 1 } }, -- укрылась крыльями
		{ 3.45, { neck = 0.16, head = -0.1, fold = -0.35, lift = 0.02, spread = 1, beat = -0.6, jaw = -0.5 } }, -- выросла и распахнулась
		{ 4.1, { neck = 0.12, head = -0.12, fold = -0.3, spread = 1, beat = -0.45, look = -0.3 } }, { 5, { neck = 0.06, head = -0.05, spread = 0.6, beat = -0.25, look = -0.4, tilt = 0.12 } }, { 6.2, {} },
	})
	local pink = c("FF9AF6")
	for i, at in { 0.04, 0.36, 0.68 } do
		e:cue(at, function()
			e:boom(0.7 - i * 0.12, "ride", 0.62 + i * 0.05)
			e:gust(V3(0, 0, 0), 0.8 - i * 0.15)
			if i == 1 then
				e:puff_(V3(0, 0, 0), 12, 3.4, 26)
			end
		end)
	end
	for _, at in { low + 0.06, low + 0.26 } do
		e:cue(at, function()
			local p = e.here
			e:puff_(V3(p.X, 0, p.Z), 8, 3, 24)
			e:gust(p, 0.7)
			e:boom(0.4, "ride", 0.7)
		end)
	end
	e:cue(down, function()
		e:slam(e.here, 0.8, "land")
	end)
	e:cue(3.3, function()
		e:gust(V3(0, 0, h * 0.2), 0.7)
		e:boom(0.6, "wild", 0.85)
		e:puff_(V3(0, h * 0.5, h * 0.1), 8, 1.4, 12, pink)
	end)
	return function(t: number, dt: number): ...any
		local at, mood, speed = play(t, dt)
		-- В полёте тело ложится, крылья гребут широко: вниз резко, вверх медленнее. На посадке встаёт торчком и тормозит частыми взмахами.
		local air = hump(t, 0.08, 0.35, low - 0.2, low + 0.12)
		local sail = hump(t, low - 0.1, low + 0.12, down, down + 0.25)
		local w = (t - 0.04) / 0.36 * TAU
		local flap = 0.75 * sin(w + 0.4 * sin(w)) * soft(t, 0, 0.1) * (1 - soft(t, low - 0.3, low)) + 0.4 * sin(t * 31) * sail
		for side = -1, 1, 2 do
			local tail = if side < 0 then "L" else "R"
			own.bend["Wing" .. tail .. "1"] = A(0, 0, side * flap)
			own.bend["Wing" .. tail .. "2"] = A(0, 0, side * 0.5 * flap)
		end
		local bank = 0.32 * hump(t, 0.3, 0.6, 0.8, 1.05) - 0.5 * hump(t, 0.95, 1.25, 1.5, 1.8)
		own.spin = CF(0, h * 0.4, 0) * A(-0.5 * air + 0.2 * sail, 0, bank) * CF(0, -h * 0.4, 0)
		return at, mood, speed
	end
end }

-- За левиафаном тянется звёздная пыль: сама встаёт с земли. Он проходит над камерой, закрывая небо, разворачивается и поёт. Песня кончилась, и пыль осыпается.
E.astral_leviathan = { time = 4.75, hero = { turn = 0.22, high = 0.2, look = 0.52, see = 1.62 }, shots = {
	{ t = 0, turn = 0.1, high = 0.14, look = 0.34, see = 1.0, on = 0.7 },
	{ t = 0.75, turn = -0.05, high = 0.08, look = 0.4, see = 1.15, on = 0.7 },
	-- Камера легла на помост и ждёт: он проходит над ней брюхом.
	{ t = 1.45, turn = 0, high = 0.05, look = 0.36, see = 1.3, on = 0, fov = 50 },
	{ t = 1.9, turn = 0, high = 0.05, look = 0.42, see = 1.3, on = 0, fov = 56 },
	{ t = 2.29, turn = 0, high = 0.05, look = 0.8, see = 1.3, on = 0, fov = 60 }, -- выше нельзя: видно край неба
	-- Брюхо закрыло кадр, и сразу он сам, уже с другой стороны.
	{ t = 2.31, turn = -0.1, high = 0.22, look = 0.46, see = 1.64, on = 0.75, cut = true },
	{ t = 3.2, turn = 0.05, high = 0.2, look = 0.52, see = 1.42 },
	{ t = 3.9, turn = 0.16, high = 0.16, look = 0.54, see = 1.34 },
}, play = function(e: any): Move
	local h, own = e.tall, puppet(e)
	aside(e, -1)
	local over = 2.3
	local play = e:path({
		{ 0, 0, 0, y = 0.2, yaw = -1.1 },
		{ 0.6, h * 0.35, h * 0.45, how = "fly", y = h * 0.14, yaw = -1.9 },
		{ 1.15, h * 0.3, h * 1.2, how = "fly", y = h * 0.24, yaw = -4.1 },
		{ 1.6, h * 0.08, h * 1.05, how = "fly", y = h * 0.22, yaw = -5.9 },
		{ over, h * 0.02, -h * 0.55, how = "fly", y = h * 0.27, yaw = -TAU },
		{ over + 0.01, h * 1, h * 1.1, how = "fly", y = h * 0.4, yaw = -7.3 },
		{ 3.13, -h * 0.08, h * 0.25, how = "fly", y = h * 0.02, yaw = -6.5 },
		{ 3.8, 0, 0, how = "fly", y = -h * 0.12, yaw = -5.95 },
		{ 9, 0, 0, how = "fly", y = -h * 0.12, yaw = -5.85 },
	}, 0, 1.3)
	local song = e:act_("howl", 3, 1.8, 0.8)
	local drop = 4.45
	-- Камера смотрит почти в зенит, а нарисованное небо кончается на высоте 153: чёрная крышка под самым его краем.
	local lid = e:box(V3(336, 1, 336), CF(0, 151, 0), c("010104"), true)
	lid.Transparency = 1
	-- Звёздная пыль: искры встают с помоста, пока он рядом, и осыпаются с последней нотой.
	local dust = {}
	for i = 1, 18 do
		local a, far = (i * 0.618 % 1 - 0.5) * 4.6, h * (0.42 + 0.05 * i)
		local size = h * (0.05 + 0.05 * (i % 4) / 3)
		dust[i] = { orb = e:orb(if i % 3 == 0 then "glow" else "star", if i % 2 == 0 then c("8AF4FF") else c("FFD9FF"), size), at = V3(sin(a) * far, 0, cos(a) * far), up = h * (0.14 + 0.5 * (i * 0.382 % 1)), size = size, i = i }
	end
	e:cue(0.05, function()
		e:boom(0.8, "zone", 0.55)
		e:puff_(V3(0, 0, 0), 9, 3, 8)
	end)
	-- Он подходит, и свет гаснет: небо чёрное, видно только его.
	e:cue(1.15, function()
		e.world.want = 0.1
	end)
	e:cue(1.4, function()
		e:boom(0, "roar", 0.42)
	end)
	e:cue(2.05, function()
		e:boom(1.2, "ride", 0.42)
		e:gust(V3(0, 0, h), 0.9)
	end)
	e:cue(over, function()
		e.world.want = 0.5
	end)
	e:cue(song - 0.05, function()
		e:boom(1.2, "roar", 0.4)
		e:boom(0, "zone", 0.75)
		e:gust(V3(0, 0, 0), 0.7)
		e.world.want = 1
	end)
	e:cue(drop + 0.1, function()
		e:boom(0.3, "zone", 1.5)
		e:gust(V3(0, 0, 0), 0.4)
	end)
	return function(t: number, dt: number): ...any
		local at, mood, speed = play(t, dt)
		lid.Transparency = if t < over + 0.02 then 1 - soft(t, 1.6, 2.02) else 1 -- темнеет вместе с небом, после склейки не нужна
		for _, s in dust do
			local i = s.i
			local rise = soft(t, 0.1 + i * 0.04, 1.4 + i * 0.05)
			local fall = soft(t, drop + i * 0.015, drop + 0.8 + i * 0.02)
			local turn = 0.35 * t -- медленно кружит вокруг него
			local spot = CFrame.Angles(0, turn * 0.4, 0) * s.at + V3(0, rise * s.up * (1 + 0.07 * sin(t * 1.7 + i)) * (1 - fall) + s.size, 0)
			e:put(s.orb, CF(if fall < 1 then spot else V3(0, -500, 0)))
			e:puff(s.orb, s.size * (0.75 + 0.35 * sin(t * 5 + i * 1.9)) * rise * (1 - 0.7 * fall))
		end
		-- Плывёт всем телом: хвост ходит вверх-вниз, плавники гребут следом. Медленно, потому что огромный.
		local w = t * 3.4
		for i, name in { "Tail", "Tail2", "Tail3" } do
			own.bend[name] = A(0.2 * sin(w - i * 0.8), 0, 0)
		end
		for side = -1, 1, 2 do
			local tail = if side < 0 then "L" else "R"
			for i, row in { "A", "B", "C" } do
				own.bend["Fin" .. row .. tail .. "1"] = A(0, 0, side * 0.3 * sin(w - i * 0.7))
			end
		end
		local bank = 0.5 * hump(t, 0.6, 1, 1.2, 1.7) - 0.4 * hump(t, over, over + 0.05, 2.8, 3.5)
		local nose = -0.28 * hump(t, 1.2, 1.7, over - 0.05, over) - 0.42 * soft(t, over, over + 0.02) * (1 - 0.35 * soft(t, 4, 4.8))
		own.spin = CF(0, h * 0.45, 0) * A(nose, 0, bank) * CF(0, -h * 0.45, 0)
		return at, mood, speed
	end
end }

return E
