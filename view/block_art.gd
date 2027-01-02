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


## Draws a block filling the screen rect r: shaded body with a chamfered edge, material marks and
## an ink outline. With a vanishing point `vp`, its top and side faces show behind it.
static func draw_block(ci: CanvasItem, r: Rect2, col: Color, pattern: Pattern, alpha: float = 1.0, vp: Vector2 = Vector2.INF) -> void:
	if r.size.x < 2.0 or r.size.y < 2.0:
		return
	var s: Vector2 = _whole(r.size)
	_place(ci, block_mesh(s, col, pattern, _near(vp, r)), r, s, alpha)


## Size in whole pixels: blocks that differ by less share a mesh, which is then stretched to fit.
static func _whole(s: Vector2) -> Vector2:
	return s.round().max(Vector2.ONE * 2.0)


## Vanishing point seen from a rect's corner, in coarse steps so that small moves reuse a mesh.
static func _near(vp: Vector2, r: Rect2) -> Vector2:
	return (vp - r.position).snapped(Vector2.ONE * 4.0) if vp.is_finite() else Vector2.INF


static func _place(ci: CanvasItem, mesh: ArrayMesh, r: Rect2, s: Vector2, alpha: float = 1.0) -> void:
	ci.draw_mesh(mesh, null, Transform2D(0.0, r.size / s, 0.0, r.position), Color(1, 1, 1, alpha))


## A block `s` pixels in size with its top-left corner at the origin.
static func block_mesh(s: Vector2, col: Color, pattern: Pattern, vp: Vector2 = Vector2.INF) -> ArrayMesh:
	return ShapeMesh.cached(["block", s, col, pattern, vp], func(m: ShapeMesh) -> void:
		var r: Rect2 = Rect2(Vector2.ZERO, s)
		var rad: float = minf(s.y * 0.16, 9.0)
		var body: PackedVector2Array = rounded(r, rad)
		if vp.is_finite():
			_add_depth(m, body, col, vp, maxf(s.y * 0.05, 2.0))
		var edge: float = clampf(s.y * 0.11, 2.0, 7.0)
		var face: PackedVector2Array = rounded(r.grow(-edge), maxf(rad - edge, 1.5))
		if face.size() != body.size():
			face = body
		m.fill(face, col.lightened(0.1), col.darkened(0.2))
		m.chamfer(body, face, col)
		_add_marks(m, r, col, pattern, edge)
		m.stroke(body, INK, maxf(s.y * 0.07, 2.5), true))


## Material marks. Each dark line has a light one under it, so it reads as cut into the face.
static func _add_marks(m: ShapeMesh, r: Rect2, col: Color, pattern: Pattern, inset: float) -> void:
	var ink: Color = Color(col.darkened(0.55), 0.85)
	var glint: Color = Color(col.lightened(0.45), 0.35)
	var lw: float = maxf(r.size.y * 0.05, 1.5)
	var cut: Callable = func(a: Vector2, b: Vector2) -> void:
		m.line(a + Vector2(lw * 0.3, lw * 0.9), b + Vector2(lw * 0.3, lw * 0.9), glint, lw * 0.7)
		m.line(a, b, ink, lw)
	match pattern:
		Pattern.GRAIN:
			for k: int in 3:
				var y: float = r.position.y + r.size.y * (0.33 + 0.19 * float(k))
				var x0: float = r.position.x + r.size.x * (0.07 + 0.08 * float(k % 2))
				var x1: float = r.end.x - r.size.x * (0.1 + 0.07 * float(k))
				var grain: PackedVector2Array = PackedVector2Array()
				for i: int in 7:
					var f: float = float(i) / 6.0
					grain.append(Vector2(lerpf(x0, x1, f), y - r.size.y * 0.06 * sin(f * PI)))
				m.stroke(grain, ink, lw)
			var knot: Vector2 = r.position + Vector2(r.size.x * 0.72, r.size.y * 0.5)
			m.disc(knot, Vector2(r.size.y * 0.15, r.size.y * 0.1), ink, ink, 12)
			m.disc(knot, Vector2(r.size.y * 0.08, r.size.y * 0.045), col, col, 10)
		Pattern.BRICK:
			var mid_y: float = r.position.y + r.size.y * 0.52
			var light: Color = Color(col.lightened(0.3), 0.55)
			var low: Color = Color(col.lightened(0.1), 0.3)
			# Every other brick a touch lighter, so the wall reads as separate stones.
			for f: Vector2 in [Vector2(0.0, 0.33), Vector2(0.66, 1.0)]:
				var x0: float = maxf(r.position.x + r.size.x * f.x + lw, r.position.x + inset)
				var x1: float = minf(r.position.x + r.size.x * f.y - lw, r.end.x - inset)
				m.rect(Rect2(x0, r.position.y + inset, x1 - x0, mid_y - r.position.y - inset - lw), light, low)
			m.rect(Rect2(r.position.x + r.size.x * 0.17 + lw, mid_y + lw, r.size.x * 0.33 - lw * 2.0, r.end.y - mid_y - inset - lw), light, low)
			cut.call(Vector2(r.position.x, mid_y), Vector2(r.end.x, mid_y))
			for f: float in [0.33, 0.66]:
				var x: float = r.position.x + r.size.x * f
				cut.call(Vector2(x, r.position.y), Vector2(x, mid_y))
			for f: float in [0.17, 0.5, 0.83]:
				var x: float = r.position.x + r.size.x * f
				cut.call(Vector2(x, mid_y), Vector2(x, r.end.y))
		Pattern.RIVET:
			# Iron alone gets a soft band of sheen; the other materials stay matte.
			var shine: Color = Color(col.lightened(0.55), 0.38)
			var none: Color = Color(shine, 0.0)
			var lean: float = r.size.y * 0.35
			var top: float = r.position.y + inset
			var bottom: float = r.end.y - inset
			for f: Vector2 in [Vector2(0.24, 0.13), Vector2(0.56, 0.05)]:
				var x: float = r.position.x + r.size.x * f.x
				var w: float = r.size.x * f.y
				m.quad(Vector2(x + lean, top), Vector2(x + w + lean, top), Vector2(x + w, bottom), Vector2(x, bottom), none, shine, shine, none)
				m.quad(Vector2(x + w + lean, top), Vector2(x + w * 2.0 + lean, top), Vector2(x + w * 2.0, bottom), Vector2(x + w, bottom), shine, none, none, shine)
			cut.call(Vector2(r.position.x + r.size.x * 0.22, r.get_center().y), Vector2(r.end.x - r.size.x * 0.22, r.get_center().y))
			var dot: float = maxf(r.size.y * 0.09, 2.0)
			for fx: float in [0.1, 0.9]:
				for fy: float in [0.3, 0.72]:
					var at: Vector2 = r.position + Vector2(r.size.x * fx, r.size.y * fy)
					m.disc(at, Vector2.ONE * (dot + 1.0), ink, ink, 12)
					m.disc(at - Vector2(dot, dot) * 0.2, Vector2.ONE * dot * 0.72, col.lightened(0.6), col.lightened(0.25), 12)
		Pattern.PLANK:
			# Three long planks with pegged ends.
			for f: float in [0.36, 0.68]:
				var y: float = r.position.y + r.size.y * f
				cut.call(Vector2(r.position.x, y), Vector2(r.end.x, y))
			var peg: float = maxf(r.size.y * 0.07, 1.5)
			for fx: float in [0.05, 0.95]:
				for fy: float in [0.2, 0.52, 0.84]:
					m.disc(r.position + Vector2(r.size.x * fx, r.size.y * fy), Vector2.ONE * peg, ink, ink, 10)
		Pattern.HATCH:
			# Diagonal cross hatching for the dense lead slab.
			var n: int = 4
			var d: float = r.size.y * 0.32
			for k: int in n:
				var x: float = r.position.x + r.size.x * (float(k) + 0.5) / float(n)
				cut.call(Vector2(x - d, r.position.y + r.size.y * 0.2), Vector2(x + d, r.end.y - r.size.y * 0.2))
				cut.call(Vector2(x + d, r.position.y + r.size.y * 0.2), Vector2(x - d, r.end.y - r.size.y * 0.2))


## The crown's outline in a rect, clockwise on screen from the top-left point.
static func crown_points(r: Rect2) -> PackedVector2Array:
	var out: PackedVector2Array = PackedVector2Array()
	for u: Vector2 in [Vector2(0.0, 0.0), Vector2(0.22, 0.38), Vector2(0.5, 0.0), Vector2(0.78, 0.38), Vector2(1.0, 0.0), Vector2(1.0, 1.0), Vector2(0.0, 1.0)]:
		out.append(r.position + u * r.size)
	return out


## The crown's far side, drawn before whatever stands in the crown.
static func draw_crown_back(ci: CanvasItem, r: Rect2, col: Color, vp: Vector2, alpha: float = 1.0) -> void:
	var s: Vector2 = _whole(r.size)
	var near: Vector2 = _near(vp, r)
	_place(ci, ShapeMesh.cached(["crown back", s, col, near], func(m: ShapeMesh) -> void:
		_add_depth(m, crown_points(Rect2(Vector2.ZERO, s)), col, near, maxf(s.x * 0.05, 2.0))), r, s, alpha)


## The crown's face: gold points with pearl tips, a darker band and three gems (blue in the middle).
static func draw_crown(ci: CanvasItem, r: Rect2, col: Color, alpha: float = 1.0) -> void:
	var s: Vector2 = _whole(r.size)
	_place(ci, crown_mesh(s, col), r, s, alpha)


static func crown_mesh(s: Vector2, col: Color) -> ArrayMesh:
	return ShapeMesh.cached(["crown", s, col], func(m: ShapeMesh) -> void:
		var pts: PackedVector2Array = crown_points(Rect2(Vector2.ZERO, s))
		var ink_w: float = maxf(s.x * 0.06, 2.5)
		m.fill(pts, col.lightened(0.28), col.darkened(0.08))
		# The right half of each point turns away from the light.
		for f: Vector2 in [Vector2(0.0, 0.22), Vector2(0.5, 0.78)]:
			var shade: Color = Color(col.darkened(0.4), 0.35)
			m.fill(PackedVector2Array([Vector2(s.x * f.x, 0.0), Vector2(s.x * f.y, s.y * 0.38), Vector2(s.x * f.y, s.y * 0.66), Vector2(s.x * f.x, s.y * 0.66)]), shade, Color(shade, 0.0))
		var band: Rect2 = Rect2(0.0, s.y * 0.66, s.x, s.y * 0.34)
		m.rect(band, col.darkened(0.08), col.darkened(0.28))
		m.rect(Rect2(band.position, Vector2(s.x, maxf(band.size.y * 0.18, 1.5))), col.lightened(0.45), col.lightened(0.25))
		m.stroke(pts, INK, ink_w, true)
		m.line(band.position, Vector2(s.x, band.position.y), INK, ink_w * 0.7)
		var gem: float = maxf(0.075 * s.x, 2.5)
		for f: float in [0.22, 0.5, 0.78]:
			var at: Vector2 = Vector2(s.x * f, s.y * 0.83)
			var stone: Color = Color("#4fa3e6") if f == 0.5 else Color(0.85, 0.25, 0.3)
			m.disc(at, Vector2.ONE * (gem + ink_w * 0.4), INK, INK, 14)
			m.disc(at, Vector2.ONE * gem, stone.lightened(0.15), stone.darkened(0.15), 14)
			m.disc(at - Vector2(gem, gem) * 0.3, Vector2.ONE * gem * 0.35, Color(1, 1, 1, 0.75), Color(1, 1, 1, 0.5), 8)
		var pearl: float = maxf(0.07 * s.x, 2.5)
		for f: float in [0.0, 0.5, 1.0]:
			var tip: Vector2 = Vector2(s.x * f, 0.0)
			m.disc(tip, Vector2.ONE * (pearl + ink_w * 0.4), INK, INK, 14)
			m.disc(tip, Vector2.ONE * pearl, Color.WHITE, Color("#f5e3a0"), 14))


## A stone keep filling the screen rect r, merlons above it, with its top and inner side showing.
static func draw_keep(ci: CanvasItem, r: Rect2, col: Color, vp: Vector2) -> void:
	var s: Vector2 = _whole(r.size)
	var near: Vector2 = _near(vp, r)
	_place(ci, ShapeMesh.cached(["keep", s, col, near], func(m: ShapeMesh) -> void:
		_add_keep(m, Rect2(Vector2.ZERO, s), col, near)), r, s)


static func _add_keep(m: ShapeMesh, k: Rect2, col: Color, vp: Vector2) -> void:
	var ink_w: float = maxf(k.size.y * 0.07, 3.0)
	var merlon: float = k.size.x / 7.0
	_add_depth(m, _corners(k), col, vp, ink_w * 0.8)
	for i: int in 4:
		var mr: Rect2 = Rect2(merlon * float(i) * 2.0, -merlon * 0.55, merlon, merlon * 0.6)
		_add_depth(m, _corners(mr), col, vp, ink_w * 0.6)
		m.rect(mr, col.lightened(0.24), col.lightened(0.06))
		m.stroke(_corners(mr), INK, ink_w * 0.8, true)
	m.rect(k, col.lightened(0.08), col.darkened(0.3))
	# Courses of stone, offset every other row, some stones a little lighter or darker.
	var rows: int = 3
	var rh: float = k.size.y / float(rows)
	var joint: Color = col.darkened(0.45)
	var thin: float = maxf(ink_w * 0.5, 1.5)
	for row: int in rows:
		var y: float = rh * float(row)
		var off: float = 0.0 if row % 2 == 0 else 0.5
		for c: int in range(-1, 7):
			var x0: float = maxf((float(c) + off) * k.size.x / 6.0, 0.0)
			var x1: float = minf((float(c) + off + 1.0) * k.size.x / 6.0, k.size.x)
			if x1 - x0 < 3.0:
				continue
			var tone: int = (c * 5 + row * 3 + 10) % 4
			var tint: Color = Color(1, 1, 1, 0.07) if tone == 0 else Color(0, 0, 0, 0.1 if tone == 1 else 0.0)
			m.rect(Rect2(x0, y, x1 - x0, rh), tint, tint)
			m.rect(Rect2(x0 + thin, y + thin * 0.5, x1 - x0 - thin, maxf(rh * 0.09, 1.0)), Color(1, 1, 1, 0.16), Color(1, 1, 1, 0.05))
			if x0 > 2.0:
				m.line(Vector2(x0, y), Vector2(x0, y + rh), joint, thin)
		if row > 0:
			m.line(Vector2(0.0, y), Vector2(k.size.x, y), joint, thin)
	var dw: float = k.size.x * 0.18
	var door: Vector2 = Vector2(k.size.x * 0.5, k.size.y)
	var arch: PackedVector2Array = PackedVector2Array([door + Vector2(-dw * 0.5, 0.0)])
	for i: int in 9:
		arch.append(door + Vector2(0.0, -k.size.y * 0.6) + Vector2.from_angle(PI + PI * float(i) / 8.0) * dw * 0.5)
	arch.append(door + Vector2(dw * 0.5, 0.0))
	m.fill(arch, Color("#15171f"), Color("#363a48"))
	m.stroke(arch, INK, ink_w * 0.8)
	m.stroke(_corners(k), INK, ink_w, true)


## Corners of a rect, clockwise from the top-left.
static func _corners(r: Rect2) -> PackedVector2Array:
	return PackedVector2Array([r.position, Vector2(r.end.x, r.position.y), r.end, Vector2(r.position.x, r.end.y)])


## How far a shape's back edge moves toward the vanishing point, as a share of the distance.
const DEPTH: float = 0.055


## The side faces of a flat shape pushed back toward the vanishing point `vp`, one-point
## perspective style. Returns one entry per edge of `pts`: {"quad", "shade", "seen"}, where
## shade runs from 1 (faces straight up) to -1 (faces straight down) and seen says whether
## the face turns toward the viewer.
static func depth_faces(pts: PackedVector2Array, vp: Vector2, depth: float = DEPTH) -> Array[Dictionary]:
	var faces: Array[Dictionary] = []
	var n: int = pts.size()
	if n < 3:
		return faces
	var area: float = 0.0
	for i: int in n:
		area += pts[i].cross(pts[(i + 1) % n])
	var turn: float = 1.0 if area > 0.0 else -1.0
	for i: int in n:
		var a: Vector2 = pts[i]
		var b: Vector2 = pts[(i + 1) % n]
		var e: Vector2 = b - a
		var out: Vector2 = Vector2(e.y, -e.x) * turn
		var seen: bool = e.length_squared() > 0.01 and out.dot(vp - (a + b) * 0.5) > 0.0
		var quad: PackedVector2Array = PackedVector2Array([a, b, b + (vp - b) * depth, a + (vp - a) * depth])
		faces.append({"quad": quad, "shade": -out.normalized().y if seen else 0.0, "seen": seen})
	return faces


## Fills the faces of `depth_faces` that turn toward the viewer: tops lit, sides and undersides
## in shade, all fading a little with depth, then inks the back rim and the silhouette edges.
## Draw it before the front face.
static func draw_depth(ci: CanvasItem, pts: PackedVector2Array, col: Color, vp: Vector2, alpha: float = 1.0, ink_w: float = 2.5) -> void:
	var m: ShapeMesh = ShapeMesh.new()
	_add_depth(m, pts, col, vp, ink_w, alpha)
	m.draw(ci)


static func _add_depth(m: ShapeMesh, pts: PackedVector2Array, col: Color, vp: Vector2, ink_w: float, alpha: float = 1.0) -> void:
	var faces: Array[Dictionary] = depth_faces(pts, vp)
	if faces.is_empty():
		return
	for f: Dictionary in faces:
		if not f["seen"]:
			continue
		var tones: Array[Color] = face_tones(col, f["shade"])
		var near: Color = Color(tones[0], alpha)
		var far: Color = Color(tones[1], alpha)
		var q: PackedVector2Array = f["quad"]
		m.quad(q[0], q[1], q[2], q[3], near, near, far, far)
	var edge: Color = Color(INK, alpha)
	var n: int = faces.size()
	for i: int in n:
		var f: Dictionary = faces[i]
		var quad: PackedVector2Array = f["quad"]
		if f["seen"]:
			m.line(quad[3], quad[2], edge, ink_w)
		if bool(f["seen"]) != bool(faces[(i + n - 1) % n]["seen"]):
			m.line(quad[0], quad[3], edge, ink_w)


## Near and far colours of a side face, for a shade from `depth_faces`. Only lightness changes,
## so a material keeps its hue on every face.
static func face_tones(col: Color, shade: float) -> Array[Color]:
	if shade > 0.3:
		return [col.lightened(0.38 * shade), col.lightened(0.2 * shade)]
	var under: float = 0.18 * maxf(-shade, 0.0)
	return [col.darkened(0.32 + under), col.darkened(0.46 + under)]


## A soft shadow on the ground, darkest in the middle.
static func draw_shadow(ci: CanvasItem, c: Vector2, radii: Vector2, strength: float = 0.28) -> void:
	if radii.x < 1.0 or radii.y < 0.5:
		return
	ci.draw_mesh(soft_disc(), null, Transform2D(0.0, radii, 0.0, c), Color(0, 0, 0, strength))


## A white disc one unit in radius that fades out toward its edge. Tint and stretch it to taste.
static func soft_disc() -> ArrayMesh:
	return ShapeMesh.cached(["soft disc"], func(m: ShapeMesh) -> void:
		m.disc(Vector2.ZERO, Vector2.ONE, Color.WHITE, Color(1, 1, 1, 0.0), 28))


## Shade under something resting on a surface: dark along the top edge of r, gone at the bottom.
static func draw_contact(ci: CanvasItem, r: Rect2, strength: float = 0.4) -> void:
	if r.size.x > 1.0 and r.size.y > 0.5:
		ci.draw_mesh(ShapeMesh.cached(["contact"], func(m: ShapeMesh) -> void:
			# Soft at both ends as well, so it has no hard corners.
			var none: Color = Color(1, 1, 1, 0.0)
			m.quad(Vector2(0, 0), Vector2(0.1, 0), Vector2(0.1, 1), Vector2(0, 1), none, Color.WHITE, none, none)
			m.rect(Rect2(0.1, 0, 0.8, 1), Color.WHITE, none)
			m.quad(Vector2(1, 0), Vector2(0.9, 0), Vector2(0.9, 1), Vector2(1, 1), none, Color.WHITE, none, none)), null, Transform2D(0.0, r.size, 0.0, r.position), Color(0, 0, 0, strength))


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
		# Seen from a little above, so the top face shows.
		var vp: Vector2 = Vector2(size.x * 0.5, -size.y * 3.0)
		r.position.y += h * 0.15
		BlockArt.draw_block(self, r, colour, pattern, 0.45 if dim else 1.0, vp)
