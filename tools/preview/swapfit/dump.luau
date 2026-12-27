local H = game:GetService("HttpService")
local function human(shirt, skin, legs)
	local look = Instance.new("HumanoidDescription")
	return game:GetService("Players"):CreateHumanoidModelFromDescription(look, Enum.HumanoidRigType.R15)
end
local m = human() m.Parent = WS m.HumanoidRootPart.Anchored = true
local D = mod("Double").cast(m)
local out = { stand = D.stand, leg = D.leg, joints = {}, parts = {}, sleds = {} }
local function cf(c) return { c:GetComponents() } end
for name, j in D.joints do out.joints[name] = { cf(j.motor.C0), cf(j.motor.C1), j.motor.Part0.Name, j.motor.Part1.Name } end
for _, p in D.model:GetChildren() do if p:IsA("BasePart") then out.parts[p.Name] = { p.Size.X, p.Size.Y, p.Size.Z } end end
local Party = mod("Party")
for _, sled in { "start", "husky", "moss", "crystal", "sun", "candy", "lava", "shroom", "comet", "yeti", "aurora", "drakkar" } do
	local ok, p = pcall(Party.new, Party.parse("storm_wolf:normal:25"), "sled_" .. sled)
	if ok then
		p.sled:place(CFrame.identity) mod("Rig").flush()
		local o = {}
		for _, q in p.sled.model:GetDescendants() do if q:IsA("BasePart") then o[q.Name] = { cf(q.CFrame), { q.Size.X, q.Size.Y, q.Size.Z } } end end
		out.sleds[sled] = { seat = { p.seat.X, p.seat.Y, p.seat.Z }, hind = { p.hind.X, p.hind.Y, p.hind.Z }, size = { p.sled.size.X, p.sled.size.Y, p.sled.size.Z }, parts = o }
		p:destroy()
	else out.sleds[sled] = p end
end
return H:JSONEncode(out)
