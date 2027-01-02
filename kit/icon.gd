class_name Icon
extends Control
## Small vector icons drawn in code, centred in the control.

var kind: String = "":
	set(v):
		kind = v
		queue_redraw()
var colour: Color = Ui.TEXT:
	set(v):
		colour = v
		queue_redraw()
## Share of the shorter side the icon fills.
var fill: float = 0.42


func _draw() -> void:
	var c: Vector2 = size * 0.5
	var r: float = minf(size.x, size.y) * fill * 0.5
	var w: float = maxf(r * 0.2, 3.0)
	match kind:
		"pause":
			draw_rect(Rect2(c + Vector2(-r * 0.7, -r), Vector2(r * 0.5, r * 2.0)), colour)
			draw_rect(Rect2(c + Vector2(r * 0.2, -r), Vector2(r * 0.5, r * 2.0)), colour)
		"back":
			draw_polyline(PackedVector2Array([c + Vector2(r * 0.3, -r * 0.9), c + Vector2(-r * 0.6, 0.0), c + Vector2(r * 0.3, r * 0.9)]), colour, w * 1.2, true)
		"next":
			draw_polyline(PackedVector2Array([c + Vector2(-r * 0.3, -r * 0.9), c + Vector2(r * 0.6, 0.0), c + Vector2(-r * 0.3, r * 0.9)]), colour, w * 1.2, true)
		"play":
			draw_colored_polygon(PackedVector2Array([c + Vector2(-r * 0.6, -r), c + Vector2(r, 0.0), c + Vector2(-r * 0.6, r)]), colour)
		"restart":
			draw_arc(c, r * 0.85, deg_to_rad(-60.0), deg_to_rad(230.0), 28, colour, w, true)
			var tip: Vector2 = c + Vector2.from_angle(deg_to_rad(-60.0)) * r * 0.85
			draw_colored_polygon(PackedVector2Array([tip + Vector2(r * 0.45, -r * 0.05), tip + Vector2(-r * 0.25, -r * 0.4), tip + Vector2(-r * 0.1, r * 0.35)]), colour)
		"lock":
			draw_arc(c + Vector2(0.0, -r * 0.25), r * 0.5, PI, TAU, 16, colour, w, true)
			draw_line(c + Vector2(-r * 0.5, -r * 0.25), c + Vector2(-r * 0.5, r * 0.05), colour, w)
			draw_line(c + Vector2(r * 0.5, -r * 0.25), c + Vector2(r * 0.5, r * 0.05), colour, w)
			draw_rect(Rect2(c + Vector2(-r * 0.8, 0.0), Vector2(r * 1.6, r * 1.1)), colour)
		"check":
			draw_polyline(PackedVector2Array([c + Vector2(-r * 0.8, 0.0), c + Vector2(-r * 0.2, r * 0.6), c + Vector2(r * 0.85, -r * 0.6)]), colour, w * 1.3, true)
		"cross":
			draw_line(c + Vector2(-r * 0.65, -r * 0.65), c + Vector2(r * 0.65, r * 0.65), colour, w * 1.3, true)
			draw_line(c + Vector2(r * 0.65, -r * 0.65), c + Vector2(-r * 0.65, r * 0.65), colour, w * 1.3, true)
		"gear":
			for k: int in 8:
				var a: float = TAU * float(k) / 8.0
				draw_line(c + Vector2.from_angle(a) * r * 0.55, c + Vector2.from_angle(a) * r, colour, w * 1.6)
			draw_circle(c, r * 0.68, colour)
			draw_circle(c, r * 0.28, Ui.SURFACE_HI)
		"wall":
			for k: int in 3:
				var y: float = -r + float(k) * r * 0.7
				var half: float = r * 0.45
				draw_rect(Rect2(c + Vector2(-r if k % 2 == 0 else -r * 0.55, y), Vector2(half * 2.0, r * 0.56)), colour)
				draw_rect(Rect2(c + Vector2(r * 0.04 if k % 2 == 0 else r * 0.49, y), Vector2(r * 0.96 if k % 2 == 0 else r * 0.51, r * 0.56)), colour)
		"rebuild":
			draw_rect(Rect2(c + Vector2(-r, r * 0.45), Vector2(r * 2.0, r * 0.5)), colour)
			draw_rect(Rect2(c + Vector2(-r * 0.75, -r * 0.15), Vector2(r * 1.5, r * 0.5)), colour)
			draw_line(c + Vector2(0.0, -r), c + Vector2(0.0, -r * 0.3), colour, w * 1.1)
			draw_line(c + Vector2(-r * 0.36, -r * 0.65), c + Vector2(r * 0.36, -r * 0.65), colour, w * 1.1)
		"barge":
			draw_colored_polygon(PackedVector2Array([c + Vector2(-r, -r * 0.05), c + Vector2(r, -r * 0.05), c + Vector2(r * 0.65, r * 0.45), c + Vector2(-r * 0.65, r * 0.45)]), colour)
			draw_rect(Rect2(c + Vector2(-r * 0.35, -r * 0.9), Vector2(r * 0.7, r * 0.7)), colour)
			draw_polyline(PackedVector2Array([c + Vector2(-r, r * 0.85), c + Vector2(-r * 0.5, r * 0.65), c + Vector2(0.0, r * 0.85), c + Vector2(r * 0.5, r * 0.65), c + Vector2(r, r * 0.85)]), colour, w * 0.8, true)
		"twin":
			for k: int in 2:
				var o: Vector2 = c + Vector2(r * (-0.45 if k == 0 else 0.5), r * (0.25 if k == 0 else -0.35))
				var q: float = r * 0.55
				var pts: PackedVector2Array = PackedVector2Array([o + Vector2(-q, q * 0.7), o + Vector2(-q, -q * 0.6), o + Vector2(-q * 0.5, 0.0), o + Vector2(0.0, -q * 0.9), o + Vector2(q * 0.5, 0.0), o + Vector2(q, -q * 0.6), o + Vector2(q, q * 0.7)])
				if k == 0:
					draw_colored_polygon(pts, colour)
				else:
					pts.append(pts[0])
					draw_polyline(pts, colour, w * 0.8, true)
		"swap":
			for k: int in 2:
				var f: float = 1.0 if k == 0 else -1.0
				var x: float = r * 0.45 * f
				draw_line(c + Vector2(x, -r * 0.8 * f), c + Vector2(x, r * 0.5 * f), colour, w * 1.2)
				draw_colored_polygon(PackedVector2Array([c + Vector2(x - r * 0.4, r * 0.3 * f), c + Vector2(x + r * 0.4, r * 0.3 * f), c + Vector2(x, r * 0.95 * f)]), colour)
		"banner":
			draw_line(c + Vector2(-r * 0.7, -r), c + Vector2(-r * 0.7, r), colour, w)
			draw_colored_polygon(PackedVector2Array([c + Vector2(-r * 0.6, -r * 0.9), c + Vector2(r, -r * 0.9), c + Vector2(r * 0.55, -r * 0.35), c + Vector2(r, r * 0.2), c + Vector2(-r * 0.6, r * 0.2)]), colour)
		"crown":
			draw_colored_polygon(PackedVector2Array([c + Vector2(-r, r * 0.7), c + Vector2(-r, -r * 0.5), c + Vector2(-r * 0.5, r * 0.05), c + Vector2(0.0, -r * 0.8), c + Vector2(r * 0.5, r * 0.05), c + Vector2(r, -r * 0.5), c + Vector2(r, r * 0.7)]), colour)
		"star":
			draw_colored_polygon(StarRow.star_points(c, r), colour)
		"warn":
			draw_colored_polygon(PackedVector2Array([c + Vector2(0.0, -r), c + Vector2(r, r * 0.8), c + Vector2(-r, r * 0.8)]), colour)
			draw_line(c + Vector2(0.0, -r * 0.4), c + Vector2(0.0, r * 0.25), Ui.BG, w)
			draw_circle(c + Vector2(0.0, r * 0.52), w * 0.6, Ui.BG)
