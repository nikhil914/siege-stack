class_name Lessons
extends RefCounted
## Short lessons taught in play, one a battle at most. Each shows once, goes away with the next
## shot and never holds up input. Str.LESSONS has the words.

const WEIGHT: String = "weight"
const LEAN: String = "lean"
const WIND: String = "wind"
const LOAN: String = "loan"
const ALL: Array[String] = [WEIGHT, LEAN, WIND, LOAN]
## First level (index) each lesson may come up on, so the early levels teach one thing each.
const LEAN_FROM: int = 1
const WIND_FROM: int = 2
## Level (index) where Bruna lends a Boulder before her own chapter.
const LOAN_LEVEL: int = 4
## How far over its support the rival's tower hangs before the lean lesson points at it.
const LEANING: float = 0.5


## The lesson to show as the player's turn starts, or "".
static func due(level: int, game: SiegeGame, seen: Callable) -> String:
	if game.loan != ShotKind.BALL and not seen.call(LOAN):
		return LOAN
	if level >= LEAN_FROM and game.towers[SiegeGame.RIVAL].lean_ratio() > LEANING and not seen.call(LEAN):
		return LEAN
	if level >= WIND_FROM and WindGauge.level_of(game.wind) > 0 and not seen.call(WIND):
		return WIND
	return ""
