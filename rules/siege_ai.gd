class_name SiegeAI
extends RefCounted
## Picks the rival's action for the current turn.
##
## The rival builds while its tower is short or leaning, otherwise it picks the
## block on the other tower whose hit would do the most harm, solves a shot for
## it in the current wind and then spoils that shot with the level's aim noise.
## Every roll comes from a generator seeded by the level seed and the turn, so
## the same position always gets the same answer.

## Above this lean a sharp rival tries to steady its own tower before firing.
const DANGER_LEAN: float = 0.6
## A sloppy rival only notices its tower leaning this late.
const CARELESS_LEAN: float = 0.9
## Launch angles tried when solving a shot, in degrees.
const ANGLES: Array[float] = [20.0, 30.0, 40.0, 50.0, 60.0, 70.0]
## Steps of the binary search on power.
const POWER_STEPS: int = 12
## Candidate x values tried across the allowed range for a build.
const BUILD_SPOTS: int = 7
## How many of the best targets get an aiming attempt.
const TARGET_TRIES: int = 3
## Most flights confirmed with plan_shot in one decision, to keep the rival quick on phones.
const FLIGHT_BUDGET: int = 3
## How much a focused rival favours the top or the bottom of the other tower when ranking targets.
const FOCUS_PULL: float = 6.0
## A power shot is only worth a charge when its best hit beats the Ball's by this much.
const POWER_MARGIN: float = 0.5
## Fields at least this long get the Splitter, whose fan of pieces forgives long-range aim.
const SPLIT_RANGE: float = 18.0

enum Focus { HARM, CROWN, BASE }

var game: SiegeGame
var rng: RandomNumberGenerator = RandomNumberGenerator.new()
## Noise and habits, read from the level. Change them after creating to play another style.
var aim_error: float = 0.0
var power_error: float = 0.0
var build_bias: float = 0.0
var target_height: int = 0
var focus: Focus = Focus.HARM
## Lean above which the rival builds a counterweight.
var danger_lean: float = DANGER_LEAN
var _flights: int = 0
## Kind of shot being aimed; flights are solved with its speed, gravity and wind.
var _kind: int = ShotKind.BALL
var _rects: Array[Rect2] = []
var _keep: Rect2 = Rect2()
var _span: Vector2 = Vector2.ZERO


func _init(g: SiegeGame) -> void:
	game = g
	aim_error = g.level.ai_aim_error
	power_error = g.level.ai_power_error
	build_bias = g.level.ai_build_bias
	target_height = g.level.ai_target_height
	focus = clampi(g.level.ai_focus, 0, Focus.BASE) as Focus
	danger_lean = lerpf(CARELESS_LEAN, DANGER_LEAN, skill())


## 0 for the sloppiest rival, 1 for the sharpest, judged from its aim noise.
func skill() -> float:
	return clampf((9.0 - aim_error) / 6.0, 0.0, 1.0)


## Returns {"action": "build", "kind": int, "x": float} or, once it has built this turn,
## {"action": "fire", "angle": float, "power": float, "shot": int} where shot is a ShotKind.
func decide() -> Dictionary:
	var side: int = game.turn
	rng.seed = _seed_for(side)
	var me: SiegeTower = game.towers[side]
	var want_height: bool = me.block_count() < target_height and rng.randf() < build_bias
	var lean: float = me.lean_ratio()
	if not game.built and not (side == SiegeGame.RIVAL and game.no_build) and (want_height or lean > danger_lean):
		var b: Dictionary = best_build(side, _pick_kind(side))
		if not b.is_empty():
			var steadier: bool = float(b["lean"]) < lean - 0.05
			if want_height or steadier:
				return {"action": "build", "kind": int(b["kind"]), "x": float(b["x"])}
	var shot: int = pick_shot(side)
	var aim: Vector2 = best_shot(side, shot)
	var angle: float = aim.x + rng.randfn(0.0, aim_error)
	var power: float = aim.y + rng.randfn(0.0, power_error)
	angle = clampf(angle, game.bal.min_angle, game.bal.max_angle)
	power = clampf(power, 0.0, 1.0)
	return {"action": "fire", "angle": angle, "power": power, "shot": shot}


## Which shot to fire: the Splitter on a long field, otherwise a Boulder, Firepot or Kite when
## its best hit clearly beats the Ball's, otherwise the Ball.
func pick_shot(side: int) -> int:
	if not game.has_powers(side):
		return ShotKind.BALL
	if game.can_use(side, ShotKind.SPLITTER) and game.level.distance >= SPLIT_RANGE:
		return ShotKind.SPLITTER
	var best: int = ShotKind.BALL
	var bar: float = _best_value(side, ShotKind.BALL) + POWER_MARGIN
	for k: int in [ShotKind.BOULDER, ShotKind.FIREPOT, ShotKind.KITE]:
		if not game.can_use(side, k):
			continue
		var v: float = _best_value(side, k)
		if v > bar:
			bar = v
			best = k
	return best


func _best_value(side: int, kind: int) -> float:
	var best: float = 0.0
	for i: int in game.towers[game.other(side)].blocks.size():
		best = maxf(best, hit_value(side, i, kind))
	return best


func _seed_for(side: int) -> int:
	return game.level.seed * 7919 + game.turns * 131 + side * 17 + 1


## Heavier kinds come up more often when the level gives the rival a steady hand.
func _pick_kind(side: int) -> int:
	var kinds: PackedInt32Array = game.kinds(side)
	if kinds.is_empty():
		return -1
	var sharp: float = skill()
	var weights: PackedFloat32Array = PackedFloat32Array()
	var total: float = 0.0
	for k: int in kinds:
		var w: float = 1.0 + game.bal.blocks[k].weight * sharp
		weights.append(w)
		total += w
	var roll: float = rng.randf() * total
	for i: int in kinds.size():
		roll -= weights[i]
		if roll <= 0.0:
			return kinds[i]
	return kinds[-1]


## The legal spot for this kind (or, failing that, any allowed kind) that leaves the
## tower leaning least. Empty when nothing can be built.
## Returns {"kind": int, "x": float, "lean": float}.
func best_build(side: int, kind: int = -1) -> Dictionary:
	var order: Array[int] = []
	if kind >= 0:
		order.append(kind)
	for k: int in game.kinds(side):
		if not order.has(k):
			order.append(k)
	for k: int in order:
		var b: Dictionary = _best_spot(side, k)
		if not b.is_empty():
			return b
	return {}


func _best_spot(side: int, kind: int) -> Dictionary:
	if kind < 0 or kind >= game.bal.blocks.size():
		return {}
	var t: SiegeTower = game.towers[side]
	var def: BlockDef = game.bal.blocks[kind]
	var r: Vector2 = t.place_range(def)
	var best: Dictionary = {}
	for i: int in BUILD_SPOTS:
		var x: float = lerpf(r.x, r.y, float(i) / float(BUILD_SPOTS - 1))
		if not t.can_place(def, x):
			continue
		var copy: SiegeTower = t.duplicate_tower()
		copy.insert_block(def, x)
		var lean: float = copy.lean_ratio()
		if best.is_empty() or lean < float(best["lean"]) - 0.0001:
			best = {"kind": kind, "x": x, "lean": lean}
	return best


## How much a clean hit on block `index` of the other tower would hurt it.
func hit_value(side: int, index: int, kind: int = ShotKind.BALL) -> float:
	var foe: SiegeTower = game.towers[game.other(side)].duplicate_tower()
	var broke: bool = game.strike(side, foe, index, kind) > 0
	var fell: Array[SiegeTower.Topple] = foe.settle()
	if not foe.has_crown():
		return 100.0
	var lost: int = 0
	for f: SiegeTower.Topple in fell:
		lost += f.blocks.size()
	var v: float = float(lost) * 4.0 + foe.lean_ratio() * 3.0
	if broke:
		v += 1.5
	if kind == ShotKind.FIREPOT:
		# The blast wears down the neighbours too, which pays off on later turns.
		v += 0.6 * float(mini(index, 1) + mini(foe.blocks.size() - 1 - index, 1))
	# With nothing else to choose between, lower blocks move more of the stack.
	v += 0.3 * (1.0 - float(index) / float(maxi(1, foe.blocks.size())))
	return v


## Extra ranking weight for block `index` of a tower with `count` blocks, by the rival's focus.
func focus_bonus(index: int, count: int) -> float:
	if focus == Focus.HARM or count < 2:
		return 0.0
	var height: float = float(index) / float(count - 1)
	return FOCUS_PULL * (height if focus == Focus.CROWN else 1.0 - height)


## Angle and power (before noise) for the best shot of this kind at the other tower.
func best_shot(side: int, kind: int = ShotKind.BALL) -> Vector2:
	_begin_aiming(side, kind)
	var foe: SiegeTower = game.towers[game.other(side)]
	var ranked: Array = []
	for i: int in foe.blocks.size():
		ranked.append([hit_value(side, i, kind) + focus_bonus(i, foe.blocks.size()), i])
	ranked.sort_custom(func(a: Array, b: Array) -> bool: return a[0] > b[0])
	var fallback: Vector2 = Vector2(-1.0, -1.0)
	for n: int in mini(TARGET_TRIES, ranked.size()):
		var idx: int = ranked[n][1]
		var found: Dictionary = _aim_at(side, idx)
		if found.is_empty():
			continue
		if bool(found["exact"]):
			return found["aim"]
		if fallback.x < 0.0:
			fallback = found["aim"]
	if fallback.x >= 0.0:
		return fallback
	return Vector2(45.0, 0.6)


## Solves angle and power that land a shot on block `index` of the other tower.
## Returns {"aim": Vector2(angle, power), "exact": bool} where exact means the planned
## shot hits that very block; otherwise it hits some other block. Empty if no angle works.
## Angles are tried in an order shuffled by the rival's generator, so its arcs vary.
func aim_at(side: int, index: int, kind: int = ShotKind.BALL) -> Dictionary:
	_begin_aiming(side, kind)
	return _aim_at(side, index)


## Caches the target tower's outline so candidate flights can be checked without plan_shot.
func _begin_aiming(side: int, kind: int) -> void:
	_kind = kind if game.can_use(side, kind) else ShotKind.BALL
	_flights = FLIGHT_BUDGET
	var foe: SiegeTower = game.towers[game.other(side)]
	var grow: float = game.bal.shot_radius
	_rects.clear()
	var y: float = game.bal.keep_height
	for b: SiegeTower.Block in foe.blocks:
		_rects.append(Rect2(b.x - b.def.width * 0.5, y, b.def.width, b.def.height).grow(grow))
		y += b.def.height
	_keep = foe.keep_rect().grow(grow)
	_span = Vector2(_keep.position.x, _keep.end.x)
	for r: Rect2 in _rects:
		_span = Vector2(minf(_span.x, r.position.x), maxf(_span.y, r.end.x))


func _aim_at(side: int, index: int) -> Dictionary:
	var foe: SiegeTower = game.towers[game.other(side)]
	var target: Vector2 = foe.block_rect(index).get_center()
	var order: Array[float] = ANGLES.duplicate()
	for i: int in range(order.size() - 1, 0, -1):
		var j: int = rng.randi_range(0, i)
		var tmp: float = order[i]
		order[i] = order[j]
		order[j] = tmp
	var near: Vector2 = Vector2(-1.0, -1.0)
	for angle: float in order:
		var p: float = _solve_power(side, angle, target)
		if p < 0.0:
			continue
		var hit: int = _quick_hit(side, angle, p)
		if hit < 0:
			continue
		if hit == index and _flights > 0:
			# Confirm with the real flight before trusting it.
			_flights -= 1
			var s: SiegeShot = game.plan_shot(side, angle, p, -1, _kind)
			if s.hit == SiegeShot.Hit.BLOCK and s.index == index:
				return {"aim": Vector2(angle, p), "exact": true}
		if near.x < 0.0:
			near = Vector2(angle, p)
	if near.x >= 0.0:
		return {"aim": near, "exact": false}
	return {}


## Which block of the other tower a flight hits, or -1. Steps exactly like plan_shot but
## only tests the tower while the shot is over it.
func _quick_hit(side: int, angle: float, power: float) -> int:
	var bal: SiegeBalance = game.bal
	var pos: Vector2 = game.towers[side].cannon_pos()
	var vel: Vector2 = game.launch_velocity(side, angle, power, _kind)
	var bound: float = game.level.distance * 1.5 + 6.0
	var w: float = game.shot_wind(_kind, side)
	var g: float = game.shot_gravity(_kind, side)
	for i: int in bal.max_steps:
		vel.x += w * bal.step
		vel.y -= g * bal.step
		pos += vel * bal.step
		if pos.x >= _span.x and pos.x <= _span.y:
			for k: int in range(_rects.size() - 1, -1, -1):
				if _rects[k].has_point(pos):
					return k
			if _keep.has_point(pos):
				return -1
		if pos.y <= 0.0 or absf(pos.x) > bound:
			return -1
	return -1


## Power for which the flight passes through `target` at this angle, or -1.
func _solve_power(side: int, angle: float, target: Vector2) -> float:
	var lo: float = 0.0
	var hi: float = 1.0
	if _height_at(side, angle, hi, target.x) < target.y:
		return -1.0
	if _height_at(side, angle, lo, target.x) > target.y:
		return lo
	for i: int in POWER_STEPS:
		var mid: float = (lo + hi) * 0.5
		if _height_at(side, angle, mid, target.x) < target.y:
			lo = mid
		else:
			hi = mid
	return (lo + hi) * 0.5


## Height of the flight where it first reaches x. plan_shot steps with constant wind and
## gravity, so after n steps the offset is n*dt*v + a*dt*dt*n*(n+1)/2; this solves that for n.
## Returns a large negative number when the shot never gets there.
func _height_at(side: int, angle: float, power: float, x: float) -> float:
	var bal: SiegeBalance = game.bal
	var start: Vector2 = game.towers[side].cannon_pos()
	var vel: Vector2 = game.launch_velocity(side, angle, power, _kind)
	var dt: float = bal.step
	var dist: float = x - start.x
	var qa: float = game.shot_wind(_kind, side) * dt * dt * 0.5
	var qb: float = vel.x * dt + qa
	var n: float = -1.0
	if absf(qa) < 0.0000001:
		if absf(qb) > 0.0000001:
			n = dist / qb
	else:
		var disc: float = qb * qb + 4.0 * qa * dist
		if disc < 0.0:
			return -1000.0
		var root: float = sqrt(disc)
		var n1: float = (-qb + root) / (2.0 * qa)
		var n2: float = (-qb - root) / (2.0 * qa)
		n = n1 if n1 >= 0.0 and (n2 < 0.0 or n1 < n2) else n2
	if n < 0.0 or n > float(bal.max_steps):
		return -1000.0
	return start.y + n * dt * vel.y - game.shot_gravity(_kind, side) * dt * dt * n * (n + 1.0) * 0.5
