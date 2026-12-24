# Contributing

**English** | [Português](CONTRIBUTING.pt-BR.md)

We accept **code improvements**: fixes, performance, rules, bots, networking and interface. We don't accept models, images, sounds or story.

1. For anything big, open an [issue](https://github.com/LucasLuchetta/skyfall/issues) first and agree on the idea.
2. Fork the project, create a branch and change the code.
3. Run the tests below that relate to your change.
4. Open the pull request and tick the [CLA](CLA.en.md) box. By doing so you **assign the rights** to what you sent and are credited in `CONTRIBUIDORES.md`.

You can write issues and pull requests in English or Portuguese.

## Code map

| File | Role |
|---|---|
| `scripts/sf_partida.gd` | Match rules, 30 steps per second. Draws nothing. |
| `scripts/sf_navio.gd`, `sf_bot.gd`, `sf_fera.gd` | Ship, bots and creatures |
| `scripts/sf_jogo.gd` | Ties rules, drawing, keyboard and camera together |
| `scripts/sf_hud.gd`, `sf_vitrine.gd` | Screens and the menu scene |
| `scripts/sf_rede.gd`, `sf_encontro.gd` | Rooms, codes, room list and direct connection |
| `scripts/sf_transmissor.gd`, `sf_replica.gd` | What the host sends and what the guest shows |
| `scripts/desenho/` | Ships, effects and materials |
| `data/skyfall.json` | Game numbers: classes, weapons, items, storm |
| `data/ingles.json` | Translation: the key is the Portuguese sentence |
| `tools/` | Generators for models, textures and sounds, and the tests |

The host computes the match, and nothing that comes from the network is trusted. If you change the message format, raise `PROTOCOLO` in `sf_rede.gd`.

## Text

Write the sentence in Portuguese in the code and add its translation to `data/ingles.json`. If it contains `%s` or `%d`, pass it through `SfTexto.t()` first. Running the game with `-- --idioma=en --falta --foto=x.png --em=20` lists anything left untranslated.

## Performance

The game has to run on integrated graphics. In the HUD, use `draw_primitive`, `draw_rect` and textures: `draw_circle`, `draw_arc` and polygons create a mesh every frame.

## Tests

They need Godot 4.8. Say where it is with `export GODOT=/path/to/godot`. On Windows, use Git Bash.

| Command | What it checks |
|---|---|
| `bash tools/testes/arena.sh 3 4 1` | Bot-only matches, balance between classes |
| `bash tools/testes/rede.sh 2 30 40,2` | Two guests, 30 s, 40 ms of delay and 2% loss |
| `bash tools/testes/salas.sh` | Room list, right and wrong password |
| `godot --headless --path . -s res://tools/testes/itens_regra.gd` | Item rules |
| `godot --headless --path . -s res://tools/testes/trava.gd` | Aim and target lock |
