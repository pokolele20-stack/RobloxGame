-- Из чего складывается кадр заезда и откуда рывки: минута езды, время каждого модуля, сколько деталей создано и убрано за кадр. Числа, без картинок.
local Sim = require(Shared.Sim)
local out, names, cost = {}, {}, {}
local function wrap(name, key)
	local m = mod(name) local old = m[key] local label = name .. "." .. key
	table.insert(names, label) cost[label] = { 0 }
	m[key] = function(...) local a = os.clock() local r = table.pack(old(...)) local t = cost[label] t[#t] += (os.clock() - a) * 1000 return table.unpack(r, 1, r.n) end
end
for _, w in { "TrackView.update", "HillView.update", "HillView.start", "Alive.road", "Alive.item", "Guard.chase", "Party.run", "Party.step", "Animator.step", "Beast.step", "Fx.update", "World.update", "Hud.ride", "Rig.flush", "Rig.static", "Rig.new", "Lessons.update", "Aura.update" } do
	local a, b = string.match(w, "(%w+)%.(%w+)") local okay, m = pcall(mod, a) if okay and type(m) == "table" and m[b] then wrap(a, b) end
end
Hud.init()
local pets, t = team({ "void_tarasque:normal:9000", "crystal_dragon:normal:9000", "yeti_king:normal:900", "celestial_qilin:normal:900", "storm_wolf:normal:100" })
local s local old = Sim.new Sim.new = function(...) s = old(...) return s end
State.set(state({ speed = 9e6, pets = pets, team = t, best = 9000, runs = 9, sled = "sled_husky", sleds = { sled_husky = true } }))
RunView.begin(false, 977, State.data.stats)
s.d = tonumber("--ARG") or 3300 -- jank:<с какого метра>: горки на 0,4 и 0,78 длины мира
local made, killed, who, late = 0, 0, {}, false
WS.DescendantAdded:Connect(function(o) made += 1 if late then local k = if o.Parent and o.Parent:IsA("Model") then o.Parent.Name else o.ClassName .. " " .. o.Name who[k] = (who[k] or 0) + 1 end end) WS.DescendantRemoving:Connect(function() killed += 1 end)
local rows, adds, dels = {}, {}, {}
for i = 1, 60 * 24 do
	s.lead, s.ghost, s.stats.cruise = 60, 9, 190
	for _, n in names do local c = cost[n] c[#c + 1] = 0 end
	made, killed, late = 0, 0, i > 720
	local a = os.clock() frame(1 / 60, false) rows[i] = (os.clock() - a) * 1000 adds[i], dels[i] = made, killed
	if i % 30 == 0 then task.wait() end
end
local function line(label, r) local q, sum = table.clone(r), 0 for _, x in q do sum += x end table.sort(q) out[#out + 1] = string.format("%-20s средн %6.2f  p95 %6.2f  p99 %6.2f  макс %6.2f", label, sum / #q, q[math.ceil(#q * .95)], q[math.ceil(#q * .99)], q[#q]) end
line("весь кадр", rows) for _, n in names do line(n, cost[n]) end line("создано", adds) line("убрано", dels)
local parts, casts, tex, tr = 0, 0, 0, 0 for _, p in WS:GetDescendants() do if p:IsA("BasePart") then parts += 1 if p.CastShadow and p.Transparency < 1 then casts += 1 end if p.Transparency > 0 and p.Transparency < 1 then tr += 1 end elseif p:IsA("Texture") then tex += 1 end end
out[#out + 1] = `деталей {parts}, с тенью {casts}, полупрозрачных {tr}, текстур {tex}`
local by = {} for k, n in who do by[#by + 1] = { k, n } end table.sort(by, function(a, b) return a[2] > b[2] end) local text = {} for i = 1, math.min(#by, 18) do text[i] = by[i][1] .. " " .. by[i][2] end out[#out + 1] = "создано за вторую половину: " .. table.concat(text, ", ")
print(table.concat(out, "\n")) return "[]"
