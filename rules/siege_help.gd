class_name SiegeHelp
extends RefCounted
## A boost for the next try after losing a level several times in a row. Boosts are Siege Run
## boons lent for one battle. The player picks one or carries on without.

## Losses in a row on a level before help is offered.
const AFTER: int = 3
const SIGHT: String = "sight"
const POWDER: String = "powder"
const STONE: String = "stone"
## Boons each boost lends, by boost id.
const LENDS: Dictionary = {
	SIGHT: {"guide": 2},
	POWDER: {"charge": 1},
	STONE: {"taller": 1},
}


## The two boosts to pick from. Before any power is open, a stone block stands in for the powder.
static func offer(losses: int, has_powers: bool) -> Array[String]:
	var out: Array[String] = []
	if losses >= AFTER:
		out.append(SIGHT)
		out.append(POWDER if has_powers else STONE)
	return out


static func boons(id: String) -> Dictionary:
	return LENDS.get(id, {})
