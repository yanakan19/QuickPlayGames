# Publishing and versions (PUB)

What went live, how publishing is done, and the repository. Player-facing notes are in `src/shared/Versions.json`.

### PUB-001 · 1.0 First release · Done
- Asked: 25 Dec 06:27 and 13:13. A prompt to publish through the Roblox MCP server on the owner's PC, set to public.
- Did: Live on 25 Dec as Pocket Duels with 17 games.
- Version: 1.0. Refs: dd2a959

### PUB-002 · Version history as 1.x, in the game and the description · Done
- Asked: 25 Dec 13:56.
- Did: One list, `Versions.json`, feeds What's New, the changelog and the store description.
- Version: 1.1 on. Refs: 3c3b035, `tools/release.py`

### PUB-003 · One copyable prompt for the PC, with GitHub references · Done
- Asked: 25 Dec 13:57. "give me a one prompt in copyable box with github references".
- Did: The form used for every release since. Rules in PUB-006.
- Version: all. Refs: chat only

### PUB-004 · 1.1 The big new look · Done
- Asked: 25 Dec 16:15 to 20:20. Stop the test, then "i just want it published now".
- Did: Findings from the stopped test were fixed and a no-test prompt given. No message in the chat confirms the publish itself.
- Version: 1.1. Refs: 2c02cf7

### PUB-005 · 1.2 and 1.3 · Done
- Asked: 25 Dec 21:33. "carry on with the games 2 agents a time then a publishing without any checks".
- Did: 1.2 was never published alone; it went out inside 1.3, which brought the new name.
- Version: 1.3. Refs: 1862287

### PUB-006 · Publish prompts contain no testing · Done
- Asked: 25 Dec 21:33, 26 Dec 09:16, 28 Dec 14:02 ("no testing needed ill do it myself") and 17:28, 29 Dec.
- Did: Standing rule. One box, exact commit, build, upload new pictures, publish, report the IDs back. Checks run here before the prompt is given.
- Version: all. Refs: chat only

### PUB-007 · 1.4 Watch and Play · Done
- Asked: 26 Dec 06:06 to 09:25.
- Did: Published, confirmed by the owner. 24 picture IDs saved.
- Version: 1.4. Refs: 1bfd818, 1d8076a

### PUB-008 · 1.5 and 1.6 · Done
- Asked: 28 Dec 14:02 and 17:28.
- Did: Prompts given for both. The owner's test report on 29 Dec was run on 1.6, so that was live.
- Version: 1.5, 1.6. Refs: 8cd70eb, 264bd63

### PUB-009 · 1.7 Smooth Moves · Done
- Asked: 29 Dec 00:53 and 00:57.
- Did: Prompt given at e02d3e5. No message in the chat confirms the publish.
- Version: 1.7. Refs: e02d3e5

### PUB-010 · 1.8 Game On · Partly
- Asked: 29 Dec 01:26. A prompt that publishes straight away with no tests.
- Did: Prompt given at 4b1c9f5. The report with picture and music IDs never came back. The owner's comments of 30 Dec are about games new in 1.8, so it is very likely live.
- Version: 1.8. Refs: 4b1c9f5

### PUB-011 · 1.9, one publish prompt · In progress
- Asked: 30 Dec 11:18. A single prompt for the whole new version.
- Did: Everything is merged. Notes "Fresh Looks" and the store text (64 games) are written, and the publish prompt was given on 30 Dec. Waiting for the owner to publish and paste back the picture, sound and music IDs (ART-010).
- Version: 1.9. Refs: 2e965e1, d568df6, f0d2f72, d960d5b

### PUB-012 · Repository renamed to QuickPlayGames · Done
- Asked: 25 Dec 22:26 and 22:35. "Rename after the build".
- Did: The chat could not do it, so the owner renamed it on 26 Dec. Old links redirect.
- Version: none. Refs: chat only

### PUB-013 · Make the repository private · Dropped
- Asked: Not asked. Raised by the chat on 25 Dec and again on 30 Dec, because the code, plans and answer lists can be read by anyone.
- Did: The owner chose to keep the repository public (30 Dec).
- Version: none. Refs: chat only

### PUB-014 · A tracker so nothing is lost when the chat is compacted · Done
- Asked: 30 Dec 12:55. Go through the whole chat, list what was asked, done and changed in categories, read it by default before changes and update it automatically.
- Did: This tracker, `CLAUDE.md` and `tools/tracker.py`, pushed to the public repository with the owner's yes (30 Dec).
- Version: none. Refs: `docs/TRACKER.md`

### PUB-015 · README is out of date · Queued
- Asked: Not asked. Noticed on 30 Dec while writing this.
- Did: Still says "Eight games so far". Nothing changed yet.
- Version: none. Refs: `README.md`
