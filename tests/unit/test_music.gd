extends GutTest

const SaveScript: GDScript = preload("res://kit/save.gd")

var _before: Dictionary


func before_each() -> void:
	_before = Save.data.duplicate(true)
	Save.data = SaveScript.defaults()
	Music.audible = true
	Music.scene = ""
	Music.play("calm")


func after_each() -> void:
	Save.data = _before
	Save.flush()
	Music.audible = false
	Music.refresh()


func _playing() -> bool:
	return Music.get("_calm").playing or Music.get("_battle").playing


func test_music_switch_only_stops_music() -> void:
	assert_true(Music.wanted())
	Save.data["sound"] = false
	Save.data["haptics"] = false
	Music.refresh()
	assert_true(Music.wanted(), "sound and vibration leave music alone")
	Save.data["sound"] = true
	Save.data["haptics"] = true
	Save.data["music"] = false
	Music.refresh()
	assert_false(_playing())
	# A win pattern from an earlier test may still be running.
	await wait_seconds(0.8)
	var sent: int = Sfx.touches_sent
	Sfx.touch("thud")
	assert_eq(Sfx.touches_sent, sent + 1, "vibration leaves with its own switch")
	Save.data["haptics"] = false
	await wait_seconds(0.1)
	Sfx.touch("heavy")
	Sfx.pattern("win")
	assert_eq(Sfx.touches_sent, sent + 1)


func test_music_stops_in_the_background() -> void:
	Music.notification(NOTIFICATION_APPLICATION_PAUSED)
	assert_false(Music.wanted())
	assert_false(_playing())
	Music.notification(NOTIFICATION_APPLICATION_RESUMED)
	assert_true(Music.wanted())


func test_battle_swaps_loops_and_sudden_death_adds_a_layer() -> void:
	Music.play("battle")
	assert_eq(Music.scene, "battle")
	Music.set_tense(true)
	var layers: AudioStreamSynchronized = Music.get("_layers")
	assert_eq(layers.get_sync_stream_volume(1), 0.0)
	Music.play("calm")
	assert_false(Music.is_tense())


func test_layers_keep_step_and_the_loops_loop() -> void:
	assert_almost_eq(Music.streams["battle"].get_length(), Music.streams["tension"].get_length(), 0.001)
	for s: AudioStreamOggVorbis in Music.streams.values():
		assert_true(s.loop)


func test_vibrations_keep_their_distance() -> void:
	await wait_seconds(0.2)
	var sent: int = Sfx.touches_sent
	Sfx.touch("tick")
	Sfx.touch("tick")
	Sfx.touch("thud")
	Sfx.touch("heavy")
	assert_eq(Sfx.touches_sent, sent + 1)
	await wait_seconds(0.25)
	assert_eq(Sfx.touches_sent, sent + 2, "only the strongest waits its turn")


func test_bigger_falls_sound_bigger() -> void:
	assert_gt(Sfx.fall(10.0).x, Sfx.fall(2.0).x)
	assert_lt(Sfx.fall(10.0).y, Sfx.fall(2.0).y)
