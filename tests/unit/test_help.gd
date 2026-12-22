extends GutTest

const SaveScript: GDScript = preload("res://kit/save.gd")

var _before: Dictionary


func before_each() -> void:
	_before = Save.data.duplicate(true)
	Save.data = SaveScript.defaults()
	Save.data["tutorial_done"] = true


func after_each() -> void:
	Save.data = _before
	Save.flush()


func _main_on(level: int, losses: int) -> Node:
	for i: int in level:
		Save.data["stars"][str(i)] = 1
	Save.data["losses"] = {str(level): losses}
	var main: Node = load("res://main.tscn").instantiate()
	add_child_autofree(main)
	main.call("start_game", level)
	return main


func _lose(main: Node) -> void:
	var view: BattleView = main.call("game")
	view.game.state = SiegeGame.State.LOST
	view.call("_pay")
	main.call("_on_finished", false, 0, "")


func _button(main: Node, starts: String) -> Button:
	for b: Node in main.find_children("*", "Button", true, false):
		if (b as Button).accessibility_name.begins_with(starts):
			return b
	return null


func test_help_waits_for_three_losses() -> void:
	assert_eq(SiegeHelp.offer(2, true), [])
	assert_eq(SiegeHelp.offer(3, true), [SiegeHelp.SIGHT, SiegeHelp.POWDER])
	assert_eq(SiegeHelp.offer(5, false), [SiegeHelp.SIGHT, SiegeHelp.STONE], "no powers in chapter 1")


func test_every_boost_lends_a_real_boon_and_has_words() -> void:
	for id: String in SiegeHelp.LENDS:
		assert_true(Str.HELP_NAMES.has(id) and Str.HELP_TEXT.has(id), id)
		for boon: String in SiegeHelp.boons(id):
			assert_true(SiegeRun.BOONS.has(boon), boon)


func test_losses_count_per_level_and_a_win_clears_them() -> void:
	Save.count_result(4, false)
	Save.count_result(4, false)
	Save.count_result(5, false)
	assert_eq(Save.losses(4), 2)
	Save.count_result(4, true)
	assert_eq(Save.losses(4), 0)
	assert_eq(Save.losses(5), 1)
	assert_eq(SaveScript.migrate({"losses": 3})["losses"], {})


func test_second_loss_shows_no_help() -> void:
	var main: Node = _main_on(12, 1)
	_lose(main)
	assert_eq(Save.losses(12), 2)
	assert_null(_button(main, Str.HELP_NAMES["sight"]))


func test_a_boost_lasts_one_try() -> void:
	var main: Node = _main_on(12, 2)
	var plain: float = (main.call("game") as BattleView).game.guide_mult()
	_lose(main)
	assert_not_null(_button(main, Str.HELP_NAMES["powder"]))
	_button(main, Str.HELP_NAMES["sight"]).pressed.emit()
	var view: BattleView = main.call("game")
	assert_almost_eq(view.game.guide_mult(), plain * 1.6, 0.001)
	assert_true(view.level_note().begins_with(Str.NOTE_HELP % Str.HELP_NAMES["sight"]))
	main.call("start_game", 12)
	assert_almost_eq((main.call("game") as BattleView).game.guide_mult(), plain, 0.001)


func test_powder_adds_a_charge_of_each_power_brought() -> void:
	var main: Node = _main_on(25, 3)
	var before: PackedInt32Array = (main.call("game") as BattleView).game.shots[0].duplicate()
	_lose(main)
	_button(main, Str.HELP_NAMES["powder"]).pressed.emit()
	var after: PackedInt32Array = (main.call("game") as BattleView).game.shots[0]
	for k: int in before.size():
		assert_eq(after[k], before[k] + (1 if before[k] > 0 else 0))
