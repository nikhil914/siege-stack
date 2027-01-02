extends GutTest

const SaveScript: GDScript = preload("res://kit/save.gd")
const L: int = SiegeGame.PLAYER
const R: int = SiegeGame.RIVAL

var bal: SiegeBalance
var _before: Dictionary


func before_each() -> void:
	bal = load("res://data/balance.tres")
	_before = Save.data.duplicate(true)
	Save.data = SaveScript.migrate({})


func after_each() -> void:
	Save.data = _before
	Save.flush()


func _duel(round_no: int, windy: bool = false) -> Dictionary:
	var d: Dictionary = SiegeDuel.fresh(false, windy, 3, 5)
	d["round"] = round_no
	return d


func _main() -> Node:
	var main: Node = load("res://main.tscn").instantiate()
	add_child_autofree(main)
	await wait_process_frames(2)
	return main


func test_the_same_moves_from_either_side_mirror_each_other() -> void:
	var a: SiegeGame = SiegeDuel.game(bal, _duel(1))
	var b: SiegeGame = SiegeDuel.game(bal, _duel(2))
	assert_eq(a.turn, L)
	assert_eq(b.turn, R)
	var hits: int = 0
	for move: Array in [[45.0, 0.62], [45.0, 0.6], [50.0, 0.66], [40.0, 0.62], [45.0, 0.64, ShotKind.BOULDER], [55.0, 0.66, ShotKind.FIREPOT], [45.0, 0.61], [48.0, 0.63]]:
		if a.state != SiegeGame.State.PLAYING:
			break
		assert_true(a.build(0, a.towers[a.turn].support_x() + 0.1).built)
		assert_true(b.build(0, b.towers[b.turn].support_x() - 0.1).built)
		var kind: int = move[2] if move.size() > 2 else ShotKind.BALL
		hits += a.fire(move[0], move[1], kind).hits
		b.fire(move[0], move[1], kind)
		for side: int in 2:
			var ta: SiegeTower = a.towers[side]
			var tb: SiegeTower = b.towers[1 - side]
			assert_eq(ta.blocks.size(), tb.blocks.size())
			for i: int in mini(ta.blocks.size(), tb.blocks.size()):
				assert_almost_eq(ta.blocks[i].x, -tb.blocks[i].x, 0.001)
				assert_almost_eq(ta.blocks[i].hp, tb.blocks[i].hp, 0.001)
	assert_gt(hits, 0, "the moves do something")


func test_both_sides_start_alike_and_share_the_wind() -> void:
	var g: SiegeGame = SiegeDuel.game(bal, _duel(1, true))
	assert_eq(g.towers[R].block_count(), g.towers[L].block_count() + SiegeDuel.SECOND_BLOCKS)
	assert_eq(Array(g.shots[L]), Array(g.shots[R]))
	assert_eq(Array(g.kinds(L)), Array(g.kinds(R)))
	var w: float = g.wind
	assert_ne(w, 0.0)
	g.fire(80.0, 0.0)
	assert_eq(g.wind, -w)
	assert_eq(g.turns, 0)
	g.fire(80.0, 0.0)
	assert_eq(g.turns, 1, "a turn is both sides' shots")


func test_running_out_of_turns_still_names_a_winner() -> void:
	var g: SiegeGame = SiegeDuel.game(bal, _duel(1))
	while g.state == SiegeGame.State.PLAYING:
		g.fire(80.0, 0.0)
	assert_eq(g.turns, g.max_turns())
	assert_eq(g.state, SiegeGame.State.LOST, "Red has the extra block")


func test_best_of_three_takes_two() -> void:
	var d: Dictionary = _duel(1)
	d = SiegeDuel.scored(d, L)
	assert_eq(SiegeDuel.winner(d), -1)
	assert_eq(SiegeDuel.first(d), R, "the other side opens")
	d = SiegeDuel.scored(d, R)
	d = SiegeDuel.scored(d, R)
	assert_eq(SiegeDuel.winner(d), R)
	assert_eq(SiegeDuel.winner(SiegeDuel.scored(SiegeDuel.fresh(true, true, 1, 1), L)), L)


func test_each_turn_waits_for_a_tap_and_red_aims_from_its_own_side() -> void:
	var v: BattleView = BattleView.new()
	v.size = Vector2(1600, 900)
	v.setup_duel(bal, _duel(1))
	add_child_autofree(v)
	assert_false(v.fire(45.0, 0.5), "not before the tap")
	v.take_over()
	assert_true(v.fire(85.0, 0.0))
	await wait_until(func() -> bool: return v.game.turn == R and v.get("_handover") != null, 8.0)
	assert_eq(v.me, R)
	assert_false(v.fire(45.0, 0.5))
	v.take_over()
	v.canvas.call("_press", Vector2(600.0, 300.0))
	v.canvas.call("_move", Vector2(800.0, 500.0))
	assert_almost_eq(v.canvas.aim_angle, 45.0, 0.5)
	v.canvas.call("_move", Vector2(600.0, 300.0))
	v.canvas.call("_release", Vector2(600.0, 300.0))
	v.select_kind(0)
	assert_true(v.confirm_place())
	assert_eq(v.game.towers[R].block_count(), SiegeDuel.START.size() + SiegeDuel.SECOND_BLOCKS + 1)


func test_a_duel_leaves_the_save_alone() -> void:
	Save.data["stars"] = {"0": 2}
	Save.data["last_level"] = 1
	var main: Node = await _main()
	var before: Dictionary = Save.data.duplicate(true)
	main.call("_start_duel", _duel(1))
	var v: BattleView = main.call("game")
	v.take_over()
	v.fire(45.0, 0.6)
	v.game.state = SiegeGame.State.WON
	v.call("_check_end")
	main.call("_on_finished", true, 3, "")
	assert_eq(main.call("overlay_kind"), "duel_results")
	await wait_process_frames(2)
	before["log"]["played"] = 0.0
	var after: Dictionary = Save.data.duplicate(true)
	after["log"]["played"] = 0.0
	assert_eq(after, before)


func test_back_pauses_a_duel_and_keeps_it() -> void:
	var main: Node = await _main()
	main.call("_start_duel", _duel(1))
	await wait_process_frames(2)
	var v: BattleView = main.call("game")
	main.call("go_back")
	assert_eq(main.call("overlay_kind"), "pause")
	await wait_process_frames(2)
	main.call("go_back")
	assert_eq(main.call("game"), v)
	main.call("_leave_game")
	assert_eq(main.call("screen"), "duel")
	await wait_process_frames(2)
	main.call("go_back")
	assert_eq(main.call("screen"), "title")
	await wait_process_frames(2)
