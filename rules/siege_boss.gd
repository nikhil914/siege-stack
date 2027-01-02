class_name SiegeBoss
extends RefCounted
## The twist on the last level of each chapter. The first chapter's is a light one that only helps
## the player. After that no twist comes more than twice.

enum { NONE, WALL, REBUILD, BARGE, TWIN, SWAP, BANNER }

## Twist per chapter, by chapter index.
const BY_CHAPTER: Array[int] = [BANNER, WALL, REBUILD, BARGE, TWIN, SWAP, BARGE, WALL, REBUILD, TWIN]
## Twists a Siege Run takes in turn, one each boss round.
const RUN_ORDER: Array[int] = [WALL, REBUILD, BARGE, TWIN, SWAP]
## Shield wall: hit points, and how far it stands in front of the keep and above it.
const WALL_HP: float = 4.0
const WALL_GAP: float = 0.7
const WALL_WIDTH: float = 0.45
const WALL_RISE: float = 1.3
## The rebuilding keep adds a free block every this many rival turns, up to this many blocks.
const REBUILD_EVERY: int = 3
const REBUILD_CAP: int = 7
## The barge drifts this far after each rival turn, turning back at the limit.
const BARGE_STEP: float = 0.7
const BARGE_LIMIT: float = 1.4
## The decoy crown stands on a post in front of the keep and stops the shots that meet it.
const DECOY_HP: float = 3.0
const DECOY_GAP: float = 1.3
const DECOY_RISE: float = 1.0
const DECOY_SIZE: Vector2 = Vector2(0.9, 0.65)
## The rival swaps its bottom two blocks every this many of its turns.
const SWAP_EVERY: int = 3
## The war banner hangs in front of the keep. A shot through it flies on.
const BANNER_GAP: float = 1.5
const BANNER_RISE: float = 1.2
const BANNER_SIZE: Vector2 = Vector2(1.0, 0.8)


static func for_level(bal: SiegeBalance, level: int) -> int:
	var per: int = maxi(bal.levels_per_chapter, 1)
	if level % per != per - 1:
		return NONE
	var c: int = bal.chapter_of(level)
	return BY_CHAPTER[c] if c >= 0 and c < BY_CHAPTER.size() else NONE
