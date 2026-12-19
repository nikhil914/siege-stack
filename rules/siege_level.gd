class_name SiegeLevel
extends Resource
## One battle: the field, the starting towers and how the rival plays.

@export var title: String = ""
## Gap between the two keeps, centre to centre.
@export var distance: float = 14.0
## Base wind, as horizontal acceleration. Positive blows towards the rival.
@export var wind: float = 0.0
## Each turn the wind changes by up to this much either way.
@export var gust: float = 0.0
## Block kind indices into SiegeBalance.blocks, bottom first. The crown is added on top.
@export var player_start: PackedInt32Array = PackedInt32Array()
@export var rival_start: PackedInt32Array = PackedInt32Array()
## Block kinds each side may build.
@export var player_kinds: PackedInt32Array = PackedInt32Array([0, 1, 2])
@export var rival_kinds: PackedInt32Array = PackedInt32Array([0, 1, 2])
## Rival aim noise: standard deviation of the angle in degrees and of the power (0..1).
@export var ai_aim_error: float = 6.0
@export var ai_power_error: float = 0.06
## Chance the rival builds instead of firing while its tower is under the target height.
@export var ai_build_bias: float = 0.5
## Blocks (crown not counted) the rival tries to keep in its tower.
@export var ai_target_height: int = 4
## Player turns for the speed star.
@export var par_turns: int = 8
@export var seed: int = 1
## Fortifies the rival's starting blocks: above 1 they have that many times their hit points
## and slide that much less when hit.
@export var rival_toughness: float = 1.0
## Player turns before the battle is lost. 0 uses SiegeBalance.max_turns.
@export var turn_limit: int = 0
## Where the rival prefers to aim: 0 wherever hurts most, 1 high at the crown, 2 low at the base.
@export var ai_focus: int = 0
## Block kind this level introduces to the player, or -1.
@export var new_kind: int = -1
## Power shot charges per ShotKind for each battle, the Ball's slot unused. Empty means Ball only.
@export var player_shots: PackedInt32Array = PackedInt32Array()
@export var rival_shots: PackedInt32Array = PackedInt32Array()
