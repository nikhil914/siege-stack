class_name DailyCard
extends VBoxContainer
## The day's result: stars, how it went in words and one drawn mark per shot.

const MARK: float = 60.0


func _init(card: Dictionary) -> void:
	add_theme_constant_override("separation", Ui.S1)
	var stars: StarRow = Ui.stars(int(card.get("stars", 0)), 72.0)
	stars.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	add_child(stars)
	var marks: Marks = Marks.new()
	for m: Variant in card.get("marks", []):
		marks.marks.append(int(m))
	marks.custom_minimum_size = Vector2(0, MARK)
	var said: PackedStringArray = PackedStringArray()
	for m: int in marks.marks:
		said.append(Str.MARK_NAMES[m])
	marks.accessibility_name = ", ".join(said)
	add_child(marks)
	add_child(Ui.label(SiegeDaily.card_line(card), Ui.FONT_SMALL, Ui.TEXT))


## A tile per shot. Each result has its own shape as well as its own colour.
class Marks:
	extends Control
	var marks: Array[int] = []

	func _draw() -> void:
		if marks.is_empty():
			return
		var step: float = minf(MARK + 10.0, size.x / float(marks.size()))
		var side: float = step - 10.0 * step / (MARK + 10.0)
		var x: float = (size.x - step * float(marks.size())) * 0.5
		for m: int in marks:
			var r: Rect2 = Rect2(x + (step - side) * 0.5, (size.y - side) * 0.5, side, side)
			_tile(m, r)
			x += step

	func _tile(m: int, r: Rect2) -> void:
		var c: Vector2 = r.get_center()
		var w: float = r.size.x
		match m:
			SiegeGame.Mark.MISS:
				draw_rect(r.grow(-2.0), Ui.MUTED, false, 4.0)
			SiegeGame.Mark.HIT:
				draw_rect(r, Ui.PLAYER)
				draw_circle(c, w * 0.16, Ui.BG)
			SiegeGame.Mark.BROKE:
				draw_rect(r, Ui.PRIMARY)
				for k: int in 4:
					var d: Vector2 = Vector2.from_angle(PI * 0.25 + PI * 0.5 * float(k))
					draw_line(c + d * w * 0.1, c + d * w * 0.36, Ui.BG, w * 0.1)
			SiegeGame.Mark.CROWN:
				draw_rect(r, Ui.GOLD)
				var p: PackedVector2Array = PackedVector2Array([Vector2(-0.32, 0.26), Vector2(-0.32, -0.2), Vector2(-0.14, 0.02),
						Vector2(0.0, -0.3), Vector2(0.14, 0.02), Vector2(0.32, -0.2), Vector2(0.32, 0.26)])
				for i: int in p.size():
					p[i] = c + p[i] * w
				draw_colored_polygon(p, Ui.BG)
