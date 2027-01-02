class_name Shell
extends Control
## Base main scene: title, level map, settings, game host, pause, results and back handling.
## Each app extends this and overrides the hooks in the first block.
##
## A game Control must have signal finished(won: bool, stars: int, text: String).
## Optional: signal pause_requested, result_info() -> Dictionary with keys
## head, rows ([text, ok] pairs), tip; and level_title() -> String.

const TOP_SAFE: int = 24
const TITLE_WIDTH: int = 860
const SHEET_W: int = 820
## Taps on the version in Settings that open the play log.
const LOG_TAPS: int = 7
## Result timing in seconds: before the first star, between stars, and the Gold count.
const STAR_START: float = 0.15
const STAR_GAP: float = 0.25
const GOLD_COUNT: float = 0.45

var _root: MarginContainer
var _art: Control
var _overlay: Control
var _screen: String = ""
var _level: int = 0
var _game: Control


func app_title() -> String:
	return ""


func tagline() -> String:
	return ""


func accent() -> Color:
	return Ui.PRIMARY


func level_count() -> int:
	return 0


func level_name(level: int) -> String:
	return Str.LEVEL_N % (level + 1)


## Chapter titles for the level map. Empty puts every level on one page.
func chapter_names() -> PackedStringArray:
	return PackedStringArray()


func levels_per_chapter() -> int:
	return 10


func make_game(_level_index: int) -> Control:
	return Control.new()


## Adds lines under the title, for example a best score.
func title_extras(_box: VBoxContainer) -> void:
	pass


## Extra menu buttons under Levels on the title screen.
func title_buttons(_box: VBoxContainer) -> void:
	pass


## Adds help to the sheet of a lost battle, in place of the tip. Returns false when there is none.
func lose_help(_box: VBoxContainer) -> bool:
	return false


## A menu button to share the title screen's last row with Settings, or null.
## Marks bosses and new things on the level map before it is built.
func dress_map(_map: LevelMap) -> void:
	pass


## Lines on a won level's card, under its stars.
func level_card(_level_index: int) -> PackedStringArray:
	return PackedStringArray()


## One line on what to go for after a win, or "".
func next_goal(_info: Dictionary) -> String:
	return ""


func beside_levels() -> Array[Button]:
	return []


func beside_settings() -> Button:
	return null


## Buttons side by side, each as wide as the others.
func button_row(buttons: Array[Button]) -> HBoxContainer:
	var row: HBoxContainer = Ui.hbox(Ui.S2)
	for b: Button in buttons:
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(b)
	return row


## What the pause card calls the way out of the battle on screen.
func leave_label() -> String:
	return Str.MENU


## Whether the pause card offers Restart for the battle on screen.
func can_restart() -> bool:
	return true


func play_label() -> String:
	return Str.PLAY


func _ready() -> void:
	theme = Ui.theme(accent())
	set_anchors_preset(Control.PRESET_FULL_RECT)
	var bg: ColorRect = ColorRect.new()
	bg.color = Ui.BG
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(bg)
	_art = TitleArt.new()
	_art.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(_art)
	_root = MarginContainer.new()
	_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	_set_margins(Ui.PAD)
	add_child(_root)
	show_title()


func _set_margins(pad: int) -> void:
	for side: String in ["left", "right", "bottom"]:
		_root.add_theme_constant_override("margin_" + side, pad)
	_root.add_theme_constant_override("margin_top", mini(TOP_SAFE, pad) if pad > 0 else 0)


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_GO_BACK_REQUEST:
		go_back()
	elif what == NOTIFICATION_APPLICATION_PAUSED and _screen == "game" and _overlay == null:
		show_pause()


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel"):
		go_back()
		get_viewport().set_input_as_handled()


func go_back() -> void:
	if _overlay != null:
		var kind: String = str(_overlay.get_meta("kind", ""))
		_close_overlay()
		if kind.ends_with("results"):
			_leave_game()
		return
	match _screen:
		"game":
			show_pause()
		"levels", "settings", "armory", "daily", "run", "duel", "trophies":
			show_title()
		_:
			_ask_quit()


func screen() -> String:
	return _screen


func overlay_kind() -> String:
	return "" if _overlay == null else str(_overlay.get_meta("kind", ""))


# --- Title ---


func show_title() -> void:
	_set_screen("title")
	var box: VBoxContainer = Ui.vbox(Ui.S3)
	box.alignment = BoxContainer.ALIGNMENT_CENTER
	box.custom_minimum_size = Vector2(TITLE_WIDTH, 0)
	box.add_child(Ui.spacer())
	var title: Label = Ui.label(app_title(), Ui.FONT_HUGE, Ui.TEXT)
	title.add_theme_constant_override("outline_size", 22)
	title.add_theme_color_override("font_outline_color", Ui.BG)
	box.add_child(title)
	var tag: Label = Ui.label(tagline(), Ui.FONT, Ui.TEXT)
	tag.add_theme_constant_override("outline_size", 10)
	tag.add_theme_color_override("font_outline_color", Color(Ui.BG, 0.8))
	box.add_child(tag)
	title_extras(box)
	box.add_child(Ui.spacer())
	var first: Button
	if level_count() > 0 and Save.has_progress():
		var next: int = Save.next_level(level_count())
		first = Ui.button("%s   %s" % [Str.CONTINUE, Str.CONTINUE_SUB % [next + 1, level_name(next)]], start_game.bind(next))
		box.add_child(first)
		_add_levels(box)
	else:
		first = Ui.button(play_label(), start_game.bind(0))
		box.add_child(first)
		if level_count() > 1:
			_add_levels(box)
	title_buttons(box)
	var settings: Button = Ui.button_secondary(Str.SETTINGS, show_settings)
	var beside: Button = beside_settings()
	if beside != null:
		box.add_child(button_row([beside, settings]))
	else:
		box.add_child(settings)
	box.add_child(Ui.spacer())
	var center: CenterContainer = CenterContainer.new()
	center.add_child(box)
	_root.add_child(center)
	_fade_in(box)
	first.grab_focus.call_deferred()


func _add_levels(box: VBoxContainer) -> void:
	var levels: Button = Ui.button_secondary(Str.LEVELS, show_levels)
	var row: Array[Button] = [levels]
	row.append_array(beside_levels())
	box.add_child(button_row(row))


# --- Levels ---


func show_levels() -> void:
	_set_screen("levels", 0)
	var stack: Control = Control.new()
	stack.size_flags_vertical = Control.SIZE_EXPAND_FILL
	var map: LevelMap = LevelMap.new()
	var names: PackedStringArray = PackedStringArray()
	for i: int in level_count():
		names.append(level_name(i))
	dress_map(map)
	map.setup(names, Save.next_level(level_count()), chapter_names(), levels_per_chapter())
	map.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	map.picked.connect(pick_level)
	stack.add_child(map)
	var bar: HBoxContainer = _top_bar(Str.LEVELS, show_title)
	var stars: HBoxContainer = Ui.hbox(Ui.S1)
	var star: Icon = Icon.new()
	star.kind = "star"
	star.colour = Ui.GOLD
	star.fill = 0.8
	star.custom_minimum_size = Vector2(56, 56)
	stars.add_child(star)
	var total: Label = Ui.label(Str.STARS_TOTAL % [Save.total_stars(), level_count() * 3], Ui.FONT, Ui.TEXT)
	total.autowrap_mode = TextServer.AUTOWRAP_OFF
	total.add_theme_constant_override("outline_size", 10)
	total.add_theme_color_override("font_outline_color", Color(Ui.BG, 0.7))
	stars.add_child(total)
	bar.get_child(2).queue_free()
	bar.add_child(stars)
	var bar_margin: MarginContainer = Ui.margin(bar, Ui.PAD)
	bar_margin.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	bar_margin.add_theme_constant_override("margin_top", TOP_SAFE)
	stack.add_child(bar_margin)
	_root.add_child(stack)
	_fade_in(stack)
	map.focus_current.call_deferred()


## A level not won yet starts at once. A won one shows its card first.
func pick_level(level: int) -> void:
	if Save.stars(level) == 0:
		start_game(level)
		return
	var box: VBoxContainer = Ui.vbox(Ui.S3)
	box.add_child(Ui.label("%d  %s" % [level + 1, level_name(level)], Ui.FONT_BIG))
	var row: StarRow = Ui.stars(Save.stars(level), 96.0)
	row.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	row.accessibility_name = Str.A11Y_STARS % Save.stars(level)
	box.add_child(row)
	for line: String in level_card(level):
		box.add_child(Ui.label(line, Ui.FONT_SMALL, Ui.TEXT))
	var play: Button = Ui.button(Str.PLAY_AGAIN, func() -> void: start_game(level))
	box.add_child(play)
	box.add_child(Ui.button_secondary(Str.CLOSE, _close_overlay))
	_show_overlay(box, "level")
	play.grab_focus.call_deferred()


# --- Settings ---


func show_settings() -> void:
	_set_screen("settings")
	var box: VBoxContainer = Ui.vbox(Ui.S2)
	box.add_child(_top_bar(Str.SETTINGS, show_title))
	var list: VBoxContainer = Ui.vbox(Ui.S2)
	list.custom_minimum_size = Vector2(TITLE_WIDTH + 500, 0)
	list.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	# Two columns of switches, so the screen still fits a phone in landscape.
	var grid: GridContainer = GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", Ui.S2)
	grid.add_theme_constant_override("v_separation", Ui.S2)
	for pair: Array in [[Str.SOUND, "sound"], [Str.MUSIC, "music"], [Str.VIBRATION, "haptics"], [Str.SCREEN_SHAKE, "shake"],
			[Str.REDUCE_MOTION, "reduce_motion"], [Str.CREW_SPEECH, "crew_speech"], [Str.FINE_AIM, "fine_aim"]]:
		var tg: Button = _toggle(pair[0], pair[1])
		tg.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		grid.add_child(tg)
	list.add_child(grid)
	var note: Label = Ui.label("", Ui.FONT_SMALL, Ui.GOOD)
	var row: HBoxContainer = Ui.hbox(Ui.S2)
	var replay: Button = Ui.button_secondary(Str.REPLAY_TUTORIAL, func() -> void:
		Save.reset_tutorial()
		note.text = Str.TUTORIAL_RESET)
	replay.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(replay)
	var credits: Button = Ui.button_secondary(Str.CREDITS, show_credits)
	credits.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(credits)
	var privacy: Button = Ui.button_secondary(Str.PRIVACY, func() -> void: OS.shell_open(Str.PRIVACY_URL))
	privacy.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(privacy)
	list.add_child(row)
	list.add_child(note)
	box.add_child(list)
	box.add_child(Ui.spacer())
	var version: String = str(ProjectSettings.get_setting("application/config/version", ""))
	var about: Label = Ui.label("%s  %s" % [app_title(), Str.VERSION % version], Ui.FONT_SMALL, Ui.MUTED)
	about.mouse_filter = Control.MOUSE_FILTER_STOP
	var taps: Array[int] = [0]
	about.gui_input.connect(func(e: InputEvent) -> void:
		if e is InputEventMouseButton and e.pressed:
			taps[0] += 1
			if taps[0] == LOG_TAPS:
				taps[0] = 0
				show_play_log())
	box.add_child(about)
	_root.add_child(box)
	_fade_in(box)
	(grid.get_child(0) as Control).grab_focus.call_deferred()


## Notes for testers, behind a few taps on the version in Settings.
func show_play_log() -> void:
	Save.flush()
	var text: String = PlayLog.text(Save.play_log(), str(ProjectSettings.get_setting("application/config/version", "")))
	var box: VBoxContainer = Ui.vbox(Ui.S3)
	box.add_child(Ui.label(Str.LOG, Ui.FONT_BIG))
	box.add_child(Ui.label(text, Ui.FONT_SMALL, Ui.TEXT, HORIZONTAL_ALIGNMENT_LEFT))
	var note: Label = Ui.label(Str.LOG_NOTE, Ui.FONT_SMALL, Ui.MUTED)
	box.add_child(note)
	var close: Button = Ui.button(Str.CLOSE, _close_overlay)
	box.add_child(Ui.button_secondary(Str.DAILY_SHARE, func() -> void:
		if not Sharing.share(text):
			note.text = Str.DAILY_COPIED))
	box.add_child(close)
	_show_overlay(box, "log")
	close.grab_focus.call_deferred()


func show_credits() -> void:
	var box: VBoxContainer = Ui.vbox(Ui.S3)
	box.add_child(Ui.label(Str.CREDITS, Ui.FONT_BIG))
	for line: String in Str.CREDIT_LINES:
		box.add_child(Ui.label(line, Ui.FONT_SMALL, Ui.TEXT))
	var close: Button = Ui.button(Str.CLOSE, _close_overlay)
	box.add_child(close)
	_show_overlay(box, "credits")
	close.grab_focus.call_deferred()


# --- Game ---


func start_game(level: int) -> void:
	_set_screen("game", 0)
	_level = level
	if level_count() > 0:
		Save.set_last_level(level)
	_game = make_game(level)
	_game.set_anchors_preset(Control.PRESET_FULL_RECT)
	_game.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_game.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_game.connect("finished", _on_finished)
	if _game.has_signal("pause_requested"):
		_game.connect("pause_requested", show_pause)
	_root.add_child(_game)
	_art.visible = false


func game() -> Control:
	return _game


func _leave_game() -> void:
	if level_count() > 0:
		show_levels()
	else:
		show_title()


func show_pause() -> void:
	if _game == null or _overlay != null:
		return
	_game.process_mode = Node.PROCESS_MODE_DISABLED
	var box: VBoxContainer = Ui.vbox(Ui.S3)
	var head: String = str(_game.call("level_title")) if _game.has_method("level_title") else Str.PAUSE_TITLE
	box.add_child(Ui.label(head, Ui.FONT_BIG))
	var resume: Button = Ui.button(Str.RESUME, _close_overlay)
	box.add_child(resume)
	var row: HBoxContainer = Ui.hbox(Ui.S2)
	if can_restart():
		var restart: Button = Ui.button_secondary(Str.RESTART, func() -> void: start_game(_level))
		restart.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(restart)
	var levels: Button = Ui.button_secondary(leave_label(), func() -> void:
		_close_overlay()
		_leave_game())
	levels.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(levels)
	box.add_child(row)
	var help: VBoxContainer = Ui.vbox(Ui.S1)
	help.add_child(Ui.label(Str.HOW_TO_PLAY, Ui.FONT, Ui.GOLD))
	for line: String in Str.HELP_LINES:
		help.add_child(Ui.label(line, Ui.FONT_SMALL, Ui.TEXT, HORIZONTAL_ALIGNMENT_LEFT))
	box.add_child(help)
	_show_overlay(box, "pause")
	resume.grab_focus.call_deferred()


func _on_finished(won: bool, stars: int, text: String) -> void:
	if won and level_count() > 0:
		Save.set_stars(_level, stars)
	Sfx.play("win" if won else "lose")
	Sfx.pattern("win" if won else "lose")
	var info: Dictionary = _game.call("result_info") if _game != null and _game.has_method("result_info") else {}
	var box: VBoxContainer = Ui.vbox(Ui.S2)
	var head: String = str(info.get("head", Str.WIN_HEAD if won else Str.LOSE_HEAD))
	box.add_child(Ui.label(head, Ui.FONT_BIG, Ui.GOLD if won else Ui.BAD))
	var row: StarRow
	if won:
		row = Ui.stars(0, 96.0)
		row.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		row.accessibility_name = Str.A11Y_STARS % stars
		box.add_child(row)
	var rows: Array = info.get("rows", [])
	if rows.is_empty() and text != "":
		box.add_child(Ui.label(text, Ui.FONT, Ui.TEXT))
	var reasons: Array[Control] = []
	for r: Array in rows:
		var line: Control = _criterion(str(r[0]), bool(r[1]))
		line.set_meta("ok", bool(r[1]))
		reasons.append(line)
		box.add_child(line)
	var gold: int = int(info.get("gold", 0))
	var gold_label: Label
	if gold > 0:
		gold_label = Ui.label(Str.GOLD_EARNED % gold, Ui.FONT, Ui.GOLD)
		box.add_child(gold_label)
	var extras: PackedStringArray = info.get("extras", PackedStringArray())
	if not extras.is_empty():
		box.add_child(Ui.label("\n".join(extras), Ui.FONT_SMALL, Ui.GOLD))
	var goal: String = next_goal(info) if won else str(info.get("close", ""))
	if goal != "":
		box.add_child(Ui.label(goal, Ui.FONT_SMALL, Ui.TEXT))
	var tip: String = str(info.get("tip", ""))
	if not won and not lose_help(box) and tip != "":
		var tip_panel: PanelContainer = Ui.panel(Ui.SURFACE_HI, Ui.RADIUS_SMALL)
		tip_panel.add_child(Ui.label(tip, Ui.FONT_SMALL, Ui.TEXT, HORIZONTAL_ALIGNMENT_LEFT))
		box.add_child(tip_panel)
	box.add_child(Ui.spacer())
	var has_next: bool = won and level_count() > 0 and _level + 1 < level_count()
	var focus: Button
	if has_next:
		focus = Ui.button(Str.NEXT, func() -> void: start_game(_level + 1))
		box.add_child(focus)
	var again: Button = Ui.button(Str.RETRY, func() -> void: start_game(_level))
	if has_next or won:
		Ui.style_secondary(again)
	var menu: Button = Ui.button_secondary(Str.MENU, func() -> void:
		_close_overlay()
		_leave_game())
	box.add_child(button_row([again, menu]))
	_show_overlay(box, "results", true, won)
	if won:
		_count_up(row, reasons, gold_label, gold)
	(focus if focus != null else again).grab_focus.call_deferred()


## Lands each star with its reason, then counts up the Gold. A tap on the field ends it at once,
## and the buttons work all along.
func _count_up(row: StarRow, reasons: Array[Control], gold_label: Label, gold: int) -> void:
	if Ui.reduce_motion():
		for line: Control in reasons:
			row.filled += int(line.get_meta("ok"))
		return
	var tw: Tween = row.create_tween()
	tw.tween_interval(STAR_START)
	for line: Control in reasons:
		line.modulate.a = 0.25
		tw.tween_callback(func() -> void:
			line.modulate.a = 1.0
			if line.get_meta("ok"):
				row.filled += 1
				Sfx.play("coin"))
		tw.tween_interval(STAR_GAP)
	if gold_label != null:
		gold_label.text = Str.GOLD_EARNED % 0
		tw.tween_method(func(n: int) -> void: gold_label.text = Str.GOLD_EARNED % n, 0, gold, GOLD_COUNT)
	_overlay.gui_input.connect(func(e: InputEvent) -> void:
		if e is InputEventMouseButton and e.pressed and tw.is_valid():
			tw.custom_step(STAR_START + STAR_GAP * 4.0 + GOLD_COUNT))


func _criterion(text: String, ok: bool) -> HBoxContainer:
	var h: HBoxContainer = Ui.hbox(Ui.S2)
	var ic: Icon = Icon.new()
	ic.kind = "check" if ok else "cross"
	ic.colour = Ui.GOOD if ok else Ui.MUTED
	ic.fill = 0.8
	ic.custom_minimum_size = Vector2(52, 52)
	h.add_child(ic)
	var l: Label = Ui.label(text, Ui.FONT, Ui.TEXT if ok else Ui.MUTED, HORIZONTAL_ALIGNMENT_LEFT)
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	h.add_child(l)
	h.accessibility_name = "%s: %s" % [text, Str.ON if ok else Str.OFF]
	return h


func _ask_quit() -> void:
	var box: VBoxContainer = Ui.vbox(Ui.S3)
	box.add_child(Ui.label(Str.QUIT_HEAD, Ui.FONT_BIG))
	var stay: Button = Ui.button(Str.KEEP_PLAYING, _close_overlay)
	box.add_child(stay)
	box.add_child(Ui.button_secondary(Str.QUIT, func() -> void: get_tree().quit()))
	_show_overlay(box, "quit")
	stay.grab_focus.call_deferred()


# --- Overlays ---


## Centred card, or with side true a full-height sheet over a light shade, so the field stays
## visible behind a result. The sheet sits on the right, or on the left to show what fell there.
func _show_overlay(content: Control, kind: String, side: bool = false, left: bool = false) -> Control:
	_close_overlay()
	var shade: ColorRect = ColorRect.new()
	shade.color = Ui.SHADE_LIGHT if side else Ui.SHADE
	shade.set_anchors_preset(Control.PRESET_FULL_RECT)
	shade.set_meta("kind", kind)
	var panel: PanelContainer = Ui.panel()
	panel.add_child(Ui.margin(content))
	var motion: bool = not Ui.reduce_motion()
	if side:
		panel.set_anchors_preset(Control.PRESET_LEFT_WIDE if left else Control.PRESET_RIGHT_WIDE)
		var at: float = float(Ui.PAD) if left else float(-SHEET_W - Ui.PAD)
		panel.offset_left = at
		panel.offset_top = Ui.PAD
		panel.offset_bottom = -Ui.PAD
		panel.offset_right = at + SHEET_W
		shade.add_child(panel)
		if motion:
			var away: float = float(-SHEET_W) if left else 0.0
			var tw: Tween = create_tween().set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
			tw.tween_property(panel, "offset_left", at, Ui.NORMAL).from(away)
			tw.parallel().tween_property(panel, "offset_right", at + SHEET_W, Ui.NORMAL).from(away + SHEET_W)
	else:
		var center: CenterContainer = CenterContainer.new()
		center.set_anchors_preset(Control.PRESET_FULL_RECT)
		panel.custom_minimum_size = Vector2(SHEET_W, 0)
		center.add_child(panel)
		shade.add_child(center)
		if motion:
			panel.scale = Vector2(0.92, 0.92)
			panel.modulate.a = 0.0
			panel.resized.connect(func() -> void: panel.pivot_offset = panel.size * 0.5, CONNECT_ONE_SHOT)
			var tw: Tween = create_tween().set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
			tw.tween_property(panel, "scale", Vector2.ONE, Ui.FAST)
			tw.parallel().tween_property(panel, "modulate:a", 1.0, Ui.FAST)
	add_child(shade)
	_overlay = shade
	return shade


func _close_overlay() -> void:
	if _overlay != null:
		_overlay.queue_free()
		_overlay = null
	if _game != null:
		_game.process_mode = Node.PROCESS_MODE_INHERIT


func _set_screen(name: String, pad: int = Ui.PAD) -> void:
	_close_overlay()
	_screen = name
	Music.play("battle" if name == "game" else "calm")
	_game = null
	_art.visible = name != "levels"
	_set_margins(pad)
	Ui.clear(_root)


func _fade_in(c: Control) -> void:
	if Ui.reduce_motion():
		return
	c.modulate.a = 0.0
	create_tween().tween_property(c, "modulate:a", 1.0, Ui.NORMAL)


func _top_bar(title: String, on_back: Callable) -> HBoxContainer:
	var bar: HBoxContainer = Ui.hbox()
	var back: Button = Ui.icon_button("back", Str.A11Y_BACK, on_back)
	back.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	bar.add_child(back)
	var l: Label = Ui.label(title, Ui.FONT_BIG, Ui.TEXT)
	l.add_theme_constant_override("outline_size", 12)
	l.add_theme_color_override("font_outline_color", Color(Ui.BG, 0.7))
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	l.autowrap_mode = TextServer.AUTOWRAP_OFF
	bar.add_child(l)
	var pad: Control = Control.new()
	pad.custom_minimum_size = Vector2(Ui.ICON_BUTTON, 0)
	bar.add_child(pad)
	return bar


func _toggle(text: String, key: String) -> Button:
	var b: Button = Button.new()
	b.custom_minimum_size = Vector2(0, Ui.BUTTON_H)
	Ui.style_secondary(b)
	var row: HBoxContainer = Ui.hbox()
	row.set_anchors_preset(Control.PRESET_FULL_RECT)
	row.offset_left = Ui.PAD
	row.offset_right = -Ui.PAD
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var l: Label = Ui.label(text, Ui.FONT, Ui.TEXT, HORIZONTAL_ALIGNMENT_LEFT)
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(l)
	var sw: Switch = Switch.new()
	row.add_child(sw)
	b.add_child(row)
	var refresh: Callable = func() -> void:
		var on: bool = bool(Save.get_value(key, false))
		sw.on = on
		b.accessibility_name = "%s, %s" % [text, Str.ON if on else Str.OFF]
	refresh.call()
	b.pressed.connect(func() -> void:
		Save.set_value(key, not bool(Save.get_value(key, false)))
		refresh.call()
		if key == "music":
			Music.refresh()
		Sfx.play("tap")
		Sfx.touch("tick"))
	return b
