-- Не дубль, а опись предметов: размеры и места частей. По ней stage.js засаживает даль теми же деревьями и горами.
local out = {}
for _, m in RS.Models:GetChildren() do
	if m:GetAttribute("Skin") then continue end
	local parts = {}
	for _, p in m:GetChildren() do if p:IsA("BasePart") then parts[p.Name] = { z = { r3(p.Size.X), r3(p.Size.Y), r3(p.Size.Z) }, o = { r3(p.Position.X), r3(p.Position.Y), r3(p.Position.Z) }, c = p.Color:ToHex(), n = if p.Material == Enum.Material.Neon then 1 else 0 } end end
	out[m.Name] = parts
end
table.insert(tape, H:JSONEncode(out))
return tapeOut()
