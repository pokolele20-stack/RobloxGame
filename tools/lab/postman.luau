-- Морж-почтальон без Roblox: лента кадров его дел. out/lab/lab tools/lab/postman.luau <дело|idle> [с] [по] [шаг] [камера front|side|back|face|three] [ширина] [высота] [в ряд]
-- Перед этим: EXTRA=post_walrus PROPS='...' tools/lab/pack.py (шапка файла). Рисует out/lab/strip.ppm, подписи ставит tools/lab/sheet.py.
local W = lab.load(lab.read("tools/lab/world.luau"), "=world")()
local V3, CF = Vector3.new, CFrame.new
local Postman, Rig = W.mod("Postman"), W.mod("Rig")
local PROPS = lab.load(lab.read("out/lab/props.luau"), "=props")()
local name, from, to, step, view = arg[1] or "idle", tonumber(arg[2] or 0), tonumber(arg[3] or 99), tonumber(arg[4] or 0.2), arg[5] or "three"
local TW, TH, COL = tonumber(arg[6] or 420), tonumber(arg[7] or 420), tonumber(arg[8] or 5)
local HZ = 60
local HIGH = 21
local mesh = {}
local function meshOf(n) local m = mesh[n] if not m then local id, bones = lab.mesh("out/lab/" .. n .. ".mesh") m = { id = id, bones = bones } mesh[n] = m end return m end
local slot = 0
local function prop(id, at, k)
	for _, r in PROPS[id] do
		slot += 1
		lab.rigid(slot, meshOf(id .. "." .. r[1]).id, at * CF(r[2].Position * k) * r[2].Rotation, V3(k, k, k))
		lab.draw(slot)
	end
end
local DAIS = 1.75
local at = CF(0, 1.1 * DAIS, 0)
local p = Postman.new(HIGH)
local k = p.k
local long = if name == "idle" then math.min(to, 12) else math.min(to, Postman.ACTS[name].long + 0.8)
local many = math.floor((long - from) / step + 1e-6) + 1
lab.sheet(TW * math.min(COL, many), TH * math.ceil(many / COL))
local tags, i, said = {}, 0, ""
local guest = V3(tonumber(arg[9] or 0), 4.5, -19)
p.look = guest
if name ~= "rise" then for _ = 1, HZ * 2 do Postman.step(p, 1 / HZ, at) end end -- улёгся. Просыпается с первого кадра, как в игре
if name ~= "idle" then
	p.give = (V3(0, 2.6, -16.8) - V3(0, 1.1 * DAIS, 0)) / k
	Postman.play(p, name)
end
local worst, was = 0, nil
for f = 0, math.ceil(long * HZ) do
	local t = f / HZ
	Postman.step(p, 1 / HZ, at)
	for _, s in p.said do said ..= " " .. s end
	if t >= from + i * step - 1e-3 and i < many then
		slot = 1
		local m = meshOf("post_walrus")
		local list = {}
		for j, b in m.bones do list[j] = p.rig.nodes[p.rig.index[b]].world end
		lab.body(1, m.id, p.rig.scale, list)
		lab.draw(1)
		local kk = Postman.EGG * k * math.max(p.grown, 0.01)
		prop("egg_radiant", (if name == "give" and p.u > Postman.GIVE.let then at * CF(p.give * k) else p.egg) * CF(0, -Postman.MID * kk, 0), kk)
		prop("post_floor", CF(0, p.sink, 0), DAIS)
		if view ~= "face" then prop("post_board", CF(-17, 0, -3) * CFrame.Angles(0, -0.35, 0), 1.15) end
		local dir = if view == "front" then V3(0.05, 0.12, -1) elseif view == "side" then V3(-1, 0.12, -0.15) elseif view == "right" then V3(1, 0.12, -0.25) elseif view == "back" then V3(0.7, 0.3, 1) elseif view == "face" then V3(-0.35, 0.05, -1) else V3(-0.62, 0.16, -1)
		local mid = if view == "face" then V3(0, 19, -3) else V3(0, 11, -4)
		local cam = CFrame.lookAt(mid + dir.Unit * (if view == "face" then 27 else 50), mid)
		lab.shoot(TW * (i % COL), TH * (i // COL), TW, TH, cam, if view == "face" then 32 else 36, 0, mid)
		table.insert(tags, string.format("%.2f%s", t, said)) said = ""
		i += 1
	end
end
lab.save("out/lab/strip.ppm")
lab.write("out/lab/strip.txt", string.format("%d %d %d\n%s\n%s", TW, TH, COL, name .. " " .. view, table.concat(tags, "\n")))
