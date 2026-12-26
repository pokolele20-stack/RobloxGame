--!strict
-- Расстояние d и смещение вбок x -> точка и направление в мире. Трасса уходит от лагеря по -Z.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Track = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Track"))
-- fore и lane сдвигают вперёд и вбок всё, что ставится через Path.frame: так гонка вдвоём рисует дорожку соперника. Обычно нули.
local Path = { fore = 0, lane = 0, flat = false } -- flat: трасса без горок
Path.START_Z = -190
-- plain: земля вокруг горки, а не сама горка.
function Path.frame(d: number, x: number?, y: number?, plain: boolean?): CFrame
	plain = plain or Path.flat -- в гонке вдвоём горок нет
	d += Path.fore
	local cx, cy = Track.curve(d, plain)
	local ax, ay = Track.curve(d - 3, plain)
	local bx, by = Track.curve(d + 3, plain)
	local pos = Vector3.new(cx, cy, Path.START_Z - d)
	return CFrame.lookAt(pos, pos + Vector3.new((bx - ax) / 6, (by - ay) / 6, -1)) * CFrame.new((x or 0) + Path.lane, y or 0, 0)
end
return Path
