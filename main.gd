extends Shell

var balance: SiegeBalance = load("res://data/balance.tres")


## Finds nothing until _ready swaps in the store's updater, in builds that have one.
var _updater: AppUpdater = AppUpdater.new()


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


func make_game(level: int) -> Control:
	var view: BattleView = BattleView.new()
	if _daily:
		view.setup(balance, level, false, SiegeDaily.daily_level(balance, SiegeDaily.today(), level))
	else:
		view.setup(balance, level, not Save.tutorial_done() and level == 0)
	return view


func show_title() -> void:
	_daily = false
	super()
	_offer_update()


func show_levels() -> void:
	_daily = false
	super()


func title_buttons(box: VBoxContainer) -> void:
	if Save.has_progress():
		var day: int = SiegeDaily.today()
		var sub: String = Str.DAILY_STREAK % Save.daily_streak(day) if Save.daily_won_today(day) else Str.DAILY_READY
		box.add_child(Ui.button_secondary(Str.DAILY_BUTTON % sub, show_daily))
		box.add_child(Ui.button_secondary("%s   %s" % [Str.ARMORY, Str.GOLD % Save.gold()], show_armory))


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
	return Save.daily_index(SiegeDaily.today(), Save.next_level(level_count()))


func start_daily() -> void:
	_close_overlay()
	_start_daily_game(_daily_index())


func _start_daily_game(index: int) -> void:
	_daily = true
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


func start_game(level: int) -> void:
	if _daily:
		_start_daily_game(level)
		return
	super(level)


func _on_finished(won: bool, stars: int, text: String) -> void:
	if not _daily:
		super(won, stars, text)
		return
	Sfx.play("win" if won else "lose")
	Sfx.pattern("win" if won else "lose")
	var info: Dictionary = _game.call("result_info")
	var box: VBoxContainer = Ui.vbox(Ui.S3)
	box.add_child(Ui.label(str(info.get("head", "")), Ui.FONT_BIG, Ui.GOLD if won else Ui.BAD))
	box.add_child(Ui.label(Str.DAILY_HEAD, Ui.FONT, Ui.MUTED))
	var reward: String = str(info.get("reward", ""))
	if reward != "":
		var r: Label = Ui.label(reward, Ui.FONT, Ui.GOLD)
		r.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		box.add_child(r)
	box.add_child(Ui.spacer())
	var again: Button = Ui.button(Str.RETRY if not won else Str.DAILY_AGAIN, func() -> void:
		_close_overlay()
		_start_daily_game(_level))
	if won:
		Ui.style_secondary(again)
	var back: Button = Ui.button(Str.DAILY, func() -> void:
		_close_overlay()
		show_daily())
	if not won:
		Ui.style_secondary(back)
	box.add_child(back if won else again)
	box.add_child(again if won else back)
	_show_overlay(box, "daily_results", true)
	(back if won else again).grab_focus.call_deferred()


func _leave_game() -> void:
	if _daily:
		show_daily()
		return
	super()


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
	var index: int = _daily_index()
	sbox.add_child(Ui.label(Str.DAILY_TITLE % level_name(index), Ui.FONT, Ui.TEXT, HORIZONTAL_ALIGNMENT_LEFT))
	var won: bool = Save.daily_won_today(day)
	var streak: int = Save.daily_streak(day)
	var next_streak: int = SiegeDaily.streak_after(int(Save.get_value("daily_won", -1)), int(Save.get_value("daily_streak", 0)), day)
	var note: Label = Ui.label(Str.DAILY_DONE if won else Str.DAILY_NOTE % SiegeDaily.daily_pay(next_streak), Ui.FONT_SMALL, Ui.MUTED, HORIZONTAL_ALIGNMENT_LEFT)
	note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	sbox.add_child(note)
	sbox.add_child(Ui.label(Str.DAILY_STREAK % streak, Ui.FONT_SMALL, Ui.GOLD, HORIZONTAL_ALIGNMENT_LEFT))
	var play: Button = Ui.button(Str.DAILY_AGAIN if won else Str.DAILY_PLAY, start_daily)
	if won:
		Ui.style_secondary(play)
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
			var chest: Label = Ui.label("%d" % SiegeDaily.CHEST_PAY[i], Ui.FONT_SMALL, Ui.GOOD if open else Ui.MUTED)
			chest.autowrap_mode = TextServer.AUTOWRAP_OFF
			chest.custom_minimum_size = Vector2(90, 0)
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
	box.add_child(Ui.label(Str.GOLD % Save.gold(), Ui.FONT_BIG, Ui.GOLD))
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
	var words: VBoxContainer = Ui.vbox(0)
	words.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	words.add_child(Ui.label(title, Ui.FONT, Ui.TEXT, HORIZONTAL_ALIGNMENT_LEFT))
	var open: bool = Armory.is_open(id, chapter)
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
		var swatch: ColorRect = ColorRect.new()
		swatch.color = TankKind.HULL[t]
		swatch.custom_minimum_size = Vector2(28, 28)
		swatch.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		row.add_child(swatch)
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
