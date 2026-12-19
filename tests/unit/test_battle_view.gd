extends GutTest

var bal: SiegeBalance
var view: BattleView


func before_each() -> void:
	bal = load("res://data/balance.tres").duplicate(true)
	view = BattleView.new()
	view.size = Vector2(1600, 900)
	view.setup(bal, 0)
	add_child_autofree(view)
	watch_signals(view)


func _crown_shot(target_side: int) -> SiegeShot:
	var g: SiegeGame = view.game
	var t: SiegeTower = g.towers[target_side]
	t.blocks[-1].hp = 0.01
	var s: SiegeShot = SiegeShot.new()
	s.shooter = g.other(target_side)
	s.hit = SiegeShot.Hit.BLOCK
	s.index = t.blocks.size() - 1
	s.end = t.block_rect(s.index).get_center()
	s.points = PackedVector2Array([g.towers[s.shooter].cannon_pos(), s.end])
	return s


func test_starts_aiming_on_player_turn() -> void:
	assert_eq(view.mode, BattleView.Mode.AIM)
	assert_eq(view.game.turn, SiegeGame.PLAYER)
	assert_eq(view.game.state, SiegeGame.State.PLAYING)
	assert_true(view.canvas.input_on)


func test_select_and_cancel_place() -> void:
	view.select_kind(0)
	assert_eq(view.mode, BattleView.Mode.PLACE)
	assert_eq(view.canvas.place_kind, 0)
	view.cancel_place()
	assert_eq(view.mode, BattleView.Mode.AIM)
	assert_eq(view.canvas.place_kind, -1)


func test_building_keeps_the_turn_for_a_shot() -> void:
	var t: SiegeTower = view.game.towers[SiegeGame.PLAYER]
	var before: int = t.block_count()
	view.select_kind(0)
	view.canvas.set_ghost(t.support_x())
	assert_true(view.confirm_place())
	assert_eq(t.block_count(), before + 1)
	assert_eq(view.game.turn, SiegeGame.PLAYER)
	await wait_until(func() -> bool: return view.mode == BattleView.Mode.AIM, 10.0)
	assert_eq(view.game.turn, SiegeGame.PLAYER)
	view.select_kind(0)
	assert_ne(view.mode, BattleView.Mode.PLACE, "one block a turn")
	assert_true(view.fire(45.0, 0.5))


func test_input_ignored_on_rival_turn() -> void:
	assert_true(view.fire(45.0, 0.5))
	assert_false(view.fire(45.0, 0.5))
	view.select_kind(0)
	assert_ne(view.mode, BattleView.Mode.PLACE)


func test_rival_takes_its_turn() -> void:
	view.fire(45.0, 0.5)
	await wait_until(func() -> bool: return view.mode == BattleView.Mode.AIM or view.game.state != SiegeGame.State.PLAYING, 15.0)
	if view.game.state == SiegeGame.State.PLAYING:
		assert_eq(view.game.turn, SiegeGame.PLAYER)
		assert_eq(view.game.turns, 1)


func test_finished_when_rival_crown_breaks() -> void:
	view.play_shot(_crown_shot(SiegeGame.RIVAL))
	await wait_for_signal(view.finished, 5.0)
	assert_signal_emit_count(view, "finished", 1)
	var args: Array = get_signal_parameters(view, "finished")
	assert_true(args[0])
	assert_gt(int(args[1]), 0)
	assert_eq(view.mode, BattleView.Mode.BUSY)


func test_finished_reports_loss() -> void:
	view.game.turn = SiegeGame.RIVAL
	view.play_shot(_crown_shot(SiegeGame.PLAYER))
	await wait_for_signal(view.finished, 5.0)
	assert_signal_emit_count(view, "finished", 1)
	var args: Array = get_signal_parameters(view, "finished")
	assert_false(args[0])
	assert_eq(int(args[1]), 0)
