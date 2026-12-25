-- Засыпание и сон каждого питомца: не дрожит ли корпус через кадр. Печатает худшую смену направления в studs при росте 8.
local RS = game:GetService("ReplicatedStorage")
local C = game:GetService("StarterPlayer").StarterPlayerScripts.Client
_G.TestEnv = _G.TestEnv or { player = { attrs = {}, GetAttribute = function() end }, players = {}, view = Vector2.new(1280, 720), gui = Instance.new("Folder") }
local PetData = require(RS.Shared.PetData)
local Rig, Animator = require(C.Rig), require(C.Animator)
local bad = 0
for _, id in PetData.order do
	local rig = Rig.new(id, 8)
	local top, bones = 0, {}
	local y0, v0, worst, when, turns = nil, 0, 0, 0, 0
	local place, y = rig.place, 0
	rig.place = function(self, at, ...)
		y = at.Y
		return place(self, at, ...)
	end
	local body = rig.nodes[1]
	for n = 1, 600 do
		local t = n / 60
		Animator.step(rig, 1 / 60, CFrame.identity, if t < 2 then "joy" else "sleep", 0)
		local now = y + (body.rot + Vector3.zero).Position.Y
		if y0 and t > 2 then
			local v = now - y0
			top = math.max(top, math.abs(v))
			if v * v0 < 0 and math.min(math.abs(v), math.abs(v0)) > 0.01 then
				turns += 1
				if math.min(math.abs(v), math.abs(v0)) > worst then worst, when = math.min(math.abs(v), math.abs(v0)), t end
			end
			v0 = v
		end
		y0 = now
		for i, x in rig.nodes do
			local r = x.rot
			local q = bones[i]
			if not q then q = { turns = 0, worst = 0 } bones[i] = q end
			if q.r and t > 2.2 then
				local a = (q.r:Inverse() * r)
				local ax, ang = a:ToAxisAngle()
				local w = ax * ang
				if q.w and q.w:Dot(w) < 0 and math.min(q.w.Magnitude, ang) > 0.004 then q.turns += 1 q.worst = math.max(q.worst, math.min(q.w.Magnitude, ang)) end
				q.w = w
			end
			q.r = r
		end
	end
	if turns > 3 then bad += 1 print(string.format("дрожит %s: %d раз, до %.3f, на %.2f с", id, turns, worst, when)) end
	local s = ""
	for i, q in bones do if q.turns > 6 then s ..= string.format(" %s:%d/%.3f", rig.nodes[i].name, q.turns, q.worst) end end
	if s ~= "" then print(id, string.format("ход %.3f", top), s) end
end
print("дрожат", bad)
