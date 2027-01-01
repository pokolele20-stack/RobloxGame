--!strict
-- Верхом на своём питомце. Сервер решает, можно ли: питомец есть и его, вид под седло, игрок в лагере и ничем не занят. В сохранение ничего не пишется, силы и монет езда не даёт.
-- Кто на ком, лежит у игрока в атрибуте "Mount" (Shared/Mounts). Началось любое другое дело: атрибут снят, слезает уже клиент.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Marks = require(ReplicatedStorage:WaitForChild("Shared").Mounts)
local Land = require(ReplicatedStorage:WaitForChild("Shared").Yard)
local Plots = require(ReplicatedStorage:WaitForChild("Shared").Plots)
local Walk = require(ReplicatedStorage:WaitForChild("Shared").Walk)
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

local function keyOf(player: Player, uid: string): string?
	local data = P.get(player)
	local pet = data and data.Pets[uid]
	if not data or not pet or not Marks.KIND[pet.s] or Trek.flying(data.Trek, uid) then
		return nil
	end
	return Marks.key(pet.s, pet.m, PetData.level(pet.x or 0), pet.g)
end
-- Садится только тот, кто подошёл: зверь гуляет во дворе, и до него рукой подать.
function Mounts.near(player: Player, uid: string): boolean
	local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart") :: BasePart?
	local plot = (player:GetAttribute("Plot") :: number?) or 0
	if not root or plot == 0 then
		return false
	end
	local name, t = Land.name(uid), Land.clock(player:GetAttribute("Yard") :: string?, Places.now()).t
	local me = Plots.yard(plot):PointToObjectSpace(root.Position)
	for _, one in Paths.tracks(player) do
		if one.role == name and Walk.here(one, t) then
			local x, z = Walk.place(one, t)
			return (Vector3.new(me.X - x, 0, me.Z - z)).Magnitude < Marks.REACH + one.body.R + 6 -- 6: на столько экран может расходиться с планом
		end
	end
	return false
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
	if not key or rides[player] or now - (last[player] or -9) < COOL or not Places.place(player) or not free(player) or not Mounts.near(player, uid) then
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
	for player, r in table.clone(rides) do
		local key = keyOf(player, r.uid)
		if not player.Parent or not key or not free(player) or not Places.place(player) or player.Character ~= r.char then -- продан, слит, улетел на шаре, начался заезд, персонаж погиб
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
		rides[player], last[player], waits[player] = nil, nil, nil
	end)
	task.spawn(function()
		while true do
			task.wait(0.25)
			Mounts.tick()
		end
	end)
end
return Mounts
