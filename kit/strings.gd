class_name Str
extends RefCounted
## Every player-facing string, kept in one place for translation.

const APP: String = "Siege Stack"
const TAGLINE: String = "Stack your tower, fire at theirs, keep your crown up."

const PLAY: String = "Play"
const CONTINUE: String = "Continue"
const CONTINUE_SUB: String = "Level %d  %s"
const LEVELS: String = "Levels"
const SETTINGS: String = "Settings"
const BACK: String = "Back"
const STARS_TOTAL: String = "%d of %d stars"
const LOCKED: String = "Locked. Win %s to open."
const LEVEL_N: String = "Level %d"
const CHAPTER_N: String = "Chapter %d  %s"
const CHAPTER_STARS: String = "%d of %d"
const CHAPTER_LOCKED: String = "Win %s to open this chapter."
const A11Y_PREV_CHAPTER: String = "Previous chapter"
const A11Y_NEXT_CHAPTER: String = "Next chapter"
const A11Y_CHAPTER: String = "Chapter %d, %s, %d of %d stars"

const PAUSE_TITLE: String = "Paused"
const RESUME: String = "Resume"
const RESTART: String = "Restart"
const HOW_TO_PLAY: String = "How to play"
const HELP_LINES: Array[String] = [
	"Drag back from anywhere and let go to fire.",
	"Hold still to aim finely. Drag back in to cancel.",
	"Each turn you can add a block under your crown first. Tap it, slide it, then Place.",
	"Heavier towers hit harder but sway more.",
	"A hit high on a block shoves it further.",
	"If the weight above a block slides past its edge, the top falls.",
	"Sudden death from turn 8: harder hits, less wind.",
	"Knock the rival's crown down to win.",
]

const YOU: String = "You"
const RIVAL: String = "Rival"
const YOUR_TURN: String = "Your turn"
const RIVAL_TURN: String = "Rival is aiming"
const WEIGHT: String = "Weight %s"
const HIT: String = "Hit %s"
const HIT_UP: String = "Hit %s > %s"
const BLOCKS_LEFT: String = "Blocks %d/%d"
const TURN_PAR: String = "Turn %d  par %d"
const TURN_LIMIT_PAR: String = "Turn %d of %d  par %d"
const SUDDEN: String = "Sudden death"
const BLOCK_WEIGHT: String = "Weight %s"
const PLACE: String = "Place"
const CANCEL: String = "Cancel"
const AIM_READOUT: String = "%d°  %d%%"
const AIM_CANCEL: String = "Release to cancel"
const LEAN: String = "lean %d%%"
const WIND_WORDS: Array[String] = ["Calm", "Light", "Breezy", "Strong"]
const WIND_A11Y: String = "Wind %s, blowing %s"
const TOWARDS_RIVAL: String = "towards the rival"
const TOWARDS_YOU: String = "towards you"

## One line under the HUD at the start of a battle, for levels with something new or unusual.
const NOTE_NEW_KIND: Dictionary = {
	3: "New block: Beam. Wide and light, it steadies a leaning tower.",
	4: "New block: Lead. Narrow and very heavy, it makes every shot hit harder.",
}
## A power shot that joins the player's cannon or the rival's in this chapter, by ShotKind.
const NOTE_NEW_SHOT: Dictionary = {
	1: "New shot: Bruna's Boulder. Heavy and short-ranged, it shoves blocks almost twice as far.",
	2: "New shot: Ember's Firepot. It also cracks the blocks just above and below the one it hits.",
	3: "New shot: Wren's Kite. It floats and rides the wind, and lands with a hard shove.",
	4: "New shot: Tock's Splitter. It splits into three at the top of its arc.",
	5: "New shot: the Homing Missile. On the way down it steers toward the rival's crown.",
	6: "New shot: the Drill. It bores through the first block and hits the one behind.",
	7: "New shot: the Airstrike. From the top of its arc it drops straight down.",
	8: "New shot: the Ram Bolt. Fast and flat, barely scratches, shoves three times as hard.",
	9: "New shot: the Chain Shot. Two balls leave the cannon side by side.",
	10: "New tool: the Repair Kit. Mends your most battered block and nudges it back over the one below.",
}
const NOTE_LOADOUT: String = "Pick which powers to bring in the Armory."
const NOTE_RIVAL_SHOT: String = "The rival now fires the %s too."
## Shot names by ShotKind, and the chip's charge and lock labels.
const SHOTS: Array[String] = ["Ball", "Boulder", "Firepot", "Kite", "Splitter", "Homing Missile", "Drill",
		"Airstrike", "Ram Bolt", "Chain Shot", "Repair Kit"]

const ARMORY: String = "Armory"
const GOLD: String = "%d Gold"
const GOLD_EARNED: String = "+%d Gold"
const ARMORY_NOTE: String = "Every battle pays Gold, a loss too. Upgrades only help your side."
const ARMORY_LEVEL: String = "Level %d of %d"
const ARMORY_BUY: String = "%d Gold"
const ARMORY_BUY_A11Y: String = "Upgrade %s to level %d for %d Gold"
const ARMORY_TOP: String = "Top level"
const ARMORY_LOCKED: String = "Opens in chapter %d"
const LOADOUT_HEAD: String = "Powers you bring"
const LOADOUT_NOTE: String = "You bring %d powers into each battle. Tap one to swap it in for the one you picked longest ago."
const TANK_HEAD: String = "Your tank"
const TANK_NOTE: String = "Each tank fires the same shots in its own way. Buy one once, then switch any time."
const TANK_USE: String = "Use"
const TANK_IN_USE: String = "In use"
const TANK_BUY_A11Y: String = "Buy the %s for %d Gold"
const TANK_USE_A11Y: String = "Use the %s"
const TANKS: Array[String] = ["Field Tank", "Mortar", "Rail Tank", "Rocket Tank", "Siege Tank"]
const TANK_TEXT: Array[String] = [
	"Even all round. Your first tank.",
	"Short lobs that wind pushes less. Firepot and Airstrike hit harder.",
	"Flat, fast shots that push blocks hard. Shorter aim line.",
	"Brings 4 powers and an extra Homing Missile. Its Ball is weaker.",
	"Heavy shells, 40% more damage. Short range and a short aim line.",
]
const POP_WALL: String = "Shield hit"
const POP_WALL_DOWN: String = "Shield down!"
const POP_REBUILT: String = "Rebuilt!"
const POP_DRIFT: String = "Drifting"
const POP_DECOY: String = "Decoy!"
const POP_DECOY_DOWN: String = "Decoy down!"
const POP_SWAPPED: String = "Swapped!"
const POP_SWAP_NEXT: String = "Swaps next"
const POP_BANNER: String = "Banner down! No building"
const NOTE_BOSS_TWIN: String = "Boss: the grey crown is a decoy that blocks shots. Only the gold one counts."
const NOTE_BOSS_SWAP: String = "Boss: every %d turns the rival swaps its bottom two blocks. Arrows warn you."
const NOTE_BOSS_BANNER: String = "Boss: shoot through the banner and the rival can't build next turn."
## Redthorn captains by chapter: name, first line, last line.
const CAPTAINS: Array = [
	["Captain Thistle", "You? At my gate?", "Mind the gate, then!"],
	["Captain Briar", "My wall says no.", "It was a good wall."],
	["Captain Anvil", "Break it. I'll rebuild it.", "Out of bricks. Out of luck."],
	["Captain Riptide", "Try hitting a moving keep!", "I feel seasick."],
	["Captain Mirage", "Which crown is mine?", "You picked the right one."],
	["Captain Talon", "Watch the bottom blocks!", "All that shuffling for nothing."],
	["Captain Delver", "My keep won't sit still.", "Back down the mine."],
	["Captain Dusk", "Your time runs out here.", "Time's up for me."],
	["Captain Tempest", "Storms only make me taller.", "The storm has passed."],
	["Lord Redthorn", "Two crowns. One lord.", "Take it. It was heavy."],
]
const NOTE_BOSS_WALL: String = "Boss: a shield wall guards the rival's keep. Break it, or lob over it."
const NOTE_BOSS_REBUILD: String = "Boss: this keep rebuilds a block every %d turns."
const NOTE_BOSS_BARGE: String = "Boss: the rival's tower stands on a barge that drifts each turn."
const DAILY: String = "Daily"
const DAILY_HEAD: String = "Daily siege"
const DAILY_NOTE: String = "One battle a day, the same for everyone. Win it for %d Gold or more and keep your streak going."
const DAILY_DONE: String = "Won today. Come back tomorrow for a new siege."
const DAILY_PLAY: String = "Play the daily siege"
const DAILY_AGAIN: String = "Play it again"
const DAILY_STREAK: String = "Streak: %d days"
const DAILY_BUTTON: String = "Daily   %s"
const DAILY_READY: String = "New siege ready"
const DAILY_NEW: String = "New"
const DAILY_WON: String = "Won"
const DAILY_TITLE: String = "Daily siege: %s"
const DAILY_FAIR: String = "Everyone fights with the Field Tank and no upgrades. Powers today: %s."
const DAILY_FAIR_BARE: String = "Everyone fights with the Field Tank and no upgrades."
const DAILY_AT_RISK: String = "You missed yesterday. Win today and your streak carries on."
const DAILY_FORGIVES: String = "Miss a day and a win the next day saves your streak, once a week."
const DAILY_SHARE: String = "Share"
const DAILY_COPIED: String = "Copied. Paste it anywhere."
const TWIST_NAMES: Array[String] = ["Iron only", "Timber only", "Gale", "Bare cannons", "Long shot", "Tall towers", "Beat the clock"]
const TWIST_TEXT: Array[String] = [
	"Both towers are built from iron alone.",
	"Both towers are built from wood and beams alone.",
	"The wind blows hard and shifts every turn.",
	"No power shots for either side, only the Ball.",
	"The rival's keep stands far away.",
	"Both towers start six blocks high.",
	"Win within 8 turns.",
]
## One mark per shot in a shared result: missed, hit, brought blocks down, felled the crown.
const SHARE_MARKS: Array[String] = ["⬜", "🟦", "🟧", "👑"]
const MARK_NAMES: Array[String] = ["Miss", "Hit", "Smash", "Crown"]
const SHARE: String = "Siege Stack daily, %d %s %d\n%s  %s\n%s\n%s"
const MONTHS: Array[String] = ["Jan", "Feb", "Mar", "Apr", "May", "Jun", "Jul", "Aug", "Sep", "Oct", "Nov", "Dec"]
const CARD_SHOT: String = "1 shot"
const CARD_SHOTS: String = "%d shots"
const CARD_LOST: String = "%d blocks lost"
const CARD_LOST_ONE: String = "1 block lost"
const CARD_FIRST_TRY: String = "first try"
const CARD_TRY: String = "try %d"
const DAILY_PAID: String = "Daily siege: +%d Gold, streak %d"
const RUN: String = "Siege Run"
const RUN_BUTTON: String = "Siege Run   %s"
const RUN_NEW: String = "New"
const RUN_BEST: String = "Best %d"
const RUN_ROUND: String = "Round %d"
const RUN_BOSS_ROUND: String = "Round %d, boss"
const RUN_NOTE: String = "Win battle after battle. Each win brings a boon that lasts for the run, and a harder rival. One loss ends it."
const RUN_GEAR: String = "Your tank, powers and Armory upgrades come along. Each round won pays Gold."
const RUN_BEST_LINE: String = "Best run: %d rounds won"
const RUN_BEST_ONE: String = "Best run: 1 round won"
const RUN_NO_BEST: String = "No rounds won yet"
const RUN_START: String = "Start a run"
const RUN_GO: String = "Fight round %d"
const RUN_BOONS: String = "Your boons"
const RUN_NO_BOONS: String = "None yet. Win a round to pick one."
const RUN_PICK: String = "Pick a boon"
const RUN_WON: String = "Round %d won"
const RUN_OVER: String = "Run over"
const RUN_SUMMARY: String = "Rounds won: %d"
const RUN_RECORD: String = "A new best!"
const RUN_AGAIN: String = "New run"
const RUN_TASK: String = "Daily task done"
const RUN_TASKS: String = "%d daily tasks done"
const RUN_LATER: String = "Stop for now"
const RUN_COUNT: String = "%s x%d"
const BOON_NAMES: Dictionary = {
	"blocks": "Sturdy blocks",
	"crown": "Gilded crown",
	"ball": "Heavy Ball",
	"shove": "Big shove",
	"steady": "Firm footing",
	"guide": "Long sight",
	"charge": "Spare powder",
	"calm": "Calm air",
	"taller": "Head start",
	"sapper": "Sappers",
}
const BOON_TEXT: Dictionary = {
	"blocks": "Your blocks get 20% more hit points.",
	"crown": "Your crown gets 2 more hit points.",
	"ball": "Your Ball deals 20% more damage.",
	"shove": "Your shots shove blocks 12% further.",
	"steady": "Rival shots shove your blocks 15% less.",
	"guide": "Your aim guide is 30% longer.",
	"charge": "One more charge of every power you bring.",
	"calm": "Wind pushes your shots 30% less.",
	"taller": "Start each battle with one more stone block.",
	"sapper": "The rival's first blocks are 12% weaker.",
}
const TASKS_HEAD: String = "Today's tasks"
const TASKS_NOTE: String = "%d Gold each. New tasks every day."
const TASK_DONE: String = "Done"
const TASK_COUNT: String = "%d / %d"
const TASK_PAID: String = "Task done, %s: +%d Gold"
const TASK_NAMES: Dictionary = {
	"win": "Win %d battles",
	"crit": "Land %d high hits",
	"power": "Fire %d power shots",
	"build": "Build %d blocks",
	"safe": "Win %d battle without losing a block",
	"par": "Win %d battle under par",
	"tank": "Win %d battle with a bought tank",
	"daily": "Win %d daily siege",
}
const CHEST_HEAD: String = "Chapter chests"
const CHEST_NOTE: String = "Chest Gold comes as soon as a chapter's stars reach 10, 20 and 30."
const CHEST_ROW: String = "%s: %d of 30 stars"
const CHEST_PAID: String = "Chapter chest: +%d Gold"
const NOTE_NEW_TANK: String = "New tank in the Armory: the %s."
const LOADOUT_ON: String = "Bringing"
const LOADOUT_OFF: String = "Bring"
const LOADOUT_A11Y: String = "%s, %s"
const ARMORY_NAMES: Dictionary = {"cannon": "Cannon", "keep": "Keep"}
const ARMORY_TEXT: Dictionary = {
	"ball": "+10% damage and +6% shove a level.",
	"boulder": "+10% damage and +6% shove a level, a charge more at levels 3 and 5.",
	"firepot": "+10% damage and +6% shove a level, a charge more at levels 3 and 5.",
	"kite": "+10% damage and +6% shove a level, a charge more at levels 3 and 5.",
	"splitter": "+10% damage and +6% shove a level, a charge more at levels 3 and 5.",
	"homing": "+10% damage and +6% shove a level, a charge more at levels 3 and 5.",
	"drill": "+10% damage and +6% shove a level, a charge more at levels 3 and 5.",
	"airstrike": "+10% damage and +6% shove a level, a charge more at levels 3 and 5.",
	"rambolt": "+10% damage and +6% shove a level, a charge more at levels 3 and 5.",
	"chain": "+10% damage and +6% shove a level, a charge more at levels 3 and 5.",
	"repair": "A charge more at levels 3 and 5.",
	"cannon": "Aim guide 20% longer and 3% more top speed a level.",
	"keep": "Your blocks get 10% more hit points a level, your crown half a point.",
}
const SHOT_LEFT: String = "x%d"
const SHOT_LOCKED: String = "Ch %d"
const A11Y_SHOT: String = "%s shot, %s"
const A11Y_SHOT_LEFT: String = "%d left"
const A11Y_SHOT_ALWAYS: String = "always ready"
const A11Y_SHOT_LOCKED: String = "unlocks in chapter %d"
const NOTE_KINDS: String = "You can only build %s here."
const NOTE_FORTIFIED: String = "The rival's tower is fortified: its first blocks are %d%% tougher and slide less when hit."
const NOTE_TURN_LIMIT: String = "Win within %d turns."
const NOTE_FOCUS_CROWN: String = "This rival aims high, at your crown."
const NOTE_FOCUS_BASE: String = "This rival aims low, at the base of your tower."
const NOTE_JOIN: String = "  "
const AND: String = " and "

const COACH_AIM: String = "Drag back, then let go to fire"
const COACH_BUILD: String = "Tap a block to build under your crown"
const COACH_PLACE: String = "Slide it straight, then tap Place"
## Lessons by id, eight words at most.
const LESSONS: Dictionary = {
	"weight": "Heavier tower, harder hits",
	"lean": "Their tower leans. Push it past the edge",
	"wind": "Wind bends your shot",
	"loan": "Bruna lends you a Boulder. Tap it",
}
const UNLOCK_LOAN: String = "Win on to level %d: Bruna lends you her Boulder."
const UNLOCK_BOULDER: String = "Win this chapter and Bruna's Boulder joins you for good."
const UNLOCK_POWER: String = "Win this chapter to open the %s."
const UNLOCK_TANK: String = "Win this chapter to open the %s in the Armory."
const GOAL_STAR: Array[String] = ["", "Next star: win in %d turns or fewer.", "Next star: lose no blocks."]
const GOAL_CHEST_ONE: String = "1 more star opens a chest with %d Gold."
const GOAL_CHEST: String = "%d more stars open a chest with %d Gold."
const GOAL_DAILY: String = "Today's daily siege is waiting."
const CLOSE_CROWN_ONE: String = "So close: the rival's crown had 1 hit left."
const CLOSE_CROWN: String = "So close: the rival's crown had %d hits left."
const CLOSE_LEAN: String = "So close: the rival's tower leaned %d%% of the way over."

const WIN_HEAD: String = "Victory"
const LOSE_HEAD: String = "Your crown fell"
const LOSE_TURNS_HEAD: String = "Out of turns"
const TROPHIES: String = "Trophies"
const TROPHY_COUNT: String = "%d of %d"
const TROPHY_NOTE: String = "Earned by playing, never bought. Crowns and banners change looks only."
const TROPHY_HEADS: Dictionary = {"crown": "Crowns", "banner": "Banners", "feat": "Achievements"}
const TROPHY_PLAIN: Dictionary = {"crown": "Gold crown", "banner": "Blue banner"}
const TROPHY_NAMES: Dictionary = {
	"crown:leaf": "Oak crown",
	"crown:spike": "Iron crown",
	"crown:jewel": "Jewel crown",
	"crown:star": "Night crown",
	"crown:sun": "Sun crown",
	"crown:flame": "Ember crown",
	"crown:moon": "Moon crown",
	"crown:bolt": "Storm crown",
	"banner:chevron": "Chevron banner",
	"banner:cross": "Cross banner",
	"banner:stripes": "Striped banner",
	"banner:tower": "Tower banner",
	"banner:waves": "River banner",
	"banner:rays": "Dawn banner",
	"banner:swords": "Marcher's banner",
	"banner:diamonds": "Diamond banner",
	"feat:first_win": "Crown down",
	"feat:ten_keeps": "Ten keeps",
	"feat:halfway": "Halfway there",
	"feat:kingdom": "The whole kingdom",
	"feat:polish": "Clean work",
	"feat:perfectionist": "Perfectionist",
	"feat:star_keeper": "Star keeper",
	"feat:every_star": "Every last star",
	"feat:captain": "Captain's hat",
	"feat:five_captains": "Five hats",
	"feat:two_days": "Back again",
	"feat:week": "Week on the wall",
	"feat:march": "On the march",
	"feat:long_march": "The long march",
	"feat:chest": "Treasure",
	"feat:tinker": "Tinkerer",
	"feat:master": "Master smith",
	"feat:full_yard": "Full yard",
	"feat:tasks": "Odd jobs",
	"feat:untouched": "Not a scratch",
}
## How each kind of entry is earned. {n} is its goal.
const TROPHY_HOW: Dictionary = {
	"levels": "Win {n} different levels",
	"threes": "Win 3 stars on {n} levels",
	"stars": "Collect {n} stars",
	"streak": "Reach a {n} day daily streak",
	"run": "Win {n} rounds in one Siege Run",
	"upgrades": "Buy {n} Armory upgrades",
	"best_gear": "Take one Armory item to level {n}",
	"tanks": "Own all {n} tanks",
	"tasks": "Finish {n} daily tasks",
}
const TROPHY_HOW_CAPTAIN: String = "Beat %s on level %d"
const TROPHY_HOW_FEATS: Dictionary = {
	"first_win": "Win your first level",
	"captain": "Beat a Redthorn captain",
	"five_captains": "Beat 5 Redthorn captains",
	"chest": "Open a chapter chest",
	"untouched": "Win level 6 or later without losing a block",
}
const TROPHY_PROGRESS: String = "%s (%d of %d)"
const TROPHY_WORN: String = "In use"
const TROPHY_WEAR: String = "Tap to use"
const TROPHY_LOCKED: String = "Locked"
const TROPHY_DONE: String = "Done"
const TROPHY_NEW: String = "Trophy earned"
const TROPHIES_NEW: String = "%d trophies earned"
const TROPHY_MORE: String = "and %d more"
const TROPHIES_OPEN: String = "See trophies"
const OK: String = "OK"
const DUEL: String = "Duel"
const DUEL_NOTE: String = "Two players, one phone. Blue is on the left, Red on the right. Both get the same tower, blocks and powers, and no upgrades. Whoever goes second gets one extra block."
const DUEL_START: String = "Start"
const DUEL_FIELD: String = "Distance"
const DUEL_FIELDS: Array[String] = ["Short", "Long"]
const DUEL_WIND: String = "Wind"
const DUEL_WINDS: Array[String] = ["Off", "On"]
const DUEL_BEST: String = "Match"
const DUEL_BESTS: Array[String] = ["1 round", "Best of 3"]
const DUEL_TAP: String = "Tap when you are ready"
const DUEL_TURN: String = "Turn %d"
const SIDES: Array[String] = ["Blue", "Red"]
const SIDE_TURN: String = "%s's turn"
const DUEL_ROUND_WON: String = "%s wins the round"
const DUEL_WON: String = "%s wins!"
const DUEL_SCORE: String = "Blue %d   Red %d"
const DUEL_NEXT: String = "Next round"
const DUEL_SETUP: String = "Duel setup"
const DUEL_REMATCH: String = "Rematch"
const DUEL_NO_PAY: String = "Duels pay no Gold or stars."
const STAR_WIN: String = "Win the battle"
const STAR_PAR: String = "Win in %d turns or fewer"
const STAR_SAFE: String = "Lose no blocks"
const TURNS_TAKEN: String = "%d turns"
const NEXT: String = "Next"
const RETRY: String = "Retry"
const MENU: String = "Levels"
const HELP_HEAD: String = "A tough one. Take a boost for the next try?"
const HELP_NAMES: Dictionary = {"sight": "Long sight", "powder": "Spare powder", "stone": "Head start"}
const HELP_TEXT: Dictionary = {
	"sight": "Aim guide +60%",
	"powder": "+1 of each power",
	"stone": "+1 stone block",
}
const NOTE_HELP: String = "Boost: %s."
const TIP_TOPPLE: String = "Tip: keep the plumb line inside your tower. Place blocks back over the centre after a hit."
const TIP_TURNS: String = "Tip: a heavier tower hits harder. Place iron or stone, then fire in the same turn."
const TIP_SHOT: String = "Tip: wind pushes every shot. Watch the chevrons and the clouds before you let go."

const SOUND: String = "Sound"
const MUSIC: String = "Music"
const VIBRATION: String = "Vibration"
const SCREEN_SHAKE: String = "Screen shake"
const CREW_SPEECH: String = "Crew speech"
const FINE_AIM: String = "Fine aim"
const REDUCE_MOTION: String = "Reduce motion"
const REPLAY_TUTORIAL: String = "Replay tutorial"
const TUTORIAL_RESET: String = "The tutorial will play on level 1."
const CREDITS: String = "Credits"
const LOG: String = "Play log"
const LOG_NOTE: String = "This stays on your phone unless you share it."
const LOG_HEAD: String = "Siege Stack %s"
const LOG_PLAYED: String = "Time played: %s"
const LOG_SHOT: String = "First shot after: %s"
const LOG_WIN: String = "First win after: %s"
const LOG_LAST: String = "Last level played: %s"
const LOG_LOSSES: String = "Losses: %s"
const LOG_LOSS: String = "level %d x%d"
const PRIVACY: String = "Privacy policy"
const PRIVACY_URL: String = "https://nikhil914.github.io/siege-stack/privacy/"
const CREDIT_LINES: Array[String] = [
	"Design and code by the Siege Stack developer.",
	"Font: Fredoka by The Fredoka Project Authors, SIL Open Font License 1.1.",
	"Art is drawn in code. Sounds are made in code.",
]
const VERSION: String = "Version %s"
const ON: String = "On"
const OFF: String = "Off"
const CLOSE: String = "Close"

const UPDATE_HEAD: String = "Update available"
const UPDATE_NOTE: String = "A new version of Siege Stack is ready. It downloads while you play."
const UPDATE_REQUIRED_NOTE: String = "This update is important. The game restarts when it is done."
const UPDATE: String = "Update"
const LATER: String = "Later"
const UPDATE_READY_HEAD: String = "Update downloaded"
const UPDATE_READY_NOTE: String = "The game closes for a moment. Your progress is kept."
const UPDATE_RESTART: String = "Restart to update"
const UPDATE_FAILED_HEAD: String = "Update didn't finish"
const UPDATE_FAILED_NOTE: String = "Check your connection and try again."
const TRY_AGAIN: String = "Try again"

const QUIT_HEAD: String = "Quit Siege Stack?"
const KEEP_PLAYING: String = "Keep playing"
const QUIT: String = "Quit"

const A11Y_FIELD: String = "Battlefield. Your tower weight %s, rival tower weight %s. %s."
const A11Y_STARS: String = "%d of 3 stars"
const A11Y_PAUSE: String = "Pause"
const A11Y_BACK: String = "Back"
const A11Y_LEVEL: String = "Level %d, %s, %s"
const A11Y_BOSS: String = "Boss, %s. "
const A11Y_NEW: String = "New here: %s. "
## Boss twists by SiegeBoss value.
const BOSS_NAMES: Array[String] = ["chapter keep", "shield wall", "rebuilding keep", "drifting barge", "twin crowns", "shifting base", "war banner"]
const NEW: String = "New"
const CARD_BOSS: String = "Boss: %s"
const CARD_DONE: String = "All stars won."
const CARD_MISSING: String = "For 3 stars: win in %d turns or fewer and lose no blocks."
const PLAY_AGAIN: String = "Play"
const A11Y_CHEST: String = "Chest at %d stars, %d Gold, %s"
const CHEST_OPENED: String = "opened"
const CHEST_SHUT: String = "closed"

# Words that pop up over hits.
const POP_CRACK: String = "Crack!"
const POP_SMASH: String = "Smash!"
const POP_TOPPLE: String = "Topple!"
const POP_CROWN: String = "Crown down!"
const CAUSE_SLID: String = "Slid past its edge"
const CAUSE_BROKE: String = "Block broke"
const POP_BOOM: String = "Boom!"
const POP_HIGH: String = "High hit!"
const POP_REPAIR: String = "Mended!"

# What the crews say. Short, so a bubble stays small.
const SAY_FIRE: Array[String] = ["Fire!", "Steady...", "Up and over!", "Mind the wind!"]
const SAY_RIVAL_FIRE: Array[String] = ["Take that!", "Here it comes!", "Duck!", "Hah!"]
const SAY_HIT: Array[String] = ["Ow!", "Hold together!", "Not the crown!", "Brace!"]
const SAY_REPAIR: Array[String] = ["Patched up!", "Good as new!", "Hold steady!"]
const SAY_MISS: Array[String] = ["Phew!", "Too close!", "Missed us!"]
const SAY_CROWN_WON: Array[String] = ["Hooray!", "Down it goes!"]
const SAY_CROWN_LOST: Array[String] = ["Oh no!", "The crown!"]
