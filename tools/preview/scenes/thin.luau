-- Сколько видно на трассе. thin:<миры>[:phone][:shot]: 12 с езды, дважды в секунду детали в конусе камеры до 1300 studs по моделям и время стройки трассы. Треугольники считает tools/preview/thin.py.
local arg = string.split("--ARG", ":")
local TV, Sim = mod("TrackView"), require(Shared.Sim)
TV.small = table.find(arg, "phone") ~= nil
env.view = if TV.small then Vector2.new(844, 390) else Vector2.new(1280, 720)
Hud.init()
local pets, t = team({ "storm_wolf:normal:100", "frost_jerboa:normal:40", "leaf_pangolin:normal:100" })
local s local old = Sim.new Sim.new = function(...) s = old(...) return s end
State.set(state({ speed = 9e12, pets = pets, team = t, best = 90000, runs = 9 }))
local spent, update = 0, TV.update
TV.update = function(...) local a = os.clock() update(...) spent += os.clock() - a end
local function look(kinds)
	local cam = WS.CurrentCamera
	local ty = math.tan(math.rad(cam.FieldOfView / 2)) local tx = ty * env.view.X / env.view.Y
	for _, p in WS.Live:GetDescendants() do if p:IsA("BasePart") and p.Transparency < 1 then
		local q, r = cam.CFrame:PointToObjectSpace(p.Position), p.Size.Magnitude / 2
		if q.Z < r and -q.Z < 1300 + r and math.abs(q.X) < -q.Z * tx + r * 1.5 and math.abs(q.Y) < -q.Z * ty + r * 1.5 then
			local up = p:FindFirstAncestorWhichIsA("Model") local key = (if up then up.Name else p.Name) .. (if p.CastShadow then "*" else "")
			kinds[key] = (kinds[key] or 0) + 1
		end
	end end
end
for w in string.gmatch(arg[1], "%d+") do
	w = tonumber(w)
	local a = os.clock() RunView.begin(false, 977, State.data.stats, nil, nil, w, 8, true) local begun = (os.clock() - a) * 1000
	local kinds, looks, all, from = {}, 0, 0, 0
	for i = 1, 60 * 16 do
		s.lead, s.ghost, s.stats.cruise = 60, 9, 150
		if i == 241 then spent, from = 0, s.d end
		frame(1 / 60, false)
		if i > 240 and i % 30 == 0 then looks += 1 look(kinds) for _, p in WS.Live:GetDescendants() do if p:IsA("BasePart") then all += 1 end end end
		if i == 520 and table.find(arg, "shot") then shot(`thin{w}{if TV.small then "p" else "w"}`) end
		if i % 60 == 0 then task.wait() end
	end
	local text = {} for k, n in kinds do table.insert(text, k .. "=" .. r3(n / looks)) end
	print(`ВИД {w} {if TV.small then "phone" else "pc"} начало {r3(begun)} стройка на 1000 studs {r3(spent * 1e6 / (s.d - from))} всего {r3(all / looks)} | {table.concat(text, " ")}`)
	RunView.stop() task.wait()
end
return done()
