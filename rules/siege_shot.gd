class_name SiegeShot
extends RefCounted
## A planned cannon shot: the flight path and what it ends on. Planning changes nothing.

enum Hit { MISS, GROUND, KEEP, BLOCK }

var shooter: int = 0
var points: PackedVector2Array = PackedVector2Array()
var hit: Hit = Hit.MISS
## Index into the target tower's blocks when hit is BLOCK.
var index: int = -1
var end: Vector2 = Vector2.ZERO
var velocity: Vector2 = Vector2.ZERO
