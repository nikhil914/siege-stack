extends GutTest

const SaveScript: GDScript = preload("res://kit/save.gd")

## Level index, twist and powers for three days in December 2026.
const PINNED: Array = [[38, 6, [3, 6, 8]], [57, 0, [1, 3, 10]], [68, 5, [2, 5, 7]]]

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


func test_daily_siege_is_fixed_for_the_day_and_skips_bosses() -> void:
	for day: int in range(20000, 20200):
		var i: int = SiegeDaily.daily_index(day)
		assert_between(i, SiegeDaily.DAILY_FROM, SiegeDaily.DAILY_TO)
		assert_ne(i % 10, 9)
		assert_eq(SiegeDaily.daily_index(day), i)


func test_twists_never_repeat_two_days_running_and_all_come_each_week() -> void:
	for day: int in range(20000, 20700):
		assert_ne(SiegeDaily.twist(day), SiegeDaily.twist(day + 1), "day %d" % day)
	for week: int in range(2900, 2950):
		var seen: Dictionary = {}
		for d: int in SiegeDaily.TWISTS:
			seen[SiegeDaily.twist(week * SiegeDaily.TWISTS + d)] = true
		assert_eq(seen.size(), SiegeDaily.TWISTS)


func test_daily_battle_never_changes_once_it_is_out() -> void:
	# Players compare results, so a change here means two versions play different battles.
	var got: Array = []
	for day: int in [20809, 20810, 20811]:
		got.append([SiegeDaily.daily_index(day), SiegeDaily.twist(day), SiegeDaily.daily_powers(day)])
	assert_eq(got, PINNED)


func test_daily_level_is_a_copy_and_the_same_each_time() -> void:
	for day: int in range(20001, 20030):
		var lv: SiegeLevel = SiegeDaily.daily_level(bal, day)
		var from: SiegeLevel = bal.levels[SiegeDaily.daily_index(day)]
		assert_ne(lv, from)
		assert_eq(lv.seed, day)
		assert_eq(SiegeDaily.daily_level(bal, day).wind, lv.wind)
		assert_eq(SiegeDaily.daily_level(bal, day).rival_start, lv.rival_start)
	assert_eq(bal.levels[12].player_kinds, load("res://data/balance.tres").levels[12].player_kinds)


func test_twists_change_what_they_say() -> void:
	for day: int in range(20001, 20015):
		var lv: SiegeLevel = SiegeDaily.daily_level(bal, day)
		var powers: Array[int] = SiegeDaily.daily_powers(day)
		assert_eq(powers.size(), 0 if SiegeDaily.twist(day) == SiegeDaily.Twist.BARE else 3)
		match SiegeDaily.twist(day):
			SiegeDaily.Twist.IRON:
				assert_eq(lv.player_kinds, PackedInt32Array([2]))
				assert_eq(lv.rival_start[0], 2)
			SiegeDaily.Twist.TIMBER:
				assert_eq(lv.rival_kinds, PackedInt32Array([0, 3]))
			SiegeDaily.Twist.GALE:
				assert_gt(absf(lv.wind), 1.4)
			SiegeDaily.Twist.BARE:
				assert_eq(lv.rival_shots.size(), 0)
			SiegeDaily.Twist.LONG:
				assert_eq(lv.distance, SiegeDaily.LONG_DISTANCE)
			SiegeDaily.Twist.TALL:
				assert_eq(lv.player_start.size(), 6)
			SiegeDaily.Twist.CLOCK:
				assert_eq(lv.turn_limit, SiegeDaily.CLOCK_TURNS)


func test_every_twist_can_be_won() -> void:
	var bot: SiegeBot = SiegeBot.new(4.0, 0.05, 0.6)
	for day: int in range(20804, 20811):
		var wins: int = bot.run(bal, SiegeDaily.daily_level(bal, day), 12)["wins"]
		assert_gt(wins, 3, Str.TWIST_NAMES[SiegeDaily.twist(day)])


func test_streak_grows_on_back_to_back_days_and_resets_after_a_gap() -> void:
	assert_eq(SiegeDaily.streak_after(-1, 0, 100), 1)
	assert_eq(SiegeDaily.streak_after(99, 3, 100), 4)
	assert_eq(SiegeDaily.streak_after(97, 3, 100), 1)
	assert_eq(SiegeDaily.streak_now(99, 3, 100), 3, "holds through today")
	assert_eq(SiegeDaily.streak_now(97, 3, 100), 0)


func test_streak_forgives_one_missed_day_in_seven() -> void:
	assert_true(SiegeDaily.at_risk(98, 3, 100, -1))
	assert_eq(SiegeDaily.streak_now(98, 3, 100), 3, "still standing until the day ends")
	assert_eq(SiegeDaily.streak_after(98, 3, 100), 4)
	assert_eq(SiegeDaily.streak_after(98, 3, 100, 93), 1, "six days after the last one")
	assert_eq(SiegeDaily.streak_after(98, 3, 100, 92), 4, "seven days after")
	assert_eq(SiegeDaily.streak_after(97, 3, 100), 1, "two missed days are too many")
	assert_false(SiegeDaily.at_risk(-1, 0, 1, -1))


func test_save_spends_the_forgiven_day() -> void:
	save.finish_daily(100, true, 1, 0, [3])
	save.finish_daily(102, true, 1, 0, [3])
	assert_eq(save.daily_streak(102), 2)
	assert_eq(int(save.get_value("daily_forgiven")), 101)
	save.finish_daily(104, true, 1, 0, [3])
	assert_eq(save.daily_streak(104), 1, "only one in seven")


func test_daily_pay_climbs_with_streak_and_stars() -> void:
	assert_eq(SiegeDaily.daily_pay(1), 100)
	assert_eq(SiegeDaily.daily_pay(2), 125)
	assert_eq(SiegeDaily.daily_pay(5), 200)
	assert_eq(SiegeDaily.daily_pay(9), 200)
	assert_eq(SiegeDaily.daily_pay(1, 3), 160)


func test_daily_win_pays_once_a_day_and_keeps_the_first_card() -> void:
	assert_eq(save.finish_daily(100, false, 0, 4, [0, 1]), 0)
	assert_eq(save.finish_daily(100, true, 2, 1, [0, 1, 3]), 140)
	assert_eq(save.finish_daily(100, true, 3, 0, [3]), 0)
	var card: Dictionary = save.daily_card(100)
	assert_eq(card["tries"], 2)
	assert_eq(card["stars"], 2)
	assert_eq(card["marks"], [0, 1, 3])
	assert_eq(save.finish_daily(101, true, 1, 0, [3]), 145)
	assert_eq(save.gold(), 285)
	assert_eq(save.daily_streak(101), 2)
	assert_eq(int(save.daily_card(102)["tries"]), 0)


func test_share_text_tells_the_day_the_twist_and_the_shots() -> void:
	var day: int = SiegeDaily.day_number({"year": 2026, "month": 12, "day": 23})
	var text: String = SiegeDaily.share_text(day, {"tries": 2, "stars": 2, "lost": 1, "marks": [0.0, 1.0, 2.0, 3.0]})
	var lines: PackedStringArray = text.split("\n")
	assert_eq(lines[0], "Siege Stack daily, 23 Dec 2026")
	assert_eq(lines[1], "%s  ★★☆" % Str.TWIST_NAMES[SiegeDaily.twist(day)])
	assert_eq(lines[2], "⬜🟦🟧👑")
	assert_eq(lines[3], "4 shots, 1 block lost, try 2")


func test_game_marks_each_player_shot() -> void:
	var g: SiegeGame = SiegeGame.new(bal, bal.levels[0])
	g.start()
	g.fire(85.0, 0.0)
	assert_eq(g.marks, [SiegeGame.Mark.MISS])
	g.fire(45.0, 0.0)
	assert_eq(g.marks.size(), 1, "the rival's shots leave no mark")
	g.towers[SiegeGame.RIVAL].blocks[-1].hp = 0.01
	var s: SiegeShot = g.plan_shot(SiegeGame.PLAYER, 45.0, 0.5)
	s.hit = SiegeShot.Hit.BLOCK
	s.index = g.towers[SiegeGame.RIVAL].blocks.size() - 1
	s.end = g.towers[SiegeGame.RIVAL].block_rect(s.index).get_center()
	g.resolve_shot(s)
	assert_eq(g.marks[-1], SiegeGame.Mark.CROWN)


func test_daily_battle_is_the_same_whatever_the_player_owns() -> void:
	var view: BattleView = BattleView.new()
	add_child_autofree(view)
	var before: Dictionary = Save.data.duplicate(true)
	Save.data["gear"] = {"ball": 5, "keep": 5}
	Save.data["tanks"] = [TankKind.FIELD, TankKind.SIEGE]
	Save.data["tank"] = TankKind.SIEGE
	view.setup(bal, 20, false, SiegeDaily.daily_level(bal, SiegeDaily.today()))
	assert_eq(view.game.tank, TankKind.FIELD)
	assert_true(view.game.gear.is_empty())
	assert_eq(view.game.loadout, SiegeDaily.daily_powers(SiegeDaily.today()))
	Save.data = before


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
