-- Бег на дорожке без рывков: каждый зверь бежит 6 с на месте в темпе лагеря, 60 кадров в секунду. Рывок это скачок скорости кости за один кадр.
-- RBX_VERSION=$(cat out/draft) bash tools/roblox/run_luau.sh tools/test/loop.luau
local RS = game:GetService("ReplicatedStorage")
local Client = game:GetService("StarterPlayer").StarterPlayerScripts.Client
local gui = Instance.new("Folder") gui.Parent = workspace
_G.TestEnv = { player = { UserId = 1, LocaleId = "en-us", GetAttribute = function() return nil end }, gui = gui, players = {}, view = Vector2.new(1280, 720) }
local Rig, Party, Animator = require(Client.Rig), require(Client.Party), require(Client.Animator)
local PetData = require(RS.Shared.PetData)
local out, bad = {}, 0
for id, pet in PetData.pets do
	local rig = Party.petRig(id, "normal", 9)
	local last, vel = {}, {}
	local pace = math.clamp(rig.height * 2, 12, 24)
	local top, bone, at, sum, n, wrap = 0, "", 0, 0, 0, 0
	local phase = 0
	for f = 1, 360 do
		Animator.step(rig, 1 / 60, CFrame.identity, "run", pace)
		local p = rig.anim.phase
		local loop = p < phase
		phase = p
		for _, node in rig.nodes do
			local now = node.world.Position / rig.height
			local v = last[node.name] and now - last[node.name]
			if v and vel[node.name] and f > 60 then
				local jump = (v - vel[node.name]).Magnitude
				sum += jump n += 1
				if loop then wrap = math.max(wrap, jump) end
				if jump > top then top, bone, at = jump, node.name, p end
			end
			last[node.name], vel[node.name] = now, v
		end
	end
	if top > 0.1 then bad += 1 end
	table.insert(out, { top, string.format("%-22s %-8s рывок %.3f роста (%s, фаза %.2f), на повторе %.3f, обычно %.4f", id, rig.gait or "", top, bone, at, wrap, sum / n) })
	rig:destroy()
end
table.sort(out, function(a, b) return a[1] > b[1] end)
local text = {}
for _, r in out do table.insert(text, r[2]) end
return table.concat(text, "\n") .. "\nрывков больше 0,1 роста: " .. bad
