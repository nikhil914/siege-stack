class_name TitleArt
extends Control
## Title backdrop: two towers facing off across the hills at dusk.

const BLOCKS: Array = [["#9aa3ad", 0.16], ["#c08a52", 0.18], ["#5d6b7a", 0.13]]

var _t: float = 0.0


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func _process(delta: float) -> void:
	_t += delta
	if not Ui.reduce_motion():
		queue_redraw()


func _draw() -> void:
	var g: float = size.y * 0.84
	Backdrop.draw(self, Rect2(Vector2.ZERO, size), g, Backdrop.palette(Backdrop.TITLE), 0.4)
	_tower(size.x * 0.14, g, Ui.PLAYER, false, [0, 1, 2])
	_tower(size.x * 0.86, g, Ui.RIVAL, true, [1, 0, 1])
	var shade: Color = Ui.BG
	shade.a = 0.35
	draw_rect(Rect2(Vector2.ZERO, size), shade)


func _tower(x: float, g: float, banner: Color, forked: bool, kinds: Array) -> void:
	var u: float = size.y * 0.1
	var keep: Rect2 = Rect2(x - u * 1.3, g - u, u * 2.6, u)
	draw_rect(keep, Color("#6b6b76"))
	draw_rect(Rect2(x - u * 0.22, g - u * 0.65, u * 0.44, u * 0.65), Color("#2a2a33"))
	var y: float = g - u
	for k: int in kinds:
		var def: Array = BLOCKS[k]
		var w: float = size.y * float(def[1])
		var h: float = u * 0.55
		y -= h
		draw_rect(Rect2(x - w * 0.5, y, w, h), Color(def[0]))
		draw_rect(Rect2(x - w * 0.5, y, w, h), Color(def[0]).darkened(0.55), false, 3.0)
	var cw: float = u
	var ch: float = u * 0.7
	y -= ch
	var crown: PackedVector2Array = PackedVector2Array([
		Vector2(x - cw * 0.5, y + ch), Vector2(x + cw * 0.5, y + ch), Vector2(x + cw * 0.5, y),
		Vector2(x + cw * 0.28, y + ch * 0.38), Vector2(x, y), Vector2(x - cw * 0.28, y + ch * 0.38), Vector2(x - cw * 0.5, y)])
	draw_colored_polygon(crown, Ui.GOLD)
	var pole_top: Vector2 = Vector2(x + (cw * 0.7 if not forked else -cw * 0.7), y - u * 0.9)
	var pole_base: Vector2 = Vector2(pole_top.x, y + ch)
	draw_line(pole_base, pole_top, Color("#2a2a33"), 4.0)
	Banner.draw_flag(self, pole_top, u * 0.75, u * 0.45, banner, forked, _t)
