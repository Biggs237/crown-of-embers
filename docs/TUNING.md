# Crown of Embers tuning notes (0.1.0)

Source of truth: `project/scripts/logic/data.gd` and `progression.gd`. Re-run with `godot --headless --path project -s tools/balance_report.gd`.

## Monster win rate by level (200 sims each, typical gear for that level: Cudgel and Tunic at 1 to 2, Knife at 3 to 5 with the Jerkin from 4, Mace and Jerkin at 6 to 7)

| LV | Thornhare | Capshroom | Cinder Moth | Pebblecrab | Bramblewolf | Gravewisp |
|---|---|---|---|---|---|---|
| 1 | 1.00 | 1.00 | 0.01 | 0.00 | 0.00 | 0.00 |
| 2 | 1.00 | 1.00 | 1.00 | 0.01 | 0.00 | 0.00 |
| 3 | 1.00 | 1.00 | 1.00 | 0.33 | 0.36 | 0.05 |
| 4 | 1.00 | 1.00 | 1.00 | 1.00 | 0.98 | 0.87 |
| 5+ | 1.00 | 1.00 | 1.00 | 1.00 | 1.00 | 1.00 |

Zones gate this: tier 0 near the castle (Thornhare, Capshroom), tier 1 farther out and in near forest, tier 2 the far south-west and the barrow.

## Barrow Warden win rate (full HP, 4 Herbs)

| LV | Knife, Jerkin, Buckler | Mace, Jerkin, Buckler |
|---|---|---|
| 4 | 0.00 | |
| 5 | 0.07 | 0.61 |
| 6 | 0.83 | 1.00 |
| 7 | 1.00 | 1.00 |

## Full-run bot (60 runs)

The bot plays like a careful first-timer. It goes home to the inn when it's low, buys the next gear as soon as it can afford it with 8 gold to spare, moves out at levels 2 and 4, runs from fights it cannot win, and heals between barrow fights.

- All 60 runs won. They averaged 60 battles, level 8 to 9 at the end and 1 death per run.
- First weapon upgrade (Hunting Knife, 70 gold) after an average of 15 fights.
- Estimated length: 37 minutes, counting 0.17 s per step, 8 s per battle intro and outro, 6 s per round, plus 9 minutes of talking, shopping and exploring. This is a model, not a stopwatch on a phone.
