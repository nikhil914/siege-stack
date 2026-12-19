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

The rival and the scripted player use the same policy (`SiegeAI.pick_shot`): the Splitter on fields 18 or more apart, otherwise a Boulder, Firepot or Kite when its best hit clearly beats the Ball's.

## Difficulty curve

Every level has a target share of battles that a steady scripted player should win (`SiegeLevelPlan.target_win`). Inside a chapter the target falls from easy to hard, then the next chapter opens a bit easier so the new twist has room to be learned. Across chapters the opening target falls from about 68% to 36%, and the last level of each chapter is a little harder again.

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

Win share of the scripted player over 40 battles after tuning, against the target. Levels 1 to 6 are the original levels and were not retuned. Chapter 1 has no powers, so its levels came out exactly as before; chapters 2 to 10 were retuned with powers in play. Rival aim error is searched from 2 to 14 degrees, and up to 24 if the level is still too hard; fortifying goes up to 3. Level 89 stays 9 points easier than its target even at full fortification.

| Level | Name | Rival aim error | Fortified | Bot wins | Target | Par |
|---|---|---|---|---|---|---|
| 7 | Mill Pond | 6.75 | 1.00 | 57% | 56% | 10 |
| 8 | Old Bridge | 5.25 | 1.00 | 50% | 52% | 11 |
| 9 | Twin Hills | 4.00 | 1.00 | 52% | 48% | 7 |
| 10 | Gatehouse | 2.05 | 1.00 | 42% | 42% | 8 |
| 11 | Sawmill | 9.00 | 1.00 | 72% | 68% | 8 |
| 12 | Pine Gap | 9.55 | 1.00 | 67% | 66% | 10 |
| 13 | Log Ford | 9.15 | 1.00 | 65% | 64% | 7 |
| 14 | Bark Hollow | 7.20 | 1.00 | 62% | 63% | 10 |
| 15 | Cedar Rise | 6.45 | 1.00 | 60% | 61% | 5 |
| 16 | Fern Glade | 7.75 | 1.00 | 60% | 59% | 10 |
| 17 | Oak Stair | 4.60 | 1.00 | 57% | 57% | 7 |
| 18 | Timber Yard | 5.90 | 1.00 | 62% | 56% | 17 |
| 19 | Birch Crest | 6.85 | 1.00 | 50% | 54% | 8 |
| 20 | Lumber Keep | 5.70 | 1.00 | 45% | 48% | 10 |
| 21 | Forge Gate | 7.95 | 1.20 | 67% | 64% | 8 |
| 22 | Anvil Row | 6.10 | 1.25 | 65% | 62% | 10 |
| 23 | Rust Yard | 7.30 | 1.25 | 60% | 60% | 12 |
| 24 | Smelter | 8.25 | 1.30 | 57% | 59% | 8 |
| 25 | Bellows Hill | 5.05 | 1.35 | 55% | 57% | 10 |
| 26 | Slag Heap | 4.85 | 1.35 | 52% | 55% | 8 |
| 27 | Rivet Lane | 5.50 | 1.40 | 60% | 53% | 8 |
| 28 | Furnace Steps | 6.35 | 1.45 | 55% | 52% | 8 |
| 29 | Cinder Wall | 4.10 | 1.45 | 50% | 50% | 6 |
| 30 | Iron Citadel | 3.15 | 1.60 | 47% | 44% | 10 |
| 31 | Salt Marsh | 8.05 | 1.00 | 60% | 60% | 6 |
| 32 | Gull Point | 5.80 | 1.00 | 57% | 58% | 6 |
| 33 | Breakwater | 4.20 | 1.00 | 60% | 56% | 10 |
| 34 | Tidal Flats | 3.55 | 1.00 | 55% | 55% | 7 |
| 35 | Kite Bluff | 4.95 | 1.00 | 52% | 53% | 8 |
| 36 | Spray Rocks | 4.20 | 1.00 | 52% | 51% | 4 |
| 37 | Lighthouse | 6.45 | 1.00 | 50% | 49% | 5 |
| 38 | Squall Bay | 7.00 | 1.00 | 47% | 48% | 8 |
| 39 | Driftwood | 6.25 | 1.00 | 42% | 46% | 4 |
| 40 | Gale Fort | 4.40 | 1.00 | 37% | 40% | 8 |
| 41 | Far Meadow | 13.95 | 1.00 | 50% | 56% | 10 |
| 42 | Wide Ford | 20.05 | 1.00 | 52% | 54% | 6 |
| 43 | Goat Track | 7.95 | 1.00 | 52% | 52% | 9 |
| 44 | Long Shadow | 6.75 | 1.00 | 50% | 51% | 8 |
| 45 | Distant Bell | 8.90 | 1.00 | 47% | 49% | 9 |
| 46 | Reed Plain | 6.15 | 1.00 | 45% | 47% | 6 |
| 47 | Two Rivers | 5.05 | 1.00 | 50% | 45% | 8 |
| 48 | Echo Vale | 7.60 | 1.00 | 45% | 44% | 10 |
| 49 | Horizon Road | 2.60 | 1.00 | 40% | 42% | 4 |
| 50 | Valley Throne | 3.65 | 1.00 | 35% | 36% | 5 |
| 51 | Nest Ledge | 2.05 | 1.00 | 55% | 52% | 4 |
| 52 | Hawk Perch | 6.90 | 1.00 | 50% | 50% | 4 |
| 53 | Cliff Path | 7.65 | 1.00 | 47% | 48% | 4 |
| 54 | Talon Rock | 4.65 | 1.00 | 42% | 47% | 6 |
| 55 | Feather Pass | 2.05 | 1.20 | 45% | 45% | 4 |
| 56 | Sky Ledge | 7.95 | 1.00 | 45% | 43% | 5 |
| 57 | Falcon Spire | 2.05 | 1.10 | 45% | 41% | 4 |
| 58 | Wind Eyrie | 2.05 | 1.00 | 42% | 40% | 4 |
| 59 | Crag Top | 5.60 | 1.00 | 40% | 38% | 4 |
| 60 | Eagle Crown | 3.35 | 1.50 | 32% | 32% | 4 |
| 61 | Quarry Gate | 5.05 | 1.10 | 47% | 48% | 4 |
| 62 | Chalk Pit | 3.00 | 1.00 | 45% | 46% | 4 |
| 63 | Mason Yard | 5.35 | 1.00 | 42% | 44% | 7 |
| 64 | Gravel Run | 3.65 | 1.00 | 40% | 43% | 4 |
| 65 | Pick Hollow | 2.05 | 1.20 | 42% | 41% | 4 |
| 66 | Slate Steps | 3.55 | 1.00 | 40% | 39% | 4 |
| 67 | Lantern Shaft | 2.25 | 2.10 | 37% | 37% | 4 |
| 68 | Stone Saw | 2.05 | 1.40 | 37% | 36% | 4 |
| 69 | Sinkhole | 2.05 | 2.00 | 40% | 34% | 4 |
| 70 | Sapper's Den | 3.00 | 1.70 | 32% | 28% | 5 |
| 71 | Sand Gate | 3.55 | 1.00 | 47% | 44% | 5 |
| 72 | Sundial | 2.05 | 1.40 | 45% | 42% | 4 |
| 73 | Dune Road | 2.25 | 1.10 | 42% | 40% | 5 |
| 74 | Glass Flats | 2.25 | 1.00 | 37% | 39% | 4 |
| 75 | Last Light | 2.40 | 1.30 | 35% | 37% | 5 |
| 76 | Hour Tower | 3.55 | 1.50 | 35% | 35% | 5 |
| 77 | Quick March | 2.80 | 1.10 | 35% | 33% | 4 |
| 78 | Dusk Ridge | 2.05 | 1.00 | 32% | 32% | 4 |
| 79 | Clock Rock | 2.05 | 2.00 | 37% | 30% | 4 |
| 80 | Hourglass Keep | 2.05 | 1.50 | 25% | 24% | 4 |
| 81 | Dark Cloud | 2.05 | 1.80 | 42% | 40% | 5 |
| 82 | Rain Field | 2.35 | 1.50 | 40% | 38% | 4 |
| 83 | Hail Hill | 4.95 | 1.00 | 35% | 36% | 7 |
| 84 | Thunder Ford | 2.25 | 1.20 | 32% | 35% | 5 |
| 85 | Lightning Rod | 2.15 | 1.10 | 32% | 33% | 4 |
| 86 | Storm Front | 2.15 | 1.30 | 32% | 31% | 6 |
| 87 | Black Sky | 2.05 | 2.00 | 35% | 29% | 5 |
| 88 | Gale Tower | 3.90 | 1.20 | 27% | 28% | 5 |
| 89 | Tempest | 2.05 | 3.00 | 35% | 26% | 4 |
| 90 | Thunder Hold | 2.05 | 1.80 | 22% | 20% | 5 |
| 91 | Outer Wall | 2.05 | 1.30 | 37% | 36% | 4 |
| 92 | Moat Road | 4.95 | 1.15 | 30% | 34% | 9 |
| 93 | Drawbridge | 8.15 | 1.15 | 35% | 32% | 8 |
| 94 | Bailey | 3.90 | 1.20 | 30% | 31% | 4 |
| 95 | Barbican | 2.05 | 1.50 | 32% | 29% | 6 |
| 96 | Inner Ward | 2.05 | 1.85 | 27% | 27% | 6 |
| 97 | Great Hall | 5.05 | 2.10 | 22% | 25% | 5 |
| 98 | High Tower | 2.05 | 2.00 | 25% | 24% | 4 |
| 99 | King's Stair | 5.70 | 1.35 | 20% | 22% | 6 |
| 100 | The Last Keep | 2.40 | 1.65 | 12% | 16% | 10 |
