extends GutTest

var bal: SiegeBalance


func before_each() -> void:
	bal = load("res://data/balance.tres").duplicate(true)


func _game(level: int = 0) -> SiegeGame:
	var g: SiegeGame = SiegeGame.new(bal, bal.levels[level])
	g.start()
	g.turn = SiegeGame.RIVAL
	return g


## A calm copy of a level with a perfect rival that never builds.
func _calm(level: int, seed: int) -> SiegeGame:
	var lv: SiegeLevel = bal.levels[level].duplicate()
	lv.wind = 0.0
	lv.gust = 0.0
	lv.ai_aim_error = 0.0
	lv.ai_power_error = 0.0
	lv.ai_build_bias = 0.0
	lv.ai_target_height = 0
	lv.seed = seed
	var g: SiegeGame = SiegeGame.new(bal, lv)
	g.start()
	g.turn = SiegeGame.RIVAL
	return g


func _assert_valid(g: SiegeGame, d: Dictionary) -> void:
	assert_true(d.has("action"))
	if d["action"] == "build":
		var kind: int = d["kind"]
		assert_true(g.kinds(g.turn).has(kind), "kind is allowed")
		assert_true(g.towers[g.turn].can_place(bal.blocks[kind], d["x"]), "spot is legal")
	else:
		assert_eq(d["action"], "fire")
		var a: float = d["angle"]
		var p: float = d["power"]
		assert_between(a, bal.min_angle, bal.max_angle)
		assert_between(p, 0.0, 1.0)
		assert_true(g.can_use(g.turn, d["shot"]), "shot has a charge")


func test_decide_is_valid_on_every_level() -> void:
	for i: int in bal.levels.size():
		var g: SiegeGame = _game(i)
		_assert_valid(g, SiegeAI.new(g).decide())


func test_decide_stays_valid_through_a_battle() -> void:
	for i: int in bal.levels.size():
		var g: SiegeGame = SiegeGame.new(bal, bal.levels[i])
		g.start()
		var ai: SiegeAI = SiegeAI.new(g)
		var steps: int = 0
		while g.state == SiegeGame.State.PLAYING and steps < 200:
			steps += 1
			var d: Dictionary = ai.decide()
			_assert_valid(g, d)
			if d["action"] == "build":
				assert_true(g.build(d["kind"], d["x"]).built)
			else:
				g.fire(d["angle"], d["power"], d["shot"])
		assert_ne(g.state, SiegeGame.State.PLAYING, "level %d ends" % i)


func test_perfect_rival_hits_on_calm_level() -> void:
	var hits: int = 0
	var shots: int = 0
	for level: int in bal.levels.size():
		for s: int in 5:
			var g: SiegeGame = _calm(level, 50 + s)
			# Lean and grow the player's tower a little so every shot has a different target.
			var t: SiegeTower = g.towers[SiegeGame.PLAYER]
			for k: int in s:
				t.insert_block(bal.blocks[k % 3], t.support_x() + 0.15 * (k - 1))
			var d: Dictionary = SiegeAI.new(g).decide()
			assert_eq(d["action"], "fire")
			shots += 1
			var shot: SiegeShot = g.plan_shot(SiegeGame.RIVAL, d["angle"], d["power"], -1, d["shot"])
			if shot.hit == SiegeShot.Hit.BLOCK:
				hits += 1
	assert_gt(float(hits) / float(shots), 0.85, "hit %d of %d" % [hits, shots])


func test_perfect_rival_lands_where_it_aims() -> void:
	var g: SiegeGame = _calm(0, 7)
	var ai: SiegeAI = SiegeAI.new(g)
	var crown: int = g.towers[SiegeGame.PLAYER].blocks.size() - 1
	var found: Dictionary = ai.aim_at(SiegeGame.RIVAL, crown)
	assert_false(found.is_empty())
	assert_true(found["exact"])
	var aim: Vector2 = found["aim"]
	var shot: SiegeShot = g.plan_shot(SiegeGame.RIVAL, aim.x, aim.y)
	assert_eq(shot.hit, SiegeShot.Hit.BLOCK)
	assert_eq(shot.index, crown)


func test_hit_value_prefers_a_toppling_hit() -> void:
	var g: SiegeGame = _game(0)
	var t: SiegeTower = g.towers[SiegeGame.PLAYER]
	# Slide the crown nearly off: one more push the rival's way drops it.
	t.blocks[-1].x -= 0.82
	assert_eq(t.unstable_support(), -2)
	var ai: SiegeAI = SiegeAI.new(g)
	assert_eq(ai.hit_value(SiegeGame.RIVAL, t.blocks.size() - 1), 100.0)
	assert_lt(ai.hit_value(SiegeGame.RIVAL, 0), 100.0)


func test_builds_are_always_legal() -> void:
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = 99
	for n: int in 60:
		var g: SiegeGame = _game(n % bal.levels.size())
		var t: SiegeTower = g.towers[SiegeGame.RIVAL]
		for k: int in rng.randi_range(0, 8):
			var def: BlockDef = bal.blocks[rng.randi_range(0, 2)]
			var r: Vector2 = t.place_range(def)
			var x: float = rng.randf_range(r.x, r.y)
			if t.can_place(def, x):
				t.insert_block(def, x)
		var ai: SiegeAI = SiegeAI.new(g)
		ai.build_bias = 1.0
		ai.target_height = bal.max_blocks
		var d: Dictionary = ai.decide()
		_assert_valid(g, d)
		if d["action"] == "build":
			assert_true(g.build(d["kind"], d["x"]).built)


func test_full_tower_fires_instead_of_building() -> void:
	var g: SiegeGame = _game(0)
	var t: SiegeTower = g.towers[SiegeGame.RIVAL]
	while t.block_count() < bal.max_blocks:
		t.insert_block(bal.blocks[0], t.support_x())
	var ai: SiegeAI = SiegeAI.new(g)
	ai.build_bias = 1.0
	ai.target_height = bal.max_blocks + 5
	assert_eq(ai.decide()["action"], "fire")


func test_leaning_rival_builds_a_counterweight() -> void:
	var g: SiegeGame = _game(5)
	var t: SiegeTower = g.towers[SiegeGame.RIVAL]
	t.push(1, 0.7)
	var before: float = t.lean_ratio()
	assert_gt(before, 0.6)
	assert_eq(t.unstable_support(), -2)
	var ai: SiegeAI = SiegeAI.new(g)
	ai.build_bias = 0.0
	var d: Dictionary = ai.decide()
	assert_eq(d["action"], "build")
	assert_true(g.build(d["kind"], d["x"]).built)
	assert_lt(t.lean_ratio(), before)


func test_same_seed_same_decision() -> void:
	for i: int in bal.levels.size():
		var a: SiegeGame = _game(i)
		var b: SiegeGame = _game(i)
		assert_eq(SiegeAI.new(a).decide(), SiegeAI.new(b).decide())
		var ai: SiegeAI = SiegeAI.new(a)
		assert_eq(ai.decide(), ai.decide(), "asking twice changes nothing")


func test_decision_is_quick() -> void:
	var worst: int = 0
	var total: int = 0
	var count: int = 0
	for i: int in bal.levels.size():
		var g: SiegeGame = SiegeGame.new(bal, bal.levels[i])
		g.start()
		var ai: SiegeAI = SiegeAI.new(g)
		while g.state == SiegeGame.State.PLAYING and count < 300:
			var start: int = Time.get_ticks_usec()
			var d: Dictionary = ai.decide()
			var spent: int = Time.get_ticks_usec() - start
			worst = maxi(worst, spent)
			total += spent
			count += 1
			if d["action"] == "build":
				g.build(d["kind"], d["x"])
			else:
				g.fire(d["angle"], d["power"])
	gut.p("decide: %.2f ms average, %.2f ms worst over %d" % [total / 1000.0 / count, worst / 1000.0, count])
	assert_lt(total / count, 10000, "average under 10 ms")
	assert_lt(worst, 50000, "worst under 50 ms")


func test_focus_pulls_rival_to_top_or_base() -> void:
	var lv: SiegeLevel = bal.levels[0].duplicate()
	var g: SiegeGame = SiegeGame.new(bal, lv)
	g.start()
	var ai: SiegeAI = SiegeAI.new(g)
	assert_eq(ai.focus_bonus(0, 4), 0.0, "a plain rival has no favourite")
	ai.focus = SiegeAI.Focus.CROWN
	assert_gt(ai.focus_bonus(3, 4), ai.focus_bonus(0, 4))
	ai.focus = SiegeAI.Focus.BASE
	assert_gt(ai.focus_bonus(0, 4), ai.focus_bonus(3, 4))
	lv.ai_focus = SiegeAI.Focus.CROWN
	assert_eq(SiegeAI.new(g).focus, SiegeAI.Focus.CROWN, "focus is read from the level")
