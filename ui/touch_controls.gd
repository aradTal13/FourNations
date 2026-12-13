class_name TouchControls
extends CanvasLayer
## On-screen controls for touch players (shown while TouchInput.active).
## Left half: a floating joystick that presses move_up/down/left/right with analogue
## strength, so the player walks and faces exactly as with keys. Right side: the four
## move buttons with cooldown sweeps; a tap sends the move's named action (press, then
## release). Top: Pause, plus Wave / Element buttons in Training. No keys are hardcoded:
## everything goes through the same input actions as the keyboard. Layout: data/touch.gd.

const MOVE_ACTIONS := {&"move_left": Vector2.LEFT, &"move_right": Vector2.RIGHT,
		&"move_up": Vector2.UP, &"move_down": Vector2.DOWN}
const SWEEP_COLOR := Color(0, 0, 0, 0.6)
const NAME_FONT_SIZE: int = 14
const TIMER_FONT_SIZE: int = 20

var _canvas: Control
var _small_buttons: Array[Button] = []

## Joystick: the touch index steering it (-1 = none), where it started, current direction.
var _joy_index: int = -1
var _joy_center: Vector2 = Vector2.ZERO
var _joy_vec: Vector2 = Vector2.ZERO
## touch index -> index into TouchData.BUTTONS
var _held: Dictionary = {}
## index into TouchData.BUTTONS -> seconds until the next repeat
var _repeat_left: Dictionary = {}


func _ready() -> void:
	layer = 5
	_canvas = Control.new()
	_canvas.set_anchors_preset(Control.PRESET_FULL_RECT)
	_canvas.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_canvas.draw.connect(_draw_controls)
	add_child(_canvas)
	_add_small_button(TouchData.PAUSE_TEXT, &"pause", TouchData.PAUSE_POS, false)
	if GameState.mode == ModeData.Mode.TRAINING:
		var pos := TouchData.TRAINING_BUTTONS_POS
		for b: Dictionary in TouchData.TRAINING_BUTTONS:
			_add_small_button(b.text, b.action, pos, true)
			pos.y += TouchData.SMALL_BUTTON_SIZE.y + 10.0
	TouchInput.changed.connect(_on_touch_mode)
	get_tree().root.size_changed.connect(_layout)
	_on_touch_mode(TouchInput.active)


func _notification(what: int) -> void:
	if what == NOTIFICATION_PAUSED:
		_release_all()  # a held move or the joystick must not stay pressed through a pause


func _process(delta: float) -> void:
	if not visible:
		return
	for i: int in _repeat_left.keys():
		_repeat_left[i] -= delta
		if _repeat_left[i] <= 0.0:
			_repeat_left[i] = TouchData.HOLD_REPEAT
			var action: StringName = TouchData.BUTTONS[i].action
			_send(action, false)
			_send(action, true)
	_canvas.queue_redraw()


func _on_touch_mode(on: bool) -> void:
	visible = on
	if not on:
		_release_all()
	_layout()


# --- Input ----------------------------------------------------------------------

func _input(event: InputEvent) -> void:
	if not visible:
		# This node sees input before the TouchInput autoload does, so switch touch mode
		# on here; otherwise the very first touch would be lost.
		if event is InputEventScreenTouch and event.is_pressed():
			TouchInput.set_active(true)
		if not visible:
			return
	if event is InputEventScreenTouch:
		var t := event as InputEventScreenTouch
		if t.pressed:
			_touch_down(t.index, t.position)
		else:
			_touch_up(t.index)
	elif event is InputEventScreenDrag:
		var d := event as InputEventScreenDrag
		if d.index == _joy_index:
			_update_joystick(d.position)


func _touch_down(index: int, pos: Vector2) -> void:
	for b in _small_buttons:
		if b.visible and b.get_global_rect().has_point(pos):
			return  # the Button handles it (taps also arrive as mouse clicks)
	for i in TouchData.BUTTONS.size():
		var info: Dictionary = TouchData.BUTTONS[i]
		if pos.distance_to(button_center(i)) <= float(info.radius) * TouchData.HIT_SLOP:
			_held[index] = i
			_send(info.action, true)
			if info.repeat:
				_repeat_left[i] = TouchData.HOLD_REPEAT
			return
	if _joy_index == -1 and pos.x < _view_size().x * TouchData.JOYSTICK_ZONE:
		_joy_index = index
		_joy_center = pos
		_update_joystick(pos)


func _touch_up(index: int) -> void:
	if index == _joy_index:
		_release_joystick()
	elif _held.has(index):
		var i: int = _held[index]
		_held.erase(index)
		_repeat_left.erase(i)
		_send(TouchData.BUTTONS[i].action, false)


func _update_joystick(pos: Vector2) -> void:
	var offset := (pos - _joy_center) / TouchData.JOYSTICK_RADIUS
	_joy_vec = offset.limit_length(1.0)
	var moving := _joy_vec.length() >= TouchData.JOYSTICK_DEADZONE
	for action: StringName in MOVE_ACTIONS:
		var strength := maxf(_joy_vec.dot(MOVE_ACTIONS[action]), 0.0) if moving else 0.0
		if strength > 0.0:
			Input.action_press(action, strength)
		else:
			Input.action_release(action)


func _release_joystick() -> void:
	_joy_index = -1
	_joy_vec = Vector2.ZERO
	for action: StringName in MOVE_ACTIONS:
		Input.action_release(action)


func _release_all() -> void:
	_release_joystick()
	for index: int in _held.keys():
		_send(TouchData.BUTTONS[_held[index]].action, false)
	_held.clear()
	_repeat_left.clear()


## Sends a named action as a real input event, so _unhandled_input code (MoveSlots,
## PauseMenu, ElementSelect, WaveSpawner) sees it exactly like a key press.
func _send(action: StringName, pressed: bool) -> void:
	var ev := InputEventAction.new()
	ev.action = action
	ev.pressed = pressed
	Input.parse_input_event(ev)


# --- Layout -----------------------------------------------------------------------

func _view_size() -> Vector2:
	return get_viewport().get_visible_rect().size


## The usable area: the whole view minus notches (native mobile) or a small edge margin.
func safe_rect() -> Rect2:
	var view := _view_size()
	var margin := Vector2.ONE * TouchData.EDGE_MARGIN
	var rect := Rect2(margin, view - margin * 2.0)
	if OS.has_feature("mobile"):
		var win := Vector2(DisplayServer.window_get_size())
		var safe := Rect2(DisplayServer.get_display_safe_area())
		if win.x > 0.0 and safe.size.x > 0.0:
			var scale := view / win
			var inset_tl := safe.position * scale
			var inset_br := (win - safe.end) * scale
			rect = Rect2(inset_tl.max(margin), view - inset_tl.max(margin) - inset_br.max(margin))
	return rect


func button_center(i: int) -> Vector2:
	var r := safe_rect()
	return r.end + (TouchData.BUTTONS[i].pos as Vector2)


func _layout() -> void:
	var r := safe_rect()
	for b in _small_buttons:
		if b.get_meta("from_right", false):
			var p: Vector2 = b.get_meta("pos")
			b.position = Vector2(r.end.x + p.x - b.size.x, r.position.y + p.y)
		else:
			b.position = r.position + (b.get_meta("pos") as Vector2) - Vector2.ONE * TouchData.EDGE_MARGIN


func _add_small_button(text: String, action: StringName, pos: Vector2, from_right: bool) -> void:
	var b := MenuStyle.button(text, func() -> void:
		_send(action, true)
		_send(action, false))
	b.custom_minimum_size = TouchData.SMALL_BUTTON_SIZE
	b.size = TouchData.SMALL_BUTTON_SIZE
	b.focus_mode = Control.FOCUS_NONE
	b.set_meta("pos", pos)
	b.set_meta("from_right", from_right)
	add_child(b)
	_small_buttons.append(b)


# --- Drawing ----------------------------------------------------------------------

func _draw_controls() -> void:
	var r := safe_rect()
	var font := ThemeDB.fallback_font
	# Joystick: a faint hint when idle, base + knob while steering.
	if _joy_index == -1:
		var hint := Vector2(r.position.x, r.end.y) + TouchData.JOYSTICK_HINT_POS
		_canvas.draw_arc(hint, TouchData.JOYSTICK_RADIUS, 0.0, TAU, 48, Color(1, 1, 1, 0.18), 3.0)
	else:
		_canvas.draw_circle(_joy_center, TouchData.JOYSTICK_RADIUS, Color(0, 0, 0, 0.25))
		_canvas.draw_arc(_joy_center, TouchData.JOYSTICK_RADIUS, 0.0, TAU, 48, Color(1, 1, 1, 0.35), 3.0)
		_canvas.draw_circle(_joy_center + _joy_vec * TouchData.JOYSTICK_RADIUS,
				TouchData.JOYSTICK_KNOB_RADIUS, Color(1, 1, 1, 0.55))

	var player := get_tree().get_first_node_in_group(&"player") as Player
	if player == null or player.move_slots.element == &"":
		return
	var color: Color = MoveData.ELEMENTS[player.move_slots.element].color
	var held_buttons := _held.values()
	for i in TouchData.BUTTONS.size():
		var info: Dictionary = TouchData.BUTTONS[i]
		var c := button_center(i)
		var radius: float = info.radius
		var move := player.move_slots.get_move(info.slot)
		var pressed := held_buttons.has(i)
		_canvas.draw_circle(c, radius, Color(color.darkened(0.35 if pressed else 0.55), 0.8))
		var f := move.cooldown_fraction() if move != null else 0.0
		if f > 0.0:
			_draw_sweep(c, radius, f)
		var edge := Color.WHITE if move != null and move.is_busy() \
				else (color if move != null and move.is_ready() else Color(1, 1, 1, 0.3))
		_canvas.draw_arc(c, radius, 0.0, TAU, 48, edge, 3.0)
		if move != null:
			var width := radius * 2.0 - 8.0
			_canvas.draw_multiline_string(font, c + Vector2(-width / 2.0, -4.0), move.display_name(),
					HORIZONTAL_ALIGNMENT_CENTER, width, NAME_FONT_SIZE, 2, Color.WHITE)
			if f > 0.0:
				_canvas.draw_string(font, c + Vector2(-width / 2.0, radius * 0.6), "%.1f" % move.cooldown_left,
						HORIZONTAL_ALIGNMENT_CENTER, width, TIMER_FONT_SIZE, Color.WHITE)


## Dark wedge over the remaining cooldown, shrinking clockwise from 12 o'clock.
func _draw_sweep(c: Vector2, radius: float, remaining: float) -> void:
	var start := -PI / 2.0 + TAU * (1.0 - remaining)
	var end := -PI / 2.0 + TAU
	var steps := maxi(int(48.0 * remaining), 2)
	var points := PackedVector2Array([c])
	for i in steps + 1:
		points.append(c + Vector2.from_angle(lerpf(start, end, float(i) / steps)) * radius)
	_canvas.draw_colored_polygon(points, SWEEP_COLOR)
