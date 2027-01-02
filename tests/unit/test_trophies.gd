extends GutTest

const SaveScript: GDScript = preload("res://kit/save.gd")
const PER: int = 10

var bal: SiegeBalance
var _before: Dictionary


func before_each() -> void:
	bal = load("res://data/balance.tres")
	_before = Save.data.duplicate(true)
	Save.data = SaveScript.migrate({})


func after_each() -> void:
	Save.data = _before
	Save.flush()


func _stars(levels: int, each: int) -> Dictionary:
	var out: Dictionary = {}
	for i: int in levels:
		out[str(i)] = each
	return out


## A save of someone who has done everything, from before trophies existed.
func _finished() -> Dictionary:
	var gear: Dictionary = {}
	for id: String in Armory.items():
		gear[id] = Armory.MAX_LEVEL
	return {"version": 5, "stars": _stars(100, 3), "gear": gear, "tanks": range(TankKind.COUNT),
			"daily_streak": 9, "daily_won": 20000, "run_best": 15, "chests": ["0:0"], "task_paid": ["a", "b"]}


func test_there_are_eight_crowns_eight_banners_and_twenty_feats() -> void:
	assert_eq(Trophies.CROWNS.size(), 8)
	assert_eq(Trophies.BANNERS.size(), 8)
	assert_eq(Trophies.FEATS.size(), 20)


func test_every_entry_has_a_source_a_name_and_its_own_words() -> void:
	var main: Node = load("res://main.gd").new()
	autofree(main)
	var known: Dictionary = Trophies.facts(Save.data, PER)
	var names: Dictionary = {}
	var hows: Dictionary = {}
	var sources: Dictionary = {}
	for e: Dictionary in Trophies.all():
		assert_true(known.has(e["fact"]), "%s is measured" % e["key"])
		assert_gt(int(e["goal"]), 0)
		names[Str.TROPHY_NAMES[e["key"]]] = true
		var how: String = main.call("_trophy_how", e)
		assert_false(how.contains("{") or how.contains("%"), how)
		if e["kind"] == "feat":
			hows[how] = true
		else:
			sources["%s %d" % [e["fact"], e["goal"]]] = true
			assert_has(["captains", "streak", "run"], e["fact"])
			if e["fact"] == "captains":
				assert_lte(int(e["goal"]), bal.levels.size() / PER)
	assert_eq(names.size(), 36)
	assert_eq(hows.size(), 20)
	assert_eq(sources.size(), 16, "no two looks share a source")


func test_play_itself_reaches_everything() -> void:
	# Only the calls battles and menus make, nothing set by hand.
	for i: int in bal.levels.size():
		Save.set_stars(i, 3)
	Save.open_chests(0, 30)
	for day: int in range(100, 110):
		Save.finish_daily(day, true, 3, 0, [])
		Save.add_task_gains(day, _all_tasks(), true, true)
	Save.start_run(1)
	for i: int in 12:
		Save.win_run_round()
	Save.end_run()
	Save.add_gold(1000000)
	for id: String in Armory.items():
		while Save.upgrade(id):
			pass
	for t: int in TankKind.COUNT:
		Save.buy_tank(t, 9)
	var v: BattleView = BattleView.new()
	v.size = Vector2(1600, 900)
	v.setup(bal, Trophies.UNTOUCHED_FROM)
	add_child_autofree(v)
	v.game.state = SiegeGame.State.WON
	v.call("_pay")
	assert_eq(Save.claim_trophies(PER).size(), 36)


func _all_tasks() -> Dictionary:
	var out: Dictionary = {}
	for id: String in SiegeDaily.TASKS:
		out[id] = SiegeDaily.TASKS[id]
	return out


func test_old_saves_get_what_they_earned() -> void:
	assert_eq(Save.claim_trophies(PER), [] as Array[String], "a new save has nothing")
	Save.data = SaveScript.migrate({"version": 5, "stars": _stars(35, 2), "run_best": 5, "daily_streak": 3, "daily_won": 20000})
	var mid: Array[String] = Save.claim_trophies(PER)
	for key: String in ["crown:leaf", "crown:spike", "crown:flame", "banner:chevron", "banner:swords", "feat:ten_keeps", "feat:march", "feat:two_days"]:
		assert_has(mid, key)
	for key: String in ["crown:jewel", "banner:cross", "feat:halfway", "feat:polish", "feat:star_keeper"]:
		assert_does_not_have(mid, key)
	assert_eq(Save.claim_trophies(PER), [] as Array[String], "granted once")
	Save.data = SaveScript.migrate(_finished())
	var late: Array[String] = Save.claim_trophies(PER)
	assert_eq(late.size(), 34, "all but the two that old saves never counted")
	assert_does_not_have(late, "feat:tasks")
	assert_does_not_have(late, "feat:untouched")


func test_a_lost_streak_keeps_its_trophy() -> void:
	for day: int in range(100, 103):
		Save.finish_daily(day, true, 3, 0, [])
	Save.finish_daily(110, true, 3, 0, [])
	assert_eq(Save.daily_streak(110), 1)
	assert_has(Save.claim_trophies(PER), "crown:flame")


func test_the_first_minutes_give_one_and_the_first_hour_several() -> void:
	for i: int in 4:
		Save.set_stars(i, 3)
	assert_eq(Save.claim_trophies(PER), ["feat:first_win"] as Array[String])
	for i: int in 12:
		Save.set_stars(i, 3 if i < 6 else 2)
	Save.open_chests(0, Save.chapter_stars(0, PER))
	var feats: int = 0
	for key: String in Save.claim_trophies(PER):
		feats += int(key.begins_with("feat:"))
	assert_gte(feats, 4)


func test_only_owned_looks_can_be_worn() -> void:
	Save.wear("crown", "sun")
	assert_eq(Save.worn("crown"), "")
	Save.data["crown"] = "sun"
	assert_eq(Save.worn("crown"), "")
	Save.data["trophies"] = ["crown:sun"]
	assert_eq(Save.worn("crown"), "sun")
	Save.wear("crown", "")
	assert_eq(Save.worn("crown"), "")
	assert_eq(SaveScript.migrate({"trophies": 4, "crown": 7, "streak_best": "x"})["crown"], "")


func test_looks_never_change_a_battle() -> void:
	var ends: Array = []
	for dressed: bool in [false, true]:
		if dressed:
			Save.data["trophies"] = ["crown:sun", "banner:cross"]
			Save.wear("crown", "sun")
			Save.wear("banner", "cross")
		seed(7)
		var v: BattleView = BattleView.new()
		v.size = Vector2(1600, 900)
		v.setup(bal, 12)
		add_child_autofree(v)
		assert_eq(v.canvas.crown_style, "sun" if dressed else "")
		v.game.rng.seed = 7
		for i: int in 12:
			if v.game.state != SiegeGame.State.PLAYING:
				break
			v.game.fire(44.0 + i, 0.6 + 0.01 * i)
		ends.append(_state(v.game))
	assert_eq(ends[0], ends[1])


func _state(g: SiegeGame) -> Array:
	var out: Array = [g.state, g.turns, g.wind]
	for t: SiegeTower in g.towers:
		for b: SiegeTower.Block in t.blocks:
			out.append([b.x, b.hp])
	return out


func test_trophy_screen_wears_a_crown_and_back_goes_home() -> void:
	Save.data = SaveScript.migrate({"version": 5, "stars": _stars(35, 2)})
	var main: Node = load("res://main.tscn").instantiate()
	add_child_autofree(main)
	await wait_process_frames(2)
	assert_eq(main.call("overlay_kind"), "trophies", "one summary card")
	main.call("show_trophies")
	await wait_process_frames(2)
	var tiles: Array = main.find_children("*", "Button", true, false).filter(func(b: Button) -> bool: return b.has_meta("how"))
	assert_eq(tiles.size(), 18)
	for b: Button in tiles:
		if str(b.get_meta("id")) == "leaf":
			b.pressed.emit()
		if str(b.get_meta("id")) == "sun":
			assert_true(b.disabled)
			assert_string_contains(b.accessibility_name, "Lord Redthorn")
	assert_eq(Save.worn("crown"), "leaf")
	main.call("go_back")
	assert_eq(main.call("screen"), "title")
	assert_eq(main.call("overlay_kind"), "", "the card shows once")
	await wait_process_frames(2)
