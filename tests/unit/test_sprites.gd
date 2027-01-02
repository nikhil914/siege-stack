extends GutTest
## The painted tanks, shots and icons: every one is there, see-through at the edges, and shots
## point the way they fly.


func _check(tex: Texture2D, size: Vector2, id: String) -> void:
	assert_not_null(tex, id)
	assert_eq(tex.get_size(), size, id)
	var img: Image = tex.get_image()
	assert_true(img.has_mipmaps(), id + " has mipmaps")
	for x: int in img.get_width():
		assert_lt(img.get_pixel(x, 0).a + img.get_pixel(x, img.get_height() - 1).a, 0.02, id + " is not cut off")
	for y: int in img.get_height():
		assert_lt(img.get_pixel(0, y).a + img.get_pixel(img.get_width() - 1, y).a, 0.02, id + " is not cut off")


func test_every_tank_has_a_sprite() -> void:
	for t: int in TankKind.COUNT:
		_check(Sprites.tank(t), Sprites.TANK_SIZE, TankKind.IDS[t])


func test_every_shot_has_a_sprite() -> void:
	assert_eq(Sprites.SHOT_WIDTH.size(), ShotKind.COUNT)
	for k: int in ShotKind.COUNT:
		_check(Sprites.shot(k), Vector2(128, 128), Armory.SHOT_IDS[k])


func test_every_icon_is_there() -> void:
	_check(Sprites.item(Armory.CANNON), Vector2(128, 128), Armory.CANNON)
	for id: String in [Armory.KEEP, "chest_closed", "chest_open", "coin"]:
		_check(Sprites.icon(id), Vector2(128, 128), id)


func test_every_armory_item_has_a_picture() -> void:
	for id: String in Armory.items():
		assert_not_null(Sprites.item(id), id)


func test_pointed_shots_follow_their_path_and_round_ones_do_not() -> void:
	assert_almost_eq(Sprites.shot_angle(ShotKind.HOMING, 0.7, 3.0), 0.7, 0.001)
	assert_almost_eq(Sprites.shot_angle(ShotKind.BALL, 0.7, 3.0), 0.0, 0.001)
	assert_ne(Sprites.shot_angle(ShotKind.BOULDER, 0.7, 3.0), 0.0)
	assert_almost_eq(Sprites.shot_angle(ShotKind.BOULDER, 0.7, 0.0), 0.0, 0.001, "still on a button")
