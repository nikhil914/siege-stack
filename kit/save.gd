extends Node
## Versioned JSON save in user://save.json. Older saves are migrated on load.

signal changed

const PATH: String = "user://save.json"
const VERSION: int = 5

var data: Dictionary = {}
## Seconds played since the log last took them in.
var _played: float = 0.0


func _ready() -> void:
	load_data()


static func defaults() -> Dictionary:
	return {
		"version": VERSION,
		"stars": {},
		"sound": true,
		"music": true,
		"haptics": true,
		"reduce_motion": DisplayServer.accessibility_should_reduce_animation(),
		"shake": true,
		"crew_speech": true,
		"fine_aim": true,
		"tutorial_done": false,
		"lessons": [],
		"log": PlayLog.fresh(),
		"last_level": 0,
		"gold": 0,
		"gear": {},
		"loadout": [],
		"tanks": [TankKind.FIELD],
		"tank": TankKind.FIELD,
		"daily_won": -1,
		"daily_streak": 0,
		"daily_forgiven": -1,
		"daily_card": {},
		"losses": {},
		"run": {},
		"run_best": 0,
		"daily_pick_day": -1,
		"daily_pick": 0,
		"task_day": -1,
		"task_ids": [],
		"task_progress": {},
		"task_paid": [],
		"chests": [],
		"trophies": [],
		"crown": "",
		"banner": "",
		"streak_best": 0,
		"tasks_done": 0,
		"untouched": 0,
		"update_later_code": 0,
		"update_later_at": 0,
		"update_immediate_code": 0,
	}


## Brings a parsed save of any older version up to the current one. Unknown keys are kept.
static func migrate(old: Dictionary) -> Dictionary:
	var d: Dictionary = defaults()
	d.merge(old, true)
	var from: int = int(old.get("version", 1))
	if from < 2:
		# Players from 1.0 have already learned the controls if they won a battle.
		var stars: Dictionary = d.get("stars", {})
		d["tutorial_done"] = not stars.is_empty()
		var last: int = 0
		for key: Variant in stars.keys():
			last = maxi(last, int(str(key)))
		d["last_level"] = last
	if not (old.get("lessons") is Array):
		# Players who have already won a battle know the game.
		var won: Variant = d.get("stars", {})
		d["lessons"] = Lessons.ALL.duplicate() if won is Dictionary and not won.is_empty() else []
	d["log"] = PlayLog.clean(old.get("log"))
	if not (d["gear"] is Dictionary):
		d["gear"] = {}
	if not (d["loadout"] is Array):
		d["loadout"] = []
	var owned: Array = []
	if d["tanks"] is Array:
		for t: Variant in d["tanks"]:
			if (t is int or t is float) and int(t) >= 0 and int(t) < TankKind.COUNT and not owned.has(int(t)):
				owned.append(int(t))
	if not owned.has(TankKind.FIELD):
		owned.push_front(TankKind.FIELD)
	d["tanks"] = owned
	d["tank"] = int(d["tank"]) if (d["tank"] is int or d["tank"] is float) and owned.has(int(d["tank"])) else TankKind.FIELD
	for key: String in ["daily_won", "daily_streak", "daily_pick_day", "daily_pick", "task_day",
			"streak_best", "tasks_done", "untouched",
			"update_later_code", "update_later_at", "update_immediate_code"]:
		if not (d[key] is int or d[key] is float):
			d[key] = defaults()[key]
		d[key] = int(d[key])
	if not (d["daily_forgiven"] is int or d["daily_forgiven"] is float):
		d["daily_forgiven"] = -1
	d["daily_forgiven"] = int(d["daily_forgiven"])
	d["streak_best"] = maxi(d["streak_best"], d["daily_streak"])
	d["tasks_done"] = maxi(d["tasks_done"], (d["task_paid"] as Array).size() if d["task_paid"] is Array else 0)
	for key: String in ["crown", "banner"]:
		d[key] = str(d[key]) if d[key] is String else ""
	d["run"] = SiegeRun.clean(d["run"])
	if not (d["losses"] is Dictionary):
		d["losses"] = {}
	d["run_best"] = maxi(0, int(d["run_best"])) if (d["run_best"] is int or d["run_best"] is float) else 0
	if not (d["daily_card"] is Dictionary):
		d["daily_card"] = {}
	for key: String in ["task_ids", "task_paid", "chests", "trophies"]:
		if not (d[key] is Array):
			d[key] = []
	if not (d["task_progress"] is Dictionary):
		d["task_progress"] = {}
	d["gold"] = maxi(0, int(d["gold"])) if (d["gold"] is int or d["gold"] is float) else 0
	d["version"] = VERSION
	return d


func load_data() -> void:
	data = defaults()
	if not FileAccess.file_exists(PATH):
		return
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(PATH))
	if parsed is Dictionary:
		data = migrate(parsed)


func _process(delta: float) -> void:
	_played += delta


func flush() -> void:
	_count_time()
	var f: FileAccess = FileAccess.open(PATH, FileAccess.WRITE)
	if f == null:
		push_warning("Save: cannot write %s" % PATH)
		return
	f.store_string(JSON.stringify(data))
	f.close()
	changed.emit()


func get_value(key: String, fallback: Variant = null) -> Variant:
	return data.get(key, fallback)


func set_value(key: String, value: Variant) -> void:
	data[key] = value
	flush()


## The player put off this app version at this time, in Unix seconds.
func set_update_later(version_code: int, at: int) -> void:
	data["update_later_code"] = version_code
	data["update_later_at"] = at
	flush()


func stars(level: int) -> int:
	var all: Dictionary = data.get("stars", {})
	return int(all.get(str(level), 0))


func set_stars(level: int, value: int) -> void:
	var all: Dictionary = data.get("stars", {})
	if value > stars(level):
		all[str(level)] = value
		data["stars"] = all
		flush()


## Losses in a row on a level.
func losses(level: int) -> int:
	return int((data.get("losses", {}) as Dictionary).get(str(level), 0))


## Counts a finished battle on a level: a loss adds one, a win clears the count.
func count_result(level: int, won: bool) -> void:
	var all: Dictionary = data.get("losses", {})
	if won and not all.erase(str(level)):
		return
	if not won:
		all[str(level)] = losses(level) + 1
	data["losses"] = all
	flush()


func total_stars() -> int:
	var total: int = 0
	var all: Dictionary = data.get("stars", {})
	for v: Variant in all.values():
		total += int(v)
	return total


func is_unlocked(level: int) -> bool:
	return level == 0 or stars(level - 1) > 0


## The level Continue opens: the first open level not yet won, else the last one played.
func next_level(count: int) -> int:
	for i: int in count:
		if is_unlocked(i) and stars(i) == 0:
			return i
	return clampi(int(data.get("last_level", 0)), 0, maxi(count - 1, 0))


func has_progress() -> bool:
	return total_stars() > 0 or int(data.get("last_level", 0)) > 0


func set_last_level(level: int) -> void:
	if int(data.get("last_level", -1)) != level:
		set_value("last_level", level)


func gold() -> int:
	return int(data.get("gold", 0))


func add_gold(n: int) -> void:
	set_value("gold", maxi(0, gold() + n))


## Armory levels by item id, for SiegeGame.gear.
func gear() -> Dictionary:
	var g: Variant = data.get("gear", {})
	return (g as Dictionary).duplicate() if g is Dictionary else {}


func gear_level(id: String) -> int:
	return clampi(int(gear().get(id, 1)), 1, Armory.MAX_LEVEL)


## Buys the next level of an Armory item. False at the top level or when Gold is short.
func upgrade(id: String) -> bool:
	var lvl: int = gear_level(id)
	var price: int = Armory.cost(lvl)
	if lvl >= Armory.MAX_LEVEL or gold() < price:
		return false
	var g: Dictionary = gear()
	g[id] = lvl + 1
	data["gear"] = g
	data["gold"] = gold() - price
	flush()
	return true


## Powers picked to bring into battles, as ShotKind values.
func loadout() -> Array:
	var out: Array = []
	var v: Variant = data.get("loadout", [])
	if v is Array:
		for k: Variant in v:
			out.append(int(k))
	return out


func set_loadout(kinds: Array) -> void:
	set_value("loadout", kinds.duplicate())


func owns_tank(tank: int) -> bool:
	var v: Variant = data.get("tanks", [])
	if v is Array:
		for t: Variant in v:
			if int(t) == tank:
				return true
	return tank == TankKind.FIELD


func owned_tank_count() -> int:
	var n: int = 0
	for t: int in TankKind.COUNT:
		if owns_tank(t):
			n += 1
	return n


## The tank picked for battle. Falls back to the Field Tank if the pick is not owned.
func tank() -> int:
	var t: int = int(data.get("tank", TankKind.FIELD))
	return t if t >= 0 and t < TankKind.COUNT and owns_tank(t) else TankKind.FIELD


func set_tank(t: int) -> void:
	if owns_tank(t):
		set_value("tank", t)


## Buys a tank once its chapter is open and Gold covers it. Picks it straight away.
func buy_tank(t: int, chapter: int) -> bool:
	if t < 0 or t >= TankKind.COUNT or owns_tank(t) or not TankKind.is_open(t, chapter):
		return false
	if gold() < TankKind.PRICE[t]:
		return false
	var owned: Array = data.get("tanks", []).duplicate() if data.get("tanks", []) is Array else []
	owned.append(t)
	data["tanks"] = owned
	data["gold"] = gold() - TankKind.PRICE[t]
	data["tank"] = t
	flush()
	return true


func sound_on() -> bool:
	return bool(data.get("sound", true))


func music_on() -> bool:
	return bool(data.get("music", true))


func haptics_on() -> bool:
	return bool(data.get("haptics", true))


func crew_speech_on() -> bool:
	return bool(data.get("crew_speech", true))


func fine_aim_on() -> bool:
	return bool(data.get("fine_aim", true))


func shake_on() -> bool:
	return bool(data.get("shake", true))


func reduce_motion_on() -> bool:
	return bool(data.get("reduce_motion", false))


func tutorial_done() -> bool:
	return bool(data.get("tutorial_done", false))


func lesson_seen(id: String) -> bool:
	return (data.get("lessons", []) as Array).has(id)


func learn(id: String) -> void:
	if not lesson_seen(id):
		set_value("lessons", (data.get("lessons", []) as Array) + [id])


## Plays the tutorial and every lesson again.
func reset_tutorial() -> void:
	data["lessons"] = []
	set_value("tutorial_done", false)


# --- Play log ---


func play_log() -> Dictionary:
	if not data.get("log") is Dictionary:
		data["log"] = PlayLog.fresh()
	return data["log"]


func _count_time() -> void:
	var log: Dictionary = play_log()
	log["played"] = float(log["played"]) + _played
	_played = 0.0


func log_first(what: String) -> void:
	_count_time()
	if PlayLog.first(play_log(), what):
		flush()


func log_result(level: int, won: bool) -> void:
	PlayLog.result(play_log(), level, won)
	if won:
		log_first(PlayLog.WIN)
	flush()


# --- Daily siege, tasks and chests ---


func daily_won_today(day: int) -> bool:
	return int(data.get("daily_won", -1)) == day


func daily_streak(day: int) -> int:
	return SiegeDaily.streak_now(int(data.get("daily_won", -1)), int(data.get("daily_streak", 0)), day, int(data.get("daily_forgiven", -1)))


## The streak a win today would make.
func daily_streak_next(day: int) -> int:
	return SiegeDaily.streak_after(int(data.get("daily_won", -1)), int(data.get("daily_streak", 0)), day, int(data.get("daily_forgiven", -1)))


## True when yesterday was missed and a win today still keeps the streak.
func daily_at_risk(day: int) -> bool:
	return SiegeDaily.at_risk(int(data.get("daily_won", -1)), int(data.get("daily_streak", 0)), day, int(data.get("daily_forgiven", -1)))


## The day's result card: tries so far and, once won, the first win's stars, blocks lost and marks.
func daily_card(day: int) -> Dictionary:
	var c: Variant = data.get("daily_card", {})
	return c if c is Dictionary and int((c as Dictionary).get("day", -1)) == day else {"day": day, "tries": 0}


## Records a finished daily siege. The first win of the day fills the card, pays its Gold and
## moves the streak on; later battles that day change nothing. Returns the Gold paid.
func finish_daily(day: int, won: bool, stars_won: int, lost: int, marks: Array) -> int:
	if daily_won_today(day):
		return 0
	var card: Dictionary = daily_card(day)
	card["tries"] = int(card.get("tries", 0)) + 1
	data["daily_card"] = card
	var pay: int = 0
	if won:
		card["stars"] = stars_won
		card["lost"] = lost
		card["marks"] = marks.duplicate()
		var streak: int = daily_streak_next(day)
		if daily_at_risk(day):
			data["daily_forgiven"] = day - 1
		data["daily_won"] = day
		data["daily_streak"] = streak
		data["streak_best"] = maxi(int(data.get("streak_best", 0)), streak)
		pay = SiegeDaily.daily_pay(streak, stars_won)
		data["gold"] = gold() + pay
	flush()
	return pay


## The day's tasks, rolled on the first look each day.
func tasks(day: int, has_tanks: bool, has_powers: bool) -> Array[String]:
	if int(data.get("task_day", -1)) != day:
		data["task_day"] = day
		data["task_ids"] = SiegeDaily.tasks_for(day, has_tanks, has_powers)
		data["task_progress"] = {}
		data["task_paid"] = []
		flush()
	var out: Array[String] = []
	for id: Variant in data.get("task_ids", []):
		out.append(str(id))
	return out


func task_progress(id: String) -> int:
	var p: Variant = data.get("task_progress", {})
	return mini(int((p as Dictionary).get(id, 0)), int(SiegeDaily.TASKS.get(id, 1))) if p is Dictionary else 0


## Adds a battle's gains to today's tasks and pays each one that just finished.
## Returns the ids that finished.
func add_task_gains(day: int, gains: Dictionary, has_tanks: bool, has_powers: bool) -> Array[String]:
	var done: Array[String] = []
	var ids: Array[String] = tasks(day, has_tanks, has_powers)
	var p: Dictionary = data.get("task_progress", {})
	var paid: Array = data.get("task_paid", [])
	for id: String in ids:
		p[id] = int(p.get(id, 0)) + int(gains.get(id, 0))
		if not paid.has(id) and int(p[id]) >= int(SiegeDaily.TASKS[id]):
			paid.append(id)
			done.append(id)
	data["task_progress"] = p
	data["task_paid"] = paid
	data["tasks_done"] = int(data.get("tasks_done", 0)) + done.size()
	data["gold"] = gold() + SiegeDaily.TASK_PAY * done.size()
	flush()
	return done


func chest_open(chapter: int, index: int) -> bool:
	return (data.get("chests", []) as Array).has("%d:%d" % [chapter, index])


## Opens every chest a chapter's stars have earned and pays them. Returns the Gold paid.
func open_chests(chapter: int, stars: int) -> int:
	var pay: int = 0
	var opened: Array = data.get("chests", [])
	for i: int in SiegeDaily.chests_earned(stars):
		var key: String = "%d:%d" % [chapter, i]
		if not opened.has(key):
			opened.append(key)
			pay += SiegeDaily.CHEST_PAY[i]
	if pay > 0:
		data["chests"] = opened
		data["gold"] = gold() + pay
		flush()
	return pay


## Stars won in one chapter.
func chapter_stars(chapter: int, per: int) -> int:
	var total: int = 0
	for i: int in range(chapter * per, (chapter + 1) * per):
		total += stars(i)
	return total


# --- Trophies ---


func has_trophy(key: String) -> bool:
	return (data.get("trophies", []) as Array).has(key)


## Grants everything play has earned so far. Returns the keys that are new.
func claim_trophies(levels_per_chapter: int) -> Array[String]:
	var owned: Array = data.get("trophies", [])
	var fresh: Array[String] = Trophies.due(Trophies.facts(data, levels_per_chapter), owned)
	if not fresh.is_empty():
		owned.append_array(fresh)
		data["trophies"] = owned
		flush()
	return fresh


## The crown or banner worn, or "" for the plain one.
func worn(kind: String) -> String:
	var id: String = str(data.get(kind, ""))
	return id if has_trophy(Trophies.key(kind, id)) else ""


func wear(kind: String, id: String) -> void:
	if id == "" or has_trophy(Trophies.key(kind, id)):
		set_value(kind, id)


# --- Siege Run ---


## The run in progress, or an empty Dictionary.
func siege_run() -> Dictionary:
	var v: Variant = data.get("run", {})
	return v if v is Dictionary else {}


## Most rounds won in one run.
func run_best() -> int:
	return int(data.get("run_best", 0))


func start_run(run_seed: int) -> void:
	set_value("run", SiegeRun.fresh(run_seed))


## Moves the run on after winning its round and pays for it. Returns the Gold paid.
func win_run_round() -> int:
	var now: Dictionary = siege_run()
	if now.is_empty():
		return 0
	var round_no: int = SiegeRun.round_of(now)
	var pay: int = SiegeRun.pay(round_no)
	var next: Dictionary = SiegeRun.won(now)
	if round_no > run_best():
		next["record"] = true
	data["run"] = next
	data["run_best"] = maxi(run_best(), round_no)
	data["gold"] = gold() + pay
	flush()
	return pay


func take_boon(id: String) -> void:
	set_value("run", SiegeRun.take(siege_run(), id))


func end_run() -> void:
	set_value("run", {})
