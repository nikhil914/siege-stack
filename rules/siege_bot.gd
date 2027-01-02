class_name SiegeBot
extends RefCounted
## A scripted stand-in for the player, used to balance levels and to prove each one can be won.
## It aims with the rival's solver and spoils the shot with its own noise.

## Aim noise in degrees and power, how often it builds while short, and the height it builds to.
var aim_error: float = 4.0
var power_error: float = 0.05
var build_chance: float = 0.2
var build_height: int = 4
## Microseconds the rival spent on its last decision, for speed checks.
var last_think_usec: int = 0
## Power lent to the player, or BALL.
var loan: int = ShotKind.BALL
## Boss twist to play against, or -1 for the level's own.
var boss: int = -1


func _init(aim: float = 4.0, power: float = 0.05, build: float = 0.2) -> void:
	aim_error = aim
	power_error = power
	build_chance = build


## Seed for battle n of a level, so every run of a level's battles is the same.
static func battle_seed(lvl: SiegeLevel, n: int) -> int:
	return lvl.seed * 1000 + n


## Plays battle n of a level to the end, the rival against this bot, and returns the finished game.
## `on_turn` (optional) is called with the game and each outcome.
func play(bal: SiegeBalance, level: SiegeLevel, n: int, on_turn: Callable = Callable()) -> SiegeGame:
	var lvl: SiegeLevel = level.duplicate()
	lvl.seed = battle_seed(level, n)
	var g: SiegeGame = SiegeGame.new(bal, lvl)
	g.loan = loan
	g.boss = boss if boss >= 0 else SiegeBoss.for_level(bal, bal.levels.find(level))
	g.start()
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = lvl.seed * 31 + 7
	var rival: SiegeAI = SiegeAI.new(g)
	var helper: SiegeAI = SiegeAI.new(g)
	helper.focus = SiegeAI.Focus.HARM
	helper.rng.seed = lvl.seed * 17 + 3
	var safety: int = 0
	while g.state == SiegeGame.State.PLAYING and safety < 1000:
		safety += 1
		var o: SiegeGame.Outcome
		if g.turn == SiegeGame.PLAYER:
			o = turn(g, helper, rng)
		else:
			o = rival_turn(g, rival)
		if on_turn.is_valid():
			on_turn.call(g, o)
	return g


## The rival's move, falling back to a plain shot if its build is refused.
func rival_turn(g: SiegeGame, rival: SiegeAI) -> SiegeGame.Outcome:
	var start: int = Time.get_ticks_usec()
	var d: Dictionary = rival.decide()
	last_think_usec = Time.get_ticks_usec() - start
	if d["action"] == "build":
		var o: SiegeGame.Outcome = g.build(int(d["kind"]), float(d["x"]))
		if not o.built:
			push_error("rival made an illegal build")
			return g.fire(45.0, 0.6)
		d = rival.decide()
	return g.fire(float(d["angle"]), float(d["power"]), int(d.get("shot", ShotKind.BALL)))


## The bot's move: sometimes builds while short, then fires at a chosen block.
func turn(g: SiegeGame, ai: SiegeAI, rng: RandomNumberGenerator) -> SiegeGame.Outcome:
	var me: SiegeTower = g.towers[SiegeGame.PLAYER]
	if me.block_count() < build_height and rng.randf() < build_chance:
		var kinds: PackedInt32Array = g.kinds(SiegeGame.PLAYER)
		var b: Dictionary = ai.best_build(SiegeGame.PLAYER, kinds[rng.randi_range(0, kinds.size() - 1)])
		if not b.is_empty():
			g.build(int(b["kind"]), float(b["x"]))
	# Then fires the same shot the rival would pick. Half the time at the block whose hit looks most
	# harmful, otherwise at the crown or any block.
	var shot: int = ai.pick_shot(SiegeGame.PLAYER)
	var foe: SiegeTower = g.towers[SiegeGame.RIVAL]
	var idx: int = foe.blocks.size() - 1
	var roll: float = rng.randf()
	if roll < 0.5:
		var best: float = -1.0
		for i: int in foe.blocks.size():
			var v: float = ai.hit_value(SiegeGame.PLAYER, i, shot)
			if v > best:
				best = v
				idx = i
	elif roll < 0.75:
		idx = rng.randi_range(0, foe.blocks.size() - 1)
	var found: Dictionary = ai.aim_at(SiegeGame.PLAYER, idx, shot)
	var aim: Vector2 = found["aim"] if not found.is_empty() else ai.best_shot(SiegeGame.PLAYER, shot)
	var angle: float = clampf(aim.x + rng.randfn(0.0, aim_error), g.bal.min_angle, g.bal.max_angle)
	var power: float = clampf(aim.y + rng.randfn(0.0, power_error), 0.0, 1.0)
	return g.fire(angle, power, shot)


## Plays battles 0..count-1 of a level. Returns {"wins": int, "won_turns": PackedInt32Array}.
func run(bal: SiegeBalance, level: SiegeLevel, count: int) -> Dictionary:
	var wins: int = 0
	var won_turns: PackedInt32Array = PackedInt32Array()
	for n: int in count:
		var g: SiegeGame = play(bal, level, n)
		if g.state == SiegeGame.State.WON:
			wins += 1
			won_turns.append(g.turns)
	return {"wins": wins, "won_turns": won_turns}
