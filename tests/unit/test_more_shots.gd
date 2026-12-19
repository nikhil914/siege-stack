extends GutTest

var bal: SiegeBalance


func before_each() -> void:
	bal = load("res://data/balance.tres").duplicate(true)


func _game(level: int, loadout: Array[int] = []) -> SiegeGame:
	var g: SiegeGame = SiegeGame.new(bal, bal.levels[level])
	g.chapter = bal.chapter_of(level)
	g.loadout = loadout
	g.start()
	return g


func _level_in(chapter: int) -> int:
	return chapter * bal.levels_per_chapter + 3


func test_loadout_keeps_the_pick_and_fills_with_the_newest() -> void:
	assert_eq(ShotKind.loadout(0, []), [])
	assert_eq(ShotKind.loadout(1, []), [ShotKind.HOMING, ShotKind.BOULDER])
	assert_eq(ShotKind.loadout(6, []), [ShotKind.REPAIR, ShotKind.CHAIN, ShotKind.RAM_BOLT])
	assert_eq(ShotKind.loadout(6, [ShotKind.KITE]), [ShotKind.KITE, ShotKind.REPAIR, ShotKind.CHAIN])
	assert_eq(ShotKind.loadout(2, [ShotKind.REPAIR, ShotKind.BOULDER]), [ShotKind.BOULDER, ShotKind.DRILL, ShotKind.FIREPOT])


func test_the_rival_never_gets_the_new_shots() -> void:
	for k: int in range(ShotKind.PLAYER_ONLY, ShotKind.COUNT):
		assert_gt(ShotKind.unlock_chapter(k, SiegeGame.RIVAL), 100)
	assert_eq(ShotKind.unlock_chapter(ShotKind.BOULDER, SiegeGame.RIVAL), 2)


func test_a_battle_gives_charges_for_the_powers_brought_only() -> void:
	var lvl: int = _level_in(6)
	var g: SiegeGame = _game(lvl, [ShotKind.DRILL, ShotKind.REPAIR] as Array[int])
	assert_eq(g.charges(0, ShotKind.DRILL), 2)
	assert_eq(g.charges(0, ShotKind.REPAIR), 1)
	assert_eq(g.charges(0, ShotKind.BOULDER), 0)
	var plain: SiegeGame = _game(lvl)
	assert_eq(plain.charges(0, ShotKind.BOULDER), 2, "no loadout keeps the level's own charges")
	assert_eq(plain.charges(0, ShotKind.DRILL), 0)


func test_a_homing_missile_steers_toward_the_crown() -> void:
	var g: SiegeGame = _game(_level_in(1), [ShotKind.HOMING] as Array[int])
	g.wind = 0.0
	var crown_x: float = g.towers[1].cannon_pos().x
	var checked: int = 0
	for p: float in [0.3, 0.35, 0.4, 0.45]:
		var ball: SiegeShot = g.plan_shot(0, 50.0, p, -1, ShotKind.BALL)
		if ball.hit != SiegeShot.Hit.GROUND or ball.end.x > crown_x - 2.0:
			continue
		var homing: SiegeShot = g.plan_shot(0, 50.0, p, -1, ShotKind.HOMING)
		assert_gt(homing.end.x, ball.end.x, "a short shot is pulled on toward the rival")
		checked += 1
	assert_gt(checked, 0)


func test_an_airstrike_drops_straight_from_its_peak() -> void:
	var g: SiegeGame = _game(_level_in(3), [ShotKind.AIRSTRIKE] as Array[int])
	var s: SiegeShot = g.plan_shot(0, 60.0, 0.6, -1, ShotKind.AIRSTRIKE)
	var top: int = 0
	for i: int in s.points.size():
		if s.points[i].y > s.points[top].y:
			top = i
	for i: int in range(top + 2, s.points.size()):
		assert_almost_eq(s.points[i].x, s.points[top + 1].x, 0.0001)


func test_a_drill_strikes_twice() -> void:
	var g: SiegeGame = _game(_level_in(2), [ShotKind.DRILL] as Array[int])
	g.wind = 0.0
	var ai: SiegeAI = SiegeAI.new(g)
	var found: Dictionary = ai.aim_at(0, 0, ShotKind.BALL)
	assert_false(found.is_empty())
	var aim: Vector2 = found["aim"]
	var s: SiegeShot = g.plan_shot(0, aim.x, aim.y, -1, ShotKind.DRILL)
	if s.hit == SiegeShot.Hit.BLOCK:
		assert_eq(s.pieces.size(), 2)
		assert_eq(s.pieces[0].index, s.index)
		assert_ne(s.pieces[1].index, s.pieces[0].index)


func test_a_chain_shot_leaves_as_two_balls() -> void:
	var g: SiegeGame = _game(_level_in(5), [ShotKind.CHAIN] as Array[int])
	var s: SiegeShot = g.plan_shot(0, 40.0, 0.6, -1, ShotKind.CHAIN)
	assert_eq(s.pieces.size(), 2)
	assert_ne(s.pieces[0].velocity.angle(), s.pieces[1].velocity.angle())


func test_a_ram_bolt_shoves_hard_and_barely_scratches() -> void:
	var g: SiegeGame = _game(_level_in(4), [ShotKind.RAM_BOLT] as Array[int])
	assert_almost_eq(absf(g.shot_push(0, ShotKind.RAM_BOLT)), absf(g.shot_push(0)) * 3.0, 0.0001)
	assert_lt(g.shot_damage(0, ShotKind.RAM_BOLT), g.shot_damage(0) * 0.5)


func test_the_repair_kit_mends_once_a_turn_without_ending_it() -> void:
	var g: SiegeGame = _game(_level_in(6), [ShotKind.REPAIR] as Array[int])
	var t: SiegeTower = g.towers[0]
	t.blocks[0].hp = 0.5
	var o: SiegeGame.Outcome = g.repair()
	assert_true(o.built)
	assert_almost_eq(t.blocks[0].hp, t.blocks[0].full_hp(), 0.0001)
	assert_eq(g.turn, SiegeGame.PLAYER)
	assert_eq(g.charges(0, ShotKind.REPAIR), 0)
	assert_false(g.repair().built)
	assert_eq(g.plan_shot(0, 45.0, 0.5, -1, ShotKind.REPAIR).kind, ShotKind.BALL, "a kit can't be fired")


func test_the_battle_bar_shows_the_ball_and_the_powers_brought() -> void:
	var lvl: int = _level_in(6)
	Save.data["loadout"] = [ShotKind.DRILL, ShotKind.KITE, ShotKind.REPAIR]
	var view: BattleView = BattleView.new()
	view.size = Vector2(1600, 900)
	view.setup(bal, lvl)
	add_child_autofree(view)
	await wait_physics_frames(2)
	assert_eq(view._shot_ids, [ShotKind.BALL, ShotKind.DRILL, ShotKind.KITE, ShotKind.REPAIR])
	assert_eq(view._shot_buttons.size(), 4)
	view.game.towers[0].blocks[0].hp = 0.5
	view.select_shot(ShotKind.REPAIR)
	assert_eq(view.game.charges(0, ShotKind.REPAIR), 0)
	assert_eq(view.game.turn, SiegeGame.PLAYER)
	Save.data["loadout"] = []
