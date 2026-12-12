extends SceneTree
## Writes res://data/balance.tres. Run: godot --headless --path . -s res://tools/make_data.gd

## title, colour, width, height, weight, hp
const BLOCKS: Array = [
	["Wood", "#c08a52", 1.8, 0.55, 1.0, 2.5],
	["Stone", "#9aa3ad", 1.6, 0.55, 2.0, 4.0],
	["Iron", "#5d6b7a", 1.3, 0.55, 3.0, 6.0],
]
const CROWN: Array = ["Crown", "#f2c14e", 1.0, 0.7, 1.0, 8.0]

## title, distance, wind, gust, player_start, rival_start, rival_kinds,
## aim_error, power_error, build_bias, target_height, par, seed
const LEVELS: Array = [
	["Green Meadow", 13.0, 0.0, 0.0, [1, 0], [0, 0, 0], [0], 15.0, 0.15, 0.5, 3, 10, 101],
	["Iron Fort", 15.0, 0.4, 0.5, [1, 1], [2, 2, 1], [1, 2], 8.0, 0.08, 0.35, 4, 7, 404],
	["Riverbank", 15.0, 0.0, 0.5, [0, 0, 1], [1, 0, 0], [0, 1], 8.5, 0.085, 0.4, 4, 9, 202],
	["Windy Ridge", 16.0, -0.8, 0.6, [1, 0], [0, 1, 0], [0, 1], 9.0, 0.09, 0.35, 4, 10, 303],
	["Long Field", 20.0, 0.0, 0.8, [0, 1], [1, 1, 0], [0, 1, 2], 5.0, 0.05, 0.25, 4, 10, 505],
	["Storm Peak", 18.0, 1.2, 1.4, [1, 0, 1], [1, 1, 0, 1], [0, 1, 2], 4.0, 0.04, 0.2, 4, 8, 606],
]


## Battle numbers written over the SiegeBalance defaults.
const TUNING: Dictionary = {
	"base_damage": 1.0,
	"damage_per_weight": 0.08,
	"base_push": 0.16,
	"push_per_weight": 0.04,
	"sway_per_weight": 0.05,
}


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
	var bal: SiegeBalance = SiegeBalance.new()
	for b: Array in BLOCKS:
		bal.blocks.append(_def(b))
	bal.crown = _def(CROWN)
	for key: String in TUNING:
		bal.set(key, TUNING[key])
	for l: Array in LEVELS:
		var lv: SiegeLevel = SiegeLevel.new()
		lv.title = l[0]
		lv.distance = l[1]
		lv.wind = l[2]
		lv.gust = l[3]
		lv.player_start = PackedInt32Array(l[4])
		lv.rival_start = PackedInt32Array(l[5])
		lv.rival_kinds = PackedInt32Array(l[6])
		lv.ai_aim_error = l[7]
		lv.ai_power_error = l[8]
		lv.ai_build_bias = l[9]
		lv.ai_target_height = l[10]
		lv.par_turns = l[11]
		lv.seed = l[12]
		bal.levels.append(lv)
	print("err %d" % ResourceSaver.save(bal, "res://data/balance.tres"))
	quit()
