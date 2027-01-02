extends GutTest

var _saved: Dictionary
var map: LevelMap
var names: PackedStringArray = PackedStringArray()
var chapters: PackedStringArray = PackedStringArray(["A", "B", "C"])


func before_each() -> void:
	_saved = Save.data.duplicate(true)
	Save.data = Save.defaults()
	Save.data["stars"] = {}
	for i: int in 12:
		Save.data["stars"][str(i)] = 1
	names.clear()
	for i: int in 25:
		names.append("L%d" % i)
	map = LevelMap.new()
	map.size = Vector2(1920, 1080)
	map.setup(names, 12, chapters, 10)
	add_child_autofree(map)


func after_each() -> void:
	Save.data = _saved


func test_opens_on_the_chapter_of_the_next_level() -> void:
	assert_eq(map.chapter_count(), 3)
	assert_eq(map.page, 1)
	assert_eq(Array(map.page_levels()), range(10, 20))


func test_last_chapter_may_be_short() -> void:
	map.show_chapter(2)
	assert_eq(map.page_levels().size(), 5)
	assert_eq(map.chapter_range(2), Vector2i(20, 25))


func test_turning_pages_stays_in_range() -> void:
	map.turn_page(1)
	assert_eq(map.page, 2)
	map.turn_page(1)
	assert_eq(map.page, 2)
	map.turn_page(-5)
	assert_eq(map.page, 0)


func test_chapter_stars() -> void:
	assert_eq(map.chapter_stars(0), 10)
	assert_eq(map.chapter_stars(1), 2)


func test_road_fits_the_screen() -> void:
	map.show_chapter(1)
	var pts: PackedVector2Array = map.node_points()
	assert_eq(pts.size(), 10)
	for p: Vector2 in pts:
		assert_between(p.x, float(LevelMap.NODE) * 0.5, map.size.x - float(LevelMap.NODE) * 0.5)
		assert_between(p.y, 200.0, map.size.y * 0.75)
	for i: int in range(1, pts.size()):
		assert_gt(pts[i].distance_to(pts[i - 1]), float(LevelMap.NODE), "nodes %d and %d do not overlap" % [i - 1, i])


func test_single_page_without_chapters() -> void:
	var flat: LevelMap = LevelMap.new()
	flat.size = Vector2(1920, 1080)
	flat.setup(PackedStringArray(["a", "b", "c", "d", "e", "f"]), 0)
	add_child_autofree(flat)
	assert_eq(flat.chapter_count(), 1)
	assert_eq(flat.page_levels().size(), 6)


func test_chests_on_the_bar_match_the_stars() -> void:
	var bar: LevelMap.StarBar = map.get("_bar")
	for n: int in [0, 9, 10, 19, 20, 29, 30]:
		bar.stars = n
		for i: int in SiegeDaily.CHEST_STARS.size():
			assert_eq(bar.is_open(i), SiegeDaily.chests_earned(n).has(i), "%d stars, chest %d" % [n, i])


func test_boss_and_new_levels_say_so() -> void:
	map.bosses = {19: SiegeBoss.WALL}
	map.news = {10: "Boulder", 12: "Firepot"}
	map.show_chapter(1)
	var b: Array[Button] = map.get("_buttons")
	assert_eq(b[9].custom_minimum_size.x, float(LevelMap.BOSS_NODE))
	assert_string_contains(b[9].accessibility_name, Str.BOSS_NAMES[SiegeBoss.WALL])
	assert_string_contains(b[9].accessibility_name, "Locked")
	assert_string_contains(b[2].accessibility_name, "Firepot")
	assert_false(b[0].accessibility_name.contains("Boulder"), "won already")


func test_a_won_level_opens_its_card_and_the_next_one_starts() -> void:
	var main: Node = load("res://main.tscn").instantiate()
	add_child_autofree(main)
	await wait_process_frames(2)
	main.call("show_levels")
	await wait_process_frames(2)
	main.call("pick_level", 3)
	assert_eq(main.call("overlay_kind"), "level")
	assert_eq(main.call("screen"), "levels")
	await wait_process_frames(2)
	main.call("go_back")
	assert_eq(main.call("screen"), "levels")
	main.call("pick_level", 12)
	assert_eq(main.call("screen"), "game")
	await wait_process_frames(2)
