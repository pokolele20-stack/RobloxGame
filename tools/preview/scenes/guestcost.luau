-- Числа: цена кадра во дворе. Стою у зверя (кнопки видны), глажу, угощаю, бросаю мяч. На прежней версии места новых сцен нет, меряется остальное.
local Yard = mod("Yard")
local Rules = require(Shared.Yard)
local now = 14.3
Yard.now = function() return now end
me.attrs.Decor = require(Shared.Decor).pack(require(Shared.Decor).START[2]) walkPlan(Yard, function() return now end)
State.set(state({ speed = 9e6, best = 4e6, rebirths = 4, coins = 3.1e6, pets = {}, team = {}, tread = 4, runs = 20, hatched = 20 }))
me.attrs.Best, me.attrs.Rebirths, me.UserId = 4e6, 4, 1
World.init() Hud.init() Windows.init() Camp.build() Yard.init()
World.zone(1)
local real = game:GetService("Players"):CreateHumanoidModelFromDescription(Instance.new("HumanoidDescription"), Enum.HumanoidRigType.R15)
real.Name, real.Parent, me.Character, char.Parent = "Me", WS, real, nil
real.HumanoidRootPart.Anchored = true
Yard.steer = function() return false end
local D = 1 / 60
local function step() now += D local a = os.clock() Camp.update(D, true) Yard.tick(D) Rig.flush() return (os.clock() - a) * 1000 end
local function say(name, list) table.sort(list) local sum = 0 for _, v in list do sum += v end print(string.format("цена %-26s среднее %.2f мс, половина %.2f, 95%% %.2f, худший %.2f, кадров %d", name, sum / #list, list[#list // 2], list[#list * 95 // 100], list[#list], #list)) end
local cam = WS.CurrentCamera
local function look(pet) local at = pet.at.Position real:PivotTo(CFrame.new(at.X + 6, 3, at.Z - 3)) cam.CameraType = Enum.CameraType.Scriptable cam.CFrame = CFrame.lookAt(Vector3.new(at.X + 14, 10, at.Z - 14), at) end
for _, w in { { "storm_wolf", 1 }, { "storm_wolf", 8 }, { "storm_wolf", 9 }, { "night_panther", 1 }, { "night_panther", 8 }, { "phoenix", 1 }, { "phoenix", 8 }, { "frost_jerboa", 1 }, { "frost_jerboa", 8 }, { "snow_markhor", 1 }, { "snow_markhor", 8 }, { "leaf_pangolin", 1 }, { "leaf_pangolin", 8 } } do
	local s, n = w[1], w[2]
	if not (Rules.time and Rules.time(s, n) or n < 8) then continue end
	me.attrs.Home, me.attrs.Yard = s .. ":normal:10", nil
	Yard.drop(me)
	for _ = 1, 90 do step() end
	local y = Yard.all[me]
	local pet = y.by[Rules.ROLE[s]]
	if n == 1 then
		local list = {}
		for i = 1, 260 do look(pet) local ms = step() if i > 20 then table.insert(list, ms) end end
		say(s .. " стою рядом", list)
	end
	Yard.pet(me, Rules.ROLE[s], n)
	me.attrs.Yard = Yard.all[me].stop.mark local held = Rules.clock(me.attrs.Yard, now).stop
	for _ = 1, 330 do step() if y.scene then break end end
	local list = {}
	local many = 0
	while y.scene and #list < 900 do
		table.insert(list, step())
		local c, now = y.scene and y.scene.cuddle, 0
		for _, o in c and c.props or {} do if o.at.Position.Y > -100 then now += #o.list end end
		many = math.max(many, now)
	end
	if n > 1 then print("цена", s, n, "вещей в кадре не больше", many) end
	if #list > 10 then say(s .. " сцена " .. n, list) end
	me.attrs.Yard = Rules.go(held, now) y.stop = nil
	for _ = 1, 60 do step() end
end
return done()
