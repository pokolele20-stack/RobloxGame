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
			-- Хвост: настоящая цепочка из 15 точек, привязана к витку у шеи. Её тянет вниз и сносит ветер, сквозь тело, руки и ноги она не проходит.
			local V3 = Vector3.new
			local ring = head.CFrame * CFrame.new(0, -head.Size.Y / 2 - 0.3, 0)
			local pin = (ring * CFrame.new(if who == "pal" then V3(0.42, -0.05, -0.5) else V3(0.42, -0.05, 0.5))).Position
			local out = ring:VectorToWorldSpace(if who == "pal" then V3(0.64, 0, -0.77) else V3(0.64, 0, 0.77))
			local move = if w.neck and dt > 0 then (pin - w.neck) / dt else Vector3.zero
			if move.Magnitude > 260 then move, w.rope = Vector3.zero, nil end -- переставили
			w.neck = pin
			w.wind = (w.wind or move):Lerp(move, 1 - math.exp(-dt * 8))
			local boxes = {}
			for name, fat in { UpperTorso = 0.14, LowerTorso = 0.14, Head = 0.12, LeftUpperArm = 0.08, RightUpperArm = 0.08, LeftLowerArm = 0.08, RightLowerArm = 0.08, LeftUpperLeg = 0.1, RightUpperLeg = 0.1, LeftLowerLeg = 0.1, RightLowerLeg = 0.1 } do
				local part = m:FindFirstChild(name)
				if part then boxes[#boxes + 1] = { cf = CFrame.new(part.Position - pin) * part.CFrame.Rotation, h = part.Size / 2 + V3(fat, fat, fat) } end
			end
			local egg = nil -- и сквозь яйцо в руках тоже
			for _, g in Rig.root:GetChildren() do if string.sub(g.Name, 1, 9) == "hot_shell" then local core = g:FindFirstChild("Core", true) or (g:FindFirstChildWhichIsA("PointLight", true) or {}).Parent if core and core.Transparency < 1 then egg = CFrame.new(core.Position - pin) * core.CFrame.Rotation end end end
			local N, LINK = 14, 0.2
			local rope = w.rope
			if not rope then
				rope = {}
				for i = 0, N do local p = out * (0.25 * math.min(i, 2)) + V3(0, -LINK * i, 0) rope[i] = { p = p, o = p } end
				w.rope = rope
			end
			local h = 1 / 240
			local steps = math.clamp(math.round(dt / h), 0, 24)
			local air = -w.wind * (if who == "pal" then 1.1 else 1.7) -- друг сидит за спиной каюра: ветра меньше
			if air.Magnitude > 150 then air = air.Unit * 150 end
			for k = 1, steps do
				local now = tapeClock - dt + dt * k / steps
				for i = 1, N do
					local q = rope[i]
					local u = i / N
					local gust = air.Magnitude * 0.55 * u * V3(math.sin(now * 13 - u * 5), math.sin(now * 17 - u * 6 + 1), math.cos(now * 11 - u * 5) * 0.4)
					local a = V3(0, -78, 0) + air + gust
					local nextp = q.p + (q.p - q.o) * 0.965 + a * (h * h)
					q.o, q.p = q.p, nextp
				end
				rope[0].p = Vector3.zero
				for _ = 1, 8 do
					for i = 1, N do
						local A, B = rope[i - 1], rope[i]
						local d = B.p - A.p
						local off = d * (1 - LINK / math.max(d.Magnitude, 1e-4))
						if i == 1 then B.p -= off else A.p += off * 0.5 B.p -= off * 0.5 end
					end
					for i = 2, N do -- лента не складывается пополам
						local A, B = rope[i - 2], rope[i]
						local d = B.p - A.p
						if d.Magnitude < LINK * 1.6 and d.Magnitude > 1e-3 then local f = d.Unit * (LINK * 1.6 - d.Magnitude) * 0.25 if i > 2 then A.p -= f end B.p += f end
					end
					for i = 1, N do
						local q = rope[i]
						for _, b in boxes do
							local r = b.cf:PointToObjectSpace(q.p)
							local x, y, z = b.h.X - math.abs(r.X), b.h.Y - math.abs(r.Y), b.h.Z - math.abs(r.Z)
							if x > 0 and y > 0 and z > 0 then
								local push = if z <= x and z <= y then V3(0, 0, if r.Z < 0 then -z else z) elseif x <= y then V3(if r.X < 0 then -x else x, 0, 0) else V3(0, if r.Y < 0 then -y else y, 0)
								q.p += b.cf:VectorToWorldSpace(push)
								q.o = q.o:Lerp(q.p, 0.3) -- трение о ткань
							end
						end
						if egg then
							local r = egg:PointToObjectSpace(q.p) / V3(1.05, 1.2, 1.05)
							if r.Magnitude < 1 and r.Magnitude > 0.01 then q.p = egg * (r.Unit * V3(1.05, 1.2, 1.05)) q.o = q.o:Lerp(q.p, 0.3) end
						end
					end
				end
			end
			local cloth, tail = w.cloth, w.tail
			w.tail = {}
			Kit.wear(w, { model = m, root = m.HumanoidRootPart }, pin, Vector3.zero)
			w.tail = tail
			local flat = out -- куда лента лицом: у шеи наружу, дальше без скручивания
			for i, part in tail do
				local a, b = pin + rope[i - 1].p, pin + rope[i].p
				local go = b - a
				local dir = if go.Magnitude > 1e-3 then go.Unit else -Vector3.yAxis
				flat = flat - dir * flat:Dot(dir)
				flat = if flat.Magnitude > 0.05 then flat.Unit else dir:Cross(Vector3.xAxis).Unit
				part.Size = Vector3.new(0.62, 0.12, math.max(0.05, go.Magnitude) * 1.25)
				table.insert(Rig.moveParts, part)
				table.insert(Rig.moveFrames, CFrame.fromMatrix(a:Lerp(b, 0.5), flat:Cross(-dir), flat, -dir))
			end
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
		for _, m in Rig.root:GetChildren() do if string.sub(m.Name, 1, 9) == "hot_shell" then local l = m:FindFirstChildWhichIsA("PointLight", true) if l then local p = l.Parent.Position f.hot = { r3(p.X), r3(p.Y), r3(p.Z), r3(l.Brightness), l.Range, l.Color:ToHex() } end end end -- свет яйца
		if crew and crew.frame then f.sl = { crew.frame:GetComponents() } end
		if G.rig then f.gid = ids[G.rig.model] end
	end
end
