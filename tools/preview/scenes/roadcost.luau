-- Из чего складывается стройка дороги: по 12 кусков в мирах 1, 3, 6, 7 без остального заезда. Время по приёмам и на кусок, сначала с пустым запасом, потом с полным.
local TV, Track, Path, Trap, Alive, Make = mod("TrackView"), require(Shared.Track), mod("Path"), mod("Trap"), mod("Alive"), mod("Make")
local out, cost, count, order = {}, {}, {}, {}
local function wrap(m, name, key)
	local old = m[key] if not old then return end local label = name .. "." .. key
	order[#order + 1] = label cost[label], count[label] = 0, 0
	m[key] = function(...) local a = os.clock() local r = table.pack(old(...)) cost[label] += (os.clock() - a) * 1000 count[label] += 1 return table.unpack(r, 1, r.n) end
end
if "--ARG" ~= "bare" then
for _, w in { { Track, "Track", "chunk" }, { Rig, "Rig", "static" }, { Rig, "Rig", "new" }, { Rig, "Rig", "tall" }, { Trap, "Trap", "build" }, { Trap, "Trap", "beside" }, { Trap, "Trap", "item" }, { Alive, "Alive", "dress" }, { Alive, "Alive", "add" }, { Alive, "Alive", "item" }, { Make, "Make", "part" }, { Make, "Make", "emitter" }, { Path, "Path", "frame" } } do wrap(w[1], w[2], w[3]) end
end
for _, w in { 1, 3, 6, 7 } do
	local from = Zones.list[w].start + 1000
	for pass = 1, 2 do
		for k in cost do cost[k], count[k] = 0, 0 end
		local g = gcinfo()
		local a = os.clock() TV.start(977 + pass, false, from) local first = (os.clock() - a) * 1000
		for i = 1, 30 do TV.update(from, 0, 1 / 60, nil, 0) Rig.flush() end
		local d, build, shift, anim, tops, frames = from, 0, 0, 0, {}, 0
		local item, trap = Alive.item, Trap.item
		local live = 0
		Alive.item = function(...) local b = os.clock() item(...) live += os.clock() - b end Trap.item = function(...) local b = os.clock() trap(...) live += os.clock() - b end
		for i = 1, 60 * 24 do
			d += 100 / 60 live = 0
			local b = os.clock() TV.update(d, i / 60, 1 / 60, nil, 0) local c = os.clock() local n = #Rig.moveParts Rig.flush() local e = os.clock()
			build += c - b - live anim += live shift += e - c
			if c - b - live > 0.0001 then frames += 1 end
			tops[i] = { (e - b) * 1000, string.format("%.2f (стройка %.2f, живое %.2f, сдвиг %.2f деталей %d)", (e - b) * 1000, (c - b - live) * 1000, live * 1000, (e - c) * 1000, n) }
			if i % 60 == 0 then task.wait() end
		end
		Alive.item, Trap.item = item, trap
		table.sort(tops, function(x, y) return x[1] > y[1] end)
		out[#out + 1] = string.format("МИР %d проход %d: старт %.1f мс, на кусок: стройка %.2f мс за %d кадров, живое %.2f, сдвиг %.2f. Худшие: %s; %s; %s", w, pass, first, build * 1000 / 12, frames // 12, anim * 1000 / 12, shift * 1000 / 12, tops[1][2], tops[2][2], tops[14][2])
		local text = {} for _, k in order do text[#text + 1] = string.format("%s %.2f мс/%d", k, cost[k], count[k]) end out[#out + 1] = "   за всё: " .. table.concat(text, "  ")
		TV.clear()
	end
end
print(table.concat(out, "\n")) return "[]"
