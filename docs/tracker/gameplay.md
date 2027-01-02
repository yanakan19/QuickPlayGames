# Gameplay, controls and how each game looks (PLAY)

Fixes, rules, controls, animation and per-game art. Newest decision for a game wins; older ones point to it.

### PLAY-001 · Vowels would not type · Done
- Asked: 25 Dec 05:52. "i seem to not be able to type in vowels".
- Did: I and O were taken by Roblox's camera zoom. Fixed.
- Version: 1.0. Refs: 3d8283b

### PLAY-002 · Practice instead of a CPU where none is needed · Done
- Asked: 25 Dec 05:50. For Flags, word games and similar.
- Did: Solo games offer Practice with your own best score. Clearer wording came later (MENU-031).
- Version: 1.0. Refs: 3322ad4

### PLAY-003 · Cup Pong: clear cups, and flick or aim · Done
- Asked: 25 Dec 05:50. Clear rims and outlines, and maybe aim then power, or both to choose from.
- Did: Cups redrawn, and two ways to play: Flick and Aim, with separate records.
- Version: 1.0. Refs: 3322ad4

### PLAY-004 · Score animations in every game · Done
- Asked: 25 Dec 06:07. Animate when the opponent's score goes up, "should be across all".
- Did: Numbers count up and a "+1" floats off, for both players.
- Version: 1.0. Refs: dd4d086

### PLAY-005 · 21 Race rules · Done
- Asked: 25 Dec 13:43. Closer to blackjack: draws to 16, stands on 17, double points for the special hand, J Q K, one CPU level with even odds.
- Did: All done. Worded "CPU" and "Perfect 21" with no betting look, because Roblox bans simulated gambling.
- Version: 1.1. Refs: 0119a11, 40468fc

### PLAY-006 · Filler: plain, brighter colours · Done
- Asked: 25 Dec 13:43. No icons on the tiles, more eye-popping colours.
- Did: Done. Symbols only appear with Colour-Blind Symbols on.
- Version: 1.1. Refs: 0119a11

### PLAY-007 · Four and Five in a Row look the same · Done
- Asked: 25 Dec 13:43. Same discs, board and icon.
- Did: Done, including the tile icon.
- Version: 1.1. Refs: 0119a11, 4f92506

### PLAY-008 · Choose the number of rounds · Done
- Asked: 25 Dec 13:43. For Math Battle, Flags, Mini Golf and others.
- Did: Rounds can be picked for friends, CPU and Practice. Quick Match uses a fixed number.
- Version: 1.1. Refs: 0119a11, `src/shared/Rounds.luau`

### PLAY-009 · Realistic Cup Pong, 8 Ball Pool and Mini Golf · Superseded by PLAY-015
- Asked: 25 Dec 13:43. More realistic, round cups, "Reracking..." wording.
- Did: Done as picture art in 1.1. Cup Pong and Pool were restyled again in PLAY-015, Mini Golf in PLAY-036.
- Version: 1.1. Refs: 0119a11

### PLAY-010 · Sea Battle: no touching ships, smoke · Done
- Asked: 25 Dec 14:24. Ships cannot touch, and a sunk ship smokes out the squares around it.
- Did: Done, corners included. The CPU follows the same rule.
- Version: 1.1. Refs: 0119a11

### PLAY-011 · Sea Battle: realistic boats · Done
- Asked: 25 Dec 15:55. Picture approved 20:41 ("Build these boats").
- Did: Carrier, destroyer, submarine and patrol boats from above, fire on hits, ripples on misses, sunk boats break in two.
- Version: 1.2. Refs: 4969e6d

### PLAY-012 · No time limit option · Done
- Asked: 26 Dec 04:27 (point 2). Play until failure in games like 2048.
- Did: For 2048, Stack Up, Colour Connect, Sudoku, Backwords and Word Guess. A minute without progress ends the run. Untimed scores never count as bests.
- Version: 1.4. Refs: 731230d, `src/shared/Untimed.luau`

### PLAY-013 · Watch the other player's turn · Done
- Asked: 26 Dec 04:27 (point 3). A live view of their turn, even delayed, in darts, 8 ball, word games.
- Did: The last seconds of their aim play before the shot, in Pool, Darts, both Cup Pongs, Bowling, Mini Golf and later others. Word Guess shows typing and colours, never letters.
- Version: 1.4. Refs: 5293d9e, `src/shared/Watch.luau`, `src/client/Games/Replay.luau`

### PLAY-014 · Tank Duel: ground, lives, obstacle, clouds · Done
- Asked: 26 Dec 04:27 (point 4) and 04:32 with a picture. Textured soil with a clear outline on top, 3 lives with a counter at the bottom, an obstacle, no ground breaking, clouds moving with the wind.
- Did: All done.
- Version: 1.4. Refs: 50c47a2

### PLAY-015 · Cup Pong and 8 Ball: new look from the owner's pictures · Done
- Asked: 26 Dec 04:27 (points 7, 11) and 04:32. "just mimic the graphic design of it not the setup". Same-size pockets inside the frame, green to red power, a throw that does not pass through your own cups.
- Did: Done in our own art. The owner later named this Cup Pong style as the one to copy elsewhere (ART-012).
- Version: 1.4. Refs: 0c1458c

### PLAY-016 · Cup Pong re-rack at 6, 3, 2 and 1 · Done
- Asked: 26 Dec 04:32. It worked for one player and not the other.
- Did: It now happens for both as soon as a rack reaches 6, 3, 2 or 1, even if a count was skipped.
- Version: 1.4. Refs: 0c1458c

### PLAY-017 · Five in a Row: no double press · Done
- Asked: 26 Dec 04:27 (point 5). Remove the confirming second tap.
- Did: One tap places. Hold or drag to line up first.
- Version: 1.4. Refs: c94e35a

### PLAY-018 · Sudoku green glow · Done
- Asked: 26 Dec 04:27 (point 6). Glow when a row, line or box is right.
- Did: Done, seen only by the owner of the grid, with a guard against guessing.
- Version: 1.4. Refs: c94e35a

### PLAY-019 · Map Pin sliders · Done
- Asked: 26 Dec 04:27 (point 14). Tap to place, then fine tune up and down, left and right.
- Did: Done. The pin starts in the centre.
- Version: 1.4. Refs: c94e35a

### PLAY-020 · Ultimate Tic-Tac-Toe: board order explained · Done
- Asked: 26 Dec 04:27 (point 13).
- Did: Picture in How to Play, and the next board lights up while you press.
- Version: 1.4. Refs: c94e35a

### PLAY-021 · Country Shapes sharper · Done
- Asked: 26 Dec 04:27 (point 15). Blurry, maybe redraw as SVGs.
- Did: Redrawn at double the size. Roblox does not take SVGs.
- Version: 1.4. Refs: c94e35a

### PLAY-022 · Penalty Shootout: pick a corner · Done
- Asked: 26 Dec 04:27 (point 16). Choose a corner or the centre, and where to dive.
- Did: Five spots, both players choose in secret. Nothing betting-like was copied.
- Version: 1.4. Refs: 50c47a2

### PLAY-023 · Moving things must be seen to move · Done
- Asked: 26 Dec 09:43, 09:52 and 09:54. Air Hockey puck contact, tank shots and landings, Cup Pong too fast to see and no visible reshuffle, missing penalty animations.
- Did: Glides, muzzle flash and trail, slower throws, a visible re-rack, a full kick and dive.
- Version: 1.5. Refs: e9c57ce, 80d2c11

### PLAY-024 · Failures from the 1.6 test report · Done
- Asked: 29 Dec 00:31. 45 passed, 7 failed.
- Did: Tank and Cup Pong CPU aim now shows before the shot. Clocks wait in Mini Golf, Bowling and Block Tower. The Map Pin map glides. Two small notes were left alone: PLAY-025.
- Version: 1.7. Refs: 641efbb

### PLAY-025 · Small leftovers from the 1.6 test · Partly
- Asked: 29 Dec 00:31, in the report's minor notes.
- Did: Cup Pong's ball pops back in, Play got a gap, and the penalty ball, keeper and kicker now glide back. The faint line above the tab icons on tablets could not be reproduced. Never tested: two real players through the whole list, best of 3, real touch.
- Version: 1.7 and 1.10 (not published). Refs: 641efbb, ef2c004

### PLAY-026 · Mancala redesign · Done
- Asked: 29 Dec 02:02, with a picture. Realistic pebbles, matching shape, colour and lighting.
- Did: Wooden board, carved pits, glass pebbles that move one by one.
- Version: 1.8. Refs: 4db925b

### PLAY-027 · Penalty Shootout: proper people · Done
- Asked: 29 Dec 02:02. A real-looking person in red and blue jerseys, with accurate jump and slide, leg bend and arms.
- Did: Jointed keeper and kicker with run-up, dive and landing.
- Version: 1.8. Refs: 4db925b, `src/client/Ui/Person.luau`

### PLAY-028 · Basketball rebuilt · Done
- Asked: 29 Dec 02:04. Proper coloured basketballs and real throw physics.
- Did: Rebuilt with court, glass backboard, net, arc, spin and bounces.
- Version: 1.8. Refs: 4db925b, `src/shared/Games/Basketball/Physics.luau`

### PLAY-029 · Tower Climb: people climbing · Done
- Asked: 29 Dec 02:05. People who climb, look back out of the screen while waiting, coloured tops, grey joggers.
- Did: Done. The screen file was emptied by a bad merge and restored before release.
- Version: 1.8. Refs: 4db925b, 4b1c9f5

### PLAY-030 · Sea Battle ship list · Done
- Asked: 29 Dec 02:00. Thicker rows, ascending order, tile count inside, shaped like the ships.
- Did: Done, and sunk ships are crossed out.
- Version: 1.8. Refs: 4db925b

### PLAY-031 · Tank Duel: spaced lives, angle control back · Done
- Asked: 29 Dec 02:03. Space and an outline for the life bars, "the angle option has been removed ... bring it back".
- Did: Both done. Angle slider next to Power.
- Version: 1.8. Refs: 4db925b

### PLAY-032 · Shuffleboard aiming · Done
- Asked: 29 Dec 02:03 (drag sets where it lands, then a Launch button). Refined 30 Dec 11:14: the puck sits on the shooting line and you drag an arrow to the spot, like iMessage games, not a dot.
- Did: Arrow from the puck, its tip is where it stops, then Launch. The labels no longer overlap the puck counters on the smallest phone.
- Version: 1.8, arrow in 1.9, labels in 1.10 (not published). Refs: 4db925b, 2e965e1, ef2c004

### PLAY-033 · Knockout: skipped turns and smoother rounds · Done
- Asked: 29 Dec 02:04. The easy CPU sometimes skips turns, and rounds should change more gradually.
- Did: Every surviving piece now moves each turn. Arrows grow, fallen pieces sink, the ice shrinks slowly.
- Version: 1.8. Refs: 4db925b

### PLAY-034 · Lane Dodger rework · Done
- Asked: 30 Dec 11:14. More realistic car, barriers and road. Swipe on mobile, arrows or A and D on PC.
- Did: All done. Live in 1.9.
- Version: 1.9. Refs: 2e965e1

### PLAY-035 · Fruit Slicer: hold to keep slicing · Done
- Asked: 30 Dec 11:14. One long slice while holding down.
- Did: The blade was being dropped on every update. Fixed, and more fruit per throw. Live in 1.9.
- Version: 1.9. Refs: 2e965e1

### PLAY-036 · Mini Golf redesign and aiming · Done
- Asked: 30 Dec 11:49, with a picture. Match that look, and replace the "tacky" drag-back arrow.
- Did: Flat green course on stone, dotted aim whose length is the power, finer soft putts, own hole layouts. Live in 1.9.
- Version: 1.9. Refs: 48a6546

### PLAY-037 · Air Hockey fixes · Done
- Asked: 30 Dec 11:45. The red paddle looks off centre, hits leave a black mark, and it should be smoother.
- Did: Paddles centred, mark removed, physics at 240 steps a second. Live in 1.9.
- Version: 1.9. Refs: 0d93854

### PLAY-038 · Fruit Slicer: more fruit, Cup Pong style · Done
- Asked: 30 Dec 11:47. More kinds of fruit, and fruit and bombs in "the graphic style of ping pong".
- Did: Twelve fruits with cut halves, and a bomb. "ping pong" was read as Cup Pong; the owner has not corrected it. Live in 1.9.
- Version: 1.9. Refs: d411bd8

### PLAY-039 · Darts, Archery, Bowling, Snakes and Ladders redrawn · Done
- Asked: 30 Dec 11:49 and 11:53.
- Did: Redrawn with more depth. Live in 1.9.
- Version: 1.9. Refs: 4505e78

### PLAY-040 · A solved Colour Sort level · Done
- Asked: 29 Dec 04:04, with a picture. "is there anything else i could do on this level".
- Did: A 21-step solution was given. The puzzle was solvable; nothing changed in the game.
- Version: none. Refs: chat only

### PLAY-041 · Play every game to the end on each CPU level · Done
- Asked: 2 Jan. "queue 1 to 6 to be included in this build".
- Did: Tests that every game ends when left alone, the CPU plays through and games can be left part way. In the simulator only.
- Version: 1.11 (not published). Refs: b486ce4

### PLAY-042 · Speed check for older phones after the redraw · Done
- Asked: 2 Jan. "queue 1 to 6 to be included in this build".
- Did: Idle movement in Penalty and Tower Climb redraws at 30 a second. Screen sizes measured and judged fine; Chess is the largest and was not trimmed. No real old phone tried.
- Version: 1.11 (not published). Refs: aa98e55
