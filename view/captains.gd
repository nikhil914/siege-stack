class_name Captains
extends RefCounted
## The Redthorn captain who holds the last keep of each chapter: a name, the crew art they wear,
## and a line for when the battle starts and when it is lost. Words are in Str.

## Crew art by chapter. The gunner keeps their post, so a captain is never Snag.
const ART: Array[String] = ["grudge", "shard", "cinder", "gale", "shard", "grudge", "cinder", "gale", "shard", "grudge"]
## How much taller than the crew a captain stands.
const SCALE: float = 1.3


## {name, art, hello, bye} for a boss level, or an empty Dictionary for any other.
static func of_level(level: int, per_chapter: int) -> Dictionary:
	if level % maxi(per_chapter, 1) != per_chapter - 1:
		return {}
	var c: int = level / per_chapter
	if c >= ART.size():
		return {}
	return {"name": Str.CAPTAINS[c][0], "hello": Str.CAPTAINS[c][1], "bye": Str.CAPTAINS[c][2], "art": ART[c]}
