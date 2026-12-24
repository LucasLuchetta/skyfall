# Skyfall

[English](README.md) | **Português**

Battle royale de navios voadores. Doze ou vinte e quatro navios sobem, a tempestade fecha o cerco, e o último no céu vence. Jogue sozinho contra bots ou com amigos, sem conta e sem servidor pago.

![Menu do jogo](docs/menu.png)

## Jogar

1. Baixe o `Skyfall.exe` na [página de versões](https://github.com/LucasLuchetta/skyfall/releases/latest).
2. Abra. Não precisa instalar.
3. Se o Windows mostrar "O Windows protegeu o computador", clique em **Mais informações** e em **Executar assim mesmo**. O aviso aparece porque o programa ainda não tem assinatura digital paga.

No Linux, baixe o `Skyfall.x86_64` e dê permissão de execução.

## Jogar com amigos

Escolha **Jogar online** no menu.

| Quero | Como |
|---|---|
| Entrar em uma sala qualquer | Escolha uma da lista. Cadeado quer dizer que pede senha. |
| Chamar um amigo | Crie a sala, aperte **C** e mande o convite. Ele entra com o código. |
| Sala aberta | Qualquer pessoa entra pela lista. |
| Sala privada | Aparece com cadeado e pede senha. Sem senha, fica fora da lista e só entra quem tem o código. |

Os lugares vazios são preenchidos por bots. Todos precisam ter a mesma versão do jogo.

Se um amigo não conseguir entrar, troquem: quem ia entrar cria a sala. Algumas internets bloqueiam ligação direta nos dois sentidos, e aí essa troca não resolve.

### Privacidade

Os computadores se ligam direto um ao outro. Por isso **quem joga na mesma sala pode ver o endereço IP dos outros**. Em sala aberta, isso vale para qualquer pessoa que entrar.

Para se acharem, os jogos usam dois serviços públicos: [ntfy.sh](https://ntfy.sh), que passa os endereços de forma cifrada e mostra a lista de salas, e servidores STUN do Google e da Cloudflare, que dizem com que endereço você aparece na internet. O jogo não coleta mais nada.

## Controles

| Tecla | Ação |
|---|---|
| W, S | Acelerar e frear |
| A, D | Virar |
| Q, E | Subir e descer |
| Espaço ou botão esquerdo | Segurar para carregar, soltar para atirar |
| Tab ou roda do mouse | Trocar de alvo |
| 1, 2 | Habilidades do navio |
| 3 | Especial, que enche dando e levando tiros |
| R | Kit de reparo |
| G, F | Trocar a peça ou ficar com a sua |
| Z, X, C | Melhorar canhões, motor e casco |
| M, I | Mapa e peças |
| F11, N | Tela cheia e som |

O jogo abre no idioma do seu computador, em português ou inglês, e dá para trocar no menu. Na primeira partida o jogo ensina o resto. Esc mostra todas as teclas.

## Mexer no código

Feito em [Godot 4.8](https://godotengine.org), em GDScript. Abra a pasta no editor e aperte F5. O mapa do código e os testes estão no [CONTRIBUTING.md](CONTRIBUTING.pt-BR.md).

Aceitamos melhorias de código. Quem contribui cede os direitos do que enviou e recebe crédito em [CONTRIBUIDORES.md](CONTRIBUIDORES.md). Leia o [CLA.md](CLA.md) antes.

## Licença

- **Código:** [AGPL-3.0](LICENSE). Quem distribuir uma versão modificada, ou oferecer uma pela rede, precisa abrir o código dela.
- **Modelos, texturas, imagens, sons e textos do jogo:** [CC BY-NC-SA 4.0](LICENSE-ARTE.txt). Uso comercial só com autorização.
- **Nome, letreiro e ícone:** não fazem parte das licenças. Uma versão modificada precisa de outro nome e outro ícone.
- **Material de terceiros:** segue a licença de origem, listada em [CREDITOS.md](CREDITOS.md).

Copyright (C) 2026 Lucas Luchetta
