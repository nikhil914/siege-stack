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
	var kind: int = ShotKind.BALL
	## Blocks struck by the shot or its pieces, and blocks broken (Firepot blasts included).
	var hits: int = 0
	var broken: int = 0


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
## Power charges left per side, indexed by ShotKind. Empty for a side with no powers.
var shots: Array[PackedInt32Array] = [PackedInt32Array(), PackedInt32Array()]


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
	shots = [level.player_shots.duplicate(), level.rival_shots.duplicate()]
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


func launch_velocity(side: int, angle_deg: float, power: float, kind: int = ShotKind.BALL) -> Vector2:
	var a: float = deg_to_rad(clampf(angle_deg, bal.min_angle, bal.max_angle))
	var speed: float = lerpf(bal.min_speed, bal.max_speed, clampf(power, 0.0, 1.0)) * ShotKind.SPEED[kind]
	return Vector2(cos(a) * facing(side), sin(a)) * speed


## Gravity and wind as a shot of this kind feels them.
func shot_gravity(kind: int) -> float:
	return bal.gravity * ShotKind.GRAVITY[kind]


func shot_wind(kind: int) -> float:
	return wind * ShotKind.WIND[kind]


## Power charges a side has left of a kind. -1 for the Ball, which never runs out.
func charges(side: int, kind: int) -> int:
	if kind == ShotKind.BALL:
		return -1
	var c: PackedInt32Array = shots[side]
	return c[kind] if kind > 0 and kind < c.size() else 0


func can_use(side: int, kind: int) -> bool:
	return kind == ShotKind.BALL or charges(side, kind) > 0


## True when the level gives this side any power shots at all.
func has_powers(side: int) -> bool:
	return not (level.player_shots if side == PLAYER else level.rival_shots).is_empty()


## Flies the shot through the current wind. Only the opposing tower can be hit.
## A kind the side has no charge for flies as a Ball.
func plan_shot(side: int, angle_deg: float, power: float, max_points: int = -1, kind: int = ShotKind.BALL) -> SiegeShot:
	var k: int = kind if can_use(side, kind) else ShotKind.BALL
	var s: SiegeShot = SiegeShot.new()
	s.shooter = side
	s.kind = k
	var pos: Vector2 = towers[side].cannon_pos()
	var vel: Vector2 = launch_velocity(side, angle_deg, power, k)
	s.velocity = vel
	var target: SiegeTower = towers[other(side)]
	var limit: int = bal.max_steps if max_points < 0 else mini(max_points, bal.max_steps)
	var rects: Array[Rect2] = []
	for i: int in target.blocks.size():
		rects.append(target.block_rect(i).grow(bal.shot_radius))
	var keep: Rect2 = target.keep_rect().grow(bal.shot_radius)
	_fly(s, pos, vel, limit, rects, keep, k == ShotKind.SPLITTER)
	return s


func _fly(s: SiegeShot, pos: Vector2, vel: Vector2, limit: int, rects: Array[Rect2], keep: Rect2, split: bool) -> void:
	var bound: float = level.distance * 1.5 + 6.0
	var g: float = shot_gravity(s.kind)
	var w: float = shot_wind(s.kind)
	s.points.append(pos)
	for i: int in limit:
		var rising: bool = vel.y > 0.0
		vel.x += w * bal.step
		vel.y -= g * bal.step
		pos += vel * bal.step
		s.points.append(pos)
		if split and rising and vel.y <= 0.0:
			_split(s, pos, vel, limit - i - 1, rects, keep)
			return
		var idx: int = _hit_rect(rects, pos)
		if idx >= 0:
			s.hit = SiegeShot.Hit.BLOCK
			s.index = idx
			s.end = pos
			return
		if keep.has_point(pos):
			s.hit = SiegeShot.Hit.KEEP
			s.end = pos
			return
		if pos.y <= 0.0:
			s.hit = SiegeShot.Hit.GROUND
			s.end = Vector2(pos.x, 0.0)
			return
		if absf(pos.x) > bound:
			break
	s.hit = SiegeShot.Hit.MISS
	s.end = pos


## Breaks a Splitter into its fan of pieces at the top of its arc. The middle piece flies on
## exactly as the whole shot would have, so aiming a Splitter is aiming its middle piece.
func _split(s: SiegeShot, pos: Vector2, vel: Vector2, left: int, rects: Array[Rect2], keep: Rect2) -> void:
	var mid: int = ShotKind.PIECES / 2
	for j: int in ShotKind.PIECES:
		var p: SiegeShot = SiegeShot.new()
		p.shooter = s.shooter
		p.kind = s.kind
		p.velocity = vel.rotated(deg_to_rad(float(j - mid) * ShotKind.SPREAD))
		_fly(p, pos, p.velocity, left, rects, keep, false)
		s.pieces.append(p)
	var lead: SiegeShot = s.pieces[mid]
	s.hit = lead.hit
	s.index = lead.index
	s.end = lead.end


func _hit_rect(rects: Array[Rect2], p: Vector2) -> int:
	for i: int in range(rects.size() - 1, -1, -1):
		if rects[i].has_point(p):
			return i
	return -1


func shot_damage(side: int, kind: int = ShotKind.BALL) -> float:
	return bal.base_damage * (1.0 + bal.damage_per_weight * towers[side].weight()) * ShotKind.DAMAGE[kind]


func shot_push(side: int, kind: int = ShotKind.BALL) -> float:
	var shooter: float = 1.0 + bal.push_per_weight * towers[side].weight()
	var target: float = 1.0 + bal.sway_per_weight * towers[other(side)].weight()
	return bal.base_push * shooter * target * facing(side) * ShotKind.PUSH[kind]


## Fires for the side whose turn it is and ends the turn.
func fire(angle_deg: float, power: float, kind: int = ShotKind.BALL) -> Outcome:
	return resolve_shot(plan_shot(turn, angle_deg, power, -1, kind))


## Applies a shot planned with plan_shot this turn, then ends the turn.
func resolve_shot(s: SiegeShot) -> Outcome:
	var o: Outcome = Outcome.new()
	o.side = s.shooter
	o.shot = s
	if state != State.PLAYING or s.shooter != turn:
		return o
	o.kind = s.kind
	if s.kind != ShotKind.BALL and charges(s.shooter, s.kind) > 0:
		shots[s.shooter][s.kind] -= 1
	# A Splitter that hits before it splits strikes as a plain Ball.
	var stats: int = ShotKind.BALL if s.kind == ShotKind.SPLITTER and s.pieces.is_empty() else s.kind
	var dmg: float = shot_damage(s.shooter, stats)
	var shove: float = shot_push(s.shooter, stats)
	var target: SiegeTower = towers[other(s.shooter)]
	# Pieces were flown against the tower as it stood, so follow the blocks they struck, not indices.
	var struck: Array[SiegeTower.Block] = []
	for h: SiegeShot in s.strikes():
		var ok: bool = h.hit == SiegeShot.Hit.BLOCK and h.index >= 0 and h.index < target.blocks.size()
		struck.append(target.blocks[h.index] if ok else null)
	for b: SiegeTower.Block in struck:
		var idx: int = target.blocks.find(b) if b != null else -1
		if idx < 0:
			continue
		o.hits += 1
		o.damage += dmg
		if o.push == 0.0:
			o.push = shove
		o.broken += strike(s.shooter, target, idx, stats)
		o.topples.append_array(target.settle())
	o.broke = o.broken > 0
	if other(s.shooter) == PLAYER:
		player_blocks_lost += o.broken
	_count_losses(other(s.shooter), o.topples)
	_end_turn()
	return o


## Pushes and damages block `idx` of `target` as one strike of a `kind` shot from `side`, without
## settling the tower. Returns how many blocks broke. The AI runs this on copies of towers.
func strike(side: int, target: SiegeTower, idx: int, kind: int) -> int:
	var dmg: float = shot_damage(side, kind)
	var broken: int = 0
	target.push(idx, shot_push(side, kind))
	if kind == ShotKind.FIREPOT:
		# The block above first, so idx stays right; a broken block below shifts it down.
		if idx + 1 < target.blocks.size() and target.damage(idx + 1, dmg * ShotKind.BLAST):
			broken += 1
		if idx - 1 >= 0 and target.damage(idx - 1, dmg * ShotKind.BLAST):
			broken += 1
			idx -= 1
	if target.damage(idx, dmg):
		broken += 1
	return broken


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
