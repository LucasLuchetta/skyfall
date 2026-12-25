#!/bin/bash
# salas.sh: abre uma sala só com código e uma com senha neste computador e tenta entrar pela lista da internet de todos os jeitos.
G=${GODOT:-godot}
cd "$(dirname "$0")/../.."
o=$(mktemp -d); n=$((RANDOM % 900 + 100))
abre() { q=$1; shift; "$G" --headless --path . res://scenes/jogo.tscn -- --auto --sem_casa --mede=10 --perfil_sf=user://teste_l$q.json "$@" > $o/$q.txt 2>&1 & }
nomeia() { "$G" --headless --path . -s res://tools/testes/nome.gd -- "teste_l$1" "$2" > /dev/null 2>&1; }
nomeia 0 "Oculta $n" & nomeia 1 "Fechada $n" & wait
abre 0 --sala=criar; sleep 3; abre 1 --sala=criar --senha=mar123
sleep 9
abre 2 --sala=lista "--de=Oculta $n"
abre 3 --sala=lista "--de=Fechada $n" --senha=mar123
abre 4 --sala=lista "--de=Fechada $n" --senha=errada
abre 5 --sala=127.0.0.1:47901
sleep ${TETO:-32}; kill $(jobs -p) 2>/dev/null
i=0; for t in "dona da sala só com código" "dona da privada" "procura na lista a sala só com código (não pode achar)" "entra com a senha certa" "tenta com a senha errada" "tenta pelo endereço, sem senha"; do
  echo "== $t"; grep -A2 -E "^rede|SCRIPT ERROR|Parse Error" $o/$i.txt | cut -c1-200 | head -14; i=$((i+1)); done
rm -r "$o"
