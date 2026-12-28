-- Замысел «Трасса недели» (docs/together.md): тень друга едет рядом по той же дороге. week:ride|sheet[:ru][:phone]. Только для выбора, в игре этого ещё нет.
local arg = string.split("--ARG", ":")
local ru, small = table.find(arg, "ru") ~= nil, table.find(arg, "phone") ~= nil
mod("L10n").ru = ru
if small then mod("Controls").device = function() return "touch" end end
env.view = if small then Vector2.new(844, 390) else Vector2.new(1920, 1080)
local Rules, Sim, Party, Rider, Path, DuelHud, Controls = require(Shared.Duel), require(Shared.Sim), mod("Party"), mod("DuelRider"), mod("Path"), mod("DuelHud"), mod("Controls")
local C, tail = Ui.C, (if ru then "_ru" else "") .. (if small then "_phone" else "")
Hud.init() Windows.init() DuelHud.init()
do local take = shot shot = function(...) for _, o in gui:GetDescendants() do if small and o:IsA("TextLabel") and (o.Text == "Shift" or o.Text == "Space") then o.Parent.Visible = false end end for _, o in gui:GetDescendants() do local id = o:IsA("ImageLabel") and string.match(o.Image, "HeadShot&id=(%d+)") if id then o.Image = "rbxassetid://" .. 900000 + (tonumber(id) :: number) % 100 end end return take(...) end end
me.UserId = 24
local function human(shirt, skin)
	local look = Instance.new("HumanoidDescription")
	for part, hex in { Head = skin, LeftArm = shirt, RightArm = shirt, Torso = shirt, LeftLeg = "2B2B4A", RightLeg = "2B2B4A" } do look[part .. "Color"] = Color3.fromHex(hex) end
	local m = game:GetService("Players"):CreateHumanoidModelFromDescription(look, Enum.HumanoidRigType.R15)
	m.Parent = WS m.HumanoidRootPart.Transparency = 1 m.HumanoidRootPart.Anchored = true
	return m
end
char.Parent = nil
local mine, other = human("1D74D8", "F5CD30"), human("E0489D", "C68642")
me.Character = mine root = mine.HumanoidRootPart
-- Упряжка у всех одна, как в гонке вдвоём: питомцы и сани на скорость не влияют.
local pets, t = team({ "frost_jerboa:normal:1", "snow_markhor:normal:1" })
State.set(state({ speed = 3000, pets = pets, team = t, best = 9000, runs = 9, sled = Rules.SLED, settings = { g_done = true } }))
if arg[1] == "ride" then
	local s
	do local old = Sim.new Sim.new = function(...) s = s or old(...) return s end end
	RunView.begin(false, 977, State.data.stats)
	local ghost, rider = Party.new(Party.parse("frost_jerboa:normal:1,snow_markhor:normal:1"), Rules.SLED), Rider.new(other)
	other.HumanoidRootPart.CFrame = CFrame.new(0, -400, 0)
	-- Тень: полупрозрачная и одного голубого тона, без теней на снегу. Спутать её с препятствием нельзя.
	local function pale()
		for _, model in { ghost.sled.model, rider.d.model } do for _, p in model:GetDescendants() do if p:IsA("BasePart") and p.Transparency < 1 then p.Transparency = 0.35 p.Color = Color3.fromHex("45B4FF") if p:IsA("MeshPart") and p.Name ~= "Skin" then p.TextureID = "" end p.CastShadow = false end end end
		for _, a in ghost.pets do for _, p in a.rig.model:GetDescendants() do if p:IsA("BasePart") and p.Transparency < 1 then p.Transparency = 0.35 p.Color = Color3.fromHex("45B4FF") if p:IsA("MeshPart") and p.Name ~= "Skin" then p.TextureID = "" end p.CastShadow = false end end end
	end
	local gx, off, goal, time = 0, 0, 0, 0
	DuelHud.start(21, 24, 1, 1) Hud.runStart(s, false, true) Hud.riding(true, true)
	local tag = Ui.text(select(2, Ui.screen("Tag", 9)), "NordicFox", UDim2.new(), UDim2.fromOffset(260, 40), 28, { anchor = Vector2.new(0.5, 1), raw = true, over = true, color = C.yellow })
	local function clear(from, x0)
		local best = nil
		for i = math.floor(from / 200), math.floor((from + 120) / 200) do for _, it in Sim.chunk(s, i) do if it.d > from + 2 and it.d < from + 105 and (it.kind == "block" or it.kind == "roller" or it.kind == "bar") and (not best or it.d < best.d) then best = it end end end
		if not best then return x0 end
		local target, score = x0, -1e9
		for x = -18, 18, 9 do local room = 99
			for _, it in Sim.chunk(s, math.floor(best.d / 200)) do if it.kind ~= "coin" and it.kind ~= "boost" and math.abs(it.d - best.d) < 10 then room = math.min(room, math.abs(Sim.itemX(it, s.t) - x)) end end
			local sc = math.min(room, 13) * 10 - math.abs(x - x0) if sc > score then score, target = sc, x end end
		return target
	end
	local function go(sec)
		for _ = 1, math.floor(sec * 30 + 0.5) do
			s.lead, s.ghost, time = 90, 1, time + 1 / 30
			local to = clear(s.d, s.x)
			Controls.read = function() return { steer = Sim.toward(s, to), jump = false, nitro = false } end
			frame(1 / 30, false)
			off += (goal - off) * (1 - math.exp(-1.6 / 30))
			local d, was = s.d + off, gx
			local want = clear(d, gx)
			if math.abs(off) < 24 and math.abs(want - s.x) < 11 then want = if s.x > 0 then s.x - 17 else s.x + 17 end -- бок о бок, не насквозь
			gx += math.clamp(want - gx, -16 / 30, 16 / 30)
			ghost:update(1 / 30, d, gx, 0, s.v, (gx - was) * 30, "run", nil, false, 1 / 30)
			Rider.sit(rider, 1 / 30, ghost:seatFrame(), { lean = 0.12 }, 0)
			local cam = WS.CurrentCamera
			local at, half = cam.CFrame:PointToObjectSpace((ghost.frame * CFrame.new(0, 9, 0)).Position), math.tan(math.rad(cam.FieldOfView / 2))
			tag.Position = UDim2.fromScale(0.5 + at.X / -at.Z / half / 2 * env.view.Y / env.view.X, 0.5 - at.Y / -at.Z / half / 2)
			DuelHud.run(1 / 30, -off, nil, Rules.TIME - time, { streak = math.floor(time), speed = s.v, sharp = 0, hits = 0 }, false, false)
			Rig.flush() pale()
		end
	end
	goal = 14 gx = 14 go(3) shot("wk_ride1" .. tail)
	goal = 46 go(3) shot("wk_ride2" .. tail)
	goal = -4 go(3.2) shot("wk_ride3" .. tail)
elseif arg[1] == "sew" then -- «Одеяло» в лагере: сколько сшито и кем. Клетка это лоскут, цвет у каждого свой
	Camp.build()
	WS:SetAttribute("YetiEvent", os.time() + 170)
	root.CFrame = State.campSpawn()
	for _ = 1, 20 do frame(1 / 30, true) end
	WS.CurrentCamera.CFrame = CFrame.lookAt(Vector3.new(0, 16, 178), Vector3.new(-66, 5, 138))
	local box = Ui.panel((Ui.screen("Sew", 4)), UDim2.new(0.5, 0, 0, if small then 178 else 136), UDim2.fromOffset(470, 172), C.violet, Vector2.new(0.5, 0))
	local crew = { { 21, 9, C.green }, { 24, 6, C.yellow }, { 22, 4, C.red }, { 23, 2, C.cyan } }
	local cells = {}
	for _, c in crew do for _ = 1, c[2] do table.insert(cells, c[3]) end end
	for i = 0, 31 do local f = Instance.new("Frame") f.BorderSizePixel = 0 f.BackgroundColor3 = cells[i + 1] or Ui.INK f.BackgroundTransparency = if cells[i + 1] then 0 else 0.55 f.Position = UDim2.fromOffset(20 + (i % 8) * 26, 16 + math.floor(i / 8) * 26) f.Size = UDim2.fromOffset(23, 23) f.Parent = box end
	Ui.text(box, if ru then "Одеяло: 21 из 32" else "Blanket: 21 of 32", UDim2.fromOffset(12, 122), UDim2.fromOffset(222, 34), 21)
	for i, c in crew do
		local x, y = 250 + ((i - 1) % 2) * 104, 14 + math.floor((i - 1) / 2) * 72
		DuelHud.face(box, c[1], UDim2.fromOffset(x + 28, y + 32), 52, c[3])
		Ui.text(box, tostring(c[2]), UDim2.fromOffset(x + 56, y + 8), UDim2.fromOffset(44, 46), 30)
	end
	for _, o in gui.Camp:GetDescendants() do if o:IsA("TextLabel") and (string.find(o.Text, "Йети") or string.find(o.Text, "Yeti") or string.find(o.Text, "удача") or string.find(o.Text, "luck")) then o.Visible = false end end -- эту строку сменяет одеяло
	shot("wk_sew" .. tail)
else -- таблица: друзья и сервер, у каждого лучший путь недели
	Camp.build() DuelHud.init()
	root.CFrame = State.campSpawn()
	for _ = 1, 20 do frame(1 / 30, true) end
	WS.CurrentCamera.CFrame = CFrame.lookAt(Vector3.new(0, 16, 178), Vector3.new(-66, 5, 138))
	Hud.show(false)
	local w = function(a, b) return if ru then a else b end
	local box = Ui.box((Ui.screen("Week", 9)), UDim2.fromScale(0.5, 0.5), UDim2.fromOffset(760, 600), Vector2.new(0.5, 0.5))
	local card = Ui.panel(box, UDim2.new(), UDim2.fromScale(1, 1), C.violet)
	local cap = Ui.panel(card, UDim2.fromOffset(0, 0), UDim2.new(1, 0, 0, 84), C.orange)
	Ui.text(cap, w("Трасса недели", "Track of the week"), UDim2.fromOffset(28, 0), UDim2.new(1, -300, 1, -8), 40, { align = Enum.TextXAlignment.Left })
	Ui.text(cap, w("Новая через 2 дня", "New one in 2 days"), UDim2.new(1, -270, 0, 0), UDim2.new(0, 244, 1, -8), 22)
	for i, r in { { 21, "NordicFox", "3 210 м", true }, { 24, w("Игрок", "Player"), "2 940 м", nil }, { 22, "Pavel_2014", "2 615 м", true }, { 23, "sledqueen", "1 880 м", false } } do
		local own = r[1] == 24
		local row = Ui.panel(card, UDim2.fromOffset(28, 100 + (i - 1) * 88), UDim2.new(1, -56, 0, 80), if own then C.yellow elseif r[4] then C.green else C.slate)
		Ui.text(row, tostring(i), UDim2.fromOffset(12, 0), UDim2.new(0, 40, 1, -6), 32)
		DuelHud.face(row, r[1], UDim2.fromOffset(92, 37), 60, Ui.WHITE)
		Ui.text(row, r[2], UDim2.fromOffset(138, 0), UDim2.new(0, 260, 1, -6), 27, { align = Enum.TextXAlignment.Left, raw = true })
		Ui.text(row, if ru then r[3] else string.gsub(r[3], " м", " m"), UDim2.new(1, -300, 0, 0), UDim2.new(0, 140, 1, -6), 27)
		if i == 1 then Ui.panel(row, UDim2.new(1, -150, 0.5, -3), UDim2.fromOffset(134, 52), C.blue, Vector2.new(0, 0.5)) Ui.text(row, w("Тень", "Ghost"), UDim2.new(1, -150, 0, 0), UDim2.new(0, 134, 1, -8), 24) end
	end
	Ui.text(card, w("До NordicFox 270 м", "NordicFox is 270 m ahead"), UDim2.fromOffset(28, 456), UDim2.new(1, -56, 0, 34), 24, { color = C.yellow })
	Ui.button(card, w("В лагерь", "Camp"), UDim2.fromOffset(28, 500), UDim2.fromOffset(220, 78), C.slate, function() end, { px = 26 })
	Ui.button(card, w("Ехать с тенью", "Race the ghost"), UDim2.fromOffset(262, 494), UDim2.fromOffset(470, 88), C.green, function() end, { px = 36 })
	shot("wk_sheet" .. tail)
end
return done()
