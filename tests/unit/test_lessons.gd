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


func _view(level: int, coach: bool = false) -> BattleView:
	var v: BattleView = BattleView.new()
	v.setup(bal, level, coach)
	add_child_autofree(v)
	return v


func test_each_lesson_shows_once_and_goes_with_the_next_shot() -> void:
	for id: String in Lessons.ALL:
		Save.data["lessons"] = []
		var v: BattleView = _view(Lessons.LOAN_LEVEL if id == Lessons.LOAN else 1)
		if id != Lessons.LOAN:
			v.call("_teach", id)
		v.call("_refresh")
		assert_eq(v.lesson, id)
		assert_eq(v.get("_coach_label").text, Str.LESSONS[id])
		v.fire(45.0, 0.3)
		assert_eq(v.lesson, "", id)
		assert_true(Save.lesson_seen(id), id)


func test_wind_lesson_waits_for_wind_and_shows_once() -> void:
	var v: BattleView = _view(3)
	assert_eq(v.lesson, Lessons.WIND, "Windy Ridge")
	Save.learn(Lessons.WIND)
	assert_eq(_view(3).lesson, "")
	assert_eq(_view(0).lesson, "")


func test_lean_lesson_when_the_rival_first_hangs_over() -> void:
	var v: BattleView = _view(2)
	var seen: Callable = Save.lesson_seen
	v.game.wind = 0.0
	assert_eq(Lessons.due(2, v.game, seen), "")
	var t: SiegeTower = v.game.towers[SiegeGame.RIVAL]
	var b: SiegeTower.Block = t.blocks[t.blocks.size() - 1]
	b.x += bal.blocks[0].width * 0.35
	assert_gt(t.lean_ratio(), Lessons.LEANING)
	assert_eq(Lessons.due(2, v.game, seen), Lessons.LEAN)
	assert_eq(Lessons.due(0, v.game, seen), "", "level 1 is for aiming")
	Save.learn(Lessons.LEAN)
	assert_eq(Lessons.due(2, v.game, seen), "")


func test_weight_lesson_follows_the_first_block() -> void:
	Save.data["tutorial_done"] = false
	var v: BattleView = _view(0, true)
	v.coach = BattleView.Coach.PLACE
	v.select_kind(0)
	v.confirm_place()
	assert_eq(v.lesson, Lessons.WEIGHT)
	assert_true(v.get("_you_weight").text.contains(">"))


func test_boulder_is_lent_on_level_five_only_until_it_is_earned() -> void:
	var v: BattleView = _view(Lessons.LOAN_LEVEL)
	assert_eq(v.game.charges(SiegeGame.PLAYER, ShotKind.BOULDER), 1)
	assert_true(v.get("_shots").visible)
	v.select_shot(ShotKind.BOULDER)
	assert_eq(v.shot_kind, ShotKind.BOULDER)
	assert_eq(_view(3).game.loan, ShotKind.BALL)
	Save.data["stars"][str(bal.levels_per_chapter - 1)] = 1
	assert_eq(_view(Lessons.LOAN_LEVEL).game.loan, ShotKind.BALL)
	assert_eq(ShotKind.unlock_chapter(ShotKind.BOULDER, SiegeGame.PLAYER), 1, "no early unlock")


func test_players_with_progress_see_no_lessons_and_replay_brings_them_back() -> void:
	var d: Dictionary = SaveScript.migrate({"version": 5, "stars": {"0": 2}, "tutorial_done": true})
	assert_eq(d["lessons"], Lessons.ALL)
	assert_eq(SaveScript.migrate({"version": 5})["lessons"], [])
	Save.data["lessons"] = Lessons.ALL.duplicate()
	Save.reset_tutorial()
	assert_false(Save.lesson_seen(Lessons.WIND))
	assert_false(Save.tutorial_done())


func test_prompts_are_eight_words_at_most() -> void:
	for id: String in Lessons.ALL:
		assert_lte((Str.LESSONS[id] as String).split(" ").size(), 8, id)


func test_play_log_keeps_firsts_and_losses() -> void:
	var log: Dictionary = PlayLog.fresh()
	log["played"] = 65.0
	assert_true(PlayLog.first(log, PlayLog.SHOT))
	log["played"] = 130.0
	assert_false(PlayLog.first(log, PlayLog.SHOT))
	PlayLog.result(log, 9, false)
	PlayLog.result(log, 1, false)
	PlayLog.result(log, 1, false)
	var text: String = PlayLog.text(log, "1")
	assert_string_contains(text, "1:05")
	assert_string_contains(text, "level 2 x2, level 10 x1")
	assert_eq(PlayLog.clean("junk"), PlayLog.fresh())
