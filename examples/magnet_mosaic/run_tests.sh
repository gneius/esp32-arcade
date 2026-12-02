#!/usr/bin/env bash
set -euo pipefail
game="$(cd "$(dirname "$0")" && pwd)"
root="$(cd "$game/../.." && pwd)"
tmp="$(mktemp -d)"
trap 'rm -rf "$tmp"' EXIT
(cd "$game" && lua5.4 test_game.lua "$tmp/trace.txt")
lua="$root/lib/arcade_lua/src"
for source in "$lua"/*.c; do
  "${CC:-cc}" -std=c99 -O2 -I"$lua" -c "$source" -o "$tmp/$(basename "$source" .c).o"
done
"${CXX:-g++}" -std=c++17 -O2 -Wall -Wextra -Werror -I"$lua" -I"$root/include" \
  "$root/src/runtime/LuaGameRuntime.cpp" "$game/runtime_test.cpp" "$tmp"/*.o -lm -o "$tmp/replay"
"$tmp/replay" "$game/main.lua" "$tmp/trace.txt"
python3 "$root/tools/pack_game.py" "$game/manifest.json" "$tmp/game.arcade"
echo '75e769dc6ad92d309321c4033eb4e4c55c54c7f56848b171d68a63a4ac7116ab  '"$tmp/game.arcade" | sha256sum -c -
