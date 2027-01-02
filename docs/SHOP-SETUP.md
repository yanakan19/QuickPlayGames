# Setting up the Shop

The passes and the product exist and their ids are in `Shop.luau` (published in 1.11). It sells looks only: nothing that helps anyone win, nothing random, nothing timed.

## 1. What is in Creator Hub

Passes are under the experience's Monetization, Passes. The one developer product is under Monetization, Developer Products. Set each on sale at the price shown. Icons are in `docs/art/icons/passes/<key>.png`.

| Key | Name | Type | Price (Robux) | Description |
| --- | --- | --- | --- | --- |
| `supporter` | Supporter pass | pass | 149 | Supporter flair, four app themes and the message pack. |
| `midnight` | Midnight | pass | 49 | Navy blue colours for the app. |
| `ocean` | Ocean | pass | 49 | A sea green app theme. |
| `candy` | Candy | pass | 49 | A pink app theme. |
| `forest` | Forest | pass | 49 | A woodland green app theme. |
| `chess` | Chess set | pass | 79 | Cream and walnut pieces for your side in Chess. |
| `cups` | Cups | pass | 79 | Gold rimmed cups for your side in Cup Pong. |
| `cloth` | Pool table | pass | 79 | A plum cloth and gold cue for 8 Ball Pool. |
| `cards` | Card backs | pass | 79 | Gold card backs in 21 Race, Crazy Eights and Go Fish. |
| `discs` | Disc set | pass | 79 | Studded discs in Four in a Row. |
| `stars` | Star shower | pass | 49 | A calm shower of stars when you win. |
| `messages` | Message pack | pass | 39 | Six more quick messages: Good luck, Nice one and others. |
| `reset` | Reset all progress | developer product | 49 | Start again from Level 1. Can be undone for 7 days. |

## 2. Put the ids in

One place only: the `IDS` table at the top of `src/shared/Shop.luau`. Each key there matches the key above. Use the pass id for a pass and the product id (not the asset id) for `reset`.

While an id is 0 its item is not shown. With every pass 0 there is no Shop button, and with `reset` 0 there is no paid reset in Settings.

## 3. After publishing

- Answer the age and content questionnaire again: the experience now has in-experience purchases.
- Buy one pass and use it. In a Studio test purchases are not charged.
