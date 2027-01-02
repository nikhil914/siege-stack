class_name SiegeGoal
extends RefCounted
## What a finished battle says next: one goal after a win, and how close a lost battle came.

enum { NONE, STAR, CHEST, UNLOCK, DAILY }

## A chest this many stars away or fewer is worth naming.
const CHEST_NEAR: int = 3
## A lost battle was close when the rival's crown had this many hits left at most, or its tower
## leaned this far toward falling.
const CROWN_HITS: int = 2
const LEAN: float = 0.7


## The first goal that applies.
static func pick(star_missing: bool, chest_needs: int, has_unlock: bool, daily_waits: bool) -> int:
	if star_missing:
		return STAR
	if chest_needs > 0 and chest_needs <= CHEST_NEAR:
		return CHEST
	if has_unlock:
		return UNLOCK
	return DAILY if daily_waits else NONE


## Stars still needed for the chapter's next chest, or 0 when all are open.
static func chest_needs(stars: int) -> int:
	for need: int in SiegeDaily.CHEST_STARS:
		if stars < need:
			return need - stars
	return 0


## Chest index the next one is, for its Gold.
static func next_chest(stars: int) -> int:
	return SiegeDaily.chests_earned(stars).size()


## Ball hits the rival's crown could still have taken, or 0 when the crown is gone or unhurt.
static func crown_hits_left(game: SiegeGame) -> int:
	var t: SiegeTower = game.towers[SiegeGame.RIVAL]
	if not t.has_crown() or t.blocks[-1].hp >= t.blocks[-1].full_hp():
		return 0
	return ceili(t.blocks[-1].hp / maxf(game.shot_damage(SiegeGame.PLAYER, ShotKind.BALL), 0.01))


## How far the rival's tower leans at the end, as a percent of falling.
static func lean_percent(game: SiegeGame) -> int:
	var t: SiegeTower = game.towers[SiegeGame.RIVAL]
	return mini(99, roundi(t.lean_ratio() * 100.0)) if t.has_crown() else 0
