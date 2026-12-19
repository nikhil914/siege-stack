extends GutTest
## Crews: who stands on the field, their art, how they react and when they speak.

var view: BattleView
var canvas: BattleCanvas
var _saved: Dictionary = {}


func before_each() -> void:
	_saved = Save.data.duplicate(true)
	Save.data["reduce_motion"] = false
	Save.data["crew_speech"] = true
	var bal: SiegeBalance = load("res://data/balance.tres").duplicate(true)
	view = BattleView.new()
	view.size = Vector2(1600, 900)
	view.setup(bal, 0)
	add_child_autofree(view)
	canvas = view.canvas
	canvas._process(1.0 / 60.0)


func after_each() -> void:
	Save.data = _saved


func test_every_crew_member_has_art() -> void:
	for id: String in Crew.PLAYER_IDS + Crew.RIVAL_IDS:
		assert_not_null(Crew.texture(id), id)


func test_each_side_fields_its_gunner_and_one_more() -> void:
	for level: int in 100:
		for side: int in 2:
			var ids: Array[String] = Crew.pick(side, level)
			var roster: Array[String] = Crew.PLAYER_IDS if side == 0 else Crew.RIVAL_IDS
			assert_eq(ids[0], roster[0])
			assert_ne(ids[1], ids[0])
			assert_true(roster.has(ids[1]))


func test_two_crew_members_stand_beside_each_keep() -> void:
	assert_eq(canvas.crews.size(), 4)
	for m: Crew.Member in canvas.crews:
		var keep: Rect2 = view.game.towers[m.side].keep_rect()
		assert_false(m.x > keep.position.x and m.x < keep.end.x, "%s stands clear of the keep" % m.id)


func test_crown_falling_makes_one_side_cheer_and_the_other_panic() -> void:
	var g: SiegeGame = view.game
	var t: SiegeTower = g.towers[SiegeGame.RIVAL]
	t.blocks[-1].hp = 0.01
	var s: SiegeShot = SiegeShot.new()
	s.shooter = SiegeGame.PLAYER
	s.hit = SiegeShot.Hit.BLOCK
	s.index = t.blocks.size() - 1
	s.end = t.block_rect(s.index).get_center()
	s.points = PackedVector2Array([g.towers[SiegeGame.PLAYER].cannon_pos(), s.end])
	view.play_shot(s)
	for i: int in 20:
		canvas._process(1.0 / 60.0)
	assert_eq(canvas.crew_mood(SiegeGame.PLAYER), Crew.Mood.CHEER)
	assert_eq(canvas.crew_mood(SiegeGame.RIVAL), Crew.Mood.PANIC)
	for i: int in 240:
		canvas._process(1.0 / 60.0)
	assert_eq(canvas.crew_mood(SiegeGame.RIVAL), Crew.Mood.SLUMP, "the losers slump once it is over")


func test_short_reactions_wear_off() -> void:
	canvas.crew_react(SiegeGame.PLAYER, Crew.Mood.DUCK, 0.3)
	assert_eq(canvas.crew_mood(SiegeGame.PLAYER), Crew.Mood.DUCK)
	for i: int in 30:
		canvas._process(1.0 / 60.0)
	assert_eq(canvas.crew_mood(SiegeGame.PLAYER), Crew.Mood.IDLE)


func test_speech_respects_the_setting() -> void:
	Save.data["crew_speech"] = false
	canvas.crew_say(SiegeGame.PLAYER, Str.SAY_FIRE, 1.0)
	for m: Crew.Member in canvas.crews:
		assert_eq(m.say, "")
	Save.data["crew_speech"] = true
	canvas.crew_say(SiegeGame.PLAYER, Str.SAY_FIRE, 1.0)
	var talking: int = 0
	for m: Crew.Member in canvas.crews:
		if m.say != "":
			talking += 1
			assert_eq(m.side, SiegeGame.PLAYER)
	assert_eq(talking, 1, "one at a time")


func test_reduce_motion_keeps_idle_crew_still() -> void:
	var m: Crew.Member = canvas.crews[0]
	var a: Dictionary = m.pose(0.0, true)
	var b: Dictionary = m.pose(1.3, true)
	assert_eq(a["scale"], b["scale"])
	assert_eq(a["off"], b["off"])
