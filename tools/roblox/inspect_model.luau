-- Что Roblox сделал из загруженной модели: части, размеры в studs, кости.
local id = 113694413894693
local res = game:GetService("InsertService"):LoadAsset(id)
for _, d in ipairs(res:GetDescendants()) do
	if d:IsA("MeshPart") then
		print("MeshPart", d.Name, "size", d.Size, "material", d.Material.Name)
	elseif d:IsA("Bone") then
		print("Bone", d.Name, "parent", d.Parent.Name)
	end
end
print("extents", res:GetExtentsSize())
return "done"
