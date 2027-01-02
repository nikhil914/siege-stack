# Siege Stack

Small offline Android artillery game in Godot 4. Build your tower block by block, fire at the rival's, and keep your crown up.

- Each turn you may place one block under your crown, then you fire one shot.
- A heavier tower hits harder, but every hit on it shoves it further. When the weight above a block slides past that block's edge, everything above falls, crown included.
- Wood is light and wide, iron is heavy and narrow, stone sits between. Later chapters add beam (very wide and light) and lead (narrow and very heavy).
- A shot that strikes high on a block shoves it further. From turn 8 it's sudden death: shots hit harder and the wind drops, so no battle drags on.
- 100 levels in ten chapters against a computer rival, with wind that shifts every turn. Each chapter brings one new twist: a new block, a fortified rival keep, strong coastal wind, long range, a rival that aims at your crown or at your base, or a turn limit. Stars for winning, finishing under par, and losing no blocks.
- From chapter 2 a crew member joins your cannon in each chapter with a power shot: Bruna's Boulder shoves hard, Ember's Firepot cracks the blocks around the one it hits, Wren's Kite rides the wind, and Tock's Splitter breaks into three at the top of its arc. Each power has one or two charges per battle; the rival gets each one a chapter later.
- Six more powers are the player's alone: Homing Missile (steers toward the crown on the way down), Drill (bores through one block), Airstrike (drops straight down from its peak), Ram Bolt (flat, weak, shoves three times as hard), Chain Shot (two balls side by side) and Repair Kit (mends your most battered block without using your shot). You bring 3 powers into a battle, picked in the Armory.
- Every battle pays Gold, a loss too. The Armory on the title screen spends it on five levels each for the Ball, every power shot, the cannon (longer aim guide, faster top speed) and the keep (tougher blocks and crown). Upgrades only help your side; the rival and the tuning bot fight without them (`rules/armory.gd`).
- Five tanks, bought once with Gold in the Armory: the Field Tank, the Mortar (wind pushes it less, fire powers hit harder), the Rail Tank (flat fast shots that shove hard), the Rocket Tank (brings 4 powers) and the Siege Tank (heavy shells, short range). Tanks only change your side (`rules/tank_kind.gd`).
- Reasons to come back, all offline and keyed to the phone's date: a daily siege that is the same for everyone on a date, with a twist, a result to share and a streak that forgives a missed day, three daily tasks, and chests at 10, 20 and 30 stars in each chapter (`rules/siege_daily.gd`). The last level of chapters 2 to 10 has a boss twist: a shield wall, a keep that rebuilds, or a tower on a drifting barge (`rules/siege_boss.gd`).
- Siege Run, an endless mode from level 10 on: every win offers one of three boons for the rest of the run, every round is harder, and one loss ends it (`rules/siege_run.gd`).
- Duel, two players on one phone: same tower, blocks and powers on both sides, short or long field, wind on or off, one round or best of three (`rules/siege_duel.gd`).
- Trophies: 8 crowns and 8 banners to wear and 20 achievements, all earned by playing and worked out from the save (`rules/trophies.gd`, drawn in `kit/regalia.gd`). They never change a battle.
- After three losses in a row on a level, a choice of two boosts for the next try (`rules/siege_help.gd`).
- Every sound is synthesised in code at start-up (`kit/sfx.gd`), so there are no audio files: wood knocks, stone thuds, iron rings, the crown chimes, the Firepot booms, and each crew member chatters at their own pitch.

## Layout

- `rules/` battle rules (RefCounted and Resource classes, no nodes): tower stacking and toppling, shots, the rival
- `view/` battle screen and canvas
- `kit/` shell, save, sound and UI helpers: `ui.gd` holds the colour, spacing and type tokens, `strings.gd` every player-facing string
- `art/` the crew, keep, chests and coin (SVG) and the painted tanks, shots and cannon (PNG), loaded and drawn by `view/sprites.gd` and `view/crew.gd`
- `native/app_update/` the Google Play in-app update bridge (Kotlin), added to the Play bundle by `addons/app_update/`
- `data/balance.tres` every tuning number and all 100 levels, written by `tools/make_data.gd` from `rules/level_plan.gd`
- `rules/siege_bot.gd` a scripted player used to tune levels and to check that each one can be won
- `tests/unit/` GUT tests
- `tools/sim_bot.gd` plays many seeded battles per level and prints win rates
- `tools/shot.gd` saves a screenshot of every screen (needs a display or `xvfb-run`; overwrites the local save)
- `docs/ui-redesign.md` the UI audit and design notes, `docs/levels.md` the chapters and difficulty curve, `docs/screenshots/` the current screens

## Development

Godot 4.6.3:

```sh
godot --headless --path . --import
godot --headless --path . -s addons/gut/gut_cmdln.gd -gdir=res://tests/unit -gexit
godot --headless --path . --quit-after 600
godot --headless --path . -s res://tools/make_data.gd    # after changing balance numbers or the level plan (takes several minutes)
godot --headless --path . -s res://tools/sim_bot.gd -- 60   # level balance report
xvfb-run -a godot --path . --rendering-driver opengl3 --resolution 1920x1080 -s res://tools/shot.gd -- /tmp/shots
```

## APK

Run the CI workflow by hand (Actions > CI > Run workflow) or push a `v*` tag. It exports a release APK, signs it with a test key and uploads it as the `siege-stack-apk` artifact. The test key lives in the Actions cache, so if the cache expires the next build will not install over an older one until that is uninstalled.

To publish a release, bump `config/version` in `project.godot` (and the version in `export_presets.cfg`), add notes in `docs/release-notes/v<version>.md`, then run Actions > Release > Run workflow with the tag, e.g. `v1.1.0`. It runs the tests, builds a debuggable APK signed with a debug key, creates the tag on main and publishes the GitHub release with the APK attached. If the `RELEASE_KEYSTORE_BASE64`, `RELEASE_KEYSTORE_PASSWORD` and `RELEASE_KEY_ALIAS` secrets are set, it builds a signed release APK instead, plus the Google Play bundle, and can send that to internal testing ([setup](docs/store/play-upload.md)).

Licences: [third_party/LICENSES.md](third_party/LICENSES.md).

## Google Play

The Play Store bundle, listing text, content answers, graphics and the release
checklist are in [docs/store/](docs/store/README.md). The bundle comes from the
**Android Play** preset (Gradle, AAB, target SDK 36) via `tools/build_release.sh`
or the Release workflow. Privacy policy: https://nikhil914.github.io/siege-stack/privacy/
