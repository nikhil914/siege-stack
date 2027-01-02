extends GutTest
## Meshes behind the blocks, crowns and keeps: one draw each, shared while the look stays the same,
## and true to the material's hue on every face.


func test_same_block_shares_one_mesh() -> void:
	var s: Vector2 = Vector2(140, 44)
	var vp: Vector2 = Vector2(400, -200)
	var a: ArrayMesh = BlockArt.block_mesh(s, Color.BROWN, BlockArt.Pattern.GRAIN, vp)
	assert_same(a, BlockArt.block_mesh(s, Color.BROWN, BlockArt.Pattern.GRAIN, vp))
	assert_not_same(a, BlockArt.block_mesh(s, Color.BROWN, BlockArt.Pattern.BRICK, vp))


func test_every_pattern_is_a_single_surface() -> void:
	for pattern: int in BlockArt.Pattern.values():
		assert_eq(BlockArt.block_mesh(Vector2(90, 30), Color.GRAY, pattern, Vector2(300, -100)).get_surface_count(), 1)
		assert_eq(BlockArt.block_mesh(Vector2(2, 2), Color.GRAY, pattern).get_surface_count(), 1, "tiny blocks still draw")
	assert_eq(BlockArt.crown_mesh(Vector2(70, 50), Ui.GOLD).get_surface_count(), 1)


func test_cache_stays_bounded() -> void:
	for i: int in ShapeMesh.MAX_CACHED + 20:
		BlockArt.block_mesh(Vector2(20 + i, 20), Color.GRAY, BlockArt.Pattern.NONE)
	assert_lte(ShapeMesh.cached_count(), ShapeMesh.MAX_CACHED)


func test_faces_keep_the_materials_hue() -> void:
	var bal: SiegeBalance = load("res://data/balance.tres")
	for def: BlockDef in bal.blocks:
		for shade: float in [1.0, 0.0, -1.0]:
			for tone: Color in BlockArt.face_tones(def.colour, shade):
				assert_almost_eq(tone.h, def.colour.h, 0.01, def.title)
		for out: Vector2 in [Vector2.UP, Vector2.DOWN, Vector2.LEFT, Vector2.RIGHT]:
			assert_almost_eq(ShapeMesh.lit(def.colour, out).h, def.colour.h, 0.01, def.title)


func test_top_is_lighter_than_front_and_side_is_darker() -> void:
	var col: Color = Color("#5d6b7a")
	assert_gt(BlockArt.face_tones(col, 1.0)[0].get_luminance(), col.get_luminance())
	assert_lt(BlockArt.face_tones(col, 0.0)[0].get_luminance(), col.get_luminance())
	assert_lt(BlockArt.face_tones(col, -1.0)[0].get_luminance(), BlockArt.face_tones(col, 0.0)[0].get_luminance())


func test_field_pieces_are_drawable() -> void:
	assert_eq(BattleCanvas._cloud_mesh().get_surface_count(), 1)
	assert_eq(BattleCanvas._puff_mesh().get_surface_count(), 1)
	assert_eq(BattleCanvas._guide_mesh().get_surface_count(), 1)
	assert_eq(BattleCanvas._barrel_mesh(60.0, 16.0, 11.0, 10.0, 3.0).get_surface_count(), 1)
