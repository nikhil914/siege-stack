class_name SiegeBoss
extends RefCounted
## The twist on the last level of each chapter. The first chapter's boss has none, so the twist
## arrives once the player knows the basics.

enum { NONE, WALL, REBUILD, BARGE }

## Twist per chapter, by chapter index.
const BY_CHAPTER: Array[int] = [NONE, WALL, REBUILD, BARGE, WALL, REBUILD, BARGE, WALL, REBUILD, BARGE]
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


static func for_level(bal: SiegeBalance, level: int) -> int:
	var per: int = maxi(bal.levels_per_chapter, 1)
	if level % per != per - 1:
		return NONE
	var c: int = bal.chapter_of(level)
	return BY_CHAPTER[c] if c >= 0 and c < BY_CHAPTER.size() else NONE
