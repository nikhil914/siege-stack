class_name SiegeBalance
extends Resource
## Every tuning number for the battle rules. Written by tools/make_data.gd.

@export var blocks: Array[BlockDef] = []
@export var crown: BlockDef
@export var keep_width: float = 2.6
@export var keep_height: float = 1.0
@export var gravity: float = 9.8
@export var min_speed: float = 6.0
@export var max_speed: float = 17.0
@export var min_angle: float = 5.0
@export var max_angle: float = 85.0
## Height of the cannon muzzle above the crown's top.
@export var muzzle: float = 0.2
@export var shot_radius: float = 0.18
@export var step: float = 1.0 / 60.0
@export var max_steps: int = 900
## Damage = base_damage * (1 + damage_per_weight * shooter weight).
@export var base_damage: float = 2.0
@export var damage_per_weight: float = 0.06
## Push = base_push * (1 + push_per_weight * shooter weight) * (1 + sway_per_weight * target weight).
@export var base_push: float = 0.18
@export var push_per_weight: float = 0.03
@export var sway_per_weight: float = 0.05
## A new block must overlap the block under it by at least this much.
@export var min_overlap: float = 0.3
## Blocks in a tower, crown not counted.
@export var max_blocks: int = 12
## Player turns before the battle is lost.
@export var max_turns: int = 40
## Player turn from which shots hit sudden_damage times harder and wind is scaled by
## sudden_wind. 0 turns it off.
@export var sudden_turn: int = 8
@export var sudden_damage: float = 1.5
@export var sudden_wind: float = 0.5
## A strike in the top crit_band share of a block's height shoves crit_push times as far.
@export var crit_band: float = 0.35
@export var crit_push: float = 1.5
@export var levels: Array[SiegeLevel] = []
## Chapter titles. Each chapter holds levels_per_chapter levels in order; the last one may hold fewer.
@export var chapters: PackedStringArray = PackedStringArray()
@export var levels_per_chapter: int = 10


func chapter_of(level: int) -> int:
	return level / maxi(levels_per_chapter, 1)


func chapter_count() -> int:
	if chapters.is_empty():
		return 1
	return chapters.size()


## First and one-past-last level index of a chapter.
func chapter_range(chapter: int) -> Vector2i:
	if chapters.is_empty():
		return Vector2i(0, levels.size())
	var from: int = chapter * levels_per_chapter
	return Vector2i(mini(from, levels.size()), mini(from + levels_per_chapter, levels.size()))
