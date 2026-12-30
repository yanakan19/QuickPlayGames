# Games (GAME)

Which games exist and which were asked for. How each one plays and looks is in [gameplay.md](gameplay.md). Games removed or refused are in [removed.md](removed.md). The live list is `src/shared/Catalog.luau`.

### GAME-001 · The original idea · Done
- Asked: 25 Dec 04:55. A simple, minimal set of minigames on flat screens for phone and PC, no walking characters, "just like a regular gamepigeon game on ios", with an Easy, Medium and Hard CPU. Grouped as board, brain and arcade.
- Did: Plan in `docs/PLAN.md`, then the whole game. Brand names were changed (Four in a Row, Word Guess, 21 Race).
- Version: 1.0. Refs: 5e5b52e, 313e983

### GAME-002 · Launch set of eight · Done
- Asked: 25 Dec 05:02. Write the plan and build it with agents.
- Did: Four in a Row, Tic-Tac-Toe, Dots & Boxes, Word Guess, Word Hunt, Math Battle, Flags, Cup Pong.
- Version: 1.0. Refs: 313e983, 7557c05, 6edc5c0, 500cebb, 25c4fd8

### GAME-003 · Second set · Done
- Asked: 25 Dec 05:53. Make the six suggested games and "21 rush or whatever you called it".
- Did: 8 Ball Pool, Filler, Sea Battle, Anagrams, Mini Golf, Chess, 21 Race.
- Version: 1.0. Refs: 3322ad4, dd4d086, 046da83, 9f709dd

### GAME-004 · Table Tennis · Queued
- Asked: 25 Dec 04:55, in the very first list of games.
- Did: Never built. It was put last because lag could spoil it, then offered again as "Paddle Duel" and "Pong Duel" and not picked. Air Hockey (GAME-012) covers part of the idea. No final answer from the owner.
- Version: none. Refs: `docs/PLAN.md`, `docs/UI-PLAN.md`

### GAME-005 · Five in a Row and Ultimate Tic-Tac-Toe · Done
- Asked: 25 Dec 06:07. Both shown next to their normal versions.
- Did: Both built and listed beside Four in a Row and Tic-Tac-Toe.
- Version: 1.0 (Five in a Row), 1.2 (Ultimate). Refs: 945c697, 8ad8ad9

### GAME-006 · Stack Up · Done
- Asked: 25 Dec 06:07. Play alone or side by side like the game Stack, seeing the other player's score go up live.
- Did: Built with a live height for both players.
- Version: 1.0. Refs: 945c697

### GAME-007 · Block Tower · Done
- Asked: 25 Dec 06:07. Stacking blocks "like jenga", one turn at a time.
- Did: Built after a pause.
- Version: 1.4. Refs: c213262

### GAME-008 · Archery, Penalty Shootout, Bowling, Tank Duel · Done
- Asked: 25 Dec 06:07 (Bowling again 20:41).
- Did: All built.
- Version: 1.3 (Penalty, Bowling, Tank Duel), 1.4 (Archery). Refs: 4954db1, 3fac65b, cc6a810, 24ed479

### GAME-009 · Anagrams and Word Bits · Done
- Asked: 25 Dec 06:07. "add in anagrams and word bites from gamepigeon".
- Did: Both built. Word Bits is our name for Word Bites.
- Version: 1.0 (Anagrams), 1.5 (Word Bits). Refs: 3322ad4, 898fbcc

### GAME-010 · Five games from the owner's screenshots · Done
- Asked: 25 Dec 06:12, with five pictures. "colour sorts or stack sorts" among them.
- Did: 2048, Colour Connect, Colour Sort, Word Cross, Word Rescue. The last one replaces hanging with balloons.
- Version: 1.2 (2048, Colour Connect), 1.4 (Colour Sort, Word Cross), 1.6 (Word Rescue). Refs: ac8eb6a, 24ed479, 675b931, 264bd63

### GAME-011 · Map Pin, Emoji Riddles, Capitals, Higher or Lower, Mystery Animal · Done
- Asked: 25 Dec 06:12 and 06:27.
- Did: All built. Capitals has 168 countries.
- Version: 1.3 (Map Pin, Capitals, Higher or Lower), 1.6 (the other two). Refs: cda4a56, aceb665, 7b2e1e5, 264bd63

### GAME-012 · Air Hockey · Done
- Asked: 25 Dec 04:55.
- Did: Built last because both players move at once. Good up to about 100 ms of delay in the simulator, jumpy at 150 ms.
- Version: 1.4. Refs: b687327

### GAME-013 · Country Shapes, Name Them All, Shuffleboard, Darts, Knockout, Reaction Duel · Done
- Asked: 25 Dec 04:55 (shapes, list as many as you can, shuffleboard), 06:07 and 13:52 (the rest, from the suggested list).
- Did: All built. Shuffleboard was called "the next game" on 26 Dec 04:32, then paused and finished later.
- Version: 1.3 (Country Shapes, Name Them All, Darts), 1.4 (Knockout), 1.5 (Shuffleboard), 1.6 (Reaction Duel). Refs: 07bd874, e53b686, 5728a94, 24ed479, 898fbcc, 264bd63

### GAME-014 · Backwords (the owner's "Unwordle") · Done
- Asked: 25 Dec 21:41, with pictures. The answer is shown and you find words that make each colour row.
- Did: Built under our own name. Six lives. Hints only work in Practice.
- Version: 1.3. Refs: c1ad474

### GAME-015 · Sudoku · Done
- Asked: 25 Dec 21:41. Easy, Medium and Hard "at different grid sizes".
- Did: 4×4, 6×6 and 9×9. Three lives, Check when full. Against a person it is a race on the same grid.
- Version: 1.3. Refs: db0eed2

### GAME-016 · Odd One Out and Element Symbols · Done
- Asked: 25 Dec 21:53.
- Did: 208 questions and all 118 elements.
- Version: 1.3. Refs: de8ccd0, a9d20f2

### GAME-017 · Coming-soon tiles · Done
- Asked: 25 Dec 21:47. Queued games shown at the end of each list, blacked out.
- Did: Built. No game is waiting that way now, because all of them are finished.
- Version: 1.3. Refs: 7a4f985, 1bfd818

### GAME-018 · Pause and resume eleven games · Done
- Asked: 26 Dec 06:21. Pause eleven games "ensuring they can be picked up from the same point later on". Resumed 28 Dec 14:02 and 17:28.
- Did: Work was saved, then all eleven finished: Shuffleboard, Word Bits, Checkers, Reversi, Mancala, Minesweeper Race, Reaction Duel, Memory Match, Emoji Riddles, Mystery Animal, Word Rescue.
- Version: 1.5 and 1.6. Refs: bbec5a5, 898fbcc, e185663, 264bd63

### GAME-019 · Basketball and Tower Climb · Done
- Asked: 26 Dec 09:52. "go for basketball towerclimb as the new games".
- Did: Both built, then redesigned (PLAY-028, PLAY-029).
- Version: 1.5. Refs: 898fbcc

### GAME-020 · Crazy Eights, Snakes and Ladders, Stop the Clock, Hangman, Word Chain · Done
- Asked: 29 Dec 01:36. All in one go before the next publish, animations done properly.
- Did: All five. Hangman drops flower petals instead of hanging anyone.
- Version: 1.8. Refs: aa1428d

### GAME-021 · Brick Breaker Race, Lane Dodger, Fruit Slicer, Go Fish · Done
- Asked: 29 Dec 01:40. Fruit Slicer "basically based off Fruit Ninja". Spot the Difference was in the same message: see DROP-001.
- Did: All built with our own art and names.
- Version: 1.8. Refs: 7d3b31f

### GAME-022 · Flappy game (Bumble Dash) · Done
- Asked: 30 Dec 11:45. A Flappy Bird inspired game with "that classic pixelated look".
- Did: Built as Bumble Dash, with our own bee, hives and bricks. Merged, category "action". Not published.
- Version: 1.9. Refs: 3ff8336, `src/shared/Games/BumbleDash/`

### GAME-023 · Ludo · Done
- Asked: 30 Dec 11:47.
- Did: Two players or the CPU. Merged, category "cards". Shows each player's tokens home as the score. Lobbies hold two, so four-player was not done. Not published.
- Version: 1.9. Refs: 651be65, `src/shared/Games/Ludo/`

### GAME-024 · Practice for the solo-style games · Done
- Asked: 30 Dec 11:14. "some games are against cpu but i think are better suited for single player mode like the car one, identify these and make a list".
- Did: Lane Dodger, Brick Breaker, Fruit Slicer, Stop the Clock and Minesweeper keep the CPU and gained Practice with their own bests. Merged, not published. The owner has not said whether they want these solo only.
- Version: 1.9. Refs: f0d2f72, practice worktree (not committed yet)

### GAME-025 · Game ideas offered but not picked · Dropped
- Asked: 26 Dec 09:46 and 09:47, 29 Dec 01:35 and 01:38, 30 Dec 11:46. Ideas for more games.
- Did: Lists were given. Never picked: Dominoes, Backgammon, Nine Men's Morris, Hex, mini Go, Chinese Checkers, Snake Duel, Finger or Table Football, Curling, Sling Puck, Battle Tiles, Pattern Repeat, Typing Race, Sliding Puzzle, Maze Race, Word Search, Nonograms, Dice Poker, Whack Race, Colour Match, Cornhole, War, Snap. Offer these again only if asked.
- Version: none. Refs: chat only
