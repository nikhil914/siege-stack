extends GutTest


func _peak(wav: AudioStreamWAV) -> float:
	var peak: int = 0
	for i: int in range(0, wav.data.size(), 2):
		peak = maxi(peak, absi(wav.data.decode_s16(i)))
	return float(peak) / 30000.0


func _clipped(wav: AudioStreamWAV) -> float:
	var n: int = 0
	for i: int in range(0, wav.data.size(), 2):
		if absi(wav.data.decode_s16(i)) >= 30000:
			n += 1
	return float(n) / float(wav.data.size() / 2)


func test_struck_sounds_are_audible_and_clean() -> void:
	for key: String in Sfx.STRIKES:
		var st: Array = Sfx.STRIKES[key]
		var wav: AudioStreamWAV = Sfx.make_strike(st[0], st[1], st[2], st[3], st[4], st[5])
		assert_almost_eq(wav.get_length(), float(st[5]), 0.01, key)
		assert_between(_peak(wav), 0.2, 1.0, key + " peak")
		assert_lt(_clipped(wav), 0.01, key + " barely clips")


func test_struck_sounds_fade_out() -> void:
	var st: Array = Sfx.STRIKES["hit_iron"]
	var wav: AudioStreamWAV = Sfx.make_strike(st[0], st[1], st[2], st[3], st[4], st[5])
	var last: int = wav.data.size() - 2
	assert_lt(absi(wav.data.decode_s16(last)), 600)


func test_every_block_and_shot_has_a_sound() -> void:
	var bal: SiegeBalance = load("res://data/balance.tres")
	for k: int in bal.blocks.size():
		assert_true(Sfx.has_sound(Sfx.block_hit(k)), bal.blocks[k].title)
		assert_true(Sfx.has_sound(Sfx.block_break(k)), bal.blocks[k].title)
	assert_true(Sfx.has_sound(Sfx.block_hit(-1)))
	for k: int in ShotKind.COUNT:
		assert_true(Sfx.has_sound(Sfx.fire_sound(k)))
	for key: String in ["boom", "split", "crown_down", "hit_keep", "ground", "blip"]:
		assert_true(Sfx.has_sound(key), key)


func test_metal_rings_longer_than_wood() -> void:
	assert_gt(float(Sfx.STRIKES["hit_iron"][1]), float(Sfx.STRIKES["hit_wood"][1]))


func test_every_crew_member_has_a_voice() -> void:
	for id: String in Crew.PLAYER_IDS + Crew.RIVAL_IDS:
		assert_true(Crew.VOICES.has(id), id)
		assert_between(Crew.voice(id), 0.5, 1.6, id)
