extends Shell

var balance: SiegeBalance = load("res://data/balance.tres")


## Finds nothing until _ready swaps in the store's updater, in builds that have one.
var _updater: AppUpdater = AppUpdater.new()

## The trophy note beside a result sheet.
const TOAST_W: int = 620
const TOAST_NAMES: int = 3
## The summary card names this many trophies; past that it only counts them.
const CARD_NAMES: int = 10


func _ready() -> void:
	super()
	if Engine.has_singleton(PlayUpdater.PLUGIN):
		use_updater(PlayUpdater.new(Engine.get_singleton(PlayUpdater.PLUGIN)))


func use_updater(updater: AppUpdater) -> void:
	_updater = updater
	_updater.changed.connect(_on_update_changed)
	_updater.check()


func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_RESUMED:
		_updater.check()


func app_title() -> String:
	return Str.APP


func tagline() -> String:
	return Str.TAGLINE


func accent() -> Color:
	return Ui.PRIMARY


func level_count() -> int:
	return balance.levels.size()


func level_name(level: int) -> String:
	return balance.levels[level].title


func chapter_names() -> PackedStringArray:
	return balance.chapters


func levels_per_chapter() -> int:
	return balance.levels_per_chapter


## True while the game on screen is the daily siege.
var _daily: bool = false
## True while the game on screen is a Siege Run round.
var _in_run: bool = false
## The duel on screen (see SiegeDuel), or empty. Kept in memory only.
var _duel: Dictionary = {}
## Duel setup: long field, wind, best of three.
var _duel_picks: Array[int] = [0, 1, 0]
## The boost picked for the battle about to start, used once.
var _help: String = ""


func make_game(level: int) -> Control:
	var view: BattleView = BattleView.new()
	if not _duel.is_empty():
		view.setup_duel(balance, _duel)
	elif _in_run:
		view.setup(balance, level, false, null, Save.siege_run())
	elif _daily:
		view.setup(balance, level, false, SiegeDaily.daily_level(balance, SiegeDaily.today()))
	else:
		view.setup(balance, level, not Save.tutorial_done() and level == 0, null, {}, _help)
		_help = ""
	return view


func show_title() -> void:
	_duel = {}
	_daily = false
	_in_run = false
	super()
	_grant_trophies()
	_offer_update()


func show_levels() -> void:
	_daily = false
	_in_run = false
	super()


func title_buttons(box: VBoxContainer) -> void:
	if Save.has_progress():
		var day: int = SiegeDaily.today()
		var sub: String = Str.DAILY_STREAK % Save.daily_streak(day) if Save.daily_won_today(day) else Str.DAILY_READY
		if Save.is_unlocked(SiegeRun.OPENS_AT):
			var short: String = Str.DAILY_WON if Save.daily_won_today(day) else Str.DAILY_NEW
			box.add_child(button_row([Ui.button_secondary(Str.DAILY_BUTTON % short, show_daily),
					Ui.button_secondary(Str.RUN_BUTTON % (Str.RUN_BEST % Save.run_best() if Save.run_best() > 0 else Str.RUN_NEW), show_run)]))
		else:
			box.add_child(Ui.button_secondary(Str.DAILY_BUTTON % sub, show_daily))


func beside_levels() -> Array[Button]:
	var out: Array[Button] = [Ui.button_secondary(Str.DUEL, show_duel)]
	if Save.has_progress():
		out.append(Ui.button_secondary(Str.TROPHIES, show_trophies))
	return out


func beside_settings() -> Button:
	return Ui.button_secondary("%s   %s" % [Str.ARMORY, Str.GOLD % Save.gold()], show_armory) if Save.has_progress() else null


func _on_update_changed() -> void:
	if overlay_kind() == "update":
		_close_overlay()
	_offer_update()


## The update prompt. Only on the title screen, so it never interrupts a battle or a menu.
func _offer_update() -> void:
	if screen() != "title" or _overlay != null:
		return
	var head: String
	var note: String
	var action: Button
	match _updater.state:
		AppUpdater.State.AVAILABLE:
			head = Str.UPDATE_HEAD
			note = Str.UPDATE_REQUIRED_NOTE if _updater.required else Str.UPDATE_NOTE
			action = Ui.button(Str.UPDATE, _updater.update)
		AppUpdater.State.READY_TO_INSTALL:
			head = Str.UPDATE_READY_HEAD
			note = Str.UPDATE_READY_NOTE
			action = Ui.button(Str.UPDATE_RESTART, _updater.restart)
		AppUpdater.State.FAILED:
			head = Str.UPDATE_FAILED_HEAD
			note = Str.UPDATE_FAILED_NOTE
			action = Ui.button(Str.TRY_AGAIN, _updater.update)
		_:
			return
	var box: VBoxContainer = Ui.vbox(Ui.S3)
	box.add_child(Ui.label(head, Ui.FONT_BIG))
	box.add_child(Ui.label(note, Ui.FONT, Ui.MUTED))
	box.add_child(action)
	if _updater.state != AppUpdater.State.AVAILABLE or not _updater.required:
		box.add_child(Ui.button_secondary(Str.LATER, _updater.later))
	_show_overlay(box, "update")
	action.grab_focus.call_deferred()


func go_back() -> void:
	if overlay_kind() == "update":
		_updater.later()
		return
	super()


func _daily_index() -> int:
	return SiegeDaily.daily_index(SiegeDaily.today(), levels_per_chapter())


func start_daily() -> void:
	_close_overlay()
	_start_daily_game(_daily_index())


func _start_daily_game(index: int) -> void:
	_daily = true
	_host_game(index)


## Puts a daily siege or a run round on screen, without touching the last level played.
func _host_game(index: int) -> void:
	_set_screen("game", 0)
	_level = index
	_game = make_game(index)
	_game.set_anchors_preset(Control.PRESET_FULL_RECT)
	_game.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_game.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_game.connect("finished", _on_finished)
	_game.connect("pause_requested", show_pause)
	_root.add_child(_game)
	_art.visible = false


## After a few losses in a row, two boosts to pick from. Retry below them goes on without one.
func lose_help(box: VBoxContainer) -> bool:
	var powers: bool = not ShotKind.opened(balance.chapter_of(_level)).is_empty()
	var ids: Array[String] = SiegeHelp.offer(Save.losses(_level), powers)
	if ids.is_empty():
		return false
	box.add_child(Ui.label(Str.HELP_HEAD, Ui.FONT_SMALL, Ui.TEXT))
	var picks: Array[Button] = []
	for v: String in ids:
		var id: String = v
		picks.append(_choice(str(Str.HELP_NAMES[id]), str(Str.HELP_TEXT[id]), func() -> void:
			_help = id
			start_game(_level)))
	box.add_child(button_row(picks))
	return true


func dress_map(map: LevelMap) -> void:
	var per: int = levels_per_chapter()
	for i: int in range(per - 1, level_count(), per):
		map.bosses[i] = SiegeBoss.for_level(balance, i)
	for i: int in level_count():
		if balance.levels[i].new_kind >= 0:
			map.news[i] = balance.blocks[balance.levels[i].new_kind].title
	for k: int in range(1, ShotKind.COUNT):
		var first: int = ShotKind.UNLOCK[k] * per
		if first < level_count():
			map.news[first] = Str.SHOTS[k] if not map.news.has(first) else "%s, %s" % [map.news[first], Str.SHOTS[k]]


func level_card(level: int) -> PackedStringArray:
	var out: PackedStringArray = PackedStringArray()
	if level % levels_per_chapter() == levels_per_chapter() - 1:
		out.append(Str.CARD_BOSS % Str.BOSS_NAMES[SiegeBoss.for_level(balance, level)])
	out.append(Str.CARD_DONE if Save.stars(level) >= 3 else Str.CARD_MISSING % balance.levels[level].par_turns)
	return out


func next_goal(info: Dictionary) -> String:
	var chapter: int = balance.chapter_of(_level)
	# The very first win points ahead rather than back at what was missed.
	if _level == 0 and Save.stars(1) == 0:
		return _next_unlock(chapter)
	var missing: int = 0
	if Save.stars(_level) < 3:
		for i: int in (info["rows"] as Array).size():
			if not info["rows"][i][1]:
				missing = i
				break
	var have: int = Save.chapter_stars(chapter, levels_per_chapter())
	var needs: int = SiegeGoal.chest_needs(have)
	var unlock: String = _next_unlock(chapter)
	match SiegeGoal.pick(missing > 0, needs, unlock != "", not Save.daily_won_today(SiegeDaily.today())):
		SiegeGoal.STAR:
			return Str.GOAL_STAR[missing] % balance.levels[_level].par_turns if missing == 1 else Str.GOAL_STAR[missing]
		SiegeGoal.CHEST:
			var pay: int = SiegeDaily.CHEST_PAY[SiegeGoal.next_chest(have)]
			return Str.GOAL_CHEST_ONE % pay if needs == 1 else Str.GOAL_CHEST % [needs, pay]
		SiegeGoal.UNLOCK:
			return unlock
		SiegeGoal.DAILY:
			return Str.GOAL_DAILY
	return ""


## What winning this chapter opens, or "" when it is won already or opens nothing.
func _next_unlock(chapter: int) -> String:
	if Save.stars((chapter + 1) * levels_per_chapter() - 1) > 0:
		return ""
	if chapter == 0:
		return Str.UNLOCK_LOAN % (Lessons.LOAN_LEVEL + 1) if _level < Lessons.LOAN_LEVEL else Str.UNLOCK_BOULDER
	var kind: int = ShotKind.UNLOCK.find(chapter + 1)
	if kind > 0:
		return Str.UNLOCK_POWER % Str.SHOTS[kind]
	var tank: int = TankKind.UNLOCK.find(chapter + 1)
	return Str.UNLOCK_TANK % Str.TANKS[tank] if tank > 0 else ""


func leave_label() -> String:
	if not _duel.is_empty():
		return Str.DUEL_SETUP
	if _in_run:
		return Str.RUN
	return Str.DAILY if _daily else Str.MENU


func can_restart() -> bool:
	return not _in_run


func start_game(level: int) -> void:
	if not _duel.is_empty():
		_host_game(0)
		return
	if _daily:
		_start_daily_game(level)
		return
	super(level)


func _on_finished(won: bool, stars: int, text: String) -> void:
	if not _duel.is_empty():
		_on_duel_finished(SiegeGame.PLAYER if won else SiegeGame.RIVAL)
		return
	if _in_run:
		_on_run_finished(won)
		_toast_trophies(won)
		return
	if not _daily:
		super(won, stars, text)
		_toast_trophies(won)
		return
	Sfx.play("win" if won else "lose")
	Sfx.pattern("win" if won else "lose")
	var info: Dictionary = _game.call("result_info")
	var box: VBoxContainer = Ui.vbox(Ui.S2 if won else Ui.S3)
	box.add_child(Ui.label(str(info.get("head", "")), Ui.FONT_BIG, Ui.GOLD if won else Ui.BAD))
	if not won:
		box.add_child(Ui.label(Str.DAILY_HEAD, Ui.FONT, Ui.MUTED))
	var reward: String = str(info.get("reward", ""))
	if reward != "":
		var r: Label = Ui.label(reward, Ui.FONT_SMALL, Ui.GOLD)
		r.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		box.add_child(r)
	box.add_child(Ui.spacer())
	var again: Button = Ui.button(Str.RETRY if not won else Str.DAILY_AGAIN, func() -> void:
		_close_overlay()
		_start_daily_game(_daily_index()))
	if won:
		Ui.style_secondary(again)
	var back: Button = Ui.button(Str.DAILY, func() -> void:
		_close_overlay()
		show_daily())
	if not won:
		Ui.style_secondary(back)
	if won:
		_add_card(box, int(_game.get("daily_day")), again)
		box.add_child(Ui.spacer())
		box.add_child(back)
	else:
		box.add_child(again)
		box.add_child(back)
	_show_overlay(box, "daily_results", true, won)
	(back if won else again).grab_focus.call_deferred()
	_toast_trophies(won)


func _leave_game() -> void:
	if not _duel.is_empty():
		show_duel()
		return
	if _in_run:
		show_run()
		return
	if _daily:
		show_daily()
		return
	super()


# --- Trophies ---


## Trophies earned outside a battle, or before this version, in one card on the title screen.
func _grant_trophies() -> void:
	var fresh: Array[String] = Save.claim_trophies(levels_per_chapter())
	if fresh.is_empty():
		return
	var box: VBoxContainer = Ui.vbox(Ui.S3)
	box.add_child(Ui.label(_trophy_head(fresh.size()), Ui.FONT_BIG, Ui.GOLD))
	for kind: String in Str.TROPHY_HEADS:
		var names: PackedStringArray = PackedStringArray()
		for key: String in fresh:
			if key.begins_with(kind + ":"):
				names.append(Str.TROPHY_NAMES[key])
		if names.is_empty():
			continue
		box.add_child(Ui.label("%s   %d" % [Str.TROPHY_HEADS[kind], names.size()], Ui.FONT, Ui.TEXT))
		if fresh.size() <= CARD_NAMES:
			box.add_child(Ui.label(", ".join(names), Ui.FONT_SMALL, Ui.MUTED))
	var see: Button = Ui.button(Str.TROPHIES_OPEN, show_trophies)
	box.add_child(see)
	box.add_child(Ui.button_secondary(Str.OK, func() -> void:
		_close_overlay()
		_offer_update()))
	_show_overlay(box, "trophies")
	see.grab_focus.call_deferred()


func _trophy_head(count: int) -> String:
	return Str.TROPHY_NEW if count == 1 else Str.TROPHIES_NEW % count


## Names what the battle just earned, on the side the result sheet leaves free.
func _toast_trophies(sheet_left: bool) -> void:
	var fresh: Array[String] = Save.claim_trophies(levels_per_chapter())
	if fresh.is_empty() or _overlay == null:
		return
	var words: VBoxContainer = Ui.vbox(0)
	words.add_child(Ui.label(_trophy_head(fresh.size()), Ui.FONT, Ui.GOLD))
	var names: PackedStringArray = PackedStringArray()
	for key: String in fresh.slice(0, TOAST_NAMES):
		names.append(Str.TROPHY_NAMES[key])
	if fresh.size() > TOAST_NAMES:
		names.append(Str.TROPHY_MORE % (fresh.size() - TOAST_NAMES))
	words.add_child(Ui.label("\n".join(names), Ui.FONT_SMALL, Ui.TEXT))
	var toast: PanelContainer = Ui.panel()
	toast.name = "Toast"
	toast.add_child(Ui.margin(words, Ui.S2))
	toast.mouse_filter = Control.MOUSE_FILTER_IGNORE
	toast.custom_minimum_size = Vector2(TOAST_W, 0)
	toast.set_anchors_preset(Control.PRESET_TOP_RIGHT if sheet_left else Control.PRESET_TOP_LEFT)
	toast.offset_left = -TOAST_W - Ui.PAD if sheet_left else Ui.PAD
	toast.offset_right = -Ui.PAD if sheet_left else TOAST_W + Ui.PAD
	toast.offset_top = Ui.PAD
	_overlay.add_child(toast)
	_fade_in(toast)


func _trophy_how(e: Dictionary) -> String:
	if e["kind"] == "feat" and Str.TROPHY_HOW_FEATS.has(e["id"]):
		return Str.TROPHY_HOW_FEATS[e["id"]]
	if e["fact"] == "captains":
		return Str.TROPHY_HOW_CAPTAIN % [Str.CAPTAINS[int(e["goal"]) - 1][0], int(e["goal"]) * levels_per_chapter()]
	return str(Str.TROPHY_HOW[e["fact"]]).format({"n": e["goal"]})


func show_trophies() -> void:
	_set_screen("trophies")
	Save.claim_trophies(levels_per_chapter())
	var facts: Dictionary = Trophies.facts(Save.data, levels_per_chapter())
	var box: VBoxContainer = Ui.vbox(Ui.S2)
	box.add_child(_top_bar(Str.TROPHIES, show_title))
	box.add_child(Ui.label(Str.TROPHY_NOTE, Ui.FONT_SMALL, Ui.TEXT))
	var scroll: ScrollContainer = ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	var list: VBoxContainer = Ui.vbox(Ui.S2)
	list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	for kind: String in Str.TROPHY_HEADS:
		var grid: GridContainer = GridContainer.new()
		grid.columns = 2 if kind == "feat" else 3
		grid.add_theme_constant_override("h_separation", Ui.S2)
		grid.add_theme_constant_override("v_separation", Ui.S2)
		var got: int = 0
		var total: int = 0
		var tiles: Array[Button] = []
		if kind != "feat":
			grid.add_child(_wear_tile(kind, "", "", tiles))
		for e: Dictionary in Trophies.all():
			if e["kind"] != kind:
				continue
			total += 1
			got += int(Save.has_trophy(e["key"]))
			grid.add_child(_feat_tile(e, facts) if kind == "feat" else _wear_tile(kind, e["id"], _trophy_how(e), tiles))
		_paint_tiles(kind, tiles)
		var head: Label = Ui.label("%s   %s" % [Str.TROPHY_HEADS[kind], Str.TROPHY_COUNT % [got, total]], Ui.FONT, Ui.TEXT, HORIZONTAL_ALIGNMENT_LEFT)
		head.add_theme_constant_override("outline_size", 10)
		head.add_theme_color_override("font_outline_color", Color(Ui.BG, 0.7))
		list.add_child(head)
		list.add_child(grid)
	scroll.add_child(list)
	box.add_child(scroll)
	_root.add_child(box)
	_fade_in(box)
	(box.get_child(0).get_child(0) as Button).grab_focus.call_deferred()


## A crown or banner: tap one you own to use it. A locked one says how to earn it.
func _wear_tile(kind: String, id: String, how: String, tiles: Array[Button]) -> Button:
	var owned: bool = id == "" or Save.has_trophy(Trophies.key(kind, id))
	var b: Button = Ui.button_secondary("", func() -> void:
		Save.wear(kind, id)
		_paint_tiles(kind, tiles))
	b.custom_minimum_size = Vector2(0, 190)
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	b.disabled = not owned
	var row: HBoxContainer = Ui.hbox(Ui.S2)
	row.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT, Control.PRESET_MODE_MINSIZE, Ui.S2)
	var picture: Regalia.Preview = Regalia.Preview.new()
	picture.kind = kind
	picture.id = id
	picture.modulate.a = 1.0 if owned else 0.45
	row.add_child(picture)
	var title: String = Str.TROPHY_PLAIN[kind] if id == "" else Str.TROPHY_NAMES[Trophies.key(kind, id)]
	var state: Label = _tile_words(row, title, how)
	b.add_child(row)
	b.set_meta("id", id)
	b.set_meta("how", how)
	b.set_meta("title", title)
	b.set_meta("state", state)
	_let_through(row)
	tiles.append(b)
	return b


func _tile_words(row: HBoxContainer, title: String, text: String) -> Label:
	var words: VBoxContainer = Ui.vbox(0)
	words.alignment = BoxContainer.ALIGNMENT_CENTER
	words.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	words.add_child(Ui.label(title, Ui.FONT_SMALL, Ui.TEXT, HORIZONTAL_ALIGNMENT_LEFT))
	var note: Label = Ui.label(text, Ui.FONT_SMALL, Ui.MUTED, HORIZONTAL_ALIGNMENT_LEFT)
	note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	words.add_child(note)
	row.add_child(words)
	return note


## Lets touches on a tile's contents reach the tile, and drags reach the list.
func _let_through(c: Control) -> void:
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	for child: Node in c.find_children("*", "Control", true, false):
		(child as Control).mouse_filter = Control.MOUSE_FILTER_IGNORE


func _paint_tiles(kind: String, tiles: Array[Button]) -> void:
	for b: Button in tiles:
		var on: bool = str(b.get_meta("id")) == Save.worn(kind)
		b.mouse_filter = Control.MOUSE_FILTER_PASS
		Ui.style_secondary(b)
		var state: Label = b.get_meta("state")
		if not b.disabled:
			state.text = Str.TROPHY_WORN if on else Str.TROPHY_WEAR
			state.add_theme_color_override("font_color", Ui.GOLD if on else Ui.MUTED)
		if on:
			for look: String in ["normal", "hover"]:
				var sb: StyleBoxFlat = b.get_theme_stylebox(look)
				sb.border_color = Ui.GOLD
				sb.set_border_width_all(6)
		b.accessibility_name = "%s. %s" % [b.get_meta("title"), state.text if not b.disabled else "%s. %s" % [Str.TROPHY_LOCKED, b.get_meta("how")]]


func _feat_tile(e: Dictionary, facts: Dictionary) -> PanelContainer:
	var done: bool = Save.has_trophy(e["key"])
	var panel: PanelContainer = Ui.panel(Ui.SURFACE, Ui.RADIUS_SMALL)
	panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var row: HBoxContainer = Ui.hbox(Ui.S2)
	var mark: Icon = Icon.new()
	mark.kind = "check" if done else "lock"
	mark.colour = Ui.GOOD if done else Ui.MUTED
	mark.fill = 0.6
	mark.custom_minimum_size = Vector2(72, 72)
	mark.accessibility_name = Str.TROPHY_DONE if done else Str.TROPHY_LOCKED
	row.add_child(mark)
	var how: String = _trophy_how(e)
	if not done and int(e["goal"]) > 1:
		how = Str.TROPHY_PROGRESS % [how, facts[e["fact"]], e["goal"]]
	_tile_words(row, Str.TROPHY_NAMES[e["key"]], how)
	panel.add_child(row)
	_let_through(panel)
	return panel


# --- Duel ---


func show_duel() -> void:
	_duel = {}
	_set_screen("duel")
	var box: VBoxContainer = Ui.vbox(Ui.S3)
	box.add_child(_top_bar(Str.DUEL, show_title))
	var note: Label = Ui.label(Str.DUEL_NOTE, Ui.FONT_SMALL, Ui.TEXT)
	note.custom_minimum_size = Vector2(TITLE_WIDTH + 300, 0)
	note.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	box.add_child(note)
	box.add_child(Ui.spacer())
	var rows: Array = [[Str.DUEL_FIELD, Str.DUEL_FIELDS], [Str.DUEL_WIND, Str.DUEL_WINDS], [Str.DUEL_BEST, Str.DUEL_BESTS]]
	for i: int in rows.size():
		box.add_child(_pick_row(str(rows[i][0]), rows[i][1], i))
	box.add_child(Ui.spacer())
	var go: Button = Ui.button(Str.DUEL_START, func() -> void:
		_start_duel(SiegeDuel.fresh(_duel_picks[0] == 1, _duel_picks[1] == 1, 3 if _duel_picks[2] == 1 else 1, randi() % 1000000)), 720.0)
	go.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	box.add_child(go)
	box.add_child(Ui.spacer())
	_root.add_child(box)
	_fade_in(box)
	go.grab_focus.call_deferred()


## A setting with two choices side by side; the one in use is filled and ticked.
func _pick_row(title: String, choices: Array[String], at: int) -> HBoxContainer:
	var row: HBoxContainer = Ui.hbox(Ui.S2)
	row.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	var name: Label = Ui.label(title, Ui.FONT, Ui.TEXT, HORIZONTAL_ALIGNMENT_LEFT)
	name.custom_minimum_size = Vector2(300, 0)
	row.add_child(name)
	var buttons: Array[Button] = []
	var paint: Callable = func() -> void:
		for i: int in buttons.size():
			var on: bool = _duel_picks[at] == i
			if on:
				Ui.style_primary(buttons[i])
			else:
				Ui.style_secondary(buttons[i])
			(buttons[i].get_child(0) as Icon).visible = on
			buttons[i].accessibility_name = "%s, %s, %s" % [title, choices[i], Str.ON if on else Str.OFF]
	for i: int in choices.size():
		var b: Button = Ui.button_secondary(choices[i], func() -> void:
			_duel_picks[at] = i
			paint.call(), 420.0)
		var tick: Icon = Icon.new()
		tick.kind = "check"
		tick.fill = 0.7
		tick.position = Vector2(24, 42)
		tick.size = Vector2(48, 48)
		tick.mouse_filter = Control.MOUSE_FILTER_IGNORE
		b.add_child(tick)
		buttons.append(b)
		row.add_child(b)
	paint.call()
	return row


func _start_duel(duel: Dictionary) -> void:
	_close_overlay()
	_daily = false
	_in_run = false
	_duel = duel
	_host_game(0)


func _on_duel_finished(side: int) -> void:
	Sfx.play("win")
	Sfx.pattern("win")
	_duel = SiegeDuel.scored(_duel, side)
	var champion: int = SiegeDuel.winner(_duel)
	var box: VBoxContainer = Ui.vbox(Ui.S3)
	box.add_child(Ui.label((Str.DUEL_ROUND_WON if champion < 0 else Str.DUEL_WON) % Str.SIDES[side], Ui.FONT_BIG, Ui.PLAYER if side == SiegeGame.PLAYER else Ui.RIVAL))
	if int(_duel["best_of"]) > 1:
		box.add_child(Ui.label(Str.DUEL_SCORE % [_duel["wins"][0], _duel["wins"][1]], Ui.FONT, Ui.TEXT))
	box.add_child(Ui.label(Str.DUEL_NO_PAY, Ui.FONT_SMALL, Ui.MUTED))
	box.add_child(Ui.spacer())
	var go: Button
	if champion < 0:
		go = Ui.button(Str.DUEL_NEXT, func() -> void: _start_duel(_duel))
	else:
		var again: Dictionary = SiegeDuel.fresh(_duel["long"], _duel["windy"], _duel["best_of"], randi() % 1000000)
		go = Ui.button(Str.DUEL_REMATCH, func() -> void: _start_duel(again))
	box.add_child(go)
	box.add_child(Ui.button_secondary(Str.DUEL_SETUP, show_duel))
	_show_overlay(box, "duel_results", true, side == SiegeGame.PLAYER)
	go.grab_focus.call_deferred()


# --- Siege Run ---


func start_run_round() -> void:
	_close_overlay()
	if Save.siege_run().is_empty():
		Save.start_run(randi())
	_in_run = true
	_host_game(SiegeRun.level_index(Save.siege_run(), level_count()))


## Best run, the run in progress with its boons, and the way on.
func show_run() -> void:
	_daily = false
	_in_run = false
	_set_screen("run")
	var run: Dictionary = Save.siege_run()
	var box: VBoxContainer = Ui.vbox(Ui.S3)
	box.add_child(_top_bar(Str.RUN, show_title))
	var best: int = Save.run_best()
	var best_text: String = Str.RUN_BEST_LINE % best
	if best <= 1:
		best_text = Str.RUN_BEST_ONE if best == 1 else Str.RUN_NO_BEST
	box.add_child(Ui.label(best_text, Ui.FONT, Ui.GOLD))
	var focus: Button
	if run.is_empty():
		box.add_child(Ui.label(Str.RUN_NOTE, Ui.FONT, Ui.TEXT))
		box.add_child(Ui.label(Str.RUN_GEAR, Ui.FONT_SMALL, Ui.MUTED))
		box.add_child(Ui.spacer())
		focus = Ui.button(Str.RUN_START, start_run_round, 720.0)
		focus.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		box.add_child(focus)
	else:
		var round_no: int = SiegeRun.round_of(run)
		box.add_child(Ui.label((Str.RUN_BOSS_ROUND if SiegeRun.is_boss(round_no) else Str.RUN_ROUND) % round_no, Ui.FONT_BIG, Ui.TEXT))
		box.add_child(_boon_list(run))
		box.add_child(Ui.spacer())
		if not (run["offer"] as Array).is_empty():
			box.add_child(Ui.label(Str.RUN_PICK, Ui.FONT, Ui.GOLD))
			var row: HBoxContainer = Ui.hbox(Ui.S2)
			_add_boons(row, run, start_run_round)
			for b: Control in row.get_children():
				b.custom_minimum_size.y = 168
				b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			box.add_child(row)
			focus = row.get_child(0)
		else:
			focus = Ui.button(Str.RUN_GO % round_no, start_run_round, 720.0)
			focus.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
			box.add_child(focus)
	box.add_child(Ui.spacer())
	_root.add_child(box)
	_fade_in(box)
	focus.grab_focus.call_deferred()


func _boon_list(run: Dictionary) -> Control:
	var words: PackedStringArray = PackedStringArray()
	for id: String in SiegeRun.BOONS:
		var n: int = int(SiegeRun.boons(run).get(id, 0))
		if n > 0:
			words.append(str(Str.BOON_NAMES[id]) if n == 1 else Str.RUN_COUNT % [Str.BOON_NAMES[id], n])
	var box: VBoxContainer = Ui.vbox(Ui.S1)
	box.add_child(Ui.label(Str.RUN_BOONS, Ui.FONT, Ui.MUTED))
	box.add_child(Ui.label(Str.RUN_NO_BOONS if words.is_empty() else ", ".join(words), Ui.FONT_SMALL, Ui.TEXT))
	return box


## One button per boon on offer. Picking one saves it and calls `after`.
func _add_boons(box: Container, run: Dictionary, after: Callable) -> void:
	for v: Variant in run.get("offer", []):
		var id: String = str(v)
		box.add_child(_choice(str(Str.BOON_NAMES[id]), str(Str.BOON_TEXT[id]), func() -> void:
			Save.take_boon(id)
			after.call()))


## A button with a name and a line on what it does.
func _choice(title: String, text: String, on_press: Callable) -> Button:
	var b: Button = Ui.button_secondary("", on_press)
	b.custom_minimum_size = Vector2(0, 140)
	b.accessibility_name = "%s. %s" % [title, text]
	var words: VBoxContainer = Ui.vbox(0)
	words.alignment = BoxContainer.ALIGNMENT_CENTER
	words.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	words.offset_left = Ui.S2
	words.offset_right = -Ui.S2
	words.add_child(Ui.label(title, Ui.FONT, Ui.GOLD))
	words.add_child(Ui.label(text, Ui.FONT_SMALL, Ui.TEXT))
	for c: Control in [words, words.get_child(0), words.get_child(1)]:
		c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	b.add_child(words)
	return b


func _on_run_finished(won: bool) -> void:
	Sfx.play("win" if won else "lose")
	Sfx.pattern("win" if won else "lose")
	var played: Dictionary = _game.get("run_played")
	var round_no: int = SiegeRun.round_of(played)
	var paid: int = int(_game.get("paid"))
	var reward: String = Str.GOLD_EARNED % paid if paid > 0 else ""
	var tasks_done: int = (_game.get("paid_lines") as PackedStringArray).size()
	if tasks_done > 0:
		reward += "   " + (Str.RUN_TASK if tasks_done == 1 else Str.RUN_TASKS % tasks_done)
	var box: VBoxContainer = Ui.vbox(Ui.S2)
	box.add_child(Ui.label(Str.RUN_WON % round_no if won else Str.RUN_OVER, Ui.FONT_BIG, Ui.GOLD if won else Ui.BAD))
	if reward != "":
		box.add_child(Ui.label(reward, Ui.FONT_SMALL, Ui.GOLD))
	var focus: Button
	if won:
		box.add_child(Ui.spacer())
		var run: Dictionary = Save.siege_run()
		if (run["offer"] as Array).is_empty():
			focus = Ui.button(Str.RUN_GO % SiegeRun.round_of(run), start_run_round)
			box.add_child(focus)
		else:
			box.add_child(Ui.label(Str.RUN_PICK, Ui.FONT, Ui.TEXT))
			var at: int = box.get_child_count()
			_add_boons(box, run, start_run_round)
			focus = box.get_child(at)
		box.add_child(Ui.spacer())
		box.add_child(Ui.button_secondary(Str.RUN_LATER, show_run))
	else:
		box.add_child(Ui.label(Str.RUN_SUMMARY % (round_no - 1), Ui.FONT, Ui.TEXT))
		if bool(played.get("record", false)):
			box.add_child(Ui.label(Str.RUN_RECORD, Ui.FONT, Ui.GOLD))
		box.add_child(_boon_list(played))
		box.add_child(Ui.spacer())
		focus = Ui.button(Str.RUN_AGAIN, start_run_round)
		box.add_child(focus)
		box.add_child(Ui.button_secondary(Str.RUN, show_run))
	_show_overlay(box, "run_results", true, won)
	focus.grab_focus.call_deferred()


# --- Daily ---


## The day's result and a button to share it, next to `beside`.
func _add_card(box: VBoxContainer, day: int, beside: Button) -> void:
	var card: Dictionary = Save.daily_card(day)
	box.add_child(DailyCard.new(card))
	var note: Label = Ui.label("", Ui.FONT_SMALL, Ui.GOOD)
	note.visible = false
	note.accessibility_live = DisplayServer.LIVE_POLITE
	var row: HBoxContainer = Ui.hbox(Ui.S2)
	row.add_child(Ui.button_secondary(Str.DAILY_SHARE, func() -> void:
		if not Sharing.share(SiegeDaily.share_text(day, card)):
			note.text = Str.DAILY_COPIED
			note.visible = true))
	row.add_child(beside)
	for b: Button in row.get_children():
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	box.add_child(row)
	box.add_child(note)


## The daily siege, today's three tasks and the chest progress of each chapter reached.
func show_daily() -> void:
	_daily = false
	_set_screen("daily")
	var day: int = SiegeDaily.today()
	var box: VBoxContainer = Ui.vbox(Ui.S2)
	box.add_child(_top_bar(Str.DAILY, show_title))
	var per: int = maxi(balance.levels_per_chapter, 1)
	var chapter: int = balance.chapter_of(Save.next_level(level_count()))
	# Stars won before chests existed still count: open what they have earned.
	var back_pay: int = 0
	for c: int in range(0, chapter + 1):
		back_pay += Save.open_chests(c, Save.chapter_stars(c, per))
	if back_pay > 0:
		box.add_child(Ui.label(Str.CHEST_PAID % back_pay, Ui.FONT, Ui.GOLD))
	var scroll: ScrollContainer = ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	var list: VBoxContainer = Ui.vbox(Ui.S2)
	list.size_flags_horizontal = Control.SIZE_EXPAND_FILL

	var siege: PanelContainer = Ui.panel(Ui.SURFACE, Ui.RADIUS_SMALL)
	var sbox: VBoxContainer = Ui.vbox(Ui.S1)
	var twist: int = SiegeDaily.twist(day)
	sbox.add_child(Ui.label(Str.DAILY_TITLE % Str.TWIST_NAMES[twist], Ui.FONT, Ui.TEXT, HORIZONTAL_ALIGNMENT_LEFT))
	sbox.add_child(Ui.label(Str.TWIST_TEXT[twist], Ui.FONT_SMALL, Ui.TEXT, HORIZONTAL_ALIGNMENT_LEFT))
	var powers: PackedStringArray = PackedStringArray()
	for k: int in SiegeDaily.daily_powers(day):
		powers.append(Str.SHOTS[k])
	sbox.add_child(Ui.label(Str.DAILY_FAIR_BARE if powers.is_empty() else Str.DAILY_FAIR % ", ".join(powers), Ui.FONT_SMALL, Ui.MUTED, HORIZONTAL_ALIGNMENT_LEFT))
	var won: bool = Save.daily_won_today(day)
	var streak: int = Save.daily_streak(day)
	var note: Label = Ui.label(Str.DAILY_DONE if won else Str.DAILY_NOTE % SiegeDaily.daily_pay(Save.daily_streak_next(day), 1), Ui.FONT_SMALL, Ui.MUTED, HORIZONTAL_ALIGNMENT_LEFT)
	note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	sbox.add_child(note)
	sbox.add_child(Ui.label("%s   %s" % [Str.DAILY_STREAK % streak, Str.DAILY_AT_RISK if Save.daily_at_risk(day) else Str.DAILY_FORGIVES], Ui.FONT_SMALL, Ui.GOLD, HORIZONTAL_ALIGNMENT_LEFT))
	var play: Button = Ui.button(Str.DAILY_AGAIN if won else Str.DAILY_PLAY, start_daily)
	if won:
		Ui.style_secondary(play)
	if won and Save.daily_card(day).has("marks"):
		_add_card(sbox, day, play)
	else:
		sbox.add_child(play)
	siege.add_child(Ui.margin(sbox, Ui.S2))
	list.add_child(siege)

	var tasks: PanelContainer = Ui.panel(Ui.SURFACE, Ui.RADIUS_SMALL)
	var tbox: VBoxContainer = Ui.vbox(Ui.S1)
	tbox.add_child(Ui.label(Str.TASKS_HEAD, Ui.FONT, Ui.TEXT, HORIZONTAL_ALIGNMENT_LEFT))
	tbox.add_child(Ui.label(Str.TASKS_NOTE % SiegeDaily.TASK_PAY, Ui.FONT_SMALL, Ui.MUTED, HORIZONTAL_ALIGNMENT_LEFT))
	for id: String in Save.tasks(day, Save.owned_tank_count() > 1, not ShotKind.opened(chapter).is_empty()):
		var need: int = int(SiegeDaily.TASKS[id])
		var have: int = Save.task_progress(id)
		var row: HBoxContainer = Ui.hbox(Ui.S2)
		var name: Label = Ui.label(str(Str.TASK_NAMES[id]) % need, Ui.FONT_SMALL, Ui.TEXT, HORIZONTAL_ALIGNMENT_LEFT)
		name.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(name)
		var count: Label = Ui.label(Str.TASK_DONE if have >= need else Str.TASK_COUNT % [have, need], Ui.FONT_SMALL, Ui.GOOD if have >= need else Ui.GOLD)
		count.autowrap_mode = TextServer.AUTOWRAP_OFF
		row.add_child(count)
		tbox.add_child(row)
	tasks.add_child(Ui.margin(tbox, Ui.S2))
	list.add_child(tasks)

	var chests: PanelContainer = Ui.panel(Ui.SURFACE, Ui.RADIUS_SMALL)
	var cbox: VBoxContainer = Ui.vbox(Ui.S1)
	cbox.add_child(Ui.label(Str.CHEST_HEAD, Ui.FONT, Ui.TEXT, HORIZONTAL_ALIGNMENT_LEFT))
	var cnote: Label = Ui.label(Str.CHEST_NOTE, Ui.FONT_SMALL, Ui.MUTED, HORIZONTAL_ALIGNMENT_LEFT)
	cnote.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	cbox.add_child(cnote)
	for c: int in range(0, chapter + 1):
		var got: int = Save.chapter_stars(c, per)
		var row: HBoxContainer = Ui.hbox(Ui.S2)
		var name: Label = Ui.label(Str.CHEST_ROW % [balance.chapters[c], got], Ui.FONT_SMALL, Ui.TEXT, HORIZONTAL_ALIGNMENT_LEFT)
		name.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(name)
		for i: int in SiegeDaily.CHEST_STARS.size():
			var open: bool = Save.chest_open(c, i)
			var chest: Label = Ui.label("%d" % SiegeDaily.CHEST_PAY[i], Ui.FONT_SMALL, Ui.GOOD if open else Ui.MUTED, HORIZONTAL_ALIGNMENT_LEFT)
			chest.autowrap_mode = TextServer.AUTOWRAP_OFF
			chest.custom_minimum_size = Vector2(90, 0)
			row.add_child(Sprites.picture(Sprites.icon("chest_open" if open else "chest_closed"), 56.0, not open))
			row.add_child(chest)
		cbox.add_child(row)
	chests.add_child(Ui.margin(cbox, Ui.S2))
	list.add_child(chests)

	scroll.add_child(list)
	box.add_child(scroll)
	_root.add_child(box)
	_fade_in(box)
	play.grab_focus.call_deferred()


## Upgrades for shots, cannon and keep, bought with Gold.
func show_armory() -> void:
	_set_screen("armory")
	var box: VBoxContainer = Ui.vbox(Ui.S2)
	box.add_child(_top_bar(Str.ARMORY, show_title))
	var purse: HBoxContainer = Ui.hbox(Ui.S1)
	purse.alignment = BoxContainer.ALIGNMENT_CENTER
	purse.add_child(Sprites.picture(Sprites.icon("coin"), 56.0))
	var gold: Label = Ui.label(Str.GOLD % Save.gold(), Ui.FONT_BIG, Ui.GOLD)
	gold.autowrap_mode = TextServer.AUTOWRAP_OFF
	purse.add_child(gold)
	box.add_child(purse)
	box.add_child(Ui.label(Str.ARMORY_NOTE, Ui.FONT_SMALL, Ui.MUTED))
	var scroll: ScrollContainer = ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	var list: VBoxContainer = Ui.vbox(Ui.S2)
	list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var chapter: int = balance.chapter_of(Save.next_level(level_count()))
	var first: Button
	var tanks: PanelContainer = _tank_panel(chapter)
	list.add_child(tanks)
	if tanks.has_meta("button"):
		first = tanks.get_meta("button") as Button
	if not ShotKind.opened(chapter).is_empty():
		list.add_child(_loadout_panel(chapter))
	for id: String in Armory.items():
		var row: Control = _armory_row(id, chapter)
		list.add_child(row)
		if first == null:
			first = row.get_meta("button") as Button
	scroll.add_child(list)
	box.add_child(scroll)
	_root.add_child(box)
	_fade_in(box)
	if first != null:
		first.grab_focus.call_deferred()


func _armory_row(id: String, chapter: int) -> PanelContainer:
	var kind: int = Armory.SHOT_IDS.find(id)
	var title: String = Str.SHOTS[kind] if kind >= 0 else str(Str.ARMORY_NAMES[id])
	var lvl: int = Save.gear_level(id)
	var panel: PanelContainer = Ui.panel(Ui.SURFACE, Ui.RADIUS_SMALL)
	var row: HBoxContainer = Ui.hbox(Ui.S2)
	var open: bool = Armory.is_open(id, chapter)
	row.add_child(Sprites.picture(Sprites.item(id), 96.0, not open))
	var words: VBoxContainer = Ui.vbox(0)
	words.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	words.add_child(Ui.label(title, Ui.FONT, Ui.TEXT, HORIZONTAL_ALIGNMENT_LEFT))
	var sub: String = Str.ARMORY_LEVEL % [lvl, Armory.MAX_LEVEL] if open else Str.ARMORY_LOCKED % (ShotKind.unlock_chapter(kind, SiegeGame.PLAYER) + 1)
	words.add_child(Ui.label(sub, Ui.FONT_SMALL, Ui.GOLD if open else Ui.MUTED, HORIZONTAL_ALIGNMENT_LEFT))
	var what: Label = Ui.label(str(Str.ARMORY_TEXT[id]), Ui.FONT_SMALL, Ui.MUTED, HORIZONTAL_ALIGNMENT_LEFT)
	what.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	words.add_child(what)
	row.add_child(words)
	var price: int = Armory.cost(lvl)
	var buy: Button
	if lvl >= Armory.MAX_LEVEL:
		buy = Ui.button_secondary(Str.ARMORY_TOP, func() -> void: pass, 320.0)
		buy.disabled = true
	else:
		buy = Ui.button(Str.ARMORY_BUY % price, func() -> void:
			if Save.upgrade(id):
				Sfx.play("win")
			show_armory(), 320.0)
		buy.accessibility_name = Str.ARMORY_BUY_A11Y % [title, lvl + 1, price]
		buy.disabled = not open or Save.gold() < price
	buy.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(buy)
	panel.add_child(Ui.margin(row, Ui.S2))
	panel.set_meta("button", buy)
	return panel


## One row per tank: buy it once, then pick which one fires from your crown.
func _tank_panel(chapter: int) -> PanelContainer:
	var panel: PanelContainer = Ui.panel(Ui.SURFACE, Ui.RADIUS_SMALL)
	var box: VBoxContainer = Ui.vbox(Ui.S1)
	box.add_child(Ui.label(Str.TANK_HEAD, Ui.FONT, Ui.TEXT, HORIZONTAL_ALIGNMENT_LEFT))
	var note: Label = Ui.label(Str.TANK_NOTE, Ui.FONT_SMALL, Ui.MUTED, HORIZONTAL_ALIGNMENT_LEFT)
	note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	box.add_child(note)
	var first: Button
	for t: int in TankKind.COUNT:
		var tank: int = t
		var row: HBoxContainer = Ui.hbox(Ui.S2)
		row.add_child(Sprites.picture(Sprites.tank(t), 144.0, not TankKind.is_open(t, chapter)))
		var words: VBoxContainer = Ui.vbox(0)
		words.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var open: bool = TankKind.is_open(t, chapter)
		words.add_child(Ui.label(Str.TANKS[t], Ui.FONT, Ui.TEXT if open else Ui.MUTED, HORIZONTAL_ALIGNMENT_LEFT))
		var what: Label = Ui.label(Str.TANK_TEXT[t] if open else Str.ARMORY_LOCKED % (TankKind.UNLOCK[t] + 1), Ui.FONT_SMALL, Ui.MUTED, HORIZONTAL_ALIGNMENT_LEFT)
		what.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		words.add_child(what)
		row.add_child(words)
		var b: Button
		if Save.tank() == t:
			b = Ui.button(Str.TANK_IN_USE, func() -> void: pass, 320.0)
			b.disabled = true
		elif Save.owns_tank(t):
			b = Ui.button_secondary(Str.TANK_USE, func() -> void:
				Save.set_tank(tank)
				Sfx.play("tap")
				show_armory(), 320.0)
			b.accessibility_name = Str.TANK_USE_A11Y % Str.TANKS[t]
		else:
			b = Ui.button(Str.ARMORY_BUY % TankKind.PRICE[t], func() -> void:
				if Save.buy_tank(tank, chapter):
					Sfx.play("win")
				show_armory(), 320.0)
			b.accessibility_name = Str.TANK_BUY_A11Y % [Str.TANKS[t], TankKind.PRICE[t]]
			b.disabled = not open or Save.gold() < TankKind.PRICE[t]
		b.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		row.add_child(b)
		box.add_child(row)
		if first == null and not b.disabled:
			first = b
	panel.add_child(Ui.margin(box, Ui.S2))
	if first != null:
		panel.set_meta("button", first)
	return panel


## Toggles for the powers to bring, as many as the tank carries.
func _loadout_panel(chapter: int) -> PanelContainer:
	var size: int = TankKind.LOADOUT[Save.tank()]
	var bring: Array[int] = ShotKind.loadout(chapter, Save.loadout(), size)
	var panel: PanelContainer = Ui.panel(Ui.SURFACE, Ui.RADIUS_SMALL)
	var box: VBoxContainer = Ui.vbox(Ui.S1)
	box.add_child(Ui.label(Str.LOADOUT_HEAD, Ui.FONT, Ui.TEXT, HORIZONTAL_ALIGNMENT_LEFT))
	var note: Label = Ui.label(Str.LOADOUT_NOTE % size, Ui.FONT_SMALL, Ui.MUTED, HORIZONTAL_ALIGNMENT_LEFT)
	note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	box.add_child(note)
	var grid: GridContainer = GridContainer.new()
	grid.columns = 4
	grid.add_theme_constant_override("h_separation", Ui.S1)
	grid.add_theme_constant_override("v_separation", Ui.S1)
	for k: int in ShotKind.opened(chapter):
		var kind: int = k
		var on: bool = bring.has(k)
		var b: Button
		var text: String = "%s  %s" % [Str.SHOTS[k], "*" if on else ""]
		if on:
			b = Ui.button(Str.SHOTS[k], func() -> void: pass)
		else:
			b = Ui.button_secondary(Str.SHOTS[k], func() -> void:
				var now: Array[int] = ShotKind.loadout(chapter, Save.loadout(), size)
				if now.size() >= size:
					now.remove_at(0)
				now.append(kind)
				Save.set_loadout(now)
				show_armory())
		b.icon = Sprites.shot(kind)
		b.add_theme_constant_override("icon_max_width", 56)
		b.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
		b.toggle_mode = true
		b.button_pressed = on
		b.accessibility_name = Str.LOADOUT_A11Y % [Str.SHOTS[k], Str.LOADOUT_ON if on else Str.LOADOUT_OFF]
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.tooltip_text = text
		grid.add_child(b)
	box.add_child(grid)
	panel.add_child(Ui.margin(box, Ui.S2))
	panel.set_meta("button", grid.get_child(0))
	return panel
