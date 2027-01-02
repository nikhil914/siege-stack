extends GutTest

const SaveScript: GDScript = preload("res://kit/save.gd")

var bal: SiegeBalance
var _before: Dictionary


func before_each() -> void:
	bal = load("res://data/balance.tres")
	_before = Save.data.duplicate(true)
	Save.data = SaveScript.migrate({})
	Save.data["tutorial_done"] = true


func after_each() -> void:
	Save.data = _before
	Save.flush()


func _main_on(level: int) -> Node:
	var main: Node = load("res://main.tscn").instantiate()
	add_child_autofree(main)
	await wait_process_frames(2)
	main.call("start_game", level)
	return main


func test_goals_come_in_order() -> void:
	assert_eq(SiegeGoal.pick(true, 1, true, true), SiegeGoal.STAR)
	assert_eq(SiegeGoal.pick(false, 3, true, true), SiegeGoal.CHEST)
	assert_eq(SiegeGoal.pick(false, 4, true, true), SiegeGoal.UNLOCK)
	assert_eq(SiegeGoal.pick(false, 0, false, true), SiegeGoal.DAILY)
	assert_eq(SiegeGoal.pick(false, 0, false, false), SiegeGoal.NONE)


func test_stars_to_the_next_chest() -> void:
	assert_eq(SiegeGoal.chest_needs(0), 10)
	assert_eq(SiegeGoal.chest_needs(18), 2)
	assert_eq(SiegeGoal.chest_needs(30), 0)
	assert_eq(SiegeGoal.next_chest(18), 1)


func test_each_goal_has_its_line() -> void:
	var main: Node = await _main_on(12)
	var clean: Dictionary = {"rows": [["", true], ["", true], ["", true]]}
	var slow: Dictionary = {"rows": [["", true], ["", false], ["", true]]}
	var hurt: Dictionary = {"rows": [["", true], ["", true], ["", false]]}
	assert_string_contains(main.call("next_goal", slow), str(bal.levels[12].par_turns))
	assert_eq(main.call("next_goal", hurt), Str.GOAL_STAR[2])
	for i: int in range(10, 14):
		Save.data["stars"][str(i)] = 3 if i < 13 else 0
	assert_string_contains(main.call("next_goal", hurt), "1 more star")
	assert_string_contains(main.call("next_goal", clean), "1 more star")
	Save.data["stars"]["13"] = 1
	assert_string_contains(main.call("next_goal", clean), Str.SHOTS[2])
	Save.data["stars"]["19"] = 1
	assert_eq(main.call("next_goal", clean), Str.GOAL_DAILY)


func test_closeness_only_when_close() -> void:
	var v: BattleView = BattleView.new()
	v.setup(bal, 0)
	add_child_autofree(v)
	v.game.state = SiegeGame.State.LOST
	assert_eq(v.result_info()["close"], "", "untouched rival")
	var t: SiegeTower = v.game.towers[SiegeGame.RIVAL]
	t.blocks[-1].hp = 0.1
	assert_eq(v.result_info()["close"], Str.CLOSE_CROWN_ONE)
	t.blocks[-1].hp = t.blocks[-1].full_hp()
	t.push(t.blocks.size() - 1, t.blocks[-2].def.width * 0.41)
	assert_string_contains(v.result_info()["close"], "82%")
	v.game.state = SiegeGame.State.WON
	assert_eq(v.result_info()["close"], "")


func test_result_is_held_back_and_a_tap_skips_to_it_once() -> void:
	var v: BattleView = BattleView.new()
	v.setup(bal, 0)
	add_child_autofree(v)
	watch_signals(v)
	v.game.state = SiegeGame.State.WON
	v.call("_check_end")
	await wait_seconds(0.2)
	assert_signal_emit_count(v, "finished", 0)
	var tap: InputEventMouseButton = InputEventMouseButton.new()
	tap.button_index = MOUSE_BUTTON_LEFT
	tap.pressed = true
	v._input(tap)
	assert_signal_emit_count(v, "finished", 1)
	await wait_seconds(BattleView.END_HOLD)
	assert_signal_emit_count(v, "finished", 1)


func test_count_up_ends_right_and_in_time() -> void:
	assert_lte(Shell.STAR_START + Shell.STAR_GAP * 3.0 + Shell.GOLD_COUNT, 1.5)
	Save.data["reduce_motion"] = false
	var main: Node = await _main_on(1)
	var v: BattleView = main.call("game")
	v.game.state = SiegeGame.State.WON
	v.call("_pay")
	main.call("_on_finished", true, 3, "")
	await wait_seconds(0.05)
	var row: StarRow = main.find_children("*", "Control", true, false).filter(func(c: Node) -> bool: return c is StarRow)[0]
	assert_eq(row.filled, 0)
	var tap: InputEventMouseButton = InputEventMouseButton.new()
	tap.button_index = MOUSE_BUTTON_LEFT
	tap.pressed = true
	(main.get("_overlay") as Control).gui_input.emit(tap)
	assert_eq(row.filled, 3)
	var gold: Array = main.find_children("*", "Label", true, false).filter(func(l: Node) -> bool: return (l as Label).text == Str.GOLD_EARNED % v.paid)
	assert_eq(gold.size(), 1)
