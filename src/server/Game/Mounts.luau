--!strict
-- Верхом на своём питомце. Сервер решает, можно ли: питомец есть и его, вид под седло, игрок в лагере и ничем не занят. В сохранение ничего не пишется, силы и монет езда не даёт.
-- Кто на ком, лежит у игрока в атрибуте "Mount" (Shared/Mounts). Началось любое другое дело: атрибут снят, слезает уже клиент.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Marks = require(ReplicatedStorage:WaitForChild("Shared").Mounts)
local Land = require(ReplicatedStorage:WaitForChild("Shared").Yard)
local PetData = require(ReplicatedStorage:WaitForChild("Shared").PetData)
local Trek = require(ReplicatedStorage:WaitForChild("Shared").Trek)
local Net = require(ReplicatedStorage:WaitForChild("LihFolk").Net)
local P = require(script.Parent.Profile)
local Places = require(script.Parent.Places)
local Lake = require(script.Parent.Lake)
local Paths = require(script.Parent.Paths)

local Mounts = {
	delay = task.delay, -- проверки подставляют своё
}
local COOL = 1 -- слез и тут же сел: не чаще
type Ride = { uid: string, key: string, at: number, char: Model? }
local rides: { [Player]: Ride } = {}
local last: { [Player]: number } = {}
local waits: { [Player]: boolean } = {} -- просил место, пока сидел верхом: слезает
Mounts.rides = rides
local BACK = 0.6 -- выбрался из снеговика: столько стряхивает снег, потом зверь сам за ним возвращается
local snowed: { [Player]: { uid: string, char: Model?, at: number? } } = {} -- слетел с седла, потому что закидали снежками

local function keyOf(player: Player, uid: string): string?
	local data = P.get(player)
	local pet = data and data.Pets[uid]
	if not data or not pet or not Marks.KIND[pet.s] or Trek.flying(data.Trek, uid) then
		return nil
	end
	return Marks.key(pet.s, pet.m, PetData.level(pet.x or 0), pet.g)
end
-- Свободен ли для езды: всё, что в лагере занимает игрока, с ездой не вместе.
local function free(player: Player): boolean
	return Places.free(player, true) and Places.busy[player] == nil
end
function Mounts.off(player: Player)
	if rides[player] then
		rides[player], last[player] = nil, Places.now()
		Paths.out(player, "ride", nil)
		if player.Parent then
			player:SetAttribute("Mount", nil)
		end
	end
end
function Mounts.on(player: Player, uid: string)
	local now = Places.now()
	local key = keyOf(player, uid)
	if not key or rides[player] or now - (last[player] or -9) < COOL or not Places.place(player) or not free(player) then -- зверя зовут и из окна питомцев, поэтому подходить к нему не надо
		return
	end
	rides[player] = { uid = uid, key = key, at = now, char = player.Character }
	player:SetAttribute("Mount", Marks.write(key, now, Land.name(uid)))
	Mounts.delay(1.2, function() -- место во дворе свободно, пока на нём едут. Не сразу: экран берёт оттуда, где зверь стоял
		if rides[player] and rides[player].uid == uid then
			Paths.out(player, "ride", uid)
		end
	end)
	P.did(player, "ride")
end
function Mounts.tick()
	for player, s in table.clone(snowed) do
		if not player.Parent or rides[player] or player.Character ~= s.char then
			snowed[player] = nil
		elseif player:GetAttribute("Snowman") == nil then
			s.at = s.at or Places.now() + BACK
			if Places.now() >= s.at :: number then
				snowed[player] = nil
				Mounts.on(player, s.uid)
			end
		end
	end
	for player, r in table.clone(rides) do
		local key = keyOf(player, r.uid)
		if not player.Parent or not key or not free(player) or not Places.place(player) or player.Character ~= r.char then -- продан, слит, улетел на шаре, начался заезд, персонаж погиб
			if player:GetAttribute("Snowman") ~= nil and player.Character == r.char then
				snowed[player] = { uid = r.uid, char = r.char }
			end
			Mounts.off(player)
		elseif key ~= r.key then -- подрос под седлом: зверь тот же
			r.key = key
			player:SetAttribute("Mount", Marks.write(key, r.at, Land.name(r.uid)))
		end
	end
end
function Mounts.Init()
	-- Место просят верхом: сперва слезает, потом место.
	local function first(player: Player, again: () -> ()): boolean
		if waits[player] then
			return true
		elseif not rides[player] then
			return false
		end
		Mounts.off(player)
		waits[player] = true
		Mounts.delay(Marks.DOWN + 0.35, function()
			waits[player] = nil
			if player.Parent then
				again()
			end
		end)
		return true
	end
	Places.first, Lake.first = first, first
	Net.Listen("Mount.On", { rate = { burst = 3, perSecond = 1 }, args = { Net.T.string(40) }, handler = Mounts.on })
	Net.Listen("Mount.Off", { rate = { burst = 4, perSecond = 2 }, args = {}, handler = Mounts.off })
	Players.PlayerRemoving:Connect(function(player: Player)
		rides[player], last[player], waits[player], snowed[player] = nil, nil, nil, nil
	end)
	task.spawn(function()
		while true do
			task.wait(0.25)
			Mounts.tick()
		end
	end)
end
return Mounts
