class_name Backdrop
extends RefCounted
## Sky, hills and ground shared by the title, the level map and the battlefield.
## Each level has its own palette so progress feels like travel.

## sky top, sky low, far hills, near hills, ground, ground top, sun
const PALETTES: Array = [
	["#3b6ea8", "#f2c38b", "#7a90b4", "#4e6a5c", "#3f5a33", "#6f9a4a", "#fff1c9"],
	["#34405a", "#a9abb6", "#646b80", "#4a5163", "#3d4436", "#66705a", "#e6e8ee"],
	["#24476b", "#e8b087", "#56768f", "#3c5a6a", "#34503a", "#5f8a55", "#ffd9b0"],
	["#29365e", "#dc9d73", "#5f6489", "#464a6b", "#3c4a33", "#627f45", "#ffd0a0"],
	["#3c5687", "#f5cf7d", "#81849e", "#5f6a6a", "#4a5a2e", "#8aa04a", "#fff0b8"],
	["#151b2e", "#5b5f86", "#363c5b", "#2a2f47", "#2b3528", "#4a5e3e", "#c9d0f0"],
	# One more per chapter after the first: timber, iron, coast, valley, cliffs, quarry, sand, storm, keep.
	["#3d6b8f", "#e9c98f", "#6f8a6a", "#3f5f3a", "#3a4f2a", "#6a8a3e", "#fff0c4"],
	["#2c2a38", "#c9775a", "#5a4a4e", "#3e3438", "#352c2a", "#5e4a3c", "#ffb27a"],
	["#2f6d9a", "#bfe0e6", "#6f9fb0", "#4f7f84", "#a8925f", "#d8c48a", "#fffbe6"],
	["#4a77a8", "#f0d9a0", "#8aa0b8", "#6a8a62", "#4f6a34", "#8fae52", "#fff4d0"],
	["#5a86b8", "#d8e4ee", "#8f9cb0", "#6b7486", "#575d63", "#80878c", "#ffffff"],
	["#3a3548", "#b49a82", "#6e6470", "#55505a", "#4a4440", "#7a7066", "#f0dcc0"],
	["#6a5a8c", "#f2b46e", "#b08a6a", "#a0764e", "#b8925a", "#e0be7c", "#fff0c0"],
	["#1c2433", "#59657a", "#3a4558", "#2c3646", "#26302a", "#44563e", "#d6def0"],
	["#2a1f3d", "#c0607a", "#4e3a5e", "#3a2c48", "#2e2a30", "#55485a", "#ffcf9a"],
]
const TITLE: int = 3
## Palettes for levels 7 to 10, which share the first chapter's look.
const FIRST_CHAPTER_EXTRA: Array[int] = [1, 2, 3, 5]


## Palette index for a level: the six 1.0 levels keep their own, later chapters each get one.
static func for_level(level: int, per_chapter: int = 10) -> int:
	if level < 6:
		return level
	var chapter: int = level / maxi(per_chapter, 1)
	if chapter == 0:
		return FIRST_CHAPTER_EXTRA[(level - 6) % FIRST_CHAPTER_EXTRA.size()]
	return clampi(5 + chapter, 0, PALETTES.size() - 1)


## Palette index for a chapter's page on the level map.
static func for_chapter(chapter: int) -> int:
	return TITLE if chapter <= 0 else clampi(5 + chapter, 0, PALETTES.size() - 1)


static func palette(index: int) -> Dictionary:
	var p: Array = PALETTES[clampi(index, 0, PALETTES.size() - 1)]
	return {
		"sky_top": Color(p[0]), "sky_low": Color(p[1]), "far": Color(p[2]), "hill": Color(p[3]),
		"ground": Color(p[4]), "ground_top": Color(p[5]), "sun": Color(p[6]),
	}


## Fills rect with sky, a low sun, two hill layers and the ground strip below ground_y.
static func draw(ci: CanvasItem, rect: Rect2, ground_y: float, pal: Dictionary, seed: float = 0.0) -> void:
	var x0: float = rect.position.x
	var x1: float = rect.end.x
	var top: float = rect.position.y
	var bottom: float = rect.end.y
	var h: float = rect.size.y
	var sky_top: Color = pal["sky_top"]
	var sky_low: Color = pal["sky_low"]
	ci.draw_polygon(PackedVector2Array([Vector2(x0, top), Vector2(x1, top), Vector2(x1, ground_y), Vector2(x0, ground_y)]),
		PackedColorArray([sky_top, sky_top, sky_low, sky_low]))
	var sun: Color = pal["sun"]
	var sun_at: Vector2 = Vector2(lerpf(x0, x1, 0.68 + 0.1 * sin(seed)), ground_y - h * 0.3)
	for k: int in 3:
		var glow: Color = sun
		glow.a = 0.08 + 0.06 * float(k)
		ci.draw_circle(sun_at, h * (0.16 - 0.04 * float(k)), glow)
	ci.draw_circle(sun_at, h * 0.06, sun)
	_hills(ci, x0, x1, ground_y, h * 0.2, h * 0.07, 1.3 + seed, pal["far"])
	_hills(ci, x0, x1, ground_y, h * 0.11, h * 0.05, 2.9 + seed * 2.0, pal["hill"])
	ci.draw_rect(Rect2(x0, ground_y, x1 - x0, bottom - ground_y), pal["ground"])
	ci.draw_rect(Rect2(x0, ground_y, x1 - x0, maxf(h * 0.008, 6.0)), pal["ground_top"])


static func _hills(ci: CanvasItem, x0: float, x1: float, ground_y: float, rise: float, wobble: float, phase: float, col: Color) -> void:
	var pts: PackedVector2Array = PackedVector2Array()
	pts.append(Vector2(x0, ground_y))
	var steps: int = 32
	for i: int in steps + 1:
		var f: float = float(i) / float(steps)
		var y: float = ground_y - rise - wobble * (sin(f * 7.0 + phase) + 0.6 * sin(f * 15.0 + phase * 2.3))
		pts.append(Vector2(lerpf(x0, x1, f), y))
	pts.append(Vector2(x1, ground_y))
	ci.draw_colored_polygon(pts, col)
