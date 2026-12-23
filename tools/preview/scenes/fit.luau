-- fit:1 … fit:4: зверь последнего кадра вылупления один на пустом фоне, три момента. По ним tools/preview/fit.py ставит кадр.
Hud.init()
local Hatch, Fx = mod("Hatch"), mod("Fx")
World.indoors = true
for _, g in gui:GetChildren() do if g:IsA("ScreenGui") then g.Enabled = false end end
local ids, part = {}, tonumber("--ARG")
for id in PetData.pets do table.insert(ids, id) end
table.sort(ids)
for i, id in ids do
	if (i - 1) % 4 + 1 ~= part then continue end
	local e = Hatch.begin({ s = id, m = "normal", x = 0 })
	local left, n = e.time + 1.6, 0
	e.named = true
	for _, more in { 0, 1.1, 1.3 } do
		left += more
		while left > 0 do e:step(1 / 20) Fx.update(1 / 20) World.update(1 / 20) Rig.flush() left -= 1 / 20 end
		n += 1
		e.folder.Parent = nil
		shot(`fit_{id}_{n}`, "3d")
		e.folder.Parent = Rig.root
	end
	e:destroy()
end
return done()
