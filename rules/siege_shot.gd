class_name SiegeShot
extends RefCounted
## A planned cannon shot: the flight path and what it ends on. Planning changes nothing.

enum Hit { MISS, GROUND, KEEP, BLOCK, WALL }

var shooter: int = 0
var points: PackedVector2Array = PackedVector2Array()
var hit: Hit = Hit.MISS
## Index into the target tower's blocks when hit is BLOCK.
var index: int = -1
var end: Vector2 = Vector2.ZERO
var velocity: Vector2 = Vector2.ZERO
## ShotKind of the shot. A kind the shooter has no charge for flies as a Ball.
var kind: int = ShotKind.BALL
## True when the shot flew through the rival's war banner.
var banner: bool = false
## A Splitter's pieces, each flown from the top of the arc. Then `points` ends at the split, and
## hit, index and end copy the middle piece. Empty for every other shot.
var pieces: Array[SiegeShot] = []


## The shots that can hit something: the pieces of a split shot, or the shot itself.
func strikes() -> Array[SiegeShot]:
	if pieces.is_empty():
		return [self]
	return pieces
