class_name Crew
extends RefCounted
## The two crews. Bluecrest (the player) is built from circles and rounded squares; Redthorn (the
## rival) from triangles and forked hems, so the sides differ by shape as well as colour.
## Art lives in res://art/crew as SVG; this file picks who stands on the field and how they move.

enum Mood { IDLE, CHEER, DUCK, PANIC, SLUMP, WORRY }

const PLAYER_IDS: Array[String] = ["pip", "bruna", "ember", "wren", "tock"]
const RIVAL_IDS: Array[String] = ["snag", "grudge", "cinder", "gale", "shard"]
## Size of the SVG canvas, and where the feet sit in it.
const ART_SIZE: Vector2 = Vector2(300, 320)
const ART_FEET: Vector2 = Vector2(150, 300)
## Height of a crew member in world units (a keep is 1.0 tall).
const HEIGHT: float = 1.6
## Pitch of each crew member's chatter blips: big and old voices low, small and quick ones high.
const VOICES: Dictionary = {
	"pip": 1.25, "bruna": 0.8, "ember": 0.68, "wren": 1.4, "tock": 1.05,
	"snag": 1.15, "grudge": 0.62, "cinder": 0.85, "gale": 1.3, "shard": 0.98,
}
const SAY_TIME: float = 1.8

static var _textures: Dictionary = {}


static func voice(id: String) -> float:
	return float(VOICES.get(id, 1.0))


static func texture(id: String) -> Texture2D:
	if not _textures.has(id):
		_textures[id] = load("res://art/crew/%s.svg" % id)
	return _textures[id]


## The two crew members of a side for a level: the gunner first, then one more that changes
## with the chapter and level.
static func pick(side: int, level: int, per_chapter: int = 10) -> Array[String]:
	var ids: Array[String] = PLAYER_IDS if side == 0 else RIVAL_IDS
	var chapter: int = level / maxi(per_chapter, 1)
	var second: String = ids[1 + (chapter + level + side) % (ids.size() - 1)]
	return [ids[0], second]


## One crew member on the field.
class Member:
	extends RefCounted
	var id: String = ""
	var side: int = 0
	var captain: bool = false
	## World x of the feet.
	var x: float = 0.0
	var mood: Mood = Mood.IDLE
	## Seconds the mood still holds; below 0 it holds until changed.
	var hold: float = 0.0
	var t: float = 0.0
	var phase: float = 0.0
	var say: String = ""
	var say_t: float = -1.0

	func _init(member_id: String, member_side: int, at: float, seed: float) -> void:
		id = member_id
		side = member_side
		x = at
		phase = seed

	func set_mood(m: Mood, seconds: float = 0.6) -> void:
		mood = m
		hold = seconds
		t = 0.0

	func speak(text: String) -> void:
		say = text
		say_t = 0.0

	func step(delta: float) -> void:
		t += delta
		if hold > 0.0:
			hold -= delta
			if hold <= 0.0:
				mood = Mood.IDLE
				hold = 0.0
				t = 0.0
		if say_t >= 0.0:
			say_t += delta
			if say_t > SAY_TIME:
				say_t = -1.0
				say = ""

	## Offset (in crew heights, up is negative), scale and tilt for the current mood.
	## With still on, moods show as a fixed pose instead of moving.
	func pose(time: float, still: bool) -> Dictionary:
		var off: Vector2 = Vector2.ZERO
		var sc: Vector2 = Vector2.ONE
		var rot: float = 0.0
		var face: float = 1.0 if side == 0 else -1.0
		var k: float = time * TAU
		match mood:
			Mood.IDLE:
				if not still:
					sc.y = 1.0 + 0.025 * sin(time * 2.2 + phase)
					sc.x = 1.0 - 0.012 * sin(time * 2.2 + phase)
			Mood.WORRY:
				rot = -0.08 * face
				if not still:
					off.x = 0.02 * sin(k * 1.5 + phase)
			Mood.CHEER:
				if still:
					off.y = -0.08
				else:
					var hop: float = absf(sin(t * 9.0 + phase))
					off.y = -0.22 * hop
					sc = Vector2(1.0 - 0.06 * hop, 1.0 + 0.08 * hop)
					rot = 0.06 * sin(t * 9.0 + phase) * face
			Mood.DUCK:
				sc = Vector2(1.12, 0.78)
				if not still:
					off.x = 0.03 * sin(t * 40.0)
			Mood.PANIC:
				if still:
					rot = 0.15 * face
				else:
					off.x = 0.25 * sin(t * 6.0 + phase)
					off.y = -0.06 * absf(sin(t * 18.0))
					rot = 0.12 * sin(t * 18.0)
			Mood.SLUMP:
				sc = Vector2(1.05, 0.88)
				rot = 0.18 * face
				off.y = 0.02
		return {"off": off, "scale": sc, "rot": rot}
