class_name TitleArt
extends Control
## Title backdrop: two towers facing off across the hills at dusk.

## colour, width share of the height, surface pattern
const BLOCKS: Array = [
	["#9aa3ad", 0.16, BlockArt.Pattern.BRICK], ["#c08a52", 0.18, BlockArt.Pattern.GRAIN], ["#5d6b7a", 0.13, BlockArt.Pattern.RIVET]]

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
	var u: float = size.y * 0.1
	_member("pip", Vector2(size.x * 0.14 + u * 1.85, g), u * 1.3, 1.0)
	_member("bruna", Vector2(size.x * 0.14 - u * 1.85, g), u * 1.3, 1.0)
	_member("snag", Vector2(size.x * 0.86 - u * 1.85, g), u * 1.3, 1.0)
	_member("grudge", Vector2(size.x * 0.86 + u * 1.85, g), u * 1.3, 1.0)
	var shade: Color = Ui.BG
	shade.a = 0.35
	draw_rect(Rect2(Vector2.ZERO, size), shade)


func _tower(x: float, g: float, banner: Color, forked: bool, kinds: Array) -> void:
	var u: float = size.y * 0.1
	var keep: Rect2 = Rect2(x - u * 1.3, g - u, u * 2.6, u)
	# The same blocks, keep and crown as a battle, seen from high over the middle of the screen.
	var vp: Vector2 = Vector2(size.x * 0.5, size.y * 0.16)
	BlockArt.draw_shadow(self, Vector2(x, g), Vector2(keep.size.x * 0.82, u * 0.3), 0.6)
	BlockArt.draw_keep(self, keep, BattleCanvas.KEEP, vp)
	var y: float = g - u
	for k: int in kinds:
		var def: Array = BLOCKS[k]
		var w: float = size.y * float(def[1])
		var h: float = u * 0.55
		y -= h
		BlockArt.draw_block(self, Rect2(x - w * 0.5, y, w, h), Color(def[0]), def[2], 1.0, vp)
	var cw: float = u
	var ch: float = u * 0.7
	y -= ch
	var crown: Rect2 = Rect2(x - cw * 0.5, y, cw, ch)
	BlockArt.draw_crown_back(self, crown, Ui.GOLD, vp)
	var pole_top: Vector2 = Vector2(x + (cw * 0.7 if not forked else -cw * 0.7), y - u * 0.9)
	var pole_base: Vector2 = Vector2(pole_top.x, y + ch)
	draw_line(pole_base, pole_top, BlockArt.INK, 5.0)
	Banner.draw_flag(self, pole_top, u * 0.75, u * 0.45, banner, forked, _t)
	BlockArt.draw_crown(self, crown, Ui.GOLD)


## A crew member standing at feet, h pixels tall, gently bobbing unless motion is reduced.
func _member(id: String, feet: Vector2, h: float, flip: float) -> void:
	var tex: Texture2D = Crew.texture(id)
	if tex == null:
		return
	var bob: float = 0.0 if Ui.reduce_motion() else 0.02 * sin(_t * 2.2 + feet.x)
	var s: float = h / (Crew.ART_SIZE.y * 0.92)
	draw_set_transform(feet, 0.0, Vector2(s * flip * (1.0 - bob * 0.5), s * (1.0 + bob)))
	draw_texture(tex, -Crew.ART_FEET)
	draw_set_transform(Vector2.ZERO)
