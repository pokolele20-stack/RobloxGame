# Конвейер: как делается игра в облачной сессии

Всё ниже запускалось в сессии 23.12.2026. Старые пути (Hunyuan, Tripo, паки LihFolk по отдельности) описаны в `docs/pipeline-old.md`.

Перед командами с Roblox и кадрами нужны две переменные, между вызовами они не сохраняются:

```bash
export RBX_KEY_FILE=<файл с ключом вне репозитория> WEB=<папка с npm-пакетами three, @fontsource/denk-one, @fontsource/oswald>
```

## Звери

1. Лепка: `tools/sculpt/<имя>.py`, правила в `docs/sculpt.md`, список в `docs/roster.md`.
2. `python3 -I tools/sculpt/export.py <имя файла>` пишет FBX и `assets/models/<id>.json`.
3. `python3 -I tools/sculpt/feet.py` считает точки опоры лап (`src/client/Ground.luau`).
4. `python3 tools/sculpt/palette.py` красит и загружает палитры четырёх окрасов (`src/shared/Palettes.luau`).
5. `python3 tools/sculpt/upload.py <id>`, затем `python3 tools/models/embed.py <id>`: модель приходит в `assets/rbxm/`.
6. `python3 tools/preview/geo.py` обновляет сетки для кадров.
7. После публикации `bash tools/anim/stretch.sh` меряет длину зверей на бегу (`src/client/Stretch.luau`), по ней звери в упряжке не касаются друг друга.

Движение пишется кодом: `src/client/Beast.luau` (походки, пружины, жесты) и `Animator.luau` (настроения). `python3 tools/anim/film.py check <id> ...` показывает, насколько лапы уходят в землю в процентах роста. Норма до 3% у ног, мягким плавникам и щупальцам можно до 6%.

## Наборы: миры, сани, яйца, лагерь

Один файл `tools/sculpt/kit_<имя>.py` это набор предметов с общей палитрой из 32 цветов. Команды те же, что у зверей, вместо id пишется `kit_<имя>`, шаги 3 и 7 не нужны. Список и размеры в `docs/props.md`.

## Интерфейс

- Идея: меню это указатель из лагеря, окна это листы фанеры на верёвках, цифры лежат прямо на кадре. Плоский цвет, неровно спиленные углы, шрифт Denk One (русский: Oswald). Градиентов, блеска, тёмных обводок, лучей и значков-эмодзи нет: владелец назвал такой вид «иишным».
- `tools/ui/draw.py` рисует доски, стрелки, вспышку и знаки в `out/ui/`. Загрузка: `bash tools/roblox/upload_asset.sh out/ui/<имя>.png Image image/png "ui <имя>"`, номер вписать в `PIC` в `src/client/Ui.luau`, копию картинки положить в `out/preview/icons/<номер>.png`.
- Вещи в окнах показаны своими 3D-моделями (`PetIcon.luau`).
- Тексты: `src/client/L10n.luau`, английский и русский рядом. Английский по умолчанию, русский включается в настройках. Голос сухой и короткий, без восклицаний и рекламы.
- Мельче 11 пикселей на экране текст не бывает: `Ui.fit` поднимает мелкие строки на телефоне.

## Звук

`tools/sound/make.py` синтезирует все звуки и музыку на Python. Карта отрывков в `src/shared/SoundMap.luau`.

## Сборка, кадры, проверки

| Команда | Что делает |
|---|---|
| `bash tools/build.sh` | типы и сборка; строку `Error` искать глазами, `publish.sh` публикует и с ошибками |
| `bash tools/roblox/publish.sh` | публикует место, ждём `HTTP 200` |
| `bash tools/preview/shoot.sh run camp main phone hatch hop icons teams` | кадры настоящего клиента: код исполняется в облаке Roblox, рисует Chromium. Берёт опубликованное место, поэтому сначала publish |
| `bash tools/preview/shoot.sh worlds:1,2` | миры по номерам. `camp:1` снимает лагерь и окна по-русски |
| `python3 tools/preview/sheet.py лист.jpg кадр ...` | склейка по два кадра в ряд |
| `bash tools/roblox/test.sh` | сервер в Roblox: 49 проверок, в конце «ВСЁ ПРОШЛО» |
| `python3 tools/test/bundle.py tools/test/track.luau`, затем `luau out/test.luau` | 60 трасс до 34 000 м: каждую стену можно объехать, предметы не лежат друг в друге. Все счётчики 0 |
| то же с `pace.luau` | темп: на какой минуте игрок доходит до каждого мира |

Чего кадры не показывают: билборды в мире (вывески, подписи), частицы, движение самих окон, звук. Это видно только в игре.

## Сервер

Данные, чеки, коды и ежедневный вход взяты из `vendor/lihfolk-v2/skills/lihfolk-systems/`. Своё лежит в `src/server/Game/`. `ProcessReceipt` один.
