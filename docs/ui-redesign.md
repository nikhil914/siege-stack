# Siege Stack UI redesign

Filled-in copy of the puzzle-game UI template (Game Last Footstep, `docs/ui-prompt-generic-puzzle-game.md`), adapted for a turn-based artillery battle.

## Slots

| Slot | Value |
| --- | --- |
| GAME_NAME | Siege Stack |
| ONE_LINE_GAME_DESCRIPTION | Small offline battle game: each turn you add one block under your crown or fire one shot at the rival's tower |
| STACK | Godot 4.6, GDScript, GL Compatibility renderer, Android landscape. UI built in code from `kit/` |
| MONETIZATION | None. No ads, IAP, lives or timers |
| N (levels per world) | 1. Six levels, each with its own sky palette instead of chapters |
| HINT_RULE | No hint economy. A battle has no single solution to reveal, so the fail sheet gives one free tip matched to the reason you lost |
| Theme | A siege at dusk on rolling hills. Your side is blue with a square banner, the rival red with a forked banner. Mood references only: paper-craft board games, Monument Valley's calm palette, Alto's sky gradients |

## Constraints kept

- `rules/`, `data/balance.tres` and every existing test are untouched. New tests only.
- Art is drawn in code. Font is Fredoka (OFL). Sounds are synthesised in `kit/sfx.gd`.
- All player-facing text lives in `kit/strings.gd`.
- Docs-only changes do not run CI (`paths-ignore` already covers `docs/**`).

## Audit

| Id | Where | Problem | Fix |
| --- | --- | --- | --- |
| A1 | Title | Plain text and two buttons, no sense of the game. Play always goes to the level grid even mid-campaign | Drawn dusk scene with two towers. Continue jumps straight into the next unbeaten level, Levels and Settings below |
| A2 | Level grid | Locked levels show only "-": no name, no lock, no way to tell what unlocks them. Unlocked tiles show no name. Empty stars are dark on orange (low contrast). No "current" level | Level path map: nodes on a winding road, name under each node, lock icon on locked nodes, gentle pulse on the next level, star total out of 18 |
| A3 | Game top bar | A 132 px Back button plus a title row eat a sixth of the screen above an already text-heavy HUD | One HUD row: pause icon, your card, turn pill, wind, rival card. Level name moves into the pause sheet |
| A4 | Game hint | Two lines of instructions always on screen ("Drag back to aim…") | Teach by doing on level 1: animated hand shows the drag, then the block buttons pulse. One short line per step, gone once learned. Help lines in the pause sheet |
| A5 | Block buttons | Text-only "Wood / weight 1"; nothing shows that iron is narrow and wood is wide | Each button draws the block to scale with its texture. Blocks left shown on your card |
| A6 | Back in battle | Back (and Android back) leaves the battle at once with no confirm and no restart | Pause sheet: Resume, Restart, How to play, Levels. Android back opens it |
| A7 | Win sheet | Stars shown, but not what each star is for; long result sentence | Three rows with tick or cross: Win, Finish in par, Lose no blocks. Next is the primary button |
| A8 | Fail sheet | "Out of luck" plus one line. Doesn't show why or help next time; full black shade hides the field | Side sheet over a lighter shade so the fallen tower stays visible, a red ring marks where your crown fell, one tip matched to the reason, Retry first |
| A9 | Turn flow | Rival's turn is only a word changing colour; nothing during the half-second wait | Turn pill changes colour and pops between "Your turn" and "Rival is aiming"; a short sound marks your turn |
| A10 | Wind | Arrow plus "Wind 0.9", a number with no meaning to players | Arrow with 0 to 3 chevrons and a word (Calm, Light, Breezy, Strong); clouds on the field drift with the wind |
| A11 | Feedback | Same tap tone for firing and building; no haptic on fire, place or invalid; no topple or turn sound | Distinct synthesised sounds for fire, place, crack, topple, invalid, your turn, win, lose. Haptic tick on place, double tick on invalid, pattern on win |
| A12 | Effects | Particles uncapped; screen shake always on; no reduce-motion | Particles pooled and capped at 40. Reduce motion setting (defaults to the system setting) turns off shake, halves particles and freezes clouds |
| A13 | Colour reliance | Ghost block valid or not shown only by green or red outline; turn shown only by green or red text; blocks told apart only by colour | Ghost shows a tick or cross. Turn pill has text and side banner. Wood has grain lines, stone has brick joints, iron has rivets |
| A14 | Accessibility | Custom-drawn field, stars and wind have no screen-reader names; no keyboard control of the field | `accessibility_name` and descriptions on the field, stars, map nodes, wind and cards. Arrow keys aim or slide, Enter fires or places |
| A15 | Tokens | Colours hard-coded in `battle_canvas.gd` and `battle_view.gd`; one button style; strings scattered | Colour roles, spacing scale, radii and type scale in `kit/ui.gd`. Primary, secondary and icon buttons. Strings in `kit/strings.gd` |
| A16 | Settings | Only Sound and Vibration as text toggles ("Sound: On") | Rows with a drawn switch: Sound, Vibration, Reduce motion. Replay tutorial, Credits, version |
| A17 | Persistence | Stars saved, but not the last level, tutorial state or reduce motion. No migration path | Save v2 adds those keys with a migration from v1 and tests for unlock and continue rules |
| A18 | Touch targets | Block buttons 112 px tall (about 41 dp on a 360 dp tall phone) | All buttons at least 132 px (48 dp) |

## Phases

1. Audit, tokens, strings, icons, theme.
2. Level map, save v2, Continue, onboarding.
3. Battle HUD, block buttons, field art (banners, textures, clouds, sky per level), ghost and aim cues, keyboard input.
4. Win and fail sheets, pause sheet, fail tips.
5. Sound, haptics, particle cap, reduce motion.
6. Accessibility names, settings, credits.
7. Polish: screenshots (`tools/shot.gd`, saved in `docs/screenshots/`), version 1.1.0.

## Deferred

- Privacy policy row in Settings: there is no hosted Siege Stack policy page yet. Added once the page exists so the row is never a dead link.
- Light theme: the game is set at dusk and the field is always dark; a light variant adds little.
- Music and separate volume sliders: sound effects only for now, with one on or off switch.
- Daily battle, share text and review prompt: out of scope for six levels.
- Store listing graphics: none exist in the repo yet.
