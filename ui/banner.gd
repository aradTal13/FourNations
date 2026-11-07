class_name Banner
extends CanvasLayer
## Big centred text for countdowns ("Wave 3", "3, 2, 1, Fight!") and round results.
## Timers respect pause, so a paused game also pauses the countdown.

const TITLE_FONT_SIZE: int = 44
const SUB_FONT_SIZE: int = 26
const SHADOW := Color(0, 0, 0, 0.8)

var _title: Label
var _sub: Label
var _token: int = 0   # newer messages cancel older timed ones


func _ready() -> void:
	layer = 5
	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	center.offset_bottom = -260.0  # upper part of the screen, clear of the fighters
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(center)
	var column := VBoxContainer.new()
	column.alignment = BoxContainer.ALIGNMENT_CENTER
	center.add_child(column)
	_title = _label(TITLE_FONT_SIZE)
	_sub = _label(SUB_FONT_SIZE)
	column.add_child(_title)
	column.add_child(_sub)
	hide_text()


func _label(font_size: int) -> Label:
	var l := Label.new()
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.add_theme_font_size_override("font_size", font_size)
	l.add_theme_color_override("font_shadow_color", SHADOW)
	l.add_theme_constant_override("shadow_offset_x", 2)
	l.add_theme_constant_override("shadow_offset_y", 2)
	l.add_theme_constant_override("outline_size", 6)
	l.add_theme_color_override("font_outline_color", SHADOW)
	return l


func show_text(title: String, sub: String = "") -> void:
	_token += 1
	_title.text = title
	_sub.text = sub
	_title.visible = title != ""
	_sub.visible = sub != ""


func hide_text() -> void:
	show_text("", "")


## Shows text for `seconds`, then hides it (unless something newer replaced it).
func flash(title: String, sub: String, seconds: float) -> void:
	show_text(title, sub)
	var token := _token
	await get_tree().create_timer(seconds, false).timeout
	if token == _token:
		hide_text()


## "title" with a 3, 2, 1 count under it. Await it: returns when the count is done.
func countdown(title: String, seconds: int) -> void:
	for i in range(seconds, 0, -1):
		show_text(title, str(i))
		await get_tree().create_timer(1.0, false).timeout
	hide_text()
