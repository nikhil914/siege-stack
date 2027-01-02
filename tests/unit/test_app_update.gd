extends GutTest
## The in-app update rules and prompt, with a stand-in for the Android plugin.

const DAY: int = 24 * 60 * 60
const NEW_CODE: int = 20000

var _data: Dictionary
var play: FakePlay
var updater: PlayUpdater
var main: Control


class FakePlay:
	extends RefCounted

	signal checked(status: String, version_code: int, priority: int, flexible_ok: bool, immediate_ok: bool)
	signal progressed(status: String)

	var calls: Array[String] = []


	func check() -> void:
		calls.append("check")


	func start(immediate: bool) -> void:
		calls.append("immediate" if immediate else "flexible")


	func complete() -> void:
		calls.append("complete")


	func answer(status: String, version_code: int = NEW_CODE, priority: int = 0) -> void:
		checked.emit(status, version_code, priority, true, true)


func before_each() -> void:
	_data = Save.data
	Save.data = Save.defaults()
	main = load("res://main.tscn").instantiate()
	add_child_autofree(main)
	_restart_game()


func after_each() -> void:
	Save.data = _data
	Save.flush()


## A new run of the game keeps only the save.
func _restart_game() -> void:
	play = FakePlay.new()
	updater = PlayUpdater.new(play)
	main.call("use_updater", updater)


func _button(text: String) -> Button:
	for b: Node in main.find_children("*", "Button", true, false):
		if (b as Button).text == text and not b.is_queued_for_deletion() and not b.get_parent().is_queued_for_deletion():
			return b
	return null


func _prompted() -> bool:
	return main.call("overlay_kind") == "update"


func test_versions_compare_as_numbers() -> void:
	# 1.10.0 is 11000 and 1.9.2 is 10902.
	assert_true(PlayUpdater.may_offer(11000, 10902, 1000, 1000))
	assert_false(PlayUpdater.may_offer(10902, 11000, 1000, 1000))


func test_later_hides_a_version_for_three_days() -> void:
	var at: int = 100 * DAY
	assert_true(PlayUpdater.may_offer(NEW_CODE, 0, 0, at), "never put off")
	assert_false(PlayUpdater.may_offer(NEW_CODE, NEW_CODE, at, at))
	assert_false(PlayUpdater.may_offer(NEW_CODE, NEW_CODE, at, at + 3 * DAY - 1))
	assert_true(PlayUpdater.may_offer(NEW_CODE, NEW_CODE, at, at + 3 * DAY))
	assert_true(PlayUpdater.may_offer(NEW_CODE + 1, NEW_CODE, at, at), "a newer version asks at once")
	assert_true(PlayUpdater.may_offer(NEW_CODE, NEW_CODE, at, at - DAY), "clock set back")


func test_only_urgent_updates_are_immediate() -> void:
	assert_eq(PlayUpdater.kind_for(3, true, true), PlayUpdater.Kind.FLEXIBLE)
	assert_eq(PlayUpdater.kind_for(4, true, true), PlayUpdater.Kind.IMMEDIATE)
	assert_eq(PlayUpdater.kind_for(5, true, true), PlayUpdater.Kind.IMMEDIATE)
	assert_eq(PlayUpdater.kind_for(5, true, false), PlayUpdater.Kind.FLEXIBLE)
	assert_eq(PlayUpdater.kind_for(3, false, true), PlayUpdater.Kind.NONE)


func test_checks_at_start_and_on_return() -> void:
	assert_eq(play.calls, ["check"] as Array[String])
	main.notification(NOTIFICATION_APPLICATION_RESUMED)
	assert_eq(play.calls, ["check", "check"] as Array[String])


func test_no_store_or_no_update_shows_nothing() -> void:
	assert_false(_prompted())
	play.answer("none", 0)
	assert_false(_prompted())
	main.call("use_updater", AppUpdater.new())
	assert_false(_prompted())


func test_flexible_update_from_prompt_to_restart() -> void:
	play.answer("available")
	assert_true(_prompted())
	_button(Str.UPDATE).pressed.emit()
	assert_false(_prompted())
	assert_eq(play.calls[-1], "flexible")
	play.answer("available")
	assert_false(_prompted(), "coming back from the Play dialog does not ask again")
	play.progressed.emit("downloading")
	play.progressed.emit("downloaded")
	assert_true(_prompted())
	_button(Str.UPDATE_RESTART).pressed.emit()
	assert_eq(play.calls[-1], "complete")


func test_later_is_remembered_and_a_newer_version_asks_again() -> void:
	play.answer("available")
	_button(Str.LATER).pressed.emit()
	assert_false(_prompted())
	play.answer("available")
	assert_false(_prompted())
	_restart_game()
	play.answer("available")
	assert_false(_prompted(), "still hidden after a restart")
	play.answer("available", NEW_CODE + 1)
	assert_true(_prompted())


func test_back_and_the_play_dialog_cancel_count_as_later() -> void:
	play.answer("available")
	main.call("go_back")
	assert_false(_prompted())
	assert_eq(int(Save.get_value("update_later_code")), NEW_CODE)
	play.answer("available", NEW_CODE + 1)
	updater.update()
	play.progressed.emit("cancelled")
	assert_false(_prompted())
	assert_eq(int(Save.get_value("update_later_code")), NEW_CODE + 1)


func test_prompt_waits_for_the_title_screen() -> void:
	main.call("start_game", 0)
	play.answer("downloaded")
	assert_eq(main.call("overlay_kind"), "")
	main.call("show_settings")
	assert_false(_prompted())
	main.call("show_title")
	assert_true(_prompted())


func test_downloaded_update_put_off_asks_at_the_next_start() -> void:
	play.answer("downloaded")
	_button(Str.LATER).pressed.emit()
	play.answer("downloaded")
	assert_false(_prompted())
	_restart_game()
	play.answer("downloaded")
	assert_true(_prompted())


func test_failed_update_can_be_tried_again() -> void:
	play.answer("available")
	updater.update()
	play.progressed.emit("failed")
	assert_eq(updater.state, AppUpdater.State.FAILED)
	_button(Str.TRY_AGAIN).pressed.emit()
	assert_eq(play.calls[-1], "flexible")
	assert_eq(updater.state, AppUpdater.State.DOWNLOADING)


func test_urgent_update_has_no_later_and_resumes() -> void:
	play.answer("available", NEW_CODE, 5)
	assert_null(_button(Str.LATER))
	_button(Str.UPDATE).pressed.emit()
	assert_eq(play.calls[-1], "immediate")
	_restart_game()
	play.answer("in_progress", NEW_CODE)
	assert_eq(play.calls[-1], "immediate")


func test_a_running_download_is_not_turned_into_an_immediate_update() -> void:
	play.answer("in_progress")
	assert_eq(play.calls, ["check"] as Array[String])
	assert_eq(updater.state, AppUpdater.State.DOWNLOADING)
	assert_false(_prompted())
