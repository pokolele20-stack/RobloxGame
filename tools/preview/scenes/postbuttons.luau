-- Кнопки окна «Сияющее яйцо» без картинок: круг на снегу открывает окно, кнопка в каждом состоянии делает своё. postbuttons:pc и postbuttons:phone
local small = "--ARG" == "phone"
if small then env.view = Vector2.new(844, 390) end
local Ui, L = mod("Ui"), mod("L10n")
local acts = {}
local real_ = Ui.button Ui.button = function(p, text, pos, size, color, act, o) local b = real_(p, text, pos, size, color, act, o) table.insert(acts, { b, act }) return b end
local asked, Net = {}, require(RS.LihFolk.Net)
local old = Net.Request Net.Request = function(name, ...) table.insert(asked, name) return old(name, ...) end
WS:SetAttribute("Post", true) WS:SetAttribute("PostLeft", 83)
Hud.init() Windows.init() mod("PostView").init() Camp.build()
State.set(state({ speed = 9e6, best = 40000 }))
local called = 0
Hud.friend_ = function() called += 1 end
local fails = 0
local function check(name, good, note) fails += if good then 0 else 1 print((if good then "ok   " else "FAIL ") .. name .. " " .. tostring(note or "")) end
local function find(text) for i = #acts, 1, -1 do local b = acts[i][1] if b.frame:IsDescendantOf(gui) and b.label.Text == text then return b, acts[i][2] end end return nil end
local function put(n, o) local list = {} for i, k in n do table.insert(list, { id = 100 + i, n = k }) end State.data.post = { list = list, full = o.full or false, got = o.got or 0, no = o.no or 0 } end
answers["Post.Take"] = { egg = "egg_radiant", no = 17 }
for _, ru in { false, true } do
	L.ru = ru
	local tail = if ru then " ru" else " en"
	for name, s in { ["пусто"] = { {}, {}, "post_call" }, ["начал"] = { { 2, 1 }, {}, "post_call" }, ["собрал"] = { { 3, 3, 3, 3, 3 }, { full = true, no = 17 }, "post_take" }, ["опоздал"] = { { 3, 3, 3, 3, 3 }, { full = true, no = -1 }, "post_take" }, ["получил"] = { { 3, 3, 3, 3, 3 }, { full = true, got = 1, no = 17 }, "nests" } } do
		put(s[1], s[2]) WS:SetAttribute("PostLeft", if name == "опоздал" then 0 else 83)
		Windows.open("post") for _ = 1, 3 do frame(1 / 30, true) end
		check(name .. tail .. ": окно открыто", Hud.window == "post", Hud.window)
		local b, act = find(L.t(s[3]))
		check(name .. tail .. ": кнопка есть", b ~= nil, L.t(s[3]))
		if b then
			local before, was = #asked, called
			act() for _ = 1, 3 do frame(1 / 30, true) end task.wait()
			if s[3] == "post_call" then check(name .. tail .. ": зовёт друга, окно закрыто", called == was + 1 and Hud.window ~= "post", Hud.window)
			elseif s[3] == "post_take" then check(name .. tail .. ": просит яйцо один раз", asked[before + 1] == "Post.Take" and asked[before + 2] ~= "Post.Take", asked[before + 1])
			else check(name .. tail .. ": открывает яйца", Hud.window == "nests", Hud.window) end
		end
		Windows.close() for _ = 1, 3 do frame(1 / 30, true) end
	end
end
put({ 2 }, {}) WS:SetAttribute("PostLeft", 83)
root.CFrame = State.campSpawn() for _ = 1, 30 do frame(1 / 30, true) end
check("в стороне окна нет", Hud.window ~= "post", Hud.window)
root.CFrame = require(Shared.Post).AT * CFrame.new(0, 3, -21) for _ = 1, 60 do frame(1 / 30, true) end
check("встал в круг: окно открылось", Hud.window == "post", Hud.window)
print("ИТОГ провалов " .. fails)
return "[]"
