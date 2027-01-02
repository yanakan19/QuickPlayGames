# Menus, screens and wording (MENU)

Home, popups, end screens, settings, profile, text and layout.

### MENU-001 · Same end screen everywhere · Done
- Asked: 25 Dec 05:50. Play again, change opponent, back to main menu, in every game.
- Did: Done. Wording changed later: MENU-030.
- Version: 1.0. Refs: 3322ad4

### MENU-002 · Best today and best ever on every result · Done
- Asked: 25 Dec 05:50.
- Did: Done. Games without points show win streaks.
- Version: 1.0. Refs: 3322ad4

### MENU-003 · Favourites · Superseded by MENU-032
- Asked: 25 Dec 06:27. Mark certain games as favourites.
- Did: Stars, first with a row on Home. The row was later removed.
- Version: 1.1. Refs: 0119a11

### MENU-004 · One design theme · Done
- Asked: 25 Dec 13:43. A theme that copies the thumbnails, with the same spacing, fonts, sizes and colours in dark and light.
- Did: Purple, dark outlines, yellow main buttons. Designs approved 14:01 ("Build these designs").
- Version: 1.1. Refs: `docs/UI-PLAN.md`, `src/client/Ui/Theme.luau`, 0119a11

### MENU-005 · Centred boards, rules in a popup, wider PC layout · Done
- Asked: 25 Dec 13:43. Games always centred, descriptions only on a button, less empty space on PC, rows to swipe with a way to expand and sort.
- Did: All done. Rows, See All, and sorting by Popular, A to Z, Newest and Favourites.
- Version: 1.1. Refs: 0119a11

### MENU-006 · Quick Match, Join with Code and Invite Friends on Home · Done
- Asked: 25 Dec 13:43.
- Did: Done.
- Version: 1.1. Refs: 0119a11

### MENU-007 · Social tab · Done
- Asked: 25 Dec 13:43. Friends, and a leaderboard for friends, today, this week and all time.
- Did: Done.
- Version: 1.1. Refs: 0119a11

### MENU-008 · Profile and Settings split · Done
- Asked: 25 Dec 13:43. Separate tabs, a setting to block invites, a list of levels and XP, and separate records against people and the CPU.
- Did: All done.
- Version: 1.1. Refs: 0119a11

### MENU-009 · Flairs, up to three, in any order · Done
- Asked: 25 Dec 13:43 and 13:52. No level numbers; medals such as bronze, silver and gold, favourite-game icons, three boxes where the last ones can stay empty.
- Did: Done under Personalise.
- Version: 1.1. Refs: 0119a11, 4f92506

### MENU-010 · XP and end screen animation · Done
- Asked: 26 Dec 04:27 (point 8). XP pops, the bar slides, the total counts up.
- Did: Done.
- Version: 1.4. Refs: 47cb6aa

### MENU-011 · Red box when the other player leaves · Done
- Asked: 26 Dec 04:27 (point 9).
- Did: Done.
- Version: 1.4. Refs: 47cb6aa

### MENU-012 · Friend profiles: stats, head to head, history · Done
- Asked: 26 Dec 04:27 (points 11 and 12). Stats first, then head to head and player history, "No history" for strangers, top 3 games with expand.
- Did: Done. "Show all" opens its own window since 1.5.
- Version: 1.4 and 1.5. Refs: 47cb6aa, d2a3f7d

### MENU-013 · Pick a level, then press Play · Done
- Asked: 26 Dec 09:43. Yellow selection first, then a Play button with an arrow; no starting without warning.
- Did: Done.
- Version: 1.5. Refs: d2a3f7d

### MENU-014 · No fake shadow under buttons · Done
- Asked: 26 Dec 09:43.
- Did: Removed everywhere.
- Version: 1.5. Refs: d2a3f7d

### MENU-015 · One font, thinner small text · Partly
- Asked: 26 Dec 09:43. Use the "Play a Friend" font for all small text, at about "75% thinness".
- Did: Same font everywhere. The thinner weight is not possible because that font has only one. A lighter similar font was offered on 28 Dec; the owner has not answered.
- Version: 1.5. Refs: d2a3f7d

### MENU-016 · Close button on every end screen · Done
- Asked: 26 Dec 09:43. Red circle with a white cross, and a quiet button to bring the result back.
- Did: Done, with a small "See result".
- Version: 1.5. Refs: d2a3f7d, `src/client/Screens/FinishedBoard.luau`

### MENU-017 · Practice section off the profile · Done
- Asked: 26 Dec 09:43. "GET RID OF PRACTICE IN PROFILE".
- Did: Removed. Bests are kept.
- Version: 1.5. Refs: d2a3f7d

### MENU-018 · How to Play as a switch · Done
- Asked: 26 Dec 09:43. Green tick or red cross.
- Did: Done. "Time limit" still uses two buttons.
- Version: 1.5. Refs: d2a3f7d

### MENU-019 · Filter by way of playing · Done
- Asked: 26 Dec 09:43. Practice, Against CPU, Against Others. "All Games" on the Social dropdown.
- Did: Done. "Against Others" shows the same list as All, since nearly every game supports it.
- Version: 1.5. Refs: d2a3f7d, `src/client/Core/Listing.luau`

### MENU-020 · Robot for the CPU, player pictures in matches · Done
- Asked: 26 Dec 09:54.
- Did: Done, with blue and coral rings.
- Version: 1.5. Refs: d2a3f7d

### MENU-021 · Long game names on two lines · Done
- Asked: 28 Dec 17:30. Same text size as the others, tiles level.
- Did: Done.
- Version: 1.6. Refs: 264bd63

### MENU-022 · XP lines only in How to Play · Done
- Asked: 28 Dec 17:31. Remove the "Real players..." and "CPU and practice..." texts from Home and popups.
- Did: Removed. The one line now lives in the Game Guide (MENU-025).
- Version: 1.6. Refs: 264bd63

### MENU-023 · Leaving the Game popup · Done
- Asked: 29 Dec 01:26. The back button opens a popup with a red Leave Game at the bottom, and says what quitting costs.
- Did: Done. Text changes for online, lobby, CPU and untimed games. It does not mention that quitting in the first 20 seconds gives the opponent no win.
- Version: 1.8. Refs: d9050d0

### MENU-024 · Three-line menu during a game · Done
- Asked: 29 Dec 01:26. Compact player stats at the top, then sound options.
- Did: Done, at the right of the bottom bar.
- Version: 1.8. Refs: d9050d0, `src/client/Screens/MatchMenu.luau`

### MENU-025 · Game Guide button · Done
- Asked: 29 Dec 01:26. A centred button in Settings that opens a popup with the XP line inside.
- Did: Done.
- Version: 1.8. Refs: 259fe75, `src/client/Screens/GameGuide.luau`

### MENU-026 · Welcome Back popup · Done
- Asked: 29 Dec 01:26. The update popup was too bland; add a banner picture and a welcome back.
- Did: Done. Shows a drawn banner until `welcome.png` is uploaded and its ID saved.
- Version: 1.8. Refs: 259fe75

### MENU-027 · Search bar, icon-only phone bar, Title Case · Done
- Asked: 29 Dec 01:26. "Search for a Game" beside the filters on PC, bigger icons with no text on the phone bar, capitals in tile descriptions and settings.
- Did: Done.
- Version: 1.8. Refs: 259fe75

### MENU-028 · Layout notes sent one by one · Done
- Asked: 29 Dec 01:29 to 01:49. Dividers in the leaderboard filters, "Game Statistics" with 5 games and the same height as Player History, fixed headers while scrolling, centred version bar, equal gap above Play, "Favourites (X)" filter, loading screen in the current art, XP right of the name, Quick Match beside Create Lobby, bigger Friends and Leaderboard with smaller filters.
- Did: All done. "after today, and all time" was read as lines after Everyone and after All Time; the owner did not object.
- Version: 1.8. Refs: 259fe75

### MENU-029 · "Practice", never "Practise" · Done
- Asked: 29 Dec 01:26 for the game popup, and again 30 Dec 12:55 for all instances.
- Did: Words players see were changed in 1.8, all code, tests and tools in 1.9. The word list keeps "practise", as players may type it.
- Version: 1.8 and 1.9. Refs: 259fe75, cbb97af

### MENU-030 · Rematch after every match · Done
- Asked: 30 Dec 11:14.
- Did: "Rematch" against the CPU or a person, "Play Again" alone. Shows waiting, accept and declined. Live in 1.9.
- Version: 1.9. Refs: f0d2f72

### MENU-031 · New categories and clearer Practice · Done
- Asked: 30 Dec 11:14. More categories for easier picking, Practice more obvious, non-person stats renamed "Single-Player and CPU VS stats or something like that".
- Did: Eight categories: Board, Cards and Dice, Sports, Aim and Throw, Action, Words, Quiz, Puzzles. "Single-Player" badge, "Practice (Single-Player)" button, "Single-Player and CPU Stats". Math Battle went into Quiz: the owner wrote "quic" on 30 Dec 11:46. Live in 1.9.
- Version: 1.9. Refs: f0d2f72, `src/shared/Catalog.luau`, `src/client/Core/Listing.luau`

### MENU-032 · No Favourites row on Home · Done
- Asked: 30 Dec 11:18. Favourites only under the Favourites tab.
- Did: Done. Live in 1.9.
- Version: 1.9. Refs: f0d2f72

### MENU-033 · Room for long names on Home · Done
- Asked: 30 Dec 11:18. Name, level and XP too tight; must suit the longest names.
- Did: Name and level on separate lines, very long names shortened with dots. Live in 1.9.
- Version: 1.9. Refs: f0d2f72

### MENU-034 · Daily challenge with its own leaderboard · Done
- Asked: 2 Jan. "do everything u have to do on ur side queue up one sonnet agent", from the list of next steps.
- Did: One puzzle a day, the same for everyone, one try, scored by the server, with its own daily board. Rotates through Word Guess, Colour Sort, Backwords, 2048 and Sudoku. A score made with a hint is not listed. Known: on the smallest phone the two daily cards push the game list below the first screen. Not tried in real Roblox.
- Version: 1.10 (not published). Refs: 9f189ff

### MENU-035 · Win streaks and daily rewards · Done
- Asked: 2 Jan. "do everything u have to do on ur side queue up one sonnet agent", from the list of next steps.
- Did: Daily claim (flairs at 3, 7 and 30 days in a row, Sunset theme at 14) and win streak flairs at 3 and 5. Free, counted by the server. Forfeits, very short matches and repeat wins against one person do not count.
- Version: 1.10 (not published). Refs: 2df4b81

### MENU-036 · A short welcome for new players · Done
- Asked: 2 Jan. "do everything u have to do on ur side queue up one sonnet agent", from the list of next steps.
- Did: Three cards, can be skipped, ending in an easy Tic-Tac-Toe. Only brand new players see it.
- Version: 1.10 (not published). Refs: eb8cbc6

### MENU-037 · Smaller daily cards on Home · Done
- Asked: 2 Jan. "yes make those cards smaller".
- Did: Two small tiles side by side; the game list shows again on a small phone.
- Version: 1.11 (not published). Refs: 7436762

### MENU-038 · Each game is either Against CPU or Practice, never both · Done
- Asked: 2 Jan. "if there has to be a second player its cpu if not its practice ensure all games only fall under one of those categories".
- Did: Every game is either Practice or Against CPU. Reaction Duel, Memory Match, Tower Climb, Basketball, Darts and Cup Pong could arguably go either way; the owner may want to move them.
- Version: 1.11 (not published). Refs: a122470
