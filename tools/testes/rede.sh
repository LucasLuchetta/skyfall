#!/bin/bash
# rede.sh CONVIDADOS SEGUNDOS [atraso_ms,perda_%] [argumentos]: abre um anfitrião e convidados neste computador, joga com bots
# no lugar das pessoas e compara o que cada um viu.
G=${GODOT:-godot}
cd "$(dirname "$0")/../.."
V=$(echo " $*" | grep -o -- "--veloz=[0-9]*"); o=$(mktemp -d); n=$1; s=$2; r=${3:-0,0}; shift; shift; shift
$G --headless --path . res://scenes/jogo.tscn -- --auto --sala=criar --inicia=$((n+1)) --mede=$s --perfil_sf=user://teste_sf0.json "$@" > $o/0.txt 2>&1 &
sleep 4
for i in $(seq 1 $n); do
  $G --headless --path . res://scenes/jogo.tscn -- --auto --sala=127.0.0.1 --mede=$s --ruim=$r $V --perfil_sf=user://teste_sf$i.json > $o/$i.txt 2>&1 &
done
( sleep ${TETO:-$((s+45))}; kill $(jobs -p) 2>/dev/null ) & v=$!
for j in $(jobs -p); do [ $j != $v ] && wait $j; done
kill $v 2>/dev/null
for i in $(seq 0 $n); do echo "== $i"; grep -A1 -E "mede|^rede|SCRIPT ERROR" $o/$i.txt | head -${LINHAS:-24} | cut -c1-260; done
rm -r "$o"
