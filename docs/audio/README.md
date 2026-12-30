# Sound effects

34 short mono OGG files in `sfx/`, synthesised by `tools/make_sfx.py` (our own work: sine waves and
noise, no recordings). Until a file is uploaded the game plays the old interface cue in its place.

## After uploading

Paste each asset ID into `IDS` in `src/client/Ui/Sound.luau` (digits or `rbxassetid://...`).

## Upload limits (Roblox docs, read December 2026)

- Formats .mp3, .ogg, .wav, .flac; under 20 MB; up to 7 minutes; 48 kHz or less.
- Monthly quota: the two official pages disagree.
  [Audio assets](https://create.roblox.com/docs/audio/assets) says 2,000 per 30 days ID-verified, 100 unverified.
  [Open Cloud assets](https://create.roblox.com/docs/cloud/guides/usage-assets) says 100 per month
  ID-verified, 10 unverified. 34 files fit every figure except the last.
- Uploading through Open Cloud needs an API key with asset read and write, and (audio page) an
  ID-verified account that has accepted the Audio Terms of Use. Audio cannot be updated afterwards: a
  changed sound is a new asset.
- Each file is moderated. New audio is private: upload it as the experience's owner (user or group), or
  grant the experience permission to use it.

## Upload order (most used or most missed first)

If only 10 can go this month, take the first 10.

wood, explosion, letterTap, letterReveal, billiard, splash, cannon, pencil, crash, cardFlip,
plastic, puck, stone, wrong, pins, squish, pocket, dartThud, arrowThud, kick,
swish, dice, ladder, snake, whoosh, putt, rail, clang, save, brick,
cardShuffle, bounce, clockStop, flap

## Already on Roblox

Not used by the game, since nobody has listened to them; an ID from here can be pasted into `IDS`
instead of uploading ours. All are uploaded by the `Roblox` account (user 1), as returned by the
Creator Store search on `apis.roblox.com/toolbox-service`:

| For | Name | ID |
| --- | --- | --- |
| cannon | Cannon_Explode (4 s) | 3149249837 |
| cardFlip | pageturn.wav | 12222076 |
| whoosh | swoosh.wav | 12222200 |
| squish | splat.wav | 12222152 |
| splash | Kerplunk.wav | 12222054 |
| brick | glassbreak.wav | 12222005 |

The client also ships `rbxasset://sounds/impact_explosion_03.mp3` and `impact_water.mp3`, going by the
file list in [Roblox-Client-Tracker](https://github.com/MaximumADHD/Roblox-Client-Tracker) (`rbxManifest.txt`).
That list does not include the three files the interface cues use (`clickfast.wav`, `snap.mp3`,
`electronicpingshort.wav`), so check in Studio that the cues are audible.
