-- Прыжок каждого питомца: насколько стопы уходят под дорогу в приседе и на посадке. Печатает худшее по зверю в долях роста.
local RS = game:GetService("ReplicatedStorage")
local C = game:GetService("StarterPlayer").StarterPlayerScripts.Client
_G.TestEnv = _G.TestEnv or { player = { attrs = {}, GetAttribute = function() end }, players = {}, view = Vector2.new(1280, 720), gui = Instance.new("Folder") }
local PetData, Ground = require(RS.Shared.PetData), require(RS.Shared.Ground)
local Rig, Animator = require(C.Rig), require(C.Animator)
local bad = 0
for _, id in PetData.order do
	local rig = Rig.new(id, 8)
	local feet = {}
	for i, n in rig.nodes do
		if string.match(n.name, "^Leg%a+3$") and Ground[id].low[n.name] then
			table.insert(feet, { i = i, name = n.name, q = Ground[id].low[n.name] })
		end
	end
	local floor = CFrame.identity
	local place = rig.place
	rig.place = function(self, at, ...)
		floor = at
		return place(self, at, ...)
	end
	local function world(i)
		local n = rig.nodes[i]
		local own = n.rot + n.offset.Position
		return if n.parent then world(n.parent) * own else own
	end
	local worst, when, who = 0, 0, ""
	for n = 1, 360 do
		local t = n / 60
		local j = t % 1.6
		local a = rig.anim
		a.tau = if j > 0.5 and j < 1.4 then (j - 0.5) / 0.9 * 3 - 1 else nil
		a.up = if a.tau and a.tau > 0 and a.tau < 1 then 28 * a.tau * (1 - a.tau) else 0
		Animator.step(rig, 1 / 60, CFrame.new(0, a.up, -t * 80), "run", 80)
		if t > 1.6 then
			for _, f in feet do
				local w = floor * world(f.i)
				for _, q in f.q do
					local y = (w * (Vector3.new(q[1], q[2], q[3]) * rig.scale)).Y
					if y < worst then
						worst, when, who = y, a.tau or 9, f.name
					end
				end
			end
		end
	end
	if worst < -0.03 * 8 then
		bad += 1
		print(string.format("ниже %s %.3f роста, фаза %.2f, %s", id, -worst / 8, when, who))
	end
end
print("под дорогу уходят", bad)
