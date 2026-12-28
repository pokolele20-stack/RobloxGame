-- Звери наборов до того, как они попали в игру (src/client/Relic.luau). ARG: десятки 0 бык, 1 кобра; единицы 0 бег с камеры игрока, 1 главный миг сбоку, 2 он же с камеры игрока, 3 стойка, как в лагере: спереди и вокруг к спине.
local Stretch = mod("Stretch")
for id, name in { shatter_bull = "Shatter Bull", hoop_cobra = "Hoop Cobra" } do
	PetData.pets[id] = { id = id, zone = 0, rarity = 4, power = 60, size = 16, en = name, ru = name, bond = true, paid = true }
end
local who = if ARG // 10 == 1 then "hoop_cobra" else "shatter_bull"
local view = ARG % 10
local party
local Party = mod("Party")
local make = Party.new
Party.new = function(...) party = make(...) return party end
setup({ who .. ":normal:9000" }, "sled_husky", 1e6)
RunView.begin(false, 1, State.data.stats)
roll(2.6)
s.wildNext = 999
local function hold() s.lead, s.ghost = 90, 9 s.v = 105 end
if view == 0 then
	wipe(s.d - 50, s.d + 1500)
	for i = 1, 90 do hold() frame(1 / FPS) end
	for i = 1, 8 * FPS do
		hold()
		press = { steer = math.sin(i / FPS * 1.1) * 0.75 - s.x * 0.03, jump = i == 150 }
		frame(1 / FPS)
		snap()
	end
	return tapeOut()
end
if view == 3 then
	wipe(s.d - 50, s.d + 900)
	local rig = Party.petRig(who, "normal", 20, 60, nil)
	rig.model.Parent = WS
	local at = mod("Path").frame(s.d + 400, 0, 0) * CFrame.Angles(0, math.pi, 0)
	for i = 1, 7 * FPS do
		hold() s.v, s.d = 0, s.d
		bare() frame(1 / FPS)
		mod("Animator").step(rig, 1 / FPS, at, "idle", 0)
		if i > 2 * FPS then
			local u = math.clamp((i / FPS - 3.2) / 3, 0, 1)
			local turn = 0.55 + 2.75 * u * u * (3 - 2 * u)
			local far = if ARG // 10 == 1 then 44 else 60
			local eye = at * CFrame.Angles(0, turn, 0) * Vector3.new(0, 14, -far)
			WS.CurrentCamera.CFrame = CFrame.lookAt(eye, at.Position + Vector3.new(0, if ARG // 10 == 1 then 10 else 12, 0)) WS.CurrentCamera.FieldOfView = 44
			snap()
		end
	end
	return tapeOut()
end
local relic = party.pets[1].relic
local item
for i = 4, 20 do for _, it in Sim.chunk(s, i) do if it.kind == "block" and math.abs(it.x) < 9 and not item then item = it end end end
local V = 105
for i = math.floor(item.d / 200) - 3, math.floor(item.d / 200) + 3 do for _, it in Sim.chunk(s, i) do
	if it ~= item and it.kind ~= "coin" and it.d < item.d + 260 and it.d > item.d - 300 then s.taken[it.id] = true end
end end
TV.open(item.d - 300, item.d - 20) TV.open(item.d + 20, item.d + 260)
s.d, s.v, s.x, s.vx, s.y, s.air, s.slow, s.energy = item.d - 330, V, item.x, 0, 0, false, 0, 1
s.taken[item.id] = true -- зверь пройдёт насквозь: для саней и для прыжка его уже нет, на вид он ещё стоит
for i = 1, 40 do hold() s.x, s.vx = item.x, 0 bare() frame(1 / FPS) end
local acted, broke = false, false
local reach = party.pets[1].ahead + party.pets[1].rig.size.Z * 0.35 + (if ARG // 10 == 1 then 4 else 8) -- нос колеса, лоб быка
while s.d < item.d + 190 do
	hold() s.x, s.vx = item.x, 0
	bare()
	local left = item.d - (s.d + reach) - (relic.push or 0)
	if not acted and left < relic.HIT * V + 4 then acted = true relic:act() end
	-- замедление только на удар
	local slow = if view == 1 and math.abs(left) < 9 then 0.3 elseif view == 1 and left <= -9 and left > -26 then 0.55 else 1
	frame(1 / FPS * slow)
	if not broke and left < 2 then
		broke = true
		TV.smash(item.id, party.frame.LookVector * V)
		FxRec.shake(0.9)
	end
	if s.d > item.d - 190 then
		if view == 1 then
			local p = s.d + reach - item.d
			look(reach + (if ARG // 10 == 1 then 6 else 2), if ARG // 10 == 1 then -25 else -31, 8.5, reach + (if ARG // 10 == 1 then 3 else -3), 1, if ARG // 10 == 1 then 5 else 7, 52)
		end
		snap()
	end
end
return tapeOut()
