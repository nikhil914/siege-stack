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


## Toggles for the powers to bring, at most ShotKind.LOADOUT.
func _loadout_panel(chapter: int) -> PanelContainer:
	var bring: Array[int] = ShotKind.loadout(chapter, Save.loadout())
	var panel: PanelContainer = Ui.panel(Ui.SURFACE, Ui.RADIUS_SMALL)
	var box: VBoxContainer = Ui.vbox(Ui.S1)
	box.add_child(Ui.label(Str.LOADOUT_HEAD, Ui.FONT, Ui.TEXT, HORIZONTAL_ALIGNMENT_LEFT))
	var note: Label = Ui.label(Str.LOADOUT_NOTE, Ui.FONT_SMALL, Ui.MUTED, HORIZONTAL_ALIGNMENT_LEFT)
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
				var now: Array[int] = ShotKind.loadout(chapter, Save.loadout())
				if now.size() >= ShotKind.LOADOUT:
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
