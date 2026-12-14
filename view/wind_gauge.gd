class_name WindGauge
extends Control
## Wind as an arrow with zero to three chevrons and a word, so strength reads without a number.

## Wind strength (absolute) at which each chevron is added.
const STEPS: Array[float] = [0.05, 0.6, 1.4]

var game: SiegeGame


func _init() -> void:
	custom_minimum_size = Vector2(250, 96)
	mouse_filter = Control.MOUSE_FILTER_IGNORE


## 0 calm, 1 light, 2 breezy, 3 strong.
static func level_of(wind: float) -> int:
	var w: float = absf(wind)
	var n: int = 0
	for s: float in STEPS:
		if w >= s:
			n += 1
	return n


func refresh_a11y() -> void:
	if game == null:
		return
	var n: int = level_of(game.wind)
	var way: String = Str.TOWARDS_RIVAL if game.wind > 0.0 else Str.TOWARDS_YOU
	accessibility_name = Str.WIND_WORDS[n] if n == 0 else Str.WIND_A11Y % [Str.WIND_WORDS[n], way]


func _draw() -> void:
	if game == null:
		return
	var n: int = level_of(game.wind)
	var font: Font = get_theme_default_font()
	var word: String = Str.WIND_WORDS[n]
	var fs: int = Ui.FONT_SMALL
	var tw: float = font.get_string_size(word, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
	draw_string(font, Vector2((size.x - tw) * 0.5, size.y - 8.0), word, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, Ui.TEXT)
	var mid: Vector2 = Vector2(size.x * 0.5, size.y * 0.36)
	if n == 0:
		draw_arc(mid, 14.0, 0.0, TAU, 24, Ui.MUTED, 4.0, true)
		return
	var dir: float = signf(game.wind)
	var half: float = size.x * 0.36
	draw_line(mid - Vector2(dir * half, 0.0), mid + Vector2(dir * half, 0.0), Ui.TEXT, 5.0, true)
	var tip: Vector2 = mid + Vector2(dir * half, 0.0)
	draw_colored_polygon(PackedVector2Array([tip + Vector2(dir * 8.0, 0.0), tip + Vector2(-dir * 14.0, -13.0), tip + Vector2(-dir * 14.0, 13.0)]), Ui.TEXT)
	for k: int in n:
		var x: float = mid.x - dir * (half * 0.55 - 26.0 * float(k))
		var c: Color = Ui.GOLD if n == 3 else Ui.TEXT
		draw_polyline(PackedVector2Array([Vector2(x - dir * 10.0, mid.y - 14.0), Vector2(x + dir * 4.0, mid.y), Vector2(x - dir * 10.0, mid.y + 14.0)]), c, 5.0, true)
