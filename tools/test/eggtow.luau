-- Идёт за сценой tools/preview/scenes/egg.luau, собирает tools/test/eggtow.sh <часть>.
local log = {}
local function check(name, cond, extra) table.insert(log, (if cond then "ok   " else "FAIL ") .. name .. (if extra ~= nil then " | " .. tostring(extra) else "")) end
local function shells() local k = 0 for _, x in WS:GetDescendants() do if x:IsA("Model") and string.sub(x.Name, 1, 4) == "hot_" then k += 1 end end return k end
local function reset() RunView.leave() clock, swing, i = 0, -1, 1 table.clear(seen) end
-- Каюр едет, лента пишется. off: третий сошёл через столько секунд после события key.
local off, key = nil, nil
local function quits() if off and seen[key] and clock - seen[key] >= off and not seen.off then seen.off = clock on["Tow.Off"]() end end
local function record(name, catch, long, offKey, offAt)
	what, how, off, key = name, catch, offAt, offKey
	reset() tape, wire = {}, {}
	begin(true) go(0.2) PairView.go(1)
	local top = 0
	go(long, false, function()
		drive() quits()
		if seen.off and s.egg3 and seen.told == nil then seen.told = clock on["Pair.Help"](6) end
		top = math.max(top, shells())
	end)
	return wire, top, shells(), s.egg3 == nil
end
-- Та же лента глазами друга (tail = false) или третьего.
local function watch(name, line, tail, long, each)
	what = name reset() tape, wire = line, {}
	begin(false, tail) go(0.2) PairView.go(1)
	local top = 0
	go(long, false, function()
		guest() quits()
		if each then each(Egg.spy()) end
		top = math.max(top, shells())
	end)
	return wire, top, shells(), s.egg3 == nil
end
local function sent(w, name) local k = 0 for _, x in w do if x.name == name then k += 1 end end return k end
local function clean(name, top, left, over) check(name .. ": яйцо одно и ничего не осталось", top == 1 and left == 0 and over, `{top} {left} {over}`) end
local LONG = 24
if part == "catch" then
	local line, top = record("catch1", 1, 25)
	check("каюр: яйцо одно", top == 1, top)
	local mine, hands = false, 0
	local w = watch("catch1", line, true, 25, function(m) if Egg.mine() then mine = true end if seen.egg_catch and m.mode == "hold" then hands += 1 end end)
	check("третий: яйцо его", mine) check("третий: нажатие ушло один раз", sent(w, "Pair.Egg") == 1, sent(w, "Pair.Egg")) check("третий: подсечка ждала", sent(w, "Tow.Trip") == 0)
	check("третий: поймал и везёт", hands > 10, hands)
	check("третий: кнопка с яйцом", env.gui.Pair:FindFirstChild("Trip", true) == nil or env.gui.Pair:FindFirstChild("Trip", true).Visible)
	local tossed, busy, kept = 0, false, 0
	w = watch("catch1", line, false, 25, function(m) if m.mode == "hold" or m.mode == "air" then if clock % 0.9 < 1 / FPS then PairView.throw() end if Egg.busy() or Egg.mine() then busy = true end end if seen.egg_catch and m.mode == "hold" then kept += 1 end end)
	tossed = sent(w, "Pair.Throw")
	check("друг: кидает, пока яйцо у третьего", tossed >= 3, tossed) check("друг: его яйцо не занимает", not busy) check("друг: нажатия яйцу не ушли", sent(w, "Pair.Egg") == 0)
	check("друг: видит пойманное", kept > 10, kept)
elseif part == "miss" then
	local line, top, left, over = record("miss", 1, LONG)
	clean("каюр, промах", top, left, over)
	_, top, left, over = watch("miss", line, true, LONG) clean("третий, промах", top, left, over)
	check("третий: яйцо отпустило", not Egg.mine() and not Egg.press())
	_, top, left, over = watch("miss", line, false, LONG) clean("друг, промах", top, left, over)
elseif part == "held" then
	for _, x in { "held", "heldair", "heldroll" } do
		what, how = x, 0
		local _, top, left = record(x, 0, 22)
		check("поймали, " .. x .. ": яйцо одно", top == 1 and left <= 1, `{top} {left}`)
		check("поймали, " .. x .. ": заезд встал", s.caught, s.egg3 and s.egg3.mode)
		RunView.leave()
		check("поймали, " .. x .. ": в лагере яйца нет", shells() == 0 and Egg.spy() == nil and not Tube.on(), shells())
	end
else -- third сошёл: до яйца, пока катится, в руках, в воздухе
	local key_ = ({ offroll = "egg_roll", offhold = "egg_got", offair = "egg_out" })[part]
	local line, top, left, over = record("miss", 1, LONG, key_, 0.5)
	clean("каюр, " .. part, top, left, over) check("ватрушки нет", not Tube.on())
	_, top, left, over = watch("miss", line, false, LONG) clean("друг, " .. part, top, left, over)
	PairView.throw() check("друг дальше свободен", not Egg.busy() and not Egg.mine())
end
return table.concat(log, "\n")
