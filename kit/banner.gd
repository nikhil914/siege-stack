class_name Banner
extends RefCounted
## Side banners. The player's flag is square, the rival's is forked, so sides differ by shape as well as colour.


## Draws a flag hanging from the top of a pole, flying towards dir (1 right, -1 left).
static func draw_flag(ci: CanvasItem, top: Vector2, w: float, h: float, col: Color, forked: bool, t: float = 0.0, dir: float = 0.0) -> void:
	var d: float = dir if dir != 0.0 else (-1.0 if forked else 1.0)
	var wave: float = 0.0 if Ui.reduce_motion() else sin(t * 3.0) * h * 0.08
	var pts: PackedVector2Array = PackedVector2Array()
	pts.append(top)
	pts.append(top + Vector2(d * w, wave))
	if forked:
		pts.append(top + Vector2(d * w * 0.7, h * 0.5 + wave))
	pts.append(top + Vector2(d * w, h + wave))
	pts.append(top + Vector2(0.0, h))
	var m: ShapeMesh = ShapeMesh.new()
	m.fill(pts, col.lightened(0.16), col.darkened(0.16))
	m.stroke(pts, col.darkened(0.55), 3.0, true)
	m.draw(ci)
