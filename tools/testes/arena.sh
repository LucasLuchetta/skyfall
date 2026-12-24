#!/bin/bash
# Várias arenas ao mesmo tempo, com sementes diferentes: arena.sh PROCESSOS PARTIDAS_CADA EQUIPE MAPA
G=${GODOT:-godot}
cd "$(dirname "$0")/../.."
o=$(mktemp -d)
for i in $(seq 1 $1); do
  timeout 110 $G --headless --path . -s res://tools/testes/arena.gd -- $2 $((i*1000)) $3 ${4:-prototipo} > $o/$i.txt 2>&1 &
done
wait
for i in $(seq 1 $1); do grep -E "duração|por partida|zigue|vitória|SCRIPT|res://" $o/$i.txt | head -12; done
rm -r "$o"
