class_name Ui
extends RefCounted
## Design tokens and widget helpers shared by every screen.
## Sizes are in the 1920x1080 design space, where 1 dp on a phone is about 2.7 px.

# Colour roles.
const BG: Color = Color("#141823")
const SURFACE: Color = Color("#20263a")
const SURFACE_HI: Color = Color("#2d3550")
const LINE: Color = Color("#3c4666")
const PRIMARY: Color = Color("#e27b45")
const ON_PRIMARY: Color = Color("#141823")
const TEXT: Color = Color("#f3f2f0")
const MUTED: Color = Color("#a9afc2")
const GOOD: Color = Color("#6fd48a")
const BAD: Color = Color("#f2665e")
const GOLD: Color = Color("#ffcc4d")
const PLAYER: Color = Color("#4fa3e6")
const RIVAL: Color = Color("#e2564c")
const SHADE: Color = Color(0.03, 0.04, 0.07, 0.62)
const SHADE_LIGHT: Color = Color(0.03, 0.04, 0.07, 0.35)

# Older names kept for callers that still use them.
const PANEL: Color = SURFACE
const PANEL_HI: Color = SURFACE_HI

# Spacing scale: 4, 8, 12, 16, 24 dp.
const S1: int = 8
const S2: int = 16
const S3: int = 24
const S4: int = 32
const S5: int = 48
const GAP: int = S3
const PAD: int = 40

# Type scale.
const FONT_SMALL: int = 32
const FONT: int = 42
const FONT_TITLE: int = 56
const FONT_BIG: int = 72
const FONT_HUGE: int = 132

# Shape.
const RADIUS: int = 28
const RADIUS_SMALL: int = 18
const BUTTON_H: int = 132
const ICON_BUTTON: int = 120
## Height of a raised button's lower lip, and how far its face sinks when pressed.
const LIP: int = 10
const PRESS: int = 6

# Motion.
const FAST: float = 0.15
const NORMAL: float = 0.25


static func theme_font() -> Font:
	return load("res://kit/Fredoka.ttf")


static func theme(accent: Color = PRIMARY) -> Theme:
	var t: Theme = Theme.new()
	t.default_font = theme_font()
	t.default_font_size = FONT
	t.set_color("font_color", "Label", TEXT)
	_button_styles(t, "Button", accent, ON_PRIMARY)
	t.set_stylebox("panel", "PanelContainer", box(SURFACE))
	return t


static func _button_styles(t: Theme, type: String, fill: Color, ink: Color) -> void:
	for state: String in ["normal", "hover", "pressed", "disabled", "focus"]:
		t.set_stylebox(state, type, button_box(fill, state))
	for key: String in ["font_color", "font_pressed_color", "font_hover_color", "font_focus_color", "font_hover_pressed_color"]:
		t.set_color(key, type, ink)
	t.set_color("font_disabled_color", type, MUTED)


## Stylebox for one button state. Focus draws only a ring so it layers over the normal box.
static func button_box(fill: Color, state: String, radius: int = RADIUS) -> StyleBoxFlat:
	var sb: StyleBoxFlat = box(fill, radius)
	match state:
		"hover":
			sb.bg_color = fill.lightened(0.08)
		"pressed":
			sb.bg_color = fill.darkened(0.22)
		"disabled":
			sb.bg_color = SURFACE_HI
		"focus":
			sb.bg_color = Color(0, 0, 0, 0)
			sb.border_color = TEXT
			sb.set_border_width_all(5)
			sb.expand_margin_left = 4
			sb.expand_margin_right = 4
			sb.expand_margin_top = 4
			sb.expand_margin_bottom = 4
	if state == "normal" or state == "hover":
		sb.shadow_color = Color(0, 0, 0, 0.28)
		sb.shadow_size = 6
		sb.shadow_offset = Vector2(0, 4)
	return sb


static func box(color: Color, radius: int = RADIUS) -> StyleBoxFlat:
	var sb: StyleBoxFlat = StyleBoxFlat.new()
	sb.bg_color = color
	sb.set_corner_radius_all(radius)
	sb.content_margin_left = PAD * 0.75
	sb.content_margin_right = PAD * 0.75
	sb.content_margin_top = PAD * 0.4
	sb.content_margin_bottom = PAD * 0.4
	sb.anti_aliasing = true
	return sb


## Gives a button box a thick lower lip, so the button stands off the field. Pressed, the face
## sinks onto it; disabled, it lies flat.
static func add_lip(sb: StyleBoxFlat, state: String) -> StyleBoxFlat:
	match state:
		"normal", "hover":
			sb.border_width_bottom = LIP
		"pressed":
			sb.border_width_bottom = 3
			sb.expand_margin_top = -PRESS
			sb.content_margin_top += PRESS
			sb.content_margin_bottom = maxf(sb.content_margin_bottom - PRESS, 0.0)
	return sb


## Restyles a button with a lip in a darker shade of its fill, and an optional outline.
static func style_raised(b: Button, fill: Color, line: Color = Color.TRANSPARENT) -> void:
	for state: String in ["normal", "hover", "pressed", "disabled"]:
		var sb: StyleBoxFlat = button_box(fill, state)
		sb.border_color = line if line.a > 0.0 else fill.darkened(0.4)
		if line.a > 0.0:
			sb.set_border_width_all(3)
		b.add_theme_stylebox_override(state, add_lip(sb, state))


## Moves what a button holds down with its face while it is pressed.
static func sink(b: Button, held: Control) -> void:
	b.button_down.connect(func() -> void:
		held.offset_top += PRESS
		held.offset_bottom += PRESS)
	b.button_up.connect(func() -> void:
		held.offset_top -= PRESS
		held.offset_bottom -= PRESS)


## Filled button in the primary colour.
static func button(text: String, on_press: Callable, min_w: float = 0.0) -> Button:
	var b: Button = Button.new()
	b.text = text
	b.custom_minimum_size = Vector2(min_w, BUTTON_H)
	b.pressed.connect(func() -> void:
		Sfx.play("tap")
		Sfx.buzz(Sfx.TICK_MS)
		on_press.call())
	return b


## Quieter button: raised surface, light text, thin outline.
static func button_secondary(text: String, on_press: Callable, min_w: float = 0.0) -> Button:
	var b: Button = button(text, on_press, min_w)
	style_secondary(b)
	return b


static func style_secondary(b: Button) -> void:
	for state: String in ["normal", "hover", "pressed", "disabled"]:
		var sb: StyleBoxFlat = button_box(SURFACE_HI, state)
		if state != "disabled":
			sb.border_color = LINE
			sb.set_border_width_all(3)
		b.add_theme_stylebox_override(state, sb)
	for key: String in ["font_color", "font_pressed_color", "font_hover_color", "font_focus_color", "font_hover_pressed_color"]:
		b.add_theme_color_override(key, TEXT)


## Square button holding a drawn icon. The name is read by screen readers.
static func icon_button(kind: String, a11y: String, on_press: Callable, side: int = ICON_BUTTON) -> Button:
	var b: Button = button("", on_press)
	style_secondary(b)
	b.custom_minimum_size = Vector2(side, side)
	b.accessibility_name = a11y
	b.tooltip_text = a11y
	var ic: Icon = Icon.new()
	ic.kind = kind
	ic.colour = TEXT
	ic.set_anchors_preset(Control.PRESET_FULL_RECT)
	ic.mouse_filter = Control.MOUSE_FILTER_IGNORE
	b.add_child(ic)
	return b


static func label(text: String, size: int = FONT, color: Color = TEXT, align: HorizontalAlignment = HORIZONTAL_ALIGNMENT_CENTER) -> Label:
	var l: Label = Label.new()
	l.text = text
	l.horizontal_alignment = align
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", color)
	return l


static func panel(color: Color = SURFACE, radius: int = RADIUS) -> PanelContainer:
	var p: PanelContainer = PanelContainer.new()
	p.add_theme_stylebox_override("panel", box(color, radius))
	return p


static func vbox(gap: int = GAP) -> VBoxContainer:
	var v: VBoxContainer = VBoxContainer.new()
	v.add_theme_constant_override("separation", gap)
	return v


static func hbox(gap: int = GAP) -> HBoxContainer:
	var h: HBoxContainer = HBoxContainer.new()
	h.add_theme_constant_override("separation", gap)
	return h


static func margin(child: Control, pad: int = PAD) -> MarginContainer:
	var m: MarginContainer = MarginContainer.new()
	for side: String in ["left", "right", "top", "bottom"]:
		m.add_theme_constant_override("margin_" + side, pad)
	m.add_child(child)
	return m


static func spacer() -> Control:
	var c: Control = Control.new()
	c.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	c.size_flags_vertical = Control.SIZE_EXPAND_FILL
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return c


static func stars(n: int, size: float = 56.0, of: int = 3) -> StarRow:
	var row: StarRow = StarRow.new()
	row.filled = n
	row.total = of
	row.star_size = size
	row.custom_minimum_size = Vector2(size * of * 1.15, size)
	row.accessibility_name = Str.A11Y_STARS % n
	return row


static func clear(node: Node) -> void:
	for c: Node in node.get_children():
		node.remove_child(c)
		c.queue_free()


## True when the player turned on Reduce motion.
static func reduce_motion() -> bool:
	return Save.reduce_motion_on()


## Camera shake on hits. Off when the player turns it off or asks for reduced motion.
static func shake_on() -> bool:
	return Save.shake_on() and not Save.reduce_motion_on()
