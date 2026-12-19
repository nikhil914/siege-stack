extends Node
## Versioned JSON save in user://save.json. Older saves are migrated on load.

signal changed

const PATH: String = "user://save.json"
const VERSION: int = 4

var data: Dictionary = {}


func _ready() -> void:
	load_data()


static func defaults() -> Dictionary:
	return {
		"version": VERSION,
		"stars": {},
		"sound": true,
		"haptics": true,
		"reduce_motion": DisplayServer.accessibility_should_reduce_animation(),
		"shake": true,
		"crew_speech": true,
		"tutorial_done": false,
		"last_level": 0,
		"gold": 0,
		"gear": {},
		"loadout": [],
		"tanks": [TankKind.FIELD],
		"tank": TankKind.FIELD,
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


func flush() -> void:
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


func stars(level: int) -> int:
	var all: Dictionary = data.get("stars", {})
	return int(all.get(str(level), 0))


func set_stars(level: int, value: int) -> void:
	var all: Dictionary = data.get("stars", {})
	if value > stars(level):
		all[str(level)] = value
		data["stars"] = all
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


func haptics_on() -> bool:
	return bool(data.get("haptics", true))


func crew_speech_on() -> bool:
	return bool(data.get("crew_speech", true))


func shake_on() -> bool:
	return bool(data.get("shake", true))


func reduce_motion_on() -> bool:
	return bool(data.get("reduce_motion", false))


func tutorial_done() -> bool:
	return bool(data.get("tutorial_done", false))
