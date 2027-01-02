extends GutTest
## Cutouts and the gesture bar, and how the battle HUD and build bar fit round them.

const PAD: Vector4 = Vector4(24, 24, 24, 24)
## 48 dp in design units (1 dp is about 2.7).
const TOUCH: float = 129.6

var view: BattleView


func before_each() -> void:
	view = BattleView.new()
	view.size = Vector2(1920, 1080)
	view.setup(load("res://data/balance.tres").duplicate(true), 3)
	add_child_autofree(view)


func test_cutout_is_scaled_and_mirrored() -> void:
	var m: Vector4 = SafeArea.insets_for(Rect2i(120, 0, 3000, 1400), Vector2i(3120, 1440), Vector2(2340, 1080))
	assert_eq(m, Vector4(90, 0, 90, 30))


func test_cutout_on_the_other_side_gives_the_same_layout() -> void:
	var a: Vector4 = SafeArea.insets_for(Rect2i(120, 0, 3000, 1440), Vector2i(3120, 1440), Vector2(2340, 1080))
	var b: Vector4 = SafeArea.insets_for(Rect2i(0, 0, 3000, 1440), Vector2i(3120, 1440), Vector2(2340, 1080))
	assert_eq(a, b)


func test_nothing_reported_means_no_insets() -> void:
	assert_eq(SafeArea.insets_for(Rect2i(), Vector2i(1920, 1080), Vector2(1920, 1080)), Vector4.ZERO)
	assert_eq(SafeArea.insets_for(Rect2i(0, 0, 10, 10), Vector2i.ZERO, Vector2(1920, 1080)), Vector4.ZERO)
	assert_eq(SafeArea.insets(Vector2(1920, 1080)), Vector4.ZERO, "not a phone")


func test_odd_reports_cannot_squeeze_the_field_away() -> void:
	var m: Vector4 = SafeArea.insets_for(Rect2i(900, 500, 10, 10), Vector2i(1920, 1080), Vector2(1920, 1080))
	assert_lte(m.x, 1920.0 * SafeArea.MOST)
	assert_lte(m.w, 1080.0 * SafeArea.MOST)


func test_margins_keep_the_padding() -> void:
	assert_eq(SafeArea.margins_for(Vector4.ZERO, PAD), PAD)
	assert_eq(SafeArea.margins_for(Vector4(90, 0, 90, 30), PAD), Vector4(98, 24, 98, 38))


func test_field_makes_room_for_the_raised_bar() -> void:
	var was: Vector2 = Vector2(view.canvas.top_inset, view.canvas.bottom_inset)
	view.call("_fit_edges", Vector4(90, 40, 90, 60))
	assert_eq(view.canvas.top_inset, was.x + 24.0)
	assert_eq(view.canvas.bottom_inset, was.y + 44.0)


func test_sides_give_way_on_a_narrow_screen() -> void:
	view.call("_fit_edges", Vector4(90, 0, 90, 0))
	assert_eq((view.get("_bottom") as MarginContainer).get_theme_constant("margin_left"), Ui.S3)
	view.size.x = 2400.0
	view.call("_fit_edges", Vector4(90, 0, 90, 0))
	assert_eq((view.get("_bottom") as MarginContainer).get_theme_constant("margin_left"), 98)


func test_fullest_bar_fits_the_narrowest_screen() -> void:
	for kinds: int in [2, 3, 4]:
		for chips: int in [0, 4, 5]:
			var w: int = BattleView.kind_width(kinds, chips)
			assert_gte(w, 260, "room for the words")
			var used: int = kinds * w + (kinds + 1) * Ui.S2 + chips * BattleView.SHOT_W + maxi(chips - 1, 0) * Ui.S1
			assert_lte(used, BattleView.DESIGN_W - Ui.S3 * 2)


func test_battle_buttons_are_big_enough_to_touch() -> void:
	for b: Node in view.find_children("*", "Button", true, false):
		var least: Vector2 = (b as Button).get_combined_minimum_size()
		assert_gte(minf(least.x, least.y), TOUCH)


func test_turn_count_does_not_move_when_the_battle_ends() -> void:
	await wait_process_frames(2)
	var count: Label = view.get("_turn_count")
	var at: Vector2 = count.global_position
	view.game.state = SiegeGame.State.WON
	view.call("_refresh")
	await wait_process_frames(2)
	assert_eq(count.global_position.y, at.y)


func test_pressed_button_sinks_and_comes_back() -> void:
	var held: Control = (view.get("_kind_buttons")[0] as Button).get_child(0)
	var top: float = held.offset_top
	view.get("_kind_buttons")[0].button_down.emit()
	assert_eq(held.offset_top, top + Ui.PRESS)
	view.get("_kind_buttons")[0].button_up.emit()
	assert_eq(held.offset_top, top)
