-- Фазы движения: 4 момента цикла в ряд, по строке на питомца.
local Animator, Party = mod("Animator"), mod("Party")
env.view = Vector2.new(1400, 900)
char:Destroy() for _, c in WS:GetChildren() do if c:IsA("BasePart") and c.ClassName ~= "Terrain" then c:Destroy() end end
local cam = WS.CurrentCamera
local function sheet(name, rows, moods, speed)
	local rigs = {}
	for r, id in rows do
		for k, mood in moods do
			local rig = if id == "yeti" then Rig.new("yeti", 8) else Party.petRig(id, "normal", 6.5)
			local at = CFrame.new((k - (#moods + 1) / 2) * 13, 0, (r - (#rows + 1) / 2) * 11) * CFrame.Angles(0, 2.1, 0)
			for _ = 1, 30 + (if type(speed) == "table" then speed[k] else k * 3) do Animator.step(rig, 1 / 30, at * CFrame.new(0, 0, 0), mood, 70) end
			table.insert(rigs, rig)
		end
	end
	Rig.flush()
	cam.CFrame = CFrame.lookAt(Vector3.new(0, 46, 58), Vector3.new(0, 0, 3)) cam.FieldOfView = 45
	shot(name, "3d")
	for _, r in rigs do r:destroy() end
end
local run = { "run", "run", "run", "run", "run" }
sheet("a1", { "snow_bunny", "penguin", "capybara", "red_fox" }, run)
sheet("a2", { "fawn", "grey_wolf", "crystal_ram", "frost_kitsune" }, run)
sheet("a3", { "crystal_dragon", "candy_mammoth", "yeti" }, run)
sheet("a4", { "red_fox", "crystal_dragon", "yeti" }, { "idle", "panic", "air", "trip", "joy" })
return done()
