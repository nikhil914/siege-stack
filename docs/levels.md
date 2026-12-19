# Levels

Siege Stack has 100 levels in ten chapters of ten. The first six levels are the original 1.0 levels, unchanged, so saved stars carry over and nothing needs migrating.

## Chapters

| # | Chapter | Levels | What is new |
|---|---------|--------|-------------|
| 1 | First Siege | 1 to 10 | Wood, Stone and Iron. The six original levels, then four more that close out the basics. |
| 2 | Timber Hills | 11 to 20 | The Beam: long, light and cheap. Two levels give you only Wood and Beam. Bruna's Boulder joins your cannon. |
| 3 | Iron Works | 21 to 30 | Fortified rival keeps: their first blocks take more damage and slide less when hit. Ember's Firepot. |
| 4 | Gale Coast | 31 to 40 | Strong wind and gusts. Wren's Kite. |
| 5 | Long Valley | 41 to 50 | The Lead block: small and very heavy. Longer range between the towers. Tock's Splitter. |
| 6 | Eagle Cliffs | 51 to 60 | The rival aims for your crown. |
| 7 | Deep Quarry | 61 to 70 | The rival aims for your base. |
| 8 | Hourglass Pass | 71 to 80 | Turn limits, tighter as the chapter goes on. |
| 9 | Thunder Plains | 81 to 90 | Everything so far mixed: gusts, rival focus and fortified keeps. |
| 10 | The Last Keep | 91 to 100 | The hardest mix, ending with the boss level The Last Keep. |

Each level shows a short note before your first move when it brings something new: a new block, only some blocks to build, a fortified rival, where the rival aims, or a turn limit.

## Shot powers

From chapter 2 each chapter adds one power shot to your cannon; the rival gets each one a chapter later. A power has 1 charge per battle in the chapter it arrives and 2 after that, refilled every battle. The Ball never runs out. Pick a shot from the chips at the right of the build bar; after firing, the cannon goes back to the Ball. Numbers are multipliers on the Ball (`rules/shot_kind.gd`).

| Shot | Crew | Chapter | Speed | Gravity | Wind | Damage | Push | Extra |
|---|---|---|---|---|---|---|---|---|
| Ball | Pip | 1 | 1 | 1 | 1 | 1 | 1 | none |
| Boulder | Bruna | 2 | 0.9 | 1.25 | 0.7 | 0.8 | 1.8 | none |
| Firepot | Ember | 3 | 1 | 1 | 1 | 1 | 0.4 | half damage to the blocks just above and below |
| Kite | Wren | 4 | 1 | 0.75 | 2.5 | 0.9 | 1.3 | none |
| Splitter | Tock | 5 | 1 | 1 | 1 | 0.45 each | 0.5 each | splits into three, 6 degrees apart, at the top of its arc; the middle piece flies on like a Ball |

From 1.6.0 the player also has six powers of their own, which the rival never gets: Homing Missile (chapter 2), Drill (3), Airstrike (4), Ram Bolt (5), Chain Shot (6) and Repair Kit (7). The player brings 3 powers into a battle, picked in the Armory; each has 1 charge in the chapter it opens and 2 after. The tuning bot plays with the level's own four powers, so levels keep their tuning.

The rival and the scripted player use the same policy (`SiegeAI.pick_shot`): the Splitter on fields 18 or more apart, otherwise a Boulder, Firepot or Kite when its best hit clearly beats the Ball's.

## Difficulty curve

Every level has a target share of battles that a steady scripted player should win (`SiegeLevelPlan.target_win`). Inside a chapter the target falls from easy to hard, then the next chapter opens a bit easier so the new twist has room to be learned. Across chapters the opening target falls from about 86% to 66%, dropping 12 points through each chapter, and the last level of each chapter is a little harder again, so the final boss sits near 50%.

## Blocks

| Block | Size | Weight | Strength | Cost |
|-------|------|--------|----------|------|
| Wood | wide | light | low | cheap |
| Stone | medium | heavy | medium | medium |
| Iron | small | heavy | high | dear |
| Beam | long and thin | light | low | cheap |
| Lead | small | very heavy | high | dearest |

A level lets you build at most four kinds, so the build bar stays one row.

## How levels are made

`rules/level_plan.gd` describes every level: its chapter, name, distance, wind, which blocks each side has, the rival's starting tower and the chapter's twist. Levels 7 to 100 are generated from a fixed seed, so the same plan always gives the same levels.

`tools/make_data.gd` then tunes each generated level. It plays 40 battles with `SiegeBot`, a scripted player with a fixed amount of aim error, and adjusts how well the rival aims until the win share is close to the target. If the rival is already aiming as well as it can and the level is still too easy, it fortifies the rival's keep a little at a time. Par is the turn count that 60% of the bot's wins come in under. The result goes to `data/balance.tres`.

```
godot --headless --path . -s res://tools/make_data.gd
```

That takes a long time on one core. To split it, run four parts at once, then apply what they found:

```
for k in 0 1 2 3; do godot --headless --path . -s res://tools/make_data.gd -- part $k 4 > /tmp/part$k.log & done; wait
godot --headless --path . -s res://tools/make_data.gd -- apply /tmp/part0.log /tmp/part1.log /tmp/part2.log /tmp/part3.log
```

`tests/unit/test_levels.gd` checks that every level is well formed and that the scripted player can win each one.

## Tuning result

Win share of the scripted player over 40 battles after tuning, against the target, with build-and-fire turns, sudden death from turn 8 and high hits (1.4.0). Levels 1 to 6 are the original levels and were not retuned. Across the levels the scripted player now takes 3.3 turns a battle on average, down from 6.0 before 1.4.0, and wins 72% of battles, up from 44%.

| Level | Name | Rival aim error | Fortified | Bot wins | Target | Par |
|---|---|---|---|---|---|---|
| 7 | Mill Pond | 9.90 | 1.00 | 82% | 85% | 5 |
| 8 | Old Bridge | 12.55 | 1.00 | 80% | 82% | 6 |
| 9 | Twin Hills | 10.50 | 1.00 | 80% | 78% | 5 |
| 10 | Gatehouse | 7.60 | 1.00 | 72% | 72% | 5 |
| 11 | Sawmill | 10.75 | 1.00 | 85% | 86% | 4 |
| 12 | Pine Gap | 12.35 | 1.00 | 82% | 85% | 5 |
| 13 | Log Ford | 13.95 | 1.00 | 82% | 83% | 4 |
| 14 | Bark Hollow | 10.60 | 1.00 | 82% | 82% | 5 |
| 15 | Cedar Rise | 12.65 | 1.00 | 80% | 81% | 4 |
| 16 | Fern Glade | 8.25 | 1.00 | 75% | 79% | 6 |
| 17 | Oak Stair | 9.75 | 1.00 | 80% | 78% | 5 |
| 18 | Timber Yard | 8.50 | 1.00 | 77% | 77% | 5 |
| 19 | Birch Crest | 9.55 | 1.00 | 77% | 75% | 4 |
| 20 | Lumber Keep | 7.60 | 1.00 | 67% | 70% | 4 |
| 21 | Forge Gate | 11.50 | 1.20 | 85% | 84% | 4 |
| 22 | Anvil Row | 11.60 | 1.25 | 82% | 82% | 4 |
| 23 | Rust Yard | 8.60 | 1.25 | 80% | 81% | 5 |
| 24 | Smelter | 17.10 | 1.30 | 80% | 80% | 6 |
| 25 | Bellows Hill | 8.90 | 1.35 | 77% | 78% | 5 |
| 26 | Slag Heap | 9.55 | 1.35 | 80% | 77% | 4 |
| 27 | Rivet Lane | 10.00 | 1.40 | 70% | 76% | 4 |
| 28 | Furnace Steps | 11.90 | 1.45 | 75% | 74% | 5 |
| 29 | Cinder Wall | 6.75 | 1.45 | 72% | 73% | 4 |
| 30 | Iron Citadel | 7.85 | 1.60 | 67% | 68% | 4 |
| 31 | Salt Marsh | 13.60 | 1.00 | 80% | 81% | 5 |
| 32 | Gull Point | 6.45 | 1.00 | 77% | 80% | 4 |
| 33 | Breakwater | 13.95 | 1.00 | 75% | 78% | 4 |
| 34 | Tidal Flats | 13.00 | 1.00 | 75% | 77% | 4 |
| 35 | Kite Bluff | 9.55 | 1.00 | 75% | 76% | 4 |
| 36 | Spray Rocks | 8.15 | 1.00 | 75% | 74% | 4 |
| 37 | Lighthouse | 13.95 | 1.00 | 70% | 73% | 4 |
| 38 | Squall Bay | 10.75 | 1.00 | 72% | 72% | 4 |
| 39 | Driftwood | 9.45 | 1.00 | 72% | 70% | 4 |
| 40 | Gale Fort | 8.70 | 1.00 | 65% | 65% | 4 |
| 41 | Far Meadow | 23.95 | 1.00 | 70% | 79% | 6 |
| 42 | Wide Ford | 23.95 | 1.00 | 70% | 77% | 4 |
| 43 | Goat Track | 12.55 | 1.00 | 80% | 76% | 6 |
| 44 | Long Shadow | 6.65 | 1.00 | 75% | 75% | 5 |
| 45 | Distant Bell | 12.75 | 1.00 | 72% | 73% | 7 |
| 46 | Reed Plain | 15.70 | 1.00 | 72% | 72% | 4 |
| 47 | Two Rivers | 11.25 | 1.00 | 70% | 71% | 5 |
| 48 | Echo Vale | 13.75 | 1.00 | 70% | 69% | 6 |
| 49 | Horizon Road | 11.60 | 1.00 | 70% | 68% | 4 |
| 50 | Valley Throne | 8.05 | 1.00 | 67% | 63% | 4 |
| 51 | Nest Ledge | 8.40 | 1.00 | 72% | 76% | 4 |
| 52 | Hawk Perch | 13.85 | 1.00 | 75% | 75% | 4 |
| 53 | Cliff Path | 9.45 | 1.00 | 75% | 73% | 4 |
| 54 | Talon Rock | 8.35 | 1.00 | 70% | 72% | 4 |
| 55 | Feather Pass | 4.85 | 1.20 | 72% | 71% | 4 |
| 56 | Sky Ledge | 20.30 | 1.00 | 67% | 69% | 4 |
| 57 | Falcon Spire | 9.00 | 1.00 | 67% | 68% | 4 |
| 58 | Wind Eyrie | 6.35 | 1.00 | 70% | 67% | 4 |
| 59 | Crag Top | 17.40 | 1.00 | 65% | 65% | 4 |
| 60 | Eagle Crown | 11.80 | 1.00 | 57% | 60% | 4 |
| 61 | Quarry Gate | 7.30 | 1.00 | 75% | 74% | 4 |
| 62 | Chalk Pit | 10.40 | 1.00 | 72% | 72% | 4 |
| 63 | Mason Yard | 8.35 | 1.00 | 72% | 71% | 4 |
| 64 | Gravel Run | 11.70 | 1.00 | 70% | 70% | 4 |
| 65 | Pick Hollow | 5.90 | 1.00 | 70% | 68% | 4 |
| 66 | Slate Steps | 7.60 | 1.00 | 65% | 67% | 4 |
| 67 | Lantern Shaft | 5.80 | 1.00 | 67% | 66% | 4 |
| 68 | Stone Saw | 7.00 | 1.00 | 62% | 64% | 4 |
| 69 | Sinkhole | 7.10 | 1.00 | 65% | 63% | 4 |
| 70 | Sapper's Den | 7.20 | 1.00 | 55% | 57% | 4 |
| 71 | Sand Gate | 7.30 | 1.00 | 70% | 71% | 4 |
| 72 | Sundial | 8.05 | 1.00 | 65% | 70% | 4 |
| 73 | Dune Road | 8.35 | 1.00 | 70% | 68% | 4 |
| 74 | Glass Flats | 10.40 | 1.00 | 67% | 67% | 4 |
| 75 | Last Light | 5.05 | 1.00 | 67% | 66% | 4 |
| 76 | Hour Tower | 5.40 | 1.00 | 62% | 64% | 4 |
| 77 | Quick March | 12.35 | 1.00 | 65% | 63% | 4 |
| 78 | Dusk Ridge | 8.35 | 1.00 | 60% | 62% | 4 |
| 79 | Clock Rock | 2.05 | 1.10 | 62% | 60% | 4 |
| 80 | Hourglass Keep | 5.80 | 1.00 | 55% | 55% | 4 |
| 81 | Dark Cloud | 9.55 | 1.00 | 70% | 69% | 4 |
| 82 | Rain Field | 9.55 | 1.20 | 67% | 67% | 4 |
| 83 | Hail Hill | 13.50 | 1.00 | 67% | 66% | 4 |
| 84 | Thunder Ford | 7.95 | 1.20 | 67% | 65% | 4 |
| 85 | Lightning Rod | 6.45 | 1.00 | 65% | 63% | 4 |
| 86 | Storm Front | 11.05 | 1.20 | 60% | 62% | 4 |
| 87 | Black Sky | 3.25 | 1.00 | 62% | 61% | 4 |
| 88 | Gale Tower | 9.25 | 1.20 | 57% | 59% | 4 |
| 89 | Tempest | 3.55 | 1.00 | 55% | 58% | 4 |
| 90 | Thunder Hold | 6.25 | 1.20 | 50% | 53% | 4 |
| 91 | Outer Wall | 11.70 | 1.10 | 65% | 66% | 4 |
| 92 | Moat Road | 7.60 | 1.15 | 60% | 65% | 4 |
| 93 | Drawbridge | 7.95 | 1.15 | 65% | 63% | 4 |
| 94 | Bailey | 9.65 | 1.20 | 60% | 62% | 4 |
| 95 | Barbican | 10.00 | 1.20 | 57% | 61% | 4 |
| 96 | Inner Ward | 10.10 | 1.25 | 55% | 59% | 4 |
| 97 | Great Hall | 6.45 | 1.30 | 57% | 58% | 4 |
| 98 | High Tower | 4.75 | 1.30 | 55% | 57% | 4 |
| 99 | King's Stair | 13.95 | 1.35 | 55% | 55% | 5 |
| 100 | The Last Keep | 7.00 | 1.45 | 52% | 50% | 5 |

## Boss twists

The last level of chapters 2 to 10 adds a twist on top of its tuning (`rules/siege_boss.gd`): a shield wall in chapters 2, 5 and 8, a keep that rebuilds a block every 3 rival turns in chapters 3, 6 and 9, and a barge that drifts the rival tower in chapters 4, 7 and 10. Levels are tuned without the twist. Played by the tuning bot with no upgrades, 16 battles per boss, the twists moved the win count by at most 2 either way, so they change how a boss plays more than how hard it is.
