-- Позы зверей своей площадки, йети и пьедестала числами: сравнить два черновика. --ARG: которая команда. Камера издали видит всё сразу: что вне кадра, стоит на паузе и сравнению не поддаётся.
local TEAM = ({ { "void_tarasque:normal:9000", "crystal_dragon:normal:9000", "yeti_king:normal:900", "celestial_qilin:normal:900:mythic", "astral_leviathan:normal:9000" }, { "storm_wolf:gold:100", "snow_markhor:rainbow:3000", "frost_jerboa:normal:9" }, { "candy_kraken:ice:9000", "leaf_pangolin:normal:40:cosmic", "candy_baku:normal:20", "prism_mantis:normal:80:shadow" } })[tonumber("--ARG") or 1]
local pets, t = team(TEAM)
State.set(state({ speed = 9e6, pets = pets, team = t, best = 9000, sled = "sled_husky", tread = 4, settings = { g_done = true } }))
Camp.build() Hud.init() Windows.init()
root.CFrame = State.campSpawn()
local base = require(Shared.Plots).frame(1).Position
local out = {}
-- Случай у каждого зверя свой и одинаковый от запуска к запуску.
local Beast, turns = mod("Beast"), {}
local real = Beast.step
Beast.step = function(rig, ...) turns[rig] = (turns[rig] or 0) + 1 math.randomseed(string.byte(rig.id, 2) * 100000 + #rig.id * 5000 + turns[rig]) return real(rig, ...) end
local eye, look = Vector3.new(0, 70, 440), Vector3.new(0, 0, 0)
local function run(label, at, n)
	WS.CurrentCamera.CFrame = CFrame.lookAt(eye, look)
	for i = 1, n do Camp.update(1 / 60, true) WS.CurrentCamera.CFrame = CFrame.lookAt(eye, look) Rig.flush() end
	for _, m in WS.Live:GetChildren() do
		local first = m:FindFirstChildWhichIsA("Bone", true)
		if first and m:GetAttribute("Skin") and ((first.TransformedWorldCFrame.Position - at) * Vector3.new(1, 0, 1)).Magnitude < 45 then
			local sum = {}
			for _, b in m:GetDescendants() do if b:IsA("Bone") then local p = b.TransformedWorldCFrame if p.Position.Y > -100 then for _, v in { p:GetComponents() } do sum[#sum + 1] = string.format("%.3f", v) end end end end
			out[#out + 1] = label .. " " .. m.Name .. " " .. table.concat(sum, " ")
		end
	end
end
run("площадка", base, 150)
run("йети", Vector3.new(96, 5, -150), 90)
run("пьедестал", Vector3.new(0, 6, 262), 90)
table.sort(out) print("ПОЗЫ\n" .. table.concat(out, "\n")) return "[]"
