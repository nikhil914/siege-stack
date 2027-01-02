class_name Regalia
extends RefCounted
## Draws the crowns and banner marks a player can earn. Each has its own shape as well as colour,
## and every crown keeps the plain one's outline, so what a shot can hit always looks the same.

## Crown outline inside a unit box, y up.
const OUTLINE: Array[Vector2] = [
	Vector2(0.0, 0.0), Vector2(1.0, 0.0), Vector2(1.0, 1.0), Vector2(0.78, 0.62),
	Vector2(0.5, 1.0), Vector2(0.22, 0.62), Vector2(0.0, 1.0)]
## Body, gems and points by crown id.
const COLOURS: Dictionary = {
	"leaf": ["#c98d4b", "#3f9a5c", "#7bd08c"],
	"spike": ["#7d8fa6", "#e27b45", "#dfe7f0"],
	"jewel": ["#ffcc4d", "#7a5bd0", "#b79bff"],
	"star": ["#4b5bb5", "#fff4c2", "#ffe08a"],
	"sun": ["#ffb02e", "#fff4c2", "#ffd75e"],
	"flame": ["#d9653b", "#ffe08a", "#ffb02e"],
	"moon": ["#8d7fc4", "#dfe7f0", "#fff4c2"],
	"bolt": ["#3e9aa8", "#ffe08a", "#fff07a"],
}
const MARK: Color = Color("#f6f1de")


static func body(style: String, plain: Color) -> Color:
	return Color(COLOURS[style][0]) if COLOURS.has(style) else plain


## A crown filling `box` on screen. `px` is the size of one world unit.
static func draw_crown(ci: CanvasItem, box: Rect2, px: float, style: String, plain: Color) -> void:
	var col: Color = body(style, plain)
	var pts: PackedVector2Array = PackedVector2Array()
	for u: Vector2 in OUTLINE:
		pts.append(Vector2(box.position.x + u.x * box.size.x, box.end.y - u.y * box.size.y))
	ci.draw_colored_polygon(pts, col)
	var band: Rect2 = Rect2(box.position.x, box.end.y - box.size.y * 0.34, box.size.x, box.size.y * 0.34)
	ci.draw_rect(band, col.darkened(0.15))
	ci.draw_rect(Rect2(band.position, Vector2(band.size.x, maxf(band.size.y * 0.18, 1.5))), col.lightened(0.35))
	var ink_w: float = maxf(px * 0.06, 2.5)
	pts.append(pts[0])
	ci.draw_polyline(pts, BlockArt.INK, ink_w, true)
	ci.draw_line(band.position, Vector2(band.end.x, band.position.y), BlockArt.INK, ink_w * 0.7)
	var gem: float = maxf(0.075 * px, 2.5)
	for f: float in [0.22, 0.5, 0.78]:
		var at: Vector2 = Vector2(box.position.x + box.size.x * f, box.end.y - box.size.y * 0.17)
		var gem_col: Color = Ui.PLAYER if f == 0.5 else Color(0.85, 0.25, 0.3)
		if COLOURS.has(style):
			gem_col = Color(COLOURS[style][1])
		ci.draw_circle(at, gem + ink_w * 0.4, BlockArt.INK)
		ci.draw_circle(at, gem, gem_col)
		ci.draw_circle(at - Vector2(gem, gem) * 0.3, gem * 0.35, Color(1, 1, 1, 0.7))
	for f: float in [0.0, 0.5, 1.0]:
		_tip(ci, Vector2(box.position.x + box.size.x * f, box.position.y), maxf(0.07 * px, 2.5), ink_w, style)


static func _tip(ci: CanvasItem, at: Vector2, r: float, ink_w: float, style: String) -> void:
	if not COLOURS.has(style):
		ci.draw_circle(at, r + ink_w * 0.4, BlockArt.INK)
		ci.draw_circle(at, r, Color("#fff4c2"))
		return
	var col: Color = Color(COLOURS[style][2])
	var q: float = r * 2.1
	var unit: Array = []
	match style:
		"leaf":
			unit = [Vector2(0, -1.2), Vector2(0.6, -0.5), Vector2(0.55, 0.2), Vector2(0, 0.7), Vector2(-0.55, 0.2), Vector2(-0.6, -0.5)]
		"spike":
			unit = [Vector2(0, -1.8), Vector2(0.45, 0.5), Vector2(-0.45, 0.5)]
		"jewel":
			unit = [Vector2(0, -1.0), Vector2(0.8, -0.1), Vector2(0, 0.9), Vector2(-0.8, -0.1)]
		"star":
			for i: int in 10:
				unit.append(Vector2.from_angle(-PI * 0.5 + PI * 0.2 * i) * (1.1 if i % 2 == 0 else 0.48))
		"sun":
			for i: int in 16:
				unit.append(Vector2.from_angle(PI * 0.125 * i) * (1.15 if i % 2 == 0 else 0.7))
		"flame":
			unit = [Vector2(0.1, -1.6), Vector2(0.4, -0.7), Vector2(0.75, -0.9), Vector2(0.65, 0.2), Vector2(0, 0.7), Vector2(-0.65, 0.2), Vector2(-0.5, -0.6), Vector2(-0.15, -0.5)]
		"moon":
			for i: int in 9:
				unit.append(Vector2.from_angle(PI * 0.3 + PI * 1.4 * i / 8.0))
			for i: int in 7:
				unit.append(Vector2(0.42, 0) + Vector2.from_angle(PI * 1.62 - PI * 1.24 * i / 6.0) * 0.78)
		"bolt":
			unit = [Vector2(0.35, -1.5), Vector2(-0.6, 0.0), Vector2(-0.05, 0.0), Vector2(-0.35, 1.0), Vector2(0.65, -0.45), Vector2(0.1, -0.45)]
	var pts: PackedVector2Array = PackedVector2Array()
	for u: Vector2 in unit:
		pts.append(at + u * q)
	ci.draw_colored_polygon(pts, col)
	pts.append(pts[0])
	ci.draw_polyline(pts, BlockArt.INK, maxf(ink_w * 0.6, 1.5), true)


## A mark on the square banner whose top-left corner is `top`, flying right.
static func draw_mark(ci: CanvasItem, top: Vector2, w: float, h: float, wave: float, mark: String) -> void:
	var line: float = maxf(h * 0.13, 2.0)
	# The flag's far edge is lifted by the wave.
	var p: Callable = func(x: float, y: float) -> Vector2: return top + Vector2(x * w, y * h + wave * x)
	match mark:
		"chevron":
			for x: float in [0.15, 0.45]:
				ci.draw_polyline(PackedVector2Array([p.call(x, 0.15), p.call(x + 0.25, 0.5), p.call(x, 0.85)]), MARK, line, true)
		"cross":
			ci.draw_line(p.call(0.0, 0.5), p.call(1.0, 0.5), MARK, line * 1.3)
			ci.draw_line(p.call(0.38, 0.0), p.call(0.38, 1.0), MARK, line * 1.3)
		"stripes":
			for y: float in [0.25, 0.75]:
				ci.draw_line(p.call(0.0, y), p.call(1.0, y), MARK, line * 1.4)
		"tower":
			for r: Array in [[0.32, 0.4, 0.68, 0.9], [0.27, 0.14, 0.37, 0.42], [0.45, 0.14, 0.55, 0.42], [0.63, 0.14, 0.73, 0.42]]:
				ci.draw_colored_polygon(PackedVector2Array([p.call(r[0], r[1]), p.call(r[2], r[1]), p.call(r[2], r[3]), p.call(r[0], r[3])]), MARK)
		"waves":
			for y: float in [0.33, 0.7]:
				var pts: PackedVector2Array = PackedVector2Array()
				for i: int in 13:
					pts.append(p.call(i / 12.0, y + 0.1 * sin(i * PI / 3.0)))
				ci.draw_polyline(pts, MARK, line, true)
		"rays":
			for i: int in 8:
				var d: Vector2 = Vector2.from_angle(PI * 0.25 * i)
				ci.draw_line(p.call(0.5 + d.x * 0.17, 0.5 + d.y * 0.28), p.call(0.5 + d.x * 0.28, 0.5 + d.y * 0.44), MARK, line * 0.8)
			ci.draw_circle(p.call(0.5, 0.5), h * 0.17, MARK)
		"swords":
			for s: float in [1.0, -1.0]:
				ci.draw_line(p.call(0.5 - 0.3 * s, 0.14), p.call(0.5 + 0.26 * s, 0.86), MARK, line)
				ci.draw_line(p.call(0.5 + 0.06 * s, 0.84), p.call(0.5 + 0.28 * s, 0.58), MARK, line * 0.8)
		"diamonds":
			for x: float in [0.2, 0.5, 0.8]:
				ci.draw_colored_polygon(PackedVector2Array([p.call(x, 0.2), p.call(x + 0.12, 0.5), p.call(x, 0.8), p.call(x - 0.12, 0.5)]), MARK)


## A still of one crown or banner for menus. An empty id is the plain one.
class Preview:
	extends Control
	var kind: String = "crown"
	var id: String = ""

	func _init() -> void:
		custom_minimum_size = Vector2(150, 130)
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _draw() -> void:
		var c: Vector2 = size * 0.5
		if kind == "crown":
			Regalia.draw_crown(self, Rect2(c + Vector2(-52, -26), Vector2(104, 72)), 85.0, id, Ui.GOLD)
			return
		draw_line(c + Vector2(-56, -52), c + Vector2(-56, 58), BlockArt.INK, 7.0)
		Banner.draw_flag(self, c + Vector2(-54, -46), 116.0, 72.0, Ui.PLAYER, false, 0.0, 1.0, id)
