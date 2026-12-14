class_name StarRow
extends Control
## Row of drawn stars, so no font needs star glyphs. Empty stars are outlined, not just dimmed.

var filled: int = 0:
	set(v):
		filled = v
		queue_redraw()
var total: int = 3
var star_size: float = 56.0
var empty_colour: Color = Ui.LINE


func _draw() -> void:
	var step: float = size.x / float(total)
	for i: int in total:
		var c: Vector2 = Vector2(step * (i + 0.5), size.y * 0.5)
		var pts: PackedVector2Array = star_points(c, star_size * 0.5)
		if i < filled:
			draw_colored_polygon(pts, Ui.GOLD)
			var closed: PackedVector2Array = pts.duplicate()
			closed.append(pts[0])
			draw_polyline(closed, Ui.GOLD.darkened(0.35), maxf(star_size * 0.05, 1.5), true)
		else:
			var dim: Color = empty_colour
			dim.a = 0.45
			draw_colored_polygon(pts, dim)
			var closed: PackedVector2Array = pts.duplicate()
			closed.append(pts[0])
			draw_polyline(closed, empty_colour.lightened(0.25), maxf(star_size * 0.05, 1.5), true)


static func star_points(center: Vector2, r: float) -> PackedVector2Array:
	var pts: PackedVector2Array = PackedVector2Array()
	for k: int in 10:
		var rr: float = r if k % 2 == 0 else r * 0.45
		var a: float = -PI / 2.0 + k * PI / 5.0
		pts.append(center + Vector2(cos(a), sin(a)) * rr)
	return pts
