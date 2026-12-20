# Конвейер: от картинки до питомца в Roblox

Все факты ниже проверены или прочитаны 20.12.2026. У каждого пункта стоит статус: «проверено» значит, что команду запускали в облачной сессии и видели результат.

## Стиль

Источник метода: TikTok @demonic_moons_2, репозиторий https://github.com/DM02Rbx/studded-animals (Blender-файл с кицунэ и каменным носорогом, файл `PROMPTS.txt`). Лицензии в репозитории нет, поэтому сам файл и рендеры из него сюда не кладём.

Главный вывод из разбора файла: существа сделаны гладким low-poly, а «studs» — это материал, который назначают в Roblox Studio. В сетке шипов нет.

Замеры авторского файла (скрипт `tools/blender/inspect_blend.py`):

| Модель | Треугольники тела | Кости | Анимация | Свечение |
|---|---|---|---|---|
| Кицунэ | 8 865 | 20 | `Kitsune_Idle`, кадры 0–300, 30 fps | отдельная сетка, 238 тр. |
| Носорог | 8 910 | 22 | `Stone_Rhino_Idle`, кадры 0–360 | две сетки, 994 и 796 тр. |

## Шаги метода (по `PROMPTS.txt`)

1. Текстовый промпт для картинки-референса.
2. Генерация листа с видами модели: плоские грани, 6 плоских цветов, без шипов.
3. Картинка → 3D в Meshy.
4. Blender: Merge by Distance, Decimate до 7 000 треугольников, перекраска в 6 цветов, разрез пополам и зеркало, Degenerate Dissolve и Delete Loose, Shade Smooth by Angle.
5. Скелет не больше 20 костей и живая idle-анимация.
6. Экспорт FBX: Selected Objects, без Add Leaf Bones, 1 единица Blender = 1 stud. Сетки свечения получают материал Neon, остальное — материал со studs.

## Что работает в облачной сессии

| Звено | Статус | Как проверяли |
|---|---|---|
| Blender без экрана | проверено | `pip install bpy==5.3.1`, Python 3.13 |
| Рендер Cycles на процессоре | проверено | кадр 1280×720 за 12,7 с на 4 ядрах, `tools/blender/render_blend.py` |
| Скелет, автовеса, анимация, FBX, обратное чтение | проверено на своей модели | `tools/blender/rig_test.py`: 7 костей, 0 вершин без веса из 1 814, анимация 60 кадров, цвета вершин сохранились |
| Сборка места Rojo 7.8.1 | проверено | `rojo build` дал `.rbxl` |
| Хост `apis.roblox.com` доступен | проверено | ответ 403 от самого Roblox без ключа |
| Публикация места по ключу | проверено | `tools/roblox/publish.sh`: ответ `versionNumber 12`, Luau видит новое содержимое |
| Запуск Luau в месте без Studio | проверено | `tools/roblox/run_luau.sh`, состояние COMPLETE, логи приходят |
| Загрузка FBX как Model | проверено | `tools/roblox/upload_model.sh`: 2 MeshPart, 7 Bone, цвета вершин видны на миниатюре Roblox (`docs/fox_in_roblox.png`), рост 3,36 stud при 3,36 единицы Blender |
| Анимация как ассет | проверено частично | из FBX анимация не приходит. `AssetService:CreateAssetAsync(KeyframeSequence, Animation, {CreatorId, CreatorType})` в Luau создаёт ассет, он читается обратно и грузится в Animator. Проигрывание на экране не проверено: без клиента время не идёт |
| Материал studs | не проверено | в месте нет MaterialVariant, нужно создать и посмотреть на миниатюре |
| Картинка → 3D | не проверено | нужен аккаунт Meshy или ключ Tripo |

Чего в сессии нет: видеокарты и экрана. Roblox Studio (только Windows и Mac) здесь не запустить, Hunyuan3D и TRELLIS.2 тоже (им нужно 24 ГБ видеопамяти).

## Выводы из проверки с ключом

- Экспорт FBX: `apply_scale_options='FBX_SCALE_ALL'`, масштаб объектов запечён в вершины. Тогда 1 единица Blender = 1 stud. Без этой опции модель приходит в 100 раз больше и упирается в предел 2 048.
- Roblox игнорирует масштаб объекта арматуры, считаются только координаты вершин.
- Повторная загрузка того же содержимого новой версии не создаёт.
- Глазами проверяем через миниатюру: `https://thumbnails.roblox.com/v1/assets?assetIds=<id>&size=420x420&format=Png`. Это рендер самого Roblox.
- В Luau без Studio `RegisterKeyframeSequence` не работает, `Animator:StepAnimations` вызывается, но кости не двигает.
- Перенос анимации из Blender ещё не написан. План: мировые матрицы костей по кадрам из Blender, пересчёт в `Pose.CFrame` в Luau по `Bone.WorldCFrame` из загруженной модели.

## Roblox Open Cloud

- Публикация места `.rbxl` или `.rbxlx`: `POST https://apis.roblox.com/universes/v1/{universeId}/places/{placeId}/versions`. Не обновляются EditableImage, EditableMesh, PartOperation, SurfaceAppearance, BaseWrap.
- Запуск Luau без Studio: `/cloud/v2/universes/{id}/places/{id}/luau-execution-session-tasks`. Физики нет, скрипты места сами не стартуют, 5 минут на задачу, логи возвращаются.
- Assets API принимает Model как `.fbx`, `.gltf`, `.glb`, `.rbxm` до 20 МБ, анимации как `.rbxm`.
- Права ключа: `universe` (публикация), `universe-places` (запись), `luau-execution-sessions` (запись), `assets` (чтение и запись). Ключ создаётся в Creator Dashboard, список адресов `0.0.0.0/0`.

## Генерация 3D

- Meshy: удалённый MCP `https://mcp.meshy.ai/mcp`, подключается в claude.ai как свой коннектор. Бесплатно 100 кредитов и 10 скачиваний в месяц без текстур, Pro 20 $ в месяц за 1 000 кредитов, модель для игры стоит 15–30 кредитов.
- Tripo: по ключу, 0,20–0,40 $ за модель.
- Sculta (`sculta-3d`) годится только для твёрдых форм, не для существ.

## Скилл LihFolk Stud Voxel Pack (прислан владельцем 20.12.2026)

Архив `LihFolk-Stud-Voxel-Pack-Full.zip`, 141 МБ, 262 файла: `SKILL.md`, 10 скриптов Blender и Pillow, 29 примеров (7 зверьков с анимацией, боссы, здания, пропсы, рельеф, оружие), два модуля Luau для Roblox. Лицензии в архиве нет, поэтому в публичный репозиторий он не положен.

- Проверка: сети, загрузок, чтения ключей и записи в настройки в скриптах нет. Из внешних программ вызывается только ffmpeg.
- Установка в сессии: распаковать в `~/.claude/skills/lihfolk-stud-voxel/`. В архиве пути с обратной косой чертой, распаковывать через Python `zipfile` с заменой на `/`.
- Запуск без PowerShell: `python3 -I examples/brick/props_brick.py -- render Oak` из папки скилла. Тест установки прошёл: `RIG_OK`, `BL_OK`, 21 секунда, рендер посмотрен.
- Нужны графические библиотеки Mesa, их ставит `tools/setup.sh`.
- Стиль пака: воксели со штампом квадратного stud как текстурой. Это другой стиль, чем гладкий low-poly из ориентира владельца. Какой стиль берём в игру, владелец ещё не сказал.
- Выход: зверьки дают `<Name>Data.luau` и `<Name>Clips.luau` (детали Part и Motor6D, анимация кодом, без ассетов анимации); боссы и пропсы дают `.glb` со скелетом.

## Скилл folk-treadmills (прислан владельцем 20.12.2026)

Архив `treadmill_SKILL_ONLY.zip`, 16 МБ, 189 файлов, версия 1.0.0: воксельные беговые дорожки для игр на скорость. 84 примера в семи редкостях, движущиеся детали, бесшовные ленты, эффекты, скрипты Roblox (`TreadmillRig`, `TreadmillAnimator`, `TreadmillVFX`). Готовых моделей (`models/`) в этом архиве нет, только сборка из скриптов.

- Лицензия проприетарная: ставить и использовать в своих играх можно, распространять сам скилл и его части нельзя. В репозиторий не класть. Сделанные дорожки принадлежат владельцу.
- Проверка: сети, запуска программ и чтения ключей в скриптах нет.
- Установка в сессии: распаковать в `~/.claude/skills/folk-treadmills/`.
- Запуск без исполняемого Blender: в папке проекта `STEP=6 python3 -I build.py`. Тест на шаблоне Toadstool прошёл: `BUILD_OK`, `miss 0.000`, 17 секунд, кадр посмотрен.
- Экспорт в Roblox (`roblox_export.py`) и скрипты в игре не проверены.

## Команды

```bash
bash tools/setup.sh
```

```bash
python3 -I tools/blender/rig_test.py tools/blender/fixtures/pet_fox_ember.glb /tmp/fox_rig_test.fbx
```

```bash
bash tools/roblox/run_luau.sh tools/roblox/inspect_model.luau
```

```bash
bash tools/roblox/upload_model.sh <файл.fbx> "Имя"
```

```bash
python3 -I tools/blender/render_blend.py -- <файл.blend> <коллекция> <кадр или start:end:step> <png или папка> <угол камеры> <studs 0|1>
```
