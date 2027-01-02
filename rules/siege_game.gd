class_name SiegeGame
extends RefCounted
## One battle. Index 0 is the player (left tower), 1 the rival (right tower).
## On each turn a side may build one block, then fires one shot, which ends the turn.

enum State { PLAYING, WON, LOST }
## The best a player's shot did, from nothing to felling the crown.
enum Mark { MISS, HIT, BROKE, CROWN }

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
	## With topples: the shove alone was enough, rather than a broken block under them.
	## The shot brought the war banner down.
	var banner: bool = false
	var slid: bool = false
	var kind: int = ShotKind.BALL
	## Blocks struck by the shot or its pieces, and blocks broken (Firepot blasts included).
	var hits: int = 0
	var broken: int = 0
	## Strikes high on a block's face, which shove harder.
	var crits: int = 0
	## Hit points the shield wall lost to this shot.
	var wall: float = 0.0


var bal: SiegeBalance
var level: SiegeLevel
var towers: Array[SiegeTower] = []
## Power shot lent to the player for this battle, or BALL. Set before start().
var loan: int = ShotKind.BALL
## A duel between two people (see SiegeDuel): turns count whole rounds, both sides meet the same
## wind, and `first` opens. Then WON means the left side won and LOST the right. Set before start().
var duel: bool = false
var first: int = PLAYER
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
## True once the side whose turn it is has built this turn.
var built: bool = false
## The player's Armory levels by item id (see Armory). Set before start(); missing items are level 1.
var gear: Dictionary = {}
## Powers the player brings (ShotKind values) and the chapter index of the level. Set before
## start(). With no loadout the player gets the level's own power charges, as the tuning bot does.
var loadout: Array[int] = []
var chapter: int = 0
## The player's Siege Run boons by id, with how many of each (see SiegeRun), and how much harder
## the rival's shots hit. Set before start().
var boons: Dictionary = {}
var rival_might: float = 1.0
## The player's TankKind. Set before start().
var tank: int = TankKind.FIELD
## The boss twist (SiegeBoss), set before start().
var boss: int = SiegeBoss.NONE
var wall_hp: float = 0.0
## The war banner still hangs, and the rival may not build until its next turn is over.
var banner_up: bool = false
var no_build: bool = false
## The rival swapped its bottom two blocks on its last turn.
var swapped: bool = false
var rival_turns: int = 0
## Set when the rival's keep rebuilt or drifted at the end of the last rival turn.
var rebuilt: bool = false
var drifted: float = 0.0
var _barge_dir: float = 1.0
var _barge_at: float = 0.0
## Player stats for daily tasks.
var crits_landed: int = 0
var powers_fired: int = 0
var blocks_built: int = 0
## How each of the player's shots went, for the daily siege's result card.
var marks: Array[int] = []
## True once the player has used the Repair Kit this turn.
var repaired: bool = false


func _init(balance: SiegeBalance, lvl: SiegeLevel) -> void:
	bal = balance
	level = lvl


func start() -> void:
	rng.seed = level.seed
	towers.clear()
	var left: SiegeTower = SiegeTower.new(bal, -level.distance * 0.5, -1)
	var stack: PackedInt32Array = PackedInt32Array()
	stack.resize(boon("taller"))
	stack.fill(SiegeLevelPlan.STONE)
	stack.append_array(level.player_start)
	left.setup(stack)
	var right: SiegeTower = SiegeTower.new(bal, level.distance * 0.5, 1)
	right.setup(level.rival_start)
	var tough: float = level.rival_toughness * pow(SiegeRun.SAPPER, boon("sapper"))
	if tough != 1.0:
		for b: SiegeTower.Block in right.blocks:
			if b.def != bal.crown:
				b.fortify(tough)
	_gear_keep(left)
	if duel:
		_even_out(left if first == RIVAL else right)
	towers.append(left)
	towers.append(right)
	state = State.PLAYING
	turn = first
	turns = 0
	player_blocks_lost = 0
	wall_hp = wall_full()
	banner_up = boss == SiegeBoss.BANNER
	no_build = false
	swapped = false
	rival_turns = 0
	rebuilt = false
	drifted = 0.0
	_barge_dir = 1.0
	_barge_at = 0.0
	crits_landed = 0
	powers_fired = 0
	blocks_built = 0
	marks.clear()
	end_text = ""
	built = false
	shots = [level.player_shots.duplicate(), level.rival_shots.duplicate()]
	repaired = false
	if not loadout.is_empty():
		shots[PLAYER] = ShotKind.loadout_charges(chapter, loadout)
	var mine: PackedInt32Array = shots[PLAYER]
	for k: int in range(1, mine.size()):
		if mine[k] > 0:
			mine[k] += Armory.extra_charges(gear_level(Armory.shot_id(k))) + TankKind.extra_charges(tank, k) + boon("charge")
	if loan != ShotKind.BALL:
		mine.resize(maxi(mine.size(), ShotKind.COUNT))
		mine[loan] = maxi(mine[loan], 1)
	shots[PLAYER] = mine
	_roll_wind()


## Gives the side that goes second its extra blocks.
func _even_out(t: SiegeTower) -> void:
	for i: int in SiegeDuel.SECOND_BLOCKS:
		t.insert_block(bal.blocks[SiegeLevelPlan.WOOD], t.support_x())


## Armory level of an item for the player.
func gear_level(id: String) -> int:
	return clampi(int(gear.get(id, 1)), 1, Armory.MAX_LEVEL)


## How many of a Siege Run boon the player holds.
func boon(id: String) -> int:
	return int(boons.get(id, 0))


## Hit points of the player's blocks against plain ones.
func _block_scale() -> float:
	return Armory.block_hp_mult(gear_level(Armory.KEEP)) * (1.0 + SiegeRun.BLOCK_HP * boon("blocks"))


func _gear_keep(t: SiegeTower) -> void:
	for b: SiegeTower.Block in t.blocks:
		if b.def == bal.crown:
			b.hp += Armory.crown_hp_bonus(gear_level(Armory.KEEP)) + SiegeRun.CROWN_HP * boon("crown")
		else:
			b.boost(_block_scale())


## How much further than plain the player's aim guide reaches.
func guide_mult() -> float:
	return Armory.guide_mult(gear_level(Armory.CANNON)) * TankKind.GUIDE[tank] * (1.0 + SiegeRun.GUIDE * boon("guide"))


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
	var top: float = bal.max_speed * (Armory.speed_mult(gear_level(Armory.CANNON)) * TankKind.SPEED[tank] if side == PLAYER else 1.0)
	var speed: float = lerpf(bal.min_speed, top, clampf(power, 0.0, 1.0)) * ShotKind.SPEED[kind]
	return Vector2(cos(a) * facing(side), sin(a)) * speed


## Gravity and wind as a shot of this kind from this side feels them.
func shot_gravity(kind: int, side: int = RIVAL) -> float:
	return bal.gravity * ShotKind.GRAVITY[kind] * (TankKind.GRAVITY[tank] if side == PLAYER else 1.0)


func shot_wind(kind: int, side: int = RIVAL) -> float:
	return wind * ShotKind.WIND[kind] * (TankKind.WIND[tank] * pow(SiegeRun.CALM, boon("calm")) if side == PLAYER else 1.0)


## Power charges a side has left of a kind. -1 for the Ball, which never runs out.
func charges(side: int, kind: int) -> int:
	if kind == ShotKind.BALL:
		return -1
	var c: PackedInt32Array = shots[side]
	return c[kind] if kind > 0 and kind < c.size() else 0


func can_use(side: int, kind: int) -> bool:
	return kind == ShotKind.BALL or charges(side, kind) > 0


## True when this side has any power shots this battle.
func has_powers(side: int) -> bool:
	var c: PackedInt32Array = shots[side]
	for k: int in range(1, c.size()):
		if c[k] > 0:
			return true
	return false


## Flies the shot through the current wind. Only the opposing tower can be hit.
## A kind the side has no charge for flies as a Ball.
func plan_shot(side: int, angle_deg: float, power: float, max_points: int = -1, kind: int = ShotKind.BALL) -> SiegeShot:
	var k: int = kind if can_use(side, kind) and not ShotKind.is_kit(kind) else ShotKind.BALL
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
	_aim_x = target.cannon_pos().x
	_wall = wall_rect().grow(bal.shot_radius) if side == PLAYER and wall_hp > 0.0 else Rect2()
	_banner = banner_rect().grow(bal.shot_radius) if side == PLAYER and banner_up else Rect2()
	if k == ShotKind.CHAIN:
		s.points.append(pos)
		_split(s, pos, vel, limit, rects, keep, ShotKind.CHAIN_PIECES, ShotKind.CHAIN_SPREAD)
		return s
	_fly(s, pos, vel, limit, rects, keep, k == ShotKind.SPLITTER)
	return s


## Where a Homing Missile steers: the rival's crown when the shot was planned.
var _aim_x: float = 0.0
var _wall: Rect2 = Rect2()
var _banner: Rect2 = Rect2()


## Hit points of the boss's shield wall or decoy crown when whole.
func wall_full() -> float:
	return SiegeBoss.WALL_HP if boss == SiegeBoss.WALL else SiegeBoss.DECOY_HP if boss == SiegeBoss.TWIN else 0.0


## The war banner in front of the rival keep, or an empty rect once it is down.
func banner_rect() -> Rect2:
	if not banner_up:
		return Rect2()
	return _in_front(SiegeBoss.BANNER_GAP, SiegeBoss.BANNER_RISE, SiegeBoss.BANNER_SIZE)


## A box this far in front of the rival keep, its bottom this far above the keep's top.
func _in_front(gap: float, rise: float, box: Vector2) -> Rect2:
	var k: Rect2 = towers[RIVAL].keep_rect()
	var face: float = k.position.x if facing(RIVAL) < 0.0 else k.end.x
	return Rect2(face + facing(RIVAL) * gap - box.x * 0.5, bal.keep_height + rise, box.x, box.y)


## The boss's shield wall, or its decoy crown, in front of the rival keep. Empty once it is down.
func wall_rect() -> Rect2:
	if wall_hp <= 0.0:
		return Rect2()
	if boss == SiegeBoss.TWIN:
		return _in_front(SiegeBoss.DECOY_GAP, SiegeBoss.DECOY_RISE, SiegeBoss.DECOY_SIZE)
	var k: Rect2 = towers[RIVAL].keep_rect()
	var face: float = k.position.x if facing(RIVAL) < 0.0 else k.end.x
	var cx: float = face + facing(RIVAL) * SiegeBoss.WALL_GAP
	return Rect2(cx - SiegeBoss.WALL_WIDTH * 0.5, 0.0, SiegeBoss.WALL_WIDTH, bal.keep_height + SiegeBoss.WALL_RISE)


func _fly(s: SiegeShot, pos: Vector2, vel: Vector2, limit: int, rects: Array[Rect2], keep: Rect2, split: bool) -> void:
	var bound: float = level.distance * 1.5 + 6.0
	var g: float = shot_gravity(s.kind, s.shooter)
	var w: float = shot_wind(s.kind, s.shooter)
	var dropping: bool = false
	s.points.append(pos)
	for i: int in limit:
		var rising: bool = vel.y > 0.0
		vel.x += w * bal.step
		vel.y -= g * bal.step
		if s.kind == ShotKind.HOMING and vel.y < 0.0:
			vel.x += clampf(_aim_x - pos.x, -1.0, 1.0) * ShotKind.HOMING_PULL * bal.step
		if s.kind == ShotKind.AIRSTRIKE and rising and vel.y <= 0.0:
			# From the top of its arc an Airstrike drops straight down, out of the wind.
			dropping = true
		if dropping:
			vel.x = 0.0
			w = 0.0
		pos += vel * bal.step
		s.points.append(pos)
		if _banner.has_area() and _banner.has_point(pos):
			s.banner = true
		if split and rising and vel.y <= 0.0:
			_split(s, pos, vel, limit - i - 1, rects, keep)
			return
		if _wall.has_area() and _wall.has_point(pos):
			s.hit = SiegeShot.Hit.WALL
			s.end = pos
			return
		var idx: int = _hit_rect(rects, pos)
		if idx >= 0:
			if s.kind == ShotKind.DRILL and s.pieces.is_empty() and not s.has_meta("bore"):
				_bore(s, pos, vel, limit - i - 1, rects, keep, idx)
				return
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
## exactly as the whole shot would have, so aiming a Splitter is aiming its middle piece. A Chain
## Shot splits the same way as it leaves the cannon.
func _split(s: SiegeShot, pos: Vector2, vel: Vector2, left: int, rects: Array[Rect2], keep: Rect2,
		count: int = ShotKind.PIECES, spread: float = ShotKind.SPREAD) -> void:
	var mid: int = floori(float(count) / 2.0)
	for j: int in count:
		var p: SiegeShot = SiegeShot.new()
		p.shooter = s.shooter
		p.kind = s.kind
		var off: float = float(j - mid) if count % 2 == 1 else float(j) - 0.5
		p.velocity = vel.rotated(deg_to_rad(off * spread))
		_fly(p, pos, p.velocity, left, rects, keep, false)
		s.pieces.append(p)
	var lead: SiegeShot = s.pieces[mid]
	s.hit = lead.hit
	s.index = lead.index
	s.end = lead.end


## A Drill bores through the first block it meets and flies on, slower, at what lies behind.
## Its two strikes become pieces: the block it bored through, then where it ends.
func _bore(s: SiegeShot, pos: Vector2, vel: Vector2, left: int, rects: Array[Rect2], keep: Rect2, idx: int) -> void:
	var first: SiegeShot = SiegeShot.new()
	first.shooter = s.shooter
	first.kind = s.kind
	first.hit = SiegeShot.Hit.BLOCK
	first.index = idx
	first.end = pos
	first.points = PackedVector2Array([pos])
	var rest: Array[Rect2] = rects.duplicate()
	rest[idx] = Rect2()
	var on: SiegeShot = SiegeShot.new()
	on.shooter = s.shooter
	on.kind = s.kind
	on.set_meta("bore", true)
	on.velocity = vel * ShotKind.DRILL_KEEP
	# Step past the block it bored through before looking for the next.
	var exit: Vector2 = pos
	var r: Rect2 = rects[idx]
	var guard: int = 0
	while r.has_point(exit) and guard < 120:
		exit += on.velocity * bal.step
		guard += 1
	_fly(on, exit, on.velocity, maxi(left - guard, 1), rest, keep, false)
	on.points.insert(0, pos)
	s.pieces.append(first)
	s.pieces.append(on)
	s.hit = first.hit
	s.index = first.index
	s.end = pos


func _hit_rect(rects: Array[Rect2], p: Vector2) -> int:
	for i: int in range(rects.size() - 1, -1, -1):
		if rects[i].has_point(p):
			return i
	return -1


func shot_damage(side: int, kind: int = ShotKind.BALL) -> float:
	var sudden: float = bal.sudden_damage if is_sudden() else 1.0
	var gear_mult: float = Armory.damage_mult(gear_level(Armory.shot_id(kind))) * TankKind.damage(tank, kind) if side == PLAYER else rival_might
	if side == PLAYER and kind == ShotKind.BALL:
		gear_mult *= 1.0 + SiegeRun.BALL_DAMAGE * boon("ball")
	return bal.base_damage * (1.0 + bal.damage_per_weight * towers[side].weight()) * ShotKind.DAMAGE[kind] * sudden * gear_mult


## From bal.sudden_turn on, shots hit harder and the wind drops, so no battle drags on.
func is_sudden() -> bool:
	return bal.sudden_turn > 0 and turns >= bal.sudden_turn


## A strike high on a block's face shoves harder. pos is where the shot met the block.
func is_crit(target: SiegeTower, idx: int, pos: Vector2) -> bool:
	if idx < 0 or idx >= target.blocks.size():
		return false
	var r: Rect2 = target.block_rect(idx)
	return pos.y >= r.position.y + r.size.y * (1.0 - bal.crit_band)


func shot_push(side: int, kind: int = ShotKind.BALL) -> float:
	var shooter: float = 1.0 + bal.push_per_weight * towers[side].weight()
	var target: float = 1.0 + bal.sway_per_weight * towers[other(side)].weight()
	var gear_mult: float = Armory.push_mult(gear_level(Armory.shot_id(kind))) * TankKind.PUSH[tank] * (1.0 + SiegeRun.SHOVE * boon("shove")) if side == PLAYER else 1.0 - SiegeRun.STEADY * boon("steady")
	return bal.base_push * shooter * target * facing(side) * ShotKind.PUSH[kind] * gear_mult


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
		if s.shooter == PLAYER:
			powers_fired += 1
	# A Splitter that hits before it splits strikes as a plain Ball.
	var stats: int = ShotKind.BALL if s.kind == ShotKind.SPLITTER and s.pieces.is_empty() else s.kind
	var dmg: float = shot_damage(s.shooter, stats)
	var shove: float = shot_push(s.shooter, stats)
	var target: SiegeTower = towers[other(s.shooter)]
	for h: SiegeShot in s.strikes():
		if h.hit == SiegeShot.Hit.WALL and wall_hp > 0.0:
			o.wall += minf(dmg, wall_hp)
			wall_hp = maxf(0.0, wall_hp - dmg)
	if banner_up and (s.banner or s.strikes().any(func(h: SiegeShot) -> bool: return h.banner)):
		banner_up = false
		no_build = true
		o.banner = true
	# Pieces were flown against the tower as it stood, so follow the blocks they struck, not indices.
	var struck: Array[SiegeTower.Block] = []
	for h: SiegeShot in s.strikes():
		var ok: bool = h.hit == SiegeShot.Hit.BLOCK and h.index >= 0 and h.index < target.blocks.size()
		struck.append(target.blocks[h.index] if ok else null)
	var crit_at: Array[bool] = []
	for h: SiegeShot in s.strikes():
		crit_at.append(h.hit == SiegeShot.Hit.BLOCK and is_crit(target, h.index, h.end))
	for n: int in struck.size():
		var b: SiegeTower.Block = struck[n]
		var idx: int = target.blocks.find(b) if b != null else -1
		if idx < 0:
			continue
		o.hits += 1
		o.damage += dmg
		if o.push == 0.0:
			o.push = shove
		if crit_at[n]:
			o.crits += 1
		if not o.slid:
			o.slid = _shove_topples(target, idx, shove * (bal.crit_push if crit_at[n] else 1.0))
		o.broken += strike(s.shooter, target, idx, stats, crit_at[n])
		o.topples.append_array(target.settle())
	o.broke = o.broken > 0
	if s.shooter == PLAYER:
		crits_landed += o.crits
	if other(s.shooter) == PLAYER:
		player_blocks_lost += o.broken
	_count_losses(other(s.shooter), o.topples)
	if s.shooter == PLAYER:
		marks.append(_mark(o))
	_end_turn()
	return o


## Whether shoving block `idx` by `by` is enough to send something over, before any block breaks.
func _shove_topples(target: SiegeTower, idx: int, by: float) -> bool:
	var after: SiegeTower = target.duplicate_tower()
	after.push(idx, by)
	return after.unstable_support() != -2


## Pushes and damages block `idx` of `target` as one strike of a `kind` shot from `side`, without
## settling the tower. Returns how many blocks broke. The AI runs this on copies of towers.
func strike(side: int, target: SiegeTower, idx: int, kind: int, crit: bool = false) -> int:
	var dmg: float = shot_damage(side, kind)
	var broken: int = 0
	target.push(idx, shot_push(side, kind) * (bal.crit_push if crit else 1.0))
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


## Uses a Repair Kit charge on the player's most battered block: back to full hit points and
## half way back over the block beneath it. Doesn't end the turn; once a turn.
func repair() -> Outcome:
	var o: Outcome = Outcome.new()
	o.side = turn
	if state != State.PLAYING or turn != PLAYER or repaired or charges(PLAYER, ShotKind.REPAIR) <= 0:
		return o
	var t: SiegeTower = towers[PLAYER]
	var worst: int = -1
	var worst_score: float = 0.0
	for i: int in t.block_count():
		var b: SiegeTower.Block = t.blocks[i]
		var under: float = t.base_x if i == 0 else t.blocks[i - 1].x
		var score: float = (1.0 - b.hp / b.full_hp()) + absf(b.x - under) / maxf(b.def.width, 0.01)
		if score > worst_score:
			worst_score = score
			worst = i
	if worst < 0:
		return o
	var blk: SiegeTower.Block = t.blocks[worst]
	blk.hp = blk.full_hp()
	var below: float = t.base_x if worst == 0 else t.blocks[worst - 1].x
	t.push(worst, (below - blk.x) * 0.5)
	o.topples.append_array(t.settle())
	_count_losses(PLAYER, o.topples)
	shots[PLAYER][ShotKind.REPAIR] -= 1
	repaired = true
	o.built = true
	return o


## Builds one block for the side whose turn it is. The turn goes on until that side fires.
## Fails if the side already built this turn or the spot is not allowed.
func build(kind: int, x: float) -> Outcome:
	var o: Outcome = Outcome.new()
	o.side = turn
	if state != State.PLAYING or built or not kinds(turn).has(kind) or (turn == RIVAL and no_build):
		return o
	var def: BlockDef = bal.blocks[kind]
	var t: SiegeTower = towers[turn]
	if not t.can_place(def, x):
		return o
	t.insert_block(def, x)
	if turn == PLAYER:
		t.blocks[t.block_count() - 1].boost(_block_scale())
	o.built = true
	built = true
	if turn == PLAYER:
		blocks_built += 1
	return o


func _mark(o: Outcome) -> int:
	if not towers[RIVAL].has_crown():
		return Mark.CROWN
	if o.broke or not o.topples.is_empty():
		return Mark.BROKE
	return Mark.HIT if o.hits > 0 or o.wall > 0.0 else Mark.MISS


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
	if turn == (other(first) if duel else PLAYER):
		turns += 1
		if duel and turns >= max_turns():
			state = State.WON if _duel_judge() == PLAYER else State.LOST
			end_text = "Out of turns."
			return
		if turns >= max_turns():
			state = State.LOST
			end_text = "Out of turns."
			return
	if turn == RIVAL and not duel:
		rival_turns += 1
		no_build = false
		_boss_turn()
	turn = other(turn)
	built = false
	repaired = false
	_roll_wind()


## The boss twist after each rival turn: a free block for the rebuilding keep, a drift for the barge.
func _boss_turn() -> void:
	rebuilt = false
	drifted = 0.0
	swapped = false
	var t: SiegeTower = towers[RIVAL]
	if boss == SiegeBoss.REBUILD and rival_turns % SiegeBoss.REBUILD_EVERY == 0 and t.block_count() < SiegeBoss.REBUILD_CAP:
		var kinds_ok: PackedInt32Array = level.rival_kinds
		for k: int in kinds_ok:
			var def: BlockDef = bal.blocks[k]
			var x: float = t.support_x()
			if t.can_place(def, x):
				t.insert_block(def, x)
				rebuilt = true
				break
	elif boss == SiegeBoss.BARGE:
		if absf(_barge_at + _barge_dir * SiegeBoss.BARGE_STEP) > SiegeBoss.BARGE_LIMIT + 0.001:
			_barge_dir = -_barge_dir
		drifted = _barge_dir * SiegeBoss.BARGE_STEP
		_barge_at += drifted
		t.shift(drifted)
	elif boss == SiegeBoss.SWAP and rival_turns % SiegeBoss.SWAP_EVERY == 0 and _can_swap(t):
		t.swap_bottom()
		swapped = true


## True on the player's turn before the rival swaps its bottom two blocks.
func swap_due() -> bool:
	return boss == SiegeBoss.SWAP and rival_turns % SiegeBoss.SWAP_EVERY == SiegeBoss.SWAP_EVERY - 1 and _can_swap(towers[RIVAL])


## The rival never swaps itself over.
func _can_swap(t: SiegeTower) -> bool:
	if t.block_count() < 2:
		return false
	var after: SiegeTower = t.duplicate_tower()
	after.swap_bottom()
	return after.unstable_support() == -2


## Who wins a duel that runs out of turns: the healthier crown, then the taller tower, then
## whoever went second.
func _duel_judge() -> int:
	var l: SiegeTower = towers[PLAYER]
	var r: SiegeTower = towers[RIVAL]
	if not is_equal_approx(l.blocks[-1].hp, r.blocks[-1].hp):
		return PLAYER if l.blocks[-1].hp > r.blocks[-1].hp else RIVAL
	if l.block_count() != r.block_count():
		return PLAYER if l.block_count() > r.block_count() else RIVAL
	return other(first)


func _roll_wind() -> void:
	if duel and turn != first:
		# The same wind as the side that opened the round just had, from this side's view.
		wind = -wind
		return
	wind = level.wind + rng.randf_range(-level.gust, level.gust)
	if is_sudden():
		wind *= bal.sudden_wind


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
