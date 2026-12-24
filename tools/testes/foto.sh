#!/bin/bash
# foto.sh saida.png [argumentos do jogo]: abre, espera a cena e fotografa
G=${GODOT:-godot}
cd "$(dirname "$0")/../.."
o=$1; shift
e=$(timeout 30 $G --headless --path . --check-only -s res://scripts/sf_mundo.gd 2>&1 | grep "Parse Error"; timeout 20 $G --headless --path . res://scenes/jogo.tscn --quit-after 3 2>&1 | grep -A1 "SCRIPT ERROR")
[ -n "$e" ] && { echo "$e"; exit 1; }
timeout 75 $G --rendering-method ${MODO:-mobile} --path . res://scenes/jogo.tscn -- --foto="$o" "$@" 2>&1 | grep -E "foto|regras|ERROR|at:" | head -30
