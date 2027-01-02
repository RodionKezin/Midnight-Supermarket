#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/.."
luau-compile --null src tests tools
rojo sourcemap default.project.json --output sourcemap.json
rojo build default.project.json -o ProjectZ.rbxlx
if [[ -n "${ROBLOX_TYPES:-}" ]]; then
  luau-lsp analyze --sourcemap sourcemap.json --definitions "@roblox=$ROBLOX_TYPES" src
fi
if [[ -f tests/run.luau ]]; then lune run tests/run.luau; fi
