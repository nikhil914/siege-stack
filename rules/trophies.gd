class_name Trophies
extends RefCounted
## What playing earns: crowns and banners to wear, and achievements. Nothing here is random,
## costs Gold or changes a battle. Everything is worked out from the save, so progress made
## before this existed counts too.

## Every entry is [id, fact, goal]: it is earned once facts()[fact] reaches the goal.
const CROWNS: Array = [
	["leaf", "captains", 1],
	["spike", "captains", 3],
	["jewel", "captains", 5],
	["star", "captains", 7],
	["sun", "captains", 10],
	["flame", "streak", 3],
	["moon", "streak", 7],
	["bolt", "run", 8],
]
const BANNERS: Array = [
	["chevron", "captains", 2],
	["cross", "captains", 4],
	["stripes", "captains", 6],
	["tower", "captains", 8],
	["waves", "captains", 9],
	["rays", "streak", 5],
	["swords", "run", 5],
	["diamonds", "run", 12],
]
const FEATS: Array = [
	["first_win", "levels", 1],
	["ten_keeps", "levels", 10],
	["halfway", "levels", 50],
	["kingdom", "levels", 100],
	["polish", "threes", 5],
	["perfectionist", "threes", 25],
	["star_keeper", "stars", 150],
	["every_star", "stars", 300],
	["captain", "captains", 1],
	["five_captains", "captains", 5],
	["two_days", "streak", 2],
	["week", "streak", 7],
	["march", "run", 3],
	["long_march", "run", 10],
	["chest", "chests", 1],
	["tinker", "upgrades", 3],
	["master", "best_gear", Armory.MAX_LEVEL],
	["full_yard", "tanks", TankKind.COUNT],
	["tasks", "tasks", 10],
	["untouched", "untouched", 1],
]
## A win without losing a block counts from this level on, as the first ones are gentle.
const UNTOUCHED_FROM: int = 5


static func key(kind: String, id: String) -> String:
	return "%s:%s" % [kind, id]


## Every entry as {key, kind, id, fact, goal}, crowns first.
static func all() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for group: Array in [["crown", CROWNS], ["banner", BANNERS], ["feat", FEATS]]:
		for e: Array in group[1]:
			out.append({"key": key(group[0], e[0]), "kind": group[0], "id": e[0], "fact": e[1], "goal": e[2]})
	return out


## The numbers entries are measured by, read from save data.
static func facts(data: Dictionary, levels_per_chapter: int) -> Dictionary:
	var f: Dictionary = {"levels": 0, "threes": 0, "stars": 0, "captains": 0, "upgrades": 0, "best_gear": 1}
	var stars: Dictionary = data.get("stars", {})
	for level: Variant in stars:
		var n: int = int(stars[level])
		if n <= 0:
			continue
		f["levels"] += 1
		f["stars"] += n
		f["threes"] += int(n >= 3)
		f["captains"] += int((int(str(level)) + 1) % levels_per_chapter == 0)
	var gear: Dictionary = data.get("gear", {})
	for id: Variant in gear:
		f["upgrades"] += maxi(0, int(gear[id]) - 1)
		f["best_gear"] = maxi(f["best_gear"], int(gear[id]))
	f["streak"] = maxi(int(data.get("streak_best", 0)), int(data.get("daily_streak", 0)))
	f["run"] = int(data.get("run_best", 0))
	f["chests"] = (data.get("chests", []) as Array).size()
	f["tanks"] = (data.get("tanks", []) as Array).size()
	f["tasks"] = int(data.get("tasks_done", 0))
	f["untouched"] = int(data.get("untouched", 0))
	return f


## Keys the facts have earned that are not in `owned` yet.
static func due(known: Dictionary, owned: Array) -> Array[String]:
	var out: Array[String] = []
	for e: Dictionary in all():
		if not owned.has(e["key"]) and int(known.get(e["fact"], 0)) >= int(e["goal"]):
			out.append(e["key"])
	return out
