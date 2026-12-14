class_name Switch
extends Control
## Drawn on/off switch. Shape and knob position carry the state, not only colour.

var on: bool = false:
	set(v):
		on = v
		queue_redraw()


func _init() -> void:
	custom_minimum_size = Vector2(130, 72)
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func _draw() -> void:
	var h: float = 64.0
	var r: Rect2 = Rect2(Vector2(size.x - 124.0, (size.y - h) * 0.5), Vector2(120.0, h))
	var track: StyleBoxFlat = Ui.box(Ui.GOOD.darkened(0.15) if on else Ui.SURFACE, int(h * 0.5))
	track.border_color = Ui.LINE
	track.set_border_width_all(0 if on else 4)
	draw_style_box(track, r)
	var knob_x: float = r.end.x - h * 0.5 if on else r.position.x + h * 0.5
	var c: Vector2 = Vector2(knob_x, r.get_center().y)
	draw_circle(c, h * 0.38, Ui.TEXT)
	if on:
		draw_polyline(PackedVector2Array([c + Vector2(-10, 0), c + Vector2(-3, 8), c + Vector2(11, -8)]), Ui.GOOD.darkened(0.3), 5.0, true)
