# Como contribuir

[English](CONTRIBUTING.md) | **Português**

Aceitamos **melhorias de código**: correções, desempenho, regras, bots, rede e interface. Não aceitamos modelos, imagens, sons nem história.

1. Para algo grande, abra antes uma [issue](https://github.com/LucasLuchetta/skyfall/issues) e combine a ideia.
2. Faça um fork, crie um ramo e mude o código.
3. Rode os testes abaixo que tenham a ver com a mudança.
4. Abra o pull request e marque a caixa do [CLA](CLA.md). Com ela, você **cede os direitos** do que enviou e recebe crédito em `CONTRIBUIDORES.md`.

## Mapa do código

| Arquivo | Papel |
|---|---|
| `scripts/sf_partida.gd` | Regras da partida, 30 passos por segundo. Não desenha nada. |
| `scripts/sf_navio.gd`, `sf_bot.gd`, `sf_fera.gd` | Navio, bots e criaturas |
| `scripts/sf_jogo.gd` | Junta regras, desenho, teclado e câmera |
| `scripts/sf_hud.gd`, `sf_vitrine.gd` | Telas e a cena do menu |
| `scripts/sf_rede.gd`, `sf_encontro.gd` | Salas, códigos, lista e ligação direta |
| `scripts/sf_transmissor.gd`, `sf_replica.gd` | O que quem hospeda envia e o que o convidado mostra |
| `scripts/desenho/` | Navios, efeitos e materiais |
| `data/skyfall.json` | Números do jogo: classes, armas, itens, tempestade |
| `data/ingles.json` | Tradução: a chave é a frase em português |
| `tools/` | Geradores de modelos, texturas e sons, e os testes |

Quem hospeda calcula a partida, e nada do que chega da rede é tratado como confiável. Mudou o formato das mensagens? Aumente `PROTOCOLO` em `sf_rede.gd`.

## Textos

Escreva a frase em português no código e acrescente a tradução em `data/ingles.json`. Se ela tiver `%s` ou `%d`, passe antes por `SfTexto.t()`. Rodar o jogo com `-- --idioma=en --falta --foto=x.png --em=20` lista o que ficou sem tradução.

## Desempenho

O jogo precisa rodar em vídeo integrado. No HUD, use `draw_primitive`, `draw_rect` e texturas: `draw_circle`, `draw_arc` e polígonos criam uma malha a cada quadro.

## Testes

Precisam do Godot 4.8. Diga onde ele está com `export GODOT=/caminho/do/godot`. No Windows, use o Git Bash.

| Comando | O que confere |
|---|---|
| `bash tools/testes/arena.sh` | Partidas só de bots, equilíbrio entre as classes |
| `bash tools/testes/rede.sh 2 30 40,2` | Dois convidados, 30 s, 40 ms de atraso e 2% de perda |
| `bash tools/testes/salas.sh` | Lista de salas, senha certa e errada |
| `godot --headless --path . -s res://tools/testes/itens_regra.gd` | Regras dos itens |
| `godot --headless --path . -s res://tools/testes/trava.gd` | Mira e trava de alvo |
