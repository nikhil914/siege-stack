extends GutTest
## The perspective depth on blocks, keeps and shots: which faces show and how they are lit.


func _square(at: Vector2, side: float) -> PackedVector2Array:
	return PackedVector2Array([at, at + Vector2(side, 0.0), at + Vector2(side, side), at + Vector2(0.0, side)])


func _seen(faces: Array[Dictionary]) -> Array[int]:
	var out: Array[int] = []
	for i: int in faces.size():
		if faces[i]["seen"]:
			out.append(i)
	return out


func test_block_left_of_and_below_the_vanishing_point_shows_top_and_right() -> void:
	var faces: Array[Dictionary] = BlockArt.depth_faces(_square(Vector2(100, 500), 50.0), Vector2(800, 100))
	assert_eq(faces.size(), 4)
	# Edges run top, right, bottom, left.
	assert_eq(_seen(faces), [0, 1])
	assert_gt(float(faces[0]["shade"]), 0.9, "the top face is lit")
	assert_almost_eq(float(faces[1]["shade"]), 0.0, 0.01, "the side face is in shade")


func test_block_right_of_the_vanishing_point_shows_its_left_side() -> void:
	var faces: Array[Dictionary] = BlockArt.depth_faces(_square(Vector2(1500, 500), 50.0), Vector2(800, 100))
	assert_eq(_seen(faces), [0, 3])


func test_block_above_the_vanishing_point_shows_its_underside() -> void:
	var faces: Array[Dictionary] = BlockArt.depth_faces(_square(Vector2(100, 50), 50.0), Vector2(800, 400))
	assert_eq(_seen(faces), [1, 2])
	assert_lt(float(faces[2]["shade"]), -0.9)


func test_winding_does_not_change_the_faces() -> void:
	var cw: PackedVector2Array = _square(Vector2(100, 500), 50.0)
	var ccw: PackedVector2Array = cw.duplicate()
	ccw.reverse()
	assert_eq(_seen(BlockArt.depth_faces(cw, Vector2(800, 100))).size(), 2)
	assert_eq(_seen(BlockArt.depth_faces(ccw, Vector2(800, 100))).size(), 2)


func test_back_edge_moves_toward_the_vanishing_point() -> void:
	var vp: Vector2 = Vector2(800, 100)
	var faces: Array[Dictionary] = BlockArt.depth_faces(_square(Vector2(100, 500), 50.0), vp)
	var quad: PackedVector2Array = faces[0]["quad"]
	assert_almost_eq(quad[3], Vector2(100, 500).lerp(vp, BlockArt.DEPTH), Vector2(0.01, 0.01))


func test_degenerate_shapes_have_no_faces() -> void:
	assert_true(BlockArt.depth_faces(PackedVector2Array([Vector2.ZERO, Vector2.ONE]), Vector2(5, 5)).is_empty())


func test_battle_vanishing_point_sits_between_the_towers_above_them() -> void:
	var bal: SiegeBalance = load("res://data/balance.tres").duplicate(true)
	var view: BattleView = BattleView.new()
	view.size = Vector2(1600, 900)
	view.setup(bal, 0)
	add_child_autofree(view)
	await wait_process_frames(2)
	var canvas: BattleCanvas = view.canvas
	var vp: Vector2 = canvas._vp()
	assert_almost_eq(vp.x, canvas.size.x * 0.5, 30.0)
	for side: int in 2:
		var k: Rect2 = canvas._screen_rect(view.game.towers[side].keep_rect())
		assert_lt(vp.y, k.position.y, "the keep tops face the viewer")
