# Передача дел

## 2026-12-20
- Сделано: репозиторий подключён к облачной сессии и наполнен впервые. `CLAUDE.md` — правила проекта, `docs/pipeline.md` — конвейер и все факты со статусами, `tools/setup.sh` — установка Blender и Rojo в чистую сессию, `tools/blender/` — три скрипта для Blender без экрана, `tools/blender/fixtures/pet_fox_ember.glb` — своя тестовая модель (3 692 треугольника), `archive/voxel-v1/` — отвергнутый воксельный образец.
- Решения: воксели отброшены, стиль — гладкий low-poly с материалом studs из Roblox. Модели существ делаем по цепочке «лист-референс → картинка в 3D → чистка, скелет и анимация в Blender → FBX». Публикация в Roblox через Open Cloud, без ручной загрузки в Studio.
- Не сделано или сломано: ни одно звено со стороны Roblox не проверено (публикация места, запуск Luau, загрузка FBX со скелетом, материал studs). Генерация 3D из картинки не проверена. Концепция игры не обсуждалась. Своего существа в целевом стиле ещё нет.
- Следующий шаг: владелец добавляет ключ Roblox в настройки облачной среды (Network secrets, хост `apis.roblox.com`, заголовок `x-api-key`) и присылает адрес игры из Creator Dashboard, затем опубликовать пустое место и запустить в нём Luau.
- Как проверить: `bash tools/setup.sh && python3 -I tools/blender/rig_test.py tools/blender/fixtures/pet_fox_ember.glb /tmp/fox_rig_test.fbx` — в выводе должно быть `unweighted verts 0 of 1814` и `FBX armature Rig bones 7`.
