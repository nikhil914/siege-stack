extends GutTest

const SaveScript: GDScript = preload("res://kit/save.gd")

var bal: SiegeBalance
var save: Node


func before_each() -> void:
	bal = load("res://data/balance.tres").duplicate(true)
	save = SaveScript.new()
	save.data = SaveScript.defaults()
	autofree(save)


func _at(round_no: int, boons: Dictionary = {}) -> Dictionary:
	var run: Dictionary = SiegeRun.fresh(7)
	run["round"] = round_no
	run["boons"] = boons
	return run


func _game(boons: Dictionary = {}) -> SiegeGame:
	var g: SiegeGame = SiegeGame.new(bal, bal.levels[30])
	g.boons = boons
	g.start()
	g.wind = 1.0
	return g


func test_the_same_run_gives_the_same_battle() -> void:
	var a: SiegeLevel = SiegeRun.level(bal, _at(4))
	var b: SiegeLevel = SiegeRun.level(bal, _at(4))
	assert_eq(a.seed, b.seed)
	assert_eq(a.title, b.title)
	assert_ne(a.seed, SiegeRun.level(bal, _at(5)).seed)


func test_rounds_get_harder() -> void:
	for i: int in range(1, 40):
		var at: int = SiegeRun.level_index(_at(i), 100)
		assert_between(at, SiegeRun.OPENS_AT, 99)
		assert_gt(SiegeRun.might(_at(i + 1)), SiegeRun.might(_at(i)))
	var early: SiegeLevel = SiegeRun.level(bal, _at(1))
	var late: SiegeLevel = SiegeRun.level(bal, _at(25))
	assert_gt(late.rival_toughness, early.rival_toughness * 2.0)
	assert_lt(late.ai_aim_error, early.ai_aim_error)
	assert_gte(late.ai_aim_error, SiegeRun.AIM_FLOOR)


func test_the_campaign_levels_stay_as_they_were() -> void:
	var run: Dictionary = _at(20)
	var from: SiegeLevel = bal.levels[SiegeRun.level_index(run, 100)]
	var tough: float = from.rival_toughness
	SiegeRun.level(bal, run)
	assert_eq(from.rival_toughness, tough)


func test_every_fifth_round_is_a_boss() -> void:
	for n: int in range(1, 31):
		assert_eq(SiegeRun.boss(n) != SiegeBoss.NONE, n % 5 == 0, "round %d" % n)
	assert_eq(SiegeRun.boss(5), SiegeBoss.WALL)
	assert_eq(SiegeRun.boss(20), SiegeBoss.TWIN)
	assert_eq(SiegeRun.boss(30), SiegeBoss.WALL, "round again")


func test_offers_are_three_different_boons_with_room() -> void:
	for i: int in range(1, 30):
		var o: Array[String] = SiegeRun.offer(_at(i, {"ball": SiegeRun.MAX_STACK}))
		assert_eq(o.size(), 3)
		assert_false(o.has("ball"))
		assert_true(o[0] != o[1] and o[1] != o[2] and o[0] != o[2])
	var full: Dictionary = {}
	for id: String in SiegeRun.BOONS:
		full[id] = SiegeRun.MAX_STACK
	assert_eq(SiegeRun.offer(_at(31, full)).size(), 0)


func test_every_boon_has_a_name_and_a_text() -> void:
	for id: String in SiegeRun.BOONS:
		assert_true(Str.BOON_NAMES.has(id) and Str.BOON_TEXT.has(id), id)


func test_boons_do_what_they_say() -> void:
	var plain: SiegeGame = _game()
	assert_almost_eq(_game({"ball": 2}).shot_damage(0) / plain.shot_damage(0), 1.4, 0.001)
	assert_almost_eq(_game({"shove": 1}).shot_push(0) / plain.shot_push(0), 1.12, 0.001)
	assert_almost_eq(_game({"steady": 2}).shot_push(1) / plain.shot_push(1), 0.7, 0.001)
	assert_almost_eq(_game({"guide": 1}).guide_mult(), plain.guide_mult() * 1.3, 0.001)
	assert_almost_eq(_game({"calm": 1}).shot_wind(ShotKind.BALL, 0), 0.7, 0.001)
	assert_almost_eq(_game({"calm": 1}).shot_wind(ShotKind.BALL, 1), 1.0, 0.001)
	assert_eq(_game({"charge": 1}).charges(0, ShotKind.BOULDER), plain.charges(0, ShotKind.BOULDER) + 1)
	assert_eq(_game({"taller": 2}).towers[0].block_count(), plain.towers[0].block_count() + 2)
	assert_almost_eq(_game({"blocks": 1}).towers[0].blocks[0].hp, plain.towers[0].blocks[0].hp * 1.2, 0.001)
	assert_almost_eq(_game({"crown": 1}).towers[0].blocks[-1].hp, plain.towers[0].blocks[-1].hp + 2.0, 0.001)
	assert_almost_eq(_game({"sapper": 1}).towers[1].blocks[0].hp, plain.towers[1].blocks[0].hp * 0.88, 0.001)


func test_blocks_built_in_battle_get_the_boon_too() -> void:
	var g: SiegeGame = _game({"blocks": 1})
	var kind: int = g.kinds(0)[0]
	g.build(kind, g.towers[0].support_x())
	assert_almost_eq(g.towers[0].blocks[-2].hp, bal.blocks[kind].hp * 1.2, 0.001)


func test_rival_might_only_helps_the_rival() -> void:
	var plain: SiegeGame = _game()
	var g: SiegeGame = _game()
	g.rival_might = 1.5
	assert_almost_eq(g.shot_damage(1), plain.shot_damage(1) * 1.5, 0.001)
	assert_almost_eq(g.shot_damage(0), plain.shot_damage(0), 0.001)


func test_winning_moves_the_run_on_and_pays() -> void:
	save.start_run(99)
	assert_eq(save.win_run_round(), 25)
	var run: Dictionary = save.siege_run()
	assert_eq(run["round"], 2)
	assert_eq(save.run_best(), 1)
	assert_eq(save.gold(), 25)
	var id: String = run["offer"][0]
	save.take_boon("not-on-offer")
	assert_eq((save.siege_run()["offer"] as Array).size(), 3)
	save.take_boon(id)
	assert_eq(int(save.siege_run()["boons"][id]), 1)
	assert_eq((save.siege_run()["offer"] as Array).size(), 0)
	save.end_run()
	assert_true(save.siege_run().is_empty())
	assert_eq(save.run_best(), 1)


func test_only_a_better_run_is_a_record() -> void:
	save.data["run_best"] = 1
	save.start_run(99)
	save.win_run_round()
	assert_false(save.siege_run().has("record"))
	save.win_run_round()
	assert_true(save.siege_run()["record"])


func test_a_run_survives_the_save_file() -> void:
	save.start_run(4294967295)
	save.win_run_round()
	save.take_boon(save.siege_run()["offer"][1])
	save.win_run_round()
	var back: Dictionary = SaveScript.migrate(JSON.parse_string(JSON.stringify(save.data)))
	assert_eq(back["run"], save.siege_run())
	assert_eq(SiegeRun.level(bal, back["run"]).seed, SiegeRun.level(bal, save.siege_run()).seed)


func test_broken_runs_are_dropped() -> void:
	assert_eq(SaveScript.migrate({"run": "x"})["run"], {})
	assert_eq(SaveScript.migrate({"run": {"round": 3}})["run"], {})
	var odd: Dictionary = SaveScript.migrate({"run": {"seed": 1, "round": "z", "boons": {"ball": 99, "cheat": 1}, "offer": ["nope", "calm"]}})["run"]
	assert_eq(odd["round"], 1)
	assert_eq(odd["boons"], {"ball": SiegeRun.MAX_STACK})
	assert_eq(odd["offer"], ["calm"])


func test_losing_ends_the_run_and_pays_nothing() -> void:
	var before: Dictionary = Save.data.duplicate(true)
	Save.data = SaveScript.defaults()
	Save.start_run(5)
	var view: BattleView = BattleView.new()
	add_child_autofree(view)
	view.setup(bal, SiegeRun.level_index(Save.siege_run(), 100), false, null, Save.siege_run())
	assert_true(view.is_run)
	view.game.state = SiegeGame.State.LOST
	view.call("_check_end")
	assert_true(Save.siege_run().is_empty())
	assert_eq(view.paid, 0)
	assert_eq(Save.total_stars(), 0)
	Save.data = before
