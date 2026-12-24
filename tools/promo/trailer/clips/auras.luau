-- Сияния восьми ступеней (src/client/Aura.luau) крупно: зверь стоит в лагере днём, потом он же бежит в заезде.
-- Вторая цифра числа это номер ступени 1…8, первая: 4 отдельные кадры, быстро посмотреть, 5 только стоя, 6 только бег. Разбирает tools/preview/auras.sh.
local Party, Animator, Aura = mod("Party"), mod("Animator"), mod("Aura")
local tier = PetData.TIER_ORDER[ARG % 10]
local who = ({ lucky = "frost_jerboa", mythic = "snow_markhor", haunted = "spirit_stag", apocalyptic = "night_panther", cosmic = "candy_baku", celestial = "sun_lion", shadow = "leaf_pangolin", eternal = "frost_mammoth" })[tier]
local STILL, IDLE, RUN = ARG // 10 == 4, ARG // 10 ~= 6, ARG // 10 ~= 5
_G.Soft, _G.Near = true, 190
setup({ who .. ":normal:9000:" .. tier }, "sled_husky", 9000)
Camp.build()
for _ = 1, 30 do frame(1 / FPS, true) end
local out, cam, party = {}, WS.CurrentCamera, nil
root.CFrame = CFrame.new(0, -60, 0)
-- Верх настила под точкой съёмки: сияние стоит на земле, а не под ней.
local floor = 0
for _, p in WS:GetDescendants() do
	if p:IsA("BasePart") and p.Transparency < 1 then
		local at = p.CFrame:PointToObjectSpace(Vector3.new(0, p.Position.Y, 96))
		local top = p.Position.Y + p.Size.Y / 2
		if math.abs(p.CFrame.UpVector.Y) > 0.99 and math.abs(at.X) < p.Size.X / 2 and math.abs(at.Z) < p.Size.Z / 2 and top < 2 then floor = math.max(floor, top) end
	end
end
local function fresh() tape, partId, partWas, emId, nextId = {}, {}, {}, {}, 0 end
-- Сколько секунд сияние живёт до съёмки: чтобы в кадр попало самое заметное место его цикла.
local START = { celestial = 12.2, eternal = 14.6 }
if IDLE then
	fresh()
	math.randomseed(7)
	local rig = Party.petRig(who, "normal", 11, nil, tier)
	local at = CFrame.new(0, floor, 96) * CFrame.Angles(0, math.rad(180 + 62), 0)
	local h, span = rig.height, math.max(rig.size.Y, rig.size.Z * 0.8, 7)
	for _, a in Aura.list do a.t, a.rnd = 0, Random.new(5) end
	local function idle(sec, record)
		for _ = 1, math.floor(sec * FPS + 0.5) do
			Animator.step(rig, 1 / FPS, at, "idle", 0)
			World.update(1 / FPS) Camp.update(1 / FPS, true) Aura.update(1 / FPS) Rig.flush() FxRec.update(1 / FPS)
			cam.CFrame = CFrame.lookAt(at.Position + Vector3.new(0, h * 1.1, span * 3.05), at.Position + Vector3.new(0, h * 0.93, 0))
			cam.FieldOfView = 39
			if record then snap() end
		end
	end
	idle(START[tier] or 9, false)
	if STILL then for _ = 1, 4 do idle(1.1) snap() end else idle(3.4, true) end
	rig:destroy()
	Aura.update(0)
	table.insert(out, tapeOut())
end
local make = Party.new
Party.new = function(...) party = make(...) return party end
if RUN then
	fresh()
	math.randomseed(3)
	RunView.begin(false, 977, State.data.stats)
	for _ = 1, 100 do s.lead, s.ghost = 90, 9 frame(1 / FPS) end
	wipe(s.d - 50, s.d + 900) bare()
	local function ride(sec, record)
		for _ = 1, math.floor(sec * FPS + 0.5) do
			s.lead, s.ghost = 90, 9
			press = { steer = math.sin(s.t * 1.6) * 0.5 - s.x * 0.02 }
			for _, a in Aura.list do local e = a.back * cam.CFrame.Position a.view = math.atan2(e.X, e.Z) end -- камера съёмки, а не игры
			frame(1 / FPS)
			look(8, 25, 12, 14, 1, 7.5, 43)
			if record then snap() end
		end
	end
	ride(1.2)
	if STILL then for _ = 1, 2 do ride(0.6) snap() end else ride(2.2, true) end
	table.insert(out, tapeOut())
	party:destroy()
	Aura.update(0)
end
return H:JSONEncode(out)
