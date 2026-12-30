# Tracker

The project's memory: what the owner asked for, what was done, what is still open. The chat gets compacted; this does not. Built on 30 December 2026 from the whole chat, checked against git where possible.

## How to use this

1. **Before any change:** read this page, then the file for the category you are touching.
2. **When the owner asks for something:** add an entry straight away, even if it will be done later.
3. **After the change:** update the entry (status, version, refs) and this page, in the same commit as the change.
4. **If a request reverses an older one:** set the old entry to `Superseded by <ID>` or `Dropped`. Never delete an entry or reuse an ID.
5. **Then run** `python3 tools/tracker.py`. `open` lists unfinished entries, `next GAME` gives the next free ID.

Entry format, newest at the bottom of its file:

```text
### GAME-026 · Short title · Queued
- Asked: date and time (UTC). What was asked, with a short quote if the wording matters.
- Did: what was done, and anything still missing.
- Version: 1.9. Refs: commit or file
```

Statuses: **Done** (built and merged; "not published" is said where it applies), **Partly**, **In progress**, **Queued** (waiting for work or for an answer), **Dropped**, **Superseded by ID**.

Keep out: names, email addresses, account or payment details, keys, amounts of money, usage limits.

## Categories

| Prefix | File | Holds |
| --- | --- | --- |
| `GAME` | [games.md](tracker/games.md) | Which games exist, were asked for or suggested |
| `PLAY` | [gameplay.md](tracker/gameplay.md) | Rules, controls, animation and look of each game |
| `MENU` | [menus.md](tracker/menus.md) | Home, popups, end screens, settings, profile, wording |
| `ART` | [art-and-sound.md](tracker/art-and-sound.md) | Icons, store pictures, shared art style, music, sounds, uploads |
| `ONLINE` | [online.md](tracker/online.md) | Friends, matching, Party Lobby, XP, two-player testing |
| `PUB` | [publishing.md](tracker/publishing.md) | Versions, publish prompts, the repository |
| `VIDEO` | [videos-and-social.md](tracker/videos-and-social.md) | Trailers, posts, captions, growth |
| `SAFE` | [business-and-safety.md](tracker/business-and-safety.md) | Money plan, Shop, age rating, names |
| `DROP` | [removed.md](tracker/removed.md) | Things removed or refused |

## Where things stand (30 December 2026)

- **Live:** very likely 1.8, "Game On". Its publish report never came back (PUB-010).
- **Next:** 1.9 (PUB-011). Not published, no version notes yet.
- **Merged for 1.9** (branch at 2f861a5): menus, categories, Rematch, Practice, Ludo, Bumble Dash, all redraws, Air Hockey, tiled icons, store art, version notes.
- **Being built:** Mini Golf correction to match the reference picture (games worktree), sounds for each kind of hit (ART-013) and the last "Practise" (MENU-029).
- **Games:** 64 catalog entries.

## Waiting on the owner

Ask about these when it fits, most important first. Do not decide them alone.

1. **The 1.8 report:** did it publish, and what are the picture and music IDs? Without them the next build has no music and falls back to drawn art in places (PUB-010, ART-010).
2. **Try it with two accounts:** invites, lobby, rematch, leaderboards (ONLINE-009).
3. **Under-16s:** the steps in Roblox, and whether 21 Race stays (SAFE-003).
4. **Four-player games and player-count icons:** wanted or not? (ONLINE-005)
5. **Table Tennis:** still wanted? It was in the first message (GAME-004).
6. **Solo-style games:** keep the CPU as well as Practice, or solo only? (GAME-024)
7. **Uploads by hand:** icon, three thumbnails, YouTube banner, and the trailer on the game page (ART-011, VIDEO-001).
8. **Shop:** needs passes made in Roblox (SAFE-002).
9. **Smaller:** remake the Day 2 video (VIDEO-015), a lighter font for small text (MENU-015), Cup Pong style for the remaining games (ART-012), wide copies of the diary videos (VIDEO-011).

## Work left for us

- Merge the Mini Golf correction and the sounds.
- Full check, list of uploads, one publish prompt (PUB-011).
- Save the IDs from the publish report, then commit them (ART-010).
- Small leftovers from testing (PLAY-025), Shuffleboard labels overlapping on the smallest phone (PLAY-032).
- README is out of date (PUB-015). `docs/SOCIAL-CAPTIONS.md` has old hashtags (VIDEO-013).

## Standing rules from the owner

**Working together**
- Short, plain answers. Lists or a table when there is a lot.
- If they ask for a plan or a list, show it and wait. "no plan first i want to see it before any execution".
- Agents: two at a time unless they say otherwise. They have asked for one, three and "an extra" at times; the latest message wins. Never start a crowd of agents on a guess. Cheaper agents for building and testing.
- Save work often, so it survives a break.

**Publishing**
- One prompt in one copyable box, with the exact commit. No testing steps: the owner tests. (PUB-006)
- Never publish or upload anything unless they ask.
- After a publish, save the IDs from the report.

**How games feel**
- Simple, minimal, light on old devices, easy on the eyes. Never promise "no lag". (ART-003)
- Anything that moves glides, at 30 fps or better. You see the opponent aim, then the shot, then everything stops, then the next turn starts. Clocks wait for animations. (PLAY-013, PLAY-023, PLAY-024)
- One against one. (ONLINE-004)
- The look to copy is our own Cup Pong. The cups stay as they are. (ART-012, ART-005)
- Pictures they send guide layout and feel. Our own art and names, always. (SAFE-008)
- No betting look or wording. Rude words stay blocked. (PLAY-005, SAFE-006)

**Menus and wording**
- One font, same sizes and spacing everywhere, in dark and light. (MENU-004, MENU-015)
- Title Case for labels, settings and tile lines. "Practice", never "Practise". "Colour" keeps its u. (MENU-027, MENU-029)
- Pick first, then a separate Play button. (MENU-013)
- No fake shadow under buttons, no shapes inside pieces unless Colour-Blind Symbols is on, no XP text outside the Game Guide, no Favourites row on Home, no Practice section on the profile. (MENU-014, ART-008, MENU-022, MENU-032, MENU-017)
- Long names must fit: two lines at the same size, never shrunk. (MENU-021, MENU-033)

**Videos and posts**
- 10 to 11 seconds, 30 fps, real gameplay, smooth fades, dark and colourful, ending on "Play Now" and "Link in Bio". (VIDEO-006, VIDEO-010, VIDEO-012)
- Captions: no dashes, at most five hashtags: `#roblox #mobilegaming #gaming #gamedev #minigame`. Never a shorts hashtag. (VIDEO-004, VIDEO-013)
- The male voice of Days 3 to 11 is the current one. No 16+ label. (VIDEO-014, DROP-009)

## Must not come back

Spot the Difference (DROP-001), Pokémon or other brands (DROP-002), the name Pocket Duels (SAFE-005), story videos (VIDEO-008), the Mini Golf drag-back arrow (DROP-007), the Shuffleboard dot (DROP-008), the double press in Five in a Row (PLAY-017). The full list is in [removed.md](tracker/removed.md).

## What this could not confirm

- Some answers from 25 December, 21:50 to 22:00 (four-player plan, DevEx, promotion) are not in the chat text, only the questions.
- No message confirms the publishes of 1.1, 1.7 or 1.8.
- Whether the owner's uploads by hand (trailer, thumbnails, banner) and social posts happened.
