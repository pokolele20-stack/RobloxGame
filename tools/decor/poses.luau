-- Позы зверей двора движениями самой игры (YardLife), каталог предметов и человек. ARG: каталог или номер порции зверей.
local arg = "--ARG"
local Acting, Life, Party, Rules = mod("Acting"), mod("YardLife"), mod("Party"), require(Shared.Yard)
local V3, CF, pi = Vector3.new, CFrame.new, math.pi
local Enc = game:GetService("EncodingService")
local function pack(o)
	return buffer.tostring(Enc:Base64Encode(Enc:CompressBuffer(buffer.fromstring(H:JSONEncode(o)), Enum.CompressionAlgorithm.Zstd, 9)))
end
local function r4(c) local w = { c:GetComponents() } for i = 1, 12 do w[i] = math.floor(w[i] * 1e4 + 0.5) / 1e4 end return w end
if arg == "kit" then
	local out = {}
	for _, m in RS.Models:GetChildren() do
		if not m:IsA("Model") or m:GetAttribute("Skin") or #m:GetChildren() > 60 then continue end
		local one = Rig.static(m.Name, nil, CFrame.identity)
		local list = {}
		for _, p in one:GetDescendants() do
			if p:IsA("BasePart") then table.insert(list, { (if p:IsA("MeshPart") then (if p.TextureID == "" then "t:" else "m:") else "b:") .. m.Name .. "/" .. p.Name, r4(p.CFrame), { p.Size.X, p.Size.Y, p.Size.Z }, p.Color:ToHex(), p.Transparency, p.Material == Enum.Material.Neon and 1 or 0 }) end
		end
		one:Destroy()
		out[m.Name] = list
	end
	return pack(out)
end
if arg == "man" then
	--DRESS
	local out = {}
	local look = Instance.new("HumanoidDescription")
	for part, hex in { Head = "F5CD30", LeftArm = "F5CD30", RightArm = "F5CD30", Torso = "1D74D8", LeftLeg = "2B3A67", RightLeg = "2B3A67" } do look[part .. "Color"] = Color3.fromHex(hex) end
	local POSE = {
		stand = { Shoulder = 0.05, Elbow = 0.15 },
		carry = { Shoulder = 1.45, Elbow = 0.35, LHip = 0.45, LKnee = -0.35, RHip = -0.35, RKnee = -0.5 },
		hold = { Shoulder = 1.45, Elbow = 0.35 },
		up = { Shoulder = 2.75, Elbow = 0.2, LHip = 0.35, LKnee = -0.3, RHip = -0.3, RKnee = -0.45 },
		sit = { Shoulder = 0.7, Elbow = 0.6, Hip = 1.5, Knee = -1.5 },
		point = { LShoulder = 0.05, RShoulder = 1.5, Elbow = 0.1 },
		walk = { LShoulder = -0.5, RShoulder = 0.6, Elbow = 0.5, LHip = 0.5, LKnee = -0.3, RHip = -0.4, RKnee = -0.5 },
		drop = { Shoulder = 1.0, Elbow = 0.1, Waist = -0.25, Hip = 0.35, Knee = -0.45 },
	}
	for name, pose in POSE do
		local m = Dressed(look, Enum.HumanoidRigType.R15)
		m.Parent = WS
		m.HumanoidRootPart.Anchored = true
		m.HumanoidRootPart.CFrame = CFrame.identity
		for _, o in m:GetDescendants() do
			if not o:IsA("AnimationConstraint") and not (o:IsA("Motor6D")) then continue end
			local a = 0
			for key, v in pose do
				local side, joint = string.match(key, "^([LR]?)(%u%l+)$")
				if string.find(o.Name, joint) and (side == "" or string.find(o.Name, side == "L" and "Left" or "Right")) then a = v end
			end
			if o:IsA("AnimationConstraint") then
				local at = CF(o.Attachment0.CFrame.Position)
				local w = Instance.new("Motor6D")
				w.C0, w.C1, w.Part0, w.Part1 = at * CFrame.Angles(a, 0, 0) * at:Inverse() * o.Attachment0.CFrame, o.Attachment1.CFrame, o.Attachment0.Parent, o.Attachment1.Parent
				w.Parent = o.Parent o:Destroy()
			else
				local at = CF(o.C0.Position) o.C0 = at * CFrame.Angles(a, 0, 0) * at:Inverse() * o.C0
			end
		end
		for _, p in m:GetDescendants() do if p:IsA("BasePart") then p.Anchored = p.Name == "HumanoidRootPart" end end
		task.wait()
		local list = {}
		local low = 1e9
		for _, p in m:GetDescendants() do if p:IsA("BasePart") then low = math.min(low, (p.CFrame * CF(0, -p.Size.Y / 2, 0)).Y) end end
		for _, p in m:GetDescendants() do
			if p:IsA("BasePart") and p.Transparency < 1 then
				table.insert(list, { p.Name, r4(p.CFrame - V3(0, low, 0)), { p.Size.X, p.Size.Y, p.Size.Z }, p.Color:ToHex(), p.ClassName .. (if p:IsA("Part") then "." .. p.Shape.Name else ""), p.Parent.Name })
			end
		end
		out[name] = list
		m:Destroy()
	end
	return pack(out)
end
local ALL = {
	{ "storm_wolf", "sun_lion", "night_panther", "frost_jerboa", "snow_markhor", "leaf_pangolin" },
	{ "frost_mammoth", "moss_shoebill", "phoenix", "candy_baku", "grove_tortoise", "ember_tarsier" },
	{ "yeti_king", "moon_moth", "frost_narwhal", "spirit_stag", "lava_babirusa", "shroom_armadillo" },
}
local yard: any = { base = CF(0, -Rules.FLOOR, 0), plot = 1, pets = {}, by = {}, cue = function() end }
local function eye(p) return { rig = { node = function() return { Position = p } end } } end
local still = { { 0, 0, 0, yaw = 0 }, { 60, 0, 0, yaw = 0 } }
local function leap(high, far) return { { 0, 0, far / 2, yaw = 0 }, { 1, 0, far / 2, yaw = 0 }, { 1.8, 0, -far / 2, "leap", how = "leap", high = high, yaw = 0, sink = 0.2 }, { 3, 0, -far / 2, yaw = 0 } } end
local function go(how, v) return { { 0, 0, v * 2, yaw = 0 }, { 4, 0, -v * 2, how, how = how, yaw = 0 }, { 6, 0, -v * 4, how, how = how, yaw = 0 } } end
-- имя: путь, движения, в какие секунды снять, куда смотрит
local POSE = {
	idle = { still, {}, { 1.5 }, V3(0, 5, -20) },
	left = { still, {}, { 1.5 }, V3(-14, 5, -12) },
	right = { still, {}, { 1.5 }, V3(14, 5, -12) },
	up = { still, {}, { 1.5 }, V3(3, 22, -14) },
	lie = { still, { { "yard_lie", 0, 9.4, 1, 1 }, { "yard_doze", 1, 7.4, 1, 1 } }, { 4.7 } },
	rest = { still, { { "yard_lie", 0, 9.4, 1, 1 } }, { 4.7 }, V3(-10, 6, -14) },
	eat = { still, { { "yard_eat", 0, 4.1, 1, 1 } }, { 1.2, 1.35 } },
	rear = { still, { { "rear", 0, 3.1, 1.1, 1 } }, { 1.3, 1.7 } },
	howl = { still, { { "howl", 0, 3.4, 1.1, 1 } }, { 2 } },
	dig = { still, { { "yard_dig", 0, 1.7, 1, 1 } }, { 0.7, 0.9 } },
	stretch = { still, { { "yard_stretch", 0, 2, 1, 1 } }, { 0.8 } },
	listen = { still, { { "yard_listen", 0, 2.4, 1, 1 } }, { 0.8 } },
	bow = { still, { { "bow", 0, 1.7, 1.2, 1 } }, { 0.75 } },
	sniff = { still, { { "yard_sniff", 0, 1.6, 1.2, 1 } }, { 0.8 } },
	stomp = { still, { { "stomp", 0, 1.3, 1, 1 } }, { 0.6 } },
	crouch = { still, { { "crouch", 0, 1.4, 1, 1 } }, { 0.7 } },
	run = { go("run", 13), {}, { 1.9, 2, 2.1, 2.2 } },
	walk = { go("walk", 4), {}, { 1.9, 2.1, 2.3 } },
	leap = { leap(4, 15), {}, { 1.25, 1.4, 1.55 } },
}
local out, parents, sizes = {}, {}, {}
for _, s in ALL[tonumber(arg)] do
	out[s] = {}
	local rig0 = Party.petRig(s, "normal", Party.reach({ s = s, m = "normal", level = 10 }, 6, 0.55), nil, nil)
	local up = {} for i, n in (rig0 :: any).nodes do up[n.name] = if n.parent then (rig0 :: any).nodes[n.parent].name else "" end
	parents[s], sizes[s] = up, { rig0.height, rig0.size.X, rig0.size.Y, rig0.size.Z }
	rig0:destroy()
	local function film(name, path, moves, times, look, raw)
		local rig = Party.petRig(s, "normal", Party.reach({ s = s, m = "normal", level = 10 }, 6, 0.55), nil, nil)
		local list = {} for _, m in moves do table.insert(list, { name = m[1], at = m[2], time = m[3], k = m[4], dir = m[5] }) end
		yard.by.x = if look then eye(look) else nil
		local part = { moves = {}, look = { { 0, if look then "x" else "", 0.95 } }, hello = {}, watch = {}, cues = {}, raw = raw }
		local pet = Life.wrap(yard, "visit", rig, Acting.path(path), list, part :: any, function(t) return t end)
		pet.role = "none"
		local t, n = times[1] - 1.6, 1
		while n <= #times do
			t += 1 / 30
			if t < 0 then pet.c = 0 Life.step(yard, pet, 1 / 30, 0, false, nil, "") pet.c = 0 else Life.step(yard, pet, 1 / 30, t, false, nil, "") end
			Rig.flush()
			if t >= times[n] then
				local d = {} dumpParts(rig.model.Parent, d, nil)
				local one for _, q in d do if q[1] == "s:" .. rig.model.Name then one = q end end
				for k, w in one[2] do for i = 1, 12 do w[i] = math.floor(w[i] * 1e3 + 0.5) / 1e3 end end
				out[s][name .. (if #times > 1 then tostring(n) else "")] = one
				n += 1
			end
		end
		rig:destroy()
		for _, o in Rig.root:GetChildren() do if o:IsA("Model") and o:GetAttribute("Skin") then o:Destroy() end end
	end
	for name, q in POSE do
		local ok, why = pcall(film, name, q[1], q[2], q[3], q[4], nil)
		if not ok then print(s, name, why) end
	end
end
return pack({ poses = out, parents = parents, sizes = sizes })
