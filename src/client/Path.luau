--!strict
-- Расстояние d и смещение вбок x -> точка и направление в мире. Трасса уходит от лагеря по -Z.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Track = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Track"))
-- fore и lane сдвигают вперёд и вбок всё, что ставится через Path.frame: так гонка вдвоём рисует дорожку соперника. Обычно нули.
local Path = { fore = 0, lane = 0 }
Path.START_Z = -190
function Path.frame(d: number, x: number?, y: number?): CFrame
	d += Path.fore
	local cx, cy = Track.curve(d)
	local ax, ay = Track.curve(d - 3)
	local bx, by = Track.curve(d + 3)
	local pos = Vector3.new(cx, cy, Path.START_Z - d)
	return CFrame.lookAt(pos, pos + Vector3.new((bx - ax) / 6, (by - ay) / 6, -1)) * CFrame.new((x or 0) + Path.lane, y or 0, 0)
end
return Path
