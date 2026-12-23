-- Экран тренировки поверх настоящей сцены. drillhud:<ширина экрана><0 английский, 1 русский>, например drillhud:8441 телефон по-русски.
local arg = "--ARG"
local wide, ru = tonumber(string.sub(arg, 1, -2)), string.sub(arg, -1) == "1"
env.view = Vector2.new(wide, ({ [844] = 390, [1024] = 768 })[wide] or 720)
if ru then mod("L10n").ru = true Ui.russian() end
local Products, Rules = require(Shared.Products), require(Shared.Drill)
Products.products.Pull50.id, Products.products.Pull100.id = 1, 1
Hud.init() Windows.init() Camp.build()
local pets, t = team({ "snow_markhor:normal:300", "candy_hippocampus:normal:60", "leaf_pangolin:gold:20", "storm_wolf:normal:18000" })
t[4] = nil -- в упряжке три места
pets.u1.b, pets.u3.t = 84, 9
local base = { speed = 8.4e3, rate = 52, coins = 3100, pets = pets, team = t, best = 1230, tread = 2, items = { treat = 3 } }
State.set(state(base))
local Scene, View = mod("DrillScene"), mod("DrillHud")
local function name(s) return "d" .. arg .. "_" .. s end
-- Окно зверей и лагерь.
for i, uid in { "u1", "u3", "u4" } do
	-- выбранный зверь стоит первым в упряжке
	table.remove(t, table.find(t, uid) or 3) table.insert(t, 1, uid)
	local all = table.clone(pets)
	if i > 1 then for k in all do if k ~= uid then all[k] = nil end end end
	base.pets, base.team = all, if i > 1 then { uid } else t
	State.set(state(base))
	Windows.open("pets") task.wait(0.1) shot(name("0_pets" .. i), "gui") Windows.close()
end
-- Все кнопки сразу: запасной зверь, лакомства и двойник для слияния.
local spare = { s = "candy_hippocampus", m = "normal", x = 60 }
base.pets, base.team = { u5 = spare, u6 = spare }, {}
State.set(state(base)) Windows.open("pets") task.wait(0.1)
shot(name("0_pets4"), "gui") Windows.close()
base.pets, base.team, base.settings, base.journey, base.hatched = pets, { "u1", "u2", "u3" }, {}, { Step = 2, Have = 0 }, 1
State.set(state(base))
for _ = 1, 20 do frame(1 / 30, true) end
root.CFrame = CFrame.new(-30, 3, 150)
for _ = 1, 20 do frame(1 / 30, true) end
WS.CurrentCamera.CFrame = CFrame.lookAt(Vector3.new(4, 16, 158), Vector3.new(-66, 8, 118))
shot(name("0_camp"))
-- Тренировка. Человек рядом со зверем настоящий: сцена снимает с него копию.
local look = Instance.new("HumanoidDescription")
look.HeadColor, look.LeftArmColor, look.RightArmColor = Color3.fromHex("FFD8A8"), Color3.fromHex("FFD8A8"), Color3.fromHex("FFD8A8")
look.TorsoColor, look.LeftLegColor, look.RightLegColor = Color3.fromHex("E8542F"), Color3.fromHex("2B2B4A"), Color3.fromHex("2B2B4A")
local real = game:GetService("Players"):CreateHumanoidModelFromDescription(look, Enum.HumanoidRigType.R15)
char.Parent, real.Parent, me.Character = nil, WS, real
real.HumanoidRootPart.Anchored = true
Hud.quiet(true)
for _, g in gui:GetChildren() do if g:IsA("ScreenGui") then g.Enabled = false end end
local e = Scene.begin({ s = "snow_markhor", m = "normal", x = 300, best = 84 })
local h, now = nil, 0
local have = { x = 300, meters = 0 }
h = View.begin({ uid = "u1", s = "snow_markhor", m = "normal", x = 300, best = 84 })
local function run(sec, live)
	for _ = 1, math.max(1, math.floor(sec * 60 + 0.5)) do
		World.update(1 / 60) e:step(1 / 60) h:set(have) h:step(1 / 60, now, live ~= false, e:spot()) mod("Fx").update(1 / 60) Rig.flush()
	end
end
local function pull(mult, xp)
	while not e.free do run(1 / 60) end
	e:pull(mult) have.x += xp or 3 have.meters += mult e:meters(have.meters) h:gain(xp or 3, mult, e:crown())
end
run(3.2, false)
h:hint("tap") run(0.2) shot(name("1_tap"))
now = 3
for _ = 1, 3 do pull(1) end
h:hint(nil) h:board({ stay = 2.2, side = -1, row = 1 }, 1, 1.5) h:hint("sign") run(0.16) shot(name("2_drop"))
run(0.75) shot(name("2_hang")) run(0.75) shot(name("2_snap"))
h:hint(nil) run(1.4)
now = 14
h:board({ stay = 2, side = 1, row = 3 }, 2, 2.5) run(0.7) shot(name("3_mid"))
h:catch(h:beside(1), function() pull(2.5, 8) end) run(0.12) shot(name("4_fly")) run(0.2) shot(name("4_hit")) run(0.5)
have.meters = 47
h:board({ stay = 2, side = -1, row = 2 }, 3, 5) h:offer(Rules.HELP[1]) task.wait(0.5) run(0.9) shot(name("5_offer"))
h:catch(h:beside(-1), function() pull(5, 15) end) run(0.34) shot(name("6_five")) run(0.3)
have.meters, have.x, now = 96, 430, 31
h:clear() h:grow(4) e:grow(4) run(0.12) shot(name("7_level")) run(0.5)
have.meters = 108 h:board({ stay = 1.4, side = -1, row = 1 }, 4, 4) h:offer(Rules.HELP[2]) task.wait(0.5) run(1.3) shot(name("8_last"))
have.meters = 112 h:clear() e:finish() run(3.6)
-- Итоги: рекорд, первый флаг, некому идти дальше.
pets.u1.t = 9
h:result({ meters = 112, best = 84, flag = true, x = 470 }) run(1.2) shot(name("9_result"))
h:destroy()
h = View.begin({ uid = "u2", s = "candy_hippocampus", m = "normal", x = 60, best = 0 }) pets.u2.t = 9
h:result({ meters = 63, best = 0, flag = false, x = 90 }) run(1.2) shot(name("9_wait"))
h:destroy()
return done()
