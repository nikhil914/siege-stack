class_name BattleView
extends Control
## One battle screen: HUD, the field and the build bar. Runs the turns; the rules live in SiegeGame.

signal finished(won: bool, stars: int, text: String)
signal pause_requested

enum Mode { AIM, PLACE, BUSY }
enum Coach { OFF, AIM, BUILD, PLACE }

const RIVAL_DELAY: float = 0.35
const BAR_H: int = 132
const HUD_H: int = 124
const KIND_W: int = 300
const SHOT_W: int = 112
## Delay before the result sheet, so the last fall stays on screen.
## Time the field stays clear after the last fall, before the result. A tap skips it.
const END_HOLD: float = 1.2
const END_HOLD_CALM: float = 0.4

var balance: SiegeBalance
var game: SiegeGame
var canvas: BattleCanvas
var mode: Mode = Mode.AIM
var place_kind: int = -1
var level_index: int = 0
var coach: Coach = Coach.OFF

var _rival: SiegeAI
var run_played: Dictionary = {}
var _timer: Timer
var _done: bool = false
var _coach_fired: bool = false
var _you_weight: Label
var _you_blocks: Label
var _rival_weight: Label
var _turn_pill: PanelContainer
var _turn_label: Label
var _turn_count: Label
var _wind: WindGauge
var _coach_label: Label
var _kind_buttons: Array[Button] = []
var _kind_ids: PackedInt32Array = PackedInt32Array()
var _kind_pulse: Tween
var _place_button: Button
## ShotKind the player will fire next. Goes back to the Ball after every shot.
var shot_kind: int = ShotKind.BALL
var _shots: HBoxContainer
var _shot_buttons: Array[Button] = []
## ShotKind on each chip: the Ball, then the powers brought.
var _shot_ids: Array[int] = []
var _cancel_button: Button
var _was_mine: bool = true
## True once the player has fired or built, which hides the level note.
var _acted: bool = false
## Waiting to give the result while the field is held clear.
var _end: Callable = Callable()
## The lesson on show (see Lessons), or "", and whether this battle has had its one.
var lesson: String = ""
var _taught: bool = false
## The Ball's hit before the last build, for the weight lesson.
var _hit_before: float = 0.0
var _wind_card: PanelContainer
## The captain of this keep (see Captains), empty away from a chapter's last level.
var captain: Dictionary = {}
## The side playing by touch: the player's, or whoever's turn it is in a duel.
var me: int = SiegeGame.PLAYER
var is_duel: bool = false
var _handover: Control
var _captain_card: PanelContainer
var _pulse: Tween
var _pulsing: Control


## Gold this battle paid, once it is over, and the lines saying where it came from.
var paid: int = 0
var paid_lines: PackedStringArray = PackedStringArray()
## True for the daily siege, which saves no stars.
var is_daily: bool = false
## The day this battle started on, so one that runs past midnight still counts for it.
var daily_day: int = 0
## True for a Siege Run round, which saves no stars.
var is_run: bool = false
## The boost taken for this try (see SiegeHelp), or "".
var help_id: String = ""


func setup(bal: SiegeBalance, level: int, with_coach: bool = false, daily: SiegeLevel = null, run: Dictionary = {}, help: String = "") -> void:
	balance = bal
	level_index = level
	is_daily = daily != null
	daily_day = SiegeDaily.today()
	is_run = not run.is_empty()
	run_played = run
	var lv: SiegeLevel = bal.levels[level]
	if is_daily:
		lv = daily
	elif is_run:
		lv = SiegeRun.level(bal, run)
	game = SiegeGame.new(bal, lv)
	if is_daily:
		# The same for everyone: no upgrades, the first tank and the day's powers.
		game.chapter = ShotKind.LAST_CHAPTER
		game.loadout = SiegeDaily.daily_powers(daily_day)
	else:
		game.gear = Save.gear()
		game.chapter = bal.chapter_of(level)
		game.tank = Save.tank()
		game.boss = SiegeBoss.for_level(bal, level)
		if not is_run:
			captain = Captains.of_level(level, bal.levels_per_chapter)
		help_id = help
		game.boons = SiegeHelp.boons(help)
		if not is_run and level == Lessons.LOAN_LEVEL and not _boulder_open():
			game.loan = ShotKind.BOULDER
		if is_run:
			# Powers follow the player's own progress, not the level the round is built on.
			game.chapter = bal.chapter_of(Save.next_level(bal.levels.size()))
			game.boss = SiegeRun.boss(SiegeRun.round_of(run))
			game.boons = SiegeRun.boons(run)
			game.rival_might = SiegeRun.might(run)
		if ShotKind.opened(game.chapter).size() > 0:
			game.loadout = ShotKind.loadout(game.chapter, Save.loadout(), TankKind.LOADOUT[game.tank])
	game.start()
	_rival = SiegeAI.new(game)
	coach = Coach.AIM if with_coach else Coach.OFF
	_build_ui()
	_pick_lesson()
	_set_mode(Mode.AIM)


## Two people, one phone. Nothing about a duel is saved.
func setup_duel(bal: SiegeBalance, duel: Dictionary) -> void:
	balance = bal
	is_duel = true
	level_index = SiegeDuel.BACKDROP_LONG if duel["long"] else SiegeDuel.BACKDROP_SHORT
	game = SiegeDuel.game(bal, duel)
	_build_ui()
	_hand_over()


## Waits for a tap before the next side's turn, so nobody fires the other's shot.
func _hand_over() -> void:
	me = game.turn
	canvas.take_side(me)
	shot_kind = ShotKind.BALL
	canvas.aim_kind = ShotKind.BALL
	_set_mode(Mode.BUSY)
	_handover = CenterContainer.new()
	_handover.set_anchors_preset(Control.PRESET_FULL_RECT)
	_handover.mouse_filter = Control.MOUSE_FILTER_STOP
	var card: PanelContainer = Ui.panel(Color(Ui.SURFACE, 0.95))
	var words: VBoxContainer = Ui.vbox(Ui.S1)
	words.custom_minimum_size = Vector2(620, 0)
	var head: HBoxContainer = Ui.hbox(Ui.S2)
	head.alignment = BoxContainer.ALIGNMENT_CENTER
	var flag: FlagSwatch = FlagSwatch.new()
	flag.colour = Ui.PLAYER if me == SiegeGame.PLAYER else Ui.RIVAL
	flag.forked = me == SiegeGame.RIVAL
	head.add_child(flag)
	var title: Label = Ui.label(Str.SIDE_TURN % Str.SIDES[me], Ui.FONT_BIG)
	title.autowrap_mode = TextServer.AUTOWRAP_OFF
	head.add_child(title)
	words.add_child(head)
	words.add_child(Ui.label(Str.DUEL_TAP, Ui.FONT_SMALL, Ui.MUTED))
	card.add_child(Ui.margin(words, Ui.S3))
	_handover.add_child(card)
	for c: Control in _handover.find_children("*", "Control", true, false):
		c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_handover.focus_mode = Control.FOCUS_ALL
	_handover.accessibility_name = "%s. %s" % [Str.SIDE_TURN % Str.SIDES[me], Str.DUEL_TAP]
	_handover.gui_input.connect(func(e: InputEvent) -> void:
		if (e is InputEventMouseButton and e.pressed) or e.is_action_pressed("ui_accept"):
			_handover.accept_event()
			take_over())
	add_child(_handover)
	# Above the field, below the pause button.
	move_child(_handover, canvas.get_index() + 1)
	if is_inside_tree():
		_handover.grab_focus.call_deferred()


func take_over() -> void:
	if _handover == null:
		return
	_handover.queue_free()
	_handover = null
	Sfx.play("tap")
	Sfx.touch("tick")
	_set_mode(Mode.AIM)


## Whether the player has won the whole first chapter, so Bruna's Boulder is theirs.
func _boulder_open() -> bool:
	return Save.stars(balance.levels_per_chapter * ShotKind.unlock_chapter(ShotKind.BOULDER, SiegeGame.PLAYER) - 1) > 0


func _pick_lesson() -> void:
	if _taught or coach != Coach.OFF or is_daily or is_run or is_duel:
		return
	var id: String = Lessons.due(level_index, game, Save.lesson_seen)
	# A level's own note goes first. The loan can't wait, as it is there to be used.
	if id == Lessons.LOAN or _acted or level_note() == "":
		_teach(id)


func _teach(id: String) -> void:
	lesson = id
	_taught = _taught or id != ""


## The player has done what the lesson was about, so it goes and stays gone.
func _end_lesson() -> void:
	if lesson != "":
		Save.learn(lesson)
		lesson = ""


## What is new or unusual about this level, in a sentence or two. Empty for a plain level.
func level_note() -> String:
	if is_duel:
		return ""
	if is_daily:
		return Str.TWIST_TEXT[SiegeDaily.twist(daily_day)]
	var lv: SiegeLevel = game.level
	var parts: PackedStringArray = PackedStringArray()
	if help_id != "":
		parts.append(Str.NOTE_HELP % Str.HELP_NAMES[help_id])
	if Str.NOTE_NEW_KIND.has(lv.new_kind):
		parts.append(Str.NOTE_NEW_KIND[lv.new_kind])
	var kinds: PackedInt32Array = game.kinds(SiegeGame.PLAYER)
	if kinds.size() <= 2 and balance.blocks.size() > 3:
		var words: PackedStringArray = PackedStringArray()
		for k: int in kinds:
			words.append(balance.blocks[k].title)
		parts.append(Str.NOTE_KINDS % Str.AND.join(words))
	if not is_run and level_index % maxi(balance.levels_per_chapter, 1) == 0:
		var chapter: int = balance.chapter_of(level_index)
		for k: int in range(1, ShotKind.COUNT):
			if ShotKind.unlock_chapter(k, SiegeGame.PLAYER) == chapter and game.has_powers(SiegeGame.PLAYER):
				parts.append(Str.NOTE_NEW_SHOT[k])
		for t: int in range(1, TankKind.COUNT):
			if TankKind.UNLOCK[t] == chapter:
				parts.append(Str.NOTE_NEW_TANK % Str.TANKS[t])
		for k: int in range(1, ShotKind.COUNT):
			if ShotKind.unlock_chapter(k, SiegeGame.RIVAL) == chapter and game.has_powers(SiegeGame.RIVAL):
				parts.append(Str.NOTE_RIVAL_SHOT % Str.SHOTS[k])
	match game.boss:
		SiegeBoss.WALL:
			parts.append(Str.NOTE_BOSS_WALL)
		SiegeBoss.REBUILD:
			parts.append(Str.NOTE_BOSS_REBUILD % SiegeBoss.REBUILD_EVERY)
		SiegeBoss.BARGE:
			parts.append(Str.NOTE_BOSS_BARGE)
		SiegeBoss.TWIN:
			parts.append(Str.NOTE_BOSS_TWIN)
		SiegeBoss.SWAP:
			parts.append(Str.NOTE_BOSS_SWAP % SiegeBoss.SWAP_EVERY)
		SiegeBoss.BANNER:
			parts.append(Str.NOTE_BOSS_BANNER)
	if lv.rival_toughness > 1.0:
		parts.append(Str.NOTE_FORTIFIED % roundi((lv.rival_toughness - 1.0) * 100.0))
	match lv.ai_focus:
		SiegeAI.Focus.CROWN:
			parts.append(Str.NOTE_FOCUS_CROWN)
		SiegeAI.Focus.BASE:
			parts.append(Str.NOTE_FOCUS_BASE)
	if lv.turn_limit > 0:
		parts.append(Str.NOTE_TURN_LIMIT % lv.turn_limit)
	return Str.NOTE_JOIN.join(parts)


func level_title() -> String:
	if is_duel:
		return Str.DUEL
	if is_daily:
		return Str.DAILY_TITLE % Str.TWIST_NAMES[SiegeDaily.twist(daily_day)]
	if is_run:
		return "%s  %s" % [Str.RUN, Str.RUN_ROUND % SiegeRun.round_of(run_played)]
	return "%s  %s" % [Str.LEVEL_N % (level_index + 1), game.level.title]


## What the result sheet shows: a heading, one row per star and a tip after a loss.
func result_info() -> Dictionary:
	var won: bool = game.state == SiegeGame.State.WON
	var out_of_turns: bool = not won and game.towers[SiegeGame.PLAYER].has_crown()
	var rows: Array = [
		[Str.STAR_WIN, won],
		[Str.STAR_PAR % game.level.par_turns, won and game.turns <= game.level.par_turns],
		[Str.STAR_SAFE, won and game.player_blocks_lost == 0],
	]
	var head: String = Str.WIN_HEAD
	var tip: String = ""
	if not won:
		head = Str.LOSE_TURNS_HEAD if out_of_turns else Str.LOSE_HEAD
		tip = Str.TIP_TURNS if out_of_turns else Str.TIP_TOPPLE
		if not out_of_turns and game.towers[SiegeGame.RIVAL].block_count() >= game.towers[SiegeGame.PLAYER].block_count():
			tip = Str.TIP_SHOT
	var reward: String = Str.GOLD_EARNED % paid if paid > 0 else ""
	if not paid_lines.is_empty():
		reward += "\n" + "\n".join(paid_lines)
	return {"head": head, "rows": rows, "tip": tip, "reward": reward, "gold": paid, "extras": paid_lines, "close": "" if won else _closeness()}


## A true word on how close a lost battle came, or "" when it was not close.
func _closeness() -> String:
	var hits: int = SiegeGoal.crown_hits_left(game)
	if hits > 0 and hits <= SiegeGoal.CROWN_HITS:
		return Str.CLOSE_CROWN_ONE if hits == 1 else Str.CLOSE_CROWN % hits
	var lean: int = SiegeGoal.lean_percent(game)
	return Str.CLOSE_LEAN % lean if lean >= roundi(SiegeGoal.LEAN * 100.0) else ""


## Pays the battle's Gold once, before the result sheet saves the stars: the battle itself, the
## daily siege bonus, finished daily tasks and any chapter chest the new stars open.
func _pay() -> void:
	var won: bool = game.state == SiegeGame.State.WON
	var day: int = SiegeDaily.today()
	paid_lines = PackedStringArray()
	if is_daily:
		paid = Armory.pay(won, false, game.stars(), 0)
		Save.add_gold(paid)
		var bonus: int = Save.finish_daily(daily_day, won, game.stars(), game.player_blocks_lost, game.marks)
		if bonus > 0:
			paid += bonus
			paid_lines.append(Str.DAILY_PAID % [bonus, Save.daily_streak(daily_day)])
	elif is_run:
		if won:
			paid = Save.win_run_round()
		else:
			Save.end_run()
	else:
		Save.count_result(level_index, won)
		Save.log_result(level_index, won)
		var before: int = Save.stars(level_index)
		paid = Armory.pay(won, before == 0, game.stars(), maxi(0, game.stars() - before))
		Save.add_gold(paid)
		if won and game.stars() > before:
			var per: int = maxi(balance.levels_per_chapter, 1)
			var chapter: int = balance.chapter_of(level_index)
			var total: int = Save.chapter_stars(chapter, per) + game.stars() - before
			var chest: int = Save.open_chests(chapter, total)
			if chest > 0:
				paid += chest
				paid_lines.append(Str.CHEST_PAID % chest)
	if won and not is_daily and not is_run and level_index >= Trophies.UNTOUCHED_FROM and game.player_blocks_lost == 0:
		Save.set_value("untouched", 1)
	var has_powers: bool = not ShotKind.opened(game.chapter).is_empty()
	var done: Array[String] = Save.add_task_gains(day, SiegeDaily.gains(game, is_daily), Save.owned_tank_count() > 1, has_powers)
	for id: String in done:
		paid += SiegeDaily.TASK_PAY
		paid_lines.append(Str.TASK_PAID % [Str.TASK_NAMES[id] % SiegeDaily.TASKS[id], SiegeDaily.TASK_PAY])


func _build_ui() -> void:
	_timer = Timer.new()
	_timer.one_shot = true
	_timer.timeout.connect(_rival_turn)
	add_child(_timer)

	canvas = BattleCanvas.new()
	canvas.game = game
	canvas.level_index = level_index
	canvas.captain = captain
	if not is_duel:
		canvas.crown_style = Save.worn("crown")
		canvas.banner_mark = Save.worn("banner")
	canvas.set_anchors_preset(Control.PRESET_FULL_RECT)
	canvas.fired.connect(_on_canvas_fired)
	canvas.ghost_moved.connect(_on_ghost_moved)
	canvas.place_requested.connect(func() -> void: confirm_place())
	add_child(canvas)

	var root: VBoxContainer = Ui.vbox(0)
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(root)
	var top: MarginContainer = Ui.margin(_build_hud(), Ui.S3)
	top.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(top)
	var middle: Control = Ui.spacer()
	root.add_child(middle)
	_coach_label = Ui.label("", Ui.FONT, Ui.TEXT)
	_coach_label.add_theme_constant_override("outline_size", 12)
	_coach_label.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.7))
	_coach_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_coach_label.accessibility_live = DisplayServer.LIVE_POLITE
	root.add_child(_coach_label)
	var bottom: MarginContainer = Ui.margin(_build_bar(), Ui.S3)
	bottom.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(bottom)
	canvas.top_inset = HUD_H + Ui.S3 * 2
	canvas.bottom_inset = BAR_H + Ui.S3 * 2
	if not captain.is_empty():
		_build_captain_card()


## Who holds this keep, shown until the player acts.
func _build_captain_card() -> void:
	_captain_card = Ui.panel(Color(Ui.SURFACE, 0.92), Ui.RADIUS_SMALL)
	_captain_card.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var row: HBoxContainer = Ui.hbox(Ui.S2)
	row.add_child(Sprites.picture(Crew.texture(captain["art"]), 130.0))
	var words: VBoxContainer = Ui.vbox(0)
	words.alignment = BoxContainer.ALIGNMENT_CENTER
	for l: Label in [Ui.label(captain["name"], Ui.FONT, Ui.GOLD, HORIZONTAL_ALIGNMENT_LEFT), Ui.label(captain["hello"], Ui.FONT_SMALL, Ui.TEXT, HORIZONTAL_ALIGNMENT_LEFT)]:
		l.autowrap_mode = TextServer.AUTOWRAP_OFF
		words.add_child(l)
	row.add_child(words)
	_captain_card.add_child(Ui.margin(row, Ui.S1))
	for c: Control in _captain_card.find_children("*", "Control", true, false):
		c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_captain_card)
	_captain_card.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
	_captain_card.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_captain_card.offset_top = HUD_H + Ui.S3 * 2


func _build_hud() -> HBoxContainer:
	var hud: HBoxContainer = Ui.hbox(Ui.S2)
	hud.custom_minimum_size.y = HUD_H
	hud.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var pause: Button = Ui.icon_button("pause", Str.A11Y_PAUSE, func() -> void: pause_requested.emit(), HUD_H)
	hud.add_child(pause)

	var you: PanelContainer = _card(Ui.PLAYER, false)
	var you_text: VBoxContainer = you.get_child(0).get_child(1)
	you_text.add_child(Ui.label(Str.SIDES[0] if is_duel else Str.YOU, Ui.FONT_SMALL, Ui.MUTED, HORIZONTAL_ALIGNMENT_LEFT))
	_you_weight = _hud_text(you_text)
	_you_blocks = Ui.label("", Ui.FONT_SMALL, Ui.MUTED, HORIZONTAL_ALIGNMENT_LEFT)
	you_text.add_child(_you_blocks)
	hud.add_child(you)

	var middle: VBoxContainer = Ui.vbox(4)
	middle.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	middle.alignment = BoxContainer.ALIGNMENT_CENTER
	_turn_pill = Ui.panel(Ui.PLAYER, HUD_H / 4)
	_turn_pill.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	_turn_label = Ui.label("", Ui.FONT, Ui.ON_PRIMARY)
	_turn_label.autowrap_mode = TextServer.AUTOWRAP_OFF
	_turn_label.accessibility_live = DisplayServer.LIVE_POLITE
	_turn_pill.add_child(_turn_label)
	middle.add_child(_turn_pill)
	_turn_count = Ui.label("", Ui.FONT_SMALL, Ui.TEXT)
	_turn_count.add_theme_constant_override("outline_size", 8)
	_turn_count.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.6))
	middle.add_child(_turn_count)
	hud.add_child(middle)

	_wind = WindGauge.new()
	_wind.game = game
	_wind_card = Ui.panel(Color(Ui.SURFACE, 0.88), Ui.RADIUS_SMALL)
	_wind_card.add_child(_wind)
	hud.add_child(_wind_card)

	var rival: PanelContainer = _card(Ui.RIVAL, true)
	var rival_text: VBoxContainer = rival.get_child(0).get_child(1)
	rival_text.add_child(Ui.label(Str.SIDES[1] if is_duel else Str.RIVAL, Ui.FONT_SMALL, Ui.MUTED, HORIZONTAL_ALIGNMENT_LEFT))
	_rival_weight = _hud_text(rival_text)
	hud.add_child(rival)
	return hud


## Side card: banner swatch then a column of text.
func _card(col: Color, forked: bool) -> PanelContainer:
	var p: PanelContainer = Ui.panel(Color(Ui.SURFACE, 0.88), Ui.RADIUS_SMALL)
	var sb: StyleBoxFlat = p.get_theme_stylebox("panel").duplicate()
	sb.content_margin_top = 8
	sb.content_margin_bottom = 8
	sb.content_margin_left = 20
	sb.content_margin_right = 24
	p.add_theme_stylebox_override("panel", sb)
	var row: HBoxContainer = Ui.hbox(Ui.S2)
	var flag: FlagSwatch = FlagSwatch.new()
	flag.colour = col
	flag.forked = forked
	flag.mark = "" if is_duel else Save.worn("banner")
	row.add_child(flag)
	row.add_child(Ui.vbox(0))
	p.add_child(row)
	return p


func _hud_text(parent: VBoxContainer) -> Label:
	var l: Label = Ui.label("", Ui.FONT_SMALL, Ui.TEXT, HORIZONTAL_ALIGNMENT_LEFT)
	l.autowrap_mode = TextServer.AUTOWRAP_OFF
	parent.add_child(l)
	return l


func _build_bar() -> HBoxContainer:
	var bar: HBoxContainer = Ui.hbox(Ui.S2)
	bar.custom_minimum_size.y = BAR_H
	bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var widest: float = 0.0
	for k: int in game.kinds(SiegeGame.PLAYER):
		widest = maxf(widest, balance.blocks[k].width)
	for k: int in game.kinds(SiegeGame.PLAYER):
		var def: BlockDef = balance.blocks[k]
		var kind: int = k
		var b: Button = Button.new()
		b.custom_minimum_size = Vector2(KIND_W, BAR_H)
		b.accessibility_name = "%s, %s" % [def.title, Str.BLOCK_WEIGHT % _num(def.weight)]
		var inner: HBoxContainer = Ui.hbox(Ui.S2)
		inner.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		inner.offset_left = Ui.S2
		inner.offset_right = -Ui.S2
		inner.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var sw: BlockArt.Swatch = BlockArt.Swatch.new()
		sw.colour = def.colour
		sw.pattern = BlockArt.pattern_for(balance, def)
		sw.width_share = def.width / widest
		inner.add_child(sw)
		var words: VBoxContainer = Ui.vbox(0)
		words.alignment = BoxContainer.ALIGNMENT_CENTER
		words.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var name: Label = Ui.label(def.title, Ui.FONT, Ui.TEXT, HORIZONTAL_ALIGNMENT_LEFT)
		name.mouse_filter = Control.MOUSE_FILTER_IGNORE
		name.autowrap_mode = TextServer.AUTOWRAP_OFF
		words.add_child(name)
		var w: Label = Ui.label(Str.BLOCK_WEIGHT % _num(def.weight), Ui.FONT_SMALL, Ui.MUTED, HORIZONTAL_ALIGNMENT_LEFT)
		w.mouse_filter = Control.MOUSE_FILTER_IGNORE
		w.autowrap_mode = TextServer.AUTOWRAP_OFF
		words.add_child(w)
		words.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		inner.add_child(words)
		b.add_child(inner)
		b.pressed.connect(func() -> void:
			Sfx.play("tap")
			Sfx.touch("tick")
			select_kind(kind))
		bar.add_child(b)
		_kind_buttons.append(b)
		_kind_ids.append(k)
	var gap: Control = Ui.spacer()
	bar.add_child(gap)
	_shots = Ui.hbox(Ui.S1)
	_shots.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_shots.visible = game.has_powers(SiegeGame.PLAYER)
	_shot_ids = [ShotKind.BALL]
	_shot_ids.append_array(SiegeDuel.POWERS if is_duel else game.loadout)
	if game.loan != ShotKind.BALL and not _shot_ids.has(game.loan):
		_shot_ids.append(game.loan)
	for k: int in _shot_ids:
		var kind: int = k
		var b: Button = Button.new()
		b.custom_minimum_size = Vector2(SHOT_W, BAR_H)
		var face: ShotFace = ShotFace.new()
		face.kind = k
		face.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		b.add_child(face)
		b.pressed.connect(func() -> void:
			Sfx.play("tap")
			Sfx.touch("tick")
			select_shot(kind))
		_shots.add_child(b)
		_shot_buttons.append(b)
	bar.add_child(_shots)
	_cancel_button = Ui.button_secondary(Str.CANCEL, cancel_place, 240)
	_place_button = Ui.button(Str.PLACE, confirm_place, 280)
	bar.add_child(_cancel_button)
	bar.add_child(_place_button)
	return bar


# --- Player actions ---


## Starts placing a block of this kind. Ignored outside the player's free turn.
func select_kind(kind: int) -> void:
	if mode == Mode.BUSY or not _player_free() or not _can_build(kind):
		return
	place_kind = kind
	canvas.begin_place(kind)
	if coach == Coach.BUILD:
		coach = Coach.PLACE
	_set_mode(Mode.PLACE)


## Picks the shot to fire next. Ignored outside the player's aiming turn or without a charge.
func select_shot(kind: int) -> void:
	if mode != Mode.AIM or not _player_free() or not game.can_use(me, kind):
		return
	if ShotKind.is_kit(kind):
		_repair()
		return
	shot_kind = ShotKind.BALL if shot_kind == kind else kind
	canvas.aim_kind = shot_kind
	_refresh()


## Uses the Repair Kit at once; it needs no aim and the turn goes on.
func _repair() -> void:
	var t: SiegeTower = game.towers[me]
	var o: SiegeGame.Outcome = game.repair()
	if not o.built:
		Sfx.play("invalid")
		return
	Sfx.play("place")
	Sfx.touch("tick")
	canvas.repair_fx(me)
	canvas.crew_say(me, Str.SAY_REPAIR, 1.0)
	if not t.has_crown():
		_check_end()
	_refresh()


func cancel_place() -> void:
	if mode != Mode.PLACE:
		return
	if coach == Coach.PLACE:
		coach = Coach.BUILD
	_set_mode(Mode.AIM)


## Builds the selected block where the ghost is. Returns false when the spot is not allowed.
func confirm_place() -> bool:
	if mode != Mode.PLACE or not _player_free():
		return false
	_hit_before = game.shot_damage(me, ShotKind.BALL)
	var o: SiegeGame.Outcome = game.build(place_kind, canvas.ghost_x)
	if not o.built:
		Sfx.play("invalid")
		Sfx.pattern("invalid")
		canvas.nudge_ghost()
		return false
	Sfx.play("place")
	Sfx.touch("tick")
	_acted = true
	if coach == Coach.PLACE:
		_finish_coach()
		if not Save.lesson_seen(Lessons.WEIGHT) and _num(game.shot_damage(me, ShotKind.BALL)) != _num(_hit_before):
			_teach(Lessons.WEIGHT)
	_set_mode(Mode.BUSY)
	_after_build(me)
	return true


## Fires the player's cannon. Returns false when it is not the player's free turn.
func fire(angle: float, power: float) -> bool:
	if mode != Mode.AIM or not _player_free():
		return false
	canvas.aim_angle = clampf(angle, balance.min_angle, balance.max_angle)
	canvas.aim_power = clampf(power, 0.0, 1.0)
	if coach == Coach.AIM:
		_coach_fired = true
	_acted = true
	if not is_duel:
		_end_lesson()
		Save.log_first(PlayLog.SHOT)
	var kind: int = shot_kind if game.can_use(me, shot_kind) else ShotKind.BALL
	shot_kind = ShotKind.BALL
	canvas.aim_kind = ShotKind.BALL
	play_shot(game.plan_shot(me, canvas.aim_angle, canvas.aim_power, -1, kind))
	return true


func _on_canvas_fired(angle: float, power: float) -> void:
	fire(angle, power)


func _on_ghost_moved(ok: bool) -> void:
	_place_button.disabled = not ok


func _player_free() -> bool:
	return not _done and game.state == SiegeGame.State.PLAYING and game.turn == me


func _can_build(kind: int) -> bool:
	var t: SiegeTower = game.towers[me]
	return not game.built and game.kinds(me).has(kind) and t.has_crown() and t.block_count() < balance.max_blocks


func _finish_coach() -> void:
	coach = Coach.OFF
	canvas.coach = ""
	Save.set_value("tutorial_done", true)


# --- Turn flow ---


## Flies a planned shot, applies it and moves on to the next turn.
func play_shot(s: SiegeShot) -> void:
	_set_mode(Mode.BUSY)
	Sfx.play(Sfx.fire_sound(s.kind))
	if s.shooter == SiegeGame.PLAYER:
		Sfx.touch("tick")
	canvas.fire_flash(s.shooter)
	canvas.fly(s, _land.bind(s))


func _land(s: SiegeShot) -> void:
	var hit_rect: Rect2 = Rect2()
	var hit_colour: Color = Color.WHITE
	var target: SiegeTower = game.towers[game.other(s.shooter)]
	var crown_at: Vector2 = Vector2.ZERO
	if target.has_crown():
		crown_at = target.block_rect(target.blocks.size() - 1).get_center()
	var material: int = -2
	if s.hit == SiegeShot.Hit.BLOCK and s.index >= 0 and s.index < target.blocks.size():
		hit_rect = target.block_rect(s.index)
		hit_colour = target.blocks[s.index].def.colour
		material = balance.blocks.find(target.blocks[s.index].def)
	var had_crown: bool = target.has_crown()
	var o: SiegeGame.Outcome = game.resolve_shot(s)
	match s.hit:
		SiegeShot.Hit.BLOCK:
			Sfx.play(Sfx.block_hit(material))
		SiegeShot.Hit.KEEP, SiegeShot.Hit.WALL:
			Sfx.play("hit_keep")
		SiegeShot.Hit.GROUND:
			Sfx.play("ground", -4.0)
	if o.kind == ShotKind.FIREPOT and s.hit != SiegeShot.Hit.MISS:
		Sfx.play("boom", 2.0)
	if not o.topples.is_empty():
		Sfx.touch("heavy")
	elif o.damage > 0.0:
		Sfx.touch("thud")
	if o.broke:
		Sfx.play(Sfx.block_break(material))
	if not o.topples.is_empty():
		var fell: float = 0.0
		for tp: SiegeTower.Topple in o.topples:
			for b: SiegeTower.Block in tp.blocks:
				fell += b.def.weight
		var how: Vector2 = Sfx.fall(fell)
		Sfx.play("topple", how.x, how.y)
	if had_crown and not target.has_crown():
		Sfx.play("crown_down", 4.0)
		Music.duck()
	if not target.has_crown() and crown_at != Vector2.ZERO:
		canvas.mark(crown_at, Ui.BAD if target == game.towers[SiegeGame.PLAYER] and not is_duel else Ui.GOLD)
	if o.banner:
		canvas.boss_note(Str.POP_BANNER)
	if had_crown and not target.has_crown() and s.shooter == SiegeGame.PLAYER and not captain.is_empty():
		canvas.captain_say(captain["bye"])
	_refresh()
	canvas.impact(s, o, hit_rect, hit_colour, _next_turn)


func _after_build(side: int) -> void:
	_refresh()
	canvas.drop(side, _next_turn)


func _next_turn() -> void:
	_refresh()
	if _check_end():
		return
	if is_duel:
		if game.built:
			_set_mode(Mode.AIM)
		else:
			_hand_over()
		return
	if game.turn == SiegeGame.RIVAL:
		_set_mode(Mode.BUSY)
		_timer.start(RIVAL_DELAY)
	else:
		if game.rebuilt:
			canvas.boss_note(Str.POP_REBUILT)
		elif game.drifted != 0.0:
			canvas.boss_note(Str.POP_DRIFT)
		elif game.swapped:
			canvas.boss_note(Str.POP_SWAPPED)
		if coach == Coach.AIM and _coach_fired:
			coach = Coach.BUILD
		# After a build the turn goes on to the shot, so the new-turn chime waits.
		if not game.built:
			Sfx.play("turn")
			_pick_lesson()
		_set_mode(Mode.AIM)


func _rival_turn() -> void:
	if game.state != SiegeGame.State.PLAYING or game.turn != SiegeGame.RIVAL:
		return
	var d: Dictionary = _rival.decide()
	if str(d.get("action", "")) == "build":
		var o: SiegeGame.Outcome = game.build(int(d.get("kind", 0)), float(d.get("x", 0.0)))
		if o.built:
			Sfx.play("place")
			_after_build(SiegeGame.RIVAL)
			return
	var angle: float = clampf(float(d.get("angle", 45.0)), balance.min_angle, balance.max_angle)
	var power: float = clampf(float(d.get("power", 0.6)), 0.0, 1.0)
	canvas.rival_angle = angle
	play_shot(game.plan_shot(SiegeGame.RIVAL, angle, power, -1, int(d.get("shot", ShotKind.BALL))))


func _check_end() -> bool:
	if game.state == SiegeGame.State.PLAYING:
		return false
	_set_mode(Mode.BUSY)
	if not _done:
		_done = true
		if not is_duel:
			_pay()
		_refresh()
		var won: bool = game.state == SiegeGame.State.WON
		var stars: int = game.stars()
		var text: String = game.result_text()
		_end = func() -> void: finished.emit(won, stars, text)
		get_tree().create_timer(END_HOLD_CALM if Ui.reduce_motion() else END_HOLD).timeout.connect(_finish)
	return true


## Hands over the result, once.
func _finish() -> void:
	if _end.is_null():
		return
	var end: Callable = _end
	_end = Callable()
	end.call()


## A tap while the fallen tower is on show goes straight to the result.
func _input(event: InputEvent) -> void:
	if _end.is_null() or not event.is_pressed() or event.is_echo():
		return
	if event is InputEventMouseButton or event is InputEventScreenTouch or event.is_action("ui_accept"):
		get_viewport().set_input_as_handled()
		_finish()


# --- HUD ---


func _set_mode(m: Mode) -> void:
	mode = m
	if m != Mode.PLACE:
		place_kind = -1
		canvas.end_place()
	canvas.input_on = m != Mode.BUSY
	var placing: bool = m == Mode.PLACE
	_place_button.visible = placing
	_cancel_button.visible = placing
	_shots.visible = not placing and (is_duel or game.has_powers(SiegeGame.PLAYER))
	if placing:
		_place_button.disabled = not canvas.ghost_ok()
	_refresh()


func _refresh() -> void:
	if game == null or _you_weight == null:
		return
	Music.set_tense(game.is_sudden() and game.state == SiegeGame.State.PLAYING)
	var you: SiegeTower = game.towers[SiegeGame.PLAYER]
	var them: SiegeTower = game.towers[SiegeGame.RIVAL]
	_you_weight.text = "%s   %s" % [Str.WEIGHT % _num(you.weight()), Str.HIT % _num(game.shot_damage(SiegeGame.PLAYER, shot_kind))]
	if lesson == Lessons.WEIGHT:
		_you_weight.text = "%s   %s" % [Str.WEIGHT % _num(you.weight()), Str.HIT_UP % [_num(_hit_before), _num(game.shot_damage(SiegeGame.PLAYER, ShotKind.BALL))]]
	_you_weight.add_theme_color_override("font_color", Ui.GOLD if lesson == Lessons.WEIGHT else Ui.TEXT)
	_you_blocks.text = Str.BLOCKS_LEFT % [you.block_count(), balance.max_blocks]
	_rival_weight.text = Str.WEIGHT % _num(them.weight())
	if is_duel:
		_you_weight.text = "%s   %s" % [Str.WEIGHT % _num(you.weight()), Str.HIT % _num(game.shot_damage(SiegeGame.PLAYER, shot_kind if me == SiegeGame.PLAYER else ShotKind.BALL))]
		_rival_weight.text += "   " + Str.HIT % _num(game.shot_damage(SiegeGame.RIVAL, shot_kind if me == SiegeGame.RIVAL else ShotKind.BALL))
		_rival_weight.text += "\n" + Str.BLOCKS_LEFT % [them.block_count(), balance.max_blocks]
	var playing: bool = game.state == SiegeGame.State.PLAYING
	var mine: bool = game.turn == me and playing
	_turn_label.text = Str.YOUR_TURN if mine else (Str.RIVAL_TURN if playing else "")
	if is_duel:
		_turn_label.text = Str.SIDE_TURN % Str.SIDES[game.turn]
	_turn_pill.visible = playing
	var pill: StyleBoxFlat = Ui.box(Ui.PLAYER if game.turn == SiegeGame.PLAYER else Ui.RIVAL, HUD_H / 4)
	pill.content_margin_top = 6
	pill.content_margin_bottom = 6
	_turn_pill.add_theme_stylebox_override("panel", pill)
	if mine != _was_mine and playing and not Ui.reduce_motion():
		_turn_pill.pivot_offset = _turn_pill.size * 0.5
		_turn_pill.scale = Vector2(0.85, 0.85)
		create_tween().set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT).tween_property(_turn_pill, "scale", Vector2.ONE, Ui.NORMAL)
	_was_mine = mine
	var turn_now: int = mini(game.turns + 1, game.max_turns())
	if is_duel:
		_turn_count.text = Str.DUEL_TURN % turn_now
	elif game.level.turn_limit > 0:
		_turn_count.text = Str.TURN_LIMIT_PAR % [turn_now, game.max_turns(), game.level.par_turns]
	else:
		_turn_count.text = Str.TURN_PAR % [turn_now, game.level.par_turns]
	if game.is_sudden():
		_turn_count.text += "  " + Str.SUDDEN
	var over_par: bool = not is_duel and game.turns >= game.level.par_turns
	_turn_count.add_theme_color_override("font_color", Ui.GOLD if over_par else Ui.TEXT)
	_wind.queue_redraw()
	_wind.refresh_a11y()
	for i: int in _kind_buttons.size():
		var k: int = _kind_ids[i]
		var b: Button = _kind_buttons[i]
		var off: bool = mode == Mode.BUSY or not mine or not _can_build(k)
		b.disabled = off
		var sw: BlockArt.Swatch = b.get_child(0).get_child(0)
		sw.dim = off
		sw.queue_redraw()
		_style_kind(b, mode == Mode.PLACE and place_kind == k)
	var chapter: int = game.chapter
	for n: int in _shot_buttons.size():
		var k: int = _shot_ids[n]
		var b: Button = _shot_buttons[n]
		var face: ShotFace = b.get_child(0)
		var left: int = game.charges(me, k)
		face.locked = ShotKind.unlock_chapter(k, me) > chapter and left == 0
		face.unlock = ShotKind.unlock_chapter(k, me) + 1
		face.left = left
		b.disabled = mode != Mode.AIM or not mine or not game.can_use(me, k)
		face.dim = b.disabled
		face.queue_redraw()
		_style_kind(b, k == shot_kind and k != ShotKind.BALL)
		var state: String = Str.A11Y_SHOT_ALWAYS if left < 0 else Str.A11Y_SHOT_LEFT % left
		if face.locked:
			state = Str.A11Y_SHOT_LOCKED % face.unlock
		b.accessibility_name = Str.A11Y_SHOT % [Str.SHOTS[k], state]
	_refresh_coach()
	canvas.accessibility_name = Str.A11Y_FIELD % [_num(you.weight()), _num(them.weight()), _turn_label.text]


func _refresh_coach() -> void:
	var line: String = ""
	var hand: String = ""
	var mine: bool = _player_free() and mode != Mode.BUSY
	match coach:
		Coach.OFF:
			if lesson != "":
				if mine and mode == Mode.AIM:
					line = Str.LESSONS[lesson]
			elif not _acted and _player_free():
				line = level_note()
		Coach.AIM:
			if mine and mode == Mode.AIM:
				line = Str.COACH_AIM
				hand = "aim"
		Coach.BUILD:
			if mine and mode == Mode.AIM:
				line = Str.COACH_BUILD
		Coach.PLACE:
			if mine and mode == Mode.PLACE:
				line = Str.COACH_PLACE
				hand = "place"
	_coach_label.text = line
	if _captain_card != null:
		_captain_card.visible = not _acted
	_coach_label.visible = line != ""
	canvas.coach = hand
	_pulse_lesson(line != "")
	var pulse: bool = coach == Coach.BUILD and line != ""
	if pulse and _kind_pulse == null and not Ui.reduce_motion():
		_kind_pulse = create_tween().set_loops()
		for b: Button in _kind_buttons:
			_kind_pulse.parallel().tween_property(b, "modulate", Color(1.25, 1.25, 1.25), 0.45)
		_kind_pulse.chain()
		for b: Button in _kind_buttons:
			_kind_pulse.parallel().tween_property(b, "modulate", Color.WHITE, 0.45)
	elif not pulse and _kind_pulse != null:
		_kind_pulse.kill()
		_kind_pulse = null
		for b: Button in _kind_buttons:
			b.modulate = Color.WHITE


## Brightens what the lesson on show is about.
func _pulse_lesson(on: bool) -> void:
	var at: Control = null
	if on:
		match lesson:
			Lessons.WEIGHT:
				at = _you_weight
			Lessons.WIND:
				at = _wind_card
			Lessons.LOAN:
				at = _shot_buttons[_shot_ids.find(game.loan)]
	if at == _pulsing:
		return
	if _pulse != null:
		_pulse.kill()
		_pulse = null
	if _pulsing != null:
		_pulsing.modulate = Color.WHITE
	_pulsing = at
	if at == null:
		return
	at.modulate = Color(1.3, 1.3, 1.3)
	if Ui.reduce_motion():
		return
	_pulse = create_tween().set_loops()
	_pulse.tween_property(at, "modulate", Color.WHITE, 0.45)
	_pulse.tween_property(at, "modulate", Color(1.5, 1.5, 1.5), 0.45)


func _style_kind(b: Button, selected: bool) -> void:
	for st: String in ["normal", "hover", "pressed", "disabled", "focus"]:
		var sb: StyleBoxFlat = Ui.button_box(Ui.SURFACE_HI, st, Ui.RADIUS_SMALL)
		sb.content_margin_top = 8
		sb.content_margin_bottom = 8
		if st == "disabled":
			sb.bg_color = Color(Ui.SURFACE, 0.9)
		if st != "focus":
			sb.border_color = Ui.GOLD if selected else Ui.LINE
			sb.set_border_width_all(6 if selected else 3)
		b.add_theme_stylebox_override(st, sb)


func _num(v: float) -> String:
	return str(int(round(v))) if is_equal_approx(v, round(v)) else "%.1f" % v


## Small square or forked banner shown on each side's HUD card.
class FlagSwatch:
	extends Control
	var colour: Color = Ui.PLAYER
	var forked: bool = false
	var mark: String = ""

	func _init() -> void:
		custom_minimum_size = Vector2(52, 84)
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _draw() -> void:
		var x: float = 6.0 if not forked else size.x - 6.0
		var top: float = size.y * 0.5 - 34.0
		draw_line(Vector2(x, top), Vector2(x, top + 68.0), Ui.MUTED, 4.0)
		Banner.draw_flag(self, Vector2(x, top + 2.0), 40.0, 30.0, colour, forked, 0.0, -1.0 if forked else 1.0, mark)


## A shot chip's face: the crew member who fires it, the shot, and the charges left.
class ShotFace:
	extends Control
	static var _heads: Dictionary = {}
	var kind: int = ShotKind.BALL
	var left: int = -1
	var locked: bool = false
	var unlock: int = 1
	var dim: bool = false

	func _init() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS

	func _draw() -> void:
		var tint: Color = Color(1, 1, 1, 0.35) if dim else Color.WHITE
		var tex: Texture2D = Crew.texture(Crew.PLAYER_IDS[ShotKind.CREW[kind]])
		var region: Rect2 = _head(tex)
		var tall: float = size.y * 0.6
		var wide: float = tall * region.size.x / region.size.y
		draw_texture_rect_region(tex, Rect2(Vector2((size.x - wide) * 0.5, 10.0), Vector2(wide, tall)), region, tint)
		var at: Vector2 = Vector2(size.x * 0.5, size.y - 26.0)
		if locked:
			_say(Str.SHOT_LOCKED % unlock, at, Ui.MUTED)
			return
		if left < 0:
			BattleCanvas.draw_shot(self, at, kind, 13.0, 0.0, 0.0, Transform2D.IDENTITY, tint.a)
			return
		# The Kite tilts nose up so its tail stays on the chip.
		var kite: bool = kind == ShotKind.KITE
		BattleCanvas.draw_shot(self, at + Vector2(-18.0 if kite else -22.0, 0.0), kind, 9.0 if kite else 12.0, -0.7 if kite else 0.0, 0.0, Transform2D.IDENTITY, tint.a)
		_say(Str.SHOT_LEFT % left, at + Vector2(18.0, 0.0), Ui.TEXT if left > 0 else Ui.MUTED)

	## The top of the drawn figure, as wide as it is and a little taller, where the face is.
	static func _head(tex: Texture2D) -> Rect2:
		if _heads.has(tex):
			return _heads[tex]
		var used: Rect2 = Rect2(tex.get_image().get_used_rect())
		var r: Rect2 = Rect2(used.position, Vector2(used.size.x, minf(used.size.y, used.size.x * 1.1)))
		_heads[tex] = r
		return r

	func _say(text: String, centre: Vector2, col: Color) -> void:
		var font: Font = get_theme_default_font()
		var w: float = font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, Ui.FONT_SMALL).x
		var base: Vector2 = Vector2(centre.x - w * 0.5, centre.y + Ui.FONT_SMALL * 0.35)
		draw_string(font, base, text, HORIZONTAL_ALIGNMENT_LEFT, -1, Ui.FONT_SMALL, col)
