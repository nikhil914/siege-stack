extends GutTest

const SaveScript: GDScript = preload("res://kit/save.gd")

var bal: SiegeBalance
var save: Node


func before_each() -> void:
	bal = load("res://data/balance.tres").duplicate(true)
	save = SaveScript.new()
	save.data = SaveScript.defaults()
	autofree(save)


func _game(level: int, gear: Dictionary = {}) -> SiegeGame:
	var g: SiegeGame = SiegeGame.new(bal, bal.levels[level])
	g.gear = gear
	g.start()
	return g


func test_costs_climb_and_stop_at_the_top() -> void:
	assert_eq(Armory.cost(1), 80)
	assert_eq(Armory.cost(2), 128)
	assert_eq(Armory.cost(4), 328)
	assert_eq(Armory.cost(Armory.MAX_LEVEL), 0)


func test_battles_pay_gold() -> void:
	assert_eq(Armory.pay(true, true, 3, 3), 120)
	assert_eq(Armory.pay(true, false, 3, 1), 30)
	assert_eq(Armory.pay(false, true, 0, 0), 10)


func test_power_shots_open_with_their_chapter() -> void:
	assert_true(Armory.is_open("ball", 0))
	assert_true(Armory.is_open("cannon", 0))
	assert_false(Armory.is_open("boulder", 0))
	assert_true(Armory.is_open("boulder", 1))
	assert_false(Armory.is_open("splitter", 3))


func test_shot_levels_raise_the_players_damage_and_push_only() -> void:
	var plain: SiegeGame = _game(0)
	var geared: SiegeGame = _game(0, {"ball": 3})
	assert_almost_eq(geared.shot_damage(0), plain.shot_damage(0) * 1.2, 0.0001)
	assert_almost_eq(absf(geared.shot_push(0)), absf(plain.shot_push(0)) * 1.12, 0.0001)
	assert_almost_eq(geared.shot_damage(1), plain.shot_damage(1), 0.0001, "the rival gets nothing")


func test_power_levels_add_charges() -> void:
	var lvl: int = bal.levels_per_chapter * 2
	var plain: SiegeGame = _game(lvl)
	var geared: SiegeGame = _game(lvl, {"boulder": 5})
	var k: int = ShotKind.BOULDER
	assert_eq(geared.charges(0, k), plain.charges(0, k) + 2)
	assert_eq(geared.charges(1, k), plain.charges(1, k))


func test_keep_levels_toughen_the_players_blocks() -> void:
	var plain: SiegeGame = _game(0)
	var geared: SiegeGame = _game(0, {"keep": 3})
	var a: SiegeTower.Block = plain.towers[0].blocks[0]
	var b: SiegeTower.Block = geared.towers[0].blocks[0]
	assert_almost_eq(b.hp, a.hp * 1.2, 0.0001)
	assert_almost_eq(geared.towers[0].blocks[-1].hp, plain.towers[0].blocks[-1].hp + 1.0, 0.0001)
	assert_almost_eq(geared.towers[1].blocks[0].hp, plain.towers[1].blocks[0].hp, 0.0001)
	geared.build(0, geared.towers[0].support_x())
	var fresh: SiegeTower.Block = geared.towers[0].blocks[geared.towers[0].block_count() - 1]
	assert_almost_eq(fresh.hp, fresh.def.hp * 1.2, 0.0001)
	assert_almost_eq(geared.towers[0].duplicate_tower().blocks[0].hp_scale, 1.2, 0.0001)


func test_cannon_levels_reach_further() -> void:
	var plain: SiegeGame = _game(0)
	var geared: SiegeGame = _game(0, {"cannon": 3})
	assert_almost_eq(geared.guide_mult(), 1.4, 0.0001)
	assert_gt(geared.launch_velocity(0, 45.0, 1.0).length(), plain.launch_velocity(0, 45.0, 1.0).length())
	assert_almost_eq(geared.launch_velocity(1, 45.0, 1.0).length(), plain.launch_velocity(1, 45.0, 1.0).length(), 0.0001)


func test_upgrades_spend_gold() -> void:
	assert_false(save.upgrade("ball"))
	save.add_gold(500)
	assert_true(save.upgrade("ball"))
	assert_eq(save.gear_level("ball"), 2)
	assert_eq(save.gold(), 420)
	save.add_gold(1000)
	for i: int in 3:
		save.upgrade("ball")
	assert_eq(save.gear_level("ball"), Armory.MAX_LEVEL)
	assert_false(save.upgrade("ball"))


func test_v2_save_gets_gold_and_gear() -> void:
	var d: Dictionary = SaveScript.migrate({"version": 2, "stars": {"0": 2}, "gold": "x"})
	assert_eq(d["gold"], 0)
	assert_eq(d["gear"], {})
	assert_eq(d["stars"], {"0": 2})
