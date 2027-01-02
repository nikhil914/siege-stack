extends GutTest
## Steady release, the cancel ring and fine aim, and the line that says why a tower fell.

const START: Vector2 = Vector2(900.0, 400.0)
const AIMED: Vector2 = Vector2(600.0, 600.0)

var bal: SiegeBalance
var _saved: Dictionary = {}


func before_each() -> void:
	_saved = Save.data.duplicate(true)
	bal = load("res://data/balance.tres").duplicate(true)


func after_each() -> void:
	Save.data = _saved


## A drag out to AIMED over 200 ms, without fine aim unless asked.
func _out(fine_on: bool = false) -> AimDrag:
	var d: AimDrag = AimDrag.new(START, 0, fine_on)
	for i: int in range(1, 11):
		d.move(START.lerp(AIMED, float(i) / 10.0), i * 20)
	return d


func test_finger_roll_on_lift_is_ignored() -> void:
	var d: AimDrag = _out()
	var aimed: Vector2 = d.pull()
	d.move(AIMED + Vector2(4.0, 3.0), 960)
	assert_true(d.lift(AIMED + Vector2(8.0, 6.0), 1000), "10 px roll still fires")
	assert_eq(d.pull(), aimed)


func test_flick_before_lift_is_kept() -> void:
	var d: AimDrag = _out()
	d.move(AIMED + Vector2(-30.0, 0.0), 960)
	assert_true(d.lift(AIMED + Vector2(-60.0, 0.0), 1000))
	assert_eq(d.pull(), START - AIMED + Vector2(60.0, 0.0))


func test_slow_steady_move_into_the_lift_is_kept() -> void:
	var d: AimDrag = _out()
	for i: int in range(1, 21):
		d.move(AIMED + Vector2(-2.0 * i, 0.0), 1000 + i * 16)
	assert_true(d.lift(AIMED + Vector2(-40.0, 0.0), 1330))
	assert_almost_eq(d.pull().x, START.x - AIMED.x + 40.0, 0.01)


func test_a_tap_or_a_return_to_the_start_cancels() -> void:
	var tap: AimDrag = AimDrag.new(START, 0)
	assert_false(tap.lift(START + Vector2(10.0, 0.0), 100))
	assert_false(tap.armed, "the ring stays away until the finger has been out")
	var d: AimDrag = _out()
	assert_false(d.cancelling())
	d.move(START + Vector2(-30.0, 20.0), 400)
	assert_true(d.cancelling())
	assert_false(d.lift(START + Vector2(-30.0, 20.0), 420))


func test_coming_back_out_of_the_ring_aims_again() -> void:
	var d: AimDrag = _out()
	d.move(START, 400)
	d.move(AIMED, 600)
	assert_true(d.lift(AIMED, 900))
	assert_eq(d.pull(), START - AIMED)


func test_holding_still_turns_on_fine_steps() -> void:
	var d: AimDrag = _out(true)
	assert_false(d.hold(400))
	assert_true(d.hold(600), "turns on once")
	assert_false(d.hold(650))
	var was: Vector2 = d.pull()
	d.move(AIMED + Vector2(-30.0, 0.0), 700)
	assert_almost_eq(d.pull().x - was.x, 30.0 * AimDrag.FINE_SHARE, 0.01)
	assert_lt((d.pull() - was).length() / 648.0, 0.02, "30 px moves power less than 2 points")


func test_a_big_swing_leaves_fine_aim_without_a_jump() -> void:
	var d: AimDrag = _out(true)
	d.hold(700)
	d.move(AIMED + Vector2(-170.0, 0.0), 800)
	assert_true(d.fine)
	d.move(AIMED + Vector2(-190.0, 0.0), 820)
	assert_false(d.fine)
	var was: Vector2 = d.pull()
	d.move(AIMED + Vector2(-200.0, 0.0), 840)
	assert_almost_eq(d.pull().x - was.x, 10.0, 0.01)


func test_fine_aim_can_be_turned_off_and_waits_for_the_ring() -> void:
	var off: AimDrag = _out(false)
	assert_false(off.hold(5000))
	var resting: AimDrag = AimDrag.new(START, 0, true)
	assert_false(resting.hold(5000), "a finger resting at the start is not aiming")
	Save.data.erase("fine_aim")
	assert_true(Save.fine_aim_on(), "on for older saves")


func _view() -> BattleView:
	var v: BattleView = BattleView.new()
	v.size = Vector2(1600, 900)
	v.setup(bal, 2)
	add_child_autofree(v)
	return v


func _touch(c: BattleCanvas, at: Vector2, down: bool) -> void:
	var e: InputEventMouseButton = InputEventMouseButton.new()
	e.button_index = MOUSE_BUTTON_LEFT
	e.pressed = down
	e.position = at
	c._gui_input(e)


func _slide(c: BattleCanvas, at: Vector2) -> void:
	var e: InputEventMouseMotion = InputEventMouseMotion.new()
	e.position = at
	c._gui_input(e)


func test_cancelling_costs_nothing() -> void:
	var v: BattleView = _view()
	var c: BattleCanvas = v.canvas
	watch_signals(c)
	var g: SiegeGame = v.game
	var before: Array = [g.turn, g.turns, g.wind, g.charges(SiegeGame.PLAYER, ShotKind.BALL)]
	_touch(c, START, true)
	_slide(c, AIMED)
	assert_true(c.is_aiming())
	_slide(c, START + Vector2(5.0, 0.0))
	assert_false(c.is_aiming())
	_touch(c, START + Vector2(5.0, 0.0), false)
	assert_signal_not_emitted(c, "fired")
	assert_eq([g.turn, g.turns, g.wind, g.charges(SiegeGame.PLAYER, ShotKind.BALL)], before)


func test_a_drag_still_fires_at_the_pulled_angle() -> void:
	var c: BattleCanvas = _view().canvas
	watch_signals(c)
	_touch(c, START, true)
	_slide(c, START + Vector2(-200.0, 200.0))
	_touch(c, START + Vector2(-200.0, 200.0), false)
	assert_signal_emit_count(c, "fired", 1)
	assert_almost_eq(c.aim_angle, 45.0, 0.01)


## A shot that lands on block `index` of the rival's tower.
func _hit(g: SiegeGame, index: int) -> SiegeShot:
	var s: SiegeShot = g.plan_shot(SiegeGame.PLAYER, 45.0, 0.5)
	s.hit = SiegeShot.Hit.BLOCK
	s.index = index
	s.end = g.towers[SiegeGame.RIVAL].block_rect(index).get_center()
	return s


func test_the_cause_is_a_slide_when_the_shove_is_enough() -> void:
	bal.base_push = 5.0
	var v: BattleView = _view()
	var o: SiegeGame.Outcome = v.game.resolve_shot(_hit(v.game, 1))
	assert_false(o.topples.is_empty())
	assert_true(o.slid)
	v.canvas.impact(o.shot, o, Rect2(o.shot.end, Vector2.ONE), Color.WHITE, func() -> void: pass)
	assert_true(_says(v.canvas, Str.CAUSE_SLID))


func test_the_cause_is_a_break_when_only_the_break_drops_it() -> void:
	bal.base_push = 0.0
	bal.base_damage = 99.0
	var v: BattleView = _view()
	var t: SiegeTower = v.game.towers[SiegeGame.RIVAL]
	# Block 1 holds up a load that hangs too far out for block 0.
	var half: float = t.blocks[0].def.width * 0.5
	t.blocks[1].x = t.blocks[0].x - half * 0.7
	for k: int in range(2, t.blocks.size()):
		t.blocks[k].x = t.blocks[1].x - t.blocks[1].def.width * 0.4
	t.blocks[1].def = t.blocks[1].def.duplicate()
	t.blocks[1].def.weight = 50.0
	assert_eq(t.unstable_support(), -2, "stands before the hit")
	var o: SiegeGame.Outcome = v.game.resolve_shot(_hit(v.game, 1))
	assert_true(o.broke)
	assert_false(o.topples.is_empty())
	assert_false(o.slid)
	v.canvas.impact(o.shot, o, Rect2(o.shot.end, Vector2.ONE), Color.WHITE, func() -> void: pass)
	assert_true(_says(v.canvas, Str.CAUSE_BROKE))


func _says(c: BattleCanvas, text: String) -> bool:
	for p: Dictionary in c._pops:
		if str(p["text"]) == text:
			return true
	return false
