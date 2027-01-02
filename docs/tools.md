# Инструменты: чем делается игра

Снимок на 02.01.2027. Порядок работы по частям (звери, интерфейс, звук, загрузка) описан в [pipeline.md](pipeline.md), здесь полный список инструментов и правила запуска.

`S` это рабочая папка сессии вне репозитория, у каждой сессии своя. В ней ключ, пакеты npm, копии веток.

## 1. Что поставить в новую сессию

| Что | Версия | Как ставится |
|---|---|---|
| Blender как модуль Python (`bpy`) | 5.3.1 | `bash tools/setup.sh` |
| Rojo, сборка места | 7.8.1 | там же, в `~/.local/bin` |
| `luau`, `luau-lsp`, проверка типов и местные проверки | luau-lsp 1.71.0 | там же, в `~/lt`; добавить в путь: `export PATH=$PATH:$HOME/lt` |
| LihFolk V2, справочник и готовые серверные системы | `vendor/lihfolk-v2` | там же, в git не хранится. Без него сервер не соберётся |
| numpy, pillow, scipy, imageio | 2.5.3, 13.0, 1.18.1, 2.39 | `pip install numpy pillow scipy imageio` |
| Node и Playwright с Chromium | Node 22 | уже есть в облачной среде, свой браузер не ставить |
| Пакеты для кадров | three 0.188, @fontsource: denk-one, fredoka-one, nunito, oswald | `npm i` в отдельной папке, путь к ней в переменной `WEB` |
| Lune, местная проверка езды | 0.10.4 | github.com/lune-org/lune, путь к файлу в переменной `LUNE` |
| ffmpeg | 6.1 | есть в среде |

После установки собрать рабочие выгрузки: `python3 tools/preview/geo.py` (сетки для кадров). Папка `out/` в git не попадает, в новой сессии она пустая.

## 2. Доступы

- **Roblox Open Cloud.** Игра 10774239181, место 104423678660239 (`tools/roblox/ids.env`). Ключ лежит файлом вне репозитория, путь в `RBX_KEY_FILE`, либо в сетевых секретах среды (хост `apis.roblox.com`, заголовок `x-api-key`). В чат ключ не просить, в вывод не печатать.
- **Чего ключ не может:** читать хранилища данных игроков через REST, грузить ролик на страницу игры. Видео в игру стоит 2 000 Robux за штуку, Open Cloud его не принимает.
- **GitHub.** `pokolele20-stack/RobloxGame`, публичный. Ответ 403 на push: владелец заново подключает доступ на https://claude.ai/connect-github.
- Заголовки и адреса к Roblox собирает `. tools/roblox/common.sh`: даёт `rbx` (curl с ключом), `$API`, `$RBX_PLACE`, `$RBX_UNIVERSE`. `RBX_KEY_FILE` выставить до этой строки.

## 3. Переменные перед любой командой с Roblox и кадрами

```bash
cd /home/user/robloxgame; export S=<рабочая папка>; export RBX_KEY_FILE=$S/secret/rbx.key WEB=$S/web PAGES=1 PATH=$PATH:$HOME/lt
```

Между вызовами они не сохраняются. `RBX_VERSION=<номер>` говорит, на какой версии места запускать сценарий. При публикации и черновике его надо сбросить: `unset RBX_VERSION`.

## 4. Сборка, черновик, выпуск

| Шаг | Команда |
|---|---|
| Типы (пусто значит хорошо) | `timeout 200 bash tools/build.sh > out/types.txt 2>&1; grep "src/" out/types.txt \| grep Error \| grep -v vendor` |
| Черновик, игроки не видят | `timeout 300 bash tools/roblox/publish.sh draft \| tail -1`, номер в `out/draft` |
| Публикация | `bash tools/roblox/publish.sh \| tail -2`, ждать `HTTP 200` |
| Перезапуск серверов | `POST $API/cloud/v2/universes/$RBX_UNIVERSE:restartServers` с телом `{}` |
| Новые строки в переводчик Roblox | `python3 -I tools/roblox/translate.py` |
| Ошибки у живых игроков | `bash tools/roblox/faults.sh <версия> \| sed 's/\\n/\n/g'` |
| Любой файл как ассет | `bash tools/roblox/upload_asset.sh <файл> <Тип> <mime> "<имя>"` |
| Сценарий в облаке Roblox | `RBX_VERSION=<номер> bash tools/roblox/run_luau.sh <файл.luau>` |

Порядок выпуска: типы → черновик → полный набор проверок → посмотреть кадры глазами → прочитать результаты → публикация ровно того, что проверено → живой набор → перезапуск серверов → перевод строк → `HANDOFF.md` и `docs/issues.md` → коммит → поиск секретов в разнице → push. `publish.sh` публикует и с ошибками типов, поэтому ошибки читать до него. **Игру выпускать только по слову владельца.**

Поиск секретов перед push: `git log -p origin/main..HEAD`, искать `ghp_`, `github_pat_`, `PRIVATE KEY`, почту и первые 24 знака ключа Roblox. Всё должно быть 0.

## 5. Проверки

Ожидаемое число проверок на версии 4920. Меньше или 0 значит, что облако оборвало прогон: повторить.

| Имя | Что проверяет | Сколько |
|---|---|---|
| `tools/roblox/test.sh` (`server`) | весь сервер, мусор в каждый запрос, сохранения | 486 |
| `boot` | настоящий старт сервера | 48–49 |
| `loading` | порядок загрузки | 17–18 |
| `yard` | двор и звери | 82–83 |
| `mount` | правила езды верхом | 56 |
| `mountride.sh <вид>[:r6\|small\|tall\|l1\|l20\|camp]` | посадка, бег, трюк, сход | 78 (дракон 90, кобра 106, крылатые 89, тушканчик 80) |
| `petway.sh <двор> <тройка>` | поглаживание в тесном дворе | 6 |
| `pairserver`, `duofaults` | сани вдвоём и втроём, уход любого | 129, 29 |
| `near` | чужие сани на моём экране | 13 |
| `lake`, `hill`, `doze` | места лагеря | 41, 39–40, 56 |
| `decorserver` | стройка | 95 |
| `firstserver` | обучение новичка | 24 |
| `post`, `snow`, `millplay.sh`, `eggtow.sh` | событие, снежки, дорожка, яйцо у третьего | 71, 33, 26, 35 |
| `buttons.luau`, части 1…24 | каждая кнопка на живой логике | «ошибок всего 0» |

- `doze` и `hill` печатают «плохо 1» ложно, смотреть на «FAIL всего 0».
- Часть кнопок выбирается строкой `local HALF = N`. 1, 22–24 обучение, 2, 11, 12 друзья, 3 тренировка, снежки и гонка, 4, 6, 7 сани вдвоём, 8 двор, 15 питомцы и магазин, 16–19 стройка, купол, поздний вход, 20 админ, 21 верхом.
- Чистая логика без облака: `python3 tools/test/bundle.py tools/test/<имя>.luau; luau -O2 out/test.luau`. Имена: track fork giants turn hills ask cap tape foe lesson duel arrive egg3. `cap` и `foe` идут до 280 с. `bundle.py` всегда пишет в `out/test.luau`.
- Езда без облака: `bash tools/local/ride.sh <вид>` (нужен `LUNE`).
- Хозяйство: `bash tools/test/econ.sh`.
- Весь набор пачкой гоняет `relsuite2.sh` (в архиве передачи, папка `scripts/`; пути внутри поправить под новую сессию): читает `out/draft` на старте, до трёх попыток на проверку. Пока он идёт, исходники не менять.

## 6. Кадры и раскадровки

Код игры исполняется в облаке Roblox, состояние сцены приходит текстом, рисует Chromium через three.js. Владельцу показывают только то, что посмотрено самим.

| Что | Команда |
|---|---|
| Окна, лагерь, заезд | `bash tools/preview/shoot.sh ui:camp ui:shop:ru ui:pets:phone ui:all`, список сцен в `tools/preview/scenes/` |
| Движение по кадрам | `SCENE=yard STEP=12 WIDE=420 COLS=6 bash tools/preview/strip.sh <сцена>`, лист в `out/preview/<сцена>.jpg`. `DRAW=1` перерисовывает без облака |
| Клип из кода игры | `bash tools/promo/trailer/clip.sh <сцена>`, затем `node tools/promo/trailer/render.mjs <сцена>` |
| Видно ли дорогу, кто в камере | `clip.sh check:<мир>`, `render.mjs check<мир> 3 480 check`, `check.py` |
| Вылупление | `shoot.sh hatch:strip_<вид>` |

Замеры движения, по файлу на сцену (`tools/preview/*num.py`): `mountnum` верхом, `yardnum` двор, `haltnum` остановка саней, `chasenum` погоня, `bailnum` прыжок из саней, `pannum` глыба и сковорода, `camnum` камера, `arrivenum` въезд, `cuddlenum` ласка, `swapnum` смена мест, `divenum`, `hillnum`, `lakenum`. Пределы: сустав до 0,35 рад за кадр при 30 к/с, скольжение стопы 0,08, проникновение 0,15 stud, статуя до 0,15 с.

Миры: 1 снег, 2 лес, 3 кристалл, 4 пустыня, 5 конфеты, 6 лава, 7 грибы, 8 космос.

## 7. Модели

Лепка кодом в Blender, без нейросетей: `OUT=<папка> python3 -I tools/sculpt/<имя>.py 0123` (0 три четверти, 1 сбоку, 2 спереди, 3 сзади, 4–6 морда, 7 сгибы). Правила вида в [sculpt.md](sculpt.md).

Дальше по порядку: `export.py` → `feet.py` → `palette.py` → `upload.py` → `tools/models/embed.py` → `tools/preview/geo.py` → `tools/anim/film.py stretch`. Новому зверю нужны ещё: строка в `PetData`, вылупление в `src/client/acts`, езда в `src/client/mounts` и `Mounts.KIND`, голос, точки хребта, наклейка, ласка и двор. Новому миру: список в `docs/worlds4.md` (ветка `worlds4`), пропуски ищет `worldmap.py`.

## 8. Звук, картинки, ролики

- Эффекты: `tools/sound/make.py`, голоса `tools/sound/voices.py`, проверка `voices_check.py`. Музыка и вещи двора берутся номерами из каталога Roblox.
- Значки и наклейки: `tools/ui/draw.py`, `tools/ui/stickers.py render|pack|sheet|upload`.
- Ролик страницы: [trailer.md](trailer.md). Его asset 118139335901985 всегда первый в `previews`, список заменяется целиком, поэтому его легко потерять.
- Картинки для обложек рисует владелец сам, от сессии нужны промпт, надпись и проверка мелкой плиткой.

## 9. Скиллы и агенты

- В каждой сессии `human-craft` (просьба владельца). По делу: `superpowers:systematic-debugging` для ошибок, `superpowers:verification-before-completion` перед словом «готово».
- Паки владельца `lihfolk-stud-voxel`, `folk-treadmills`, `folk-pet-sim-ui`: только справка, их стиль в игру не нести.
- Поиск: Parallel Search и Exa. Справочник по Roblox: `python3 "vendor/lihfolk-v2/LihFolk Vault V2/_tools/vault.py" "<вопрос>"`.
- Большую работу делают отдельные агенты, у каждого своя копия репозитория (`git worktree`, скрипт `mkwork2.sh`). `Workflow` владелец просил не запускать. Агент не публикует, не пушит и в main не пишет; кадры принимает главный.
- Не использовать: Tripo и другие генераторы 3D, ElevenLabs, платные сервисы.
