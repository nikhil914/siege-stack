extends GutTest

const SaveScript: GDScript = preload("res://kit/save.gd")

var bal: SiegeBalance
var save: Node


func before_each() -> void:
	bal = load("res://data/balance.tres").duplicate(true)
	save = SaveScript.new()
	save.data = SaveScript.defaults()
	autofree(save)


func _game(tank: int, level: int = 0) -> SiegeGame:
	var g: SiegeGame = SiegeGame.new(bal, bal.levels[level])
	g.tank = tank
	g.chapter = bal.chapter_of(level)
	g.start()
	return g


func test_field_tank_changes_nothing() -> void:
	var plain: SiegeGame = SiegeGame.new(bal, bal.levels[0])
	plain.start()
	var g: SiegeGame = _game(TankKind.FIELD)
	assert_eq(g.launch_velocity(SiegeGame.PLAYER, 45.0, 1.0), plain.launch_velocity(SiegeGame.PLAYER, 45.0, 1.0))
	assert_eq(g.shot_damage(SiegeGame.PLAYER), plain.shot_damage(SiegeGame.PLAYER))
	assert_eq(g.shot_gravity(ShotKind.BALL, SiegeGame.PLAYER), plain.shot_gravity(ShotKind.BALL, SiegeGame.PLAYER))
	assert_eq(g.guide_mult(), plain.guide_mult())


func test_siege_tank_hits_harder_but_flies_shorter() -> void:
	var field: SiegeGame = _game(TankKind.FIELD)
	var siege: SiegeGame = _game(TankKind.SIEGE)
	assert_almost_eq(siege.shot_damage(SiegeGame.PLAYER), field.shot_damage(SiegeGame.PLAYER) * 1.4, 0.001)
	assert_lt(siege.launch_velocity(SiegeGame.PLAYER, 45.0, 1.0).length(), field.launch_velocity(SiegeGame.PLAYER, 45.0, 1.0).length())
	assert_lt(siege.guide_mult(), field.guide_mult())


func test_tanks_only_change_the_player() -> void:
	var field: SiegeGame = _game(TankKind.FIELD)
	for t: int in TankKind.COUNT:
		var g: SiegeGame = _game(t)
		assert_eq(g.shot_damage(SiegeGame.RIVAL), field.shot_damage(SiegeGame.RIVAL))
		assert_eq(g.launch_velocity(SiegeGame.RIVAL, 40.0, 0.8), field.launch_velocity(SiegeGame.RIVAL, 40.0, 0.8))
		assert_eq(g.shot_gravity(ShotKind.BALL, SiegeGame.RIVAL), field.shot_gravity(ShotKind.BALL, SiegeGame.RIVAL))


func test_rail_tank_flies_flatter_and_pushes_harder() -> void:
	var field: SiegeGame = _game(TankKind.FIELD)
	var rail: SiegeGame = _game(TankKind.RAIL)
	assert_lt(rail.shot_gravity(ShotKind.BALL, SiegeGame.PLAYER), field.shot_gravity(ShotKind.BALL, SiegeGame.PLAYER))
	assert_gt(rail.shot_push(SiegeGame.PLAYER), field.shot_push(SiegeGame.PLAYER))


func test_mortar_shrugs_off_wind_and_boosts_fire() -> void:
	var field: SiegeGame = _game(TankKind.FIELD)
	var mortar: SiegeGame = _game(TankKind.MORTAR)
	field.wind = 2.0
	mortar.wind = 2.0
	assert_almost_eq(mortar.shot_wind(ShotKind.BALL, SiegeGame.PLAYER), 1.4, 0.001)
	assert_almost_eq(field.shot_wind(ShotKind.BALL, SiegeGame.PLAYER), 2.0, 0.001)
	assert_almost_eq(mortar.shot_damage(SiegeGame.PLAYER, ShotKind.FIREPOT), field.shot_damage(SiegeGame.PLAYER, ShotKind.FIREPOT) * 1.25, 0.001)
	assert_eq(mortar.shot_damage(SiegeGame.PLAYER), field.shot_damage(SiegeGame.PLAYER))


func test_rocket_tank_carries_more_and_a_spare_missile() -> void:
	assert_eq(TankKind.LOADOUT[TankKind.ROCKET], 4)
	var four: Array[int] = ShotKind.loadout(9, [], 4)
	assert_eq(four.size(), 4)
	var g: SiegeGame = SiegeGame.new(bal, bal.levels[0])
	g.chapter = 9
	g.loadout = [ShotKind.HOMING]
	g.start()
	var base: int = g.charges(SiegeGame.PLAYER, ShotKind.HOMING)
	var r: SiegeGame = SiegeGame.new(bal, bal.levels[0])
	r.chapter = 9
	r.loadout = [ShotKind.HOMING]
	r.tank = TankKind.ROCKET
	r.start()
	assert_eq(r.charges(SiegeGame.PLAYER, ShotKind.HOMING), base + 1)
	assert_almost_eq(r.shot_damage(SiegeGame.PLAYER), g.shot_damage(SiegeGame.PLAYER) * 0.8, 0.001)


func test_tanks_open_with_chapters() -> void:
	assert_true(TankKind.is_open(TankKind.FIELD, 0))
	assert_false(TankKind.is_open(TankKind.MORTAR, 1))
	assert_true(TankKind.is_open(TankKind.MORTAR, 2))
	assert_false(TankKind.is_open(TankKind.SIEGE, 6))
	assert_true(TankKind.is_open(TankKind.SIEGE, 7))


func test_buying_a_tank_costs_gold_and_picks_it() -> void:
	save.data["gold"] = 300
	assert_false(save.buy_tank(TankKind.MORTAR, 1), "not open yet")
	assert_true(save.buy_tank(TankKind.MORTAR, 2))
	assert_eq(save.gold(), 50)
	assert_eq(save.tank(), TankKind.MORTAR)
	assert_false(save.buy_tank(TankKind.MORTAR, 2), "already owned")
	assert_false(save.buy_tank(TankKind.RAIL, 3), "short of gold")
	save.set_tank(TankKind.FIELD)
	assert_eq(save.tank(), TankKind.FIELD)
	save.set_tank(TankKind.RAIL)
	assert_eq(save.tank(), TankKind.FIELD, "cannot pick a tank you do not own")


func test_old_saves_get_the_field_tank() -> void:
	var d: Dictionary = SaveScript.migrate({"version": 3, "stars": {"0": 2}, "gold": 40})
	assert_eq(d["tanks"], [TankKind.FIELD])
	assert_eq(d["tank"], TankKind.FIELD)
	var bad: Dictionary = SaveScript.migrate({"version": 4, "tanks": [2, "x", 9], "tank": 4})
	assert_eq(bad["tanks"], [TankKind.FIELD, TankKind.RAIL])
	assert_eq(bad["tank"], TankKind.FIELD)


func test_aiming_for_the_player_follows_the_tank() -> void:
	for t: int in TankKind.COUNT:
		var g: SiegeGame = _game(t, 4)
		g.wind = 1.5
		var ai: SiegeAI = SiegeAI.new(g)
		var aim: Vector2 = ai.best_shot(SiegeGame.PLAYER)
		var shot: SiegeShot = g.plan_shot(SiegeGame.PLAYER, aim.x, aim.y)
		assert_eq(shot.hit, SiegeShot.Hit.BLOCK, "tank %d" % t)
