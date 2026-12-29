-- Пути зверей по двору (src/shared/Walk.luau): случайные дворы до 80 вещей, правки на ходу, запись и чтение плана.
-- bash out/lt.sh walk. С номером двора в конце (luau ... -a 17) печатает подробно один.
local Decor, Walk, Yard = require("Decor"), require("Walk"), require("Yard")
local ONE = tonumber((...))
local RUNS, LONG = if ONE then ONE else tonumber((select(2, ...))) or 240, 150
local pi = math.pi

local by = { chief = {}, guard = {}, imp = {} }
local names = {} for s in Walk.SIZE do table.insert(names, s) end table.sort(names)
for _, s in names do table.insert(by[Yard.ROLE[s]], s) end
local SETS = { { "frost_jerboa", "snow_markhor", "moss_shoebill" }, { "lava_babirusa", "storm_wolf", "frost_mammoth" }, { "star_anomalocaris", "celestial_qilin", "void_tarasque" }, { "sand_moloch", "astral_leviathan", "yeti_king" } }
local function put(list, id, cx, cz, r) local t = { id = id, cx = cx, cz = cz, r = r or 0 } if #list < 80 and Decor.items[id] and Decor.free(list, t) then table.insert(list, t) return true end return false end
local function some(list, r, want, tries) local n = 0 for _ = 1, tries do if n < want and put(list, Decor.order[r(#Decor.order)], r(18) - 1, r(28) - 1, r(4) - 1) then n += 1 end end end
local GEN = {
	{ "готовый 1", function(l) for _, t in Decor.START[1] do put(l, t.id, t.cx, t.cz, t.r) end end },
	{ "готовый 2", function(l) for _, t in Decor.START[2] do put(l, t.id, t.cx, t.cz, t.r) end end },
	{ "готовый 3", function(l) for _, t in Decor.START[3] do put(l, t.id, t.cx, t.cz, t.r) end end },
	{ "редко, 12", function(l, r) some(l, r, 12, 60) end },
	{ "обычно, 25", function(l, r) some(l, r, 25, 200) end },
	{ "густо, 45", function(l, r) some(l, r, 45, 900) end },
	{ "битком, 80", function(l, r) some(l, r, 80, 4000) end },
	{ "стены с проходом", function(l, r) for cz = 4, 22, 5 do local hole = r(6) - 1 for i = 0, 5 do if i ~= hole then put(l, "fence", i * 3, cz) end end end some(l, r, 10, 60) end },
	{ "глухие стены", function(l, r) for cz = 5, 21, 8 do for i = 0, 5 do put(l, "fence", i * 3, cz) end end some(l, r, 8, 60) end },
	{ "лабиринт", function(l, r) for cz = 3, 23, 3 do for i = 0, 5 do if r(100) < 55 then put(l, if r(3) == 1 then "gong" else "fence", i * 3, cz) end if r(100) < 40 then put(l, "fence", i * 3, cz + 1, 1) end end end end },
	{ "загон", function(l, r) for i = 0, 3 do put(l, "fence", 3 + i * 3, 6) put(l, "fence", 3 + i * 3, 19) put(l, "fence", 2, 7 + i * 3, 1) put(l, "fence", 15, 7 + i * 3, 1) end some(l, r, 14, 90) end },
	{ "сетка столбов", function(l, r) local g = 1 + r(2) for cx = 0, 17, g + 1 do for cz = 2, 27, g + 1 do put(l, "post", cx, cz) l[#l].id = l[#l].id end end end },
}
local tot = { through = 0, deep = 0, meet = 0, pets = 0, still = 0, frames = 0, few = 0, windows = 0, edits = 0, late = 0, text = 0, differ = 0, tele = 0, out = 0, met = 0, meetings = 0, gone = 0, calls = 0, called = 0, guests = 0, home = 0, slow = 0 }
local kinds, cost, worst, stat = {}, {}, { v = 0, a = 0, w = 0, aw = 0 }, {}
local A = {} -- все ускорения и повороты по видам движения
local function note(name, v) local t = A[name] or {} A[name] = t table.insert(t, v) end
local FEW = {} -- вид -> окон с меньше чем двумя вещами, всего
local clockAll = os.clock()

for run = if ONE then ONE else 1, RUNS do
	local r = Walk.rng(run * 7919)
	local gi = (run - 1) % #GEN + 1
	local g = kinds[gi] or { runs = 0, items = 0, still = 0, pets = 0, went = 0, wait = 0, leaps = 0, out = 0 } kinds[gi] = g
	local list = {}
	GEN[gi][2](list, r)
	list = Decor.unpack(Decor.pack(list))
	local who = SETS[(run - 1) // #GEN % 6 + 1] or { by.imp[r(#by.imp)], by.chief[r(#by.chief)], by.guard[r(#by.guard)] }
	local ones = {} for _, s in who do table.insert(ones, { role = Yard.ROLE[s], s = s, m = "normal" }) end
	table.sort(ones, function(p, q) return Walk.body(p.s).R > Walk.body(q.s).R end)
	local base = 1.79e9 + run * 1000.37
	local spent, peak = 0, 0
	local since = 0 -- с прошлой передышки: дольше этого куска кадр сервера не бывает
	local function piece(name) local c = os.clock() note("кусок " .. name .. ", мс", (c - since) * 1000) since = os.clock() end
	Walk.rest = function(name) piece(name or "?") end
	local NAME = { [Walk.new] = "new", [Walk.add] = "add", [Walk.step] = "step", [Walk.write] = "write", [Walk.read] = "read", [Walk.guest] = "guest", [Walk.edit] = "edit", [Walk.call] = "call" }
	local function timed(f, ...) local c = os.clock() since = c local x = f(...) piece(NAME[f] or "?") c = os.clock() - c spent += c peak = math.max(peak, c) return x end
	local S = timed(Walk.new, list, run * 31, base)
	g.runs += 1 g.items += #list
	for _, one in ones do if not timed(Walk.add, S, one) then tot.out += 1 g.out += 1 end end
	local landed = {} -- вещь -> с какой секунды она на снегу
	for _, t in list do landed[t] = 0 end
	local edits = ((run - 1) // #GEN + run) % 2 == 0
	local tracks, text, extend, nextEdit, build, guestAt = nil, nil, base, base + 12 + r() * 5, nil, base + 20
	local was, seen = {}, {}
	local was0, names3 = { tot.through, tot.meet, tot.tele }, {} for _, o in ones do table.insert(names3, o.s) end
	local field = { boxes = Walk.boxes(list) }
	local function publish(now)
		text = timed(Walk.write, S.pets, now)
		tot.text = math.max(tot.text, #text)
		tracks = timed(Walk.read, text)
	end
	local flips = 0 -- когда ещё одна вещь ляжет на снег
	local function solid(now) local on = {} flips = math.huge for t, at in landed do if at <= now then table.insert(on, t) else flips = math.min(flips, at) end end field = { boxes = Walk.boxes(on) } end
	local T = base
	while T < base + LONG do
		if T >= extend or edits and T >= nextEdit or T >= guestAt then Walk.trim(S, T) end
		if T >= extend then
			local n = 0
			while timed(Walk.step, S, T + 55) do n += 1 end
			extend = T + 25
			publish(T)
		end
		if T >= guestAt then
			guestAt = T + 60
			local s = names[r(#names)]
			if timed(Walk.guest, S, { s = s, m = "normal" }, 1, 0.8 + r() * 0.5, T) then tot.guests += 1 while timed(Walk.step, S, T + 55) do end publish(T) extend = T + 25 end
		end
		if edits and T >= nextEdit then
			nextEdit = T + 7 + r() * 6
			tot.edits += 1
			local new = table.clone(list)
			local op = r(3)
			local fresh = nil
			if op ~= 1 and #new > 0 then table.remove(new, r(#new)) end
			if op ~= 2 then
				local a = S.pets[r(#S.pets)]
				for _ = 1, 30 do
					local t
					if a and r(2) == 1 then local x, z = Walk.place(a, T) t = Decor.snap(Decor.order[r(#Decor.order)], r(4) - 1, x + r(5) - 3, z + r(5) - 3) else t = { id = Decor.order[r(#Decor.order)], cx = r(18) - 1, cz = r(28) - 1, r = r(4) - 1 } end
					if #new < 80 and Decor.free(new, t) then table.insert(new, t) fresh = t break end
				end
			end
			local before = {} for i, a in S.pets do before[a] = { Walk.place(a, T) } end
			local c0 = spent
			local changed = timed(Walk.edit, S, new, T)
			while timed(Walk.step, S, T + 55) do end
			tot.slow = math.max(tot.slow, spent - c0)
			for a, p in before do local x, z, w = Walk.place(a, T) if table.find(S.pets, a) and ((x - p[1]) ^ 2 + (z - p[2]) ^ 2 > 1e-3 or math.abs(Walk.wrap(w - p[3])) > 1e-2) then tot.tele += 1 end end
			publish(T)
			extend = T + 25
			for t in landed do if not table.find(new, t) then landed[t] = nil end end
			if fresh then local at = Walk.free(tracks, fresh, T) landed[fresh] = at tot.late = math.max(tot.late, at - T) build = { t = fresh, at = T + 2 } end
			list = new
			solid(T)
		end
		if build and T >= build.at then
			local t = build.t build = nil
			if table.find(list, t) and #S.pets > 0 then
				tot.calls += 1
				timed(Walk.call, S, t, T)
				while timed(Walk.step, S, T + 55) do end
				publish(T)
				local hit = false
				for _, a in S.pets do for _, act in a.acts do if act.cx == t.cx and act.cz == t.cz and act.b > T then note("к новой вещи, с", act.a - T) if act.a < T + 6 then tot.called += 1 end hit = true break end end end if ONE and not hit then print("не пришёл", t.id, T - base) end
			end
		end
		if T >= flips then solid(T) end
		-- кадр: что видит экран
		for i, k in tracks do
			if not Walk.here(k, T) then was[k.role] = nil continue end
			local x, z, w, y, tau, leg = Walk.place(k, T)
			local b = k.body
			local mine = nil for _, a in S.pets do if a.role == k.role then mine = a end end
			if mine and mine.s == k.s then local x2, z2 = Walk.place(mine, T) tot.differ = math.max(tot.differ, math.abs(x - x2) + math.abs(z - z2)) end
			tot.frames += 1
			if z < 96 then
				for _, o in field.boxes do
					if y < o.h and math.abs(x - o.x) < o.hx + b.R and math.abs(z - o.z) < o.hz + b.R then
						for _, d in b.discs do
							local px, pz = x + math.sin(w) * d[1], z + math.cos(w) * d[1]
							local a, c = math.abs(px - o.x) - o.hx, math.abs(pz - o.z) - o.hz
							local f = if a > 0 and c > 0 then math.sqrt(a * a + c * c) else math.max(a, c)
							if f < d[2] - 0.02 then tot.through += 1 tot.deep = math.max(tot.deep, d[2] - f) if ONE then print("сквозь", T - base, k.s, o.t.id, d[2] - f, leg and leg.how, leg and leg.a - base, leg and leg.b - base, leg and leg.open, y) end break end
						end
					end
				end
			end
			for j = i + 1, #tracks do
				local o = tracks[j]
				if Walk.here(o, T) then
					local x2, z2, w2, y2 = Walk.place(o, T)
					if y < y2 + o.body.tall and y2 < y + b.tall and Walk.touch(b, x, z, w, o.body, x2, z2, w2, 0) then tot.meet += 1 if ONE then print("друг в друге", T - base, k.s, o.s) end end
				end
			end
			local p = was[k.role]
			local vx, vz, vw = 0, 0, 0
			if p then
				vx, vz, vw = (x - p.x) / 0.05, (z - p.z) / 0.05, (w - p.w) / 0.05
				if math.abs(vw) > 40 then vw = Walk.wrap(w - p.w) / 0.05 end
				if p.v and leg and leg.how ~= "leap" and p.how == leg.how then
					note("разгон", math.sqrt((vx - p.v[1]) ^ 2 + (vz - p.v[2]) ^ 2) / 0.05) note("рывок поворота", math.abs(vw - p.v[3]) / 0.05)
					note("скорость " .. leg.how, math.sqrt(vx * vx + vz * vz)) note("поворот", math.abs(vw))
				end
				if math.sqrt(vx * vx + vz * vz) > 60 then tot.tele += 1 if ONE then print("скачок", T - base, k.s, k.role, leg and leg.how, leg and leg.a - base, leg and leg.b - base, p.x, p.z, x, z) end end
			end
			was[k.role] = { x = x, z = z, w = w, v = if p then { vx, vz, vw } else nil, how = leg and leg.how }
			if k.role ~= "visit" then
				local s = seen[k.s] or { x = x, z = z, t = T, most = 0, acts = {}, from = T } seen[k.s] = s
				if (x - s.x) ^ 2 + (z - s.z) ^ 2 > 1 then s.x, s.z, s.t = x, z, T end
				if T - s.t > s.most then s.most = T - s.t s.at = s.t - base end s.to = T
				local act = Walk.doing(k, T)
				if act and act ~= s.act and (not s.key or s.key ~= `{act.act}{math.round(act.a * 10)}`) then s.key = `{act.act}{math.round(act.a * 10)}` table.insert(s.acts, { T, act.act, act.cx }) end
			end
		end
		T += 0.05
	end
	local b0 = { tot.still, tot.few }
	for s, one in seen do
		tot.pets += 1 g.pets += 1
		if one.most > 40 then tot.still += 1 g.still += 1 if ONE then print("застрял", s, one.most, one.at) end end
		for a = one.from, one.to - 50, 25 do
			local n = 0 for _, e in one.acts do if e[1] >= a and e[1] < a + 50 and e[3] >= 0 then n += 1 end end
			tot.windows += 1 local f = if edits then "e" else "n" g[f] = (g[f] or 0) + 1 local h = FEW[s] or { 0, 0 } FEW[s] = h h[2] += 1 if n < 2 then h[1] += 1 tot.few += 1 g[f .. 2] = (g[f .. 2] or 0) + 1 end
		end
		if ONE then local line = {} for _, e in one.acts do table.insert(line, `{math.floor(e[1] - base)}:{e[2]}`) end print(s, table.concat(line, " ")) end
	end
	local new = { tot.through - was0[1], tot.meet - was0[2], tot.tele - was0[3], tot.still - b0[1] }
	if new[1] + new[2] + new[3] + new[4] > 0 then print(`{run} {GEN[gi][1]}{if edits then ", правки" else ""}: {table.concat(names3, " ")}: сквозь {new[1]}, друг в друге {new[2]}, скачков {new[3]}, застряли {new[4]}`) end
	for k, v in S.stat do stat[k] = (stat[k] or 0) + v end
	g.went += S.stat.went or 0 g.wait += S.stat.wait or 0 g.leaps += S.stat.leaps or 0
	if not edits then table.insert(cost, { spent / (LONG / 50), peak, gi }) end
	if ONE then print(text) end
end
local function pct(t, p) table.sort(t) return t[math.max(1, math.ceil(#t * p))] or 0 end
for i, g in kinds do print(string.format("%-18s дворов %d, вещей %.0f, к вещам за 50 с на зверя %.1f, прыжков %d, отказов %d, стоят %d из %d, не поместились %d, меньше двух вещей: спокойный %d из %d, с правками %d из %d", GEN[i][1], g.runs, g.items / g.runs, g.went / math.max(1, g.pets) / (LONG / 50), g.leaps, g.wait, g.still, g.pets, g.out, g.n2 or 0, g.n or 0, g.e2 or 0, g.e or 0)) end
local fl = {} for s, h in FEW do table.insert(fl, string.format("%s %d/%d", s, h[1], h[2])) end table.sort(fl) print("меньше двух вещей: " .. table.concat(fl, ", "))
for name, t in A do print(string.format("%-18s половина %.1f, 99%% %.1f, самое большое %.1f", name, pct(t, 0.5), pct(t, 0.99), pct(t, 1))) end
local a, b = {}, {} for _, c in cost do table.insert(a, c[1] * 1000) table.insert(b, c[2] * 1000) end
print(string.format("счёт на 50 с спокойного двора: половина %.1f мс, 95%% %.1f, хуже всех %.1f; один шаг: 95%% %.1f мс, хуже всех %.1f; правка с пересчётом до %.1f мс", pct(a, 0.5), pct(a, 0.95), pct(a, 1), pct(b, 0.95), pct(b, 1), tot.slow * 1000))
local st = {} for k, v in stat do table.insert(st, `{k} {v}`) end table.sort(st) print(table.concat(st, ", "))
print(string.format("гостей %d, встретили новую вещь за 6 с: %d из %d, вещь висит до %.1f с, план до %d знаков, экран расходится с сервером на %.4f", tot.guests, tot.called, tot.calls, tot.late, tot.text, tot.differ))
print(string.format("%d дворов за %.0f с: кадров зверей %d, сквозь вещи %d (глубже всего %.2f), друг в друге %d, скачков %d, стоят дольше 40 с %d из %d, меньше двух вещей за 50 с %d из %d", RUNS, os.clock() - clockAll, tot.frames, tot.through, tot.deep, tot.meet, tot.tele, tot.still, tot.pets, tot.few, tot.windows))
if not ONE then assert(tot.through == 0 and tot.meet == 0 and tot.tele == 0, "звери задевают") assert(tot.still <= tot.pets * 0.05, "застревают") print("ок") end
