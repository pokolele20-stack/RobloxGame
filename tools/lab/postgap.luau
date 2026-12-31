-- Зазоры моржа-почтальона по кадрам, studs: out/lab/lab tools/lab/postgap.luau [дело ...]. Минус: одно внутри другого.
-- Морда, усы и клыки до яйца, ласты до яйца (пока держат), шарф и тело до яйца, части до досок, низ яйца до досок, ступни до досок.
local W = lab.load(lab.read("tools/lab/world.luau"), "=world")()
local V3, CF = Vector3.new, CFrame.new
local Postman = W.mod("Postman")
local PROPS = lab.load(lab.read("out/lab/props.luau"), "=props")()
local FLOOR = 1.1 * 1.75
local walrus, bones = lab.mesh("out/lab/post_walrus.mesh")
local ids = {}
for i, r in PROPS.egg_radiant do ids[i] = lab.mesh("out/lab/egg_radiant." .. r[1] .. ".mesh") end
local SETS = {
	face = { "Head", "Jaw", "PadL", "PadR", "CheekL", "CheekR" }, handL = { "FlipL3" }, handR = { "FlipR3" }, scarf = { "ScarfA", "ScarfA2" }, trunk = { "Body", "Belly", "Chest", "FlukeL", "FlukeR" }, bag = { "Bag", "Flap" }, feet = { "FlukeL", "FlukeR" }, arms = { "FlipL2", "FlipR2", "FlipL3", "FlipR3" }, seat = { "Body" },
}
local skip, own = {}, {}
for name, list in SETS do
	skip[name], own[name] = {}, {}
	for i, b in bones do
		local on = table.find(list, b) ~= nil
		skip[name][i] = not on
		if on then table.insert(own[name], i) end
	end
end
local acts = #arg > 0 and arg or { "idle", "shift", "blow", "hug", "greet", "joy", "give", "fetch", "rise" }
for _, act in acts do
	local at = CF(0, FLOOR, 0)
	local p = Postman.new(21)
	local k = p.k
	p.look = V3(0, 4.5, -19)
	if act == "rise" then Postman.play(p, act) else for _ = 1, 120 do Postman.step(p, 1 / 60, at) end end
	if act == "give" then p.give = (V3(0, 2.6, -16.8) - V3(0, FLOOR, 0)) / k end
	if act ~= "idle" and act ~= "rise" then Postman.play(p, act) end
	local long = if act == "idle" then 9 else Postman.ACTS[act].long + 0.6
	local worst = {}
	local was, jump = nil, 0
	local function note(name, d, t) if d and (not worst[name] or d < worst[name][1]) then worst[name] = { d, t } end end
	for f = 0, math.ceil(long * 60) do
		local t = f / 60
		Postman.step(p, 1 / 60, at)
		if p.act and p.act ~= act then break end
		if was then jump = math.max(jump, (p.egg.Position - was).Magnitude) end
		was = p.egg.Position
		if f % 3 == 0 then
			local list = {}
			for j, b in bones do list[j] = p.rig.nodes[p.rig.index[b]].world end
			lab.body(1, walrus, p.rig.scale, list)
			local kk = Postman.EGG * k * math.max(p.grown, 0.01)
			local egg = (if act == "give" and p.u > Postman.GIVE.let then at * CF(p.give * k) else p.egg) * CF(0, -Postman.MID * kk, 0)
			for i, r in PROPS.egg_radiant do lab.rigid(1 + i, ids[i], egg * CF(r[2].Position * kk) * r[2].Rotation, V3(kk, kk, kk)) end
			for _, name in { "face", "scarf", "trunk", "handL", "handR" } do
				if string.sub(name, 1, 4) == "hand" and (p.soft["hold" .. string.sub(name, 5)] or { x = V3(1, 0, 0) }).x.X < 0.97 then continue end
				local d = math.huge
				for i in PROPS.egg_radiant do d = math.min(d, (lab.gap(1, 1 + i, nil, skip[name]))) end
				note(name .. "-яйцо", d, t)
				if string.sub(name, 1, 4) == "hand" then worst[name .. "-дальше"] = if not worst[name .. "-дальше"] or d > worst[name .. "-дальше"][1] then { d, t } else worst[name .. "-дальше"] end
			end
			for _, name in { "face", "scarf", "arms", "bag", "feet", "seat" } do
				local y = math.huge
				for _, i in own[name] do local q = lab.low(1, i) if q then y = math.min(y, q.Y) end end
				note(name .. "-пол", y - FLOOR - p.sink, t)
			end
			note("яйцо-пол", egg.Position.Y - FLOOR - p.sink, t)
		end
	end
	local names, out = {}, act .. string.format(" (яйцо за кадр до %.2f)", jump)
	for n in worst do table.insert(names, n) end
	table.sort(names)
	for _, n in names do out ..= string.format("  %s %.2f@%.2f", n, worst[n][1], worst[n][2]) end
	print(out)
end
