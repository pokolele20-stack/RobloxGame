-- Сколько зверей помещается во дворе без тесноты (docs/home.md): пустой, средний и застроенный двор, от трёх до десяти жильцов.
-- bash: python3 tools/test/bundle.py tools/test/full.luau && luau -O2 --codegen out/test.luau [-a <случаев> <жильцов> <вид двора> <подробно 1> <уровень зверей, 0: разные>]
local Decor, Walk, Yard = require("Decor"), require("Walk"), require("Yard")
local args = { ... }
local RUNS, ONLY, KIND, LONG = tonumber(args[1]) or 12, tonumber(args[2]), tonumber(args[3]), 150
local PetData, LEVEL = require("PetData"), tonumber(args[5])
local before: number? = nil
local names = {}
for s in Walk.SIZE do
	table.insert(names, s)
end
table.sort(names)
local function scatter(l, r, want)
	for _ = 1, 4000 do
		local t = { id = Decor.order[r(#Decor.order)], cx = r(18) - 1, cz = r(28) - 1, r = r(4) - 1 }
		if #l < want and Decor.free(l, t) then
			table.insert(l, t)
		end
	end
end
local GEN = {
	{ "пустой, 0", function() end },
	{ "готовый 1", function(l) for _, t in Decor.START[1] do table.insert(l, t) end end },
	{ "готовый 3", function(l) for _, t in Decor.START[3] do table.insert(l, t) end end },
	{ "средний, 25", function(l, r) scatter(l, r, 25) end },
	{ "застроенный, 45", function(l, r) scatter(l, r, 45) end },
	{ "битком, 80", function(l, r) scatter(l, r, 80) end },
}
print("двор              зверей | поселились  живут к концу | к вещам за 50 с | дел за минуту (худший) | стоит столбом, с (худший) | теснота | счёт 50 с, мс")
for gi, g in GEN do
	if KIND and gi ~= KIND then
		continue
	end
	for _, many in if ONLY then { ONLY } else { 3, 6, 7, 8 } do
		local put, stay, went, deeds, least, post, tight, spent, pets, through, meet = 0, 0, 0, 0, math.huge, 0, 0, 0, 0, 0, 0
		local all = {}
		for run = 1, RUNS do
			local r = Walk.rng(run * 7919 + gi)
			local list = {}
			g[2](list, r)
			list = Decor.unpack(Decor.pack(list))
			local want, used = {}, {}
			while #want < many do
				local s = names[r(#names)]
				if (used[s] or 0) < 2 then
					used[s] = (used[s] or 0) + 1
					table.insert(want, { role = `p{#want}`, s = s, m = "normal", k = if LEVEL == 0 then PetData.bulk(s, ({ 20, 15, 12, 8, 5, 3, 1, 1 })[#want + 1]) elseif LEVEL then PetData.bulk(s, LEVEL) else nil })
				end
			end
			local base = 1.79e9 + run * 1000.37
			local c = os.clock()
			local S = Walk.new(list, run * 31, base)
			Walk.queue(S, want)
			for _, one in want do
				put += if Walk.room(S, one.s, one.k) and Walk.add(S, one) then 1 else 0
			end
			spent += os.clock() - c
			local legs, acts, kept, seen = {}, {}, {}, {}
			for T = base, base + LONG - 1, 25 do -- как на сервере: вперёд понемногу, прошлое забывается
				c = os.clock()
				Walk.trim(S, T)
				while Walk.step(S, T + 50) do end
				spent += os.clock() - c
				for _, a in S.pets do
					if not legs[a] then
						legs[a], acts[a] = {}, {}
						table.insert(kept, a)
					end
					for _, l in a.legs do if not seen[l] then seen[l] = true table.insert(legs[a], l) end end
					for _, act in a.acts do if not seen[act] then seen[act] = true table.insert(acts[a], act) end end
				end
				for t = T + 0.5, T + 25, 0.25 do
					for i, a in S.pets do
						if Walk.here(a, t) then
							local x, z, w, y = Walk.place(a, t)
							for j = i + 1, #S.pets do
								local o = S.pets[j]
								if Walk.here(o, t) then
									local x2, z2, w2, y2 = Walk.place(o, t)
									if y < y2 + o.body.tall and y2 < y + a.body.tall and Walk.touch(a.body, x, z, w, o.body, x2, z2, w2, 0) then
										meet += 1
									end
								end
							end
						end
					end
				end
			end
			went += S.stat.went or 0
			tight += S.stat.wait or 0
			pets += #kept
			if args[4] == "1" then
				local sum, free = 0, 0
				for _, a in kept do sum += a.body.R ^ 2 end
				for _, d in S.F.D do free += if d > 1.5 then 1 else 0 end
				local live = 0 for _, a in S.pets do live += if a.away then 0 else 1 end
				print(string.format("  #%d R2 %.0f свободно %d доля %.2f | отказов на зверя %.0f, ушли %d из %d, мс %.0f", #kept, sum, free, sum / free, (S.stat.wait or 0) / #kept, #kept - live, #kept, (spent - (before or 0)) / 150 * 50 * 1000))
				before = spent
				local st = {} for k, v in S.stat do table.insert(st, `{k} {v}`) end table.sort(st) print('      ' .. table.concat(st, ', '))
			end
			for _, a in kept do
				stay += if a.away then 0 else 1
				local n, last, idle, worst = 0, base, 0, 0
				local marks = {}
				for _, l in legs[a] do table.insert(marks, { l.a, l.b, true }) end
				for _, act in acts[a] do table.insert(marks, { act.a, act.b, act.act ~= "look" }) end
				table.sort(marks, function(p, q) return p[1] < q[1] end)
				local free = base
				for _, m in marks do
					if m[1] > base + LONG then break end
					n += if m[3] then 1 else 0
					worst = math.max(worst, m[1] - free)
					free = math.max(free, m[2])
				end
				if not a.away then
					local rate = n / (LONG / 60)
					deeds += rate
					table.insert(all, rate)
					least = math.min(least, rate)
					post = math.max(post, worst)
				end
			end
		end
		table.sort(all)
		print(string.format("%-17s %3d    | %5.1f  %5.1f        | %4.1f | %4.1f (5%%: %.1f, %.1f) | %4.1f | %4.1f | %5.1f | друг в друге %d", g[1], many, put / RUNS, stay / RUNS, went / pets / LONG * 50, deeds / math.max(1, stay), all[math.max(1, math.ceil(#all * 0.05))] or 0, least, post, tight / pets, spent / RUNS / LONG * 50 * 1000, meet))
	end
end
