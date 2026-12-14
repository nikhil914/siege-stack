extends GutTest

var bal: SiegeBalance
var view: BattleView


func before_each() -> void:
	bal = load("res://data/balance.tres").duplicate(true)
	view = BattleView.new()
	view.size = Vector2(1600, 900)
	view.setup(bal, 0, true)
	add_child_autofree(view)


func test_result_rows_on_clean_win() -> void:
	view.game.state = SiegeGame.State.WON
	var info: Dictionary = view.result_info()
	assert_eq(info["head"], Str.WIN_HEAD)
	assert_eq(info["tip"], "")
	assert_eq(info["rows"].size(), 3)
	for row: Array in info["rows"]:
		assert_true(row[1], str(row[0]))


func test_result_explains_loss() -> void:
	view.game.state = SiegeGame.State.LOST
	var info: Dictionary = view.result_info()
	assert_ne(info["head"], Str.WIN_HEAD)
	assert_ne(info["tip"], "")
	for row: Array in info["rows"]:
		assert_false(row[1])


func test_coach_follows_building() -> void:
	assert_eq(view.coach, BattleView.Coach.AIM)
	view.coach = BattleView.Coach.BUILD
	view.select_kind(0)
	assert_eq(view.coach, BattleView.Coach.PLACE)
	view.cancel_place()
	assert_eq(view.coach, BattleView.Coach.BUILD)


func test_no_coach_unless_asked() -> void:
	var other: BattleView = BattleView.new()
	other.setup(bal, 0)
	add_child_autofree(other)
	assert_eq(other.coach, BattleView.Coach.OFF)


func test_particles_are_capped() -> void:
	for i: int in 10:
		view.canvas.call("_burst", Vector2.ZERO, Color.WHITE, 20, 4.0)
	assert_lte(view.canvas.particle_count(), BattleCanvas.MAX_PARTS)
