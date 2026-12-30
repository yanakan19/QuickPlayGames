# Quick Play Games

Simple 1v1 minigames on Roblox, on flat screens for phone and PC. Luau, built with Rojo.

## The tracker comes first

The owner's requests and decisions live in `docs/TRACKER.md` and `docs/tracker/`. Chat history gets lost; these files do not.

1. **Before changing anything:** read `docs/TRACKER.md`, then the category file for what you are touching. Check the request does not undo an earlier decision. If it does, the newest message from the owner wins; mark the old entry.
2. **When the owner asks for something:** add an entry at once, even if it is only queued. One entry per thing asked.
3. **After every change:** update the entry and `docs/TRACKER.md` in the same commit, without being asked.
4. **After a compaction, or in a new session:** read `docs/TRACKER.md` again before going on.
5. **IDs:** `python3 tools/tracker.py next GAME` gives the next one. Never reuse or delete an ID; use Dropped or Superseded.
6. **Check:** `python3 tools/tracker.py` must pass before you commit.

If agents do the work, give them the relevant entries. Whoever merges updates the tracker, so two agents never edit it at once.

Never write in it: names, email addresses, account or payment details, keys, amounts of money, usage limits.

## Commands

- `tools/setup.sh`: once per copy, fetches the tools into `.tools/` (never commit that).
- `tools/check.sh --quick`: format, release notes and types. Run before each commit.
- `tools/check.sh`: everything, over 10 minutes. Run before a release. GitHub runs it on pull requests.
- `tools/sim.sh "/Home.spec"`: one spec in the simulated Roblox. `tools/shot.sh "/Home"`: its screenshots. Look at them after any visual change, on a small phone and a PC, dark and light.
- `python3 tools/release.py`: writes `CHANGELOG.md` from `src/shared/Versions.json`.

## Branches and releases

- Work goes on `claude/loving-allen-4tscwz` (pull request 1). `main` holds only the first commit.
- Agents work in their own git worktree; merge, check, then push.
- The repository is public. Push nothing private.
- The owner publishes from their PC with one prompt: exact commit, no testing steps.
- New pictures and sounds need uploading. IDs go in `src/client/Ui/Images.luau` and `Music.luau`; an empty ID falls back to a drawing or silence.

## Code

- `src/shared` rules and data, `src/server` decides and scores, `src/client` draws. Never trust the client.
- The game list is `src/shared/Catalog.luau`. More in `docs/ARCHITECTURE.md`.
- Never skip or weaken a test. Change one only when the behaviour changed on purpose.
