extends GutTest

var bal: SiegeBalance


func before_each() -> void:
	bal = load("res://data/balance.tres").duplicate(true)


func _game(level: int = 0) -> SiegeGame:
	var g: SiegeGame = SiegeGame.new(bal, bal.levels[level])
	g.start()
	return g


func test_start_places_towers_apart() -> void:
	var g: SiegeGame = _game()
	assert_lt(g.towers[0].base_x, 0.0)
	assert_gt(g.towers[1].base_x, 0.0)
	assert_eq(g.turn, SiegeGame.PLAYER)


func test_planning_changes_nothing() -> void:
	var g: SiegeGame = _game()
	var before: float = g.towers[1].blocks[0].x
	g.plan_shot(0, 45.0, 0.6)
	assert_eq(g.towers[1].blocks[0].x, before)
	assert_eq(g.turn, SiegeGame.PLAYER)


func test_shot_flies_towards_rival() -> void:
	var g: SiegeGame = _game()
	var s: SiegeShot = g.plan_shot(0, 45.0, 0.3)
	assert_gt(s.points[-1].x, s.points[0].x)
	var r: SiegeShot = g.plan_shot(1, 45.0, 0.3)
	assert_lt(r.points[-1].x, r.points[0].x)


func test_heavier_tower_hits_harder() -> void:
	var g: SiegeGame = _game()
	var light: float = g.shot_damage(0)
	g.towers[0].insert_block(bal.blocks[2], g.towers[0].support_x())
	assert_gt(g.shot_damage(0), light)


func test_heavier_target_sways_more() -> void:
	var g: SiegeGame = _game()
	var before: float = absf(g.shot_push(0))
	g.towers[1].insert_block(bal.blocks[2], g.towers[1].support_x())
	assert_gt(absf(g.shot_push(0)), before)


func test_build_then_fire_in_one_turn() -> void:
	var g: SiegeGame = _game()
	var o: SiegeGame.Outcome = g.build(0, g.towers[0].support_x())
	assert_true(o.built)
	assert_eq(g.turn, SiegeGame.PLAYER, "building doesn't end the turn")
	assert_eq(g.turns, 0)
	assert_false(g.build(0, g.towers[0].support_x()).built, "one block a turn")
	g.fire(45.0, 0.5)
	assert_eq(g.turn, SiegeGame.RIVAL)
	assert_eq(g.turns, 1)
	assert_false(g.built)
	assert_true(g.build(0, g.towers[1].support_x()).built, "the rival may build on its turn")


func test_sudden_death_hits_harder_and_calms_the_wind() -> void:
	var g: SiegeGame = _game()
	var calm: float = g.shot_damage(0)
	assert_false(g.is_sudden())
	g.turns = bal.sudden_turn
	assert_true(g.is_sudden())
	assert_almost_eq(g.shot_damage(0), calm * bal.sudden_damage, 0.0001)
	g.level.wind = 2.0
	g.level.gust = 0.0
	g.turn = SiegeGame.RIVAL
	g.fire(45.0, 0.5)
	if g.state == SiegeGame.State.PLAYING:
		assert_almost_eq(g.wind, 2.0 * bal.sudden_wind, 0.0001)


func test_a_high_hit_shoves_further() -> void:
	var g: SiegeGame = _game()
	var t: SiegeTower = g.towers[1]
	var r: Rect2 = t.block_rect(0)
	assert_true(g.is_crit(t, 0, Vector2(r.position.x, r.end.y - 0.01)))
	assert_false(g.is_crit(t, 0, Vector2(r.position.x, r.position.y + 0.01)))
	var a: SiegeTower = t.duplicate_tower()
	var b: SiegeTower = t.duplicate_tower()
	var x0: float = a.blocks[0].x
	g.strike(0, a, 0, ShotKind.BALL, false)
	g.strike(0, b, 0, ShotKind.BALL, true)
	assert_almost_eq(absf(b.blocks[0].x - x0), absf(a.blocks[0].x - x0) * bal.crit_push, 0.0001)


func test_the_rival_builds_then_fires_in_one_turn() -> void:
	var g: SiegeGame = _game()
	g.fire(45.0, 0.5)
	if g.state != SiegeGame.State.PLAYING:
		return
	var ai: SiegeAI = SiegeAI.new(g)
	ai.build_bias = 1.0
	ai.target_height = 99
	var d: Dictionary = ai.decide()
	if d["action"] == "build":
		assert_true(g.build(int(d["kind"]), float(d["x"])).built)
		assert_eq(ai.decide()["action"], "fire")


func test_bad_build_keeps_turn() -> void:
	var g: SiegeGame = _game()
	var o: SiegeGame.Outcome = g.build(0, 50.0)
	assert_false(o.built)
	assert_eq(g.turn, SiegeGame.PLAYER)


func test_crown_destroyed_wins() -> void:
	var g: SiegeGame = _game()
	var t: SiegeTower = g.towers[1]
	t.blocks[-1].hp = 0.01
	var s: SiegeShot = SiegeShot.new()
	s.shooter = 0
	s.hit = SiegeShot.Hit.BLOCK
	s.index = t.blocks.size() - 1
	g.resolve_shot(s)
	assert_eq(g.state, SiegeGame.State.WON)
	assert_gt(g.stars(), 0)


func test_same_seed_same_wind() -> void:
	var a: SiegeGame = _game(2)
	var b: SiegeGame = _game(2)
	assert_eq(a.wind, b.wind)


func test_fortified_rival_starts_tougher() -> void:
	var lv: SiegeLevel = bal.levels[0].duplicate()
	lv.rival_toughness = 1.5
	var g: SiegeGame = SiegeGame.new(bal, lv)
	g.start()
	var b: SiegeTower.Block = g.towers[SiegeGame.RIVAL].blocks[0]
	assert_almost_eq(b.hp, b.def.hp * 1.5, 0.001)
	var crown: SiegeTower.Block = g.towers[SiegeGame.RIVAL].blocks[-1]
	assert_eq(crown.hp, crown.def.hp, "the crown is not fortified")
	var mine: SiegeTower.Block = g.towers[SiegeGame.PLAYER].blocks[0]
	assert_eq(mine.hp, mine.def.hp, "only the rival is fortified")
	var t: SiegeTower = g.towers[SiegeGame.RIVAL]
	var before: float = t.blocks[0].x
	t.push(0, 0.3)
	assert_almost_eq(t.blocks[0].x - before, 0.2, 0.001, "a fortified block slides less")
	assert_eq(t.duplicate_tower().blocks[0].armour, 1.5)


func test_turn_limit_ends_battle() -> void:
	var lv: SiegeLevel = bal.levels[0].duplicate()
	lv.turn_limit = 3
	var g: SiegeGame = SiegeGame.new(bal, lv)
	g.start()
	assert_eq(g.max_turns(), 3)
	for i: int in 3:
		g.fire(85.0, 0.0)
		if g.state == SiegeGame.State.PLAYING:
			g.fire(85.0, 0.0)
	assert_eq(g.state, SiegeGame.State.LOST)
	assert_eq(g.turns, 3)


func test_no_turn_limit_uses_balance() -> void:
	assert_eq(_game().max_turns(), bal.max_turns)
