-- Набор, который первым двадцати дешевле: общий счёт на все серверы, бронь места, отказ, выход, сбой хранилища.
-- bash tools/roblox/run_luau.sh tools/test/scarce.luau
local RS, SSS = game:GetService("ReplicatedStorage"), game:GetService("ServerScriptService")
local log, fails = {}, 0
local function check(name, cond, extra)
	if not cond then fails += 1 end
	table.insert(log, (cond and "ok   " or "FAIL ") .. name .. (extra ~= nil and (" | " .. tostring(extra)) or ""))
end
local Products, Config = require(RS.Shared.Products), require(RS.LihFolkConfig)
local PlayerData, Receipts, Scarce = require(SSS.LihFolk.PlayerData), require(SSS.LihFolk.Receipts), require(SSS.Server.Game.Scarce)
PlayerData.RegisterSlice = function() end
Receipts.Init(Config.Receipts)
local KEY = "DomePack"
local def = Products.products[KEY]
local late = Products.products[def.late]
check("цены 999 и 2999, оба товара созданы", def.price == 999 and late.price == 2999 and def.id > 0 and late.id > 0 and def.id ~= late.id, `{def.id} {late.id}`)
check("первых ровно двадцать", def.count == 20)
check("второй раз не купить", def.limit == 1 and late.limit == 1)
local function copy(v) if type(v) ~= "table" then return v end local o = {} for k, x in v do o[k] = copy(x) end return o end
local cell, broken, now, rival = nil, false, 1e9, nil
Scarce.now = function() return now end
Scarce.waits = { 0, 0 }
Scarce.read = function() if broken then return false, "нет связи" end return true, copy(cell) end
Scarce.write = function(_, change)
	return (pcall(function()
		if broken then error("нет связи") end
		if rival then change(copy(cell)) local r = rival rival = nil r() end -- чужая запись посреди нашей: Roblox повторяет
		local out = change(copy(cell))
		if out ~= nil then cell = copy(out) end
	end))
end
local function left() return workspace:GetAttribute("Left" .. KEY) end
local function n(t) local c = 0 for _ in t do c += 1 end return c end
Scarce.pull(KEY)
check("никто не купил: осталось 20", left() == 20, left())
local ok, why = Scarce.hold(KEY, "1")
check("первый видит окно", ok and why == nil)
check("бронь не продажа: осталось 20", left() == 20)
Scarce.closed(KEY, "1", false)
check("отказался: место свободно", n(cell.H) == 0)
for i = 1, 19 do assert(Scarce.hold(KEY, tostring(i))) Scarce.closed(KEY, tostring(i), true) Scarce.sold(KEY, tostring(i)) end
check("19 продано, осталось 1", left() == 1 and n(cell.O) == 19 and n(cell.H) == 0, left())
Scarce.sold(KEY, "7") Scarce.sold(KEY, "7")
check("повтор чека второй раз не считается", n(cell.O) == 19)
check("двадцатый видит окно", (Scarce.hold(KEY, "20")))
ok, why = Scarce.hold(KEY, "21")
check("двадцать первый ждёт, пока двадцатый решает", not ok and why == "Held", why)
check("двадцатый может нажать ещё раз", (Scarce.hold(KEY, "20")))
now += 16 * 60
check("двадцатый пропал: через 15 минут место у другого", (Scarce.hold(KEY, "21")))
ok, why = Scarce.hold(KEY, "20")
check("и теперь ждёт он", not ok and why == "Held")
Scarce.closed(KEY, "21", true)
now += 3600
ok, why = Scarce.hold(KEY, "22")
check("заплатил, чек ещё не дошёл: место занято", not ok and why == "Held")
Scarce.closed(KEY, "99", true)
check("чужой сигнал о покупке без брони ничего не занимает", n(cell.H) == 1 and n(cell.O) == 19)
Scarce.sold(KEY, "21")
check("двадцать продано: осталось 0", left() == 0)
ok, why = Scarce.hold(KEY, "22")
check("двадцать первый по 999 не купит", not ok and why == "SoldOut", why)
-- Два сервера разом на последнее место.
cell.O["21"] = nil
rival = function() assert(Scarce.hold(KEY, "31")) end
ok, why = Scarce.hold(KEY, "30")
check("два сервера разом: место одно", not ok and why == "Held" and n(cell.H) == 1, why)
-- Хранилище.
broken = true
ok, why = Scarce.hold(KEY, "40")
check("хранилище молчит: не продаём", not ok and why == "NetworkError", why)
Scarce.sold(KEY, "31")
broken = false
check("запись не прошла: счёт прежний", n(cell.O) == 19)
Scarce.sold(KEY, "31")
check("при входе дописано", n(cell.O) == 20)
cell = { O = "мусор" }
ok, why = Scarce.hold(KEY, "41")
check("испорченный счёт не считается пустым", not ok and why == "NetworkError")
table.insert(log, "FAIL всего " .. fails)
return table.concat(log, "\n")
