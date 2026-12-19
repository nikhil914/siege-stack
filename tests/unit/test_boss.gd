extends GutTest

var bal: SiegeBalance


func before_each() -> void:
	bal = load("res://data/balance.tres").duplicate(true)


func _game(boss: int, level: int = 19) -> SiegeGame:
	var g: SiegeGame = SiegeGame.new(bal, bal.levels[level])
	g.boss = boss
	g.start()
	return g


func test_only_chapter_bosses_have_a_twist() -> void:
	var per: int = bal.levels_per_chapter
	assert_eq(SiegeBoss.for_level(bal, per - 1), SiegeBoss.NONE, "the first boss teaches the basics")
	assert_eq(SiegeBoss.for_level(bal, 2 * per - 1), SiegeBoss.WALL)
	assert_eq(SiegeBoss.for_level(bal, 3 * per - 1), SiegeBoss.REBUILD)
	assert_eq(SiegeBoss.for_level(bal, 4 * per - 1), SiegeBoss.BARGE)
	assert_eq(SiegeBoss.for_level(bal, 2 * per - 2), SiegeBoss.NONE)


func test_shield_wall_stops_low_shots_until_broken() -> void:
	var g: SiegeGame = _game(SiegeBoss.WALL)
	var w: Rect2 = g.wall_rect()
	assert_true(w.has_area())
	# Fire flat and low at the wall until a shot ends on it.
	var hit: SiegeShot = null
	for a: int in range(0, 40):
		for p: int in range(20, 100, 4):
			var s: SiegeShot = g.plan_shot(SiegeGame.PLAYER, float(a), float(p) / 100.0)
			if s.hit == SiegeShot.Hit.WALL:
				hit = s
				break
		if hit != null:
			break
	assert_not_null(hit, "some low shot meets the wall")
	var o: SiegeGame.Outcome = g.resolve_shot(hit)
	assert_gt(o.wall, 0.0)
	assert_lt(g.wall_hp, SiegeBoss.WALL_HP)
	g.wall_hp = 0.0
	assert_false(g.wall_rect().has_area())


func test_rival_shots_pass_the_wall() -> void:
	var g: SiegeGame = _game(SiegeBoss.WALL)
	g.turn = SiegeGame.RIVAL
	for a: int in range(5, 80, 5):
		var s: SiegeShot = g.plan_shot(SiegeGame.RIVAL, float(a), 0.7)
		assert_ne(s.hit, SiegeShot.Hit.WALL)


func test_rebuilding_keep_adds_a_block_every_third_rival_turn() -> void:
	var g: SiegeGame = _game(SiegeBoss.REBUILD)
	var start: int = g.towers[SiegeGame.RIVAL].block_count()
	var gained: int = 0
	for i: int in SiegeBoss.REBUILD_EVERY:
		g.turn = SiegeGame.RIVAL
		g._end_turn()
		if g.rebuilt:
			gained += 1
	assert_eq(gained, 1)
	assert_eq(g.towers[SiegeGame.RIVAL].block_count(), mini(start + 1, SiegeBoss.REBUILD_CAP))


func test_barge_drifts_and_turns_back() -> void:
	var g: SiegeGame = _game(SiegeBoss.BARGE)
	var home: float = g.towers[SiegeGame.RIVAL].base_x
	var seen: Array[float] = []
	for i: int in 8:
		g.turn = SiegeGame.RIVAL
		g._end_turn()
		var off: float = g.towers[SiegeGame.RIVAL].base_x - home
		assert_lte(absf(off), SiegeBoss.BARGE_LIMIT + 0.001)
		seen.append(off)
	assert_gt(seen.max(), 0.0)
	assert_lt(seen.min(), seen.max(), "it turns back")


func test_no_twist_changes_nothing() -> void:
	var g: SiegeGame = _game(SiegeBoss.NONE)
	assert_false(g.wall_rect().has_area())
	var x: float = g.towers[SiegeGame.RIVAL].base_x
	for i: int in 4:
		g.turn = SiegeGame.RIVAL
		g._end_turn()
	assert_eq(g.towers[SiegeGame.RIVAL].base_x, x)
