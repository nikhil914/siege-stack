class_name AimDrag
extends RefCounted
## One drag of the slingshot, from touch to lift. Turns finger positions into a steady pull: a roll
## of the finger as it lifts is ignored, holding still switches to fine steps, and bringing the
## finger back to where it started cancels. Times are in milliseconds.

## Lifting the finger this close to the start fires nothing.
const CANCEL_PX: float = 60.0
## The finger counts as settled when it moved no more than SETTLE_PX for SETTLE_MS before the last
## ROLL_MS. Then up to ROLL_PX of movement in those last moments is the lift, not aiming.
const ROLL_MS: int = 80
const ROLL_PX: float = 12.0
const SETTLE_MS: int = 120
const SETTLE_PX: float = 8.0
## Holding within HOLD_PX for HOLD_MS turns on fine aim, which takes this share of each movement.
const HOLD_MS: int = 350
const HOLD_PX: float = 10.0
const FINE_SHARE: float = 0.35
## A swing this far from where fine aim began goes back to full steps.
const FINE_LEAVE_PX: float = 180.0

var from: Vector2
## Where the pull ends. Trails the finger once fine aim has been on.
var to: Vector2
var fine: bool = false
## Whether the finger has been far enough out to aim.
var armed: bool = false

var _fine_on: bool
var _finger: Vector2
var _hold_at: Vector2
var _hold_since: int
var _fine_from: Vector2
## [time, finger, to] for each movement of the last moments.
var _trail: Array[Array] = []


func _init(at: Vector2, now: int, fine_on: bool = true) -> void:
	from = at
	to = at
	_fine_on = fine_on
	_finger = at
	_hold_at = at
	_hold_since = now
	_trail.append([now, at, at])


func move(at: Vector2, now: int) -> void:
	hold(now)
	to += (at - _finger) * (FINE_SHARE if fine else 1.0)
	_finger = at
	if at.distance_to(from) >= CANCEL_PX:
		armed = true
	if fine and at.distance_to(_fine_from) > FINE_LEAVE_PX:
		fine = false
		_hold_at = at
		_hold_since = now
	elif at.distance_to(_hold_at) > HOLD_PX:
		_hold_at = at
		_hold_since = now
	_trail.append([now, at, to])
	while _trail.size() > 1 and int(_trail[1][0]) <= now - ROLL_MS - SETTLE_MS:
		_trail.pop_front()


## Call every frame: a still finger sends no movement. True when fine aim turns on.
func hold(now: int) -> bool:
	if fine or not _fine_on or cancelling() or now - _hold_since < HOLD_MS:
		return false
	fine = true
	_fine_from = _finger
	return true


## Lifts the finger. Returns false when the drag was cancelled.
func lift(at: Vector2, now: int) -> bool:
	move(at, now)
	if cancelling():
		return false
	var rest: Array = _sample(now - ROLL_MS)
	if _spread(now - ROLL_MS - SETTLE_MS, now - ROLL_MS, rest[1]) <= SETTLE_PX \
			and _spread(now - ROLL_MS, now, rest[1]) < ROLL_PX:
		to = rest[2]
	return true


func cancelling() -> bool:
	return not armed or _finger.distance_to(from) < CANCEL_PX


func pull() -> Vector2:
	return from - to


## The last movement at or before `time`, or the oldest one kept.
func _sample(time: int) -> Array:
	var out: Array = _trail[0]
	for s: Array in _trail:
		if int(s[0]) > time:
			break
		out = s
	return out


## Furthest the finger was from `at` between two times.
func _spread(since: int, until: int, at: Vector2) -> float:
	var far: float = (_sample(since)[1] as Vector2).distance_to(at)
	for s: Array in _trail:
		if int(s[0]) > since and int(s[0]) <= until:
			far = maxf(far, (s[1] as Vector2).distance_to(at))
	return far
