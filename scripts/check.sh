#!/usr/bin/env bash
# Vérifie tout (format, lint, types, tests) puis génère build/VOTG.rbxl.
# Linux x86_64. Les outils sont téléchargés dans .tools/, rien n'est installé sur le système.
set -euo pipefail
cd "$(dirname "$0")/.."
mkdir -p .tools build

fetch() { # nom, chemin GitHub
	[ -x ".tools/$1" ] && return
	curl -sSfL -o ".tools/$1.zip" "https://github.com/$2"
	unzip -qo ".tools/$1.zip" -d .tools
	chmod +x ".tools/$1"
}
fetch rojo rojo-rbx/rojo/releases/download/v7.6.1/rojo-7.6.1-linux-x86_64.zip
fetch luau-lsp JohnnyMorganz/luau-lsp/releases/download/1.71.0/luau-lsp-linux-x86_64.zip
fetch stylua JohnnyMorganz/StyLua/releases/download/v2.7.0/stylua-linux-x86_64.zip
fetch selene Kampfkarren/selene/releases/download/0.29.0/selene-0.29.0-linux.zip
fetch lune lune-org/lune/releases/download/v0.10.4/lune-0.10.4-linux-x86_64.zip
[ -f .tools/globalTypes.d.luau ] || curl -sSfL -o .tools/globalTypes.d.luau \
	https://raw.githubusercontent.com/JohnnyMorganz/luau-lsp/1.71.0/scripts/globalTypes.d.luau

.tools/stylua --check src tests scripts/*.luau
.tools/lune run scripts/build-map.luau
.tools/selene src
.tools/rojo sourcemap default.project.json -o sourcemap.json
.tools/luau-lsp analyze --sourcemap=sourcemap.json --definitions=.tools/globalTypes.d.luau --ignore="vendor/**" src
.tools/lune run tests/run.luau
.tools/lune run tests/auctions.luau
.tools/rojo build default.project.json -o build/VOTG.rbxl
echo "OK"
