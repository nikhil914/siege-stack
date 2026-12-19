class_name SiegeLevelPlan
extends RefCounted
## The campaign: ten chapters of ten levels. tools/make_data.gd turns this into data/balance.tres.
##
## Levels 1 to 6 are the hand-made levels from 1.0 and keep their place, so old saves still line up.
## Every other level is generated from its chapter's theme and its place in the chapter, with a
## seeded roll for variety. The rival's aim noise is then tuned by make_data.gd until a scripted
## player wins about target_win() of its battles (fortifying the rival's keep where its sharpest
## aim is not enough), so difficulty climbs in a smooth saw tooth:
## each chapter opens a little easier than the last one ended, with something new, and ends on a
## harder keep.

const PER_CHAPTER: int = 10
const WOOD: int = 0
const STONE: int = 1
const IRON: int = 2
const BEAM: int = 3
const LEAD: int = 4

const CHAPTERS: Array = [
	"First Siege", "Timber Hills", "Iron Works", "Gale Coast", "Long Valley",
	"Eagle Cliffs", "Deep Quarry", "Hourglass Pass", "Thunder Plains", "The Last Keep",
]

const NAMES: Array = [
	["Green Meadow", "Iron Fort", "Riverbank", "Windy Ridge", "Long Field",
		"Storm Peak", "Mill Pond", "Old Bridge", "Twin Hills", "Gatehouse"],
	["Sawmill", "Pine Gap", "Log Ford", "Bark Hollow", "Cedar Rise",
		"Fern Glade", "Oak Stair", "Timber Yard", "Birch Crest", "Lumber Keep"],
	["Forge Gate", "Anvil Row", "Rust Yard", "Smelter", "Bellows Hill",
		"Slag Heap", "Rivet Lane", "Furnace Steps", "Cinder Wall", "Iron Citadel"],
	["Salt Marsh", "Gull Point", "Breakwater", "Tidal Flats", "Kite Bluff",
		"Spray Rocks", "Lighthouse", "Squall Bay", "Driftwood", "Gale Fort"],
	["Far Meadow", "Wide Ford", "Goat Track", "Long Shadow", "Distant Bell",
		"Reed Plain", "Two Rivers", "Echo Vale", "Horizon Road", "Valley Throne"],
	["Nest Ledge", "Hawk Perch", "Cliff Path", "Talon Rock", "Feather Pass",
		"Sky Ledge", "Falcon Spire", "Wind Eyrie", "Crag Top", "Eagle Crown"],
	["Quarry Gate", "Chalk Pit", "Mason Yard", "Gravel Run", "Pick Hollow",
		"Slate Steps", "Lantern Shaft", "Stone Saw", "Sinkhole", "Sapper's Den"],
	["Sand Gate", "Sundial", "Dune Road", "Glass Flats", "Last Light",
		"Hour Tower", "Quick March", "Dusk Ridge", "Clock Rock", "Hourglass Keep"],
	["Dark Cloud", "Rain Field", "Hail Hill", "Thunder Ford", "Lightning Rod",
		"Storm Front", "Black Sky", "Gale Tower", "Tempest", "Thunder Hold"],
	["Outer Wall", "Moat Road", "Drawbridge", "Bailey", "Barbican",
		"Inner Ward", "Great Hall", "High Tower", "King's Stair", "The Last Keep"],
]

## The six levels from 1.0, unchanged. title, distance, wind, gust, player_start, rival_start,
## rival_kinds, aim_error, power_error, build_bias, target_height, par, seed
const ORIGINAL: Array = [
	["Green Meadow", 13.0, 0.0, 0.0, [1, 0], [0, 0, 0], [0], 15.0, 0.15, 0.5, 3, 10, 101],
	["Iron Fort", 15.0, 0.4, 0.5, [1, 1], [2, 2, 1], [1, 2], 8.0, 0.08, 0.35, 4, 7, 404],
	["Riverbank", 15.0, 0.0, 0.5, [0, 0, 1], [1, 0, 0], [0, 1], 8.5, 0.085, 0.4, 4, 9, 202],
	["Windy Ridge", 16.0, -0.8, 0.6, [1, 0], [0, 1, 0], [0, 1], 9.0, 0.09, 0.35, 4, 10, 303],
	["Long Field", 20.0, 0.0, 0.8, [0, 1], [1, 1, 0], [0, 1, 2], 5.0, 0.05, 0.25, 4, 10, 505],
	["Storm Peak", 18.0, 1.2, 1.4, [1, 0, 1], [1, 1, 0, 1], [0, 1, 2], 4.0, 0.04, 0.2, 4, 8, 606],
]


static func level_count() -> int:
	return CHAPTERS.size() * PER_CHAPTER


static func is_original(index: int) -> bool:
	return index < ORIGINAL.size()


## Share of battles the scripted player in SiegeBot should win, before the level's aim is tuned.
static func target_win(index: int) -> float:
	var c: int = index / PER_CHAPTER
	var i: int = index % PER_CHAPTER
	if c == 0:
		# The first six levels keep their hand-made tuning; the rest of chapter 1 stays gentle.
		return [0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.85, 0.82, 0.78, 0.72][i]
	var start: float = lerpf(0.86, 0.66, float(c - 1) / float(CHAPTERS.size() - 2))
	var t: float = start - 0.12 * float(i) / float(PER_CHAPTER - 1)
	if i == PER_CHAPTER - 1:
		t -= 0.04
	return t


## Every level, in order.
static func build() -> Array[SiegeLevel]:
	var out: Array[SiegeLevel] = []
	for i: int in level_count():
		out.append(level(i))
	return out


static func level(index: int) -> SiegeLevel:
	if is_original(index):
		return _original(ORIGINAL[index])
	return _generated(index)


static func _original(l: Array) -> SiegeLevel:
	var lv: SiegeLevel = SiegeLevel.new()
	lv.title = l[0]
	lv.distance = l[1]
	lv.wind = l[2]
	lv.gust = l[3]
	lv.player_start = PackedInt32Array(l[4])
	lv.rival_start = PackedInt32Array(l[5])
	lv.rival_kinds = PackedInt32Array(l[6])
	lv.ai_aim_error = l[7]
	lv.ai_power_error = l[8]
	lv.ai_build_bias = l[9]
	lv.ai_target_height = l[10]
	lv.par_turns = l[11]
	lv.seed = l[12]
	return lv


## How far through the campaign a level sits, 0 at the start of chapter 2 to 1 at the last level.
static func progress(index: int) -> float:
	return clampf(float(index - PER_CHAPTER) / float(level_count() - PER_CHAPTER - 1), 0.0, 1.0)


static func _generated(index: int) -> SiegeLevel:
	var c: int = index / PER_CHAPTER
	var i: int = index % PER_CHAPTER
	var boss: bool = i == PER_CHAPTER - 1
	var e: float = progress(index) if c > 0 else 0.45 + 0.05 * float(i - 6)
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = 9000 + index * 7

	var lv: SiegeLevel = SiegeLevel.new()
	lv.title = NAMES[c][i]
	lv.seed = 1000 + index * 37
	lv.distance = snappedf(lerpf(14.0, 19.0, e) + rng.randf_range(-1.0, 1.0), 0.5)
	var side: float = -1.0 if rng.randf() < 0.4 else 1.0
	lv.wind = snappedf(side * lerpf(0.2, 0.9, e) * rng.randf_range(0.4, 1.0), 0.05)
	lv.gust = snappedf(lerpf(0.4, 1.2, e), 0.05)
	lv.ai_build_bias = snappedf(lerpf(0.45, 0.2, e), 0.01)
	lv.ai_target_height = 3 + roundi(3.0 * e)
	lv.ai_aim_error = 6.0
	lv.ai_power_error = 0.06

	# Who may build what. Beam arrives in chapter 2 and lead in chapter 5, a little later for the rival.
	# The build bar holds four kinds, so once there are five one is left out, in turn.
	var mine: Array[int] = [WOOD, STONE, IRON]
	if c >= 1:
		mine.append(BEAM)
	if c >= 4:
		mine.append(LEAD)
		mine.erase([IRON, WOOD, STONE, BEAM, IRON][i % 5])
	var theirs: Array[int] = [WOOD, STONE, IRON]
	if c >= 2 or (c == 1 and i >= 5):
		theirs.append(BEAM)
	if c >= 5 or (c == 4 and i >= 5):
		theirs.append(LEAD)
	if c == 0 and i < 8:
		theirs.erase(IRON)

	var rival_height: int = 2 + roundi(2.0 * e)
	match c:
		1:
			if i == 0:
				lv.new_kind = BEAM
			if i == 3 or i == 7:
				mine.erase(STONE)
				mine.erase(IRON)
		2:
			lv.rival_toughness = snappedf(lerpf(1.2, 1.5, float(i) / 9.0), 0.05)
		3:
			lv.wind = snappedf(side * (0.7 + 0.5 * e + rng.randf_range(0.0, 0.3)), 0.05)
			lv.gust = snappedf(lv.gust * 1.25, 0.05)
		4:
			lv.distance = snappedf(lv.distance + 4.0 + 2.0 * float(i) / 9.0, 0.5)
			if i == 0:
				lv.new_kind = LEAD
		5:
			lv.ai_focus = SiegeAI.Focus.CROWN
		6:
			lv.ai_focus = SiegeAI.Focus.BASE
		7:
			lv.turn_limit = 22 - i
		8:
			lv.gust = snappedf(lv.gust * 1.4, 0.05)
			lv.ai_focus = i % 3
			if i % 2 == 1:
				lv.rival_toughness = 1.2
		9:
			lv.ai_focus = i % 3
			lv.rival_toughness = snappedf(1.1 + 0.03 * float(i), 0.05)
			if i % 3 == 2:
				lv.turn_limit = 20
			if boss:
				lv.distance = 22.0
				lv.turn_limit = 24
	if boss and c in [2, 9]:
		lv.rival_toughness = snappedf(lv.rival_toughness + 0.1, 0.05)

	lv.player_kinds = PackedInt32Array(mine)
	lv.rival_kinds = PackedInt32Array(theirs)
	lv.player_shots = ShotKind.charges_for(SiegeGame.PLAYER, c)
	lv.rival_shots = ShotKind.charges_for(SiegeGame.RIVAL, c)
	lv.player_start = _stack(rng, mine, 2)
	lv.rival_start = _stack(rng, theirs, rival_height)
	lv.ai_target_height = maxi(lv.ai_target_height, rival_height)
	return lv


## A starting stack of `count` blocks drawn from `pool`, heaviest at the bottom.
static func _stack(rng: RandomNumberGenerator, pool: Array[int], count: int) -> PackedInt32Array:
	var picks: Array[int] = []
	for n: int in count:
		picks.append(pool[rng.randi_range(0, pool.size() - 1)])
	picks.sort_custom(func(a: int, b: int) -> bool: return _heft(a) > _heft(b))
	return PackedInt32Array(picks)


## Rough order of block weight: lead, iron, stone, wood, beam.
static func _heft(k: int) -> int:
	return [3, 5, 7, 1, 9][k] if k >= 0 and k < 5 else 0
