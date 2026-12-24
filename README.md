# Skyfall

**English** | [Português](README.pt-BR.md)

A battle royale of flying ships. Twelve or twenty-four ships take to the sky, the storm closes in, and the last one flying wins. Play solo against bots or with friends, with no account and no paid server.

![Game menu](docs/menu.png)

## Play

1. Download `Skyfall.exe` from the [releases page](https://github.com/LucasLuchetta/skyfall/releases/latest).
2. Open it. There is nothing to install.
3. If Windows says "Windows protected your PC", click **More info**, then **Run anyway**. You see this because the program doesn't have a paid digital signature yet.

On Linux, download `Skyfall.x86_64` and make it executable.

The game starts in your computer's language, English or Portuguese. You can switch it in the menu.

## Play with friends

Choose **Play online** in the menu.

| I want to | How |
|---|---|
| Join any room | Pick one from the list. A lock means it needs a password. |
| Invite a friend | Create a room, press **C** and send the invite. They join with the code. |
| Host an open room | Anyone can join from the list. |
| Host a private room | It shows a lock and asks for a password. With no password it stays unlisted, and only the code gets people in. |

Bots fill the empty slots. Everyone needs the same version of the game.

If a friend can't join, swap: whoever was joining creates the room. Some networks block direct connections both ways, and then swapping won't help.

### Privacy

Computers connect directly to each other. This means **people in the same room can see each other's IP address**. In an open room, that includes anyone who joins.

To find each other, games use two public services: [ntfy.sh](https://ntfy.sh), which passes the addresses along encrypted and carries the room list, and STUN servers from Google and Cloudflare, which tell you the address you have on the internet. The game collects nothing else.

## Controls

| Key | Action |
|---|---|
| W, S | Speed up and brake |
| A, D | Turn |
| Q, E | Climb and dive |
| Space or left button | Hold to charge, release to fire |
| Tab or mouse wheel | Switch target |
| 1, 2 | Ship abilities |
| 3 | Special, which fills as you deal and take damage |
| R | Repair kit |
| G, F | Swap the part or keep yours |
| Z, X, C | Upgrade cannons, engine and hull |
| M, I | Map and parts |
| F11, N | Fullscreen and sound |

The first match teaches you the rest. Esc shows every key.

## Work on the code

Built with [Godot 4.8](https://godotengine.org) in GDScript. Open the folder in the editor and press F5. The code map and the tests are in [CONTRIBUTING.md](CONTRIBUTING.md). Names and comments in the code are in Portuguese.

Code improvements are welcome. Contributors assign the rights to what they send and are credited in [CONTRIBUIDORES.md](CONTRIBUIDORES.md). Read the [CLA](CLA.en.md) first.

## License

- **Code:** [AGPL-3.0](LICENSE). If you distribute a modified version, or offer one over a network, you must publish its source code.
- **Models, textures, images, sounds and game text:** [CC BY-NC-SA 4.0](LICENSE-ARTE.txt). Commercial use needs permission.
- **Name, lettering and icon:** not covered by the licenses. A modified version needs another name and another icon.
- **Third-party material:** follows its original license, listed in [CREDITOS.md](CREDITOS.md).

Copyright (C) 2026 Lucas Luchetta
