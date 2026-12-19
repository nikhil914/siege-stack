class_name SiegeDaily
extends RefCounted
## Reasons to come back, all offline and keyed to the phone's date: one daily siege, three daily
## tasks and a chest at 10, 20 and 30 stars in each chapter.

## Gold for the first daily siege win of a day, plus a bonus per day of the streak.
const DAILY_PAY: int = 100
const STREAK_PAY: int = 25
const STREAK_CAP: int = 5
## The daily siege is picked from the newest levels the player has reached.
const DAILY_REACH: int = 15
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


## The day's level index, from the newest levels reached. The same all day.
static func daily_index(day: int, newest: int) -> int:
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = hash("siege-daily-%d" % day)
	return rng.randi_range(maxi(0, newest - DAILY_REACH), maxi(newest, 0))


## A copy of the day's level with its own wind and its own rival dice.
static func daily_level(bal: SiegeBalance, day: int, index: int) -> SiegeLevel:
	var lv: SiegeLevel = bal.levels[clampi(index, 0, bal.levels.size() - 1)].duplicate()
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = hash("siege-daily-wind-%d" % day)
	lv.seed = day
	lv.wind = rng.randf_range(-1.0, 1.0) * maxf(absf(lv.wind), 0.6)
	lv.gust = maxf(lv.gust, 0.3)
	return lv


## Streak after a daily win today, given the last day won and the streak then.
static func streak_after(last_day: int, streak: int, day: int) -> int:
	if last_day == day:
		return maxi(streak, 1)
	if last_day == day - 1:
		return streak + 1
	return 1


## The streak as it stands today: it holds through today, so a win yesterday still counts.
static func streak_now(last_day: int, streak: int, day: int) -> int:
	return streak if last_day >= day - 1 else 0


static func daily_pay(streak: int) -> int:
	return DAILY_PAY + STREAK_PAY * (clampi(streak, 1, STREAK_CAP) - 1)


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
