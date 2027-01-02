class_name ShapeMesh
extends RefCounted
## Collects shaded triangles and smooth-edged strokes, so a whole object draws in one call instead
## of one call per line. Shapes that keep their look from frame to frame come from the cache.

## Width of the soft edge on strokes, in pixels.
const FEATHER: float = 1.0
const MAX_CACHED: int = 256

static var _cache: Dictionary = {}

var _points: PackedVector2Array = PackedVector2Array()
var _colours: PackedColorArray = PackedColorArray()
var _indices: PackedInt32Array = PackedInt32Array()


## The mesh stored under `key`, built with `fill` (which gets an empty ShapeMesh) the first time.
static func cached(key: Array, fill: Callable) -> ArrayMesh:
	if _cache.has(key):
		return _cache[key]
	if _cache.size() >= MAX_CACHED:
		_cache.clear()
	var shape: ShapeMesh = ShapeMesh.new()
	fill.call(shape)
	var mesh: ArrayMesh = shape.to_mesh()
	_cache[key] = mesh
	return mesh


static func cached_count() -> int:
	return _cache.size()


func to_mesh() -> ArrayMesh:
	var mesh: ArrayMesh = ArrayMesh.new()
	if _indices.is_empty():
		return mesh
	var arrays: Array = []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = _points
	arrays[Mesh.ARRAY_COLOR] = _colours
	arrays[Mesh.ARRAY_INDEX] = _indices
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	return mesh


## Draws everything collected so far at once, for shapes that change every frame.
func draw(ci: CanvasItem) -> void:
	if not _indices.is_empty():
		RenderingServer.canvas_item_add_triangle_array(ci.get_canvas_item(), _indices, _points, _colours)


func quad(a: Vector2, b: Vector2, c: Vector2, d: Vector2, ca: Color, cb: Color, cc: Color, cd: Color) -> void:
	var n: int = _points.size()
	_points.append_array([a, b, c, d])
	_colours.append_array([ca, cb, cc, cd])
	_indices.append_array([n, n + 1, n + 2, n, n + 2, n + 3])


## A rect shaded from top to bottom.
func rect(r: Rect2, top: Color, bottom: Color) -> void:
	quad(r.position, Vector2(r.end.x, r.position.y), r.end, Vector2(r.position.x, r.end.y), top, top, bottom, bottom)


## A filled outline shaded from its highest point to its lowest.
func fill(pts: PackedVector2Array, top: Color, bottom: Color) -> void:
	var tris: PackedInt32Array = Geometry2D.triangulate_polygon(pts)
	if tris.is_empty():
		return
	var low: float = pts[0].y
	var high: float = pts[0].y
	for p: Vector2 in pts:
		low = minf(low, p.y)
		high = maxf(high, p.y)
	var n: int = _points.size()
	for p: Vector2 in pts:
		_points.append(p)
		_colours.append(top.lerp(bottom, (p.y - low) / maxf(high - low, 0.001)))
	for i: int in tris:
		_indices.append(n + i)


## A disc, `mid` in the centre and `rim` at the edge.
func disc(at: Vector2, radii: Vector2, mid: Color, rim: Color, steps: int = 20) -> void:
	var n: int = _points.size()
	_points.append(at)
	_colours.append(mid)
	for i: int in steps:
		_points.append(at + Vector2.from_angle(TAU * float(i) / float(steps)) * radii)
		_colours.append(rim)
		_indices.append_array([n, n + 1 + i, n + 1 + (i + 1) % steps])


## The band between an outline and a smaller copy of itself, lit from the upper left like a
## chamfered edge.
func chamfer(outer: PackedVector2Array, inner: PackedVector2Array, col: Color) -> void:
	var n: int = mini(outer.size(), inner.size())
	for i: int in n:
		var j: int = (i + 1) % n
		var e: Vector2 = outer[j] - outer[i]
		if e.length_squared() < 0.0001:
			continue
		var c: Color = lit(col, Vector2(e.y, -e.x).normalized())
		quad(outer[i], outer[j], inner[j], inner[i], c, c, c, c)


## Colour of a surface whose edge faces `out` on screen: brighter up and left, darker down and right.
static func lit(col: Color, out: Vector2) -> Color:
	var k: float = out.dot(Vector2(-0.35, -0.94))
	return col.lightened(0.34 * k) if k > 0.0 else col.darkened(-0.34 * k)


## A line through `pts` with mitred corners and soft edges.
func stroke(pts: PackedVector2Array, col: Color, width: float, closed: bool = false) -> void:
	var n: int = pts.size()
	if n < 2:
		return
	var clear: Color = Color(col, 0.0)
	var half: float = maxf(width * 0.5 - FEATHER * 0.5, 0.25)
	var base: int = _points.size()
	for i: int in n:
		var before: Vector2 = pts[(i + n - 1) % n] if closed or i > 0 else pts[i]
		var after: Vector2 = pts[(i + 1) % n] if closed or i < n - 1 else pts[i]
		var d0: Vector2 = (pts[i] - before).normalized()
		var d1: Vector2 = (after - pts[i]).normalized()
		if d0 == Vector2.ZERO:
			d0 = d1
		if d1 == Vector2.ZERO:
			d1 = d0
		var side: Vector2 = (d0 + d1).orthogonal().normalized()
		if side == Vector2.ZERO:
			side = d0.orthogonal()
		# Longer across a corner, so the line keeps its width, but never a long spike.
		var reach: float = minf(1.0 / maxf(absf(side.dot(d0.orthogonal())), 0.01), 1.8)
		_points.append_array([pts[i] + side * (half + FEATHER) * reach, pts[i] + side * half * reach,
				pts[i] - side * half * reach, pts[i] - side * (half + FEATHER) * reach])
		_colours.append_array([clear, col, col, clear])
	for i: int in (n if closed else n - 1):
		var a: int = base + i * 4
		var b: int = base + ((i + 1) % n) * 4
		for k: int in 3:
			_indices.append_array([a + k, b + k, b + k + 1, a + k, b + k + 1, a + k + 1])


func line(a: Vector2, b: Vector2, col: Color, width: float) -> void:
	stroke(PackedVector2Array([a, b]), col, width)
