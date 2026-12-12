extends GutTest

var bal: SiegeBalance


func before_each() -> void:
	bal = load("res://data/balance.tres").duplicate(true)


func _tower(kinds: Array) -> SiegeTower:
	var t: SiegeTower = SiegeTower.new(bal, 0.0, -1)
	t.setup(PackedInt32Array(kinds))
	return t


func test_setup_puts_crown_on_top() -> void:
	var t: SiegeTower = _tower([0, 1])
	assert_eq(t.blocks.size(), 3)
	assert_true(t.has_crown())
	assert_eq(t.block_count(), 2)
	assert_almost_eq(t.top_y(), bal.keep_height + 0.55 * 2 + bal.crown.height, 0.001)


func test_centred_stack_is_stable() -> void:
	var t: SiegeTower = _tower([0, 1, 2])
	assert_eq(t.unstable_support(), -2)
	assert_almost_eq(t.lean_ratio(), 0.0, 0.001)


func test_insert_goes_under_crown_and_moves_it() -> void:
	var t: SiegeTower = _tower([0])
	t.insert_block(bal.blocks[1], 0.4)
	assert_eq(t.blocks[1].def, bal.blocks[1])
	assert_eq(t.blocks[2].def, bal.crown)
	assert_almost_eq(t.blocks[2].x, 0.4, 0.001)


func test_can_place_rejects_overhang_that_tips() -> void:
	var t: SiegeTower = _tower([2])
	var r: Vector2 = t.place_range(bal.blocks[0])
	assert_true(t.can_place(bal.blocks[0], 0.0))
	assert_false(t.can_place(bal.blocks[0], r.y + 0.5))


func test_push_far_enough_topples_section() -> void:
	var t: SiegeTower = _tower([0, 0, 0])
	t.push(1, 1.2)
	var fell: Array[SiegeTower.Topple] = t.settle()
	assert_eq(fell.size(), 1)
	assert_true(fell[0].had_crown)
	assert_eq(fell[0].dir, 1.0)
	assert_false(t.has_crown())
	assert_eq(t.blocks.size(), 1)


func test_small_push_holds() -> void:
	var t: SiegeTower = _tower([0, 0, 0])
	t.push(1, 0.3)
	assert_eq(t.settle().size(), 0)
	assert_true(t.has_crown())


func test_breaking_block_drops_stack() -> void:
	var t: SiegeTower = _tower([0, 1])
	var y: float = t.top_y()
	assert_true(t.damage(0, 99.0))
	assert_almost_eq(t.top_y(), y - 0.55, 0.001)
	assert_true(t.has_crown())
