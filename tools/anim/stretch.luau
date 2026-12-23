-- Насколько зверь вытянут на бегу: доли роста вперёд и назад от середины. Дописывается к tools/preview/head.luau.
local Rig, Animator, Party = mod("Rig"), mod("Animator"), mod("Party")
local out = {}
for _, id in PetData.order do
	local rig = Party.petRig(id, "normal", 12, 32)
	local lo, hi = 0, 0
	for f = 1, 60 do
		local cf = CFrame.new(0, 0, -f * 3)
		Animator.step(rig, 1 / 30, cf, "run", 90)
		Rig.flush()
		if f > 20 then
			for _, b in rig.model:GetDescendants() do
				if b:IsA("Bone") then
					local z = cf:PointToObjectSpace(b.TransformedWorldCFrame.Position).Z
					lo, hi = math.min(lo, z), math.max(hi, z)
				end
			end
		end
	end
	table.insert(out, string.format("%s = { %.2f, %.2f },", id, -lo / rig.size.Y, hi / rig.size.Y))
	rig.model:Destroy()
end
return "@" .. table.concat(out, "@") .. "@"
