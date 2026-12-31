-- Очередь загрузки: у новичка сначала фильм, у остальных лагерь и своё, дальние миры в конце. Модели и миры настоящие.
local RS = game:GetService("ReplicatedStorage")
local Loading = require(game:GetService("ReplicatedFirst").First.Loading)
local zones = require(RS.Shared.Zones).list
local names, files = {}, {}
for _, m in RS.Models:GetChildren() do
	table.insert(names, m.Name)
	files[m.Name] = 0
	for _, d in m:GetDescendants() do if d:IsA("MeshPart") then files[m.Name] += 1 end end
end
table.sort(names)
local out = {}
local function ok(name, good, note) table.insert(out, (if good then "ok   " else "FAIL ") .. name .. " " .. tostring(note or "")) end
local function me(o) return { GetAttribute = function(_, k) return o[k] end } end
local function sum(list) local n = 0 for _, id in list do n += files[id] or 0 end return n end
local function where(id, ...) for i, list in { ... } do if table.find(list, id) then return i end end return 0 end
local vest, look = Instance.new("MeshPart"), Instance.new("SurfaceAppearance")
look.Parent = vest
pcall(function() look.ColorMap = "rbxassetid://1" end)
ok("одежда с SurfaceAppearance загрузку не держит", Loading.has({ vest }))
local whole = 0
for id, n in files do whole += n end
local new = me({ Intro = false, Speed = 0, Best = 0, Tread = 1, Team = "frost_jerboa:normal:1", Nests = "", Sled = "sled_start" })
local old = me({ Intro = true, Speed = 4e7, Best = 21000, Tread = 5, Team = "phoenix:gold:30:T,candy_baku:normal:3", Nests = "egg_crystal@17", Sled = "sled_lava" })
-- Почта с моржом: вход тот же до файла, морж со скарбом первым после входа, без почты он в самом конце.
for name, who in { new = new, old = old } do
	local eggs = require(RS.Shared.Eggs).eggs
	local a0, _, c0 = Loading.plan(who, zones, names, eggs)
	local a1, b1 = Loading.plan(who, zones, names, eggs, true)
	ok(name .. ": почта входа не меняет", table.concat(a0, ",") == table.concat(a1, ","), sum(a0) .. " " .. sum(a1))
	local far, own = 0, 0
	for _, id in names do if string.find(id, "^post_") or id == "egg_radiant" then own += files[id] far = math.max(far, where(id, b1)) end end
	local at = table.find(b1, "post_walrus") or 999
	ok(name .. ": морж сразу за входом", far == 1 and table.find(c0, "post_walrus") ~= nil and (name == "new" or at < 12), at .. " файлов " .. own)
end
for name, who in { new = new, old = old } do
	local a, b, c = Loading.plan(who, zones, names, require(RS.Shared.Eggs).eggs)
	local seen, twice, missing, unknown = {}, 0, 0, {}
	for _, list in { a, b, c } do for _, id in list do if seen[id] then twice += 1 end seen[id] = true if not files[id] then table.insert(unknown, id) end end end
	for _, id in names do if not seen[id] then missing += 1 end end
	ok(name .. ": каждая модель ровно один раз", twice == 0 and missing == 0, twice .. " " .. missing)
	ok(name .. ": имена есть в сборке", #unknown == 0, table.concat(unknown, " "))
	table.insert(out, `     {name}: до входа файлов {sum(a)}, трасса {sum(b)}, потом {sum(c)}, всего {whole}`)
	local own = name == "new" and "shell_snow" or "shell_crystal"
	ok(name .. ": скорлупа своего яйца сразу после входа", where(own, a, b, c) == 2, where(own, a, b, c))
	if name == "new" then
		ok("новичок: фильм до входа, логово до входа, костёр во время фильма", where("sled_husky", a, b, c) == 1 and where("den", a, b, c) == 1 and where("campfire", a, b, c) == 2)
		ok("новичок: второй мир раньше восьмого", table.find(c, "pine_a") < table.find(c, "space_a"))
	else
		ok("вернувшийся: свои звери, яйцо, дорожка до входа", where("phoenix", a) == 1 and where("candy_baku", a) == 1 and where("egg_crystal", a) == 1 and where("mill_3", a) == 1)
		ok("вернувшийся: свой мир сразу за лагерем", where("desert_a", a, b, c) == 2 and where("dune_ammit", a, b, c) == 2 and where("sled_lava", a, b, c) == 2)
		ok("вернувшийся: следующий мир раньше прежних", table.find(c, "candy_a") < table.find(c, "pine_a"))
	end
end
-- Игра снежками: быстрые нажатия не ломают кадр, восьмой снежок будит чихом, чужой глаз после загрузки закрыт.
do
	local Toy = require(game:GetService("ReplicatedFirst").First.Toy)
	local screen = Loading.draw(game:GetService("Workspace"))
	local fine, why = pcall(function()
		for i = 1, 900 do
			local t = i / 60
			if i % 3 == 0 then
				Toy.toss(Vector2.new(math.random(-900, 900), math.random(-400, 400)), t, Vector2.new(640, 360), true)
			end
			Loading.paint(t, i / 900, Vector2.new(1280, 720))
		end
	end)
	ok("снежки 15 секунд подряд без ошибок", fine, why)
	local big = 0
	for i = 1, 300 do
		local t = 100 + i / 60
		if i % 20 == 1 and i < 240 then
			Toy.toss(Vector2.new(0, 120), t, Vector2.new(640, 360), true)
		end
		big = math.max(big, Toy.paint(t, Vector2.new(640, 360), 1, 0))
	end
	ok("йети просыпается и засыпает", big == 1 and Toy.paint(110, Vector2.new(640, 360), 1, 0) == 0, big)
	screen:Destroy()
end
return table.concat(out, "\n")
