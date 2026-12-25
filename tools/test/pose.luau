-- Позы зверей: новый код против прежнего на одних и тех же входах, кость за костью, и цена шага. Нужно место, где рядом с Client лежит ClientOld (прежняя папка клиента).
-- Аргумент: часть списка «какая сколько». Печатает худшее расхождение по каждому случаю, время и мусор на шаг.
local RS = game:GetService("ReplicatedStorage")
local Scripts = game:GetService("StarterPlayer").StarterPlayerScripts
_G.TestEnv = _G.TestEnv or { player = { attrs = {}, GetAttribute = function() end }, players = {}, view = Vector2.new(1280, 720), gui = Instance.new("Folder") }
local part, parts = string.match("--ARG", "(%d+)%D(%d+)")
part, parts = tonumber(part) or 1, tonumber(parts) or 1
local PetData, Zones = require(RS.Shared.PetData), require(RS.Shared.Zones)
local SIDES = {}
for i, name in { "ClientOld", "Client" } do
	local f = Scripts:FindFirstChild(name) or Scripts.Client
	SIDES[i] = { Rig = require(f.Rig), Animator = require(f.Animator), Haul = require(f.Haul), Act = require(f.Act), Acting = require(f.Acting) }
end
local V3, CF, A, sin, clamp = Vector3.new, CFrame.new, CFrame.Angles, math.sin, math.clamp

-- Случай: сколько кадров и что подать на кадре n. Возвращает место, настроение, скорость.
local CASES = {}
-- Бег упряжки: повороты, прыжки, край дороги, сосед, ветер.
CASES.run = { 420, function(m, rig, n, t, st)
	local a, v = rig.anim, 20 + 160 * clamp(t / 3, 0, 1)
	st.d = (st.d or 0) + v / 60
	local x = 24 * sin(t * 1.3)
	a.near = 1
	a.road, a.face = if math.abs(x) > 18 then x else nil, 0.2 * sin(t * 2)
	local j = t % 2.2
	a.tau = if j > 0.9 and j < 1.9 then (j - 0.9) / 1 * 3 - 1 else nil
	a.up = if a.tau and a.tau > 0 and a.tau < 1 then 28 * a.tau * (1 - a.tau) else 0
	a.floor, a.vault = if a.up > 5 then 2 else 0, t % 4.4 > 2.2
	a.crouch = 0.4 * clamp(sin(t * 3), 0, 1)
	rig.gust = 0.2 * sin(t * 5)
	return CF(x, a.up, -st.d) * A(0, a.face, 0), if t % 5 > 4 then "panic" else "run", v
end }
CASES.moods = { 960, function(m, rig, n, t)
	local a = rig.anim
	a.side = 1
	a.awake = clamp(t - 11.4, 0, 1)
	local list = { { 5, "idle", 0 }, { 6, "run", 40 }, { 7, "trip", 60 }, { 8, "air", 60 }, { 9.5, "joy", 0 }, { 11, "sleep", 0 }, { 12.4, "sleep", 0 }, { 13.5, "roar", 0 }, { 14.5, "grab", 50 }, { 15.2, "roar", 50 }, { 99, "pin", 0 } }
	for _, x in list do if t < x[1] then return CF(3 * sin(t), if x[2] == "air" then 6 else 0, -t * x[3]), x[2], x[3] end end
	error("")
end }
CASES.haul = { 300, function(m, rig, n, t, st)
	local a = rig.anim
	local h = st.h
	if not h then h = m.Haul.new(0) st.h = h end
	a.haul = if t < 4.2 then h else nil
	if n % 22 == 5 then m.Haul.pull(h, 1, 2) end
	h.work = clamp(t - 1.5, 0, 1)
	h.v = 2 + 6 * h.work
	h.s += h.v / 60
	h.pound = if t > 3 and t < 4 then t - 3 else nil
	return CF(0, 0, -h.s), "idle", 0
end }
CASES.act = { 420, function(m, rig, n, t, st)
	local a = st.a
	if not a then
		a = m.Acting.new(CFrame.identity) st.a = a
		for i, name in { "crouch", "gather", "roar", "howl", "rear", "stomp", "shake", "flare", "whip", "look", "bow", "sneeze", "land", "curl" } do m.Acting.add(a, name, i * 0.45, 0.7, 1, if i % 2 == 0 then 1 else -1) end
		a.keys = { { 0, { lift = -0.1 } }, { 2, { lift = 0.05, FL = { 0.3, -0.2, 0.1 } } }, { 3, { yaw = 0.1, neck = 0.3 } }, { 5, {} } }
		a.raw = { Head = V3(0.1, 0.05, 0) }
		a.extra = { Tail = { 0.2, 0, 0.1 }, Head = { 0.05 } }
		st.p = m.Acting.path({ { 0, 0, 0, yaw = 0 }, { 1.5, 4, -8 }, { 3, -3, -14, how = "run" }, { 4, 0, -30, how = "leap", high = 5 }, { 5, 2, -34, how = "slide" }, { 6, 0, -34, yaw = 1.5 } })
	end
	a.t = t
	return m.Acting.follow(a, rig.anim, st.p(t))
end }
CASES.gate = { 300, function(m, rig, n, t, st)
	local p = st.p
	if not p then p = m.Act.new(rig.anim) st.p = p end
	local w = p.want
	w.brace, w.sit, w.no, w.look, w.bow = if t < 1 then 1 else 0, if t > 1 and t < 2 then 1 else 0, if t > 2 and t < 3 then 1 else 0, if t > 3 then 0.8 else 0, if t > 4 then 1 else 0
	if n == 40 then m.Act.hit(p) end
	return CF(0, 0, 5 * clamp(1 - t, 0, 1)), "idle", 0
end }
-- Хранитель: разгон, лапа, рёв, прыжок, бросок, рука, падение по общей походке.
CASES.guard = { 720, function(m, rig, n, t, st)
	local a, v = rig.anim, 10 + 200 * clamp(t / 4, 0, 1)
	local mood = if t < 5 then "run" elseif t < 6.5 then "grab" elseif t < 7.5 then "roar" elseif t < 8.4 then "air" elseif t < 10.5 then "pin" else "roar"
	if t > 8.4 then v = 0 end
	st.d = (st.d or 0) + v / 60
	local x = 30 * sin(t * 0.8)
	a.side, a.road, a.sunk = 1, x, 0.2 + 2.4 * clamp((math.abs(x) - 30) / 6, 0, 1)
	a.tau = if t > 7.5 and t < 8.4 then (t - 7.5) / 0.9 else nil
	a.up = if a.tau then 40 * a.tau * (1 - a.tau) else 0
	a.floor, a.vault = 0, false
	a.pin = if t > 9 then 0.4 else nil
	a.plain = if t > 11 then true else nil
	local at = CF(x, a.up - 0.2, -st.d)
	a.clasp = if t > 8.6 and t < 10.4 then { [1] = { at = at * CF(rig.size.X * 0.4, rig.height * 0.3, -rig.size.Z * 0.6), k = clamp((t - 8.6) * 3, 0, 1), fist = clamp((t - 9) * 4, 0, 1) } } else nil
	return at, mood, v
end }

local jobs = {}
for _, id in PetData.order do table.insert(jobs, { id = id, look = id, tall = 9, cases = { "run", "moods", "haul", "act", "gate" } }) end
for _, z in Zones.list do table.insert(jobs, { id = z.guard, look = z.guard, tall = z.guardSize, cases = { "guard" }, hunter = true }) end
local function play(m, job, name)
	local case = CASES[name]
	math.randomseed(77)
	local rig = m.Rig.new(job.id, m.Rig.heightFor(job.id, job.tall), nil, "normal", job.look)
	if job.hunter then rig.anim.hunter = true end
	local steps, st, spent, junk, count = {}, {}, 0, 0, 0
	rig.anim.onStep = function(at, k) table.insert(steps, at) end
	local out = table.create(case[1])
	for n = 1, case[1] do
		local dt = if n % 37 == 0 then 1 / 28 else 1 / 60
		local at, mood, speed = case[2](m, rig, n, n / 60, st)
		local g, c = gcinfo(), os.clock()
		m.Animator.step(rig, dt, at, mood, speed)
		c = os.clock() - c
		g = gcinfo() - g
		spent += c
		if g >= 0 then junk += g count += 1 end
		local row = table.create(#rig.nodes * 2)
		for i, node in rig.nodes do row[i * 2 - 1], row[i * 2] = rig:node(node.name), if node.bone then node.bone.Transform else CFrame.identity end
		out[n] = row
	end
	table.clear(m.Rig.moveParts) table.clear(m.Rig.moveFrames)
	local names = {} for i, node in rig.nodes do names[i] = node.name end
	rig:destroy()
	return { out = out, steps = steps, us = spent / case[1] * 1e6, kb = junk / math.max(1, count), names = names }
end
local function far(p, q) return math.max((p.Position - q.Position).Magnitude, (p.RightVector - q.RightVector).Magnitude, (p.UpVector - q.UpVector).Magnitude) end
local sum = {}
for index, job in jobs do
	if index % parts ~= part - 1 then continue end
	for _, name in job.cases do
		local one, two = play(SIDES[1], job, name), play(SIDES[2], job, name)
		local worst, where, first = 0, "", nil
		for n, row in one.out do
			for i, p in row do
				local d = far(p, two.out[n][i])
				if d ~= d then d = 1e9 end
				if d > worst then worst, where = d, `{two.names[(i + 1) // 2]}{if i % 2 == 0 then "/T" else ""} кадр {n}` end
				if d > 1e-3 and not first then first = `{two.names[(i + 1) // 2]} кадр {n}` end
			end
		end
		local s = sum[name] or { 0, 0, 0, 0, 0, 0 } sum[name] = s
		s[1] += 1 s[2] += one.us s[3] += two.us s[4] += one.kb s[5] += two.kb s[6] = math.max(s[6], worst)
		if worst > 1e-3 or #one.steps ~= #two.steps then print(string.format("РАЗНИЦА %s %s: %.5f %s, первая: %s, шагов %d/%d", job.id, name, worst, where, tostring(first), #one.steps, #two.steps)) end
		task.wait()
	end
end
for name, s in sum do print(string.format("%-6s случаев %2d: мкс на шаг %6.1f -> %6.1f, мусор КБ %5.2f -> %5.2f, худшее расхождение %.6f", name, s[1], s[2] / s[1], s[3] / s[1], s[4] / s[1], s[5] / s[1], s[6])) end
return "готово"
