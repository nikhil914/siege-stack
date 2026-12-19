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


## Dark ink used for every outline on the field, so all objects read as one set.
const INK: Color = Color("#1b1e2b")


## Points of a rect with rounded corners, clockwise from the top-left.
static func rounded(r: Rect2, radius: float, steps: int = 3) -> PackedVector2Array:
	var pts: PackedVector2Array = PackedVector2Array()
	# Corners that would meet give the polygon repeated points, which cannot be filled: use a plain rect.
	var rad: float = minf(radius, minf(r.size.x, r.size.y) * 0.45)
	if rad < 1.0:
		return PackedVector2Array([r.position, Vector2(r.end.x, r.position.y), r.end, Vector2(r.position.x, r.end.y)])
	var corners: Array[Vector2] = [
		r.position + Vector2(rad, rad), Vector2(r.end.x - rad, r.position.y + rad),
		r.end - Vector2(rad, rad), Vector2(r.position.x + rad, r.end.y - rad)]
	for c: int in 4:
		var start: float = PI + float(c) * PI * 0.5
		for k: int in steps + 1:
			pts.append(corners[c] + Vector2.from_angle(start + PI * 0.5 * float(k) / float(steps)) * rad)
	return pts


## Draws a block filling the screen rect r: rounded body, lower shade band, top bevel,
## material marks and an ink outline.
static func draw_block(ci: CanvasItem, r: Rect2, col: Color, pattern: Pattern, alpha: float = 1.0) -> void:
	if r.size.x < 2.0 or r.size.y < 2.0:
		return
	var rad: float = minf(r.size.y * 0.16, 9.0)
	var body: PackedVector2Array = rounded(r, rad)
	var fill: Color = col
	fill.a = alpha
	ci.draw_colored_polygon(body, fill)
	# Lower shade band and top bevel give the block some weight without a light source.
	var shade: Color = col.darkened(0.22)
	shade.a = alpha
	var band: Rect2 = Rect2(r.position.x, r.position.y + r.size.y * 0.62, r.size.x, r.size.y * 0.38)
	ci.draw_colored_polygon(rounded(band, rad), shade)
	ci.draw_rect(Rect2(band.position.x, band.position.y, band.size.x, minf(rad, band.size.y * 0.5)), shade)
	var hi: Color = col.lightened(0.3)
	hi.a = 0.85 * alpha
	var inset: float = maxf(r.size.y * 0.1, 2.0)
	var bevel: Rect2 = Rect2(r.position.x + inset, r.position.y + inset * 0.7, r.size.x - inset * 2.0, maxf(r.size.y * 0.13, 2.0))
	if bevel.size.x > 2.0:
		ci.draw_colored_polygon(rounded(bevel, rad * 0.5), hi)
	var ink: Color = col.darkened(0.5)
	ink.a = 0.8 * alpha
	var lw: float = maxf(r.size.y * 0.05, 1.5)
	match pattern:
		Pattern.GRAIN:
			for k: int in 3:
				var y: float = r.position.y + r.size.y * (0.36 + 0.19 * float(k))
				var x0: float = r.position.x + r.size.x * (0.07 + 0.08 * float(k % 2))
				var x1: float = r.end.x - r.size.x * (0.1 + 0.07 * float(k))
				var mid: Vector2 = Vector2((x0 + x1) * 0.5, y - r.size.y * 0.07)
				ci.draw_polyline(PackedVector2Array([Vector2(x0, y), mid, Vector2(x1, y)]), ink, lw, true)
			var knot: Vector2 = r.position + Vector2(r.size.x * 0.72, r.size.y * 0.52)
			_ellipse(ci, knot, Vector2(r.size.y * 0.12, r.size.y * 0.07), ink, lw)
		Pattern.BRICK:
			var mid_y: float = r.position.y + r.size.y * 0.52
			var light: Color = col.lightened(0.12)
			light.a = alpha
			# Every other brick a touch lighter, so the wall reads as separate stones.
			for f: Array in [[0.0, 0.33], [0.66, 1.0]]:
				ci.draw_rect(Rect2(r.position.x + r.size.x * float(f[0]) + lw, r.position.y + inset, r.size.x * (float(f[1]) - float(f[0])) - lw * 2.0, mid_y - r.position.y - inset - lw), light)
			ci.draw_rect(Rect2(r.position.x + r.size.x * 0.17 + lw, mid_y + lw, r.size.x * 0.33 - lw * 2.0, r.end.y - mid_y - inset), light)
			ci.draw_line(Vector2(r.position.x, mid_y), Vector2(r.end.x, mid_y), ink, lw, true)
			for f: float in [0.33, 0.66]:
				var x: float = r.position.x + r.size.x * f
				ci.draw_line(Vector2(x, r.position.y), Vector2(x, mid_y), ink, lw, true)
			for f: float in [0.17, 0.5, 0.83]:
				var x: float = r.position.x + r.size.x * f
				ci.draw_line(Vector2(x, mid_y), Vector2(x, r.end.y), ink, lw, true)
		Pattern.RIVET:
			var dot: float = maxf(r.size.y * 0.085, 2.0)
			var rivet: Color = col.lightened(0.45)
			rivet.a = alpha
			ci.draw_line(Vector2(r.position.x + r.size.x * 0.22, r.get_center().y), Vector2(r.end.x - r.size.x * 0.22, r.get_center().y), ink, lw * 1.6, true)
			for fx: float in [0.1, 0.9]:
				for fy: float in [0.3, 0.72]:
					var at: Vector2 = r.position + Vector2(r.size.x * fx, r.size.y * fy)
					ci.draw_circle(at, dot, ink)
					ci.draw_circle(at - Vector2(dot, dot) * 0.2, dot * 0.7, rivet)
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
	var edge: Color = INK
	edge.a = alpha
	var closed: PackedVector2Array = body.duplicate()
	closed.append(body[0])
	ci.draw_polyline(closed, edge, maxf(r.size.y * 0.07, 2.5), true)


static func _ellipse(ci: CanvasItem, c: Vector2, radii: Vector2, col: Color, width: float) -> void:
	var pts: PackedVector2Array = PackedVector2Array()
	for k: int in 13:
		pts.append(c + Vector2(cos(TAU * float(k) / 12.0) * radii.x, sin(TAU * float(k) / 12.0) * radii.y))
	ci.draw_polyline(pts, col, width, true)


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
