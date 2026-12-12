class_name BattleCanvas
extends Control
## Draws the field, both towers and every animation, and turns drags into aims and block positions.

signal fired(angle: float, power: float)
signal ghost_moved(ok: bool)

const SKY_TOP: Color = Color(0.16, 0.22, 0.38)
const SKY_LOW: Color = Color(0.86, 0.62, 0.45)
const HILL: Color = Color(0.29, 0.31, 0.42)
const GROUND: Color = Color(0.25, 0.33, 0.22)
const GROUND_TOP: Color = Color(0.4, 0.52, 0.3)
const KEEP: Color = Color(0.42, 0.42, 0.47)
const BARREL: Color = Color(0.16, 0.17, 0.2)
const BALL: Color = Color(0.1, 0.1, 0.12)
const GOOD_GHOST: Color = Color(0.4, 0.95, 0.5)
const BAD_GHOST: Color = Color(1.0, 0.35, 0.35)
## Flight playback speed against real time, and the longest a flight may take on screen.
const FLIGHT_SPEED: float = 1.6
const MAX_FLIGHT_TIME: float = 3.5
const GUIDE_POINTS: int = 45
const MIN_DRAG: float = 30.0
const TOPPLE_TIME: float = 0.8
const DROP_TIME: float = 0.35
const DROP_HEIGHT: float = 2.5
const GROUND_SHARE: float = 0.1
const OUTLINE: float = 3.0

var game: SiegeGame
var input_on: bool = false
## Block kind being placed, or -1 while aiming.
var place_kind: int = -1
var ghost_x: float = 0.0
var aim_angle: float = 45.0
var aim_power: float = 0.6
var rival_angle: float = 45.0

var _px: float = 0.0
var _dragging: bool = false
var _drag_from: Vector2 = Vector2.ZERO
var _drag_to: Vector2 = Vector2.ZERO
var _on_flight: Callable = Callable()
var _on_impact: Callable = Callable()
var _on_drop: Callable = Callable()
var _flying: bool = false
var _flight: PackedVector2Array = PackedVector2Array()
var _flight_rate: float = 0.0
var _flight_t: float = 0.0
var _impact_left: float = -1.0
var _drop_side: int = -1
var _drop_index: int = 0
var _drop_t: float = 0.0
var _shake: float = 0.0
var _shake_off: Vector2 = Vector2.ZERO
var _parts: Array[Dictionary] = []
var _flashes: Array[Dictionary] = []
var _falls: Array[Dictionary] = []


func _ready() -> void:
	clip_contents = true
	mouse_filter = Control.MOUSE_FILTER_STOP


func _process(delta: float) -> void:
	if game == null:
		return
	_fit(delta)
	if _flying:
		_flight_t += delta * _flight_rate
		if _flight_t >= float(_flight.size() - 1):
			_flying = false
			_finish(_on_flight)
	if _drop_side >= 0:
		_drop_t += delta
		if _drop_t >= DROP_TIME:
			_drop_side = -1
			_shake = maxf(_shake, 0.08)
			_finish(_on_drop)
	_shake = maxf(0.0, _shake - delta)
	_shake_off = Vector2(randf_range(-1.0, 1.0), randf_range(-1.0, 1.0)) * _shake * 60.0
	_step_effects(delta)
	if _impact_left >= 0.0:
		_impact_left -= delta
		if _impact_left < 0.0:
			_finish(_on_impact)
	queue_redraw()


func _step_effects(delta: float) -> void:
	for i: int in range(_parts.size() - 1, -1, -1):
		var p: Dictionary = _parts[i]
		p["life"] = float(p["life"]) - delta
		if float(p["life"]) <= 0.0:
			_parts.remove_at(i)
			continue
		var v: Vector2 = p["vel"]
		v.y -= game.bal.gravity * delta
		p["vel"] = v
		p["pos"] = (p["pos"] as Vector2) + v * delta
	for i: int in range(_flashes.size() - 1, -1, -1):
		_flashes[i]["t"] = float(_flashes[i]["t"]) + delta
		if float(_flashes[i]["t"]) > 0.35:
			_flashes.remove_at(i)
	for i: int in range(_falls.size() - 1, -1, -1):
		_falls[i]["t"] = float(_falls[i]["t"]) + delta
		if float(_falls[i]["t"]) > TOPPLE_TIME:
			_falls.remove_at(i)


## True while a flight, impact, fall or drop is still playing.
func is_animating() -> bool:
	return _flying or _impact_left >= 0.0 or _drop_side >= 0 or not _falls.is_empty()


# --- Animations. Each calls `done` once it has finished playing. ---


func _finish(done: Callable) -> void:
	if done.is_valid():
		done.call()


func fly(s: SiegeShot, done: Callable) -> void:
	_on_flight = done
	_flight = s.points
	_flight_t = 0.0
	var real_time: float = float(maxi(_flight.size() - 1, 1)) * game.bal.step
	_flight_rate = maxf(FLIGHT_SPEED, real_time / MAX_FLIGHT_TIME) / game.bal.step
	_flying = true


## Plays what a resolved shot did. Pass the hit block's rect and colour from before the shot was resolved.
func impact(s: SiegeShot, o: SiegeGame.Outcome, hit_rect: Rect2, hit_colour: Color, done: Callable) -> void:
	_on_impact = done
	var wait: float = 0.3
	match s.hit:
		SiegeShot.Hit.GROUND:
			_burst(s.end, GROUND_TOP.darkened(0.3), 8, 2.5)
		SiegeShot.Hit.KEEP:
			_burst(s.end, KEEP, 8, 3.0)
		SiegeShot.Hit.BLOCK:
			_burst(s.end, hit_colour, 6, 3.0)
	if s.hit != SiegeShot.Hit.MISS:
		_flashes.append({"pos": s.end, "t": 0.0, "big": s.hit == SiegeShot.Hit.BLOCK})
	if o.damage > 0.0:
		_shake = 0.25
	if o.broke:
		for k: int in 14:
			var at: Vector2 = hit_rect.position + Vector2(randf() * hit_rect.size.x, randf() * hit_rect.size.y)
			_burst(at, hit_colour, 1, 4.0)
		_shake = 0.35
	for t: SiegeTower.Topple in o.topples:
		_add_fall(t)
		wait = TOPPLE_TIME
	_impact_left = wait


## Drops the block that was just put under the crown of this side's tower.
func drop(side: int, done: Callable) -> void:
	_on_drop = done
	_drop_side = side
	_drop_index = maxi(game.towers[side].block_count() - 1, 0)
	_drop_t = 0.0


func _burst(at: Vector2, col: Color, count: int, speed: float) -> void:
	for k: int in count:
		var dir: Vector2 = Vector2.from_angle(randf_range(0.1, PI - 0.1))
		_parts.append({
			"pos": at,
			"vel": dir * speed * randf_range(0.5, 1.2),
			"col": col.lerp(Color.WHITE, randf() * 0.2),
			"life": randf_range(0.45, 0.8),
			"size": randf_range(0.08, 0.18),
		})


func _add_fall(t: SiegeTower.Topple) -> void:
	if t.blocks.is_empty():
		return
	var shapes: Array[PackedVector2Array] = []
	var cols: Array[Color] = []
	for i: int in t.blocks.size():
		var b: SiegeTower.Block = t.blocks[i]
		var r: Rect2 = Rect2(b.x - b.def.width * 0.5, t.bottoms[i], b.def.width, b.def.height)
		shapes.append(_shape(b.def, r))
		cols.append(b.def.colour)
	var first: SiegeTower.Block = t.blocks[0]
	var pivot: Vector2 = Vector2(first.x + t.dir * first.def.width * 0.5, t.bottoms[0])
	_falls.append({"shapes": shapes, "cols": cols, "pivot": pivot, "dir": t.dir, "t": 0.0})


# --- Input ---


func begin_place(kind: int) -> void:
	place_kind = kind
	_dragging = false
	var t: SiegeTower = game.towers[SiegeGame.PLAYER]
	set_ghost(t.support_x())


func end_place() -> void:
	place_kind = -1
	_dragging = false


func ghost_ok() -> bool:
	if place_kind < 0:
		return false
	return game.towers[SiegeGame.PLAYER].can_place(game.bal.blocks[place_kind], ghost_x)


func set_ghost(x: float) -> void:
	var r: Vector2 = game.towers[SiegeGame.PLAYER].place_range(game.bal.blocks[place_kind])
	ghost_x = clampf(x, r.x, r.y)
	ghost_moved.emit(ghost_ok())


func _gui_input(event: InputEvent) -> void:
	if game == null or not input_on:
		_dragging = false
		return
	if event is InputEventMouseButton:
		var mb: InputEventMouseButton = event
		if mb.button_index != MOUSE_BUTTON_LEFT:
			return
		if mb.pressed:
			_press(mb.position)
		elif _dragging:
			_release(mb.position)
		accept_event()
	elif event is InputEventMouseMotion and _dragging:
		var mm: InputEventMouseMotion = event
		_move(mm.position)
		accept_event()


func _press(at: Vector2) -> void:
	_dragging = true
	_drag_from = at
	_drag_to = at
	if place_kind >= 0:
		set_ghost(_to_world(at).x)


func _move(at: Vector2) -> void:
	_drag_to = at
	if place_kind >= 0:
		set_ghost(_to_world(at).x)
		return
	_update_aim()


func _release(at: Vector2) -> void:
	_drag_to = at
	_dragging = false
	if place_kind >= 0:
		return
	if (_drag_to - _drag_from).length() < MIN_DRAG:
		return
	_update_aim()
	fired.emit(aim_angle, aim_power)


func _update_aim() -> void:
	var pull: Vector2 = _drag_from - _drag_to
	if pull.length() < MIN_DRAG:
		return
	var deg: float = rad_to_deg(atan2(-pull.y, pull.x))
	if deg < -90.0:
		deg = game.bal.max_angle
	aim_angle = clampf(deg, game.bal.min_angle, game.bal.max_angle)
	aim_power = clampf(pull.length() / _max_drag(), 0.0, 1.0)


func _max_drag() -> float:
	return maxf(minf(size.x, size.y) * 0.6, 100.0)


func is_aiming() -> bool:
	return _dragging and place_kind < 0 and (_drag_to - _drag_from).length() >= MIN_DRAG


# --- World to screen ---


func _fit(delta: float) -> void:
	if size.x < 1.0 or size.y < 1.0:
		return
	var tallest: float = maxf(game.towers[0].top_y(), game.towers[1].top_y())
	var need_h: float = maxf(6.5, tallest + 2.6)
	var world_w: float = game.level.distance + 8.0
	var target: float = minf(size.x / world_w, size.y * (1.0 - GROUND_SHARE) / need_h)
	_px = target if _px <= 0.0 else lerpf(_px, target, clampf(delta * 3.0, 0.0, 1.0))


func _ground_y() -> float:
	return size.y * (1.0 - GROUND_SHARE)


func _to_screen(p: Vector2) -> Vector2:
	return Vector2(size.x * 0.5 + p.x * _px, _ground_y() - p.y * _px) + _shake_off


func _to_world(p: Vector2) -> Vector2:
	var q: Vector2 = p - _shake_off
	return Vector2((q.x - size.x * 0.5) / _px, (_ground_y() - q.y) / _px)


# --- Drawing ---


func _draw() -> void:
	if game == null or size.x < 1.0:
		return
	if _px <= 0.0:
		_fit(1.0)
	_draw_backdrop()
	for side: int in 2:
		_draw_tower(side)
	_draw_plumb()
	_draw_ghost()
	_draw_aim()
	_draw_falls()
	_draw_ball()
	_draw_effects()


func _draw_backdrop() -> void:
	var w: float = size.x
	var g: float = _ground_y()
	draw_polygon(PackedVector2Array([Vector2.ZERO, Vector2(w, 0.0), Vector2(w, g), Vector2(0.0, g)]),
		PackedColorArray([SKY_TOP, SKY_TOP, SKY_LOW, SKY_LOW]))
	var hills: PackedVector2Array = PackedVector2Array()
	hills.append(Vector2(0.0, g))
	for i: int in 13:
		var x: float = w * float(i) / 12.0
		hills.append(Vector2(x, g - size.y * (0.12 + 0.07 * sin(float(i) * 1.7) + 0.04 * sin(float(i) * 4.1))))
	hills.append(Vector2(w, g))
	draw_colored_polygon(hills, HILL)
	draw_rect(Rect2(0.0, g, w, size.y - g), GROUND)
	draw_rect(Rect2(0.0, g, w, 8.0), GROUND_TOP)
	for t: SiegeTower in game.towers:
		var k: Rect2 = t.keep_rect()
		var pts: PackedVector2Array = _screen_poly(_rect_points(k))
		draw_colored_polygon(pts, KEEP)
		_outline(pts, KEEP.darkened(0.5))
		var door: Vector2 = _to_screen(Vector2(t.base_x, 0.0))
		var dw: float = k.size.x * 0.18 * _px
		var dh: float = k.size.y * 0.6 * _px
		draw_rect(Rect2(door.x - dw * 0.5, door.y - dh, dw, dh), KEEP.darkened(0.55))
		draw_circle(door - Vector2(0.0, dh), dw * 0.5, KEEP.darkened(0.55))


func _draw_tower(side: int) -> void:
	var t: SiegeTower = game.towers[side]
	var lift: float = 0.0
	if _drop_side == side:
		var k: float = clampf(_drop_t / DROP_TIME, 0.0, 1.0)
		lift = DROP_HEIGHT * (1.0 - k * k)
	if t.has_crown():
		_draw_barrel(side, lift)
	for i: int in t.blocks.size():
		var r: Rect2 = t.block_rect(i)
		if _drop_side == side and i >= _drop_index:
			r.position.y += lift
		var b: SiegeTower.Block = t.blocks[i]
		var pts: PackedVector2Array = _screen_poly(_shape(b.def, r))
		draw_colored_polygon(pts, b.def.colour)
		_outline(pts, b.def.colour.darkened(0.6))
		if b.def == game.bal.crown:
			_draw_gems(r)
		if b.hp < b.def.hp:
			_draw_cracks(r, 1.0 - b.hp / b.def.hp, b.def.colour.darkened(0.65))


func _draw_barrel(side: int, lift: float) -> void:
	var t: SiegeTower = game.towers[side]
	var crown: Rect2 = t.block_rect(t.blocks.size() - 1)
	var base: Vector2 = Vector2(crown.get_center().x, crown.position.y + crown.size.y * 0.45 + lift)
	var deg: float = aim_angle if side == SiegeGame.PLAYER else rival_angle
	var dir: Vector2 = Vector2(cos(deg_to_rad(deg)) * game.facing(side), sin(deg_to_rad(deg)))
	var a: Vector2 = _to_screen(base)
	var b: Vector2 = _to_screen(base + dir * 0.85)
	draw_line(a, b, BARREL, maxf(0.24 * _px, 6.0))
	draw_circle(b, maxf(0.13 * _px, 3.0), BARREL.lightened(0.15))


func _draw_gems(r: Rect2) -> void:
	for f: float in [0.22, 0.5, 0.78]:
		draw_circle(_to_screen(r.position + Vector2(r.size.x * f, r.size.y * 0.28)), maxf(0.06 * _px, 2.0), Color(0.75, 0.2, 0.25))


func _draw_cracks(r: Rect2, frac: float, col: Color) -> void:
	var n: int = clampi(int(ceil(frac * 3.0)), 1, 3)
	for c: int in n:
		var x0: float = 0.2 + 0.3 * float(c)
		var pts: PackedVector2Array = PackedVector2Array()
		for s: int in 4:
			var fx: float = x0 + (0.06 if s % 2 == 0 else -0.05)
			var fy: float = 1.0 - 0.22 * float(s)
			pts.append(_to_screen(r.position + Vector2(r.size.x * fx, r.size.y * fy)))
		draw_polyline(pts, col, 2.0)


func _draw_plumb() -> void:
	var t: SiegeTower = game.towers[SiegeGame.PLAYER]
	if not t.has_crown():
		return
	var lean: float = t.lean_ratio()
	var col: Color = Ui.MUTED.lerp(Ui.BAD, clampf((lean - 0.35) / 0.6, 0.0, 1.0))
	col.a = 0.85
	var top: Vector2 = _to_screen(Vector2(t.base_x, t.top_y() + 0.5))
	var bottom: Vector2 = _to_screen(Vector2(t.base_x, game.bal.keep_height))
	draw_dashed_line(top, bottom, col, 2.0, 8.0)
	draw_circle(top, 4.0, col)
	var bob: PackedVector2Array = PackedVector2Array([
		bottom + Vector2(0.0, -14.0), bottom + Vector2(6.0, -6.0), bottom, bottom + Vector2(-6.0, -6.0)])
	draw_colored_polygon(bob, col)
	if lean > 0.6:
		_text("lean %d%%" % int(round(lean * 100.0)), top + Vector2(10.0, 0.0), col, 24, HORIZONTAL_ALIGNMENT_LEFT)


func _draw_ghost() -> void:
	if place_kind < 0:
		return
	var t: SiegeTower = game.towers[SiegeGame.PLAYER]
	var def: BlockDef = game.bal.blocks[place_kind]
	var ok: bool = ghost_ok()
	var r: Rect2 = Rect2(ghost_x - def.width * 0.5, t.top_y() + 0.45, def.width, def.height)
	var pts: PackedVector2Array = _screen_poly(_rect_points(r))
	var fill: Color = def.colour
	fill.a = 0.55
	draw_colored_polygon(pts, fill)
	_outline(pts, GOOD_GHOST if ok else BAD_GHOST, 4.0)
	var under: float = t.bottom_of(t.block_count())
	var guide: Color = (GOOD_GHOST if ok else BAD_GHOST)
	guide.a = 0.6
	draw_dashed_line(_to_screen(Vector2(ghost_x, r.position.y)), _to_screen(Vector2(ghost_x, under)), guide, 2.0, 6.0)
	var head: Vector2 = _to_screen(Vector2(ghost_x, under))
	draw_colored_polygon(PackedVector2Array([head, head + Vector2(-8.0, -12.0), head + Vector2(8.0, -12.0)]), guide)


func _draw_aim() -> void:
	if not is_aiming():
		return
	var pull_col: Color = Color(1, 1, 1, 0.5)
	draw_line(_drag_from, _drag_to, pull_col, 3.0)
	draw_arc(_drag_from, 14.0, 0.0, TAU, 24, pull_col, 3.0)
	var s: SiegeShot = game.plan_shot(SiegeGame.PLAYER, aim_angle, aim_power, GUIDE_POINTS)
	var n: int = s.points.size()
	for i: int in range(2, n, 3):
		var fade: float = 1.0 - float(i) / float(GUIDE_POINTS + 1)
		draw_circle(_to_screen(s.points[i]), 5.0, Color(1, 1, 1, 0.25 + 0.65 * fade))
	var t: SiegeTower = game.towers[SiegeGame.PLAYER]
	var at: Vector2 = _to_screen(Vector2(t.base_x, t.top_y() + 1.4))
	_text("angle %d   power %d%%" % [int(round(aim_angle)), int(round(aim_power * 100.0))], at, Color.WHITE, 30)


func _draw_falls() -> void:
	for f: Dictionary in _falls:
		var k: float = clampf(float(f["t"]) / TOPPLE_TIME, 0.0, 1.0)
		var tt: float = float(f["t"])
		var dir: float = f["dir"]
		var pivot: Vector2 = f["pivot"]
		var turn: float = -dir * deg_to_rad(85.0) * k * k
		var shift: Vector2 = Vector2(dir * 1.2 * tt, -0.5 * game.bal.gravity * tt * tt)
		var shapes: Array[PackedVector2Array] = f["shapes"]
		var cols: Array[Color] = f["cols"]
		for i: int in shapes.size():
			var moved: PackedVector2Array = PackedVector2Array()
			for p: Vector2 in shapes[i]:
				moved.append(pivot + (p - pivot).rotated(turn) + shift)
			var pts: PackedVector2Array = _screen_poly(moved)
			var col: Color = cols[i]
			col.a = 1.0 - k * k
			draw_colored_polygon(pts, col)
			var edge: Color = col.darkened(0.6)
			edge.a = col.a
			_outline(pts, edge)


func _draw_ball() -> void:
	if not _flying or _flight.size() == 0:
		return
	var i: int = clampi(int(_flight_t), 0, _flight.size() - 1)
	var j: int = mini(i + 1, _flight.size() - 1)
	var p: Vector2 = _flight[i].lerp(_flight[j], _flight_t - float(i))
	for k: int in range(1, 8):
		var back: int = maxi(i - k * 2, 0)
		draw_circle(_to_screen(_flight[back]), maxf(game.bal.shot_radius * _px * (1.0 - float(k) * 0.11), 2.0), Color(1, 1, 1, 0.22 - float(k) * 0.025))
	var sp: Vector2 = _to_screen(p)
	if sp.y < 0.0:
		var x: float = clampf(sp.x, 16.0, size.x - 16.0)
		draw_colored_polygon(PackedVector2Array([Vector2(x, 4.0), Vector2(x + 12.0, 22.0), Vector2(x - 12.0, 22.0)]), Color.WHITE)
		return
	draw_circle(sp, maxf(game.bal.shot_radius * _px, 5.0), BALL)


func _draw_effects() -> void:
	for p: Dictionary in _parts:
		var r: float = float(p["size"]) * _px
		var c: Vector2 = _to_screen(p["pos"])
		var col: Color = p["col"]
		col.a = clampf(float(p["life"]) * 2.5, 0.0, 1.0)
		draw_rect(Rect2(c - Vector2(r, r) * 0.5, Vector2(r, r)), col)
	for f: Dictionary in _flashes:
		var k: float = float(f["t"]) / 0.35
		var big: bool = f["big"]
		var r: float = (0.4 + k * (1.1 if big else 0.6)) * _px
		draw_circle(_to_screen(f["pos"]), r, Color(1.0, 0.92, 0.6, 0.6 * (1.0 - k)))


# --- Helpers ---


## Outline points of a block in world units, bottom-left first. The crown gets its points.
func _shape(def: BlockDef, r: Rect2) -> PackedVector2Array:
	if def != game.bal.crown:
		return _rect_points(r)
	var unit: Array[Vector2] = [
		Vector2(0.0, 0.0), Vector2(1.0, 0.0), Vector2(1.0, 1.0), Vector2(0.78, 0.62),
		Vector2(0.5, 1.0), Vector2(0.22, 0.62), Vector2(0.0, 1.0)]
	var out: PackedVector2Array = PackedVector2Array()
	for u: Vector2 in unit:
		out.append(r.position + u * r.size)
	return out


func _rect_points(r: Rect2) -> PackedVector2Array:
	return PackedVector2Array([r.position, r.position + Vector2(r.size.x, 0.0), r.end, r.position + Vector2(0.0, r.size.y)])


func _screen_poly(world: PackedVector2Array) -> PackedVector2Array:
	var out: PackedVector2Array = PackedVector2Array()
	for p: Vector2 in world:
		out.append(_to_screen(p))
	return out


func _outline(pts: PackedVector2Array, col: Color, width: float = OUTLINE) -> void:
	var closed: PackedVector2Array = pts.duplicate()
	closed.append(pts[0])
	draw_polyline(closed, col, width)


func _text(s: String, at: Vector2, col: Color, font_size: int, align: HorizontalAlignment = HORIZONTAL_ALIGNMENT_CENTER) -> void:
	var font: Font = get_theme_default_font()
	var w: float = font.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x
	var x: float = at.x - w * 0.5 if align == HORIZONTAL_ALIGNMENT_CENTER else at.x
	x = clampf(x, 6.0, maxf(size.x - w - 6.0, 6.0))
	draw_string_outline(font, Vector2(x, at.y), s, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, 6, Color(0, 0, 0, 0.55))
	draw_string(font, Vector2(x, at.y), s, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, col)
