-- Вылупление и поимка: обычный, легендарный, секретный, дикий.
local Hatch = mod("Hatch")
Hud.init() Hatch.show({ s = "frost_jerboa", m = "normal", x = 0, egg = "egg_snow" }) shot("h1", "gui")
local function next(name, r)
	for _, g in gui:GetChildren() do if g.Name == "Hatch" then g:FindFirstChildWhichIsA("Frame"):FindFirstChildWhichIsA("TextButton", true):Destroy() end end
	Hatch.show(r) shot(name, "gui")
end
next("h2", { s = "sun_lion", m = "gold", x = 0, new = true, egg = "egg_desert" })
next("h3", { s = "void_tarasque", m = "normal", x = 0, new = true, egg = "egg_space" })
next("h4", { s = "dune_secretary", m = "normal", x = 0, wild = true, new = true })
return done()
