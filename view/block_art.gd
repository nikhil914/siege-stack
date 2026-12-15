class_name BlockArt
extends RefCounted
## Surface marks that tell block kinds apart without colour: wood grain, stone joints, iron rivets,
## beam planks and lead cross hatching.

enum Pattern { GRAIN, BRICK, RIVET, PLANK, HATCH, NONE }


static func pattern_for(bal: SiegeBalance, def: BlockDef) -> Pattern:
	var i: int = bal.blocks.find(def)
	match i:
		0:
			return Pattern.GRAIN
		1:
			return Pattern.BRICK
		2:
			return Pattern.RIVET
		3:
			return Pattern.PLANK
		4:
			return Pattern.HATCH
	return Pattern.NONE


## Draws a block filling the screen rect r: fill, marks, top highlight and outline.
static func draw_block(ci: CanvasItem, r: Rect2, col: Color, pattern: Pattern, alpha: float = 1.0) -> void:
	var fill: Color = col
	fill.a = alpha
	ci.draw_rect(r, fill)
	var hi: Color = col.lightened(0.25)
	hi.a = 0.6 * alpha
	ci.draw_rect(Rect2(r.position, Vector2(r.size.x, maxf(r.size.y * 0.12, 2.0))), hi)
	var ink: Color = col.darkened(0.45)
	ink.a = 0.75 * alpha
	var lw: float = maxf(r.size.y * 0.045, 1.5)
	match pattern:
		Pattern.GRAIN:
			for k: int in 3:
				var y: float = r.position.y + r.size.y * (0.32 + 0.22 * float(k))
				var x0: float = r.position.x + r.size.x * (0.08 + 0.1 * float(k % 2))
				var x1: float = r.end.x - r.size.x * (0.12 + 0.08 * float(k))
				ci.draw_line(Vector2(x0, y), Vector2(x1, y), ink, lw, true)
		Pattern.BRICK:
			var mid: float = r.position.y + r.size.y * 0.52
			ci.draw_line(Vector2(r.position.x, mid), Vector2(r.end.x, mid), ink, lw, true)
			for f: float in [0.33, 0.66]:
				var x: float = r.position.x + r.size.x * f
				ci.draw_line(Vector2(x, r.position.y), Vector2(x, mid), ink, lw, true)
			for f: float in [0.17, 0.5, 0.83]:
				var x: float = r.position.x + r.size.x * f
				ci.draw_line(Vector2(x, mid), Vector2(x, r.end.y), ink, lw, true)
		Pattern.RIVET:
			var dot: float = maxf(r.size.y * 0.09, 2.0)
			var rivet: Color = col.lightened(0.4)
			rivet.a = alpha
			for fx: float in [0.12, 0.88]:
				for fy: float in [0.3, 0.72]:
					ci.draw_circle(r.position + Vector2(r.size.x * fx, r.size.y * fy), dot, rivet)
			ci.draw_line(Vector2(r.position.x + r.size.x * 0.25, r.get_center().y), Vector2(r.end.x - r.size.x * 0.25, r.get_center().y), ink, lw, true)
		Pattern.PLANK:
			# Three long planks with pegged ends.
			for f: float in [0.36, 0.68]:
				var y: float = r.position.y + r.size.y * f
				ci.draw_line(Vector2(r.position.x, y), Vector2(r.end.x, y), ink, lw, true)
			var peg: float = maxf(r.size.y * 0.07, 1.5)
			for fx: float in [0.05, 0.95]:
				for fy: float in [0.2, 0.52, 0.84]:
					ci.draw_circle(r.position + Vector2(r.size.x * fx, r.size.y * fy), peg, ink)
		Pattern.HATCH:
			# Diagonal cross hatching for the dense lead slab.
			var n: int = 4
			for k: int in n:
				var fx: float = (float(k) + 0.5) / float(n)
				var x: float = r.position.x + r.size.x * fx
				var d: float = r.size.y * 0.32
				ci.draw_line(Vector2(x - d, r.position.y + r.size.y * 0.2), Vector2(x + d, r.end.y - r.size.y * 0.2), ink, lw, true)
				ci.draw_line(Vector2(x + d, r.position.y + r.size.y * 0.2), Vector2(x - d, r.end.y - r.size.y * 0.2), ink, lw, true)
	var edge: Color = col.darkened(0.6)
	edge.a = alpha
	ci.draw_rect(r, edge, false, maxf(lw * 1.2, 2.0))


## Button icon: the block drawn to its real width, so wide wood and narrow iron read at a glance.
class Swatch:
	extends Control
	var colour: Color = Color.WHITE
	var pattern: Pattern = Pattern.NONE
	## Block width over the widest block.
	var width_share: float = 1.0
	var dim: bool = false

	func _init() -> void:
		custom_minimum_size = Vector2(120, 80)
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _draw() -> void:
		var w: float = size.x * 0.92 * width_share
		var h: float = minf(size.y * 0.5, w * 0.36)
		var r: Rect2 = Rect2(Vector2((size.x - w) * 0.5, (size.y - h) * 0.5), Vector2(w, h))
		BlockArt.draw_block(self, r, colour, pattern, 0.45 if dim else 1.0)
