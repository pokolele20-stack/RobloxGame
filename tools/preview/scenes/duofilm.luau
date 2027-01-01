-- Моменты окна «Вдвоём» (DuoFilm), как их видит игрок: SCENE=duofilm strip.sh <сцена>[_<кадров в секунду>]. Слово win вместо сцены: само окно целиком, с камерой и сменой моментов.
-- SCENE=duofilm strip.sh cost: сколько стоит сборка и кадр каждого момента.
local arg = string.split("--ARG", "_")
local Film = mod("DuoFilm")
Hud.init() Windows.init()
local cam = WS.CurrentCamera
if arg[1] == "cost" then
	local out = {}
	for _, name in Film.NAMES do
		local longest, last = 0, os.clock()
		local a = os.clock()
		local film = Film.new(name, WS, CFrame.new(20000, 0, 20000), function() local now = os.clock() longest = math.max(longest, now - last) last = now end)
		local built = os.clock() - a
		local p0 = os.clock() film:show(true) local put = os.clock() - p0
		local t0 = os.clock()
		for i = 1, 300 do film:step(i / 60) end
		local each = (os.clock() - t0) / 300 * 1000
		local parts, bones = 0, 0
		for _, p in film.model:GetDescendants() do if p:IsA("BasePart") then parts += 1 end end
		for _, b in film.beasts do bones += #b.bones end
		table.insert(out, string.format("%s сборка %.0f мс, самый долгий кусок %.1f, встаёт %.1f, кадр %.3f, деталей %d, живых %d, костей %d", name, built * 1000, longest * 1000, put * 1000, each, parts, #film.live, bones))
		film:destroy()
		task.wait()
	end
	error("COST " .. table.concat(out, " | "))
end
local hz = tonumber(arg[2]) or 30
FPS = hz
local World = mod("World")
if arg[1] == "win" then
	local Duo = mod("Duo")
	Duo.init()
	Hud.invite = function() end
	Duo.show(nil)
	for i = 1, (tonumber(arg[3]) or 12) * hz do
		Duo.step(1 / hz)
		World.update(1 / hz)
		snap()
		if i % 10 == 0 then task.wait() end
	end
	return tapeOut()
end
local film = Film.new(arg[1], WS, CFrame.new(20000, 0, 20000))
film:show(true)
World.stage = film:light()
cam.CameraType = Enum.CameraType.Scriptable
for i = 0, math.floor(film.long * hz) do
	cam.CFrame, cam.FieldOfView = film:step(i / hz)
	film:spray(i / hz, i == 0)
	World.update(1 / hz)
	snap()
	if i % 10 == 9 then task.wait() end
end
return tapeOut()
