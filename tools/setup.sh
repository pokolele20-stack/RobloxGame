#!/usr/bin/env bash
# Ставит в чистую облачную сессию то, чем собирается проект: Blender как модуль Python и Rojo.
# Запуск из корня репозитория: bash tools/setup.sh
set -euo pipefail
python3 -c 'import bpy' 2>/dev/null || pip install -q bpy==5.3.1
# Графические библиотеки без видеокарты: без них рендер EEVEE падает с ошибкой про libEGL.
if ! ldconfig -p | grep -q libEGL.so.1; then
  apt-get update -q >/dev/null
  apt-get install -y -q libegl1 libegl-mesa0 libgl1-mesa-dri libglx-mesa0 libvulkan1 mesa-vulkan-drivers >/dev/null
fi
if ! command -v rojo >/dev/null; then
  tmp=$(mktemp -d)
  curl -fsSL -o "$tmp/rojo.zip" https://github.com/rojo-rbx/rojo/releases/download/v7.8.1/rojo-7.8.1-linux-x86_64.zip
  mkdir -p "$HOME/.local/bin"
  unzip -oq "$tmp/rojo.zip" -d "$HOME/.local/bin"
  chmod +x "$HOME/.local/bin/rojo"
fi
# Справочник и готовые системы LihFolk V2: в репозитории не хранится, скачивается в vendor/.
[ -d vendor/lihfolk-v2/.git ] || git clone -q --depth 1 https://github.com/lihfolk-cy/v2-vault vendor/lihfolk-v2
python3 -c 'import bpy; print("blender", bpy.app.version_string)'
rojo --version
