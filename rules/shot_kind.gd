class_name ShotKind
extends RefCounted
## The kinds of cannon shot and how each one flies and hits. The Ball is always there; each power
## unlocks in its own chapter, for the player first and for the rival one chapter later.

enum { BALL, BOULDER, FIREPOT, KITE, SPLITTER }

const COUNT: int = 5
## Chapter index (0 = chapter 1) in which each kind unlocks for the player.
const UNLOCK: Array[int] = [0, 1, 2, 3, 4]
## Multipliers on the Ball's launch speed, gravity, wind, damage and push.
const SPEED: Array[float] = [1.0, 0.9, 1.0, 1.0, 1.0]
const GRAVITY: Array[float] = [1.0, 1.25, 1.0, 0.75, 1.0]
const WIND: Array[float] = [1.0, 0.7, 1.0, 2.5, 1.0]
const DAMAGE: Array[float] = [1.0, 0.8, 1.0, 0.9, 0.45]
const PUSH: Array[float] = [1.0, 1.8, 0.4, 1.3, 0.5]
## Share of the Firepot's damage that also hits the blocks just above and below.
const BLAST: float = 0.5
## The Splitter breaks into this many pieces at the top of its arc, fanned this many degrees apart.
const PIECES: int = 3
const SPREAD: float = 6.0


## First chapter in which a side has this kind. The rival gets each power one chapter later.
static func unlock_chapter(kind: int, side: int) -> int:
	if kind <= BALL:
		return 0
	return UNLOCK[kind] + (1 if side == SiegeGame.RIVAL else 0)


## Charges of each kind for a side in a chapter: 1 in the chapter it unlocks, 2 after that.
## The Ball is not counted. Empty when the side has no powers yet.
static func charges_for(side: int, chapter: int) -> PackedInt32Array:
	var out: PackedInt32Array = PackedInt32Array()
	out.resize(COUNT)
	out.fill(0)
	var any: bool = false
	for k: int in range(1, COUNT):
		var from: int = unlock_chapter(k, side)
		if chapter >= from:
			out[k] = 1 if chapter == from else 2
			any = true
	return out if any else PackedInt32Array()
