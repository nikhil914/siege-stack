# Characters and look

How Siege Stack can go from flat shapes drawn in code to a characterful, juicy siege game, without losing what already works: offline play, 100 tuned levels, readable phone UI and the reduce motion setting.

As of 17 December 2026, on `main` at 1.2.0 (100 levels).

![Now and the proposed look](img/before-after.jpg)

## Recommendation

Build a **rich 2D look: hand-made vector characters and props, imported as textures and animated in code, with blocks still drawn in code but bevelled and textured, plus a proper juice layer**. Start with the juice layer, because it needs no new art, changes no rules and gives the biggest jump in feel.

- It keeps the current pipeline. Art stays in the repo as source (SVG for characters and props, GDScript for blocks), screenshots still come from `tools/shot.gd`, and the rules in `rules/` stay pure.
- It is cheap to ship. Characters and props add about 1 to 3 MB to the APK. The whole field stays well under the draw budget of a mid-range phone.
- It fits the existing style: Fredoka, dark panels, thick outlines, warm dusk palettes.
- Shot powers (one per crew member) are the only part that touches balance. They come last, behind their own PR, with every chapter retuned by the scripted bot.

Five phases, one PR each:

| Phase | What lands | Rules change? | Size |
| --- | --- | --- | --- |
| 1. Juice | Hit stop, trauma shake, punch zoom, slow motion when a crown falls, material debris, dust, lingering puff trail, squash and stretch, pop text | No | Code only |
| 2. Art pass | Bevelled, textured blocks; new keep, cannon and crown; three-layer parallax backdrop with chapter props | No | Code only |
| 3. Crews | Two crew members per side on the keep walls, with idle, aim, cheer, duck, panic and slump; rival told apart by shape; crews on the title, map and result sheets | No | About 1 MB of SVG-made textures |
| 4. Shot powers | Boulder, Firepot, Kite and Splitter, unlocked in chapters 2 to 5; rival and bot use them; every chapter from 2 retuned | Yes | Code and data |
| 5. Sound | Impact sounds per material, crew chatter blips, louder big moments | No | About 0.5 MB |

The question at the end of this document asks which option and phase to start with.

## What a richer look touches

| Area | Today | What changes |
| --- | --- | --- |
| `view/battle_canvas.gd` (751 lines) | Everything on the field is drawn each frame in `_draw()`. Effects live in plain arrays: `_parts` (capped at 40), `_flashes`, `_falls`, `_marks`, `_muzzle`. Shake is a random offset; toppling blocks rotate about a pivot and fade out; the ball has a 7-circle trail. | Home of phases 1 and 2. Split the drawing into layers (cached backdrop, towers, effects) and add an effects clock so hit stop and slow motion do not touch `Engine.time_scale`. |
| `view/block_art.gd` | Flat fill, top highlight, pattern lines (grain, brick, rivet, plank, hatch), outline. Also draws the block buttons. | Bevel, shade band, rounded corners, richer patterns, damage states. The buttons pick it up for free. |
| `kit/backdrop.gd` | 15 palettes, two hill bands and a sun, shared by title, map and battle. | Three parallax layers, chapter props (pines, forge chimneys, lighthouse, cliffs, sand dunes, storm clouds), grass tufts. |
| `kit/title_art.gd`, `kit/level_map.gd`, `kit/shell.gd` | Title art and map drawn in code; result sheets. | Crews greet on the title, stand by the current level on the map, cheer or slump on the win and fail sheets. |
| `kit/sfx.gd` | 12 synthesised tones (fire, crack, topple and so on). | Layered, pitch-varied impacts per material, crew blips. |
| `rules/siege_shot.gd`, `rules/siege_game.gd` | One kind of shot. `plan_shot` steps one ball; `resolve_shot` applies damage and push to one block. | Phase 4 only: a shot kind, per-kind flight and hit rules, a list of hits for the Splitter. |
| `rules/siege_tower.gd` | Toppling is rule-based: a section falls when the weight above slides past the edge below. There are no rigid bodies. | Nothing. Destruction stays visual so battles stay deterministic and the tuning holds. |
| `rules/siege_ai.gd`, `rules/siege_bot.gd` | Aim solver assumes the standard ball. | Phase 4: aim per shot kind, a simple policy for when to use a power. |
| `rules/siege_level.gd`, `rules/level_plan.gd`, `tools/make_data.gd`, `data/balance.tres` | Each generated level is tuned until the bot wins its target share. Levels 1 to 6 are the 1.0 originals. | Phase 4: power charges per level and side, then a retune of chapters 2 to 10. Chapter 1 stays as it is, so old saves and stars still line up. |
| `kit/save.gd`, settings | `reduce_motion` (defaults to the system setting) and haptics. | A shake strength setting (off, low, full) beside reduce motion. Defaults keep save v2 working. |
| `tests/unit/` | 68 tests, including battle view and levels. | New tests for the effects clock, caps, reduce motion and, in phase 4, every shot kind and every level still winnable. |
| `tools/shot.gd` | Screenshots under `xvfb-run` with OpenGL 3. | A way to freeze effects at a chosen moment, so PR screenshots show the hit, not the frame after it. |
| `export_presets.cfg` | Exports everything except `tests/`, `tools/` and `addons/`; armeabi-v7a and arm64. | New `art/` folder is exported; SVG sources are imported to textures, so there is no SVG cost at run time. |

## What comparable games do well

| Game | What it does well | What Siege Stack takes from it |
| --- | --- | --- |
| [Angry Birds](https://en.wikipedia.org/wiki/Jaakko_Iisalo) | The characters came first: a sketch of angry-browed birds attacking colour-coded structures, liked before the gameplay was settled. Up to three stars per stage. Flight is plain stepped projectile motion, and the [puff trail shows the arc](https://www.techradar.com/news/software/applications/the-physics-of-angry-birds-how-it-works-1067809); structures wobble the way people expect. | Lead with characters. Leave the last shot's puff trail on screen until the next one so players can correct their aim. Keep materials readable by colour and texture. |
| [Bad Piggies](https://en.wikipedia.org/wiki/Bad_Piggies) | Failure is part of the fun: [machines fall apart in funny ways](https://toucharcade.com/2012/09/27/bad-piggies-review-hide-your-eggs-the-pigs-are-coming-in-this-fantastic-physics-puzzler/), and the star goals are spelled out. | Make losing funny: crew panic and slump, a comic beat on the fail sheet. Siege Stack already states its star goals. |
| [Crush the Castle](https://en.wikipedia.org/wiki/Crush_the_Castle) | Projectile variety as progression: rocks and bombs, then Greek fire, ice grenades, electric eels and a tiny black hole in the sequel. Its flinging influenced Angry Birds. | New shot kinds are the natural thing to unlock across chapters. |
| [Siege Hero](https://www.appspy.com/review/5034/siege-hero) | Wood splinters convincingly; aiming to topple a tower one way or the other is the thrill; each civilisation has its own look. | Debris per material, toppling direction made obvious, a distinct look per chapter (already started with chapter palettes). |
| [Worms](https://www.gamesradar.com/annelid-antics-how-worms-made-an-art-of-refining-a-timeless-genre) | Tiny characters that are still expressive: they turn to face you, flip through the air. Absurd weapons, and comedy that comes from shots going wrong. | Crews react to every shot, near miss and fall. Short taunts in speech bubbles, no voice acting. |
| [Castle Crashers](https://en.wikipedia.org/wiki/Castle_Crashers) | Crisp, consistent hand-drawn art from one lead artist, with expressions that change when characters are hurt. Reviewers praised the art and the humour. | One consistent ink outline and shape language; faces that change on hits. |
| [Boom Beach](https://en.wikipedia.org/wiki/Boom_Beach) | Knocking out the headquarters brings the whole base down at once. | The crown fall is the big moment: slow motion, a camera push and a cheer, every time. |

Game feel references:

- Hit stop: freeze the action for about 0.08 s on impact. Doing it with `Engine.time_scale` has traps: timers and tweens slow too, overlapping hits restore it early, and a freed node can leave the game stuck in slow motion ([write-up](https://uhiyama-lab.com/en/notes/godot/hit-feedback-hitstop/)). Siege Stack already animates the field from one `_process`, so a local effects clock avoids all of this.
- Accessibility: let players turn off or scale down camera shake and repeated camera motion ([Xbox Accessibility Guideline 117](https://learn.microsoft.com/en-us/gaming/accessibility/xbox-accessibility-guidelines/117)). Keep large flashes under three a second and avoid saturated red flashes ([Guideline 118](https://learn.microsoft.com/en-ie/gaming/accessibility/xbox-accessibility-guidelines/118)).

## Crews

![The two crews and their shots](img/crews.jpg)

Every side has a crew. Each crew member brings one shot kind, so the roster and the shot list are the same thing to learn. They are original designs: small, big-headed siege folk with thick ink outlines.

**Told apart by shape, not only colour.** The player's Bluecrest crew is built from circles and rounded squares, with flat caps and square pennants. The rival's Redthorn crew is built from triangles: pointed hoods, spiky helmets and forked hems, matching the forked rival banner. Blue and red are the second cue, and facing direction (left side faces right) is the third.

### Bluecrest (player)

| Who | Personality | Shot | Power | Unlocks |
| --- | --- | --- | --- | --- |
| Pip, apprentice gunner | Small, round, eager; hugs the cannonball | Ball | The standard shot, unlimited | Chapter 1 |
| Bruna, mason | Wide, square, unshakeable; hammer on her shoulder | Boulder | Heavy: shoves about 1.8 times as far, drops faster, a little less damage | Chapter 2, Timber Hills |
| Ember, fireworks master | Old, round, huge beard, loves loud things | Firepot | Blast: full damage to the block hit and half to the blocks above and below; small shove | Chapter 3, Iron Works |
| Wren, kite flyer | Lanky and dreamy; long scarf always blowing | Kite | Rides the wind: 2.5 times the wind, floats (less gravity), less damage | Chapter 4, Gale Coast |
| Tock, clockmaker | Tall and fussy; one goggle lens | Splitter | Splits into three at the top of its arc; each piece does under half damage | Chapter 5, Long Valley |

Each unlock matches the chapter's idea: the Boulder shoves light timber, the Firepot cracks fortified keeps, the Kite turns the coast's gales into an ally, and the Splitter forgives aim over the valley's long range.

### Redthorn (rival)

| Who | Mirrors | Look |
| --- | --- | --- |
| Snag | Ball | Skinny, smug, pointed hood with a forked pennant |
| Grudge | Boulder | Wide triangle cloak, spiked helmet and shoulders |
| Cinder | Firepot | Squat, soot mask, a lit fuse on the hat |
| Gale | Kite | Tall witch hat, forked scarf, red kite |
| Shard | Splitter | Crooked hat, one magnifying lens |

The rival gets a power one chapter after the player does, with one charge, so the player always learns it first.

### What crews do

- Two stand on each keep wall, below the tower, so they never hide blocks or the aim guide. The one whose shot is loaded stands by the cannon side.
- States: idle (bob, blink), aim (look at the target), fire (recoil, cheer), hit (duck, wobble), near miss (relief), tower leaning (worried glances), crown falls (panic run or cheer), win (jump), lose (comic slump).
- Short speech bubbles at most once per turn ("Steady...", "Too short!", "Mind the wind!"), in `kit/strings.gd`, at `Ui.FONT_SMALL`, with a setting to turn them off.

### Power rules and charges

- The Ball is always there. A power has 1 charge per battle when it unlocks, 2 from the chapter after. Charges refill every battle. There is no shop, currency or timer.
- The bar under the field gets a row of shot chips next to the block buttons (see the mock-up). A chip shows the crew member's face, the shot and its charges; a locked one says which chapter brings it.
- Working numbers to start tuning from:

| Shot | Speed | Gravity | Wind | Damage | Push | Extra |
| --- | --- | --- | --- | --- | --- | --- |
| Ball | 1.0 | 1.0 | 1.0 | 1.0 | 1.0 | none |
| Boulder | 0.9 | 1.25 | 0.7 | 0.8 | 1.8 | none |
| Firepot | 1.0 | 1.0 | 1.0 | 1.0 | 0.4 | Half damage to the blocks above and below |
| Kite | 1.0 | 0.75 | 2.5 | 0.7 | 0.8 | none |
| Splitter | 1.0 | 1.0 | 1.0 | 0.45 each | 0.5 each | Three pieces at plus or minus 6 degrees from the top of the arc |

### Balance risks against the 100 levels

- Every generated level was tuned so the bot wins a target share of battles (within 7 points, mean 1.8). Powers make the player stronger, so chapters 2 to 10 must be retuned with the bot using powers. That is the main cost of phase 4. `make_data.gd` already splits the work into parts.
- The bot needs a power policy (for example: Boulder when the target is leaning, Firepot on fortified blocks, Kite in strong wind, Splitter on long shots). Without it, tuning would ignore the powers and levels would get easy.
- Par turns shift down; the third star ("lose no blocks") gets easier with the Firepot. Par is recomputed by the same tuning pass.
- The Splitter can make several hits and several topples in one turn. `SiegeGame.Outcome` needs a list of hits, and the AI solver needs care. If it proves too swingy it can drop to two pieces.
- The Kite with strong gusts can be unpredictable. The aim guide must draw the Kite's real path, so the player sees what the wind will do.
- Chapter 1 stays as it is, so the original six levels and saved stars do not move.
- Fallback with no balance risk: crews stay cosmetic and every crew member fires the plain Ball.

## Look and art direction

![Battle mock-up](img/battle-mockup.jpg)

The mock-up shows the target: the Boulder has just hit the rival's tower, the upper blocks and crown tip over, debris flies and the camera has pushed in.

- **Ink outline.** 5 to 6 px dark ink (#1b1e2b) on every object at 1080p, as in the mock-up. It holds everything together and reads well on small screens.
- **Shapes.** Chunky, slightly rounded. Blocks keep their real proportions (rules decide sizes), but get rounded corners, a light top bevel and a darker lower band.
- **Materials.** Wood: warm orange, curved grain, a knot. Stone: cool grey bricks. Iron: dark slate, rivets and a strap. Beam: pale planks with pegs. Lead: purple-grey with cross hatching. Each keeps its pattern so colour is never the only cue.
- **Damage.** Cracks grow in two steps before a block breaks; a fortified block shows iron bands.
- **Palette.** Keep the 15 chapter palettes; add a third, nearer hill layer and silhouette props per chapter. Sky gradients get warmer near the sun.
- **Effects.** Soft, round puffs for smoke and dust; angular chunks for debris; one gold star burst for big hits. No lens flares or bloom.
- **Type.** Fredoka for everything, including pop text ("Shove!", "Crack!", "Down!").

### Juice beats

| Moment | Effect | Reduce motion |
| --- | --- | --- |
| Fire | Cannon recoils and squashes; muzzle puff; the crew member cheers | Puff only |
| Flight | Puff trail that stays until the next shot; the shot spins (Boulder) or flutters (Kite) | Trail kept, no spin |
| Hit a block | 0.06 s hit stop; star burst; chunks of the block's material; small shake; pop text | No stop, no shake, half the chunks |
| Block breaks | 0.1 s hit stop; more chunks; bigger shake | No stop, no shake |
| Section topples | Falls with spin and lands with a dust cloud; blocks bounce once then fade | Fade only |
| Crown falls | 0.5 s slow motion at 35 percent speed; camera pushes in 6 percent; crews react | No slow motion, no push |
| Win or lose | Crew cheer or slump; confetti on win | Static pose, no confetti |

## Technical options

| Option | Look | Effort | APK size | Mid-range Android | Fit |
| --- | --- | --- | --- | --- | --- |
| **A. Rich 2D: vector-made sprites, code rig, code-drawn blocks, juice** (recommended) | Clean cartoon, characterful | Medium: 5 PRs | +1 to 3 MB | 60 fps expected: a few dozen sprites and up to about 120 particles | Builds on what exists; art stays as source in the repo |
| B. Pseudo-3D in code only (bevels, gradients, faked depth, all drawn in `_draw()`) | Nicer shapes, but characters stay stiff | Small to medium | +0 | Easy | Good for blocks (used inside A); weak for characters |
| C. 2.5D pre-rendered (model in Blender, render sprite sheets) | Rich, lit | Large; needs a 3D pipeline and frames for every angle a block can tip | +5 to 15 MB | Fine, but heavy texture memory | Toppling at any angle looks off without many frames |
| D. Hybrid 3D (3D towers and keeps, 2D UI) | Depth and lighting | Very large; rewrites the view | +3 to 10 MB | Heavier on battery and heat in the Compatibility renderer | Moves away from the flat style; toppling still faked |
| E. Off-the-shelf CC0 packs, for example [Kenney Physics Assets](https://kenney.nl/assets/physics-assets) (215 sprites, CC0) | Polished but generic, used by many games | Small | +2 MB | Easy | Style clash with the current UI; fine for reference |

Why A:

- Characters need hand-made shapes to have charm; code-drawn polygons (B) get stiff quickly. SVG is text, diffs well, is made the same way as the mock-ups here, and Godot imports it to a texture at build time, so there is no run-time cost.
- Blocks stay code-drawn because their sizes come from the rules and toppling rotates them freely. Bevels and textures in code keep them sharp at any size.
- The animation is code tweens on a few parts (body, head, arms, hat), so no skeleton tool or paid runtime is needed. Godot's [2D skeletons](https://docs.godotengine.org/en/stable/tutorials/animation/2d_skeletons.html) stay an option if crews later need bending limbs.

### Size, speed and 60 fps

- A Godot 4 Android APK starts around 35 MB with the standard templates ([forum report](https://forum.godotengine.org/t/game-size-too-big-compared-to-apk/39416)). Option A adds a few percent.
- Target devices: Adreno 610 or Mali-G57 MP2 class phones. Budgets: no full-screen translucent layers except the short punch vignette; particles capped (about 120, halved with reduce motion); static backdrop cached into one texture per level instead of redrawn each frame.
- Particles: Godot's `CPUParticles2D` avoids the shader compile hitch that GPU particles can cause on first use in the Compatibility renderer ([forum thread](https://forum.godotengine.org/t/handling-particle-shader-compilation-lag-in-godot-4-web-compatibility-renderer/36170)). Debris needs spin and one bounce, so it stays in the existing hand-rolled list.
- Effects clock: the canvas multiplies its own `delta` by an effects scale for hit stop and slow motion. UI tweens and timers keep real time.
- Measure on a real phone once per phase with Godot's frame time monitor; the CI runner cannot measure GPU time.

### Assets and licences

- Characters, props and blocks are original, made for this game and kept as source in the repo (`art/`).
- Third-party art or sound only if the licence allows commercial use: CC0 first (Kenney packs are [CC0, no attribution needed](https://kenney.nl/support)), CC-BY with a credit line in `third_party/LICENSES.md` if needed. No CC-BY-SA, no non-commercial, no "free for personal use".
- Fonts stay Fredoka (OFL).
- No network, ads, accounts or tracking are added by any phase.

### Accessibility

- Reduce motion turns off shake, punch zoom, slow motion, hit stop, crew bobbing and confetti; halves particles. Tested in unit tests.
- A shake strength setting (off, low, full), defaulting to full, or off when reduce motion is on.
- No full-screen white flash; impact flashes are small and at most a few per shot.
- Crews and rival told apart by shape; powers by projectile shape (round ball, rough boulder, pot with fuse, kite, capsule).
- Speech bubbles use `Ui.FONT_SMALL` (32 px at 1080p) or larger and can be turned off.

### Headless screenshots

The headless dummy renderer draws nothing, so screenshots keep using `xvfb-run` with OpenGL 3, as `tools/shot.gd` does now. Each phase adds shots for its new moments, with a debug hook that freezes the effects clock at a set time after a hit so the picture shows the burst.

## Phased plan

1. **Juice** (code only, no rules). Effects clock with hit stop and slow motion; trauma-style shake with falloff; punch zoom; material debris with spin, one bounce and fade; dust on landings; lingering puff trail; cannon recoil and block drop squash; pop text; shake strength setting. Tests for caps, reduce motion and the clock returning to 1. New screenshots.
2. **Art pass** (code only). New `BlockArt` with bevels, shade bands, richer patterns and two crack stages; keep, cannon and crown redesign; three-layer parallax backdrop with props per chapter; cached backdrop. Block buttons update with it.
3. **Crews** (cosmetic). `art/crew/*.svg` parts and a small `CrewMember` node with code-driven states; two per side on the keep walls; speech bubbles; crews on the title, level map and result sheets.
4. **Shot powers** (gameplay). `SiegeShot.kind`; per-kind flight and hit rules; charges in `SiegeLevel`; shot chips in the HUD; AI and bot power policy; unlock notes; retune chapters 2 to 10; tests for every kind and every level. Version 1.3.0.
5. **Sound**. Impact sounds per material, crew blips by pitch, bigger topple and crown sounds. Either richer synthesis in `kit/sfx.gd` or CC0 samples.

Each PR runs the tests, adds screenshots under `docs/screenshots/`, uses ubuntu runners only and waits for review before merging.

## Risks

| Risk | Mitigation |
| --- | --- |
| Shot powers break the difficulty curve | Charges, a bot power policy, retune of chapters 2 to 10, test that every level is still winnable and within 7 points of target |
| Effects clutter the field and hide the aim guide | Crews on the keep walls below the tower; effects behind the aim guide; caps |
| Slow phones drop frames | Particle cap, cached backdrop, no full-screen layers, check on a phone each phase |
| Hit stop or slow motion gets stuck | Local effects clock, never `Engine.time_scale`; test that it returns to 1 |
| Motion sickness or flashes | Reduce motion, shake setting, small flashes, no saturated red flashes |
| Look drifts toward other games | Own shape language (round versus pointed), no birds, pigs or slingshots; characters are people with tools |
| Existing tests depend on drawing internals | Update `test_battle_view` alongside each phase |
| APK grows | SVG imported at 1080p scale only; check APK size in each PR |

## Decision needed

Which option and which phase should go first? The recommendation is option A, starting with phase 1 (juice), then 2 and 3, with phase 4 (shot powers) only after the look is settled. If shot powers should stay out for now, phases 1, 2, 3 and 5 change no rules.
