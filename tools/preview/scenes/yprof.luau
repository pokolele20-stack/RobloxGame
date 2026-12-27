-- временная: чего стоит шаг зверя двора по частям
local Yard, Rules, Plots, Life, Acting, Animator = mod("Yard"), require(Shared.Yard), require(Shared.Plots), mod("YardLife"), mod("Acting"), mod("Animator")
Hud.init() Windows.init() Camp.build() Yard.init()
State.set(state({ speed = 9000, best = 3000, settings = { mill = true } }))
me.attrs.Home = "storm_wolf:normal:10,moss_shoebill:normal:10,frost_jerboa:normal:10"
local t = {}
local function wrap(tab, name, label) local old = tab[name] tab[name] = function(...) local a = os.clock() local r = table.pack(old(...)) t[label] = (t[label] or 0) + os.clock() - a return table.unpack(r, 1, r.n) end end
local b = Plots.frame(1)
root.CFrame = b * CFrame.new(0, 3, 46)
WS.CurrentCamera.CFrame = CFrame.lookAt((b * CFrame.new(6, 11, 42)).Position, (b * CFrame.new(0, 3, 72)).Position)
for _ = 1, 200 do frame(1 / 60, true) end
wrap(Life, "step", "life") wrap(Acting, "follow", "follow") wrap(Animator, "step", "animator") wrap(Yard, "update", "yard.update") wrap(Yard, "tick", "yard.tick") wrap(Rig, "flush", "flush")
local y = Yard.all[me]
wrap(getmetatable(y.pets[1].rig).__index or Rig, "place", "place")
local out = {}
for _, c in { 2, 24, 35 } do
	table.clear(t)
	local n = 400
	for i = 1, n do Yard.now = function() return c - 17 + i % 60 / 60 end Yard.update(me, b, 1 / 60, true, i, function() return 1 end, false) Yard.tick(1 / 60) Rig.flush() end
	local parts = {} for k, v in t do parts[#parts + 1] = string.format("%s %.4f", k, v / n * 1000) end table.sort(parts)
	out[#out + 1] = `секунда {c}: ` .. table.concat(parts, ", ") if c == 2 then for _, p in y.pets do out[#out + 1] = `{p.role} костей {#p.rig.nodes}` end end
end
print(table.concat(out, "\n"))
return "[]"
