-- Дубль ролика: движение пишется целиком вокруг саней, а камеры ставит shots.mjs уже по записи, поэтому одно мгновение видно с любых сторон.
-- Дописывается после rec.luau. HZ: сколько снимков в секунду игрового времени.
SOLID = true
local HZ = 60
local GuardT, PartyT, crew = mod("Guard"), mod("Party"), nil
do local old = PartyT.new PartyT.new = function(...) local p = old(...) crew = crew or p return p end end
-- Время, место саней и хранителя: по ним стоят камеры, по ним же меряются его рывки вбок.
_G.Mark = function(f)
	f.t = math.floor(tapeClock * 1e4 + 0.5) / 1e4
	if not s then return end
	f.z = { r3(s.d), r3(s.x), r3(s.y), r3(s.v), r3(s.lead), r3(GuardT.d), r3(GuardT.x) }
	if crew then f.sl = { crew.frame:GetComponents() } end
end
-- Игра убирает дорогу за спиной игрока. Здесь камера смотрит назад, поэтому пройденные куски остаются копией.
local behind = Instance.new("Folder") behind.Name = "Behind" behind.Parent = WS
do
	local old = TV.update
	TV.update = function(d, t, dt)
		local here = math.floor(d / 200)
		for _, f in Rig.root:GetChildren() do
			local i = tonumber(string.match(f.Name, "^Chunk(%-?%d+)$"))
			if i and i < here - 1 and not behind:FindFirstChild(f.Name) then f:Clone().Parent = behind end
		end
		for _, f in behind:GetChildren() do if tonumber(string.match(f.Name, "%-?%d+$")) < here - 6 then f:Destroy() end end
		old(d, t, dt)
	end
end
-- Строит мир вокруг места съёмки: 5 кусков позади и 5 впереди.
local function warm(d)
	for q = math.max(0, d - 1000), d, 100 do for _ = 1, 6 do TV.update(q, s.t, 0) end end
	for _ = 1, 400 do TV.update(d, s.t, 0) end
	task.wait()
end
local frames = 0
local function step(dt, record)
	frame(dt, false)
	if record then snap() end
	frames += 1
	if frames % 20 == 0 then task.wait() end -- облако обрывает долгую работу без передышки
end
-- Держит погоню ровной: скорость, отрыв и полоса заданы, сторону хранитель не меняет.
local hold = { v = 100, lead = 26, x = 0, side = 1 }
local function steady()
	s.v, s.lead, s.x, s.vx, s.ghost, s.slow, s.wildNext = hold.v, hold.lead, hold.x, 0, 1, 0, 999
	GuardT.side = hold.side
end
local function place(zone, d)
	warm(d)
	s.zone, s.d, s.y, s.vy, s.air, s.slow = zone, d, 0, 0, false, 0
	World.zone(zone)
	for _ = 1, 90 do World.update(0.1) end
	steady()
end
-- Игровые секунды: settle без записи, потом run с записью.
local function run(sec, hz, record, each)
	for i = 1, math.floor(sec * hz + 0.5) do steady() if each then each(i / hz) end step(1 / hz, record) end
end
local HERO = { "sun_lion:normal:300", "storm_wolf:normal:300", "snow_markhor:normal:300" }
