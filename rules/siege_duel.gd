class_name SiegeDuel
extends RefCounted
## Two players on one phone. Both sides get the same tower, blocks and powers, and meet the same
## wind from their own point of view. A match is a small Dictionary kept in memory only: the
## setup, rounds won by each side, the round number and a seed.

const SHORT: float = 14.0
const LONG: float = 20.0
const GUST: float = 1.2
## Campaign levels whose sky each field borrows.
const BACKDROP_SHORT: int = 2
const BACKDROP_LONG: int = 42
const START: Array[int] = [SiegeLevelPlan.STONE, SiegeLevelPlan.STONE, SiegeLevelPlan.WOOD]
const KINDS: Array[int] = [SiegeLevelPlan.WOOD, SiegeLevelPlan.STONE, SiegeLevelPlan.IRON, SiegeLevelPlan.BEAM]
## One charge of each for both sides.
const POWERS: Array[int] = [ShotKind.BOULDER, ShotKind.FIREPOT, ShotKind.SPLITTER]
## Extra blocks under the crown of whoever goes second, to make up for the first shot.
const SECOND_BLOCKS: int = 1


static func fresh(long: bool, windy: bool, best_of: int, match_seed: int) -> Dictionary:
	return {"long": long, "windy": windy, "best_of": best_of, "wins": [0, 0], "round": 1, "seed": match_seed}


## Blue opens the first round, then the sides take turns to open.
static func first(duel: Dictionary) -> int:
	return (int(duel["round"]) - 1) % 2


static func level(duel: Dictionary) -> SiegeLevel:
	var lv: SiegeLevel = SiegeLevel.new()
	lv.seed = int(duel["seed"]) + int(duel["round"]) * 101
	lv.distance = LONG if duel["long"] else SHORT
	lv.wind = 0.0
	lv.gust = GUST if duel["windy"] else 0.0
	lv.player_start = PackedInt32Array(START)
	lv.rival_start = PackedInt32Array(START)
	lv.player_kinds = PackedInt32Array(KINDS)
	lv.rival_kinds = PackedInt32Array(KINDS)
	var shots: PackedInt32Array = PackedInt32Array()
	shots.resize(ShotKind.COUNT)
	for k: int in POWERS:
		shots[k] = 1
	lv.player_shots = shots
	lv.rival_shots = shots.duplicate()
	return lv


## A battle for this round, ready to play.
static func game(bal: SiegeBalance, duel: Dictionary) -> SiegeGame:
	var g: SiegeGame = SiegeGame.new(bal, level(duel))
	g.duel = true
	g.first = first(duel)
	g.chapter = ShotKind.LAST_CHAPTER
	g.start()
	return g


## The match after a round won by `side`.
static func scored(duel: Dictionary, side: int) -> Dictionary:
	var next: Dictionary = duel.duplicate(true)
	next["wins"][side] += 1
	next["round"] = int(duel["round"]) + 1
	return next


## The side that has won the match, or -1 while it goes on.
static func winner(duel: Dictionary) -> int:
	for side: int in 2:
		if int(duel["wins"][side]) * 2 > int(duel["best_of"]):
			return side
	return -1
