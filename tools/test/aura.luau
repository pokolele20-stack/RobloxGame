-- Сияния ступеней: новый код против прежнего, кость за костью, и цена кадра. Нужно место, где рядом с Client лежит ClientOld.
local Scripts = game:GetService("StarterPlayer").StarterPlayerScripts
_G.TestEnv = _G.TestEnv or { player = { attrs = {}, GetAttribute = function() end }, players = {}, view = Vector2.new(1280, 720), gui = Instance.new("Folder") }
local function play(side, tier, pace)
	local f = Scripts[side]
	local Rig, Aura, Animator = require(f.Rig), require(f.Aura), require(f.Animator)
	math.randomseed(3)
	local rig = Rig.new("storm_wolf", 9, nil, "normal", "storm_wolf")
	local a = Aura.new(rig, tier) :: any
	a.rnd = Random.new(5)
	local out, spent, junk, count = {}, 0, 0, 0
	for n = 1, 400 do
		local at = CFrame.new(3 * math.sin(n / 40), 0, -n * pace / 60) * CFrame.Angles(0, 0.3 * math.sin(n / 30), 0);
		(workspace.CurrentCamera :: Camera).CFrame = at * CFrame.new(0, 12, 30)
		Animator.step(rig, 1 / 60, at, if pace > 0 then "run" else "idle", pace)
		local g, c = gcinfo(), os.clock()
		Aura.update(1 / 60)
		spent += os.clock() - c
		g = gcinfo() - g
		if g >= 0 then junk += g count += 1 end
		table.clear(Rig.moveParts) table.clear(Rig.moveFrames)
		local row = {}
		for _, fx in a.fx do for _, node in fx.nodes do table.insert(row, node.bone.Transform) table.insert(row, node.world) end end
		out[n] = row
	end
	rig:destroy() Aura.update(1 / 60) task.wait()
	return out, spent / 400 * 1e6, junk / count
end
for _, tier in { "lucky", "mythic", "haunted", "apocalyptic", "cosmic", "celestial", "shadow", "eternal" } do
	for _, pace in { 0, 120 } do
		local a, ca, ja = play("ClientOld", tier, pace)
		local b, cb, jb = play("Client", tier, pace)
		local worst = 0
		for n, row in a do for i, cf in row do
			local to = b[n][i]
			worst = math.max(worst, (cf.Position - to.Position).Magnitude / 9, (cf.LookVector - to.LookVector).Magnitude, (cf.UpVector - to.UpVector).Magnitude)
		end end
		print(string.format("%-12s %3d: %.0f -> %.0f мкс, мусор %.1f -> %.1f КБ, расхождение %.6f", tier, pace, ca, cb, ja, jb, worst))
	end
end
return 1
