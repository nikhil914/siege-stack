extends GutTest
## Hit stop, slow motion, shake, debris and trails on the battle canvas, and how reduce motion
## and the shake setting turn them down.

var bal: SiegeBalance
var view: BattleView
var canvas: BattleCanvas
var _saved: Dictionary = {}


func before_each() -> void:
	_saved = Save.data.duplicate(true)
	Save.data["reduce_motion"] = false
	Save.data["shake"] = true
	bal = load("res://data/balance.tres").duplicate(true)
	view = BattleView.new()
	view.size = Vector2(1600, 900)
	view.setup(bal, 0)
	add_child_autofree(view)
	canvas = view.canvas


func after_each() -> void:
	Save.data = _saved


func _step(seconds: float, dt: float = 1.0 / 60.0) -> void:
	var left: float = seconds
	while left > 0.0:
		canvas._process(dt)
		left -= dt


func _broke_outcome() -> SiegeGame.Outcome:
	var o: SiegeGame.Outcome = SiegeGame.Outcome.new()
	o.damage = 2.0
	o.broke = true
	return o


func _block_shot() -> SiegeShot:
	var s: SiegeShot = SiegeShot.new()
	s.shooter = SiegeGame.PLAYER
	s.hit = SiegeShot.Hit.BLOCK
	s.index = 0
	s.end = view.game.towers[SiegeGame.RIVAL].block_rect(0).get_center()
	s.points = PackedVector2Array([view.game.towers[SiegeGame.PLAYER].cannon_pos(), s.end])
	return s


func test_hit_stop_freezes_then_returns_to_full_speed() -> void:
	canvas.hit_stop(BattleCanvas.STOP_BREAK)
	assert_eq(canvas.fx_scale(), 0.0)
	_step(BattleCanvas.STOP_BREAK + 0.05)
	assert_eq(canvas.fx_scale(), 1.0)


func test_slow_motion_runs_after_hit_stop_then_ends() -> void:
	canvas.hit_stop(0.05)
	canvas.slow_motion(BattleCanvas.SLOW_TIME)
	assert_eq(canvas.fx_scale(), 0.0, "hit stop comes first")
	_step(0.1)
	assert_eq(canvas.fx_scale(), BattleCanvas.SLOW_SCALE)
	_step(BattleCanvas.SLOW_TIME)
	assert_eq(canvas.fx_scale(), 1.0)


func test_trauma_shakes_and_settles() -> void:
	canvas.add_trauma(1.0)
	_step(0.05)
	assert_gt(canvas.shake_offset().length(), 0.0)
	_step(1.0)
	assert_eq(canvas.shake_offset(), Vector2.ZERO)


func test_shake_setting_off_keeps_field_still() -> void:
	Save.data["shake"] = false
	canvas.add_trauma(1.0)
	_step(0.05)
	assert_eq(canvas.shake_offset(), Vector2.ZERO)


func test_reduce_motion_turns_off_stop_slow_zoom_and_shake() -> void:
	Save.data["reduce_motion"] = true
	canvas.hit_stop(0.1)
	canvas.slow_motion(0.5)
	canvas.punch(Vector2.ZERO, BattleCanvas.PUNCH)
	canvas.add_trauma(1.0)
	_step(0.05)
	assert_eq(canvas.fx_scale(), 1.0)
	assert_eq(canvas.zoom(), 0.0)
	assert_eq(canvas.shake_offset(), Vector2.ZERO)


func test_debris_and_dust_stay_under_caps() -> void:
	for i: int in 12:
		canvas.impact(_block_shot(), _broke_outcome(), Rect2(Vector2(3, 1), Vector2(1.6, 0.55)), Color.BROWN, Callable())
	assert_gt(canvas.chunk_count(), 0)
	assert_lte(canvas.chunk_count(), BattleCanvas.MAX_CHUNKS)
	assert_lte(canvas.dust_count(), BattleCanvas.MAX_DUST)
	assert_lte(canvas.particle_count(), BattleCanvas.MAX_PARTS)
	_step(BattleCanvas.CHUNK_LIFE * 1.3 + BattleCanvas.STOP_BREAK)
	assert_eq(canvas.chunk_count(), 0, "debris fades away")


func test_reduce_motion_halves_debris() -> void:
	canvas.impact(_block_shot(), _broke_outcome(), Rect2(Vector2(3, 1), Vector2(1.6, 0.55)), Color.BROWN, Callable())
	var full: int = canvas.chunk_count()
	canvas.free_effects()
	Save.data["reduce_motion"] = true
	canvas.impact(_block_shot(), _broke_outcome(), Rect2(Vector2(3, 1), Vector2(1.6, 0.55)), Color.BROWN, Callable())
	assert_lt(canvas.chunk_count(), full)


func test_hit_shows_one_pop_word() -> void:
	canvas.impact(_block_shot(), _broke_outcome(), Rect2(Vector2(3, 1), Vector2(1.6, 0.55)), Color.BROWN, Callable())
	canvas.impact(_block_shot(), _broke_outcome(), Rect2(Vector2(3, 1), Vector2(1.6, 0.55)), Color.BROWN, Callable())
	assert_eq(canvas.pop_count(), 1, "the same word is not stacked")


func test_trail_stays_until_the_side_fires_again() -> void:
	var s: SiegeShot = view.game.plan_shot(SiegeGame.PLAYER, 45.0, 0.6)
	var landed: Array[bool] = [false]
	canvas.fly(s, func() -> void: landed[0] = true)
	_step(BattleCanvas.MAX_FLIGHT_TIME + 0.5)
	assert_true(landed[0])
	assert_eq(canvas.trail(SiegeGame.PLAYER).size(), s.points.size())
	assert_eq(canvas.trail(SiegeGame.RIVAL).size(), 0)
	canvas.fly(s, Callable())
	assert_eq(canvas.trail(SiegeGame.PLAYER).size(), 0, "a new shot clears the old trail")


func test_dropped_block_squashes_then_settles() -> void:
	var done: Array[bool] = [false]
	canvas.drop(SiegeGame.PLAYER, func() -> void: done[0] = true)
	_step(BattleCanvas.DROP_TIME + 0.05)
	assert_true(done[0])
	assert_gt(canvas.squash(SiegeGame.PLAYER), 0.0)
	_step(BattleCanvas.SQUASH_TIME)
	assert_eq(canvas.squash(SiegeGame.PLAYER), 0.0)


func test_crown_falling_plays_slow_motion() -> void:
	var g: SiegeGame = view.game
	var t: SiegeTower = g.towers[SiegeGame.RIVAL]
	t.blocks[-1].hp = 0.01
	var s: SiegeShot = SiegeShot.new()
	s.shooter = SiegeGame.PLAYER
	s.hit = SiegeShot.Hit.BLOCK
	s.index = t.blocks.size() - 1
	s.end = t.block_rect(s.index).get_center()
	s.points = PackedVector2Array([g.towers[SiegeGame.PLAYER].cannon_pos(), s.end])
	view.play_shot(s)
	_step(0.3)
	assert_false(t.has_crown())
	assert_gt(canvas.slow_left(), 0.0)
	assert_gt(canvas.zoom(), 0.0)


func test_shoved_block_slides_to_its_new_place() -> void:
	var t: SiegeTower = view.game.towers[SiegeGame.RIVAL]
	_step(0.05)
	var from: float = canvas.shown_rect(t, 0).position.x
	t.push(0, 0.3)
	canvas.hit_stop(0.05)
	_step(0.03)
	assert_almost_eq(canvas.shown_rect(t, 0).position.x, from, 0.001, "hit stop holds it")
	_step(0.06)
	var mid: float = canvas.shown_rect(t, 0).position.x
	assert_gt(absf(mid - from), 0.01)
	assert_gt(absf(t.block_rect(0).position.x - mid), 0.01)
	_step(0.6)
	assert_almost_eq(canvas.shown_rect(t, 0).position.x, t.block_rect(0).position.x, 0.001)


func test_crown_lifts_then_lands_with_a_new_block() -> void:
	view.game.build(0, view.game.towers[SiegeGame.PLAYER].support_x())
	canvas.drop(SiegeGame.PLAYER, Callable())
	assert_lt(canvas.drop_lift(SiegeGame.PLAYER), 0.0, "starts on the old top")
	_step(BattleCanvas.DROP_TIME * BattleCanvas.DROP_RISE)
	assert_gt(canvas.drop_lift(SiegeGame.PLAYER), BattleCanvas.DROP_HEIGHT * 0.5)
	_step(BattleCanvas.DROP_TIME)
	assert_eq(canvas.drop_lift(SiegeGame.PLAYER), 0.0)


func test_celebration_is_capped_and_ends() -> void:
	canvas.celebrate(SiegeGame.PLAYER)
	canvas.celebrate(SiegeGame.PLAYER)
	assert_eq(canvas.confetti_count(), BattleCanvas.MAX_CONFETTI)
	_step(BattleCanvas.CONFETTI_LIFE + 0.1)
	assert_eq(canvas.confetti_count(), 0)


func test_reduce_motion_swaps_movement_for_fades() -> void:
	Save.data["reduce_motion"] = true
	var t: SiegeTower = view.game.towers[SiegeGame.RIVAL]
	_step(0.05)
	t.push(0, 0.3)
	_step(0.02)
	assert_almost_eq(canvas.shown_rect(t, 0).position.x, t.block_rect(0).position.x, 0.001, "no slide")
	canvas.drop(SiegeGame.PLAYER, Callable())
	assert_eq(canvas.drop_lift(SiegeGame.PLAYER), 0.0, "no lift")
	canvas.fire_flash(SiegeGame.PLAYER)
	canvas.impact(_block_shot(), _broke_outcome(), Rect2(Vector2(3, 1), Vector2(1.6, 0.55)), Color.BROWN, Callable())
	canvas.celebrate(SiegeGame.PLAYER)
	assert_eq(canvas.particle_count() + canvas.chunk_count() + canvas.dust_count() + canvas.confetti_count(), 0, "no debris")
	assert_eq(canvas.pop_count(), 1, "the word still says what happened")


func test_effects_do_not_touch_the_rules_dice() -> void:
	var before: int = view.game.rng.state
	canvas.fire_flash(SiegeGame.PLAYER)
	canvas.impact(_block_shot(), _broke_outcome(), Rect2(Vector2(3, 1), Vector2(1.6, 0.55)), Color.BROWN, Callable())
	canvas.celebrate(SiegeGame.PLAYER)
	assert_eq(view.game.rng.state, before)
