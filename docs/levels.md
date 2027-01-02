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

Win share of the scripted player over 40 battles after tuning, against the target, with shoves at 60% of their strength before 1.10.0. Levels 1 to 6 are the original levels and keep their aim and par. On levels 51 to 100 the scripted player now fires 5.1 shots a battle, up from 3.2, and 8% of battles end within two shots, down from 38%. Building every turn wins 75% of those battles against 57% for never building, so a taller tower is worth the time.

| Level | Name | Rival aim error | Fortified | Bot wins | Target | Par |
|---|---|---|---|---|---|---|
| 7 | Mill Pond | 12.25 | 1.00 | 82% | 85% | 8 |
| 8 | Old Bridge | 13.40 | 1.00 | 80% | 82% | 8 |
| 9 | Twin Hills | 10.60 | 1.00 | 80% | 78% | 6 |
| 10 | Gatehouse | 7.75 | 1.00 | 67% | 72% | 6 |
| 11 | Sawmill | 9.10 | 1.00 | 85% | 86% | 5 |
| 12 | Pine Gap | 14.20 | 1.00 | 85% | 85% | 7 |
| 13 | Log Ford | 10.40 | 1.00 | 82% | 83% | 6 |
| 14 | Bark Hollow | 9.25 | 1.00 | 82% | 82% | 7 |
| 15 | Cedar Rise | 9.45 | 1.00 | 82% | 81% | 5 |
| 16 | Fern Glade | 6.85 | 1.00 | 77% | 79% | 6 |
| 17 | Oak Stair | 9.65 | 1.00 | 77% | 78% | 7 |
| 18 | Timber Yard | 8.50 | 1.00 | 77% | 77% | 7 |
| 19 | Birch Crest | 9.15 | 1.00 | 77% | 75% | 6 |
| 20 | Lumber Keep | 7.10 | 1.00 | 65% | 70% | 6 |
| 21 | Forge Gate | 10.75 | 1.20 | 85% | 84% | 7 |
| 22 | Anvil Row | 10.85 | 1.25 | 82% | 82% | 6 |
| 23 | Rust Yard | 8.25 | 1.25 | 82% | 81% | 7 |
| 24 | Smelter | 10.65 | 1.30 | 80% | 80% | 6 |
| 25 | Bellows Hill | 7.40 | 1.35 | 75% | 78% | 7 |
| 26 | Slag Heap | 7.30 | 1.35 | 80% | 77% | 5 |
| 27 | Rivet Lane | 7.60 | 1.40 | 75% | 76% | 6 |
| 28 | Furnace Steps | 9.00 | 1.45 | 75% | 74% | 5 |
| 29 | Cinder Wall | 7.75 | 1.45 | 75% | 73% | 6 |
| 30 | Iron Citadel | 8.40 | 1.60 | 65% | 68% | 5 |
| 31 | Salt Marsh | 11.70 | 1.00 | 80% | 81% | 6 |
| 32 | Gull Point | 8.35 | 1.00 | 77% | 80% | 4 |
| 33 | Breakwater | 11.15 | 1.00 | 80% | 78% | 6 |
| 34 | Tidal Flats | 10.75 | 1.00 | 77% | 77% | 4 |
| 35 | Kite Bluff | 6.35 | 1.00 | 77% | 76% | 6 |
| 36 | Spray Rocks | 11.05 | 1.00 | 75% | 74% | 6 |
| 37 | Lighthouse | 12.85 | 1.00 | 72% | 73% | 5 |
| 38 | Squall Bay | 6.85 | 1.00 | 67% | 72% | 5 |
| 39 | Driftwood | 10.00 | 1.00 | 70% | 70% | 4 |
| 40 | Gale Fort | 6.90 | 1.00 | 62% | 65% | 6 |
| 41 | Far Meadow | 8.40 | 1.00 | 75% | 79% | 4 |
| 42 | Wide Ford | 12.00 | 1.00 | 75% | 77% | 5 |
| 43 | Goat Track | 8.40 | 1.00 | 75% | 76% | 7 |
| 44 | Long Shadow | 6.25 | 1.00 | 75% | 75% | 6 |
| 45 | Distant Bell | 9.55 | 1.00 | 75% | 73% | 7 |
| 46 | Reed Plain | 12.35 | 1.00 | 72% | 72% | 7 |
| 47 | Two Rivers | 7.50 | 1.00 | 72% | 71% | 8 |
| 48 | Echo Vale | 12.75 | 1.00 | 65% | 69% | 6 |
| 49 | Horizon Road | 10.75 | 1.00 | 67% | 68% | 7 |
| 50 | Valley Throne | 6.25 | 1.00 | 60% | 63% | 6 |
| 51 | Nest Ledge | 10.85 | 1.00 | 77% | 76% | 5 |
| 52 | Hawk Perch | 13.30 | 1.00 | 75% | 75% | 4 |
| 53 | Cliff Path | 10.30 | 1.00 | 72% | 73% | 5 |
| 54 | Talon Rock | 8.80 | 1.00 | 72% | 72% | 6 |
| 55 | Feather Pass | 11.05 | 1.00 | 70% | 71% | 4 |
| 56 | Sky Ledge | 8.70 | 1.00 | 75% | 69% | 5 |
| 57 | Falcon Spire | 7.50 | 1.00 | 70% | 68% | 4 |
| 58 | Wind Eyrie | 8.25 | 1.00 | 67% | 67% | 6 |
| 59 | Crag Top | 9.45 | 1.00 | 65% | 65% | 5 |
| 60 | Eagle Crown | 9.55 | 1.00 | 57% | 60% | 4 |
| 61 | Quarry Gate | 10.20 | 1.00 | 70% | 74% | 4 |
| 62 | Chalk Pit | 7.85 | 1.00 | 70% | 72% | 4 |
| 63 | Mason Yard | 8.70 | 1.00 | 70% | 71% | 6 |
| 64 | Gravel Run | 6.75 | 1.00 | 70% | 70% | 4 |
| 65 | Pick Hollow | 9.45 | 1.00 | 67% | 68% | 5 |
| 66 | Slate Steps | 9.00 | 1.00 | 65% | 67% | 4 |
| 67 | Lantern Shaft | 6.65 | 1.00 | 62% | 66% | 4 |
| 68 | Stone Saw | 7.50 | 1.00 | 65% | 64% | 4 |
| 69 | Sinkhole | 6.85 | 1.00 | 65% | 63% | 5 |
| 70 | Sapper's Den | 6.25 | 1.00 | 55% | 57% | 4 |
| 71 | Sand Gate | 7.10 | 1.00 | 67% | 71% | 5 |
| 72 | Sundial | 8.90 | 1.00 | 70% | 70% | 5 |
| 73 | Dune Road | 7.40 | 1.00 | 70% | 68% | 4 |
| 74 | Glass Flats | 7.60 | 1.00 | 67% | 67% | 5 |
| 75 | Last Light | 6.65 | 1.00 | 67% | 66% | 4 |
| 76 | Hour Tower | 6.10 | 1.00 | 65% | 64% | 5 |
| 77 | Quick March | 7.95 | 1.00 | 65% | 63% | 4 |
| 78 | Dusk Ridge | 12.35 | 1.00 | 62% | 62% | 4 |
| 79 | Clock Rock | 5.60 | 1.00 | 62% | 60% | 4 |
| 80 | Hourglass Keep | 7.50 | 1.00 | 50% | 55% | 4 |
| 81 | Dark Cloud | 7.20 | 1.00 | 70% | 69% | 5 |
| 82 | Rain Field | 7.10 | 1.20 | 65% | 67% | 4 |
| 83 | Hail Hill | 4.40 | 1.00 | 65% | 66% | 4 |
| 84 | Thunder Ford | 8.05 | 1.20 | 62% | 65% | 6 |
| 85 | Lightning Rod | 8.35 | 1.00 | 62% | 63% | 6 |
| 86 | Storm Front | 9.45 | 1.20 | 62% | 62% | 6 |
| 87 | Black Sky | 6.90 | 1.00 | 60% | 61% | 4 |
| 88 | Gale Tower | 11.40 | 1.20 | 57% | 59% | 7 |
| 89 | Tempest | 3.75 | 1.00 | 57% | 58% | 4 |
| 90 | Thunder Hold | 5.90 | 1.20 | 52% | 53% | 4 |
| 91 | Outer Wall | 10.20 | 1.10 | 70% | 66% | 4 |
| 92 | Moat Road | 11.90 | 1.15 | 62% | 65% | 6 |
| 93 | Drawbridge | 9.55 | 1.15 | 62% | 63% | 4 |
| 94 | Bailey | 9.85 | 1.20 | 60% | 62% | 5 |
| 95 | Barbican | 8.60 | 1.20 | 62% | 61% | 5 |
| 96 | Inner Ward | 7.50 | 1.25 | 57% | 59% | 6 |
| 97 | Great Hall | 11.05 | 1.30 | 57% | 58% | 4 |
| 98 | High Tower | 8.40 | 1.30 | 55% | 57% | 5 |
| 99 | King's Stair | 10.60 | 1.35 | 55% | 55% | 5 |
| 100 | The Last Keep | 8.60 | 1.45 | 50% | 50% | 6 |

## Boss twists

The last level of chapters 2 to 10 adds a twist on top of its tuning (`rules/siege_boss.gd`): a shield wall in chapters 2, 5 and 8, a keep that rebuilds a block every 3 rival turns in chapters 3, 6 and 9, and a barge that drifts the rival tower in chapters 4, 7 and 10. Levels are tuned without the twist. Played by the tuning bot with no upgrades, 16 battles per boss, the twists moved the win count by at most 2 either way, so they change how a boss plays more than how hard it is.

## Siege Run

A run climbs the campaign about seven levels a round from level 12, then stays among the last levels. On top of each level's own numbers the rival starts 30% sloppier and sharpens by 8% a round, its first blocks get 5% tougher a round and its shots hit 6% harder a round. A boon stacks three times at most, so the rival always outgrows the player in the end. The scripted player, picking boons at random over 150 runs, loses in these rounds:

| Player | Early (1 in 10) | Middle | Late (1 in 10) | Longest |
|---|---|---|---|---|
| No upgrades, usual aim | 2 | 6 | 10 | 16 |
| No upgrades, steadier aim | 4 | 8 | 14 | 18 |
| Every upgrade, usual aim | 4 | 9 | 14 | 16 |
| Every upgrade, very steady aim (60 runs) | 8 | 15 | 22 | 27 |
