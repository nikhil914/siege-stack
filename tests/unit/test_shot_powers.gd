extends GutTest

var bal: SiegeBalance


func before_each() -> void:
	bal = load("res://data/balance.tres").duplicate(true)


## Level 1 with the given charges for each side and a rival tower of three stone blocks.
func _game(mine: PackedInt32Array = PackedInt32Array(), theirs: PackedInt32Array = PackedInt32Array()) -> SiegeGame:
	var lv: SiegeLevel = bal.levels[0].duplicate()
	lv.player_shots = mine
	lv.rival_shots = theirs
	lv.rival_start = PackedInt32Array([1, 1, 1])
	lv.gust = 0.0
	lv.wind = 0.0
	var g: SiegeGame = SiegeGame.new(bal, lv)
	g.start()
	return g


func _all(n: int) -> PackedInt32Array:
	return PackedInt32Array([0, n, n, n, n])


## A shot that strikes block `index` of the rival tower.
func _strike(kind: int, index: int) -> SiegeShot:
	var s: SiegeShot = SiegeShot.new()
	s.shooter = SiegeGame.PLAYER
	s.kind = kind
	s.hit = SiegeShot.Hit.BLOCK
	s.index = index
	return s


func test_charges_follow_the_chapters() -> void:
	assert_true(ShotKind.charges_for(SiegeGame.PLAYER, 0).is_empty())
	assert_true(ShotKind.charges_for(SiegeGame.RIVAL, 1).is_empty())
	assert_eq(ShotKind.charges_for(SiegeGame.PLAYER, 1), PackedInt32Array([0, 1, 0, 0, 0]))
	assert_eq(ShotKind.charges_for(SiegeGame.PLAYER, 2), PackedInt32Array([0, 2, 1, 0, 0]))
	assert_eq(ShotKind.charges_for(SiegeGame.RIVAL, 2), PackedInt32Array([0, 1, 0, 0, 0]))
	assert_eq(ShotKind.charges_for(SiegeGame.PLAYER, 9), PackedInt32Array([0, 2, 2, 2, 2]))


func test_chapter_one_has_no_powers() -> void:
	for i: int in bal.levels_per_chapter:
		assert_true(bal.levels[i].player_shots.is_empty(), "level %d" % (i + 1))
		assert_true(bal.levels[i].rival_shots.is_empty(), "level %d" % (i + 1))
	assert_false(bal.levels[bal.levels_per_chapter].player_shots.is_empty())


func test_power_without_charge_flies_as_ball() -> void:
	var g: SiegeGame = _game()
	assert_false(g.can_use(SiegeGame.PLAYER, ShotKind.BOULDER))
	var s: SiegeShot = g.plan_shot(SiegeGame.PLAYER, 45.0, 0.6, -1, ShotKind.BOULDER)
	assert_eq(s.kind, ShotKind.BALL)


func test_firing_a_power_spends_a_charge() -> void:
	var g: SiegeGame = _game(PackedInt32Array([0, 1, 0, 0, 0]))
	assert_eq(g.charges(SiegeGame.PLAYER, ShotKind.BOULDER), 1)
	assert_eq(g.charges(SiegeGame.PLAYER, ShotKind.BALL), -1)
	var o: SiegeGame.Outcome = g.fire(45.0, 0.6, ShotKind.BOULDER)
	assert_eq(o.kind, ShotKind.BOULDER)
	assert_eq(g.charges(SiegeGame.PLAYER, ShotKind.BOULDER), 0)
	assert_false(g.can_use(SiegeGame.PLAYER, ShotKind.BOULDER))


func test_charges_refill_every_battle() -> void:
	var g: SiegeGame = _game(_all(1))
	g.fire(45.0, 0.6, ShotKind.KITE)
	g.start()
	assert_eq(g.charges(SiegeGame.PLAYER, ShotKind.KITE), 1)


func test_boulder_shoves_harder_and_falls_shorter() -> void:
	var g: SiegeGame = _game(_all(1))
	assert_almost_eq(g.shot_push(0, ShotKind.BOULDER), g.shot_push(0) * 1.8, 0.0001)
	var ball: SiegeShot = g.plan_shot(0, 45.0, 0.3)
	var rock: SiegeShot = g.plan_shot(0, 45.0, 0.3, -1, ShotKind.BOULDER)
	assert_lt(rock.end.x, ball.end.x)


func test_firepot_cracks_the_neighbours() -> void:
	var g: SiegeGame = _game(_all(1))
	var t: SiegeTower = g.towers[SiegeGame.RIVAL]
	var full: float = t.blocks[0].hp
	var o: SiegeGame.Outcome = g.resolve_shot(_strike(ShotKind.FIREPOT, 1))
	var dmg: float = o.damage
	assert_almost_eq(t.blocks[1].hp, full - dmg, 0.0001)
	assert_almost_eq(t.blocks[0].hp, full - dmg * ShotKind.BLAST, 0.0001)
	assert_almost_eq(t.blocks[2].hp, full - dmg * ShotKind.BLAST, 0.0001)


func test_ball_leaves_the_neighbours_alone() -> void:
	var g: SiegeGame = _game()
	var t: SiegeTower = g.towers[SiegeGame.RIVAL]
	var full: float = t.blocks[0].hp
	g.resolve_shot(_strike(ShotKind.BALL, 1))
	assert_eq(t.blocks[0].hp, full)
	assert_eq(t.blocks[2].hp, full)


func test_kite_rides_the_wind() -> void:
	var g: SiegeGame = _game(_all(1))
	g.wind = 1.0
	var ball: SiegeShot = g.plan_shot(0, 60.0, 0.3)
	var kite: SiegeShot = g.plan_shot(0, 60.0, 0.3, -1, ShotKind.KITE)
	assert_gt(kite.end.x, ball.end.x)


func test_splitter_splits_at_the_top() -> void:
	var g: SiegeGame = _game(_all(1))
	var s: SiegeShot = g.plan_shot(0, 50.0, 0.7, -1, ShotKind.SPLITTER)
	assert_eq(s.pieces.size(), ShotKind.PIECES)
	var lead: SiegeShot = s.pieces[ShotKind.PIECES / 2]
	assert_eq(s.hit, lead.hit)
	assert_eq(s.end, lead.end)
	# The middle piece flies on exactly as a Ball would.
	var ball: SiegeShot = g.plan_shot(0, 50.0, 0.7)
	assert_almost_eq(lead.end.x, ball.end.x, 0.001)
	assert_eq(s.strikes().size(), ShotKind.PIECES)


func test_splitter_pieces_each_strike() -> void:
	var g: SiegeGame = _game(_all(1))
	var s: SiegeShot = _strike(ShotKind.SPLITTER, 0)
	for i: int in ShotKind.PIECES:
		s.pieces.append(_strike(ShotKind.SPLITTER, i))
	var o: SiegeGame.Outcome = g.resolve_shot(s)
	assert_eq(o.hits, 3)
	assert_almost_eq(o.damage, g.shot_damage(0, ShotKind.SPLITTER) * 3.0, 0.0001)


func test_rival_without_powers_fires_the_ball() -> void:
	var g: SiegeGame = _game(_all(2))
	var ai: SiegeAI = SiegeAI.new(g)
	assert_eq(ai.pick_shot(SiegeGame.RIVAL), ShotKind.BALL)


func test_ai_uses_a_power_when_it_has_one() -> void:
	var g: SiegeGame = _game(_all(2), _all(2))
	g.level.distance = 20.0
	var ai: SiegeAI = SiegeAI.new(g)
	assert_eq(ai.pick_shot(SiegeGame.RIVAL), ShotKind.SPLITTER)
