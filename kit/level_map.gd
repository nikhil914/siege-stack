class_name LevelMap
extends Control
## Level select drawn as a road across the hills, one chapter to a page. Won levels are filled,
## the next one pulses, locked ones show a lock and say what opens them. Arrows or a swipe turn
## the page; each chapter has its own sky.

signal picked(level: int)

const NODE: int = 140
const LABEL_W: int = 300
## Levels per row before the road turns back.
const ROW: int = 5
const NAV_H: int = 120
const SWIPE: float = 140.0

var names: PackedStringArray = PackedStringArray()
var chapters: PackedStringArray = PackedStringArray()
var per_chapter: int = 10
var current: int = 0
## Chapter on show.
var page: int = 0

var _nodes: Array[Control] = []
var _buttons: Array[Button] = []
var _note: Label
var _nav: HBoxContainer
var _prev: Button
var _next: Button
var _chapter_title: Label
var _chapter_stars: Label
var _t: float = 0.0
var _drag_from: float = -1.0


## level_names covers every level. With no chapter names all levels share one page.
func setup(level_names: PackedStringArray, next_level: int, chapter_names: PackedStringArray = PackedStringArray(), levels_per_chapter: int = 10) -> void:
	names = level_names
	current = next_level
	chapters = chapter_names
	per_chapter = maxi(levels_per_chapter, 1) if not chapters.is_empty() else maxi(names.size(), 1)
	clip_contents = true
	_note = Ui.label("", Ui.FONT_SMALL, Ui.TEXT)
	_note.add_theme_constant_override("outline_size", 8)
	_note.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.6))
	_note.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_note.accessibility_live = DisplayServer.LIVE_POLITE
	add_child(_note)
	if chapter_count() > 1:
		_build_nav()
	resized.connect(_layout)
	show_chapter(chapter_of(current))


func _ready() -> void:
	_layout()


func chapter_count() -> int:
	return maxi(1, ceili(float(names.size()) / float(per_chapter)))


func chapter_of(level: int) -> int:
	return clampi(level / per_chapter, 0, chapter_count() - 1)


## First and one-past-last level on a chapter's page.
func chapter_range(chapter: int) -> Vector2i:
	var from: int = chapter * per_chapter
	return Vector2i(mini(from, names.size()), mini(from + per_chapter, names.size()))


func chapter_stars(chapter: int) -> int:
	var r: Vector2i = chapter_range(chapter)
	var total: int = 0
	for i: int in range(r.x, r.y):
		total += Save.stars(i)
	return total


## Level index of each button on the page, in road order.
func page_levels() -> PackedInt32Array:
	var r: Vector2i = chapter_range(page)
	return PackedInt32Array(range(r.x, r.y))


func show_chapter(chapter: int) -> void:
	page = clampi(chapter, 0, chapter_count() - 1)
	for n: Control in _nodes:
		n.queue_free()
	_nodes.clear()
	_buttons.clear()
	for i: int in page_levels():
		_nodes.append(_make_node(i))
	_note.text = ""
	if _nav != null:
		_prev.disabled = page == 0
		_next.disabled = page >= chapter_count() - 1
		var r: Vector2i = chapter_range(page)
		_chapter_title.text = Str.CHAPTER_N % [page + 1, chapters[page] if page < chapters.size() else ""]
		_chapter_stars.text = Str.CHAPTER_STARS % [chapter_stars(page), (r.y - r.x) * 3]
		_nav.accessibility_name = Str.A11Y_CHAPTER % [page + 1, chapters[page] if page < chapters.size() else "", chapter_stars(page), (r.y - r.x) * 3]
		if r.x > 0 and not Save.is_unlocked(r.x):
			_note.text = Str.CHAPTER_LOCKED % names[r.x - 1]
	if is_inside_tree():
		_layout()


func turn_page(step: int) -> void:
	var to: int = clampi(page + step, 0, chapter_count() - 1)
	if to == page:
		return
	Sfx.play("tap")
	Sfx.buzz(Sfx.TICK_MS)
	show_chapter(to)
	focus_current()


func focus_current() -> void:
	var levels: PackedInt32Array = page_levels()
	var at: int = levels.find(current)
	if at >= 0 and at < _buttons.size():
		_buttons[at].grab_focus()
	elif not _buttons.is_empty():
		_buttons[0].grab_focus()


func _build_nav() -> void:
	_nav = Ui.hbox(Ui.S3)
	_nav.alignment = BoxContainer.ALIGNMENT_CENTER
	_prev = Ui.icon_button("back", Str.A11Y_PREV_CHAPTER, turn_page.bind(-1), NAV_H)
	_nav.add_child(_prev)
	var words: VBoxContainer = Ui.vbox(0)
	words.custom_minimum_size = Vector2(620, 0)
	words.alignment = BoxContainer.ALIGNMENT_CENTER
	words.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_chapter_title = Ui.label("", Ui.FONT, Ui.TEXT)
	_chapter_stars = Ui.label("", Ui.FONT_SMALL, Ui.GOLD)
	for l: Label in [_chapter_title, _chapter_stars]:
		l.autowrap_mode = TextServer.AUTOWRAP_OFF
		l.add_theme_constant_override("outline_size", 8)
		l.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.6))
		l.mouse_filter = Control.MOUSE_FILTER_IGNORE
		words.add_child(l)
	_nav.add_child(words)
	_next = Ui.icon_button("next", Str.A11Y_NEXT_CHAPTER, turn_page.bind(1), NAV_H)
	_nav.add_child(_next)
	add_child(_nav)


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
		b.add_theme_font_size_override("font_size", Ui.FONT_BIG if i < 99 else Ui.FONT_TITLE)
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
	var at: int = page_levels().find(i)
	if at < 0 or Ui.reduce_motion():
		return
	var b: Button = _buttons[at]
	var tw: Tween = create_tween()
	var x: float = b.position.x
	for k: int in 4:
		tw.tween_property(b, "position:x", x + (10.0 if k % 2 == 0 else -10.0), 0.04)
	tw.tween_property(b, "position:x", x, 0.04)


## A horizontal swipe turns the page.
func _gui_input(event: InputEvent) -> void:
	if _nav == null:
		return
	if event is InputEventScreenTouch or event is InputEventMouseButton:
		var pressed: bool = event.pressed
		var x: float = (event as InputEventScreenTouch).position.x if event is InputEventScreenTouch else (event as InputEventMouseButton).position.x
		if pressed:
			_drag_from = x
		elif _drag_from >= 0.0:
			var dx: float = x - _drag_from
			_drag_from = -1.0
			if absf(dx) >= SWIPE:
				turn_page(-1 if dx > 0.0 else 1)


## Centre of each node on the page, in road order: left to right along the top row, then back
## right to left along the lower row. A page of up to six levels uses one wavy row.
func node_points() -> PackedVector2Array:
	var pts: PackedVector2Array = PackedVector2Array()
	var n: int = page_levels().size()
	var left: float = NODE * 1.4
	var right: float = size.x - NODE * 1.4
	if n <= 6:
		for i: int in n:
			var f: float = float(i) / float(maxi(n - 1, 1))
			var y: float = size.y * (0.48 + (0.12 if i % 2 == 0 else -0.08))
			pts.append(Vector2(lerpf(left, right, f), y))
		return pts
	for i: int in n:
		var row: int = i / ROW
		var col: int = i % ROW
		if row % 2 == 1:
			col = ROW - 1 - col
		var f: float = float(col) / float(ROW - 1)
		var y: float = size.y * (0.37 if row == 0 else 0.65) + (14.0 if col % 2 == 0 else -14.0)
		pts.append(Vector2(lerpf(left, right, f), y))
	return pts


func _ground_y() -> float:
	return size.y * 0.86


func _layout() -> void:
	var pts: PackedVector2Array = node_points()
	for i: int in mini(_nodes.size(), pts.size()):
		var box: Control = _nodes[i]
		box.size = box.get_combined_minimum_size()
		box.position = pts[i] - Vector2(box.size.x * 0.5, NODE * 0.5)
	_note.size = Vector2(size.x, 60)
	if _nav != null:
		_nav.size = Vector2(size.x, NAV_H)
		_nav.position = Vector2(0, size.y - NAV_H - Ui.S3)
		_note.position = Vector2(0, size.y * 0.37 - NODE * 0.5 - 90)
	else:
		_note.position = Vector2(0, size.y - 80)
	queue_redraw()


func _process(delta: float) -> void:
	_t += delta
	if not Ui.reduce_motion():
		queue_redraw()


func _draw() -> void:
	var pal: int = Backdrop.TITLE if _nav == null else Backdrop.for_chapter(page)
	Backdrop.draw(self, Rect2(Vector2.ZERO, size), _ground_y(), Backdrop.palette(pal), float(page))
	var pts: PackedVector2Array = node_points()
	var levels: PackedInt32Array = page_levels()
	for i: int in range(pts.size() - 1):
		var a: Vector2 = pts[i]
		var b: Vector2 = pts[i + 1]
		var done: bool = Save.stars(levels[i]) > 0
		var col: Color = Ui.GOLD if done else Color(1, 1, 1, 0.45)
		var bend: Vector2 = (b - a).orthogonal().normalized()
		if bend.y > 0.0:
			bend = -bend
		var steps: int = int(a.distance_to(b) / 34.0)
		for s: int in range(1, steps):
			var p: Vector2 = a.lerp(b, float(s) / float(steps))
			p += bend * sin(float(s) / float(steps) * PI) * 40.0
			draw_circle(p, 9.0 if done else 6.0, col)
	var at: int = levels.find(current)
	if at >= 0 and at < pts.size():
		var k: float = 0.5 if Ui.reduce_motion() else 0.5 + 0.5 * sin(_t * 3.0)
		var ring: Color = Ui.GOLD
		ring.a = 0.25 + 0.5 * (1.0 - k)
		draw_arc(pts[at], NODE * (0.62 + 0.12 * k), 0.0, TAU, 48, ring, 8.0, true)
