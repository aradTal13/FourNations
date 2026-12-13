class_name ElementSelect
extends CanvasLayer
## "Choose your element" overlay (pauses the game). The game mode opens it at the start
## and waits for `chosen`. In Training it can be reopened with debug_element_select (F3).
## Elements without all four moves are shown greyed out.

signal chosen(element: StringName)

const OVERLAY_COLOR := Color(0, 0, 0, 0.7)
const BUTTON_SIZE := Vector2(190, 120)
const BUTTON_GAP: int = 16
const TITLE_FONT_SIZE: int = 32
const NAME_FONT_SIZE: int = 22

## Training only: F3 reopens the screen.
var allow_hotkey: bool = false

var _root: Control
var _hint: Label


func _ready() -> void:
	layer = 10
	process_mode = Node.PROCESS_MODE_ALWAYS
	_build()
	_root.visible = false


func open() -> void:
	_root.visible = true
	_hint.visible = allow_hotkey
	if TouchInput.active:
		_hint.text = TouchData.ELEMENT_HINT  # phones use the on-screen Element button
	else:
		_hint.text = "%s reopens this screen" % CooldownIcon.action_label(&"debug_element_select")
	get_tree().paused = true
	var last := MoveData.ELEMENT_ORDER.find(GameState.player_element)
	var buttons := _root.find_children("*", "Button", true, false)
	if last >= 0 and last < buttons.size():
		(buttons[last] as Button).grab_focus()


func close() -> void:
	_root.visible = false
	get_tree().paused = false


func is_open() -> bool:
	return _root.visible


func choose(element: StringName) -> void:
	var player := get_tree().get_first_node_in_group(&"player") as Player
	if player != null:
		player.move_slots.set_element(element)
	GameState.player_element = element
	close()
	chosen.emit(element)


func _unhandled_input(event: InputEvent) -> void:
	if allow_hotkey and event.is_action_pressed("debug_element_select"):
		if is_open():
			close()
		else:
			open()
		get_viewport().set_input_as_handled()


func _build() -> void:
	_root = Control.new()
	_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(_root)

	var dim := ColorRect.new()
	dim.color = OVERLAY_COLOR
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	_root.add_child(dim)

	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	_root.add_child(center)

	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 24)
	center.add_child(column)

	var title := Label.new()
	title.text = "Choose your element"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", TITLE_FONT_SIZE)
	column.add_child(title)

	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", BUTTON_GAP)
	column.add_child(row)
	for id in MoveData.ELEMENT_ORDER:
		row.add_child(_make_button(id))

	_hint = Label.new()
	_hint.text = "%s reopens this screen" % CooldownIcon.action_label(&"debug_element_select")
	_hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_hint.modulate = Color(1, 1, 1, 0.6)
	column.add_child(_hint)


func _make_button(id: StringName) -> Button:
	var info: Dictionary = MoveData.ELEMENTS[id]
	var playable := MoveData.is_playable(id)
	var color: Color = info.color
	var button := Button.new()
	button.custom_minimum_size = BUTTON_SIZE
	button.text = info.name if playable else "%s\n(coming soon)" % info.name
	button.disabled = not playable
	button.add_theme_font_size_override("font_size", NAME_FONT_SIZE)
	button.add_theme_stylebox_override("normal", _box(color.darkened(0.45)))
	button.add_theme_stylebox_override("hover", _box(color.darkened(0.15)))
	button.add_theme_stylebox_override("pressed", _box(color))
	button.add_theme_stylebox_override("disabled", _box(Color(0.2, 0.2, 0.2)))
	button.pressed.connect(choose.bind(id))
	return button


func _box(color: Color) -> StyleBoxFlat:
	var box := StyleBoxFlat.new()
	box.bg_color = color
	box.set_corner_radius_all(6)
	box.set_border_width_all(2)
	box.border_color = color.lightened(0.3)
	return box
