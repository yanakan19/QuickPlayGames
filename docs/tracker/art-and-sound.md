# Art and sound (ART)

Icons, store pictures, music, sound effects and shared art style. Art for one game is in [gameplay.md](gameplay.md).

### ART-001 · Store icon and thumbnails, cartoon style · Done
- Asked: 25 Dec 13:11. Colourful, attractive, cartoon-like, showing the range of games.
- Did: One icon and three thumbnails. Newer set: ART-011.
- Version: 1.0. Refs: `docs/art/store-art.js`

### ART-002 · Tile icons and flairs as pictures · Done
- Asked: 25 Dec 13:43, as part of the theme.
- Did: Picture sheets, 16 icons each, with drawn versions as a fallback.
- Version: 1.1. Refs: 4f92506, `docs/art/icons/`

### ART-003 · Light on weak devices, easy on the eyes · Done
- Asked: 25 Dec 06:47. Stress simplicity, little lag and few effects.
- Did: A lasting rule for every screen. Less Movement setting. Texts say "light" and never promise "no lag".
- Version: all. Refs: `docs/store-description.txt`

### ART-004 · New name on pictures · Done
- Asked: 25 Dec 22:26. Quick Play Games in the trailer and store art.
- Did: Done.
- Version: 1.3. Refs: 536c69a

### ART-005 · Cup Pong cups stay · Done
- Asked: 26 Dec 06:29. "Leave the cups".
- Did: The red and blue cups were not changed to plain ones for the age rating. Do not redraw them unless asked. See SAFE-003.
- Version: 1.4. Refs: chat only

### ART-006 · Background music · Partly
- Asked: 29 Dec 01:26. A looped playlist of uplifting but calm songs, Off, Soft or Loud.
- Did: The player and settings are built. `Music.tracks` in the repo is empty: four free licensed tracks were to be chosen when publishing 1.8, and no IDs came back. Silent until they are filled in.
- Version: 1.8. Refs: 883b501, `src/client/Ui/Music.luau`

### ART-007 · Off, Soft and Loud for game sounds · Done
- Asked: 29 Dec 01:26.
- Did: Done, in Settings and the in-game menu.
- Version: 1.8. Refs: 883b501, `src/client/Screens/SoundControls.luau`

### ART-008 · No shapes inside coloured pieces · Done
- Asked: 29 Dec 01:26. Plain pieces in Four in a Row and similar, round handles in Air Hockey, "maybe ... keep the divot"; the shapes only with Colour-Blind Symbols.
- Did: Done in every affected game, and on four tile pictures.
- Version: 1.8. Refs: d9050d0, 4db925b

### ART-009 · Tiled icon backgrounds · Done
- Asked: 30 Dec 11:18. For Fruit Slicer, Stop the Clock, Hangman, Word Chain, Crazy Eights, Snakes and Ladders and Go Fish.
- Did: Done, plus Lane Dodger and Brick Breaker, in the new sheet `games-5`. Needs uploading.
- Version: 1.9. Refs: d568df6

### ART-010 · Picture IDs missing from the repo · Queued
- Asked: 29 Dec, promised by the chat: save the picture and music IDs after each publish.
- Did: The 1.8 report never came back, so its IDs are not saved, and 1.9 changes more sheets. To upload with 1.9, once the games worktree is merged: games-3, games-4, games-5, play-shuffle, play-archery, play-airhockey, play-darts, play-bowling, play-goal, play-fruit, play-snakes, play-road, welcome, mancala-board, mancala-bits, basket-court, basket-bits, and four music tracks. Check `Images.sheets` for empty IDs before writing the prompt.
- Version: 1.9. Refs: `src/client/Ui/Images.luau`

### ART-011 · Banner and thumbnails with the new name · Partly
- Asked: 30 Dec 11:18. The banner or thumbnail needs to match the new name.
- Did: New icon, three thumbnails and a YouTube banner are made. The owner uploads them by hand. The small icon inside `welcome.png` still shows the old six tiles.
- Version: 1.9. Refs: d568df6, `docs/art/`

### ART-012 · Cup Pong style for all picture games · In progress
- Asked: 30 Dec 11:14. "i like the render style of cup pong, how can it be applied for all games".
- Did: Shuffleboard, Air Hockey and Penalty merged. Fruit Slicer, Darts, Archery, Bowling and Snakes and Ladders built (PLAY-038, PLAY-039). Not redrawn, and no decision from the owner: Knockout, Block Tower, 8 Ball, Sea Battle, Tank Duel, Mancala, Basketball, Map Pin.
- Version: 1.9. Refs: 2e965e1, 4505e78

### ART-013 · A sound for each kind of hit · Done
- Asked: 30 Dec 12:55. Own sounds instead of "the standard crash everywhere": wood, plastic, tank fire and hit, tic-tac-toe marks and so on. See if Roblox has a library, better still make our own.
- Did: 34 short sounds of our own in `docs/audio/sfx/`, made by `tools/make_sfx.py`; every game picks from one `IDS` table in `src/client/Ui/Sound.luau`. A blank ID plays the old cue, so nothing changes until they are uploaded. Merged, not published. The owner listened to all 34 and approved them (30 Dec). Roblox's own free sounds are listed in `docs/audio/README.md`, unused.
- Version: 1.9. Refs: cbb97af
