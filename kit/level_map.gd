class_name LevelMap
extends Control
## Level select drawn as a road across the hills. Won levels are filled, the next one pulses,
## locked ones show a lock and say what opens them.

signal picked(level: int)

const NODE: int = 140
const LABEL_W: int = 300

var names: PackedStringArray = PackedStringArray()
var current: int = 0

var _nodes: Array[Control] = []
var _buttons: Array[Button] = []
var _note: Label
var _t: float = 0.0


func setup(level_names: PackedStringArray, next_level: int) -> void:
	names = level_names
	current = next_level
	clip_contents = true
	for i: int in names.size():
		_nodes.append(_make_node(i))
	_note = Ui.label("", Ui.FONT_SMALL, Ui.TEXT)
	_note.add_theme_constant_override("outline_size", 8)
	_note.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.6))
	_note.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	_note.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_note)
	resized.connect(_layout)


func _ready() -> void:
	_layout()


func focus_current() -> void:
	if current >= 0 and current < _buttons.size():
		_buttons[current].grab_focus()


func _make_node(i: int) -> Control:
	var open: bool = Save.is_unlocked(i)
	var won: int = Save.stars(i)
	var box: VBoxContainer = Ui.vbox(Ui.S1)
	box.custom_minimum_size = Vector2(LABEL_W, 0)
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var b: Button = Button.new()
	b.custom_minimum_size = Vector2(NODE, NODE)
	b.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	var fill: Color = Ui.PRIMARY if open else Ui.SURFACE_HI
	for st: String in ["normal", "hover", "pressed", "disabled", "focus"]:
		var sb: StyleBoxFlat = Ui.button_box(fill, st, NODE / 2)
		if st != "focus":
			sb.border_color = Ui.TEXT if i == current else fill.darkened(0.35)
			sb.set_border_width_all(6 if i == current else 4)
		b.add_theme_stylebox_override(st, sb)
	if open:
		b.text = str(i + 1)
		b.add_theme_font_size_override("font_size", Ui.FONT_BIG)
	else:
		var ic: Icon = Icon.new()
		ic.kind = "lock"
		ic.colour = Ui.MUTED
		ic.set_anchors_preset(Control.PRESET_FULL_RECT)
		ic.mouse_filter = Control.MOUSE_FILTER_IGNORE
		b.add_child(ic)
	var state: String = Str.A11Y_STARS % won if open else Str.LOCKED % names[maxi(i - 1, 0)]
	b.accessibility_name = Str.A11Y_LEVEL % [i + 1, names[i], state]
	b.pressed.connect(_on_press.bind(i))
	box.add_child(b)
	var name_label: Label = Ui.label(names[i], Ui.FONT_SMALL, Ui.TEXT if open else Ui.MUTED)
	name_label.add_theme_constant_override("outline_size", 8)
	name_label.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.55))
	name_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.add_child(name_label)
	if open:
		var row: StarRow = Ui.stars(won, 38.0)
		row.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		row.empty_colour = Ui.TEXT.darkened(0.3)
		row.mouse_filter = Control.MOUSE_FILTER_IGNORE
		box.add_child(row)
	add_child(box)
	_buttons.append(b)
	return box


func _on_press(i: int) -> void:
	if Save.is_unlocked(i):
		Sfx.play("tap")
		Sfx.buzz(Sfx.TICK_MS)
		picked.emit(i)
		return
	Sfx.play("invalid")
	Sfx.pattern("invalid")
	_note.text = Str.LOCKED % names[maxi(i - 1, 0)]
	var b: Button = _buttons[i]
	if not Ui.reduce_motion():
		var tw: Tween = create_tween()
		var x: float = b.position.x
		for k: int in 4:
			tw.tween_property(b, "position:x", x + (10.0 if k % 2 == 0 else -10.0), 0.04)
		tw.tween_property(b, "position:x", x, 0.04)


## Centre of each node, along a gentle wave from left to right above the ground.
func node_points() -> PackedVector2Array:
	var pts: PackedVector2Array = PackedVector2Array()
	var n: int = names.size()
	var left: float = NODE * 1.2
	var right: float = size.x - NODE * 1.2
	for i: int in n:
		var f: float = float(i) / float(maxi(n - 1, 1))
		var y: float = size.y * (0.48 + (0.12 if i % 2 == 0 else -0.08))
		pts.append(Vector2(lerpf(left, right, f), y))
	return pts


func _ground_y() -> float:
	return size.y * 0.86


func _layout() -> void:
	if _nodes.is_empty():
		return
	var pts: PackedVector2Array = node_points()
	for i: int in _nodes.size():
		var box: Control = _nodes[i]
		box.size = box.get_combined_minimum_size()
		box.position = pts[i] - Vector2(box.size.x * 0.5, NODE * 0.5)
	_note.size = Vector2(size.x, 60)
	_note.position = Vector2(0, size.y - 80)
	queue_redraw()


func _process(delta: float) -> void:
	_t += delta
	if not Ui.reduce_motion():
		queue_redraw()


func _draw() -> void:
	Backdrop.draw(self, Rect2(Vector2.ZERO, size), _ground_y(), Backdrop.palette(Backdrop.TITLE))
	var pts: PackedVector2Array = node_points()
	for i: int in range(pts.size() - 1):
		var a: Vector2 = pts[i]
		var b: Vector2 = pts[i + 1]
		var done: bool = Save.stars(i) > 0
		var col: Color = Ui.GOLD if done else Color(1, 1, 1, 0.45)
		var steps: int = int(a.distance_to(b) / 34.0)
		for s: int in range(1, steps):
			var p: Vector2 = a.lerp(b, float(s) / float(steps))
			p.y -= sin(float(s) / float(steps) * PI) * 40.0
			draw_circle(p, 9.0 if done else 6.0, col)
	if current >= 0 and current < pts.size():
		var k: float = 0.5 if Ui.reduce_motion() else 0.5 + 0.5 * sin(_t * 3.0)
		var ring: Color = Ui.GOLD
		ring.a = 0.25 + 0.5 * (1.0 - k)
		draw_arc(pts[current], NODE * (0.62 + 0.12 * k), 0.0, TAU, 48, ring, 8.0, true)
