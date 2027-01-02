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
	assert_eq(SiegeBoss.for_level(bal, per - 1), SiegeBoss.BANNER, "the first twist only helps")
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


func test_no_twist_comes_more_than_twice_after_chapter_one() -> void:
	assert_eq(SiegeBoss.BY_CHAPTER.size(), bal.chapters.size())
	var seen: Dictionary = {}
	for b: int in SiegeBoss.BY_CHAPTER.slice(1):
		assert_ne(b, SiegeBoss.NONE)
		seen[b] = int(seen.get(b, 0)) + 1
	for b: int in seen:
		assert_lte(seen[b], 2, Str.BOSS_NAMES[b])


func _shot_where(g: SiegeGame, ok: Callable) -> SiegeShot:
	for a: int in range(10, 75, 2):
		for p: int in range(20, 100, 2):
			var s: SiegeShot = g.plan_shot(SiegeGame.PLAYER, float(a), float(p) / 100.0)
			if ok.call(s):
				return s
	return null


func test_banner_lets_the_shot_through_and_stops_the_next_build() -> void:
	var g: SiegeGame = _game(SiegeBoss.BANNER)
	var s: SiegeShot = _shot_where(g, func(x: SiegeShot) -> bool: return x.banner and x.hit == SiegeShot.Hit.BLOCK)
	assert_not_null(s, "a shot can take the banner and still hit the tower")
	var o: SiegeGame.Outcome = g.resolve_shot(s)
	assert_true(o.banner)
	assert_gt(o.damage, 0.0)
	assert_false(g.banner_rect().has_area())
	assert_eq(g.turn, SiegeGame.RIVAL)
	var ai: SiegeAI = SiegeAI.new(g)
	ai.build_bias = 1.0
	ai.target_height = 99
	assert_eq(ai.decide()["action"], "fire")
	assert_false(g.build(0, g.towers[SiegeGame.RIVAL].support_x()).built)
	g._end_turn()
	g._end_turn()
	assert_eq(ai.decide()["action"], "build", "only the next turn")


func test_decoy_stops_shots_until_it_breaks_and_wins_nothing() -> void:
	var g: SiegeGame = _game(SiegeBoss.TWIN)
	var stopped: Callable = func(x: SiegeShot) -> bool: return x.hit == SiegeShot.Hit.WALL
	var guard: int = 0
	while g.wall_hp > 0.0 and guard < 10:
		guard += 1
		g.resolve_shot(_shot_where(g, stopped))
		assert_eq(g.state, SiegeGame.State.PLAYING)
		g._end_turn()
	assert_eq(g.wall_hp, 0.0)
	assert_null(_shot_where(g, stopped))
	assert_true(g.towers[SiegeGame.RIVAL].has_crown())


func test_swap_is_shown_a_turn_ahead_and_never_topples() -> void:
	var g: SiegeGame = _game(SiegeBoss.SWAP)
	var t: SiegeTower = g.towers[SiegeGame.RIVAL]
	var low: SiegeTower.Block = t.blocks[0]
	var high: SiegeTower.Block = t.blocks[1]
	for i: int in range(1, SiegeBoss.SWAP_EVERY + 1):
		assert_eq(g.swap_due(), i == SiegeBoss.SWAP_EVERY, "before rival turn %d" % i)
		g.turn = SiegeGame.RIVAL
		g._end_turn()
	assert_true(g.swapped)
	assert_eq(t.blocks[0], high)
	assert_eq(t.blocks[1], low)
	assert_eq(t.unstable_support(), -2)


func test_every_boss_has_a_captain_a_note_and_an_icon() -> void:
	var per: int = bal.levels_per_chapter
	assert_eq(LevelMap.BOSS_ICONS.size(), Str.BOSS_NAMES.size())
	for c: int in bal.chapters.size():
		var who: Dictionary = Captains.of_level((c + 1) * per - 1, per)
		for line: String in [who["hello"], who["bye"]]:
			assert_lte(line.split(" ").size(), 6, line)
		assert_not_null(Crew.texture(who["art"]))
		var v: BattleView = BattleView.new()
		v.setup(bal, (c + 1) * per - 1)
		add_child_autofree(v)
		assert_string_contains(v.level_note(), "Boss:")
		assert_true(v.get("_captain_card").visible)
	assert_eq(Captains.of_level(3, per), {})


func test_a_run_meets_every_twist() -> void:
	var seen: Array[int] = []
	for n: int in range(1, 6):
		seen.append(SiegeRun.boss(n * SiegeRun.BOSS_EVERY))
	assert_eq(seen, SiegeBoss.RUN_ORDER)
