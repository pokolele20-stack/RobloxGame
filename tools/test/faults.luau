-- Что ломалось на экранах игроков: журнал Faults. VERSION заменяет faults.sh.
local ok, all = pcall(function() return game:GetService("DataStoreService"):GetDataStore("Faults_1"):GetAsync("VERSION") end)
if not ok or not all then return "пусто: " .. tostring(all) end
local list = {}
for text, times in all do table.insert(list, { times, text }) end
table.sort(list, function(a, b) return a[1] > b[1] end)
for i, row in list do list[i] = row[1] .. " раз: " .. row[2] end
return table.concat(list, "\n---\n")
