class_name TankKind
extends RefCounted
## The tank on the player's crown. Each trades one strength for one weakness, so the right pick
## depends on the level. Tanks open with chapters and are bought once with Gold. The rival keeps
## its plain cannon, and the tuning bot fights with the Field Tank, which changes nothing.

enum { FIELD, MORTAR, RAIL, ROCKET, SIEGE }

const COUNT: int = 5
const IDS: Array[String] = ["field", "mortar", "rail", "rocket", "siege"]
## Chapter index the tank opens in, and its price in Gold.
const UNLOCK: Array[int] = [0, 2, 3, 5, 7]
const PRICE: Array[int] = [0, 250, 400, 600, 900]
## Multipliers on the player's top launch speed, gravity, wind, damage, push and aim guide.
const SPEED: Array[float] = [1.0, 0.9, 1.05, 1.0, 0.88]
const GRAVITY: Array[float] = [1.0, 1.0, 0.8, 1.0, 1.0]
const WIND: Array[float] = [1.0, 0.7, 1.0, 1.0, 1.0]
const DAMAGE: Array[float] = [1.0, 1.0, 1.0, 1.0, 1.4]
const PUSH: Array[float] = [1.0, 1.0, 1.25, 1.0, 1.1]
const GUIDE: Array[float] = [1.0, 1.0, 0.6, 1.0, 0.8]
## The Rocket Tank's Ball is weaker; its strength is carrying more powers.
const BALL_DAMAGE: Array[float] = [1.0, 1.0, 1.0, 0.8, 1.0]
const LOADOUT: Array[int] = [3, 3, 3, 4, 3]
## Shots a tank is built for: the Mortar's Firepot and Airstrike hit harder, the Rocket Tank
## carries an extra Homing Missile.
const MORTAR_BONUS: float = 1.25
## Look: barrel length and width in world units, and hull colour.
const BARREL_LEN: Array[float] = [0.85, 0.62, 1.15, 0.8, 0.95]
const BARREL_W: Array[float] = [0.24, 0.36, 0.16, 0.22, 0.32]
const HULL: Array[Color] = [Color("#5b7a4a"), Color("#7a6a4a"), Color("#4a5f7a"), Color("#7a4a4a"), Color("#4f4f58")]


static func is_open(tank: int, chapter: int) -> bool:
	return tank >= 0 and tank < COUNT and chapter >= UNLOCK[tank]


static func damage(tank: int, kind: int) -> float:
	var d: float = DAMAGE[tank]
	if kind == ShotKind.BALL:
		d *= BALL_DAMAGE[tank]
	if tank == MORTAR and (kind == ShotKind.FIREPOT or kind == ShotKind.AIRSTRIKE):
		d *= MORTAR_BONUS
	return d


static func extra_charges(tank: int, kind: int) -> int:
	return 1 if tank == ROCKET and kind == ShotKind.HOMING else 0
