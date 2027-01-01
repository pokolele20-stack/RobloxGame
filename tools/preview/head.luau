-- Прогон клиента в облаке Roblox: настоящие классы и типы, вместо кадра — выгрузка деталей и интерфейса в JSON.
-- Сцена (tools/preview/scenes/*.luau) дописывается ниже и вызывает shot(имя).
local RS, H, Lighting = game:GetService("ReplicatedStorage"), game:GetService("HttpService"), game:GetService("Lighting")
local WS = game:GetService("Workspace")
local Net = require(RS.LihFolk.Net)
local answers = { Setting = {} } -- подсказки сцены отмечают себя показанными: без ответа всплывала красная строка об отказе
Net.Request = function(name, ...) local a = answers[name] if type(a) == "function" then return a(...) end return a and { ok = true, data = a } or (print("нет ответа", name) and nil) or { ok = false, code = "Stub" } end
Net.On, Net.Send = function() end, function() end
local gui = Instance.new("Folder") gui.Name = "TestGui" gui.Parent = WS
local char = Instance.new("Model") char.Name = "Me"
local function limb(n, s, y, x, z, c) local p = Instance.new("Part") p.Name = n p.Size = s p.Anchored = true p.CFrame = CFrame.new(x, y, z) p.Color = c p.Material = "SmoothPlastic" p.Parent = char return p end
local root = limb("HumanoidRootPart", Vector3.new(2, 2, 1), 3, 0, 0, Color3.new(1, 1, 1)) root.Transparency = 1
local body = { limb("Torso", Vector3.new(2, 2, 1), 3, 0, 0, Color3.fromHex("2F7BFF")), limb("Head", Vector3.new(1.3, 1.3, 1.3), 4.7, 0, 0, Color3.fromHex("FFD8A8")),
	limb("L", Vector3.new(0.9, 0.9, 2), 2.2, -0.5, -1.2, Color3.fromHex("2B2B4A")), limb("R", Vector3.new(0.9, 0.9, 2), 2.2, 0.5, -1.2, Color3.fromHex("2B2B4A")) }
Instance.new("Humanoid", char)
char.Parent = WS
local function person(name, attrs, character)
	return { Name = name, DisplayName = name, UserId = 1, LocaleId = "en-us", Character = character, attrs = attrs,
		FindFirstChild = function() end, GetAttribute = function(self, k) return self.attrs[k] end, GetAttributeChangedSignal = function() return Instance.new("BindableEvent").Event end, CharacterAdded = Instance.new("BindableEvent").Event }
end
local me = person("Игрок", {}, char)
local born = Instance.new("BindableEvent") me.CharacterAdded = born.Event
local env = { player = me, gui = gui, players = { me }, view = Vector2.new(1280, 720) }
_G.TestEnv = env
WS:SetAttribute("Window", 9) WS:SetAttribute("WindowEnds", os.time() + 432) WS:SetAttribute("TrackSeed", 76)
local Client = game:GetService("StarterPlayer").StarterPlayerScripts.Client
local function mod(n) return require(Client[n]) end
local Shared = RS.Shared
local PetData, Balance = require(Shared.PetData), require(Shared.Balance)
local Zones = require(Shared.Zones)
local function state(o)
	local s = { speed = 0, rate = 1, best = 0, tread = 1, up = {}, rebirths = 0, pets = {}, team = {}, slots = 3, index = {}, nests = {}, nestSlots = 3, boosts = {},
		quests = {}, intro = true, runs = 5, hatched = 5, items = {}, coins = 0, coinMult = 1, luck = 1, freeRevive = false, calls = 0, friends = 0, settings = {}, purchases = {},
		sleds = { sled_start = true }, sled = "sled_start", pity = { 0, 0, 0 }, journey = { Step = 1, Have = 0 }, wild = {}, sold = {}, gifts = {} }
	for k, v in o do s[k] = v end
	local list, seen = {}, {}
	for _, uid in s.team do table.insert(list, s.pets[uid].s .. ":" .. s.pets[uid].m .. ":" .. PetData.level(s.pets[uid].x or 0) .. (if s.pets[uid].g then ":" .. s.pets[uid].g else "")) end
	s.species = 0
	for key in s.index do local k = string.match(key, "[%w_]+") if not seen[k] then seen[k] = true s.species += 1 end end
	local nests = {}
	for _, n in s.nests do table.insert(nests, n.egg .. "@" .. n.at) end
	me.attrs = { Plot = 1, Team = table.concat(list, ","), Nests = table.concat(nests, ","), NestSlots = s.nestSlots, Tread = s.tread, Sled = s.sled, Rebirths = s.rebirths, Speed = s.speed, Coins = s.coins, Rate = s.rate, Best = s.best, Joined = os.time() - 400, PaidRandomAllowed = true }
	s.stats = Balance.runStats(s.speed, s.up, Balance.bestSled(s.sleds))
	s.world = s.world or math.max(Zones.ready(s.speed), Zones.indexAt(s.best)) return s
end
local r3 = function(n) return math.floor(n * 100 + 0.5) / 100 end
local shots = {}
-- Обратный поворот костей в покое: у исходной модели он свой после каждой выгрузки.
local rests = {}
local function rest(p)
	local id = string.match(p:GetAttribute("Look") or "", "^[%w_]+")
	local r = rests[id]
	if not r then
		r = {} rests[id] = r
		local source = RS.Models:FindFirstChild(PetData.pets[id] and PetData.pets[id].model or id) or RS.Models[p.Name]
		for _, b in source:GetDescendants() do if b:IsA("Bone") then r[b.Name] = b.WorldCFrame.Rotation:Inverse() end end
	end
	return r
end
-- Перелив картинки слева направо: цвета и прозрачность краёв (сияние в небе).
local function fade(o)
	local g = o:FindFirstChildWhichIsA("UIGradient")
	return g and { g.Color.Keypoints[1].Value:ToHex(), g.Color.Keypoints[2].Value:ToHex(), g.Transparency.Keypoints[1].Value, g.Transparency.Keypoints[2].Value }
end
-- Лучи, картинки, пятна, частицы и лампы: одной строкой в список. Возвращает правду, если вещь из таких.
local function dumpArt(p, list)
	if p:IsA("Beam") and p.Enabled and (p.CurveSize0 ~= 0 or p.CurveSize1 ~= 0) then -- гнутая лента с картинкой: точки обоих краёв и прозрачность в каждой
		local m, n, eye = p.Attachment0.WorldCFrame, p.Attachment1.WorldCFrame, WS.CurrentCamera.CFrame.Position
		local a, d = m.Position, n.Position
		local b, c = a + m.RightVector * p.CurveSize0, d - n.RightVector * p.CurveSize1
		local pts, seen, keys = {}, {}, p.Transparency.Keypoints
		for i = 0, 8 do
			local u = i / 8 local v = 1 - u
			local at = a * v ^ 3 + b * (3 * v * v * u) + c * (3 * v * u * u) + d * u ^ 3
			local way = (b - a) * (v * v) + (c - b) * (2 * v * u) + (d - c) * (u * u)
			local side = way:Cross(eye - at).Unit * (p.Width0 + (p.Width1 - p.Width0) * u) / 2
			for _, w in { at - side, at + side } do table.insert(pts, r3(w.X)) table.insert(pts, r3(w.Y)) table.insert(pts, r3(w.Z)) end
			table.insert(seen, r3(keys[1].Value + (keys[#keys].Value - keys[1].Value) * u))
		end
		table.insert(list, { "belt", pts, seen, p.Color.Keypoints[1].Value:ToHex(), 0, p.Texture, p.Color.Keypoints[#p.Color.Keypoints].Value:ToHex() })
		return true
	end
	if p:IsA("Beam") and p.Enabled then -- луч смотрит на камеру: четыре угла, цвет и прозрачность по длине
		local a, b, eye, ends = p.Attachment0.WorldPosition, p.Attachment1.WorldPosition, WS.CurrentCamera.CFrame.Position, {}
		for i, at in { a, b } do
			local side = (b - a):Cross(eye - at).Unit * (i == 1 and p.Width0 or p.Width1) / 2
			for _, v in { at - side, at + side } do table.insert(ends, v.X) table.insert(ends, v.Y) table.insert(ends, v.Z) end
		end
		local keys = {} for _, k in p.Transparency.Keypoints do table.insert(keys, { k.Time, k.Value }) end
		table.insert(list, { "ray", ends, keys, p.Color.Keypoints[1].Value:ToHex(), 0, if p.Texture ~= "" then 1 else 0, p.Color.Keypoints[#p.Color.Keypoints].Value:ToHex(), if p.LightEmission < 0.5 then 1 else 0 })
		return true
	end
	-- Картинки на плоскостях, пятна лицом к камере, частицы и лампы.
	if p:IsA("SurfaceGui") and p.Name == "Art" then
		local c, s = { p.Parent.CFrame:GetComponents() }, p.Parent.Size
		for _, o in p:GetDescendants() do
			local bare = o:IsA("Frame")
			if o:IsA("ImageLabel") and o.ImageTransparency < 1 or bare then
				table.insert(list, { "img", c, { s.X, s.Y }, (if bare then o.BackgroundColor3 else o.ImageColor3):ToHex(), if bare then 0 else r3(o.ImageTransparency), if bare then "" else o.Image,
					{ o.Position.X.Scale, o.Position.Y.Scale, o.Size.X.Scale, o.Size.Y.Scale }, if bare or o.ImageRectSize.X == 0 then 0 else { o.ImageRectOffset.X, o.ImageRectOffset.Y, o.ImageRectSize.X, o.ImageRectSize.Y }, fade(o) })
			end
		end
		return true
	end
	if p:IsA("BillboardGui") and p.Name == "Art" and p.Enabled then
		local at, i = p.Parent.Position, p:FindFirstChildWhichIsA("ImageLabel")
		table.insert(list, { "spot", { at.X, at.Y, at.Z }, p.Size.X.Scale, i.ImageColor3:ToHex(), i.ImageTransparency, i.Image })
		return true
	end
	if p:IsA("ParticleEmitter") and p.Enabled and p.Rate > 0 and string.find(p.Texture, "rbxassetid") then
		local size, seen, a = {}, {}, p.Acceleration
		for _, k in p.Size.Keypoints do table.insert(size, { k.Time, k.Value, k.Envelope }) end
		for _, k in p.Transparency.Keypoints do table.insert(seen, { k.Time, k.Value }) end
		local colors = {} for _, k in p.Color.Keypoints do table.insert(colors, { k.Time, k.Value:ToHex() }) end
		local box = p.Parent:IsA("Attachment") and Vector3.zero or p.Parent.Size
		local eye = WS.CurrentCamera.CFrame.Position
		table.insert(list, { "dust", { (p.Parent:IsA("Attachment") and p.Parent.WorldCFrame or p.Parent.CFrame):GetComponents() }, { box.X, box.Y, box.Z }, { flat = p.Orientation == Enum.ParticleOrientation.VelocityPerpendicular, z = p.ZOffset, eye = { eye.X, eye.Y, eye.Z }, lock = p.LockedToPart, tex = p.Texture, size = size, seen = seen, colors = colors, life = { p.Lifetime.Min, p.Lifetime.Max }, speed = { p.Speed.Min, p.Speed.Max }, a = { a.X, a.Y, a.Z }, drag = p.Drag, rate = p.Rate, turn = { p.Rotation.Min, p.Rotation.Max }, glow = p.LightEmission } })
		return true
	end
	if p:IsA("PointLight") and p.Enabled and p.Parent:IsA("BasePart") then
		local at = p.Parent.Position
		table.insert(list, { "lamp", { at.X, at.Y, at.Z }, p.Range, p.Color:ToHex(), p.Brightness })
		return true
	end
	return false
end
-- Далёкое не снимаем: весом кадр упирается в предел ответа. Предмет уходит целиком, а не по деталям, иначе от дерева остаётся крона в небе; плиты земли до горизонта мерим от края.
local function gone(p, center)
	local model = p:FindFirstAncestorWhichIsA("Model")
	local at = if model and model ~= WS and #model:GetChildren() < 60 then model:GetPivot().Position else p.Position
	return math.min((at - center).Magnitude, (p.Position - center).Magnitude + (if p.Size.X < 8 and p.Size.Y < 8 and p.Parent.Parent and p.Parent.Parent.Name == "Live" then 0 else 1e9)) - (if p.Size.X > 500 then 700 else 0) > (env.far or 1500)
end
local function dumpParts(rootInst, list, center)
	for _, p in rootInst:GetDescendants() do
		if p:IsA("Model") and p:GetAttribute("Skin") then
			local body = p:FindFirstChildWhichIsA("MeshPart", true)
			if body and body.LocalTransparencyModifier >= 1 then continue end -- погас: закрывал собой камеру
			local bones, glow, back = {}, {}, rest(p)
			for _, b in p:GetDescendants() do
				if b:FindFirstAncestorWhichIsA("Model") ~= p then continue end -- замок висит внутри модели ворот, он пишется сам
				if b:IsA("Bone") then
					local w = { (b.TransformedWorldCFrame * back[b.Name]):GetComponents() }
					for i = 1, 12 do w[i] = math.floor(w[i] * 1000 + 0.5) / 1000 end
					bones[b.Name] = w
				elseif b:IsA("MeshPart") and b.Name ~= "Skin" and b.Transparency < 1 then glow[b.Name] = b.Color:ToHex() end
			end
			local coat = p:FindFirstChild("Skin")
			table.insert(list, { "s:" .. p.Name, bones, p:GetScale(), p:GetAttribute("Look"), if coat then r3(coat.Transparency) else 0, 0, glow }) -- пятое: полупрозрачное полотно сияния
			continue
		end
		if not p:IsA("ParticleEmitter") and p:FindFirstAncestorWhichIsA("Model") and p:FindFirstAncestorWhichIsA("Model"):GetAttribute("Skin") then continue end
		if dumpArt(p, list) then continue end
		if p:IsA("BasePart") and p.ClassName ~= "Terrain" and p.Transparency < 1 and not (center and gone(p, center)) then
			local c = { p.CFrame:GetComponents() }
			for i = 1, 3 do c[i] = r3(c[i]) end
			for i = 4, 12 do c[i] = math.floor(c[i] * 1000 + 0.5) / 1000 end
			local kind = p:IsA("MeshPart") and ((p.TextureID == "" and "t:" or "m:") .. p.Parent.Name .. "/" .. p.Name) or p:IsA("WedgePart") and "w" or p:IsA("CornerWedgePart") and "k" or (p:IsA("Part") and p.Shape == Enum.PartType.Cylinder) and "c" or (p:FindFirstChildOfClass("SpecialMesh") or p:IsA("Part") and p.Shape == Enum.PartType.Ball) and "o" or "b"
			table.insert(list, { kind, c, { r3(p.Size.X), r3(p.Size.Y), r3(p.Size.Z) }, p.Color:ToHex(), math.max(p.Transparency, p.LocalTransparencyModifier), p.Material == Enum.Material.Neon and 1 or 0 })
		end
	end
end
local function u2(u) return { u.X.Scale, u.X.Offset, u.Y.Scale, u.Y.Offset } end
local function cs(seq) local o = {} for _, k in seq.Keypoints do table.insert(o, { k.Time, k.Value:ToHex() }) end return o end
local function dumpGui(o)
	if o:IsA("GuiObject") and not o.Visible then return nil end
	if o:IsA("ScreenGui") and not o.Enabled then return nil end
	local d = { t = o.ClassName, n = o.Name, c = {} }
	if o:IsA("GuiObject") then
		d.p, d.s, d.a, d.b, d.bt, d.z, d.r, d.lo = u2(o.Position), u2(o.Size), { o.AnchorPoint.X, o.AnchorPoint.Y }, o.BackgroundColor3:ToHex(), o.BackgroundTransparency, o.ZIndex, o.Rotation, o.LayoutOrder
		d.cl = o.ClipsDescendants or nil
	elseif o:IsA("ScreenGui") then d.z = o.DisplayOrder end
	if o:IsA("ScrollingFrame") then
		-- Полоса прокрутки: направление, толщина, где бегунок и какой длины. At: докуда сцена пролистала.
		local flat, long, at = o.ScrollingDirection == Enum.ScrollingDirection.X, 0, o:GetAttribute("At") or 0
		for _, ch in o:GetChildren() do if ch:IsA("GuiObject") then long = math.max(long, if flat then ch.Position.X.Offset + ch.Size.X.Offset else ch.Position.Y.Offset + ch.Size.Y.Offset) end end
		local high = o:GetAttribute("High") or 1e9
		if long > high then d.bar, d.cp = { if flat then "X" else "Y", o.ScrollBarThickness, at / long, high / long }, if flat then { at, 0 } else { 0, at } end
	end
	if o:IsA("TextLabel") or o:IsA("TextButton") or o:IsA("TextBox") then
		d.x, d.px, d.tc, d.ax, d.ay, d.w, d.tt = o.Text, o.TextSize, o.TextColor3:ToHex(), o.TextXAlignment.Name, o.TextYAlignment.Name, o.TextWrapped, o.TextTransparency
		d.f = string.match(o.FontFace.Family, "families/(%w+)") or "Fira"
		if o:IsA("TextBox") and o.Text == "" then d.x, d.tc = o.PlaceholderText, o.PlaceholderColor3:ToHex() end
	elseif o:IsA("ImageLabel") or o:IsA("ImageButton") then
		d.i, d.it, d.ic, d.sm, d.ss = o.Image, o.ImageTransparency, o.ImageColor3:ToHex(), o.ScaleType.Name, o.SliceScale
		d.sc, d.ts = { o.SliceCenter.Min.X, o.SliceCenter.Min.Y, o.SliceCenter.Max.X, o.SliceCenter.Max.Y }, u2(o.TileSize)
		if o.ImageRectSize.X > 0 then d.ir = { o.ImageRectOffset.X, o.ImageRectOffset.Y, o.ImageRectSize.X, o.ImageRectSize.Y } end
	elseif o:IsA("ViewportFrame") then
		d.v = {} dumpParts(o, d.v)
		local cam = o.CurrentCamera
		d.cam = { { cam.CFrame:GetComponents() }, cam.FieldOfView }
	elseif o:IsA("UICorner") then d.v1 = { o.CornerRadius.Scale, o.CornerRadius.Offset }
	elseif o:IsA("UIStroke") then if not o.Enabled then return nil end d.v1, d.b, d.m, d.bt = o.Thickness, o.Color:ToHex(), o.ApplyStrokeMode.Name, o.Transparency
	elseif o:IsA("UIGradient") then
		d.g, d.r = cs(o.Color), o.Rotation
		local k = o.Transparency.Keypoints
		if k[1].Value ~= 0 or k[#k].Value ~= 0 then d.gt = { k[1].Value, k[#k].Value } end
	elseif o:IsA("UIScale") then d.v1 = o.Scale
	elseif o:IsA("UIGridLayout") then d.s, d.p = u2(o.CellSize), u2(o.CellPadding)
	elseif o:IsA("UIListLayout") then d.v1 = o.Padding.Offset
	elseif o:IsA("UIPadding") then d.v1 = { o.PaddingTop.Offset, o.PaddingRight.Offset, o.PaddingBottom.Offset, o.PaddingLeft.Offset } end
	if not o:IsA("ViewportFrame") then
		for _, ch in o:GetChildren() do local k = dumpGui(ch) if k then table.insert(d.c, k) end end
	end
	return d
end
local function shot(name, what)
	-- фигура человека сидит на санях или стоит там, где HumanoidRootPart
	local rest = { CFrame.new(0, 0, 0), CFrame.new(0, 1.7, 0), CFrame.new(-0.5, -0.8, -1.2), CFrame.new(0.5, -0.8, -1.2) }
	for i, p in body do p.CFrame = root.CFrame * rest[i] end
	for _, g in gui:GetDescendants() do
		if g.Name == "Flash" then g.Visible = false end
	end
	local cam = WS.CurrentCamera
	local s = { name = name, view = { env.view.X, env.view.Y }, parts = {}, gui = {}, fog = Lighting.Air.Color:ToHex(), sky = Lighting.Air.Decay:ToHex(), clock = Lighting.ClockTime, gloom = (function() local w = mod("World") return if w.indoors then w.gloom else 0 end)(), cam = { { cam.CFrame:GetComponents() }, cam.FieldOfView } }
	if what ~= "gui" then dumpParts(WS, s.parts, cam.CFrame.Position) end
	if what ~= "3d" then for _, g in gui:GetChildren() do local d = dumpGui(g) if d then table.insert(s.gui, d) end end end
	table.insert(shots, s)
end
local function done() return H:JSONEncode(shots) end
-- То же, но одинаковые детали записаны один раз и всё сжато: в ответ облака влезают сотни кадров. Разбирает unpack.py.
local function zipped()
	local pool, at = {}, {}
	for _, s in shots do
		for i, p in s.parts do
			local key = H:JSONEncode(p)
			if not at[key] then table.insert(pool, p) at[key] = #pool end
			s.parts[i] = at[key]
		end
	end
	local Enc = game:GetService("EncodingService")
	return "Z" .. buffer.tostring(Enc:Base64Encode(Enc:CompressBuffer(buffer.fromstring(H:JSONEncode({ pool = pool, shots = shots })), Enum.CompressionAlgorithm.Zstd, 9)))
end
local Rig, World, Hud, State, RunView, Camp, Windows, Ui = mod("Rig"), mod("World"), mod("Hud"), mod("State"), mod("RunView"), mod("CampView"), mod("Windows"), mod("Ui")
World.init()
local function frame(dt, camp)
	World.update(dt) RunView.update(dt) Camp.update(dt, camp) if camp then Hud.campUpdate(dt) end mod("Aura").update(dt) Rig.flush()
end
local function team(list)
	local pets, t = {}, {}
	for i, k in list do local s, m, x, g = string.match(k, "([%w_]+):(%w+):?(%d*):?(%w*)") pets["u" .. i] = { s = s, m = m, x = tonumber(x) or 0, g = if g ~= "" then g else nil } if i <= 5 then t[i] = "u" .. i end end
	return pets, t
end
-- Щиты и доски в самом мире снимок не рисует: их копии ложатся поверх кадра туда, где они видны.
local signs = Instance.new("ScreenGui") signs.Name = "Signs" signs.DisplayOrder = 0 signs.Parent = gui
local function fit(o, w, h, k)
	for _, ch in o:GetChildren() do
		if ch:IsA("GuiObject") then
			local cw, chh = ch.Size.X.Scale * w + ch.Size.X.Offset, ch.Size.Y.Scale * h + ch.Size.Y.Offset
			if ch:IsA("TextLabel") and ch.TextScaled then ch.TextScaled = false ch.TextSize = math.max(1, math.min(chh * 0.8, cw / math.max(1, Ui.wide(ch.Text, 100)) * 100)) elseif ch:IsA("TextLabel") then ch.TextSize = math.max(1, ch.TextSize * k) end
			fit(ch, cw, chh, k)
		end
	end
end
local function drawSigns()
	signs:ClearAllChildren()
	local cam = WS.CurrentCamera
	local function to(at) local p = cam.CFrame:PointToObjectSpace(at) local f = env.view.Y / 2 / math.tan(math.rad(cam.FieldOfView / 2)) / -p.Z return env.view.X / 2 + p.X * f, env.view.Y / 2 - p.Y * f, f, p.Z < -1 end
	for _, g in WS.Live:GetDescendants() do
		local x, y, w, h, k, tilt = 0, 0, 0, 0, 1, 0
		if g:IsA("BillboardGui") and g.Enabled then
			local cx, cy, f, ahead = to(g.Parent.Position + g.StudsOffsetWorldSpace)
			if not ahead or f < 3 then continue end
			w, h = g.Size.X.Scale * f, g.Size.Y.Scale * f x, y = cx - w / 2, cy - h / 2
		elseif g:IsA("SurfaceGui") and g.Enabled and g.Name ~= "Art" and (cam.CFrame.Position - g.Parent.Position):Dot(g.Parent.CFrame.LookVector) > 0 then
			local s = g.Parent.Size
			-- Ширина, высота и наклон по серединам краёв: щит может качаться.
			local ax, ay, f, ahead = to((g.Parent.CFrame * CFrame.new(s.X / 2, 0, 0)).Position) local bx, by, _, ahead2 = to((g.Parent.CFrame * CFrame.new(-s.X / 2, 0, 0)).Position)
			local cx, cy = to((g.Parent.CFrame * CFrame.new(0, s.Y / 2, 0)).Position) local dx, dy = to((g.Parent.CFrame * CFrame.new(0, -s.Y / 2, 0)).Position)
			if not ahead or not ahead2 or f < 3 then continue end
			local mx, my = to(g.Parent.Position) -- щит вне кадра, видимый с ребра, растянулся бы на пол-экрана
			if mx < -200 or mx > env.view.X + 200 or my < -200 or my > env.view.Y + 200 then continue end
			w, h = math.sqrt((ax - bx) ^ 2 + (ay - by) ^ 2), math.sqrt((cx - dx) ^ 2 + (cy - dy) ^ 2)
			x, y, tilt = (ax + bx) / 2 - w / 2, (ay + by) / 2 - h / 2, math.deg(math.atan2(by - ay, bx - ax))
			k = w / (s.X * g.PixelsPerStud)
		else continue end
		local box = Instance.new("Frame") box.BackgroundTransparency = 1 box.Position = UDim2.fromOffset(x, y) box.Size = UDim2.fromOffset(w, h) box.Rotation = tilt box.Parent = signs
		for _, ch in g:GetChildren() do if ch:IsA("GuiObject") then ch:Clone().Parent = box end end
		fit(box, w, h, k)
	end
end
-- Двор сцены: план зверям считает тот же Walk, что и сервер. who: у кого Decor и Home в атрибутах, clock: который час. Гостя зовёт who.attrs.Out = "вид:мутация:номер:рост".
local function walkPlan(Yard, clock, seed)
	local Walk, Decor, Rules = require(Shared.Walk), require(Shared.Decor), require(Shared.Yard)
	local all = {}
	Yard.plan = function(who)
		local now, a = Rules.clock(who.attrs.Yard, clock()).t, who.attrs
		if not a.Home then return nil end
		local y = all[who]
		if not y or y.home ~= a.Home or now < y.at - 1 then
			y = { S = Walk.new(Decor.unpack(a.Decor), seed or 7, now, Rules.crate(a.Crate)), home = a.Home, L = a.Decor, crate = a.Crate, at = now, fresh = true } all[who] = y
			for _, one in Rules.home(a.Home) do if not Walk.add(y.S, one) then print("не поместился", one.s) end end
		end
		y.at = now
		if y.jog ~= a.Jog then -- на общей дорожке его во дворе нет, с неё он приходит своей дверью
			for _, one in Rules.home(a.Home) do
				if one.role == a.Jog then for i, p in y.S.pets do if p.role == one.role then table.remove(y.S.pets, i) break end end
				elseif one.role == y.jog then Walk.add(y.S, one, nil, { x = 0, z = Rules.TO - 35, n = Walk.DOOR.deck, wait = 1.4, reach = function(b, x, z) return 1.4 + require(Shared.Kerb).need(Walk.DOOR.deck, b, x, z) end }, now) end
			end
			y.jog, y.fresh = a.Jog, true
		end
		if y.L ~= a.Decor or y.crate ~= a.Crate then y.L, y.crate = a.Decor, a.Crate y.fresh = true Walk.edit(y.S, Decor.unpack(a.Decor), now, nil, Rules.crate(a.Crate)) end
		if y.out ~= a.Out then y.out = a.Out local s, m, n, k = string.match(a.Out or "", "([%w_]+):(%w+):(%d+):([%d%.]+)") if s then y.fresh = true print("гость", Walk.guest(y.S, { s = s, m = m }, tonumber(n), tonumber(k), now)) end end
		local least = math.huge for _, p in y.S.pets do least = math.min(least, p.next) end
		if y.fresh or least < now + 20 then while Walk.step(y.S, now + 45) do end Walk.trim(y.S, now) y.text = Walk.write(y.S.pets, now) y.fresh = false end
		return y.text
	end
	return all
end
