#!/bin/bash
# ilha.sh refazer nome1 nome2...      refaz os modelos no Blender (4 por vez) e importa
# ilha.sh fotos PASTA nome:dist,altura,angulo,foco ...     uma foto por item, 3 por vez
cd "$(dirname "$0")/../.."
c=$1; shift
if [ $c = refazer ]; then
  printf '%s\n' "$@" | xargs -P 4 -I{} bash -c 'timeout 170 "${BLENDER:-blender}" -b -P tools/blender/ilhas.py -- {} 2>&1 | grep -E "PRONTO|Error|line [0-9]|OBJ" | sed "s/^/{}: /"'
  timeout 110 "${GODOT:-godot}" --headless --path . --import 2>&1 | grep -iE "error" | head
else
  p=$1; shift; export p
  printf '%s\n' "$@" | xargs -P 3 -I{} bash -c 'i={}; n=${i%%:*}; v=${i##*:}; bash tools/testes/foto.sh $p/$n-${v%%,*}.png --auto --semente=${SEMENTE:-5} --em=4 --vitrine=$n,$v | grep -E "SCRIPT|res://|foto" | sed "s/^/$n: /"'
fi
