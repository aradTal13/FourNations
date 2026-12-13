class_name NameEntry
extends CanvasLayer
## "NEW HIGH SCORE" screen: the player types a name (up to OnlineData.NAME_MAX_LENGTH
## characters: capitals, numbers and single spaces). Whatever is typed is cleaned as it
## goes (lower case becomes capitals, other characters are dropped). Enter or OK confirms;
## OK stays greyed out until the name is valid. The last name used (or DEFAULT_NAME) is
## filled in and selected, so typing replaces it. On phones, tapping the box opens the
## phone's keyboard. Pauses the game; emits confirmed(name).

signal confirmed(initials: String)

const NAME_FONT_SIZE: int = 48
const BOX_SIZE := Vector2(380, 84)

var field: LineEdit

var _ok: Button
var _done: bool = false


static func open(parent: Node, wave: int, element: StringName, start: String = "") -> NameEntry:
	var screen := NameEntry.new()
	screen.layer = 21
	screen.process_mode = Node.PROCESS_MODE_ALWAYS
	parent.add_child(screen)
	screen._build(wave, element, start)
	parent.get_tree().paused = true
	return screen


## The name as it would be sent (cleaned and trimmed).
func initials() -> String:
	return OnlineData.clean_name(field.text, true)


func _build(wave: int, element: StringName, start: String) -> void:
	var column := MenuStyle.overlay(self, Color(0, 0, 0, 0.8))
	var title := MenuStyle.label(OnlineData.NEW_HIGH_SCORE, 52, MenuStyle.ACCENT)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_constant_override("outline_size", 8)
	title.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.9))
	column.add_child(title)
	var info: Dictionary = MoveData.ELEMENTS.get(element, {})
	var sub := MenuStyle.label("Wave %d  -  %s" % [wave, info.get("name", "")], 24)
	sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	column.add_child(sub)
	var prompt := MenuStyle.label(OnlineData.ENTER_NAME, 20, Color(1, 1, 1, 0.8))
	prompt.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	column.add_child(prompt)

	field = LineEdit.new()
	field.custom_minimum_size = BOX_SIZE
	field.max_length = OnlineData.NAME_MAX_LENGTH
	field.alignment = HORIZONTAL_ALIGNMENT_CENTER
	field.virtual_keyboard_enabled = true
	# Enter on an empty/invalid name must not end typing (Godot stops editing on submit).
	field.keep_editing_on_text_submit = true
	field.add_theme_font_size_override("font_size", NAME_FONT_SIZE)
	field.add_theme_color_override("font_color", MenuStyle.ACCENT.lightened(0.3))
	field.add_theme_stylebox_override("normal", MenuStyle.box(MenuStyle.BASE.darkened(0.3), MenuStyle.ACCENT, 6.0))
	field.add_theme_stylebox_override("focus", MenuStyle.box(MenuStyle.BASE.darkened(0.3), MenuStyle.ACCENT, 6.0))
	var first := OnlineData.clean_name(start, true)
	field.text = first if OnlineData.is_valid_name(first) else OnlineData.DEFAULT_NAME
	field.text_changed.connect(_on_text_changed)
	field.text_submitted.connect(func(_t: String) -> void: _confirm())
	var field_row := CenterContainer.new()
	field_row.add_child(field)
	column.add_child(field_row)

	var hint_text := TouchData.NAME_ENTRY_HINT if TouchInput.active else OnlineData.ENTRY_HINT
	var hint := MenuStyle.label(hint_text, 15, Color(1, 1, 1, 0.6))
	hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	column.add_child(hint)
	var ok_row := CenterContainer.new()
	column.add_child(ok_row)
	_ok = MenuStyle.button("OK", _confirm)
	_ok.focus_mode = Control.FOCUS_NONE  # keys stay with the text box
	ok_row.add_child(_ok)
	_refresh_ok()
	field.call_deferred("grab_focus")
	field.call_deferred("select_all")


## Keeps the box showing only allowed characters, without jumping the caret around.
func _on_text_changed(new_text: String) -> void:
	var cleaned := OnlineData.clean_name(new_text)
	if cleaned != new_text:
		var caret := field.caret_column - (new_text.length() - cleaned.length())
		field.text = cleaned
		field.caret_column = clampi(caret, 0, cleaned.length())
	_refresh_ok()


func _refresh_ok() -> void:
	_ok.disabled = not OnlineData.is_valid_name(initials())


func _confirm() -> void:
	var text := initials()
	if _done or not OnlineData.is_valid_name(text):
		return
	_done = true
	queue_free()
	confirmed.emit(text)
