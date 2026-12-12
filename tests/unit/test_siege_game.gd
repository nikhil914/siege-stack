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


func test_build_uses_turn() -> void:
	var g: SiegeGame = _game()
	var o: SiegeGame.Outcome = g.build(0, g.towers[0].support_x())
	assert_true(o.built)
	assert_eq(g.turn, SiegeGame.RIVAL)
	assert_eq(g.turns, 1)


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
