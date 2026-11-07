class_name CooldownIcon
extends Control
## One move icon: name, key, and a clock-sweep overlay while on cooldown.

const ICON_SIZE := Vector2(72, 72)
const SWEEP_COLOR := Color(0, 0, 0, 0.65)
const ACTIVE_BORDER := Color(1, 1, 1)
const TEXT_COLOR := Color(1, 1, 1)
const NAME_FONT_SIZE: int = 12
const KEY_FONT_SIZE: int = 11
const TIMER_FONT_SIZE: int = 18

var move: Move
var color: Color = Color.GRAY
var key_text: String = ""


func setup(p_move: Move, p_color: Color) -> void:
	move = p_move
	color = p_color
	key_text = action_label("move_" + move.slot)
	custom_minimum_size = ICON_SIZE
	clip_contents = true


func _process(_delta: float) -> void:
	queue_redraw()


func _draw() -> void:
	if move == null or not is_instance_valid(move):
		return
	var font := ThemeDB.fallback_font
	var rect := Rect2(Vector2.ZERO, size)
	draw_rect(rect, color.darkened(0.55))
	var f := move.cooldown_fraction()
	if f > 0.0:
		_draw_sweep(f)
	draw_multiline_string(font, Vector2(4, 18), move.display_name(),
			HORIZONTAL_ALIGNMENT_CENTER, size.x - 8.0, NAME_FONT_SIZE, 2, TEXT_COLOR)
	draw_string(font, Vector2(4, size.y - 6.0), key_text, HORIZONTAL_ALIGNMENT_LEFT,
			size.x - 8.0, KEY_FONT_SIZE, Color(TEXT_COLOR, 0.7))
	if f > 0.0:
		draw_string(font, Vector2(4, size.y - 5.0), "%.1f" % move.cooldown_left,
				HORIZONTAL_ALIGNMENT_RIGHT, size.x - 8.0, TIMER_FONT_SIZE, TEXT_COLOR)

	if move.is_busy():
		draw_rect(rect, ACTIVE_BORDER, false, 3.0)
	elif move.is_ready():
		draw_rect(rect, color, false, 2.0)


## Dark wedge covering the remaining fraction, shrinking clockwise from 12 o'clock.
func _draw_sweep(remaining: float) -> void:
	var center := size / 2.0
	var radius := size.length()  # big enough to cover the corners; clipped to the icon
	var start := -PI / 2.0 + TAU * (1.0 - remaining)
	var end := -PI / 2.0 + TAU
	var steps := maxi(int(48.0 * remaining), 2)
	var points := PackedVector2Array([center])
	for i in steps + 1:
		var a := lerpf(start, end, float(i) / steps)
		points.append(center + Vector2.from_angle(a) * radius)
	draw_colored_polygon(points, SWEEP_COLOR)


## Short label for the first input bound to an action, e.g. "LMB" or "Q".
static func action_label(action: StringName) -> String:
	var events := InputMap.action_get_events(action)
	if events.is_empty():
		return "?"
	var ev := events[0]
	if ev is InputEventMouseButton:
		match (ev as InputEventMouseButton).button_index:
			MOUSE_BUTTON_LEFT:
				return "LMB"
			MOUSE_BUTTON_RIGHT:
				return "RMB"
			MOUSE_BUTTON_MIDDLE:
				return "MMB"
			MOUSE_BUTTON_XBUTTON1:
				return "Mouse 4"
			MOUSE_BUTTON_XBUTTON2:
				return "Mouse 5"
	if ev is InputEventKey:
		return (ev as InputEventKey).as_text_physical_keycode()
	return ev.as_text()
