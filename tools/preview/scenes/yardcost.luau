-- Числа: цена кадра двора, где питомцы сами ходят к вещам, минута игры. yardcost:<набор START>; старая версия без вещей меряется тем же.
local now, D = 1014.3, 1 / 60
local Yard, Rules = mod("Yard"), require(Shared.Yard)
Yard.now = function() return now end
local new = Shared:FindFirstChild("Decor")
local Things = new and mod("YardDecor")
if new then me.attrs.Decor = new and require(new).pack(require(new).START[tonumber("--ARG") or 3]) walkPlan(Yard, function() return now end) end
State.set(state({ speed = 9e6, best = 4e6, rebirths = 4, coins = 3.1e6, pets = {}, team = {}, tread = 4, runs = 20, hatched = 20 }))
me.attrs.Best, me.attrs.Rebirths, me.UserId = 4e6, 4, 1
me.attrs.Home = "storm_wolf:normal:60::pa,phoenix:normal:30::pb,frost_jerboa:normal:10::pc,frost_mammoth:normal:20::pd,snow_markhor:normal:20::pe,hoop_cobra:normal:20::pf,prism_ceratops:normal:20::pg,candy_hippocampus:normal:20::ph"
me.attrs.Tread = 4
World.init() Hud.init() Windows.init() Camp.build() if Things then Things.init() end Yard.init()
World.zone(1)
local base = require(Shared.Plots).yard(1)
WS.CurrentCamera.CameraType = Enum.CameraType.Scriptable
WS.CurrentCamera.CFrame = CFrame.lookAt((base * CFrame.new(4, 18, 0)).Position, (base * CFrame.new(0, 2, 45)).Position)
root.CFrame = base * CFrame.new(4, 3, 10)
local list, play, sum, psum = {}, {}, 0, 0
local plan, spent, most, total = Yard.plan, 0, 0, 0 -- план двора в игре считает сервер по кускам: в цену кадра телефона он не входит
if plan then Yard.plan = function(...) local c = os.clock() local x = plan(...) c = (os.clock() - c) * 1000 spent += c total += c most = math.max(most, c) return x end end
for i = 1, 60 * 60 do
	now += D
	local a = os.clock() spent = 0
	Camp.update(D, true) Yard.tick(D) if Things then Things.update(D, true) end Rig.flush()
	local ms = (os.clock() - a) * 1000 - spent
	if i > 120 then
		table.insert(list, ms) sum += ms
	end
	if i % 60 == 0 then task.wait() end
end
-- Что рисует видеокарта: детали и треугольники рядом с камерой, как на телефоне (видно до 420).
do
	local eye, parts, near, seen = WS.CurrentCamera.CFrame.Position, 0, 0, {}
	for _, o in Rig.root:GetDescendants() do
		if o:IsA("BasePart") and o.Transparency < 1 and o.LocalTransparencyModifier < 1 then
			local far = (o.Position - eye).Magnitude
			parts += if far < 420 then 1 else 0
			near += if far < 200 then 1 else 0
			if far < 200 and o:IsA("MeshPart") then seen[o.MeshId] = true end
		end
	end
	local kinds = 0 for _ in seen do kinds += 1 end
	print(string.format("деталей до 420: %d, до 200: %d, разных сеток %d", parts, near, kinds))
end
table.sort(list)
print(string.format("цена двора: среднее %.3f мс, половина %.3f, 95%% %.3f, 99%% %.3f, худшее %.2f", sum / #list, list[#list // 2], list[#list * 95 // 100], list[#list * 99 // 100], list[#list]))
print(string.format("план сервера за минуту: всего %.0f мс, самый долгий %.0f", total, most))
return done()
