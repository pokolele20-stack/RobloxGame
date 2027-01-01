-- Правка двора никого не переставляет: в миг, когда новый план дошёл, зверь там же, где был по старому. И на занятом сервере, где на план остаётся доля кадра.
-- python3 tools/test/bundle.py tools/test/shift.luau && luau -O2 --codegen out/test.luau -a <зёрен>
local real, slow = os.clock, 1
os = { clock = function() return real() * slow end, time = os.time } :: any
Instance = { new = function() return { Value = "" } end } :: any
PROFILE = { Pets = {}, Team = {}, Trek = {} } :: any
task = { spawn = function(_, why) error(why, 0) end } :: any
require("Cf")
local Paths, Walk, Decor = require("Paths"), require("Walk"), require("Decor")
local T, fails = 7e8, 0
Paths.now = function() return T end
local function run(secs: number, f: (() -> ())?)
	for _ = 1, secs * 60 do
		T += 1 / 60
		Paths.step()
		if f then f() end
	end
end
local base = Decor.pack(Decor.START[2])
for _, k in { 1, 3, 5 } do
	for mode, name in { "убрали", "повернули", "убрали и поставили другую" } do
		local plans, far, where = 0, 0, ""
		for seed = 1, tonumber(({ ... })[1]) or 12 do
			math.randomseed(seed * 31 + mode)
			T, slow = 7e8 + seed * 5000, k
			local at = { Decor = base, Home = "sun_lion:normal:9,moss_shoebill:normal:10,frost_jerboa:normal:10", Team = "storm_wolf:gold:40,snow_markhor:normal:20" }
			local me: any = { GetAttribute = function(_, k) return at[k] end, SetAttribute = function(_, k, v) at[k] = v end, IsA = function() return false end }
			Paths.join(me)
			local box: any = Paths.box(me)
			run(45 + seed % 17)
			for round = 1, 6 do
				at.Decor = base
				run(13 + (seed * 7 + round * 5) % 11)
				local list, aim = Decor.unpack(base), nil :: any
				for _, a in Walk.read(box.Value) do
					for _, act in a.acts do
						aim = aim or act.cx >= 0 and act.a > T + 0.2 * ((seed + round) % 20) and act or nil -- к этой вещи идут или вот-вот пойдут
					end
				end
				for i, t in if aim then list else {} do
					if t.cx == aim.cx and t.cz == aim.cz then
						if mode == 2 then t.r = (t.r + 1) % 4 else table.remove(list, i) end
						break
					end
				end
				local ball = if mode == 3 then Decor.near(list, Decor.snap("ball", 0, 0, 40)) else nil
				if ball then table.insert(list, ball) end
				at.Decor = Decor.pack(list)
				local was = box.Value
				run(4, function()
					if box.Value == was then return end
					plans += 1
					for _, a in Walk.read(box.Value) do
						for _, b in Walk.read(was) do
							if a.role == b.role and a.s == b.s and Walk.here(a, T) and Walk.here(b, T) then
								local x, z = Walk.place(a, T)
								local x2, z2 = Walk.place(b, T)
								local d = math.sqrt((x - x2) ^ 2 + (z - z2) ^ 2)
								if d > far then far, where = d, `{a.s}, зерно {seed}, круг {round}` end
							end
						end
					end
					was = box.Value
				end)
			end
			Paths.leave(me)
		end
		if far > 0.3 then fails += 1 end
		print(string.format("%s сервер медленнее в %d, %s: никого не перенесло | планов %d, дальше всего %.2f %s", if far > 0.3 then "FAIL" else "ok  ", k, name, plans, far, where))
	end
end
assert(fails == 0, "провалов " .. fails)
