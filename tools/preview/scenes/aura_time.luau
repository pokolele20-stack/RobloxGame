-- Сколько стоит сияние: упряжка из шести зверей со ступенями бежит, время Aura.update за кадр, детали и источники частиц на зверя. Печатает таблицу, картинки не делает.
local Party, Animator, Aura, Rig2 = mod("Party"), mod("Animator"), mod("Aura"), mod("Rig")
local TEAM = { "snow_markhor", "night_panther", "sun_lion", "frost_mammoth", "storm_wolf", "spirit_stag" }
local said = {}
WS.CurrentCamera.CFrame = CFrame.lookAt(Vector3.new(0, 20, 60), Vector3.new(0, 5, 0))
for _, tier in { "mythic", "apocalyptic", "celestial", "eternal" } do
	for kind = 1, 3 do
		Aura.PICK[tier] = kind
		local rigs = {}
		for i, id in TEAM do rigs[i] = Party.petRig(id, "normal", 11, nil, tier) end
		local parts, dust, beams = 0, 0, 0
		local a1 = Aura.list[1]
		local bag = { a1.core } for _, fx in a1.fx do table.insert(bag, fx.model) end
		for _, m in bag do
			if m:IsA("BasePart") then parts += 1 end
			for _, d in m:GetDescendants() do parts += if d:IsA("BasePart") then 1 else 0 dust += if d:IsA("ParticleEmitter") then 1 else 0 beams += if d:IsA("Beam") then 1 else 0 end
		end
		local sum, worst, n, flush, base = 0, 0, 0, 0, 0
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
		local q = os.clock() for _ = 1, 0 do end
		table.insert(said, `{tier} {kind}: в среднем {math.floor(sum / n * 1e5) / 100} мс, худший {math.floor(worst * 1e5) / 100}, сброс костей {math.floor(flush / n * 1e5) / 100}; деталей {parts}, частиц {dust}, лучей {beams}, осталось сияний {#Aura.list}`)
	end
end
error("\n" .. table.concat(said, "\n"))
