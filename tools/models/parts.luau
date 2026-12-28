-- Где стоят детали наборных моделей: для tools/models/solids.py, строка "модель деталь x y z ширина высота глубина".
local out = {}
for _, m in game.ReplicatedStorage:GetDescendants() do
	if m:IsA("Model") and m:GetAttribute("Size") then
		for _, p in m:GetChildren() do
			if p:IsA("BasePart") then
				local c, s = p.CFrame, p.Size
				table.insert(out, string.format("%s %s %.3f %.3f %.3f %.3f %.3f %.3f", m.Name, p.Name, c.X, c.Y, c.Z, s.X, s.Y, s.Z))
			end
		end
	end
end
return table.concat(out, "\n")
