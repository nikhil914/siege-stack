extends GutTest
## Every level in data/balance.tres is well formed, matches the plan and can be won.

## Battles tried per level before it counts as unwinnable.
const TRIES: int = 16

var bal: SiegeBalance


func before_all() -> void:
	bal = load("res://data/balance.tres")


func test_hundred_levels_in_ten_chapters() -> void:
	assert_eq(bal.levels.size(), 100)
	assert_eq(bal.levels.size(), SiegeLevelPlan.level_count())
	assert_eq(bal.chapters.size(), 10)
	assert_eq(bal.levels_per_chapter, 10)
	assert_eq(bal.chapter_of(0), 0)
	assert_eq(bal.chapter_of(9), 0)
	assert_eq(bal.chapter_of(10), 1)
	assert_eq(bal.chapter_of(99), 9)
	assert_eq(bal.chapter_range(9), Vector2i(90, 100))


func test_first_six_levels_are_unchanged_from_1_0() -> void:
	# Saves key stars by level index, so the old levels must keep their places.
	for i: int in SiegeLevelPlan.ORIGINAL.size():
		var o: Array = SiegeLevelPlan.ORIGINAL[i]
		var lv: SiegeLevel = bal.levels[i]
		assert_eq(lv.title, o[0])
		assert_eq(lv.distance, o[1])
		assert_eq(lv.ai_aim_error, o[7])
		assert_eq(lv.par_turns, o[11])
		assert_eq(lv.seed, o[12])
		assert_eq(lv.rival_toughness, 1.0)
		assert_eq(lv.turn_limit, 0)
		assert_eq(lv.ai_focus, 0)
		assert_eq(Array(lv.player_kinds), [0, 1, 2])


func test_data_matches_plan() -> void:
	# Run tools/make_data.gd after changing the plan.
	for i: int in bal.levels.size():
		var want: SiegeLevel = SiegeLevelPlan.level(i)
		var lv: SiegeLevel = bal.levels[i]
		var at: String = "level %d" % (i + 1)
		assert_eq(lv.title, want.title, at)
		assert_eq(lv.distance, want.distance, at)
		assert_almost_eq(lv.wind, want.wind, 0.0001, at)
		assert_almost_eq(lv.gust, want.gust, 0.0001, at)
		assert_eq(lv.player_start, want.player_start, at)
		assert_eq(lv.rival_start, want.rival_start, at)
		assert_eq(lv.player_kinds, want.player_kinds, at)
		assert_eq(lv.rival_kinds, want.rival_kinds, at)
		# make_data.gd may fortify a level beyond the plan to reach its target.
		assert_gte(lv.rival_toughness, want.rival_toughness - 0.001, at)
		assert_eq(lv.turn_limit, want.turn_limit, at)
		assert_eq(lv.ai_focus, want.ai_focus, at)
		assert_eq(lv.new_kind, want.new_kind, at)
		assert_eq(lv.seed, want.seed, at)


func test_every_level_is_well_formed() -> void:
	var titles: Dictionary = {}
	var seeds: Dictionary = {}
	for i: int in bal.levels.size():
		var lv: SiegeLevel = bal.levels[i]
		var at: String = "level %d %s" % [i + 1, lv.title]
		assert_ne(lv.title, "", at)
		assert_false(titles.has(lv.title), at + " has a unique title")
		titles[lv.title] = true
		assert_false(seeds.has(lv.seed), at + " has a unique seed")
		seeds[lv.seed] = true
		assert_between(lv.distance, 10.0, 28.0, at)
		assert_between(absf(lv.wind), 0.0, 2.0, at)
		assert_between(lv.gust, 0.0, 2.2, at)
		assert_between(lv.ai_aim_error, 2.0, 15.0, at)
		assert_between(lv.ai_build_bias, 0.0, 1.0, at)
		assert_between(lv.rival_toughness, 1.0, 2.0, at)
		assert_between(lv.ai_focus, 0, 2, at)
		assert_between(lv.player_kinds.size(), 1, 4, at + " fits the build bar")
		assert_gt(lv.rival_kinds.size(), 0, at)
		for k: int in lv.player_kinds + lv.rival_kinds + lv.player_start + lv.rival_start:
			assert_between(k, 0, bal.blocks.size() - 1, at)
		for k: int in lv.player_start:
			assert_true(lv.player_kinds.has(k), at + " starts the player with blocks they can build")
		if lv.new_kind >= 0:
			assert_true(lv.player_kinds.has(lv.new_kind), at + " lets the player build its new block")
		var g: SiegeGame = SiegeGame.new(bal, lv)
		g.start()
		for t: SiegeTower in g.towers:
			assert_eq(t.unstable_support(), -2, at + " starts with standing towers")
			assert_true(t.has_crown(), at)
			assert_lt(t.block_count(), bal.max_blocks, at + " leaves room to build")
		assert_between(lv.par_turns, 4, g.max_turns() - 2, at + " has a reachable par")
		if lv.turn_limit > 0:
			assert_between(lv.turn_limit, 10, bal.max_turns, at)


func test_new_blocks_arrive_in_order() -> void:
	var first: Dictionary = {}
	for i: int in bal.levels.size():
		for k: int in bal.levels[i].player_kinds:
			if not first.has(k):
				first[k] = i
	assert_eq(first[SiegeLevelPlan.BEAM], 10, "beam comes with chapter 2")
	assert_eq(first[SiegeLevelPlan.LEAD], 40, "lead comes with chapter 5")
	assert_eq(bal.levels[10].new_kind, SiegeLevelPlan.BEAM)
	assert_eq(bal.levels[40].new_kind, SiegeLevelPlan.LEAD)


func test_chapters_get_harder() -> void:
	# Each chapter opens easier than the last one ended, but later chapters end harder.
	for c: int in range(1, 10):
		var r: Vector2i = bal.chapter_range(c)
		assert_gt(SiegeLevelPlan.target_win(r.x), SiegeLevelPlan.target_win(r.x - 1), "chapter %d opens gentler" % (c + 1))
		assert_lt(SiegeLevelPlan.target_win(r.y - 1), SiegeLevelPlan.target_win(r.x), "chapter %d climbs" % (c + 1))
		if c > 1:
			assert_lt(SiegeLevelPlan.target_win(r.y - 1), SiegeLevelPlan.target_win(r.x - 1), "chapter %d ends harder" % (c + 1))


func test_every_level_can_be_won() -> void:
	var bot: SiegeBot = SiegeBot.new()
	var stuck: PackedStringArray = PackedStringArray()
	for i: int in bal.levels.size():
		var won: bool = false
		for n: int in TRIES:
			if bot.play(bal, bal.levels[i], n).state == SiegeGame.State.WON:
				won = true
				break
		if not won:
			stuck.append("%d %s" % [i + 1, bal.levels[i].title])
	assert_eq(stuck.size(), 0, "no scripted win in %d battles: %s" % [TRIES, ", ".join(stuck)])
