-- Сияние вечной ступени на зайчике (bunny.mjs): bunny:eternal. Зайчик стоит в начале координат мордой к -Z, сцена сама переставит его куда надо.
local Animator, Aura = mod("Animator"), mod("Aura")
_G.Soft, _G.Near = true, 60
setup({ "frost_jerboa:normal:100" }, "sled_start")
root.CFrame = CFrame.new(0, -300, 0)
WS.CurrentCamera.CFrame = CFrame.lookAt(Vector3.new(0, 1006, -24), Vector3.new(0, 1003, 0))
math.randomseed(7)
local rig = PartyT.petRig("frost_jerboa", "normal", 6, nil, if ARG == "eternal" then "eternal" else nil)
local at = CFrame.new(0, 1000, 0)
for _, a in Aura.list do a.t, a.rnd = 0, Random.new(5) end
local function idle(sec, record)
	for _ = 1, math.floor(sec * HZ + 0.5) do
		tapeClock += 1 / HZ
		Animator.step(rig, 1 / HZ, at, "idle", 0)
		Aura.update(1 / HZ) Rig.flush() FxRec.update(1 / HZ)
		if record then snap() end
	end
end
idle(13, false)
print("рост", rig.size.Y, rig.height)
idle(7, true)
return tapeOut()
