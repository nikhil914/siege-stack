# Store listing text

Paste these into Play Console > Grow users > Store presence > Main store listing.

## App name (max 30)

Siege Stack: Tower Cannon

(25 characters. The launcher label on the phone stays "Siege Stack".)

## Short description (max 80)

Stack your tower, fire at theirs, keep your crown up. Offline, no ads.

## Full description (max 4000)

Stack your tower, fire at theirs, keep your crown up.

Siege Stack is a small turn-based artillery game. Each turn you may place one block under your crown, then you fire one shot at the rival's tower. A taller, heavier tower hits harder, but every hit shoves it further. When too much weight slides past a block's edge, everything above it falls, crown included.

HOW IT PLAYS
- Drag a block onto your tower: wood is light and wide, iron is heavy and narrow, stone sits between.
- Drag to aim, watch the wind, and fire.
- A shot that strikes high on a block shoves it further.
- Knock the rival's crown down before they knock down yours.

WHAT'S INSIDE
- 100 levels in 10 chapters, with new blocks, fortified keeps, coastal wind, long range, turn limits and rivals that aim for your crown or your base.
- Boss levels with a shield wall, a keep that rebuilds, or a tower on a drifting barge.
- A crew of five by your tower. Four of them bring power shots: Boulder, Firepot, Kite and Splitter.
- Six more powers of your own, from the Homing Missile and the Drill to the Airstrike and the Repair Kit.
- The Armory: spend the Gold you win on upgrades and tanks. There are five tanks, from the Field Tank you start with to the Siege Tank.
- A daily siege that is the same for everyone, with a new twist each day, a streak and a result to share. Three daily tasks and chapter chests.
- Siege Run: an endless mode where every win brings a boon and a harder rival.
- Three stars to earn on every level.

PLAY YOUR WAY
- No ads and no in-app purchases.
- Works offline. No account needed.
- Settings for sound, vibration, screen shake, reduced motion, crew speech and fine aim.

Build smart, aim high, and keep your crown up.

## What's new (max 500)

For the first release, in the release notes box of the test track and of production:

```
<en-US>
First release on Google Play.
- 100 levels in 10 chapters, with boss battles.
- Crew power shots, six more powers and five tanks.
- A daily siege, daily tasks and chapter chests.
- Works offline, no ads.
</en-US>
```

## Category and tags

- App or game: Game
- Category: Strategy
- Tags (up to 5): Strategy, Artillery, Tactics, Physics-based, Casual. Play has no "offline" or "single player" tag. The names come from a [published list of Play tags](https://www.apptweak.com/en/aso-blog/complete-list-of-available-google-play-store-tags), because the full list shows only in the console. Skip any you can't find there.

## Contact details

- Email: redbrickdev914@gmail.com (required, shown publicly)
- Website: https://nikhil914.github.io/ (the GitHub repo link would stop working if the repo is made private)
- Privacy policy URL: https://nikhil914.github.io/siege-stack/privacy/

## Graphics (in graphics/)

| Asset | File | Play spec |
| --- | --- | --- |
| App icon | icon-512.png | 512 x 512, 32-bit PNG |
| Feature graphic | feature-graphic.png | 1024 x 500, no alpha |
| Phone screenshots | screenshot-1 to 6 | 1920 x 1080, 16:9 landscape, no alpha (2 to 8 needed) |

Screenshot 1 shows the aim arc mid-battle; keep it first. The screenshots come from `tools/shot.gd` and match 1.9.2. The game plays only in landscape, so they are 1920 x 1080. They can be redrawn with:

```sh
godot --headless --path . --import
xvfb-run -a ~/godot/godot --path . --rendering-driver opengl3 --resolution 1920x1080 \
  -s res://tools/shot.gd -- /tmp/shots
```

`shot.gd` saves with an alpha channel, so convert the pictures to 24-bit PNG before uploading. It overwrites the local save with sample progress, so run it on a copy if you play on this machine.
