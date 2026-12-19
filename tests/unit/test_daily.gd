extends GutTest

const SaveScript: GDScript = preload("res://kit/save.gd")

var bal: SiegeBalance
var save: Node


func before_each() -> void:
	bal = load("res://data/balance.tres").duplicate(true)
	save = SaveScript.new()
	save.data = SaveScript.defaults()
	autofree(save)


func test_day_numbers_count_days() -> void:
	var a: int = SiegeDaily.day_number({"year": 2026, "month": 12, "day": 31})
	var b: int = SiegeDaily.day_number({"year": 2027, "month": 1, "day": 1})
	assert_eq(b - a, 1)


func test_daily_level_is_from_recent_levels_and_fixed_for_the_day() -> void:
	for day: int in range(20000, 20030):
		var i: int = SiegeDaily.daily_index(day, 40)
		assert_between(i, 25, 40)
		assert_eq(SiegeDaily.daily_index(day, 40), i)
	assert_eq(SiegeDaily.daily_index(20000, 0), 0)
	var first: int = save.daily_index(20000, 40)
	assert_eq(save.daily_index(20000, 80), first, "picked once a day")


func test_daily_level_is_a_copy_with_its_own_wind() -> void:
	var lv: SiegeLevel = SiegeDaily.daily_level(bal, 20001, 12)
	assert_ne(lv, bal.levels[12])
	assert_eq(lv.rival_start, bal.levels[12].rival_start)
	assert_eq(lv.seed, 20001)
	assert_eq(SiegeDaily.daily_level(bal, 20001, 12).wind, lv.wind)


func test_streak_grows_on_back_to_back_days_and_resets_after_a_gap() -> void:
	assert_eq(SiegeDaily.streak_after(-1, 0, 100), 1)
	assert_eq(SiegeDaily.streak_after(99, 3, 100), 4)
	assert_eq(SiegeDaily.streak_after(97, 3, 100), 1)
	assert_eq(SiegeDaily.streak_now(99, 3, 100), 3, "holds through today")
	assert_eq(SiegeDaily.streak_now(97, 3, 100), 0)


func test_daily_pay_climbs_to_200() -> void:
	assert_eq(SiegeDaily.daily_pay(1), 100)
	assert_eq(SiegeDaily.daily_pay(2), 125)
	assert_eq(SiegeDaily.daily_pay(5), 200)
	assert_eq(SiegeDaily.daily_pay(9), 200)


func test_daily_win_pays_once_a_day() -> void:
	assert_eq(save.win_daily(100), 100)
	assert_eq(save.win_daily(100), 0)
	assert_eq(save.win_daily(101), 125)
	assert_eq(save.gold(), 225)
	assert_eq(save.daily_streak(101), 2)


func test_tasks_are_three_and_skip_what_the_player_lacks() -> void:
	var t: Array[String] = SiegeDaily.tasks_for(300, false, false)
	assert_eq(t.size(), 3)
	for day: int in range(300, 360):
		var ids: Array[String] = SiegeDaily.tasks_for(day, false, false)
		assert_false(ids.has("tank"))
		assert_false(ids.has("power"))
	assert_eq(SiegeDaily.tasks_for(300, true, true), SiegeDaily.tasks_for(300, true, true))


func test_tasks_pay_when_finished_and_only_once() -> void:
	var ids: Array[String] = save.tasks(400, true, true)
	var gains: Dictionary = {}
	for id: String in ids:
		gains[id] = 1
	save.add_task_gains(400, gains, true, true)
	var all: Dictionary = {}
	for id: String in ids:
		all[id] = 10
	var done: Array[String] = save.add_task_gains(400, all, true, true)
	var paid_now: int = save.gold()
	assert_gt(done.size(), 0)
	assert_eq(save.add_task_gains(400, all, true, true).size(), 0)
	assert_eq(save.gold(), paid_now)
	assert_eq(paid_now, SiegeDaily.TASK_PAY * 3)


func test_tasks_reset_on_a_new_day() -> void:
	var ids: Array[String] = save.tasks(500, true, true)
	save.add_task_gains(500, {ids[0]: 1}, true, true)
	save.tasks(501, true, true)
	assert_eq(save.task_progress(ids[0]), 0)


func test_battle_gains_count_what_happened() -> void:
	var g: SiegeGame = SiegeGame.new(bal, bal.levels[0])
	g.start()
	g.state = SiegeGame.State.WON
	g.crits_landed = 2
	g.blocks_built = 3
	g.turns = 1
	var gains: Dictionary = SiegeDaily.gains(g, true)
	assert_eq(gains["win"], 1)
	assert_eq(gains["crit"], 2)
	assert_eq(gains["build"], 3)
	assert_eq(gains["par"], 1)
	assert_eq(gains["daily"], 1)
	assert_eq(gains["tank"], 0)


func test_game_counts_builds_and_powers() -> void:
	var g: SiegeGame = SiegeGame.new(bal, bal.levels[40])
	g.chapter = bal.chapter_of(40)
	g.start()
	var def: BlockDef = bal.blocks[g.kinds(SiegeGame.PLAYER)[0]]
	g.build(g.kinds(SiegeGame.PLAYER)[0], g.towers[SiegeGame.PLAYER].support_x())
	assert_eq(g.blocks_built, 1, def.title)
	var kind: int = -1
	for k: int in range(1, ShotKind.COUNT):
		if g.charges(SiegeGame.PLAYER, k) > 0 and not ShotKind.is_kit(k):
			kind = k
			break
	if kind < 0:
		pass_test("no power on this level")
		return
	g.fire(45.0, 0.7, kind)
	assert_eq(g.powers_fired, 1)


func test_chapter_chests_open_at_10_20_30_stars() -> void:
	assert_eq(SiegeDaily.chests_earned(9), [])
	assert_eq(SiegeDaily.chests_earned(20), [0, 1])
	assert_eq(save.open_chests(2, 21), 350)
	assert_eq(save.open_chests(2, 21), 0, "each chest opens once")
	assert_eq(save.open_chests(2, 30), 300)
	assert_true(save.chest_open(2, 2))
	assert_false(save.chest_open(1, 0))


func test_old_saves_migrate_to_v5() -> void:
	var d: Dictionary = SaveScript.migrate({"version": 4, "gold": 5, "task_progress": "x", "daily_won": "y"})
	assert_eq(d["version"], 5)
	assert_eq(d["daily_won"], -1)
	assert_eq(d["task_progress"], {})
	assert_eq(d["chests"], [])
