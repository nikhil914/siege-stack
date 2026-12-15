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


func test_plain_level_has_no_note() -> void:
	assert_eq(view.level_note(), "")


func test_note_explains_level_twists() -> void:
	var lv: SiegeLevel = bal.levels[0].duplicate()
	lv.rival_toughness = 1.3
	lv.turn_limit = 18
	lv.ai_focus = SiegeAI.Focus.CROWN
	lv.new_kind = 3
	lv.player_kinds = PackedInt32Array([0, 3])
	bal.levels.append(lv)
	var other: BattleView = BattleView.new()
	other.size = Vector2(1600, 900)
	other.setup(bal, bal.levels.size() - 1)
	add_child_autofree(other)
	var note: String = other.level_note()
	assert_string_contains(note, Str.NOTE_NEW_KIND[3])
	assert_string_contains(note, Str.NOTE_FORTIFIED % 30)
	assert_string_contains(note, Str.NOTE_TURN_LIMIT % 18)
	assert_string_contains(note, Str.NOTE_FOCUS_CROWN)
	assert_string_contains(note, "Wood and Beam")
	assert_eq(other.game.max_turns(), 18)


func test_every_level_opens() -> void:
	for i: int in [9, 10, 40, 55, 75, 99]:
		var v: BattleView = BattleView.new()
		v.size = Vector2(1920, 1080)
		v.setup(bal, i)
		add_child_autofree(v)
		assert_lte(v.game.kinds(SiegeGame.PLAYER).size(), 4)
		assert_ne(v.level_title(), "")
