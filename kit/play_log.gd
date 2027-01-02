class_name PlayLog
extends RefCounted
## Notes on how play went, for testers to share by hand. They stay in the save file; nothing is
## sent unless the player shares the text. Times count seconds with the game open.

const SHOT: String = "first_shot"
const WIN: String = "first_win"


static func fresh() -> Dictionary:
	return {"played": 0.0, SHOT: -1.0, WIN: -1.0, "last": -1, "won": {}, "lost": {}}


## A log read from a save, with anything missing or broken put right.
static func clean(v: Variant) -> Dictionary:
	var out: Dictionary = fresh()
	if not v is Dictionary:
		return out
	for key: String in ["played", SHOT, WIN, "last"]:
		var n: Variant = (v as Dictionary).get(key)
		if n is int or n is float:
			out[key] = int(n) if key == "last" else float(n)
	for key: String in ["won", "lost"]:
		var d: Variant = (v as Dictionary).get(key)
		if d is Dictionary:
			out[key] = d
	return out


## Notes the time of a first, once.
static func first(log: Dictionary, what: String) -> bool:
	if float(log[what]) >= 0.0:
		return false
	log[what] = float(log["played"])
	return true


static func result(log: Dictionary, level: int, won: bool) -> void:
	log["last"] = level
	var per: Dictionary = log["won" if won else "lost"]
	per[str(level)] = int(per.get(str(level), 0)) + 1


static func text(log: Dictionary, version: String) -> String:
	var lines: PackedStringArray = PackedStringArray([
		Str.LOG_HEAD % version,
		Str.LOG_PLAYED % clock(float(log["played"])),
		Str.LOG_SHOT % clock(float(log[SHOT])),
		Str.LOG_WIN % clock(float(log[WIN])),
		Str.LOG_LAST % (str(int(log["last"]) + 1) if int(log["last"]) >= 0 else "-"),
	])
	var lost: Dictionary = log["lost"]
	var keys: Array = lost.keys()
	keys.sort_custom(func(a: Variant, b: Variant) -> bool: return int(str(a)) < int(str(b)))
	var parts: PackedStringArray = PackedStringArray()
	for k: Variant in keys:
		parts.append(Str.LOG_LOSS % [int(str(k)) + 1, int(lost[k])])
	lines.append(Str.LOG_LOSSES % (", ".join(parts) if not parts.is_empty() else "-"))
	return "\n".join(lines)


static func clock(seconds: float) -> String:
	if seconds < 0.0:
		return "-"
	return "%d:%02d" % [int(seconds) / 60, int(seconds) % 60]
