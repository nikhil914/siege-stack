extends GutTest

const SaveScript: GDScript = preload("res://kit/save.gd")

var save: Node


func before_each() -> void:
	save = SaveScript.new()
	save.data = SaveScript.defaults()
	autofree(save)


func test_v1_save_with_wins_skips_tutorial() -> void:
	var d: Dictionary = SaveScript.migrate({"version": 1, "stars": {"0": 3, "1": 1}, "sound": false})
	assert_eq(d["version"], SaveScript.VERSION)
	assert_true(d["tutorial_done"])
	assert_eq(d["last_level"], 1)
	assert_false(d["sound"], "settings from 1.0 are kept")


func test_v1_save_without_wins_keeps_tutorial() -> void:
	var d: Dictionary = SaveScript.migrate({"stars": {}})
	assert_false(d["tutorial_done"])
	assert_eq(d["last_level"], 0)
	assert_true(d["haptics"])


func test_v2_save_is_left_alone() -> void:
	var d: Dictionary = SaveScript.migrate({"version": 2, "stars": {"0": 1}, "tutorial_done": false, "last_level": 4})
	assert_false(d["tutorial_done"])
	assert_eq(d["last_level"], 4)


func test_only_first_level_open_on_fresh_save() -> void:
	assert_true(save.is_unlocked(0))
	assert_false(save.is_unlocked(1))
	assert_false(save.has_progress())
	assert_eq(save.next_level(6), 0)


func test_next_level_is_first_open_unbeaten() -> void:
	save.data["stars"] = {"0": 3, "1": 2, "2": 1}
	assert_true(save.is_unlocked(3))
	assert_false(save.is_unlocked(4))
	assert_eq(save.next_level(6), 3)
	assert_eq(save.total_stars(), 6)
	assert_true(save.has_progress())


func test_next_level_falls_back_to_last_played_when_all_won() -> void:
	save.data["stars"] = {"0": 1, "1": 1}
	save.data["last_level"] = 0
	assert_eq(save.next_level(2), 0)
	save.data["last_level"] = 9
	assert_eq(save.next_level(2), 1, "clamped to the level count")


func test_save_from_1_1_carries_over_to_100_levels() -> void:
	# A 1.1 player who won all six old levels keeps their stars and can play level 7.
	var old: Dictionary = {"version": 2, "stars": {"0": 3, "1": 2, "2": 3, "3": 1, "4": 2, "5": 3}, "tutorial_done": true, "last_level": 5}
	save.data = SaveScript.migrate(old)
	assert_eq(save.total_stars(), 14)
	assert_true(save.is_unlocked(6))
	assert_false(save.is_unlocked(7))
	assert_eq(save.next_level(100), 6)


func test_stars_reach_the_last_level() -> void:
	var all: Dictionary = {}
	for i: int in 99:
		all[str(i)] = 1
	save.data["stars"] = all
	assert_true(save.is_unlocked(99))
	assert_eq(save.next_level(100), 99)
	save.set_stars(99, 3)
	assert_eq(save.stars(99), 3)
	assert_eq(save.total_stars(), 102)
