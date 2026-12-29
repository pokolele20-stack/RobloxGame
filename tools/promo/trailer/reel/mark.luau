-- Дописывается после rec.luau: пометки для монтажа, шарфы героев и лица. reel/rec.sh ставит FPS = 60 и SOLID.
local ReelDeep = {}
do
	local Kit = mod("IntroKit")
	local worn = {} -- [модель] = одежда
	local mates = Instance.new("Folder") mates.Name = "ReelWear" mates.Parent = WS
	local GREEN, LIGHT = Color3.fromHex("8E4DFF"), Color3.fromHex("FFE26A")
	local Party, crew = mod("Party"), nil
	do local old = Party.new Party.new = function(...) crew = old(...) return crew end end
	local G = mod("Guard")
	local function heads()
		local out = {}
		for _, m in WS:GetDescendants() do if m:IsA("Model") and m:GetAttribute("Who") and m:FindFirstChild("Head") then out[m] = m:GetAttribute("Who") end end
		return out
	end
	local was = 0
	-- Шарф: конец висит на пружине, его сносит ход и ветер.
	_G.ReelWear = function()
		local dt = tapeClock - was
		was = tapeClock
		local seen = heads()
		for m, w in worn do if not seen[m] then for _, l in { w.cloth, w.tail } do for _, p in l do p:Destroy() end end if w.rig then w.rig:destroy() end worn[m] = nil end end
		for m, who in seen do
			local head = m.Head
			local hide = m.HumanoidRootPart.Position.Y < -200 or head.Transparency >= 1 or head.LocalTransparencyModifier >= 1
			local w = worn[m]
			if not w then
				w = Kit.dress(mates)
				w.rig = w.hat
				if who == "pal" then
					w.hat:destroy() w.hat, w.rig = { place = function() end }, nil
					for i, p in w.cloth do p.Color = GREEN end
					for i, p in w.tail do p.Color = if i % 4 == 0 then LIGHT else GREEN end
				end
				worn[m] = w
				w.at, w.vel = nil, Vector3.zero
			end
			local neck = (head.CFrame * CFrame.new(0, -head.Size.Y / 2 - 0.3, 0.6)).Position
			local move = if w.neck and dt > 0 then (neck - w.neck) / dt else Vector3.zero
			if move.Magnitude > 260 then move, w.at = Vector3.zero, nil end -- переставили
			w.neck = neck
			w.wind = (w.wind or move):Lerp(move, 1 - math.exp(-dt * 6))
			local pull = -w.wind * 0.03
			if pull.Magnitude > 2.6 then pull = pull.Unit * 2.6 end
			local gust = Vector3.new(math.sin(tapeClock * 11), math.sin(tapeClock * 14 + 1) * 1.3, math.cos(tapeClock * 9)) * 0.12 * pull.Magnitude
			local goal = neck + head.CFrame.LookVector * -0.5 + Vector3.new(0, -1.9 + 0.55 * pull.Magnitude, 0) + pull + gust
			w.at = w.at or goal
			w.at += move * dt
			local n = math.max(1, math.ceil(dt * 240))
			for _ = 1, n do local h = dt / n w.vel += ((goal - w.at) * 130 - w.vel * 13) * h w.at += w.vel * h end
			local far = w.at - neck
			if far.Magnitude > 3.1 then w.at = neck + far.Unit * 3.1 end
			Kit.wear(w, { model = m, root = m.HumanoidRootPart }, w.at, Vector3.new(0, -0.28, 0), nil, 0.05 * pull.Magnitude)
			if hide then for _, l in { w.cloth, w.tail } do for _, p in l do p.LocalTransparencyModifier = 1 end end if w.rig then for _, p in w.rig.model:GetDescendants() do if p:IsA("BasePart") then p.LocalTransparencyModifier = 1 end end end
			else Kit.fade(w, 0) end
		end
		Rig.flush()
	end
	local FACS = { "JawDrop", "LeftLipCornerPuller", "RightLipCornerPuller", "LeftLipStretcher", "LeftLipCornerDown", "Corrugator", "LeftOuterBrowRaiser", "LeftInnerBrowRaiser", "LeftEyeClosed", "RightEyeClosed", "EyesLookLeft", "EyesLookRight", "EyesLookUp", "EyesLookDown", "LeftEyeUpperLidRaiser", "LeftCheekRaiser", "Funneler" }
	_G.ReelMark = function(f, ids)
		f.t = math.floor(tapeClock * 1e4 + 0.5) / 1e4
		f.face = {}
		for m, who in heads() do
			local id = ids[m.Head]
			if id then local fc, v = m.Head:FindFirstChildOfClass("FaceControls"), {}
				for _, k in if fc then FACS else {} do local n = r3(fc[k]) if n ~= 0 then v[k] = n end end
				f.face[tostring(id)] = { who = who, v = v } end
		end
		if s then f.z = { r3(s.d), r3(s.x), r3(s.y), r3(s.v), r3(s.lead), r3(G.d), r3(G.x) } end
		if crew and crew.frame then f.sl = { crew.frame:GetComponents() } end
		if G.rig then f.gid = ids[G.rig.model] end
	end
end
