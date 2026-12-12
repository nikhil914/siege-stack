class_name BattleView
extends Control
## One battle screen: HUD, the field and the build buttons. Runs the turns; the rules live in SiegeGame.

signal finished(won: bool, stars: int, text: String)

enum Mode { AIM, PLACE, BUSY }

const RIVAL_DELAY: float = 0.5
const ROW_H: int = 112
const HUD_FONT: int = 34

var balance: SiegeBalance
var game: SiegeGame
var canvas: BattleCanvas
var mode: Mode = Mode.AIM
var place_kind: int = -1

var _rival: SiegeAI
var _timer: Timer
var _done: bool = false
var _you_label: Label
var _rival_label: Label
var _turn_label: Label
var _wind_label: Label
var _wind_gauge: Control
var _hint: Label
var _kind_buttons: Array[Button] = []
var _kind_ids: PackedInt32Array = PackedInt32Array()
var _place_button: Button
var _cancel_button: Button


func setup(bal: SiegeBalance, level_index: int) -> void:
	balance = bal
	game = SiegeGame.new(bal, bal.levels[level_index])
	game.start()
	_rival = SiegeAI.new(game)
	_build_ui()
	_set_mode(Mode.AIM)


func _build_ui() -> void:
	_timer = Timer.new()
	_timer.one_shot = true
	_timer.timeout.connect(_rival_turn)
	add_child(_timer)
	var root: VBoxContainer = Ui.vbox(12)
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(root)

	var hud: PanelContainer = Ui.panel()
	var hud_row: HBoxContainer = Ui.hbox()
	_you_label = _hud_label(HORIZONTAL_ALIGNMENT_LEFT, Ui.TEXT)
	_turn_label = _hud_label(HORIZONTAL_ALIGNMENT_CENTER, Ui.GOOD)
	_rival_label = _hud_label(HORIZONTAL_ALIGNMENT_RIGHT, Ui.TEXT)
	var wind_box: HBoxContainer = Ui.hbox(8)
	_wind_gauge = Control.new()
	_wind_gauge.custom_minimum_size = Vector2(150, 44)
	_wind_gauge.draw.connect(_draw_wind)
	_wind_label = Ui.label("", HUD_FONT, Ui.MUTED)
	_wind_label.autowrap_mode = TextServer.AUTOWRAP_OFF
	_wind_label.custom_minimum_size = Vector2(170, 0)
	wind_box.add_child(_wind_gauge)
	wind_box.add_child(_wind_label)
	hud_row.add_child(_you_label)
	hud_row.add_child(_turn_label)
	hud_row.add_child(wind_box)
	hud_row.add_child(_rival_label)
	hud.add_child(hud_row)
	root.add_child(hud)

	canvas = BattleCanvas.new()
	canvas.game = game
	canvas.size_flags_vertical = Control.SIZE_EXPAND_FILL
	canvas.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	canvas.fired.connect(_on_canvas_fired)
	canvas.ghost_moved.connect(_on_ghost_moved)
	root.add_child(canvas)

	var bottom: HBoxContainer = Ui.hbox(12)
	for k: int in game.kinds(SiegeGame.PLAYER):
		var def: BlockDef = balance.blocks[k]
		var kind: int = k
		var b: Button = Button.new()
		b.text = "%s\nweight %s" % [def.title, _num(def.weight)]
		b.custom_minimum_size = Vector2(210, ROW_H)
		b.add_theme_font_size_override("font_size", 30)
		b.pressed.connect(func() -> void:
			Sfx.play("tap")
			select_kind(kind))
		bottom.add_child(b)
		_kind_buttons.append(b)
		_kind_ids.append(k)
	_hint = Ui.label("", 30, Ui.MUTED)
	_hint.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	bottom.add_child(_hint)
	_cancel_button = Ui.button("Cancel", cancel_place, 220)
	_cancel_button.custom_minimum_size.y = ROW_H
	_place_button = Ui.button("Place", confirm_place, 220)
	_place_button.custom_minimum_size.y = ROW_H
	bottom.add_child(_cancel_button)
	bottom.add_child(_place_button)
	root.add_child(bottom)


func _hud_label(align: HorizontalAlignment, col: Color) -> Label:
	var l: Label = Ui.label("", HUD_FONT, col, align)
	l.autowrap_mode = TextServer.AUTOWRAP_OFF
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	return l


# --- Player actions ---


## Starts placing a block of this kind. Ignored outside the player's free turn.
func select_kind(kind: int) -> void:
	if mode == Mode.BUSY or not _player_free() or not _can_build(kind):
		return
	place_kind = kind
	canvas.begin_place(kind)
	_set_mode(Mode.PLACE)


func cancel_place() -> void:
	if mode != Mode.PLACE:
		return
	_set_mode(Mode.AIM)


## Builds the selected block where the ghost is. Returns false when the spot is not allowed.
func confirm_place() -> bool:
	if mode != Mode.PLACE or not _player_free():
		return false
	var o: SiegeGame.Outcome = game.build(place_kind, canvas.ghost_x)
	if not o.built:
		Sfx.play("bad")
		return false
	Sfx.play("good")
	_set_mode(Mode.BUSY)
	_after_build(SiegeGame.PLAYER)
	return true


## Fires the player's cannon. Returns false when it is not the player's free turn.
func fire(angle: float, power: float) -> bool:
	if mode != Mode.AIM or not _player_free():
		return false
	canvas.aim_angle = clampf(angle, balance.min_angle, balance.max_angle)
	canvas.aim_power = clampf(power, 0.0, 1.0)
	play_shot(game.plan_shot(SiegeGame.PLAYER, canvas.aim_angle, canvas.aim_power))
	return true


func _on_canvas_fired(angle: float, power: float) -> void:
	fire(angle, power)


func _on_ghost_moved(ok: bool) -> void:
	_place_button.disabled = not ok


func _player_free() -> bool:
	return not _done and game.state == SiegeGame.State.PLAYING and game.turn == SiegeGame.PLAYER


func _can_build(kind: int) -> bool:
	var t: SiegeTower = game.towers[SiegeGame.PLAYER]
	return game.kinds(SiegeGame.PLAYER).has(kind) and t.has_crown() and t.block_count() < balance.max_blocks


# --- Turn flow ---


## Flies a planned shot, applies it and moves on to the next turn.
func play_shot(s: SiegeShot) -> void:
	_set_mode(Mode.BUSY)
	Sfx.play("tap")
	canvas.fly(s, _land.bind(s))


func _land(s: SiegeShot) -> void:
	var hit_rect: Rect2 = Rect2()
	var hit_colour: Color = Color.WHITE
	if s.hit == SiegeShot.Hit.BLOCK:
		var target: SiegeTower = game.towers[game.other(s.shooter)]
		if s.index >= 0 and s.index < target.blocks.size():
			hit_rect = target.block_rect(s.index)
			hit_colour = target.blocks[s.index].def.colour
	var o: SiegeGame.Outcome = game.resolve_shot(s)
	if o.damage > 0.0:
		Sfx.play("good" if s.shooter == SiegeGame.PLAYER else "bad")
		Sfx.buzz()
	_refresh()
	canvas.impact(s, o, hit_rect, hit_colour, _next_turn)


func _after_build(side: int) -> void:
	_refresh()
	canvas.drop(side, _next_turn)


func _next_turn() -> void:
	_refresh()
	if _check_end():
		return
	if game.turn == SiegeGame.RIVAL:
		_set_mode(Mode.BUSY)
		_timer.start(RIVAL_DELAY)
	else:
		_set_mode(Mode.AIM)


func _rival_turn() -> void:
	if game.state != SiegeGame.State.PLAYING or game.turn != SiegeGame.RIVAL:
		return
	var d: Dictionary = _rival.decide()
	if str(d.get("action", "")) == "build":
		var o: SiegeGame.Outcome = game.build(int(d.get("kind", 0)), float(d.get("x", 0.0)))
		if o.built:
			Sfx.play("tap")
			_after_build(SiegeGame.RIVAL)
			return
	var angle: float = clampf(float(d.get("angle", 45.0)), balance.min_angle, balance.max_angle)
	var power: float = clampf(float(d.get("power", 0.6)), 0.0, 1.0)
	canvas.rival_angle = angle
	play_shot(game.plan_shot(SiegeGame.RIVAL, angle, power))


func _check_end() -> bool:
	if game.state == SiegeGame.State.PLAYING:
		return false
	_set_mode(Mode.BUSY)
	if not _done:
		_done = true
		finished.emit(game.state == SiegeGame.State.WON, game.stars(), game.result_text())
	return true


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
	if placing:
		_place_button.disabled = not canvas.ghost_ok()
	_refresh()


func _refresh() -> void:
	if game == null or _you_label == null:
		return
	var you: SiegeTower = game.towers[SiegeGame.PLAYER]
	var them: SiegeTower = game.towers[SiegeGame.RIVAL]
	_you_label.text = "You: weight %s   hit %s" % [_num(you.weight()), _num(game.shot_damage(SiegeGame.PLAYER))]
	_rival_label.text = "Rival: weight %s" % _num(them.weight())
	var mine: bool = game.turn == SiegeGame.PLAYER and game.state == SiegeGame.State.PLAYING
	_turn_label.text = "Your turn" if mine else ("Rival's turn" if game.state == SiegeGame.State.PLAYING else "")
	_turn_label.add_theme_color_override("font_color", Ui.GOOD if mine else Ui.BAD)
	_wind_label.text = "Calm" if absf(game.wind) < 0.05 else "Wind %s" % _num(absf(game.wind))
	_wind_gauge.queue_redraw()
	for i: int in _kind_buttons.size():
		var k: int = _kind_ids[i]
		var b: Button = _kind_buttons[i]
		b.disabled = mode == Mode.BUSY or not mine or not _can_build(k)
		_style_kind(b, balance.blocks[k].colour, mode == Mode.PLACE and place_kind == k)
	match mode:
		Mode.AIM:
			_hint.text = "Drag back to aim, let go to fire.\nOr pick a block to build."
		Mode.PLACE:
			_hint.text = "Drag to slide the block, then Place."
		_:
			_hint.text = ""


func _style_kind(b: Button, col: Color, selected: bool) -> void:
	var text_col: Color = Ui.BG if col.get_luminance() > 0.45 else Ui.TEXT
	for st: String in ["normal", "hover", "pressed", "disabled", "focus"]:
		var sb: StyleBoxFlat = Ui.box(col, 20)
		sb.content_margin_top = 8
		sb.content_margin_bottom = 8
		match st:
			"hover":
				sb.bg_color = col.lightened(0.1)
			"pressed":
				sb.bg_color = col.darkened(0.2)
			"disabled":
				sb.bg_color = col.darkened(0.55)
			"focus":
				sb.bg_color = Color(0, 0, 0, 0)
		if selected and st != "focus":
			sb.border_color = Ui.TEXT
			sb.set_border_width_all(6)
		b.add_theme_stylebox_override(st, sb)
	for key: String in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color"]:
		b.add_theme_color_override(key, text_col)
	b.add_theme_color_override("font_disabled_color", Ui.MUTED.darkened(0.2))


func _draw_wind() -> void:
	var g: Control = _wind_gauge
	var mid: Vector2 = g.size * 0.5
	var col: Color = Ui.MUTED
	g.draw_line(Vector2(6.0, g.size.y - 4.0), Vector2(g.size.x - 6.0, g.size.y - 4.0), Ui.PANEL_HI, 3.0)
	if game == null:
		return
	var w: float = clampf(game.wind / 2.5, -1.0, 1.0)
	if absf(w) < 0.03:
		g.draw_circle(mid, 7.0, col)
		return
	var reach: float = (g.size.x * 0.5 - 10.0) * maxf(absf(w), 0.25)
	var dir: float = signf(w)
	var tail: Vector2 = mid - Vector2(dir * reach, 0.0)
	var tip: Vector2 = mid + Vector2(dir * reach, 0.0)
	col = Ui.TEXT
	g.draw_line(tail, tip, col, 5.0)
	g.draw_colored_polygon(PackedVector2Array([
		tip + Vector2(dir * 6.0, 0.0), tip + Vector2(-dir * 12.0, -11.0), tip + Vector2(-dir * 12.0, 11.0)]), col)


func _num(v: float) -> String:
	return str(int(round(v))) if is_equal_approx(v, round(v)) else "%.1f" % v
