class_name BattleCanvas
extends Control
## Draws the field, both towers and every animation, and turns drags and keys into aims and block positions.

signal fired(angle: float, power: float)
signal ghost_moved(ok: bool)
signal place_requested

const KEEP: Color = Color("#6b6b76")
const BARREL: Color = Color(0.16, 0.17, 0.2)
const BALL: Color = Color(0.1, 0.1, 0.12)
const BAND: Color = Color(0.22, 0.24, 0.28, 0.9)
## Flight playback speed against real time, and the longest a flight may take on screen.
const FLIGHT_SPEED: float = 1.6
const MAX_FLIGHT_TIME: float = 3.5
const GUIDE_POINTS: int = 45
const MIN_DRAG: float = 30.0
const TOPPLE_TIME: float = 0.8
const DROP_TIME: float = 0.35
const DROP_HEIGHT: float = 2.5
const OUTLINE: float = 3.0
const MAX_PARTS: int = 40
const CLOUDS: int = 5
## Keyboard steps.
const KEY_ANGLE: float = 2.0
const KEY_POWER: float = 0.04
const KEY_SLIDE: float = 0.1

var game: SiegeGame
var level_index: int = 0
var input_on: bool = false
## Block kind being placed, or -1 while aiming.
var place_kind: int = -1
var ghost_x: float = 0.0
var aim_angle: float = 45.0
var aim_power: float = 0.6
var rival_angle: float = 45.0
## Space the HUD and build bar cover, so the towers stay clear of them.
var top_inset: float = 0.0
var bottom_inset: float = 0.0
## Teaching hand: "aim", "place" or "".
var coach: String = ""

var _px: float = 0.0
var _pal: Dictionary = {}
var _t: float = 0.0
var _dragging: bool = false
var _key_aim: bool = false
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
var _nudge: float = 0.0
var _parts: Array[Dictionary] = []
var _flashes: Array[Dictionary] = []
var _falls: Array[Dictionary] = []
var _marks: Array[Dictionary] = []
var _muzzle: Array[Dictionary] = []
var _clouds: Array[Vector3] = []


func _ready() -> void:
	clip_contents = true
	mouse_filter = Control.MOUSE_FILTER_STOP
	focus_mode = Control.FOCUS_ALL
	_pal = Backdrop.palette(Backdrop.for_level(level_index, game.bal.levels_per_chapter if game != null else 10))
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = 7 + level_index
	for i: int in CLOUDS:
		_clouds.append(Vector3(rng.randf(), rng.randf_range(0.05, 0.4), rng.randf_range(0.6, 1.3)))


func _process(delta: float) -> void:
	if game == null:
		return
	_t += delta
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
	_nudge = maxf(0.0, _nudge - delta)
	if Ui.reduce_motion():
		_shake_off = Vector2.ZERO
	else:
		_shake_off = Vector2(randf_range(-1.0, 1.0), randf_range(-1.0, 1.0)) * _shake * 60.0
		for i: int in _clouds.size():
			var c: Vector3 = _clouds[i]
			c.x = fposmod(c.x + delta * (0.004 + absf(game.wind) * 0.012) * signf(game.wind if game.wind != 0.0 else 1.0) * c.z, 1.2)
			_clouds[i] = c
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
	for list: Array in [_flashes, _muzzle]:
		for i: int in range(list.size() - 1, -1, -1):
			list[i]["t"] = float(list[i]["t"]) + delta
			if float(list[i]["t"]) > 0.35:
				list.remove_at(i)
	for i: int in range(_falls.size() - 1, -1, -1):
		_falls[i]["t"] = float(_falls[i]["t"]) + delta
		if float(_falls[i]["t"]) > TOPPLE_TIME:
			_falls.remove_at(i)
	for m: Dictionary in _marks:
		m["t"] = float(m["t"]) + delta


## True while a flight, impact, fall or drop is still playing.
func is_animating() -> bool:
	return _flying or _impact_left >= 0.0 or _drop_side >= 0 or not _falls.is_empty()


func particle_count() -> int:
	return _parts.size()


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


## Short flash and puff at the cannon that just fired.
func fire_flash(side: int) -> void:
	var at: Vector2 = game.towers[side].cannon_pos()
	_muzzle.append({"pos": at, "t": 0.0})
	_burst(at, Color(0.85, 0.85, 0.9), 4, 1.5)


## Plays what a resolved shot did. Pass the hit block's rect and colour from before the shot was resolved.
func impact(s: SiegeShot, o: SiegeGame.Outcome, hit_rect: Rect2, hit_colour: Color, done: Callable) -> void:
	_on_impact = done
	var wait: float = 0.3
	match s.hit:
		SiegeShot.Hit.GROUND:
			_burst(s.end, (_pal["ground_top"] as Color).darkened(0.3), 8, 2.5)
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


## Ring that stays on the field to show where a crown fell.
func mark(at: Vector2, col: Color) -> void:
	_marks.append({"pos": at, "col": col, "t": 0.0})


## Small side-to-side shake of the ghost when a spot is refused.
func nudge_ghost() -> void:
	_nudge = 0.25


func _burst(at: Vector2, col: Color, count: int, speed: float) -> void:
	var n: int = count if not Ui.reduce_motion() else int(ceil(count * 0.5))
	for k: int in n:
		if _parts.size() >= MAX_PARTS:
			_parts.pop_front()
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
	_key_aim = false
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
	elif event is InputEventKey and event.is_pressed():
		if _key(event):
			accept_event()


## Arrow keys aim or slide the block, Enter fires or places.
func _key(event: InputEvent) -> bool:
	var dx: float = 0.0
	var dy: float = 0.0
	if event.is_action("ui_left"):
		dx = -1.0
	elif event.is_action("ui_right"):
		dx = 1.0
	elif event.is_action("ui_up"):
		dy = 1.0
	elif event.is_action("ui_down"):
		dy = -1.0
	elif event.is_action("ui_accept"):
		if place_kind >= 0:
			place_requested.emit()
		elif _key_aim:
			_key_aim = false
			fired.emit(aim_angle, aim_power)
		else:
			_key_aim = true
		return true
	else:
		return false
	if place_kind >= 0:
		set_ghost(ghost_x + dx * KEY_SLIDE)
	else:
		_key_aim = true
		aim_angle = clampf(aim_angle + dx * KEY_ANGLE, game.bal.min_angle, game.bal.max_angle)
		aim_power = clampf(aim_power + dy * KEY_POWER, 0.0, 1.0)
	return true


func _press(at: Vector2) -> void:
	_dragging = true
	_key_aim = false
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
	if place_kind >= 0 or not input_on:
		return false
	return _key_aim or (_dragging and (_drag_to - _drag_from).length() >= MIN_DRAG)


# --- World to screen ---


func _fit(delta: float) -> void:
	if size.x < 1.0 or size.y < 1.0:
		return
	var tallest: float = maxf(game.towers[0].top_y(), game.towers[1].top_y())
	var need_h: float = maxf(6.5, tallest + 2.6)
	var world_w: float = game.level.distance + 8.0
	var room: float = maxf(_ground_y() - top_inset, size.y * 0.3)
	var target: float = minf(size.x / world_w, room / need_h)
	_px = target if _px <= 0.0 else lerpf(_px, target, clampf(delta * 3.0, 0.0, 1.0))


func _ground_y() -> float:
	return size.y - maxf(bottom_inset * 0.92, size.y * 0.1)


func _to_screen(p: Vector2) -> Vector2:
	return Vector2(size.x * 0.5 + p.x * _px, _ground_y() - p.y * _px) + _shake_off


func _to_world(p: Vector2) -> Vector2:
	var q: Vector2 = p - _shake_off
	return Vector2((q.x - size.x * 0.5) / _px, (_ground_y() - q.y) / _px)


## Screen rect of a world rect whose position is its bottom-left corner.
func _screen_rect(r: Rect2) -> Rect2:
	var top_left: Vector2 = _to_screen(Vector2(r.position.x, r.end.y))
	return Rect2(top_left, r.size * _px)


# --- Drawing ---


func _draw() -> void:
	if game == null or size.x < 1.0:
		return
	if _px <= 0.0:
		_fit(1.0)
	Backdrop.draw(self, Rect2(Vector2.ZERO, size), _ground_y(), _pal, float(level_index))
	_draw_clouds()
	_draw_keeps()
	for side: int in 2:
		_draw_tower(side)
	_draw_plumb()
	_draw_ghost()
	_draw_aim()
	_draw_falls()
	_draw_ball()
	_draw_effects()
	_draw_marks()
	_draw_coach()


func _draw_clouds() -> void:
	var sky: float = _ground_y()
	for c: Vector3 in _clouds:
		var x: float = (c.x - 0.1) * size.x
		var y: float = top_inset * 0.5 + c.y * sky
		var r: float = size.y * 0.035 * c.z
		var col: Color = Color(1, 1, 1, 0.16)
		draw_circle(Vector2(x, y), r, col)
		draw_circle(Vector2(x + r * 1.1, y + r * 0.25), r * 0.8, col)
		draw_circle(Vector2(x - r * 1.0, y + r * 0.3), r * 0.7, col)
		draw_rect(Rect2(x - r * 1.6, y + r * 0.3, r * 3.4, r * 0.6), col)


func _draw_keeps() -> void:
	for side: int in 2:
		var t: SiegeTower = game.towers[side]
		var k: Rect2 = _screen_rect(t.keep_rect())
		draw_rect(k, KEEP)
		var merlon: float = k.size.x / 7.0
		for m: int in 4:
			draw_rect(Rect2(k.position.x + merlon * float(m) * 2.0, k.position.y - merlon * 0.5, merlon, merlon * 0.5), KEEP)
		draw_rect(k, KEEP.darkened(0.5), false, OUTLINE)
		var dw: float = k.size.x * 0.18
		var dh: float = k.size.y * 0.6
		var door: Vector2 = Vector2(k.get_center().x, k.end.y)
		draw_rect(Rect2(door.x - dw * 0.5, door.y - dh, dw, dh), KEEP.darkened(0.55))
		draw_circle(door - Vector2(0.0, dh), dw * 0.5, KEEP.darkened(0.55))
		var forked: bool = side == SiegeGame.RIVAL
		var pole_x: float = k.position.x + merlon * 0.5 if not forked else k.end.x - merlon * 0.5
		var pole_top: Vector2 = Vector2(pole_x, k.position.y - k.size.y * 1.1)
		draw_line(Vector2(pole_x, k.position.y), pole_top, BARREL, maxf(_px * 0.06, 2.0))
		var col: Color = Ui.PLAYER if side == SiegeGame.PLAYER else Ui.RIVAL
		Banner.draw_flag(self, pole_top, k.size.y * 0.75, k.size.y * 0.45, col, forked, _t + float(side), -1.0 if forked else 1.0)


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
		if b.def == game.bal.crown:
			var pts: PackedVector2Array = _screen_poly(_shape(b.def, r))
			draw_colored_polygon(pts, b.def.colour)
			_outline(pts, b.def.colour.darkened(0.6))
			_draw_gems(r)
		else:
			BlockArt.draw_block(self, _screen_rect(r), b.def.colour, BlockArt.pattern_for(game.bal, b.def))
		if b.armour > 1.0:
			_draw_bands(_screen_rect(r))
		if b.hp < b.full_hp():
			_draw_cracks(r, 1.0 - b.hp / b.full_hp(), b.def.colour.darkened(0.7))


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


## Iron straps on a fortified block, so a tougher rival tower reads at a glance.
func _draw_bands(r: Rect2) -> void:
	var w: float = maxf(r.size.x * 0.07, 4.0)
	for f: float in [0.18, 0.82]:
		var x: float = r.position.x + r.size.x * f - w * 0.5
		draw_rect(Rect2(x, r.position.y, w, r.size.y), BAND)
		draw_circle(Vector2(x + w * 0.5, r.get_center().y), w * 0.32, BAND.lightened(0.45))


func _draw_cracks(r: Rect2, frac: float, col: Color) -> void:
	var n: int = clampi(int(ceil(frac * 3.0)), 1, 3)
	for c: int in n:
		var x0: float = 0.2 + 0.3 * float(c)
		var pts: PackedVector2Array = PackedVector2Array()
		for s: int in 4:
			var fx: float = x0 + (0.06 if s % 2 == 0 else -0.05)
			var fy: float = 1.0 - 0.22 * float(s)
			pts.append(_to_screen(r.position + Vector2(r.size.x * fx, r.size.y * fy)))
		draw_polyline(pts, col, 3.0, true)


func _draw_plumb() -> void:
	var t: SiegeTower = game.towers[SiegeGame.PLAYER]
	if not t.has_crown():
		return
	var lean: float = t.lean_ratio()
	var col: Color = Ui.TEXT.lerp(Ui.BAD, clampf((lean - 0.35) / 0.6, 0.0, 1.0))
	col.a = 0.8
	var top: Vector2 = _to_screen(Vector2(t.base_x, t.top_y() + 0.5))
	var bottom: Vector2 = _to_screen(Vector2(t.base_x, game.bal.keep_height))
	draw_dashed_line(top, bottom, col, 2.0, 8.0)
	draw_circle(top, 4.0, col)
	var bob: PackedVector2Array = PackedVector2Array([
		bottom + Vector2(0.0, -14.0), bottom + Vector2(6.0, -6.0), bottom, bottom + Vector2(-6.0, -6.0)])
	draw_colored_polygon(bob, col)
	if lean > 0.6:
		var at: Vector2 = top + Vector2(26.0, -8.0)
		draw_colored_polygon(PackedVector2Array([at + Vector2(0, -16), at + Vector2(16, 12), at + Vector2(-16, 12)]), Ui.BAD)
		draw_line(at + Vector2(0, -6), at + Vector2(0, 3), Ui.BG, 3.0)
		draw_circle(at + Vector2(0, 8), 2.0, Ui.BG)
		_text(Str.LEAN % int(round(lean * 100.0)), top + Vector2(50.0, 0.0), Ui.TEXT, Ui.FONT_SMALL, HORIZONTAL_ALIGNMENT_LEFT)


func _draw_ghost() -> void:
	if place_kind < 0:
		return
	var t: SiegeTower = game.towers[SiegeGame.PLAYER]
	var def: BlockDef = game.bal.blocks[place_kind]
	var ok: bool = ghost_ok()
	var wobble: float = sin(_nudge * 60.0) * _nudge * 0.6 if not Ui.reduce_motion() else 0.0
	var r: Rect2 = Rect2(ghost_x + wobble - def.width * 0.5, t.top_y() + 0.45, def.width, def.height)
	var sr: Rect2 = _screen_rect(r)
	BlockArt.draw_block(self, sr, def.colour, BlockArt.pattern_for(game.bal, def), 0.6)
	var edge: Color = Ui.GOOD if ok else Ui.BAD
	draw_rect(sr.grow(3.0), edge, false, 5.0)
	var under: float = t.bottom_of(t.block_count())
	var guide: Color = edge
	guide.a = 0.7
	draw_dashed_line(_to_screen(Vector2(ghost_x, r.position.y)), _to_screen(Vector2(ghost_x, under)), guide, 3.0, 8.0)
	var head: Vector2 = _to_screen(Vector2(ghost_x, under))
	draw_colored_polygon(PackedVector2Array([head, head + Vector2(-9.0, -13.0), head + Vector2(9.0, -13.0)]), guide)
	var badge: Vector2 = Vector2(sr.end.x + 30.0, sr.get_center().y)
	draw_circle(badge, 24.0, edge)
	if ok:
		draw_polyline(PackedVector2Array([badge + Vector2(-11, 0), badge + Vector2(-3, 9), badge + Vector2(12, -9)]), Ui.BG, 5.0, true)
	else:
		draw_line(badge + Vector2(-9, -9), badge + Vector2(9, 9), Ui.BG, 5.0, true)
		draw_line(badge + Vector2(9, -9), badge + Vector2(-9, 9), Ui.BG, 5.0, true)


func _draw_aim() -> void:
	if not is_aiming():
		return
	if _dragging:
		var pull_col: Color = Color(1, 1, 1, 0.55)
		draw_line(_drag_from, _drag_to, pull_col, 4.0, true)
		draw_arc(_drag_from, 16.0, 0.0, TAU, 24, pull_col, 3.0, true)
		draw_circle(_drag_to, 12.0, pull_col)
	var s: SiegeShot = game.plan_shot(SiegeGame.PLAYER, aim_angle, aim_power, GUIDE_POINTS)
	var n: int = s.points.size()
	for i: int in range(2, n, 3):
		var fade: float = 1.0 - float(i) / float(GUIDE_POINTS + 1)
		draw_circle(_to_screen(s.points[i]), 6.0, Color(1, 1, 1, 0.3 + 0.65 * fade))
	var t: SiegeTower = game.towers[SiegeGame.PLAYER]
	var at: Vector2 = _to_screen(Vector2(t.base_x, t.top_y() + 1.5))
	var power_w: float = 160.0
	var bar: Rect2 = Rect2(at + Vector2(-power_w * 0.5, 14.0), Vector2(power_w, 12.0))
	draw_rect(bar, Color(0, 0, 0, 0.45))
	draw_rect(Rect2(bar.position, Vector2(power_w * aim_power, bar.size.y)), Ui.GOLD.lerp(Ui.BAD, aim_power * aim_power))
	_text(Str.AIM_READOUT % [int(round(aim_angle)), int(round(aim_power * 100.0))], at, Color.WHITE, Ui.FONT_SMALL)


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
	if sp.y < top_inset:
		var x: float = clampf(sp.x, 16.0, size.x - 16.0)
		var y: float = top_inset + 4.0
		draw_colored_polygon(PackedVector2Array([Vector2(x, y), Vector2(x + 14.0, y + 22.0), Vector2(x - 14.0, y + 22.0)]), Color.WHITE)
		if sp.y < 0.0:
			return
	draw_circle(sp, maxf(game.bal.shot_radius * _px, 5.0), BALL)
	draw_circle(sp + Vector2(-2, -2), maxf(game.bal.shot_radius * _px * 0.35, 2.0), Color(1, 1, 1, 0.35))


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
	for m: Dictionary in _muzzle:
		var k: float = float(m["t"]) / 0.35
		draw_circle(_to_screen(m["pos"]), (0.35 + k * 0.4) * _px, Color(1.0, 0.85, 0.5, 0.7 * (1.0 - k)))


func _draw_marks() -> void:
	for m: Dictionary in _marks:
		var c: Vector2 = _to_screen(m["pos"])
		var col: Color = m["col"]
		var k: float = 0.0 if Ui.reduce_motion() else 0.5 + 0.5 * sin(float(m["t"]) * 4.0)
		draw_arc(c, _px * (0.9 + 0.15 * k), 0.0, TAU, 40, col, 6.0, true)
		var faint: Color = col
		faint.a = 0.35
		draw_arc(c, _px * (1.25 + 0.2 * k), 0.0, TAU, 40, faint, 3.0, true)


## Teaching hand: pulls back from the tower for "aim", slides over the ghost for "place".
func _draw_coach() -> void:
	if coach == "" or not input_on:
		return
	var period: float = 1.8
	var k: float = fmod(_t, period) / period
	var from: Vector2
	var to: Vector2
	if coach == "aim":
		var t: SiegeTower = game.towers[SiegeGame.PLAYER]
		from = _to_screen(Vector2(t.base_x + 3.0, t.top_y() + 1.0))
		to = from + Vector2(-_max_drag() * 0.45, _max_drag() * 0.35)
	else:
		var y: float = game.towers[SiegeGame.PLAYER].top_y() + 1.4
		from = _to_screen(Vector2(ghost_x - 0.8, y))
		to = _to_screen(Vector2(ghost_x + 0.8, y))
	var move: float = clampf((k - 0.15) / 0.6, 0.0, 1.0)
	var ease_k: float = move * move * (3.0 - 2.0 * move)
	if Ui.reduce_motion():
		ease_k = 1.0
	var p: Vector2 = from.lerp(to, ease_k)
	var fade: float = 1.0 if k < 0.85 or Ui.reduce_motion() else (1.0 - k) / 0.15
	var line: Color = Color(1, 1, 1, 0.5 * fade)
	draw_dashed_line(from, p, line, 4.0, 10.0)
	draw_arc(from, 18.0, 0.0, TAU, 24, line, 3.0, true)
	var skin: Color = Color(1, 0.93, 0.85, 0.95 * fade)
	var ink: Color = Color(0.1, 0.1, 0.14, 0.9 * fade)
	draw_circle(p + Vector2(10, 26), 26.0, ink)
	draw_circle(p + Vector2(10, 26), 23.0, skin)
	draw_rect(Rect2(p + Vector2(-8, -6), Vector2(16, 34)), ink)
	draw_rect(Rect2(p + Vector2(-5, -3), Vector2(10, 32)), skin)
	draw_circle(p, 8.0, ink)
	draw_circle(p, 5.0, skin)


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
	draw_polyline(closed, col, width, true)


func _text(s: String, at: Vector2, col: Color, font_size: int, align: HorizontalAlignment = HORIZONTAL_ALIGNMENT_CENTER) -> void:
	var font: Font = get_theme_default_font()
	var w: float = font.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x
	var x: float = at.x - w * 0.5 if align == HORIZONTAL_ALIGNMENT_CENTER else at.x
	x = clampf(x, 6.0, maxf(size.x - w - 6.0, 6.0))
	draw_string_outline(font, Vector2(x, at.y), s, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, 8, Color(0, 0, 0, 0.6))
	draw_string(font, Vector2(x, at.y), s, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, col)
