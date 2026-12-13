extends Node
## Touch mode. Autoloaded as "TouchInput".
## `active` is on when the player uses a touchscreen and off when they use a keyboard or a
## real mouse, so the on-screen controls only show for touch players (a touch laptop works
## both ways). Also shows a "turn your phone sideways" screen in portrait while in touch mode.

signal changed(active: bool)

var active: bool = false

var _rotate_layer: CanvasLayer
var _paused_by_rotate: bool = false


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	active = OS.has_feature("mobile") or OS.has_feature("web_android") or OS.has_feature("web_ios")
	_build_rotate_overlay()
	get_tree().root.size_changed.connect(_check_orientation)
	_check_orientation()


func set_active(on: bool) -> void:
	if on == active:
		return
	active = on
	changed.emit(active)
	_check_orientation()


## Touch indexes currently held down.
var _touches_down: Dictionary = {}
var _last_touch_ms: int = -100000


func _input(event: InputEvent) -> void:
	if event is InputEventScreenTouch or event is InputEventScreenDrag:
		_last_touch_ms = Time.get_ticks_msec()
		if event is InputEventScreenTouch:
			if event.is_pressed():
				_touches_down[event.index] = true
			else:
				_touches_down.erase(event.index)
		set_active(true)
	elif event is InputEventKey and event.is_pressed():
		set_active(false)
	elif event is InputEventMouseButton or event is InputEventMouseMotion:
		if not _is_real_mouse(event):
			return
		if event is InputEventMouseMotion and (event as InputEventMouseMotion).relative.length() < 2.0:
			return
		set_active(false)


## Fingers produce mouse events too: Godot's own tap emulation (marked as emulated) and,
## in phone browsers, "pointermove" events that the web engine reports as plain mouse
## motion. So mouse input only counts as a real mouse when no finger is down and none
## has touched for TouchData.MOUSE_AFTER_TOUCH_MS. Otherwise dragging the joystick would
## switch touch mode off mid-drag.
func _is_real_mouse(event: InputEvent) -> bool:
	if event.device == InputEvent.DEVICE_ID_EMULATION:
		return false
	if not _touches_down.is_empty():
		return false
	return Time.get_ticks_msec() - _last_touch_ms > TouchData.MOUSE_AFTER_TOUCH_MS


# --- Portrait warning ---------------------------------------------------------

func is_portrait() -> bool:
	var size := DisplayServer.window_get_size()
	return size.y > size.x


func _check_orientation() -> void:
	var show := active and is_portrait()
	if show == _rotate_layer.visible:
		return
	_rotate_layer.visible = show
	if show:
		_paused_by_rotate = not get_tree().paused
		get_tree().paused = true
	elif _paused_by_rotate:
		_paused_by_rotate = false
		get_tree().paused = false


func _build_rotate_overlay() -> void:
	_rotate_layer = CanvasLayer.new()
	_rotate_layer.layer = 100
	_rotate_layer.visible = false
	add_child(_rotate_layer)
	var column := MenuStyle.overlay(_rotate_layer, Color(0, 0, 0, 0.92))
	# Large: in portrait the 1280-wide view is shrunk to the phone's narrow width.
	var label := MenuStyle.label(TouchData.ROTATE_TEXT, 80, MenuStyle.ACCENT)
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.autowrap_mode = TextServer.AUTOWRAP_WORD
	label.custom_minimum_size = Vector2(1000, 0)
	column.add_child(label)
