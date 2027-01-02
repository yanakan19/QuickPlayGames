# Quick Play Games

Simple 1v1 minigames on Roblox, played on flat screens on phone and PC. No characters and no map.

64 games: board and card games, sports and aiming games, quick action games, and word, quiz and puzzle games. Most can be played against a CPU, a friend or someone random; some are for one player.

Also in the game:

- A daily challenge: one puzzle a day, the same for everyone, with its own leaderboard.
- A daily reward, and free flairs and a theme for coming back, winning and bringing friends.
- Lobbies with a join code, invites, leaderboards, profiles and light and dark themes.

## Try it in Roblox Studio

1. Run `tools/setup.sh` once. It downloads the build tools into `.tools/` (Linux only; on Windows or Mac install [Rojo](https://rojo.space) 7.5 instead).
2. Run `rojo build -o Minigames.rbxl` and open that file in Studio.
3. Press Play. For two players, use the Test tab: Clients and Servers, 2 players.

Saving, room codes across servers and invites only work in a published game. Publish it as private, then turn on Studio's access to API services in the game's security settings.

## Working on it

- `CLAUDE.md`: the rules for working on the project.
- `docs/TRACKER.md`: every request and decision, and where each one stands.
- `docs/ARCHITECTURE.md`: how the code fits together, and how to add a game.
- `docs/PLAN.md`: what the game is and what comes next.
- `tests/harness/README.md`: the simulated Roblox the tests run in.
- `tools/check.sh --quick` checks format, release notes and types; `tools/check.sh` runs everything. `tools/shot.sh [name]` saves screenshots to `tests/.out/shots/`.
