class_name NameEntry
extends CanvasLayer
## Arcade "NEW HIGH SCORE" screen: three letter boxes. Up/down cycle the letter (A-Z, wraps),
## left/right pick the box, accept moves on and confirms on the last box. Reads only named
## actions (Godot's ui_* actions), so it works with remapped keys and controllers later.
## An OK button is there for the mouse. On touchscreens every box shows its arrows: tap an
## arrow to change that letter, tap a box to select it. Pauses the game; emits confirmed(initials).

signal confirmed(initials: String)

const LETTER_SIZE: int = 56
const BOX_SIZE := Vector2(76, 88)
const ARROW_SIZE := Vector2(28, 14)
## Touch: taller tap area around each arrow, and how visible the other boxes' arrows are.
const ARROW_TAP_HEIGHT: float = 44.0
const OTHER_ARROW_ALPHA: float = 0.35

var letters: Array[int] = []
var cursor: int = 0

var _boxes: Array[PanelContainer] = []
var _labels: Array[Label] = []
var _arrows: Array[Control] = []
var _done: bool = false


static func open(parent: Node, wave: int, element: StringName, start: String = "") -> NameEntry:
	var screen := NameEntry.new()
	screen.layer = 21
	screen.process_mode = Node.PROCESS_MODE_ALWAYS
	for i in OnlineData.NAME_LENGTH:
		var c := start.substr(i, 1)
		var index := OnlineData.LETTERS.find(c) if c != "" else -1
		screen.letters.append(maxi(index, 0))
	parent.add_child(screen)
	screen._build(wave, element)
	parent.get_tree().paused = true
	return screen


func initials() -> String:
	var s := ""
	for index in letters:
		s += OnlineData.LETTERS[index]
	return s


func _build(wave: int, element: StringName) -> void:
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
	var prompt := MenuStyle.label(OnlineData.ENTER_INITIALS, 20, Color(1, 1, 1, 0.8))
	prompt.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	column.add_child(prompt)

	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 18)
	column.add_child(row)
	for i in OnlineData.NAME_LENGTH:
		var slot := VBoxContainer.new()
		slot.add_theme_constant_override("separation", 6)
		row.add_child(slot)
		var up := _arrow(true, i)
		slot.add_child(up)
		var box := PanelContainer.new()
		box.custom_minimum_size = BOX_SIZE
		box.gui_input.connect(_on_box_input.bind(i))
		slot.add_child(box)
		var l := MenuStyle.label("", LETTER_SIZE)
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		box.add_child(l)
		var down := _arrow(false, i)
		slot.add_child(down)
		_boxes.append(box)
		_labels.append(l)
		_arrows.append(up)
		_arrows.append(down)

	var hint_text := TouchData.NAME_ENTRY_HINT if TouchInput.active else OnlineData.ENTRY_HINT
	var hint := MenuStyle.label(hint_text, 15, Color(1, 1, 1, 0.6))
	hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	column.add_child(hint)
	var ok_row := CenterContainer.new()
	column.add_child(ok_row)
	var ok := MenuStyle.button("OK", _confirm)
	ok.focus_mode = Control.FOCUS_NONE  # keys stay with the letters
	ok_row.add_child(ok)
	_refresh()


## A small triangle above (up) or below a letter box. Tapping or clicking it changes that
## box's letter (on touchscreens the tap area is taller).
func _arrow(up: bool, slot: int) -> Control:
	var c := Control.new()
	var height := ARROW_TAP_HEIGHT if TouchInput.active else ARROW_SIZE.y
	c.custom_minimum_size = Vector2(BOX_SIZE.x, height)
	c.draw.connect(func() -> void:
		var mid := c.size.x / 2.0
		var w := ARROW_SIZE.x / 2.0
		var h := ARROW_SIZE.y
		var top := (c.size.y - h) / 2.0
		var points := PackedVector2Array([Vector2(mid - w, top + h), Vector2(mid + w, top + h), Vector2(mid, top)]) if up \
				else PackedVector2Array([Vector2(mid - w, top), Vector2(mid + w, top), Vector2(mid, top + h)])
		c.draw_colored_polygon(points, MenuStyle.ACCENT))
	c.gui_input.connect(func(event: InputEvent) -> void:
		if _is_tap(event):
			cursor = slot
			_step_letter(1 if up else -1)
			_refresh())
	return c


func _on_box_input(event: InputEvent, slot: int) -> void:
	if _is_tap(event):
		cursor = slot
		_refresh()


## A finished click or tap (taps arrive as emulated left clicks).
func _is_tap(event: InputEvent) -> bool:
	var mb := event as InputEventMouseButton
	return mb != null and mb.pressed and mb.button_index == MOUSE_BUTTON_LEFT


func _step_letter(delta: int) -> void:
	letters[cursor] = posmod(letters[cursor] + delta, OnlineData.LETTERS.length())


func _refresh() -> void:
	for i in _boxes.size():
		var active := i == cursor
		_labels[i].text = OnlineData.LETTERS[letters[i]]
		_labels[i].add_theme_color_override("font_color", MenuStyle.ACCENT.lightened(0.3) if active else Color.WHITE)
		_boxes[i].add_theme_stylebox_override("panel", MenuStyle.box(
				MenuStyle.BASE.lightened(0.15) if active else MenuStyle.BASE.darkened(0.3),
				MenuStyle.ACCENT if active else Color(0, 0, 0, 0), 4.0))
		var other := OTHER_ARROW_ALPHA if TouchInput.active else 0.0
		_arrows[i * 2].modulate.a = 1.0 if active else other
		_arrows[i * 2 + 1].modulate.a = 1.0 if active else other


func _input(event: InputEvent) -> void:
	if _done:
		return
	if event.is_action_pressed("ui_up", true):
		_step_letter(1)
	elif event.is_action_pressed("ui_down", true):
		_step_letter(-1)
	elif event.is_action_pressed("ui_left", true):
		cursor = maxi(cursor - 1, 0)
	elif event.is_action_pressed("ui_right", true):
		cursor = mini(cursor + 1, letters.size() - 1)
	elif event.is_action_pressed("ui_accept"):
		if cursor < letters.size() - 1:
			cursor += 1
		else:
			_confirm()
			get_viewport().set_input_as_handled()
			return
	else:
		return
	get_viewport().set_input_as_handled()
	_refresh()


func _confirm() -> void:
	if _done:
		return
	_done = true
	var text := initials()
	queue_free()
	confirmed.emit(text)
