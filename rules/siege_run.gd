class_name SiegeRun
extends RefCounted
## Siege Run: one battle after another until the player loses. Every win offers three boons that
## last for the run, and every round is harder than the last. A run is a small Dictionary, so it
## saves between battles: seed, round, boons, the boons on offer and whether it has set a new best.

## Campaign level that must be open first.
const OPENS_AT: int = 10
const OFFER: int = 3
const BOSS_EVERY: int = 5
## How often one boon can be taken. With this cap the rival always outgrows the player in the end.
const MAX_STACK: int = 3
const BOONS: Array[String] = ["blocks", "crown", "ball", "shove", "steady", "guide", "charge", "calm", "taller", "sapper"]

## What one stack of each boon does, applied in SiegeGame.
const BLOCK_HP: float = 0.2
const CROWN_HP: float = 2.0
const BALL_DAMAGE: float = 0.2
const SHOVE: float = 0.12
const STEADY: float = 0.15
const GUIDE: float = 0.3
const CALM: float = 0.7
const SAPPER: float = 0.88

## Rounds climb the campaign this many levels at a time, from FIRST_LEVEL.
const FIRST_LEVEL: int = 11
const LEVELS_A_ROUND: int = 7
const SPREAD: int = 3
## Growth a round on top of the level's own difficulty.
## The rival starts sloppier than the level's own, then sharpens.
const AIM_START: float = 1.3
const AIM_A_ROUND: float = 0.92
const AIM_FLOOR: float = 1.5
const TOUGH_A_ROUND: float = 1.05
const MIGHT_A_ROUND: float = 1.06

## Gold for winning a round.
const PAY: int = 20
const PAY_A_ROUND: int = 5


static func fresh(run_seed: int) -> Dictionary:
	return {"seed": run_seed, "round": 1, "boons": {}, "offer": []}


static func round_of(run: Dictionary) -> int:
	return maxi(1, int(run.get("round", 1)))


static func boons(run: Dictionary) -> Dictionary:
	var b: Variant = run.get("boons", {})
	return b if b is Dictionary else {}


static func is_boss(round_no: int) -> bool:
	return round_no % BOSS_EVERY == 0


static func boss(round_no: int) -> int:
	if not is_boss(round_no):
		return SiegeBoss.NONE
	return [SiegeBoss.WALL, SiegeBoss.REBUILD, SiegeBoss.BARGE][(floori(float(round_no) / float(BOSS_EVERY)) - 1) % 3]


static func pay(round_no: int) -> int:
	return PAY + PAY_A_ROUND * round_no


static func _rng(run: Dictionary, what: String) -> RandomNumberGenerator:
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = hash("run-%s-%d-%d" % [what, int(run.get("seed", 0)), round_of(run)])
	return rng


## The campaign level this round is built on.
static func level_index(run: Dictionary, count: int) -> int:
	var at: int = FIRST_LEVEL + (round_of(run) - 1) * LEVELS_A_ROUND + _rng(run, "level").randi_range(-SPREAD, SPREAD)
	return clampi(at, mini(OPENS_AT, count - 1), count - 1)


## This round's battle: a copy of its level with a sharper, tougher rival.
static func level(bal: SiegeBalance, run: Dictionary) -> SiegeLevel:
	var lv: SiegeLevel = bal.levels[level_index(run, bal.levels.size())].duplicate()
	var past: float = float(round_of(run) - 1)
	lv.seed = _rng(run, "battle").randi_range(1, 1000000)
	lv.new_kind = -1
	lv.turn_limit = 0
	lv.ai_aim_error = maxf(lv.ai_aim_error * AIM_START * pow(AIM_A_ROUND, past), AIM_FLOOR)
	lv.ai_power_error = lv.ai_aim_error * 0.01
	lv.rival_toughness = snappedf(lv.rival_toughness * pow(TOUGH_A_ROUND, past), 0.01)
	return lv


## How much harder the rival's shots hit this round.
static func might(run: Dictionary) -> float:
	return pow(MIGHT_A_ROUND, float(round_of(run) - 1))


## The boons to pick from after a win: up to three different ones that still have room to stack.
static func offer(run: Dictionary) -> Array[String]:
	var pool: Array[String] = []
	for id: String in BOONS:
		if int(boons(run).get(id, 0)) < MAX_STACK:
			pool.append(id)
	var rng: RandomNumberGenerator = _rng(run, "offer")
	var out: Array[String] = []
	while out.size() < OFFER and not pool.is_empty():
		out.append(pool.pop_at(rng.randi_range(0, pool.size() - 1)))
	return out


## The run after winning its round: one round on, with boons to pick.
static func won(run: Dictionary) -> Dictionary:
	var next: Dictionary = run.duplicate(true)
	next["round"] = round_of(run) + 1
	next["offer"] = offer(next)
	return next


## The run with a boon from its offer taken. Unchanged when the boon is not on offer.
static func take(run: Dictionary, id: String) -> Dictionary:
	if not (run.get("offer", []) as Array).has(id):
		return run
	var next: Dictionary = run.duplicate(true)
	var b: Dictionary = boons(next)
	b[id] = int(b.get(id, 0)) + 1
	next["boons"] = b
	next["offer"] = []
	return next


## A run read back from a save, or an empty Dictionary when there is none or it makes no sense.
static func clean(v: Variant) -> Dictionary:
	if not (v is Dictionary) or not (v as Dictionary).has("seed") or not (v["seed"] is int or v["seed"] is float):
		return {}
	var out: Dictionary = fresh(int(v["seed"]))
	var r: Variant = v.get("round", 1)
	out["round"] = maxi(1, int(r)) if r is int or r is float else 1
	var kept: Dictionary = {}
	for id: String in BOONS:
		var n: Variant = boons(v).get(id, 0)
		if (n is int or n is float) and int(n) > 0:
			kept[id] = mini(int(n), MAX_STACK)
	out["boons"] = kept
	var on: Array = []
	if v.get("offer", []) is Array:
		for id: Variant in v.get("offer", []):
			if BOONS.has(id):
				on.append(id)
	out["offer"] = on
	if v.get("record", false) is bool and v.get("record", false):
		out["record"] = true
	return out
