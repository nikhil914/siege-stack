extends SceneTree
## Plays many seeded battles per level, the rival against a scripted player, and prints a table.
## Run: godot --headless --path . -s res://tools/sim_bot.gd [-- battles [build_chance]]

## Scripted player: aim noise in degrees and power, and how often it builds while short.
const PLAYER_AIM: float = 4.0
const PLAYER_POWER: float = 0.05
const PLAYER_BUILD: float = 0.2
const PLAYER_HEIGHT: int = 4


var build_chance: float = PLAYER_BUILD
var think_times: PackedInt32Array = PackedInt32Array()


class Tally:
	var games: int = 0
	var wins: int = 0
	var turns: int = 0
	var won_turns: int = 0
	var timeouts: int = 0
	var topples_by_player: int = 0
	var topples_by_rival: int = 0
	var crown_topples: int = 0
	var blocks_broken: int = 0
	var topple_ends: int = 0
	var player_shots: int = 0
	var player_hits: int = 0
	var player_builds: int = 0
	var rival_builds: int = 0
	var rival_shots: int = 0
	var rival_hits: int = 0
	var par: int = 0
	var think_usec: int = 0
	var think_max: int = 0
	var thinks: int = 0


func _init() -> void:
	var battles: int = 60
	var args: PackedStringArray = OS.get_cmdline_user_args()
	if args.size() > 0:
		battles = int(args[0])
	if args.size() > 1:
		build_chance = float(args[1])
	var bal: SiegeBalance = load("res://data/balance.tres")
	print("level                 win%  turns  won_t  par  par%  t/o  topP  topR  crownT  brk  endT%  bldP  bldR  rhit%  phit%  ms_avg  ms_max")
	var all: Tally = Tally.new()
	for li: int in bal.levels.size():
		var t: Tally = Tally.new()
		for i: int in battles:
			_battle(bal, li, i, t)
		_print_row(bal.levels[li], t)
		all.think_usec += t.think_usec
		all.thinks += t.thinks
		all.think_max = maxi(all.think_max, t.think_max)
	think_times.sort()
	var p99: int = think_times[int(think_times.size() * 0.99)] if not think_times.is_empty() else 0
	print("rival decision: %.2f ms average, %.2f ms at 99%%, %.2f ms worst" % [
		all.think_usec / 1000.0 / maxf(1.0, all.thinks), p99 / 1000.0, all.think_max / 1000.0])
	quit()


func _battle(bal: SiegeBalance, li: int, n: int, t: Tally) -> void:
	var bot: SiegeBot = SiegeBot.new(PLAYER_AIM, PLAYER_POWER, build_chance)
	bot.build_height = PLAYER_HEIGHT
	var g: SiegeGame = bot.play(bal, bal.levels[li], n, _count.bind(t, bot))
	t.games += 1
	t.turns += g.turns
	if g.state == SiegeGame.State.WON:
		t.wins += 1
		t.won_turns += g.turns
		if g.turns <= g.level.par_turns:
			t.par += 1
	elif g.turns >= g.max_turns():
		t.timeouts += 1


func _count(g: SiegeGame, o: SiegeGame.Outcome, t: Tally, bot: SiegeBot) -> void:
	if o.side == SiegeGame.RIVAL:
		t.think_usec += bot.last_think_usec
		t.think_max = maxi(t.think_max, bot.last_think_usec)
		t.thinks += 1
		think_times.append(bot.last_think_usec)
	if o.built:
		if o.side == SiegeGame.PLAYER:
			t.player_builds += 1
		else:
			t.rival_builds += 1
	elif o.shot != null:
		if o.side == SiegeGame.PLAYER:
			t.player_shots += 1
			if o.shot.hit == SiegeShot.Hit.BLOCK:
				t.player_hits += 1
		else:
			t.rival_shots += 1
			if o.shot.hit == SiegeShot.Hit.BLOCK:
				t.rival_hits += 1
	if o.broke:
		t.blocks_broken += 1
	for f: SiegeTower.Topple in o.topples:
		if o.side == SiegeGame.PLAYER:
			t.topples_by_player += 1
		else:
			t.topples_by_rival += 1
		if f.had_crown:
			t.crown_topples += 1
			if g.state != SiegeGame.State.PLAYING:
				t.topple_ends += 1


func _print_row(lvl: SiegeLevel, t: Tally) -> void:
	var n: float = maxf(1.0, t.games)
	print("%-20s %5.0f %6.1f %6.1f %4d %5.0f %4d %5.2f %5.2f %7.2f %4.1f %6.0f %5.2f %5.2f %6.0f %6.0f %7.2f %7.2f" % [
		lvl.title,
		100.0 * t.wins / n,
		t.turns / n,
		t.won_turns / maxf(1.0, t.wins),
		lvl.par_turns,
		100.0 * t.par / maxf(1.0, t.wins),
		t.timeouts,
		t.topples_by_player / n,
		t.topples_by_rival / n,
		t.crown_topples / n,
		t.blocks_broken / n,
		100.0 * t.topple_ends / n,
		t.player_builds / n,
		t.rival_builds / n,
		100.0 * t.rival_hits / maxf(1.0, t.rival_shots),
		100.0 * t.player_hits / maxf(1.0, t.player_shots),
		t.think_usec / 1000.0 / maxf(1.0, t.thinks),
		t.think_max / 1000.0,
	])
