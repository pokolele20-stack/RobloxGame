-- Цена дороги в каждом мире: road:1,2,5 по 20 с езды, сани сносят всё на пути. Время трассы, живого мира и сдвига деталей, создано и убрано за кадр, память за кадр, худшие кадры по именам.
local Sim = require(Shared.Sim)
local out, names, cost = {}, {}, {}
local depth, whole = 0, 0 -- вложенный сдвиг (стройка сдвигает своё сама) дважды не считается
local function wrap(name, key)
	local m = mod(name) local old = m[key] local label = name .. "." .. key
	table.insert(names, label) cost[label] = { 0 }
	local sum = label == "TrackView.update" or label == "Fx.update" or label == "Rig.flush"
	m[key] = function(...) if sum then depth += 1 end local a = os.clock() local r = table.pack(old(...)) local ms = (os.clock() - a) * 1000 local t = cost[label] t[#t] += ms if sum then depth -= 1 if depth == 0 then whole += ms end end return table.unpack(r, 1, r.n) end
end
for _, w in { "TrackView.update", "Fx.update", "Rig.flush", "TrackView.smash", "TrackView.take", "Fx.burst" } do wrap(string.match(w, "(%w+)%.(%w+)")) end
Hud.init()
local pets, t = team({ "storm_wolf:normal:100" })
local s local old = Sim.new Sim.new = function(...) s = old(...) return s end
State.set(state({ speed = 9e12, pets = pets, team = t, best = 90000, runs = 9 }))
local made, killed, who, whom = 0, 0, {}, {}
WS.DescendantAdded:Connect(function(o) made += 1 local k = if o.Parent and o.Parent:IsA("Model") then o.Parent.Name else o.Name who[k] = (who[k] or 0) + 1 whom[k] = (whom[k] or 0) + 1 end)
WS.DescendantRemoving:Connect(function() killed += 1 end)
local function stat(label, r) local q, sum = table.clone(r), 0 for _, x in q do sum += x end table.sort(q) return string.format("  %-17s средн %7.2f  p95 %7.2f  p99 %7.2f  макс %7.2f", label, sum / #q, q[math.ceil(#q * .95)], q[math.ceil(#q * .99)], q[#q]) end
local function top(list, n) local by = {} for k, c in list do by[#by + 1] = { k, c } end table.sort(by, function(a, b) return a[2] > b[2] end) local text = {} for i = 1, math.min(#by, n) do text[i] = by[i][1] .. " " .. by[i][2] end return table.concat(text, ", ") end
for w in string.gmatch("--ARG", "%d+") do
	w = tonumber(w)
	local a = os.clock() RunView.begin(false, 977, State.data.stats, nil, nil, w, 8, true) local begun = (os.clock() - a) * 1000
	local rows, adds, dels, heap, worst, crowd = {}, {}, {}, {}, {}, { 0, "" }
	for i = 1, 60 * 24 do
		s.lead, s.ghost, s.stats.cruise = 60, 9, Balance.paceAt(s.d)
		if i % 90 == 0 then s.lane = i // 90 % 3 - 1 s.left = s.lane * Balance.LANE s.x = s.left end
		if i == 241 then whom = {} for _, n in names do table.clear(cost[n]) end end
		for _, n in names do local c = cost[n] c[#c + 1] = 0 end
		made, killed, who, whole = 0, 0, {}, 0
		local g = gcinfo() local b = os.clock() frame(1 / 60, false) local ms = (os.clock() - b) * 1000
		if i > 240 then
			if made > crowd[1] then crowd = { made, top(who, 6) } end
			local road = whole
			rows[#rows + 1], adds[#adds + 1], dels[#dels + 1], heap[#heap + 1] = road, made, killed, math.max(0, gcinfo() - g)
			worst[#worst + 1] = { road, string.format("    %.2f мс (весь %.2f, трасса %.2f) д %d: +%d -%d %s", road, ms, cost["TrackView.update"][#cost["TrackView.update"]], s.d, made, killed, top(who, 6)) }
		end
		if i % 60 == 0 then task.wait() end
	end
	out[#out + 1] = string.format("МИР %d, начало %.1f мс, доехал до %d", w, begun, s.d)
	out[#out + 1] = stat("трасса+мир+сдвиг", rows) for _, n in names do out[#out + 1] = stat(n, cost[n]) end out[#out + 1] = stat("создано", adds) out[#out + 1] = stat("убрано", dels) out[#out + 1] = stat("память, КБ", heap)
	table.sort(worst, function(x, y) return x[1] > y[1] end) for i = 1, 5 do out[#out + 1] = worst[i][2] end
	out[#out + 1] = "    больше всего за кадр: " .. crowd[2]
	out[#out + 1] = "    создано за 20 с: " .. top(whom, 16)
	local parts, casts, tr, em = 0, 0, 0, 0 for _, p in WS:GetDescendants() do if p:IsA("BasePart") then parts += 1 if p.CastShadow and p.Transparency < 1 then casts += 1 end if p.Transparency > 0 and p.Transparency < 1 then tr += 1 end elseif p:IsA("ParticleEmitter") and p.Enabled then em += 1 end end
	out[#out + 1] = `    деталей {parts}, с тенью {casts}, полупрозрачных {tr}, работающих эмиттеров {em}`
	RunView.stop() task.wait()
end
print(table.concat(out, "\n")) return "[]"
