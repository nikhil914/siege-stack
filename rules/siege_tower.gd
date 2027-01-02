class_name SiegeTower
extends RefCounted
## A keep on the ground with a stack of blocks on it and the crown on top.
## World units, y up, ground at y = 0. Block x values are absolute centres.


class Block:
	extends RefCounted
	var def: BlockDef
	var x: float
	var hp: float
	## Fortification: above 1 the block has that many times its hit points and slides that much less when hit.
	var armour: float = 1.0
	## Extra hit points from the keep upgrade, as a share of the block's own.
	var hp_scale: float = 1.0

	func _init(d: BlockDef, at: float) -> void:
		def = d
		x = at
		hp = d.hp

	func fortify(by: float) -> void:
		armour = by
		hp = def.hp * by

	func full_hp() -> float:
		return def.hp * armour * hp_scale

	## Scales a fresh block's hit points by the keep upgrade.
	func boost(scale: float) -> void:
		hp_scale = scale
		hp = full_hp()


## One section that fell off. Blocks are listed bottom first with the y they had.
class Topple:
	extends RefCounted
	var blocks: Array[Block] = []
	var bottoms: PackedFloat32Array = PackedFloat32Array()
	var dir: float = 1.0
	var had_crown: bool = false


var bal: SiegeBalance
var base_x: float
## -1 for the left (player) tower, 1 for the right (rival) tower.
var side: int
var blocks: Array[Block] = []


func _init(balance: SiegeBalance, at: float, tower_side: int) -> void:
	bal = balance
	base_x = at
	side = tower_side


## Builds the starting stack: the given kinds bottom first, then the crown.
func setup(kinds: PackedInt32Array) -> void:
	blocks.clear()
	for k: int in kinds:
		blocks.append(Block.new(bal.blocks[k], base_x))
	blocks.append(Block.new(bal.crown, base_x))


func duplicate_tower() -> SiegeTower:
	var t: SiegeTower = SiegeTower.new(bal, base_x, side)
	for b: Block in blocks:
		var c: Block = Block.new(b.def, b.x)
		c.hp = b.hp
		c.armour = b.armour
		c.hp_scale = b.hp_scale
		t.blocks.append(c)
	return t


func has_crown() -> bool:
	return not blocks.is_empty() and blocks[-1].def == bal.crown


## Blocks under the crown.
func block_count() -> int:
	return blocks.size() - (1 if has_crown() else 0)


func weight() -> float:
	var w: float = 0.0
	for b: Block in blocks:
		w += b.def.weight
	return w


func bottom_of(index: int) -> float:
	var y: float = bal.keep_height
	for i: int in index:
		y += blocks[i].def.height
	return y


func top_y() -> float:
	return bottom_of(blocks.size())


## Rect2 with position at the bottom-left corner (y up).
func block_rect(index: int) -> Rect2:
	var b: Block = blocks[index]
	return Rect2(b.x - b.def.width * 0.5, bottom_of(index), b.def.width, b.def.height)


## Moves the keep and everything on it sideways, for a tower on a drifting barge.
func shift(dx: float) -> void:
	base_x += dx
	for b: Block in blocks:
		b.x += dx


func keep_rect() -> Rect2:
	return Rect2(base_x - bal.keep_width * 0.5, 0.0, bal.keep_width, bal.keep_height)


## Where shots leave from: just above the crown, or the keep if the crown is gone.
func cannon_pos() -> Vector2:
	var x: float = blocks[-1].x if has_crown() else base_x
	return Vector2(x, top_y() + bal.muzzle)


## The block that a new block would sit on: the one under the crown, or the keep.
func support_x() -> float:
	var i: int = block_count() - 1
	return blocks[i].x if i >= 0 else base_x


func support_width() -> float:
	var i: int = block_count() - 1
	return blocks[i].def.width if i >= 0 else bal.keep_width


## Closest and farthest x a new block of this kind may be centred at.
func place_range(def: BlockDef) -> Vector2:
	var reach: float = maxf(0.0, (support_width() + def.width) * 0.5 - bal.min_overlap)
	return Vector2(support_x() - reach, support_x() + reach)


func can_place(def: BlockDef, x: float) -> bool:
	if not has_crown() or block_count() >= bal.max_blocks:
		return false
	var r: Vector2 = place_range(def)
	if x < r.x - 0.0001 or x > r.y + 0.0001:
		return false
	var t: SiegeTower = duplicate_tower()
	t.insert_block(def, x)
	return t.unstable_support() == -2


## Puts a block under the crown and sets the crown on it. No checks.
func insert_block(def: BlockDef, x: float) -> void:
	var at: int = block_count()
	blocks.insert(at, Block.new(def, x))
	if has_crown():
		blocks[-1].x = x


## Lowest support whose load is off its edge: -1 for the keep, a block index, or -2 when stable.
func unstable_support() -> int:
	for j: int in range(-1, blocks.size() - 1):
		if absf(_load_com(j + 1) - _support_x(j)) > _support_half(j):
			return j
	return -2


## How close the worst support is to tipping: 0 centred, 1 at the edge.
func lean_ratio() -> float:
	var worst: float = 0.0
	for j: int in range(-1, blocks.size() - 1):
		worst = maxf(worst, absf(_load_com(j + 1) - _support_x(j)) / _support_half(j))
	return worst


## Centre of mass of blocks from index `from` up.
func _load_com(from: int) -> float:
	var m: float = 0.0
	var mx: float = 0.0
	for k: int in range(from, blocks.size()):
		m += blocks[k].def.weight
		mx += blocks[k].def.weight * blocks[k].x
	return mx / m if m > 0.0 else 0.0


func _support_x(j: int) -> float:
	return base_x if j < 0 else blocks[j].x


func _support_half(j: int) -> float:
	return (bal.keep_width if j < 0 else blocks[j].def.width) * 0.5


## Drops every section that no longer rests on its support, lowest first.
func settle() -> Array[Topple]:
	var out: Array[Topple] = []
	var j: int = unstable_support()
	while j != -2:
		var t: Topple = Topple.new()
		t.dir = signf(_load_com(j + 1) - _support_x(j))
		for k: int in range(j + 1, blocks.size()):
			t.blocks.append(blocks[k])
			t.bottoms.append(bottom_of(k))
		t.had_crown = has_crown()
		blocks.resize(j + 1)
		out.append(t)
		j = unstable_support()
	return out


## The bottom two blocks trade places, each landing where the other lay.
func swap_bottom() -> void:
	var low: Block = blocks[0]
	blocks[0] = blocks[1]
	blocks[1] = low
	var x: float = blocks[0].x
	blocks[0].x = low.x
	low.x = x


## Slides block `index` and everything above it sideways. A fortified block slides less.
func push(index: int, dx: float) -> void:
	var d: float = dx / maxf(blocks[index].armour, 0.01)
	for k: int in range(index, blocks.size()):
		blocks[k].x += d


## Returns true when the block breaks. Broken blocks are removed and the stack drops onto the one below.
func damage(index: int, amount: float) -> bool:
	blocks[index].hp -= amount
	if blocks[index].hp > 0.0:
		return false
	blocks.remove_at(index)
	return true
