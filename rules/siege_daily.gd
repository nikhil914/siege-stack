class_name SiegeDaily
extends RefCounted
## Reasons to come back, all offline and keyed to the phone's date: one daily siege that is the
## same for everyone, three daily tasks and a chest at 10, 20 and 30 stars in each chapter.

## Gold for the first daily siege win of a day, plus a bonus per day of the streak.
const DAILY_PAY: int = 100
const STREAK_PAY: int = 25
const STREAK_CAP: int = 5
## Extra Gold per star of the day's first win.
const DAILY_STAR_PAY: int = 20
## The daily siege is built on a level between these, so it is never a boss's or a beginner's.
const DAILY_FROM: int = 10
const DAILY_TO: int = 79
## Days from one forgiven day to the next, so the streak forgives one missed day in any seven.
const FORGIVE_EVERY: int = 7
## The daily twists. Each week plays all seven, in its own order.
enum Twist { IRON, TIMBER, GALE, BARE, LONG, TALL, CLOCK }
const TWISTS: int = 7
## Rival aim noise and player turns for the daily siege, the same for every twist but CLOCK.
const DAILY_AIM: float = 9.0
const DAILY_PAR: int = 6
const CLOCK_TURNS: int = 8
const LONG_DISTANCE: float = 23.0
## Gold for each finished daily task, and how many tasks a day brings.
const TASK_PAY: int = 40
const TASKS_PER_DAY: int = 3
## Each task: its id and how many it needs.
const TASKS: Dictionary = {
	"win": 2,
	"crit": 3,
	"power": 2,
	"build": 4,
	"safe": 1,
	"par": 1,
	"tank": 1,
	"daily": 1,
}
## Stars needed in a chapter for each chest, and the Gold inside.
const CHEST_STARS: Array[int] = [10, 20, 30]
const CHEST_PAY: Array[int] = [150, 200, 300]


## Days since 1 January 1970 for a date dictionary with year, month and day.
static func day_number(date: Dictionary) -> int:
	var d: Dictionary = {"year": int(date["year"]), "month": int(date["month"]), "day": int(date["day"]), "hour": 12, "minute": 0, "second": 0}
	return int(Time.get_unix_time_from_datetime_dict(d) / 86400)


static func today() -> int:
	return day_number(Time.get_date_dict_from_system())


## The level the day's siege is built on, the same for every player.
static func daily_index(day: int, per: int = 10) -> int:
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = hash("siege-daily-%d" % day)
	var i: int = rng.randi_range(DAILY_FROM, DAILY_TO)
	# Boss levels keep their twist for the campaign.
	return i - 1 if i % per == per - 1 else i


## The day's twist. Weeks are shuffled so no twist comes twice in a row.
static func twist(day: int) -> int:
	var week: int = floori(float(day) / float(TWISTS))
	return _week_twists(week)[posmod(day, TWISTS)]


static func _week_twists(week: int) -> Array[int]:
	var out: Array[int] = _shuffled(week)
	if out[0] == _shuffled(week - 1)[-1]:
		out[0] = out[1]
		out[1] = _shuffled(week - 1)[-1]
	return out


static func _shuffled(week: int) -> Array[int]:
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = hash("siege-twists-%d" % week)
	var out: Array[int] = []
	for t: int in TWISTS:
		out.insert(rng.randi_range(0, out.size()), t)
	return out


## The three powers everyone brings that day. Empty on a day without powers.
static func daily_powers(day: int) -> Array[int]:
	var out: Array[int] = []
	if twist(day) == Twist.BARE:
		return out
	var pool: Array[int] = ShotKind.opened(ShotKind.LAST_CHAPTER)
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = hash("siege-powers-%d" % day)
	while out.size() < ShotKind.LOADOUT:
		out.append(pool.pop_at(rng.randi_range(0, pool.size() - 1)))
	out.sort()
	return out


## The day's battle: a copy of its level with the day's wind, rival and twist.
static func daily_level(bal: SiegeBalance, day: int) -> SiegeLevel:
	var lv: SiegeLevel = bal.levels[mini(daily_index(day, bal.levels_per_chapter), bal.levels.size() - 1)].duplicate()
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = hash("siege-daily-wind-%d" % day)
	var side: float = -1.0 if rng.randf() < 0.5 else 1.0
	lv.seed = day
	lv.wind = side * rng.randf_range(0.3, 0.8)
	lv.gust = 0.5
	lv.distance = minf(lv.distance, 18.0)
	lv.new_kind = -1
	lv.turn_limit = 0
	lv.rival_toughness = 1.0
	lv.ai_aim_error = DAILY_AIM
	lv.ai_power_error = DAILY_AIM * 0.01
	lv.par_turns = DAILY_PAR
	match twist(day):
		Twist.IRON:
			_only(lv, [SiegeLevelPlan.IRON])
		Twist.TIMBER:
			_only(lv, [SiegeLevelPlan.WOOD, SiegeLevelPlan.BEAM])
		Twist.GALE:
			lv.wind = side * rng.randf_range(1.5, 2.0)
			lv.gust = 1.4
		Twist.BARE:
			lv.player_shots = PackedInt32Array()
			lv.rival_shots = PackedInt32Array()
		Twist.LONG:
			lv.distance = LONG_DISTANCE
		Twist.TALL:
			var stack: PackedInt32Array = PackedInt32Array([SiegeLevelPlan.STONE, SiegeLevelPlan.STONE,
					SiegeLevelPlan.WOOD, SiegeLevelPlan.STONE, SiegeLevelPlan.WOOD, SiegeLevelPlan.WOOD])
			lv.player_start = stack
			lv.rival_start = stack.duplicate()
		Twist.CLOCK:
			lv.turn_limit = CLOCK_TURNS
			lv.par_turns = DAILY_PAR - 1
	return lv


## Both sides start with and build only these kinds.
static func _only(lv: SiegeLevel, kinds: Array[int]) -> void:
	lv.player_kinds = PackedInt32Array(kinds)
	lv.rival_kinds = PackedInt32Array(kinds)
	lv.player_start = _cycle(kinds, lv.player_start.size())
	lv.rival_start = _cycle(kinds, lv.rival_start.size())


static func _cycle(kinds: Array[int], count: int) -> PackedInt32Array:
	var out: PackedInt32Array = PackedInt32Array()
	for i: int in count:
		out.append(kinds[i % kinds.size()])
	return out


## True when a day missed just before `day` can be forgiven. `forgiven` is the last one that was.
static func can_forgive(forgiven: int, day: int) -> bool:
	return forgiven < 0 or day - 1 - forgiven >= FORGIVE_EVERY


## True when yesterday was missed and winning today would still save the streak.
static func at_risk(last_day: int, streak: int, day: int, forgiven: int) -> bool:
	return streak > 0 and last_day >= 0 and last_day == day - 2 and can_forgive(forgiven, day)


## Streak after a daily win today, given the last day won, the streak then and the last day forgiven.
static func streak_after(last_day: int, streak: int, day: int, forgiven: int = -1) -> int:
	if last_day == day:
		return maxi(streak, 1)
	if last_day == day - 1 or at_risk(last_day, streak, day, forgiven):
		return streak + 1
	return 1


## The streak as it stands today: it holds through today, so a win yesterday still counts, and so
## does one the day before when the missed day can be forgiven.
static func streak_now(last_day: int, streak: int, day: int, forgiven: int = -1) -> int:
	return streak if last_day >= day - 1 or at_risk(last_day, streak, day, forgiven) else 0


static func daily_pay(streak: int, stars: int = 0) -> int:
	return DAILY_PAY + STREAK_PAY * (clampi(streak, 1, STREAK_CAP) - 1) + DAILY_STAR_PAY * stars


## The result as text to share: the date, the twist, a mark per shot and how it went.
static func share_text(day: int, card: Dictionary) -> String:
	var date: Dictionary = Time.get_datetime_dict_from_unix_time(day * 86400)
	var marks: String = ""
	for m: Variant in card.get("marks", []):
		marks += Str.SHARE_MARKS[clampi(int(m), 0, Str.SHARE_MARKS.size() - 1)]
	var stars: int = clampi(int(card.get("stars", 0)), 0, 3)
	return Str.SHARE % [int(date["day"]), Str.MONTHS[int(date["month"]) - 1], int(date["year"]), Str.TWIST_NAMES[twist(day)],
			"★".repeat(stars) + "☆".repeat(3 - stars), marks, card_line(card)]


## "4 shots, 1 block lost, try 2".
static func card_line(card: Dictionary) -> String:
	var shots: int = (card.get("marks", []) as Array).size()
	var lost: int = int(card.get("lost", 0))
	var tries: int = maxi(1, int(card.get("tries", 1)))
	return ", ".join(PackedStringArray([Str.CARD_SHOT if shots == 1 else Str.CARD_SHOTS % shots,
			Str.CARD_LOST_ONE if lost == 1 else Str.CARD_LOST % lost,
			Str.CARD_FIRST_TRY if tries == 1 else Str.CARD_TRY % tries]))


## The day's three tasks. Tank and power tasks wait until the player has them.
static func tasks_for(day: int, has_tanks: bool, has_powers: bool) -> Array[String]:
	var pool: Array[String] = []
	for id: String in TASKS.keys():
		if id == "tank" and not has_tanks:
			continue
		if id == "power" and not has_powers:
			continue
		pool.append(id)
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = hash("siege-tasks-%d" % day)
	var out: Array[String] = []
	while out.size() < TASKS_PER_DAY and not pool.is_empty():
		out.append(pool.pop_at(rng.randi_range(0, pool.size() - 1)))
	return out


## What one finished battle adds to each task.
static func gains(game: SiegeGame, daily: bool) -> Dictionary:
	var won: bool = game.state == SiegeGame.State.WON
	return {
		"win": 1 if won else 0,
		"crit": game.crits_landed,
		"power": game.powers_fired,
		"build": game.blocks_built,
		"safe": 1 if won and game.player_blocks_lost == 0 else 0,
		"par": 1 if won and game.turns <= game.level.par_turns else 0,
		"tank": 1 if won and game.tank != TankKind.FIELD else 0,
		"daily": 1 if won and daily else 0,
	}


## Chests a chapter's stars have earned, as indices into CHEST_STARS.
static func chests_earned(stars: int) -> Array[int]:
	var out: Array[int] = []
	for i: int in CHEST_STARS.size():
		if stars >= CHEST_STARS[i]:
			out.append(i)
	return out
