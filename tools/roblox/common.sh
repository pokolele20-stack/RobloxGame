# Общая часть: номера и заголовок с ключом.
# Ключ лежит в сетевых секретах облачной среды, прокси подставляет его сам, поэтому по умолчанию шлём пустышку.
# Если ключ дан файлом на одну сессию, путь к нему кладут в RBX_KEY_FILE.
here=$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)
set -a; . "$here/ids.env"; set +a
if [ -n "${RBX_KEY_FILE:-}" ]; then RBX_KEY=$(cat "$RBX_KEY_FILE"); else RBX_KEY=proxy-injected; fi
API=https://apis.roblox.com
# Запрос к Roblox. Ключ идёт curl файлом: в аргументах его увидел бы любой, кто смотрит список процессов.
rbx() { curl -s -H @<(printf 'x-api-key: %s\n' "$RBX_KEY") "$@"; }
