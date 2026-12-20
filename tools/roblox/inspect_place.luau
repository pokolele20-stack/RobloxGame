-- Что сейчас лежит в опубликованном месте.
for _, s in ipairs({ "Workspace", "ReplicatedStorage", "ServerScriptService", "ServerStorage", "StarterGui", "Lighting" }) do
	local svc = game:GetService(s)
	local names = {}
	for i, c in ipairs(svc:GetChildren()) do
		if i <= 12 then
			table.insert(names, c.ClassName .. ":" .. c.Name)
		end
	end
	print(s, #svc:GetDescendants(), table.concat(names, ", "))
end
print("ClockTime", game:GetService("Lighting").ClockTime)
return game.PlaceVersion
