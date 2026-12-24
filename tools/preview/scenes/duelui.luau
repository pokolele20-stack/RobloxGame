-- Карточки гонки вдвоём в лагере. duelui[:ru][:phone]
local arg = string.split("--ARG", ":")
local ru, small = table.find(arg, "ru") ~= nil, table.find(arg, "phone") ~= nil
mod("L10n").ru = ru
if small then env.view = Vector2.new(844, 390) end
local DuelHud, AdminPanel = mod("DuelHud"), mod("AdminPanel")
local clicks, button = {}, mod("Ui").button
mod("Ui").button = function(a, text, x, y, z, act, ...) clicks[text] = act return button(a, text, x, y, z, act, ...) end
me.GetAttributeChangedSignal = function() return Instance.new("BindableEvent").Event end
Hud.init() Windows.init() Camp.build() DuelHud.init()
local pets, t = team({ "storm_wolf:normal:200", "snow_markhor:normal:120", "sun_lion:gold:60" })
State.set(state({ speed = 8e7, coins = 75000, pets = pets, team = t, best = 12480, runs = 30, world = 5, wins = 4, settings = { g_done = true } }))
for i, n in { "NordicFox", "Pavel_2014", "sledqueen", "Tundra88", "Olaf", "Mika_the_Fox99" } do
	local at = { Speed = 10 ^ (i + 2.3), Best = ({ 900, 3400, 7200, 11800, 16000, 26000 })[i], Admin = i == 5 or nil, Wins = ({ 7, 0, 134, 0, 21, 2 })[i] }
	table.insert(env.players, setmetatable({ DisplayName = n, Name = n, UserId = i + 20, GetAttribute = function(_, k) return at[k] end }, { __index = me }))
end
me.attrs.Speed, me.attrs.Best, me.attrs.Wins = 8e7, 12480, 4
Hud.invite = function() end Hud.who()
root.CFrame = State.campSpawn()
for _ = 1, 30 do frame(1 / 30, true) end
WS.CurrentCamera.CFrame = CFrame.lookAt(Vector3.new(-8, 14, 150), Vector3.new(-66, 5, 122))
local tail = (if ru then "_ru" else "") .. (if small then "_phone" else "")
local fox = env.players[2]
shot("du_list" .. tail)
DuelHud.hint(Hud.other()) shot("du_hint" .. tail) DuelHud.closeHint()
DuelHud.card(fox, 21, function() end, function() end)
DuelHud.cardState("ask") shot("du_card" .. tail)
DuelHud.cardState("wait") shot("du_wait" .. tail, "gui")
DuelHud.cardState("New") shot("du_why" .. tail, "gui")
DuelHud.closeCard()
DuelHud.invite({ id = 21, name = "NordicFox", world = 3, wins = 7 }, function() end) shot("du_invite" .. tail)
DuelHud.closeInvite()
State.data.world = 8 DuelHud.invite({ id = 21, name = "NordicFox", world = 3, wins = 7 }, function() end) shot("du_invite8" .. tail, "gui") DuelHud.closeInvite()
DuelHud.card(fox, 21, function() end, function() end) DuelHud.cardState("ask") shot("du_card8" .. tail, "gui") DuelHud.closeCard() State.data.world = 5
Windows.open("settings") for _ = 1, 3 do frame(1 / 30, true) end shot("du_settings" .. tail, "gui") Windows.close()
answers["Leaderboard.Get"] = {}
for i, n in { "NordicFox", "Pavel_2014", "sledqueen", "Игрок", "Mika", "Tundra88", "Olaf" } do table.insert(answers["Leaderboard.Get"], { rank = i, userId = if i == 4 then 1 else i + 9, displayName = n, value = 41 - i * 4 }) end
Windows.open("top") for _ = 1, 3 do frame(1 / 30, true) end
if clicks[mod("L10n").t("duel_wins")] then clicks[mod("L10n").t("duel_wins")]() end
for _ = 1, 3 do frame(1 / 30, true) end
shot("du_top" .. tail, "gui") Windows.close()
me.attrs.Admin = true AdminPanel.init() AdminPanel.open(fox) for _ = 1, 3 do frame(1 / 30, true) end shot("du_admin" .. tail, "gui")
return done()
