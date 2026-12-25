-- Из чего складывается постройка вылупления и перерождения: время каждой части, медиана по 8 сценам. Числа, без картинок.
local pets, t = team({ "frost_mammoth:normal:3000", "crystal_dragon:gold:1200", "sun_lion:normal:600" })
State.set(state({ speed = 9e6, coins = 5e5, pets = pets, team = t, best = 9000, runs = 9, sled = "sled_husky", sleds = { sled_husky = true }, settings = { g_done = true } }))
Hud.init() World.indoors = true
local names, cost = {}, {}
local function wrap(name, key) local m = mod(name) local old, label = m[key], name .. "." .. key table.insert(names, label) cost[label] = {} m[key] = function(...) local a = os.clock() local r = table.pack(old(...)) local c = cost[label] c[#c] = (c[#c] or 0) + (os.clock() - a) * 1000 return table.unpack(r, 1, r.n) end end
wrap("Party", "petRig") wrap("HatchWorld", "new") wrap("HatchEgg", "new") wrap("Hatch", "panel") wrap("Double", "cast") wrap("Rig", "static") wrap("Make", "part") wrap("HatchCam", "step")
local out = {}
local function run(name, begin)
	for _, label in names do cost[label] = {} end
	local all, first = {}, {}
	for i = 1, 8 do
		for _, label in names do table.insert(cost[label], 0) end
		local a = os.clock() local e = begin(i) all[i] = (os.clock() - a) * 1000 task.wait()
		local b = os.clock() e:step(1 / 60) Rig.flush() first[i] = (os.clock() - b) * 1000 task.wait()
		e:destroy() mod("Aura").update(0) task.wait()
	end
	local function mid(t) t = table.clone(t) table.sort(t) return t[4] end
	local row = {} for _, label in names do table.insert(row, string.format("%s %.1f", label, mid(cost[label]))) end
	out[#out + 1] = string.format("%s: всё %.1f (первая %.1f), первый кадр %.1f | %s", name, mid(all), all[1], mid(first), table.concat(row, ", "))
end
run("яйцо", function(i) return mod("Hatch").begin({ s = ({ "frost_jerboa", "storm_wolf", "sun_lion", "phoenix" })[i % 4 + 1], m = "normal", x = 0, new = true, egg = "egg_snow" }) end)
run("перерождение", function() return mod("Reborn").begin({ was = 1, will = 1.3, slot = true }) end)
print(table.concat(out, "\n")) return "[]"
