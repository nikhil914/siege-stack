class_name SiegeGame
extends RefCounted
## One battle. Index 0 is the player (left tower), 1 the rival (right tower).
## On each turn a side either builds one block or fires one shot.

enum State { PLAYING, WON, LOST }

const PLAYER: int = 0
const RIVAL: int = 1


## What one action did, for the view to animate.
class Outcome:
	extends RefCounted
	var side: int = 0
	var shot: SiegeShot
	var built: bool = false
	var damage: float = 0.0
	var push: float = 0.0
	var broke: bool = false
	var topples: Array[SiegeTower.Topple] = []


var bal: SiegeBalance
var level: SiegeLevel
var towers: Array[SiegeTower] = []
var rng: RandomNumberGenerator = RandomNumberGenerator.new()
var state: State = State.PLAYING
var turn: int = PLAYER
## Player turns taken so far.
var turns: int = 0
var wind: float = 0.0
var player_blocks_lost: int = 0
var end_text: String = ""


func _init(balance: SiegeBalance, lvl: SiegeLevel) -> void:
	bal = balance
	level = lvl


func start() -> void:
	rng.seed = level.seed
	towers.clear()
	var left: SiegeTower = SiegeTower.new(bal, -level.distance * 0.5, -1)
	left.setup(level.player_start)
	var right: SiegeTower = SiegeTower.new(bal, level.distance * 0.5, 1)
	right.setup(level.rival_start)
	if level.rival_toughness != 1.0:
		for b: SiegeTower.Block in right.blocks:
			if b.def != bal.crown:
				b.fortify(level.rival_toughness)
	towers.append(left)
	towers.append(right)
	state = State.PLAYING
	turn = PLAYER
	turns = 0
	player_blocks_lost = 0
	end_text = ""
	_roll_wind()


## Player turns before the battle is lost.
func max_turns() -> int:
	return level.turn_limit if level.turn_limit > 0 else bal.max_turns


func other(side: int) -> int:
	return 1 - side


## Shots from the left tower fly right and from the right tower fly left.
func facing(side: int) -> float:
	return 1.0 if side == PLAYER else -1.0


func kinds(side: int) -> PackedInt32Array:
	return level.player_kinds if side == PLAYER else level.rival_kinds


func launch_velocity(side: int, angle_deg: float, power: float) -> Vector2:
	var a: float = deg_to_rad(clampf(angle_deg, bal.min_angle, bal.max_angle))
	var speed: float = lerpf(bal.min_speed, bal.max_speed, clampf(power, 0.0, 1.0))
	return Vector2(cos(a) * facing(side), sin(a)) * speed


## Flies the shot through the current wind. Only the opposing tower can be hit.
func plan_shot(side: int, angle_deg: float, power: float, max_points: int = -1) -> SiegeShot:
	var s: SiegeShot = SiegeShot.new()
	s.shooter = side
	var pos: Vector2 = towers[side].cannon_pos()
	var vel: Vector2 = launch_velocity(side, angle_deg, power)
	s.velocity = vel
	var target: SiegeTower = towers[other(side)]
	var limit: int = bal.max_steps if max_points < 0 else mini(max_points, bal.max_steps)
	var bound: float = level.distance * 1.5 + 6.0
	var rects: Array[Rect2] = []
	for i: int in target.blocks.size():
		rects.append(target.block_rect(i).grow(bal.shot_radius))
	var keep: Rect2 = target.keep_rect().grow(bal.shot_radius)
	s.points.append(pos)
	for i: int in limit:
		vel.x += wind * bal.step
		vel.y -= bal.gravity * bal.step
		pos += vel * bal.step
		s.points.append(pos)
		var idx: int = _hit_rect(rects, pos)
		if idx >= 0:
			s.hit = SiegeShot.Hit.BLOCK
			s.index = idx
			s.end = pos
			return s
		if keep.has_point(pos):
			s.hit = SiegeShot.Hit.KEEP
			s.end = pos
			return s
		if pos.y <= 0.0:
			s.hit = SiegeShot.Hit.GROUND
			s.end = Vector2(pos.x, 0.0)
			return s
		if absf(pos.x) > bound:
			break
	s.hit = SiegeShot.Hit.MISS
	s.end = pos
	return s


func _hit_rect(rects: Array[Rect2], p: Vector2) -> int:
	for i: int in range(rects.size() - 1, -1, -1):
		if rects[i].has_point(p):
			return i
	return -1


func shot_damage(side: int) -> float:
	return bal.base_damage * (1.0 + bal.damage_per_weight * towers[side].weight())


func shot_push(side: int) -> float:
	var shooter: float = 1.0 + bal.push_per_weight * towers[side].weight()
	var target: float = 1.0 + bal.sway_per_weight * towers[other(side)].weight()
	return bal.base_push * shooter * target * facing(side)


## Fires for the side whose turn it is and ends the turn.
func fire(angle_deg: float, power: float) -> Outcome:
	return resolve_shot(plan_shot(turn, angle_deg, power))


## Applies a shot planned with plan_shot this turn, then ends the turn.
func resolve_shot(s: SiegeShot) -> Outcome:
	var o: Outcome = Outcome.new()
	o.side = s.shooter
	o.shot = s
	if state != State.PLAYING or s.shooter != turn:
		return o
	if s.hit == SiegeShot.Hit.BLOCK:
		var target: SiegeTower = towers[other(s.shooter)]
		o.damage = shot_damage(s.shooter)
		o.push = shot_push(s.shooter)
		target.push(s.index, o.push)
		o.broke = target.damage(s.index, o.damage)
		o.topples = target.settle()
		if o.broke and other(s.shooter) == PLAYER:
			player_blocks_lost += 1
		_count_losses(other(s.shooter), o.topples)
	_end_turn()
	return o


## Builds for the side whose turn it is and ends the turn. Fails without using the turn if the spot is not allowed.
func build(kind: int, x: float) -> Outcome:
	var o: Outcome = Outcome.new()
	o.side = turn
	if state != State.PLAYING or not kinds(turn).has(kind):
		return o
	var def: BlockDef = bal.blocks[kind]
	var t: SiegeTower = towers[turn]
	if not t.can_place(def, x):
		return o
	t.insert_block(def, x)
	o.built = true
	_end_turn()
	return o


func _count_losses(side: int, topples: Array[SiegeTower.Topple]) -> void:
	if side != PLAYER:
		return
	for t: SiegeTower.Topple in topples:
		for b: SiegeTower.Block in t.blocks:
			if b.def != bal.crown:
				player_blocks_lost += 1


func _end_turn() -> void:
	if not towers[RIVAL].has_crown():
		state = State.WON
		end_text = "The rival's crown is down."
		return
	if not towers[PLAYER].has_crown():
		state = State.LOST
		end_text = "Your crown fell."
		return
	if turn == PLAYER:
		turns += 1
		if turns >= max_turns():
			state = State.LOST
			end_text = "Out of turns."
			return
	turn = other(turn)
	_roll_wind()


func _roll_wind() -> void:
	wind = level.wind + rng.randf_range(-level.gust, level.gust)


func stars() -> int:
	if state != State.WON:
		return 0
	var s: int = 1
	if turns <= level.par_turns:
		s += 1
	if player_blocks_lost == 0:
		s += 1
	return s


func result_text() -> String:
	if state == State.WON:
		var parts: PackedStringArray = PackedStringArray([end_text, "Won in %d turns (par %d)." % [turns, level.par_turns]])
		if player_blocks_lost == 0:
			parts.append("Your tower lost no blocks.")
		return " ".join(parts)
	return end_text
