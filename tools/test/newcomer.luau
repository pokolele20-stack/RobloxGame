-- К новой вещи прибегает свой: жильцы есть у каждого, вся команда живёт дома.
-- python3 tools/test/bundle.py tools/test/newcomer.luau && luau -O2 --codegen out/test.luau
Instance = { new = function() return { Value = "" } end } :: any
PROFILE = { Pets = {}, Team = {}, Trek = {} } :: any
task = { spawn = function(_, why) error(why, 0) end } :: any
require("Cf")
local Paths, Walk, Decor = require("Paths"), require("Walk"), require("Decor")
local T, fails = 7e8, 0
Paths.now = function() return T end
local function check(name, cond, extra) if not cond then fails += 1 end print((cond and "ok   " or "FAIL ") .. name .. " | " .. tostring(extra)) end
for level = 1, 3 do for _, home in { "frost_jerboa:normal:9" } do
	local came, first, worst, straight = 0, 0, 0, 0
	for seed = 1, 20 do
		math.randomseed(seed) T += 5000
		local at = { Decor = Decor.pack(Decor.START[level]), Home = home, Team = "storm_wolf:normal:3" }
		local me: any = { GetAttribute = function(_, k) return at[k] end, SetAttribute = function(_, k, v) at[k] = v end, IsA = function() return false end }
		Paths.join(me)
		local box: any = Paths.box(me)
		local function run(secs, f) for _ = 1, secs * 30 do T += 1 / 30 Paths.step() if f and f() then return true end end return false end
		run(4)
		local list = Decor.unpack(at.Decor)
		local t = Decor.near(list, Decor.snap("box", 1, 0, 40)) :: any
		table.insert(list, t) at.Decor = Decor.pack(list)
		local since, first_ = T, nil :: boolean?
		local ok = run(25, function()
			for _, k in Walk.read(box.Value) do local act = Walk.doing(k, T) if act and act.cx >= 0 and k.role == "visit" == (home == "") and T > since + 2 then first_ = first_ or act.cx == t.cx and act.cz == t.cz end if act and act.cx == t.cx and act.cz == t.cz then return true end end
			return false
		end)
		if first_ then straight += 1 end
		if ok then came += 1 first += T - since worst = math.max(worst, T - since) end
		Paths.leave(me)
	end
	check(`двор {level}, {if home == "" then "жильцов нет" else "есть жилец"}: к новой вещи пришли`, came >= 18 and (home ~= "" or straight >= 18), string.format("%d из 20, сразу к ней %d, в среднем через %.1f с, дольше всего %.1f с", came, straight, first / math.max(1, came), worst))
end end
assert(fails == 0, "провалов " .. fails)
