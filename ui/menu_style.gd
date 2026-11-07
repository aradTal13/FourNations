class_name MenuStyle
## Shared look for menu buttons and panels (built in code, no theme file needed).

const BUTTON_SIZE := Vector2(260, 52)
const FONT_SIZE: int = 22
const BASE := Color(0.22, 0.17, 0.13)
const ACCENT := Color(0.95, 0.62, 0.25)
const PANEL := Color(0.08, 0.07, 0.06, 0.92)


static func box(color: Color, border: Color = Color(0, 0, 0, 0), margin: float = 10.0) -> StyleBoxFlat:
	var b := StyleBoxFlat.new()
	b.bg_color = color
	b.set_corner_radius_all(6)
	b.set_border_width_all(2)
	b.border_color = border if border.a > 0.0 else color.lightened(0.3)
	b.set_content_margin_all(margin)
	return b


static func button(text: String, on_press: Callable) -> Button:
	var b := Button.new()
	b.text = text
	b.custom_minimum_size = BUTTON_SIZE
	b.add_theme_font_size_override("font_size", FONT_SIZE)
	b.add_theme_stylebox_override("normal", box(BASE))
	b.add_theme_stylebox_override("hover", box(BASE.lightened(0.15), ACCENT))
	b.add_theme_stylebox_override("focus", box(BASE.lightened(0.15), ACCENT))
	b.add_theme_stylebox_override("pressed", box(ACCENT.darkened(0.3), ACCENT))
	b.pressed.connect(on_press)
	return b


static func label(text: String, font_size: int, color: Color = Color.WHITE) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_size_override("font_size", font_size)
	l.add_theme_color_override("font_color", color)
	return l


## A full-screen dark overlay with a centred column, returned for filling.
static func overlay(parent: Node, dim: Color = Color(0, 0, 0, 0.7)) -> VBoxContainer:
	var root := Control.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	parent.add_child(root)
	var shade := ColorRect.new()
	shade.color = dim
	shade.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.add_child(shade)
	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.add_child(center)
	var column := VBoxContainer.new()
	column.alignment = BoxContainer.ALIGNMENT_CENTER
	column.add_theme_constant_override("separation", 14)
	center.add_child(column)
	return column
