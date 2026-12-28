-- Опоры лагеря: видимые вещи и невидимые преграды одним списком. Сравнивает их tools/preview/firm.py: крупное без опоры и опора на пустом месте.
-- firm:8 все участки заняты (дворы трёх ступеней), firm:1 игрок один, на остальных лес.
local count = tonumber("--ARG") or 1
local now = os.time()
local HOMES = { "storm_wolf:normal:3", "sun_lion:normal:9", "phoenix:normal:25" }
for i = 1, count do
	local o = { Plot = i, Team = "frost_jerboa:normal:1", Home = HOMES[(i - 1) % 3 + 1], Nests = `egg_snow@{now - 9}`, NestSlots = if i > 4 then 6 else 3, Tread = i, Sled = "sled_start", Rebirths = ({ 0, 1, 3 })[(i - 1) % 3 + 1], Best = ({ 0, 3000, 40000 })[(i - 1) % 3 + 1], Speed = 100, Coins = 0, Rate = 1, Running = false }
	if i > 1 then env.players[i] = person("Сосед" .. i, o, nil) end
end
env.far = 1e5
State.set(state({ settings = {} }))
Hud.init() Windows.init() Camp.build() Hud.quiet(false)
root.CFrame = CFrame.new(0, 4, 60)
State.data.intro = true
local lake, place, yards = mod("Lake"), mod("Place"), mod("Yard")
lake.init() yards.init()
for _, n in { "Doze", "Hill", "Tower", "Drums", "Spring", "Bluff" } do if Client:FindFirstChild(n) then mod(n).init() end end
place.init()
for _ = 1, 700 do frame(1 / 30, true) lake.update(1 / 30) place.update(1 / 30) yards.tick(1 / 30) end
Rig.flush()
WS.CurrentCamera.CFrame = CFrame.lookAt(Vector3.new(0, 620, 40), Vector3.new(0, 0, 39.9), Vector3.new(0, 0, -1))
shot("firm_--ARG", "3d")
local solid = {}
for _, p in WS:GetDescendants() do
	if p:IsA("BasePart") and p.CanCollide and p.ClassName ~= "Terrain" and not p:IsDescendantOf(char) then
		local c = { p.CFrame:GetComponents() }
		for i = 1, 12 do c[i] = math.floor(c[i] * 1000 + 0.5) / 1000 end
		table.insert(solid, { if p:IsA("Part") then p.Shape.Name else p.ClassName, c, { r3(p.Size.X), r3(p.Size.Y), r3(p.Size.Z) }, p.Transparency, p.Parent.Name })
	end
end
shots[1].solid = solid
-- Модели целиком: точка опоры и во сколько раз увеличена. По ним tools/models/solids.py подбирает опоры в мерках модели.
local models = {}
for _, m in WS:GetDescendants() do
	local source = m:IsA("Model") and not m:GetAttribute("Skin") and RS.Models:FindFirstChild(m.Name)
	if source then
		local list, k, pivot = {}, 1, nil
		for _, p in m:GetChildren() do
			if p:IsA("MeshPart") then
				table.insert(list, { m.Name .. "/" .. p.Name, { p.CFrame:GetComponents() }, { p.Size.X, p.Size.Y, p.Size.Z } })
				if #list == 1 then
					local rest = source[p.Name].CFrame
					k = p.Size.X / source[p.Name].Size.X
					pivot = p.CFrame * (CFrame.new(rest.Position * k) * rest.Rotation):Inverse()
				end
			end
		end
		if pivot then table.insert(models, { m.Name, { pivot:GetComponents() }, k, list }) end
	end
end
shots[1].models = models
return done()
