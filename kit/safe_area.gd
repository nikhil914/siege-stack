class_name SafeArea
extends RefCounted
## Space that camera cutouts and the system's gesture bar take from the edges of the screen, in the
## game's own units.

## No edge may lose more than this share of the screen, whatever the phone reports.
const MOST: float = 0.15


## Insets (left, top, right, bottom) for a view of this size. Zero off a phone, where the reported
## area is the desktop without its task bar.
static func insets(view: Vector2) -> Vector4:
	if not OS.has_feature("mobile"):
		return Vector4.ZERO
	return insets_for(DisplayServer.get_display_safe_area(), DisplayServer.window_get_size(), view)


## Left and right both get the wider of the two, so the layout stays centred and nothing moves when
## the phone is turned round.
static func insets_for(safe: Rect2i, window: Vector2i, view: Vector2) -> Vector4:
	if window.x <= 0 or window.y <= 0 or not safe.has_area():
		return Vector4.ZERO
	var unit: Vector2 = view / Vector2(window)
	var side: float = maxf(safe.position.x, window.x - safe.end.x) * unit.x
	var top: float = safe.position.y * unit.y
	var bottom: float = (window.y - safe.end.y) * unit.y
	side = clampf(side, 0.0, view.x * MOST)
	return Vector4(side, clampf(top, 0.0, view.y * MOST), side, clampf(bottom, 0.0, view.y * MOST))


## Margins (left, top, right, bottom) that keep at least `pad` at every edge, and a little air past
## whatever the phone covers.
static func margins(view: Vector2, pad: Vector4) -> Vector4:
	return margins_for(insets(view), pad)


static func margins_for(inset: Vector4, pad: Vector4) -> Vector4:
	var out: Vector4 = pad
	for i: int in 4:
		if inset[i] > 0.0:
			out[i] = maxf(pad[i], inset[i] + float(Ui.S1))
	return out


static func apply(box: MarginContainer, m: Vector4) -> void:
	var sides: Array[String] = ["left", "top", "right", "bottom"]
	for i: int in 4:
		box.add_theme_constant_override("margin_" + sides[i], roundi(m[i]))
