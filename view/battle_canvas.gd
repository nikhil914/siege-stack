class_name BattleCanvas
extends Control
## Draws the field, both towers and every animation, and turns drags and keys into aims and block positions.

signal fired(angle: float, power: float)
signal ghost_moved(ok: bool)
signal place_requested

const KEEP: Color = Color("#6b6b76")
const BARREL: Color = Color(0.16, 0.17, 0.2)
const BALL: Color = Color(0.1, 0.1, 0.12)
## Shot looks by ShotKind: body colour and size against the Ball.
const SHOT_SIZES: Array[float] = [1.0, 1.45, 1.15, 1.2, 1.0, 1.1, 1.05, 1.15, 0.9, 0.8, 1.2]
const FIRE: Color = Color("#ff9a3c")
const WALL: Color = Color("#8f8f9c")
## Width of a bought tank on the crown, and how far its tracks sink behind the crown's points.
const TANK_WIDTH: float = 1.45
const TANK_SINK: float = 0.16
const WATER: Color = Color("#3d6f9c")
const BAND: Color = Color(0.22, 0.24, 0.28, 0.9)
## Flight playback speed against real time, and the longest a flight may take on screen.
const FLIGHT_SPEED: float = 1.6
## The rival's shots play faster still, so its turn doesn't hold the player up.
const RIVAL_FLIGHT: float = 1.5
const MAX_FLIGHT_TIME: float = 3.5
const GUIDE_POINTS: int = 45
const MIN_DRAG: float = 30.0
const TOPPLE_TIME: float = 0.8
const DROP_TIME: float = 0.35
## A build lifts the crown this far, then lets it and the new block fall together.
const DROP_HEIGHT: float = 0.9
const DROP_RISE: float = 0.4
const OUTLINE: float = 3.0
const MAX_PARTS: int = 40
const CLOUDS: int = 5
## Juice. Hit stop and slow motion run on this canvas's own effects clock, never Engine.time_scale,
## so menus, tweens and timers keep real time.
const STOP_HIT: float = 0.06
const STOP_BREAK: float = 0.1
const SLOW_TIME: float = 0.5
const SLOW_SCALE: float = 0.35
const PUNCH: float = 0.06
const PUNCH_DECAY: float = 0.12
const TRAUMA_DECAY: float = 1.6
const SHAKE_PX: float = 26.0
const MAX_CHUNKS: int = 40
const MAX_DUST: int = 24
const CHUNK_LIFE: float = 1.4
const DUST_LIFE: float = 0.9
const POP_LIFE: float = 0.9
const RECOIL_TIME: float = 0.3
const SQUASH_TIME: float = 0.25
const TRAIL_EVERY: int = 4
const MAX_FLASHES: int = 8
const MAX_CONFETTI: int = 48
const CONFETTI_LIFE: float = 1.8
## How fast a shoved block slides to its new place, and how long a struck block glows.
const SLIDE_RATE: float = 16.0
const GLOW_TIME: float = 0.16
## Fades that stand in for movement when Reduce motion is on.
const CALM_FADE: float = 0.12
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
## ShotKind the player has picked; the aim guide flies it.
var aim_kind: int = ShotKind.BALL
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
var _flight_side: int = 0
var _flight_t: float = 0.0
var _flight_kind: int = ShotKind.BALL
## Paths of a Splitter's pieces, flown after the main path ends.
var _branches: Array[PackedVector2Array] = []
var _flight_len: float = 0.0
var _impact_left: float = -1.0
var _drop_side: int = -1
var _drop_index: int = 0
var _drop_t: float = 0.0
var _shake_off: Vector2 = Vector2.ZERO
## Shake amount, 0 to 1. The offset grows with its square, so small hits barely move the field.
var _trauma: float = 0.0
## Real seconds left of hit stop and of slow motion.
var _stop_left: float = 0.0
var _slow_left: float = 0.0
## Extra zoom about _zoom_at (world) and that point on screen before zooming.
var _zoom: float = 0.0
var _zoom_at: Vector2 = Vector2.ZERO
var _zoom_focus: Vector2 = Vector2.ZERO
var _recoil: PackedFloat32Array = PackedFloat32Array([0.0, 0.0])
## Where each block is drawn, as an offset from its keep, while it slides after a shove.
var _shown: Dictionary = {}
var _glow_block: SiegeTower.Block
var _glow: float = 0.0
var _confetti: Array[Dictionary] = []
## Scatter of the effects only, so it never touches the dice the rules roll.
var _fx_rng: RandomNumberGenerator = RandomNumberGenerator.new()
## Each cannon's mouth on screen, as last drawn.
var _mouths: PackedVector2Array = PackedVector2Array([Vector2.INF, Vector2.INF])
var _squash_side: int = -1
var _squash_index: int = 0
var _squash_t: float = 0.0
var _chunks: Array[Dictionary] = []
var _dust: Array[Dictionary] = []
var _pops: Array[Dictionary] = []
## Flight path of each side's last shot, kept on screen until that side fires again.
var _trails: Array[PackedVector2Array] = [PackedVector2Array(), PackedVector2Array()]
## Crew members standing beside the keeps, two a side.
var crews: Array[Crew.Member] = []
var _crew_final: bool = false
## Transform of the whole drawing this frame (the punch zoom), so crew sprites can stack theirs on it.
var _base_xform: Transform2D = Transform2D.IDENTITY
## Stops every animation where it is. Used by tools/shot.gd to catch the moment of a hit.
var freeze: bool = false
var _nudge: float = 0.0
var _parts: Array[Dictionary] = []
var _flashes: Array[Dictionary] = []
var _falls: Array[Dictionary] = []
var _marks: Array[Dictionary] = []
var _muzzle: Array[Dictionary] = []
var _clouds: Array[Vector3] = []


func _ready() -> void:
	_fx_rng.randomize()
	clip_contents = true
	mouse_filter = Control.MOUSE_FILTER_STOP
	focus_mode = Control.FOCUS_ALL
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	_pal = Backdrop.palette(Backdrop.for_level(level_index, game.bal.levels_per_chapter if game != null else 10))
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = 7 + level_index
	for i: int in CLOUDS:
		_clouds.append(Vector3(rng.randf(), rng.randf_range(0.05, 0.4), rng.randf_range(0.6, 1.3)))


func _process(delta: float) -> void:
	if game == null:
		return
	if freeze:
		queue_redraw()
		return
	_t += delta
	_fit(delta)
	_step_clock(delta)
	var d: float = delta * fx_scale()
	if _flying:
		var was: float = _flight_t
		_flight_t += d * _flight_rate
		var split_at: float = float(_flight.size() - 1)
		if not _branches.is_empty() and was < split_at and _flight_t >= split_at:
			Sfx.play("split")
		if _flight_t >= _flight_len:
			_flying = false
			var kept: PackedVector2Array = _flight.duplicate()
			if not _branches.is_empty():
				kept.append_array(_branches[_branches.size() / 2])
			_trails[clampi(_flight_side, 0, 1)] = kept
			_finish(_on_flight)
	if _drop_side >= 0:
		_drop_t += d
		if _drop_t >= DROP_TIME:
			_land_drop()
	_nudge = maxf(0.0, _nudge - delta)
	if not Ui.reduce_motion():
		for i: int in _clouds.size():
			var c: Vector3 = _clouds[i]
			c.x = fposmod(c.x + delta * (0.004 + absf(game.wind) * 0.012) * signf(game.wind if game.wind != 0.0 else 1.0) * c.z, 1.2)
			_clouds[i] = c
	_step_effects(d)
	_step_slide(d)
	_step_crew(d)
	if _impact_left >= 0.0:
		_impact_left -= d
		if _impact_left < 0.0:
			_finish(_on_impact)
	queue_redraw()


## Speed of the effects clock: 0 during hit stop, SLOW_SCALE in slow motion, otherwise 1.
func fx_scale() -> float:
	if _stop_left > 0.0:
		return 0.0
	if _slow_left > 0.0:
		return SLOW_SCALE
	return 1.0


## Advances everything that runs in real time: hit stop, slow motion, shake and zoom.
func _step_clock(delta: float) -> void:
	_stop_left = maxf(0.0, _stop_left - delta)
	if _stop_left <= 0.0:
		_slow_left = maxf(0.0, _slow_left - delta)
	_trauma = maxf(0.0, _trauma - delta * TRAUMA_DECAY)
	if _slow_left <= 0.0:
		_zoom = maxf(0.0, _zoom - delta * PUNCH_DECAY * 2.0)
	_zoom_focus = _to_screen_raw(_zoom_at)
	var amount: float = _trauma * _trauma * SHAKE_PX * (1.0 if Ui.shake_on() else 0.0)
	_shake_off = Vector2(sin(_t * 47.0) + sin(_t * 29.0 + 1.3), cos(_t * 41.0) + sin(_t * 23.0 + 0.7)) * 0.5 * amount


## Freezes the action for a moment, so a hit lands with weight. Off with reduce motion.
func hit_stop(seconds: float) -> void:
	if Ui.reduce_motion():
		return
	_stop_left = maxf(_stop_left, seconds)


## Slows the action for a while, for the crown falling. Off with reduce motion.
func slow_motion(seconds: float) -> void:
	if Ui.reduce_motion():
		return
	_slow_left = maxf(_slow_left, seconds)


## Pushes the camera in towards a world point. Off with reduce motion.
func punch(at: Vector2, amount: float) -> void:
	if Ui.reduce_motion():
		return
	_zoom_at = at
	_zoom = maxf(_zoom, amount)


func add_trauma(amount: float) -> void:
	_trauma = clampf(_trauma + amount, 0.0, 1.0)


func shake_offset() -> Vector2:
	return _shake_off


func zoom() -> float:
	return _zoom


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
	_step_chunks(delta)
	for i: int in range(_dust.size() - 1, -1, -1):
		var u: Dictionary = _dust[i]
		u["t"] = float(u["t"]) + delta
		if float(u["t"]) >= DUST_LIFE:
			_dust.remove_at(i)
			continue
		u["pos"] = (u["pos"] as Vector2) + (u["vel"] as Vector2) * delta
	for i: int in range(_pops.size() - 1, -1, -1):
		_pops[i]["t"] = float(_pops[i]["t"]) + delta
		if float(_pops[i]["t"]) >= POP_LIFE:
			_pops.remove_at(i)
	for list: Array in [_flashes, _muzzle]:
		for i: int in range(list.size() - 1, -1, -1):
			list[i]["t"] = float(list[i]["t"]) + delta
			if float(list[i]["t"]) > 0.35:
				list.remove_at(i)
	for i: int in range(_falls.size() - 1, -1, -1):
		_falls[i]["t"] = float(_falls[i]["t"]) + delta
		if float(_falls[i]["t"]) > TOPPLE_TIME:
			_land_fall(_falls[i])
			_falls.remove_at(i)
	_glow = maxf(0.0, _glow - delta / GLOW_TIME)
	for i: int in range(_confetti.size() - 1, -1, -1):
		var c: Dictionary = _confetti[i]
		c["t"] = float(c["t"]) + delta
		if float(c["t"]) >= CONFETTI_LIFE:
			_confetti.remove_at(i)
			continue
		# Paper slows down quickly, then flutters to the ground.
		var v: Vector2 = c["vel"]
		v = v.lerp(Vector2(sin(float(c["t"]) * 5.0 + float(c["phase"])) * 0.8, -1.6), clampf(delta * 2.6, 0.0, 1.0))
		c["vel"] = v
		c["pos"] = (c["pos"] as Vector2) + v * delta
	for m: Dictionary in _marks:
		m["t"] = float(m["t"]) + delta
	for side: int in 2:
		_recoil[side] = maxf(0.0, _recoil[side] - delta / RECOIL_TIME)
	if _squash_side >= 0:
		_squash_t += delta
		if _squash_t >= SQUASH_TIME:
			_squash_side = -1


## Blocks that a shot shoved slide to where the rules already put them. Hit stop holds them for a
## beat first. With reduce motion they are simply there.
func _step_slide(delta: float) -> void:
	var calm: bool = Ui.reduce_motion()
	var now: Dictionary = {}
	for t: SiegeTower in game.towers:
		for b: SiegeTower.Block in t.blocks:
			var goal: float = b.x - t.base_x
			var at: float = float(_shown.get(b, goal))
			at = goal if calm or absf(goal - at) < 0.002 else lerpf(at, goal, 1.0 - exp(-SLIDE_RATE * delta))
			now[b] = at
	_shown = now


## World rect of a block as drawn: where it is in its slide, and kicked back if it is a crown firing.
func shown_rect(t: SiegeTower, index: int) -> Rect2:
	var r: Rect2 = t.block_rect(index)
	var b: SiegeTower.Block = t.blocks[index]
	r.position.x += float(_shown.get(b, b.x - t.base_x)) - (b.x - t.base_x)
	if b.def == game.bal.crown and not Ui.reduce_motion():
		var side: int = game.towers.find(t)
		r.position.x -= 0.07 * game.facing(side) * _recoil[side] * _recoil[side]
	return r


## Chunks fly, spin, bounce once off the ground and fade.
func _step_chunks(delta: float) -> void:
	for i: int in range(_chunks.size() - 1, -1, -1):
		var c: Dictionary = _chunks[i]
		c["life"] = float(c["life"]) - delta
		if float(c["life"]) <= 0.0:
			_chunks.remove_at(i)
			continue
		var v: Vector2 = c["vel"]
		v.y -= game.bal.gravity * delta
		var p: Vector2 = (c["pos"] as Vector2) + v * delta
		var r: float = float(c["size"]) * 0.5
		if p.y < r and v.y < 0.0:
			p.y = r
			if int(c["bounces"]) < 1:
				v = Vector2(v.x * 0.5, -v.y * 0.35)
				c["bounces"] = 1
			else:
				v = Vector2(v.x * 0.6, 0.0)
				c["spin"] = float(c["spin"]) * 0.5
		c["vel"] = v
		c["pos"] = p
		c["rot"] = float(c["rot"]) + float(c["spin"]) * delta


## True while a flight, impact, fall or drop is still playing.
func is_animating() -> bool:
	return _flying or _impact_left >= 0.0 or _drop_side >= 0 or not _falls.is_empty()


func particle_count() -> int:
	return _parts.size()


func chunk_count() -> int:
	return _chunks.size()


func dust_count() -> int:
	return _dust.size()


func pop_count() -> int:
	return _pops.size()


## Clears every effect at once, for a restart or a test.
func free_effects() -> void:
	_confetti.clear()
	_parts.clear()
	_chunks.clear()
	_dust.clear()
	_pops.clear()
	_flashes.clear()
	_muzzle.clear()


func confetti_count() -> int:
	return _confetti.size()


## Real seconds of slow motion still to play.
func slow_left() -> float:
	return _slow_left


# --- Animations. Each calls `done` once it has finished playing. ---


func _finish(done: Callable) -> void:
	if done.is_valid():
		done.call()


func fly(s: SiegeShot, done: Callable) -> void:
	_on_flight = done
	_flight = s.points
	_flight_side = s.shooter
	_flight_kind = s.kind
	_flight_t = 0.0
	_branches.clear()
	var longest: int = 0
	for p: SiegeShot in s.pieces:
		_branches.append(p.points)
		longest = maxi(longest, p.points.size() - 1)
	_flight_len = float(maxi(_flight.size() - 1, 1) + longest)
	_trails[clampi(s.shooter, 0, 1)] = PackedVector2Array()
	var real_time: float = _flight_len * game.bal.step
	_flight_rate = maxf(FLIGHT_SPEED, real_time / MAX_FLIGHT_TIME) / game.bal.step
	if s.shooter != SiegeGame.PLAYER:
		_flight_rate *= RIVAL_FLIGHT
	_flying = true


## Last flight path of a side, kept until it fires again.
func trail(side: int) -> PackedVector2Array:
	return _trails[clampi(side, 0, 1)]


## Short flash, puff and recoil at the cannon that just fired.
func fire_flash(side: int) -> void:
	var deg: float = aim_angle if side == SiegeGame.PLAYER else rival_angle
	var dir: Vector2 = Vector2(cos(deg_to_rad(deg)) * game.facing(side), sin(deg_to_rad(deg)))
	var at: Vector2 = game.towers[side].cannon_pos() + dir * 0.3
	_muzzle.append({"pos": at, "dir": dir, "side": side, "t": 0.0})
	_burst(at, FIRE, 5, 2.0)
	_recoil[side] = 1.0
	add_trauma(0.18)
	crew_react(side, Crew.Mood.CHEER, 0.5)
	crew_say(side, Str.SAY_FIRE if side == SiegeGame.PLAYER else Str.SAY_RIVAL_FIRE, 0.4)
	for k: int in 3:
		_puff(at + dir * 0.25 * float(k), dir * (1.1 - 0.3 * float(k)) + Vector2(0.0, 0.3), 0.34 - 0.07 * float(k))


## Plays what a resolved shot did. Pass the hit block's rect and colour from before the shot was resolved.
func impact(s: SiegeShot, o: SiegeGame.Outcome, hit_rect: Rect2, hit_colour: Color, done: Callable) -> void:
	_on_impact = done
	var wait: float = 0.3
	match s.hit:
		SiegeShot.Hit.GROUND:
			_burst(s.end, (_pal["ground_top"] as Color).darkened(0.3), 8, 2.5)
			_puff(s.end, Vector2(0.0, 0.3), 0.45)
			add_trauma(0.15)
		SiegeShot.Hit.KEEP:
			_burst(s.end, KEEP, 8, 3.0)
			_chips(s.end, KEEP, 4, 3.0)
			add_trauma(0.25)
		SiegeShot.Hit.BLOCK:
			_burst(s.end, hit_colour, 6, 3.0)
			_chips(s.end, hit_colour, 5, 3.5)
		SiegeShot.Hit.WALL:
			_burst(s.end, WALL, 8, 3.0)
			_chips(s.end, WALL, 6, 3.5)
			add_trauma(0.25)
			_pop(Str.POP_WALL_DOWN if game.wall_hp <= 0.0 else Str.POP_WALL, s.end + Vector2(0.0, 0.8), Ui.GOLD)
	var struck: SiegeTower = game.towers[game.other(s.shooter)]
	if s.hit == SiegeShot.Hit.BLOCK and not o.broke and s.index >= 0 and s.index < struck.blocks.size():
		_glow_block = struck.blocks[s.index]
		_glow = 1.0
	if s.hit != SiegeShot.Hit.MISS:
		_flashes.append({"pos": s.end, "t": 0.0, "big": s.hit == SiegeShot.Hit.BLOCK})
	# The Splitter's other pieces land too.
	for n: int in s.pieces.size():
		var p: SiegeShot = s.pieces[n]
		if n == s.pieces.size() / 2 or p.hit == SiegeShot.Hit.MISS:
			continue
		_burst(p.end, KEEP if p.hit != SiegeShot.Hit.GROUND else (_pal["ground_top"] as Color).darkened(0.3), 5, 2.5)
		_flashes.append({"pos": p.end, "t": 0.0, "big": p.hit == SiegeShot.Hit.BLOCK})
	while _flashes.size() > MAX_FLASHES:
		_flashes.pop_front()
	if o.kind == ShotKind.FIREPOT and s.hit != SiegeShot.Hit.MISS:
		_burst(s.end, FIRE, 12, 4.0)
		_puff(s.end, Vector2(0.0, 0.8), 0.6)
		add_trauma(0.2)
	if o.kind == ShotKind.BOULDER and o.damage > 0.0:
		add_trauma(0.25)
	if o.damage > 0.0:
		add_trauma(0.35)
		hit_stop(STOP_HIT)
	if o.broke:
		for k: int in 14:
			var at: Vector2 = hit_rect.position + Vector2(_fx_rng.randf(), _fx_rng.randf()) * hit_rect.size
			_burst(at, hit_colour, 1, 4.0)
		_chips(hit_rect.get_center(), hit_colour, 10, 4.5, hit_rect.size)
		add_trauma(0.2)
		hit_stop(STOP_BREAK)
	for t: SiegeTower.Topple in o.topples:
		_add_fall(t)
		wait = TOPPLE_TIME
	# Crews react: the side that was hit ducks, the shooter cheers a good hit, a near miss is a relief.
	var hit_side: int = game.other(s.shooter)
	if o.damage > 0.0:
		crew_react(hit_side, Crew.Mood.DUCK, 0.6)
		crew_say(hit_side, Str.SAY_HIT, 0.35)
	if o.broke or not o.topples.is_empty():
		crew_react(s.shooter, Crew.Mood.CHEER, 0.9)
	if (s.hit == SiegeShot.Hit.GROUND or s.hit == SiegeShot.Hit.MISS) and absf(s.end.x - game.towers[hit_side].base_x) < 3.0:
		crew_say(hit_side, Str.SAY_MISS, 0.6)
	# One word per hit, the biggest thing that happened.
	var target: SiegeTower = game.towers[game.other(s.shooter)]
	# Clear of the tower, so the word is not lost against the crown.
	var above: Vector2 = Vector2(s.end.x, maxf(s.end.y + 0.8, target.top_y() + 0.7))
	for t: SiegeTower.Topple in o.topples:
		if not t.blocks.is_empty():
			above.y = maxf(above.y, t.bottoms[-1] + t.blocks[-1].def.height + 0.7)
	if (not o.topples.is_empty() or o.broke) and not target.has_crown():
		_pop(Str.POP_CROWN, above, Ui.GOLD)
		crew_react(hit_side, Crew.Mood.PANIC, 0.0)
		crew_react(s.shooter, Crew.Mood.CHEER, 0.0)
		crew_say(s.shooter, Str.SAY_CROWN_WON, 1.0)
		crew_say(hit_side, Str.SAY_CROWN_LOST, 1.0)
		add_trauma(0.3)
		slow_motion(SLOW_TIME)
		punch(s.end, PUNCH)
	elif not o.topples.is_empty():
		_pop(Str.POP_TOPPLE, above, Color.WHITE)
	elif o.broke:
		_pop(Str.POP_SMASH, above, Ui.GOLD)
	elif o.crits > 0:
		_pop(Str.POP_HIGH, above, Ui.GOLD)
		add_trauma(0.15)
	elif o.damage > 0.0:
		_pop(Str.POP_BOOM if o.kind == ShotKind.FIREPOT else Str.POP_CRACK, above, Ui.GOLD)
	_impact_left = wait


## Drops the block that was just put under the crown of this side's tower.
func drop(side: int, done: Callable) -> void:
	_on_drop = done
	_drop_side = side
	_drop_index = maxi(game.towers[side].block_count() - 1, 0)
	_drop_t = 0.0


func _land_drop() -> void:
	var side: int = _drop_side
	_drop_side = -1
	add_trauma(0.12)
	_squash_side = side
	_squash_index = _drop_index
	_squash_t = 0.0
	var t: SiegeTower = game.towers[side]
	if _drop_index < t.blocks.size():
		var r: Rect2 = t.block_rect(_drop_index)
		_puff(Vector2(r.position.x, r.position.y), Vector2(-0.6, 0.15), 0.3)
		_puff(Vector2(r.end.x, r.position.y), Vector2(0.6, 0.15), 0.3)
	_finish(_on_drop)


## How much the block just dropped on a side is squashed, 0 to about 0.15. Off with reduce motion.
func squash(side: int) -> float:
	if _squash_side != side or Ui.reduce_motion():
		return 0.0
	var k: float = clampf(_squash_t / SQUASH_TIME, 0.0, 1.0)
	return 0.15 * sin(k * PI) * (1.0 - k * 0.5)


# --- Crews ---


func _setup_crew() -> void:
	crews.clear()
	for side: int in 2:
		var t: SiegeTower = game.towers[side]
		var ids: Array[String] = Crew.pick(side, level_index, game.bal.levels_per_chapter)
		var inner: float = t.base_x + game.facing(side) * (game.bal.keep_width * 0.5 + 0.55)
		var outer: float = t.base_x - game.facing(side) * (game.bal.keep_width * 0.5 + 0.55)
		crews.append(Crew.Member.new(ids[0], side, inner, float(side) * 1.7))
		crews.append(Crew.Member.new(ids[1], side, outer, 0.9 + float(side)))


## Sets the mood of a side's crew. seconds 0 holds it until something else changes it.
func crew_react(side: int, mood: Crew.Mood, seconds: float) -> void:
	for m: Crew.Member in crews:
		if m.side == side and (m.hold > 0.0 or m.mood == Crew.Mood.IDLE or m.mood == Crew.Mood.WORRY or seconds <= 0.0):
			m.set_mood(mood, seconds)


## One of the side's crew says a line, if speech is on and nobody on that side is talking.
func crew_say(side: int, lines: Array[String], chance: float) -> void:
	if not Save.crew_speech_on() or lines.is_empty() or _fx_rng.randf() > chance:
		return
	var who: Array[Crew.Member] = []
	for m: Crew.Member in crews:
		if m.side == side:
			if m.say != "":
				return
			who.append(m)
	if not who.is_empty():
		var m: Crew.Member = who[_fx_rng.randi() % who.size()]
		var line: String = lines[_fx_rng.randi() % lines.size()]
		m.speak(line)
		Sfx.chatter(Crew.voice(m.id), line)


func crew_mood(side: int) -> Crew.Mood:
	for m: Crew.Member in crews:
		if m.side == side:
			return m.mood
	return Crew.Mood.IDLE


func _step_crew(delta: float) -> void:
	if crews.is_empty():
		_setup_crew()
	for m: Crew.Member in crews:
		m.step(delta)
		if m.mood == Crew.Mood.IDLE or m.mood == Crew.Mood.WORRY:
			var leaning: bool = game.towers[m.side].has_crown() and game.towers[m.side].lean_ratio() > 0.6
			if leaning and m.mood == Crew.Mood.IDLE:
				m.set_mood(Crew.Mood.WORRY, 0.0)
			elif not leaning and m.mood == Crew.Mood.WORRY:
				m.set_mood(Crew.Mood.IDLE, 0.0)
	if not _crew_final and game.state != SiegeGame.State.PLAYING and not is_animating():
		_crew_final = true
		var won: int = SiegeGame.PLAYER if game.state == SiegeGame.State.WON else SiegeGame.RIVAL
		crew_react(won, Crew.Mood.CHEER, 0.0)
		if won == SiegeGame.PLAYER:
			celebrate(won)
		crew_react(game.other(won), Crew.Mood.SLUMP, 0.0)


func _draw_crew() -> void:
	if crews.is_empty():
		return
	var still: bool = Ui.reduce_motion()
	for m: Crew.Member in crews:
		var tex: Texture2D = Crew.texture(m.id)
		if tex == null:
			continue
		var h: float = Crew.HEIGHT * _px
		var p: Dictionary = m.pose(_t, still)
		var feet: Vector2 = _to_screen(Vector2(m.x, 0.0)) + (p["off"] as Vector2) * h
		draw_set_transform_matrix(_base_xform)
		BlockArt.draw_shadow(self, _to_screen(Vector2(m.x, 0.0)), Vector2(h * 0.34, h * 0.07), 0.45)
		var s: float = h / (Crew.ART_SIZE.y * 0.92)
		var sc: Vector2 = (p["scale"] as Vector2) * s
		draw_set_transform_matrix(_base_xform * Transform2D(float(p["rot"]), sc, 0.0, feet))
		draw_texture(tex, -Crew.ART_FEET)
	draw_set_transform_matrix(_base_xform)


## Speech bubbles over the crew's heads.
func _draw_speech() -> void:
	var font: Font = get_theme_default_font()
	var fs: int = Ui.FONT_SMALL
	# Edges of the screen as the punch zoom leaves them, so a bubble is never cut off.
	var seen: Rect2 = _base_xform.affine_inverse() * Rect2(Vector2.ZERO, size)
	for m: Crew.Member in crews:
		if m.say == "":
			continue
		var head: Vector2 = _to_screen(Vector2(m.x, Crew.HEIGHT * 1.02))
		var w: float = font.get_string_size(m.say, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
		var pad: Vector2 = Vector2(18.0, 10.0)
		var box: Rect2 = Rect2(head.x - w * 0.5 - pad.x, head.y - fs - pad.y * 2.0 - 14.0, w + pad.x * 2.0, fs + pad.y * 2.0)
		box.position.x = clampf(box.position.x, seen.position.x + 8.0, seen.end.x - box.size.x - 8.0)
		box.position.y = maxf(box.position.y, top_inset)
		var a: float = 1.0 - clampf((m.say_t - (Crew.SAY_TIME - 0.3)) / 0.3, 0.0, 1.0)
		var body: PackedVector2Array = BlockArt.rounded(box, 16.0)
		var tail: PackedVector2Array = PackedVector2Array([
			Vector2(clampf(head.x, box.position.x + 20.0, box.end.x - 20.0) - 10.0, box.end.y - 1.0),
			Vector2(clampf(head.x, box.position.x + 20.0, box.end.x - 20.0) + 10.0, box.end.y - 1.0),
			Vector2(head.x, box.end.y + 14.0)])
		var ink: Color = BlockArt.INK
		ink.a = a
		var paper: Color = Color(1, 1, 1, a)
		var outline: PackedVector2Array = body.duplicate()
		outline.append(body[0])
		draw_colored_polygon(tail, paper)
		draw_polyline(PackedVector2Array([tail[0], tail[2], tail[1]]), ink, 3.0, true)
		draw_colored_polygon(body, paper)
		draw_polyline(outline, ink, 3.0, true)
		draw_string(font, Vector2(box.position.x + pad.x, box.end.y - pad.y - 6.0), m.say, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, ink)


## Ring that stays on the field to show where a crown fell.
func mark(at: Vector2, col: Color) -> void:
	_marks.append({"pos": at, "col": col, "t": 0.0})


## Small side-to-side shake of the ghost when a spot is refused.
func nudge_ghost() -> void:
	_nudge = 0.25


## Paper in the winner's colours thrown up from both sides of its keep. Off with reduce motion.
func celebrate(side: int) -> void:
	if Ui.reduce_motion():
		return
	var t: SiegeTower = game.towers[side]
	var cols: Array[Color] = [Ui.PLAYER if side == SiegeGame.PLAYER else Ui.RIVAL, Ui.GOLD, Color.WHITE]
	for k: int in MAX_CONFETTI:
		if _confetti.size() >= MAX_CONFETTI:
			_confetti.pop_front()
		var out: float = -1.0 if k % 2 == 0 else 1.0
		_confetti.append({
			"pos": Vector2(t.base_x + out * game.bal.keep_width * 0.5, game.bal.keep_height),
			"vel": Vector2(-out * _fx_rng.randf_range(-5.0, 6.0), _fx_rng.randf_range(8.0, 22.0)),
			"col": cols[k % cols.size()],
			"phase": _fx_rng.randf() * TAU,
			"size": _fx_rng.randf_range(0.14, 0.24),
			"t": 0.0,
		})


func _burst(at: Vector2, col: Color, count: int, speed: float) -> void:
	var n: int = count if not Ui.reduce_motion() else 0
	for k: int in n:
		if _parts.size() >= MAX_PARTS:
			_parts.pop_front()
		var dir: Vector2 = Vector2.from_angle(_fx_rng.randf_range(0.1, PI - 0.1))
		_parts.append({
			"pos": at,
			"vel": dir * speed * _fx_rng.randf_range(0.5, 1.2),
			"col": col.lerp(Color.WHITE, _fx_rng.randf() * 0.2),
			"life": _fx_rng.randf_range(0.45, 0.8),
			"size": _fx_rng.randf_range(0.08, 0.18),
		})


## Spinning chunks of a material. `spread` scatters their start over a block's size.
func _chips(at: Vector2, col: Color, count: int, speed: float, spread: Vector2 = Vector2.ZERO) -> void:
	var n: int = count if not Ui.reduce_motion() else 0
	for k: int in n:
		if _chunks.size() >= MAX_CHUNKS:
			_chunks.pop_front()
		var dir: Vector2 = Vector2.from_angle(_fx_rng.randf_range(0.15, PI - 0.15))
		var start: Vector2 = at + Vector2(_fx_rng.randf_range(-0.5, 0.5) * spread.x, _fx_rng.randf_range(-0.5, 0.5) * spread.y)
		_chunks.append({
			"pos": start,
			"vel": dir * speed * _fx_rng.randf_range(0.6, 1.2),
			"rot": _fx_rng.randf() * TAU,
			"spin": _fx_rng.randf_range(-9.0, 9.0),
			"col": col.lerp(Color.BLACK, _fx_rng.randf() * 0.2),
			"size": _fx_rng.randf_range(0.2, 0.42),
			"life": CHUNK_LIFE * _fx_rng.randf_range(0.8, 1.1),
			"bounces": 0,
			"shape": _fx_rng.randi() % 3,
		})


## A soft cloud that grows, drifts and fades.
func _puff(at: Vector2, vel: Vector2, radius: float) -> void:
	if Ui.reduce_motion():
		return
	if _dust.size() >= MAX_DUST:
		_dust.pop_front()
	_dust.append({"pos": at, "vel": vel, "r": radius, "t": 0.0})


## Sparkles over the player's tower after a Repair Kit.
func repair_fx(side: int) -> void:
	var t: SiegeTower = game.towers[side]
	var at: Vector2 = Vector2(t.base_x, t.top_y() * 0.5)
	_burst(at, Color("#8fe0a0"), 10, 2.0)
	_pop(Str.POP_REPAIR, at + Vector2(0.0, 1.0), Ui.GOOD)


## Short word that pops up over a hit and floats away.
func _pop(text: String, at: Vector2, col: Color) -> void:
	for p: Dictionary in _pops:
		if str(p["text"]) == text:
			return
	_pops.append({"text": text, "pos": at, "col": col, "t": 0.0})


func _add_fall(t: SiegeTower.Topple) -> void:
	if t.blocks.is_empty():
		return
	var shapes: Array[PackedVector2Array] = []
	var cols: Array[Color] = []
	var defs: Array[BlockDef] = []
	for i: int in t.blocks.size():
		var b: SiegeTower.Block = t.blocks[i]
		var r: Rect2 = Rect2(b.x - b.def.width * 0.5, t.bottoms[i], b.def.width, b.def.height)
		shapes.append(_shape(b.def, r))
		cols.append(b.def.colour)
		defs.append(b.def)
	var first: SiegeTower.Block = t.blocks[0]
	var pivot: Vector2 = Vector2(first.x + t.dir * first.def.width * 0.5, t.bottoms[0])
	_falls.append({"shapes": shapes, "cols": cols, "defs": defs, "pivot": pivot, "dir": t.dir, "t": 0.0})


## Where a falling block's centre is after `tt` seconds of its fall.
func _fall_point(f: Dictionary, i: int, tt: float) -> Vector2:
	var k: float = clampf(tt / TOPPLE_TIME, 0.0, 1.0)
	var dir: float = f["dir"]
	var pivot: Vector2 = f["pivot"]
	var turn: float = -dir * deg_to_rad(85.0) * k * k
	var shift: Vector2 = Vector2(dir * 1.2 * tt, -0.5 * game.bal.gravity * tt * tt)
	var shape: PackedVector2Array = (f["shapes"] as Array[PackedVector2Array])[i]
	var c: Vector2 = Vector2.ZERO
	for p: Vector2 in shape:
		c += p
	c /= float(maxi(shape.size(), 1))
	return pivot + (c - pivot).rotated(turn) + shift


## A fallen section breaks up where it lands: dust on the ground and chunks of each block.
func _land_fall(f: Dictionary) -> void:
	var cols: Array[Color] = f["cols"]
	add_trauma(0.25)
	for i: int in cols.size():
		var p: Vector2 = _fall_point(f, i, TOPPLE_TIME)
		var ground: Vector2 = Vector2(p.x, maxf(p.y, 0.15))
		if i < 3:
			_puff(ground, Vector2(_fx_rng.randf_range(-0.6, 0.6), 0.3), 0.5)
		_chips(ground + Vector2(0.0, 0.3), cols[i], 3, 3.0)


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


## Screen point of a world point before zoom and shake.
func _to_screen_raw(p: Vector2) -> Vector2:
	return Vector2(size.x * 0.5 + p.x * _px, _ground_y() - p.y * _px)


## Screen point of a world point, shake included. The punch zoom is applied to the whole drawing in _draw().
func _to_screen(p: Vector2) -> Vector2:
	return _to_screen_raw(p) + _shake_off


func _to_world(p: Vector2) -> Vector2:
	var q: Vector2 = p
	if _zoom > 0.0:
		q = _zoom_focus + (q - _zoom_focus) / (1.0 + _zoom)
	q -= _shake_off
	return Vector2((q.x - size.x * 0.5) / _px, (_ground_y() - q.y) / _px)


## Vanishing point of the battlefield: high over the middle, so each tower shows its top and
## the side that faces the other tower.
func _vp() -> Vector2:
	var g: float = _ground_y()
	return Vector2(size.x * 0.5, g - (g - top_inset) * 0.92) + _shake_off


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
	_base_xform = Transform2D.IDENTITY
	if _zoom > 0.0:
		# Scale every draw about the focus point: p' = focus + (p - focus) * (1 + zoom).
		_base_xform = Transform2D(0.0, Vector2.ONE * (1.0 + _zoom), 0.0, -_zoom_focus * _zoom)
	draw_set_transform_matrix(_base_xform)
	Backdrop.draw(self, Rect2(Vector2.ZERO, size), _ground_y(), _pal, float(level_index))
	_draw_clouds()
	_draw_ground()
	_draw_shadows()
	_draw_trails()
	_draw_boss()
	_draw_keeps()
	_draw_crew()
	for side: int in 2:
		_draw_tower(side)
	_draw_plumb()
	_draw_ghost()
	_draw_aim()
	_draw_falls()
	_draw_ball()
	_draw_marks()
	_draw_effects()
	_draw_pops()
	_draw_speech()
	_draw_coach()


func _draw_clouds() -> void:
	var sky: float = _ground_y()
	for c: Vector3 in _clouds:
		var x: float = (c.x - 0.1) * size.x
		var y: float = top_inset * 0.5 + c.y * sky
		var r: float = size.y * 0.035 * c.z
		draw_mesh(_cloud_mesh(), null, Transform2D(0.0, Vector2(r, r), 0.0, Vector2(x, y)), Color(1, 1, 1, 0.3))


## One cloud, about three units wide, as a single shape so that its parts don't show through.
static func _cloud_mesh() -> ArrayMesh:
	return ShapeMesh.cached(["cloud"], func(m: ShapeMesh) -> void:
		var top: PackedVector2Array = PackedVector2Array([Vector2(-1.7, 0.9), Vector2(1.9, 0.9)])
		# Lobes from right to left: centre and radius, each arc ending where the next begins.
		for lobe: Array in [[Vector2(1.2, 0.25), 0.72, 0.35, -2.05], [Vector2(0.0, 0.0), 1.0, -0.35, -2.75], [Vector2(-1.1, 0.35), 0.62, -1.0, -3.6]]:
			for i: int in 11:
				top.append((lobe[0] as Vector2) + Vector2.from_angle(lerpf(lobe[2], lobe[3], float(i) / 10.0)) * float(lobe[1]))
		m.fill(top, Color.WHITE, Color(1, 1, 1, 0.0)))


## Shades the ground from its lit edge down to the bottom of the screen, so the field has a front face.
func _draw_ground() -> void:
	var g: float = _ground_y() + maxf(size.y * 0.008, 6.0)
	BlockArt.draw_contact(self, Rect2(0.0, g, size.x, maxf(_px * 0.35, 12.0)), 0.3)
	draw_polygon(PackedVector2Array([Vector2(0.0, g), Vector2(size.x, g), size, Vector2(0.0, size.y)]),
			PackedColorArray([Color(0, 0, 0, 0.0), Color(0, 0, 0, 0.0), Color(0, 0, 0, 0.4), Color(0, 0, 0, 0.4)]))


## Soft shadows on the ground under the keeps and under a shot in flight, which shrink and
## fade as the shot climbs.
func _draw_shadows() -> void:
	# Lifted a little, so the shadows show above the bar that covers the lower ground.
	var g: float = _ground_y() + _shake_off.y - maxf(_px * 0.08, 3.0)
	for side: int in 2:
		var k: Rect2 = _screen_rect(game.towers[side].keep_rect())
		var lean: float = (_vp().x - k.get_center().x) * BlockArt.DEPTH * 0.5
		BlockArt.draw_shadow(self, Vector2(k.get_center().x + lean, g), Vector2(k.size.x * 0.82, maxf(_px * 0.3, 8.0)), 0.6)
	if not _flying or _flight.is_empty():
		return
	var path: PackedVector2Array = _flight
	var t: float = _flight_t
	var main: int = _flight.size() - 1
	if _flight_t >= float(main) and not _branches.is_empty():
		path = _branches[0]
		t = _flight_t - float(main)
	var i: int = clampi(int(t), 0, path.size() - 1)
	var p: Vector2 = path[i].lerp(path[mini(i + 1, path.size() - 1)], t - float(i))
	var r: float = maxf(game.bal.shot_radius * _px, 5.0)
	var fade: float = clampf(1.0 - p.y / 14.0, 0.2, 1.0)
	BlockArt.draw_shadow(self, Vector2(_to_screen(p).x, g), Vector2(r * (0.6 + 0.9 * fade), r * 0.35 * (0.6 + 0.6 * fade)), 0.5 * fade)


## The boss twist: a stone shield wall in front of the rival keep, or a raft under a drifting keep.
func _draw_boss() -> void:
	var ink_w: float = maxf(_px * 0.06, 2.5)
	if game.wall_hp > 0.0:
		var w: Rect2 = game.wall_rect()
		var r: Rect2 = _screen_rect(w)
		BlockArt.draw_depth(self, _rect_points(r.grow(ink_w * 0.5)), WALL, _vp(), 1.0, ink_w * 0.8)
		var m: ShapeMesh = ShapeMesh.new()
		m.rect(r, WALL.lightened(0.14), WALL.darkened(0.28))
		var rows: int = 4
		for row: int in range(1, rows):
			var y: float = r.position.y + r.size.y * float(row) / float(rows)
			m.line(Vector2(r.position.x, y + ink_w * 0.5), Vector2(r.end.x, y + ink_w * 0.5), Color(1, 1, 1, 0.2), ink_w * 0.5)
			m.line(Vector2(r.position.x, y), Vector2(r.end.x, y), WALL.darkened(0.45), maxf(ink_w * 0.6, 1.5))
		m.rect(Rect2(r.position, Vector2(r.size.x, maxf(r.size.y * 0.05, 3.0))), WALL.lightened(0.42), WALL.lightened(0.3))
		m.stroke(_rect_points(r.grow(ink_w * 0.5)), BlockArt.INK, ink_w, true)
		m.draw(self)
		var lost: float = 1.0 - game.wall_hp / SiegeBoss.WALL_HP
		if lost > 0.0:
			_draw_cracks(w, lost, WALL.darkened(0.7))
	if game.boss == SiegeBoss.BARGE:
		var k: Rect2 = game.towers[SiegeGame.RIVAL].keep_rect()
		var raft: Rect2 = _screen_rect(Rect2(k.position.x - 0.5, 0.0, k.size.x + 1.0, 0.5))
		var water: Rect2 = _screen_rect(Rect2(k.position.x - 1.6, 0.0, k.size.x + 3.2, 0.22))
		BlockArt.draw_depth(self, _rect_points(water), WATER, _vp(), 1.0, 0.0)
		draw_polygon(_rect_points(water), PackedColorArray([WATER.lightened(0.2), WATER.lightened(0.2), WATER.darkened(0.25), WATER.darkened(0.25)]))
		for i: int in 6:
			var x: float = water.position.x + water.size.x * (float(i) + 0.5 + 0.2 * sin(_t * 2.0 + float(i))) / 6.0
			draw_line(Vector2(x - 8.0, water.position.y), Vector2(x + 8.0, water.position.y), WATER.lightened(0.4), 2.0)
		BlockArt.draw_depth(self, _rect_points(raft.grow(ink_w * 0.5)), Color("#8a5a32"), _vp(), 1.0, ink_w * 0.8)
		var wood: Color = Color("#8a5a32")
		var m: ShapeMesh = ShapeMesh.new()
		m.rect(raft, wood.lightened(0.18), wood.darkened(0.25))
		for i: int in range(1, 6):
			var x: float = raft.position.x + raft.size.x * float(i) / 6.0
			m.line(Vector2(x, raft.position.y), Vector2(x, raft.end.y), wood.darkened(0.5), maxf(ink_w * 0.6, 1.5))
		m.stroke(_rect_points(raft.grow(ink_w * 0.5)), BlockArt.INK, ink_w, true)
		m.draw(self)


## A short word over the rival keep when its boss twist acts.
func boss_note(text: String) -> void:
	var t: SiegeTower = game.towers[SiegeGame.RIVAL]
	_pop(text, Vector2(t.base_x, t.top_y() + 1.2), Ui.GOLD)


func _draw_keeps() -> void:
	for side: int in 2:
		var t: SiegeTower = game.towers[side]
		var k: Rect2 = _screen_rect(t.keep_rect())
		var merlon: float = k.size.x / 7.0
		BlockArt.draw_keep(self, k, KEEP, _vp())
		var forked: bool = side == SiegeGame.RIVAL
		var pole_x: float = k.position.x + merlon * 0.5 if not forked else k.end.x - merlon * 0.5
		var pole_top: Vector2 = Vector2(pole_x, k.position.y - k.size.y * 1.1)
		draw_line(Vector2(pole_x, k.position.y), pole_top, BlockArt.INK, maxf(_px * 0.07, 3.0))
		draw_circle(pole_top, maxf(_px * 0.06, 3.0), Ui.GOLD)
		var col: Color = Ui.PLAYER if side == SiegeGame.PLAYER else Ui.RIVAL
		Banner.draw_flag(self, pole_top, k.size.y * 0.75, k.size.y * 0.45, col, forked, _t + float(side), -1.0 if forked else 1.0)


## How far the crown hangs above its place while a new block goes in under it: from where it sat
## on the old top, up, then down with the block. Zero with reduce motion.
func drop_lift(side: int) -> float:
	if _drop_side != side or Ui.reduce_motion() or _drop_index >= game.towers[side].blocks.size():
		return 0.0
	var k: float = clampf(_drop_t / DROP_TIME, 0.0, 1.0)
	if k < DROP_RISE:
		var up: float = 1.0 - k / DROP_RISE
		return lerpf(DROP_HEIGHT, -game.towers[side].block_rect(_drop_index).size.y, up * up)
	var down: float = (k - DROP_RISE) / (1.0 - DROP_RISE)
	return DROP_HEIGHT * (1.0 - down * down)


func _draw_tower(side: int) -> void:
	var t: SiegeTower = game.towers[side]
	var lift: float = 0.0
	if _drop_side == side:
		lift = drop_lift(side)
	var sq: float = squash(side)
	var sq_drop: float = 0.0
	if sq > 0.0 and _squash_index < t.blocks.size():
		sq_drop = t.block_rect(_squash_index).size.y * sq
	var vp: Vector2 = _vp()
	if not t.blocks.is_empty() and not (_drop_side == side and _drop_index == 0):
		_draw_contact(t.keep_rect(), shown_rect(t, 0))
	for i: int in t.blocks.size():
		var r: Rect2 = shown_rect(t, i)
		var fade: float = 1.0
		if _drop_side == side and i == _drop_index:
			# The new block fades in under the crown as the crown lifts off.
			r.position.y += maxf(lift, 0.0)
			fade = clampf(_drop_t / (CALM_FADE if Ui.reduce_motion() else DROP_TIME * DROP_RISE), 0.0, 1.0)
		elif _drop_side == side and i > _drop_index:
			r.position.y += lift
		if sq > 0.0:
			if i == _squash_index:
				r = Rect2(r.get_center().x - r.size.x * (1.0 + sq) * 0.5, r.position.y, r.size.x * (1.0 + sq), r.size.y * (1.0 - sq))
			elif i > _squash_index:
				r.position.y -= sq_drop
		var b: SiegeTower.Block = t.blocks[i]
		if b.def == game.bal.crown:
			# Crown sides, then the cannon sitting on it, then the crown's face in front.
			BlockArt.draw_crown_back(self, _screen_rect(r), b.def.colour, vp)
			if t.has_crown() and i == t.blocks.size() - 1:
				_draw_barrel(side, lift - (sq_drop if _squash_index < t.blocks.size() - 1 else 0.0))
			BlockArt.draw_crown(self, _screen_rect(r), b.def.colour)
		else:
			BlockArt.draw_block(self, _screen_rect(r), b.def.colour, BlockArt.pattern_for(game.bal, b.def), fade, vp)
		if b == _glow_block and _glow > 0.0:
			draw_colored_polygon(BlockArt.rounded(_screen_rect(r), 8.0), Color(1.0, 0.97, 0.85, 0.7 * _glow))
		if b.armour > 1.0:
			_draw_bands(_screen_rect(r))
		if b.hp < b.full_hp():
			_draw_cracks(r, 1.0 - b.hp / b.full_hp(), b.def.colour.darkened(0.7))
		if i + 1 < t.blocks.size() and not (_drop_side == side and i + 1 >= _drop_index):
			_draw_contact(r, shown_rect(t, i + 1))


## Shade on the front of a block (world rect) where the one above rests on it.
func _draw_contact(below: Rect2, above: Rect2) -> void:
	var x0: float = maxf(below.position.x, above.position.x)
	var x1: float = minf(below.end.x, above.end.x)
	if x1 > x0:
		BlockArt.draw_contact(self, _screen_rect(Rect2(x0, below.end.y - below.size.y * 0.34, x1 - x0, below.size.y * 0.34)))


## The bought tank on the crown, with `hub` (where its barrel turns) in world units.
func _draw_tank(tank: int, hub: Vector2) -> void:
	var k: float = TANK_WIDTH * _px / Sprites.TANK_SIZE.x
	draw_texture_rect(Sprites.tank(tank), Rect2(_to_screen(hub) - Sprites.TANK_HUB * k, Sprites.TANK_SIZE * k), false)


func _draw_barrel(side: int, lift: float) -> void:
	var t: SiegeTower = game.towers[side]
	var crown: Rect2 = shown_rect(t, t.blocks.size() - 1)
	var base: Vector2 = Vector2(crown.get_center().x, crown.position.y + crown.size.y * 0.45 + lift)
	var deg: float = aim_angle if side == SiegeGame.PLAYER else rival_angle
	var dir: Vector2 = Vector2(cos(deg_to_rad(deg)) * game.facing(side), sin(deg_to_rad(deg)))
	# Recoil: the barrel kicks back along its line and its mouth swells for a moment.
	var kick: float = _recoil[side] * _recoil[side] if not Ui.reduce_motion() else 0.0
	base -= dir * 0.22 * kick
	var tank: int = game.tank if side == SiegeGame.PLAYER else TankKind.FIELD
	var ink_w: float = maxf(_px * 0.05, 2.0)
	if tank != TankKind.FIELD:
		# A bought tank rides on top of the crown, so its body shows.
		var hub_h: float = (Sprites.TANK_FEET - Sprites.TANK_HUB.y) / Sprites.TANK_SIZE.x * TANK_WIDTH - TANK_SINK
		base.y = crown.position.y + crown.size.y + hub_h + lift - dir.y * 0.22 * kick
		_draw_tank(tank, base + dir * 0.22 * kick)
	var a: Vector2 = _to_screen(base)
	var b: Vector2 = _to_screen(base + dir * TankKind.BARREL_LEN[tank])
	var w: float = maxf(TankKind.BARREL_W[tank] * _px * (1.0 + 0.25 * kick), 5.0)
	_mouths[side] = b
	# Drawn pointing right, then turned. Facing left it is mirrored, so the light stays on top.
	var flip: float = -1.0 if b.x < a.x else 1.0
	var mesh: ArrayMesh = _barrel_mesh(roundf(a.distance_to(b)), roundf(w * 2.0) * 0.5, maxf(0.15 * _px * (1.0 + 0.5 * kick), 3.0), maxf(0.14 * _px, 4.0), ink_w)
	draw_mesh(mesh, null, Transform2D((b - a).angle(), Vector2(1.0, flip), 0.0, a))


## A cannon barrel along +x from the origin: a rounded tube with a lit band, a flared mouth and a
## wooden hub.
static func _barrel_mesh(length: float, w: float, mouth: float, hub: float, ink_w: float) -> ArrayMesh:
	return ShapeMesh.cached(["barrel", length, w, snappedf(mouth, 0.5), snappedf(hub, 0.5), ink_w], func(m: ShapeMesh) -> void:
		var half: float = w * 0.5
		m.rect(Rect2(0.0, -half - ink_w, length, w + ink_w * 2.0), BlockArt.INK, BlockArt.INK)
		var tones: Array[Color] = [BARREL.lightened(0.18), BARREL.lightened(0.5), BARREL.lightened(0.2), BARREL.darkened(0.25)]
		var at: Array[float] = [-1.0, -0.45, 0.1, 1.0]
		for i: int in 3:
			m.rect(Rect2(0.0, half * at[i], length, half * (at[i + 1] - at[i])), tones[i], tones[i + 1])
		for f: float in [0.4, 0.72]:
			m.rect(Rect2(length * f, -half, maxf(w * 0.12, 1.5), w), BARREL.lightened(0.1), BARREL.darkened(0.5))
		var tip: Vector2 = Vector2(length, 0.0)
		m.disc(tip, Vector2.ONE * (mouth + ink_w), BlockArt.INK, BlockArt.INK)
		m.disc(tip, Vector2.ONE * mouth, BARREL.lightened(0.18), BARREL.lightened(0.38))
		m.disc(tip, Vector2.ONE * mouth * 0.5, Color("#0b0c12"), BlockArt.INK)
		var wood: Color = Color("#c98a4b")
		m.disc(Vector2.ZERO, Vector2.ONE * (hub + ink_w), BlockArt.INK, BlockArt.INK)
		m.disc(Vector2.ZERO, Vector2.ONE * hub, wood.lightened(0.2), wood.darkened(0.15))
		m.disc(Vector2.ZERO, Vector2.ONE * hub * 0.35, BlockArt.INK, BlockArt.INK, 10))


## Iron straps on a fortified block, so a tougher rival tower reads at a glance.
func _draw_bands(r: Rect2) -> void:
	var w: float = maxf(r.size.x * 0.07, 4.0)
	for f: float in [0.18, 0.82]:
		var x: float = r.position.x + r.size.x * f - w * 0.5
		var m: ShapeMesh = ShapeMesh.new()
		var strap: Rect2 = Rect2(x, r.position.y, w, r.size.y)
		m.rect(strap, BAND.lightened(0.2), BAND.darkened(0.3))
		m.stroke(_rect_points(strap), BlockArt.INK, maxf(w * 0.15, 1.5), true)
		m.disc(strap.get_center(), Vector2.ONE * w * 0.32, BAND.lightened(0.65), BAND.lightened(0.35), 12)
		m.draw(self)


func _draw_cracks(r: Rect2, frac: float, col: Color) -> void:
	var n: int = clampi(int(ceil(frac * 3.0)), 1, 3)
	var m: ShapeMesh = ShapeMesh.new()
	var w: float = maxf(_px * 0.05, 3.0)
	# A light edge beside each crack, so it reads as a cut on dark iron and pale stone alike.
	var glint: Color = Color(col.lightened(0.75), 0.55)
	var off: Vector2 = Vector2(w, w * 0.4) * 0.7
	for c: int in n:
		var x0: float = 0.2 + 0.3 * float(c)
		var pts: PackedVector2Array = PackedVector2Array()
		var lit: PackedVector2Array = PackedVector2Array()
		for s: int in 4:
			var fx: float = x0 + (0.06 if s % 2 == 0 else -0.05)
			var fy: float = 1.0 - 0.22 * float(s)
			pts.append(_to_screen(r.position + Vector2(r.size.x * fx, r.size.y * fy)))
			lit.append(pts[s] + off)
		m.stroke(lit, glint, w * 0.6)
		m.stroke(pts, BlockArt.INK, w)
		if frac > 0.5:
			# A second stage: the crack branches.
			m.line(pts[1], pts[1] + Vector2(r.size.x * 0.1 * _px, -r.size.y * 0.15 * _px), BlockArt.INK, maxf(_px * 0.035, 2.0))
	m.draw(self)


func _draw_plumb() -> void:
	var t: SiegeTower = game.towers[SiegeGame.PLAYER]
	if not t.has_crown():
		return
	var lean: float = t.lean_ratio()
	var col: Color = Ui.TEXT.lerp(Ui.BAD, clampf((lean - 0.35) / 0.6, 0.0, 1.0))
	# Faint while the tower is safe, clear once it leans.
	col.a = lerpf(0.3, 0.95, clampf((lean - 0.3) / 0.4, 0.0, 1.0))
	var top: Vector2 = _to_screen(Vector2(t.base_x, t.top_y() + 0.5))
	var bottom: Vector2 = _to_screen(Vector2(t.base_x, game.bal.keep_height))
	draw_dashed_line(top, bottom, col, 2.0, 8.0)
	draw_circle(top, 4.0, col)
	var bob: PackedVector2Array = PackedVector2Array([
		bottom + Vector2(0.0, -14.0), bottom + Vector2(6.0, -6.0), bottom, bottom + Vector2(-6.0, -6.0)])
	draw_colored_polygon(bob, col)
	if lean > 0.6:
		var at: Vector2 = top + Vector2(26.0, -8.0)
		var ring: float = 24.0 if Ui.reduce_motion() else 24.0 + 3.0 * sin(_t * 4.0)
		draw_mesh(BlockArt.soft_disc(), null, Transform2D(0.0, Vector2(ring, ring) * 1.5, 0.0, at), Color(Ui.BAD, 0.45))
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
	BlockArt.draw_block(self, sr, def.colour, BlockArt.pattern_for(game.bal, def), 0.6, _vp())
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
	var points: int = roundi(GUIDE_POINTS * game.guide_mult())
	var s: SiegeShot = game.plan_shot(SiegeGame.PLAYER, aim_angle, aim_power, points, aim_kind)
	var n: int = s.points.size()
	for i: int in range(2, n, 3):
		var fade: float = 1.0 - float(i) / float(points + 1)
		var r: float = lerpf(6.0, 9.0, fade)
		draw_mesh(_guide_mesh(), null, Transform2D(0.0, Vector2(r, r), 0.0, _to_screen(s.points[i])), Color(1, 1, 1, 0.35 + 0.65 * fade))
	var t: SiegeTower = game.towers[SiegeGame.PLAYER]
	var at: Vector2 = _to_screen(Vector2(t.base_x, t.top_y() + 1.5))
	var power_w: float = 160.0
	var bar: Rect2 = Rect2(at + Vector2(-power_w * 0.5, 14.0), Vector2(power_w, 12.0))
	draw_rect(bar, Color(0, 0, 0, 0.45))
	draw_rect(Rect2(bar.position, Vector2(power_w * aim_power, bar.size.y)), Ui.GOLD.lerp(Ui.BAD, aim_power * aim_power))
	_text(Str.AIM_READOUT % [int(round(aim_angle)), int(round(aim_power * 100.0))], at, Color.WHITE, Ui.FONT_SMALL)


## A white dot with a dark rim, so the aim line shows on a pale sky as well as a dark one.
static func _guide_mesh() -> ArrayMesh:
	return ShapeMesh.cached(["guide"], func(m: ShapeMesh) -> void:
		m.disc(Vector2.ZERO, Vector2.ONE, Color(BlockArt.INK, 0.8), Color(BlockArt.INK, 0.45), 16)
		m.disc(Vector2.ZERO, Vector2.ONE * 0.68, Color.WHITE, Color.WHITE, 16))


func _draw_falls() -> void:
	for f: Dictionary in _falls:
		var k: float = clampf(float(f["t"]) / TOPPLE_TIME, 0.0, 1.0)
		var tt: float = float(f["t"])
		var dir: float = f["dir"]
		var pivot: Vector2 = f["pivot"]
		var turn: float = -dir * deg_to_rad(85.0) * k * k
		var shift: Vector2 = Vector2(dir * 1.2 * tt, -0.5 * game.bal.gravity * tt * tt)
		if Ui.reduce_motion():
			# No tumbling: the lost section fades where it stood.
			turn = 0.0
			shift = Vector2.ZERO
		var shapes: Array[PackedVector2Array] = f["shapes"]
		var cols: Array[Color] = f["cols"]
		var defs: Array[BlockDef] = f["defs"]
		for i: int in shapes.size():
			var moved: PackedVector2Array = PackedVector2Array()
			for p: Vector2 in shapes[i]:
				moved.append(pivot + (p - pivot).rotated(turn) + shift)
			var pts: PackedVector2Array = _screen_poly(moved)
			var alpha: float = 1.0 - (minf(tt / (CALM_FADE * 2.0), 1.0) if Ui.reduce_motion() else k * k)
			BlockArt.draw_depth(self, pts, cols[i], _vp(), alpha, maxf(_px * 0.04, 2.0))
			# The front face turns with the fall and keeps its wood grain, joints or rivets.
			var def: BlockDef = defs[i]
			var s: Vector2 = (Vector2(def.width, def.height) * _px).round()
			var mid: Vector2 = Vector2.ZERO
			for p: Vector2 in _rect_points(_bounds(shapes[i])):
				mid += p * 0.25
			var centre: Vector2 = _to_screen(pivot + (mid - pivot).rotated(turn) + shift)
			var mesh: ArrayMesh = BlockArt.crown_mesh(s, def.colour) if def == game.bal.crown else BlockArt.block_mesh(s, def.colour, BlockArt.pattern_for(game.bal, def))
			draw_mesh(mesh, null, Transform2D(-turn, centre) * Transform2D(0.0, -s * 0.5), Color(1, 1, 1, alpha))


func _draw_ball() -> void:
	if not _flying or _flight.size() == 0:
		return
	var main: int = _flight.size() - 1
	if _flight_t < float(main) or _branches.is_empty():
		_draw_flying(_flight, _flight_t, true, 1.0)
		return
	_draw_trail(_flight, main, _flight_side, 1.0)
	for b: PackedVector2Array in _branches:
		var t: float = _flight_t - float(main)
		if t < float(b.size() - 1):
			_draw_flying(b, t, false, 0.7)


## The shot at point `t` of a path, with its trail and an arrow when it is above the view.
func _draw_flying(path: PackedVector2Array, t: float, arrow: bool, scale_by: float) -> void:
	var i: int = clampi(int(t), 0, path.size() - 1)
	var j: int = mini(i + 1, path.size() - 1)
	var p: Vector2 = path[i].lerp(path[j], t - float(i))
	_draw_trail(path, i, _flight_side, 1.0)
	var sp: Vector2 = _to_screen(p)
	if sp.y < top_inset:
		if arrow:
			var x: float = clampf(sp.x, 16.0, size.x - 16.0)
			var y: float = top_inset + 4.0
			draw_colored_polygon(PackedVector2Array([Vector2(x, y), Vector2(x + 14.0, y + 22.0), Vector2(x - 14.0, y + 22.0)]), Color.WHITE)
		if sp.y < 0.0:
			return
	var dir: Vector2 = (path[j] - path[i]) if j > i else Vector2(game.facing(_flight_side), 0.0)
	# The Chain Shot flies as two separate balls.
	var kind: int = ShotKind.BALL if _flight_kind == ShotKind.CHAIN else _flight_kind
	draw_shot(self, sp, kind, maxf(game.bal.shot_radius * _px, 5.0) * scale_by, Vector2(dir.x, -dir.y).angle(), _t, _base_xform)


## Draws one shot of a kind at screen point `at`, `r` pixels across the Ball's radius, flying
## along screen angle `heading`. Also used by the shot chips in the bar.
static func draw_shot(ci: CanvasItem, at: Vector2, kind: int, r: float, heading: float, time: float, base: Transform2D = Transform2D.IDENTITY, alpha: float = 1.0) -> void:
	var k: int = clampi(kind, 0, ShotKind.COUNT - 1)
	var rr: float = r * SHOT_SIZES[k]
	Sprites.draw_shot(ci, at, k, rr, heading, time, base, alpha)
	if k == ShotKind.KITE:
		# The tail flutters behind the kite.
		var fwd: Vector2 = Vector2.from_angle(heading)
		var side: Vector2 = fwd.orthogonal()
		var tail: PackedVector2Array = PackedVector2Array()
		for i: int in 5:
			tail.append(at - fwd * rr * (1.2 + 0.4 * float(i)) + side * rr * 0.3 * sin(time * 14.0 + float(i)))
		ci.draw_polyline(tail, Color(BlockArt.INK, alpha), maxf(rr * 0.14, 1.5), true)


## Lingering trails of each side's last shot, so the next aim can be judged against it.
func _draw_trails() -> void:
	for side: int in 2:
		if _flying and _flight_side == side:
			continue
		var path: PackedVector2Array = _trails[side]
		if path.size() > 1:
			_draw_trail(path, path.size() - 1, side, 0.55)


## Puffs along a flight path up to point `upto`: small and faint far back, bigger near the end.
func _draw_trail(path: PackedVector2Array, upto: int, side: int, strength: float) -> void:
	var tint: Color = Color(1, 1, 1) if side == SiegeGame.PLAYER else Color(1, 0.82, 0.8)
	var n: int = mini(upto, path.size() - 1)
	var first: int = n % TRAIL_EVERY
	for k: int in range(first, n, TRAIL_EVERY):
		var along: float = float(k) / float(maxi(n, 1))
		var col: Color = tint
		col.a = (0.12 + 0.3 * along) * strength
		var r: float = maxf(game.bal.shot_radius * _px * (0.45 + 0.6 * along), 2.0)
		draw_mesh(BlockArt.soft_disc(), null, Transform2D(0.0, Vector2(r, r) * 1.25, 0.0, _to_screen(path[k])), Color(col, col.a * 1.7))


func _draw_effects() -> void:
	for u: Dictionary in _dust:
		var k: float = float(u["t"]) / DUST_LIFE
		var r: float = float(u["r"]) * (0.6 + 0.8 * k) * _px
		var c: Vector2 = _to_screen(u["pos"])
		var col: Color = Color(0.93, 0.9, 0.85, 0.55 * (1.0 - k))
		draw_mesh(_puff_mesh(), null, Transform2D(0.0, Vector2(r, r), 0.0, c), col)
	var bits: ShapeMesh = ShapeMesh.new()
	for ch: Dictionary in _chunks:
		_add_chunk(bits, ch)
	for p: Dictionary in _parts:
		var r: float = float(p["size"]) * _px
		var c: Vector2 = _to_screen(p["pos"])
		var col: Color = p["col"]
		col.a = clampf(float(p["life"]) * 2.5, 0.0, 1.0)
		bits.rect(Rect2(c - Vector2(r, r) * 0.5, Vector2(r, r)), col.lightened(0.15), col.darkened(0.15))
	bits.draw(self)
	for f: Dictionary in _flashes:
		var k: float = float(f["t"]) / 0.35
		var big: bool = f["big"]
		var calm: bool = Ui.reduce_motion()
		var r: float = (0.4 + (0.3 if calm else k) * (1.1 if big else 0.6)) * _px
		draw_circle(_to_screen(f["pos"]), r, Color(1.0, 0.92, 0.6, 0.6 * (1.0 - k)))
		if big:
			_draw_star(_to_screen(f["pos"]), (0.55 + 0.35 * (0.0 if calm else k)) * _px, 1.0 - k)
	for m: Dictionary in _muzzle:
		var k: float = float(m["t"]) / 0.35
		var at: Vector2 = _mouths[int(m["side"])] if game.towers[int(m["side"])].has_crown() and _mouths[int(m["side"])].is_finite() else _to_screen(m["pos"])
		var glow: float = (0.5 + (0.0 if Ui.reduce_motion() else k * 0.5)) * _px
		draw_mesh(BlockArt.soft_disc(), null, Transform2D(0.0, Vector2(glow, glow) * 1.3, 0.0, at), Color(1.0, 0.85, 0.5, 0.9 * (1.0 - k)))
		if k < 0.45 and not Ui.reduce_motion():
			# A short tongue of flame along the barrel.
			var fwd: Vector2 = Vector2((m["dir"] as Vector2).x, -(m["dir"] as Vector2).y)
			var wide: Vector2 = fwd.orthogonal() * 0.24 * _px * (1.0 - k)
			var long: Vector2 = fwd * (0.7 + 0.9 * k) * _px
			draw_colored_polygon(PackedVector2Array([at - wide, at + long * 0.45 - wide * 1.4, at + long, at + long * 0.45 + wide * 1.4, at + wide]), Color(FIRE, 1.0 - k * 2.0))
			draw_colored_polygon(PackedVector2Array([at - wide * 0.5, at + long * 0.6, at + wide * 0.5]), Color(1.0, 0.96, 0.75, 1.0 - k * 2.0))
	if not _confetti.is_empty():
		var paper: ShapeMesh = ShapeMesh.new()
		for c: Dictionary in _confetti:
			var t: float = c["t"]
			var half: float = float(c["size"]) * _px * 0.5
			# Turning edge on and back as it falls.
			var flip: Vector2 = Vector2.from_angle(float(c["phase"]) + t * 3.0) * half
			var thin: Vector2 = flip.orthogonal() * 0.6 * sin(t * 9.0 + float(c["phase"]))
			var mid: Vector2 = _to_screen(c["pos"])
			var col: Color = Color(c["col"], clampf((CONFETTI_LIFE - t) * 2.5, 0.0, 1.0))
			paper.quad(mid - flip - thin, mid + flip - thin, mid + flip + thin, mid - flip + thin, col, col, col.darkened(0.2), col.darkened(0.2))
		paper.draw(self)


## Spiky burst on a block hit. It stays small, so it never flashes the whole screen.
func _draw_star(c: Vector2, r: float, alpha: float) -> void:
	var pts: PackedVector2Array = PackedVector2Array()
	for i: int in 18:
		var rr: float = r if i % 2 == 0 else r * 0.45
		pts.append(c + Vector2.from_angle(TAU * float(i) / 18.0 - PI * 0.5) * rr)
	draw_colored_polygon(pts, Color(1.0, 0.97, 0.8, 0.9 * alpha))
	var edge: Color = Color(0.11, 0.12, 0.17, 0.8 * alpha)
	_outline(pts, edge, 3.0)


## A dust cloud: three soft lobes, lit from above.
static func _puff_mesh() -> ArrayMesh:
	return ShapeMesh.cached(["puff"], func(m: ShapeMesh) -> void:
		for lobe: Vector3 in [Vector3(0.7, 0.25, 0.8), Vector3(-0.6, 0.3, 0.7), Vector3(0.0, 0.0, 1.1)]:
			m.disc(Vector2(lobe.x, lobe.y), Vector2.ONE * lobe.z, Color(1, 1, 1, 0.9), Color(0.85, 0.82, 0.8, 0.0)))


func _add_chunk(m: ShapeMesh, ch: Dictionary) -> void:
	var c: Vector2 = _to_screen(ch["pos"])
	var r: float = float(ch["size"]) * _px * 0.5
	var rot: float = ch["rot"]
	var unit: Array = [
		[Vector2(-1.0, -0.4), Vector2(0.6, -0.7), Vector2(1.0, 0.3), Vector2(-0.3, 0.7)],
		[Vector2(-1.0, -0.2), Vector2(1.0, -0.5), Vector2(0.4, 0.6)],
		[Vector2(-1.0, -0.25), Vector2(1.0, -0.25), Vector2(1.0, 0.25), Vector2(-1.0, 0.25)],
	][int(ch["shape"])]
	var pts: PackedVector2Array = PackedVector2Array()
	for u: Vector2 in unit:
		pts.append(c + (u * r).rotated(rot))
	var col: Color = ch["col"]
	col.a = clampf(float(ch["life"]) / 0.4, 0.0, 1.0)
	m.fill(pts, col.lightened(0.2), col.darkened(0.15))
	m.stroke(pts, col.darkened(0.6), 2.0, true)


func _draw_pops() -> void:
	var font: Font = get_theme_default_font()
	for p: Dictionary in _pops:
		var k: float = float(p["t"]) / POP_LIFE
		var grow: float = 1.0
		var rise: float = 0.6 * k
		if not Ui.reduce_motion():
			grow = 0.6 + 0.6 * minf(k * 5.0, 1.0) - 0.2 * clampf((k - 0.2) * 5.0, 0.0, 1.0)
		else:
			rise = 0.0
		var col: Color = p["col"]
		col.a = 1.0 - clampf((k - 0.6) / 0.4, 0.0, 1.0)
		var fs: int = int(Ui.FONT * grow)
		var at: Vector2 = _to_screen((p["pos"] as Vector2) + Vector2(0.0, rise))
		var w: float = font.get_string_size(str(p["text"]), HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
		var x: float = clampf(at.x - w * 0.5, 6.0, maxf(size.x - w - 6.0, 6.0))
		var ink: Color = Color(0.11, 0.12, 0.17, 0.85 * col.a)
		draw_string_outline(font, Vector2(x, at.y), str(p["text"]), HORIZONTAL_ALIGNMENT_LEFT, -1, fs, 10, ink)
		draw_string(font, Vector2(x, at.y), str(p["text"]), HORIZONTAL_ALIGNMENT_LEFT, -1, fs, col)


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


func _bounds(pts: PackedVector2Array) -> Rect2:
	var r: Rect2 = Rect2(pts[0], Vector2.ZERO)
	for p: Vector2 in pts:
		r = r.expand(p)
	return r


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
