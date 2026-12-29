-- Встреча с великаном: giant:<мир>[,режим[,номер зерна[,часть 1, 2 или 3[,кадров в части, если мир тяжёлый[,от:до:шаг]]]]]. От и до: секунды от удара, шаг в тридцать вторых секунды (-0.6:0.9:3, это 11 кадров в секунду). Мир: snow, pine... режим: dodge (по умолчанию, сани уходят), hit (едут прямо в метку), side (камера сбоку, видно тело целиком), close (лицо вблизи: веки, взгляд, рот), drop (вблизи место третьего удара: клякса, лапа), lesson, phone и phonehit (844×390 со всем интерфейсом).
-- Кадры идут 8 раз в секунду: движение оценивают по листу, а не по одному кадру.
local ARGS = string.split("--ARG", ",")
local Strike, Sim, Track = require(Shared.Strike), require(Shared.Sim), require(Shared.Track)
local Controls, Path, Giants, TrackView = mod("Controls"), mod("Path"), mod("Giants"), mod("TrackView")
env.far = 430
local PHONE = ARGS[2] == "phone" or ARGS[2] == "phonehit"
local UI = PHONE or ARGS[2] == "lesson"
if PHONE then env.view = Vector2.new(844, 390) elseif not UI then env.view = Vector2.new(640, 360) end -- лист из мелких кадров
local zone, mode = 1, ARGS[2] or "dodge"
local HIT = mode == "hit" or mode == "phonehit"
local act = if string.sub(ARGS[1], -1) == "2" then 2 else 1 -- мир с двойкой: второй удар
for i, z in Zones.list do if z.id == (string.gsub(ARGS[1], "2$", "")) then zone = i end end
Strike.AWAKE[zone] = true
local part = tonumber(ARGS[4]) -- ответ облака не больше 4 МБ: длинная встреча снимается частями по 24 кадра (в кристаллах и грибах по 15, с интерфейсом по 14)
local s
local old = Sim.new
Sim.new = function(...) s = old(...) return s end
Hud.init()
local pets, t = team({ "storm_wolf:normal:900", "snow_markhor:normal:300", "night_panther:gold:200", "frost_jerboa:normal:100" })
local known = {}
for _, id in { "steer", "jump", "mush", "roller", "swing", "pulse", "drop", "mud", "bounce", "ramp", "egg", "power", "wild", "giant" } do known["l_" .. id] = id ~= "giant" or mode ~= "lesson" end
State.set(state({ speed = Zones.list[zone].need * 1.4 + 9000, world = zone, pets = pets, team = t, best = 0, runs = 9, sled = "sled_husky", settings = known }))
local seed = 977
local pick
-- Зерно, где удар правее середины: сани слева увернулись, прямо попадают.
for n = 1, 60 do
	local try = n * 70 + 13
	for _, spot in Track.giantsOf(try) do
		if spot.zone == zone and spot.act == act and not pick and (tonumber(ARGS[3]) == nil and spot.dice[1] < 0.5 or tonumber(ARGS[3]) == n) then seed, pick = try, spot end
	end
	if pick then break end
end
local go = { steer = 0, jump = false, duck = false, nitro = false }
Controls.read = function() return table.clone(go) end
RunView.begin(false, seed, Balance.runStats(State.data.speed, {}, Balance.sledList[2]), nil, nil, zone, zone)
for _ = 1, 80 do frame(1 / 30, false) end
local v = s.stats.cruise
s.wildNext = 99
s.d, s.lead, s.v, s.ghost, s.x = pick.d - v * 5.4, 110, v, 0, if HIT then 0 else -2
s.giantNext = pick.id
Sim.clear(s, { 50, v * 6 })
TrackView.open(s.d - 50, s.d + v * 6)
print("великан", pick.d, "зерно", seed, "скорость", v)
local n = 0
local win = string.split(ARGS[6] or "", ":")
local from, upto, every = tonumber(win[1]) or -4.8, tonumber(win[2]) or 4.2, tonumber(win[3]) or 4
local function side()
	local at = Giants.now().at
	local cam = WS.CurrentCamera
	cam.FieldOfView = 50
	cam.CFrame = CFrame.lookAt(Path.frame(at - 105, -58, 34).Position, Path.frame(at + 6, 40, 20).Position)
end
-- Камера перед мордой: так видно, закрыты ли глаза и куда он смотрит.
local function close(G)
	local at = G.rig:node(if G.rig.index.Head then "Head" else "Mid")
	local way = at.LookVector * Vector3.new(1, 0, 1)
	way = if way.Magnitude > 0.2 then way.Unit else G.home.LookVector
	local cam = WS.CurrentCamera
	cam.FieldOfView = 50
	-- У краба головы нет: глаза на стебельках высоко над ртом, нужно видеть и то и другое.
	if not G.rig.index.Head then
		cam.FieldOfView = 62
		at += Vector3.new(0, 7, 0)
	end
	cam.CFrame = CFrame.lookAt(at.Position + way * 72 + Vector3.new(0, 10, 0) + way:Cross(Vector3.yAxis) * 18, at.Position + way * 10)
end
-- Вблизи место третьего (или единственного) удара.
local spot
local function drop()
	local g = s.giant
	local blow = g and (g.blows[3] or g.blows[1])
	spot = if blow then { (blow.a + blow.b) / 2, blow.x } else spot
	if not spot then return end
	local cam = WS.CurrentCamera
	cam.FieldOfView = 50
	cam.CFrame = CFrame.lookAt(Path.frame(spot[1] - 34, spot[2] + 10, 20).Position, Path.frame(spot[1], spot[2], 5).Position)
end
local slow = if mode == "lesson" then 2.6 else 0
for k = 1, math.floor((9.5 + slow) * 32) do
	s.lead = math.max(s.lead, 60)
	local g = s.giant
	if g and not HIT then
		local to, jump, duck = Strike.play(g, s.d, s.x, s.v, 0.6)
		if g.how == "wind" then to = 4 end -- против ветра рулят к середине
		local wait = if mode == "lesson" then 0.5 else 0.45
		go.steer = if to and g.t > wait then Sim.toward(s, to) else 0
		go.jump, go.duck = jump, duck
	else go.steer, go.jump, go.duck = if g and g.t > 0.3 and not g.hit and g.how == "wind" then -1 elseif g and g.t > 0.3 and not g.hit then Sim.toward(s, if g.blows[1].kind == "lift" then (if g.blows[1].x > 0 then -18 else 18) else g.blows[1].x) else 0, false, false end -- едут прямо в метку
	frame(1 / 32, false)
	if k == 40 then TrackView.open(s.d - 50, s.d + v * 5) end
	local G = Giants.now()
	if k % every == 0 and G and G.t > from and G.t < upto then
		if mode == "side" then side() elseif mode == "close" then close(G) elseif mode == "drop" then drop() end
		n += 1
		if part and math.ceil(n / (tonumber(ARGS[5]) or if UI then 14 elseif zone == 3 or zone == 6 or zone == 7 then 15 else 24)) ~= part then continue end
		if UI then drawSigns() end
		shot(string.format("giant_%s_%s_%02d", ARGS[1], mode, n), not UI and "3d" or nil)
		print(n, string.format("t %.2f %s x %.1f d %.0f v %.0f", G.t, G.track, s.x, s.d - pick.d, s.v))
	end
end
return done()
