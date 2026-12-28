--!strict
-- Игра с друзьями: числа и разбор приглашения, общие для клиента, сервера и проверок. Подробно в docs/together.md.
local R = {
	LATE = 180, -- столько секунд помнится, кого звали, пока он был занят
	COME = 600, -- столько ждут того, кто пришёл по приглашению: новичку сначала фильм и первая погоня
	LOOK = 10, -- столько раз в секунду спрашиваем у Roblox, что было в приглашении: сразу после входа ответа ещё нет
	CALM = 1.5, -- оба свободны столько секунд, тогда карточка: лист итога успел показаться
	CALLS = 6, -- столько отложенных зовов у одного игрока
	NEW = 3, -- столько новых попутчиков в сутки с подарком: своих же аккаунтов не наберёшься
	KEEP = 60, -- столько попутчиков помнит сохранение
	FAR = 1000, LONG = 45, -- настоящая поездка: столько studs от старта или столько секунд
}

-- Что уходит в приглашение Roblox (LaunchData, до 200 знаков) и что приходит обратно. Прислать туда могут что угодно.
function R.pack(id: number): string
	return `v1|ride|{id}`
end
function R.parse(text: any): number?
	local id = if type(text) == "string" and #text <= 40 then string.match(text, "^v1|ride|(%-?%d+)$") else nil
	local n = if id then tonumber(id) else nil
	return if n and math.abs(n) < 2 ^ 53 then n else nil
end

-- Настоящая ли поездка: за выход у ворот лагеря подарка нет.
function R.real(far: number, secs: number): boolean
	return far >= R.FAR or secs >= R.LONG and far >= 300
end

return R
