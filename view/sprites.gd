class_name Sprites
extends RefCounted
## Painted sprites in res://art: the tanks, the shots and the shop icons. Shots and tanks face
## right. All of them are imported with mipmaps, so they stay smooth at button size.

const TANK_SIZE: Vector2 = Vector2(256, 160)
## Where the barrel turns, in tank sprite pixels, and the line the tracks stand on.
const TANK_HUB: Vector2 = Vector2(127.5, 33)
const TANK_FEET: float = 157.0
## Width of each shot sprite in shot radii.
const SHOT_WIDTH: Array[float] = [2.1, 2.1, 2.9, 2.7, 2.1, 3.1, 2.7, 3.0, 3.1, 3.3, 2.4]
## Turns a second, in radians, for the shots that tumble.
const SPIN: Dictionary = {ShotKind.BOULDER: 6.0, ShotKind.SPLITTER: 4.0}
const NOSE_FIRST: Array[int] = [ShotKind.KITE, ShotKind.HOMING, ShotKind.DRILL, ShotKind.AIRSTRIKE, ShotKind.RAM_BOLT]

static var _cache: Dictionary = {}


static func texture(path: String) -> Texture2D:
	if not _cache.has(path):
		_cache[path] = load("res://art/%s.png" % path)
	return _cache[path]


static func tank(kind: int) -> Texture2D:
	return texture("tanks/" + TankKind.IDS[kind])


static func shot(kind: int) -> Texture2D:
	return texture("shots/" + Armory.SHOT_IDS[kind])


## Drawn icons (SVG): the keep, the chests and the coin.
static func icon(id: String) -> Texture2D:
	var key: String = "icons/%s.svg" % id
	if not _cache.has(key):
		_cache[key] = load("res://art/" + key)
	return _cache[key]


## Picture for an Armory item: a shot, the cannon or the keep.
static func item(id: String) -> Texture2D:
	if id == Armory.KEEP:
		return icon(id)
	return texture(("shots/" if Armory.SHOT_IDS.has(id) else "icons/") + id)


## Rotation of a shot flying along screen angle `heading`.
static func shot_angle(kind: int, heading: float, time: float) -> float:
	return heading if NOSE_FIRST.has(kind) else time * float(SPIN.get(kind, 0.0))


## Draws a shot at screen point `at`, `r` being the shot's radius. A shot flying left is mirrored
## so that its lit side stays on top.
static func draw_shot(ci: CanvasItem, at: Vector2, kind: int, r: float, heading: float, time: float, base: Transform2D, alpha: float = 1.0) -> void:
	var side: float = r * SHOT_WIDTH[kind]
	var flip: float = -1.0 if NOSE_FIRST.has(kind) and cos(heading) < 0.0 else 1.0
	ci.draw_set_transform_matrix(base * Transform2D(shot_angle(kind, heading, time), Vector2(1.0, flip), 0.0, at))
	ci.draw_texture_rect(shot(kind), Rect2(Vector2(-side, -side) * 0.5, Vector2(side, side)), false, Color(1, 1, 1, alpha))
	ci.draw_set_transform_matrix(base)


## A picture for a menu row, `width` wide and in proportion.
static func picture(tex: Texture2D, width: float, dim: bool = false) -> TextureRect:
	var t: TextureRect = TextureRect.new()
	t.texture = tex
	t.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	t.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	t.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	t.custom_minimum_size = Vector2(width, width * tex.get_size().y / tex.get_size().x)
	t.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	t.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if dim:
		t.modulate = Color(1, 1, 1, 0.4)
	return t
