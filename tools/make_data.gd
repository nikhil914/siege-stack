extends SceneTree
## Writes res://data/balance.tres. Run: godot --headless --path . -s res://tools/make_data.gd
##
## Tuning takes a while. To spread it over several cores, run `-- part K N` for K in 0..N-1 at the
## same time, each with its output in a file, then `-- apply FILE...` with those files to write
## the data from what they found. `-- part K N FILE...` skips the levels those files already hold,
## to retune only some levels.
##
## Levels come from SiegeLevelPlan. For every generated level the rival's aim noise is tuned
## until SiegeBot wins about SiegeLevelPlan.target_win() of its battles, then par is set from
## the turns those wins took. Battles are seeded, so the same plan always writes the same file.

## title, colour, width, height, weight, hp
const BLOCKS: Array = [
	["Wood", "#c08a52", 1.8, 0.55, 1.0, 2.5],
	["Stone", "#9aa3ad", 1.6, 0.55, 2.0, 4.0],
	["Iron", "#5d6b7a", 1.3, 0.55, 3.0, 6.0],
	["Beam", "#d8b878", 2.6, 0.45, 0.8, 2.0],
	["Lead", "#6e6890", 1.05, 0.55, 4.5, 7.5],
]
const CROWN: Array = ["Crown", "#f2c14e", 1.0, 0.7, 1.0, 6.0]

## Battle numbers written over the SiegeBalance defaults.
const TUNING: Dictionary = {
	"base_damage": 1.5,
	"damage_per_weight": 0.08,
	"base_push": 0.096,
	"push_per_weight": 0.04,
	"sway_per_weight": 0.05,
}

## Battles per tuning step and for par.
const BATTLES: int = 40
## Boss levels get more, as their twists make single battles swing wider.
const BOSS_BATTLES: int = 160
## Range searched for the rival's aim noise, in degrees.
const AIM_MIN: float = 2.0
const AIM_MAX: float = 14.0
## When even that sloppy a rival wins too often, the search goes on up to this.
const AIM_WIDE: float = 24.0
const AIM_STEPS: int = 7
## Share of the scripted wins that should come in at or under par.
const PAR_SHARE: float = 0.6
## When even the sharpest rival loses too often, its keep is fortified in these steps, up to TOUGH_MAX.
const TOUGH_STEP: float = 0.1
const TOUGH_MAX: float = 3.0
## How far above the target win share a level may stay before it is fortified.
const SLACK: float = 0.04


func _def(a: Array) -> BlockDef:
	var d: BlockDef = BlockDef.new()
	d.title = a[0]
	d.colour = Color(a[1])
	d.width = a[2]
	d.height = a[3]
	d.weight = a[4]
	d.hp = a[5]
	return d


func _init() -> void:
	var args: PackedStringArray = OS.get_cmdline_user_args()
	var bal: SiegeBalance = _base()
	var bot: SiegeBot = SiegeBot.new()
	var part: int = 0
	var parts: int = 1
	var found: Dictionary = {}
	var files: PackedStringArray = PackedStringArray()
	if args.size() >= 3 and args[0] == "part":
		# Files after K N hold levels already tuned, which this part skips.
		part = int(args[1])
		parts = maxi(int(args[2]), 1)
		files = args.slice(3)
	elif args.size() >= 2 and args[0] == "apply":
		files = args.slice(1)
	for path: String in files:
		for line: String in FileAccess.get_file_as_string(path).split("\n"):
			if line.begins_with("TUNE "):
				var d: Variant = JSON.parse_string(line.substr(5))
				if d is Dictionary:
					found[int(d["i"])] = d
	var levels: Array[SiegeLevel] = SiegeLevelPlan.build()
	bal.levels = levels
	for i: int in levels.size():
		var lv: SiegeLevel = levels[i]
		if SiegeLevelPlan.is_original(i):
			continue
		if found.has(i) and parts > 1:
			continue
		if found.has(i):
			var d: Dictionary = found[i]
			lv.ai_aim_error = float(d["aim"])
			lv.ai_power_error = float(d["power"])
			lv.rival_toughness = float(d["tough"])
			lv.par_turns = int(d["par"])
		elif i % parts == part:
			_tune(bal, lv, bot, SiegeLevelPlan.target_win(i))
			print("TUNE ", JSON.stringify({"i": i, "aim": lv.ai_aim_error, "power": lv.ai_power_error, "tough": lv.rival_toughness, "par": lv.par_turns}))
		else:
			continue
		var r: Dictionary = bot.run(bal, lv, BATTLES)
		print("%3d %-16s aim %5.2f  tough %4.2f  win %3d%%  target %3d%%  par %2d" % [
			i + 1, lv.title, lv.ai_aim_error, lv.rival_toughness, 100 * int(r["wins"]) / BATTLES,
			roundi(100.0 * SiegeLevelPlan.target_win(i)), lv.par_turns])
	if parts == 1:
		print("err %d" % ResourceSaver.save(bal, "res://data/balance.tres"))
	quit()


## Blocks, crown, tuning numbers and chapters, without levels.
func _base() -> SiegeBalance:
	var bal: SiegeBalance = SiegeBalance.new()
	for b: Array in BLOCKS:
		bal.blocks.append(_def(b))
	bal.crown = _def(CROWN)
	for key: String in TUNING:
		bal.set(key, TUNING[key])
	bal.chapters = PackedStringArray(SiegeLevelPlan.CHAPTERS)
	bal.levels_per_chapter = SiegeLevelPlan.PER_CHAPTER
	return bal


## Searches the rival's aim noise for the target win share, fortifying its keep when sharper aim
## alone is not enough, then sets par from the wins.
func _tune(bal: SiegeBalance, lv: SiegeLevel, bot: SiegeBot, target: float) -> void:
	var share: float = _search_aim(bal, lv, bot, target)
	while lv.ai_aim_error <= AIM_MIN + 0.1 and share > target + SLACK and lv.rival_toughness < TOUGH_MAX - 0.001:
		lv.rival_toughness = snappedf(lv.rival_toughness + TOUGH_STEP, 0.05)
		share = _search_aim(bal, lv, bot, target)
	if lv.ai_aim_error >= AIM_MAX - 0.1 and share < target - SLACK:
		share = _search_aim(bal, lv, bot, target, AIM_MAX, AIM_WIDE)
	var turns: PackedInt32Array = bot.run(bal, lv, _battles(bal, lv))["won_turns"]
	turns.sort()
	var par: int = 8
	if not turns.is_empty():
		par = turns[clampi(int(ceil(turns.size() * PAR_SHARE)) - 1, 0, turns.size() - 1)]
	var limit: int = lv.turn_limit if lv.turn_limit > 0 else bal.max_turns
	lv.par_turns = clampi(par, 4, limit - 2)


## Binary search on the rival's aim noise. Returns the win share at the value it settles on.
func _search_aim(bal: SiegeBalance, lv: SiegeLevel, bot: SiegeBot, target: float, lo: float = AIM_MIN, hi: float = AIM_MAX) -> float:
	for step: int in AIM_STEPS:
		var mid: float = (lo + hi) * 0.5
		_set_aim(lv, mid)
		var share: float = float(bot.run(bal, lv, _battles(bal, lv))["wins"]) / float(_battles(bal, lv))
		# A sloppier rival (more noise) is easier to beat.
		if share < target:
			lo = mid
		else:
			hi = mid
	_set_aim(lv, (lo + hi) * 0.5)
	return float(bot.run(bal, lv, _battles(bal, lv))["wins"]) / float(_battles(bal, lv))


func _set_aim(lv: SiegeLevel, aim: float) -> void:
	lv.ai_aim_error = snappedf(aim, 0.05)
	lv.ai_power_error = snappedf(aim * 0.01, 0.001)


func _battles(bal: SiegeBalance, lv: SiegeLevel) -> int:
	return BATTLES if SiegeBoss.for_level(bal, bal.levels.find(lv)) == SiegeBoss.NONE else BOSS_BATTLES
