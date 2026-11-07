extends Node
## Player key bindings. Autoloaded as "KeyBindings".
## The defaults are the bindings in project.godot. The player can change the MAIN binding
## (the first one) of every action in ControlsData; extra bindings, like the arrow keys for
## movement, stay as they are. Changes are saved to user://keybinds.cfg and loaded on start.
## Picking a key another action already uses swaps the two, so no key is lost or doubled.

signal changed

const PATH := "user://keybinds.cfg"
const SECTION := "keys"

## action -> Array of default InputEvents (copies, taken before any saved changes).
var _defaults: Dictionary = {}


func _ready() -> void:
	for action in ControlsData.actions():
		var copies: Array[InputEvent] = []
		for ev in InputMap.action_get_events(action):
			copies.append(ev.duplicate())
		_defaults[action] = copies
	reload()


## Puts the defaults back, then applies the saved file (also used to test saving).
func reload() -> void:
	_apply_defaults()
	var cfg := ConfigFile.new()
	if cfg.load(PATH) != OK:
		return
	for action in ControlsData.actions():
		var text: String = cfg.get_value(SECTION, String(action), "")
		var ev := _from_text(text)
		if ev != null:
			_set_event(action, 0, ev)
	changed.emit()


## The action's main binding, or null.
func primary(action: StringName) -> InputEvent:
	var events := InputMap.action_get_events(action)
	return events[0] if not events.is_empty() else null


## Makes `event` the main binding of `action`. Any other action using that key or button
## gets this action's old main binding instead.
func rebind(action: StringName, event: InputEvent) -> void:
	var ev := _clean(event)
	if ev == null:
		return
	var old := primary(action)
	if old != null and _same(old, ev):
		return
	for other in ControlsData.actions():
		if other == action:
			continue
		var events := InputMap.action_get_events(other)
		for i in events.size():
			if _same(events[i], ev):
				_set_event(other, i, old)
	_set_event(action, 0, ev)
	save()
	changed.emit()


func reset_defaults() -> void:
	_apply_defaults()
	if FileAccess.file_exists(PATH):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(PATH))
	changed.emit()


func save() -> void:
	var cfg := ConfigFile.new()
	for action in ControlsData.actions():
		var ev := primary(action)
		if ev != null:
			cfg.set_value(SECTION, String(action), _to_text(ev))
	cfg.save(PATH)


## True for presses this screen can assign: keys (not echoes) and mouse buttons.
static func is_bindable(event: InputEvent) -> bool:
	if event is InputEventKey:
		var k := event as InputEventKey
		return k.pressed and not k.echo and (k.physical_keycode != KEY_NONE or k.keycode != KEY_NONE)
	if event is InputEventMouseButton:
		var m := event as InputEventMouseButton
		return m.pressed and m.button_index in [MOUSE_BUTTON_LEFT, MOUSE_BUTTON_RIGHT,
				MOUSE_BUTTON_MIDDLE, MOUSE_BUTTON_XBUTTON1, MOUSE_BUTTON_XBUTTON2]
	return false


# --- Helpers ----------------------------------------------------------------

func _apply_defaults() -> void:
	for action: StringName in _defaults:
		InputMap.action_erase_events(action)
		for ev: InputEvent in _defaults[action]:
			InputMap.action_add_event(action, ev.duplicate())


## Replaces event i of an action (null = remove it), keeping the others in order.
func _set_event(action: StringName, index: int, ev: InputEvent) -> void:
	var events := InputMap.action_get_events(action)
	InputMap.action_erase_events(action)
	if index >= events.size():
		events.append(null)
	for i in events.size():
		var e: InputEvent = ev if i == index else events[i]
		if e != null:
			InputMap.action_add_event(action, e)


## A plain copy with only what matters for matching (physical key or mouse button).
static func _clean(event: InputEvent) -> InputEvent:
	if event is InputEventKey:
		var k := event as InputEventKey
		var out := InputEventKey.new()
		out.physical_keycode = k.physical_keycode if k.physical_keycode != KEY_NONE else k.keycode
		return out
	if event is InputEventMouseButton:
		var out := InputEventMouseButton.new()
		out.button_index = (event as InputEventMouseButton).button_index
		return out
	return null


static func _same(a: InputEvent, b: InputEvent) -> bool:
	if a is InputEventKey and b is InputEventKey:
		return _key_of(a as InputEventKey) == _key_of(b as InputEventKey)
	if a is InputEventMouseButton and b is InputEventMouseButton:
		return (a as InputEventMouseButton).button_index == (b as InputEventMouseButton).button_index
	return false


static func _key_of(k: InputEventKey) -> int:
	return k.physical_keycode if k.physical_keycode != KEY_NONE else k.keycode


static func _to_text(ev: InputEvent) -> String:
	if ev is InputEventKey:
		return "key:%d" % _key_of(ev as InputEventKey)
	if ev is InputEventMouseButton:
		return "mouse:%d" % (ev as InputEventMouseButton).button_index
	return ""


static func _from_text(text: String) -> InputEvent:
	var parts := text.split(":")
	if parts.size() != 2 or not parts[1].is_valid_int():
		return null
	if parts[0] == "key":
		var k := InputEventKey.new()
		k.physical_keycode = int(parts[1]) as Key
		return k
	if parts[0] == "mouse":
		var m := InputEventMouseButton.new()
		m.button_index = int(parts[1]) as MouseButton
		return m
	return null
