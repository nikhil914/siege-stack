extends Shell

var balance: SiegeBalance = load("res://data/balance.tres")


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


func make_game(level: int) -> Control:
	var view: BattleView = BattleView.new()
	view.setup(balance, level, not Save.tutorial_done() and level == 0)
	return view


func title_buttons(box: VBoxContainer) -> void:
	if Save.has_progress():
		box.add_child(Ui.button_secondary("%s   %s" % [Str.ARMORY, Str.GOLD % Save.gold()], show_armory))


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
