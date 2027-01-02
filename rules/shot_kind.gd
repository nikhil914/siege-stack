class_name ShotKind
extends RefCounted
## The kinds of cannon shot and how each one flies and hits. The Ball is always there; each power
## unlocks in its own chapter. The first four powers come to the rival a chapter after the
## player; the later six are the player's alone. The player brings up to LOADOUT powers into a
## battle.

enum { BALL, BOULDER, FIREPOT, KITE, SPLITTER, HOMING, DRILL, AIRSTRIKE, RAM_BOLT, CHAIN, REPAIR }

const COUNT: int = 11
## Powers the player brings into one battle.
const LOADOUT: int = 3
## Kinds from this one on are the player's alone.
const PLAYER_ONLY: int = HOMING
## Chapter index (0 = chapter 1) in which each kind unlocks for the player.
const UNLOCK: Array[int] = [0, 1, 2, 3, 4, 1, 2, 3, 4, 5, 6]
## Chapter index by which every kind is open with its full charges.
const LAST_CHAPTER: int = 9
## Multipliers on the Ball's launch speed, gravity, wind, damage and push.
const SPEED: Array[float] = [1.0, 0.9, 1.0, 1.0, 1.0, 1.0, 1.0, 1.0, 1.25, 1.0, 1.0]
const GRAVITY: Array[float] = [1.0, 1.25, 1.0, 0.75, 1.0, 1.0, 1.0, 1.0, 0.6, 1.0, 1.0]
const WIND: Array[float] = [1.0, 0.7, 1.0, 2.5, 1.0, 0.5, 1.0, 1.0, 0.3, 1.0, 1.0]
const DAMAGE: Array[float] = [1.0, 0.8, 1.0, 0.9, 0.45, 0.9, 0.8, 1.1, 0.25, 0.6, 0.0]
const PUSH: Array[float] = [1.0, 1.8, 0.4, 1.3, 0.5, 1.0, 0.6, 0.3, 3.0, 0.7, 0.0]
## Share of the Firepot's damage that also hits the blocks just above and below.
const BLAST: float = 0.5
## The Splitter breaks into this many pieces at the top of its arc, fanned this many degrees apart.
const PIECES: int = 3
const SPREAD: float = 6.0
## The Chain Shot leaves the cannon as this many balls this many degrees apart.
const CHAIN_PIECES: int = 2
const CHAIN_SPREAD: float = 2.5
## How hard a falling Homing Missile steers toward the rival's crown, in units per second squared.
const HOMING_PULL: float = 7.0
## Speed a Drill keeps after boring through its first block.
const DRILL_KEEP: float = 0.8
## Crew member (index into Crew.PLAYER_IDS) whose face is on each kind's chip.
const CREW: Array[int] = [0, 1, 2, 3, 4, 3, 2, 4, 1, 0, 0]


## First chapter in which a side has this kind. The rival gets each of the first four powers one
## chapter later and never the player-only ones.
static func unlock_chapter(kind: int, side: int) -> int:
	if kind <= BALL:
		return 0
	if side == SiegeGame.RIVAL:
		return UNLOCK[kind] + 1 if kind < PLAYER_ONLY else 999
	return UNLOCK[kind]


## True for powers that change your own tower rather than fly.
static func is_kit(kind: int) -> bool:
	return kind == REPAIR


## Charges of each kind for a side in a chapter: 1 in the chapter it unlocks, 2 after that.
## The Ball is not counted. Empty when the side has no powers yet. Only the first four powers
## are counted, as the levels were tuned with them; loadout_charges covers the rest.
static func charges_for(side: int, chapter: int) -> PackedInt32Array:
	var out: PackedInt32Array = PackedInt32Array()
	out.resize(PLAYER_ONLY)
	out.fill(0)
	var any: bool = false
	for k: int in range(1, PLAYER_ONLY):
		var from: int = unlock_chapter(k, side)
		if chapter >= from:
			out[k] = 1 if chapter == from else 2
			any = true
	return out if any else PackedInt32Array()


## The player's charges in a chapter for the powers brought, every kind counted.
static func loadout_charges(chapter: int, brought: Array) -> PackedInt32Array:
	var out: PackedInt32Array = PackedInt32Array()
	out.resize(COUNT)
	out.fill(0)
	for k: Variant in brought:
		var kind: int = int(k)
		if kind <= BALL or kind >= COUNT:
			continue
		var from: int = unlock_chapter(kind, SiegeGame.PLAYER)
		if chapter >= from:
			out[kind] = 1 if chapter == from else 2
	return out


## Powers open to the player in a chapter, oldest first.
static func opened(chapter: int) -> Array[int]:
	var out: Array[int] = []
	for k: int in range(1, COUNT):
		if chapter >= unlock_chapter(k, SiegeGame.PLAYER):
			out.append(k)
	return out


## What the player brings: the saved pick where open, topped up with the newest open powers.
static func loadout(chapter: int, picked: Array, size: int = LOADOUT) -> Array[int]:
	var open: Array[int] = opened(chapter)
	var out: Array[int] = []
	for k: Variant in picked:
		var kind: int = int(k)
		if open.has(kind) and not out.has(kind) and out.size() < size:
			out.append(kind)
	var newest: Array[int] = open.duplicate()
	newest.sort_custom(func(a: int, b: int) -> bool: return UNLOCK[a] > UNLOCK[b] or (UNLOCK[a] == UNLOCK[b] and a > b))
	for k: int in newest:
		if out.size() >= size:
			break
		if not out.has(k):
			out.append(k)
	return out
