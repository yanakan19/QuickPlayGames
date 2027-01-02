# Online play and lobbies (ONLINE)

Friends, matching, rooms, invites, the Party Lobby, records and leaderboards.

### ONLINE-001 · Friend invites, room codes and random matching · Done
- Asked: 25 Dec 04:55. Friends join with invites or a lobby code, or match with someone random and see how many people are in each game.
- Did: All built. Shows how many are waiting or playing now.
- Version: 1.0. Refs: 67850f5

### ONLINE-002 · Profiles, XP, records and head to head · Done
- Asked: 25 Dec 04:55.
- Did: Built and saved on the server. Later split into people and CPU (MENU-008).
- Version: 1.0. Refs: 67850f5

### ONLINE-003 · Party Lobby · Done
- Asked: 25 Dec 15:53 and 15:57. Set up one private lobby and play many games: pick one game, or rotate through a pool of them. Leaving a game forfeits it, leaving the lobby is separate, and the other player is told.
- Did: Built: pick a game or a Game Mix, Surprise Me, Skip Game, and "forfeited" messages. The other player stays in the lobby.
- Version: 1.2. Refs: 4fb10e6, `docs/UI-PLAN.md`

### ONLINE-004 · Two players only · Done
- Asked: 25 Dec 15:54. "Just 2 players".
- Did: Lobbies and every game are one against one.
- Version: 1.2. Refs: 4fb10e6

### ONLINE-005 · Four-player games and player-count icons · Dropped
- Asked: 25 Dec 21:50. What is the plan for four-player games, and is a small icon on each tile worth having, with a filter?
- Did: The part about ways of playing became the All, Practice, Against CPU, Against Others filter (MENU-019). No four-player game and no player-count icon exists. On 2 Jan the owner said four-player games are not needed for now.
- Version: none. Refs: chat only

### ONLINE-006 · Invites during a match and on the end screen · Done
- Asked: 26 Dec 04:27 (point 1). Invites sent there were never seen.
- Did: A strip during a match and a banner on the end screen. An invite lasts until answered, closed or two minutes old.
- Version: 1.4. Refs: 47cb6aa

### ONLINE-007 · More XP against real people · Done
- Asked: 26 Dec 09:52. A lot more for real players, a bit less for the CPU.
- Did: Up to 60 a game against a person (40 to finish, 20 to win) and 25 more for the day's first. 5 against the CPU, up to 100 a day. Where the text shows changed later (MENU-022).
- Version: 1.5. Refs: d2a3f7d, `src/shared/Xp.luau`

### ONLINE-008 · No easy wins by quitting · Done
- Asked: Not asked. Found by a safety check on 25 Dec 21:03.
- Did: Leaving within seconds no longer gives the other player a win. Invites and calls are limited.
- Version: 1.2. Refs: 183d0c8, 5baf20e

### ONLINE-009 · Real test with two people · Partly
- Asked: 28 Dec 19:07. Test all games by hand, animations above all.
- Did: The 1.6 run covered one player against the CPU: 45 passed, 7 failed (PLAY-024). Two accounts, invites, lobbies and leaderboards were not tested there. The owner played 1.3 with someone and sent the 16 points of 26 Dec. Ask the owner to try two accounts after 1.9.
- Version: 1.6. Refs: 641efbb

### ONLINE-010 · A reward for inviting a friend who plays · Done
- Asked: 2 Jan. "do everything u have to do on ur side queue up one sonnet agent", from the list of next steps.
- Did: The inviter gets the Recruiter flair once a brand new player they invited finishes a match against a person. Only the inviter is rewarded; account age is not checked, so a spare account could earn the flair. Uses Roblox's referral field; not tried live.
- Version: 1.10 (not published). Refs: 26600fc

### ONLINE-011 · Check how progress is saved · Done
- Asked: 2 Jan. "queue 1 to 6 to be included in this build".
- Did: A Shop style can't be switched before the save has loaded; a test covers a server closing mid match. Not tried in real Roblox.
- Version: 1.11 (not published). Refs: d1372d5

### ONLINE-012 · Record which games get played and finished · Done
- Asked: 2 Jan. "queue 1 to 6 to be included in this build".
- Did: Game start, finish and quit by game and mode, first visit steps, daily claim, Shop opened and bought. No personal details. Shows only in the published game.
- Version: 1.11 (not published). Refs: 6f454f2
