# Levels

Siege Stack has 100 levels in ten chapters of ten. The first six levels are the original 1.0 levels, unchanged, so saved stars carry over and nothing needs migrating.

## Chapters

| # | Chapter | Levels | What is new |
|---|---------|--------|-------------|
| 1 | First Siege | 1 to 10 | Wood, Stone and Iron. The six original levels, then four more that close out the basics. |
| 2 | Timber Hills | 11 to 20 | The Beam: long, light and cheap. Two levels give you only Wood and Beam. |
| 3 | Iron Works | 21 to 30 | Fortified rival keeps: their first blocks take more damage and slide less when hit. |
| 4 | Gale Coast | 31 to 40 | Strong wind and gusts. |
| 5 | Long Valley | 41 to 50 | The Lead block: small and very heavy. Longer range between the towers. |
| 6 | Eagle Cliffs | 51 to 60 | The rival aims for your crown. |
| 7 | Deep Quarry | 61 to 70 | The rival aims for your base. |
| 8 | Hourglass Pass | 71 to 80 | Turn limits, tighter as the chapter goes on. |
| 9 | Thunder Plains | 81 to 90 | Everything so far mixed: gusts, rival focus and fortified keeps. |
| 10 | The Last Keep | 91 to 100 | The hardest mix, ending with the boss level The Last Keep. |

Each level shows a short note before your first move when it brings something new: a new block, only some blocks to build, a fortified rival, where the rival aims, or a turn limit.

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

Win share of the scripted player over 40 battles after tuning, against the target. Levels 1 to 6 are the original levels and were not retuned.

| Level | Name | Rival aim error | Fortified | Bot wins | Target | Par |
|---|---|---|---|---|---|---|
| 7 | Mill Pond | 6.75 | 1.00 | 57% | 56% | 10 |
| 8 | Old Bridge | 5.25 | 1.00 | 50% | 52% | 11 |
| 9 | Twin Hills | 4.00 | 1.00 | 52% | 48% | 7 |
| 10 | Gatehouse | 2.05 | 1.00 | 42% | 42% | 8 |
| 11 | Sawmill | 9.15 | 1.00 | 67% | 68% | 8 |
| 12 | Pine Gap | 10.40 | 1.00 | 67% | 66% | 12 |
| 13 | Log Ford | 8.40 | 1.00 | 62% | 64% | 8 |
| 14 | Bark Hollow | 6.55 | 1.00 | 65% | 63% | 12 |
| 15 | Cedar Rise | 6.45 | 1.00 | 60% | 61% | 7 |
| 16 | Fern Glade | 8.80 | 1.00 | 60% | 59% | 13 |
| 17 | Oak Stair | 5.50 | 1.00 | 52% | 57% | 9 |
| 18 | Timber Yard | 5.25 | 1.00 | 57% | 56% | 15 |
| 19 | Birch Crest | 7.00 | 1.00 | 52% | 54% | 7 |
| 20 | Lumber Keep | 4.95 | 1.00 | 45% | 48% | 11 |
| 21 | Forge Gate | 10.10 | 1.20 | 67% | 64% | 11 |
| 22 | Anvil Row | 6.35 | 1.25 | 60% | 62% | 10 |
| 23 | Rust Yard | 6.65 | 1.25 | 65% | 60% | 13 |
| 24 | Smelter | 12.85 | 1.30 | 57% | 59% | 11 |
| 25 | Bellows Hill | 5.80 | 1.35 | 60% | 57% | 13 |
| 26 | Slag Heap | 6.10 | 1.35 | 57% | 55% | 9 |
| 27 | Rivet Lane | 4.95 | 1.40 | 50% | 53% | 10 |
| 28 | Furnace Steps | 7.10 | 1.45 | 50% | 52% | 9 |
| 29 | Cinder Wall | 4.50 | 1.45 | 50% | 50% | 11 |
| 30 | Iron Citadel | 4.75 | 1.60 | 45% | 44% | 10 |
| 31 | Salt Marsh | 6.35 | 1.00 | 60% | 60% | 11 |
| 32 | Gull Point | 7.20 | 1.00 | 57% | 58% | 9 |
| 33 | Breakwater | 4.10 | 1.00 | 57% | 56% | 10 |
| 34 | Tidal Flats | 3.25 | 1.00 | 52% | 55% | 6 |
| 35 | Kite Bluff | 6.75 | 1.00 | 47% | 53% | 11 |
| 36 | Spray Rocks | 4.40 | 1.00 | 52% | 51% | 10 |
| 37 | Lighthouse | 5.50 | 1.00 | 50% | 49% | 7 |
| 38 | Squall Bay | 5.60 | 1.00 | 50% | 48% | 8 |
| 39 | Driftwood | 2.15 | 1.00 | 42% | 46% | 7 |
| 40 | Gale Fort | 3.55 | 1.00 | 40% | 40% | 10 |
| 41 | Far Meadow | 11.40 | 1.00 | 55% | 56% | 10 |
| 42 | Wide Ford | 8.05 | 1.00 | 55% | 54% | 7 |
| 43 | Goat Track | 8.15 | 1.00 | 50% | 52% | 10 |
| 44 | Long Shadow | 6.25 | 1.00 | 55% | 51% | 7 |
| 45 | Distant Bell | 9.25 | 1.00 | 47% | 49% | 8 |
| 46 | Reed Plain | 2.35 | 1.00 | 40% | 47% | 5 |
| 47 | Two Rivers | 4.85 | 1.00 | 50% | 45% | 8 |
| 48 | Echo Vale | 5.25 | 1.00 | 45% | 44% | 6 |
| 49 | Horizon Road | 3.15 | 1.00 | 40% | 42% | 5 |
| 50 | Valley Throne | 2.90 | 1.00 | 35% | 36% | 8 |
| 51 | Nest Ledge | 4.10 | 1.00 | 55% | 52% | 8 |
| 52 | Hawk Perch | 3.45 | 1.00 | 50% | 50% | 8 |
| 53 | Cliff Path | 4.50 | 1.00 | 47% | 48% | 8 |
| 54 | Talon Rock | 4.50 | 1.00 | 50% | 47% | 7 |
| 55 | Feather Pass | 2.15 | 1.10 | 45% | 45% | 4 |
| 56 | Sky Ledge | 3.75 | 1.00 | 45% | 43% | 7 |
| 57 | Falcon Spire | 2.80 | 1.10 | 45% | 41% | 7 |
| 58 | Wind Eyrie | 2.05 | 1.20 | 40% | 40% | 6 |
| 59 | Crag Top | 2.40 | 1.00 | 37% | 38% | 6 |
| 60 | Eagle Crown | 2.05 | 1.00 | 35% | 32% | 7 |
| 61 | Quarry Gate | 2.05 | 1.10 | 50% | 48% | 6 |
| 62 | Chalk Pit | 2.05 | 1.00 | 45% | 46% | 6 |
| 63 | Mason Yard | 2.70 | 1.00 | 42% | 44% | 9 |
| 64 | Gravel Run | 2.15 | 1.00 | 42% | 43% | 7 |
| 65 | Pick Hollow | 3.75 | 1.00 | 40% | 41% | 8 |
| 66 | Slate Steps | 3.25 | 1.00 | 42% | 39% | 7 |
| 67 | Lantern Shaft | 2.25 | 1.00 | 37% | 37% | 6 |
| 68 | Stone Saw | 4.85 | 1.00 | 37% | 36% | 7 |
| 69 | Sinkhole | 2.05 | 1.10 | 35% | 34% | 7 |
| 70 | Sapper's Den | 2.40 | 1.70 | 27% | 28% | 6 |
| 71 | Sand Gate | 2.35 | 1.00 | 45% | 44% | 7 |
| 72 | Sundial | 2.05 | 1.00 | 45% | 42% | 6 |
| 73 | Dune Road | 2.05 | 1.00 | 42% | 40% | 6 |
| 74 | Glass Flats | 2.50 | 1.00 | 40% | 39% | 6 |
| 75 | Last Light | 2.05 | 1.10 | 40% | 37% | 7 |
| 76 | Hour Tower | 2.35 | 1.00 | 35% | 35% | 8 |
| 77 | Quick March | 2.15 | 1.00 | 35% | 33% | 7 |
| 78 | Dusk Ridge | 2.50 | 1.40 | 30% | 32% | 5 |
| 79 | Clock Rock | 3.10 | 1.20 | 30% | 30% | 5 |
| 80 | Hourglass Keep | 2.15 | 1.50 | 25% | 24% | 6 |
| 81 | Dark Cloud | 2.35 | 1.00 | 37% | 40% | 6 |
| 82 | Rain Field | 4.65 | 1.20 | 37% | 38% | 8 |
| 83 | Hail Hill | 3.15 | 1.00 | 37% | 36% | 8 |
| 84 | Thunder Ford | 3.45 | 1.20 | 30% | 35% | 7 |
| 85 | Lightning Rod | 2.50 | 1.00 | 35% | 33% | 10 |
| 86 | Storm Front | 2.05 | 1.40 | 32% | 31% | 8 |
| 87 | Black Sky | 2.05 | 2.00 | 30% | 29% | 7 |
| 88 | Gale Tower | 2.70 | 1.20 | 27% | 28% | 8 |
| 89 | Tempest | 2.05 | 1.40 | 30% | 26% | 6 |
| 90 | Thunder Hold | 2.05 | 1.50 | 22% | 20% | 7 |
| 91 | Outer Wall | 2.40 | 1.10 | 35% | 36% | 6 |
| 92 | Moat Road | 2.05 | 1.15 | 32% | 34% | 7 |
| 93 | Drawbridge | 4.10 | 1.15 | 30% | 32% | 8 |
| 94 | Bailey | 2.90 | 1.20 | 30% | 31% | 7 |
| 95 | Barbican | 2.50 | 1.20 | 30% | 29% | 8 |
| 96 | Inner Ward | 2.05 | 1.25 | 27% | 27% | 8 |
| 97 | Great Hall | 2.05 | 1.30 | 27% | 25% | 5 |
| 98 | High Tower | 2.05 | 1.40 | 25% | 24% | 9 |
| 99 | King's Stair | 2.25 | 1.35 | 22% | 22% | 7 |
| 100 | The Last Keep | 2.50 | 1.85 | 15% | 16% | 8 |
