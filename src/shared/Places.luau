--!strict
-- Места лагеря: чем занят игрок. Одна строка на игрока ("Place"), поэтому двух дел сразу не бывает. Пишет сервер (Game/Places), рисует клиент (Client/Place).
local Places = {}
-- place: место, kind: дело, at: с какой секунды сервера, a и b: числа места (номер, сила, угол).
export type Mark = { place: string, kind: string, at: number, a: number, b: number }

function Places.write(m: Mark): string
	return string.format("%s:%s:%.3f:%d:%.3f", m.place, m.kind, m.at, m.a, m.b)
end
function Places.read(text: string?): Mark?
	local place, kind, at, a, b = string.match(text or "", "^(%w+):(%w+):([%d%.]+):(%-?%d+):(%-?[%d%.]+)$")
	if not place then
		return nil
	end
	return { place = place :: string, kind = kind :: string, at = tonumber(at) or 0, a = tonumber(a) or 0, b = tonumber(b) or 0 }
end
return Places
