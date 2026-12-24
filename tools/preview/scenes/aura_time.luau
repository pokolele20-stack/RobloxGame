-- Сколько стоит сияние: упряжка из шести зверей со ступенями бежит, время Aura.update за кадр, детали и источники частиц на зверя. Печатает таблицу, картинки не делает.
local Party, Animator, Aura, Rig2 = mod("Party"), mod("Animator"), mod("Aura"), mod("Rig")
local TEAM = { "snow_markhor", "night_panther", "sun_lion", "frost_mammoth", "storm_wolf", "spirit_stag" }
local said = {}
WS.CurrentCamera.CFrame = CFrame.lookAt(Vector3.new(0, 20, 60), Vector3.new(0, 5, 0))
for _, tier in PetData.TIER_ORDER do
	do
		local rigs = {}
		for i, id in TEAM do rigs[i] = Party.petRig(id, "normal", 11, nil, tier) end
		local parts, dust, beams = 0, 0, 0
		local a1 = Aura.list[1]
		local bag = { a1.core } for _, fx in a1.fx do table.insert(bag, fx.model) end
		for _, m in bag do
			if m:IsA("BasePart") then parts += 1 end
			for _, d in m:GetDescendants() do parts += if d:IsA("BasePart") then 1 else 0 dust += if d:IsA("ParticleEmitter") then 1 else 0 beams += if d:IsA("Beam") then 1 else 0 end
		end
		local sum, worst, n, flush = 0, 0, 0, 0
		for f = 1, 240 do
			local z = -f * 1.6
			WS.CurrentCamera.CFrame = CFrame.lookAt(Vector3.new(0, 20, 45 + z), Vector3.new(0, 5, z))
			for i, rig in rigs do Animator.step(rig, 1 / 60, CFrame.new((i % 2) * 14 - 7, 0, z - i * 8), "run", 95) end
			local t = os.clock() Aura.update(1 / 60) local d = os.clock() - t
			if f > 60 then sum += d n += 1 worst = math.max(worst, d) end
			local q = os.clock() Rig2.flush() if f > 60 then flush += os.clock() - q end
		end
		for _, rig in rigs do rig:destroy() end
		Aura.update(0)
		table.insert(said, `{tier}: в среднем {math.floor(sum / n * 1e5) / 100} мс, худший {math.floor(worst * 1e5) / 100}, сброс костей {math.floor(flush / n * 1e5) / 100}; деталей {parts}, частиц {dust}, лучей {beams}, осталось сияний {#Aura.list}`)
	end
end
-- Толпа: своя упряжка из пяти старших ступеней рядом и четыре чужие по пять в 40–200 studs.
do
	local rigs = {}
	for i = 1, 25 do rigs[i] = Party.petRig(TEAM[i % 6 + 1], "normal", 11, nil, PetData.TIER_ORDER[8 - i % 5]) end
	local sum, worst, n, live = 0, 0, 0, 0
	for f = 1, 240 do
		local z = -f * 1.6
		WS.CurrentCamera.CFrame = CFrame.lookAt(Vector3.new(0, 20, 45 + z), Vector3.new(0, 5, z))
		for i, rig in rigs do local t = (i - 1) // 5 Animator.step(rig, 1 / 60, CFrame.new((i % 2) * 14 - 7 + (t % 2) * 40, 0, z - (i % 5) * 8 - t * 40), "run", 95) end
		local t = os.clock() Aura.update(1 / 60) local d = os.clock() - t
		if f > 60 then sum += d n += 1 worst = math.max(worst, d) end
		Rig2.flush()
	end
	for _, a in Aura.list do for _, d in a.dust do if d.Enabled then live += 1 end end end
	table.insert(said, `толпа из 25: в среднем {math.floor(sum / n * 1e5) / 100} мс, худший {math.floor(worst * 1e5) / 100}, частицы включены у {live} источников`)
	for _, rig in rigs do rig:destroy() end
	Aura.update(0)
end
-- Качка: зверь стоит и дышит, на сколько десятых своего роста ходит тело и точки, за которые держится летающее сияние.
for _, tier in { "haunted", "cosmic", "shadow", "eternal" } do
	local rig = Party.petRig("sun_lion", "normal", 11, nil, tier)
	WS.CurrentCamera.CFrame = CFrame.lookAt(Vector3.new(0, 12, 30), Vector3.new(0, 5, 0))
	local a = Aura.list[#Aura.list]
	local lo, hi = {}, {}
	for f = 1, 900 do
		Animator.step(rig, 1 / 60, CFrame.new(), "idle", 0)
		Aura.update(1 / 60)
		Rig2.flush()
		if f > 300 then for i, v in { rig.nodes[1].world.Position.Y / a.s, a.mid.Y, a.tall, a.head } do lo[i], hi[i] = math.min(lo[i] or v, v), math.max(hi[i] or v, v) end end
	end
	table.insert(said, string.format("качка %s за 10 с покоя: тело %.3f, середина сияния %.3f, верх спины %.3f, темя %.3f", tier, hi[1] - lo[1], hi[2] - lo[2], hi[3] - lo[3], hi[4] - lo[4]))
	rig:destroy()
	Aura.update(0)
end
error("\n" .. table.concat(said, "\n"))
