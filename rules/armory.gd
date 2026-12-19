class_name Armory
extends RefCounted
## Upgrades bought with Gold, which every battle pays. They only ever help the player's side:
## the rival and the tuning bot fight with none, so upgrading makes a hard level easier.
##
## Shots (the Ball and each power): +10% damage and +6% push a level, and powers gain a charge
## at levels 3 and 5. Cannon: the aim guide shows 20% more of the arc a level, and the top
## launch speed rises 3% a level. Keep: your blocks get 10% more hit points a level and the
## crown half a point more.

const MAX_LEVEL: int = 5
const CANNON: String = "cannon"
const KEEP: String = "keep"
## Shot items are named after their ShotKind index.
const SHOT_IDS: Array[String] = ["ball", "boulder", "firepot", "kite", "splitter", "homing", "drill",
		"airstrike", "rambolt", "chain", "repair"]

## Gold a battle pays.
const PAY_FIRST: int = 60
const PAY_STAR: int = 20
const PAY_REPLAY: int = 20
const PAY_NEW_STAR: int = 10
const PAY_LOSS: int = 10


static func shot_id(kind: int) -> String:
	return SHOT_IDS[kind]


## Every item in Armory order: the Ball, the powers, then cannon and keep.
static func items() -> Array[String]:
	var out: Array[String] = []
	out.append_array(SHOT_IDS)
	out.append(CANNON)
	out.append(KEEP)
	return out


## True when the item is open with this many chapters reached (0 = chapter 1).
static func is_open(id: String, chapter: int) -> bool:
	var kind: int = SHOT_IDS.find(id)
	if kind <= 0:
		return true
	return chapter >= ShotKind.unlock_chapter(kind, SiegeGame.PLAYER)


## Gold to go from level to level + 1, or 0 at the top.
static func cost(level: int) -> int:
	if level >= MAX_LEVEL:
		return 0
	return roundi(80.0 * pow(1.6, level - 1))


static func pay(won: bool, first_clear: bool, stars: int, new_stars: int) -> int:
	if not won:
		return PAY_LOSS
	if first_clear:
		return PAY_FIRST + PAY_STAR * stars
	return PAY_REPLAY + PAY_NEW_STAR * new_stars


static func damage_mult(level: int) -> float:
	return 1.0 + 0.1 * float(level - 1)


static func push_mult(level: int) -> float:
	return 1.0 + 0.06 * float(level - 1)


## Charges a power shot gains at this level.
static func extra_charges(level: int) -> int:
	return (1 if level >= 3 else 0) + (1 if level >= 5 else 0)


static func guide_mult(level: int) -> float:
	return 1.0 + 0.2 * float(level - 1)


static func speed_mult(level: int) -> float:
	return 1.0 + 0.03 * float(level - 1)


static func block_hp_mult(level: int) -> float:
	return 1.0 + 0.1 * float(level - 1)


static func crown_hp_bonus(level: int) -> float:
	return 0.5 * float(level - 1)
